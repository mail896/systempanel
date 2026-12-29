import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    property var warnung: null
    readonly property string ber: "gpu"
    readonly property string zone: "Bereich"
    spacing: 9 * ab.u

    RowLayout {
        Layout.fillWidth: true
        spacing: 10 * ab.u
        Rectangle { implicitWidth: 5 * ab.u; implicitHeight: 34 * ab.u; radius: width / 2; color: "#76b900" }
        Column {
            Layout.fillWidth: true
            Text { width: parent.width; elide: Text.ElideRight; text: ab.daten.kartenName; color: "white"; font.pixelSize: 18 * ab.u; font.weight: Font.DemiBold }
            Text { text: ab.warnung ? "⚠ " + ab.warnung.kurz : "Treiber " + ab.daten.treiber; color: ab.warnung ? "#ff5252" : "#93a0ad"; font.weight: ab.warnung ? Font.DemiBold : Font.Normal; font.pixelSize: 12 * ab.u }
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
        readonly property string zone: "Grafikspeicher"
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

    Kurve { u: ab.u; a: ab.daten.verlaufLast; b: ab.daten.verlaufTemp; farbeA: "#29b6f6"; farbeB: "#9be015"; legende: ["Auslastung", "Temperatur"] }
}
