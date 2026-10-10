# Orca Pod Kit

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
| Node.js | 18 이상. 편집 가드와 Orca 스킬 설치에 쓴다 |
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

# 4. 점검
powershell -ExecutionPolicy Bypass -File setup\doctor.ps1 -Project C:\work\my-app
```

그다음 Orca에서 그 프로젝트의 터미널을 열고 `claude`를 실행해 평소처럼 요청하면 된다. 총괄이 계획을 세우고 OpenCode 워커를 새 탭에 띄운다.

### 직접 해야 하는 설정

Orca의 설정은 스크립트로 바꿀 수 없어서 화면에서 한 번 해야 한다.

1. Orca 왼쪽 아래 톱니바퀴(설정) → **에이전트**로 간다.
2. "설치됨" 목록의 **OpenCode** 행 오른쪽 화살표를 눌러 펼친다.
3. **인수** 칸에 `--auto`를 입력한다. 행의 실행 명령이 `opencode --auto`로 바뀌면 된 것이다.

이 설정이 없으면 워커가 셸 명령의 권한 질문에서 멈춘다. 워커 화면의 질문에는 총괄이 답할 수 없다.

## 저장소 구성

| 위치 | 내용 |
|---|---|
| `setup/setup-pc.ps1` | PC 설정. 준비물 확인, Orca 설치, 백업, PATH, Orca 스킬 설치 |
| `setup/new-project.ps1` | 프로젝트에 템플릿을 넣고 Orca에 등록 |
| `setup/doctor.ps1` | PC와 프로젝트 점검. 아무것도 바꾸지 않는다 |
| `template/` | 프로젝트에 들어가는 파일. 아래 표 참고 |
| `docs/setup-guide.md` | 설치 단계별 설명, 이 PC에서 바뀌는 것, 되돌리는 방법 |
| `docs/how-it-works.md` | 역할, 작업 흐름, 검증과 판정 방식 |
| `docs/troubleshooting.md` | 겪었던 문제와 해결 방법 |
| `docs/design-decisions.md` | 이렇게 만든 이유 |
| `docs/verification-record.md` | 실제로 확인한 것과 확인하지 못한 것 |
| `docs/cua-driver-guide.md` | 선택 구성요소: 화면 조작 도구 Cua Driver |
| `examples/pilot-slugify/` | 작업 명세, 워커 결과물, 장부 기록의 실제 예시 |

### 프로젝트에 들어가는 파일 (`template/`)

| 파일 | 읽는 쪽 | 역할 |
|---|---|---|
| `CLAUDE.md` | Claude Code | 총괄의 역할, 금지 사항, 승인 지점, 보고 형식 |
| `docs/lead/playbook.md` | Claude Code | 작업 나누기, 워커 운영, 검증 단계, 수정 루프, 통과 조건 |
| `docs/lead/task-spec-template.md` | Claude Code | 워커에게 주는 작업 명세 양식 |
| `docs/lead/ledger.md`, `plan.md`, `decisions.md`, `project-checks.md` | Claude Code | 장부, 계획, 결정 기록, 검사 명령 |
| `AGENTS.md` | OpenCode | 워커의 작업 규칙과 보고 방법 |
| `opencode.json` | OpenCode | 워커 권한. 묻지 않고 허용하거나 거부한다 |
| `.claude/settings.json` | Claude Code | 편집 가드 등록과 읽기 명령 허용 |
| `.claude/hooks/lead-edit-guard.mjs` | Claude Code | 편집 가드. 총괄이 `docs/lead/` 밖을 고치거나 git 상태를 바꾸면 막는다 |
| `.claude/hooks/guard-check.mjs` | 사람 | 가드 자체 점검 |

템플릿을 넣은 뒤 프로젝트마다 채울 곳은 두 군데다. `CLAUDE.md`의 "프로젝트" 절과 `docs/lead/project-checks.md`의 검사 명령이다.

## 알아 둘 점

- **이 PC의 다른 프로젝트에도 닿는 변경이 있다.** Orca는 처음 실행될 때 Claude Code 전역 설정에 상태 훅을, OpenCode 설정 폴더에 상태 플러그인을 넣는다. 설치 스크립트는 Claude Code에 Orca 스킬 두 개를 전역으로 설치한다. Orca 밖에서는 아무 일도 하지 않지만 실행은 된다. 내용과 끄는 방법은 `docs/setup-guide.md` 5장에 있다.
- **`--auto`는 Orca가 띄우는 모든 OpenCode에 적용된다.** 명시적으로 거부되지 않은 권한이 묻지 않고 승인된다. 템플릿의 `opencode.json`이 위험한 명령을 거부해 두지만, 템플릿을 넣지 않은 프로젝트에서 Orca로 OpenCode를 띄우면 거부 규칙 없이 실행된다.
- **편집 가드는 실수를 막는 장치이지 보안 장치가 아니다.** 편집 도구와 git 변경 명령을 막지만 셸 명령으로 파일을 쓰는 것까지 막지는 못한다.
- **오케스트레이션 명령은 Orca 터미널 안에서만 동작한다.** 총괄 Claude Code는 Orca 앱의 터미널에서 실행해야 워커를 띄울 수 있다.
- **검증 범위.** 이 키트는 PC 한 대에서 만들고 확인했다. 확인한 버전과 확인하지 못한 항목은 `docs/verification-record.md`에 있다.

## 문제가 생기면

`setup\doctor.ps1`을 먼저 실행하고, `docs/troubleshooting.md`에서 증상을 찾는다.
