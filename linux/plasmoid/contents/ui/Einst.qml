import QtQuick
import "../code/teile.js" as Teile

// Liest die Einstellungen des Miniprogramms
Item {
    id: root
    property var k                 // Plasmoid.configuration
    property var laufwerke: []
    visible: false
    readonly property var aus: k.aus ? Array.from(k.aus) : []
    readonly property var da: Teile.bereiche.filter(b => sicht(b + "/Bereich"))
    readonly property var farben: ({ cpu: f(k.farbeCpu, "cpu"), gpu: f(k.farbeGpu, "gpu"), netz: f(k.farbeNetz, "netz"), board: f(k.farbeBoard, "board") })
    readonly property string name: !k.nameZeigen ? "" : k.rechnername || rechner
    property string rechner: "Mein PC"
    readonly property int logoMax: k.nameZeigen ? 88 : 56   // höher würde das Logo Werte verdecken
    readonly property bool logoDa: mess.status === Image.Ready
    readonly property real logoB: logoDa ? Math.min(160, Math.min(logoMax, k.logoHoehe) * mess.implicitWidth / mess.implicitHeight) : 0
    readonly property real logoH: logoDa ? logoB * mess.implicitHeight / mess.implicitWidth : 0
    readonly property url logo: k.logo
    readonly property var grosse: k.vollWerte && k.vollWerte.length ? Teile.werte.filter(w => Array.from(k.vollWerte).includes(w[0])) : Teile.werte.filter(w => w[2])
    Image { id: mess; source: root.logo }
    function f(wert, ber) { return /^#[0-9a-fA-F]{6}$/.test(wert) ? wert : Teile.grund[ber] }
    function sicht(id) { return !aus.includes(id) }
    function sichtbar(ber, liste) { return liste.filter(t => sicht(ber + "/" + t)).length }
    function kacheln(ber) { return sichtbar(ber, Teile.kacheln[ber]) }
    function spalten(ber) { return Teile.spalten(kacheln(ber)) }
    function ringe(ber) { return sichtbar(ber, Teile.ringe[ber]) }
    readonly property var platten: laufwerke.filter(l => sicht("board/Platz:" + l.pfad))
    function hoehe(ber) { return Teile.hoehe(ber, aus, platten.length) }
}
