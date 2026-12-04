# Fechamento da change

Roda uma vez, depois que todas as fatias estão `concluída`. Termina com a change entregue (PRs
mergeados ou merge local feito), as specs vivas atualizadas e `Estado: concluída`.

Leia `## Entrega` no `flow.md`: `Modo: solo` ou `Modo: time`. Linha ausente ou em branco = `time`.

O fechamento roda os comandos mais barulhentos da change. Valem as regras de *Contexto custa* do
[`ciclo.md`](ciclo.md): saída de teste, lint e build vai para um arquivo e só o fim (ou as falhas,
achadas com `grep -n`) entra na conversa; `git diff` da change, primeiro `--stat`, depois arquivo
por arquivo. Se a conversa já implementou várias fatias, sugira um `/clear` antes de começar: o
fechamento lê o `status.md` e o diff, não a conversa.

`<principal>` = branch principal (`git.md`). `<branch>` = a branch da change, da linha `Branch:` do
`status.md` (`feat/<slug>` ou `fix/<slug>`). Diff da change = `git -C <raiz> diff <principal>...HEAD`.

## 1. Suíte completa (só modo solo)

Inicie o comando *Testes* do `flow.md`, **sem argumentos**, em segundo plano, e siga para os
passos 2 a 5 enquanto ele roda. O passo 6 espera o resultado. Falhou → cada falha é tratada como
achado bloqueante (passo 4).

No modo time a suíte completa não roda aqui: fica com a CI de cada PR.

## 2. Validação final

Para cada cenário das `specs/` da change, o teste correspondente na tabela *Cobertura* do
`fatias.md` precisa **existir no código** e **passar**. Rode todos os testes da change juntos (o
comando *Testes* com os arquivos de teste deles). Cenário sem teste, teste ausente ou falhando →
bloqueia: corrija antes de seguir.

**Provas pendentes do modo autônomo**: `grep -n 'Prova na tela: pendente' <change>/fatias.md`.
Cada ocorrência é uma fatia cuja prova na tela não rodou. Faça-a agora: com um revisor de tela em
`## Revisores` que se aplica, rode-o sobre as áreas dessas fatias; sem revisor, execute a **Prova**
da fatia e mostre o resultado ao usuário. Falhou → achado bloqueante (passo 4). Passou → troque a
linha por `> Prova na tela: feita no fechamento — <relatório ou o que se viu>`.

## 3. Simplificação

Siga `${CLAUDE_PLUGIN_ROOT}/skills/simplificar/modo-change.md` sobre o diff da change: aplica sozinha
as simplificações seguras, cada grupo num commit `refactor(<slug>)`, e lista o resto para o usuário
decidir. Vem depois da validação final — que acabou de provar cada cenário — e antes da revisão,
para que quem revisa já veja o código enxuto.

## 4. Revisão

Sobre o diff da change inteira:

1. **Auditoria do flow** — sempre. Procure, só no que o diff tocou:
   - imports quebrados ou não usados, símbolos que não existem;
   - bugs: condição invertida, caso vazio ou nulo não tratado, erro engolido, recurso não fechado;
   - segurança: entrada sem validação, consulta montada por concatenação, segredo no código,
     autorização ausente;
   - tipos inconsistentes com as assinaturas do `program-design.md`;
   - comportamento novo sem teste.
2. **Revisores do projeto** — cada linha de `## Revisores` no `flow.md` cuja condição se aplica ao
   diff: rode a skill, o agente ou o comando indicado sobre o diff.

Classifique cada achado:

