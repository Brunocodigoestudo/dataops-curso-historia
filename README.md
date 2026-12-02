# dataops-curso-historia

Projeto prático do curso **Engenharia de Dados: DataOps, CI/CD e Liderança Técnica** (Alura), com Bruno Corrêa.

Ao longo das aulas, um pipeline de dados de uma loja (pedidos, clientes e produtos) sai do nível 1 de maturidade, com scripts que funcionam mas sem testes nem automação, e chega a um projeto com testes, CI/CD, padrões de código e métricas.

## O caso

Na reunião de resultados, o relatório mostrou um faturamento de outubro diferente do que o financeiro fechou, e ninguém soube explicar de onde veio o número. Você é o engenheiro de dados da loja: ao longo das aulas, vai investigar o erro, corrigir e garantir que ele não volte.

## Comandos da Aula 3 · CI/CD para pipelines de dados

Roteiro da aula: copie um bloco de cada vez (botão de copiar no canto do bloco), cole no terminal do Codespace e confira o resultado. A branch `aula-03-ci-cd` já tem os testes da Aula 2 e a regra corrigida, mas **nenhuma automação**: você cria o pipeline na aula. São três vídeos: 3.1 só de slides e duas práticas, 3.2 (o robô que testa sozinho) e 3.3 (o robô que publica sozinho).

Na Aula 2 você criou os testes, mas publicar com segurança ainda exige fazer tudo à mão e na ordem certa: rodar os testes, carregar os dados, rodar o dbt, publicar no staging e depois na produção. É fácil pular um passo, principalmente o teste. Nesta aula, **uma ação só, o `push`, dispara tudo na ordem**: testa, publica no staging e publica na produção. Você continua decidindo quando publicar, mas não consegue mais pular o teste: se um teste falhar, nada é publicado.

Para o aluno: para o GitHub rodar o pipeline, você precisa de uma cópia do repositório na sua conta. Clique em **Fork**, desmarque **Copy the main branch only** (para vir com todas as branches) e, na aba **Actions** da sua cópia, habilite os workflows.

### Antes de começar · entrar na branch da aula

Na Aula 2 você criou os testes e corrigiu a regra no seu Codespace. A branch da Aula 3 já começa com tudo isso pronto. O `git reset --hard` descarta as correções feitas à mão, e o `git clean -fd` apaga os arquivos de teste criados na aula, para a troca de branch funcionar.

```bash
# git reset --hard: descarta as mudanças feitas nos arquivos
# e volta tudo para o último commit salvo no Git
git reset --hard
# git clean: apaga os arquivos que o Git ainda não conhece (os criados na aula).
# O -f confirma que é para apagar e o -d inclui as pastas
git clean -fd
# git switch: troca para outra branch. Aqui, a branch da Aula 3
git switch aula-03-ci-cd
# Roda a ingestão: lê os CSVs da pasta data/ e grava no banco DuckDB
# na camada raw, que guarda o dado bruto, do jeito que chegou
python -m src.ingestao
```

Resultado esperado: `Switched to a new branch 'aula-03-ci-cd'` (ou `Switched to branch`) e `1000`, `1000` e `3000` linhas carregadas.

### 3.1 · Integração e entrega contínuas

O vídeo 3.1 é só de slides, sem comandos.

### 3.2 · O robô que testa sozinho · prática 1 de 2

O caminho deste vídeo: **criar o pipeline → enviar o código → os testes rodam sozinhos (verde) → trazer o erro da reunião de volta → vermelho, sozinho → desfazer → verde de novo.**

**1. Criar uma branch de trabalho.** Você trabalha numa branch só sua, para não mexer na branch da aula.

```bash
# git switch -c: cria uma branch nova e já entra nela.
# automacao/pipeline: o nome da branch de trabalho
git switch -c automacao/pipeline
```

**2. Criar o arquivo do pipeline.** O GitHub procura as automações na pasta `.github/workflows`. O comando `code` abre um arquivo novo no editor: cole o código abaixo, já comentado, e salve com **Ctrl+S**.

```bash
# mkdir: cria uma pasta. O -p cria também a pasta .github, que ainda não existe.
# .github/workflows: a pasta onde o GitHub procura as automações
mkdir -p .github/workflows
# code: como o arquivo ainda não existe, cria e abre ele no editor.
# pipeline.yml: o arquivo com as instruções que o GitHub vai seguir sozinho
code .github/workflows/pipeline.yml
```

