// Systempanel: gespeicherte Einstellungen, Optionsfenster und Vollbild
using System; using System.Collections.Generic; using System.Globalization; using System.IO; using System.Linq; using System.Runtime.InteropServices;
using System.Windows; using System.Windows.Controls; using System.Windows.Input; using System.Windows.Interop; using System.Windows.Media; using System.Windows.Media.Imaging; using System.Windows.Shapes; using System.Windows.Threading;

// Alle Einstellungen als "name=wert" in %LOCALAPPDATA%\Systempanel\optionen.txt
static class Einst {
  const string Name = "Systempanel"; static readonly Dictionary<string, string> w = new Dictionary<string, string>(); static readonly HashSet<string> aus = new HashSet<string>(); public static bool NurLesen;
  public static string Ordner { get { return System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), Name); } }
  static string Datei { get { return System.IO.Path.Combine(Ordner, "optionen.txt"); } }
  public static string LogoDatei { get { return System.IO.Path.Combine(Ordner, "logo.png"); } }
  public static void Laden() {
    w.Clear(); aus.Clear();
    try { if (File.Exists(Datei)) { foreach (var z in File.ReadAllLines(Datei)) { int i = z.IndexOf('='); if (i > 0) w[z.Substring(0, i).Trim()] = z.Substring(i + 1).Trim(); } } else Alt(); } catch (Exception x) { Log.Fehler("Einstellungen lesen", x); }
    foreach (var s in S("aus").Split('|')) if (s != "") aus.Add(s);
  }
  // Uebernimmt die Einstellungen bis Version 1.3
  static void Alt() { string d = System.IO.Path.Combine(Ordner, "einstellungen.txt"); if (!File.Exists(d)) return; var t = File.ReadAllText(d).Split(';'); var n = new[] { "links", "oben", "vorn", "groesse", "deckkraft", "rechts", "melden" }; for (int i = 0; i < n.Length && i < t.Length; i++) w[n[i]] = t[i].Trim(); }
  public static void Sichern() {
    if (NurLesen) return;
    try { Directory.CreateDirectory(Ordner); string neu = Datei + ".neu"; File.WriteAllLines(neu, w.OrderBy(x => x.Key, StringComparer.Ordinal).Select(x => x.Key + "=" + x.Value).ToArray()); if (File.Exists(Datei)) File.Replace(neu, Datei, null); else File.Move(neu, Datei); } catch (Exception x) { Log.Fehler("Einstellungen sichern", x); }
  }
  public static string S(string k, string sonst = "") { string v; return w.TryGetValue(k, out v) ? v : sonst; }
  public static double D(string k, double sonst) { double v; return double.TryParse(S(k), NumberStyles.Float, CultureInfo.InvariantCulture, out v) ? v : sonst; }
  public static int I(string k, int sonst, int min, int max) { double v = D(k, sonst); return double.IsNaN(v) ? sonst : (int)Math.Max(min, Math.Min(max, v)); }
  public static bool B(string k, bool sonst) { string v = S(k); return v == "" ? sonst : v != "0"; }
  public static void Setze(string k, string v) { w[k] = v.Replace("\r", " ").Replace("\n", " "); }
  public static void Setze(string k, double v) { w[k] = v.ToString(CultureInfo.InvariantCulture); }
  public static void Setze(string k, bool v) { w[k] = v ? "1" : "0"; }
  public static void Weg(string anfang) { foreach (var k in w.Keys.Where(x => x.StartsWith(anfang, StringComparison.Ordinal)).ToList()) w.Remove(k); if (anfang == "aus") aus.Clear(); }
  public static bool Sicht(string id) { return id == "oBereich" ? B("oc.an", false) : !aus.Contains(id); }   // "Uebertakten" ist ab Werk aus
  public static void Sicht(string id, bool an) { if (id == "oBereich") { Setze("oc.an", an); return; } if (an) aus.Remove(id); else aus.Add(id); w["aus"] = string.Join("|", aus.OrderBy(x => x, StringComparer.Ordinal).ToArray()); }
  public static readonly Dictionary<string, string> Grundfarben = new Dictionary<string, string> { { "c", "#29B6F6" }, { "g", "#8FD11F" }, { "o", "#AB7DF6" }, { "n", "#26C6A6" }, { "b", "#FFCA4F" } };
  public static string Farbe(string ber) { string f = S("farbe." + ber); return System.Text.RegularExpressions.Regex.IsMatch(f, "^#[0-9A-Fa-f]{6}$") ? f : Grundfarben[ber]; }
  public static BitmapSource Logo() { try { if (!File.Exists(LogoDatei)) return null; return Bild(LogoDatei); } catch (Exception x) { Log.Fehler("Logo", x); return null; } }
  static BitmapSource Bild(string pfad) { using (var m = new MemoryStream(File.ReadAllBytes(pfad))) { var b = BitmapFrame.Create(m, BitmapCreateOptions.None, BitmapCacheOption.OnLoad); b.Freeze(); return b; } }
  // Eigene, verkleinerte Kopie, damit das Logo auch ohne die urspruengliche Datei bleibt
  public static void LogoNimm(string pfad) { BitmapSource b = Bild(pfad); double m = Math.Min(1, Math.Min(400.0 / b.PixelHeight, 1600.0 / b.PixelWidth)); if (m < 1) b = new TransformedBitmap(b, new ScaleTransform(m, m)); Directory.CreateDirectory(Ordner); var p = new PngBitmapEncoder(); p.Frames.Add(BitmapFrame.Create(b)); using (var f = File.Create(LogoDatei)) p.Save(f); }
}

// Ein Teil des Panels, der sich ausblenden laesst
class Teil { public string Id, Titel; public FrameworkElement[] Stuecke; }

