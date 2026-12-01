# Mapa serviço → código

`<raiz>/docs/arquitetura/containers.md`, versionado: diz que código depende de cada serviço do
compose. Usado pela skill `containers` (o que subir), criado pela `inicio` e confirmado no
fechamento da `implement`.

## Formato

```markdown
# Containers

Que código depende de cada serviço do compose. Mantido pelo flow: linhas `deduzido` vêm da
leitura do compose; linhas `confirmado` foram usadas de fato numa entrega. Pode editar à mão.

Compose: `docker-compose.yml`

| Serviço | Código | Hash | Situação |
|---|---|---|---|
| api | `src/api/**`, `tests/api/**` | 3f2a9c1 | confirmado em 2026-12-01 |
| db | `src/api/**`, `src/jobs/**`, `migrations/**` | 8b0d4e2 | confirmado em 2026-12-01 |
| redis | `src/jobs/**` | 1c7f5a0 | deduzido |
| mailhog | — | 9e3b2d7 | deduzido · nenhum código casa |
```

- **Código**: padrões glob, relativos a `<raiz>`, separados por vírgula. Um arquivo que casa com
  qualquer padrão da linha precisa daquele serviço. `—` = nenhum código conhecido.
- **Hash**: os 7 primeiros caracteres do hash da configuração do serviço,
  `docker compose config --hash '*'` (uma linha `<serviço> <hash>` por serviço).
- **Situação**: `deduzido` ou `confirmado em AAAA-MM-DD`.
- **Compose**: o arquivo usado; omita a linha quando for o padrão que o `docker compose` acha
  sozinho.

## Validade

Compare `docker compose config --hash '*'` com a coluna *Hash*:

- serviço com hash diferente → **mudado**;
- serviço no compose e fora da tabela → **novo**;
- serviço na tabela e fora do compose → **removido**.

Nada mudado → mapa válido. Mudanças → refaça a [dedução](#dedução) **só** dessas linhas (removido
sai da tabela). Uma linha `confirmado` que mudou vira `deduzido`, mantendo os padrões confirmados
que a dedução nova não contradiz.

## Dedução

Para cada serviço, junte padrões de *Código* destas fontes, nesta ordem de confiança:

1. **Código do próprio serviço** — `build.context` e volumes que montam pastas de `<raiz>` no
   container (`./src/api:/app`) → a pasta vira `src/api/**`. Os testes dessa pasta, ou da pasta de
   testes espelhada (`tests/api/`), entram juntos.
2. **Quem fala com ele** — o nome do serviço como host em variáveis de ambiente de outros
   serviços (`DATABASE_URL=postgres://db:5432/...` no serviço `api` → `db` atende o código de
   `api`), em `.env`, `.env.example` e na configuração dos testes (`conftest.py`, `jest.config.*`,
   `vitest.config.*`, `docker-compose.test.yml`).
3. **Cliente no código** — pastas que importam o cliente do serviço (driver do banco, cliente de
   fila, de cache, de e-mail) ou leem a variável de ambiente que aponta para ele
   (`os.environ["REDIS_URL"]`, `process.env.REDIS_URL`). Use `grep`; não leia o projeto inteiro.

Não registre em *Código* o que o `depends_on` já resolve: subir `api` sobe `db` se `api` depende
dele. Serviço sem nenhum padrão → `—` e `deduzido · nenhum código casa`. Em dúvida, prefira o
padrão mais largo (`src/**`) a deixar de fora: subir a mais custa menos que um teste falhando.

## Confirmação no fechamento

Leia as anotações `> Containers:` de todas as fatias do `fatias.md` e, para cada fatia, os arquivos
que ela alterou (o commit dela, `git show --name-only`):

- serviço **subido após falha** → acrescente um padrão que cubra os arquivos daquela fatia à linha
  do serviço (a pasta comum mais próxima, `src/pagamentos/**`): a dedução tinha deixado de fora;
- serviço subido em fatias cujos testes passaram → a linha vira `confirmado em <hoje>`;
- serviço subido por um padrão e nunca usado pelos testes da change não é removido: uma change só
  não prova que o serviço sobra.

Atualize também o *Hash* dessas linhas. Mostre o diff e grave com confirmação, junto das mudanças
de `docs/arquitetura/` do fechamento.
