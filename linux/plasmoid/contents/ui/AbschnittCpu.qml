import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

ColumnLayout {
    id: ab
    property var daten
    property real u: 1
    property var warnung: null
    property var einst
    property real rand: 0
    readonly property color farbe: einst.farben[ber]
    readonly property string ber: "cpu"
    readonly property string zone: "Bereich"
    spacing: 9 * ab.u

    Kopf { u: ab.u; farbe: ab.farbe; rand: ab.rand; warnung: ab.warnung; titel: ab.daten.name; unter: ab.daten.kerne + " Kerne, " + ab.daten.threads + " Threads · an seit " + ab.daten.dauer(ab.daten.betrieb) }

    RowLayout {
        id: ringe
        visible: ab.einst.ringe(ab.ber) > 0
        Layout.alignment: Qt.AlignHCenter
        spacing: (ab.einst.ringe(ab.ber) === 2 ? 70 : 14) * ab.u
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Auslastung"; einheit: "%"; farbe: ab.farbe; wert: Math.round(ab.daten.auslastung); anteil: ab.daten.auslastung / 100 }
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Temperatur"; einheit: "°C"; farbe: ab.daten.tempFarbe; wert: Math.round(ab.daten.temperatur); anteil: ab.daten.temperatur / 100 }
        Ring { eltern: ab; u: ab.u * 0.88; Layout.preferredWidth: 112 * ab.u; Layout.preferredHeight: implicitHeight; titel: "Arbeitsspeicher"; einheit: "%"; farbe: "#ab7df6"; wert: Math.round(ab.daten.ramAnteil * 100); anteil: ab.daten.ramAnteil }
    }

    Column {
        visible: ab.einst.sicht("cpu/Last je Kern")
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
                        color: saeule.wert >= 90 ? "#ff5252" : saeule.wert >= 60 ? "#ffb300" : ab.farbe
                        Behavior on height { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    GridLayout {
        id: kacheln
        Layout.fillWidth: true
        visible: ab.einst.kacheln(ab.ber) > 0; columns: ab.einst.spalten(ab.ber)
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { eltern: ab; u: ab.u; titel: "RAM belegt"; wert: ab.daten.komma(ab.daten.ramGenutzt, 1) + " von " + Math.round(ab.daten.ramGesamt) + " GB" }
        Kachel { eltern: ab; u: ab.u; titel: "Ausgelagert"; wert: ab.daten.komma(ab.daten.swapGenutzt, 1) + " GB" }
        Kachel { eltern: ab; u: ab.u; titel: "Verbrauch"; wert: ab.daten.watt }
        Kachel { eltern: ab; u: ab.u; titel: "Takt"; wert: ab.daten.komma(ab.daten.takt, 1) + " von " + ab.daten.komma(ab.daten.taktMax, 1) + " GHz" }
        Kachel { eltern: ab; u: ab.u; titel: "CPU-Lüfter"; wert: ab.daten.luefterCpu }
        Kachel { eltern: ab; u: ab.u; titel: "Gehäuselüfter"; wert: ab.daten.luefterGehaeuse }
    }

    Kurve { visible: ab.einst.sicht(ab.ber + "/Kurve"); u: ab.u; a: ab.daten.verlaufLast; b: ab.daten.verlaufRam; farbeA: ab.farbe; farbeB: "#ab7df6"; legende: ["Prozessor", "Arbeitsspeicher"] }
}
