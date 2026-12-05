#!/usr/bin/env bash
# Read-only health check of the repo and of what is installed.
#
#   doctor.sh
#
# Prints ok / warn / FAIL lines and exits 1 if anything FAILs. Warnings never
# change the exit code. It writes nothing under the repo or the install homes
# (scratch files live in a temporary directory).
#
# Environment: CLAUDE_HOME, CODEX_HOME, ANTIGRAVITY_HOME, ORCA_HOME, CLAUDE_CONFIG_DIR, YUMI_DIST,
# YUMI_SKILLS_ROOT (skill-state fixtures only; defaults to this repository).
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

for arg in "$@"; do
  case $arg in
    -h|--help) sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

root=$(repo_root)
dist=${YUMI_DIST:-$root/dist}
chome=$(claude_home)
xhome=$(codex_home)
ahome=$(antigravity_config)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
fails=0 warns=0
ok()   { printf 'ok    %s\n' "$*"; }
warn() { printf 'warn  %s\n' "$*"; warns=$((warns + 1)); }
fail() { printf 'FAIL  %s\n' "$*"; fails=$((fails + 1)); }

# --- tools
for c in gomplate git python3 node npx; do
  if command -v "$c" >/dev/null 2>&1; then ok "tool: $c"; else fail "tool missing: $c"; fi
done
if command -v shellcheck >/dev/null 2>&1; then ok "tool: shellcheck"; else warn "tool missing: shellcheck (only needed for development)"; fi
command -v gomplate >/dev/null 2>&1 || { printf 'doctor: cannot continue without gomplate\n'; exit 1; }

# --- fresh render, compared with dist/ and with what is installed
fresh=$scratch/fresh
if YUMI_DIST="$fresh" "$root/scripts/build.sh" >/dev/null 2>"$scratch/build.err"; then
  ok "build: templates render with $(basename "$(local_values)")"
  if [ "$(basename "$(local_values)")" = local.example.yaml ]; then warn "values: using local.example.yaml (generic public defaults), not local.yaml"; fi
else
  fail "build: templates do not render ($(tail -n 1 "$scratch/build.err" | cut -c1-140))"
fi

