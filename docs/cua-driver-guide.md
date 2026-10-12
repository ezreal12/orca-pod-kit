# Cua Driver 설치 기록과 사용 가이드 (이 저장소 작업용 선택 도구)

Claude Code에 데스크톱 조작(computer use) 기능을 붙이는 Cua Driver의 설치 절차, 사용법, 시험 기록이다. **이 저장소에서 작업할 때 선택적으로 쓰는 도구**다. 키트가 다른 PC에 넣어 주는 템플릿과는 무관하다. 설치 스크립트(`setup/`)는 Cua Driver를 설치하지 않고, 템플릿 파일(`template/`)에는 Cua Driver에 관한 내용이 없다. 이 키트를 처음 만든 PC에서 Orca 화면을 조작해 설정을 넣는 데 썼다.
앞부분(1~4장)은 가이드, 뒷부분(5~8장)은 업무 일지다. 총괄이 직접 실행하고 읽어서 확인한 것만 사실로 적었고, 확인하지 못한 것은 "미확인"으로 표시했다.

- 작성: 2026-10-10, 총괄(Claude Code)
- 갱신: 2026-10-10 18:30경. 실제 앱(Orca, Electron)을 MCP 도구로 조작한 결과를 반영했다. 바뀐 곳은 1장, 2장, 4.3~4.6, 4.9, 5.12~5.14, 7장, 8장이다.
- 대상: Cua Driver 0.34.0 (trycua/cua 저장소의 `libs/cua-driver`), Windows 11 Pro 10.0.26200
- 요약한 설치법과 사용법은 `README.md`의 "Cua Driver" 절에 있다. 이 문서는 필요할 때 찾아 읽는 상세본이다.
- 기록 속 "이 프로젝트", "이 PC"는 키트를 처음 만든 PC와 그때의 작업 폴더를 가리킨다. 다른 PC에서는 3장의 절차로 직접 설치하고, 로컬 스코프 등록(3.5)은 Cua를 쓸 프로젝트 폴더에서 실행한다.

## 1. 요약

- Cua Driver는 이 프로젝트의 **로컬 스코프 MCP 서버** `cua-driver`로 등록돼 있다. Claude Code 안에서 도구 이름은 `mcp__cua-driver__<도구>`다.
- MCP를 쓰지 않고 **CLI로 직접** 호출할 수도 있다. 이때는 데몬(`cua-driver serve`)을 먼저 띄워야 한다.
- 시험 창 기준으로 화면 읽기, 클릭, 영문·한글 입력이 모두 동작했다. 조작하는 동안 실제 마우스 커서와 전경 창은 바뀌지 않았다.
- **실제 앱은 Electron 앱 하나(Orca)에서 써 봤다.** 화면 읽기와 클릭은 창을 전경으로 올리지 않고 됐다. 글자 입력, 키 입력, 스크롤은 `background`가 거절되어 `foreground`로 보내야 했다(4.6). 이 방식으로 Orca에서 Claude Code 실행, 지시문 입력, 권한 버튼 클릭, 설정값 입력까지 마쳤다(5.12~5.14).
- Chrome과 UWP 앱에서의 조작은 아직 시험하지 않았다.
- 먼저 설치했던 CursorTouch/Windows-MCP는 비교 후 사용자 지시로 MCP 목록에서 뺐다.

## 2. 현재 설치 상태

