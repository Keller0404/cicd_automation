## ============================================================
## EXEMPLO DE VALORES PERSONALIZADOS
## Uso: terraform apply -var-file="exemplo.tfvars"
## Só é preciso informar o que for DIFERENTE do padrão do variables.tf.
## ============================================================

projeto  = "CLC16"
ambiente = "dev"

tags_adicionais = {
  Responsavel = "Keller"
}

# Desligue para economizar em estudos (a subnet privada fica sem internet)
criar_nat_gateway = true

instancias = {
  web = {
    tipo   = "t3.micro"
    subnet = "publica"
  }
  app = {
    tipo          = "t3.micro"
    subnet        = "privada"
    tamanho_disco = 10
  }
}

regras_entrada = {
  ssh = {
    porta     = 22
    cidr      = "203.0.113.10/32" # troque pelo seu IP: curl https://checkip.amazonaws.com
    descricao = "SSH somente do meu IP"
  }
  http = {
    porta     = 80
    cidr      = "0.0.0.0/0"
    descricao = "HTTP"
  }
}
