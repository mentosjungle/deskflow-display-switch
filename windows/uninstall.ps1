Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like "*deskflow-display-switch*watch.ps1*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) "deskflow-display-switch.lnk") -ErrorAction SilentlyContinue
Remove-Item "$env:LOCALAPPDATA\deskflow-display-switch" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Uninstalled"
