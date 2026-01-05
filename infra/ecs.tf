resource "aws_ecs_cluster" "main" {
  name = "${local.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_log_group" "n8n" {
  name              = "/ecs/${local.name_prefix}-n8n"
  retention_in_days = 7
  tags              = local.common_tags
}

# IAM: Execution role (pull image, write logs, inject secrets)
resource "aws_iam_role" "ecs_execution" {
  name = "${local.name_prefix}-ecs-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Allow ECS to fetch secrets referenced in task definition "secrets" block
resource "aws_iam_role_policy" "ecs_execution_secrets" {
  name = "${local.name_prefix}-ecs-execution-secrets"
  role = aws_iam_role.ecs_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = ["secretsmanager:GetSecretValue"]
      Resource = [
        aws_secretsmanager_secret.db_password.arn,
        aws_secretsmanager_secret.n8n_encryption_key.arn,
        aws_secretsmanager_secret.db_url.arn
      ]
    }]
  })
}

# IAM: Task role (what n8n can do at runtime; start minimal)
resource "aws_iam_role" "ecs_task" {
  name = "${local.name_prefix}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = local.common_tags
}

resource "aws_ecs_task_definition" "n8n" {
  family                   = "${local.name_prefix}-n8n"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = tostring(var.task_cpu)
  memory                   = tostring(var.task_memory)
  execution_role_arn       = aws_iam_role.ecs_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name      = "n8n"
      image     = var.n8n_image
      essential = true

      portMappings = [
        {
          containerPort = var.n8n_port
          protocol      = "tcp"
        }
      ]

      environment = [
        # DB config
        { name = "DB_TYPE",               value = "postgresdb" },
        { name = "DB_POSTGRESDB_HOST",    value = aws_db_instance.postgres.address },
        { name = "DB_POSTGRESDB_PORT",    value = "5432" },
        { name = "DB_POSTGRESDB_DATABASE",value = var.db_name },
        { name = "DB_POSTGRESDB_USER",    value = var.db_username },

        # Behind ALB with HTTPS
        { name = "N8N_PORT",             value = tostring(var.n8n_port) },
        { name = "N8N_PROTOCOL",         value = "https" },
        { name = "N8N_PROTOCOL",         value = "https" },
        { name = "N8N_HOST",             value = local.n8n_fqdn },
        { name = "N8N_EDITOR_BASE_URL",  value = "https://${local.n8n_fqdn}" },
        { name = "WEBHOOK_URL",          value = "https://${local.n8n_fqdn}/" },

        # Additional n8n settings to match your local setup
        { name = "N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS", value = "true" },
        { name = "N8N_RUNNERS_ENABLED",  value = "true" },
        { name = "NODE_ENV",             value = "production" },
        { name = "GENERIC_TIMEZONE",     value = "UTC" },
        { name = "TZ",                   value = "UTC" },

        # Recommended defaults
        { name = "N8N_LOG_LEVEL",          value = "info" },
        { name = "N8N_DIAGNOSTICS_ENABLED",value = "false" }
      ]

      secrets = [
        { name = "DB_POSTGRESDB_PASSWORD", valueFrom = aws_secretsmanager_secret.db_password.arn },
        { name = "N8N_ENCRYPTION_KEY",     valueFrom = aws_secretsmanager_secret.n8n_encryption_key.arn }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.n8n.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])

  tags = local.common_tags
}

resource "aws_ecs_service" "n8n" {
  name            = "${local.name_prefix}-n8n"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.n8n.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = aws_subnet.private[*].id
    security_groups = [aws_security_group.ecs.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.n8n.arn
    container_name   = "n8n"
    container_port   = var.n8n_port
  }

  depends_on = [aws_lb_listener.https]
  tags       = local.common_tags
}
