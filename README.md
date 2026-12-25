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

## The keyboard and trackpad fix

With the BIOS trackpad mode on **Basic**, the trackpad runs over PS/2. On **Advanced**, the firmware hides the PS/2 trackpad and exposes an I2C one instead. In macOS, that stopped both the trackpad and the keyboard from working. Three things were needed:

1. **Keyboard:** the `ps2kbdonly=1` boot argument makes VoodooPS2 handle only the keyboard. Without it, the keyboard died in Advanced mode.
2. **Trackpad polling:** the trackpad's interrupt did not seem to reach the driver. `SSDT-TPDE.aml` gives macOS a version of the trackpad's `_CRS` without the interrupt, so VoodooI2C polls instead. It relies on the `TPDE _CRS to XCRS rename` patch in `config.plist`. Other operating systems still get the original `_CRS`. Readable source: [`Source/SSDT-TPDE.dsl`](Source/SSDT-TPDE.dsl).
3. **The right driver:** `VoodooI2CHID` works. `VoodooI2CELAN` attaches, but rejects the trackpad's reports (`Invalid report (1)`), so it is **disabled**. Leave it that way.

`-vi2c-force-polling` does not help here, because VoodooI2C only applies it to GPIO interrupts and this trackpad uses an APIC one.

**Dual booting:** the trackpad and keyboard also work in Windows 10 and Ubuntu on the same laptop with the BIOS on Advanced, so there is no need to switch modes between systems.

With this config, the trackpad will not work in macOS if the BIOS is set to Basic.

## Setup

### How this laptop got to Sonoma

It first ran **macOS Monterey 12.7.6 with a separate EFI**, which is not in this repo. It then switched to a different EFI for the upgrade to **Sonoma 14.8.9**, which was done with the help of **[OpenCore Legacy Patcher](https://github.com/dortania/OpenCore-Legacy-Patcher) (OCLP)**. The EFI in this repo is the current one, with later fixes added.

| Route | Status |
|---|---|
| Upgrade from Monterey to Sonoma with OCLP | The route used here |
| Clean install of Sonoma with this EFI | **Untested** |

The trackpad and keyboard fix was added after the upgrade, so it has only been tested on Sonoma. Keep a **USB keyboard and mouse** nearby whichever route you take.

> These steps come from this config and standard OpenCore practice. Nobody has followed them from start to finish yet, so if something is wrong, please open an issue.

### 1. Before you start

- Back up your files **and** your current EFI partition.
- Have a USB stick you can boot from if something goes wrong.
- Use Ethernet if you can. If you still have the original Qualcomm Wi-Fi card, you will need it.

### 2. Prepare the EFI

1. Download this repo (**Code > Download ZIP**) and unzip it.
2. Download `HfsPlus.efi` from [OcBinaryData](https://github.com/acidanthera/OcBinaryData/tree/master/Drivers) and put it in `EFI/OC/Drivers`.
3. Open `EFI/OC/config.plist` in a plist editor such as [ProperTree](https://github.com/corpnewt/ProperTree) and fill in `PlatformInfo > Generic`:

   | Key | Value |
   |---|---|
   | `SystemSerialNumber` | Your serial |
   | `MLB` | Your board serial |
   | `SystemUUID` | Your UUID |
   | `ROM` | Your Ethernet MAC address, without the colons |

   **Upgrading?** Copy these from your current EFI so your Apple account keeps seeing the same Mac. **Starting fresh?** Generate them with [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) for `MacBookPro12,1`. Never use someone else's.
4. If you dual boot, add your own entries under `Misc > Entries`. Windows and Linux do not show up by default.

### 3. BIOS settings

Press **F2** at the Acer logo:

- **Trackpad mode:** Advanced
- **Secure Boot:** Disabled (some Acers only allow this after you set a supervisor password)
- **Boot mode:** UEFI
- **F12 Boot Menu:** Enabled

### 4. Test the EFI from a USB stick

Do this before touching the EFI on your internal drive.

1. Format a USB stick as FAT32 with a GUID partition map.
2. Copy the `EFI` folder to it.
3. Add `EFI/BOOT/BOOTx64.efi` from the [OpenCore 1.0.8 release](https://github.com/acidanthera/OpenCorePkg/releases) (it is in the `X64` folder).
4. Restart, press **F12**, and pick the USB stick.

If macOS starts from it, copy `EFI/OC` to your internal EFI partition, replacing the old `OC` folder. **Leave the `Microsoft`, `ubuntu` and other folders alone**, or those systems may stop booting.

### 5a. Upgrade from Monterey with OCLP (the route used here)

1. Start Monterey with this EFI and check that you can get online.
2. Download [OpenCore Legacy Patcher](https://github.com/dortania/OpenCore-Legacy-Patcher/releases) and open it.
3. If you applied root patches in Monterey, choose **Post-Install Root Patch** and revert them first.
4. Choose **Create macOS Installer** and download **Sonoma**.
5. Open the downloaded **Install macOS Sonoma** app from your Applications folder and follow the steps. An upgrade keeps your files, but have a backup anyway.
6. The laptop restarts several times. If the OpenCore menu appears, pick the **macOS Installer** entry until it is gone, then your normal macOS drive.
7. Carry on with [step 6](#6-after-installing).

**Do not use OCLP's "Build and Install OpenCore"** on this laptop. It is meant for real Macs and would replace this EFI.

### 5b. Clean install (untested)

1. On a Mac, download the full Sonoma installer (OCLP can do this too) and plug in a USB stick of at least 16 GB.
2. Create the installer. **This erases the stick**, so replace `MyUSB` with the right name:

   ```bash
   sudo "/Applications/Install macOS Sonoma.app/Contents/Resources/createinstallmedia" --volume /Volumes/MyUSB
   ```

3. Mount the stick's EFI partition and copy your prepared `EFI` folder there, including `BOOTx64.efi` from step 4.
4. Start from the stick with **F12** and choose the installer.
5. In Disk Utility, format **only the partition or drive meant for macOS** as APFS. Erasing the whole drive also removes Windows and Linux.
6. After installing, copy `EFI/OC` to the internal EFI partition.

Use the full installer. The small online recovery stick is FAT32, which this config's `ScanPolicy` hides from the menu. Setting `ScanPolicy` to `0` shows everything.

### 6. After installing

1. Graphics will be slow and glitchy at first. That is expected, because Sonoma dropped support for this GPU.
2. Open [OpenCore Legacy Patcher](https://github.com/dortania/OpenCore-Legacy-Patcher/releases), choose **Post-Install Root Patch**, and restart.
3. Check the trackpad, keyboard, Wi-Fi and sound.
4. Stop macOS from sleeping, because sleep crashes:

   ```bash
   sudo pmset -a sleep 0
   ```

5. Back up your working EFI.

### Troubleshooting

| Problem | Try this |
|---|---|
| Trackpad does not work | Check that the BIOS trackpad mode is **Advanced** and `VoodooI2CELAN` is still disabled |
| Keyboard does not work in Advanced | Check that `ps2kbdonly=1` is in `boot-args` |
| Graphics slow after a macOS update | Apply the OCLP root patches again |
| No Wi-Fi | Check that you have an Intel card, not the original Qualcomm one |
| macOS will not start | Verbose boot is on, so take a photo of the last lines on screen and start from your backup EFI |

### Good to know

- **macOS updates** can remove the root patches. Turn off automatic updates, and re-apply the patches after a manual one.
- **Reduced security:** SIP is partly disabled (`csr-active-config` `030A0000`), because the root patches need it.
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
