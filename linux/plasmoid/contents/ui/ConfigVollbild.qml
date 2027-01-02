import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../code/teile.js" as Teile

KCM.SimpleKCM {
    id: seite
    property alias cfg_vollGross: gross.checked
    property var cfg_vollWerte: []
    property int cfg_vollSchirm
    property alias cfg_vollWach: wach.checked
    property alias cfg_vollWandern: wandern.checked
    property alias cfg_vollUhr: uhr.checked
    property alias cfg_vollLaufzeit: lauf.checked
    property alias cfg_vollDesign: design.currentIndex
    property alias cfg_vollBits: bits.checked
    property var cfg_vollFolge: []
    property alias cfg_vollNameCpu: nameCpu.currentIndex
    property alias cfg_vollNameGpu: nameGpu.currentIndex
    function fuelle() { folge.clear(); for (const w of Teile.sortiert(Teile.werte.filter(x => werte.includes(x[0])), cfg_vollFolge)) { const p = w[0].split("/"); folge.append({ kennung: w[0], text: Sprache.t((p[0] === "board" ? "" : Teile.namen[p[0]] + ": ") + p[1]) }) } }
    onWerteChanged: fuelle()
    Component.onCompleted: fuelle()
    ListModel { id: folge }
    property alias cfg_vollVerlauf: dauer.currentIndex
    property alias cfg_vollLinien: linien.checked
    property alias cfg_schonerAn: an.checked
    property alias cfg_schonerNach: nach.value
    property alias cfg_schonerEnde: ende.value
    property alias cfg_schonerGross: sgross.checked
    readonly property var werte: cfg_vollWerte && cfg_vollWerte.length ? Teile.neu(cfg_vollWerte) : Teile.vorgabe
    footer: Fuss {}
    Kirigami.FormLayout {
        QQC2.Label { text: Sprache.t("Starten: Rechtsklick auf das Panel, „Vollbild“. Esc oder Doppelklick beendet, die Leertaste wechselt die Ansicht."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
        QQC2.ComboBox { id: design; Kirigami.FormData.label: Sprache.t("Design:"); model: Sprache.liste(["Standard", "Laberdeck", "Hell"]) }
        QQC2.CheckBox { id: bits; visible: design.currentIndex === 1; text: Sprache.t("Laufende Bits zeigen") }
        QQC2.Label { visible: bits.visible; text: Sprache.t("Die Bits sind echt: Es sind die angezeigten Messwerte als Binärzahlen, in der Reihenfolge der Kacheln. 00110100 heißt zum Beispiel 52. Kommastellen sind gerundet, Werte ab 256 brauchen 16 Stellen. Der helle Wert wechselt alle drei Sekunden."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
        QQC2.RadioButton { Kirigami.FormData.label: Sprache.t("Ansicht:"); text: Sprache.t("Alles"); checked: !gross.checked }
        QQC2.RadioButton { id: gross; text: Sprache.t("Nur die wichtigsten Werte") }
        GridLayout {
            visible: gross.checked; columns: 2; columnSpacing: Kirigami.Units.gridUnit
            Repeater { model: Teile.werte; QQC2.CheckBox { required property var modelData; readonly property var p: modelData[0].split("/"); text: Sprache.t((p[0] === "board" ? "" : Teile.namen[p[0]] + ": ") + p[1]); checked: seite.werte.includes(modelData[0]); onToggled: { const a = seite.werte.filter(x => x !== modelData[0]); if (checked) a.push(modelData[0]); seite.cfg_vollWerte = a } } }
        }
        Item {
            id: liste
            objectName: "reihenfolge"
            readonly property real zeile: Kirigami.Units.gridUnit * 1.9
            property int zieht: -1
            visible: gross.checked; Kirigami.FormData.label: Sprache.t("Reihenfolge (ziehen):"); Kirigami.FormData.labelAlignment: Qt.AlignTop
            implicitWidth: Kirigami.Units.gridUnit * 18; implicitHeight: folge.count * zeile
            function nimm(y) { zieht = Math.max(0, Math.min(folge.count - 1, Math.floor(y / zeile))) }
            function schiebe(y) { const n = Math.max(0, Math.min(folge.count - 1, Math.floor(y / zeile))); if (zieht >= 0 && n !== zieht) { folge.move(zieht, n, 1); zieht = n } }
            function fertig() { if (zieht < 0) return; zieht = -1; const l = []; for (let i = 0; i < folge.count; i++) l.push(folge.get(i).kennung); seite.cfg_vollFolge = l }
            Repeater {
                model: folge
                Rectangle {
                    required property int index
                    required property string text
                    y: index * liste.zeile; width: liste.width; height: liste.zeile - 3; radius: 5
                    color: index === liste.zieht ? Kirigami.Theme.highlightColor : Kirigami.Theme.alternateBackgroundColor
                    Kirigami.Icon { id: griff; source: "handle-sort"; width: Kirigami.Units.iconSizes.small; height: width; x: 8; anchors.verticalCenter: parent.verticalCenter }
                    QQC2.Label { text: Sprache.t(parent.text); anchors.left: griff.right; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; color: parent.index === liste.zieht ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                }
            }
            MouseArea { anchors.fill: parent; preventStealing: true; cursorShape: Qt.SizeVerCursor; onPressed: m => liste.nimm(m.y); onPositionChanged: m => liste.schiebe(m.y); onReleased: liste.fertig(); onCanceled: liste.fertig() }
        }
        QQC2.Button { visible: gross.checked; text: Sprache.t("Vorgegebene Reihenfolge"); onClicked: { seite.cfg_vollFolge = []; seite.fuelle() } }
        QQC2.ComboBox { id: nameCpu; visible: gross.checked; Kirigami.FormData.label: Sprache.t("Namen in den Kacheln:"); model: Sprache.liste(["Prozessor", "CPU", "Modell"]) }
        QQC2.ComboBox { id: nameGpu; visible: gross.checked; model: Sprache.liste(["Grafikkarte", "GPU", "Modell"]) }
        QQC2.ComboBox { visible: Qt.application.screens.length > 1; Kirigami.FormData.label: Sprache.t("Bildschirm:"); model: Sprache.liste(["Wo das Panel liegt"].concat(Array.from(Qt.application.screens).map(s => s.name))); currentIndex: Math.min(seite.cfg_vollSchirm, count - 1); onActivated: i => seite.cfg_vollSchirm = i }
        QQC2.ComboBox { id: dauer; Kirigami.FormData.label: Sprache.t("Verlauf in den Kacheln:"); model: Sprache.liste(["1 Minute", "2 Minuten", "5 Minuten", "15 Minuten", "1 Stunde"]) }
        QQC2.CheckBox { id: linien; text: Sprache.t("Warngrenzen als feine Linien zeigen") }
        QQC2.CheckBox { id: wach; Kirigami.FormData.label: Sprache.t("Verhalten:"); text: Sprache.t("Bildschirm eingeschaltet lassen") }
        QQC2.CheckBox { id: wandern; text: Sprache.t("Bild gegen Einbrennen leicht verschieben") }
        QQC2.CheckBox { id: uhr; text: Sprache.t("Uhrzeit neben dem Namen zeigen") }
        QQC2.CheckBox { id: lauf; text: Sprache.t("Uptime daneben zeigen") }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: Sprache.t("Als Bildschirmschoner") }
        QQC2.CheckBox { id: an; text: Sprache.t("Vollbild zeigen, wenn niemand etwas eingibt") }
        QQC2.SpinBox { id: nach; enabled: an.checked; Kirigami.FormData.label: Sprache.t("Nach Minuten:"); from: 1; to: 60 }
        QQC2.SpinBox { id: ende; enabled: an.checked; Kirigami.FormData.label: Sprache.t("Wieder beenden nach Minuten (0 = nie):"); from: 0; to: 240; stepSize: 5 }
        QQC2.CheckBox { id: sgross; enabled: an.checked; text: Sprache.t("Nur die wichtigsten Werte zeigen") }
        QQC2.Label { text: Sprache.t("Maus oder Taste beendet es. Bei Videos startet es nicht. Es sperrt den Rechner nicht: Sperre und Abschalten des Bildschirms stellst du weiter in den Systemeinstellungen ein, die Wartezeit hier sollte kürzer sein. Nur unter Wayland."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
    }
}
