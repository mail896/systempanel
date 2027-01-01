import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: (Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical) ? compactRepresentation : fullRepresentation
    toolTipMainText: "Rechner im Blick"
    toolTipSubText: "CPU " + Math.round(cpuDaten.temperatur) + " °C · GPU " + Math.round(gpuDaten.temperatur) + " °C"

    CpuDaten { id: cpuDaten; kerneLesen: Plasmoid.configuration.fernFrei; watt: boardDaten.watt; luefterCpu: boardDaten.luefterCpu; luefterGehaeuse: boardDaten.luefterGehaeuse }
    GpuDaten { id: gpuDaten; nummer: Plasmoid.configuration.grafikkarte }
    NetzDaten { id: netzDaten; verbergen: Plasmoid.configuration.adresseVerbergen }
    BoardDaten { id: boardDaten }
    Bedienung { id: bedien; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; melden: Plasmoid.configuration.melden; einst: einstellung }
    Einst { id: einstellung; k: Plasmoid.configuration; laufwerke: boardDaten.laufwerke; bedienung: bedien; wertVon: bedien.grossWert; frei: abbild.frei
        fehlt: (gpuDaten.intel ? ["gpu/Temperatur", "gpu/Leistung", "gpu/Grafikspeicher", "gpu/Speichertakt", "gpu/Lüfter", "gpu/PCIe", "gpu/Leistungsstufe"] : []).concat(boardDaten.akku && boardDaten.gelesen && !boardDaten.chip ? ["cpu/Gehäuselüfter", "board/Spannungswandler", "board/Mainboard", "board/BIOS-Batterie"] : []) }
    Abbild { id: abbild; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; einst: einstellung }
    Binding { target: Plasmoid.configuration; property: "fernFehler"; value: abbild.fehler }
    // Für die Seite „Inhalt“: welche Laufwerke es gibt
    Connections { target: boardDaten; function onLaufwerkeChanged() { const l = boardDaten.laufwerke.map(p => p.pfad + "|" + p.name); if (l.length && l.join("\n") !== Array.from(Plasmoid.configuration.laufwerke || []).join("\n")) Plasmoid.configuration.laufwerke = l } }
    P5.DataSource { engine: "executable"; connectedSources: ["cat /etc/hostname"]; onNewData: (q, d) => { disconnectSource(q); einstellung.rechner = (d["stdout"] || "").trim() || "Mein PC" } }
    // Kein Hinweis über dem Rechtsklick-Menü
    Connections { target: Plasmoid; function onContextualActionsAboutToShow() { if (root.fullRepresentationItem) root.fullRepresentationItem.hinweisWeg() } }
    property var vollbild: null
    Component { id: vollVorlage; Vollbild { cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; einst: einstellung } }
    function vollbildAn() {
        if (vollbild) { vollbild.raise(); vollbild.requestActivate(); return }
        const s = Qt.application.screens, n = Plasmoid.configuration.vollSchirm, v = vollVorlage.createObject(null); if (n > 0 && n <= s.length) v.screen = s[n - 1]; else if (root.Screen) { const da = Array.from(s).find(x => x.name === root.Screen.name); if (da) v.screen = da }
        vollbild = v; v.zu.connect(() => { root.vollbild = null; v.destroy(200) }); v.showFullScreen(); v.requestActivate()
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Vollbild"; icon.name: "view-fullscreen"; onTriggered: root.vollbildAn() },
        PlasmaCore.Action { text: einstellung.fernAn ? "Wieder diesen Rechner zeigen" : "Anderen Rechner zeigen"; icon.name: "network-connect"; visible: !!Plasmoid.configuration.fernAdresse; onTriggered: Plasmoid.configuration.fernZeigen = !Plasmoid.configuration.fernZeigen },
        PlasmaCore.Action { text: "IP-Adresse kopieren"; icon.name: "edit-copy"; enabled: netzDaten.geraet !== ""; onTriggered: bedien.kopiere(netzDaten.adresse) },
        PlasmaCore.Action { text: "Kleinste und größte Werte zurücksetzen"; icon.name: "edit-reset"; onTriggered: bedien.nullen() }
    ]

    compactRepresentation: MouseArea {
        Layout.minimumWidth: kurz.implicitWidth + 12
        onClicked: root.expanded = !root.expanded
        Text {
            id: kurz
            anchors.centerIn: parent
            text: "CPU " + Math.round(cpuDaten.temperatur) + "°  GPU " + Math.round(gpuDaten.temperatur) + "°"
            color: "#76b900"
            font.pixelSize: Math.max(11, Math.min(parent.height * 0.42, 16)); font.bold: true
        }
    }
    fullRepresentation: Karte { einst: einstellung; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; deckkraft: Plasmoid.configuration.deckkraft / 100 }
}
