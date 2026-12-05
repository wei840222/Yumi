## Skills

- Subagents load skills themselves with the `Skill` tool; user skills live in `~/.claude/skills/`.
- Shared skills have one real global copy in `~/.agents/skills/`, exposed here by per-skill symlinks. Refresh them with `make skills-install` from the configuration repository; keep the skills root, `synced`, Hindsight and the platform-specific `qmd` copy separate. `handoff` is a normal shared skill. The native CLI uses default link mode for shared skills and `--copy` only for the Claude-specific `qmd` exception.
{{ if .local.features.bifrost -}}
- The research and review stack (Context7, DeepWiki, GoogleDeveloperKnowledge, AnySearch) is the `bifrost` MCP server, configured in the user's Claude Code settings; `librarian` and `gate` list its `mcp__bifrost__*` tools in their `tools:` allowlist.

### Research Tools

The `mcp__bifrost__*` tools replace the removed `context7`, `deepwiki`, `google-developer-knowledge`, and `anysearch` skills:

- Context7: call `resolve-library-id` first unless the user gave a valid ID (`/owner/repo` or `/owner/repo/<version>`), then `query-docs` with one concept per query. Keep a version pin, and say so before falling back if that version is not indexed.
- DeepWiki: public repositories only; confirm visibility first, then `read_wiki_structure`, then focused `ask_wiki_question`.
- AnySearch: call `get_sub_domains` before any vertical search; use `batch_search` for 2–5 independent queries.
- Never send private code, credentials, or proprietary snippets in a query to any of them.
{{ end -}}
