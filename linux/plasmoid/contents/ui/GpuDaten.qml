import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors

Item {
    id: root
    property int nummer: 0   // Nummer der Karte im KDE-Systemmonitor

    // Laufend aus dem KDE-Systemmonitor
    readonly property real auslastung: zahl(sAuslastung.value)
    readonly property real temperatur: zahl(sTemperatur.value)
    readonly property real leistung: zahl(sLeistung.value)
    readonly property real takt: zahl(sTakt.value)
    readonly property real speicherTakt: zahl(sSpeicherTakt.value)

    // Alle paar Sekunden von nvidia-smi
    // (Speicher bewusst von hier: der KDE-Sensor meldete bei einer RTX 3060 Ti 16 statt 8 GB)
    property real vramGenutzt: 0
    property real vramGesamt: 8
    property string kartenName: "NVIDIA-Grafikkarte"
    property string treiber: "–"
    property real leistungMax: 200
    property real taktMax: 2100
    property string luefter: "–"
    property string pcie: "–"
    property string stufe: "–"
    property var verlaufLast: []
    property var verlaufTemp: []

    readonly property color tempFarbe: temperatur >= 80 ? "#ff5252" : temperatur >= 68 ? "#ffb300" : "#76b900"

    function zahl(w) { const n = Number(w); return isNaN(n) ? 0 : n }


    Sensors.Sensor { id: sAuslastung; sensorId: "gpu/gpu" + root.nummer + "/usage" }
    Sensors.Sensor { id: sTemperatur; sensorId: "gpu/gpu" + root.nummer + "/temperature" }
    Sensors.Sensor { id: sLeistung; sensorId: "gpu/gpu" + root.nummer + "/power" }
    Sensors.Sensor { id: sTakt; sensorId: "gpu/gpu" + root.nummer + "/coreFrequency" }
    Sensors.Sensor { id: sSpeicherTakt; sensorId: "gpu/gpu" + root.nummer + "/memoryFrequency" }

    P5.DataSource {
        engine: "executable"
        interval: 5000
        connectedSources: ["nvidia-smi --query-gpu=name,driver_version,power.limit,clocks.max.gr,fan.speed,pcie.link.gen.current,pcie.link.width.current,pstate,pcie.link.gen.max,memory.used,memory.total --format=csv,noheader,nounits"]
        onNewData: (quelle, daten) => {
            const f = (daten["stdout"] || "").trim().split("\n")[0].split(",").map(t => t.trim())
            if (f.length < 11) return
            root.kartenName = f[0].replace("NVIDIA ", "")
            root.treiber = f[1]
            root.leistungMax = Number(f[2]) || 200
            root.taktMax = Number(f[3]) || 2100
            root.luefter = Number(f[4]) === 0 ? "steht" : f[4] + " %"
            root.pcie = "Gen " + f[5] + "/" + f[8] + " x" + f[6]
            root.stufe = f[7]
            root.vramGenutzt = Number(f[9]) / 1024
            root.vramGesamt = Number(f[10]) / 1024 || 8
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (root.temperatur <= 0) return
            root.verlaufLast = root.verlaufLast.concat([root.auslastung]).slice(-60)
            root.verlaufTemp = root.verlaufTemp.concat([root.temperatur]).slice(-60)
        }
    }
}
