#!/usr/bin/env bash
# Orca Pod Kit 셸 스크립트가 함께 쓰는 함수. 다른 스크립트가 `. "$(dirname "$0")/common.sh"`로 불러 쓴다. 직접 실행하지 않는다.
# Ubuntu 24.04에서 확인했다. Windows용은 setup/*.ps1이다.
# 이 파일의 변수는 불러 쓰는 스크립트가 쓴다.
# shellcheck disable=SC2034

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TEMPLATE_DIR="$KIT_ROOT/template"

OPENCODE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
CLAUDE_HOME="$HOME/.claude"
ORCA_CLI_NAME="orca-ide"
ORCA_SHIM="$HOME/.config/orca/linux-orca-cli-shim/orca"
ORCA_APPIMAGE="$HOME/Applications/Orca.AppImage"
ORCA_LATEST="https://github.com/stablyai/orca/releases/latest/download"

FAILS=0
WARNS=0

step() { printf '\n== %s\n' "$1"; }
info() { printf '   %s\n' "$1"; }

# result <ok|warn|fail|info> <이름> [설명]. 실패와 주의는 개수를 센다.
result() {
  local mark
  case "$1" in
    ok) mark='[확인]' ;;
    warn) mark='[주의]'; WARNS=$((WARNS + 1)) ;;
    fail) mark='[실패]'; FAILS=$((FAILS + 1)) ;;
    *) mark='[참고]' ;;
  esac
  if [ -n "${3:-}" ]; then printf '%s %s: %s\n' "$mark" "$2" "$3"; else printf '%s %s\n' "$mark" "$2"; fi
}

# 명령이 있으면 첫 줄 버전을 출력하고 0, 없으면 1을 돌려준다.
tool_version() {
  command -v "$1" >/dev/null 2>&1 || return 1
  "$1" --version 2>/dev/null | head -n 1 | tr -d '\r'
}

# Node.js의 주 버전. 없으면 0.
node_major() {
  command -v node >/dev/null 2>&1 || { echo 0; return; }
  node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0
}

# Orca CLI 실행 파일을 찾는다. 맨 `orca`는 Ubuntu에서 화면낭독기이므로 찾지 않는다.
find_orca_cli() {
  local p
  p="$(command -v "$ORCA_CLI_NAME" 2>/dev/null)"
  if [ -n "$p" ]; then echo "$p"; return 0; fi
  if [ -x "$ORCA_SHIM" ]; then echo "$ORCA_SHIM"; return 0; fi
  return 1
}

# 런타임이 ready인지 본다. Orca 앱이 꺼져 있으면 실패한다.
orca_runtime_ready() {
  [ -n "${1:-}" ] || return 1
  timeout 30 "$1" status --json 2>/dev/null | jq -e '.ok == true and .result.runtime.state == "ready"' >/dev/null 2>&1
}

# 등록된 프로젝트 중에 경로 $2가 있는지 본다.
orca_repo_registered() {
  timeout 30 "$1" repo list --json 2>/dev/null | jq -e --arg p "$2" '.result.repos[]? | select(.path == $p)' >/dev/null 2>&1
}

# 파일의 sha512를 base64로 출력한다. latest-linux.yml의 값과 같은 형식이다.
file_sha512_b64() {
  node -e '
    const c = require("crypto"), fs = require("fs")
    const h = c.createHash("sha512"), s = fs.createReadStream(process.argv[1])
    s.on("error", e => { console.error(e.message); process.exit(1) })
    s.on("data", d => h.update(d))
    s.on("end", () => process.stdout.write(h.digest("base64")))
  ' "$1"
}

# latest-linux.yml에서 AppImage 항목의 sha512를 읽는다. 같은 파일에 .deb, .rpm 항목도 있으므로
# 첫 sha512가 아니라 url이 orca-linux.AppImage인 항목의 것을 고른다. 없으면 아무것도 출력하지 않는다.
yml_sha512() {
  tr -d '\r' < "$1" | awk '
    /^[[:space:]]*-[[:space:]]*url:/ { hit = ($NF == "orca-linux.AppImage") }
    hit && /^[[:space:]]*sha512:/ { print $NF; exit }
  '
}

# 공식 릴리스에서 AppImage를 받아 sha512가 맞을 때만 ~/Applications에 둔다. 실패하면 1.
install_orca_appimage() {
  local base work want got
  command -v curl >/dev/null 2>&1 || { result fail curl '없음. sudo apt install curl. Orca를 내려받는 데 쓴다.'; return 1; }
  # 220MB라 /tmp(tmpfs일 수 있다) 대신 ~/.cache에 받는다. 새 계정에는 ~/.cache가 없을 수 있다.
  base="${TMPDIR:-$HOME/.cache}"
  if ! mkdir -p "$base" || ! work="$(mktemp -d "$base/orca-pod-kit.XXXXXX")"; then
    result fail 'Orca 내려받기' "임시 폴더를 만들지 못했다: $base"; return 1
  fi
  info "내려받는 중: $ORCA_LATEST/latest-linux.yml"
  if ! curl -fsSL --retry 2 -o "$work/latest-linux.yml" "$ORCA_LATEST/latest-linux.yml"; then
    rm -rf "$work"; result fail 'Orca 설치 정보' '내려받지 못했다.'; return 1
  fi
  info "내려받는 중: orca-linux.AppImage (약 220MB)"
  if ! curl -fL --retry 2 -o "$work/Orca.AppImage" "$ORCA_LATEST/orca-linux.AppImage"; then
    rm -rf "$work"; result fail 'Orca AppImage' '내려받지 못했다.'; return 1
  fi
  want="$(yml_sha512 "$work/latest-linux.yml")"
  got="$(file_sha512_b64 "$work/Orca.AppImage")"
  if [ -z "$want" ] || [ "$want" != "$got" ]; then
    rm -rf "$work"; result fail 'Orca AppImage 서명(해시)' 'sha512가 맞지 않는다. 설치하지 않았다.'; return 1
  fi
  if ! mkdir -p "$(dirname "$ORCA_APPIMAGE")" || ! mv "$work/Orca.AppImage" "$ORCA_APPIMAGE" || ! chmod +x "$ORCA_APPIMAGE"; then
    rm -rf "$work"; result fail 'Orca AppImage' "해시는 맞았지만 $ORCA_APPIMAGE 에 두지 못했다."; return 1
  fi
  rm -rf "$work"
  result ok 'Orca AppImage 해시' "sha512 일치: $ORCA_APPIMAGE"
}

# 배열 $2.. 에 값 $1이 있으면 0.
in_list() {
  local want="$1" x
  shift
  for x in "$@"; do [ "$x" = "$want" ] && return 0; done
  return 1
}
