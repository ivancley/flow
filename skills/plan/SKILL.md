---
name: plan
description: Etapa 4 do flow (Fatias) — corta a change aprovada em fatias verticais, cada uma com entrega, cenários, testes, tarefas e prova, e grava fatias.md e um dossiê por fatia em .claude/changes/<slug>/ para aprovação. Só roda sobre change com as Etapas 1 a 3 aprovadas. Use quando o usuário pedir para planejar, fatiar ou quebrar a implementação de uma change em partes ("vamos planejar", "faz o plano", "quebra em fatias"), ou para retomar o plano de uma change. Para ideia nova use a skill discover; para desenho técnico, a design.
argument-hint: [slug-da-change-opcional]
---

# Plan — Etapa 4, Fatias

A implementação anda em **fatias verticais**: cada uma atravessa todas as camadas que precisa e
termina num estado que roda, é testado e pode ser mostrado. Nada de construção horizontal — todo o
banco, depois toda a API, depois toda a tela, sem nada testável até o fim. Esta skill decide as
fatias, em ordem; não escreve código.

## Entrada

```text
$ARGUMENTS
```

`$ARGUMENTS` é opcional: o slug (ou um trecho dele) da change.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. Caminhos em `.claude/` são relativos ao **checkout principal**
(`<estado>`, ver *Onde mora o estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`), o mesmo para todos
os worktrees; os demais (`docs/`, `CLAUDE.md`, código), a `<raiz>`.

---

## Passo 1 — Escolher a change

Liste as changes como em *Listar changes* de `${CLAUDE_PLUGIN_ROOT}/comum/git.md`.
Escolhida a change, entre na branch dela (*Entrar na branch*, `git.md`) antes de ler ou gravar
qualquer artefato.

Elegível = change aberta (`status.md` sem `Estado: concluída`) com a Etapa 3 aprovada e a Etapa 2
aprovada ou `não se aplica`.

- **Nenhuma elegível** → não comece. Diga qual etapa falta na change mais adiantada e indique o
  passo: Etapa 1 → `/discover`; Etapa 2 ou 3 → `/design`. Sem nenhuma change, indique `/discover`.
- **Com argumento** → a elegível cujo slug contém o trecho; se casar com uma não elegível, diga
  qual etapa falta e indique o passo.
- **Uma elegível** → use essa, dizendo qual.
- **Várias** → liste (`<slug> — <etapa atual>`) e pergunte qual.

**Retomada**: se a Etapa 4 já está aprovada, diga isso e indique `/implement`; só reabra se o
usuário pedir. Se está em andamento, continue do `fatias.md` existente.

## Passo 2 — Ler

- A change inteira, com atenção a `specs/` (os cenários) e `program-design.md` (arquivos,
  assinaturas, plano de testes, seções do projeto).
- O código que a mudança toca — para ordenar as fatias pelo que já existe e pelo que depende do
  quê, e para preencher os *Pontos de integração* dos dossiês (Passo 4). Não leia arquivos
  inteiros para isso: as perguntas de localização ("onde X é registrado?", "quem chama Y?", "qual
  o padrão dos vizinhos?") vão para um subagente (`Explore`, quando disponível), pedindo a
  resposta como `arquivo:linha` + uma frase; o que um `grep -n` resolve, resolva com `grep -n`.

## Passo 3 — Cortar as fatias

### Ordem na trilha completa

1. **Fatia 1 — tracer bullet**: liga as pontas com o mínimo — dado fixo, resposta simulada,
   tela stub — mas roda de ponta a ponta e quem usa vê. Faz quase nada.
2. **Fatia 2 — caminho feliz**: troca o simulado pela lógica real do caminho principal.
3. **Fatia 3 em diante**: uma capacidade por fatia — regra de negócio, caminho de erro, borda,
   polimento —, cada uma terminando testável.

### Trilha leve

Sem tracer bullet obrigatório: a mudança mexe no que já está ligado. **Uma fatia só é permitida.**
Se houver mais de uma, cada uma continua vertical e testável.

### Regras de corte

- Toda fatia termina num estado que roda e tem prova.
- Uma fatia deve ser revisável de uma vez. Se cobre mais de uma capacidade, divida.
- **Proibido**: fatia que é só uma camada (só banco, só API, só tela), fatia que só prepara a próxima
  sem nada demonstrável.
- **Cobertura**: cada cenário das `specs/` da change e cada teste do *Plano de testes* do
  `program-design.md` cai em **exatamente uma** fatia.
- **Tamanho**: uma fatia precisa caber numa sessão do Claude Code com folga. A medida é o número
  de **arquivos de código tocados**, contando os de teste: no máximo **~12 a 15** por fatia.
  Número de tarefas não mede tamanho — uma tarefa que remove um módulo ou cria vários arquivos
  conta cada arquivo. Passou do teto → divida.
- **Remover e criar são duas fatias.** Se a change substitui algo que já existe, a remoção pode
  ser uma **fatia de remoção** própria: ela é demonstrável (o menu, a rota ou o comando somem, e os
  testes do resto continuam verdes) e não conta como "fatia que só prepara a próxima". Um arquivo
  apagado conta como tocado.
- **Migração por fatia.** Não concentre o esquema da change inteira na fatia 1. Cada fatia cria a
  migração do que ela usa; numa branch ainda não mergeada, reescrever a migração antes do merge
  também é seguro. Concentrar infla a primeira fatia e obriga a ler e escrever tudo de uma vez.

**Retrocesso**: se o fatiamento mostrar erro no program design — um arquivo que falta, um teste
que não cabe em fatia nenhuma, uma assinatura que não fecha —, pare. Diga o que está errado; a
Etapa 3 volta para "em andamento" no `status.md` e é corrigida e reaprovada pela skill `design`
antes de o plano seguir.

## Passo 4 — Escrever `fatias.md`

Grave `.claude/changes/<slug>/fatias.md`:

```markdown
# Fatias: <título>

## Fatia 1 — <nome curto>

**Arquivos**: <N>

**Entrega**: <o que quem usa vê ou consegue fazer ao fim desta fatia, em uma linha>

**Cenários**:
- `<capacidade>` › <cenário>

**Testes**:
- `<nome_do_teste>`

**Tarefas**:
- [ ] <tarefa> — `<arquivo>`

**Prova**: <como demonstrar: comando, chamada ou tela + passos, e o resultado esperado>

**Modelo**: <só em fatia mecânica; ver abaixo>

## Fatia 2 — <nome curto>

...

## Cobertura

| Cenário | Fatia |
|---------|-------|
| `<capacidade>` › <cenário> | 2 |

| Teste | Fatia |
|-------|-------|
| `<nome_do_teste>` | 2 |
```

- **Tarefas**: de 3 a 8 por fatia, citando **cada** arquivo que a tarefa toca entre crases
  (`` `caminho/do/arquivo` ``), do *Arquivos* do program design. Uma tarefa que toca vários
  arquivos cita todos — a contagem de arquivos da fatia (e a estimativa do modo autônomo) sai
  dessas citações. Escrever os testes da fatia é uma tarefa.
- **Arquivos**: logo abaixo do título de cada fatia, a linha `**Arquivos**: <N>` com o total de
  arquivos distintos citados nas tarefas dela.
- **Modelo** (opcional): só em fatia **mecânica** — remoção, renomeação, troca repetitiva, sem
  regra de negócio nova —, com um modelo mais barato (`**Modelo**: sonnet`). O modo autônomo usa
  esse modelo na sessão da fatia; sem a linha, usa o modelo da fila. Na dúvida, não ponha.
- **Cenários** e **Testes** podem ficar vazios numa fatia (o tracer bullet costuma não fechar
  cenário), mas a fatia nunca fica sem **Prova**.
- A **Cobertura** lista todos os cenários e todos os testes da change. Antes de pedir aprovação,
  confira: nenhum cenário ou teste sem fatia, nenhum em duas fatias. Sobra ou duplicata impede a
  aprovação — corrija o corte.
- O plano não fala em PR: o corte em PRs é feito no fim da implementação, pelo diff real.

### Dossiê de cada fatia

Para cada fatia, grave também `.claude/changes/<slug>/fatias/<NN>.md` (`01.md`, `02.md`, …): **tudo
o que a sessão que vai implementar a fatia precisa saber, e nada mais**. Você já tem a change
inteira em contexto; a sessão da fatia começa do zero, e cada documento que ela abrir é pago em
todas as chamadas dela. Com o dossiê, ela não abre `program-design.md`, `arquitetura.md`,
`proposta.md` nem `specs/`.

```markdown
# Dossiê — Fatia <N>: <nome curto>

## Assinaturas
<copiadas de *Tipos e assinaturas* do program design: só as que a fatia cria, altera ou chama>

## Testes
<as linhas do *Plano de testes* dos testes da fatia: nome, arquivo, o que afirma>

## Cenários
<o texto dos cenários das specs que a fatia fecha, copiado>

## Decisões que valem aqui
<da arquitetura, da proposta e dos ADRs: só as que mudam como esta fatia é escrita, uma linha cada>

## Pontos de integração
- `<arquivo>:<linha>` — <o que há ali e o que a fatia faz: registrar a rota, acrescentar o item…>
- padrão a seguir: `<arquivo vizinho>:<linhas>` — <o que copiar dele>

## Tela
- `mockups/01-<tela>.html`, seções <2 e 3> (linhas <55–84>) — <o que a fatia constrói delas>

## Fora desta fatia
<o que parece caber aqui mas é de outra fatia, para a sessão não se adiantar>
```

- **Copie, não aponte**: "ver program design" obriga a sessão a abrir o arquivo. O dossiê é
  autossuficiente.
- **Sem repetir** a seção da fatia no `fatias.md` (entrega, tarefas, prova): a sessão lê as duas.
- **Curto**: até ~120 linhas. Passou disso, ou a fatia é grande demais, ou o dossiê traz o que ela
  não usa.
- Os *Pontos de integração* saem do código real (Passo 2), com `arquivo:linha` conferido — é o que
  poupa a sessão de sair lendo arquivos para descobrir onde encaixar.
- **Tela**: só em fatia que constrói ou muda algo visível, e só se a change tem `mockups/`. Cite
  o arquivo, os números das seções (`<h2>N. …`) que a fatia entrega e o intervalo de linhas delas
  (`grep -n '<h2>' mockups/*.html` dá os limites) — a sessão lê só esse intervalo. Toda seção de
  todo mockup cai em **exatamente uma** fatia; seção sem fatia é tela que ninguém vai construir.
  Na **Prova** dessa fatia no `fatias.md`, o resultado esperado cita as mesmas seções ("a tela
  confere com `mockups/01-turma.html`, seções 2 e 3").
- Mudou o `fatias.md` depois (ajuste na aprovação, retrocesso), atualize os dossiês afetados.
- Trilha leve com uma fatia só: o dossiê ainda vale; pode ser bem curto.

## Passo 5 — Aprovação

1. Apresente no máximo 10 bullets: a lista de fatias, uma linha cada
   (`N. <entrega> — <arquivos> arquivos`), e o que mais pesa no corte. Fatia acima de 15 arquivos
   leva `⚠️ grande demais para uma sessão` e deve ser dividida antes de pedir aprovação; se o
   usuário insistir em mantê-la, avise que o modo autônomo não a aceita. Dê o caminho do
   `fatias.md` e da pasta `fatias/`; não cole os arquivos.
2. Pergunte exatamente: **"Aprova a Etapa 4, ou o que deve mudar?"**
3. Aprovação é um sim claro. Qualquer outra coisa: ajuste o `fatias.md` e pergunte de novo.
4. Aprovado, no `status.md`:
   - `Etapa 4 — Fatias: aprovada em AAAA-MM-DD`;
   - a seção `## Fatias` vira o índice, uma linha por fatia:

     ```markdown
     1. <entrega> — pendente
     2. <entrega> — pendente
     ```

     Estados: `pendente`, `em andamento`, `concluída em AAAA-MM-DD`. As tarefas ficam só no
     `fatias.md`.

## Próximo passo

Com a Etapa 4 aprovada, diga em uma linha: a implementação começa pela fatia 1 — `/implement`.
Não comece sem o usuário pedir.

Acrescente: "Antes, vale um `/clear`: o plano e os dossiês estão gravados, e a implementação não
precisa desta conversa — começar limpa gasta menos da sua janela de uso."

