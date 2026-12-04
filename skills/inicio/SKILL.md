---
name: inicio
description: Prepara um projeto para o flow — mapeia o código e gera os CLAUDE.md por diretório, ou cria o esqueleto em projeto vazio. Repetível, em modo incremental.
argument-hint: [caminho-do-projeto-opcional]
disable-model-invocation: true
---

# Início

Prepara um projeto, novo ou existente, para usar o flow:

- **Projeto vazio**: cria `.claude/`, um `CLAUDE.md` na raiz e o `.claude/flow.md`, todos como esqueleto.
- **Projeto com código**: mapeia o repositório, gera um `CLAUDE.md` por diretório relevante e grava os comandos de qualidade no `.claude/flow.md`.
- **Projeto já inicializado**: atualiza só o que mudou, com confirmação antes de sobrescrever.

O comando não cria `startup.sh`, não registra hook no projeto (o monitor de containers usa os hooks do próprio plugin) e não gera specs a partir do código.

## Entrada

```text
$ARGUMENTS
```

`<raiz>` = o caminho passado em `$ARGUMENTS`, absoluto ou relativo ao diretório atual. Sem argumento, `<raiz>` = diretório atual. Todos os caminhos abaixo são relativos a `<raiz>`, exceto `.claude/flow.md`: ele mora no `.claude/` do **checkout principal** do repositório, o mesmo para todos os worktrees (ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`). Em projeto sem git ou fora de worktree, é `<raiz>/.claude/flow.md`. O `settings.local.json` continua em `<raiz>/.claude/`, porque o Claude Code o lê por diretório.

## Regras gerais

- **Nunca sobrescreva arquivo existente sem confirmação.** Antes de alterar um arquivo que já existe, mostre o que muda (resumo das seções alteradas, ou o diff quando curto) e espere um sim claro. Criar arquivo novo não pede confirmação.
- **Não faça perguntas além das confirmações.** O que não puder ser detectado fica em branco no arquivo e é listado no relatório final.
- **Não remova nada** que não tenha sido criado pelo próprio comando.

---

## Etapa 1 — Pré-checagem

### 1.1 Git

Verifique se `<raiz>` é um repositório git:

```bash
git -C <raiz> rev-parse --is-inside-work-tree 2>/dev/null
```

Se não for, pergunte:

```
<raiz> não é um repositório git. Sem git, o /inicio não consegue atualizar só o que mudou
nas próximas rodadas — toda rodada regera tudo, sempre com confirmação.

Rodar `git init` agora? (s/n)
```

- **s** → rode `git init` em `<raiz>` e siga com git.
- **n** (ou qualquer resposta que não seja um sim claro) → siga **sem git**: marque `SEM_GIT=1` para as etapas seguintes.

### 1.2 Skills concorrentes

Procure peças que disputam o mesmo papel do flow:

- Skills locais em `<raiz>/.claude/skills/` com nome `grill-me`, `software-factory`, `retro` ou `openspec-*`.
- O plugin `dev-flow` habilitado no projeto (`enabledPlugins` em `<raiz>/.claude/settings.json` ou `settings.local.json`).

Se encontrar, **avise e não remova nada**:

```
⚠️  Peças concorrentes encontradas — respondem às mesmas frases que o flow:
  .claude/skills/grill-me/        ← específico do projeto: <eixos, caminhos ou comandos próprios que achou no texto>
  dev-flow (habilitado em .claude/settings.json)

Nada foi removido. Mova o que for específico do projeto para CLAUDE.md ou .claude/flow.md
e desative as cópias quando quiser.
```

Para cada skill local, leia o `SKILL.md` e cite em uma linha o que ele tem de específico do projeto (eixos extras de entrevista, caminhos, comandos de qualidade). Se não achar nada específico, diga "nada específico encontrado".

### 1.3 Projeto vazio ou com código

Liste os arquivos do projeto:

- Com git: `git -C <raiz> ls-files` (somente rastreados) **mais** `git -C <raiz> ls-files --others --exclude-standard` (novos, não ignorados).
- Sem git: liste os arquivos ignorando `.git/`, `node_modules/`, `.venv/`, `venv/`, `__pycache__/`, `dist/`, `build/`, `target/`, `.next/`, `.cache/`, `coverage/`, `vendor/` e arquivos binários.

Desconsidere na contagem: `.claude/`, `CLAUDE.md` em qualquer nível, `.gitignore`, `README*`, `LICENSE*`, `.DS_Store`.

- **Nenhum arquivo restante** → projeto vazio → Etapa 2.
- **Há arquivos** → projeto com código → Etapa 3.

---

## Etapa 2 — Projeto vazio

Crie, **somente se não existirem**:

**`<raiz>/.claude/`** (pasta).

**`<raiz>/CLAUDE.md`**:

```markdown
# <nome-da-pasta>

<!-- O que é este projeto, em 1 ou 2 frases. -->

## Stack

<!-- Linguagem, framework, banco e ferramenta de testes, quando decididos. -->
```

**`.claude/flow.md`** (no checkout principal): o modelo da seção [Modelo do flow.md](#modelo-do-flowmd), com os comandos em branco.

Se algum desses arquivos já existir, não o altere — registre como "mantido" no relatório. Não mexa em `settings.local.json` (não há comando a liberar).

Siga para a Etapa 4.

---

## Etapa 3 — Projeto com código

### 3.1 CLAUDE.md

Execute os Passos 2 a 4 de `${CLAUDE_PLUGIN_ROOT}/skills/generate-all-claude-mds/SKILL.md` (modo, mapeamento e geração), com a mesma `<raiz>` e a lista de arquivos da Etapa 1.3. Guarde as listas de criados, atualizados, mantidos e órfãos para o relatório da Etapa 4.

### 3.2 Comandos de qualidade → `.claude/flow.md`

Detecte os comandos de **testes**, **testes relacionados**, **typecheck** e **lint**, nesta ordem de evidência:

1. Alvos já definidos pelo projeto: `scripts` do `package.json`, alvos do `Makefile`/`justfile`, `[tool.*]` e scripts do `pyproject.toml`, tarefas do `Taskfile.yml`, comandos na CI (`.github/workflows/*.yml`).
2. Ferramenta configurada sem alvo: por exemplo `pytest` em `pyproject.toml` → `pytest`; `tsconfig.json` sem script → `npx tsc --noEmit`; `ruff` configurado → `ruff check .`.

Use o comando **como o projeto o roda** (prefira `npm test` a `npx jest` se o script existir; prefira `make test` se a CI usar o Makefile). Não invente: o que não tiver evidência fica em branco.

Regras de cada campo — a skill `implement` roda os testes focados da fatia com eles:

- **Testes**: o comando que aceita caminhos de arquivos de teste como argumento (`pytest`, `npm test --`, `go test`). Se o alvo do projeto não aceita argumentos (ex.: `make test` sem variável), registre o executor por baixo dele que aceita (ex.: `pytest`).
- **Testes relacionados**: só com evidência de ferramenta que acha os testes afetados por arquivos alterados — `jest` → `npx jest --findRelatedTests {arquivos}`; `vitest` → `npx vitest related --run {arquivos}`; `pytest-testmon` instalado → `pytest --testmon`. Sem evidência, em branco: a `implement` busca os afetados por import.
- **Typecheck** e **Lint**: se a ferramenta checa arquivos isolados com confiança (`ruff`, `eslint`, `mypy`, `pyright`), grave com `{arquivos}` no lugar dos caminhos (`ruff check {arquivos}`). Se precisa do projeto inteiro (`tsc`), grave sem `{arquivos}`.

`{arquivos}` é trocado pela `implement` pelos arquivos alterados na fatia.

Escreva `.claude/flow.md` a partir do [Modelo do flow.md](#modelo-do-flowmd):

- **Não existe** → crie.
- **Existe** → atualize só a seção `## Qualidade`, e só os campos que mudaram; preserve todo o resto do arquivo. Mostre a mudança e peça confirmação. Um campo preenchido à mão **não** é apagado por um campo não detectado. Se faltarem as seções `## Entrega`, `## Revisores`, `## Eixos da entrevista` ou `## Seções do program design`, acrescente-as como no modelo, junto da mesma confirmação; nunca altere uma dessas seções que já exista.

### 3.3 Permissões → `.claude/settings.local.json`

Para cada comando preenchido na seção `## Qualidade`, libere exatamente esse comando (com `{arquivos}`, libere o trecho antes dele: `ruff check {arquivos}` → `Bash(ruff check *)`):

```json
{ "permissions": { "allow": ["Bash(npm test)", "Bash(npm test *)"] } }
```

- Uma regra para o comando exato e uma com ` *` para aceitar argumentos (ex.: rodar um teste só).
- Não libere mais que isso: nada de `Bash(npm *)`, `Bash(npx *)` ou similares.
- **Não existe** → crie com as regras.
- **Existe** → faça merge: acrescente só as regras que faltam em `permissions.allow`, sem tocar no resto do JSON.
- Grave em `settings.local.json`, nunca em `settings.json` (regra de permissão em arquivo versionado pode ser ampliada por um PR).
- Comando em branco → nenhuma regra.

### 3.4 Containers

Procure um compose em `<raiz>`: `compose.yaml`, `compose.yml`, `docker-compose.yaml` ou
`docker-compose.yml` (na raiz ou, se não houver, um nível abaixo). Nenhum → pule esta etapa.

Com compose:

1. **`.claude/flow.md`** — se não tiver a seção `## Containers`, acrescente-a como abaixo, junto da
   confirmação da Etapa 3.2. Em `Manter:`, sugira os serviços de banco de dados do compose (imagem
   `postgres`, `mysql`, `mariadb`, `mongo`, `mssql`, `oracle`): são os que mais demoram a subir.
   Seção já existente → não altere.

   ```markdown
   ## Containers

   Liga a skill containers e o monitor que para containers ociosos. Apague a seção para
   desligar os dois.

   - Parar ociosos após: 30 min
   - Sessão inativa após: 60 min
   - Manter: <serviços que nunca param por ociosidade enquanto há sessão no worktree, por vírgula>
   ```

2. **`docs/arquitetura/containers.md`** — não existe → crie pela *Dedução* de
   `${CLAUDE_PLUGIN_ROOT}/skills/containers/mapa.md`, com todas as linhas `deduzido`. Existe →
   faça só a *Validade* do mesmo arquivo e mostre as linhas mudadas, com confirmação. Se o
   `docker` não responder, crie o mapa sem a coluna *Hash* preenchida (`—`) e avise no relatório.

3. **Permissões** — acrescente ao `settings.local.json`, como na 3.3: `Bash(docker compose up *)`,
   `Bash(docker compose stop *)`, `Bash(docker compose ps *)`, `Bash(docker compose config *)`,
   `Bash(docker compose logs *)`, `Bash(docker ps *)` e `Bash(docker stats *)`.

---

## Etapa 4 — Relatório final

```
✅ flow inicializado em <raiz>

Modo: <vazio | completo | incremental (N diretórios com mudança)>
Git: <sim | não — toda rodada regera tudo>

Criados:
  CLAUDE.md
  src/auth/CLAUDE.md
  .claude/flow.md
Atualizados:
  src/pedidos/CLAUDE.md
Mantidos (sem mudança ou recusados):
  tests/CLAUDE.md
Órfãos (não removidos):
  src/legado/CLAUDE.md

Qualidade (.claude/flow.md):
  testes:    npm test --
  relacionados: npx jest --findRelatedTests {arquivos}
  typecheck: npx tsc --noEmit
  lint:      — não detectado; preencha à mão
Permissões liberadas (.claude/settings.local.json):
  Bash(npm test), Bash(npm test *), ...
Containers:
  compose:   docker-compose.yml (5 serviços)
  mapa:      docs/arquitetura/containers.md — 5 linhas deduzidas; revise os padrões
  manter:    db
  monitor:   ligado (para ociosos após 30 min)

⚠️  <avisos da Etapa 1.2, se houver>

Próximos passos:
  - Revise os CLAUDE.md gerados e o .claude/flow.md.
  - Para atualizar só os CLAUDE.md depois: /generate-all-claude-mds.
  - Preencha os comandos não detectados; rode /inicio de novo para liberar as permissões deles.
```

Omita as linhas que não se aplicam.

---

## Modelo do flow.md

```markdown
# Configuração do flow

Lido pelas skills do flow. Edite à mão quando precisar; o /inicio só reescreve a seção
Qualidade, e só com a sua confirmação.

## Qualidade

Comandos que o flow roda para provar uma fatia. Em branco = não usado. `{arquivos}` = os
arquivos alterados na fatia; sem ele, o comando roda como está. A suíte completa nunca roda numa
fatia: no modo time fica com a CI; no modo solo roda uma vez, no fechamento.

- Testes: `<comando que aceita arquivos de teste>`
- Testes relacionados: `<comando com {arquivos}>`
- Typecheck: `<comando>`
- Lint: `<comando>`
- QA da fatia: `<comando que roda o roteiro de tela de uma área; {modulo} = a área tocada>` (limite 300 s)

*QA da fatia* é a prova na tela no modo autônomo, onde agente de QA não roda. Em branco, a fatia
que toca tela fica com a prova pendente para o fechamento.

## Entrega

- Modo: time

`time` = o fechamento corta a change em PRs, abertos com a sua confirmação. `solo` = sem PR: a
suíte completa roda no fechamento e o merge na branch principal é local, com confirmação.

## Revisores

Revisores que o fechamento roda sobre o diff da change, além da auditoria do flow. Um por linha:
`- <skill, agente ou comando>: <quando aplica>`.

<!-- Exemplos:
- frontend-qa: quando tocar telas
- query-performance: quando tocar consultas ao banco
-->

## Eixos da entrevista

Eixos extras que o /discover pergunta, além dos genéricos (Problema, Sucesso, Quem, Dado,
Bordas e erro, Apagar, Fora). Um por linha: `- **<Nome>**: <pergunta-guia>`. Entram antes de
Fora; um eixo com o nome de um genérico o substitui.

<!-- Exemplos:
- **Região**: o dado é de uma região, de todas ou da Nacional? Quem tem visão cruzada?
- **Quem**: qual papel — Gestor, Administrador, Professor? Cada um vê a mesma coisa?
-->

## Seções do program design

Seções extras que o /design inclui no program-design.md, além das genéricas (Arquivos, Tipos e
assinaturas, Pilha de chamadas, Plano de testes). Uma por linha: `- **<Nome>**: <o que deve
conter>`. Entram antes de "Decisões em que tenho menos confiança"; uma seção com o nome de uma
genérica a substitui.

<!-- Exemplos:
- **Roteiro E2E**: casos Dado/Quando/Então que o QA executa no navegador, por tela.
- **Plano de testes**: cada teste cobre também o escopo por tenant e o caminho de erro.
-->
```

Em projeto vazio ou campo não detectado, a linha fica sem comando: `- Testes:`.