| 항목 | 값 |
|---|---|
| 버전 | 0.34.0 (설치 스크립트의 기본 버전. 0.34.1이 나와 있으나 올리지 않음) |
| 실행 파일 | `%LOCALAPPDATA%\Programs\Cua\cua-driver\bin\cua-driver.exe` |
| 실제 위치 | `%USERPROFILE%\.cua-driver\packages\releases\0.34.0-x86_64-pc-windows-msvc\` (위 경로는 디렉터리 정션 두 단계로 여기를 가리킨다) |
| 함께 설치된 파일 | `cua-driver-uia.exe` (예약된 보조 실행 파일. 현재 자동 시작이 띄우지 않는다고 설치 스크립트에 적혀 있다) |
| MCP 등록 | 로컬 스코프. `~/.claude.json`의 이 프로젝트 항목. 명령은 `<실행 파일> mcp` |
| PATH | 추가하지 않았다. 항상 전체 경로로 부른다 |
| 로그온 자동 시작 | 등록하지 않았다 (`cua-driver-serve` 예약 작업 없음) |
| 권한 | 관리자 권한 상승 없음. 무결성 수준 Medium |
| 텔레메트리 | 꺼 둠 (`~/.cua-driver/config.json`에 저장) |
| 권한 모드 | `standard` (기본값. 모든 앱에 입력을 허용한다) |
| 스킬 팩 | 설치하지 않았다 (`cua-driver skills install`은 `~/.claude/skills`에 링크를 만들어 모든 프로젝트에 적용되므로 로컬 스코프 요구와 맞지 않는다) |

저장소 파일은 설치로 바뀌지 않았다. 실행 파일은 사용자 폴더에 있으므로 "이 프로젝트에만 적용"되는 것은 MCP 등록이다.

2026-10-10 18:09부터 이 프로젝트의 Claude Code 세션에서 `mcp__cua-driver__*` 도구가 실제로 로드되어 쓰였다. 도구 스키마는 필요할 때 불러오는 방식(지연 로드)으로 잡혀 있었다. `claude mcp get cua-driver`는 18:30경에도 `Scope: Local config`, `Status: Connected`를 보고했다.

## 3. 설치 절차 (다시 설치할 때 그대로 따라 한다)

PowerShell에서 실행한다. 설치 스크립트를 바로 실행(`irm ... | iex`)하지 않고 내려받아 읽은 뒤 실행했다.

### 3.1 내려받기

```powershell
$d = "<빈 작업 폴더>"
Invoke-WebRequest -UseBasicParsing "https://cua.ai/driver/install.ps1" -OutFile "$d\install.ps1"
Invoke-WebRequest -UseBasicParsing "https://cua.ai/driver/_install-common.psm1" -OutFile "$d\_install-common.psm1"
```

`_install-common.psm1`을 같은 폴더에 두면 스크립트가 원격에서 다시 받지 않고 이 파일을 쓴다. 읽은 것과 실행되는 것이 같아진다.

### 3.2 스크립트에서 확인한 것 (2026-10-10 기준, 1,960줄)

- 내려받는 곳은 `github.com/trycua/cua`의 릴리스 zip뿐이다.
- zip을 릴리스의 `SHA256SUMS`와 대조하고, 풀어 낸 실행 파일의 Authenticode 서명(Cua AI, Inc.)을 검증한다.
- **기본값이 로그온 자동 시작 등록이다.** `cua-driver serve`를 로그온마다 실행하는 예약 작업을 `RunLevel=Highest`(관리자 권한)로 등록하며 UAC 창이 뜬다. `-NoAutoStart`로 끈다.
- **기본값이 사용자 PATH 추가다.** `-NoPathUpdate`로 끈다.
- 텔레메트리는 새 설치에서 기본으로 켜져 있다. 환경변수 `CUA_TELEMETRY_ENABLED=0`이면 설치 이벤트를 보내지 않는다.
- 옛 버전(v0.2.13 이하) 설치 흔적이 있으면 지우고 옮긴다. 이 PC에는 없었다.
- 보조 모듈은 `cua-driver` 프로세스와 `cua-driver-serve` 예약 작업만 건드린다.

### 3.3 실행

```powershell
$env:CUA_TELEMETRY_ENABLED = '0'; $env:CUA_DRIVER_RS_TELEMETRY_ENABLED = '0'
powershell -NoProfile -ExecutionPolicy Bypass -File "$d\install.ps1" -NoAutoStart -NoPathUpdate
```

특정 버전을 고정하려면 실행 전에 `$env:CUA_DRIVER_RS_VERSION = "<버전>"`을 둔다.

실제 출력의 핵심:

```text
==> using baked release: cua-driver-rs-v0.34.0
==> verified cua-driver-rs-0.34.0-windows-x86_64.zip against SHA256SUMS
WARNING: ... is signed, but cosign is not installed; verified its sha256 only
==> verified the Authenticode signatures of the staged executables
cua-driver-rs 0.34.0 installed.
Skipping PATH update (-NoPathUpdate set).
Auto-start at logon (NOT enabled ...)
```

cosign이 없어 Sigstore 서명 묶음은 검증하지 않았다. SHA256과 Authenticode만 검증됐다.

### 3.4 설치 후 설정과 점검

```powershell
$cua = "$env:LOCALAPPDATA\Programs\Cua\cua-driver\bin\cua-driver.exe"
& $cua --version            # cua-driver 0.34.0
& $cua telemetry disable    # 영구적으로 끔
& $cua telemetry status     # Telemetry: disabled (source: persisted)
& $cua doctor               # 아래 항목이 모두 [ok]
```

`doctor`가 확인해 준 것: 실행 파일과 설치 경로, 텔레메트리 꺼짐, 대화형 세션(session 1)에 데스크톱이 붙어 있음, UI Automation 생성 성공, 보이는 창 29개.

### 3.5 Claude Code에 등록

```powershell
claude mcp add --scope local --transport stdio cua-driver -- "$env:LOCALAPPDATA\Programs\Cua\cua-driver\bin\cua-driver.exe" mcp
claude mcp get cua-driver   # Scope: Local config, Status: Connected
```

`cua-driver mcp-config --client claude`가 출력하는 명령은 `--scope user`(모든 프로젝트)이고 서버 이름도 `cua-computer-use`다. 로컬 스코프가 목적이므로 쓰지 않았다.

등록 후에는 Claude Code를 **다시 시작해야** 세션에 도구가 로드된다.

### 3.6 확인

```powershell
git status --short                                   # 설치 전과 같아야 한다
schtasks.exe /Query /TN "cua-driver-serve"           # 등록돼 있지 않아야 한다 (오류로 끝남)
claude -p "mcp__cua-driver__get_screen_size 를 호출하고 결과만 출력" --allowedTools "mcp__cua-driver__get_screen_size"
```

마지막 명령은 새 세션에서 도구가 실제로 불리는지 본다. 같은 방식의 확인(5.10)에서 `{"height":1080,"scale_factor":1,"width":1920}`이 나왔다.

## 4. 사용법

### 4.1 두 가지 호출 방식

| 방식 | 데몬 | 언제 쓰나 |
|---|---|---|
| MCP 도구 (`mcp__cua-driver__*`) | 필요 없다. Claude Code가 `cua-driver mcp`를 직접 띄우고 그 프로세스가 조작한다 | 기본 |
| CLI (`cua-driver call`) | 필요하다. 없으면 `Cua Driver daemon is not running`으로 실패한다 | 세션에 MCP 도구가 로드되지 않았을 때, 스크립트로 여러 호출을 묶을 때 |

### 4.2 기본 순서

1. `list_windows`로 대상 창의 `pid`와 `window_id`(HWND)를 찾는다. 창 제목, 위치, 최소화 여부가 함께 온다.
2. `get_window_state(pid, window_id)`로 그 창의 요소 목록과 스크린샷을 받는다.
3. 요소의 `element_token`을 `click`, `set_value`, `type_text` 등에 넘겨 조작한다.
4. `get_window_state`를 다시 호출해 결과를 확인한다.

토큰은 `s00000001:0`처럼 생겼고 **그 창의 다음 스냅샷이 찍히면 무효**가 된다. 조작 직전에 찍은 스냅샷의 토큰을 쓴다. 낡은 토큰을 쓰면 `element_token is stale; call get_window_state again to refresh`가 돌아온다.

### 4.3 `get_window_state`가 돌려주는 것

시험 창에서 받은 구조(필요한 필드만):

```json
{
  "snapshot_id": "...", "capture_id": "...",
  "window_bounds": {"x": 207, "y": 200, "width": 406, "height": 173},
  "screenshot_width": 404, "screenshot_height": 171,
  "total_element_count": 7, "truncated": false, "walk_elapsed_ms": 0,
  "elements": [
    {"element_index": 0, "role": "Edit", "label": "ProbeInput", "actions": ["set_value"],
     "frame": {"x": 228, "y": 251, "w": 360, "h": 21}, "element_token": "s00000001:0"},
    {"element_index": 1, "role": "Button", "label": "ProbeSubmit", "actions": ["invoke"],
     "frame": {"x": 228, "y": 301, "w": 160, "h": 36}, "element_token": "s00000001:1"}
  ],
  "tree_markdown": "..."
}
```

- `frame`은 **화면 좌표**다. `window_bounds`도 화면 좌표다.
- 요소가 많은 창은 `query`(부분 문자열)로 줄이거나 `max_elements`, `max_depth`로 자른다.
- 트리 걷기의 기본 제한 시간은 1초(`timeout_ms`)다. 넘으면 부분 결과에 `truncated: true`가 붙는다. 큰 창은 `timeout_ms`를 5000쯤으로 올린다.
- 스크린샷만 필요하면 `include_accessibility_tree: false`, 트리만 필요하면 `include_screenshot: false`. 큰 이미지를 응답에 싣지 않으려면 `screenshot_out_file`에 저장 경로를 준다.
- **Electron 앱은 트리를 통째로 받지 않는다.** Orca 창은 요소가 112~420개였는데, 요소 하나의 `label`에 에이전트 보고 전문이 통째로 들어 있어 응답이 25,000토큰을 넘었고 Claude Code가 잘라 냈다. 화면을 볼 때는 `include_accessibility_tree: false`로 스크린샷만 받고, 특정 요소를 찾을 때는 `include_screenshot: false`와 `query`를 함께 쓴다. 설정 화면에서 `query: "opencode"`는 전체 413개 중 12개만 돌려줬고 트리 걷기는 6ms였다.
- **이미지 크기를 줄여 받는다.** `max_image_dimension`으로 긴 변을 지정한다. 1920x1032 창을 1600으로 받으면 글자를 읽을 수 있었고, 1000으로 받으면 화면 배치만 확인할 수 있었다.
- **최소화된 창은 읽히지 않는다.** 트리는 요소 0개(`degraded_reason: ax_tree_empty`)로, 스크린샷은 `cannot capture minimized window ... Call bring_to_front`로 돌아온다. `bring_to_front`로 복원한 뒤 다시 읽는다.

### 4.4 조작 주소를 정하는 두 방식

**요소 토큰 (먼저 쓴다).** 접근성 API(UIA)로 조작한다. 커서를 옮기지 않고 포커스를 가져가지 않는다.

**픽셀 좌표 (요소가 트리에 없을 때만).** `x`, `y`는 **창 기준 스크린샷 픽셀**이다. 화면 좌표가 아니다. 쓰기 전에 스크린샷이 포함된 `get_window_state`를 같은 연결에서 호출해야 한다. 안 하면 이 오류가 난다.

```text
No current snapshot for this window contains a screenshot owned by this session.
Call get_window_state with a screenshot on the same connection before using pixels.
```

요소의 `frame`에서 픽셀 좌표를 구하는 식(시험에서 맞는 것을 확인):

```text
k = screenshot_width / window_bounds.width
x = (frame.x + frame.w / 2 - window_bounds.x) * k
y = (frame.y + frame.h / 2 - window_bounds.y) * k
```

줄여 받은 스크린샷에서 읽은 좌표는 **그대로 넘기면 된다.** 드라이버가 원래 창 크기로 환산한다. Orca(창 폭 1920)에서 확인한 값:

| 받은 이미지 폭 | 넘긴 좌표 | 드라이버가 보고한 실제 위치 |
|---|---|---|
| 1600 | (500, 15) | (600, 18) |
| 1600 | (15, 825) | (18, 989) |
| 1000 | (46, 32) | (89, 62) |

좌표는 **가장 최근에 받은 스크린샷** 기준이다. 폭을 바꿔 다시 받았으면 새 이미지에서 좌표를 다시 읽는다.

### 4.5 자주 쓰는 도구

필수 인자는 `cua-driver describe <도구>`로 확인한 것이다. 전체 59개 목록은 `cua-driver list-tools`로 본다.

| 도구 | 필수 인자 | 하는 일 |
|---|---|---|
| `list_windows` | 없음 | 최상위 창 목록. `pid`, `on_screen_only`로 거른다 |
| `list_apps` | 없음 | 실행 중이거나 설치된 앱 목록 |
| `get_window_state` | `pid`, `window_id` | 창의 요소 트리와 스크린샷 |
| `get_desktop_state` | 없음 | 주 모니터 전체 캡처 |
| `click` | (`element_token`) 또는 (`pid`, `x`, `y`) | 클릭. `button`, `count`로 우클릭·더블클릭 |
| `set_value` | `pid`, `value` + `element_token` | 입력칸 값을 **통째로 바꾼다** |
| `type_text` | `text` | 기존 값 **뒤에 덧붙인다** (토큰), 또는 키 입력으로 넣는다 (`x`, `y`) |
| `press_key` | `key` | Enter, Tab, 화살표 같은 단일 키 |
| `hotkey` | `keys` | 조합 키 |
| `scroll` | `direction` | 스크롤 |
| `drag` | `from_x`, `from_y`, `to_x`, `to_y` | 끌기 |
| `bring_to_front` | `pid` | 창을 전경으로 올린다. 최소화된 창을 복원할 때 쓴다 |
| `launch_app` | 없음 (`name` 또는 `path` 등) | 앱을 포커스를 뺏지 않고 실행한다 |
| `kill_app` | `pid` | 프로세스를 강제 종료한다 |
| `zoom` | `window_id`, `x1`, `y1`, `x2`, `y2` | 스크린샷 일부를 원본 해상도로 확대 |
| `verify_state` | `pid`, `window_id`, `expect` | 창 상태가 조건에 맞는지 확인 |
| `clipboard_read` / `clipboard_write` | 없음 | 클립보드 읽기 / 덮어쓰기 |

`press_key`와 `scroll`은 Orca에서 `foreground`로 호출해 동작을 확인했다(4.6). `launch_app`, `kill_app`, `hotkey`, `drag`, `zoom`, `verify_state`, 클립보드 도구는 **목록과 인자만 확인했고 호출해 보지 않았다.**

**세션 이름.** 여러 번 호출하는 작업은 호출마다 같은 `session` 값을 넣는다. `start_session`을 따로 부르지 않아도 첫 호출에서 만들어졌다. 작업이 끝나면 `end_session`으로 닫는다. 닫은 이름을 다시 쓰면 `session '<이름>' has ended; call start_session ... or use a new session label`로 거절되므로 새 이름을 쓴다.

### 4.6 `delivery_mode`

- 기본값 `background`: 전경을 바꾸지 않는다. UIA 호출이나 창에 직접 보내는 메시지로 조작한다.
- `foreground`: 잠깐 창을 전경으로 올리고 실제 입력을 넣은 뒤 원래 전경으로 되돌린다.

도구 설명은 **항상 `background`를 먼저 시도하고, `background_unavailable` 오류를 받았을 때만 `foreground`로 다시 보내라**고 요구한다. Chromium·Electron 화면, GTK 버튼 등은 `background`가 안 될 수 있다고 적혀 있다.

Electron 앱인 Orca(창 클래스 `Chrome_WidgetWin_1`)에서 확인한 결과(2026-10-10):

| 동작 | `background` | `foreground` | 비고 |
|---|---|---|---|
| 좌표 클릭 (탭, 버튼, 메뉴 항목) | 됨. 응답은 `Posted click to Chromium pid ... (background, no foreground swap)` | 필요 없음 | 15회 보냈고 13회는 화면이 바뀐 것을 스크린샷으로 확인했다. 펼친 행을 접는 클릭 2회는 반영 여부를 확인하지 않았다 |
| `type_text` (좌표로 포커스 후 입력) | 거절 | 됨. `Typed N char(s) ... via SendInput` | 영문 6자, 한글이 섞인 354자를 넣었고 스크린샷에서 글자가 모두 맞았다 |
| `press_key` (Enter) | 시도하지 않음 | 됨 | 입력이 `foreground`였으므로 이어서 `foreground`로 보냈다 |
| `scroll` | 거절 | 됨. `Scrolled down via SendInput wheel (10 tick(s))` | `x`, `y`로 스크롤할 영역을 지정했다 |
| 터미널 화면 안의 버튼 클릭 (xterm에 그려진 "Allow once") | 시도하지 않음 | 됨. `Sent click via SendInput` | `background`를 먼저 시도하지 않은 것은 규칙 위반이다(7장) |

거절 메시지 전문:

```text
Background delivery is not available for target window class 'Chrome_WidgetWin_1' on this event kind (text_input).
Retry this action with delivery_mode:"foreground"; Cua Driver will activate the target for the action and
restore the previous foreground afterward.
```

스크롤은 `(text_input)` 자리가 `(mouse_scroll)`이다.

`foreground`는 실제 키보드·마우스 입력을 넣는다. 응답은 끝난 뒤 원래 전경 창으로 되돌린다고 하지만 되돌아갔는지는 확인하지 않았다(미확인). 입력이 들어가는 동안 사용자가 같은 PC를 쓰면 어떻게 되는지도 확인하지 않았다(미확인).

### 4.7 결과를 읽는 법

- MCP 응답은 `isError`와 사람이 읽는 요약(`✅ Performed UIA Invoke on [1] ...`)을 준다.
- CLI 응답은 JSON이다. 예: `{"delivery":{"mode":"background"},"effect":"unverifiable","route":"accessibility","summary":"✅ ..."}`
- `effect`가 `unverifiable`이면 도구가 호출은 했지만 **결과를 스스로 확인하지 못했다**는 뜻이다. 시험 창에서 `set_value`와 `click`은 `unverifiable`로 보고됐지만 실제로는 반영됐다. 성공 여부는 새 스냅샷이나 다른 증거로 판단한다.
- 토큰으로 `type_text`를 하면 `verify: confirmed`처럼 되읽기 결과가 붙는다.

### 4.8 CLI 호출 규약

Git Bash에서 쓴다. Windows PowerShell 5.1은 JSON 인자의 큰따옴표를 깨뜨린다.

```bash
CUA="$LOCALAPPDATA/Programs/Cua/cua-driver/bin/cua-driver.exe"

