import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: "Inhalt"; icon: "view-list-details"; source: "ConfigInhalt.qml" }
    ConfigCategory { name: "Farben"; icon: "preferences-desktop-color"; source: "ConfigFarben.qml" }
    ConfigCategory { name: "Aussehen"; icon: "preferences-desktop-theme"; source: "ConfigAussehen.qml" }
    ConfigCategory { name: "Name und Logo"; icon: "computer"; source: "ConfigKopf.qml" }
    ConfigCategory { name: "Vollbild"; icon: "view-fullscreen"; source: "ConfigVollbild.qml" }
    ConfigCategory { name: "Warnungen"; icon: "dialog-warning"; source: "ConfigWarnungen.qml" }
    ConfigCategory { name: "Fernanzeige"; icon: "network-connect"; source: "ConfigFern.qml" }
}
