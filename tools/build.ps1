# Build the local playtest using Godot 4.8. The default build leaves project files untouched.
[CmdletBinding()]
param(
    [ValidateSet('All', 'Windows', 'Android', 'Exports')]
    [string]$Target = 'All',
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'Light'
$engine = Join-Path $root '.engine'
$godot = (Get-Item -LiteralPath "$engine/Godot_v4.8-stable_win64_console.exe").FullName
$config = "$project/project.godot"
$presets = "$project/export_presets.cfg"
$settings = [IO.File]::ReadAllText($config)
$platforms = [IO.File]::ReadAllText($presets)
$release = [regex]::Match($settings, '(?m)^config/version="(\d+\.\d+\.\d+)"').Groups[1].Value
$code = [int][regex]::Match($platforms, '(?m)^version/code=(\d+)').Groups[1].Value
if (!$release -or !$code) { throw 'Missing application version or Android version code.' }

# Both presets inherit the display version from project.godot. Bump the build number once per release.
if ($Version -and $Version -ne $release) {
    if ([version]$Version -le [version]$release) { throw "New version must be higher than $release." }
    $utf8 = [Text.UTF8Encoding]::new($false)
    $settings = $settings.Replace(('config/version="{0}"' -f $release), ('config/version="{0}"' -f $Version))
    $platforms = $platforms -replace '(?m)^version/code=\d+', ('version/code=' + ($code + 1))
    [IO.File]::WriteAllText($presets, $platforms, $utf8)
    [IO.File]::WriteAllText($config, $settings, $utf8)
    $release = $Version
    $code++
}
Write-Host "Light $release (Android $code) - $Target"

function Invoke-LightGodot([string[]]$Options) {
    $lines = & $godot --headless --path $project @Options 2>&1
    if ($LASTEXITCODE -ne 0 -or $lines -match 'ERROR:|^FAIL\b|failures [1-9]') {
        $lines | Out-Host
        throw "Godot failed: $Options"
    }
    $lines | Select-String 'WARNING:|World assets|^PASS ' | ForEach-Object { Write-Host $_.Line }
}

Invoke-LightGodot @('--import')
if ($Target -in 'All', 'Exports') {
    Invoke-LightGodot @('--script', "$PSScriptRoot/export_assets.gd")
    Invoke-LightGodot @('--script', "$root/.qa/assets.gd")
    if ($Target -eq 'Exports') { return }
}

# Keep the old playtest available while the new binaries are being built and checked.
$stage = (New-Item -ItemType Directory -Path (Join-Path $engine ([IO.Path]::GetRandomFileName()))).FullName
$artifacts = [ordered]@{}
try {
    if ($Target -in 'All', 'Windows') {
        $exe = "$stage/Light.exe"
        Invoke-LightGodot @('--export-release', 'Windows', $exe)
        $info = (Get-Item -LiteralPath $exe).VersionInfo
        if ($info.FileVersion -ne "$release.0" -or $info.ProductVersion -ne "$release.0") {
            throw "Unexpected Windows version $($info.FileVersion)"
        }
        $artifacts['Windows/Light.exe'] = $exe
    }
    if ($Target -in 'All', 'Android') {
        $unsigned = "$stage/unsigned.apk"
        $apk = "$stage/Light.apk"
        $java = (Get-ChildItem -LiteralPath "$engine/jdk" -Recurse -Filter java.exe | Select-Object -First 1).FullName
        $sdk = "$engine/sdk/build-tools/36.1.0"
        $signer = "$sdk/lib/apksigner.jar"
        $key = "$engine/editor_data/keystores/debug.keystore"
        Invoke-LightGodot @('--export-release', 'Android', $unsigned)
        # Local debug certificate only. Production signing is separate.
        & $java -jar $signer sign --ks $key --ks-pass pass:android --out $apk $unsigned
        if ($LASTEXITCODE -ne 0) { throw 'APK signing failed.' }
        & $java -jar $signer verify $apk
        if ($LASTEXITCODE -ne 0) { throw 'APK verification failed.' }
        $package = & "$sdk/aapt.exe" dump badging $apk | Select-String '^package:'
        if ($LASTEXITCODE -ne 0 -or !$package -or !$package.Line.Contains("versionCode='$code' versionName='$release'")) {
            throw 'Unexpected Android version.'
        }
        $artifacts['Android/Light.apk'] = $apk
        $artifacts['Android/Light.apk.idsig'] = "$apk.idsig"
    }

    foreach ($name in $artifacts.Keys) {
        $dest = Join-Path "$root/Build" $name
        New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
        Move-Item -LiteralPath $artifacts[$name] -Destination $dest -Force
        Write-Host "Built $dest"
    }
} finally {
    foreach ($name in 'unsigned.apk','Light.exe','Light.apk','Light.apk.idsig') {
        $file = Join-Path $stage $name
        if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file }
    }
    if (!(Get-ChildItem -LiteralPath $stage -Force)) { [IO.Directory]::Delete($stage, $false) }
}
