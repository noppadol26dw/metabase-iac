locals {
  service_name   = "${var.name_prefix}-metabase"
  container_name = "metabase"

  metabase_environment = [
    { name = "MB_DB_TYPE", value = "postgres" },
    { name = "MB_DB_DBNAME", value = var.db_name },
    { name = "MB_DB_PORT", value = tostring(var.db_port) },
    { name = "MB_DB_USER", value = var.db_username },
    { name = "MB_DB_HOST", value = var.db_endpoint },
    { name = "JAVA_TIMEZONE", value = "UTC" },
    { name = "MB_SITE_LOCALE", value = "en" },
  ]

  # The RDS-managed secret holds JSON {"username":"...","password":"..."}. ECS
  # supports extracting a single field via the
  # arn:...:json-key:version-stage:version-id syntax — `:password::` pulls just
  # the password value into the env var without exposing the rest of the JSON.
  metabase_secrets = [
    {
      name      = "MB_DB_PASS"
      valueFrom = "${var.db_password_secret_arn}:password::"
    },
  ]
}

resource "aws_cloudwatch_log_group" "metabase" {
  name              = "/ecs/${var.name_prefix}/metabase"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

# Application Load Balancer + listener + target group.
module "alb" {
  source  = "terraform-aws-modules/alb/aws"
  version = "~> 10.5"

  name    = "${var.name_prefix}-alb"
  vpc_id  = var.vpc_id
  subnets = var.public_subnet_ids

  # Use the SG created in the network module rather than letting the ALB
  # module create one of its own.
  create_security_group = false
  security_groups       = [var.alb_security_group_id]

  enable_deletion_protection = false
  idle_timeout               = 120
  drop_invalid_header_fields = true

  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"

      forward = {
        target_group_key = "metabase"
      }
    }
  }

  target_groups = {
    metabase = {
      name                              = "${var.name_prefix}-tg"
      protocol                          = "HTTP"
      port                              = 3000
      target_type                       = "ip"
      deregistration_delay              = 30
      load_balancing_cross_zone_enabled = true

      health_check = {
        enabled             = true
        path                = "/api/health"
        port                = "traffic-port"
        protocol            = "HTTP"
        matcher             = "200"
        interval            = 30
        timeout             = 10
        healthy_threshold   = 2
        unhealthy_threshold = 5
      }

      # ECS attaches targets dynamically — don't let the module create a
      # static attachment.
      create_attachment = false
    }
  }

  tags = var.tags
}

# ECS cluster + Fargate service running Metabase.
module "ecs" {
  source  = "terraform-aws-modules/ecs/aws"
  version = "~> 7.5"

  cluster_name = "${var.name_prefix}-cluster"

  cluster_setting = [
    {
      name  = "containerInsights"
      value = "disabled"
    },
  ]

  cluster_capacity_providers = ["FARGATE"]

  default_capacity_provider_strategy = {
    FARGATE = {
      weight = 100
      base   = 1
    }
  }

  services = {
    metabase = {
      name = local.service_name

      cpu          = var.cpu
      memory       = var.memory
      launch_type  = "FARGATE"
      network_mode = "awsvpc"

      desired_count                      = var.desired_count
      health_check_grace_period_seconds  = 180
      deployment_minimum_healthy_percent = 0
      deployment_maximum_percent         = 200

      # Use the SG created in the network module.
      create_security_group = false
      security_group_ids    = [var.ecs_security_group_id]

      subnet_ids       = var.private_subnet_ids
      assign_public_ip = false

      # Grant the auto-created task execution role permission to read the
      # RDS-managed secret. (KMS for the AWS-managed secretsmanager key is
      # cross-service granted automatically.)
      task_exec_secret_arns = [var.db_password_secret_arn]

      enable_execute_command = true

      container_definitions = {
        (local.container_name) = {
          name      = local.container_name
          image     = "${var.metabase_image}:${var.metabase_image_tag}"
          essential = true

          # Field names mirror the AWS API (camelCase) — the upstream module
          # forwards them straight through.
          portMappings = [
            {
              name          = "http"
              containerPort = 3000
              hostPort      = 3000
              protocol      = "tcp"
            },
          ]

          environment = local.metabase_environment
          secrets     = local.metabase_secrets

          readonlyRootFilesystem = false

          # Disable the module's auto-created log group; we use our own.
          enable_cloudwatch_logging   = false
          create_cloudwatch_log_group = false

          logConfiguration = {
            logDriver = "awslogs"
            options = {
              awslogs-group         = aws_cloudwatch_log_group.metabase.name
              awslogs-region        = var.aws_region
              awslogs-stream-prefix = "metabase"
            }
          }
        }
      }

      load_balancer = {
        metabase = {
          target_group_arn = module.alb.target_groups["metabase"].arn
          container_name   = local.container_name
          container_port   = 3000
        }
      }
    }
  }

  tags = var.tags
}
