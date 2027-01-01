import QtQuick
import QtQuick.Layouts
import "../code/teile.js" as Teile

Item {
    id: karte
    property var cpu
    property var gpu
    property var netz
    property var board
    property var bedienung
    property real deckkraft: 0.9
    property var einst
    readonly property var da: einst.plan
    readonly property real kopfH: einst.name ? 34 : 0
    readonly property bool dehnbar: einst.fernAn || da.some(b => !Teile.ohneKurve.includes(b) && einst.sicht(b + "/Kurve"))
    readonly property real u: Math.min(width / 400, height / hoehe)
    readonly property real hoehe: 36 + kopfH + da.reduce((a, b) => a + einst.hoehe(b), 0) + 23 * (da.length - 1)   // aus den sichtbaren Teilen
    Layout.minimumWidth: 200; Layout.minimumHeight: 200
    Layout.preferredWidth: 400; Layout.preferredHeight: 1384
    implicitWidth: 400; implicitHeight: 1384

    Rectangle {
        id: flaeche
        width: 400 * karte.u; height: Math.min(karte.height, karte.hoehe * karte.u * (karte.dehnbar ? 1.25 : 1))
        anchors.horizontalCenter: parent.horizontalCenter
        radius: 18 * karte.u
        border.color: Qt.rgba(1, 1, 1, 0.13); border.width: 1
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.085, 0.115, 0.155, karte.deckkraft) }
            GradientStop { position: 1; color: Qt.rgba(0.035, 0.050, 0.075, karte.deckkraft) }
        }
        component Grund: Feld { property Item ziel; visible: ziel.visible; u: karte.u; farbe: ziel.farbe; warnt: !!ziel.warnung; x: spalte.x + ziel.x - 10 * karte.u; y: spalte.y + ziel.y - 8 * karte.u; width: ziel.width + 20 * karte.u; height: ziel.height + 15 * karte.u }
        Grund { ziel: aCpu } Grund { ziel: aGpu } Grund { ziel: aNetz } Grund { ziel: aBoard } Grund { ziel: aOc } Grund { ziel: aAkku }
        Repeater { id: fernGrund; model: karte.einst.fernAn ? karte.da.length : 0; Grund { required property int index; ziel: fernSpalte.itemAt(index) || aBoard; visible: !!fernSpalte.itemAt(index) } }
        Text { textFormat: Text.PlainText; visible: !!karte.einst.name; x: 15 * karte.u; y: 10 * karte.u; width: parent.width - (30 + karte.einst.logoB) * karte.u; text: karte.einst.name; color: "white"; font.pixelSize: 20 * karte.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7 }
        ColumnLayout {
            id: spalte
            anchors.fill: parent; anchors.margins: 18 * karte.u; anchors.topMargin: (18 + karte.kopfH) * karte.u
            spacing: 23 * karte.u
            AbschnittCpu { id: aCpu; visible: karte.da.includes("cpu") && !karte.einst.fernAn; einst: karte.einst; rand: karte.da[0] === "cpu" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; warnung: karte.bedienung.warnung("cpu"); daten: karte.cpu; Layout.fillWidth: true; Layout.fillHeight: karte.einst.sicht("cpu/Kurve") }
            AbschnittGpu { id: aGpu; visible: karte.da.includes("gpu") && !karte.einst.fernAn; einst: karte.einst; rand: karte.da[0] === "gpu" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; warnung: karte.bedienung.warnung("gpu"); daten: karte.gpu; Layout.fillWidth: true; Layout.fillHeight: karte.einst.sicht("gpu/Kurve") }
            FernBereich { id: aOc; visible: karte.da.includes("oc") && !karte.einst.fernAn; bereich: karte.einst.frei.oc; rand: karte.da[0] === "oc" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; Layout.fillWidth: true; Layout.fillHeight: false }
            AbschnittNetz { id: aNetz; visible: karte.da.includes("netz") && !karte.einst.fernAn; einst: karte.einst; rand: karte.da[0] === "netz" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; warnung: karte.bedienung.warnung("netz"); daten: karte.netz; Layout.fillWidth: true; Layout.fillHeight: karte.einst.sicht("netz/Kurve") }
            AbschnittBoard { id: aBoard; visible: karte.da.includes("board") && !karte.einst.fernAn; einst: karte.einst; rand: karte.da[0] === "board" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; warnung: karte.bedienung.warnung("board"); daten: karte.board; Layout.fillWidth: true; Layout.fillHeight: false }
            FernBereich { id: aAkku; visible: karte.da.includes("akku") && !karte.einst.fernAn; bereich: karte.einst.frei.akku; rand: karte.da[0] === "akku" && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; Layout.fillWidth: true; Layout.fillHeight: false }
            Repeater { id: fernSpalte; model: karte.einst.fernAn ? karte.da.length : 0; FernBereich { required property int index; bereich: karte.einst.freiBereich(karte.da[index]); rand: index === 0 && karte.einst.logoDa ? karte.einst.logoB + 4 : 0; u: karte.u; opacity: karte.einst.fernStand ? 0.45 : 1; Layout.fillWidth: true; Layout.fillHeight: teile.some(t => t.typ === "kurve") } }
            Item { visible: !karte.dehnbar; Layout.fillHeight: true; Layout.topMargin: -23 * karte.u }
        }
        Image { visible: karte.einst.logoDa; source: karte.einst.logo; x: parent.width - width - 16 * karte.u; y: 11 * karte.u; width: karte.einst.logoB * karte.u; height: karte.einst.logoH * karte.u; mipmap: true }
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
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton; enabled: !karte.einst.fernAn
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
            Repeater { model: hin.zeilen; Text { textFormat: Text.PlainText; required property var modelData; required property int index; width: feld.width; wrapMode: Text.WordWrap; text: modelData; color: index ? "#d5dce4" : "white"; font.weight: index ? Font.Normal : Font.DemiBold; font.pixelSize: (index ? 12 : 13) * karte.u } }
        }
        FontMetrics { id: schrift; font.pixelSize: 12 * karte.u }
        FontMetrics { id: schriftFett; font.pixelSize: 13 * karte.u; font.weight: Font.DemiBold }
    }
}
