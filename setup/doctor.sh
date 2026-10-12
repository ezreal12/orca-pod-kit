#!/usr/bin/env bash
# 이 PC와(선택) 프로젝트 하나가 Orca Pod Kit 환경으로 갖춰졌는지 점검한다. 아무것도 바꾸지 않는다.
#
# 정책: Orca 스킬, 훅, 플러그인은 사용자 전역에 두지 않는다. 전역에 남아 있으면 [실패]다.
#
# 옵션: -p|--project <폴더>  함께 점검할 프로젝트 폴더. 생략하면 PC만 점검한다.
#
# 예: setup/doctor.sh -p ~/work/my-app
# 메시지 속 ~는 사용자가 보는 글자 그대로 쓴다.
# shellcheck source-path=SCRIPTDIR disable=SC2088
set -u
. "$(dirname "$0")/common.sh"

PROJECT=""
while [ $# -gt 0 ]; do
  case "$1" in
    -p|--project)
      shift
      if [ -z "${1:-}" ]; then echo '중단: -p 뒤에 프로젝트 폴더가 필요하다.' >&2; exit 2; fi
      PROJECT="$1" ;;
    -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 2 ;;
  esac
  shift
done

# ---------------------------------------------------------------- PC
step 'PC 점검'

for t in git claude opencode; do
  if v="$(tool_version "$t")"; then result ok "$t" "$v"; else result fail "$t" '없음'; fi
done

NODE_MAJOR="$(node_major)"
if [ "$NODE_MAJOR" -ge 18 ]; then result ok Node.js "$(tool_version node)"
elif [ "$NODE_MAJOR" -gt 0 ]; then result fail Node.js "$(tool_version node). 18 이상이 필요하다."
else result fail Node.js '없음. 편집 가드가 동작하지 않는다.'
fi

if command -v npx >/dev/null 2>&1; then result ok npx '있음'; else result fail npx '없음'; fi
if command -v jq >/dev/null 2>&1; then result ok jq "$(jq --version)"; else result fail jq '없음. sudo apt install jq'; fi

CLI="$(find_orca_cli || true)"
if [ -z "$CLI" ]; then
  result fail 'Orca CLI' '없음. setup/setup-pc.sh --install-orca'
else
  # 앱이 꺼져 있으면 CLI는 있어도 응답하지 않는다. 버전은 앱이 켜져 있을 때만 나온다.
  CLI_VERSION="$(timeout 30 "$CLI" --version 2>/dev/null | head -n 1)"
  result ok 'Orca CLI' "$CLI (${CLI_VERSION:-앱이 꺼져 있어 버전을 읽지 못했다})"
  if command -v "$ORCA_CLI_NAME" >/dev/null 2>&1; then
    result ok "$ORCA_CLI_NAME 명령" '이 셸에서 찾을 수 있다.'
  elif [ -L "$HOME/.local/bin/$ORCA_CLI_NAME" ]; then
    result warn "$ORCA_CLI_NAME 명령" '~/.local/bin에 연결돼 있지만 이 셸의 PATH에 ~/.local/bin이 없다. 새 터미널을 열거나 PATH에 넣는다.'
  else
    result warn "$ORCA_CLI_NAME 명령" '이 셸의 PATH에 없다. setup/setup-pc.sh로 ~/.local/bin에 연결한다. Orca 터미널 안에서는 상관없다.'
  fi
  if orca_runtime_ready "$CLI"; then
    result ok 'Orca 런타임' 'ready'
  else
    result warn 'Orca 런타임' 'Orca 앱이 실행 중이 아니다. 워커를 쓰려면 Orca를 연다.'
  fi
fi

# 맨 orca는 Ubuntu에서 화면낭독기다. 이 키트의 명령은 orca-ide를 쓴다.
PLAIN_ORCA="$(command -v orca 2>/dev/null || true)"
if [ "$PLAIN_ORCA" = /usr/bin/orca ]; then
  result info 'orca 명령' '/usr/bin/orca는 GNOME 화면낭독기다. Linux에서 이 키트는 orca-ide를 쓴다. 맨 orca를 치지 않는다.'
fi

# 전역 Orca 자산 검사. 남아 있으면 정책 위반이므로 [실패].
for skill in orca-cli orchestration; do
  if [ -e "$CLAUDE_HOME/skills/$skill/SKILL.md" ]; then
    result fail "Claude Code 스킬 $skill (전역)" '사용자 전역에 설치돼 있다. docs/setup-guide.md 5장.'
  else
    result ok "Claude Code 스킬 $skill (전역 미설치)" '정책에 맞는다.'
  fi
done

if [ -f "$CLAUDE_HOME/settings.json" ] && grep -q 'agent-hooks' "$CLAUDE_HOME/settings.json"; then
  result fail 'Orca 훅 (Claude Code 전역 설정)' '~/.orca/agent-hooks 를 가리키는 항목이 있다. 설정 → 에이전트 → Agent 상태 훅을 끈다.'
