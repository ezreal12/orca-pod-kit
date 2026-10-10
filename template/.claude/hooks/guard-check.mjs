// Self-check for lead-edit-guard.mjs. Run from the project folder: node .claude/hooks/guard-check.mjs
// Named so that `node --test` does not pick it up as a project test.
import { spawnSync } from 'node:child_process'
import { existsSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const guard = join(here, 'lead-edit-guard.mjs')
const project = resolve(here, '..', '..')

const ALLOW = 0
const BLOCK = 2

// The guard lets temp-folder writes through (session scratch files), so a project that itself
// lives under the temp folder cannot be checked meaningfully.
if (resolve(project).toLowerCase().startsWith(resolve(tmpdir()).toLowerCase())) {
  console.log(`not checked: this project is under the temp folder (${tmpdir()}), where the guard allows writes by design`)
  process.exit(0)
}

// Claude Code sets CLAUDE_PROJECT_DIR for hooks; the check does the same unless a case overrides it.
function run(input, extraEnv = {}) {
  const env = { ...process.env, CLAUDE_PROJECT_DIR: project, ...extraEnv }
  for (const key of ['OPENCODE', 'ORCA_OPENCODE_AGENT', 'ORCA_LEAD_GUARD']) {
    if (!(key in extraEnv)) delete env[key]
  }
  for (const [key, value] of Object.entries(extraEnv)) {
    if (value === null) delete env[key]
  }
  const stdin = typeof input === 'string' ? input : JSON.stringify({ cwd: project, ...input })
  return spawnSync(process.execPath, [guard], { input: stdin, env }).status
}

const edit = (file_path, tool_name = 'Edit') => ({ tool_name, tool_input: { file_path } })
const shell = (command, tool_name = 'Bash') => ({ tool_name, tool_input: { command } })

const cases = [
  ['lead edits docs/lead file', edit(join(project, 'docs', 'lead', 'ledger.md'), 'Write'), ALLOW],
  ['lead edits docs/lead by relative path', edit('docs/lead/specs/T-9.md', 'Write'), ALLOW],
  ['lead edits product file', edit(join(project, 'src', 'app.js')), BLOCK],
  ['lead edits role document', edit(join(project, 'CLAUDE.md')), BLOCK],
  ['lead edits the guard itself', edit(join(project, '.claude', 'settings.json')), BLOCK],
  ['lead escapes docs/lead with ..', edit('docs/lead/../../AGENTS.md', 'Write'), BLOCK],
  ['lead writes scratch file in temp dir', edit(join(tmpdir(), 'claude', 'note.txt'), 'Write'), ALLOW],
  ['lead writes elsewhere outside the project', edit(join(project, '..', 'other.txt'), 'Write'), BLOCK],
  ['git status', shell('git status --short'), ALLOW],
  ['git diff with -C', shell('git -C ../wt diff main...feat --stat'), ALLOW],
  ['git commit', shell('git commit -m x'), BLOCK],
  ['git push after cd', shell('cd x && git -C y push origin main'), BLOCK],
  ['git checkout in PowerShell', shell('git checkout main', 'PowerShell'), BLOCK],
  ['git reset on second line', shell('echo a\ngit reset --hard'), BLOCK],
  ['orca worker-start', shell('orca orchestration worker-start --agent opencode --json'), ALLOW],
  [
    'spec text that mentions git commands',
    shell('orca orchestration worker-start --spec "제약: git commit 과 git push 를 하지 않는다" --json'),
    ALLOW
  ],
  [
    'PowerShell here-string spec that mentions git commands',
    shell("$spec = @'\n제약: 커밋 금지\ngit commit 금지, git merge 금지\n'@\norca orchestration worker-start --spec $spec --json", 'PowerShell'),
    ALLOW
  ],
  ['node --test', shell('node --test'), ALLOW],
  ['unreadable hook input', 'not json', BLOCK],
  ['OpenCode edit via hook_source', { hook_source: 'opencode-plugin', ...edit(join(project, 'src', 'app.js')) }, ALLOW],
  ['OpenCode git commit via hook_source', { hook_source: 'opencode-plugin', ...shell('git commit -m x') }, ALLOW],
  ['OpenCode edit via OPENCODE env', edit(join(project, 'src', 'app.js')), ALLOW, { OPENCODE: '1' }],
  // Orca sets ORCA_OPENCODE_AGENT in every terminal, so it must not switch the guard off.
  ['lead inside an Orca terminal edits product file', edit(join(project, 'src', 'app.js')), BLOCK, { ORCA_OPENCODE_AGENT: 'opencode' }],
  ['lead inside an Orca terminal runs git commit', shell('git commit -m x'), BLOCK, { ORCA_OPENCODE_AGENT: 'opencode' }],
  [
    'inbox check read whole',
    shell('orca orchestration check --wait --types "worker_done,escalation,question" --timeout-ms 120000 --json 2>/dev/null'),
    ALLOW
  ],
  ['inbox check piped into grep', shell('orca orchestration check --ack delivery_1 --json 2>&1 | grep -E acknowledged'), BLOCK],
  ['inbox check piped into head', shell('orca orchestration check --wait --json | head -c 8000'), BLOCK],
  ['inbox check piped into Select-String', shell('orca orchestration check --json | Select-String acknowledged', 'PowerShell'), BLOCK],
  ['inbox check with a fallback command', shell('orca orchestration check --json || echo failed'), ALLOW],
  ['other orca output piped', shell('orca orchestration worker-list --json | head -c 4000'), ALLOW],
  [
    'spec text that mentions a piped check',
    shell('orca orchestration worker-start --spec "orca orchestration check | grep 은 쓰지 않는다" --json'),
    ALLOW
  ],
  ['guard switched off by the user', edit(join(project, 'src', 'app.js')), ALLOW, { ORCA_LEAD_GUARD: 'off' }],
  // Without CLAUDE_PROJECT_DIR the guard falls back to the git checkout or the working directory.
  ['no project dir: docs/lead by relative path', edit('docs/lead/ledger.md', 'Write'), ALLOW, { CLAUDE_PROJECT_DIR: null, ORCA_GUARD_CHECK_NOTE: 'cwd' }],
  ['no project dir: product file by relative path', edit('src/app.js'), BLOCK, { CLAUDE_PROJECT_DIR: null, ORCA_GUARD_CHECK_NOTE: 'cwd' }]
]

// The two fallback cases are only meaningful when this folder is its own project root:
// it holds .git, or no parent folder does. Inside a larger checkout they are skipped.
function enclosingCheckout(dir) {
  for (let cur = dir; ; cur = dirname(cur)) {
    if (existsSync(join(cur, '.git'))) return cur
    if (dirname(cur) === cur) return null
  }
}
const checkout = enclosingCheckout(project)
const ownRoot = checkout === null || checkout === project

let failed = 0
let skipped = 0
for (const [name, input, expected, env] of cases) {
  if (env && env.ORCA_GUARD_CHECK_NOTE === 'cwd' && !ownRoot) {
    skipped++
    console.log(`skip ${name} (this folder sits inside another git checkout)`)
    continue
  }
  const actual = run(input, env)
  const ok = actual === expected
  if (!ok) failed++
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name} (exit ${actual}, expected ${expected})`)
}
console.log(`${cases.length - failed - skipped}/${cases.length - skipped} passed${skipped ? `, ${skipped} skipped` : ''}`)
process.exit(failed ? 1 : 0)
