// Laberdeck: Raumschiffdesign fuer das Vollbild. Gezeichnet in gedachten Punkten, 900 hoch (bei breiten Schirmen) oder 1600 breit.
import SwiftUI

struct Deckwert { var gruppe: String, art: String, w: String, e: String, f: Color, stufe: Int, anteil: Double, grenzen: [Double] }

struct Laberdeck: View {
    var bits = true; let werte: [Deckwert], name: String, zeit: String, lauf: String, fern: Bool, logo: NSImage?, g: CGSize
    var u: CGFloat { min(g.width / 1600, g.height / 900) }; var B: CGFloat { g.width / u + 24 }; var H: CGFloat { g.height / u + 24 }   // 12 Punkte rundum liegen ausserhalb: so bleibt am Rand gerade genug Platz fuers Wandern
    static let nacht = Color(0x05070B), eis = Color(0x7CC4FF), sand = Color(0xFFC857), koralle = Color(0xFF8F7A), minze = Color(0x5FE0B7), flieder = Color(0xC3A6FF)
    static func schrift(_ g: CGFloat) -> Font { .custom("AvenirNextCondensed-Medium", fixedSize: g) }
    static func breite(_ s: String, _ g: CGFloat) -> CGFloat { (s as NSString).size(withAttributes: [.font: NSFont(name: "AvenirNextCondensed-Medium", size: g) ?? .systemFont(ofSize: g)]).width }
    // Bereiche in der Reihenfolge ihres ersten Auftretens
    var gruppen: [(String, Color, Int)] { var r = [(String, Color, Int)](); for x in werte { if let i = r.firstIndex(where: { $0.0 == x.gruppe }) { r[i].2 += 1 } else { r.append((x.gruppe, x.f, 1)) } }; return r }
    var body: some View { ZStack(alignment: .topLeading) {
        Self.nacht; Canvas { c, _ in c.scaleBy(x: u, y: u); c.translateBy(x: -12, y: -12); rahmen(&c); leiste(&c); kacheln(&c) }
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: bits ? 0.25 : 1)) { t in Canvas { c, _ in c.scaleBy(x: u, y: u); c.translateBy(x: -12, y: -12); let s = t.date.timeIntervalSinceReferenceDate; baender(&c, Int(s * 4)); if Int(s) % 2 == 0 { doppelpunkt(c) } } }
        if let l = logo { Image(nsImage: l).resizable().interpolation(.high).scaledToFit().frame(width: 128 * u, height: 92 * u).position(x: 100 * u, y: (H - 94) * u) } }.frame(width: g.width, height: g.height) }

    func text(_ c: GraphicsContext, _ s: String, _ gr: CGFloat, _ x: CGFloat, _ y: CGFloat, _ f: Color, rechts: Bool = false, platz: CGFloat = .infinity) {   // y: Grundlinie
        let t = s, b = Self.breite(t, gr), k = b > platz ? gr * platz / b : gr; let r = c.resolve(Text(t).font(Self.schrift(k)).foregroundStyle(f)); let m = r.measure(in: CGSize(width: 4000, height: 1000)); c.draw(r, at: CGPoint(x: rechts ? x - m.width : x, y: y - r.firstBaseline(in: m)), anchor: .topLeading) }
    func flaeche(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ b: CGFloat, _ h: CGFloat, _ f: Color, _ d: Double = 1) { if b > 0, h > 0 { c.fill(Path(CGRect(x: x, y: y, width: b, height: h)), with: .color(f.opacity(d))) } }
    func kappe(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ b: CGFloat, _ h: CGFloat, _ f: Color, links: Bool, _ d: Double = 1) { let r = h / 2; c.fill(Path(roundedRect: CGRect(x: x, y: y, width: b, height: h), cornerRadii: links ? .init(topLeading: r, bottomLeading: r) : .init(bottomTrailing: r, topTrailing: r)), with: .color(f.opacity(d))) }
    // Breite des Namensfelds oben
    var namenfeld: CGFloat { let t = name.isEmpty ? 0 : Self.breite(name.uppercased(), 44) + 34; return max(90, min(520, t)) }

    func rahmen(_ c: inout GraphicsContext) {
        let gr = gruppen, erste = gr.first?.1 ?? Self.eis, letzte = gr.last?.1 ?? Self.flieder
        func bogen(_ oben: Bool, _ f: Color) { let d: CGFloat = oben ? 52 : 34; var p = Path(); p.move(to: .init(x: 24, y: 210)); p.addLine(to: .init(x: 24, y: 112)); p.addArc(tangent1End: .init(x: 24, y: 24), tangent2End: .init(x: 112, y: 24), radius: 88); p.addLine(to: .init(x: 400, y: 24)); p.addLine(to: .init(x: 400, y: 24 + d)); p.addLine(to: .init(x: 236, y: 24 + d)); p.addArc(tangent1End: .init(x: 200, y: 24 + d), tangent2End: .init(x: 200, y: 60 + d), radius: 36); p.addLine(to: .init(x: 200, y: oben ? 210 : 158)); p.addLine(to: .init(x: 24, y: oben ? 210 : 158)); p.closeSubpath()
            c.fill(oben ? p : p.applying(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: H)), with: .color(f)) }
        bogen(true, erste); bogen(false, letzte)
        let z = zeit.split(separator: ":").map(String.init); if z.count == 2 { text(c, z[1], 66, 188, 146, Self.nacht, rechts: true); text(c, z[0], 66, 188 - Self.breite(z[1], 66) - Self.breite(":", 66), 146, Self.nacht, rechts: true) }; if !lauf.isEmpty { flaeche(c, 24, 161, 176, 38, Color(0x101B27)); text(c, lauf.uppercased(), 27, 188, 190, Self.minze, rechts: true, platz: 152) }
        flaeche(c, 410, 24, namenfeld, 52, Self.sand); if !name.isEmpty { text(c, name.uppercased(), 44, 410 + namenfeld - 14, 65, Self.nacht, rechts: true, platz: namenfeld - 26) }
        let x = 420 + namenfeld, r: CGFloat = fern ? 130 : 56; flaeche(c, x, 24, r, 52, fern ? rot : Self.koralle); if fern { text(c, "REMOTE", 34, x + 14, 62, Self.nacht, platz: 102) }
        flaeche(c, B - 274, 24, 90, 52, Self.minze); kappe(c, B - 174, 24, 150, 52, Self.eis, links: false)
        flaeche(c, B - 620, H - 58, 90, 34, Self.minze); flaeche(c, B - 520, H - 58, 260, 34, Self.eis); kappe(c, B - 250, H - 58, 226, 34, Self.sand, links: false) }
    func doppelpunkt(_ c: GraphicsContext) { let z = zeit.split(separator: ":").map(String.init); if z.count == 2 { text(c, ":", 66, 188 - Self.breite(z[1], 66), 146, Self.nacht, rechts: true) } }
    // Ein Block je Bereich, so hoch wie sein Anteil an den Kacheln
    func leiste(_ c: inout GraphicsContext) { let gr = gruppen; guard !gr.isEmpty else { return }; let ganz = H - 220 - 168 - 10 * CGFloat(gr.count - 1), grund: CGFloat = min(56, ganz / CGFloat(gr.count)), rest = ganz - grund * CGFloat(gr.count), summe = CGFloat(gr.reduce(0) { $0 + $1.2 }); var y: CGFloat = 220
        for (i, x) in gr.enumerated() { let h = grund + rest * CGFloat(x.2) / summe; flaeche(c, 24, y, 176, h, x.1); if h > 74 { text(c, String(format: "%02d", i + 1), 22, 38, y + 30, Self.nacht.opacity(0.6)) }; text(c, x.0.uppercased(), 25, 188, y + h - 14, Self.nacht, rechts: true, platz: 152); y += h + 10 } }
    // Spalten so, dass die Zahlen moeglichst gross werden
    func kacheln(_ c: inout GraphicsContext) { let n = werte.count; guard n > 0 else { return }; let X: CGFloat = 236, Y: CGFloat = 100, W = B - 260, T = H - 178; var sp = 1, best = CGFloat(0)
        for k in 1...n where k == 1 || n / ((n + k - 1) / k) > 1 { let z = CGFloat((n + k - 1) / k), m = min((W - 26 * CGFloat(k - 1)) / CGFloat(k) / 330, (T - 18 * (z - 1)) / z / 200); if m > best + 0.001 { best = m; sp = k } }
        let zeilen = (n + sp - 1) / sp, h = (T - 18 * CGFloat(zeilen - 1)) / CGFloat(zeilen)
        for z in 0..<zeilen { let r = VollAnsicht.reihe(z, n, sp), b = (W - 26 * CGFloat(r.count - 1)) / CGFloat(r.count); for (s, i) in r.enumerated() { kachel(c, werte[i], i, X + CGFloat(s) * (b + 26), Y + CGFloat(z) * (h + 18), b, h) } } }
    func kachel(_ c: GraphicsContext, _ x: Deckwert, _ nr: Int, _ l: CGFloat, _ o: CGFloat, _ b: CGFloat, _ h: CGFloat) {
        let k: CGFloat = max(20, min(40, h * 0.125)), kennung: CGFloat = b > 260 ? k * 3 : 0, f = x.stufe == 2 ? rot : x.f
        kappe(c, l, o, k * 1.13, k, f, links: true); let tx = l + k * 1.13 + 6, tb = b - k * 1.13 - 6 - (kennung > 0 ? kennung + 6 : 0)
        if kennung > 0 { flaeche(c, tx, o, tb, k, f); kappe(c, l + b - kennung, o, kennung, k, f, links: false, 0.55); text(c, "\(nr * 37 + 104)-\(nr + 1)", k * 0.7, l + b - k * 0.6, o + k * 0.76, Self.nacht, rechts: true) } else { kappe(c, tx, o, tb, k, f, links: false) }
        text(c, x.art.uppercased(), k * 0.84, tx + 12, o + k * 0.8, Self.nacht, platz: tb - 24)
        // Fester Platz fuer die Zahl, rechtsbuendig: nichts springt
        let pegel: CGFloat = max(12, min(30, h * 0.085)), platz = h - k - pegel - 24, muster = x.e == L("U/min") && x.w.count < 6 ? "8.888" : x.w.count < 2 ? "88" : x.w, eg = min(44, max(20, platz * 0.26)), eb = Self.breite(x.e.uppercased(), eg)
        var zg = platz * 1.02; let zb = Self.breite(muster, zg), frei = b - eb - 26; if zb > frei { zg *= frei / zb }; let feld = Self.breite(muster, zg), grund = o + h - pegel - max(14, zg * 0.19) - max(0, platz - zg * 0.95) * 0.3
        text(c, x.w, zg, l + 6 + feld, grund, x.stufe == 2 ? rot : x.stufe == 1 ? orange : .white, rechts: true); text(c, x.e.uppercased(), eg, l + feld + 20, grund, x.f)
        let n = max(12, min(48, Int(b / 14))), sb = b / CGFloat(n); for j in 0..<n { let q = (Double(j) + 0.5) / Double(n), s = x.grenzen.count == 2 ? (q >= x.grenzen[1] ? rot : q >= x.grenzen[0] ? orange : x.f) : x.f; flaeche(c, l + CGFloat(j) * sb, o + h - pegel, sb - 4, pegel, s, x.anteil.isFinite && q <= x.anteil ? 1 : 0.17) } }
    // Die aktuellen Messwerte als Bits, sie laufen durch die dunklen Felder; ein Wert leuchtet
    func baender(_ c: inout GraphicsContext, _ n: Int) {
        let z = werte.compactMap { zahlAus($0.w) }.map { v in let i = Int(min(65535, max(0, v.rounded()))); let b = String(i, radix: 2), l = (b.count + 7) / 8 * 8; return String(repeating: "0", count: max(8, l) - b.count) + b }; 
        func band(_ x: CGFloat, _ y: CGFloat, _ b: CGFloat, _ h: CGFloat, _ f: Color, _ versatz: Int, _ nachLinks: Bool) { guard b > 80 else { return }; c.fill(Path(CGRect(x: x, y: y, width: b, height: h)), with: .color(Color(bits ? 0x101B27 : 0x2C4257))); guard bits, !z.isEmpty else { return }; var k = c; k.clip(to: Path(CGRect(x: x + 8, y: y, width: b - 16, height: h))); let gr: CGFloat = 18, zb: CGFloat = 10.84, runde = z.reduce(0) { $0 + $1.count + 1 }; var i = 0, p = nachLinks ? -((n + versatz) % runde) : (n + versatz) % runde - runde; let hell = (n / 12 + versatz) % z.count
            while CGFloat(p) * zb < b { let s = z[i % z.count]; if p + s.count > 0 { k.draw(k.resolve(Text(s).font(.system(size: gr, weight: .bold, design: .monospaced)).foregroundStyle(i % z.count == hell ? .white : f.opacity(0.5))), at: CGPoint(x: x + 12 + CGFloat(p) * zb, y: y + h / 2), anchor: .leading) }; p += s.count + 1; i += 1 } }
        let x = 430 + namenfeld + (fern ? 130 : 56); band(x, 24, B - 284 - x, 52, gruppen.first?.1 ?? Self.eis, 0, true); band(410, H - 58, B - 1040, 34, gruppen.last?.1 ?? Self.flieder, 7, false) }
}

