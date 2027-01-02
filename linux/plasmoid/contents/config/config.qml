import org.kde.plasma.configuration
import "../ui" as Oberflaeche

ConfigModel {
    ConfigCategory { name: Oberflaeche.Sprache.t("Inhalt"); icon: "view-list-details"; source: "ConfigInhalt.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Farben"); icon: "preferences-desktop-color"; source: "ConfigFarben.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Aussehen"); icon: "preferences-desktop-theme"; source: "ConfigAussehen.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Name und Logo"); icon: "computer"; source: "ConfigKopf.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Vollbild"); icon: "view-fullscreen"; source: "ConfigVollbild.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Warnungen"); icon: "dialog-warning"; source: "ConfigWarnungen.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.t("Fernanzeige"); icon: "network-connect"; source: "ConfigFern.qml" }
}
