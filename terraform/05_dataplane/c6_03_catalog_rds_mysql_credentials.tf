# CHANGED: the course reads a secret named "retailstore-db-secret-1" that you
# are expected to create by hand first (nothing in the course repo creates it).
# Here Terraform generates the password and creates the secret, so nobody
# types or stores a password anywhere.
#
# The secret is JSON with the keys "username" and "password". Both RDS
# instances and the catalog/orders Helm charts (through the Secrets Store CSI
# driver) read these two keys.

resource "random_password" "retailstore_db" {
  length  = 24
  special = false # RDS rejects some special characters (/, @, ", space)
}

resource "aws_secretsmanager_secret" "retailstore_secret" {
  name        = "retailstore-db-secret-1"
  description = "Database credentials for the retail store catalog (MySQL) and orders (PostgreSQL) databases"

  # 0 = delete immediately on terraform destroy. The default 30-day recovery
  # window would block re-creating a secret with the same name.
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "retailstore_secret_value" {
  secret_id = aws_secretsmanager_secret.retailstore_secret.id
  secret_string = jsonencode({
    username = "mydbadmin"
    password = random_password.retailstore_db.result
  })
}

locals {
  retailstore_secret_json = jsondecode(aws_secretsmanager_secret_version.retailstore_secret_value.secret_string)
}

# REMOVED: the course's two "debug" outputs that exposed the DB username and
# password through `terraform output`.
