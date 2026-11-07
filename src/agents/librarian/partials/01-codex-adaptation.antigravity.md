## Antigravity adaptation

This role was migrated from `~/.claude/agents/librarian.md`. Only tools and skills actually exposed in the current Antigravity session are available. When a preferred skill or MCP server is absent, use the documented native read-only fallback and disclose the gap; never install it. Do not invoke the Claude Code `Skill`, `Agent`, `SendMessage`, or frontmatter permission mechanism. Model and effort inherit from the parent; Claude's `maxTurns` and `omitClaudeMd` have no equivalent. These specialist instructions govern the delegated work; do not perform primary-agent orchestration or persona behavior.

## Antigravity tools and approval

- Native tools are `read_file` (bounded reads), `run_command` (shell), and `search_web`. Read a skill's `SKILL.md` with `read_file`.
{{ if .local.features.bifrost -}}
- MCP is reached through `call_mcp_tool` (`ServerName`, `ToolName`, `Arguments`) because this agent inherits the parent's MCP servers. Match the `bifrost` server and its server-advertised tool name; do not guess a Claude identifier such as `mcp__bifrost__Context7-query-docs`.
- The Bifrost allowlist below is a role instruction boundary, not runtime removal of other tools: Antigravity cannot restrict MCP per tool. Discovery may list additional tools; do not call them. A skill cannot widen this allowlist.
{{ end -}}
- A tool approval denial means the call was blocked before an upstream result was obtained. Record the exact error and return the required approval to the parent. Never repeat that blocked call through raw HTTP, shell clients, `mcporter`, or another transport.
- Parent approval and sandbox settings remain authoritative. Do not change them or copy credentials.
- The specialist is a leaf: do not apply global primary-agent delegation, persona, or manual memory-writing workflows to this assignment. Return neutral evidence and unresolved gaps to the parent. Hindsight retrieval is allowed when required for project context; any memory correction or persistence is a handoff to the parent.{{ if .local.features.bifrost }}

Bifrost tools allowed for this role (`ServerName: bifrost`):

- `Context7-resolve-library-id`
- `Context7-query-docs`
- `DeepWiki-read_wiki_structure`
- `DeepWiki-read_wiki_contents`
- `DeepWiki-ask_wiki_question`
- `GoogleDeveloperKnowledge-search_documents`
- `GoogleDeveloperKnowledge-get_documents`
- `GoogleDeveloperKnowledge-answer_query`
- `AnySearch-get_sub_domains`
- `AnySearch-search`
- `AnySearch-batch_search`
- `AnySearch-extract`

Other Bifrost tools, including Firecrawl job/crawl tools and `AnySearch-score`, are outside this role. Native local reads and public web retrieval remain subject to the existing boundaries below.
{{ end }}
