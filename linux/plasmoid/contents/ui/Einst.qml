import QtQuick
import "../code/teile.js" as Teile

// Liest die Einstellungen des Miniprogramms
Item {
    id: root
    property var k                 // Plasmoid.configuration
    property var laufwerke: []
    visible: false
    readonly property var aus: Teile.neu(k.aus).concat(fehlt)
    property var fehlt: []         // was dieser Rechner nicht hat
    property var frei: ({})        // Bereiche aus Abbild.qml: oc, akku
    property var board; property var bedienung; property var wertVon: null
    // Fernanzeige: gesetzt, solange ein anderer Rechner gezeigt wird
    property bool fernAn: false; property var fern: null; property string fernStand: ""
    readonly property var fernDa: fern ? fern.bereiche.map(b => String(b.id)) : []
    readonly property var plan: fernAn ? fernDa : da
    function freiBereich(ber) { return fernAn ? (fern ? fern.bereiche.find(b => String(b.id) === ber) : null) : frei[ber] }
    readonly property var da: Teile.bereiche.filter(b => sicht(b + "/Bereich") && (b !== "oc" || k.ocAn) && (b !== "akku" || !!frei.akku))
    readonly property var farben: ({ cpu: f(k.farbeCpu, "cpu"), gpu: f(k.farbeGpu, "gpu"), netz: f(k.farbeNetz, "netz"), board: f(k.farbeBoard, "board"), oc: f(k.farbeOc, "oc"), akku: f(k.farbeAkku, "akku") })
    readonly property string name: fernAn ? [fern ? Teile.text(fern.rechner) : "", fernStand].filter(s => s).join("  ·  ") : !k.nameZeigen ? "" : k.rechnername || rechner
    property string rechner: "Mein PC"
    readonly property int logoMax: name ? 88 : 56   // höher würde das Logo Werte verdecken
    readonly property bool logoDa: mess.status === Image.Ready
    readonly property real logoB: logoDa ? Math.min(160, Math.min(logoMax, k.logoHoehe) * mess.implicitWidth / mess.implicitHeight) : 0
    readonly property real logoH: logoDa ? logoB * mess.implicitHeight / mess.implicitWidth : 0
    readonly property url logo: k.logo
    readonly property var grosse: Teile.sortiert(k.vollWerte && k.vollWerte.length ? Teile.werte.filter(w => Teile.neu(k.vollWerte).includes(w[0])) : Teile.werte.filter(w => w[2]), k.vollFolge)
    Image { id: mess; source: root.logo }
    function f(wert, ber) { return /^#[0-9a-fA-F]{6}$/.test(wert) ? wert : Teile.grund[ber] }
    function sicht(id) { return !aus.includes(id) }
    function sichtbar(ber, liste) { return liste.filter(t => sicht(ber + "/" + t)).length }
    function kacheln(ber) { return sichtbar(ber, Teile.kacheln[ber]) }
    function spalten(ber) { return Teile.spalten(kacheln(ber)) }
    function ringe(ber) { return sichtbar(ber, Teile.ringe[ber]) }
    readonly property var platten: laufwerke.filter(l => sicht("board/Platz:" + l.pfad))
    // Verlauf der letzten zwei Minuten für die großen Werte
    property var reihen: ({})
    property int zaehler: 0
    function merke() { zaehler++; for (const x of Teile.werte) { const v = wertVon ? wertVon(x[0])[0] : NaN; reihen[x[0]] = (reihen[x[0]] || []).concat([v]).slice(-1800) } }
    // Fasst die Messungen (alle zwei Sekunden) zu 60 Schritten zusammen, je Schritt der größte Wert; feste Einteilung, damit nichts flimmert
    function faecher(l) { const je = [1, 2, 5, 15, 60][Math.max(0, Math.min(4, k.vollVerlauf))] / 2, letzt = Math.floor((zaehler - 1) / je), r = new Array(60).fill(NaN), da = new Array(60).fill(false)
        l.forEach((v, i) => { const n = 59 - letzt + Math.floor((zaehler - l.length + i) / je); if (n < 0 || n > 59) return; da[n] = true; if (!isNaN(v) && !(r[n] >= v)) r[n] = v })
        for (let n = 1; n < 59; n++) if (!da[n] && da[n - 1] && da[n + 1]) r[n] = (r[n - 1] + r[n + 1]) / 2
        return r }
    function oben(id) { return Math.max(100, grenzen[id] ? grenzen[id][1] + 8 : 0) }
    function linien(x) { const g = grenzen[x[0]]; return g && k.vollLinien ? g.map(v => (v - 20) / (oben(x[0]) - 20)) : [] }
    // Lüfter der Grafikkarte: U/min, wenn der Treiber sie liefert, sonst Prozent
    function einheit(x) { return x[0] === "gpu/Lüfter" && bedienung && bedienung.gpu.dreh >= 0 ? "U/min" : x[1] }
    // Name in der Kachel: Vorgabe, Kurzform oder Modell
    function kachelname(ber) { if (ber === "board") return "Mainboard"; const n = ber === "cpu" ? k.vollNameCpu : ber === "gpu" ? k.vollNameGpu : 0; return n === 1 ? ber.toUpperCase() : n === 2 && bedienung ? (ber === "cpu" ? bedienung.cpu.name : bedienung.gpu.kartenName) : Teile.namen[ber] }
    function linie(x) { const l = faecher(reihen[x[0]] || []), grad = x[1] === "°C", von = grad ? 20 : 0, bis = grad ? oben(x[0]) : einheit(x) === "%" ? 100 : Math.max(1e-9, ...l.filter(v => !isNaN(v))) * 1.15; return l.map(v => isNaN(v) ? null : Math.round(Math.max(0, Math.min(1, (v - von) / (bis - von))) * 1000) / 1000) }
    readonly property var grenzen: ({ "cpu/Temperatur": [k.warnCpu - 12, k.warnCpu], "gpu/Temperatur": [k.warnGpu - 12, k.warnGpu], "board/Spannungswandler": [k.warnVrm - 15, k.warnVrm], "board/SSD": [k.warnSsd - 10, k.warnSsd] })
    // Ein großer Einzelwert als fertige Angabe
    function gross(x) { const p = x[0].split("/"), w = wertVon ? wertVon(x[0]) : [NaN, 0], g = grenzen[x[0]] || [Infinity, Infinity], netz = x[0] === "akku/Leistung" && board && board.akku && board.akku.netz; return { titel: kachelname(p[0]), art: p[1], w: isNaN(w[0]) ? "–" : netz ? "Netzteil" : bedienung.komma(w[0], w[1]), e: netz ? "" : einheit(x), f: farben[p[0]], fw: w[0] >= g[1] ? "#ff5252" : w[0] >= g[0] ? "#ffb300" : "#ffffff", rot: w[0] >= g[1], g: linien(x), v: linie(x) } }
    // Jeder Wert, den der Rechner liefert, für „Alles“ im Laberdeck
    readonly property var alleFertig: { if (fernAn) return grosseFertig; if (bedienung) bedienung.takt; return Teile.sortiert(Teile.werte, k.vollFolge).filter(x => !fehlt.includes(x[0]) && (x[0].indexOf("akku") !== 0 || frei.akku) && wertVon && !isNaN(wertVon(x[0])[0])).map(x => gross(x)) }
    readonly property var grosseFertig: { if (fernAn) return fern && Array.isArray(fern.gross) ? fern.gross.slice(0, 30) : []; if (bedienung) bedienung.takt; return grosse.filter(x => !fehlt.includes(x[0]) && (x[0].indexOf("akku") !== 0 || frei.akku)).map(x => gross(x)) }
    function hoehe(ber) { if (fernAn || ber === "oc" || ber === "akku") return Teile.freiHoehe(freiBereich(ber)); return Teile.hoehe(ber, aus, platten.length) }
}
