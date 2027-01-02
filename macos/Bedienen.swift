import AppKit
import SwiftUI
import UserNotifications

// ---------- Zonen: welcher Teil des Panels liegt unter dem Mauszeiger ----------
struct ZonenKey: PreferenceKey { static let defaultValue: [String: CGRect] = [:]; static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { _, n in n } } }
private struct BKey: EnvironmentKey { static let defaultValue = "" }
extension EnvironmentValues { var ber: String { get { self[BKey.self] } set { self[BKey.self] = newValue } } }   // Bereich: cpu, gpu, netz, board
struct ZonenMelder: ViewModifier { @Environment(\.ber) var ber; let id: String; func body(content: Content) -> some View { content.background(GeometryReader { g in Color.clear.preference(key: ZonenKey.self, value: [ber + "/" + id: g.frame(in: .global)]) }) } }
extension View { func zone(_ id: String) -> some View { modifier(ZonenMelder(id: id)) } }

// ---------- Verlauf: 2 Minuten, 1 Stunde, 24 Stunden ----------
struct Reihe {
    static let punkte = [60, 120, 288], laenge = [2.0, 30, 300], namen = ["Letzte 2 Minuten", "Letzte Stunde", "Letzte 24 Stunden"]
    private var fertig = [[Double]](repeating: [], count: 3), summe = [0.0, 0, 0], anzahl = [0.0, 0, 0], hoch = [0.0, 0, 0], fach = [0, 0, 0]; let spitzen: Bool
    init(fest: [Double]) { spitzen = false; fertig[0] = Array(fest.suffix(60)) }   // empfangene Werte der Fernanzeige
    init(spitzen: Bool = false) { self.spitzen = spitzen }   // Netzwerk: hoechster Wert je Abschnitt, sonst Mittelwert
    mutating func neu(_ v: Double, _ zeit: Double = Date().timeIntervalSince1970) {
        fertig[0] = Array((fertig[0] + [v]).suffix(60))
        for i in 1...2 { let f = Int(zeit / Self.laenge[i]); if anzahl[i] > 0, f != fach[i] { let luecke = max(0, min(Self.punkte[i], f - fach[i] - 1)); fertig[i] = Array((fertig[i] + [wert(i)] + Array(repeating: Double.nan, count: luecke)).suffix(Self.punkte[i] - 1)); summe[i] = 0; anzahl[i] = 0; hoch[i] = 0 }   // Luecke, z. B. im Ruhezustand
            fach[i] = f; summe[i] += v; anzahl[i] += 1; hoch[i] = max(hoch[i], v) } }
    private func wert(_ i: Int) -> Double { spitzen ? hoch[i] : summe[i] / anzahl[i] }
    func werte(_ i: Int) -> [Double] { i == 0 || anzahl[i] == 0 ? fertig[i] : fertig[i] + [wert(i)] }
}

