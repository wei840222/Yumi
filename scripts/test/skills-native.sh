#!/usr/bin/env bash
# Optional offline integration with an already cached skills@1.7.6 entry point.
# YUMI_SKILLS_CLI=/path/to/skills/bin/cli.mjs bash scripts/test/skills-native.sh
set -euo pipefail
if [ -z "${YUMI_SKILLS_CLI:-}" ]; then
  printf 'SKIP: native skills integration (set YUMI_SKILLS_CLI to cached skills@1.7.6; no download)\n'
  exit 0
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
python3 -I - "$root" "$YUMI_SKILLS_CLI" <<'PY'
import hashlib
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile

root, cli = map(Path, sys.argv[1:])
cli = cli.resolve()
assert json.loads((cli.parent.parent/'package.json').read_text())['version'] == '1.7.6'
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    repo, home, claude = tmp/'repo', tmp/'home', tmp/'claude config'
    (repo/'scripts').mkdir(parents=True)
    shutil.copy(root/'Makefile', repo/'Makefile')
    shutil.copy(root/'scripts/skills-state.mjs', repo/'scripts/skills-state.mjs')
    locked = {}
    for name in ('remote', 'qmd', 'handoff', 'local'):
        source = repo/('skills' if name == 'local' else '.agents/skills')/name
        source.mkdir(parents=True)
        (source/'SKILL.md').write_text(f'---\nname: {name}\ndescription: Offline fixture.\n---\nPinned {name}.\n')
        if name != 'local':
            digest = hashlib.sha256(b'SKILL.md' + (source/'SKILL.md').read_bytes()).hexdigest()
            locked[name] = dict(source='example/skills', sourceType='github', ref='a'*40,
                                skillPath=f'skills/{name}/SKILL.md', computedHash=digest, installMode='copy')
    (repo/'skills-lock.json').write_text(json.dumps(dict(version=1, skills=locked)))
    protected = [home/'.codex/skills/qmd', home/'.codex/skills/handoff', home/'.codex/skills/.system',
                 home/'.agents/skills/foreign', claude/'skills/synced', claude/'skills/hindsight-coding-agent']
    for path in protected:
        path.mkdir(parents=True)
        (path/'sentinel').write_text(f'Keep {path.name}.\n')
    for name in ('remote', 'local'):
        for parent in (home/'.agents/skills', claude/'skills'):
            path = parent/name
            path.mkdir(parents=True)
            (path/'SKILL.md').write_text('old copy\n')
    env = dict(os.environ, HOME=str(home), CLAUDE_CONFIG_DIR=str(claude), CLAUDE_HOME=str(claude),
               CODEX_HOME=str(home/'.codex'), XDG_STATE_HOME=str(tmp/'state'),
               DISABLE_TELEMETRY='1', DO_NOT_TRACK='1', YUMI_SKILLS_CLI=str(cli))
    global_lock = tmp/'state/skills/.skill-lock.json'
    global_lock.parent.mkdir(parents=True)
    foreign_entry = dict(source='example/foreign', sourceType='github', sourceUrl='https://example.invalid/foreign')
    global_lock.write_text(json.dumps(dict(version=3, skills={'foreign': foreign_entry})))
    # The project restore contract is tested separately. Use prepared local
    # sources here so real global installation never needs network access.
    bridge = tmp/'cli.py'
    bridge.write_text('import os, subprocess, sys\n'
                      'if sys.argv[1] == "experimental_install": sys.exit(0)\n'
                      'sys.exit(subprocess.call(["node", os.environ["YUMI_SKILLS_CLI"], *sys.argv[1:]]))\n')
    command = ['make', '--no-print-directory', 'skills-install',
               'SKILLS='+shlex.join([sys.executable, str(bridge)])]
    lock_before = (repo/'skills-lock.json').read_bytes()
    for attempt in range(2):
        result = subprocess.run(command, cwd=repo, env=env, capture_output=True, text=True)
        assert result.returncode == 0, result.stdout + result.stderr
        for name in ('remote', 'local', 'handoff'):
            shared, link = home/'.agents/skills'/name, claude/'skills'/name
            assert shared.is_dir() and not shared.is_symlink()
            assert link.is_symlink() and link.resolve() == shared.resolve()
        for name in ('qmd',):
            assert not (home/'.agents/skills'/name).exists()
            assert not (claude/'skills'/name).is_symlink()
            assert (claude/'skills'/name/'SKILL.md').read_bytes() == (repo/'.agents/skills'/name/'SKILL.md').read_bytes()
        checked = subprocess.run(['node', 'scripts/skills-state.mjs'], cwd=repo, env=env, capture_output=True, text=True)
        assert checked.returncode == 0, checked.stdout + checked.stderr
        for path in protected:
            assert (path/'sentinel').read_text() == f'Keep {path.name}.\n'
            assert sorted(p.name for p in path.iterdir()) == ['sentinel']
        assert json.loads(global_lock.read_text())['skills']['foreign'] == foreign_entry
        assert (repo/'skills-lock.json').read_bytes() == lock_before
        print('PASS: native shared install' + (' is repeatable' if attempt else ' migrates copies to links')
              + ' and preserves custom skills, foreign entries and the project lock')
    # Exceptions must stay Claude-only even if ownership moves from the lock
    # to local sources; the now-empty external shared list must be skipped.
    for name in ('remote', 'qmd'):
        shutil.move(repo/'.agents/skills'/name, repo/'skills'/name)
        del locked[name]
    (repo/'skills-lock.json').write_text(json.dumps(dict(version=1, skills=locked)))
    result = subprocess.run(command, cwd=repo, env=env, capture_output=True, text=True)
    assert result.returncode == 0, result.stdout + result.stderr
    checked = subprocess.run(['node', 'scripts/skills-state.mjs'], cwd=repo, env=env, capture_output=True, text=True)
    assert checked.returncode == 0, checked.stdout + checked.stderr
    assert not (home/'.agents/skills/qmd').exists()
    assert not (claude/'skills/qmd').is_symlink()
    print('PASS: local exceptions stay Claude-only and empty shared source groups are skipped')
PY
