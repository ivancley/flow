#!/usr/bin/env bash
# Implementa uma fila de changes do flow sem ninguém na frente do computador.
# Cada fatia roda numa sessão nova do Claude Code (contexto limpo), em modo autônomo.
#
# Uso: autonomo.sh [opções] <caminho-do-projeto> <slug> [<slug> ...]
#
# Opções:
#   --model <id>       modelo repassado ao `claude -p` (padrão: o do `claude` da linha de comando)
#                      (uma fatia com a linha **Modelo**: no fatias.md usa o dela)
#   --max-turns <n>    teto de turnos por sessão (padrão: 80); estourar = fatia grande demais
#   --com-mcp          mantém os servidores MCP configurados (padrão: a sessão roda sem eles,
#                      porque as ferramentas deles entram no contexto de toda chamada)
#   --esperar          ao bater no limite de uso, dorme até a janela renovar e retoma sozinho
#   --ate-fatia <n>    para cada change depois de concluir a fatia n (as seguintes ficam pendentes);
#                      vale também para o --estimar
#   --estimar          só imprime a estimativa de arquivos e tokens por fatia pendente e sai
#
# Ambiente:
#   FLOW_PLUGIN_DIR    pasta de uma cópia de desenvolvimento do plugin: as sessões a carregam com
#                      --plugin-dir. Desative o plugin instalado enquanto testa a cópia — com os
#                      dois carregados, os hooks rodam duas vezes e não há garantia de qual
#                      flow:implement-autonomo responde.
#
# Gerado pela skill /flow:autonomo, que confere as pré-condições e monta a fila.

set -uo pipefail

MODELO=""
MAX_TURNOS=80
ESPERAR=0
COM_MCP=0
SO_ESTIMAR=0
ATE_FATIA=""
TETO_ARQUIVOS=15

# Estimativa: tokens processados por sessão ≈ BASE + POR_ARQUIVO × arquivos (milhões, quase tudo
# leitura de cache). Ponto de partida: uma sessão real de ~40 arquivos → ~26 milhões, ≈ metade da
# janela de uso de 5 horas daquela conta. Cada sessão concluída grava o consumo real em
# <estado>/autonomo/medidas.tsv; com 3 ou mais medidas, a estimativa é corrigida pela razão
# real/estimado delas. É ordem de grandeza, não promessa.
EST_BASE=2
EST_POR_ARQUIVO=0.5

uso() {
  echo "uso: $0 [--model <id>] [--max-turns <n>] [--esperar] [--com-mcp] [--ate-fatia <n>] [--estimar] <caminho-do-projeto> <slug> [<slug> ...]" >&2
  exit 2
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --model) [ "$#" -ge 2 ] || uso; MODELO="$2"; shift 2 ;;
    --max-turns) [ "$#" -ge 2 ] || uso; MAX_TURNOS="$2"; shift 2 ;;
    --esperar) ESPERAR=1; shift ;;
    --com-mcp) COM_MCP=1; shift ;;
    --ate-fatia) [ "$#" -ge 2 ] || uso; ATE_FATIA="$2"; shift 2 ;;
    --estimar) SO_ESTIMAR=1; shift ;;
    --) shift; break ;;
    -*) echo "opção desconhecida: $1" >&2; uso ;;
    *) break ;;
  esac
done

[ "$#" -ge 2 ] || uso
case "$ATE_FATIA" in
  *[!0-9]*) echo "--ate-fatia precisa de um número de fatia: $ATE_FATIA" >&2; uso ;;
esac

PROJETO="$(cd "$1" && pwd)" || { echo "projeto não encontrado: $1" >&2; exit 2; }
shift
FILA=("$@")

git -C "$PROJETO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "$PROJETO não é um repositório git" >&2; exit 2; }

COMUM="$(git -C "$PROJETO" rev-parse --path-format=absolute --git-common-dir)"
ESTADO="$(dirname "$COMUM")/.claude"
MEDIDAS="$ESTADO/autonomo/medidas.tsv"

