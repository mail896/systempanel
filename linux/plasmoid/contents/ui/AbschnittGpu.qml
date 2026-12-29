import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    spacing: 9 * ab.u

    RowLayout {
        Layout.fillWidth: true
        spacing: 10 * ab.u
        Rectangle { width: 5 * ab.u; height: 34 * ab.u; radius: width / 2; color: "#76b900" }
        Column {
            Layout.fillWidth: true
            Text { width: parent.width; elide: Text.ElideRight; text: ab.daten.kartenName; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: "Treiber " + ab.daten.treiber; color: "#93a0ad"; font.pixelSize: 12 * ab.u }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14 * ab.u
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Auslastung"; einheit: "%"; farbe: "#29b6f6"; wert: Math.round(ab.daten.auslastung); anteil: ab.daten.auslastung / 100 }
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Temperatur"; einheit: "°C"; farbe: ab.daten.tempFarbe; wert: Math.round(ab.daten.temperatur); anteil: ab.daten.temperatur / 95 }
        Ring { u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Leistung"; einheit: "von " + Math.round(ab.daten.leistungMax) + " W"; farbe: "#ab7df6"; wert: Math.round(ab.daten.leistung); anteil: ab.daten.leistung / ab.daten.leistungMax }
    }

    Column {
        Layout.fillWidth: true
        spacing: 6 * ab.u
        Item {
            width: parent.width; height: 16 * ab.u
            Text { text: "Grafikspeicher"; color: "#d5dce4"; font.pixelSize: 13 * ab.u }
            Text { anchors.right: parent.right; color: "white"; font.pixelSize: 13 * ab.u; font.weight: Font.DemiBold
                text: ab.daten.vramGenutzt.toLocaleString(Qt.locale("de_DE"), "f", 1) + " von " + Math.round(ab.daten.vramGesamt) + " GB" }
        }
        Rectangle {
            width: parent.width; height: 9 * ab.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.10)
            Rectangle {
                height: parent.height; radius: height / 2
                width: Math.max(height, parent.width * Math.min(1, ab.daten.vramGenutzt / ab.daten.vramGesamt))
                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#5a9100" }
                    GradientStop { position: 1; color: "#9be015" } }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { u: ab.u; titel: "Takt"; wert: Math.round(ab.daten.takt) + " MHz" }
        Kachel { u: ab.u; titel: "Speichertakt"; wert: Math.round(ab.daten.speicherTakt) + " MHz" }
        Kachel { u: ab.u; titel: "Lüfter"; wert: ab.daten.luefter }
        Kachel { u: ab.u; titel: "Max. Takt"; wert: Math.round(ab.daten.taktMax) + " MHz" }
        Kachel { u: ab.u; titel: "PCIe"; wert: ab.daten.pcie }
        Kachel { u: ab.u; titel: "Leistungsstufe"; wert: ab.daten.stufe }
    }

    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 40 * ab.u; Layout.preferredHeight: 60 * ab.u
        Canvas {
            id: bild
            anchors.fill: parent; anchors.topMargin: 16 * ab.u
            readonly property var a: ab.daten.verlaufLast
            readonly property var b: ab.daten.verlaufTemp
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
                linie(a, "#29b6f6", "rgba(41,182,246,0.16)"); linie(b, "#9be015", "")
            }
        }
        Row {
            spacing: 12 * ab.u
            Text { text: "Letzte 2 Minuten"; color: "#93a0ad"; font.pixelSize: 11 * ab.u }
            Text { text: "● Auslastung"; color: "#29b6f6"; font.pixelSize: 11 * ab.u }
            Text { text: "● Temperatur"; color: "#9be015"; font.pixelSize: 11 * ab.u }
        }
    }
}
