import QtQuick
import org.kde.plasma.plasma5support as P5
import "../code/teile.js" as Teile

// Bereiche "Übertakten" und "Akku" sowie die Fernanzeige (freigeben und empfangen)
Item {
    id: root
    property var cpu; property var gpu; property var netz; property var board; property var bedienung; property var einst
    visible: false
    readonly property var k: einst.k
    readonly property string py: "python3 '" + Qt.resolvedUrl("../code/fern.py").toString().replace("file://", "") + "' "
    readonly property var frei: ({ oc: oc, akku: akku })
    function komma(v, n) { return bedienung.komma(v, n) }
    function kacheln(ber, liste) { const d = liste.filter(x => einst.sicht(ber + "/" + x[0])).map(x => ({ t: x[0], w: String(x[1]), f: x[2] || "#ffffff" })); return d.length ? [{ typ: "kacheln", d: d }] : [] }

    // ---- Übertakten: alle Sensoren des Kernels, dazu Angaben von nvidia-smi ----
    property var sensoren: []; property var ocw: ({}); property real bremseAlt: -1; property string bremse: "–"
    P5.DataSource { engine: "executable"; interval: 3000; connectedSources: root.k.ocAn ? [root.board.skript + "oc"] : []
        onNewData: (q, daten) => {
            const s = [], w = {}
            for (const z of (daten["stdout"] || "").split("\n")) { const i = z.indexOf("="); if (i < 1) continue; if (z.startsWith("s=")) { const f = z.slice(2).split("\t"); if (f.length === 4) s.push({ id: f[0] + "/" + f[1], chip: f[0], name: f[1], art: f[2], w: Number(f[3]) }) } else w[z.slice(0, i)] = z.slice(i + 1).trim() }
            const n = w.bremse === "" ? -1 : Number(w.bremse); root.bremse = n < 0 ? "–" : root.bremseAlt >= 0 && n > root.bremseAlt ? "Temperatur" : "keine"; root.bremseAlt = n; root.sensoren = s; root.ocw = w
            const l = [...new Set(s.map(x => x.id))]; if (l.join("|") !== Array.from(root.k.sensoren || []).join("|")) root.k.sensoren = l
        } }
    function alsText(s) { const g = { temp: [1000, 0, " °C"], in: [1000, 3, " V"], fan: [1, 0, " U/min"], power: [1e6, 1, " W"], curr: [1000, 2, " A"], freq: [1e6, 0, " MHz"] }[s.art]; return g ? komma(s.w / g[0], g[1]) + g[2] : String(s.w) }
    readonly property var oc: {
        const f = (art, re) => sensoren.filter(s => s.art === art && re.test(s.name)), ram = sensoren.filter(s => s.art === "temp" && /jc42|spd5118/.test(s.chip)).map(s => s.w), nv = (ocw.nv || "").split(",").map(s => s.trim()), takt = (ocw.ram || "").split(" "), v = (re, n) => { const x = f("in", re)[0]; return x ? komma(x.w / 1000, n) + " V" : "–" }
        const t = ram.length ? Math.round(Math.max(...ram) / 1000) : 0, g = nv.length >= 4 ? parseInt(nv[2], 16) : NaN, gb = isNaN(g) ? "–" : g & 0x68 ? "Temperatur" : g & 0x80 ? "Stromversorgung" : g & 4 ? "Powerlimit" : g & 1 ? "Leerlauf" : "keine", vt = Number(nv[3]), farbe = w => w === "Temperatur" || w === "Stromversorgung" ? "#ff5252" : w === "Powerlimit" ? "#ffb300" : "#ffffff"
        const eigene = Array.from(k.ocEigene || []).map(id => { const s = sensoren.find(x => x.id === id); return { t: id.slice(id.indexOf("/") + 1), w: s ? alsText(s) : "–", f: "#ffffff" } })
        const l = kacheln("oc", [["RAM-Takt", takt[0] ? komma(takt[0], 0) + " MT/s" : "–"], ["RAM-Temperatur", t ? t + " °C" : "–", t >= 85 ? "#ff5252" : t >= 70 ? "#ffb300" : "#ffffff"], ["RAM-Spannung", takt[1] ? komma(takt[1], 2) + " V" : "–"], ["Vcore", v(/vcore|cpu core|vddcr_cpu/i, 3)], ["VRAM-Temperatur", vt > 0 ? vt + " °C" : "–", vt >= 105 ? "#ff5252" : vt >= 95 ? "#ffb300" : "#ffffff"], ["GPU-Limit", nv.length >= 4 ? Math.round(nv[0]) + " von " + Math.round(nv[1]) + " W" : "–"], ["CPU gebremst", bremse, farbe(bremse)], ["GPU gebremst", gb, farbe(gb)], ["+12 V", v(/^\+?12 ?v$/i, 2)]])
        if (eigene.length) { if (l.length) l[0].d = l[0].d.concat(eigene); else l.push({ typ: "kacheln", d: eigene }) }
        return { id: "oc", titel: "Übertakten", unter: "Speicher, Spannungen und Grenzen", farbe: einst.farben.oc, warn: false, teile: l }
    }
    // ---- Akku ----
    readonly property var akku: {
        const a = board.akku; if (!a) return null
        const w = bedienung.warnung("akku"), da = t => einst.sicht("akku/" + t), ri = [["Ladung", "%", Math.round(a.ladung), a.ladung / 100, a.ladung <= 15 ? "#ff5252" : a.ladung <= 30 ? "#ffb300" : "#76b900"], a.netz ? ["Stromquelle", "", "Netzteil", 1, "#76b900"] : [a.entlaedt ? "Verbrauch" : "Ladeleistung", "W", komma(a.watt, a.watt < 10 ? 1 : 0), a.watt / 60, "#ffb300"], ["Zustand", "%", a.gesundheit ? Math.round(a.gesundheit) : "–", a.gesundheit / 100, "#ab7df6"]].filter((x, i) => da(["Ladung", "Leistung", "Zustand"][i])).map(x => ({ t: x[0], e: x[1], w: String(x[2]), a: x[3], f: x[4] }))
        return { id: "akku", titel: "Akku", unter: w ? "⚠ " + w.kurz : a.text, farbe: einst.farben.akku, warn: !!w, teile: (ri.length ? [{ typ: "ringe", d: ri }] : []).concat(kacheln("akku", [["Restzeit", a.restzeit], ["Ladezyklen", a.zyklen || "–"], ["Temperatur", a.temp]])) }
    }

    // ---- Eigene Anzeige als Daten; IP-Adressen gehen nie hinaus ----
    function abbild() {
        const hex = c => { const q = Qt.color(c), h = v => Math.round(v * 255).toString(16).padStart(2, "0"); return "#" + h(q.r) + h(q.g) + h(q.b) }, runde = v => v.werte(0).map(x => isNaN(x) ? null : Math.round(x * 10) / 10), l = []
        for (const b of einst.da) {
            if (b === "oc" || b === "akku") { l.push(frei[b]); continue }
            const da = t => einst.sicht(b + "/" + t), f = hex(einst.farben[b]), t = [], ring = x => { const r = x.filter(y => da(y.t)); if (r.length) t.push({ typ: "ringe", d: r }) }, w = bedienung.warnung(b), kurve = (x, y, fa, fb, na, nb, max) => { if (da("Kurve")) t.push({ typ: "kurve", a: runde(x), b: runde(y), fa: fa, fb: fb, na: na, nb: nb, max: max || 100, text: Sprache.t(max > 125000 ? "Spitze " + netz.menge(max) + "/s" : "") }) }
            let titel = Teile.namen[b], unter = ""
            if (b === "cpu") { titel = cpu.name; unter = cpu.kerne + " Kerne, " + cpu.threads + " Threads · Uptime " + cpu.dauer(cpu.betrieb); ring([{ t: "Auslastung", e: "%", w: "" + Math.round(cpu.auslastung), a: cpu.auslastung / 100, f: f }, { t: "Temperatur", e: "°C", w: "" + Math.round(cpu.temperatur), a: cpu.temperatur / 100, f: hex(cpu.tempFarbe) }, { t: "Arbeitsspeicher", e: "%", w: "" + Math.round(cpu.ramAnteil * 100), a: cpu.ramAnteil, f: "#ab7df6" }])
                if (da("Last je Kern") && cpu.last.length) t.push({ typ: "kerne", f: f, d: cpu.last.map(Math.round) }); t.push(...kacheln(b, [["RAM belegt", komma(cpu.ramGenutzt, 1) + " von " + Math.round(cpu.ramGesamt) + " GB"], ["Ausgelagert", komma(cpu.swapGenutzt, 1) + " GB"], ["Verbrauch", cpu.watt], ["Takt", komma(cpu.takt, 1) + " von " + komma(cpu.taktMax, 1) + " GHz"], ["CPU-Lüfter", cpu.luefterCpu]])); kurve(cpu.verlaufLast, cpu.verlaufRam, f, "#ab7df6", "Prozessor", "Arbeitsspeicher") }
            else if (b === "gpu") { titel = gpu.kartenName; unter = "Treiber " + gpu.treiber; ring([{ t: "Auslastung", e: "%", w: "" + Math.round(gpu.auslastung), a: gpu.auslastung / 100, f: "#29b6f6" }, { t: "Temperatur", e: "°C", w: "" + Math.round(gpu.temperatur), a: gpu.temperatur / 95, f: hex(gpu.tempFarbe) }, { t: "Leistung", e: "von " + Math.round(gpu.leistungMax) + " W", w: "" + Math.round(gpu.leistung), a: gpu.leistung / gpu.leistungMax, f: "#ab7df6" }])
                if (da("Grafikspeicher")) t.push({ typ: "balken", d: [{ t: "Grafikspeicher", r: komma(gpu.vramGenutzt, 1) + " von " + Math.round(gpu.vramGesamt) + " GB", a: gpu.vramGenutzt / gpu.vramGesamt, f: f }] }); t.push(...kacheln(b, [["Takt", Math.round(gpu.takt) + " MHz"], ["Speichertakt", Math.round(gpu.speicherTakt) + " MHz"], ["Lüfter", gpu.luefter], ["Max. Takt", Math.round(gpu.taktMax) + " MHz"], ["PCIe", gpu.pcie], ["Leistungsstufe", gpu.stufe]])); kurve(gpu.verlaufLast, gpu.verlaufTemp, "#29b6f6", f, "Auslastung", gpu.intel ? "" : "Temperatur") }
            else if (b === "netz") { unter = netz.geraet ? "Anschluss " + netz.geraet : "Keine Verbindung"; const r = [["Herunterladen", "▼", netz.laden, f], ["Hochladen", "▲", netz.senden, "#ff8a50"]].filter(x => da(x[0])).map(x => ({ t: x[1] + "  " + x[0], w: netz.menge(x[2]) + "/s", u: netz.mbit(x[2]), f: x[3] })); if (r.length) t.push({ typ: "raten", d: r }); t.push(...kacheln(b, [["Verbindung", netz.tempo], ["Router", netz.router], ["Geladen", netz.menge(netz.geladen)], ["Gesendet", netz.menge(netz.gesendet)], ["Internet", netz.internet]])); kurve(netz.verlaufLaden, netz.verlaufSenden, f, "#ff8a50", "", "", Math.max(125000, ...netz.verlaufLaden.werte(0).concat(netz.verlaufSenden.werte(0)).filter(x => !isNaN(x)))) }
            else { unter = board.brett; const p = einst.platten.filter(x => x.gesamt > 0).map(x => { const a = 1 - x.frei / x.gesamt; return { t: x.name, r: board.gb(x.frei) + " frei von " + board.gb(x.gesamt), a: a, u: x.temp, f: a >= 0.95 ? "#ff5252" : a >= 0.85 ? "#ffb300" : f } }); if (p.length) t.push({ typ: "balken", d: p }); t.push(...kacheln(b, [["Lesen", board.rate(board.lesen)], ["Schreiben", board.rate(board.schreiben)], ["SSD", board.ssd], ["Spannungswandler", board.wandler > 0 ? board.wandler + " °C" : "–", hex(board.wandlerFarbe)], ["Mainboard", board.board], ["BIOS-Batterie", board.batterie], ["Gehäuselüfter", board.luefterGehaeuse]])) }
            l.push({ id: b, titel: titel, unter: w ? "⚠ " + w.kurz : unter, farbe: f, warn: !!w, teile: t })
        }
        return { v: 1, rechner: k.rechnername || einst.rechner, system: "Linux", sprache: Sprache.en ? "en" : "de", bits: k.vollBits, an: cpu.betrieb > 0 ? Sprache.t(cpu.dauer(cpu.betrieb)) : "", bereiche: Sprache.alles(l), gross: Sprache.alles(einst.fernAn ? einst.grosse.map(x => einst.gross(x)) : einst.grosseFertig) }
    }

    // ---- Freigeben: fern.py hält die Verbindung nach außen, das Panel liefert ihm alle 2 s den Stand ----
    property string innen: ""; property string fehler: ""; property int lauf: 0; property double gut: 0   // letzte Antwort des eigenen Dienstes
    readonly property bool an: k.fernFrei
    onAnChanged: { if (!an && innen) schick({ ende: true }); innen = ""; fehler = ""; if (an) lauf++ }
    Component.onCompleted: if (an) lauf++
    P5.DataSource { engine: "executable"; connectedSources: root.an && root.lauf ? [root.py + "dienst # " + root.lauf] : []; onNewData: (q, d) => { root.innen = ""; if (!root.an) return; if ((d["stdout"] || "").trim() === "belegt") { if (Date.now() - root.gut > 15000) root.belegt.restart() } else if ((d["exit code"] || 0) > 2) root.fehler = "Für die Freigabe fehlt python3."; neustart.restart() } }
    // Oft ist es nur der eigene Dienst von vor dem Neuladen, der weiterarbeitet; erst melden, wenn keiner antwortet
    readonly property Timer belegt: Timer { interval: 12000; onTriggered: if (root.an && Date.now() - root.gut > 12000) root.fehler = "Port 47800 ist schon belegt." }
    Timer { id: neustart; interval: 20000; onTriggered: if (root.an) root.lauf++ }
    P5.DataSource { id: lies; engine: "executable"; onNewData: (q, d) => { disconnectSource(q); const t = (d["stdout"] || "").trim(); if (q.startsWith("python3")) { if (/^\d{8}$/.test(t)) root.k.fernCode = t } else if (/^[0-9a-f]{48}$/.test(t)) root.innen = t } }
    function schick(j) { const x = new XMLHttpRequest(); x.open("POST", "http://127.0.0.1:47800/stand"); x.setRequestHeader("X-Innen", innen); x.onreadystatechange = () => { if (x.readyState !== 4) return; if (x.status === 403) innen = ""; else if (x.status >= 200 && x.status < 300) { gut = Date.now(); fehler = ""; belegt.stop() } }; x.send(JSON.stringify(j)) }
    Timer { interval: 2000; repeat: true; running: root.an; onTriggered: { if (!/^\d{8}$/.test(root.k.fernCode)) lies.connectSource(root.py + "code"); else if (!root.innen) lies.connectSource("sh -c 'cat \"$XDG_RUNTIME_DIR/systempanel-fern\"'"); else if (root.cpu.ramGenutzt > 0) root.schick({ code: root.k.fernCode, stand: root.abbild() }) } }

    // ---- Einen anderen Rechner zeigen ----
    readonly property string ziel: k.fernZeigen && k.fernAdresse ? k.fernAdresse + "|" + k.fernFremdcode : ""
    property var anfrage: null; property int pause: 0
    onZielChanged: { if (anfrage) { anfrage.onreadystatechange = null; anfrage.abort(); anfrage = null } einst.fern = null; einst.fernStand = ziel ? "Verbindung wird aufgebaut" : ""; einst.fernAn = !!ziel; pause = 0; if (ziel) hole() }
    function hole() {
        const x = new XMLHttpRequest(), z = ziel; anfrage = x; frist.restart(); x.open("GET", "http://" + (k.fernAdresse.includes(":") ? k.fernAdresse : k.fernAdresse + ":47800") + "/werte"); x.setRequestHeader("X-Code", k.fernFremdcode)
        x.onreadystatechange = () => { if (x.readyState === 3 && anfrage === x && x.responseText.length > 2000000) { anfrage = null; frist.stop(); x.abort(); einst.fernStand = "unverständliche Antwort"; return } if (x.readyState !== 4 || z !== root.ziel || anfrage !== x) return; anfrage = null; frist.stop(); let s = ""; if (x.status === 200) { try { const j = JSON.parse(x.responseText); if (!Array.isArray(j.bereiche)) throw 0; j.bereiche = j.bereiche.slice(0, 12); einst.fern = j } catch (e) { s = "unverständliche Antwort" } } else s = x.status === 403 ? "falscher Code" : x.status === 429 ? "zu viele falsche Codes, bitte 10 Minuten warten" : "keine Verbindung"; if (x.status === 403 || x.status === 429) pause = 30; einst.fernStand = s }; x.send()
    }
    Timer { id: frist; interval: 5000; onTriggered: if (root.anfrage) { const x = root.anfrage; root.anfrage = null; x.onreadystatechange = null; x.abort(); root.einst.fernStand = "keine Verbindung" } }
    Timer { interval: 2000; repeat: true; running: !!root.ziel; onTriggered: if (root.pause > 0) root.pause--; else if (!root.anfrage) root.hole() }
}
