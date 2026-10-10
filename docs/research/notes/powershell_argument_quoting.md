# Windows에서 따옴표가 든 긴 여러 줄 텍스트를 네이티브 실행 파일의 명령줄 인자로 넘기는 문제 (PowerShell 5.1 / 7, 2026-10-10 기준)

읽는 법
- 인용문은 원문(영어) 그대로 두었다. 각 항목 끝의 링크가 출처다.
- `[로컬 실측]` 표시는 웹 출처가 아니라 2026-10-10에 이 조사를 수행한 PC에서 직접 돌려 본 결과다. 환경: Windows 11 Pro 10.0.26200, Windows PowerShell 5.1.26100.9444, Node.js v24.15.0, Git Bash(GNU bash 5.3.9, MINGW64), Orca CLI 1.4.224. **PowerShell 7(`pwsh`)은 이 PC에 설치되어 있지 않아 7.x 동작은 전부 문서 인용이며 실측하지 못했다.**
- 실측 방법: 받은 `process.argv`를 JSON 파일로 그대로 쓰는 Node 스크립트(`echo.js`)를 (1) `node.exe`로 직접, (2) npm cmd-shim과 같은 형식의 `.cmd` 심을 거쳐 호출하고, `--body <본문> --task-id t1 --outcome succeeded` 6개 인자가 원본과 바이트 단위로 같은지 비교했다. 본문은 9종(공백만 있는 한 줄 29자, 따옴표 없는 여러 줄 47자, `<a href="...">`가 든 여러 줄 3,000자, `"hello big world"`처럼 따옴표 안에 공백이 든 79자, `% ^ & | < > ( ) !`가 든 80자, 역슬래시+따옴표와 끝 역슬래시가 든 56자, 한글+따옴표 28자, 9,000자, 40,000자)이다. 시험 스크립트는 세션 임시 폴더에 두었고 저장소에는 넣지 않았다.

## 1. Windows PowerShell 5.1은 따옴표·줄바꿈·공백이 든 인자를 네이티브 실행 파일에 어떻게 넘기는가? 7.3+의 `$PSNativeCommandArgumentPassing`(`Legacy`/`Standard`/`Windows`)에서 무엇이 바뀌었는가?

### Takeaway
Windows에는 argv 배열이 없고 프로세스마다 명령줄 문자열 하나만 있다. PowerShell 5.1은 자기가 해석한 인자를 **내장 따옴표를 이스케이프하지 않은 채** 공백으로 이어 붙여 그 문자열을 만들기 때문에, 본문에 `"`가 있으면 따옴표가 조용히 사라지거나 인자가 여러 개로 쪼개진다(줄바꿈과 공백 자체는 `.exe`까지 보존된다). PowerShell 7.3부터는 Windows 기본값 `Windows` 모드에서 `.exe`에 대해 따옴표가 보존되지만, `.cmd`/`.bat`/`cmd.exe` 등은 여전히 `Legacy` 방식으로 넘어간다.

