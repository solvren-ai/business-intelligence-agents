# BI: CopilotKit runtime bridge — Node Lambda translating CopilotKit GraphQL
# requests from the frontend into AG-UI calls against the AgentCore Runtime.
# Exposed via a Lambda Function URL with RESPONSE_STREAM (the terraform AWS
# provider does not support API Gateway response streaming yet).
# Per-user rate limiting (20 req/min by verified JWT sub) is enforced inside the
# Lambda. There is no global backstop — see the concurrency note below.

locals {
  bi_copilotkit_dir = "${local.project_root}/infra-terraform/lambdas/copilotkit-runtime"
  # AG-UI invocation URL: fully percent-encoded runtime ARN
  bi_agui_url = "https://bedrock-agentcore.${local.region}.amazonaws.com/runtimes/${urlencode(aws_bedrockagentcore_agent_runtime.main.agent_runtime_arn)}/invocations?qualifier=DEFAULT"

  bi_copilotkit_src_hash = sha256(join("", [
    for f in sort(setunion(
      fileset(local.bi_copilotkit_dir, "src/**"),
      ["package.json", "tsconfig.json", "pnpm-lock.yaml", "build.mjs"],
    )) : filesha256("${local.bi_copilotkit_dir}/${f}")
  ]))
}

# esbuild bundles src + deps into a single dist/index.js, so node_modules never
# ships. @copilotkit/runtime pulls in LangChain/Azure/Slack/AI-SDK as optional
# integrations: 371MB installed, past Lambda's 250MB unzipped limit. Bundled and
# tree-shaken it is ~5MB.
resource "terraform_data" "bi_copilotkit_build" {
  triggers_replace = [local.bi_copilotkit_src_hash]

  provisioner "local-exec" {
    working_dir = local.bi_copilotkit_dir
    command     = <<-EOT
      set -e
      rm -rf node_modules dist build
      pnpm install --frozen-lockfile --config.node-linker=hoisted
      pnpm run build
      mkdir -p build
      cp -R dist build/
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
  #checkov:skip=CKV_AWS_158: default CloudWatch encryption is sufficient; a CMK adds key management and cost without a threat model that justifies it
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

# Required by tracing_config below. Without it the function still runs but
# emits no segments, which is the silent-failure mode worth avoiding.
resource "aws_iam_role_policy_attachment" "bi_copilotkit_xray" {
  role       = aws_iam_role.bi_copilotkit.name
  policy_arn = "arn:aws:iam::aws:policy/AWSXRayDaemonWriteAccess"
}

resource "aws_lambda_function" "bi_copilotkit" {
  #checkov:skip=CKV_AWS_115: reserved concurrency cannot be set: this account's Lambda limit is 10, and any reservation drops unreserved capacity below the required minimum. See the comment below
  #checkov:skip=CKV_AWS_116: no DLQ: invoked synchronously over a Function URL, so failures return to the caller rather than being retried asynchronously
  #checkov:skip=CKV_AWS_117: not in a VPC: calls the public AgentCore endpoint and would need a NAT gateway for no isolation benefit
  #checkov:skip=CKV_AWS_173: environment variables hold non-secret config (pool IDs, URLs); the default AWS-managed key is sufficient
  #checkov:skip=CKV_AWS_272: code signing not used: this is first-party code built in CI, not a third-party artifact
  function_name    = "${var.stack_name_base}-copilotkit-runtime"
  role             = aws_iam_role.bi_copilotkit.arn
  runtime          = "nodejs20.x"
  architectures    = ["arm64"]
  handler          = "dist/index.handler"
  filename         = data.archive_file.bi_copilotkit.output_path
  source_code_hash = data.archive_file.bi_copilotkit.output_base64sha256
  # run_business_analysis takes minutes (measured 2m32s) and the bridge holds
  # the stream open throughout. At the old 30s the analysis completed and the
  # browser got nothing. 900s is the Lambda maximum.
  timeout     = 900
  memory_size = 1024

  # This Lambda holds a stream open for minutes against the AgentCore runtime;
  # when a request is slow the only question that matters is which hop was slow.
  # The runtime already exports X-Ray segments (see the XRayTracing sid in
  # runtime.tf), so tracing here joins the same trace rather than starting a
  # blind one.
  tracing_config {
    mode = "Active"
  }

  # No reserved concurrency: this account's Lambda limit is the new-account
  # default of 10, so any reservation drops unreserved capacity below the
  # required minimum of 10 and PutFunctionConcurrency rejects it. That same
  # cap of 10 is currently the de-facto global backstop; the real guard is the
  # per-user rate limit (20 req/min by JWT sub) inside the Lambda. Once the
  # account limit is raised, restore:
  #   reserved_concurrent_executions = 10

  environment {
    variables = {
      AGENTCORE_AG_UI_URL   = local.bi_agui_url
      COPILOTKIT_AGENT_NAME = var.backend_pattern
      # The Function URL is authorization_type = NONE, so the Lambda verifies
      # the Cognito JWT itself. Without these it refuses to start.
      COGNITO_USER_POOL_ID = var.user_pool_id
      COGNITO_CLIENT_ID    = var.web_client_id
      # The single source of CORS truth — see the Function URL below.
      FRONTEND_ORIGIN = var.frontend_url
      # CopilotKit phones home anonymously by default; no outbound telemetry
      # from our runtime.
      COPILOTKIT_TELEMETRY_DISABLED = "true"
    }
  }

  depends_on = [aws_cloudwatch_log_group.bi_copilotkit]
}

resource "aws_lambda_function_url" "bi_copilotkit" {
  #checkov:skip=CKV_AWS_258: authorization_type=NONE is deliberate: IAM auth cannot work for a browser client. The Lambda verifies the Cognito JWT itself and fails closed. See the comments in this block and cognitoAuth in runtime.ts
  function_name      = aws_lambda_function.bi_copilotkit.function_name
  authorization_type = "NONE"
  invoke_mode        = "RESPONSE_STREAM"

  # No cors block here on purpose. CopilotKit's endpoint always emits
  # Access-Control-Allow-Origin and cannot be configured off, so declaring CORS
  # here too makes the browser see two values and reject every authenticated
  # response. The app owns CORS and pins the origin via FRONTEND_ORIGIN below.
  # (Browser-side restriction only either way — curl ignores CORS; the real
  # control is the JWT verification inside the Lambda.)
}

resource "aws_ssm_parameter" "bi_copilotkit_url" {
  #checkov:skip=CKV2_AWS_34: stores the public Function URL; nothing secret to encrypt
  name        = "/${var.stack_name_base}/copilotkit-runtime-url"
  type        = "String"
  value       = "${aws_lambda_function_url.bi_copilotkit.function_url}copilotkit"
  description = "CopilotKit runtime URL"
}

output "copilotkit_runtime_url" {
  description = "CopilotKit runtime URL for the frontend"
  value       = "${aws_lambda_function_url.bi_copilotkit.function_url}copilotkit"
}
