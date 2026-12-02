# dataops-curso-historia

Projeto prático do curso **Engenharia de Dados: DataOps, CI/CD e Liderança Técnica** (Alura), com Bruno Corrêa.

Ao longo das aulas, um pipeline de dados de uma loja (pedidos, clientes e produtos) sai do nível 1 de maturidade, com scripts que funcionam mas sem testes nem automação, e chega a um projeto com testes, CI/CD, padrões de código e métricas.

## O caso

Na reunião de resultados, o relatório mostrou um faturamento de outubro diferente do que o financeiro fechou, e ninguém soube explicar de onde veio o número. Você é o engenheiro de dados da loja: ao longo das aulas, vai investigar o erro, corrigir e garantir que ele não volte.

## Comandos da Aula 6 · Medindo a transformação DataOps

Roteiro da aula: copie um bloco de cada vez (botão de copiar no canto do bloco), cole no terminal do Codespace e confira o resultado. A branch `aula-06-metricas` começa com o projeto do fim da Aula 5: o pipeline, a documentação dos modelos e o runbook. São três vídeos: 6.1 só de slides e duas práticas, 6.2 (o postmortem da reunião) e 6.3 (medindo o time).

O erro da reunião foi resolvido, e o time mudou o jeito de trabalhar. Nesta aula, a história é registrada sem culpados, e a mudança vira número: quantas vezes o time publica, quanto tempo uma mudança leva para chegar à produção e quanto tempo o time leva para se recuperar de um erro.

### Antes de começar · entrar na branch da aula

```bash
# git reset --hard: descarta as mudanças feitas nos arquivos
# e volta tudo para o último commit salvo no Git
git reset --hard
# git clean: apaga os arquivos que o Git ainda não conhece (os criados na aula).
# O -f confirma que é para apagar e o -d inclui as pastas
git clean -fd
# git switch: troca para outra branch. Aqui, a branch da Aula 6
git switch aula-06-metricas
# pre-commit install: liga o pre-commit, criado na Aula 4
pre-commit install
# Roda a ingestão: lê os CSVs da pasta data/ e grava no banco DuckDB
python -m src.ingestao
```

Resultado esperado: `1000`, `1000` e `3000` linhas carregadas.

### 6.1 · Incidentes e métricas

O vídeo 6.1 é só de slides, sem comandos.

### 6.2 · O postmortem da reunião · prática 1 de 2

O caminho deste vídeo: **escrever o postmortem do faturamento, sem culpados → conferir que cada causa virou um teste → enviar.**

**1. Criar uma branch de trabalho.**

```bash
# git switch -c: cria uma branch nova e já entra nela
git switch -c metricas/postmortem
```

**2. Escrever o postmortem.** O postmortem conta o que aconteceu, a causa raiz e as ações, sem apontar culpados. O comando cria a pasta e abre um arquivo novo: cole o texto abaixo e salve com **Ctrl+S**.

```bash
# mkdir -p: cria a pasta docs/postmortems
mkdir -p docs/postmortems
# code: cria e abre o arquivo do postmortem no editor
code docs/postmortems/2026-11-faturamento-divergente.md
```

Conteúdo do `docs/postmortems/2026-11-faturamento-divergente.md`:

````markdown
# Postmortem · faturamento de outubro divergente na reunião

Formato sem culpados: o foco é o sistema que permitiu o erro, e não a pessoa.

## O que aconteceu

Na reunião de resultados, o relatório mostrou R$ 333.739,80 de faturamento em outubro. O financeiro tinha fechado R$ 315.488,80. O pipeline rodou sem erro, e ninguém soube explicar a diferença na hora.

## Linha do tempo

- Na reunião: a diferença de R$ 18.251,00 apareceu no relatório da diretoria.
- Investigação: os arquivos e o banco estavam inteiros. 135 pedidos com o status "estornado", que começou a chegar em 20/10, estavam somados no faturamento.
- Negócio: confirmou que estorno é válido e não entra no faturamento.
- Correção: a regra passou a tirar os estornados, com testes, e o número voltou a bater com o financeiro.

## Causa raiz