Conteúdo do `.github/workflows/pipeline.yml`:

```yaml
# Pipeline do faturamento: roda os testes sozinho, toda vez que alguém envia código.
name: Pipeline do faturamento

# on: o gatilho, o evento que faz o pipeline começar.
# push: toda vez que alguém envia commits para o GitHub
on:
  push:

# jobs: os conjuntos de tarefas. Por enquanto, um só: os testes.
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
      - name: Testar a regra em Python (pytest)
        run: pytest -v
      - name: Carregar os dados (a máquina começa vazia)
        run: python -m src.ingestao
      - name: Montar as tabelas e rodar os testes do dbt
        run: dbt build --target ci
```

**3. Enviar o código e ver os testes rodarem sozinhos.** Uma ação só: o `push` é o gatilho, e o resto acontece na ordem.

```bash
# git add: marca a pasta nova para entrar no próximo commit
git add .github
# git commit: salva as mudanças no Git. O -m traz a mensagem do commit
git commit -m "ci: testes rodando sozinhos a cada push"
# git push: envia a branch para o GitHub (origin).
# O -u liga a branch daqui à do GitHub, para os próximos push
git push -u origin automacao/pipeline
```

No GitHub, abra a aba **Actions**. Resultado esperado: o **Pipeline do faturamento** aparece rodando sozinho. Clique nele e no job **testes** para ver cada passo. Em cerca de 1 minuto, fica **verde**.

> **Se o `git push` for recusado com uma mensagem sobre `workflow`:** a sua credencial não tem permissão para enviar arquivos de automação. Crie o arquivo direto no GitHub: na sua branch `automacao/pipeline`, clique em **Add file → Create new file**, digite o nome `.github/workflows/pipeline.yml`, cole o código e clique em **Commit changes**. Depois rode `git pull` no Codespace.
>
> **Se nada aparecer na aba Actions:** no fork, as automações começam desligadas. Na aba **Actions**, clique para habilitar os workflows e envie de novo.

**4. Trazer o erro da reunião de volta, de propósito.** O `git checkout` copia a regra antiga do faturamento, da Aula 1, que soma os estornos.

```bash
# git checkout origem -- arquivo: copia um arquivo de outra branch para cá.
# Aqui, o fct_pedidos.sql da Aula 1, com a regra antiga do dia da reunião
git checkout origin/aula-01-inicio -- models/marts/fct_pedidos.sql
# git commit: salva a mudança. O -a inclui os arquivos alterados
git commit -am "test: regra antiga do faturamento de volta"
# git push: envia para o GitHub, e o pipeline roda sozinho de novo
git push
```

Resultado esperado: na aba **Actions**, o pipeline fica **vermelho**, sozinho. O passo **Montar as tabelas e rodar os testes do dbt** falhou. No log aparece o `FAIL` do unit test `valor_total_ignora_estornados`: o erro da reunião foi pego antes de chegar em qualquer lugar.

**5. Desfazer o erro.** O `git revert` cria um commit que desfaz o anterior.

```bash
# git revert: cria um commit novo que desfaz o último commit (HEAD).
# O --no-edit usa a mensagem padrão, sem abrir o editor
git revert HEAD --no-edit
# git push: envia a correção, e o pipeline roda sozinho de novo
git push
```

Resultado esperado: o pipeline fica **verde** de novo.

### 3.3 · O robô que publica sozinho · prática 2 de 2

O caminho deste vídeo: **ver um banco para cada ambiente → transformar o deploy manual num script, o `deploy.sh` → testar no Codespace → acrescentar o staging e a produção ao pipeline → enviar → testes, staging e produção rodam sozinhos, um depois do outro → trazer o erro de volta → os testes param a esteira e nada é publicado.**

**1. Ver um banco para cada ambiente.** O `profiles.yml` já tem um banco separado para cada ambiente: o seu Codespace, os testes, o staging e a produção.

```bash
# profiles.yml: diz ao dbt qual banco usar em cada ambiente
# (dev, ci, staging e production): um banco separado para cada um
code profiles.yml
```

**2. Criar o `deploy.sh`.** Até hoje, publicar era feito à mão, comando por comando. O `deploy.sh` vira a receita desse passo a passo, e é ela que o robô vai seguir. O comando abre um arquivo novo no editor: cole o código abaixo, já comentado, e salve com **Ctrl+S**.

