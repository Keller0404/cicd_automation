## ============================================================
## EC2.TF
## EC2 pública com Apache na subnet pública da segunda AZ (1c).
## Reaproveita do instances.tf: AMI (data.aws_ami.linux),
## key pair (aws_key_pair.chave) e security group (instancias).
## Valores dinâmicos vêm de var.* (variables.tf);
## nomes e tags vêm de local.* (locals.tf).
## ============================================================


## CRIA A EC2 COM APACHE NA SUBNET PÚBLICA 1B ##
resource "aws_instance" "web_1b" {
  #checkov:skip=CKV_AWS_88:Servidor web Apache de laboratorio, IP publico intencional
  ami                         = data.aws_ami.linux.id
  instance_type               = var.tipo_instancia_web
  subnet_id                   = aws_subnet.publica_1b.id
  vpc_security_group_ids      = [aws_security_group.instancias.id]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.chave.key_name
  iam_instance_profile        = var.perfil_instancia   # CKV2_AWS_41

  monitoring    = true   # CKV_AWS_126 - monitoramento detalhado (1 min)
  ebs_optimized = true   # CKV_AWS_135

  # Exige IMDSv2 (token) para acessar os metadados da instância
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Disco raiz criptografado
  root_block_device {
    volume_type = "gp3"
    encrypted   = true   # CKV_AWS_8
  }

  # Script de inicialização em arquivo separado (scripts/user-data-apache.sh)
  user_data = templatefile("${path.module}/scripts/user-data-apache.sh", {
    nome_aluno = var.nome_aluno
    turma      = var.turma
  })

  # Se o user_data mudar, recria a instância (o script só roda no 1º boot)
  user_data_replace_on_change = true

  tags = {
    Name = "${local.prefixo}-ec2-apache-${local.sufixo_az_1b}"
  }

  # Garante que a subnet pública 1b já está roteada para o IGW
  depends_on = [aws_route_table_association.publica_1b]
}