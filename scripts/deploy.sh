#!/usr/bin/env bash
# deploy.sh: a receita do deploy. Faz, em ordem, o que antes era feito à mão
# para publicar o faturamento: carregar os dados, montar as tabelas, conferir o número.
# Uso: bash scripts/deploy.sh staging   ou   bash scripts/deploy.sh production

# Para o script no primeiro erro: se um passo falhar, nada depois dele roda
set -euo pipefail

# $1 é a palavra escrita depois do nome do script: staging ou production
AMBIENTE="$1"
# Usa o profiles.yml da raiz do projeto
export DBT_PROFILES_DIR=.
# Um banco para cada ambiente: staging.duckdb ou production.duckdb
export DUCKDB_PATH="${AMBIENTE}.duckdb"

# 1. Carrega os CSVs no banco do ambiente
python -m src.ingestao
# 2. Monta as tabelas e roda os testes do dbt, no banco do ambiente
dbt build --target "$AMBIENTE"
# 3. Mostra o faturamento que foi publicado
python scripts/faturamento.py
echo "Deploy em $AMBIENTE concluído."
