# BI: CopilotKit runtime bridge — Node Lambda translating CopilotKit GraphQL
# requests from the frontend into AG-UI calls against the AgentCore Runtime.
# Exposed via a Lambda Function URL with RESPONSE_STREAM (the terraform AWS
# provider does not support API Gateway response streaming yet).
# Per-user rate limiting (20 req/min by JWT sub) is enforced inside the Lambda;
# reserved concurrency is the global cost backstop.

locals {
  bi_copilotkit_dir = "${local.project_root}/infra-terraform/lambdas/copilotkit-runtime"
  # AG-UI invocation URL: fully percent-encoded runtime ARN
  bi_agui_url = "https://bedrock-agentcore.${local.region}.amazonaws.com/runtimes/${urlencode(aws_bedrockagentcore_agent_runtime.main.agent_runtime_arn)}/invocations?qualifier=DEFAULT"

  bi_copilotkit_src_hash = sha256(join("", [
    for f in sort(setunion(
      fileset(local.bi_copilotkit_dir, "src/**"),
      ["package.json", "tsconfig.json"],
    )) : filesha256("${local.bi_copilotkit_dir}/${f}")
  ]))
}

# Build with pnpm (node-linker=hoisted → real files, no symlinks in the zip).
resource "terraform_data" "bi_copilotkit_build" {
  triggers_replace = [local.bi_copilotkit_src_hash]

  provisioner "local-exec" {
    working_dir = local.bi_copilotkit_dir
    command     = <<-EOT
      set -e
      rm -rf node_modules dist build
      pnpm install --config.node-linker=hoisted
      pnpm run build
      rm -rf node_modules
      pnpm install --prod --config.node-linker=hoisted
      mkdir -p build
      cp -R dist node_modules package.json build/
    EOT
  }
}

data "archive_file" "bi_copilotkit" {
  type        = "zip"
  source_dir  = "${local.bi_copilotkit_dir}/build"
  output_path = "${path.module}/artifacts/bi-copilotkit-runtime.zip"

  depends_on = [terraform_data.bi_copilotkit_build]
}

resource "aws_cloudwatch_log_group" "bi_copilotkit" {
  name              = "/aws/lambda/${var.stack_name_base}-copilotkit-runtime"
  retention_in_days = local.log_retention_days
}

data "aws_iam_policy_document" "bi_copilotkit_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "bi_copilotkit" {
  name               = "${var.stack_name_base}-copilotkit-runtime"
  assume_role_policy = data.aws_iam_policy_document.bi_copilotkit_assume_role.json
}

resource "aws_iam_role_policy_attachment" "bi_copilotkit_logs" {
  role       = aws_iam_role.bi_copilotkit.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "bi_copilotkit" {
  function_name    = "${var.stack_name_base}-copilotkit-runtime"
  role             = aws_iam_role.bi_copilotkit.arn
  runtime          = "nodejs20.x"
  architectures    = ["arm64"]
  handler          = "dist/index.handler"
  filename         = data.archive_file.bi_copilotkit.output_path
  source_code_hash = data.archive_file.bi_copilotkit.output_base64sha256
  timeout          = 30
  memory_size      = 1024

  # ponytail: global backstop; move to API GW throttling when the provider
  # supports response streaming there.
  reserved_concurrent_executions = 10

  environment {
    variables = {
      AGENTCORE_AG_UI_URL   = local.bi_agui_url
      COPILOTKIT_AGENT_NAME = var.backend_pattern
    }
  }

  depends_on = [aws_cloudwatch_log_group.bi_copilotkit]
}

resource "aws_lambda_function_url" "bi_copilotkit" {
  function_name      = aws_lambda_function.bi_copilotkit.function_name
  authorization_type = "NONE"
  invoke_mode        = "RESPONSE_STREAM"

  cors {
    allow_origins = ["*"]
    allow_methods = ["GET", "POST"]
    allow_headers = ["content-type", "authorization"]
  }
}

resource "aws_ssm_parameter" "bi_copilotkit_url" {
  name        = "/${var.stack_name_base}/copilotkit-runtime-url"
  type        = "String"
  value       = "${aws_lambda_function_url.bi_copilotkit.function_url}copilotkit"
  description = "CopilotKit runtime URL"
}

output "copilotkit_runtime_url" {
  description = "CopilotKit runtime URL for the frontend"
  value       = "${aws_lambda_function_url.bi_copilotkit.function_url}copilotkit"
}
