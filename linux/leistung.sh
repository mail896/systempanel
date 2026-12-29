#!/bin/sh
# Prozessorverbrauch (RAPL, nur für root lesbar) alle 3 s als ganze Watt nach /run/systempanel/watt
R=/sys/class/powercap/intel-rapl:0; Z=/run/systempanel
M=$(cat $R/max_energy_range_uj); A=$(cat $R/energy_uj); read -r T _ </proc/uptime
while sleep 3; do
  B=$(cat $R/energy_uj); read -r U _ </proc/uptime
  awk -v a="$A" -v b="$B" -v m="$M" -v t="$T" -v u="$U" 'BEGIN { d = b - a; if (d < 0) d += m; printf "%.0f\n", d / 1e6 / (u - t) }' > $Z/neu && mv $Z/neu $Z/watt
  A=$B; T=$U
done
