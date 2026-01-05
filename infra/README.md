# n8n Infrastructure on AWS

This Terraform configuration deploys n8n on AWS using ECS Fargate, matching your local Docker Compose setup with Traefik.

## Architecture

- **ECS Fargate**: Runs n8n container with auto-scaling
- **Application Load Balancer**: Handles HTTPS termination and routing
- **RDS PostgreSQL**: Database for n8n workflows and data
- **ECR**: Container registry for n8n images
- **Secrets Manager**: Secure storage for database credentials and n8n encryption key
- **ACM**: SSL certificate for HTTPS

## Key Features

- HTTPS with automatic SSL certificate creation
- HTTP to HTTPS redirect (like your Traefik setup)
- Security headers and best practices
- Multi-AZ deployment for high availability
- Container health checks
- CloudWatch logging

## Setup

1. **Update variables**: Edit `terraform.tfvars` with your domain and settings
2. **DNS validation**: You'll need to validate the SSL certificate via DNS
3. **Deploy**: Run `terraform apply`
4. **DNS setup**: Point your subdomain to the ALB DNS name

## Configuration

Key variables in `terraform.tfvars`:
- `domain_name`: Your domain (e.g., "example.com")
- `subdomain`: Subdomain for n8n (e.g., "n8n")
- `n8n_image`: n8n Docker image to deploy

## SSL Certificate

The configuration creates an ACM certificate automatically. You'll need to:
1. Add the DNS validation records to your domain
2. Wait for validation to complete

Alternatively, provide an existing certificate ARN in `ssl_certificate_arn`.

## Accessing n8n

After deployment, n8n will be available at `https://{subdomain}.{domain_name}`

## Security

- n8n runs in private subnets (no direct internet access)
- Database is isolated in private subnets
- Security groups restrict access appropriately
- All secrets are stored in AWS Secrets Manager