# ☁️ Cloud-Native Logistics Platform - Infrastructure as Code (IaC)

This repository contains the **Terraform** configuration files to automatically deploy the serverless backend infrastructure of the global shipment tracking pipeline on **Amazon Web Services (AWS)**.

This pipeline corresponds to the **Cloud-Native Logistics Platform** project.

---

## 🏗️ Architecture Design

The IaC script deploys the following event-driven topology:

```mermaid
graph LR
    A[S3 Bucket: Upload JSON Invoice] -->|s3:ObjectCreated trigger| B(Lambda Parser Function)
    B -->|Extract NLP keyphrases| C[AWS Comprehend]
    B -->|Save Shipment Log| D[(DynamoDB Tracker Table)]
    B -->|Publish Alert on Failure| E[SNS Operations Alert]
```

---

## 🛠️ Resources Provisioned

1. **Amazon S3**: A private document storage bucket (`cloud-native-logistics-dev-docs`) configured with event notifications for `.json` file arrivals.
2. **Amazon DynamoDB**: A high-performance tracking database table (`cloud-native-logistics-dev-tracker`) utilizing a composite primary key (`shipment_id` hash and `timestamp` range).
3. **AWS Lambda**: A Python-based document parsing function connected with IAM execute permissions and environmental variables pointing to table and alert endpoints.
4. **Amazon SNS**: A standard pub/sub topic for instant developer notifications.
5. **AWS IAM**: Role and least-privilege security policies limiting permissions to S3, DynamoDB, Comprehend, and CloudWatch log groups.

---

## 🚀 Deployment Instructions

### Prerequisites
* [Terraform CLI](https://developer.hashicorp.com/terraform/downloads) installed on your machine.
* [AWS CLI](https://aws.amazon.com/cli/) installed and configured (`aws configure`) with administrative credentials.

### Steps

1. **Initialize Terraform** (Download providers and setup modules):
   ```bash
   terraform init
   ```

2. **Check Plan** (Preview the changes that will be made to your AWS environment):
   ```bash
   terraform plan
   ```

3. **Deploy Infrastructure** (Apply changes to create resources live on AWS):
   ```bash
   terraform apply -auto-approve
   ```

4. **Destroy Infrastructure** (Tear down all created AWS resources when finished to avoid charges):
   ```bash
   terraform destroy -auto-approve
   ```
