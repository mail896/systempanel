#!/usr/bin/env python3
"""Wartet unter Wayland auf Leerlauf oder Eingabe und beendet sich dann. Das Protokoll ext-idle-notify beachtet Videos von selbst.
schoner.py leerlauf <Sekunden> -> "leer" | schoner.py eingabe -> "da" | sonst "geht nicht" """
import os, socket, struct, subprocess, sys, time
LAUF = os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid(); MARKE = os.path.join(LAUF, "systempanel-schoner"); ICH = str(os.getpid())
def text(t): b = t.encode() + b"\0"; return struct.pack("=I", len(b)) + b + b"\0" * (-len(b) % 4)
def ruf(*a):
    try: return subprocess.run(["busctl", "--user", "call", *a], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError): return ""
# Gesperrt, oder ein Programm haelt den Bildschirm ueber KDE wach
def belegt(): return "true" in ruf("org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver", "GetActive") or "true" in ruf("org.kde.Solid.PowerManagement.PolicyAgent", "/org/kde/Solid/PowerManagement/PolicyAgent", "org.kde.Solid.PowerManagement.PolicyAgent", "HasInhibition", "u", "4")

class Wl:
    def __init__(self, ms):
        n = os.environ.get("WAYLAND_DISPLAY") or "wayland-0"; self.s = socket.socket(socket.AF_UNIX); self.s.connect(n if n.startswith("/") else os.path.join(LAUF, n)); self.rest = b""; self.leer = False; self.namen = {}; self.bereit = False; self.ms = ms; self.ruf(1, 1, struct.pack("=I", 2)); self.ruf(1, 0, struct.pack("=I", 3))
    def ruf(self, o, op, d=b""): self.s.sendall(struct.pack("=II", o, (8 + len(d)) << 16 | op) + d)
    def lies(self, frist):   # liefert die Ereignisse: 0 = Leerlauf, 1 = Eingabe
        self.s.settimeout(frist); r = []
        try: d = self.s.recv(65536)
        except socket.timeout: return r
        if not d: raise ConnectionError
        self.rest += d
        while len(self.rest) >= 8:
            o, x = struct.unpack("=II", self.rest[:8]); n = x >> 16
            if n < 8: raise ConnectionError
            if len(self.rest) < n: break
            d, self.rest, op = self.rest[8:n], self.rest[n:], x & 65535
            if o == 2 and op == 0: nr, l = struct.unpack("=II", d[:8]); self.namen[d[8:7 + l].decode()] = nr
            elif o == 1 and op == 0: raise ConnectionError
            elif o == 3 and not self.bereit:
                self.bereit = True
                if "ext_idle_notifier_v1" not in self.namen or "wl_seat" not in self.namen: raise LookupError
                for k, i in (("wl_seat", 4), ("ext_idle_notifier_v1", 5)): self.ruf(2, 0, struct.pack("=I", self.namen[k]) + text(k) + struct.pack("=II", 1, i))
                self.ruf(5, 1, struct.pack("=III", 6, self.ms, 4))
            elif o == 6: self.leer = op == 0; r.append(op)
        return r

def main():
    was = sys.argv[1] if len(sys.argv) > 1 else ""; sek = int(sys.argv[2]) if was == "leerlauf" else 0
    with open(MARKE, "w") as f: f.write(ICH)
    eltern = os.getppid(); w = Wl(sek * 1000 if sek else 400); pruefen = 0
    while True:
        e = w.lies(2)
        if os.getppid() != eltern or open(MARKE).read() != ICH: return 0   # Panel weg oder abgeloest
        if was == "eingabe" and 1 in e: print("da"); return 0
        if was == "leerlauf" and w.leer and time.monotonic() > pruefen:
            if not belegt(): print("leer"); return 0
            pruefen = time.monotonic() + 30
try: sys.exit(main())
except (OSError, LookupError, ValueError): print("geht nicht")
