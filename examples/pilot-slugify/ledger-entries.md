# 예시: 장부 기록

아래는 이 키트를 처음 만든 PC에서 총괄(Claude Code)이 실제로 남긴 장부 기록 두 건이다. 장부를 어떤 수준으로 쓰는지 보여 주는 예시로 둔다.
T-2는 Orca 안의 총괄 세션이 OpenCode 워커에게 시키고 직접 검증해 쓴 기록이고, T-1은 환경을 만들던 세션이 쓴 기록이다.
기록 속 경로(`src/`, `docs/lead/specs/T-2.md`)는 당시 저장소 기준이다. 지금 이 폴더의 `slugify.mjs`, `slugify.test.mjs`, `spec-T-2.md`가 그 파일들이다.
T-2의 F-1~F-5는 워커가 아니라 당시 환경의 결함이었고, 그 수정이 지금 템플릿에 들어 있다.

## T-2 slugify maxLength 옵션과 테스트 (환경 구축 시험)
- 종류 / 위험도: 구현 / 보통 (기능 추가이고 두 파일에 걸침. 낮음과 애매해 높은 쪽으로 매김)
- Orca: run `run_f42ef83a887e`, task `task_697a694e2766`, dispatch `ctx_4e9c0cd6c634`
- 워커: opencode (OpenCode-Builder, MiniMax M3), 작업 폴더 메인 워크트리(`--worktree current`), 터미널 `term_6460d4f5-8dc4-4c24-ad34-0d7c8e14b0b6`
- 명세 요약: 전문은 `docs/lead/specs/T-2.md`. `slugify(text, { maxLength })` 추가, 슬러그를 만든 뒤 자르고 끝 하이픈 제거, 옵션 없으면 기존과 동일, 잘못된 옵션은 TypeError/RangeError. 소유 범위는 `src/slugify.mjs`, `src/slugify.test.mjs`. 커밋 금지.
- 기준선: 지시 전 `node --test` 직접 실행, pass 5 / fail 0. `git status` 깨끗함.
- 검증:
  - 0 보고 확인: 완료 보고 `msg_d661a3fcaab9`(delivery `delivery_4d876ccf318b`)의 task·dispatch ID가 기다리던 것과 일치, outcome `succeeded`. 보고된 수정 파일 2개가 `git diff --stat -- src/`의 2개(`slugify.mjs` +35/-2, `slugify.test.mjs` +54)와 일치. `git log`에 새 커밋 없음. 워커가 적은 남은 문제: 없음.
  - 1 자동 검사: `node --test` 직접 실행, tests 17 / pass 17 / fail 0.
  - 2 명세 대조: diff 전부 읽음. 기준 1 충족(기존 테스트 5개는 diff상 변경 없이 21행 뒤에 추가만 됨). 기준 2의 a~l이 `src/slugify.test.mjs` 25~77행에 각각 단정문으로 있음(h, i, j, k는 한 테스트에 여러 단정문). 기준 3 충족(`src/` 변경은 두 파일뿐, 나머지 변경은 F-5 참조). R1~R7은 `src/slugify.mjs` 2~38행에서 확인: text 검사가 먼저(2행), options 검사(7~9행), maxLength 타입·범위 검사(12~21행), 자르고 끝 하이픈 제거(37행). 호출하는 쪽은 테스트 파일뿐(저장소 전체 검색). 약해진 테스트, 빈 테스트, 임시 코드 없음.
  - 3 동작 확인: `src/slugify.mjs`를 직접 import해 실행.
    - 대표: `('Hello World',{maxLength:5})` → `"hello"`, `7` → `"hello-w"`, `('The Quick  Brown_Fox!!',{maxLength:12})` → `"the-quick-br"`.
    - 경계: `6` → `"hello"`(끝 하이픈 제거), `10` → `"hello-worl"`, `11`·`12`·`MAX_SAFE_INTEGER` → `"hello-world"`, `0`·`-0` → `""`, `('a---b',2)` → `"a"`, `('',3)`·`('---',3)` → `""`.
    - 실패: `-1`, `1.5`, `NaN`, `±Infinity` → RangeError. `'5'`, `null`, `true`, `5n`, `{}` → TypeError. options가 `null`, `'x'`, `5` → TypeError. `(123,{maxLength:-1})` → text 쪽 TypeError가 먼저.
    - 기존 동작 유지: `git show HEAD:src/slugify.mjs`의 구현과 무작위 입력 20000개를 비교(옵션 생략, `undefined`, `{}`, `{maxLength:undefined}` 네 형태), 불일치 0.
    - 성질 검사: (입력, maxLength 0~26) 540000쌍 중 실제로 잘린 것 136361쌍, 하이픈 자리에서 잘린 것 41958쌍. 길이 초과, 끝·앞 하이픈, 기대값 불일치 0.
  - 4 적대적 검증: 보통 등급이라 해당 없음
  - 5 통합 후 검증: 미실시. 커밋·머지를 하지 않는 요청이라 통합이 없었다.
