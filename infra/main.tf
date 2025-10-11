provider "aws" {
  region = var.aws_region
}

# Criar bucket S3
resource "aws_s3_bucket" "lab" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.lab.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Criar par de chaves SSH (nome: sprint5-key)
resource "aws_key_pair" "sprint5_key" {
  key_name   = "sprint5-key"
  public_key = file("~/.ssh/sprint5-key.pub") # use a sua chave pública local
}

# Criar Security Group permitindo SSH e HTTP
resource "aws_security_group" "allow_ssh_http" {
  name        = "sprint5-sg"
  description = "Permitir SSH e HTTP"

  ingress {
    description = "Permitir SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Permitir HTTP"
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

# Criar instância EC2
resource "aws_instance" "app_server" {
  ami                    = "ami-0c02fb55956c7d316" # Amazon Linux 2 (us-east-1)
  instance_type          = "t2.micro"
  key_name               = aws_key_pair.sprint5_key.key_name
  vpc_security_group_ids = [aws_security_group.allow_ssh_http.id]

  tags = {
    Name = "Sprint5-EC2"
  }
}

# Outputs
output "bucket_name" {
  value = aws_s3_bucket.lab.bucket
}

output "ec2_public_ip" {
  value = aws_instance.app_server.public_ip
}