"$CUA" serve >/dev/null 2>&1 &                   # 데몬 시작. 관리자 권한 없이 뜬다. 3초쯤 기다린 뒤 호출한다
"$CUA" status                                    # Cua Driver daemon is running / socket: \\.\pipe\cua-driver

"$CUA" call list_windows '{"on_screen_only":true}'
"$CUA" call get_window_state '{"pid":1234,"window_id":5678,"include_screenshot":false}' > state.json
"$CUA" call set_value '{"pid":1234,"window_id":5678,"element_token":"s00000001:0","value":"한글도 된다"}'
"$CUA" call click '{"pid":1234,"element_token":"s00000001:1"}'

"$CUA" stop                                      # 데몬 종료
```

- 형식은 `cua-driver call <도구> '<JSON 인자>'`다. 인자가 없으면 JSON을 생략한다. 결과는 표준 출력에 JSON으로 나온다.
- 도구의 설명과 입력 스키마는 `cua-driver describe <도구>`로 본다. 옵션을 기억으로 지어내지 않는다.
- 한 번씩 끊어 부르는 CLI 호출 사이에서도 앞 호출의 토큰이 통했다. `session` 인자에 같은 이름을 넣은 경우와 넣지 않은 경우 모두 동작했다.
- 쓰고 나면 `stop`으로 데몬을 내린다. 자동 시작을 등록하지 않았으므로 남겨 둔 데몬은 로그오프까지 떠 있다.
- PowerShell에서 데몬만 띄울 때: `Start-Process $cua -ArgumentList 'serve' -WindowStyle Hidden`

### 4.9 확인한 한계와 주의

| 상황 | 동작 | 대처 |
|---|---|---|
| 최소화된 창을 클릭 | `refused (window_minimized)` 오류. 조용히 실패하지 않는다 | `bring_to_front`로 복원하고 스냅샷을 다시 찍는다. 같은 창에서 `set_value`는 성공으로 보고됐으나 반영 여부는 확인하지 못했다 |
| `type_text`로 값을 바꾸려 함 | 기존 값 뒤에 붙는다 | 바꿀 때는 `set_value` |
| 스크린샷 없이 픽셀 좌표 사용 | 오류 | 스크린샷 포함 `get_window_state`를 먼저 |
| 주 모니터가 아닌 화면을 캡처 | `get_desktop_state`는 주 모니터(1920x1080)만 찍는다. 이 PC의 왼쪽 모니터(x -1920~0)는 나오지 않는다 | 창 단위(`get_window_state`)로 본다. 왼쪽 모니터의 창을 조작하는 것은 시험하지 않았다(미확인) |
| 요소가 0개로 나오는 창 | 터미널(warp.exe), 계산기, 설정 창이 0개였다 | 터미널은 화면을 직접 그리므로 예상된 결과다. 계산기·설정의 원인은 미확인. 스크린샷과 픽셀 좌표로 접근해 본다 |
| 에이전트 커서 | 조작 중 `Cua.AgentCursorOverlay.default`라는 투명 창이 화면 전체에 뜬다. 에이전트가 어디를 조작하는지 보여 주는 표시다 | 창 목록에서 이 창은 대상에서 뺀다 |
| 권한 모드 | 기본 `standard`는 모든 앱에 입력을 허용한다 | 좁히려면 `bounded` 모드와 능력 명세 파일이 필요하다(설정하지 않음). MCP에서는 등록 환경변수 `CUA_DRIVER_PERMISSION_MODE`로 정한다고 문서에 있다(미확인) |
| 관리자 권한 창 | 드라이버가 Medium 무결성이라 관리자 권한으로 뜬 창은 조작하지 못할 수 있다 | 미확인. 공식 자동 시작이 관리자 권한으로 데몬을 띄우는 이유가 이것이다 |
| 최소화된 창을 읽음 | 요소 0개, 스크린샷은 `cannot capture minimized window` 오류 | `bring_to_front`로 복원한다. 이때 그 창이 화면 맨 앞으로 올라온다 |
| Electron 창의 트리를 통째로 받음 | 응답이 너무 커서 잘린다 | 스크린샷만 받거나 `query`로 좁힌다(4.3) |
| Electron 창에 글자·키·스크롤을 `background`로 보냄 | `Background delivery is not available ...` 오류 | 같은 호출을 `delivery_mode: "foreground"`로 다시 보낸다(4.6) |
| 트리만 받은 뒤 좌표 클릭 | `No current snapshot for this window contains a screenshot owned by this session` 오류 | 스크린샷 포함 스냅샷을 다시 받고 그 이미지에서 좌표를 읽는다. 직전 스냅샷이 `include_screenshot: false`였으면 반드시 걸린다 |
| 닫은 세션 이름을 다시 씀 | `session '<이름>' has ended` 오류 | 새 이름을 쓴다 |
| 설정 화면을 다시 열고 스크롤 | Orca 설정 화면은 이전 스크롤 위치를 기억한다. 같은 양을 다시 내리면 지나친다 | 스크롤 전에 스크린샷으로 현재 위치를 먼저 본다 |
| Orca 워커 터미널을 GUI로 클릭 | Orca가 그 터미널을 "사용자가 넘겨받음"(`user_takeover`)으로 판단해 `worker-release`를 보류(`retained`)했다 | 워커 탭을 조작했으면 터미널 정리는 사용자가 직접 한다고 보고한다 |

### 4.10 조작 전 지킬 것

- 사용자의 실제 앱(브라우저, 메신저, 메일)을 조작하는 일, `kill_app`, `clipboard_write`는 사용자가 요청했을 때만 한다.
- 화면에 창을 띄우는 시험은 **시작 전에 무엇이 뜨는지 알린다.** 이번에 시험 창을 예고가 부족한 채 띄워 사용자가 정체를 물었다.
- 파일 편집이나 git 조작을 GUI로 대신해 편집 가드를 우회하는 데 쓰지 않는다.

### 4.11 유지보수

- **버전 확인:** `cua-driver check-update`. 명령을 실행할 때마다 새 버전 안내가 표준 오류에 찍힌다.
- **업데이트:** 3장 절차를 새 버전으로 다시 실행한다. `cua-driver update --apply`는 공식 설치 스크립트를 기본값으로 실행한다고 도움말에 있는데, 그 기본값에 자동 시작 등록과 PATH 추가가 들어 있다. 이 플래그들을 넘길 수 있는지는 확인하지 못했으므로 쓰지 않는다.
- **자동 시작이 필요해지면:** `cua-driver autostart enable` (관리자 권한 예약 작업, UAC 필요). 사용자 승인 사항이다.
- **MCP 등록만 제거:** `claude mcp remove cua-driver -s local`
- **완전 제거:** 공식 제거 스크립트가 `https://cua.ai/driver/uninstall.ps1`에 있다(존재만 확인, 내용은 읽지 않음). 손으로 지울 대상은 `%LOCALAPPDATA%\Programs\Cua\cua-driver\bin`(정션)과 `%USERPROFILE%\.cua-driver`다. 삭제는 사용자 승인 사항이다.

