import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_deckkraft: regler.value
    property int cfg_deckkraftDefault: 90
    property alias cfg_grafikkarte: karte.value
    property int cfg_grafikkarteDefault: 0
    property alias cfg_adresseVerbergen: verbergen.checked
    property bool cfg_adresseVerbergenDefault: false
    property alias cfg_melden: meldung.checked
    property bool cfg_meldenDefault: true
    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: "Deckkraft des Hintergrunds:"
            QQC2.Slider { id: regler; from: 0; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 14 }
            QQC2.Label { text: Math.round(regler.value) + " %"; Layout.minimumWidth: Kirigami.Units.gridUnit * 3 }
        }
        QQC2.Label { text: "0 % = durchsichtig, 100 % = deckend. Schrift und Anzeigen bleiben immer voll sichtbar."; opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
        QQC2.SpinBox { id: karte; Kirigami.FormData.label: "Grafikkarte Nummer:"; from: 0; to: 7 }
        QQC2.CheckBox { id: verbergen; Kirigami.FormData.label: "Netzwerk:"; text: "IP-Adresse verbergen" }
        QQC2.CheckBox { id: meldung; Kirigami.FormData.label: "Warnungen:"; text: "Als Benachrichtigung melden" }
    }
}
