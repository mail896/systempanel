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
        QQC2.CheckBox { id: wach; Kirigami.FormData.label: "Verhalten:"; text: "Bildschirm eingeschaltet lassen" }
        QQC2.CheckBox { id: wandern; text: "Bild gegen Einbrennen leicht verschieben" }
    }
}
