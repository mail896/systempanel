import QtQuick

// Messreihe in drei Stufen: 2 Minuten, 1 Stunde, 24 Stunden. Lücken (Ruhezustand) sind NaN.
QtObject {
    property bool spitzen: false   // Netzwerk: höchster Wert je Abschnitt, sonst Mittelwert
    readonly property var punkte: [60, 120, 288]
    readonly property var laenge: [2, 30, 300]
    property int takt: 0           // zählt mit, damit die Kurve neu gezeichnet wird
    property var fertig: [[], [], []]
    property var fach: [null, { nr: 0, summe: 0, zahl: 0, hoch: 0 }, { nr: 0, summe: 0, zahl: 0, hoch: 0 }]

    function fest(w) { fertig = [w.map(v => v === null ? NaN : Number(v)).slice(-60), [], []]; takt++ }   // empfangene Werte der Fernanzeige
    function wert(f) { return spitzen ? f.hoch : f.summe / f.zahl }
    function neu(v, zeit) {
        if (zeit === undefined) zeit = Date.now() / 1000
        fertig[0] = fertig[0].concat([v]).slice(-60)
        for (let i = 1; i < 3; i++) {
            const nr = Math.floor(zeit / laenge[i]); let f = fach[i]
            if (f.zahl && nr !== f.nr) {
                const luecke = Math.max(0, Math.min(punkte[i], nr - f.nr - 1))
                fertig[i] = fertig[i].concat([wert(f)], Array(luecke).fill(NaN)).slice(1 - punkte[i])
                f = { nr: nr, summe: 0, zahl: 0, hoch: 0 }
            }
            fach[i] = { nr: nr, summe: f.summe + v, zahl: f.zahl + 1, hoch: Math.max(f.hoch, v) }
        }
        takt++
    }
    function werte(i) { return i === 0 || !fach[i].zahl ? fertig[i] : fertig[i].concat([wert(fach[i])]) }
}
