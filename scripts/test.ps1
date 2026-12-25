[CmdletBinding()]
param()

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Resolve-GodotConsole {
    if ($env:GODOT_BIN -and (Test-Path -LiteralPath $env:GODOT_BIN)) {
        return $env:GODOT_BIN
    }
    $packagesRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
    if (Test-Path -LiteralPath $packagesRoot) {
        $package = Get-ChildItem -LiteralPath $packagesRoot -Directory -Filter 'GodotEngine.GodotEngine*' -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($package) {
            $exe = Get-ChildItem -LiteralPath $package.FullName -Filter '*_console.exe' -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($exe) { return $exe.FullName }
        }
    }
    foreach ($name in @('godot_console', 'godot')) {
        $command = Get-Command $name -ErrorAction SilentlyContinue
        if ($command) { return $command.Source }
    }
    return $null
}

$godot = Resolve-GodotConsole
if (-not $godot) {
    Write-Error 'Godot bulunamadi. GODOT_BIN ortam degiskenini Godot konsol exe yoluna ayarlayin.'
    exit 2
}

Write-Host "Godot: $godot"
$ErrorActionPreference = 'Continue'

# Refresh the global class cache and imports so a fresh clone can run tests.
& $godot --headless --path $projectRoot --editor --quit *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Error "Godot proje ice aktarimi basarisiz (kod $LASTEXITCODE)."
    exit $LASTEXITCODE
}

$output = & $godot --headless --path $projectRoot -s addons/gut/gut_cmdln.gd 2>&1
$exitCode = $LASTEXITCODE
$text = ($output | Out-String)
$output | ForEach-Object { $_.ToString() }

$hasSkippedScript = $text -match 'Ignoring script' -or $text -match '\[GUT WARNING\]' -or $text -match 'Warnings\s+[1-9]'
if ($exitCode -ne 0 -or $text -notmatch 'All tests passed!' -or $text -notmatch 'Tests\s+[1-9]' -or $hasSkippedScript) {
    Write-Error "Testler basarisiz, atlanmis test dosyasi veya uyari var (GUT cikis kodu: $exitCode)."
    exit 1
}

Write-Host 'Testler basariyla tamamlandi.'
exit 0
