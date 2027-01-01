.pragma library
// Aufbau des Panels: gemeinsam für Anzeige und Einstellungen
const bereiche = ["cpu", "gpu", "netz", "board"]
const namen = { cpu: "Prozessor", gpu: "Grafikkarte", netz: "Netzwerk", board: "Laufwerke und Mainboard" }
const grund = { cpu: "#29b6f6", gpu: "#8fd11f", netz: "#26c6a6", board: "#ffca4f" }
const ringe = { cpu: ["Auslastung", "Temperatur", "Arbeitsspeicher"], gpu: ["Auslastung", "Temperatur", "Leistung"], netz: ["Herunterladen", "Hochladen"], board: [] }
const kacheln = { cpu: ["RAM belegt", "Ausgelagert", "Verbrauch", "Takt", "CPU-Lüfter", "Gehäuselüfter"], gpu: ["Takt ", "Speichertakt", "Lüfter", "Max. Takt", "PCIe", "Leistungsstufe"].map(s => s.trim()), netz: ["IP-Adresse", "Verbindung", "Router", "Geladen", "Gesendet", "Internet"], board: ["Lesen", "Schreiben", "SSD", "Spannungswandler", "Mainboard", "BIOS-Batterie"] }
const weitere = { cpu: [["Last je Kern", 28]], gpu: [["Grafikspeicher", 31]], netz: [], board: [] }
const palette = ["#29b6f6", "#5c8dff", "#ab7df6", "#f06bc0", "#ff6b6b", "#ff8a50", "#ffca4f", "#8fd11f", "#26c6a6", "#4dd0e1", "#b0bec5", "#ffffff"]
const schemata = [["Standard", "#29b6f6", "#8fd11f", "#26c6a6", "#ffca4f"], ["Kühl", "#29b6f6", "#5c8dff", "#4dd0e1", "#ab7df6"], ["Warm", "#ff8a50", "#ffca4f", "#f06bc0", "#ff6b6b"], ["Einfarbig blau", "#29b6f6", "#29b6f6", "#29b6f6", "#29b6f6"], ["Neutral", "#b0bec5", "#b0bec5", "#b0bec5", "#b0bec5"]]
// Große Einzelwerte im Vollbild: Kennung, Einheit, Vorgabe
const werte = [["cpu/Temperatur", "°C", true], ["cpu/Auslastung", "%", true], ["cpu/Arbeitsspeicher", "%", true], ["cpu/Verbrauch", "W", false], ["cpu/Takt", "GHz", false], ["cpu/CPU-Lüfter", "U/min", false],
    ["gpu/Temperatur", "°C", true], ["gpu/Auslastung", "%", true], ["gpu/Leistung", "W", true], ["gpu/Grafikspeicher", "GB", false], ["gpu/Takt", "MHz", false],
    ["netz/Herunterladen", "Mbit/s", false], ["netz/Hochladen", "Mbit/s", false], ["netz/Antwortzeit", "ms", false], ["board/Spannungswandler", "°C", false], ["board/SSD", "°C", false]]
const vorgabe = werte.filter(w => w[2]).map(w => w[0])
function teileVon(ber) { return ringe[ber].concat(weitere[ber].map(w => w[0]), kacheln[ber], ber === "board" ? [] : ["Kurve"]) }
// Höhe eines Bereichs in Grundeinheiten (Breite 400), aus den sichtbaren Teilen
function hoehe(ber, aus, laufwerke) {
    const da = t => !aus.includes(ber + "/" + t), h = [38], k = kacheln[ber].filter(da).length
    if (ringe[ber].some(da)) h.push(ber === "netz" ? 68 : 118)
    for (const w of weitere[ber]) if (da(w[0])) h.push(w[1])
    if (ber === "board") for (let i = 0; i < laufwerke; i++) h.push(29)
    if (k) { const z = Math.ceil(k / spalten(k)); h.push(z * 42 + (z - 1) * 7) }
    if (ber !== "board" && da("Kurve")) h.push(72)
    return h.reduce((a, b) => a + b, 0) + 9 * (h.length - 1)
}
function spalten(n) { return n === 4 ? 2 : Math.max(1, Math.min(3, n)) }
// Verteilt Bereiche so auf Spalten, dass sie möglichst groß dargestellt werden; die Reihenfolge bleibt möglichst erhalten
function verteile(da, hoch, breite, hoeheGesamt, kopf) {
    let best = 0, erg = { plan: [da], u: 1 }; const n = da.length
    for (let k = 1; k <= n; k++) for (let z = 0; z < Math.pow(k, n); z++) {
        const a = [], s = Array(k).fill(0); let r = z, w = 0
        for (let i = 0; i < n; i++) { const x = r % k; r = Math.floor(r / k); a.push(x); s[x] += hoch[i] + 23 + (s[x] ? 10 : 0) }
        if (a[0] !== 0 || s.includes(0)) continue
        const u = Math.min(breite / (k * 390 - 10), hoeheGesamt / (Math.max(...s) + kopf)); w = u; for (let i = 1; i < n; i++) if (a[i] < a[i - 1]) w *= 0.98
        if (w > best + 0.001) { best = w; erg = { u: u, plan: s.map((_, c) => da.filter((_, i) => a[i] === c)) } }
    }
    return erg
}
