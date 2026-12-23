# B3 - Application Load Balancer, B4 - Launch template and Auto Scaling group

# Newest standard Amazon Linux 2023 x86_64 image published by Amazon
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"] # excludes "minimal" images (no SSM agent)
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Runs once at first boot. replace() strips Windows line endings, which would break the script.
locals {
  user_data = replace(<<-EOT
    #!/bin/bash
    set -xe
    # Retry in case the network is not ready yet
    for i in 1 2 3 4 5; do dnf install -y httpd && break; sleep 15; done

    # IMDSv2: get a session token first, then read instance metadata
    TOKEN=$(curl -sX PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
    ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
    AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

    echo "<h1>AngkorShop</h1><p>Instance: $ID | AZ: $AZ</p>" > /var/www/html/index.html
    echo "OK" > /var/www/html/health
    systemctl enable --now httpd
  EOT
  , "\r", "")
}

resource "aws_launch_template" "web" {
  name_prefix            = "${local.name}-web-"
  image_id               = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.web.id]
  user_data              = base64encode(local.user_data)
  update_default_version = true

  # Existing Learner Lab role: temporary credentials for SSM, no access keys
  iam_instance_profile {
    name = "LabInstanceProfile"
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  monitoring {
    enabled = true # detailed monitoring: 1-minute metrics
  }

  # default_tags do not reach instances launched by Auto Scaling, so tag them here
  tag_specifications {
    resource_type = "instance"
    tags          = merge(local.common_tags, { Name = "${local.name}-web" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = local.common_tags
  }
}

resource "aws_lb" "web" {
  name               = "${local.name}-alb"
  internal           = false # internet-facing
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  depends_on = [aws_internet_gateway.main]
}

resource "aws_lb_target_group" "web" {
  name                 = "${local.name}-tg"
  port                 = 80
  protocol             = "HTTP"
  vpc_id               = aws_vpc.main.id
  deregistration_delay = 30 # faster replacement and destroy

  health_check {
    path                = "/health"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

resource "aws_autoscaling_group" "web" {
  name                      = "${local.name}-asg"
  min_size                  = 2
  max_size                  = 4
  desired_capacity          = 2
  vpc_zone_identifier       = aws_subnet.app[*].id
  target_group_arns         = [aws_lb_target_group.web.arn]
  health_check_type         = "ELB" # replace instances that fail /health
  health_check_grace_period = 300

  # Publish group metrics (InService count etc.) every minute
  metrics_granularity = "1Minute"
  enabled_metrics     = ["GroupDesiredCapacity", "GroupInServiceInstances", "GroupTotalInstances"]

  launch_template {
    id      = aws_launch_template.web.id
    version = aws_launch_template.web.latest_version
  }

  dynamic "tag" {
    for_each = merge(local.common_tags, { Name = "${local.name}-web" })
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  # Instances need the NAT route at boot to install the web server
  depends_on = [aws_route_table_association.app, aws_lb_listener.http]
}

# Target tracking: add or remove instances to keep average CPU near 50%
resource "aws_autoscaling_policy" "cpu" {
  name                   = "${local.name}-cpu-50"
  autoscaling_group_name = aws_autoscaling_group.web.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50
  }
}
