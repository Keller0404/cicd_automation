## ============================================================
## MAIN.TF
## Rede: VPC, subnets, internet gateway, NAT gateway e rotas.
## Valores dinâmicos vêm de var.* (variables.tf);
## nomes e tags vêm de local.* (locals.tf).
## ============================================================


## CRIA A VPC ##
resource "aws_vpc" "vpc" {
  #checkov:skip=CKV2_AWS_11:Ambiente de laboratorio efemero (criado e destruido via pipeline); flow logs dispensados por custo
  cidr_block           = var.cidr_vpc
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.prefixo}-vpc"
  }   # fecha tags
}     # fecha aws_vpc

## CRIA A SUBNET PÚBLICA ##
resource "aws_subnet" "publica" {
  #checkov:skip=CKV_AWS_130:Subnet publica do laboratorio, IP publico automatico intencional
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = var.cidr_subnet_publica
  availability_zone       = var.zona_disponibilidade
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.prefixo}-public-subnet-${local.sufixo_az}"
  }
}# fecha aws_vpc


## CRIA A SUBNET PRIVADA ##
resource "aws_subnet" "privada" {
  vpc_id            = aws_vpc.vpc.id
  cidr_block        = var.cidr_subnet_privada
  availability_zone = var.zona_disponibilidade

  tags = {
    Name = "${local.prefixo}-private-subnet-${local.sufixo_az}"
  }
}# fecha aws_vpc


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

# CKV2_AWS_12: assume o SG padrão da VPC e remove todas as regras dele.
# Nada no projeto usa o SG padrão (as instâncias usam aws_security_group.instancias).
# CKV2_AWS_12: assume o SG padrão da VPC e remove todas as regras dele.
resource "aws_default_security_group" "padrao" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-default-sg-bloqueado"
  }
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
## SEGUNDA AZ (us-east-1b)
## ============================================================


## CRIA A SUBNET PÚBLICA 1B ##
resource "aws_subnet" "publica_1b" {
  #checkov:skip=CKV_AWS_130:Subnet publica do laboratorio, IP publico automatico intencional
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = var.cidr_subnet_publica_1b
  availability_zone       = var.zona_disponibilidade_1b
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.prefixo}-public-subnet-${local.sufixo_az_1b}"
  }
}


## CRIA A SUBNET PRIVADA 1B ##
resource "aws_subnet" "privada_1b" {
  vpc_id            = aws_vpc.vpc.id
  cidr_block        = var.cidr_subnet_privada_1b
  availability_zone = var.zona_disponibilidade_1b

  tags = {
    Name = "${local.prefixo}-private-subnet-${local.sufixo_az_1b}"
  }
}

## ASSOCIA A TABELA PÚBLICA À SUBNET PÚBLICA 1B ##
resource "aws_route_table_association" "publica_1b" {
  subnet_id      = aws_subnet.publica_1b.id
  route_table_id = aws_route_table.publica.id
}

## CRIA O ELASTIC IP DO NAT GATEWAY 1B ##
resource "aws_eip" "nat_1b" {
  count  = var.criar_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "${local.prefixo}-eip-nat-${local.sufixo_az_1b}"
  }

  depends_on = [aws_internet_gateway.igw]
}


## CRIA O NAT GATEWAY NA SUBNET PÚBLICA 1B ##
resource "aws_nat_gateway" "nat_1b" {
  count         = var.criar_nat_gateway ? 1 : 0
  subnet_id     = aws_subnet.publica_1b.id
  allocation_id = aws_eip.nat_1b[0].id

  tags = {
    Name = "${local.prefixo}-nat-gw-${local.sufixo_az_1b}"
  }

  # Garante que a subnet pública 1b já está roteada para o IGW
  depends_on = [aws_route_table_association.publica_1b]
}

## CRIA A TABELA DE ROTA PRIVADA 1B ##
resource "aws_route_table" "privada_1b" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-private-rt-${local.sufixo_az_1b}"
  }
}

## ADICIONA A ROTA PARA O NAT 1B (só se o NAT existir) ##
resource "aws_route" "privada_nat_1b" {
  count                  = var.criar_nat_gateway ? 1 : 0
  route_table_id         = aws_route_table.privada_1b.id
  destination_cidr_block = local.internet
  nat_gateway_id         = aws_nat_gateway.nat_1b[0].id
}

## ASSOCIA A TABELA PRIVADA 1B À SUBNET PRIVADA 1B ##
resource "aws_route_table_association" "privada_1b" {
  subnet_id      = aws_subnet.privada_1b.id
  route_table_id = aws_route_table.privada_1b.id
}

