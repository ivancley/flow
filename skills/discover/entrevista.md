# Entrevista — refinar antes de propor

Método de entrevista da Etapa 1. A pergunta tem alvo, a resposta vaga é devolvida e a contradição
é apontada. Termina quando cada eixo tem resposta ou está em *Fora de escopo* com motivo.

## Formato de cada pergunta

**Uma pergunta por vez.** Cada uma traz:

- o eixo e a pergunta, em uma frase;
- alternativas rotuladas (**A)**, **B)**, **C)**…), quando a resposta cabe em opções;
- a **sua recomendação e o porquê**, em uma ou duas frases — e por que descartou as outras.

A pessoa responde com a letra ou corrige. Decidir sobre uma recomendação é mais rápido do que
responder do zero.

Na primeira pergunta de uma change nova, o slug já foi confirmado no Passo 2; não repita.

## Ordem

Percorra em ordem de dependência: a decisão-mãe antes da filha (quem usa antes de qual tela; o que
é sucesso antes de qual dado guardar). **Pule o eixo que os documentos já responderam** — e diga
de onde veio a resposta.

### Eixos genéricos

1. **Problema** — nas palavras de quem sofre, não na da solução. O que a pessoa faz hoje no lugar
   disso?
2. **Sucesso** — um número do negócio e como se mede. "Melhorar a experiência" não é número.
3. **Quem** — quais papéis usam. Cada papel vê e faz a mesma coisa?
4. **Dado** — de onde vem (digitado, importado, integração), quem corrige quando vem errado, que
   histórico se guarda.
5. **Bordas e erro** — o vazio, o duplicado, o que chega fora de ordem, o que falha num serviço
   externo. O que a pessoa vê em cada caso?
6. **Apagar** — desativa ou some? O histórico fica? Dá para desfazer?
7. **Fora** — o que parece parte da ideia e **não** entra agora. Tão importante quanto o que entra.

### Eixos do projeto

Leia `## Eixos da entrevista` em `.claude/flow.md`. Cada linha `- **<Nome>**: <pergunta-guia>`:

- com nome **igual** a um eixo genérico → substitui o genérico, na mesma posição;
- com nome **novo** → entra depois de *Apagar* e antes de *Fora*, na ordem do arquivo.

*Fora* é sempre o último.

### Trilha leve

Só **Problema**, **Quem** e **Fora**, mais os eixos do projeto que o pedido tocar. Se uma
resposta mostrar capacidade, tela, endpoint ou tabela nova, a trilha sobe para a completa (avise e
siga com os eixos que faltam).

## Pressão

- **"Depois vemos" não é resposta.** Ou vira item de *Fora de escopo* com o motivo, ou vira
  *Pergunta em aberto* com quem responde e o que ela bloqueia.
- **Resposta vaga é devolvida** com um exemplo concreto: "Quando você diz 'rápido', é menos de 1
  segundo ou menos de 1 minuto?"
- **Contradição é apontada na hora**, citando a fonte: "Antes você disse X; isso agora implica Y.
  Qual vale?" — a fonte pode ser uma resposta anterior, a spec viva ou um ADR.
- **Termo fora do vocabulário do projeto** (`CLAUDE.md`) é traduzido: pergunte a qual termo do
  projeto ele corresponde.
- **Resposta que derruba decisão aprovada** (spec viva ou ADR) é dita como tal: vira ADR novo ou
  requisito alterado, nunca ajuste silencioso.
- **Tecnologia** (banco, endpoint, arquivo, biblioteca) não é discutida: anote em *Para a
  arquitetura* e volte ao eixo.

## Quando parar

Cada eixo da trilha tem resposta, ou está em *Fora de escopo* com motivo, ou é *Pergunta em
aberto* com dono. Então apresente o resumo — no máximo 10 bullets — e pergunte:

**"É isso? O que ficou errado?"**

Só termina com um sim claro. Correção reabre o eixo afetado.
