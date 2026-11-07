{{ if .local.features.bifrost -}}
| Public repository constraints or library behavior | `bifrost` `DeepWiki-*`, `Context7-*` tools (via `call_mcp_tool`) | Public-data and version/visibility checkpoints. |
{{ end -}}
| Existing local architecture | `read_file`, bounded `rg`, `git log`, `treemd` | Ground the recommendation in inspected paths and history. |
