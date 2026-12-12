# Branch picker for Pip FF7 (Windows PowerShell 5.1 or newer; nothing to install).
# Fetches, lists remote branches newest first, loads the one you pick, keeps your local changes safe.
# Keep this file ASCII-only so Windows PowerShell 5.1 reads it correctly.
$ErrorActionPreference = 'Continue'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $root

function Stop-Here([string]$msg) {
    Write-Host ''
    Write-Host $msg -ForegroundColor Yellow
    exit 1
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Stop-Here 'git was not found. Install Git for Windows first.' }
git rev-parse --is-inside-work-tree *> $null
if ($LASTEXITCODE -ne 0) { Stop-Here "$root is not a git clone." }

# Half-finished rebase or merge from earlier: do not pile more on top.
$gitDir = (git rev-parse --git-dir).Trim()
foreach ($d in 'rebase-merge', 'rebase-apply', 'MERGE_HEAD') {
    if (Test-Path (Join-Path $gitDir $d)) {
        Stop-Here "A rebase or merge is still half done. Finish it (or run 'git rebase --abort' / 'git merge --abort') and open this again."
    }
}

# Make plain git pull safe with Godot's habit of rewriting files.
if ((git config --local pull.rebase) -ne 'true') { git config --local pull.rebase true; Write-Host 'Set pull.rebase=true' }
if ((git config --local rebase.autoStash) -ne 'true') { git config --local rebase.autoStash true; Write-Host 'Set rebase.autoStash=true' }

Write-Host 'Fetching from GitHub...'
git fetch --prune origin
if ($LASTEXITCODE -ne 0) { Stop-Here 'git fetch failed. Check your internet and GitHub sign-in, then try again.' }

$fmt = '%(refname:short)|%(committerdate:format:%Y-%m-%d)|%(subject)'
$rows = @(git for-each-ref --sort=-committerdate "--format=$fmt" refs/remotes/origin)
$branches = @()
foreach ($r in $rows) {
    $p = $r -split '\|', 3
    $name = $p[0] -replace '^origin/', ''
    if ($name -eq 'origin' -or $name -eq 'HEAD') { continue }
    $branches += [pscustomobject]@{ Name = $name; Date = $p[1]; Subject = $p[2] }
}
if ($branches.Count -eq 0) { Stop-Here 'No remote branches found.' }
# main first, then the rest newest first
$ordered = @($branches | Where-Object { $_.Name -eq 'main' }) + @($branches | Where-Object { $_.Name -ne 'main' })

$current = (git rev-parse --abbrev-ref HEAD).Trim()
$limit = 20
function Show-List([int]$count) {
    Write-Host ''
    Write-Host "You are on: $current" -ForegroundColor Cyan
    Write-Host ''
    for ($i = 0; $i -lt $count; $i++) {
        $b = $ordered[$i]
        $subj = $b.Subject
        if ($subj.Length -gt 60) { $subj = $subj.Substring(0, 57) + '...' }
        $mark = ''
        if ($b.Name -eq $current) { $mark = ' (current)' }
        Write-Host ('{0,3}) {1}  {2}{3}' -f ($i + 1), $b.Date, $b.Name, $mark)
        Write-Host ('       {0}' -f $subj) -ForegroundColor DarkGray
    }
    if ($count -lt $ordered.Count) { Write-Host ("  ... {0} older branches hidden. Type a to show all." -f ($ordered.Count - $count)) }
    Write-Host ''
}

$show = [Math]::Min($limit, $ordered.Count)
Show-List $show
$pick = $null
while ($null -eq $pick) {
    $in = (Read-Host 'Number to load (Enter = main, q = quit)').Trim()
    if ($in -eq '') { $pick = $ordered[0]; break }
    if ($in -eq 'q') { exit 0 }
    if ($in -eq 'a') { $show = $ordered.Count; Show-List $show; continue }
    $n = 0
    if ([int]::TryParse($in, [ref]$n) -and $n -ge 1 -and $n -le $show) { $pick = $ordered[$n - 1] }
    else { Write-Host 'Not a number on the list.' -ForegroundColor Yellow }
}
$target = $pick.Name
Write-Host ''
Write-Host "Loading $target ..." -ForegroundColor Cyan

