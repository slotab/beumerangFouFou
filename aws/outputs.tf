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
