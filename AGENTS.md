# Repository maintenance

Edit `src/prompt/` and `src/agents/`; `make build` renders ignored `dist/`. Keep live settings, credentials and personal values outside tracked files.

Before skills changes, read [installation](README.md#skills-installation) and [maintenance](README.md#maintenance). Native `skills@1.7.6` owns mutations: frozen project restore uses copy mode; shared globals use real `~/.agents/skills/` directories and exact Claude per-skill links. Preserve Claude-only `qmd`/`handoff` copies, Codex custom versions and unmanaged skills. Doctor must reject fallback copies, wrong links and hash drift.

Run `make test` with isolated homes, `make hygiene`, and `make build` for prompts. Report live `make doctor` separately. Add root files to the `.gitignore` allowlist. Keep inventory, pinned sources and backup limits in README; this guide is not the user-global prompt source.
