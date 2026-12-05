#!/usr/bin/env bash
# Install the rendered prompts, rules, and agents into the Claude Code, Codex, and
# Antigravity CLI homes, and optionally the marked Orca Yumi bot persona.
# Skills are managed separately by the native skills CLI.
#
#   install.sh [--dry-run] [--allow-ephemeral] [--require-local]
#
#   --require-local   refuse to install files rendered from local.example.yaml
#                     (the generic public defaults) instead of your local.yaml
#
# Environment: CLAUDE_HOME, CODEX_HOME, ANTIGRAVITY_HOME (install targets; the
# third is the .gemini directory), ORCA_HOME (default ~/.orca), YUMI_DIST (rendered files), YUMI_BACKUP_DIR
# (default ~/.yumi-backup), YUMI_EPHEMERAL_GLOB.
#
# Only managed prompts, guides, agents and the two retired rules are touched. Before anything is
# changed, dist/ must equal a fresh render of the values file recorded when it
# was built, and every existing target is copied into the backup directory. The
# changes are then applied one item at a time: the old target is moved aside,
# the new one put in place, and if any step fails every item is put back as it
# was. Settings files, mcp_config.json, credentials, history, sessions,
# skills/synced, skills/.system, and ~/.agents are never read or written.
# Shared MCP servers are a separate step: make mcp.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dry=0 allow_eph=0 require_local=0
while [ $# -gt 0 ]; do
  case $1 in
    --dry-run) dry=1 ;;
    --allow-ephemeral) allow_eph=1 ;;
    --require-local) require_local=1 ;;
    -h|--help) sed -n '2,21p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done

