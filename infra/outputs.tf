output "random_suffix" {
  value = random_string.suffix.result
}

output "scripts_bucket_name" {
  value = aws_s3_bucket.scripts.bucket
}

output "scripts_bucket_arn" {
  value = aws_s3_bucket.scripts.arn
}

output "scripts_bucket_region" {
  value = data.aws_region.current.name
}

output "scripts_bucket_regional_domain_name" {
  value = aws_s3_bucket.scripts.bucket_regional_domain_name
}

output "output_bucket_name" {
  value = aws_s3_bucket.output.bucket
}

output "output_bucket_arn" {
  value = aws_s3_bucket.output.arn
}

output "output_bucket_region" {
  value = data.aws_region.current.name
}

output "output_bucket_regional_domain_name" {
  value = aws_s3_bucket.output.bucket_regional_domain_name
}

output "glue_test_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_test_script.key}"
}

output "glue_job_name" {
  value = aws_glue_job.etl.id
}

output "glue_job_arn" {
  value = aws_glue_job.etl.arn
}

output "glue_connection_name" {
  value = aws_glue_connection.etl.name
}

output "glue_connection_id" {
  value = aws_glue_connection.etl.id
}

output "rds_instance_id" {
  value = aws_db_instance.etl.id
}

output "rds_instance_arn" {
  value = aws_db_instance.etl.arn
}

output "rds_address" {
  value = aws_db_instance.etl.address
}

output "rds_endpoint" {
  value = aws_db_instance.etl.endpoint
}

output "rds_port" {
  value = aws_db_instance.etl.port
}

output "rds_username" {
  value = aws_db_instance.etl.username
}

output "rds_db_name" {
  value = aws_db_instance.etl.db_name
}

output "vpc_id" {
  value = aws_vpc.etl.id
}

output "security_group_id" {
  value = aws_security_group.etl.id
}

output "scripts_bucket_name_for_cicd" {
  value = aws_s3_bucket.scripts.bucket
}

output "output_bucket_name_for_cicd" {
  value = aws_s3_bucket.output.bucket
}
