# Simplify — modo change

Executado pelo fechamento da skill `implement`, depois da validação final e antes da revisão. Olha
**só o código que a change criou ou alterou** e deixa-o mais simples sem mudar comportamento. É o
momento mais barato para isso: o código é novo, tem testes, e ninguém depende dele ainda.

Diff da change = `git -C <raiz> diff <principal>...HEAD` (`<principal>` em
`${CLAUDE_PLUGIN_ROOT}/comum/git.md`).

## 1. Procurar

Percorra o diff com os padrões de [padroes.md](padroes.md) (exceto *Configuração e
infraestrutura*). Considere só linhas adicionadas ou alteradas pela change; o código em volta
serve de contexto.

## 2. Separar

**Aplica sozinha** — tudo isto ao mesmo tempo:

- não muda comportamento observável (os cenários da change continuam valendo como estão);
- toca só código criado ou alterado pela change;
- não muda assinatura listada em *Tipos e assinaturas* do `program-design.md`;
- não adiciona, remove nem troca dependência.

Exemplos típicos: código morto que a change deixou, duplicação dentro do diff, abstração com uma
implementação criada pela change, camada que só repassa, função auxiliar usada uma vez, aninhamento
ou condição que pode ser achatado, número mágico.

**Só lista**, para o usuário decidir, o que falha qualquer um dos critérios — em especial o que toca
código anterior à change, muda assinatura aprovada ou mexe em dependência.

## 3. Aplicar

Agrupe as simplificações aplicáveis **por tipo** (código morto, abstrações, duplicação…). Para
cada grupo:

1. Aplique.
2. Rode a verificação focada da skill `implement` (*Ciclo de uma fatia*, passo 3) sobre os
   arquivos tocados, mais os testes da change.
3. Verde → commite:
   ```bash
   git -C <raiz> commit -m "refactor(<slug>): <o que simplifica, em linguagem de domínio>" -- <arquivos>
   ```
   Falhou → desfaça o grupo (`git -C <raiz> checkout -- <arquivos>`) e mova os itens dele para a
   lista. Uma simplificação que quebra teste mudava comportamento.

## 4. Relatar

Em até 8 linhas: os commits `refactor` feitos (o que cada um simplificou, linhas removidas) e a
lista do que ficou para decidir, com arquivo e o porquê. O que o usuário aceitar da lista é
aplicado do mesmo jeito; o que ele recusar não volta a ser sugerido nesta change.

Nada a simplificar → diga isso em uma linha e devolva ao fechamento.