A origem passou a enviar pedidos com um status novo, "estornado". A regra do faturamento só tirava os cancelados, e não havia nenhum teste para avisar. A regra existia só no código, na cabeça de uma pessoa.

## O que funcionou

A investigação seguiu uma ordem (o número, os arquivos, o banco, a regra e os testes) e achou a causa sem mexer em nada antes de entender o erro.

## Ações

- [x] Tirar "estornado" do faturamento, no dbt e no Python (Aula 2)
- [x] Teste no dbt `valor_total_ignora_estornados` e no pytest `test_remove_pedidos_estornados` (Aula 2)
- [x] `accepted_values` no staging barra qualquer status desconhecido (Aula 2)
- [x] Pipeline testa a cada push e só publica se passar (Aula 3)
- [x] Padrão do código conferido pela máquina (Aula 4)
- [x] Regra do faturamento documentada e runbook do incidente (Aula 5)
- [ ] Combinar com o time da origem um aviso antes de qualquer status novo
````

**3. Conferir que a causa virou teste.** Toda causa raiz vira pelo menos um teste. O teste do estorno, criado na Aula 2, continua no projeto.

```bash
# dbt build: monta as tabelas e roda todos os testes, inclusive o do estorno
dbt build
```

Resultado esperado: `valor_total_ignora_estornados` com `PASS` e, no fim, `PASS=12`. A causa raiz da reunião está coberta por teste.

**4. Enviar.**

```bash
# git add: marca o arquivo novo para o commit
git add docs/postmortems/2026-11-faturamento-divergente.md
# git commit: salva. O pre-commit confere o texto antes de salvar
git commit -m "docs: postmortem do faturamento divergente"
# git push: envia a branch para o GitHub e dispara o pipeline.
# O -u liga a branch daqui à do GitHub, para os próximos push
git push -u origin metricas/postmortem
```

Resultado esperado: o pipeline verde até a produção.

### 6.3 · Medindo o time · prática 2 de 2

O caminho deste vídeo: **criar o script das métricas → simular um incidente (vermelho) e a recuperação (verde) → medir: deploys por semana, lead time e tempo de recuperação.**

**1. Criar o script das métricas.** O script lê as execuções do pipeline no GitHub e calcula as métricas. Cole o código abaixo e salve com **Ctrl+S**.

```bash
# code: cria e abre o script no editor
code scripts/metricas_dora.py
```

Conteúdo do `scripts/metricas_dora.py`:

