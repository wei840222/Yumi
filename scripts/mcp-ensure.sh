#!/usr/bin/env bash
# Ensure Claude, Codex, and Antigravity each have the shared MCP servers.
#
#   mcp-ensure.sh [--check]
#
# Adds only a server name that is missing. Existing servers, their headers, and
# every other settings key are left alone. With --check it only reports.
# Output never includes credential values.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

root=$(repo_root)
need python3 gomplate
bifrost_url=$(gomplate -c "l=file://$(local_values)" -i '{{ if .l.features.bifrost }}{{ .l.bifrost.url }}{{ end }}' | tr -d '\n')
exec python3 -I "$root/scripts/mcp-ensure.py" \
  --spec "$root/templates/mcp/servers.json" \
  --bifrost-url "$bifrost_url" \
  --home "$HOME" \
  --claude-json "$HOME/.claude.json" \
  --codex-toml "$(codex_home)/config.toml" \
  --agy-json "$(antigravity_config)/mcp_config.json" \
  "$@"
