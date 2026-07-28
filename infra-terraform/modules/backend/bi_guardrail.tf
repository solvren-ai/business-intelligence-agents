# BI: Bedrock Guardrail applied to every model in the BI pipeline
# (tools/business_analysis.py reads BEDROCK_GUARDRAIL_ID/VERSION from env).
# Content filters + prompt-attack detection; denied topics/PII rules can be
# added here later without touching agent code.

resource "aws_bedrock_guardrail" "bi_agent" {
  name                      = "${var.stack_name_base}-guardrail"
  blocked_input_messaging   = "[Input blocked by content guardrail.]"
  blocked_outputs_messaging = "[Output blocked by content guardrail.]"

  content_policy_config {
    filters_config {
      type            = "HATE"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "INSULTS"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "SEXUAL"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "VIOLENCE"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "MISCONDUCT"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "PROMPT_ATTACK"
      input_strength  = "HIGH"
      output_strength = "NONE"
    }
  }
}

resource "aws_bedrock_guardrail_version" "bi_agent" {
  guardrail_arn = aws_bedrock_guardrail.bi_agent.guardrail_arn
  description   = "Managed by Terraform"
}

# Allow the AgentCore Runtime role to apply the guardrail on model calls.
data "aws_iam_policy_document" "bi_guardrail" {
  statement {
    sid       = "GuardrailAccess"
    effect    = "Allow"
    actions   = ["bedrock:ApplyGuardrail"]
    resources = [aws_bedrock_guardrail.bi_agent.guardrail_arn]
  }
}

resource "aws_iam_role_policy" "bi_guardrail" {
  name   = "${var.stack_name_base}-bi-guardrail"
  role   = aws_iam_role.runtime.id
  policy = data.aws_iam_policy_document.bi_guardrail.json
}
