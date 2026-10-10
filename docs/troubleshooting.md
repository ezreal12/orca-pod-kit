# 문제 해결

키트를 만들면서 실제로 겪은 문제와 해결 방법이다. 먼저 `setup\doctor.ps1 -Project <프로젝트 폴더>`를 실행해 본다.

## 워커가 멈춰 있다

### 워커 탭에 "Permission required"가 떠 있다

- **원인:** OpenCode가 auto 모드가 아니다. OpenCode 설정이 셸 명령이나 편집을 물어보게 되어 있으면 워커가 첫 명령이나 완료 보고 명령(`orca orchestration send ...`)에서 멈춘다.
- **해결:** Orca 설정 → 에이전트 → OpenCode → 인수에 `--auto`를 넣는다(`docs/setup-guide.md` 3.1). 이미 멈춘 워커는 설정이 적용되지 않으므로 워커 탭에서 직접 답하거나 닫고 새로 띄운다.
- **확인:** 새 워커의 프로세스가 `opencode.exe --auto`로 보인다.

### `--auto`인데도 권한 질문이 뜬다

- **원인:** Orca의 인수 설정은 Orca가 띄우는 OpenCode에만 붙는다. Orca 터미널에서 사람이 직접 `opencode`를 입력해 실행한 세션과, 설정을 바꾸기 전에 뜬 워커에는 붙지 않는다.
- **해결:** 프로세스 목록에서 그 세션이 `opencode.exe --auto`로 실행됐는지 본다. 아니면 워커를 새로 띄운다. 그래도 뜨는 경우는 키트를 만들 때 겪지 않았다.

### 워커가 완료 보고 없이 쉬고 있고, 총괄의 후속 지시를 읽지 않는다

- **원인:** 총괄이 보낸 후속 메시지는 워커의 메일함에 쌓일 뿐 쉬고 있는 워커를 깨우지 않는다.
- **해결:** 총괄에게 "워커 터미널에 직접 알려 달라"고 한다. 플레이북 4장에 절차가 있다(`orca terminal send --terminal <워커 핸들> ...`).

### 총괄이 9분씩 기다리기만 한다

- **원인:** 총괄의 대기 명령은 한 번에 9분이다. 워커가 멈춘 것을 대기 시간이 끝나야 알아챈다.
- **해결:** 총괄에게 `worker-show`로 워커 상태를 확인하라고 한다. 플레이북은 첫 대기가 비면 상태를 먼저 보게 한다.

### 워커가 편집을 못 하고 "docs/lead/ 밖" 메시지를 받는다

- **원인:** 편집 가드가 OpenCode 워커에게도 적용되고 있다. OpenCode가 Claude Code 훅을 함께 실행하는 구성(oh-my-openagent의 Claude Code 호환 기능)에서 가드가 OpenCode를 알아보지 못한 경우다.
- **해결:** 가드는 훅 입력의 `hook_source`가 `opencode-plugin`이거나 환경변수 `ORCA_OPENCODE_AGENT` 또는 `OPENCODE`가 있으면 통과시킨다. 다른 플러그인 구성이라 셋 다 없다면 `lead-edit-guard.mjs`의 `fromOpenCode` 조건에 그 구성의 표지를 추가한다.

## 총괄 쪽 문제

### `orca` 명령이 "no_active_sender_terminal" 오류를 낸다

- **원인:** 오케스트레이션 명령은 Orca 앱의 터미널 안에서만 동작한다. 일반 터미널에서 연 Claude Code에서는 워커를 띄울 수 없다.
- **해결:** Orca에서 그 프로젝트의 터미널을 열고 거기서 `claude`를 실행한다.

### `orca` 명령을 찾을 수 없다

- **원인:** PATH에 넣은 뒤 터미널을 새로 열지 않았거나, PATH에 넣지 않았다.
- **해결:** 터미널을 새로 연다. Orca 터미널 안에서는 PATH와 상관없이 잡힌다. 전체 경로는 `%LOCALAPPDATA%\Programs\orca\resources\bin\orca.exe`다.

### 편집 가드가 막지 않는다

총괄에게 루트에 파일을 만들라고 했는데 그대로 만들어지는 경우다.

1. **훅 등록 확인:** `.claude\settings.json`에 `lead-edit-guard.mjs`가 들어간 `hooks.PreToolUse` 항목이 있는지 본다.
2. **Node.js 확인:** `node --version`이 18 이상인지 본다. `node`가 없으면 훅이 오류로 끝나고, Claude Code는 그런 오류를 차단으로 취급하지 않아 편집이 통과한다.
3. **경로 변수 확인:** 등록 명령은 `node "$CLAUDE_PROJECT_DIR/.claude/hooks/lead-edit-guard.mjs"`다. Claude Code가 훅 명령을 이 변수를 풀어 주지 않는 셸로 실행하는 PC에서는 스크립트를 찾지 못한다. 그 경우 명령의 경로를 그 프로젝트의 절대 경로로 바꾼다. 예: `"C:\\Program Files\\nodejs\\node.exe" "C:\\work\\my-app\\.claude\\hooks\\lead-edit-guard.mjs"`
4. **가드를 끈 세션인지 확인:** 환경변수 `ORCA_LEAD_GUARD=off`가 설정돼 있으면 가드가 통과시킨다.

