#!/usr/bin/env bash
# Hook PreToolUse(Read) do flow: no modo autônomo, barra a leitura de arquivo grande inteiro
# quando o arquivo não está nas tarefas da fatia atual. Cada leitura fica no contexto e é
# reenviada em todas as chamadas seguintes da sessão; `grep -n` + leitura por intervalo resolvem.
#
# Só age com FLOW_AUTONOMO=1 (posto pelo autonomo.sh). Recebe o JSON do hook no stdin.
# Sai com 2 e o motivo no stderr para negar; 0 para deixar passar.
set -u

[ "${FLOW_AUTONOMO:-}" = 1 ] || exit 0

TETO="${FLOW_LEITURA_MAX:-400}"
entrada="$(cat 2>/dev/null || true)"

if command -v jq >/dev/null 2>&1; then
  arquivo="$(printf '%s' "$entrada" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
  limite="$(printf '%s' "$entrada" | jq -r '.tool_input.limit // empty' 2>/dev/null)"
else
  arquivo="$(printf '%s' "$entrada" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
  limite="$(printf '%s' "$entrada" | sed -n 's/.*"limit"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n1)"
fi

[ -n "$arquivo" ] && [ -f "$arquivo" ] || exit 0

case "$arquivo" in
  *.png | *.jpg | *.jpeg | *.gif | *.webp | *.pdf | *.ipynb) exit 0 ;;
esac

linhas="$(wc -l <"$arquivo" 2>/dev/null | tr -d ' ')"
[ -n "$linhas" ] || exit 0

# Quantas linhas esta chamada traria para o contexto.
pedido="$linhas"
if [ -n "$limite" ] && [ "$limite" -lt "$linhas" ] 2>/dev/null; then pedido="$limite"; fi
[ "$pedido" -le "$TETO" ] && exit 0

# Arquivo citado nas tarefas da fatia atual vai ser editado: pode ser lido inteiro.
estado="${FLOW_ESTADO:-}"
slug="${FLOW_SLUG:-}"
if [ -n "$estado" ] && [ -n "$slug" ] && [ -f "$estado/changes/$slug/fatias.md" ]; then
  fatia="$(sed -nE 's/^([0-9]+)\. .* — (pendente|em andamento).*/\1/p' "$estado/changes/$slug/status.md" 2>/dev/null | head -n1)"
  # Caminho real (sem symlink) e raiz do repositório do próprio arquivo: vale em worktree também.
  dir="$(cd "$(dirname "$arquivo")" 2>/dev/null && pwd -P)"
  real="$dir/$(basename "$arquivo")"
  raiz="$(git -C "${dir:-.}" rev-parse --show-toplevel 2>/dev/null || true)"
  rel="${real#"$raiz"/}"
  if [ -n "$fatia" ] && [ -n "$raiz" ] && [ "$rel" != "$real" ]; then
    if awk -v n="$fatia" '
          /^## / { dentro = ($0 ~ "^## Fatia " n "( |$)"); next }
          dentro && /^- \[[ xX]\]/ { print }
        ' "$estado/changes/$slug/fatias.md" | grep -qF "\`$rel\`"; then
      exit 0
    fi
  fi
fi

{
  echo "flow: leitura barrada — $(basename "$arquivo") tem $linhas linhas e não está nas tarefas da fatia atual."
  echo "Cada leitura fica no contexto e é paga em todas as chamadas seguintes."
  echo "Ache o trecho com 'grep -n' e leia com offset e limit (até $TETO linhas por chamada)."
  echo "Se o arquivo vai ser apagado, não precisa ser lido: 'grep -rn' acha quem o referencia."
} >&2
exit 2