root=$(repo_root)
dist=${YUMI_DIST:-$root/dist}
chome=$(claude_home)
xhome=$(codex_home)
ahome=$(antigravity_config)
ohome=$(orca_home)
ephemeral_glob=${YUMI_EPHEMERAL_GLOB:-*/orca/workspaces/*}
backup_root=${YUMI_BACKUP_DIR:-$HOME/.yumi-backup}/install-$(date +%Y%m%d-%H%M%S)-$$
need gomplate cmp sha256sum

# Prompt installation is explicit even when this checkout is temporary.
# shellcheck disable=SC2254
case $root in $ephemeral_glob)
  [ "$allow_eph" -eq 1 ] || die "checkout $root is under a temporary worktree; install from the main checkout, or pass --allow-ephemeral" ;;
esac

[ -d "$dist/claude" ] && [ -d "$dist/codex" ] && [ -d "$dist/antigravity" ] || die "$dist has no rendered files; run 'make build' first"

# --- which values produced dist/, and is dist/ still exactly that render?
scratch=$(mktemp -d)
applied=()        # one record per item touched in phase 2: "<target><FS><aside or empty>"
install_done=0
created_dirs=()
soul_stage=

rollback() {
  [ "$install_done" -eq 0 ] && [ "${#applied[@]}" -gt 0 ] || return 0
  log "install: failed; putting ${#applied[@]} item(s) back as they were"
  local i d o
  for ((i = ${#applied[@]} - 1; i >= 0; i--)); do
    IFS=$YUMI_FS read -r d o <<<"${applied[i]}"
    # Only remove what this run created: a path strictly inside one of the install homes.
    case $d in "$chome"/?*|"$xhome"/?*|"$ahome"/?*|"$ohome"/?*) ;; *) log "install: not removing unexpected path '$d' during rollback"; continue ;; esac
    case ${d##*/} in .|..) continue ;; esac
    if [ -n "$soul_stage" ] && [ "$o" = "$soul_stage/original" ]; then
      mv -f -- "$o" "$d" || log "could not restore $d; the original is in $backup_root"
      continue
    fi
    # If rename failed (or a signal arrived before it), the original is still live.
    [[ -z $o || -e $o ]] || continue
    rm -f -- "$d" "$d.yumi-new" 2>/dev/null || true
    if [ -n "$o" ] && { [ -e "$o" ] || [ -L "$o" ]; }; then mv -- "$o" "$d" 2>/dev/null || log "could not restore $d; the original is at $o and in $backup_root"; fi
  done
  log "install: rolled back; backups of the originals are in $backup_root"
}
cleanup() {
  rollback
  if [[ $install_done = 0 ]]; then
    local i
    for ((i=${#created_dirs[@]}-1; i>=0; i--)); do rmdir -- "${created_dirs[i]}" 2>/dev/null || true; done
  fi
  [ -z "$soul_stage" ] || rm -rf -- "$soul_stage"
  rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

stamp=$(cat "$dist/.values" 2>/dev/null || true)
vhash=${stamp%% *}
vpath=${stamp#* }
example_hash=$(sha256sum "$root/local.example.yaml" | cut -d' ' -f1)
if [ -z "$stamp" ] || [ "$vhash" = "$stamp" ] || [ -z "$vpath" ]; then
  die "$dist/.values is missing or malformed; run 'make build'"
fi
[ -f "$vpath" ] || die "dist/ was rendered from $vpath, which no longer exists; run 'make build'"
log "install: rendered files come from $vpath"

is_example=0
if [ "$(basename "$vpath")" = local.example.yaml ] || [ "$vhash" = "$example_hash" ]; then is_example=1; fi
if [ "$is_example" -eq 1 ]; then
  log "warning: these files use the generic public defaults, not your personal values"
  [ "$require_local" -eq 0 ] || die "--require-local was given but dist/ was rendered from the example values; create local.yaml (or set YUMI_LOCAL) and run make build"
fi

# The stamp is only a label. What matters is that dist/ equals a fresh render of
# the file it names, so an edited stamp, an edited dist/, or values that changed
# since the build are all refused.
YUMI_LOCAL=$vpath YUMI_DIST=$scratch/fresh "$root/scripts/build.sh" >/dev/null 2>&1 \
  || die "cannot re-render from $vpath to check dist/"
if ! diff -rq "$scratch/fresh" "$dist" >/dev/null 2>&1; then
  die "dist/ is not a fresh render of $vpath (it was edited, or the values changed since the build); run 'make build'"
fi

lock_install_home

# --- plan
# actions: source FS destination FS backup-label (home-relative under backup root)
actions=()
unchanged=0

plan_copy() { # plan_copy <src> <dst> <label>
  managed_file_path "$2" || die "unsafe install target: $2"
  if [ -f "$2" ] && cmp -s "$1" "$2"; then unchanged=$((unchanged + 1))
  else actions+=("$1$YUMI_FS$2$YUMI_FS$3"); fi
}
# An empty source records a retirement in the same backup/rollback journal.
plan_retire() {
  managed_file_path "$1" || die "unsafe retired path: $1"
  if [[ -f $1 ]]; then actions+=("$YUMI_FS$1$YUMI_FS$2"); fi
}

# Validate the bot's document during planning, before any backups or writes.
bot_enabled=$(orca_bot_enabled "$vpath")
if [ "$bot_enabled" = true ]; then
  soul=$(orca_yumi_soul)
  managed_file_path "$soul" && [ -f "$soul" ] || die "expected an existing regular file at $soul"
  cp -p -- "$soul" "$scratch/soul-original"
  orca_persona_block "$scratch/soul-original" "$dist/orca/yumi-persona.md" "$scratch/soul" \
    || die "invalid persona markers in $soul"
  plan_copy "$scratch/soul" "$soul" "orca/yumi/SOUL.md"
fi

# Install the reference files before the root that points to them.
for platform in claude codex antigravity; do
  case $platform in
    claude) home=$chome ;;
    codex) home=$xhome ;;
    antigravity) home=$ahome ;;
  esac
  for guide in "${prompt_guides[@]}"; do
    rel=docs/yumi/$guide.md
    if [[ $guide = persona && ! -f $dist/$platform/$rel ]]; then
      plan_retire "$home/$rel" "$platform/$rel"
    else
      plan_copy "$dist/$platform/$rel" "$home/$rel" "$platform/$rel"
    fi
  done
done
# Prompts, rules, and agents.
plan_copy "$dist/claude/CLAUDE.md" "$chome/CLAUDE.md" "claude/CLAUDE.md"
plan_copy "$dist/codex/AGENTS.md" "$xhome/AGENTS.md" "codex/AGENTS.md"
plan_copy "$dist/antigravity/GEMINI.md" "$ahome/GEMINI.md" "antigravity/GEMINI.md"
plan_copy "$dist/antigravity/skills.json" "$ahome/skills.json" "antigravity/skills.json"
for f in "$dist"/claude/agents/*.md; do
  [ -f "$f" ] && plan_copy "$f" "$chome/agents/$(basename "$f")" "claude/agents/$(basename "$f")"
done
for f in "$dist"/codex/agents/*.toml; do
  [ -f "$f" ] && plan_copy "$f" "$xhome/agents/$(basename "$f")" "codex/agents/$(basename "$f")"
done
for name in "${retired_rules[@]}"; do
  plan_retire "$ahome/rules/$name" "antigravity/rules/$name"
done
for f in "$dist"/antigravity/agents/*.md; do
  [ -f "$f" ] && plan_copy "$f" "$ahome/agents/$(basename "$f")" "antigravity/agents/$(basename "$f")"
done

if [ "${#actions[@]}" -eq 0 ]; then
  log "install: no changes ($unchanged items already up to date)"
  exit 0
fi

for a in "${actions[@]}"; do
  IFS=$YUMI_FS read -r src dst label <<<"$a"
  managed_file_path "$dst" || die "unsafe target: $dst"
  for temp in "$dst.yumi-new" "$dst.yumi-old.$$"; do
    [[ ! -e $temp && ! -L $temp ]] || die "staging path already exists: $temp"
  done
  if [[ -n $src ]]; then action=copy; else action=retire; fi
  printf '%-6s %s\n' "$action" "$dst"
  managed_file_path "$backup_root/$label" || die "unsafe backup path: $backup_root/$label"
  if [ -e "$dst" ] || [ -L "$dst" ]; then printf '       (existing target is backed up to %s/%s)\n' "$backup_root" "$label"; fi
done

if [ "$dry" -eq 1 ]; then
  log "install: dry run, ${#actions[@]} change(s) planned, $unchanged unchanged; nothing written"
  exit 0
fi

# --- phase 1: back everything up. Any failure aborts before a target is modified.
for a in "${actions[@]}"; do
  IFS=$YUMI_FS read -r src dst label <<<"$a"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$(dirname "$backup_root/$label")" \
      || die "cannot create backup directory under $backup_root; nothing was changed"
    cp -a -- "$dst" "$backup_root/$label" \
      || die "backup of $dst failed; nothing was changed"
  fi
done

ensure_parent() {
  [[ -n $1 && ! -d $1 ]] || return 0
  ensure_parent "$(dirname -- "$1")"
  mkdir -- "$1"
  created_dirs+=("$1")
}

# --- phase 2: apply, one item at a time. The old target is moved aside first,
# so a failure at any point leaves something to put back; the asides are deleted
# only after every item has succeeded.
for a in "${actions[@]}"; do
  IFS=$YUMI_FS read -r src dst label <<<"$a"
  managed_file_path "$dst" || die "target changed during install: $dst"
  if [[ -e $dst || -e $backup_root/$label ]]; then
    cmp -s "$dst" "$backup_root/$label" || die "target changed after backup: $dst"
  fi
  ensure_parent "${dst%/*}"
  aside=""
  if [ "$label" = orca/yumi/SOUL.md ]; then
    # Keep the live file visible until rename and retain its mode on replacement.
    soul_stage=$(mktemp -d "$(dirname "$dst")/.yumi-install.XXXXXXXX")
    cp -p -- "$src" "$soul_stage/new"
    if [ ! -f "$dst" ] || [ -L "$dst" ] || ! cmp -s "$scratch/soul-original" "$dst"; then
      die "$dst changed during install"
    fi
    cp -p -- "$dst" "$soul_stage/original"
    applied+=("$dst$YUMI_FS$soul_stage/original")
    mv -f -- "$soul_stage/new" "$dst" || die "installing $dst failed"
    continue
  elif [ -e "$dst" ] || [ -L "$dst" ]; then
    aside=$dst.yumi-old.$$
  fi
  applied+=("$dst$YUMI_FS$aside")
  if [[ -n $aside ]]; then
    mv -- "$dst" "$aside" || die "cannot move $dst aside; nothing further was changed"
  fi
  [[ -n $src ]] || continue
  cp -- "$src" "$dst.yumi-new" || die "installing $dst failed"
  mv -f -- "$dst.yumi-new" "$dst" || die "installing $dst failed"
done

install_done=1
for rec in "${applied[@]}"; do
  IFS=$YUMI_FS read -r d o <<<"$rec"
  [ -z "$o" ] || rm -rf -- "$o" || log "warning: could not remove the old copy $o (the backup in $backup_root is complete)"
done

log "install: ${#actions[@]} change(s) applied, $unchanged unchanged; backups in $backup_root"
