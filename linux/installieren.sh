#!/bin/sh
# Installiert das Plasma-Miniprogramm für den angemeldeten Benutzer.
# ./installieren.sh [--mit-verbrauch]   --mit-verbrauch: zusätzlicher Dienst für die Watt-Anzeige (fragt nach sudo)
set -e; cd "$(dirname "$0")"; ID=de.laberpapa.rechner
[ "$(id -u)" -ne 0 ] || { echo "Bitte ohne sudo starten."; exit 1; }
command -v kpackagetool6 >/dev/null || { echo "kpackagetool6 fehlt. Das Panel braucht KDE Plasma 6 (Debian: sudo apt install kpackagetool6)."; exit 1; }
if kpackagetool6 -t Plasma/Applet -s $ID >/dev/null 2>&1; then kpackagetool6 -t Plasma/Applet -u plasmoid; NEU=0; else kpackagetool6 -t Plasma/Applet -i plasmoid; NEU=1; fi
command -v nvidia-smi >/dev/null || echo "Hinweis: nvidia-smi fehlt, bei der Grafikkarte bleiben einige Felder leer."
if [ "$1" = --mit-verbrauch ]; then
  sudo install -D -m 755 leistung.sh /usr/local/lib/systempanel/leistung.sh
  sudo install -m 644 systempanel-leistung.service /etc/systemd/system/
  sudo systemctl daemon-reload; sudo systemctl enable systempanel-leistung.service; sudo systemctl restart systempanel-leistung.service
fi
echo
if [ $NEU = 1 ]; then echo 'Fertig. Rechtsklick auf den Desktop > "Miniprogramme hinzufügen" > "Rechner im Blick" auf den Desktop ziehen.'
else echo 'Aktualisiert. Neu laden mit: systemctl --user restart plasma-plasmashell'; fi
