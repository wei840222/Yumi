#!/usr/bin/env bash
# Exercise the Make/CLI boundary offline; real frozen restore is a separate
# integration check, never a network dependency of the normal test suite.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
python3 -I - "$root" <<'PY'
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

root = Path(sys.argv[1])
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    calls = tmp / 'calls.jsonl'
    stub = tmp / 'cli.py'
    stub.write_text('import json, os, sys\nwith open(os.environ["SKILLS_CALLS"], "a") as f: f.write(json.dumps(sys.argv[1:])+"\\n")\n')
    env = dict(os.environ, SKILLS_CALLS=str(calls), HOME=str(tmp/'home'),
               CLAUDE_HOME=str(tmp/'home/.claude'), CLAUDE_CONFIG_DIR=str(tmp/'home/.claude'),
               CODEX_HOME=str(tmp/'home/.codex'), XDG_STATE_HOME=str(tmp/'state'))
    args = ['make', '--no-print-directory', 'skills-install', f'SKILLS=python3 {stub}']
    result = subprocess.run(args, cwd=root, env=env, capture_output=True, text=True)
    assert result.returncode == 0, result.stdout + result.stderr
    rows = [json.loads(line) for line in calls.read_text().splitlines()]
    assert rows[0] == ['experimental_install', '--frozen-lockfile', '--force']
    assert len(rows) == 4
    print('PASS: restore uses frozen lock and force before any global CLI calls')
    entries = json.loads((root/'skills-lock.json').read_text())['skills']
    locked = set(entries)
    # nopua also has a same-named Chinese root skill. Keep the original English
    # nested skill rather than allowing name-only discovery to replace it.
    assert entries['nopua']['skillPath'] == 'skills/nopua/SKILL.md'
    local = {p.parent.name for p in (root/'skills').glob('*/SKILL.md')} - locked
    codex_exceptions = {'handoff', 'qmd'}
    expected = [('./.agents/skills', locked-codex_exceptions, ['-g', '-a', 'codex', 'claude-code', '-y']),
                ('./.agents/skills', locked & codex_exceptions, ['-g', '-a', 'claude-code', '--copy', '-y']),
                ('./skills', local-codex_exceptions, ['-g', '-a', 'codex', 'claude-code', '-y'])]
    for row, (source, names, options) in zip(rows[1:], expected):
        assert row[:3] == ['add', source, '--skill']
        assert set(row[3:row.index('-g')]) == names
        assert row[row.index('-g'):] == options
    print('PASS: global CLI shares canonical skills and copies only Claude-specific exceptions')
    assert not locked & local
    tracked_paths = subprocess.check_output(['git', 'ls-files', 'skills/'], cwd=root, text=True).splitlines()
    tracked_local = {Path(p).parts[1] for p in tracked_paths if len(Path(p).parts) == 3 and Path(p).name == 'SKILL.md'}
    assert not locked & tracked_local
    assert tracked_local == local
    documented = set(re.findall(r'^\| \*\*([^*]+)\*\*', (root/'README.md').read_text(), re.MULTILINE))
    assert locked | local | {'hindsight-coding-agent'} == documented
    print('PASS: lock and local skills have disjoint owners and match the documented inventory')
    mock = tmp/'repo'
    (mock/'scripts').mkdir(parents=True)
    shutil.copy(root/'Makefile', mock/'Makefile')
    shutil.copy(root/'scripts/skills-state.mjs', mock/'scripts/skills-state.mjs')
    (mock/'skills-lock.json').write_text('{broken')
    calls.unlink()
    result = subprocess.run(args, cwd=mock, env=env, capture_output=True, text=True)
    assert result.returncode != 0 and not calls.exists()
    print('PASS: invalid lock stops before the native CLI can write anything')
    tracked = subprocess.check_output(['git', 'ls-files', '-s'], cwd=root, text=True)
    assert not any(line.startswith('160000 ') for line in tracked.splitlines())
    assert not subprocess.check_output(['git', 'ls-files', '.agents/', '.claude/'], cwd=root, text=True)
    print('PASS: Git tracks neither submodules nor downloaded skill directories')
PY