# --- leitura do status.md e do fatias.md -----------------------------------------------------

campo() { # campo <arquivo> <nome> → valor da linha "Nome: valor"
  sed -n "s/^$2: *//p" "$1" | head -n1
}

concluidas() { # número de fatias concluídas no índice
  grep -cE '^[0-9]+\. .* — concluída' "$1" || true
}

pendentes() { # número de fatias ainda não concluídas no índice
  grep -cE '^[0-9]+\. .* — (pendente|em andamento)' "$1" || true
}

numeros_pendentes() { # números das fatias não concluídas, um por linha
  sed -nE 's/^([0-9]+)\. .* — (pendente|em andamento).*/\1/p' "$1"
}

arquivos_da_fatia() { # arquivos_da_fatia <fatias.md> <N> → arquivos tocados pela fatia N
  awk -v n="$2" '
    /^## / { dentro = ($0 ~ "^## Fatia " n "( |$)"); next }
    !dentro { next }
    /^\*\*Arquivos\*\*:/ { gsub(/[^0-9]/, ""); declarado = $0 + 0; next }
    /^- \[[ xX]\]/ {
      linha = $0
      while (match(linha, /`[^` ]+`/)) {
        t = substr(linha, RSTART + 1, RLENGTH - 2)
        linha = substr(linha, RSTART + RLENGTH)
        if (t ~ /\// || t ~ /\.[A-Za-z0-9]+$/) vistos[t] = 1
      }
    }
    END {
      c = 0; for (k in vistos) c++
      print (declarado > c ? declarado : c)
    }
  ' "$1"
}

modelo_da_fatia() { # modelo_da_fatia <fatias.md> <N> → valor da linha **Modelo**: da fatia, se houver
  awk -v n="$2" '
    /^## / { dentro = ($0 ~ "^## Fatia " n "( |$)"); next }
    dentro && /^\*\*Modelo\*\*:/ {
      sub(/^\*\*Modelo\*\*:[ \t]*/, ""); sub(/[ \t]+$/, "")
      if ($0 !~ /[<> ]/ && $0 != "") print
      exit
    }
  ' "$1"
}

estimar_bruto() { # estimar_bruto <arquivos> → milhões de tokens pela fórmula, sem calibração
  awk -v a="$1" -v b="$EST_BASE" -v p="$EST_POR_ARQUIVO" 'BEGIN { printf "%.1f", b + p * a }'
}

# Fator de calibração: razão entre o consumo real e o estimado nas sessões que concluíram a fatia.
# Colunas do medidas.tsv: data, slug, fatia, arquivos, modelo, turnos, tokens, estimado (M), resultado.
FATOR=1
N_MEDIDAS=0
if [ -f "$MEDIDAS" ]; then
  read -r FATOR N_MEDIDAS <<EOF_FATOR
$(awk -F'\t' '$9 == "concluída" && $7 > 0 && $8 > 0 { real += $7 / 1000000; est += $8; n++ }
    END {
      f = (n >= 3 && est > 0) ? real / est : 1
      if (f < 0.3) f = 0.3; if (f > 3) f = 3
      printf "%.2f %d", f, n
    }' "$MEDIDAS")
EOF_FATOR
fi

estimar_tokens() { # estimar_tokens <arquivos> → milhões de tokens, calibrado pelas medidas
  awk -v a="$1" -v b="$EST_BASE" -v p="$EST_POR_ARQUIVO" -v f="$FATOR" 'BEGIN { printf "%.1f", (b + p * a) * f }'
}

estimar_change() { # imprime a estimativa da change; devolve 1 se alguma fatia passa do teto
  local slug="$1" status="$ESTADO/changes/$1/status.md" fatias="$ESTADO/changes/$1/fatias.md"
  local n arq tok total=0 grande=0
  [ -f "$status" ] && [ -f "$fatias" ] || { echo "  $slug: status.md ou fatias.md não encontrado"; return 1; }
  echo "  $slug:"
  for n in $(numeros_pendentes "$status"); do
    if [ -n "$ATE_FATIA" ] && [ "$n" -gt "$ATE_FATIA" ]; then
      echo "    (fatias depois da $ATE_FATIA ficam de fora: --ate-fatia)"; break
    fi
    arq="$(arquivos_da_fatia "$fatias" "$n")"
    tok="$(estimar_tokens "$arq")"
    total="$(awk -v t="$total" -v x="$tok" 'BEGIN { print t + x }')"
    if [ "$arq" -gt "$TETO_ARQUIVOS" ]; then
      echo "    fatia $n — $arq arquivos — ~${tok}M tokens ⚠️  grande demais para uma sessão; recorte com /plan"
      grande=1
    else
      echo "    fatia $n — $arq arquivos — ~${tok}M tokens"
    fi
  done
  echo "    total: ~${total}M tokens"
  return "$grande"
}

estimar_fila() {
  local s ok=0
  echo "Estimativa (tokens processados por sessão, quase todos leitura de cache; ~26M ≈ metade de"
  echo "uma janela de uso de 5 horas na conta em que foi medida — varia com o plano):"
  if [ "$N_MEDIDAS" -ge 3 ]; then
    echo "(calibrada com $N_MEDIDAS sessões deste projeto: fator $FATOR sobre a fórmula)"
  else
    echo "(ainda sem calibração: $N_MEDIDAS de 3 sessões medidas neste projeto)"
  fi
  for s in "${FILA[@]}"; do estimar_change "$s" || ok=1; done
  return "$ok"
}

if [ "$SO_ESTIMAR" -eq 1 ]; then
  estimar_fila
  exit $?
fi

command -v claude >/dev/null || { echo "comando 'claude' não encontrado no PATH" >&2; exit 2; }

mkdir -p "$ESTADO/autonomo"
CARIMBO="$(date +%Y-%m-%d-%H%M%S)"
LOG="$ESTADO/autonomo/$CARIMBO.log"

echo "⚠️  Este script roda o Claude Code SEM pedir permissões (--dangerously-skip-permissions)."
echo "   Recomendado: rodar dentro de um container ou VM descartável."
echo "   Ele divide o mesmo limite de uso das suas conversas: evite rodar com outra sessão pesada."
echo "   Log: $LOG"
[ -n "${FLOW_PLUGIN_DIR:-}" ] && echo "   Cópia de desenvolvimento do plugin: $FLOW_PLUGIN_DIR (desative o instalado)"
[ -n "$ATE_FATIA" ] && echo "   Cada change para depois da fatia $ATE_FATIA."
echo

log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }

estimar_fila | tee -a "$LOG"
echo | tee -a "$LOG"

# --- estado da árvore -----------------------------------------------------------------------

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

guardar() { # guardar <slug> <motivo> → stash do trabalho incompleto; imprime o nome do stash
  local msg="flow autonomo $1: $2 ($(date '+%F %H:%M'))" excluir=()
  # .claude/ é estado local e não pode ir para o stash. Ignorado pelo git, o -u já o deixa de fora
  # (e o pathspec de exclusão sobre um caminho ignorado faz o stash falhar pela metade).
  git -C "$PROJETO" check-ignore -q .claude || excluir=(-- . ':(exclude).claude')
  if git -C "$PROJETO" stash push -u -m "$msg" ${excluir[@]+"${excluir[@]}"} >>"$LOG" 2>&1 && arvore_limpa; then
    echo "$msg"
  else
    echo ""
  fi
}

# --- leitura da sessão (stream-json) --------------------------------------------------------

limite_de_uso() { # limite_de_uso <sessao.jsonl> → imprime a hora da volta se bateu no limite
  # Só o fim do fluxo e o stderr: o meio pode ter texto de arquivos lidos pela sessão.
  local linha
  linha="$( { tail -n 3 "$1"; cat "$1.err" 2>/dev/null; } | grep -ioE "(session|usage|weekly) limit[^\"]*" | head -n1)"
  [ -n "$linha" ] || return 1
  echo "$linha" | grep -oiE 'resets? (at )?[0-9]{1,2}(:[0-9]{2})? ?([ap]m)?' | head -n1 \
    | sed -E 's/^[Rr]esets? (at )?//' || true
  return 0
}

estourou_turnos() { grep -q '"subtype":"error_max_turns"' "$1"; }

resumir_sessao() { # resumir_sessao <sessao.jsonl> → linhas para o log
  local arq="$1"
  if command -v jq >/dev/null; then
    jq -r 'select(.type == "system" and .subtype == "init") | "  id da sessão: \(.session_id)"' "$arq" 2>/dev/null | head -n1
    jq -r 'select(.type == "result") |
      "  turnos: \(.num_turns // "?") · entrada: \(.usage.input_tokens // 0) · cache lido: \(.usage.cache_read_input_tokens // 0) · cache gravado: \(.usage.cache_creation_input_tokens // 0) · saída: \(.usage.output_tokens // 0)" +
      (if .total_cost_usd then " · custo: US$ \(.total_cost_usd)" else "" end),
      "  resposta final: \((.result // "") | gsub("\n"; " ") | .[0:400])"' "$arq" 2>/dev/null
    local ferramentas
    ferramentas="$(jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use") | .name' "$arq" 2>/dev/null \
      | sort | uniq -c | sort -rn | head -n6 | awk '{ printf "%s%s×%s", (NR > 1 ? ", " : ""), $2, $1 }')"
    [ -n "$ferramentas" ] && echo "  ferramentas: $ferramentas"
  else
    local id
    id="$(grep -oE '"session_id":"[^"]+"' "$arq" | head -n1 | cut -d'"' -f4)"
    echo "  id da sessão: ${id:-?} (instale jq para ver tokens e ferramentas)"
  fi
}

medir_sessao() { # medir_sessao <sessao.jsonl> → "<turnos> <tokens>" (vazio sem jq ou sem resultado)
  command -v jq >/dev/null || return 0
  jq -r 'select(.type == "result") |
    "\(.num_turns // 0) \((.usage.input_tokens // 0) + (.usage.cache_read_input_tokens // 0) + (.usage.cache_creation_input_tokens // 0) + (.usage.output_tokens // 0))"' \
    "$1" 2>/dev/null | tail -n1
}

registrar_medida() { # registrar_medida <slug> <fatia> <arquivos> <modelo> <sessao.jsonl> <resultado>
  local turnos tokens
  read -r turnos tokens <<EOF_MEDIDA
$(medir_sessao "$5")
EOF_MEDIDA
  [ -n "${tokens:-}" ] || return 0
  [ -f "$MEDIDAS" ] || printf 'data\tslug\tfatia\tarquivos\tmodelo\tturnos\ttokens\testimado_M\tresultado\n' >"$MEDIDAS"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$(date +%F)" "$1" "$2" "$3" "${4:-padrão}" "$turnos" "$tokens" "$(estimar_bruto "$3")" "$6" >>"$MEDIDAS"
  log "  medido: $(awk -v t="$tokens" 'BEGIN { printf "%.1f", t / 1000000 }')M tokens (estimado: $(estimar_tokens "$3")M, $3 arquivos)"
}

segundos_ate() { # segundos_ate "11:30am" → segundos até a próxima ocorrência dessa hora
  local h="$1" alvo agora
  h="$(echo "$h" | tr '[:upper:]' '[:lower:]' | tr -d ' ')"
  [[ "$h" == *:* ]] || h="$(echo "$h" | sed -E 's/^([0-9]+)/\1:00/')"
  agora="$(date +%s)"
  if date -d "today $h" +%s >/dev/null 2>&1; then           # GNU
    alvo="$(date -d "today $h" +%s)"
  elif [[ "$h" == *m ]]; then                                 # BSD, 12 horas
    alvo="$(date -j -f "%Y-%m-%d %I:%M%p" "$(date +%Y-%m-%d) $h" +%s 2>/dev/null)"
  else                                                        # BSD, 24 horas
    alvo="$(date -j -f "%Y-%m-%d %H:%M" "$(date +%Y-%m-%d) $h" +%s 2>/dev/null)"
  fi
  [ -n "${alvo:-}" ] || return 1
  [ "$alvo" -gt "$agora" ] || alvo=$((alvo + 86400))
  echo $((alvo - agora + 120))   # dois minutos de folga
}

# --- fila -----------------------------------------------------------------------------------

CONCLUIDAS=()
BLOQUEADAS=()
NAO_INICIADAS=()
PARAR_FILA=""
SESSAO_N=0

for SLUG in "${FILA[@]}"; do
  if [ -n "$PARAR_FILA" ]; then NAO_INICIADAS+=("$SLUG"); continue; fi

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

    if [ -n "$ATE_FATIA" ] && [ "$(numeros_pendentes "$STATUS" | head -n1)" -gt "$ATE_FATIA" ]; then
      log "--ate-fatia $ATE_FATIA: fatias até a $ATE_FATIA concluídas, a change para aqui"
      CONCLUIDAS+=("$SLUG (até a fatia $ATE_FATIA)"); break
    fi

    VOLTA=$((VOLTA + 1))
    if [ "$VOLTA" -gt "$MAX_VOLTAS" ]; then
      bloquear "$STATUS" "limite de $MAX_VOLTAS sessões atingido"
      BLOQUEADAS+=("$SLUG — limite de $MAX_VOLTAS sessões atingido"); break
    fi

    ANTES="$(concluidas "$STATUS")"
    SESSAO_N=$((SESSAO_N + 1))
    JSONL="$ESTADO/autonomo/$CARIMBO-sessao-$SESSAO_N.jsonl"
    FATIAS="$ESTADO/changes/$SLUG/fatias.md"
    FATIA_N="$(numeros_pendentes "$STATUS" | head -n1)"
    FATIA_ARQ=0; FATIA_MODELO="$MODELO"
    if [ -f "$FATIAS" ]; then
      FATIA_ARQ="$(arquivos_da_fatia "$FATIAS" "$FATIA_N")"
      M="$(modelo_da_fatia "$FATIAS" "$FATIA_N")"
      [ -n "$M" ] && FATIA_MODELO="$M"
    fi
    log "sessão $VOLTA ($SLUG, fatia $FATIA_N, modelo ${FATIA_MODELO:-padrão}) — concluídas até agora: $ANTES — fluxo em $JSONL"

    ARGS=(-p "Execute a skill flow:implement-autonomo com os argumentos: $SLUG"
          --dangerously-skip-permissions --output-format stream-json --verbose
          --max-turns "$MAX_TURNOS")
    [ -n "$FATIA_MODELO" ] && ARGS+=(--model "$FATIA_MODELO")
    [ "$COM_MCP" -eq 1 ] || ARGS+=(--strict-mcp-config)
    # Cópia de desenvolvimento: carrega este plugin (skill e ciclo) em vez do instalado.
    [ -n "${FLOW_PLUGIN_DIR:-}" ] && ARGS+=(--plugin-dir "$FLOW_PLUGIN_DIR")

    # FLOW_AUTONOMO liga o hook de leitura do plugin (scripts/leitura-hook.sh) nesta sessão.
    # A skill proíbe subagente no modo autônomo: no `claude -p` ele roda em segundo plano e é
    # morto 600 s depois do fim do turno. Se ainda assim um for chamado, o teto maior deixa ele
    # terminar o que estava escrevendo, em vez de largar arquivos pela metade para o stash.
    ( cd "$PROJETO" && FLOW_AUTONOMO=1 FLOW_SLUG="$SLUG" FLOW_ESTADO="$ESTADO" \
        CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS="${CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS:-1800000}" \
        claude "${ARGS[@]}" ) \
      >"$JSONL" 2>"$JSONL.err"
    CODIGO=$?
    cat "$JSONL.err" >>"$LOG"
    log "sessão $VOLTA terminou (código $CODIGO)"
    resumir_sessao "$JSONL" | tee -a "$LOG"

    if [ "$(concluidas "$STATUS")" -gt "$ANTES" ]; then
      registrar_medida "$SLUG" "$FATIA_N" "$FATIA_ARQ" "$FATIA_MODELO" "$JSONL" "concluída"
      continue
    fi
    if [ -n "$(campo "$STATUS" Bloqueio)" ]; then
      registrar_medida "$SLUG" "$FATIA_N" "$FATIA_ARQ" "$FATIA_MODELO" "$JSONL" "bloqueio"
      continue
    fi

    # A sessão não concluiu a fatia nem registrou bloqueio: descobre por quê.
    if VOLTA_AS="$(limite_de_uso "$JSONL")"; then
      VOLTA_AS="${VOLTA_AS:-hora não informada}"
      registrar_medida "$SLUG" "$FATIA_N" "$FATIA_ARQ" "$FATIA_MODELO" "$JSONL" "limite de uso"
      log "limite de uso atingido — volta às $VOLTA_AS"
      if [ "$ESPERAR" -eq 1 ] && ESPERA="$(segundos_ate "$VOLTA_AS")"; then
        log "--esperar: dormindo $((ESPERA / 60)) min e retomando a mesma fatia"
        sleep "$ESPERA"
        VOLTA=$((VOLTA - 1))   # a sessão interrompida não conta contra o teto
        continue
      fi
      STASH=""
      arvore_limpa || STASH="$(guardar "$SLUG" "sessão interrompida pelo limite de uso")"
      bloquear "$STATUS" "limite de uso atingido, volta às $VOLTA_AS${STASH:+; trabalho guardado no stash \"$STASH\"}"
      BLOQUEADAS+=("$SLUG — limite de uso atingido, volta às $VOLTA_AS")
      PARAR_FILA="$VOLTA_AS"
      break
    fi

    if estourou_turnos "$JSONL"; then
      registrar_medida "$SLUG" "$FATIA_N" "$FATIA_ARQ" "$FATIA_MODELO" "$JSONL" "limite de turnos"
      MOTIVO="fatia grande demais para uma sessão (passou de $MAX_TURNOS turnos); recorte com /plan"
    else
      MOTIVO="sessão terminou sem concluir fatia (ver $JSONL)"
    fi
    STASH=""
    arvore_limpa || STASH="$(guardar "$SLUG" "sessão interrompida")"
    if ! bloquear "$STATUS" "$MOTIVO${STASH:+; trabalho guardado no stash \"$STASH\"}"; then
      BLOQUEADAS+=("$SLUG — $MOTIVO (bloqueio não gravado)"); break
    fi
  done
done

# --- resumo ---------------------------------------------------------------------------------

{
  echo
  echo "===== resumo ====="
  if [ -n "$PARAR_FILA" ]; then
    echo "⏸  Fila parada: limite de uso atingido. A janela volta às $PARAR_FILA."
    echo "   Para retomar depois disso: rode /implement na change bloqueada (mostra o motivo, oferece"
    echo "   o stash pop e apaga o bloqueio) e lance de novo o mesmo comando — ou use --esperar."
  fi
  echo "Concluídas (falta o fechamento — rode /implement em cada uma):"
  [ "${#CONCLUIDAS[@]}" -eq 0 ] && echo "  nenhuma"
  for c in ${CONCLUIDAS[@]+"${CONCLUIDAS[@]}"}; do echo "  ✅ $c"; done
  echo "Bloqueadas (o motivo está no status.md; /implement mostra e retoma):"
  [ "${#BLOQUEADAS[@]}" -eq 0 ] && echo "  nenhuma"
  for b in ${BLOQUEADAS[@]+"${BLOQUEADAS[@]}"}; do echo "  ⛔ $b"; done
  if [ "${#NAO_INICIADAS[@]}" -gt 0 ]; then
    echo "Não iniciadas (a fila parou antes):"
    for n in "${NAO_INICIADAS[@]}"; do echo "  ⏭  $n"; done
  fi
  echo "Log: $LOG"
} | tee -a "$LOG"
