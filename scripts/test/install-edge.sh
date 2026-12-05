#!/usr/bin/env bash
# Prompt install boundaries: render provenance, manifest independence, atomic
# backup/rollback, and restore compatibility with legacy skill backups.
# shellcheck disable=SC2329  # check functions run through t()
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home CLAUDE_HOME=$tmp/home/.claude CODEX_HOME=$tmp/home/.codex ANTIGRAVITY_HOME=$tmp/home/.gemini ORCA_HOME=$tmp/home/orca-override
export YUMI_BACKUP_DIR=$tmp/backups YUMI_EPHEMERAL_GLOB='/nonexistent/*'
status=0
t() { local d=$1; shift; if "$@"; then pass "$d"; else printf 'FAIL: %s\n' "$d"; status=1; fi; }

# No skill manifest, upstream repositories, or skill sources are needed.
m=$tmp/repo
mkdir -p "$m" "$HOME"
cp -R "$root/scripts" "$root/src" "$root/platforms" "$m/"
cp "$root/local.example.yaml" "$m/"
printf 'features:\n  bifrost: false\n  gitea: false\ngitea: {host: h, user: u, org: o, login: l, default_login: "", default_login_owner: ""}\nhindsight: {url: "https://other.example/", bank: other}\nbifrost: {url: "https://b.example/mcp"}\n' > "$tmp/other.yaml"
build() { YUMI_LOCAL=$1 YUMI_DIST=$2 "$m/scripts/build.sh" >/dev/null 2>&1; }
install() { YUMI_DIST=$1 "$m/scripts/install.sh" "${@:2}"; }
snapshot() {
  (cd "$HOME" && find . \( -type f -o -type l \) | sort | while read -r f; do
    printf '%s %s\n' "$f" "$(if [ -L "$f" ]; then readlink "$f"; else sha256sum < "$f"; fi)"
  done)
}

# --- 1. the stamp is not trusted without comparing a fresh render
build "$m/local.example.yaml" "$tmp/dist-example"
forged_stamp_refused() {
  local h; h=$(sha256sum "$tmp/other.yaml" | cut -d' ' -f1)
  printf '%s %s\n' "$h" "$tmp/other.yaml" > "$tmp/dist-example/.values"
  ! install "$tmp/dist-example" --dry-run --require-local >/dev/null 2>"$tmp/err" && grep -q 'not a fresh render' "$tmp/err"
}
t "an example render with a forged stamp is refused" forged_stamp_refused
build "$tmp/other.yaml" "$tmp/dist-other"
genuine_accepted() { install "$tmp/dist-other" --dry-run --require-local >/dev/null 2>&1; }
t "a genuine render works without a skill manifest or sources" genuine_accepted
cp "$tmp/other.yaml" "$tmp/other.bak"
changed_after_build_refused() {
  sed -i 's#https://other.example/#https://changed.example/#' "$tmp/other.yaml"
  ! install "$tmp/dist-other" --dry-run --require-local >/dev/null 2>"$tmp/err" && grep -q 'not a fresh render' "$tmp/err"
}
t "values edited after the build are refused" changed_after_build_refused
cp "$tmp/other.bak" "$tmp/other.yaml"
# Even if only install policy changes, stale renders must not enable a bot write.
sed -i '/^features:/a\  orca_yumi_bot: true' "$tmp/other.yaml"
if install "$tmp/dist-other" --dry-run >/dev/null 2>"$tmp/err"; then fail "accepted a stale bot opt-in"; fi
t "changing only the bot flag requires rebuilding" grep -q 'not a fresh render' "$tmp/err"
cp "$tmp/other.bak" "$tmp/other.yaml"
render_edit_refused() {
  echo 'edited' >> "$tmp/dist-other/claude/CLAUDE.md"
  ! install "$tmp/dist-other" --dry-run >/dev/null 2>"$tmp/err" && grep -q 'not a fresh render' "$tmp/err"
}
t "edited rendered prompt is refused" render_edit_refused
build "$tmp/other.yaml" "$tmp/dist-other"

# --- 2. fault injection works as root and after new and replaced items applied
mkdir -p "$CLAUDE_HOME/agents" "$CODEX_HOME/agents" "$CLAUDE_HOME/skills/local" "$tmp/bin"
echo 'old prompt' > "$CLAUDE_HOME/CLAUDE.md"
echo 'old gate' > "$CODEX_HOME/agents/gate.toml"
echo 'untouched skill' > "$CLAUDE_HOME/skills/local/SKILL.md"
mkdir -p "$HOME/.gemini/config"
echo 'old gemini' > "$HOME/.gemini/config/GEMINI.md"
# cp is overridden only for the install process, never for building its inputs.
real_cp=$(command -v cp)
cat > "$tmp/bin/cp" <<'CP'
#!/usr/bin/env bash
for arg in "$@"; do
  if [ "$arg" = "$YUMI_TEST_FAIL_COPY" ]; then exit 1; fi
