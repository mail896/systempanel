import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5
import "../code/teile.js" as Teile

// Vollbild: alle Bereiche nebeneinander oder wenige sehr große Werte
Window {
    id: voll
    property var cpu; property var gpu; property var netz; property var board; property var bedienung; property var einst
    property bool schoner: false   // als Bildschirmschoner gestartet: jede Eingabe beendet ihn
    signal abgelaufen()
    readonly property bool gross: schoner ? einst.k.schonerGross : einst.k.vollGross
    readonly property int design: einst.k.vollDesign   // 0 Standard, 1 Laberdeck, 2 Hell
    property bool punkt: true
    property string zeit: ""
    // Laufzeit neben der Uhrzeit; bei der Fernanzeige die des entfernten Rechners
    readonly property string dauer: !einst.k.vollLaufzeit ? "" : einst.fernAn ? (einst.fern && einst.fern.an ? Teile.text(einst.fern.an) : "") : cpu && cpu.betrieb > 0 ? cpu.dauer(cpu.betrieb) : ""
    readonly property string lauf: dauer ? "Uptime " + dauer : ""
    readonly property real kopfH: einst.name || zeit || lauf ? 34 : 0
    function stelle() { punkt = new Date().getSeconds() % 2 === 0; zeit = einst.k.vollUhr ? Qt.formatTime(new Date(), "HH:mm") : "" }
    Component.onCompleted: stelle()
    Timer { interval: 1000; running: voll.visible; repeat: true; onTriggered: voll.stelle() }
    Timer { interval: voll.einst.k.schonerEnde * 60000; running: voll.schoner && voll.einst.k.schonerEnde > 0; onTriggered: { voll.abgelaufen(); voll.close() } }
    signal zu()
    title: Sprache.t("Systempanel Vollbild"); color: "#090d13"; flags: Qt.Window | Qt.FramelessWindowHint
    onClosing: zu()
    function wechseln() { einst.k.vollGross = !gross }
    // Der Bildschirm bleibt an, solange das Vollbild offen ist: je eine Minute, damit nach dem Schließen nichts übrig bleibt
    property int wachNr: 1
    Timer { interval: 55000; running: voll.visible && voll.einst.k.vollWach; repeat: true; onTriggered: voll.wachNr++ }
    P5.DataSource { engine: "executable"; connectedSources: voll.visible && voll.einst.k.vollWach ? ["kde-inhibit --power --screenSaver sleep 65 # " + voll.wachNr] : []; onNewData: q => disconnectSource(q) }

    Component { id: umkehr; Umkehr {} }
    Rectangle { anchors.fill: parent; layer.enabled: voll.design === 2; layer.effect: umkehr; gradient: Gradient { GradientStop { position: 0; color: "#121923" } GradientStop { position: 1; color: "#05080c" } } }
    Item {
        id: blatt
        layer.enabled: voll.design === 2; layer.effect: umkehr
        property int minute: 0
        focus: true
        anchors.fill: parent
        Keys.onPressed: e => { if (voll.schoner) voll.close(); else if (e.key === Qt.Key_Escape || e.key === Qt.Key_F11) voll.close(); else if (e.key === Qt.Key_Space) voll.wechseln() }
        Timer { interval: 60000; running: voll.visible && voll.einst.k.vollWandern; repeat: true; onTriggered: blatt.minute = (blatt.minute + 1) % 8 }
        transform: Translate { x: voll.einst.k.vollWandern ? [0, 6, 8, 6, 0, -6, -8, -6][blatt.minute] : 0; y: voll.einst.k.vollWandern ? [-6, -4, 0, 4, 6, 4, 0, -4][blatt.minute] : 0 }   // gegen Einbrennen

        // ---- Laberdeck ----
        Rectangle { anchors.fill: parent; anchors.margins: -10; color: "#05070b"; visible: voll.design === 1 }
        Loader { anchors.fill: parent; active: voll.design === 1; sourceComponent: Laberdeck { werte: voll.gross ? voll.einst.grosseFertig : voll.einst.alleFertig; name: voll.einst.fernAn ? (voll.einst.fern ? Teile.text(voll.einst.fern.rechner) : "") : voll.einst.name; zeit: voll.zeit; punkt: voll.punkt; zeigBits: voll.einst.k.vollBits; lauf: voll.lauf; fern: voll.einst.fernAn; logo: voll.einst.logoDa ? voll.einst.logo : "" } }

        // ---- Alles ----
        Item {
            id: alles
            visible: !voll.gross && voll.design !== 1
            readonly property var v: Teile.verteile(voll.einst.plan, voll.einst.plan.map(b => voll.einst.hoehe(b)), voll.width * 0.97, voll.height * 0.96, voll.kopfH)
            readonly property real u: v.u
            readonly property real natur: Math.max(...v.plan.map(s => s.reduce((a, b) => a + voll.einst.hoehe(b) + 23, 10 * (s.length - 1))))
            readonly property real spalteH: Math.max(natur, voll.height * 0.96 / u - voll.kopfH) * u
            readonly property real b: Math.max(380, (voll.width * 0.97 / u + 10) / Math.max(1, v.plan.length) - 10)   // Höhe ausnutzen
            width: (v.plan.length * (b + 10) - 10) * u; height: spalteH + voll.kopfH * u; anchors.centerIn: parent
            Kopfname { x: 5 * alles.u; u: alles.u; einst: voll.einst; zeit: voll.zeit; punkt: voll.punkt; lauf: voll.lauf; breite: parent.width - (20 + voll.einst.logoB) * alles.u }
            Row {
                y: voll.kopfH * alles.u; spacing: 10 * alles.u
                Repeater {
                    model: alles.v.plan
                    ColumnLayout {
                        id: sp
                        required property var modelData
                        required property int index
                        width: alles.b * alles.u; height: alles.spalteH; spacing: 10 * alles.u
                        Repeater {
                            model: sp.modelData
                            Feld {
                                id: feld
                                required property string modelData
                                required property int index
                                readonly property string ber: modelData
                                readonly property bool dehnbar: generisch ? !!(fb && (fb.teile || []).some(t => t.typ === "kurve")) : ber !== "board" && voll.einst.sicht(ber + "/Kurve")
                                Layout.fillWidth: true; Layout.fillHeight: dehnbar; Layout.minimumHeight: (voll.einst.hoehe(ber) + 23) * alles.u; Layout.preferredHeight: Layout.minimumHeight
                                u: alles.u; readonly property var fb: voll.einst.freiBereich(ber); readonly property bool generisch: voll.einst.fernAn || ber === "oc" || ber === "akku"
                                farbe: generisch ? Teile.farbe(fb ? fb.farbe : "") : voll.einst.farben[ber]; warnt: generisch ? !!(fb && fb.warn) : !!voll.bedienung.warnung(ber)
                                Loader {
                                    anchors.fill: parent; anchors.margins: 11 * alles.u
                                    Component.onCompleted: feld.generisch ? setSource("FernBereich.qml", { bereich: feld.fb }) : setSource({ cpu: "AbschnittCpu.qml", gpu: "AbschnittGpu.qml", netz: "AbschnittNetz.qml", board: "AbschnittBoard.qml" }[feld.ber], { daten: voll[feld.ber], einst: voll.einst })
                                    onLoaded: { item.u = Qt.binding(() => alles.u); if (feld.generisch) item.bereich = Qt.binding(() => feld.fb); else item.warnung = Qt.binding(() => voll.bedienung.warnung(feld.ber)); item.rand = Qt.binding(() => sp.index === alles.v.plan.length - 1 && feld.index === 0 && voll.einst.logoDa ? voll.einst.logoB + 6 : 0) }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true; Layout.preferredHeight: 0; visible: voll.einst.fernAn ? !sp.modelData.some(b => ((voll.einst.freiBereich(b) || {}).teile || []).some(t => t.typ === "kurve")) : !sp.modelData.some(b => !Teile.ohneKurve.includes(b) && voll.einst.sicht(b + "/Kurve")) }
                    }
                }
            }
            Image { visible: voll.einst.logoDa; source: voll.einst.logo; anchors.right: parent.right; anchors.rightMargin: 10 * alles.u; y: 4 * alles.u; width: voll.einst.logoB * alles.u; height: voll.einst.logoH * alles.u; mipmap: true; layer.enabled: voll.design === 2; layer.effect: umkehr }
        }

        // ---- Nur die wichtigsten Werte ----
        Item {
            id: gr
            visible: voll.gross && voll.design !== 1
            readonly property var liste: voll.einst.grosseFertig
            readonly property var m: { const n = Math.max(1, liste.length); let best = 0, k = 1; for (let i = 1; i <= n; i++) { if (Teile.einzeln(n, i)) continue; const u = Math.min(voll.width * 0.97 / (i * 312 - 12), voll.height * 0.96 / (Math.ceil(n / i) * 202 - 12 + voll.kopfH)); if (u > best + 0.001) { best = u; k = i } } return { u: best, k: k } }
            readonly property real u: m.u
            readonly property real ganz: voll.width * 0.97 / u
            readonly property int zeilen: Math.ceil(Math.max(1, liste.length) / m.k)
            readonly property real h: Math.max(190, (voll.height * 0.96 / u - voll.kopfH + 12) / zeilen - 12)   // Kacheln wachsen in die Höhe
            width: ganz * u; height: (zeilen * (h + 12) - 12 + voll.kopfH) * u; anchors.centerIn: parent
            Kopfname { x: 5 * gr.u; u: gr.u; einst: voll.einst; zeit: voll.zeit; punkt: voll.punkt; lauf: voll.lauf; breite: parent.width - (20 + voll.einst.logoB) * gr.u }
            Item {
                y: voll.kopfH * gr.u
                Repeater {
                    model: gr.liste.length
                    Feld {
                        id: k
                        required property int index
                        readonly property var w: gr.liste[index] || ({})
                        readonly property var p: Teile.platz(index, gr.liste.length, gr.m.k)
                        readonly property real b: (gr.ganz + 12) / p.c - 12   // jede Reihe nutzt die volle Breite
                        x: p.s * (b + 12) * gr.u; y: p.z * (gr.h + 12) * gr.u
                        width: b * gr.u; height: gr.h * gr.u; radius: 16 * gr.u; u: gr.u; farbe: Teile.farbe(w.f); warnt: !!w.rot
                        Andeutung { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 1; height: gr.h * 0.62 * gr.u; u: gr.u; farbe: k.f; w: Array.isArray(k.w.v) ? k.w.v.slice(-60) : []; g: Array.isArray(k.w.g) ? k.w.g.slice(0, 2).map(Number) : [] }
                        Text { textFormat: Text.PlainText; x: 20 * gr.u; y: 14 * gr.u; text: Sprache.t(Teile.text(k.w.titel)); width: (k.b - 40) * gr.u; color: k.farbe; font.pixelSize: 19 * gr.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                        Text { textFormat: Text.PlainText; x: 20 * gr.u; y: 39 * gr.u; text: Sprache.t(Teile.text(k.w.art)); color: "#d5dce4"; font.pixelSize: 19 * gr.u }
                        // Fester Platz für die Zahl (Drehzahlen vier Stellen, sonst zwei), rechtsbündig: Größe und Einheit bleiben stehen
                        TextMetrics { id: mass; text: Sprache.t(Teile.text(k.w.e) === "U/min" && Teile.text(k.w.w).length < 6 ? "8.888" : Teile.text(k.w.w).length < 2 ? "88" : Teile.text(k.w.w)); font.pixelSize: 88; font.weight: Font.DemiBold }
                        Text { textFormat: Text.PlainText; id: zahl; width: Math.max(implicitWidth, mass.advanceWidth * 1.02 * font.pixelSize / 88); horizontalAlignment: Text.AlignRight; x: 20 * gr.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 2 * gr.u; text: Sprache.t(Teile.text(k.w.w)); color: Teile.farbe(k.w.fw); font.pixelSize: Math.max(20, 88 * Math.min(gr.u, ((k.b - 36) * gr.u - einheit.width - 9 * gr.u) / Math.max(1, mass.advanceWidth * 1.02))); font.weight: Font.DemiBold }
                        Text { textFormat: Text.PlainText; id: einheit; anchors.left: zahl.right; anchors.leftMargin: 9 * gr.u; anchors.baseline: zahl.baseline; text: Sprache.t(Teile.text(k.w.e)); color: "#a9b4c0"; font.pixelSize: 30 * gr.u }
                    }
                }
            }
            Image { visible: voll.einst.logoDa; source: voll.einst.logo; anchors.right: parent.right; anchors.rightMargin: 10 * gr.u; y: 4 * gr.u; width: voll.einst.logoB * gr.u; height: voll.einst.logoH * gr.u; mipmap: true; layer.enabled: voll.design === 2; layer.effect: umkehr }
        }
    }
    Rectangle {
        id: hilfe
        visible: !voll.schoner
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 24
        width: text.width + 36; height: text.height + 20; radius: 10; color: "#f01a212c"
        Text { textFormat: Text.PlainText; id: text; anchors.centerIn: parent; text: Sprache.t("Esc beendet das Vollbild   ·   Leertaste wechselt die Ansicht"); color: "#d5dce4"; font.pixelSize: 20 }
        Timer { interval: 5000; running: voll.visible; onTriggered: hilfe.visible = false }
    }
    MouseArea {
        anchors.fill: parent; hoverEnabled: true; cursorShape: !voll.schoner && ruhe.running ? Qt.ArrowCursor : Qt.BlankCursor
        property point erst: Qt.point(-1, -1)
        onPositionChanged: m => { if (voll.schoner) { if (erst.x < 0) erst = Qt.point(m.x, m.y); else if (Math.abs(m.x - erst.x) + Math.abs(m.y - erst.y) > 4) voll.close() } else ruhe.restart() }
        onPressed: if (voll.schoner) voll.close()
        onWheel: w => { if (voll.schoner) voll.close(); else w.accepted = false }
        onDoubleClicked: voll.close()
        Timer { id: ruhe; interval: 3000; running: true }
    }
}
