#!/usr/bin/env bash
# Implementa uma fila de changes do flow sem ninguém na frente do computador.
# Cada fatia roda numa sessão nova do Claude Code (contexto limpo), em modo autônomo.
#
# Uso: autonomo.sh <caminho-do-projeto> <slug> [<slug> ...]
# Gerado pela skill /flow:autonomo, que confere as pré-condições e monta a fila.

set -uo pipefail

if [ "$#" -lt 2 ]; then
  echo "uso: $0 <caminho-do-projeto> <slug> [<slug> ...]" >&2
  exit 2
fi

PROJETO="$(cd "$1" && pwd)" || { echo "projeto não encontrado: $1" >&2; exit 2; }
shift
FILA=("$@")

command -v claude >/dev/null || { echo "comando 'claude' não encontrado no PATH" >&2; exit 2; }
git -C "$PROJETO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "$PROJETO não é um repositório git" >&2; exit 2; }

COMUM="$(git -C "$PROJETO" rev-parse --path-format=absolute --git-common-dir)"
ESTADO="$(dirname "$COMUM")/.claude"
mkdir -p "$ESTADO/autonomo"
LOG="$ESTADO/autonomo/$(date +%Y-%m-%d-%H%M).log"

echo "⚠️  Este script roda o Claude Code SEM pedir permissões (--dangerously-skip-permissions)."
echo "   Recomendado: rodar dentro de um container ou VM descartável."
echo "   Log: $LOG"
echo

log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }

# --- leitura do status.md -------------------------------------------------------------------

campo() { # campo <arquivo> <nome> → valor da linha "Nome: valor"
  sed -n "s/^$2: *//p" "$1" | head -n1
}

concluidas() { # número de fatias concluídas no índice
  grep -cE '^[0-9]+\. .* — concluída' "$1" || true
}

pendentes() { # número de fatias ainda não concluídas no índice
  grep -cE '^[0-9]+\. .* — (pendente|em andamento)' "$1" || true
}

bloquear() { # bloquear <status.md> <motivo> → grava "Bloqueio:" logo abaixo de "Branch:"
  local arq="$1" motivo="$2" tmp="$1.tmp.$$"
  grep -q '^Bloqueio:' "$arq" && return 0
  awk -v linha="Bloqueio: $motivo ($(date +%Y-%m-%d))" '
    { print }
    /^Branch:/ && !feito { print linha; feito = 1 }
    END { if (!feito) print linha }
  ' "$arq" > "$tmp" && mv "$tmp" "$arq" && return 0
  rm -f "$tmp"
  log "não consegui gravar o bloqueio em $arq: $motivo"
  return 1
}

arvore_limpa() { # ignora o estado local em .claude/
  [ -z "$(git -C "$PROJETO" status --porcelain | grep -v ' \.claude/' )" ]
}

# --- fila -----------------------------------------------------------------------------------

CONCLUIDAS=()
BLOQUEADAS=()

for SLUG in "${FILA[@]}"; do
  STATUS="$ESTADO/changes/$SLUG/status.md"
  log "=== change $SLUG ==="

  if [ ! -f "$STATUS" ]; then
    log "status.md não encontrado: $STATUS"
    BLOQUEADAS+=("$SLUG — status.md não encontrado")
    continue
  fi

  BRANCH="$(campo "$STATUS" Branch)"
  if [ -z "$BRANCH" ] || [ "$BRANCH" = "sem git" ]; then
    bloquear "$STATUS" "status.md sem branch registrada"
    BLOQUEADAS+=("$SLUG — sem branch registrada"); continue
  fi

  if ! arvore_limpa; then
    bloquear "$STATUS" "árvore com alterações pendentes ao entrar na change"
    log "árvore suja — change bloqueada"
    BLOQUEADAS+=("$SLUG — árvore com alterações pendentes"); continue
  fi

  if ! git -C "$PROJETO" switch "$BRANCH" >>"$LOG" 2>&1; then
    bloquear "$STATUS" "não foi possível entrar na branch $BRANCH"
    BLOQUEADAS+=("$SLUG — não entrou na branch $BRANCH"); continue
  fi

  MAX_VOLTAS=$(( $(pendentes "$STATUS") + 2 ))
  VOLTA=0

  while :; do
    MOTIVO="$(campo "$STATUS" Bloqueio)"
    if [ -n "$MOTIVO" ]; then
      log "bloqueada: $MOTIVO"
      BLOQUEADAS+=("$SLUG — $MOTIVO"); break
    fi

    if [ "$(pendentes "$STATUS")" -eq 0 ]; then
      log "todas as fatias concluídas"
      CONCLUIDAS+=("$SLUG"); break
    fi

    VOLTA=$((VOLTA + 1))
    if [ "$VOLTA" -gt "$MAX_VOLTAS" ]; then
      bloquear "$STATUS" "limite de $MAX_VOLTAS sessões atingido"
      BLOQUEADAS+=("$SLUG — limite de $MAX_VOLTAS sessões atingido"); break
    fi

    ANTES="$(concluidas "$STATUS")"
    log "sessão $VOLTA — fatias concluídas até agora: $ANTES"

    ( cd "$PROJETO" && claude -p "Execute a skill flow:implement com os argumentos: $SLUG autonomo" \
        --dangerously-skip-permissions ) >>"$LOG" 2>&1
    log "sessão $VOLTA terminou (código $?)"

    if [ "$(concluidas "$STATUS")" -le "$ANTES" ] && [ -z "$(campo "$STATUS" Bloqueio)" ]; then
      if ! bloquear "$STATUS" "sessão terminou sem concluir fatia (ver $LOG)"; then
        BLOQUEADAS+=("$SLUG — sessão sem progresso (bloqueio não gravado)"); break
      fi
    fi
  done
done

# --- resumo ---------------------------------------------------------------------------------

{
  echo
  echo "===== resumo ====="
  echo "Concluídas (falta o fechamento — rode /implement em cada uma):"
  [ "${#CONCLUIDAS[@]}" -eq 0 ] && echo "  nenhuma"
  for c in ${CONCLUIDAS[@]+"${CONCLUIDAS[@]}"}; do echo "  ✅ $c"; done
  echo "Bloqueadas (o motivo está no status.md; /implement mostra e retoma):"
  [ "${#BLOQUEADAS[@]}" -eq 0 ] && echo "  nenhuma"
  for b in ${BLOQUEADAS[@]+"${BLOQUEADAS[@]}"}; do echo "  ⛔ $b"; done
  echo "Log: $LOG"
} | tee -a "$LOG"
