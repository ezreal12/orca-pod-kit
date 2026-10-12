// Stop hook for the lead's Claude Code session in a project that uses the lead/worker split.
// Before the lead ends its turn, look at the Orca Run mailbox. If a worker message is still
// unread, hold the turn open once and name the messages, so a report that arrived late is not
// left behind a conclusion that was written without it.
//
// This is a safety net, not a guarantee. Claude Code lets the turn end when a Stop hook fails,
// times out, or has blocked eight times in a row, and no Stop hook runs for a message that
// arrives after the turn is over. Every error path here therefore exits 0 and stays quiet.
import { spawnSync } from 'node:child_process'
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const IGNORED_TYPES = new Set(['heartbeat', 'status'])
const PEEK_TIMEOUT_MS = 12000

function allow() {
  process.exit(0)
}

let input
try {
  input = JSON.parse(readFileSync(0, 'utf8'))
} catch {
  allow()
}

if (process.env.ORCA_LEAD_GUARD === 'off') allow()
// OpenCode (oh-my-openagent) can run Claude Code hooks; this gate is for Claude Code only.
if (input.hook_source === 'opencode-plugin' || process.env.OPENCODE) allow()

// Outside an Orca terminal there is no mailbox to look at.
const handle = process.env.ORCA_TERMINAL_HANDLE
if (!handle) allow()

// The same order Orca uses for its own CLI: ORCA_CLI_COMMAND first, then the platform name.
// On Linux the bare `orca` is the GNOME screen reader, so it is never a candidate there.
function orcaCandidates() {
  const list = []
  if (process.env.ORCA_CLI_COMMAND) list.push(process.env.ORCA_CLI_COMMAND)
  if (process.platform === 'win32') {
    list.push('orca.exe')
    if (process.env.LOCALAPPDATA) {
      list.push(join(process.env.LOCALAPPDATA, 'Programs', 'orca', 'resources', 'bin', 'orca.exe'))
    }
  } else if (process.platform === 'linux') {
    list.push('orca-ide')
  } else {
    list.push('orca')
  }
  return list
}

// The CLI name that actually answered, so the reason below names the same command.
let answeringCli = null

// Read-only: --peek returns unread messages without marking them read.
function peek() {
  for (const cli of orcaCandidates()) {
    const result = spawnSync(cli, ['orchestration', 'check', '--peek', '--terminal', handle, '--json'], {
      encoding: 'utf8',
      timeout: PEEK_TIMEOUT_MS,
      windowsHide: true
    })
    if (result.error || result.status !== 0 || !result.stdout) continue
    try {
      const parsed = JSON.parse(result.stdout.slice(result.stdout.indexOf('{')))
      if (parsed && parsed.ok && parsed.result) {
        answeringCli = cli
        return parsed.result
      }
    } catch {
      // try the next candidate
    }
  }
  return null
}

const result = peek()
if (!result || !Array.isArray(result.messages)) allow()

// Only mail addressed to a Run mailbox concerns a coordinator. A Claude worker in the same
// folder sees mail addressed to its own Dispatch, which this gate leaves alone.
const pending = result.messages.filter(
  (m) => m && typeof m.id === 'string' && String(m.to_handle || '').startsWith('run:') && !IGNORED_TYPES.has(m.type)
)
if (pending.length === 0) allow()

// Block once per message. If the lead has already been told about every pending message in
// this session, let the turn end rather than hold it open in a loop.
const session = String(input.session_id || 'unknown').replace(/[^\w-]/g, '_')
const memoryPath = join(tmpdir(), `orca-pod-inbox-gate-${session}.json`)
let announced = []
try {
  if (existsSync(memoryPath)) announced = JSON.parse(readFileSync(memoryPath, 'utf8'))
} catch {
  announced = []
}
if (!Array.isArray(announced)) announced = []
const fresh = pending.filter((m) => !announced.includes(m.id))
if (fresh.length === 0) allow()
try {
  writeFileSync(memoryPath, JSON.stringify([...announced, ...fresh.map((m) => m.id)]))
} catch {
  // Without the memory file the gate could repeat itself; ending the turn is the safer failure.
  allow()
}

const lines = pending.map((m) => `- ${m.id} (${m.type}) ${String(m.subject || '').slice(0, 80)}`)
const reason = [
  `수신 확인: 읽지 않은 워커 메시지가 ${pending.length}건 있습니다.`,
  ...lines,
  `지금 \`${answeringCli || orcaCandidates()[0]} orchestration check --json\`으로 전체를 읽고, 내용을 반영해 판단을 다시 한 뒤에 보고를 마치세요. 출력을 걸러 읽지 않습니다.`,
  '완료 보고에 결과 파일 경로가 있으면 그 파일을 읽습니다.'
].join('\n')

process.stdout.write(JSON.stringify({ decision: 'block', reason }))
process.exit(0)
