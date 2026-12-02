# dataops-curso-historia

Projeto prático do curso **Engenharia de Dados: DataOps, CI/CD e Liderança Técnica** (Alura), com Bruno Corrêa.

Ao longo das aulas, um pipeline de dados de uma loja (pedidos, clientes e produtos) sai do nível 1 de maturidade, com scripts que funcionam mas sem testes nem automação, e chega a um projeto com testes, CI/CD, padrões de código e métricas.

## O caso

Na reunião de resultados, o relatório mostrou um faturamento de outubro diferente do que o financeiro fechou, e ninguém soube explicar de onde veio o número. Você é o engenheiro de dados da loja: ao longo das aulas, vai investigar o erro, corrigir e garantir que ele não volte.

## Comandos da Aula 4 · Padrões técnicos e code review

Roteiro da aula: copie um bloco de cada vez (botão de copiar no canto do bloco), cole no terminal do Codespace e confira o resultado. A branch `aula-04-padroes` começa com o projeto do fim da Aula 3: o `pipeline.yml` (testes → staging → produção) e o `deploy.sh` prontos. São três vídeos: 4.1 só de slides e duas práticas, 4.2 (a máquina arruma o padrão antes do commit) e 4.3 (o pipeline confere o padrão).

O pipeline já garante que a regra e o dado estão certos. Mas cada pessoa do time escreve o código de um jeito: espaço, vírgula, maiúscula, quebra de linha. Na revisão, o time perde tempo discutindo formato, e não a regra. Nesta aula, a máquina cuida do padrão do código, e quem revisa olha só o que importa.

### Antes de começar · entrar na branch da aula

```bash
# git reset --hard: descarta as mudanças feitas nos arquivos
# e volta tudo para o último commit salvo no Git
git reset --hard
# git clean: apaga os arquivos que o Git ainda não conhece (os criados na aula).
# O -f confirma que é para apagar e o -d inclui as pastas
git clean -fd
# git switch: troca para outra branch. Aqui, a branch da Aula 4
git switch aula-04-padroes
# Roda a ingestão: lê os CSVs da pasta data/ e grava no banco DuckDB
python -m src.ingestao
```

Resultado esperado: `Switched to a new branch 'aula-04-padroes'` (ou `Switched to branch`) e `1000`, `1000` e `3000` linhas carregadas.

### 4.1 · Padrões e code review

O vídeo 4.1 é só de slides, sem comandos.

### 4.2 · A máquina arruma o padrão · prática 1 de 2

O caminho deste vídeo: **criar a configuração do pre-commit → rodar em todos os arquivos → ver o que ele arrumou sozinho → salvar com um commit, que agora passa pela conferência.**

**1. Criar uma branch de trabalho.**

```bash
# git switch -c: cria uma branch nova e já entra nela.
# padroes/pre-commit: o nome da branch de trabalho
git switch -c padroes/pre-commit
```

**2. Criar a configuração do pre-commit.** O pre-commit confere o código antes de cada commit. O arquivo diz quais conferências rodar. O comando abre um arquivo novo no editor: cole o código abaixo, já comentado, e salve com **Ctrl+S**.

```bash
# code: como o arquivo ainda não existe, cria e abre ele no editor.
# .pre-commit-config.yaml: a lista de conferências do pre-commit
code .pre-commit-config.yaml
```

Conteúdo do `.pre-commit-config.yaml`:

```yaml
# pre-commit: confere e arruma o padrão do código antes de cada commit.
# Cada repo é uma ferramenta; cada hook é uma verificação.
repos:
  # Higiene: conferências básicas que valem para qualquer arquivo do projeto
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v6.0.0
    hooks:
      # Apaga os espaços sobrando no fim das linhas (invisíveis, mas sujam o histórico)
      - id: trailing-whitespace
      # Garante que todo arquivo termina com uma linha em branco, como pede o padrão
      - id: end-of-file-fixer
      # Confere se os arquivos .yml estão bem escritos (um recuo errado quebra o pipeline)
      - id: check-yaml
      # Barra arquivos grandes demais, como um CSV pesado commitado sem querer
      - id: check-added-large-files
      # Barra chave privada (senha de acesso) esquecida no código
      - id: detect-private-key

  # ruff: o padrão do Python. O ruff-check procura erros e arruma o que der (--fix);
  # o ruff-format deixa espaços, aspas e quebras de linha no mesmo estilo
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.17.3
    hooks:
      - id: ruff-check
        args: [--fix]
      - id: ruff-format

  # sqlfluff: o padrão do SQL, como as palavras-chave sempre do mesmo jeito
  - repo: https://github.com/sqlfluff/sqlfluff
    rev: 4.5.0
    hooks:
      - id: sqlfluff-lint
        additional_dependencies: [dbt-duckdb, sqlfluff-templater-dbt]
```

