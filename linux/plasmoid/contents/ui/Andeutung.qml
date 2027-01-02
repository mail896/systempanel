import QtQuick

// Zarte Linie hinter einem großen Wert; w enthält bis zu 60 Werte von 0 bis 1
Canvas {
    id: bild
    property var w: []
    property var g: []      // Grenzen (orange, rot) auf derselben Skala
    property color farbe
    property real u: 1
    onWChanged: requestPaint()
    onGChanged: requestPaint()
    onFarbeChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), ab = 60 - w.length; c.reset(); c.beginPath(); c.roundedRect(0, -40 * u, width, height + 40 * u, 15 * u, 15 * u); c.clip(); g.forEach((v, i) => { if (!(v > 0 && v <= 1)) return; const y = height - 2 - v * (height - 4); c.beginPath(); c.moveTo(0, y); c.lineTo(width, y); c.strokeStyle = i ? "rgba(255,82,82,0.5)" : "rgba(255,179,0,0.5)"; c.lineWidth = 1; c.stroke() }); let p = []   // unten rund wie die Kachel
        const zug = () => { if (p.length > 1) { c.beginPath(); p.forEach((q, i) => i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1])); c.strokeStyle = Qt.rgba(farbe.r, farbe.g, farbe.b, 0.38); c.lineWidth = 2 * u; c.lineJoin = "round"; c.stroke(); c.lineTo(p[p.length - 1][0], height); c.lineTo(p[0][0], height); c.closePath(); c.fillStyle = Qt.rgba(farbe.r, farbe.g, farbe.b, 0.10); c.fill() } p = [] }
        w.forEach((v, i) => { if (typeof v !== "number" || isNaN(v)) zug(); else p.push([(ab + i) * width / 59, height - 2 - Math.max(0, Math.min(1, v)) * (height - 4)]) }); zug()
    }
}
