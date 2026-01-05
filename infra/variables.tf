variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-2"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "ai-agents"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-2a", "us-east-2b"]
}

variable "n8n_image" {
  type        = string
  description = "Full ECR image URI including tag (set by CI/CD). Example: <acct>.dkr.ecr.<region>.amazonaws.com/repo:sha-abc"
}

variable "n8n_port" {
  type    = number
  default = 5678
}

# RDS (note: passwords in tfvars is OK for dev, but secrets manager is better)
variable "db_name" {
  type        = string
  default     = "n8n"
  description = "Database name"
}

variable "db_username" {
  description = "Database username"
  type        = string
  sensitive   = true
  default     = "n8n"
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_engine_version" {
  type    = string
  default = "16.3"
}

# Fargate sizing
variable "task_cpu" {
  type    = number
  default = 512
}

variable "task_memory" {
  type    = number
  default = 1024
}

variable "desired_count" {
  type    = number
  default = 1
}

variable "allowed_cidrs" {
  description = "CIDRs allowed to access the ALB (HTTP/HTTPS)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "domain_name" {
  description = "Domain name for the application"
  type        = string
}

variable "subdomain" {
  description = "Subdomain for n8n"
  type        = string
  default     = "n8n"
}

variable "ssl_certificate_arn" {
  description = "ARN of SSL certificate in ACM (optional - will create one if not provided)"
  type        = string
  default     = ""
}

variable "alb_healthcheck_path" {
  description = "ALB health check path for n8n"
  type        = string
  default     = "/"
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (cheaper, not HA). true recommended for dev."
  type        = bool
  default     = true
}
