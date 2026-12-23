# B9 - the four required outputs
output "alb_dns_name" {
  value = aws_lb.web.dns_name
}

output "asg_name" {
  value = aws_autoscaling_group.web.name
}

output "rds_endpoint" {
  value = aws_db_instance.main.endpoint # host:3306
}

output "bucket_name" {
  value = terraform_data.images_bucket.output.bucket
}

# Extra outputs used by the test commands
output "db_identifier" {
  value = aws_db_instance.main.identifier
}

output "db_subnet_group_name" {
  value = aws_db_subnet_group.main.name
}

output "db_sg_id" {
  value = aws_security_group.db.id
}

output "web_sg_id" {
  value = aws_security_group.web.id
}

output "target_group_arn" {
  value = aws_lb_target_group.web.arn
}

output "unhealthy_alarm_name" {
  value = aws_cloudwatch_metric_alarm.unhealthy_hosts.alarm_name
}