# 1. Put local changes (including new files) aside, labelled so they can always be found.
$stashed = $false
$dirty = @(git status --porcelain)
if ($dirty.Count -gt 0) {
    $label = 'branch-picker ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') + ' from ' + $current
    git stash push --include-untracked -m $label
    if ($LASTEXITCODE -ne 0) { Stop-Here 'Could not stash your changes, so nothing was changed. Stopping.' }
    $stashed = $true
    Write-Host "Your local changes are stashed as '$label'."
}

function Restore-Stash {
    if (-not $stashed) { return }
    Write-Host ''
    Write-Host 'Putting your local changes back...'
    git stash pop
    if ($LASTEXITCODE -ne 0) {
        Write-Host ''
        Write-Host 'Your changes did not apply cleanly. NOTHING WAS LOST: they are still saved in the stash.' -ForegroundColor Yellow
        Write-Host '  - See the stash:        git stash list' -ForegroundColor Yellow
        Write-Host '  - See what clashed:     git status' -ForegroundColor Yellow
        Write-Host '  - Easiest fix: ask Claude to sort it out, or run  git stash show -p  to look at your changes.' -ForegroundColor Yellow
        Write-Host '  - Only when you are sure you no longer need them:  git stash drop' -ForegroundColor Yellow
        exit 2
    }
}

# 2. Check out the branch (creating a local one that tracks the remote if needed).
git show-ref --verify --quiet "refs/heads/$target"
if ($LASTEXITCODE -eq 0) { git checkout $target } else { git checkout -b $target --track "origin/$target" }
if ($LASTEXITCODE -ne 0) {
    Write-Host "Could not switch to $target." -ForegroundColor Yellow
    if ($current -ne 'HEAD') { git checkout $current *> $null }
    Restore-Stash
    Stop-Here 'Stayed where you were.'
}

# 3. Bring it up to the remote tip (fast-forward, or replay any unpushed local commits on top).
git rebase "origin/$target"
if ($LASTEXITCODE -ne 0) {
    git rebase --abort
    Write-Host "Could not update $target cleanly (your own commits on it clash with the remote). Left as it was." -ForegroundColor Yellow
}

# 4. Restore local changes.
Restore-Stash

# 5. Report.
Write-Host ''
Write-Host 'Done. You are now on:' -ForegroundColor Green
git log -1 --format='  %C(yellow)%h%C(reset)  %s  (%cd)' --date=short
Write-Host ('  branch: ' + (git rev-parse --abbrev-ref HEAD))
$left = @(git stash list)
if ($left.Count -gt 0) { Write-Host ("Note: {0} older stash(es) exist (git stash list). Harmless." -f $left.Count) -ForegroundColor DarkGray }

# 6. Offer the editor (same Godot lookup as tools\build\build.bat).
$godot = $env:GODOT
if (-not $godot) {
    $c = Get-ChildItem 'C:\Games\Godot' -Filter 'Godot_v4.7*_win64.exe' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*console*' } | Sort-Object Name | Select-Object -Last 1
    if (-not $c) { $c = Get-ChildItem 'C:\Games\Godot' -Filter 'Godot_v4.7*_win64_console.exe' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1 }
    if ($c) { $godot = $c.FullName }
}
Write-Host ''
if ($godot -and (Test-Path $godot)) {
    $a = (Read-Host 'Open the Godot editor on this project? (Y/n)').Trim().ToLower()
    if ($a -ne 'n') { Start-Process -FilePath $godot -ArgumentList '--editor', '--path', "`"$root`"" }
} else {
    Write-Host 'Godot 4.7 not found in C:\Games\Godot (or set GODOT to its full path), so not offering to open it.' -ForegroundColor DarkGray
}
