import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    spacing: 9 * u
    readonly property real spitze: Math.max(125000, ...daten.verlaufLaden, ...daten.verlaufSenden)

    component Rate: Rectangle {
        property string titel; property string pfeil; property real wert; property color farbe
        Layout.fillWidth: true; Layout.preferredWidth: 1
        implicitHeight: 68 * ab.u; radius: 10 * ab.u
        color: Qt.rgba(farbe.r, farbe.g, farbe.b, 0.10)
        Column {
            anchors.verticalCenter: parent.verticalCenter; x: 14 * ab.u; width: parent.width - 2 * x; spacing: 1
            Text { text: pfeil + "  " + titel; color: farbe; font.pixelSize: 12 * ab.u }
            Text { width: parent.width; text: ab.daten.menge(wert) + "/s"; color: "white"; font.pixelSize: 20 * ab.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
            Text { text: ab.daten.mbit(wert); color: "#93a0ad"; font.pixelSize: 11 * ab.u }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10 * ab.u
        Rectangle { width: 5 * ab.u; height: 34 * ab.u; radius: width / 2; color: "#26c6a6" }
        Column {
            Layout.fillWidth: true
            Text { text: "Netzwerk"; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: ab.daten.geraet ? "Anschluss " + ab.daten.geraet : "Keine Verbindung"; color: "#93a0ad"; font.pixelSize: 12 * ab.u }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8 * ab.u
        Rate { titel: "Herunterladen"; pfeil: "▼"; wert: ab.daten.laden; farbe: "#26c6a6" }
        Rate { titel: "Hochladen"; pfeil: "▲"; wert: ab.daten.senden; farbe: "#ff8a50" }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { u: ab.u; titel: "IP-Adresse"; wert: ab.daten.ip }
        Kachel { u: ab.u; titel: "Verbindung"; wert: ab.daten.tempo }
        Kachel { u: ab.u; titel: "Router"; wert: ab.daten.router }
        Kachel { u: ab.u; titel: "Geladen"; wert: ab.daten.menge(ab.daten.geladen) }
        Kachel { u: ab.u; titel: "Gesendet"; wert: ab.daten.menge(ab.daten.gesendet) }
        Kachel { u: ab.u; titel: "Internet"; wert: ab.daten.internet }
    }
    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 40 * ab.u; Layout.preferredHeight: 60 * ab.u
        Canvas {
            id: bild
            anchors.fill: parent; anchors.topMargin: 18 * ab.u
            readonly property var a: ab.daten.verlaufLaden
            readonly property var b: ab.daten.verlaufSenden
            onBChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"); c.reset()
                const linie = (w, farbe, fuell) => {
                    if (w.length < 2) return
                    const x = i => width - (w.length - 1 - i) * width / 59, y = v => height - 1.5 - v / ab.spitze * (height - 4)
                    c.beginPath(); w.forEach((v, i) => i ? c.lineTo(x(i), y(v)) : c.moveTo(x(i), y(v)))
                    c.strokeStyle = farbe; c.lineWidth = 1.8 * ab.u; c.lineJoin = "round"; c.stroke()
                    c.lineTo(width, height); c.lineTo(x(0), height); c.closePath(); c.fillStyle = fuell; c.fill()
                }
                c.strokeStyle = "rgba(255,255,255,0.10)"; c.lineWidth = 1
                c.beginPath(); c.moveTo(0, height - 0.5); c.lineTo(width, height - 0.5); c.stroke()
                linie(a, "#26c6a6", "rgba(38,198,166,0.18)"); linie(b, "#ff8a50", "rgba(255,138,80,0.12)")
            }
        }
        Text { text: "Letzte 2 Minuten"; color: "#93a0ad"; font.pixelSize: 11 * ab.u }
        Text { anchors.right: parent.right; text: "Spitze " + ab.daten.menge(ab.spitze) + "/s"; color: "#93a0ad"; font.pixelSize: 11 * ab.u; visible: ab.spitze > 125000 }
    }
}
