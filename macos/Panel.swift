import AppKit
import SwiftUI

// ---------- Hilfen ----------
let de: NumberFormatter = { let f = NumberFormatter(); f.locale = Locale(identifier: "de_DE"); f.numberStyle = .decimal; return f }()
func Z(_ v: Double, _ n: Int) -> String { String(format: "%.\(n)f", v).split(separator: ".").enumerated().map { i, s in i == 0 ? gruppe(String(s)) : String(s) }.joined(separator: Sprache.en ? "." : ",") }
func gruppe(_ s: String) -> String { var r = "", n = 0; for c in s.reversed() { if n == 3, c != "-" { r.append(Sprache.en ? "," : "."); n = 0 }; r.append(c); n += 1 }; return String(r.reversed()) }
func menge(_ x: Double) -> String { var b = x, i = 0; while b >= 1000, i < 4 { b /= 1000; i += 1 }; return Z(b, i < 2 || b >= 100 ? 0 : 1) + " " + ["B", "KB", "MB", "GB", "TB"][i] }
func rate(_ b: Double) -> String { b < 50000 ? "0 MB/s" : Z(b / 1e6, b < 1e7 ? 1 : 0) + " MB/s" }
func dauer(_ s: Double) -> String { let h = Int(s) / 3600, m = Int(s) % 3600 / 60; return h >= 24 ? "\(h / 24) T \(h % 24) h" : "\(h) h \(m) min" }
extension Color { init(_ h: UInt32) { self.init(.sRGB, red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) } }
let matt = Color(0x93A0AD), textF = Color(0xD5DCE4), blau = Color(0x29B6F6), gruen = Color(0x76B900), hellgruen = Color(0x9BE015), lila = Color(0xAB7DF6), tuerkis = Color(0x26C6A6), koralle = Color(0xFF8A50), gelb = Color(0xFFCA4F), rot = Color(0xFF5252), orange = Color(0xFFB300), gpuF = Color(0x8FD11F)
private struct UKey: EnvironmentKey { static let defaultValue: CGFloat = 1 }
extension EnvironmentValues { var u: CGFloat { get { self[UKey.self] } set { self[UKey.self] = newValue } } }
private struct FKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var fuellen: Bool { get { self[FKey.self] } set { self[FKey.self] = newValue } } }   // Verlauf darf wachsen, damit zwei Spalten gleich hoch werden
// Schriftgroesse so waehlen, dass der ganze Text in die Breite passt; nie mit Auslassungspunkten kuerzen
func breiteVon(_ s: String, _ g: CGFloat) -> CGFloat { (L(s) as NSString).size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: g, weight: .semibold)]).width * 1.02 }
func passt(_ s: String, _ g: CGFloat, _ fett: Bool, _ breite: CGFloat) -> CGFloat { let b = (L(s) as NSString).size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: g, weight: fett ? .semibold : .regular)]).width * 1.02; return b <= breite ? g : g * breite / b }
struct T: View { @Environment(\.u) var u; let s: String, g: CGFloat, f: Color; var fett = false; init(_ s: String, _ g: CGFloat, _ f: Color, fett: Bool = false, roh: Bool = false) { self.s = roh ? s : L(s); self.g = g; self.f = f; self.fett = fett }; var body: some View { Text(s).font(.system(size: g * u, weight: fett ? .semibold : .regular)).monospacedDigit().foregroundStyle(f).lineLimit(1) } }

