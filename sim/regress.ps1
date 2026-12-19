param(
    [int[]]$Seeds = @(1, 7, 42),
    [string]$VivadoBin = '',
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
if (@($Seeds | Sort-Object -Unique).Count -lt 2) { throw 'Supply at least two distinct seeds.' }
$results = Join-Path (Split-Path -Parent $PSScriptRoot) 'results'
New-Item -ItemType Directory -Path $results -Force | Out-Null
$report = Join-Path $results 'regression.txt'
'APB regression' | Set-Content -LiteralPath $report
$cases = @(
    foreach ($name in 'smoke','error','byte_write','mask','back_to_back','reset','wait') {
        @{ TestName = "apb_$($name)_test"; Seed = 1 }
    }
    foreach ($seed in $Seeds) {
        @{ TestName = 'apb_random_test'; Seed = $seed }
    }
    foreach ($name in 'timeout','protocol_fault','response_fault') {
        @{ TestName = "apb_$($name)_test"; Seed = 1; CheckDetection = $true }
    }
)

# Bit i represents one hit bin, with the least significant bit numbered zero.
$widths = [ordered]@{ masks=48; ops=6; pairs=4; gaps=3; waits=3; patterns=5; responses=2 }
$merged = @{}
$failures = 0
$transfers = 0
$reuse = $SkipBuild.IsPresent
foreach ($case in $cases) {
    $tag = "$($case.TestName)_seed$($case.Seed)"
    $log = Join-Path $results "runs/$tag/simulate.log"
    try {
        & (Join-Path $PSScriptRoot 'run_tb.ps1') @case -VivadoBin $VivadoBin -SkipBuild:$reuse | Out-Null
        $reuse = $true
        if ($case.CheckDetection) {
            "DETECTED $tag" | Add-Content -LiteralPath $report
            continue
        }
        $line = (Select-String -LiteralPath $log -SimpleMatch '[APB_COVERAGE] samples=').Line
        $summary = (Select-String -LiteralPath $log -SimpleMatch '[APB_SCOREBOARD] Observed=').Line
        if ($summary -notmatch 'Observed=(\d+)') { throw 'Missing scoreboard count' }
        $count = [int]$Matches[1]
        if ($line -notmatch 'samples=(\d+)' -or [int]$Matches[1] -ne $count) {
            throw 'Coverage sample count does not match completed transfers'
        }
        foreach ($field in $widths.Keys) {
            if ($line -notmatch " $field=([0-9a-f]+)\b") { throw "Missing coverage field $field" }
            $merged[$field] = [long]$merged[$field] -bor [Convert]::ToInt64($Matches[1],16)
        }
        $transfers += $count
        "PASS $tag transfers=$count" | Add-Content -LiteralPath $report
    } catch {
        $failures++
        "FAIL $tag $_" | Add-Content -LiteralPath $report
        Write-Warning "$tag $_"
        if (!$reuse) { throw }
    }
}
$hit = 0
$total = 0
foreach ($field in $widths.Keys) {
    $missing = @(for ($i=0; $i -lt $widths[$field]; $i++) {
        if (!([long]$merged[$field] -band ([long]1 -shl $i))) { $i }
    })
    $total += $widths[$field]
    $hit += $widths[$field] - $missing.Count
    "$field $($widths[$field] - $missing.Count)/$($widths[$field]) missing=[$($missing -join ',')]" |
        Add-Content -LiteralPath $report
}
$summary = "cases=$($cases.Count) failures=$failures transfers=$transfers coverage=$hit/$total"
$summary | Add-Content -LiteralPath $report
if ($failures -or $hit -ne $total) { throw "Regression failed. $summary. See $report" }
Write-Host "PASS: $summary. See $report"
