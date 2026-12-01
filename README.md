# dataops-curso-historia

Projeto prático do curso **Engenharia de Dados: DataOps, CI/CD e Liderança Técnica** (Alura), com Bruno Corrêa.

Ao longo das aulas, um pipeline de dados de uma loja (pedidos, clientes e produtos) sai do nível 1 de maturidade, com scripts que funcionam mas sem testes nem automação, e chega a um projeto com testes, CI/CD, padrões de código e métricas.

## O caso

Na reunião de resultados, o relatório mostrou um faturamento de outubro diferente do que o financeiro fechou, e ninguém soube explicar de onde veio o número. Você é o engenheiro de dados da loja: ao longo das aulas, vai investigar o erro, corrigir e garantir que ele não volte.

## Comandos da Aula 3 · CI/CD para pipelines de dados

Roteiro da aula: copie um bloco de cada vez (botão de copiar no canto do bloco), cole no terminal do Codespace e confira o resultado. Nesta aula você trabalha na própria branch `aula-03-ci-cd`, que já tem o CI e o deploy prontos. São três vídeos: 3.1 só de slides e duas práticas, 3.2 (o CI que barra o erro) e 3.3 (deploy com aprovação).

O faturamento foi corrigido na Aula 2, mas nada impede que alguém traga a regra antiga de volta sem rodar os testes. Nesta aula, o GitHub passa a rodar os testes sozinho e a barrar esse erro antes da produção.

Para o aluno: para rodar o CI e mexer nas configurações, você precisa de uma cópia do repositório na sua conta. Clique em **Fork**, desmarque **Copy the main branch only** (para vir com todas as branches) e, na aba **Actions** da sua cópia, habilite os workflows.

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

Resultado esperado: `Switched to a new branch 'aula-03-ci-cd'` e `1000`, `1000` e `3000` linhas carregadas.

### 3.1 · Integração e entrega contínuas

O vídeo 3.1 é só de slides, sem comandos.

### 3.2 · O CI que barra o erro · prática 1 de 2

O caminho deste vídeo: **trazer o erro da reunião de volta → o CI fica vermelho → o merge ainda está liberado (o problema) → proteger a branch → o merge trava → desfazer o erro → o CI fica verde e o merge libera.**

**1. Ler o workflow.** Leia de cima para baixo: `on` (quando roda), `jobs` e `runs-on` (o que roda e em qual máquina), `steps` (a sequência de passos).

```bash
# code: abre um arquivo no editor.
# ci.yml: o workflow do CI, as instruções que o GitHub segue em todo pull request
code .github/workflows/ci.yml
```

**2. Trazer o erro da reunião de volta, de propósito.** O `git switch -c` cria uma branch de trabalho. O `git checkout` traz a regra antiga do faturamento, da Aula 1, que soma os estornos.

```bash
# git switch -c: cria uma branch nova e já entra nela.
# ci/regra-antiga: o nome da branch de trabalho
git switch -c ci/regra-antiga
# git checkout origem -- arquivo: copia um arquivo de outra branch para cá.
# Aqui, o fct_pedidos.sql da Aula 1, com a regra antiga do dia da reunião
git checkout origin/aula-01-inicio -- models/marts/fct_pedidos.sql
# git commit: salva as mudanças no Git.
# O -a inclui todos os arquivos alterados e o -m traz a mensagem do commit
git commit -am "test: regra antiga do faturamento de volta"
# git push: envia a branch para o GitHub (origin).
# O -u liga a branch daqui à do GitHub, para os próximos push
git push -u origin ci/regra-antiga
```

**3. Abrir o pull request e ver o CI vermelho.** No GitHub, clique em **Compare & pull request**. Em **base**, escolha `aula-03-ci-cd` (no fork, escolha também o seu repositório em **base repository**) e clique em **Create pull request**.

Resultado esperado: o check `qualidade` fica vermelho. No log, o step **Build e testes do dbt** mostra o `FAIL` do unit test `valor_total_ignora_estornados`.

**Repare no problema:** mesmo com o CI vermelho, o botão **Merge pull request** continua liberado. O CI avisa, mas qualquer pessoa ainda consegue juntar o erro na branch principal.

**4. Proteger a branch.** Em **Settings → Branches → Add classic branch protection rule**:

- **Branch name pattern:** `aula-03-ci-cd` (num projeto real, é a `main`).
- Marque **Require a pull request before merging** e **desmarque Require approvals**.
- Marque **Require status checks to pass before merging**, procure e escolha `qualidade`.
- Marque **Do not allow bypassing the above settings**.
- Clique em **Create**.

> **Gravando sozinho:** deixe **Require approvals** desmarcado. O GitHub não deixa a pessoa que abriu o pull request aprovar o próprio pull request, então, com essa opção marcada, você ficaria travado. Num time, marque e exija pelo menos uma aprovação.
>
> **Por que proteger só agora:** o `qualidade` só aparece na lista do passo 4 depois que o CI rodou pelo menos uma vez. O pull request do passo 3 fez o CI rodar.

Volte ao pull request e atualize a página. Resultado esperado: o botão de merge fica travado, com o aviso de que o check `qualidade` precisa passar.

**5. Desfazer o erro e ver o merge liberar.** O `git revert` cria um commit que desfaz o anterior.

```bash
# git revert: cria um commit novo que desfaz o último commit (HEAD).
# O --no-edit usa a mensagem padrão, sem abrir o editor
git revert HEAD --no-edit
# git push: envia os commits novos para o GitHub
git push
```