**3. Criar a configuração do SQL.** O `.sqlfluff` diz ao conferente de SQL que o projeto usa DuckDB e dbt. Cole o código abaixo e salve com **Ctrl+S**.

```bash
# code: cria e abre o arquivo no editor.
# .sqlfluff: a configuração do sqlfluff, o conferente do SQL
code .sqlfluff
```

Conteúdo do `.sqlfluff`:

```ini
# .sqlfluff: a configuração do sqlfluff, o conferente do SQL
[sqlfluff]
# O SQL do projeto é o do DuckDB
dialect = duckdb
# Entende o {{ ref(...) }} do dbt antes de conferir
templater = dbt

[sqlfluff:templater:dbt]
# Onde ficam o dbt_project.yml e o profiles.yml: na raiz do projeto
project_dir = .
profiles_dir = .
```

**4. Ligar o pre-commit e rodar em todos os arquivos.**

```bash
# pre-commit install: liga o pre-commit, que passa a rodar em todo commit
pre-commit install
# pre-commit run --all-files: roda as conferências agora, em todos os arquivos
pre-commit run --all-files
```

Resultado esperado: na primeira vez ele instala as ferramentas (leva alguns minutos). Depois, cada conferência aparece com `Passed` ou `Failed`. O `ruff format` mostra `Failed` e `3 files reformatted`: ele não só reclamou, ele arrumou.

**5. Ver o que ele arrumou.**

```bash
# git diff: mostra o que mudou nos arquivos desde o último commit.
# Linhas com - saíram, linhas com + entraram. Para sair, aperte q
git diff
```

Resultado esperado: espaços, linhas em branco e quebras de linha arrumados em `src/ingestao.py`, `src/pipeline.py` e `tests/test_integracao.py`. A lógica não mudou: só o formato.

**6. Salvar com um commit.** Agora, todo commit passa pela conferência antes de ser salvo.

```bash
# git add -A: marca todos os arquivos novos e alterados para o commit
git add -A
# git commit: salva as mudanças. Repare que as conferências rodam sozinhas antes
git commit -m "style: padrao do codigo com pre-commit"
```

Resultado esperado: a lista de conferências aparece com `Passed` e o commit é salvo.

### 4.3 · O pipeline confere o padrão · prática 2 de 2

O caminho deste vídeo: **acrescentar a conferência do padrão ao pipeline → enviar → verde → um colega pula o pre-commit e envia SQL fora do padrão → o pipeline fica vermelho e nada é publicado → desfazer → verde.**

**1. Acrescentar a conferência ao pipeline.** O pre-commit só roda no computador de quem instalou. O pipeline roda para todo mundo. Abra o `pipeline.yml`, apague tudo (**Ctrl+A** e **Delete**), cole a versão abaixo e salve com **Ctrl+S**. A novidade é o passo **Conferir o padrão do código**, no job `testes`.

```bash
# code: abre o arquivo do pipeline no editor
code .github/workflows/pipeline.yml
```

Conteúdo completo do `.github/workflows/pipeline.yml`:

```yaml
# Pipeline do faturamento: a cada envio de código, confere o padrão, testa,
# publica no staging e publica na produção. Uma ação só dispara tudo,
# e nada é publicado sem passar na conferência e nos testes.
name: Pipeline do faturamento

# on: o gatilho, o evento que faz o pipeline começar.
# push: toda vez que alguém envia commits para o GitHub
on:
  push:

# jobs: os conjuntos de tarefas. Três, um depois do outro:
# testes → staging → producao
jobs:
  testes:
    runs-on: ubuntu-latest           # a máquina: um Linux novo e vazio a cada execução
    env:
      DBT_PROFILES_DIR: .            # usa o profiles.yml da raiz do projeto
      DUCKDB_PATH: ci.duckdb         # um banco só dos testes, criado do zero
    # steps: os passos, na ordem em que acontecem.
    steps:
      - name: Baixar o código do repositório
        uses: actions/checkout@v7
      - name: Instalar o Python
        uses: actions/setup-python@v7
        with:
          python-version: "3.12"
          cache: pip                 # guarda os pacotes para a próxima vez ser mais rápida
      - name: Instalar as dependências (dbt, pytest...)
        run: pip install -r requirements.txt
      # Novo na Aula 4: confere o padrão do código, o mesmo do pre-commit.
      # Código fora do padrão = vermelho, e nada é publicado
      - name: Conferir o padrão do código (pre-commit)
        run: pre-commit run --all-files
      - name: Testar a regra em Python (pytest)
        run: pytest -v
      - name: Carregar os dados (a máquina começa vazia)
        run: python -m src.ingestao
      - name: Montar as tabelas e rodar os testes do dbt
        run: dbt build --target ci

  # Job 2: publica no staging, o ensaio da produção.
  # needs: só começa se o job testes passou. Teste vermelho = staging nem começa.
  staging:
    needs: testes
    runs-on: ubuntu-latest           # outra máquina nova e vazia: por isso prepara tudo de novo
    steps:
      - name: Baixar o código do repositório
        uses: actions/checkout@v7
      - name: Instalar o Python
        uses: actions/setup-python@v7
        with:
          python-version: "3.12"
          cache: pip
      - name: Instalar as dependências
        run: pip install -r requirements.txt
      - name: Publicar no staging
        run: bash scripts/deploy.sh staging

  # Job 3: publica na produção, o que a diretoria usa.
  # needs: só começa se o staging passou. Não dá para pular o teste.
  producao:
    needs: staging
    runs-on: ubuntu-latest
    steps:
      - name: Baixar o código do repositório
        uses: actions/checkout@v7
      - name: Instalar o Python
        uses: actions/setup-python@v7
        with:
          python-version: "3.12"
          cache: pip
      - name: Instalar as dependências
        run: pip install -r requirements.txt
      - name: Publicar na produção
        run: bash scripts/deploy.sh production
```

