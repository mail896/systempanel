import Foundation
import SystemConfiguration
import IOKit

struct SSD { var temp: Int?; var leben: Int?; var geschrieben: Double? }
struct Volume: Identifiable { var id: String; var name: String; var frei: Double; var gesamt: Double; var ssd: SSD? }
struct Akku { var prozent = 0; var laedt = false; var netzteil = false; var zyklen = 0; var gesundheit = 0; var temp = 0.0; var watt = 0.0 }
struct Werte {
    var cpuLast = 0.0, kerne: [Double] = [], cpuTemp: Double?, pGHz = 0.0, eGHz = 0.0, systemWatt: Double?, luefter: [Double] = []
    var ramBelegt = 0.0, ramGesamt = 1.0, ausgelagert = 0.0, druck = 0
    var gpuLast = 0.0, gpuTemp: Double?, gpuWatt = 0.0, gpuMHz = 0.0, gpuMax = 0.0, gpuRam = 0.0, renderer = 0.0, tiler = 0.0
    var geraet = "", anschluss = "", ip = "–", tempo = "–", dns = "–", laden = 0.0, senden = 0.0, geladen = 0.0, gesendet = 0.0
    var lesen = 0.0, schreiben = 0.0, volumes: [Volume] = [], akku: Akku?, laufzeit = 0.0, waerme = "normal"
}
struct Langsam { var router = "–", internet = "–", oeffentlich = "–", gesundheit = 0 }

func sysText(_ n: String) -> String { var g = 0; sysctlbyname(n, nil, &g, nil, 0); guard g > 0 else { return "" }; var b = [CChar](repeating: 0, count: g); sysctlbyname(n, &b, &g, nil, 0); return String(cString: b) }
func sysZahl(_ n: String) -> Int { var v: Int64 = 0; var g = 8; return sysctlbyname(n, &v, &g, nil, 0) == 0 ? Int(v) : 0 }
func registry(_ klasse: String) -> [String: Any]? { let s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(klasse)); guard s != 0 else { return nil }; defer { IOObjectRelease(s) }; var p: Unmanaged<CFMutableDictionary>?; return IORegistryEntryCreateCFProperties(s, &p, nil, 0) == KERN_SUCCESS ? p?.takeRetainedValue() as? [String: Any] : nil }
func lauf(_ prog: String, _ a: [String]) -> String { let p = Process(), r = Pipe(); p.executableURL = URL(fileURLWithPath: prog); p.arguments = a; p.standardOutput = r; p.standardError = FileHandle.nullDevice; guard (try? p.run()) != nil else { return "" }; let d = r.fileHandleForReading.readDataToEndOfFile(); try? r.fileHandleForReading.close(); p.waitUntilExit(); return String(decoding: d, as: UTF8.self) }

final class Sammler: @unchecked Sendable {
    let chip = sysText("machdep.cpu.brand_string"), modell = sysText("hw.model"), pKerne = sysZahl("hw.perflevel0.logicalcpu"), eKerne = sysZahl("hw.perflevel1.logicalcpu"); private(set) var gpuKerne = 0
    private var vb = [UInt64](), vg = [UInt64](), netz: (String, UInt64, UInt64)?, platte: (UInt64, UInt64)?, zeit = 0.0, ssds: [String: (Double, SSD)] = [:], energie = false
    private let store = SCDynamicStoreCreate(nil, "Systempanel" as CFString, nil, nil); private let sperre = NSLock(); private var _router = "", _langsam = Langsam()
    var langsam: Langsam { sperre.lock(); defer { sperre.unlock() }; return _langsam }
    var name: String { ["Mac16,10": "Mac mini (2024)", "Mac16,11": "Mac mini (2024)", "Mac16,1": "MacBook Pro 14″ (2024)"][modell] ?? modell }