final class Modell: ObservableObject {
    @Published var fern: J?; @Published var fernStand = ""; @Published var fernAn = false
    var zaehler = 0; var verlauf = [String: [Double]]()   // fuer die grossen Werte im Vollbild
    @Published var w = Werte(); @Published var l = Langsam(); @Published var stufe = [String: Int](); @Published var wache = Waechter(); let s = Sammler()
    var cLast = Reihe(), cRam = Reihe(), gLast = Reihe(), gTemp = Reihe(), nL = Reihe(spitzen: true), nS = Reihe(spitzen: true), extrem = [String: Extrem](), zonen = [String: CGRect](), erst = true, melde: ((Warnung) -> Void)?
    func neu(_ x: Werte, _ y: Langsam) {
        cLast.neu(x.cpuLast); cRam.neu(x.ramBelegt / x.ramGesamt * 100); gLast.neu(x.gpuLast); gTemp.neu(x.gpuTemp ?? .nan); nL.neu(x.laden); nS.neu(x.senden); if erst { erst = false } else { merke(x, y) }   // die erste Messung hat noch keine Raten
        for n in wache.pruefe(warnungen(x)) { melde?(n) }; l = y; w = x }
    private func merke(_ x: Werte, _ y: Langsam) {
        func a(_ k: String, _ v: Double?, _ t: @escaping (Double) -> String) { guard let v, v.isFinite else { return }; let e = extrem[k]; extrem[k] = Extrem(min: min(e?.min ?? v, v), max: max(e?.max ?? v, v), text: t) }
        let pz: (Double) -> String = { Z($0, 0) + " %" }, c: (Double) -> String = { Z($0, 0) + " °C" }, gb: (Double) -> String = { Z($0 / 1073741824, 1) + " GB" }, mhz: (Double) -> String = { Z($0, 0) + " MHz" }, ms: (Double) -> String = { Z($0, $0 < 10 ? 1 : 0) + " ms" }, ra: (Double) -> String = { menge($0) + "/s" }, u: (Double) -> String = { Z($0, 0) + " U/min" }
        a("cpu/Auslastung", x.cpuLast, pz); a("cpu/Temperatur", x.cpuTemp, c); a("cpu/Arbeitsspeicher", x.ramBelegt / x.ramGesamt * 100, pz); a("cpu/RAM belegt", x.ramBelegt, gb); a("cpu/Ausgelagert", x.ausgelagert, gb); a("cpu/Verbrauch gesamt", x.systemWatt, { Z($0, 0) + " W" }); a("cpu/Lüfter", x.luefter.max(), u); if x.pGHz > 0 { a("cpu/Takt P / E", x.pGHz, { Z($0, 1) + " GHz (P)" }) }
        a("gpu/Auslastung", x.gpuLast, pz); a("gpu/Temperatur", x.gpuTemp, c); a("gpu/Leistung", x.gpuWatt, { Z($0, 1) + " W" }); a("gpu/Grafikspeicher", x.gpuRam, gb); a("gpu/Takt", x.gpuMHz, mhz); a("gpu/Renderer", x.renderer, pz); a("gpu/Tiler", x.tiler, pz)
        a("netz/Herunterladen", x.laden, ra); a("netz/Hochladen", x.senden, ra); if y.router.hasSuffix(" ms") { a("netz/Router", zahlAus(y.router), ms) }; if y.internet.hasSuffix(" ms") { a("netz/Internet", zahlAus(y.internet), ms) }
        a("board/Lesen", x.lesen, rate); a("board/Schreiben", x.schreiben, rate); a("board/Interne SSD", x.volumes.first?.ssd?.temp.map(Double.init), c); for v in x.volumes { a("board/Platz:" + v.id, v.ssd?.temp.map(Double.init), c) } }
    // Zone unter einem Punkt (Fensterkoordinaten, Ursprung oben links): die kleinste gewinnt
    func zone(_ p: CGPoint) -> String? { zonen.filter { $0.value.contains(p) }.min { $0.value.width * $0.value.height < $1.value.width * $1.value.height }?.key }
    // Text zum Draufzeigen
    func hinweis(_ z: String) -> (String, [String]) {
        let teil = z.split(separator: "/", maxSplits: 1).map(String.init), ber = teil.first ?? "", name = teil.count > 1 ? teil[1] : ""; var l = [String](), titel = name
        if name == "Kurve" { return ("Verlauf", ["Klick wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden"]) }
        if name.hasPrefix("Platz:") { let v = w.volumes.first { "Platz:" + $0.id == name }; titel = v?.name ?? "Akku"; if let v, v.ssd?.temp == nil { l.append("Dieses Laufwerk meldet keine Temperatur.") } } else if name == "Bereich" { titel = ["cpu": "Prozessor", "gpu": "Grafik", "netz": "Netzwerk", "board": "Laufwerke und System"][ber] ?? "" }
        if let e = extrem[z] { l.append(e.text(e.min) == e.text(e.max) ? "Seit dem Start unverändert: " + e.text(e.max) : "Seit dem Start: " + e.text(e.min) + " bis " + e.text(e.max)) } else if let g = fehlt(z) { l.append(g) }
        if name == "Bereich", let x = wache.fuer(ber) { l.append(x.text) }
        l.append("Doppelklick öffnet: " + (name == "Platz:Akku" ? "Batterieeinstellungen" : name.hasPrefix("Platz:") ? "\(titel) im Finder" : Oeffnen.ziel(ber, w))); return (titel, l) }
    // Warum steht hier ein Strich?
    func fehlt(_ z: String) -> String? {
        switch z { case "gpu/Temperatur" where w.gpuTemp == nil: return "Die Grafik schläft gerade, oder das Panel kennt ihren Fühler noch nicht."; case "cpu/Temperatur" where w.cpuTemp == nil: return "Den Temperatursensor dieses Macs kennt das Panel noch nicht."
        case "cpu/Lüfter" where w.luefter.isEmpty: return "Dieser Mac hat keinen Lüfter."; case "cpu/Verbrauch gesamt" where w.systemWatt == nil: return "Dieser Mac meldet seinen Verbrauch nicht."
        case "board/Interne SSD" where w.volumes.first?.ssd?.temp == nil: return "Die SSD meldet keine Temperatur."; case "board/SSD beschrieben" where w.volumes.first?.ssd?.geschrieben == nil: return "Die SSD meldet nicht, wie viel geschrieben wurde."
        case "netz/IP-Adresse" where w.ip == "–", "netz/Verbindung" where w.geraet.isEmpty, "netz/Router" where w.geraet.isEmpty, "netz/DNS-Server" where w.dns == "–": return "Es besteht keine Netzwerkverbindung."
        case "netz/Verbindung" where w.tempo == "–": return "Dieser Anschluss meldet kein Tempo, zum Beispiel ein VPN."; case "netz/Öffentliche IP" where l.oeffentlich == "–": return "Cloudflare (1.1.1.1) ist gerade nicht erreichbar."; default: return nil } }
}

// ---------- Bausteine ----------
struct Ring: View { @Environment(\.u) var u; let titel: String, einheit: String, farbe: Color, wert: String, anteil: Double
    var body: some View { VStack(spacing: 0) { ZStack { Circle().trim(from: 0, to: 0.75).stroke(Color.white.opacity(0.10), style: .init(lineWidth: 7 * u, lineCap: .round)).rotationEffect(.degrees(135)); Circle().trim(from: 0, to: 0.75 * max(0.002, min(1, anteil))).stroke(farbe, style: .init(lineWidth: 7 * u, lineCap: .round)).rotationEffect(.degrees(135)); VStack(spacing: 0) { T(wert, passt(wert, 26.4, true, 76), .white, fett: true).fixedSize(); T(einheit, 10.6, Color(0xA9B4C0)) } }.frame(width: 101.4 * u, height: 101.4 * u).padding(5.3 * u); T(titel, 11.4, textF).padding(.top, -4 * u) }.frame(maxWidth: .infinity).zone(titel) } }
struct Kachel: View { @Environment(\.u) var u; let t: String, w: String; var f = Color.white
    var body: some View { VStack(spacing: 1 * u) { T(t, passt(t, 11, false, 110), matt).fixedSize(); T(w, passt(w, 15, true, 106), f, fett: true).fixedSize() }.frame(maxWidth: .infinity).frame(height: 42 * u).background(Color.white.opacity(0.055), in: .rect(cornerRadius: 8 * u)).zone(t) } }
// Ausgeblendete Teile fallen weg, der Rest rueckt ohne Luecken nach
struct Kacheln: View { @Environment(\.u) var u; @Environment(\.ber) var ber; let alle: [Kachel]; var fern = false
    var body: some View { let k = alle.filter { fern || Einst.sicht(ber + "/" + $0.t) }, sp = k.count == 4 ? 2 : max(1, min(3, k.count)); if !k.isEmpty { VStack(spacing: 7 * u) { ForEach(0..<(k.count + sp - 1) / sp, id: \.self) { z in HStack(spacing: 8 * u) { ForEach(z * sp..<z * sp + sp, id: \.self) { i in if i < k.count { k[i] } else { Color.clear.frame(maxWidth: .infinity).frame(height: 42 * u) } } } } } } } }