### 4.12 Linux(Ubuntu 24.04)에서 확인한 차이 (2026-10-12)

이 절은 Windows 가이드와 다르게 확인한 것만 적는다. 설치는 `$HOME/.local/bin/cua-driver`(0.34.0)를 그대로 썼다.

- **데몬.** `cua-driver serve --socket <경로>`로 띄운다. 호출은 `cua-driver call <도구> '<JSON>'`이다. `cua-driver list`는 허용되지 않았고 `list-tools`가 목록을 준다.
- **Wayland 창이 안 보인다.** GNOME Wayland에서 Electron 앱을 기본으로 띄우면 `list_windows`와 `get_accessibility_tree`에 창이 나오지 않는다. `--ozone-platform=x11`로 띄우면 `list_windows`에 `orca`가 나왔다.
- **AT-SPI 트리가 비어 있다.** Orca(X11 모드)의 `get_window_state`는 창 프레임 하나만 돌려줬다. 요소 토큰은 쓸 수 없었고 좌표 클릭만 가능했다. 이 PC에서 Electron의 접근성 트리가 노출되지 않는 것으로 보인다. 원인은 확인하지 못했다.
- **스크린샷 전체 캡처가 실패한다.** `get_desktop_state`는 X11 `GetImage` 오류로 실패했다. 창 단위 `get_window_state`의 `screenshot_png_b64`는 동작했다.
- **`background` 입력이 가려진 창에서 거절된다.** 다른 창에 가려지거나 포커스가 없는 Orca 창에 `click`을 `background`로 보내면 `background_unavailable`이 왔다. 4.6의 절차대로 `foreground`로 재시도했다.
- **세션은 이름으로 묶인다.** `get_window_state`를 `session`과 함께 부르고, 같은 이름으로 `click`을 부르면 스크린샷 문맥이 이어졌다. 세션 이름 없이 부르면 `screenshot_context_missing`이 왔다. 닫은 이름(`end_session`)을 다시 쓰면 `session has ended`로 거절됐다.
- **한글 입력기와 `type_text`.** 한글 입력기가 켜진 Orca 입력칸에 `type_text`로 영문을 보내면 한글 자모로 바뀌었다. 입력칸에 포커스가 있는지 스크린샷으로 먼저 확인해야 한다. 값을 넣을 때는 클립보드(`clipboard_write`로 쓰고 `ctrl+v`)가 안정적이었다.
- **스크롤은 늦게 보인다.** `scroll`은 `Scrolled ... ticks`라고 응답해도 다음 스크린샷에 바로 나타나지 않을 때가 있었다. 몇 초 기다린 뒤 캡처한다. 그래도 안 움직이면 위치를 확인하지 못한 것으로 기록한다.

