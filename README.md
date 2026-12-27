# AWS ECS Fargate Infrastructure Provisioning Using Terraform

## 1. Project Overview

This project demonstrates the provisioning of AWS infrastructure using **Terraform (Infrastructure as Code)** to deploy a containerized frontend application on Amazon ECS using AWS Fargate.

The objective was to automate AWS infrastructure provisioning, integrate an existing Amazon ECR repository, deploy a containerized application using ECS Fargate, and expose the application through an Application Load Balancer.

The complete infrastructure was successfully provisioned and tested as part of this hands-on exercise. After completing the exercise, AWS resources were deleted to avoid ongoing billing.

### Key Highlights

- Infrastructure provisioning using Terraform.
- Custom AWS VPC with two public subnets across two Availability Zones.
- Internet Gateway and public route table configuration.
- Application Load Balancer with target group.
- ECS cluster and Fargate service.
- Integration with an existing Amazon ECR repository.
- Container image deployment using SHA256 image digest.
- IAM task execution role configuration.
- CloudWatch container logging.
- ECS deployment circuit breaker and automatic rollback.
- Remote Terraform state management using Amazon S3.

---

## 2. AWS Architecture

### Architecture Diagram

```mermaid
flowchart TB
    USER["Internet Users"]

    subgraph AWS["AWS Cloud - ap-south-1"]
        subgraph VPC["VPC - 10.30.0.0/16"]
            IGW["Internet Gateway"]
            RT["Public Route Table"]

            subgraph AZ1["Availability Zone 1"]
                PUB1["Public Subnet 1"]
            end

            subgraph AZ2["Availability Zone 2"]
                PUB2["Public Subnet 2"]
            end

            ALB["Application Load Balancer<br/>HTTP Port 80"]
            TG["Target Group<br/>Target Type: IP"]

            ECS["Amazon ECS Cluster"]
            SERVICE["ECS Fargate Service"]
            TASK["Frontend Fargate Task<br/>Container Port 80"]

            SG["Security Groups<br/>ALB and ECS"]
        end

        ECR["Amazon ECR<br/>Existing Repository"]
        IAM["IAM Task Execution Role"]
        CW["Amazon CloudWatch<br/>Container Logs"]
        S3["Amazon S3<br/>Terraform Remote State"]
    end

    USER --> ALB
    IGW --> ALB
    ALB --> TG
    TG --> TASK

    PUB1 --> ALB
    PUB2 --> ALB

    ECS --> SERVICE
    SERVICE --> TASK

    ECR --> TASK
    IAM --> TASK
    TASK --> CW

    SG -.-> ALB
    SG -.-> TASK
```

### Application Traffic Flow

1. Users access the application through the internet.
2. The Application Load Balancer receives incoming HTTP traffic on port 80.
3. The ALB forwards requests to the configured target group.
4. The target group routes requests to healthy ECS Fargate task IP addresses.
5. The ECS task runs the frontend container using the image retrieved from Amazon ECR.
6. Container logs are sent to Amazon CloudWatch.

### Container Image Flow

Existing Amazon ECR Repository → Terraform Data Sources → ECS Task Definition → ECS Fargate Service → Frontend Container.

---

## 3. AWS Services Used

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Creates isolated networking infrastructure |
| Public Subnets | Hosts the ALB and Fargate tasks |
| Internet Gateway | Provides internet connectivity |
| Route Table | Routes internet-bound traffic |
| Security Groups | Controls inbound and outbound traffic |
| Application Load Balancer | Distributes incoming application traffic |
| Target Group | Registers Fargate task IP addresses |
| Amazon ECS | Container orchestration |
| AWS Fargate | Serverless container compute |
| Amazon ECR | Stores the frontend container image |
| AWS IAM | Provides ECS task execution permissions |
| Amazon CloudWatch | Stores container application logs |
| Amazon S3 | Stores Terraform remote state |

---

