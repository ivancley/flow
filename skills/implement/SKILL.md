---
name: implement
description: Implementação do flow — constrói a change aprovada uma fatia vertical por vez (teste primeiro, verificação focada, prova, commit, parada) e, depois da última, faz o fechamento (validação final, simplificação, revisão, PRs ou merge, promoção das specs). Só roda sobre change com a Etapa 4 aprovada. Use quando o usuário pedir para implementar, construir ou codar uma change planejada ("vamos implementar", "começa a fatia 1", "segue para a próxima fatia", "segue até o fim"), ou para retomar uma implementação. Sem plano aprovado, use discover, design ou plan.
argument-hint: [slug-da-change-opcional] [tudo | autonomo]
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
  [Ritmo](#ritmo)); `autonomo` é o [modo autônomo](#modo-autônomo), usado pelo script da skill
  `autonomo` — não é para uso em conversa.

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

**Retomada**: a primeira fatia do índice do `status.md` que não está `concluída`. Se ela está
`em andamento`, leia `git status`, `git log <principal>..HEAD` e as tarefas marcadas no
`fatias.md` para saber o que já foi feito, e diga em uma linha de onde continua. Se todas as
fatias estão concluídas e a change não, siga para o [fechamento](fechamento.md).

## Passo 2 — Ler

- A change inteira: `proposta.md`, `specs/`, `arquitetura.md`, `program-design.md`, `fatias.md`.
- `.claude/flow.md` — seções `## Qualidade`, `## Entrega`, `## Revisores` e, se houver,
  `## Containers`.
- Os `CLAUDE.md` e o código das áreas que a fatia toca.

## Ritmo

- **Padrão**: uma fatia, depois a parada da fronteira.
- **Em sequência**: com `tudo` no argumento, ou se o usuário responder na parada algo como "segue
  até o fim", rode as fatias restantes uma após a outra — cada uma com o ciclo completo — e entre
  no fechamento ao final. A sequência **para sozinha** quando:
  - uma verificação falha e a correção exigiria mudar o plano;
  - aparece um desvio significativo ([Desvios](#desvios));
  - a prova de uma fatia não confere com o resultado esperado.

## Modo autônomo

Com `autonomo` no argumento, a skill roda sem ninguém para responder — numa sessão aberta pelo
script `autonomo.sh`, que chama uma sessão nova por fatia. Muda o seguinte:

- **Change**: só a do slug do argumento. Não elegível, ou com `Bloqueio:` já registrado → termine
  sem fazer nada.
- **Uma fatia só**: a primeira não concluída, com o [ciclo completo](#ciclo-de-uma-fatia) (teste
  primeiro, verificação focada, anti-vazamento, prova, commit). Depois do commit e do `status.md`
  atualizado, **termine** — sem a pergunta da parada.
- **Nunca pergunte.** Onde a skill pararia para perguntar, registre o bloqueio e termine:
  - desvio significativo ([Desvios](#desvios));
  - verificação que falha e cuja correção exigiria mudar o plano;
  - prova que não confere com o resultado esperado;
  - qualquer coisa que pediria decisão ou acesso do usuário.

  Bloqueio = acrescente ao `status.md`, logo abaixo de `Branch:`, a linha
  `Bloqueio: <motivo em uma frase> (AAAA-MM-DD)`, e no `fatias.md`, na fatia, uma nota com o
  detalhe (o que tentou, a saída que falhou). Não commite trabalho incompleto: guarde-o com
  `git -C <raiz> stash push -u -m "flow autonomo <slug>: <motivo>"` e cite o stash na nota — a
  árvore precisa ficar limpa para o script seguir para a próxima change.
- **Nunca entre no fechamento**, mesmo que a fatia feita seja a última: ele pede confirmações.
- Nunca faça push, nunca abra PR, nunca mude de branch.

## Ciclo de uma fatia

No início, marque a fatia `em andamento` no índice do `status.md`. Com `## Containers` no
`flow.md`, suba os containers da fatia: *Subir para uma fatia* de
`${CLAUDE_PLUGIN_ROOT}/skills/containers/SKILL.md`.

### 1. Teste primeiro

Escreva os testes listados em **Testes** da fatia (nomes e afirmações do *Plano de testes* do
`program-design.md`) e rode-os. Eles **devem falhar** — e pelo motivo certo (comportamento
ausente, não erro de import ou de sintaxe). Teste que passa contra o código anterior não prova
nada: reescreva-o. Fatia sem testes listados (tracer bullet, por exemplo) pula este passo.

### 2. Código

Faça as **Tarefas** da fatia, marcando `- [x]` no `fatias.md` conforme conclui. Escreva o código
[como se o plano não existisse](#código-independente-do-processo).

### 3. Verificação focada

Com os comandos de `## Qualidade` do `flow.md`. `{arquivos}` = os arquivos alterados na fatia
(`git diff --name-only` + novos não rastreados, sem `.claude/`); um comando sem `{arquivos}` roda
como está; um comando em branco não roda.

1. **Testes da fatia** — o comando *Testes* com os arquivos de teste da fatia como argumento.
2. **Testes afetados** —
   - com *Testes relacionados* preenchido: rode-o;
   - sem ele: busque os arquivos de teste que importam ou chamam os módulos e as funções
     alterados (`grep` pelos nomes de módulo e de função pública alterada) e rode-os com o comando
     *Testes*.
3. **Typecheck** e **Lint**.

Teste que falha por erro de conexão com um serviço do compose → antes de tratar como falha, siga
*Serviço parado no meio de um teste* da skill `containers` (sobe o serviço e roda de novo uma vez).

Tudo verde para seguir. Falhou → corrija e rode de novo. **Nunca** pule, comente, marque como
ignorado ou afrouxe um teste ou uma regra de lint para ficar verde. **Nunca** rode a suíte
completa numa fatia.

### 4. Anti-vazamento

```bash
git -C <raiz> diff HEAD | grep -inE '\b(fase|fatia|etapa) [0-9]|US-[0-9]+|conforme (o plano|solicitado|discutido)|program design|\.claude/changes'
```

Qualquer ocorrência bloqueia o commit: reescreva o comentário, nome ou texto em linguagem de
domínio. O regex é a rede mecânica; a regra é o [princípio](#código-independente-do-processo).

### 5. Prova

Execute a **Prova** da fatia e mostre ao usuário a **saída real** — o comando e o que ele
devolveu, ou os passos na tela e o que apareceu. Compare com o resultado esperado escrito no
`fatias.md`. Não confere → a fatia não fecha: investigue e corrija, ou trate como desvio.

### 6. Commit e parada

1. Commite só os arquivos da fatia (código e testes; nunca nada de `<estado>`):
   ```bash
   git -C <raiz> add -- <arquivos>
   git -C <raiz> commit -m "<tipo>(<slug>): <entrega em linguagem de domínio>" -- <arquivos>
   ```
   `<tipo>` = `fix` na trilha de defeito, `feat` nas demais. Sem número de fatia, sem emoji. Um commit por fatia — é a unidade do corte em PRs.
2. `status.md`: a fatia vira `concluída em AAAA-MM-DD`.
3. Com `## Containers` no `flow.md`, grave a *Anotação da fatia* (skill `containers`) no
   `fatias.md`.
4. Resuma em até 5 linhas (o que foi feito, testes rodados e resultado, prova) e pergunte:
   **"Sigo para a fatia N+1, ou corrigimos o rumo?"**

Era a última fatia → siga para o [fechamento](fechamento.md).

## Desvios

- **Pequeno** — outro nome de arquivo, uma função auxiliar a mais, outra ordem de tarefas: siga e
  registre uma nota curta na fatia, no `fatias.md` (`> Desvio: <o que mudou> — <porquê>`).
- **Significativo** — outra abordagem, dependência nova, assinatura do program design que muda,
  tarefa inviável, cenário que não dá para cumprir como está escrito: **pare**. Explique, com
  alternativas e sua recomendação. Se o usuário concordar:
  - erro de desenho → a Etapa 3 (ou 2) volta para "em andamento" e é corrigida pela skill
    `design`; se mudar o corte, a Etapa 4 também volta, pela `plan`;
  - erro de produto → a Etapa 1 volta, pela `discover`;
  - reaprovadas as etapas, a implementação continua da fatia onde parou.

## Código independente do processo

Quem vai ler o código nunca viu a proposta, as fatias nem o program design. Comentários explicam
restrições do domínio ("CPF precisa de dígito verificador"), nunca a jornada ("ajuste conforme
discutido"). Vale para nomes de arquivo, variáveis, funções, mensagens de commit e texto de PR.
