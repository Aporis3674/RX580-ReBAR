# H110-PLUS · USB Auto 1

**Hardware-specific reference build.** This is the automatic USB variant used in the [8 GiB report](../../reports/asus-h110-plus.md). It is derived from [ReBarLab 1.3](https://github.com/eduhd2412/ReBarLab) under the [MIT license](LICENSE). The earlier P8 trial used a one-shot marker. This version checks a persistent switch every time the firmware launches it.

> [!CAUTION]
> Only one PC has been tested. Even a matching PCI ID and motherboard name do not establish compatibility. The firmware does not measure physical VRAM or validate the motherboard model through SMBIOS. A different resource map could cause a black screen, a driver error or a failed boot. Keep a working Windows Boot Manager boot path. Do not copy this build to an internal EFI partition.

## Reproduce the build without booting it

Use Windows x64, 64-bit Python 3.10+ and the Windows x64 distribution of Zig 0.14.1. From this directory run

```powershell
python verify.py C:\path\to\zig.exe
```

The runner compiles the EFI application and a separate simulator in a temporary directory. Only the simulator runs. It checks 32 cases, including missing markers, Esc, unavailable input, occupied ports, address conflicts, rejected writes and rollback on a simulated return from Windows Boot Manager.

The expected SHA-256 of the hardware-tested EFI is

```text
0e97e87cfe41d5ec90608528b9abee96c86ebdf80997b3fabe6b7e2655779dd1
```

The verifier stops on a different hash. This protects the reference build from silent changes. A simulator pass cannot guarantee a successful hardware boot.

## Local bundle for the reference machine

```powershell
python verify.py C:\path\to\zig.exe --stage
```

After verification this creates a new local `build/H110-USB/` directory. It does not select, format or write a USB drive. Existing output is never overwritten. The bundle contains the EFI under `EFI/BOOT/`, a switch file named `RB8.OFF`, the Windows controller, this guide and the license.

For the original test rig, use a dedicated empty FAT32 USB and preserve the directory layout at its root. Keep the internal Windows boot entry intact. Choose the USB through the one-time UEFI boot menu. The application tries to start Windows Boot Manager on another volume. It assumes a single Windows installation.

| Control | Effect |
| --- | --- |
| `ReBAR.bat status` | Read the Windows GPU range and the USB switch |
| `ReBAR.bat on` | Rename the validated OFF marker to RB8.AUTO for future USB boots |
| `ReBAR.bat off` | Return the switch to OFF for future USB boots |
| Esc at the three-second prompt | Skip this boot only |

The controller requires exactly one removable FAT32 volume with the matching EFI hash. A missing or invalid marker skips PCI changes. The USB log `rebar.log` is replaced each boot. Copy it before restarting if you need evidence. The controller does not change BAR0 while Windows is running.

**Recovery:** If startup stalls, power off, unplug the USB and choose Windows Boot Manager on the next cold boot. Leave the USB disconnected until the cause is understood. No BIOS flash or internal boot entry is part of this procedure.

## Why this profile is isolated

The test system exposed an occupied MMIO range through RootBridgeIo. A separate Windows measurement identified the host window. The application uses a fixed destination inside that window and relies on Windows to redistribute idle port reservations. It checks the observed PCI topology, available ReBAR size, memory map, bridge and GOP framebuffer before attempting writes. It cannot prove a different host will route the same addresses.

For a new board, start with a [read-only report](../../CONTRIBUTING.md) and a simulated fixture. Do not relax the profile checks to force a match.
