#!/bin/sh
# Baut systempanel_<Version>_all.deb in den Ordner "build". Braucht dpkg-deb, also Debian oder Ubuntu.
set -e; cd "$(dirname "$0")/.."; command -v dpkg-deb >/dev/null || { echo "dpkg-deb fehlt, bitte unter Debian oder Ubuntu bauen."; exit 1; }
V=$(sed -n 's/.*"Version": "\([^"]*\)".*/\1/p' plasmoid/metadata.json); B=$(mktemp -d); trap 'rm -rf "$B"' EXIT; P=$B/p; ID=de.laberpapa.rechner; umask 022
install -d "$P/DEBIAN" "$P/usr/share/plasma/plasmoids/$ID" "$P/usr/share/doc/systempanel"; cp -R plasmoid/. "$P/usr/share/plasma/plasmoids/$ID/"; find "$P/usr/share/plasma" -name .DS_Store -delete; find "$P/usr/share/plasma" -type d -exec chmod 755 {} +; find "$P/usr/share/plasma" -type f -exec chmod 644 {} +
install -D -m 755 deb/systempanel "$P/usr/bin/systempanel"; install -D -m 644 deb/systempanel.desktop "$P/usr/share/applications/systempanel.desktop"; install -D -m 644 deb/systempanel.png "$P/usr/share/icons/hicolor/256x256/apps/systempanel.png"
install -D -m 755 leistung.sh "$P/usr/lib/systempanel/leistung.sh"; install -d "$P/usr/lib/systemd/system"; sed 's#/usr/local/lib/#/usr/lib/#' systempanel-leistung.service > "$P/usr/lib/systemd/system/systempanel-leistung.service"
{ echo "Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/"; echo "Upstream-Name: systempanel"; echo "Source: https://github.com/mail896/systempanel"; echo; echo "Files: *"; echo "Copyright: 2026-2027 Marc Schulz"; echo "License: MIT"; sed 's/^$/./; s/^/ /' ../LICENSE; } > "$P/usr/share/doc/systempanel/copyright"
cat > "$P/DEBIAN/control" <<C
Package: systempanel
Version: $V
Architecture: all
Maintainer: Marc Schulz <291076319+mail896@users.noreply.github.com>
Installed-Size: $(du -sk "$P/usr" | cut -f1)
Depends: plasma-workspace (>= 4:6.0), ksystemstats, kde-cli-tools, python3, iproute2, iputils-ping, pciutils, qml6-module-org-kde-plasma-plasma5support, qml6-module-org-kde-ksysguard, qml6-module-org-kde-kquickcontrols, qml6-module-org-kde-kcmutils, qml6-module-org-kde-notifications, qml6-module-org-kde-kirigami, qml6-module-qtquick-dialogs, qml6-module-qtquick-layouts, qml6-module-qtquick-shapes, qml6-module-qtquick-window, qml6-module-qtquick-controls, qml6-module-qtqml
Recommends: dmidecode, libnotify-bin
Suggests: nvidia-smi
Section: kde
Priority: optional
Homepage: https://github.com/mail896/systempanel
Description: system values on the KDE Plasma 6 desktop
 Shows processor, graphics card, network, drives, mainboard and battery in one
 panel, with full screen view, warnings and an optional remote display.
 The user interface is available in English and German.
C
cat > "$P/DEBIAN/postinst" <<'C'
#!/bin/sh
set -e
if [ "$1" = configure ] && [ -d /run/systemd/system ]; then
  systemctl daemon-reload || true
  # Beim ersten Mal einschalten, danach gilt die Wahl des Benutzers, auch über ein Entfernen hinweg
  if [ -z "$2" ] || [ -e /var/lib/systempanel/war-an ]; then rm -rf /var/lib/systempanel; systemctl enable systempanel-leistung.service >/dev/null 2>&1 || true; fi
  if systemctl is-enabled --quiet systempanel-leistung.service; then systemctl restart systempanel-leistung.service || true; fi
fi
exit 0
C
cat > "$P/DEBIAN/prerm" <<'C'
#!/bin/sh
set -e
if [ -d /run/systemd/system ]; then
  if [ "$1" = remove ]; then if systemctl is-enabled --quiet systempanel-leistung.service; then mkdir -p /var/lib/systempanel; touch /var/lib/systempanel/war-an; fi; systemctl disable --now systempanel-leistung.service >/dev/null 2>&1 || true; fi
fi
# Python legt beim Ausführen nichts an, zur Sicherheit trotzdem aufräumen
rm -rf /usr/share/plasma/plasmoids/de.laberpapa.rechner/contents/code/__pycache__
exit 0
C
cat > "$P/DEBIAN/postrm" <<'C'
#!/bin/sh
set -e
if [ "$1" = purge ]; then rm -rf /var/lib/systempanel; fi
if [ -d /run/systemd/system ]; then systemctl daemon-reload || true; fi
exit 0
C
chmod 755 "$P/DEBIAN/postinst" "$P/DEBIAN/prerm" "$P/DEBIAN/postrm"; mkdir -p build; dpkg-deb --root-owner-group -Zxz --build "$P" "build/systempanel_${V}_all.deb"
