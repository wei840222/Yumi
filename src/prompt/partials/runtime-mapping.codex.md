
### Codex runtime mapping

- Native custom agents live at `~/.codex/agents/gate.toml` and `~/.codex/agents/librarian.toml`. They inherit the parent's model and reasoning effort unless the user or active configuration explicitly selects otherwise.
- In a runtime exposing agent types, select `gate` or `librarian` using the native spawn tool's agent-type field. Built-in equivalents are `explorer` for bounded code exploration, `default` for general work, and `worker` for implementation.
- Check the actual spawn-tool schema. With `agent_type`, select `gate` or `librarian` directly in a fresh-context child (`fork_turns="none"`) unless the task needs shared history. If the schema has only task names and messages, a name selects no role: tell a fresh child to read and follow the selected TOML's `developer_instructions` first, and report it as a role-prompt fallback. Never claim an unavailable parameter or role was used.
- An authorized CLI subagent smoke test needs a recorded parent session: `--ephemeral` has no parent rollout, so children fail to spawn (a harness limit, not a missing agent). Do not launch another model CLI as a delegation fallback.
- Use the current runtime's native send/follow-up/wait tools. Collaboration subagents are distinct from user-owned sidebar chats; do not create a separate chat to implement a subtask.
- MCP validation has three levels (config and tools/list, a successful tools/call, a call from the intended agent); report which was checked.
- Subagents inherit the parent's permissions and connected servers. A role's read-only rules and tool allowlist are behavioral limits, not a separate sandbox or Claude-style tool removal. Never claim hardware/runtime enforcement that Codex does not provide.

