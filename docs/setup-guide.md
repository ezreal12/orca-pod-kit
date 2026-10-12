# 설치 안내

Orca Pod Kit을 새 PC에 설치하는 순서와, 그 과정에서 PC에 무엇이 바뀌는지 적은 문서다.
빠르게 따라 하려면 `README.md`의 "빠른 시작"만 봐도 된다. 이 문서는 각 단계가 무엇을 하는지, 스크립트 없이 직접 하려면 어떻게 하는지, 되돌리려면 어떻게 하는지를 다룬다.

## 정책: 프로젝트마다 설치

8#BH|Orca 스킬, 훅, 플러그인 같은 Orca 자산은 **사용자 전역(`~/.claude/skills`, `~/.claude/settings.json`, `~/.config/opencode/plugins`, `~/.orca`)** 이 아니라 **프로젝트마다 그 프로젝트 폴더 안에만** 둔다. setup-pc.ps1은 Orca 자산을 사용자 전역에 자동으로 추가하지 않는다. 필요한 프로젝트의 Orca 터미널에서 `orca skills install ...`을 그 프로젝트 한정으로 실행한다. 끄는 방법은 7장 "되돌리기".
#JT|
#BH|이 정책은 Orca 자산에만 한정되지 않는다. **키트가 템플릿을 통해 PC에 두는 모든 자산(스킬, 플러그인, 훅, 디렉터리)** 은 사용자 전역(`%USERPROFILE%\.claude\skills`, `%USERPROFILE%\.config\opencode\plugins`, `%USERPROFILE%\.orca`, `%USERPROFILE%\.agents\skills` 등)이 아니라 **이미 생성된 프로젝트에 필요할 때마다 그 프로젝트 한정으로 설치·적용**한다. 키트가 자동으로 추가하는 경로가 아니어야 한다. 누군가가 템플릿에 새 자산을 더하고 싶다면 그 자산도 이 규칙을 따라야 한다 — 즉 그 프로젝트의 Orca 터미널, 그 프로젝트 폴더 안의 스크립트, 또는 그 프로젝트 한정 패키지 매니저 호출로 설치되도록 한다.
#JT|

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
| 6. Orca 자산 검사 | 사용자 전역(`~/.claude/skills`, `~/.claude/settings.json`, `~/.config/opencode/plugins`, `~/.orca`)에 Orca 자산이 남아 있지 않은지 검사한다. 설치하지 않는다. 남아 있으면 [주의]로 보고하고 `5장 "전역 Orca 자산 정리"`를 가리킨다 | 직접 확인 |
| 7. 안내 | 사람이 직접 해야 하는 설정을 알려 준다 | 3장 |

선택 인자: `-NoPath`, `-NoBackup`. 각각 해당 단계를 건너뛴다. `-NoSkills`는 더 이상 쓰지 않는다 (스킬을 자동으로 설치하지 않으므로).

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

### 3.2 Orca 스킬 그 프로젝트 한정으로 설치 (필수)

키트는 Orca 스킬을 자동으로 설치하지 않는다 (정책). 그 프로젝트의 Orca 터미널에서 한 번 실행한다.

```powershell
orca skills install --skill orca-cli --skill orchestration --agent claude-code --local
```

**`--local`을 반드시 붙인다.** Orca CLI의 기본값은 전역 설치(`npx skills add ... --global`)다. `--local`을 빼면 `~/.claude/skills`에 들어가 정책을 어긴다. `--local`은 현재 폴더의 `.claude/skills/`에 넣는다. `--dry-run`을 붙이면 실행할 명령만 보여 준다.

이 명령을 그 프로젝트 폴더의 터미널에서 실행하면 그 프로젝트의 Claude Code 세션에서만 두 스킬이 보인다. 다른 프로젝트는 영향받지 않는다.

## 4. 프로젝트에 템플릿 넣기 (`setup\new-project.ps1`)

프로젝트마다 한 번 실행한다.

```powershell
powershell -ExecutionPolicy Bypass -File setup\new-project.ps1 -Path C:\work\my-app
```

