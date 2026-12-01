# Git e estado local nas etapas do flow

Regras compartilhadas pelas skills `discover`, `design`, `plan` e `implement`.

O flow trata o `.claude/` do projeto como **estado local**: changes, specs vivas e `flow.md` não
vão para o git pelo flow. Se o projeto quiser versioná-los, faz isso por conta própria. O que o
flow commita é só o que mora fora do `.claude/`: ADRs, arquitetura e código.

## Onde mora o estado

`<estado>` = a pasta `.claude/` do **checkout principal** do repositório, a mesma para todos os
worktrees:

```bash
dirname "$(git -C <raiz> rev-parse --path-format=absolute --git-common-dir)"   # → checkout principal
```

`<estado>` = `<checkout-principal>/.claude`. Fora de um repositório git, `<estado>` = `<raiz>/.claude`.

Mora em `<estado>`: `changes/`, `specs/` e `flow.md`. Mora em `<raiz>` (o worktree atual,
versionado): `docs/adr/`, `docs/arquitetura/`, `CLAUDE.md` e o código.

## Listar changes

`<estado>/changes/*/status.md`. Aberta = `status.md` sem `Estado: concluída`.

## Sem git

Se `git -C <raiz> rev-parse --is-inside-work-tree` falha, ignore as seções abaixo: o `status.md`
registra `Branch: sem git` e não há branch nem commit.

## Branch principal

```bash
git -C <raiz> symbolic-ref --short refs/remotes/origin/HEAD   # ex.: origin/main → main
```

Sem `origin/HEAD`: a primeira que existir entre `main` e `master`; senão, a branch atual.

## Criar a branch (discover ou bug, change nova)

Depois de a trilha e o slug serem confirmados, antes de gravar qualquer arquivo:

1. `git -C <raiz> status --porcelain` não vazio → **pare**. Liste os arquivos alterados e peça para
   commitar ou guardar (`git stash`) antes. Não mude de branch com alteração pendente.
2. `<prefixo>/<slug>` já existe → pare e avise: há trabalho com esse nome; escolha outro slug ou retome.
3. Atualize a principal e crie a branch a partir dela:
   ```bash
   git -C <raiz> fetch origin <principal>                    # só se houver remote origin
   git -C <raiz> switch -c <prefixo>/<slug> origin/<principal>    # sem remote: a partir de <principal>
   ```
4. Registre `Branch: <prefixo>/<slug>` no `status.md`.

`<prefixo>` = `fix` na trilha de defeito (skill `bug`), `feat` nas demais (skill `discover`).

## Entrar na branch (retomada e etapas seguintes)

Antes de gravar qualquer coisa em `<raiz>` (ADR, código), leia `Branch:` no `status.md`.

- Já está nela → siga.
- A branch está em uso em outro worktree (`git -C <raiz> worktree list`) → não troque: diga em qual
  worktree ela está e peça para continuar lá.
- Está em outra → se `git status --porcelain` não estiver vazio, **pare**: liste os arquivos e peça
  para commitar ou guardar antes. Limpo → `git -C <raiz> switch <branch>` e diga em uma linha que
  mudou de branch.
- A branch não existe mais → pare e avise; não recrie.

## Commit na aprovação de etapa

Na aprovação de cada etapa, se ela criou ou alterou ADRs, commite **só** esses arquivos:

```bash
git -C <raiz> add -- <adrs>
git -C <raiz> commit -m "docs(<slug>): etapa <N> aprovada — <nome da etapa>" -- <adrs>
```

Etapa sem ADR tocado → sem commit. Nunca inclua outra alteração da árvore. Não faça push. Nunca
adicione nada de `<estado>` ao git.
