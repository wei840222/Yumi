#!/usr/bin/env bash
# Shared helpers for the Yumi scripts. Source this file; do not execute it.

repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}

log() { printf '%s\n' "$*" >&2; }
die() { log "error: $*"; exit 1; }

# need <command>...: fail with a clear message when a tool is missing.
need() {
  local missing=0 c
  for c in "$@"; do
    command -v "$c" >/dev/null 2>&1 || { log "missing required command: $c"; missing=1; }
  done
  [ "$missing" -eq 0 ] || exit 1
}

# local_values: path of the personal-values file. YUMI_LOCAL overrides; otherwise
# local.yaml wins and the committed example is the public default, so a fresh
# clone can still build.
local_values() {
  local root; root=$(repo_root)
  if [ -n "${YUMI_LOCAL:-}" ]; then
    # file:// URLs need an absolute path; a relative one is read as a host name.
    realpath -- "$YUMI_LOCAL" 2>/dev/null || printf '%s\n' "$YUMI_LOCAL"
  elif [ -f "$root/local.yaml" ]; then
    printf '%s\n' "$root/local.yaml"
  else
    printf '%s\n' "$root/local.example.yaml"
  fi
}

# Install targets can be redirected for tests.
claude_home() { printf '%s\n' "${CLAUDE_HOME:-$HOME/.claude}"; }
codex_home()  { printf '%s\n' "${CODEX_HOME:-$HOME/.codex}"; }
# Antigravity CLI keeps its global customizations (GEMINI.md, rules/, agents/,
# mcp_config.json) under <home>/config. ANTIGRAVITY_HOME is the .gemini directory.
antigravity_home()   { printf '%s\n' "${ANTIGRAVITY_HOME:-$HOME/.gemini}"; }
antigravity_config() { printf '%s/config\n' "$(antigravity_home)"; }

orca_home()     { printf '%s\n' "${ORCA_HOME:-$HOME/.orca}"; }
orca_yumi_soul() { printf '%s/bots/yumi/SOUL.md\n' "$(orca_home)"; }

# All managed reference basenames, including the one optional guide.
# shellcheck disable=SC2034  # consumed by the scripts sourcing this library
prompt_guides=(writing research skills review memory delegation persona)
# shellcheck disable=SC2034
retired_rules=(yumi-delegation.md yumi-documentation.md)

# Accept an absent or regular target under real directories. Check ancestors
# even for absent targets: a dangling link must never redirect a later write.
managed_file_path() {
  local path=$1
  [[ $path = /* ]] || path=$PWD/$path
  [[ ! -L $path && ( ! -e $path || -f $path ) ]] || return 1
  while [[ $path != / ]]; do
    path=${path%/*}
    [[ -n $path ]] || break
    [[ ! -L $path && ( ! -e $path || -d $path ) ]] || return 1
  done
}

# Serialize install/restore transactions for this user. The shell retains the
# locked directory descriptor until exit; there is no lockfile to clean up.
lock_install_home() {
  exec 9<"$HOME"
  python3 -I -c '
import fcntl
try:
    fcntl.flock(9, fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError:
    raise SystemExit("another install or restore is running for this home")
'
}

# Legacy values files omit the opt-in Orca integration.
orca_bot_enabled() {
  gomplate -c "l=file://$1" -i '{{ if eq (index .l.features "orca_yumi_bot") true }}true{{ else }}false{{ end }}'
}

# Print the marked body, or write a merged copy with the original file mode.
# Work in bytes so even CRLF and a missing final newline outside the block survive.
orca_persona_block() {
  python3 -I - "$@" <<'PYCODE'
from pathlib import Path
import shutil
import sys

soul = Path(sys.argv[1])
if soul.is_symlink() or not soul.is_file():
    sys.exit(f"{soul}: expected an existing regular SOUL.md file")
data = soul.read_bytes()
start = b"<!-- yumi:persona:start -->"
end = b"<!-- yumi:persona:end -->"
if data.count(start) != 1 or data.count(end) != 1:
    sys.exit(f"{soul}: expected exactly one start and one end marker")
before, _, rest = data.partition(start)
body, found, after = rest.partition(end)
if not found:
    sys.exit(f"{soul}: persona markers are out of order")

# Treat the newline after the opening comment as framing, including CRLF.
newline = b"\r\n" if body.startswith(b"\r\n") else b"\n"
if len(sys.argv) == 4:
    output = Path(sys.argv[3])
    output.write_bytes(before + start + newline + Path(sys.argv[2]).read_bytes() + end + after)
    shutil.copymode(soul, output)
else:
    sys.stdout.buffer.write(body.removeprefix(newline))
PYCODE
}

# Field separator for records that carry paths: the
# ASCII unit separator, so empty fields survive `read`.
# shellcheck disable=SC2034  # used by the scripts that source this file
YUMI_FS=$'\037'

# valid_skill_name <name>: names become directory names under <home>/skills, so
# keep them to a safe character set (no slashes, no leading dot).
valid_skill_name() {
  [[ $1 =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] && [ "$1" != "." ] && [ "$1" != ".." ]
}

# personal_patterns <values-file>: one search pattern per line, derived from the
# hosts, organisations, and logins in a values file (normally the maintainer's
# local.yaml), so no personal string is ever written into a tracked file. For a
# host it also yields the registrable domain (last two labels); for "a@b" both
# sides. gitea.user is the public handle and is deliberately not a pattern. The
# reviewer agent's Gitea account (review_agent.gitea_user, optional) is one; its
# display name and OpenClaw agent id are too generic to scan for.
personal_patterns() {
  [ -f "$1" ] || return 0
  command -v gomplate >/dev/null 2>&1 || return 0
  # shellcheck disable=SC2016  # the template is a gomplate expression, not shell
  gomplate -c "l=file://$1" -i '{{ .l.gitea.user }}
{{ range $v := coll.Slice .l.gitea.host .l.gitea.org .l.gitea.login .l.gitea.default_login .l.hindsight.url .l.bifrost.url }}{{ $v }}
{{ end }}{{ with index .l "review_agent" }}{{ .gitea_user }}
{{ end }}' 2>/dev/null | python3 -I -c '
import re, sys
lines = [l.strip() for l in sys.stdin]
public = lines[0] if lines else ""
out = set()
for v in lines[1:]:
    v = re.sub(r"^[a-z]+://", "", v)
    for part in re.split(r"[@:/]", v):
        part = part.strip()
        if len(part) < 4 or part == public:
            continue
        out.add(part)
        labels = part.split(".")
        if len(labels) >= 3 and all(len(x) >= 2 for x in labels[-2:]):
            out.add(".".join(labels[-2:]))
print("\n".join(sorted(out)))
'
}
