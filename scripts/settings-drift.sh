#!/usr/bin/env bash
# Read-only report of how a live settings file differs from its template.
#
#   settings-drift.sh claude|codex|antigravity
#
# Prints Markdown. Values are shown only for keys the template defines, and
# anything whose name looks like a secret is redacted. Keys that exist only in
# the live file are listed by name and never by value.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

platform=${1:-}
root=$(repo_root)
case $platform in
  claude) template=$root/templates/claude/settings.json live=$(claude_home)/settings.json ;;
  codex)  template=$root/templates/codex/config.toml    live=$(codex_home)/config.toml ;;
  antigravity) template=$root/templates/antigravity/mcp_config.json live=$(antigravity_config)/mcp_config.json ;;
  *) die "usage: settings-drift.sh claude|codex|antigravity" ;;
esac
need python3 gomplate
spec=$root/templates/mcp/servers.json
bifrost_url=$(gomplate -c "l=file://$(local_values)" -i '{{ if .l.features.bifrost }}{{ .l.bifrost.url }}{{ end }}' | tr -d '\n')

python3 -I - "$platform" "$template" "$live" "$HOME" "$spec" "$bifrost_url" "$HOME/.claude.json" <<'PY'
import json, os, re, sys, tomllib

platform, template_path, live_path, home, spec_path, bifrost_url, claude_mcp_path = sys.argv[1:8]
SECRET = re.compile(r"(token|secret|password|passwd|credential|api[-_]?key|authorization|x-bf-vk|auth)", re.I)

def load(path):
    if not os.path.exists(path):
        return None
    with open(path, "rb") as f:
        return json.load(f) if path.endswith(".json") else tomllib.load(f)

def expand(v):
    if isinstance(v, str):
        return v.replace("$HOME", home)
    if isinstance(v, list):
        return [expand(x) for x in v]
    if isinstance(v, dict):
        return {k: expand(x) for k, x in v.items()}
    return v

def show(path, v):
    if SECRET.search(path):
        return "«redacted»"
    s = json.dumps(v, ensure_ascii=False)
    return s if len(s) <= 100 else s[:97] + "..."

missing, differs, live_only, unreadable = [], [], [], None
tpl = load(template_path)
try:
    live = load(live_path)
except Exception as e:  # unreadable or invalid live file
    live, unreadable = None, str(e)

def walk(t, l, path):
    for k, tv in t.items():
        p = f"{path}.{k}" if path else k
        if not isinstance(l, dict) or k not in l:
            missing.append((p, tv)); continue
        lv = l[k]
        if isinstance(tv, dict) and isinstance(lv, dict):
            walk(tv, lv, p)
        elif isinstance(tv, list) and isinstance(lv, list):
            for item in tv:
                if item not in lv:
                    missing.append((f"{p}[]", item))
        elif tv != lv:
            differs.append((p, tv, lv))
    if isinstance(l, dict):
        for k in l:
            if k not in t:
                live_only.append(f"{path}.{k}" if path else k)

def servers():
    with open(spec_path, "rb") as f:
        return json.load(f)

def hindsight(spec):
    entry = {
        "command": spec["hindsight"]["command"],
        "args": list(spec["hindsight"]["args"]),
        "env": {"HINDSIGHT_MCP_HARNESS": spec["harness"][platform]},
    }
    return entry

# bifrost's URL is personal, so it stays out of the tracked template and is
# added to the expected side only when features.bifrost is on. The credential
# is never part of the expected value.
if bifrost_url and isinstance(tpl, dict) and isinstance(live, dict):
    if platform == "codex":
        tpl.setdefault("mcp_servers", {})["bifrost"] = {"url": bifrost_url}
    elif platform == "antigravity":
        tpl.setdefault("mcpServers", {})["bifrost"] = {"serverUrl": bifrost_url}

print(f"# Settings drift: {platform}\n")
print(f"- template: `{template_path}`")
print(f"- live: `{live_path}`")
if platform == "claude":
    print(f"- mcp: `{claude_mcp_path}`")
print()
if live is None:
    print(f"The live file {'is unreadable: ' + unreadable if unreadable else 'does not exist'}. Nothing to compare.")
    sys.exit(0)
walk(expand(tpl), live, "")
if platform == "claude":
    spec = servers()
    expected = {
        "codegraph": spec["codegraph"],
        "hindsight": hindsight(spec),
        "qmd": {"url": spec["qmd"]["url"]},
    }
    if bifrost_url:
        expected["bifrost"] = {"url": bifrost_url}
    try:
        raw = load(claude_mcp_path)
    except Exception as e:
        raw = None
        missing.append(("mcpServers", f"unreadable: {e}"))
    live_mcp = raw.get("mcpServers") if isinstance(raw, dict) else None
    if live_mcp is None and not any(p == "mcpServers" for p, _ in missing):
        for name, value in expected.items():
            missing.append((f"mcpServers.{name}", value))
    elif isinstance(live_mcp, dict):
        walk(expand(expected), live_mcp, "mcpServers")
print("## In the template but missing from the live file\n")
print("\n".join(f"- `{p}` = `{show(p, v)}`" for p, v in missing) or "- none")
print("\n## Different values\n")
print("\n".join(f"- `{p}`: template `{show(p, a)}`, live `{show(p, b)}`" for p, a, b in differs) or "- none")
print("\n## Only in the live file (names only; keep these)\n")
print("\n".join(f"- `{p}`" for p in sorted(live_only)) or "- none")
PY
