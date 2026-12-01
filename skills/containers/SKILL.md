---
name: containers
description: Sobe só os containers Docker que o trabalho atual usa, mostra o que está de pé em cada worktree e quanto consome, para o que não for preciso e mantém o mapa serviço → código em docs/arquitetura/containers.md. A skill implement a usa no início de cada fatia; um monitor do plugin para sozinho os containers ociosos. Use quando o usuário pedir para subir, parar ou ver containers ("sobe o que eu preciso", "quais containers estão rodando", "a máquina está lenta", "para os containers", "o que está consumindo memória"). Só age em projeto com a seção ## Containers no .claude/flow.md.
argument-hint: [subir [serviços] | parar [serviços | tudo] | mapa]
---

# Containers — só o que o trabalho usa

Duas peças dividem o trabalho:

- **Esta skill** decide o que subir: cruza os arquivos do trabalho atual com o mapa serviço → código
  e sobe só esses serviços (o `docker compose` traz as dependências).
- **O monitor** (`${CLAUDE_PLUGIN_ROOT}/scripts/monitor-containers.sh`), ligado pelos hooks do
  plugin, para o que ficou ocioso sem gastar tokens. Ver [O monitor](#o-monitor).

## Entrada

```text
$ARGUMENTS
```

| Argumento | Modo |
|---|---|
| (vazio) | [Situação](#situação) |
| `subir [serviços]` | [Subir](#subir) — sem serviços, deduz pelo trabalho atual |
| `parar [serviços \| tudo]` | [Parar](#parar) — sem serviços, os do worktree atual fora de `Manter:` |
| `mapa` | [Mapa](#mapa) — refaz a dedução |

`<raiz>` = raiz do repositório git do diretório atual (`git rev-parse --show-toplevel`).
`<estado>` = o `.claude/` do checkout principal (*Onde mora o estado* em
`${CLAUDE_PLUGIN_ROOT}/comum/git.md`). O mapa e o formato dele estão em [mapa.md](mapa.md).

## Pré-condições

1. `<estado>/flow.md` tem a seção `## Containers`. Sem ela → diga que o projeto não usa a gestão de
   containers do flow e que `/inicio` cria a seção quando acha um `docker-compose`. Pare.
2. `docker info` responde. Não responde → diga que o Docker não está rodando. Pare.
3. Ache o compose em `<raiz>`: o que `docker compose config --services` resolve sozinho; se o mapa
   registra outro arquivo em `Compose:`, use `docker compose -f <arquivo>`. Todos os comandos
   `docker compose` rodam a partir de `<raiz>`, para pegar o projeto (e o `.env`) do worktree certo.

---

## Situação

Mostre, em até 15 linhas:

```
🐳 Containers — <repositório>

<worktree> (<branch>) · sessão ativa
  api      rodando   12% CPU   310 MB
  db       rodando    0% CPU   180 MB   (Manter)
<outro worktree> (<branch>) · sem sessão
  worker   rodando    0% CPU   95 MB    ← o monitor vai parar

Paradas recentes (monitor): 3 na última hora — worker (feat/x), mailhog (main), ...
Mapa: confirmado · 2 serviços mudaram no compose desde a última confirmação
```

- Containers: `docker ps` com as labels `com.docker.compose.project.working_dir` e
  `com.docker.compose.service`; o worktree dono é o caminho de `git worktree list` mais longo que
  prefixa o `working_dir`. Containers de fora do repositório não aparecem.
- Consumo: `docker stats --no-stream`.
- Sessão ativa: há arquivo em `<estado>/containers/presenca/` com o caminho do worktree.
- Paradas: as últimas linhas de `<estado>/containers/paradas.log`.
- Mapa: a [checagem de validade](mapa.md#validade).

## Subir

1. **Mapa válido** — faça a [checagem de validade](mapa.md#validade). Mapa ausente ou com serviços
   mudados → refaça a dedução só desses serviços ([Mapa](#mapa)) antes de seguir.
2. **Serviços**:
   - com serviços no argumento → esses;
   - sem argumento → os arquivos do trabalho atual: `git diff --name-only <principal>...HEAD`, mais
     os alterados e os novos não rastreados (sem `.claude/`). Cada arquivo que casa com um padrão
     de *Código* do mapa traz o serviço daquela linha. Nenhum arquivo casa → pergunte quais subir,
     listando os serviços do compose.
3. **Subir**: `docker compose up -d <serviços>`. As dependências (`depends_on`) sobem junto.
4. **Esperar**: serviço com `healthcheck` → espere ficar `healthy` (até 2 min); sem healthcheck →
   espere o container ficar `running`. Não ficou → mostre as últimas 30 linhas de
   `docker compose logs <serviço>` e pare.
5. Diga em uma linha o que subiu e por quê (`api, db — src/api/pedidos.py casa com src/api/**`).

Nunca pare, nesta etapa, o que já estava de pé: quem enxuga é o monitor ou o modo
[Parar](#parar).

### Subir para uma fatia (chamado pela implement)

Igual a [Subir](#subir), mas os arquivos são os da fatia: os citados nas **Tarefas** da fatia no
`fatias.md` e, para cada uma, os do *Arquivos* do `program-design.md`. Fatia que não toca nenhum
padrão do mapa → não sobe nada e diz isso em uma linha.

Guarde a lista subida: ela vira a [anotação da fatia](#anotação-da-fatia).

### Serviço parado no meio de um teste

Um teste da verificação focada falha com erro de conexão (conexão recusada, host não resolvido,
timeout ao conectar) para um host que é nome de serviço do compose, ou para a porta publicada de
um serviço:

1. Se esse serviço não está rodando, suba-o como em [Subir](#subir), passos 3 e 4.
2. Rode de novo **só os testes que falharam**, uma única vez.
3. Passou → siga e registre o serviço como `subido após falha` na anotação da fatia. Falhou de
   novo → é falha comum da verificação: trate como a implement manda.

Não repita mais de uma vez nem suba serviço que não seja do compose.

### Anotação da fatia

No commit da fatia, a implement grava no `fatias.md`, logo abaixo da **Prova** da fatia:

```markdown
> Containers: api, db · subido após falha: redis
```

Fatia sem containers → `> Containers: nenhum`. É a evidência que o fechamento usa para confirmar o
mapa ([mapa.md](mapa.md#confirmação-no-fechamento)).

## Parar

- `parar tudo` → `docker compose stop` no worktree atual, inclusive `Manter:`.
- `parar <serviços>` → `docker compose stop <serviços>`.
- `parar` sem nada → os serviços do worktree atual que não estão em `Manter:`.

Confirme antes de parar serviço de **outro** worktree. Nunca use `down`, `rm` nem `-v`: parar não
apaga container nem volume.

## Mapa

Refaça a dedução de [mapa.md](mapa.md#dedução) — de todos os serviços, ou só dos mudados quando
chamada pela checagem de validade. Mostre o diff de `docs/arquitetura/containers.md` e grave com
confirmação. Linha marcada `confirmado` só muda com confirmação explícita daquela linha.

O arquivo é versionado, mas esta skill não commita: o commit dele acontece no fechamento de uma
change ou pelo usuário.

---

## O monitor

Ligado por `${CLAUDE_PLUGIN_ROOT}/hooks/hooks.json` e só ativo com a seção `## Containers` no
`flow.md`:

- **Presença**: cada sessão do Claude Code grava `<estado>/containers/presenca/<sessão>` com o
  caminho do seu worktree, renovado a cada mensagem do usuário e apagado no fim da sessão
  (`/clear` não apaga). Arquivo sem renovação há mais que `Sessão inativa após` conta como sessão
  encerrada.
- **Um monitor por repositório**, em segundo plano, a cada minuto:
  - worktree **com sessão** → para o container sem uso (CPU abaixo de 1% e menos de 4 KB de rede
    por minuto) há `Parar ociosos após` minutos; serviços em `Manter:` nunca param;
  - worktree **sem sessão** → para todos os containers dele, inclusive `Manter:`;
  - sem nenhuma sessão viva → para o que restou e sai.
- Só toca containers cujo `working_dir` do compose está num worktree do repositório. Usa
  `docker stop`; nada é apagado e `docker compose up -d` traz de volta.
- Registros em `<estado>/containers/`: `paradas.log` (data, worktree, serviço, motivo) e
  `monitor.log` (erros do próprio monitor).

Para desligar: apague a seção `## Containers` do `flow.md`; o monitor sai na próxima volta.
