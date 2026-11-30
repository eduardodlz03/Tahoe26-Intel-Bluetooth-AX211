# Intel AX211 Bluetooth on macOS Tahoe 26.7.3 (Hackintosh)

Working Bluetooth for the **Intel AX211 / Killer AX1675i (USB `8087:0033`)** on **macOS Tahoe 26.7.3 (25G342)**
with OpenCore. It fixes the classic **"Transport layer initialization failed"** loop, where Bluetooth turns itself off a few
seconds after you switch it on.

> 🇧🇷 **Português:** veja a seção [em português](#português) mais abaixo.

Tested on: Acer Predator Triton 300 SE (PT316-51s), i7-12700H, macOS 26.7.3 (25G342), OpenCore, Lilu 1.7.2.

---

## TL;DR: the combo that works

| Kext | Version | Source |
|---|---|---|
| Lilu | 1.7.2 | [acidanthera/Lilu](https://github.com/acidanthera/Lilu/releases/tag/1.7.2) |
| **IntelBluetoothFirmware** | **2.5.3** (lshbluesky fork) | [lshbluesky/IntelBluetoothFirmware v2.5.3](https://github.com/lshbluesky/IntelBluetoothFirmware/releases/tag/v2.5.3) |
| **IntelBTPatcher** | **2.5.3** (same zip) | same as above |
| **BlueToolFixup** | **2.7.6 "Tahoe Hotfix"** | [kgp-macPro/AirportItlwm-Tahoe v2.1.0-beta.1](https://github.com/kgp-macPro/AirportItlwm-Tahoe/releases/tag/v2.1.0-beta.1) |

**boot-args** (add both):

```
-btlfxallowanyaddr -hpmusboff
```

`-hpmusboff` only matters if you use **HybridPM** (see [Notes](#notes)). Without HybridPM you can leave it out.

**Do NOT add `-kgpble`.** On this machine it hung the boot at a black screen right after the Apple logo.

### Downloads and checksums

Check the files before using them:

| File | SHA-256 |
|---|---|
| `IntelBluetooth-2.5.3-RELEASE.zip` | `8ae1cad6edf39f524bf5a106b88a2ddfd27744c12612f631b451d4017ff8b70b` |
| `BlueToolFixup-2.7.6-Tahoe-Hotfix.zip` | `fd8d56bca301cd58fcaf1da3f75b54b69e261b27b7faef546d125d1de69a88e8` |

```bash
shasum -a 256 IntelBluetooth-2.5.3-RELEASE.zip BlueToolFixup-2.7.6-Tahoe-Hotfix.zip
```

Loaded UUIDs on the working machine (`kextstat`):

```
as.acidanthera.BlueToolFixup       (2.7.6) BE8B2187-41AA-3EF6-963D-2C4CEBA49982
com.zxystd.IntelBluetoothFirmware  (2.5.3) 8A592930-1B4B-3F66-8CD9-42296DBBE924
com.zxystd.IntelBTPatcher          (2.5.3) 774BECF2-1E9A-3753-9A94-7C2925AC8E5C
```

## Install

> ⚠️ Test on a **USB stick EFI** first and keep your working EFI as a fallback.

1. From `IntelBluetooth-2.5.3-RELEASE.zip`, copy **`IntelBluetoothFirmware.kext`** and **`IntelBTPatcher.kext`** to
   `EFI/OC/Kexts/`, replacing the old ones. You don't need `IntelBluetoothInjector.kext` on Tahoe.
2. From `BlueToolFixup-2.7.6-Tahoe-Hotfix.zip`, copy **`BlueToolFixup.kext`** to `EFI/OC/Kexts/`, replacing the old one.
3. In `config.plist` → `Kernel → Add`, make sure all three are **enabled** and come **after Lilu**. The file names are the
   same as before, so if you already had these kexts you don't need OC Snapshot. Remove or disable any other Intel
   Bluetooth kext (for example `IntelBTUnified`), because loading both applies the patches twice.
4. In `NVRAM → Add → 7C436110-AB2A-4BBB-A880-FE41995C9F82 → boot-args`, add `-btlfxallowanyaddr` (and `-hpmusboff` if
   you use HybridPM).
5. Shut down and power on. A live file swap does not change the loaded kexts.
6. Run the checker:
   ```bash
   bash check-bt.sh
   ```

See [`config-snippet.plist`](config-snippet.plist) for the `Kernel → Add` entries.

## How to recognize this problem

Bluetooth shows **Off**, `Address: NULL`, `Firmware Version: v0 c0`, and switching it on fails after ~15 s.
The `bluetoothd` log shows this. You can capture it with
`sudo log stream --level debug --predicate 'process == "bluetoothd"'` while switching Bluetooth on:

```
[bm3_usb][GetProductAndVendorID] -- Found USB Device :  idVendor = 0x8087  idProduct = 0x0033
[bm3_usb][IOThreadFunc] -- USB -- Can't obtain vendorID and productID -- try again
[bm3_usb][IOThreadFunc] -- Error -- Still cannot find USB Bluetooth Controller after 15 seconds
Transport layer initialization failed
```

`bluetoothd` **does find** the Intel controller, but rejects it. The vendor check that BlueToolFixup should patch is not
patched, because on 26.7.3 the code moved. The 2.7.6 hotfix finds the new location, but it needs the **2.5.3**
IntelBluetoothFirmware/IntelBTPatcher builds. The hotfix's own checker (`CHECK_LOADED.py`) reports
`"selection": null` when the versions don't match.

## What did NOT work (so you don't waste time)

| Tried | Result |
|---|---|
| IntelBluetoothFirmware 2.4.0 + IntelBTPatcher 2.5.0 + BlueToolFixup 2.7.2 | Transport layer initialization failed |
| IntelBTUnified 1.1.0 (single kext, tested by its author on AX210) | Loads and picks the firmware, but the same failure on AX211 |
| BlueToolFixup 2.7.6 with the **old** 2.4.0 / 2.5.0 kexts | Same failure (the checker flags the wrong builds) |
| `-kgpble` (extra BLE patches meant for AirportItlwm R49) | **Boot hangs** on a black screen |
| Changing the webcam / fingerprint ports in the USB map | No effect. The `openGated: failed to open <webcam>` messages are just noise |

## Notes

- **HybridPM users:** HybridPM's USB-idle feature takes the Bluetooth firmware loader out of the power tree
  (`HybridPMStop = Yes` in the IORegistry) and puts the controller to sleep. Use `-hpmusboff`.
- **macOS updates:** the hotfix README warns that small *delta* OTA updates can fail while BlueToolFixup is active. If
  that happens, let Software Update offer the full installer. Check Bluetooth after every update.
- AirDrop / Continuity were **not** tested. This guide is about the Bluetooth controller itself (pairing, audio, HID).

## Credits

All the real work is by the kext authors:
[OpenIntelWireless](https://github.com/OpenIntelWireless/IntelBluetoothFirmware) and the
[lshbluesky fork](https://github.com/lshbluesky/IntelBluetoothFirmware),
[acidanthera](https://github.com/acidanthera) (Lilu, BrcmPatchRAM/BlueToolFixup) and
[kgp-macPro](https://github.com/kgp-macPro/AirportItlwm-Tahoe) (BlueToolFixup Tahoe hotfix).
This repo only documents a working combination and the diagnosis. It does not redistribute their binaries.

---

## Português

Bluetooth funcionando no **Intel AX211 / Killer AX1675i (`8087:0033`)** no **macOS Tahoe 26.7.3 (25G342)**. A solução
resolve o erro **"Transport layer initialization failed"**, em que o Bluetooth desliga sozinho segundos depois de ligar.

**A combinação que funciona:**
- **IntelBluetoothFirmware 2.5.3** e **IntelBTPatcher 2.5.3**, do fork
  [lshbluesky](https://github.com/lshbluesky/IntelBluetoothFirmware/releases/tag/v2.5.3);
- **BlueToolFixup 2.7.6 "Tahoe Hotfix"**, de
  [kgp-macPro](https://github.com/kgp-macPro/AirportItlwm-Tahoe/releases/tag/v2.1.0-beta.1);
- **Lilu 1.7.2**.

**boot-args:**
- acrescente **`-btlfxallowanyaddr`**;
- acrescente **`-hpmusboff`** só se você usa o HybridPM;
- **não use `-kgpble`**, porque ele travou o boot.

**Instalação:**
1. Teste antes num **pendrive**.
2. Copie os 3 kexts para `EFI/OC/Kexts` e substitua os antigos.
3. Confira se estão ativos e depois do Lilu.
4. Desative outros kexts de Bluetooth Intel, como o IntelBTUnified.
5. Acrescente os boot-args.
6. Desligue e ligue.
7. Rode `bash check-bt.sh` para conferir.

**Como saber se é o seu caso:** o `bluetoothd` mostra `Can't obtain vendorID and productID` e, depois de 15 s,
`Transport layer initialization failed`. Ele encontra o `8087:0033`, mas o rejeita, porque o patch do BlueToolFixup não
pega no 26.7.3. O hotfix 2.7.6 corrige isso, mas **só junto com as versões 2.5.3**.

Os checksums SHA-256 dos arquivos estão na tabela em inglês, acima.
