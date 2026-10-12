<#
.SYNOPSIS
  이 PC를 Orca Pod Kit 환경으로 준비한다. PC마다 한 번 실행한다.

.DESCRIPTION
  Claude Code와 OpenCode가 이미 설치된 Windows PC에서 실행한다.
  하는 일: 준비물 확인, Orca 확인(요청하면 설치), 기존 설정 백업, Orca CLI를 PATH에 추가,
  Orca 실행, Orca 자산이 사용자 전역에 설치돼 있지 않은지 확인, 사람이 직접 해야 하는 설정 안내.
  관리자 권한은 필요 없다. 무엇이 바뀌는지는 docs/setup-guide.md의 "이 PC에서 바뀌는 것"에 있다.

  정책: Orca 스킬/훅/플러그인은 사용자 전역(~/.claude/skills, ~/.config/opencode/plugins,
  ~/.orca/)에 설치하지 않는다. 프로젝트마다 필요한 때에 그 프로젝트 한정으로 둔다.
  이 스크립트는 Orca 자산이 전역에 들어 있지 않은지 검사만 한다.

.PARAMETER InstallOrca
  Orca가 없으면 공식 릴리스에서 설치 파일을 받아 서명을 확인하고 설치한다. 없으면 설치 방법만 안내하고 멈춘다.

.PARAMETER NoPath
  Orca CLI 폴더를 사용자 PATH에 추가하지 않는다.

.PARAMETER NoSkills
  사용하지 않는다. 정책상 Orca 스킬은 자동 설치하지 않는다. 호환을 위해 남겨 둔다.

.PARAMETER NoBackup
  OpenCode 설정 폴더와 Claude Code 전역 설정을 백업하지 않는다.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File setup\setup-pc.ps1 -InstallOrca
#>
[CmdletBinding()]
param(
    [switch]$InstallOrca,
    [switch]$NoPath,
    [switch]$NoSkills,
    [switch]$NoBackup
)

. (Join-Path $PSScriptRoot 'common.ps1')
$ProgressPreference = 'SilentlyContinue'

function Stop-Setup([string]$Message) {
    Write-Host ''
    Write-Host "중단: $Message" -ForegroundColor Red
    exit 1
}

# ---------------------------------------------------------------- 1. 준비물
Write-Step '1/7 준비물 확인'

$git = Get-ToolVersion 'git'
if ($git) { Add-Result ok 'git' $git } else { Add-Result fail 'git' '없음. https://git-scm.com 에서 설치한다.' }

$nodeMajor = Get-NodeMajor
if ($nodeMajor -ge 18) { Add-Result ok 'Node.js' (Get-ToolVersion 'node') }
elseif ($nodeMajor -gt 0) { Add-Result fail 'Node.js' ("{0}. 18 이상이 필요하다." -f (Get-ToolVersion 'node')) }
else { Add-Result fail 'Node.js' '없음. 편집 가드와 Orca 스킬 설치에 필요하다. https://nodejs.org 에서 설치한다.' }

if (Get-Command 'npx' -ErrorAction SilentlyContinue) { Add-Result ok 'npx' '있음' }
else { Add-Result fail 'npx' '없음. Node.js와 함께 설치된다.' }

$claude = Get-ToolVersion 'claude'
if ($claude) { Add-Result ok 'Claude Code' $claude }
else { Add-Result fail 'Claude Code' '없음. 이 키트는 Claude Code가 설치돼 있다고 가정한다.' }

$opencode = Get-ToolVersion 'opencode'
if ($opencode) { Add-Result ok 'OpenCode' $opencode }
else { Add-Result fail 'OpenCode' '없음. 이 키트는 OpenCode가 설치돼 있다고 가정한다.' }

if ((Get-FailureCount) -gt 0) { Stop-Setup '준비물이 빠져 있다. 위 [실패] 항목을 해결하고 다시 실행한다.' }

