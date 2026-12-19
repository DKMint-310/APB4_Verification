param(
    [ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*$')]
    [string]$TestName = 'apb_smoke_test',
    [int]$Seed = 1,
    [string]$VivadoBin = '',
    [switch]$SkipBuild,
    [switch]$CheckDetection
)
$ErrorActionPreference = 'Stop'
$detections = @{
    apb_timeout_test        = @{ Id = 'APB_TIMEOUT'; Count = 1; Mismatches = 0 }
    apb_protocol_fault_test = @{ Id = 'APB_PROTOCOL'; Count = 2; Mismatches = 0 }
    apb_response_fault_test = @{ Id = 'APB_RESPONSE'; Count = 1; Mismatches = 1 }
}
$target = @{ Count = 0; Mismatches = 0 }
if ($CheckDetection) {
    if (!$detections.ContainsKey($TestName)) { throw "No expected fault for $TestName" }
    $target = $detections[$TestName]
}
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
# A failed launch must never reuse an old PASS from this test and seed.
Set-Content -LiteralPath $logPath -Value '' -Encoding ASCII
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
$details = [regex]::Matches($logText, '(?m)^UVM_(?:ERROR|FATAL)\s+(?!:)\S.*$')
$first = ($details | Select-Object -First 3 | ForEach-Object { $_.Value.Trim() }) -join "`n"
if (!$errors.Success -or !$fatals.Success -or !$summary.Success -or
    !$logText.Contains("Running test $TestName...")) {
    throw "Incomplete UVM/checker report for $TestName; inspect $logPath`n$first"
}
if ([int]$errors.Groups[1].Value -ne $target.Count -or [int]$fatals.Groups[1].Value -ne 0 -or
    [int]$summary.Groups[1].Value -le 0 -or
    [int]$summary.Groups[2].Value -ne $target.Mismatches -or [int]$summary.Groups[3].Value -le 0 -or
    [int]$summary.Groups[1].Value -ne [int]$summary.Groups[4].Value) {
    throw "FAIL: $TestName seed=$Seed; inspect $logPath`n$first"
}
if ($CheckDetection) {
    $hits = @($details | Where-Object { $_.Value.Contains("[$($target.Id)]") })
    if ($hits.Count -ne $target.Count -or $details.Count -ne $target.Count) {
        throw "Wrong diagnostic for $TestName, expected $($target.Id); inspect $logPath`n$first"
    }
    Write-Host "DETECTED: $TestName seed=$Seed, $($target.Id) x$($hits.Count). Log: $logPath"
    return
}
Write-Host "PASS: $TestName seed=$Seed, $($summary.Groups[1].Value) observed transfers. Log: $logPath"
