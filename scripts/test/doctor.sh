#!/usr/bin/env bash
# Offline doctor tests: isolated renders, a tiny lock, shared skills and defects.
# shellcheck disable=SC2329
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home CLAUDE_HOME=$tmp/home/.claude CODEX_HOME=$tmp/home/.codex ANTIGRAVITY_HOME=$tmp/home/.gemini ORCA_HOME=$tmp/home/orca-override TMPDIR=$tmp/scratch
export YUMI_DIST=$tmp/repo/dist YUMI_BACKUP_DIR=$tmp/backups
export YUMI_LOCAL=$tmp/repo/local.example.yaml YUMI_EPHEMERAL_GLOB='/nonexistent/*'
m=$tmp/repo
mkdir -p "$m" "$HOME" "$TMPDIR"
cp -R "$root/scripts" "$root/src" "$root/platforms" "$root/templates" "$m/"
sed 's/^  orca_yumi_bot: false/  orca_yumi_bot: true/' "$root/local.example.yaml" > "$YUMI_LOCAL"
soul=$ORCA_HOME/bots/yumi/SOUL.md
write_test_soul "$soul" /dev/null
mkdir -p "$m/.agents/skills/remote" "$m/skills/local"
printf -- '---\nname: remote\ndescription: Remote fixture.\n---\nBody.\n' > "$m/.agents/skills/remote/SKILL.md"
printf -- '---\nname: local\ndescription: Local fixture.\n---\nBody.\n' > "$m/skills/local/SKILL.md"
python3 -I - "$m" <<'PYCODE'
import hashlib, json, pathlib, sys
m = pathlib.Path(sys.argv[1])
h = hashlib.sha256(b'SKILL.md' + (m/'.agents/skills/remote/SKILL.md').read_bytes()).hexdigest()
(m/'skills-lock.json').write_text(json.dumps({'version': 1, 'skills': {'remote': {'source': 'example/skills', 'sourceType': 'github', 'ref': 'a'*40, 'skillPath': 'skills/remote/SKILL.md', 'computedHash': h, 'installMode': 'copy'}}}))
PYCODE
cp "$m/skills-lock.json" "$tmp/lock.good"
printf '# Fixture\n\n| **local** | local | fixture |\n| **remote** | remote | fixture |\n| **hindsight-coding-agent** | external | fixture |\n' > "$m/README.md"
git -C "$m" init -q
git -C "$m" add README.md skills-lock.json skills scripts src platforms templates local.example.yaml
"$m/scripts/build.sh" >/dev/null 2>&1
"$m/scripts/install.sh" >/dev/null 2>&1
link_skills() {
  mkdir -p "$CLAUDE_HOME/skills" "$HOME/.agents/skills"
  rm -rf "$CLAUDE_HOME/skills/remote" "$CLAUDE_HOME/skills/local" "$HOME/.agents/skills/remote" "$HOME/.agents/skills/local"
  cp -R "$m/.agents/skills/remote" "$HOME/.agents/skills/"
  cp -R "$m/skills/local" "$HOME/.agents/skills/"
  ln -s "$HOME/.agents/skills/remote" "$CLAUDE_HOME/skills/remote"
  ln -s '../../.agents/skills/local' "$CLAUDE_HOME/skills/local"
}
link_skills
status=0
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }
run_doctor() { "$m/scripts/doctor.sh" > "$tmp/out" 2>&1 || true; }
exit_code() { local rc=0; "$m/scripts/doctor.sh" >/dev/null 2>&1 || rc=$?; echo "$rc"; }
says() { grep -qE -- "$1" "$tmp/out"; }
reinstall() { "$m/scripts/install.sh" >/dev/null 2>&1; }
snapshot() { find "$HOME" "$m/dist" "$m/skills" "$m/.agents" -printf '%y %p %l\n' | sort; find "$HOME" "$m/dist" "$m/skills" "$m/.agents" -type f -exec sha256sum {} + | sort; sha256sum "$m/skills-lock.json"; }
run_doctor
t "a clean install exits 0" test "$(exit_code)" = 0
t "a clean install matches lock and local sources" says 'README skills table matches the lock and local sources'
printf '\nExtra bot rule\n' >> "$soul"
t "doctor accepts edits outside the bot markers" test "$(exit_code)" = 0
cp "$soul" "$tmp/good-soul"
sed -i '/<!-- yumi:persona:start -->/a changed' "$soul"
t "doctor rejects edits inside the bot block" test "$(exit_code)" != 0
run_doctor
t "doctor identifies drift in the bot block" says 'Orca persona block differs'
printf '<!-- yumi:persona:start -->\n' > "$soul"
t "doctor rejects invalid bot markers" test "$(exit_code)" != 0
rm "$soul"
t "doctor rejects a missing enabled bot file" test "$(exit_code)" != 0
cp "$tmp/good-soul" "$soul"
mkdir -p "$m/skills/synced/foo"
cp "$m/skills/local/SKILL.md" "$m/skills/synced/foo/SKILL.md"
t "nested synced folders are not treated as local source skills" test "$(exit_code)" = 0
mkdir -p "$m/skills/remote"
printf 'retired local copy; the lock owns this name\n' > "$m/skills/remote/SKILL.md"
t "ignored retired local copies do not shadow locked sources" test "$(exit_code)" = 0
rm "$CLAUDE_HOME/skills/local"
ln -s "$m/skills/local" "$CLAUDE_HOME/skills/local"
run_doctor
t "a link to identical repo content does not pass shared target validation" says 'expected a symlink to the shared skill:'
rm "$CLAUDE_HOME/skills/local"
cp -R "$m/skills/local" "$CLAUDE_HOME/skills/"
run_doctor
t "a duplicate Claude copy fails even when its content matches" says 'expected a symlink to the shared skill:'
rm -r "$CLAUDE_HOME/skills/local"
ln -s "$tmp/missing" "$CLAUDE_HOME/skills/local"
run_doctor
t "a dangling Claude link fails shared target validation" says 'expected a symlink to the shared skill:'
link_skills
rm -r "$HOME/.agents/skills/local"
ln -s "$m/skills/local" "$HOME/.agents/skills/local"
run_doctor
t "the shared skill must be a real directory" says 'expected a real skill directory:'
link_skills
before=$(snapshot); run_doctor
t "doctor writes neither homes, skill sources, lock nor dist" test "$(snapshot)" = "$before"
echo tampered >> "$CLAUDE_HOME/CLAUDE.md"; run_doctor
t "edited CLAUDE.md is reported" says 'installed: CLAUDE.md differs'
t "an edited install exits non-zero" test "$(exit_code)" != 0
reinstall
echo tampered >> "$HOME/.gemini/config/GEMINI.md"; run_doctor
t "edited Antigravity GEMINI.md is reported" says 'installed: antigravity GEMINI.md differs'
reinstall
rm "$HOME/.gemini/config/skills.json"; run_doctor
t "missing Antigravity skills.json is reported" says 'installed: antigravity skills.json is missing'
reinstall
rm "$HOME/.gemini/config/agents/librarian.md"; run_doctor
t "missing Antigravity agent is reported" says 'installed: antigravity agent librarian.md is missing'
reinstall
mkdir -p "$ANTIGRAVITY_HOME/config/rules"
for name in yumi-documentation.md yumi-delegation.md; do
  old=$ANTIGRAVITY_HOME/config/rules/$name
  echo short > "$old"; run_doctor
  t "even a short retired rule fails: $name" says "FAIL  retired rule still installed: .*$name"
  rm "$old"
  ln -s "$tmp/missing" "$old"; run_doctor
  t "dangling retired rule fails: $name" says "FAIL  retired rule still installed: .*$name"
  rm "$old"
