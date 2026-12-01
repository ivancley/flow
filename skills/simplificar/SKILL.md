---
name: simplificar
description: Auditoria de complexidade desnecessária do projeto ou de um módulo — mapeia o sistema, detecta abstrações prematuras, excesso de engenharia, dependências inchadas, código complexo e morto, e grava um relatório com plano priorizado em .claude/simplificar/, sem alterar código. Use quando o usuário pedir para simplificar, auditar a complexidade, achar código morto ou super-engenharia ("simplifica isso", "tem complexidade demais aqui", "o que dá para enxugar"). O modo change, sobre o diff de uma change, roda sozinho no fechamento da skill implement.
argument-hint: [caminho-ou-módulo-opcional]
---

# Simplify — modo projeto

> A melhor arquitetura é a que alguém que acabou de chegar consegue entender.

Audita o projeto inteiro ou um caminho e entrega um **relatório com plano priorizado**. Não altera
código: as simplificações escolhidas viram change pela `discover`.

O modo change — sobre o diff de uma change, aplicando o que é seguro — não começa por aqui: roda no
fechamento da skill `implement`, pelas regras de [modo-change.md](modo-change.md).

## Entrada

```text
$ARGUMENTS
```

- Vazio ou `completo` → o projeto inteiro.
- Caminho ou módulo → só ele, olhando também os pontos onde ele se integra com o resto. Caminho
  que não existe → liste os diretórios de primeiro nível e peça um válido.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`); fora de
um repositório, o diretório atual. `<estado>` = o `.claude/` do checkout principal (*Onde mora o
estado* em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`).

Relatório: `<estado>/simplificar/<AAAA-MM-DD>[-<escopo>].md`, com `<escopo>` em kebab-case (ex.:
`src-pedidos`); sem escopo para o projeto inteiro.

---

## Passo 1 — Contexto

- Leia os `CLAUDE.md` do escopo (raiz e os das áreas auditadas). Se não houver nenhum, diga que o
  mapa fica mais preciso com eles e sugira `/generate-all-claude-mds`; siga mapeando à mão se o
  usuário preferir.
- Procure o relatório anterior do **mesmo escopo** em `<estado>/simplificar/` (o mais recente cujo
  nome termina com o mesmo `<escopo>`). Se existir, esta rodada é uma **comparação**.

## Passo 2 — Mapa do sistema

Pule o que os `CLAUDE.md` já dizem.

- Linguagens, frameworks, ponto de entrada, testes.
- Estrutura de pastas (2 a 3 níveis) e o padrão arquitetural em uso.
- Dependências externas, com o propósito de cada uma.
- Diagrama em texto das camadas e dos 3 a 5 fluxos mais importantes (entrada → … → dados →
  resposta).

Se o mapa tiver ambiguidade que muda a análise, pergunte antes de seguir; senão, siga.

## Passo 3 — Detectar

Percorra o escopo com todos os padrões de [padroes.md](padroes.md). Para cada achado: o quê, onde
(arquivo e linhas), por que importa. Marque como **justificado** o que cair em *O que não é*, com a
explicação.

Apresente a lista e pergunte uma vez: **"Algum destes é intencional?"** O que o usuário disser que
é intencional vira justificado.

## Passo 4 — Priorizar

| Severidade | Significado |
|------------|-------------|
| Alta | Causa bug, trava quem chega ou encarece muito a manutenção |
| Média | Atrapalha a manutenção sem travar ninguém |
| Baixa | Qualidade de vida |

| Esforço | Significado |
|---------|-------------|
| Rápido | Menos de 1 hora, isolado, sem risco |
| Médio | 1 a 4 horas, risco baixo |
| Grande | Mais de 4 horas, pede planejamento e testes cuidadosos |

Ordem: alta+rápido, alta+médio, média+rápido, média+médio, alta+grande, o resto.

## Passo 5 — Relatório

Grave `<estado>/simplificar/<AAAA-MM-DD>[-<escopo>].md`:

```markdown
# Simplify: <projeto | escopo>

Data: <AAAA-MM-DD> · Escopo: <projeto inteiro | caminho> · Branch: <branch> · Commit: <sha curto>

## Resumo

<2 ou 3 parágrafos: a maior fonte de complexidade, os ganhos rápidos mais valiosos, se há
refatoração estrutural a considerar.>

Achados: <N> (alta <N>, média <N>, baixa <N>) · Justificados: <N> · Linhas removíveis: ~<N>

## Comparação com <data do anterior>      ← só em comparação

- Resolvidos: SIM-003, SIM-007
- Continuam: SIM-001 (piorou: +40 linhas), SIM-004
- Novos: SIM-012, SIM-013

## Mapa do sistema

<Do Passo 2.>

## Plano

| ID | Título | Severidade | Esforço | Linhas |
|----|--------|------------|---------|--------|
| SIM-001 | <...> | alta | rápido | ~40 |

## Achados

### SIM-001 — <título>

- **Onde**: `<arquivo>` (linhas X–Y)
- **Categoria**: <categoria de padroes.md>
- **Severidade / esforço**: <alta / rápido>
- **Problema**: <o que é complexo e o custo real disso>
- **Proposta**: <a versão simples>
- **Riscos**: <o que pode quebrar; "isolado" se nada>

## Justificados

- `<arquivo>` — <o padrão> — <por que fica>
```

- Inclua antes/depois em código só nos 3 achados mais prioritários; nos demais, descreva em texto.
- Em comparação, mantenha o ID `SIM-NNN` do achado anterior quando for o mesmo problema; achados
  novos continuam a numeração.

## Passo 6 — Fechar

Resuma em até 6 linhas: total de achados, os 3 primeiros do plano e o caminho do relatório.
Pergunte se algum item deve virar change. Para os escolhidos, indique `/discover` com uma descrição
pronta (problema e onde está), em geral na trilha leve. Não altere código nesta skill.
