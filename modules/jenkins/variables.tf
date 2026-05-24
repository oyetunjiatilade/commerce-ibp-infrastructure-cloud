variable "my_ip" {
  description = "Your current IP address"
  default     = "0.0.0.0/0"
}
variable "instance_type" {
  description = "The type of EC2 instance to launch"
  default     = "t2.micro"
}

variable "env_prefix" {}

# variable "security_group_ids" {
#   description = "List of security groups to associate with the instance"
#   type        = list(string)
# }

variable "user_data_script_path" {
  description = "Path to the user data script"
  default     = "./user_data.sh"
}

variable "jenkins_ami" {
  description = "The AMI ID to use for the Jenkins instance"
}

variable "vpc_id" {
  description = "The ID of the VPC to launch the instance in"
}

variable "subnet_id" {
  description = "The ID of the subnet to launch the instance in"
}

variable "key_name" {
  description = "The name of the SSH key pair to use for the instance"
}

variable "volume_size" {
  description = "The size of the root EBS volume in GB"
#   default     = 30
}

variable "app_name" {}
variable "owner" {
  description = "Owner team"
  type        = string
}