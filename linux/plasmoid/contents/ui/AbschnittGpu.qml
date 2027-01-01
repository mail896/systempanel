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
    readonly property string ber: "gpu"
    readonly property string zone: "Bereich"
    spacing: 9 * ab.u

    Kopf { u: ab.u; farbe: ab.farbe; rand: ab.rand; warnung: ab.warnung; titel: ab.daten.kartenName; unter: "Treiber " + ab.daten.treiber }

    RowLayout {
        id: ringe
        visible: ab.einst.ringe(ab.ber) > 0
        Layout.alignment: Qt.AlignHCenter
        spacing: (ab.einst.ringe(ab.ber) === 2 ? 70 : 14) * ab.u
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Auslastung"; einheit: "%"; farbe: "#29b6f6"; wert: Math.round(ab.daten.auslastung); anteil: ab.daten.auslastung / 100 }
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Temperatur"; einheit: "°C"; farbe: ab.daten.tempFarbe; wert: Math.round(ab.daten.temperatur); anteil: ab.daten.temperatur / 95 }
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Leistung"; einheit: "von " + Math.round(ab.daten.leistungMax) + " W"; farbe: "#ab7df6"; wert: Math.round(ab.daten.leistung); anteil: ab.daten.leistung / ab.daten.leistungMax }
    }

    Column {
        readonly property string zone: "Grafikspeicher"
        visible: ab.einst.sicht("gpu/Grafikspeicher")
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
                    GradientStop { position: 0; color: Qt.darker(ab.farbe, 1.6) }
                    GradientStop { position: 1; color: ab.farbe } }
            }
        }
    }

    GridLayout {
        id: kacheln
        Layout.fillWidth: true
        visible: ab.einst.kacheln(ab.ber) > 0; columns: ab.einst.spalten(ab.ber)
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { eltern: ab; u: ab.u; titel: "Takt"; wert: Math.round(ab.daten.takt) + " MHz" }
        Kachel { eltern: ab; u: ab.u; titel: "Speichertakt"; wert: Math.round(ab.daten.speicherTakt) + " MHz" }
        Kachel { eltern: ab; u: ab.u; titel: "Lüfter"; wert: ab.daten.luefter }
        Kachel { eltern: ab; u: ab.u; titel: "Max. Takt"; wert: Math.round(ab.daten.taktMax) + " MHz" }
        Kachel { eltern: ab; u: ab.u; titel: "PCIe"; wert: ab.daten.pcie }
        Kachel { eltern: ab; u: ab.u; titel: "Leistungsstufe"; wert: ab.daten.stufe }
    }

    Kurve { visible: ab.einst.sicht(ab.ber + "/Kurve"); u: ab.u; a: ab.daten.verlaufLast; b: ab.daten.verlaufTemp; farbeA: "#29b6f6"; farbeB: ab.farbe; legende: ab.daten.intel ? ["Auslastung"] : ["Auslastung", "Temperatur"] }
}