## 4. Terraform Configuration

Terraform was used to provision and manage the AWS infrastructure.

### Terraform Project Structure

```text
ecs-terraform/
│
├── versions.tf
├── variables.tf
├── locals.tf
├── data.tf
├── network.tf
├── security-groups.tf
├── alb.tf
├── iam.tf
├── ecs.tf
├── cloudwatch.tf
├── outputs.tf
├── .gitignore
└── .terraform.lock.hcl
```

### Terraform File Responsibilities

| File | Description |
|---|---|
| versions.tf | Terraform version, AWS provider and S3 backend |
| variables.tf | Defines configurable infrastructure variables |
| locals.tf | Defines common resource tags |
| data.tf | Retrieves existing ECR repository and image digest |
| network.tf | Creates VPC, subnets, Internet Gateway and routing |
| security-groups.tf | Creates ALB and ECS security groups |
| alb.tf | Creates Application Load Balancer, target group and listener |
| iam.tf | Creates ECS task execution IAM role |
| ecs.tf | Creates ECS cluster, task definition and Fargate service |
| cloudwatch.tf | Creates CloudWatch log group |
| outputs.tf | Defines Terraform outputs |

---

## 5. Infrastructure Implementation Details

### 5.1 VPC and Networking

Created a custom VPC with the following configuration:

| Configuration | Value |
|---|---|
| AWS Region | ap-south-1 |
| VPC CIDR | 10.30.0.0/16 |
| Number of public subnets | 2 |
| Availability Zones | 2 |
| Internet Gateway | Configured |
| Public Route Table | Configured |
| Public IP assignment | Enabled |

The public subnets were created dynamically using Terraform `for_each` and the AWS Availability Zones data source.

### 5.2 Security Groups

Two security groups were created.

**ALB Security Group**
- Allows inbound HTTP traffic on port 80 from `0.0.0.0/0`.
- Allows outbound traffic.

**ECS Security Group**
- Allows inbound traffic on the frontend container port only from the ALB security group.
- Allows outbound traffic.

This ensures that application traffic reaches the frontend through the load balancer rather than directly from the internet.

### 5.3 Application Load Balancer

Configured an internet-facing Application Load Balancer.

Configuration:
- Load balancer type: Application Load Balancer.
- Listener protocol: HTTP.
- Listener port: 80.
- Target group protocol: HTTP.
- Target type: IP.
- Health check path: `/`.
- Health check matcher: `200-399`.

The ALB distributes incoming requests to healthy ECS Fargate task IP addresses.

### 5.4 Amazon ECR Integration

Used an existing ECR repository:

- Repository name: `ecrwebsitereg`.
- Image tag: `latest`.
- Image reference: Repository URL with image digest.

Terraform data sources were used to retrieve the existing repository and image digest.

The ECS task definition references the image digest rather than relying only on the mutable `latest` tag. This helps ensure that the task definition identifies a specific image version.

### 5.5 Amazon ECS and Fargate

Provisioned an ECS cluster, task definition and Fargate service.

| Configuration | Value |
|---|---|
| Launch type | Fargate |
| Network mode | awsvpc |
| CPU | 256 units |
| Memory | 512 MiB |
| Desired task count | 1 |
| Container name | frontend |
| Container port | 80 |
| Public IP | Enabled |
| Health check grace period | 60 seconds |

Additional ECS deployment configuration:

- Deployment minimum healthy percentage: 100%.
- Deployment maximum percentage: 200%.
- Deployment circuit breaker: Enabled.
- Automatic rollback: Enabled.

### 5.6 IAM Task Execution Role

Created an IAM role for ECS task execution.

Attached AWS managed policy:

`AmazonECSTaskExecutionRolePolicy`

The role allows ECS tasks to perform required execution operations, including retrieving container images from ECR and sending logs to CloudWatch.

### 5.7 Amazon CloudWatch

Created a CloudWatch log group:

`/ecs/frontend-ecs/frontend`

Log retention:

7 days.

The ECS container uses the `awslogs` log driver to send application logs to CloudWatch.

---

## 6. Terraform Remote State Management

Configured an Amazon S3 backend in `versions.tf` to store Terraform state remotely.

Backend configuration:

| Configuration | Value |
|---|---|
| Backend | S3 |
| Region | ap-south-1 |
| State key | frontend-ecs/terraform.tfstate |
| Encryption | Enabled |
| State locking | S3 lockfile |

The S3 backend provides remote state storage and lockfile-based state locking.

The state file was deleted after completing the exercise as part of the project cleanup.

---

## 7. Terraform Deployment Workflow

The following Terraform commands were used during the infrastructure provisioning exercise.

### Step 1: Initialize Terraform

```bash
terraform init
```

Initializes Terraform and downloads the required AWS provider.

### Step 2: Validate Configuration

```bash
terraform validate
```

Checks the Terraform configuration for syntax and structural errors.

### Step 3: Review Execution Plan

```bash
terraform plan
```

Displays the infrastructure changes Terraform intends to perform.

### Step 4: Provision AWS Infrastructure

```bash
terraform apply
```

Creates the AWS resources defined in the Terraform configuration.

### Step 5: View Terraform Outputs

```bash
terraform output
```

Displays configured outputs, including:

- VPC ID.
- Public subnet IDs.
- ALB DNS name.
- Frontend application URL.
- ECS cluster name.
- ECS service name.
- ECR image digest.

**Note:** These commands describe the original deployment workflow. The infrastructure has since been deleted. To deploy again, the S3 backend bucket must be available, the existing ECR repository and image must exist, and AWS credentials must be configured.

---

## 8. Security Considerations

The project incorporates the following security configurations:

- Separate security groups for ALB and ECS.
- ECS ingress restricted to traffic originating from the ALB security group.
- IAM role-based ECS task execution permissions.
- Specific ECR image digest used in the task definition.
- Terraform remote state encryption enabled.

**Networking consideration:** This exercise uses public subnets and public IP assignment for Fargate tasks. A future enhancement would be to deploy ECS tasks in private subnets with NAT Gateway or appropriate VPC endpoints.

---

## 9. Key Learning Outcomes

Through this hands-on project, I gained practical experience in:

- Infrastructure as Code using Terraform.
- AWS VPC and subnet provisioning.
- Internet Gateway and route table configuration.
- Terraform `for_each`, variables, locals and data sources.
- Application Load Balancer and target group configuration.
- ECS cluster, task definition and Fargate service provisioning.
- ECR image integration using SHA256 image digests.
- IAM task execution role configuration.
- CloudWatch container logging.
- Terraform remote state management using Amazon S3.
- ECS deployment circuit breaker and automatic rollback.
- Infrastructure configuration, validation and deployment troubleshooting.

---

## 10. Project Status

**Status: Successfully Completed – Infrastructure Provisioned and Tested**

The complete AWS infrastructure was successfully provisioned using Terraform during the hands-on exercise.

After completing and testing the deployment, the AWS resources and Terraform state file were deleted to avoid ongoing AWS charges.

The Terraform source code is retained in this repository for portfolio demonstration, learning and future deployment.

---

## 11. Technologies Used

- **Cloud Platform:** Amazon Web Services (AWS)
- **Infrastructure as Code:** Terraform
- **Container Orchestration:** Amazon ECS
- **Compute:** AWS Fargate
- **Container Registry:** Amazon ECR
- **Networking:** Amazon VPC, Subnets, Internet Gateway, Route Tables
- **Load Balancing:** Application Load Balancer
- **Security:** AWS IAM, Security Groups
- **Monitoring and Logging:** Amazon CloudWatch
- **Remote State:** Amazon S3

---

**Project Category:** AWS | DevOps | Infrastructure as Code | Terraform | Containerization
