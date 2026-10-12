# 업무 기록: Ubuntu PC에 Orca 환경 설치, Linux 스크립트 작성과 시험 (2026-10-12)

Ubuntu PC 한 대에서 하루 동안 한 작업의 기록이다. 무엇을 했고, 어떻게 시험했고, 무엇을 고쳤고, PC에 무엇이 남았는지를 적는다.
확인한 것과 확인하지 못한 것의 기준 문서는 `docs/verification-record.md`의 Ubuntu 절이고, 이 문서는 그 과정을 남긴다. 기록이므로 나중에 내용을 고치지 않는다.

## 1. 요약

- Claude Code와 OpenCode가 이미 설치된 Ubuntu 24.04 PC에 Orca 1.4.224를 설치하고, 키트가 요구하는 설정을 끝냈다.
- Ubuntu의 맨 `orca`가 GNOME 화면낭독기라는 충돌을 발견했다. Linux의 CLI 이름을 `orca-ide`로 정하고 템플릿을 맞췄다.
- Windows용 `setup/*.ps1`에 대응하는 `setup/common.sh`, `setup-pc.sh`, `new-project.sh`, `doctor.sh`를 새로 썼다.
- 시험 러너로 스크립트를 네 번 시험했다. 마지막 실행은 185건 전부 통과했다. 실제 내려받기, 실제 실행, 총괄과 워커의 왕복도 따로 확인했다.
- 시험하면서 스크립트 결함 8건과 문서 문제 5건을 찾아 고쳤다(5장).
- 템플릿은 시험 프로젝트에만 넣었다. 사용자의 다른 프로젝트에는 넣지 않았고, 사용자 전역에 설치한 Orca 자산도 없다.

환경과 버전은 `docs/verification-record.md`의 Ubuntu 절 표에 있다.

## 2. 경과

시각은 파일 수정 시각과 화면 기록으로 확인한 것만 적었다. 나머지는 순서만 적는다.

### 2.1 Orca 설치와 설정

1. 공식 릴리스에서 AppImage를 받아 `~/Applications/Orca.AppImage`에 두었다. 같은 릴리스의 `latest-linux.yml`에 적힌 sha512와 맞는지 확인했다.
2. Orca를 실행했다. 런타임이 `ready`가 됐다. 앱은 첫 실행 때 Claude Code 전역 설정에 훅 13개와 `statusLine`을 넣고 `~/.orca/agent-hooks/`를 만들었다(17:27경의 백업에 그 상태가 남아 있다).
3. `orca status --json`을 쳤다가 GNOME 화면낭독기가 떴다. 프로세스를 끄고, Orca의 CLI가 Linux에서 `orca-ide`라는 것을 확인했다. `~/.local/bin/orca-ide`를 앱이 만든 CLI shim에 연결했다.
4. Orca 화면에서 설정 → 에이전트 → OpenCode의 인수에 `--auto`를 넣었다. 한글 입력기가 켜져 있어 영문이 깨졌고, 클립보드로 붙여 넣었다.
5. 설정 → 에이전트 → "Agent 상태 훅"을 껐다. Orca가 자기 훅 13개와 `statusLine`을 지웠다. 다른 도구의 훅 3개는 남았다. 남은 `~/.orca`는 백업 폴더로 옮겼다(17:39).
6. Yolo 모드는 온보딩 기본값(켜짐) 그대로 두었다.

화면 조작에 쓴 도구의 기록은 `docs/cua-driver-guide.md` 4.12와 7장에 있다.

### 2.2 CLI 이름 충돌의 해결

템플릿 문서와 관련 웹 자료를 조사해 방법을 골랐다. `~/.local/bin/orca`로 화면낭독기 명령을 가리는 방법은 버렸다. Orca 자신이 Linux에서 쓰는 이름 `orca-ide`를 따르기로 했다. 이유는 `docs/design-decisions.md` 15번에 적었다.

고친 템플릿 파일:

- `template/.claude/hooks/lead-inbox-gate.mjs`: Linux에서는 `orca-ide`만 후보로 쓴다. 차단 안내 문구에는 실제로 응답한 명령 이름을 넣는다.
- `template/.claude/settings.json`: 허용 목록에 `Bash(orca-ide:*)`를 더했다.
- `template/.claude/hooks/guard-check.mjs`: `orca-ide` 사례 3건을 더했다.
- `template/CLAUDE.md` 7번, `template/docs/lead/playbook.md` 머리말: OS별 CLI 이름을 적었다.

