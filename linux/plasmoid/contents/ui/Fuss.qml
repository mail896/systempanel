import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Fußzeile aller Einstellungsseiten
RowLayout {
    spacing: Kirigami.Units.largeSpacing
    Image { source: "../images/laberpapa.png"; Layout.preferredWidth: 32; Layout.preferredHeight: 32; Layout.margins: Kirigami.Units.smallSpacing; mipmap: true }
    QQC2.Label { text: Sprache.L("Systempanel 2.3.0   ·   Marc Schulz (aka LaberPapa) 2027   ·"); opacity: 0.75 }
    Kirigami.UrlButton { text: Sprache.L("GitHub"); url: "https://github.com/mail896/systempanel" }
    Item { Layout.fillWidth: true }
}