- **Bloqueante** (bug, segurança, teste quebrado, comportamento sem teste): corrija, rode a
  [verificação focada](SKILL.md#3-verificação-focada) sobre os arquivos tocados e commite
  `fix(<slug>): <o que corrige, em linguagem de domínio>`. O fechamento não avança com bloqueante
  aberto.
- **Sugestão**: não corrija. Liste para o usuário decidir; o que ele aceitar é corrigido do mesmo
  jeito.

## 5. Arquitetura do projeto

Se o `arquitetura.md` da change tem *Mudanças na arquitetura do projeto*, aplique-as em
`docs/arquitetura/` refletindo o que **foi construído** (não o que foi planejado, se divergiu).
Mostre o diff, peça confirmação e commite na branch:

```bash
git -C <raiz> commit -m "docs(<slug>): atualiza a arquitetura — <assunto>" -- docs/arquitetura/
```

Com `## Containers` no `flow.md`, faça também a *Confirmação no fechamento* de
`${CLAUDE_PLUGIN_ROOT}/skills/containers/mapa.md` com as anotações `> Containers:` do `fatias.md`.
O `docs/arquitetura/containers.md` vai no mesmo diff e no mesmo commit; se ele for a única mudança,
o assunto do commit é `confirma o mapa de containers`.

Confira também os ADRs da change: todos devem estar `aceito`. Um ainda `proposto` → pergunte se
foi aceito ou se sai.

## 6. Entrega

### Modo time — PRs

Siga o corte em PRs:

1. **Proposta de corte.** Agrupe commits **consecutivos** de `git log <principal>..HEAD` —
   fatias inteiras, com os `fix` e `docs` que tocam nelas. Cada grupo precisa deixar a principal
   verde: fatia vertical completa, ou fundação ainda não ligada ao fluxo do usuário. Meça cada
   grupo com `git diff --stat`; alvo de 300 a 500 linhas por PR, como heurística — se um grupo só
   fica coerente maior, o motivo vai na descrição. Se o diff total cabe no alvo, **um PR único é o
   corte certo**. Mostre a proposta (grupos, faixas de commits, linhas medidas, por que fica
   verde) e espere aprovação ou ajuste.
2. **Para cada PR, em ordem:**
   1. `git -C <raiz> fetch origin <principal>`; crie a branch `<branch>-<N>-<descricao-curta>`
      a partir de `origin/<principal>` e aplique o grupo com `git cherry-pick <faixa>`.
   2. Rode nela a verificação focada dos testes das fatias do grupo.
   3. Monte título e [descrição](#descrição-do-pr), mostre, e só com confirmação faça `git push -u
      origin <branch>` e `gh pr create`.
   4. Pare e espere o usuário dizer que o merge foi feito antes do PR seguinte. **Nunca** consulte
      o estado do PR em loop.

### Modo solo — merge local

Espere a suíte completa do passo 1. Com tudo verde, mostre a mensagem de merge (a
[descrição](#descrição-do-pr) da change inteira) e pergunte se pode fazer o merge. Com
confirmação:

```bash
git -C <raiz> switch <principal>
git -C <raiz> merge --no-ff <branch> -m "<título>" -m "<descrição>"
```

Se a branch da change está em outro worktree, faça o merge a partir do worktree da principal. Não
faça push sem o usuário pedir.

## Descrição do PR

Linguagem de domínio, autocontida — quem revisa não tem acesso ao `.claude/`. Sem "fatia N",
"etapa N" nem slug de processo.

```markdown
## Por quê

<O problema e a métrica de sucesso, da proposta.md.>

## O que muda

<O anúncio da proposta, recortado para o que este PR entrega.>

## Comportamento

- DADO <...> QUANDO <...> ENTÃO <...>   ← os cenários que este PR cumpre

## Decisões

- <decisão de arquitetura relevante> — [ADR NNNN](docs/adr/<arquivo>.md)

## Como validar

- `<comando>` → <resultado>
- <prova das fatias incluídas: passos e o que se vê>
```

Omita *Decisões* se não houver. No modo solo, o mesmo texto, para a change inteira, é a mensagem
do merge.

## 7. Conclusão

Depois do merge (modo time: depois que o usuário confirmar o merge do **último** PR):

1. **Promova as specs** — para cada `specs/<capacidade>.md` da change, em
   `<estado>/specs/<capacidade>.md`:
   - capacidade nova → crie o arquivo com os requisitos *adicionados*, sem a seção de tipo
     (`# Spec: <capacidade>` seguido dos requisitos);
   - *adicionados* → acrescente os requisitos;
   - *alterados* → substitua o requisito de mesmo nome pelo texto novo, inteiro;
   - *removidos* → apague o requisito de mesmo nome.
   Um *alterado* ou *removido* cujo nome não existe na spec viva → pare e mostre: a spec viva
   mudou desde a proposta.
2. `status.md`: `Estado: concluída em AAAA-MM-DD`. A pasta da change fica em `.claude/changes/`.
3. Ofereça apagar a branch local `<branch>` (e as `<branch>-N-*` do corte), com
   confirmação: `git -C <raiz> branch -d <branch>`.
4. Resuma em até 5 linhas: o que foi entregue, PRs ou merge, specs promovidas.
