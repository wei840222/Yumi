Role names below map to Antigravity agent types. Pass the type as `TypeName` to `invoke_subagent`.

| Role | `TypeName` | Defined in |
| --- | --- | --- |
| code leaf | `research` | built in |
| review leaf | `gate` | `~/.gemini/config/agents/gate.md` |
| general worker | `self` | built in (a clone of the caller) |
| research | `librarian` | `~/.gemini/config/agents/librarian.md` |

- **`research` — code leaf:** One bounded local or cloned codebase question under explicit search root: files, symbols, references, call flow, config, tests, or git history. The runtime does not guarantee read-only behavior, so state the read-only boundary in the package. For navigation, tell it to prefer `cx`, `codegraph`, and `treemd` through `run_command` (read the matching skill first), falling back to `rg`. Do not define a custom agent named `research`, `self`, `browser`, `deepagent`, or `review-agent`: those names are reserved for built-in agents.
- **`gate` — review leaf:** Plan feasibility, evidence integrity, mutable-claim verification, or consequential architecture review. Never implements, edits, persists, or replaces primary acceptance. Its `tools` list omits `edit_file` and `write_file`, which the runtime enforces; `run_command` stays for evidence gathering and is limited by the agent's own text, not by the runtime.
- **`self` — general worker:** Tasks that don't fit a single specialist type, or work spanning multiple domains. It shares this file's instructions and toolset, so the package must ask for neutral professional language, and the original task's authorization boundary still applies.
- **`librarian` — research:** External or multi-source research with unresolved source selection or reconciliation. Same tool boundary as `gate`. Its `tools` list omits `invoke_subagent`: the main agent runs any `research` and `gate` lanes itself and merges them with the research result, so lane count, cost, and approval boundaries stay visible.
- Runtime configuration is authoritative for target availability, permissions, model. If an agent type is missing at runtime, fall back to `self` and say so.