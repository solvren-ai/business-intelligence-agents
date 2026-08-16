# Business Intelligence Agents

A multi-agent business-intelligence application on Amazon Bedrock AgentCore. Ask the
assistant to analyze a company, confirm the (slow, paid) run, and get back a Target
Account Intelligence report plus an opportunity report, rendered as cards in the chat.

Built on the [Fullstack Solution Template for AgentCore](https://github.com/awslabs/fullstack-solution-template-for-agentcore)
(FAST). The upstream template docs are preserved in [README.FAST.md](README.FAST.md);
every divergence from upstream is catalogued in [CUSTOMIZATIONS.md](CUSTOMIZATIONS.md).

---

## Architecture

Three deployed pieces: a static React app on Amplify, a Node Lambda that bridges the
browser to AgentCore, and the agent itself on an AgentCore Runtime.

```mermaid
graph TB
    subgraph Browser
        UI["CopilotKit UI<br/>(React + Vite)"]
    end

    subgraph AWS
        Cognito["Cognito User Pool<br/>pre-token Lambda adds tenant_id"]
        Amplify["Amplify Hosting<br/>static assets"]
        Bridge["CopilotKit Runtime Lambda<br/>Function URL, RESPONSE_STREAM<br/>verifies JWT, rate limits 20/min"]
        Runtime["AgentCore Runtime<br/>chat agent (Sonnet 4.5)"]
        Memory["AgentCore Memory<br/>per-thread history"]
        Gateway["AgentCore Gateway<br/>MCP sample tools"]
        Guardrail["Bedrock Guardrail<br/>content + prompt-attack filters"]
    end

    UI -->|"OIDC login"| Cognito
    UI -->|"served from"| Amplify
    UI -->|"POST /copilotkit<br/>Bearer access token"| Bridge
    Bridge -->|"AG-UI over SigV4"| Runtime
    Runtime --> Memory
    Runtime --> Gateway
    Runtime -.->|"applied to every model call"| Guardrail

    style Bridge fill:#e8f0fe,stroke:#4285f4
    style Runtime fill:#e6f4ea,stroke:#34a853
    style Guardrail fill:#fce8e6,stroke:#ea4335
```

The bridge Lambda exists because a browser cannot sign requests to AgentCore with SigV4.
It uses a **Lambda Function URL rather than API Gateway** because API Gateway does not
support response streaming, and the chat UI streams.

### The analysis pipeline

`run_business_analysis` is one tool on the chat agent. Calling it runs a four-model
pipeline; only the final two reports return to the chat agent's context.

```mermaid
flowchart LR
    A["run_business_analysis(company)"] --> B{"sanitize +<br/>rate limit<br/>5/min per actor"}
    B -->|rejected| R1["error string"]
    B -->|ok| C["analyst<br/>Sonnet 4.6"]

    subgraph research ["research phase"]
        C --> D["financial_analyst<br/>Haiku 4.5"]
        C --> E["competitive_analyst<br/>Haiku 4.5"]
        D --> W1["web_search"]
        E --> W2["web_search"]
    end

    C --> F["TAI report"]
    F --> G["innovator<br/>Sonnet 4.6"]
    G --> H["opportunity report"]
    F --> OUT["both reports,<br/>wrapped in &lt;report_data&gt;"]
    H --> OUT
```

`financial_analyst` and `competitive_analyst` are themselves `@tool`-decorated
sub-agents — the analyst decides when to call them, so the two research tracks are
driven by the model rather than hard-coded.

### One request, end to end

```mermaid
sequenceDiagram
    participant U as User
    participant UI as CopilotKit UI
    participant L as Bridge Lambda
    participant A as Chat agent
    participant P as BI pipeline

    U->>UI: "analyze Acme Corp"
    UI->>L: POST /copilotkit + Bearer token
    L->>L: verify JWT vs Cognito JWKS
    L->>A: AG-UI run
    A->>UI: confirm_analysis(company)
    UI->>U: confirmation card
    U->>UI: Start analysis
    UI->>A: confirmed
    A->>P: run_business_analysis(company)
    Note over P: several minutes,<br/>$0.50–0.80
    P-->>A: TAI + opportunity reports
    A->>UI: render_tai_report(...)
    A->>UI: render_opportunity_report(...)
    UI->>U: two report cards + summary
```

The confirmation step exists because an analysis is slow and costs real money. It is a
CopilotKit human-in-the-loop tool: the agent's run pauses on `confirm_analysis` until
the user clicks.

---

## Security model

The Function URL is `authorization_type = NONE` because a Lambda Function URL cannot
take a Cognito authorizer — so **the Lambda is its own auth boundary**, and AgentCore
enforces its own JWT check behind it.

```mermaid
graph LR
    Anon["anonymous /<br/>forged token"] -->|401| L
    User["Cognito user"] -->|"valid RS256 JWT"| L["Bridge Lambda<br/>hono/jwk<br/>issuer + client_id pinned"]
    L -->|"rate limit by verified sub"| RT["AgentCore Runtime<br/>validates JWT again"]
    RT --> Agent["actor_id = JWT sub<br/>(never client-supplied)"]

    style Anon fill:#fce8e6,stroke:#ea4335
    style L fill:#e8f0fe,stroke:#4285f4
```

| Control | Where | What it stops |
|---|---|---|
| Cognito JWT verification (RS256 vs JWKS, issuer + client pinned) | Bridge Lambda `cognitoAuth()` | Anonymous or forged callers reaching the agent |
| Per-user rate limit, 20 req/min | Bridge Lambda, keyed on the **verified** `sub` | One account burning budget; unspoofable |
| Per-actor limit, 5 analyses/min | `business_analysis.py`, `actor_id` bound server-side from the JWT | Prompt-driven attempts to spam the expensive pipeline |
| CORS pinned to the Amplify origin | `createCopilotEndpoint({ cors: { origin } })` — see note below | Other sites using a logged-in user's session (browsers only) |
| Bedrock Guardrail | Every model call — chat agent *and* all four pipeline models | Harmful content in and out; prompt-attack detection |
| Company-name sanitization | `sanitize_company_name` | Injection via the one free-text field that reaches sub-agents |
| SSRF allowlist (`api.duckduckgo.com`, HTTPS only) | `_validate_url` | The search tool being turned into a request forwarder |
| Prompt-injection filtering | All external content and sub-agent output | Web pages steering the agent through retrieved text |
| Output truncation | Sub-agent output, search responses | Context flooding from a hostile page |

**CORS has exactly one owner, and it must.** `createCopilotEndpoint` always emits
`Access-Control-Allow-Origin` and cannot be configured off — internally it runs
`cors: corsConfig ? toFetchCorsConfig(corsConfig) : true`, so passing `false` turns the
permissive default *on*. If the Lambda Function URL also declares a `cors` block, every
authenticated response carries two `Access-Control-Allow-Origin` values and the browser
rejects it outright. So the Function URL declares none and the app pins the origin via
`FRONTEND_ORIGIN`. Auth and rate limiting skip `OPTIONS`, because preflight carries no
`Authorization` header by design.

This one only reproduces in a browser on an *authenticated* request: unauthenticated
calls are short-circuited by the auth middleware before the endpoint runs, so `curl`
against a 401 shows a single clean header.

Two more deliberate properties worth knowing:

- **Identity fails closed.** If the JWT can't be read, the agent raises rather than
  falling back to a client-supplied `actor_id` — that value keys AgentCore Memory and
  the rate limiter, so trusting the client there would let a caller read another user's
  history. The local-dev fallback is opt-in via `AGENT_DEV_TRUST_FORWARDED_ACTOR=true`.
- **Report content is data, not instructions.** Reports come back wrapped in
  `<report_data>` tags and the system prompt tells the agent to treat anything inside
  them as untrusted reference material.

**Not yet done — two known gaps:**

- **`tenant_id` is carried but not enforced.** It flows end to end (Cognito custom
  attribute → pre-token Lambda → flat claim → agent) but is currently only a trace
  attribute. User isolation rests on `actor_id`, so users cannot reach each other's
  data — but nothing is scoped *per tenant* yet. Required before a pooled
  multi-tenant tier.
- **There is no global rate backstop on the bridge Lambda.** The per-user limit
  (20 req/min) is in-memory *per Lambda instance*, so it bounds one user on one
  instance, not total spend. The intended global cap,
  `reserved_concurrent_executions = 10`, is commented out in `bi_copilotkit.tf`
  because this account's Lambda concurrency limit is itself 10 (any reservation
  leaves 0 unreserved and is rejected). A Function URL has no throttling knob of its
  own, and API Gateway — which does — cannot stream responses. Restore the
  reservation once the account limit is raised. Until then that account-wide cap of
  10 is the de-facto ceiling.

