# ----------------------------------------------------------
# Setup & Theme (Global)
# ----------------------------------------------------------
$Host.UI.RawUI.WindowTitle = "ANDROID ULTIMATE BACKUP & RESTORE TOOL"
$ErrorActionPreference = "Stop"

# Warna ANSI
$E = [char]27
$C_Cyan    = "$E[96m"
$C_Green   = "$E[92m"
$C_Yellow  = "$E[93m"
$C_Red     = "$E[91m"
$C_Gray    = "$E[90m"
$C_White   = "$E[97m"
$C_Bold    = "$E[1m"
$C_Reset   = "$E[0m"

# Path 7-Zip (Global Check)
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"
if (-not (Test-Path $sevenZipPath)) { $sevenZipPath = "C:\Program Files (x86)\7-Zip\7z.exe" }

function Show-Header {
    Clear-Host
    Write-Host "$C_Cyan$C_Bold"
    Write-Host "  +----------------------------------------------------------+"
    Write-Host "  |            ANDROID DATA MANAGEMENT SYSTEM v3.0           |"
    Write-Host "  +----------------------------------------------------------+$C_Reset"
}

# ----------------------------------------------------------
# MODUL 1: BACKUP ENGINE
# ----------------------------------------------------------
function Start-Backup {
    Show-Header
    Write-Host "`n$C_Yellow [ CONFIGURATION - BACKUP ]$C_Reset"
    $backupDir = Read-Host "  > Path Simpan Backup (PC)  "
    if (-not $backupDir) { return }
    if (-not (Test-Path $backupDir)) { New-Item -ItemType Directory -Path $backupDir | Out-Null }

    $androidPath = Read-Host "  > Folder/File Android      "
    if (-not $androidPath) { return }

    if (-not (Test-Path $sevenZipPath)) { Write-Host "$C_Red [!] Error: 7-Zip not found!$C_Reset"; pause; return }

    adb get-state 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host "$C_Red [!] Error: No ADB device detected!$C_Reset"; pause; return }

    Write-Host "$C_Gray [*] Calculating data size...$C_Reset"
    $duResult = adb shell "du -sb $androidPath" 2>$null
    $sourceBytes = [int64]($duResult -split "\s+")[0]
    if ($sourceBytes -le 0) { Write-Host "$C_Red [!] Error: Cannot access Android path!$C_Reset"; pause; return }

    $sourceMB = [math]::Round($sourceBytes / 1MB, 0)
    $sourceGB = [math]::Round($sourceBytes / 1GB, 2)
    $TS = Get-Date -Format "yyyyMMdd_HHmmss"
    $archive = Join-Path $backupDir "backup_android_$TS.tar"

    $startTime = Get-Date
    $process = Start-Process adb -ArgumentList "exec-out tar -czf - $androidPath" -RedirectStandardOutput $archive -NoNewWindow -PassThru

    while (-not $process.HasExited) {
        $currentSize = if (Test-Path $archive) { (Get-Item $archive).Length } else { 0 }
        $now = Get-Date
        $elapsed = $now - $startTime
        $progress = [math]::Min($currentSize / $sourceBytes, 1)
        $percent = [math]::Round($progress * 100, 1)
        $speedMB = if ($elapsed.TotalSeconds -gt 1) { [math]::Round(($currentSize / 1MB) / $elapsed.TotalSeconds, 2) } else { 0 }
        $remainingSec = if ($speedMB -gt 0) { ($sourceBytes - $currentSize) / ($speedMB * 1MB) } else { 0 }
        $eta = [TimeSpan]::FromSeconds([math]::Max($remainingSec, 0))

        $barWidth = 40
        $filled = [int]($progress * $barWidth)
        $bar = ("█" * $filled) + ("-" * ($barWidth - $filled))

        Show-Header
        Write-Host "  $C_Yellow STATUS:$C_Reset Backing up data..."
        Write-Host "  $C_Gray ----------------------------------------------------------$C_Reset"
        Write-Host "  SOURCE   : $C_White$androidPath$C_Reset"
        Write-Host "  TARGET   : $C_Cyan$(Split-Path $archive -Leaf)$C_Reset"
        Write-Host "  TOTAL    : $sourceMB MB (~$sourceGB GB)"
        Write-Host "  SPEED    : $C_Green $speedMB MB/s $C_Reset"
        Write-Host "  ETA      : $C_Yellow$($eta.ToString('hh\:mm\:ss'))$C_Reset"
        Write-Host "  PROGRESS : $C_Bold$C_Green$percent%$C_Reset [$bar]"
        Write-Host "  $C_Red$C_Bold [!] WARNING: DO NOT DISCONNECT USB CABLE$C_Reset"
        Start-Sleep -Milliseconds 800
    }

    Write-Host "`n$C_Cyan [*] Finalizing... (Extracting TAR archive)$C_Reset"
    $extractFolder = Join-Path $backupDir "_tmp_$TS"
    New-Item -ItemType Directory -Path $extractFolder | Out-Null
    Start-Process $sevenZipPath -ArgumentList "x `"$archive`" -o`"$extractFolder`" -y" -Wait -NoNewWindow
    $extractedFile = Get-ChildItem $extractFolder | Select-Object -First 1
    $finalFile = Join-Path $backupDir "$($extractedFile.Name).tar"
    Remove-Item $archive -Force
    Move-Item $extractedFile.FullName $finalFile -Force
    Remove-Item $extractFolder -Recurse -Force

    Show-Header
    Write-Host "`n$C_Green  BACKUP COMPLETED SUCCESSFULLY$C_Reset"
    Write-Host "  LOCATION : $C_Cyan$finalFile$C_Reset"
    Write-Host "  SIZE     : $sourceMB MB"
    pause
}

