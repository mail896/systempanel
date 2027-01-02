import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors
import QtQml

Item {
    id: root
    readonly property real gib: 1073741824
    readonly property real auslastung: zahl(sLast.value)
    readonly property real temperatur: zahl(sTemp.value)
    readonly property real takt: zahl(sTakt.value) / 1000
    readonly property real ramGenutzt: zahl(sRam.value) / gib
    readonly property real ramGesamt: Math.max(zahl(sRamGesamt.value) / gib, 0.001)
    readonly property real ramAnteil: ramGenutzt / ramGesamt
    readonly property real zwischenspeicher: zahl(sCache.value) / gib
    readonly property real swapGenutzt: zahl(sSwap.value) / gib
    readonly property int threads: Math.max(1, zahl(sThreads.value))
    readonly property real betrieb: zahl(sBetrieb.value)

    property string name: "Prozessor"
    property bool kerneLesen: false   // Last je Kern für die Fernanzeige
    property var last: []
    Instantiator { id: kernSensoren; model: root.kerneLesen ? root.threads : 0; Sensors.Sensor { required property int index; sensorId: "cpu/cpu" + index + "/usage"; updateRateLimit: 2000 } }
    property int kerne: 0
    property real taktMax: 0
    property bool schnellster: false     // Takt des schnellsten Kerns statt Durchschnitt
    property string watt: "–"
    property string luefterCpu: "–"
    property string luefterGehaeuse: "–"
    readonly property Verlauf verlaufLast: Verlauf {}
    readonly property Verlauf verlaufRam: Verlauf {}
    property int grenze: 97
    readonly property color tempFarbe: temperatur >= grenze ? "#ff5252" : temperatur >= grenze - 12 ? "#ffb300" : "#76b900"

    function zahl(w) { const n = Number(w); return isNaN(n) ? 0 : n }
    function komma(w, stellen) { return Number(w).toLocaleString(Qt.locale("de_DE"), "f", stellen) }
    function dauer(s) { const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return h >= 24 ? Math.floor(h / 24) + " T " + h % 24 + " h" : h + " h " + m + " min" }


    Sensors.Sensor { id: sLast; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sTemp; sensorId: "cpu/all/maximumTemperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sTakt; sensorId: root.schnellster ? "cpu/all/maximumFrequency" : "cpu/all/averageFrequency"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sThreads; sensorId: "cpu/all/coreCount"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sRam; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sRamGesamt; sensorId: "memory/physical/total"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sCache; sensorId: "memory/physical/cache"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sSwap; sensorId: "memory/swap/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sBetrieb; sensorId: "os/system/uptime"; updateRateLimit: 2000 }

    // Name, Kernzahl und Höchsttakt ändern sich nicht: einmal lesen
    P5.DataSource {
        id: fest
        engine: "executable"
        connectedSources: ["sh -c \"grep -m1 'model name' /proc/cpuinfo | cut -d: -f2; grep -m1 'cpu cores' /proc/cpuinfo | cut -d: -f2; cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq\""]
        onNewData: (quelle, daten) => {
            const z = (daten["stdout"] || "").trim().split("\n")
            fest.disconnectSource(quelle)
            if (z.length < 3) return
            root.name = z[0].replace(/\(R\)|\(TM\)|CPU|Processor|\d+th Gen|@.*/g, "").replace(/\s+/g, " ").trim()
            root.kerne = Number(z[1]); root.taktMax = Number(z[2]) / 1000000
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (root.ramGenutzt <= 0) return
            root.verlaufLast.neu(root.auslastung)
            if (root.kerneLesen) { const l = []; for (let i = 0; i < kernSensoren.count; i++) l.push(Math.min(100, root.zahl(kernSensoren.objectAt(i)?.value))); root.last = l }
            root.verlaufRam.neu(root.ramAnteil * 100)
        }
    }
}
