#!/bin/bash
# check-bt.sh - read-only check of the Intel Bluetooth setup on macOS Tahoe.
# Shows loaded kext versions, boot-args, NVRAM flags and the Bluetooth controller state. Changes nothing.

ok()   { printf "  \033[32mOK\033[0m   %s\n" "$1"; }
bad()  { printf "  \033[31mFAIL\033[0m %s\n" "$1"; }
info() { printf "  ..   %s\n" "$1"; }

echo "macOS: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
echo
echo "Kexts:"
want() {   # bundle-id expected-version
  local line ver
  line=$(kmutil showloaded --list-only 2>/dev/null | grep -F " $1 (" | head -1)
  ver=$(echo "$line" | sed -nE 's/.*\(([^)]+)\).*/\1/p')
  if [ -z "$ver" ]; then bad "$1 not loaded (want $2)"
  elif [ "$ver" = "$2" ]; then ok "$1 $ver"
  else bad "$1 $ver (want $2)"; fi
}
want as.vit9696.Lilu 1.7.2
want com.zxystd.IntelBluetoothFirmware 2.5.3
want com.zxystd.IntelBTPatcher 2.5.3
want as.acidanthera.BlueToolFixup 2.7.6
kmutil showloaded --list-only 2>/dev/null | grep -q "IntelBTUnified" && bad "IntelBTUnified is ALSO loaded - remove it"

echo
echo "boot-args:"
BA=$(sysctl -n kern.bootargs)
case " $BA " in *" -btlfxallowanyaddr "*) ok "-btlfxallowanyaddr";; *) bad "-btlfxallowanyaddr missing";; esac
case " $BA " in *" -kgpble "*) bad "-kgpble present (it hung the boot on the tested machine)";; esac
case " $BA " in *" -btlfxoff "*) bad "-btlfxoff present (disables BlueToolFixup)";; esac
if kmutil showloaded --list-only 2>/dev/null | grep -q HybridPM; then
  case " $BA " in *" -hpmusboff "*) ok "-hpmusboff (HybridPM present)";; *) bad "HybridPM loaded without -hpmusboff";; esac
fi

echo
echo "Firmware:"
FW=$(ioreg -l -w0 | grep -o '"fw_name" = "[^"]*"' | head -1 | cut -d'"' -f4)
[ -n "$FW" ] && info "firmware file: $FW" || bad "no firmware loaded (IntelBluetoothFirmware not attached?)"

echo
echo "Bluetooth controller:"
SP=$(system_profiler SPBluetoothDataType 2>/dev/null)
ADDR=$(echo "$SP" | awk -F': ' '/Address:/{print $2; exit}')
STATE=$(echo "$SP" | awk -F': ' '/State:/{print $2; exit}')
FWV=$(echo "$SP" | awk -F': ' '/Firmware Version:/{print $2; exit}')
[ -n "$ADDR" ] && [ "$ADDR" != "NULL" ] && ok "address $ADDR" || bad "address $ADDR (NULL = controller not initialized)"
[ "$STATE" = "On" ] && ok "state On" || info "state $STATE (switch it on in System Settings > Bluetooth)"
[ "$FWV" != "v0 c0" ] && ok "firmware version $FWV" || bad "firmware version v0 c0 (transport not up)"
