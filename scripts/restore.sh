#!/usr/bin/env bash
# Put back what install.sh replaced, from one of its backup directories.
#
#   restore.sh <backup-dir> [--dry-run]
#
# <backup-dir> is one of ~/.yumi-backup/install-<timestamp>. Each item in it is
# copied back over the current target (a link is removed first). Items that did
# not exist before the install have no backup and are left in place; restore
# cannot remove them, because a restore is not an uninstall. Legacy skill
# backups from older installers remain supported; this does not roll back
# installations performed by the native skills CLI.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

backup=${1:-}; shift || true
dry=0
for arg in "$@"; do
  case $arg in
    --dry-run) dry=1 ;;
    *) die "unknown option: $arg" ;;
  esac
done
[ -n "$backup" ] && [ -d "$backup" ] || die "usage: restore.sh <backup-dir> [--dry-run]"
backup=$(cd "$backup" && pwd)

lock_install_home
count=0
restore_one() { # restore_one <backup-item> <target>
  count=$((count + 1))
  if [ "$dry" -eq 1 ]; then printf 'restore %s <- %s\n' "$2" "$1"; return; fi
  mkdir -p "$(dirname "$2")"
  if [ -L "$2" ] || [ -f "$2" ]; then rm -f -- "$2"; elif [ -d "$2" ]; then rm -rf -- "$2"; fi
  cp -a -- "$1" "$2"
  printf 'restored %s\n' "$2"
}

for plat in claude codex antigravity; do
  [ -d "$backup/$plat" ] || continue
  case $plat in
    claude) home=$(claude_home) ;;
    codex) home=$(codex_home) ;;
    antigravity) home=$(antigravity_config) ;;
  esac
  shopt -s nullglob dotglob
  for item in "$backup/$plat"/*; do
    case $(basename "$item") in agents|skills|docs) continue ;; esac
    # Antigravity rule files are restored one by one, like agents.
    if [ "$plat" = antigravity ] && [ "$(basename "$item")" = rules ]; then continue; fi
    restore_one "$item" "$home/$(basename "$item")"
  done
  for guide in "${prompt_guides[@]}"; do
    rel=docs/yumi/$guide.md
    managed_file_path "$backup/$plat/$rel" || die "unsafe backup: $backup/$plat/$rel"
    [[ -f $backup/$plat/$rel ]] || continue
    managed_file_path "$home/$rel" || die "unsafe restore target: $home/$rel"
    restore_one "$backup/$plat/$rel" "$home/$rel"
  done
  for item in "$backup/$plat"/agents/*; do restore_one "$item" "$home/agents/$(basename "$item")"; done
  if [ "$plat" = antigravity ]; then
    for name in "${retired_rules[@]}"; do
      item=$backup/$plat/rules/$name
      managed_file_path "$item" || die "unsafe rule backup: $item"
      [[ -f $item ]] || continue
      managed_file_path "$home/rules/$name" || die "unsafe restore target: $home/rules/$name"
      restore_one "$item" "$home/rules/$name"
    done
  fi
  for item in "$backup/$plat"/skills/*; do
    valid_skill_name "$(basename "$item")" || { log "skip $item: unsafe name"; continue; }
    restore_one "$item" "$home/skills/$(basename "$item")"
  done
  shopt -u nullglob dotglob
done

if [ -f "$backup/orca/yumi/SOUL.md" ]; then
  restore_one "$backup/orca/yumi/SOUL.md" "$(orca_yumi_soul)"
fi

log "restore: restores backup entries only; paths without a backup stay in place; this is not a native skills CLI rollback"

if [ "$count" -eq 0 ]; then log "restore: nothing to restore in $backup"
elif [ "$dry" -eq 1 ]; then log "restore: dry run, $count item(s); nothing written"
else log "restore: $count item(s) restored from $backup"; fi
