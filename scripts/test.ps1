<#
.SYNOPSIS
  Runs a mod's GUT tests headless in Godot, against the decompiled Sushiamo project.

.DESCRIPTION
  Run it through Task (`task tacoamo:test:unit`), or directly:
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test.ps1 -ModDir tacoamo -Suite unit

  The tests need the decompiled game project (not part of this repo) with GUT installed in addons/gut.
  Configure it in .env (see .env.example):
    GODOT_EXE          Godot 4.6.x *console* executable
    SUSHIAMO_PROJECT   the decompiled game project folder (contains project.godot)

  How the mod and its tests are made visible to the project (two directory junctions, no copies of the project):
    <project>/mods-unpacked/<id>   ->  <ModDir>/out/test/mods-unpacked/<id>   (manifest.json + src/, synced each run)
    <project>/<name>_tests         ->  <ModDir>/tests                          (res://<name>_tests/)
  The junctions are re-pointed on every run, so this works alongside other repos that use the same project
  (e.g. the Tacoamo repo's own run-tests.ps1): whoever runs last points them at its files. Runs are serialised
  with the same named mutex that script uses.

  Godot's import (`--import`) only runs when it has to: first run, GUT or the script/class_name/asset set
  changed, or -Reimport. Exit code 0 only if GUT passed, at least one test ran and the output has no script errors.

.PARAMETER Suite
  unit | integration | all (default: all). Folders under <ModDir>/tests.

.PARAMETER Test
  Specific test files or folders relative to <ModDir>/tests (overrides -Suite), e.g. unit/ingredients.

.PARAMETER Filter
  Only run tests whose name contains this text (GUT -gunit_test_name).

.PARAMETER Full
  Print Godot's complete output instead of just the GUT part.

.PARAMETER Reimport
  Force an import even if nothing seems to have changed.

.PARAMETER TimeoutSec
  Kill Godot after this many seconds (default 300).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ModDir,
    [ValidateSet('unit', 'integration', 'all')][string]$Suite = 'all',
    [string[]]$Test = @(),
    [string]$Filter = '',
    [switch]$Full,
    [switch]$Reimport,
    [int]$TimeoutSec = 300
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')
$repoRoot = Split-Path -Parent $PSScriptRoot
Import-DotEnv $repoRoot

function Fail([string]$msg, [int]$code = 2) { [Console]::Error.WriteLine("test: $msg"); exit $code }

function Same-Path([string]$a, [string]$b) {
    return ([IO.Path]::GetFullPath($a).TrimEnd('\') -ieq [IO.Path]::GetFullPath($b).TrimEnd('\'))
}

# Makes $link a directory junction to $target, re-creating it if it points elsewhere or is dangling.
function Ensure-Junction([string]$link, [string]$target) {
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue   # also finds dangling junctions
    if ($item) {
        if (-not $item.LinkType) { Fail "$link exists and is a real directory/file, not a junction. Remove it manually." }
        $cur = [string]($item.Target | Select-Object -First 1)
        if ($cur -and (Same-Path $cur $target) -and (Test-Path -LiteralPath $link)) { return }
        [IO.Directory]::Delete($link)   # removes only the junction, never the target's contents
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $link) | Out-Null
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
}

try {
    $godot = Get-RequiredEnv 'GODOT_EXE' 'Point it at the Godot 4.6 console executable.'
    $project = Get-RequiredEnv 'SUSHIAMO_PROJECT' 'Point it at the decompiled game project folder.'
} catch { Fail $_.Exception.Message }

$mod = (Resolve-Path -LiteralPath $ModDir).Path.TrimEnd('\')
$m = Read-ModManifest $mod
$src = Join-Path $mod 'src'
$testsSrc = Join-Path $mod 'tests'
$testsName = $m.Name.ToLowerInvariant() + '_tests'
$testRoot = "res://$testsName"
$stageRoot = Join-Path $mod 'out\test'
$stageMod = Join-Path $stageRoot "mods-unpacked\$($m.Id)"
$logsDir = Join-Path $stageRoot 'logs'

if (-not (Test-Path -LiteralPath $godot)) { Fail "Godot not found: $godot (GODOT_EXE)" }
if (-not (Test-Path -LiteralPath (Join-Path $project 'project.godot'))) { Fail "project.godot not found in $project (SUSHIAMO_PROJECT)" }
if (-not (Test-Path -LiteralPath (Join-Path $project 'addons\gut\gut_cmdln.gd'))) {
    Fail "GUT is not installed in $project\addons\gut. Install GUT 9.6.x there (the Tacoamo repo's scripts\run-tests.ps1 does it on its first run)."
}
if (-not (Test-Path -LiteralPath $testsSrc)) { Fail "no tests folder: $testsSrc" }
$project = (Resolve-Path -LiteralPath $project).Path.TrimEnd('\')
$stateDir = Join-Path $project '.tacoamo'            # shared with the Tacoamo repo's run-tests.ps1
$sigFile = Join-Path $stateDir 'import.sig'
$runsDir = Join-Path $stateDir 'runs'
New-Item -ItemType Directory -Force -Path $stateDir, $runsDir, $logsDir | Out-Null

# ---- what to run -------------------------------------------------------------------------------------------------
$gutArgs = @()
if ($Test.Count -gt 0) {
    $files = @(); $dirs = @()
    foreach ($t in $Test) {
        $rel = (($t -replace '\\', '/').Trim() -replace '^(\./)?tests/', '').TrimEnd('/')
        $abs = Join-Path $testsSrc ($rel -replace '/', '\')
        if (Test-Path -LiteralPath $abs -PathType Leaf) { $files += "$testRoot/$rel" }
        elseif (Test-Path -LiteralPath $abs -PathType Container) { $dirs += "$testRoot/$rel" }
        else { Fail "test path not found under tests/: $t" }
    }
    if ($files.Count) { $gutArgs += ('-gtest=' + ($files -join ',')) }
    if ($dirs.Count) { $gutArgs += ('-gdir=' + ($dirs -join ',')), '-ginclude_subdirs' }
} else {
    $sub = if ($Suite -eq 'all') { '' } else { "/$Suite" }
    if ($Suite -ne 'all' -and -not (Test-Path -LiteralPath (Join-Path $testsSrc $Suite))) { Fail "no tests/$Suite folder in $mod" }
    $gutArgs += "-gdir=$testRoot$sub", '-ginclude_subdirs'
}
if ($Filter) { $gutArgs += "-gunit_test_name=$Filter" }

# ---- signature of what the Godot import has to know about ----------------------------------------------------
# Scripts are parsed at run time, so for them only the file list and class_name declarations matter. Everything
# else (assets, strings.csv, ...) is imported, so its size and timestamp count too.
function Get-Signature {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("sushiamo_mods|$($m.Id)|$mod|GUT`n")
    foreach ($root in @($stageMod, $testsSrc)) {
        $rootFull = (Resolve-Path -LiteralPath $root).Path.TrimEnd('\')
        Get-ChildItem -LiteralPath $root -Recurse -File -Force |
            Where-Object { $_.Name -notmatch '\.(import|uid|translation)$' -and $_.FullName -notmatch '\\\.godot\\' } |
            Sort-Object FullName | ForEach-Object {
                [void]$sb.Append($_.FullName.Substring($rootFull.Length)).Append("`n")
                if ($_.Extension -eq '.gd') {
                    $c = Select-String -LiteralPath $_.FullName -Pattern '^\s*class_name\s+(\w+)' -List
                    if ($c) { [void]$sb.Append('  class_name ').Append($c.Matches[0].Groups[1].Value).Append("`n") }
                } else {
                    [void]$sb.Append("  $($_.Length) $($_.LastWriteTimeUtc.Ticks)`n")
                }
            }
    }
    $sha = [Security.Cryptography.SHA1]::Create()
    return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($sb.ToString()))) -replace '-', '')
}

# Runs that another runner (the Tacoamo repo's) started and that have not finished starting up yet.
function Get-LiveRuns {
    $limit = (Get-Date).AddSeconds(-($TimeoutSec + 120))
    $live = @()
    foreach ($f in Get-ChildItem -LiteralPath $runsDir -File -ErrorAction SilentlyContinue) {
        if ($f.LastWriteTime -lt $limit) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue; continue }
        $live += $f
    }
    return $live
}

# ---- set up and run, holding the project-wide mutex (same name as the Tacoamo repo's run-tests.ps1) --------------
$mutexName = 'Global\TacoamoTests_' + ([BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($project.ToLowerInvariant()))) -replace '-', '').Substring(0, 16)
$mutex = New-Object System.Threading.Mutex($false, $mutexName)
$haveMutex = $false
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$outFile = Join-Path $logsDir "run-$stamp.out.log"
$errFile = Join-Path $logsDir "run-$stamp.err.log"
$exit = -1; $timedOut = $false
try {
    try { $haveMutex = $mutex.WaitOne([TimeSpan]::FromMinutes(15)) }
    catch [System.Threading.AbandonedMutexException] { $haveMutex = $true }
    if (-not $haveMutex) { Fail 'timed out waiting for another test run/import on this project to finish' }

    $deadline = (Get-Date).AddMinutes(3)
    while ((Get-LiveRuns).Count -gt 0 -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 250 }

    # Sync the mod into the stage: manifest.json + src/. Generated files (.import, .uid, .translation) are neither
    # copied nor purged, so what Godot generates in the stage survives the sync.
    $freshStage = -not (Test-Path -LiteralPath $stageMod)
    New-Item -ItemType Directory -Force -Path $stageMod | Out-Null
    & robocopy.exe $src $stageMod /MIR /XF '*.import' '*.uid' '*.translation' /XD '.godot' /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { Fail "robocopy failed ($LASTEXITCODE) syncing $src" }
    Copy-Item -LiteralPath $m.Path -Destination (Join-Path $stageMod 'manifest.json') -Force

    Ensure-Junction (Join-Path $project "mods-unpacked\$($m.Id)") $stageMod
    Ensure-Junction (Join-Path $project $testsName) $testsSrc

    $sig = Get-Signature
    $oldSig = if (Test-Path -LiteralPath $sigFile) { (Get-Content -LiteralPath $sigFile -Raw).Trim() } else { '' }
    if ($Reimport -or $freshStage -or $sig -ne $oldSig) {
        Write-Host 'test: importing project (new/changed files, class_names or GUT) ...'
        $impLog = Join-Path $logsDir 'import.log'
        $p = Start-Process -FilePath $godot -ArgumentList @('--headless', '--path', ('"' + $project + '"'), '--import') `
            -NoNewWindow -PassThru -RedirectStandardOutput $impLog -RedirectStandardError ($impLog + '.err')
        $null = $p.Handle   # keep the handle so ExitCode is available (PowerShell 5.1 quirk)
        if (-not $p.WaitForExit(600000)) { $p.Kill(); Fail 'godot --import timed out' }
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { Fail "godot --import failed with exit code $($p.ExitCode); see $impLog" }
        # The import may have generated .import/.uid/.translation files that feed the signature.
        Set-Content -LiteralPath $sigFile -Value (Get-Signature)
    }

    $argList = @('--headless', '--path', ('"' + $project + '"'), '-s', 'res://addons/gut/gut_cmdln.gd') + $gutArgs + @('-gexit', '-gdisable_colors', '-gconfig=')
    $p = Start-Process -FilePath $godot -ArgumentList $argList -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $null = $p.Handle
    $started = Get-Date
    while (-not $p.HasExited) {
        if (((Get-Date) - $started).TotalSeconds -ge $TimeoutSec) { $timedOut = $true; try { $p.Kill() } catch {}; break }
        Start-Sleep -Milliseconds 200
    }
    $p.WaitForExit()
    $exit = if ($timedOut) { -1 } else { $p.ExitCode }
} finally {
    if ($haveMutex) { $mutex.ReleaseMutex() }
}

$out = if (Test-Path -LiteralPath $outFile) { @(Get-Content -LiteralPath $outFile) } else { @() }
$err = if (Test-Path -LiteralPath $errFile) { @(Get-Content -LiteralPath $errFile) } else { @() }

# ---- report ----------------------------------------------------------------------------------------------------
if ($Full) {
    $out + $err | ForEach-Object { Write-Host $_ }
} else {
    $gutStart = -1
    for ($i = 0; $i -lt $out.Count; $i++) { if ($out[$i] -match '^---\s+GUT\s+---') { $gutStart = $i; break } }
    if ($gutStart -ge 0) { $out[$gutStart..($out.Count - 1)] | ForEach-Object { Write-Host $_ } } else { $out | ForEach-Object { Write-Host $_ } }
}

# Lines that must fail the run even if GUT exited 0. A plain push_error ("ERROR: ...") is left to GUT, which fails
# the test itself unless the test expects it.
$benign = @(
    'resources still in use at exit',
    'ObjectDB instances leaked at exit',
    # Editor-run only: ModLoader's apply_extension re-parses a class_name'd vanilla script that exists in the project.
    'hides a global script class'
)
$problems = New-Object System.Collections.Generic.List[string]
foreach ($line in @($out) + @($err)) {
    if ($line -match '^SCRIPT ERROR:' -or $line -match 'Parse Error' -or $line -match 'Failed to load script' -or
        $line -match 'does not extend GutTest' -or $line -match 'GUT class_names have not been imported' -or $line -match '^\[ERROR\]:') {
        $isBenign = $false
        foreach ($b in $benign) { if ($line -like "*$b*") { $isBenign = $true } }
        if (-not $isBenign) { $problems.Add($line.Trim()) }
    }
}
$total = $null; $failing = 0
foreach ($line in $out) {
    if ($line -match '^Tests\s+(\d+)\s*$') { $total = [int]$Matches[1] }
    if ($line -match '^Failing Tests\s+(\d+)') { $failing = [int]$Matches[1] }
}

$reasons = @()
if ($timedOut) { $reasons += "timed out after $TimeoutSec s" }
if ($exit -ne 0) { $reasons += "Godot/GUT exit code $exit" }
if ($null -eq $total -or $total -eq 0) { $reasons += 'no tests ran (no GUT totals found)' }
if ($failing -gt 0) { $reasons += "$failing failing test(s)" }
if ($problems.Count -gt 0) { $reasons += "$($problems.Count) script/engine error line(s)" }

Write-Host ''
if ($reasons.Count -eq 0) {
    Write-Host "test: PASS ($total tests)  log: $outFile"
    exit 0
}
foreach ($pl in ($problems | Select-Object -Unique | Select-Object -First 15)) { Write-Host "  ! $pl" }
Write-Host "test: FAIL - $($reasons -join '; ')"
Write-Host "test: full logs: $outFile / $errFile"
exit 1
