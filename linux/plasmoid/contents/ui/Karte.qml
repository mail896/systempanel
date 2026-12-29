import QtQuick
import QtQuick.Layouts

Item {
    id: karte
    property var cpu
    property var gpu
    property var netz
    property var board
    property real deckkraft: 0.9
    readonly property real u: Math.min(width / 400, height / hoehe)
    readonly property real hoehe: 1354 + 36 * (Math.max(1, board ? board.laufwerke.length : 2) - 2)   // je Laufwerk eine Zeile
    Layout.minimumWidth: 200; Layout.minimumHeight: 677
    Layout.preferredWidth: 400; Layout.preferredHeight: 1354
    implicitWidth: 400; implicitHeight: 1354

    component Trenner: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(1, 1, 1, 0.14) }

    Rectangle {
        width: 400 * karte.u; height: karte.height
        anchors.centerIn: parent
        radius: 18 * karte.u
        border.color: Qt.rgba(1, 1, 1, 0.13); border.width: 1
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.085, 0.115, 0.155, karte.deckkraft) }
            GradientStop { position: 1; color: Qt.rgba(0.035, 0.050, 0.075, karte.deckkraft) }
        }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 18 * karte.u
            spacing: 11 * karte.u
            AbschnittCpu { u: karte.u; daten: karte.cpu; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittGpu { u: karte.u; daten: karte.gpu; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittNetz { u: karte.u; daten: karte.netz; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittBoard { u: karte.u; daten: karte.board; Layout.fillWidth: true; Layout.fillHeight: false }
        }
    }
}
