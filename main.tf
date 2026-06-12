provider "aws" {
  region = var.aws_region
}

# 1. S3 Bucket for Raw Documents
resource "aws_s3_bucket" "logistics_data" {
  bucket        = "${var.project_name}-${var.environment}-docs"
  force_destroy = true

  tags = {
    Name        = "${var.project_name}-document-storage"
    Environment = var.environment
  }
}

# 2. DynamoDB Table for Shipment Tracking
resource "aws_dynamodb_table" "shipment_tracker" {
  name           = "${var.project_name}-${var.environment}-tracker"
  billing_mode   = "PROVISIONED"
  read_capacity  = var.dynamodb_read_capacity
  write_capacity = var.dynamodb_write_capacity
  hash_key       = "shipment_id"
  range_key      = "timestamp"

  attribute {
    name = "shipment_id"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "N"
  }

  tags = {
    Name        = "${var.project_name}-shipment-tracking-db"
    Environment = var.environment
  }
}

# 3. SNS Topic for Ops Alerts
resource "aws_sns_topic" "logistics_alerts" {
  name = "${var.project_name}-${var.environment}-alerts"
}

# 4. IAM Role for Lambda Execution
resource "aws_iam_role" "lambda_exec_role" {
  name = "${var.project_name}-${var.environment}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# 5. IAM Policy for S3, DynamoDB, Comprehend NLP and CloudWatch Logs
resource "aws_iam_policy" "lambda_policy" {
  name        = "${var.project_name}-${var.environment}-policy"
  description = "Permissions for document parser Lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.logistics_data.arn,
          "${aws_s3_bucket.logistics_data.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:GetItem"
        ]
        Resource = aws_dynamodb_table.shipment_tracker.arn
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.logistics_alerts.arn
      },
      {
        Effect = "Allow"
        Action = [
          "comprehend:DetectEntities",
          "comprehend:DetectKeyPhrases"
        ]
        Resource = "*"
      }
    ]
  })
}

# 6. Bind Policy to IAM Role
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# 7. Lambda Function for NLP Document Parsing
resource "aws_lambda_function" "document_parser" {
  filename      = "lambda_function_payload.zip" # Placeholder for packaged app
  function_name = "${var.project_name}-${var.environment}-parser"
  role          = aws_iam_role.lambda_exec_role.arn
  handler       = "index.handler"
  runtime       = "python3.10"
  timeout       = 30

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.shipment_tracker.name
      SNS_TOPIC_ARN  = aws_sns_topic.logistics_alerts.arn
      ENV            = var.environment
    }
  }
}

# 8. S3 Bucket Trigger for Lambda Function
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket = aws_s3_bucket.logistics_data.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.document_parser.arn
    events              = ["s3:ObjectCreated:*"]
    filter_suffix       = ".json"
  }

  depends_on = [aws_lambda_permission.allow_bucket]
}

# 9. Lambda Permissions to allow S3 triggers
resource "aws_lambda_permission" "allow_bucket" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.document_parser.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.logistics_data.arn
}
