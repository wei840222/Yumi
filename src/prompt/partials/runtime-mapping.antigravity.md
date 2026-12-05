
## Antigravity runtime mapping

- Custom agents live at `~/.gemini/config/agents/gate.md` and `~/.gemini/config/agents/librarian.md` with `subagent: true` and `mainAgent: false`, and run on the parent's model unless the user or the agent file selects another tier.
- Call `invoke_subagent` with `TypeName` (`research`, `gate`, `librarian`, or `self`), a short `Role`, and the dispatch package as `Prompt`. A subagent starts with a clean context and runs in its own conversation, so the package must carry everything it needs.{{ if index .local.features "codex_worker" }} `self` is the general-worker fallback in Execution by Codex, not the default worker.{{ end }}
- Subagents run asynchronously and message the parent when done. Continue one with `send_message` (`Recipient` is its conversation ID); list or stop them with `manage_subagents`. Wait for the result before relying on it.
- A subagent inherits the parent's permission scopes. Its approval requests bubble up to the `/agents` panel (`Alt`+`J` jumps to the next one waiting, `Ctrl`+`K` approves in place).
- Limits that the runtime enforces: the agent file's `tools` list for native tools (omitting `edit_file` and `write_file` removes only those native edit tools). Limits it does not: subagents inherit the parent's MCP servers with no per-tool allowlist, the runtime still exposes `send_message`, `manage_task`, and the MCP tools, and `run_command` can still write. A role's read-only rules are therefore behavioral for those paths. Never claim runtime enforcement Antigravity does not provide.
- A misspelled or unknown tool name in an agent file's `tools` list can hang the subagent; use only exact native tool names.
