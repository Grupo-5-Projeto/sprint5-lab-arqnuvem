provider "aws" {
  region = var.aws_region
}

############################
# 1. Verifica se o bucket já existe
############################
data "aws_s3_bucket" "existing" {
  bucket = var.bucket_name
  # Ignora erro se não existir
  count  = can(aws_s3_bucket.lab) ? 0 : 0
}

############################
# 2. Cria o bucket apenas se não existir
############################
resource "aws_s3_bucket" "lab" {
  count  = length(data.aws_s3_bucket.existing) == 0 ? 1 : 0
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "versioning" {
  count  = length(data.aws_s3_bucket.existing) == 0 ? 1 : 0
  bucket = aws_s3_bucket.lab[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

############################
# 3. Verifica se o Security Group já existe
############################
data "aws_security_group" "existing_sg" {
  filter {
    name   = "group-name"
    values = ["sprint5-sg"]
  }
}

############################
# 4. Cria o Security Group apenas se não existir
############################
resource "aws_security_group" "allow_ssh_http" {
  count       = length(data.aws_security_group.existing_sg.ids) == 0 ? 1 : 0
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

  # Associa o SG existente ou o novo
  vpc_security_group_ids = length(data.aws_security_group.existing_sg.ids) > 0 ? data.aws_security_group.existing_sg.ids : [aws_security_group.allow_ssh_http[0].id]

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
