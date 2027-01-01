import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5
import "../code/teile.js" as Teile

// Vollbild: alle Bereiche nebeneinander oder wenige sehr große Werte
Window {
    id: voll
    property var cpu; property var gpu; property var netz; property var board; property var bedienung; property var einst
    readonly property bool gross: einst.k.vollGross
    readonly property real kopfH: einst.name ? 34 : 0
    signal zu()
    title: "Systempanel Vollbild"; color: "#090d13"; flags: Qt.Window | Qt.FramelessWindowHint
    onClosing: zu()
    function wechseln() { einst.k.vollGross = !gross }
    function wert(id) {
        const z = bedienung.zahl, p = id.split("/"), q = { cpu: cpu, gpu: gpu, netz: netz, board: board }[p[0]]
        switch (id) {
        case "cpu/Temperatur": case "gpu/Temperatur": return [q.temperatur > 0 ? q.temperatur : NaN, 0]
        case "cpu/Auslastung": case "gpu/Auslastung": return [q.auslastung, 0]
        case "cpu/Arbeitsspeicher": return [cpu.ramAnteil * 100, 0]
        case "cpu/Verbrauch": return [z(cpu.watt), 0]
        case "cpu/Takt": return [cpu.takt, 1]
        case "cpu/CPU-Lüfter": return [z(cpu.luefterCpu), 0]
        case "gpu/Leistung": return [gpu.leistung, 0]
        case "gpu/Grafikspeicher": return [gpu.vramGenutzt, 1]
        case "gpu/Takt": return [gpu.takt, 0]
        case "netz/Herunterladen": return [netz.laden * 8 / 1e6, netz.laden < 1.25e6 ? 1 : 0]
        case "netz/Hochladen": return [netz.senden * 8 / 1e6, netz.senden < 1.25e6 ? 1 : 0]
        case "netz/Antwortzeit": return [z(netz.internet), 0]
        case "board/Spannungswandler": return [board.wandler > 0 ? board.wandler : NaN, 0]
        case "board/SSD": return [z(board.ssd), 0]
        }
        return [NaN, 0]
    }
    readonly property var grenzen: ({ "cpu/Temperatur": [78, 90], "gpu/Temperatur": [68, 80], "board/Spannungswandler": [95, 110], "board/SSD": [60, 70] })

    // Der Bildschirm bleibt an, solange das Vollbild offen ist
    P5.DataSource { engine: "executable"; connectedSources: voll.visible && voll.einst.k.vollWach ? ["kde-inhibit --power --screenSaver sh -c 'while [ \"$(ps -o comm= -p " + "$PPID" + ")\" = kde-inhibit ]; do sleep 5; done'"] : [] }

    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#121923" } GradientStop { position: 1; color: "#05080c" } } }
    Item {
        id: blatt
        property int minute: 0
        focus: true
        anchors.fill: parent
        Keys.onPressed: e => { if (e.key === Qt.Key_Escape || e.key === Qt.Key_F11) voll.close(); else if (e.key === Qt.Key_Space) voll.wechseln() }
        Timer { interval: 60000; running: voll.visible && voll.einst.k.vollWandern; repeat: true; onTriggered: blatt.minute = (blatt.minute + 1) % 8 }
        transform: Translate { x: voll.einst.k.vollWandern ? [0, 6, 8, 6, 0, -6, -8, -6][blatt.minute] : 0; y: voll.einst.k.vollWandern ? [-6, -4, 0, 4, 6, 4, 0, -4][blatt.minute] : 0 }   // gegen Einbrennen

        // ---- Alles ----
        Item {
            id: alles
            visible: !voll.gross
            readonly property var v: Teile.verteile(voll.einst.da, voll.einst.da.map(b => voll.einst.hoehe(b)), voll.width * 0.97, voll.height * 0.96, voll.kopfH)
            readonly property real u: v.u
            readonly property real spalteH: Math.max(...v.plan.map(s => s.reduce((a, b) => a + voll.einst.hoehe(b) + 23, 10 * (s.length - 1)))) * u
            width: (v.plan.length * 390 - 10) * u; height: spalteH + voll.kopfH * u; anchors.centerIn: parent
            Text { visible: !!voll.einst.name; text: voll.einst.name; color: "white"; x: 5 * alles.u; font.pixelSize: 20 * alles.u; font.weight: Font.DemiBold }
            Row {
                y: voll.kopfH * alles.u; spacing: 10 * alles.u
                Repeater {
                    model: alles.v.plan
                    ColumnLayout {
                        id: sp
                        required property var modelData
                        required property int index
                        width: 380 * alles.u; height: alles.spalteH; spacing: 10 * alles.u
                        Repeater {
                            model: sp.modelData
                            Feld {
                                id: feld
                                required property string modelData
                                required property int index
                                readonly property string ber: modelData
                                Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: (voll.einst.hoehe(ber) + 23) * alles.u; Layout.preferredHeight: Layout.minimumHeight
                                u: alles.u; farbe: voll.einst.farben[ber]; warnt: !!voll.bedienung.warnung(ber)
                                Loader {
                                    anchors.fill: parent; anchors.margins: 11 * alles.u
                                    Component.onCompleted: setSource({ cpu: "AbschnittCpu.qml", gpu: "AbschnittGpu.qml", netz: "AbschnittNetz.qml", board: "AbschnittBoard.qml" }[feld.ber], { daten: voll[feld.ber], einst: voll.einst })
                                    onLoaded: { item.u = Qt.binding(() => alles.u); item.warnung = Qt.binding(() => voll.bedienung.warnung(feld.ber)); item.rand = Qt.binding(() => sp.index === alles.v.plan.length - 1 && feld.index === 0 && voll.einst.logoDa ? voll.einst.logoB + 6 : 0) }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true; Layout.preferredHeight: 0; visible: !sp.modelData.some(b => b !== "board" && voll.einst.sicht(b + "/Kurve")) }
                    }
                }
            }
            Image { visible: voll.einst.logoDa; source: voll.einst.logo; anchors.right: parent.right; anchors.rightMargin: 10 * alles.u; y: 4 * alles.u; width: voll.einst.logoB * alles.u; height: voll.einst.logoH * alles.u; mipmap: true }
        }

        // ---- Nur die wichtigsten Werte ----
        Item {
            id: gr
            visible: voll.gross
            readonly property var liste: voll.einst.grosse
            readonly property var m: { const n = liste.length; let best = 0, k = 1; for (let i = 1; i <= n; i++) { const u = Math.min(voll.width * 0.97 / (i * 312 - 12), voll.height * 0.96 / (Math.ceil(n / i) * 202 - 12 + voll.kopfH)); if (u > best + 0.001) { best = u; k = i } } return { u: best, k: k } }
            readonly property real u: m.u
            width: (m.k * 312 - 12) * u; height: (Math.ceil(liste.length / m.k) * 202 - 12 + voll.kopfH) * u; anchors.centerIn: parent
            Text { visible: !!voll.einst.name; text: voll.einst.name; color: "white"; x: 5 * gr.u; font.pixelSize: 20 * gr.u; font.weight: Font.DemiBold }
            Grid {
                y: voll.kopfH * gr.u; columns: gr.m.k; spacing: 12 * gr.u
                Repeater {
                    model: gr.liste
                    Feld {
                        id: k
                        required property var modelData
                        readonly property string ber: modelData[0].split("/")[0]
                        readonly property var w: voll.wert(modelData[0])
                        readonly property var g: voll.grenzen[modelData[0]] || [Infinity, Infinity]
                        width: 300 * gr.u; height: 190 * gr.u; radius: 16 * gr.u; u: gr.u; farbe: voll.einst.farben[ber]; warnt: w[0] >= g[1]
                        Text { x: 20 * gr.u; y: 14 * gr.u; text: k.ber === "board" ? "Mainboard" : Teile.namen[k.ber]; color: k.farbe; font.pixelSize: 19 * gr.u; font.weight: Font.DemiBold }
                        Text { x: 20 * gr.u; y: 39 * gr.u; text: k.modelData[0].split("/")[1]; color: "#d5dce4"; font.pixelSize: 19 * gr.u }
                        Text { id: zahl; x: 20 * gr.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 2 * gr.u; width: Math.min(implicitWidth, 264 * gr.u - einheit.width - 9 * gr.u); text: isNaN(k.w[0]) ? "–" : voll.bedienung.komma(k.w[0], k.w[1]); color: k.w[0] >= k.g[1] ? "#ff5252" : k.w[0] >= k.g[0] ? "#ffb300" : "white"; font.pixelSize: 88 * gr.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20 }
                        Text { id: einheit; anchors.left: zahl.right; anchors.leftMargin: 9 * gr.u; anchors.baseline: zahl.baseline; text: k.modelData[1]; color: "#a9b4c0"; font.pixelSize: 30 * gr.u }
                    }
                }
            }
            Image { visible: voll.einst.logoDa; source: voll.einst.logo; anchors.right: parent.right; anchors.rightMargin: 10 * gr.u; y: 4 * gr.u; width: voll.einst.logoB * gr.u; height: voll.einst.logoH * gr.u; mipmap: true }
        }
    }
    Rectangle {
        id: hilfe
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 24
        width: text.width + 36; height: text.height + 20; radius: 10; color: "#f01a212c"
        Text { id: text; anchors.centerIn: parent; text: "Esc beendet das Vollbild   ·   Leertaste wechselt die Ansicht"; color: "#d5dce4"; font.pixelSize: 20 }
        Timer { interval: 5000; running: voll.visible; onTriggered: hilfe.visible = false }
    }
    MouseArea {
        anchors.fill: parent; hoverEnabled: true; cursorShape: ruhe.running ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: ruhe.restart()
        onDoubleClicked: voll.close()
        Timer { id: ruhe; interval: 3000; running: true }
    }
}
