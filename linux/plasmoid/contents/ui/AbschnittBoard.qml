import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    property var warnung: null
    property var einst
    property real rand: 0
    readonly property color farbe: einst.farben[ber]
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
            Text { text: Sprache.t(titel + (temp ? "  ·  " + temp : "")); width: parent.width * 0.52; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 6; color: "#d5dce4"; font.pixelSize: 13 * ab.u }
            Text { anchors.right: parent.right; color: "white"; font.pixelSize: 13 * ab.u; font.weight: Font.DemiBold
                text: Sprache.t(gesamt > 0 ? ab.daten.gb(frei) + " frei von " + ab.daten.gb(gesamt) : "nicht eingehängt") }
        }
        Rectangle {
            width: parent.width; height: 8 * ab.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.10)
            Rectangle { height: parent.height; radius: height / 2; visible: gesamt > 0
                width: Math.max(height, parent.width * anteil); color: anteil >= 0.95 ? "#ff5252" : anteil >= 0.85 ? "#ffb300" : ab.farbe }
        }
    }

    Kopf { u: ab.u; farbe: ab.farbe; rand: ab.rand; warnung: ab.warnung; titel: "Laufwerke und Mainboard"; unter: ab.daten.brett }
    Repeater {
        model: ab.einst.platten
        Platz { required property var modelData; titel: modelData.name; frei: modelData.frei; gesamt: modelData.gesamt; temp: modelData.temp; pfad: modelData.pfad }
    }
    GridLayout {
        id: kacheln
        Layout.fillWidth: true
        visible: ab.einst.kacheln(ab.ber) > 0; columns: ab.einst.spalten(ab.ber)
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { eltern: ab; u: ab.u; titel: "Lesen"; wert: ab.daten.rate(ab.daten.lesen) }
        Kachel { eltern: ab; u: ab.u; titel: "Schreiben"; wert: ab.daten.rate(ab.daten.schreiben) }
        Kachel { eltern: ab; u: ab.u; titel: "SSD"; wert: ab.daten.ssd }
        Kachel { eltern: ab; u: ab.u; titel: "Spannungswandler"; wert: ab.daten.wandler > 0 ? ab.daten.wandler + " °C" : "–"; farbe: ab.daten.wandlerFarbe }
        Kachel { eltern: ab; u: ab.u; titel: "Mainboard"; wert: ab.daten.board }
        Kachel { eltern: ab; u: ab.u; titel: "BIOS-Batterie"; wert: ab.daten.batterie }
        Kachel { eltern: ab; u: ab.u; titel: "Gehäuselüfter"; wert: ab.daten.luefterGehaeuse }
    }
}
