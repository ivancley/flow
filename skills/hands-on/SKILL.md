---
name: hands-on
description: Carrega na conversa a memória gravada por /hands-off em .claude/recent-memory.md do projeto.
disable-model-invocation: true
---

# Comando Hands-on

Retoma o contexto da última sessão lendo a memória que o `/hands-off` gravou. Só carrega: não
retoma entrevista, não abre pergunta e não pede aprovação. Quem decide o próximo passo é o
usuário.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`). Fora de um
repositório, `<raiz>` = diretório atual.

## Passo 1 — Carregar

Leia `<raiz>/.claude/recent-memory.md` inteiro.

- **Não existe** → responda que não há memória neste projeto e sugira `/hands-off` ao fim de uma
  sessão. Pare.
- **Existe** → o conteúdo passa a ser o contexto da conversa: decisões, descartes e preferências
  registrados valem como já combinados; não os rediscuta nem peça confirmação deles.

Não altere nem apague o arquivo: ele só é substituído pelo próximo `/hands-off`.

## Passo 2 — Conferir com o repositório

O registro é um retrato do passado. Confira de leve se ainda bate:

- Os caminhos citados em **Feito** e **Onde parou** ainda existem?
- Com git, a branch atual é a registrada? Há commits depois da data da memória
  (`git log --since=<data> --oneline`)?

Só aponte as divergências; não corrija nada.

## Passo 3 — Resposta

Responda curto, sem retomar perguntas em aberto como se fossem para agora:

```
📂 Memória carregada (<AAAA-MM-DD>)

<assunto> — <o pedido em uma linha>

Decidido: <as decisões principais, uma linha cada, no máximo 5>
Onde parou: <estado e próximo passo combinado>
Em aberto: <perguntas, uma linha cada>

⚠️  Mudou desde então: <divergências do Passo 2; omita a linha se não houver>
```

Depois, espere o usuário dizer o que fazer.