// ---------- Kleinster und groesster Wert ----------
struct Extrem { var min: Double, max: Double, text: (Double) -> String }
func zahlAus(_ s: String) -> Double? { Double(s.replacingOccurrences(of: Sprache.en ? "," : ".", with: "").replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." }) }

// ---------- Warnungen ----------
struct Warnung { let id: String, ber: String, kurz: String, text: String }
struct Waechter {
    private var da = [String: Int](), aus = [String: Int](), gemeldet = [String: Double](), start = 0; private(set) var aktiv = [String: Warnung]()
    // "noetig": so viele Messungen (je 2 s) hintereinander, damit kurze Spitzen nicht warnen. Liefert, was jetzt gemeldet werden soll.
    mutating func pruefe(_ w: [(Warnung, Int)], _ jetzt: Double = Date().timeIntervalSince1970) -> [Warnung] {
        start += 1; var neu = [Warnung](); let ids = Set(w.map { $0.0.id })
        for (x, noetig) in w { da[x.id, default: 0] += 1; aus[x.id] = 0; guard da[x.id]! >= noetig else { continue }; let frisch = aktiv[x.id] == nil; aktiv[x.id] = x; guard frisch else { continue }
            if x.id.hasPrefix("voll"), start <= 5 { gemeldet[x.id] = .infinity; continue }   // schon beim Start voll: nur Farbe
            if jetzt - (gemeldet[x.id] ?? 0) > 1800 { neu.append(x); gemeldet[x.id] = jetzt } }
        for id in Set(da.keys).subtracting(ids) { aus[id, default: 0] += 1; if aus[id]! >= 5 { da[id] = nil; aus[id] = nil; aktiv[id] = nil; if gemeldet[id] == .infinity { gemeldet[id] = nil } } }
        return neu }
    func fuer(_ ber: String) -> Warnung? { aktiv.values.filter { $0.ber == ber }.min { $0.id < $1.id } }
}
func warnungen(_ w: Werte) -> [(Warnung, Int)] {
    var l = [(Warnung, Int)](); let t = max(w.cpuTemp ?? 0, w.gpuTemp ?? 0)
    if w.waerme == "hoch" || w.waerme == "kritisch" { l.append((.init(id: "heiss", ber: "cpu", kurz: "Zu heiß, macOS drosselt", text: "Der Mac ist zu heiß (\(Z(t, 0)) °C) und wird gebremst."), 5)) }
    if let x = w.luefter.max(), x < 1, t >= 100 { l.append((.init(id: "luefter", ber: "cpu", kurz: "Lüfter steht bei \(Z(t, 0)) °C", text: "Der Lüfter steht, obwohl der Chip \(Z(t, 0)) °C heiß ist."), 30)) }
    for v in w.volumes where Einst.sicht("board/Platz:" + v.id) { if v.gesamt > 0, 1 - v.frei / v.gesamt >= Double(Einst.zahl("warn.voll")) / 100 { l.append((.init(id: "voll" + v.id, ber: "board", kurz: "\(v.name) ist fast voll", text: "Auf \(v.name) sind nur noch \(menge(v.frei)) frei."), 1)) }
        if let c = v.ssd?.temp, c >= Einst.zahl("warn.ssd") { l.append((.init(id: "ssd" + v.id, ber: "board", kurz: "\(v.name) ist zu heiß: \(c) °C", text: "\(v.name) ist \(c) °C heiß."), 15)) } }
    if let a = w.akku, !a.netzteil, a.prozent <= Einst.zahl("warn.akku") { l.append((.init(id: "akku", ber: "board", kurz: "Akku fast leer", text: "Der Akku hat nur noch \(a.prozent) %."), 1)) }
    return l }
final class Melder: NSObject, UNUserNotificationCenterDelegate {
    static let einer = Melder()
    func frage(_ dann: @escaping @Sendable (Bool, Error?) -> Void = { _, _ in }) { guard Bundle.main.bundleIdentifier != nil else { return }; let c = UNUserNotificationCenter.current(); c.delegate = self; c.requestAuthorization(options: [.alert], completionHandler: dann) }   // macOS fragt nur beim ersten Mal
    func melde(_ w: Warnung) { frage { ok, _ in guard ok else { return }; let i = UNMutableNotificationContent(); i.title = L(w.kurz); i.body = L(w.text); UNUserNotificationCenter.current().add(.init(identifier: w.id, content: i, trigger: nil)) } }
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner] }
}