struct Ringe: View { @Environment(\.ber) var ber; let r: [Ring]; var body: some View { let k = r.filter { Einst.sicht(ber + "/" + $0.titel) }; if !k.isEmpty { HStack(spacing: 0) { ForEach(0..<k.count, id: \.self) { k[$0] } } } } }
struct Balken: View { let anteil: Double, h: CGFloat, f: AnyShapeStyle; var body: some View { GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Color.white.opacity(0.10)); Capsule().fill(f).frame(width: max(h, g.size.width * max(0, min(1, anteil)))) } }.frame(height: h) } }
struct Kurve: View { @Environment(\.u) var u; @Environment(\.fuellen) var fuellen; let a: Reihe, b: Reihe, fa: Color, fb: Color, ta: Double, tb: Double; var spitze = 100.0, stufe = 0
    var body: some View { Canvas { c, g in
        let n = CGFloat(Reihe.punkte[stufe] - 1)
        func linie(_ alle: [Double], _ f: Color, _ t: Double) { let ab = Reihe.punkte[stufe] - alle.count   // Luecken (NaN) unterbrechen die Linie
            for w in alle.enumerated().split(whereSeparator: { $0.element.isNaN }) { let x = w.map { CGPoint(x: CGFloat(ab + $0.offset) * g.width / n, y: g.height - 1.5 - min(1, $0.element / spitze) * (g.height - 3)) }; guard x.count > 1 else { continue }; var p = Path(); p.addLines(x); if t > 0 { var q = p; q.addLine(to: .init(x: x.last!.x, y: g.height)); q.addLine(to: .init(x: x[0].x, y: g.height)); q.closeSubpath(); c.fill(q, with: .color(f.opacity(t))) }; c.stroke(p, with: .color(f), style: .init(lineWidth: 1.8 * u, lineJoin: .round)) } }
        c.fill(Path(CGRect(x: 0, y: g.height - 1, width: g.width, height: 1)), with: .color(.white.opacity(0.10))); linie(a.werte(stufe), fa, ta); linie(b.werte(stufe), fb, tb) }.frame(minHeight: 44 * u, idealHeight: 44 * u, maxHeight: fuellen ? .infinity : 44 * u).zone("Kurve") } }
struct Legende: View { @Environment(\.u) var u; let e: [(String, Color)]; var spitze = "", stufe = 0; var body: some View { HStack(spacing: 12 * u) { T(Reihe.namen[stufe], 11, matt); ForEach(0..<e.count, id: \.self) { T("● " + e[$0].0, 11, e[$0].1) }; if !spitze.isEmpty { T(spitze, 11, matt) }; Spacer(minLength: 0) } } }
struct Bereich<I: View>: View { @Environment(\.u) var u; let id: String, farbe: Color, titel: String, unter: String; var warnung: Warnung?; var rand: CGFloat = 0; @ViewBuilder let inhalt: I
    var body: some View { VStack(alignment: .leading, spacing: 9 * u) { HStack(spacing: 10 * u) { Capsule().fill(farbe).frame(width: 5 * u, height: 34 * u); VStack(alignment: .leading, spacing: 0) { T(titel, passt(titel, 18, true, 345 - rand), farbe, fett: true).fixedSize(); T(warnung.map { "⚠ " + $0.kurz } ?? unter, passt(warnung.map { "⚠ " + $0.kurz } ?? unter, 12, warnung != nil, 345 - rand), warnung == nil ? matt : rot, fett: warnung != nil) }; Spacer(minLength: 0) }; inhalt }.padding(11 * u).background(LinearGradient(colors: warnung == nil ? [farbe.opacity(0.13), farbe.opacity(0.045)] : [rot.opacity(0.30), rot.opacity(0.14)], startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 12 * u)).overlay(RoundedRectangle(cornerRadius: 12 * u).strokeBorder(warnung == nil ? farbe.opacity(0.22) : rot.opacity(0.75))).zone("Bereich").environment(\.ber, id) } }
struct RateFeld: View { @Environment(\.u) var u; let t: String, f: Color, v: Double, summe: Double; var body: some View { VStack(alignment: .leading, spacing: 1 * u) { T(t, 12, f); T(menge(v) + "/s", 20, .white, fett: true).minimumScaleFactor(0.6); T(Z(v * 8 / 1e6, v * 8 < 1e7 ? 1 : 0) + " Mbit/s  ·  " + menge(summe), 11, matt).minimumScaleFactor(0.7) }.padding(.horizontal, 14 * u).frame(maxWidth: .infinity, alignment: .leading).frame(height: 68 * u).background(f.opacity(0.10), in: .rect(cornerRadius: 10 * u)).zone(String(t.dropFirst(3))) } }
struct Platz: View { @Environment(\.u) var u; let id: String, name: String, rechts: String, anteil: Double, f: Color, unter: String; var uf = matt; var body: some View { VStack(alignment: .leading, spacing: 4 * u) { HStack { T(name, 13, textF); Spacer(); T(rechts, 13, .white, fett: true) }; Balken(anteil: anteil, h: 8 * u, f: AnyShapeStyle(f)); if !unter.isEmpty { T(unter, 11, uf) } }.zone("Platz:" + id) } }

