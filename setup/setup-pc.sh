#!/usr/bin/env bash
# 이 PC를 Orca Pod Kit 환경으로 준비한다. PC마다 한 번 실행한다. 다시 실행해도 안전하다.
#
# 하는 일: 준비물 확인, Orca 확인(--install-orca면 공식 AppImage를 받아 해시를 맞춘 뒤 설치),
# 기존 설정 백업, Orca 실행, orca-ide 명령 연결, Orca 전역 자산 검사(설치하지 않고 보고만),
# 사람이 직접 해야 하는 설정 안내. 관리자 권한(sudo)은 쓰지 않는다.
#
# 정책: Orca 스킬, 훅, 플러그인은 사용자 전역에 두지 않는다. 이 스크립트는 검사만 한다.
#
# 옵션: --install-orca  Orca가 없으면 설치한다
#       --no-path       ~/.local/bin/orca-ide 연결을 만들지 않는다
#       --no-backup     OpenCode 설정과 Claude Code 전역 설정을 백업하지 않는다
#       --no-start      Orca를 띄우지 않는다
#
# 예: setup/setup-pc.sh --install-orca
# 메시지 속 ~는 사용자가 보는 글자 그대로 쓴다.
# shellcheck source-path=SCRIPTDIR disable=SC2088
set -u
. "$(dirname "$0")/common.sh"

INSTALL_ORCA=0; NO_PATH=0; NO_BACKUP=0; NO_START=0
while [ $# -gt 0 ]; do
  case "$1" in
    --install-orca) INSTALL_ORCA=1 ;;
    --no-path) NO_PATH=1 ;;
    --no-backup) NO_BACKUP=1 ;;
    --no-start) NO_START=1 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 2 ;;
  esac
  shift
done

stop() {
  printf '\n중단: %s\n' "$1"
  exit 1
}

# ---------------------------------------------------------------- 1. 준비물
step '1/7 준비물 확인'

if v="$(tool_version git)"; then result ok git "$v"; else result fail git '없음. sudo apt install git'; fi

NODE_MAJOR="$(node_major)"
if [ "$NODE_MAJOR" -ge 18 ]; then result ok Node.js "$(tool_version node)"
elif [ "$NODE_MAJOR" -gt 0 ]; then result fail Node.js "$(tool_version node). 18 이상이 필요하다."
else result fail Node.js '없음. 편집 가드와 점검 스크립트에 필요하다.'
fi

if command -v npx >/dev/null 2>&1; then result ok npx '있음'; else result fail npx '없음. Node.js와 함께 설치된다.'; fi

if command -v jq >/dev/null 2>&1; then result ok jq "$(jq --version)"; else result fail jq '없음. sudo apt install jq. 점검과 Orca 응답 읽기에 쓴다.'; fi

if v="$(tool_version claude)"; then result ok 'Claude Code' "$v"; else result fail 'Claude Code' '없음. 이 키트는 Claude Code가 설치돼 있다고 가정한다.'; fi
if v="$(tool_version opencode)"; then result ok OpenCode "$v"; else result fail OpenCode '없음. 이 키트는 OpenCode가 설치돼 있다고 가정한다.'; fi

[ "$FAILS" -gt 0 ] && stop '준비물이 빠져 있다. 위 [실패] 항목을 해결하고 다시 실행한다.'

# ---------------------------------------------------------------- 2. 백업
step '2/7 기존 설정 백업'
STAMP="$(date +%Y%m%d-%H%M%S)"
CLAUDE_SETTINGS="$CLAUDE_HOME/settings.json"

if [ "$NO_BACKUP" -eq 1 ]; then
  info '--no-backup: 건너뜀'
