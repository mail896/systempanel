// Systempanel: kleine Anzeige fuer den Windows-Desktop. Nur Bordmittel (PDH, NVML, WMI), kein eigener Treiber.
// Uebersetzen: siehe bauen.ps1. Aufruf mit --bild <datei.png> schreibt nach 9 Sekunden ein Bild und beendet sich.
using System; using System.Collections.Generic; using System.Globalization; using System.IO; using System.Linq; using System.Management; using System.Net.NetworkInformation;
using System.Runtime.InteropServices; using System.Threading; using System.Windows; using System.Windows.Controls; using System.Windows.Input; using System.Windows.Interop; using System.Windows.Media; using System.Windows.Media.Imaging; using System.Windows.Shapes;
[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
[assembly: System.Reflection.AssemblyTitle("Systempanel")]
[assembly: System.Reflection.AssemblyVersion("1.2.0.0")]

class Laufwerk { public string Name; public double Frei, Gesamt; public Ssd Ssd; }
class Ssd { public int? Temp, Leben; }
class Werte {
  public double CpuLast, CpuTakt; public double? CpuWatt; public double[] Faeden = new double[0]; public int? CpuTemp, Vrm, Chipsatz, Gehaeuse, Ssd;
  public bool Gpu; public int GpuTemp, GpuLast, GpuTakt, GpuSpeicherTakt, GpuTaktMax, GpuLuefter = -1, GpuStufe = -1; public string Pcie = "–"; public double GpuWatt, GpuGrenze = 1, VramBelegt, VramGesamt = 1;
  public double RamBelegt, RamGesamt = 1, Ausgelagert, Laden, Senden, Geladen, Gesendet, Lesen, Schreiben; public string Geraet = "", Ip = "–", Tempo = "–", Router = "–", Internet = "–", Oeffentlich = "–", Dns = "–"; public List<Laufwerk> Platten = new List<Laufwerk>(); public TimeSpan Laufzeit;
  public double? LuefterCpu, LuefterGehaeuse, Batterie, Vcore, HotSpot; public List<double> GpuDreh = new List<double>();
}

// Protokoll fuer die Fehlersuche: %LOCALAPPDATA%\Systempanel\protokoll.txt, jeder Fehler nur einmal, ohne IP-Adressen
static class Log {
  static readonly object o = new object(); static readonly HashSet<string> da = new HashSet<string>(); static string datei;
  public static void Start(string teil) { try { string d = System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Systempanel"); Directory.CreateDirectory(d); datei = System.IO.Path.Combine(d, "protokoll.txt"); if (File.Exists(datei)) File.Copy(datei, System.IO.Path.Combine(d, "protokoll-vorher.txt"), true); File.WriteAllText(datei, ""); } catch { datei = null; } Zeile(teil); }
  public static void Zeile(string s) { if (datei == null) return; try { lock (o) File.AppendAllText(datei, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + s + "\r\n"); } catch { } }
  public static void Fehler(string wo, Exception x) { lock (o) { if (da.Count > 60 || !da.Add(wo + x.GetType().Name + x.Message)) return; } Zeile("FEHLER " + wo + ": " + x.GetType().Name + ": " + x.Message.Replace("\r\n", " ") + (x.StackTrace == null ? "" : " | " + x.StackTrace.Trim().Split('\n')[0].Trim())); }
}

static class Pdh {
  [StructLayout(LayoutKind.Explicit)] public struct Wert { [FieldOffset(0)] public uint Status; [FieldOffset(8)] public double D; }
  [DllImport("pdh.dll", CharSet = CharSet.Unicode)] public static extern uint PdhOpenQueryW(string q, IntPtr u, out IntPtr h);
  [DllImport("pdh.dll", CharSet = CharSet.Unicode)] public static extern uint PdhAddEnglishCounterW(IntPtr q, string p, IntPtr u, out IntPtr c);
  [DllImport("pdh.dll")] public static extern uint PdhCollectQueryData(IntPtr q);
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
  [DllImport("user32.dll")] public static extern IntPtr MonitorFromPoint(Punkt p, uint f);
  [DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr m, ref Schirm s);
  [StructLayout(LayoutKind.Sequential)] public struct Pos { public IntPtr H, Nach; public int X, Y, B, Ho; public uint F; }
}

// Drehzahlen und Knopfzelle von HWiNFO, falls es laeuft: zuerst "HWiNFO Gadget" (Registry), sonst "Shared Memory Support"
static class Hwinfo {
  static void Nimm(Werte w, string s, double x, bool dreh, bool volt) {
    string g = s.Replace("-", " "), k = g.ToLowerInvariant();
    if (g.StartsWith("GPU Hot Spot") || g.StartsWith("GPU Hotspot")) { w.HotSpot = x; return; } if (dreh && (g.StartsWith("GPU Fan") || g.StartsWith("GPU Lüfter"))) { w.GpuDreh.Add(x); return; } if (volt && (k == "vcore" || k.StartsWith("cpu core volt") || k.StartsWith("cpu kernspannung"))) { w.Vcore = x; return; }
    if (dreh && (k.StartsWith("cpu") || k.StartsWith("aio") || k.Contains("pump"))) { if (w.LuefterCpu == null || k == "cpu" || k == "cpu1" || w.LuefterCpu < 1) w.LuefterCpu = x; } else if (dreh && (k.StartsWith("system") || k.StartsWith("chassis") || k.StartsWith("gehäuse") || k.StartsWith("case"))) w.LuefterGehaeuse = Math.Max(w.LuefterGehaeuse ?? 0, x); else if (volt && w.Batterie == null && (k.Contains("vbat") || k.Contains("batter"))) w.Batterie = x; }
  // Temperaturen fuer Mainboards ohne eigene Schnittstelle; Werte vom Board selbst haben Vorrang
  static void Grad(Werte w, string sensor, string s, double x) {
    if (x <= 0 || x >= 130) return; int v = (int)Math.Round(x); string k = s.ToLowerInvariant(); if (KernMax(s)) { w.CpuTemp = v; kern = true; return; } bool gpu = sensor.IndexOf("GeForce", StringComparison.OrdinalIgnoreCase) >= 0 || sensor.IndexOf("Radeon", StringComparison.OrdinalIgnoreCase) >= 0 || k.StartsWith("gpu"); if (gpu) return;
    if (!kern && w.CpuTemp == null && (k.Contains("tctl") || k.Contains("tdie") || k.Contains("cpu package") || k.Contains("cpu-paket") || k == "cpu")) w.CpuTemp = v; else if (w.Vrm == null && k.Contains("vrm")) w.Vrm = v; else if (w.Chipsatz == null && (k.Contains("chips") || k.StartsWith("pch"))) w.Chipsatz = v; else if (w.Gehaeuse == null && (k.Contains("mainboard") || k.Contains("motherboard") || k.StartsWith("system"))) w.Gehaeuse = v; }
  static bool kern;
  static bool KernMax(string s) { s = s.ToLowerInvariant(); return s.Contains("max") && (s.Contains("core") || s.Contains("kern")) && !s.Contains("tj"); }   // Name wechselt je nach HWiNFO-Version und Sprache
  static void Registry(Werte w) {
    using (var k = Microsoft.Win32.Registry.CurrentUser.OpenSubKey(@"Software\HWiNFO64\VSB")) { if (k == null) return; var p = System.Diagnostics.Process.GetProcessesByName("HWiNFO64"); foreach (var q in p) q.Dispose(); if (p.Length == 0) return;
      foreach (string n in k.GetValueNames()) { if (!n.StartsWith("Label")) continue; string i = n.Substring(5), v = "" + k.GetValue("Value" + i), r = "" + k.GetValue("ValueRaw" + i); double x; if (double.TryParse(r.Replace(',', '.'), NumberStyles.Float, CultureInfo.InvariantCulture, out x)) { if (v.EndsWith("°C")) Grad(w, "" + k.GetValue("Sensor" + i), "" + k.GetValue(n), x);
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
  IntPtr q, cLast, cTakt, cWatt, cLesen, cSchreiben, gpu; IntPtr[] cFaden; bool nv; ManagementObject brett; double nenn = 3600;
  Dictionary<string, long[]> netz = new Dictionary<string, long[]>(); DateTime netzZeit = DateTime.MinValue, nvVersuch = DateTime.MinValue;
  volatile Dictionary<char, Ssd> ssds = new Dictionary<char, Ssd>(); volatile List<KeyValuePair<double, Ssd>> linux = new List<KeyValuePair<double, Ssd>>();
  public static bool Beispiel;   // Bildschirmfoto mit Beispieladressen (RFC 5737)
  public static bool Fremd;   // zum Testen: Gigabyte-Schnittstelle ausblenden
  public string CpuName = "Prozessor", GpuName = "Grafikkarte", Treiber = "–", BrettName = "Mainboard"; public int Kerne; volatile string router = "–", internet = "–", oeffentlich = "–"; double ausgelagert; string gateway;
  IntPtr Zaehler(string p) { IntPtr c; return Pdh.PdhAddEnglishCounterW(q, p, IntPtr.Zero, out c) == 0 ? c : IntPtr.Zero; }
  double? Lies(IntPtr c) { Pdh.Wert w; if (c == IntPtr.Zero || Pdh.PdhGetFormattedCounterValue(c, 0x8200, IntPtr.Zero, out w) != 0 || w.Status > 1) return null; return w.D; }   // 0x8200 = double, ueber 100 % erlaubt
  static IEnumerable<ManagementObject> Wmi(string raum, string frage) { using (var s = new ManagementObjectSearcher(raum, frage)) foreach (ManagementObject o in s.Get()) yield return o; }
  public void Start() {
    Pdh.PdhOpenQueryW(null, IntPtr.Zero, out q); string p = @"\Processor Information(_Total)\";
    cLast = Zaehler(p + "% Processor Utility"); cTakt = Zaehler(p + "% Processor Performance"); cWatt = Zaehler(@"\Energy Meter(RAPL_Package0_PKG)\Power");
    cLesen = Zaehler(@"\PhysicalDisk(_Total)\Disk Read Bytes/sec"); cSchreiben = Zaehler(@"\PhysicalDisk(_Total)\Disk Write Bytes/sec");
    cFaden = Enumerable.Range(0, Math.Min(64, Environment.ProcessorCount)).Select(i => Zaehler(@"\Processor Information(0," + i + @")\% Processor Utility")).ToArray(); Pdh.PdhCollectQueryData(q);
    try { foreach (var o in Wmi("root/cimv2", "SELECT Name,MaxClockSpeed,NumberOfCores FROM Win32_Processor")) { nenn = Convert.ToDouble(o["MaxClockSpeed"]); Kerne = Convert.ToInt32(o["NumberOfCores"]); CpuName = System.Text.RegularExpressions.Regex.Replace(System.Text.RegularExpressions.Regex.Replace("" + o["Name"], @"\(R\)|\(TM\)|CPU|Processor|\d+th Gen|\d+-Core|@.*", ""), @"\s+", " ").Trim(); } } catch { }
    try { foreach (var o in Wmi("root/cimv2", "SELECT Manufacturer,Product FROM Win32_BaseBoard")) BrettName = ("" + o["Manufacturer"]).Split(' ')[0] + " " + o["Product"]; } catch { }
    try { foreach (var o in Wmi("root/cimv2", "SELECT Name,PNPDeviceID FROM Win32_VideoController")) if (("" + o["PNPDeviceID"]).StartsWith("PCI")) GpuName = ("" + o["Name"]).Replace("NVIDIA ", ""); } catch { }
    try { foreach (var o in Wmi("root/wmi", "SELECT * FROM GSA1_ACPIMethod")) brett = o; } catch (Exception x) { Log.Zeile("Keine Gigabyte-Schnittstelle (" + x.Message.Trim() + "), Boardwerte kommen aus HWiNFO"); }
    var t = new Thread(() => { while (true) { try { Platten(); } catch (Exception x) { Log.Fehler("Laufwerke", x); } Thread.Sleep(60000); } }); t.IsBackground = true; t.Start();
    var u = new Thread(() => { string alt = "-"; var letzte = DateTime.MinValue; while (true) { var g = gateway; if (g != null && (g != alt || oeffentlich == "–" || (DateTime.UtcNow - letzte).TotalMinutes > 10)) { oeffentlich = EigeneIp(); alt = g; letzte = DateTime.UtcNow; } router = g == null ? "–" : Antwort(g); internet = Antwort("9.9.9.9"); try { double s = 0; foreach (var o in Wmi("root/cimv2", "SELECT CurrentUsage FROM Win32_PageFileUsage")) s += Convert.ToDouble(o["CurrentUsage"]); ausgelagert = s / 1024; } catch { } Thread.Sleep(g == null ? 3000 : 15000); } }); u.IsBackground = true; u.Start();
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
    Log.Zeile("  GPU " + (w.Gpu ? w.GpuTemp + " Grad, " + w.GpuLast + " %, " + F.Z(w.GpuWatt, 0) + " W, Hot Spot " + f(w.HotSpot) + ", Luefterwerte " + w.GpuDreh.Count : "FEHLT (nur NVIDIA)")); Log.Zeile("  Board Wandler " + f(w.Vrm) + ", Chipsatz " + f(w.Chipsatz) + ", Gehaeuse " + f(w.Gehaeuse) + ", Batterie " + f(w.Batterie));
    Log.Zeile("  Netz " + (w.Geraet == "" ? "FEHLT" : w.Geraet) + ", Tempo " + w.Tempo + ", Router " + w.Router + ", Internet " + w.Internet + ", oeffentliche IP " + (w.Oeffentlich == "–" ? "FEHLT" : "da")); foreach (var p in w.Platten) Log.Zeile("  " + p.Name + " " + F.Z(p.Gesamt / 1e9, 0) + " GB, SSD " + (p.Ssd == null ? "FEHLT" : f(p.Ssd.Temp) + " Grad, " + f(p.Ssd.Leben) + " %")); }
  public Werte Hole() {
    var w = new Werte(); Pdh.PdhCollectQueryData(q); w.CpuLast = Math.Min(100, Lies(cLast) ?? 0); w.CpuTakt = (Lies(cTakt) ?? 0) * nenn / 100000; var mw = Lies(cWatt); if (mw > 0) w.CpuWatt = mw / 1000;
    w.Faeden = cFaden.Select(c => Math.Min(100, Lies(c) ?? 0)).ToArray(); w.Lesen = Lies(cLesen) ?? 0; w.Schreiben = Lies(cSchreiben) ?? 0;
    if (Fremd) brett = null; w.CpuTemp = Brett(2); w.Vrm = Brett(4); w.Chipsatz = Brett(1); w.Gehaeuse = Brett(0); Grafik(w); Hwinfo.Lies(w); try { Netz(w); } catch (Exception x) { Log.Fehler("Netzwerk", x); } w.Router = router; w.Internet = internet; w.Oeffentlich = oeffentlich; w.Ausgelagert = ausgelagert;
    var m = new Win.Mem(); if (Win.GlobalMemoryStatusEx(m)) { w.RamGesamt = m.Ges / 1073741824.0; w.RamBelegt = (m.Ges - m.Frei) / 1073741824.0; }
    var sd = ssds; var li = linux; Ssd sg; if (sd.TryGetValue(Environment.SystemDirectory[0], out sg)) w.Ssd = sg.Temp;
    foreach (var d in DriveInfo.GetDrives()) try { if (d.DriveType != DriveType.Fixed || !d.IsReady) continue; bool deb = d.DriveFormat == "ext4"; Ssd x; if (!sd.TryGetValue(d.Name[0], out x) && deb) x = li.OrderBy(y => Math.Abs(y.Key - d.TotalSize)).Select(y => y.Value).FirstOrDefault();   // Debian-Laufwerk: Partition an der Groesse erkennen
      string n = deb ? "Debian" : d.Name[0] == Environment.SystemDirectory[0] ? "Windows" : d.VolumeLabel == "" ? "Laufwerk" : char.ToUpper(d.VolumeLabel[0]) + d.VolumeLabel.Substring(1); w.Platten.Add(new Laufwerk { Name = n + " (" + d.Name.Substring(0, 2) + ")", Gesamt = d.TotalSize, Frei = d.TotalFreeSpace, Ssd = x }); } catch { }
    w.Laufzeit = TimeSpan.FromMilliseconds(Win.GetTickCount64()); if (Beispiel) { w.Ip = "192.0.2.20"; w.Oeffentlich = "203.0.113.45"; w.Dns = "192.0.2.1"; } return w;
  }
}

// ---------- Oberflaeche nach dem Debian-Miniprogramm ----------
static class F {
  public static readonly CultureInfo De = CultureInfo.GetCultureInfo("de-DE"); public static readonly FontFamily Schrift = new FontFamily("Segoe UI");
  public static SolidColorBrush B(string s, double a = 1) { var c = (Color)ColorConverter.ConvertFromString(s); c.A = (byte)Math.Round(255 * a); var b = new SolidColorBrush(c); b.Freeze(); return b; }
  public static readonly Brush Weiss = B("#FFFFFF"), Matt = B("#93A0AD"), Text = B("#D5DCE4"), Einheit = B("#A9B4C0"), Spur = B("#FFFFFF", .10), Kachel = B("#FFFFFF", .055), Rot = B("#FF5252"), Orange = B("#FFB300"), Gruen = B("#76B900"), Blau = B("#29B6F6"), Lila = B("#AB7DF6"), Hellgruen = B("#9BE015"), Tuerkis = B("#26C6A6"), Koralle = B("#FF8A50"), Gelb = B("#FFCA4F");
  public static string Z(double v, int n) { return v.ToString("N" + n, De); }
  public static FormattedText Ft(string s, double g, Brush b, bool fett) { return new FormattedText(s, De, FlowDirection.LeftToRight, new Typeface(Schrift, FontStyles.Normal, fett ? FontWeights.SemiBold : FontWeights.Normal, FontStretches.Normal), g, b); }
  public static TextBlock T(string s, double g, Brush b, bool fett = false) { return new TextBlock { Text = s, FontSize = g, Foreground = b, FontWeight = fett ? FontWeights.SemiBold : FontWeights.Normal, TextTrimming = TextTrimming.CharacterEllipsis }; }
  public static string Menge(double b) { string[] e = { "B", "KB", "MB", "GB", "TB" }; int i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++; } return Z(b, i < 2 || b >= 100 ? 0 : 1) + " " + e[i]; }
  public static string Rate(double b) { return b < 50000 ? "0 MB/s" : Z(b / 1e6, b < 1e7 ? 1 : 0) + " MB/s"; }
}
class Ring : FrameworkElement {
  readonly string titel; string wert = "–", einheit; double anteil; Brush farbe; const double W = 112, U = .88;
  public Ring(string t, string e, Brush f) { titel = t; einheit = e; farbe = f; Width = W; Height = W + 19; }
  public void Setze(string w, double a, Brush f = null, string e = null) { wert = w; anteil = double.IsNaN(a) ? 0 : Math.Max(0, Math.Min(1, a)); if (f != null) farbe = f; if (e != null) einheit = e; InvalidateVisual(); }
  static Geometry Bogen(double grad) { double r = W / 2 - 6 * U, m = W / 2, s = 135 * Math.PI / 180, z = (135 + grad) * Math.PI / 180; var g = new StreamGeometry(); using (var c = g.Open()) { c.BeginFigure(new Point(m + r * Math.Cos(s), m + r * Math.Sin(s)), false, false); c.ArcTo(new Point(m + r * Math.Cos(z), m + r * Math.Sin(z)), new Size(r, r), 0, grad > 180, SweepDirection.Clockwise, true, false); } g.Freeze(); return g; }
  static Pen Stift(Brush b) { return new Pen(b, 8 * U) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round }; }
  protected override void OnRender(DrawingContext d) { d.DrawGeometry(null, Stift(F.Spur), Bogen(270)); d.DrawGeometry(null, Stift(farbe), Bogen(Math.Max(.5, 270 * anteil))); var a = F.Ft(wert, 30 * U, F.Weiss, true); var b = F.Ft(einheit, 12 * U, F.Einheit, false); var c = F.Ft(titel, 13 * U, F.Text, false); double y = W / 2 - (a.Height + b.Height) / 2; d.DrawText(a, new Point(W / 2 - a.Width / 2, y)); d.DrawText(b, new Point(W / 2 - b.Width / 2, y + a.Height)); d.DrawText(c, new Point(W / 2 - c.Width / 2, W - 4 * U)); }
}
class Kurve : FrameworkElement {
  readonly List<double> a = new List<double>(), b = new List<double>(); readonly Brush fa, fb, fla, flb; readonly bool frei; public double Spitze = 125000;
  public Kurve(string ca, string cb, double ta, double tb, bool freieHoehe = false) { fa = F.B(ca); fb = F.B(cb); fla = F.B(ca, ta); flb = tb > 0 ? F.B(cb, tb) : null; frei = freieHoehe; Height = 44; }
  public void Neu(double x, double y) { a.Add(x); b.Add(y); if (a.Count > 60) { a.RemoveAt(0); b.RemoveAt(0); } if (frei) Spitze = Math.Max(125000, Math.Max(a.Max(), b.Max())); InvalidateVisual(); }
  void Linie(DrawingContext d, List<double> w, Brush f, Brush fl) { if (w.Count < 2) return; double br = ActualWidth, h = ActualHeight; var p = w.Select((v, i) => new Point(br - (w.Count - 1 - i) * br / 59, h - 1.5 - Math.Min(1, v / (frei ? Spitze : 100)) * (h - 3))).ToList();
    if (fl != null) { var g = new StreamGeometry(); using (var c = g.Open()) { c.BeginFigure(new Point(p[0].X, h), true, true); c.PolyLineTo(p, false, false); c.LineTo(new Point(br, h), false, false); } d.DrawGeometry(fl, null, g); }
    var l = new StreamGeometry(); using (var c = l.Open()) { c.BeginFigure(p[0], false, false); c.PolyLineTo(p.Skip(1).ToList(), true, true); } d.DrawGeometry(null, new Pen(f, 1.8) { LineJoin = PenLineJoin.Round }, l); }
  protected override void OnRender(DrawingContext d) { d.DrawRectangle(F.Spur, null, new Rect(0, ActualHeight - 1, ActualWidth, 1)); Linie(d, a, fa, fla); Linie(d, b, fb, flb); }
}
class Balken : Border {
  readonly Border f; double a; public Balken(double h) { f = new Border { HorizontalAlignment = HorizontalAlignment.Left, CornerRadius = new CornerRadius(h / 2) }; Height = h; CornerRadius = new CornerRadius(h / 2); Background = F.Spur; Child = f; SizeChanged += (s, e) => Male(); }
  void Male() { f.Width = Math.Min(ActualWidth, Math.Max(Height, a * ActualWidth)); } public void Setze(double x, Brush b) { a = double.IsNaN(x) ? 0 : Math.Max(0, Math.Min(1, x)); f.Background = b; Male(); }
}
class Platz { public StackPanel Bild = new StackPanel(); readonly TextBlock t = F.T("", 13, F.Text), w = F.T("", 13, F.Weiss, true); readonly TextBlock z = F.T("", 11, F.Matt); readonly Balken b = new Balken(8);
  public Platz() { var g = new Grid(); w.HorizontalAlignment = HorizontalAlignment.Right; g.Children.Add(t); g.Children.Add(w); b.Margin = new Thickness(0, 4, 0, 0); z.Margin = new Thickness(0, 2, 0, 0); Bild.Children.Add(g); Bild.Children.Add(b); Bild.Children.Add(z); Bild.Margin = new Thickness(0, 9, 0, 0); }
  public void Setze(Laufwerk l) { double a = 1 - l.Frei / l.Gesamt; t.Text = l.Name; w.Text = F.Z(l.Frei / 1e9, 0) + " GB frei von " + F.Z(l.Gesamt / 1e9, 0) + " GB"; b.Setze(a, a >= .95 ? F.Rot : a >= .85 ? F.Orange : F.Gelb); var s = l.Ssd; z.Text = s == null ? "" : (s.Temp == null ? "" : s.Temp + " °C") + (s.Temp != null && s.Leben != null ? "  ·  " : "") + (s.Leben == null ? "" : "Restlebensdauer " + s.Leben + " %"); z.Visibility = z.Text == "" ? Visibility.Collapsed : Visibility.Visible; z.Foreground = s != null && (s.Temp >= 70 || s.Leben <= 10) ? F.Rot : s != null && (s.Temp >= 60 || s.Leben <= 25) ? F.Orange : F.Matt; } }

class Panel : Window {
  readonly StackPanel haupt = new StackPanel { Margin = new Thickness(8) }; StackPanel ab; readonly Sammler sa = new Sammler(); bool vorn; int groesse = 0, deckkraft = 90; readonly string bild; IntPtr hwnd; readonly Border flaeche; readonly ScaleTransform mass = new ScaleTransform(1, 1);
  readonly string datei = System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Systempanel", "einstellungen.txt");
  TextBlock cName, cUnter, gName, gUnter, nUnter, bUnter, vram, spitze, dl, dlM, ul, ulM; readonly Dictionary<string, TextBlock> k = new Dictionary<string, TextBlock>(); readonly List<Border> fb = new List<Border>(); readonly StackPanel plaetze = new StackPanel(); readonly List<Platz> pl = new List<Platz>();
  readonly Ring cLast = new Ring("Auslastung", "%", F.Blau), cTemp = new Ring("Temperatur", "°C", F.Gruen), cRam = new Ring("Arbeitsspeicher", "%", F.Lila), gLast = new Ring("Auslastung", "%", F.Blau), gTemp = new Ring("Temperatur", "°C", F.Gruen), gWatt = new Ring("Leistung", "W", F.Lila);
  readonly Kurve cK = new Kurve("#29B6F6", "#AB7DF6", .16, 0), gK = new Kurve("#29B6F6", "#9BE015", .16, 0), nK = new Kurve("#26C6A6", "#FF8A50", .18, .12, true); readonly Balken bVram = new Balken(9);

  // Bereich mit eigener, leicht getoenter Flaeche; Ueberschrift in der Farbe des Bereichs
  void Bereich(string farbe, string titel, out TextBlock name, out TextBlock unter) {
    ab = new StackPanel(); haupt.Children.Add(new Border { CornerRadius = new CornerRadius(12), Background = new LinearGradientBrush(F.B(farbe, .13).Color, F.B(farbe, .045).Color, 90), BorderBrush = F.B(farbe, .22), BorderThickness = new Thickness(1), Padding = new Thickness(11, 11, 11, 12), Margin = new Thickness(0, haupt.Children.Count == 0 ? 0 : 8, 0, 0), Child = ab });
    name = F.T(titel, 18, F.B(farbe), true); name.LineHeight = 22; name.LineStackingStrategy = LineStackingStrategy.BlockLineHeight; unter = F.T("", 12, F.Matt); var s = new StackPanel { Margin = new Thickness(15, 0, 0, 0) }; s.Children.Add(name); s.Children.Add(unter); var g = new Grid(); g.Children.Add(new Border { Width = 5, Height = 34, CornerRadius = new CornerRadius(2.5), Background = F.B(farbe), HorizontalAlignment = HorizontalAlignment.Left }); g.Children.Add(s); ab.Children.Add(g); }
  void Ringe(params Ring[] r) { var g = new Grid { Margin = new Thickness(0, 9, 0, 0) }; for (int i = 0; i < 3; i++) { g.ColumnDefinitions.Add(new ColumnDefinition()); r[i].HorizontalAlignment = HorizontalAlignment.Center; Grid.SetColumn(r[i], i); g.Children.Add(r[i]); } ab.Children.Add(g); }
  void Kacheln(string vor, params string[] t) { var g = new Grid { Margin = new Thickness(-4, 5.5, -4, 0) }; for (int i = 0; i < 3; i++) g.ColumnDefinitions.Add(new ColumnDefinition()); for (int i = 0; i < t.Length; i++) { if (i % 3 == 0) g.RowDefinitions.Add(new RowDefinition()); var w = F.T("–", 15, F.Weiss, true); k[vor + t[i]] = w; var u = F.T(t[i], 11, F.Matt); u.HorizontalAlignment = HorizontalAlignment.Center; var s = new StackPanel { VerticalAlignment = VerticalAlignment.Center }; s.Children.Add(u); s.Children.Add(new Viewbox { Child = w, StretchDirection = StretchDirection.DownOnly, Height = 20 }); var b = new Border { Height = 42, CornerRadius = new CornerRadius(8), Background = F.Kachel, Margin = new Thickness(4, 3.5, 4, 3.5), Padding = new Thickness(4, 0, 4, 0), Child = s }; Grid.SetColumn(b, i % 3); Grid.SetRow(b, i / 3); g.Children.Add(b); } ab.Children.Add(g); }
  void Verlauf(Kurve kurve, params object[] legende) { var s = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 5.5, 0, 0) }; s.Children.Add(F.T("Letzte 2 Minuten", 11, F.Matt)); for (int i = 0; i < legende.Length; i += 2) { var t = F.T("● " + legende[i], 11, (Brush)legende[i + 1]); t.Margin = new Thickness(12, 0, 0, 0); s.Children.Add(t); } ab.Children.Add(s); ab.Children.Add(kurve); }
  Border RateFeld(string titel, string farbe, out TextBlock wert, out TextBlock mbit) { wert = F.T("0 B/s", 20, F.Weiss, true); mbit = F.T("0,0 Mbit/s", 11, F.Matt); var s = new StackPanel { VerticalAlignment = VerticalAlignment.Center }; s.Children.Add(F.T(titel, 12, F.B(farbe))); s.Children.Add(wert); s.Children.Add(mbit); return new Border { Height = 68, CornerRadius = new CornerRadius(10), Background = F.B(farbe, .10), Padding = new Thickness(14, 0, 8, 0), Child = s }; }

  public Panel(string bildDatei) {
    bild = bildDatei; Title = "Systempanel"; SizeToContent = SizeToContent.WidthAndHeight; WindowStyle = WindowStyle.None; AllowsTransparency = true; Background = Brushes.Transparent; ShowInTaskbar = false; ShowActivated = false; ResizeMode = ResizeMode.NoResize; FontFamily = F.Schrift; UseLayoutRounding = true;
    double x = double.NaN; try { var t = File.ReadAllText(datei).Split(';'); x = double.Parse(t[0], CultureInfo.InvariantCulture); oben = double.Parse(t[1], CultureInfo.InvariantCulture); vorn = t[2].Trim() == "1"; groesse = Math.Max(0, Math.Min(150, int.Parse(t[3]))); deckkraft = Math.Max(20, Math.Min(100, int.Parse(t[4]))); if (t.Length > 5) rechts = double.Parse(t[5], CultureInfo.InvariantCulture); } catch { }
    flaeche = new Border { Width = 400, CornerRadius = new CornerRadius(18), BorderBrush = F.B("#FFFFFF", .13), BorderThickness = new Thickness(1), Child = haupt, LayoutTransform = mass }; Content = flaeche; Aussehen();
    Bereich("#29B6F6", "Prozessor", out cName, out cUnter); Ringe(cLast, cTemp, cRam);
    var fa = new Grid { Height = 28, Margin = new Thickness(-2.5, 9, -2.5, 0) }; for (int i = 0; i < Math.Min(64, Environment.ProcessorCount); i++) { fa.ColumnDefinitions.Add(new ColumnDefinition()); var b = new Border { CornerRadius = new CornerRadius(3), VerticalAlignment = VerticalAlignment.Bottom, Height = 3, Background = F.Blau }; fb.Add(b); var r = new Border { CornerRadius = new CornerRadius(3), Background = F.B("#FFFFFF", .08), Margin = new Thickness(2.5, 0, 2.5, 0), Child = b }; Grid.SetColumn(r, i); fa.Children.Add(r); } ab.Children.Add(fa);
    Kacheln("c", "RAM belegt", "Ausgelagert", "Verbrauch / Vcore", "Takt", "CPU-Lüfter", "Gehäuselüfter"); Verlauf(cK, "Prozessor", F.Blau, "Arbeitsspeicher", F.Lila);
    Bereich("#8FD11F", "Grafikkarte", out gName, out gUnter); Ringe(gLast, gTemp, gWatt);
    vram = F.T("–", 13, F.Weiss, true); vram.HorizontalAlignment = HorizontalAlignment.Right; var vg = new Grid { Margin = new Thickness(0, 9, 0, 4) }; vg.Children.Add(F.T("Grafikspeicher", 13, F.Text)); vg.Children.Add(vram); ab.Children.Add(vg); ab.Children.Add(bVram);
    Kacheln("g", "Takt", "Speichertakt", "Lüfter", "Hot Spot", "PCIe", "Leistungsstufe"); Verlauf(gK, "Auslastung", F.Blau, "Temperatur", F.Hellgruen);
    TextBlock leer; Bereich("#26C6A6", "Netzwerk", out leer, out nUnter); var ng = new Grid { Margin = new Thickness(0, 9, 0, 0) }; ng.ColumnDefinitions.Add(new ColumnDefinition()); ng.ColumnDefinitions.Add(new ColumnDefinition()); var n1 = RateFeld("▼  Herunterladen", "#26C6A6", out dl, out dlM); n1.Margin = new Thickness(0, 0, 4, 0); var n2 = RateFeld("▲  Hochladen", "#FF8A50", out ul, out ulM); n2.Margin = new Thickness(4, 0, 0, 0); Grid.SetColumn(n2, 1); ng.Children.Add(n1); ng.Children.Add(n2); ab.Children.Add(ng);
    Kacheln("n", "IP-Adresse", "Öffentliche IP", "Verbindung", "Router", "Internet", "DNS-Server"); Verlauf(nK); spitze = F.T("", 11, F.Matt); spitze.Margin = new Thickness(12, 0, 0, 0); ((StackPanel)ab.Children[ab.Children.Count - 2]).Children.Add(spitze);
    Bereich("#FFCA4F", "Laufwerke und Mainboard", out leer, out bUnter); ab.Children.Add(plaetze); Kacheln("b", "Lesen", "Schreiben", "Windows-SSD", "Spannungswandler", "Mainboard", "BIOS-Batterie");

    var me = new ContextMenu(); var mv = new MenuItem { Header = "Immer im Vordergrund", IsCheckable = true, IsChecked = vorn }; mv.Click += (s, e) => { vorn = mv.IsChecked; Ebene(); Sichern(); }; me.Items.Add(mv);
    me.Items.Add(Auswahl("Größe", new[] { 0, 100, 85, 70, 55 }, w => w == 0 ? "Passend zum Bildschirm" : w + " %", () => groesse, w => groesse = w)); me.Items.Add(Auswahl("Deckkraft", new[] { 100, 90, 75, 60, 40 }, w => w + " %", () => deckkraft, w => deckkraft = w));
    var mp = new MenuItem { Header = "Nach oben rechts" }; mp.Click += (s, e) => { Rechts(); Sichern(); }; me.Items.Add(mp); me.Items.Add(new Separator()); var mb = new MenuItem { Header = "Beenden" }; mb.Click += (s, e) => Close(); me.Items.Add(mb); ContextMenu = me;
    MouseLeftButtonDown += (s, e) => { try { zieht = true; DragMove(); } catch { } finally { zieht = false; } rechts = Left + ActualWidth; oben = Top; Nachmessen(); Sichern(); };
    SourceInitialized += (s, e) => { hwnd = new WindowInteropHelper(this).Handle; Win.SetWindowLong(hwnd, -20, Win.GetWindowLong(hwnd, -20) | 0x80 | 0x08000000); HwndSource.FromHwnd(hwnd).AddHook(Haken); Ebene(); };   // nicht in Taskleiste und Alt+Tab
    Loaded += (s, e) => { if (bild != null) { Left = -4000; Top = 0; } else { Aussehen(); UpdateLayout(); if (double.IsNaN(rechts) && !double.IsNaN(x)) { rechts = x + ActualWidth; var a = Arbeit(); if (Math.Abs(a.Right - rechts) < 60 && oben < a.Top + 60) rechts = double.NaN; } if (double.IsNaN(rechts)) Rechts(); else Einpassen(); SizeChanged += (a, b) => Einpassen(); } var t = new Thread(Schleife); t.IsBackground = true; t.Start(); };
  }
  MenuItem Auswahl(string titel, int[] werte, Func<int, string> text, Func<int> lies, Action<int> setze) { var m = new MenuItem { Header = titel }; foreach (int w in werte) { int v = w; var i = new MenuItem { Header = text(v) }; i.Click += (s, e) => { double r = Left + ActualWidth; setze(v); Aussehen(); UpdateLayout(); rechts = r; Einpassen(); Sichern(); }; m.Items.Add(i); } m.SubmenuOpened += (s, e) => { for (int i = 0; i < werte.Length; i++) ((MenuItem)m.Items[i]).IsChecked = werte[i] == lies(); }; return m; }
  double rechts = double.NaN, oben = double.NaN; bool zieht; string lage = ""; int lagen;
  void Aussehen() { double d = deckkraft / 100.0; flaeche.Background = new LinearGradientBrush(F.B("#161D28", d).Color, F.B("#090D13", d).Color, 90); mass.ScaleX = mass.ScaleY = groesse == 0 ? Passend() : groesse / 100.0; }
  // So gross, dass das Panel ganz auf den Bildschirm passt, hoechstens 100 %
  double Passend() { haupt.Measure(new Size(398, double.PositiveInfinity)); return Math.Min(1, (Arbeit().Height - 24) / Math.Max(600, haupt.DesiredSize.Height + 2)); }
  // Laeuft bei jeder Messung und bei Bildschirmmeldungen: beim Anmelden steht die Taskleiste oft erst nach dem Panel da, und das Panel waechst mit seinen Werten
  void Nachmessen() { if (zieht) return; if (groesse == 0) { UpdateLayout(); double m = Passend(); if (Math.Abs(m - mass.ScaleX) >= .002) { mass.ScaleX = mass.ScaleY = m; UpdateLayout(); } } Einpassen(); }
  // Freie Flaeche ohne Taskleiste auf dem Bildschirm, auf dem das Panel liegen soll
  Rect Arbeit() {
    var q = hwnd == IntPtr.Zero ? null : PresentationSource.FromVisual(this); if (q == null || q.CompositionTarget == null) return SystemParameters.WorkArea; double s = q.CompositionTarget.TransformToDevice.M11; bool los = double.IsNaN(rechts);
    var i = new Win.Schirm(); i.Groesse = Marshal.SizeOf(i); if (!Win.GetMonitorInfo(Win.MonitorFromPoint(los ? new Win.Punkt() : new Win.Punkt { X = (int)((rechts - 20) * s), Y = (int)((oben + 20) * s) }, los ? 1u : 2u), ref i)) return SystemParameters.WorkArea;
    return new Rect(i.AL / s, i.AO / s, (i.AR - i.AL) / s, (i.AU - i.AO) / s);
  }
  void Rechts() { rechts = double.NaN; var a = Arbeit(); rechts = a.Right - 12; oben = a.Top + 12; Nachmessen(); }
  // "rechts" und "oben" merken den gewuenschten Platz; angezeigt wird immer vollstaendig innerhalb der freien Flaeche
  void Einpassen() {
    if (bild != null || zieht || double.IsNaN(rechts)) return; var a = Arbeit(); double l = Math.Max(a.Left, Math.Min(rechts, a.Right) - ActualWidth), o = Math.Max(a.Top, Math.Min(oben, a.Bottom - ActualHeight)); if (!(Math.Abs(l - Left) < .4)) Left = l; if (!(Math.Abs(o - Top) < .4)) Top = o;
    string t = string.Format(CultureInfo.InvariantCulture, "Lage: Flaeche {0:0}x{1:0} ab {2:0},{3:0}, Panel {4:0}x{5:0} bei {6:0},{7:0}", a.Width, a.Height, a.Left, a.Top, ActualWidth, ActualHeight, l, o); if (t != lage) { lage = t; if (++lagen <= 40) Log.Zeile(t); }
  }
  void Sichern() { try { Directory.CreateDirectory(System.IO.Path.GetDirectoryName(datei)); File.WriteAllText(datei, string.Format(CultureInfo.InvariantCulture, "{0};{1};{2};{3};{4};{5}", Left, oben, vorn ? 1 : 0, groesse, deckkraft, rechts)); } catch { } }
  void Ebene() { if (bild != null) return; Topmost = vorn; Win.SetWindowPos(hwnd, new IntPtr(vorn ? -1 : 1), 0, 0, 0, 0, 0x13); }
  IntPtr Haken(IntPtr h, int m, IntPtr w, IntPtr l, ref bool ok) { if ((m == 0x1A || m == 0x7E) && bild == null) Dispatcher.BeginInvoke(new Action(Nachmessen)); if (m == 0x46 && !vorn && bild == null) { var p = (Win.Pos)Marshal.PtrToStructure(l, typeof(Win.Pos)); if ((p.F & 4) == 0) { p.Nach = new IntPtr(1); Marshal.StructureToPtr(p, l, false); } } return IntPtr.Zero; }   // hinter allen Fenstern bleiben
  void Schleife() {
    sa.Start(); int n = 0, runde = 0; Thread.Sleep(1000);
    while (true) { try { var w = sa.Hole(); Dispatcher.Invoke(new Action(() => Zeige(w))); if (++runde == 6 || runde % 10800 == 0) sa.Bericht(w); } catch (System.Threading.Tasks.TaskCanceledException) { return; } catch (Exception e) { Log.Fehler("Anzeige", e); if (bild != null) File.WriteAllText(bild + ".txt", e.ToString()); }
      if (bild != null && ++n == (Sammler.Beispiel ? 62 : 5)) { Dispatcher.Invoke(new Action(Knipsen)); return; } Thread.Sleep(2000); }
  }
  void Knipsen() { UpdateLayout(); var c = flaeche; double dpi = 192 / mass.ScaleX; var r = new RenderTargetBitmap((int)(c.ActualWidth * 2), (int)(c.ActualHeight * 2), dpi, dpi, PixelFormats.Pbgra32); r.Render(c); var p = new PngBitmapEncoder(); p.Frames.Add(BitmapFrame.Create(r)); using (var f = File.Create(bild)) p.Save(f); Close(); }
  static string Dreh(double? v) { return v == null ? "–" : v < 1 ? "steht" : F.Z(v.Value, 0) + " U/min"; }
  void Zeige(Werte w) {
    var z = w.Laufzeit; cName.Text = sa.CpuName; cUnter.Text = sa.Kerne + " Kerne, " + Environment.ProcessorCount + " Threads · an seit " + (z.Days > 0 ? z.Days + " T " + z.Hours + " h" : z.Hours + " h " + z.Minutes + " min"); double ram = w.RamBelegt / w.RamGesamt;
    cLast.Setze(F.Z(w.CpuLast, 0), w.CpuLast / 100); int ct = w.CpuTemp ?? 0; cTemp.Setze(w.CpuTemp == null ? "–" : "" + ct, ct / 100.0, ct >= 90 ? F.Rot : ct >= 78 ? F.Orange : F.Gruen); cRam.Setze(F.Z(ram * 100, 0), ram); cK.Neu(w.CpuLast, ram * 100);
    for (int i = 0; i < fb.Count && i < w.Faeden.Length; i++) { double v = w.Faeden[i]; fb[i].Height = Math.Max(3, 28 * v / 100); fb[i].Background = v >= 90 ? F.Rot : v >= 60 ? F.Orange : F.Blau; }
    k["cRAM belegt"].Text = F.Z(w.RamBelegt, 1) + " von " + F.Z(w.RamGesamt, 0) + " GB"; k["cAusgelagert"].Text = F.Z(w.Ausgelagert, 1) + " GB"; k["cVerbrauch / Vcore"].Text = (w.CpuWatt == null ? "–" : F.Z(w.CpuWatt.Value, 0) + " W") + (w.Vcore == null ? "" : " / " + F.Z(w.Vcore.Value, 2) + " V"); k["cTakt"].Text = F.Z(w.CpuTakt, 2) + " GHz"; k["cCPU-Lüfter"].Text = Dreh(w.LuefterCpu); k["cGehäuselüfter"].Text = Dreh(w.LuefterGehaeuse);
    gName.Text = sa.GpuName; gUnter.Text = "Treiber " + sa.Treiber; if (w.Gpu) { int gt = w.GpuTemp; gLast.Setze("" + w.GpuLast, w.GpuLast / 100.0); gTemp.Setze("" + gt, gt / 95.0, gt >= 80 ? F.Rot : gt >= 68 ? F.Orange : F.Gruen); gWatt.Setze(F.Z(w.GpuWatt, 0), w.GpuWatt / w.GpuGrenze, null, "von " + F.Z(w.GpuGrenze, 0) + " W"); gK.Neu(w.GpuLast, gt); vram.Text = F.Z(w.VramBelegt, 1) + " von " + F.Z(w.VramGesamt, 0) + " GB"; bVram.Setze(w.VramBelegt / w.VramGesamt, new LinearGradientBrush(F.B("#5A9100").Color, F.B("#9BE015").Color, 0));
      k["gTakt"].Text = w.GpuTakt + " MHz"; k["gSpeichertakt"].Text = w.GpuSpeicherTakt + " MHz"; k["gLüfter"].Text = w.GpuLuefter < 0 ? "–" : w.GpuDreh.Count > 0 ? (w.GpuDreh.Max() < 1 ? "steht" : string.Join(" / ", w.GpuDreh.Select(y => F.Z(y, 0)).ToArray()) + " U/min") : w.GpuLuefter == 0 ? "steht" : w.GpuLuefter + " %"; var hs = k["gHot Spot"]; hs.Text = w.HotSpot == null ? "–" : F.Z(w.HotSpot.Value, 0) + " °C"; hs.Foreground = w.HotSpot >= 100 ? F.Rot : w.HotSpot >= 90 ? F.Orange : F.Weiss; k["gPCIe"].Text = w.Pcie; k["gLeistungsstufe"].Text = w.GpuStufe < 0 ? "–" : "P" + w.GpuStufe; }
    nUnter.Text = w.Geraet == "" ? "Keine Verbindung" : "Anschluss " + w.Geraet; dl.Text = F.Menge(w.Laden) + "/s"; ul.Text = F.Menge(w.Senden) + "/s"; double m1 = w.Laden * 8 / 1e6, m2 = w.Senden * 8 / 1e6; dlM.Text = F.Z(m1, m1 < 10 ? 1 : 0) + " Mbit/s  ·  " + F.Menge(w.Geladen); ulM.Text = F.Z(m2, m2 < 10 ? 1 : 0) + " Mbit/s  ·  " + F.Menge(w.Gesendet); nK.Neu(w.Laden, w.Senden); spitze.Text = nK.Spitze > 125000 ? "Spitze " + F.Menge(nK.Spitze) + "/s" : "";
    k["nIP-Adresse"].Text = w.Ip; k["nVerbindung"].Text = w.Tempo; k["nRouter"].Text = w.Router; k["nÖffentliche IP"].Text = w.Oeffentlich; k["nDNS-Server"].Text = w.Dns; k["nInternet"].Text = w.Internet;
    bUnter.Text = sa.BrettName + (w.CpuTemp == null ? " · Temperaturen: HWiNFO Gadget einschalten" : ""); while (pl.Count < w.Platten.Count) { var p = new Platz(); pl.Add(p); plaetze.Children.Add(p.Bild); } for (int i = 0; i < pl.Count; i++) { bool da = i < w.Platten.Count; pl[i].Bild.Visibility = da ? Visibility.Visible : Visibility.Collapsed; if (da) pl[i].Setze(w.Platten[i]); }
    k["bLesen"].Text = F.Rate(w.Lesen); k["bSchreiben"].Text = F.Rate(w.Schreiben); k["bWindows-SSD"].Text = w.Ssd == null ? "–" : w.Ssd + " °C"; var v1 = k["bSpannungswandler"]; v1.Text = w.Vrm == null ? "–" : w.Vrm + " °C"; v1.Foreground = w.Vrm >= 110 ? F.Rot : w.Vrm >= 95 ? F.Orange : F.Weiss; k["bMainboard"].Text = w.Gehaeuse == null && w.Chipsatz == null ? "–" : (w.Gehaeuse == null ? "" + w.Chipsatz : w.Chipsatz == null ? "" + w.Gehaeuse : w.Gehaeuse + " / " + w.Chipsatz) + " °C"; k["bBIOS-Batterie"].Text = w.Batterie == null ? "–" : F.Z(w.Batterie.Value, 2) + " V"; Nachmessen();
  }
}
static class Programm {
  static bool Aufgabe() { try { using (var p = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(System.IO.Path.Combine(Environment.SystemDirectory, "schtasks.exe"), "/run /tn Systempanel") { UseShellExecute = false, CreateNoWindow = true })) { p.WaitForExit(10000); return p.HasExited && p.ExitCode == 0; } } catch { return false; } }
  [STAThread] static void Main(string[] a) { if (a.Length == 0 && !new System.Security.Principal.WindowsPrincipal(System.Security.Principal.WindowsIdentity.GetCurrent()).IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator) && Aufgabe()) return;   // Mainboardwerte brauchen erhoehte Rechte: ueber die Aufgabe starten
    string b = a.Length >= 2 && a[0] == "--bild" ? a[1] : null; Sammler.Fremd = a.Contains("--fremd"); Sammler.Beispiel = a.Contains("--beispiel"); bool neu; using (new Mutex(true, b == null ? "Local\\Systempanel" : "Local\\SystempanelBild", out neu)) { if (!neu) return; if (b == null) Log.Start("Systempanel " + System.Reflection.Assembly.GetExecutingAssembly().GetName().Version + ", " + Environment.OSVersion.VersionString + ", Adminrechte " + new System.Security.Principal.WindowsPrincipal(System.Security.Principal.WindowsIdentity.GetCurrent()).IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator));
      AppDomain.CurrentDomain.UnhandledException += (s, x) => { if (x.ExceptionObject is Exception) Log.Fehler("Absturz", (Exception)x.ExceptionObject); }; var app = new Application(); app.DispatcherUnhandledException += (s, x) => { Log.Fehler("Oberflaeche", x.Exception); x.Handled = true; }; app.Exit += (s, x) => Log.Zeile("beendet"); app.Run(new Panel(b)); } }
}
