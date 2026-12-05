#!/usr/bin/env bash
# install.sh against a throw-away HOME: dry run, first install, idempotence,
# backups, restore, the ephemeral-path guard, and protected skill directories.
# Covers Claude Code, Codex, and Antigravity CLI (GEMINI.md, guides, agents, skills.json).
# shellcheck disable=SC2329  # the check functions are invoked indirectly through t()
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home
export CLAUDE_HOME=$HOME/.claude CODEX_HOME=$HOME/.codex ANTIGRAVITY_HOME=$HOME/.gemini ORCA_HOME=$tmp/home/orca-override
export YUMI_DIST=$tmp/dist YUMI_BACKUP_DIR=$tmp/backups YUMI_LOCAL="$root/local.example.yaml"
mkdir -p "$CLAUDE_HOME/skills/hindsight-coding-agent" "$CLAUDE_HOME/skills/analyze" "$CLAUDE_HOME/skills/synced" "$CLAUDE_HOME/skills/unrelated" \
         "$CODEX_HOME/skills/.system" "$CODEX_HOME/skills/pdf" "$HOME/.agents/skills/shared" "$HOME/.gemini/config"
echo "managed elsewhere" > "$CLAUDE_HOME/skills/hindsight-coding-agent/SKILL.md"
echo "old prompt" > "$CLAUDE_HOME/CLAUDE.md"
echo "old skill" > "$CLAUDE_HOME/skills/analyze/SKILL.md"
echo '{"keep":"me"}' > "$CLAUDE_HOME/settings.json"
echo 'model = "keep"' > "$CODEX_HOME/config.toml"
echo "secret" > "$CODEX_HOME/auth.json"
echo "sync" > "$CLAUDE_HOME/skills/synced/x"
echo "sys" > "$CODEX_HOME/skills/.system/x"
echo "other" > "$HOME/.agents/skills/shared/SKILL.md"
echo "old gemini" > "$HOME/.gemini/config/GEMINI.md"
echo '{"entries":[]}' > "$HOME/.gemini/config/skills.json"
echo '{"mcpServers":{"keep":{"headers":{"x-bf-vk":"SECRET-AGY"}}}}' > "$HOME/.gemini/config/mcp_config.json"
echo '{"userSettings":{"keep":"cfg"}}' > "$HOME/.gemini/config/config.json"

mkdir -p "$ANTIGRAVITY_HOME/config/rules" "$CLAUDE_HOME/docs/yumi"
for name in yumi-delegation yumi-documentation custom; do echo "$name" > "$ANTIGRAVITY_HOME/config/rules/$name.md"; done
echo 'previous guide' > "$CLAUDE_HOME/docs/yumi/writing.md"
echo 'user sibling' > "$CLAUDE_HOME/docs/keep.md"
echo 'user guide' > "$CLAUDE_HOME/docs/yumi/keep.md"

"$root/scripts/build.sh" >/dev/null 2>&1

snapshot() {
  (cd "$HOME" && find . \( -type f -o -type l \) | sort | while read -r f; do
    printf '%s %s\n' "$f" "$(if [ -L "$f" ]; then readlink "$f"; else sha256sum < "$f"; fi)"
  done)
}
skill_snapshot() {
  find "$CLAUDE_HOME/skills" "$CODEX_HOME/skills" "$HOME/.agents" | sort | while read -r f; do
    if [ -L "$f" ]; then printf 'link %s %s\n' "$f" "$(readlink "$f")"
    elif [ -d "$f" ]; then printf 'dir %s\n' "$f"
    else printf 'file %s %s\n' "$f" "$(sha256sum < "$f")"; fi
  done
}
skills_before=$(skill_snapshot)
before=$(snapshot)
status=0
# t <description> <command...>: pass when the command succeeds.
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }

home_unchanged()  { [ "$(snapshot)" = "$before" ]; }
no_backup_dir()   { [ ! -d "$tmp/backups" ]; }
guard_refuses()   { ! YUMI_EPHEMERAL_GLOB="$root" "$root/scripts/install.sh" >/dev/null 2>"$tmp/err" && grep -q 'temporary worktree' "$tmp/err"; }
backup_dir()      { find "$tmp/backups" -mindepth 1 -maxdepth 1 -type d | head -n 1; }
backups_exist()   { local b; b=$(backup_dir); [ -n "$b" ] && [ "$(cat "$b/claude/CLAUDE.md")" = "old prompt" ] && [ "$(cat "$b/antigravity/GEMINI.md")" = "old gemini" ] && [ "$(cat "$b/antigravity/skills.json")" = '{"entries":[]}' ] && [ ! -e "$b/claude/skills" ] && [ ! -e "$b/codex/skills" ]; }
secrets_intact()  { [ "$(cat "$CLAUDE_HOME/settings.json")" = '{"keep":"me"}' ] && [ "$(cat "$CODEX_HOME/config.toml")" = 'model = "keep"' ] && [ "$(cat "$CODEX_HOME/auth.json")" = secret ] && [ "$(cat "$HOME/.gemini/config/mcp_config.json")" = '{"mcpServers":{"keep":{"headers":{"x-bf-vk":"SECRET-AGY"}}}}' ] && [ "$(cat "$HOME/.gemini/config/config.json")" = '{"userSettings":{"keep":"cfg"}}' ]; }
unlisted_intact() { [ "$(cat "$CLAUDE_HOME/skills/synced/x")" = sync ] && [ "$(cat "$CODEX_HOME/skills/.system/x")" = sys ] && [ -d "$CLAUDE_HOME/skills/unrelated" ] && [ -d "$CODEX_HOME/skills/pdf" ]; }
skills_intact() { [ "$(skill_snapshot)" = "$skills_before" ]; }
agents_home_intact() { [ "$(cat "$HOME/.agents/skills/shared/SKILL.md")" = other ]; }
agents_installed()   { [ -f "$CLAUDE_HOME/agents/gate.md" ] && [ -f "$CODEX_HOME/agents/gate.toml" ] && [ -f "$HOME/.gemini/config/agents/gate.md" ] && [ -f "$HOME/.gemini/config/agents/librarian.md" ]; }
agy_matches_dist()   { local f; cmp -s "$YUMI_DIST/antigravity/GEMINI.md" "$HOME/.gemini/config/GEMINI.md" && cmp -s "$YUMI_DIST/antigravity/skills.json" "$HOME/.gemini/config/skills.json" \
                         && for f in "$YUMI_DIST"/antigravity/docs/yumi/*.md; do cmp -s "$f" "$HOME/.gemini/config/docs/yumi/$(basename "$f")" || return 1; done \
                         && for f in "$YUMI_DIST"/antigravity/agents/*.md; do cmp -s "$f" "$HOME/.gemini/config/agents/$(basename "$f")" || return 1; done; }
backup_count()    { find "$tmp/backups" -mindepth 1 -maxdepth 1 -type d | wc -l; }

require_local_refuses() {
  ! "$root/scripts/install.sh" --allow-ephemeral --require-local >/dev/null 2>"$tmp/err3" && grep -q 'require-local' "$tmp/err3"
}

# 1. the checkout guard applies even though prompt files are copied.
t "refuses installing prompts from an ephemeral checkout" guard_refuses
t "refused install changed nothing" home_unchanged

# 2. dry run writes nothing.
"$root/scripts/install.sh" --dry-run --allow-ephemeral >/dev/null 2>&1
t "dry run changed nothing" home_unchanged
t "dry run created no backup directory" no_backup_dir

# 3. real install.
install_succeeds() { "$root/scripts/install.sh" --allow-ephemeral >"$tmp/install.out" 2>&1; }
t "install succeeds" install_succeeds
t "CLAUDE.md copied" cmp -s "$YUMI_DIST/claude/CLAUDE.md" "$CLAUDE_HOME/CLAUDE.md"
t "AGENTS.md copied" cmp -s "$YUMI_DIST/codex/AGENTS.md" "$CODEX_HOME/AGENTS.md"
t "agents copied" agents_installed
t "Antigravity GEMINI.md, skills.json, guides and agents are copied" agy_matches_dist
t "Antigravity install leaves the second global ~/.gemini/GEMINI.md alone" test ! -e "$HOME/.gemini/GEMINI.md"
t "Antigravity skills.json points at the shared skills directory" grep -qF "\"$HOME/.agents/skills\"" "$HOME/.gemini/config/skills.json"
t "replaced prompt was backed up without touching skills" backups_exist
t "external skill is left exactly as it was" test "$(cat "$CLAUDE_HOME/skills/hindsight-coding-agent/SKILL.md")" = "managed elsewhere"
t "external skill is not turned into a link" test ! -L "$CLAUDE_HOME/skills/hindsight-coding-agent"
for name in yumi-delegation yumi-documentation; do
  t "retired $name removed" test ! -e "$ANTIGRAVITY_HOME/config/rules/$name.md"
  t "original $name backed up" grep -Fxq "$name" "$(backup_dir)/antigravity/rules/$name.md"
done
t "custom rule retained" grep -Fxq custom "$ANTIGRAVITY_HOME/config/rules/custom.md"
# 4. never-touch list.
t "settings, config, and credentials untouched" secrets_intact
t "synced, .system, and unlisted skills untouched" unlisted_intact
t "all skill directory contents are unchanged" skills_intact
t "existing local skill is not replaced by a symlink" test ! -L "$CLAUDE_HOME/skills/analyze"
t "the shared ~/.agents directory untouched" agents_home_intact

# 5. restore puts the originals back (and a dry run changes nothing).
bk=$(backup_dir)
pre_restore=$(snapshot)
"$root/scripts/restore.sh" "$bk" --dry-run >/dev/null 2>&1
t "restore --dry-run changed nothing" test "$(snapshot)" = "$pre_restore"
"$root/scripts/restore.sh" "$bk" >/dev/null 2>&1
t "restore brings back the old prompt" test "$(cat "$CLAUDE_HOME/CLAUDE.md")" = "old prompt"
t "restore brings back the old Antigravity GEMINI.md and skills.json" test "$(cat "$HOME/.gemini/config/GEMINI.md")$(cat "$HOME/.gemini/config/skills.json")" = 'old gemini{"entries":[]}'
t "restore recovers one guide" grep -Fxq 'previous guide' "$CLAUDE_HOME/docs/yumi/writing.md"
t "restore preserves docs siblings" grep -Fxq 'user sibling' "$CLAUDE_HOME/docs/keep.md"
t "restore preserves unrelated guide" grep -Fxq 'user guide' "$CLAUDE_HOME/docs/yumi/keep.md"
t "new guide without backup stays installed" test -f "$CLAUDE_HOME/docs/yumi/memory.md"
for name in yumi-delegation yumi-documentation; do
  t "restore recovers $name" grep -Fxq "$name" "$ANTIGRAVITY_HOME/config/rules/$name.md"
done
t "restore leaves skill directories untouched" skills_intact
t "restore leaves newly installed agents in place" agents_installed
t "restore leaves the settings and credentials alone" secrets_intact
"$root/scripts/install.sh" --allow-ephemeral >/dev/null 2>&1

# 6. --require-local.
t "--require-local refuses files rendered from the example values" require_local_refuses

# 7. idempotence.
count=$(backup_count)
out=$("$root/scripts/install.sh" --allow-ephemeral 2>&1)
t "second run reports no changes" grep -q 'no changes' <<<"$out"
t "second run made no new backup" test "$(backup_count)" = "$count"
t "default install leaves the Orca home absent" test ! -e "$ORCA_HOME"

export YUMI_LOCAL=$tmp/bot.yaml
sed 's/^  orca_yumi_bot: false/  orca_yumi_bot: true/' "$root/local.example.yaml" > "$YUMI_LOCAL"
"$root/scripts/build.sh" >/dev/null 2>&1
soul=$ORCA_HOME/bots/yumi/SOUL.md
printf 'Old persona\n' > "$tmp/old-persona"
write_test_soul "$soul" "$tmp/old-persona"
chmod 600 "$soul"
cp "$soul" "$tmp/original"
write_test_soul "$tmp/expected" "$YUMI_DIST/orca/yumi-persona.md"
export YUMI_BACKUP_DIR=$tmp/bot-backups
"$root/scripts/install.sh" --allow-ephemeral --dry-run >"$tmp/plan" 2>&1
t "dry run lists the bot file" grep -qF "$soul" "$tmp/plan"
t "dry run preserves the entire bot file" cmp -s "$soul" "$tmp/original"
t "dry run creates no bot backup" test ! -e "$YUMI_BACKUP_DIR"
t "opt-in bot install succeeds" install_succeeds
t "only the marked body changes, preserving all other bytes" cmp -s "$soul" "$tmp/expected"
t "the bot file retains its permissions" python3 -I -c 'import os, stat, sys; assert stat.S_IMODE(os.stat(sys.argv[1]).st_mode) == 0o600' "$soul"
bk=$(find "$YUMI_BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d)
t "backup contains the original whole bot file" cmp -s "$bk/orca/yumi/SOUL.md" "$tmp/original"
out=$("$root/scripts/install.sh" --allow-ephemeral 2>&1)
t "repeat bot sync plans no changes" grep -q 'no changes' <<<"$out"
"$root/scripts/restore.sh" "$bk" --dry-run >/dev/null 2>&1
t "restore dry run preserves the installed bot file" cmp -s "$soul" "$tmp/expected"
"$root/scripts/restore.sh" "$bk" >/dev/null 2>&1
t "restore recovers the complete original bot file" cmp -s "$soul" "$tmp/original"
printf 'prefix<!-- yumi:persona:start --><!-- yumi:persona:end -->suffix' > "$soul"
t "an adjacent pair of markers is accepted" install_succeeds
{
  printf 'prefix<!-- yumi:persona:start -->\n'
  cat "$YUMI_DIST/orca/yumi-persona.md"
  printf '<!-- yumi:persona:end -->suffix'
} > "$tmp/expected"
t "sync preserves bytes adjacent to marker tokens" cmp -s "$soul" "$tmp/expected"
# Removing the optional guide is an ordinary, reversible install action.
export YUMI_BACKUP_DIR=$tmp/neutral-backups
sed -i 's/^  global_persona: true/  global_persona: false/' "$YUMI_LOCAL"
"$root/scripts/build.sh" >/dev/null 2>&1
cp "$CODEX_HOME/docs/yumi/persona.md" "$tmp/expected-guide"
before=$(snapshot)
"$root/scripts/install.sh" --allow-ephemeral --dry-run > "$tmp/plan" 2>&1
t "dry run lists optional guide retirement" grep -Fq "retire $CODEX_HOME/docs/yumi/persona.md" "$tmp/plan"
t "dry run leaves enabled persona in place" home_unchanged
t "switch to neutral roots succeeds" install_succeeds
bk=$(find "$YUMI_BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d)
for plat in claude codex antigravity; do
  case $plat in
    claude) home=$CLAUDE_HOME ;;
    codex) home=$CODEX_HOME ;;
    antigravity) home=$ANTIGRAVITY_HOME/config ;;
  esac
  t "$plat disabled guide is absent" test ! -e "$home/docs/yumi/persona.md"
  t "$plat retired guide is backed up byte-for-byte" cmp -s "$bk/$plat/docs/yumi/persona.md" "$tmp/expected-guide"
done
"$root/scripts/restore.sh" "$bk" > /dev/null 2>&1
t "restore brings enabled guide and previous root back together" home_unchanged
exit "$status"
