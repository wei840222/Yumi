#!/usr/bin/env bash
# shellcheck disable=SC2016  # Markdown assertions contain literal backticks.
# Public-safe structure test: build with local.example.yaml only. Runs anywhere.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
YUMI_LOCAL="$root/local.example.yaml" YUMI_DIST="$out" "$root/scripts/build.sh" 2>/dev/null \
  || fail "build with local.example.yaml failed"

# Personal strings, when the maintainer's local.yaml exists (none are written here).
# shellcheck source=scripts/lib.sh
. "$root/scripts/lib.sh"
mapfile -t personal < <(personal_patterns "$root/local.yaml")

status=0
while IFS= read -r f; do
  for pat in "${personal[@]}"; do
    [ -n "$pat" ] || continue
    if grep -qF -- "$pat" "$f"; then printf 'FAIL: %s contains a personal value from local.yaml\n' "${f#"$out"/}"; status=1; fi
  done
  if grep -q 'bifrost' "$f"; then printf 'FAIL: %s mentions bifrost with features.bifrost=false\n' "${f#"$out"/}"; status=1; fi
  if grep -q '{{' "$f"; then printf 'FAIL: %s has unrendered template syntax\n' "${f#"$out"/}"; status=1; fi
done < <(find "$out" -type f | sort)
# TOML agents must parse; Markdown agents must keep a complete frontmatter.
python3 -I - "$out" <<'PY' || status=1
import glob, json, os, re, sys, tomllib
out = sys.argv[1]
bad = 0
for f in sorted(glob.glob(out + "/codex/agents/*.toml")):
    try:
        d = tomllib.load(open(f, "rb"))
        assert {"name", "description", "developer_instructions"} <= set(d)
    except Exception as e:
        print(f"FAIL: {f}: {e}"); bad = 1
for f in sorted(glob.glob(out + "/claude/agents/*.md")):
    parts = open(f, encoding="utf-8").read().split("---\n")
    keys = [l.split(":")[0] for l in parts[1].splitlines()] if len(parts) > 2 else []
    if keys != ["name", "description", "tools", "disallowedTools", "omitClaudeMd", "maxTurns"]:
        print(f"FAIL: {f}: frontmatter keys {keys}"); bad = 1
# Antigravity: a misspelled or unknown name in `tools` can hang the subagent, so only
# native tool names verified against agy 1.5.3 are accepted.
NATIVE_TOOLS = {"read_file", "edit_file", "write_file", "run_command", "manage_task", "search_web"}
for f in sorted(glob.glob(out + "/antigravity/agents/*.md")):
    text = open(f, encoding="utf-8").read()
    parts = text.split("---\n")
    lines = parts[1].splitlines() if len(parts) > 2 else []
    keys = [l.split(":")[0] for l in lines]
    if keys != ["name", "description", "tools", "subagent", "mainAgent"]:
        print(f"FAIL: {f}: frontmatter keys {keys}"); bad = 1; continue
    tools = [t.strip() for t in re.fullmatch(r"tools: \[(.*)\]", lines[2]).group(1).split(",")]
    if not tools or not set(tools) <= NATIVE_TOOLS or {"edit_file", "write_file"} & set(tools):
        print(f"FAIL: {f}: tools {tools} must be read-only native tools"); bad = 1
    if lines[3:] != ["subagent: true", "mainAgent: false"]:
        print(f"FAIL: {f}: a review/research leaf must be subagent-only: {lines[3:]}"); bad = 1
for f in sorted(glob.glob(out + "/antigravity/rules/*.md")):
    if not open(f, encoding="utf-8").read().startswith("---\ntrigger: always_on\n---\n"):
        print(f"FAIL: {f}: rule files need always_on frontmatter"); bad = 1
if sorted(os.path.basename(f) for f in glob.glob(out + "/antigravity/rules/*.md")) != ["yumi-delegation.md", "yumi-documentation.md"]:
    print("FAIL: antigravity rules are not exactly yumi-delegation.md and yumi-documentation.md"); bad = 1
for f in [out + "/antigravity/GEMINI.md"] + glob.glob(out + "/antigravity/rules/*.md"):
    if os.path.getsize(f) > 24000:
        print(f"FAIL: {f} exceeds the Antigravity 24000-byte rule cap"); bad = 1