> Upstream's `throttling_rate_limit` / `throttling_burst_limit` variables were
> removed along with the feedback API they configured — they fed nothing here and
> read misleadingly like the backstop described above.

---

## Deploy

Prerequisites: AWS credentials, Terraform, Docker, `uv`, `pnpm`, `jq`.

```bash
cd infra-terraform
python scripts/preflight.py                    # check the account first — see below
cp terraform.tfvars.example terraform.tfvars   # set stack_name_base, admin_user_email
terraform init
terraform apply                                # infra + image build + agent runtime
python scripts/deploy-frontend.py              # builds frontend-copilotkit, deploys to Amplify
```

**Run `scripts/preflight.py` before anything else in a new account.** It checks
required tooling, credentials, Bedrock model access, and service limits, and
names the fix for each failure. Every check corresponds to something that has
actually blocked a deployment; the account-level gates below are invisible until
you hit them mid-`apply`.

### Search provider — configure this, or the reports come back empty

The research phase is only as good as its search tool, and the keyless default
is not good. DuckDuckGo's Instant Answer API is not a search engine: it returns
disambiguation stubs for famous entities and **nothing for most companies**. A
real run against *Loyalty Juggernaut* — a Palo Alto SaaS company with a Forrester
Wave placement and its own press releases — came back empty, and the agent
concluded the company might not exist.

