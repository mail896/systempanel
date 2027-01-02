import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5

KCM.SimpleKCM {
    id: seite
    property alias cfg_fernFrei: frei.checked
    property string cfg_fernCode
    property string cfg_fernFehler
    property bool cfg_fernZeigen
    property alias cfg_fernAdresse: adresse.text
    property alias cfg_fernFremdcode: code.text
    property var adressen: []; property var gefunden: null; property bool sucht: false
    readonly property string py: "python3 '" + Qt.resolvedUrl("../code/fern.py").toString().replace("file://", "") + "' "
    P5.DataSource { id: ruf; engine: "executable"; connectedSources: [seite.py + "adressen"]; onNewData: (q, d) => { disconnectSource(q); const z = (d["stdout"] || "").trim().split("\n").filter(s => s); if (q.endsWith("adressen")) seite.adressen = z; else if (q.endsWith("code")) seite.cfg_fernCode = z[0] || ""; else { seite.sucht = false; seite.gefunden = z.map(s => s.split("|")) } } }
    component Notiz: QQC2.Label { opacity: 0.7; wrapMode: Text.WordWrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
    footer: Fuss {}
    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: Sprache.t("Diesen Rechner freigeben") }
        QQC2.CheckBox { id: frei; text: Sprache.t("Anzeige im eigenen Netz freigeben"); onToggled: if (checked && !/^\d{8}$/.test(seite.cfg_fernCode)) ruf.connectSource(seite.py + "code") }
        QQC2.Label { visible: !!seite.cfg_fernFehler; text: Sprache.t(seite.cfg_fernFehler); color: Kirigami.Theme.negativeTextColor }
        RowLayout { visible: frei.checked; Kirigami.FormData.label: Sprache.t("Code:"); Kirigami.SelectableLabel { text: Sprache.t(seite.cfg_fernCode.slice(0, 4) + " " + seite.cfg_fernCode.slice(4)); font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.6; font.bold: true } QQC2.Button { text: Sprache.t("Neuer Code"); onClicked: ruf.connectSource(seite.py + "code") } }
        Kirigami.SelectableLabel { visible: frei.checked && seite.adressen.length > 0; Kirigami.FormData.label: Sprache.t("Im Browser öffnen:"); text: Sprache.t(seite.adressen.map(a => "http://" + a + ":47800").join("\n")) }
        Notiz { text: Sprache.t("Andere Panels und Browser im selben Netz können dann zusehen, aber nichts ändern. IP-Adressen werden nicht übertragen. Die Verbindung ist unverschlüsselt, schalte sie nur in Netzen ein, denen du vertraust. Gilt nach „Anwenden“.") }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: Sprache.t("Anderen Rechner hier anzeigen") }
        QQC2.CheckBox { text: Sprache.t("Anderen Rechner zeigen"); checked: seite.cfg_fernZeigen; onToggled: seite.cfg_fernZeigen = checked }
        QQC2.Button { text: Sprache.t(seite.sucht ? "Sucht" : "Im Netz suchen"); icon.name: "search"; enabled: !seite.sucht; onClicked: { seite.sucht = true; ruf.connectSource(seite.py + "suche") } }
        Repeater { model: seite.gefunden || []; QQC2.Button { required property var modelData; text: modelData[1] + "  (" + modelData[0] + ")"; onClicked: adresse.text = modelData[0] } }
        Notiz { visible: !!seite.gefunden && !seite.gefunden.length; text: Sprache.t("Kein freigegebenes Panel gefunden. Die Suche reicht nur bis zum Router. Liegt der andere Rechner in einem anderen Netz, zum Beispiel WLAN statt Kabel, tippe seine Adresse ein.") }
        QQC2.TextField { id: adresse; Kirigami.FormData.label: Sprache.t("Adresse:"); validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9.-]+(:\d{1,5})?/ } }
        QQC2.TextField { id: code; Kirigami.FormData.label: Sprache.t("Code:"); inputMethodHints: Qt.ImhDigitsOnly; validator: RegularExpressionValidator { regularExpression: /\d{8}/ } }
        Notiz { text: Sprache.t("Umschalten geht auch per Rechtsklick auf das Panel, und das Vollbild klappt damit ebenfalls.") }
    }
}
