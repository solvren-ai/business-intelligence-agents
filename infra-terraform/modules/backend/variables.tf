# Copyright Amazon.com, Inc. or its affiliates. All Rights Reserved.
# SPDX-License-Identifier: Apache-2.0

# =============================================================================
# Core Configuration
# =============================================================================

variable "stack_name_base" {
  description = "Base name for all resources."
  type        = string
}

variable "backend_pattern" {
  description = "Agent pattern to deploy."
  type        = string
  default     = "strands-single-agent"
}

variable "backend_deployment_type" {
  description = "Deployment type: 'docker' (container via ECR) or 'zip' (Python package via S3). Note: claude-agent-sdk patterns require 'docker'."
  type        = string
  default     = "docker"
}

variable "backend_network_mode" {
  description = "Network mode for AgentCore Runtime (PUBLIC or VPC)."
  type        = string
  default     = "PUBLIC"
}


# =============================================================================
# VPC Configuration (Required if backend_network_mode = VPC)
# =============================================================================

variable "backend_vpc_id" {
  description = "VPC ID for VPC network mode. Required when backend_network_mode is 'VPC'."
  type        = string
  default     = null
}

variable "backend_vpc_subnet_ids" {
  description = "List of subnet IDs for VPC network mode. Required when backend_network_mode is 'VPC'."
  type        = list(string)
  default     = []
}

variable "backend_vpc_security_group_ids" {
  description = "List of security group IDs for VPC network mode. Optional when backend_network_mode is 'VPC'. If omitted, a default security group is created."
  type        = list(string)
  default     = []
}

# =============================================================================
# Cognito Configuration (passed from cognito module)
# =============================================================================

variable "user_pool_id" {
  description = "Cognito User Pool ID."
  type        = string
}

variable "user_pool_arn" {
  description = "Cognito User Pool ARN."
  type        = string
}

variable "web_client_id" {
  description = "Cognito Web Client ID (for frontend OAuth)."
  type        = string
}

# =============================================================================
# Amplify Configuration (passed from amplify module)
# =============================================================================

variable "frontend_url" {
  description = "Frontend URL for CORS and callback configuration."
  type        = string
}

variable "cognito_domain_url" {
  description = "Cognito domain URL for OAuth token endpoint."
  type        = string
}

# =============================================================================
# Optional Configuration
# =============================================================================

variable "container_uri" {
  description = "Container image URI. If not provided, ECR repository will be created."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 7
}



# BI: model ids are per-install because which Anthropic models an account can
# invoke depends on its AWS Marketplace subscriptions. Run
# scripts/preflight.py to see which are available in a given account.
variable "bi_chat_model_id" {
  description = "Bedrock model id for the top-level chat agent."
  type        = string
  default     = "us.anthropic.claude-sonnet-4-6"
}

variable "bi_research_model_id" {
  description = "Bedrock model id for the financial and competitive research sub-agents."
  type        = string
  default     = "us.anthropic.claude-haiku-4-5-20251001-v1:0"
}

variable "bi_synthesis_model_id" {
  description = "Bedrock model id for the analyst (TAI report) and innovator."
  type        = string
  default     = "us.anthropic.claude-sonnet-4-6"
}

# BI: web search provider. DuckDuckGo (the keyless default) returns nothing for
# most companies; set a Tavily key for real research. See README "Search".
variable "search_api_key" {
  description = "API key for the web search provider. Empty = keyless DuckDuckGo fallback."
  type        = string
  default     = ""
  sensitive   = true
}

variable "search_provider" {
  description = "Search provider: agentcore (managed, no key, $7/1k queries), tavily (needs search_api_key), or duckduckgo (keyless, poor coverage). Defaults to tavily when a key is set, else duckduckgo."
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "agentcore", "tavily", "duckduckgo"], var.search_provider)
    error_message = "search_provider must be one of: agentcore, tavily, duckduckgo."
  }
}
