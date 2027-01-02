// Systempanel: kleine Anzeige fuer den Windows-Desktop. Nur Bordmittel (PDH, NVML, WMI), kein eigener Treiber.
// Uebersetzen: siehe bauen.ps1. Aufruf mit --bild <datei.png> schreibt nach 9 Sekunden ein Bild und beendet sich.
using System; using System.Collections.Generic; using System.Globalization; using System.IO; using System.Linq; using System.Management; using System.Net.NetworkInformation;
using System.Runtime.InteropServices; using System.Threading; using System.Windows; using System.Windows.Controls; using System.Windows.Input; using System.Windows.Interop; using System.Windows.Media; using System.Windows.Media.Imaging; using System.Windows.Shapes;
[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
[assembly: System.Reflection.AssemblyTitle("Systempanel")]
[assembly: System.Reflection.AssemblyVersion("2.3.1.0")]

class Laufwerk { public string Pfad = "", Name; public double Frei, Gesamt; public Ssd Ssd; }
class Eigen { public string Id, Titel, Sensor, Wert; }   // ein in HWiNFO Gadget freigegebener Wert
class Ssd { public int? Temp, Leben; }
class Werte {
  public double CpuLast, CpuTakt; public double? CpuWatt; public double[] Faeden = new double[0]; public int? CpuTemp, Vrm, Chipsatz, Gehaeuse, Ssd;
  public bool Gpu; public int GpuTemp, GpuLast, GpuTakt, GpuSpeicherTakt, GpuTaktMax, GpuLuefter = -1, GpuStufe = -1; public string Pcie = "–"; public double GpuWatt, GpuGrenze = 1, VramBelegt, VramGesamt = 1;
  public double RamBelegt, RamGesamt = 1, Ausgelagert, Laden, Senden, Geladen, Gesendet, Lesen, Schreiben; public string Geraet = "", Ip = "–", Tempo = "–", Router = "–", Internet = "–", Oeffentlich = "–", Dns = "–"; public List<Laufwerk> Platten = new List<Laufwerk>(); public TimeSpan Laufzeit;
  public double? LuefterCpu, LuefterGehaeuse, Batterie, Vcore, HotSpot; public List<double> GpuDreh = new List<double>();
  public double? RamTemp, VramTemp, GpuVolt, RamVolt, CpuGrenze, Volt12, Volt5; public bool Amd; public int RamTakt; public double GpuGrenzeMax; public string GpuBremse = "–"; public List<Eigen> Eigene = new List<Eigen>();
}

// Protokoll fuer die Fehlersuche: %LOCALAPPDATA%\Systempanel\protokoll.txt, jeder Fehler nur einmal, ohne IP-Adressen
static class Log {
  static readonly object o = new object(); static readonly HashSet<string> da = new HashSet<string>(); static string datei;
  public static void Start(string teil) { try { string d = Einst.Ordner; Directory.CreateDirectory(d); datei = System.IO.Path.Combine(d, "protokoll.txt"); if (File.Exists(datei)) File.Copy(datei, System.IO.Path.Combine(d, "protokoll-vorher.txt"), true); File.WriteAllText(datei, ""); } catch { datei = null; } Zeile(teil); }
  public static void Zeile(string s) { if (datei == null) return; try { lock (o) File.AppendAllText(datei, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + s + "\r\n"); } catch { } }
  public static void Fehler(string wo, Exception x) { lock (o) { if (da.Count > 60 || !da.Add(wo + x.GetType().Name + x.Message)) return; } Zeile("FEHLER " + wo + ": " + x.GetType().Name + ": " + x.Message.Replace("\r\n", " ") + (x.StackTrace == null ? "" : " | " + x.StackTrace.Trim().Split('\n')[0].Trim())); }
}

static class Pdh {
  [StructLayout(LayoutKind.Explicit)] public struct Wert { [FieldOffset(0)] public uint Status; [FieldOffset(8)] public double D; }
  [DllImport("pdh.dll", CharSet = CharSet.Unicode)] public static extern uint PdhOpenQueryW(string q, IntPtr u, out IntPtr h);
  [DllImport("pdh.dll", CharSet = CharSet.Unicode)] public static extern uint PdhAddEnglishCounterW(IntPtr q, string p, IntPtr u, out IntPtr c);
  [DllImport("pdh.dll")] public static extern uint PdhCollectQueryData(IntPtr q);
  [DllImport("pdh.dll", CharSet = CharSet.Unicode)] public static extern uint PdhGetFormattedCounterArrayW(IntPtr c, uint f, ref uint gr, out uint n, IntPtr puffer);
  [DllImport("pdh.dll")] public static extern uint PdhCloseQuery(IntPtr q);
  [DllImport("pdh.dll")] public static extern uint PdhGetFormattedCounterValue(IntPtr c, uint f, IntPtr t, out Wert w);
}
static class Nvml {
  [StructLayout(LayoutKind.Sequential)] public struct Last { public uint Gpu, Speicher; }
  [StructLayout(LayoutKind.Sequential)] public struct Speicher { public ulong Gesamt, Frei, Belegt; }
  [DllImport("nvml.dll")] public static extern int nvmlInit_v2();
  [DllImport("nvml.dll")] public static extern int nvmlShutdown();
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetHandleByIndex_v2(uint i, out IntPtr d);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetTemperature(IntPtr d, int art, out uint t);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetUtilizationRates(IntPtr d, out Last l);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetClockInfo(IntPtr d, int art, out uint t);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetMemoryInfo(IntPtr d, out Speicher s);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetPowerUsage(IntPtr d, out uint mw);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetEnforcedPowerLimit(IntPtr d, out uint mw);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetFanSpeed(IntPtr d, out uint p);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetMaxClockInfo(IntPtr d, int art, out uint t);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetCurrPcieLinkGeneration(IntPtr d, out uint g);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetMaxPcieLinkGeneration(IntPtr d, out uint g);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetCurrPcieLinkWidth(IntPtr d, out uint b);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetPerformanceState(IntPtr d, out int s);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetCurrentClocksThrottleReasons(IntPtr d, out ulong g);
  [DllImport("nvml.dll")] public static extern int nvmlDeviceGetPowerManagementLimitConstraints(IntPtr d, out uint min, out uint max);
  [DllImport("nvml.dll")] public static extern int nvmlSystemGetDriverVersion(byte[] v, uint l);
}
static class Win {
  [StructLayout(LayoutKind.Sequential)] public class Mem { public uint Laenge = 64, Last; public ulong Ges, Frei, A, B, C, D, E; }
  [DllImport("kernel32.dll")] public static extern bool GlobalMemoryStatusEx([In, Out] Mem m);
  [DllImport("kernel32.dll")] public static extern ulong GetTickCount64();
  [DllImport("iphlpapi.dll")] public static extern int GetBestInterface(uint ziel, out int index);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int w);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr nach, int x, int y, int b, int ho, uint f);
  [StructLayout(LayoutKind.Sequential)] public struct Punkt { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct Schirm { public int Groesse, L, O, R, U, AL, AO, AR, AU; public uint F; }
  public delegate bool FensterDa(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(FensterDa f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int p);
  [DllImport("user32.dll")] public static extern IntPtr MonitorFromPoint(Punkt p, uint f);
  [DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr m, ref Schirm s);
  [StructLayout(LayoutKind.Sequential)] public struct Pos { public IntPtr H, Nach; public int X, Y, B, Ho; public uint F; }
}

// Drehzahlen und Knopfzelle von HWiNFO, falls es laeuft: zuerst "HWiNFO Gadget" (Registry), sonst "Shared Memory Support"
static class Hwinfo {
  static void Nimm(Werte w, string s, double x, bool dreh, bool volt) {
    string g = s.Replace("-", " "), k = g.ToLowerInvariant();
    if (g.StartsWith("GPU Hot Spot") || g.StartsWith("GPU Hotspot")) { w.HotSpot = x; return; } if (w.Amd && dreh && k.StartsWith("gpu")) return; if (dreh && (g.StartsWith("GPU Fan") || g.StartsWith("GPU Lüfter"))) { w.GpuDreh.Add(x); return; } if (volt && (k == "vcore" || k.StartsWith("cpu core volt") || k.StartsWith("cpu kernspannung"))) { w.Vcore = x; return; }
    if (dreh && (k.StartsWith("cpu") || k.StartsWith("aio") || k.Contains("pump"))) { if (w.LuefterCpu == null || k == "cpu" || k == "cpu1" || w.LuefterCpu < 1) w.LuefterCpu = x; } else if (dreh && (k.StartsWith("system") || k.StartsWith("chassis") || k.StartsWith("gehäuse") || k.StartsWith("case"))) w.LuefterGehaeuse = Math.Max(w.LuefterGehaeuse ?? 0, x); else if (volt && w.Batterie == null && (k.Contains("vbat") || k.Contains("batter"))) w.Batterie = x; }
  // Temperaturen fuer Mainboards ohne eigene Schnittstelle; Werte vom Board selbst haben Vorrang
  static void Grad(Werte w, string sensor, string s, double x) {
    if (x <= 0 || x >= 130) return; int v = (int)Math.Round(x); string k = s.ToLowerInvariant(); if (KernMax(s)) { w.CpuTemp = v; kern = true; return; } bool gpu = sensor.IndexOf("GeForce", StringComparison.OrdinalIgnoreCase) >= 0 || sensor.IndexOf("Radeon", StringComparison.OrdinalIgnoreCase) >= 0 || k.StartsWith("gpu"); if (gpu) return;
    if (!kern && w.CpuTemp == null && (k.Contains("tctl") || k.Contains("tdie") || k.Contains("cpu package") || k.Contains("cpu-paket") || k == "cpu")) w.CpuTemp = v; else if (w.Vrm == null && k.Contains("vrm")) w.Vrm = v; else if (w.Chipsatz == null && (k.Contains("chips") || k.StartsWith("pch"))) w.Chipsatz = v; else if (w.Gehaeuse == null && (k.Contains("mainboard") || k.Contains("motherboard") || k.StartsWith("system"))) w.Gehaeuse = v; }
  // Werte fuers Uebertakten; Namen je nach HWiNFO-Version und Sprache
  static void Oc(Werte w, string sensor, string name, string wert, double x) { w.Eigene.Add(new Eigen { Id = (sensor + "/" + name).Replace("|", " "), Titel = name, Sensor = sensor, Wert = wert }); string n = name.ToLowerInvariant().Replace("-", " "), s = sensor.ToLowerInvariant(); bool gpu = n.StartsWith("gpu") || s.Contains("geforce") || s.Contains("radeon"), grad = wert.EndsWith("°C"), volt = wert.EndsWith(" V");
    if (grad && gpu && (n.Contains("memory") || n.Contains("speicher"))) w.VramTemp = Math.Max(w.VramTemp ?? 0, x); else if (volt && gpu && (n.Contains("core") || n.Contains("kern"))) w.GpuVolt = x; else if (gpu) return;
    else if (grad && (n.Contains("dimm") || n.Contains("spd hub") || n.Contains("dram") || s.StartsWith("ddr") || s.Contains("dimm"))) w.RamTemp = Math.Max(w.RamTemp ?? 0, x); else if (volt && (n.StartsWith("dram") || n.Contains("dimm") || n.StartsWith("vdimm") || n == "vdd" && s.Contains("dimm"))) w.RamVolt = x; else if (volt && n.Replace(" ", "") == "+12v") w.Volt12 = x; else if (volt && n.Replace(" ", "") == "+5v") w.Volt5 = x; }
  static bool kern; public static volatile int Stand;   // 0 = laeuft nicht, 1 = laeuft ohne Gadget-Werte, 2 = liefert Gadget-Werte
  static bool KernMax(string s) { s = s.ToLowerInvariant(); return s.Contains("max") && (s.Contains("core") || s.Contains("kern")) && !s.Contains("tj"); }   // Name wechselt je nach HWiNFO-Version und Sprache
  static void Registry(Werte w) {
    using (var k = Microsoft.Win32.Registry.CurrentUser.OpenSubKey(@"Software\HWiNFO64\VSB")) { var p = System.Diagnostics.Process.GetProcessesByName("HWiNFO64"); foreach (var q in p) q.Dispose(); Stand = p.Length == 0 ? 0 : k == null || !k.GetValueNames().Any(x => x.StartsWith("Label")) ? 1 : 2; if (Stand < 2) return;
      foreach (string n in k.GetValueNames()) { if (!n.StartsWith("Label")) continue; string i = n.Substring(5), v = "" + k.GetValue("Value" + i), r = "" + k.GetValue("ValueRaw" + i); double x; if (double.TryParse(r.Replace(',', '.'), NumberStyles.Float, CultureInfo.InvariantCulture, out x)) { Oc(w, "" + k.GetValue("Sensor" + i), "" + k.GetValue(n), v.Trim(), x); if (v.EndsWith("°C")) Grad(w, "" + k.GetValue("Sensor" + i), "" + k.GetValue(n), x);
        Nimm(w, "" + k.GetValue(n), x, v.EndsWith("RPM") || v.EndsWith("U/min"), v.TrimEnd().EndsWith("V")); } } }
  }
  public static void Lies(Werte w) {
    kern = false; try { Registry(w); } catch (Exception x) { Log.Fehler("HWiNFO Gadget", x); } if (w.LuefterCpu != null || w.LuefterGehaeuse != null) return;
    try { using (var m = System.IO.MemoryMappedFiles.MemoryMappedFile.OpenExisting("Global\\HWiNFO_SENS_SM2", System.IO.MemoryMappedFiles.MemoryMappedFileRights.Read)) using (var v = m.CreateViewAccessor(0, 0, System.IO.MemoryMappedFiles.MemoryMappedFileAccess.Read)) {
      if (Math.Abs((DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds - v.ReadInt64(12)) > 60) return; uint o = v.ReadUInt32(32), g = v.ReadUInt32(36), n = v.ReadUInt32(40); if (g < 292 || n > 5000) return; var b = new byte[128];
      for (uint i = 0; i < n; i++) { long p = o + (long)i * g; uint art = v.ReadUInt32(p); if (art != 2 && art != 3) continue; v.ReadArray(p + 12, b, 0, 128); string s = System.Text.Encoding.Default.GetString(b).Split('\0')[0]; double x = v.ReadDouble(p + 284);
        Nimm(w, s, x, art == 3, art == 2); } } }
    catch (FileNotFoundException) { } catch (UnauthorizedAccessException) { } catch (IOException) { }
  }
}

class Sammler {
  int ramTakt; double ramVolt; IntPtr cGrenze; IntPtr q, cLast, cTakt, cWatt, cLesen, cSchreiben, gpu; IntPtr[] cFaden; bool nv; ManagementObject brett; double nenn = 3600;
  Dictionary<string, long[]> netz = new Dictionary<string, long[]>(); DateTime netzZeit = DateTime.MinValue, nvVersuch = DateTime.MinValue;
  volatile Dictionary<char, Ssd> ssds = new Dictionary<char, Ssd>(); volatile List<KeyValuePair<double, Ssd>> linux = new List<KeyValuePair<double, Ssd>>();
  public static volatile bool OhneIp;   // Kachel ausgeblendet: dann auch keine Abfrage
  public static bool Beispiel;   // Bildschirmfoto mit Beispieladressen (RFC 5737)
  public static bool Fremd;   // zum Testen: Gigabyte-Schnittstelle ausblenden
  public string CpuName = "Prozessor", GpuName = "Grafikkarte", Treiber = "–", BrettName = "Mainboard"; public int Kerne; volatile string router = "–", internet = "–", oeffentlich = "–"; double ausgelagert; string gateway;
  IntPtr Zaehler(string p) { IntPtr c; return Pdh.PdhAddEnglishCounterW(q, p, IntPtr.Zero, out c) == 0 ? c : IntPtr.Zero; }
  double? Lies(IntPtr c) { Pdh.Wert w; if (c == IntPtr.Zero || Pdh.PdhGetFormattedCounterValue(c, 0x8200, IntPtr.Zero, out w) != 0 || w.Status > 1) return null; return w.D; }   // 0x8200 = double, ueber 100 % erlaubt
  static IEnumerable<ManagementObject> Wmi(string raum, string frage) { using (var s = new ManagementObjectSearcher(raum, frage)) foreach (ManagementObject o in s.Get()) yield return o; }
  public void Start() {
    Pdh.PdhOpenQueryW(null, IntPtr.Zero, out q); string p = @"\Processor Information(_Total)\";
    cLast = Zaehler(p + "% Processor Utility"); cTakt = Zaehler(p + "% Processor Performance"); cGrenze = Zaehler(p + "% Performance Limit"); cWatt = Zaehler(@"\Energy Meter(RAPL_Package0_PKG)\Power");
    cLesen = Zaehler(@"\PhysicalDisk(_Total)\Disk Read Bytes/sec"); cSchreiben = Zaehler(@"\PhysicalDisk(_Total)\Disk Write Bytes/sec");
    cFaden = Enumerable.Range(0, Math.Min(64, Environment.ProcessorCount)).Select(i => Zaehler(@"\Processor Information(0," + i + @")\% Processor Utility")).ToArray(); Pdh.PdhCollectQueryData(q);
    try { foreach (var o in Wmi("root/cimv2", "SELECT Name,MaxClockSpeed,NumberOfCores FROM Win32_Processor")) { nenn = Convert.ToDouble(o["MaxClockSpeed"]); Kerne = Convert.ToInt32(o["NumberOfCores"]); CpuName = System.Text.RegularExpressions.Regex.Replace(System.Text.RegularExpressions.Regex.Replace("" + o["Name"], @"\(R\)|\(TM\)|CPU|Processor|\d+th Gen|\d+-Core|@.*", ""), @"\s+", " ").Trim(); } } catch { }
    try { foreach (var o in Wmi("root/cimv2", "SELECT Manufacturer,Product FROM Win32_BaseBoard")) BrettName = ("" + o["Manufacturer"]).Split(' ')[0] + " " + o["Product"]; } catch { }
    try { foreach (var o in Wmi("root/cimv2", "SELECT Name,PNPDeviceID FROM Win32_VideoController")) if (("" + o["PNPDeviceID"]).StartsWith("PCI")) GpuName = ("" + o["Name"]).Replace("NVIDIA ", ""); } catch { }
    try { foreach (var o in Wmi("root/cimv2", "SELECT ConfiguredClockSpeed,ConfiguredVoltage FROM Win32_PhysicalMemory")) { ramTakt = Math.Max(ramTakt, Convert.ToInt32(o["ConfiguredClockSpeed"] ?? 0)); ramVolt = Math.Max(ramVolt, Convert.ToInt32(o["ConfiguredVoltage"] ?? 0) / 1000.0); } } catch (Exception x) { Log.Fehler("Arbeitsspeicher", x); }
    try { foreach (var o in Wmi("root/wmi", "SELECT * FROM GSA1_ACPIMethod")) brett = o; } catch (Exception x) { Log.Zeile("Keine Gigabyte-Schnittstelle (" + x.Message.Trim() + "), Boardwerte kommen aus HWiNFO"); }
    var t = new Thread(() => { while (true) { try { Platten(); } catch (Exception x) { Log.Fehler("Laufwerke", x); } Thread.Sleep(60000); } }); t.IsBackground = true; t.Start();
    var u = new Thread(() => { string alt = "-"; var letzte = DateTime.MinValue; while (true) { var g = gateway; if (OhneIp) { oeffentlich = "–"; letzte = DateTime.MinValue; } else if (g != null && (g != alt || oeffentlich == "–" || (DateTime.UtcNow - letzte).TotalMinutes > 10)) { oeffentlich = EigeneIp(); alt = g; letzte = DateTime.UtcNow; } router = g == null ? "–" : Antwort(g); internet = Antwort("9.9.9.9"); try { double s = 0; foreach (var o in Wmi("root/cimv2", "SELECT CurrentUsage FROM Win32_PageFileUsage")) s += Convert.ToDouble(o["CurrentUsage"]); ausgelagert = s / 1024; } catch { } Thread.Sleep(g == null ? 3000 : 15000); } }); u.IsBackground = true; u.Start();
  }
  // Eigene Adresse bei Cloudflare erfragen, ohne Kennung, hoechstens alle 10 Minuten oder nach Netzwechsel
  static string EigeneIp() { try { System.Net.ServicePointManager.SecurityProtocol |= System.Net.SecurityProtocolType.Tls12; var q = (System.Net.HttpWebRequest)System.Net.WebRequest.Create("https://1.1.1.1/cdn-cgi/trace"); q.Timeout = 5000; q.UserAgent = "Mozilla/5.0"; q.KeepAlive = false; using (var a = q.GetResponse()) using (var r = new StreamReader(a.GetResponseStream())) foreach (var z in r.ReadToEnd().Split('\n')) if (z.StartsWith("ip=")) return z.Substring(3).Trim(); } catch (Exception x) { Log.Fehler("Oeffentliche IP", x); } return "–"; }
  static string Antwort(string ziel) { try { using (var p = new Ping()) { var w = System.Diagnostics.Stopwatch.StartNew(); var a = p.Send(ziel, 2000); double ms = w.Elapsed.TotalMilliseconds; if (a.Status != IPStatus.Success) return "keine Antwort"; return a.RoundtripTime < 1 ? "< 1 ms" : a.RoundtripTime + " ms"; } } catch { return "keine Antwort"; } }
  // Temperatur und Restlebensdauer je SSD: Windows-Zuverlaessigkeitswerte, dazu SMART der SATA-Laufwerke
  void Platten() {
    var disk = new Dictionary<string, Ssd>(); string r = "root/Microsoft/Windows/Storage";
    foreach (var d in Wmi(r, "SELECT * FROM MSFT_PhysicalDisk")) { var x = new Ssd(); disk["" + d["DeviceId"]] = x; foreach (ManagementObject z in d.GetRelated("MSFT_StorageReliabilityCounter")) { int g = Convert.ToInt32(z["Temperature"] ?? 0); if (g > 0) x.Temp = g; if (z["Wear"] != null) x.Leben = Math.Max(0, 100 - Convert.ToInt32(z["Wear"])); } }
    try { var pnp = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); foreach (var d in Wmi("root/cimv2", "SELECT Index,PNPDeviceID FROM Win32_DiskDrive")) pnp[d["PNPDeviceID"] + "_0"] = "" + d["Index"];
      foreach (var s in Wmi("root/wmi", "SELECT InstanceName,VendorSpecific FROM MSStorageDriver_ATAPISmartData")) { string n; Ssd x; if (!pnp.TryGetValue("" + s["InstanceName"], out n) || !disk.TryGetValue(n, out x)) continue; var a = (byte[])s["VendorSpecific"];
        for (int i = 2; i + 12 <= 362; i += 12) { int k = a[i], wert = a[i + 3], roh = a[i + 5]; if ((k == 190 || k == 194) && x.Temp == null && roh > 0 && roh < 100) x.Temp = roh; if ((k == 177 || k == 202 || k == 231) && wert <= 100) x.Leben = wert; } } } catch (ManagementException) { }
    var neu = new Dictionary<char, Ssd>(); var li = new List<KeyValuePair<double, Ssd>>(); foreach (var a in Wmi(r, "SELECT DriveLetter,DiskNumber,GptType,Size FROM MSFT_Partition")) { Ssd x; if (!disk.TryGetValue("" + a["DiskNumber"], out x)) continue; char c = Convert.ToChar(a["DriveLetter"] ?? '\0'); if (c != '\0') neu[c] = x; else if (("" + a["GptType"]).ToLower().Contains("0fc63daf")) li.Add(new KeyValuePair<double, Ssd>(Convert.ToDouble(a["Size"]), x)); }
    linux = li; ssds = neu;
  }
  int? Brett(byte id) { if (brett == null) return null; try { using (var e = brett.GetMethodParameters("ZFCGetCurrentTemp")) { e["id"] = id; using (var a = brett.InvokeMethod("ZFCGetCurrentTemp", e, null)) { int v = Convert.ToInt32(a["value"]); return v > 0 && v < 130 ? v : (int?)null; } } } catch (Exception x) { Log.Fehler("Mainboard-Schnittstelle", x); brett = null; return null; } }
  void Grafik(Werte w) {
    try {
      if (!nv) { if ((DateTime.Now - nvVersuch).TotalSeconds < 30) return; nvVersuch = DateTime.Now; nv = Nvml.nvmlInit_v2() == 0 && Nvml.nvmlDeviceGetHandleByIndex_v2(0, out gpu) == 0; if (!nv) return; }
      uint t, x; Nvml.Last l; Nvml.Speicher s; if (Nvml.nvmlDeviceGetTemperature(gpu, 0, out t) != 0) { Nvml.nvmlShutdown(); nv = false; return; }   // z. B. nach einem Treiberwechsel
      w.Gpu = true; w.GpuTemp = (int)t; if (Nvml.nvmlDeviceGetUtilizationRates(gpu, out l) == 0) w.GpuLast = (int)l.Gpu; if (Nvml.nvmlDeviceGetClockInfo(gpu, 0, out x) == 0) w.GpuTakt = (int)x; if (Nvml.nvmlDeviceGetClockInfo(gpu, 2, out x) == 0) w.GpuSpeicherTakt = (int)x; if (Nvml.nvmlDeviceGetMaxClockInfo(gpu, 0, out x) == 0) w.GpuTaktMax = (int)x;
      if (Nvml.nvmlDeviceGetMemoryInfo(gpu, out s) == 0) { w.VramBelegt = s.Belegt / 1073741824.0; w.VramGesamt = s.Gesamt / 1073741824.0; }
      if (Nvml.nvmlDeviceGetPowerUsage(gpu, out x) == 0) w.GpuWatt = x / 1000.0; if (Nvml.nvmlDeviceGetEnforcedPowerLimit(gpu, out x) == 0 && x > 0) w.GpuGrenze = x / 1000.0; if (Nvml.nvmlDeviceGetFanSpeed(gpu, out x) == 0) w.GpuLuefter = (int)x;
      uint g1, g2, br; int st; if (Nvml.nvmlDeviceGetCurrPcieLinkGeneration(gpu, out g1) == 0 && Nvml.nvmlDeviceGetMaxPcieLinkGeneration(gpu, out g2) == 0 && Nvml.nvmlDeviceGetCurrPcieLinkWidth(gpu, out br) == 0) w.Pcie = "Gen " + g1 + "/" + g2 + " x" + br; if (Nvml.nvmlDeviceGetPerformanceState(gpu, out st) == 0) w.GpuStufe = st;
      ulong br2; uint mi, ma; if (Nvml.nvmlDeviceGetCurrentClocksThrottleReasons(gpu, out br2) == 0) w.GpuBremse = (br2 & 0x68) != 0 ? "Temperatur" : (br2 & 0x80) != 0 ? "Stromversorgung" : (br2 & 4) != 0 ? "Powerlimit" : (br2 & 1) != 0 ? "Leerlauf" : "keine"; if (Nvml.nvmlDeviceGetPowerManagementLimitConstraints(gpu, out mi, out ma) == 0) w.GpuGrenzeMax = ma / 1000.0;
      if (Treiber == "–") { var v = new byte[80]; if (Nvml.nvmlSystemGetDriverVersion(v, 80) == 0) Treiber = System.Text.Encoding.ASCII.GetString(v).Split('\0')[0]; }
    } catch (DllNotFoundException x) { Log.Fehler("NVIDIA", x); nvVersuch = DateTime.Now.AddHours(1); } catch (EntryPointNotFoundException x) { Log.Fehler("NVIDIA", x); nvVersuch = DateTime.Now.AddHours(1); nv = false; }
  }
  void Netz(Werte w) {
    var jetzt = DateTime.UtcNow; double s = (jetzt - netzZeit).TotalSeconds; var neu = new Dictionary<string, long[]>();
    int best; if (Win.GetBestInterface(0x09090909, out best) != 0) best = -1;
    foreach (var n in NetworkInterface.GetAllNetworkInterfaces()) { if (n.OperationalStatus != OperationalStatus.Up || n.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue; var ei = n.GetIPProperties(); IPv4InterfaceProperties v4; try { v4 = ei.GetIPv4Properties(); } catch (NetworkInformationException) { continue; } if (v4 == null || v4.Index != best) continue;
      var z = n.GetIPStatistics(); var a = new[] { z.BytesReceived, z.BytesSent }; neu[n.Id] = a; long[] v; if (s < 60 && netz.TryGetValue(n.Id, out v)) { w.Laden = Math.Max(0, a[0] - v[0]) / s; w.Senden = Math.Max(0, a[1] - v[1]) / s; } w.Geladen = a[0]; w.Gesendet = a[1]; w.Geraet = n.Name;
      foreach (var u in ei.UnicastAddresses) if (u.Address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork) { w.Ip = u.Address.ToString(); break; } foreach (var g in ei.GatewayAddresses) if (g.Address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork) { gateway = g.Address.ToString(); break; } foreach (var ns in ei.DnsAddresses) if (ns.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork) { w.Dns = ns.ToString(); break; }
      double t = n.Speed / 1e6; w.Tempo = t <= 0 ? "–" : t >= 1000 ? (t / 1000).ToString(t % 1000 != 0 ? "N1" : "N0", CultureInfo.GetCultureInfo("de-DE")) + " Gbit/s" : t.ToString("N0") + " Mbit/s"; }
    netz = neu; netzZeit = jetzt;
  }
  // Kurzer Stand ins Protokoll: was kommt an, was fehlt
  public void Bericht(Werte w) { Func<object, string> f = x => x == null ? "FEHLT" : "" + x; Log.Zeile("STAND " + CpuName + " | " + BrettName + " | " + GpuName + " Treiber " + Treiber);
    Log.Zeile("  CPU Last " + F.Z(w.CpuLast, 0) + " %, Takt " + F.Z(w.CpuTakt, 2) + ", Watt " + f(w.CpuWatt) + ", Temp " + f(w.CpuTemp) + ", Vcore " + f(w.Vcore) + ", Luefter " + f(w.LuefterCpu) + " / " + f(w.LuefterGehaeuse) + ", Threads " + w.Faeden.Length);
    Log.Zeile("  GPU " + (w.Gpu ? w.GpuTemp + " Grad, " + w.GpuLast + " %, " + F.Z(w.GpuWatt, 0) + " W, Hot Spot " + f(w.HotSpot) + ", Luefterwerte " + w.GpuDreh.Count : "FEHLT")); Log.Zeile("  Board Wandler " + f(w.Vrm) + ", Chipsatz " + f(w.Chipsatz) + ", Gehaeuse " + f(w.Gehaeuse) + ", Batterie " + f(w.Batterie));
    Log.Zeile("  Netz " + (w.Geraet == "" ? "FEHLT" : w.Geraet) + ", Tempo " + w.Tempo + ", Router " + w.Router + ", Internet " + w.Internet + ", oeffentliche IP " + (w.Oeffentlich == "–" ? "FEHLT" : "da")); foreach (var p in w.Platten) Log.Zeile("  " + p.Name + " " + F.Z(p.Gesamt / 1e9, 0) + " GB, SSD " + (p.Ssd == null ? "FEHLT" : f(p.Ssd.Temp) + " Grad, " + f(p.Ssd.Leben) + " %")); }
  public Werte Hole() {
    var w = new Werte(); Pdh.PdhCollectQueryData(q); w.CpuLast = Math.Min(100, Lies(cLast) ?? 0); w.CpuTakt = (Lies(cTakt) ?? 0) * nenn / 100000; var mw = Lies(cWatt); if (mw > 0) w.CpuWatt = mw / 1000;
    w.Faeden = cFaden.Select(c => Math.Min(100, Lies(c) ?? 0)).ToArray(); w.Lesen = Lies(cLesen) ?? 0; w.Schreiben = Lies(cSchreiben) ?? 0;
    if (Fremd) brett = null; w.CpuTemp = Brett(2); w.Vrm = Brett(4); w.Chipsatz = Brett(1); w.Gehaeuse = Brett(0); Grafik(w); if (!w.Gpu) Adl.Lies(w, ref Treiber); Hwinfo.Lies(w); w.RamTakt = ramTakt; if (w.RamVolt == null && ramVolt > 0) w.RamVolt = ramVolt; w.CpuGrenze = Lies(cGrenze); try { Netz(w); } catch (Exception x) { Log.Fehler("Netzwerk", x); } w.Router = router; w.Internet = internet; w.Oeffentlich = oeffentlich; w.Ausgelagert = ausgelagert;
    var m = new Win.Mem(); if (Win.GlobalMemoryStatusEx(m)) { w.RamGesamt = m.Ges / 1073741824.0; w.RamBelegt = (m.Ges - m.Frei) / 1073741824.0; }
    var sd = ssds; var li = linux; Ssd sg; if (sd.TryGetValue(Environment.SystemDirectory[0], out sg)) w.Ssd = sg.Temp;
    foreach (var d in DriveInfo.GetDrives()) try { if (d.DriveType != DriveType.Fixed || !d.IsReady) continue; bool deb = d.DriveFormat == "ext4"; Ssd x; if (!sd.TryGetValue(d.Name[0], out x) && deb) x = li.OrderBy(y => Math.Abs(y.Key - d.TotalSize)).Select(y => y.Value).FirstOrDefault();   // Debian-Laufwerk: Partition an der Groesse erkennen
      string n = deb ? "Debian" : d.Name[0] == Environment.SystemDirectory[0] ? "Windows" : d.VolumeLabel == "" ? "Laufwerk" : char.ToUpper(d.VolumeLabel[0]) + d.VolumeLabel.Substring(1); w.Platten.Add(new Laufwerk { Pfad = d.Name, Name = n + " (" + d.Name.Substring(0, 2) + ")", Gesamt = d.TotalSize, Frei = d.TotalFreeSpace, Ssd = x }); } catch { }
    w.Laufzeit = TimeSpan.FromMilliseconds(Win.GetTickCount64()); if (Beispiel) { w.Ip = "192.0.2.20"; w.Oeffentlich = "203.0.113.45"; w.Dns = "192.0.2.1"; } return w;
  }
}

// ---------- Oberflaeche nach dem Debian-Miniprogramm ----------
static class F {
  static readonly CultureInfo deutsch = CultureInfo.GetCultureInfo("de-DE"), englisch = CultureInfo.GetCultureInfo("en-US"); public static CultureInfo De { get { return Sprache.En ? englisch : deutsch; } } public static readonly FontFamily Schrift = new FontFamily("Segoe UI");
  public static SolidColorBrush B(string s, double a = 1) { var c = (Color)ColorConverter.ConvertFromString(s); c.A = (byte)Math.Round(255 * a); var b = new SolidColorBrush(c); b.Freeze(); return b; }
  public static readonly Brush Weiss = B("#FFFFFF"), Matt = B("#93A0AD"), Text = B("#D5DCE4"), Einheit = B("#A9B4C0"), Spur = B("#FFFFFF", .10), Kachel = B("#FFFFFF", .055), Rot = B("#FF5252"), Orange = B("#FFB300"), Gruen = B("#76B900"), Blau = B("#29B6F6"), Lila = B("#AB7DF6"), Hellgruen = B("#9BE015"), Tuerkis = B("#26C6A6"), Koralle = B("#FF8A50"), Gelb = B("#FFCA4F");
  public static string Z(double v, int n) { return v.ToString("N" + n, De); }
  public static FormattedText Ft(string s, double g, Brush b, bool fett) { return new FormattedText(Sprache.L(s), De, FlowDirection.LeftToRight, new Typeface(Schrift, FontStyles.Normal, fett ? FontWeights.SemiBold : FontWeights.Normal, FontStretches.Normal), g, b); }
  public static TextBlock T(string s, double g, Brush b, bool fett = false) { return new Textfeld { Text = s, FontSize = g, Foreground = b, FontWeight = fett ? FontWeights.SemiBold : FontWeights.Normal, TextTrimming = TextTrimming.CharacterEllipsis }; }
  public static string Menge(double b) { string[] e = { "B", "KB", "MB", "GB", "TB" }; int i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++; } return Z(b, i < 2 || b >= 100 ? 0 : 1) + " " + e[i]; }
  public static string Rate(double b) { return b < 50000 ? "0 MB/s" : Z(b / 1e6, b < 1e7 ? 1 : 0) + " MB/s"; }
}
class Ring : FrameworkElement {
  readonly string titel; string wert = "–", einheit; double anteil; Brush farbe; const double W = 112, U = .88;
  public string Titel { get { return titel; } } public string Wert { get { return wert; } } public string Einheit { get { return einheit; } } public double Anteil { get { return anteil; } } public Brush Farbton { get { return farbe; } }
  public Ring(string t, string e, Brush f) { titel = t; einheit = e; farbe = f; Width = W; Height = W + 19; }
  public void Setze(string w, double a, Brush f = null, string e = null) { wert = w; anteil = double.IsNaN(a) ? 0 : Math.Max(0, Math.Min(1, a)); if (f != null) farbe = f; if (e != null) einheit = e; InvalidateVisual(); }
  public void Farbe(Brush f) { farbe = f; InvalidateVisual(); }
  static Geometry Bogen(double grad) { double r = W / 2 - 6 * U, m = W / 2, s = 135 * Math.PI / 180, z = (135 + grad) * Math.PI / 180; var g = new StreamGeometry(); using (var c = g.Open()) { c.BeginFigure(new Point(m + r * Math.Cos(s), m + r * Math.Sin(s)), false, false); c.ArcTo(new Point(m + r * Math.Cos(z), m + r * Math.Sin(z)), new Size(r, r), 0, grad > 180, SweepDirection.Clockwise, true, false); } g.Freeze(); return g; }
  static Pen Stift(Brush b) { return new Pen(b, 8 * U) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round }; }
  protected override void OnRender(DrawingContext d) { d.DrawRectangle(Brushes.Transparent, null, new Rect(0, 0, ActualWidth, ActualHeight)); d.DrawGeometry(null, Stift(F.Spur), Bogen(270)); d.DrawGeometry(null, Stift(farbe), Bogen(Math.Max(.5, 270 * anteil))); var a = F.Ft(wert, 30 * U, F.Weiss, true); if (a.Width > 78) a = F.Ft(wert, 30 * U * 78 / a.Width, F.Weiss, true); var b = F.Ft(einheit, 12 * U, F.Einheit, false); var c = F.Ft(titel, 13 * U, F.Text, false); double y = W / 2 - (a.Height + b.Height) / 2; d.DrawText(a, new Point(W / 2 - a.Width / 2, y)); d.DrawText(b, new Point(W / 2 - b.Width / 2, y + a.Height)); d.DrawText(c, new Point(W / 2 - c.Width / 2, W - 4 * U)); }
}
// Verlauf in drei Stufen: 2 Minuten, 1 Stunde, 24 Stunden. Luecken (Ruhezustand) sind NaN.
class Reihe {
  public static readonly int[] Punkte = { 60, 120, 288 }; static readonly double[] laenge = { 2, 30, 300 }; public static readonly string[] Namen = { "Letzte 2 Minuten", "Letzte Stunde", "Letzte 24 Stunden" };
  readonly List<double>[] fertig = { new List<double>(), new List<double>(), new List<double>() }; readonly double[] summe = new double[3], hoch = new double[3]; readonly int[] zahl = new int[3]; readonly long[] fach = new long[3]; readonly bool spitzen;
  public Reihe(bool sp) { spitzen = sp; }   // Netzwerk: hoechster Wert je Abschnitt, sonst Mittelwert
  public void Neu(double v) { Neu(v, (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds); }
  public void Neu(double v, double zeit) { var f0 = fertig[0]; f0.Add(v); if (f0.Count > 60) f0.RemoveAt(0);
    for (int i = 1; i < 3; i++) { long f = (long)(zeit / laenge[i]); if (zahl[i] > 0 && f != fach[i]) { var l = fertig[i]; l.Add(Wert(i)); long lu = Math.Max(0, Math.Min(Punkte[i], f - fach[i] - 1)); for (long n = 0; n < lu; n++) l.Add(double.NaN); while (l.Count > Punkte[i] - 1) l.RemoveAt(0); summe[i] = hoch[i] = 0; zahl[i] = 0; }
      fach[i] = f; summe[i] += v; zahl[i]++; hoch[i] = Math.Max(hoch[i], v); } }
  double Wert(int i) { return spitzen ? hoch[i] : summe[i] / zahl[i]; }
  public List<double> Werte(int i) { var l = new List<double>(fertig[i]); if (i > 0 && zahl[i] > 0) l.Add(Wert(i)); return l; }
}
class Kurve : FrameworkElement {
  public readonly Reihe A, B; Brush fa, fb, fla, flb; readonly double tonA, tonB; readonly bool frei; public double Spitze = 125000, FestMax; public List<double> FestA, FestB; public string HexA, HexB; public int Stufe; public TextBlock Schild;
  public Kurve(string ca, string cb, double ta, double tb, bool freieHoehe = false) { tonA = ta; tonB = tb; FarbeA(ca); FarbeB(cb); frei = freieHoehe; A = new Reihe(frei); B = new Reihe(frei); Height = 44; }
  public void FarbeA(string c) { HexA = c; fa = F.B(c); fla = F.B(c, tonA); InvalidateVisual(); }
  public void FarbeB(string c) { HexB = c; fb = F.B(c); flb = tonB > 0 ? F.B(c, tonB) : null; InvalidateVisual(); }
  public void Neu(double x, double y) { A.Neu(x); B.Neu(y); Rechne(); }
  public void Weiter() { Stufe = (Stufe + 1) % 3; Rechne(); }
  public void Rechne() { if (Schild != null) Schild.Text = Reihe.Namen[Stufe]; if (frei) Spitze = Math.Max(125000, A.Werte(Stufe).Concat(B.Werte(Stufe)).Where(v => !double.IsNaN(v)).DefaultIfEmpty(0).Max()); InvalidateVisual(); }
  void Linie(DrawingContext d, List<double> alle, Brush f, Brush fl) { double br = ActualWidth, h = ActualHeight; int n = FestA != null ? 60 : Reihe.Punkte[Stufe], ab = n - alle.Count; var p = new List<Point>();
    for (int i = 0; i <= alle.Count; i++) { if (i < alle.Count && !double.IsNaN(alle[i])) { p.Add(new Point((ab + i) * br / (n - 1), h - 1.5 - Math.Min(1, alle[i] / (FestA != null ? FestMax : frei ? Spitze : 100)) * (h - 3))); continue; } if (p.Count > 1) Zug(d, p, f, fl, h); p = new List<Point>(); } }
  static void Zug(DrawingContext d, List<Point> p, Brush f, Brush fl, double h) {
    if (fl != null) { var g = new StreamGeometry(); using (var c = g.Open()) { c.BeginFigure(new Point(p[0].X, h), true, true); c.PolyLineTo(p, false, false); c.LineTo(new Point(p[p.Count - 1].X, h), false, false); } d.DrawGeometry(fl, null, g); }
    var l = new StreamGeometry(); using (var c = l.Open()) { c.BeginFigure(p[0], false, false); c.PolyLineTo(p.Skip(1).ToList(), true, true); } d.DrawGeometry(null, new Pen(f, 1.8) { LineJoin = PenLineJoin.Round }, l); }
  protected override void OnRender(DrawingContext d) { d.DrawRectangle(Brushes.Transparent, null, new Rect(0, 0, ActualWidth, ActualHeight)); d.DrawRectangle(F.Spur, null, new Rect(0, ActualHeight - 1, ActualWidth, 1)); Linie(d, FestA ?? A.Werte(Stufe), fa, fla); Linie(d, FestB ?? B.Werte(Stufe), fb, flb); }
}
class Balken : Border {
  readonly Border f; double a; public Balken(double h) { f = new Border { HorizontalAlignment = HorizontalAlignment.Left, CornerRadius = new CornerRadius(h / 2) }; Height = h; CornerRadius = new CornerRadius(h / 2); Background = F.Spur; Child = f; SizeChanged += (s, e) => Male(); }
  void Male() { f.Width = Math.Min(ActualWidth, Math.Max(Height, a * ActualWidth)); } public void Setze(double x, Brush b) { a = double.IsNaN(x) ? 0 : Math.Max(0, Math.Min(1, x)); f.Background = b; Male(); }
}
class Platz { public static Brush Farbe = F.Gelb; public StackPanel Bild = new StackPanel(); readonly TextBlock t = F.T("", 13, F.Text), w = F.T("", 13, F.Weiss, true); readonly TextBlock z = F.T("", 11, F.Matt); readonly Balken b = new Balken(8);
  public Platz() { var g = new Grid(); w.HorizontalAlignment = HorizontalAlignment.Right; g.Children.Add(t); g.Children.Add(w); b.Margin = new Thickness(0, 4, 0, 0); z.Margin = new Thickness(0, 2, 0, 0); Bild.Children.Add(g); Bild.Children.Add(b); Bild.Children.Add(z); Bild.Margin = new Thickness(0, 9, 0, 0); Bild.Background = Brushes.Transparent; }
  public void Setze(Laufwerk l) { Bild.Tag = "bPlatz:" + l.Pfad; double a = 1 - l.Frei / l.Gesamt; t.Text = l.Name; w.Text = F.Z(l.Frei / 1e9, 0) + " GB frei von " + F.Z(l.Gesamt / 1e9, 0) + " GB"; b.Setze(a, a >= .95 ? F.Rot : a >= .85 ? F.Orange : Farbe); var s = l.Ssd; z.Text = s == null ? "" : (s.Temp == null ? "" : s.Temp + " °C") + (s.Temp != null && s.Leben != null ? "  ·  " : "") + (s.Leben == null ? "" : "Restlebensdauer " + s.Leben + " %"); z.Visibility = z.Text == "" ? Visibility.Collapsed : Visibility.Visible; z.Foreground = s != null && (s.Temp >= 70 || s.Leben <= 10) ? F.Rot : s != null && (s.Temp >= 60 || s.Leben <= 25) ? F.Orange : F.Matt; } }

class Extrem { public double Min, Max; public Func<double, string> Text; }
class Warnung { public string Id, Ber, Kurz, Text; public int Noetig; }
// Meldet erst, wenn ein Zustand mehrere Messungen (je 2 s) anhaelt, und danach hoechstens alle 30 Minuten
class Waechter {
  readonly Dictionary<string, int> da = new Dictionary<string, int>(), aus = new Dictionary<string, int>(); readonly Dictionary<string, double> gemeldet = new Dictionary<string, double>(); int start; public readonly Dictionary<string, Warnung> Aktiv = new Dictionary<string, Warnung>();
  public List<Warnung> Pruefe(List<Warnung> w, double jetzt) { start++; var neu = new List<Warnung>();
    foreach (var x in w) { int n; da.TryGetValue(x.Id, out n); da[x.Id] = ++n; aus[x.Id] = 0; if (n < x.Noetig) continue; bool frisch = !Aktiv.ContainsKey(x.Id); Aktiv[x.Id] = x; if (!frisch) continue; if (x.Id.StartsWith("voll") && start <= 5) { gemeldet[x.Id] = double.PositiveInfinity; continue; }   // schon beim Start voll: nur Farbe
      double g; if (!gemeldet.TryGetValue(x.Id, out g) || jetzt - g > 1800) { neu.Add(x); gemeldet[x.Id] = jetzt; } }
    foreach (string id in da.Keys.Where(k => !w.Any(x => x.Id == k)).ToList()) if (++aus[id] >= 5) { da.Remove(id); aus.Remove(id); Aktiv.Remove(id); if (gemeldet.ContainsKey(id) && double.IsInfinity(gemeldet[id])) gemeldet.Remove(id); }
    return neu; }
  public Warnung Fuer(string ber) { return Aktiv.Values.Where(x => x.Ber == ber).OrderBy(x => x.Id).FirstOrDefault(); }
  public static List<Warnung> Aus(Werte w) { var l = new List<Warnung>(); Action<string, string, string, string, int> a = (id, b, k, t, n) => l.Add(new Warnung { Id = id, Ber = b, Kurz = k, Text = t, Noetig = n });
    if (w.CpuTemp >= Grenze.Cpu.Wert) a("cpu", "c", "Zu heiß: " + w.CpuTemp + " °C", "Der Prozessor ist seit mindestens 30 Sekunden " + w.CpuTemp + " °C heiß.", 15);
    if (w.LuefterCpu < 1 && w.CpuTemp >= 80) a("luefter", "c", "CPU-Lüfter steht bei " + w.CpuTemp + " °C", "Der CPU-Lüfter steht, obwohl der Prozessor " + w.CpuTemp + " °C heiß ist.", 30);
    if (w.Gpu && w.GpuTemp >= Grenze.Gpu.Wert) a("gpu", "g", "Zu heiß: " + w.GpuTemp + " °C", "Die Grafikkarte ist seit mindestens 30 Sekunden " + w.GpuTemp + " °C heiß.", 15); else if (w.HotSpot >= Grenze.HotSpot.Wert) a("hotspot", "g", "Hot Spot zu heiß: " + F.Z(w.HotSpot.Value, 0) + " °C", "Der heißeste Punkt der Grafikkarte hat " + F.Z(w.HotSpot.Value, 0) + " °C.", 15);
    if (w.Gpu && w.GpuLuefter == 0 && w.GpuTemp >= 80) a("gpuluefter", "g", "Lüfter steht bei " + w.GpuTemp + " °C", "Der Lüfter der Grafikkarte steht, obwohl sie " + w.GpuTemp + " °C heiß ist.", 30);
    if (w.Vrm >= Grenze.Vrm.Wert) a("vrm", "b", "Spannungswandler: " + w.Vrm + " °C", "Die Spannungswandler sind seit mindestens 30 Sekunden " + w.Vrm + " °C heiß.", 15);
    foreach (var p in w.Platten.Where(y => Einst.Sicht("bPlatz:" + y.Pfad))) { if (p.Gesamt > 0 && 1 - p.Frei / p.Gesamt >= Grenze.Voll.Wert / 100.0) a("voll" + p.Pfad, "b", p.Name + " ist fast voll", "Auf " + p.Name + " sind nur noch " + F.Menge(p.Frei) + " frei.", 1); if (p.Ssd != null && p.Ssd.Temp >= Grenze.Ssd.Wert) a("ssd" + p.Pfad, "b", p.Name + " ist zu heiß: " + p.Ssd.Temp + " °C", p.Name + " ist " + p.Ssd.Temp + " °C heiß.", 15); }
    return l; }
}
// Meldung ueber ein kurz eingeblendetes Symbol in der Taskleiste
static class Melder {
  static System.Windows.Forms.NotifyIcon n; static System.Windows.Threading.DispatcherTimer t;
  public static void Melde(Warnung w) { try { if (n == null) { n = new System.Windows.Forms.NotifyIcon { Icon = System.Drawing.SystemIcons.Warning, Text = "Systempanel" }; t = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromSeconds(20) }; t.Tick += (s, e) => Weg(); } n.Visible = true; n.ShowBalloonTip(10000, Sprache.L(w.Kurz), Sprache.L(w.Text), System.Windows.Forms.ToolTipIcon.Warning); t.Stop(); t.Start(); Log.Zeile("WARNUNG " + w.Kurz); } catch (Exception x) { Log.Fehler("Meldung", x); } }
  public static void Hinweis(string titel, string text) { Melde(new Warnung { Kurz = titel, Text = text }); }
  public static void Weg() { if (t != null) t.Stop(); if (n != null) n.Visible = false; }
}
// Die drei Programme mit der hoechsten Last; wird nur gemessen, solange der Mauszeiger darauf steht
static class Verbraucher {
  static List<string> Drei(Dictionary<string, double> d) { return d.Where(x => x.Value >= .1).OrderByDescending(x => x.Value).Take(3).Select(x => x.Key + "  " + F.Z(x.Value, x.Value < 10 ? 1 : 0) + " %").ToList(); }
  static void Plus(Dictionary<string, double> d, string n, double v) { double a; d.TryGetValue(n, out a); d[n] = a + v; }
  static Dictionary<int, KeyValuePair<string, double>> Zeiten() { var r = new Dictionary<int, KeyValuePair<string, double>>(); foreach (var p in System.Diagnostics.Process.GetProcesses()) { try { if (p.Id != 0) r[p.Id] = new KeyValuePair<string, double>(p.ProcessName, p.TotalProcessorTime.TotalMilliseconds); } catch { } finally { p.Dispose(); } } return r; }
  public static List<string> Cpu() { var a = Zeiten(); var u = System.Diagnostics.Stopwatch.StartNew(); Thread.Sleep(1000); var b = Zeiten(); double ms = u.Elapsed.TotalMilliseconds * Environment.ProcessorCount; var d = new Dictionary<string, double>(); foreach (var x in b) { KeyValuePair<string, double> v; if (a.TryGetValue(x.Key, out v) && v.Key == x.Value.Key) Plus(d, x.Value.Key, (x.Value.Value - v.Value) / ms * 100); } return Drei(d); }
  // Wie im Task-Manager: je Programm der am staerksten belegte Teil der Grafikkarte
  public static List<string> Gpu() { IntPtr q, c; var d = new Dictionary<string, double>(); if (Pdh.PdhOpenQueryW(null, IntPtr.Zero, out q) != 0) return Drei(d); try { if (Pdh.PdhAddEnglishCounterW(q, @"\GPU Engine(*)\Utilization Percentage", IntPtr.Zero, out c) != 0) return Drei(d); Pdh.PdhCollectQueryData(q); Thread.Sleep(1000); Pdh.PdhCollectQueryData(q);
      uint gr = 0, n; Pdh.PdhGetFormattedCounterArrayW(c, 0x200, ref gr, out n, IntPtr.Zero); if (gr == 0) return Drei(d); var m = Marshal.AllocHGlobal((int)gr); try { if (Pdh.PdhGetFormattedCounterArrayW(c, 0x200, ref gr, out n, m) != 0) return Drei(d); var je = new Dictionary<string, double>();
        for (int i = 0; i < n; i++) { var o = new IntPtr(m.ToInt64() + i * 24); var r = System.Text.RegularExpressions.Regex.Match(Marshal.PtrToStringUni(Marshal.ReadIntPtr(o)), @"^pid_(\d+)_.*?_eng_(\d+)"); if (r.Success && Marshal.ReadInt32(o, 8) <= 1) Plus(je, r.Groups[1].Value + "|" + r.Groups[2].Value, BitConverter.Int64BitsToDouble(Marshal.ReadInt64(o, 16))); }
        foreach (var g in je.GroupBy(x => x.Key.Split('|')[0])) { string name = "Programm " + g.Key; try { using (var p = System.Diagnostics.Process.GetProcessById(int.Parse(g.Key))) name = p.ProcessName; } catch { } Plus(d, name, g.Max(x => x.Value)); } } finally { Marshal.FreeHGlobal(m); } } finally { Pdh.PdhCloseQuery(q); } return Drei(d); }
}
// Doppelklick: das Panel hat Administratorrechte, die geoeffneten Programme sollen keine bekommen.
static class Oeffnen {
  static string PF(string s) { return System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), s); }
  static readonly string hw = PF(@"HWiNFO64\HWiNFO64.EXE");
  public static KeyValuePair<string, string> Ziel(string z) {
    if (z.StartsWith("bPlatz:")) return P(z.Substring(7).TrimEnd('\\') + " im Explorer", z.Substring(7));
    if (z == "cCPU-Lüfter" || z == "bGehäuselüfter" || z == "bSpannungswandler" || z == "bMainboard" || z == "bBIOS-Batterie") return File.Exists(hw) ? P("HWiNFO", hw) : P("Internetseite von HWiNFO", "https://www.hwinfo.com");
    if (z[0] == 'o') return File.Exists(hw) ? P("HWiNFO", hw) : P("Internetseite von HWiNFO", "https://www.hwinfo.com"); if (z[0] == 'c') return P("Task-Manager", System.IO.Path.Combine(Environment.SystemDirectory, "Taskmgr.exe")); if (z[0] == 'n') return P("Netzwerkverbindungen", "shell:::{7007ACC7-3202-11D1-AAD2-00805FC1270E}"); if (z[0] == 'b') return P("Dieser PC", "shell:MyComputerFolder");
    string nv = PF(@"NVIDIA Corporation\NVIDIA App\CEF\NVIDIA App.exe"), amd = PF(@"AMD\CNext\CNext\RadeonSoftware.exe"), alt = PF(@"NVIDIA Corporation\Control Panel Client\nvcplui.exe"); return File.Exists(nv) ? P("NVIDIA App", nv) : File.Exists(alt) ? P("NVIDIA Systemsteuerung", alt) : File.Exists(amd) ? P("AMD Software", amd) : P("Anzeigeeinstellungen", "ms-settings:display"); }
  static KeyValuePair<string, string> P(string a, string b) { return new KeyValuePair<string, string>(a, b); }
  static object Ruf(object o, string n, System.Reflection.BindingFlags f, params object[] a) { return o.GetType().InvokeMember(n, f, null, o, a); }
  // Bittet die Desktop-Oberflaeche (laeuft mit normalen Rechten), das Ziel zu oeffnen
  static void Normal(string was) { Win.AllowSetForegroundWindow(-1); var sw = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("9BA05972-F6A8-11CF-A442-00A0C90A8F39"))); var a = new object[] { 0, null, 8, 0, 1 }; var m = new System.Reflection.ParameterModifier(5); m[3] = true;
    var d = sw.GetType().InvokeMember("FindWindowSW", System.Reflection.BindingFlags.InvokeMethod, null, sw, a, new[] { m }, null, null); var app = Ruf(Ruf(d, "Document", System.Reflection.BindingFlags.GetProperty), "Application", System.Reflection.BindingFlags.GetProperty); Ruf(app, "ShellExecute", System.Reflection.BindingFlags.InvokeMethod, was, "", "", "open", 1); }
  // HWiNFO braucht ohnehin Administratorrechte: laufendes Fenster nach vorn holen, sonst starten
  static void Sensoren() { var p = System.Diagnostics.Process.GetProcessesByName("HWiNFO64"); if (p.Length == 0) { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(hw) { UseShellExecute = false }).Dispose(); return; } uint id = (uint)p[0].Id; IntPtr f = IntPtr.Zero; foreach (var x in p) x.Dispose();
    Win.EnumWindows((h, l) => { uint q; Win.GetWindowThreadProcessId(h, out q); if (q != id) return true; var s = new System.Text.StringBuilder(200); Win.GetWindowText(h, s, 200); if (s.ToString().StartsWith("HWiNFO") && s.ToString().Contains("Sensor")) { f = h; return false; } return true; }, IntPtr.Zero); if (f == IntPtr.Zero) return; Win.ShowWindow(f, 9); Win.SetForegroundWindow(f); }
  public static void Adresse(string was) { try { Normal(was); } catch (Exception x) { Log.Fehler("Adresse oeffnen", x); } }
  public static void Los(string z) { string was = Ziel(z).Value; try { if (was == hw) Sensoren(); else Normal(was); } catch (Exception x) { Log.Fehler("Oeffnen " + z, x); try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe"), "\"" + was + "\"") { UseShellExecute = false }).Dispose(); } catch (Exception y) { Log.Fehler("Explorer " + z, y); } } }
}

