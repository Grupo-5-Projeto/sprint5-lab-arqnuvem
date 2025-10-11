provider "aws" {
  region = var.aws_region
}

############################
# 1. Verifica se o bucket existe (sem quebrar)
############################
data "aws_s3_bucket" "existing" {
  bucket = var.bucket_name
  # O Terraform vai tentar ler; se não existir, será tratado com try()
  # (nenhum lifecycle postcondition aqui, para evitar erro)
}

# Variável local para verificar se o bucket existe
locals {
  bucket_exists = can(data.aws_s3_bucket.existing.id)
}

############################
# 2. Cria o bucket se não existir
############################
resource "aws_s3_bucket" "lab" {
  count  = local.bucket_exists ? 0 : 1
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "versioning" {
  count  = local.bucket_exists ? 0 : 1
  bucket = aws_s3_bucket.lab[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

############################
# 3. Verifica se o Security Group já existe
############################
data "aws_security_groups" "existing" {
  filter {
    name   = "group-name"
    values = ["sprint5-sg"]
  }
}

locals {
  sg_exists = length(data.aws_security_groups.existing.ids) > 0
}

############################
# 4. Cria o Security Group se não existir
############################
resource "aws_security_group" "allow_ssh_http" {
  count       = local.sg_exists ? 0 : 1
  name        = "sprint5-sg"
  description = "Allow SSH and HTTP"

  ingress {
    description = "Allow SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

############################
# 5. Cria a instância EC2
############################
resource "aws_instance" "app_server" {
  ami           = "ami-0c02fb55956c7d316" # Amazon Linux 2 (us-east-1)
  instance_type = "t2.micro"

  # Se já existir SG, usa ele; senão, usa o novo
  vpc_security_group_ids = local.sg_exists ? [data.aws_security_groups.existing.ids[0]] : [aws_security_group.allow_ssh_http[0].id]

  tags = {
    Name = "Sprint5-EC2"
  }
}

############################
# 6. Outputs
############################
output "bucket_name" {
  value = var.bucket_name
}

output "ec2_public_ip" {
  value = aws_instance.app_server.public_ip
}
