# Orca Pod Kit 저장소 작업 안내 (Claude Code)

이 저장소는 **Orca Pod Kit**의 소스다. Claude Code와 OpenCode가 이미 설치된 Windows PC나 Ubuntu PC에, Claude Code가 총괄하고 OpenCode가 실행하는 Orca 작업 환경을 설치해 주는 키트다.
이 저장소를 내려받은 사람은 `README.md`와 `setup/`의 스크립트만으로 모든 설정을 끝낼 수 있어야 한다. 그것이 이 저장소의 완료 기준이다.

## 이 문서와 `template/CLAUDE.md`는 다르다

- **이 문서:** 키트 저장소를 고치는 Claude Code 세션을 위한 안내다.
- **`template/CLAUDE.md`:** 키트가 다른 프로젝트에 넣어 주는 총괄 역할 문서다. 그 문서의 "제품 코드를 직접 고치지 않는다"는 규칙은 템플릿을 넣은 프로젝트에 적용되고, **이 저장소에는 적용되지 않는다.**

이 저장소에는 편집 가드를 걸지 않는다. 여기서는 Claude Code가 모든 파일을 직접 만들고 고친다. 루트에 `.claude/settings.json`으로 가드를 등록하지 않는다. 키트를 고칠 수 없게 된다.

## 저장소 구성

| 위치 | 내용 | 고칠 때 |
|---|---|---|
| `README.md` | 처음 보는 사람을 위한 개요와 빠른 시작 | 설치 순서나 스크립트 인자가 바뀌면 함께 고친다 |
| `setup/*.ps1` | Windows용 PC 설정, 템플릿 적용, 점검 스크립트 | 아래 "스크립트 규칙" |
| `setup/*.sh` | Ubuntu(Linux)용 같은 스크립트. `common.sh`는 나머지 셋이 불러 쓴다 | 아래 "스크립트 규칙". `.ps1`과 단계, 메시지, 종료 코드를 맞춘다 |
| `template/` | 프로젝트에 들어가는 파일 전부 | 아래 "템플릿 규칙" |
| `docs/setup-guide.md` | 단계별 설치 설명, PC에서 바뀌는 것, 되돌리기 | 스크립트가 하는 일이 바뀌면 함께 고친다 |
| `docs/how-it-works.md` | 역할과 작업 흐름 요약 | 플레이북이 바뀌면 맞춘다 |
| `docs/troubleshooting.md` | 겪은 문제와 해결 | 새 문제를 겪으면 추가한다 |
| `docs/design-decisions.md` | 이렇게 만든 이유 | 설계를 바꾸면 결정을 추가한다 |
| `docs/verification-record.md` | 확인한 것과 확인하지 못한 것 | 무엇을 새로 확인했거나 고쳤으면 갱신한다 |
| `docs/incident-*.md` | 사고 기록. 과정, 원인, 조치, 재시험 | 기록이므로 사실 관계를 고치지 않는다. 조치의 상태가 바뀌면 그 부분만 갱신한다 |
| `docs/research/` | 사고 해결책을 찾으려고 한 웹 조사의 보고서와 원본 노트 | 기록이므로 내용을 고치지 않는다. 원본 노트는 인용을 보존하려고 영어로 남긴 것이다 |
| `docs/worklog-*.md` | 작업 기록. 한 일, 시험 사례와 결과, 고친 결함, PC에 남긴 것 | 기록이므로 내용을 고치지 않는다 |
| `docs/cua-driver-guide.md` | 이 저장소 작업용 선택 도구 Cua Driver의 상세 가이드. 템플릿과 무관하다 | 요약인 `README.md`의 "Cua Driver" 절과 맞춘다 |
| `examples/pilot-slugify/` | 명세, 결과물, 장부 기록의 실제 예시 | 기록이므로 내용을 고치지 않는다 |

## 템플릿 규칙

`template/` 아래 파일은 다른 PC의 다른 프로젝트에서 그대로 쓰인다.

