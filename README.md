# Task 08 – Terraform Infrastructure Automation

## Objective
Automate AWS infrastructure provisioning for Flask and Express microservices using Terraform. The project demonstrates three deployment approaches: a single EC2 instance, two separate EC2 instances, and containerized services on Amazon ECS.

## Technologies Used
- Terraform
- AWS EC2, VPC, Subnets, Route Tables and Security Groups
- Amazon ECR and ECS Fargate
- Application Load Balancer (ALB)
- AWS IAM, CloudWatch and Cloud Map
- Amazon S3 remote Terraform state and state locking
- Docker
- Python, Flask, Node.js and Express

## Application Architecture
- Flask backend: port 5000
- Express frontend: port 3000
- The Express application communicates with the Flask backend.

## Deployment Approaches

### Part 1 – Single EC2
- Provision one EC2 instance.
- Install Python and Node.js using user data.
- Deploy the Flask backend and Express frontend on the same instance.

### Part 2 – Dual EC2
- Provision separate EC2 instances for Flask and Express.
- Configure a custom VPC, public subnets, routing and security groups.
- Configure communication between the applications.

### Part 3 – Docker and ECS
- Build Docker images for Flask and Express.
- Create two ECR repositories: `task08-flask` and `task08-express`.
- Push the application images to ECR.
- Provision an ECS cluster and two ECS services using Fargate.
- Configure an Application Load Balancer, target groups and listeners.
- Configure service discovery and CloudWatch log groups.

## Project Structure

```text
Terraform_Prakashini/
├── flask-app/
│   ├── app.py
│   ├── requirements.txt
│   └── Dockerfile
├── express-app/
│   ├── app.js
│   ├── package.json
│   └── Dockerfile
├── terraform/
│   ├── main.tf
│   ├── provider.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── .terraform.lock.hcl
│   └── templates/
├── screenshot_task_8/
├── README.md
└── .gitignore

## Terraform Execution

1. Configure AWS credentials with permission to manage the required resources.
2. Configure the S3 backend bucket and state-locking settings in `terraform/provider.tf` for your AWS account.
3. Set the desired deployment mode in `terraform.tfvars`.
4. Initialize and validate Terraform:

   `cd terraform`

   `terraform init`

   `terraform fmt -check`

   `terraform validate`

   `terraform plan`

5. Review the plan carefully before deployment.
6. Apply only after reviewing the intended resources and costs:

   `terraform apply`

7. View outputs and managed resources:

   `terraform output`

   `terraform state list`

Supported deployment modes:
- `single_ec2`
- `dual_ec2`
- `ecs`

Deploy and test the modes sequentially rather than running all configurations simultaneously.

## Verification

The three deployment approaches were tested during the project.

- Single EC2: Flask and Express applications were deployed and checked.
- Dual EC2: Both applications were deployed on separate instances and communication was verified.
- ECS: Both services were deployed, target group health was checked, and the ALB application and API endpoints returned successful HTTP responses.

Screenshots documenting configuration, deployment and verification are included in `screenshot_task_8/`.

## Remote State and Security

- Terraform state uses an encrypted S3 backend.
- State locking is configured in the backend.
- SSH access is restricted using a configurable CIDR variable.
- IAM roles are used for AWS service permissions.
- Credentials, private keys, state files, plan files and local Terraform working directories must not be committed.

## Cleanup and Cost Management

Deployment resources were cleaned up after testing. Do not assume that infrastructure is currently running.

Before applying or destroying infrastructure, inspect the Terraform plan and confirm the intended changes. Remove chargeable resources when they are no longer required. Persistent resources such as EBS volumes, ECR images and remote state storage may still incur charges.

## Conclusion

This project demonstrates infrastructure automation using Terraform across EC2-based and container-based deployment approaches, including networking, container registries, ECS services, load balancing, service discovery and remote state management.
