
# -------------------------------------------------------------
# Ubuntu 22.04 LTS AMI
# -------------------------------------------------------------

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -------------------------------------------------------------
# Default VPC
# -------------------------------------------------------------

data "aws_vpc" "default" {
  default = true
}

# -------------------------------------------------------------
# Security Group: Nagios
# -------------------------------------------------------------

resource "aws_security_group" "nagios_sg" {
  name        = "ems-nagios-sg-${var.environment}"
  description = "Security group for EMS Nagios Monitoring"
  vpc_id      = data.aws_vpc.default.id

  # Public SSH - key authentication only at OS level
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Nagios Web UI (Apache2)
  ingress {
    description = "Nagios Web UI"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ICMP Ping
  ingress {
    description = "ICMP Ping"
    from_port   = 8
    to_port     = 0
    protocol    = "icmp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "ems-nagios-sg"
    Environment = var.environment
    Project     = "Employee-Management-System"
  }
}

# -------------------------------------------------------------
# Security Group: Application Server
# -------------------------------------------------------------

resource "aws_security_group" "app_sg" {
  name        = "ems-app-sg-${var.environment}"
  description = "Security group for EMS application"
  vpc_id      = data.aws_vpc.default.id

  # Public SSH
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTP
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Frontend UI (React / Vite container on port 5173)
  ingress {
    description = "Frontend UI"
    from_port   = 5173
    to_port     = 5173
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Backend REST API (Express / Node container on port 5000)
  ingress {
    description = "Backend REST API"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Jenkins Web UI and GitHub Webhooks
  ingress {
    description = "Jenkins UI and Webhooks"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # NRPE: allow Nagios server only
  ingress {
    description     = "NRPE from Nagios"
    from_port       = 5666
    to_port         = 5666
    protocol        = "tcp"
    security_groups = [aws_security_group.nagios_sg.id]
  }

  # ICMP Ping (Echo Request) for Nagios monitoring
  ingress {
    description = "ICMP Ping"
    from_port   = 8
    to_port     = 0
    protocol    = "icmp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "ems-app-sg"
    Environment = var.environment
    Project     = "Employee-Management-System"
  }
}

# -------------------------------------------------------------
# EC2: Application Server
# -------------------------------------------------------------

resource "aws_instance" "app_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.app_instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [
    aws_security_group.app_sg.id
  ]

  associate_public_ip_address = true

  # Avoid additional detailed monitoring charges
  monitoring = false

  # Avoid surplus CPU credit charges
  credit_specification {
    cpu_credits = "standard"
  }

  # Require IMDSv2
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Name        = "EMS-App-Server"
    Role        = "Application-Jenkins"
    Environment = var.environment
    Project     = "Employee-Management-System"
    Runtime     = "10-days"
  }
}

# -------------------------------------------------------------
# EC2: Nagios Monitoring Server
# -------------------------------------------------------------

resource "aws_instance" "nagios_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.nagios_instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [
    aws_security_group.nagios_sg.id
  ]

  associate_public_ip_address = true

  monitoring = false

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size           = 10
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Name        = "EMS-Nagios-Server"
    Role        = "Monitoring"
    Environment = var.environment
    Project     = "Employee-Management-System"
    Runtime     = "10-days"
  }
}
