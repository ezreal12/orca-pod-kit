// PreToolUse guard for Claude Code sessions in a project that uses the lead/worker split.
// The lead (and any Claude review worker) may edit files only under docs/lead/,
// and may not change git state. All product changes go to OpenCode workers via Orca.
// Exit code 2 blocks the tool call and returns stderr to the model.
// This is a guardrail against slips, not a sandbox: a shell command can still write files.
import { existsSync, readFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { dirname, isAbsolute, join, relative, resolve } from 'node:path'

const ALLOWED_PREFIX = 'docs/lead/'
const GIT_VERBS =
  'commit|push|merge|rebase|reset|checkout|switch|restore|cherry-pick|revert|stash|clean|add|rm|mv|apply|am|tag|pull'
// `git` must sit at a command position: start of line, or after ; & | ( { or a newline.
const GIT_MUTATION = new RegExp(
  `(^|[;&|({\\n])\\s*git(\\.exe)?(\\s+(-C|-c|--git-dir|--work-tree)(\\s+|=)\\S+)*\\s+(${GIT_VERBS})\\b`,
  'i'
)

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

function isInside(parent, child) {
  const rel = relative(resolve(parent), child)
  return rel !== '' && !rel.startsWith('..') && !isAbsolute(rel)
}

// Remove quoted text so that words inside arguments (a task spec that mentions
// "git commit", for example) are not mistaken for commands.
function stripQuoted(command) {
  return command
    .replace(/@'[\s\S]*?\n'@/g, ' Q ') // PowerShell literal here-string
    .replace(/@"[\s\S]*?\n"@/g, ' Q ') // PowerShell expandable here-string
    .replace(/<<-?\s*(['"]?)(\w+)\1[\s\S]*?\n\s*\2\b/g, ' Q ') // shell heredoc
    .replace(/'[^']*'/g, ' Q ')
    .replace(/"(?:\\.|[^"\\])*"/g, ' Q ')
}

let input
try {
  input = JSON.parse(readFileSync(0, 'utf8'))
} catch {
  // Unreadable input: block rather than let an unchecked edit through.
  block('편집 가드: 훅 입력을 읽지 못해 차단했습니다.')
}

if (process.env.ORCA_LEAD_GUARD === 'off') process.exit(0)

// OpenCode (oh-my-openagent) also runs Claude Code hooks from .claude/settings.json.
// The guard constrains Claude Code only; OpenCode workers are the ones that edit.
const fromOpenCode =
  input.hook_source === 'opencode-plugin' ||
  Boolean(process.env.ORCA_OPENCODE_AGENT) ||
  Boolean(process.env.OPENCODE)
if (fromOpenCode) process.exit(0)

const tool = input.tool_name || ''
const args = input.tool_input || {}
const cwd = input.cwd || process.cwd()

if (tool === 'Bash' || tool === 'PowerShell') {
  if (GIT_MUTATION.test(stripQuoted(String(args.command || '')))) {
    block(
      '편집 가드: 총괄은 git 상태를 바꾸지 않습니다. 커밋, 머지, 체크아웃 등은 Orca로 OpenCode 워커에 작업으로 지시하세요. git은 status, diff, log, show만 사용합니다.'
    )
  }
  process.exit(0)
}

const target = args.file_path || args.notebook_path
if (!target) process.exit(0)

const absolute = isAbsolute(target) ? resolve(target) : resolve(cwd, target)

// Session scratch files and Claude's own memory are not project content.
if (isInside(tmpdir(), absolute) || isInside(join(homedir(), '.claude', 'projects'), absolute)) {
  process.exit(0)
}

// The project is the directory Claude Code was started in. A project can be a subfolder of a
// git repository, so that directory wins when the target is inside it. A file elsewhere (another
// worktree, for example) is judged against its own git checkout.
const projectDir = process.env.CLAUDE_PROJECT_DIR
const root =
  (projectDir && isInside(projectDir, absolute) ? projectDir : null) ||
  findRepoRoot(dirname(absolute)) ||
  findRepoRoot(cwd) ||
  projectDir ||
  cwd
const rel = relative(resolve(root), absolute).replace(/\\/g, '/')

if (rel && !rel.startsWith('..') && !isAbsolute(rel) && rel.startsWith(ALLOWED_PREFIX)) process.exit(0)

block(
  `편집 가드: 총괄은 ${ALLOWED_PREFIX} 밖의 파일을 직접 수정하지 않습니다 (대상: ${rel || target}). 이 변경은 작업 명세로 만들어 Orca로 OpenCode 워커에 지시하세요.`
)
