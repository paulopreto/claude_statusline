#!/usr/bin/env bash
# claude_statusline installer (macOS / Linux / WSL / Git Bash).
#   curl -fsSL https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.sh | bash
#   wget -qO- https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.sh | bash
# Options (pass after `bash -s --`):  --project   install into ./.claude/settings.json only
#                                     --uninstall restore backups / remove statusLine
# Env: SL_REF (branch/tag, default main), SL_BASE_URL (override download base).
set -euo pipefail

REPO="paulopreto/claude_statusline"
REF="${SL_REF:-main}"
BASE="${SL_BASE_URL:-https://raw.githubusercontent.com/$REPO/$REF}"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SCRIPT_DST="$CLAUDE_DIR/statusline.sh"
SETTINGS="$CLAUDE_DIR/settings.json"
MODE=install

for a in "$@"; do
  case "$a" in
    --project) SETTINGS="$PWD/.claude/settings.json" ;;
    --uninstall) MODE=uninstall ;;
    -h|--help) sed -n '2,8p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

say() { printf '==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

install_jq() { # best effort; uses sudo only when not root
  local S=""; [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1 && S="sudo"
  if command -v brew >/dev/null 2>&1; then brew install jq
  elif command -v apt-get >/dev/null 2>&1; then $S apt-get install -y jq
  elif command -v dnf >/dev/null 2>&1; then $S dnf install -y jq
  elif command -v pacman >/dev/null 2>&1; then $S pacman -S --noconfirm jq
  elif command -v apk >/dev/null 2>&1; then $S apk add jq
  elif command -v winget >/dev/null 2>&1; then winget install -e --id jqlang.jq
  else return 1; fi
}
if ! command -v jq >/dev/null 2>&1; then
  say "jq not found, trying to install it"
  install_jq || true
  command -v jq >/dev/null 2>&1 || die "jq is required and could not be installed automatically (macOS: brew install jq | Debian/Ubuntu: sudo apt install jq | Windows: winget install jqlang.jq)"
fi

fetch() { # fetch URL DEST
  if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then wget -qO "$2" "$1"
  else die "curl or wget is required"; fi
}

STAMP=$(date +%Y%m%d%H%M%S)

if [ "$MODE" = uninstall ]; then
  if [ -f "$SETTINGS" ]; then
    cp "$SETTINGS" "$SETTINGS.bak-uninstall-$STAMP"
    tmp=$(mktemp); jq 'del(.statusLine)' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
    say "removed statusLine from $SETTINGS (backup: $SETTINGS.bak-uninstall-$STAMP)"
  fi
  [ -f "$SCRIPT_DST" ] && rm -f "$SCRIPT_DST" && say "removed $SCRIPT_DST"
  exit 0
fi

mkdir -p "$CLAUDE_DIR" "$(dirname "$SETTINGS")"

# script: use the local copy when run from a clone, otherwise download
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); fi
[ -f "$SCRIPT_DST" ] && cp "$SCRIPT_DST" "$SCRIPT_DST.bak-$STAMP" && say "backup: $SCRIPT_DST.bak-$STAMP"
if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/statusline.sh" ]; then
  cp "$SRC_DIR/statusline.sh" "$SCRIPT_DST"
else
  say "downloading statusline.sh from $BASE"
  fetch "$BASE/statusline.sh" "$SCRIPT_DST"
fi
head -n 1 "$SCRIPT_DST" | grep -q '^#!' || die "downloaded file does not look like a script"
chmod +x "$SCRIPT_DST"

# settings.json: merge only the statusLine key
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
cp "$SETTINGS" "$SETTINGS.bak-$STAMP"
tmp=$(mktemp)
jq --arg cmd "bash $SCRIPT_DST" \
  '.statusLine = {"type":"command","command":$cmd,"refreshInterval":2}' "$SETTINGS" > "$tmp" \
  || { rm -f "$tmp"; die "could not parse $SETTINGS (left untouched)"; }
mv "$tmp" "$SETTINGS"

say "installed: $SCRIPT_DST"
say "settings:  $SETTINGS (backup: $SETTINGS.bak-$STAMP)"
say "Send a message in Claude Code (or run /compact) to see the panel. Disable emojis with SL_NOEMOJI=1."
