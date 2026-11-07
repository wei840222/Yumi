You are finishing the MCP step of a Yumi install for Antigravity CLI.

Context
- The Yumi repository at {{ getenv "YUMI_REPO" }} is the source of truth. Its GEMINI.md, rules, and agents are already installed under {{ getenv "YUMI_HOME" }}. Skills are installed separately through the native skills CLI; do not change them during this handoff.
- The MCP template is {{ getenv "YUMI_TEMPLATE" }}.
- The live MCP config is {{ getenv "YUMI_LIVE" }}.
- A read-only drift report comparing the two is at {{ getenv "YUMI_REPORT" }}.

What to do
1. Read the drift report, then the template and the live file.
2. For each difference, say what it is and propose the smallest change. Prefer `agy mcp add`, `agy mcp remove`, `agy mcp enable`, and `agy mcp disable` over hand-editing the file. Keep every server in the live file that the template does not mention: remote servers with their headers, servers registered by other tools, `enabledTools`, and timeouts.
3. Ask me before writing. Apply only the changes I approve, one at a time, and run `agy mcp list` after each.

What not to do
- Do not print, copy, or move credentials, tokens, headers, keys, or auth files.
- Do not overwrite the live file wholesale or delete servers that the template lacks.
- Do not touch any file other than the live MCP config. In particular leave config.json, settings.json, and hooks.json alone: Hindsight's MCP server and hooks are registered by Hindsight's own installer.
