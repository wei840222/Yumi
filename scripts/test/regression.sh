#!/usr/bin/env bash
# Byte-for-byte agent regression: with the maintainer's local.yaml, role files
# must equal the pre-migration baseline. Skips (exit 0) when either input is
# absent, which is the normal state for anyone but the maintainer.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
# shellcheck source=scripts/test/lib.sh
. "$here/lib.sh"

# Rebuild into an existing dist to exercise migration and feature toggling.
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
dist=$fixture/dist
mkdir -p "$dist/antigravity/rules"
for name in yumi-delegation yumi-documentation; do echo old > "$dist/antigravity/rules/$name.md"; done
YUMI_LOCAL="$root/local.example.yaml" YUMI_DIST=$dist "$root/scripts/build.sh" >/dev/null
[[ ! -e $dist/antigravity/rules ]] || fail "stale rules survived rebuild"
sed -e 's/^  global_persona: true/  global_persona: false/' -e 's/^  review_agent: false/  review_agent: true/' "$root/local.example.yaml" > "$fixture/neutral.yaml"
YUMI_LOCAL="$fixture/neutral.yaml" YUMI_DIST=$dist "$root/scripts/build.sh" >/dev/null
YUMI_LOCAL="$fixture/neutral.yaml" YUMI_DIST=$fixture/fresh "$root/scripts/build.sh" >/dev/null
diff -rq "$dist" "$fixture/fresh" || fail "toggled dist differs from clean render"
for platform in claude codex antigravity; do
  [[ ! -e $dist/$platform/docs/yumi/persona.md ]] || fail "disabled persona still present"
  if grep -q 'openclaw agent' "$dist/$platform/docs/yumi/review.md"; then fail "review workflow requires Gitea"; fi
done
pass "reusing dist retires legacy rules and disabled guides exactly as a clean render"
[ -f "$root/local.yaml" ] || skip "no local.yaml (maintainer-only regression)"
base=$(baseline_dir)
[ -n "$base" ] && [ -d "$base" ] || skip "no baseline snapshot under ~/.yumi-backup"

out=$(mktemp -d)
trap 'rm -rf "$fixture" "$out"' EXIT
YUMI_LOCAL="$root/local.yaml" YUMI_DIST="$out" "$root/scripts/build.sh" 2>/dev/null

status=0
check() { # check <rendered> <baseline-name>
  if cmp -s "$out/$1" "$base/$2"; then pass "$1 == baseline/$2"
  else printf 'FAIL: %s differs from baseline/%s\n' "$1" "$2"; { diff -u "$base/$2" "$out/$1" || true; } | head -40; status=1; fi
}
# Root and guide contracts intentionally supersede the monolithic prompt snapshots.
# structure.sh checks those across public, legacy and feature-on values.
for a in gate librarian; do
  check "claude/agents/$a.md" "$a.md"
  check "codex/agents/$a.toml" "$a.toml"
done
exit "$status"
