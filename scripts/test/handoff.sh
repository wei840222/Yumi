#!/usr/bin/env bash
# handoff.sh with fake claude/codex/agy executables: the right arguments arrive, the
# report never contains secret values, and no settings file is modified.
# shellcheck disable=SC2329,SC2016  # check functions run through t(); the backticks are literal report text
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home CLAUDE_HOME=$tmp/home/.claude CODEX_HOME=$tmp/home/.codex ANTIGRAVITY_HOME=$tmp/home/.gemini TMPDIR=$tmp
export YUMI_LOCAL=$root/local.example.yaml
AGY_CONFIG=$HOME/.gemini/config
mkdir -p "$CLAUDE_HOME" "$CODEX_HOME" "$AGY_CONFIG" "$tmp/bin"
cat > "$CLAUDE_HOME/settings.json" <<'JSON'
{"model": "opus", "apiKeyHelper": "SECRET-VALUE-123", "permissions": {"defaultMode": "auto"}}
JSON
cat > "$CODEX_HOME/config.toml" <<'TOML'
model = "keep"
[mcp_servers.x]
http_headers = { "x-bf-vk" = "SECRET-VALUE-456" }
TOML
cat > "$AGY_CONFIG/mcp_config.json" <<'JSON'
{"mcpServers": {"codegraph": {"command": "other"}, "remote": {"serverUrl": "https://x.example/mcp", "headers": {"x-bf-vk": "SECRET-VALUE-789"}}}}
JSON
for cli in claude codex agy; do
  # The prompt is always the last argument; agy also gets --prompt-interactive first.
  cat > "$tmp/bin/$cli" <<FAKE
#!/usr/bin/env bash
printf '%s\n' "\$#" > "$tmp/$cli.argc"
printf '%s' "\${@: -1}" > "$tmp/$cli.prompt"
printf '%s' "\$1" > "$tmp/$cli.first"
FAKE
  chmod +x "$tmp/bin/$cli"
done
export PATH=$tmp/bin:$PATH
before=$(sha256sum "$CLAUDE_HOME/settings.json" "$CODEX_HOME/config.toml" "$AGY_CONFIG/mcp_config.json")

status=0
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }
one_arg()        { [ "$(cat "$tmp/$1.argc")" = 1 ]; }
mentions()       { grep -q -- "$2" "$tmp/$1.prompt"; }
report_of()      { grep -o '/[^ )]*yumi-handoff-'"$1"'[^ )]*\.md' "$tmp/$1.prompt" | head -n 1; }
no_secret()      { ! grep -rq 'SECRET-VALUE' "$tmp/$1.prompt" "$(report_of "$1")"; }
shows_difference() { grep -qF 'template `"sonnet"`, live `"opus"`' "$(report_of claude)"; }
settings_intact() { [ "$(sha256sum "$CLAUDE_HOME/settings.json" "$CODEX_HOME/config.toml" "$AGY_CONFIG/mcp_config.json")" = "$before" ]; }
agy_args()       { [ "$(cat "$tmp/agy.argc")" = 2 ] && [ "$(cat "$tmp/agy.first")" = --prompt-interactive ]; }
# The platform is antigravity but the executable is agy, so its report is named after the platform.
agy_report()     { grep -o '/[^ )]*yumi-handoff-antigravity[^ )]*\.md' "$tmp/agy.prompt" | head -n 1; }
agy_drift()      { local r; r=$(agy_report); [ -f "$r" ] && grep -qF '`mcpServers.codegraph.command`' "$r" && grep -qF '`mcpServers.remote`' "$r"; }
agy_no_secret()  { local r; r=$(agy_report); [ -f "$r" ] && ! grep -rq 'SECRET-VALUE' "$tmp/agy.prompt" "$r"; }

for p in claude codex; do
  "$root/scripts/handoff.sh" "$p" >/dev/null 2>&1
  t "$p: the CLI receives exactly one argument" one_arg "$p"
  t "$p: the prompt names the template" mentions "$p" "templates/$p/"
  t "$p: the prompt asks before writing" mentions "$p" 'Ask me before writing'
  t "$p: the prompt forbids touching credentials" mentions "$p" 'Do not print, copy, or move credentials'
  t "$p: the prompt adds a missing shared MCP server with the CLI" mentions "$p" "$p mcp add"
  t "$p: no secret value reaches the prompt or the report" no_secret "$p"
done
# Antigravity: the platform name differs from the CLI name (agy), and the CLI gets two arguments.
"$root/scripts/handoff.sh" antigravity >/dev/null 2>&1
t "antigravity: agy starts with --prompt-interactive and the prompt" agy_args
t "antigravity: the prompt names the MCP template" mentions agy "templates/antigravity/"
t "antigravity: the prompt asks before writing" mentions agy 'Ask me before writing'
t "antigravity: the prompt forbids touching credentials" mentions agy 'Do not print, copy, or move credentials'
t "antigravity: the prompt prefers agy mcp over hand-editing" mentions agy 'agy mcp add'
t "antigravity: the report shows the drift and keeps remote servers by name only" agy_drift
t "antigravity: no secret value reaches the prompt or the report" agy_no_secret
t "claude: the report shows a changed value" shows_difference
t "settings files were not modified" settings_intact
exit "$status"
