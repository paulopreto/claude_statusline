# claude_statusline

[![ci](https://github.com/paulopreto/claude_statusline/actions/workflows/ci.yml/badge.svg)](https://github.com/paulopreto/claude_statusline/actions/workflows/ci.yml) ![license](https://img.shields.io/badge/license-MIT-green) ![shell](https://img.shields.io/badge/shell-bash-blue)

A column-based status line for [Claude Code](https://code.claude.com): context window usage,
5h / 7d rate limits with reset timers, session cost, and the model used by every subagent.

```
⠧ 🧠 Opus 5.5 · 🔥high · 📁 myproject · ⏰ 12m05s
📊 Context              🕔 Limits                   💰 Usage
████░░░░░░ 45%          🟢 5h █░░░░░ 30% ⏳1h56m    US$ 1.23
90k/200k 🟢 warning     🔴 7d █████░ 85% ⏳2d07h    📦 cache 4m10s
🤖 Subagents (1 active)                 🧮 Models used
🟢 🟠 haiku-5-5 executor Fix lint       🟠 haiku-5-5 23 msg 611k tok
⚪ 🟣 sonnet-5-5 statusline-se… Config  🟣 sonnet-5-5 74 msg 452k tok
```

Green/yellow/red at <50 % / 50-79 % / ≥80 %. Context shows `warning` from 40 % and `compact!` from 60 %.

## Install

**macOS / Linux / WSL / Git Bash**

```bash
curl -fsSL https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.sh | bash
# or
wget -qO- https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.sh | bash
```

**Windows PowerShell**

```powershell
irm https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.ps1 | iex
```

**From a clone**

```bash
git clone https://github.com/paulopreto/claude_statusline && cd claude_statusline && bash install.sh
```

Options: `--project` (bash) / `-Project` (PowerShell) installs into `./.claude/settings.json` only;
`--uninstall` / `-Uninstall` removes it. Passing options through a pipe:

```bash
curl -fsSL https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.sh | bash -s -- --project
```

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.ps1))) -Project
```

`SL_REF=<tag>` pins a release. The installers back up `statusline.sh` and `settings.json`, and touch
only the `statusLine` key.

## Why this one

| | claude_statusline | typical statuslines |
|---|---|---|
| 5h / 7d rate limits with reset countdown | yes | rare |
| Model used by each subagent + state | yes | no |
| Per-model message/token totals | yes | no |
| Dependencies | bash + jq | often Node/npm |

## Customize

- `SL_NOEMOJI=1` plain symbols. Set `refreshInterval` in `settings.json` (default 2 s; 5 is lighter on CPU).
- `SL_NOACCOUNT=1` hides the account segment; `SL_HIDE_EMAIL=1` shows only the plan (for screen recordings).
- The account (`👤 you@domain (Pro)`) is read locally from `oauthAccount` in `~/.claude.json`
  (or `$CLAUDE_CONFIG_DIR/.claude.json` when that variable is set, or `SL_CLAUDE_JSON`) with a 30 s cache. Nothing is written or sent.
- Edit `~/.claude/statusline.sh`: colors in `color()`, thresholds in `sem()`, columns near `# ---------- columns`.

## Requirements

- `bash` and [`jq`](https://jqlang.org); the installers try to install `jq` for you (brew, apt, dnf, pacman, apk, winget)
- A UTF-8 terminal with emoji support (`SL_NOEMOJI=1` disables emojis)
- Claude Code with `statusLine` support; the panel needs ≥ 90 columns (otherwise it stacks)

After installing, send a message or run `/compact`. If the line stays blank, accept the workspace
trust prompt for the folder or run `claude --debug` and search for "Status line".

## Notes

- Subagent state and model are read from the session transcript folder
  (`<session>/subagents/*.meta.json`), an internal format that may change between Claude Code versions.
- Rate limits only exist for subscription plans.
- Review scripts before piping them to a shell. License: MIT.
