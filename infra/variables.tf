variable "aws_region" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_a_cidr" {
  type = string
}

variable "public_subnet_b_cidr" {
  type = string
}

variable "scripts_bucket_base_name" {
  type = string
}

variable "output_bucket_base_name" {
  type = string
}

variable "db_identifier_base_name" {
  type = string
}

variable "glue_job_base_name" {
  type = string
}

variable "vpc_name_base_name" {
  type = string
}

variable "security_group_base_name" {
  type = string
}

variable "internet_gateway_base_name" {
  type = string
}

variable "public_subnet_base_name" {
  type = string
}

variable "route_table_base_name" {
  type = string
}

variable "db_subnet_group_base_name" {
  type = string
}

variable "glue_role_base_name" {
  type = string
}

variable "glue_connection_base_name" {
  type = string
}

variable "db_allocated_storage" {
  type = number
}

variable "db_engine" {
  type = string
}

variable "db_engine_version" {
  type = string
}

variable "db_instance_class" {
  type = string
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_port" {
  type = number
}
