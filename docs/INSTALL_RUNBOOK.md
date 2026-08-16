# Install runbook

Operational steps to deploy this solution into a customer's AWS account. Written
for the engineer running the engagement, not the customer.

Budget ~45 minutes for a first install in a fresh account, most of it waiting on
the container build and one AWS-side approval that cannot be rushed.

---

## 0. Before you touch the account

Get these from the customer up front — chasing them mid-install is what turns a
45-minute job into a two-day one.

| Need | Why |
|---|---|
| An AWS account and a role you can assume | Deployment target |
| Region (default `us-east-1`) | AgentCore web search is `us-east-1` only at time of writing |
| An admin email address | Cognito emails them the first login |
| Confirmation they accept Bedrock model charges | ~$0.55–0.90 per analysis, billed to them |
| Who signs off on the Anthropic use-case form | Only an account admin can, and nothing works until they do |

**Do not use the account root user.** Use an IAM Identity Center principal. A
role that can be scoped and revoked is the difference between an install and a
liability.

---

## 1. Preflight

```bash
git clone <repo> && cd business-intelligence-agents/infra-terraform
python scripts/preflight.py
```

This checks tooling, credentials, Bedrock model access, service limits, and the
search provider, and names the fix for anything it finds. **Run it first.**
Every check exists because that thing has actually blocked a deployment.

Expect two findings in a fresh account, both covered below: the Anthropic
use-case form, and a Lambda concurrency limit of 10.

---

## 2. Clear the account-level gates

These are AWS-side and none of them are in your control. Start them early —
step 2a has a propagation delay.

**2a. Anthropic use-case form.** Bedrock console → Model catalog → open any
Anthropic model in the Playground → send a message → complete the form. Takes
~15 minutes to propagate. Until it does, every model call fails with
`ResourceNotFoundException: Model use case details have not been submitted`.

**2b. Marketplace model subscriptions.** Model availability is *per account*.
An unsubscribed model fails with `AccessDeniedException` asking for
`aws-marketplace:Subscribe`. Re-run preflight — it reports exactly which of the
required models are reachable, and you point the config at those:

```hcl
bi_chat_model_id      = "us.anthropic.claude-sonnet-4-6"
bi_research_model_id  = "us.anthropic.claude-haiku-4-5-20251001-v1:0"
bi_synthesis_model_id = "us.anthropic.claude-sonnet-4-6"
```

**2c. Lambda concurrency.** New accounts default to 10, which makes
`reserved_concurrent_executions` impossible — any reservation leaves 0
unreserved and is rejected. The deploy still works; you just have no global
spend backstop until a limit increase lands. Raise it if the customer cares
about cost ceilings, and restore the reservation in `bi_copilotkit.tf`.

---

## 3. Configure

```bash
cp terraform.tfvars.example terraform.tfvars
```

Minimum to set:

```hcl
stack_name_base  = "<customer>-bi"     # max 35 chars, prefixes every resource
admin_user_email = "<their admin>"
search_provider  = "agentcore"         # no third-party key; ~$7/1k queries
```

**Search provider is the single most important choice here.** `duckduckgo` is
the keyless default and it does not work for company research — it returns
nothing for most companies, and the agent then reports that the company may not
exist. Use `agentcore`, or `tavily` with `search_api_key` if the customer
prefers a third party. Preflight fails if `tavily` is selected without a key.

---

## 4. Deploy

```bash
terraform init
terraform apply                    # ~15 min; builds and pushes the agent container
python scripts/deploy-frontend.py  # builds the UI, deploys to Amplify
```

Requires Docker running — the agent ships as an ARM64 container.

**If you re-run `terraform apply` later and the agent code changed, the
AgentCore runtime is replaced and its ARN changes. Re-run
`deploy-frontend.py` afterwards** or the UI points at a runtime that no longer
exists.

---

## 5. Verify before handover

Do all five. The first three passed for us while the product was still broken.

1. `terraform plan` returns no changes — deployed matches source.
2. Unauthenticated request to the CopilotKit runtime URL returns **401**.
3. Agent runtime status is **READY**.
4. **Log in and run a real analysis.** "analyze <a company the customer knows>".
   Expect a confirmation card, then 2–4 minutes, then two report cards.
5. **Read the report.** Check the runtime logs for `evidence_sources=N`. If
   `N=0` the reports are industry-generic and carry an `UNVERIFIED` banner —
   that means search is misconfigured, not that the company is obscure.

Step 5 is the one that catches a broken install that looks healthy.

---

## 6. Handover

Give the customer:

- The Amplify URL and their admin credentials (Cognito emails a temporary
  password; they set a real one on first login)
- Expected cost: ~$1/month at rest, ~$0.55–0.90 per analysis, ~$0.03–0.08 per
  ordinary chat turn
- `README.md` for architecture and the security model
- The teardown command below

---

## 7. Teardown

```bash
cd infra-terraform && terraform destroy
```

**Verify manually afterwards** — confirm the ECR repository, CloudWatch log
groups, and Secrets Manager entries are gone, and that no AgentCore runtime,
gateway, or memory resource is left behind. Some of those bill while idle.

The Gateway web-search target is removed by a destroy provisioner. If destroy
fails partway, check for a leftover target before re-running.

---

## Known failure modes

| Symptom | Cause |
|---|---|
| `Model use case details have not been submitted` | Step 2a not done, or not yet propagated |
| `AccessDeniedException ... aws-marketplace:Subscribe` | Model not subscribed in that account; pick a subscribed one |
| `reserved_concurrent_executions` rejected | Account Lambda limit is 10 (step 2c) |
| UI hangs with no output on an analysis | Bridge Lambda timeout too low — must be 900s |
| Reports say the company may not exist | `search_provider` is `duckduckgo` |
| Every report banner-marked `UNVERIFIED` | Search returning nothing; check `evidence_sources` in logs |
| CORS error naming two `Access-Control-Allow-Origin` values | A `cors` block was added back to the Function URL; the app owns CORS |
| Chat works, Gateway tools fail with `AccessDeniedException` | Runtime role missing read on `/<stack>/machine_client_secret` |