- 경과:
  - 16:18 KST 워커 시작. 첫 `check --wait`(540초)는 메시지 없이 시간 초과.
  - 16:27 `worker-show`: liveness `live`, `agentWait` 있음. 화면에 권한 프롬프트 `Access external directory ~\.claude` (Allow once / Allow always / Reject).
  - 16:28 `worker-read`: 워커가 `src\slugify.mjs` Edit을 시도했으나 "docs/lead/ 밖" 사유로 차단됐다고 적고, 원인 조사로 `~\.claude\CLAUDE.md`를 읽으려다 위 프롬프트에서 정지.
  - 16:27~16:28 사이 `git status`/`git diff --stat`에 범위 밖 변경이 나타남(F-5). `src/`에는 변경 없음.
  - 16:30 두 번째 `check --wait`(540초)도 시간 초과.
  - 16:39 환경 구축 담당이 사용자 메시지로 안내: F-5의 변경은 담당 세션이 한 것, 가드를 고쳤고 `.claude/settings.json`을 되돌렸으며 워커의 권한 프롬프트는 사용자를 대신해 거부로 닫았다고 함. 총괄이 확인한 것: `.claude/settings.json` 제자리, `node .claude/hooks/guard-check.mjs` 22/22 통과, `worker-show`의 `agentWait` null, liveness `live`, dispatch는 `dispatched`.
  - 16:39 같은 dispatch에 후속 지시 `msg_06622d1d32dc` 전송(원 명세 그대로 이어서, 저장소 밖 조사 금지, 환경 파일 건드리지 말 것). 새 Task나 재시도 Dispatch는 만들지 않았다.
  - 16:43 `worker_done` 도착. 검증 후 `worker-release`(state `released`), `check --ack delivery_4d876ccf318b`.
- 지적 목록 (F-1~F-5는 워커 산출물이 아니라 환경에 대한 것):
  - F-1 [차단] 총괄용 편집 가드(`.claude/hooks/lead-edit-guard.mjs`)가 OpenCode 워커의 `src/` 편집까지 막아 워커가 작업을 할 수 없음 / 재현: opencode 워커에게 `src/` 파일 수정을 지시 → Edit이 "docs/lead/ 밖" 사유로 차단 (근거: 16:28 `worker-read` 화면) / 상태: 해결 확인. 담당이 가드에 OpenCode 예외를 넣은 뒤 같은 워커가 `src/` 두 파일을 수정했고(`git diff -- src/`), `guard-check.mjs`의 OpenCode 사례 3건이 통과.
  - F-2 [중요] 워커가 차단을 `escalation`으로 올리지 않고 저장소 밖(`~\.claude`)을 조사하다 사람만 답할 수 있는 프롬프트에서 정지 / 재현: F-1 상태에서 워커 실행 → `worker-show`의 `agentWait` / 상태: 수정됨(미확인). 이번 프롬프트는 담당이 닫았다(총괄은 `agentWait` null만 확인). 재발 방지책(`opencode.json`의 `external_directory: deny`, `AGENTS.md` 7번)은 새로 띄운 OpenCode에만 적용되는데 그런 워커를 아직 돌리지 않았다. T-2 통과는 막지 않는다(워커 산출물의 결함이 아니고 원인인 F-1이 해결됨).
  - F-3 [경미] 가드가 명령 인자 안의 문자열에도 반응함. 명세 본문에 git 금지어를 나열한 `worker-start --spec` 호출이 "git 상태 변경"으로 차단됨 / 재현: git 커밋·머지 명령어를 영문 그대로 담은 here-string을 인자로 쓰는 PowerShell 명령 실행 / 상태: 해결 확인. 16:48 같은 형태의 명령을 다시 실행해 차단되지 않았고 `guard-check.mjs`의 해당 사례도 통과. 우회로 쓴 `docs/lead/specs/T-2.md`는 명세 기록으로 남겨 둔다.
  - F-4 [경미] 가드가 세션 스크래치패드(저장소 밖 임시 폴더) 쓰기도 막음 / 재현: 총괄 세션에서 스크래치패드에 Write / 상태: 해결 확인. 16:48 스크래치패드 Write 성공.
  - F-5 [중요] 작업 폴더에 소유 범위 밖 변경이 있음: `.claude/hooks/lead-edit-guard.mjs`(+40/-4), `.claude/hooks/guard-check.mjs`(신규), `AGENTS.md`(7번 규칙 +1줄), `opencode.json`(`external_directory`를 `ask`에서 `deny`로). 한때 `.claude/settings.json`이 `.setup-pending`으로 옮겨져 있었음 / 재현: `git status --short`, `git diff --stat` / 상태: 기각. 환경 구축 담당이 자기 세션의 변경이라고 밝혔고(16:39 사용자 메시지), 워커 화면에 이 파일들을 고친 흔적이 없었으며 변경 시점에 워커는 프롬프트에서 정지해 있었다. 워커의 범위 이탈이 아니므로 위험도를 올리지 않는다. 총괄이 변경 주체를 독립적으로 증명한 것은 아니다.
  - F-6 [경미] 구현이 필요 이상으로 길다. `Number.isFinite` 검사는 `Number.isInteger`에 포함되고, `maxLength === 0` 조기 반환은 뒤의 자르기 로직으로도 같은 결과이며, options를 두 번 읽는다(`src/slugify.mjs` 15~24행, 32~38행). 동작은 명세대로다 / 재현: 해당 없음(가독성) / 상태: 보류.