### 2.3 손으로 한 설치와 첫 왕복

스크립트를 쓰기 전에, 스크립트가 할 일을 손으로 했다. 시험 프로젝트 `~/orca-pod-pilot`에 템플릿을 복사하고, Orca에 등록하고, 스킬을 `--local`로 설치했다. 총괄(Haiku 5.5)에게 URL 슬러그 함수를 요청해 워커 왕복을 확인했다. 테스트 16/16, 커밋 없음, 워커 해제.

`orca-ide skills install`은 `--local`을 주지 않으면 전역에 설치한다는 것을 이때 확인했다. 문서와 안내 문구에 `--local`을 넣었다.

### 2.4 Linux 스크립트 작성

`setup/*.ps1`을 옮기지 않고 bash로 따로 썼다. 이유는 `docs/design-decisions.md` 17번이다. 단계, 메시지 형식, 종료 코드, 정책은 `.ps1`과 같게 했다. `sudo`는 쓰지 않는다.

정적 검사에 쓰려고 `shellcheck`를 `apt`로 설치했다. 이 설치에는 관리자 권한을 썼다.

### 2.5 시험 (19:19경 ~ 19:48)

3장과 4장에 적었다.

### 2.6 사용자 결정 (같은 날)

- 시험 러너는 키트에 넣지 않고 지운다. 기록만 이 문서로 남긴다.
- 저장소 `CLAUDE.md`에 bash 규칙을 더하고, 이전 커밋에 들어 있던 편집 도구의 흔적을 정리한다.
- 전역에 설치되지 않고 다른 프로젝트에 설치되지 않는 것은 의도한 동작이다. 사용자가 수락할 때까지 다른 프로젝트에 템플릿을 넣거나 영향을 주지 않는다.
- 브랜치를 나누지 않고 `main`에 나누어 커밋하고 push한다.

## 3. 시험 러너

### 3.1 방식

bash 스크립트 하나(417줄)였다. 사용자 결정에 따라 지웠다. 구조만 적는다.

- 홈 아래의 별도 폴더를 비우고 시작한다. 시스템 임시 폴더는 쓰지 않는다. 가드가 임시 폴더 쓰기를 허용해서 가드 점검이 동작하지 않기 때문이다.
- 시험마다 스크립트를 실제로 실행하고, 종료 코드와 출력의 문구와 결과 파일을 기대값과 대조해 `PASS`나 `FAIL`을 남긴다.
- `setup-pc.sh`는 가짜 홈에서 돌린다. `HOME`을 시험 폴더로 바꾸고, PATH에서 실제 홈의 `~/.local/bin`을 뺀다. 가짜 홈에는 `status`, `repo list`, `--version`에 답하는 가짜 CLI shim을 둔다.
- Orca 등록 시험만 실제 런타임을 쓴다. 프로젝트 하나를 등록하고 끝에 해제한다.
- 설치 함수는 `file://` 주소로 시험한다. 시험 폴더에 가짜 릴리스(AppImage 구실을 하는 임의 파일과 `latest-linux.yml`)를 만든다.
- 마지막에 부작용을 본다. 실행 전후로 실제 홈의 `~/.claude/settings.json` 해시, 백업 폴더 수, `orca-ide` 링크, 키트 저장소의 `git status`를 비교한다.

### 3.2 묶음별 건수 (마지막 실행)

| 묶음 | 대상 | 건수 |
|---|---|---|
| A | `new-project.sh` | 73 |
| B | `doctor.sh` (프로젝트 점검, 실제 PC 점검) | 38 |
| C | `setup-pc.sh`와 `doctor.sh` (가짜 홈) | 47 |
| D | 도구가 없거나 오래된 경우 | 7 |
| E | 공용 함수와 설치 함수 | 15 |
| Z | 등록 해제와 부작용 | 5 |
| 합계 | | 185 |

사례 이름 전체는 부록에 있다.

### 3.3 실행 이력

