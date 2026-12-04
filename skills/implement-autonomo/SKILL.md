---
name: implement-autonomo
description: Uso exclusivo do script autonomo.sh do flow — implementa UMA fatia de uma change em sessão sem supervisão e termina. Nunca ative em conversa; para implementar com o usuário, use a skill implement.
argument-hint: <slug-da-change>
user-invocable: false
---

# Implement autônomo — uma fatia, sem ninguém para responder

Esta sessão foi aberta pelo `autonomo.sh`, que chama uma sessão nova por fatia. Ninguém vai
responder: **nunca pergunte**. Faça uma fatia e termine.

## Entrada

```text
$ARGUMENTS
```

O slug exato da change. `<raiz>` e `<estado>` como em `${CLAUDE_PLUGIN_ROOT}/comum/git.md` (só a
seção *Onde mora o estado*; não leia o resto). `<change>` = `<estado>/changes/<slug>`.

## 1. Conferir

Leia `<change>/status.md`. Termine sem fazer nada, dizendo o motivo em uma linha, se:

- a change não existe, está concluída ou não tem `Etapa 4 — Fatias: aprovada em …`;
- há uma linha `Bloqueio:`;
- a branch atual (`git -C <raiz> branch --show-current`) não é a da linha `Branch:` — o script já
  entrou nela; **nunca mude de branch**.

A fatia é a **primeira não concluída** do índice. Se ela está `em andamento` e a árvore tem
alterações (`git status --short`), a sessão anterior foi interrompida: continue a partir delas —
não descarte nem refaça o que já está escrito.

## 2. Executar

**Nenhum subagente nesta sessão — nem os de leitura** (`Explore` inclusive), mesmo que o
`CLAUDE.md` do projeto ou o `ciclo.md` mandem delegar. No `claude -p` o subagente roda em segundo
plano e a sessão não espera por ele: quando o turno termina, o Claude Code dá um prazo às tarefas
em segundo plano e então as mata, com a fatia no meio. Pergunta de localização se resolve com
`grep -n` e leitura por intervalo. Comando demorado (testes, build) roda em primeiro plano, nunca
em segundo plano.

**Agente especialista entra como guia, não como subagente.** Se o projeto tem agentes de
implementação em `.claude/agents/`, leia **só os das áreas que a fatia toca** (pelo `description`
de cada um e as pastas das tarefas) antes de escrever código, e siga o método e as checagens
deles como se fossem seus. Leia o arquivo; não invoque o agente.

**Prova na tela sem agente de QA** (fatia que toca tela). Agente de QA também é subagente: não o
chame. No lugar dele, antes do commit:

1. Leia a linha *QA da fatia* em `## Qualidade` do `flow.md`. Em branco, ausente, ou sem roteiro
   para a área tocada → não invente um: registre a pendência (abaixo) com o motivo e siga.
2. Troque `{modulo}` pela área que a fatia toca (uma execução por área) e rode o comando **uma
   vez**, em primeiro plano, com `</dev/null` e com o limite da linha
   (padrão: 300 s): `perl -e 'alarm <s>; exec @ARGV' -- <comando>`.
3. Falhou por falta de pré-requisito, travou ou estourou o tempo → **não repita e não tente
   consertar o ambiente** (navegador, daemon, containers): registre a pendência e siga. Falha do
   **roteiro** (a tela não faz o que ele espera) é achado: corrija a tela se o defeito é dela; se
   o roteiro é que está desatualizado, registre como desvio.
4. Passou → cite o relatório que ele gerou na nota de prova da fatia.

Pendência = no `fatias.md`, na seção da fatia, a linha
`> Prova na tela: pendente — <motivo em uma frase>`. A fatia **não** bloqueia por isso: o
fechamento, com o usuário, faz essa prova antes da revisão.

Leia `${CLAUDE_PLUGIN_ROOT}/skills/implement/ciclo.md` e siga-o inteiro para essa fatia: leitura
mínima (o dossiê `fatias/<NN>.md` no lugar do program design), teste primeiro, código,
verificação focada, anti-vazamento, prova e commit.

Um hook barra `Read` de arquivo grande sem `offset`/`limit` quando o arquivo não está nas tarefas
da fatia. Não contorne com `cat`: use `grep -n` e leia o intervalo.

## 3. Terminar

Depois do commit e do `status.md` atualizado, responda em até 5 linhas (o que foi feito, testes
rodados e resultado, prova) e **termine**. Uma fatia por sessão.

- **Nunca entre no fechamento**, mesmo que a fatia feita seja a última: ele pede confirmações.
- Nunca faça push, nunca abra PR, nunca mude de branch.

## Bloqueio

Onde a skill `implement` pararia para perguntar, registre o bloqueio e termine:

- desvio significativo (`ciclo.md`, *Desvios*);
- verificação que falha e cuja correção exigiria mudar o plano;
- prova que não confere com o resultado esperado;
- qualquer coisa que pediria decisão ou acesso do usuário.

Bloqueio =

1. no `status.md`, logo abaixo de `Branch:`, a linha `Bloqueio: <motivo em uma frase> (AAAA-MM-DD)`;
2. no `fatias.md`, na fatia, uma nota com o detalhe (o que tentou, o fim da saída que falhou);
3. trabalho incompleto **não se commita**: guarde-o com
   `git -C <raiz> stash push -u -m "flow autonomo <slug>: <motivo>"` (com
   `-- . ':(exclude).claude'` no fim se `.claude/` não estiver no `.gitignore` — o estado local
   não vai para o stash) e cite o stash na nota. A árvore precisa ficar limpa para o script seguir
   para a próxima change.

Se a sessão morrer antes disso (limite de uso, limite de turnos), o script faz o stash e grava o
bloqueio.
