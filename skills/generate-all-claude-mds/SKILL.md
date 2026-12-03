---
name: generate-all-claude-mds
description: Mapeia o código e gera ou atualiza os CLAUDE.md hierárquicos, um por diretório relevante. Incremental com git; --completo regera tudo. Também usado pelo /inicio.
argument-hint: [caminho-do-projeto-opcional] [--completo]
disable-model-invocation: true
---

# Comando Generate-all-claude-mds

Gera os `CLAUDE.md` do projeto: um mapa por diretório relevante, das folhas para a raiz. Pode ser
chamado sozinho a qualquer momento — depois de uma refatoração, quando os mapas ficaram velhos —
e é a etapa de mapeamento do `/inicio` em projeto com código.

Só mexe em arquivos `CLAUDE.md`. Não toca em `.claude/flow.md`, `settings` nem `.gitignore`.

## Entrada

```text
$ARGUMENTS
```

- `<raiz>` = o caminho passado em `$ARGUMENTS`, absoluto ou relativo ao diretório atual. Sem
  caminho, `<raiz>` = diretório atual. Todos os caminhos abaixo são relativos a `<raiz>`.
- `--completo` = ignora o modo incremental e reavalia todos os diretórios.

## Regras

- **Nunca sobrescreva arquivo existente sem confirmação.** Antes de alterar um `CLAUDE.md` que já existe, mostre o que muda (resumo das seções alteradas, ou o diff quando curto) e espere um sim claro. Criar arquivo novo não pede confirmação.
- **Não faça perguntas além das confirmações.** Sem git, siga em modo completo; não ofereça `git init`.
- **Não remova nada.** Um `CLAUDE.md` de diretório que deixou de existir ou de ser relevante é só listado no relatório.

## Passo 1 — Arquivos do projeto

Liste os arquivos do projeto:

- Com git (`git -C <raiz> rev-parse --is-inside-work-tree`): `git -C <raiz> ls-files` (somente rastreados) **mais** `git -C <raiz> ls-files --others --exclude-standard` (novos, não ignorados).
- Sem git: liste os arquivos ignorando `.git/`, `node_modules/`, `.venv/`, `venv/`, `__pycache__/`, `dist/`, `build/`, `target/`, `.next/`, `.cache/`, `coverage/`, `vendor/` e arquivos binários.

Desconsidere `.claude/` e os próprios `CLAUDE.md`. Se não sobrar arquivo de código, responda que
não há o que mapear e sugira `/inicio` para criar o esqueleto. Pare.

## Passo 2 — Modo: completo ou incremental

Procure `CLAUDE.md` existentes (com git: `git -C <raiz> ls-files '*CLAUDE.md' 'CLAUDE.md'`; sem git: busca no sistema de arquivos com as mesmas exclusões do Passo 1).

- **`--completo` em `$ARGUMENTS`** → modo **completo**, mesmo com git: todos os diretórios relevantes entram, com confirmação em cada arquivo existente.
- **Nenhum** → modo **completo**: todos os diretórios relevantes entram.
- **Algum, com git** → modo **incremental**. Para cada `CLAUDE.md` existente, no diretório `<dir>`:
  1. Ache o último commit que alterou esse arquivo: `git -C <raiz> log -1 --format=%H -- <dir>/CLAUDE.md`.
  2. Veja o que mudou no diretório desde então: `git -C <raiz> log --name-only --format= <commit>..HEAD -- <dir>` mais as mudanças não commitadas em `git -C <raiz> status --porcelain -- <dir>`.
  3. Se o `CLAUDE.md` nunca foi commitado (não rastreado), trate `<dir>` como alterado.
  4. `<dir>` entra na lista se houve mudança em arquivo que **não** seja um `CLAUDE.md`.

  Entram também: diretórios relevantes que ainda não têm `CLAUDE.md`, os ancestrais de todo diretório que entrou e, sempre, a raiz.
- **Algum, sem git** → modo **completo**, com confirmação em cada arquivo existente (Regras).

## Passo 3 — Mapeamento

A partir da lista de arquivos do Passo 1, monte a árvore de diretórios e decida quais merecem `CLAUDE.md`.

**Ignore**: dependências, build, cache e código gerado (os mesmos do Passo 1, mais arquivos com cabeçalho de "gerado automaticamente", migrations geradas, lockfiles).

**Pule (diretório de passagem)** quando:
- o diretório só tem um arquivo de entrada que reexporta os filhos (`index.ts`, `__init__.py`), ou
- não tem lógica própria relevante, ou
- tem um único arquivo — documente-o no pai.

O pai referencia os filhos do diretório pulado diretamente.

