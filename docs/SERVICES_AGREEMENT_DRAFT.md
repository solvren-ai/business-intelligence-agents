# Professional services agreement — WORKING DRAFT

> **This is not legal advice and this document is not ready to sign.**
>
> It was drafted by an AI assistant, not a lawyer. It exists so that you arrive
> at a solicitor with a structured starting point and specific questions,
> instead of a blank page and an hourly rate. Every clause below needs review,
> and several need decisions only you can make.
>
> **Before using this, confirm with AWS whether the Standard Contract for AWS
> Marketplace (SCMP) applies to professional services listings.** The AWS
> documentation describes the SCMP as governing "digital solutions" — server
> software, SaaS, AI/ML algorithms — and its setup instructions cover only AMI
> and SaaS products. If the SCMP does cover services, use it and discard this.
> Ask: aws-mp-standardcontract@amazon.com

---

## 1. Parties and scope

Solvren AI ("Provider") will deploy and hand over the Target Account
Intelligence Agent ("the Solution") into an AWS account controlled by the
customer ("Customer").

**DECIDE — which of these you are selling:**
- (a) Deployment and handover only
- (b) Deployment plus a defined support window
- (c) Deployment plus customisation to Customer's domain

The clauses below assume (a) with optional support. Adjust for (b) or (c).

## 2. Deliverables

Provider will:

1. Deploy the Solution into Customer's AWS account in a mutually agreed region.
2. Configure model selection and the search provider for that account.
3. Verify one end-to-end company analysis completes and returns a grounded report.
4. Provide the install runbook, architecture documentation, and security-model
   documentation.
5. Conduct one handover walkthrough of up to **DECIDE** hours.

Provider will **not**, unless separately agreed: operate the Solution, monitor
it, respond to incidents, or make changes after handover.

## 3. Customer responsibilities

Customer is responsible for, and Provider's obligations are conditional on:

1. Providing an AWS account and access credentials sufficient to deploy.
2. Completing the Amazon Bedrock Anthropic use-case approval. **Only an account
   administrator can do this and no part of the Solution functions until it is
   done.**
3. Subscribing in AWS Marketplace to the Anthropic models the Solution uses.
4. All AWS charges incurred by the Solution, including Amazon Bedrock model
   usage, AgentCore usage, and web search queries.
5. Any third-party search provider account and key, if Customer elects that
   option instead of the AWS-managed provider.

Delays caused by items 2 or 3 are outside Provider's control and do not
constitute a failure to deliver.

## 4. Fees and payment

**DECIDE — fee model, amount, and payment schedule.** Transacted through AWS
Marketplace, so payment mechanics follow AWS Marketplace terms.

Fees are for Provider's engineering services only. **AWS infrastructure and
model charges are billed directly to Customer by AWS and are not included.**
Indicative running costs, provided for information only and not warranted:
approximately $1/month at rest, $0.55–0.90 per company analysis, $0.03–0.08 per
chat turn.

## 5. Intellectual property and licensing

The Solution is derived from open-source software:

- [Fullstack Solution Template for AgentCore](https://github.com/awslabs/fullstack-solution-template-for-agentcore) — Apache-2.0
- [sample-multi-agent-business-intelligence](https://github.com/aws-samples/sample-multi-agent-business-intelligence) — MIT-0

Both are permissive and permit commercial use and redistribution. Apache-2.0
requires that copyright and attribution notices be preserved; the `LICENSE` and
`NOTICE` files ship with the delivered code and must not be removed.

**DECIDE — what rights Customer receives in Provider's own contributions.**
Options: (i) same open-source terms, simplest; (ii) a perpetual licence to use
and modify internally but not redistribute; (iii) full assignment. This is the
clause most worth a solicitor's time, particularly if you intend to reuse the
same accelerator across customers — which the business model assumes.

## 6. Warranties and disclaimers

Provider warrants that the services will be performed in a professional and
workmanlike manner.

**The Solution generates research using large language models and public web
sources. Provider does not warrant that its output is accurate, complete, or
current, and it must not be relied upon as the sole basis for any investment,
commercial, or employment decision.** The Solution marks reports as unverified
when its research returns no data; Customer is responsible for reading and
heeding those markings.

Except as expressly stated, the Solution is provided "as is" and Provider
disclaims all implied warranties to the maximum extent permitted by law.

## 7. Data and confidentiality

The Solution runs entirely within Customer's AWS account. Provider does not
host, process, or retain Customer data as part of normal operation.

Company names submitted for analysis are transmitted to the configured search
provider and to Amazon Bedrock. Customer should not submit information it is
not willing to send to those services.

**DECIDE** — mutual NDA, and whether Provider may name Customer as a reference.

## 8. Limitation of liability

**DECIDE with a solicitor.** A conventional starting point caps aggregate
liability at fees paid, and excludes indirect and consequential loss, with
carve-outs for death or personal injury, fraud, and anything that cannot be
limited by law. Do not accept unlimited liability for the output of a
probabilistic system.

## 9. Term and termination

**DECIDE** — engagement duration, termination for convenience and for breach,
and which clauses survive (IP, confidentiality, liability, disclaimers do).

## 10. Governing law

**DECIDE** — jurisdiction. Note the SCMP, if it turns out to apply, specifies
its own governing law, which may differ from your preference.

---

## Questions to put to your solicitor

1. Does the SCMP apply to a professional services listing? If so, is anything
   here still needed?
2. Section 5 — how do I license my own contributions so I can reuse the same
   accelerator for every customer without granting exclusivity?
3. Section 6 — is the AI-output disclaimer sufficient in my jurisdiction, given
   customers may make commercial decisions on these reports?
4. Section 3 — is conditioning delivery on Customer completing AWS approvals
   enforceable, and what happens to fees if they never do?
5. Do I need professional indemnity insurance before selling this, and at what
   level?
