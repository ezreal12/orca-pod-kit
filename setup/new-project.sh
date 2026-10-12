#!/usr/bin/env bash
# 프로젝트 폴더에 Orca Pod Kit 템플릿(총괄·워커 역할 문서, 편집 가드, 워커 권한, 장부 양식)을 넣는다.
# 새 폴더와 기존 프로젝트 모두에 쓸 수 있다. 이미 있는 파일은 덮어쓰지 않고 알려 준다.
#
# 옵션: -p|--path <폴더>  템플릿을 넣을 프로젝트 폴더(필수). 없으면 만든다
#       --force           이미 있는 파일을 덮어쓴다. 원본은 <파일>.bak-<시각>으로 남긴다
#       --no-guard        편집 가드를 걸지 않는다. 가드 파일은 넣되 .claude/settings.json에 훅 등록을 넣지 않는다
#       --no-git          git init과 첫 커밋을 하지 않는다
#       --no-register     Orca에 프로젝트로 등록하지 않는다
#
# 예: setup/new-project.sh -p ~/work/my-app
# 메시지 속 ~는 사용자가 보는 글자 그대로 쓴다.
# shellcheck source-path=SCRIPTDIR disable=SC2088
set -u
. "$(dirname "$0")/common.sh"

PROJECT=""; FORCE=0; NO_GUARD=0; NO_GIT=0; NO_REGISTER=0
while [ $# -gt 0 ]; do
  case "$1" in
    -p|--path) shift; PROJECT="${1:-}" ;;
    --force) FORCE=1 ;;
    --no-guard) NO_GUARD=1 ;;
    --no-git) NO_GIT=1 ;;
    --no-register) NO_REGISTER=1 ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 2 ;;
  esac
  shift
done

stop() {
  printf '\n중단: %s\n' "$1"
  exit 1
}

[ -n "$PROJECT" ] || { echo '중단: -p <프로젝트 폴더>가 필요하다.' >&2; exit 2; }
[ -d "$TEMPLATE_DIR" ] || stop "템플릿 폴더가 없다: $TEMPLATE_DIR"

# 폴더를 만들기 전에 가린다. 키트 저장소 안에는 빈 폴더도 남기지 않는다.
case "$(realpath -m -- "$PROJECT")/" in
  "$KIT_ROOT/"*) stop '키트 저장소 자신이나 그 안의 폴더에는 넣지 않는다. 다른 폴더를 지정한다.' ;;
esac
mkdir -p "$PROJECT" || stop "폴더를 만들지 못했다: $PROJECT"
TARGET="$(cd "$PROJECT" && pwd -P)"

# ---------------------------------------------------------------- 1. 복사
step "1/4 템플릿 복사 -> $TARGET"
STAMP="$(date +%Y%m%d-%H%M%S)"
COPIED=(); CONFLICTS=(); ADDED_IGNORE=()

while IFS= read -r -d '' src; do
  rel="${src#"$TEMPLATE_DIR"/}"
  dest="$TARGET/$rel"
  mkdir -p "$(dirname "$dest")"
  if [ ! -e "$dest" ]; then
    cp "$src" "$dest"; COPIED+=("$rel"); result ok "$rel" '새로 넣음'
  elif cmp -s "$src" "$dest"; then
    result info "$rel" '이미 같은 내용'
  elif [ "$FORCE" -eq 1 ]; then
    cp -p "$dest" "$dest.bak-$STAMP"; cp "$src" "$dest"; COPIED+=("$rel")
    result warn "$rel" "덮어씀. 원본: $rel.bak-$STAMP"
  else
    CONFLICTS+=("$rel"); result warn "$rel" '이미 다른 내용의 파일이 있어 건너뜀'
  fi
done < <(find "$TEMPLATE_DIR" -type f -print0 | sort -z)

if [ "$NO_GUARD" -eq 1 ]; then
  if in_list '.claude/settings.json' "${COPIED[@]}"; then
    cat > "$TARGET/.claude/settings.json" <<'JSON'
{
  "permissions": {
    "allow": [
      "Bash(orca:*)",
      "Bash(orca-ide:*)",
      "Bash(git status:*)",
      "Bash(git diff:*)",
      "Bash(git log:*)",
      "Bash(git show:*)"
    ]
  }
}
JSON
    result info '편집 가드' '--no-guard: 훅 등록 없이 넣었다. 역할 문서의 "직접 고치지 않는다" 규칙은 문서로만 남는다.'
  else
    result warn '편집 가드' '--no-guard를 줬지만 .claude/settings.json은 기존 파일이라 건드리지 않았다.'
  fi
fi

# .gitignore에 하네스가 만드는 폴더를 넣는다.
GI="$TARGET/.gitignore"
touch "$GI"
if [ -s "$GI" ] && [ -n "$(tail -c1 "$GI")" ]; then echo >> "$GI"; fi
for line in '.omo/' '.orca-pod/' '.claude/settings.local.json'; do
  if ! grep -qxF "$line" "$GI"; then echo "$line" >> "$GI"; ADDED_IGNORE+=("$line"); fi
