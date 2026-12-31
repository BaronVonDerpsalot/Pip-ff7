# "Review" for Pip FF7: gets the latest main, then opens the game, where V / R3 is the review list.
# Never discards or overwrites local work: if it can't update cleanly it says why and opens what is there.
# Recipe: docs/recipes/review-list.md. Keep this file ASCII-only for Windows PowerShell 5.1.
# -Driver vulkan or d3d12 opens it on that graphics driver (tools/play/play.bat); without it, on the game's own choice.
param([ValidateSet('', 'vulkan', 'd3d12')][string]$Driver = '')
$ErrorActionPreference = 'Continue'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root
$script:problem = $false

function Warn([string]$msg) {
    Write-Host $msg -ForegroundColor Yellow
    $script:problem = $true
}

function Update-Main {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Warn 'NOT UPDATED: git was not found.'; return }
    $branch = (git rev-parse --abbrev-ref HEAD)
    if ($branch -ne 'main') { Warn "NOT UPDATED: this copy is on '$branch', not main. Opening it as it is."; return }
    Write-Host 'Getting the latest...'
    git fetch --quiet origin main
    if ($LASTEXITCODE -ne 0) { Warn 'NOT UPDATED: could not reach GitHub. Opening what you have.'; return }

    # Godot's import leaves new, untracked files behind. When main now has a file of the same name, move yours
    # out of the way (kept, not deleted) so the update can go ahead.
    $untracked = @(git -c core.quotepath=off ls-files --others --exclude-standard)
    $incoming = @(git -c core.quotepath=off diff --name-only --diff-filter=A HEAD origin/main)
    $inTheWay = @($untracked | Where-Object { $incoming -ccontains $_ })
    if ($inTheWay.Count -gt 0) {
        $aside = Join-Path $root ('..\review-aside\' + (Get-Date -Format 'yyyy-MM-dd-HHmmss'))
        foreach ($f in $inTheWay) {
            $to = Join-Path $aside $f
            New-Item -ItemType Directory -Force -Path (Split-Path $to) | Out-Null
            Move-Item -LiteralPath (Join-Path $root $f) -Destination $to
        }
        Write-Host "Moved $($inTheWay.Count) local file(s) that main now has into $aside"
    }

    # Godot's import also rewrites committed .import files. Where main has changed the same one, yours is only
    # generated settings and would block the update, so it goes back to the committed version.
    $changed = @(git -c core.quotepath=off diff --name-only HEAD origin/main)
    $stale = @(git -c core.quotepath=off diff --name-only HEAD | Where-Object { $_.EndsWith('.import') -and ($changed -ccontains $_) })
    if ($stale.Count -gt 0) {
        git checkout --quiet HEAD -- $stale
        Write-Host "Reset $($stale.Count) import settings file(s) that Godot had rewritten."
    }

    git merge --ff-only --quiet origin/main
    if ($LASTEXITCODE -ne 0) {
        Warn 'NOT UPDATED: your own changes are in the way (listed above). Nothing was touched. Ask Claude to sort it out.'
    }
}

Update-Main

# Godot: the GODOT variable, else the newest 4.7 in C:\Games\Godot.
$console = $env:GODOT
if (-not $console) {
    $c = Get-ChildItem 'C:\Games\Godot' -Filter 'Godot_v4.7*_win64_console.exe' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    if ($c) { $console = $c.FullName }
}
if (-not $console -or -not (Test-Path $console)) {
    Write-Host 'Godot 4.7 was not found in C:\Games\Godot (or set GODOT to its full path).' -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}

Write-Host 'Preparing new pictures and sounds (can take a minute)...'
$log = Join-Path $env:TEMP 'pip-review-import.log'
& $console --headless --path . --import *> $log
if ($LASTEXITCODE -ne 0) { Warn "The import reported a problem; see $log" }

$game = $console -replace '_console\.exe$', '.exe'
if (-not (Test-Path $game)) { $game = $console }
# The engine's own options go before the "--": after it they are only the game's, and do nothing
$gameArgs = @('--path', "`"$root`"")
if ($Driver) { $gameArgs += '--rendering-driver', $Driver }
$gameArgs += '--', '--review'
Start-Process -FilePath $game -ArgumentList $gameArgs
Write-Host ''
if ($Driver) { Write-Host ('Graphics: ' + @{ vulkan = 'Vulkan'; d3d12 = 'Direct3D 12' }[$Driver]) -ForegroundColor Green }
Write-Host 'Game opening. Press V (or click the right stick) for the review list.' -ForegroundColor Green
if ($script:problem) { Read-Host 'Read the yellow lines above, then press Enter to close' } else { Start-Sleep -Seconds 4 }
