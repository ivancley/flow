---
name: autonomo
description: Monta a fila de changes planejadas (Etapa 4 aprovada) e entrega o comando pronto para colar no terminal, que implementa todas sem ninguém na frente do computador — uma sessão nova do Claude Code por fatia.
argument-hint: [slugs-opcionais]
disable-model-invocation: true
---

# Autônomo — fila de changes sem supervisão

O script `autonomo.sh` implementa uma fila de changes fatia por fatia, abrindo uma **sessão nova
do Claude Code para cada fatia** (contexto limpo, sem `/clear` manual). Cada sessão roda a skill
`implement-autonomo`: faz uma fatia, commita e termina; diante de qualquer coisa que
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
- com a branch do `status.md` existindo;
- com **todas as fatias pendentes dentro do teto de ~15 arquivos** (ver abaixo).

**Tamanho e custo**: rode a estimativa do script sobre as candidatas — ela lê o `fatias.md` e
conta, por fatia pendente, os arquivos citados nas tarefas (ou a linha `**Arquivos**:`):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/autonomo.sh" --estimar "<raiz>" <slug-1> <slug-2> …
```

Com 3 ou mais sessões já medidas no projeto (`<estado>/autonomo/medidas.tsv`, gravado pelo
script), a estimativa sai corrigida pelo consumo real; a saída diz se está calibrada.

Fatia marcada `⚠️ grande demais` deixa a change **inelegível**, com o motivo
`fatia N grande demais para uma sessão (<arquivos> arquivos); recorte com /plan`. Uma sessão que
estoura a janela no meio da fatia deixa a árvore suja e a fatia sem commit.

Sem nenhuma elegível → diga por quê (a mais adiantada e o que falta) e pare.

Proponha a fila ordenada pela data de aprovação da Etapa 4 (a mais antiga primeiro), uma linha
por change: `N. <slug> — <título> — <fatias pendentes> — ~<tokens>M tokens`. Liste à parte as
não elegíveis com o motivo. Pergunte numa mensagem só:

```
Fila proposta: …
Estimativa: ~<total>M tokens no total (aproximada; quase tudo leitura de cache). Como referência,
~26M tokens consumiram cerca de metade de uma janela de uso de 5 horas na conta em que foram
medidos — o seu plano pode dar mais ou menos folga.
1. Confirma, reordena ou tira alguma?
2. Alguma depende do código de outra que ainda não foi mergeada? (cada change nasce da branch
   principal e não vê o código das outras)
3. Qual modelo? (padrão: o desta conversa, <id do modelo>; fatia com `**Modelo**:` no plano usa
   o dela)
4. Se bater no limite de uso: parar e esperar você retomar, ou dormir até a janela renovar e
   seguir sozinho (--esperar)?
```

Se o total estimado passa de ~metade de uma janela, diga isso com destaque e sugira encurtar a
fila (as changes que ficarem de fora entram numa próxima rodada).

Change que depende de outra ainda não mergeada sai da fila — diga qual e por quê.

## Passo 3 — Comando

Monte o comando com caminhos absolutos:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/autonomo.sh" --model <id> [--esperar] "<raiz>" <slug-1> <slug-2> …
```

- `--model` leva o modelo escolhido (o da conversa, por padrão): sem ele, o `claude -p` usa o
  modelo padrão da linha de comando, que pode não ser o mesmo.
- `--max-turns` (padrão 80) é a rede de segurança por sessão; só mude se o usuário pedir.
- `--ate-fatia <n>` para cada change da fila depois da fatia `n` (as seguintes ficam pendentes
  para outra rodada). Use quando o usuário quiser só parte de uma change; passe o mesmo valor ao
  `--estimar`.
- Fatia que toca tela: a sessão não roda agente de QA (é subagente, e no modo autônomo subagente
  morre no fim do turno). Ela usa a linha *QA da fatia* do `flow.md`; sem ela, a prova na tela
  fica pendente para o fechamento. Se a fila tem fatias de tela e a linha está em branco, avise.
- As sessões rodam **sem servidores MCP** (as ferramentas deles pesam em toda chamada). Se a prova
  ou os testes de alguma fatia da fila dependem de um MCP (um navegador, por exemplo), acrescente
  `--com-mcp` e diga por quê.

Apresente:

```
Cole num terminal (pode fechar o Claude Code depois):

  bash "/…/scripts/autonomo.sh" --model <id> "/…/projeto" exportar-csv filtro-por-regiao

- Estimativa: ~<total>M tokens (aproximada).
- Usa o MESMO limite de uso das suas conversas. Rodar logo depois de uma sessão longa (discover,
  design) deixa menos janela para as fatias: o ideal é lançar com a janela recém-renovada e sem
  outra sessão pesada aberta.
- Roda SEM pedir permissões (--dangerously-skip-permissions); o recomendado é um container ou VM.
- Uma sessão nova por fatia, com teto de 80 turnos; nunca faz push, PR nem merge, e não faz o
  fechamento.
- Para uma change quando conclui as fatias, registra bloqueio ou uma sessão termina sem avançar;
  segue para a próxima. Trabalho incompleto vai para um `git stash` citado no bloqueio.
- Limite de uso atingido → para a fila inteira e diz a hora da volta (com --esperar, dorme até lá
  e retoma).
- As sessões rodam sem servidores MCP e com uma trava: arquivo grande que não está nas tarefas da
  fatia só é lido por trechos.
- Log: <estado>/autonomo/<data-hora>.log, com id, turnos, tokens e ferramentas de cada sessão; o
  fluxo completo de cada uma fica em <data-hora>-sessao-N.jsonl. O consumo real de cada fatia vai
  para <estado>/autonomo/medidas.tsv e calibra as próximas estimativas.
- No fim: /implement em cada change concluída faz o fechamento com você; nas bloqueadas, mostra o
  motivo e retoma.
```

Não rode o comando.
