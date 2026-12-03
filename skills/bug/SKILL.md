---
name: bug
description: Trilha de defeito do flow — reproduz o bug, coleta evidência de execução, separa sintoma de causa raiz e grava em .claude/changes/<slug>/ um diagnóstico e uma fatia de correção (teste de regressão + correção mínima) para aprovação; a correção roda pela skill implement. Use quando algo que existe não funciona como deveria ("não está funcionando", "deu erro", "quebrou", "bug em", "está retornando errado", "parou de funcionar"), ou para retomar a investigação de um defeito. Para funcionalidade nova ou mudança de comportamento, use a skill discover.
argument-hint: [relato-do-defeito-opcional]
---

# Bug — diagnóstico e correção cirúrgica

Um defeito corrigido pelo sintoma volta. Esta skill encontra a **causa raiz** a partir de
evidência real — não de teoria lida no código — e planeja a menor correção que a resolve, provada
por um teste que reproduz o bug. A correção em si roda pela skill `implement`, com o ciclo completo
de fatia e o fechamento.

## Entrada

```text
$ARGUMENTS
```

`$ARGUMENTS` (ou a mensagem que ativou a skill) é o relato do defeito; pode vir vazio.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. Caminhos em `.claude/` são relativos ao **checkout principal**
(`<estado>`, ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`); os demais
(`docs/`, `CLAUDE.md`, código), a `<raiz>`.

**Git**: a change de defeito tem a branch `fix/<slug>`. Regras de estado, branch e commit em
`git.md` — leia antes do Passo 1.

---

## Passo 1 — Defeito, abrir ou retomar

**É defeito?** Defeito = algo que existe e não se comporta como deveria (pela spec, pela
documentação ou pelo que funcionava antes). Pedido de funcionalidade nova ou de mudar um
comportamento que funciona como foi feito → não é desta skill: diga isso e indique `/discover`.

Liste as changes abertas como em *Listar changes* de `git.md`.

- **Sem relato** → mostre as abertas com `Trilha: defeito` (`<slug> — <etapa>`) e pergunte qual
  retomar, ou peça o relato.
- **Com relato** → compare com o *Sintoma* do `diagnostico.md` das abertas de defeito. Se uma
  tratar do mesmo defeito, pergunte se é para retomá-la. Senão, abra uma nova.

**Vários defeitos no mesmo relato**: separe-os e confirme a lista com o usuário ("Vejo N defeitos
distintos: … Investigo um de cada vez, cada um com sua change?"). Cada um vira uma change e uma
branch próprias; investigue um por vez, na ordem que o usuário escolher.

**Retomar**: entre na branch da change (*Entrar na branch*, `git.md`), leia a pasta inteira e
continue do ponto em que parou. Diagnóstico já aprovado → diga isso e indique `/implement`.

**Abrir**: o slug é seu — kebab-case, sem acento, até 5 palavras, descrevendo o sintoma, único
entre as changes e sem branch `fix/<slug>`. Confirme em uma linha:

```
Defeito: <sintoma em poucas palavras>. Change: `<slug>`. Sigo assim?
```

Confirmado, crie a branch como em *Criar a branch* de `git.md`, **com o prefixo `fix/`**, e crie
`.claude/changes/<slug>/status.md` ([modelo](#modelo-do-statusmd)).

## Passo 2 — Ler

- O relato inteiro, com mensagens de erro e prints que vierem nele.
- `CLAUDE.md` da raiz e os das áreas envolvidas.
- `.claude/specs/` da capacidade afetada — o comportamento esperado está descrito?
- `docs/adr/` e `docs/arquitetura/` da área.
- O código do caminho do sintoma, da entrada até onde ele aparece.

## Passo 3 — Reproduzir

Reproduza o defeito: o comando, a chamada ou os passos na tela que o fazem acontecer, e o que
aparece. Registre exatamente o que rodou e a saída.

Não conseguiu → registre o que tentou e por que não reproduziu, e pergunte o que falta (ver
[Quando perguntar](#quando-perguntar)).

## Passo 4 — Evidência de execução

**Antes de formular qualquer hipótese**, colete evidência real do sistema rodando. Não é opcional:
é o que evita corrigir o sintoma errado. Conforme o projeto:

- **Containers**: `docker ps` e `docker logs <container>` / `docker compose logs <serviço>` perto do
  momento da falha.
- **Log da aplicação**: o arquivo de log da convenção do projeto (`logs/`, configuração do
  framework), nas linhas próximas ao erro.
- **Serviço do sistema**: `journalctl -u <serviço>`.
- **CI**: o log da execução que falhou.
- **Teste**: a saída completa do teste que falha, com stack trace.

## Passo 5 — Causa raiz

Com a reprodução e a evidência, separe:

- **Sintoma** — o que quem usa vê.
- **Causa raiz** — o que está errado no código, e por que produz o sintoma. Falhas em cascata
  escondem a causa: uma tela travada pode vir de um erro de renderização, não do processamento.
  Siga a evidência até o primeiro ponto em que o comportamento diverge do esperado.

A causa raiz tem de explicar **toda** a evidência. Se sobra evidência sem explicação, a
investigação não terminou.

**Sem reprodução e sem evidência** → não proponha correção às cegas. Registre no `diagnostico.md`
o que foi tentado, as hipóteses e o que confirmaria cada uma, e peça ao usuário o que falta.

## Passo 6 — Correção e spec

**Correção**: a menor mudança que elimina a causa raiz. Nada de refatoração de passagem, melhoria
vizinha ou "já que estou aqui" — isso é outra change.

**Spec viva** da capacidade afetada:

- **Descreve o comportamento esperado** num cenário → o teste de regressão aponta para esse
  cenário; sem delta de spec.
- **Não descreve** → crie `specs/<capacidade>.md` na change com o cenário que faltava, como
  requisito *adicionado* ou *alterado*, no formato da skill `discover` (DEVE, DADO/QUANDO/ENTÃO).
- **Capacidade sem spec viva** → o delta com só esse cenário; a spec viva nasce dele no fechamento.

## Passo 7 — Escrever os artefatos

### `diagnostico.md`

```markdown
# Diagnóstico: <título>

## Sintoma

<Como foi relatado, nas palavras de quem relatou.>

## Esperado × real

- **Esperado**: <...> (fonte: <cenário da spec, documentação, comportamento anterior>)
- **Real**: <...>

## Reprodução

1. <passo>
2. <passo>

Resultado: <o que aparece>

## Evidência

<Comandos rodados e trechos relevantes da saída: log, stack trace, teste.>

## Causa raiz

<O que está errado no código e por que produz o sintoma. Se houver cascata: efeito visível ×
causa subjacente.>

## Correção

<A mudança mínima, e por que ela elimina a causa.>

Arquivos: `<arquivo>` — <o que muda>

## Riscos de regressão

- <o que mais usa esse código e pode ser afetado> — <como o teste ou a verificação cobre>
```

### `fatias.md`

No formato da skill `plan`, em geral com **uma** fatia:

- **Entrega**: o defeito deixa de acontecer, dito do ponto de vista de quem usa.
- **Cenários**: o cenário da spec viva ou do delta.
- **Testes**: o teste de regressão, que reproduz o defeito e falha antes da correção.
- **Tarefas**: escrever o teste de regressão; a correção, arquivo por arquivo, cada arquivo entre
  crases; e a linha `**Arquivos**: <N>` abaixo do título.
- **Prova**: a reprodução do Passo 3 rodada de novo, com o resultado agora correto.
- **Cobertura**: a tabela, com o cenário e o teste.

Mais de uma fatia só se a correção tiver partes que precisam ser provadas separadamente.

### `specs/<capacidade>.md`

Só quando o Passo 6 pede.

## Passo 8 — Aprovação

1. Apresente no máximo 10 bullets: sintoma, causa raiz, evidência que a sustenta, correção, riscos
   e se há delta de spec. Dê o caminho do `diagnostico.md`; não cole o arquivo.
2. Pergunte exatamente: **"Aprova o diagnóstico e a correção, ou o que deve mudar?"**
3. Aprovação é um sim claro. Qualquer outra coisa: ajuste e pergunte de novo. Se a causa raiz for
   contestada, volte à evidência (Passo 4) antes de reescrever.
4. Aprovado, no `status.md`: Etapas 1 e 4 `aprovada em AAAA-MM-DD`, e a seção `## Fatias` com o
   índice (`1. <entrega> — pendente`).

## Próximo passo

Diga em uma linha: a correção roda pela `implement` — `/implement`. Não comece sem o usuário pedir.
Se a investigação foi longa (muita leitura de código e de logs), acrescente que um `/clear` antes
gasta menos da janela de uso: o diagnóstico e a fatia estão gravados.

## Quando perguntar

Só quando falta algo que você não consegue obter: um passo de reprodução, um ambiente, um log,
um dado de exemplo, acesso a um serviço. Uma pergunta por vez, com o que você já tentou e sua
recomendação. Não pergunte o que o código, os logs ou a spec respondem.

## Modelo do status.md

```markdown
# Status: <título>

Estado: aberta
Trilha: defeito
Branch: fix/<slug>

- Etapa 1 — Diagnóstico: em andamento
- Etapa 2 — Arquitetura: não se aplica
- Etapa 3 — Program Design: não se aplica
- Etapa 4 — Fatias: em andamento

## Fatias

<preenchido na aprovação>
```
