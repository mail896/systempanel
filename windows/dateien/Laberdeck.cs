// Laberdeck: Raumschiffdesign fuer das Vollbild, und die Umkehr fuer das helle Design
using System; using System.Collections.Generic; using System.Globalization; using System.Linq; using System.Runtime.InteropServices; using System.Text; using System.Windows; using System.Windows.Controls; using System.Windows.Media; using System.Windows.Media.Effects; using System.Windows.Threading;

class Deckwert { public string Gruppe = "", Art = "", W = "", E = "", F = "#FFFFFF"; public int Stufe; public double Anteil = double.NaN; public List<double> Grenzen = new List<double>(); }

// Gezeichnet in gedachten Punkten, mindestens 1600 x 900; die Viewbox darum macht es passend
class Laberdeck : Grid {
  const string Nacht = "#05070B", Eis = "#7CC4FF", Sand = "#FFC857", Koralle = "#FF8F7A", Minze = "#5FE0B7", Flieder = "#C3A6FF", Rot = "#FF5252", Orange = "#FFB300"; static readonly Typeface schmal = new Typeface(new FontFamily("Bahnschrift SemiBold Condensed, Bahnschrift Condensed, Bahnschrift, Arial Narrow, Segoe UI"), FontStyles.Normal, FontWeights.Normal, FontStretches.Condensed), fest = new Typeface(new FontFamily("Consolas"), FontStyles.Normal, FontWeights.Bold, FontStretches.Normal);
  class Blatt : FrameworkElement { public Action<DrawingContext> Male; protected override void OnRender(DrawingContext d) { if (Male != null) Male(d); } }
  readonly Blatt bild = new Blatt(), laeufer = new Blatt(); readonly DispatcherTimer takt = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(250) }; readonly double B, H; readonly bool an = Einst.B("voll.bits", true); List<Deckwert> werte = new List<Deckwert>(); string name = "", zeit = "", lauf = ""; bool fern; int schritt; List<string> bits = new List<string>();
  public Laberdeck(double b, double h, ImageSource logo) {
    B = Width = b; H = Height = h; ClipToBounds = true; bild.Male = Zeichne; laeufer.Male = Baender; Children.Add(bild); Children.Add(laeufer);
    if (logo != null) { var l = new Image { Source = logo, Width = 128, Height = 92, Stretch = Stretch.Uniform, HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Top, Margin = new Thickness(48, h - 128, 0, 0) }; RenderOptions.SetBitmapScalingMode(l, BitmapScalingMode.HighQuality); Children.Add(l); }
    takt.Tick += (s, e) => { schritt++; if (an || schritt % 2 == 0) laeufer.InvalidateVisual(); }; Loaded += (s, e) => takt.Start(); Unloaded += (s, e) => takt.Stop();
  }
  public void Setze(List<Deckwert> w, string n, string z, string l, bool f) {
    werte = w; name = (n ?? "").ToUpper(); zeit = z ?? ""; lauf = (l ?? "").ToUpper(); fern = f; bits = w.Select(x => { double v; return double.TryParse(x.W, NumberStyles.Any, global::F.De, out v) && v >= 0 ? (int)Math.Min(65535, Math.Round(v)) : -1; }).Where(x => x >= 0).Select(x => { string s = Convert.ToString(x, 2); return s.PadLeft(Math.Max(8, (s.Length + 7) / 8 * 8), '0'); }).ToList(); bild.InvalidateVisual();
  }
  static Brush P(string f, double d = 1) { return global::F.B(f, d); }
  static FormattedText Ft(string s, double g, Brush b, Typeface t) { return new FormattedText(s, CultureInfo.InvariantCulture, FlowDirection.LeftToRight, t, Math.Max(1, g), b); }
  static double Breite(string s, double g) { return Ft(s, g, Brushes.White, schmal).WidthIncludingTrailingWhitespace; }
  // y ist die Grundlinie
  static void T(DrawingContext d, string s, double g, double x, double y, Brush f, bool rechts = false, double platz = 1e9) { if (string.IsNullOrEmpty(s)) return; double b = Breite(s, g); if (b > platz) g *= platz / b; var t = Ft(s, g, f, schmal); d.DrawText(t, new Point(rechts ? x - t.WidthIncludingTrailingWhitespace : x, y - t.Baseline)); }
  static void R(DrawingContext d, double x, double y, double b, double h, Brush f) { if (b > 0 && h > 0) d.DrawRectangle(f, null, new Rect(x, y, b, h)); }
  static void K(DrawingContext d, double x, double y, double b, double h, Brush f, bool links) { double r = h / 2; if (b < r) return; var g = new StreamGeometry(); using (var c = g.Open()) { if (links) { c.BeginFigure(new Point(x + b, y), true, true); c.LineTo(new Point(x + r, y), false, false); c.ArcTo(new Point(x + r, y + h), new Size(r, r), 0, false, SweepDirection.Counterclockwise, false, false); c.LineTo(new Point(x + b, y + h), false, false); } else { c.BeginFigure(new Point(x, y), true, true); c.LineTo(new Point(x + b - r, y), false, false); c.ArcTo(new Point(x + b - r, y + h), new Size(r, r), 0, false, SweepDirection.Clockwise, false, false); c.LineTo(new Point(x, y + h), false, false); } } d.DrawGeometry(f, null, g); }
  void Bogen(DrawingContext d, bool oben, Brush f) { Func<double, double, Point> p = (x, y) => new Point(x, oben ? y : H - y); double t = oben ? 52 : 34, u = oben ? 210 : 158; var hin = oben ? SweepDirection.Clockwise : SweepDirection.Counterclockwise; var her = oben ? SweepDirection.Counterclockwise : SweepDirection.Clockwise; var g = new StreamGeometry(); using (var c = g.Open()) { c.BeginFigure(p(24, u), true, true); c.LineTo(p(24, 112), false, false); c.ArcTo(p(112, 24), new Size(88, 88), 0, false, hin, false, false); c.LineTo(p(400, 24), false, false); c.LineTo(p(400, 24 + t), false, false); c.LineTo(p(236, 24 + t), false, false); c.ArcTo(p(200, 60 + t), new Size(36, 36), 0, false, her, false, false); c.LineTo(p(200, u), false, false); } d.DrawGeometry(f, null, g); }
  List<Deckwert> Gruppen() { return werte.GroupBy(x => x.Gruppe).Select(x => new Deckwert { Gruppe = x.Key, F = x.First().F, Stufe = x.Count() }).ToList(); }
  double Namenfeld { get { return Math.Max(90, Math.Min(520, name == "" ? 0 : Breite(name, 44) + 34)); } }
  void Zeichne(DrawingContext d) {
    var n = P(Nacht); R(d, 0, 0, B, H, n); var gr = Gruppen(); Bogen(d, true, P(gr.Count > 0 ? gr[0].F : Eis)); Bogen(d, false, P(gr.Count > 0 ? gr[gr.Count - 1].F : Flieder)); if (zeit != "") { var zt = zeit.Split(':'); T(d, zt[1], 66, 188, 146, n, true); T(d, zt[0], 66, 188 - Breite(zt[1], 66) - Breite(":", 66), 146, n, true); } if (lauf != "") { R(d, 24, 161, 176, 38, P("#101B27")); T(d, lauf, 27, 188, 190, P(Minze), true, 152); }
    double nb = Namenfeld, x0 = 420 + nb, rb = fern ? 130 : 56; R(d, 410, 24, nb, 52, P(Sand)); T(d, name, 44, 410 + nb - 14, 65, n, true, nb - 26); R(d, x0, 24, rb, 52, P(fern ? Rot : Koralle)); if (fern) T(d, "REMOTE", 34, x0 + 14, 62, n, false, 102);
    R(d, B - 274, 24, 90, 52, P(Minze)); K(d, B - 174, 24, 150, 52, P(Eis), false); R(d, B - 620, H - 58, 90, 34, P(Minze)); R(d, B - 520, H - 58, 260, 34, P(Eis)); K(d, B - 250, H - 58, 226, 34, P(Sand), false);
    // Ein Block je Bereich, so hoch wie sein Anteil an den Kacheln
    if (gr.Count > 0) { double ganz = H - 388 - 10 * (gr.Count - 1), grund = Math.Min(56, ganz / gr.Count), rest = ganz - grund * gr.Count, y = 220; for (int i = 0; i < gr.Count; i++) { double h = grund + rest * gr[i].Stufe / werte.Count; R(d, 24, y, 176, h, P(gr[i].F)); if (h > 74) T(d, (i + 1).ToString("00"), 22, 38, y + 30, P(Nacht, .6)); T(d, gr[i].Gruppe.ToUpper(), 25, 188, y + h - 14, n, true, 152); y += h + 10; } }
    int z = werte.Count, sp = 1; double w = B - 260, t = H - 178, best = 0; if (z == 0) return;
    for (int k = 1; k <= z; k++) { int r = (z + k - 1) / k; if (k > 1 && z / r < 2) continue; double m = Math.Min((w - 26 * (k - 1)) / k / 330, (t - 18 * (r - 1)) / r / 200); if (m > best + .001) { best = m; sp = k; } }
    int zr = (z + sp - 1) / sp, nr = 0; double hoch = (t - 18 * (zr - 1)) / zr; for (int r = 0; r < zr; r++) { int k = z / zr + (r < z % zr ? 1 : 0); double b = (w - 26 * (k - 1)) / k; for (int s = 0; s < k; s++, nr++) Kachel(d, werte[nr], nr, 236 + s * (b + 26), 100 + r * (hoch + 18), b, hoch); }
  }
  void Kachel(DrawingContext d, Deckwert x, int nr, double l, double o, double b, double h) {
    double k = Math.Max(20, Math.Min(40, h * .125)), kb = b > 260 ? k * 3 : 0, tx = l + k * 1.13 + 6, tb = b - k * 1.13 - 6 - (kb > 0 ? kb + 6 : 0); string f = x.Stufe == 2 ? Rot : x.F; var n = P(Nacht); K(d, l, o, k * 1.13, k, P(f), true);
    if (kb > 0) { R(d, tx, o, tb, k, P(f)); K(d, l + b - kb, o, kb, k, P(f, .55), false); T(d, nr * 37 + 104 + "-" + (nr + 1), k * .7, l + b - k * .6, o + k * .76, n, true); } else K(d, tx, o, tb, k, P(f), false); T(d, x.Art.ToUpper(), k * .84, tx + 12, o + k * .8, n, false, tb - 24);
    // Fester Platz fuer die Zahl, rechtsbuendig: nichts springt
    double pegel = Math.Max(12, Math.Min(30, h * .085)), platz = h - k - pegel - 24, eg = Math.Min(44, Math.Max(20, platz * .26)), zg = platz * 1.02, frei = b - Breite(x.E.ToUpper(), eg) - 26; string muster = x.E == Sprache.L("U/min") && x.W.Length < 6 ? "8.888" : x.W.Length < 2 ? "88" : x.W; double zb = Breite(muster, zg); if (zb > frei) zg *= frei / zb; double feld = Breite(muster, zg), y = o + h - pegel - Math.Max(14, zg * .21) - Math.Max(0, platz - zg * .95) * .3;
    T(d, x.W, zg, l + 6 + feld, y, P(x.Stufe == 2 ? Rot : x.Stufe == 1 ? Orange : "#FFFFFF"), true); T(d, x.E.ToUpper(), eg, l + feld + 20, y, P(x.F));
    int a = Math.Max(12, Math.Min(48, (int)(b / 14))); double sb = b / a; for (int i = 0; i < a; i++) { double q = (i + .5) / a; string s = x.Grenzen.Count == 2 ? q >= x.Grenzen[1] ? Rot : q >= x.Grenzen[0] ? Orange : x.F : x.F; R(d, l + i * sb, o + h - pegel, sb - 4, pegel, P(s, q <= x.Anteil ? 1 : .17)); }
  }
  // Die aktuellen Messwerte als Bits, sie laufen durch die dunklen Felder; ein Wert leuchtet
  void Baender(DrawingContext d) { if (zeit != "" && DateTime.Now.Second % 2 == 0) T(d, ":", 66, 188 - Breite(zeit.Split(':')[1], 66), 146, P(Nacht), true); var gr = Gruppen(); if (gr.Count == 0) return; double x = 430 + Namenfeld + (fern ? 130 : 56); Band(d, x, 24, B - 284 - x, 52, gr[0].F, 0, true); Band(d, 410, H - 58, B - 1040, 34, gr[gr.Count - 1].F, 7, false); }
  void Band(DrawingContext d, double x, double y, double b, double h, string f, int versatz, bool nachLinks) {
    if (b < 80) return; R(d, x, y, b, h, P(an ? "#101B27" : "#2C4257")); if (!an || bits.Count == 0) return; d.PushClip(new RectangleGeometry(new Rect(x + 8, y, b - 16, h))); double zb = Ft("0", 18, Brushes.White, fest).Width; int runde = bits.Sum(s => s.Length + 1), hell = (schritt / 12 + versatz) % bits.Count, p = nachLinks ? -((schritt + versatz) % runde) : (schritt + versatz) % runde - runde;
    for (int i = 0; p * zb < b; i++) { string s = bits[i % bits.Count]; if (p + s.Length > 0) { var t = Ft(s, 18, i % bits.Count == hell ? Brushes.White : P(f, .5), fest); d.DrawText(t, new Point(x + 12 + p * zb, y + (h - t.Height) / 2)); } p += s.Length + 1; } d.Pop();
  }
}

