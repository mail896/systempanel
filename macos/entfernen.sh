#!/bin/bash
# Beendet das Panel und entfernt Programm, Autostart und Einstellungen.
L=de.laberpapa.systempanel
launchctl bootout "gui/$(id -u)/$L" 2>/dev/null; pkill -x Systempanel
rm -rf /Applications/Systempanel.app ~/Library/LaunchAgents/$L.plist; defaults delete $L 2>/dev/null
echo "Systempanel ist entfernt."