- **PC에 묶인 값을 넣지 않는다.** 사용자 이름, 절대 경로, 이 저장소가 놓인 폴더 이름을 쓰지 않는다. 경로가 필요하면 `$CLAUDE_PROJECT_DIR`, `%LOCALAPPDATA%`, `$LOCALAPPDATA`처럼 그 PC에서 풀리는 이름을 쓴다.
- **두 독자를 구분한다.** `CLAUDE.md`와 `docs/lead/`는 총괄(Claude Code)이, `AGENTS.md`와 `opencode.json`은 워커(OpenCode)가 읽는다.
- **`CLAUDE.md`의 "적용 범위" 문단을 맨 위에 둔다.** 워커로 뜬 Claude Code가 총괄 역할을 맡지 않게 하는 문단이다.
- **워커 권한에 `ask`를 쓰지 않는다.** 워커 화면의 질문에는 아무도 답하지 못한다. 허용하거나 거부한다.
- **가드를 고치면 점검을 함께 고친다.** `lead-edit-guard.mjs`를 바꾸면 `guard-check.mjs`에 사례를 추가하고 통과를 확인한다.
- **가드와 훅이 워커를 가리는 기준을 바꾸지 않는다.** 워커(OpenCode)인지는 훅 입력의 `hook_source`와 환경변수 `OPENCODE`로만 가린다. Orca가 모든 터미널에 넣는 `ORCA_`로 시작하는 변수를 기준으로 쓰지 않는다. 그렇게 했다가 Orca 안의 총괄에게 가드가 걸리지 않은 적이 있다.
- **워커의 결과는 파일로 받는 구조를 유지한다.** 워커 규칙이나 명세 양식에 "결과를 완료 보고 본문에 담는다"는 길을 다시 만들지 않는다.
- **Cua Driver를 템플릿에 넣지 않는다.** Cua Driver는 이 저장소에서 작업할 때 선택적으로 쓰는 도구이고 템플릿과 무관하다. `template/`, `setup/`, 그리고 템플릿의 설치와 운영을 다루는 문서(`docs/setup-guide.md`, `docs/how-it-works.md`, `docs/troubleshooting.md`, `docs/design-decisions.md`, `docs/verification-record.md`)에 적지 않는다. `README.md`의 "Cua Driver" 절과 `docs/cua-driver-guide.md`에만 적는다.
- **Orca 스킬/훅/플러그인을 템플릿에 넣지 않는다.** `template/` 아래의 어떤 파일에도 Orca가 사용자 전역에 두는 스킬, 훅, 플러그인을 등록하는 코드를 넣지 않는다. Orca 자산은 프로젝트마다 그 프로젝트 폴더 안에서 `orca skills install ... --local`로 그 프로젝트 한정으로 둔다. `--local`이 없으면 전역에 설치된다. 끄는 방법은 `docs/setup-guide.md` 7장.
- **키트가 PC에 두는 모든 자산은 사용자 전역이 아니라 그 프로젝트 한정으로 둔다.** 정책: 템플릿이 제공하는 스킬, 플러그인, 훅, 디렉터리는 이미 생성된 프로젝트에 필요할 때마다 그 프로젝트 한정으로 설치·적용한다. 사용자 전역(`%USERPROFILE%\.claude\skills`, `%USERPROFILE%\.config\opencode\plugins`, `%USERPROFILE%\.orca` 등. Linux에서는 `~/.claude/skills`, `~/.config/opencode/plugins`, `~/.orca`)에 두지 않는다. 키트가 자동으로 추가하는 경로가 아니어야 한다. 누군가가 템플릿에 새 자산을 더하고 싶다면 그 자산도 이 규칙을 따라야 한다 — 즉 그 프로젝트의 Orca 터미널이나 그 프로젝트 폴더 안의 스크립트로 설치되도록 한다.
- **사용자가 수락하기 전에는 다른 프로젝트에 템플릿을 넣지 않는다.** 전역에 설치되지 않고 다른 프로젝트에 설치되지 않는 것은 의도한 동작이다. 스크립트는 사용자가 지정한 프로젝트 폴더에만 쓴다. 이 저장소에서 작업하는 세션도 같다. 시험은 새로 만든 시험 폴더에서만 하고, 사용자의 다른 프로젝트에 템플릿을 넣거나 그 프로젝트의 설정을 바꾸지 않는다.
- **Linux의 CLI 이름을 지킨다.** 템플릿 문서의 명령 예시는 `orca`로 적는다. Linux에서 그 이름은 `orca-ide`다(`template/CLAUDE.md` 7번). Ubuntu의 맨 `orca`는 GNOME 화면낭독기이므로, 훅이 CLI를 부를 때 Linux에서는 `orca`를 후보에 넣지 않는다.
- **파일을 추가하거나 빼면 네 곳을 맞춘다.** `setup/doctor.ps1`과 `setup/doctor.sh`의 필수 파일 목록, `README.md`의 표, `docs/setup-guide.md`.

