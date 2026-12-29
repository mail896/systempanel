# Wird von den BAT-Dateien gestartet: schreibt ein Protokoll, holt Administratorrechte und fuehrt das gewuenschte Skript aus.
param([string]$Was='einrichten',[string]$Konto='',[switch]$Erhoeht)
$ordner=Split-Path $PSScriptRoot; $log=Join-Path $ordner 'protokoll-start.txt'
function N($t){ try{ Add-Content -LiteralPath $log "$(Get-Date -Format 'HH:mm:ss') $t" -ErrorAction Stop }catch{} }
if($Erhoeht){   # zweiter Start, jetzt mit Administratorrechten
  N "mit Administratorrechten: $Was"; $code=0
  try{ & (Join-Path $PSScriptRoot "$Was.ps1") -Konto $Konto *>&1 | ForEach-Object { Write-Host "$_"; N "  $("$_".Trim())" }; if($LASTEXITCODE){$code=$LASTEXITCODE} }catch{ $code=1; Write-Host "  FEHLER: $_" -ForegroundColor Red; N "FEHLER $_ $($_.InvocationInfo.PositionMessage)" }
  N "Ende, Code $code"; Start-Sleep 2; exit $code
}
$Konto="$env:USERDOMAIN\$env:USERNAME"
N "Windows $([Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion), Sprachmodus $($ExecutionContext.SessionState.LanguageMode), Ordner $ordner"
$sac=(Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState; N "Smart App Control: $sac (0 = aus)"
if($sac -eq 1 -and $Was -eq 'einrichten'){ Write-Host '  Achtung: "Smart App Control" ist eingeschaltet und blockiert das Panel vermutlich,' -ForegroundColor Yellow; Write-Host '  weil es selbst uebersetzt und nicht signiert ist.' -ForegroundColor Yellow }
# In einen eigenen Ordner auf C: kopieren, damit es auch von Netzlaufwerken, OneDrive und USB-Sticks klappt
$arbeit=Join-Path $env:TEMP 'Systempanel-Einrichtung'
try{
  if(Test-Path $arbeit){Remove-Item $arbeit -Recurse -Force}; New-Item -ItemType Directory -Force $arbeit | Out-Null; $arbeit=(Get-Item -LiteralPath $arbeit).FullName
  Copy-Item -LiteralPath $PSScriptRoot -Destination $arbeit -Recurse -Force; Get-ChildItem $arbeit -Recurse -File | Unblock-File
  foreach($f in 'protokoll-start.txt','protokoll-einrichtung.txt'){ $q=Join-Path $ordner $f; if(Test-Path -LiteralPath $q){Copy-Item -LiteralPath $q $arbeit} }
}catch{ N "FEHLER beim Kopieren: $_"; Write-Host "  FEHLER beim Kopieren nach ${arbeit}: $_" -ForegroundColor Red; exit 1 }
Write-Host '  Windows fragt gleich nach Administratorrechten, bitte mit Ja bestaetigen.'; Write-Host '  Die Abfrage liegt manchmal hinter anderen Fenstern oder blinkt in der Taskleiste.'; Write-Host ''
$a="-NoProfile -ExecutionPolicy Bypass -File `"$arbeit\dateien\start.ps1`" -Was $Was -Konto `"$Konto`" -Erhoeht"; $vorher=@(Get-Content (Join-Path $arbeit 'protokoll-start.txt') -ErrorAction SilentlyContinue).Count
try{ $p=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $a -Verb RunAs -PassThru -ErrorAction Stop }catch{ N "Administratorrechte nicht erhalten: $_"; Write-Host '  Keine Administratorrechte erhalten. Bitte noch einmal starten und mit Ja bestaetigen.' -ForegroundColor Red; Write-Host "  ($_)"; exit 1 }
Write-Host '  Laeuft in einem zweiten Fenster, bitte warten ...'; $p.WaitForExit(); $code=$p.ExitCode
$neu=@(Get-Content (Join-Path $arbeit 'protokoll-start.txt') -ErrorAction SilentlyContinue | Select-Object -Skip $vorher); if(-not $neu.Count){ $neu=@('Das zweite Fenster hat nichts gemeldet, vermutlich hat ein Schutzprogramm es beendet.'); if(-not $code){$code=1} }
foreach($z in $neu){ try{Add-Content -LiteralPath $log $z -ErrorAction Stop}catch{}; Write-Host "  $z" }
foreach($f in 'protokoll-einrichtung.txt','Systempanel-Diagnose.txt'){ $q=Join-Path $arbeit $f; if(Test-Path $q){ $z=Join-Path $ordner $f; try{Copy-Item $q $z -Force -ErrorAction Stop}catch{ $z=Join-Path ([Environment]::GetFolderPath('Desktop')) $f; Copy-Item $q $z -Force }; if($Was -eq 'diagnose' -and $f -like '*Diagnose*'){ Write-Host ''; Write-Host "  Bitte diese Datei schicken: $z" -ForegroundColor Green; Start-Process explorer.exe "/select,`"$z`"" } } }
N "Fertig, Code $code"; Write-Host ''
if($code){ Write-Host '  FEHLGESCHLAGEN.' -ForegroundColor Red }else{ Write-Host '  ERLEDIGT.' -ForegroundColor Green }
Remove-Item $arbeit -Recurse -Force -ErrorAction SilentlyContinue; exit $code
