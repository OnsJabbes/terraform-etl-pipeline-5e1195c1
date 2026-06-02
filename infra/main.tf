
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-etl-pipeline-pthf1f9u"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-etl-pipeline-pthf1f9u"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

resource "random_string" "suffix" {
  length  = 18
  upper   = false
  special = false
}

locals {
  random_suffix = random_string.suffix.result
  common_tags = {
    ManagedBy = "Terraform"
    Project   = "etl-architecture"
  }
  scripts_bucket_name = "${var.scripts_bucket_base_name}-${local.random_suffix}"
  output_bucket_name  = "${var.output_bucket_base_name}-${local.random_suffix}"
  db_identifier       = "${var.db_identifier_base_name}-${local.random_suffix}"
  glue_job_name       = "${var.glue_job_base_name}-${local.random_suffix}"
  vpc_name            = "${var.vpc_name_base_name}-${local.random_suffix}"
  sg_name             = "${var.security_group_base_name}-${local.random_suffix}"
  test_script_key     = "glue/test_etl_script.py"
}

resource "aws_vpc" "etl" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = local.vpc_name
  })
}

resource "aws_internet_gateway" "etl" {
  vpc_id = aws_vpc.etl.id

  tags = merge(local.common_tags, {
    Name = "${var.internet_gateway_base_name}-${local.random_suffix}"
  })
}

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.etl.id
  cidr_block              = var.public_subnet_a_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${var.public_subnet_base_name}-a-${local.random_suffix}"
  })
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.etl.id
  cidr_block              = var.public_subnet_b_cidr
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${var.public_subnet_base_name}-b-${local.random_suffix}"
  })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.etl.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.etl.id
  }

  tags = merge(local.common_tags, {
    Name = "${var.route_table_base_name}-${local.random_suffix}"
  })
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "etl" {
  name        = local.sg_name
  description = "Minimal security group for RDS and Glue within one VPC"
  vpc_id      = aws_vpc.etl.id

  ingress {
    description = "MySQL from within the security group"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    self        = true
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = local.sg_name
  })
}

resource "aws_s3_bucket" "scripts" {
  bucket        = local.scripts_bucket_name
  force_destroy = true

  tags = merge(local.common_tags, {
    Name    = local.scripts_bucket_name
    Purpose = "glue-scripts"
  })
}

resource "aws_s3_bucket_versioning" "scripts" {
  bucket = aws_s3_bucket.scripts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "scripts" {
  bucket = aws_s3_bucket.scripts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket" "output" {
  bucket        = local.output_bucket_name
  force_destroy = true

  tags = merge(local.common_tags, {
    Name    = local.output_bucket_name
    Purpose = "etl-output"
  })
}

resource "aws_s3_bucket_versioning" "output" {
  bucket = aws_s3_bucket.output.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "output" {
  bucket = aws_s3_bucket.output.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "local_file" "glue_test_script" {
  filename = "${path.module}/glue_test_script.py"
  content  = <<-EOT
print("Hello from TEST script")
EOT
}

data "archive_file" "glue_test_script_zip" {
  type        = "zip"
  source_file = local_file.glue_test_script.filename
  output_path = "${path.module}/glue_test_script.zip"
}

resource "aws_s3_object" "glue_test_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.test_script_key
  source       = local_file.glue_test_script.filename
  content_type = "text/x-python"
}

resource "aws_db_subnet_group" "etl" {
  name       = "${var.db_subnet_group_base_name}-${local.random_suffix}"
  subnet_ids = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  tags = merge(local.common_tags, {
    Name = "${var.db_subnet_group_base_name}-${local.random_suffix}"
  })
}

resource "aws_db_instance" "etl" {
  identifier                      = local.db_identifier
  allocated_storage               = var.db_allocated_storage
  engine                          = var.db_engine
  engine_version                  = var.db_engine_version
  instance_class                  = var.db_instance_class
  db_name                         = var.db_name
  username                        = var.db_username
  password                        = var.db_password
  port                            = var.db_port
  db_subnet_group_name            = aws_db_subnet_group.etl.name
  vpc_security_group_ids          = [aws_security_group.etl.id]
  publicly_accessible             = false
  multi_az                        = false
  storage_encrypted               = true
  skip_final_snapshot             = true
  deletion_protection             = false
  apply_immediately               = true
  auto_minor_version_upgrade      = true
  backup_retention_period         = 0
  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]
  parameter_group_name            = "default.mysql8.0"

  tags = merge(local.common_tags, {
    Name    = local.db_identifier
    Purpose = "etl-source-target"
  })
}

resource "aws_iam_role" "glue" {
  name = "${var.glue_role_base_name}-${local.random_suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${var.glue_role_base_name}-${local.random_suffix}"
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_glue_connection" "etl" {
  name = "${var.glue_connection_base_name}-${local.random_suffix}"

  connection_properties = {
    JDBC_CONNECTION_URL = "jdbc:mysql://${aws_db_instance.etl.address}:${aws_db_instance.etl.port}/${var.db_name}"
    USERNAME            = var.db_username
    PASSWORD            = var.db_password
  }

  physical_connection_requirements {
    subnet_id              = aws_subnet.public_a.id
    security_group_id_list = [aws_security_group.etl.id]
    availability_zone      = data.aws_availability_zones.available.names[0]
  }

  tags = merge(local.common_tags, {
    Name = "${var.glue_connection_base_name}-${local.random_suffix}"
  })
}

resource "aws_glue_job" "etl" {
  name              = local.glue_job_name
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "5.0"
  number_of_workers = 2
  worker_type       = "G.1X"
  timeout           = 60
  connections       = [aws_glue_connection.etl.name]

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_test_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--TempDir"                          = "s3://${aws_s3_bucket.output.bucket}/temp/"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-continuous-log-filter"     = "true"
    "--enable-metrics"                   = ""
    "--enable-spark-ui"                  = "true"
    "--spark-event-logs-path"            = "s3://${aws_s3_bucket.output.bucket}/spark-logs/"
    "--additional-python-modules"        = "pymysql"
    "--extra-py-files"                   = ""
    "--source-jdbc-url"                  = "jdbc:mysql://${aws_db_instance.etl.address}:${aws_db_instance.etl.port}/${var.db_name}"
    "--target-s3-path"                   = "s3://${aws_s3_bucket.output.bucket}/processed/"
  }

  execution_property {
    max_concurrent_runs = 1
  }

  tags = merge(local.common_tags, {
    Name    = local.glue_job_name
    Purpose = "etl-transform"
  })
}
