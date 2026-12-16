# Contributing

- Run `bash tests/run.sh` before opening a PR; CI also runs `shellcheck`.
- Try your change with `bash statusline.sh < tests/sample.json` at `COLUMNS=120` and `COLUMNS=60`, and with `SL_NOEMOJI=1`.
- The script must always exit 0 and never print errors into the status line.
- Good first issues: themes/colors, new columns, Linux/WSL terminal quirks.