    init() { _ = smc_start(); energie = energie_start(); gpuKerne = (registry("IOAccelerator")?["gpu-core-count"] as? Int) ?? 0
        Thread.detachNewThread { [weak self] in var letzteIP = 0.0, alt = "-", akkuZeit = -1e9; while let s = self { let pause = autoreleasepool { () -> Double in s.sperre.lock(); let r = s._router; s.sperre.unlock()
            let ro = r.isEmpty ? "–" : s.ping(r), i = s.ping("9.9.9.9"); let jetzt = ProcessInfo.processInfo.systemUptime; var o: String?
            if !Einst.sicht("netz/Bereich") || !Einst.sicht("netz/Öffentliche IP") { o = "–"; letzteIP = 0 } else if r != alt || jetzt - letzteIP > 600 || s.langsam.oeffentlich == "–" { o = s.oeffentlich(); letzteIP = jetzt; alt = r }   // hoechstens alle 10 Minuten oder nach Netzwechsel
            if jetzt - akkuZeit > 21600, registry("AppleSmartBattery") != nil { akkuZeit = jetzt; let q = lauf("/usr/sbin/system_profiler", ["SPPowerDataType", "-json"])   // dieselbe Angabe wie in den Systemeinstellungen
                if let r = q.range(of: "maximum_capacity\" : \""), let p = Int(q[r.upperBound...].prefix { $0.isNumber }) { s.sperre.lock(); s._langsam.gesundheit = p; s.sperre.unlock() } }
            s.sperre.lock(); s._langsam.router = ro; s._langsam.internet = i; if let o { s._langsam.oeffentlich = o }; s.sperre.unlock(); return r.isEmpty ? 2 : 15 }; Thread.sleep(forTimeInterval: pause) } } }   // ohne autoreleasepool bliebe von jedem Ping eine Pipe offen
    private func ping(_ z: String) -> String { let t = lauf("/sbin/ping", ["-n", "-c", "1", "-t", "2", z]); guard let r = t.range(of: "time=") else { return "keine Antwort" }; let v = Double(t[r.upperBound...].prefix { $0 != " " }) ?? 0; return v < 1 ? "< 1 ms" : Z(v, v < 10 ? 1 : 0) + " ms" }
    // Eigene Adresse bei Cloudflare erfragen; ohne Kennung, nur ein normaler Seitenaufruf
    private func oeffentlich() -> String { var o = "–"; let s = DispatchSemaphore(value: 0); var q = URLRequest(url: URL(string: "https://1.1.1.1/cdn-cgi/trace")!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5); q.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        let sitzung = URLSession(configuration: .ephemeral); defer { sitzung.finishTasksAndInvalidate() }   // sonst bleibt sie im Speicher
        sitzung.dataTask(with: q) { d, _, _ in if let d, let z = String(decoding: d, as: UTF8.self).split(separator: "\n").first(where: { $0.hasPrefix("ip=") }) { o = String(z.dropFirst(3)) }; s.signal() }.resume(); _ = s.wait(timeout: .now() + 6); return o }
    // Im Leerlauf schaltet der Mac die Grafik ab, ihre Fuehler liefern dann nichts. Bis zum naechsten Wert gilt der letzte, hoechstens fuenf Minuten.
    private var grafikGrad: (wert: Double, zeit: Double)?
    private func grafik(_ jetzt: Double) -> Double? { if let x = smc(["Tg0H", "Tg0L", "Tg0D", "Tg0P", "Tg0V", "Tg0Y", "Tg0e", "Tg0k", "Tg0n"]) { grafikGrad = (x, jetzt); return x }; guard let g = grafikGrad, jetzt - g.zeit < 300 else { return nil }; return g.wert }
    private func smc(_ k: [String]) -> Double? { var m: Double?; for x in k { var v = 0.0; if smc_lies(x, &v), v > 5, v < 130 { m = max(m ?? 0, v) } }; return m }

