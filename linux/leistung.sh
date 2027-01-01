#!/bin/sh
# Prozessorverbrauch (RAPL, nur für root lesbar) alle 3 s als ganze Watt nach /run/systempanel/watt
R=/sys/class/powercap/intel-rapl:0; Z=/run/systempanel
dmidecode -t 17 2>/dev/null | awk -F': *' '/Configured Memory Speed: [0-9]/ { split($2, a, " "); if (a[1] + 0 > t) t = a[1] } /Configured Voltage: [0-9]/ { split($2, a, " "); v = a[1] } END { if (t) print t, v }' > $Z/ram   # Takt und Spannung des Arbeitsspeichers
[ -r $R/energy_uj ] || exit 0
M=$(cat $R/max_energy_range_uj); A=$(cat $R/energy_uj); read -r T _ </proc/uptime
while sleep 3; do
  B=$(cat $R/energy_uj); read -r U _ </proc/uptime
  awk -v a="$A" -v b="$B" -v m="$M" -v t="$T" -v u="$U" 'BEGIN { d = b - a; if (d < 0) d += m; printf "%.0f\n", d / 1e6 / (u - t) }' > $Z/neu && mv $Z/neu $Z/watt
  A=$B; T=$U
done