class Panel : Window {
  readonly Waechter wache = new Waechter(); readonly Dictionary<string, Extrem> extrem = new Dictionary<string, Extrem>(); readonly Dictionary<string, Border> flaechen = new Dictionary<string, Border>(); readonly Dictionary<string, string> farben = new Dictionary<string, string>(); Werte letzte; bool melden = true, erst = true, vollStart;
  readonly List<KeyValuePair<string, Action<string>>> maler = new List<KeyValuePair<string, Action<string>>>(); readonly List<Teil> teile = new List<Teil>(); readonly List<Grid> gitter = new List<Grid>(); List<Laufwerk> laufwerke = new List<Laufwerk>(); Brush cFarbe = F.Blau; Brush vramFarbe; Vollbild voll; Optionen opt;
  readonly Grid kopf = new Grid { Margin = new Thickness(5, 0, 5, 8), Visibility = Visibility.Collapsed }; readonly TextBlock kopfName = new TextBlock { FontSize = 20, Foreground = F.Weiss, FontWeight = FontWeights.SemiBold, TextTrimming = TextTrimming.CharacterEllipsis }; readonly TextBlock kopfZeit = F.T("", 20, F.Gelb, true); readonly TextBlock kopfLauf = F.T("", 15, F.B("#5FE0B7"), true); string zeitText = ""; readonly Image kopfLogo = new Image { Stretch = Stretch.Uniform, StretchDirection = StretchDirection.Both, HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Top, IsHitTestVisible = false }; BitmapSource logo; readonly Dictionary<string, StackPanel> titelFeld = new Dictionary<string, StackPanel>(); readonly Grid huelle = new Grid();
  public Image LogoBild { get { return kopfLogo; } } public static int LogoMax { get { return Einst.B("kopf.name", false) ? 90 : 56; } }   // hoeher wuerde das Logo Werte verdecken
  // Ueberschriften unter dem Logo weichen nach links aus
  public void Platzlassen(Border unterLogo) { unterLogoFeld = unterLogo; double br = logo == null ? 0 : kopfLogo.Width + 6; foreach (var x in titelFeld) x.Value.Margin = new Thickness(15, 0, flaechen[x.Key] == unterLogo ? br : 0, 0); }
  // Zugriff fuer Optionsfenster und Vollbild
  public string[] KopfText { get { return new[] { FernAn ? FernBau.S(Fern, "rechner") : kopfName.Text, zeitText, kopfLauf.Text }; } }
  public Grid Kopf { get { return kopf; } } public Dictionary<string, Border> Flaechen { get { return flaechen; } } public List<Teil> Teile { get { return teile; } } public List<Laufwerk> Laufwerke { get { return laufwerke; } } public Werte Letzte { get { return letzte; } }
  public int Groesse { get { return groesse; } set { groesse = value; } } public int Deckkraft { get { return deckkraft; } set { deckkraft = value; } } public bool Vorn { get { return vorn; } set { vorn = value; } } public bool Melden { get { return melden; } set { melden = value; } }
  readonly System.Windows.Controls.Primitives.Popup hin = new System.Windows.Controls.Primitives.Popup { AllowsTransparency = true, Placement = System.Windows.Controls.Primitives.PlacementMode.Mouse, StaysOpen = true, IsHitTestVisible = false, VerticalOffset = 14, HorizontalOffset = 8 }; readonly StackPanel hinText = new StackPanel(); readonly System.Windows.Threading.DispatcherTimer hinUhr = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromMilliseconds(500) }; string zone = ""; List<string> progs; bool misst;
  readonly StackPanel haupt = new StackPanel { Margin = new Thickness(8) }; StackPanel ab; readonly Sammler sa = new Sammler(); bool vorn; int groesse = 0, deckkraft = 90; readonly string bild; IntPtr hwnd; readonly Border flaeche; readonly ScaleTransform mass = new ScaleTransform(1, 1);
  TextBlock oUnter, cName, cUnter, gName, gUnter, nUnter, bUnter, vram, spitze, dl, dlM, ul, ulM; readonly Dictionary<string, TextBlock> k = new Dictionary<string, TextBlock>(); readonly List<Border> fb = new List<Border>(); readonly StackPanel plaetze = new StackPanel(); readonly List<Platz> pl = new List<Platz>();
  readonly Ring cLast = new Ring("Auslastung", "%", F.Blau), cTemp = new Ring("Temperatur", "°C", F.Gruen), cRam = new Ring("Arbeitsspeicher", "%", F.Lila), gLast = new Ring("Auslastung", "%", F.Blau), gTemp = new Ring("Temperatur", "°C", F.Gruen), gWatt = new Ring("Leistung", "W", F.Lila);
  readonly Kurve cK = new Kurve("#29B6F6", "#AB7DF6", .16, 0), gK = new Kurve("#29B6F6", "#9BE015", .16, 0), nK = new Kurve("#26C6A6", "#FF8A50", .18, .12, true); readonly Balken bVram = new Balken(9);

  // Bereich mit eigener, leicht getoenter Flaeche; Ueberschrift in der Farbe des Bereichs
  void Bereich(string ber, string titel, out TextBlock name, out TextBlock unter) {
    string farbe = Einst.Farbe(ber);
    ab = new StackPanel(); var fl = new Border { Tag = ber + "Bereich", CornerRadius = new CornerRadius(12), BorderThickness = new Thickness(1), Padding = new Thickness(11, 11, 11, 12), Child = ab }; flaechen[ber] = fl; farben[ber] = farbe; Toene(ber, false);
    var na = name = F.T(titel, 18, F.B(farbe), true); name.LineHeight = 22; name.LineStackingStrategy = LineStackingStrategy.BlockLineHeight; unter = F.T("", 12, F.Matt); var s = new StackPanel { Margin = new Thickness(15, 0, 0, 0) }; foreach (var x in new[] { name, unter }) s.Children.Add(new Viewbox { Child = x, StretchDirection = StretchDirection.DownOnly, HorizontalAlignment = HorizontalAlignment.Left }); titelFeld[ber] = s; titelText[ber] = name; unterText[ber] = unter; var g = new Grid(); var strich = new Border { Width = 5, Height = 34, CornerRadius = new CornerRadius(2.5), HorizontalAlignment = HorizontalAlignment.Left }; g.Children.Add(strich); g.Children.Add(s); ab.Children.Add(g); Mal(ber, f => { na.Foreground = F.B(f); strich.Background = F.B(f); }); }
  readonly Dictionary<string, TextBlock> titelText = new Dictionary<string, TextBlock>(), unterText = new Dictionary<string, TextBlock>();
  // ---- Fernanzeige: eigene Anzeige als Daten, ohne Adressen ----
  static Dictionary<string, object> J(params object[] a) { var d = new Dictionary<string, object>(); for (int i = 0; i < a.Length; i += 2) d[(string)a[i]] = a[i + 1]; return d; }
  static string Hex(Brush b) { var s = b as SolidColorBrush; return s == null ? "#FFFFFF" : string.Format("#{0:X2}{1:X2}{2:X2}", s.Color.R, s.Color.G, s.Color.B); }
  static readonly string[] geheim = { "nIP-Adresse", "nÖffentliche IP", "nDNS-Server" };
  Dictionary<string, object> Abbild(Werte w) {
    var be = new List<object>(); foreach (string b0 in flaechen.Keys) { string b = b0; if (!Einst.Sicht(b + "Bereich")) continue; var te = new List<object>(); Func<string, bool> da = id => Einst.Sicht(b + id);
      var ri = b == "c" ? new[] { cLast, cTemp, cRam } : b == "g" ? new[] { gLast, gTemp, gWatt } : new Ring[0]; var rl = ri.Where(x => da(x.Titel)).Select(x => J("t", x.Titel, "w", x.Wert, "e", x.Einheit, "a", Math.Round(x.Anteil, 3), "f", Hex(x.Farbton))).ToList(); if (rl.Count > 0) te.Add(J("typ", "ringe", "d", rl));
      if (b == "c" && da("Kerne")) te.Add(J("typ", "kerne", "f", farben[b], "d", w.Faeden.Select(x => Math.Round(x)).ToArray())); if (b == "g" && da("Grafikspeicher") && w.Gpu) te.Add(J("typ", "balken", "d", new[] { J("t", "Grafikspeicher", "r", vram.Text, "a", w.VramBelegt / w.VramGesamt, "f", farben[b]) }));
      if (b == "n") { var ra = new List<object>(); if (da("Herunterladen")) ra.Add(J("t", "▼  Herunterladen", "w", dl.Text, "u", dlM.Text, "f", farben[b])); if (da("Hochladen")) ra.Add(J("t", "▲  Hochladen", "w", ul.Text, "u", ulM.Text, "f", "#FF8A50")); if (ra.Count > 0) te.Add(J("typ", "raten", "d", ra)); }
      if (b == "b") { var pa = w.Platten.Where(x => da("Platz:" + x.Pfad)).Select(x => { double a = 1 - x.Frei / x.Gesamt; var s = x.Ssd; return J("t", x.Name, "r", F.Z(x.Frei / 1e9, 0) + " GB frei von " + F.Z(x.Gesamt / 1e9, 0) + " GB", "a", double.IsNaN(a) ? 0 : a, "f", a >= .95 ? "#FF5252" : a >= .85 ? "#FFB300" : farben[b], "u", s == null ? "" : string.Join("  ·  ", new[] { s.Temp == null ? "" : s.Temp + " °C", s.Leben == null ? "" : "Restlebensdauer " + s.Leben + " %" }.Where(y => y != "").ToArray())); }).ToList(); if (pa.Count > 0) te.Add(J("typ", "balken", "d", pa)); }
      var ids = teile.Where(x => x.Id.StartsWith(b) && k.ContainsKey(x.Id) && Einst.Sicht(x.Id) && !geheim.Contains(x.Id)).Select(x => new[] { x.Id, x.Titel }).ToList(); if (b == "o") ids.AddRange(k.Keys.Where(x => x.StartsWith("oE:")).Select(x => new[] { x, x.Substring(x.LastIndexOf('/') + 1) })); var ka = ids.Select(x => J("t", x[1], "w", k[x[0]].Text, "f", Hex(k[x[0]].Foreground))).ToList(); if (ka.Count > 0) te.Add(J("typ", "kacheln", "d", ka));
      var ku = b == "c" ? cK : b == "g" ? gK : b == "n" ? nK : null; if (ku != null && da("Kurve")) { Func<Reihe, object[]> re = r => r.Werte(0).Select(x => double.IsNaN(x) ? null : (object)Math.Round(x, 1)).ToArray(); var l1 = ku.A.Werte(0).Concat(ku.B.Werte(0)).Where(x => !double.IsNaN(x)).DefaultIfEmpty(0).Max(); double max = b == "n" ? Math.Max(125000, l1) : 100; te.Add(J("typ", "kurve", "a", re(ku.A), "b", re(ku.B), "fa", ku.HexA, "fb", ku.HexB, "na", b == "c" ? "Prozessor" : b == "g" ? "Auslastung" : "", "nb", b == "c" ? "Arbeitsspeicher" : b == "g" ? "Temperatur" : "", "max", max, "text", b == "n" && max > 125000 ? "Spitze " + F.Menge(max) + "/s" : "")); }
      string ti = titelText[b].Text; be.Add(J("id", b, "titel", ti, "unter", unterText[b].Text, "farbe", farben[b], "warn", wache.Fuer(b) != null, "teile", te)); }
    return J("v", 1, "rechner", Freigabe.Name, "system", "Windows", "sprache", Sprache.En ? "en" : "de", "bits", Einst.B("voll.bits", true), "an", Dauer(w.Laufzeit), "bereiche", be, "gross", Messwert.Sortiert().Where(x => x.An).Select(x => { var f = x.Farbe(w); return J("titel", Sprache.L(x.Name), "art", Sprache.L(x.Art), "w", x.Wert(w), "e", Sprache.L(x.Einheit), "f", Einst.Farbe(x.Ber), "fw", Hex(f), "rot", f == F.Rot, "g", x.Grenzen().ToArray(), "v", x.Verlauf().Select(y => double.IsNaN(y) ? null : (object)Math.Round(y, 3)).ToArray()); }).ToList()); }
  // ---- Fernanzeige: einen anderen Rechner zeigen; die eigenen Inhalte werden solange beiseitegelegt ----
  Empfang empfang; readonly Dictionary<string, UIElement> eigenes = new Dictionary<string, UIElement>(); string fernZiel = ""; public Dictionary<string, object> Fern; public bool FernAn { get { return empfang != null; } } public string FernStand = "";
  void FernSchalten() {
    string ziel = Einst.B("fern.zeigen", false) && bild == null ? Einst.S("fern.adresse") + "|" + Einst.S("fern.fremdcode") : ""; if (ziel == fernZiel) return; fernZiel = ziel; if (empfang != null) { empfang.Zu = true; empfang = null; Fern = null; FernStand = ""; haupt.Opacity = 1; foreach (var x in eigenes) flaechen[x.Key].Child = x.Value; eigenes.Clear(); foreach (string b in flaechen.Keys) Toene(b, wache.Fuer(b) != null); } if (ziel == "") return;
    FernStand = "Verbindung wird aufgebaut"; HinweisWeg(); foreach (var x in flaechen) { eigenes[x.Key] = x.Value.Child; x.Value.Child = null; } Empfang e = null; e = empfang = new Empfang(Einst.S("fern.adresse"), Einst.S("fern.fremdcode"), (j, f) => Dispatcher.BeginInvoke(new Action(() => { if (empfang != e || e == null) return; if (j != null) Fern = j; bool anders = FernStand != f; FernStand = f; haupt.Opacity = f == "" ? 1 : .45; FernZeigen(); if (anders && opt != null) opt.FernNeu(); })));
  }
  void FernZeigen() {
    if (empfang == null) return; string fn = (Fern == null ? "" : FernBau.S(Fern, "rechner")) + (FernStand == "" ? "" : (Fern == null ? "" : "  ·  ") + FernStand); kopfName.Inlines.Clear(); kopfName.Inlines.Add(new System.Windows.Documents.Run("Remote") { Foreground = F.Rot, FontWeight = FontWeights.Bold }); kopfName.Inlines.Add("   " + fn); Zeit(); kopf.Visibility = Visibility.Visible; var da = FernBau.L(Fern, "bereiche").ToDictionaryErst(x => FernBau.S(x, "id")); bool erster = true;
    foreach (string b in flaechen.Keys) { object o; var fl = flaechen[b]; if (!da.TryGetValue(b, out o)) { fl.Visibility = Visibility.Collapsed; fl.Child = null; continue; } double br = logo != null && (voll == null ? erster : fl == unterLogoFeld) ? kopfLogo.Width + 6 : 0; erster = false; fl.Visibility = Visibility.Visible; fl.Child = FernBau.Bereich(o, br); farbenFern(fl, FernBau.Hex(o, "farbe"), FernBau.S(o, "warn") == "True"); }
    if (voll != null) voll.FernNeu(); else { Stapeln(); Nachmessen(); } }
  static void farbenFern(Border fl, string f, bool rot) { if (rot) f = "#FF5252"; fl.Background = new LinearGradientBrush(F.B(f, rot ? .30 : .13).Color, F.B(f, rot ? .14 : .045).Color, 90); fl.BorderBrush = F.B(f, rot ? .75 : .22); }
  Border unterLogoFeld;
  void Mal(string ber, Action<string> a) { maler.Add(new KeyValuePair<string, Action<string>>(ber, a)); a(farben[ber]); }
  void Neuteil(string id, string titel, params FrameworkElement[] e) { teile.Add(new Teil { Id = id, Titel = titel, Stuecke = e }); }
  void Toene(string ber, bool rot) { string f = rot ? "#FF5252" : farben[ber]; flaechen[ber].Background = new LinearGradientBrush(F.B(f, rot ? .30 : .13).Color, F.B(f, rot ? .14 : .045).Color, 90); flaechen[ber].BorderBrush = F.B(f, rot ? .75 : .22); }
  void Unter(string ber, TextBlock t, string normal) { bool fern = empfang != null; var w = wache.Fuer(ber); t.Text = w == null ? normal : "⚠ " + w.Kurz; t.Foreground = w == null ? F.Matt : F.Rot; t.FontWeight = w == null ? FontWeights.Normal : FontWeights.SemiBold; if (!fern) Toene(ber, w != null); }
  void Ringe(string ber, params Ring[] r) { var g = new Grid { Margin = new Thickness(0, 9, 0, 0) }; foreach (var x in r) { x.Tag = ber + x.Titel; x.HorizontalAlignment = HorizontalAlignment.Center; g.Children.Add(x); Neuteil(ber + x.Titel, x.Titel, x); } gitter.Add(g); ab.Children.Add(g); }
  // Sichtbare Kacheln ohne Luecken anordnen
  public static void Ordne(Grid g) { var da = g.Children.Cast<FrameworkElement>().Where(x => x.Visibility == Visibility.Visible).ToList(); int sp = da.Count == 4 ? 2 : da.Count == 7 || da.Count == 8 ? 4 : Math.Min(3, da.Count); g.Visibility = sp == 0 ? Visibility.Collapsed : Visibility.Visible; g.ColumnDefinitions.Clear(); g.RowDefinitions.Clear(); if (sp == 0) return; for (int i = 0; i < sp; i++) g.ColumnDefinitions.Add(new ColumnDefinition()); for (int i = 0; i < da.Count; i++) { if (i % sp == 0) g.RowDefinitions.Add(new RowDefinition()); Grid.SetColumn(da[i], i % sp); Grid.SetRow(da[i], i / sp); } }
  void Kacheln(string vor, params string[] t) { var g = new Grid { Margin = new Thickness(-4, 5.5, -4, 0) }; for (int i = 0; i < t.Length; i++) { var b = Kachel(g, vor + t[i], t[i]); Neuteil(vor + t[i], t[i], b); } gitter.Add(g); ab.Children.Add(g); if (vor == "o") ocGitter = g; }
  Grid ocGitter; string ocStand = "";
  Border Kachel(Grid g, string tag, string titel) { var w = F.T("–", 15, F.Weiss, true); k[tag] = w; var u = F.T(titel, 11, F.Matt); var s = new StackPanel { VerticalAlignment = VerticalAlignment.Center }; s.Children.Add(new Viewbox { Child = u, StretchDirection = StretchDirection.DownOnly }); s.Children.Add(new Viewbox { Child = w, StretchDirection = StretchDirection.DownOnly, Height = 20 }); var b = new Border { Tag = tag, Height = 42, CornerRadius = new CornerRadius(8), Background = F.Kachel, Margin = new Thickness(4, 3.5, 4, 3.5), Padding = new Thickness(4, 0, 4, 0), Child = s }; g.Children.Add(b); return b; }
  // Frei gewaehlte Werte aus HWiNFO als weitere Kacheln
  void Eigene() { string soll = Einst.S("oc.eigene"); if (soll == ocStand) return; ocStand = soll; foreach (var x in ocGitter.Children.Cast<FrameworkElement>().Where(y => ("" + y.Tag).StartsWith("oE:")).ToList()) { k.Remove("" + x.Tag); ocGitter.Children.Remove(x); } foreach (string id in soll.Split('|')) if (id != "") Kachel(ocGitter, "oE:" + id, id.Substring(id.LastIndexOf('/') + 1)); }
  void Uebertakten(Werte w) { Func<double?, int, string, string> z = (x, n, e) => x == null ? "–" : F.Z(x.Value, n) + e; k["oRAM-Takt"].Text = w.RamTakt > 0 ? F.Z(w.RamTakt, 0) + " MT/s" : "–"; k["oRAM-Temperatur"].Text = z(w.RamTemp, 0, " °C"); k["oRAM-Temperatur"].Foreground = w.RamTemp >= 85 ? F.Rot : w.RamTemp >= 70 ? F.Orange : F.Weiss; k["oRAM-Spannung"].Text = z(w.RamVolt, 2, " V");
    k["oVRAM-Temperatur"].Text = z(w.VramTemp, 0, " °C"); k["oVRAM-Temperatur"].Foreground = w.VramTemp >= 105 ? F.Rot : w.VramTemp >= 95 ? F.Orange : F.Weiss; k["oGPU-Spannung"].Text = z(w.GpuVolt, 3, " V"); k["oGPU-Limit"].Text = w.Gpu && !w.Amd ? F.Z(w.GpuGrenze, 0) + (w.GpuGrenzeMax > 0 ? " von " + F.Z(w.GpuGrenzeMax, 0) : "") + " W" : "–"; k["oGPU gebremst"].Text = w.GpuBremse; k["oGPU gebremst"].Foreground = w.GpuBremse == "Temperatur" || w.GpuBremse == "Stromversorgung" ? F.Rot : w.GpuBremse == "Powerlimit" ? F.Orange : F.Weiss;
    k["oCPU gebremst"].Text = w.CpuGrenze == null ? "–" : w.CpuGrenze >= 99.5 ? "keine" : "auf " + F.Z(w.CpuGrenze.Value, 0) + " %"; k["oCPU gebremst"].Foreground = w.CpuGrenze < 99.5 ? F.Orange : F.Weiss; k["o+12 V"].Text = z(w.Volt12, 2, " V"); k["o+5 V"].Text = z(w.Volt5, 2, " V"); foreach (var x in ocStand.Split('|')) if (x != "") { var e = w.Eigene.FirstOrDefault(y => y.Id == x); k["oE:" + x].Text = e == null ? "–" : e.Wert; } }
  void Verlauf(string ber, Kurve kurve, params object[] legende) { var s = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 5.5, 0, 0) }; kurve.Tag = ber + "Kurve"; kurve.Schild = F.T(Reihe.Namen[0], 11, F.Matt); s.Children.Add(kurve.Schild); for (int i = 0; i < legende.Length; i += 2) { var t = F.T("● " + legende[i], 11, (Brush)legende[i + 1]); t.Margin = new Thickness(12, 0, 0, 0); s.Children.Add(t); if (ber == "c" && i == 0 || ber == "g" && i == 2) Mal(ber, f => t.Foreground = F.B(f)); } ab.Children.Add(s); ab.Children.Add(kurve); Neuteil(ber + "Kurve", "Verlauf", s, kurve); }
  Border RateFeld(string titel, string farbe, out TextBlock wert, out TextBlock mbit) { wert = F.T("0 B/s", 20, F.Weiss, true); mbit = F.T("0,0 Mbit/s", 11, F.Matt); var s = new StackPanel { VerticalAlignment = VerticalAlignment.Center }; var ti = F.T(titel, 12, F.B(farbe)); s.Children.Add(ti); s.Children.Add(wert); s.Children.Add(mbit); var b = new Border { Tag = "n" + titel.Substring(3), Height = 68, CornerRadius = new CornerRadius(10), Background = F.B(farbe, .10), Padding = new Thickness(14, 0, 8, 0), Margin = new Thickness(4, 0, 4, 0), Child = s }; if (titel.EndsWith("Herunterladen")) Mal("n", f => { ti.Foreground = F.B(f); b.Background = F.B(f, .10); }); Neuteil("n" + titel.Substring(3), titel.Substring(3), b); return b; }

  public Panel(string bildDatei) {
    bild = bildDatei; Title = "Systempanel"; SizeToContent = SizeToContent.WidthAndHeight; WindowStyle = WindowStyle.None; AllowsTransparency = true; Background = Brushes.Transparent; ShowInTaskbar = false; ShowActivated = false; ResizeMode = ResizeMode.NoResize; FontFamily = F.Schrift; UseLayoutRounding = true;
    double x = Einst.D("links", double.NaN); oben = Einst.D("oben", double.NaN); rechts = double.IsNaN(oben) ? double.NaN : Einst.D("rechts", double.NaN); if (double.IsNaN(oben)) x = double.NaN; vorn = Einst.B("vorn", false); groesse = Einst.I("groesse", 0, 0, 150); deckkraft = Einst.I("deckkraft", 90, 20, 100); melden = Einst.B("melden", true); vollStart = bild == null && Einst.B("voll.start", false);
    var kz = new StackPanel { Orientation = Orientation.Horizontal }; kz.Children.Add(kopfName); kz.Children.Add(kopfZeit); kopfLauf.VerticalAlignment = VerticalAlignment.Bottom; kz.Children.Add(kopfLauf); var kn = new Viewbox { Child = kz, StretchDirection = StretchDirection.DownOnly, HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Center }; kopf.Children.Add(kn); haupt.Children.Add(kopf); logo = Einst.Logo();
    flaeche = new Border { Width = 400, CornerRadius = new CornerRadius(18), BorderBrush = F.B("#FFFFFF", .13), BorderThickness = new Thickness(1), Child = huelle, LayoutTransform = mass }; huelle.Children.Add(haupt); Content = flaeche; Aussehen();
    Bereich("c", "Prozessor", out cName, out cUnter); Ringe("c", cLast, cTemp, cRam);
    var fa = new Grid { Height = 28, Margin = new Thickness(-2.5, 9, -2.5, 0) }; for (int i = 0; i < Math.Min(64, Environment.ProcessorCount); i++) { fa.ColumnDefinitions.Add(new ColumnDefinition()); var b = new Border { CornerRadius = new CornerRadius(3), VerticalAlignment = VerticalAlignment.Bottom, Height = 3, Background = F.Blau }; fb.Add(b); var r = new Border { CornerRadius = new CornerRadius(3), Background = F.B("#FFFFFF", .08), Margin = new Thickness(2.5, 0, 2.5, 0), Child = b }; Grid.SetColumn(r, i); fa.Children.Add(r); } ab.Children.Add(fa); Neuteil("cKerne", "Last je Kern", fa); Mal("c", f => { cFarbe = F.B(f); cLast.Farbe(cFarbe); cK.FarbeA(f); if (letzte != null) Kerne(letzte); });
    Kacheln("c", "RAM belegt", "Ausgelagert", "Verbrauch / Vcore", "Takt", "CPU-Lüfter"); Verlauf("c", cK, "Prozessor", F.Blau, "Arbeitsspeicher", F.Lila);
    Bereich("g", "Grafikkarte", out gName, out gUnter); Ringe("g", gLast, gTemp, gWatt);
    vram = F.T("–", 13, F.Weiss, true); vram.HorizontalAlignment = HorizontalAlignment.Right; var vg = new Grid { Tag = "gGrafikspeicher", Background = Brushes.Transparent, Margin = new Thickness(0, 9, 0, 4) }; vg.Children.Add(F.T("Grafikspeicher", 13, F.Text)); vg.Children.Add(vram); ab.Children.Add(vg); ab.Children.Add(bVram); Neuteil("gGrafikspeicher", "Grafikspeicher", vg, bVram); Mal("g", f => { gK.FarbeB(f); var c = F.B(f).Color; vramFarbe = new LinearGradientBrush(Color.FromRgb((byte)(c.R * .63), (byte)(c.G * .63), (byte)(c.B * .63)), c, 0); });
    Kacheln("g", "Takt", "Speichertakt", "Lüfter", "Hot Spot", "PCIe", "Leistungsstufe"); Verlauf("g", gK, "Auslastung", F.Blau, "Temperatur", F.Hellgruen);
    TextBlock leer; Bereich("o", "Übertakten", out leer, out oUnter); Kacheln("o", "RAM-Takt", "RAM-Temperatur", "RAM-Spannung", "VRAM-Temperatur", "GPU-Spannung", "GPU-Limit", "CPU gebremst", "GPU gebremst", "+12 V", "+5 V"); Bereich("n", "Netzwerk", out leer, out nUnter); var ng = new Grid { Margin = new Thickness(-4, 9, -4, 0) }; gitter.Add(ng); var n1 = RateFeld("▼  Herunterladen", "#26C6A6", out dl, out dlM); var n2 = RateFeld("▲  Hochladen", "#FF8A50", out ul, out ulM); ng.Children.Add(n1); ng.Children.Add(n2); ab.Children.Add(ng);
    Kacheln("n", "IP-Adresse", "Öffentliche IP", "Verbindung", "Router", "Internet", "DNS-Server"); Verlauf("n", nK); Mal("n", f => nK.FarbeA(f)); spitze = F.T("", 11, F.Matt); spitze.Margin = new Thickness(12, 0, 0, 0); ((StackPanel)ab.Children[ab.Children.Count - 2]).Children.Add(spitze);
    Bereich("b", "Laufwerke und Mainboard", out leer, out bUnter); ab.Children.Add(plaetze); Mal("b", f => { Platz.Farbe = F.B(f); if (letzte != null) Plaetze(letzte); }); Kacheln("b", "Lesen", "Schreiben", "Windows-SSD", "Spannungswandler", "Mainboard", "BIOS-Batterie", "Gehäuselüfter");

    var me = new ContextMenu(); var mo = new MenuItem { Header = new Textfeld { Text = "Optionen" } }; mo.Click += (s, e) => OptionenAuf(); me.Items.Add(mo); var mf = new MenuItem { Header = new Textfeld { Text = "Vollbild" } }; mf.Click += (s, e) => VollbildAn(); me.Items.Add(mf); var mu = new MenuItem(); mu.Click += (s, e) => Oeffnen.Adresse(Neuigkeit.Seite); me.Items.Insert(0, mu); var mr = new MenuItem(); mr.Click += (s, e) => { Einst.Setze("fern.zeigen", empfang == null); Anwenden(); Einst.Sichern(); if (opt != null) opt.FernNeu(); }; me.Items.Add(mr); me.Items.Add(new Separator());
    var mv = new MenuItem { Header = new Textfeld { Text = "Immer im Vordergrund" }, IsCheckable = true }; mv.Click += (s, e) => { vorn = mv.IsChecked; Ebene(); Sichern(); }; me.Items.Add(mv);
    var mk = new MenuItem { Header = new Textfeld { Text = "Adresse kopieren" } }; mk.Items.Add(new MenuItem()); mk.SubmenuOpened += (s, e) => { mk.Items.Clear(); if (letzte != null) foreach (var ad in new[] { new[] { "IP-Adresse", letzte.Ip }, new[] { "Öffentliche IP", letzte.Oeffentlich }, new[] { "DNS-Server", letzte.Dns } }) { if (ad[1] == "–") continue; string v = ad[1]; var i = new MenuItem { Header = Sprache.L(ad[0]) + "  " + v }; i.Click += (a, b) => { try { Clipboard.SetDataObject(v, true); } catch (Exception y) { Log.Fehler("Zwischenablage", y); } }; mk.Items.Add(i); } if (mk.Items.Count == 0) mk.Items.Add(new MenuItem { Header = new Textfeld { Text = "Keine Verbindung" }, IsEnabled = false }); }; me.Items.Add(mk);
    var mn = new MenuItem { Header = new Textfeld { Text = "Kleinste und größte Werte zurücksetzen" } }; mn.Click += (s, e) => extrem.Clear(); me.Items.Add(mn); me.Opened += (s, e) => { mu.Visibility = Neuigkeit.Neu == "" ? Visibility.Collapsed : Visibility.Visible; mu.Header = Sprache.L("Neue Version laden (" + Neuigkeit.Neu + ")"); mr.Visibility = Einst.S("fern.adresse") == "" ? Visibility.Collapsed : Visibility.Visible; mr.Header = Sprache.L(empfang != null ? "Wieder diesen PC zeigen" : "Anderen Rechner zeigen"); mv.IsChecked = vorn; HinweisWeg(); };
    var mp = new MenuItem { Header = new Textfeld { Text = "Nach oben rechts" } }; mp.Click += (s, e) => { Rechts(); Sichern(); }; me.Items.Add(mp); me.Items.Add(new Separator()); var mb = new MenuItem { Header = new Textfeld { Text = "Beenden" } }; mb.Click += (s, e) => Close(); me.Items.Add(mb); ContextMenu = me; Anwenden();
    MouseLeftButtonDown += (s, e) => { string z = Zone(e.OriginalSource); HinweisWeg(); if (empfang != null) z = ""; bool kurve = z.EndsWith("Kurve"); if (e.ClickCount == 2 && !kurve && z != "") { Oeffnen.Los(z); return; } double l = Left, o = Top; try { zieht = true; DragMove(); } catch { } finally { zieht = false; } if (l == Left && o == Top) { if (kurve) Klick(z); return; } rechts = Left + ActualWidth; oben = Top; Nachmessen(); Sichern(); };
    MouseMove += (s, e) => { if (e.LeftButton == MouseButtonState.Pressed || me.IsOpen) return; string z = empfang != null ? "" : Zone(e.OriginalSource); if (z == zone) return; HinweisWeg(); zone = z; if (z != "") hinUhr.Start(); }; MouseLeave += (s, e) => HinweisWeg(); hinUhr.Tick += (s, e) => { hinUhr.Stop(); Zeig(); Messen(); };
    hin.PlacementTarget = this; hin.Child = new Border { MaxWidth = 320, CornerRadius = new CornerRadius(9), Background = F.B("#1A212C"), BorderBrush = F.B("#FFFFFF", .18), BorderThickness = new Thickness(1), Padding = new Thickness(11, 7, 11, 8), Child = hinText };
    SourceInitialized += (s, e) => { hwnd = new WindowInteropHelper(this).Handle; Win.SetWindowLong(hwnd, -20, Win.GetWindowLong(hwnd, -20) | 0x80 | 0x08000000); HwndSource.FromHwnd(hwnd).AddHook(Haken); Ebene(); };   // nicht in Taskleiste und Alt+Tab
    Microsoft.Win32.SystemEvents.SessionSwitch += (s, e) => { if (e.Reason == Microsoft.Win32.SessionSwitchReason.SessionLock) { Schoner.Gesperrt = true; Dispatcher.BeginInvoke(new Action(() => { if (voll != null && Schoner.Aktiv) voll.Close(); })); } else if (e.Reason == Microsoft.Win32.SessionSwitchReason.SessionUnlock) Schoner.Gesperrt = false; };
    Loaded += (s, e) => { if (bild != null) { Left = -4000; Top = 0; } else { Aussehen(); UpdateLayout(); if (double.IsNaN(rechts) && !double.IsNaN(x)) { rechts = x + ActualWidth; var a = Arbeit(); if (Math.Abs(a.Right - rechts) < 60 && oben < a.Top + 60) rechts = double.NaN; } if (double.IsNaN(rechts)) Rechts(); else Einpassen(); SizeChanged += (a, b) => Einpassen(); } var t = new Thread(Schleife); t.IsBackground = true; t.Start(); };
  }
  // Welcher Teil des Panels liegt unter dem Mauszeiger
  public static string Zone(object o) { var d = o as DependencyObject; while (d != null) { var f = d as FrameworkElement; if (f != null && f.Tag is string) return (string)f.Tag; d = d is Visual ? VisualTreeHelper.GetParent(d) : LogicalTreeHelper.GetParent(d); } return ""; }
  public void Klick(string z) { (z[0] == 'c' ? cK : z[0] == 'g' ? gK : nK).Weiter(); Spitze(); }
  void Spitze() { spitze.Text = nK.Spitze > 125000 ? "Spitze " + F.Menge(nK.Spitze) + "/s" : ""; }
  void HinweisWeg() { hinUhr.Stop(); zone = ""; progs = null; hin.IsOpen = false; }
  static bool MitProgrammen(string z) { return z == "cBereich" || z == "cAuslastung" || z == "gBereich" || z == "gAuslastung"; }
  void Zeig() { if (zone == "" || letzte == null) return; string z = zone; var l = Hinweis(z); hinText.Children.Clear(); for (int i = 0; i < l.Count; i++) { var t = F.T(l[i], i == 0 ? 13 : 12, i == 0 ? F.Weiss : F.Text, i == 0); t.TextTrimming = TextTrimming.None; t.TextWrapping = TextWrapping.Wrap; t.Margin = new Thickness(0, i == 0 ? 0 : 3, 0, 0); hinText.Children.Add(t); } hin.IsOpen = true; }
  // Misst laufend, solange der Hinweis steht (jede Messung dauert eine Sekunde)
  void Messen() { if (misst || !hin.IsOpen || !MitProgrammen(zone)) return; misst = true; string z = zone; ThreadPool.QueueUserWorkItem(x => { List<string> p = null; try { p = z[0] == 'c' ? Verbraucher.Cpu() : Verbraucher.Gpu(); } catch (Exception y) { Log.Fehler("Programme", y); Thread.Sleep(1000); } Dispatcher.BeginInvoke(new Action(() => { misst = false; if (zone == z && hin.IsOpen && p != null) { progs = p; Zeig(); } Messen(); })); }); }
  // Text zum Draufzeigen; die erste Zeile ist die Ueberschrift
  List<string> Hinweis(string z) { var l = new List<string>(); string n = z.Substring(1); if (n == "Kurve") { l.Add("Verlauf"); l.Add("Klick wechselt zwischen 2 Minuten, 1 Stunde und 24 Stunden"); return l; }
    string ti = n; if (n == "Bereich") ti = z[0] == 'c' ? "Prozessor" : z[0] == 'g' ? "Grafikkarte" : z[0] == 'n' ? "Netzwerk" : z[0] == 'o' ? "Übertakten" : "Laufwerke und Mainboard"; if (n.StartsWith("E:")) ti = n.Substring(n.LastIndexOf('/') + 1); Laufwerk lw = null; if (n.StartsWith("Platz:")) { lw = letzte.Platten.FirstOrDefault(p => "Platz:" + p.Pfad == n); ti = lw == null ? "Laufwerk" : lw.Name; } l.Add(ti);
    if (MitProgrammen(z)) { if (progs == null) l.Add("Programme werden gemessen"); else if (progs.Count == 0) l.Add("Kein Programm braucht gerade nennenswert Leistung"); else l.AddRange(progs); }
    var w = wache.Fuer("" + z[0]); if (n == "Bereich" && w != null) l.Add(w.Text); Extrem e; if (extrem.TryGetValue(z, out e)) { string a = e.Text(e.Min), b = e.Text(e.Max); l.Add(a == b ? "Seit dem Start unverändert: " + a : "Seit dem Start: " + a + " bis " + b); }
    string f = Fehlt(z, lw); if (f != null) l.Add(f); l.Add("Doppelklick öffnet: " + Oeffnen.Ziel(z).Key); return l; }
  // Warum steht hier ein Strich, und was hilft dagegen
  string Fehlt(string z, Laufwerk lw) { var w = letzte; if (z[0] == 'g' && !w.Gpu) return "Werte der Grafikkarte gibt es bei NVIDIA und AMD."; if (lw != null) return lw.Ssd == null || lw.Ssd.Temp == null ? "Dieses Laufwerk meldet keine Temperatur." : null;
    if (z.StartsWith("oE:")) return k.ContainsKey(z) && k[z].Text == "–" ? Haken(z.Substring(z.LastIndexOf('/') + 1)) : null;
    switch (z) { case "oRAM-Temperatur": return w.RamTemp == null ? "Die meisten DDR4-Riegel haben keinen Fühler. Bei DDR5: " + Haken("SPD Hub Temperature") : null; case "oVRAM-Temperatur": return w.VramTemp == null ? "Nur manche Grafikkarten melden das. " + Haken("GPU Memory Junction Temperature") : null; case "oGPU-Spannung": return w.GpuVolt == null ? Haken("GPU Core Voltage") : null; case "o+12 V": return w.Volt12 == null ? Haken("+12V") : null; case "o+5 V": return w.Volt5 == null ? Haken("+5V") : null; case "oGPU gebremst": return "Was die Grafikkarte gerade am höheren Takt hindert."; case "oCPU gebremst": return "Zeigt, ob Windows oder das Board den Prozessor begrenzt.";
      case "cTemperatur": return w.CpuTemp == null ? Haken("Core Max (Kern-Maximum), bei AMD CPU (Tctl/Tdie)") : null; case "cVerbrauch / Vcore": return Leer((w.CpuWatt == null ? "Windows meldet für diesen Prozessor keinen Verbrauch. " : "") + (w.Vcore == null ? Haken("Vcore") : ""));
      case "cCPU-Lüfter": return w.LuefterCpu == null ? Haken("CPU (Drehzahl)") : null; case "bGehäuselüfter": return w.LuefterGehaeuse == null ? Haken("Chassis oder System (Drehzahl)") : null; case "gHot Spot": return w.HotSpot == null ? Haken("GPU Hot Spot Temperature") : null; case "gLüfter": return w.GpuDreh.Count == 0 ? "Drehzahl statt Prozent: " + Haken("GPU Fan1 und GPU Fan2") : null;
      case "bSpannungswandler": return w.Vrm == null ? Haken("VRM") + " Nicht jedes Board hat diesen Sensor." : null; case "bMainboard": return w.Gehaeuse == null && w.Chipsatz == null ? Haken("Motherboard oder Chipset") + " Die Werte stehen dort oft in einem eigenen Block." : null; case "bBIOS-Batterie": return w.Batterie == null ? Haken("VBAT") : null; case "bWindows-SSD": return w.Ssd == null ? "Die SSD meldet keine Temperatur." : null;
      case "nIP-Adresse": case "nVerbindung": case "nRouter": case "nDNS-Server": return w.Geraet == "" ? "Es besteht keine Netzwerkverbindung." : null; case "nÖffentliche IP": return w.Oeffentlich == "–" ? "Cloudflare (1.1.1.1) ist gerade nicht erreichbar." : null; } return null; }
  static string Leer(string s) { return s.Trim() == "" ? null : s.Trim(); }
  static string Haken(string was) { return Hwinfo.Stand == 0 ? (HwHilfe.Da ? "" : "HWiNFO fehlt, Hilfe unter Optionen, Sensoren. ") + "Dafür muss HWiNFO laufen, mit dem Haken bei: " + was + "." : Hwinfo.Stand == 1 ? "In HWiNFO unter „HWiNFO Gadget“ erst „Enable reporting to Gadget“ einschalten, dann den Haken setzen bei: " + was + "." : "In HWiNFO Gadget fehlt der Haken bei: " + was + "."; }
  void Merke(Werte w) { Action<string, double?, Func<double, string>> a = (s, v, f) => { if (v == null || double.IsNaN(v.Value)) return; Extrem x; if (!extrem.TryGetValue(s, out x)) extrem[s] = x = new Extrem { Min = v.Value, Max = v.Value }; x.Min = Math.Min(x.Min, v.Value); x.Max = Math.Max(x.Max, v.Value); x.Text = f; };
    Func<double, string> pz = v => F.Z(v, 0) + " %", c = v => F.Z(v, 0) + " °C", gb = v => F.Z(v, 1) + " GB", mhz = v => F.Z(v, 0) + " MHz", ra = v => F.Menge(v) + "/s", u = v => Dreh(v); Func<string, double?> ms = s => { double v; return s.EndsWith(" ms") && double.TryParse(s.Replace("<", "").Replace("ms", "").Trim(), NumberStyles.Float, F.De, out v) ? v : (double?)null; };
    a("cAuslastung", w.CpuLast, pz); a("cTemperatur", w.CpuTemp, c); a("cArbeitsspeicher", w.RamBelegt / w.RamGesamt * 100, pz); a("cRAM belegt", w.RamBelegt, gb); a("cAusgelagert", w.Ausgelagert, gb); a("cVerbrauch / Vcore", w.CpuWatt, v => F.Z(v, 0) + " W"); a("cTakt", w.CpuTakt > 0 ? w.CpuTakt : (double?)null, v => F.Z(v, 2) + " GHz"); a("cCPU-Lüfter", w.LuefterCpu, u); a("bGehäuselüfter", w.LuefterGehaeuse, u);
    if (w.Gpu) { a("gAuslastung", w.GpuLast, pz); a("gTemperatur", w.GpuTemp, c); a("gLeistung", w.GpuWatt, v => F.Z(v, 0) + " W"); a("gGrafikspeicher", w.VramBelegt, gb); a("gTakt", w.GpuTakt, mhz); a("gSpeichertakt", w.GpuSpeicherTakt, mhz); if (w.GpuDreh.Count > 0) a("gLüfter", w.GpuDreh.Max(), u); else if (w.GpuLuefter >= 0) a("gLüfter", w.GpuLuefter, pz); a("gHot Spot", w.HotSpot, c); }
    a("oRAM-Temperatur", w.RamTemp, c); a("oVRAM-Temperatur", w.VramTemp, c); Func<double, string> vo = v => F.Z(v, 3) + " V"; a("oRAM-Spannung", w.RamVolt, vo); a("oGPU-Spannung", w.GpuVolt, vo); a("o+12 V", w.Volt12, vo); a("o+5 V", w.Volt5, vo); foreach (var x in ocStand.Split('|')) { var e = x == "" ? null : w.Eigene.FirstOrDefault(y => y.Id == x); if (e == null) continue; var m = System.Text.RegularExpressions.Regex.Match(e.Wert, @"^(-?[\d.]*\d(?:,\d+)?)\s*(.*)$"); double v; if (m.Success && double.TryParse(m.Groups[1].Value, NumberStyles.Any, F.De, out v)) { int st = m.Groups[1].Value.Contains(",") ? m.Groups[1].Value.Split(',')[1].Length : 0; string ei = " " + m.Groups[2].Value; a("oE:" + x, v, y => F.Z(y, st) + ei); } }
    a("nHerunterladen", w.Laden, ra); a("nHochladen", w.Senden, ra); a("nRouter", ms(w.Router), v => F.Z(v, 0) + " ms"); a("nInternet", ms(w.Internet), v => F.Z(v, 0) + " ms"); a("bLesen", w.Lesen, F.Rate); a("bSchreiben", w.Schreiben, F.Rate); a("bWindows-SSD", w.Ssd, c); a("bSpannungswandler", w.Vrm, c); a("bMainboard", w.Gehaeuse ?? w.Chipsatz, c); a("bBIOS-Batterie", w.Batterie, v => F.Z(v, 2) + " V"); foreach (var p in w.Platten) if (p.Ssd != null) a("bPlatz:" + p.Pfad, p.Ssd.Temp, c); }
  // Setzt alle Optionen um: sichtbare Teile, Farben, Kopfzeile, Groesse. Wird beim Start und nach jeder Aenderung aufgerufen.
  public void Anwenden() {
    Freigabe.Schalte(bild == null && Einst.B("fern.frei", false)); FernSchalten(); Eigene(); if (letzte != null) Uebertakten(letzte);
    foreach (var x in teile) foreach (var s in x.Stuecke) s.Visibility = Einst.Sicht(x.Id) ? Visibility.Visible : Visibility.Collapsed; foreach (var g in gitter) Ordne(g); Sammler.OhneIp = !Einst.Sicht("nBereich") || !Einst.Sicht("nÖffentliche IP");
    foreach (string b in flaechen.Keys.ToList()) { flaechen[b].Visibility = Einst.Sicht(b + "Bereich") ? Visibility.Visible : Visibility.Collapsed; string f = Einst.Farbe(b); if (f == farben[b]) continue; farben[b] = f; foreach (var m in maler.Where(x => x.Key == b)) m.Value(f); Toene(b, wache.Fuer(b) != null); if (b == "g" && letzte != null && letzte.Gpu) bVram.Setze(letzte.VramBelegt / letzte.VramGesamt, vramFarbe); }
    bool name = Einst.B("kopf.name", false); kopfName.Text = !name ? "" : Sammler.Beispiel ? "Mein PC" : Einst.S("kopf.text") == "" ? Environment.MachineName : Einst.S("kopf.text"); kopfLogo.Source = logo; if (logo != null) { double lh = Math.Min(LogoMax, Einst.I("kopf.hoehe", 56, 20, 90)), v = logo.Width / logo.Height; lh = Math.Min(lh, 160 / v); kopfLogo.Height = lh; kopfLogo.Width = lh * v; } kopf.Children.Cast<FrameworkElement>().First().Margin = new Thickness(0, 0, logo == null ? 0 : kopfLogo.Width + 10, 0); kopfLogo.Visibility = logo == null ? Visibility.Collapsed : Visibility.Visible; Zeit(); kopf.Visibility = name || zeitText != "" || kopfLauf.Text != "" ? Visibility.Visible : Visibility.Collapsed;
    if (empfang != null) { FernZeigen(); if (voll != null) voll.Bauen(); Aussehen(); if (hwnd == IntPtr.Zero) return; Ebene(); UpdateLayout(); Nachmessen(); Merken(); return; }
    if (letzte != null) Plaetze(letzte); if (voll != null) { voll.Bauen(); Merken(); return; } Stapeln(); Aussehen(); if (hwnd == IntPtr.Zero) return; Ebene(); UpdateLayout(); Nachmessen(); Merken();
  }
  public string Hardware { get { return sa.CpuName + " | " + sa.BrettName + " | " + sa.GpuName + " Treiber " + sa.Treiber; } }
  static string Dauer(TimeSpan z) { return z.Days > 0 ? z.Days + " T " + z.Hours + " h" : z.Hours + " h " + z.Minutes + " min"; }
  // Uhrzeit und Laufzeit neben dem Namen, nur im Vollbild; bei der Fernanzeige die Laufzeit des entfernten Rechners
  public void Zeit() { string d = voll == null || !Einst.B("voll.laufzeit", true) ? "" : !FernAn ? Dauer(TimeSpan.FromMilliseconds(Win.GetTickCount64())) : Fern == null ? "" : FernBau.S(Fern, "an"); d = d == "" ? "" : "Uptime " + d; if (kopfLauf.Text != d) { kopfLauf.Text = d; kopfLauf.Margin = new Thickness(d == "" ? 0 : 12, 0, 0, 2); }
    string t = voll != null && Einst.B("voll.uhr", true) ? DateTime.Now.ToString("HH:mm") : ""; Blinken(t); if (zeitText == t) return; zeitText = t; kopfZeit.Margin = new Thickness(t == "" || kopfName.Text == "" && kopfName.Inlines.Count == 0 ? 0 : 16, 0, 0, 0); }
  // Der Doppelpunkt blinkt im Sekundentakt, ohne dass etwas rueckt
  System.Windows.Documents.Run punkt; void Blinken(string t) { if (zeitText != t) { kopfZeit.Inlines.Clear(); punkt = null; if (t != "") { int i = t.IndexOf(':'); punkt = new System.Windows.Documents.Run(":"); kopfZeit.Inlines.Add(new System.Windows.Documents.Run(t.Substring(0, i))); kopfZeit.Inlines.Add(punkt); kopfZeit.Inlines.Add(new System.Windows.Documents.Run(t.Substring(i + 1))); } } if (punkt != null) punkt.Foreground = DateTime.Now.Second % 2 == 0 ? F.Gelb : Brushes.Transparent; }
  public void LogoNeu() { logo = Einst.Logo(); }
  // Bereiche untereinander ins Panel setzen (nach dem Vollbild kommen sie hierher zurueck)
  void Stapeln() { bool erster = true; if (kopfLogo.Parent == null) huelle.Children.Add(kopfLogo); kopfLogo.Margin = new Thickness(0, 11, 17, 0); Platzlassen(flaechen.Values.FirstOrDefault(x => x.Visibility == Visibility.Visible)); if (kopf.Parent == null) haupt.Children.Insert(0, kopf); foreach (var f in flaechen.Values) { if (f.Parent == null) haupt.Children.Add(f); if (f.Visibility != Visibility.Visible) continue; f.Margin = new Thickness(0, erster ? 0 : 8, 0, 0); erster = false; } }
  public void OptionenAuf() { HinweisWeg(); if (opt == null) { opt = new Optionen(this); opt.Closed += (s, e) => opt = null; opt.Show(); } opt.Topmost = voll != null; if (opt.WindowState == WindowState.Minimized) opt.WindowState = WindowState.Normal; opt.Activate(); }
  public void VollbildAn() { VollbildAn(false); }
  public void VollbildAn(bool schoner) {
    HinweisWeg(); if (voll != null) { voll.Activate(); return; } Schoner.Aktiv = schoner; var alle = System.Windows.Forms.Screen.AllScreens; int n = Einst.I("voll.schirm", 0, 0, 99); var s = n >= 1 && n <= alle.Length ? alle[n - 1] : System.Windows.Forms.Screen.FromHandle(hwnd);
    voll = new Vollbild(this, s.Bounds); voll.Closed += (a, b) => { voll = null; Schoner.Aktiv = false; if (zu) return; if (opt != null) opt.Topmost = false; Stapeln(); Show(); Anwenden(); }; Hide(); voll.Show(); voll.Activate(); if (opt != null) { opt.Topmost = true; opt.Activate(); } }
  // Alle zwei Sekunden: Leerlauf und faellige Versionspruefung
  void Nebenbei() {
    if (bild != null) return; if (voll == null && opt == null && Schoner.Jetzt()) VollbildAn(true); if (Neuigkeit.Faellig) Neuigkeit.Pruefe(() => Dispatcher.BeginInvoke(new Action(() => { if (Neuigkeit.Neu != "" && Einst.S("neu.gemeldet") != Neuigkeit.Neu) { Einst.Setze("neu.gemeldet", Neuigkeit.Neu); Einst.Sichern(); Melder.Hinweis("Systempanel " + Neuigkeit.Neu + " ist da", "Rechtsklick auf das Panel, dann „Neue Version laden“."); } if (opt != null) opt.FernNeu(); }))); }
  bool zu; protected override void OnClosing(System.ComponentModel.CancelEventArgs e) { zu = true; Freigabe.Schalte(false); if (voll != null) voll.Close(); if (opt != null) opt.Close(); base.OnClosing(e); }
  double rechts = double.NaN, oben = double.NaN; bool zieht; string lage = ""; int lagen;
  void Aussehen() { double d = deckkraft / 100.0; flaeche.Background = new LinearGradientBrush(F.B("#161D28", d).Color, F.B("#090D13", d).Color, 90); mass.ScaleX = mass.ScaleY = groesse == 0 ? Passend() : groesse / 100.0; }
  // So gross, dass das Panel ganz auf den Bildschirm passt, hoechstens 100 %
  double Passend() { haupt.Measure(new Size(398, double.PositiveInfinity)); return Math.Min(1, (Arbeit().Height - 24) / Math.Max(200, haupt.DesiredSize.Height + 2)); }
  // Laeuft bei jeder Messung und bei Bildschirmmeldungen: beim Anmelden steht die Taskleiste oft erst nach dem Panel da, und das Panel waechst mit seinen Werten
  void Nachmessen() { if (zieht || voll != null) return; if (groesse == 0) { UpdateLayout(); double m = Passend(); if (Math.Abs(m - mass.ScaleX) >= .002) { mass.ScaleX = mass.ScaleY = m; UpdateLayout(); } } Einpassen(); }
  // Freie Flaeche ohne Taskleiste auf dem Bildschirm, auf dem das Panel liegen soll
  Rect Arbeit() {
    var q = hwnd == IntPtr.Zero ? null : PresentationSource.FromVisual(this); if (q == null || q.CompositionTarget == null) return SystemParameters.WorkArea; double s = q.CompositionTarget.TransformToDevice.M11; bool los = double.IsNaN(rechts);
    var i = new Win.Schirm(); i.Groesse = Marshal.SizeOf(i); if (!Win.GetMonitorInfo(Win.MonitorFromPoint(los ? new Win.Punkt() : new Win.Punkt { X = (int)((rechts - 20) * s), Y = (int)((oben + 20) * s) }, los ? 1u : 2u), ref i)) return SystemParameters.WorkArea;
    return new Rect(i.AL / s, i.AO / s, (i.AR - i.AL) / s, (i.AU - i.AO) / s);
  }
  void Rechts() { rechts = double.NaN; var a = Arbeit(); rechts = a.Right - 12; oben = a.Top + 12; Nachmessen(); }
  // "rechts" und "oben" merken den gewuenschten Platz; angezeigt wird immer vollstaendig innerhalb der freien Flaeche
  void Einpassen() {
    if (bild != null || zieht || voll != null || double.IsNaN(rechts)) return; var a = Arbeit(); double l = Math.Max(a.Left, Math.Min(rechts, a.Right) - ActualWidth), o = Math.Max(a.Top, Math.Min(oben, a.Bottom - ActualHeight)); if (!(Math.Abs(l - Left) < .4)) Left = l; if (!(Math.Abs(o - Top) < .4)) Top = o;
    string t = string.Format(CultureInfo.InvariantCulture, "Lage: Flaeche {0:0}x{1:0} ab {2:0},{3:0}, Panel {4:0}x{5:0} bei {6:0},{7:0}", a.Width, a.Height, a.Left, a.Top, ActualWidth, ActualHeight, l, o); if (t != lage) { lage = t; if (++lagen <= 40) Log.Zeile(t); }
  }
  // Eigene Werte in die Einstellungen uebernehmen, ohne gleich zu speichern
  void Merken() { Einst.Setze("links", Left); Einst.Setze("oben", oben); Einst.Setze("rechts", rechts); Einst.Setze("vorn", vorn); Einst.Setze("groesse", groesse); Einst.Setze("deckkraft", deckkraft); Einst.Setze("melden", melden); }
  void Sichern() { Merken(); Einst.Sichern(); }
  void Ebene() { if (bild != null) return; Topmost = vorn; Win.SetWindowPos(hwnd, new IntPtr(vorn ? -1 : 1), 0, 0, 0, 0, 0x13); }
  IntPtr Haken(IntPtr h, int m, IntPtr w, IntPtr l, ref bool ok) { if ((m == 0x1A || m == 0x7E) && bild == null) Dispatcher.BeginInvoke(new Action(Nachmessen)); if (m == 0x46 && !vorn && bild == null) { var p = (Win.Pos)Marshal.PtrToStructure(l, typeof(Win.Pos)); if ((p.F & 4) == 0) { p.Nach = new IntPtr(1); Marshal.StructureToPtr(p, l, false); } } return IntPtr.Zero; }   // hinter allen Fenstern bleiben
  void Schleife() {
    sa.Start(); int n = 0, runde = 0; Thread.Sleep(1000);
    while (true) { try { var w = sa.Hole(); Dispatcher.Invoke(new Action(() => Zeige(w))); if (++runde == 6 || runde % (Einst.B("log.mehr", false) ? 30 : 10800) == 0) sa.Bericht(w); } catch (System.Threading.Tasks.TaskCanceledException) { return; } catch (Exception e) { Log.Fehler("Anzeige", e); if (bild != null) File.WriteAllText(bild + ".txt", e.ToString()); }
      if (bild != null && ++n == (Sammler.Beispiel ? 62 : 5)) { Dispatcher.Invoke(new Action(Knipsen)); return; } Thread.Sleep(2000); }
  }
  void Knipsen() { UpdateLayout(); var c = flaeche; double dpi = 192 / mass.ScaleX; var r = new RenderTargetBitmap((int)(c.ActualWidth * 2), (int)(c.ActualHeight * 2), dpi, dpi, PixelFormats.Pbgra32); r.Render(c); var p = new PngBitmapEncoder(); p.Frames.Add(BitmapFrame.Create(r)); using (var f = File.Create(bild)) p.Save(f); Close(); }
  static string Dreh(double? v) { return v == null ? "–" : F.Z(v.Value, 0) + " U/min"; }
  void Kerne(Werte w) { for (int i = 0; i < fb.Count && i < w.Faeden.Length; i++) { double v = w.Faeden[i]; fb[i].Height = Math.Max(3, 28 * v / 100); fb[i].Background = v >= 90 ? F.Rot : v >= 60 ? F.Orange : cFarbe; } }
  void Plaetze(Werte w) { var da = w.Platten.Where(x => Einst.Sicht("bPlatz:" + x.Pfad)).ToList(); while (pl.Count < da.Count) { var p = new Platz(); pl.Add(p); plaetze.Children.Add(p.Bild); } for (int i = 0; i < pl.Count; i++) { pl[i].Bild.Visibility = i < da.Count ? Visibility.Visible : Visibility.Collapsed; if (i < da.Count) pl[i].Setze(da[i]); } }
  void Zeige(Werte w) {
    laufwerke = w.Platten; letzte = w; Messwert.Merke(w); if (erst) erst = false; else Merke(w); foreach (var x in wache.Pruefe(Waechter.Aus(w), Win.GetTickCount64() / 1000.0 + 1801)) if (melden && bild == null) Melder.Melde(x); if (hin.IsOpen) Zeig();
    var z = w.Laufzeit; cName.Text = Messwert.Cpu = sa.CpuName; Unter("c", cUnter, sa.Kerne + " Kerne, " + Environment.ProcessorCount + " Threads · Uptime " + Dauer(z)); double ram = w.RamBelegt / w.RamGesamt;
    cLast.Setze(F.Z(w.CpuLast, 0), w.CpuLast / 100); int ct = w.CpuTemp ?? 0; cTemp.Setze(w.CpuTemp == null ? "–" : "" + ct, ct / 100.0, ct >= Grenze.Cpu.Wert ? F.Rot : ct >= Grenze.Cpu.Wert - 12 ? F.Orange : F.Gruen); cRam.Setze(F.Z(ram * 100, 0), ram); cK.Neu(w.CpuLast, ram * 100);
    Kerne(w);
    k["cRAM belegt"].Text = F.Z(w.RamBelegt, 1) + " von " + F.Z(w.RamGesamt, 0) + " GB"; k["cAusgelagert"].Text = F.Z(w.Ausgelagert, 1) + " GB"; k["cVerbrauch / Vcore"].Text = (w.CpuWatt == null ? "–" : F.Z(w.CpuWatt.Value, 0) + " W") + (w.Vcore == null ? "" : " / " + F.Z(w.Vcore.Value, 2) + " V"); k["cTakt"].Text = F.Z(w.CpuTakt, 2) + " GHz"; k["cCPU-Lüfter"].Text = Dreh(w.LuefterCpu); k["bGehäuselüfter"].Text = Dreh(w.LuefterGehaeuse);
    gName.Text = Messwert.Gpu = sa.GpuName; Unter("g", gUnter, "Treiber " + sa.Treiber); if (w.Gpu) { int gt = w.GpuTemp; gLast.Setze("" + w.GpuLast, w.GpuLast / 100.0); gTemp.Setze("" + gt, gt / 95.0, gt >= Grenze.Gpu.Wert ? F.Rot : gt >= Grenze.Gpu.Wert - 12 ? F.Orange : F.Gruen); gWatt.Setze(F.Z(w.GpuWatt, 0), w.GpuWatt / w.GpuGrenze, null, w.Amd ? "W" : "von " + F.Z(w.GpuGrenze, 0) + " W"); gK.Neu(w.GpuLast, gt); vram.Text = F.Z(w.VramBelegt, 1) + " von " + F.Z(w.VramGesamt, 0) + " GB"; bVram.Setze(w.VramBelegt / w.VramGesamt, vramFarbe);
      k["gTakt"].Text = w.GpuTakt + " MHz"; k["gSpeichertakt"].Text = w.GpuSpeicherTakt + " MHz"; k["gLüfter"].Text = w.GpuLuefter < 0 ? "–" : w.GpuDreh.Count > 0 ? (w.GpuDreh.Max() < 1 ? "0 U/min" : string.Join(" / ", w.GpuDreh.Select(y => F.Z(y, 0)).ToArray()) + " U/min") : w.GpuLuefter + " %"; var hs = k["gHot Spot"]; hs.Text = w.HotSpot == null ? "–" : F.Z(w.HotSpot.Value, 0) + " °C"; hs.Foreground = w.HotSpot >= Grenze.HotSpot.Wert ? F.Rot : w.HotSpot >= Grenze.HotSpot.Wert - 10 ? F.Orange : F.Weiss; k["gPCIe"].Text = w.Pcie; k["gLeistungsstufe"].Text = w.GpuStufe < 0 ? "–" : "P" + w.GpuStufe; }
    Uebertakten(w); Unter("o", oUnter, "Speicher, Spannungen und Grenzen"); Unter("n", nUnter, w.Geraet == "" ? "Keine Verbindung" : "Anschluss " + w.Geraet); dl.Text = F.Menge(w.Laden) + "/s"; ul.Text = F.Menge(w.Senden) + "/s"; double m1 = w.Laden * 8 / 1e6, m2 = w.Senden * 8 / 1e6; dlM.Text = F.Z(m1, m1 < 10 ? 1 : 0) + " Mbit/s  ·  " + F.Menge(w.Geladen); ulM.Text = F.Z(m2, m2 < 10 ? 1 : 0) + " Mbit/s  ·  " + F.Menge(w.Gesendet); nK.Neu(w.Laden, w.Senden); Spitze();
    k["nIP-Adresse"].Text = w.Ip; k["nVerbindung"].Text = w.Tempo; k["nRouter"].Text = w.Router; k["nÖffentliche IP"].Text = w.Oeffentlich; k["nDNS-Server"].Text = w.Dns; k["nInternet"].Text = w.Internet;
    Unter("b", bUnter, sa.BrettName + (w.CpuTemp == null ? " · Temperaturen: siehe Optionen, Sensoren" : "")); Plaetze(w);
    k["bLesen"].Text = F.Rate(w.Lesen); k["bSchreiben"].Text = F.Rate(w.Schreiben); k["bWindows-SSD"].Text = w.Ssd == null ? "–" : w.Ssd + " °C"; var v1 = k["bSpannungswandler"]; v1.Text = w.Vrm == null ? "–" : w.Vrm + " °C"; v1.Foreground = Messwert.Stufe(w.Vrm, Grenze.Vrm, 15); k["bMainboard"].Text = w.Gehaeuse == null && w.Chipsatz == null ? "–" : (w.Gehaeuse == null ? "" + w.Chipsatz : w.Chipsatz == null ? "" + w.Gehaeuse : w.Gehaeuse + " / " + w.Chipsatz) + " °C"; k["bBIOS-Batterie"].Text = w.Batterie == null ? "–" : F.Z(w.Batterie.Value, 2) + " V"; if (Freigabe.An) Freigabe.Setze(Abbild(w)); if (empfang == null) { if (voll != null) voll.Neu(w); else Nachmessen(); } if (vollStart) { vollStart = false; VollbildAn(); } Nebenbei();
  }
}
static class Hilfe { public static Dictionary<string, object> ToDictionaryErst(this IEnumerable<object> l, Func<object, string> k) { var d = new Dictionary<string, object>(); foreach (var x in l) if (!d.ContainsKey(k(x))) d[k(x)] = x; return d; } }
static class Programm {
  static bool Aufgabe() { try { using (var p = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(System.IO.Path.Combine(Environment.SystemDirectory, "schtasks.exe"), "/run /tn Systempanel") { UseShellExecute = false, CreateNoWindow = true })) { p.WaitForExit(10000); return p.HasExited && p.ExitCode == 0; } } catch { return false; } }
  [STAThread] static void Main(string[] a) { if (a.Length == 0 && !new System.Security.Principal.WindowsPrincipal(System.Security.Principal.WindowsIdentity.GetCurrent()).IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator) && Aufgabe()) return;   // Mainboardwerte brauchen erhoehte Rechte: ueber die Aufgabe starten
    string b = a.Length >= 2 && a[0] == "--bild" ? a[1] : null; Sammler.Fremd = a.Contains("--fremd"); Sammler.Beispiel = a.Contains("--beispiel"); bool neu; using (new Mutex(true, b == null ? "Local\\Systempanel" : "Local\\SystempanelBild", out neu)) { if (!neu) return; Einst.NurLesen = b != null; if (b == null) Log.Start("Systempanel " + System.Reflection.Assembly.GetExecutingAssembly().GetName().Version + ", " + Environment.OSVersion.VersionString + ", Adminrechte " + new System.Security.Principal.WindowsPrincipal(System.Security.Principal.WindowsIdentity.GetCurrent()).IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator));
      AppDomain.CurrentDomain.UnhandledException += (s, x) => { if (x.ExceptionObject is Exception) Log.Fehler("Absturz", (Exception)x.ExceptionObject); }; Einst.Laden(); Sprache.Stelle(Einst.I("sprache", 0, 0, 2)); var app = new Application { ShutdownMode = ShutdownMode.OnMainWindowClose }; app.DispatcherUnhandledException += (s, x) => { Log.Fehler("Oberflaeche", x.Exception); x.Handled = true; }; app.Exit += (s, x) => { Melder.Weg(); Log.Zeile("beendet"); }; app.Run(new Panel(b)); } }
}
