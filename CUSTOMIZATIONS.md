# Customizations on top of upstream FAST

This repo is a fork-style derivative of
[fullstack-solution-template-for-agentcore](https://github.com/awslabs/fullstack-solution-template-for-agentcore)
building a multi-agent business-intelligence solution.

## Upstream sync

```bash
git fetch upstream
git merge upstream/main
# resolve conflicts (only in files listed below), then:
uv run pytest patterns/agui-strands-agent/tools/
cd frontend-copilotkit && pnpm install && pnpm build
cd infra-terraform && terraform validate && terraform plan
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

Unused upstream patterns, `infra-cdk/`, and upstream `frontend/` are kept in-tree
on purpose: deleting them causes recurring modify/delete conflicts on every
upstream merge. They deploy nothing.

## Tooling rules

- Python: `uv` only (`uv venv`, `uv pip install`, `uv run`).
- Node: `pnpm` only.
