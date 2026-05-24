###############################################################################
# Locals
###############################################################################

locals {
  name_prefix = "${var.commerce_app_name}-${var.tier}-${var.environment}"

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Tier        = var.tier
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Instance security group
#
# IMPORTANT: Do NOT add inline ingress {} blocks here. Inline ingress blocks
# claim authoritative ownership of the SG's entire ingress rule set, which
# conflicts with the side-car aws_vpc_security_group_ingress_rule resources
# below and causes perpetual drift (Terraform repeatedly revokes the side-car
# rules to match the inline list). All ingress is managed as separate
# resources so each rule has clear, independent ownership.
#
# Inline egress is fine - egress and ingress are managed independently by
# the provider.
###############################################################################

resource "aws_security_group" "instance" {
  name        = "${local.name_prefix}-instance-sg"
  description = "SG for ${var.tier} EC2s. Ingress rules managed as separate aws_vpc_security_group_ingress_rule resources."
  vpc_id      = var.vpc_id

  egress {
    description = "All outbound; instances need internet via NAT for package installs, AWS APIs, etc."
    from_port   = 0
    to_port     = 0
    protocol    = "-1" // -1 means "all protocols"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-instance-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

###############################################################################
# Ingress rules - all separate side-car resources
###############################################################################

# 1) Allow the ALB SG to reach the instances on target_port
resource "aws_vpc_security_group_ingress_rule" "from_alb" {
  security_group_id            = aws_security_group.instance.id
  referenced_security_group_id = var.alb_security_group_id
  from_port                    = var.target_port
  to_port                      = var.target_port
  ip_protocol                  = "tcp"
  description                  = "Allow ${var.tier} ALB to reach instances on ${var.target_port}"

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-from-alb-${var.target_port}" }
  )
}

# 2) Allow OpenVPN SSH access (port 22)
resource "aws_vpc_security_group_ingress_rule" "openvpn_ssh" {
  security_group_id = aws_security_group.instance.id
  cidr_ipv4         = "172.0.0.0/8"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "Allow OpenVPN - SSH Access to reach instances"

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-openvpn-ssh" }
  )
}

# 3) Allow OpenVPN MySQL access (port 3306)
resource "aws_vpc_security_group_ingress_rule" "openvpn_mysql" {
  security_group_id = aws_security_group.instance.id
  cidr_ipv4         = "172.0.0.0/8"
  from_port         = 3306
  to_port           = 3306
  ip_protocol       = "tcp"
  description       = "Allow Open-VPN MySQL Access to reach instances"

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-openvpn-mysql" }
  )
}

###############################################################################
# Auto Scaling Group
###############################################################################

resource "aws_autoscaling_group" "this" {
  name                = "${local.name_prefix}-asg"
  vpc_zone_identifier = var.private_subnet_ids

  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  health_check_type         = var.health_check_type
  health_check_grace_period = var.health_check_grace_period
  termination_policies      = var.termination_policies

  launch_template {
    id      = var.launch_template_id
    version = var.launch_template_version
  }

  target_group_arns = [var.target_group_arn]

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = var.instance_refresh_min_healthy_percentage
      instance_warmup        = var.health_check_grace_period
    }
  }

  dynamic "tag" {
    for_each = local.common_tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  tag {
    key                 = "Name"
    value               = "${local.name_prefix}-instance"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }

  depends_on = [
    aws_vpc_security_group_ingress_rule.from_alb,
    aws_vpc_security_group_ingress_rule.openvpn_ssh,
    aws_vpc_security_group_ingress_rule.openvpn_mysql,
  ]
}

###############################################################################
# Target-tracking scaling policy on average CPU utilization
###############################################################################

resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "${local.name_prefix}-cpu-target-tracking"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value     = var.cpu_target_value
    disable_scale_in = false
  }
}
