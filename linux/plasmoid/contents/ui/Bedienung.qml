import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.notification

// Kleinste und größte Werte, Warnungen, Texte zum Draufzeigen und Doppelklick-Ziele
Item {
    id: root
    property var cpu
    property var gpu
    property var netz
    property var board
    property bool melden: true
    property var einst
    property var extrem: ({})
    property var aktiv: ({})          // laufende Warnungen je Kennung
    property string messen: ""        // "cpu" oder "gpu", solange der Zeiger darauf steht
    property var programme: null
    property int takt: 0              // zählt je Messung, damit ein offener Hinweis mitläuft
    readonly property string skript: "sh '" + Qt.resolvedUrl("../code/board.sh").toString().replace("file://", "") + "' "
    readonly property var ziele: ({ oc: ["Systeminformationen", "kstart kinfocenter"], akku: ["Energieeinstellungen", "kstart systemsettings kcm_powerdevilprofilesconfig"], cpu: ["Systemmonitor", "kstart plasma-systemmonitor"], gpu: ["NVIDIA-Einstellungen", "if command -v nvidia-settings; then kstart nvidia-settings; else kstart systemsettings kcm_kscreen; fi"],
        netz: ["Netzwerkeinstellungen", "kstart systemsettings kcm_networkmanagement"], board: ["Systeminformationen", "kstart kinfocenter"] })

    function komma(v, n) { return Number(v).toLocaleString(Qt.locale("de_DE"), "f", n) }
    function zahl(s) { return parseFloat(String(s).replace(/[^0-9.,]/g, "").replace(/\.(?=\d{3})/g, "").replace(",", ".")) }
    function warnung(ber) { return Object.values(aktiv).filter(w => w.ber === ber).sort((a, b) => a.id < b.id ? -1 : 1)[0] || null }

    // ---- Kleinster und größter Wert ----
    function merke() {
        const e = extrem, a = (k, v, text) => { if (v === undefined || v === null || isNaN(v)) return; const x = e[k]; e[k] = { min: x ? Math.min(x.min, v) : v, max: x ? Math.max(x.max, v) : v, text: text } }
        const pz = v => komma(v, 0) + " %", c = v => komma(v, 0) + " °C", gb = v => komma(v, 1) + " GB", mhz = v => komma(v, 0) + " MHz", w = v => komma(v, 0) + " W", u = v => komma(v, 0) + " U/min", ms = v => komma(v, v < 10 ? 1 : 0) + " ms", ra = v => netz.menge(v) + "/s", ab = v => v > 0 ? v : NaN
        a("cpu/Auslastung", cpu.auslastung, pz); a("cpu/Temperatur", ab(cpu.temperatur), c); a("cpu/Arbeitsspeicher", cpu.ramAnteil * 100, pz); a("cpu/RAM belegt", ab(cpu.ramGenutzt), gb); a("cpu/Ausgelagert", cpu.swapGenutzt, gb)
        a("cpu/Verbrauch", zahl(cpu.watt), w); a("cpu/Takt", ab(cpu.takt), v => komma(v, 1) + " GHz"); a("cpu/CPU-Lüfter", zahl(cpu.luefterCpu), u); a("board/Gehäuselüfter", zahl(cpu.luefterGehaeuse), u)
        if (gpu.temperatur > 0) { a("gpu/Auslastung", gpu.auslastung, pz); a("gpu/Temperatur", gpu.temperatur, c); a("gpu/Leistung", gpu.leistung, w); a("gpu/Takt", gpu.takt, mhz); a("gpu/Speichertakt", gpu.speicherTakt, mhz); a("gpu/Lüfter", zahl(gpu.luefter), v => gpu.dreh >= 0 ? u(v) : pz(v)); a("gpu/Grafikspeicher", ab(gpu.vramGenutzt), gb) }
        a("netz/Herunterladen", netz.laden, ra); a("netz/Hochladen", netz.senden, ra); a("netz/Router", zahl(netz.router), ms); a("netz/Internet", zahl(netz.internet), ms)
        a("board/Lesen", board.lesen, board.rate); a("board/Schreiben", board.schreiben, board.rate); a("board/SSD", zahl(board.ssd), c); a("board/Spannungswandler", ab(board.wandler), c); a("board/BIOS-Batterie", zahl(board.batterie), v => komma(v, 2) + " V")
        if (board.board !== "–") a("board/Mainboard", Math.max(...board.board.replace(" °C", "").split(" / ").map(Number)), c)
        for (const l of board.laufwerke) if (l.temp) a("board/Platz:" + l.pfad, zahl(l.temp), c)
    }
    function grossWert(id) {
        const z = zahl, q = { cpu: cpu, gpu: gpu }[id.split("/")[0]]
        switch (id) {
        case "cpu/Temperatur": case "gpu/Temperatur": return [q.temperatur > 0 ? q.temperatur : NaN, 0]
        case "cpu/Auslastung": case "gpu/Auslastung": return [q.auslastung, 0]
        case "cpu/Arbeitsspeicher": return [cpu.ramAnteil * 100, 0]
        case "cpu/Verbrauch": return [z(cpu.watt), 0]
        case "cpu/Takt": return [cpu.takt, 1]
        case "cpu/CPU-Lüfter": return [z(cpu.luefterCpu), 0]
        case "board/Gehäuselüfter": return [z(cpu.luefterGehaeuse), 0]
        case "gpu/Lüfter": return [z(gpu.luefter), 0]
        case "gpu/Leistung": return [gpu.leistung, 0]
        case "gpu/Grafikspeicher": return [gpu.vramGenutzt, 1]
        case "gpu/Takt": return [gpu.takt, 0]
        case "netz/Herunterladen": return [netz.laden * 8 / 1e6, netz.laden < 1.25e6 ? 1 : 0]
        case "netz/Hochladen": return [netz.senden * 8 / 1e6, netz.senden < 1.25e6 ? 1 : 0]
        case "netz/Antwortzeit": return [z(netz.internet), 0]
        case "board/Spannungswandler": return [board.wandler > 0 ? board.wandler : NaN, 0]
        case "board/SSD": return [z(board.ssd), 0]
        case "akku/Ladung": return [board.akku ? board.akku.ladung : NaN, 0]
        case "akku/Leistung": return [board.akku ? board.akku.watt : NaN, 1]
        }
        return [NaN, 0]
    }
    function nullen() { extrem = {} }

    // ---- Warnungen: erst nach mehreren Messungen (je 2 s), danach höchstens alle 30 Minuten eine Meldung ----
    property var da: ({}); property var aus: ({}); property var gemeldet: ({}); property int runden: 0
    function zustaende() {
        const l = [], a = (id, ber, kurz, text, noetig) => l.push({ id: id, ber: ber, kurz: kurz, text: text, noetig: noetig }), ct = Math.round(cpu.temperatur), gt = Math.round(gpu.temperatur)
        if (ct >= einst.k.warnCpu) a("cpu", "cpu", "Zu heiß: " + ct + " °C", "Der Prozessor ist seit mindestens 30 Sekunden " + ct + " °C heiß.", 15)
        if (zahl(cpu.luefterCpu) === 0 && ct >= (board.akku ? 92 : 80)) a("luefter", "cpu", "CPU-Lüfter steht bei " + ct + " °C", "Der CPU-Lüfter steht, obwohl der Prozessor " + ct + " °C heiß ist.", 30)
        if (gt >= einst.k.warnGpu) a("gpu", "gpu", "Zu heiß: " + gt + " °C", "Die Grafikkarte ist seit mindestens 30 Sekunden " + gt + " °C heiß.", 15)
        if (zahl(gpu.luefter) === 0 && gt >= 80) a("gpuluefter", "gpu", "Lüfter steht bei " + gt + " °C", "Der Lüfter der Grafikkarte steht, obwohl sie " + gt + " °C heiß ist.", 30)
        if (board.wandler >= einst.k.warnVrm) a("vrm", "board", "Spannungswandler: " + board.wandler + " °C", "Die Spannungswandler sind seit mindestens 30 Sekunden " + board.wandler + " °C heiß.", 15)
        if (board.akku && board.akku.entlaedt && board.akku.ladung <= einst.k.warnAkku) a("akku", "akku", "Akku fast leer", "Der Akku hat nur noch " + Math.round(board.akku.ladung) + " %.", 1)
        for (const p of einst.platten) {
            if (p.gesamt > 0 && 1 - p.frei / p.gesamt >= einst.k.warnVoll / 100) a("voll" + p.pfad, "board", p.name + " ist fast voll", "Auf " + p.name + " sind nur noch " + netz.menge(p.frei) + " frei.", 1)
            if (p.temp && zahl(p.temp) >= einst.k.warnSsd) a("ssd" + p.pfad, "board", p.name + " ist zu heiß: " + p.temp, p.name + " ist " + p.temp + " heiß.", 15)
        }
        return l
    }
    function pruefe(l, jetzt) {   // liefert, was jetzt gemeldet werden soll
        const neu = [], an = Object.assign({}, aktiv); if (board.laufwerke.length) runden++
        for (const w of l) {
            da[w.id] = (da[w.id] || 0) + 1; aus[w.id] = 0; if (da[w.id] < w.noetig) continue
            const frisch = !an[w.id]; an[w.id] = w; if (!frisch) continue
            if (w.id.startsWith("voll") && runden <= 5) { gemeldet[w.id] = Infinity; continue }   // schon beim Start voll: nur Farbe
            if (gemeldet[w.id] === undefined || jetzt - gemeldet[w.id] > 1800) { neu.push(w); gemeldet[w.id] = jetzt }
        }
        for (const id of Object.keys(da)) if (!l.some(w => w.id === id) && ++aus[id] >= 5) { delete da[id]; delete aus[id]; delete an[id]; if (gemeldet[id] === Infinity) delete gemeldet[id] }
        aktiv = an; return neu
    }
    Component { id: vorlage; Notification { componentName: "plasma_workspace"; eventId: "notification"; iconName: "dialog-warning"; autoDelete: true } }
    function melde(w) { vorlage.createObject(root, { title: Sprache.t(w.kurz), text: Sprache.t(w.text) }).sendEvent() }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: { if (root.cpu.ramGenutzt <= 0) return; root.merke(); root.einst.merke(); root.takt++; for (const w of root.pruefe(root.zustaende(), Date.now() / 1000)) if (root.melden) root.melde(w) } }

    // ---- Die drei Programme mit der höchsten Last, nur solange der Zeiger darauf steht ----
    onMessenChanged: programme = null
    P5.DataSource { engine: "executable"; interval: 3000; connectedSources: root.messen ? [root.skript + "programme-" + root.messen] : []
        onNewData: (quelle, daten) => { if (root.messen && quelle.endsWith(root.messen)) root.programme = (daten["stdout"] || "").trim().split("\n").filter(s => s).map(s => { const f = s.split("\t"); return f[1] + "  " + root.komma(f[0], f[0] < 10 ? 1 : 0) + " %" }) } }

    // ---- Doppelklick ----
    P5.DataSource { id: start; engine: "executable"; onNewData: quelle => disconnectSource(quelle) }
    function zielName(zone) { const l = laufwerk(zone); return l ? l.name + " in Dolphin" : ziele[zone.split("/")[0]][0] }
    function laufwerk(zone) { return zone.startsWith("board/Platz:") ? board.laufwerke.find(l => l.pfad === zone.slice(12)) : undefined }
    function oeffne(zone) { const l = laufwerk(zone); if (l) { const p = "'" + l.pfad.replace(/'/g, "'\\''") + "'"; start.connectSource("if command -v dolphin; then kstart dolphin " + p + "; else xdg-open " + p + "; fi") } else start.connectSource("sh -c '" + ziele[zone.split("/")[0]][1] + "'") }

    // ---- Text zum Draufzeigen: erste Zeile ist die Überschrift ----
    function hinweis(zone) {
        const i = zone.indexOf("/"), ber = zone.slice(0, i), name = zone.slice(i + 1), l = laufwerk(zone)
        if (name === "Kurve") return ["Verlauf", "Klick wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden"]
        const t = [l ? l.name : name === "Bereich" ? { cpu: "Prozessor", gpu: "Grafikkarte", netz: "Netzwerk", board: "Laufwerke und Mainboard", oc: "Übertakten", akku: "Akku" }[ber] : name]
        if (mitProgrammen(zone)) { if (!programme) t.push("Programme werden gemessen"); else if (!programme.length) t.push("Kein Programm braucht gerade nennenswert Leistung"); else t.push(...programme) }
        const w = warnung(ber), e = extrem[zone]; if (name === "Bereich" && w) t.push(w.text)
        if (e) { const a = e.text(e.min), b = e.text(e.max); t.push(a === b ? "Seit dem Start unverändert: " + a : "Seit dem Start: " + a + " bis " + b) }
        const f = fehlt(zone, l); if (f) t.push(f)
        t.push("Doppelklick öffnet: " + zielName(zone)); return t
    }
    function mitProgrammen(zone) { return /^(cpu|gpu)\/(Bereich|Auslastung)$/.test(zone) }
    // Warum steht hier ein Strich, und was hilft dagegen
    function fehlt(zone, l) {
        const chip = "Der Kernel kennt den Sensorchip dieses Mainboards nicht, oder sein Modul ist nicht geladen (sensors-detect hilft)."
        if (l) return l.temp ? "" : "Keine Temperatur. SATA-Platten brauchen das Kernelmodul drivetemp."
        if (zone.startsWith("gpu/") && gpu.intel) return ""
        if (zone.startsWith("gpu/") && gpu.treiber === "–") return "nvidia-smi antwortet nicht. Vollständig sind die Werte nur bei NVIDIA."
        switch (zone) {
        case "oc/RAM-Takt": case "oc/RAM-Spannung": return "Takt und Spannung kennt nur der Zusatzdienst: ./installieren.sh --mit-verbrauch (braucht dmidecode)."
        case "oc/RAM-Temperatur": return "Kommt vom Kernelmodul spd5118 (DDR5) oder jc42. Die meisten DDR4-Riegel haben keinen Fühler."
        case "oc/VRAM-Temperatur": return "Nur manche Grafikkarten melden das."
        case "oc/Vcore": case "oc/+12 V": return "Steht hier ein Strich, nennt der Sensorchip keine Namen. Unter „Eigene Werte“ lässt sich jeder Sensor wählen."
        case "cpu/Verbrauch": return cpu.watt === "–" ? "Dafür braucht es den Zusatzdienst: ./installieren.sh --mit-verbrauch" : ""
        case "cpu/CPU-Lüfter": return cpu.luefterCpu === "–" ? chip : ""
        case "board/Gehäuselüfter": return cpu.luefterGehaeuse === "–" ? chip : ""
        case "board/Spannungswandler": return board.wandler <= 0 ? chip : ""
        case "board/Mainboard": return board.board === "–" ? chip : ""
        case "board/BIOS-Batterie": return board.batterie === "–" ? chip : ""
        case "board/SSD": return board.ssd === "–" ? "Keine Temperatur. SATA-Platten brauchen das Kernelmodul drivetemp." : ""
        case "netz/IP-Adresse": case "netz/Router": return netz.geraet ? "" : "Es besteht keine Netzwerkverbindung."
        case "netz/Verbindung": return netz.tempo === "–" ? "WLAN und VPN melden hier kein festes Tempo." : ""
        }
        return ""
    }

    // ---- Zwischenablage ----
    TextEdit { id: ablage; visible: false }
    function kopiere(s) { ablage.text = s; ablage.selectAll(); ablage.copy() }
}
