<#
.SYNOPSIS
  Builds a mod's release zip: <ModDir>/out/<namespace>-<name>-<version>.zip

.DESCRIPTION
  Run it through Task (`task tacoamo:build`), or directly:
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1 -ModDir tacoamo [-Version 1.2.0]

  Repo layout -> release layout (the single place this mapping lives; edit $Mapping to change it):

    <ModDir>/manifest.json   ->  manifest.json                              (Thunderstore package file)
    <ModDir>/icon.png        ->  icon.png                                   (Thunderstore package file)
    <ModDir>/README.md       ->  README.md                                  (Thunderstore package file)
    <ModDir>/manifest.json   ->  mods-unpacked/<id>/manifest.json           (what the mod loader reads)
    <ModDir>/src/**          ->  mods-unpacked/<id>/**

  where <id> is "<namespace>-<name>" from the manifest. Not packed: *.import, *.uid, *.translation, anything
  under a .godot folder, and the folders listed in <ModDir>/build-exclude.txt (paths relative to src/).

  -Version overrides the manifest's version_number in both packaged manifests and in the zip name, so a release
  tag can be the single source of truth. Without it the manifest's version is used.

  The zip is staged in <ModDir>/out/stage, written with forward-slash entry names (Godot requires them; 5.1's
  ZipFile.CreateFromDirectory writes backslashes), then re-opened and checked. Needs no zip/tar tool, so it runs
  on any OS that has PowerShell (use `pwsh` on Linux/macOS).

  The absolute zip path is the LAST line printed.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ModDir,
    [string]$Version
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')

try {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $mod = (Resolve-Path -LiteralPath $ModDir).Path.TrimEnd('\', '/')
    $m = Read-ModManifest $mod
    if ($Version) { $Version = $Version -replace '^refs/tags/', '' -replace '^[vV]', '' } else { $Version = $m.Version }
    Assert-SemVer $Version 'Version'

    $src = Join-Path $mod 'src'
    if (-not (Test-Path -LiteralPath $src)) { throw "Source folder not found: $src" }
    $outDir = Join-Path $mod 'out'
    $stage = Join-Path $outDir 'stage'
    $zipName = "$($m.Id)-$Version.zip"
    $zipPath = Join-Path $outDir $zipName

    # ---- from -> to mapping --------------------------------------------------------------------------------
    # Root files: <name in the zip root> = <file in the mod folder>
    $rootFiles = [ordered]@{
        'manifest.json' = Join-Path $mod 'manifest.json'
        'icon.png'      = Join-Path $mod 'icon.png'
        'README.md'     = Join-Path $mod 'README.md'
    }
    $modRoot = "mods-unpacked/$($m.Id)"   # everything under src/ lands here
    # ---------------------------------------------------------------------------------------------------------

    foreach ($k in $rootFiles.Keys) {
        if (-not (Test-Path -LiteralPath $rootFiles[$k])) { throw "Package file missing: $($rootFiles[$k])" }
    }

    # Fresh stage; also drop zips of earlier builds of this mod so only one is left in out/.
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Get-ChildItem -LiteralPath $outDir -Filter "$($m.Id)-*.zip" -File | Remove-Item -Force

    $utf8 = New-Object System.Text.UTF8Encoding($false)
    # Manifest copy with version_number replaced textually, so the file's formatting stays as written.
    $manifestText = [IO.File]::ReadAllText($m.Path, $utf8)
    $stamped = [regex]::Replace($manifestText, '("version_number"\s*:\s*")[^"]*(")', "`${1}$Version`${2}")

    # $text is deliberately untyped: a [string] parameter turns $null into '' and every plain file copy would be
    # written as an empty file instead of being copied.
    function Add-Staged([string]$relPath, [string]$from, $text) {
        $to = Join-Path $stage $relPath
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
        if ($null -ne $text) { [IO.File]::WriteAllText($to, $text, $utf8) } else { Copy-Item -LiteralPath $from -Destination $to }
    }

    foreach ($k in $rootFiles.Keys) {
        if ($k -eq 'manifest.json') { Add-Staged $k $null $stamped } else { Add-Staged $k $rootFiles[$k] $null }
    }
    Add-Staged "$modRoot/manifest.json" $null $stamped

    $excludeFile = Join-Path $mod 'build-exclude.txt'
    $excludeDirs = @()
    if (Test-Path -LiteralPath $excludeFile) {
        $excludeDirs = @(Get-Content -LiteralPath $excludeFile -Encoding UTF8 | ForEach-Object { $_.Trim().Trim('/') } |
            Where-Object { $_ -and -not $_.StartsWith('#') })
    }
    foreach ($f in Get-ChildItem -LiteralPath $src -Recurse -File -Force) {
        $rel = $f.FullName.Substring($src.Length + 1).Replace('\', '/')
        if ($f.Name -like '*.import' -or $f.Name -like '*.uid' -or $f.Name -like '*.translation') { continue }
        if ($rel.Split('/') -contains '.godot') { continue }
        if (@($excludeDirs | Where-Object { $rel.StartsWith("$_/", [StringComparison]::Ordinal) }).Count -gt 0) { continue }
        Add-Staged "$modRoot/$rel" $f.FullName $null
    }

    # ---- zip the CONTENTS of the stage, in ordinal order, forward-slash names ----------------------------------
    $files = @(Get-ChildItem -LiteralPath $stage -Recurse -File -Force | ForEach-Object {
        [pscustomobject]@{ Name = $_.FullName.Substring($stage.Length + 1).Replace('\', '/'); Path = $_.FullName }
    })
    $names = New-Object 'System.Collections.Generic.List[string]'
    $byName = @{}
    foreach ($f in $files) { $names.Add($f.Name); $byName[$f.Name] = $f.Path }
    $names.Sort([StringComparer]::Ordinal)

    $zipStream = [IO.File]::Open($zipPath, [IO.FileMode]::Create)
    try {
        $archive = New-Object System.IO.Compression.ZipArchive($zipStream, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($n in $names) {
                $entry = $archive.CreateEntry($n, [System.IO.Compression.CompressionLevel]::Optimal)
                $entry.LastWriteTime = [DateTimeOffset](Get-Item -LiteralPath $byName[$n]).LastWriteTime
                $in = [IO.File]::OpenRead($byName[$n])
                try { $o = $entry.Open(); try { $in.CopyTo($o) } finally { $o.Dispose() } } finally { $in.Dispose() }
                Write-Host "  + $n"
            }
        } finally { $archive.Dispose() }
    } finally { $zipStream.Dispose() }

    # ---- verify what was written ---------------------------------------------------------------------------------
    $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $zn = @($zip.Entries | ForEach-Object { $_.FullName })
        if ($zn.Count -ne $names.Count) { throw "Verification: expected $($names.Count) entries, zip has $($zn.Count)" }
        $bad = @($zn | Where-Object { $_.Contains('\') -or -not ($_.StartsWith("$modRoot/") -or $rootFiles.Contains($_)) })
        if ($bad.Count -gt 0) { throw "Verification: unexpected entry name '$($bad[0])'" }
        foreach ($req in @($rootFiles.Keys) + @("$modRoot/manifest.json", "$modRoot/mod_main.gd")) {
            if ($zn -notcontains $req) { throw "Verification: $req missing from the zip" }
        }
        # Every entry must have the size of the file it was staged from (catches silently empty files).
        foreach ($e in $zip.Entries) {
            $expected = (Get-Item -LiteralPath $byName[$e.FullName]).Length
            if ($e.Length -ne $expected) { throw "Verification: $($e.FullName) is $($e.Length) bytes in the zip, expected $expected" }
        }
        $bannedExt = @($zn | Where-Object { $_ -match '\.(import|uid|translation)$' -or $_ -match '(^|/)\.godot/' })
        if ($bannedExt.Count -gt 0) { throw "Verification: generated file in the zip: '$($bannedExt[0])'" }
        foreach ($mp in 'manifest.json', "$modRoot/manifest.json") {
            $r = New-Object IO.StreamReader($zip.GetEntry($mp).Open(), $utf8)
            try { $zm = $r.ReadToEnd() | ConvertFrom-Json } finally { $r.Dispose() }
            if ([string]$zm.version_number -ne $Version) { throw "Verification: $mp has version $($zm.version_number), expected $Version" }
        }
    } finally { $zip.Dispose() }

    Write-Host "Built $($names.Count) files, version $Version ($([math]::Round((Get-Item -LiteralPath $zipPath).Length / 1KB, 1)) KiB)"
    Write-Host $zipPath   # keep as the last line
    exit 0
}
catch {
    [Console]::Error.WriteLine("package.ps1 failed: $($_.Exception.Message)")
    exit 1
}
