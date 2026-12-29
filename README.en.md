# Systempanel

[Deutsche Version](README.md) · [Downloads](https://github.com/mail896/systempanel/releases/latest)

**CPU, GPU, network and drives at a glance, right on your desktop.** One look for Linux (KDE Plasma 6), macOS and Windows. Each version is native and relies on what the system already provides: no Electron, no kernel driver of its own, no account. The user interface is in German.

| Linux · KDE Plasma 6 | macOS · Apple silicon | Windows 10/11 |
| :---: | :---: | :---: |
| <img src="images/linux.png" width="260" alt="Systempanel on Debian with KDE Plasma"> | <img src="images/macos.png" width="260" alt="Systempanel on macOS"> | <img src="images/windows.png" width="260" alt="Systempanel on Windows"> |

IP addresses in the screenshots are examples or hidden.

## What it shows

| | Linux | macOS | Windows |
| --- | :---: | :---: | :---: |
| CPU: load per core, clock, temperature, RAM | ✓ | ✓ | ✓ ¹ |
| Power draw in watts | CPU ² | whole Mac | CPU |
| GPU: load, temperature, power, memory | ✓ ³ | ✓ | NVIDIA only |
| Fan speeds | ✓ ⁴ | ✓ | ✓ ¹ |
| Network: throughput, IP, router and internet latency | ✓ | ✓ | ✓ |
| Public IP and DNS server | – | ✓ | ✓ |
| Drives: free space and temperature | ✓ ⁴ | ✓ | ✓ |
| Remaining SSD life | – | ✓ | ✓ |
| Mainboard temperatures, CMOS battery | ✓ ⁴ | – | ✓ ¹ |
| Notebook battery | – | ✓ | – |

¹ On Windows, temperatures, fans and CMOS battery come from [HWiNFO64](https://www.hwinfo.com), see below. Some Gigabyte boards report temperatures without it.<br>
² With the optional `--mit-verbrauch` service.<br>
³ Most complete with NVIDIA and `nvidia-smi`. Some fields stay empty on other cards.<br>
⁴ If the kernel supports the mainboard's sensor chip; SATA drives need the `drivetemp` module.

Fields without a reading show a dash.

## Installation

### Linux (KDE Plasma 6)

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/linux
./installieren.sh
```

Then right-click the desktop, choose **Add Widgets** and drag "Rechner im Blick" onto the desktop. Opacity, GPU number and hiding the IP address are in the widget's settings.

- **CPU power draw:** `./installieren.sh --mit-verbrauch` adds a small systemd service and asks for `sudo`, because only root can read that value.
- **Update:** `git pull`, run `./installieren.sh` again, then `systemctl --user restart plasma-plasmashell`.
- **Remove:** `./entfernen.sh`

### macOS (14 or later, Apple silicon)

The panel is compiled on your own Mac, so Gatekeeper does not complain. It needs the Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/mail896/systempanel.git
cd systempanel/macos
./installieren.sh
```

The panel appears at the top left of the desktop, behind your windows, and starts at login from then on. Start it by hand with `open -a Systempanel`. **Remove:** `./entfernen.sh`

### Windows 10 and 11 (64-bit)

1. Download [Systempanel-Windows.zip](https://github.com/mail896/systempanel/releases/latest/download/Systempanel-Windows.zip).
2. Right-click the ZIP file, **Properties**, tick **Unblock**, then **Extract All**.
3. Double-click `INSTALLIEREN.bat` and confirm the Windows prompt.

The script compiles the included source with the compiler that ships with Windows and downloads nothing. The panel runs elevated because Windows does not expose SSD temperatures otherwise. **Remove:** `ENTFERNEN.bat`

**Temperatures and fans:** start [HWiNFO64](https://www.hwinfo.com), open the sensor settings, turn on "Enable reporting to Gadget" under **HWiNFO Gadget** and tick the values you want: Core Max or CPU (Tctl/Tdie), GPU Hot Spot, GPU fans, Motherboard, Chipset, VRM, CPU and chassis fans, Vcore, VBAT.

**If something does not work:** `DIAGNOSE.bat` writes a text file with computer name, user name and IP addresses masked. Please still read it before attaching it to an [issue](https://github.com/mail896/systempanel/issues). With Smart App Control turned on, Windows blocks the self-compiled program.

## Usage

On macOS and Windows, drag the panel with the mouse; right-click for size, opacity, "always on top" and quit. On a Mac with several displays the menu also has "Auf den nächsten Bildschirm" (move to the next display). On Linux it behaves like any other Plasma widget.

## Privacy

There is no telemetry. The panel makes only these connections:

- a ping to your router and to `9.9.9.9` (Quad9) every 15 seconds, for the latency fields
- macOS and Windows only: a request to Cloudflare (`https://1.1.1.1/cdn-cgi/trace`) at most every 10 minutes or after a network change, for the public IP

**Mind your screenshots:** on macOS and Windows the panel shows your public IP. `Systempanel --bild file.png --beispiel` renders an image with example addresses; it takes two minutes.

## Tested on

| System | Machine |
| --- | --- |
| Debian 13, Plasma 6.3.6 | Intel Core i7-11700K, GeForce RTX 3060 Ti, Gigabyte H510M H |
| macOS 27 | Mac mini and MacBook Pro with M4 |
| Windows 11 | the same PC as Debian |

Some values may be missing on other hardware. Reports are welcome as an [issue](https://github.com/mail896/systempanel/issues).

## Layout

- `linux/plasmoid`: Plasma widget in QML; `contents/code/board.sh` reads the mainboard values
- `macos`: Swift and SwiftUI, sensors in C (SMC and IOReport, neither documented by Apple)
- `windows/dateien`: C# with WPF in a single file, plus the PowerShell scripts

## License

[MIT](LICENSE).
