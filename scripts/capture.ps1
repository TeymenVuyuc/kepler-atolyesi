[CmdletBinding()]
param(
    [string]$Scene = 'res://scenes/nbody_lab.tscn',
    [string]$Output = 'res://docs/screenshots/phase-03-system.png',
    [int]$Calls = 60,
    [int]$Steps = 2000,
    [int]$FinalWarpIndex = 3,
    [string]$SecondOutput = 'res://docs/screenshots/phase-03-orbit-earth.png',
    [int]$SecondCycles = 1,
    [int]$SecondCalls = 90,
    [int]$SecondSteps = 250
)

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

$captureArgs = @(
    '--path', $projectRoot,
    '--resolution', '1280x720',
    '-s', 'res://tools/capture_screenshot.gd',
    '--',
    "--scene=$Scene",
    "--output=$Output",
    "--calls=$Calls",
    "--steps=$Steps",
    "--final-warp-index=$FinalWarpIndex",
    "--second-output=$SecondOutput",
    "--second-cycles=$SecondCycles",
    "--second-calls=$SecondCalls",
    "--second-steps=$SecondSteps"
)

$ErrorActionPreference = 'Continue'
& $godot @captureArgs
exit $LASTEXITCODE
