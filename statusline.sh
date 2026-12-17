#!/usr/bin/env bash
# Claude Code statusline: column panel. Input: JSON on stdin. Always exits 0.
# SL_NOEMOJI=1 disables emojis. SL_NOACCOUNT=1 hides the account; SL_HIDE_EMAIL=1 shows only the plan.
# SL_CLAUDE_JSON overrides the account file (default: $CLAUDE_CONFIG_DIR/.claude.json, else ~/.claude.json).
command -v jq >/dev/null 2>&1 || { echo "statusline: install jq"; exit 0; }
shopt -s extglob 2>/dev/null

# UTF-8 locale so ${#var} counts characters, not bytes
for L in en_US.UTF-8 C.UTF-8 pt_BR.UTF-8; do
  export LC_ALL=$L
  probe="█"; [ "${#probe}" -eq 1 ] && break
done

IN=$(cat)
N=$(date +%s)
E=$'\033'; R="${E}[0m"; DIM="${E}[2m"; B="${E}[1m"

# emojis (all 2 columns wide)
if [ -n "$SL_NOEMOJI" ]; then
  I_BRAIN=""; I_DIR=""; I_TIME=""; I_CTX=""; I_LIM=""; I_WEEK=""; I_RESET=""; I_COST=""; I_CACHE=""
  I_AG=""; I_MOD=""; I_GREEN="*"; I_YEL="*"; I_RED="*"; I_OFF="-"; I_FIRE=""; I_FAST=""; I_ACCT=""
  I_OPUS="*"; I_SON="*"; I_HAI="*"; I_OTH="*"
else
  I_BRAIN="🧠 "; I_DIR="📁 "; I_TIME="⏰ "; I_CTX="📊 "; I_LIM="🕔 "; I_WEEK="📅 "; I_RESET="⏳"
  I_COST="💰 "; I_CACHE="📦 "; I_AG="🤖 "; I_MOD="🧮 "; I_GREEN="🟢"; I_YEL="🟡"; I_RED="🔴"; I_OFF="⚪"; I_ACCT="👤 "
  I_FIRE="🔥"; I_FAST="⚡"; I_OPUS="🔵"; I_SON="🟣"; I_HAI="🟠"; I_OTH="🟤"
fi
EMLIST=("🧠" "📁" "⏰" "📊" "🕔" "📅" "⏳" "💰" "📦" "🤖" "🧮" "🟢" "🟡" "🔴" "⚪" "🔥" "⚡" "🔵" "🟣" "🟠" "🟤" "👤")