done
[ "${#ADDED_IGNORE[@]}" -gt 0 ] && result ok '.gitignore' "추가: ${ADDED_IGNORE[*]}"

# ---------------------------------------------------------------- 2. git
step '2/4 git'
COMMITTED=0
if [ "$NO_GIT" -eq 1 ]; then
  result info 'git' '--no-git: 건너뜀'
elif ! command -v git >/dev/null 2>&1; then
  result fail 'git' '없음'
else
  cd "$TARGET" || exit 1
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    result info 'git init' '이미 git 저장소다.'
  else
    git init -q -b main >/dev/null 2>&1 || git init -q
    result ok 'git init' '새 저장소를 만들었다.'
  fi
  if git rev-parse --verify HEAD >/dev/null 2>&1; then
    result info '커밋' '기존 저장소라 커밋하지 않았다. 넣은 파일을 확인하고 직접 커밋한다.'
  else
    # 커밋이 하나도 없는 저장소: 템플릿 파일과 .gitignore만 첫 커밋으로 만든다.
    for rel in "${COPIED[@]}" .gitignore; do git add -- "$rel" 2>/dev/null; done
    if git commit -q -m 'Add Orca Pod Kit lead/worker template' 2>/dev/null; then
      COMMITTED=1; result ok '첫 커밋' '템플릿 파일을 커밋했다.'
    else
      result warn '첫 커밋' '커밋하지 못했다(git user.name과 user.email을 확인). 직접 커밋한다.'
    fi
  fi
  cd "$KIT_ROOT" || exit 1
fi

# ---------------------------------------------------------------- 3. 점검
step '3/4 편집 가드 자체 점검'
if [ "$(node_major)" -lt 18 ]; then
  result fail 'Node.js' '18 이상이 없어 가드가 동작하지 않는다.'
else
  OUT="$(cd "$TARGET" && node .claude/hooks/guard-check.mjs 2>&1)"; RC=$?
  LAST="$(printf '%s\n' "$OUT" | tail -n 1)"
  if [ "$RC" -eq 0 ]; then result ok 'guard-check' "$LAST"; else result fail 'guard-check' "$LAST"; fi
fi

# ---------------------------------------------------------------- 4. Orca 등록
step '4/4 Orca에 등록'
CLI="$(find_orca_cli || true)"
if [ "$NO_REGISTER" -eq 1 ]; then
  result info 'Orca 등록' '--no-register: 건너뜀'
elif [ -z "$CLI" ]; then
  result warn 'Orca 등록' 'Orca CLI가 없다. setup/setup-pc.sh를 먼저 실행한다.'
elif ! orca_runtime_ready "$CLI"; then
  result warn 'Orca 등록' "Orca가 실행 중이 아니다. Orca를 연 뒤: $ORCA_CLI_NAME repo add --path \"$TARGET\""
elif orca_repo_registered "$CLI" "$TARGET"; then
  result info 'Orca 등록' '이미 등록돼 있다.'
elif timeout 60 "$CLI" repo add --path "$TARGET" --json 2>/dev/null | jq -e '.ok == true' >/dev/null 2>&1; then
  result ok 'Orca 등록' "프로젝트로 등록했다: $TARGET"
else
  result warn 'Orca 등록' "등록하지 못했다. $ORCA_CLI_NAME repo add --path \"$TARGET\" 을 직접 실행한다."
fi

# ---------------------------------------------------------------- 마무리
echo
if [ "${#CONFLICTS[@]}" -gt 0 ]; then
  echo '이미 있어서 건너뛴 파일이 있다. 기존 내용과 템플릿을 직접 합친다:'
  for rel in "${CONFLICTS[@]}"; do echo "   $rel   <- 템플릿: $TEMPLATE_DIR/$rel"; done
  echo '   특히 CLAUDE.md, AGENTS.md, opencode.json, .claude/settings.json이 빠지면 환경이 온전하지 않다.'
  echo
fi
echo '다음에 할 일:'
echo '  1. CLAUDE.md의 "프로젝트" 절과 docs/lead/project-checks.md를 이 프로젝트 내용으로 채운다.'
echo '  2. 워커가 실행하면 안 되는 명령이 더 있으면 opencode.json의 deny에 추가한다.'
echo "  3. Orca에서 이 프로젝트의 터미널을 열고 claude --dangerously-skip-permissions 를 실행한다."
echo "  4. 스킬을 이 프로젝트 한정으로 설치한다(전역 아님): cd \"$TARGET\" && $ORCA_CLI_NAME skills install --skill orca-cli --skill orchestration --agent claude-code --local"
[ "$COMMITTED" -eq 0 ] && [ "$NO_GIT" -eq 0 ] && echo '  5. 넣은 파일을 확인하고 커밋한다. 새 워크트리에는 커밋된 파일만 따라간다.'
echo "  점검: setup/doctor.sh -p \"$TARGET\""

[ "$FAILS" -gt 0 ] && exit 1
exit 0
