# B8 - Security group chain: internet -> alb-sg -> web-sg -> db-sg
# No group opens port 22; shell commands go through SSM instead.

resource "aws_security_group" "alb" {
  name        = "alb-sg"
  description = "HTTP from the internet to the ALB"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP to targets inside the VPC only"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = { Name = "alb-sg" }
}

resource "aws_security_group" "web" {
  name        = "web-sg"
  description = "HTTP from the ALB only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP from alb-sg"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Outbound needed for package installs, SSM and the database
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "web-sg" }
}

# No egress rule: replies are allowed automatically (security groups are stateful)
resource "aws_security_group" "db" {
  name        = "db-sg"
  description = "MySQL from web servers only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "MySQL from web-sg"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  tags = { Name = "db-sg" }
}