```python
"""Métricas DORA do projeto, calculadas a partir das execuções do pipeline no GitHub.

Deployment frequency: quantas vezes o pipeline publicou na produção, por semana.
Lead time: quanto tempo leva do commit até a mudança estar na produção.
MTTR: quanto tempo o time leva para sair de um pipeline vermelho e voltar ao verde.
"""

import os
import re
import subprocess
from collections import Counter
from datetime import date, datetime
from statistics import median

import requests


def descobrir_repositorio() -> str:
    """Descobre o repositório sozinho: usuario/repositorio, igual ao endereço no GitHub."""
    # No Codespace, o GitHub já preenche esta variável
    if os.getenv("GITHUB_REPOSITORY"):
        return os.environ["GITHUB_REPOSITORY"]
    # Fora dele, lê o endereço do origin no Git
    origem = subprocess.run(
        ["git", "config", "--get", "remote.origin.url"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()
    return re.search(r"github\.com[:/](.+?)(\.git)?$", origem).group(1)


REPO = descobrir_repositorio()
# O arquivo do pipeline criado na Aula 3
WORKFLOW = "pipeline.yml"


def buscar_execucoes() -> list[dict]:
    """Busca na API do GitHub as últimas 100 execuções do pipeline já terminadas."""
    url = f"https://api.github.com/repos/{REPO}/actions/workflows/{WORKFLOW}/runs"
    resposta = requests.get(
        url,
        headers={"Accept": "application/vnd.github+json"},
        params={"per_page": 100},
        timeout=30,
    )
    resposta.raise_for_status()
    execucoes = [
        e for e in resposta.json()["workflow_runs"] if e["status"] == "completed"
    ]
    # Da mais antiga para a mais nova, como uma linha do tempo
    return sorted(execucoes, key=lambda e: e["created_at"])


def minutos_entre(inicio: str, fim: str) -> float:
    """Diferença em minutos entre duas datas no formato da API (2026-12-02T17:19:51Z)."""
    i = datetime.fromisoformat(inicio)
    f = datetime.fromisoformat(fim)
    return (f - i).total_seconds() / 60


def deploys_por_semana(execucoes: list[dict]) -> dict[str, int]:
    """Deployment frequency: execuções verdes (que chegaram à produção), por semana."""
    por_semana = Counter()
    for e in execucoes:
        if e["conclusion"] == "success":
            ano, semana, _ = date.fromisoformat(e["created_at"][:10]).isocalendar()
            por_semana[f"{ano}, semana {semana:02d}"] += 1
    return dict(sorted(por_semana.items()))


def lead_time_minutos(execucoes: list[dict]) -> float | None:
    """Lead time: mediana do tempo entre o commit e o fim do pipeline verde."""
    tempos = [
        minutos_entre(e["head_commit"]["timestamp"], e["updated_at"])
        for e in execucoes
        if e["conclusion"] == "success"
    ]
    return median(tempos) if tempos else None


def recuperacao_minutos(execucoes: list[dict]) -> tuple[float | None, int]:
    """MTTR: mediana do tempo entre o primeiro vermelho e o próximo verde."""
    tempos = []
    vermelho_desde = None
    for e in execucoes:
        if e["conclusion"] == "failure" and vermelho_desde is None:
            vermelho_desde = e["updated_at"]  # o momento em que o time ficou sabendo
        elif e["conclusion"] == "success" and vermelho_desde is not None:
            tempos.append(minutos_entre(vermelho_desde, e["updated_at"]))
            vermelho_desde = None
    return (median(tempos) if tempos else None), len(tempos)


def formatar(minutos: float | None) -> str:
    """Mostra os minutos de um jeito fácil de ler."""
    if minutos is None:
        return "sem dados ainda"
    if minutos < 60:
        return f"{minutos:.0f} min"
    return f"{minutos / 60:.1f} h"


def main() -> None:
    execucoes = buscar_execucoes()
    verdes = sum(e["conclusion"] == "success" for e in execucoes)
    vermelhas = sum(e["conclusion"] == "failure" for e in execucoes)
    mttr, incidentes = recuperacao_minutos(execucoes)

    print(f"Repositório: {REPO}")
    print(
        f"Execuções do pipeline: {len(execucoes)} ({verdes} verdes, {vermelhas} vermelhas)"
    )
    print()
    print("Deployment frequency (deploys na produção por semana):")
    for semana, total in deploys_por_semana(execucoes).items():
        print(f"  {semana}: {total}")
    print(
        f"Lead time (mediana, do commit à produção): {formatar(lead_time_minutos(execucoes))}"
    )
    print(
        f"MTTR (mediana, do vermelho ao verde): {formatar(mttr)} em {incidentes} incidente(s)"
    )


if __name__ == "__main__":
    main()
```

**2. Enviar o script.**

```bash
# git add: marca o arquivo novo para o commit
git add scripts/metricas_dora.py
# git commit: salva. O pre-commit confere o padrão do Python
git commit -m "feat: script das metricas DORA"
# git push: envia para o GitHub e dispara o pipeline
git push
```

Resultado esperado: o pipeline verde.

**3. Simular um incidente.** A regra antiga do faturamento volta, como na Aula 3. O pipeline fica vermelho: o incidente começou.

```bash
# Copia a regra antiga da Aula 1, salva e envia
git checkout origin/aula-01-inicio -- models/marts/fct_pedidos.sql
git commit -am "test: incidente simulado, regra antiga de volta"
git push
```

Resultado esperado: na aba **Actions**, o pipeline **vermelho**. Espere ele terminar antes do próximo passo.

**4. Recuperar.** Desfaz a mudança: o pipeline volta ao verde. O tempo entre o vermelho e o verde é o tempo de recuperação.

