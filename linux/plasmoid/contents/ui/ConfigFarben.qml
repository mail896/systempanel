import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQC
import "../code/teile.js" as Teile

KCM.SimpleKCM {
    id: seite
    property string cfg_farbeOc; property string cfg_farbeAkku; property string cfg_farbeCpu; property string cfg_farbeGpu; property string cfg_farbeNetz; property string cfg_farbeBoard
    readonly property var namen: ["cfg_farbeCpu", "cfg_farbeGpu", "cfg_farbeOc", "cfg_farbeNetz", "cfg_farbeBoard", "cfg_farbeAkku"]
    readonly property var jetzt: [cfg_farbeCpu, cfg_farbeGpu, cfg_farbeOc, cfg_farbeNetz, cfg_farbeBoard, cfg_farbeAkku].map((f, i) => String(f || Teile.grund[Teile.bereiche[i]]).toLowerCase())
    footer: Fuss {}
    Kirigami.FormLayout {
        Flow {
            Kirigami.FormData.label: Sprache.t("Farbschema:"); Layout.fillWidth: true; spacing: Kirigami.Units.smallSpacing
            Repeater { model: Teile.schemata; QQC2.Button { required property var modelData; text: Sprache.t(modelData[0]); checkable: false; highlighted: modelData.slice(1).join() === seite.jetzt.join(); onClicked: seite.namen.forEach((n, i) => seite[n] = modelData[i + 1]) } }
        }
        Repeater {
            model: Teile.bereiche.length
            RowLayout {
                id: zeile
                required property int index
                Kirigami.FormData.label: Sprache.t(Teile.namen[Teile.bereiche[index]] + ":")
                spacing: 3
                Repeater { model: Teile.palette; QQC2.AbstractButton { required property string modelData; implicitWidth: 26; implicitHeight: 26; onClicked: seite[seite.namen[zeile.index]] = modelData
                    contentItem: Item { Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 2; border.color: seite.jetzt[zeile.index] === modelData ? Kirigami.Theme.textColor : "transparent"; Rectangle { anchors.fill: parent; anchors.margins: 4; radius: width / 2; color: modelData; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.2) } } } } }
                KQC.ColorButton { color: seite.jetzt[zeile.index]; showAlphaChannel: false; dialogTitle: "Eigene Farbe"; onAccepted: c => seite[seite.namen[zeile.index]] = String(c).slice(0, 7) }
            }
        }
        QQC2.Label { text: Sprache.t("Bei einer Warnung wird ein Bereich immer rot, egal welche Farbe er hat."); opacity: 0.7 }
    }
}
