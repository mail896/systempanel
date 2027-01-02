pragma Singleton
import QtQuick
import "../code/sprache.js" as Liste

// Oberfläche auf Deutsch oder Englisch. Im Programm stehen nur die deutschen Texte, übersetzt wird erst bei der Anzeige.
QtObject {
    property int wahl: 0      // 0 wie das System, 1 Deutsch, 2 Englisch
    readonly property bool en: wahl === 2 || wahl !== 1 && !Qt.locale().name.startsWith("de")
    function L(s) { return en ? Liste.hole(s) : s }
    function liste(l) { return en ? Array.from(l).map(x => Liste.hole(x)) : l }
    // Fertige Angaben für andere Panels und den Browser
    function alles(x) { if (!en || !x) return x; if (Array.isArray(x)) return x.map(alles); if (typeof x === "object") { const r = {}; for (const k in x) r[k] = ["id", "typ", "f", "fw", "fa", "fb", "farbe"].includes(k) ? x[k] : alles(x[k]); return r } return typeof x === "string" ? Liste.hole(x) : x }
}
