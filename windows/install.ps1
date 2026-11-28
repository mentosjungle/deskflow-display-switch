# Usage:
#   powershell -ExecutionPolicy Bypass -File install.ps1                 show this PC's input value
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Target 0x11    install (start at logon, hidden)
param(
  [string]$Target,
  [string]$Log = "C:\Users\Public\deskflow.log"
)
$src = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not $Target) {
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$src\watch.ps1" -Detect
  Write-Host "After you get the other computer's value, run: install.ps1 -Target <value>"
  exit
}

$dest = "$env:LOCALAPPDATA\deskflow-display-switch"
New-Item -ItemType Directory -Force $dest | Out-Null
Copy-Item "$src\watch.ps1" $dest -Force

# Stop a previously installed instance
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like "*deskflow-display-switch*watch.ps1*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) "deskflow-display-switch.lnk"
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$s.TargetPath = "powershell.exe"
$s.Arguments = "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$dest\watch.ps1`" -Target $Target -Log `"$Log`""
$s.WindowStyle = 7
$s.Save()
Start-Process $lnk

if (-not (Test-Path $Log)) { Write-Host "WARNING: $Log not found. Enable 'Log to file' in Deskflow Preferences with this path." }
Write-Host "Installed: when input leaves this PC, the monitor switches to $Target"
