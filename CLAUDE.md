# Working in this repo

A multi-agent business intelligence solution on Amazon Bedrock AgentCore, forked
from awslabs/fullstack-solution-template-for-agentcore (FAST). See `PLAN.md` for
status, `CUSTOMIZATIONS.md` for every divergence from upstream.

## What is actually ours

Most of this tree is upstream FAST, kept untouched so merges stay clean. It
deploys nothing. The parts that matter:

| Path | |
|---|---|
| `patterns/agui-strands-agent/` | The deployed agent and BI pipeline |
| `frontend-copilotkit/` | The deployed UI |
| `infra-terraform/` | Deployment (Terraform; the upstream CDK stack is gone) |
| `lambdas/` | Shared Lambda sources — `oauth2-provider/` is packaged by Terraform |
| `docs/` | Marketplace listing artifacts, runbook, contract drafts |

Ignore `frontend/`, `test-scripts/`, and other `patterns/*` — upstream,
undeployed, deliberately retained.

`infra-cdk/` was **deleted** (2026-08-16), reversing the earlier keep-for-clean-merges
decision. Its `lambdas/` and `config.yaml` moved to the project root; only
`lambdas/oauth2-provider/index.py` is actually consumed, by
`infra-terraform/modules/backend/oauth2_provider.tf`. Upstream merges will now
conflict on that directory — resolve by deleting it again.

## The gate

```bash
make bi-verify     # pytest + frontend build + terraform validate
```

Run before any upstream merge and before any deploy.

## Deploying

Two steps, and the second is easy to forget:

```bash
cd infra-terraform
terraform apply                    # infra + agent container
python scripts/deploy-frontend.py  # Amplify — OUTSIDE terraform state
```

**A clean `terraform plan` says nothing about the frontend.** Amplify is not in
Terraform state. Verify the deployed bundle separately.

**Changing agent code replaces the AgentCore runtime, which changes its ARN.**
The frontend embeds that ARN, so re-run `deploy-frontend.py` after any agent
change or the UI points at a runtime that no longer exists.

## Hard-won gotchas

**Do not trust "Apply complete".** Verify the specific thing you changed. Two
silent failures cost hours here:

- *Guardrail versions are immutable snapshots.* Editing a filter updates DRAFT
  while the runtime stays pinned to the old version — the apply succeeds and
  nothing changes. `replace_triggered_by` now forces a new version; still check
  which version the runtime is bound to.
- *A wrapper's exit code is not the tool's.* `terraform apply … ; echo $?` in a
  compound command reports the echo. Capture the real exit code.

**Search provider decides whether the product works.** `duckduckgo` (the keyless
default) returns nothing for most companies, and the agent then reports the
company may not exist. Use `agentcore` (no key, billed per query) or `tavily`
(needs `search_api_key`). `scripts/preflight.py` reports the effective provider.

**Model availability is per AWS account**, determined by Marketplace
subscriptions. Model IDs are terraform variables, never edit them in code.

**Guardrail `PROMPT_ATTACK` must stay at LOW.** At MEDIUM or HIGH it blocks the
pipeline's own reports — a TAI report's "Recommended Next Steps" section reads
as an injection attempt. Measured; see the comment in `bi_guardrail.tf`.

**Run `scripts/preflight.py` first in any new account.** Every check corresponds
to something that has actually blocked a deployment.

## Tooling requirements

- **Python**: `uv` only (`uv venv`, `uv pip install`, `uv run`). Never
  `python -m venv` or bare `pip`. Some AWS calls on this machine need
  `--with 'botocore[crt]'`.
- **Node**: `pnpm` only. Never `npm` or `yarn`.

## code-review-graph MCP

A knowledge graph exists for this repo. Prefer `semantic_search_nodes` /
`query_graph` over Grep for exploration, `get_impact_radius` for blast radius,
`detect_changes` + `get_review_context` for review.

**Check it is current before relying on it.** It has been found stale by days
and several commits, with zero embeddings — which makes `semantic_search_nodes`
non-functional. `list_graph_stats_tool` reports `head_matches_build`; if that is
false, the graph describes code that no longer exists. Fall back to Grep/Read
rather than trusting stale structure.
