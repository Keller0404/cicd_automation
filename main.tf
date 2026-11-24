## ============================================================
## MAIN.TF
## Rede: VPC, subnets, internet gateway, NAT gateway e rotas.
## Valores dinâmicos vêm de var.* (variables.tf);
## nomes e tags vêm de local.* (locals.tf).
## ============================================================


## CRIA A VPC ##
resource "aws_vpc" "vpc" {
  cidr_block           = var.cidr_vpc
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.prefixo}-vpc"
  }
}


## CRIA A SUBNET PÚBLICA ##
resource "aws_subnet" "publica" {
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = var.cidr_subnet_publica
  availability_zone       = var.zona_disponibilidade
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.prefixo}-public-subnet-${local.sufixo_az}"
  }
}


## CRIA A SUBNET PRIVADA ##
resource "aws_subnet" "privada" {
  vpc_id            = aws_vpc.vpc.id
  cidr_block        = var.cidr_subnet_privada
  availability_zone = var.zona_disponibilidade

  tags = {
    Name = "${local.prefixo}-private-subnet-${local.sufixo_az}"
  }
}


## CRIA O INTERNET GATEWAY E ANEXA À VPC ##
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-igw"
  }
}


## CRIA A TABELA DE ROTA PÚBLICA COM SAÍDA PELO IGW ##
resource "aws_route_table" "publica" {
  vpc_id = aws_vpc.vpc.id

  route {
    cidr_block = local.internet
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${local.prefixo}-public-rt"
  }
}

## ASSOCIA A TABELA PÚBLICA À SUBNET PÚBLICA ##
resource "aws_route_table_association" "publica" {
  subnet_id      = aws_subnet.publica.id
  route_table_id = aws_route_table.publica.id
}


## CRIA O ELASTIC IP DO NAT GATEWAY ##
# count = 1 cria o recurso; count = 0 não cria (controlado por var.criar_nat_gateway)
resource "aws_eip" "nat" {
  count  = var.criar_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "${local.prefixo}-eip-nat-${local.sufixo_az}"
  }

  depends_on = [aws_internet_gateway.igw]
}

## CRIA O NAT GATEWAY NA SUBNET PÚBLICA ##
resource "aws_nat_gateway" "nat" {
  count         = var.criar_nat_gateway ? 1 : 0
  subnet_id     = aws_subnet.publica.id
  allocation_id = aws_eip.nat[0].id

  tags = {
    Name = "${local.prefixo}-nat-gw-${local.sufixo_az}"
  }

  depends_on = [aws_internet_gateway.igw]
}


## CRIA A TABELA DE ROTA PRIVADA ##
resource "aws_route_table" "privada" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-private-rt-${local.sufixo_az}"
  }
}

## ADICIONA A ROTA PARA O NAT (só se o NAT existir) ##
resource "aws_route" "privada_nat" {
  count                  = var.criar_nat_gateway ? 1 : 0
  route_table_id         = aws_route_table.privada.id
  destination_cidr_block = local.internet
  nat_gateway_id         = aws_nat_gateway.nat[0].id
}

## ASSOCIA A TABELA PRIVADA À SUBNET PRIVADA ##
resource "aws_route_table_association" "privada" {
  subnet_id      = aws_subnet.privada.id
  route_table_id = aws_route_table.privada.id
}


# ##CRIA BUCKET
# resource "aws_s3_bucket" "this" {
#   bucket = "terraform-state-keller-clc16-644108293119-us-east-1-an"
# }

# resource "aws_s3_bucket_versioning" "this" {
#   bucket = aws_s3_bucket.this.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }

# resource "aws_s3_bucket_public_access_block" "this" {
#   bucket                  = aws_s3_bucket.this.id
#   block_public_acls       = true
#   block_public_policy     = true
#   ignore_public_acls      = true
#   restrict_public_buckets = true
# }

## ============================================================
## SEGUNDA AZ (us-east-1c)
## ============================================================


## CRIA A SUBNET PÚBLICA 1C ##
resource "aws_subnet" "publica_1c" {
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = var.cidr_subnet_publica_1c
  availability_zone       = var.zona_disponibilidade_1c
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.prefixo}-public-subnet-${local.sufixo_az_1c}"
  }
}


## CRIA A SUBNET PRIVADA 1C ##
resource "aws_subnet" "privada_1c" {
  vpc_id            = aws_vpc.vpc.id
  cidr_block        = var.cidr_subnet_privada_1c
  availability_zone = var.zona_disponibilidade_1c

  tags = {
    Name = "${local.prefixo}-private-subnet-${local.sufixo_az_1c}"
  }
}

## ASSOCIA A TABELA PÚBLICA À SUBNET PÚBLICA 1C ##
resource "aws_route_table_association" "publica_1c" {
  subnet_id      = aws_subnet.publica_1c.id
  route_table_id = aws_route_table.publica.id
}

## CRIA O ELASTIC IP DO NAT GATEWAY 1C ##
resource "aws_eip" "nat_1c" {
  count  = var.criar_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "${local.prefixo}-eip-nat-${local.sufixo_az_1c}"
  }

  depends_on = [aws_internet_gateway.igw]
}


## CRIA O NAT GATEWAY NA SUBNET PÚBLICA 1C ##
resource "aws_nat_gateway" "nat_1c" {
  count         = var.criar_nat_gateway ? 1 : 0
  subnet_id     = aws_subnet.publica_1c.id
  allocation_id = aws_eip.nat_1c[0].id

  tags = {
    Name = "${local.prefixo}-nat-gw-${local.sufixo_az_1c}"
  }

  # Garante que a subnet pública 1c já está roteada para o IGW
  depends_on = [aws_route_table_association.publica_1c]
}

## CRIA A TABELA DE ROTA PRIVADA 1C ##
resource "aws_route_table" "privada_1c" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-private-rt-${local.sufixo_az_1c}"
  }
}

## ADICIONA A ROTA PARA O NAT 1C (só se o NAT existir) ##
resource "aws_route" "privada_nat_1c" {
  count                  = var.criar_nat_gateway ? 1 : 0
  route_table_id         = aws_route_table.privada_1c.id
  destination_cidr_block = local.internet
  nat_gateway_id         = aws_nat_gateway.nat_1c[0].id
}

## ASSOCIA A TABELA PRIVADA 1C À SUBNET PRIVADA 1C ##
resource "aws_route_table_association" "privada_1c" {
  subnet_id      = aws_subnet.privada_1c.id
  route_table_id = aws_route_table.privada_1c.id
}

