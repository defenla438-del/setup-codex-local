# ============================================
# CC Switch + Codex proxy bypass setup script
# ============================================

# Step 1: Write codex-local function to Profile
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Step 1: Write codex-local function" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$profilePath = "$env:USERPROFILE\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1"
$profileDir = Split-Path $profilePath -Parent

if (!(Test-Path $profileDir)) {
    New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
}

$functionCode = @'
function codex-local {
    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    $origProxy = (Get-ItemProperty $regPath).ProxyEnable
    $origHttp = $env:HTTP_PROXY
    $origHttps = $env:HTTPS_PROXY

    Set-ItemProperty -Path $regPath -Name ProxyEnable -Value 0
    $env:HTTP_PROXY = ''
    $env:HTTPS_PROXY = ''

    $codexPath = Join-Path $env:APPDATA 'npm\codex.cmd'
    & $codexPath @args

    Set-ItemProperty -Path $regPath -Name ProxyEnable -Value $origProxy
    $env:HTTP_PROXY = $origHttp
    $env:HTTPS_PROXY = $origHttps
}
'@

Set-Content -Path $profilePath -Value $functionCode -Encoding UTF8

Write-Host "  Profile: $profilePath"
Write-Host "  [OK] Done" -ForegroundColor Green
Write-Host ""

# Step 2: Run codex-local
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Step 2: Run codex-local" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

. $profilePath

Write-Host "  Sending test request..."
$output = codex-local exec --skip-git-repo-check "say hello" 2>&1
$hasResult = ($output | Where-Object { $_ -match "Hello|hello" }) -ne $null

if ($hasResult) {
    Write-Host "  Codex response: OK" -ForegroundColor Green
} else {
    Write-Host "  Codex response: FAIL" -ForegroundColor Red
    Write-Host "  Raw output:"
    $output | ForEach-Object { Write-Host "    $_" }
}
Write-Host ""

# Step 3: Self-test
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Step 3: Self-test" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$output2 = codex-local exec --skip-git-repo-check "1+1=?" 2>&1
$hasResult2 = ($output2 | Where-Object { $_ -match "2" }) -ne $null

$proxy = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings').ProxyEnable

Write-Host "  Codex response: $(if($hasResult2){'OK'}else{'FAIL'})"
Write-Host "  Proxy restored: $(if($proxy -eq 1){'YES'}else{'NO'})"

Write-Host ""
if ($hasResult2 -and $proxy -eq 1) {
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  ALL PASSED" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "  Usage: open PowerShell, type:" -ForegroundColor White
    Write-Host '    codex-local "your prompt"' -ForegroundColor Yellow
} else {
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "  FAILED - check output above" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
}
