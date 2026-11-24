## ============================================================
## PROVIDERS.TF
## Versões do Terraform e dos providers, e configuração da AWS.
## ============================================================

terraform {
  required_version = ">= 1.10"

  required_providers {
    # Cria os recursos na AWS
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.37"
    }

    # Gera o par de chaves SSH (privada + pública)
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }

    # Grava a chave privada em um arquivo .pem local
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "aws" {
  region = var.regiao

  # Tags aplicadas automaticamente a TODOS os recursos da AWS
  default_tags {
    tags = local.tags_comuns
  }
}
