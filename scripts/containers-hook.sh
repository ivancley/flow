#!/usr/bin/env bash
# Hook do flow: registra a presença da sessão e mantém o monitor de containers ligado.
# Uso: containers-hook.sh <inicio|atividade|fim>   (recebe o JSON do hook no stdin)
# Não imprime nada: a saída de SessionStart e UserPromptSubmit vira contexto da conversa.
set -u

evento="${1:-}"
entrada="$(cat 2>/dev/null || true)"

campo() {
  printf '%s' "$entrada" |
    sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n 1
}

sessao="$(campo session_id)"
[ -n "$sessao" ] || exit 0
cwd="$(campo cwd)"
[ -n "$cwd" ] || cwd="$PWD"

command -v docker >/dev/null 2>&1 || exit 0
raiz="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || exit 0
comum="$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || exit 0
estado="$(dirname "$comum")/.claude"
grep -q '^## Containers[[:space:]]*$' "$estado/flow.md" 2>/dev/null || exit 0

dir="$estado/containers"
mkdir -p "$dir/presenca" 2>/dev/null || exit 0
presenca="$dir/presenca/$sessao"

case "$evento" in
  inicio | atividade)
    printf '%s\n' "$raiz" >"$presenca"
    pid="$(cat "$dir/monitor.pid" 2>/dev/null || true)"
    if [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
      nohup "$(dirname "$0")/monitor-containers.sh" "$estado" \
        >>"$dir/monitor.log" 2>&1 </dev/null &
    fi
    ;;
  fim)
    # /clear encerra e reabre a sessão: manter a presença evita parar tudo no meio.
    [ "$(campo reason)" = clear ] || rm -f "$presenca"
    ;;
esac
exit 0
