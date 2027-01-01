import QtQuick

// Getönte Fläche eines Bereichs, bei einer Warnung rot
Rectangle {
    property color farbe
    property bool warnt: false
    property real u: 1
    readonly property color f: warnt ? "#ff5252" : farbe
    radius: 12 * u
    border.width: 1; border.color: Qt.rgba(f.r, f.g, f.b, warnt ? 0.75 : 0.22)
    gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(f.r, f.g, f.b, warnt ? 0.30 : 0.13) } GradientStop { position: 1; color: Qt.rgba(f.r, f.g, f.b, warnt ? 0.14 : 0.045) } }
}
