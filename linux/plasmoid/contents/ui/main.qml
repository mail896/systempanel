import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: (Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical) ? compactRepresentation : fullRepresentation
    toolTipMainText: "Rechner im Blick"
    toolTipSubText: "CPU " + Math.round(cpuDaten.temperatur) + " °C · GPU " + Math.round(gpuDaten.temperatur) + " °C"

    CpuDaten { id: cpuDaten; watt: boardDaten.watt; luefterCpu: boardDaten.luefterCpu; luefterGehaeuse: boardDaten.luefterGehaeuse }
    GpuDaten { id: gpuDaten; nummer: Plasmoid.configuration.grafikkarte }
    NetzDaten { id: netzDaten; verbergen: Plasmoid.configuration.adresseVerbergen }
    BoardDaten { id: boardDaten }
    Bedienung { id: bedien; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; melden: Plasmoid.configuration.melden }

    Plasmoid.contextualActions: [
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
    fullRepresentation: Karte { cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; deckkraft: Plasmoid.configuration.deckkraft / 100 }
}