else
  if [ -d "$OPENCODE_DIR" ]; then
    if [ -f "$OPENCODE_DIR/plugins/orca-opencode-status.js" ]; then
      result info 'OpenCode 설정 백업' 'Orca 플러그인이 이미 들어 있어 건너뜀'
    elif ls -d "$(dirname "$OPENCODE_DIR")"/opencode-backup-pre-orca-* >/dev/null 2>&1; then
      result info 'OpenCode 설정 백업' '이미 있음'
    else
      DEST="$OPENCODE_DIR-backup-pre-orca-$STAMP"
      mkdir -p "$DEST"
      if (cd "$OPENCODE_DIR" && tar --exclude=./node_modules -cf - .) | (cd "$DEST" && tar -xf -); then
        result ok 'OpenCode 설정 백업' "$DEST (node_modules 제외)"
      else
        result warn 'OpenCode 설정 백업' '복사하지 못했다. 직접 복사해 둔다.'
      fi
    fi
  else
    result info 'OpenCode 설정 백업' "설정 폴더 없음: $OPENCODE_DIR"
  fi

  if [ -f "$CLAUDE_SETTINGS" ]; then
    if grep -q 'agent-hooks' "$CLAUDE_SETTINGS"; then
      result info 'Claude Code 전역 설정 백업' 'Orca 훅이 이미 들어 있어 건너뜀'
    elif [ -e "$CLAUDE_SETTINGS.pre-orca-pod-kit.bak" ]; then
      result info 'Claude Code 전역 설정 백업' "이미 있음: $CLAUDE_SETTINGS.pre-orca-pod-kit.bak"
    else
      cp -p "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.pre-orca-pod-kit.bak"
      result ok 'Claude Code 전역 설정 백업' "$CLAUDE_SETTINGS.pre-orca-pod-kit.bak"
    fi
  else
    result info 'Claude Code 전역 설정 백업' '설정 파일 없음'
  fi
fi

# ---------------------------------------------------------------- 3. Orca
step '3/7 Orca 확인'
CLI="$(find_orca_cli || true)"
if [ -n "$CLI" ]; then
  result ok 'Orca CLI' "$CLI"
elif [ -x "$ORCA_APPIMAGE" ]; then
  result info 'Orca AppImage' "$ORCA_APPIMAGE. CLI shim은 앱을 한 번 띄워야 생긴다(4단계에서 띄운다)."
elif [ "$INSTALL_ORCA" -eq 1 ]; then
  install_orca_appimage || stop 'Orca를 설치하지 못했다.'
else
  result fail Orca '설치돼 있지 않다.'
  info '  1) 이 스크립트를 --install-orca와 함께 다시 실행한다. 공식 릴리스에서 받아 해시를 맞춘 뒤 설치한다.'
  info '  2) https://onorca.dev/download 에서 AppImage를 받아 ~/Applications/Orca.AppImage 로 둔 뒤 다시 실행한다.'
  stop 'Orca가 필요하다.'
fi

# ---------------------------------------------------------------- 4. 실행
step '4/7 Orca 실행'
CLI="$(find_orca_cli || true)"
if [ -n "$CLI" ] && orca_runtime_ready "$CLI"; then
  result ok 'Orca 런타임' 'ready'
elif [ "$NO_START" -eq 1 ]; then
  result info 'Orca 런타임' '--no-start: 띄우지 않았다'
elif [ -x "$ORCA_APPIMAGE" ]; then
  info 'Orca를 여는 중'
  mkdir -p "$HOME/.cache"
  setsid nohup "$ORCA_APPIMAGE" >"$HOME/.cache/orca-app-launch.log" 2>&1 < /dev/null &
  for _ in $(seq 1 45); do
    sleep 2
    CLI="$(find_orca_cli || true)"
    if [ -n "$CLI" ] && orca_runtime_ready "$CLI"; then break; fi
  done
  if [ -n "$CLI" ] && orca_runtime_ready "$CLI"; then
    result ok 'Orca 런타임' 'ready'
  else
    result warn 'Orca 런타임' '90초 안에 응답하지 않았다. 로그: ~/.cache/orca-app-launch.log. 앱을 직접 열고 점검 스크립트로 다시 확인한다.'
  fi
else
  result warn 'Orca 런타임' 'Orca가 실행 중이 아니다.'
fi

# ---------------------------------------------------------------- 5. 명령 연결
step '5/7 orca-ide 명령 연결 (Windows의 PATH 단계)'
TARGET_LINK="$HOME/.local/bin/$ORCA_CLI_NAME"
if [ "$NO_PATH" -eq 1 ]; then
  info "--no-path: 건너뜀. Orca 터미널 밖에서는 전체 경로로 부른다: $ORCA_SHIM"
