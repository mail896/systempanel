# Systempanel

[Deutsche Version](README.md) · [Downloads](https://github.com/mail896/systempanel/releases/latest) · [Changelog](CHANGELOG.md)

**CPU, GPU, network and drives at a glance, right on your desktop.** One look for Linux (KDE Plasma 6), macOS and Windows. Each version is native and relies on what the system already provides: no Electron, no kernel driver of its own, no account. New in 2.0: options for everything, full screen, remote display and a setup program. The user interface is in German.

| Linux · KDE Plasma 6 | macOS · Apple silicon | Windows 10/11 |
| :---: | :---: | :---: |
| <img src="images/linux.png" width="260" alt="Systempanel on Debian with KDE Plasma"> | <img src="images/macos.png" width="260" alt="Systempanel on macOS"> | <img src="images/windows.png" width="260" alt="Systempanel on Windows"> |

IP addresses in the screenshots are examples or hidden.

## New in 2.0

### Options: show what matters to you

| Content | Colours |
| :---: | :---: |
| <img src="images/optionen-inhalt.png" width="420" alt="Options: switch sections and single values on and off"> | <img src="images/optionen-farben.png" width="420" alt="Options: colour schemes and a colour per section"> |

Right-click the panel and choose **Options**. Hide sections, single values and drives, give every section its own colour, and set size, opacity, computer name, your own logo at the top right and the warning limits.

### Full screen: readable from across the room

| Everything | Only the key values |
| :---: | :---: |
| <img src="images/vollbild.png" width="420" alt="Full screen with all sections side by side"> | <img src="images/vollbild-englisch.png" width="420" alt="Full screen with a few very large values"> |

The space bar switches the view, Esc or a double-click leaves it. You choose the large values in the options. The display stays on, and the picture moves slightly to avoid burn-in. Since 2.1 the time is shown next to the computer name, and a faint history line sits behind the large values.

**Since 2.2 you can choose** the order of the tiles (drag them with the mouse), their names (Processor, CPU or the model) and the period of the history line, from 1 minute to 1 hour. Thin lines mark the warning limits.

<img src="images/optionen-vollbild.png" width="520" alt="Options: order and names of the tiles">

**Three designs** (since 2.3): "Standard" is dark, "Light" suits bright rooms, and "Laberdeck" is a spaceship design. In the browser a button at the top right switches between them.

<img src="images/vollbild-hell.png" width="520" alt="Full screen in the light design">

**English or German** (since 2.3): the user interface follows the system language; you can change it in the options under "Appearance" ("Aussehen"). Most screenshots here show the German version.

**As a screen saver** (since 2.1): if you like, the full screen view appears after a while without input. Mouse or keyboard ends it, and it does not start during videos. It does not lock the computer. On Linux it needs Wayland.

### Remote display: the gaming PC on the notebook next to it

| In the panel | In the browser |
| :---: | :---: |
| <img src="images/fernanzeige.png" width="230" alt="Panel showing another computer, marked with a red Remote"> | <img src="images/fernanzeige-browser.png" width="560" alt="The same display in a browser"> |

One panel shares its display, another one shows it, across Windows, macOS and Linux. A browser on a phone or tablet works too. A red "Remote" tells you that these are not your own values. See [Remote display](#remote-display).

### Also new

<img src="images/uebertakten.png" width="380" align="right" alt="Overclocking section with memory clock, voltages and limits">

- **Overclocking** (Windows, Linux): memory clock, temperature and voltage, power limit, what currently holds back CPU and GPU, plus any sensor as a custom value. Hidden by default.
- **Setup for Windows:** one file to install, update and remove.
- **DEB package for Linux** with a menu entry.
- **AMD graphics cards on Windows:** values come straight from the driver.
- **Help with HWiNFO:** on request the panel gets it through winget and ticks the right boxes itself.
- **Battery and Intel graphics on Linux.**
- **Error report on Windows:** a ZIP on the desktop with names and IP addresses masked.

<br clear="right">

Still there: a double-click opens the matching program, hovering shows lowest and highest values and the busiest programs, and a click on a graph switches between 2 minutes, 1 hour and 24 hours.

## What it shows

| | Linux | macOS | Windows |
| --- | :---: | :---: | :---: |
| CPU: load per core, clock, temperature, RAM | ✓ | ✓ | ✓ ¹ |
| Power draw in watts | CPU ² | whole Mac | CPU |
| GPU: load, temperature, power, memory | ✓ ³ | ✓ | NVIDIA, AMD |
| Fan speeds | ✓ ⁴ | ✓ | ✓ ¹ |
| Network: throughput, IP, router and internet latency | ✓ | ✓ | ✓ |
| Public IP and DNS server | – | ✓ | ✓ |
| Drives: free space and temperature | ✓ ⁴ | ✓ | ✓ |
| Remaining SSD life | – | ✓ | ✓ |
| Mainboard temperatures, CMOS battery | ✓ ⁴ | – | ✓ ¹ |
| Notebook battery | ✓ | ✓ | – |
| Overclocking: memory, voltages, limits, custom sensors | ✓ ⁵ | – | ✓ ¹ |
| Options, full screen, remote display | ✓ | ✓ | ✓ |

¹ On Windows, temperatures, fans and CMOS battery come from [HWiNFO64](https://www.hwinfo.com), see below. Some Gigabyte boards report temperatures without it.<br>
² With the optional service, included in the DEB package, otherwise `--mit-verbrauch`.<br>
³ Most complete with NVIDIA and `nvidia-smi`. Intel graphics report load and clock; on other cards some fields stay empty.<br>
⁴ If the kernel supports the mainboard's sensor chip; SATA drives need the `drivetemp` module.<br>
⁵ The optional service reads memory clock and voltage with `dmidecode`.

Fields without a reading show a dash.

## Installation

### Linux (KDE Plasma 6)

**Debian and relatives with Plasma 6** (tested on Debian 13): get the DEB package from the [downloads](https://github.com/mail896/systempanel/releases/latest), install it and click **Systempanel** in the start menu. That puts the panel on the desktop.

```sh
sudo apt install ./systempanel_2.3.0_all.deb
```

**Updating** works the same way. Or in a terminal, which always fetches the latest version:

```sh
wget -O /tmp/systempanel.deb "$(wget -qO- https://api.github.com/repos/mail896/systempanel/releases/latest | grep -o 'https://[^" ]*/releases/download/[^" ]*_all\.deb')"
sudo apt install /tmp/systempanel.deb
systemctl --user restart plasma-plasmashell
```

Your settings are kept. If you used `installieren.sh` before, run `systempanel` once afterwards. It removes the old copy in your home folder, which would otherwise take precedence.

**Other systems, or without the package:**

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/linux
./installieren.sh
```

Then right-click the desktop, choose **Add Widgets** and drag "Systempanel" onto the desktop (called "Rechner im Blick" up to version 2.1.1).

- **CPU power draw:** `./installieren.sh --mit-verbrauch` adds a small systemd service and asks for `sudo`, because only root can read that value.
- **Update without the package:** `git pull`, run `./installieren.sh` again, then `systemctl --user restart plasma-plasmashell`.
- **Remove:** `sudo apt remove systempanel` or `./entfernen.sh`

### macOS (14 or later, Apple silicon)

The panel is compiled on your own Mac, so Gatekeeper does not complain. It needs the Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/macos
./installieren.sh
```

The panel appears at the top left of the desktop, behind your windows, and starts at login from then on. Start it by hand with `open -a Systempanel`. **Remove:** `./entfernen.sh`

### Windows 10 and 11 (64-bit)

1. Download and run [Systempanel-Setup.exe](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Setup.exe).
2. If Windows warns about an unknown publisher: **More info**, then **Run anyway**. The program is not signed.
3. Click **Installieren**. The same file updates and removes the panel; "Installed apps" removes it as well.

If you prefer to compile the program on your own PC, use [Systempanel-Windows.zip](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Windows.zip): right-click the ZIP file, **Properties**, tick **Unblock**, **Extract All**, then run `INSTALLIEREN.bat`. It uses the compiler that ships with Windows.

Neither way downloads anything. The panel runs elevated because Windows does not expose SSD temperatures otherwise.

**Temperatures and fans:** CPU temperature, case fans, voltages and mainboard values come from [HWiNFO64](https://www.hwinfo.com), a separate program by another vendor. **Optionen, Sensoren** installs it through winget and sets it up with one click. Version 8.70 or newer is recommended. To do it by hand, turn on "Enable reporting to Gadget" under **HWiNFO Gadget** and tick Core Max or CPU (Tctl/Tdie), GPU Hot Spot, Motherboard, Chipset, VRM, the fans, Vcore and VBAT.

<img src="images/optionen-sensoren.png" width="520" alt="Options: help with setting up HWiNFO">

**If something does not work:** **Optionen, Hilfe** creates an error report as a ZIP with computer name, user name and IP addresses masked. If the panel does not start at all, `DIAGNOSE.bat` from the ZIP download writes a similar report. Please still read it before attaching it to an [issue](https://github.com/mail896/systempanel/issues). With Smart App Control turned on, Windows blocks the program because it is not signed.

## Usage

On macOS and Windows, drag the panel with the mouse; right-click for options, full screen, "always on top" and quit. On a Mac with several displays the menu also has "Auf den nächsten Bildschirm" (move to the next display). On Linux it behaves like any other Plasma widget; the options are in its settings dialog.

A **double-click** opens:

| Section | Linux | macOS | Windows |
| --- | --- | --- | --- |
| CPU | System Monitor | Activity Monitor | Task Manager |
| GPU | NVIDIA settings, otherwise display settings | Display settings | NVIDIA App or AMD Software, otherwise display settings |
| Network | Network settings | Network settings | Network Connections |
| Drive | that drive in Dolphin | that drive in Finder | that drive in Explorer |
| Mainboard, fans | Info Center | – | HWiNFO |
| Battery | Energy settings | Battery settings | – |

On Windows these programs start with normal rights even though the panel itself runs elevated. The exceptions are Task Manager and HWiNFO, which always run elevated.

**Warnings** start by default at 97 °C for the CPU (macOS: as soon as the system throttles), 88 °C for the GPU, 110 °C for the voltage regulators and 75 °C for an SSD, each after 30 seconds. A fan standing still while hot and drives that are 95 % full are reported too. The same warning appears at most every 30 minutes. Limits and notifications are in the options under "Warnungen". macOS asks on first start whether the panel may send notifications.

History and lowest/highest values start over whenever the panel starts.

## Remote display

1. On the computer you want to watch: options, **Fernanzeige**, turn sharing on. You get an eight-digit code.
2. On the other computer: options, **Fernanzeige**, search the network or type the address, then enter the code. Or open the address shown there in a browser.

Good to know:

- Sharing is **off** by default. When on, the panel listens on port 47800 (TCP for the display, UDP for the search).
- Others can only watch, not change anything. IP addresses and DNS servers are not transmitted.
- After ten wrong codes that address has to wait ten minutes. Requests from outside private networks are refused.
- **The connection is not encrypted.** Anyone listening on the same network can see code and values. Use it only in networks you trust, and do not forward the port to the internet.
- The search reaches as far as your router. If the computers are in different networks, such as Wi-Fi and cable, type the address.
- On Linux a small Python program does this while sharing is on.

## Privacy

There is no telemetry. The panel makes only these connections:

- a ping to your router and to `9.9.9.9` (Quad9) every 15 seconds, for the latency fields
- macOS and Windows only: a request to Cloudflare (`https://1.1.1.1/cdn-cgi/trace`) at most every 10 minutes or after a network change, for the public IP. Hiding that tile stops the request
- only if you turn it on: one request a day to GitHub to check for a new version
- only with [remote display](#remote-display) turned on: connections in your own network

**Mind your screenshots:** on macOS and Windows the panel shows your public IP. `Systempanel --bild file.png --beispiel` renders an image with example addresses; it takes two minutes.

## Tested on

| System | Machine |
| --- | --- |
| Debian 13, Plasma 6.3.6 | Intel Core i7-11700K, GeForce RTX 3060 Ti, Gigabyte H510M H<br>MacBook Pro 2017 with Core i5 and Intel Iris Plus 650 |
| macOS 27 | Mac mini and MacBook Pro with M4 |
| Windows 11 | the same PC as Debian<br>Core i7-6700K with Radeon RX 580<br>Core i7-11700K with Radeon RX 550 |

Some values may be missing on other hardware. Reports are welcome as an [issue](https://github.com/mail896/systempanel/issues).

## Layout

- `linux/plasmoid`: Plasma widget in QML; `contents/code/board.sh` reads the mainboard values
- `macos`: Swift and SwiftUI, sensors in C (SMC and IOReport, neither documented by Apple)
- `windows/dateien`: C# with WPF, plus the PowerShell scripts; `windows/setup` builds the setup program
- `linux/deb`: builds the DEB package
- `fern.html`: the browser page of the remote display, identical in all three versions

## License

[MIT](LICENSE).