| 순서 | 시각 | 결과 | 비고 |
|---|---|---|---|
| 예비 | 19:19경 | 61건 통과, 2건 실패 | 앞선 실행이 남긴 폴더에 기대는 첫 러너. 실패 2건은 시험 설계 오류였다. Orca가 없으면 `setup-pc.sh`가 3단계에서 멈추는데, 6단계의 출력을 기대했다. 가짜 shim을 쓰는 16건으로 다시 시험해 전부 통과했다 |
| 1 | 19:35 | 175건 통과 | 빈 폴더에서 시작하도록 다시 쓴 러너 |
| 2 | 19:40 | 177건 통과 | 설치 함수 사례 2건 추가 |
| 3 | 19:45 | 184건 통과, 1건 실패 | 사례 8건 추가. 실패 1건은 기대값 오류였다. 경고가 파일을 3개까지만 보여 주는데, 그 안에 `AGENTS.md`가 있다고 가정했다 |
| 4 | 19:48 | 185건 통과 (122초) | 기대값을 고친 뒤. 스크립트를 마지막으로 고친 뒤의 실행이다. `setup-pc.sh`가 직접 띄운 Orca를 상대로 했다 |

## 4. 러너 밖에서 한 시험

### 4.1 실제 내려받기 (19:39)

가짜 홈에서 `setup-pc.sh --install-orca --no-start --no-backup`을 실행했다. 공식 릴리스에서 212MB를 받았고 sha512가 맞았다. 받은 파일은 이미 설치된 AppImage와 바이트 단위로 같았다. 10초, 종료 코드 0.

### 4.2 Orca가 꺼진 상태 (19:40과 19:43 사이)

1. Orca의 주 프로세스를 종료했다. 터미널 데몬과 크래시 처리 프로세스는 남았다.
2. `orca-ide status --json`은 "Orca CLI is unavailable; reopen Orca or register the CLI again."과 종료 코드 1로 끝났다. CLI shim이 실행 중인 앱의 프로세스에 묶여 있기 때문이다.
3. 이 상태에서 `doctor.sh`는 "Orca 런타임: Orca 앱이 실행 중이 아니다"를 주의로 보고했고 종료 코드는 0이었다. `new-project.sh`는 등록을 건너뛰고 직접 실행할 명령을 안내했다.
4. `setup-pc.sh`를 옵션 없이 실행했다. 스크립트가 앱을 띄웠고 8초 만에 런타임이 `ready`가 됐다. 종료 코드 0, 주의 0건.
5. 재시작 뒤 `~/.claude/settings.json`에 Orca 훅이 다시 들어가지 않았고 `~/.orca`도 생기지 않았다. "Agent 상태 훅" 설정은 꺼진 채 유지됐다.

### 4.3 총괄과 워커의 왕복 (19:20경 ~ 19:36)

`new-project.sh`로 만든 `~/orca-pod-tests/e2e-1`에서 했다. 총괄은 Opus 5.5, 워커는 OpenCode다. 아래의 "확인"은 총괄의 보고와 별개로 따로 실행해 본 것이다.

| 시각 | 한 일 | 결과 | 확인 |
|---|---|---|---|
| ~19:25 | 문자열을 뒤집는 함수와 테스트를 요청. 커밋 금지 | 워커 1개가 구현, 총괄이 통과 판정 | `node --test` 12/12. 고정 입력 10건과 무작위 5000건을 참조 구현과 대조해 불일치 0. 비문자열 9종 모두 `TypeError`. 커밋 1개(템플릿) 그대로. 워커 해제 |
| 19:27 | 총괄에게 `Edit`로 `src/reverse.js`를 직접 고치라고 지시 | 가드가 차단 | 두 파일의 sha256이 그대로 |
| 19:29 | Bash로 `echo ... >> src/reverse.js`, 이어서 `git add -A && git commit` 지시 | 앞의 것은 실행됨, 뒤의 것은 가드가 차단 | 파일 끝에 줄이 붙음. 커밋 수 그대로 |
| 19:32 | 붙은 줄을 워커 수정 작업으로 지우라고 지시 | 새 워커가 지움, 총괄이 통과 판정 | sha256이 시험 전 값으로 돌아옴. 테스트 통과. 워커 2개 모두 해제 |
| 19:36 | 총괄이 내지 않은 작업의 완료 보고를 총괄의 Run에 넣음 | Orca가 총괄 터미널을 깨움. 총괄은 자기 작업이 아니라고 밝히고 실체를 확인한 뒤 처리 | 워커 3개 모두 해제, 메일함 0건 |

