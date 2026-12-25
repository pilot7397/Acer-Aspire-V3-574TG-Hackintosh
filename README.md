# Acer Aspire V3-574TG Hackintosh (macOS Sonoma)

OpenCore EFI for the Acer Aspire V3-574TG, with the **keyboard and I2C trackpad both working while the BIOS trackpad mode is set to Advanced**.

> **Read this first**
> - This is one person's setup, not a universal EFI. Back up your own EFI before trying it.
> - The laptop it was built on has had its **lid, screen, touchscreen and webcam removed**, so nothing that depends on them has been tested.
> - The serial numbers are placeholders and `HfsPlus.efi` is not included. You must sort out both before booting (see [Setup](#setup)).

> **Vibecode disclaimer**
> This EFI was made with heavy use of AI (Claude), including the trackpad and keyboard fix, the config changes and this README. Everything marked "Working" was tried on the real laptop, but the explanations of *why* things broke are partly educated guesses. Check things yourself, and use it at your own risk.

## Hardware

| Part | Details |
|---|---|
| Model | Acer Aspire V3-574TG |
| CPU | Intel Core i7-5500U (Broadwell) |
| Graphics | Intel HD Graphics 5500, plus an NVIDIA GPU that is turned off in macOS |
| Memory | 8 GB |
| Storage | Samsung 860 EVO M.2 1 TB (upgrade) |
| Wi-Fi / Bluetooth | **Intel Wireless 8260 (upgrade, replaces the original Qualcomm card)** |
| Ethernet | Realtek RTL8168H/8111H |
| Audio | Realtek ALC255, `layout-id` 13 |
| Trackpad | Elan `ELAN0501`, I2C address `0x15` |

### The Wi-Fi card is not the original one

The laptop came with a Qualcomm card. It was swapped for an Intel Wireless 8260. The Wi-Fi and Bluetooth kexts in this EFI (`AirportItlwm`, `IntelBluetoothFirmware`, `IntelBTPatcher`) are for **Intel cards only** and will not drive the original Qualcomm card.

## Software

| | |
|---|---|
| macOS | Sonoma 14.8.9 |
| OpenCore | 1.0.8 |
| SMBIOS | `MacBookPro12,1` |
| Root patches | OpenCore Legacy Patcher 2.5.1 (Intel Broadwell) |

## What works

| Feature | Status |
|---|---|
| Keyboard | Working |
| Trackpad (BIOS: Advanced) | Working, polling mode |
| Intel graphics acceleration | Working, needs OCLP root patches |
| HDMI | Working, tested at 1920x1080 120 Hz |
| Wi-Fi and Bluetooth (Intel 8260) | Working |
| Ethernet | Working |
| Built-in speakers | Working |
| USB ports | Working |
| Battery status | Working |
| CPU power management | Working |
| Sleep / wake | **Not working**, crashes |
| NVIDIA graphics | **Not supported**, turned off with an SSDT |
| Microphone | Input appears in macOS, not confirmed working |
| Built-in screen, brightness, touchscreen, webcam | **Untested**, hardware removed |

macOS may still try to sleep when idle. To stop that:

```bash
sudo pmset -a sleep 0
```

## The keyboard and trackpad fix

With the BIOS trackpad mode on **Basic**, the trackpad runs over PS/2. On **Advanced**, the firmware hides the PS/2 trackpad and exposes an I2C one instead. In macOS, that stopped both the trackpad and the keyboard from working. Three things were needed:

1. **Keyboard:** the `ps2kbdonly=1` boot argument makes VoodooPS2 handle only the keyboard. Without it, the keyboard died in Advanced mode.
2. **Trackpad polling:** the trackpad's interrupt did not seem to reach the driver. `SSDT-TPDE.aml` gives macOS a version of the trackpad's `_CRS` without the interrupt, so VoodooI2C polls instead. It relies on the `TPDE _CRS to XCRS rename` patch in `config.plist`. Other operating systems still get the original `_CRS`. Readable source: [`Source/SSDT-TPDE.dsl`](Source/SSDT-TPDE.dsl).
3. **The right driver:** `VoodooI2CHID` works. `VoodooI2CELAN` attaches, but rejects the trackpad's reports (`Invalid report (1)`), so it is **disabled**. Leave it that way.

`-vi2c-force-polling` does not help here, because VoodooI2C only applies it to GPIO interrupts and this trackpad uses an APIC one.

With this config, the trackpad will not work in macOS if the BIOS is set to Basic.

## Setup

1. **BIOS:** press F2 at startup, set the trackpad to **Advanced**, and turn Secure Boot off.
2. **Copy the EFI:** put `EFI/OC` on your EFI partition. For a USB installer, also add `EFI/BOOT/BOOTx64.efi` from the [OpenCore 1.0.8 release](https://github.com/acidanthera/OpenCorePkg/releases).
3. **Add `HfsPlus.efi`:** download it from [OcBinaryData](https://github.com/acidanthera/OcBinaryData/tree/master/Drivers) and put it in `EFI/OC/Drivers`.
4. **Generate your own SMBIOS:** use [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) with `MacBookPro12,1`, then replace these values under `PlatformInfo > Generic`: `SystemSerialNumber`, `MLB`, `SystemUUID` and `ROM`. Never use someone else's.
5. **Install macOS**, then run [OpenCore Legacy Patcher](https://github.com/dortania/OpenCore-Legacy-Patcher) and apply its **root patches** for graphics acceleration. Do not let it build or install its own OpenCore over this one.

### Good to know

- **macOS updates** can remove the root patches. Turn off automatic updates, and re-apply the patches after a manual one.
- **Reduced security:** SIP is partly disabled (`csr-active-config` `030A0000`), because the root patches need it.
- **Windows and Linux** will not show up in the OpenCore menu by default. `ScanPolicy` is limited to macOS drives, so add your own entries under `Misc > Entries`.
- **Verbose boot** is on. Remove `-v` from `boot-args` for the normal Apple logo.
- **macOS versions:** the Wi-Fi kexts are only set up for Monterey and Sonoma 14.4 or later. Only Sonoma 14.8.9 has been tested.

## Credits

- [Acidanthera](https://github.com/acidanthera) for OpenCore, Lilu, WhateverGreen, AppleALC, VirtualSMC, VoodooPS2 and more
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C) and its contributors
- [OpenIntelWireless](https://github.com/OpenIntelWireless) for the Intel Wi-Fi and Bluetooth drivers
- [Dortania](https://github.com/dortania) for the guides and OpenCore Legacy Patcher
- [USBToolBox](https://github.com/USBToolBox) for USB mapping
- Mieze for the Realtek RTL8111 driver

Kexts and drivers belong to their authors and keep their own licences.
