# launch.ps1 — Reliable persistent launcher for SIH25022
# Starts both servers in background jobs and tails their output.
# Run: powershell -ExecutionPolicy Bypass -File launch.ps1

$root     = Split-Path -Parent $MyInvocation.MyCommand.Path
$backend  = Join-Path $root "backend"
$frontend = Join-Path $root "frontend"

Write-Host ""
Write-Host "  SIH25022 - AI Rail Traffic Controller" -ForegroundColor Cyan
Write-Host "  Starting servers..." -ForegroundColor Gray
Write-Host ""

# Kill anything on 8000 / 5173
foreach ($port in @(8000, 5173)) {
    $pids = (Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue).OwningProcess
    if ($pids) { Stop-Process -Id $pids -Force -ErrorAction SilentlyContinue }
}
Start-Sleep -Milliseconds 500

# Start backend
$beJob = Start-Job -Name "RailBackend" -ScriptBlock {
    param($dir)
    Set-Location $dir
    python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
} -ArgumentList $backend

# Start frontend
$feJob = Start-Job -Name "RailFrontend" -ScriptBlock {
    param($dir)
    Set-Location $dir
    node node_modules/vite/bin/vite.js --host 0.0.0.0 --port 5173
} -ArgumentList $frontend

Write-Host "  Waiting for servers to boot..." -ForegroundColor Gray
Start-Sleep -Seconds 8

# Verify backend
$beOk = $false
try {
    $r = Invoke-RestMethod "http://localhost:8000/health" -TimeoutSec 5
    $beOk = $true
    Write-Host "  [OK] Backend  http://localhost:8000  (trains: $($r.train_count))" -ForegroundColor Green
} catch {
    Write-Host "  [!!] Backend not responding" -ForegroundColor Red
}

# Verify frontend
$feOk = $false
try {
    $null = Invoke-WebRequest "http://localhost:5173" -TimeoutSec 5 -UseBasicParsing
    $feOk = $true
    Write-Host "  [OK] Frontend http://localhost:5173" -ForegroundColor Green
} catch {
    Write-Host "  [!!] Frontend not responding" -ForegroundColor Red
}

Write-Host ""
if ($feOk) {
    Write-Host "  Opening dashboard in browser..." -ForegroundColor Cyan
    Start-Process "http://localhost:5173"
}

Write-Host ""
Write-Host "  Press Ctrl+C to stop all servers." -ForegroundColor Gray
Write-Host ""

# Keep alive and stream logs
try {
    while ($true) {
        $beJob | Receive-Job | ForEach-Object { Write-Host "[backend] $_" -ForegroundColor DarkGray }
        $feJob | Receive-Job | ForEach-Object { Write-Host "[vite]    $_" -ForegroundColor DarkGray }
        Start-Sleep -Seconds 3
    }
} finally {
    Stop-Job $beJob, $feJob -ErrorAction SilentlyContinue
    Remove-Job $beJob, $feJob -ErrorAction SilentlyContinue
    Write-Host "Servers stopped." -ForegroundColor Yellow
}
