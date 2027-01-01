#!/bin/sh
# Liest Mainboard, Lüfter und Laufwerke aus /sys, ohne root. Ausgabe: name=wert je Zeile.
# board.sh werte | laufwerke | programme-cpu | programme-gpu
export LC_ALL=C
lies() { cat "$1" 2>/dev/null; }
# Temperatur einer Platte in Tausendstel Grad: NVMe direkt, SATA mit dem Kernelmodul drivetemp
platte_temp() { for t in /sys/block/"$1"/device/hwmon*/temp1_input /sys/block/"$1"/device/hwmon/hwmon*/temp1_input /sys/block/"$1"/device/device/hwmon/hwmon*/temp1_input; do [ -r "$t" ] && { lies "$t"; return; }; done; }
# Physische Platte zu einem Gerät, auch hinter LUKS und LVM
platte_zu() { lsblk -nrso NAME,TYPE "$1" 2>/dev/null | awk '$2 == "disk" { print $1; exit }'; }

# Die drei Programme mit der höchsten Last: Anteil in Prozent, Tabulator, Name
drei() { awk -F'\t' '{ s[$2] += $1 } END { for (n in s) if (s[n] >= 0.1) printf "%.1f\t%s\n", s[n], n }' | sort -rn | head -n 3; }
if [ "$1" = programme-cpu ]; then   # zweite Runde von top, die erste zählt seit dem Start
  HOME=/ XDG_CONFIG_HOME=/ top -b -n 2 -d 1 -w 512 | awk -v k="$(nproc)" '/^top - /{ r++ } r == 2 && $1 ~ /^[0-9]+$/ && $9 > 0 && $12 != "top" { n = $12; for (i = 13; i <= NF; i++) n = n " " $i; printf "%.3f\t%s\n", $9 / k, n }' | drei; exit 0
fi
if [ "$1" = programme-gpu ]; then
  nvidia-smi pmon -c 1 -s u 2>/dev/null | awk '$1 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ { printf "%s\t%s\n", $4, $NF }' | drei; exit 0
fi

# Alle Sensoren des Kernels, für den Bereich "Übertakten": Chip, Name, Art, Rohwert
if [ "$1" = oc ]; then
  for h in /sys/class/hwmon/hwmon*; do n=$(lies "$h/name"); [ -n "$n" ] || continue
    for e in "$h"/*_input "$h"/power*_average; do [ -r "$e" ] || continue; w=$(lies "$e"); [ -n "$w" ] || continue; b=${e##*/}; b=${b%_*}; s=$(lies "$h/${b}_label"); printf 's=%s\t%s\t%s\t%s\n' "$n" "${s:-$b}" "${b%%[0-9]*}" "$w"; done
  done
  echo "bremse=$(lies /sys/devices/system/cpu/cpu0/thermal_throttle/package_throttle_count)"; echo "ram=$(lies /run/systempanel/ram)"
  echo "nv=$(nvidia-smi --query-gpu=power.limit,power.max_limit,clocks_throttle_reasons.active,temperature.memory --format=csv,noheader,nounits 2>/dev/null | head -n 1)"; exit 0
fi
# Intel-Grafik: Name, Takt und Ruhezeit (daraus ergibt sich die Auslastung)
if [ "$1" = intel ]; then
  for g in /sys/class/drm/card*; do [ -r "$g/gt_max_freq_mhz" ] || continue
    echo "name=$(lspci -mm -s "$(basename "$(readlink -f "$g/device")")" 2>/dev/null | awk -F'"' '{ print $6 }')"; echo "treiber=$(basename "$(readlink -f "$g/device/driver")")"
    echo "takt=$(lies "$g/gt_act_freq_mhz")"; echo "max=$(lies "$g/gt_max_freq_mhz")"; echo "rc6=$(lies "$g/gt/gt0/rc6_residency_ms")"; read -r u _ < /proc/uptime; echo "zeit=$u"; break
  done; exit 0
fi
if [ "$1" = laufwerke ]; then
  df -l -B1 --output=source,fstype,size,avail,target 2>/dev/null | awk 'NR > 1' | while read -r quelle art gesamt frei ziel; do
    case $quelle in /dev/*) ;; *) continue ;; esac
    case $art in squashfs|iso9660|udf|erofs) continue ;; esac
    case $ziel in /boot|/boot/*|/efi|/snap/*|/var/lib/docker/*|/var/snap/*) continue ;; esac
    printf '%s\t%s\t%s\t%s\n' "$quelle" "$gesamt" "$frei" "$ziel"
  done | awk -F'\t' '!da[$1]++' | head -n 4 | while IFS="$(printf '\t')" read -r quelle gesamt frei ziel; do
    name=$(lsblk -ndo LABEL "$quelle" 2>/dev/null | head -n 1)
    [ -n "$name" ] || { [ "$ziel" = / ] && name=System || name=${ziel##*/}; }
    printf 'laufwerk=%s\t%s\t%s\t%s\t%s\n' "$name" "$gesamt" "$frei" "$(platte_temp "$(platte_zu "$quelle")")" "$ziel"
  done
  exit 0
