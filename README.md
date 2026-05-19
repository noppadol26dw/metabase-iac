# Metabase with Infrastructure as Code

Terraform for a Metabase + RDS PostgreSQL stack on AWS.
Metabase sits behind a public ALB, the database is in private subnet. Tested in `ap-southeast-1` region.

---

## Overview

The whole thing lives in a single VPC.
The ALB is the only resource that gets a public address with AWS Fargate tasks and the RDS instance both place in private subnets without public IPs and reach the internet only by a NAT Gateway (needed for Fargate can pull the Metabase image from Docker Hub).

The DB password isn't anywhere in code or Terraform state.
RDS generates it via `manage_master_user_password = true`, it in a Secrets Manager and Metabase reads it at task launch using the JSON-key reference `arn:...:secret:...:password::`.
Terraform only sees the ARN.

---

## Prerequisites

- Terraform >= 1.6
- AWS credentials with permission to create VPC / EC2 / ELB / ECS / RDS / IAM / Secrets Manager / CloudWatch Logs resources
- A region with at least two regular AZs (default `ap-southeast-1`)

## Deploy

```bash
cd terraform
aws login                                       # temporary AWS credential
cp terraform.tfvars.example terraform.tfvars    # then edit anything you want to change
terraform init
terraform apply -var-file=terraform.tfvars
```

`terraform.tfvars` is in .gitignore, so it's safe to put project-specific values in there.
Terraform also picks it up automatically when it's named `terraform.tfvars` to explicit `-var-file=...` flag just makes it which file is feeding the run.

The example file lists every variable from `variables.tf` with its default.

- project + region (`aws_region`, `project`, `environment`)
- network (`vpc_cidr`, `public_subnet_cidrs`, `private_subnet_cidrs`)
- database (`db_name`, `db_username`, `db_instance_class`, `db_allocated_storage`, `db_engine_version`)
- Metabase app (`metabase_image`, `metabase_image_tag`, `metabase_cpu`, `metabase_memory`, `metabase_desired_count`)
- observability (`log_retention_days`)

Delete the lines you don't need to override or just edit them in place.

First apply takes 5–8 minutes, most of that is RDS coming up.
Once it returns, the Metabase container needs another few minutes to boot and pass the ALB health check (it migrates its own internal schema into Postgres on first run).

When it's healthy:

```bash
open "$(terraform output -raw metabase_url)"
```

You should land on the Metabase setup wizard.

---

## How to check it actually works

Run these from the `terraform/` directory. Most pull values from `terraform output`. Export the region first so the `aws` CLI doesn't fall back to its default (which is often `us-east-1` even when the stack is in Singapore):

```bash
export AWS_REGION="$(terraform output -raw aws_region)"
```

**Metabase responds**

```bash
curl -fsS "$(terraform output -raw metabase_url)/api/health"
# {"status":"ok"}
```

**Postgres is not reachable from the outside**

```bash
nc -zv "$(terraform output -raw rds_endpoint)" 5432
# should time out, the endpoint resolves but the SGs + private subnets drop packets
```

**AWS agrees the DB isn't public**

```bash
aws rds describe-db-instances --db-instance-identifier "$(terraform output -raw rds_instance_id)" --query 'DBInstances[0].PubliclyAccessible'
# false
```

**Only the ECS SG can reach the RDS SG on 5432**

```bash
aws ec2 describe-security-groups --group-ids "$(terraform output -raw rds_security_group_id)" --query 'SecurityGroups[0].IpPermissions'
# one rule, port 5432, UserIdGroupPairs[0].GroupId == ecs_security_group_id
```

**Metabase actually connected**

```bash
aws logs tail "$(terraform output -raw cloudwatch_log_group)" --since 60m | grep -i "Database setup"
# look for "Database setup took N mins"
```

**Password is not in Terraform state**

```bash
# The task definition references the secret by ARN with a json-key suffix.
aws ecs describe-task-definition --task-definition "$(terraform output -raw ecs_service_name)" --query 'taskDefinition.containerDefinitions[0].secrets'

# State has the ARN but no plaintext password `password_wo` is write-only.
terraform show -no-color | grep -i password | head -5
```

---

## Assumptions / shortcuts

A few things optimized for "reviewer should be able to apply, test, and destroy" not a production-ready.

- One NAT Gateway, not one per AZ. Cheaper, but if that AZ has a NAT outage you lose image pulls.
- HTTP only on the ALB, no domain was supplied so there's no ACM cert.
- Adding HTTPS is a matter of dropping a cert ARN onto a :443 listener.
- Single-AZ RDS, deletion protection off, `skip_final_snapshot = true`.
- Terraform state is local. The password isn't in it (RDS owns the secret), but you'd still want an S3 as backend with KMS for any real setup.
- The ALB accepts traffic from `0.0.0.0/0`.
- Tighten the ALB SG ingress to a specific CIDR if you want to lock it down (e.g. `Office CIDR`).
- Region defaults to `ap-southeast-1`.

---

## Cleanup

```bash
cd terraform
terraform destroy
```

Check if it wipes everything
VPC, ALB, ECS, RDS, IAM, the Secrets Manager secret, CloudWatch log group, NAT EIP.

---

## Pre-commit hooks

A `.pre-commit-config.yaml` is included so formatting / validation / linting / security scans run automatically on every commit.

```bash
brew install pre-commit                    # or: pip install pre-commit
brew install trivy                         # IaC security scanner
brew install terraform-linters/tap/tflint  # tflint lives in a tap, not core
pre-commit install
```

What runs on each commit:

- `terraform_fmt` auto-formats `.tf` / `.tfvars`
- `terraform_validate` `terraform validate` per module (re-inits in a tmp dir, no `.terraform/` needed)
- `terraform_tflint` static linter (unused declarations, deprecated syntax)
- `terraform_trivy` IaC security scan (open SGs, unencrypted storage, etc.). Non-blocking locally; flip `--exit-code=1` in CI to make it gate merges
- `terraform_providers_lock` sanity-checks `.terraform.lock.hcl` is cross-platform
- generic hooks: trailing whitespace, EOF, merge-conflict markers, large files, accidental private keys, line endings

Run against the whole tree manually:

```bash
pre-commit run --all-files
```

Skip on a one-off commit if needed: `git commit --no-verify`.

---

## Layout

```
metabase-iac/
├── README.md
├── .gitignore
└── terraform/
    ├── versions.tf  providers.tf  variables.tf  locals.tf
    ├── main.tf                  # composes the three local modules
    ├── outputs.tf
    ├── terraform.tfvars.example
    └── modules/
        ├── network/             # VPC + 3 SGs (alb / ecs / rds)
        ├── database/            # RDS + RDS-managed master secret
        └── app/                 # ALB + ECS cluster/service + IAM + logs
```

Each local module is a thin wrapper around an official `terraform-aws-modules/*` from the registry

| Local module | Upstream | Version |
| --- | --- | --- |
| `modules/network` | `vpc/aws` | `~> 6.6` |
| `modules/network` | `security-group/aws` (×3) | `~> 5.3` |
| `modules/database` | `rds/aws` | `~> 7.2` |
| `modules/app` | `alb/aws` | `~> 10.5` |
| `modules/app` | `ecs/aws` | `~> 7.5` |
