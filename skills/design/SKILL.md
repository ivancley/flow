---
name: design
description: Etapas 2 (Arquitetura) e 3 (Program Design) do flow — a partir da proposta aprovada e do código real, grava arquitetura.md e program-design.md na change em .claude/changes/<slug>/, com uma aprovação por etapa. Só roda sobre change com a Etapa 1 aprovada. Use quando o usuário pedir para desenhar, arquitetar ou detalhar a solução de uma change ("vamos para a arquitetura", "faz o design", "como vamos construir isso"), ou para retomar o design de uma change. Para ideia nova, sem change aprovada, use a skill discover.
argument-hint: [slug-da-change-opcional]
---

# Design — Etapas 2 e 3

Toda decisão técnica importante é tomada **antes** do código existir, onde mudar de ideia custa
uma frase. A Etapa 2 decide a forma da solução; a Etapa 3 expõe as decisões que seriam tomadas em
silêncio no meio da implementação — onde cada coisa mora, com que assinatura, provada por qual
teste. Não se escreve código de implementação nesta skill.

## Entrada

```text
$ARGUMENTS
```

`$ARGUMENTS` é opcional: o slug (ou um trecho dele) da change.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. Caminhos em `.claude/` são relativos ao **checkout principal**
(`<estado>`, ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`), o mesmo para todos
os worktrees; os demais (`docs/`, `CLAUDE.md`, código), a `<raiz>`.

| O quê | Onde |
|-------|------|
| Change | `.claude/changes/<slug>/` |
| Specs vivas | `.claude/specs/` |
| ADRs | `docs/adr/` |
| Arquitetura do projeto | `docs/arquitetura/` (só leitura nesta skill) |
| Configuração do flow | `.claude/flow.md` |

---

## Passo 1 — Escolher a change

Liste as changes como em *Listar changes* de `${CLAUDE_PLUGIN_ROOT}/comum/git.md`.
Escolhida a change, entre na branch dela (*Entrar na branch*, `git.md`) antes de ler ou gravar
qualquer artefato.

Elegível = change aberta (`status.md` sem `Estado: concluída`) com
`Etapa 1 — Produto: aprovada em …`.

- **Nenhuma elegível** → não comece. Diga que o design parte de uma proposta aprovada e indique
  `/discover`. Se o pedido trouxe uma ideia nova, a resposta é a mesma: a ideia passa primeiro
  pela descoberta.
- **Com argumento** → a elegível cujo slug contém o trecho. Se o trecho casar com uma change cuja
  Etapa 1 não está aprovada, diga isso e indique `/discover`.
- **Uma elegível** → use essa, dizendo qual.
- **Várias** → liste (`<slug> — <etapa atual>`) e pergunte qual.

**Retomada**: continue da primeira etapa não aprovada entre 2 e 3 (na trilha leve, só a 3). Se as
duas estão aprovadas, diga isso e indique `/plan`; só reabra uma etapa se o usuário pedir. Nunca
refaça etapa aprovada por conta própria.

## Passo 2 — Ler antes de desenhar

Nunca desenhe contra um código imaginado. Leia:

- A change inteira: `proposta.md`, `specs/`, `mockups/`, e o que já existir de `arquitetura.md`
  e `program-design.md`.
- `CLAUDE.md` da raiz e os das áreas que a mudança toca.
- `docs/arquitetura/` e `docs/adr/` — o que já está decidido não é redecidido.
- `.claude/specs/` das capacidades afetadas.
- O código que a mudança toca: os módulos, os padrões em uso, um exemplo parecido já construído.
  Tudo o que entra nesta conversa é reenviado a cada chamada até o fim dela, então **explore por
  subagente** (`Explore`, quando disponível): mande as perguntas ("como os módulos vizinhos
  registram rotas?", "quem consome este model?", "há um exemplo parecido?") e peça a resposta
  como `arquivo:linha` + resumo curto. Leia você mesmo, e por intervalo, só os trechos que o
  desenho vai citar ou alterar. Arquivo inteiro, só quando o desenho depende dele por inteiro.
- `.claude/flow.md` — a seção `## Seções do program design`.

## Quando perguntar

Esta skill não entrevista. Você decide e escreve; cada decisão traz a alternativa descartada e o
porquê, e as mais arriscadas vão para *Decisões em que tenho menos confiança*, para o usuário
desafiar na aprovação.

Pergunte **antes** de escrever — uma pergunta por vez, com alternativas rotuladas e sua
recomendação com o porquê — só quando a decisão:

- **muda produto aprovado** na Etapa 1 → é retrocesso: diga isso, e se o usuário concordar, a
  Etapa 1 volta para "em andamento" e a mudança passa pela `discover`;
- **traz custo ou dependência externa nova** — serviço pago, conta, biblioteca de peso;
- **não pode ser deduzida** do código, de `docs/arquitetura/` nem dos ADRs.

## Passo 3 — Etapa 2, Arquitetura (só trilha completa)

Grave `.claude/changes/<slug>/arquitetura.md`:

```markdown
# Arquitetura: <título>

## Contexto

<Em quais módulos existentes a mudança encaixa e como. O que já existe e é reaproveitado.>

## Decisões

### Dados
<Estruturas novas ou alteradas e as consultas que vão bater nelas.>

### Interfaces
<Rotas, comandos, eventos ou telas: o contrato de cada um e o propósito.>

### Fluxo
<A ordem das chamadas no caminho principal.>

### Externo
<Serviços de terceiros, webhooks, NOMES de variáveis de ambiente — nunca valores.>

Cada decisão: **<decisão>** — <porquê>. Descartado: <alternativa> — <motivo>.

## Mudanças na arquitetura do projeto

- `docs/arquitetura/<arquivo>.md` — <o que muda> (aplicado no fechamento da change)

## Riscos e trade-offs

- <risco> — <mitigação ou aceite>
```

Omita subseções que não se aplicam. *Mudanças na arquitetura do projeto* lista o que mudar; o
`docs/arquitetura/` **não** é editado nesta skill — a atualização acontece no fechamento, depois de
implementado. Se `docs/arquitetura/` não existe, liste os arquivos que deveriam ser criados.

Rode a [aprovação](#aprovação) da Etapa 2. Aprovada, siga direto para a Etapa 3.

## Passo 4 — Etapa 3, Program Design

Grave `.claude/changes/<slug>/program-design.md`:

```markdown
# Program Design: <título>

## Arquivos

| Arquivo | Novo/alterado | Por que mora aqui |
|---------|---------------|-------------------|

## Tipos e assinaturas

<Blocos de código com tipos e assinaturas — SEM corpo. Quem lê diz "certo" ou "errado" em segundos.>

## Pilha de chamadas

<Para cada fluxo principal: o que chama o quê, de cima para baixo.>

## Plano de testes

| Teste | Afirma | Cenário |
|-------|--------|---------|
| `<nome_do_teste>` | <o que ele prova> | `<capacidade>` › <cenário> |

<seções do projeto>

## Decisões em que tenho menos confiança

1. <decisão> — <por que pode estar errada; o que a confirmaria>
```

Regras:

- **Plano de testes**: todo cenário DADO/QUANDO/ENTÃO das `specs/` da change tem pelo menos um
  teste na tabela. Teste sem cenário é permitido (caminho de erro, contrato externo); cenário sem
  teste não.
- **Seções do projeto**: leia `## Seções do program design` em `.claude/flow.md`. Cada linha
  `- **<Nome>**: <o que deve conter>`:
  - com nome **igual** a uma seção genérica → substitui a genérica, na mesma posição;
  - com nome **novo** → entra antes de *Decisões em que tenho menos confiança*, na ordem do arquivo.
- *Decisões em que tenho menos confiança* é sempre a última e nunca fica vazia na trilha completa.

**Trilha leve**: a versão curta — *Arquivos*, *Tipos e assinaturas* só do que muda, *Plano de
testes* e as seções do projeto que a mudança tocar. *Pilha de chamadas* só se o fluxo mudar.

Rode a [aprovação](#aprovação) da Etapa 3.

## ADR técnico

Crie um ADR em `docs/adr/` quando uma decisão **técnica** vale além desta change, ou derruba um
ADR existente. Mesmas regras da skill `discover`:

- Se `docs/adr/` já tem ADRs, siga o formato, o idioma e a numeração deles; senão,
  `docs/adr/NNNN-<slug>.md` com *Status*, *Origem*, *Contexto*, *Decisão* e *Consequências*.
- Nasce `Status: proposto`; vira `aceito` com a aprovação da etapa que o criou. O ADR substituído
  só muda de status nessa hora.
- Cite o ADR na decisão correspondente do `arquitetura.md` ou do `program-design.md`.

## Aprovação

Em cada etapa:

1. Apresente no máximo 10 bullets com as decisões principais e o caminho do arquivo. Não cole o
   arquivo no chat. Na Etapa 3, inclua as decisões de menor confiança.
2. Pergunte exatamente: **"Aprova a Etapa N, ou o que deve mudar?"**
3. Aprovação é um sim claro. Qualquer outra coisa: ajuste o arquivo e pergunte de novo.
4. Aprovado:
   - `status.md`: `Etapa N — <nome>: aprovada em AAAA-MM-DD`.
   - ADRs criados nesta etapa: `proposto` → `aceito`; os que eles substituem mudam de status.
   - Commit dos ADRs tocados, se houver (*Commit na aprovação de etapa*, `git.md`).

**Retrocesso**: se a Etapa 3 mostrar que uma decisão da Etapa 2 estava errada, corrija o
`arquitetura.md`, volte a Etapa 2 para "em andamento" e reaprove antes de seguir. Se mostrar erro
de produto, é retrocesso para a Etapa 1 (ver [Quando perguntar](#quando-perguntar)).

## Próximo passo

Com a Etapa 3 aprovada, diga em uma linha: próxima é a Etapa 4, fatias — `/plan`. Não comece sem o
usuário pedir.

Acrescente: "Antes, vale um `/clear`: a arquitetura e o program design estão gravados, e o plano
lê os arquivos, não esta conversa — começar limpo gasta menos da sua janela de uso."

