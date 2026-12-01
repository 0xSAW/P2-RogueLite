param(
    [Parameter(Mandatory = $false)][string]$ModDir = $PSScriptRoot
)

$Host.UI.RawUI.WindowTitle = "Portal 2 Roguelite - Debug Terminal"
$logPath = [System.IO.Path]::Combine($ModDir, 'console.log')

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  Portal 2 Roguelite - Live Debug Terminal" -ForegroundColor Cyan
Write-Host "  Watching: $logPath" -ForegroundColor DarkGray
Write-Host "  Press Ctrl+C to close this terminal." -ForegroundColor DarkGray
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host ""

while (-not (Test-Path $logPath)) {
    Write-Host "[Debug] Waiting for Portal 2 to create console.log..." -ForegroundColor Yellow
    Start-Sleep -Milliseconds 500
}

Get-Content -Path $logPath -Wait -Tail 50 | ForEach-Object {
    $line = $_
    if ($line -match '\[Roguelite\]') {
        Write-Host $line -ForegroundColor Cyan
    } elseif ($line -match '(?i)(SCRIPT ERROR|AN ERROR HAS OCCURED|ERROR:|failed|disconnect|missing|cannot)') {
        Write-Host $line -ForegroundColor Red
    } elseif ($line -match '(?i)(warning|unknown command)') {
        Write-Host $line -ForegroundColor Yellow
    } else {
        Write-Host $line -ForegroundColor Gray
    }
}
