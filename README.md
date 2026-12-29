# Systempanel

[English version](README.en.md) · [Downloads](https://github.com/mail896/systempanel/releases/latest)

**Prozessor, Grafikkarte, Netzwerk und Laufwerke auf einen Blick, direkt auf dem Desktop.** Ein Panel im gleichen Aussehen für Linux (KDE Plasma 6), macOS und Windows. Jede Fassung ist nativ geschrieben und nutzt, was das System mitbringt: kein Electron, kein eigener Kernel-Treiber, kein Konto. Die Oberfläche ist deutsch.

| Linux · KDE Plasma 6 | macOS · Apple-Chip | Windows 10/11 |
| :---: | :---: | :---: |
| <img src="images/linux.png" width="260" alt="Systempanel unter Debian mit KDE Plasma"> | <img src="images/macos.png" width="260" alt="Systempanel unter macOS"> | <img src="images/windows.png" width="260" alt="Systempanel unter Windows"> |

Die IP-Adressen in den Bildern sind Beispiele oder ausgeblendet.

## Neu in 1.3

<img src="images/neu-1.3.png" width="620" alt="Links ein Hinweis beim Draufzeigen mit den größten Verbrauchern, rechts eine Warnung bei zu hoher Temperatur">

Links der Hinweis beim Draufzeigen, rechts eine Warnung (für das Bild simuliert).

- **Doppelklick öffnet das passende Programm**, zum Beispiel den Task-Manager beim Prozessor oder genau das angeklickte Laufwerk.
- **Draufzeigen erklärt den Wert:** kleinster und größter Wert seit dem Start. Steht dort ein Strich, sagt das Panel, was fehlt, unter Windows zum Beispiel, welcher Haken in HWiNFO.
- **Größte Verbraucher:** Beim Draufzeigen auf Prozessor oder Grafik erscheinen die drei Programme mit der höchsten Last.
- **Warnungen:** Wird etwas zu heiß, steht ein Lüfter unter Last oder ist ein Laufwerk fast voll, färbt sich der Bereich rot, und es kommt eine Meldung. Sie lässt sich abschalten.
- **Längerer Verlauf:** Ein Klick auf die Kurve wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden.
- **Adresse kopieren** per Rechtsklick.
- **macOS:** Das Panel lässt sich mit der Maus ziehen und auf den nächsten Bildschirm setzen.
- **Linux:** Ab drei Laufwerken wird unten nichts mehr abgeschnitten.

## Was angezeigt wird

| | Linux | macOS | Windows |
| --- | :---: | :---: | :---: |
| Prozessor: Last je Kern, Takt, Temperatur, RAM | ✓ | ✓ | ✓ ¹ |
| Verbrauch in Watt | Prozessor ² | ganzer Mac | Prozessor |
| Grafikkarte: Last, Temperatur, Leistung, Speicher | ✓ ³ | ✓ | nur NVIDIA |
| Lüfterdrehzahlen | ✓ ⁴ | ✓ | ✓ ¹ |
| Netzwerk: Tempo, IP, Antwortzeit von Router und Internet | ✓ | ✓ | ✓ |
| Öffentliche IP und DNS-Server | – | ✓ | ✓ |
| Laufwerke: Platz und Temperatur | ✓ ⁴ | ✓ | ✓ |
| Restlebensdauer der SSD | – | ✓ | ✓ |
| Mainboard-Temperaturen, BIOS-Batterie | ✓ ⁴ | – | ✓ ¹ |
| Akku beim Notebook | – | ✓ | – |

¹ Temperaturen, Lüfter und BIOS-Batterie kommen unter Windows aus [HWiNFO64](https://www.hwinfo.com), siehe unten. Einige Gigabyte-Boards liefern Temperaturen auch ohne.<br>
² Mit dem Zusatzdienst `--mit-verbrauch`.<br>
³ Am vollständigsten mit NVIDIA und `nvidia-smi`. Bei anderen Karten bleiben einige Felder leer.<br>
⁴ Soweit der Kernel den Sensorchip des Mainboards kennt, bei SATA-Platten mit dem Modul `drivetemp`.

Felder ohne Messwert zeigen einen Strich.

## Installation

### Linux (KDE Plasma 6)

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/linux
./installieren.sh
```

Danach Rechtsklick auf den Desktop, **Miniprogramme hinzufügen**, „Rechner im Blick“ auf den Desktop ziehen. Deckkraft, Nummer der Grafikkarte und das Ausblenden der IP-Adresse stehen in den Einstellungen des Miniprogramms.

- **Verbrauch des Prozessors:** `./installieren.sh --mit-verbrauch` richtet einen kleinen systemd-Dienst ein und fragt dafür nach `sudo`. Der Messwert ist sonst nur für root lesbar.
- **Aktualisieren:** `git pull`, noch einmal `./installieren.sh`, dann `systemctl --user restart plasma-plasmashell`.
- **Entfernen:** `./entfernen.sh`

### macOS (ab 14, Apple-Chip)

Das Panel wird auf dem eigenen Mac übersetzt, deshalb gibt es keine Gatekeeper-Warnung. Nötig sind die Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/macos
./installieren.sh
```

Das Panel erscheint oben links auf dem Schreibtisch, hinter den Fenstern, und startet künftig bei der Anmeldung. Von Hand: `open -a Systempanel`. **Entfernen:** `./entfernen.sh`

### Windows 10 und 11 (64 Bit)

1. [Systempanel-Windows.zip](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Windows.zip) laden.
2. Rechtsklick auf die ZIP-Datei, **Eigenschaften**, unten **Zulassen** anhaken, dann **Alle extrahieren**.
3. `INSTALLIEREN.bat` doppelklicken und die Windows-Abfrage mit Ja bestätigen.

Das Skript übersetzt den beiliegenden Quelltext mit dem Compiler, der in Windows schon enthalten ist, und lädt nichts herunter. Das Panel läuft mit Administratorrechten, weil Windows die SSD-Temperaturen sonst nicht herausgibt. **Entfernen:** `ENTFERNEN.bat`

**Temperaturen und Lüfter:** [HWiNFO64](https://www.hwinfo.com) starten, in den Sensor-Einstellungen unter **HWiNFO Gadget** „Enable reporting to Gadget“ einschalten und die gewünschten Werte anhaken. Welche das sind, steht in [LIESMICH.txt](windows/LIESMICH.txt).

**Wenn etwas nicht läuft:** `DIAGNOSE.bat` schreibt eine Textdatei, in der Rechnername, Benutzername und IP-Adressen unkenntlich gemacht sind. Bitte vor dem Anhängen an ein [Issue](https://github.com/mail896/systempanel/issues) trotzdem kurz durchlesen. Ist „Smart App Control“ eingeschaltet, blockiert Windows das selbst übersetzte Programm.

## Bedienung

Unter macOS und Windows: mit der Maus verschieben, Rechtsklick für Größe, Deckkraft, „Immer im Vordergrund“ und Beenden. Auf dem Mac steht dort bei mehreren Bildschirmen auch „Auf den nächsten Bildschirm“. Unter Linux gelten die üblichen Handgriffe für Plasma-Miniprogramme.

Ein **Doppelklick** öffnet:

| Bereich | Linux | macOS | Windows |
| --- | --- | --- | --- |
| Prozessor | Systemmonitor | Aktivitätsanzeige | Task-Manager |
| Grafikkarte | NVIDIA-Einstellungen, sonst Anzeige | Bildschirmeinstellungen | NVIDIA App oder AMD Software, sonst Anzeige |
| Netzwerk | Netzwerkeinstellungen | Netzwerkeinstellungen | Netzwerkverbindungen |
| Laufwerk | dieses Laufwerk in Dolphin | dieses Laufwerk im Finder | dieses Laufwerk im Explorer |
| Mainboard, Lüfter | Systeminformationen | – | HWiNFO |
| Akku | – | Batterieeinstellungen | – |

Unter Windows starten die Programme mit normalen Rechten, obwohl das Panel selbst Administratorrechte hat. Ausnahmen sind der Task-Manager und HWiNFO, die immer erhöht laufen.

**Gewarnt wird** ab 97 °C am Prozessor (macOS: sobald das System drosselt), 88 °C an der Grafikkarte, 110 °C an den Spannungswandlern und 75 °C an einer SSD, jeweils wenn der Wert 30 Sekunden anhält. Dazu kommen ein stehender Lüfter bei Hitze und Laufwerke, die zu 95 % voll sind. Dieselbe Warnung meldet sich höchstens alle 30 Minuten. Abschalten geht per Rechtsklick, unter Linux in den Einstellungen des Miniprogramms. macOS fragt beim ersten Start, ob das Panel Mitteilungen schicken darf.

Verlauf sowie kleinste und größte Werte beginnen mit jedem Start des Panels neu.

## Datenschutz

Es gibt keine Telemetrie. Das Panel nimmt nur diese Verbindungen auf:

- alle 15 Sekunden ein Ping an den Router und an `9.9.9.9` (Quad9), für die Antwortzeiten
- nur macOS und Windows: höchstens alle 10 Minuten oder nach einem Netzwechsel eine Abfrage bei Cloudflare (`https://1.1.1.1/cdn-cgi/trace`), für die öffentliche IP

**Achtung bei Bildschirmfotos:** Unter macOS und Windows steht die öffentliche IP im Panel. Für Bilder mit Beispieladressen gibt es dort `Systempanel --bild datei.png --beispiel`, das dauert zwei Minuten.

## Getestet mit

| System | Rechner |
| --- | --- |
| Debian 13, Plasma 6.3.6 | Intel Core i7-11700K, GeForce RTX 3060 Ti, Gigabyte H510M H |
| macOS 27 | Mac mini und MacBook Pro mit M4 |
| Windows 11 | derselbe PC wie unter Debian |

Auf anderer Hardware können einzelne Werte fehlen. Rückmeldungen gern als [Issue](https://github.com/mail896/systempanel/issues).

## Aufbau

- `linux/plasmoid`: Plasma-Miniprogramm in QML, Mainboard-Werte liest `contents/code/board.sh`
- `macos`: Swift und SwiftUI, Sensoren in C (SMC und IOReport, beides von Apple nicht dokumentiert)
- `windows/dateien`: C# mit WPF in einer Datei, dazu die PowerShell-Skripte

## Lizenz

[MIT](LICENSE).
