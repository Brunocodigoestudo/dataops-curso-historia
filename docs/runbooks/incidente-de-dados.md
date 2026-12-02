# Runbook · incidente de dados

O passo a passo para quem estiver de plantão quando um número chegar errado no relatório ou o pipeline ficar vermelho. Foi escrito a partir da investigação do faturamento de outubro.

## 1. Se um número chegou errado no relatório

Siga a ordem da investigação: o número, os arquivos, o banco, a regra e os testes.

1. **Reproduza o número.**

```bash
python -m src.ingestao
dbt build
python scripts/faturamento.py
```

2. **Olhe os arquivos.** Abra os CSVs em `data/` e procure o que mudou: um status novo, um valor estranho, uma linha repetida.
3. **Olhe o banco.** Confira o valor de cada status:

```bash
python scripts/consultar.py "select status, count(*) as pedidos, round(sum(quantidade * preco_unitario), 2) as valor from main.stg_pedidos group by status order by valor desc"
```

4. **Olhe a regra.** Leia o modelo que gera o número, `models/marts/fct_pedidos.sql`, e a decisão registrada em `docs/adr/0002-regra-do-faturamento.md`.
5. **Olhe os testes.** Se nenhum teste falhou, falta um teste. Crie o teste que pega o problema antes de corrigir.

## 2. Se o pipeline ficou vermelho

Abra a aba **Actions**, entre na execução vermelha e veja qual passo falhou:

| Passo que falhou | O que costuma ser | O que fazer |
| --- | --- | --- |
| Conferir o padrão do código | Código fora do padrão | Rode `pre-commit run --all-files` e faça o commit do que ele arrumar |
| Testar a regra em Python | Uma mudança quebrou a regra | Rode `pytest` e leia o teste que falhou |
| Montar as tabelas e rodar os testes do dbt | Um teste do dado ou da regra falhou | Siga o passo 1, a partir dos arquivos |
| staging ou producao | O mesmo, no banco do ambiente | Siga o passo 1, a partir dos arquivos |

Teste de dado falha quando **o dado mudou**, mesmo sem ninguém mexer no código.

## 3. Depois de resolver

Escreva o postmortem em `docs/postmortems/`, sem culpados. Toda causa raiz vira pelo menos um teste novo.
