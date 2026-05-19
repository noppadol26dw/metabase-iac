# Filter to standard AZs only — excludes Local Zones (e.g. ap-southeast-1-bkk-1a)
# and Wavelength Zones, which don't support NAT / RDS subnet groups / ALB cross-zone.
data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "${var.name_prefix}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  public_subnets  = var.public_subnet_cidrs
  private_subnets = var.private_subnet_cidrs

  enable_nat_gateway     = true
  single_nat_gateway     = true # cost vs HA tradeoff for demo; flip for prod
  one_nat_gateway_per_az = false

  enable_dns_hostnames = true
  enable_dns_support   = true

  public_subnet_tags = {
    Tier = "public"
  }
  private_subnet_tags = {
    Tier = "private"
  }

  tags = var.tags
}

# ALB security group — public HTTP ingress.
module "alb_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.3"

  name        = "${var.name_prefix}-alb-sg"
  description = "Public ingress to the Metabase ALB"
  vpc_id      = module.vpc.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "HTTP from anywhere"
      cidr_blocks = "0.0.0.0/0"
    },
  ]

  egress_rules = ["all-all"]

  tags = var.tags
}

# ECS task security group — only the ALB SG may reach port 3000.
module "ecs_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.3"

  name        = "${var.name_prefix}-ecs-sg"
  description = "Metabase Fargate tasks. Ingress only from the ALB."
  vpc_id      = module.vpc.vpc_id

  computed_ingress_with_source_security_group_id = [
    {
      from_port                = 3000
      to_port                  = 3000
      protocol                 = "tcp"
      description              = "Metabase HTTP from ALB"
      source_security_group_id = module.alb_sg.security_group_id
    },
  ]
  number_of_computed_ingress_with_source_security_group_id = 1

  egress_rules = ["all-all"]

  tags = var.tags
}

# RDS security group — only the ECS task SG may reach 5432. No public ingress.
module "rds_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.3"

  name        = "${var.name_prefix}-rds-sg"
  description = "PostgreSQL. Ingress only from ECS tasks. No public access."
  vpc_id      = module.vpc.vpc_id

  computed_ingress_with_source_security_group_id = [
    {
      rule                     = "postgresql-tcp"
      description              = "PostgreSQL from ECS tasks only"
      source_security_group_id = module.ecs_sg.security_group_id
    },
  ]
  number_of_computed_ingress_with_source_security_group_id = 1

  tags = var.tags
}