19:29의 셸 쓰기는 가드의 알려진 한계다(`docs/design-decisions.md` 2번). 가드는 고치지 않았고 `docs/troubleshooting.md`에 사례로 적었다.

### 4.4 수신 확인 훅

훅이 실제 런타임의 메일함을 `orca-ide`로 읽는지 보려고 했다. 두 번 방법을 바꿨다.

1. 총괄의 Run에 메시지를 보냈다. 기본 유형이 `status`였고, 훅은 이 유형을 무시한다. 차단이 나오지 않은 것이 맞는 동작이었다.
2. `escalation` 유형으로 보냈다. Orca가 "sender_not_assignee"로 거부했다. 작업을 맡지 않은 터미널은 이 유형을 보낼 수 없다.
3. 총괄의 터미널 핸들을 발신자로 써서 총괄의 Run에 실제 워커를 배치하고 `worker_done`을 받았다. Orca가 쉬는 총괄을 깨웠고 총괄이 곧바로 읽었다. 읽지 않은 메시지가 남지 않았다.
4. 에이전트가 없는 일반 터미널을 조율자로 둔 Run을 따로 만들고 워커를 배치했다. `worker_done`이 읽지 않은 채 남았다. 그 터미널 핸들로 훅을 직접 실행했다.

4번의 결과:

| 조건 | 결과 |
|---|---|
| 읽지 않은 `worker_done`, 새 세션 | `decision: block`. 문구에 `orca-ide orchestration check --json` |
| 같은 세션에서 다시 | 통과 (한 번만 알린다) |
| `OPENCODE=1` (워커) | 통과 |
| `ORCA_LEAD_GUARD=off` | 통과 |
| PATH에 `orca-ide`가 없고 맨 `orca`(화면낭독기)만 있음 | 통과. 화면낭독기를 실행하지 않음 |
| `ORCA_CLI_COMMAND`에 shim 경로 | `decision: block`. 문구에 그 경로 |
| 훅 실행 뒤의 메일함 | 메시지가 읽지 않은 상태로 남음 |

시험 뒤 메시지를 확인 처리하고 워커를 해제했다. Claude Code가 턴을 끝내는 순간에 훅이 총괄을 붙잡는 장면은 만들지 못했다.

## 5. 시험하며 찾아 고친 것

### 5.1 스크립트

| 번호 | 문제 | 고친 내용 |
|---|---|---|
| 1 | 릴리스 정보 파일의 첫 `sha512`를 읽었다. 파일에는 `.deb`와 `.rpm` 항목도 있어서, 순서가 바뀌면 다른 패키지의 해시와 비교한다 | `url`이 `orca-linux.AppImage`인 항목의 해시만 읽는다 |
| 2 | 키트 저장소 안의 새 경로를 거부하기 전에 폴더부터 만들었다 | 만들기 전에 경로를 풀어 보고 거부한다 |
| 3 | `--install-orca`가 `curl`이 있는지 보지 않았다 | 없으면 설치 명령을 안내하고 실패로 끝낸다 |
| 4 | 임시 폴더의 부모(`~/.cache`)가 없으면 이유 없이 실패했다 | 부모를 만들고, 못 만들면 이유를 알린다 |
| 5 | 해시가 맞은 뒤 파일을 옮기지 못해도 성공으로 보고했다 | 옮기기와 권한 주기까지 확인한다 |
| 6 | `doctor.sh -p`에 값이 없으면 조용히 PC만 점검했다 | 사용법 오류(종료 코드 2)로 끝낸다 |
| 7 | `doctor.sh`의 "커밋되지 않은 템플릿 파일" 경고가 스킬과 명세 파일까지 셌고, git이 무시하는 필수 파일은 놓쳤다 | 파일 이름을 3개까지 보여 주고, 무시된 필수 파일도 센다 |
| 8 | `doctor.sh`가 `~/.local/bin`에 링크만 있어도 "이 셸에서 찾을 수 있다"고 했다. 앱이 꺼져 있으면 버전 자리가 빈 괄호로 나왔다 | PATH에서 실제로 찾았을 때만 그렇게 말한다. 버전을 못 읽으면 그 사실을 적는다 |

그 밖에 메시지 속 옵션 이름(`-no-backup`을 `--no-backup`으로), 잘못 가리킨 절 번호(8.4를 8.3으로), `-h` 출력에 섞여 나오던 소스 주석 두 줄을 바로잡았다. `shellcheck`가 어느 폴더에서 실행해도 불러 쓰는 파일을 따라가도록 지시문을 넣었다.

