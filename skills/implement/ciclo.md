# Ciclo de uma fatia

Usado pelas skills `implement` (conversa) e `implement-autonomo` (script). Cobre a leitura, o
ciclo até o commit e as regras de contexto. O que acontece **depois** do commit — a parada, a
próxima fatia, o fechamento — é de quem chamou.

`<raiz>` e `<estado>` como em `${CLAUDE_PLUGIN_ROOT}/comum/git.md`. `<change>` =
`<estado>/changes/<slug>`.

## Contexto custa

Tudo o que entra no contexto é reenviado em **cada** chamada seguinte da sessão. Uma leitura a
mais no início, ou uma saída de comando despejada inteira, é paga dezenas de vezes até a fatia
terminar. Daí as regras:

- **Ler pouco**: só o que a seção [Ler](#ler) lista.
- **Perguntas de localização vão para um subagente** (`Explore`, quando disponível): "quem chama
  X?", "onde isso é registrado?", "qual o padrão dos vizinhos?". Peça a resposta como
  `arquivo:linha` + uma frase. Ele gasta o contexto dele; aqui entra só a conclusão. Uma pergunta
  que um `grep -n` resolve não precisa de subagente. **No modo autônomo (`implement-autonomo`)
  não há subagente nenhum**: lá ele roda em segundo plano e morre quando o turno termina; use
  `grep -n` e leitura por intervalo.
- **Saída de comando enxuta**: teste, lint, typecheck, build e geração de código rodam no modo
  mais silencioso que a ferramenta tiver (`-q`, `--tb=short`, `--silent`, `--quiet`) e com a saída
  inteira num arquivo, mostrando só o fim:

  ```bash
  <comando> > "$TMPDIR/flow-saida.log" 2>&1; echo "código $?"; tail -n 40 "$TMPDIR/flow-saida.log"
  ```

  Falhou e o fim não basta → `grep -n` no arquivo pelo nome do teste ou pelo erro, e leitura por
  intervalo. Nunca despeje a saída completa. Vale também para `git diff` (use `--stat` ou
  `--name-only`; o diff completo só de um arquivo por vez), logs de container (`--tail 30`) e
  `grep` em árvore grande (`| head -n 40`).
- **Juntar as edições**: ver [2. Código](#2-código).

## Ler

- `<change>/status.md` — o índice de fatias e as linhas `Branch:` / `Bloqueio:`.
- `<change>/fatias.md` — **só a seção da fatia atual** (do `## Fatia N` até o próximo `## `), por
  intervalo de linhas (`grep -n '^## ' fatias.md` dá os limites). Nunca o arquivo inteiro.
- `<change>/fatias/<NN>.md` — o **dossiê da fatia**, inteiro, quando existir. Ele já traz as
  assinaturas, as linhas do plano de testes, as decisões e os pontos de integração no código que
  a fatia precisa. Com dossiê, **não abra** `program-design.md`, `arquitetura.md`, `proposta.md`
  nem `specs/`, a não ser que ele deixe uma dúvida concreta — e aí só o trecho da dúvida.
- Sem dossiê (change antiga, trilha de defeito): do `program-design.md`, só as entradas de
  *Arquivos* e de *Tipos e assinaturas* que a fatia cita e as linhas do *Plano de testes* dos
  testes dela, achadas com `grep -n` e lidas por intervalo. Na trilha de defeito, o
  `diagnostico.md` (seções *Causa raiz* e *Correção*).
- `<change>/mockups/` — só quando o dossiê tem a seção *Tela*, e só o intervalo de linhas que
  ela cita (mais o `<style>` do topo, se precisar entender uma classe). Sem dossiê e com
  `mockups/`: `grep -n '<h2>'` no arquivo e as seções que casam com a entrega da fatia. O mockup
  diz **o que** aparece e **onde**; o visual segue o que o projeto já usa, não o CSS do mockup.
- `<estado>/flow.md` — seções `## Qualidade`, `## Entrega`, `## Revisores` e, se houver,
  `## Containers`.
- O `CLAUDE.md` das áreas que a fatia toca (os do caminho de cada arquivo das tarefas).
- Código:
  - leia **inteiro só o arquivo que vai ser editado**;
  - para o resto (quem chama, onde está registrado, o formato de um vizinho), o dossiê primeiro;
    depois `grep -n` e leitura por intervalo de linhas. Se o `CLAUDE.md` declara uma ferramenta
    de busca de código, use-a antes de abrir arquivos;
  - arquivo que vai ser **apagado** não se lê: `grep` acha quem o referencia.

## Início

Marque a fatia `em andamento` no índice do `status.md`. Com `## Containers` no `flow.md`, suba os
containers da fatia: *Subir para uma fatia* de `${CLAUDE_PLUGIN_ROOT}/skills/containers/SKILL.md`.

## 1. Teste primeiro

Escreva os testes listados em **Testes** da fatia (nomes e afirmações do *Plano de testes*, que
estão no dossiê) e rode-os. Eles **devem falhar** — e pelo motivo certo (comportamento ausente,
não erro de import ou de sintaxe). Teste que passa contra o código anterior não prova nada:
reescreva-o. Fatia sem testes listados (tracer bullet, fatia de remoção) pula este passo.

## 2. Código

Faça as **Tarefas** da fatia. Escreva o código
[como se o plano não existisse](#código-independente-do-processo).

Junte as edições — cada chamada paga o contexto inteiro da sessão:

- várias mudanças no mesmo arquivo vão numa chamada só: um `Edit` maior, ou `Write` do arquivo
  inteiro quando ele é pequeno ou novo;
- edições independentes em arquivos diferentes saem na mesma resposta, em paralelo;
- trocas mecânicas em muitos arquivos (renomear um símbolo, trocar um import) saem num único
  comando (`sed`, `perl`);
- marque as tarefas `- [x]` no `fatias.md` de uma vez, no fim do passo, não uma chamada por tarefa.

## 3. Verificação focada

Com os comandos de `## Qualidade` do `flow.md`, sempre com a
[saída enxuta](#contexto-custa). `{arquivos}` = os arquivos alterados na fatia
(`git diff --name-only` + novos não rastreados, sem `.claude/`); um comando sem `{arquivos}` roda
como está; um comando em branco não roda.

1. **Testes da fatia** — o comando *Testes* com os arquivos de teste da fatia como argumento.
2. **Testes afetados** —
   - com *Testes relacionados* preenchido: rode-o;
   - sem ele: busque os arquivos de teste que importam ou chamam os módulos e as funções
     alterados (`grep -l` pelos nomes de módulo e de função pública alterada) e rode-os com o
     comando *Testes*.
3. **Typecheck** e **Lint**.

Comandos independentes (typecheck e lint, por exemplo) saem na mesma resposta, em paralelo.

Teste que falha por erro de conexão com um serviço do compose → antes de tratar como falha, siga
*Serviço parado no meio de um teste* da skill `containers` (sobe o serviço e roda de novo uma vez).

Tudo verde para seguir. Falhou → corrija e rode de novo. **Nunca** pule, comente, marque como
ignorado ou afrouxe um teste ou uma regra de lint para ficar verde. **Nunca** rode a suíte
completa numa fatia.

## 4. Anti-vazamento

```bash
git -C <raiz> diff HEAD | grep -inE '\b(fase|fatia|etapa) [0-9]|US-[0-9]+|conforme (o plano|solicitado|discutido)|program design|\.claude/changes'
```

Qualquer ocorrência bloqueia o commit: reescreva o comentário, nome ou texto em linguagem de
domínio. O regex é a rede mecânica; a regra é o [princípio](#código-independente-do-processo).

## 5. Prova

Execute a **Prova** da fatia e mostre a **saída real** — o comando e o que ele devolveu (o trecho
que prova, não a saída inteira), ou os passos na tela e o que apareceu. Compare com o resultado
esperado escrito no `fatias.md`. Não confere → a fatia não fecha: investigue e corrija, ou trate
como desvio.

Fatia com *Tela* no dossiê: a prova confere também a tela construída com as seções do mockup
citadas — os mesmos elementos, rótulos, estados e ordem. Diferença de acabamento (cor, espaço,
fonte) não conta; elemento, estado ou texto que falta ou sobra é a fatia que não fechou, ou um
desvio a registrar.

## 6. Commit

1. Commite só os arquivos da fatia (código e testes; nunca nada de `<estado>`):
   ```bash
   git -C <raiz> add -- <arquivos>
   git -C <raiz> commit -q -m "<tipo>(<slug>): <entrega em linguagem de domínio>" -- <arquivos>
   ```
   `<tipo>` = `fix` na trilha de defeito, `feat` nas demais. Sem número de fatia, sem emoji. Um
   commit por fatia — é a unidade do corte em PRs.
2. `status.md`: a fatia vira `concluída em AAAA-MM-DD`.
3. Com `## Containers` no `flow.md`, grave a *Anotação da fatia* (skill `containers`) no
   `fatias.md`.

## Desvios

- **Pequeno** — outro nome de arquivo, uma função auxiliar a mais, outra ordem de tarefas: siga e
  registre uma nota curta na fatia, no `fatias.md` (`> Desvio: <o que mudou> — <porquê>`).
- **Significativo** — outra abordagem, dependência nova, assinatura do program design que muda,
  tarefa inviável, cenário que não dá para cumprir como está escrito: **pare**. O que fazer a
  seguir é de quem chamou (a `implement` discute com o usuário; a `implement-autonomo` registra
  bloqueio).

## Código independente do processo

Quem vai ler o código nunca viu a proposta, as fatias nem o program design. Comentários explicam
restrições do domínio ("CPF precisa de dígito verificador"), nunca a jornada ("ajuste conforme
discutido"). Vale para nomes de arquivo, variáveis, funções, mensagens de commit e texto de PR.
