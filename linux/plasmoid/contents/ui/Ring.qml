import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: ring
    property real anteil: 0
    property color farbe: "#76b900"
    property string wert: ""
    property string einheit: ""
    property string titel: ""
    readonly property string zone: titel
    property var eltern: null
    visible: !eltern || eltern.einst.sicht(eltern.ber + "/" + titel)
    Layout.alignment: Qt.AlignHCenter
    property real u: 1
    property real gezeigt: Math.max(0, Math.min(1, anteil))
    readonly property real r: width / 2 - 6 * u

    implicitHeight: width + 22 * u

    Shape {
        width: ring.width; height: ring.width
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.rgba(1, 1, 1, 0.10); strokeWidth: 8 * ring.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: ring.r; radiusY: ring.r; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeColor: ring.farbe; strokeWidth: 8 * ring.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: ring.r; radiusY: ring.r; startAngle: 135; sweepAngle: Math.max(0.5, 270 * ring.gezeigt) }
        }
    }
    Column {
        x: 0; width: ring.width; y: ring.width / 2 - height / 2
        Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: Sprache.L(ring.wert); color: "white"; width: Math.min(implicitWidth, ring.width * 0.7); horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 6; font.pixelSize: 30 * ring.u; font.weight: Font.DemiBold }
        Text { textFormat: Text.PlainText; anchors.horizontalCenter: parent.horizontalCenter; text: Sprache.L(ring.einheit); color: "#a9b4c0"; font.pixelSize: 12 * ring.u }
    }
    Text { textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter; y: ring.width - 4 * ring.u
        text: Sprache.L(ring.titel); color: "#d5dce4"; font.pixelSize: 13 * ring.u
    }
}