if [ -d "$fresh" ]; then
  if [ -d "$dist" ]; then
    if diff -rq "$fresh" "$dist" >/dev/null 2>&1; then ok "dist/ is up to date"; else warn "dist/ is stale (run: make build)"; fi
  else
    warn "dist/ has not been built (run: make build)"
  fi

  check_installed() { # check_installed <rendered> <installed> <label>
    if ! managed_file_path "$2"; then fail "installed: $3 needs a regular file under real directories ($2)"
    elif [ ! -e "$2" ]; then fail "installed: $3 is missing ($2)"
    elif cmp -s "$1" "$2"; then ok "installed: $3 matches the repo"
    else fail "installed: $3 differs from the repo render (run: make install)"; fi
  }
  check_installed "$fresh/claude/CLAUDE.md" "$chome/CLAUDE.md" "CLAUDE.md"
  check_installed "$fresh/codex/AGENTS.md" "$xhome/AGENTS.md" "AGENTS.md"
  for f in "$fresh"/claude/agents/*.md; do
    [ -f "$f" ] && check_installed "$f" "$chome/agents/$(basename "$f")" "claude agent $(basename "$f")"
  done
  for f in "$fresh"/codex/agents/*.toml; do
    [ -f "$f" ] && check_installed "$f" "$xhome/agents/$(basename "$f")" "codex agent $(basename "$f")"
  done
  check_installed "$fresh/antigravity/GEMINI.md" "$ahome/GEMINI.md" "antigravity GEMINI.md"
  check_installed "$fresh/antigravity/skills.json" "$ahome/skills.json" "antigravity skills.json"
  for platform in claude codex antigravity; do
    # shellcheck disable=SC2088  # Match the literal Markdown home prefix.
    case $platform in
      claude) home=$chome; prompt=CLAUDE.md; prefix='~/.claude' ;;
      codex) home=$xhome; prompt=AGENTS.md; prefix='~/.codex' ;;
      antigravity) home=$ahome; prompt=GEMINI.md; prefix='~/.gemini/config' ;;
    esac
    expected=()
    for guide in "${prompt_guides[@]}"; do
      rel=docs/yumi/$guide.md
      if [[ $guide = persona && ! -f $fresh/$platform/$rel ]]; then
        if ! managed_file_path "$home/$rel" || [[ -e $home/$rel ]]; then fail "disabled reference still installed: $home/$rel"; fi
      else
        expected+=("$guide.md")
        check_installed "$fresh/$platform/$rel" "$home/$rel" "$platform $rel"
      fi
    done
    if managed_file_path "$home/$prompt" && [[ -f $home/$prompt ]]; then
      if python3 -I -c '
from pathlib import Path
import re, sys
root, prefix, *guides = sys.argv[1:]
parts = Path(root).read_text().split("## Reference Guides\n")
if len(parts) != 2:
    sys.exit(1)
links = re.findall(r"\[([^\]]+)\]\(([^)]+)\)", parts[1])
expected = [(g, f"{prefix}/docs/yumi/{g}") for g in guides]
sys.exit(sorted(links) != sorted(expected))
' "$home/$prompt" "$prefix" "${expected[@]}"; then ok "$platform Reference Guides links match enabled guides"
      else fail "$platform Reference Guides links differ from enabled guides"; fi
    fi
  done
  for name in "${retired_rules[@]}"; do
    old=$ahome/rules/$name
    if ! managed_file_path "$old" || [[ -e $old ]]; then fail "retired rule still installed: $old"; fi
  done
  for f in "$fresh"/antigravity/agents/*.md; do
    [ -f "$f" ] && check_installed "$f" "$ahome/agents/$(basename "$f")" "antigravity agent $(basename "$f")"
  done

  bot_enabled=$(orca_bot_enabled "$(local_values)")
  if [ "$bot_enabled" = true ]; then
    soul=$(orca_yumi_soul)
    if ! managed_file_path "$soul" || ! orca_persona_block "$soul" > "$scratch/persona"; then fail "installed: invalid or missing Orca persona block ($soul)"
    else check_installed "$fresh/orca/yumi-persona.md" "$scratch/persona" "Orca persona block"; fi
  fi

  # Codex reads the global AGENTS.md in full; project_doc_max_bytes caps only project
  # files, and Codex 0.168+ warns when global plus project instructions exceed it.
  # Parse with tomllib: TOML allows `65_536`, indentation, and same-named keys in tables.
  doc_budget=$(python3 -I - "$xhome/config.toml" <<'PY' 2>/dev/null || true
import sys, tomllib
try:
    value = tomllib.load(open(sys.argv[1], 'rb')).get('project_doc_max_bytes')
except (OSError, tomllib.TOMLDecodeError):
    value = None
print(value if isinstance(value, int) and not isinstance(value, bool) and value > 0 else 32768)
PY
)
  doc_budget=${doc_budget:-32768}
  for f in "$fresh/codex/AGENTS.md" "$xhome/AGENTS.md"; do
    managed_file_path "$f" && [ -f "$f" ] || continue
    size=$(wc -c < "$f")
    if [ "$size" -ge "$doc_budget" ]; then warn "size: $f is $size bytes, at or above project_doc_max_bytes ($doc_budget); raise it in config.toml so project AGENTS.md files still fit"
    else ok "size: $(basename "$(dirname "$f")")/AGENTS.md is $size bytes (project_doc_max_bytes $doc_budget)"; fi
  done

  # Antigravity truncates any single rule file over 24,000 bytes.
  for f in "$fresh/antigravity/GEMINI.md" "$ahome/GEMINI.md"; do
    managed_file_path "$f" && [ -f "$f" ] || continue
    size=$(wc -c < "$f")
    if [ "$size" -gt 24000 ]; then fail "size: $f is $size bytes; Antigravity truncates rule files at 24000"
    else ok "size: antigravity $(basename "$f") is $size bytes (limit 24000)"; fi
  done
  # Antigravity also loads ~/.gemini/GEMINI.md; a second copy can contradict the installed one.
  if [ -f "$(antigravity_home)/GEMINI.md" ]; then
    warn "antigravity: $(antigravity_home)/GEMINI.md also exists and loads next to $ahome/GEMINI.md"
  fi
fi

# --- skills: pinned sources, real shared content, Claude links and copy exceptions
if command -v node >/dev/null 2>&1; then
  if ! node "$root/scripts/skills-state.mjs"; then fails=$((fails + 1)); fi
fi
if [ -f "$chome/skills/hindsight-coding-agent/SKILL.md" ] || [ -f "$HOME/.agents/skills/hindsight-coding-agent/SKILL.md" ] || [ -f "$xhome/skills/hindsight-coding-agent/SKILL.md" ]; then
  ok "skill hindsight-coding-agent: present (managed externally)"
else
  warn "skill hindsight-coding-agent: managed externally and not found"
fi

# --- public-release hygiene
if "$root/scripts/hygiene.sh" >"$scratch/hygiene.out" 2>&1; then ok "hygiene: no personal values in tracked files or the example build"
else fail "hygiene: personal values found ($(grep -c '^HIT' "$scratch/hygiene.out") hit(s); run: make hygiene)"; fi

# --- README and the lock/local source inventory agree
if [ -f "$root/README.md" ]; then
  readme=$({ grep -oE '^\| \*\*[^*]+\*\*' "$root/README.md" || true; } | sed -E 's/^\| \*\*//; s/\*\*$//' | sort -u)
  manifest=$({ node "$root/scripts/skills-state.mjs" --names | tr ' ' '\n'; for f in "$root"/skills/*/SKILL.md; do basename "$(dirname "$f")"; done; echo hindsight-coding-agent; } | sort -u)
  if [ -z "$readme" ]; then warn "README.md has no skills table"
  elif [ "$readme" = "$manifest" ]; then ok "README skills table matches the lock and local sources"
  else warn "README skills table and the lock/local sources differ: $(diff <(echo "$readme") <(echo "$manifest") | grep '^[<>]' | tr '\n' ' ')"; fi
else
  warn "README.md not found"
fi

# --- everything the README links to or embeds must be tracked (the .gitignore is a
# whitelist, so a new file is silently ignored until it is added to it)
if [ -f "$root/README.md" ] && git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
  untracked=()
  while IFS= read -r target; do
    case $target in ''|http://*|https://*|mailto:*|\#*) continue ;; esac
    target=${target%%#*}
    [ -n "$target" ] || continue
    if git -C "$root" ls-files --error-unmatch -- "$target" >/dev/null 2>&1 \
       || [ -n "$(git -C "$root" ls-files -- "${target%/}/" 2>/dev/null | head -n 1)" ]; then continue; fi
    untracked+=("$target")
  done < <({ grep -oE '\]\([^)]*\)' "$root/README.md" | sed -E 's/^\]\(//; s/\)$//'; grep -oE 'src="[^"]+"' "$root/README.md" | sed -E 's/^src="//; s/"$//'; } | sort -u)
  if [ "${#untracked[@]}" -eq 0 ]; then ok "README: every relative link and image points at a tracked file"
  else fail "README points at files that are not tracked by git: ${untracked[*]} (the .gitignore whitelist may be hiding them)"; fi
fi

# --- settings drift (informational: the repo never writes these files)
for p in claude codex antigravity; do
  rep=$("$root/scripts/settings-drift.sh" "$p" 2>/dev/null || true)
  miss=$(awk '/^## In the template/{f=1;next} /^## /{f=0} f&&/^- `/{n++} END{print n+0}' <<<"$rep")
  diffc=$(awk '/^## Different values/{f=1;next} /^## /{f=0} f&&/^- `/{n++} END{print n+0}' <<<"$rep")
  if grep -q 'Nothing to compare' <<<"$rep"; then warn "settings ($p): the live file is missing or unreadable"
  elif [ "$miss" -eq 0 ] && [ "$diffc" -eq 0 ]; then ok "settings ($p): the live file covers the template"
  else warn "settings ($p): $miss template key(s) missing and $diffc value(s) differ (run: make drift P=$p)"; fi
done

printf '\ndoctor: %d failure(s), %d warning(s)\n' "$fails" "$warns"
[ "$fails" -eq 0 ]
