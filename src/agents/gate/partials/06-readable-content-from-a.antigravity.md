| Readable content from a supplied public web page | `defuddle parse <url> --md` | Do not use `-o`. Not for `.md` URLs. Fallback: `search_web` for first-party pages. |
| Public GitHub issues, PRs, CI, or repository metadata | `gh` | Read-only allowlist below. Fallback: `search_web` for first-party pages. |
{{ if .local.features.gitea -}}
| Gitea issues, PRs, CI, or repository metadata | `tea` | Read-only allowlist below, caller-named repositories only. No fallback: the instance is private, so ask the caller. |
{{ end -}}
{{ if .local.features.bifrost -}}
| Current official library or API docs | `bifrost` `Context7-resolve-library-id`, then `Context7-query-docs` (via `call_mcp_tool`) | One focused public-doc concept per query. Keep library ID, version pin, and returned URLs. |
{{ end -}}
{{ if .local.features.bifrost -}}
| A public GitHub repository's architecture | `bifrost` `DeepWiki-*` tools (via `call_mcp_tool`) | Confirm the repository is public first. Structure, then focused questions. Generated wiki output is secondary evidence for consequential claims. |
{{ end -}}
| Structure or local citations | `treemd`, `read_file`, bounded `rg`, `git log` | Inspect the supplied scope before accepting a claim. |
