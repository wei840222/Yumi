#!/usr/bin/env bash
# The tests that install, restore, or read settings must ignore home overrides
# inherited from the caller. Point every override at sentinel directories outside
# the tests' temporary HOME, run those tests, and require that nothing in the
# sentinels (file list, contents, or backups) changed.
# shellcheck disable=SC2329  # check functions run through t()
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

sent=$(mktemp -d)
trap 'rm -rf "$sent"' EXIT
mkdir -p "$sent/claude/skills/keep" "$sent/codex" "$sent/gemini/config" "$sent/backups/old" "$sent/orca/bots/yumi"
echo "ORIGINAL BOT" > "$sent/orca/bots/yumi/SOUL.md"
echo "ORIGINAL CLAUDE" > "$sent/claude/CLAUDE.md"
echo "ORIGINAL SKILL" > "$sent/claude/skills/keep/SKILL.md"
echo "ORIGINAL CODEX" > "$sent/codex/AGENTS.md"
echo "ORIGINAL GEMINI" > "$sent/gemini/config/GEMINI.md"
echo '{"mcpServers":{"remote":{"headers":{"x-bf-vk":"SECRET-SENTINEL"}}}}' > "$sent/gemini/config/mcp_config.json"
echo "ORIGINAL BACKUP" > "$sent/backups/old/file"

snapshot() {
  (cd "$sent" && find . -mindepth 1 \( -type f -o -type l -o -type d \) | sort | while read -r f; do
    if [ -d "$f" ]; then printf 'dir %s\n' "$f"
    elif [ -L "$f" ]; then printf 'link %s %s\n' "$f" "$(readlink "$f")"
    else printf 'file %s %s\n' "$f" "$(sha256sum < "$f")"; fi
  done)
}
mkdir -p "$sent/claude/docs/yumi" "$sent/gemini/config/rules"
echo "ORIGINAL GUIDE" > "$sent/claude/docs/yumi/persona.md"
echo "ORIGINAL RULE" > "$sent/gemini/config/rules/yumi-delegation.md"
before=$(snapshot)

status=0
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }

# Every override a developer might already have exported, all aimed at the sentinels.
export CLAUDE_HOME=$sent/claude CLAUDE_CONFIG_DIR=$sent/claude CODEX_HOME=$sent/codex \
       ORCA_HOME=$sent/orca ANTIGRAVITY_HOME=$sent/gemini YUMI_BACKUP_DIR=$sent/backups

for name in doctor install install-edge handoff; do
  rc=0; bash "$here/$name.sh" >"$sent.$name.out" 2>&1 || rc=$?
  t "$name.sh passes with inherited home overrides" test "$rc" -eq 0
  [ "$rc" -eq 0 ] || sed 's/^/    /' "$sent.$name.out" | tail -n 5
  rm -f "$sent.$name.out"
done
t "sentinel homes and backups are untouched (file list and contents)" test "$(snapshot)" = "$before"
exit "$status"