# ---------------------------------------------------------------- 2. 백업
Write-Step '2/7 기존 설정 백업'
# Orca는 처음 실행될 때 OpenCode 설정 폴더에 상태 플러그인을, Claude Code 전역 설정에 상태 훅을 넣는다.
# 그 전에 원래 상태를 남겨 둔다. 이 키트는 사용자 전역에 Orca 자산을 두지 않는 정책이므로,
# 백업은 Orca가 우리 키트와 무관하게 추가하는 훅을 나중에 제거할 때 쓸 수 있게 보존한다.
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$openCodeDir = Get-OpenCodeConfigDir
$claudeSettings = Join-Path (Get-ClaudeHome) 'settings.json'

if ($NoBackup) {
    Add-Result info '백업' '-NoBackup으로 건너뜀'
} else {
    if (Test-Path -LiteralPath $openCodeDir) {
        $orcaPlugin = Join-Path $openCodeDir 'plugins\orca-opencode-status.js'
        $existing = Get-ChildItem -LiteralPath (Split-Path -Parent $openCodeDir) -Directory -Filter 'opencode-backup-pre-orca-*' -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $orcaPlugin) {
            Add-Result info 'OpenCode 설정 백업' 'Orca 플러그인이 이미 들어 있어 건너뜀'
        } elseif ($existing) {
            Add-Result info 'OpenCode 설정 백업' ("이미 있음: {0}" -f $existing[0].FullName)
        } else {
            $dest = "$openCodeDir-backup-pre-orca-$stamp"
            & robocopy $openCodeDir $dest /E /XD node_modules /NFL /NDL /NJH /NJS /NP | Out-Null
            if ($LASTEXITCODE -lt 8) { Add-Result ok 'OpenCode 설정 백업' ("{0} (node_modules 제외)" -f $dest) }
            else { Add-Result warn 'OpenCode 설정 백업' ("robocopy 종료 코드 {0}. 직접 복사해 둔다." -f $LASTEXITCODE) }
        }
    } else {
        Add-Result info 'OpenCode 설정 백업' ("설정 폴더 없음: {0}" -f $openCodeDir)
    }

    if (Test-Path -LiteralPath $claudeSettings) {
        $bak = "$claudeSettings.pre-orca-pod-kit.bak"
        $hasOrcaHook = (Get-Content -LiteralPath $claudeSettings -Raw) -match 'agent-hooks'
        if ($hasOrcaHook) { Add-Result info 'Claude Code 전역 설정 백업' 'Orca 훅이 이미 들어 있어 건너뜀' }
        elseif (Test-Path -LiteralPath $bak) { Add-Result info 'Claude Code 전역 설정 백업' ("이미 있음: {0}" -f $bak) }
        else { Copy-Item -LiteralPath $claudeSettings -Destination $bak; Add-Result ok 'Claude Code 전역 설정 백업' $bak }
    } else {
        Add-Result info 'Claude Code 전역 설정 백업' '설정 파일 없음'
    }
}

