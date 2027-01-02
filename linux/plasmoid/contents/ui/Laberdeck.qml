import QtQuick

// Laberdeck: Raumschiffdesign für das Vollbild. Gezeichnet in gedachten Punkten, mindestens 1600 x 900
Item {
    id: deck
    property var werte: []        // fertige Angaben wie für die großen Kacheln
    property string name: ""
    property string zeit: ""
    property bool punkt: true
    property bool zeigBits: true
    property string lauf: ""
    property bool fern: false
    property url logo: ""
    readonly property real r: Math.max(0.01, Math.min(width / 1600, height / 900))
    readonly property real b: width / r + 24     // 12 Punkte rundum liegen außerhalb: so bleibt am Rand gerade genug Platz fürs Wandern
    readonly property real h: height / r + 24
    readonly property string schrift: { const da = Qt.fontFamilies(); return ["Avenir Next Condensed", "Roboto Condensed", "Noto Sans Condensed", "Fira Sans Condensed", "Liberation Sans Narrow", "DejaVu Sans Condensed"].find(x => da.includes(x)) || "sans-serif" }
    readonly property string nacht: "#05070b"
    readonly property var gruppen: { const g = []; for (const x of werte) { const n = Sprache.t(x.titel), y = g.find(z => z.n === n); if (y) y.k++; else g.push({ n: n, f: farbe(x.f), k: 1 }) } return g }
    readonly property real namenfeld: Math.max(90, Math.min(520, name ? masse.advanceWidth(name.toUpperCase()) + 34 : 0))
    readonly property real kopfEnde: 420 + namenfeld + (fern ? 130 : 56) + 10
    readonly property var bits: werte.map(x => Math.round(parseFloat(String(x.w).replace(/\./g, "").replace(",", ".")))).filter(x => x >= 0).map(x => { const s = Math.min(65535, x).toString(2); return s.padStart(Math.max(8, Math.ceil(s.length / 8) * 8), "0") })
    property int schritt: 0
    function farbe(f) { return /^#[0-9a-fA-F]{6}$/.test(f) ? String(f) : "#ffffff" }
    FontMetrics { id: masse; font.family: deck.schrift; font.pixelSize: 44; font.weight: Font.DemiBold }
    Rectangle { anchors.fill: parent; color: deck.nacht }

    onWerteChanged: bild.requestPaint(); onNameChanged: bild.requestPaint(); onZeitChanged: bild.requestPaint(); onLaufChanged: bild.requestPaint(); onFernChanged: bild.requestPaint()
    // Die aktuellen Messwerte als Bits, sie laufen durch die dunklen Felder; ein Wert leuchtet
    component Band: Rectangle {
        id: band
        property real l; property real o; property real breit; property real hoch; property string f; property int versatz; property bool nachLinks: true
        x: l * deck.r; y: o * deck.r; width: breit * deck.r; height: hoch * deck.r; visible: breit > 80; color: deck.zeigBits ? "#101b27" : "#2c4257"
        TextMetrics { id: eins; font.family: "monospace"; font.pixelSize: Math.round(18 * deck.r); font.weight: Font.Bold; text: "0000000000" }
        readonly property real zb: eins.advanceWidth / 10
        readonly property int runde: deck.bits.reduce((a, s) => a + s.length + 1, 0)
        readonly property int hell: deck.bits.length ? (Math.floor(deck.schritt / 12) + versatz) % deck.bits.length : 0
        Item { anchors.fill: parent; anchors.leftMargin: 8 * deck.r; anchors.rightMargin: 8 * deck.r; clip: true
            Row { anchors.verticalCenter: parent.verticalCenter; x: 4 * deck.r - (band.runde ? (band.nachLinks ? (deck.schritt + band.versatz) % band.runde : band.runde - (deck.schritt + band.versatz) % band.runde) : 0) * band.zb; spacing: band.zb
                Repeater { model: band.visible && deck.zeigBits && band.runde ? deck.bits.length * (1 + Math.ceil(band.width / Math.max(1, band.runde * band.zb))) : 0
                    Text { required property int index; readonly property int nr: index % deck.bits.length; textFormat: Text.PlainText; text: deck.bits[nr] || ""; font: eins.font; color: nr === band.hell ? "white" : band.f; opacity: nr === band.hell ? 1 : 0.5 } } } }
    }
    Item {
    x: -12 * deck.r; y: x; width: deck.b * deck.r; height: deck.h * deck.r
    Canvas {
        id: bild
        anchors.fill: parent
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), B = deck.b, H = deck.h, N = deck.nacht, g = deck.werte, gr = deck.gruppen; c.reset(); c.scale(deck.r, deck.r); c.textBaseline = "alphabetic"
            const W = (s, z) => { c.font = "600 " + Math.max(1, Math.round(z)) + "px '" + deck.schrift + "'"; return c.measureText(s).width }
            // y ist die Grundlinie
            const T = (s, z, x, y, f, rechts, platz) => { if (!s) return; let b = W(s, z); if (platz && b > platz) b = W(s, Math.floor(z * platz / b)); c.fillStyle = f; c.fillText(s, rechts ? x - b : x, y) }
            const F = (x, y, b, h, f, d) => { if (b > 0 && h > 0) { c.globalAlpha = d || 1; c.fillStyle = f; c.fillRect(x, y, b, h); c.globalAlpha = 1 } }
            const K = (x, y, b, h, f, links, d) => { const r = h / 2; c.globalAlpha = d || 1; c.fillStyle = f; c.beginPath(); if (links) { c.moveTo(x + b, y); c.lineTo(x + r, y); c.arc(x + r, y + r, r, -Math.PI / 2, Math.PI / 2, true); c.lineTo(x + b, y + h) } else { c.moveTo(x, y); c.lineTo(x + b - r, y); c.arc(x + b - r, y + r, r, -Math.PI / 2, Math.PI / 2, false); c.lineTo(x, y + h) } c.closePath(); c.fill(); c.globalAlpha = 1 }
            const bogen = (o, f) => { const Y = y => o ? y : H - y, t = o ? 52 : 34, u = o ? 210 : 158; c.fillStyle = f; c.beginPath(); c.moveTo(24, Y(u)); c.lineTo(24, Y(112)); c.quadraticCurveTo(24, Y(112), 24, Y(112)); c.arcTo(24, Y(24), 112, Y(24), 88); c.lineTo(400, Y(24)); c.lineTo(400, Y(24 + t)); c.lineTo(236, Y(24 + t)); c.arcTo(200, Y(24 + t), 200, Y(60 + t), 36); c.lineTo(200, Y(u)); c.closePath(); c.fill() }
            bogen(true, gr.length ? gr[0].f : "#7cc4ff"); bogen(false, gr.length ? gr[gr.length - 1].f : "#c3a6ff")
            if (deck.zeit) { const m = deck.zeit.slice(3); T(m, 66, 188, 146, N, true); T(deck.zeit.slice(0, 2), 66, 188 - W(m, 66) - W(":", 66), 146, N, true) } if (deck.lauf) { F(24, 161, 176, 38, "#101b27"); T(Sprache.t(deck.lauf).toUpperCase(), 27, 188, 190, "#5fe0b7", true, 152) }
            F(410, 24, deck.namenfeld, 52, "#ffc857"); T(deck.name.toUpperCase(), 44, 410 + deck.namenfeld - 14, 65, N, true, deck.namenfeld - 26); const x0 = 420 + deck.namenfeld; F(x0, 24, deck.fern ? 130 : 56, 52, deck.fern ? "#ff5252" : "#ff8f7a"); if (deck.fern) T("REMOTE", 34, x0 + 14, 62, N, false, 102)
            F(B - 274, 24, 90, 52, "#5fe0b7"); K(B - 174, 24, 150, 52, "#7cc4ff", false); F(B - 620, H - 58, 90, 34, "#5fe0b7"); F(B - 520, H - 58, 260, 34, "#7cc4ff"); K(B - 250, H - 58, 226, 34, "#ffc857", false)
            // Ein Block je Bereich, so hoch wie sein Anteil an den Kacheln
            if (gr.length) { const ganz = H - 388 - 10 * (gr.length - 1), gd = Math.min(56, ganz / gr.length), rest = ganz - gd * gr.length; let y = 220; gr.forEach((x, i) => { const h = gd + rest * x.k / g.length; F(24, y, 176, h, x.f); if (h > 74) { c.globalAlpha = 0.6; T(String(i + 1).padStart(2, "0"), 22, 38, y + 30, N); c.globalAlpha = 1 } T(x.n.toUpperCase(), 25, 188, y + h - 14, N, true, 152); y += h + 10 }) }
            const n = g.length, w = B - 260, t = H - 178; if (!n) return
            let sp = 1, best = 0; for (let k = 1; k <= n; k++) { const z = Math.ceil(n / k); if (k > 1 && Math.floor(n / z) < 2) continue; const m = Math.min((w - 26 * (k - 1)) / k / 330, (t - 18 * (z - 1)) / z / 200); if (m > best + 0.001) { best = m; sp = k } }
            const zr = Math.ceil(n / sp), h = (t - 18 * (zr - 1)) / zr; let i = 0
            for (let z = 0; z < zr; z++) { const k = Math.floor(n / zr) + (z < n % zr ? 1 : 0), b = (w - 26 * (k - 1)) / k; for (let s = 0; s < k; s++, i++) kachel(g[i], i, 236 + s * (b + 26), 100 + z * (h + 18), b, h) }
            function kachel(x, nr, l, o, b, h) {
                const k = Math.max(20, Math.min(40, h * 0.125)), kb = b > 260 ? k * 3 : 0, f = x.rot ? "#ff5252" : deck.farbe(x.f), tx = l + k * 1.13 + 6, tb = b - k * 1.13 - 6 - (kb ? kb + 6 : 0); K(l, o, k * 1.13, k, f, true)
                if (kb) { F(tx, o, tb, k, f); K(l + b - kb, o, kb, k, f, false, 0.55); T((nr * 37 + 104) + "-" + (nr + 1), k * 0.7, l + b - k * 0.6, o + k * 0.76, N, true) } else K(tx, o, tb, k, f, false)
                T(Sprache.t(x.art).toUpperCase(), k * 0.84, tx + 12, o + k * 0.8, N, false, tb - 24)
                // Fester Platz für die Zahl, rechtsbündig: nichts springt
                const v = Sprache.t(String(x.w)), e = Sprache.t(String(x.e)).toUpperCase(), pg = Math.max(12, Math.min(30, h * 0.085)), pl = h - k - pg - 24, mu = x.e === "U/min" && v.length < 6 ? "8.888" : v.length < 2 ? "88" : v, eg = Math.min(44, Math.max(20, pl * 0.26)), frei = b - W(e, eg) - 26
                let zg = pl * 1.02; const zb = W(mu, zg); if (zb > frei) zg = Math.floor(zg * frei / zb); const feld = W(mu, zg), y = o + h - pg - Math.max(14, zg * 0.2) - Math.max(0, pl - zg * 0.95) * 0.3; T(v, zg, l + 6 + feld, y, deck.farbe(x.fw), true); T(e, eg, l + feld + 20, y, deck.farbe(x.f))
                const a = Math.max(12, Math.min(48, Math.floor(b / 14))), sb = b / a, an = Array.isArray(x.v) && x.v.length ? x.v[x.v.length - 1] : null, gz = Array.isArray(x.g) && x.g.length === 2 ? x.g : [9, 9]; for (let q = 0; q < a; q++) { const p = (q + 0.5) / a; F(l + q * sb, o + h - pg, sb - 4, pg, p >= gz[1] ? "#ff5252" : p >= gz[0] ? "#ffb300" : deck.farbe(x.f), typeof an === "number" && p <= an ? 1 : 0.17) }
            }
        }
    }
    Band { l: deck.kopfEnde; o: 24; breit: deck.b - 284 - l; hoch: 52; f: deck.gruppen.length ? deck.gruppen[0].f : "#7cc4ff"; versatz: 0 }
    Band { l: 410; o: deck.h - 58; breit: deck.b - 1040; hoch: 34; f: deck.gruppen.length ? deck.gruppen[deck.gruppen.length - 1].f : "#c3a6ff"; versatz: 7; nachLinks: false }
    Text { visible: deck.punkt && !!deck.zeit; text: ":"; color: deck.nacht; font.family: deck.schrift; font.pixelSize: 66 * deck.r; font.weight: Font.DemiBold; x: (188 - minuten.advanceWidth) * deck.r - width; y: 146 * deck.r - baselineOffset; TextMetrics { id: minuten; font.family: deck.schrift; font.pixelSize: 66; font.weight: Font.DemiBold; text: deck.zeit.slice(3) } }
    Timer { interval: 250; running: deck.visible && deck.zeigBits; repeat: true; onTriggered: deck.schritt++ }
    Image { source: deck.logo; visible: status === Image.Ready; x: 48 * deck.r; y: (deck.h - 128) * deck.r; width: 128 * deck.r; height: 92 * deck.r; fillMode: Image.PreserveAspectFit; mipmap: true }
    }
}