# The split must not lose a section: GEMINI.md plus the rules cover every H2 of the Claude prompt.
def h2(path): return set(re.findall(r"^## (.+)$", open(path, encoding="utf-8").read(), re.M))
claude_h2 = h2(out + "/claude/CLAUDE.md")
agy_h2 = h2(out + "/antigravity/GEMINI.md")
for f in glob.glob(out + "/antigravity/rules/*.md"): agy_h2 |= h2(f)
agy_h2 = {"Skills" if s == "Skills and Research Tools" else s for s in agy_h2}
if claude_h2 != agy_h2:
    print(f"FAIL: antigravity prompt sections differ from Claude's: {sorted(claude_h2 ^ agy_h2)}"); bad = 1
try:
    entries = json.load(open(out + "/antigravity/skills.json"))["entries"]
    assert len(entries) == 1 and os.path.isabs(entries[0]["path"]) and entries[0]["path"].endswith("/.agents/skills")
except Exception as e:
    print(f"FAIL: antigravity/skills.json: {e!r}"); bad = 1
for relative in ["claude/CLAUDE.md", "codex/AGENTS.md", "antigravity/GEMINI.md"]:
    text = open(out + "/" + relative, encoding="utf-8").read()
    # Upstream treemd skills can include TUI examples. The shared prompt must
    # retain the agent's non-interactive invocation rule on both platforms.
    if not all(rule in text for rule in ["When running `treemd` as an agent", "--query-help", "Never invoke it with only a file, directory, glob, or no arguments"]):
        print(f"FAIL: {relative}: missing treemd non-interactive command rule"); bad = 1
    if not all(rule in text for rule in ["Standalone skills can reference files", "skills-lock.json", "recorded `ref`", "not a registered agent type"]):
        print(f"FAIL: {relative}: missing pinned standalone resource fallback"); bad = 1
sys.exit(bad)
PY

# The reviewer-agent workflow is opt-in: absent from the generic build, present on every platform when enabled.
review_files=(claude/CLAUDE.md codex/AGENTS.md antigravity/rules/yumi-delegation.md)
for f in "${review_files[@]}"; do
  if grep -q 'openclaw agent' "$out/$f"; then printf 'FAIL: %s has the reviewer workflow with features.review_agent=false\n' "$f"; status=1; fi
done
on_values=$(mktemp --suffix=.yaml); on_dist=$(mktemp -d)
trap 'rm -rf "$out" "$on_values" "$on_dist"' EXIT
sed -e 's/^  gitea: false/  gitea: true/' -e 's/^  review_agent: false/  review_agent: true/' "$root/local.example.yaml" > "$on_values"
if YUMI_LOCAL="$on_values" YUMI_DIST="$on_dist" "$root/scripts/build.sh" 2>/dev/null; then
  for f in "${review_files[@]}"; do
    grep -q 'openclaw agent --agent main --message-file' "$on_dist/$f" || { printf 'FAIL: %s lacks the reviewer workflow when enabled\n' "$f"; status=1; }
    grep -q '{{' "$on_dist/$f" && { printf 'FAIL: %s has unrendered template syntax when enabled\n' "$f"; status=1; }
    # The controls reviewers asked for must survive edits: which review counts, and no expanded authority.
    for phrase in 'commit_id' 'pinned SHA' 'not stale or dismissed' 'PR head still equals' 'Authority does not expand' 'merge only if the user asked or explicitly pre-authorized that merge'; do
      grep -qF -- "$phrase" "$on_dist/$f" || { printf 'FAIL: %s lost the reviewer workflow control "%s"\n' "$f" "$phrase"; status=1; }
    done
  done
else
  printf 'FAIL: build with features.review_agent=true failed (size cap?)\n'; status=1
fi
# With the workflow on, an empty reviewer field must fail the build instead of printing a broken command.
for field in name gitea_user openclaw_agent; do
  empty_values=$(mktemp --suffix=.yaml); empty_dist=$(mktemp -d)
  sed -e 's/^  gitea: false/  gitea: true/' -e 's/^  review_agent: false/  review_agent: true/' -e "s/^  $field: .*/  $field: \"\"/" "$root/local.example.yaml" > "$empty_values"
  if YUMI_LOCAL="$empty_values" YUMI_DIST="$empty_dist" "$root/scripts/build.sh" >/dev/null 2>&1; then
    printf 'FAIL: review_agent.%s is empty but the build succeeded\n' "$field"; status=1
  fi
  rm -rf "$empty_values" "$empty_dist"