## 5. 업무 일지 (2026-10-10)

시각은 로그와 스크린샷의 시계에서 읽은 것이고 "경"은 어림이다.

### 5.1 경위

1. 사용자가 Claude Code에 computer use 기능을 주기 위해 CursorTouch/Windows-MCP를 로컬 스코프로 설치하고 검증하라고 요청했다.
2. 설치와 시험 뒤 사용자가 "조금 불안정한 느낌"이라며 비교 대상으로 trycua/cua를 같은 방식으로 설치·검증하라고 요청했다.
3. 도중에 사용자가 "MCP가 아니어도 된다, CLI로 직접 쓸 수 있으면 된다"고 알렸다. 그래서 CLI 경로도 시험했다.
4. 비교 결과를 본 사용자가 Windows-MCP를 MCP 목록에서 빼라고 지시했다.

### 5.2 환경

- Python 3.12.10, uv 0.12.13, Node.js 24.15.0, Claude Code 2.1.296
- 모니터 2대: DISPLAY2가 주 모니터(0,0~1920,1080), DISPLAY1이 왼쪽(-1920,0~0,1080). 둘 다 1920x1080, 배율 100%
- Windows 표시 언어 en-US, 시스템 로캘 ko-KR
- 시험 당시 열린 창 약 25개(Chrome, VS Code, Slack, Firefox, 터미널 등)

### 5.3 시험 창

사용자 앱을 건드리지 않으려고 전용 창을 만들었다. 제목 `WMCP-Probe`, 입력칸 `ProbeInput`, 버튼 `ProbeSubmit`. 버튼을 누르면 입력칸 내용을 `probe-result.txt`에 쓴다. 도구의 보고가 아니라 **이 파일 내용으로** 성공을 판정했다.

```powershell
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()   # 없으면 입력칸이 Ctrl+A를 무시한다 (5.4 참조)
$result = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'probe-result.txt'
$form = New-Object System.Windows.Forms.Form
$form.Text = 'WMCP-Probe'; $form.StartPosition = 'Manual'; $form.TopMost = $true
$form.Location = New-Object System.Drawing.Point(200, 200)
$form.Size = New-Object System.Drawing.Size(420, 180)
$tb = New-Object System.Windows.Forms.TextBox
$tb.Name = 'ProbeInput'; $tb.AccessibleName = 'ProbeInput'
$tb.Location = New-Object System.Drawing.Point(20, 20); $tb.Size = New-Object System.Drawing.Size(360, 24)
$form.Controls.Add($tb)
$btn = New-Object System.Windows.Forms.Button
$btn.Text = 'ProbeSubmit'
$btn.Location = New-Object System.Drawing.Point(20, 70); $btn.Size = New-Object System.Drawing.Size(160, 36)
$btn.Add_Click({ [System.IO.File]::WriteAllText($result, $tb.Text, [System.Text.Encoding]::UTF8); $btn.Text = 'Submitted' })
$form.Controls.Add($btn)
[System.Windows.Forms.Application]::Run($form)
```

실제 커서 위치와 전경 창은 도구를 거치지 않고 Win32(`Cursor.Position`, `GetForegroundWindow`)로 따로 읽어 조작 전후를 비교했다.
시험 스크립트(MCP 표준입출력 클라이언트)는 세션 임시 폴더에 두었고 저장소에 남기지 않았다.

### 5.4 Windows-MCP 0.8.8 시험 (17:20경~17:40경)

설치:

- README의 명령(`uvx windows-mcp serve`)을 그대로 쓰면 **0.8.5가 설치된다.** 최신 0.8.8은 Python 3.14 이상을 요구하는데 이 PC에는 3.12만 있어, uvx가 경고 없이 맞는 구버전으로 내려갔다. `uvx --python 3.14 windows-mcp serve`로 등록했고 uv가 관리형 Python 3.14.7을 내려받았다.
- PyPI의 0.8.8은 시험 당일(2026-10-10 01:33 UTC)에 올라온 판이었다. GitHub 태그 `v0.8.8`과 게시 시각이 일치하는 것을 확인하고 썼다.
- 텔레메트리는 `ANONYMIZED_TELEMETRY=false`로 껐다.

결과:

| 항목 | 결과 |
|---|---|
| 서버 기동 | 2.4~3.0초, 도구 21개 |
| `DisplayInventory` | 정상. 모니터 2대의 좌표와 배율 |
| `Screenshot` | 0.27~0.38초. 이미지를 열어 실제 화면임을 확인 |
| `Move` | OS 커서가 지시한 (500,350)으로 이동 |
| `Type` + `Click` 영문 | 파일 내용 `wmcp-ok 123` 일치 |
| `Type`(`clear`) + `Click` 한글 | 파일 내용 `한글 입력 ABC` 일치 (시험 창을 고친 뒤) |
| 잘못된 인자 (`Click {}`) | `isError`, "Either loc or label must be provided." |
| 없는 파일 읽기 | 본문에 "Error: File not found", `isError`는 false |
| `Snapshot` (UI 트리) | 4회 27.8~28.6초, 1회 108초 |

관찰:

