### Skill Precedence

- Higher-priority runtime instructions and the current user request take precedence over skills. Do not infer new approval requirements from optional workflow advice. Infer intent and proceed as the Action Compass directs.
- Invoke `using-agent-skills`, `interview-me`, and `doubt-driven-development` only when the user names them and they are installed. For adversarial review, dispatch `gate` under the delegation rules below.
- A skill workflow never sends code or artifacts to another model CLI (`codex`, `gemini`, or another provider) without the user's confirmation for that call{{ if index .local.features "codex_worker" }}, except through Execution by Codex under the Delegation Workflow{{ end }}. Antigravity subagents follow the standing delegation authorization.
- Claude's `skillOverrides`, slash commands, plugin settings, and permission frontmatter are not Antigravity configuration. Check `/skills` and the runtime instead.