done
exec "$YUMI_TEST_REAL_CP" "$@"
CP
chmod +x "$tmp/bin/cp"
export YUMI_TEST_REAL_CP=$real_cp
# A legacy install leaves the bot optional. Opt in for the failure paths.
sed -i '/^features:/a\  orca_yumi_bot: true' "$tmp/other.yaml"
build "$tmp/other.yaml" "$tmp/dist-other"
soul=$ORCA_HOME/bots/yumi/SOUL.md
mkdir -p "$(dirname "$soul")"
start='<!-- yumi:persona:start -->'
end='<!-- yumi:persona:end -->'
for defect in missing neither missing-start missing-end duplicate-start duplicate-end reversed truncated; do
  case $defect in
    missing) rm -f "$soul" ;;
    neither) echo "bot rules" > "$soul" ;;
    missing-start) echo "$end" > "$soul" ;;
    missing-end) echo "$start" > "$soul" ;;
    duplicate-start) printf '%s\n' "$start" "$start" "$end" > "$soul" ;;
    duplicate-end) printf '%s\n' "$start" "$end" "$end" > "$soul" ;;
    reversed) printf '%s\n' "$end" "$start" > "$soul" ;;
    truncated) printf '%s\n' "$start" "<!-- yumi:persona:end" > "$soul" ;;
  esac
  before=$(snapshot)
  if install "$tmp/dist-other" >/dev/null 2>"$tmp/err"; then fail "accepted $defect bot file"; fi
  t "$defect bot file is rejected before any target or backup changes" test "$(snapshot)" = "$before"
  t "$defect bot file creates no backup" test ! -e "$YUMI_BACKUP_DIR"
done
write_test_soul "$soul" /dev/null
rules=$ANTIGRAVITY_HOME/config/rules
mkdir -p "$rules" "$CODEX_HOME/docs/yumi" "$tmp/outside"
echo 'old delegation' > "$rules/yumi-delegation.md"
echo 'old documentation' > "$rules/yumi-documentation.md"
echo 'original writing guide' > "$CODEX_HOME/docs/yumi/writing.md"
echo 'unrelated' > "$rules/yumi-custom.md"
# Preflight includes every file, even after the planned bot update.
reject_unsafe() {
  ! install "$tmp/dist-other" >"$tmp/err" 2>&1 && grep -q 'unsafe' "$tmp/err" &&
    [[ ! -e $YUMI_BACKUP_DIR ]] && cmp -s "$soul" "$tmp/soul-before"
}
cp -p "$soul" "$tmp/soul-before"
ln -s "$tmp/nonexistent" "$CODEX_HOME/docs/yumi/research.md"
t "dangling guide link aborts before backup and bot changes" reject_unsafe
rm "$CODEX_HOME/docs/yumi/research.md"
mv "$rules/yumi-documentation.md" "$tmp/original-rule"
ln -s "$tmp/original-rule" "$rules/yumi-documentation.md"
t "linked retired rule rejected" reject_unsafe
rm "$rules/yumi-documentation.md"
mkdir "$rules/yumi-documentation.md"
t "directory at retired rule rejected" reject_unsafe
rmdir "$rules/yumi-documentation.md"
mv "$tmp/original-rule" "$rules/yumi-documentation.md"
ln -s "$tmp/outside" "$CLAUDE_HOME/docs"
t "symlinked parent of absent guides rejected" reject_unsafe
rm "$CLAUDE_HOME/docs"
# Failing the second retirement leaves the first one already journalled.
export YUMI_TEST_REAL_MV
YUMI_TEST_REAL_MV=$(command -v mv)
# shellcheck disable=SC2016  # Expand arguments in the injected mv, not here.
printf '%s\n' '#!/usr/bin/env bash' \
  'if [[ ${2:-} = "${YUMI_TEST_FAIL_RETIRE:-}" && ${3:-} = *.yumi-old.* ]]; then exit 1; fi' \
  'exec "$YUMI_TEST_REAL_MV" "$@"' > "$tmp/bin/mv"
chmod +x "$tmp/bin/mv"
before=$(snapshot)
if PATH="$tmp/bin:$PATH" YUMI_TEST_FAIL_RETIRE="$rules/yumi-documentation.md" YUMI_TEST_FAIL_COPY='' install "$tmp/dist-other" >"$tmp/err" 2>&1; then
  fail "accepted a failure during the second retirement"
