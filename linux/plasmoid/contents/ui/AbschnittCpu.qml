import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    spacing: 9 * ab.u

    RowLayout {
        Layout.fillWidth: true
        spacing: 10 * ab.u
        Rectangle { width: 5 * ab.u; height: 34 * ab.u; radius: width / 2; color: "#29b6f6" }
        Column {
            Layout.fillWidth: true
            Text { width: parent.width; elide: Text.ElideRight; text: ab.daten.name; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: ab.daten.kerne + " Kerne, " + ab.daten.threads + " Threads · an seit " + ab.daten.dauer(ab.daten.betrieb); color: "#93a0ad"; font.pixelSize: 12 * ab.u }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14 * ab.u
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Auslastung"; einheit: "%"; farbe: "#29b6f6"; wert: Math.round(ab.daten.auslastung); anteil: ab.daten.auslastung / 100 }
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Temperatur"; einheit: "°C"; farbe: ab.daten.tempFarbe; wert: Math.round(ab.daten.temperatur); anteil: ab.daten.temperatur / 100 }
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Arbeitsspeicher"; einheit: "%"; farbe: "#ab7df6"; wert: Math.round(ab.daten.ramAnteil * 100); anteil: ab.daten.ramAnteil }
    }

    Column {
        Layout.fillWidth: true
        spacing: 5 * ab.u
        Row {
            id: balken
            width: parent.width; height: 28 * ab.u; spacing: Math.min(5 * ab.u, width / ab.daten.threads * 0.25)
            Repeater {
                model: ab.daten.threads
                Rectangle {
                    id: saeule
                    required property int index
                    readonly property real wert: Math.min(100, ab.daten.zahl(kern.value))
                    width: (balken.width - (ab.daten.threads - 1) * balken.spacing) / ab.daten.threads
                    height: balken.height; radius: Math.min(3 * ab.u, width / 2); color: Qt.rgba(1, 1, 1, 0.08)
                    Sensors.Sensor { id: kern; sensorId: "cpu/cpu" + saeule.index + "/usage" }
                    Rectangle {
                        anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius
                        height: Math.max(3 * ab.u, parent.height * saeule.wert / 100)
                        color: saeule.wert >= 90 ? "#ff5252" : saeule.wert >= 60 ? "#ffb300" : "#29b6f6"
                        Behavior on height { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { u: ab.u; titel: "RAM belegt"; wert: ab.daten.komma(ab.daten.ramGenutzt, 1) + " von " + Math.round(ab.daten.ramGesamt) + " GB" }
        Kachel { u: ab.u; titel: "Ausgelagert"; wert: ab.daten.komma(ab.daten.swapGenutzt, 1) + " GB" }
        Kachel { u: ab.u; titel: "Verbrauch"; wert: ab.daten.watt }
        Kachel { u: ab.u; titel: "Takt"; wert: ab.daten.komma(ab.daten.takt, 1) + " von " + ab.daten.komma(ab.daten.taktMax, 1) + " GHz" }
        Kachel { u: ab.u; titel: "CPU-Lüfter"; wert: ab.daten.luefterCpu }
        Kachel { u: ab.u; titel: "Gehäuselüfter"; wert: ab.daten.luefterGehaeuse }
    }

    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 40 * ab.u; Layout.preferredHeight: 60 * ab.u
        Canvas {
            id: bild
            anchors.fill: parent; anchors.topMargin: 16 * ab.u
            readonly property var a: ab.daten.verlaufLast
            readonly property var b: ab.daten.verlaufRam
            onAChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"); c.reset()
                const linie = (w, farbe, fuell) => {
                    if (w.length < 2) return
                    const x = i => width - (w.length - 1 - i) * width / 59, y = v => height - 1.5 - Math.min(100, v) / 100 * (height - 3)
                    c.beginPath(); w.forEach((v, i) => i ? c.lineTo(x(i), y(v)) : c.moveTo(x(i), y(v)))
                    c.strokeStyle = farbe; c.lineWidth = 1.8 * ab.u; c.lineJoin = "round"; c.stroke()
                    if (fuell) { c.lineTo(width, height); c.lineTo(x(0), height); c.closePath(); c.fillStyle = fuell; c.fill() }
                }
                c.strokeStyle = "rgba(255,255,255,0.10)"; c.lineWidth = 1
                c.beginPath(); c.moveTo(0, height - 0.5); c.lineTo(width, height - 0.5); c.stroke()
                linie(a, "#29b6f6", "rgba(41,182,246,0.16)"); linie(b, "#ab7df6", "")
            }
        }
        Row {
            spacing: 12 * ab.u
            Text { text: "Letzte 2 Minuten"; color: "#93a0ad"; font.pixelSize: 11 * ab.u }
            Text { text: "● Prozessor"; color: "#29b6f6"; font.pixelSize: 11 * ab.u }
            Text { text: "● Arbeitsspeicher"; color: "#ab7df6"; font.pixelSize: 11 * ab.u }
        }
    }
}
