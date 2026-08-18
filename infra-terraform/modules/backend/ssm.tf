# Copyright Amazon.com, Inc. or its affiliates. All Rights Reserved.
# SPDX-License-Identifier: Apache-2.0

# =============================================================================
# SSM Parameters & Secrets Manager
# Maps to: backend-stack.ts createRuntimeSSMParameters() + createCognitoSSMParameters()
# =============================================================================

# -----------------------------------------------------------------------------
# SSM Parameters
# Store configuration values for cross-stack references and frontend access
# -----------------------------------------------------------------------------

resource "aws_ssm_parameter" "runtime_arn" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/runtime-arn"
  description = "AgentCore Runtime ARN"
  type        = "String"
  value       = aws_bedrockagentcore_agent_runtime.main.agent_runtime_arn

}

resource "aws_ssm_parameter" "cognito_user_pool_id" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/cognito-user-pool-id"
  description = "Cognito User Pool ID"
  type        = "String"
  value       = var.user_pool_id

}

resource "aws_ssm_parameter" "cognito_user_pool_client_id" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/cognito-user-pool-client-id"
  description = "Cognito User Pool Client ID"
  type        = "String"
  value       = var.web_client_id

}

resource "aws_ssm_parameter" "machine_client_id" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/machine_client_id"
  description = "Machine Client ID for M2M authentication"
  type        = "String"
  value       = aws_cognito_user_pool_client.machine.id

}

resource "aws_ssm_parameter" "cognito_provider" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/cognito_provider"
  description = "Cognito domain URL for token endpoint"
  type        = "String"
  value       = var.cognito_domain_url

}

resource "aws_ssm_parameter" "gateway_url" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  name        = "${local.ssm_parameter_prefix}/gateway_url"
  description = "AgentCore Gateway URL"
  type        = "String"
  value       = aws_bedrockagentcore_gateway.main.gateway_url

}

# Agent Code Bucket (zip mode only) - matches CDK's AgentCodeBucketNameParam
resource "aws_ssm_parameter" "agent_code_bucket" {
  #checkov:skip=CKV2_AWS_34: non-secret identifier (ARN/ID/URL); SecureString would add a KMS key and cost for a value that is already public
  count = local.is_zip ? 1 : 0

  name        = "${local.ssm_parameter_prefix}/agent-code-bucket"
  description = "S3 bucket for agent code deployment packages"
  type        = "String"
  value       = aws_s3_bucket.agent_code[0].id

}

# -----------------------------------------------------------------------------
# Secrets Manager - Machine Client Secret
# Store the machine client secret securely
# -----------------------------------------------------------------------------

resource "aws_secretsmanager_secret" "machine_client_secret" {
  #checkov:skip=CKV2_AWS_57: no automatic rotation: the value is the Cognito M2M client secret, rotated by recreating the client, not by a rotation Lambda
  #checkov:skip=CKV_AWS_149: default AWS-managed key is sufficient
  name        = "${local.ssm_parameter_prefix}/machine_client_secret"
  description = "Machine Client Secret for M2M authentication"

}

resource "aws_secretsmanager_secret_version" "machine_client_secret" {
  secret_id     = aws_secretsmanager_secret.machine_client_secret.id
  secret_string = aws_cognito_user_pool_client.machine.client_secret
}
