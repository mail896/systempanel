import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialoge
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: seite
    property alias cfg_nameZeigen: zeigen.checked
    property alias cfg_rechnername: name.text
    property string cfg_logo
    property alias cfg_logoHoehe: hoehe.value
    footer: Fuss {}
    Kirigami.FormLayout {
        QQC2.CheckBox { id: zeigen; Kirigami.FormData.label: Sprache.t("Rechnername:"); text: Sprache.t("Oben links zeigen") }
        QQC2.TextField { id: name; enabled: zeigen.checked; maximumLength: 40; placeholderText: Sprache.t("leer: Name dieses PCs"); Layout.preferredWidth: Kirigami.Units.gridUnit * 14 }
        RowLayout {
            Kirigami.FormData.label: Sprache.t("Logo:")
            QQC2.Button { text: Sprache.t(seite.cfg_logo ? "Anderes Bild" : "Bild wählen"); icon.name: "document-open"; onClicked: wahl.open() }
            QQC2.Button { visible: !!seite.cfg_logo; text: Sprache.t("Entfernen"); icon.name: "edit-delete"; onClicked: seite.cfg_logo = "" }
        }
        Image { id: bild; visible: !!seite.cfg_logo && status === Image.Ready; source: seite.cfg_logo; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; Layout.preferredHeight: 90; Layout.preferredWidth: Math.min(300, 90 * implicitWidth / Math.max(1, implicitHeight)); mipmap: true }
        QQC2.Label { visible: bild.status === Image.Error; text: Sprache.t("Dieses Bild lässt sich nicht lesen. Am besten klappt PNG oder SVG."); color: Kirigami.Theme.negativeTextColor }
        RowLayout { visible: bild.visible; Kirigami.FormData.label: Sprache.t("Höhe im Panel:"); QQC2.Slider { id: hoehe; from: 20; to: zeigen.checked ? 88 : 56; stepSize: 2; Layout.preferredWidth: Kirigami.Units.gridUnit * 14 } QQC2.Label { text: Math.round(hoehe.value) } }
        QQC2.Label { text: Sprache.t("Das Logo steht ganz oben rechts und ragt in den ersten Bereich hinein. Mit eingeschaltetem Namen darf es größer sein. Die Bilddatei muss an ihrem Platz bleiben."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
    }
    Dialoge.FileDialog { id: wahl; title: Sprache.t("Logo wählen"); nameFilters: ["Bilder (*.png *.jpg *.jpeg *.svg *.webp *.bmp *.gif)"]; onAccepted: seite.cfg_logo = selectedFile }
}
