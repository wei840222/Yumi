{{ if index .local.features "codex_worker" -}}
- As coordinator, route file-changing and general-worker tasks through Execution by Codex before any native subagent, subject to the runtime guard. Use the `Agent` tool with `subagent_type` `Explore`, `gate`, or `librarian` for those specialist leaves, and `general-purpose` only after that Codex call reports an error or an exhausted quota. Omit any resume identifier for fresh context; to continue an existing subagent, use `SendMessage` with that agent's ID.
{{ else -}}
- Use the `Agent` tool with `subagent_type: "Explore"`, `"gate"`, `"general-purpose"`, or `"librarian"`. Omit any resume identifier for fresh context; to continue an existing subagent, use `SendMessage` with that agent's ID.
{{ end -}}