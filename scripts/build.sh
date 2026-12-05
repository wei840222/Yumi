#!/usr/bin/env bash
# Render dist/ from src/ with gomplate.
#
#   YUMI_LOCAL  personal-values file (default: local.yaml, else local.example.yaml)
#   YUMI_DIST   output directory (default: <repo>/dist)
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

root=$(repo_root)
dist=${YUMI_DIST:-$root/dist}
local_file=$(local_values)
need gomplate sha256sum

[ -f "$root/src/prompt/main.md.tmpl" ] \
  || die "no templates found: $root/src/prompt/main.md.tmpl is missing"
[ -f "$local_file" ] || die "personal values file not found: $local_file"

# render <platform> <template> <output>
render() {
  local platform=$1 template=$2 out=$3
  mkdir -p "$(dirname "$out")"
  gomplate \
    -c "platform=file://$root/platforms/$platform.yaml" \
    -c "local=file://$local_file" \
    -t "partials=$root/src/prompt/partials/" \
    -f "$template" -o "$out"
}

# The Orca block has no platform or machine-specific values.
mkdir -p "$dist/orca"
gomplate -t "partials=$root/src/prompt/partials/" \
  -f "$root/src/orca/yumi-persona.md.tmpl" -o "$dist/orca/yumi-persona.md"

global_persona=$(gomplate -c "l=file://$local_file" -i '{{ ne (index .l.features "global_persona") false }}')
platforms=(claude codex antigravity)
for platform in "${platforms[@]}"; do
  prompt_file=$(gomplate -c "p=file://$root/platforms/$platform.yaml" -i '{{ .p.prompt_file }}')
  render "$platform" "$root/src/prompt/main.md.tmpl" "$dist/$platform/$prompt_file"
  for guide in "${prompt_guides[@]}"; do
    out=$dist/$platform/docs/yumi/$guide.md
    managed_file_path "$out" || die "unsafe reference path: $out"
    if [[ $guide = persona && $global_persona = false ]]; then
      rm -f -- "$out"
    else
      render "$platform" "$root/src/prompt/references/$guide.md.tmpl" "$out"
    fi
  done
done

for name in "${retired_rules[@]}"; do
  old=$dist/antigravity/rules/$name
  managed_file_path "$old" || die "unsafe retired rule path: $old"
  rm -f -- "$old"
done
if [[ -d $dist/antigravity/rules ]]; then
  rmdir --ignore-fail-on-non-empty -- "$dist/antigravity/rules"
fi

# Antigravity does not scan ~/.agents/skills, and the native skills CLI treats it
# as a universal agent that never links into ~/.gemini/antigravity-cli/skills.
# skills.json declares the shared directory instead. Global entries need an
# absolute path (a leading ~ is not expanded), so it is rendered with $HOME.
render antigravity "$root/src/antigravity/skills.json.tmpl" "$dist/antigravity/skills.json"

# render_agent <platform> <agent-dir> <template> <output>
render_agent() {
  local platform=$1 dir=$2 template=$3 out=$4
  mkdir -p "$(dirname "$out")"
  gomplate \
    -c "platform=file://$root/platforms/$platform.yaml" \
    -c "local=file://$local_file" \
    -c "meta=file://$dir/meta.yaml" \
    -t "partials=$dir/partials/" \
    -t "body=$dir/body.md.tmpl" \
    -f "$template" -o "$out"
}

for dir in "$root"/src/agents/*/; do
  dir=${dir%/}
  name=$(basename "$dir")
  render_agent claude "$dir" "$dir/claude.md.tmpl" "$dist/claude/agents/$name.md"
  render_agent codex "$dir" "$dir/codex.toml.tmpl" "$dist/codex/agents/$name.toml"
  render_agent antigravity "$dir" "$dir/antigravity.md.tmpl" "$dist/antigravity/agents/$name.md"
done

# Codex reads the global AGENTS.md in full; project_doc_max_bytes (32 KiB by
# default) truncates only project AGENTS.md files. Codex 0.168+ warns when global
# plus project instructions exceed that setting, so flag the size without failing.
agents_md=$dist/codex/AGENTS.md
if [ -f "$agents_md" ]; then
  size=$(wc -c < "$agents_md")
  [ "$size" -lt 32768 ] || log "note: $agents_md is $size bytes; set project_doc_max_bytes above it in ~/.codex/config.toml (see templates/codex/config.toml)"
fi

rule=$dist/antigravity/GEMINI.md
size=$(wc -c < "$rule")
[ "$size" -le 24000 ] || die "$rule is $size bytes; Antigravity truncates rule files at 24000"

# Record which values file produced dist/ ("<sha256> <path>"). install.sh re-renders
# from that file and compares, so this stamp is a pointer, not something to trust.
printf '%s %s\n' "$(sha256sum "$local_file" | cut -d' ' -f1)" "$local_file" > "$dist/.values"

log "build: rendered into $dist (values: $local_file)"