# ----------------------------------------------------------
# MODUL 2: RESTORE ENGINE
# ----------------------------------------------------------
function Start-Restore {
    Show-Header
    if (-not (Test-Path $sevenZipPath)) { Write-Host "$C_Red [!] Error: 7-Zip not found!$C_Reset"; pause; return }

    Write-Host "`n$C_Yellow [ CONFIGURATION - RESTORE ]$C_Reset"
    $inputPath = Read-Host "  > Drag & Drop file .tar ke sini "
    $tarPath = $inputPath.Trim('"')

    if (-not (Test-Path $tarPath)) { Write-Host "$C_Red [!] Error: File tidak ditemukan!$C_Reset"; pause; return }

    Write-Host "`n$C_Gray [*] Memeriksa koneksi perangkat...$C_Reset"
    $adbCheck = adb get-state 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Host "$C_Red [!] Error: Perangkat ADB tidak terdeteksi!$C_Reset"; pause; return }

    $tempFolder = Join-Path $PSScriptRoot "_restore_cache"
    if (Test-Path $tempFolder) { Remove-Item $tempFolder -Recurse -Force }
    New-Item -ItemType Directory -Path $tempFolder | Out-Null

    Show-Header
    Write-Host "`n  $C_Yellow [1/3]$C_Reset $C_White Mengekstrak file di PC...$C_Reset"
    & $sevenZipPath x "$tarPath" -o"$tempFolder" -y | Out-Null

    Write-Host "`n  $C_Yellow [2/3]$C_Reset $C_White Mengirim data ke HP...$C_Reset"
    Write-Host "  $C_Red$C_Bold [!] JANGAN CABUT KABEL USB$C_Reset"
    Push-Location $tempFolder
    adb push . /
    Pop-Location

    Write-Host "`n  $C_Yellow [3/3]$C_Reset $C_White Membersihkan Cache...$C_Reset"
    Remove-Item $tempFolder -Recurse -Force
    
    Show-Header
    Write-Host "`n$C_Green$C_Bold  RESTORE COMPLETED SUCCESSFULLY!$C_Reset"
    Write-Host "  SUMBER FILE : $(Split-Path $tarPath -Leaf)"
    pause
}

# ----------------------------------------------------------
# MAIN MENU LOOP
# ----------------------------------------------------------
do {
    Show-Header
    Write-Host "`n  $C_White Pilih aksi yang ingin dilakukan:$C_Reset"
    Write-Host "  $C_Cyan 1.$C_Reset Backup dari Android ke PC"
    Write-Host "  $C_Cyan 2.$C_Reset Restore dari PC ke Android"
    Write-Host "  $C_Red 3.$C_Reset Keluar"
    Write-Host ""
    $choice = Read-Host "  Pilihan Anda (1-3) "

    switch ($choice) {
        "1" { Start-Backup }
        "2" { Start-Restore }
        "3" { exit }
        default { Write-Host "$C_Red Pilihan tidak valid!$C_Reset"; Start-Sleep -Seconds 1 }
    }
} while ($true)