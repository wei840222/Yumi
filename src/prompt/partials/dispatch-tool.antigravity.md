{{ if index .local.features "codex_worker" -}}
- As coordinator, route file-changing and general-worker tasks through Execution by Codex before any native subagent, subject to the runtime guard. Use `invoke_subagent` with `TypeName` `research`, `gate`, or `librarian` for those specialist leaves, and `self` only after that Codex call reports an error or an exhausted quota. Start a fresh subagent for a new task; continue an existing one with `send_message` and its conversation ID.
{{ else -}}
- Use `invoke_subagent` with `TypeName` set to `research`, `gate`, `self`, or `librarian`, per the runtime mapping above. Start a fresh subagent for a new task; continue an existing one with `send_message` and its conversation ID.
{{ end -}}