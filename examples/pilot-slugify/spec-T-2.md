[종류] 구현
[위험도] 보통

대상: src/slugify.mjs 의 slugify 함수와 src/slugify.test.mjs (Node 내장 테스트 러너, node --test).

변경: slugify(text, options) 형태로 두 번째 인자에 선택 옵션 maxLength 를 추가한다. maxLength 가 주어지면 결과 슬러그가 maxLength 자를 넘지 않고 끝에 하이픈이 남지 않으면 끝이다.

동작 규칙:
  R1. options 를 생략하거나, {} 를 주거나, { maxLength: undefined } 를 주면 지금의 slugify(text) 와 완전히 같은 결과를 낸다.
  R2. maxLength 가 주어지면 먼저 지금과 같은 방식으로 슬러그를 만들고, 그 슬러그를 앞에서부터 maxLength 자까지 자른 다음, 끝에 남은 하이픈을 모두 제거한다. 단어 경계를 찾지 않는다(단어 중간에서 잘려도 된다).
  R3. maxLength 가 0 이면 빈 문자열을 반환한다. maxLength 가 슬러그 길이 이상이면 슬러그를 그대로 반환한다.
  R4. text 가 문자열이 아니면 지금처럼 TypeError 를 던진다. 이 검사가 options 검사보다 먼저다.
  R5. options 가 undefined 가 아닌데 null 이거나 객체가 아니면 TypeError 를 던진다.
  R6. maxLength 가 undefined 가 아닌데 typeof 가 number 가 아니면 TypeError 를 던진다 (예: '5', null).
  R7. maxLength 가 number 이지만 0 이상의 정수가 아니면 RangeError 를 던진다 (예: -1, 1.5, NaN, Infinity).

제약:
  - 기존 테스트 5개는 수정하거나 지우지 않는다. 새 테스트는 같은 파일에 추가만 한다.
  - 외부 의존성을 추가하지 않는다. package.json 등 새 파일을 만들지 않는다.
  - 함수 이름과 named export(slugify)는 그대로 둔다.
  - 커밋, 머지, 푸시, 브랜치 전환, 스태시를 하지 않는다. 변경은 작업 폴더에 커밋하지 않은 채로 남긴다.

소유 범위: src/slugify.mjs, src/slugify.test.mjs 두 파일만 수정한다. 이 밖(docs/, .claude/, AGENTS.md, CLAUDE.md, opencode.json 등)은 수정 금지. docs/lead/ 는 총괄이 수정 중이므로 변경이 보여도 건드리지 않는다.

완료 기준:
  1. 저장소 루트에서 node --test 를 실행하면 fail 0 이고, 기존 테스트 5개가 그대로 통과한다.
  2. src/slugify.test.mjs 에 아래 사례가 각각 단정문으로 들어 있고 통과한다.
     a. slugify('Hello World', { maxLength: 5 }) 는 'hello'
     b. slugify('Hello World', { maxLength: 6 }) 는 'hello' (잘린 끝 하이픈 제거)
     c. slugify('Hello World', { maxLength: 7 }) 는 'hello-w'
     d. slugify('Hello World', { maxLength: 100 }) 는 'hello-world'
     e. slugify('Hello World', { maxLength: 11 }) 는 'hello-world'
     f. slugify('Hello World', { maxLength: 0 }) 는 빈 문자열
     g. slugify('a---b', { maxLength: 2 }) 는 'a'
     h. slugify('Hello World', {}) 와 slugify('Hello World', { maxLength: undefined }) 는 'hello-world'
     i. maxLength 가 -1, 1.5, NaN, Infinity 일 때 각각 RangeError
     j. maxLength 가 '5', null 일 때 각각 TypeError
     k. options 가 null 일 때와 문자열 'x' 일 때 각각 TypeError
     l. slugify(123, { maxLength: 5 }) 는 TypeError
  3. 작업 폴더의 변경 목록에서 docs/lead/ 를 빼면 소유 범위의 두 파일만 나타난다.

제출할 증거: 완료 기준마다 실행한 명령과 실제 출력(node --test 전체 요약, 변경 파일 목록). 수정한 파일 목록. 남은 문제나 명세에서 모호했던 점.
