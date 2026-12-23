# B5 - Private RDS MySQL

# RDS requires subnets in at least two AZs, even for a Single-AZ instance
resource "aws_db_subnet_group" "main" {
  name       = "${local.name}-db-subnets"
  subnet_ids = aws_subnet.db[*].id
}

resource "aws_db_instance" "main" {
  identifier        = "${local.name}-db"
  engine            = "mysql"
  engine_version    = "8.4"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp2"
  storage_encrypted = true # encryption at rest

  db_name  = "angkorshop"
  username = "admin"
  password = var.db_password # from TF_VAR_db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = false # blocked in Learner Lab; design only

  backup_retention_period = 1 # automated backups and point-in-time recovery
  copy_tags_to_snapshot   = true
  skip_final_snapshot     = true # required so terraform destroy succeeds
  deletion_protection     = false
  apply_immediately       = true
}
