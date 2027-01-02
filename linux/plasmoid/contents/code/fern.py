#!/usr/bin/env python3
"""Fernanzeige: gibt die Anzeige des Panels im eigenen Netz frei. Nur lesend, mit Code, nur für private Adressen.
fern.py dienst | suche | adressen | code"""
import hmac, http.server, ipaddress, json, os, secrets, socket, subprocess, sys, threading, time
PORT = 47800; HIER = os.path.dirname(os.path.abspath(__file__)); MARKE = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid(), "systempanel-fern")
KOPF = {"Cache-Control": "no-store", "X-Content-Type-Options": "nosniff", "X-Frame-Options": "DENY", "Referrer-Policy": "no-referrer", "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; form-action 'none'"}
NETZE = [ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "169.254.0.0/16", "127.0.0.0/8")]

def privat(ip): return any(ipaddress.ip_address(ip) in n for n in NETZE)
def netze():
    try: d = json.loads(subprocess.run(["ip", "-j", "-4", "addr"], capture_output=True, text=True, timeout=5).stdout)
    except (OSError, ValueError, subprocess.SubprocessError): return []
    return [(a["local"], a["broadcast"]) for i in d if "UP" in i.get("flags", []) for a in i.get("addr_info", []) if a.get("broadcast") and privat(a["local"]) and not i["ifname"].startswith(("docker", "br-", "virbr", "veth"))]

class Lage: code = ""; stand = b""; name = "Linux"; zuletzt = time.monotonic(); falsch = {}; sperre = threading.Lock(); innen = secrets.token_hex(24)

class Anfrage(http.server.BaseHTTPRequestHandler):
    timeout = 5; server_version = "Systempanel"; sys_version = ""
    def log_message(self, *a): pass
    def sende(self, st, art="text/plain", d=b""):
        self.send_response(st); self.send_header("Content-Type", art); self.send_header("Content-Length", str(len(d))); self.send_header("Connection", "close")
        for k, v in KOPF.items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(d); self.close_connection = True
    def do_GET(self):
        ip = self.client_address[0]
        if not privat(ip): return self.sende(403)
        if self.path == "/":
            with open(os.path.join(HIER, "fern.html"), "rb") as f: return self.sende(200, "text/html; charset=utf-8", f.read())
        if self.path != "/werte": return self.sende(404)
        if not Lage.stand: return self.sende(503)   # das Panel hat Code und Werte noch nicht geschickt: nicht als falschen Code zählen
        jetzt = time.monotonic()
        with Lage.sperre:   # zehn falsche Codes: zehn Minuten Pause
            if len(Lage.falsch) > 500: Lage.falsch = {k: v for k, v in Lage.falsch.items() if jetzt - v[1] < 600}
            f = Lage.falsch.get(ip)
            if f and jetzt - f[1] > 600: Lage.falsch.pop(ip); f = None
            if f and f[0] >= 10: return self.sende(429)
            gut = len(Lage.code) == 8 and hmac.compare_digest((self.headers.get("X-Code") or "").strip().encode(), Lage.code.encode())
            if gut: Lage.falsch.pop(ip, None)
            else: Lage.falsch[ip] = ((f[0] if f else 0) + 1, jetzt)
        if not gut: return self.sende(403)
        self.sende(200, "application/json; charset=utf-8", Lage.stand)
    def do_POST(self):   # nur das eigene Panel liefert Werte
        if self.client_address[0] != "127.0.0.1" or not hmac.compare_digest((self.headers.get("X-Innen") or "").encode(), Lage.innen.encode()): return self.sende(403)
        try: d = json.loads(self.rfile.read(min(int(self.headers.get("Content-Length") or 0), 2000000)))
        except ValueError: return self.sende(400)
        if d.get("ende"): self.sende(200); os._exit(0)
        with Lage.sperre:
            if d["code"] != Lage.code: Lage.falsch.clear()
            Lage.code = str(d["code"]); Lage.name = str(d["stand"].get("rechner", "Linux"))[:60]; Lage.stand = json.dumps(d["stand"], ensure_ascii=False).encode(); Lage.zuletzt = time.monotonic()
        self.sende(200)

class Dienst(http.server.ThreadingHTTPServer):
    daemon_threads = True; allow_reuse_address = True; platz = threading.BoundedSemaphore(16)
    def verify_request(self, r, a): return privat(a[0])   # Fremde belegen keinen Platz
    def process_request(self, r, a):
        if self.platz.acquire(blocking=False): super().process_request(r, a)
        else: self.shutdown_request(r)
    def process_request_thread(self, r, a):
        ende = threading.Timer(12, self.trenne, (r,)); ende.daemon = True; ende.start()   # auch wer absichtlich trödelt, gibt den Platz wieder frei
        try: super().process_request_thread(r, a)
        finally: ende.cancel(); self.platz.release()
    def trenne(self, r):
        try: r.shutdown(socket.SHUT_RDWR)
        except OSError: pass
    def handle_error(self, r, a): pass

def melder():   # antwortet auf die Suche anderer Panels
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try: s.bind(("", PORT))
    except OSError: return
    while True:
        try:
            d, von = s.recvfrom(64)
            if d == b"SYSTEMPANEL?" and privat(von[0]): s.sendto(("SYSTEMPANEL!%d|%s" % (PORT, Lage.name)).encode(), von)
        except OSError: time.sleep(0.2)

def dienst():
    try: srv = Dienst(("", PORT), Anfrage)
    except OSError: print("belegt"); return 2
    fd = os.open(MARKE, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600); os.fchmod(fd, 0o600); os.write(fd, Lage.innen.encode()); os.close(fd)
    threading.Thread(target=melder, daemon=True).start(); threading.Thread(target=srv.serve_forever, daemon=True).start()
    while time.monotonic() - Lage.zuletzt < 15: time.sleep(1)   # das Panel ist weg
    return 0

def suche():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1); s.settimeout(0.3); n = netze(); da = {}
    for _, b in n:
        try: s.sendto(b"SYSTEMPANEL?", (b, PORT))
        except OSError: pass
    ende = time.monotonic() + 1.5
    while time.monotonic() < ende:
        try: d, von = s.recvfrom(300)
        except OSError: continue
        t = d.decode("utf-8", "replace")
        if t.startswith("SYSTEMPANEL!") and "|" in t and von[0] not in [x[0] for x in n]: da[von[0]] = t.split("|", 1)[1].replace("\n", " ")[:60]
    for ip, name in sorted(da.items()): print(ip + "|" + name)

was = sys.argv[1] if len(sys.argv) > 1 else ""
if was == "dienst": sys.exit(dienst())
elif was == "suche": suche()
elif was == "adressen": print("\n".join(a for a, _ in netze()))
elif was == "code": print("%08d" % secrets.randbelow(10**8))
