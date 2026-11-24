## ============================================================
## LOCALS.TF
## Valores calculados a partir das variáveis e reaproveitados
## nos demais arquivos. Evita repetir a mesma expressão várias vezes.
## ============================================================

locals {
  # Prefixo dos nomes: "clc16-dev"
  prefixo = "${lower(var.projeto)}-${var.ambiente}"

  # Sufixo da zona de disponibilidade: "us-east-1a" -> "1a"
  sufixo_az = replace(var.zona_disponibilidade, var.regiao, "")

  # Tags presentes em todos os recursos (usadas no providers.tf)
  tags_comuns = merge(
    {
      Projeto    = var.projeto
      Ambiente   = var.ambiente
      Gerenciado = "terraform"
    },
    var.tags_adicionais
  )

  # Traduz "publica"/"privada" (da variável instancias) para o ID real da subnet
  subnets = {
    publica = aws_subnet.publica.id
    privada = aws_subnet.privada.id
  }

  # Destino padrão de rota para a internet (valor fixo)
  internet = "0.0.0.0/0"
}

#  ## NOME DO BUCKET DO STATE (formato do namespace regional: prefixo-conta-regiao-an) ##
# locals {
#   bucket_state = "${var.bucket_state_prefixo}-${data.aws_caller_identity.atual.account_id}-${data.aws_region.atual.region}-an"
# }

## SUFIXO DA SEGUNDA AZ (ex.: "us-east-1c" -> "1c") ##
locals {
  sufixo_az_1b = regex("[0-9][a-z]$", var.zona_disponibilidade_1b)
}