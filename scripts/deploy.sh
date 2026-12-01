#!/usr/bin/env bash
# Deploy simulado: carrega os dados e monta as tabelas no banco do ambiente.
# Uso: bash scripts/deploy.sh staging   ou   bash scripts/deploy.sh production
set -euo pipefail                         # para o script no primeiro erro

AMBIENTE="$1"                             # staging ou production
export DBT_PROFILES_DIR=.                 # usa o profiles.yml da raiz do projeto
export DUCKDB_PATH="${AMBIENTE}.duckdb"   # um banco para cada ambiente

python -m src.ingestao                    # carrega os CSVs no banco do ambiente
dbt build --target "$AMBIENTE"            # monta as tabelas e roda os testes
python scripts/faturamento.py             # mostra o faturamento publicado
echo "Deploy em $AMBIENTE concluído."
