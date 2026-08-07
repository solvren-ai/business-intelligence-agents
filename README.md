# Business Intelligence Agents

A multi-agent business-intelligence application on Amazon Bedrock AgentCore: ask the
assistant to analyze a company, confirm the (slow, paid) run, and get back a Target
Account Intelligence report plus an opportunity report rendered as cards in the chat.

Built on the [Fullstack Solution Template for AgentCore](https://github.com/awslabs/fullstack-solution-template-for-agentcore)
(FAST). The upstream template docs are preserved in [README.FAST.md](README.FAST.md);
every divergence from upstream is catalogued in [CUSTOMIZATIONS.md](CUSTOMIZATIONS.md).

## How it works

```
CopilotKit UI  ──►  CopilotKit runtime Lambda  ──►  AgentCore Runtime (chat agent)
 (Amplify)          (AG-UI bridge, per-user           │
                     rate limit 20/min)               │  run_business_analysis(company)
                                                      ▼
                                        ┌─────────────────────────────┐
                                        │ financial_analyst   (Haiku) │  web search
                                        │ competitive_analyst (Haiku) │  web search
                                        └──────────────┬──────────────┘
                                                       ▼
                                        analyst (Sonnet)   → TAI report
                                                       ▼
                                        innovator (Sonnet) → opportunity report
```

The chat agent asks for confirmation before starting the pipeline (`confirm_analysis`,
a CopilotKit human-in-the-loop card), then renders each report through
`render_tai_report` / `render_opportunity_report`.

**Guardrails on the pipeline:** company-name sanitization, an SSRF allowlist on the
search tool, prompt-injection filtering of all external content, sub-agent output
truncation, a per-actor rate limit (5 analyses/min, actor bound server-side from the
JWT), and a Bedrock Guardrail applied to every model call.

## Deploy

Prerequisites: AWS credentials, Terraform, Docker, `uv`, `pnpm`, `jq`.

```bash
cd infra-terraform
cp terraform.tfvars.example terraform.tfvars   # already set: stack_name_base, backend_pattern
terraform init
terraform apply                                # infra + agent runtime
python scripts/deploy-frontend.py              # builds frontend-copilotkit, deploys to Amplify
```

Set `admin_user_email` in `terraform.tfvars` to have Cognito email you credentials;
otherwise create a user in the console. Then open the Amplify URL and try:

> analyze Acme Corp

## Local development

```bash
make bi-verify      # python tests + frontend build + terraform validate
make bi-test        # BI pipeline unit tests only
make bi-frontend    # build the CopilotKit UI
```

Python is managed with `uv` (`uv sync --extra agent-agui --extra dev`), Node with
`pnpm`. Do not use `pip` or `npm` in this repo.

## Cost

Infrastructure is consumption-priced and costs roughly **$1/month at rest** (Secrets
Manager, ECR storage, S3). The variable costs are model tokens:

| Item | Approx. cost |
|---|---|
| One company analysis (full pipeline) | $0.50 – $0.80 |
| One ordinary chat turn | $0.03 – $0.08 |

The confirmation card exists because an analysis is slow and costs real money — the
per-actor rate limit (5/min) and the Lambda's per-user limit (20 req/min) are the
backstops.

## Repository layout

| Path | What it is |
|---|---|
| `patterns/agui-strands-agent/` | The deployed agent: BI prompt, pipeline tool, CopilotKit tool behaviors |
| `patterns/agui-strands-agent/tools/business_analysis.py` | The multi-agent pipeline and its security controls |
| `frontend-copilotkit/` | The deployed UI (CopilotKit v2, generative-UI cards) |
| `infra-terraform/` | Deployment (`modules/backend`, `modules/cognito`, `modules/amplify-hosting`) |
| `frontend/`, `infra-cdk/`, other `patterns/*` | Upstream template code, kept untouched so merges stay clean |

## Syncing with upstream

```bash
git fetch upstream
git merge upstream/main
make bi-verify
```

Conflicts are expected only in the handful of files listed in
[CUSTOMIZATIONS.md](CUSTOMIZATIONS.md); everything else is additive.
