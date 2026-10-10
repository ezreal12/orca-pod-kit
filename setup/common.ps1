# Orca Pod Kit 스크립트가 함께 쓰는 함수. 다른 스크립트가 불러 쓴다(직접 실행하지 않는다).
# Windows PowerShell 5.1과 PowerShell 7에서 모두 동작하게 쓴다.

$script:KitRoot = Split-Path -Parent $PSScriptRoot
$script:TemplateDir = Join-Path $script:KitRoot 'template'
$script:Results = New-Object System.Collections.ArrayList

function Write-Step([string]$Text) { Write-Host ''; Write-Host "== $Text" -ForegroundColor Cyan }
function Write-Info([string]$Text) { Write-Host "   $Text" }

# 점검 결과 한 줄을 출력하고 모아 둔다. Level: ok, warn, fail, info
function Add-Result([string]$Level, [string]$Name, [string]$Detail) {
    $mark = @{ ok = '[확인]'; warn = '[주의]'; fail = '[실패]'; info = '[참고]' }[$Level]
    $color = @{ ok = 'Green'; warn = 'Yellow'; fail = 'Red'; info = 'Gray' }[$Level]
    Write-Host ("{0} {1}" -f $mark, $Name) -ForegroundColor $color -NoNewline
    if ($Detail) { Write-Host (": {0}" -f $Detail) } else { Write-Host '' }
    [void]$script:Results.Add([pscustomobject]@{ Level = $Level; Name = $Name; Detail = $Detail })
}

function Get-FailureCount { return @($script:Results | Where-Object { $_.Level -eq 'fail' }).Count }
function Get-WarningCount { return @($script:Results | Where-Object { $_.Level -eq 'warn' }).Count }

# 명령이 있으면 첫 줄 출력을, 없으면 $null을 돌려준다.
function Get-ToolVersion([string]$Command, [string[]]$Arguments = @('--version')) {
    $found = Get-Command $Command -ErrorAction SilentlyContinue
    if (-not $found) { return $null }
    try {
        $out = & $Command @Arguments 2>$null
        if ($LASTEXITCODE -ne 0 -and -not $out) { return '(버전 확인 실패)' }
        return ([string]($out | Select-Object -First 1)).Trim()
    } catch {
        return '(버전 확인 실패)'
    }
}

function Get-NodeMajor {
    $v = Get-ToolVersion 'node'
    if ($v -and $v -match '^v(\d+)\.') { return [int]$Matches[1] }
    return 0
}

# Orca CLI 실행 파일 경로를 찾는다. PATH에 없으면 기본 설치 위치를 본다.
function Find-OrcaCli {
    $onPath = Get-Command 'orca' -ErrorAction SilentlyContinue
    if ($onPath) { return $onPath.Source }
    $default = Join-Path $env:LOCALAPPDATA 'Programs\orca\resources\bin\orca.exe'
    if (Test-Path -LiteralPath $default) { return $default }
    return $null
}

function Get-OrcaBinDir { return (Join-Path $env:LOCALAPPDATA 'Programs\orca\resources\bin') }

# Orca CLI를 --json으로 불러 결과 객체를 돌려준다. 실패하면 $null.
function Invoke-OrcaJson([string]$Cli, [string[]]$Arguments) {
    try {
        $raw = & $Cli @Arguments '--json' 2>$null
        if (-not $raw) { return $null }
        return (($raw -join "`n") | ConvertFrom-Json)
    } catch {
        return $null
    }
}

function Test-OrcaRuntimeReady([string]$Cli) {
    $status = Invoke-OrcaJson $Cli @('status')
    return ($status -and $status.ok -and $status.result.runtime.state -eq 'ready')
}

function Get-OpenCodeConfigDir {
    if ($env:XDG_CONFIG_HOME) { return (Join-Path $env:XDG_CONFIG_HOME 'opencode') }
    return (Join-Path $env:USERPROFILE '.config\opencode')
}

function Get-ClaudeHome { return (Join-Path $env:USERPROFILE '.claude') }

function Test-UserPathContains([string]$Dir) {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (-not $current) { return $false }
    $want = $Dir.TrimEnd('\')
    foreach ($entry in ($current -split ';')) {
        if ($entry -and $entry.TrimEnd('\') -ieq $want) { return $true }
    }
    return $false
}

# 파일 두 개의 내용이 같은지 본다.
function Test-SameContent([string]$A, [string]$B) {
    return ((Get-FileHash -LiteralPath $A -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $B -Algorithm SHA256).Hash)
}
