import QtQuick
import QtQuick.Layouts

// Verlauf zweier Messreihen. Ein Klick wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden.
Item {
    id: kurve
    property real u: 1
    property var a
    property var b
    property color farbeA
    property color farbeB
    property real fuellA: 0.16
    property real fuellB: 0
    property bool frei: false      // Höhe richtet sich nach dem größten Wert statt nach 100 %
    property var legende: []       // Namen von a und b
    property var alsText: null     // Funktion für die Angabe "Spitze"
    property int stufe: 0
    property real grenze: 100      // oberer Rand, wenn er nicht frei ist
    property string zusatz: ""
    readonly property string zone: "Kurve"
    readonly property real spitze: { a.takt; return frei ? Math.max(125000, ...a.werte(stufe).concat(b.werte(stufe)).filter(v => !isNaN(v))) : grenze }
    function weiter() { stufe = (stufe + 1) % 3 }
    onStufeChanged: bild.requestPaint()

    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 40 * u; Layout.preferredHeight: 60 * u
    Connections { target: kurve.b; function onTaktChanged() { bild.requestPaint() } }
    Canvas {
        id: bild
        anchors.fill: parent; anchors.topMargin: 17 * kurve.u
        onPaint: {
            const c = getContext("2d"), n = kurve.a.punkte[kurve.stufe]; c.reset()
            const zug = (p, farbe, fuell) => {
                if (p.length < 2) return
                c.beginPath(); p.forEach((q, i) => i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1]))
                c.strokeStyle = farbe; c.lineWidth = 1.8 * kurve.u; c.lineJoin = "round"; c.stroke()
                if (fuell > 0) { c.lineTo(p[p.length - 1][0], height); c.lineTo(p[0][0], height); c.closePath(); c.fillStyle = Qt.rgba(farbe.r, farbe.g, farbe.b, fuell); c.fill() }
            }
            const linie = (w, farbe, fuell) => {
                let p = []; const ab = n - w.length
                w.forEach((v, i) => { if (isNaN(v)) { zug(p, farbe, fuell); p = [] } else p.push([(ab + i) * width / (n - 1), height - 1.5 - Math.min(1, v / kurve.spitze) * (height - 3)]) })
                zug(p, farbe, fuell)
            }
            c.strokeStyle = "rgba(255,255,255,0.10)"; c.lineWidth = 1
            c.beginPath(); c.moveTo(0, height - 0.5); c.lineTo(width, height - 0.5); c.stroke()
            linie(kurve.a.werte(kurve.stufe), kurve.farbeA, kurve.fuellA); linie(kurve.b.werte(kurve.stufe), kurve.farbeB, kurve.fuellB)
        }
    }
    Row {
        spacing: 12 * kurve.u
        Text { textFormat: Text.PlainText; text: Sprache.t(["Letzte 2 Minuten", "Letzte Stunde", "Letzte 24 Stunden"][kurve.stufe]); color: "#93a0ad"; font.pixelSize: 11 * kurve.u }
        Repeater { model: kurve.legende; Text { textFormat: Text.PlainText; required property var modelData; required property int index; text: Sprache.t("● " + modelData); color: index ? kurve.farbeB : kurve.farbeA; font.pixelSize: 11 * kurve.u } }
    }
    Text { textFormat: Text.PlainText; anchors.right: parent.right; visible: !!kurve.zusatz || kurve.frei && kurve.spitze > 125000; text: Sprache.t(kurve.zusatz ? kurve.zusatz : kurve.alsText ? "Spitze " + kurve.alsText(kurve.spitze) + "/s" : ""); color: "#93a0ad"; font.pixelSize: 11 * kurve.u }
}
