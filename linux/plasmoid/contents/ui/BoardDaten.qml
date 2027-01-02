import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors

Item {
    id: root
    readonly property real lesen: zahl(sLesen.value)
    readonly property real schreiben: zahl(sSchreiben.value)
    property var laufwerke: []
    property string brett: "Mainboard"
    property real wandler: 0
    property string board: "–"
    property string batterie: "–"
    property string ssd: "–"
    property var akku: null        // nur bei Notebooks
    property real strom: 0
    property bool chip: false; property bool gelesen: false
    property string watt: "–"
    property string luefterCpu: "–"
    property string luefterGehaeuse: "–"
    property int grenze: 110
    readonly property color wandlerFarbe: wandler >= grenze ? "#ff5252" : wandler >= grenze - 15 ? "#ffb300" : "white"
    readonly property string skript: "sh '" + Qt.resolvedUrl("../code/board.sh").toString().replace("file://", "") + "' "

    function zahl(w) { const n = Number(w); return isNaN(n) ? 0 : n }
    function gb(b) { return Math.round(b / 1e9).toLocaleString(Qt.locale("de_DE"), "f", 0) + " GB" }
    function rate(b) { return b < 50000 ? "0 MB/s" : (b / 1e6).toLocaleString(Qt.locale("de_DE"), "f", b < 1e7 ? 1 : 0) + " MB/s" }
    function grad(w) { return w ? Math.round(Number(w) / 1000) + " °C" : "–" }
    function drehzahl(w) { return !w ? "–" : Number(w) + " U/min" }

    Sensors.Sensor { id: sLesen; sensorId: "disk/all/read"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sSchreiben; sensorId: "disk/all/write"; updateRateLimit: 2000 }

    // Mainboard, Lüfter und Verbrauch: siehe contents/code/board.sh
    P5.DataSource {
        engine: "executable"
        interval: 3000
        connectedSources: [root.skript + "werte"]
        onNewData: (quelle, daten) => {
            const w = {}
            for (const z of (daten["stdout"] || "").split("\n")) { const i = z.indexOf("="); if (i > 0) w[z.slice(0, i)] = z.slice(i + 1).trim() }
            root.brett = w.board || "Mainboard"; root.ssd = root.grad(w.ssd); root.watt = w.watt ? w.watt + " W" : "–"
            root.luefterCpu = root.drehzahl(w.luefter_cpu); root.luefterGehaeuse = root.drehzahl(w.luefter_gehaeuse)
            root.chip = w.platine !== undefined; root.gelesen = true
            if (w.akku) {
                const f = w.akku.split("|"), n = f.map(Number), i = Math.abs(n[4]), ent = f[0] === "Discharging", la = f[0] === "Charging"   // mAh und mA oder mWh und mW: die Restzeit rechnet sich gleich
                root.strom = root.akku && root.akku.status === f[0] && root.strom > 0 ? root.strom * 0.85 + i * 0.15 : i
                const h = root.strom < 20000 ? 0 : ent ? n[1] / root.strom : la ? (n[2] - n[1]) / root.strom : 0
                const watt = f[8] === "charge" ? i * n[5] / 1e12 : i / 1e6
                root.akku = { status: f[0], entlaedt: ent, netz: !ent && watt < 0.5,   // weder laden noch entladen: der Strom kommt aus dem Netzteil
                    ladung: n[2] > 0 ? Math.min(100, n[1] / n[2] * 100) : 0, gesundheit: n[3] > 0 ? Math.min(100, n[2] / n[3] * 100) : 0, watt: watt, zyklen: n[6], temp: f[7] ? root.grad(f[7]) : "–",
                    text: Sprache.L({ Charging: "lädt", Discharging: "Akkubetrieb", Full: "voll, am Netzteil", "Not charging": "am Netzteil, lädt nicht" }[f[0]] || "am Netzteil", restzeit: h > 0 && h < 48 ? Math.floor(h) + " h " + Math.floor(h % 1 * 60) + " min" : "–") }
            } else root.akku = null
            root.wandler = Math.round(root.zahl(w.wandler) / 1000)
            root.board = w.platine ? w.platine.split(/\s+/).map(t => Math.round(Number(t) / 1000)).join(" / ") + " °C" : "–"
            root.batterie = w.batterie ? (Number(w.batterie) / 1000).toLocaleString(Qt.locale("de_DE"), "f", 2) + " V" : "–"
        }
    }
    P5.DataSource {
        engine: "executable"
        interval: 20000
        connectedSources: [root.skript + "laufwerke"]
        onNewData: (quelle, daten) => {
            const l = (daten["stdout"] || "").split("\n").filter(z => z.startsWith("laufwerk=")).map(z => z.slice(9).split("\t"))
            root.laufwerke = l.map(f => ({ name: f[0].charAt(0).toUpperCase() + f[0].slice(1), gesamt: Number(f[1]), frei: Number(f[2]), temp: f[3] ? root.grad(f[3]) : "", pfad: f[4] || "/" }))
        }
    }
}
