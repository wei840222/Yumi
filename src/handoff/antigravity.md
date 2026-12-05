You are finishing the MCP step of a Yumi install for Antigravity CLI.

Context
- The Yumi repository at {{ getenv "YUMI_REPO" }} is the source of truth. Its GEMINI.md, docs/yumi reference guides, and agents are already installed under {{ getenv "YUMI_HOME" }}. Skills are installed separately through the native skills CLI; do not change them during this handoff.
- The MCP template is {{ getenv "YUMI_TEMPLATE" }}.
- The live MCP config is {{ getenv "YUMI_LIVE" }}.
- A read-only drift report comparing the two is at {{ getenv "YUMI_REPORT" }}.

What to do
1. Read the drift report, then the template and the live file.
2. For each difference, say what it is and propose the smallest change. Prefer `agy mcp add`, `agy mcp remove`, `agy mcp enable`, and `agy mcp disable` over hand-editing the file. The shared servers are codegraph, hindsight, qmd (the loopback HTTP server), and bifrost when the report expects it. Keep every other server: remote servers with their headers, servers registered by other tools, `enabledTools`, and timeouts.
3. Ask me before writing. Apply only the changes I approve, one at a time, and run `agy mcp list` after each.

What not to do
- Do not print, copy, or move credentials, tokens, headers, keys, or auth files.
- Do not overwrite the live file wholesale or delete servers that the template lacks.
- Do not replace an existing codegraph, hindsight, qmd, or bifrost server that already has the expected command or URL.
- Do not touch config.json, settings.json, or hooks.json. Hindsight's hooks stay registered by Hindsight's installer.
