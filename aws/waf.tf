resource "aws_wafv2_web_acl" "game" {
  provider = aws.us_east_1

  name  = "beumerang-foufou-cloudfront"
  scope = "CLOUDFRONT"

  # Count mode observes traffic without blocking players during the prototype.
  default_action {
    allow {}
  }

  rule {
    name     = "RateLimitForwardedClient"
    priority = 1

    action {
      count {}
    }

    statement {
      rate_based_statement {
        limit                 = var.waf_rate_limit
        aggregate_key_type    = "FORWARDED_IP"
        evaluation_window_sec = var.waf_evaluation_window_sec

        forwarded_ip_config {
          header_name       = "X-Forwarded-For"
          fallback_behavior = "NO_MATCH"
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "BeumerangRateLimit"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "BeumerangWaf"
    sampled_requests_enabled   = true
  }

  tags = {
    Name = "beumerang-foufou-cloudfront"
  }
}

# CloudFront-scoped WAF logs must use a log group in us-east-1.
# CloudWatch Logs encrypts log groups at rest with the AWS managed logs key by default.
resource "aws_cloudwatch_log_group" "waf" {
  provider = aws.us_east_1

  name              = "aws-waf-logs-beumerang-foufou"
  retention_in_days = 30

  tags = {
    Name = "beumerang-foufou-waf-logs"
  }
}

resource "aws_wafv2_web_acl_logging_configuration" "game" {
  provider = aws.us_east_1

  resource_arn            = aws_wafv2_web_acl.game.arn
  log_destination_configs = [aws_cloudwatch_log_group.waf.arn]

  redacted_fields {
    single_header {
      name = "authorization"
    }
  }

  redacted_fields {
    single_header {
      name = "cookie"
    }
  }
}
