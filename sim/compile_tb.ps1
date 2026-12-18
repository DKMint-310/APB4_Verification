param([string]$VivadoBin = '')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDir = Join-Path $projectRoot 'results/tb_compile'
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
if ($VivadoBin) {
    $compiler = Join-Path $VivadoBin 'xvlog.bat'
    if (-not (Test-Path -LiteralPath $compiler)) { throw "Missing compiler: $compiler" }
} else {
    $compiler = (Get-Command xvlog -ErrorAction Stop).Source
}
$sourcePaths = @()
foreach ($fileList in @('dut.f', 'tb.f')) {
    foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot $fileList)) {
        if ($line.Trim() -and -not $line.Trim().StartsWith('#')) {
            $sourcePaths += Join-Path $projectRoot $line.Trim()
        }
    }
}
foreach ($source in $sourcePaths) {
    if (-not (Test-Path -LiteralPath $source)) { throw "Missing source: $source" }
}
$compileArgs = @('-sv', '-L', 'uvm')
foreach ($includeDir in @('third_party/apb/include', 'third_party/common_cells/include',
                          'tb/agent', 'tb/env', 'tb/sequences', 'tb/tests')) {
    $compileArgs += @('-i', (Join-Path $projectRoot $includeDir))
}
$compileArgs += $sourcePaths
$compileArgs += @('-log', 'compile.log')
Push-Location $outputDir
try {
    & $compiler @compileArgs
    if ($LASTEXITCODE -ne 0) { throw 'Testbench compilation failed; inspect results/tb_compile/compile.log' }
    Write-Host 'PASS: source compilation only. Run sim/run_tb.ps1 for elaboration and simulation.'
} finally {
    Pop-Location
}
