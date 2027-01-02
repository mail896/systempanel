# Drehzahl des schnellsten Lüfters der NVIDIA-Karte in U/min; gibt nichts aus, wenn Karte oder Treiber sie nicht liefern
from ctypes import CDLL, Structure, byref, c_uint, c_void_p, sizeof


class Drehzahl(Structure):
    _fields_ = [("version", c_uint), ("luefter", c_uint), ("wert", c_uint)]


try:
    n = CDLL("libnvidia-ml.so.1")
    karte, anzahl, werte = c_void_p(), c_uint(), []
    if n.nvmlInit_v2() == 0 and n.nvmlDeviceGetHandleByIndex_v2(0, byref(karte)) == 0 and n.nvmlDeviceGetNumFans(karte, byref(anzahl)) == 0:
        for i in range(min(anzahl.value, 8)):
            d = Drehzahl(sizeof(Drehzahl) | 1 << 24, i, 0)
            if n.nvmlDeviceGetFanSpeedRPM(karte, byref(d)) == 0:
                werte.append(d.wert)
        n.nvmlShutdown()
    if werte:
        print(max(werte))
except (OSError, AttributeError):
    pass