// Grosse Einzelwerte fuer das Vollbild
class Messwert {
  public string Id, Ber, Titel, Art, Einheit; public Func<Werte, string> Wert; public Func<Werte, Brush> Farbe; public bool Vorgabe;
  static string N(double? v, int n) { return v == null ? "–" : F.Z(v.Value, n); }
  static Brush Stufe(double? v, double o, double r) { return v >= r ? F.Rot : v >= o ? F.Orange : F.Weiss; }
  static Messwert M(string id, string titel, string art, string einheit, bool vorgabe, Func<Werte, string> wert, Func<Werte, Brush> farbe = null) { return new Messwert { Id = id, Ber = id.Substring(0, 1), Titel = titel, Art = art, Einheit = einheit, Vorgabe = vorgabe, Wert = wert, Farbe = farbe ?? (w => F.Weiss) }; }
  static Func<Werte, string> G(Func<Werte, string> f) { return w => w.Gpu ? f(w) : "–"; }
  public static readonly Messwert[] Alle = {
    M("cTemperatur", "Prozessor", "Temperatur", "°C", true, w => N(w.CpuTemp, 0), w => Stufe(w.CpuTemp, 78, 90)), M("cAuslastung", "Prozessor", "Auslastung", "%", true, w => N(w.CpuLast, 0)), M("cRam", "Prozessor", "Arbeitsspeicher", "%", true, w => N(w.RamBelegt / w.RamGesamt * 100, 0)),
    M("gTemperatur", "Grafikkarte", "Temperatur", "°C", true, G(w => N(w.GpuTemp, 0)), w => Stufe(w.GpuTemp, 68, 80)), M("gAuslastung", "Grafikkarte", "Auslastung", "%", true, G(w => N(w.GpuLast, 0))), M("gLeistung", "Grafikkarte", "Leistung", "W", true, G(w => N(w.GpuWatt, 0))),
    M("cVerbrauch", "Prozessor", "Verbrauch", "W", false, w => N(w.CpuWatt, 0)), M("cTakt", "Prozessor", "Takt", "GHz", false, w => N(w.CpuTakt, 2)), M("cLuefter", "Prozessor", "Lüfter", "U/min", false, w => N(w.LuefterCpu, 0)),
    M("gHotSpot", "Grafikkarte", "Hot Spot", "°C", false, w => N(w.HotSpot, 0), w => Stufe(w.HotSpot, 90, 100)), M("gSpeicher", "Grafikkarte", "Grafikspeicher", "GB", false, G(w => N(w.VramBelegt, 1))), M("gTakt", "Grafikkarte", "Takt", "MHz", false, G(w => N(w.GpuTakt, 0))),
    M("oRam", "Übertakten", "RAM-Temperatur", "°C", false, w => N(w.RamTemp, 0), w => Stufe(w.RamTemp, 70, 85)), M("oVram", "Übertakten", "VRAM-Temperatur", "°C", false, w => N(w.VramTemp, 0), w => Stufe(w.VramTemp, 95, 105)),
    M("nLaden", "Netzwerk", "Herunterladen", "Mbit/s", false, w => N(w.Laden * 8 / 1e6, w.Laden < 1.25e6 ? 1 : 0)), M("nSenden", "Netzwerk", "Hochladen", "Mbit/s", false, w => N(w.Senden * 8 / 1e6, w.Senden < 1.25e6 ? 1 : 0)), M("nInternet", "Netzwerk", "Antwortzeit", "ms", false, w => w.Internet.EndsWith(" ms") ? w.Internet.Replace(" ms", "") : "–"),
    M("bWandler", "Mainboard", "Spannungswandler", "°C", false, w => N(w.Vrm, 0), w => Stufe(w.Vrm, 95, 110)), M("bSsd", "Laufwerke", "Windows-SSD", "°C", false, w => N(w.Ssd, 0), w => Stufe(w.Ssd, 60, 70)) };
  public bool An { get { return Einst.B("voll.wert." + Id, Vorgabe); } set { Einst.Setze("voll.wert." + Id, value); } }
}