```bash
# code: como o arquivo ainda não existe, cria e abre ele no editor.
# deploy.sh: o script de deploy, a receita para publicar o faturamento
code scripts/deploy.sh
```

Conteúdo do `scripts/deploy.sh`:

```bash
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
```

**3. Testar o deploy no Codespace.** Antes de entregar a receita para o robô, confira que ela funciona.

```bash
# bash: roda o script. staging é o ambiente escolhido (banco staging.duckdb)
bash scripts/deploy.sh staging
```

Resultado esperado: `PASS=12`, `Faturamento de outubro: R$ 315.488,80 em 2411 pedidos` e `Deploy em staging concluído.`

**4. Acrescentar o staging e a produção ao pipeline.** Abra o `pipeline.yml`, apague tudo (**Ctrl+A** e **Delete**), cole a versão completa abaixo e salve com **Ctrl+S**. Os dois jobs novos ficam no fim do arquivo. O `needs` faz cada um esperar o anterior passar.

```bash
# code: abre o arquivo do pipeline no editor
code .github/workflows/pipeline.yml
```

Conteúdo completo do `.github/workflows/pipeline.yml`:

```yaml
# Pipeline do faturamento: a cada envio de código, testa, publica no staging
# e publica na produção. Uma ação só dispara tudo, e nada é publicado sem passar nos testes.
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

**5. Enviar e ver a esteira rodar sozinha.** O `deploy.sh` é um arquivo novo, então ele precisa do `git add`: o `-a` do commit só pega arquivos que o Git já conhece.

```bash
# git add: marca o arquivo novo, o deploy.sh, para entrar no commit
git add scripts/deploy.sh
# git commit: salva as mudanças. O -a inclui o pipeline.yml alterado
# e o -m traz a mensagem do commit
git commit -am "cd: publica no staging e na producao sozinho"
# git push: envia para o GitHub e dispara o pipeline
git push
```

Resultado esperado: na aba **Actions**, os três jobs aparecem em linha, **testes → staging → producao**, e ficam verdes um depois do outro, em cerca de 2 minutos. No log do job **producao**, aparecem `Faturamento de outubro: R$ 315.488,80 em 2411 pedidos` e `Deploy em production concluído.`: com um push só, o número certo chegou na produção, e só depois de passar nos testes.

**6. Trazer o erro da reunião de volta.**

```bash
# Copia de novo a regra antiga da Aula 1, salva e envia
git checkout origin/aula-01-inicio -- models/marts/fct_pedidos.sql
git commit -am "test: regra antiga de volta, agora com deploy"
git push
```

Resultado esperado: o job **testes** fica **vermelho**, e o **staging** e a **producao** nem começam (aparecem como pulados, *skipped*). O número errado não chega na produção.

**7. Limpar.** Volta para a branch da aula e apaga a branch de trabalho, aqui e no GitHub.

```bash
# git switch: troca para outra branch. Aqui, a branch da Aula 3
git switch aula-03-ci-cd
# git branch -D: apaga a branch de trabalho aqui no Codespace.
# O -D apaga mesmo sem ela ter entrado na branch principal
git branch -D automacao/pipeline
# git push origin --delete: apaga a mesma branch no GitHub
git push origin --delete automacao/pipeline
```

### Depois de testar · deixar tudo pronto para gravar de novo

Se você ensaiou a aula, desfaça tudo para a gravação começar do zero.

- **No GitHub:** confira em **Branches** que a `automacao/pipeline` foi apagada. Na aba **Actions**, as execuções do ensaio ficam no histórico. Se quiser a aba limpa, abra cada execução, clique em **...** e em **Delete workflow run**.
- **No Codespace:**

```bash
# Descarta as mudanças nos arquivos e apaga os arquivos criados no ensaio
git reset --hard
git clean -fd
# Volta para a branch da aula
git switch aula-03-ci-cd
# Apaga a branch de trabalho, se ela ainda existir (se não existir, só avisa)
git branch -D automacao/pipeline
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
├── .github/workflows/ automações do GitHub (você cria o pipeline.yml na Aula 3)
├── data/              CSVs de origem
├── src/               ingestão e transformações em Python
├── models/            modelos dbt (staging e marts)
├── scripts/           faturamento e consultas (o deploy.sh você cria na Aula 3)
├── dbt_project.yml
├── profiles.yml
└── requirements.txt
```