// ---------- Panel ----------
struct PanelAnsicht: View {
    @ObservedObject var m: Modell; @ObservedObject var e = Einst.e; let u: CGFloat, aufbau: [[String]], deck: Double; var zonen = false, rahmen = true, mitKopf = true, hoehe: CGFloat? = nil, breite: CGFloat = 384   // nur das sichtbare Panel meldet seine Zonen
    nonisolated(unsafe) static var fernIds: [String]?   // gesetzt, solange ein anderer Rechner gezeigt wird
    static func verteilt(_ sp: Int) -> [[String]] { if let f = fernIds { return sp == 2 && f.count > 1 ? [0, 1].map { s in f.indices.filter { $0 % 2 == s }.map { f[$0] } } : [f] }; let p = (sp == 2 ? [["cpu", "board"], ["gpu", "netz"]] : [Einst.bereiche]).map { $0.filter { Einst.sicht($0 + "/Bereich") } }.filter { !$0.isEmpty }; return p.isEmpty ? [["cpu"]] : p }
    @ViewBuilder func teil(_ b: String) -> some View { if m.fernAn { if let x = m.fern?.l("bereiche").first(where: { $0.s("id") == b }) { FernBereich(b: x, rand: rand(b)) } } else { switch b { case "cpu": cpu; case "gpu": gpu; case "netz": netz; default: board } } }
    var name: String { m.fernAn ? [m.fern?.s("rechner") ?? "", m.fernStand].filter { !$0.isEmpty }.joined(separator: "  ·  ") : e.name }
    // Ueberschriften unter dem Logo weichen nach links aus
    func rand(_ b: String) -> CGFloat { mitKopf && e.logo != nil && aufbau.last?.first == b ? e.logoMass.width + 6 : 0 }
    func z(_ id: String) -> Bool { Einst.sicht(id) }
    var body: some View { VStack(alignment: .leading, spacing: 8 * u) { let zeit = rahmen ? "" : Einst.uhr, lauf = rahmen ? "" : Einst.lauf(m); if mitKopf, m.fernAn || !name.isEmpty || !zeit.isEmpty || !lauf.isEmpty { let br = CGFloat(aufbau.count) * (breite + 8) - 20 - e.logoMass.width - (m.fernAn ? 85 : 0) - (zeit.isEmpty ? 0 : 80) - (lauf.isEmpty ? 0 : 165); HStack(alignment: .firstTextBaseline, spacing: 9 * u) { if m.fernAn { T("Remote", 20, rot, fett: true).fixedSize() }; T(name, passt(name, 20, true, br), .white, fett: true, roh: true).fixedSize(); if !zeit.isEmpty { Uhr().fixedSize().padding(.leading, name.isEmpty ? 0 : 7 * u) }; if !lauf.isEmpty { T(lauf, 15, minze, fett: true).fixedSize().padding(.leading, 3 * u) } }.padding(.leading, 5 * u) }
            HStack(alignment: .top, spacing: 8 * u) { ForEach(0..<aufbau.count, id: \.self) { s in VStack(spacing: 8 * u) { ForEach(aufbau[s], id: \.self) { teil($0) } }.frame(width: breite * u).frame(maxHeight: aufbau.count > 1 || hoehe != nil ? .infinity : nil, alignment: .top) } }.environment(\.fuellen, aufbau.count > 1 || hoehe != nil).fixedSize(horizontal: false, vertical: hoehe == nil).frame(height: hoehe.map { $0 * u }).opacity(m.fernAn && !m.fernStand.isEmpty ? 0.45 : 1) }
        .padding(rahmen ? 8 * u : 0).overlay(alignment: .topTrailing) { if mitKopf { Logo().padding(.top, (rahmen ? 11 : 4) * u).padding(.trailing, (rahmen ? 17 : 9) * u) } }
        .background(LinearGradient(colors: [Color(0x161D28).opacity(deck), Color(0x090D13).opacity(deck)], startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 18 * u)).overlay(RoundedRectangle(cornerRadius: 18 * u).strokeBorder(.white.opacity(rahmen ? 0.13 : 0))).environment(\.u, u).environment(\.colorScheme, .dark).fixedSize().onPreferenceChange(ZonenKey.self) { z in if zonen { MainActor.assumeIsolated { m.zonen = z } } } }
    func kopf(_ b: String) -> (String, String) { let w = m.w; switch b { case "cpu": return (m.s.chip, "\(m.s.pKerne) P-Kerne, \(m.s.eKerne) E-Kerne · Uptime \(dauer(w.laufzeit))"); case "gpu": return ("\(m.s.chip) Grafik", "\(m.s.gpuKerne) Kerne · gemeinsamer Speicher"); case "netz": return ("Netzwerk", w.geraet.isEmpty ? "Keine Verbindung" : "\(w.anschluss) (\(w.geraet))"); default: return (w.akku == nil ? "Laufwerke und System" : "Laufwerke und Akku", m.s.name) } }
    func st(_ b: String) -> Int { m.stufe[b] ?? 0 }
    func stufe(_ v: Double, _ o: Double, _ r: Double) -> Color { v >= r ? rot : v >= o ? orange : gruen }
    var cpuRinge: [Ring] { let w = m.w, r = w.ramBelegt / w.ramGesamt, t = w.cpuTemp, blau = e.farbe("cpu"); return [Ring(titel: "Auslastung", einheit: "%", farbe: blau, wert: Z(w.cpuLast, 0), anteil: w.cpuLast / 100), Ring(titel: "Temperatur", einheit: "°C", farbe: stufe(t ?? 0, 85, 100), wert: t.map { Z($0, 0) } ?? "–", anteil: (t ?? 0) / 110), Ring(titel: "Arbeitsspeicher", einheit: "%", farbe: lila, wert: Z(r * 100, 0), anteil: r)] }
    var cpuKacheln: [Kachel] { let w = m.w; return [Kachel(t: "RAM belegt", w: Z(w.ramBelegt / 1073741824, 1) + " von " + Z(w.ramGesamt / 1073741824, 0) + " GB"), Kachel(t: "Ausgelagert", w: Z(w.ausgelagert / 1073741824, 1) + " GB"), Kachel(t: "Speicherdruck", w: w.druck >= 4 ? "kritisch" : w.druck >= 2 ? "erhöht" : "normal", f: w.druck >= 4 ? rot : w.druck >= 2 ? orange : .white), Kachel(t: "Takt P / E", w: Z(w.pGHz, 1) + " / " + Z(w.eGHz, 1) + " GHz"), Kachel(t: "Verbrauch gesamt", w: w.systemWatt.map { Z($0, 0) + " W" } ?? "–"), Kachel(t: "Lüfter", w: w.luefter.isEmpty ? "–" : w.luefter.map { Z($0, 0) }.joined(separator: " / ") + " U/min")] }
    var cpu: some View { let w = m.w, r = w.ramBelegt / w.ramGesamt, t = w.cpuTemp, blau = e.farbe("cpu")
        return Bereich(id: "cpu", farbe: blau, titel: kopf("cpu").0, unter: kopf("cpu").1, warnung: m.wache.fuer("cpu"), rand: rand("cpu")) {
            Ringe(r: cpuRinge)
            if z("cpu/Last je Kern") { HStack(spacing: 5 * u) { ForEach(0..<w.kerne.count, id: \.self) { i in let v = w.kerne[i]; ZStack(alignment: .bottom) { RoundedRectangle(cornerRadius: 3 * u).fill(.white.opacity(0.08)); RoundedRectangle(cornerRadius: 3 * u).fill(v >= 90 ? rot : v >= 60 ? orange : blau).frame(height: max(3, 28 * v / 100) * u) }.frame(height: 28 * u) } } }
            Kacheln(alle: cpuKacheln)
            if z("cpu/Kurve") { Legende(e: [("Prozessor", blau), ("Arbeitsspeicher", lila)], stufe: st("cpu")); Kurve(a: m.cLast, b: m.cRam, fa: blau, fb: lila, ta: 0.16, tb: 0, stufe: st("cpu")) } } }
    var gpuRinge: [Ring] { let w = m.w, t = w.gpuTemp; return [Ring(titel: "Auslastung", einheit: "%", farbe: blau, wert: Z(w.gpuLast, 0), anteil: w.gpuLast / 100), Ring(titel: "Temperatur", einheit: "°C", farbe: stufe(t ?? 0, 85, 100), wert: t.map { Z($0, 0) } ?? "–", anteil: (t ?? 0) / 110), Ring(titel: "Leistung", einheit: "W", farbe: lila, wert: Z(w.gpuWatt, w.gpuWatt < 10 ? 1 : 0), anteil: w.gpuWatt / 20)] }
    var gpuKacheln: [Kachel] { let w = m.w; return [Kachel(t: "Takt", w: Z(w.gpuMHz, 0) + " MHz"), Kachel(t: "Max. Takt", w: Z(w.gpuMax, 0) + " MHz"), Kachel(t: "Bildschirm", w: "\(NSScreen.main?.maximumFramesPerSecond ?? 60) Hz"), Kachel(t: "Renderer", w: Z(w.renderer, 0) + " %"), Kachel(t: "Tiler", w: Z(w.tiler, 0) + " %"), Kachel(t: "Wärmezustand", w: w.waerme, f: w.waerme == "normal" ? .white : w.waerme == "erhöht" ? orange : rot)] }
    var gpu: some View { let w = m.w, t = w.gpuTemp, gpuF = e.farbe("gpu")
        return Bereich(id: "gpu", farbe: gpuF, titel: kopf("gpu").0, unter: kopf("gpu").1, warnung: m.wache.fuer("gpu"), rand: rand("gpu")) {
            Ringe(r: gpuRinge)
            if z("gpu/Grafikspeicher") { VStack(spacing: 4 * u) { HStack { T("Grafikspeicher", 13, textF); Spacer(); T(Z(w.gpuRam / 1073741824, 1) + " von " + Z(w.ramGesamt / 1073741824, 0) + " GB", 13, .white, fett: true) }; Balken(anteil: w.gpuRam / w.ramGesamt, h: 9 * u, f: AnyShapeStyle(LinearGradient(colors: [gpuF.opacity(0.6), gpuF], startPoint: .leading, endPoint: .trailing))) }.zone("Grafikspeicher") }
            Kacheln(alle: gpuKacheln)
            if z("gpu/Kurve") { Legende(e: [("Auslastung", blau), ("Temperatur", gpuF)], stufe: st("gpu")); Kurve(a: m.gLast, b: m.gTemp, fa: blau, fb: gpuF, ta: 0.16, tb: 0, stufe: st("gpu")) } } }
    var netzKacheln: [Kachel] { let w = m.w; return [Kachel(t: "IP-Adresse", w: w.ip), Kachel(t: "Öffentliche IP", w: m.l.oeffentlich), Kachel(t: "Verbindung", w: w.tempo), Kachel(t: "Router", w: m.l.router), Kachel(t: "Internet", w: m.l.internet), Kachel(t: "DNS-Server", w: w.dns)] }
    var netz: some View { let w = m.w, sp = max(125000, (m.nL.werte(st("netz")) + m.nS.werte(st("netz"))).filter { !$0.isNaN }.max() ?? 0), tuerkis = e.farbe("netz")
        return Bereich(id: "netz", farbe: tuerkis, titel: kopf("netz").0, unter: kopf("netz").1, warnung: m.wache.fuer("netz"), rand: rand("netz")) {
            if z("netz/Herunterladen") || z("netz/Hochladen") { HStack(spacing: 8 * u) { if z("netz/Herunterladen") { RateFeld(t: "▼  Herunterladen", f: tuerkis, v: w.laden, summe: w.geladen) }; if z("netz/Hochladen") { RateFeld(t: "▲  Hochladen", f: koralle, v: w.senden, summe: w.gesendet) } } }
            Kacheln(alle: netzKacheln)
            if z("netz/Kurve") { Legende(e: [], spitze: sp > 125000 ? "Spitze " + menge(sp) + "/s" : "", stufe: st("netz")); Kurve(a: m.nL, b: m.nS, fa: tuerkis, fb: koralle, ta: 0.18, tb: 0.12, spitze: sp, stufe: st("netz")) } } }
    var boardKacheln: [Kachel] { let w = m.w, os = ProcessInfo.processInfo.operatingSystemVersion, s0 = w.volumes.first?.ssd; return [Kachel(t: "Lesen", w: rate(w.lesen)), Kachel(t: "Schreiben", w: rate(w.schreiben)), Kachel(t: "Interne SSD", w: s0?.temp.map { "\($0) °C" } ?? "–"), Kachel(t: "SSD beschrieben", w: s0?.geschrieben.map { Z($0 / 1e12, 1) + " TB" } ?? "–"), Kachel(t: "macOS", w: "\(os.majorVersion).\(os.minorVersion)" + (os.patchVersion > 0 ? ".\(os.patchVersion)" : "")), Kachel(t: "Offene Apps", w: "\(NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.count)")] }
    var board: some View { let w = m.w, os = ProcessInfo.processInfo.operatingSystemVersion, s0 = w.volumes.first?.ssd, gelb = e.farbe("board")
        return Bereich(id: "board", farbe: gelb, titel: kopf("board").0, unter: kopf("board").1, warnung: m.wache.fuer("board"), rand: rand("board")) {
            ForEach(w.volumes.filter { z("board/Platz:" + $0.id) }) { v in let a = 1 - v.frei / v.gesamt, s = v.ssd; Platz(id: v.id, name: v.name, rechts: Z(v.frei / 1e9, 0) + " GB frei von " + Z(v.gesamt / 1e9, 0) + " GB", anteil: a, f: a >= 0.95 ? rot : a >= 0.85 ? orange : gelb, unter: [s?.temp.map { "\($0) °C" }, s?.leben.map { "Restlebensdauer \($0) %" }].compactMap { $0 }.joined(separator: "  ·  "), uf: (s?.temp ?? 0) >= 75 || (s?.leben ?? 100) <= 10 ? rot : (s?.temp ?? 0) >= 65 || (s?.leben ?? 100) <= 25 ? orange : matt) }
            if let b = w.akku, z("board/Platz:Akku") { Platz(id: "Akku", name: "Akku", rechts: "\(b.prozent) %" + (b.laedt ? " · lädt" : b.netzteil ? " · am Netzteil" : " · " + Z(b.watt, 0) + " W"), anteil: Double(b.prozent) / 100, f: b.prozent <= 10 ? rot : b.prozent <= 20 ? orange : hellgruen, unter: (b.gesundheit > 0 ? "Gesundheit \(b.gesundheit) %  ·  " : "") + "\(b.zyklen) Ladezyklen" + (b.temp > 0 ? "  ·  " + Z(b.temp, 0) + " °C" : "")) }
            Kacheln(alle: boardKacheln) } }
}