// Vollbild: entweder alle Bereiche nebeneinander oder wenige sehr grosse Werte
class Vollbild : Window {
  [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint f); [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint f);
  readonly Panel p; readonly StackPanel inhalt = new StackPanel(); readonly Grid blatt = new Grid(); readonly Viewbox rahmen; readonly TranslateTransform wander = new TranslateTransform(); readonly TextBlock hilfe; readonly List<Action<Werte>> felder = new List<Action<Werte>>(); readonly DispatcherTimer uhr = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
  readonly System.Drawing.Rectangle ort; IntPtr h; string stand; int ruhe, sek; Point maus = new Point(-1, -1);
  public static bool Gross { get { return Einst.S("voll.ansicht") == "gross"; } }
  public Vollbild(Panel panel, System.Drawing.Rectangle schirm) {
    p = panel; ort = schirm; Title = "Systempanel Vollbild"; WindowStyle = WindowStyle.None; ResizeMode = ResizeMode.NoResize; ShowInTaskbar = true; WindowStartupLocation = WindowStartupLocation.Manual; Left = -4000; Top = 0; Width = 800; Height = 600; FontFamily = F.Schrift; UseLayoutRounding = true;
    Background = new LinearGradientBrush(F.B("#121923").Color, F.B("#05080C").Color, 90); blatt.Children.Add(inhalt); rahmen = new Viewbox { Stretch = Stretch.Uniform, Child = blatt, RenderTransform = wander };
    hilfe = F.T("Esc beendet das Vollbild   ·   Leertaste wechselt die Ansicht", 20, F.Text); hilfe.HorizontalAlignment = HorizontalAlignment.Center; var hf = new Border { Background = F.B("#1A212C", .95), CornerRadius = new CornerRadius(10), Padding = new Thickness(18, 9, 18, 10), Margin = new Thickness(0, 0, 0, 24), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Bottom, Child = hilfe };
    var g = new Grid(); g.Children.Add(rahmen); g.Children.Add(hf); Content = g;
    SourceInitialized += (s, e) => { h = new WindowInteropHelper(this).Handle; Win.SetWindowPos(h, new IntPtr(-1), ort.X, ort.Y, ort.Width, ort.Height, 0x10); };
    Loaded += (s, e) => { Win.SetWindowPos(h, new IntPtr(-1), ort.X, ort.Y, ort.Width, ort.Height, 0x10); UpdateLayout(); Bauen(); uhr.Start(); }; SizeChanged += (s, e) => { rahmen.Margin = new Thickness(ActualWidth * .015, ActualHeight * .02, ActualWidth * .015, ActualHeight * .02); if (uhr.IsEnabled) Bauen(); };
    uhr.Tick += (s, e) => { if (++sek == 5) hf.Visibility = Visibility.Collapsed; if (++ruhe == 3) Cursor = Cursors.None; Wach(Einst.B("voll.wach", true)); };
    MouseMove += (s, e) => { var q = e.GetPosition(this); if (Math.Abs(q.X - maus.X) + Math.Abs(q.Y - maus.Y) < 2) return; maus = q; ruhe = 0; Cursor = Cursors.Arrow; };
    KeyDown += (s, e) => { if (e.Key == Key.Escape || e.Key == Key.F11) Close(); else if (e.Key == Key.Space) Wechseln(); };
    MouseLeftButtonDown += (s, e) => { string z = Panel.Zone(e.OriginalSource); if (e.ClickCount == 2) Close(); else if (z.EndsWith("Kurve")) p.Klick(z); };
    Activated += (s, e) => Win.SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x13); Deactivated += (s, e) => Dispatcher.BeginInvoke(new Action(Nachlassen), DispatcherPriority.Background);
    var me = new ContextMenu(); Action<string, Action> m = (t, a) => { var i = new MenuItem { Header = t }; i.Click += (s, e) => a(); me.Items.Add(i); }; m("Ansicht wechseln", Wechseln); m("Optionen", p.OptionenAuf); m("Vollbild beenden", Close); me.Opened += (s, e) => { ruhe = -100000; Cursor = Cursors.Arrow; }; me.Closed += (s, e) => ruhe = 0; ContextMenu = me;
    Closed += (s, e) => { uhr.Stop(); Wach(false); Leeren(); };
  }
  static void Wach(bool an) { SetThreadExecutionState(an ? 0x80000003u : 0x80000000u); }   // Bildschirm bleibt an
  // Wird auf demselben Bildschirm ein anderes Programm benutzt, rutscht das Vollbild dahinter
  void Nachlassen() { var v = GetForegroundWindow(); uint id; if (h == IntPtr.Zero || v == IntPtr.Zero || Win.GetWindowThreadProcessId(v, out id) == 0 || id == System.Diagnostics.Process.GetCurrentProcess().Id || MonitorFromWindow(v, 2) != MonitorFromWindow(h, 2)) return; Win.SetWindowPos(h, new IntPtr(-2), 0, 0, 0, 0, 0x13); Win.SetWindowPos(v, IntPtr.Zero, 0, 0, 0, 0, 0x13); }
  void Wechseln() { Einst.Setze("voll.ansicht", Gross ? "alles" : "gross"); Einst.Sichern(); Bauen(); }
  static void Loesen(FrameworkElement e) { var v = e.Parent as System.Windows.Controls.Panel; if (v != null) v.Children.Remove(e); }
  void Leeren() { Loesen(p.Kopf); Loesen(p.LogoBild); foreach (var f in p.Flaechen.Values) Loesen(f); inhalt.Children.Clear(); felder.Clear(); }
  public void Bauen() {
    if (!IsLoaded) return; Leeren(); stand = null; inhalt.Children.Add(p.Kopf); double kopf = 0; if (p.Kopf.Visibility == Visibility.Visible) { p.Kopf.Measure(new Size(1500, double.PositiveInfinity)); kopf = p.Kopf.DesiredSize.Height; }
    double w = Math.Max(1, ActualWidth), ho = Math.Max(1, ActualHeight); p.LogoBild.Margin = new Thickness(0, 4, 10, 0); blatt.Children.Add(p.LogoBild); if (Gross) Grosse(w, ho, kopf); else Spalten(w, ho, kopf); if (p.Letzte != null) foreach (var f in felder) f(p.Letzte);
  }
  // Probiert alle Verteilungen auf ein bis vier Spalten und nimmt die mit der groessten Darstellung
  void Spalten(double w, double ho, double kopf) {
    const double B = 382, L = 10; var da = p.Flaechen.Values.Where(x => x.Visibility == Visibility.Visible).ToList(); int n = da.Count; if (n == 0) return; var hoch = new double[n]; for (int i = 0; i < n; i++) { da[i].Margin = new Thickness(0); da[i].Measure(new Size(B, double.PositiveInfinity)); hoch[i] = da[i].DesiredSize.Height; }
    double best = 0; int[] wahl = new int[n]; int sp = 1;
    for (int k = 1; k <= n; k++) for (int z = 0, alle = (int)Math.Pow(k, n); z < alle; z++) { var s = new double[k]; var a = new int[n]; for (int i = 0, r = z; i < n; i++, r /= k) { a[i] = r % k; s[a[i]] += hoch[i] + (s[a[i]] > 0 ? L : 0); } if (a[0] != 0 || s.Any(x => x == 0)) continue; double m = Math.Min(w / (k * B + (k - 1) * L), ho / (s.Max() + kopf)); for (int i = 1; i < n; i++) if (a[i] < a[i - 1]) m *= .98; if (m > best + .001) { best = m; wahl = a; sp = k; } }
    var reihe = new StackPanel { Orientation = Orientation.Horizontal }; for (int k = 0; k < sp; k++) { var s = new StackPanel { Width = B, Margin = new Thickness(k == 0 ? 0 : L, 0, 0, 0) }; for (int i = 0; i < n; i++) if (wahl[i] == k) { da[i].Margin = new Thickness(0, s.Children.Count == 0 ? 0 : L, 0, 0); if (k == sp - 1 && s.Children.Count == 0) p.Platzlassen(da[i]); s.Children.Add(da[i]); } reihe.Children.Add(s); } inhalt.Children.Add(reihe);
  }
  void Grosse(double w, double ho, double kopf) {
    const double B = 300, H = 190, L = 12; var l = Messwert.Alle.Where(x => x.An).OrderBy(x => "cgonb".IndexOf(x.Ber[0])).ToList(); if (l.Count == 0) l = Messwert.Alle.Where(x => x.Vorgabe).ToList(); int n = l.Count, sp = 1; double best = 0;
    for (int k = 1; k <= n; k++) { int z = (n + k - 1) / k; double m = Math.Min(w / (k * (B + L)), ho / (z * (H + L) + kopf)); if (m > best + .001) { best = m; sp = k; } }
    var g = new System.Windows.Controls.Primitives.UniformGrid { Columns = sp }; foreach (var x in l) { var mw = x; string f = Einst.Farbe(mw.Ber); var t = F.T(mw.Titel, 19, F.B(f), true); var a = F.T(mw.Art, 19, F.Text); var kz = new StackPanel(); kz.Children.Add(t); kz.Children.Add(a);
      var v = F.T("–", 92, F.Weiss, true); var e = F.T(mw.Einheit, 30, F.Einheit); e.VerticalAlignment = VerticalAlignment.Bottom; e.Margin = new Thickness(9, 0, 0, 16); var r = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Left }; r.Children.Add(v); r.Children.Add(e);
      var i = new DockPanel(); DockPanel.SetDock(kz, Dock.Top); i.Children.Add(kz); i.Children.Add(new Viewbox { Child = r, StretchDirection = StretchDirection.DownOnly, HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Bottom });
      var b = new Border { Width = B, Height = H, Margin = new Thickness(L / 2), Padding = new Thickness(20, 14, 16, 4), CornerRadius = new CornerRadius(16), BorderThickness = new Thickness(1), Child = i }; g.Children.Add(b);
      felder.Add(wt => { v.Text = mw.Wert(wt); var fa = mw.Farbe(wt); v.Foreground = fa; bool rot = fa == F.Rot; string c = rot ? "#FF5252" : f; b.Background = new LinearGradientBrush(F.B(c, rot ? .34 : .16).Color, F.B(c, rot ? .16 : .05).Color, 90); b.BorderBrush = F.B(c, rot ? .8 : .25); }); }
    inhalt.Children.Add(g);
  }
  // Nach jeder Messung: Werte eintragen, bei geaenderter Hoehe neu verteilen, Bild gegen Einbrennen leicht verschieben
  public void Neu(Werte w) {
    foreach (var f in felder) f(w); if (!Gross) { UpdateLayout(); string s = string.Join(" ", p.Flaechen.Values.Select(x => x.Visibility == Visibility.Visible ? Math.Round(x.ActualHeight).ToString() : "-").ToArray()); if (stand == null) stand = s; else if (stand != s) Bauen(); }
    int m = Einst.B("voll.wandern", true) ? (int)(Win.GetTickCount64() / 60000 % 8) : 0; var x8 = new[] { 0, 6, 8, 6, 0, -6, -8, -6 }; var y8 = new[] { -6, -4, 0, 4, 6, 4, 0, -4 }; wander.X = Einst.B("voll.wandern", true) ? x8[m] : 0; wander.Y = Einst.B("voll.wandern", true) ? y8[m] : 0;
  }
}

