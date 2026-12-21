<#
.SYNOPSIS
  Starts Sushiamo with the locally built mod loaded, and follows the mod loader log.

.DESCRIPTION
  Run it through Task (`task tacoamo:run`, which builds first), or directly after building:
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run-game.ps1 -ModDir tacoamo

  The newest <ModDir>/out/<id>-*.zip is copied into <ModDir>/out/game-mods/ and the game is started with
  `--mods-path` pointing there. So the game loads ONLY that build: the zips in the game's own `mods` folder
  (other mods, or an older Tacoamo copy installed from another repo) are neither loaded nor touched.

  Config (.env or environment, see .env.example):
    SUSHIAMO_GAME_PATH   game install folder (default: the Steam library default)

  The script refuses to start if Sushiamo is already running (it never closes a game you have open). It follows
  %APPDATA%\Sushiamo\logs\modloader.log (errors red, warnings yellow, this mod green) until the game exits, or for
  -Seconds seconds, in which case it stops the game it started. Exits 1 if an error line mentions the mod.

.PARAMETER Seconds
  Stop the game after this many seconds (0 = run until it exits). Useful as a smoke check.

.PARAMETER Detach
  Start the game and return immediately, without following the log.

.PARAMETER ExtraArgs
  Extra command-line arguments for Sushiamo.exe.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ModDir,
    [int]$Seconds = 0,
    [switch]$Detach,
    [string[]]$ExtraArgs = @()
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')
Import-DotEnv (Split-Path -Parent $PSScriptRoot)

function Fail([string]$msg, [int]$code = 2) { [Console]::Error.WriteLine("run-game: $msg"); exit $code }

$mod = (Resolve-Path -LiteralPath $ModDir).Path.TrimEnd('\')
$m = Read-ModManifest $mod
$gamePath = if ($env:SUSHIAMO_GAME_PATH) { $env:SUSHIAMO_GAME_PATH } else { 'C:\Program Files (x86)\Steam\steamapps\common\Sushiamo' }
$exe = Join-Path $gamePath 'Sushiamo.exe'
if (-not (Test-Path -LiteralPath $exe)) { Fail "Sushiamo.exe not found in '$gamePath' (set SUSHIAMO_GAME_PATH)." }

$zip = Get-ChildItem -LiteralPath (Join-Path $mod 'out') -Filter "$($m.Id)-*.zip" -File -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $zip) { Fail "no built zip in $mod\out - build it first (task <mod>:build)." }

if (Get-Process -Name 'Sushiamo' -ErrorAction SilentlyContinue) { Fail 'Sushiamo is already running. Close it first.' }

$modsDir = Join-Path $mod 'out\game-mods'
if (Test-Path -LiteralPath $modsDir) { Remove-Item -LiteralPath $modsDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
Copy-Item -LiteralPath $zip.FullName -Destination $modsDir

$logDir = Join-Path $env:APPDATA 'Sushiamo\logs'
$logFile = Join-Path $logDir 'modloader.log'
$gameArgs = @('--log-debug', ('--mods-path="' + $modsDir + '"')) + $ExtraArgs
Write-Host "Launching $exe $($gameArgs -join ' ')" -ForegroundColor Cyan
Write-Host "Mod: $($zip.Name)" -ForegroundColor Cyan
$start = Get-Date
$proc = Start-Process -FilePath $exe -ArgumentList $gameArgs -WorkingDirectory $gamePath -PassThru

if ($Detach) {
    Write-Host "Started (pid $($proc.Id)). Log: $logFile"
    exit 0
}

# The game recreates its logs at startup; wait until the log is fresh so the old run's lines are not shown.
$deadline = (Get-Date).AddSeconds(30)
while ((Get-Date) -lt $deadline) {
    $item = Get-Item -LiteralPath $logFile -ErrorAction SilentlyContinue
    if ($item -and $item.LastWriteTime -ge $start.AddSeconds(-1)) { break }
    Start-Sleep -Milliseconds 250
}

$pos = 0L
$stats = @{ errors = 0; modErrors = 0; warnings = 0 }
$modPattern = [regex]::Escape($m.Name) + '|' + [regex]::Escape($m.Namespace)

function Read-NewLines {
    if (-not (Test-Path -LiteralPath $logFile)) { return }
    $fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite, Delete')
    try {
        if ($fs.Length -lt $script:pos) { $script:pos = 0L }   # file was recreated
        $null = $fs.Seek($script:pos, 'Begin')
        $text = (New-Object IO.StreamReader($fs)).ReadToEnd()
        $script:pos = $fs.Position
    } finally { $fs.Dispose() }
    foreach ($line in ($text -split "`r?`n")) {
        if ($line -eq '') { continue }
        $isMod = $line -match $modPattern
        if ($line -match 'ERROR|Parse Error|Failed to load') {
            $stats.errors++
            if ($isMod) { $stats.modErrors++ }
            Write-Host $line -ForegroundColor Red
        } elseif ($line -match 'WARNING') {
            $stats.warnings++
            Write-Host $line -ForegroundColor Yellow
        } elseif ($isMod) {
            Write-Host $line -ForegroundColor Green
        } else {
            Write-Host $line
        }
    }
}

try {
    while ($true) {
        Read-NewLines
        if ($proc.HasExited) { Write-Host "Game exited (code $($proc.ExitCode))." -ForegroundColor Cyan; break }
        if ($Seconds -gt 0 -and ((Get-Date) - $start).TotalSeconds -ge $Seconds) {
            Write-Host "Time limit ($Seconds s) reached; stopping the game." -ForegroundColor Cyan
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            break
        }
        Start-Sleep -Milliseconds 500
    }
} finally {
    Start-Sleep -Milliseconds 500
    Read-NewLines
}

Write-Host ''
Write-Host ("Summary: {0} warnings, {1} errors ({2} mentioning {3})." -f $stats.warnings, $stats.errors, $stats.modErrors, $m.Name) -ForegroundColor Cyan
Write-Host "(An 'ModLoader:Path ... res://mods-unpacked/' error at startup is expected in the exported game.)"
if ($stats.modErrors -gt 0) { exit 1 }
exit 0
