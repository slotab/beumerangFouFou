output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.game.id
}

output "public_ip" {
  description = "Public IP address of the game server"
  value       = aws_instance.game.public_ip
}

output "websocket_url" {
  description = "URL to enter in the game's online menu"
  value       = "ws://${aws_instance.game.public_ip}:9080"
}

output "deployment_log_command" {
  description = "Command to inspect the first-boot deployment log over SSH"
  value       = "ssh ubuntu@${aws_instance.game.public_ip} 'sudo tail -f /var/log/beumerang-deploy.log'"
}

output "secure_websocket_url" {
  description = "WSS URL to enter in the browser game's online menu"
  value       = "wss://${aws_cloudfront_distribution.game_websocket.domain_name}"
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution protecting the WebSocket endpoint"
  value       = aws_cloudfront_distribution.game_websocket.id
}

output "cloudfront_logs_bucket" {
  description = "Encrypted S3 bucket receiving CloudFront access logs"
  value       = aws_s3_bucket.cloudfront_logs.bucket
}

output "waf_log_group" {
  description = "CloudWatch Logs log group receiving redacted WAF logs"
  value       = aws_cloudwatch_log_group.waf.name
}
