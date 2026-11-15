# Repository maintenance

Edit `src/prompt/` and `src/agents/`; `make build` renders ignored `dist/`. Keep live settings, credentials and personal values outside tracked files.

Before skills changes, read [installation](README.md#skills-installation) and [maintenance](README.md#maintenance). Native `skills@1.7.6` owns mutations: frozen project restore uses copy mode; shared globals use real `~/.agents/skills/` directories and exact Claude per-skill links. Preserve Claude-only `qmd`/`handoff` copies, Codex custom versions and unmanaged skills. Doctor must reject fallback copies, wrong links and hash drift.

Antigravity CLI (`agy`) is the third platform. Its prompt is split because a rule file is capped at 24,000 bytes: `GEMINI.md` plus `rule-documentation` and `rule-delegation` (both `always_on`), rendered from the shared partials in `src/prompt/`; `make build` and `doctor` reject anything over the cap. Skills reach `agy` only through the rendered `skills.json` (an absolute `$HOME/.agents/skills` entry), because `skills@1.7.6` treats Antigravity as a universal agent and never links it, and `agy` does not scan `~/.agents/skills`. `mcp_config.json` stays user-owned: template, drift and handoff only. Agent `tools` must be native names verified against the installed `agy` (an unknown name can hang the subagent); structure tests pin them.

Shared prompt sections land on every platform. Codex reads the global `AGENTS.md` in full; `project_doc_max_bytes` (32 KiB default) truncates only project `AGENTS.md` files, and Codex 0.168+ warns when global plus project instructions exceed it, so `make build` notes a Codex prompt at or above 32,768 bytes and `templates/codex/config.toml` raises the setting. Antigravity's 24,000-byte rule cap still fails the build.

Run `make test` with isolated homes, `make hygiene`, and `make build` for prompts. Report live `make doctor` separately. Add root files to the `.gitignore` allowlist. Keep inventory, pinned sources and backup limits in README; this guide is not the user-global prompt source.
