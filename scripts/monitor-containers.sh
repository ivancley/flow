#!/usr/bin/env bash
# Monitor de containers do flow — um por repositório, iniciado pelo containers-hook.sh.
# Uso: monitor-containers.sh <estado>   (<estado> = .claude/ do checkout principal)
#
# A cada volta:
#   worktree com sessão  → para o container ocioso há "Parar ociosos após" min (fora de Manter:)
#   worktree sem sessão  → para todos os containers dele
#   nenhuma sessão viva  → para o que restou e sai
# Só toca containers cujo working_dir do compose está num worktree do repositório.
set -u

estado="${1:?uso: monitor-containers.sh <estado>}"
dir="$estado/containers"
flow="$estado/flow.md"
principal="$(dirname "$estado")"

INTERVALO="${FLOW_CONTAINERS_INTERVALO:-60}" # segundos entre voltas
CPU_MIN="${FLOW_CONTAINERS_CPU:-1.0}"        # % de CPU acima disso = em uso
REDE_MIN="${FLOW_CONTAINERS_REDE:-4096}"     # bytes de rede por volta acima disso = em uso

mkdir -p "$dir/presenca" "$dir/amostras"

# Um monitor por repositório.
trava="$dir/monitor.trava"
if ! mkdir "$trava" 2>/dev/null; then
  pid="$(cat "$dir/monitor.pid" 2>/dev/null || true)"
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then exit 0; fi
  rm -rf "$trava"
  mkdir "$trava" 2>/dev/null || exit 0
fi
echo $$ >"$dir/monitor.pid"
limpar() { rm -rf "$trava" "$dir/monitor.pid" "$dir/.ps" "$dir/.stats"; }
trap limpar EXIT
trap 'exit 0' INT TERM HUP

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

if [ "$(uname)" = Darwin ]; then
  mtime() { stat -f %m "$1" 2>/dev/null || echo 0; }
else
  mtime() { stat -c %Y "$1" 2>/dev/null || echo 0; }
fi

# Valor da linha "- <chave>: <valor>" dentro da seção ## Containers do flow.md.
config() {
  awk -v chave="- $1:" '
    /^## / { dentro = ($0 ~ /^## Containers[[:space:]]*$/); next }
    dentro && index($0, chave) == 1 { sub(/^[^:]*:[[:space:]]*/, ""); print; exit }
  ' "$flow"
}
minutos() {
  local v
  v="$(config "$1" | grep -oE '[0-9]+' | head -n 1)"
  echo "${v:-$2}"
}

# "1.2kB / 3.4MB" → total de bytes.
bytes() {
  printf '%s\n' "$1" | awk -F' / ' '
    function b(s,   n, u) {
      n = s + 0; u = s; gsub(/[0-9.[:space:]]/, "", u)
      if (u == "kB" || u == "KB" || u == "KiB") n *= 1024
      else if (u == "MB" || u == "MiB") n *= 1048576
      else if (u == "GB" || u == "GiB") n *= 1073741824
      return n
    }
    { printf "%.0f\n", b($1) + b($2) }'
}

# Worktree dono de um working_dir: o caminho de worktree mais longo que o prefixa.
dono() {
  local wd="$1" melhor="" w
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    case "$wd/" in
      "$w"/*) [ "${#w}" -gt "${#melhor}" ] && melhor="$w" ;;
    esac
  done <<EOF
$worktrees
EOF
  printf '%s' "$melhor"
}

parar() { # <id> <worktree> <serviço> <motivo>
  if docker stop "$1" </dev/null >/dev/null 2>&1; then
    printf '%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M')" "$2" "$3" "$4" >>"$dir/paradas.log"
    rm -f "$dir/amostras/$1"
  else
    log "falhou ao parar $3 ($1) em $2"
  fi
}

log "monitor iniciado (pid $$) para $principal"

while :; do
  grep -q '^## Containers[[:space:]]*$' "$flow" 2>/dev/null || { log "seção ## Containers ausente; saindo"; exit 0; }
  ocioso=$(($(minutos "Parar ociosos após" 30) * 60))
  inativa=$(($(minutos "Sessão inativa após" 60) * 60))
  manter=" $(config Manter | tr ',' ' ' | tr -s ' ') "
  agora="$(date +%s)"

  # Sessões vivas → worktrees com sessão.
  ativos=""
  for p in "$dir"/presenca/*; do
    [ -f "$p" ] || continue
    if [ $((agora - $(mtime "$p"))) -gt "$inativa" ]; then rm -f "$p"; continue; fi
    ativos="$ativos$(cat "$p")
"
  done

  worktrees="$(git -C "$principal" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')"
  [ -n "$worktrees" ] || worktrees="$principal"

  if ! docker ps --format '{{.ID}}	{{.Label "com.docker.compose.project.working_dir"}}	{{.Label "com.docker.compose.service"}}' >"$dir/.ps" 2>/dev/null ||
    ! docker stats --no-stream --format '{{.ID}}	{{.CPUPerc}}	{{.NetIO}}' >"$dir/.stats" 2>/dev/null; then
    log "docker não respondeu"
    [ -n "$ativos" ] || exit 0
    sleep "$INTERVALO"
    continue
  fi

  while IFS='	' read -r id wd servico; do
    [ -n "$id" ] && [ -n "$wd" ] || continue
    wt="$(dono "$wd")"
    [ -n "$wt" ] || continue

    linha="$(grep "^$id	" "$dir/.stats" | head -n 1)"
    cpu="$(printf '%s' "$linha" | cut -f2 | tr -d '%')"
    rede="$(bytes "$(printf '%s' "$linha" | cut -f3)")"
    amostra="$dir/amostras/$id"
    if [ -f "$amostra" ]; then
      read -r ultimo anterior <"$amostra"
    else
      ultimo="$agora" anterior="$rede"
    fi
    if awk -v c="${cpu:-0}" -v m="$CPU_MIN" 'BEGIN { exit !(c + 0 > m + 0) }' ||
      [ $((rede - anterior)) -gt "$REDE_MIN" ]; then
      ultimo="$agora"
    fi
    echo "$ultimo $rede" >"$amostra"

    if printf '%s' "$ativos" | grep -Fxq "$wt"; then
      case "$manter" in *" $servico "*) continue ;; esac
      parado=$((agora - ultimo))
      [ "$parado" -ge "$ocioso" ] || continue
      parar "$id" "$wt" "$servico" "ocioso há $((parado / 60)) min"
    else
      parar "$id" "$wt" "$servico" "worktree sem sessão ativa"
    fi
  done <"$dir/.ps"

  # Amostras de containers que não estão mais rodando.
  for a in "$dir"/amostras/*; do
    [ -f "$a" ] || continue
    grep -q "^$(basename "$a")	" "$dir/.ps" || rm -f "$a"
  done

  # Log de paradas: guarda as últimas 500.
  if [ -f "$dir/paradas.log" ] && [ "$(wc -l <"$dir/paradas.log")" -gt 1000 ]; then
    tail -n 500 "$dir/paradas.log" >"$dir/paradas.log.tmp" && mv "$dir/paradas.log.tmp" "$dir/paradas.log"
  fi

  [ -n "$ativos" ] || { log "nenhuma sessão ativa; saindo"; exit 0; }
  sleep "$INTERVALO"
done