fi
t "failure after one retirement restores both rules, guides, roots and bot" test "$(snapshot)" = "$before"
before=$(snapshot)
rolled_back() {
  ! PATH="$tmp/bin:$PATH" YUMI_TEST_FAIL_COPY="$CODEX_HOME/agents/gate.toml.yumi-new" install "$tmp/dist-other" >/dev/null 2>"$tmp/err"
}
t "a late agent copy failure makes install exit non-zero" rolled_back
t "the failure says it rolled back" grep -q 'rolled back' "$tmp/err"
t "rollback restores the bot, other originals and removes newly installed files" test "$(snapshot)" = "$before"
t "no temporary or aside files remain" test -z "$(find "$HOME" -name '*.yumi-*' -print -quit)"
# The last Antigravity item fails after GEMINI.md, rules, and agents were replaced.
rolled_back_agy() {
  ! PATH="$tmp/bin:$PATH" YUMI_TEST_FAIL_COPY="$HOME/.gemini/config/agents/librarian.md.yumi-new" install "$tmp/dist-other" >/dev/null 2>"$tmp/err2"
}
t "a late Antigravity copy failure makes install exit non-zero" rolled_back_agy
t "the Antigravity failure says it rolled back" grep -q 'rolled back' "$tmp/err2"
t "rollback also restores Antigravity files and removes new ones" test "$(snapshot)" = "$before"
t "no Antigravity temporary or aside files remain" test -z "$(find "$HOME" -name '*.yumi-*' -print -quit)"
# A backup error must abort before the first target changes.
backup_failed_safely() {
  ! PATH="$tmp/bin:$PATH" YUMI_TEST_FAIL_COPY="$CLAUDE_HOME/CLAUDE.md" install "$tmp/dist-other" >/dev/null 2>"$tmp/err" \
    && grep -q 'backup .* failed; nothing was changed' "$tmp/err"
}
t "a failed backup aborts before changes" backup_failed_safely
t "failed backup leaves all targets unchanged" test "$(snapshot)" = "$before"

# --- 3. restore uses backup contents, including valid legacy skill entries
legacy=$tmp/legacy
mkdir -p "$legacy/claude/skills/local" "$legacy/codex/skills/.system" "$legacy/codex/agents" "$CODEX_HOME/skills/.system"
echo 'legacy skill' > "$legacy/claude/skills/local/SKILL.md"
echo 'must not restore' > "$legacy/codex/skills/.system/SKILL.md"
echo 'system protected' > "$CODEX_HOME/skills/.system/SKILL.md"
echo 'legacy gate' > "$legacy/codex/agents/gate.toml"
echo 'legacy prompt' > "$legacy/claude/CLAUDE.md"
mkdir -p "$legacy/antigravity/rules" "$legacy/antigravity/agents"
echo 'legacy gemini' > "$legacy/antigravity/GEMINI.md"
echo 'legacy skills json' > "$legacy/antigravity/skills.json"
echo 'legacy rule' > "$legacy/antigravity/rules/yumi-documentation.md"
echo 'legacy agy gate' > "$legacy/antigravity/agents/gate.md"
ln -s "$tmp/legacy-target" "$legacy/claude/skills/linked"
echo 'new item without backup' > "$CODEX_HOME/AGENTS.md"
# A corrupt old manifest is ignored just as an absent one is.
echo 'not: [valid yaml' > "$m/skills.yaml"
before=$(snapshot)
"$m/scripts/restore.sh" "$legacy" --dry-run > "$tmp/out" 2>&1
t "legacy restore dry run changes nothing" test "$(snapshot)" = "$before"
"$m/scripts/restore.sh" "$legacy" > "$tmp/out" 2>&1
t "restore works independently of a corrupt manifest" test "$(cat "$CLAUDE_HOME/CLAUDE.md")" = 'legacy prompt'
t "restore supports a legacy skill directory" test "$(cat "$CLAUDE_HOME/skills/local/SKILL.md")" = 'legacy skill'
t "restore supports a dangling legacy skill symlink" test "$(readlink "$CLAUDE_HOME/skills/linked")" = "$tmp/legacy-target"
t "restore supports agent backups" test "$(cat "$CODEX_HOME/agents/gate.toml")" = 'legacy gate'
t "restore supports Antigravity GEMINI.md and skills.json backups" test "$(cat "$HOME/.gemini/config/GEMINI.md")$(cat "$HOME/.gemini/config/skills.json")" = 'legacy geminilegacy skills json'
t "restore supports Antigravity rule and agent backups" test "$(cat "$HOME/.gemini/config/rules/yumi-documentation.md")$(cat "$HOME/.gemini/config/agents/gate.md")" = 'legacy rulelegacy agy gate'
t "restore rejects protected dot-directory skill names" test "$(cat "$CODEX_HOME/skills/.system/SKILL.md")" = 'system protected'
t "restore leaves paths without backups in place" test "$(cat "$CODEX_HOME/AGENTS.md")" = 'new item without backup'
t "restore explains native skills CLI rollback boundary" grep -q 'not a native skills CLI rollback' "$tmp/out"
exit "$status"
