module "network" {
  source = "./modules/network"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  az_count             = 2

  tags = local.common_tags
}

module "database" {
  source = "./modules/database"

  name_prefix            = local.name_prefix
  subnet_ids             = module.network.private_subnet_ids
  vpc_security_group_ids = [module.network.rds_security_group_id]

  db_name           = var.db_name
  username          = var.db_username
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage

  tags = local.common_tags
}

module "app" {
  source = "./modules/app"

  name_prefix = local.name_prefix
  aws_region  = var.aws_region

  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  private_subnet_ids    = module.network.private_subnet_ids
  alb_security_group_id = module.network.alb_security_group_id
  ecs_security_group_id = module.network.ecs_security_group_id

  db_endpoint            = module.database.endpoint
  db_port                = module.database.port
  db_name                = var.db_name
  db_username            = var.db_username
  db_password_secret_arn = module.database.master_user_secret_arn

  metabase_image     = var.metabase_image
  metabase_image_tag = var.metabase_image_tag
  cpu                = var.metabase_cpu
  memory             = var.metabase_memory
  desired_count      = var.metabase_desired_count
  log_retention_days = var.log_retention_days

  tags = local.common_tags
}
