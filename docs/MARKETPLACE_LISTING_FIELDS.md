# AWS Marketplace listing — ready-to-paste field copy

Professional Services listing, Solvren AI seller profile. Written against AWS's
[search optimization guidance](https://docs.aws.amazon.com/marketplace/latest/userguide/search-engine-optimization.html).
Character counts are verified against each field's limit.

**You must supply:** the logo image, support email/URL, and any learning-resource
links. I have not invented contact details or asset URLs.

---

## SEO approach (why the copy reads as it does)

AWS says the **primary keyword** should be *"a unique single word or phrase that
represents the main topic of your page"*, and must be *"naturally woven into the
copy of your product title, short description, and highlight section."*

**Primary keyword chosen: `AI agent deployment`** — it matches what a buyer
looking for this service actually types, and it matches Solvren AI's positioning
as a forward-deployment engineering organization. It appears in the title, the
short description, and Highlight 1.

**Secondary keywords** (woven through the long description): Amazon Bedrock
AgentCore, agentic AI, multi-agent, generative AI, business intelligence,
competitive analysis, Strands SDK.

AWS also says the product title *is* the page's title tag, and should
*"incorporate your brand name, product name, and relevant keywords"* — so the
title now leads with **Solvren AI**, which the earlier draft omitted.

---

## ⚠️ Conflict: keyword field limits

| Source | Says |
|---|---|
| The form you're looking at | "up to **15** keywords... each up to **50** characters" |
| [AWS SEO docs](https://docs.aws.amazon.com/marketplace/latest/userguide/search-engine-optimization.html) | "you can submit up to **three** keywords... The keywords text box can contain up to **250 characters**" |

The live form is authoritative for your submission; the docs may lag. The
keyword set below is **ordered strongest-first and totals under 250 characters**,
so it works under either rule — paste all of it, or just the first three.

AWS is explicit: **"Don't include the product title in the terms that you
submit. The product title is already indexed in the search."** So none of the
keywords repeat words already in the title.

---

## Product title
`72 char limit` — this is the page's title tag

```
Solvren AI Target Account Intelligence - AI Agent Deployment
```

Brand name, product name, primary keyword. In that order.

---

## SKU (optional, internal only)
`100 char limit`

```
SOLVREN-TAI-AGENT-DEPLOY-001
```

---

## Product logo — **YOU MUST PROVIDE**

`.png` or `.jpg`, white or transparent background, 120–640px, 1:1 or 2:1 ratio.
Upload to S3 and paste the object URL.

Your seller profile already has a header image — reuse it if it meets the ratio
and size constraints.

---

## Short description
`1,000 char limit — anything over 188 chars hides behind "show more"`

Leads with business value — the outcome a buyer is paying for — rather than the
mechanism. Under 188 so it renders in full without a "show more" click, carries
the primary keyword, and follows AWS's guidance to *"avoid unnecessary
capitalization and punctuation marks"* and *"include only critical and useful
information"*:

```
Turn days of manual account research into minutes. AI agent deployment that analyzes any company and returns an intelligence report with ranked growth opportunities.
```

---

## Long description
`5,000 char limit — must disclose which AWS services and products it relates to`

```
Solvren AI deploys a production-ready multi-agent business intelligence system into your own AWS account and hands it over running. Ask it to analyze a company; it confirms the request, then a four-model pipeline researches financial performance and competitive position in parallel, synthesizes a target account intelligence report, and generates ranked opportunity concepts. Both render as cards in a chat interface your team can use immediately.

The solution is built on Amazon Bedrock and Amazon Bedrock AgentCore, using AgentCore Runtime, Gateway, Memory and the AgentCore managed web search tool, together with Amazon Bedrock Guardrails, the AWS Strands SDK, Amazon Cognito, AWS Lambda and AWS Amplify Hosting. It runs entirely within your AWS account, on your infrastructure, under your IAM controls. We do not host it and we do not receive your data.

Agentic AI proofs of concept usually fail on the unglamorous parts, so those are already solved. Authentication uses Amazon Cognito with RS256 JWT verification enforced at the edge. A Bedrock Guardrail is applied to every model call. The research tool runs behind an SSRF allowlist, all retrieved web content is filtered for prompt injection before it reaches a model, and rate limits are bound server side to the verified identity rather than to anything the client can assert. Caller identity fails closed instead of trusting client supplied values. Where research returns no supporting data, reports are marked unverified rather than presenting confident generic analysis as fact.

Our engagement covers deployment into your account, clearing the Amazon Bedrock model prerequisites, configuring model selection and the web search provider for your account, verifying a real end to end analysis, and handover with a full runbook. The codebase is yours to keep, extend and operate.

Running costs are billed to you directly by AWS and are not included in our fee: approximately 1 USD per month for infrastructure at rest, 0.55 to 0.90 USD per company analysis, and 0.03 to 0.08 USD per ordinary chat turn.
```

---

## Highlights
`500 char limit each` — AWS notes buyers can search by highlight text

**Highlight 1** — carries the primary keyword
```
AI agent deployment in weeks, not quarters: a multi-agent research pipeline on Amazon Bedrock AgentCore that runs parallel financial and competitive analysis, then synthesizes a target account intelligence report with ranked opportunities in minutes rather than analyst days.
```

**Highlight 2**
```
Runs entirely in your AWS account under your IAM. Amazon Cognito authentication with JWT verification at the edge, Bedrock Guardrails on every model call, SSRF allowlisting and prompt injection filtering on all retrieved content. We never host or receive your data.
```

**Highlight 3**
```
Deployed and verified by the engineers who built it, then handed over with a runbook and the full codebase. Honest by design: when research finds nothing, reports say so rather than generating confident generic analysis.
```

---

## Support information
`2,000 char limit — email, phone and/or URL required`

**Replace the bracketed values before submitting.**

```
Email: [YOUR SUPPORT EMAIL]
Web: [YOUR SUPPORT OR CONTACT URL]

What is included with this engagement:

Before deployment, we help you confirm your AWS account is ready, including Amazon Bedrock model access approval and the required AWS Marketplace model subscriptions. These steps can only be completed by an administrator of your account and are subject to AWS processing times.

During deployment, we install and configure the solution in your AWS account, select foundation models available to your account, configure the web search provider, and verify that a complete end to end company analysis runs successfully.

At handover, you receive an installation and teardown runbook, architecture and security model documentation, and a live walkthrough session.

Response times: we respond to support requests by email during business hours. This listing does not include an uptime or availability service level, because the solution operates inside your AWS account on infrastructure we do not control. Ongoing managed operation and service level commitments are available as a separate engagement.
```

*The last paragraph is deliberate. Do not advertise an SLA until availability is
instrumented and a spend ceiling exists. Neither is true today.*

---

## Product categories
`up to 3` — AWS: *"Choose only categories that are relevant... In most cases, only one category applies."*

Pick the closest available from the form's fixed list:

1. **Professional Services → Implementation** (primary)
2. **Machine Learning** or **Artificial Intelligence**
3. Consider stopping at two. AWS explicitly discourages padding this.

---

## Keywords
`ordered strongest-first, total under 250 chars, no title words repeated`

```
agentic AI, Amazon Bedrock AgentCore, generative AI consulting, multi-agent systems, competitive analysis, sales prospecting automation, LLM implementation, Strands SDK, enterprise AI, proof of concept to production
```

If the form enforces the docs' three-keyword rule, use only:
`agentic AI, Amazon Bedrock AgentCore, generative AI consulting`

---

## Related products
`up to 10, optional`

Skip on first submission — you have no other listings. Revisit once you do.

---

## Learning resources — **YOU MUST PROVIDE**
`up to 3 links`

1. Solution overview one-pager (PDF)
2. Architecture and security-model summary — adaptable from `README.md`
3. Sample target account intelligence report — use a public company

---

## Images and videos — **YOU MUST PROVIDE**

Images: `.png`, no transparency, exactly 780 x 439 px, 16:9.
Video: `.mp4`, 1920 x 1080, 16:9, 2–3 minutes preferred.

Worth capturing:

1. Chat interface with a completed target account intelligence report card
2. Opportunity report card with ranked concepts
3. Confirmation card before a paid analysis run
4. Architecture diagram — adaptable from the Mermaid diagrams in `README.md`

A 2–3 minute screen recording of one full analysis, prompt to both report cards,
would be the single most persuasive asset on the page.

---

## Worth knowing

AWS offers **AI-assisted product listing** in AWS Partner Assistant, which
generates listing content and gives a **field-level quality score** before you
submit. Run this copy through it — it draws on AWS Marketplace's own search
ranking signals, which no external draft can see.

---

## Before you submit

- [ ] Replace `[YOUR SUPPORT EMAIL]` and `[YOUR SUPPORT OR CONTACT URL]`
- [ ] Upload the logo to S3 and paste the object URL
- [ ] Attach contract terms — see `PROFESSIONAL_SERVICES_TERMS.md`, and confirm
      with AWS whether the SCMP applies to services listings
- [ ] Set pricing (still marked DECIDE in `MARKETPLACE_LISTING.md`)
- [ ] **Run a real analysis and read the report.** This copy makes claims about
      output quality. Verify they are true before publishing them.
