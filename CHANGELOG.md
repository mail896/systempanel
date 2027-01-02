# Änderungen

Die neueste Version steht oben. Dateien und Prüfsummen gibt es bei den [Downloads](https://github.com/mail896/systempanel/releases). *English summary at the end of each entry.*

## [2.3.1](https://github.com/mail896/systempanel/releases/tag/v2.3.1) – 02.01.2027

**Behoben**
- Linux: Die Fernanzeige meldete nach dem Neuladen der Oberfläche „Port 47800 ist schon belegt“, obwohl die Freigabe lief.
- Linux: Direkt nach dem Neuladen galt kurz auch der richtige Code der Fernanzeige als falsch. Browser und iPad mussten ihn dann neu eingeben.
- Fernanzeige: widerstandsfähiger gegen absichtlich langsame oder fehlerhafte Anfragen.
- Browser: Nach erneutem Verbinden fragte die Seite die Werte doppelt ab.
- Mac: Das Panel gab nach jedem Ping eine Verbindung nicht wieder frei. Im Dauerbetrieb sammelten sich so Tausende an.
- Windows: Der Fehlerbericht macht jetzt fast alle IPv4-Adressen unkenntlich, bisher nur einige Bereiche.
- Windows: Ohne NVIDIA-Karte steht kein Fehler mehr im Protokoll. Die Netzwerkgeschwindigkeit stimmt auch nach einer Zeitumstellung, und ihre Schreibweise folgt der eingestellten Sprache.
- Linux: Bei Notebooks warnt „CPU-Lüfter steht“ erst ab 92 °C, weil manche Lüfter dort erst spät anlaufen.

*Linux: sharing no longer reports the port as being in use while it is actually working, and no longer rejects the correct code right after a reload. macOS: the panel leaked one pipe per ping. Windows: the error report hides more IP addresses. The remote display copes better with slow or malformed requests.*

## [2.3.0](https://github.com/mail896/systempanel/releases/tag/v2.3.0) – 02.01.2027

**Neu**
- Drei Designs fürs Vollbild: Standard, Hell und „Laberdeck“, ein Raumschiffdesign.
- „Uptime“ statt „an seit“.
- Linux: Der Prozessortakt zeigt den Durchschnitt aller Kerne statt des schnellsten, umschaltbar unter „Aussehen“.
- Uptime und Uhr im Vollbild: eigene Farbe, blinkender Doppelpunkt.
- Oberfläche auf Deutsch oder Englisch, umschaltbar in den Optionen unter „Aussehen“. Ab Werk richtet sie sich nach dem System. Das gilt auch für die Ansicht im Browser, Meldungen und das Windows-Setup.

**Behoben**
- Windows und Linux: Bremst das Netzteil die Grafikkarte, steht dort jetzt „Stromversorgung“.
- Linux: Notebooks zeigen keinen leeren Gehäuselüfter mehr.

*The user interface is now available in English. It follows the system language, or choose it under "Aussehen" (Appearance). Full screen comes in three designs: standard, light and a spaceship design. On Linux the CPU clock now shows the average of all cores by default.*

## [2.2.0](https://github.com/mail896/systempanel/releases/tag/v2.2.0) – 02.01.2027

**Neu**
- Reihenfolge der großen Kacheln selbst bestimmen: in den Optionen mit der Maus ziehen.
- Namen in den großen Kacheln wählbar: Prozessor, CPU oder Modell, bei der Grafikkarte genauso.
- Verlauf in den großen Kacheln: Zeitraum wählbar, von 1 Minute bis 1 Stunde.
- Die eingestellten Warngrenzen erscheinen in den großen Kacheln als feine Linien, orange und rot. Abschaltbar.

**Geändert**
- Große Kacheln verteilen sich gleichmäßig. Eine einzelne Kachel bekommt keine ganze Zeile mehr.
- Der Gehäuselüfter steht jetzt beim Mainboard statt beim Prozessor.
- Linux: Lüfter der NVIDIA-Karte in U/min statt Prozent, wenn der Treiber das liefert.
- Windows und Linux: Werte werden ab der eingestellten Warngrenze rot und kurz davor orange. Vorher waren diese Farben fest eingebaut.
- In den Optionen steht unten ein neues LaberPapa-Logo. Ein eigenes Logo lässt sich weiterhin einstellen.

*Large tiles: choose order, names and history period, thin lines mark the warning limits. Tiles are spread evenly. The case fan moved to the mainboard section. Linux shows NVIDIA fan speed in rpm.*

## [2.1.2](https://github.com/mail896/systempanel/releases/tag/v2.1.2) – 02.01.2027

**Neu**
- Ansicht im Browser: nutzt auf iPad und PC den ganzen Bildschirm, große Werte wie auch „Alles“. Auf dem Handy passen die großen Werte auf eine Seite.
- Ansicht im Browser: die Uhrzeit steht neben dem Rechnernamen.
- Vollbild und Browser: Daneben steht auch, wie lange der Rechner schon an ist. Im Vollbild abschaltbar.

**Geändert**
- Linux: Das Miniprogramm heißt jetzt auch „Systempanel“ statt „Rechner im Blick“.

**Behoben**
- Vollbild und Browser: Große Werte stehen ruhig. Schriftgröße und Einheit springen nicht mehr, wenn ein Lüfter zwischen 999 und 1.001 U/min schwankt oder ein Wert von 9 auf 10 steigt.
- Ansicht im Browser: Vierstellige Drehzahlen passen samt „U/min“ in die Kachel.
- iPad und iPhone: keine helle Leiste mehr über der dunklen Seite.
- iPad und iPhone: Als Verknüpfung auf dem Home-Bildschirm liegt die Kopfzeile tiefer, damit sie nicht verschwimmt.

*The browser view now fills the whole screen on tablets and PCs, shows the time, and four-digit fan speeds fit their tiles.*

## [2.1.1](https://github.com/mail896/systempanel/releases/tag/v2.1.1) – 01.01.2027

**Neu**
- Das Vollbild nutzt den Bildschirm immer ganz aus, egal wie viele Werte ausgewählt sind und welches Format der Bildschirm hat.
- Windows und Linux: Gehäuselüfter und Lüfter der Grafikkarte als große Werte.
- Linux: Hängt das Notebook am Netzteil und lädt nicht, steht beim Akku „Netzteil“ statt 0,0 W.

**Geändert**
- Ein ruhender Lüfter zeigt überall „0 U/min“ statt „steht“.

*Full screen always fills the whole display. Case and GPU fans as large values. On Linux the battery section shows "Netzteil" (mains) instead of 0.0 W. Resting fans show 0 rpm.*

## [2.1.0](https://github.com/mail896/systempanel/releases/tag/v2.1.0) – 01.01.2027

**Neu**
- Vollbild als Bildschirmschoner: erscheint auf Wunsch, wenn eine Weile niemand etwas eingibt. Ab Werk aus, unter Linux nur mit Wayland.
- Uhrzeit im Vollbild neben dem Rechnernamen.
- Verlauf der letzten zwei Minuten hinter den großen Werten, auch in der Fernanzeige und im Browser.
- Prüfung auf neue Versionen, einmal am Tag. Ab Werk aus, installiert wird nichts von allein.

**Behoben**
- Linux: Nach dem Schließen des Vollbilds konnte der Bildschirm weiter wach gehalten werden.

*Full screen view as a screen saver, clock and two-minute history in full screen, optional check for new versions. Linux: closing full screen no longer keeps the display awake.*

## [2.0.4](https://github.com/mail896/systempanel/releases/tag/v2.0.4) – 01.01.2027

Nur Linux und macOS, die Windows-Dateien sind dieselben wie in 2.0.3.

**Behoben**
- Linux: Weiche Bewegungen ließen Plasma ununterbrochen neu zeichnen. Auf einem Notebook mit Intel-Grafik sank die Grafiklast von rund 90 % auf 5 %.
- macOS: Die Grafiktemperatur verschwindet nicht mehr, wenn der Mac die Grafik im Leerlauf abschaltet.
- macOS und Linux: Hinweise legen sich nicht mehr über das Rechtsklick-Menü.

*Linux: much lower GPU load. macOS: GPU temperature stays visible while the GPU sleeps. Hover hints no longer cover the right-click menu.*

## [2.0.3](https://github.com/mail896/systempanel/releases/tag/v2.0.3) – 01.01.2027

Die erste veröffentlichte Fassung von 2.0.

**Neu**
- Optionen: Bereiche, Werte und Laufwerke ausblenden, Farben je Bereich, Größe, Rechnername, eigenes Logo und Warngrenzen.
- Vollbild mit allen Bereichen oder wenigen, sehr großen Werten.
- Fernanzeige: das Panel eines anderen Rechners ansehen, quer über alle Systeme oder im Browser. Nur lesend, mit Code, ab Werk aus.
- Übertakten (Windows, Linux): Speichertakt, Spannungen, Powerlimit, was gerade bremst, und eigene Sensoren.
- Windows: Setup in einer Datei, Werte von AMD-Grafikkarten, Hilfe beim Einrichten von HWiNFO, Fehlerbericht ohne Namen und IP-Adressen.
- Linux: DEB-Paket, Akku-Bereich, Intel-Grafik und farbige Bereiche.

*Options, full screen, read-only remote display, overclocking section, Windows setup program, AMD graphics on Windows, DEB package, battery and Intel graphics on Linux.*

## [1.3.0](https://github.com/mail896/systempanel/releases/tag/v1.3.0) – 29.12.2026

**Neu**
- Doppelklick öffnet das passende Programm oder das angeklickte Laufwerk.
- Draufzeigen zeigt kleinsten und größten Wert, die drei größten Verbraucher und was bei einem Strich fehlt.
- Warnungen bei Hitze, stehendem Lüfter unter Last und fast vollen Laufwerken.
- Längerer Verlauf: Ein Klick auf die Kurve wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden.
- Adresse kopieren per Rechtsklick.
- macOS: Panel mit der Maus ziehen und auf den nächsten Bildschirm setzen.

**Behoben**
- Linux: Ab drei Laufwerken wird unten nichts mehr abgeschnitten.

*Double-click opens the matching program, hover hints, warnings, longer history, copy the IP address.*

## [1.2.0](https://github.com/mail896/systempanel/releases/tag/v1.2.0) – 29.12.2026

Erste öffentliche Fassung für Linux (KDE Plasma 6), macOS (Apple-Chip) und Windows 10/11.

*First public release.*
