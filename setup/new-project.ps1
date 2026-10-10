<#
.SYNOPSIS
  프로젝트 폴더에 Orca Pod Kit 템플릿(총괄·워커 역할 문서, 편집 가드, 워커 권한, 장부 양식)을 넣는다.

.DESCRIPTION
  template\ 아래 파일을 대상 폴더에 복사한다. 새 폴더와 기존 프로젝트 모두에 쓸 수 있다.
  이미 있는 파일은 덮어쓰지 않고 목록으로 알려 준다(-Force를 주면 원본을 .bak으로 남기고 덮어쓴다).
  git 저장소가 아니면 git init을 하고, Orca가 실행 중이면 프로젝트로 등록한다.

.PARAMETER Path
  템플릿을 넣을 프로젝트 폴더. 없으면 만든다.

.PARAMETER Force
  이미 있는 파일을 덮어쓴다. 원본은 <파일>.bak-<시각>으로 남긴다.

.PARAMETER NoGuard
  편집 가드를 걸지 않는다. 가드 파일은 복사하되 .claude\settings.json에 훅 등록을 넣지 않는다.

.PARAMETER NoGit
  git init과 첫 커밋을 하지 않는다.

.PARAMETER NoRegister
  Orca에 프로젝트로 등록하지 않는다.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File setup\new-project.ps1 -Path C:\work\my-app
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Path,
    [switch]$Force,
    [switch]$NoGuard,
    [switch]$NoGit,
    [switch]$NoRegister
)

. (Join-Path $PSScriptRoot 'common.ps1')

if (-not (Test-Path -LiteralPath $script:TemplateDir)) {
    Write-Host "중단: 템플릿 폴더가 없다: $script:TemplateDir" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path -LiteralPath $Path)) { New-Item -ItemType Directory -Path $Path -Force | Out-Null }
$target = (Resolve-Path -LiteralPath $Path).Path
if ($target.TrimEnd('\') -ieq $script:KitRoot.TrimEnd('\') -or $target.StartsWith($script:KitRoot.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host '중단: 키트 저장소 자신이나 그 안의 폴더에는 넣지 않는다. 다른 폴더를 지정한다.' -ForegroundColor Red
    exit 1
}

# ---------------------------------------------------------------- 1. 복사
Write-Step ("1/4 템플릿 복사 -> {0}" -f $target)
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$copied = New-Object System.Collections.ArrayList
$conflicts = New-Object System.Collections.ArrayList
$templateRoot = $script:TemplateDir.TrimEnd('\')

foreach ($file in (Get-ChildItem -LiteralPath $templateRoot -Recurse -File -Force)) {
    $rel = $file.FullName.Substring($templateRoot.Length + 1)
    $dest = Join-Path $target $rel
    $destDir = Split-Path -Parent $dest
    if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }

    if (-not (Test-Path -LiteralPath $dest)) {
        Copy-Item -LiteralPath $file.FullName -Destination $dest
        [void]$copied.Add($rel)
        Add-Result ok $rel '새로 넣음'
    } elseif (Test-SameContent $file.FullName $dest) {
        Add-Result info $rel '이미 같은 내용'
    } elseif ($Force) {
        Copy-Item -LiteralPath $dest -Destination "$dest.bak-$stamp"
        Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
        [void]$copied.Add($rel)
        Add-Result warn $rel ("덮어씀. 원본: {0}.bak-{1}" -f $rel, $stamp)
    } else {
        [void]$conflicts.Add($rel)
        Add-Result warn $rel '이미 다른 내용의 파일이 있어 건너뜀'
    }
}

if ($NoGuard) {
    # 가드 파일은 그대로 두고 훅 등록만 뺀 설정을 쓴다.
    $settingsPath = Join-Path $target '.claude\settings.json'
    if ($copied -contains '.claude\settings.json') {
        # 변수 이름은 대소문자를 가리지 않으므로 -NoGuard 스위치($NoGuard)와 겹치지 않게 짓는다.
        $settingsWithoutHook = @'
{
  "permissions": {
    "allow": [
      "Bash(orca:*)",
      "Bash(git status:*)",
      "Bash(git diff:*)",
      "Bash(git log:*)",
      "Bash(git show:*)"
    ]
  }
}
'@
        [IO.File]::WriteAllText($settingsPath, $settingsWithoutHook + "`n", (New-Object Text.UTF8Encoding($false)))
        Add-Result info '편집 가드' '-NoGuard: 훅 등록 없이 넣음. CLAUDE.md의 "직접 고치지 않는다" 규칙은 문서로만 남는다.'
    } else {
        Add-Result warn '편집 가드' '-NoGuard를 줬지만 .claude\settings.json은 기존 파일이라 건드리지 않았다.'
    }
}

# .gitignore에 하네스가 만드는 폴더를 넣는다.
$ignorePath = Join-Path $target '.gitignore'
$ignoreLines = @('.omo/', '.orca-pod/', '.claude/settings.local.json')
$existingIgnore = @()
# Windows PowerShell 5.1은 BOM 없는 파일을 시스템 코드 페이지로 읽으므로 UTF-8을 명시한다.
if (Test-Path -LiteralPath $ignorePath) { $existingIgnore = @(Get-Content -LiteralPath $ignorePath -Encoding UTF8) }
$missingIgnore = @($ignoreLines | Where-Object { $existingIgnore -notcontains $_ })
if ($missingIgnore.Count -gt 0) {
    $text = ''
    if ($existingIgnore.Count -gt 0) { $text = ($existingIgnore -join "`n") + "`n" }
    $text += ($missingIgnore -join "`n") + "`n"
    [IO.File]::WriteAllText($ignorePath, $text, (New-Object Text.UTF8Encoding($false)))
    Add-Result ok '.gitignore' ("추가: {0}" -f ($missingIgnore -join ', '))
}

# ---------------------------------------------------------------- 2. git
Write-Step '2/4 git'
$committed = $false
if ($NoGit) {
    Add-Result info 'git' '-NoGit으로 건너뜀. Orca는 git 저장소만 프로젝트로 등록한다.'
} elseif (-not (Get-Command 'git' -ErrorAction SilentlyContinue)) {
    Add-Result fail 'git' '없음'
} else {
    Push-Location -LiteralPath $target
    try {
        & git rev-parse --is-inside-work-tree 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) {
            & git init -b main 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { & git init 2>$null | Out-Null }
            Add-Result ok 'git init' '새 저장소를 만들었다.'
        } else {
            Add-Result info 'git init' '이미 git 저장소다.'
        }
        & git rev-parse --verify HEAD 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) {
            # 커밋이 하나도 없는 저장소: 템플릿 파일로 첫 커밋을 만든다.
            foreach ($rel in $copied) { & git add -- $rel 2>$null | Out-Null }
            & git add -- .gitignore 2>$null | Out-Null
            & git commit -m 'Add Orca Pod Kit lead/worker template' 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $committed = $true; Add-Result ok '첫 커밋' '템플릿 파일을 커밋했다.' }
            else { Add-Result warn '첫 커밋' '커밋하지 못했다(git 사용자 이름과 이메일 설정을 확인). 직접 커밋한다.' }
        } else {
            Add-Result info '커밋' '기존 저장소라 커밋하지 않았다. 넣은 파일을 확인하고 직접 커밋한다.'
        }
    } finally {
        Pop-Location
    }
}

