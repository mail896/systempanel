#pragma once
#include <stdint.h>
#include <stdbool.h>
// Messwerte fuer Apple Silicon ohne Administratorrechte: SMC, IOReport, NVMe-SMART
typedef struct { double cpuTemp, gpuTemp, ssdTemp, gehaeuseTemp, systemWatt, luefter[2], luefterMax[2]; int luefterZahl; } SmcWerte;
typedef struct { bool ok; double cpuWatt, gpuWatt, aneWatt, pMHz, eMHz, gpuMHz, pMax, eMax, gpuMax; } EnergieWerte;
typedef struct { bool ok; int temp, verbraucht; double geschrieben; } SmartWerte;
bool smc_start(void);
int smc_liste(char (*namen)[5], double *werte, int max);
bool smc_lies(const char *key, double *wert);
bool energie_start(void);
EnergieWerte energie_lies(void);
SmartWerte smart_fuer(const char *bsd);            // SSD hinter einem Volume, z. B. "disk3s1s1"
int cpu_ticks(uint64_t *belegt, uint64_t *gesamt, int max);  // je Kern, laufende Summen
void ram_lies(double *belegt, double *gesamt, double *ausgelagert, int *druck);
bool netz_zaehler(const char *geraet, uint64_t *rein, uint64_t *raus, uint64_t *tempo);
void platten_zaehler(uint64_t *gelesen, uint64_t *geschrieben);