### 가드가 정당한 작업을 막는다

- **명세 문구 속 git 단어:** 가드는 따옴표와 here-string 안의 글자를 명령으로 보지 않는다. 그래도 막히면 명세를 `docs/lead/specs/` 아래 파일로 쓰고 그 내용을 넘긴다.
- **임시 파일:** 시스템 임시 폴더와 Claude Code의 프로젝트 메모리 폴더는 허용된다. 그 밖의 저장소 밖 경로는 막힌다.
- **역할 문서나 설정을 고쳐야 할 때:** 사용자가 직접 고치거나, 환경변수 `ORCA_LEAD_GUARD=off`로 Claude Code를 열어 그 세션에서 고친다.

### Claude Code 시작 때 권한 규칙 경고가 나온다

- **원인:** `permissions.allow`에 `Write(경로)` 형태의 규칙이 있다. 파일 권한 규칙은 `Edit(경로)`로 쓴다.
- **해결:** `Write(...)` 규칙을 `Edit(...)`로 바꾼다. 템플릿은 `Edit(docs/lead/**)`만 쓴다.

## 프로젝트 구성 문제

### 새 워크트리에 프로젝트 전용 OpenCode 설정이 없다

- **원인:** Orca가 만드는 워크트리에는 git에 커밋된 파일만 들어간다. 프로젝트의 `.opencode/` 폴더가 git 제외 대상이면 새 워크트리에는 그 안의 플러그인과 에이전트가 없다.
- **해결:** 기존 폴더에서 워커를 돌리거나(`--worktree current`), 저장소의 `orca.yaml`에 setup 스크립트를 두어 복사한다.

### 저장소에 `.omo/` 폴더가 생긴다

- **원인:** oh-my-openagent가 작업 상태를 저장하는 폴더다. 워커 산출물이 아니다.
- **해결:** 템플릿 스크립트가 `.gitignore`에 넣는다. 직접 넣었다면 `.omo/` 한 줄을 추가한다.

### Orca가 폴더를 프로젝트로 등록하지 못한다

- **원인:** `orca repo add`는 git 저장소만 받는다.
- **해결:** `git init`을 한다. `setup\new-project.ps1`은 git 저장소가 아니면 `git init`을 해 준다. Orca 화면의 "프로젝트 추가"는 일반 폴더도 받는다(키트를 만든 PC에 그렇게 등록된 폴더가 있었다). 다만 워크트리 격리는 git 저장소에서만 쓸 수 있다.

### 워커가 웹 조사를 검색 없이 기억으로 답한다

- **원인:** "웹에서 확인하라"는 지시만으로는 도구 호출이 보장되지 않는다. 키트를 만들 때 검색 없이 낡은 답을 낸 사례가 있었다.
- **해결:** 명세에 "웹 도구를 실제로 호출할 것, 출처 URL을 붙일 것"을 넣고, 총괄이 워커 출력에서 도구 호출 기록을 확인한다. 플레이북 3장에 들어 있다.

### 워커의 완료 보고에 결과 전문이 없다

- **원인:** Orca는 완료 보고 본문을 세 문장 요약으로 요구한다.
- **해결:** 긴 결과가 필요하면 명세에 결과를 쓸 파일 경로를 지정한다.

## PC 전체에 관한 문제

### Orca와 무관한 프로젝트의 Claude Code에서도 Orca 훅이 실행된다

- **원인:** Orca가 Claude Code 전역 설정에 상태 훅을 넣는다. Orca 밖에서는 `{}`만 출력하고 끝나지만 실행은 된다.
- **해결:** 받아들이거나, Orca 설정 → 에이전트 → "Agent 상태 훅"을 끈다. 끄면 Orca의 작업 상태 표시와 멈춤 감지가 동작하지 않는다. 자세한 내용은 `docs/setup-guide.md` 5장.

### Orca 설치 스크립트가 서명 오류로 멈춘다

- **원인:** 내려받은 설치 파일의 서명이 유효하지 않거나 서명자가 예상과 다르다. 스크립트는 이 경우 실행하지 않는다.
- **해결:** https://onorca.dev/download 에서 직접 받아 설치한 뒤 `setup\setup-pc.ps1`을 `-InstallOrca` 없이 다시 실행한다.
