# Screenshot iteration loop helper
# Usage: .\screenshot-loop.ps1 -Url "http://127.0.0.1:8765/" -Iter "iter5"

param(
    [string]$Url = "http://127.0.0.1:8765/",
    [string]$Iter = "iter1",
    [string]$OutDir = "C:\Users\PC\Projects\screenshots",
    [int]$Width = 1300,
    [int]$Height = 950,
    [int]$VirtualTime = 5000,
    [string[]]$Screens = @(""),
    [string[]]$Overlays = @()
)

$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chrome)) {
    $chrome = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
if (-not (Test-Path $chrome)) {
    Write-Error "Chrome not found"
    exit 1
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Take-Screenshot {
    param([string]$Suffix, [string]$Query)
    $cb = Get-Random
    $u = "$Url" + "?cb=$cb" + $Query
    $out = "$OutDir\$Iter-$Suffix.png"
    & $chrome --headless=new --disable-gpu --hide-scrollbars `
        --window-size=$Width,$Height --virtual-time-budget=$VirtualTime `
        --screenshot="$out" "$u" 2>$null | Out-Null
    if (Test-Path $out) {
        $sz = (Get-Item $out).Length
        Write-Host "  ✓ $Iter-$Suffix.png ($sz bytes)"
    } else {
        Write-Host "  ✗ FAILED $Suffix"
    }
}

Write-Host "Taking screenshots for iter '$Iter'..."

# Main screenshot (default screen)
Take-Screenshot -Suffix "home" -Query ""

# Extra screens (via ?screen=X)
foreach ($s in $Screens) {
    if ($s -ne "" -and $s -ne "home") {
        Take-Screenshot -Suffix "screen-$s" -Query "&screen=$s"
    }
}

# Overlays (via ?open=X — modal, drawer, notif)
foreach ($o in $Overlays) {
    if ($o -ne "") {
        Take-Screenshot -Suffix "open-$o" -Query "&open=$o"
    }
}

Write-Host ""
Write-Host "Output in: $OutDir"
Write-Host "Screenshots starting with: $Iter-"