# ---------------------------------------------------------------- 3. Orca
Write-Step '3/7 Orca 확인'
$orca = Find-OrcaCli
if (-not $orca) {
    if (-not $InstallOrca) {
        Add-Result fail 'Orca' '설치돼 있지 않다.'
        Write-Info '설치 방법 (둘 중 하나):'
        Write-Info '  1) 이 스크립트를 -InstallOrca 와 함께 다시 실행한다. 공식 릴리스에서 받아 서명을 확인하고 설치한다.'
        Write-Info '  2) https://onorca.dev/download 에서 직접 설치한 뒤 이 스크립트를 다시 실행한다.'
        Stop-Setup 'Orca가 필요하다.'
    }
    $url = 'https://github.com/stablyai/orca/releases/latest/download/orca-windows-setup.exe'
    $work = Join-Path $env:TEMP ("orca-pod-kit-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $installer = Join-Path $work 'orca-windows-setup.exe'
    Write-Info "내려받는 중: $url"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $installer
    } catch {
        Stop-Setup ("설치 파일을 받지 못했다: {0}" -f $_.Exception.Message)
    }
    # 서명이 유효하고 서명자가 Orca의 Windows 서명 기관(SignPath Foundation)일 때만 실행한다.
    $sig = Get-AuthenticodeSignature -LiteralPath $installer
    $signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '(서명 없음)' }
    if ($sig.Status -ne 'Valid' -or $signer -notmatch 'SignPath Foundation') {
        Stop-Setup ("설치 파일의 서명을 믿을 수 없다. 상태: {0}, 서명자: {1}. 실행하지 않았다. 파일: {2}" -f $sig.Status, $signer, $installer)
    }
    Add-Result ok 'Orca 설치 파일 서명' $signer
    Write-Info '설치하는 중 (관리자 권한 없이 사용자 계정에 설치된다)'
    $proc = Start-Process -FilePath $installer -ArgumentList '/S' -Wait -PassThru
    if ($proc.ExitCode -ne 0) { Stop-Setup ("설치 프로그램이 종료 코드 {0}으로 끝났다." -f $proc.ExitCode) }
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    $orca = Find-OrcaCli
    if (-not $orca) { Stop-Setup '설치는 끝났지만 Orca CLI를 찾지 못했다.' }
}
Add-Result ok 'Orca CLI' ("{0} ({1})" -f $orca, (& $orca --version 2>$null | Select-Object -First 1))

# ---------------------------------------------------------------- 4. PATH
Write-Step '4/7 Orca CLI를 PATH에 추가'
$binDir = Split-Path -Parent $orca
if ($NoPath) {
    Add-Result info '사용자 PATH' '-NoPath로 건너뜀. Orca 터미널 밖에서는 전체 경로로 부른다.'
} elseif (Get-Command 'orca' -ErrorAction SilentlyContinue) {
    Add-Result ok '사용자 PATH' '이미 orca 명령을 찾을 수 있다.'
} elseif (Test-UserPathContains $binDir) {
    Add-Result ok '사용자 PATH' '이미 들어 있다. 새로 연 터미널부터 orca 명령이 잡힌다.'
} else {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    $entries = @(($current -split ';') | Where-Object { $_ })
    [Environment]::SetEnvironmentVariable('Path', (($entries + $binDir) -join ';'), 'User')
    Add-Result ok '사용자 PATH' ("추가함: {0}. 새로 연 터미널부터 적용된다." -f $binDir)
}

# ---------------------------------------------------------------- 5. 실행
Write-Step '5/7 Orca 실행'
if (-not (Test-OrcaRuntimeReady $orca)) {
    Write-Info 'Orca를 여는 중'
    & $orca open 2>$null | Out-Null
    $deadline = (Get-Date).AddSeconds(60)
    while (-not (Test-OrcaRuntimeReady $orca) -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 2 }
}
if (Test-OrcaRuntimeReady $orca) { Add-Result ok 'Orca 런타임' 'ready' }
else { Add-Result warn 'Orca 런타임' '응답이 없다. Orca 앱을 직접 열고 doctor.ps1로 다시 확인한다.' }

# ---------------------------------------------------------------- 6. Orca 자산 전역 설치 검사
Write-Step '6/7 Claude Code Orca 자산 (전역 설치 안 함)'
$skillsDir = Join-Path (Get-ClaudeHome) 'skills'
$installedGlobalSkills = @('orca-cli', 'orchestration') | Where-Object { Test-Path -LiteralPath (Join-Path $skillsDir "$_\SKILL.md") }
if ($installedGlobalSkills) {
    Add-Result warn 'Orca 스킬' ("전역에 남아 있음: {0}. 새 정책(프로젝트마다 설치)과 어긋난다. docs\setup-guide.md 의 '전역 Orca 자산 정리' 절을 참고한다." -f ($installedGlobalSkills -join ', '))
} else {
    Add-Result ok 'Orca 스킬 전역 미설치' '새 정책(프로젝트마다 설치)에 부합한다.'
}
Add-Result info 'Orca 스킬 설치 방법' 'orca skills install --skill orca-cli --skill orchestration --agent claude-code --local 를 Orca 터미널 안, 필요한 프로젝트의 터미널에서 실행한다. --local을 빼면 전역 설치가 된다.'

