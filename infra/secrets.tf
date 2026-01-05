resource "random_password" "db_password" {
  length  = 32
  special = true
}

resource "aws_secretsmanager_secret" "db_password" {
  name        = "${local.name_prefix}-n8n-db-password"
  description = "n8n Postgres DB password"
  tags        = local.common_tags
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = random_password.db_password.result
}

resource "random_password" "n8n_encryption_key" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "n8n_encryption_key" {
  name        = "${local.name_prefix}-n8n-encryption-key"
  description = "n8n encryption key (must be stable across redeploys)"
  tags        = local.common_tags
}

resource "aws_secretsmanager_secret_version" "n8n_encryption_key" {
  secret_id     = aws_secretsmanager_secret.n8n_encryption_key.id
  secret_string = random_password.n8n_encryption_key.result
}

# Optional convenience output as a Secret (if you want a single URL too)
resource "aws_secretsmanager_secret" "db_url" {
  name        = "${local.name_prefix}-n8n-db-url"
  description = "n8n Postgres connection URL (optional convenience)"
  tags        = local.common_tags
}

resource "aws_secretsmanager_secret_version" "db_url" {
  secret_id = aws_secretsmanager_secret.db_url.id
  secret_string = format(
    "postgresql://%s:%s@%s:%d/%s",
    var.db_username,
    aws_secretsmanager_secret_version.db_password.secret_string,
    aws_db_instance.postgres.address,
    5432,
    var.db_name
  )
}
