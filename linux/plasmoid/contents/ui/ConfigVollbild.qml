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
    property alias cfg_vollVerlauf: dauer.currentIndex
    property alias cfg_vollLinien: linien.checked
    property alias cfg_schonerAn: an.checked
    property alias cfg_schonerNach: nach.value
    property alias cfg_schonerEnde: ende.value
    property alias cfg_schonerGross: sgross.checked
    readonly property var werte: cfg_vollWerte && cfg_vollWerte.length ? Array.from(cfg_vollWerte) : Teile.vorgabe
    footer: Fuss {}
    Kirigami.FormLayout {
        QQC2.Label { text: "Starten: Rechtsklick auf das Panel, „Vollbild“. Esc oder Doppelklick beendet, die Leertaste wechselt die Ansicht."; opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
        QQC2.RadioButton { Kirigami.FormData.label: "Ansicht:"; text: "Alles"; checked: !gross.checked }
        QQC2.RadioButton { id: gross; text: "Nur die wichtigsten Werte" }
        GridLayout {
            visible: gross.checked; columns: 2; columnSpacing: Kirigami.Units.gridUnit
            Repeater { model: Teile.werte; QQC2.CheckBox { required property var modelData; readonly property var p: modelData[0].split("/"); text: (p[0] === "board" ? "" : Teile.namen[p[0]] + ": ") + p[1]; checked: seite.werte.includes(modelData[0]); onToggled: { const a = seite.werte.filter(x => x !== modelData[0]); if (checked) a.push(modelData[0]); seite.cfg_vollWerte = a } } }
        }
        QQC2.ComboBox { visible: Qt.application.screens.length > 1; Kirigami.FormData.label: "Bildschirm:"; model: ["Wo das Panel liegt"].concat(Array.from(Qt.application.screens).map(s => s.name)); currentIndex: Math.min(seite.cfg_vollSchirm, count - 1); onActivated: i => seite.cfg_vollSchirm = i }
        QQC2.ComboBox { id: dauer; Kirigami.FormData.label: "Verlauf in den Kacheln:"; model: ["1 Minute", "2 Minuten", "5 Minuten", "15 Minuten", "1 Stunde"] }
        QQC2.CheckBox { id: linien; text: "Warngrenzen als feine Linien zeigen" }
        QQC2.CheckBox { id: wach; Kirigami.FormData.label: "Verhalten:"; text: "Bildschirm eingeschaltet lassen" }
        QQC2.CheckBox { id: wandern; text: "Bild gegen Einbrennen leicht verschieben" }
        QQC2.CheckBox { id: uhr; text: "Uhrzeit neben dem Namen zeigen" }
        QQC2.CheckBox { id: lauf; text: "Laufzeit daneben zeigen („an seit“)" }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Als Bildschirmschoner" }
        QQC2.CheckBox { id: an; text: "Vollbild zeigen, wenn niemand etwas eingibt" }
        QQC2.SpinBox { id: nach; enabled: an.checked; Kirigami.FormData.label: "Nach Minuten:"; from: 1; to: 60 }
        QQC2.SpinBox { id: ende; enabled: an.checked; Kirigami.FormData.label: "Wieder beenden nach Minuten (0 = nie):"; from: 0; to: 240; stepSize: 5 }
        QQC2.CheckBox { id: sgross; enabled: an.checked; text: "Nur die wichtigsten Werte zeigen" }
        QQC2.Label { text: "Maus oder Taste beendet es. Bei Videos startet es nicht. Es sperrt den Rechner nicht: Sperre und Abschalten des Bildschirms stellst du weiter in den Systemeinstellungen ein, die Wartezeit hier sollte kürzer sein. Nur unter Wayland."; opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
    }
}
