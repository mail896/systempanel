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