- **사용자 입력이 있으면 모든 도구가 멈춘다.** 실제 마우스가 움직이면 10초 무입력까지 `{"code":"USER_CONTROL", ...}`으로 거절한다. 화면을 읽기만 하는 도구도 거절됐다. 설계된 동작이고 README는 "최선 노력이며 보안 경계가 아니다"라고 적는다.
- **실제 커서와 포커스를 쓴다.** 조작하는 동안 사용자가 같은 PC에서 다른 일을 하기 어렵다.
- **Snapshot이 느리다.** 108초가 걸린 회차에는 창 14개가 `UIA_E_ELEMENTNOTAVAILABLE`로 실패했다. 소스(`tree/service.py`)를 보면 실패한 창마다 재시도 대기가 약 7초씩 쌓인다. 오류가 없던 회차도 28초였다. 어느 창 때문인지는 사용자가 조사를 중단시켜 특정하지 못했다.
- **두 모니터 전체 스크린샷의 좌표 안내가 부족해 보인다.** 전체 캡처는 3840x1080을 절반으로 줄여 주면서 "좌표에 2.0을 곱하라"고만 안내한다. 왼쪽 모니터가 음수 좌표에서 시작하므로 곱하기만 해서는 주 모니터의 실제 좌표와 1920만큼 어긋날 것으로 보이나, 직접 클릭해 확인하지는 않았다(미확인). `display: [1]`로 한 모니터만 찍으면 배율 없이 화면 좌표와 같았다.

### 5.5 Cua Driver 0.34.0 설치 (17:42)

3장의 절차 그대로다. 설치 전에 본 것:

- trycua/cua는 여러 구성요소의 모음이다. Windows 본체의 데스크톱을 조작하는 것은 **Cua Driver**뿐이다. Cua Spaces와 Lume는 가상 머신, Cua SDK는 샌드박스용이다. `cua-computer-server`, `cua-agent`, `cuabot` 등은 README에 "더 이상 갱신하지 않음"으로 적혀 있다.
- 공식 문서의 Claude Code 등록 명령은 `claude mcp add --transport stdio cua-driver -- cua-driver mcp`다. 스코프 지정이 없어 기본값(로컬)이 된다.

설치 직후 알게 된 것:

- `cua-driver call`은 데몬이 없으면 실패한다. 문서의 빠른 시작이 `cua-driver autostart kick`을 요구하는 이유다.
- `cua-driver mcp`는 Windows에서 데몬 없이 동작한다. 초기화 0.18초, 도구 59개. 프로세스가 끝나면 남는 프로세스가 없다.
- `check_permissions` 결과: 무결성 Medium(비상승), UIA 사용 가능, PostMessage 주입 사용 가능.

### 5.6 Cua Driver 시험 1차 (17:44경) — 7/10

| 검사 | 결과 | 비고 |
|---|---|---|
| `get_window_state`가 입력칸과 버튼을 찾음 | 통과 | 68ms, 요소 7개 |
| A. 토큰으로 영문 입력 + 클릭 | 통과 | 파일 `cua-ok 123` |
| B. 토큰으로 한글 입력 | **실패** | 파일 `cua-ok 123한글 입력 ABC` |
| C. 픽셀 클릭 | **실패** | 스크린샷 없는 스냅샷 뒤라 거절 |
| D. 키 입력 경로 | **실패** | 같은 이유 |
| 커서·전경 창 불변 | 통과 | 단, 시험 창 자신이 전경이었다 |
| E1. 가짜 토큰 | 통과 | `element_token is stale` |
| E2. 남의 `window_id` | 통과 | `No window with window_id 1 exists` |
| E3. 없는 pid | 통과 | `No eligible top-level windows found` |
| F. `get_desktop_state` | 통과 | 105ms |

실패 3건은 **도구가 아니라 시험 설계의 문제**였다.

- B: `type_text`가 값을 바꾼다고 가정했으나 실제로는 덧붙인다. 도구 설명에도 "Text to insert at the focused element's cursor"라고 적혀 있다.
- C, D: 픽셀 좌표를 쓰려면 스크린샷 포함 스냅샷이 먼저 있어야 하는데 `include_screenshot: false`로 찍었다. 또 `frame`(화면 좌표)을 그대로 넘겼는데 필요한 것은 창 기준 픽셀이었다.

### 5.7 Cua Driver 시험 2차 (17:45경) — 12/13

| 검사 | 결과 | 비고 |
|---|---|---|
| `get_window_state` | 통과 | 64ms |
| A. 토큰 영문 입력 + 클릭 | 통과 | `type_text` 12ms, `click` 386ms |
| B1. `set_value`로 한글 교체 | 통과 | 파일 `한글 입력 ABC` |
| B2. `type_text`로 덧붙이기 | 통과 | 파일 `한글 입력 ABC 추가` |
| C. 픽셀 클릭 (창 기준 101,118) | 통과 | 응답 "Performed UIA Invoke at (309,319)". 좌표 지점의 요소를 찾아 접근성으로 눌렀다 |
| D. 좌표로 포커스 후 키 입력 | 통과 | 파일 `typed-by-keys 가나다`. 응답 "via PostMessage (30ms delay ...)" |
| A~D 전후 커서·전경 창 불변 | 통과 | `cursor=662,833` 그대로 |
| G1. 최소화된 창에서 조작 | **실패** | `set_value`는 성공 보고, `click`은 `refused (window_minimized)` |
| G2. 전경이 다른 창이고 바뀌지 않음 | 통과 | |
| E1~E3 | 통과 | 1차와 같음 |
| F. `get_desktop_state` | 통과 | 102ms, 1920x1080 |

G1의 거절 메시지 전문:

```text
refused (window_minimized): Element [1] resolves to (-31900,-31912), which is the Win32 iconic sentinel
rather than a location on any display — window 0x1a7135c is minimized, so clicking would be posted
off-screen and silently do nothing. Call bring_to_front with this window_id to restore it, then
re-snapshot with get_window_state before retrying.
```

`click` 도구 설명은 토큰이 "최소화된 창에서도 동작한다"고 적고 있으나 이 버전에서 버튼 클릭은 거절됐다.

### 5.8 CLI 시험 (17:48경)

1. `cua-driver serve`를 관리자 권한 없이 띄웠다. `status`가 `permission mode: standard`를 보고했다.
2. Bash에서 `call list_windows '{"pid":57936}'`으로 시험 창을 찾았다.
3. `call bring_to_front`로 이 세션의 터미널을 전경에 올려, **시험 창이 전경이 아닌 상태**를 만들었다.
4. `get_window_state` → `set_value`(값 `cli-배경-ok`) → `click`을 각각 따로 호출했다.
5. 파일 내용이 `cli-배경-ok`로 일치했고, 조작 전후 커서 위치와 전경 창(터미널)이 같았다.
6. `session` 인자 없이 앞 호출의 토큰으로 `click`을 한 번 더 불러도 동작했다.
7. `cua-driver stop` 뒤 남은 프로세스가 없는 것을 확인했다.

### 5.9 화면의 창 전체 읽기 시간 (CLI, 읽기 전용)

화면에 보이는 창 11개를 하나씩 `get_window_state(include_screenshot:false, timeout_ms:5000)`로 읽었다. 내용은 출력하지 않고 개수와 시간만 봤다.

| 앱 | 시간 | 요소 수 |
|---|---|---|
| powershell.exe (시험 창) | 99ms | 7 |
| chrome.exe | 116ms | 26 |
| Notepad.exe | 181ms | 44 |
| explorer.exe | 114ms | 44 |
| warp.exe (3개) | 947~978ms | 0 |
| CalculatorApp.exe | 929ms | 0 |
| SystemSettings.exe | 933ms | 0 |
| ApplicationFrameHost.exe | 968ms | 0 |
| TextInputHost.exe | 1029ms | 0 |
| **합계** | **7.3초** | |

