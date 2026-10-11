<#
.SYNOPSIS
  이 PC와(선택) 프로젝트 하나가 Orca Pod Kit 환경으로 갖춰졌는지 점검한다. 아무것도 바꾸지 않는다.

.DESCRIPTION
  정책: Orca 스킬/훅/플러그인은 사용자 전역(~/.claude/skills, ~/.config/opencode/plugins,
  ~/.orca/)에 두지 않는다. 프로젝트마다 그 프로젝트 폴더 안에만 둔다.
  따라서 전역에 남아 있으면 [실패]로 보고한다.

.PARAMETER Project
  함께 점검할 프로젝트 폴더. 생략하면 PC만 점검한다.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File setup\doctor.ps1 -Project C:\work\my-app
#>
[CmdletBinding()]
param([string]$Project)

. (Join-Path $PSScriptRoot 'common.ps1')

# ---------------------------------------------------------------- PC
Write-Step 'PC 점검'

foreach ($tool in @(@('git', 'git'), @('claude', 'Claude Code'), @('opencode', 'OpenCode'))) {
    $v = Get-ToolVersion $tool[0]
    if ($v) { Add-Result ok $tool[1] $v } else { Add-Result fail $tool[1] '없음' }
}

$nodeMajor = Get-NodeMajor
if ($nodeMajor -ge 18) { Add-Result ok 'Node.js' (Get-ToolVersion 'node') }
elseif ($nodeMajor -gt 0) { Add-Result fail 'Node.js' ("{0}. 18 이상이 필요하다." -f (Get-ToolVersion 'node')) }
else { Add-Result fail 'Node.js' '없음. 편집 가드가 동작하지 않는다.' }

$orca = Find-OrcaCli
if (-not $orca) {
    Add-Result fail 'Orca CLI' '없음. setup\setup-pc.ps1 -InstallOrca'
} else {
    Add-Result ok 'Orca CLI' ("{0} ({1})" -f $orca, (& $orca --version 2>$null | Select-Object -First 1))
    if (Get-Command 'orca' -ErrorAction SilentlyContinue) { Add-Result ok 'orca 명령 (PATH)' '이 터미널에서 찾을 수 있다.' }
    elseif (Test-UserPathContains (Split-Path -Parent $orca)) { Add-Result info 'orca 명령 (PATH)' '사용자 PATH에는 있다. 새로 연 터미널부터 잡힌다.' }
    else { Add-Result warn 'orca 명령 (PATH)' 'PATH에 없다. Orca 터미널 안에서는 상관없지만 밖에서는 전체 경로가 필요하다.' }

    if (Test-OrcaRuntimeReady $orca) { Add-Result ok 'Orca 런타임' 'ready' }
    else { Add-Result warn 'Orca 런타임' 'Orca 앱이 실행 중이 아니다. 워커를 쓰려면 Orca를 연다.' }
}

# Orca 자산이 사용자 전역에 남아 있으면 새 정책 위반이므로 [실패]로 본다.
$skillsDir = Join-Path (Get-ClaudeHome) 'skills'
foreach ($skill in @('orca-cli', 'orchestration')) {
    if (Test-Path -LiteralPath (Join-Path $skillsDir "$skill\SKILL.md")) {
        Add-Result fail "Claude Code 스킬 $skill (전역)" '사용자 전역에 설치돼 있다. 새 정책(프로젝트마다 설치)에 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절을 참고한다.'
    } else {
        Add-Result ok "Claude Code 스킬 $skill (전역 미설치)" '새 정책에 부합한다.'
    }
}

$claudeSettings = Join-Path (Get-ClaudeHome) 'settings.json'
$claudeRaw = ''
if (Test-Path -LiteralPath $claudeSettings) { $claudeRaw = Get-Content -LiteralPath $claudeSettings -Raw }
if ($claudeRaw -match '\.orca[\\/]agent-hooks') {
    Add-Result fail 'Orca 훅 (Claude Code 전역 settings)' '~/.orca/agent-hooks/ 를 가리키는 항목이 있다. 새 정책에 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절을 참고한다.'
} else {
    Add-Result ok 'Orca 훅 (Claude Code 전역 settings)' '전역에 없다. 새 정책에 부합한다.'
}

$openCodeDir = Get-OpenCodeConfigDir
if (Test-Path -LiteralPath (Join-Path $openCodeDir 'plugins\orca-opencode-status.js')) {
    Add-Result fail 'OpenCode Orca 상태 플러그인 (전역)' 'Orca가 OpenCode 설정 폴더에 넣은 플러그인이 있다. 새 정책에 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절을 참고한다.'
} else {
    Add-Result ok 'OpenCode Orca 상태 플러그인 (전역 미설치)' '새 정책에 부합한다.'
}

