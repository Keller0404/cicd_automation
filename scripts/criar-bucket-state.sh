#!/usr/bin/env bash
## ============================================================
## CRIAR-BUCKET-STATE.SH
## Cria e configura o bucket S3 do remote state do Terraform.
## Fica fora do Terraform porque a SCP do AWS Academy bloqueia
## leituras que o recurso aws_s3_bucket faz após a criação.
## Pode ser executado mais de uma vez (idempotente).
## ============================================================

set -euo pipefail

## PARÂMETROS ##
PREFIXO="terraform-state-keller-clc16"
REGIAO="us-east-1"

## MONTA O NOME NO FORMATO DO NAMESPACE REGIONAL (prefixo-conta-regiao-an) ##
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="${PREFIXO}-${ACCOUNT_ID}-${REGIAO}-an"
echo "Bucket: ${BUCKET}"

## CRIA O BUCKET (só se ainda não existir) ##
if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Bucket já existe, pulando criação."
else
  aws s3api create-bucket \
    --bucket "$BUCKET" \
    --bucket-namespace account-regional \
    --region "$REGIAO"
  echo "Bucket criado."
fi

## ATIVA O VERSIONAMENTO ##
aws s3api put-bucket-versioning \
  --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled
echo "Versionamento ativado."

## BLOQUEIA TODO ACESSO PÚBLICO ##
aws s3api put-public-access-block \
  --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
echo "Acesso público bloqueado."

## CONFERE O VERSIONAMENTO ##
aws s3api get-bucket-versioning --bucket "$BUCKET"