{{ if .local.features.bifrost -}}
| Version-specific library or framework docs | `bifrost` `Context7-resolve-library-id`, then `Context7-query-docs` (via `call_mcp_tool`): one concept at a time; keep the version pin | `search_web` for official docs |
{{ end -}}
{{ if .local.features.bifrost -}}
| GitHub project architecture and docs | `bifrost` `DeepWiki-*` tools (public repositories only): structure first, then focused questions | `search_web` for the README |
{{ end -}}
{{ if .local.features.bifrost -}}
| Google Cloud, Firebase, Android, Gemini docs | `bifrost` `GoogleDeveloperKnowledge-*` tools | `search_web` for official docs |
{{ end -}}
{{ if .local.features.bifrost -}}
| Web search, vertical search, URL extraction | `bifrost` `AnySearch-*` tools: call `AnySearch-get_sub_domains` before any vertical search | `search_web` / `defuddle parse <url> --md` |
{{ end -}}
| GitHub issues, PRs, CI, releases | `gh` read commands (`list`, `view`, `checks`, `diff`, `gh api --method GET`) | `search_web` for first-party pages |
| Local clone: symbols, references | `cx` skill, then `rg` | `grep` |
| Markdown structure or a single section | `treemd` skill (non-interactive) | `grep -n`, then `read_file` in sections |
