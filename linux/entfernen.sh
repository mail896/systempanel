#!/bin/sh
# Entfernt das Miniprogramm und, falls vorhanden, den Dienst für die Watt-Anzeige.
kpackagetool6 -t Plasma/Applet -r de.laberpapa.rechner
if [ -e /etc/systemd/system/systempanel-leistung.service ]; then
  sudo systemctl disable --now systempanel-leistung.service
  sudo rm -f /etc/systemd/system/systempanel-leistung.service /usr/local/lib/systempanel/leistung.sh
  sudo rmdir /usr/local/lib/systempanel 2>/dev/null; sudo systemctl daemon-reload
fi
