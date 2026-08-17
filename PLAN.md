# Business Intelligence Agent — plan and status

Last updated 2026-08-16.

## Status: built, deployed, working

A multi-agent business intelligence system on Amazon Bedrock AgentCore. Ask it
to analyze a company; it confirms the run, researches financials and competitive
position in parallel, synthesizes a Target Account Intelligence report, and
generates ranked opportunity concepts.

Verified on a live run: **2m04s end to end, 18 sources cited**.

| Layer | What runs |
|---|---|
| UI | `frontend-copilotkit/` — CopilotKit v2 on Amplify |
| Bridge | `infra-terraform/lambdas/copilotkit-runtime/` — Function URL, verifies Cognito JWT |
| Agent | `patterns/agui-strands-agent/` — chat agent + BI pipeline on AgentCore Runtime |
| Deploy | `infra-terraform/` |

## Decisions that changed from the original plan

| Original | Actual | Why |
|---|---|---|
| CDK, delete `infra-terraform/` | **Terraform**, `infra-cdk/` deleted (2026-08-16) | Terraform became the working path. `infra-cdk/` was kept for a while to avoid merge conflicts, then removed once its only live consumer — `lambdas/oauth2-provider/index.py`, packaged by `oauth2_provider.tf` — was moved to the project root. Upstream merges now conflict on that directory; delete it again on each sync |
| Pooled multi-tenant SaaS first | **Deploy into the customer's own account** | `tenant_id` is carried but enforced nowhere, so one deployment cannot safely serve two customers |
| Public SaaS Marketplace listing | **Professional Services listing** | SaaS needs tenant isolation, Metering and Entitlement APIs, and a registration landing page — none exist. Services matches the seller profile and can ship now |
| Todo canvas / charts as demo surface | **Removed the todo canvas** | Upstream CopilotKit demo scaffolding; wrong first impression for a BI product |

## Built and deployed

- Four-model pipeline: two Haiku research sub-agents → Sonnet analyst → Sonnet innovator
- AgentCore managed web search (also supports Tavily, or keyless DuckDuckGo)
- Cognito auth with RS256 JWT verification at the bridge; identity fails closed
- Bedrock Guardrail on every model call, including the chat agent
- SSRF allowlist, prompt-injection filtering, per-user and per-actor rate limits
- Reports marked **UNVERIFIED** when research returns no evidence
- Model IDs and search provider configurable per install
- `scripts/preflight.py` — checks an account before deploying

## Go-to-market

**Professional Services listing**, seller registration complete
(`seller-yf3hen5mdrftq`). Artifacts ready in `docs/`:

| Document | Purpose |
|---|---|
| `MARKETPLACE_LISTING_FIELDS.md` | Every form field, character-verified, SEO-optimised |
| `MARKETPLACE_LISTING.md` | Listing strategy, pricing options, what not to claim |
| `PROFESSIONAL_SERVICES_TERMS.md` | Contract terms draft — needs a solicitor |
| `INSTALL_RUNBOOK.md` | Deployment runbook for engagements |
| `marketplace-assets/` | Product logo and two listing images, at spec |

**First revenue via Private Offer** — negotiate with one named buyer, no public
listing review needed. Learn real delivery cost, then publish.

## Outstanding

**Blocking a listing submission**
- Set prices for the three pricing dimensions. Dimension 1 cannot be quoted
  honestly until one clean-account install has been timed.
- Support email and URL for the listing.
- Upload the product logo to S3.
- Legal review of `PROFESSIONAL_SERVICES_TERMS.md`. Confirm with
  aws-mp-standardcontract@amazon.com whether the SCMP covers services listings.
- UI screenshots and a 2–3 minute demo video from the running app.

**Should be done regardless**
- **Read a completed report.** Every quality claim in the listing rests on
  output nobody has yet read end to end.
- **Move off AWS account root.** Disqualifying in any customer security review.
- Time a clean-account install, and verify `terraform destroy` leaves nothing
  billable behind.

**Known gaps, deliberately not built**
- `tenant_id` is carried end to end but enforced nowhere. Required before any
  pooled multi-tenant offering.
- No global spend backstop: `reserved_concurrent_executions` is disabled
  because this account's Lambda concurrency limit is 10.
- Nothing instruments availability, so no SLA can be offered honestly.

## Later

SaaS listing once a customer asks for pooled multi-tenancy: tenant isolation,
Metering and Entitlement API integration, registration landing page. Build
against measured demand, not ahead of it.