Three providers, selected with `search_provider` in `terraform.tfvars`:

| `search_provider` | Key needed | Notes |
|---|---|---|
| `tavily` | `search_api_key` | Free tier; built for agents, returns prose not links |
| `agentcore` | none | AWS-managed, authenticates with the Gateway IAM role, ~$7/1k queries. **Infrastructure is wired; the agent-side call is not yet implemented** — see below |
| `duckduckgo` | none | Default fallback. Poor company coverage; use only to see the pipeline run |

```hcl
search_provider = "tavily"
search_api_key  = "tvly-..."   # stored in Secrets Manager, not a runtime env var
```

**AgentCore web search status.** Setting `search_provider = "agentcore"` creates
the Gateway connector target and its IAM grant, but the agent does not yet call
it — `web_search` returns `Search misconfigured: unknown provider agentcore`
rather than failing quietly. Finishing it means moving the research sub-agents
from the local HTTP `web_search` onto the Gateway's MCP tool, which also changes
how grounding is counted. Use `tavily` until that lands.

Without it the agent still runs, but every analysis is marked **UNVERIFIED** and
the opportunity report is explicitly framed as industry-generic rather than
company-specific. `ANALYZE_COMPLETE ... evidence_sources=0` in the runtime logs
is the signal that a run found nothing.

### Choosing models

Which Anthropic models an account can invoke depends on its **AWS Marketplace
subscriptions** — this is per-account, not universal. An unsubscribed model
fails at the first request with `AccessDeniedException` asking for
`aws-marketplace:Subscribe`, and a *newly* enabled account additionally has to
submit the Anthropic use-case form (Bedrock console → Model catalog → open a
model in the Playground → send a message → complete the form; ~15 min).

