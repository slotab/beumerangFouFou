data "aws_ec2_managed_prefix_list" "cloudfront_origin_facing" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

data "aws_cloudfront_cache_policy" "caching_disabled" {
  provider = aws.us_east_1
  name     = "Managed-CachingDisabled"
}

data "aws_cloudfront_origin_request_policy" "all_viewer" {
  provider = aws.us_east_1
  name     = "Managed-AllViewer"
}

data "aws_cloudfront_response_headers_policy" "security_headers" {
  provider = aws.us_east_1
  name     = "Managed-SecurityHeadersPolicy"
}

locals {
  websocket_origin_id = "beumerang-ec2"
}

resource "aws_cloudfront_distribution" "game_websocket" {
  provider = aws.us_east_1

  enabled         = true
  comment         = "Beumerang Foufou secure WebSocket entry point"
  http_version    = "http1.1"
  is_ipv6_enabled = true
  web_acl_id      = aws_wafv2_web_acl.game.arn

  origin {
    origin_id   = local.websocket_origin_id
    domain_name = aws_instance.game.public_dns

    custom_origin_config {
      http_port                = 80
      https_port               = 443
      origin_protocol_policy   = "http-only"
      origin_ssl_protocols     = ["TLSv1.2"]
      origin_read_timeout      = 120
      origin_keepalive_timeout = 5
    }
  }

  default_cache_behavior {
    target_origin_id           = local.websocket_origin_id
    viewer_protocol_policy     = "https-only"
    allowed_methods            = ["GET", "HEAD", "OPTIONS"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = false
    cache_policy_id            = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.all_viewer.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security_headers.id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    # The default CloudFront certificate uses its automatic TLSv1 policy.
    # A custom domain + ACM is required to enforce a TLS 1.2+ security policy.
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "beumerang-foufou-websocket"
  }
}