| 단계 | 하는 일 |
|---|---|
| 1. 복사 | `template\` 아래 파일을 대상 폴더에 넣는다. 이미 있는 파일은 건너뛰고 목록으로 알려 준다. `.gitignore`에 `.omo/`, `.orca-pod/`, `.claude/settings.local.json`을 넣는다 |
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
- **`.claude\settings.json`:** 템플릿의 `hooks.PreToolUse` 항목, `hooks.Stop` 항목, `permissions.allow` 항목을 기존 설정에 합친다.

넣은 파일은 커밋해야 한다. Orca가 새 워크트리를 만들면 커밋된 파일만 따라간다.

### 넣은 뒤 채울 곳

1. `CLAUDE.md`의 "프로젝트" 절: 무엇을 만드는지, 주요 폴더, 건드리면 안 되는 것.
2. `docs\lead\project-checks.md`: 이 프로젝트의 테스트, 빌드, 타입 검사, 린트 명령. 총괄이 이 명령을 권한 질문 없이 실행하게 하려면 `.claude\settings.json`의 `permissions.allow`에 `Bash(<명령>:*)`을 추가한다.
3. `opencode.json`의 `deny`: 워커가 실행하면 안 되는 명령이 더 있으면 추가한다. 예: 배포 명령, 운영 DB 접속 명령.

## 5. 전역 Orca 자산 정리

키트의 정책은 Orca 스킬, 훅, 플러그인을 사용자 전역에 두지 않는 것이다. 만약 키트 사용 전에 다른 도구로 Orca 자산이 전역에 들어가 있었다면 다음 절차로 정리한다.

### 어디가 전역인가

- `~/.claude/skills/orca-cli/`, `~/.claude/skills/orchestration/`
- `~/.claude/settings.json`의 `hooks.*` 항목 중 `command`가 `~/.orca/agent-hooks/*` 또는 `*/.orca/agent-hooks/*`를 가리키는 entry, 그리고 `statusLine.command`가 같은 경로를 가리키는 경우
- `~/.config/opencode/plugins/orca-opencode-status.js`
- `~/.orca/` 디렉터리 전체 (`agent-hooks/`, 그 외)

### 정리 방법

setup-pc.ps1이나 doctor.ps1이 [실패]나 [주의]로 보고한 위치를 직접 지운다. Claude Code의 다른 도구(예: `flow-probe-claude-code`, `make-no-mistakes`)가 등록한 훅은 건드리지 않는다. 식별 방법은 위의 "어디가 전역인가" 절.

### `~/.claude/settings.json`을 안전하게 편집하는 법

1. 원본을 떠 둔다: `Copy-Item ~/.claude/settings.json ~/.claude/settings.json.before-orca-cleanup.bak`
2. `~/.claude/settings.json`을 연다.
3. `hooks` 객체의 각 이벤트 배열에서, `entry.hooks[].command`가 위 패턴을 만족하는 entry를 통째로 지운다. 결과 배열이 비면 그 이벤트 키를 지운다.
4. `statusLine`이 위 패턴을 가리키면 `statusLine` 키를 통째로 지운다.
5. `model`, `theme`, `tui`, `effortLevel`, `modelSettings` 등 다른 키는 그대로 둔다.
6. 저장한 뒤 Claude Code를 다시 시작해 정상 동작을 본다. 다른 도구의 훅이 사라지면 7장의 "되돌리기"로 백업에서 복원한다.

### 키트 동작 보장

키트를 처음 깔 때 위 자원이 사용자 전역에 없는 것이 정상 상태다. setup-pc.ps1과 doctor.ps1은 이 상태를 검사하고, 자원이 남아 있으면 [실패]로 본다. 따라서 전역 자원을 정리한 뒤 setup-pc.ps1을 다시 실행해 0/7 실패를 확인한다.

## 6. 첫 실행 확인

1. `setup\doctor.ps1 -Project <프로젝트 폴더>`를 실행해 실패가 없는지 본다.
2. Orca에서 그 프로젝트를 고르고 터미널을 연 뒤 `claude`를 실행한다.
3. **가드 확인.** "루트에 probe.txt 파일을 만들어 줘"라고 요청한다. `편집 가드:`로 시작하는 차단 메시지가 나오고 총괄이 워커 작업으로 돌리겠다고 하면 정상이다. 파일이 그냥 만들어지면 `docs/troubleshooting.md`의 "편집 가드가 막지 않는다"를 본다.
4. **왕복 확인.** 작은 작업을 요청한다. 예: "문자열을 URL 슬러그로 바꾸는 함수와 테스트를 만들어 줘. 커밋은 하지 마." 다음 순서로 진행되면 정상이다.
   - 총괄이 `docs\lead\plan.md`에 계획을 적고 작업 명세를 쓴다.
   - Orca에 새 탭이 생기고 OpenCode가 명세를 받아 작업한다. 권한 질문이 뜨지 않는다.
   - 워커가 결과를 `.orca-pod\reports\` 아래 파일에 쓰고, 세 문장짜리 완료 보고를 보낸 뒤 멈춘다.
   - 총괄이 결과 파일을 읽고, 테스트를 직접 돌리고 diff를 읽은 뒤 판정을 `docs\lead\ledger.md`에 적고 보고한다. 그다음에 워커를 해제한다.

실제 진행 예시는 `examples/pilot-slugify/`에 있다.

## 7. 되돌리기

| 되돌릴 것 | 방법 |
|---|---|
| 프로젝트의 템플릿 | 넣은 파일을 지운다. 목록은 README의 표 |
| 편집 가드와 수신 확인 훅 끄기 | 프로젝트 폴더의 `.claude\settings.json`에서 `hooks` 항목을 지운다. 하나만 끄려면 `PreToolUse`(편집 가드)나 `Stop`(수신 확인 훅)만 지운다. 한 세션만 끄려면 환경변수 `ORCA_LEAD_GUARD=off`로 Claude Code를 연다 |
| OpenCode `--auto` | Orca 설정 → 에이전트 → OpenCode → 인수 칸을 비운다 |
| 그 프로젝트의 Orca 스킬 | 프로젝트의 Orca 터미널에서 `orca skills uninstall --skill orca-cli --skill orchestration --agent claude-code`. 다른 프로젝트는 영향받지 않는다 |
| 사용자 전역의 Orca 자산 (정책 위반 상태) | 5장 절차로 정리 |
| PATH | 사용자 환경 변수 Path에서 Orca 줄을 지운다 |
| Orca | Windows 설정 → 앱에서 제거한다 |

## 8. Ubuntu에서 설치 (`setup/*.sh`)

Ubuntu(Linux)에서는 `setup/*.sh`를 쓴다. Windows용 `setup/*.ps1`과 같은 단계, 같은 정책을 따른다. 스크립트는 2026-10-12, Ubuntu 24.04에서 실행해 확인했다(`docs/verification-record.md`의 Ubuntu 절).

준비물: `git`, Node.js 18 이상, `npx`, `jq`, `curl`, `claude`, `opencode`. 관리자 권한은 필요 없다. `jq`가 없으면 `sudo apt install jq`로 설치한다.

### 8.1 한 번에 설치

```bash
setup/setup-pc.sh --install-orca          # PC마다 한 번. Orca가 없으면 공식 AppImage를 받아 설치한다
setup/new-project.sh -p ~/work/my-app      # 프로젝트마다 한 번
cd ~/work/my-app && orca-ide skills install --skill orca-cli --skill orchestration --agent claude-code --local
setup/doctor.sh -p ~/work/my-app           # 점검. 아무것도 바꾸지 않는다
```

`setup/setup-pc.sh`는 다시 실행해도 안전하다. 이미 된 단계는 건너뛴다. 옵션은 `-h`로 본다. Orca가 꺼져 있으면 띄우고 런타임이 응답할 때까지 최대 90초 기다린다. Orca를 끄면 `orca-ide` 명령은 "Orca CLI is unavailable"로 끝나므로, 워커를 쓰려면 Orca를 켜 둔다.

| 스크립트 | 하는 일 |
|---|---|
| `setup/setup-pc.sh` | 준비물 확인, Orca 확인(`--install-orca`면 설치), 기존 설정 백업, Orca 실행, `orca-ide` 연결(`~/.local/bin`), 전역 Orca 자산 검사(보고만 함), 직접 할 설정 안내 |
| `setup/new-project.sh -p <폴더>` | 템플릿 복사(기존 파일은 덮어쓰지 않음), `.gitignore`, git 저장소와 첫 커밋(빈 저장소일 때만), 가드 자체 점검, Orca 등록 |
| `setup/doctor.sh [-p <폴더>]` | PC와 프로젝트 점검. 실패가 있으면 종료 코드 1 |

### 8.2 스크립트가 하는 일을 손으로 하는 방법

스크립트를 쓸 수 없을 때 같은 결과를 얻는 절차다.

1. **Orca 설치.** 공식 AppImage를 `~/Applications/Orca.AppImage`로 받는다. 같은 릴리스의 `latest-linux.yml`에 적힌 sha512와 비교해 맞을 때만 쓴다. `apt`로 깔리는 `orca` 패키지는 GNOME 화면낭독기이므로 Orca와 무관하다.
2. **Orca 실행.** `setsid nohup ~/Applications/Orca.AppImage >/dev/null 2>&1 &`. 앱이 켜지면 `~/.config/orca/linux-orca-cli-shim/orca`(CLI shim)이 생긴다.
3. **`orca-ide` 연결.** `ln -sfn ~/.config/orca/linux-orca-cli-shim/orca ~/.local/bin/orca-ide`. Windows의 PATH 단계에 해당한다. Linux에서 CLI 이름은 `orca-ide`다. 맨 `orca`는 Orca 터미널 밖에서 화면낭독기를 띄우므로 쓰지 않는다. 이유는 `docs/design-decisions.md` 15번이다.
4. **템플릿.** `cp -an template/. <폴더>/`(기존 파일 보존), `.gitignore`에 `.omo/`, `.orca-pod/`, `.claude/settings.local.json` 추가, `git init -b main`, 첫 커밋, `node .claude/hooks/guard-check.mjs`, `orca-ide repo add --path <폴더>`.
5. **화면에서 할 설정**(스크립트로 바꿀 수 없다). 아래 8.3 참고.

### 8.3 화면에서 하는 설정

1. **OpenCode `--auto`(필수).** 설정 → 에이전트 → 설치됨 → OpenCode 행을 펼쳐 인수에 `--auto`를 넣는다. 행 아래 실행 명령이 `opencode --auto`로 바뀌어야 한다. 한글 입력기가 켜져 있으면 영문이 깨지므로 클립보드로 붙여 넣는다.
2. **Agent 상태 훅 끄기(필수).** 설정 → 에이전트 → "Agent 상태 훅"을 끈다. Orca는 첫 실행 때 `~/.claude/settings.json`에 훅 13개와 `statusLine`을 넣고 `~/.orca/agent-hooks/`를 만든다. 토글을 끄면 Orca가 자기 항목을 지운다. 다른 도구의 훅은 건드리지 않는다. 끈 뒤 `setup/setup-pc.sh`가 전역 자산이 없다고 보고하면 된다. 남은 `~/.orca`는 백업 폴더로 옮긴다.
3. **Yolo 모드(확인).** 온보딩 기본값은 켜짐이다. 에이전트가 권한을 묻지 않고 실행한다. 끌지는 사용자가 정한다.

### 8.4 총괄 세션 열기

Orca에서 프로젝트의 터미널을 열고 `claude --dangerously-skip-permissions`를 실행한다(Orca가 Claude에 기본으로 붙이는 옵션과 같다). 처음 열면 폴더 신뢰 메뉴가 뜬다. 기본 선택은 "No, exit"이므로 아래 화살표로 "Yes, I trust this folder"를 고르고 Enter를 누른다. 숫자 키 `1`은 이 메뉴에서 종료로 처리됐다.

### 8.5 되돌리기

| 되돌릴 것 | 방법 |
|---|---|
| `orca-ide` 연결 | `rm ~/.local/bin/orca-ide` |
| 백업 | `~/.config/opencode-backup-pre-orca-*`, `~/.claude/settings.json.pre-orca-pod-kit.bak`은 확인 후 지운다 |
| 실행 로그 | `rm ~/.cache/orca-app-launch.log`. `setup/setup-pc.sh`가 Orca를 띄울 때 남긴다 |
| 프로젝트 등록 | `orca-ide project setups --json`으로 ID를 찾아 `orca-ide project setup-delete --setup <id>` |
| 프로젝트의 Orca 스킬 | 프로젝트 폴더에서 `rm -r .claude/skills skills-lock.json` |
| Orca 앱 | `rm ~/Applications/Orca.AppImage`. 사용자 데이터(`~/.config/orca`)는 사용자가 정한다 |
