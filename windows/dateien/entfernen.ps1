param([string]$Konto='')
Get-Process Systempanel -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
Unregister-ScheduledTask Systempanel -Confirm:$false -ErrorAction SilentlyContinue
Remove-Item "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Systempanel.lnk" -ErrorAction SilentlyContinue
foreach($f in 'Systempanel.exe','Systempanel.cs'){Remove-Item "$env:ProgramFiles\Systempanel\$f" -ErrorAction SilentlyContinue}; Remove-Item "$env:ProgramFiles\Systempanel" -ErrorAction SilentlyContinue
Write-Host '  Systempanel ist entfernt.' -ForegroundColor Green