Ordene a lista **das folhas para a raiz**: os mais profundos primeiro.

## Passo 4 — Geração dos CLAUDE.md

Para cada diretório da lista, na ordem, leia os arquivos dele (no modo incremental, só os dele, não o projeto inteiro) e escreva `<dir>/CLAUDE.md` no formato abaixo.

**Objetivo**: mapa contextual do código para pessoas e para o agente — o que cada parte faz, como se conecta, quais padrões seguir e onde estão as armadilhas. Não é README nem referência de API.

**Template**:

```markdown
# <Nome do módulo>

<O que o módulo faz, em 1 ou 2 frases.>

## Arquivos Principais

| Arquivo | Responsabilidade |
|---------|------------------|
| `arquivo.ext` | O que faz |

## Padrões Utilizados

- **<Padrão>**: como é aplicado aqui e quando usar.

## Integração com Outros Módulos

- **Importa de**: `modulo.x`
- **Usado por**: `modulo.z`
- **Fluxo de dados**: A → B → C

## Armadilhas e Cuidados

- <A cilada e como evitá-la.>

## Convenções

- <Regra obrigatória neste módulo.>

## Submódulos

| Diretório | Descrição | Detalhes |
|-----------|-----------|----------|
| `sub/` | O que trata | [CLAUDE.md](sub/CLAUDE.md) |
```

**O que cada nível inclui**:

| Nível | Inclui | Omite |
|-------|--------|-------|
| Raiz | Stack Tecnológica, Ponto de Entrada, padrões globais, Submódulos | Detalhes dos filhos |
| Intermediário | Integração entre os filhos, padrões transversais | O que os filhos já dizem |
| Folha | Arquivos Principais, padrões locais, Armadilhas, Convenções | O que os pais já dizem |

**Regras**:

- Frases completas, em português, sem jargão desnecessário.
- Omita seções que não se aplicam.
- Entre **30 e 80 linhas** por arquivo. O da **raiz** tem teto de **60 linhas**: ele entra no
  contexto de toda sessão e é reenviado em cada chamada, então cada linha dele é paga milhares de
  vezes. Os de subpasta só carregam quando a sessão trabalha ali — é para eles que o detalhe vai.
- Na raiz, só o que vale para **qualquer** tarefa no projeto. Regra, armadilha ou convenção de uma
  área só mora no `CLAUDE.md` dessa área. Na dúvida, desça.
- Nada que o código já diz sozinho (lista de todos os arquivos, assinaturas, dependências do
  manifesto): aponte o arquivo, não transcreva.
- **Nunca duplique** informação entre pai e filho.
- Links de Submódulos em caminho relativo ao próprio arquivo.
- Não inclua: Instalação, Uso, Contribuindo, Licença, versões, datas, links externos, conteúdo que repete o README.
- O `CLAUDE.md` da raiz é **só o mapa do projeto**: os comandos de qualidade **não** vão nele — moram no `.claude/flow.md`, que este comando não toca.

**Arquivo existente**: se `<dir>/CLAUDE.md` já existe, gere a nova versão **preservando** o que foi escrito à mão e ainda é verdade (regras, armadilhas, convenções que o código não mostra). Se o existente passa do teto (60 linhas na raiz, 80 nos demais), proponha junto mover o excedente para o `CLAUDE.md` da subpasta a que ele pertence — mover, nunca apagar — e mostre para onde vai cada trecho. Mostre o que muda e peça confirmação antes de gravar. Para vários arquivos, mostre todos de uma vez e aceite resposta por arquivo:

```
CLAUDE.md a atualizar:
  1. src/auth/CLAUDE.md     — Arquivos Principais: +token_refresh.py; Armadilhas: +1
  2. CLAUDE.md (raiz)       — Submódulos: +src/billing/

Gravar? (todos / nenhum / números, ex.: 1)
```

Antes de gravar, revise cada arquivo: sem duplicação entre pai e filho, tamanho dentro do limite, descrições claras.

## Passo 5 — Relatório

Quando chamado sozinho, termine com:

```
✅ CLAUDE.md atualizados em <raiz>

Modo: <completo | incremental (N diretórios com mudança)>
Criados:
  src/auth/CLAUDE.md
Atualizados:
  CLAUDE.md
Mantidos (sem mudança ou recusados):
  tests/CLAUDE.md
Órfãos (diretório sumiu ou deixou de ser relevante — não removidos):
  src/legado/CLAUDE.md
Acima do teto (entram inteiros no contexto; vale enxugar):
  CLAUDE.md — 140 linhas (teto 60)
```

Omita as linhas que não se aplicam. Quando executado pelo `/inicio`, não mostre este relatório: as
listas entram no relatório do `/inicio`.
