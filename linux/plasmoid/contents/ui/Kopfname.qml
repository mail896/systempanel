import QtQuick

// Name ganz oben; bei der Fernanzeige steht ein rotes "Remote" davor
Row {
    id: zeile
    property real u: 1
    property var einst
    property real breite: 300
    property string zeit: ""      // nur im Vollbild
    property string lauf: ""      // ebenso
    visible: einst.fernAn || !!einst.name || !!zeit || !!lauf
    spacing: 9 * u
    Text { id: remote; visible: zeile.einst.fernAn; textFormat: Text.PlainText; text: Sprache.L("Remote"); color: "#ff5252"; font.pixelSize: 20 * zeile.u; font.weight: Font.Bold }
    Text { id: nam; textFormat: Text.PlainText; width: Math.min(implicitWidth, zeile.breite - (remote.visible ? remote.width + zeile.spacing : 0) - (zeile.zeit ? uhr.width + uhr.leftPadding : 0) - (zeile.lauf ? an.width + zeile.spacing : 0)); text: zeile.einst.name; color: "white"; font.pixelSize: 20 * zeile.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7 }
    Text { id: uhr; visible: !!zeile.zeit; leftPadding: zeile.einst.name ? 7 * zeile.u : 0; textFormat: Text.PlainText; text: zeile.zeit; color: "#ffca4f"; font.pixelSize: 20 * zeile.u; font.weight: Font.DemiBold }
    Text { id: an; visible: !!zeile.lauf; anchors.bottom: nam.bottom; anchors.bottomMargin: 2 * zeile.u; leftPadding: 3 * zeile.u; textFormat: Text.PlainText; text: Sprache.L(zeile.lauf); color: "#a9b4c0"; font.pixelSize: 15 * zeile.u }
}
