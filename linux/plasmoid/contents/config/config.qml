import org.kde.plasma.configuration
import "../ui" as Oberflaeche

ConfigModel {
    ConfigCategory { name: Oberflaeche.Sprache.L("Inhalt"); icon: "view-list-details"; source: "ConfigInhalt.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Farben"); icon: "preferences-desktop-color"; source: "ConfigFarben.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Aussehen"); icon: "preferences-desktop-theme"; source: "ConfigAussehen.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Name und Logo"); icon: "computer"; source: "ConfigKopf.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Vollbild"); icon: "view-fullscreen"; source: "ConfigVollbild.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Warnungen"); icon: "dialog-warning"; source: "ConfigWarnungen.qml" }
    ConfigCategory { name: Oberflaeche.Sprache.L("Fernanzeige"); icon: "network-connect"; source: "ConfigFern.qml" }
}