// ---------- Groesste Verbraucher, nur gemessen solange der Zeiger darauf steht ----------
enum Verbraucher {
    static func drei(_ d: [String: Double]) -> [String] { d.filter { $0.value >= 0.1 }.sorted { $0.value > $1.value }.prefix(3).map { "\($0.key)  \(Z($0.value, $0.value < 10 ? 1 : 0)) %" } }
    static func cpu() -> [String] { let n = Double(max(1, ProcessInfo.processInfo.activeProcessorCount)); var d = [String: Double]()
        for z in lauf("/bin/ps", ["-Aceo", "pcpu=,comm="]).split(separator: "\n") { let t = z.trimmingCharacters(in: .whitespaces); guard let i = t.firstIndex(of: " "), let v = Double(t[..<i].replacingOccurrences(of: ",", with: ".")) else { continue }; d[t[i...].trimmingCharacters(in: .whitespaces), default: 0] += v / n }
        return drei(d) }
    private static func zeiten() -> [String: Double] { var d = [String: Double](); var it: io_iterator_t = 0; guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &it) == KERN_SUCCESS else { return d }; defer { IOObjectRelease(it) }
        while case let s = IOIteratorNext(it), s != 0 { defer { IOObjectRelease(s) }; var k: io_iterator_t = 0; guard IORegistryEntryGetChildIterator(s, kIOServicePlane, &k) == KERN_SUCCESS else { continue }; defer { IOObjectRelease(k) }
            while case let c = IOIteratorNext(k), c != 0 { defer { IOObjectRelease(c) }; func p(_ n: String) -> Any? { IORegistryEntryCreateCFProperty(c, n as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() }
                guard let e = p("IOUserClientCreator") as? String, e.hasPrefix("pid "), let a = p("AppUsage") as? [[String: Any]] else { continue }; for x in a { d[e, default: 0] += (x["accumulatedGPUTime"] as? NSNumber)?.doubleValue ?? 0 } } }
        return d }
    static func gpu() -> [String] { let a = zeiten(), t = DispatchTime.now().uptimeNanoseconds; Thread.sleep(forTimeInterval: 1); let b = zeiten(), s = Double(DispatchTime.now().uptimeNanoseconds - t); var d = [String: Double]()
        for (p, v) in b { guard let alt = a[p], v > alt else { continue }; var n = [CChar](repeating: 0, count: 256); let r = proc_name(Int32(p.dropFirst(4).prefix { $0.isNumber }) ?? 0, &n, 256); d[r > 0 ? String(cString: n) : String(p.split(separator: ",", maxSplits: 1).last ?? "").trimmingCharacters(in: .whitespaces), default: 0] += (v - alt) / s * 100 }
        return drei(d) }
}

// ---------- Doppelklick ----------
enum Oeffnen {
    static func ziel(_ ber: String, _ w: Werte) -> String { ["cpu": "Aktivitätsanzeige", "gpu": "Bildschirmeinstellungen", "netz": "Netzwerkeinstellungen", "board": "Speichereinstellungen"][ber] ?? "" }
    static func los(_ zone: String) {
        if zone.hasPrefix("board/Platz:") { let p = String(zone.dropFirst(12)); if p == "Akku" { einst("com.apple.Battery-Settings.extension") } else { NSWorkspace.shared.open(URL(fileURLWithPath: p)) }; return }
        switch zone.split(separator: "/").first { case "cpu": NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"), configuration: .init()); case "gpu": einst("com.apple.Displays-Settings.extension"); case "netz": einst("com.apple.Network-Settings.extension"); case "board": einst("com.apple.settings.Storage"); default: break } }
    private static func einst(_ s: String) { if let u = URL(string: "x-apple.systempreferences:" + s) { NSWorkspace.shared.open(u) } }
}

// ---------- Hinweis beim Draufzeigen ----------
struct HinweisAnsicht: View { let titel: String, zeilen: [String]
    var body: some View { VStack(alignment: .leading, spacing: 3) { Text(L(titel)).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white); ForEach(0..<zeilen.count, id: \.self) { Text(L(zeilen[$0])).font(.system(size: 12)).monospacedDigit().foregroundStyle(textF).fixedSize(horizontal: false, vertical: true) } }.frame(maxWidth: 300, alignment: .leading).fixedSize().padding(.horizontal, 11).padding(.vertical, 8).background(Color(0x1A212C), in: .rect(cornerRadius: 9)).overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.18))).environment(\.colorScheme, .dark) } }
@MainActor final class Hinweis {
    private let f: NSPanel; private(set) var zone = "", inhalt: (String, [String])?
    init() { f = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true); f.isOpaque = false; f.backgroundColor = .clear; f.hasShadow = true; f.ignoresMouseEvents = true; f.level = .popUpMenu; f.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; f.hidesOnDeactivate = false }
    func zeig(_ z: String, _ t: String, _ l: [String], _ maus: NSPoint) { zone = z; inhalt = (t, l); let h = NSHostingView(rootView: HinweisAnsicht(titel: t, zeilen: l)), g = h.fittingSize; f.contentView = h; let s = (NSScreen.screens.first { NSMouseInRect(maus, $0.frame, false) } ?? NSScreen.main)?.visibleFrame ?? .zero
        f.setFrame(.init(x: max(s.minX + 4, min(maus.x + 14, s.maxX - g.width - 4)), y: maus.y - g.height - 18 < s.minY ? maus.y + 14 : maus.y - g.height - 18, width: g.width, height: g.height), display: true); f.orderFrontRegardless() }
    func weg() { guard !zone.isEmpty else { return }; zone = ""; inhalt = nil; f.orderOut(nil) }
}
