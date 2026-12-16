#!/usr/bin/env bash
# Removes the statusline (statusLine key + ~/.claude/statusline.sh). Backups are kept.
exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/install.sh" --uninstall "$@"
