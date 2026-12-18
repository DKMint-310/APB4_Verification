param(
    [ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*$')]
    [string]$TestName = 'apb_smoke_test',
    [int]$Seed = 1,
    [string]$VivadoBin = '',
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$buildDir = Join-Path $projectRoot 'results/tb_compile'
$runDir = Join-Path $projectRoot "results/runs/${TestName}_seed${Seed}"
New-Item -ItemType Directory -Path $runDir -Force | Out-Null

if (-not $VivadoBin) {
    $VivadoBin = Split-Path -Parent (Get-Command xvlog -ErrorAction Stop).Source
}
$elaborator = Join-Path $VivadoBin 'xelab.bat'
$simulator = Join-Path $VivadoBin 'xsim.bat'
foreach ($tool in @($elaborator, $simulator)) {
    if (-not (Test-Path -LiteralPath $tool)) { throw "Missing tool: $tool" }
}

if (-not $SkipBuild) {
    & (Join-Path $PSScriptRoot 'compile_tb.ps1') -VivadoBin $VivadoBin
    Push-Location $buildDir
    try {
        & $elaborator -L uvm -timescale 1ns/1ps -debug typical work.tb_top -s apb_tb_sim -log elaborate.log
        if ($LASTEXITCODE -ne 0) { throw 'Elaboration failed; inspect results/tb_compile/elaborate.log' }
    } finally {
        Pop-Location
    }
}

$logPath = Join-Path $runDir 'simulate.log'
# Keep plusargs containing '=' intact through Vivado's Windows batch wrappers.
$optionsPath = Join-Path $runDir 'xsim.args'
$simulationOptions = @(
    '-tclbatch "{0}"' -f ((Join-Path $PSScriptRoot 'run.tcl') -replace '\\', '/')
    '-onerror quit'
    '-sv_seed {0}' -f $Seed
    '-testplusarg "UVM_TESTNAME={0}"' -f $TestName
    '-log "{0}"' -f ($logPath -replace '\\', '/')
    '-wdb "{0}"' -f ((Join-Path $runDir 'waves.wdb') -replace '\\', '/')
    '-cov_db_dir "{0}"' -f ($runDir -replace '\\', '/')
)
$simulationOptions | Set-Content -LiteralPath $optionsPath -Encoding ASCII
Push-Location $buildDir
try {
    & $simulator apb_tb_sim -f $optionsPath
    if ($LASTEXITCODE -ne 0) { throw "Simulation failed; inspect $logPath" }
} finally {
    Pop-Location
}

# XSim may exit zero even when UVM reported errors: require real checker evidence.
$logText = Get-Content -LiteralPath $logPath -Raw
$errors = [regex]::Match($logText, '(?m)^UVM_ERROR\s*:\s*(\d+)\s*$')
$fatals = [regex]::Match($logText, '(?m)^UVM_FATAL\s*:\s*(\d+)\s*$')
$summary = [regex]::Match($logText,
    'Observed=(\d+) mismatches=(\d+) resets=(\d+) expected=(-?\d+)')
if (-not $errors.Success -or -not $fatals.Success -or -not $summary.Success) {
    throw "Incomplete UVM/checker report; inspect $logPath"
}
if ([int]$errors.Groups[1].Value -ne 0 -or [int]$fatals.Groups[1].Value -ne 0 -or
    [int]$summary.Groups[1].Value -le 0 -or
    [int]$summary.Groups[2].Value -ne 0 -or [int]$summary.Groups[3].Value -le 0 -or
    [int]$summary.Groups[1].Value -ne [int]$summary.Groups[4].Value) {
    throw "FAIL: $TestName seed=$Seed; inspect $logPath"
}
Write-Host "PASS: $TestName seed=$Seed, $($summary.Groups[1].Value) observed transfers. Log: $logPath"
