# Repository maintenance

Edit `src/prompt/`, `src/agents/`, and `src/orca/`; `make build` renders ignored `dist/`. Keep live settings, credentials and personal values outside tracked files.

Keep neutral engineering and authorization rules in the shared global prompts. The sole persona source is `src/prompt/partials/persona.md`. Global prompts link its byte-identical reference guide when `features.global_persona` is true or absent. The Orca template renders it independently of local values. Keep the configurable Hindsight bank separate from identity.

`features.orca_yumi_bot` defaults to false. When enabled, install validates a single ordered pair of persona markers in `$ORCA_HOME/bots/yumi/SOUL.md` before applying any changes. Preserve every byte outside the block. Doctor checks the block against a fresh render. Rollback and restore recover the whole original file from the transaction or its backup. Exercise this path with an isolated `ORCA_HOME`, including malformed input and a failure after the bot update.

Place worker and bot precedence before coordinator delegation defaults. Dispatched workers execute their package directly. Orca bots route to project worktrees according to their own policy and scoped authorization.

Before skills changes, read [installation](README.md#skills-installation) and [maintenance](README.md#maintenance). Native `skills@1.7.6` owns mutations: frozen project restore uses copy mode; shared globals use real `~/.agents/skills/` directories and exact Claude per-skill links. Preserve the Claude-only `qmd` copy and unmanaged skills. `handoff` is a normal shared skill installed by the skills CLI. Do not recreate `~/.codex/skills/qmd` or the removed `clawhub` skill. Doctor must reject fallback copies, wrong links and hash drift. A lock entry is either a github pin or a `https://clawhub.ai/<owner>/skills/<name>` well-known page whose digest is pinned; anything else is rejected.

Antigravity CLI (`agy`) is the third platform. The global root links the six guides in `src/prompt/references/` plus the optional persona. All three platforms install their guides under `docs/yumi/` beside the root. Use literal home-based Markdown links; resolve config-home overrides at read time. Keep the managed guide and retired rule lists in `scripts/lib.sh`. Install backs up and retires only the two legacy Antigravity rules and disabled persona guides. Restore these paths per file, preserving unrelated siblings and paths without backups. Test unsafe paths, upgrade, repeated installation, and rollback after each retirement. The 24,000-byte cap applies to GEMINI.md. Skills reach `agy` only through the rendered `skills.json` (an absolute `$HOME/.agents/skills` entry), because `skills@1.7.6` treats Antigravity as a universal agent and never links it, and `agy` does not scan `~/.agents/skills`. `mcp_config.json` stays user-owned. `make mcp` only adds a missing shared server (codegraph, hindsight, loopback `qmd`, and bifrost when `features.bifrost` is true) and never prints or rewrites a credential; drift and handoff still report the rest. Agent `tools` must be native names verified against the installed `agy` (an unknown name can hang the subagent); structure tests pin them.

Shared prompt sections land on every platform. Codex reads the global `AGENTS.md` in full; `project_doc_max_bytes` (32 KiB default) truncates only project `AGENTS.md` files, and Codex 0.168+ warns when global plus project instructions exceed it, so `make build` notes a Codex prompt at or above 32,768 bytes and `templates/codex/config.toml` raises the setting. Antigravity's 24,000-byte rule cap still fails the build.

Run `make test` with isolated homes, `make hygiene`, and `make build` for prompts. Report live `make doctor` separately. Add root files to the `.gitignore` allowlist. Keep inventory, pinned sources and backup limits in README; this guide is not the user-global prompt source.

## Usage-record analysis

Use this when a prompt change is supposed to follow how Baby actually writes to Claude, Codex, Grok, Antigravity, or Muse. Read the user turns below, then recommend a change only from a pattern that survives the traps. Do not commit transcripts, quotes, or counts; counts go stale, and the repo must not gain message text.

Extract text, then drop harness wrappers before any keyword count:

| Agent | Read | Keep |
| --- | --- | --- |
| Claude | `~/.claude/projects/**/*.jsonl`, skip `subagents/` | `message.role == user` text. Skip `isMeta`. If `<user_query>` exists, keep only its body. Skip a local-command turn that has no `<user_query>`. |
| Codex | `~/.codex/sessions/**/*.jsonl` | `response_item` whose payload `role` is `user`, `text` or `input_text` parts. Strip `environment_context`, `codex_internal_context`, and `external_codex_apps_open_page`. Strip a leading run of `#` metadata lines. `history.jsonl` is not the corpus. |
| Grok | `~/.grok/sessions/**/chat_history.jsonl` | `type == user`, and only the `<user_query>` body. Drop `system-reminder` and `user_info` turns. |
| Antigravity | `~/.gemini/antigravity-cli/brain/<id>/.system_generated/logs/transcript.jsonl` | `USER_INPUT`, and only `<USER_REQUEST>`, stopping before `ADDITIONAL_METADATA` or `USER_SETTINGS_CHANGE`. Skip `transcript_full`. The conversation `.db` payloads are not plain UTF-8. |
| Muse | `~/.local/share/muse/sessions/**/session.jsonl` | `payload_type == runtime.user_intent.accepted`, text in `refill_blocks`. |

Dedupe identical text inside one session. The session id for Antigravity is the brain directory name (`transcript.jsonl` → `parents[2]`), not `brain/`.

Count messages, sessions, median length, and the share of turns under 40 characters, per agent. A correction is a later turn in that session, at about 220 characters or less, that steers the previous result. A `不要` inside a long first message is an opening constraint, not a correction. On Antigravity, most sessions have one turn; separate daily-journal automation (`禁止`, `你只能`, `_runtime-`) from interactive use. Grok and Muse are small on this machine; do not set a shared-prompt rate from them, and do not treat the current prompt-editing thread as the baseline.

Keyword traps, checked by counting which alternative fired: Codex wrappers contain `stop`, `don't`, and `wrong`. Antigravity pages contain `英文` without being a language complaint. `不是` alone is not a correction. Bare `好` is rare; `好` plus an instruction approves that instruction.

Two observed failure directions stay distinct. Adding an unnamed resource, permission, file, or install is scope creep. Deleting architecture, diagrams, or design background while tidying is over-deletion. A prompt edit that answers one of them must not undo the other. Language rules do not need another line while 繁體中文 corrections stay rare.