# OpenCode Orca 상태 플러그인
$ocPlugin = Join-Path (Get-OpenCodeConfigDir) 'plugins\orca-opencode-status.js'
if (Test-Path -LiteralPath $ocPlugin) {
    Add-Result warn 'OpenCode Orca 상태 플러그인' '전역에 남아 있음. 새 정책과 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절 참고.'
} else {
    Add-Result ok 'OpenCode Orca 상태 플러그인' '전역 미설치. 새 정책에 부합한다.'
}

# Claude Code 전역 settings.json의 Orca hook / statusLine
$gs = Join-Path (Get-ClaudeHome) 'settings.json'
if (Test-Path -LiteralPath $gs) {
    $raw = Get-Content -LiteralPath $gs -Raw
    if ($raw -match '\.orca[\\/]agent-hooks' -or $raw -match '\$\{?HOME\}?[/\\]\.orca') {
        Add-Result warn 'Orca 훅 (Claude Code 전역 settings)' '전역에 남아 있음. 새 정책과 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절 참고.'
    } else {
        Add-Result ok 'Orca 훅 (Claude Code 전역 settings)' '전역 미설치. 새 정책에 부합한다.'
    }
} else {
    Add-Result info 'Orca 훅 (Claude Code 전역 settings)' 'settings.json이 없다.'
}

# ~/.orca 디렉터리
$orcaDir = Join-Path $env:USERPROFILE '.orca'
if (Test-Path -LiteralPath $orcaDir) {
    Add-Result warn '~/.orca 디렉터리' '전역에 남아 있음. 새 정책과 어긋난다. docs\setup-guide.md 의 "전역 Orca 자산 정리" 절 참고.'
} else {
    Add-Result ok '~/.orca 디렉터리' '전역 미설치. 새 정책에 부합한다.'
}

# ---------------------------------------------------------------- 7. 직접 할 일
Write-Step '7/7 사람이 직접 해야 하는 설정'
Write-Host '   아래 하나는 스크립트로 바꿀 수 없다. Orca 화면에서 직접 한다.' -ForegroundColor Yellow
Write-Info ''
Write-Info '  [필수] OpenCode를 auto 모드로 실행하게 한다.'
Write-Info '     Orca 왼쪽 아래 톱니바퀴(설정) -> 에이전트 -> "설치됨"의 OpenCode 행 오른쪽 화살표'
Write-Info '     -> "인수" 칸에 --auto 입력. 행의 실행 명령이 "opencode --auto"로 바뀌면 된 것이다.'
Write-Info '     하지 않으면 워커가 셸 명령 권한 질문에서 멈춘다.'
Write-Info ''
Write-Info '  자세한 설명과 화면 위치: docs\setup-guide.md 3장'

Write-Host ''
$fail = Get-FailureCount
$warn = Get-WarningCount
if ($fail -gt 0) {
    Write-Host ("끝. 실패 {0}건, 주의 {1}건. 위 항목을 해결한 뒤 setup\doctor.ps1로 확인한다." -f $fail, $warn) -ForegroundColor Red
    exit 1
}
Write-Host ("끝. 주의 {0}건." -f $warn) -ForegroundColor Green
Write-Host ('다음: 위 [필수] 설정을 하고, setup\new-project.ps1 -Path <프로젝트 폴더> 로 템플릿을 넣는다. 그 프로젝트의 Orca 터미널에서 orca skills install --skill orca-cli --skill orchestration --agent claude-code --local 를 실행한다. --local이 프로젝트 한정 설치다.')
exit 0