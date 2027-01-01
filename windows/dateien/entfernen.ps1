param([string]$Konto='')
Get-Process Systempanel -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
Unregister-ScheduledTask Systempanel -Confirm:$false -ErrorAction SilentlyContinue
Remove-Item "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Systempanel.lnk" -ErrorAction SilentlyContinue
netsh advfirewall firewall delete rule name="Systempanel Fernanzeige" | Out-Null; Remove-Item HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Systempanel -ErrorAction SilentlyContinue
foreach($f in 'Systempanel.exe','Systempanel.cs','Entfernen.exe','LIESMICH.txt'){Remove-Item "$env:ProgramFiles\Systempanel\$f" -ErrorAction SilentlyContinue}; Remove-Item "$env:ProgramFiles\Systempanel" -ErrorAction SilentlyContinue
Write-Host '  Systempanel ist entfernt.' -ForegroundColor Green
