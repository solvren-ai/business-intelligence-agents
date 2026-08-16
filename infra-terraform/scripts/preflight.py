#!/usr/bin/env python3
"""Check an AWS account is ready to deploy this solution, before spending 15
minutes finding out it isn't.

Every check here corresponds to something that actually blocked a deployment.
Run it first in any new account:

    python scripts/preflight.py

Exit codes: 0 all clear, 1 blocking problem found.
"""

from __future__ import annotations

import pathlib
import shutil
import subprocess
import sys

import boto3
from botocore.exceptions import BotoCoreError, ClientError

# Models the agent invokes. Keep in sync with patterns/agui-strands-agent/.
REQUIRED_MODELS = {
    "chat agent": "us.anthropic.claude-sonnet-4-6",
    "analyst + innovator": "us.anthropic.claude-sonnet-4-6",
    "research sub-agents": "us.anthropic.claude-haiku-4-5-20251001-v1:0",
}
REQUIRED_TOOLS = ["terraform", "docker", "pnpm", "uv", "jq", "node"]

problems: list[str] = []
warnings: list[str] = []


def ok(msg: str) -> None:
    print(f"  \033[32mok\033[0m      {msg}")


def bad(msg: str, fix: str) -> None:
    print(f"  \033[31mBLOCK\033[0m   {msg}")
    problems.append(f"{msg}\n          fix: {fix}")


def warn(msg: str, fix: str) -> None:
    print(f"  \033[33mwarn\033[0m    {msg}")
    warnings.append(f"{msg}\n          fix: {fix}")


def check_tools() -> None:
    print("\nTooling")
    for tool in REQUIRED_TOOLS:
        if shutil.which(tool):
            ok(tool)
        else:
            bad(f"{tool} not on PATH", f"install {tool}")
    if shutil.which("docker"):
        running = subprocess.run(
            ["docker", "info"], capture_output=True, text=True
        ).returncode == 0
        ok("docker daemon running") if running else bad(
            "docker daemon not running", "start Docker Desktop"
        )


def check_identity(region: str) -> str | None:
    print("\nCredentials")
    try:
        arn = boto3.client("sts", region_name=region).get_caller_identity()["Arn"]
    except (ClientError, BotoCoreError) as exc:
        bad(f"no usable AWS credentials ({type(exc).__name__})", "aws login / aws configure")
        return None
    ok(f"authenticated as {arn}")
    if arn.endswith(":root"):
        warn(
            "authenticated as the account root user",
            "use an IAM Identity Center or IAM principal; root cannot be scoped or revoked",
        )
    return arn


def check_models(region: str) -> None:
    """The gate that cost the most time: Bedrock refuses Anthropic models until
    the account has submitted the use-case form AND subscribed in Marketplace.
    The two failures look similar but need different fixes, so separate them.
    """
    print(f"\nBedrock model access ({region})")
    runtime = boto3.client("bedrock-runtime", region_name=region)
    for label, model_id in sorted(set(REQUIRED_MODELS.items()), key=lambda kv: kv[1]):
        try:
            runtime.converse(
                modelId=model_id,
                messages=[{"role": "user", "content": [{"text": "ok"}]}],
                inferenceConfig={"maxTokens": 5},
            )
            ok(f"{model_id}  ({label})")
        except ClientError as exc:
            msg = exc.response.get("Error", {}).get("Message", "")
            if "use case details" in msg:
                bad(
                    f"{model_id}: Anthropic use-case form not submitted",
                    "Bedrock console -> Model catalog -> open any Anthropic model in the "
                    "Playground -> send a message -> complete the form; ~15 min to propagate",
                )
            elif "marketplace" in msg.lower():
                bad(
                    f"{model_id}: not subscribed in AWS Marketplace",
                    "subscribe to this model in AWS Marketplace, or point the agent at a "
                    "model you have subscribed to",
                )
            else:
                bad(f"{model_id}: {msg[:90]}", "see the Bedrock console")


def check_lambda_concurrency(region: str) -> None:
    """New accounts default to 10, which makes reserved concurrency impossible
    and removes the global cost backstop."""
    print("\nService limits")
    try:
        limits = boto3.client("lambda", region_name=region).get_account_settings()["AccountLimit"]
    except (ClientError, BotoCoreError):
        warn("could not read Lambda account settings", "check lambda:GetAccountSettings permission")
        return
    concurrent = limits.get("ConcurrentExecutions", 0)
    if concurrent >= 100:
        ok(f"Lambda concurrency limit {concurrent}")
    else:
        warn(
            f"Lambda concurrency limit is {concurrent} (new-account default)",
            "deploy works, but reserved concurrency is impossible below ~20; "
            "request an increase to restore the global cost backstop",
        )


def check_search_provider() -> None:
    """A missing search key is not a deploy failure — it is a silent quality
    failure. DuckDuckGo returns nothing for most companies, so the agent
    produces empty reports and says the company may not exist."""
    print("\nSearch provider")
    tfvars = pathlib.Path(__file__).resolve().parent.parent / "terraform.tfvars"
    provider, has_key = "", False
    if tfvars.exists():
        for line in tfvars.read_text().splitlines():
            stripped = line.strip()
            if "=" not in stripped or stripped.startswith("#"):
                continue
            name, _, value = stripped.partition("=")
            value = value.split("#", 1)[0].strip().strip('"')
            if name.strip() == "search_provider":
                provider = value
            elif name.strip() == "search_api_key" and value:
                has_key = True

    effective = provider or ("tavily" if has_key else "duckduckgo")
    if effective == "agentcore":
        ok("search_provider = agentcore — AWS-managed search, no key needed (billed per query)")
    elif effective == "tavily" and has_key:
        ok("search_provider = tavily with a key set")
    elif effective == "tavily":
        bad(
            "search_provider = tavily but search_api_key is empty",
            "set search_api_key in terraform.tfvars, or switch to agentcore",
        )
    else:
        warn(
            "falling back to DuckDuckGo Instant Answer",
            "that API returns nothing for most companies, so reports come back empty "
            'and marked unverified. Set search_provider = "agentcore" (no key) or '
            "search_api_key (Tavily) in terraform.tfvars",
        )


def main() -> int:
    region = boto3.Session().region_name or "us-east-1"
    print(f"Preflight for region {region}")
    check_tools()
    check_search_provider()
    if check_identity(region):
        check_models(region)
        check_lambda_concurrency(region)

    print()
    for w in warnings:
        print(f"  warn:  {w}")
    for p in problems:
        print(f"  BLOCK: {p}")
    if problems:
        print(f"\n{len(problems)} blocking problem(s). Fix these before terraform apply.")
        return 1
    print(f"\nReady to deploy{' (with ' + str(len(warnings)) + ' warning(s))' if warnings else ''}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
