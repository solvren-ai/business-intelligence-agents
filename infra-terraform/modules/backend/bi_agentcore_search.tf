# BI: AgentCore's managed web search, attached to the Gateway as an MCP target.
#
# The third search option alongside Tavily and DuckDuckGo. Unlike those it needs
# no third-party API key — it authenticates with the Gateway's own IAM role —
# and is billed per query ($7 per 1,000 at time of writing).
#
# Created with a null_resource rather than aws_bedrockagentcore_gateway_target
# because the AWS provider's target schema supports only `mcp.lambda` and
# `mcp.mcpServer`; it has no `connector` block. The installed botocore does
# (targetConfiguration.mcp.connector.source.connectorId), so this drives the API
# directly, mirroring null_resource.invoke_oauth2_provider elsewhere in this
# module. Switch to the native resource when the provider gains connector
# support.

locals {
  bi_websearch_enabled     = var.search_provider == "agentcore"
  bi_websearch_target_name = "${var.stack_name_base}-web-search"
}

# The Gateway role needs permission to invoke the managed tool it proxies.
data "aws_iam_policy_document" "bi_websearch" {
  count = local.bi_websearch_enabled ? 1 : 0

  statement {
    sid       = "InvokeManagedWebSearch"
    effect    = "Allow"
    actions   = ["bedrock-agentcore:InvokeWebSearch"]
    resources = ["arn:aws:bedrock-agentcore:${local.region}:aws:tool/web-search.v1"]
  }
}

resource "aws_iam_role_policy" "bi_websearch" {
  count  = local.bi_websearch_enabled ? 1 : 0
  name   = "${var.stack_name_base}-bi-websearch"
  role   = aws_iam_role.gateway.id
  policy = data.aws_iam_policy_document.bi_websearch[0].json
}

resource "null_resource" "bi_websearch_target" {
  count = local.bi_websearch_enabled ? 1 : 0

  triggers = {
    gateway_id  = aws_bedrockagentcore_gateway.main.gateway_id
    target_name = local.bi_websearch_target_name
    region      = local.region
  }

  # Idempotent: creating a target that already exists is a no-op rather than an
  # error, so re-applies are safe.
  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = <<-EOT
      set -e
      uv run --no-project --with boto3 --with 'botocore[crt]' python - <<'PYEOF'
import boto3, botocore

client = boto3.client("bedrock-agentcore-control", region_name="${local.region}")
gateway_id = "${aws_bedrockagentcore_gateway.main.gateway_id}"
name = "${local.bi_websearch_target_name}"

existing = {
    t.get("name")
    for t in client.list_gateway_targets(gatewayIdentifier=gateway_id).get("items", [])
}
if name in existing:
    print(f"web search target {name} already present")
    raise SystemExit(0)

client.create_gateway_target(
    gatewayIdentifier=gateway_id,
    name=name,
    targetConfiguration={
        "mcp": {
            "connector": {
                "source": {"connectorId": "web-search"},
                "configurations": [{"name": "WebSearch", "parameterValues": {}}],
            }
        }
    },
    credentialProviderConfigurations=[{"credentialProviderType": "GATEWAY_IAM_ROLE"}],
)
print(f"created web search target {name}")
PYEOF
    EOT
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    interpreter = ["bash", "-c"]
    command     = <<-EOT
      uv run --no-project --with boto3 --with 'botocore[crt]' python - <<'PYEOF'
import boto3

client = boto3.client("bedrock-agentcore-control", region_name="${self.triggers.region}")
for t in client.list_gateway_targets(
    gatewayIdentifier="${self.triggers.gateway_id}"
).get("items", []):
    if t.get("name") == "${self.triggers.target_name}":
        client.delete_gateway_target(
            gatewayIdentifier="${self.triggers.gateway_id}", targetId=t["targetId"]
        )
        print("deleted web search target")
PYEOF
    EOT
  }

  depends_on = [aws_iam_role_policy.bi_websearch]
}
