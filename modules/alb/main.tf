###############################################################################
# Locals
###############################################################################

locals {
  name_prefix = "${var.commerce_app_name}-${var.environment}"

  common_tags = {
    Environment = var.environment
    Owner       = var.owner
    Terraform   = true
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Data sources
###############################################################################

# Regional ELB account used in the bucket policy for legacy access-log delivery.
# (Newer ELBs use the delivery.logs.amazonaws.com service principal; we grant both
# so this works regardless of how AWS routes deliveries in the future.)
data "aws_elb_service_account" "main" {}

###############################################################################
# S3 bucket for ALB access logs
###############################################################################

resource "aws_s3_bucket" "access_logs" {
  bucket        = "${local.name_prefix}-alb-access-logs"
  force_destroy = var.access_logs_bucket_force_destroy

  tags = merge(
    local.common_tags,
    {
      Name    = "${local.name_prefix}-alb-access-logs"
      Purpose = "alb-access-logs"
    }
  )
}

resource "aws_s3_bucket_public_access_block" "access_logs" {
  bucket                  = aws_s3_bucket.access_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    id     = "expire-old-access-logs"
    status = "Enabled"

    filter {}

    expiration {
      days = var.access_logs_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

resource "aws_s3_bucket_policy" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowELBAccountToPutAccessLogs"
        Effect    = "Allow"
        Principal = { AWS = data.aws_elb_service_account.main.arn }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.access_logs.arn}/*"
      },
      {
        Sid       = "AllowLogDeliveryServicePutObject"
        Effect    = "Allow"
        Principal = { Service = "delivery.logs.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.access_logs.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Sid       = "AllowLogDeliveryServiceAclCheck"
        Effect    = "Allow"
        Principal = { Service = "delivery.logs.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = aws_s3_bucket.access_logs.arn
      }
    ]
  })
}

###############################################################################
# Security groups - one per ALB
#
# Egress is intentionally wide open. An ALB only initiates connections to targets
# registered in its target groups, and the instance security group is responsible
# for restricting which sources can talk to the EC2 (it should allow ingress on
# 443 only from the matching ALB security group ID exported here).
###############################################################################

resource "aws_security_group" "frontend_alb" {
  name        = "${local.name_prefix}-frontend-alb-sg"
  description = "Ingress 80/443 from the internet for the frontend ALB"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from the internet (redirected to HTTPS)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from the internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound; ALB only talks to registered targets"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-frontend-alb-sg"
      Tier = "frontend"
    }
  )
}

resource "aws_security_group" "backend_alb" {
  name        = "${local.name_prefix}-backend-alb-sg"
  description = "Ingress 80/443 from the internet for the backend ALB"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from the internet (redirected to HTTPS)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from the internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound; ALB only talks to registered targets"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-backend-alb-sg"
      Tier = "backend"
    }
  )
}

###############################################################################
# Frontend ALB
###############################################################################

resource "aws_lb" "frontend" {
  name               = "${local.name_prefix}-frontend-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.frontend_alb.id]
  subnets            = var.public_subnet_ids

  idle_timeout                     = var.idle_timeout
  enable_deletion_protection       = var.enable_deletion_protection
  enable_http2                     = var.enable_http2
  enable_cross_zone_load_balancing = var.enable_cross_zone_load_balancing
  drop_invalid_header_fields       = var.drop_invalid_header_fields

  access_logs {
    bucket  = aws_s3_bucket.access_logs.id
    prefix  = "frontend"
    enabled = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-frontend-alb"
      Tier = "frontend"
    }
  )

  depends_on = [aws_s3_bucket_policy.access_logs]
}

resource "aws_lb_target_group" "frontend" {
  name        = "${local.name_prefix}-frontend-tg"
  port        = var.frontend_target_port
  protocol    = "HTTPS"
  target_type = "instance"
  vpc_id      = var.vpc_id

  deregistration_delay = var.deregistration_delay

  health_check {
    enabled             = true
    path                = var.frontend_health_check_path
    port                = "traffic-port"
    protocol            = "HTTPS"
    interval            = var.health_check.interval
    timeout             = var.health_check.timeout
    healthy_threshold   = var.health_check.healthy_threshold
    unhealthy_threshold = var.health_check.unhealthy_threshold
    matcher             = var.health_check.matcher
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-frontend-tg"
      Tier = "frontend"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# HTTP:80 -> 301 redirect to HTTPS:443
resource "aws_lb_listener" "frontend_http" {
  load_balancer_arn = aws_lb.frontend.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-frontend-http-listener" }
  )
}

# HTTPS:443 -> forward to frontend target group
resource "aws_lb_listener" "frontend_https" {
  load_balancer_arn = aws_lb.frontend.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-frontend-https-listener" }
  )
}

###############################################################################
# Backend ALB
###############################################################################

resource "aws_lb" "backend" {
  name               = "${local.name_prefix}-backend-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.backend_alb.id]
  subnets            = var.public_subnet_ids

  idle_timeout                     = var.idle_timeout
  enable_deletion_protection       = var.enable_deletion_protection
  enable_http2                     = var.enable_http2
  enable_cross_zone_load_balancing = var.enable_cross_zone_load_balancing
  drop_invalid_header_fields       = var.drop_invalid_header_fields

  access_logs {
    bucket  = aws_s3_bucket.access_logs.id
    prefix  = "backend"
    enabled = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-backend-alb"
      Tier = "backend"
    }
  )

  depends_on = [aws_s3_bucket_policy.access_logs]
}

resource "aws_lb_target_group" "backend" {
  name        = "${local.name_prefix}-backend-tg"
  port        = var.backend_target_port
  protocol    = "HTTPS"
  target_type = "instance"
  vpc_id      = var.vpc_id

  deregistration_delay = var.deregistration_delay

  health_check {
    enabled             = true
    path                = var.backend_health_check_path
    port                = "traffic-port"
    protocol            = "HTTPS"
    interval            = var.health_check.interval
    timeout             = var.health_check.timeout
    healthy_threshold   = var.health_check.healthy_threshold
    unhealthy_threshold = var.health_check.unhealthy_threshold
    matcher             = var.health_check.matcher
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-backend-tg"
      Tier = "backend"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# HTTP:80 -> 301 redirect to HTTPS:443
resource "aws_lb_listener" "backend_http" {
  load_balancer_arn = aws_lb.backend.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-backend-http-listener" }
  )
}

# HTTPS:443 -> forward to backend target group
resource "aws_lb_listener" "backend_https" {
  load_balancer_arn = aws_lb.backend.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend.arn
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.name_prefix}-backend-https-listener" }
  )
}
