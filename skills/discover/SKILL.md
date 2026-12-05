---
name: discover
description: Etapa 1 do flow (Produto) — entrevista quem pediu, uma pergunta por vez, até não sobrar ambiguidade, e grava a change em .claude/changes/<slug>/ (status, proposta, specs com cenários, mockups) para aprovação. Sem tecnologia. Use quando o usuário quiser criar, implementar ou mudar uma funcionalidade ("quero implementar", "preciso de uma feature", "nova funcionalidade", "adicionar", "mudar o comportamento de"), pedir para refinar ou questionar uma ideia ("me grelha", "refina isso"), ou retomar uma change aberta. Não use para defeito ("não está funcionando", "bug" — use a skill bug) nem para ajuste trivial de uma linha.
argument-hint: [descrição-da-ideia-opcional]
---

# Discover — Etapa 1, Produto

Pedido vago que vira código direto é o retrabalho mais caro que existe: a entrega pronta, testada,
que resolve o problema errado. Esta etapa troca a suposição por entrevista e só termina quando quem
pediu e o agente descrevem a mesma coisa — e quem pediu aprova.

**Proibido nesta etapa:** banco, schema, endpoint, framework, nome de arquivo de código, arquitetura.
O que aparecer de tecnologia vai para a seção *Para a arquitetura* da proposta, e a conversa segue.

## Entrada

```text
$ARGUMENTS
```

