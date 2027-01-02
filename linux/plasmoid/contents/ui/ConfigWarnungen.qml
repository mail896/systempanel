import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: seite
    property alias cfg_melden: meldung.checked
    property alias cfg_warnAkku: akku.value; property alias cfg_warnCpu: cpu.value; property alias cfg_warnGpu: gpu.value; property alias cfg_warnVrm: vrm.value; property alias cfg_warnSsd: ssd.value; property alias cfg_warnVoll: voll.value
    footer: Fuss {}
    component Grenze: RowLayout { property alias value: s.value; property alias from: s.from; property alias to: s.to; property string einheit: " °C"; QQC2.Slider { id: s; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 14 } QQC2.Label { text: Math.round(s.value) + einheit } }
    Kirigami.FormLayout {
        QQC2.CheckBox { id: meldung; Kirigami.FormData.label: Sprache.t("Warnungen:"); text: Sprache.t("Als Benachrichtigung melden") }
        QQC2.Label { text: Sprache.t("Ohne Meldung färbt sich der Bereich trotzdem rot. Temperaturen zählen erst, wenn sie 30 Sekunden anhalten."); opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
        Grenze { id: cpu; Kirigami.FormData.label: Sprache.t("Prozessor:"); from: 60; to: 110 }
        Grenze { id: gpu; Kirigami.FormData.label: Sprache.t("Grafikkarte:"); from: 60; to: 100 }
        Grenze { id: vrm; Kirigami.FormData.label: Sprache.t("Spannungswandler:"); from: 70; to: 125 }
        Grenze { id: ssd; Kirigami.FormData.label: Sprache.t("SSD:"); from: 45; to: 90 }
        Grenze { id: voll; Kirigami.FormData.label: Sprache.t("Laufwerk belegt:"); from: 60; to: 99; einheit: " %" }
        Grenze { id: akku; Kirigami.FormData.label: Sprache.t("Akku höchstens:"); from: 3; to: 30; einheit: " %" }
        QQC2.Button { text: Sprache.t("Vorgaben"); onClicked: { cpu.value = 97; gpu.value = 88; vrm.value = 110; ssd.value = 75; voll.value = 95; akku.value = 5 } }
    }
}
