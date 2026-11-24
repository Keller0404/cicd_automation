## ============================================================
## OUTPUTS.TF
## Valores exibidos ao final do "terraform apply".
## Para ver de novo depois: terraform output
## ============================================================


## ------------------------------------------------------------
## REDE
## ------------------------------------------------------------

output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.vpc.id
}

output "subnet_publica_id" {
  description = "ID da subnet pública"
  value       = aws_subnet.publica.id
}

output "subnet_privada_id" {
  description = "ID da subnet privada"
  value       = aws_subnet.privada.id
}

output "internet_gateway_id" {
  description = "ID do internet gateway"
  value       = aws_internet_gateway.igw.id
}

output "nat_gateway_id" {
  description = "ID do NAT gateway (null se criar_nat_gateway = false)"
  value       = one(aws_nat_gateway.nat[*].id)
}

output "nat_ip_publico" {
  description = "IP público de saída do NAT gateway"
  value       = one(aws_eip.nat[*].public_ip)
}


## ------------------------------------------------------------
## INSTÂNCIAS
## ------------------------------------------------------------

output "instancias" {
  description = "Dados de cada instância criada"
  value = {
    for nome, inst in aws_instance.this : nome => {
      id         = inst.id
      ip_privado = inst.private_ip
      ip_publico = inst.public_ip
      url        = inst.public_ip != "" ? "http://${inst.public_ip}" : null
      ssh        = inst.public_ip != "" ? "ssh -i ${local_sensitive_file.chave_pem.filename} ec2-user@${inst.public_ip}" : null
    }
  }
}

output "ami_utilizada" {
  description = "Nome da AMI usada nas instâncias"
  value       = data.aws_ami.linux.name
}

output "chave_privada_arquivo" {
  description = "Caminho do arquivo .pem para acesso SSH"
  value       = local_sensitive_file.chave_pem.filename
}

# ## NOME E ARN DO BUCKET DO STATE ##
# output "bucket_state_nome" {
#   description = "Nome do bucket do remote state (usar no backend.tf)"
#   value       = aws_s3_bucket.state.bucket
# }

# output "bucket_state_arn" {
#   description = "ARN do bucket do remote state"
#   value       = aws_s3_bucket.state.arn
# }

## SUBNETS DA SEGUNDA AZ ##
output "subnet_publica_1b" {
  description = "Subnet pública da us-east-1b"
  value = {
    id   = aws_subnet.publica_1b.id
    cidr = aws_subnet.publica_1b.cidr_block
    az   = aws_subnet.publica_1b.availability_zone
  }
}

output "subnet_privada_1b" {
  description = "Subnet privada da us-east-1b"
  value = {
    id   = aws_subnet.privada_1b.id
    cidr = aws_subnet.privada_1b.cidr_block
    az   = aws_subnet.privada_1b.availability_zone
  }
}

## ASSOCIAÇÃO DA SUBNET PÚBLICA 1B ##
output "assoc_publica_1b" {
  description = "Associação da subnet pública 1b com a route table pública"
  value = {
    association_id = aws_route_table_association.publica_1b.id
    subnet_id      = aws_route_table_association.publica_1b.subnet_id
    route_table_id = aws_route_table_association.publica_1b.route_table_id
  }
}

## ELASTIC IP E NAT GATEWAY 1B ##
output "eip_nat_1b" {
  description = "Elastic IP do NAT 1b (null se o NAT estiver desligado)"
  value = var.criar_nat_gateway ? {
    allocation_id = one(aws_eip.nat_1b[*].id)
    public_ip     = one(aws_eip.nat_1b[*].public_ip)
  } : null
}

output "nat_gateway_1b" {
  description = "NAT Gateway 1b (null se o NAT estiver desligado)"
  value = var.criar_nat_gateway ? {
    id        = one(aws_nat_gateway.nat_1b[*].id)
    public_ip = one(aws_nat_gateway.nat_1b[*].public_ip)
    subnet_id = one(aws_nat_gateway.nat_1b[*].subnet_id)
  } : null
}

## ROUTE TABLE PRIVADA 1B E ASSOCIAÇÃO ##
output "route_table_privada_1b_id" {
  description = "ID da route table privada 1b"
  value       = aws_route_table.privada_1b.id
}

output "assoc_privada_1b" {
  description = "Associação da subnet privada 1b com a route table privada 1b"
  value = {
    association_id = aws_route_table_association.privada_1b.id
    subnet_id      = aws_route_table_association.privada_1b.subnet_id
    route_table_id = aws_route_table_association.privada_1b.route_table_id
  }
}


