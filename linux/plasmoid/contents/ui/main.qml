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
    toolTipMainText: "Systempanel"
    toolTipSubText: "CPU " + Math.round(cpuDaten.temperatur) + " °C · GPU " + Math.round(gpuDaten.temperatur) + " °C"

    Binding { target: Sprache; property: "wahl"; value: Plasmoid.configuration.sprache }
    CpuDaten { id: cpuDaten; schnellster: Plasmoid.configuration.taktArt === 1; grenze: Plasmoid.configuration.warnCpu; kerneLesen: Plasmoid.configuration.fernFrei; watt: boardDaten.watt; luefterCpu: boardDaten.luefterCpu; luefterGehaeuse: boardDaten.luefterGehaeuse }
    GpuDaten { id: gpuDaten; grenze: Plasmoid.configuration.warnGpu; nummer: Plasmoid.configuration.grafikkarte }
    NetzDaten { id: netzDaten; verbergen: Plasmoid.configuration.adresseVerbergen }
    BoardDaten { id: boardDaten; grenze: Plasmoid.configuration.warnVrm }
    Bedienung { id: bedien; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; melden: Plasmoid.configuration.melden; einst: einstellung }
    Einst { id: einstellung; k: Plasmoid.configuration; laufwerke: boardDaten.laufwerke; bedienung: bedien; board: boardDaten; wertVon: bedien.grossWert; frei: abbild.frei
        fehlt: (gpuDaten.intel ? ["gpu/Temperatur", "gpu/Leistung", "gpu/Grafikspeicher", "gpu/Speichertakt", "gpu/Lüfter", "gpu/PCIe", "gpu/Leistungsstufe"] : []).concat(boardDaten.akku && boardDaten.gelesen && !boardDaten.chip ? ["board/Gehäuselüfter", "board/Spannungswandler", "board/Mainboard", "board/BIOS-Batterie"] : []) }
    Abbild { id: abbild; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; einst: einstellung }
    Binding { target: Plasmoid.configuration; property: "fernFehler"; value: abbild.fehler }
    // Für die Seite „Inhalt“: welche Laufwerke es gibt
    Connections { target: boardDaten; function onLaufwerkeChanged() { const l = boardDaten.laufwerke.map(p => p.pfad + "|" + p.name); if (l.length && l.join("\n") !== Array.from(Plasmoid.configuration.laufwerke || []).join("\n")) Plasmoid.configuration.laufwerke = l } }
    P5.DataSource { engine: "executable"; connectedSources: ["cat /etc/hostname"]; onNewData: (q, d) => { disconnectSource(q); einstellung.rechner = (d["stdout"] || "").trim() || "Mein PC" } }
    // Kein Hinweis über dem Rechtsklick-Menü
    Connections { target: Plasmoid; function onContextualActionsAboutToShow() { if (root.fullRepresentationItem) root.fullRepresentationItem.hinweisWeg() } }
    property var vollbild: null
    Component { id: vollVorlage; Vollbild { cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; einst: einstellung } }
    function vollbildAn(alsSchoner) {
        if (vollbild) { vollbild.raise(); vollbild.requestActivate(); return }
        const s = Qt.application.screens, n = Plasmoid.configuration.vollSchirm, v = vollVorlage.createObject(null, { schoner: !!alsSchoner }); if (n > 0 && n <= s.length) v.screen = s[n - 1]; else if (root.Screen) { const da = Array.from(s).find(x => x.name === root.Screen.name); if (da) v.screen = da }
        vollbild = v; v.zu.connect(() => { root.vollbild = null; if (v.schoner) schoner.beendet(); v.destroy(200) }); v.abgelaufen.connect(() => schoner.abgelaufen = true); v.showFullScreen(); v.requestActivate()
    }
    // Bildschirmschoner: code/schoner.py meldet Leerlauf und die nächste Eingabe
    Item {
        id: schoner
        visible: false
        readonly property var k: Plasmoid.configuration
        property string phase: "leerlauf"; property int nr: 0; property bool abgelaufen: false; property bool geht: true
        readonly property string py: "python3 '" + Qt.resolvedUrl("../code/schoner.py").toString().replace("file://", "") + "' "
        function beendet() { phase = abgelaufen ? "eingabe" : "leerlauf"; abgelaufen = false; nr++ }   // von selbst beendet: erst nach einer Eingabe wieder
        P5.DataSource { engine: "executable"; connectedSources: schoner.k.schonerAn && schoner.geht ? [schoner.py + (schoner.phase === "leerlauf" ? "leerlauf " + schoner.k.schonerNach * 60 : "eingabe") + " # " + schoner.nr] : []
            onNewData: (q, d) => { const t = (d["stdout"] || "").trim(); disconnectSource(q); if (t === "leer" && schoner.phase === "leerlauf") { schoner.phase = "eingabe"; schoner.nr++; if (!root.vollbild) root.vollbildAn(true) } else if (t === "da") { if (root.vollbild && root.vollbild.schoner) root.vollbild.close(); else { schoner.phase = "leerlauf"; schoner.nr++ } } else if (t === "geht nicht") { schoner.geht = false; nochmal.restart() } else nochmal.restart() } }
        Timer { id: nochmal; interval: 60000; onTriggered: { schoner.geht = true; schoner.nr++ } }
    }
    // Auf Wunsch einmal am Tag bei GitHub nach der neuesten Version sehen; installiert wird nichts
    Item {
        id: neuigkeit
        visible: false
        readonly property string ich: Plasmoid.metaData.version
        property string neu: ""
        function pruefe() { const x = new XMLHttpRequest(); x.open("GET", "https://api.github.com/repos/mail896/systempanel/releases/latest"); x.onreadystatechange = () => { if (x.readyState !== 4 || x.status !== 200) return; try { const m = /^v(\d{1,4}(?:\.\d{1,4}){1,2})$/.exec(JSON.parse(x.responseText).tag_name); if (!m) return; const a = m[1].split(".").map(Number), b = ich.split(".").map(Number), d = [0, 1, 2].map(i => (a[i] || 0) - (b[i] || 0)).find(v => v) || 0; neu = d > 0 ? m[1] : ""; if (neu && Plasmoid.configuration.neuGemeldet !== neu) { Plasmoid.configuration.neuGemeldet = neu; bedien.melde({ kurz: "Systempanel " + neu + " ist da", text: Sprache.t("Rechtsklick auf das Panel, dann „Neue Version laden“.") }) } } catch (e) { } }; x.send() }
        Timer { interval: 86400000; running: Plasmoid.configuration.neuPruefen; repeat: true; triggeredOnStart: true; onTriggered: neuigkeit.pruefe() }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: Sprache.t("Neue Version laden (" + neuigkeit.neu + ")"); icon.name: "update-none"; visible: !!neuigkeit.neu; onTriggered: Qt.openUrlExternally("https://github.com/mail896/systempanel/releases/latest") },
        PlasmaCore.Action { text: Sprache.t("Vollbild"); icon.name: "view-fullscreen"; onTriggered: root.vollbildAn() },
        PlasmaCore.Action { text: Sprache.t(einstellung.fernAn ? "Wieder diesen Rechner zeigen" : "Anderen Rechner zeigen"); icon.name: "network-connect"; visible: !!Plasmoid.configuration.fernAdresse; onTriggered: Plasmoid.configuration.fernZeigen = !Plasmoid.configuration.fernZeigen },
        PlasmaCore.Action { text: Sprache.t("IP-Adresse kopieren"); icon.name: "edit-copy"; enabled: netzDaten.geraet !== ""; onTriggered: bedien.kopiere(netzDaten.adresse) },
        PlasmaCore.Action { text: Sprache.t("Kleinste und größte Werte zurücksetzen"); icon.name: "edit-reset"; onTriggered: bedien.nullen() }
    ]

    compactRepresentation: MouseArea {
        Layout.minimumWidth: kurz.implicitWidth + 12
        onClicked: root.expanded = !root.expanded
        Text {
            id: kurz
            anchors.centerIn: parent
            text: Sprache.t("CPU " + Math.round(cpuDaten.temperatur) + "°  GPU " + Math.round(gpuDaten.temperatur) + "°")
            color: "#76b900"
            font.pixelSize: Math.max(11, Math.min(parent.height * 0.42, 16)); font.bold: true
        }
    }
    fullRepresentation: Karte { einst: einstellung; cpu: cpuDaten; gpu: gpuDaten; netz: netzDaten; board: boardDaten; bedienung: bedien; deckkraft: Plasmoid.configuration.deckkraft / 100 }
}
