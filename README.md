# Orca Pod Kit

Last updated: 2026-12-20

Claude Code가 총괄하고 OpenCode가 실행하는 작업 환경을, [Orca](https://github.com/stablyai/orca) 위에 그대로 올려 주는 설치 키트다.
Claude Code와 OpenCode가 이미 설치된 Windows PC에서 이 저장소를 내려받아 스크립트 두 개를 실행하면 같은 환경이 만들어진다.

- **총괄 (Claude Code):** 계획을 세우고, 작업 명세를 쓰고, 결과를 직접 검증해 판정하고, 근거를 기록한다. 제품 코드는 고치지 않는다.
- **실행 (OpenCode):** Orca가 띄운 워커로서 코드 수정, 테스트, 커밋을 전부 한다. 사용자의 OpenCode 설정과 플러그인을 그대로 쓴다.
- **Orca:** 워커를 별도 탭으로 띄우고, 작업과 완료 보고를 추적하고, 워커가 멈추면 알려 준다.

## 준비물

| 항목 | 조건 |
|---|---|
| 운영체제 | Windows 10 또는 11 |
| Claude Code | 설치돼 있고 로그인돼 있어야 한다 |
| OpenCode | 설치돼 있고 모델 설정이 끝나 있어야 한다 |
| Node.js | 18 이상. 편집 가드에 쓴다 |
| git | 설치돼 있어야 한다 |
| Orca | 없어도 된다. 설치 스크립트가 받아서 설치할 수 있다 |

관리자 권한은 필요 없다.

## 빠른 시작

PowerShell에서 실행한다.

```powershell
git clone <이 저장소 주소> orca-pod-kit
cd orca-pod-kit

# 1. PC 설정 (PC마다 한 번). Orca가 없으면 -InstallOrca 가 받아서 설치한다.
powershell -ExecutionPolicy Bypass -File setup\setup-pc.ps1 -InstallOrca

# 2. Orca 화면에서 설정 하나를 직접 바꾼다 (아래 "직접 해야 하는 설정")

# 3. 프로젝트에 템플릿을 넣는다 (프로젝트마다 한 번). 새 폴더도, 기존 프로젝트도 된다.
powershell -ExecutionPolicy Bypass -File setup\new-project.ps1 -Path C:\work\my-app

# 4. 그 프로젝트의 Orca 터미널에서 Orca 스킬을 그 프로젝트 한정으로 설치한다. --local이 없으면 전역에 설치된다.
orca skills install --skill orca-cli --skill orchestration --agent claude-code --local

# 5. 점검
powershell -ExecutionPolicy Bypass -File setup\doctor.ps1 -Project C:\work\my-app
```

그다음 Orca에서 그 프로젝트의 터미널을 열고 `claude`를 실행해 평소처럼 요청하면 된다. 총괄이 계획을 세우고 OpenCode 워커를 새 탭에 띄운다.

**Ubuntu(Linux)에서는** `setup/*.ps1` 대신 `setup/*.sh`를 쓴다. 같은 단계와 정책이다.

```bash
setup/setup-pc.sh --install-orca
setup/new-project.sh -p ~/work/my-app
cd ~/work/my-app && orca-ide skills install --skill orca-cli --skill orchestration --agent claude-code --local
setup/doctor.sh -p ~/work/my-app
```

Linux에서 Orca CLI 이름은 `orca-ide`다. 맨 `orca`는 화면낭독기다. 자세한 내용은 `docs/setup-guide.md` 8장.

### 직접 해야 하는 설정

Orca의 설정은 스크립트로 바꿀 수 없어서 화면에서 한 번 해야 한다.

1. Orca 왼쪽 아래 톱니바퀴(설정) → **에이전트**로 간다.
2. "설치됨" 목록의 **OpenCode** 행 오른쪽 화살표를 눌러 펼친다.
3. **인수** 칸에 `--auto`를 입력한다. 행의 실행 명령이 `opencode --auto`로 바뀌면 된 것이다.

이 설정이 없으면 워커가 셸 명령의 권한 질문에서 멈춘다. 워커 화면의 질문에는 총괄이 답할 수 없다.

## 저장소 구성

| 위치 | 내용 |
|---|---|
| `setup/setup-pc.ps1` | PC 설정. 준비물 확인, Orca 설치, 백업, PATH, Orca 자산 전역 설치 검사 (자동 설치 안 함) |
| `setup/new-project.ps1` | 프로젝트에 템플릿을 넣고 Orca에 등록 |
| `setup/doctor.ps1` | PC와 프로젝트 점검. 아무것도 바꾸지 않는다 |
| `setup/setup-pc.sh` | Ubuntu(Linux)용 PC 설정. `setup-pc.ps1`과 같은 단계. `--install-orca`로 AppImage를 받아 해시를 맞춘다 |
| `setup/new-project.sh` | Ubuntu(Linux)용 프로젝트 템플릿 설치와 Orca 등록 |
| `setup/doctor.sh` | Ubuntu(Linux)용 PC와 프로젝트 점검. 아무것도 바꾸지 않는다 |
| `setup/common.sh` | 셸 스크립트가 함께 쓰는 함수. 직접 실행하지 않는다 |
| `template/` | 프로젝트에 들어가는 파일. 아래 표 참고 |
| `docs/setup-guide.md` | 설치 단계별 설명, 이 PC에서 바뀌는 것, 되돌리는 방법 |
| `docs/how-it-works.md` | 역할, 작업 흐름, 검증과 판정 방식 |
| `docs/troubleshooting.md` | 겪었던 문제와 해결 방법 |
| `docs/design-decisions.md` | 이렇게 만든 이유 |
| `docs/verification-record.md` | 실제로 확인한 것과 확인하지 못한 것 |
| `docs/incident-2026-10-10-lead-worker-failure.md` | 총괄이 해결된 결과를 실패로 보고한 사고의 과정, 원인, 조치, 재시험 |
| `docs/research/` | 위 사고의 해결책을 찾으려고 한 웹 조사의 종합 보고서와 원본 노트 |
| `docs/worklog-2026-10-12-ubuntu-setup.md` | Ubuntu PC에 설치하고 Linux 스크립트를 만들어 시험한 날의 업무 기록 |
| `docs/cua-driver-guide.md` | 이 저장소 작업용 선택 도구 Cua Driver의 상세 가이드와 시험 기록. 템플릿과 무관하다 (아래 "Cua Driver" 절) |
| `examples/pilot-slugify/` | 작업 명세, 워커 결과물, 장부 기록의 실제 예시 |

### 프로젝트에 들어가는 파일 (`template/`)

| 파일 | 읽는 쪽 | 역할 |
|---|---|---|
| `CLAUDE.md` | Claude Code | 총괄의 역할, 금지 사항, 승인 지점, 보고 형식 |
| `docs/lead/playbook.md` | Claude Code | 작업 나누기, 워커 운영, 검증 단계, 수정 루프, 통과 조건 |
| `docs/lead/task-spec-template.md` | Claude Code | 워커에게 주는 작업 명세 양식 |
| `docs/lead/ledger.md`, `plan.md`, `decisions.md`, `project-checks.md` | Claude Code | 장부, 계획, 결정 기록, 검사 명령 |
| `AGENTS.md` | OpenCode | 워커의 작업 규칙, 결과 파일, 보고 방법 |
| `opencode.json` | OpenCode | 워커 권한. 묻지 않고 허용하거나 거부한다 |
| `.claude/settings.json` | Claude Code | 편집 가드와 수신 확인 훅 등록, 읽기 명령 허용 |
| `.claude/hooks/lead-edit-guard.mjs` | Claude Code | 편집 가드. 총괄이 `docs/lead/` 밖을 고치거나 git 상태를 바꾸면 막는다. 메일함 조회 출력을 걸러 읽는 명령도 막는다 |
| `.claude/hooks/lead-inbox-gate.mjs` | Claude Code | 수신 확인 훅. 총괄이 읽지 않은 워커 메시지를 두고 턴을 끝내려 하면 한 번 붙잡는다 |
| `.claude/hooks/guard-check.mjs` | 사람 | 가드 자체 점검 |

템플릿을 넣은 뒤 프로젝트마다 채울 곳은 두 군데다. `CLAUDE.md`의 "프로젝트" 절과 `docs/lead/project-checks.md`의 검사 명령이다.

## 알아 둘 점

- **이 PC의 다른 프로젝트에는 닿지 않는다.** Orca 스킬, 훅, 플러그인은 사용자 전역(`~/.claude/skills`, `~/.claude/settings.json`, `~/.config/opencode/plugins`, `~/.orca`)이 아니라 **프로젝트마다 그 프로젝트 폴더 안**에만 둔다. setup-pc.ps1은 Orca 자산을 사용자 전역에 설치하지 않는다. 필요한 프로젝트의 Orca 터미널에서 `orca skills install ... --local`을 그 프로젝트 폴더에서 실행하면 그 프로젝트의 Claude Code 세션에서만 스킬이 보인다. 끄는 방법은 `docs/setup-guide.md` 5장.
- **키트가 PC에 두는 모든 자산은 사용자 전역이 아니라 프로젝트 한정이다.** 정책: 템플릿이 제공하는 스킬, 플러그인, 훅, 디렉터리 같은 자산을 사용자 전역(`%USERPROFILE%\.claude\skills`, `%USERPROFILE%\.config\opencode\plugins`, `%USERPROFILE%\.orca` 등)에 두지 않는다. 키트는 자동으로 추가하지 않는다. 이미 생성된 프로젝트에 필요할 때마다 그 프로젝트 한정으로 설치·적용한다. 누군가가 템플릿에 새 자산을 더할 때도 같은 규칙을 따른다.
- **`--auto`는 Orca가 띄우는 모든 OpenCode에 적용된다.** 명시적으로 거부되지 않은 권한이 묻지 않고 승인된다. 템플릿의 `opencode.json`이 위험한 명령을 거부해 두지만, 템플릿을 넣지 않은 프로젝트에서 Orca로 OpenCode를 띄우면 거부 규칙 없이 실행된다.
- **편집 가드는 실수를 막는 장치이지 보안 장치가 아니다.** 편집 도구와 git 변경 명령을 막지만 셸 명령으로 파일을 쓰는 것까지 막지는 못한다.
- **워커의 결과는 파일로 온다.** 워커는 결과와 증거를 `.orca-pod/reports/` 아래 파일에 쓰고, 완료 보고에는 세 문장 요약만 넣는다. 이 폴더는 `.gitignore`에 들어간다. "결과 전문을 완료 보고 본문에 담아라"는 지시는 Orca의 규격과 충돌하므로 총괄이 지시하기 전에 되묻는다.
- **오케스트레이션 명령은 Orca 터미널 안에서만 동작한다.** 총괄 Claude Code는 Orca 앱의 터미널에서 실행해야 워커를 띄울 수 있다.
- **검증 범위.** 이 키트는 PC 한 대에서 만들고 확인했다. 확인한 버전과 확인하지 못한 항목은 `docs/verification-record.md`에 있다.

## 문제가 생기면

`setup\doctor.ps1`을 먼저 실행하고, `docs/troubleshooting.md`에서 증상을 찾는다.

## Cua Driver (이 저장소 작업용 선택 도구)

[Cua Driver](https://github.com/trycua/cua)는 Claude Code가 Windows 데스크톱 앱의 화면을 읽고 클릭하고 입력하게 해 주는 도구다. trycua/cua 저장소의 `libs/cua-driver`에 있다.

**이 절은 이 저장소에서 작업하는 사람을 위한 것이고, 키트가 제공하는 템플릿과는 무관하다.**

- Ubuntu(Linux)에서는 GNOME Wayland의 Orca 창이 보이지 않아 `--ozone-platform=x11`로 띄운다. 자세한 내용은 `docs/cua-driver-guide.md` 4.12.
- `setup/`의 스크립트는 Cua Driver를 설치하지 않는다.
- `template/`의 파일과 템플릿 설치 문서(`docs/setup-guide.md`)에는 Cua Driver에 관한 내용이 없다.
- 템플릿을 넣은 프로젝트의 총괄·워커 환경은 Cua Driver 없이 동작한다.

이 저장소에서는 Orca 화면을 직접 조작해야 할 때 썼다. 스크립트로 바꿀 수 없는 Orca 설정(OpenCode 인수 `--auto`)을 넣고 확인한 것이 그 예다. 필요할 때만 설치한다.

아래는 요약이다. 도구별 인자, 오류 문구, 시험 기록은 `docs/cua-driver-guide.md`에 있다. 확인한 버전은 Windows 11의 Cua Driver 0.34.0이다.

### 설치

PowerShell에서 실행한다. 관리자 권한은 쓰지 않는다. 설치 스크립트는 바로 실행하지 않고 내려받아 읽은 뒤 실행한다.

```powershell
# 1. 설치 스크립트 두 개를 빈 폴더에 받는다. 받은 뒤 내용을 읽는다.
$d = "<빈 작업 폴더>"
Invoke-WebRequest -UseBasicParsing "https://cua.ai/driver/install.ps1" -OutFile "$d\install.ps1"
Invoke-WebRequest -UseBasicParsing "https://cua.ai/driver/_install-common.psm1" -OutFile "$d\_install-common.psm1"

# 2. 텔레메트리를 끄고, 로그온 자동 시작과 PATH 추가 없이 설치한다.
$env:CUA_TELEMETRY_ENABLED = '0'; $env:CUA_DRIVER_RS_TELEMETRY_ENABLED = '0'
powershell -NoProfile -ExecutionPolicy Bypass -File "$d\install.ps1" -NoAutoStart -NoPathUpdate

# 3. 점검한다.
$cua = "$env:LOCALAPPDATA\Programs\Cua\cua-driver\bin\cua-driver.exe"
& $cua --version
& $cua telemetry disable
& $cua doctor

# 4. 이 저장소 폴더에서 Claude Code에 로컬 스코프로 등록한다. 등록한 폴더의 세션에만 적용된다.
claude mcp add --scope local --transport stdio cua-driver -- "$env:LOCALAPPDATA\Programs\Cua\cua-driver\bin\cua-driver.exe" mcp
claude mcp get cua-driver
```

- **두 플래그를 빼면 PC 전체가 바뀐다.** 설치 스크립트의 기본값은 로그온 자동 시작 등록(관리자 권한 예약 작업, UAC 창이 뜬다)과 사용자 PATH 추가다. `-NoAutoStart`와 `-NoPathUpdate`가 이 둘을 끈다.
- **등록 뒤 Claude Code를 다시 시작한다.** 그래야 세션에 `mcp__cua-driver__<도구>`가 로드된다.
- **`cua-driver mcp-config --client claude`가 출력하는 명령은 쓰지 않는다.** 모든 프로젝트에 적용되는 `--scope user`로 등록한다.

### 사용법

Claude Code 세션에서 `mcp__cua-driver__<도구>`로 호출한다. 기본 순서는 다음과 같다.

1. `list_windows`로 대상 창의 `pid`와 `window_id`를 찾는다.
2. `get_window_state(pid, window_id)`로 그 창의 요소 목록과 스크린샷을 받는다.
3. 요소의 `element_token`을 `click`, `set_value`, `type_text`에 넘겨 조작한다. 요소가 목록에 없을 때만 좌표(`x`, `y`)를 쓴다.
4. `get_window_state`를 다시 호출해 결과를 확인한다.

알아 둘 규칙:

- **토큰은 다음 스냅샷이 찍히면 무효다.** 조작 직전에 받은 스냅샷의 토큰을 쓴다.
- **좌표는 창 기준 스크린샷 픽셀이다.** 화면 좌표가 아니다. 좌표를 쓰기 전에 스크린샷이 포함된 `get_window_state`를 먼저 호출해야 한다.
- **값을 바꿀 때는 `set_value`, 뒤에 덧붙일 때는 `type_text`를 쓴다.**
- **`delivery_mode`는 기본값 `background`로 먼저 시도한다.** 거절 오류를 받았을 때만 `foreground`로 다시 보낸다. `foreground`는 창을 잠깐 앞으로 올리고 실제 키보드·마우스 입력을 넣는다.
- **Electron 앱(Orca에서 확인).** 좌표 클릭은 `background`로 된다. 글자 입력, 키 입력, 스크롤은 `background`가 거절되어 `foreground`로 보내야 한다. 요소 목록이 매우 커서 응답이 잘리므로 `include_accessibility_tree: false`로 스크린샷만 받거나 `query`로 좁힌다.
- **최소화된 창은 읽히지 않는다.** `bring_to_front`로 복원한 뒤 다시 읽는다.
- **도구의 성공 보고를 그대로 믿지 않는다.** 응답의 `effect`가 `unverifiable`이면 새 스냅샷으로 확인한다.

MCP 도구가 세션에 없으면 CLI로 쓴다. Git Bash에서 실행한다. Windows PowerShell 5.1은 JSON 인자의 큰따옴표를 깨뜨린다.

```bash
CUA="$LOCALAPPDATA/Programs/Cua/cua-driver/bin/cua-driver.exe"
"$CUA" serve >/dev/null 2>&1 &     # 데몬 시작. CLI 호출에는 데몬이 필요하다
"$CUA" describe <도구>             # 도구의 설명과 인자
"$CUA" call <도구> '<JSON 인자>'
"$CUA" stop                        # 데몬 종료
```

### 주의

- **기본 권한 모드는 모든 앱에 입력을 허용한다.** 브라우저, 메신저, 메일 같은 실제 앱의 조작, `kill_app`, `clipboard_write`는 필요할 때만 시킨다.
- **Orca의 워커 탭을 Cua Driver로 클릭하면 Orca가 그 터미널을 닫지 않는다.** 사용자가 넘겨받은 것으로 보기 때문이다. 그 탭은 직접 닫는다.
- **확인한 범위가 좁다.** 실제 앱은 Orca 하나에서만 써 봤다. Chrome과 UWP 앱에서의 조작은 확인하지 못했다.

### 제거

- **등록만 제거:** `claude mcp remove cua-driver -s local`
- **완전 제거:** `%LOCALAPPDATA%\Programs\Cua\cua-driver\bin`과 `%USERPROFILE%\.cua-driver`를 지운다. 공식 제거 스크립트(`https://cua.ai/driver/uninstall.ps1`)도 있지만 내용을 읽어 보지 않았다.