done
echo custom > "$ANTIGRAVITY_HOME/config/rules/yumi-custom.md"
t "doctor tolerates unrelated rules" test "$(exit_code)" = 0
guide=$CODEX_HOME/docs/yumi/memory.md
echo changed >> "$guide"; run_doctor
t "edited guide fails doctor" says 'FAIL  installed: codex docs/yumi/memory.md differs'
reinstall
sed -i 's|docs/yumi/memory.md)|docs/yumi/missing.md)|' "$CODEX_HOME/AGENTS.md"; run_doctor
t "wrong reference target fails doctor" says 'FAIL  codex Reference Guides links'
reinstall
sed -i 's/global_persona: true/global_persona: false/' "$YUMI_LOCAL"
"$m/scripts/build.sh" >/dev/null 2>&1
run_doctor
t "disabled installed persona fails doctor" says 'FAIL  disabled reference still installed'
reinstall
ln -s "$tmp/missing" "$CODEX_HOME/docs/yumi/persona.md"; run_doctor
t "dangling disabled persona fails doctor" says 'FAIL  disabled reference still installed'
rm "$CODEX_HOME/docs/yumi/persona.md"
echo "second global rules" > "$HOME/.gemini/GEMINI.md"; run_doctor
t "a second global GEMINI.md is a warning" says 'warn  antigravity: .*/.gemini/GEMINI.md also exists'
t "a second global GEMINI.md does not fail doctor" test "$(exit_code)" = 0
rm "$HOME/.gemini/GEMINI.md"
printf '{"mcpServers":{"other":{"url":"https://x.example/mcp"}}}' > "$HOME/.gemini/config/mcp_config.json"; run_doctor
t "an MCP config missing the template servers is a warning" says 'warn  settings \(antigravity\): 3 template key'
python3 -I - "$HOME/.gemini/config/mcp_config.json" "$HOME" <<'PY'
import json, pathlib, sys
path, home = sys.argv[1:]
pathlib.Path(path).write_text(json.dumps({"mcpServers": {
    "codegraph": {"command": "codegraph", "args": ["serve", "--mcp"]},
    "hindsight": {"command": "node", "args": [f"{home}/.hindsight/coding-agents/dist/mcp-server.js"],
                  "env": {"HINDSIGHT_MCP_HARNESS": "antigravity-cli"}},
    "qmd": {"serverUrl": "http://127.0.0.1:8181/mcp"},
}}))
PY
run_doctor
t "an MCP config covering the template is ok" says 'ok    settings \(antigravity\): the live file covers the template'
rm "$HOME/.gemini/config/mcp_config.json"
rm "$CLAUDE_HOME/agents/gate.md"; run_doctor
t "missing agent is reported" says 'installed: claude agent gate.md is missing'
reinstall
rm -r "$HOME/.agents/skills/remote"; run_doctor
t "missing native Codex skill is reported" says 'skill remote \(codex\): not installed'
link_skills
echo tampered >> "$m/.agents/skills/remote/SKILL.md"; run_doctor
t "edited downloaded skill fails lock hash" says 'skill remote \(project lock\): content differs'
sed -i '$d' "$m/.agents/skills/remote/SKILL.md"
echo extra > "$CLAUDE_HOME/skills/remote/extra.txt"; run_doctor
t "added shared files fail the content hash" says 'skill remote \(codex\): content differs'
rm "$CLAUDE_HOME/skills/remote/extra.txt"
echo changed >> "$m/skills/local/SKILL.md"; run_doctor
t "local source changes require refreshing shared content" says 'skill local \(codex local\): content differs'
sed -i '$d' "$m/skills/local/SKILL.md"
python3 -I - "$m/skills-lock.json" <<'PYCODE'
import json, pathlib, sys
p=pathlib.Path(sys.argv[1]); d=json.loads(p.read_text());d['skills']['remote']['ref']='main';p.write_text(json.dumps(d))
PYCODE
run_doctor
t "unpinned lock refs are rejected" says 'invalid or unpinned entry: remote'
cp "$tmp/lock.good" "$m/skills-lock.json"
python3 -I - "$m/skills-lock.json" <<'PYCODE'
import json, pathlib, sys
p=pathlib.Path(sys.argv[1]); d=json.loads(p.read_text())
d['skills']['remote']={'source':'evil.example','sourceUrl':'https://evil.example/skills/remote','sourceType':'well-known','computedHash':'a'*64,'wellKnownDigest':'sha256:'+'b'*64}
p.write_text(json.dumps(d))
PYCODE
run_doctor
t "non-clawhub well-known sources are rejected" says 'invalid or unpinned entry: remote'
cp "$tmp/lock.good" "$m/skills-lock.json"
printf '{broken' > "$m/skills-lock.json"; run_doctor
t "malformed lock is rejected" says 'FAIL  skills-lock.json:'
cp "$tmp/lock.good" "$m/skills-lock.json"
mv "$m/skills-lock.json" "$m/skills-lock.saved"; run_doctor
t "missing lock is rejected" says 'FAIL  skills-lock.json:'
mv "$m/skills-lock.saved" "$m/skills-lock.json"
head -c 40000 /dev/zero | tr '\0' x > "$CODEX_HOME/AGENTS.md"; run_doctor
t "an AGENTS.md above project_doc_max_bytes is a warning" says 'warn  size: .*AGENTS.md is 40000 bytes'
cp "$CODEX_HOME/config.toml" "$tmp/config.saved" 2>/dev/null || : > "$tmp/config.saved"
printf '  project_doc_max_bytes = 65_536\n[profiles.x]\nproject_doc_max_bytes = 10\n' > "$CODEX_HOME/config.toml"; run_doctor
t "a raised project_doc_max_bytes covers a large AGENTS.md" says 'ok    size: .*AGENTS.md is 40000 bytes \(project_doc_max_bytes 65536\)'
printf '[profiles.x]\nproject_doc_max_bytes = 65536\n' > "$CODEX_HOME/config.toml"; run_doctor
t "a table-scoped project_doc_max_bytes is not the root setting" says 'warn  size: .*AGENTS.md is 40000 bytes, at or above project_doc_max_bytes \(32768\)'
cp "$tmp/config.saved" "$CODEX_HOME/config.toml"
reinstall
printf '\n[missing](not-tracked.md)\n' >> "$m/README.md"; run_doctor
t "README links to untracked files are rejected" says 'README points at files that are not tracked'
sed -i '$d' "$m/README.md"
echo stale >> "$m/dist/claude/CLAUDE.md"; run_doctor
t "stale dist is a warning" says 'warn  dist/ is stale'
rm -rf "$m/dist"; run_doctor
t "missing dist is a warning" says 'warn  dist/ has not been built'
exit "$status"
