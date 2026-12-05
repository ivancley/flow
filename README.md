# flow

Plugin do [Claude Code](https://claude.com/claude-code) que conduz o desenvolvimento por
conversa: do pedido em linguagem natural ao merge, em fatias verticais com teste primeiro,
revisão e PRs revisáveis. Inclui gestão de containers Docker que sobe só o que o trabalho usa e
para o que fica ocioso.

```bash
claude plugin marketplace add ivancley/flow && claude plugin install flow@flow --scope user
```

## Instalação

No Claude Code:

```text
/plugin marketplace add ivancley/flow
/plugin install flow@flow
```

Ou pelo terminal (no app desktop e nas IDEs, onde o `/plugin` não está disponível):

```bash
claude plugin marketplace add ivancley/flow
claude plugin install flow@flow --scope user
```

Depois, dentro do projeto:

```text
/flow:inicio
```

## Atualização

No Claude Code:

```text
/plugin marketplace update flow
/plugin update flow@flow
```

Ou pelo terminal:

```bash
claude plugin marketplace update flow && claude plugin update flow@flow --scope user
```

Reinicie o Claude Code (ou rode `/reload-plugins`) para a versão nova valer.

## Como funciona

Cada mudança vira uma *change* em `.claude/changes/<slug>/` e passa por etapas, cada uma
aprovada por você antes da seguinte:

| Etapa | Skill | O que produz |
|---|---|---|
| 1. Produto | `discover` | Entrevista uma pergunta por vez; grava proposta, specs com cenários (DADO/QUANDO/ENTÃO) e, quando a mudança mexe no que se vê, um mockup HTML por tela com todos os estados, aberto no navegador para você aprovar; cria a branch `feat/<slug>` |
| 2. Arquitetura | `design` | `arquitetura.md` e ADRs técnicos (só na trilha completa) |
| 3. Program design | `design` | `program-design.md`: arquivos, assinaturas, plano de testes |
| 4. Fatias | `plan` | `fatias.md`: fatias verticais com cenários, testes, tarefas e prova; e um dossiê por fatia (`fatias/NN.md`) com só o que a implementação dela precisa ler |
| Implementação | `implement` | Uma fatia por vez: teste falhando, código, verificação focada, prova, commit. No fim, simplificação, revisão e PRs (ou merge local) |

Mudanças pequenas seguem a **trilha leve** (sem a etapa de arquitetura). Defeitos têm a trilha
própria `bug`: reproduz, separa sintoma de causa raiz e gera uma fatia de correção com teste de
regressão.

Cada etapa grava o que decidiu em arquivos, então a seguinte não precisa da conversa anterior: as
skills sugerem um `/clear` entre etapas, leem só o trecho de que precisam e mandam a exploração
de código para subagentes — tudo o que fica no contexto é reenviado a cada chamada.

## Skills

| Skill | Para quê |
|---|---|
| `/flow:inicio` | Prepara o projeto: gera os `CLAUDE.md` por diretório e o `.claude/flow.md` com os comandos de qualidade |
| `discover`, `design`, `plan`, `implement` | As etapas acima; disparam também por frases ("quero implementar…", "vamos planejar") |
| `bug` | Trilha de defeito |
| `simplificar` | Auditoria de complexidade desnecessária, com plano priorizado |
| `containers` | Sobe só os containers que o trabalho usa e mostra o consumo |
| `/flow:autonomo` | Monta o comando que implementa uma fila de changes sem supervisão |
| `/flow:generate-all-claude-mds` | Regera os `CLAUDE.md` |
| `/flow:hands-off`, `/flow:hands-on` | Grava e retoma a memória de uma sessão |

## Configuração

O `/flow:inicio` cria `.claude/flow.md`, que você edita à mão:

- **Qualidade** — comandos de testes, testes relacionados, typecheck e lint usados para provar
  cada fatia (a suíte completa nunca roda por fatia).
- **Entrega** — `Modo: time` (corta a change em PRs) ou `solo` (merge local).
- **Revisores**, **Eixos da entrevista**, **Seções do program design** — extensões específicas do
  projeto.
- **Containers** — só em projetos com `docker-compose`; veja abaixo.

O flow trata `.claude/` como estado local e nunca o commita. Versionados são só ADRs
(`docs/adr/`), arquitetura (`docs/arquitetura/`), `CLAUDE.md` e código.

## Containers

Com a seção `## Containers` no `flow.md`:

- a skill `implement` sobe, no início de cada fatia, só os serviços que ela usa, pelo mapa
  serviço → código em `docs/arquitetura/containers.md` (deduzido pelo `/flow:inicio`, confirmado
  a cada entrega);
- um monitor em segundo plano, ligado pelos hooks do plugin, roda `docker stop` em container
  ocioso há N minutos, nos worktrees com sessão ativa (exceto os serviços em `Manter:`), e em
  todos os containers dos worktrees sem sessão. Nada é apagado: `docker compose up -d` traz de
  volta. As paradas ficam em `.claude/containers/paradas.log`.

Para desligar, apague a seção `## Containers`. Sem ela, os hooks não fazem nada.

## Requisitos

- Claude Code, git e, para o modo time, o [GitHub CLI](https://cli.github.com/) (`gh`).
- Monitor de containers: Docker com Compose v2 e bash, em macOS ou Linux.

## Avisos

- `/flow:autonomo` gera um comando que roda o Claude Code com `--dangerously-skip-permissions`.
  Rode-o num container ou VM descartável. Ele usa o mesmo limite de uso das suas conversas: a
  skill mostra uma estimativa de tokens antes de lançar, e o script para a fila ao bater no limite.
  As sessões dele rodam sem servidores MCP (`--com-mcp` mantém) e com um hook que só deixa ler por
  trechos os arquivos grandes fora das tarefas da fatia.
- O monitor de containers para containers do repositório sem perguntar. Configure `Manter:` e o
  tempo de ociosidade antes de usar.

## Licença

[MIT](LICENSE)