- 라운드: 수정 라운드 0회. 첫 검증이 깨끗한 라운드(차단·중요 지적 0). 워커가 한 번 정지했다가 같은 dispatch로 이어서 끝냈다.
- 판정: 통과 (2026-10-10)
- 근거: 위 0~3단계. 워커 산출물에 대한 차단·중요 지적 없음. 자동 검사 17/17이 최종 상태에서 통과. 완료 기준 1~3 충족. 경미 지적 F-6은 보류로 남김.
- 남은 문제:
  - 변경은 커밋되지 않았다(요청 사항). 통합과 5단계는 하지 않았다.
  - F-2 재발 방지책의 효과는 미확인.
  - 총괄 세션에서 가드가 금지 동작을 여전히 막는지는 금지 동작을 직접 시도해야 알 수 있어 확인하지 않았다. `guard-check.mjs` 22건 통과만 확인했다.
  - 요청에 없던 세부 동작(잘못된 `maxLength`·`options`의 오류 종류, `maxLength: 0`, 단어 중간 자르기)은 총괄이 정했다. `plan.md` 참조.

## T-1 slugify 함수와 테스트 (환경 구축 시범)
- 종류 / 위험도: 구현 / 낮음
- Orca: run `run_35a8bfcc767f`, task `task_f1d9de80ec42`, dispatch `ctx_f4146fc1bf95`
- 워커: opencode (OpenCode-Builder, MiniMax M3), 작업 폴더 메인 워크트리(`--worktree` 기존 폴더)
- 명세 요약: `src/slugify.mjs`의 `slugify(text)`와 `src/slugify.test.mjs`. 소문자화, 영숫자 외 연속을 하이픈 하나로, 앞뒤 하이픈 제거, 문자열이 아니면 TypeError. 커밋 금지.
- 검증:
  - 0 보고 확인: 완료 보고의 task·dispatch ID 일치. 보고된 수정 파일 2개가 실제 변경과 일치.
  - 1 자동 검사: `node --test` 직접 실행, pass 5 / fail 0.
  - 2 명세 대조: 완료 기준 1(테스트 통과) 충족. 완료 기준 2의 다섯 사례가 `src/slugify.test.mjs`에 각각 있음. 소유 범위 밖 수정 없음.
  - 3 동작 확인: 직접 호출로 다섯 사례와 `null`, `undefined` 입력의 TypeError 확인.
  - 4 적대적 검증: 낮음 등급이라 생략.
  - 5 통합 후 검증: 시범 결과를 구축 커밋에 포함한 뒤 `node --test` 재실행.
- 지적 목록:
  - F-1 [경미] 영문자 외 문자(한글, 악센트 문자)는 모두 제거됨. 예: `"한글 A1"` → `"a1"`. 명세가 영문자와 숫자만 남기도록 했으므로 결함은 아님 / 재현: `slugify("한글 A1")` / 상태: 보류
  - F-2 [경미] 워커 실행 중 omO가 저장소에 `.omo/` 폴더를 만듦. 작업 산출물이 아니라 하네스 상태 폴더 / 재현: 워커 실행 후 `git status` / 상태: 해결 확인 (`.gitignore`에 추가)
- 라운드: 수정 라운드 0회. 첫 검증이 깨끗한 라운드.
- 판정: 통과 (2026-10-10)
- 근거: 위 0~3단계 결과. 차단·중요 지적 없음.
- 남은 문제: F-1은 다국어 슬러그가 필요해지면 별도 작업으로 다룬다.

