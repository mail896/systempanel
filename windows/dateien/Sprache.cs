// Oberflaeche auf Deutsch oder Englisch. Im Programm stehen nur die deutschen Texte, uebersetzt wird erst bei der Anzeige.
using System; using System.Collections.Generic; using System.Globalization; using System.IO; using System.Linq; using System.Reflection; using System.Text; using System.Text.RegularExpressions; using System.Windows; using System.Windows.Controls;

static class Sprache {
  public static bool En { get; private set; }
  static Dictionary<string, string> fest; static List<KeyValuePair<Regex, string>> muster; static readonly Dictionary<string, string> fertig = new Dictionary<string, string>(); static readonly object schloss = new object();
  // 0 wie das System, 1 Deutsch, 2 Englisch
  public static void Stelle(int wahl) { bool n = wahl == 2 || wahl != 1 && CultureInfo.InstalledUICulture.TwoLetterISOLanguageName != "de" && CultureInfo.CurrentUICulture.TwoLetterISOLanguageName != "de"; if (n && fest == null) Lade(); En = n; lock (schloss) fertig.Clear(); Textfeld.Neu(); }
  // sprache.txt: deutsch <Tab> englisch, {} steht fuer einen wechselnden Teil ({0}, {1} bei anderer Reihenfolge)
  static void Lade() {
    var f = new Dictionary<string, string>(); var m = new List<KeyValuePair<int, KeyValuePair<Regex, string>>>();
    using (var q = Assembly.GetExecutingAssembly().GetManifestResourceStream("sprache.txt")) if (q != null) using (var r = new StreamReader(q, Encoding.UTF8)) { string z; while ((z = r.ReadLine()) != null) { var t = z.Split('\t'); if (z.StartsWith("#") || t.Length != 2) continue; if (!t[0].Contains("{}")) { f[t[0]] = t[1]; continue; } var s = t[0].Split(new[] { "{}" }, StringSplitOptions.None); m.Add(new KeyValuePair<int, KeyValuePair<Regex, string>>(s.Sum(x => x.Length), new KeyValuePair<Regex, string>(new Regex("^" + string.Join("(.+?)", s.Select(Regex.Escape).ToArray()) + "$", RegexOptions.Singleline | RegexOptions.CultureInvariant), t[1]))); } }
    muster = m.OrderByDescending(x => x.Key).Select(x => x.Value).ToList(); fest = f;
  }
  static string Text(string s, int tiefe) {
    string x; if (fest.TryGetValue(s, out x)) return x; if (tiefe > 2 || !s.Any(char.IsLetter)) return s;
    foreach (var m in muster) { var t = m.Key.Match(s); if (!t.Success) continue; string z = m.Value; for (int i = 1; i < t.Groups.Count; i++) { string w = Text(t.Groups[i].Value, tiefe + 1), n = "{" + (i - 1) + "}"; if (z.Contains(n)) z = z.Replace(n, w); else { int o = z.IndexOf("{}", StringComparison.Ordinal); if (o >= 0) z = z.Substring(0, o) + w + z.Substring(o + 2); } } return z; }
    return s;
  }
  public static string L(string s) { if (!En || string.IsNullOrEmpty(s)) return s; lock (schloss) { string x; if (fertig.TryGetValue(s, out x)) return x; x = Text(s, 0); if (fertig.Count > 3000) fertig.Clear(); fertig[s] = x; return x; } }
}

// Textfeld, das jeden Text beim Setzen uebersetzt; der deutsche Text bleibt darunter erhalten
class Textfeld : TextBlock {
  static readonly List<WeakReference> alle = new List<WeakReference>(); static int grenze = 2000;
  static Textfeld() { TextProperty.OverrideMetadata(typeof(Textfeld), new FrameworkPropertyMetadata("", null, (d, v) => { var s = v as string; return s == null ? v ?? "" : Sprache.L(s); })); }
  public Textfeld() { alle.Add(new WeakReference(this)); if (alle.Count > grenze) { alle.RemoveAll(x => !x.IsAlive); grenze = alle.Count * 2 + 1000; } }
  public static void Neu() { foreach (var x in alle.ToList()) { var t = x.Target as Textfeld; if (t != null && t.ReadLocalValue(TextProperty) is string) t.CoerceValue(TextProperty); } }
}
