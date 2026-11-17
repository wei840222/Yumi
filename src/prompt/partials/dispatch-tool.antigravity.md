{{ if index .local.features "codex_worker" -}}
- File-changing work and general-worker tasks go to Execution by Codex before any native subagent. Use `invoke_subagent` with `TypeName` `research`, `gate`, or `librarian` for those specialist leaves, and `self` only after that Codex call reports an error or an exhausted quota. Start a fresh subagent for a new task; continue an existing one with `send_message` and its conversation ID.
{{ else -}}
- Use `invoke_subagent` with `TypeName` set to `research`, `gate`, `self`, or `librarian`, per the runtime mapping above. Start a fresh subagent for a new task; continue an existing one with `send_message` and its conversation ID.
{{ end -}}