## 스크립트 규칙

### 공통

- **두 벌을 함께 고친다.** `setup/*.ps1`과 `setup/*.sh`는 같은 단계, 같은 메시지 형식(`[확인]`, `[주의]`, `[실패]`, `[참고]`), 같은 정책을 따른다. 한쪽의 단계나 정책을 바꾸면 다른 쪽도 맞춘다. 다른 OS에서 실행해 보지 못했으면 `docs/verification-record.md`에 그렇게 적는다.
- **다시 실행해도 안전해야 한다.** 이미 된 단계는 건너뛴다. 사용자의 기존 파일은 덮어쓰지 않는다.
- **Orca 스킬/훅/플러그인을 사용자 전역에 자동으로 설치하지 않는다.** `setup-pc.ps1`이나 `setup-pc.sh`가 `~/.claude/skills`, `~/.claude/settings.json`, `~/.config/opencode/plugins`, `~/.orca`에 Orca 자산을 추가하는 일을 하면 정책 위반이다. 스크립트는 그 자원이 *남아 있지 않은지* 검사만 한다. `doctor.ps1`과 `doctor.sh`는 그 자원이 남아 있으면 [실패]로 보고한다. 정리 절차는 `docs/setup-guide.md` 5장.
- **PC 전체에 닿는 변경을 추가하면 문서에 적는다.** `docs/setup-guide.md` 5장의 표에 넣는다. Linux 스크립트의 변경은 8.5의 표에도 넣는다.

### PowerShell (`setup/*.ps1`)

- **Windows PowerShell 5.1에서 동작해야 한다.** `&&`, 삼항 연산자, `??`를 쓰지 않는다.
- **파일은 BOM 있는 UTF-8, 줄바꿈은 CRLF로 저장한다.** BOM이 없으면 5.1이 한글을 깨뜨린다. Write 도구는 BOM을 붙이지 않으므로 새 스크립트를 만들면 아래 명령으로 붙인다.

  ```bash
  node -e "const fs=require('fs');for(const f of fs.readdirSync('setup').filter(x=>x.endsWith('.ps1'))){const p='setup/'+f;let t=fs.readFileSync(p,'utf8');if(t.charCodeAt(0)!==0xFEFF)t='﻿'+t;fs.writeFileSync(p,t.replace(/\r?\n/g,'\r\n'))}"
  ```

- **BOM 없는 파일을 읽을 때는 `-Encoding UTF8`을 준다.** 5.1의 `Get-Content`는 기본값이 시스템 코드 페이지다.
- **변수 이름이 매개변수와 겹치지 않게 한다.** PowerShell 변수는 대소문자를 가리지 않는다. `-NoGuard` 스위치가 있는 스크립트에서 `$noGuard`에 문자열을 넣으면 오류가 난다.
- **외부 명령의 오류 출력은 `2>$null`로 버린다.** 5.1에서 `2>&1`은 외부 명령의 오류 출력을 예외로 바꾼다. 성공 여부는 `$LASTEXITCODE`로 본다.

### bash (`setup/*.sh`)

