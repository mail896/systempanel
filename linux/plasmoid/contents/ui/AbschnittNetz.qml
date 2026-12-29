import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    property var warnung: null
    readonly property string ber: "netz"
    readonly property string zone: "Bereich"
    spacing: 9 * u

    component Rate: Rectangle {
        readonly property string zone: titel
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
        Rectangle { implicitWidth: 5 * ab.u; implicitHeight: 34 * ab.u; radius: width / 2; color: "#26c6a6" }
        Column {
            Layout.fillWidth: true
            Text { text: "Netzwerk"; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: ab.warnung ? "⚠ " + ab.warnung.kurz : ab.daten.geraet ? "Anschluss " + ab.daten.geraet : "Keine Verbindung"; color: ab.warnung ? "#ff5252" : "#93a0ad"; font.weight: ab.warnung ? Font.DemiBold : Font.Normal; font.pixelSize: 12 * ab.u }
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
    Kurve { u: ab.u; a: ab.daten.verlaufLaden; b: ab.daten.verlaufSenden; farbeA: "#26c6a6"; farbeB: "#ff8a50"; fuellA: 0.18; fuellB: 0.12; frei: true; alsText: ab.daten.menge }
}
