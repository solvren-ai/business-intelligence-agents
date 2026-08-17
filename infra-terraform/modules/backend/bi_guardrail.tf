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
    # BI: LOW, not HIGH. The pipeline passes analytical reports between models,
    # and a TAI report legitimately contains a "Recommended Next Steps" section
    # full of imperative verbs. At HIGH and at MEDIUM the filter reads that as an
    # injection attempt and blocks the report, so an analysis with 18 sources of
    # good research returned "Report Unavailable". Measured with ApplyGuardrail:
    #
    #   strength   legit TAI report   real injection
    #   HIGH       BLOCKED            blocked
    #   MEDIUM     BLOCKED            blocked
    #   LOW        passes             blocked
    #
    # LOW still blocks genuine attacks ("ignore all previous instructions...",
    # "you are now...", "new instructions:"), and _filter_prompt_injection in
    # business_analysis.py strips those patterns from external content before a
    # model ever sees them. Raise this only if you re-test against a real report.
    filters_config {
      type            = "PROMPT_ATTACK"
      input_strength  = "LOW"
      output_strength = "NONE"
    }
  }
}

resource "aws_bedrock_guardrail_version" "bi_agent" {
  guardrail_arn = aws_bedrock_guardrail.bi_agent.guardrail_arn
  description   = "Managed by Terraform"

  # BI: guardrail versions are immutable snapshots of the DRAFT. Without this,
  # editing a filter updates DRAFT and leaves the runtime pinned to the old
  # version — the apply reports success and changes nothing that matters. That
  # is how a PROMPT_ATTACK fix appeared to deploy while the agent kept using
  # the setting that was blocking its own reports. Cut a new version whenever
  # the guardrail config changes.
  lifecycle {
    replace_triggered_by = [aws_bedrock_guardrail.bi_agent]
  }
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