```bash
# git revert: cria um commit que desfaz o último. O --no-edit usa a mensagem padrão
git revert HEAD --no-edit
# git push: envia a correção
git push
```

Resultado esperado: o pipeline **verde** de novo, até a produção. Espere ele terminar.

**5. Medir.**

```bash
# Roda o script: busca as execuções do pipeline no GitHub e calcula as métricas
python scripts/metricas_dora.py
```

Resultado esperado: o número de execuções (verdes e vermelhas), os deploys por semana, o lead time (alguns minutos, do commit à produção) e o MTTR, o tempo entre o vermelho e o verde. Os números dependem do que você rodou no seu repositório.

**6. Limpar.** Volta para a branch da aula e apaga a branch de trabalho, aqui e no GitHub.

```bash
# git switch: troca para a branch da Aula 6
git switch aula-06-metricas
# git branch -D: apaga a branch de trabalho aqui no Codespace
git branch -D metricas/postmortem
# git push origin --delete: apaga a mesma branch no GitHub
git push origin --delete metricas/postmortem
```

### Depois de testar · deixar tudo pronto para gravar de novo

- **No GitHub:** confira em **Branches** que a `metricas/postmortem` foi apagada. As execuções da aba **Actions** alimentam as métricas: se quiser números da aula, não apague as execuções gravadas.
- **No Codespace:**

```bash
# Descarta as mudanças e apaga os arquivos criados no ensaio
git reset --hard
git clean -fd
# Volta para a branch da aula
git switch aula-06-metricas
# Apaga a branch de trabalho, se ela ainda existir (se não existir, só avisa)
git branch -D metricas/postmortem
```

## Como abrir o ambiente

**Pelo navegador, sem instalar nada (recomendado):**

1. Escolha a branch da aula no seletor de branches do GitHub.
2. Clique em **Code → Codespaces → Create codespace**.
3. Espere o ambiente ficar pronto. Python 3.12, dbt, DuckDB e as demais ferramentas são instalados sozinhos.
4. Ao terminar de estudar, pare o codespace (menu Codespaces → Stop) para não gastar a sua cota gratuita.

**No seu computador:** instale Python 3.12 e Git, depois rode:

```bash
python -m venv .venv
source .venv/bin/activate          # no Windows: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
export DBT_PROFILES_DIR=.          # no Windows: $env:DBT_PROFILES_DIR = "."
```

## Primeiros comandos

```bash
python -m src.ingestao   # carrega os CSVs da pasta data/ no DuckDB
dbt run                  # constrói os modelos
```

## Uma branch por aula

Cada branch guarda o projeto **como ele está no começo** da aula: o que é criado na aula, você cria junto.

| Branch | Estado do projeto |
| --- | --- |
| `aula-01-inicio` | Scripts funcionando, sem testes e sem CI. O faturamento chega errado na reunião |
| `aula-02-testes` | Começa com o erro e sem testes; na aula você cria os testes (pytest e dbt) e corrige a regra |
| `aula-03-ci-cd` | Testes da Aula 2 prontos; na aula você cria o pipeline (testes a cada push) e o `deploy.sh` (staging e produção) |
| `aula-04-padroes` | Pipeline da Aula 3 pronto; na aula você cria o pre-commit e o pipeline passa a conferir o padrão do código |
| `aula-05-lideranca` | Pipeline da Aula 4 pronto; na aula você documenta os modelos e cria o runbook do incidente |
| `aula-06-metricas` | Projeto do fim da Aula 5; na aula você escreve o postmortem e mede o time (DORA e MTTR) |

## Estrutura

```text
dataops-curso-historia/
├── .devcontainer/     ambiente do Codespaces
├── .github/workflows/ o pipeline.yml, criado na Aula 3
├── data/              CSVs de origem
├── src/               ingestão e transformações em Python
├── models/            modelos dbt (staging e marts)
├── scripts/           faturamento, consultas e o deploy.sh
├── docs/              decisões do time (adr/), runbook (runbooks/) e, na Aula 6, o postmortem (postmortems/)
├── dbt_project.yml
├── profiles.yml
└── requirements.txt
```