done
# A values file written before the flag existed (gitea on, no review_agent keys) must still build, without the section.
legacy_values=$(mktemp --suffix=.yaml); legacy_dist=$(mktemp -d)
trap 'rm -rf "$out" "$on_values" "$on_dist" "$legacy_values" "$legacy_dist"' EXIT
sed -e 's/^  gitea: false/  gitea: true/' -e '/^  global_persona:/d' -e '/^  orca_yumi_bot:/d' -e '/review_agent/d' -e '/gitea_user: reviewer-user/d' -e '/openclaw_agent: main/d' -e '/^  name: Reviewer/d' "$root/local.example.yaml" > "$legacy_values"
if YUMI_LOCAL="$legacy_values" YUMI_DIST="$legacy_dist" "$root/scripts/build.sh" 2>/dev/null; then
  for f in "${review_files[@]}"; do
    if grep -q 'openclaw agent' "$legacy_dist/$f"; then printf 'FAIL: %s has the reviewer workflow without the flag in the values\n' "$f"; status=1; fi
  done
else
  printf 'FAIL: a gitea-on values file without the review_agent keys no longer builds\n'; status=1
fi

# Codex execution is opt-in and only appears on the platforms that dispatch it.
codex_worker_files=(claude/CLAUDE.md codex/AGENTS.md antigravity/GEMINI.md antigravity/rules/yumi-delegation.md)
for f in "${codex_worker_files[@]}"; do
  if grep -q '### Execution by Codex' "$out/$f"; then printf 'FAIL: %s has the Codex workflow with features.codex_worker=false\n' "$f"; status=1; fi
  if grep -q 'Codex is the default worker' "$out/$f"; then printf 'FAIL: %s prefers Codex with features.codex_worker=false\n' "$f"; status=1; fi
  if grep -q 'send that work through Execution by Codex first' "$out/$f"; then printf 'FAIL: %s sends a missing agent type to Codex with features.codex_worker=false\n' "$f"; status=1; fi
  if grep -q 'before any native subagent' "$out/$f"; then printf 'FAIL: %s orders Codex ahead of native subagents with features.codex_worker=false\n' "$f"; status=1; fi
done
grep -qF 'fall back to `general-purpose` and say so' "$out/claude/CLAUDE.md" || { printf 'FAIL: claude/CLAUDE.md lost the direct missing-type fallback\n'; status=1; }
grep -qF 'fall back to `self` and say so' "$out/antigravity/rules/yumi-delegation.md" || { printf 'FAIL: antigravity delegation lost the direct missing-type fallback\n'; status=1; }
worker_values=$(mktemp --suffix=.yaml); worker_dist=$(mktemp -d)
trap 'rm -rf "$out" "$on_values" "$on_dist" "$legacy_values" "$legacy_dist" "$worker_values" "$worker_dist"' EXIT
sed -e 's/^  codex_worker: false/  codex_worker: true/' -e 's/^  global_persona: true/  global_persona: false/' \
    -e 's/^  orca_yumi_bot: false/  orca_yumi_bot: true/' -e 's/^  gitea: false/  gitea: true/' \
    -e 's/^  bifrost: false/  bifrost: true/' -e 's/^  review_agent: false/  review_agent: true/' \
    -e 's/^  bank: yumi/  bank: team/' "$root/local.example.yaml" > "$worker_values"
if YUMI_LOCAL="$worker_values" YUMI_DIST="$worker_dist" "$root/scripts/build.sh" 2>/dev/null; then
  for f in "${codex_worker_files[@]}"; do
    case "$f" in
      claude/CLAUDE.md|antigravity/rules/yumi-delegation.md)
        grep -q '### Execution by Codex' "$worker_dist/$f" || { printf 'FAIL: %s lacks the Codex workflow when enabled\n' "$f"; status=1; }
        for phrase in 'Codex is the default worker' 'quota is exhausted' 'A missing Orca workspace is not a Codex failure' 'Do not retry a quota result' 'send that work through Execution by Codex first' 'before any native subagent' 'target project worktree' '--agent codex' 'codex exec -C <repo> -s workspace-write -o <result-file> - < <package-file>'; do
          grep -qF -- "$phrase" "$worker_dist/$f" || { printf 'FAIL: %s lost the Codex preference control "%s"\n' "$f" "$phrase"; status=1; }
        done
        if grep -q 'do the step locally' "$worker_dist/$f"; then printf 'FAIL: %s still falls back to local execution\n' "$f"; status=1; fi
        if grep -qF 'fall back to `general-purpose` and say so' "$worker_dist/$f" || grep -qF 'fall back to `self` and say so' "$worker_dist/$f"; then printf 'FAIL: %s still sends a missing agent type straight to the native worker\n' "$f"; status=1; fi
        case "$f" in
          claude/CLAUDE.md)
            grep -qF '`general-purpose` via the `Agent` tool' "$worker_dist/$f" || { printf 'FAIL: %s lacks the Claude Codex fallback\n' "$f"; status=1; } ;;
          antigravity/rules/yumi-delegation.md)
            grep -qF '`self` via `invoke_subagent`' "$worker_dist/$f" || { printf 'FAIL: %s lacks the Antigravity Codex fallback\n' "$f"; status=1; } ;;
        esac
        ;;
      *)
        if grep -q '### Execution by Codex' "$worker_dist/$f"; then printf 'FAIL: %s has the Codex workflow on an excluded platform file\n' "$f"; status=1; fi ;;
    esac
    if grep -q '{{' "$worker_dist/$f"; then printf 'FAIL: %s has unrendered template syntax with features.codex_worker=true\n' "$f"; status=1; fi
  done
