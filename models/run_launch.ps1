# Starts one GAMA headless launch, enforces a time limit and checks that the launch wrote
# the expected number of runs. Called by run_v236.bat; not meant to be started by hand.
# Exit codes: 0 ok, 97 no output file, 98 incomplete output, 99 time limit, other = GAMA's.
param(
    [string]$HeadlessBat,
    [string]$Plan,
    [string]$OutDir,
    [string]$Console,
    [string]$Milestones,
    [int]$Expected,
    [int]$TimeoutMin
)
$headlessDir = Split-Path -Parent $HeadlessBat
$inner = '"' + $HeadlessBat + '" "' + $Plan + '" "' + $OutDir + '" > "' + $Console + '" 2>&1'
$p = Start-Process -FilePath $env:ComSpec -ArgumentList ('/d /s /c "' + $inner + '"') `
        -WorkingDirectory $headlessDir -PassThru -WindowStyle Hidden
$null = $p.Handle
if (-not $p.WaitForExit($TimeoutMin * 60000)) {
    & taskkill.exe /T /F /PID $p.Id 2>&1 | Out-Null
    Write-Output "    time limit of $TimeoutMin min reached, process stopped"
    exit 99
}
$p.WaitForExit()
$rc = $p.ExitCode
if ($rc -ne 0) { Write-Output "    GAMA exit code $rc"; exit $rc }
if (-not (Test-Path -LiteralPath $Milestones)) { Write-Output "    no output file $Milestones"; exit 97 }
$n = @(Get-Content -LiteralPath $Milestones | Where-Object { $_.Trim() -ne '' -and -not $_.StartsWith('model_version') }).Count
if ($n -ne $Expected) { Write-Output "    incomplete: $n of $Expected runs"; exit 98 }
$errs = @(Select-String -LiteralPath $Console -Pattern 'Runtime error' -SimpleMatch).Count
Write-Output "    ok: $n runs, $errs runtime error lines in console"
exit 0
