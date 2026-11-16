#!/usr/bin/env bash
# Shared MCP spec: the three agents expect the same servers, drift redacts
# headers, and mcp-ensure adds only missing names without printing a credential.
# shellcheck disable=SC2329
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home CLAUDE_HOME=$tmp/home/.claude CODEX_HOME=$tmp/home/.codex ANTIGRAVITY_HOME=$tmp/home/.gemini TMPDIR=$tmp
mkdir -p "$HOME/.claude" "$CODEX_HOME" "$HOME/.gemini/config" "$tmp/bin"
status=0
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }
has() { grep -qF -- "$1" "$2"; }
lacks() { ! grep -qF -- "$1" "$2"; }

python3 -I - "$root" <<'PY'
import json, pathlib, sys, tomllib
root = pathlib.Path(sys.argv[1])
spec = json.loads((root / "templates/mcp/servers.json").read_text())
agy = json.loads((root / "templates/antigravity/mcp_config.json").read_text())["mcpServers"]
codex = tomllib.loads((root / "templates/codex/config.toml").read_text())["mcp_servers"]
assert agy["codegraph"] == spec["codegraph"] == codex["codegraph"]
assert agy["hindsight"]["args"] == spec["hindsight"]["args"] == codex["hindsight"]["args"]
assert agy["hindsight"]["env"]["HINDSIGHT_MCP_HARNESS"] == spec["harness"]["antigravity"]
assert codex["hindsight"]["env"]["HINDSIGHT_MCP_HARNESS"] == spec["harness"]["codex"]
assert spec["harness"]["claude"] == "claude-code"
assert spec["qmd"]["url"] == "http://127.0.0.1:8181/mcp"
assert agy["qmd"]["serverUrl"] == spec["qmd"]["url"] == codex["qmd"]["url"]
assert "command" not in spec["qmd"] and "bifrost" not in agy and "bifrost" not in codex
PY
t "tracked templates agree on codegraph, hindsight, and loopback qmd, without bifrost" test $? -eq 0

cat > "$tmp/on.yaml" <<'YAML'
features: {bifrost: true, gitea: false}
bifrost: {url: "https://bifrost.example.com/mcp"}
YAML
cat > "$tmp/off.yaml" <<'YAML'
features: {bifrost: false, gitea: false}
bifrost: {url: "https://off.example/mcp"}
YAML
python3 -I - "$HOME" <<'PY'
import json, os, pathlib, sys
home = pathlib.Path(sys.argv[1])
hindsight = {
    "command": "node",
    "args": [f"{home}/.hindsight/coding-agents/dist/mcp-server.js"],
    "env": {"HINDSIGHT_MCP_HARNESS": "antigravity-cli"},
}
codegraph = {"command": "codegraph", "args": ["serve", "--mcp"]}
(home / ".gemini/config/mcp_config.json").write_text(json.dumps({"mcpServers": {
    "codegraph": codegraph,
    "hindsight": hindsight,
    "bifrost": {"serverUrl": "https://bifrost.example.com/mcp", "headers": {"x-bf-vk": "SENTINEL-VK"}},
}}))
PY
export YUMI_LOCAL=$tmp/on.yaml
"$root/scripts/settings-drift.sh" antigravity > "$tmp/on-report"
t "drift keeps a bifrost header value out of the report" lacks SENTINEL-VK "$tmp/on-report"
t "a matching bifrost server is not reported missing" lacks 'mcpServers.bifrost =' "$tmp/on-report"
export YUMI_LOCAL=$tmp/off.yaml
"$root/scripts/settings-drift.sh" antigravity > "$tmp/off-report"
t "bifrost stays out of the expected set when the feature is off" lacks off.example "$tmp/off-report"

python3 -I - "$HOME" <<'PY'
import json, pathlib, sys
home = pathlib.Path(sys.argv[1])
def stdio(harness):
    return {
        "codegraph": {"command": "codegraph", "args": ["serve", "--mcp"]},
        "hindsight": {"command": "node", "args": [f"{home}/.hindsight/coding-agents/dist/mcp-server.js"],
                      "env": {"HINDSIGHT_MCP_HARNESS": harness}},
    }
claude = stdio("claude-code")
claude["bifrost"] = {"type": "http", "url": "https://bifrost.example.com/mcp", "headers": {"x-bf-vk": "SENTINEL-VK"}}
(home / ".claude.json").write_text(json.dumps({"mcpServers": claude}))
agy = stdio("antigravity-cli")
(home / ".gemini/config/mcp_config.json").write_text(json.dumps({"mcpServers": agy}))
(home / ".codex/config.toml").write_text(
    '[mcp_servers.codegraph]\ncommand = "codegraph"\nargs = ["serve", "--mcp"]\n\n'
    '[mcp_servers.hindsight]\ncommand = "node"\n'
    f'args = ["{home}/.hindsight/coding-agents/dist/mcp-server.js"]\n'
    'env = { HINDSIGHT_MCP_HARNESS = "codex" }\n')
PY
for cli in claude codex agy; do
  cat > "$tmp/bin/$cli" <<EOF
#!/bin/bash
printf '%s\n' "\$*" >> "$tmp/$cli.args"
if [ "$cli" = codex ] && [[ "\$*" == *bifrost* ]]; then
  printf '%s\n' '[mcp_servers.bifrost]' 'url = "https://bifrost.example.com/mcp"' >> "\$CODEX_HOME/config.toml"
fi
exit 0
EOF
  chmod +x "$tmp/bin/$cli"
done
export YUMI_LOCAL=$tmp/on.yaml PATH=$tmp/bin:$PATH
"$root/scripts/mcp-ensure.sh" > "$tmp/out" 2>"$tmp/err" || true
t "ensure adds bifrost only where it is missing" has 'antigravity bifrost: add' "$tmp/out"
t "ensure adds the missing codex bifrost server" has 'codex bifrost: add' "$tmp/out"
t "ensure leaves the existing claude bifrost server" has 'claude bifrost: keep' "$tmp/out"
t "ensure adds the missing qmd server on each agent" has 'claude qmd: add' "$tmp/out"
t "ensure adds the missing codex qmd server" has 'codex qmd: add' "$tmp/out"
t "ensure adds the missing antigravity qmd server" has 'antigravity qmd: add' "$tmp/out"
t "ensure output does not contain the credential" lacks SENTINEL-VK "$tmp/out"
t "ensure errors do not contain the credential" lacks SENTINEL-VK "$tmp/err"
t "agy receives the existing header" has SENTINEL-VK "$tmp/agy.args"
t "the codex command line does not receive the header" lacks SENTINEL-VK "$tmp/codex.args"
t "the codex config receives the header after add" has SENTINEL-VK "$CODEX_HOME/config.toml"
t "an existing claude bifrost server is not sent to the CLI" lacks bifrost "$tmp/claude.args"
t "claude qmd add uses the loopback url" has 'http://127.0.0.1:8181/mcp' "$tmp/claude.args"
exit "$status"
