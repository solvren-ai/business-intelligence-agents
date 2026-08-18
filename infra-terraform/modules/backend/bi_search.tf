# BI: search provider credentials.
#
# DuckDuckGo's Instant Answer API needs no key but is not a search engine — it
# returns nothing for most companies, which makes the research phase produce
# empty reports. Set search_api_key to a Tavily key (or another supported
# provider) to get real results. Left unset, the agent falls back to DuckDuckGo
# and marks its own output as unverified.
#
# The key goes in Secrets Manager rather than a runtime environment variable so
# it is not readable from the AgentCore console or a describe call.

resource "aws_secretsmanager_secret" "bi_search_api_key" {
  #checkov:skip=CKV2_AWS_57: no automatic rotation: this is a third-party search provider API key with no rotation API to call. Rotation is a manual operator action
  #checkov:skip=CKV_AWS_149: default AWS-managed key is sufficient; a CMK adds key management for a single low-value API key
  count       = var.search_api_key == "" ? 0 : 1
  name        = "/${var.stack_name_base}/search_api_key"
  description = "API key for the agent's web search provider"
}

resource "aws_secretsmanager_secret_version" "bi_search_api_key" {
  count         = var.search_api_key == "" ? 0 : 1
  secret_id     = aws_secretsmanager_secret.bi_search_api_key[0].id
  secret_string = var.search_api_key
}

data "aws_iam_policy_document" "bi_search_secret" {
  count = var.search_api_key == "" ? 0 : 1

  statement {
    sid       = "SearchApiKeyAccess"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_secretsmanager_secret.bi_search_api_key[0].arn]
  }
}

resource "aws_iam_role_policy" "bi_search_secret" {
  count  = var.search_api_key == "" ? 0 : 1
  name   = "${var.stack_name_base}-bi-search-secret"
  role   = aws_iam_role.runtime.name
  policy = data.aws_iam_policy_document.bi_search_secret[0].json
}
