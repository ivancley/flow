---
name: implement
description: Implementação do flow — constrói a change aprovada uma fatia vertical por vez (teste primeiro, verificação focada, prova, commit, parada) e, depois da última, faz o fechamento (validação final, simplificação, revisão, PRs ou merge, promoção das specs). Só roda sobre change com a Etapa 4 aprovada. Use quando o usuário pedir para implementar, construir ou codar uma change planejada ("vamos implementar", "começa a fatia 1", "segue para a próxima fatia", "segue até o fim"), ou para retomar uma implementação. Sem plano aprovado, use discover, design ou plan.
argument-hint: [slug-da-change-opcional] [tudo]
---

# Implement — fatia por fatia, até o fechamento

Constrói o que as Etapas 1 a 4 aprovaram, **uma fatia vertical de cada vez**. Cada fatia nasce de
um teste que falha, termina verde na verificação focada, é provada diante do usuário e vira um
commit. Na fronteira de cada fatia, para: é onde corrigir o rumo ainda é barato.

## Entrada

```text
$ARGUMENTS
```

- Um slug (ou trecho) escolhe a change; `tudo` libera as fatias restantes em sequência (ver
  [Ritmo](#ritmo)).
- `autonomo` no argumento → esta não é a skill certa: siga
  `${CLAUDE_PLUGIN_ROOT}/skills/implement-autonomo/SKILL.md` e nada daqui.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. Caminhos em `.claude/` são relativos ao **checkout principal**
(`<estado>`, ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`); os demais
(`docs/`, `CLAUDE.md`, código), a `<raiz>`.

---

## Passo 1 — Escolher a change e entrar na branch

Liste as changes como em *Listar changes* de `git.md`. Elegível = aberta, com
`Etapa 4 — Fatias: aprovada em …`.

- **Nenhuma elegível** → não comece. Diga qual etapa falta na change mais adiantada e indique o
  passo (`/discover`, `/design` ou `/plan`).
- **Com argumento** → a elegível cujo slug contém o trecho; se casar com uma não elegível, diga
  qual etapa falta.
- **Uma elegível** → use essa, dizendo qual. **Várias** → liste e pergunte.

Entre na branch da change (*Entrar na branch*, `git.md`) antes de tocar em qualquer arquivo.

**Bloqueio registrado**: se o `status.md` tem uma linha `Bloqueio: …` (deixada pelo modo
autônomo), mostre-a antes de tudo e trate o motivo com o usuário. Resolvido, apague a linha e siga.

**Trabalho guardado**: se `git -C <raiz> stash list` tem uma entrada `flow autonomo <slug>: …`
(sessão interrompida ou bloqueada), mostre-a e ofereça `git -C <raiz> stash pop` antes de começar
— é o trabalho incompleto da fatia. Com o pop feito, a retomada segue pelo `git status`.

**Retomada**: a primeira fatia do índice do `status.md` que não está `concluída`. Se ela está
`em andamento`, leia `git status --short`, `git log --oneline <principal>..HEAD` e as tarefas
marcadas na seção dela no `fatias.md` para saber o que já foi feito, e diga em uma linha de onde continua. Se todas as
fatias estão concluídas e a change não, siga para o [fechamento](fechamento.md).

## Passo 2 — Ler e executar o ciclo

Leia `${CLAUDE_PLUGIN_ROOT}/skills/implement/ciclo.md` e siga-o para a fatia atual: o que ler (só
o que a fatia precisa — o dossiê `fatias/<NN>.md` no lugar do program design), as regras de
contexto, e o ciclo de teste primeiro, código, verificação focada, anti-vazamento, prova e commit.

Depois do commit, a **parada**: resuma em até 5 linhas (o que foi feito, testes rodados e
resultado, prova) e pergunte: **"Sigo para a fatia N+1, ou corrigimos o rumo?"**

Era a última fatia → siga para o [fechamento](fechamento.md).

## Ritmo

- **Padrão**: uma fatia, depois a parada da fronteira.
- **Em sequência**: com `tudo` no argumento, ou se o usuário responder na parada algo como "segue
  até o fim", rode as fatias restantes uma após a outra — cada uma com o ciclo completo — e entre
  no fechamento ao final. A sequência **para sozinha** quando:
  - uma verificação falha e a correção exigiria mudar o plano;
  - aparece um desvio significativo ([Desvios](#desvios));
  - a prova de uma fatia não confere com o resultado esperado.
- **Contexto entre fatias**: a conversa acumula tudo o que as fatias anteriores leram e rodaram.
  Na parada, depois de uma fatia longa (ou a cada duas ou três fatias), sugira em uma linha:
  "`/clear` e `/implement` de novo retomam daqui com o contexto limpo — o estado está no
  `status.md`". Em sequência (`tudo`) com muitas fatias pela frente, diga que o modo autônomo
  (`/flow:autonomo`) faz o mesmo com uma sessão nova por fatia.

## Desvios

A classificação (pequeno ou significativo) está no `ciclo.md`. Diante de um desvio
**significativo**, explique, com alternativas e sua recomendação. Se o usuário concordar:

- erro de desenho → a Etapa 3 (ou 2) volta para "em andamento" e é corrigida pela skill `design`;
  se mudar o corte, a Etapa 4 também volta, pela `plan`;
- erro de produto → a Etapa 1 volta, pela `discover`;
- reaprovadas as etapas, a implementação continua da fatia onde parou.