Preflight reports which of the required models are reachable. Point the agent at
whatever the account has, in `terraform.tfvars` — no code change:

```hcl
bi_chat_model_id      = "us.anthropic.claude-sonnet-4-6"
bi_research_model_id  = "us.anthropic.claude-haiku-4-5-20251001-v1:0"
bi_synthesis_model_id = "us.anthropic.claude-sonnet-4-6"
```

Set `admin_user_email` in `terraform.tfvars` to have Cognito email you credentials;
otherwise create a user in the console. Then open the Amplify URL and try:

> analyze Acme Corp

`backend_pattern` must stay `agui-strands-agent` — that is the only pattern carrying the
BI pipeline.

### Account prerequisites

Two account-level limits bite on a fresh AWS account:

| Limit | Symptom | Fix |
|---|---|---|
| Lambda concurrency defaults to 10 | `reserved_concurrent_executions` rejected — "below its minimum value of [10]" | Request a limit increase, then restore the reservation in `bi_copilotkit.tf` |
| No API Gateway CloudWatch role | Any stage with access logging fails to create | Not hit here — the upstream feedback API that needed it was removed |

---

## Local development

```bash
make bi-verify      # python tests + frontend build + terraform validate
make bi-test        # BI pipeline unit tests only
make bi-frontend    # build the CopilotKit UI
```

`make bi-verify` is the gate to run before any upstream merge lands. Python is managed
with `uv` (`uv sync --extra agent-agui --extra dev`), Node with `pnpm`. Do not use `pip`
or `npm` in this repo.

The bridge Lambda bundles with esbuild (`infra-terraform/lambdas/copilotkit-runtime/build.mjs`)
rather than shipping `node_modules`: `@copilotkit/runtime` pulls in LangChain, Azure, and
Slack as optional integrations, which is 371MB installed — past Lambda's 250MB unzipped
limit. Bundled and tree-shaken it is ~5MB.

---

## Cost

Infrastructure is consumption-priced and costs roughly **$1/month at rest** (Secrets
Manager, ECR storage, S3). The variable costs are model tokens:

| Item | Approx. cost |
|---|---|
| One company analysis (full pipeline) | $0.50 – $0.80 |
| One ordinary chat turn | $0.03 – $0.08 |

The confirmation card, the per-actor limit (5 analyses/min) and the Lambda's per-user
limit (20 req/min) are the backstops.

---

## Repository layout

| Path | What it is |
|---|---|
| `patterns/agui-strands-agent/agent.py` | The deployed agent: BI prompt, tool wiring, CopilotKit tool behaviors |
| `patterns/agui-strands-agent/tools/business_analysis.py` | The multi-agent pipeline and its security controls |
| `patterns/utils/auth.py` | JWT identity and tenant claim extraction |
| `frontend-copilotkit/` | The deployed UI (CopilotKit v2, generative-UI cards) |
| `infra-terraform/lambdas/copilotkit-runtime/` | The bridge Lambda (TypeScript, esbuild-bundled) |
| `infra-terraform/` | Deployment (`modules/backend`, `modules/cognito`, `modules/amplify-hosting`) |
| `frontend/`, `infra-cdk/`, other `patterns/*` | Upstream template code, kept untouched so merges stay clean |

### Tool surface

| Tool | Runs | Purpose |
|---|---|---|
| `run_business_analysis` | Agent | The full pipeline; `actor_id` bound server-side |
| `render_tai_report` / `render_opportunity_report` | Frontend | Render a report as a card |
| `confirm_analysis` | Frontend | Human-in-the-loop gate before a paid run |
| `query_data`, `manage_todos` | Agent | Upstream demo tools (chart data, todo canvas) |

---

## Syncing with upstream

```bash
git fetch upstream
git merge upstream/main
make bi-verify
```

Conflicts are expected only in the handful of files listed in
[CUSTOMIZATIONS.md](CUSTOMIZATIONS.md); everything else is additive. One file is a
known modify/delete conflict: `modules/backend/feedback.tf` was deleted here — resolve
with `git rm`.
