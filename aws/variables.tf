variable "aws_region" {
  description = "AWS region for the game instance"
  type        = string
  default     = "us-east-1"
}

variable "project_repo_url" {
  description = "HTTPS URL of the Git repository containing this project"
  type        = string
}

variable "project_ref" {
  description = "Git branch, tag, or commit to deploy"
  type        = string
  default     = "main"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "Optional custom AMI ID; leave empty to use Ubuntu 22.04"
  type        = string
  default     = ""
}

variable "key_name" {
  description = "Optional existing EC2 key pair name for SSH"
  type        = string
  default     = ""
}

variable "allowed_cidr" {
  description = "CIDR allowed to reach the Godot WebSocket port"
  type        = string
  default     = "0.0.0.0/0"
}

variable "ssh_cidr" {
  description = "Optional CIDR allowed to reach SSH; empty disables SSH ingress"
  type        = string
  default     = ""
}