**2. Enviar e ver o verde.**

```bash
# git commit: salva a mudança. O -a inclui os arquivos alterados
git commit -am "ci: pipeline confere o padrao do codigo"
# git push: envia a branch para o GitHub e dispara o pipeline.
# O -u liga a branch daqui à do GitHub, para os próximos push
git push -u origin padroes/pre-commit
```

Resultado esperado: na aba **Actions**, o job **testes** mostra o passo novo, **Conferir o padrão do código (pre-commit)**, verde. Depois, **staging** e **producao** ficam verdes, em cerca de 2 minutos.

**3. Um colega envia SQL fora do padrão.** Abra o `fct_pedidos.sql` e troque o `select` (a primeira linha depois dos comentários) por `SELECT`, em maiúsculas, e salve com **Ctrl+S**. O resto do arquivo continua em minúsculas: o padrão ficou misturado.

```bash
# code: abre o modelo do faturamento no editor
code models/marts/fct_pedidos.sql
```

Agora salve sem passar pelo pre-commit, como faria alguém com pressa ou sem o pre-commit instalado:

```bash
# --no-verify: pula as conferências do pre-commit neste commit
git commit -am "feat: ajuste rapido no faturamento" --no-verify
# git push: envia para o GitHub e dispara o pipeline
git push
```

Resultado esperado: o job **testes** fica **vermelho** no passo **Conferir o padrão do código**. No log, o `sqlfluff-lint` mostra `Keywords must be consistently upper case`. O **staging** e a **producao** nem começam (*skipped*): código fora do padrão não chega na produção.

**4. Desfazer.**

```bash
# git revert: cria um commit novo que desfaz o último commit (HEAD).
# O --no-edit usa a mensagem padrão, sem abrir o editor
git revert HEAD --no-edit
# git push: envia a correção, e o pipeline roda de novo
git push
```

Resultado esperado: o pipeline fica verde de novo, até a produção.

**5. Limpar.** Volta para a branch da aula e apaga a branch de trabalho, aqui e no GitHub.

```bash
# git switch: troca para a branch da Aula 4
git switch aula-04-padroes
# git branch -D: apaga a branch de trabalho aqui no Codespace
git branch -D padroes/pre-commit
# git push origin --delete: apaga a mesma branch no GitHub
git push origin --delete padroes/pre-commit
```

### Depois de testar · deixar tudo pronto para gravar de novo

- **No GitHub:** confira em **Branches** que a `padroes/pre-commit` foi apagada e, se quiser a aba **Actions** limpa, apague as execuções do ensaio (**…** → **Delete workflow run**).
- **No Codespace:**

```bash
# Descarta as mudanças e apaga os arquivos criados no ensaio
git reset --hard
git clean -fd
# Volta para a branch da aula
git switch aula-04-padroes
# Apaga a branch de trabalho, se ela ainda existir (se não existir, só avisa)
git branch -D padroes/pre-commit
# Desliga o pre-commit, para a gravação começar como o aluno começa
pre-commit uninstall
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
| `aula-05-lideranca` | Documentação dos modelos e runbook de incidente de dados |
| `aula-06-metricas` | Postmortem do faturamento divergente e métricas DORA |

## Estrutura

```text
dataops-curso-historia/
├── .devcontainer/     ambiente do Codespaces
├── .github/workflows/ o pipeline.yml, criado na Aula 3
├── data/              CSVs de origem
├── src/               ingestão e transformações em Python
├── models/            modelos dbt (staging e marts)
├── scripts/           faturamento, consultas e o deploy.sh
├── docs/adr/          decisões do time registradas (ADRs)
├── dbt_project.yml
├── profiles.yml
└── requirements.txt
```
