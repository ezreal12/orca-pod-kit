// PreToolUse guard for Claude Code sessions in this repository.
// The lead (and any Claude review worker) may edit files only under docs/lead/,
// and may not change git state. All product changes go to OpenCode workers via Orca.
// Exit code 2 blocks the tool call and returns stderr to the model.
import { existsSync, readFileSync } from 'node:fs'
import { dirname, isAbsolute, join, relative, resolve } from 'node:path'

const ALLOWED_PREFIX = 'docs/lead/'
const GIT_MUTATION =
  /(^|[\s;&|(`])git(\.exe)?(\s+(-C|-c|--git-dir|--work-tree)(\s+|=)("[^"]*"|'[^']*'|\S+))*\s+(commit|push|merge|rebase|reset|checkout|switch|restore|cherry-pick|revert|stash|clean|add|rm|mv|apply|am|tag|pull)\b/i

function block(message) {
  process.stderr.write(message + '\n')
  process.exit(2)
}

function findRepoRoot(start) {
  let dir = start
  for (;;) {
    if (existsSync(join(dir, '.git'))) return dir
    const parent = dirname(dir)
    if (parent === dir) return null
    dir = parent
  }
}

let input
try {
  input = JSON.parse(readFileSync(0, 'utf8'))
} catch {
  // Unreadable input: block rather than let an unchecked edit through.
  block('편집 가드: 훅 입력을 읽지 못해 차단했습니다.')
}

if (process.env.ORCA_LEAD_GUARD === 'off') process.exit(0)

const tool = input.tool_name || ''
const args = input.tool_input || {}
const cwd = input.cwd || process.cwd()

if (tool === 'Bash' || tool === 'PowerShell') {
  const command = String(args.command || '')
  if (GIT_MUTATION.test(command)) {
    block(
      '편집 가드: 총괄은 git 상태를 바꾸지 않습니다. 커밋, 머지, 체크아웃 등은 Orca로 OpenCode 워커에 작업으로 지시하세요. git은 status, diff, log, show만 사용합니다.'
    )
  }
  process.exit(0)
}

const target = args.file_path || args.notebook_path
if (!target) process.exit(0)

const absolute = isAbsolute(target) ? resolve(target) : resolve(cwd, target)
// Outside a git checkout, fall back to the session's project directory.
const root =
  findRepoRoot(dirname(absolute)) ||
  findRepoRoot(cwd) ||
  process.env.CLAUDE_PROJECT_DIR ||
  cwd
const rel = relative(resolve(root), absolute).replace(/\\/g, '/')

if (rel && !rel.startsWith('..') && !isAbsolute(rel) && rel.startsWith(ALLOWED_PREFIX)) process.exit(0)

block(
  `편집 가드: 총괄은 ${ALLOWED_PREFIX} 밖의 파일을 직접 수정하지 않습니다 (대상: ${rel || target}). 이 변경은 작업 명세로 만들어 Orca로 OpenCode 워커에 지시하세요.`
)
