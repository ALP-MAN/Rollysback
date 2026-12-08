param(
    [string]$RepoUrl = "https://raw.githubusercontent.com/ALP-MAN/Rollysback/main",
    [string]$TargetAppsDir = ".\iso_root\APPS",
    [string]$PackageId = "all"
)

Write-Host "=== SORF CORPORATION - ROLLY PACKAGE SYNC v0.1 ===" -ForegroundColor Cyan

if (-not (Test-Path $TargetAppsDir)) {
    New-Item -ItemType Directory -Path $TargetAppsDir -Force | Out-Null
}

$indexUrl = "$RepoUrl/index.json"
Write-Host "[1/3] Rollysback katalogu okunuyor: $indexUrl" -ForegroundColor Yellow

try {
    $catalog = Invoke-RestMethod -Uri $indexUrl -Method Get -ErrorAction Stop
} catch {
    Write-Host "HATA: index.json alinamadi! GitHub deposunun Public oldugundan ve URL'nin dogrulugundan emin ol." -ForegroundColor Red
    exit 1
}

$packages = $catalog.packages
if ($PackageId -ne "all") {
    $packages = $packages | Where-Object { $_.id -eq $PackageId }
}

if (-not $packages) {
    Write-Host "UYARI: Indirilecek uygun paket bulunamadi." -ForegroundColor Yellow
    exit 0
}

Write-Host "[2/3] Paketler indiriliyor ve SHA-256 dogrulamasi yapiliyor..." -ForegroundColor Yellow

foreach ($pkg in $packages) {
    $pkgUrl = "$RepoUrl/$($pkg.file)"
    $fileName = Split-Path $pkg.file -Leaf
    $destPath = Join-Path $TargetAppsDir $fileName

    Write-Host " -> Indiriliyor: $($pkg.name) ($($pkg.version))..." -NoNewline
    try {
        Invoke-WebRequest -Uri $pkgUrl -OutFile $destPath -ErrorAction Stop
        $actualHash = (Get-FileHash -Path $destPath -Algorithm SHA256).Hash.ToLower()

        if ($pkg.sha256 -ne "0000000000000000000000000000000000000000000000000000000000000000" -and $actualHash -ne $pkg.sha256.ToLower()) {
            Remove-Item $destPath -Force
            Write-Host " [SHA-256 HATASI!]" -ForegroundColor Red
        } else {
            Write-Host " [OK - $((Get-Item $destPath).Length) bayt]" -ForegroundColor Green
        }
    } catch {
        Write-Host " [INDIRME HATASI]" -ForegroundColor Red
    }
}

Write-Host "[3/3] Senkronizasyon tamamlandi! Paketler '$TargetAppsDir' dizinine hazirlandi." -ForegroundColor Cyan
