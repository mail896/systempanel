# Systempanel

[English version](README.en.md) · [Downloads](https://github.com/mail896/systempanel/releases/latest) · [Änderungen](CHANGELOG.md)

**Prozessor, Grafikkarte, Netzwerk und Laufwerke auf einen Blick, direkt auf dem Desktop.** Ein Panel im gleichen Aussehen für Linux (KDE Plasma 6), macOS und Windows. Jede Fassung ist nativ geschrieben und nutzt, was das System mitbringt: kein Electron, kein eigener Kernel-Treiber, kein Konto. Neu in 2.0: Optionen für alles, Vollbild, Fernanzeige und ein Setup. Die Oberfläche ist deutsch.

| Linux · KDE Plasma 6 | macOS · Apple-Chip | Windows 10/11 |
| :---: | :---: | :---: |
| <img src="images/linux.png" width="260" alt="Systempanel unter Debian mit KDE Plasma"> | <img src="images/macos.png" width="260" alt="Systempanel unter macOS"> | <img src="images/windows.png" width="260" alt="Systempanel unter Windows"> |

Die IP-Adressen in den Bildern sind Beispiele oder ausgeblendet.

## Neu in 2.0

### Optionen: zeigen, was dich interessiert

| Inhalt | Farben |
| :---: | :---: |
| <img src="images/optionen-inhalt.png" width="420" alt="Optionen: einzelne Bereiche und Werte ein- und ausschalten"> | <img src="images/optionen-farben.png" width="420" alt="Optionen: fertige Farbschemas und eigene Farbe je Bereich"> |

Rechtsklick auf das Panel, dann **Optionen**. Bereiche, einzelne Werte und Laufwerke lassen sich ausblenden, jeder Bereich bekommt auf Wunsch eine eigene Farbe. Dazu kommen Größe, Deckkraft, Rechnername, ein eigenes Logo oben rechts und die Grenzen, ab denen gewarnt wird.

### Vollbild: aus der Ferne ablesen

| Alles | Nur die wichtigsten Werte |
| :---: | :---: |
| <img src="images/vollbild.png" width="420" alt="Vollbild mit allen Bereichen nebeneinander"> | <img src="images/vollbild-gross.png" width="420" alt="Vollbild mit wenigen sehr großen Werten"> |

Die Leertaste wechselt die Ansicht, Esc oder Doppelklick beendet. Welche großen Werte erscheinen, legst du in den Optionen fest. Der Bildschirm bleibt an, und das Bild wandert leicht, damit nichts einbrennt. Seit 2.1 stehen die Uhrzeit neben dem Rechnernamen und der Verlauf zart hinter den großen Werten.

**Seit 2.2 selbst bestimmbar:** die Reihenfolge der Kacheln (mit der Maus ziehen), ihre Namen (Prozessor, CPU oder Modell) und der Zeitraum des Verlaufs, von 1 Minute bis 1 Stunde. Feine Linien zeigen die Warngrenzen.

<img src="images/optionen-vollbild.png" width="520" alt="Optionen: Reihenfolge und Namen der Kacheln">

**Drei Designs** (seit 2.3): „Standard“ ist dunkel, „Hell“ passt in helle Räume, und „Laberdeck“ ist ein Raumschiffdesign. Im Browser schaltet ein Knopf oben rechts um.

<img src="images/vollbild-hell.png" width="520" alt="Vollbild im hellen Design">

**Deutsch oder Englisch** (seit 2.3): Die Oberfläche richtet sich nach dem System, umschalten geht in den Optionen unter „Aussehen“.

**Als Bildschirmschoner** (seit 2.1): Auf Wunsch erscheint das Vollbild, wenn eine Weile niemand etwas eingibt. Maus oder Taste beendet es, bei Videos startet es nicht. Den Rechner sperrt es nicht. Unter Linux nur mit Wayland.

### Fernanzeige: der Spiele-PC auf dem Notebook daneben

| Im Panel | Im Browser |
| :---: | :---: |
| <img src="images/fernanzeige.png" width="230" alt="Panel zeigt einen anderen Rechner, oben steht ein rotes Remote"> | <img src="images/fernanzeige-browser.png" width="560" alt="Dieselbe Anzeige im Browser"> |

Ein Panel gibt seine Anzeige frei, ein anderes zeigt sie an, quer über Windows, macOS und Linux. Im Browser geht es auch auf Handy und Tablet. Ein rotes „Remote“ zeigt, dass es nicht die eigenen Werte sind. Mehr dazu unter [Fernanzeige](#fernanzeige).

### Außerdem

<img src="images/uebertakten.png" width="380" align="right" alt="Bereich Übertakten mit Speichertakt, Spannungen und Grenzen">

- **Übertakten** (Windows, Linux): Takt, Temperatur und Spannung des Arbeitsspeichers, Powerlimit, was Prozessor und Grafikkarte gerade bremst, dazu jeder beliebige Sensor als eigener Wert. Ab Werk ausgeblendet.
- **Setup für Windows:** eine Datei zum Installieren, Aktualisieren und Entfernen.
- **DEB-Paket für Linux** mit Startmenü-Eintrag.
- **AMD-Grafikkarten unter Windows:** Werte kommen direkt vom Treiber.
- **Hilfe bei HWiNFO:** Das Panel holt es auf Wunsch über winget und stellt die nötigen Haken selbst ein.
- **Akku und Intel-Grafik unter Linux.**
- **Fehlerbericht unter Windows:** eine ZIP auf dem Desktop, Namen und IP-Adressen sind unkenntlich.

<br clear="right">

Weiterhin dabei: Doppelklick öffnet das passende Programm, Draufzeigen zeigt kleinste und größte Werte und die größten Verbraucher, ein Klick auf die Kurve wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden.

## Was angezeigt wird

| | Linux | macOS | Windows |
| --- | :---: | :---: | :---: |
| Prozessor: Last je Kern, Takt, Temperatur, RAM | ✓ | ✓ | ✓ ¹ |
| Verbrauch in Watt | Prozessor ² | ganzer Mac | Prozessor |
| Grafikkarte: Last, Temperatur, Leistung, Speicher | ✓ ³ | ✓ | NVIDIA, AMD |
| Lüfterdrehzahlen | ✓ ⁴ | ✓ | ✓ ¹ |
| Netzwerk: Tempo, IP, Antwortzeit von Router und Internet | ✓ | ✓ | ✓ |
| Öffentliche IP und DNS-Server | – | ✓ | ✓ |
| Laufwerke: Platz und Temperatur | ✓ ⁴ | ✓ | ✓ |
| Restlebensdauer der SSD | – | ✓ | ✓ |
| Mainboard-Temperaturen, BIOS-Batterie | ✓ ⁴ | – | ✓ ¹ |
| Akku beim Notebook | ✓ | ✓ | – |
| Übertakten: RAM, Spannungen, Grenzen, eigene Sensoren | ✓ ⁵ | – | ✓ ¹ |
| Optionen, Vollbild, Fernanzeige | ✓ | ✓ | ✓ |

¹ Temperaturen, Lüfter und BIOS-Batterie kommen unter Windows aus [HWiNFO64](https://www.hwinfo.com), siehe unten. Einige Gigabyte-Boards liefern Temperaturen auch ohne.<br>
² Mit dem Zusatzdienst, im DEB-Paket enthalten, sonst `--mit-verbrauch`.<br>
³ Am vollständigsten mit NVIDIA und `nvidia-smi`. Bei Intel gibt es Auslastung und Takt, bei anderen Karten bleiben einige Felder leer.<br>
⁴ Soweit der Kernel den Sensorchip des Mainboards kennt, bei SATA-Platten mit dem Modul `drivetemp`.<br>
⁵ Takt und Spannung des Arbeitsspeichers liest der Zusatzdienst mit `dmidecode`.

Felder ohne Messwert zeigen einen Strich.

## Installation

### Linux (KDE Plasma 6)

**Debian und Verwandte mit Plasma 6** (getestet unter Debian 13): das DEB-Paket aus den [Downloads](https://github.com/mail896/systempanel/releases/latest) laden und installieren, danach im Startmenü **Systempanel** anklicken. Das legt das Panel auf den Desktop.

```sh
sudo apt install ./systempanel_2.3.0_all.deb
```

**Aktualisieren** geht genauso. Oder im Terminal, das holt immer die neueste Version:

```sh
wget -O /tmp/systempanel.deb "$(wget -qO- https://api.github.com/repos/mail896/systempanel/releases/latest | grep -o 'https://[^" ]*/releases/download/[^" ]*_all\.deb')"
sudo apt install /tmp/systempanel.deb
systemctl --user restart plasma-plasmashell
```

Die Einstellungen bleiben erhalten. Wer vorher `installieren.sh` benutzt hat, ruft danach einmal `systempanel` auf. Das entfernt die alte Kopie im Benutzerordner, die sonst Vorrang hätte.

**Andere Systeme oder ohne Paket:**

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/linux
./installieren.sh
```

Danach Rechtsklick auf den Desktop, **Miniprogramme hinzufügen**, „Systempanel“ auf den Desktop ziehen (bis Version 2.1.1 hieß es dort „Rechner im Blick“).

- **Verbrauch des Prozessors:** `./installieren.sh --mit-verbrauch` richtet einen kleinen systemd-Dienst ein und fragt dafür nach `sudo`. Der Messwert ist sonst nur für root lesbar.
- **Aktualisieren ohne Paket:** `git pull`, noch einmal `./installieren.sh`, dann `systemctl --user restart plasma-plasmashell`.
- **Entfernen:** `sudo apt remove systempanel` oder `./entfernen.sh`

### macOS (ab 14, Apple-Chip)

Das Panel wird auf dem eigenen Mac übersetzt, deshalb gibt es keine Gatekeeper-Warnung. Nötig sind die Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/macos
./installieren.sh
```

Das Panel erscheint oben links auf dem Schreibtisch, hinter den Fenstern, und startet künftig bei der Anmeldung. Von Hand: `open -a Systempanel`. **Entfernen:** `./entfernen.sh`

### Windows 10 und 11 (64 Bit)

1. [Systempanel-Setup.exe](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Setup.exe) laden und starten.
2. Warnt Windows vor einem unbekannten Herausgeber: **Weitere Informationen**, dann **Trotzdem ausführen**. Das Programm ist nicht signiert.
3. **Installieren** anklicken. Aktualisieren und Entfernen gehen mit derselben Datei, entfernen auch über „Installierte Apps“.

Wer das Programm lieber auf dem eigenen PC übersetzt, nimmt [Systempanel-Windows.zip](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Windows.zip): Rechtsklick auf die ZIP-Datei, **Eigenschaften**, **Zulassen** anhaken, **Alle extrahieren**, dann `INSTALLIEREN.bat` starten. Das nutzt den Compiler, der in Windows schon enthalten ist.

Beide Wege laden nichts herunter. Das Panel läuft mit Administratorrechten, weil Windows die SSD-Temperaturen sonst nicht herausgibt.

**Temperaturen und Lüfter:** Die Prozessor-Temperatur, Gehäuselüfter, Spannungen und Board-Werte kommen aus [HWiNFO64](https://www.hwinfo.com), einem eigenständigen Programm eines anderen Herstellers. Unter **Optionen, Sensoren** lässt es sich über winget installieren und mit einem Klick passend einstellen. Empfohlen ist Version 8.70 oder neuer. Von Hand geht es auch, siehe [LIESMICH.txt](windows/LIESMICH.txt).

<img src="images/optionen-sensoren.png" width="520" alt="Optionen: Hilfe beim Einrichten von HWiNFO">

**Wenn etwas nicht läuft:** **Optionen, Hilfe** erstellt einen Fehlerbericht als ZIP, in dem Rechnername, Benutzername und IP-Adressen unkenntlich gemacht sind. Startet das Panel gar nicht, schreibt `DIAGNOSE.bat` aus der ZIP-Datei einen ähnlichen Bericht. Bitte vor dem Anhängen an ein [Issue](https://github.com/mail896/systempanel/issues) trotzdem kurz durchlesen. Ist „Smart App Control“ eingeschaltet, blockiert Windows das Programm, weil es nicht signiert ist.

## Bedienung

Unter macOS und Windows: mit der Maus verschieben, Rechtsklick für Optionen, Vollbild, „Immer im Vordergrund“ und Beenden. Auf dem Mac steht dort bei mehreren Bildschirmen auch „Auf den nächsten Bildschirm“. Unter Linux gelten die üblichen Handgriffe für Plasma-Miniprogramme, die Optionen stehen unter „Rechner im Blick einrichten“.

Ein **Doppelklick** öffnet:

| Bereich | Linux | macOS | Windows |
| --- | --- | --- | --- |
| Prozessor | Systemmonitor | Aktivitätsanzeige | Task-Manager |
| Grafikkarte | NVIDIA-Einstellungen, sonst Anzeige | Bildschirmeinstellungen | NVIDIA App oder AMD Software, sonst Anzeige |
| Netzwerk | Netzwerkeinstellungen | Netzwerkeinstellungen | Netzwerkverbindungen |
| Laufwerk | dieses Laufwerk in Dolphin | dieses Laufwerk im Finder | dieses Laufwerk im Explorer |
| Mainboard, Lüfter | Systeminformationen | – | HWiNFO |
| Akku | Energieeinstellungen | Batterieeinstellungen | – |

Unter Windows starten die Programme mit normalen Rechten, obwohl das Panel selbst Administratorrechte hat. Ausnahmen sind der Task-Manager und HWiNFO, die immer erhöht laufen.

**Gewarnt wird** ab Werk ab 97 °C am Prozessor (macOS: sobald das System drosselt), 88 °C an der Grafikkarte, 110 °C an den Spannungswandlern und 75 °C an einer SSD, jeweils wenn der Wert 30 Sekunden anhält. Dazu kommen ein stehender Lüfter bei Hitze und Laufwerke, die zu 95 % voll sind. Dieselbe Warnung meldet sich höchstens alle 30 Minuten. Grenzen und Meldungen stehen in den Optionen unter „Warnungen“. macOS fragt beim ersten Start, ob das Panel Mitteilungen schicken darf.

Verlauf sowie kleinste und größte Werte beginnen mit jedem Start des Panels neu.

## Fernanzeige

1. Auf dem Rechner, dem du zusehen willst: Optionen, **Fernanzeige**, Freigabe einschalten. Dort steht ein Code aus acht Ziffern.
2. Auf dem anderen Rechner: Optionen, **Fernanzeige**, „Im Netz suchen“ oder Adresse eintippen, Code eingeben. Oder die angezeigte Adresse im Browser öffnen.

Was du wissen solltest:

- Ab Werk ist die Freigabe **aus**. Eingeschaltet wartet das Panel auf Port 47800 (TCP für die Anzeige, UDP für die Suche).
- Andere können nur zusehen, nichts ändern. IP-Adressen und DNS-Server werden nicht übertragen.
- Nach zehn falschen Codes ist für diese Adresse zehn Minuten Pause. Anfragen von Adressen außerhalb privater Netze werden abgelehnt.
- **Die Verbindung ist unverschlüsselt.** Wer im selben Netz mitliest, sieht Code und Werte. Schalte sie nur in Netzen ein, denen du vertraust, und leite den Port nicht ins Internet weiter.
- Die Suche reicht bis zum Router. Liegen die Rechner in verschiedenen Netzen, zum Beispiel WLAN und Kabel, hilft die Adresse.
- Unter Linux läuft dafür ein kleines Python-Programm, solange die Freigabe an ist.

## Datenschutz

Es gibt keine Telemetrie. Das Panel nimmt nur diese Verbindungen auf:

- alle 15 Sekunden ein Ping an den Router und an `9.9.9.9` (Quad9), für die Antwortzeiten
- nur macOS und Windows: höchstens alle 10 Minuten oder nach einem Netzwechsel eine Abfrage bei Cloudflare (`https://1.1.1.1/cdn-cgi/trace`), für die öffentliche IP. Blendest du die Kachel aus, entfällt auch die Abfrage
- nur wenn du es einschaltest: einmal am Tag eine Anfrage bei GitHub, ob es eine neue Version gibt
- nur mit eingeschalteter [Fernanzeige](#fernanzeige): Verbindungen im eigenen Netz

**Achtung bei Bildschirmfotos:** Unter macOS und Windows steht die öffentliche IP im Panel. Für Bilder mit Beispieladressen gibt es dort `Systempanel --bild datei.png --beispiel`, das dauert zwei Minuten.

## Getestet mit

| System | Rechner |
| --- | --- |
| Debian 13, Plasma 6.3.6 | Intel Core i7-11700K, GeForce RTX 3060 Ti, Gigabyte H510M H<br>MacBook Pro 2017 mit Core i5 und Intel Iris Plus 650 |
| macOS 27 | Mac mini und MacBook Pro mit M4 |
| Windows 11 | derselbe PC wie unter Debian<br>Core i7-6700K mit Radeon RX 580<br>Core i7-11700K mit Radeon RX 550 |

Auf anderer Hardware können einzelne Werte fehlen. Rückmeldungen gern als [Issue](https://github.com/mail896/systempanel/issues).

## Aufbau

- `linux/plasmoid`: Plasma-Miniprogramm in QML, Mainboard-Werte liest `contents/code/board.sh`
- `macos`: Swift und SwiftUI, Sensoren in C (SMC und IOReport, beides von Apple nicht dokumentiert)
- `windows/dateien`: C# mit WPF, dazu die PowerShell-Skripte; `windows/setup` baut das Setup
- `linux/deb`: baut das DEB-Paket
- `fern.html`: die Browserseite der Fernanzeige, in allen drei Fassungen gleich

## Lizenz

[MIT](LICENSE).
