# Uebersetzt Systempanel.cs und Optionen.cs mit dem in Windows enthaltenen Compiler, richtet Autostart und Startmenue ein. Laedt nichts herunter.
param([string]$Konto='')
try{Start-Transcript (Join-Path (Split-Path $PSScriptRoot) 'protokoll-einrichtung.txt') -Force | Out-Null}catch{}
if(-not $Konto){$Konto="$env:USERDOMAIN\$env:USERNAME"}
$z="$env:ProgramFiles\Systempanel"; $exe="$z\Systempanel.exe"; $n="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
function Ende($t){Write-Host "  $t" -ForegroundColor Red; try{Stop-Transcript | Out-Null}catch{}; exit 1}
try{$sid=(New-Object Security.Principal.NTAccount $Konto).Translate([Security.Principal.SecurityIdentifier]).Value}catch{Ende "Benutzer $Konto wurde nicht gefunden."}
if(-not (Test-Path "$n\csc.exe")){Ende 'Der .NET-Compiler von Windows fehlt.'}
Write-Host "  Systempanel wird fuer $Konto eingerichtet ..."
Get-Process Systempanel -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1; New-Item -ItemType Directory -Force $z | Out-Null
$a=& "$n\csc.exe" /nologo /nowarn:618 /codepage:65001 /optimize+ /platform:x64 /target:winexe "/win32icon:$PSScriptRoot\Systempanel.ico" "/resource:$PSScriptRoot\laberpapa.png,laberpapa.png" "/out:$exe" "/lib:$n\WPF" /r:PresentationFramework.dll /r:PresentationCore.dll /r:WindowsBase.dll /r:System.Xaml.dll /r:System.Management.dll /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Core.dll /r:System.Web.Extensions.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:Microsoft.CSharp.dll "/resource:$PSScriptRoot\fern.html,fern.html" "$PSScriptRoot\Systempanel.cs" "$PSScriptRoot\Optionen.cs" "$PSScriptRoot\Fern.cs" "$PSScriptRoot\Hilfen.cs" "$PSScriptRoot\Laberdeck.cs" "$PSScriptRoot\Sprache.cs" "/resource:$PSScriptRoot\sprache.txt,sprache.txt"
if($LASTEXITCODE){$a; Ende 'Das Programm konnte nicht uebersetzt werden.'}
try{
  $tr=New-ScheduledTaskTrigger -AtLogOn -User $Konto; $tr.Delay='PT10S'
  Register-ScheduledTask Systempanel -Description 'Zeigt Systemwerte auf dem Desktop' -Action (New-ScheduledTaskAction -Execute $exe) -Trigger $tr -Principal (New-ScheduledTaskPrincipal -UserId $Konto -LogonType Interactive -RunLevel Highest) -Settings (New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries) -Force -ErrorAction Stop | Out-Null
  $s=New-Object -ComObject Schedule.Service; $s.Connect(); $s.GetFolder('\').GetTask('Systempanel').SetSecurityDescriptor("D:P(A;;FA;;;BA)(A;;FA;;;SY)(A;;GRGX;;;$sid)",0)
  $l=(New-Object -ComObject WScript.Shell).CreateShortcut("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Systempanel.lnk"); $l.TargetPath=$exe; $l.Description='Systemwerte auf dem Desktop'; $l.Save()
  Start-ScheduledTask Systempanel -ErrorAction Stop
}catch{Ende "Einrichtung fehlgeschlagen: $_"}
for($i=0;$i -lt 10 -and -not (Get-Process Systempanel -ErrorAction SilentlyContinue);$i++){Start-Sleep 1}
if(Get-Process Systempanel -ErrorAction SilentlyContinue){Write-Host '  FERTIG. Das Panel erscheint oben rechts auf dem Desktop.' -ForegroundColor Green}else{Ende 'Das Panel ist nicht gestartet.'}
if(-not (Get-Process HWiNFO64 -ErrorAction SilentlyContinue)){Write-Host '  HWiNFO laeuft nicht. Fuer Temperaturen und Luefter siehe LIESMICH.txt.' -ForegroundColor Yellow}

try{Stop-Transcript | Out-Null}catch{}
