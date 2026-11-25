## ============================================================
## VARIABLES.TF
## Tudo o que é DINÂMICO, ou seja, que pode mudar entre ambientes
## ou execuções. Para alterar um valor sem editar este arquivo,
## use um arquivo .tfvars ou a opção -var no terraform apply.
## ============================================================


## ------------------------------------------------------------
## GERAIS
## ------------------------------------------------------------

variable "regiao" {
  description = "Região da AWS onde os recursos serão criados"
  type        = string
  default     = "us-east-1"
}

variable "projeto" {
  description = "Nome do projeto, usado como prefixo no nome de todos os recursos"
  type        = string
  default     = "CLC16"
}

variable "ambiente" {
  description = "Ambiente de implantação"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "hml", "prd"], var.ambiente)
    error_message = "O ambiente deve ser dev, hml ou prd."
  }
}

variable "tags_adicionais" {
  description = "Tags extras aplicadas a todos os recursos (ex.: { Responsavel = \"Keller\" })"
  type        = map(string)
  default     = {}
}


## ------------------------------------------------------------
## REDE (usadas no main.tf)
## ------------------------------------------------------------

variable "zona_disponibilidade" {
  description = "Zona de disponibilidade das subnets"
  type        = string
  default     = "us-east-1a"
}

variable "cidr_vpc" {
  description = "Bloco CIDR da VPC"
  type        = string
  default     = "10.10.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_vpc, 0))
    error_message = "cidr_vpc deve ser um bloco CIDR válido, como 10.0.0.0/16."
  }
}

variable "cidr_subnet_publica" {
  description = "Bloco CIDR da subnet pública"
  type        = string
  default     = "10.10.2.0/24"
}

variable "cidr_subnet_privada" {
  description = "Bloco CIDR da subnet privada"
  type        = string
  default     = "10.10.3.0/24"
}

variable "criar_nat_gateway" {
  description = "Cria o NAT Gateway (desligue em estudos para economizar; a subnet privada fica sem internet)"
  type        = bool
  default     = true
}


## ------------------------------------------------------------
## INSTÂNCIAS (usadas no instances.tf)
## ------------------------------------------------------------

variable "instancias" {
  description = <<-EOT
    Instâncias EC2 a criar. A chave do mapa é o nome da instância.
      tipo          = tipo da instância (ex.: t3.micro)
      subnet        = "publica" ou "privada"
      tamanho_disco = tamanho do disco raiz em GB
  EOT
  type = map(object({
    tipo          = string
    subnet        = string
    tamanho_disco = optional(number, 8)
  }))

  default = {
    web = {
      tipo   = "t3.micro"
      subnet = "publica"
    }
  }

  validation {
    condition     = alltrue([for i in values(var.instancias) : contains(["publica", "privada"], i.subnet)])
    error_message = "O campo subnet de cada instância deve ser \"publica\" ou \"privada\"."
  }
}

variable "filtro_nome_ami" {
  description = "Padrão de nome da AMI a buscar (o padrão é o Amazon Linux 2023 x86_64)"
  type        = string
  default     = "al2023-ami-2023.*-x86_64"
}

variable "nome_chave" {
  description = "Nome do key pair criado na AWS e do arquivo .pem local"
  type        = string
  default     = "clc16-dev-key"
}

variable "regras_entrada" {
  description = "Portas liberadas no security group das instâncias"
  type = map(object({
    porta     = number
    cidr      = string
    descricao = string
  }))

  default = {
    ssh = {
      porta     = 22
      cidr      = "0.0.0.0/0" # em uso real, troque pelo seu IP com /32
      descricao = "SSH"
    }
    http = {
      porta     = 80
      cidr      = "0.0.0.0/0"
      descricao = "HTTP"
    }
  }
}

# ## PREFIXO DO BUCKET DO REMOTE STATE ##
# # O ID da conta, a região e o sufixo -an são adicionados automaticamente
# variable "bucket_state_prefixo" {
#   description = "Prefixo do nome do bucket do remote state"
#   type        = string
#   default     = "terraform-state-keller-clc16"
# }

## RETENÇÃO DAS VERSÕES ANTIGAS DO STATE ##
variable "dias_retencao_versoes_state" {
  description = "Dias para manter versões antigas do state antes de expirar"
  type        = number
  default     = 90
}

## ZONA DE DISPONIBILIDADE DA SEGUNDA AZ ##
variable "zona_disponibilidade_1b" {
  description = "Zona de disponibilidade das subnets da segunda AZ"
  type        = string
  default     = "us-east-1b"
}

## CIDR DA SUBNET PÚBLICA 1B ##
variable "cidr_subnet_publica_1b" {
  description = "Bloco CIDR da subnet pública na us-east-1b"
  type        = string
  default     = "10.10.4.0/24"
}

## CIDR DA SUBNET PRIVADA 1B ##
variable "cidr_subnet_privada_1b" {
  description = "Bloco CIDR da subnet privada na us-east-1b"
  type        = string
  default     = "10.10.5.0/24"
}

## TIPO DA INSTÂNCIA WEB 1B ##
variable "tipo_instancia_web" {
  description = "Tipo da instância EC2 com Apache na us-east-1b"
  type        = string
  default     = "t3.micro"
}

## DADOS EXIBIDOS NA PÁGINA DO APACHE ##
variable "nome_aluno" {
  description = "Nome exibido na página inicial do Apache"
  type        = string
  default     = "Keller Reis de Paiva"
}

variable "turma" {
  description = "Turma exibida na página inicial do ApacheV2"
  type        = string
  default     = "CLC 16"
}

variable "meu_ip" {
  description = "IP publico autorizado para SSH (aceita 200.100.50.25 ou 200.100.50.25/32)"
  type        = string

  validation {
    condition = (
      can(cidrhost(strcontains(trimspace(var.meu_ip), "/") ? trimspace(var.meu_ip) : "${trimspace(var.meu_ip)}/32", 0))
      && trimspace(var.meu_ip) != "0.0.0.0/0"
    )
    error_message = "Informe um IP valido (ex.: 200.100.50.25 ou 200.100.50.25/32), diferente de 0.0.0.0/0."
  }
}

locals {
  # Normaliza: remove espaços e acrescenta /32 se vier só o IP
  meu_ip_cidr = strcontains(trimspace(var.meu_ip), "/") ? trimspace(var.meu_ip) : "${trimspace(var.meu_ip)}/32"
}

variable "perfil_instancia" {
  description = "Instance profile IAM associado as instancias EC2_B"
  type        = string
  default     = "LabInstanceProfile"   # perfil pronto do AWS Academy Learner Lab
}