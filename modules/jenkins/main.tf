data "aws_ami" "ubuntu_jammy" {
  most_recent = true

  owners = ["099720109477"] 

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_key_pair" "jenkins_key_pair" {
  key_name = var.key_name
}

data "aws_iam_instance_profile" "iam_profile" {
  name = "mcultivo-s3-read-config"
}

 resource "aws_security_group" "mcultivo-sg" {
  name        = "${var.owner}-commerce-sg"
  description = "Security group for ${var.owner} app"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

 
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "TCP"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "TCP"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    prefix_list_ids = []
  }

  tags = {
    Name = "${var.owner}-commerce-sg"
  }
}


resource "aws_instance" "jenkins_instance" {
  ami           = data.aws_ami.ubuntu_jammy.id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id
  vpc_security_group_ids = [aws_security_group.mcultivo-sg.id]
  associate_public_ip_address = true
  key_name = var.key_name
  iam_instance_profile = data.aws_iam_instance_profile.iam_profile.name

  user_data = file("${var.user_data_script_path}")
  user_data_replace_on_change = true

  root_block_device {
  volume_size = var.volume_size
  volume_type = "gp3"
  encrypted   = true
}

  tags = {
    Name = "${var.env_prefix}-jenkins-instance"
  }
}

resource "aws_eip" "jenkins_eip" {
  instance = aws_instance.jenkins_instance.id
}

data "aws_route53_zone" "selected" {
  name         = "mcultivo.com."
}

resource "aws_route53_record" "jenkins_route_53" {
  zone_id = data.aws_route53_zone.selected.zone_id
  name    = "${var.app_name}.${data.aws_route53_zone.selected.name}"
  type    = "A"
  ttl     = "300"
  records = [aws_eip.jenkins_eip.public_ip]
}


# output lets you display values after the execution of terraform apply, Output is a function that displays values after the execution of terraform apply