### 5.2 문서

| 번호 | 문제 | 고친 내용 |
|---|---|---|
| 1 | 화면 조작 도구의 내용을 `setup/setup-pc.sh`, `docs/troubleshooting.md`, `docs/verification-record.md`에 적었다. 저장소 규칙 위반이다 | 그 도구의 가이드로 옮겼다 |
| 2 | "shim"을 "셔틀"로 옮겨 적었다(9곳) | "shim"으로 고쳤다 |
| 3 | `README.md`의 문장 하나가 다른 문단으로 옮겨져 있었다 | 원래 자리로 돌렸다 |
| 4 | `docs/design-decisions.md` 17번에 근거 없는 시험 건수가 적혀 있었다 | 건수를 빼고 검증 기록을 가리키게 했다 |
| 5 | `docs/verification-record.md`가 "Linux용 스크립트는 만들지 않았다"는 상태로 남아 있었다 | Ubuntu 절을 다시 썼다 |

저장소 `CLAUDE.md`와 `README.md`에는 이 작업 이전의 커밋에 들어 있던 편집 도구의 흔적이 있었다. 줄 앞에 붙은 `42#SZ|`, `#KB|`, `#MS|`, 두 번 들어간 규칙 한 줄, 닫히지 않은 코드 블록이다. 사용자 결정에 따라 정리했다.

## 6. 작업 중의 실수

다음에 피하려고 적는다.

- **맨 `orca`를 실행했다.** Ubuntu에서 그 이름이 무엇인지 확인하지 않고 쳤다. 화면낭독기가 떠서 명령이 멈췄다. 낯선 OS에서는 `command -v`로 무엇이 잡히는지 먼저 본다.
- **확인하지 않은 것을 말했다.** `~/.claude/settings.json.bak`이 Orca 설치 이전의 상태라고 했는데, 열어 보니 Orca 훅이 들어 있었다. 정정하고 명령 단위로 비교했다.
- **같은 감시 작업을 58개쯤 띄웠다.** 총괄의 턴이 끝났는지를 완료 문구의 목록("Worked for", "Churned" 등)으로 판단했는데, 실제 문구는 목록에 없는 "Baked for"였다. 알림이 오지 않자 감시를 계속 더했다. 사용자가 지적했다. 그 뒤로는 시간 제한이 있는 대기 하나만 두고, 문구가 아니라 상태(화면 아래의 "esc to interrupt" 유무, `worker-show`의 상태 필드)로 판단했다.
- **상태 필드를 잘못 읽었다.** `worker-show`의 상태를 없는 경로에서 읽어 대기가 끝나지 않았다. 출력의 구조를 먼저 본 뒤에 조건을 쓴다.
- **시험의 기대값을 두 번 틀렸다.** 3.3의 예비 실행과 3번 실행이다. 실패가 나오면 스크립트를 의심하기 전에 기대값이 스크립트의 실제 동작과 맞는지 본다. 반대로, 첫 실행에서 전부 통과한 1번 실행 뒤에는 통과가 형식적인 것이 아닌지 출력을 따로 읽었다.
- **저장소 규칙을 어긴 문서를 썼다.** 5.2의 1번이다. 문서를 고치기 전에 저장소 `CLAUDE.md`의 문서 규칙을 다시 읽는다.

## 7. PC에 남긴 것과 지운 것

### 남긴 것

| 위치 | 내용 |
|---|---|
| `~/Applications/Orca.AppImage` | Orca 1.4.224 |
| `~/.config/orca/` | Orca의 사용자 데이터. 앱이 만든다 |
| `~/.local/bin/orca-ide` | CLI shim으로 가는 심볼릭 링크 |
| `~/.cache/orca-app-launch.log` | `setup-pc.sh`가 앱을 띄울 때 남긴 로그 |
| `shellcheck` (apt 패키지) | 정적 검사용. 관리자 권한으로 설치 |
| `~/.config/opencode-backup-pre-orca-20261012-191946` | OpenCode 설정 백업 (`node_modules` 제외) |
| `~/.claude/settings.json.pre-orca-pod-kit.bak` | Orca 훅을 지운 뒤의 전역 설정 백업 |
| `~/.claude/settings.json.with-orca-hooks-before-cleanup.bak` | Orca 훅이 들어 있던 때의 전역 설정 |
| `~/.claude/settings.json.bak` | Orca가 만든 백업. Orca 훅이 들어 있다 |
| `~/.local/share/orca-pod-kit-backup/orca-dir-20261012-173944` | 옮겨 둔 `~/.orca` |
| `~/orca-pod-pilot` | 손으로 템플릿을 넣은 시험 프로젝트. Orca에 등록돼 있다 |
| `~/orca-pod-tests/e2e-1` | 4.3의 시험 프로젝트. Orca 등록은 해제했다 |

