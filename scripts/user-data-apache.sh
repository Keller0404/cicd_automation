#!/bin/bash
## ============================================================
## USER-DATA-APACHE.SH
## Executado no 1º boot da EC2: instala o Apache e publica uma
## página com o ID da instância e a zona de disponibilidade.
## Variáveis do Terraform (templatefile): nome_aluno, turma.
## ============================================================

## INSTALA O APACHE ##
dnf install -y httpd

## OBTÉM ID DA INSTÂNCIA E AZ VIA IMDSv2 ##
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
IID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

## CRIA A PÁGINA INICIAL ##
cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html><head><meta charset="UTF-8"><title>${turma}</title></head>
<body style="font-family:sans-serif;text-align:center;margin-top:60px">
<h1>CHEGUEI ATÉ AQUI - ${nome_aluno} - ${turma}</h1>
<p>Instância: $IID</p>
<p>Zona: $AZ</p>
</body></html>
HTML

## INICIA O APACHE E HABILITA NO BOOT ##
systemctl enable --now httpd