시간에는 호출마다 CLI 프로세스를 띄우는 비용이 들어 있다. Chrome이 26개뿐인 것은 웹 페이지 내용이 트리에 없다는 뜻으로 보인다(미확인).

### 5.10 새 세션에서의 호출 확인 (17:52경)

`claude -p`로 새 헤드리스 세션을 띄워 두 도구를 호출하게 했다.

```text
mcp__cua-driver__get_screen_size: {"height":1080,"scale_factor":1,"width":1920}
mcp__windows-mcp__ControlStatus: {"state":"ready","generation":1,"wait_seconds":0}
```

이때 `.claude/settings.json`의 허용 규칙 `Write(docs/lead/**)`가 파일 권한 검사에 맞지 않는다는 경고가 나왔다(`Edit(docs/lead/**)`를 쓰라는 안내). 이번 작업 범위 밖이라 고치지 않았다.

### 5.11 Windows-MCP 제거 (18:00경)

`claude mcp remove windows-mcp -s local` 실행 후 `claude mcp get windows-mcp`가 "No MCP server named"로 응답하는 것을 확인했다. 목록에서만 뺐으므로 uv 캐시의 패키지와 uv 관리형 Python 3.14.7은 디스크에 남아 있다.

### 5.12 실제 앱 첫 사용: Orca에서 웹 리서치 맡기기 (18:09~18:19, 호출 24회)

사용자가 "Cua 도구로 Orca GUI만 써서 `orca_test` 작업을 수행하라"고 요청했다. 작업은 Orca 안의 Claude Code에게 웹 리서치를 지시하고, Claude Code가 OpenCode 워커에게 시켜 결과를 받는 것이다. 주제는 사용자가 정하지 않아 "Node.js의 현재 Active LTS 버전, 코드네임, 지원 종료일"로 정했다.

1. `list_windows`로 Orca 창을 찾았다(`Orca.exe`, 최소화 상태).
2. `get_window_state`가 요소 0개와 스크린샷 오류를 돌려줘 `bring_to_front`로 복원했다.
3. 다시 읽으니 요소 112개와 스크린샷이 왔다. 응답이 25,000토큰을 넘어 잘렸다. 이후로는 스크린샷만 받았다.
4. 터미널 영역 좌표에 `type_text`로 `claude`를 넣었다. `background`는 거절됐고 `foreground`로 됐다. `press_key`(Enter)로 실행했다.
5. Claude Code 입력칸에 지시문(한글 포함 354자)을 `type_text`로 넣고 Enter로 보냈다. 스크린샷에서 글자가 모두 맞는 것을 확인했다.
6. Orca에 워커 탭(`worker-task_ed4a78b74586`)이 생겼다. 탭을 `background` 클릭으로 열어 OpenCode가 작업 명세를 받고 `WebFetch`를 4회 호출하는 것을 화면으로 봤다.
7. 워커가 완료 보고 명령(`orca orchestration send ...`)의 권한 질문에서 멈췄다. 화면의 "Allow once"를 `foreground` 클릭으로 눌렀고 `Sent msg_440a96bdebd5`가 찍혔다.
8. Claude 탭으로 돌아가 최종 보고를 읽었다. 결과는 v24, Krypton, 지원 종료 2028-04-30이고 전체 2분 14초가 걸렸다.

입력과 클릭은 전부 Cua 도구로 했다. "워커 탭이 생겼는지", "워커가 멈췄는지", "Claude Code가 끝났는지"를 기다리는 확인에는 `orca terminal list`, `orca terminal read`, `orca terminal wait`의 읽기 기능을 썼다.

남은 것: 워커 탭을 클릭한 탓에 Orca가 워커 터미널 해제를 보류했다(`retained`, 사유 `user_takeover`). 탭은 열린 채로 두고 사용자에게 알렸다.

### 5.13 Orca 설정 확인 (18:19~18:21, 호출 16회)

사용자가 "Claude Code가 orchestration 스킬로 띄우는 OpenCode가 auto 모드가 아니다"라고 알렸다. 화면에서 두 번째 워커(`worker-task_8e85318ffc1a`)가 `cd "C:\...\orca_test" 2>&1; pwd`의 권한 질문에 멈춰 있는 것을 확인했다.

1. 왼쪽 아래 설정 버튼 → "에이전트" 항목을 `background` 클릭으로 열었다.
2. `get_window_state(include_screenshot: false, query: "opencode")`로 OpenCode 행의 위치를 찾았다. 화면 아래쪽이라 스크롤이 필요했다.
3. `scroll`은 `background`가 거절되어 `foreground`로 10칸 내렸다.
4. "설치됨" 목록에서 Claude는 `claude --dangerously-skip-permissions`, OpenCode는 인자 없는 `opencode`로 표시돼 있었다.
5. OpenCode 행을 펼치니 "명령"(`opencode`)과 "인수"(비어 있음) 칸이 있었다. 값은 바꾸지 않고 앱 화면으로 돌아갔다.

### 5.14 Orca 설정 적용: OpenCode 인수에 `--auto` (18:23~18:24, 호출 22회)

사용자가 5.13에서 찾은 방법을 Cua로 직접 적용하라고 지시했다.

1. 설정 → 에이전트로 들어가 10칸 내렸더니 목록을 지나쳤다. 설정 화면이 이전 스크롤 위치를 기억하고 있었다. 10칸 올려 맞췄다.
2. OpenCode 행을 펼치고 "인수" 칸 좌표에 `type_text`(`foreground`)로 `--auto`를 넣었다.
3. 행의 실행 명령 표시가 `opencode`에서 `opencode --auto`로 바뀌고 "재설정" 버튼이 생긴 것을 스크린샷으로 확인했다.
4. 앱 화면으로 나갔다가 설정에 다시 들어가 `get_window_state(query: "--auto")`로 값이 남아 있는 것을 확인했다. 입력칸의 `value`가 `--auto`였다.

이 시점에는 새 워커가 실제로 `--auto`로 뜨는지 확인하지 않았다. 같은 날 뒤에 새 워커를 띄워, 프로세스가 `opencode.exe --auto`로 실행되고 권한 질문 없이 완료 보고까지 가는 것을 확인했다(`docs/verification-record.md`). 결정 기록은 `docs/design-decisions.md`의 "OpenCode는 `--auto`로 실행한다"이다.

### 5.15 Orca 화면 확인과 재시험 입력 (19:50경, 20:40~20:53)

사용자 시험의 결과를 화면에서 확인하고, 템플릿을 고친 뒤 같은 지시문을 다시 넣는 데 썼다. 경위는 `docs/incident-2026-10-10-lead-worker-failure.md`에 있다.

1. `orca_test` 탭의 화면을 스크린샷으로 받고, "Jump to bottom" 버튼을 `background` 클릭으로 눌러 최종 보고를 읽었다.
2. 탭 줄의 "+" 버튼은 `background` 클릭 두 번이 반영되지 않았다. `foreground` 클릭으로 메뉴가 열렸다.
3. 열린 메뉴의 항목("새로운 Terminal: Git Bash")은 `background`와 `foreground` 클릭 모두 반영되지 않았다. 원인은 확인하지 못했다.
4. `press_key`(Escape)로 메뉴를 닫고 `press_key`에 `key: "t"`, `modifiers: ["ctrl"]`을 `foreground`로 보내 새 터미널 탭을 열었다. 응답 문구는 `Sent t via SendInput`이었지만 Ctrl+T로 동작했다.
5. 터미널에 `claude --model haiku`와 지시문(354자)을 `type_text`(`foreground`)로 넣었다. Claude Code가 띄운 선택 질문 두 번은 `press_key`(Enter, `foreground`)로 추천안을 골랐다.
6. 접근성 트리는 `query`를 주어도 요소 0개(`ax_tree_empty`)로 왔다. 5.13에서는 같은 창에서 요소가 왔으므로 화면 상태에 따라 다르다.

