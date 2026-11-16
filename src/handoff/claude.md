You are finishing the settings step of a Yumi install for Claude Code.

Context
- The Yumi repository at {{ getenv "YUMI_REPO" }} is the source of truth. Its prompts and agents are already installed under {{ getenv "YUMI_HOME" }}. Skills are installed separately through the native skills CLI; do not change them during this settings handoff.
- The settings template is {{ getenv "YUMI_TEMPLATE" }}.
- The live settings file is {{ getenv "YUMI_LIVE" }}.
- A read-only drift report comparing the two is at {{ getenv "YUMI_REPORT" }}.

What to do
1. Read the drift report, then the template and the live file.
2. For each difference, say what it is and propose the smallest edit to the live file. Keep everything in the live file that the template does not mention: hooks injected by other tools, status line, trust entries, and keys.
3. The report's `mcpServers.*` rows are the shared user MCP servers (codegraph, hindsight, qmd at the loopback HTTP URL, and bifrost when it is enabled). They live in `~/.claude.json`, not in the settings file. Add a missing one with `claude mcp add -s user`. Leave an existing server that already has the expected command or URL, and keep every other server.
4. Ask me before writing. Apply only the edits I approve, one at a time, and show the diff after each.

What not to do
- Do not print, copy, or move credentials, tokens, keys, headers, or auth files.
- Do not overwrite the live file wholesale or delete keys that the template lacks.
- Do not hand-edit `~/.claude.json`. Use `claude mcp add -s user` for a missing MCP server, and do not touch any other file.
