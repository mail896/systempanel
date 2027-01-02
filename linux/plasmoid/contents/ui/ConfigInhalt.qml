import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../code/teile.js" as Teile

KCM.SimpleKCM {
    id: seite
    property var cfg_aus: []
    property var cfg_ausDefault: []
    property var cfg_laufwerke: []
    property bool cfg_ocAn
    property var cfg_ocEigene: []
    property var cfg_sensoren: []
    readonly property var eigene: Array.from(cfg_ocEigene || [])
    readonly property var aus: Teile.neu(cfg_aus)
    function setze(id, an) { const a = aus.filter(x => x !== id); if (!an) a.push(id); cfg_aus = a }
    function platten(b) { return b !== "board" ? [] : Array.from(cfg_laufwerke || []).map(s => { const i = s.indexOf("|"); return ["Platz:" + s.slice(0, i), s.slice(i + 1)] }) }
    footer: Fuss {}
    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing
        Repeater {
            model: Teile.bereiche
            ColumnLayout {
                id: b
                required property string modelData
                readonly property bool an: modelData === "oc" ? seite.cfg_ocAn : !seite.aus.includes(modelData + "/Bereich")
                Layout.fillWidth: true
                QQC2.Switch { text: Sprache.L(Teile.namen[b.modelData]); font.bold: true; checked: b.an; enabled: !b.an || Teile.bereiche.filter(x => !seite.aus.includes(x + "/Bereich")).length > 1; onToggled: b.modelData === "oc" ? seite.cfg_ocAn = checked : seite.setze(b.modelData + "/Bereich", checked) }
                GridLayout {
                    visible: b.an; columns: 3; Layout.leftMargin: Kirigami.Units.gridUnit * 2; Layout.fillWidth: true; columnSpacing: Kirigami.Units.gridUnit
                    Repeater {
                        model: seite.platten(b.modelData).concat(Teile.teileVon(b.modelData).map(t => [t, t === "Kurve" ? "Verlauf" : t]))
                        QQC2.CheckBox { required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; text: Sprache.L(modelData[1]); checked: !seite.aus.includes(b.modelData + "/" + modelData[0]); onToggled: seite.setze(b.modelData + "/" + modelData[0], checked) }
                    }
                }
                QQC2.Label { visible: b.an && b.modelData === "oc"; text: Sprache.L(seite.cfg_sensoren && seite.cfg_sensoren.length ? "Eigene Werte (alle Sensoren des Kernels):" : "Eigene Werte erscheinen hier, sobald der Bereich einmal lief: „Anwenden“ und die Seite neu öffnen."); opacity: 0.7; Layout.leftMargin: Kirigami.Units.gridUnit * 2 }
                GridLayout {
                    visible: b.an && b.modelData === "oc"; columns: 2; Layout.leftMargin: Kirigami.Units.gridUnit * 2; Layout.fillWidth: true; columnSpacing: Kirigami.Units.gridUnit
                    Repeater { model: b.modelData === "oc" ? Array.from(seite.cfg_sensoren || []) : []; QQC2.CheckBox { required property string modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; text: modelData.replace("/", ": "); checked: seite.eigene.includes(modelData); onToggled: { const a = seite.eigene.filter(x => x !== modelData); if (checked) a.push(modelData); seite.cfg_ocEigene = a } } }
                }
                Kirigami.Separator { Layout.fillWidth: true }
            }
        }
        QQC2.Label { text: Sprache.L("Ausgeblendete Laufwerke lösen keine Warnung aus."); opacity: 0.7 }
        QQC2.Button { text: Sprache.L("Alles zeigen"); icon.name: "view-visible"; onClicked: { seite.cfg_aus = []; seite.cfg_ocAn = true } }
    }
}