Resultado esperado: o CI roda de novo, o check fica verde e o botão de merge libera. **Não faça o merge:** clique em **Close pull request**, porque a branch da aula já está correta.

**6. Limpar.** Volta para a branch da aula e apaga a branch de trabalho, aqui e no GitHub.

```bash
# git switch: troca para outra branch. Aqui, a branch da Aula 3
git switch aula-03-ci-cd
# git branch -D: apaga a branch de trabalho aqui no Codespace.
# O -D apaga mesmo sem ela ter entrado na branch principal
git branch -D ci/regra-antiga
# git push origin --delete: apaga a mesma branch no GitHub
git push origin --delete ci/regra-antiga
```

### 3.3 · Deploy com aprovação · prática 2 de 2

O caminho deste vídeo: **criar os ambientes e o secret → ler os arquivos do deploy → testar no Codespace → rodar o deploy no GitHub → ele para esperando aprovação → aprovar → publica na produção.**

**1. Criar os ambientes e o secret no GitHub.** Em **Settings** do repositório:

- **Environments → New environment:** `staging` → **Configure environment**.
- **Environments → New environment:** `production` → marque **Required reviewers**, adicione o seu usuário e **deixe desmarcado Prevent self-review** → **Save protection rules**.
- **Secrets and variables → Actions → New repository secret:** nome `EXEMPLO_SECRET`, valor `ensaio123`.

> **Gravando sozinho:** o **Prevent self-review** impede que quem disparou o deploy aprove o próprio deploy. Como você dispara e aprova, deixe essa opção **desmarcada**, senão o deploy fica parado esperando outra pessoa. Num time, marque.

**2. Ler os arquivos do deploy.** Um banco por ambiente, o script de deploy e o workflow de CD.

```bash
# profiles.yml: diz ao dbt qual banco usar em cada ambiente
# (dev, ci, staging e production): um banco separado para cada um
code profiles.yml
# deploy.sh: o script de deploy. Carrega os dados e roda o dbt build
# no banco do ambiente escolhido
code scripts/deploy.sh
# cd.yml: o workflow de deploy. Roda os testes, publica no staging,
# espera a aprovação e publica na produção
code .github/workflows/cd.yml
```

**3. Testar o deploy no Codespace.** Roda o deploy simulado no ambiente de staging.

```bash
# Roda o deploy no ambiente staging. O EXEMPLO_SECRET=teste cria uma variável
# só para este comando, fazendo o papel de uma senha guardada no GitHub
EXEMPLO_SECRET=teste bash scripts/deploy.sh staging
```

Resultado esperado: `PASS=12` e `Deploy em staging concluído`.

**4. Rodar o deploy no GitHub e aprovar a produção.** Na aba **Actions**, clique em **Deploy do pipeline → Run workflow**, escolha a branch `aula-03-ci-cd` e clique em **Run workflow**. Espere os testes e o staging ficarem verdes. O job da produção fica parado, esperando aprovação. Clique em **Review deployments**, marque **production** e clique em **Approve and deploy**.

Resultado esperado: os três jobs verdes. No log, o secret aparece como `***`, e o GitHub registra quem aprovou.

### Depois de testar · deixar tudo pronto para gravar de novo

Se você ensaiou a aula, desfaça tudo para a gravação começar do zero.

**No GitHub:**

- **Settings → Branches:** apague a regra de proteção da `aula-03-ci-cd` (**Delete**). Enquanto a regra existir, ninguém envia nada direto para essa branch, nem quem administra o repositório.
- **Settings → Environments:** apague o `staging` e o `production`.
- **Settings → Secrets and variables → Actions:** apague o `EXEMPLO_SECRET`.
- **Pull requests:** confira que o pull request do 3.2 está fechado e que a branch `ci/regra-antiga` foi apagada.

**No Codespace:**

```bash
# Descarta as mudanças nos arquivos e apaga os arquivos criados no ensaio
git reset --hard
git clean -fd
# Volta para a branch da aula
git switch aula-03-ci-cd
# Apaga a branch de trabalho, se ela ainda existir (se não existir, só avisa)
git branch -D ci/regra-antiga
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

Cada branch guarda o estado do projeto **ao final** da aula. Para acompanhar uma aula, comece pela branch da aula anterior.

| Branch | Estado do projeto |
| --- | --- |
| `aula-01-inicio` | Scripts funcionando, sem testes e sem CI. O faturamento chega errado na reunião |
| `aula-02-testes` | Testes com pytest, testes de dados do dbt, cobertura e a correção do faturamento |
| `aula-03-ci-cd` | CI em todo pull request barrando a regra antiga e deploy em staging e production com aprovação |
| `aula-04-padroes` | pre-commit, template de pull request, CODEOWNERS e ADRs, incluindo a regra do faturamento |
| `aula-05-lideranca` | Documentação dos modelos e runbook de incidente de dados |
| `aula-06-metricas` | Postmortem do faturamento divergente e métricas DORA |

## Estrutura

```text
dataops-curso-historia/
├── .devcontainer/     ambiente do Codespaces
├── data/              CSVs de origem
├── src/               ingestão e transformações em Python
├── models/            modelos dbt (staging e marts)
├── scripts/           faturamento, consultas e deploy
├── dbt_project.yml
├── profiles.yml
└── requirements.txt
```
