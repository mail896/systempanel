import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    property var warnung: null
    readonly property string ber: "board"
    readonly property string zone: "Bereich"
    spacing: 9 * u

    component Platz: Column {
        property string titel; property real frei; property real gesamt; property string temp; property string pfad
        readonly property string zone: "Platz:" + pfad
        readonly property real anteil: gesamt > 0 ? 1 - frei / gesamt : 0
        Layout.fillWidth: true
        spacing: 5 * ab.u
        Item {
            width: parent.width; height: 16 * ab.u
            Text { text: titel + (temp ? "  ·  " + temp : ""); width: parent.width * 0.52; elide: Text.ElideRight; color: "#d5dce4"; font.pixelSize: 13 * ab.u }
            Text { anchors.right: parent.right; color: "white"; font.pixelSize: 13 * ab.u; font.weight: Font.DemiBold
                text: gesamt > 0 ? ab.daten.gb(frei) + " frei von " + ab.daten.gb(gesamt) : "nicht eingehängt" }
        }
        Rectangle {
            width: parent.width; height: 8 * ab.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.10)
            Rectangle { height: parent.height; radius: height / 2; visible: gesamt > 0
                width: Math.max(height, parent.width * anteil); color: anteil >= 0.95 ? "#ff5252" : anteil >= 0.85 ? "#ffb300" : "#ffca4f" }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10 * ab.u
        Rectangle { implicitWidth: 5 * ab.u; implicitHeight: 34 * ab.u; radius: width / 2; color: "#ffca4f" }
        Column {
            Layout.fillWidth: true
            Text { text: "Laufwerke und Mainboard"; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: ab.warnung ? "⚠ " + ab.warnung.kurz : ab.daten.brett; color: ab.warnung ? "#ff5252" : "#93a0ad"; font.weight: ab.warnung ? Font.DemiBold : Font.Normal; font.pixelSize: 12 * ab.u }
        }
    }
    Repeater {
        model: ab.daten.laufwerke
        Platz { required property var modelData; titel: modelData.name; frei: modelData.frei; gesamt: modelData.gesamt; temp: modelData.temp; pfad: modelData.pfad }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { u: ab.u; titel: "Lesen"; wert: ab.daten.rate(ab.daten.lesen) }
        Kachel { u: ab.u; titel: "Schreiben"; wert: ab.daten.rate(ab.daten.schreiben) }
        Kachel { u: ab.u; titel: "SSD"; wert: ab.daten.ssd }
        Kachel { u: ab.u; titel: "Spannungswandler"; wert: ab.daten.wandler > 0 ? ab.daten.wandler + " °C" : "–"; farbe: ab.daten.wandlerFarbe }
        Kachel { u: ab.u; titel: "Mainboard"; wert: ab.daten.board }
        Kachel { u: ab.u; titel: "BIOS-Batterie"; wert: ab.daten.batterie }
    }
}
