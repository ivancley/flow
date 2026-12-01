---
name: autonomo
description: Monta a fila de changes planejadas (Etapa 4 aprovada) e entrega o comando pronto para colar no terminal, que implementa todas sem ninguém na frente do computador — uma sessão nova do Claude Code por fatia.
argument-hint: [slugs-opcionais]
disable-model-invocation: true
---

# Autônomo — fila de changes sem supervisão

O script `autonomo.sh` implementa uma fila de changes fatia por fatia, abrindo uma **sessão nova
do Claude Code para cada fatia** (contexto limpo, sem `/clear` manual). Cada sessão roda a skill
`implement` em modo autônomo: faz uma fatia, commita e termina; diante de qualquer coisa que
pediria uma decisão, registra `Bloqueio:` no `status.md` e termina. Esta skill confere as
pré-condições, monta a fila com o usuário e entrega o comando para colar no terminal.

Ela **não** lança o script: ele precisa sobreviver ao fechamento do Claude Code.

## Entrada

```text
$ARGUMENTS
```

Slugs opcionais: restringem a fila a essas changes.

`<raiz>` e `<estado>` como em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`.

## Passo 1 — Pré-condições

- Projeto com git. Sem git → o modo autônomo não se aplica; diga e pare.
- `command -v claude` encontra o Claude Code no PATH. Senão, diga e pare.
- Árvore limpa (`git -C <raiz> status --porcelain`, ignorando `.claude/`). Suja → liste os
  arquivos e peça para commitar ou guardar antes; pare.

## Passo 2 — Fila

Liste as changes como em *Listar changes* de `git.md`. **Elegível**:

- aberta, com `Etapa 4 — Fatias: aprovada em …`;
- sem linha `Bloqueio:` no `status.md`;
- com pelo menos uma fatia `pendente` ou `em andamento` no índice;
- com a branch do `status.md` existindo.

Sem nenhuma → diga por quê (a mais adiantada e o que falta) e pare.

Proponha a fila ordenada pela data de aprovação da Etapa 4 (a mais antiga primeiro), uma linha
por change: `N. <slug> — <título> — <fatias pendentes>`. Liste à parte as não elegíveis com o
motivo. Pergunte numa mensagem só:

```
Fila proposta: …
1. Confirma, reordena ou tira alguma?
2. Alguma depende do código de outra que ainda não foi mergeada? (cada change nasce da branch
   principal e não vê o código das outras)
```

Change que depende de outra ainda não mergeada sai da fila — diga qual e por quê.

## Passo 3 — Comando

Monte o comando com caminhos absolutos:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/autonomo.sh" "<raiz>" <slug-1> <slug-2> …
```

Apresente:

```
Cole num terminal (pode fechar o Claude Code depois):

  bash "/…/scripts/autonomo.sh" "/…/projeto" exportar-csv filtro-por-regiao

- Roda SEM pedir permissões (--dangerously-skip-permissions); o recomendado é um container ou VM.
- Uma sessão nova por fatia; nunca faz push, PR nem merge, e não faz o fechamento.
- Para uma change quando conclui as fatias, registra bloqueio ou uma sessão termina sem avançar;
  segue para a próxima.
- Log: <estado>/autonomo/<data-hora>.log
- No fim: /implement em cada change concluída faz o fechamento com você; nas bloqueadas, mostra o
  motivo e retoma.
```

Não rode o comando.
