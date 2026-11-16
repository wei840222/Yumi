#!/usr/bin/env node
// Read-only validation of pinned sources, shared content and agent links.
import { createHash } from 'node:crypto';
import { lstat, readFile, readdir, realpath } from 'node:fs/promises';
import { homedir } from 'node:os';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(process.env.YUMI_SKILLS_ROOT || join(dirname(fileURLToPath(import.meta.url)), '..'));
const safeName = /^[A-Za-z0-9][A-Za-z0-9._-]*$/;
const clawhubPage = /^https:\/\/clawhub\.ai\/([A-Za-z0-9][A-Za-z0-9._-]*)\/skills\/([A-Za-z0-9][A-Za-z0-9._-]*)$/;

function validGithub(entry) {
  return entry.sourceType === 'github'
      && /^[\w.-]+\/[\w.-]+$/.test(entry.source)
      && /^[a-f0-9]{40}$/.test(entry.ref)
      && /^[a-f0-9]{64}$/.test(entry.computedHash)
      && entry.installMode === 'copy'
      && typeof entry.skillPath === 'string'
      && /^(?:[\w.-]+\/)*SKILL\.md$/.test(entry.skillPath)
      && !entry.skillPath.split('/').some(part => part === '..' || part === '.');
}

// ClawHub pages publish an Agent Skills discovery index. The lock pins that
// page and the archive digest; the slug must be the installed skill name.
function validWellKnown(name, entry) {
  const page = typeof entry.sourceUrl === 'string' ? clawhubPage.exec(entry.sourceUrl) : null;
  return entry.sourceType === 'well-known'
      && entry.source === 'clawhub.ai'
      && page
      && page[2] === name
      && /^[a-f0-9]{64}$/.test(entry.computedHash)
      && /^sha256:[a-f0-9]{64}$/.test(entry.wellKnownDigest);
}

let lock;
try {
  lock = JSON.parse(await readFile(join(root, 'skills-lock.json'), 'utf8'));
  if (lock.version !== 1 || !lock.skills || Array.isArray(lock.skills) || typeof lock.skills !== 'object') {
    throw new Error('expected version 1 and a skills object');
  }
  for (const [name, entry] of Object.entries(lock.skills)) {
    if (!safeName.test(name) || !entry || !(validGithub(entry) || validWellKnown(name, entry))) {
      throw new Error(`invalid or unpinned entry: ${name}`);
    }
  }
} catch (error) {
  console.error(`FAIL  skills-lock.json: ${error.message}`);
  process.exit(1);
}

const names = Object.keys(lock.skills).sort();
if (process.argv[2] === '--names') {
  console.log(names.join(' '));
  process.exit(0);
}
if (process.argv.length > 2) {
  console.error('usage: skills-state.mjs [--names]');
  process.exit(1);
}

// Matches src/local-lock.ts computeSkillFolderHash at skills CLI revision
// 7a5e920bead4b1039a6d6df5d7e1163b7b09423a: localeCompare path ordering,
// then UTF-8 relative path + raw contents; skip .git and node_modules folders.
async function folderHash(base) {
  if (!(await lstat(base)).isDirectory()) throw new Error(`expected a real skill directory: ${base}`);
  const files = [];
  async function collect(dir) {
    for (const entry of await readdir(dir, { withFileTypes: true })) {
      const path = join(dir, entry.name);
      if (entry.isSymbolicLink()) throw new Error(`unexpected symlink: ${path}`);
      if (entry.isDirectory()) {
        if (entry.name !== '.git' && entry.name !== 'node_modules') await collect(path);
      } else if (entry.isFile()) files.push([relative(base, path).replaceAll('\\', '/'), path]);
    }
  }
  await collect(base);
  files.sort((a, b) => a[0].localeCompare(b[0]));
  const hash = createHash('sha256');
  for (const [name, path] of files) hash.update(name).update(await readFile(path));
  return hash.digest('hex');
}

let failures = 0;
async function check(name, dir, expected, label) {
  try {
    const text = await readFile(join(dir, 'SKILL.md'), 'utf8');
    const frontmatter = text.match(/^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)/)?.[1];
    if (!frontmatter || !/^name:\s*\S+/m.test(frontmatter) || !/^description:\s*\S+/m.test(frontmatter)) {
      throw new Error('missing name/description frontmatter');
    }
    if (await folderHash(dir) !== expected) throw new Error('content differs from the expected skill hash');
    console.log(`ok    skill ${name} (${label})`);
  } catch (error) {
    failures++;
    console.log(`FAIL  skill ${name} (${label}): ${error.code === 'ENOENT' ? 'not installed' : error.message}`);
  }
}

const claude = join(process.env.CLAUDE_HOME || process.env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude'), 'skills');
const codex = join(homedir(), '.agents', 'skills');
const codexExceptions = new Set(['handoff', 'qmd']);

async function checkSharedLink(name, label) {
  const target = join(codex, name);
  const link = join(claude, name);
  try {
    if (!(await lstat(link)).isSymbolicLink() || await realpath(link) !== await realpath(target)) {
      throw new Error('wrong link type or target');
    }
    console.log(`ok    skill ${name} (${label}): links to the shared skill`);
  } catch (error) {
    failures++;
    console.log(`FAIL  skill ${name} (${label}): expected a symlink to the shared skill: ${target} (${error.code || error.message})`);
  }
}

for (const name of names) {
  const entry = lock.skills[name];
  await check(name, join(root, '.agents', 'skills', name), entry.computedHash, 'project lock');
  if (codexExceptions.has(name)) await check(name, join(claude, name), entry.computedHash, 'claude');
  else {
    await check(name, join(codex, name), entry.computedHash, 'codex');
    await checkSharedLink(name, 'claude');
  }
}
for (const dir of await readdir(join(root, 'skills'), { withFileTypes: true })) {
  if (!dir.isDirectory()) continue;
  const name = dir.name;
  try {
    if (!(await lstat(join(root, 'skills', name, 'SKILL.md'))).isFile()) continue;
  } catch (error) {
    if (error.code === 'ENOENT') continue;
    throw error;
  }
  // Ignored historical local copies only keep old home symlinks working.
  if (Object.hasOwn(lock.skills, name)) continue;
  if (!safeName.test(name)) {
    console.log(`FAIL  local skill name is unsafe: ${name}`);
    failures++;
    continue;
  }
  try {
    const expected = await folderHash(join(root, 'skills', name));
    if (codexExceptions.has(name)) await check(name, join(claude, name), expected, 'claude local');
    else {
      await check(name, join(codex, name), expected, 'codex local');
      await checkSharedLink(name, 'claude local');
    }
  } catch (error) {
    failures++;
    console.log(`FAIL  local skill ${name}: ${error.message}`);
  }
}
process.exitCode = failures ? 1 : 0;