else
  result ok 'Orca 훅 (Claude Code 전역 설정)' '전역에 없다. 정책에 맞는다.'
fi

if [ -f "$OPENCODE_DIR/plugins/orca-opencode-status.js" ]; then
  result fail 'OpenCode Orca 상태 플러그인 (전역)' 'docs/setup-guide.md 5장.'
else
  result ok 'OpenCode Orca 상태 플러그인 (전역 미설치)' '정책에 맞는다.'
fi

if [ -e "$HOME/.orca" ]; then
  result fail '~/.orca 디렉터리 (전역)' '사용자 전역에 남아 있다. Agent 상태 훅을 끈 뒤 백업 폴더로 옮긴다.'
else
  result ok '~/.orca 디렉터리 (전역 미설치)' '정책에 맞는다.'
fi

# Orca 설정은 Orca 내부 저장소에 있어 스크립트로 읽을 수 없다.
result warn 'OpenCode --auto (Orca 설정)' '스크립트로 확인할 수 없다. 설정 → 에이전트 → OpenCode 행이 "opencode --auto"인지 직접 본다.'

# ---------------------------------------------------------------- 프로젝트
if [ -n "$PROJECT" ]; then
  step "프로젝트 점검: $PROJECT"
  if [ ! -d "$PROJECT" ]; then
    result fail '프로젝트 폴더' '없음'
  else
    ROOT="$(cd "$PROJECT" && pwd -P)"

    REQUIRED=(
      CLAUDE.md AGENTS.md opencode.json
      .claude/settings.json .claude/hooks/lead-edit-guard.mjs .claude/hooks/lead-inbox-gate.mjs .claude/hooks/guard-check.mjs
      docs/lead/playbook.md docs/lead/task-spec-template.md docs/lead/ledger.md
      docs/lead/plan.md docs/lead/decisions.md docs/lead/project-checks.md
    )
    MISSING=()
    for f in "${REQUIRED[@]}"; do [ -f "$ROOT/$f" ] || MISSING+=("$f"); done
    if [ "${#MISSING[@]}" -eq 0 ]; then result ok '템플릿 파일' "${#REQUIRED[@]}개 모두 있음"
    else result fail '템플릿 파일' "없음: ${MISSING[*]}"; fi

    SETTINGS="$ROOT/.claude/settings.json"
    if [ -f "$SETTINGS" ] && jq -e . "$SETTINGS" >/dev/null 2>&1; then
      if grep -q 'lead-edit-guard.mjs' "$SETTINGS"; then result ok '편집 가드 등록' '.claude/settings.json에 훅이 등록돼 있다.'
      else result warn '편집 가드 등록' '훅 등록이 없다. 총괄이 제품 코드를 고치는 것을 막아 주지 않는다.'; fi
      if grep -q 'lead-inbox-gate.mjs' "$SETTINGS"; then result ok '수신 확인 훅 등록' '종료 훅이 등록돼 있다.'
      else result warn '수신 확인 훅 등록' '종료 훅 등록이 없다.'; fi
      if jq -e '.permissions.allow | index("Bash(orca-ide:*)")' "$SETTINGS" >/dev/null 2>&1; then
        result ok 'orca-ide 명령 허용' '.claude/settings.json이 orca-ide 명령을 허용한다.'
      else
        result warn 'orca-ide 명령 허용' 'Bash(orca-ide:*)가 없다. Linux에서 총괄이 orca-ide 명령마다 묻는다.'
      fi
    elif [ -f "$SETTINGS" ]; then
      result fail '.claude/settings.json' 'JSON으로 읽히지 않는다.'
    fi

    if [ -f "$ROOT/.claude/hooks/guard-check.mjs" ] && [ "$NODE_MAJOR" -ge 18 ]; then
      OUT="$(cd "$ROOT" && node .claude/hooks/guard-check.mjs 2>&1)"; RC=$?
      LAST="$(printf '%s\n' "$OUT" | tail -n 1)"
      if [ "$RC" -eq 0 ]; then result ok 'guard-check' "$LAST"; else result fail 'guard-check' "$LAST"; fi
    fi

    if [ -f "$ROOT/opencode.json" ]; then
      if jq -e '.permission' "$ROOT/opencode.json" >/dev/null 2>&1; then result ok 'opencode.json' '권한 설정이 있다.'
      else result warn 'opencode.json' 'permission 항목이 없거나 JSON이 아니다.'; fi
    fi

    # 워커가 사람에게 묻는 권한 규칙이 남았는지 본다. 같은 권한과 패턴의 뒤쪽 규칙이 앞쪽을 대신한다.
    if [ -f "$ROOT/opencode.json" ] && command -v opencode >/dev/null 2>&1 && [ "$NODE_MAJOR" -ge 18 ]; then
      AGENT="$(cd "$ROOT" && timeout 60 opencode debug config 2>/dev/null | node -e '
        let s = ""; process.stdin.on("data", d => s += d).on("end", () => {
          const m = /"default_agent"\s*:\s*"([^"]+)"/.exec(s); console.log(m ? m[1] : "build") })')"
      AGENT_RESULT="$(cd "$ROOT" && timeout 60 opencode debug agent "$AGENT" 2>/dev/null | node -e '
        let s = ""; process.stdin.on("data", d => s += d).on("end", () => {
          const i = s.indexOf("{"); let o = null
          try { o = JSON.parse(s.slice(i)) } catch (e) { console.log("UNREAD"); return }
          const r = Array.isArray(o.permission) ? o.permission : []
          const asks = []
          r.forEach((rule, i) => {
            if (rule.action !== "ask") return
            let fin = rule
            for (let k = i + 1; k < r.length; k++)
              if (r[k].permission === rule.permission && r[k].pattern === rule.pattern) fin = r[k]
            const label = rule.permission + " " + rule.pattern
            if (fin.action === "ask" && !asks.includes(label)) asks.push(label)
          })
          console.log(asks.length ? "ASK " + asks.join("; ") : "NONE") })')"
      case "$AGENT_RESULT" in
        NONE) result ok '워커 권한 (묻는 규칙)' "에이전트 '$AGENT'에 묻는 규칙이 없다." ;;
        ASK*) result warn '워커 권한 (묻는 규칙)' "에이전트 '$AGENT'에 묻는 규칙이 있다: ${AGENT_RESULT#ASK }. Orca의 --auto가 승인하지만, 없애려면 opencode.json에 allow나 deny로 적는다." ;;
        *) result info '워커 권한 (묻는 규칙)' "확인하지 못했다. 에이전트 '$AGENT'의 권한 목록을 읽지 못했다." ;;
      esac
    fi

    CHECKS="$ROOT/docs/lead/project-checks.md"
    # 백틱은 글자 그대로 찾는다.
    # shellcheck disable=SC2016
    if [ -f "$CHECKS" ] && grep -qF '`npm test`, `node --test`, `pytest`' "$CHECKS"; then
      result warn 'project-checks.md' '아직 비어 있다. 이 프로젝트의 테스트·빌드 명령으로 채운다.'
    fi

    for line in '.omo/' '.orca-pod/' '.claude/settings.local.json'; do
      grep -qxF "$line" "$ROOT/.gitignore" 2>/dev/null || result warn '.gitignore' "$line 가 없다."
    done

    if command -v git >/dev/null 2>&1; then
      if ! git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        result warn 'git 저장소' '아니다. Orca는 git 저장소만 프로젝트로 등록한다.'
      else
        # 템플릿 파일만이 아니라 프로젝트 한정 스킬(.claude/skills)과 명세(docs/lead/specs)도 여기에 잡힌다.
        # 전역 gitignore 같은 규칙에 걸려 무시된 필수 파일도 커밋되지 않은 것이므로 함께 센다.
        UNTRACKED_LIST="$(
          {
            git -C "$ROOT" ls-files --others --exclude-standard -- CLAUDE.md AGENTS.md opencode.json .claude docs/lead
            for f in "${REQUIRED[@]}"; do
              [ -f "$ROOT/$f" ] && ! git -C "$ROOT" ls-files --error-unmatch -- "$f" >/dev/null 2>&1 && echo "$f"
            done
          } | sort -u
        )"
        if [ -n "$UNTRACKED_LIST" ]; then
          UNTRACKED="$(printf '%s\n' "$UNTRACKED_LIST" | wc -l)"
          SHOWN="$(printf '%s\n' "$UNTRACKED_LIST" | head -n 3 | paste -sd, | sed 's/,/, /g')"
          [ "$UNTRACKED" -gt 3 ] && SHOWN="$SHOWN 등"
          result warn 'git 추적' "역할 문서와 .claude, docs/lead 아래에 커밋되지 않은 파일 ${UNTRACKED}개($SHOWN). 새 워크트리에는 커밋된 파일만 따라간다."
        else result ok 'git 추적' '템플릿 파일이 저장소에 들어 있다.'; fi
      fi
    fi

    if [ -n "$CLI" ] && orca_runtime_ready "$CLI"; then
      if orca_repo_registered "$CLI" "$ROOT"; then result ok 'Orca 등록' '프로젝트로 등록돼 있다.'
      else result warn 'Orca 등록' "등록돼 있지 않다. $ORCA_CLI_NAME repo add --path \"$ROOT\""; fi
    fi
  fi
fi

echo
if [ "$FAILS" -gt 0 ]; then
  printf '실패 %d건, 주의 %d건\n' "$FAILS" "$WARNS"
  exit 1
fi
printf '실패 0건, 주의 %d건\n' "$WARNS"
exit 0