$orcaDir = Join-Path $env:USERPROFILE '.orca'
if (Test-Path -LiteralPath $orcaDir) {
    Add-Result fail '~/.orca 디렉터리 (전역)' '사용자 전역에 남아 있다. 새 정책에 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절을 참고한다.'
} else {
    Add-Result ok '~/.orca 디렉터리 (전역 미설치)' '새 정책에 부합한다.'
}

# Orca 설정은 Orca 내부 저장소에 있어 스크립트로 읽을 수 없다.
Add-Result warn 'OpenCode --auto (Orca 설정)' '스크립트로 확인할 수 없다. Orca 설정 -> 에이전트 -> OpenCode 행이 "opencode --auto"인지 직접 본다.'

# ---------------------------------------------------------------- 프로젝트
if ($Project) {
    Write-Step ("프로젝트 점검: {0}" -f $Project)
    if (-not (Test-Path -LiteralPath $Project)) {
        Add-Result fail '프로젝트 폴더' '없음'
    } else {
        $root = (Resolve-Path -LiteralPath $Project).Path
        $required = @(
            'CLAUDE.md', 'AGENTS.md', 'opencode.json',
            '.claude\settings.json', '.claude\hooks\lead-edit-guard.mjs', '.claude\hooks\lead-inbox-gate.mjs', '.claude\hooks\guard-check.mjs',
            'docs\lead\playbook.md', 'docs\lead\task-spec-template.md', 'docs\lead\ledger.md',
            'docs\lead\plan.md', 'docs\lead\decisions.md', 'docs\lead\project-checks.md'
        )
        $missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_)) })
        if ($missing.Count -eq 0) { Add-Result ok '템플릿 파일' ("{0}개 모두 있음" -f $required.Count) }
        else { Add-Result fail '템플릿 파일' ("없음: {0}" -f ($missing -join ', ')) }

        $settings = Join-Path $root '.claude\settings.json'
        if (Test-Path -LiteralPath $settings) {
            $raw = Get-Content -LiteralPath $settings -Raw
            try { $null = $raw | ConvertFrom-Json; $parsed = $true } catch { $parsed = $false }
            if (-not $parsed) { Add-Result fail '.claude\settings.json' 'JSON으로 읽히지 않는다.' }
            elseif ($raw -match 'lead-edit-guard\.mjs') { Add-Result ok '편집 가드 등록' '.claude\settings.json에 훅이 등록돼 있다.' }
            else { Add-Result warn '편집 가드 등록' '훅 등록이 없다. 총괄이 제품 코드를 고치는 것을 막아 주지 않는다.' }
            if ($parsed) {
                if ($raw -match 'lead-inbox-gate\.mjs') { Add-Result ok '수신 확인 훅 등록' '.claude\settings.json에 종료 훅이 등록돼 있다.' }
                else { Add-Result warn '수신 확인 훅 등록' '종료 훅 등록이 없다. 총괄이 읽지 않은 워커 보고를 두고 턴을 끝내도 붙잡지 않는다.' }
            }
        }

        if ((Test-Path -LiteralPath (Join-Path $root '.claude\hooks\guard-check.mjs')) -and $nodeMajor -ge 18) {
            Push-Location -LiteralPath $root
            try {
                $out = & node '.claude\hooks\guard-check.mjs' 2>$null
                $last = [string]($out | Select-Object -Last 1)
                if ($LASTEXITCODE -eq 0) { Add-Result ok 'guard-check' $last } else { Add-Result fail 'guard-check' $last }
            } finally { Pop-Location }
        }

        $oc = Join-Path $root 'opencode.json'
        if (Test-Path -LiteralPath $oc) {
            try {
                $cfg = Get-Content -LiteralPath $oc -Raw | ConvertFrom-Json
                if ($cfg.permission) { Add-Result ok 'opencode.json' '권한 설정이 있다.' }
                else { Add-Result warn 'opencode.json' 'permission 항목이 없다. 워커가 막아야 할 명령을 막지 못한다.' }
            } catch { Add-Result fail 'opencode.json' 'JSON으로 읽히지 않는다.' }
        }

        # 워커가 사람에게 물어보는 권한 규칙이 남았는지 본다. 워커 화면의 질문에는 아무도 답하지 못한다.
        # 같은 권한과 같은 패턴의 뒤쪽 규칙이 앞쪽 규칙을 대신하므로, 대신할 규칙이 없는 ask만 센다.
        if ((Test-Path -LiteralPath $oc) -and (Get-Command 'opencode' -ErrorAction SilentlyContinue)) {
            Push-Location -LiteralPath $root
            try {
                $agentName = 'build'
                # 5.1의 ConvertFrom-Json은 대소문자만 다른 키가 있으면 실패하므로 필요한 값만 찾아 읽는다.
                try {
                    $cfgText = (& opencode debug config 2>$null) -join "`n"
                    if ($cfgText -match '"default_agent"\s*:\s*"([^"]+)"') { $agentName = $Matches[1] }
                } catch { }
                $rules = $null
                try {
                    $agentText = (& opencode debug agent $agentName 2>$null) -join "`n"
                    $rules = @(($agentText.Substring($agentText.IndexOf('{')) | ConvertFrom-Json).permission)
                } catch { }
                if (-not $rules -or $rules.Count -eq 0) {
                    Add-Result info '워커 권한 (묻는 규칙)' ("확인하지 못했다. OpenCode 에이전트 '{0}'의 권한 목록을 읽지 못했다." -f $agentName)
                } else {
                    $asks = @()
                    for ($i = 0; $i -lt $rules.Count; $i++) {
                        $rule = $rules[$i]
                        if ($rule.action -ne 'ask') { continue }
                        $final = $rule
                        for ($k = $i + 1; $k -lt $rules.Count; $k++) {
                            if ($rules[$k].permission -eq $rule.permission -and $rules[$k].pattern -eq $rule.pattern) { $final = $rules[$k] }
                        }
                        $label = "{0} {1}" -f $rule.permission, $rule.pattern
                        if ($final.action -eq 'ask' -and $asks -notcontains $label) { $asks += $label }
                    }
                    if ($asks.Count -eq 0) { Add-Result ok '워커 권한 (묻는 규칙)' ("에이전트 '{0}'에 묻는 규칙이 없다." -f $agentName) }
                    else { Add-Result warn '워커 권한 (묻는 규칙)' ("에이전트 '{0}'에 묻는 규칙 {1}개: {2}. Orca의 --auto가 승인하지만, 없애려면 이 프로젝트의 opencode.json에 allow나 deny로 적는다." -f $agentName, $asks.Count, ($asks -join '; ')) }
                }
            } finally { Pop-Location }
        }

        $checks = Join-Path $root 'docs\lead\project-checks.md'
        # 템플릿의 안내 문구(영문 부분)가 그대로 남아 있으면 아직 채우지 않은 것이다.
        if ((Test-Path -LiteralPath $checks) -and ((Get-Content -LiteralPath $checks -Raw -Encoding UTF8) -match '`npm test`, `node --test`, `pytest`')) {
            Add-Result warn 'project-checks.md' '아직 비어 있다. 이 프로젝트의 테스트·빌드 명령으로 채운다.'
        }

        if (Get-Command 'git' -ErrorAction SilentlyContinue) {
            Push-Location -LiteralPath $root
            try {
                & git rev-parse --is-inside-work-tree 2>$null | Out-Null
                if ($LASTEXITCODE -ne 0) {
                    Add-Result warn 'git 저장소' '아니다. Orca는 git 저장소만 프로젝트로 등록한다.'
                } else {
                    $untracked = @(& git ls-files --others --exclude-standard -- CLAUDE.md AGENTS.md opencode.json .claude docs/lead 2>$null)
                    if ($untracked.Count -gt 0) { Add-Result warn 'git 추적' ("커밋되지 않은 템플릿 파일 {0}개. 새 워크트리에는 커밋된 파일만 따라간다." -f $untracked.Count) }
                    else { Add-Result ok 'git 추적' '템플릿 파일이 저장소에 들어 있다.' }
                }
            } finally { Pop-Location }
        }

        if ($orca -and (Test-OrcaRuntimeReady $orca)) {
            $repos = Invoke-OrcaJson $orca @('repo', 'list')
            $found = $false
            if ($repos -and $repos.ok) {
                foreach ($r in $repos.result.repos) { if (([string]$r.path).TrimEnd('\') -ieq $root.TrimEnd('\')) { $found = $true } }
            }
            if ($found) { Add-Result ok 'Orca 등록' '프로젝트로 등록돼 있다.' }
            else { Add-Result warn 'Orca 등록' '등록돼 있지 않다. orca repo add --path "<폴더>"' }
        }
    }
}

Write-Host ''
$fail = Get-FailureCount
$warn = Get-WarningCount
if ($fail -gt 0) { Write-Host ("실패 {0}건, 주의 {1}건" -f $fail, $warn) -ForegroundColor Red; exit 1 }
Write-Host ("실패 0건, 주의 {0}건" -f $warn) -ForegroundColor Green
exit 0