import QtQuick

// Name ganz oben; bei der Fernanzeige steht ein rotes "Remote" davor
Row {
    id: zeile
    property real u: 1
    property var einst
    property real breite: 300
    visible: einst.fernAn || !!einst.name
    spacing: 9 * u
    Text { id: remote; visible: zeile.einst.fernAn; textFormat: Text.PlainText; text: "Remote"; color: "#ff5252"; font.pixelSize: 20 * zeile.u; font.weight: Font.Bold }
    Text { textFormat: Text.PlainText; width: Math.min(implicitWidth, zeile.breite - (remote.visible ? remote.width + zeile.spacing : 0)); text: zeile.einst.name; color: "white"; font.pixelSize: 20 * zeile.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7 }
}
