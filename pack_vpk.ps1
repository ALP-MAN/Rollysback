param(
    [Parameter(Mandatory=$true)][string]$PackageId,
    [Parameter(Mandatory=$true)][string]$Version,
    [Parameter(Mandatory=$true)][string]$InputBinPath,
    [string]$OutputDir = ".\packages"
)

if (-not (Test-Path $InputBinPath)) {
    Write-Host "HATA: Girdi dosyasi bulunamadi -> $InputBinPath" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

$payload = [System.IO.File]::ReadAllBytes((Resolve-Path $InputBinPath))
$header = New-Object byte[] 64

# 1. Magic: "VPK1" (0..3)
$magicBytes = [System.Text.Encoding]::ASCII.GetBytes("VPK1")
[Array]::Copy($magicBytes, 0, $header, 0, 4)

# 2. Format Version = 1 (4..5) & Arch = 0x01 x86_64 (6..7)
[Array]::Copy([BitConverter]::GetBytes([uint16]1), 0, $header, 4, 2)
[Array]::Copy([BitConverter]::GetBytes([uint16]1), 0, $header, 6, 2)

# 3. Package ID (8..31 - max 23 karakter + null)
$idBytes = [System.Text.Encoding]::ASCII.GetBytes($PackageId)
$idLen = [Math]::Min($idBytes.Length, 23)
[Array]::Copy($idBytes, 0, $header, 8, $idLen)

# 4. Version (32..43 - max 11 karakter + null)
$verBytes = [System.Text.Encoding]::ASCII.GetBytes($Version)
$verLen = [Math]::Min($verBytes.Length, 11)
[Array]::Copy($verBytes, 0, $header, 32, $verLen)

# 5. Payload Size (44..47) & Entry Offset = 64 (48..51)
[Array]::Copy([BitConverter]::GetBytes([uint32]$payload.Length), 0, $header, 44, 4)
[Array]::Copy([BitConverter]::GetBytes([uint32]64), 0, $header, 48, 4)

# Header + Payload birlestir ve .vpk olarak yaz
$outFileName = "$PackageId-$Version.vpk"
$outFullPath = Join-Path $OutputDir $outFileName

$finalBytes = New-Object byte[] ($header.Length + $payload.Length)
[Array]::Copy($header, 0, $finalBytes, 0, 64)
[Array]::Copy($payload, 0, $finalBytes, 64, $payload.Length)
[System.IO.File]::WriteAllBytes($outFullPath, $finalBytes)

# SHA-256 hesapla
$hash = (Get-FileHash -Path $outFullPath -Algorithm SHA256).Hash.ToLower()

Write-Host "`nBASARILI: Paket olusturuldu -> $outFullPath" -ForegroundColor Green
Write-Host "Toplam Boyut (size_bytes) : $($finalBytes.Length)" -ForegroundColor Cyan
Write-Host "SHA-256 Ozeti (sha256)    : $hash`n" -ForegroundColor Yellow
