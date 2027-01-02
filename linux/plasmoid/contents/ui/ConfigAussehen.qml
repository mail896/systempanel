import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_deckkraft: regler.value
    property int cfg_deckkraftDefault: 90
    property int cfg_sprache
    property alias cfg_taktArt: takt.currentIndex
    property alias cfg_grafikkarte: karte.value
    property int cfg_grafikkarteDefault: 0
    property alias cfg_adresseVerbergen: verbergen.checked
    property bool cfg_adresseVerbergenDefault: false
    property alias cfg_neuPruefen: neu.checked
    footer: Fuss {}
    Kirigami.FormLayout {
        QQC2.ComboBox { Kirigami.FormData.label: Sprache.t("Sprache:"); model: [Sprache.t("Wie das System"), "Deutsch", "English"]; currentIndex: cfg_sprache; onActivated: i => cfg_sprache = i }
        RowLayout {
            Kirigami.FormData.label: Sprache.t("Deckkraft des Hintergrunds:")
            QQC2.Slider { id: regler; from: 0; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 14 }
            QQC2.Label { text: Math.round(regler.value) + " %"; Layout.minimumWidth: Kirigami.Units.gridUnit * 3 }
        }
        QQC2.Label { text: Sprache.t("0 % = durchsichtig, 100 % = deckend. Schrift und Anzeigen bleiben immer voll sichtbar."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
        QQC2.ComboBox { id: takt; Kirigami.FormData.label: Sprache.t("Prozessortakt:"); model: Sprache.liste(["Durchschnitt aller Kerne", "Schnellster Kern"]) }
        QQC2.Label { text: Sprache.t("Im Leerlauf springt der schnellste Kern ständig zwischen Ruhe- und Höchsttakt, der Durchschnitt ist ruhiger."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
        QQC2.SpinBox { id: karte; Kirigami.FormData.label: Sprache.t("Grafikkarte Nummer:"); from: 0; to: 7 }
        QQC2.CheckBox { id: verbergen; Kirigami.FormData.label: Sprache.t("Netzwerk:"); text: Sprache.t("IP-Adresse verbergen") }
        QQC2.CheckBox { id: neu; Kirigami.FormData.label: Sprache.t("Neue Versionen:"); text: Sprache.t("Einmal am Tag auf GitHub nachsehen") }
        QQC2.Label { text: Sprache.t("Gibt es eine neue Version, steht sie im Rechtsklick-Menü. Übertragen werden keine Angaben über diesen Rechner, installiert wird nichts von allein."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
    }
}
