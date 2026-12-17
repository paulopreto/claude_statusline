# Changelog

## 1.1.0
- Account segment: e-mail and plan (Pro, Max, Team, Enterprise) read from `oauthAccount`, shown in the header (wide) or on its own line (stacked).
- `SL_NOACCOUNT=1` hides it; `SL_HIDE_EMAIL=1` shows only the plan. `SL_CLAUDE_JSON` overrides the account file.
- Smoke tests use a fictitious account fixture (`tests/sample_claude.json`).

## 1.0.0
- Column panel: context, 5h/7d limits with reset timers, cost, prompt-cache timer.
- Per-subagent model/state and per-model usage totals.
- Installers for bash and PowerShell, with backups and uninstall.
- MIT license, CI (shellcheck + smoke tests), English comments.