class Optionen : Window {
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int w, int n);
  readonly Panel p; readonly ScrollViewer rolle = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Padding = new Thickness(0, 0, 12, 0) }; StackPanel seite; readonly ResourceDictionary stil; readonly DispatcherTimer spaeter = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(500) }; readonly List<KeyValuePair<string, Action>> seiten = new List<KeyValuePair<string, Action>>(); readonly StackPanel leiste = new StackPanel { Width = 168 }; public int Offen;
  public Optionen(Panel panel) {
    p = panel; Title = "Systempanel – Optionen"; Width = 830; Height = 700; MinWidth = 640; MinHeight = 420; WindowStartupLocation = WindowStartupLocation.CenterScreen; Background = F.B("#10151D"); Foreground = F.Text; FontFamily = F.Schrift; FontSize = 14; UseLayoutRounding = true; stil = (ResourceDictionary)System.Windows.Markup.XamlReader.Parse(Stile); Resources.MergedDictionaries.Add(stil);
    SourceInitialized += (s, e) => { int an = 1; try { DwmSetWindowAttribute(new WindowInteropHelper(this).Handle, 20, ref an, 4); } catch { } }; spaeter.Tick += (s, e) => { spaeter.Stop(); Einst.Sichern(); }; Closed += (s, e) => { spaeter.Stop(); Einst.Sichern(); };
    seiten.Add(new KeyValuePair<string, Action>("Inhalt", Inhalt)); seiten.Add(new KeyValuePair<string, Action>("Farben", Farben)); seiten.Add(new KeyValuePair<string, Action>("Aussehen", Aussehen)); seiten.Add(new KeyValuePair<string, Action>("Name und Logo", Kopf)); seiten.Add(new KeyValuePair<string, Action>("Vollbild", Voll)); seiten.Add(new KeyValuePair<string, Action>("Warnungen", Warnungen));
    for (int i = 0; i < seiten.Count; i++) { int n = i; var r = new RadioButton { Content = seiten[i].Key, Style = (Style)stil["Seite"], GroupName = "Seiten", IsChecked = i == 0 }; r.Checked += (s, e) => Zeig(n); leiste.Children.Add(r); }
    leiste.Margin = new Thickness(14, 16, 10, 12); var li = leiste; var fuss = new Border { BorderBrush = F.B("#FFFFFF", .10), BorderThickness = new Thickness(0, 1, 0, 0), Padding = new Thickness(18, 8, 18, 9), Child = Fuss() };
    var g = new DockPanel(); DockPanel.SetDock(fuss, Dock.Bottom); g.Children.Add(fuss); DockPanel.SetDock(li, Dock.Left); g.Children.Add(li); rolle.Margin = new Thickness(6, 16, 6, 12); g.Children.Add(rolle); Content = g; PreviewKeyDown += (s, e) => { if (e.Key == Key.Escape) Close(); }; Zeig(0);
  }
  const string Seite = "https://github.com/mail896/systempanel";
  // Version, Urheber und Link; das Logo steckt im Programm
  static UIElement Fuss() {
    var s = new StackPanel { Orientation = Orientation.Horizontal }; try { using (var q = System.Reflection.Assembly.GetExecutingAssembly().GetManifestResourceStream("laberpapa.png")) if (q != null) { var b = BitmapFrame.Create(q, BitmapCreateOptions.None, BitmapCacheOption.OnLoad); var bild = new Image { Source = b, Height = 32, Margin = new Thickness(0, 0, 12, 0) }; RenderOptions.SetBitmapScalingMode(bild, BitmapScalingMode.HighQuality); s.Children.Add(bild); } } catch (Exception x) { Log.Fehler("Fusszeile", x); }
    var t = new TextBlock { FontSize = 13, Foreground = F.Matt, VerticalAlignment = VerticalAlignment.Center }; t.Inlines.Add("Systempanel " + System.Reflection.Assembly.GetExecutingAssembly().GetName().Version.ToString(3) + "   ·   Marc Schulz (aka LaberPapa) 2027   ·   "); var l = new System.Windows.Documents.Hyperlink(new System.Windows.Documents.Run("GitHub")) { Foreground = F.Blau, ToolTip = Seite, Cursor = Cursors.Hand }; l.Click += (a, b) => Oeffnen.Adresse(Seite); t.Inlines.Add(l); s.Children.Add(t); return s;
  }
  public void Waehle(int n) { ((RadioButton)leiste.Children[n]).IsChecked = true; }
  void Zeig(int n) { double o = n == Offen ? rolle.VerticalOffset : 0; Offen = n; seite = new StackPanel(); rolle.Content = seite; seiten[n].Value(); rolle.ScrollToVerticalOffset(o); }
  void Neu() { Zeig(Offen); }
  void Getan() { p.Anwenden(); spaeter.Stop(); spaeter.Start(); }

  // ---------- Bausteine ----------
  static TextBlock Text(string s, double g = 14, Brush b = null, bool fett = false) { var t = F.T(s, g, b ?? F.Text, fett); t.TextTrimming = TextTrimming.None; t.TextWrapping = TextWrapping.Wrap; return t; }
  StackPanel Karte(string titel, string farbe = null) { var s = new StackPanel(); if (titel != null) { var t = Text(titel, 16, farbe == null ? F.Weiss : F.B(farbe), true); t.Margin = new Thickness(0, 0, 0, 6); s.Children.Add(t); } seite.Children.Add(new Border { Background = F.B("#FFFFFF", .045), BorderBrush = F.B("#FFFFFF", .08), BorderThickness = new Thickness(1), CornerRadius = new CornerRadius(12), Padding = new Thickness(16, 12, 16, 14), Margin = new Thickness(0, 0, 0, 12), Child = s }); return s; }
  static void Notiz(System.Windows.Controls.Panel s, string t) { var x = Text(t, 12.5, F.Matt); x.Margin = new Thickness(0, 4, 0, 4); s.Children.Add(x); }
  CheckBox Schalter(System.Windows.Controls.Panel s, string t, bool an, Action<bool> setze) { var c = new CheckBox { Content = Text(t), IsChecked = an, Style = (Style)stil["Schalter"], Margin = new Thickness(0, 5, 0, 5) }; c.Click += (a, b) => setze(c.IsChecked == true); s.Children.Add(c); return c; }
  Slider Regler(System.Windows.Controls.Panel s, string t, int min, int max, int schritt, int wert, string einheit, Action<int> setze) { var g = new Grid { Margin = new Thickness(0, 7, 0, 0) }; var z = Text(wert + einheit, 14, F.Weiss, true); z.HorizontalAlignment = HorizontalAlignment.Right; g.Children.Add(Text(t)); g.Children.Add(z); var r = new Slider { Minimum = min, Maximum = max, TickFrequency = schritt, SmallChange = schritt, LargeChange = schritt * 2, IsSnapToTickEnabled = true, IsMoveToPointEnabled = true, Value = wert, Style = (Style)stil["Regler"] }; r.ValueChanged += (a, b) => { int v = (int)Math.Round(r.Value); z.Text = v + einheit; setze(v); }; s.Children.Add(g); s.Children.Add(r); return r; }
  Button Knopf(System.Windows.Controls.Panel s, string t, Action a, bool wichtig = false) { var k = new Button { Content = t, Style = (Style)stil[wichtig ? "KnopfBlau" : "Knopf"], Margin = new Thickness(0, 6, 8, 2), HorizontalAlignment = HorizontalAlignment.Left }; k.Click += (x, y) => a(); s.Children.Add(k); return k; }
  void Wahl(System.Windows.Controls.Panel s, string gruppe, string[] namen, int an, Action<int> setze) { var w = new WrapPanel { Margin = new Thickness(0, 4, 0, 2) }; for (int i = 0; i < namen.Length; i++) { int n = i; var r = new RadioButton { Content = namen[i], GroupName = gruppe, IsChecked = i == an, Style = (Style)stil["Wahl"], Margin = new Thickness(0, 2, 8, 2) }; r.Click += (a, b) => setze(n); w.Children.Add(r); } s.Children.Add(w); }
  static System.Windows.Controls.Primitives.UniformGrid Zweier(System.Windows.Controls.Panel s) { var g = new System.Windows.Controls.Primitives.UniformGrid { Columns = 2, Margin = new Thickness(0, 2, -24, 0) }; s.Children.Add(g); return g; }

  // ---------- Seiten ----------
  static readonly string[] bereiche = { "c", "g", "o", "n", "b" }; static string NameVon(string b) { return b == "c" ? "Prozessor" : b == "g" ? "Grafikkarte" : b == "n" ? "Netzwerk" : b == "o" ? "Übertakten" : "Laufwerke und Mainboard"; }
  void Inhalt() {
    foreach (string b0 in bereiche) { string b = b0; var s = Karte(null); bool an = Einst.Sicht(b + "Bereich"); var kopf = Schalter(s, NameVon(b), an, v => { if (!v && bereiche.Count(x => Einst.Sicht(x + "Bereich")) < 2) { Neu(); return; } Einst.Sicht(b + "Bereich", v); Getan(); Neu(); }); var t = (TextBlock)kopf.Content; t.FontSize = 16; t.FontWeight = FontWeights.SemiBold; t.Foreground = F.B(Einst.Farbe(b)); if (!an) continue;
      var g = Zweier(s); Action<string, string> zeile = (id, ti) => { var c = Schalter(g, ti, Einst.Sicht(id), v => { Einst.Sicht(id, v); Getan(); }); c.Margin = new Thickness(0, 5, 24, 5); };
      if (b == "b") foreach (var l in p.Laufwerke) zeile("bPlatz:" + l.Pfad, l.Name); foreach (var te in p.Teile.Where(x => x.Id.StartsWith(b, StringComparison.Ordinal))) zeile(te.Id, te.Titel); if (b == "n") Notiz(s, "Ohne „Öffentliche IP“ fragt das Panel auch nicht mehr bei Cloudflare danach."); if (b == "o") Eigene(s); if (b == "b") Notiz(s, "Ausgeblendete Laufwerke lösen keine Warnung aus."); }
    Knopf(seite, "Alles zeigen", () => { Einst.Weg("aus"); Getan(); Neu(); });
  }
  void Eigene(StackPanel s) {
    var t = Text("Eigene Werte aus HWiNFO", 14, F.Weiss, true); t.Margin = new Thickness(0, 10, 0, 2); s.Children.Add(t); var an = Einst.S("oc.eigene").Split('|').Where(x => x != "").ToList(); var da = p.Letzte == null ? new List<Eigen>() : p.Letzte.Eigene.GroupBy(x => x.Id).Select(x => x.First()).ToList(); foreach (string id in an.Where(x => !da.Any(y => y.Id == x))) da.Add(new Eigen { Id = id, Titel = id.Substring(id.LastIndexOf('/') + 1), Sensor = "gerade nicht da" });
    var g = Zweier(s); foreach (var e0 in da) { var e = e0; var c = Schalter(g, e.Titel, an.Contains(e.Id), v => { an.Remove(e.Id); if (v) an.Add(e.Id); Einst.Setze("oc.eigene", string.Join("|", an.ToArray())); Getan(); }); c.ToolTip = e.Sensor; c.Margin = new Thickness(0, 5, 24, 5); }
    Notiz(s, "Hier steht alles, was in HWiNFO unter „HWiNFO Gadget“ angehakt ist. Fehlt ein Wert, setz dort den Haken bei „Report value in Gadget“."); }
  static readonly string[] palette = { "#29B6F6", "#5C8DFF", "#AB7DF6", "#F06BC0", "#FF6B6B", "#FF8A50", "#FFCA4F", "#8FD11F", "#26C6A6", "#4DD0E1", "#B0BEC5", "#FFFFFF" };
  static readonly KeyValuePair<string, string[]>[] sets = { new KeyValuePair<string, string[]>("Standard", new[] { "#29B6F6", "#8FD11F", "#AB7DF6", "#26C6A6", "#FFCA4F" }), new KeyValuePair<string, string[]>("Kühl", new[] { "#29B6F6", "#5C8DFF", "#F06BC0", "#4DD0E1", "#AB7DF6" }), new KeyValuePair<string, string[]>("Warm", new[] { "#FF8A50", "#FFCA4F", "#AB7DF6", "#F06BC0", "#FF6B6B" }), new KeyValuePair<string, string[]>("Einfarbig blau", new[] { "#29B6F6", "#29B6F6", "#29B6F6", "#29B6F6", "#29B6F6" }), new KeyValuePair<string, string[]>("Neutral", new[] { "#B0BEC5", "#B0BEC5", "#B0BEC5", "#B0BEC5", "#B0BEC5" }) };
  void Farben() {
    var f = Karte("Farbschema"); var jetzt = bereiche.Select(Einst.Farbe).ToArray(); int an = Array.FindIndex(sets, x => x.Value.SequenceEqual(jetzt, StringComparer.OrdinalIgnoreCase)); Wahl(f, "Schema", sets.Select(x => x.Key).ToArray(), an, n => { for (int i = 0; i < bereiche.Length; i++) Einst.Setze("farbe." + bereiche[i], sets[n].Value[i]); Getan(); Neu(); });
    foreach (string b0 in bereiche) { string b = b0, akt = Einst.Farbe(b); var s = Karte(NameVon(b), akt); var w = new WrapPanel { Margin = new Thickness(0, 2, 0, 0) }; s.Children.Add(w); Action<string> nimm = x => { Einst.Setze("farbe." + b, x); Getan(); Neu(); }; bool drin = false;
      foreach (string c0 in palette) { string c = c0; bool ja = c.Equals(akt, StringComparison.OrdinalIgnoreCase); drin |= ja; w.Children.Add(Tupfer(c, ja, () => nimm(c))); } if (!drin) w.Children.Add(Tupfer(akt, true, () => { }));
      var k = Knopf(w, "Eigene Farbe", () => { var d = new System.Windows.Forms.ColorDialog { FullOpen = true, Color = System.Drawing.ColorTranslator.FromHtml(akt) }; if (d.ShowDialog() == System.Windows.Forms.DialogResult.OK) nimm(string.Format("#{0:X2}{1:X2}{2:X2}", d.Color.R, d.Color.G, d.Color.B)); }); k.Margin = new Thickness(6, 2, 0, 2); }
    Notiz(seite, "Bei einer Warnung wird ein Bereich immer rot, egal welche Farbe er hat.");
  }
  static Button Tupfer(string c, bool an, Action a) { var k = new Button { Width = 31, Height = 31, Margin = new Thickness(0, 2, 4, 2), Cursor = Cursors.Hand, ToolTip = c }; var t = new ControlTemplate(typeof(Button)); var r = new FrameworkElementFactory(typeof(Border)); r.SetValue(Border.CornerRadiusProperty, new CornerRadius(16)); r.SetValue(Border.BorderThicknessProperty, new Thickness(2.5)); r.SetValue(Border.BorderBrushProperty, an ? F.Weiss : Brushes.Transparent); r.SetValue(Border.PaddingProperty, new Thickness(2.5)); var i = new FrameworkElementFactory(typeof(Border)); i.SetValue(Border.CornerRadiusProperty, new CornerRadius(12)); i.SetValue(Border.BackgroundProperty, F.B(c)); r.AppendChild(i); t.VisualTree = r; k.Template = t; k.Click += (s, e) => a(); return k; }
  void Aussehen() {
    var s = Karte("Größe"); bool auto = p.Groesse == 0; Schalter(s, "Passend zum Bildschirm", auto, v => { p.Groesse = v ? 0 : 100; Getan(); Neu(); }); if (!auto) Regler(s, "Größe", 40, 150, 5, p.Groesse, " %", v => { p.Groesse = v; Getan(); });
    s = Karte("Fenster"); Regler(s, "Deckkraft", 20, 100, 5, p.Deckkraft, " %", v => { p.Deckkraft = v; Getan(); }); Schalter(s, "Immer im Vordergrund", p.Vorn, v => { p.Vorn = v; Getan(); });
    s = Karte("Zurücksetzen"); Notiz(s, "Stellt Inhalt, Farben, Größe, Vollbild und Warnungen auf die Vorgaben zurück. Name und Logo bleiben."); Knopf(s, "Auf Vorgaben zurücksetzen", () => { if (MessageBox.Show(this, "Inhalt, Farben, Größe, Vollbild und Warnungen auf die Vorgaben zurücksetzen?", "Systempanel", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes) return; foreach (string k in new[] { "aus", "farbe.", "voll.", "warn.", "oc." }) Einst.Weg(k); p.Groesse = 0; p.Deckkraft = 90; p.Vorn = false; p.Melden = true; Getan(); Neu(); });
  }
  void Kopf() {
    var s = Karte("Rechnername"); Schalter(s, "Namen oben links zeigen", Einst.B("kopf.name", false), v => { Einst.Setze("kopf.name", v); Getan(); Neu(); }); var t = new TextBox { Text = Einst.S("kopf.text"), Style = (Style)stil["Feld"], MaxLength = 40 }; t.TextChanged += (a, b) => { Einst.Setze("kopf.text", t.Text.Trim()); Getan(); }; s.Children.Add(t); Notiz(s, "Leer lassen für den Namen von Windows: " + Environment.MachineName);
    s = Karte("Logo"); var l = Einst.Logo(); if (l != null) { s.Children.Add(new Border { Background = F.B("#0B0F15"), CornerRadius = new CornerRadius(8), Padding = new Thickness(14), Margin = new Thickness(0, 2, 0, 4), HorizontalAlignment = HorizontalAlignment.Left, Child = new Image { Source = l, MaxHeight = 90, MaxWidth = 360, StretchDirection = StretchDirection.DownOnly } }); Regler(s, "Höhe im Panel", 20, Panel.LogoMax, 2, Einst.I("kopf.hoehe", 56, 20, Panel.LogoMax), " Punkte", v => { Einst.Setze("kopf.hoehe", v); Getan(); }); }
    var k = new WrapPanel(); s.Children.Add(k); var fehler = Text("", 13, F.Orange); Knopf(k, l == null ? "Bild wählen" : "Anderes Bild", () => { var d = new Microsoft.Win32.OpenFileDialog { Filter = "Bilder|*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.ico;*.tif;*.tiff", Title = "Logo wählen" }; if (d.ShowDialog(this) != true) return; try { Einst.LogoNimm(d.FileName); p.LogoNeu(); Getan(); Neu(); } catch (Exception x) { Log.Fehler("Logo waehlen", x); fehler.Text = "Dieses Bild lässt sich nicht lesen. Am besten klappt PNG."; } }, l == null);
    if (l != null) Knopf(k, "Logo entfernen", () => { try { File.Delete(Einst.LogoDatei); } catch (Exception x) { Log.Fehler("Logo entfernen", x); } p.LogoNeu(); Getan(); Neu(); }); s.Children.Add(fehler); Notiz(s, "Das Logo steht ganz oben rechts und ragt in den ersten Bereich hinein. Mit eingeschaltetem Namen darf es größer sein. Am schönsten sieht ein PNG mit durchsichtigem Hintergrund aus.");
  }
  void Voll() {
    var s = Karte("Ansicht"); Wahl(s, "Ansicht", new[] { "Alles", "Nur die wichtigsten Werte" }, Vollbild.Gross ? 1 : 0, n => { Einst.Setze("voll.ansicht", n == 1 ? "gross" : "alles"); Getan(); Neu(); }); if (Vollbild.Gross) { var g = Zweier(s); foreach (var m0 in Messwert.Alle.OrderBy(x => "cgonb".IndexOf(x.Ber[0]))) { var m = m0; var c = Schalter(g, m.Titel + ": " + m.Art, m.An, v => { m.An = v; Getan(); }); c.Margin = new Thickness(0, 5, 24, 5); } } else Notiz(s, "Zeigt alle Bereiche, die unter „Inhalt“ eingeschaltet sind.");
    var b = System.Windows.Forms.Screen.AllScreens; if (b.Length > 1) { s = Karte("Bildschirm"); var n = new List<string> { "Wo das Panel liegt" }; for (int i = 0; i < b.Length; i++) n.Add("Bildschirm " + (i + 1) + "  (" + b[i].Bounds.Width + " × " + b[i].Bounds.Height + ")"); Wahl(s, "Schirm", n.ToArray(), Einst.I("voll.schirm", 0, 0, b.Length), x => { Einst.Setze("voll.schirm", x); Getan(); }); }
    s = Karte("Verhalten"); Schalter(s, "Bildschirm eingeschaltet lassen", Einst.B("voll.wach", true), v => { Einst.Setze("voll.wach", v); Getan(); }); Schalter(s, "Bild gegen Einbrennen leicht verschieben", Einst.B("voll.wandern", true), v => { Einst.Setze("voll.wandern", v); Getan(); }); Schalter(s, "Beim Start gleich im Vollbild öffnen", Einst.B("voll.start", false), v => { Einst.Setze("voll.start", v); Getan(); });
    Notiz(s, "Esc oder Doppelklick beendet das Vollbild, die Leertaste wechselt die Ansicht."); Knopf(s, "Vollbild starten", p.VollbildAn, true);
  }
  void Warnungen() {
    var s = Karte("Meldungen"); Schalter(s, "Bei Warnungen melden", p.Melden, v => { p.Melden = v; Getan(); }); Notiz(s, "Ohne Meldung färbt sich der Bereich trotzdem rot. Temperaturen zählen erst, wenn sie 30 Sekunden anhalten.");
    s = Karte("Ab wann gewarnt wird"); foreach (var g0 in Grenze.Alle) { var g = g0; Regler(s, g.Titel, g.Min, g.Max, 1, g.Wert, g.Einheit, v => { Einst.Setze("warn." + g.Id, v); Getan(); }); } Knopf(s, "Vorgaben", () => { Einst.Weg("warn."); Getan(); Neu(); });
  }

  const string Stile = @"<ResourceDictionary xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'>
<Style x:Key='Schalter' TargetType='CheckBox'><Setter Property='Cursor' Value='Hand'/><Setter Property='FocusVisualStyle' Value='{x:Null}'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='CheckBox'><Grid Background='Transparent'><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width='Auto'/></Grid.ColumnDefinitions><ContentPresenter VerticalAlignment='Center'/><Border x:Name='b' Grid.Column='1' Width='38' Height='22' CornerRadius='11' Margin='12,0,0,0' Background='#30FFFFFF' BorderThickness='1.5' BorderBrush='Transparent'><Ellipse x:Name='e' Width='13' Height='13' Fill='#C8D0D8' HorizontalAlignment='Left' Margin='3,0'/></Border></Grid><ControlTemplate.Triggers><Trigger Property='IsChecked' Value='True'><Setter TargetName='b' Property='Background' Value='#1E88C9'/><Setter TargetName='e' Property='HorizontalAlignment' Value='Right'/><Setter TargetName='e' Property='Fill' Value='White'/></Trigger><Trigger Property='IsKeyboardFocused' Value='True'><Setter TargetName='b' Property='BorderBrush' Value='#90FFFFFF'/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style x:Key='Regler' TargetType='Slider'><Setter Property='Cursor' Value='Hand'/><Setter Property='FocusVisualStyle' Value='{x:Null}'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='Slider'><Grid Height='24' Background='Transparent'><Border Height='4' CornerRadius='2' Background='#26FFFFFF'/><Track x:Name='PART_Track'><Track.DecreaseRepeatButton><RepeatButton Command='Slider.DecreaseLarge' Focusable='False'><RepeatButton.Template><ControlTemplate TargetType='RepeatButton'><Grid Background='Transparent'><Border Height='4' CornerRadius='2' Background='#29B6F6'/></Grid></ControlTemplate></RepeatButton.Template></RepeatButton></Track.DecreaseRepeatButton><Track.IncreaseRepeatButton><RepeatButton Command='Slider.IncreaseLarge' Focusable='False'><RepeatButton.Template><ControlTemplate TargetType='RepeatButton'><Border Background='Transparent'/></ControlTemplate></RepeatButton.Template></RepeatButton></Track.IncreaseRepeatButton><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType='Thumb'><Ellipse Width='17' Height='17' Fill='White'/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
<Style x:Key='Knopf' TargetType='Button'><Setter Property='Foreground' Value='#E6EBF0'/><Setter Property='Background' Value='#22FFFFFF'/><Setter Property='Cursor' Value='Hand'/><Setter Property='FocusVisualStyle' Value='{x:Null}'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='Button'><Border x:Name='b' CornerRadius='8' Padding='14,6,14,7' Background='{TemplateBinding Background}' BorderThickness='1.5' BorderBrush='Transparent'><ContentPresenter HorizontalAlignment='Center' VerticalAlignment='Center'/></Border><ControlTemplate.Triggers><Trigger Property='IsMouseOver' Value='True'><Setter TargetName='b' Property='Opacity' Value='0.85'/></Trigger><Trigger Property='IsKeyboardFocused' Value='True'><Setter TargetName='b' Property='BorderBrush' Value='#90FFFFFF'/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style x:Key='KnopfBlau' TargetType='Button' BasedOn='{StaticResource Knopf}'><Setter Property='Background' Value='#1E88C9'/><Setter Property='Foreground' Value='White'/></Style>
<Style x:Key='Seite' TargetType='RadioButton'><Setter Property='Foreground' Value='#B9C3CD'/><Setter Property='Cursor' Value='Hand'/><Setter Property='FocusVisualStyle' Value='{x:Null}'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='RadioButton'><Border x:Name='b' CornerRadius='8' Padding='14,8' Margin='0,0,0,3' Background='Transparent' BorderThickness='1.5' BorderBrush='Transparent'><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property='IsMouseOver' Value='True'><Setter TargetName='b' Property='Background' Value='#10FFFFFF'/></Trigger><Trigger Property='IsChecked' Value='True'><Setter TargetName='b' Property='Background' Value='#22FFFFFF'/><Setter Property='Foreground' Value='White'/></Trigger><Trigger Property='IsKeyboardFocused' Value='True'><Setter TargetName='b' Property='BorderBrush' Value='#60FFFFFF'/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style x:Key='Wahl' TargetType='RadioButton'><Setter Property='Foreground' Value='#D5DCE4'/><Setter Property='Cursor' Value='Hand'/><Setter Property='FocusVisualStyle' Value='{x:Null}'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='RadioButton'><Border x:Name='b' CornerRadius='8' Padding='14,6,14,7' Background='#18FFFFFF' BorderThickness='1.5' BorderBrush='Transparent'><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property='IsChecked' Value='True'><Setter TargetName='b' Property='Background' Value='#1E88C9'/><Setter Property='Foreground' Value='White'/></Trigger><Trigger Property='IsKeyboardFocused' Value='True'><Setter TargetName='b' Property='BorderBrush' Value='#90FFFFFF'/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style x:Key='Feld' TargetType='TextBox'><Setter Property='Foreground' Value='White'/><Setter Property='CaretBrush' Value='White'/><Setter Property='Margin' Value='0,4,0,2'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='TextBox'><Border CornerRadius='8' Padding='10,6' Background='#0B0F15' BorderThickness='1' BorderBrush='#33FFFFFF'><ScrollViewer x:Name='PART_ContentHost'/></Border></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType='ScrollBar'><Setter Property='Width' Value='8'/><Setter Property='MinWidth' Value='8'/><Setter Property='Template'><Setter.Value><ControlTemplate TargetType='ScrollBar'><Grid Background='Transparent'><Track x:Name='PART_Track' IsDirectionReversed='True'><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType='Thumb'><Border CornerRadius='4' Background='#40FFFFFF'/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
</ResourceDictionary>";
}

// Schwellen der Warnungen
class Grenze {
  public string Id, Titel, Einheit; public int Vorgabe, Min, Max; public int Wert { get { return Einst.I("warn." + Id, Vorgabe, Min, Max); } }
  static Grenze G(string id, string t, string e, int v, int min, int max) { return new Grenze { Id = id, Titel = t, Einheit = e, Vorgabe = v, Min = min, Max = max }; }
  public static readonly Grenze Cpu = G("cpu", "Prozessor", " °C", 97, 60, 110), Gpu = G("gpu", "Grafikkarte", " °C", 88, 60, 100), HotSpot = G("hotspot", "Hot Spot der Grafikkarte", " °C", 108, 70, 120), Vrm = G("vrm", "Spannungswandler", " °C", 110, 70, 125), Ssd = G("ssd", "SSD", " °C", 75, 45, 90), Voll = G("voll", "Laufwerk belegt", " %", 95, 60, 99);
  public static readonly Grenze[] Alle = { Cpu, Gpu, HotSpot, Vrm, Ssd, Voll };
}