### Cited Findings
- Windows의 근본 구조: "Windows knows about only one command line string for each process. ... before creating a subprocess, a program combines all argument strings into one command line string, and the newly-born subprocess, before calling main, splits this string into arguments and passes the arguments as `argv`. In principle, each program can parse the command line string differently, but most use the convetion that CommandLineToArgvW and the Microsoft C library understand." 그리고 "The problem is that there is no ArgvToCommandLineW." — [Microsoft, "Everyone quotes command line arguments the wrong way" (2011, archive)](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- 5.1과 7.x 공통: "When running native commands from PowerShell, the arguments are first parsed by PowerShell. The parsed arguments are then joined into a single string with each parameter separated by a space." — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)
- 5.1의 따옴표 처리: "Some native commands expect arguments that contain quote characters. Normally, PowerShell's command line parsing removes the quote character you provided. The parsed arguments are then joined into a single string with each parameter separated by a space. This string is then assigned to the **Arguments** property of a `ProcessStartInfo` object. Quotes within the string must be escaped using extra quotes or backslash (`\`) characters." — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)
- 5.1에서 역슬래시의 지위: "The backslash (`\`) character isn't recognized as an escape character by PowerShell. It's the escape character used by the underlying API for `ProcessStartInfo.Arguments`." — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)
- 5.1 문서가 제시하는 유일한 해법은 수동 이스케이프 또는 `--%`다. `"C:\Program Files (x86)\Microsoft\"`를 따옴표째 넘기는 예: `TestExe -echoargs """""${Env:ProgramFiles(x86)}\Microsoft\\"""""`, `TestExe -echoargs --% ""\""C:\Program Files (x86)\Microsoft\\""` — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)
- about_Quoting_Rules(5.1): "Some native commands expect arguments that contain quote characters. PowerShell interprets the quoted string before passing it to the external command. This interpretation removes the outer quote characters." — [about_Quoting_Rules (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_quoting_rules?view=powershell-5.1)
- 이 결함의 원 이슈: 제목 "Arguments for external executables aren't correctly escaped #1995", 2016-08-21, PSVersion 5.1.14393.0에서 보고. 기대 "ARGV[1] == `"a"`", 실제 "ARGV[1] == `a`". 2022-08-11 Steve Lee가 "This appears to be fixed in 7.3:"라며 닫았으나, 같은 날 다른 참여자가 `.exe` 호출은 고쳐졌지만 "special characters (`"`, `|`, `&`) are still not escaped correctly when invoking a `cmd` script."라고 적었다. — [PowerShell/PowerShell #1995](https://github.com/PowerShell/PowerShell/issues/1995)
- 7.3의 변경: "Some native commands expect arguments that contain quote characters. PowerShell 7.3 changed the way the command line is parsed for native commands." / "The new behavior is a **breaking change** from the Windows PowerShell 5.1 behavior. This may break scripts and automation that work around the various issues when invoking native applications. Use the stop-parsing token (`--%`) or the `Start-Process` cmdlet to avoid the native argument passing when needed." — [about_Parsing (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-7.5)
- 세 모드: "The new `$PSNativeCommandArgumentPassing` preference variable controls this behavior. ... The valid values are `Legacy`, `Standard`, and `Windows`. The default behavior is platform specific. On Windows platforms, the default setting is `Windows` and non-Windows platforms default to `Standard`." / "`Legacy` is the historic behavior. The behavior of `Windows` and `Standard` mode are the same except, in `Windows` mode, invocations of the following files automatically use the `Legacy` style argument passing." 목록: `cmd.exe`, `cscript.exe`, `wscript.exe`, 그리고 `.bat`, `.cmd`, `.js`, `.vbs`, `.wsf`로 끝나는 파일. — [about_Parsing (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-7.5)
- about_Preference_Variables(7.5)의 같은 목록에는 `find.exe`와 `sqlcmd.exe`가 더 들어 있다(about_Parsing 목록과 다르다). 또 "If you have removed the `$PSNativeCommandArgumentPassing` variable, PowerShell uses the `Standard` behavior." — [about_Preference_Variables (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_preference_variables?view=powershell-7.5)
- 7.3+에서 새로 되는 것: "Literal or expandable strings with embedded quotes the quotes are now preserved" (예: `$a = 'a" "b'; TestExe -echoargs $a 'c" "d' e" "f` → `Arg 0 is <a" "b>`, `Arg 1 is <c" "d>`, `Arg 2 is <e f>`), "Empty strings as arguments are now preserved". — [about_Parsing (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-7.5)
- 7.3+의 구현 기반은 `ArgumentList`다: "It's the escape character used by the underlying API for ProcessStartInfo.ArgumentList." — [about_Parsing (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-7.5)
- 5.1과 7.x 문서 양쪽에 있는 경고: "On Windows, when passing arguments to batch files, the arguments are passed as raw command-line strings to `cmd.exe`. Although PowerShell and the underlying API attempt to interpret your parameters safely, untrusted input should be passed another way." — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1), [about_Preference_Variables (7.5)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_preference_variables?view=powershell-7.5)
- 7.x 소스의 Legacy 경로가 따옴표를 붙일지 정하는 규칙: 주석 "We need to add quotes if the argument has unquoted spaces." 코드 `else if (char.IsWhiteSpace(stringToCheck[i]) && (quoteCount % 2 == 0))`. 즉 **따옴표 개수가 짝수인 위치(따옴표 "밖")에 공백 문자가 있을 때만** 인자 전체를 `"..."`로 감싼다. 끝 역슬래시는 "need to escape all trailing backslashes so the native command receives it correctly"라는 주석과 함께 2배로 만든다. Legacy에서는 빈 문자열 인자를 넣지 않는다. — [PowerShell/PowerShell `NativeCommandParameterBinder.cs` (master)](https://github.com/PowerShell/PowerShell/blob/master/src/System.Management.Automation/engine/NativeCommandParameterBinder.cs) (WebFetch 요약으로 확인. 5.1은 비공개 소스라 직접 대조하지 못했다.)
- 7.3+의 수정도 Windows에서는 한계가 있다는 설계 논의: Michael Klement(2021-04-02), 이 기능은 Windows에서 "solves the problem only for those programs that adhere to the quoting and escaping conventions"이고 "The most prominent exception is cmd.exe", 배치 파일에는 "use `""` (rather than `\"`) to escape embedded verbatim `"`"를 제안. — [PowerShell/PowerShell #15143](https://github.com/PowerShell/PowerShell/issues/15143)
- `[로컬 실측]` 5.1에서 변수 그대로(`node echo.js --body $body --task-id t1 --outcome succeeded`) 넘긴 결과:
  - 따옴표 없는 본문(한 줄, 여러 줄, `% ^ & | < >` 포함)은 6개 인자 그대로 도착했다. 줄바꿈(LF, CRLF), 탭, 한글 모두 보존.
  - `<a href="https://github.com/x/y">GitHub</a>`가 든 3,000자 본문: 인자 수는 6개로 맞지만 **본문이 2,998자로 도착**했다. `href=https://github.com/x/y>`처럼 큰따옴표 2개만 빠졌다. 오류도 종료 코드도 없다.
  - `She said "hello big world" and <div class="a b c">`: 인자 10개로 쪼개졌다(본문은 `...She said hello`에서 끊김). 뒤 플래그는 그대로 도착.
  - 한글 `결과: "성공 1건, 실패 0건"`: 인자 9개로 쪼개졌다.
  - `'has space\'`(공백 있고 역슬래시로 끝남): `["has space\" end"]`. 닫는 따옴표가 먹혀 **뒤따르는 인자가 본문 안으로 빨려 들어갔다.** 5.1은 끝 역슬래시를 2배로 만들지 않는다(위 7.x 소스와 다르다).
  - 빈 문자열 `''`: 인자가 통째로 빠져 5개만 도착했다.
  - `'{"k":"v w"}'` → `["{k:v w}"]` (따옴표 전부 탈락).
  - `$PSNativeCommandArgumentPassing` 값은 5.1에서 비어 있다. 이 변수로 동작을 바꿀 수 없다.

### Inferences
- 사고 사례 1번("Unknown command: orchestration send GitHub</a>' ...")은 위 실측과 같은 유형이다. 본문 안의 `"`가 명령줄에서 이스케이프되지 않아 대상 프로그램이 인자를 다시 쪼갰고, 쪼개진 토막이 위치 인자로 들어가 하위 명령 이름으로 해석된 것으로 보인다.
- 사고 사례 3번(`$body = Get-Content -Raw file; orca ... --body $body`가 "온전히 전달됨")은 **실제로는 온전하지 않았을 가능성이 높다.** 5.1 실측에서 `<a href="...">`처럼 따옴표 안에 공백이 없는 경우 인자 수는 유지되고 `"` 문자만 조용히 사라진다. 인자 수가 맞아 명령은 성공하므로 겉으로는 성공처럼 보인다. 전달된 메시지를 다시 읽어 `"`가 남아 있는지 확인해야 한다.
- 사고 사례 2번(뒤 플래그가 본문 안에 들어감)은 에이전트의 따옴표 실수일 수도 있지만, 5.1에서는 본문이 `\`로 끝나거나 `\"` 조합이 어긋나기만 해도 같은 증상이 기계적으로 나온다(실측).
- "변수에 담아 넘긴다"는 PowerShell **구문 해석** 단계의 문제(따옴표 짝, `$` 확장, 백틱)만 없앤다. 그 뒤의 **명령줄 문자열 조립** 단계 결함은 5.1에서 그대로 남는다. 두 단계를 구분해야 규칙을 정확히 쓸 수 있다.
- 5.1용 수동 `\"` 이스케이프는 7.3+ `Windows`/`Standard` 모드에서 `.exe`에 쓰면 이중 이스케이프가 된다(문서의 "breaking change" 경고). 따라서 PowerShell 버전에 따라 달라지지 않는 방법이 규칙으로 적합하다.

### Gaps
- PowerShell 7.3+ 동작을 이 PC에서 실측하지 못했다(`pwsh` 미설치). 위 7.x 내용은 문서와 소스 인용이다.
- 5.1의 인자 조립 코드는 공개되어 있지 않다. "따옴표 개수 짝수 위치의 공백" 규칙은 7.x 소스의 Legacy 경로와 5.1 실측으로 맞춰 본 것이며, 5.1은 `\"`의 따옴표도 개수에 넣는 것으로 관찰됐다(7.x 소스는 `!followingBackslash`로 제외한다).
- about_Parsing과 about_Preference_Variables의 Legacy 강제 목록이 서로 다르다(`find.exe`, `sqlcmd.exe` 유무). 어느 쪽이 현재 구현과 맞는지 확인하지 못했다.

## 2. npm이 만드는 `.cmd`/`.bat` 심은 인자를 cmd.exe로 어떻게 다시 해석하고 어떤 문자가 깨지는가? Node.js/Electron 실행 파일은 Windows에서 명령줄을 어떻게 해석하는가?

### Takeaway
`.cmd` 심은 `%*`로 인자를 다시 펼치므로 인자가 cmd.exe의 텍스트 치환을 한 번 더 거친다. cmd.exe는 `\"`를 모르고, 줄바꿈을 명령의 끝으로 보며, `% ^ & < > | ( ) !`를 메타문자로 처리한다. 실측에서 줄바꿈이 든 본문은 `.cmd`를 거치면 예외 없이 첫 줄에서 잘리고 뒤 플래그까지 사라졌다. Node/Electron 같은 MSVC 빌드 `.exe`는 Microsoft C 런타임 규칙(`\"`, `""`, 2n/2n+1 역슬래시)으로 명령줄을 해석한다.

### Cited Findings
- cmd-shim은 bin 하나당 파일 3개(확장자 없는 sh 스크립트, `.cmd`, `.ps1`)를 만든다. `.cmd`의 마지막 줄은 `endLocal & goto #_undefined_# 2>NUL || title %COMSPEC% & "%_prog%" ${args} ${target} %*` 형태이고, `.ps1`은 `& ${pwshProg} ${args} ${pwshTarget} $args`로 넘긴다. — [npm/cmd-shim `lib/index.js`](https://github.com/npm/cmd-shim/blob/main/lib/index.js) (WebFetch 요약으로 확인한 조각 인용)
- cmd.exe는 인자 개념이 없다: "cmd is essentially a text preprocessor: given a command line, it makes a series of textual transformations, then hands the transformed command line to CreateProcess. ... It's important to note that cmd doesn't know or care about command line *arguments* per se: to cmd, the world is made up of whole command lines." — [Microsoft, "Everyone quotes command line arguments the wrong way"](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- 메타문자: "All of cmd's transformations are triggered by the presence of one of the *metacharacters* `(, ), %, !, ^, ", <, >, &,` and `|`." 그리고 `"`의 차이: "the difference is that cmd does not know about the `\"` sequence and begins interpreting metacharacters earlier than we would expect." — [같은 글](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- 줄바꿈: "That's why `^` works as the line continuation character: it tells cmd to copy a subsequent newline as itself instead of regarding that newline as a command terminator." — [같은 글](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- 보안 문제이기도 하다: `child "malicious argument\" &whoami"` 예시에서 `whoami`가 실행된다. 결론의 Do not: "Simply add quotes around command line argument arguments without any further processing." / "Allow cmd to ever see an unescaped `"` character." — [같은 글](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- Microsoft C 런타임의 해석 규칙(MSVC로 빌드한 `.exe`에 적용): "Arguments are delimited by whitespace characters, which are either spaces or tabs." / "A string surrounded by double quote marks is interpreted as a single argument, whether it contains whitespace characters or not. ... The caret (`^`) isn't recognized as an escape character or delimiter. Within a quoted string, a pair of double quote marks is interpreted as a single escaped double quote mark." / "A double quote mark preceded by a backslash (`\"`) is interpreted as a literal double quote mark (`"`)." / "If an even number of backslashes is followed by a double quote mark, then one backslash (`\`) is placed in the `argv` array for every pair of backslashes (`\\`), and the double quote mark (`"`) is interpreted as a string delimiter." / "If an odd number of backslashes is followed by a double quote mark, ... causing a literal double quote mark (`"`) to be placed in `argv`." — [Microsoft Learn, "Parsing C command-line arguments"](https://learn.microsoft.com/en-us/cpp/c-language/parsing-c-command-line-arguments?view=msvc-170)
- 위 규칙에서 인자 구분자는 공백과 탭뿐이다. 줄바꿈은 구분자가 아니므로 따옴표 안에서든 밖에서든 인자의 일부로 남는다. — [같은 문서](https://learn.microsoft.com/en-us/cpp/c-language/parsing-c-command-line-arguments?view=msvc-170)
- Node가 자식 프로세스를 띄울 때 쓰는 libuv는 같은 규칙으로 인자를 인코딩한다. `quote_cmd_arg` 주석의 예: `input : hello"world` → `output: "hello\"world"`, `input : hello\\"world` → `output: "hello\\\\\"world"`, `input : hello world\` → `output: "hello world\\"`. 공백·탭·따옴표가 없으면 "No quotation needed". `verbatim_arguments`면 "Copy verbatim.", 아니면 "Quote/escape, if needed." — [libuv `src/win/process.c` (v1.x)](https://github.com/libuv/libuv/blob/v1.x/src/win/process.c)
- Node 문서: "On Windows, however, `.bat` and `.cmd` files are not executable on their own without a terminal, and therefore cannot be launched using `child_process.execFile()`." 그리고 `windowsVerbatimArguments`: "No quoting or escaping of arguments is done on Windows. Ignored on Unix. This is set to `true` automatically when `shell` is specified and is CMD." — [Node.js child_process 문서](https://nodejs.org/api/child_process.html)
- Node 문서의 셸 경고: "If the `shell` option is enabled, do not pass unsanitized user input to this function. Any input containing shell metacharacters may be used to trigger arbitrary command execution." — [Node.js child_process 문서](https://nodejs.org/api/child_process.html)
- CVE-2024-27980: "Due to the improper handling of batch files in child_process.spawn / child_process.spawnSync, a malicious command line argument can inject arbitrary commands and achieve code execution even if the shell option is not enabled." 그 뒤의 변경: "Node.js will now error with `EINVAL` if a `.bat` or `.cmd` file is passed to `child_process.spawn` and `child_process.spawnSync` without the `shell` option set." — [Node.js 2024년 4월 보안 릴리스](https://nodejs.org/en/blog/vulnerability/april-2024-security-releases-2)
- `CreateProcess` 자체는 배치 파일을 직접 실행하지 않는 것이 원칙이다: "To run a batch file, you must start the command interpreter; set *lpApplicationName* to cmd.exe and set *lpCommandLine* to the following arguments: /c plus the name of the batch file." — [CreateProcessW](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw)
- `[로컬 실측]` npm 형식 `.cmd` 심을 PowerShell 5.1에서 호출한 결과:
  - 줄바꿈이 든 본문은 따옴표 유무, 이스케이프 여부와 무관하게 전부 `["--body", "<첫 줄>"]` 2개 인자로 도착했다. **첫 줄바꿈 뒤의 본문과 `--task-id`, `--outcome` 플래그가 모두 사라졌다.** 오류 메시지는 없다.
  - 한 줄짜리 따옴표 없는 본문은 그대로 도착했다.
  - Git Bash에서 같은 `.cmd`를 호출해도 줄바꿈에서 똑같이 잘렸다.
- `[로컬 실측]` Node에서 `.cmd` 심 호출: `spawnSync(shim, args)`는 9종 본문 모두 `EINVAL`. `spawnSync(shim, args, { shell: true })`는 한 줄 평문조차 인자 10개로 쪼개졌고, Node가 "[DEP0190] DeprecationWarning: Passing args to a child process with shell option true can lead to security vulnerabilities, as the arguments are not escaped, only concatenated."를 출력했다.
- `[로컬 실측]` Orca CLI는 이 문제를 스스로 알고 막아 두었다. `%LOCALAPPDATA%\Programs\orca\resources\bin\`에 `orca.exe`(370KB 네이티브 런처)와 `orca.cmd`가 함께 있고, `orca.cmd` 안에 다음 주석과 차단이 있다: `REM Why: cmd.exe reparses %%* and can execute/truncate embedded newlines. The native launcher is the supported path for orchestration message bodies.` — 첫 두 인자가 `orchestration send` 또는 `orchestration reply`이면 `orca.cmd cannot safely forward orchestration message bodies. Use "%LAUNCHER%" instead.`를 내고 종료 코드 2로 끝난다.
- `[로컬 실측]` 이 PC에서 `Get-Command orca -All`은 `orca.exe`를 먼저, `orca.cmd`를 나중에 보여 준다(`PATHEXT=.COM;.EXE;.BAT;.CMD;...`). Git Bash의 `type -a orca`도 같은 폴더의 `orca`(= `orca.exe`)를 가리킨다. 즉 PowerShell과 Git Bash에서 `orca`라고만 치면 `.cmd`가 아니라 `.exe`가 실행된다.

### Inferences
- 사고 사례에서 `orca`는 `.cmd` 심이 아니라 `orca.exe`로 실행됐을 것이다(이 PC의 해석 순서 기준). 따라서 실패 원인은 cmd.exe 재해석이 아니라 1번 항목의 PowerShell 5.1 명령줄 조립 결함 쪽이다. 과제 배경의 "npm/Electron 패키지 도구를 `.cmd`/exe 심으로 호출한다"는 서술 중 `.cmd` 경로는 `orchestration send`에 대해서는 Orca 쪽에서 이미 차단되어 있다.
- `.cmd`를 거치는 경로에서는 여러 줄 본문을 인자로 넘기는 방법이 사실상 없다. 어떤 이스케이프를 써도 줄바꿈에서 잘렸다. 규칙은 "여러 줄 인자는 `.cmd`/`.bat`를 거치지 않는다"로 쓰는 것이 맞다.
- npm으로 설치한 다른 CLI는 `.exe` 없이 `.cmd`와 `.ps1` 심만 있다. PowerShell이 이름만으로 어느 심을 고르는지는 이번에 확인하지 않았다. `.cmd`가 선택되는 경로(cmd.exe에서 호출, Node에서 `shell: true`로 호출, 확장자를 명시한 호출)에서는 2번 항목의 절단이 그대로 일어난다. cmd.exe를 확실히 피하려면 `node <진입 스크립트>`를 직접 부른다(해당 CLI별 확인 필요).

### Gaps
- Electron 실행 파일이 `process.argv`를 만드는 정확한 경로(Chromium `CommandLine` 전처리 포함)에 대한 1차 문서를 찾지 못했다. MSVC C 런타임 규칙을 따른다는 것은 `node.exe` 실측으로만 확인했다.
- `orca.exe` 런처가 내부에서 Electron 본체를 다시 띄울 때 인자를 올바르게 다시 인코딩하는지는 확인하지 못했다(실제 메시지를 보내야 해서 시험하지 않았다). 런처 단계에서 한 번 더 깨질 가능성은 열려 있다.
- cmd.exe가 `%*` 안의 줄바꿈을 정확히 어떻게 처리하는지에 대한 Microsoft 공식 문서는 찾지 못했다. 근거는 위 블로그 글의 "command terminator" 서술, Orca `orca.cmd`의 주석, 로컬 실측이다.
- cmd-shim 템플릿은 요약 도구의 인용 길이 제한으로 조각만 확인했다. 전체 원문 대조는 하지 않았다.

## 3. Windows 명령줄 길이 한계(CreateProcess 32,767자, cmd.exe 8,191자)는 긴 본문에 어떤 영향을 주는가?

### Takeaway
`.exe`를 직접 띄우면 명령줄 전체가 32,767자(종료 널 포함)까지, cmd.exe를 거치면 8,191자까지다. 실측에서 9,000자 본문은 `.exe` 직접 호출로는 통과했고 `.cmd` 심으로는 실패했으며, 40,000자 본문은 모든 방법에서 프로세스 생성 자체가 실패했다. 3,000자 본문은 한계와 무관하다.

### Cited Findings
- "The maximum length of this string is 32,767 characters, including the Unicode terminating null character. If *lpApplicationName* is **NULL**, the module name portion of *lpCommandLine* is limited to **MAX_PATH** characters." — [CreateProcessW, `lpCommandLine`](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw)
- "The maximum length of the string that you can use at the command prompt is 8191 characters." 적용 대상: "the command line", "individual environment variables that are inherited by other processes, such as the PATH variable", "all environment variable expansions". 그리고 "If you use Command Prompt to run batch files, this limitation also applies to batch file processing." — [Microsoft Learn, "Command prompt line string limitation"](https://learn.microsoft.com/en-us/troubleshoot/windows-client/shell-experience/command-line-string-limitation)
- Microsoft가 권하는 우회는 파일이다: "Modify programs that require long command lines so that they use a file that contains the parameter information, and then include the name of the file in the command line." — [같은 문서](https://learn.microsoft.com/en-us/troubleshoot/windows-client/shell-experience/command-line-string-limitation)
- 환경 변수도 대안이 못 된다: "Even though the Win32 limitation for environment variables is 32,767 characters, Command Prompt ignores any environment variables that are inherited from the parent process and are longer than its own limitations of 8191 characters". — [같은 문서](https://learn.microsoft.com/en-us/troubleshoot/windows-client/shell-experience/command-line-string-limitation)
- libuv의 `src/win/process.c`에는 명령줄 길이를 미리 검사하는 코드가 없다(길이 검사는 `cwd_len >= MAX_PATH`뿐). — [libuv `src/win/process.c` (v1.x)](https://github.com/libuv/libuv/blob/v1.x/src/win/process.c) (WebFetch 요약으로 확인)
- `[로컬 실측]` 9,000자 본문: PowerShell 5.1 → `node.exe` 직접(이스케이프 적용 시), Node `spawnSync`(셸 없음), Git Bash → `node.exe` 모두 9,000자 그대로 도착. `.cmd` 심 경유는 PowerShell, Git Bash, Node(`shell: true`) 모두 출력 없이 실패(PowerShell에서 종료 코드 1).
- `[로컬 실측]` 40,000자 본문: PowerShell 5.1은 `Program 'node.exe' failed to run: The filename or extension is too long`, Node `spawnSync`는 `ENAMETOOLONG`, Git Bash는 출력 없이 실패. 대상 프로그램은 아예 시작되지 않았다.

### Inferences
- 한계는 본문만이 아니라 실행 파일 경로와 다른 플래그를 합친 명령줄 전체에 걸린다. `"`마다 역슬래시가 하나씩 붙는 이스케이프도 길이를 늘린다. 한글은 UTF-16 한 단위이므로 글자 수 기준으로는 영문과 같다(문서의 "characters ... Unicode" 서술에 근거한 해석).
- 본문 길이가 가변인 에이전트 보고에서 "인자로 넘긴다"는 방식은 약 3만 자에서 반드시 막힌다. 길이에 상한이 없는 내용은 파일로 두고 경로만 넘기는 것이 구조적으로 안전하다(Microsoft의 우회 권고와 같은 방향).

### Gaps
- 한계 바로 아래(예: 32,000자)에서의 동작과, `orca.exe` 런처가 Electron 본체를 다시 띄울 때 경로가 길어져 실효 한계가 얼마나 줄어드는지는 측정하지 않았다.

## 4. PowerShell 5.1에서 어떤 우회가 믿을 만한가? (파일에서 읽은 변수, here-string, `\"`/`""` 이스케이프, `--%`, base64, `.cmd` 대신 `.exe` 직접 호출, Git Bash)

### Takeaway
5.1에서 "파일에서 읽은 변수"와 "here-string"은 PowerShell 구문 문제만 해결하고 `"`는 보존하지 못한다. `"`와 줄바꿈을 둘 다 보존한 것은 (a) 명령줄을 직접 조립해 `ProcessStartInfo.Arguments`로 넘기기, (b) 작은 Node 스크립트가 파일을 읽어 `spawnSync(exe, [인자 배열])`로 넘기기, (c) Git Bash의 `"$(cat file)"` 세 가지였고, 모두 `.exe`를 직접 부를 때만 성립한다. 가장 튼튼한 것은 본문을 인자로 넘기지 않고 파일 경로만 넘기는 것이다.

### Cited Findings
- here-string의 보장 범위는 PowerShell 문자열 리터럴까지다: "A here-string is a single-quoted or double-quoted string surrounded by at signs (`@`). Quotation marks within a here-string are interpreted literally." / "In single-quoted here-strings, variables are interpreted literally and reproduced exactly." / 형식 조건 "begins with the opening mark followed by a newline", "ends with a newline followed by the closing mark". — [about_Quoting_Rules (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_quoting_rules?view=powershell-5.1)
- PowerShell 수준의 따옴표 넣기(`""` 2배, 백틱)는 문자열 값을 만드는 방법일 뿐이다: "Or, double the quotation marks around a double-quoted phrase." / "To force PowerShell to interpret a double quotation mark literally, use a backtick character." — [about_Quoting_Rules (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_quoting_rules?view=powershell-5.1)
- `--%`의 한계: "When it encounters a stop-parsing token, PowerShell treats the remaining characters in the line as a literal. The only interpretation it performs is to substitute values for environment variables that use standard Windows notation, such as `%USERPROFILE%`." / "The stop-parsing token is effective only until the next newline or pipeline character. You can't use the line continuation character (`` ` ``) to extend its effect or use a command delimiter (`;`) to terminate its effect." / "Other than `%variable%` environment-variable references, you can't embed any other dynamic elements in the command. Escaping a `%` character as `%%`, the way you can do inside batch files, isn't supported. `%<name>%` tokens are invariably expanded." / "You can't use stream redirection (like `>file.txt`)". — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)
- 올바른 인코딩 알고리즘(ArgvQuote): 따옴표 앞 역슬래시 n개는 2n+1개로 만들고 따옴표를 붙이며, 인자 끝의 역슬래시 n개는 2n개로 만든 뒤 닫는 따옴표를 붙인다. "We can then pass the resulting string as the lpCommandLine parameter to CreateProcess and be confident that the child process will decode each argument to exactly the arguments we were initially given." — [Microsoft, "Everyone quotes command line arguments the wrong way"](https://learn.microsoft.com/en-us/archive/blogs/twistylittlepassagesallalike/everyone-quotes-command-line-arguments-the-wrong-way)
- `[로컬 실측]` PowerShell 5.1 → `node.exe` 직접 호출, 본문 종류별 결과(OK = 6개 인자가 원본과 완전히 같음):

  | 방법 | 따옴표 없는 여러 줄 | `<a href="...">` 3,000자 | 따옴표 안에 공백 | 역슬래시+따옴표, 끝 `\` | 한글+따옴표 | 9,000자 |
  |---|---|---|---|---|---|---|
  | 변수 그대로 `--body $body` | OK | 실패(따옴표 2자 탈락, 인자 수는 유지) | 실패(10개로 분할) | 실패 | 실패(9개로 분할) | 실패(7개로 분할) |
  | here-string 리터럴 그대로 | (미시험) | 실패(같은 `<a href="...">` 문장의 73자 판으로 시험. 변수와 동일하게 따옴표 2자 탈락. `\"` 치환 후에는 OK) | (미시험) | (미시험) | (미시험) | (미시험) |
  | `"` → `\"` (앞 역슬래시 2배 포함, 끝 역슬래시는 그대로) | OK | OK | OK | 실패(뒤 플래그가 본문에 흡수, 인자 2개) | OK | OK |
  | 위 + 끝 역슬래시 2배 | OK | OK | OK | OK | OK | OK |
  | `"` → `""` | OK | OK | OK | 실패(11개로 분할) | OK | OK |
  | `ProcessStartInfo.Arguments`에 직접 조립(모든 인자를 ArgvQuote 방식으로 항상 따옴표 처리) | OK | OK | OK | OK | OK | OK |

- `[로컬 실측]` "`\"` + 끝 역슬래시 2배" 방식도 5.1에서는 완전하지 않다. `'{"k":"v w"}'`에 적용하면 `["{\"k\":\"v","w\"}"]` 두 인자로 쪼개졌다. 공백이 따옴표 개수 홀수 위치에만 있으면 5.1이 인자 전체를 따옴표로 감싸지 않기 때문이다(1번 항목의 규칙). 공백이 없는 인자 `'nospace\'`에 끝 역슬래시 2배를 적용하면 `nospace\\`로 역슬래시가 실제로 2개 도착했다. 즉 이 방식은 "따옴표 밖에 공백이 있는 보통 문장"에서만 맞는다.
- `[로컬 실측]` `ProcessStartInfo.Arguments` 직접 조립은 위 9종에 더해 JSON(`{"k":"v w","n":[1,2]}`), `"a b"`, 빈 문자열, CRLF 본문까지 12종 전부 OK였다. 사용한 핵심 코드:

  ```powershell
  function Quote-Arg([string]$s) {
    $s = [regex]::Replace($s, '(\\*)"', '$1$1\"')
    $s = [regex]::Replace($s, '(\\+)\z', '$1$1')
    return '"' + $s + '"'
  }
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exe
  $psi.Arguments = (($argv | ForEach-Object { Quote-Arg $_ }) -join ' ')
  $psi.UseShellExecute = $false
  $p = [System.Diagnostics.Process]::Start($psi); $p.WaitForExit()
  ```

- `[로컬 실측]` 한 줄 리터럴: `node echo.js --body 'She said \"hello big world\" ok' ...` OK. `node echo.js --% --body "She said \"hello big world\" ok" --task-id t1 --outcome succeeded` OK. `node echo.js --body "She said ""hello big world"" ok" ...`는 실패(8개로 분할).
- `[로컬 실측]` Node 래퍼: `spawnSync(process.execPath, [echo, '--body', body, '--task-id', 't1', '--outcome', 'succeeded'])`(셸 없음)는 40,000자를 뺀 8종 전부 OK. PowerShell 명령줄에는 `node wrapper.js`만 나오므로 PowerShell 버전과 무관하다.
- `[로컬 실측]` Git Bash: `node echo.js --body "$(cat p.txt)" --task-id t1 --outcome succeeded`는 40,000자를 뺀 8종 전부 OK. 인용 부호를 붙인 heredoc(`<<'EOF'`)으로 만든 본문(`"`, `$HOME`, 백틱, `%` 포함)도 OK. 같은 명령을 `.cmd` 심에 쓰면 줄바꿈에서 잘렸다.
- `[로컬 실측]` `.exe` 직접 호출은 필요조건이다. `.cmd` 심을 거치면 위의 어떤 방법도 여러 줄 본문을 보존하지 못했다(2번 항목).
- `[로컬 실측]` Orca CLI 1.4.224의 `orca orchestration send --help`에는 `--body-file`이나 stdin 옵션이 없다. 대신 `--report-path <path>` ("Report path to include in orchestration payload JSON"), `--files-modified <csv>`, `--phase <text>` 옵션이 있고, 도움말 Notes에 "Prefer --task-id/--dispatch-id/etc. over raw --payload JSON in worker commands; PowerShell strips JSON quotes easily."와 "On Windows PowerShell, quote group addresses such as --to "@all" or --to "@worktree:<id>"."가 적혀 있다.

### Inferences
- 방법별 정리(5.1, 대상이 MSVC 규칙을 따르는 `.exe`일 때):
  - `"` 보존 X, 줄바꿈 보존 O: 변수 그대로, here-string 그대로.
  - `"` 보존 조건부, 줄바꿈 보존 O: `\"` 치환, `""` 치환. 역슬래시, 끝 문자, 공백 위치에 따라 깨진다.
  - `"` 보존 O, 줄바꿈 보존 X: `--%`(한 줄 전용, 변수 사용 불가, `%이름%`은 확장됨).
  - `"` 보존 O, 줄바꿈 보존 O: `ProcessStartInfo.Arguments` 직접 조립, Node 래퍼(`spawnSync` 배열, 셸 없음), Git Bash `"$(cat file)"`.
  - 해당 없음: base64. 대상 CLI가 디코드 옵션을 제공해야 쓸 수 있는데 Orca에는 없다. 래퍼가 디코드해 다시 인자로 넘기는 구조라면 결국 위의 래퍼 방식과 같다.
- 본문에 어떤 문자가 올지 모르는 에이전트 보고에는 "이스케이프 규칙을 지켜라"보다 "본문은 파일 쓰기 도구로 파일에 쓰고, 명령줄에는 경로와 짧은 한 줄 요약만 넣어라"가 맞다. Orca에는 이미 `--report-path`가 있으므로 `--body`는 따옴표·줄바꿈 없는 짧은 한 줄로 두고 상세는 파일로 넘길 수 있다. 이 방식은 PowerShell 버전, 셸 종류, 길이 한계 세 가지 모두와 무관하다.
- 본문 전체를 꼭 `--body`로 넘겨야 한다면, PowerShell 버전에 따라 결과가 달라지지 않는 것은 래퍼 스크립트(Node `spawnSync` 배열 또는 `ProcessStartInfo.Arguments` 직접 조립)다. 5.1용 `\"` 치환은 7.3+에서 이중 이스케이프가 되므로 규칙으로 삼기 어렵다.
- 어떤 방법이든 전송 후 되읽어 확인하는 단계가 필요하다. 5.1의 따옴표 탈락은 오류 없이 성공으로 끝난다.
- Git Bash의 `$(cat file)`은 끝의 줄바꿈을 떼어 내고, MSYS는 `/`로 시작하는 인자를 Windows 경로로 바꿀 수 있다. 둘 다 이번 실측 본문에는 해당 사례가 없어 관찰하지 못했고 출처도 확보하지 못했다(일반적으로 알려진 동작이라 주의 사항으로만 적는다).
- PowerShell에서 `bash`라고 치면 이 PC에서는 `C:\WINDOWS\system32\bash.exe`(WSL 런처)가 잡힌다(`Get-Command bash` 실측). "Git Bash를 써라"는 규칙은 PowerShell 안에서 `bash -c`를 부르라는 뜻이 되어서는 안 되고, 에이전트의 Bash 도구를 쓰라는 뜻이어야 한다.

### Gaps
- PowerShell 7.3+에서 위 방법들이 어떻게 동작하는지 실측하지 못했다. 문서상 `.exe` 대상이면 변수 그대로 넘겨도 따옴표가 보존되어야 하지만 확인하지 않았다.
- `Start-Process -ArgumentList`는 시험하지 않았다. 7.x 문서가 우회 수단으로 언급하지만 5.1에서 배열 요소를 어떻게 이어 붙이는지 확인하지 못했다.
- 실제 `orca.exe`에 대해서는 어떤 방법도 시험하지 않았다(실제 메시지가 전송되므로). `node.exe`에서 얻은 결과가 `orca.exe` 런처에도 그대로 성립하는지는 미확인이다.
- `--report-path`로 넘긴 파일을 받는 쪽(총괄)이 실제로 읽는 흐름인지, 경로가 payload에 어떤 형태로 실리는지는 확인하지 않았다.

## 5. CLI 설계 지침은 길거나 구조화된 입력을 어떻게 받으라고 권하는가? (stdin `-`, `--body-file`/`-F`, `@file`)

### Takeaway
널리 인용되는 지침과 주요 CLI는 긴 입력을 인자가 아니라 파일이나 표준 입력으로 받는 경로를 함께 제공한다. `gh`는 `-F/--body-file`(`-`이면 stdin), `git commit`은 `-F <file>`(`-`이면 stdin)을 둔다. Microsoft도 긴 명령줄의 해법으로 "매개변수를 파일에 담고 파일 이름을 넘기라"고 안내한다.

### Cited Findings
- clig.dev: "If input or output is a file, support `-` to read from `stdin` or write to `stdout`." / "This lets the output of another command be the input of your command and vice versa, without using a temporary file." — [Command Line Interface Guidelines](https://clig.dev/)
- clig.dev: "Prefer flags to args." / 비밀 값에 대해 "Do not read secrets directly from flags." "Consider accepting sensitive data only via files, e.g. with a `--password-file` flag, or via `stdin`." — [Command Line Interface Guidelines](https://clig.dev/)
- clig.dev: 파이프 입력을 기다리는 명령에 대해 "If your command is expecting to have something piped to it" ... "display help immediately and quit." (요약 도구가 두 조각으로만 돌려주어 사이 문구는 확인하지 못했다) / "Only use prompts or interactive elements if `stdin` is an interactive terminal (a TTY)." — [Command Line Interface Guidelines](https://clig.dev/)
- GitHub CLI: `-b, --body <string>` "Supply a body. Will prompt for one otherwise." / `-F, --body-file <file>` "Read body text from file (use "-" to read from standard input)". — [gh issue create 매뉴얼](https://cli.github.com/manual/gh_issue_create)
- git: `-F <file>`, `--file=<file>` "Take the commit message from <file>. Use - to read the message from the standard input." / `-m <msg>` "Use <msg> as the commit message. If multiple `-m` options are given, their values are concatenated as separate paragraphs." — [git-commit 문서](https://git-scm.com/docs/git-commit)
- Microsoft: "Modify programs that require long command lines so that they use a file that contains the parameter information, and then include the name of the file in the command line." — [Command prompt line string limitation](https://learn.microsoft.com/en-us/troubleshoot/windows-client/shell-experience/command-line-string-limitation)
- PowerShell 문서의 배치 파일 경고도 같은 방향이다: "untrusted input should be passed another way." — [about_Parsing (5.1)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_parsing?view=powershell-5.1)

### Inferences
- Orca CLI의 `orchestration send`에 `--body-file <path>`(그리고 `-`로 stdin)를 추가해 달라고 요청하는 것이 근본 해결이다. 현재 있는 `--report-path`는 본문 대체가 아니라 payload에 경로를 싣는 옵션이므로 용도가 다르다.
- clig.dev에는 "여러 줄 본문은 파일로 받으라"는 문장이 직접 있지는 않다. 근거는 `-`/stdin 지원 권고와 비밀 값의 파일 전달 권고에서 유추한 것이다.

### Gaps
- `curl -d @file` 문서는 가져오지 않았다. `@file` 관례의 1차 출처는 이 노트에 없다.
- Orca 프로젝트에 `--body-file` 요청이나 관련 이슈가 이미 있는지 찾아보지 않았다.

## 6. AI 코딩 에이전트 벤더(Claude Code, OpenCode, Codex CLI, Cursor)는 Windows 셸 따옴표 문제와 완화책을 어떻게 문서화하고 있는가?

### Takeaway
Claude Code 공식 문서는 PowerShell 도구가 `pwsh.exe`를 우선 쓰고 없으면 5.1로 내려간다고만 밝히며, 네이티브 인자의 따옴표 문제에 대한 지침은 문서 본문에 없다. 다만 변경 기록(v2.1.89)에 5.1 인자 분할을 겨냥한 권한 강화가 있었다는 보고가 있다. Codex 쪽은 같은 부류의 문제가 이슈로 올라왔으나 관리자가 "모델에 학습된 행동"이라며 닫았다. OpenCode와 Cursor에 대해서는 믿을 만한 출처를 찾지 못했다.

### Cited Findings
- Claude Code: "On Windows, Claude Code auto-detects `pwsh.exe` for PowerShell 7+ with a fallback to `powershell.exe` for PowerShell 5.1. When the tool is enabled, Claude treats PowerShell as the primary shell. The Bash tool remains available for POSIX scripts when Git Bash is installed." — [Claude Code Tools reference](https://code.claude.com/docs/en/tools-reference)
- Claude Code: "The PowerShell tool lets Claude run PowerShell commands natively. On Windows, this means commands run in PowerShell instead of routing through Git Bash." / "**Windows with Git Bash installed**: the tool is on by default for claude.ai and Console accounts; ... or `0` to turn it off." — [Claude Code Tools reference](https://code.claude.com/docs/en/tools-reference)
- Claude Code의 5.1 관련 기술은 인코딩에 한정된다: "Before v2.1.214, `>` on PowerShell 5.1 wrote UTF-16LE files, non-ASCII piped input arrived as `?`, and Python scripts could crash with a `UnicodeEncodeError` when printing non-ASCII characters." 가져온 페이지에서 `here-string`이라는 단어는 한 번도 나오지 않았다. — [Claude Code Tools reference](https://code.claude.com/docs/en/tools-reference)
- 문서 누락을 지적한 이슈: 제목 "[DOCS] PowerShell tool docs omit PS 5.1 quoted-whitespace prompt behavior", 2026-04-01 개설. 인용된 변경 기록(v2.1.89): "PowerShell tool on Windows: external-command arguments containing both a double-quote and whitespace now prompt instead of auto-allowing (PS 5.1 argument-splitting hardening)". 2026-08-14 "not planned"로 자동 종료. — [anthropics/claude-code #41801](https://github.com/anthropics/claude-code/issues/41801) (변경 기록 원문은 직접 대조하지 않았다.)
- Claude Code에서 셸 구문 혼동으로 생긴 조용한 손상: 제목 "[MODEL] Uses PowerShell here-string (@'...'@) inside the Bash tool on Windows, silently corrupting a git commit message", 2026-06-03, Windows 11, Claude Code 2.1.161. 결과 "The resulting commit message had a stray `@` line **prepended and appended**", "The command exited 0, so nothing flagged the corruption." 제안된 완화: "In the Bash tool, use `-F <file>`, repeated `-m` flags, or a proper bash heredoc for multi-line commit messages." / "Ideally it should also self-verify the commit message (e.g. `git log -1`) when the message is multi-line or quoting-sensitive." 2026-08-12 "not planned"로 종료. — [anthropics/claude-code #65162](https://github.com/anthropics/claude-code/issues/65162)
- Codex CLI: 제목 "Agent intermittently emits PowerShell-only syntax and fragile quoting", 2026-01-21 개설, 2026-02-02 종료. "Quoted multi-word arguments do not survive `cmd.exe /c "<line>"` reliably" / "`<`, `>`, `<<`, `|`, `&`, `^`, parentheses, etc. are treated as CMD operators." / "Inline patterns like `python -c` with embedded quoting or heredoc-like tokens fail." 보고자의 우회: "push anything non-trivial into a helper `.ps1`", "it only invokes a pinned `powershell.exe` and only `-File .codex_tmp\*.ps1`". 관리자 답변: "The behaviors you're describing are trained into the model. They're not under the control of the Codex harness." — [openai/codex #9581](https://github.com/openai/codex/issues/9581)
- `[세션 관찰]` 이 조사를 수행한 Claude Code 세션의 PowerShell 도구 설명에는 여러 줄 문자열을 네이티브 실행 파일에 넘길 때 작은따옴표 here-string(`git commit -m @'...'@`)을 쓰라는 안내와, `-`·`@` 등이 든 인자에는 `--%`를 쓰라는 안내가 들어 있다. 내장 `"`가 5.1에서 탈락한다는 언급은 없다. (도구 설명은 공개 URL이 없어 링크를 달지 못했다.)

### Inferences
- 벤더가 제공하는 기본 안내(here-string)는 "PowerShell이 문자열을 올바르게 읽는다"까지만 보장한다. 5.1에서 그 문자열이 `.exe`에 온전히 도착하는지는 별개이며, 4번 항목 실측에서 here-string 그대로는 `"`가 탈락했다. 본문에 `"`가 들어갈 수 있는 작업에서는 벤더 기본 안내만으로 부족하다.
- 벤더 측의 실질 완화는 문서화보다 하네스 동작(따옴표와 공백이 함께 있으면 승인 요청)으로 들어가 있다. 무인 워커에서는 이 승인 요청에 답할 사람이 없으므로, 그런 명령 형태 자체를 피하는 규칙이 필요하다.
- 여러 사례에서 공통으로 제시된 우회는 "내용을 파일에 쓰고 파일을 참조한다"와 "전송 후 되읽어 확인한다"이다.

### Gaps
- OpenCode(sst/opencode)의 Windows 따옴표 관련 문서나 이슈를 찾지 못했다. 검색 1회에서 해당 저장소 결과가 나오지 않았다.
- Cursor에 대해서는 조사하지 못했다.
- Claude Code 변경 기록 v2.1.89 원문과 PowerShell 권한 문서(`/docs/en/permissions#powershell`)는 직접 읽지 않았다.
- 검색 요약에 Codex의 명령 안전성 판정기가 `--%`를 PowerShell과 다르게 해석했다는 보안 권고(CVE-2026-19591, cve.threatint.com)가 나왔으나 원문을 확인하지 않았다. 사실 여부 미확인으로 둔다.
- claudeissues.com의 "66523 bug"(여러 줄 here-string이 든 도구 호출이 "malformed"로 실패한다는 보고)는 검색 요약으로만 보았고 원 이슈를 확인하지 않았다.

## 7. LLM 에이전트가 긴 셸 인자의 따옴표를 자주 틀린다는 근거, 그리고 파일 쓰기 도구로 내용을 파일에 쓰는 편이 더 믿을 만하다는 근거가 있는가?

### Takeaway
정량 연구는 찾지 못했다. 다만 Anthropic의 엔지니어링 글이 "이스케이프 부담이 있는 형식은 모델이 틀리기 쉽다"는 설계 원칙을 명시하고, 벤더 관리자의 발언과 여러 이슈가 같은 실패 유형(구문 혼동, 조용한 손상, 하네스의 명령 거부)과 같은 우회(파일에 쓰고 경로로 넘김)를 반복해서 보여 준다. 근거 수준은 "원칙 1건 + 사례 다수"다.

### Cited Findings
- 설계 원칙: "Writing code inside JSON (compared to markdown) requires extra escaping of newlines and quotes." / "Keep the format close to what the model has seen naturally occurring in text on the internet." / "Make sure there's no formatting "overhead" such as having to keep an accurate count of thousands of lines of code, or string-escaping any code it writes." — [Anthropic, "Building effective agents"](https://www.anthropic.com/engineering/building-effective-agents)
- 같은 글의 도구 설계 원칙: "Poka-yoke your tools. Change the arguments so that it is harder to make mistakes." 사례로 "we found that the model would make mistakes with tools using relative filepaths after the agent had moved out of the root directory. To fix this, we changed the tool to always require absolute filepaths—and we found that the model used this method flawlessly." — [Anthropic, "Building effective agents"](https://www.anthropic.com/engineering/building-effective-agents)
- 따옴표·구문 실수가 모델 행동이라는 벤더 측 발언: "The behaviors you're describing are trained into the model. They're not under the control of the Codex harness." — [openai/codex #9581](https://github.com/openai/codex/issues/9581)
- 모델이 셸 구문을 섞어 쓰고 종료 코드 0으로 조용히 손상된 사례: "The command exited 0, so nothing flagged the corruption." — [anthropics/claude-code #65162](https://github.com/anthropics/claude-code/issues/65162)
- 인라인 heredoc 방식이 하네스에서 거부되어 파일 방식으로 바꾼 사례: 제목 "Phase 4/6 prescribe a command-substitution heredoc form some harness classifiers reject outright"(2026-07-31). "this exact invocation is rejected outright by the Bash tool's static command classifier", "it never reaches the shell." 우회: "Write the body with the `Write` tool to a scratch path inside the working directory, then pass it by file" / "`--body-file` / `-F` avoid command substitution entirely". — [Stephenson-Software/create-dev-loop #91](https://github.com/Stephenson-Software/create-dev-loop/issues/91)
- Orca CLI 스스로도 같은 실패를 전제로 안내한다: "Prefer --task-id/--dispatch-id/etc. over raw --payload JSON in worker commands; PowerShell strips JSON quotes easily." — `[로컬 실측]` `orca orchestration send --help` (1.4.224)
- 커뮤니티 에이전트 스킬 문서 다수가 `gh`의 제목·본문에 백틱, `$`, `!`, `\`가 있으면 인라인 `--body` 대신 파일과 `--body-file`을 쓰라고 적는다(검색 요약으로만 확인한 2차 자료). — [agency-lang `gh-pr-and-issues.md`](https://cdn.jsdelivr.net/npm/agency-lang@0.10.0/stdlib/agents/skills/coding/gh-pr-and-issues.md)

### Inferences
- 긴 본문을 셸 명령 안에 넣으면 모델이 한 번에 지켜야 할 규칙이 세 겹이 된다: 도구 호출 JSON의 이스케이프, 셸의 따옴표 규칙, 대상 프로그램의 명령줄 해석 규칙. 파일 쓰기 도구는 이 가운데 뒤의 둘을 없앤다. 사고 사례의 "뒤 플래그를 본문 문자열 안에 넣음"은 이 겹침에서 나오는 전형적인 실수로 볼 수 있다.
- 5.1에서는 모델이 따옴표를 완벽하게 써도 실패한다(1번, 4번 항목 실측). 따라서 "따옴표를 조심해서 쓰라"는 규칙은 원인의 절반만 다룬다. 규칙의 문장은 "긴 텍스트나 `"`·줄바꿈이 든 텍스트를 명령줄 인자로 넣지 않는다. 파일 쓰기 도구로 파일에 쓰고 경로를 넘긴다. 전송 후 되읽어 확인한다"가 되어야 한다.
- 에이전트용 규칙에 넣을 만한 구체 조건: (1) 인자에 줄바꿈이나 `"`가 있으면 인라인 금지, (2) `.cmd`/`.bat` 경유 금지, (3) 길이 상한 없는 내용은 항상 파일, (4) 성공 판정은 종료 코드가 아니라 되읽기.

### Gaps
- LLM 에이전트의 셸 따옴표 오류율을 측정한 연구나 벤치마크를 찾지 못했다. "자주 틀린다"는 것은 사례와 벤더 발언에 근거한 정성 판단이다.
- 파일 쓰기 도구 방식과 인라인 방식의 성공률을 비교한 자료도 찾지 못했다.
- SWE-agent 등 에이전트-컴퓨터 인터페이스 연구가 이 주제를 다루는지 확인하지 않았다.
- 커뮤니티 스킬 문서들은 검색 요약으로만 보았고 원문을 읽지 않았다.
