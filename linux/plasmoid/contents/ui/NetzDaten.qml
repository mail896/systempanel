import QtQuick
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors

Item {
    id: root
    property bool verbergen: false   // Adresse nicht anzeigen, z. B. für Bildschirmfotos
    property string geraet: ""
    property string adresse: "–"
    readonly property string ip: verbergen ? "verborgen" : adresse
    property string tempo: "–"
    property string router: "–"
    property string internet: "–"
    readonly property real laden: zahl(sLaden.value)
    readonly property real senden: zahl(sSenden.value)
    readonly property real geladen: zahl(sGeladen.value)
    readonly property real gesendet: zahl(sGesendet.value)
    readonly property Verlauf verlaufLaden: Verlauf { spitzen: true }
    readonly property Verlauf verlaufSenden: Verlauf { spitzen: true }

    function zahl(w) { const n = Number(w); return isNaN(n) ? 0 : n }
    function menge(b) {
        const e = ["B", "KB", "MB", "GB", "TB"]; let i = 0
        while (b >= 1000 && i < 4) { b /= 1000; i++ }
        return b.toLocaleString(Qt.locale("de_DE"), "f", i < 2 || b >= 100 ? 0 : 1) + " " + e[i]
    }
    function mbit(b) { const m = b * 8 / 1000000; return m.toLocaleString(Qt.locale("de_DE"), "f", m < 10 ? 1 : 0) + " Mbit/s" }

    Sensors.Sensor { id: sLaden; sensorId: root.geraet ? "network/" + root.geraet + "/download" : ""; updateRateLimit: 2000 }
    Sensors.Sensor { id: sSenden; sensorId: root.geraet ? "network/" + root.geraet + "/upload" : ""; updateRateLimit: 2000 }
    Sensors.Sensor { id: sGeladen; sensorId: root.geraet ? "network/" + root.geraet + "/totalDownload" : ""; updateRateLimit: 2000 }
    Sensors.Sensor { id: sGesendet; sensorId: root.geraet ? "network/" + root.geraet + "/totalUpload" : ""; updateRateLimit: 2000 }

    // Gerät, Adresse, Tempo und Antwortzeiten: Router alle 15 s, Internet mit je einem Ping an 9.9.9.9
    P5.DataSource {
        engine: "executable"
        interval: 15000
        connectedSources: ["sh -c 'set -- $(ip -4 route get 9.9.9.9 2>/dev/null | head -1); while [ $# -gt 1 ]; do case $1 in via) g=$2;; dev) d=$2;; src) s=$2;; esac; shift; done; p() { ping -n -c1 -W2 $1 2>/dev/null | sed -n \"s/.*time=\\([0-9.]*\\).*/\\1/p\"; }; echo \"$d|$s|$(cat /sys/class/net/$d/speed 2>/dev/null)|$(p $g)|$(p 9.9.9.9)\"'"]
        onNewData: (quelle, daten) => {
            const f = (daten["stdout"] || "").trim().split("|")
            if (f.length < 5) return
            const ms = w => w === "" ? "keine Antwort" : Number(w).toLocaleString(Qt.locale("de_DE"), "f", Number(w) < 10 ? 1 : 0) + " ms"
            root.geraet = f[0]; root.adresse = f[1] || "getrennt"
            const t = Number(f[2]); root.tempo = t > 0 ? (t >= 1000 ? (t / 1000).toLocaleString(Qt.locale("de_DE"), "f", t % 1000 ? 1 : 0) + " Gbit/s" : t + " Mbit/s") : "–"
            root.router = ms(f[3]); root.internet = ms(f[4])
        }
    }
    Timer {
        interval: 2000; running: true; repeat: true
        onTriggered: {
            root.verlaufLaden.neu(root.laden)
            root.verlaufSenden.neu(root.senden)
        }
    }
}
