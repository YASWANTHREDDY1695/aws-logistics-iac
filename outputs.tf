output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket for logistics document storage"
  value       = aws_s3_bucket.logistics_data.arn
}

output "dynamodb_table_name" {
  description = "The name of the tracking status DynamoDB table"
  value       = aws_dynamodb_table.shipment_tracker.name
}

output "sns_topic_arn" {
  description = "The ARN of the SNS topic for automated operations alerting"
  value       = aws_sns_topic.logistics_alerts.arn
}

output "lambda_function_name" {
  description = "The name of the parser Lambda function"
  value       = aws_lambda_function.document_parser.function_name
}
