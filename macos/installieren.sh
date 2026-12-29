#!/bin/bash
# Baut das Panel, legt es in "Programme" ab und startet es künftig bei der Anmeldung. Ohne sudo.
set -e; cd "$(dirname "$0")"; ./bauen.sh; L=de.laberpapa.systempanel; A=/Applications/Systempanel.app
launchctl bootout "gui/$(id -u)/$L" 2>/dev/null || true; pkill -x Systempanel || true
rm -rf $A; cp -R build/Systempanel.app $A; codesign --verify $A
$A/Contents/MacOS/Systempanel --autostart
sleep 1; launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/$L.plist; sleep 3
if pgrep -x Systempanel >/dev/null; then echo "Fertig. Das Panel liegt oben links auf dem Schreibtisch, hinter den Fenstern."; else echo "Das Panel ist nicht gestartet. Versuch es mit: open -a Systempanel"; exit 1; fi
