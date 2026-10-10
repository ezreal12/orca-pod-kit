// Self-check for lead-edit-guard.mjs. Run: node .claude/hooks/guard-check.mjs
// Named so that `node --test` does not pick it up as a project test.
import { spawnSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const guard = join(here, 'lead-edit-guard.mjs')
const repo = resolve(here, '..', '..')

const ALLOW = 0
const BLOCK = 2

function run(input, extraEnv = {}) {
  const env = { ...process.env, ...extraEnv }
  for (const key of ['OPENCODE', 'ORCA_OPENCODE_AGENT', 'ORCA_LEAD_GUARD']) {
    if (!(key in extraEnv)) delete env[key]
  }
  const stdin = typeof input === 'string' ? input : JSON.stringify({ cwd: repo, ...input })
  return spawnSync(process.execPath, [guard], { input: stdin, env }).status
}

const edit = (file_path, tool_name = 'Edit') => ({ tool_name, tool_input: { file_path } })
const shell = (command, tool_name = 'Bash') => ({ tool_name, tool_input: { command } })

const cases = [
  ['lead edits docs/lead file', edit(join(repo, 'docs', 'lead', 'ledger.md'), 'Write'), ALLOW],
  ['lead edits docs/lead by relative path', edit('docs/lead/specs/T-9.md', 'Write'), ALLOW],
  ['lead edits product file', edit(join(repo, 'src', 'slugify.mjs')), BLOCK],
  ['lead edits role document', edit(join(repo, 'CLAUDE.md')), BLOCK],
  ['lead escapes docs/lead with ..', edit('docs/lead/../../AGENTS.md', 'Write'), BLOCK],
  ['lead writes scratch file in temp dir', edit(join(tmpdir(), 'claude', 'note.txt'), 'Write'), ALLOW],
  ['lead writes elsewhere outside the repo', edit(join(repo, '..', 'other.txt'), 'Write'), BLOCK],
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
  ['OpenCode edit via hook_source', { hook_source: 'opencode-plugin', ...edit(join(repo, 'src', 'slugify.mjs')) }, ALLOW],
  ['OpenCode git commit via hook_source', { hook_source: 'opencode-plugin', ...shell('git commit -m x') }, ALLOW],
  ['OpenCode edit via Orca env', edit(join(repo, 'src', 'slugify.mjs')), ALLOW, { ORCA_OPENCODE_AGENT: 'opencode' }],
  ['guard switched off by the user', edit(join(repo, 'src', 'slugify.mjs')), ALLOW, { ORCA_LEAD_GUARD: 'off' }]
]

let failed = 0
for (const [name, input, expected, env] of cases) {
  const actual = run(input, env)
  const ok = actual === expected
  if (!ok) failed++
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name} (exit ${actual}, expected ${expected})`)
}
console.log(`${cases.length - failed}/${cases.length} passed`)
process.exit(failed ? 1 : 0)
