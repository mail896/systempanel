import QtQuick
import QtQuick.Layouts

Item {
    id: karte
    property var cpu
    property var gpu
    property var netz
    property var board
    property var bedienung
    property real deckkraft: 0.9
    readonly property real u: Math.min(width / 400, height / hoehe)
    readonly property real hoehe: 1384 + 38 * (Math.max(1, board ? board.laufwerke.length : 2) - 2)   // je Laufwerk eine Zeile
    Layout.minimumWidth: 200; Layout.minimumHeight: 692
    Layout.preferredWidth: 400; Layout.preferredHeight: 1384
    implicitWidth: 400; implicitHeight: 1384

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
        component Warnfeld: Rectangle { property Item ziel; visible: !!ziel.warnung; x: spalte.x + ziel.x - 8 * karte.u; y: spalte.y + ziel.y - 6 * karte.u; width: ziel.width + 16 * karte.u; height: ziel.height + 11 * karte.u; radius: 12 * karte.u; color: Qt.rgba(1, 0.32, 0.32, 0.20); border.color: Qt.rgba(1, 0.32, 0.32, 0.75); border.width: 1 }
        Warnfeld { ziel: aCpu } Warnfeld { ziel: aGpu } Warnfeld { ziel: aNetz } Warnfeld { ziel: aBoard }
        ColumnLayout {
            id: spalte
            anchors.fill: parent; anchors.margins: 18 * karte.u
            spacing: 11 * karte.u
            AbschnittCpu { id: aCpu; u: karte.u; warnung: karte.bedienung.warnung("cpu"); daten: karte.cpu; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittGpu { id: aGpu; u: karte.u; warnung: karte.bedienung.warnung("gpu"); daten: karte.gpu; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittNetz { id: aNetz; u: karte.u; warnung: karte.bedienung.warnung("netz"); daten: karte.netz; Layout.fillWidth: true; Layout.fillHeight: true }
            Trenner {}
            AbschnittBoard { id: aBoard; u: karte.u; warnung: karte.bedienung.warnung("board"); daten: karte.board; Layout.fillWidth: true; Layout.fillHeight: false }
        }
    }

    // Kennung unter dem Mauszeiger, z. B. "cpu/Temperatur": das innerste Element mit einer Zone gewinnt
    function zoneBei(x, y) {
        let ber = "", zone = ""
        const suche = (teil, px, py) => { for (let i = teil.children.length - 1; i >= 0; i--) { const k = teil.children[i], q = k.mapFromItem(teil, px, py); if (!k.visible || k === maus || !k.contains(q)) continue; if (k.ber) ber = k.ber; if (k.zone) zone = k.zone; suche(k, q.x, q.y); if (zone) return } }
        suche(karte, x, y); return ber && zone ? ber + "/" + zone : ""
    }
    function kurveVon(zone) { const s = { cpu: aCpu, gpu: aGpu, netz: aNetz }[zone.split("/")[0]]; for (const k of s.children) if (k.zone === "Kurve") return k }
    MouseArea {
        id: maus
        property string zone: ""
        property bool steht: false
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton
        function weg() { warten.stop(); steht = false; karte.bedienung.messen = "" }
        onPositionChanged: m => { const n = karte.zoneBei(m.x, m.y); if (n === zone) return; weg(); zone = n; if (n) { hin.px = m.x; hin.py = m.y; warten.restart() } }
        onExited: { weg(); zone = "" }
        onClicked: m => { weg(); const n = karte.zoneBei(m.x, m.y); if (n.endsWith("/Kurve")) karte.kurveVon(n).weiter() }
        onDoubleClicked: m => { weg(); const n = karte.zoneBei(m.x, m.y); if (n.endsWith("/Kurve")) karte.kurveVon(n).weiter(); else if (n) karte.bedienung.oeffne(n) }
        Timer { id: warten; interval: 500; onTriggered: { maus.steht = true; if (karte.bedienung.mitProgrammen(maus.zone)) karte.bedienung.messen = maus.zone.split("/")[0] } }
    }
    Rectangle {
        id: hin
        property real px; property real py
        readonly property var zeilen: { karte.bedienung.takt; return maus.steht && maus.zone ? karte.bedienung.hinweis(maus.zone) : [] }
        visible: zeilen.length > 0
        width: feld.width + 22 * karte.u; height: feld.height + 15 * karte.u; radius: 9 * karte.u
        x: Math.max(2, Math.min(px + 12 * karte.u, karte.width - width - 2)); y: py + 20 * karte.u + height > karte.height ? py - height - 10 * karte.u : py + 20 * karte.u
        color: "#1a212c"; border.color: Qt.rgba(1, 1, 1, 0.22); border.width: 1
        Column {
            id: feld
            x: 11 * karte.u; y: 7 * karte.u; spacing: 3 * karte.u; width: Math.min(300 * karte.u, breite.reduce((a, b) => Math.max(a, b), 0))
            property var breite: hin.zeilen.map((s, i) => Math.ceil((i ? schrift : schriftFett).advanceWidth(s)) + 2)
            Repeater { model: hin.zeilen; Text { required property var modelData; required property int index; width: feld.width; wrapMode: Text.WordWrap; text: modelData; color: index ? "#d5dce4" : "white"; font.weight: index ? Font.Normal : Font.DemiBold; font.pixelSize: (index ? 12 : 13) * karte.u } }
        }
        FontMetrics { id: schrift; font.pixelSize: 12 * karte.u }
        FontMetrics { id: schriftFett; font.pixelSize: 13 * karte.u; font.weight: Font.DemiBold }
    }
}
