# 설치 안내

Orca Pod Kit을 새 PC에 설치하는 순서와, 그 과정에서 PC에 무엇이 바뀌는지 적은 문서다.
빠르게 따라 하려면 `README.md`의 "빠른 시작"만 봐도 된다. 이 문서는 각 단계가 무엇을 하는지, 스크립트 없이 직접 하려면 어떻게 하는지, 되돌리려면 어떻게 하는지를 다룬다.

## 1. 준비물 확인

| 항목 | 확인 명령 | 조건 |
|---|---|---|
| Claude Code | `claude --version` | 설치와 로그인이 끝나 있어야 한다 |
| OpenCode | `opencode --version` | 모델과 제공자 설정이 끝나 있어야 한다 |
| Node.js | `node --version` | 18 이상 |
| git | `git --version` | |

이 키트는 Claude Code와 OpenCode를 설치해 주지 않는다. 두 도구가 각자 정상 동작하는 상태에서 시작한다.
OpenCode에 플러그인이나 스킬을 이미 갖춰 두었다면 그대로 쓰인다. Orca는 사용자의 OpenCode를 그대로 실행하고 설정 폴더를 바꿔치기하지 않는다.

키트를 만들 때 확인한 버전은 `docs/verification-record.md`에 있다.

## 2. PC 설정 (`setup\setup-pc.ps1`)

PC마다 한 번 실행한다. 다시 실행해도 안전하다. 이미 된 단계는 건너뛴다.

```powershell
powershell -ExecutionPolicy Bypass -File setup\setup-pc.ps1 -InstallOrca
```

| 단계 | 하는 일 | 스크립트 없이 직접 하려면 |
|---|---|---|
| 1. 준비물 | 위 표의 네 가지와 `npx`를 확인한다. 빠진 것이 있으면 멈춘다 | 위 표의 명령 |
| 2. 백업 | OpenCode 설정 폴더와 Claude Code 전역 설정을 복사해 둔다. Orca가 이미 손댄 뒤라면 건너뛴다 | 두 위치를 직접 복사 |
| 3. Orca | 설치 여부를 본다. `-InstallOrca`를 주면 공식 릴리스에서 설치 파일을 받아 서명을 확인한 뒤 설치한다 | https://onorca.dev/download |
| 4. PATH | Orca CLI 폴더를 사용자 PATH에 넣는다 | Orca 설정 → 일반 → Orca CLI |
| 5. 실행 | Orca를 열고 런타임이 응답하는지 본다 | Orca 앱을 연 뒤 `orca status --json` |
| 6. 스킬 | Claude Code에 Orca 스킬 `orca-cli`, `orchestration`을 설치한다 | `orca skills install --skill orca-cli --skill orchestration --agent claude-code` |
| 7. 안내 | 사람이 직접 해야 하는 설정을 알려 준다 | 3장 |

선택 인자: `-NoPath`, `-NoSkills`, `-NoBackup`. 각각 해당 단계를 건너뛴다.

Orca 설치 파일은 서명 상태가 유효하고 서명자가 SignPath Foundation일 때만 실행한다. Orca의 Windows 빌드는 이 기관이 서명한다. 조건에 맞지 않으면 실행하지 않고 멈춘다.

## 3. Orca 화면에서 직접 하는 설정

### 3.1 OpenCode를 auto 모드로 실행 (필수)

1. Orca 왼쪽 아래 톱니바퀴(설정)를 누른다.
2. 왼쪽 목록에서 **에이전트**를 고른다.
3. 아래로 내려 "설치됨" 목록의 **OpenCode** 행을 찾고, 행 오른쪽 끝의 화살표를 눌러 펼친다.
4. **인수** 칸에 `--auto`를 입력한다.
5. 행 이름 아래의 실행 명령이 `opencode`에서 `opencode --auto`로 바뀌었는지 본다.

**왜 필요한가.** Orca는 Claude Code에는 권한 우회 플래그를 자동으로 붙이지만 OpenCode에는 붙이지 않는다. OpenCode 설정이 셸 명령이나 편집을 물어보게 되어 있으면 워커가 첫 명령에서 멈추고, 워커 화면의 질문에는 총괄이 답할 수 없다. OpenCode의 auto 모드는 `--auto` 플래그로만 켤 수 있다.

**무엇이 달라지는가.** `--auto`는 명시적으로 거부되지 않은 권한을 묻지 않고 승인한다. `ask`로 둔 규칙은 전부 승인되고 `deny`로 둔 규칙은 그대로 막힌다. Orca가 띄우는 OpenCode에만 붙는다. Orca 밖에서 실행하는 OpenCode와, Orca 터미널에서 사람이 직접 `opencode`라고 입력해 실행하는 경우에는 붙지 않는다.

**확인.** 설정 뒤에 뜬 워커는 프로세스 목록에서 `opencode.exe --auto`로 보인다.

### 3.2 Agent 상태 훅 (기본값 켜짐, 그대로 둔다)