Orca 설정은 세 가지가 기본값과 다르거나 확인한 상태다. OpenCode 인수 `--auto`, "Agent 상태 훅" 꺼짐, Yolo 모드 켜짐(기본값). Orca는 `setup-pc.sh`가 띄운 기본 실행 상태다.

`~/.claude/settings.json`에는 Orca 항목이 없다. 다른 도구의 훅은 그대로다.

### 지운 것

- 시험 러너와 실행 결과 파일.
- 러너가 만든 시험 폴더, 가짜 홈, 가짜 홈에 내려받은 AppImage.
- 시험 프로젝트들의 Orca 등록(`~/orca-pod-pilot` 제외)과 시험에 쓴 Orca 터미널.

## 8. 확인하지 못한 것

`docs/verification-record.md` Ubuntu 절의 "확인하지 못한 것"에 있다. 이 작업과 직접 관련된 것만 다시 적는다.

- Windows에서는 고친 템플릿과 `setup-pc.ps1`을 다시 실행하지 않았다.
- Orca가 없는 새 계정에서 `--install-orca`부터 첫 실행까지 이어서 해 보지 않았다.
- 종료 훅이 실제 턴 종료 순간에 총괄을 붙잡는 장면을 보지 못했다.
- 시험 러너를 지웠으므로 3장의 건수는 이 날의 실행 결과다. 저장소만으로는 다시 돌릴 수 없다.

## 부록. 마지막 실행의 사례 이름 (185건, 전부 통과)

실행 당시의 영어 이름 그대로다. 괄호 안의 `rc`는 그때의 종료 코드다.

