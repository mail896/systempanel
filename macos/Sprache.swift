// Oberflaeche auf Deutsch oder Englisch. Im Programm stehen nur die deutschen Texte, uebersetzt wird erst bei der Anzeige.
import Foundation

enum Sprache {
    nonisolated(unsafe) static var en = false
    nonisolated(unsafe) private static var fertig = [String: String]()
    private static let schloss = NSLock()
    // sprache.txt: deutsch <Tab> englisch, {} steht fuer einen wechselnden Teil ({0}, {1} bei anderer Reihenfolge)
    private static let liste: (fest: [String: String], muster: [(NSRegularExpression, String)]) = {
        var fest = [String: String](), m = [(Int, NSRegularExpression, String)]()
        guard let p = Bundle.main.path(forResource: "sprache", ofType: "txt"), let t = try? String(contentsOfFile: p, encoding: .utf8) else { return (fest, []) }
        for z in t.split(separator: "\n") where !z.hasPrefix("#") { let x = z.components(separatedBy: "\t"); guard x.count == 2 else { continue }
            if !x[0].contains("{}") { fest[x[0]] = x[1]; continue }
            let teile = x[0].components(separatedBy: "{}"), r = "^" + teile.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "(.+?)") + "$"
            if let q = try? NSRegularExpression(pattern: r, options: .dotMatchesLineSeparators) { m.append((teile.joined().count, q, x[1])) } }
        return (fest, m.sorted { $0.0 > $1.0 }.map { ($0.1, $0.2) })
    }()
    // 0 wie das System, 1 Deutsch, 2 Englisch
    static func stelle(_ wahl: Int) { let n = wahl == 2 || wahl != 1 && !(Locale.preferredLanguages.first ?? "de").hasPrefix("de"); schloss.withLock { en = n; fertig.removeAll() } }
    static func text(_ s: String, _ tiefe: Int = 0) -> String {
        if let x = liste.fest[s] { return x }; guard tiefe < 3, s.contains(where: \.isLetter) else { return s }
        for (q, ziel) in liste.muster { guard let t = q.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { continue }
            var z = ziel; for i in 1..<t.numberOfRanges { let w = text(Range(t.range(at: i), in: s).map { String(s[$0]) } ?? "", tiefe + 1)
                if z.contains("{\(i - 1)}") { z = z.replacingOccurrences(of: "{\(i - 1)}", with: w) } else if let r = z.range(of: "{}") { z.replaceSubrange(r, with: w) } }
            return z }
        return s }
    static func hole(_ s: String) -> String { schloss.withLock { if let x = fertig[s] { return x }; let x = text(s); if fertig.count > 3000 { fertig.removeAll() }; fertig[s] = x; return x } }
}
func L(_ s: String) -> String { Sprache.en ? Sprache.hole(s) : s }
