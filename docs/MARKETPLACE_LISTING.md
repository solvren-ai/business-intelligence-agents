# AWS Marketplace listing — draft copy

Draft for a **Professional Services** listing under the Solvren AI seller
profile. Paste into the AWS Marketplace Management Portal; the field names there
are authoritative and may not match these headings exactly.

Everything marked **DECIDE** is a business decision, not a technical one.

---

## Why professional services rather than SaaS

The seller profile describes an "AI Forward Deployment Engineering Organization"
that turns proof-of-concept AI work into production systems. A services listing
reads as continuous with that; a SaaS listing would read as a different company.

It is also the only one you can ship now. A SaaS listing requires tenant
isolation, the Metering and Entitlement APIs, and a registration landing page —
none of which exist. `tenant_id` flows end to end but is enforced nowhere, so a
single pooled deployment cannot yet serve two customers safely.

---

## Title

> Target Account Intelligence Agent — Deployment and Enablement

## Short description (≈200 chars)

> Deploy a production multi-agent business-intelligence system on Amazon Bedrock
> AgentCore in your own AWS account. Researches a company and returns a target
> account intelligence report plus ranked opportunities.

## Long description

> **What you get**
>
> A working multi-agent research system, deployed into your AWS account and
> handed over running. Ask it to analyze a company; it confirms the run, then a
> four-model pipeline researches financials and competitive position in
> parallel, synthesises a Target Account Intelligence report, and generates
> ranked opportunity concepts. Both render as cards in a chat UI.
>
> Built on Amazon Bedrock AgentCore — Runtime, Gateway, Memory and Guardrails —
> with the Strands SDK. It runs entirely in your account, on your data, under
> your IAM.
>
> **Why it is not a demo**
>
> Agent demos usually break on the unglamorous parts. This one ships with the
> parts already solved: Cognito authentication with RS256 JWT verification at
> the edge, a Bedrock Guardrail on every model call, an SSRF allowlist on the
> research tool, prompt-injection filtering of all retrieved content, per-user
> and per-actor rate limits bound server-side to the verified JWT, and identity
> that fails closed rather than trusting client-supplied values.
>
> It also tells you when it does not know. If research returns nothing, reports
> are explicitly marked unverified rather than presenting confident, generic
> analysis as fact.
>
> **What we do**
>
> We deploy it, clear the AWS account prerequisites, configure the models and
> search provider for your account, verify a real end-to-end analysis, and hand
> it over with a runbook. The codebase is yours.
>
> **Deliverables**
> - Deployed, verified solution in your AWS account
> - Install and teardown runbook
> - Architecture and security-model documentation
> - Handover walkthrough
> - **DECIDE:** support window after handover
>
> **Prerequisites**
> - An AWS account, `us-east-1` (AgentCore web search is currently region-limited)
> - Bedrock model access approved for your account (we guide this; only an
>   account admin can complete it)
> - An admin email for the first user
>
> **Running costs** (billed to you by AWS, not by us)
> - ~$1/month infrastructure at rest
> - ~$0.55–0.90 per company analysis
> - ~$0.03–0.08 per ordinary chat turn

---

## Pricing — **DECIDE**

Your unit economics, measured:

| Item | Cost |
|---|---|
| Infrastructure at rest | ~$1/month |
| One analysis (4 model calls + search) | $0.55–0.90 |
| One chat turn | $0.03–0.08 |

These are the *customer's* AWS costs. Your price is engineering time. Options:

1. **Fixed-price deployment** — one engagement, deploy and hand over. Simplest
   to list and to quote. Requires the timed install rehearsal to price honestly.
2. **Deployment plus support window** — fixed price plus N weeks.
3. **Deployment plus customisation** — the accelerator becomes the starting
   point for their domain. Highest value, hardest to fix-price.

Given the seller positioning, (3) is the natural upsell and (1) is the door.

---

## Contract — **DECIDE**

**Do not assume the Standard Contract for AWS Marketplace (SCMP) covers you.**
AWS describes it as governing "digital solutions" — server software, SaaS,
AI/ML algorithms — and its setup instructions cover only AMI and SaaS products.
Professional services is not named. Confirm with
aws-mp-standardcontract@amazon.com before relying on it.

If it does not apply, you need your own services agreement. A structured
starting draft is in [PROFESSIONAL_SERVICES_TERMS.md](PROFESSIONAL_SERVICES_TERMS.md)
— it is not legal advice and must be reviewed by a solicitor.

---

## Route to first revenue

**Use a Private Offer.** Seller registration is done, so you can issue a private
offer to one named buyer with custom pricing and terms today — no public listing
review required. Do that for the first two or three customers, learn what the
engagement actually costs to deliver, then publish publicly with pricing you can
defend.

---

## Not ready to claim yet

Do not put these in the listing until they are true:

- **Multi-tenancy.** `tenant_id` is carried but not enforced.
- **Any uptime or support SLA.** Nothing is instrumented to measure one.
- **A cost ceiling.** `reserved_concurrent_executions` is disabled because the
  account Lambda limit is 10; there is no global spend backstop today.
- **Named reference customers.** None yet.
