<#
Measure GET /tasks response latency against a running local FastAPI backend.

Example:
  powershell -ExecutionPolicy Bypass -File experiments/scripts/measure_api_latency.ps1
  powershell -ExecutionPolicy Bypass -File experiments/scripts/measure_api_latency.ps1 -Trials 10 -BaseUrl http://127.0.0.1:8000

This creates a new timestamped CSV in experiments/data. It does not overwrite
performance_trials.csv or the previously recorded measurements.
#>

param(
    [string]$BaseUrl = "http://127.0.0.1:8000",
    [ValidateRange(1, 1000)]
    [int]$Trials = 5
)

$ErrorActionPreference = "Stop"
$Endpoint = "$($BaseUrl.TrimEnd('/'))/tasks"
$OutputDirectory = Join-Path $PSScriptRoot "..\data"
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$OutputFile = Join-Path $OutputDirectory "api_latency_run_$Timestamp.csv"

$Measurements = @()
for ($i = 1; $i -le $Trials; $i++) {
    $Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $StatusCode = $null
    $Success = $false

    try {
        $Response = Invoke-WebRequest -Uri $Endpoint -Method Get -TimeoutSec 30 -UseBasicParsing
        $StatusCode = [int]$Response.StatusCode
        $Success = ($StatusCode -ge 200 -and $StatusCode -lt 300)
    }
    catch {
        $Stopwatch.Stop()
        throw "Trial $i failed for $Endpoint. Check that the FastAPI backend is running. Details: $($_.Exception.Message)"
    }
    finally {
        if ($Stopwatch.IsRunning) {
            $Stopwatch.Stop()
        }
    }

    $Measurements += [pscustomobject]@{
        timestamp_utc = (Get-Date).ToUniversalTime().ToString("o")
        trial          = $i
        endpoint       = $Endpoint
        status_code    = $StatusCode
        latency_ms     = [math]::Round($Stopwatch.Elapsed.TotalMilliseconds, 2)
        successful     = $Success
    }
}

$Measurements | Export-Csv -Path $OutputFile -NoTypeInformation -Encoding UTF8
Write-Host "Recorded $($Measurements.Count) API trials in: $OutputFile"
$Measurements | Format-Table trial, status_code, latency_ms, successful -AutoSize