elif [ ! -x "$ORCA_SHIM" ]; then
  result warn "$ORCA_CLI_NAME 연결" "CLI shim이 아직 없다($ORCA_SHIM). Orca를 한 번 띄운 뒤 다시 실행한다."
elif [ -L "$TARGET_LINK" ] && [ "$(readlink "$TARGET_LINK")" = "$ORCA_SHIM" ]; then
  result ok "$ORCA_CLI_NAME 연결" '이미 연결돼 있다'
elif [ -e "$TARGET_LINK" ] || [ -L "$TARGET_LINK" ]; then
  result warn "$ORCA_CLI_NAME 연결" "$TARGET_LINK 이 다른 것을 가리킨다. 덮어쓰지 않았다. 직접 확인한다."
else
  mkdir -p "$HOME/.local/bin"
  ln -s "$ORCA_SHIM" "$TARGET_LINK"
  result ok "$ORCA_CLI_NAME 연결" "$TARGET_LINK -> $ORCA_SHIM"
fi
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) result warn 'PATH' '~/.local/bin이 PATH에 없다. 새 터미널에서 orca-ide가 잡히지 않을 수 있다.' ;;
esac

# ---------------------------------------------------------------- 6. Orca 전역 자산 검사 (설치하지 않는다)
step '6/7 Orca 전역 자산 검사 (설치하지 않는다)'
GLOBAL_FOUND=0
for skill in orca-cli orchestration; do
  if [ -e "$CLAUDE_HOME/skills/$skill/SKILL.md" ]; then
    result warn "Claude Code 스킬 $skill (전역)" '정책과 어긋난다. docs/setup-guide.md 5장.'; GLOBAL_FOUND=1
  fi
done
if [ -f "$CLAUDE_SETTINGS" ] && grep -q 'agent-hooks' "$CLAUDE_SETTINGS"; then
  result warn 'Orca 훅 (Claude Code 전역 설정)' 'Orca의 "Agent 상태 훅"이 넣은 항목이 있다. 설정 → 에이전트 → Agent 상태 훅을 끈다(docs/setup-guide.md 8.3).'; GLOBAL_FOUND=1
fi
if [ -f "$OPENCODE_DIR/plugins/orca-opencode-status.js" ]; then
  result warn 'OpenCode Orca 상태 플러그인 (전역)' '정책과 어긋난다. docs/setup-guide.md 5장.'; GLOBAL_FOUND=1
fi
if [ -e "$HOME/.orca" ]; then
  result warn '~/.orca 디렉터리' '정책과 어긋난다. Agent 상태 훅을 끈 뒤 백업 폴더로 옮긴다.'; GLOBAL_FOUND=1
fi
[ "$GLOBAL_FOUND" -eq 0 ] && result ok 'Orca 전역 자산' '없음. 정책에 맞는다.'

# ---------------------------------------------------------------- 7. 직접 할 일
step '7/7 사람이 직접 해야 하는 설정 (스크립트로 바꿀 수 없다)'
info '[필수] 설정 → 에이전트 → 설치됨 → OpenCode 행을 펼쳐 인수에 --auto를 넣는다.'
info '       행 아래 실행 명령이 "opencode --auto"로 바뀌어야 한다. 한글 입력기가 켜져 있으면 클립보드로 붙여 넣는다.'
info '[필수] 설정 → 에이전트 → Agent 상태 훅을 끈다. 켜 두면 Orca가 전역 훅을 다시 넣는다.'
info '[확인] 설정 → 에이전트 → Agent 권한의 Yolo 모드. 온보딩 기본값은 켜짐이다. 끌지는 사용자가 정한다.'
info '자세한 내용: docs/setup-guide.md 8장'

echo
if [ "$FAILS" -gt 0 ]; then
  printf '끝. 실패 %d건, 주의 %d건. 위 항목을 해결한 뒤 setup/doctor.sh로 확인한다.\n' "$FAILS" "$WARNS"
  exit 1
fi
printf '끝. 주의 %d건.\n' "$WARNS"
echo '다음: setup/new-project.sh -p <프로젝트 폴더> 로 템플릿을 넣는다.'
exit 0