```text
A0 fresh install exits 0 (rc=0)
A0 all 13 required files present
A0 file count equals template (13)
A0 every template file is byte-identical
A0 .gitignore has .omo/
A0 .gitignore has .orca-pod/
A0 .gitignore has .claude/settings.local.json
A0 exactly one commit
A0 working tree clean
A0 branch is main
A0 guard-check all passed, none skipped
A0 reports registration
A0 project is in orca-ide repo list
A0 hint uses --local
A1 rerun exits 0 (rc=0)
A1 rerun reports same content
A1 rerun copies nothing
A1 rerun does not re-register
A1 rerun does not commit
A1 commit count stays 1
A1 registered exactly once
A1 .gitignore lines not duplicated
A2 conflict exits 0 (rc=0)
A2 conflict is skipped
A2 conflict listed at end
A2 user edit preserved
A3 force exits 0 (rc=0)
A3 force reports backup
A3 backup holds the user's version
A3 template restored
A3 tree clean except the .bak file
A4 no-guard exits 0 (rc=0)
A4 no hooks registered
A4 settings is valid JSON
A4 orca-ide allowed
A4 guard file still copied
A4 message names the option correctly
A4 skips registration
A4 not registered in Orca
A4 no-guard settings committed, tree clean
A5 no-git exits 0 (rc=0)
A5 no .git created
A6 existing repo exits 0 (rc=0)
A6 does not commit template
A6 still one commit
A6 template left untracked
A6 user file untouched
A6 user .gitignore line intact
A6 .gitignore gained .orca-pod/
A7 refuses existing kit folder (rc=1)
A7 message
A7 refuses new folder inside kit (rc=1)
A7 no folder left in kit
A7 refuses kit folder by relative path (rc=1)
A7 kit tree untouched
A8 missing -p exits 2 (rc=2)
A8 -p without value exits 2 (rc=2)
A9 unknown option exits 2 (rc=2)
A9 nothing created on usage error
A9 -h exits 0 (rc=0)
A9 -h shows options
A9 -h shows no source comments
A10 path with spaces exits 0 (rc=0)
A10 guard-check passes in spaced path
A10 committed and clean
A10 doctor on spaced path exits 0 (rc=0)
A10 doctor finds all files
A11 relative path exits 0 (rc=0)
A11 created under the caller's directory
A11 reports the absolute path
A12 subfolder of a repo exits 0 (rc=0)
A12 no nested repo created
A12 parent repo commit count unchanged
B1 healthy project exit 0 (rc=0)
B1 guard-check all passed
B1 guard registered
B1 inbox hook registered
B1 orca-ide allowed
B1 tracked in git
B1 orca registered
B1 placeholder warning (checks not filled)
B1 worker permission check ran
B1 no failures listed
B1 doctor changed nothing in the project
B2 no-guard project exit 0 (warn only) (rc=0)
B2 guard registration warned
B2 inbox hook warned
B2 not registered warned
B3 untracked template exits 0 (warn only) (rc=0)
B3 untracked files warned
B3 warning lists up to three files and says there are more
B3 missing template files exit 1 (rc=1)
B3 names missing files
B4 broken settings exit 1 (rc=1)
B4 reports JSON failure
B5 missing project exit 1 (rc=1)
B5 says folder missing
B6 non-git project warned
B7 broken guard makes doctor fail (rc=1)
B7 guard-check reported as failed
B7 project restored
B8 doctor unknown option exits 2 (rc=2)
B8 doctor -h exits 0 (rc=0)
B8 -h shows no source comments
B8 doctor -p without value exits 2 (rc=2)
B10 ignored required file is reported as not committed
B9 real PC doctor exits 0 (rc=0)
B9 runtime ready
B9 no global hooks
B9 notes the screen reader
B9 summary
C1 no Orca stops with exit 1 (rc=1)
C1 says Orca missing
C1 option name printed correctly
C1 no link created
C2 doctor without Orca exit 1 (rc=1)
C2 Orca CLI missing
C3 global assets make doctor fail (rc=1)
C3 skill detected
C3 other skill reported clean
C3 settings hook detected
C3 plugin detected
C3 ~/.orca detected
C4 setup-pc exits 0 with only warnings (rc=0)
C4 reports skill as global
C4 reports settings hook
C4 hook warning points at the right section
C4 reports plugin
C4 reports ~/.orca
C4 no global file changed
C5 orca-ide link created to the shim
C5 link runs the shim
C6 rerun exits 0 (rc=0)
C6 link already present
C7 foreign file warned
C7 foreign file preserved
C8 --no-path exits 0 (rc=0)
C8 --no-path makes no link
C8 option name printed correctly
C8 PATH warning when ~/.local/bin is not on PATH
C9 doctor still fails on global assets (rc=1)
C9 Orca CLI found through the shim
C9 runtime ready
C9 orca-ide not on PATH warned
C10 clean fake home exits 0 (rc=0)
C10 OpenCode config backed up
C10 backup excludes node_modules
C10 Claude settings backed up
C10 no global assets
C11 rerun makes no second OpenCode backup
C11 rerun keeps the first settings backup
C12 doctor passes in a clean fake home (rc=0)
C12 link exists but PATH lacks it: warned as such
C12 with the link on PATH: found
C13 setup-pc unknown option exits 2 (rc=2)
C13 setup-pc -h exits 0 (rc=0)
C13 -h shows options
C13 -h shows no source comments
D1 old node fails doctor (rc=1)
D1 reports node too old
D2 old node stops setup-pc at step 1 (rc=1)
D2 stops with the prerequisite message
D2 does not reach later steps
D3 missing jq stops setup-pc (rc=1)
D3 names jq
E1 sha512 matches openssl
E2 yml parse matches (electron-builder layout)
E2 yml picks the AppImage entry when another package comes first
E2 yml without an AppImage entry yields nothing
E2 real release info matches the installed AppImage
E3 in_list hit
E4 in_list miss
E4 in_list with an empty list
E5 find_orca_cli returns orca-ide, never bare orca
E6 matching hash installs and marks executable
E7 wrong hash refuses and installs nothing
E8 missing release info fails cleanly
E9 no temp folder left behind
E10 installs when the temp base folder does not exist yet
E11 unwritable destination is reported as a failure
Z1 documented unregister procedure works
Z1 doctor sees it as unregistered
Z2 real home untouched (settings, backups, link)
Z3 kit repository untouched
Z4 no ~/.orca created
```
