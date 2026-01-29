# 📱 Android Ultimate Backup & Restore Tool

**Android Data Management System v3.0** is a **PowerShell-based tool** designed to **backup and restore Android data to/from a Windows PC** using **ADB** and **7-Zip**, featuring **real-time progress, transfer speed, and ETA estimation**.

This tool is ideal for:

- Backing up specific Android folders (e.g. `/sdcard/WhatsApp`, `/sdcard/DCIM`)
- Restoring Android data quickly and safely
- Windows users who prefer a CLI tool with a user-friendly interface

---

## ✨ Features

- 📦 **Android → PC Backup**
  - Backup Android folders/files into `.tar` archives
  - Real-time progress bar
  - Transfer speed monitoring (MB/s)
  - Estimated time remaining (ETA)

- 🔄 **PC → Android Restore**
  - Restore `.tar` backups directly to Android device
  - Automatic extraction and ADB push

- 🎨 **Interactive Terminal UI**
  - Menu-based navigation
  - ANSI color output
  - Safety warnings during critical operations

- 🧠 **Smart Validation**
  - ADB connection check
  - 7-Zip installation detection
  - Android path & backup file validation

---

## 🖥️ Requirements

Make sure the following are installed before running the tool:

- **Windows 10 / 11**
- **PowerShell 5.1 or later**
- **ADB (Android Debug Bridge)**
  - Added to system `PATH`
- **7-Zip**
  - Default paths supported:
    - `C:\Program Files\7-Zip\7z.exe`
    - `C:\Program Files (x86)\7-Zip\7z.exe`
- **Android Device**
  - USB Debugging enabled
  - Stable USB connection (⚠️ do not disconnect during operation)

---

## 🚀 Usage

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/hapis1703/android-backup-tool.git
cd android-backup-tool
```