extension VollAnsicht {
    // Laberdeck mit eigenen oder fremden Werten; "Alles" zeigt jeden Wert, den der Rechner liefert
    @MainActor func deck(_ g: CGSize) -> some View {
        let w: [Deckwert]
        if m.fernAn { w = (m.fern?.l("gross") ?? []).prefix(30).map { j in let v = j.r("v"); return Deckwert(gruppe: L(j.s("titel")), art: L(j.s("art")), w: j.s("w"), e: L(j.s("e")), f: j.f("f"), stufe: j["rot"] as? Bool == true ? 2 : j.s("fw").uppercased() == "#FFB300" ? 1 : 0, anteil: v.last ?? .nan, grenzen: j.r("g")) } }
        else { var l = Messwert.sortiert.filter { Einst.gross ? $0.an : $0.wert(m) != nil }; if l.isEmpty { l = Messwert.sortiert.filter(\.vorgabe) }
            w = l.map { x in let v = x.wert(m), t = x.text(v); return Deckwert(gruppe: L(x.ber == "board" ? "Laufwerke" : x.name(m)), art: L(x.art), w: t.0, e: L(t.1), f: e.farbe(x.ber), stufe: (v ?? 0) >= x.rot ? 2 : (v ?? 0) >= x.orange ? 1 : 0, anteil: x.linie(m).last ?? .nan, grenzen: x.grenzen) } }
        return Laberdeck(bits: Einst.an("voll.bits"), werte: w, name: name, zeit: Einst.uhr, lauf: L(Einst.lauf(m)), fern: m.fernAn, logo: e.logo, g: g) }
}