- **bash로 쓴다.** 첫 줄은 `#!/usr/bin/env bash`, 그다음에 `set -u`를 둔다. `sh`로 돌리지 않는다. Ubuntu 24.04의 bash 5.2에서 확인했다.
- **줄바꿈은 LF, BOM은 붙이지 않는다.** 실행 권한을 준다(`chmod +x`). `.gitattributes`가 `*.sh`를 LF로 고정한다.
- **`shellcheck -x setup/*.sh`가 지적 없이 통과해야 한다.** 끄는 지시문을 쓸 때는 이유를 주석으로 적는다.
- **`sudo`를 쓰지 않는다.** 관리자 권한이 필요한 준비물은 설치하지 않고 명령만 안내한다.
- **맨 `orca`를 실행하거나 찾지 않는다.** Ubuntu에서는 GNOME 화면낭독기가 뜨고 명령이 멈춘다. `orca-ide`와 CLI shim 경로(`~/.config/orca/linux-orca-cli-shim/orca`)만 쓴다.
- **Orca가 꺼져 있어도 멈추지 않는다.** 앱이 꺼지면 CLI shim은 남아 있어도 모든 명령이 실패한다. CLI가 있는지와 런타임이 응답하는지를 따로 보고, 외부 명령에는 `timeout`을 건다.
- **경로는 항상 따옴표로 감싼다.** 공백과 한글이 든 경로에서도 동작해야 한다.
- **내려받은 파일은 해시가 맞을 때만 설치한다.** 릴리스 정보 파일에는 여러 패키지가 있으므로 설치하려는 파일의 항목을 골라 읽는다.
- **종료 코드를 지킨다.** `[실패]`가 있으면 1, 옵션을 잘못 주면 2, `[주의]`만 있으면 0이다. 결과는 `common.sh`의 `result`로 출력한다.

## 고친 뒤 확인

```powershell
# 스크립트가 5.1에서 구문 오류 없이 읽히는지
powershell -NoProfile -Command "foreach($f in Get-ChildItem setup\*.ps1){$e=$null;[void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$null,[ref]$e);'{0}: {1}' -f $f.Name,$e.Count}"

# 가드 점검 (키트 저장소 안에서는 2건을 건너뛴다)
node template\.claude\hooks\guard-check.mjs

# PC 점검
powershell -ExecutionPolicy Bypass -File setup\doctor.ps1

# 템플릿을 시험 폴더에 넣어 보고 점검한 뒤 지운다. 키트 저장소 밖의 폴더를 쓴다.
powershell -ExecutionPolicy Bypass -File setup\new-project.ps1 -Path <시험 폴더> -NoRegister
powershell -ExecutionPolicy Bypass -File setup\doctor.ps1 -Project <시험 폴더>
```

Ubuntu에서는 아래를 실행한다.

```bash
# 정적 검사와 구문
shellcheck -x setup/*.sh
for f in setup/*.sh; do bash -n "$f"; done

# 가드 점검 (키트 저장소 안에서는 2건을 건너뛴다)
node template/.claude/hooks/guard-check.mjs

# PC 점검
setup/doctor.sh

# 템플릿을 시험 폴더에 넣어 보고 점검한 뒤 지운다. 키트 저장소 밖의 폴더를 쓴다.
setup/new-project.sh -p <시험 폴더> --no-register
setup/doctor.sh -p <시험 폴더>
```

워커가 실제로 도는지까지 보려면 시험 폴더를 Orca에 등록하고 Orca 터미널에서 작은 작업을 맡긴다. 끝나면 `orca project setups --json`으로 찾은 ID를 `orca project setup-delete --setup <id>`에 넘겨 등록을 지운다. Linux에서는 `orca` 자리에 `orca-ide`를 쓴다.

시스템 임시 폴더 아래에서는 가드 점검이 동작하지 않는다. 가드가 임시 폴더 쓰기를 허용하기 때문이다.

## 문서 규칙

- **확인한 것과 확인하지 못한 것을 구분해 쓴다.** 해 보지 않은 것을 된다고 쓰지 않는다. `docs/verification-record.md`가 기준이다.
- **이 저장소가 놓인 폴더 이름이나 만든 사람의 계정 이름을 문서에 쓰지 않는다.** 프로젝트 이름은 Orca Pod Kit, 저장소 폴더 이름의 예시는 `orca-pod-kit`이다.
- **문서는 한국어로 쓴다.** 명령, 파일 이름, 도구 이름은 원문 그대로 둔다.

## 커밋

커밋과 push는 사용자가 요청했을 때만 한다. `conversation-backup-*.md`와 `.omo/`는 커밋하지 않는다(`.gitignore`에 들어 있다).