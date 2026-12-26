terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket         = "task08-terraform-state-707337762229-ap-southeast-2"
    key            = "task08/rebuild.tfstate"
    region         = "ap-southeast-2"
    encrypt        = true
    use_lockfile   = true
    dynamodb_table = "task08-terraform-lock"
  }
}

provider "aws" {
  region  = "ap-southeast-2"
}