OUT=$(printf '%s' "$IN" | jq -r '
  def n: if . == null then "-" else tostring end;
  [ (.model.display_name | n),
    (.effort.level | n),
    (.fast_mode | n),
    ((.workspace.current_dir // .cwd) | n),
    ((.cost.total_duration_ms // 0) | floor | tostring),
    ((.cost.total_cost_usd // 0) | tostring),
    ((.context_window.used_percentage // -1) | floor | tostring),
    ((.context_window.context_window_size // 0) | tostring),
    (((.context_window.current_usage.input_tokens // 0)
      + (.context_window.current_usage.cache_creation_input_tokens // 0)
      + (.context_window.current_usage.cache_read_input_tokens // 0)) | tostring),
    ((.rate_limits.five_hour.used_percentage // -1) | floor | tostring),
    ((.rate_limits.five_hour.resets_at // 0) | floor | tostring),
    ((.rate_limits.seven_day.used_percentage // -1) | floor | tostring),
    ((.rate_limits.seven_day.resets_at // 0) | floor | tostring),
    (.session_id | n),
    (.transcript_path | n),
    ((.exceeds_200k_tokens // false) | tostring),
    ((.prompt_cache.expires_at // 0) | floor | tostring)
  ] | join("\u001f")' 2>/dev/null)

IFS=$'\037' read -r MODEL EFF FAST DIR DURMS COST PCT CSIZE CUSED FH FHR SD SDR SID TP OVER PCEXP <<<"$OUT"
MODEL=${MODEL:--}; PCT=${PCT:--1}; CSIZE=${CSIZE:-0}; CUSED=${CUSED:-0}
FH=${FH:--1}; SD=${SD:--1}; FHR=${FHR:-0}; SDR=${SDR:-0}; DURMS=${DURMS:-0}; PCEXP=${PCEXP:-0}

color() { if [ "$1" -ge 80 ]; then printf '%s[31m' "$E"; elif [ "$1" -ge 50 ]; then printf '%s[33m' "$E"; else printf '%s[32m' "$E"; fi; }
sem() { if [ "$1" -ge 80 ]; then printf '%s' "$I_RED"; elif [ "$1" -ge 50 ]; then printf '%s' "$I_YEL"; else printf '%s' "$I_GREEN"; fi; }
bar() { # bar PCT WIDTH
  local p=$1 w=${2:-12} f i o
  [ "$p" -lt 0 ] && p=0; [ "$p" -gt 100 ] && p=100
  f=$((p * w / 100)); o=$(color "$p")
  for ((i = 1; i <= w; i++)); do
    if [ "$i" -le "$f" ]; then o+="█"; else o+="${DIM}░${R}$(color "$p")"; fi
  done
  printf '%s%s' "$o" "$R"
}
dur() {
  local s=$1
  [ "$s" -lt 0 ] && s=0
  if [ "$s" -ge 86400 ]; then printf '%dd%02dh' $((s / 86400)) $((s % 86400 / 3600))
  elif [ "$s" -ge 3600 ]; then printf '%dh%02dm' $((s / 3600)) $((s % 3600 / 60))
  else printf '%dm%02ds' $((s / 60)) $((s % 60)); fi
}
tok() { local t=$1; if [ "$t" -ge 1000000 ]; then printf '%d.%dM' $((t / 1000000)) $((t % 1000000 / 100000)); elif [ "$t" -ge 1000 ]; then printf '%dk' $((t / 1000)); else printf '%d' "$t"; fi; }
trunc() { local s=$1 n=$2; if [ "${#s}" -gt "$n" ]; then printf '%s…' "${s:0:n-1}"; else printf '%s' "$s"; fi; }
vw() { # visible width: strip ANSI, emoji = 2 columns
  local p=${1//$'\033'\[*([0-9;])m/} t x extra=0
  for x in "${EMLIST[@]}"; do
    t=${p//"$x"/}; extra=$((extra + ${#p} - ${#t})); p=$t
  done
  printf '%d' $((${#p} + extra * 2))
}
pad() { # pad TEXT WIDTH
  local v; v=$(vw "$1"); local n=$(($2 - v)); [ "$n" -lt 0 ] && n=0
  printf '%s%*s' "$1" "$n" ""
}
fam() { case "$1" in *opus*) printf '%s' "$I_OPUS";; *sonnet*) printf '%s' "$I_SON";; *haiku*) printf '%s' "$I_HAI";; *) printf '%s' "$I_OTH";; esac; }
short() { local m=${1#claude-}; printf '%s' "$m"; }
plan_name() { # claude_pro -> Pro; unknown values -> text without the prefix, capitalised
  local s=${1#claude_} first
  case "$1" in
    claude_pro) printf 'Pro';; claude_max) printf 'Max';; claude_team) printf 'Team';;
    claude_enterprise) printf 'Enterprise';;
    "") ;;
    *) first=$(printf '%s' "${s:0:1}" | tr '[:lower:]' '[:upper:]'); printf '%s%s' "$first" "${s:1}";;
  esac
}

# ---------- subagent/model data (5 s cache) ----------
AGL=(); ML=(); AGACT=0
if [ "$TP" != "-" ] && [ -f "$TP" ]; then
  SUBD="${TP%.jsonl}/subagents"
  CF="${TMPDIR:-/tmp}/sl_v2_${SID//[^A-Za-z0-9_-]/_}"
  MT=0
  [ -f "$CF" ] && MT=$(stat -c %Y "$CF" 2>/dev/null || stat -f %m "$CF" 2>/dev/null || echo 0)
  if [ $((N - MT)) -ge 5 ]; then
    TMPF="$CF.$$"; : > "$TMPF"
    # subagents (8 most recent)
    while IFS= read -r meta; do
      [ -f "$meta" ] || continue
      base=${meta%.meta.json}; jl="$base.jsonl"
      INFO=$(jq -r '[(.finished // false | tostring), (.model // "-"), (.agentType // "-"), (.description // "-")] | join("\u001f")' "$meta" 2>/dev/null)
      IFS=$'\037' read -r FIN MMOD ATYPE ADESC <<<"$INFO"
      RM=""
      [ -f "$jl" ] && RM=$(tail -n 40 "$jl" | jq -r 'select(.message.model) | .message.model' 2>/dev/null | tail -n 1)
      MODA=${RM:-$MMOD}
      ST=done
      if [ "$FIN" != "true" ] && [ -f "$jl" ] && [ -n "$(find "$jl" -mmin -10 2>/dev/null)" ]; then ST=run; fi
      printf 'A\t%s\t%s\t%s\t%s\n' "$ST" "$MODA" "$ATYPE" "$ADESC" >> "$TMPF"
    done < <(ls -t "$SUBD"/*.meta.json 2>/dev/null | head -n 8)
    # totals per model (main + subagents)
    { cat "$TP"; cat "$SUBD"/*.jsonl 2>/dev/null; } | tail -n 2000 \
      | jq -Rr 'fromjson? | select(.message.usage and .message.model) | [.message.model, ((.message.usage.input_tokens // 0) + (.message.usage.output_tokens // 0) + (.message.usage.cache_creation_input_tokens // 0))] | @tsv' 2>/dev/null \
      | awk -F'\t' '{c[$1]++; t[$1]+=$2} END{for(k in c) printf "M\t%s\t%d\t%d\n", k, c[k], t[k]}' | sort -t$'\t' -k4 -nr >> "$TMPF"
    mv "$TMPF" "$CF" 2>/dev/null
  fi
  if [ -f "$CF" ]; then
    while IFS=$'\t' read -r K A1 A2 A3 A4; do
      case "$K" in
        A) AGL+=("$A1|$A2|$A3|$A4"); [ "$A1" = run ] && AGACT=$((AGACT + 1));;
        M) ML+=("$A1|$A2|$A3");;
      esac
    done < "$CF"
  fi
fi

# ---------- account (e-mail + plan from oauthAccount; read-only, 30 s cache) ----------
ACC_EMAIL=""; ACC_TYPE=""; ACCT=""
if [ -n "$SL_CLAUDE_JSON" ]; then ACC_FILE=$SL_CLAUDE_JSON
elif [ -n "$CLAUDE_CONFIG_DIR" ]; then ACC_FILE="$CLAUDE_CONFIG_DIR/.claude.json"
else ACC_FILE="$HOME/.claude.json"; fi
if [ -z "$SL_NOACCOUNT" ] && [ -f "$ACC_FILE" ]; then
  ACACHE="${TMPDIR:-/tmp}/sl_acc_$(printf '%s' "$ACC_FILE" | cksum | cut -d' ' -f1)"
  AMT=0
  [ -f "$ACACHE" ] && AMT=$(stat -c %Y "$ACACHE" 2>/dev/null || stat -f %m "$ACACHE" 2>/dev/null || echo 0)
  if [ $((N - AMT)) -ge 30 ]; then
    if jq -r '.oauthAccount | select(. != null) | [(.emailAddress // ""), (.organizationType // "")] | join("\u001f")' "$ACC_FILE" > "$ACACHE.$$" 2>/dev/null; then
      mv "$ACACHE.$$" "$ACACHE" 2>/dev/null
    else
      rm -f "$ACACHE.$$"
    fi
  fi
  if [ -f "$ACACHE" ]; then IFS=$'\037' read -r ACC_EMAIL ACC_TYPE < "$ACACHE"; fi
  if [ -n "$ACC_TYPE$ACC_EMAIL" ]; then
    PLAN_NAME=$(plan_name "$ACC_TYPE")
    if [ -n "$ACC_EMAIL" ] && [ -z "$SL_HIDE_EMAIL" ]; then ACCT=$(trunc "$ACC_EMAIL" 30); fi
    if [ -n "$PLAN_NAME" ]; then ACCT="${ACCT:+$ACCT }($PLAN_NAME)"; fi
  fi
fi

# ---------- texts ----------
SPIN=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
SP=${SPIN[$((N % 10))]}

CW=${COLUMNS:-0}
H="${E}[36m${SP}${R} ${I_BRAIN}${B}${MODEL}${R}"
[ "$EFF" != "-" ] && H+=" ${DIM}·${R} ${I_FIRE}${E}[35m${EFF}${R}"
[ "$FAST" = "true" ] && H+=" ${I_FAST}${E}[33mfast${R}"
[ "$DIR" != "-" ] && H+=" ${DIM}·${R} ${I_DIR}$(basename "$DIR")"
H+=" ${DIM}·${R} ${I_TIME}${E}[34m$(dur $((DURMS / 1000)))${R}"
if [ -n "$ACCT" ] && [ "$CW" -ge 90 ] 2>/dev/null; then H+=" ${DIM}·${R} ${I_ACCT}${ACCT}"; fi

if [ "$PCT" -ge 0 ]; then
  CTXB="$(bar "$PCT" 10) ${PCT}%"
  CTXN="$(tok "$CUSED")/$(tok "$CSIZE") $(sem "$PCT")"
  if [ "$PCT" -ge 60 ]; then CTXN+=" compact!"; elif [ "$PCT" -ge 40 ]; then CTXN+=" warning"; fi
  [ "$OVER" = "true" ] && CTXN+=" >200k"
else
  CTXB="${DIM}waiting for reply${R}"; CTXN=""
fi
LIM1=""; LIM2=""
[ "$FH" -ge 0 ] && LIM1="$(sem "$FH") 5h $(bar "$FH" 6) ${FH}% ${I_RESET}$(dur $((FHR - N)))"
[ "$SD" -ge 0 ] && LIM2="$(sem "$SD") 7d $(bar "$SD" 6) ${SD}% ${I_RESET}$(dur $((SDR - N)))"
[ -z "$LIM1$LIM2" ] && LIM1="${DIM}no limit data${R}"
CON1=""; CON2=""
if awk -v c="$COST" 'BEGIN{exit !(c+0>0)}'; then CON1="US\$ $(printf '%.2f' "$COST" 2>/dev/null)"; fi
[ "$PCEXP" -gt "$N" ] && CON2="${I_CACHE}cache $(dur $((PCEXP - N)))"
[ -z "$CON1" ] && CON1="${DIM}US\$ 0.00${R}"

# lists
AGOUT=(); n=0
for row in "${AGL[@]}"; do
  IFS='|' read -r ST MD TY DS <<<"$row"
  [ "$ST" = run ] && ic=$I_GREEN || ic=$I_OFF
  AGOUT+=("${ic} $(fam "$MD") $(trunc "$(short "$MD")" 11) $(trunc "$TY" 14) ${DIM}$(trunc "$DS" 20)${R}")
  n=$((n + 1)); [ "$n" -ge 4 ] && break
done
[ "${#AGOUT[@]}" -eq 0 ] && AGOUT+=("${DIM}no subagents this session${R}")
MLOUT=(); n=0
for row in "${ML[@]}"; do
  IFS='|' read -r MD CT TK <<<"$row"
  MLOUT+=("$(fam "$MD") $(trunc "$(short "$MD")" 11) ${CT} msg ${DIM}$(tok "$TK") tok${R}")
  n=$((n + 1)); [ "$n" -ge 4 ] && break
done
[ "${#MLOUT[@]}" -eq 0 ] && MLOUT+=("${DIM}no data${R}")

if [ "$CW" -ge 90 ] 2>/dev/null; then
  # ---------- columns ----------
  W=$(((CW - 4) / 3)); [ "$W" -lt 28 ] && W=28
  W2=$((W * 3 / 2))
  printf '%s\n' "$H"
  printf '%s%s%s\n' "$(pad "${B}${I_CTX}Context${R}" $W)" "$(pad "${B}${I_LIM}Limits${R}" $W)" "${B}${I_COST}Usage${R}"
  printf '%s%s%s\n' "$(pad "$CTXB" $W)" "$(pad "$LIM1" $W)" "$CON1"
  printf '%s%s%s\n' "$(pad "$CTXN" $W)" "$(pad "$LIM2" $W)" "$CON2"
  printf '%s%s\n' "$(pad "${B}${I_AG}Subagents${R} ${DIM}(${AGACT} active)${R}" $W2)" "${B}${I_MOD}Models used${R}"
  rows=${#AGOUT[@]}; [ "${#MLOUT[@]}" -gt "$rows" ] && rows=${#MLOUT[@]}
  for ((i = 0; i < rows; i++)); do
    printf '%s%s\n' "$(pad "${AGOUT[$i]:-}" $W2)" "${MLOUT[$i]:-}"
  done
else
  # ---------- stacked ----------
  printf '%s\n' "$H"
  [ -n "$ACCT" ] && printf '%s\n' "${I_ACCT}${ACCT}"
  printf '%s\n' "${I_CTX}ctx $CTXB $CTXN"
  [ -n "$LIM1" ] && printf '%s\n' "${I_LIM}$LIM1"
  [ -n "$LIM2" ] && printf '%s\n' "${I_WEEK}$LIM2"
  [ -n "$CON1$CON2" ] && printf '%s\n' "${I_COST}${CON1} ${CON2}"
  printf '%s\n' "${I_AG}subagents (${AGACT} active):"
  for l in "${AGOUT[@]}"; do printf '  %s\n' "$l"; done
  printf '%s\n' "${I_MOD}models:"
  for l in "${MLOUT[@]}"; do printf '  %s\n' "$l"; done
fi
exit 0