else
  printf 'FAIL: build with features.codex_worker=true failed (size cap?)\n'; status=1
fi

# The independent bot switch never changes the content of the standalone block.
for d in "$out" "$legacy_dist" "$worker_dist"; do
  cmp -s "$out/orca/yumi-persona.md" "$d/orca/yumi-persona.md" || fail "Orca persona varies with values"
  for f in "${review_files[@]}"; do
    for phrase in 'A dispatched worker' 'recursive sub-dispatch' 'SOUL.md' 'MEMORY.md'; do
      grep -qF "$phrase" "$d/$f" || fail "$f lacks the worker/bot rule: $phrase"
    done
  done
  for f in "$d/antigravity/GEMINI.md" "$d"/antigravity/rules/*.md; do
    [ "$(wc -c < "$f")" -le 24000 ] || fail "$f is over the Antigravity byte cap"
  done
done
for f in claude/CLAUDE.md codex/AGENTS.md antigravity/GEMINI.md; do
  for d in "$out" "$legacy_dist"; do
    grep -qx '# Yumi' "$d/$f" || fail "$f lost its default persona header"
    python3 -I -c 'import pathlib, sys; assert pathlib.Path(sys.argv[1]).read_bytes() in pathlib.Path(sys.argv[2]).read_bytes()' \
      "$out/orca/yumi-persona.md" "$d/$f" || fail "$f lacks the shared persona block"
  done
  for phrase in '# Engineering Guidelines' "Safety > Truth > User's goal > Clarity" 'If ambiguity would materially change' '繁體中文（台灣）' 'bank `team`'; do
    grep -qF "$phrase" "$worker_dist/$f" || fail "$f lacks neutral core rule: $phrase"
  done
done
if grep -Ei 'Princess Syndrome|公主病|網美|北鼻|Baby|yumi-persona|Safe private direct chat|Optional Deep Persona|^# Yumi$' \
    "$worker_dist/claude/CLAUDE.md" "$worker_dist/codex/AGENTS.md" "$worker_dist/antigravity/GEMINI.md" "$worker_dist"/antigravity/rules/*.md; then
  fail "neutral prompts contain persona content"
fi
pass "persona, legacy defaults, neutral prompts, worker guard and Antigravity caps match across platforms"

# Ensure the size limit still fails the build itself if a shared section grows.
fixture=$out/oversize
mkdir -p "$fixture"
cp -R "$root/scripts" "$root/platforms" "$root/src" "$fixture/"
head -c 24001 /dev/zero | tr '\0' x >> "$fixture/src/prompt/partials/persona.md"
if YUMI_LOCAL="$root/local.example.yaml" YUMI_DIST="$fixture/dist" "$fixture/scripts/build.sh" >"$fixture/log" 2>&1; then
  fail "build accepted an oversized Antigravity rule"
fi
grep -q 'note: .*AGENTS.md is .*project_doc_max_bytes' "$fixture/log" || fail "Codex size advisory missing"
grep -q 'GEMINI.md is .*Antigravity truncates rule files at 24000' "$fixture/log" || fail "Antigravity size error missing"
pass "oversized shared content emits a Codex advisory and fails the Antigravity build"

[ "$status" -eq 0 ] && pass "example build is generic, fully rendered, and structurally valid"
exit "$status"
