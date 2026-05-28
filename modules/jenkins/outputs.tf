output "aws_eip" {
  value = aws_eip.jenkins_eip
}
output "private_ip" {
  value = aws_instance.jenkins_instance.private_ip
}
output "route53_record" {
  value = aws_route53_record.jenkins_route_53
}
output "route53" {
  value = data.aws_route53_zone.selected
}
output "aws_ami" {
  value = data.aws_ami.ubuntu_jammy
}

output "aws_key_pair" {
  value = data.aws_key_pair.jenkins_key_pair
}

output "iam_instance_profile" {
  value = data.aws_iam_instance_profile.iam_profile
}
output "security_group_id" {
  description = "Security group ID attached to the Jenkins EC2 instance. Useful for granting Jenkins access to other resources (e.g. RDS) without exposing them publicly."
  value       = aws_security_group.mcultivo-sg.id
}
