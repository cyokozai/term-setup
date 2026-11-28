# 色分けを見比べるためのサンプル（値はすべて例。apply しない）
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "env" {
  type        = string
  default     = "dev"
  description = "環境名"
  validation {
    condition     = contains(["dev", "stg", "prd"], var.env)
    error_message = "env は dev / stg / prd のどれか。"
  }
}

variable "subnets" {
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    a = { cidr = "192.0.2.0/26", az = "ap-northeast-1a" }
    c = { cidr = "192.0.2.64/26", az = "ap-northeast-1c" }
  }
}

variable "ingress_rules" {
  type = list(object({
    port  = number
    cidrs = list(string)
  }))
  default = [
    { port = 80, cidrs = ["198.51.100.0/24"] },
    { port = 443, cidrs = ["203.0.113.0/24"] },
  ]
}

locals {
  name_prefix = "demo-${var.env}"
  common_tags = merge(
    { Project = "demo", Env = upper(var.env) },
    var.env == "prd" ? { Critical = "true" } : {},
  )
  azs = sort(distinct([for s in var.subnets : s.az]))
}

resource "aws_vpc" "main" {
  cidr_block           = "192.0.2.0/24"
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${local.name_prefix}-vpc" })
}

resource "aws_subnet" "this" {
  for_each          = var.subnets
  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az
  tags              = { Name = "${local.name_prefix}-${each.key}" }
}

resource "aws_security_group" "web" {
  name   = "${local.name_prefix}-web"
  vpc_id = aws_vpc.main.id

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      from_port   = ingress.value.port
      to_port     = ingress.value.port
      protocol    = "tcp"
      cidr_blocks = ingress.value.cidrs
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_instance" "web" {
  count         = var.env == "prd" ? 2 : 1
  ami           = data.aws_ami.example.id
  instance_type = "t3.micro"
  subnet_id     = values(aws_subnet.this)[count.index % length(aws_subnet.this)].id

  user_data = <<-EOT
    #!/bin/bash
    echo "hello from ${local.name_prefix}-${count.index}" > /tmp/hello
    %{ for az in local.azs ~}
    echo "az: ${az}"
    %{ endfor ~}
  EOT

  depends_on = [aws_security_group.web]
}

data "aws_ami" "example" {
  most_recent = true
  owners      = ["self"]
  filter {
    name   = "name"
    values = ["demo-*"]
  }
}

module "dns" {
  source  = "./modules/dns"
  zone    = "example.com"
  records = { for i, inst in aws_instance.web : "web${i}" => inst.private_ip }
}

output "subnet_ids" {
  value     = [for k, s in aws_subnet.this : s.id]
  sensitive = false
}

/* ブロックコメント
   も色を見る */
