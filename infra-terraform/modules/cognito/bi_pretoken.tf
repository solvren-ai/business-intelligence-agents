# BI: Pre-token generation (V2) Lambda — copies custom:tenant_id into a flat
# "tenant_id" claim on BOTH the id and access token, so the backend can read
# the tenant regardless of which token the frontend forwards. Users without
# the attribute land in the "default" tenant. M2M/client-credentials flows
# have no userAttributes and pass through unchanged.

data "archive_file" "bi_pre_token" {
  type        = "zip"
  output_path = "${path.module}/artifacts/bi-pre-token.zip"

  source {
    filename = "index.py"
    content  = <<-PY
      def handler(event, context):
          attrs = event.get("request", {}).get("userAttributes") or {}
          if not attrs:
              return event
          override = {
              "claimsToAddOrOverride": {
                  "tenant_id": attrs.get("custom:tenant_id", "default")
              }
          }
          event["response"]["claimsAndScopeOverrideDetails"] = {
              "idTokenGeneration": override,
              "accessTokenGeneration": override,
          }
          return event
    PY
  }
}

data "aws_iam_policy_document" "bi_pre_token_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "bi_pre_token" {
  name               = "${var.stack_name_base}-bi-pre-token"
  assume_role_policy = data.aws_iam_policy_document.bi_pre_token_assume_role.json
}

resource "aws_iam_role_policy_attachment" "bi_pre_token_logs" {
  role       = aws_iam_role.bi_pre_token.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "bi_pre_token" {
  function_name    = "${var.stack_name_base}-bi-pre-token"
  role             = aws_iam_role.bi_pre_token.arn
  runtime          = "python3.13"
  handler          = "index.handler"
  filename         = data.archive_file.bi_pre_token.output_path
  source_code_hash = data.archive_file.bi_pre_token.output_base64sha256
  timeout          = 5
}

resource "aws_lambda_permission" "bi_pre_token_cognito" {
  statement_id  = "AllowCognitoInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.bi_pre_token.function_name
  principal     = "cognito-idp.amazonaws.com"
  source_arn    = aws_cognito_user_pool.main.arn
}