// ---------- Fenster ----------
final class Halter: NSHostingView<PanelAnsicht> { var bewegt: ((NSPoint?) -> Void)?; private var feld: NSTrackingArea?
    override func updateTrackingAreas() { super.updateTrackingAreas(); if let feld { removeTrackingArea(feld) }; let n = NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self); addTrackingArea(n); feld = n }
    override func mouseMoved(with e: NSEvent) { bewegt?(e.locationInWindow) }; override func mouseEntered(with e: NSEvent) { bewegt?(e.locationInWindow) }; override func mouseExited(with e: NSEvent) { bewegt?(nil) }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }; var menue: (() -> NSMenu)?; override func menu(for e: NSEvent) -> NSMenu? { menue?() } }
// Zieht das Fenster selbst: Das eingebaute Verschieben am Hintergrund griff beim Panel nicht.
final class Fenster: NSWindow {
    var fertig: ((NSPoint) -> Void)?, klick: ((NSPoint, Int) -> Void)?; private var start: (maus: CGPoint, ecke: NSPoint)?, gezogen = false
    override func sendEvent(_ e: NSEvent) {
        guard let c = e.cgEvent?.location else { return super.sendEvent(e) }
        switch e.type {
        case .leftMouseDown where !e.modifierFlags.contains(.control): start = (c, frame.origin); gezogen = false
        case .leftMouseDragged: guard let s = start, gezogen || hypot(c.x - s.maus.x, c.y - s.maus.y) > 3 else { return }; gezogen = true; setFrameOrigin(.init(x: s.ecke.x + c.x - s.maus.x, y: s.ecke.y - c.y + s.maus.y))
        case .leftMouseUp: if start != nil { if gezogen { fertig?(.init(x: c.x, y: (NSScreen.screens.first?.frame.maxY ?? 0) - c.y)) } else { klick?(e.locationInWindow, e.clickCount) } }; start = nil
        default: super.sendEvent(e)
        }
    }
}
@MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let m = Modell(), d = UserDefaults.standard; var f: Fenster!, h: Halter!, letztes: (Int, Bool) = (0, false), u: CGFloat = 1, sp = 1; let hin = Hinweis(); var wartet = "", auftrag: DispatchWorkItem?
    let agent = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/de.laberpapa.systempanel.plist")
    var schirm: NSRect { (f?.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900) }
    func ansicht(_ u: CGFloat, _ s: Int, live: Bool = false) -> PanelAnsicht { PanelAnsicht(m: m, u: u, aufbau: PanelAnsicht.verteilt(s), deck: Double(d.integer(forKey: "deckkraft")) / 100, zonen: live) }
    func mass() { let g = d.integer(forKey: "groesse"), hoch = schirm.height - 24; func n(_ s: Int) -> CGFloat { NSHostingView(rootView: ansicht(1, s)).fittingSize.height }; let e = min(1, hoch / max(1, n(1))); sp = d.integer(forKey: "spalten"); if sp == 0 { sp = e < 0.75 ? 2 : 1 }; u = g > 0 ? CGFloat(g) / 100 : sp == 1 ? e : min(0.8, hoch / max(1, n(2))) }
    func applicationDidFinishLaunching(_ n: Notification) {
        d.register(defaults: Einst.vorgaben); Sprache.stelle(Einst.zahl("sprache")); Einst.e.geaendert = { [unowned self] in anwenden() }; fern(); f = Fenster(contentRect: .init(x: 0, y: 0, width: 400, height: 800), styleMask: .borderless, backing: .buffered, defer: false); f.isOpaque = false; f.backgroundColor = .clear; f.hasShadow = false; f.fertig = { [unowned self] in abgelegt($0) }; f.klick = { [unowned self] in geklickt($0, $1) }; m.melde = { [unowned self] in if d.bool(forKey: "melden") { Melder.einer.melde($0) } }; f.isReleasedWhenClosed = false; f.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]; f.delegate = self; f.title = "Systempanel"
        h = Halter(rootView: ansicht(1, 1)); h.menue = { [unowned self] in hinweisWeg(); return menue() }; h.bewegt = { [unowned self] in bewegt($0) }; f.contentView = h; ebene(); baue(); platz(); f.orderFrontRegardless(); if Einst.an("voll.start") { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.vollbild() } }; if d.bool(forKey: "melden") { Melder.einer.frage() }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.platz() } }
        for (n, an) in [("com.apple.screenIsLocked", true), ("com.apple.screenIsUnlocked", false)] { DistributedNotificationCenter.default().addObserver(forName: .init(n), object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.gesperrt = an; if an, self?.voll?.schoner == true { self?.voll?.ende() } } } }
        for (n, an) in [(NSMenu.didBeginTrackingNotification, true), (NSMenu.didEndTrackingNotification, false)] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.menueOffen = an; if an { self?.hinweisWeg() } } } }
        let m = self.m; Thread.detachNewThread { while true { autoreleasepool { let w = m.s.hole(), l = m.s.langsam; DispatchQueue.main.async { MainActor.assumeIsolated { m.neu(w, l); Messwert.merke(m); self.nebenbei(); if Freigabe.eine.an { Freigabe.eine.setze(abbild(m)) }; self.pruefe() } } }; Thread.sleep(forTimeInterval: 2) } } }
    // Alle zwei Sekunden: Leerlauf und faellige Versionspruefung
    var gesperrt = false, fertigBei: Date?
    func nebenbei() {
        let leer = Leerlauf.sekunden, letzte = Date().addingTimeInterval(-leer); if let x = fertigBei, letzte.timeIntervalSince(x) > 1 { fertigBei = nil }
        if Einst.an("schoner.an"), voll == nil, !gesperrt, fertigBei == nil, opt?.isVisible != true, leer >= Double(Einst.zahl("schoner.nach")) * 60, CGDisplayIsAsleep(CGMainDisplayID()) == 0, !Leerlauf.beschaeftigt { starte(schoner: true); voll?.abgelaufen = { [weak self] in self?.fertigBei = letzte } }
        if Neuigkeit.n.faellig { Neuigkeit.n.pruefe { let v = Neuigkeit.n.neu; if !v.isEmpty, Einst.d.string(forKey: "neu.gemeldet") != v { Einst.d.set(v, forKey: "neu.gemeldet"); Melder.einer.melde(.init(id: "neu", ber: "", kurz: "Systempanel \(v) ist da", text: "Rechtsklick auf das Panel, dann „Neue Version laden“.")) } } } }
    @objc func neueVersion() { NSWorkspace.shared.open(Neuigkeit.seite) }
    var opt: NSWindow?, voll: Vollbild?, meldenAlt = true
    var empfang: Empfang?, fernZiel = ""
    func fern() { Freigabe.eine.schalte(Einst.an("fern.frei")); let ziel = Einst.an("fern.zeigen") ? "\(Einst.d.string(forKey: "fern.adresse") ?? "")|\(Einst.d.string(forKey: "fern.fremdcode") ?? "")|\(Einst.zahl("fern.versuch"))" : ""; guard ziel != fernZiel else { return }; fernZiel = ziel; empfang?.aus = true; empfang = nil; m.fern = nil; m.fernStand = ""; m.fernAn = !ziel.isEmpty; PanelAnsicht.fernIds = ziel.isEmpty ? nil : []; guard !ziel.isEmpty else { return }
        m.fernStand = "Verbindung wird aufgebaut"; empfang = Empfang(Einst.d.string(forKey: "fern.adresse") ?? "", Einst.d.string(forKey: "fern.fremdcode") ?? "") { [weak self] d, f in DispatchQueue.main.async { MainActor.assumeIsolated { guard let self, self.fernZiel == ziel else { return }; var f = f; if let d { if let j = try? JSONSerialization.jsonObject(with: d) as? J { let i = Array(j.l("bereiche").map { $0.s("id") }.prefix(12)), neu = j.l("bereiche").map { $0.l("teile").count * 10 + $0.l("teile").reduce(0) { $0 + $1.l("d").count } }, alt = self.m.fern?.l("bereiche").map { $0.l("teile").count * 10 + $0.l("teile").reduce(0) { $0 + $1.l("d").count } }; self.m.fern = j; PanelAnsicht.fernIds = i; if neu != alt { self.baue(); self.einpassen() } } else { f = "unverständliche Antwort" } }; self.m.fernStand = f } } } }
    @objc func fernWechsel() { Einst.e.setze("fern.zeigen", !m.fernAn) }
    func anwenden() { hinweisWeg(); fern(); ebene(); let rechts = f.frame.maxX > schirm.midX, r = f.frame.maxX; baue(); if rechts { f.setFrameOrigin(.init(x: r - f.frame.width, y: f.frame.minY)) }; einpassen(); merke(); let an = d.bool(forKey: "melden"); if an, !meldenAlt { Melder.einer.frage() }; meldenAlt = an }
    @objc func optionen() { if opt == nil { let w = OptFenster(contentRect: .init(x: 0, y: 0, width: 800, height: 640), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false); w.title = L("Systempanel – Optionen"); w.isReleasedWhenClosed = false; w.appearance = NSAppearance(named: .darkAqua); w.contentMinSize = .init(width: 700, height: 420); w.contentView = NSHostingView(rootView: OptionenAnsicht(m: m, voll: { [weak self] in self?.vollbild() })); w.setContentSize(.init(width: 800, height: 640)); w.center(); opt = w }
        opt!.level = voll == nil ? .normal : .mainMenu + 2; NSApp.activate(ignoringOtherApps: true); opt!.makeKeyAndOrderFront(nil) }
    @objc func vollbild() { starte(schoner: false) }
    func starte(schoner: Bool) { hinweisWeg(); if let voll { voll.f.makeKeyAndOrderFront(nil); return }; let a = NSScreen.screens, n = Einst.zahl("voll.schirm"); guard let s = n >= 1 && n <= a.count ? a[n - 1] : f.screen ?? NSScreen.main else { return }; let v = Vollbild(m, s, schoner: schoner); voll = v; opt?.level = .mainMenu + 2
        v.zu = { [unowned self] in voll = nil; opt?.level = .normal }; v.f.rechtsklick = { [unowned self] in let k = NSMenu(); for (t, x) in [("Ansicht wechseln", #selector(wechseln)), ("Optionen", #selector(optionen)), ("Vollbild beenden", #selector(vollWeg))] { let i = NSMenuItem(title: L(t), action: x, keyEquivalent: ""); i.target = self; k.addItem(i) }; return k } }
    @objc func wechseln() { Einst.e.setze("voll.gross", !Einst.an("voll.gross")) }; @objc func vollWeg() { voll?.ende() }
    func pruefe() { let x = (m.w.volumes.count * 10 + m.w.volumes.filter { $0.ssd?.temp != nil }.count, m.w.akku != nil); if x != letztes { letztes = x; baue(); einpassen() } }
    func baue() { mass(); h.rootView = ansicht(u, sp, live: true); let g = h.fittingSize, o = f.frame; f.setFrame(.init(x: o.minX, y: o.maxY - g.height, width: g.width, height: g.height), display: true) }
    func ebene() { f.level = d.bool(forKey: "vorn") ? .floating : NSWindow.Level(Int(CGWindowLevelForKey(.desktopIconWindow)) + 1) }
    func platz() { if let p = d.string(forKey: "ort") { f.setFrameTopLeftPoint(NSPointFromString(p)); baue(); einpassen() } else { ort(links: true) } }
    func ort(links: Bool) { baue(); let s = schirm; f.setFrameTopLeftPoint(.init(x: links ? s.minX + 12 : s.maxX - f.frame.width - 12, y: s.maxY - 12)); merke() }
    func einpassen() { guard !NSScreen.screens.contains(where: { $0.visibleFrame.insetBy(dx: -4, dy: -4).contains(f.frame) }) else { return }; let s = schirm; f.setFrameOrigin(.init(x: max(s.minX, min(f.frame.minX, s.maxX - f.frame.width)), y: max(s.minY, min(f.frame.minY, s.maxY - f.frame.height)))) }
    func merke() { d.set(NSStringFromPoint(.init(x: f.frame.minX, y: f.frame.maxY)), forKey: "ort") }
    // Nach dem Loslassen gehört das Panel ganz auf den Bildschirm unter dem Mauszeiger, in dessen Größe.
    func abgelegt(_ maus: NSPoint) { if let s = NSScreen.screens.first(where: { NSMouseInRect(maus, $0.frame, false) }), s != f.screen { auf(s) } else { baue(); einpassen() }; merke() }
    func auf(_ s: NSScreen) { let v = s.visibleFrame, o = f.frame; f.setFrameOrigin(.init(x: max(v.minX, min(o.minX, v.maxX - o.width)), y: max(v.minY, min(o.minY, v.maxY - o.height)))); baue(); einpassen() }
    func punkt(_ p: NSPoint) -> CGPoint { .init(x: p.x, y: f.frame.height - p.y) }
    func bildpunkt(_ p: NSPoint) -> NSPoint { .init(x: f.frame.minX + p.x, y: f.frame.minY + p.y) }
    func geklickt(_ p: NSPoint, _ n: Int) { hinweisWeg(); guard !m.fernAn, let z = m.zone(punkt(p)) else { return }; if z.hasSuffix("/Kurve") { let b = String(z.dropLast(6)); m.stufe[b] = ((m.stufe[b] ?? 0) + 1) % 3 } else if n == 2 { Oeffnen.los(z) } }
    func hinweisWeg() { auftrag?.cancel(); auftrag = nil; wartet = ""; hin.weg() }
    // Erst nach einer halben Sekunde Ruhe zeigen; die Last je Programm wird nur gemessen, solange der Hinweis steht
    var menueOffen = false   // solange ein Menue offen ist, kommt kein Hinweis
    func bewegt(_ p: NSPoint?) { guard let p, !m.fernAn, !menueOffen, NSEvent.pressedMouseButtons == 0, let z = m.zone(punkt(p)) else { return hinweisWeg() }; guard z != wartet else { return }; hinweisWeg(); wartet = z; let ort = bildpunkt(p), a = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.zeig(z, ort) } }; auftrag = a; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: a) }
    func zeig(_ z: String, _ ort: NSPoint, _ progs: [String]? = nil) { guard wartet == z, !menueOffen else { return }; var (t, l) = m.hinweis(z); let b = String(z.prefix { $0 != "/" }), mit = ["cpu/Bereich", "cpu/Auslastung", "gpu/Bereich", "gpu/Auslastung"].contains(z)
        if mit { l.insert(contentsOf: progs == nil ? ["Programme werden gemessen"] : progs!.isEmpty ? ["Kein Programm braucht gerade nennenswert Leistung"] : progs!, at: 0) }; hin.zeig(z, t, l, ort)
        if mit { DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + (progs == nil ? 0 : 2)) { let x = b == "cpu" ? Verbraucher.cpu() : Verbraucher.gpu(); DispatchQueue.main.async { MainActor.assumeIsolated { [weak self] in guard let self, hin.zone == z else { return }; zeig(z, ort, x) } } } } }
    @objc func kopiere(_ i: NSMenuItem) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(i.representedObject as? String ?? "", forType: .string) }
    @objc func nullen() { m.extrem = [:] }
    func menue() -> NSMenu { let k = NSMenu(); func p(_ t: String, _ a: Selector, _ tag: Int = 0, _ an: Bool = false, in x: NSMenu? = nil) { let i = NSMenuItem(title: L(t), action: a, keyEquivalent: ""); i.target = self; i.tag = tag; i.state = an ? .on : .off; (x ?? k).addItem(i) }; func unter(_ t: String) -> NSMenu { let i = NSMenuItem(title: L(t), action: nil, keyEquivalent: ""), n = NSMenu(); i.submenu = n; k.addItem(i); return n }
        if !Neuigkeit.n.neu.isEmpty { p("Neue Version laden (\(Neuigkeit.n.neu))", #selector(neueVersion)) }; p("Optionen", #selector(optionen)); p("Vollbild", #selector(vollbild)); if !(Einst.d.string(forKey: "fern.adresse") ?? "").isEmpty { p(m.fernAn ? "Wieder diesen Mac zeigen" : "Anderen Rechner zeigen", #selector(fernWechsel)) }; k.addItem(.separator()); p("Immer im Vordergrund", #selector(vorn), 0, d.bool(forKey: "vorn"))
        let ko = unter("Adresse kopieren"); for (t, v) in [("IP-Adresse", m.w.ip), ("Öffentliche IP", m.l.oeffentlich), ("DNS-Server", m.w.dns)] where v != "–" { p(L(t) + "  " + v, #selector(kopiere(_:)), in: ko); ko.items.last?.representedObject = v }; if ko.items.isEmpty { ko.addItem(withTitle: L("Keine Verbindung"), action: nil, keyEquivalent: "") }
        p("Kleinste und größte Werte zurücksetzen", #selector(nullen)); k.addItem(.separator())
        if NSScreen.screens.count > 1 { p("Auf den nächsten Bildschirm", #selector(weiter)) }; p("Nach oben links", #selector(links)); p("Nach oben rechts", #selector(rechts)); k.addItem(.separator()); p("Bei Anmeldung starten", #selector(auto), 0, FileManager.default.fileExists(atPath: agent.path)); p("Beenden", #selector(ende)); return k }
    @objc func vorn() { d.set(!d.bool(forKey: "vorn"), forKey: "vorn"); ebene() }
    @objc func weiter() { let a = NSScreen.screens; guard a.count > 1 else { return }; auf(a[((a.firstIndex { $0 == f.screen } ?? 0) + 1) % a.count]); ort(links: true) }
    @objc func links() { ort(links: true) }; @objc func rechts() { ort(links: false) }; @objc func ende() { NSApp.terminate(nil) }
    @objc func auto() { if FileManager.default.fileExists(atPath: agent.path) { try? FileManager.default.removeItem(at: agent) } else { autostart() } }
    func autostart() { let p: [String: Any] = ["Label": "de.laberpapa.systempanel", "ProgramArguments": [Bundle.main.executablePath!], "RunAtLoad": true, "ProcessType": "Interactive", "LimitLoadToSessionType": "Aqua"]; try? FileManager.default.createDirectory(at: agent.deletingLastPathComponent(), withIntermediateDirectories: true); (p as NSDictionary).write(to: agent, atomically: true) }
}
struct Symbol: View { var body: some View { ZStack { RoundedRectangle(cornerRadius: 185).fill(LinearGradient(colors: [Color(0x1E2836), Color(0x0B1017)], startPoint: .top, endPoint: .bottom)); ForEach(0..<3) { i in let d = [620.0, 430, 240][i]; ForEach(0..<2) { k in Circle().trim(from: 0, to: 0.75 * (k == 0 ? 1 : [0.8, 0.6, 0.42][i])).stroke(k == 0 ? .white.opacity(0.10) : [blau, gpuF, gelb][i], style: .init(lineWidth: 66, lineCap: .round)).rotationEffect(.degrees(135)).frame(width: d, height: d) } } }.frame(width: 824, height: 824).padding(100) } }
@main struct Start { @MainActor static func main() {
    let a = CommandLine.arguments; func png(_ v: some View, _ s: CGFloat, _ z: String) { let r = ImageRenderer(content: v); r.scale = s; if let c = r.cgImage { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: z)) } }
    if a.count >= 3, a[1] == "--symbol" { png(Symbol(), 1, a[2]); return }
    if a.count >= 3, a[1] == "--bild" { Sprache.stelle(a.contains("--englisch") ? 2 : 1); _ = NSApplication.shared; let m = Modell(), bsp = a.contains("--beispiel"); if bsp { Einst.beispiel = true; Einst.e.logo = nil }   // --beispiel: Beispieladressen (RFC 5737) statt der eigenen
        for i in 0..<(bsp ? 61 : 5) { if i > 0 { Thread.sleep(forTimeInterval: bsp ? 2 : 1.5) }; var w = m.s.hole(), l = m.s.langsam; if bsp { w.ip = "192.0.2.10"; w.dns = "192.0.2.1"; l.oeffentlich = "203.0.113.45"; for k in w.volumes.indices.dropFirst() { w.volumes[k].name = k == 1 ? "Daten" : "Archiv \(k - 1)" } }; m.neu(w, l) }
        png(PanelAnsicht(m: m, u: 1, aufbau: PanelAnsicht.verteilt(a.dropFirst(3).compactMap { Int($0) }.first ?? 1), deck: 0.9), 2, a[2]); return }
    if a.count == 2, a[1] == "--autostart" { App().autostart(); return }
    let app = NSApplication.shared, x = App(); app.setActivationPolicy(.accessory); app.delegate = x; withExtendedLifetime(x) { app.run() } } }
