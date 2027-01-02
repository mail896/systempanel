import QtQuick
import QtQuick.Layouts
import "../code/teile.js" as Teile

// Zeichnet einen Bereich aus fertigen Angaben: Fernanzeige, Übertakten und Akku
ColumnLayout {
    id: ab
    property var bereich: ({})
    property real u: 1
    property real rand: 0
    readonly property var b: bereich || ({})
    readonly property var teile: b.teile || []
    readonly property string ber: String(b.id || "")
    readonly property string zone: "Bereich"
    readonly property color farbe: Teile.farbe(b.farbe)
    readonly property var warnung: b.warn ? { kurz: Teile.text(b.unter).replace(/^⚠ /, "") } : null
    spacing: 9 * u

    Kopf { u: ab.u; farbe: ab.farbe; rand: ab.rand; warnung: ab.warnung; titel: Teile.text(ab.b.titel); unter: Teile.text(ab.b.unter) }
    Repeater {
        model: Math.min(20, ab.teile.length)
        Loader {
            required property int index
            readonly property var t: ab.teile[index] || ({})
            readonly property var d: Array.isArray(t.d) ? t.d : []
            Layout.fillWidth: true; Layout.fillHeight: t.typ === "kurve"; Layout.minimumHeight: t.typ === "kurve" ? 60 * ab.u : -1
            sourceComponent: ({ ringe: cRinge, kerne: cKerne, kacheln: cKacheln, raten: cRaten, balken: cBalken, kurve: cKurve })[t.typ] || null
        }
    }
    Component { id: cRinge
        Item {
            id: ringe; readonly property var d: parent ? parent.d : []
            implicitHeight: 117.9 * ab.u
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: (ringe.d.length === 2 ? 70 : 14) * ab.u
                Repeater { model: Math.min(4, ringe.d.length); Ring { required property int index; readonly property var w: ringe.d[index] || ({}); u: ab.u * 0.88; width: 112 * ab.u; height: implicitHeight; titel: Teile.text(w.t); einheit: Teile.text(w.e); wert: Teile.text(w.w); farbe: Teile.farbe(w.f); anteil: Number(w.a) || 0 } } } }
    }
    Component { id: cKerne
        Row {
            id: k; readonly property var d: parent ? parent.d.slice(0, 128) : []
            height: 28 * ab.u; spacing: Math.min(5 * ab.u, width / Math.max(1, d.length) * 0.25)
            Repeater { model: k.d.length; Rectangle { required property int index; readonly property real w: Math.max(0, Math.min(100, Number(k.d[index]) || 0)); width: (k.width - (k.d.length - 1) * k.spacing) / k.d.length; height: 28 * ab.u; radius: Math.min(3 * ab.u, width / 2); color: Qt.rgba(1, 1, 1, 0.08)
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius; height: Math.max(3 * ab.u, parent.height * parent.w / 100); color: parent.w >= 90 ? "#ff5252" : parent.w >= 60 ? "#ffb300" : ab.farbe } } }
        }
    }
    Component { id: cKacheln
        GridLayout {
            id: g; readonly property var d: parent ? parent.d.slice(0, 60) : []
            columns: Teile.spalten(d.length); rowSpacing: 7 * ab.u; columnSpacing: 8 * ab.u
            Repeater { model: g.d.length; Kachel { required property int index; readonly property var w: g.d[index] || ({}); u: ab.u; titel: Teile.text(w.t); wert: Teile.text(w.w); farbe: Teile.farbe(w.f) } }
        }
    }
    Component { id: cRaten
        RowLayout {
            id: g; readonly property var d: parent ? parent.d.slice(0, 4) : []
            spacing: 8 * ab.u
            Repeater { model: g.d.length; Rectangle { id: k; required property int index; readonly property var w: g.d[index] || ({}); readonly property color f: Teile.farbe(w.f); Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 68 * ab.u; radius: 10 * ab.u; color: Qt.rgba(f.r, f.g, f.b, 0.10)
                Column { anchors.verticalCenter: parent.verticalCenter; x: 14 * ab.u; width: parent.width - 2 * x; spacing: 1
                    Text { textFormat: Text.PlainText; text: Sprache.t(Teile.text(k.w.t)); color: k.f; font.pixelSize: 12 * ab.u }
                    Text { textFormat: Text.PlainText; width: parent.width; text: Sprache.t(Teile.text(k.w.w)); color: "white"; font.pixelSize: 20 * ab.u; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                    Text { textFormat: Text.PlainText; width: parent.width; text: Sprache.t(Teile.text(k.w.u)); color: "#93a0ad"; font.pixelSize: 11 * ab.u; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 6 } } } }
        }
    }
    Component { id: cBalken
        Column {
            id: g; readonly property var d: parent ? parent.d.slice(0, 30) : []
            spacing: 9 * ab.u
            Repeater { model: g.d.length; Column { id: k; required property int index; readonly property var w: g.d[index] || ({}); width: g.width; spacing: 5 * ab.u
                Item { width: parent.width; height: 16 * ab.u
                    Text { textFormat: Text.PlainText; id: re; anchors.right: parent.right; text: Sprache.t(Teile.text(k.w.r)); color: "white"; font.pixelSize: 13 * ab.u; font.weight: Font.DemiBold }
                    Text { textFormat: Text.PlainText; width: parent.width - re.width - 8 * ab.u; text: Sprache.t(Teile.text(k.w.t)); color: "#d5dce4"; font.pixelSize: 13 * ab.u; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 6 } }
                Rectangle { width: parent.width; height: 8 * ab.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.10); Rectangle { height: parent.height; radius: height / 2; width: Math.max(height, parent.width * Math.max(0, Math.min(1, Number(k.w.a) || 0))); color: Teile.farbe(k.w.f) } }
                Text { textFormat: Text.PlainText; visible: !!k.w.u; text: Sprache.t(Teile.text(k.w.u)); color: "#93a0ad"; font.pixelSize: 11 * ab.u } } }
        }
    }
    Component { id: cKurve
        Kurve {
            id: k; readonly property var t: parent ? parent.t : ({})
            u: ab.u; a: Verlauf { id: va } b: Verlauf { id: vb }
            farbeA: Teile.farbe(t.fa); farbeB: Teile.farbe(t.fb); grenze: Number(t.max) > 0 ? Number(t.max) : 100; zusatz: Teile.text(t.text); legende: [t.na, t.nb].filter(x => x).map(Teile.text)
            onTChanged: { va.fest(Array.isArray(t.a) ? t.a : []); vb.fest(Array.isArray(t.b) ? t.b : []) }
            Component.onCompleted: { va.fest(Array.isArray(t.a) ? t.a : []); vb.fest(Array.isArray(t.b) ? t.b : []) }
        }
    }
}