# ---------------------------------------------------------------- 3. 점검
Write-Step '3/4 편집 가드 자체 점검'
if ((Get-NodeMajor) -lt 18) {
    Add-Result fail 'Node.js' '18 이상이 없어 가드가 동작하지 않는다.'
} else {
    Push-Location -LiteralPath $target
    try {
        $out = & node '.claude\hooks\guard-check.mjs' 2>$null
        $last = [string]($out | Select-Object -Last 1)
        if ($LASTEXITCODE -eq 0) { Add-Result ok 'guard-check' $last } else { Add-Result fail 'guard-check' $last }
    } finally {
        Pop-Location
    }
}

# ---------------------------------------------------------------- 4. Orca 등록
Write-Step '4/4 Orca에 등록'
$orca = Find-OrcaCli
if ($NoRegister) {
    Add-Result info 'Orca 등록' '-NoRegister로 건너뜀'
} elseif (-not $orca) {
    Add-Result warn 'Orca 등록' 'Orca CLI가 없다. setup\setup-pc.ps1을 먼저 실행한다.'
} elseif (-not (Test-OrcaRuntimeReady $orca)) {
    Add-Result warn 'Orca 등록' 'Orca가 실행 중이 아니다. Orca를 연 뒤: orca repo add --path "<폴더>"'
} else {
    $repos = Invoke-OrcaJson $orca @('repo', 'list')
    $already = $false
    if ($repos -and $repos.ok) {
        foreach ($r in $repos.result.repos) { if (([string]$r.path).TrimEnd('\') -ieq $target.TrimEnd('\')) { $already = $true } }
    }
    if ($already) {
        Add-Result info 'Orca 등록' '이미 등록돼 있다.'
    } else {
        $added = Invoke-OrcaJson $orca @('repo', 'add', '--path', $target)
        if ($added -and $added.ok) { Add-Result ok 'Orca 등록' ("프로젝트 이름: {0}" -f $added.result.repo.displayName) }
        else { Add-Result warn 'Orca 등록' '등록하지 못했다. Orca 화면의 "프로젝트 추가"로 직접 넣는다.' }
    }
}

# ---------------------------------------------------------------- 마무리
Write-Host ''
if ($conflicts.Count -gt 0) {
    Write-Host '이미 있어서 건너뛴 파일이 있다. 기존 내용과 템플릿을 직접 합친다:' -ForegroundColor Yellow
    foreach ($rel in $conflicts) { Write-Host ("   {0}   <- 템플릿: {1}" -f $rel, (Join-Path $script:TemplateDir $rel)) }
    Write-Host '   특히 CLAUDE.md, AGENTS.md, opencode.json, .claude\settings.json이 빠지면 환경이 온전하지 않다.'
    Write-Host ''
}
Write-Host '다음에 할 일:'
Write-Host '  1. CLAUDE.md의 "프로젝트" 절과 docs\lead\project-checks.md를 이 프로젝트 내용으로 채운다.'
Write-Host '  2. 워커가 실행하면 안 되는 명령이 더 있으면 opencode.json의 deny에 추가한다.'
Write-Host '  3. Orca에서 이 프로젝트의 터미널을 열고 claude를 실행한다.'
if (-not $committed -and -not $NoGit) { Write-Host '  4. 넣은 파일을 확인하고 커밋한다. 새 워크트리에는 커밋된 파일만 따라간다.' }
Write-Host ("  점검: powershell -ExecutionPolicy Bypass -File {0} -Project `"{1}`"" -f (Join-Path $PSScriptRoot 'doctor.ps1'), $target)

if ((Get-FailureCount) -gt 0) { exit 1 }
exit 0