    func hole() -> Werte {
        var w = Werte(); let jetzt = ProcessInfo.processInfo.systemUptime, s = max(0.1, jetzt - zeit); let erst = zeit == 0; zeit = jetzt
        var b = [UInt64](repeating: 0, count: 64), g = b; let n = Int(cpu_ticks(&b, &g, 64)); if vb.count == n { var sb = 0.0, sg = 0.0; for i in 0..<n { let x = Double(b[i] &- vb[i]), y = Double(g[i] &- vg[i]); w.kerne.append(y > 0 ? min(100, x / y * 100) : 0); sb += x; sg += y }; w.cpuLast = sg > 0 ? min(100, sb / sg * 100) : 0 } else { w.kerne = Array(repeating: 0, count: n) }; vb = Array(b.prefix(n)); vg = Array(g.prefix(n))
        w.cpuTemp = smc(["Tp01", "Tp05", "Tp09", "Tp0D", "Tp0V", "Tp0Y", "Tp0b", "Tp0e", "Te05", "Te09", "Te0H", "Te0S"]) ?? smc(["TCMb"]); w.gpuTemp = grafik(jetzt); var v = 0.0; if smc_lies("PSTR", &v), v > 0 { w.systemWatt = v }
        if smc_lies("FNum", &v) { for i in 0..<min(4, Int(v)) { var d = 0.0; if smc_lies("F\(i)Ac", &d) { w.luefter.append(d) } } }
        if energie { let e = energie_lies(); if e.ok { w.pGHz = e.pMHz / 1000; w.eGHz = e.eMHz / 1000; w.gpuWatt = e.gpuWatt; w.gpuMHz = e.gpuMHz; w.gpuMax = e.gpuMax } }
        var dr: Int32 = 0; ram_lies(&w.ramBelegt, &w.ramGesamt, &w.ausgelagert, &dr); w.druck = Int(dr)
        if let p = registry("IOAccelerator")?["PerformanceStatistics"] as? [String: Any] { func z(_ k: String) -> Double { (p[k] as? NSNumber)?.doubleValue ?? 0 }; w.gpuLast = z("Device Utilization %"); w.renderer = z("Renderer Utilization %"); w.tiler = z("Tiler Utilization %"); w.gpuRam = z("In use system memory") }
        netzwerk(&w, s, erst); var l: UInt64 = 0, sc: UInt64 = 0; platten_zaehler(&l, &sc); if let p = platte { w.lesen = Double(l > p.0 ? l - p.0 : 0) / s; w.schreiben = Double(sc > p.1 ? sc - p.1 : 0) / s }; platte = (l, sc)
        w.volumes = volumes(jetzt); w.akku = akku(); var bt = timeval(); var gr = MemoryLayout<timeval>.size; sysctlbyname("kern.boottime", &bt, &gr, nil, 0); w.laufzeit = Date().timeIntervalSince1970 - Double(bt.tv_sec)
        switch ProcessInfo.processInfo.thermalState { case .nominal: w.waerme = "normal"; case .fair: w.waerme = "erhöht"; case .serious: w.waerme = "hoch"; default: w.waerme = "kritisch" }
        return w
    }
    private func netzwerk(_ w: inout Werte, _ s: Double, _ erst: Bool) {
        func dyn(_ k: String) -> [String: Any]? { store.flatMap { SCDynamicStoreCopyValue($0, k as CFString) as? [String: Any] } }
        let d = dyn("State:/Network/Global/IPv4"), g = d?["PrimaryInterface"] as? String ?? ""; sperre.lock(); _router = d?["Router"] as? String ?? ""; sperre.unlock(); guard !g.isEmpty else { netz = nil; return }
        w.geraet = g; w.ip = (dyn("State:/Network/Interface/\(g)/IPv4")?["Addresses"] as? [String])?.first ?? "–"; w.dns = (dyn("State:/Network/Global/DNS")?["ServerAddresses"] as? [String])?.first ?? "–"
        w.anschluss = (SCNetworkInterfaceCopyAll() as? [SCNetworkInterface])?.first { SCNetworkInterfaceGetBSDName($0) as String? == g }.flatMap { SCNetworkInterfaceGetLocalizedDisplayName($0) as String? } ?? "VPN"
        var r: UInt64 = 0, a: UInt64 = 0, t: UInt64 = 0; if netz_zaehler(g, &r, &a, &t) { if let n = netz, n.0 == g { w.laden = Double(r > n.1 ? r - n.1 : 0) / s; w.senden = Double(a > n.2 ? a - n.2 : 0) / s }; netz = (g, r, a); w.geladen = Double(r); w.gesendet = Double(a); let m = Double(t) / 1e6; w.tempo = m <= 0 ? "–" : m >= 1000 ? Z(m / 1000, m.truncatingRemainder(dividingBy: 1000) == 0 ? 0 : 1) + " Gbit/s" : Z(m, 0) + " Mbit/s" }
    }
    private func volumes(_ jetzt: Double) -> [Volume] {
        var p: UnsafeMutablePointer<statfs>?; let n = getmntinfo(&p, MNT_NOWAIT); guard let p, n > 0 else { return [] }; var l = [Volume]()
        for i in 0..<Int(n) { let f = p[i], fl = Int32(bitPattern: f.f_flags); let pfad = withUnsafeBytes(of: f.f_mntonname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }, von = withUnsafeBytes(of: f.f_mntfromname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            guard fl & MNT_LOCAL != 0, von.hasPrefix("/dev/"), pfad == "/" || (pfad.hasPrefix("/Volumes/") && fl & MNT_DONTBROWSE == 0 && !pfad.hasSuffix("/Recovery")), f.f_blocks > 0 else { continue }
            let bsd = String(von.dropFirst(5)); var frei = Double(f.f_bavail) * Double(f.f_bsize), name = String(pfad.split(separator: "/").last ?? "")
            if pfad == "/" { let u = URL(fileURLWithPath: "/"); let r = try? u.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeNameKey]); if let x = r?.volumeAvailableCapacityForImportantUsage, x > 0 { frei = Double(x) }; name = r?.volumeName ?? "Macintosh HD" }
            if ssds[bsd] == nil || jetzt - ssds[bsd]!.0 > 60 { let q = smart_fuer(bsd); ssds[bsd] = (jetzt, q.ok ? SSD(temp: Int(q.temp), leben: max(0, 100 - Int(q.verbraucht)), geschrieben: q.geschrieben) : SSD()) }
            l.append(Volume(id: pfad, name: name, frei: frei, gesamt: Double(f.f_blocks) * Double(f.f_bsize), ssd: ssds[bsd]?.1)) }
        return Array(l.sorted { $0.id == "/" ? true : $1.id == "/" ? false : $0.name < $1.name }.prefix(4))
    }
    private func akku() -> Akku? { guard let d = registry("AppleSmartBattery"), (d["BatteryInstalled"] as? Bool) == true else { return nil }; func z(_ k: String) -> Double { (d[k] as? NSNumber)?.doubleValue ?? 0 }; var a = Akku(); let mx = z("MaxCapacity"); a.prozent = Int((mx > 0 ? z("CurrentCapacity") / mx * 100 : 0).rounded()); a.laedt = d["IsCharging"] as? Bool ?? false; a.netzteil = d["ExternalConnected"] as? Bool ?? false; a.zyklen = Int(z("CycleCount")); a.gesundheit = langsam.gesundheit; var tb = 0.0; if smc_lies("TB0T", &tb), tb > 0 { a.temp = tb }; a.watt = abs((d["Amperage"] as? NSNumber)?.doubleValue ?? 0) * z("Voltage") / 1e6; return a }
}