fi

hersteller=$(lies /sys/class/dmi/id/board_vendor); modell=$(lies /sys/class/dmi/id/board_name)
echo "board=${hersteller%% *} $modell"
ssd=$(platte_temp "$(platte_zu "$(df --output=source / 2>/dev/null | tail -n 1)")")   # Systemplatte, sonst die erste NVMe
[ -n "$ssd" ] || for n in /sys/block/nvme*; do ssd=$(platte_temp "${n##*/}"); [ -n "$ssd" ] && break; done
echo "ssd=$ssd"
echo "watt=$(lies /run/systempanel/watt)"
for b in /sys/class/power_supply/BAT*; do [ "$(lies "$b/present")" = 1 ] || continue   # Ladung in mAh oder mWh, je nach Hersteller
  a=charge; i=current; [ -r "$b/charge_full" ] || { a=energy; i=power; }
  t=''; for h in "$b"/hwmon*/temp1_input; do [ -r "$h" ] && t=$(lies "$h"); done; [ -n "$t" ] || { t=$(lies "$b/temp"); [ -n "$t" ] && t=$((t * 100)); }
  echo "akku=$(lies "$b/status")|$(lies "$b/${a}_now")|$(lies "$b/${a}_full")|$(lies "$b/${a}_full_design")|$(lies "$b/${i}_now")|$(lies "$b/voltage_now")|$(lies "$b/cycle_count")|$t|$a"; break
done
for s in /sys/devices/platform/applesmc.*; do [ -r "$s/fan1_input" ] || continue; l1=$(lies "$s/fan1_input"); l2=$(lies "$s/fan2_input"); [ "${l2:-0}" -gt "${l1:-0}" ] && l1=$l2; echo "luefter_cpu=$l1"; done   # Apple-Notebooks

# Sensorchip des Mainboards: der erste bekannte mit Lüftereingängen
for h in /sys/class/hwmon/hwmon*; do
  case $(lies "$h/name") in it8*|nct6*|nct7*|f71*|f8*|w83*|asusec|asus_ec*|dell_smm|thinkpad|hp) ;; *) continue ;; esac
  set -- "$h"/fan*_input; [ -r "$1" ] || continue
  cpu=''; andere=''
  for f in "$@"; do
    wert=$(lies "$f"); [ -n "$wert" ] || continue
    schild=$(lies "${f%_input}_label" | tr '[:upper:]' '[:lower:]')
    case $schild in *cpu*) [ -n "$cpu" ] || { cpu=$wert; continue; } ;; esac
    [ -z "$schild" ] && [ "${f##*/}" = fan1_input ] && { cpu=$wert; continue; }
    if [ -z "$andere" ] || [ "$andere" = 0 ]; then andere=$wert; fi
  done
  echo "luefter_cpu=$cpu"; echo "luefter_gehaeuse=$andere"
  batterie=''; wandler=''; platine=''
  for f in "$h"/in*_label; do [ "$(lies "$f" | tr '[:upper:]' '[:lower:]')" = vbat ] && batterie=$(lies "${f%_label}_input"); done
  if [ "$modell" = "H510M H" ]; then   # Gigabyte: die Eingänge haben keine Namen, unter Last gemessen
    wandler=$(lies "$h/temp5_input"); platine="$(lies "$h/temp1_input") $(lies "$h/temp2_input") $(lies "$h/temp6_input")"; [ -n "$batterie" ] || batterie=$(lies "$h/in8_input")
  else
    for f in "$h"/temp*_label; do
      wert=$(lies "${f%_label}_input"); [ -n "$wert" ] || continue; [ "$wert" -gt 0 ] && [ "$wert" -lt 125000 ] || continue
      case $(lies "$f" | tr '[:upper:]' '[:lower:]') in *vrm*) wandler=$wert ;; systin|motherboard|system|*chipset*) platine="$platine $wert" ;; esac
    done
  fi
  echo "wandler=$wandler"; echo "platine=$platine"; echo "batterie=$batterie"
  break
done
