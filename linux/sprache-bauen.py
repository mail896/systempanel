#!/usr/bin/env python3
# Erzeugt plasmoid/contents/code/sprache.js aus der gemeinsamen Liste windows/dateien/sprache.txt (QML darf keine Textdateien lesen)
import json, pathlib

hier = pathlib.Path(__file__).resolve().parent
paare = [z.split("\t") for z in (hier.parent / "windows/dateien/sprache.txt").read_text(encoding="utf-8").split("\n") if "\t" in z and not z.startswith("#")]
js = """.pragma library
// Erzeugt von linux/sprache-bauen.py, nicht von Hand ändern
const paare = """ + json.dumps([[a.replace("\\\\n", "\\n"), b.replace("\\\\n", "\\n")] for a, b in paare], ensure_ascii=False, indent=0) + """
const fest = {}, muster = []
for (const [a, b] of paare) { if (a.includes("{}")) muster.push([a.replace(/\\{\\}/g, "").length, new RegExp("^" + a.split("{}").map(x => x.replace(/[.*+?^${}()|[\\]\\\\]/g, "\\\\$&")).join("([^]+?)") + "$"), b]); else fest[a] = b }
muster.sort((a, b) => b[0] - a[0])
// Dezimalkomma und Tausenderpunkt tauschen; Adressen und Versionsnummern bleiben
function zahlen(s) { return s.replace(/\\d[\\d.,]*\\d/g, z => /^\\d{1,3}(\\.\\d{3})*,\\d+$|^\\d{1,3}\\.\\d{3}$/.test(z) ? z.replace(/[.,]/g, c => c === "." ? "," : ".") : z) }
function text(s, tiefe) { if (fest[s] !== undefined) return fest[s]; if (tiefe > 2 || !/[A-Za-zÄÖÜäöü]/.test(s)) return s
    for (const [, r, ziel] of muster) { const t = r.exec(s); if (!t) continue; let z = ziel; for (let i = 1; i < t.length; i++) { const w = text(t[i], tiefe + 1), n = "{" + (i - 1) + "}"; z = z.includes(n) ? z.split(n).join(w) : z.replace("{}", () => w) } return z }
    return s }
let fertig = {}, anzahl = 0
function hole(s) { if (typeof s !== "string" || !s) return s; if (fertig[s] === undefined) { if (++anzahl > 3000) { fertig = {}; anzahl = 1 } fertig[s] = zahlen(text(s, 0)) } return fertig[s] }
"""
(hier / "plasmoid/contents/code/sprache.js").write_text(js, encoding="utf-8")
print(len(paare), "Einträge")
