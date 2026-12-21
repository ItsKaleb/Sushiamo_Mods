# Helpers shared by the scripts in this folder (dot-source it: `. (Join-Path $PSScriptRoot '_common.ps1')`).
# Runs on Windows PowerShell 5.1 and PowerShell 7+.

# Loads KEY=VALUE lines from <repo>/.env into the process environment. Variables that are already set win,
# so a value passed by the caller (or by CI) is never overridden by the file.
function Import-DotEnv([string]$repoRoot) {
    $file = Join-Path $repoRoot '.env'
    if (-not (Test-Path -LiteralPath $file)) { return }
    foreach ($line in Get-Content -LiteralPath $file -Encoding UTF8) {
        $t = $line.Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        $i = $t.IndexOf('=')
        if ($i -lt 1) { continue }
        $key = $t.Substring(0, $i).Trim()
        $val = $t.Substring($i + 1).Trim().Trim('"').Trim("'")
        if (-not [Environment]::GetEnvironmentVariable($key)) { [Environment]::SetEnvironmentVariable($key, $val, 'Process') }
    }
}

# Reads <modDir>/manifest.json and returns its fields plus the Godot mod id ("<namespace>-<name>").
function Read-ModManifest([string]$modDir) {
    $path = Join-Path $modDir 'manifest.json'
    if (-not (Test-Path -LiteralPath $path)) { throw "Manifest not found: $path" }
    $json = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($field in 'namespace', 'name', 'version_number') {
        if ([string]::IsNullOrWhiteSpace([string]$json.$field)) { throw "'$field' missing in $path" }
    }
    return [pscustomobject]@{
        Path      = $path
        Namespace = [string]$json.namespace
        Name      = [string]$json.name
        Version   = [string]$json.version_number
        Id        = "$($json.namespace)-$($json.name)"
    }
}

function Assert-SemVer([string]$version, [string]$what) {
    if ($version -notmatch '^\d+\.\d+\.\d+$') {
        throw "$what '$version' is not MAJOR.MINOR.PATCH (required by the mod loader)"
    }
}

function Get-RequiredEnv([string]$name, [string]$hint) {
    $v = [Environment]::GetEnvironmentVariable($name)
    if ([string]::IsNullOrWhiteSpace($v)) { throw "$name is not set. $hint (see .env.example)" }
    return $v
}
