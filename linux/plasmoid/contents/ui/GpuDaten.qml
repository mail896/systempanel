import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors

Item {
    id: root
    property int nummer: 0   // Nummer der Karte im KDE-Systemmonitor

    // Laufend aus dem KDE-Systemmonitor
    readonly property real auslastung: intel ? intelLast : zahl(sAuslastung.value)
    readonly property real temperatur: zahl(sTemperatur.value)
    readonly property real leistung: zahl(sLeistung.value)
    readonly property real takt: intel ? intelTakt : zahl(sTakt.value)
    property bool intel: false; property bool nvidia: false; property real intelLast: 0; property real intelTakt: 0; property real rc6: -1; property real rc6Zeit: 0
    readonly property real speicherTakt: zahl(sSpeicherTakt.value)

    // Alle paar Sekunden von nvidia-smi
    // (Speicher bewusst von hier: der KDE-Sensor meldete bei einer RTX 3060 Ti 16 statt 8 GB)
    property real vramGenutzt: 0
    property real vramGesamt: 8
    property string kartenName: "NVIDIA-Grafikkarte"
    property string treiber: "–"
    property real leistungMax: 200
    property real taktMax: 2100
    property string prozent: "–"; property int dreh: -1
    readonly property string luefter: dreh >= 0 ? dreh + " U/min" : prozent
    property string pcie: "–"
    property string stufe: "–"
    readonly property Verlauf verlaufLast: Verlauf {}
    readonly property Verlauf verlaufTemp: Verlauf {}

    property int grenze: 88
    readonly property color tempFarbe: temperatur >= grenze ? "#ff5252" : temperatur >= grenze - 12 ? "#ffb300" : "#76b900"

    function zahl(w) { const n = Number(w); return isNaN(n) ? 0 : n }


    Sensors.Sensor { id: sAuslastung; sensorId: "gpu/gpu" + root.nummer + "/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sTemperatur; sensorId: "gpu/gpu" + root.nummer + "/temperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sLeistung; sensorId: "gpu/gpu" + root.nummer + "/power"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sTakt; sensorId: "gpu/gpu" + root.nummer + "/coreFrequency"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sSpeicherTakt; sensorId: "gpu/gpu" + root.nummer + "/memoryFrequency"; updateRateLimit: 2000 }

    P5.DataSource {
        engine: "executable"
        interval: 5000
        connectedSources: ["nvidia-smi --query-gpu=name,driver_version,power.limit,clocks.max.gr,fan.speed,pcie.link.gen.current,pcie.link.width.current,pstate,pcie.link.gen.max,memory.used,memory.total --format=csv,noheader,nounits"]
        onNewData: (quelle, daten) => {
            const f = (daten["stdout"] || "").trim().split("\n")[0].split(",").map(t => t.trim())
            if (f.length < 11) return
            root.nvidia = true; root.intel = false
            root.kartenName = f[0].replace("NVIDIA ", "")
            root.treiber = f[1]
            root.leistungMax = Number(f[2]) || 200
            root.taktMax = Number(f[3]) || 2100
            root.prozent = isNaN(Number(f[4])) ? "–" : f[4] + " %"
            root.pcie = "Gen " + f[5] + "/" + f[8] + " x" + f[6]
            root.stufe = f[7]
            root.vramGenutzt = Number(f[9]) / 1024
            root.vramGesamt = Number(f[10]) / 1024 || 8
        }
    }

    // Drehzahl direkt vom Treiber, nvidia-smi kennt nur Prozent
    P5.DataSource { engine: "executable"; interval: 5000; connectedSources: root.nvidia ? ["python3 '" + Qt.resolvedUrl("../code/nvluefter.py").toString().replace("file://", "") + "'"] : []
        onNewData: (quelle, daten) => { const t = (daten["stdout"] || "").trim(); root.dreh = t === "" ? -1 : root.zahl(t) } }

    // Ohne NVIDIA: Intel-Grafik im Prozessor
    P5.DataSource { engine: "executable"; interval: 3000; connectedSources: root.nvidia ? [] : [root.skript + "intel"]
        onNewData: (quelle, daten) => {
            const w = {}; for (const z of (daten["stdout"] || "").split("\n")) { const i = z.indexOf("="); if (i > 0) w[z.slice(0, i)] = z.slice(i + 1).trim() }
            if (!w.max || root.nvidia) return
            root.intel = true; root.kartenName = "Intel " + (w.name || "Grafik").replace(/^Intel\s+/, ""); root.treiber = w.treiber || "–"; root.taktMax = Number(w.max); root.intelTakt = root.zahl(w.takt)
            const dt = (Number(w.zeit) - root.rc6Zeit) * 1000, r = Number(w.rc6); if (w.rc6 && root.rc6 >= 0 && dt > 0 && dt < 30000) root.intelLast = Math.max(0, Math.min(100, 100 - (r - root.rc6) / dt * 100)); root.rc6 = w.rc6 ? r : -1; root.rc6Zeit = Number(w.zeit)
        } }
    readonly property string skript: "sh '" + Qt.resolvedUrl("../code/board.sh").toString().replace("file://", "") + "' "
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (root.temperatur <= 0 && !root.intel) return
            root.verlaufLast.neu(root.auslastung)
            root.verlaufTemp.neu(root.temperatur)
        }
    }
}