이번에 알게 된 것:

- **`background` 클릭이 반영되지 않는 버튼이 있다.** 응답은 성공으로 오므로 스크린샷으로 확인해야 한다. 반영되지 않았을 때만 `foreground`로 다시 보낸다.
- **메뉴 항목이 눌리지 않으면 단축키를 쓴다.** 메뉴에 단축키가 적혀 있으면 `press_key`의 `modifiers`로 보낸다.
- **워커 탭은 누르지 않았다.** 5.12에서 워커 탭을 눌렀다가 Orca가 터미널 해제를 보류했기 때문이다. 워커의 진행은 `orca terminal read`와 워커 세션 기록으로 봤고, 이번에는 워커 터미널이 정상 해제됐다.

## 6. 비교

같은 시험 창 기준이다. Windows-MCP는 실제 앱에서 써 보지 않았으므로 실제 앱에서의 두 도구 차이는 확인하지 못했다.

| 항목 | Windows-MCP 0.8.8 | Cua Driver 0.34.0 |
|---|---|---|
| 형태 | Python 패키지 (`uvx`) | 단일 실행 파일 (Rust) |
| 도구 수 | 21 | 59 |
| 서버 기동 | 2.4~3.0초 | 약 0.2초 |
| 클릭·입력 (영문/한글) | 통과 | 통과 |
| 조작 방식 | 실제 커서 이동과 키 입력 | 접근성 API와 창 메시지. 커서·전경 불변 |
| 사용자가 마우스를 쓸 때 | 10초 무입력까지 모든 호출 거절 | 시험하지 않음 |
| UI 트리 | 데스크톱 전체를 한 번에. 28초(4회), 108초(1회) | 창 단위. 0.05~1초, 화면의 창 11개 합계 7.3초 |
| 화면 캡처 | 0.27~0.38초, 두 모니터 가능 | 약 0.1초, 주 모니터만 |
| 오류 메시지 | 원인만 | 원인과 다음에 할 행동 |
| 호출 경로 | MCP | MCP, CLI |
| 설치가 건드리는 것 | uv 캐시, uv 관리형 Python | 사용자 폴더의 실행 파일 (기본값대로면 PATH와 관리자 권한 예약 작업까지) |

UI 트리 시간은 범위가 달라 직접 비교가 아니다. Windows-MCP는 최소화된 창과 작업 표시줄까지 한 번에 읽고, Cua Driver는 지정한 창 하나만 읽는다.

## 7. 총괄이 저지른 실수 (다음에 피할 것)

- 화면에 시험 창을 띄우면서 한 줄만 알리고 진행해, 사용자가 창의 정체를 물었다.
- 시험 창을 비주얼 스타일 없이 만들어 입력칸이 `Ctrl+A`를 무시했고, 처음에는 Windows-MCP의 `clear`가 고장 난 것처럼 보였다. 도구를 의심하기 전에 서버 소스(`Ctrl+A` 후 Backspace)를 읽고 시험 창을 고쳐 재현이 사라지는 것을 확인했다.
- Cua 1차 시험에서 도구 설명을 끝까지 읽지 않고 `type_text`가 값을 바꾼다고 가정했다.
- 시험용 스크립트 버그 두 건: 플래그(`--schemas`)를 파일 경로로 읽은 것, Bash 히어독으로 쓴 Windows 경로의 역슬래시가 사라진 것.
- Orca에서 "Allow once" 버튼과 Enter 키를 `background`로 먼저 시도하지 않고 바로 `foreground`로 보냈다. 직전의 글자 입력이 거절됐다는 이유로 넘겨짚었다. 도구가 거절한 뒤에만 `foreground`를 쓴다는 규칙에 어긋난다.
- Electron 창의 트리를 제한 없이 요청해 응답이 잘렸다. 처음 다루는 앱은 스크린샷만 먼저 받는다.
- 트리만 받은 스냅샷 직후에 좌표 클릭을 보내 거절됐다. 4.4에 이미 적혀 있던 규칙이다.
- 닫은 세션 이름을 다시 써서 한 번 거절됐다.
- 설정 화면의 스크롤 위치를 확인하지 않고 내려 목록을 지나쳤다.
- (2026-10-12, Ubuntu) 클릭, 스크롤, 키 입력을 `background`로 먼저 보내지 않고 `foreground`로 바로 보냈다. 첫 거절 뒤 확인 없이 계속 `foreground`를 썼다.
- (2026-10-12) 포커스를 스크린샷으로 확인하지 않고 한글 입력기가 켜진 검색창에 영문을 `type_text`로 보냈다. 글자가 깨졌고, `Ctrl+A`는 입력칸이 아니라 페이지 전체를 선택했다.
- (2026-10-12) 스크롤 위치를 보지 않고 내린 뒤, 위로 올리는 시도가 여러 번 실패했다. 실패 원인을 찾기 전에 화면 조작을 계속했다.
- (2026-10-12) Orca를 `--ozone-platform=x11`로 다시 띄우면서 앱을 종료했다. 사용자에게 미리 알리지 않았다. 워커나 터미널이 없는 시점이었지만 4.10의 "미리 알린다" 규칙에 어긋난다.
- (2026-10-12) 작업을 마친 세션을 `end_session`으로 닫지 않았다.

## 8. 확인하지 못한 것과 다음 할 일

- Chrome과 UWP 앱에서의 클릭과 입력. Electron은 Orca 하나에서만 확인했다.
- `foreground` 조작이 끝난 뒤 원래 전경 창으로 되돌아가는지.
- 사용자가 마우스·키보드를 쓰는 중에 Cua Driver로 조작했을 때의 간섭. 특히 `foreground` 입력 도중.
- Electron 창에서 요소 토큰으로 하는 조작. Orca에서는 좌표만 썼다.
- Electron 창의 Enter 키와 터미널 화면 안 버튼 클릭이 `background`로 되는지.
- 왼쪽 모니터에 있는 창의 조작.
- 계산기·설정 창이 요소 0개로 나온 원인.
- 관리자 권한으로 뜬 창의 조작 가능 여부.
- `launch_app`, `kill_app`, `hotkey`, `drag`, `zoom`, `verify_state`, 클립보드, 브라우저(`browser_*`), 녹화 도구.
- 권한 모드 `bounded`와 능력 명세 파일.
- 0.34.1로의 업데이트.
- Linux의 Wayland 창을 직접 조작하는 방법. Ubuntu에서는 Orca를 `--ozone-platform=x11`로 띄워 우회했다(4.12).

새로운 앱을 다룰 때는 위 항목 중 해당하는 것을 먼저 시험하고 결과를 이 문서에 추가한다.

## 9. 참고

- 저장소: https://github.com/trycua/cua (Cua Driver 소스는 `libs/cua-driver/rust`)
- 문서: https://cua.ai/docs/cua-driver/quickstart , https://cua.ai/docs/cua-driver/guides/connect-your-agent , https://cua.ai/docs/cua-driver/reference/cli
- 설치 스크립트: https://cua.ai/driver/install.ps1
- 이 키트의 검증 기록: `docs/verification-record.md`
