import QtQuick
import QtQuick.Layouts

// Überschrift eines Bereichs; "rand" hält Platz für das Logo frei
RowLayout {
    id: kopf
    property real u: 1
    property color farbe
    property string titel
    property string unter
    property var warnung: null
    property real rand: 0
    Layout.fillWidth: true; Layout.rightMargin: rand * u
    spacing: 10 * u
    Rectangle { implicitWidth: 5 * kopf.u; implicitHeight: 34 * kopf.u; radius: width / 2; color: kopf.farbe }
    Column {
        Layout.fillWidth: true
        Text { textFormat: Text.PlainText; width: parent.width; text: Sprache.t(kopf.titel); color: kopf.farbe; font.pixelSize: 18 * kopf.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7 }
        Text { textFormat: Text.PlainText; width: parent.width; text: Sprache.t(kopf.warnung ? "⚠ " + kopf.warnung.kurz : kopf.unter); color: kopf.warnung ? "#ff5252" : "#93a0ad"; font.weight: kopf.warnung ? Font.DemiBold : Font.Normal; font.pixelSize: 12 * kopf.u; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 6 }
    }
}
