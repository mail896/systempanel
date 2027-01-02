.pragma library
// Aufbau des Panels: gemeinsam für Anzeige und Einstellungen
const bereiche = ["cpu", "gpu", "oc", "netz", "board", "akku"]
const namen = { oc: "Übertakten", akku: "Akku", cpu: "Prozessor", gpu: "Grafikkarte", netz: "Netzwerk", board: "Laufwerke und Mainboard" }
const grund = { oc: "#ab7df6", akku: "#8fd11f", cpu: "#29b6f6", gpu: "#8fd11f", netz: "#26c6a6", board: "#ffca4f" }
const ringe = { oc: [], akku: ["Ladung", "Leistung", "Zustand"], cpu: ["Auslastung", "Temperatur", "Arbeitsspeicher"], gpu: ["Auslastung", "Temperatur", "Leistung"], netz: ["Herunterladen", "Hochladen"], board: [] }
const kacheln = { oc: ["RAM-Takt", "RAM-Temperatur", "RAM-Spannung", "Vcore", "VRAM-Temperatur", "GPU-Limit", "CPU gebremst", "GPU gebremst", "+12 V"], akku: ["Restzeit", "Ladezyklen", "Temperatur"], cpu: ["RAM belegt", "Ausgelagert", "Verbrauch", "Takt", "CPU-Lüfter"], gpu: ["Takt ", "Speichertakt", "Lüfter", "Max. Takt", "PCIe", "Leistungsstufe"].map(s => s.trim()), netz: ["IP-Adresse", "Verbindung", "Router", "Geladen", "Gesendet", "Internet"], board: ["Lesen", "Schreiben", "SSD", "Spannungswandler", "Mainboard", "BIOS-Batterie", "Gehäuselüfter"] }
const weitere = { oc: [], akku: [], cpu: [["Last je Kern", 28]], gpu: [["Grafikspeicher", 31]], netz: [], board: [] }
const palette = ["#29b6f6", "#5c8dff", "#ab7df6", "#f06bc0", "#ff6b6b", "#ff8a50", "#ffca4f", "#8fd11f", "#26c6a6", "#4dd0e1", "#b0bec5", "#ffffff"]
const schemata = [["Standard", "#29b6f6", "#8fd11f", "#ab7df6", "#26c6a6", "#ffca4f", "#8fd11f"], ["Kühl", "#29b6f6", "#5c8dff", "#f06bc0", "#4dd0e1", "#ab7df6", "#26c6a6"], ["Warm", "#ff8a50", "#ffca4f", "#ab7df6", "#f06bc0", "#ff6b6b", "#ffca4f"], ["Einfarbig blau"].concat(Array(6).fill("#29b6f6")), ["Neutral"].concat(Array(6).fill("#b0bec5"))]
// Große Einzelwerte im Vollbild: Kennung, Einheit, Vorgabe
const werte = [["cpu/Temperatur", "°C", true], ["cpu/Auslastung", "%", true], ["cpu/Arbeitsspeicher", "%", true], ["cpu/Verbrauch", "W", false], ["cpu/Takt", "GHz", false], ["cpu/CPU-Lüfter", "U/min", false],
    ["gpu/Temperatur", "°C", true], ["gpu/Auslastung", "%", true], ["gpu/Leistung", "W", true], ["gpu/Grafikspeicher", "GB", false], ["gpu/Takt", "MHz", false], ["gpu/Lüfter", "%", false],
    ["netz/Herunterladen", "Mbit/s", false], ["netz/Hochladen", "Mbit/s", false], ["netz/Antwortzeit", "ms", false], ["board/Spannungswandler", "°C", false], ["board/SSD", "°C", false], ["board/Gehäuselüfter", "U/min", false], ["akku/Ladung", "%", false], ["akku/Leistung", "W", false]]
// Der Gehäuselüfter gehörte früher zum Prozessor
function neu(l) { return Array.from(l || []).map(x => x === "cpu/Gehäuselüfter" ? "board/Gehäuselüfter" : x) }
// Keine Reihe mit nur einer Kachel; sonst gleichmäßig verteilt (4 + 3 statt 3 + 3 + 1)
function einzeln(n, sp) { return sp > 1 && Math.floor(n / Math.ceil(n / sp)) < 2 }
function platz(i, n, sp) { const r = Math.ceil(n / sp), je = Math.floor(n / r), mehr = n % r, vorn = mehr * (je + 1); return i < vorn ? { z: Math.floor(i / (je + 1)), s: i % (je + 1), c: je + 1 } : { z: mehr + Math.floor((i - vorn) / je), s: (i - vorn) % je, c: je } }
function sortiert(l, folge) { const f = Array.from(folge || []), p = x => { const i = f.indexOf(x[0]); return i < 0 ? 999 : i }; return l.map((x, i) => [x, i]).sort((a, b) => p(a[0]) - p(b[0]) || a[1] - b[1]).map(x => x[0]) }
const vorgabe = werte.filter(w => w[2]).map(w => w[0])
const ohneKurve = ["board", "oc", "akku"]
// Empfangene Angaben: nur schlichter Text und gültige Farben
function text(s) { return s === undefined || s === null ? "" : String(s).slice(0, 200) }
function farbe(f) { return /^#[0-9a-fA-F]{6}$/.test(f) ? f : "#ffffff" }
// Höhe eines Bereichs aus fertigen Angaben
function freiHoehe(b) {
    const h = [43]
    for (const t of ((b && b.teile) || []).slice(0, 20)) { const d = Array.isArray(t.d) ? t.d : []; switch (t.typ) { case "ringe": h.push(119); break; case "kerne": h.push(28); break; case "raten": h.push(68); break; case "kurve": h.push(72); break; case "kacheln": { const n = Math.min(60, d.length), z = Math.ceil(n / spalten(n)); h.push(z * 42 + (z - 1) * 7); break } case "balken": h.push(d.slice(0, 30).reduce((a, x) => a + 29 + (x && x.u ? 21 : 0), 0) + 9 * Math.max(0, Math.min(30, d.length) - 1)); break } }
    return h.reduce((a, b) => a + b, 0) + 9 * (h.length - 1)
}
function teileVon(ber) { return ringe[ber].concat(weitere[ber].map(w => w[0]), kacheln[ber], ohneKurve.includes(ber) ? [] : ["Kurve"]) }
// Höhe eines Bereichs in Grundeinheiten (Breite 400), aus den sichtbaren Teilen
function hoehe(ber, aus, laufwerke) {
    const da = t => !aus.includes(ber + "/" + t), h = [43], k = kacheln[ber].filter(da).length
    if (ringe[ber].some(da)) h.push(ber === "netz" ? 68 : 119)
    for (const w of weitere[ber]) if (da(w[0])) h.push(w[1])
    if (ber === "board") for (let i = 0; i < laufwerke; i++) h.push(29)
    if (k) { const z = Math.ceil(k / spalten(k)); h.push(z * 42 + (z - 1) * 7) }
    if (!ohneKurve.includes(ber) && da("Kurve")) h.push(72)
    return h.reduce((a, b) => a + b, 0) + 9 * (h.length - 1)
}
function spalten(n) { return n === 4 ? 2 : n === 7 || n === 8 ? 4 : Math.max(1, Math.min(3, n)) }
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
