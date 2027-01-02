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
    readonly property string ber: "netz"
    readonly property string zone: "Bereich"
    spacing: 9 * u

    component Rate: Rectangle {
        readonly property string zone: titel
        visible: ab.einst.sicht("netz/" + titel)
        property string titel; property string pfeil; property real wert; property color farbe
        Layout.fillWidth: true; Layout.preferredWidth: 1
        implicitHeight: 68 * ab.u; radius: 10 * ab.u
        color: Qt.rgba(farbe.r, farbe.g, farbe.b, 0.10)
        Column {
            anchors.verticalCenter: parent.verticalCenter; x: 14 * ab.u; width: parent.width - 2 * x; spacing: 1
            Text { text: Sprache.t(pfeil + "  " + titel); color: farbe; font.pixelSize: 12 * ab.u }
            Text { width: parent.width; text: Sprache.t(ab.daten.menge(wert) + "/s"); color: "white"; font.pixelSize: 20 * ab.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
            Text { text: Sprache.t(ab.daten.mbit(wert)); color: "#93a0ad"; font.pixelSize: 11 * ab.u }
        }
    }

    Kopf { u: ab.u; farbe: ab.farbe; rand: ab.rand; warnung: ab.warnung; titel: "Netzwerk"; unter: ab.daten.geraet ? "Anschluss " + ab.daten.geraet : "Keine Verbindung" }
    RowLayout {
        visible: ab.einst.ringe("netz") > 0
        Layout.fillWidth: true
        spacing: 8 * ab.u
        Rate { titel: "Herunterladen"; pfeil: "▼"; wert: ab.daten.laden; farbe: ab.farbe }
        Rate { titel: "Hochladen"; pfeil: "▲"; wert: ab.daten.senden; farbe: "#ff8a50" }
    }
    GridLayout {
        id: kacheln
        Layout.fillWidth: true
        visible: ab.einst.kacheln(ab.ber) > 0; columns: ab.einst.spalten(ab.ber)
        rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
        Kachel { eltern: ab; u: ab.u; titel: "IP-Adresse"; wert: ab.daten.ip }
        Kachel { eltern: ab; u: ab.u; titel: "Verbindung"; wert: ab.daten.tempo }
        Kachel { eltern: ab; u: ab.u; titel: "Router"; wert: ab.daten.router }
        Kachel { eltern: ab; u: ab.u; titel: "Geladen"; wert: ab.daten.menge(ab.daten.geladen) }
        Kachel { eltern: ab; u: ab.u; titel: "Gesendet"; wert: ab.daten.menge(ab.daten.gesendet) }
        Kachel { eltern: ab; u: ab.u; titel: "Internet"; wert: ab.daten.internet }
    }
    Kurve { visible: ab.einst.sicht(ab.ber + "/Kurve"); u: ab.u; a: ab.daten.verlaufLaden; b: ab.daten.verlaufSenden; farbeA: ab.farbe; farbeB: "#ff8a50"; fuellA: 0.18; fuellB: 0.12; frei: true; alsText: ab.daten.menge }
}