`$ARGUMENTS` (ou a mensagem que ativou a skill) é a descrição da ideia; pode vir vazia.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. Caminhos em `.claude/` são relativos ao **checkout principal**
(`<estado>`, ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`), o mesmo para todos
os worktrees; os demais (`docs/`, `CLAUDE.md`, código), a `<raiz>`.

| O quê | Onde |
|-------|------|
| Changes | `.claude/changes/<slug>/` |
| Specs vivas | `.claude/specs/<capacidade>.md` |
| ADRs | `docs/adr/` |
| Arquitetura do projeto | `docs/arquitetura/` (só leitura nesta etapa) |
| Configuração do flow | `.claude/flow.md` |

Pastas só são criadas quando há algo a gravar nelas.

**Git**: cada change tem a branch `feat/<slug>`, onde vão os ADRs e, depois, o código. Os artefatos
em `.claude/` são estado local e nunca são commitados pelo flow. As regras de estado, branch e
commit estão em `${CLAUDE_PLUGIN_ROOT}/comum/git.md` — leia antes do Passo 1.

---

## Passo 1 — Abrir ou retomar a change

Liste as changes abertas como em *Listar changes* de `git.md`.

- **Sem descrição** → mostre as abertas, uma por linha (`<slug> — <etapa atual>`), e pergunte qual
  retomar ou se é para abrir uma nova. Sem nenhuma aberta, peça a descrição da ideia.
- **Com descrição** → compare com o título e o *Problema* da `proposta.md` de cada change aberta.
  Se uma tratar do mesmo assunto, pergunte: "Já existe `<slug>` (<etapa>). Retomo essa ou abro uma
  nova?". Se nenhuma, abra uma nova.

**Retomar**: entre na branch da change (*Entrar na branch*, `git.md`), leia a pasta inteira e continue da primeira etapa não aprovada. Se a Etapa 1
já está aprovada, diga isso e sugira o próximo passo (Passo 7); só reabra a etapa se o usuário pedir.
Nunca refaça etapa aprovada por conta própria.

**Abrir**: o slug é seu — kebab-case, sem acento, até 5 palavras, único entre as changes listadas e sem branch `feat/<slug>` existente.
Não crie arquivo ainda; o slug é confirmado junto com a classificação do Passo 2.

## Passo 2 — Classificar a trilha

Antes de ler qualquer coisa a fundo, classifique pelo pedido:

- **Defeito** — algo que existe e não funciona como deveria. Não é desta skill: diga isso e indique
  `/bug`.
- **Leve** — ajusta comportamento existente, **sem** capacidade, tela, endpoint ou tabela nova.
- **Completa** — o resto.

Diga em uma linha, com o slug, e espere a confirmação:

```
Parece <leve | completa>: <motivo em poucas palavras>. Change: `<slug>`. Sigo assim?
```

Confirmado, crie a branch (*Criar a branch*, `git.md`) e `.claude/changes/<slug>/status.md` ([modelo](#modelo-do-statusmd)) com a Etapa 1
"em andamento" — na trilha leve, a Etapa 2 já nasce "não se aplica". Se a entrevista mostrar depois que a tarefa é maior do que a trilha leve, **suba
para a completa**, avise em uma linha e atualize o `status.md` (trilha e Etapa 2 → pendente).

## Passo 3 — Ler antes de perguntar

**Nunca pergunte o que os documentos já respondem.** Leia:

- `CLAUDE.md` da raiz e os das áreas que a ideia toca (vocabulário, papéis, regras).
- `.claude/flow.md` — a seção `## Eixos da entrevista`.
- `.claude/specs/` — a capacidade já existe, inteira ou em parte?
- `docs/adr/` — alguma decisão já fecha a questão?
- `docs/arquitetura/` — só para não perguntar o que já está decidido; não comece a desenhar.
- O código, quando a ideia mexe em algo que existe — para entender o comportamento atual, não
  para propor solução. Pergunte a um subagente (`Explore`, quando disponível) como a coisa se
  comporta hoje e fique só com a resposta; não leia arquivos inteiros nesta conversa.

Diga em até três linhas o que entendeu e o que já está decidido por esses documentos (citando a
fonte). Só então comece a entrevista.

## Passo 4 — Entrevista

Siga [entrevista.md](entrevista.md). Na trilha leve, só os eixos **Problema**, **Quem** e **Fora**
(mais os do projeto que o pedido tocar). Na completa, todos.

A entrevista termina com o resumo e um sim claro a "É isso? O que ficou errado?".

## Passo 5 — Escrever os artefatos

Com a entrevista fechada, grave em `.claude/changes/<slug>/`:

### `proposta.md`

```markdown
# Proposta: <título>

Trilha: <leve | completa>

## Problema

<Nas palavras de quem sofre o problema. O que a pessoa faz hoje no lugar disso.>

## Sucesso

<O número do negócio e como se mede.> (só completa)

## Anúncio

<3 a 6 frases apresentando a mudança a quem vai usar, como um post de novidade. Se não sai,
a mudança ainda não está clara.>

## Decisões

| Eixo | Decisão | Por quê |
|------|---------|---------|
| Quem | <...> | <...> |

## Capacidades

- `<capacidade>` — nova | alterada — [spec](specs/<capacidade>.md)

## Impacto

<Telas, fluxos e papéis afetados, na perspectiva de quem usa.>

## Fora de escopo

- <item> — <motivo>

## Perguntas em aberto

- <pergunta> — <quem responde> — <o que bloqueia>

## Para a arquitetura

- <o que apareceu de tecnologia e fica para a Etapa 2>

## ADRs

- `docs/adr/<arquivo>.md` — NNNN, <título> — criado | substituído
```

Omita as seções vazias, exceto *Problema*, *Decisões* e *Fora de escopo*.

### `specs/<capacidade>.md`

Um arquivo por capacidade nova ou alterada. Na trilha leve, só se algum comportamento observável
mudar. Formato:

```markdown
# Spec: <capacidade>

## Requisitos adicionados

### Requisito: <nome>

O sistema DEVE <comportamento observável>.

#### Cenário: <nome>

- **DADO** <contexto>
- **QUANDO** <ação>
- **ENTÃO** <resultado>

## Requisitos alterados

### Requisito: <nome exato do requisito na spec viva>

<O requisito inteiro como fica depois da mudança, com todos os cenários — não só o trecho novo.>

## Requisitos removidos

### Requisito: <nome exato na spec viva>

Motivo: <por que sai>.
```

Regras:

- Omita as seções de tipo vazias. Capacidade nova só tem *adicionados*.
- Todo requisito tem a palavra **DEVE** e pelo menos um cenário.
- Cenário descreve o que quem usa vê e faz. Sem tecnologia: nada de tabela, endpoint ou classe.
- Cada borda e erro decidido na entrevista vira cenário.
- *Alterados* e *removidos* usam o nome exato do requisito em `.claude/specs/<capacidade>.md`; se
  o nome não existir lá, é *adicionado*.
- A spec viva não é tocada nesta etapa — a promoção acontece no fechamento da change.

### `mockups/` (sempre que a change muda o que se vê)

Obrigatório, **nas duas trilhas**, quando a change cria uma tela ou muda o layout de uma que
existe: componente novo, campo, botão, coluna, estado, mensagem, ordem ou agrupamento do que
aparece. Mudança só de regra, de dado ou de texto que não mexe no layout não tem mockup.

É a visão preliminar do que vai ser construído: quem aprova a Etapa 1 vê a tela antes de existir
código, e as etapas seguintes usam o mockup como referência (o `plan` cita as seções dele no
dossiê de cada fatia; a prova da fatia compara a tela construída com elas).

Um arquivo por tela, numerado na ordem em que a pessoa passa por elas:
`mockups/01-<tela>.html`, `mockups/02-<tela>.html`.

```html
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Mockup — <tela></title>
<!-- Mockup descartável (Etapa 1). O visual real segue o que o projeto já usa. -->
<style>/* CSS próprio e simples, tudo aqui dentro */</style>
</head>
<body>
<h1><nome da tela, com um dado de exemplo></h1>

<h2>1. <estado ou momento, em palavras de quem usa></h2>
<p class="cenario">Cenário: <capacidade> › <nome do cenário na spec></p>
<section class="quadro">…a tela nesse estado…</section>

<h2>2. <próximo estado></h2>
…
</body>
</html>
```

- **Uma seção numerada (`<h2>N. …`) por estado ou momento** que a entrevista decidiu: o estado
  normal, o vazio, o erro, o só-leitura, o diálogo de confirmação, o painel que abre, a linha
  dessa tela numa lista de outra. Todos na mesma página, um embaixo do outro — sem clique nem
  JavaScript para chegar neles.
- **Cada seção diz que cenário ilustra** (a linha `Cenário:`), com o nome exato do cenário nas
  `specs/` da change. Cenário que muda o que se vê e não tem seção, ou seção sem cenário, é
  sinal de spec ou mockup incompleto: corrija antes da aprovação.
- **HTML puro e autossuficiente**: sem framework, sem CDN, sem imagem externa, sem fonte externa.
  Abre com dois cliques, sem servidor.
- **Dados de exemplo plausíveis**, no vocabulário do projeto (nomes, papéis e rótulos reais do
  domínio), incluindo o caso feio que a entrevista levantou (nome longo, lista grande, item
  inativo).
- **Visual simples e neutro.** Não leia o design system nem os estilos do projeto para imitá-los:
  custa contexto e faz o descartável parecer definitivo. O mockup decide **o que** aparece e
  **onde**; o acabamento é da implementação.
- **Curto**: até ~150 linhas por arquivo. Tela com estados demais para isso é mais de uma tela.

**Abrir no navegador.** Gravado (ou alterado) o mockup, abra cada arquivo, com caminho absoluto:

```bash
( open "<arquivo>" || xdg-open "<arquivo>" || wslview "<arquivo>" ) >/dev/null 2>&1 \
  && echo "ABRIU" || echo "NAO_ABRIU"
```

- `ABRIU` → diga em uma linha: `Mockup aberto no navegador: <arquivo>`.
- `NAO_ABRIU` (sandbox, sessão remota, sem navegador) → **não siga calado**. Sinalize, em bloco
  próprio e antes de qualquer outra coisa da mensagem:

  ```
  ⚠️  Não consegui abrir o mockup no navegador. Abra você antes de aprovar:
      open "<caminho absoluto>"
      file://<caminho absoluto>
  ```

  Uma entrada por arquivo. Não tente de novo por outro meio nem trate como erro da etapa.

Itere até o usuário dizer que é isso: ajuste o arquivo, abra de novo, e leve para as `specs/` e
para a `proposta.md` toda decisão que o mockup revelar (um estado esquecido vira cenário).

### ADR (quando couber)

Crie um ADR em `docs/adr/` quando uma decisão de **produto ou domínio** vale além desta change, ou
quando uma resposta **derruba um ADR existente**. Decisão técnica não vira ADR nesta etapa.

- Se `docs/adr/` já tem ADRs, siga o formato, o idioma e a numeração deles.
- Se está vazia ou não existe, use `docs/adr/NNNN-<slug>.md` (número sequencial com 4 dígitos):

```markdown
# NNNN — <título>

Status: proposto
Origem: change `<slug>`

## Contexto

<O problema e as forças em jogo.>

## Decisão

<O que foi decidido, em uma ou duas frases.>

## Consequências

<O que fica mais fácil, o que fica mais difícil, o que passa a ser proibido.>
```

ADR que derruba outro: o antigo ganha `Status: substituído por NNNN` (no formato do projeto) — mas
só quando a Etapa 1 for aprovada; até lá, o novo fica como *proposto* e cita o que pretende substituir.

## Passo 6 — Aprovação

1. Apresente no máximo 10 bullets com as decisões principais e o caminho da `proposta.md`. Não
   cole os arquivos no chat. Com mudança de layout, liste os mockups (`mockups/01-<tela>.html —
   <N> estados`) e diga se cada um abriu no navegador; para o que não abriu, repita o aviso
   `⚠️  Não consegui abrir…` com o caminho. Change que muda layout e não tem mockup **não** vai
   para aprovação: gere-o antes.
2. Se houver pergunta em aberto que bloqueia a proposta, diga qual e **não** peça aprovação: ela
   precisa de resposta antes.
3. Pergunte exatamente: **"Aprova a Etapa 1, ou o que deve mudar?"**
4. Aprovação é um sim claro. Qualquer outra coisa: ajuste os arquivos e pergunte de novo.
5. Aprovado:
   - `status.md`: `Etapa 1 — Produto: aprovada em AAAA-MM-DD`.
   - ADRs criados nesta change: `proposto` → `aceito`; os que eles substituem ganham o status de
     substituído.
   - Commit dos ADRs tocados, se houver (*Commit na aprovação de etapa*, `git.md`).

**Retrocesso**: se uma etapa posterior mostrar que uma decisão de produto estava errada, a Etapa 1
volta para "em andamento", os arquivos são corrigidos e ela é reaprovada por este mesmo passo.

## Passo 7 — Próximo passo

Depois da aprovação, diga em uma linha o que vem a seguir:

- **Completa** → Etapas 2 e 3, arquitetura e program design: `/design`.
- **Leve** → Etapa 3, program design curto: `/design`.

Não comece a próxima etapa sem o usuário pedir.

Acrescente: "Antes, vale um `/clear`: a proposta e as specs estão gravadas, e o desenho não precisa
da entrevista em contexto — começar limpo gasta menos da sua janela de uso."

---

## Modelo do status.md

```markdown
# Status: <título>

Estado: aberta
Trilha: <leve | completa>
Branch: feat/<slug>

- Etapa 1 — Produto: em andamento
- Etapa 2 — Arquitetura: pendente
- Etapa 3 — Program Design: pendente
- Etapa 4 — Fatias: pendente

## Fatias

<preenchido na Etapa 4>
```

Valores de etapa: `pendente`, `em andamento`, `aprovada em AAAA-MM-DD`, `não se aplica` (Etapa 2
na trilha leve). O `status.md` guarda só
estado: decisão vai para a `proposta.md` ou para um ADR.
