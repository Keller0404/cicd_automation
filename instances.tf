## ============================================================
## INSTANCES.TF
## Instâncias EC2 e tudo o que elas precisam: AMI, chave SSH
## e security group. A rede vem do main.tf por referência.
## ============================================================


## BUSCA A AMI MAIS RECENTE (filtro definido em var.filtro_nome_ami) ##
data "aws_ami" "linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = [var.filtro_nome_ami]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}


## ------------------------------------------------------------
## CHAVE SSH
## ------------------------------------------------------------

## GERA O PAR DE CHAVES (PRIVADA + PÚBLICA) ##
resource "tls_private_key" "chave" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

## CADASTRA A CHAVE PÚBLICA NA AWS ##
resource "aws_key_pair" "chave" {
  key_name   = var.nome_chave
  public_key = tls_private_key.chave.public_key_openssh

  tags = {
    Name = var.nome_chave
  }
}

## SALVA A CHAVE PRIVADA NA PASTA DO PROJETO ##
resource "local_sensitive_file" "chave_pem" {
  content         = tls_private_key.chave.private_key_pem
  filename        = "${path.module}/${var.nome_chave}.pem"
  file_permission = "0400" # equivale ao "chmod 400"
}


## ------------------------------------------------------------
## SECURITY GROUP
## ------------------------------------------------------------

## CRIA O SECURITY GROUP DAS INSTÂNCIAS ##
resource "aws_security_group" "instancias" {
  name        = "${local.prefixo}-instancias-sg"
  description = "Security group das instancias EC2"
  vpc_id      = aws_vpc.vpc.id

  tags = {
    Name = "${local.prefixo}-instancias-sg"
  }
}

## CRIA UMA REGRA DE ENTRADA PARA CADA ITEM DE var.regras_entrada ##
resource "aws_vpc_security_group_ingress_rule" "entrada" {
  #checkov:skip=CKV_AWS_260:Porta 80 publica intencional para o servidor web do laboratorio
  for_each = var.regras_entrada

  security_group_id = aws_security_group.instancias.id
  description       = each.value.descricao
  ip_protocol       = "tcp"
  from_port         = each.value.porta
  to_port           = each.value.porta

  # SSH só a partir do seu IP; demais regras usam o CIDR definido na variável
  cidr_ipv4 = each.key == "ssh" ? local.meu_ip_cidr : each.value.cidr   # CKV_AWS_24

  tags = {
    Name = "${local.prefixo}-${each.key}"
  }
}
## LIBERA TODA A SAÍDA (no Terraform o SG nasce sem regra de saída) ##
resource "aws_vpc_security_group_egress_rule" "saida" {
  security_group_id = aws_security_group.instancias.id
  description       = "Saida liberada"
  ip_protocol       = "-1"
  cidr_ipv4         = local.internet
}


## ------------------------------------------------------------
## INSTÂNCIAS EC2
## ------------------------------------------------------------

## CRIA UMA INSTÂNCIA PARA CADA ITEM DE var.instancias ##
resource "aws_instance" "this" {
  for_each = var.instancias

  ami                    = data.aws_ami.linux.id
  instance_type          = each.value.tipo
  subnet_id              = local.subnets[each.value.subnet]
  vpc_security_group_ids = [aws_security_group.instancias.id]
  key_name               = aws_key_pair.chave.key_name
  iam_instance_profile   = var.perfil_instancia   # CKV2_AWS_41

  monitoring    = true   # CKV_AWS_126
  ebs_optimized = true   # CKV_AWS_135

  # Exige IMDSv2 (boa prática de segurança, valor fixo)
  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = each.value.tamanho_disco
    encrypted   = true
  }

  # Script de inicialização mantido em arquivo próprio (scripts/user_data.sh.tftpl)
  user_data = templatefile("${path.module}/scripts/user_data.sh.tftpl", {
    projeto   = var.projeto
    instancia = each.key
  })

  # Garante que as rotas existam antes do primeiro boot (o script precisa de internet)
  depends_on = [
    aws_route_table_association.publica,
    aws_route_table_association.privada,
    aws_route.privada_nat,
  ]

  tags = {
    Name = "${local.prefixo}-${each.key}"
  }
}