설정 → 에이전트의 "Agent 상태 훅"이 켜져 있어야 Orca가 워커의 작업 중, 대기, 완료 상태와 멈춤을 알아챈다. 이 훅이 PC의 다른 프로젝트에도 닿는다는 점은 5장에 있다.

## 4. 프로젝트에 템플릿 넣기 (`setup\new-project.ps1`)

프로젝트마다 한 번 실행한다.

```powershell
powershell -ExecutionPolicy Bypass -File setup\new-project.ps1 -Path C:\work\my-app
```

| 단계 | 하는 일 |
|---|---|
| 1. 복사 | `template\` 아래 파일을 대상 폴더에 넣는다. 이미 있는 파일은 건너뛰고 목록으로 알려 준다. `.gitignore`에 `.omo/`와 `.claude/settings.local.json`을 넣는다 |
| 2. git | git 저장소가 아니면 `git init`을 한다. 커밋이 하나도 없는 저장소면 템플릿 파일로 첫 커밋을 만든다. 기존 저장소에는 커밋하지 않는다 |
| 3. 점검 | 편집 가드 자체 점검(`guard-check.mjs`)을 돌린다 |
| 4. 등록 | Orca가 실행 중이면 프로젝트로 등록한다 |

선택 인자:

- `-Force`: 이미 있는 파일을 덮어쓴다. 원본은 `<파일>.bak-<시각>`으로 남긴다.
- `-NoGuard`: 편집 가드를 걸지 않는다. 가드 파일은 넣되 훅 등록을 뺀다.
- `-NoGit`, `-NoRegister`: 해당 단계를 건너뛴다.

### 기존 프로젝트에 넣을 때

`CLAUDE.md`, `AGENTS.md`, `opencode.json`, `.claude\settings.json`이 이미 있으면 스크립트는 건드리지 않는다. 직접 합친다.

- **`CLAUDE.md`:** 템플릿 내용을 기존 문서 앞에 넣는다. "적용 범위" 문단이 맨 위에 와야 워커로 뜬 Claude가 총괄 역할을 맡지 않는다.
- **`AGENTS.md`:** 템플릿 내용을 추가한다.
- **`opencode.json`:** 템플릿의 `permission` 항목을 기존 설정에 합친다.
- **`.claude\settings.json`:** 템플릿의 `hooks.PreToolUse` 항목과 `permissions.allow` 항목을 기존 설정에 합친다.

넣은 파일은 커밋해야 한다. Orca가 새 워크트리를 만들면 커밋된 파일만 따라간다.

### 넣은 뒤 채울 곳

1. `CLAUDE.md`의 "프로젝트" 절: 무엇을 만드는지, 주요 폴더, 건드리면 안 되는 것.
2. `docs\lead\project-checks.md`: 이 프로젝트의 테스트, 빌드, 타입 검사, 린트 명령. 총괄이 이 명령을 권한 질문 없이 실행하게 하려면 `.claude\settings.json`의 `permissions.allow`에 `Bash(<명령>:*)`을 추가한다.
3. `opencode.json`의 `deny`: 워커가 실행하면 안 되는 명령이 더 있으면 추가한다. 예: 배포 명령, 운영 DB 접속 명령.

## 5. 이 PC에서 바뀌는 것

키트와 Orca가 PC에 남기는 것 전부다. "범위"가 "PC 전체"인 항목은 이 키트를 쓰지 않는 다른 프로젝트에도 닿는다.

| 바뀌는 곳 | 누가 | 범위 | 내용 |
|---|---|---|---|
| `%LOCALAPPDATA%\Programs\orca`, 바탕화면 바로가기 | Orca 설치 | PC 전체 | Orca 앱 |
| `%APPDATA%\orca`, `%USERPROFILE%\.orca` | Orca | PC 전체 | Orca의 설정, 작업 기록, 훅 스크립트 |
| 사용자 PATH | 설치 스크립트 | PC 전체 | Orca CLI 폴더 한 줄 |
| `%USERPROFILE%\.claude\settings.json` | Orca (첫 실행 때) | PC 전체 | 상태 훅 13개와 `statusLine` 명령 |
| `%USERPROFILE%\.claude\skills\orca-cli`, `orchestration` | 설치 스크립트 | PC 전체 | Orca 스킬 두 개. `%USERPROFILE%\.agents\skills`에도 같은 것이 생긴다 |
| OpenCode 설정 폴더의 `plugins\orca-opencode-status.js`, `plugins\orca-opencode-status-tui\`, `tui.json`의 항목 하나 | Orca (OpenCode를 처음 띄울 때) | PC 전체 | 상태 플러그인 |
| Orca 설정의 OpenCode 인수 `--auto` | 사람 | Orca가 띄우는 OpenCode | 3.1 |
| OpenCode 설정 폴더 옆의 `opencode-backup-pre-orca-<시각>` | 설치 스크립트 | | 백업 |
| `%USERPROFILE%\.claude\settings.json.pre-orca-pod-kit.bak` | 설치 스크립트 | | 백업 |
| 프로젝트 폴더의 템플릿 파일 | 프로젝트 스크립트 | 그 프로젝트 | README의 표 |

### PC 전체에 닿는 항목이 다른 프로젝트에서 하는 일

키트를 만든 PC에서 Orca 밖의 Claude Code 세션 하나를 조사한 결과다.

- **상태 훅:** 도구 호출 전후, 프롬프트 제출, 세션 시작과 종료 등에 `%USERPROFILE%\.orca\agent-hooks\claude-hook.cmd`가 실행된다. Orca 터미널 밖에서는 `{}`만 출력하고 끝난다. 네트워크 전송이 없고 도구 실행을 막거나 바꾸지 않는다. 실행 기록 168건이 모두 종료 코드 0이었고, 소요 시간은 중간값 0.2초대, 최대 1.3초였다.
- **`statusLine`:** 이 설정 자리를 Orca 명령이 차지한다. Orca 밖에서는 아무것도 출력하지 않는다. 직접 상태줄을 쓰려면 이 값을 덮어써야 한다.
- **스킬:** 모든 프로젝트의 Claude Code 세션에 스킬 목록으로 올라오고 설명문이 컨텍스트에 들어간다. 본문은 호출될 때만 읽힌다.
- **Orca 앱:** 실행 중이면 Claude Code와 OpenCode의 세션 기록과 사용량 정보를 읽어 화면에 보여 준다.

Orca 터미널 안에서 실행한 Claude Code는 훅을 통해 도구 호출 내용과 상태를 같은 PC의 Orca 앱으로 보낸다(127.0.0.1). Orca의 상태 표시와 멈춤 감지가 이것으로 동작한다.

## 6. 첫 실행 확인

1. `setup\doctor.ps1 -Project <프로젝트 폴더>`를 실행해 실패가 없는지 본다.
2. Orca에서 그 프로젝트를 고르고 터미널을 연 뒤 `claude`를 실행한다.
3. **가드 확인.** "루트에 probe.txt 파일을 만들어 줘"라고 요청한다. `편집 가드:`로 시작하는 차단 메시지가 나오고 총괄이 워커 작업으로 돌리겠다고 하면 정상이다. 파일이 그냥 만들어지면 `docs/troubleshooting.md`의 "편집 가드가 막지 않는다"를 본다.
4. **왕복 확인.** 작은 작업을 요청한다. 예: "문자열을 URL 슬러그로 바꾸는 함수와 테스트를 만들어 줘. 커밋은 하지 마." 다음 순서로 진행되면 정상이다.
   - 총괄이 `docs\lead\plan.md`에 계획을 적고 작업 명세를 쓴다.
   - Orca에 새 탭이 생기고 OpenCode가 명세를 받아 작업한다. 권한 질문이 뜨지 않는다.
   - 워커가 완료 보고를 보내고 멈춘다.
   - 총괄이 테스트를 직접 돌리고 diff를 읽은 뒤 판정을 `docs\lead\ledger.md`에 적고 보고한다.

실제 진행 예시는 `examples/pilot-slugify/`에 있다.

## 7. 되돌리기

아래 절차 중 Orca 훅 끄기는 Orca 문서에 있는 방법이고, 나머지는 파일을 지우는 일이다. 키트를 만든 PC에서 되돌리기를 끝까지 해 보지는 않았다.

| 되돌릴 것 | 방법 |
|---|---|
| 프로젝트의 템플릿 | 넣은 파일을 지운다. 목록은 README의 표 |
| 편집 가드만 끄기 | `.claude\settings.json`에서 `hooks` 항목을 지운다. 한 세션만 끄려면 환경변수 `ORCA_LEAD_GUARD=off`로 Claude Code를 연다 |
| OpenCode `--auto` | Orca 설정 → 에이전트 → OpenCode → 인수 칸을 비운다 |
| Claude Code 전역 설정의 Orca 훅 | Orca 설정 → 에이전트 → "Agent 상태 훅"을 끈다. 또는 `orca agent hooks off`. Orca의 상태 표시가 함께 사라진다 |
| Orca 스킬 | `%USERPROFILE%\.claude\skills`와 `%USERPROFILE%\.agents\skills`에서 `orca-cli`, `orchestration` 폴더를 지운다 |
| OpenCode의 Orca 플러그인 | 위 훅 끄기로 Orca가 지운다고 문서에 있다. 남아 있으면 5장 표의 파일과 `tui.json`의 항목을 지우거나 백업에서 되돌린다 |
| PATH | 사용자 환경 변수 Path에서 Orca 줄을 지운다 |
| Orca | Windows 설정 → 앱에서 제거한다 |

## 8. 선택: 화면 조작 도구 (Cua Driver)

Claude Code가 데스크톱 앱을 직접 조작해야 할 때만 설치한다. 총괄·워커 환경에는 필요 없다.
설치 절차와 사용법은 `docs/cua-driver-guide.md`에 있다. 설치 스크립트는 넣지 않았다. 제3자 설치 스크립트를 내려받아 읽은 뒤 실행하는 절차라서 사람이 직접 하는 편이 맞다.