// Kehrt Hell und Dunkel um, der Farbton bleibt. Windows uebersetzt das kleine Grafikprogramm selbst.
class Umkehr : ShaderEffect {
  [DllImport("d3dcompiler_47.dll", CharSet = CharSet.Ansi)] static extern int D3DCompile(byte[] q, IntPtr n, string name, IntPtr m, IntPtr i, string start, string ziel, uint a, uint b, out IBlob c, out IBlob f);
  [ComImport, Guid("8BA5FB08-5195-40e2-AC58-0D989C3A0102"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IBlob { [PreserveSig] IntPtr Zeiger(); [PreserveSig] IntPtr Laenge(); }
  const string Quelle = "sampler2D s : register(s0); float4 main(float2 p : TEXCOORD) : COLOR { float4 c = tex2D(s, p); float3 r = c.a - c.rgb; r = float3(dot(r, float3(-0.574, 1.430, 0.144)), dot(r, float3(0.426, 0.430, 0.144)), dot(r, float3(0.426, 1.430, -0.856))); return float4(clamp(r, 0, c.a), c.a); }";
  public static readonly DependencyProperty InputProperty = RegisterPixelShaderSamplerProperty("Input", typeof(Umkehr), 0); public Brush Input { get { return (Brush)GetValue(InputProperty); } set { SetValue(InputProperty, value); } }
  static PixelShader fertig; static bool versucht;
  Umkehr() { PixelShader = fertig; UpdateShaderValue(InputProperty); }
  // null, wenn Windows es nicht uebersetzen kann; dann bleibt das Vollbild dunkel
  public static Umkehr Neu() { if (!versucht) { versucht = true; try { IBlob c, f; var q = Encoding.ASCII.GetBytes(Quelle); int e = D3DCompile(q, new IntPtr(q.Length), null, IntPtr.Zero, IntPtr.Zero, "main", "ps_2_0", 0, 0, out c, out f); if (e < 0) throw new InvalidOperationException("D3DCompile 0x" + e.ToString("X8")); var b = new byte[c.Laenge().ToInt32()]; Marshal.Copy(c.Zeiger(), b, 0, b.Length); var p = new PixelShader(); p.SetStreamSource(new System.IO.MemoryStream(b)); fertig = p; } catch (Exception x) { Log.Fehler("Helles Design", x); } } return fertig == null ? null : new Umkehr(); }
}
