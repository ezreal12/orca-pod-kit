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

// The inbox command piped into a filter. A filtered inbox read hides the messages the lead did
// not expect, so it has to be read whole. `||` is not a pipe.
const INBOX_FILTER = /\borca(\.exe)?[^|;&\n]*\borchestration\s+check\b[^|;&\n]*\|(?!\|)/i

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
// ORCA_OPENCODE_AGENT is not a usable signal: Orca sets it in every terminal it opens,
// including the one the lead's Claude Code runs in.
const fromOpenCode = input.hook_source === 'opencode-plugin' || Boolean(process.env.OPENCODE)
if (fromOpenCode) process.exit(0)

const tool = input.tool_name || ''
const args = input.tool_input || {}
const cwd = input.cwd || process.cwd()

if (tool === 'Bash' || tool === 'PowerShell') {
  const bare = stripQuoted(String(args.command || ''))
  // `2>&1` holds an `&` that is not a command separator.
  if (INBOX_FILTER.test(bare.replace(/\d*>&\d+/g, ' '))) {
    block(
      '수신 가드: orca orchestration check 의 출력은 걸러 읽지 않습니다. 파이프(| grep, | head, | Select-String 등)를 빼고 전체를 읽으세요. 걸러 낸 출력에서는 예상하지 못한 메시지가 보이지 않습니다. 대기 중 keepalive 줄은 표준 오류로 나오므로 2>/dev/null (PowerShell은 2>$null)로 버립니다.'
    )
  }
  if (GIT_MUTATION.test(bare)) {
    block(
      '편집 가드: 총괄은 git 상태를 바꾸지 않습니다. 커밋, 머지, 체크아웃 등은 Orca로 OpenCode 워커에 작업으로 지시하세요. git은 status, diff, log, show만 사용합니다.'
    )
  }
  process.exit(0)
}

const target = args.file_path || args.notebook_path
// WebSearch / WebFetch: the lead never gathers outside information directly. If a worker needs
// it, the spec should name the URL or query and let the worker fetch it. That keeps the audit
// trail inside the report file, not the lead's context.
if (tool === 'WebSearch' || tool === 'WebFetch') {
  const url = String(args.url || args.query || '').slice(0, 200)
  block(
    '정보 가드: 총괄은 WebSearch / WebFetch 를 직접 호출하지 않습니다. 필요한 외부 자료는 작업 명세에 URL 이나 검색어를 적어 OpenCode 워커가 가져오게 하세요. (대상: ' + url + ')'
  )
}

// Task: only the system subagent for the status line is allowed. Any other subagent could be
// asked to edit product code, which the lead must delegate through Orca instead.
if (tool === 'Task') {
  const subType = String(args.subagent_type || args.subagentType || '').trim()
  if (subType !== 'statusline-setup') {
    block(
      '수행 가드: 총괄은 Task 로 서브에이전트를 호출하지 않습니다. 모든 작업은 Orca orchestration 으로 OpenCode 워커에 지시하세요. (대상 subagent_type: ' + subType + ')'
    )
  }
  process.exit(0)
}

// Skill: only the bundled Orca skills are allowed (orca-cli, orchestration). Anything else,
// including experimental-* and any MCP skill, has to come from a worker.
if (tool === 'Skill') {
  const name = String(args.skill || args.name || '').trim()
  const allowed = name === 'orca-cli' || name === 'orchestration'
  if (!allowed) {
    block(
      '수행 가드: 총괄은 Skill 의 화이트리스트(orca-cli, orchestration) 외에는 호출하지 않습니다. (대상: ' + name + ')'
    )
  }
  process.exit(0)
}

// mcp__*: the lead never calls an MCP tool directly. The Cua Driver guide is for the operator
// and the worker, not for the lead. Use --json output of orca commands and read whole, or hand
// the task to a worker.
if (tool.startsWith('mcp__')) {
  block('수행 가드: 총괄은 MCP 도구(' + tool + ')를 직접 호출하지 않습니다.')
}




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
