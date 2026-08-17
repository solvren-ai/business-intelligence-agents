# Customizations on top of upstream FAST

This repo is a fork-style derivative of
[fullstack-solution-template-for-agentcore](https://github.com/awslabs/fullstack-solution-template-for-agentcore)
building a multi-agent business-intelligence solution.

## Upstream sync

One-time, so `README.md` keeps our version on every merge (`.gitattributes`
declares `merge=ours`, but git needs the driver registered locally):

```bash
git config merge.ours.driver true
```

Then, per sync:

```bash
git fetch upstream
git merge upstream/main
# resolve conflicts (only in files listed below), then:
make bi-verify   # pytest + frontend build + terraform validate
```

Every deliberate divergence from upstream is marked with a `# BI:` / `// BI:` comment.

## Divergence map

| Area | Files | Kind |
|---|---|---|
| Pattern allowlist | `infra-terraform/variables.tf` | edit (`# BI:`) |
| BI pipeline tools | `patterns/agui-strands-agent/tools/business_analysis.py` (+tests) | new |
| Agent domain | `patterns/agui-strands-agent/agent.py` | edit (`# BI:`) |
| Tenant claim | `patterns/utils/auth.py` | edit (`# BI:`) |
| Guardrail / throttle / tenant / copilotkit-runtime | `infra-terraform/modules/backend`, `modules/cognito` | edit + new |
| CopilotKit UI | `frontend-copilotkit/` | new (upstream `frontend/` untouched) |
| Frontend deploy target + pnpm | `infra-terraform/scripts/deploy-frontend.{sh,py}` | edit (`# BI:`) |
| Root output for the runtime URL | `infra-terraform/outputs.tf` | edit (`# BI:`) |
| BI make targets | `Makefile` | append |
| Solution README | `README.md` (upstream preserved as `README.FAST.md`) | replaced, `merge=ours` |
| Feedback API removed | `infra-terraform/modules/backend/feedback.tf` (deleted), plus its references in `modules/backend/{outputs,ssm,locals}.tf`, `infra-terraform/outputs.tf`, `scripts/deploy-frontend.{sh,py}` | delete |

Unused upstream patterns and upstream `frontend/` are kept in-tree on purpose:
deleting them causes recurring modify/delete conflicts on every upstream merge.
They deploy nothing.

`infra-cdk/` was the exception — deleted 2026-08-16. Its `lambdas/` and
`config.yaml` moved to the project root first, because
`infra-terraform/modules/backend/oauth2_provider.tf` packages
`lambdas/oauth2-provider/index.py` and `scripts/{utils,deploy-frontend}.py` read
`config.yaml`. `scripts/deploy-with-codebuild.py` was deleted with it (it drove
`cdk deploy`). Expect modify/delete conflicts on `infra-cdk/` at every upstream
sync; resolve by deleting.

The feedback API is the one upstream feature deleted rather than left in place,
because unlike those it *does* deploy: a Cognito-authorized REST API, a Lambda,
and a DynamoDB table that `frontend-copilotkit` never calls (the consumer,
`frontend/src/services/feedbackService.ts`, lives in the undeployed upstream UI).
It also forced an account-wide API Gateway CloudWatch role to be set just to
satisfy its access logging. Expect a modify/delete conflict on `feedback.tf` if
upstream touches it — resolve with `git rm`. To restore the feature, revert this
divergence and add a feedback call site to `frontend-copilotkit`.

## Tooling rules

- Python: `uv` only (`uv venv`, `uv pip install`, `uv run`).
- Node: `pnpm` only.
