---
name: hands-off
description: Grava a memória desta conversa em .claude/recent-memory.md do projeto, substituindo a anterior, para outra sessão retomar com /hands-on.
argument-hint: [assunto-opcional]
disable-model-invocation: true
---

# Comando Hands-off

Fecha a sessão deixando um registro do que foi conversado: o pedido, o que foi decidido, o que
foi feito e onde o trabalho parou. Outra sessão carrega esse registro com `/hands-on`.

A memória é temporária: existe um arquivo só por projeto, e cada `/hands-off` apaga o anterior e
grava um novo. Se dois chats gravarem, vale o último.

## Entrada

```text
$ARGUMENTS
```

`$ARGUMENTS` é opcional: o assunto da memória, em poucas palavras. Sem argumento, deduza o assunto
da conversa.

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`). Fora de um
repositório, `<raiz>` = diretório atual.

## Regras

- **Só o que aconteceu nesta conversa.** Cada linha sai do que o usuário disse, do que foi
  decidido ou do que foi feito e verificado na sessão. Não invente, não complete com suposição.
  O que não foi verificado é marcado como **não testado**.
- **Datas absolutas.** Troque "hoje", "ontem" e "semana que vem" por datas `AAAA-MM-DD`.
- **Sem segredos.** Não grave token, senha, chave, conteúdo de `.env` nem dado pessoal de
  terceiros.
- **Não repita o que o repositório já guarda.** Código, histórico do git e `CLAUDE.md` não entram;
  entra o contexto em volta deles: o porquê das decisões, o que foi descartado, o que ficou pela
  metade. Cite caminhos em vez de copiar conteúdo.
- **Não faça perguntas.** O comando grava e reporta. Se a conversa não teve conteúdo que valha
  registrar, diga isso e não crie arquivo.

## Passo 1 — Arquivo

O arquivo é sempre `<raiz>/.claude/recent-memory.md`.

- Se existir, apague-o e grave o novo. Não leia nem aproveite o conteúdo anterior: a memória
  nova vem só desta conversa. Não peça confirmação para apagar.
- Crie a pasta `<raiz>/.claude/` se não existir.
- Não mexa no `.gitignore`: versionar ou não o `.claude/` é decisão do projeto.

## Passo 2 — Conteúdo

Use o modelo abaixo. Omita as seções vazias, exceto **Onde parou**, que é obrigatória.

```markdown
# Memória: <assunto>

> **Arquivo só de registro.** Carregá-lo com /hands-on não retoma entrevista, não abre pergunta e
> não pede aprovação. Quem decide o próximo passo é o usuário, na conversa.

Sessão de <AAAA-MM-DD>, no projeto `<nome-da-pasta-da-raiz>`, branch `<branch ou "sem git">`.

## Pedido

O que o usuário pediu, com as palavras dele quando a formulação importa. Se o pedido mudou no
meio da conversa, registre a virada.

## Decisões

| # | Decisão | Por quê |
|---|---------|---------|
| 1 | <o que ficou decidido> | <motivo dado ou alternativa descartada> |

Inclua também o que foi assumido sem perguntar e aceito pelo usuário.

## Feito

- Arquivos criados ou alterados, com caminho relativo a `<raiz>`, e o que cada um ganhou.
- Verificações rodadas e o resultado (teste passou, comando falhou com <erro curto>).

## Descartado

- Caminhos tentados ou considerados e abandonados, com o motivo, para não serem refeitos.

## Preferências que apareceram

- Como o usuário gosta de trabalhar, quando isso apareceu nesta conversa.

## Perguntas em aberto

- <pergunta> — o que ela bloqueia.

## Onde parou

- Estado do trabalho no fim da sessão, incluindo mudanças não commitadas.
- Próximo passo combinado, se houve; senão, "nenhum combinado".
```

## Passo 3 — Relatório

```
📝 Memória gravada em .claude/recent-memory.md (a anterior foi substituída)

Assunto: <assunto>
Decisões: <N> · Perguntas em aberto: <N>
Onde parou: <uma linha>

Para retomar em outra sessão: /hands-on
```

Se não havia
memória anterior, troque "(a anterior foi substituída)" por "(nova)".
