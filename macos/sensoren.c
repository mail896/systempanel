#include "sensoren.h"
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <CoreFoundation/CoreFoundation.h>
#include <mach/mach_time.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <dlfcn.h>
// ---------- SMC ----------
typedef struct { char major, minor, build, reserved; uint16_t release; } Vers;
typedef struct { uint16_t version, length; uint32_t cpu, gpu, mem; } PLimit;
typedef struct { uint32_t size, type; char attr; } Info;
typedef struct { uint32_t key; Vers vers; PLimit pl; Info info; char result, status, data8; uint32_t data32; unsigned char bytes[32]; } SMC;
static io_connect_t con; 
static uint32_t k4(const char *k) { return (uint32_t)(uint8_t)k[0] << 24 | (uint32_t)(uint8_t)k[1] << 16 | (uint32_t)(uint8_t)k[2] << 8 | (uint8_t)k[3]; }
static bool ruf(SMC *i, SMC *o) { size_t n = sizeof(SMC); return con && IOConnectCallStructMethod(con, 2, i, sizeof(SMC), o, &n) == KERN_SUCCESS && o->result == 0; }
bool smc_start(void) { if (con) return true; io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC")); if (!s) return false; kern_return_t r = IOServiceOpen(s, mach_task_self(), 0, &con); IOObjectRelease(s); return r == KERN_SUCCESS; }
bool smc_lies(const char *key, double *w) {
  SMC i = {0}, o = {0}; i.key = k4(key); i.data8 = 9; if (!ruf(&i, &o)) return false; uint32_t t = o.info.type, n = o.info.size; if (n > 32) return false; i.info.size = n; i.data8 = 5; memset(&o, 0, sizeof o); if (!ruf(&i, &o)) return false;
  if (t == k4("flt ") && n == 4) { float f; memcpy(&f, o.bytes, 4); *w = f; } else if (t == k4("ui8 ")) *w = o.bytes[0]; else if (t == k4("ui16")) *w = o.bytes[0] << 8 | o.bytes[1]; else if (t == k4("ioft") && n == 8) { uint64_t v; memcpy(&v, o.bytes, 8); *w = v / 65536.0; } else return false; return *w == *w; }
int smc_liste(char (*namen)[5], double *werte, int max) { SMC i = {0}, o = {0}; double z; i.key = k4("#KEY"); i.data8 = 9; if (!ruf(&i, &o)) return 0; i.info.size = 4; i.data8 = 5; if (!ruf(&i, &o)) return 0; uint32_t n = o.bytes[0] << 24 | o.bytes[1] << 16 | o.bytes[2] << 8 | o.bytes[3]; int a = 0; for (uint32_t x = 0; x < n && a < max; x++) { memset(&i, 0, sizeof i); i.data8 = 8; i.data32 = x; if (!ruf(&i, &o)) continue; char k[5] = { o.key >> 24, o.key >> 16, o.key >> 8, o.key, 0 }; if (smc_lies(k, &z)) { memcpy(namen[a], k, 5); werte[a++] = z; } } return a; }
// ---------- IOReport: Energie und Takt ----------
typedef CFMutableDictionaryRef MD; typedef CFDictionaryRef D; typedef const void *Abo;
static D (*rCopy)(CFStringRef, CFStringRef, uint64_t, uint64_t, uint64_t); static void (*rMerge)(D, D, CFTypeRef); static Abo (*rSub)(void *, MD, MD *, uint64_t, CFTypeRef); static D (*rSamples)(Abo, MD, CFTypeRef); static D (*rDelta)(D, D, CFTypeRef);
static CFStringRef (*rGroup)(D), (*rName)(D), (*rUnit)(D), (*rStateName)(D, int32_t); static int64_t (*rInt)(D, int32_t), (*rRes)(D, int32_t); static int32_t (*rStates)(D);
static Abo abo; static MD kanaele; static D letzte; static uint64_t letzteZeit; static double tabP[32], tabE[32], tabG[32]; static int nP, nE, nG;
static int tabelle(io_service_t s, const char *name, double *t) { CFStringRef k = CFStringCreateWithCString(0, name, kCFStringEncodingUTF8); CFDataRef d = IORegistryEntryCreateCFProperty(s, k, 0, 0); CFRelease(k); if (!d) return 0; int n = 0; const uint8_t *b = CFDataGetBytePtr(d); for (CFIndex i = 0; i + 8 <= CFDataGetLength(d) && n < 32; i += 8) { uint32_t f; memcpy(&f, b + i, 4); if (f) t[n++] = f > 100000000 ? f / 1e6 : f / 1e3; } CFRelease(d); return n; }
bool energie_start(void) {
  void *h = dlopen("/usr/lib/libIOReport.dylib", RTLD_LAZY); if (!h) return false;
#define L(v, n) if (!(*(void **)&v = dlsym(h, n))) return false
  L(rCopy, "IOReportCopyChannelsInGroup"); L(rMerge, "IOReportMergeChannels"); L(rSub, "IOReportCreateSubscription"); L(rSamples, "IOReportCreateSamples"); L(rDelta, "IOReportCreateSamplesDelta"); L(rGroup, "IOReportChannelGetGroup"); L(rName, "IOReportChannelGetChannelName"); L(rUnit, "IOReportChannelGetUnitLabel"); L(rStateName, "IOReportStateGetNameForIndex"); L(rInt, "IOReportSimpleGetIntegerValue"); L(rRes, "IOReportStateGetResidency"); L(rStates, "IOReportStateGetCount");
  D a = rCopy(CFSTR("Energy Model"), 0, 0, 0, 0), b = rCopy(CFSTR("CPU Stats"), CFSTR("CPU Core Performance States"), 0, 0, 0), c = rCopy(CFSTR("GPU Stats"), CFSTR("GPU Performance States"), 0, 0, 0); if (!a) return false; if (b) rMerge(a, b, 0); if (c) rMerge(a, c, 0);
  kanaele = CFDictionaryCreateMutableCopy(0, 0, a); MD aus = 0; abo = rSub(0, kanaele, &aus, 0, 0); if (!abo) return false;
  io_iterator_t it; if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleARMIODevice"), &it) == KERN_SUCCESS) { io_service_t s; while ((s = IOIteratorNext(it))) { io_name_t n; IORegistryEntryGetName(s, n); if (!strcmp(n, "pmgr")) { nE = tabelle(s, "voltage-states1-sram", tabE); nP = tabelle(s, "voltage-states5-sram", tabP); nG = tabelle(s, "voltage-states9", tabG); } IOObjectRelease(s); } IOObjectRelease(it); }
  letzte = rSamples(abo, kanaele, 0); letzteZeit = clock_gettime_nsec_np(CLOCK_UPTIME_RAW); return letzte != 0; }
static void takt(D c, const double *tab, int n, double *sum, double *zeit) { int st = rStates(c), k = 0; for (int i = 0; i < st; i++) { char b[32] = ""; CFStringRef s = rStateName(c, i); if (s) CFStringGetCString(s, b, 32, kCFStringEncodingUTF8); if (!strcmp(b, "IDLE") || !strcmp(b, "DOWN") || !strcmp(b, "OFF")) continue; double r = rRes(c, i); if (k < n) { *sum += r * tab[k]; *zeit += r; } k++; } }
EnergieWerte energie_lies(void) {
  EnergieWerte w = {0}; if (!abo) return w; D neu = rSamples(abo, kanaele, 0); if (!neu) return w; uint64_t jetzt = clock_gettime_nsec_np(CLOCK_UPTIME_RAW); double s = (jetzt - letzteZeit) / 1e9; D d = rDelta(letzte, neu, 0); CFRelease(letzte); letzte = neu; letzteZeit = jetzt; if (!d || s <= 0) { if (d) CFRelease(d); return w; }
  double ps = 0, pz = 0, es = 0, ez = 0, gs = 0, gz = 0; CFArrayRef l = CFDictionaryGetValue(d, CFSTR("IOReportChannels"));
  for (CFIndex i = 0; l && i < CFArrayGetCount(l); i++) { D c = CFArrayGetValueAtIndex(l, i); char g[64] = "", n[64] = "", u[16] = ""; CFStringRef x; if ((x = rGroup(c))) CFStringGetCString(x, g, 64, kCFStringEncodingUTF8); if ((x = rName(c))) CFStringGetCString(x, n, 64, kCFStringEncodingUTF8);
    if (!strcmp(g, "Energy Model")) { if ((x = rUnit(c))) CFStringGetCString(x, u, 16, kCFStringEncodingUTF8); double f = strstr(u, "nJ") ? 1e9 : strstr(u, "uJ") ? 1e6 : 1e3, v = rInt(c, 0) / f / s; if (!strcmp(n, "CPU Energy")) w.cpuWatt = v; else if (!strcmp(n, "GPU Energy")) w.gpuWatt = v; else if (!strncmp(n, "ANE", 3)) w.aneWatt += v; }
    else if (!strcmp(g, "CPU Stats")) { if (n[0] == 'P') takt(c, tabP, nP, &ps, &pz); else if (n[0] == 'E') takt(c, tabE, nE, &es, &ez); } else if (!strcmp(n, "GPUPH")) takt(c, tabG, nG, &gs, &gz); }
  CFRelease(d); w.ok = true; w.pMHz = pz > 0 ? ps / pz : 0; w.eMHz = ez > 0 ? es / ez : 0; w.gpuMHz = gz > 0 ? gs / gz : 0; w.pMax = nP ? tabP[nP - 1] : 0; w.eMax = nE ? tabE[nE - 1] : 0; w.gpuMax = nG ? tabG[nG - 1] : 0; return w; }
// ---------- NVMe-SMART der eingebauten SSD ----------
typedef struct { IUNKNOWN_C_GUTS; uint16_t version, revision; IOReturn (*SMARTReadData)(void *, void *); } NvmeSmart;
static CFUUIDRef uTyp(void) { return CFUUIDGetConstantUUIDWithBytes(0, 0xAA, 0x0F, 0xA6, 0xF9, 0xC2, 0xD6, 0x45, 0x7F, 0xB1, 0x0B, 0x59, 0xA1, 0x32, 0x53, 0x29, 0x2F); }
static CFUUIDRef uIfc(void) { return CFUUIDGetConstantUUIDWithBytes(0, 0xCC, 0xD1, 0xDB, 0x19, 0xFD, 0x9A, 0x4D, 0xAF, 0xBF, 0x95, 0x12, 0x45, 0x4B, 0x23, 0x0A, 0xB6); }
static SmartWerte smart_geraet(io_service_t s) { SmartWerte w = {0}; IOCFPlugInInterface **pl = 0; SInt32 sc; if (IOCreatePlugInInterfaceForService(s, uTyp(), kIOCFPlugInInterfaceID, &pl, &sc) != KERN_SUCCESS || !pl) return w; NvmeSmart **n = 0; (*pl)->QueryInterface(pl, CFUUIDGetUUIDBytes(uIfc()), (LPVOID *)&n);
  if (n) { uint8_t b[512] = {0}; if ((*n)->SMARTReadData(n, b) == kIOReturnSuccess) { w.ok = true; w.temp = (b[1] | b[2] << 8) - 273; w.verbraucht = b[5]; uint64_t u; memcpy(&u, b + 48, 8); w.geschrieben = u * 512000.0; } (*n)->Release(n); } IODestroyPlugInInterface(pl); return w; }
SmartWerte smart_fuer(const char *bsd) { SmartWerte w = {0}; io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOBSDNameMatching(kIOMainPortDefault, 0, bsd)); if (!s) return w; io_iterator_t it; if (IORegistryEntryCreateIterator(s, kIOServicePlane, kIORegistryIterateRecursively | kIORegistryIterateParents, &it) == KERN_SUCCESS) { io_service_t p; while ((p = IOIteratorNext(it))) { if (!w.ok) { CFTypeRef c = IORegistryEntryCreateCFProperty(p, CFSTR("NVMe SMART Capable"), 0, 0); if (c) { if (c == kCFBooleanTrue) w = smart_geraet(p); CFRelease(c); } } IOObjectRelease(p); } IOObjectRelease(it); } IOObjectRelease(s); return w; }
// ---------- Kernel-Zaehler ----------
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <sys/sysctl.h>
#include <net/if.h>
#include <net/route.h>
int cpu_ticks(uint64_t *be, uint64_t *ge, int max) { natural_t n; processor_info_array_t a; mach_msg_type_number_t c; if (host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &n, &a, &c) != KERN_SUCCESS) return 0; processor_cpu_load_info_t l = (processor_cpu_load_info_t)a; int m = n < max ? n : max; for (int i = 0; i < m; i++) { uint64_t u = (uint64_t)l[i].cpu_ticks[0] + l[i].cpu_ticks[1] + l[i].cpu_ticks[3]; be[i] = u; ge[i] = u + l[i].cpu_ticks[2]; } vm_deallocate(mach_task_self(), (vm_address_t)a, c * sizeof(int)); return m; }
void ram_lies(double *be, double *ge, double *au, int *dr) { vm_statistics64_data_t v; mach_msg_type_number_t c = HOST_VM_INFO64_COUNT; uint64_t m = 0; size_t n = sizeof m; sysctlbyname("hw.memsize", &m, &n, 0, 0); *ge = m; if (host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&v, &c) == KERN_SUCCESS) *be = ((double)v.internal_page_count - v.purgeable_count + v.wire_count + v.compressor_page_count) * vm_kernel_page_size; struct xsw_usage x; n = sizeof x; if (!sysctlbyname("vm.swapusage", &x, &n, 0, 0)) *au = x.xsu_used; n = sizeof *dr; if (sysctlbyname("kern.memorystatus_vm_pressure_level", dr, &n, 0, 0)) *dr = 0; }
bool netz_zaehler(const char *g, uint64_t *rein, uint64_t *raus, uint64_t *tempo) { unsigned idx = if_nametoindex(g); if (!idx) return false; int mib[6] = { CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, idx }; size_t n = 0; if (sysctl(mib, 6, 0, &n, 0, 0) || !n) return false; char *b = malloc(n); bool ok = false; if (!sysctl(mib, 6, b, &n, 0, 0)) for (char *p = b; p < b + n;) { struct if_msghdr *h = (void *)p; if (h->ifm_type == RTM_IFINFO2) { struct if_msghdr2 *m = (void *)p; *rein = m->ifm_data.ifi_ibytes; *raus = m->ifm_data.ifi_obytes; *tempo = m->ifm_data.ifi_baudrate; ok = true; break; } p += h->ifm_msglen; } free(b); return ok; }
void platten_zaehler(uint64_t *le, uint64_t *sc) { *le = *sc = 0; io_iterator_t it; if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &it) != KERN_SUCCESS) return; io_service_t s; while ((s = IOIteratorNext(it))) { CFDictionaryRef d = IORegistryEntryCreateCFProperty(s, CFSTR("Statistics"), 0, 0); if (d) { int64_t v; CFNumberRef x; if ((x = CFDictionaryGetValue(d, CFSTR("Bytes (Read)"))) && CFNumberGetValue(x, kCFNumberSInt64Type, &v)) *le += v; if ((x = CFDictionaryGetValue(d, CFSTR("Bytes (Write)"))) && CFNumberGetValue(x, kCFNumberSInt64Type, &v)) *sc += v; CFRelease(d); } IOObjectRelease(s); } IOObjectRelease(it); }
