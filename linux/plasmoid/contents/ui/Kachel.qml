import QtQuick
import QtQuick.Layouts

Rectangle {
    property string titel: ""
    property string wert: ""
    property real u: 1
    property color farbe: "white"
    readonly property string zone: titel
    property var eltern: null   // der Bereich, zu dem die Kachel gehört
    visible: !eltern || eltern.einst.sicht(eltern.ber + "/" + titel)
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 42 * u
    radius: 8 * u
    color: Qt.rgba(1, 1, 1, 0.055)
    Column {
        anchors.centerIn: parent; width: parent.width - 8 * parent.u; spacing: 1
        Text { textFormat: Text.PlainText; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Sprache.L(titel); color: "#93a0ad"; font.pixelSize: 11 * u }
        Text { textFormat: Text.PlainText; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Sprache.L(wert); color: farbe; font.pixelSize: 15 * u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
    }
}
