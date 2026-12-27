<p align="center">
  <img src="assets/rx580-header.svg" width="294" alt="Dual-fan Radeon RX 580 graphics card"><br>
  <img src="assets/rx580-wordmark.png" width="460" alt="RX 580 — Resizable BAR">
</p>
<p align="center">
  <img alt="Status: experimental" src="https://img.shields.io/badge/ReBAR-experimental-E44736?style=flat-square">
  <img alt="GPU: Radeon RX 580" src="https://img.shields.io/badge/GPU-RX%20580-B31B26?style=flat-square">
  <img alt="Diagnostic: Windows x64" src="https://img.shields.io/badge/OS-Windows%20x64-2271B3?style=flat-square">
  <a href="https://github.com/Aporis3674/RX580-ReBAR/issues"><img alt="Open reports" src="https://img.shields.io/github/issues/Aporis3674/RX580-ReBAR?style=flat-square&label=reports&color=208864"></a>
</p>
<p align="center"><strong>English</strong> · <a href="README.fa.md" lang="fa">فارسی</a></p>

## [Report your RX 580 setup](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml)

**Even a 256 MiB result helps.** Use your current settings. No BIOS changes, USB boot or EFI files needed.

### Windows · double-click to open a draft

1. [Download the ZIP](https://github.com/Aporis3674/RX580-ReBAR/archive/refs/heads/main.zip) and extract the **whole folder**. Keep `tools` next to the BAT file.
2. Double-click [Open-GitHub-Report.bat](Open-GitHub-Report.bat). Sign in to GitHub if prompted. The link includes the title, system summary and driver-reported VRAM when available.
3. Check the details, select **Outcome** and submit only when ready. Pick **Baseline only** if you just checked the current setup.

Opening the draft sends the hardware details to GitHub in the URL, which may remain in browser history. The BAT never submits an issue. It uses PowerShell execution policy Bypass for this process only. Review the [launcher](tools/Open-GitHubReport.ps1) and [report code](tools/Report-RadeonBar.ps1) before running.

### Manual option · review locally first

Open a terminal in the extracted folder containing `tools`. Run **one** command for your OS. It prints a local summary and sends nothing.

**Windows · 64-bit PowerShell**

```powershell
.\tools\Report-RadeonBar.ps1
```

**Linux · Python 3**

```sh
python3 tools/measure_linux.py --report
```

Review the output. [Open the report form](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml), put your board and GPU model in the title, paste the summary into **System report**, select physical VRAM and outcome, then submit.

Issues are public. Remove personal details, serial numbers and device paths. If scripts are blocked, [check manually](#windows) and type what you know. Use **Unknown** for missing details. BAR size alone cannot tell you the card’s VRAM.

---

<p align="center"><strong>Which motherboards can give a Radeon RX 580 access to a full-size BAR?</strong></p>
<p align="center">
  <a href="#compatibility">Compatibility</a> ·
  <a href="#check-your-card">Check your card</a> ·
  <a href="https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml">Report a system</a> ·
  <a href="experimental/h110/README.md">Build &amp; test</a> ·
  <a href="CONTRIBUTING.md">Contribute</a>
</p>

We’re building a public compatibility map for RX 580 owners. Our goal is to make Resizable BAR work across as many motherboard, firmware and driver combinations as possible. A report from a machine that stays at **256 MiB** is just as useful as a successful boot.

**First confirmed result** — Windows assigned an **8 GiB** BAR to an 8 GiB RX 580 on an ASUS H110-PLUS. The driver started without a device error. We have one tested configuration so far.

> [!WARNING]
> The inspection tools are read-only. The experimental H110 firmware can write PCI registers and uses addresses specific to one machine. Reusing them on another PC could cause a black screen, a boot failure or a resource conflict. No universal EFI installer is available here.

## Start here

| Your goal | Where to start |
| --- | --- |
| Measure an existing setup | [Windows](#windows) · [Linux](#linux) |
| Look for room for a larger BAR | [Windows address planner](#windows-address-planner) |
| Compare your board with the reference PC | [Firmware, driver and results](reports/asus-h110-plus.md) |
| Reproduce the USB build without booting it | [Build and simulator guide](experimental/h110/README.md) |
| Add a motherboard | [Evidence checklist](CONTRIBUTING.md) · [Report form](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml) |

## Compatibility

| Motherboard | BIOS | GPU | Driver | Baseline | Confirmed in Windows |
| --- | --- | --- | --- | ---: | --- |
| [ASUS H110-PLUS](reports/asus-h110-plus.md) | 4210 | RX 580 8 GiB | 31.0.21927.6001 | 256 MiB | 512 MiB and 8192 MiB |

**What counts as confirmed?** The operating system must show the expected memory range after boot and the graphics driver must load. A successful firmware probe alone only tells us that a candidate layout was found. Game stability and performance are tracked separately.

Resizable BAR changes how much video memory the CPU can address through the PCIe window at once. It does not add VRAM. A larger window by itself does not establish an FPS improvement.

## Check your card

### Windows

1. Download the [source ZIP](https://github.com/Aporis3674/RX580-ReBAR/archive/refs/heads/main.zip) and extract it.
2. Review [Measure-RadeonBar.ps1](tools/Measure-RadeonBar.ps1) and [ResourceList.ps1](tools/ResourceList.ps1). Keep them together. Open a 64-bit PowerShell terminal in the extracted project folder.
3. Run the command below. It reads local device information and sends nothing over the network.

```powershell
.\tools\Measure-RadeonBar.ps1
```

Example from the tested system

```text
Adapter              Status LargestMemoryRangeMiB
-------              ------ ---------------------
Radeon RX 580 Series OK                      8192
```

| Largest range | How to interpret it |
| ---: | --- |
| 256 MiB | Matches the baseline on our reference system. |
| 512–4096 MiB | A larger aperture. Compare it with the physical VRAM on your card. |
| 8192 MiB | Matches the full capacity of an 8 GiB card. |

The script currently recognizes PCI ID `1002:67DF`, which is shared by several Polaris cards. It reports the largest assigned PCI memory range as a proxy for BAR0. It cannot verify the exact GPU model, driver optimizations or game performance.

**If scripts are blocked**, leave the security policy in place. Open Device Manager → Display adapters → your Radeon → Properties → Resources. Record the largest memory range for the GPU itself. Its size in bytes is the end address minus the start address plus one. The parent PCI bridge can include additional ranges.

### Windows address planner

Run the [read-only planner](tools/Find-RadeonBar.ps1) from the project root in 64-bit PowerShell. Choose the target yourself. Use `4096` for a 4 GiB card, `8192` for 8 GiB or `512` for a smaller trial. The PCI ID alone cannot establish VRAM capacity or supported resize codes.

```powershell
.\tools\Find-RadeonBar.ps1 -TargetMiB 8192
```

The planner follows a single healthy matching adapter through one PCI bridge to an ACPI root. It reads translated Windows resources and looks above 4 GiB for the first size-aligned gap within one root range. It keeps existing allocations, RAM and reserved ranges occupied and requires room for an adjacent 2 MiB companion. See [the search logic](tools/AddressPlan.ps1), [fixtures](tests/Test-Planner.ps1) and [Windows descriptor format](https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/wdm/ns-wdm-_cm_partial_resource_descriptor).

- **Candidate only** means the gap fits the observed Windows map. Never program these addresses into EFI. This snapshot cannot confirm firmware reservations, PCI translation, bridge forwarding, BAR capabilities or the next boot's layout.
- **Requested size already met or exceeded** means the largest observed GPU range is already large enough.
- If no gap fits or the layout is unsupported, report the error. There is no fallback address. The planner does not change the USB profile or any PCI settings.

### Linux

From the project root, run this with Python 3 and a mounted [PCI sysfs](https://docs.kernel.org/PCI/sysfs-pci.html).

```sh
python3 tools/measure_linux.py
```

The [Linux reader](tools/measure_linux.py) uses the first row of the PCI resource file for BAR0 and reports the bound driver for each matching display adapter. A zero or hidden address produces an error. This reader has synthetic test coverage only. Linux hardware reports are welcome.

## Add your result

[**Open a compatibility report →**](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml)

Start with your current configuration. No firmware changes are needed to contribute. Include your motherboard revision, BIOS version, GPU model and VRAM, driver, observed range and any errors. Reports from 4 GiB cards and other chipsets are especially useful.

For performance comparisons, use the same scene, resolution, quality settings, frame cap and VSync setting. Warm up first, then run each configuration at least three times. Report the individual runs and median FPS. Include 1% lows if available. Remove usernames, serial numbers and device instance paths from screenshots.

## Development

- [x] Verify a boot with BAR0 moved from below 4 GiB to an 8 GiB window on H110-PLUS.
- [x] Provide a read-only Windows measurement tool.
- [x] Rebuild the [automatic USB profile](experimental/h110/) from source and verify its SHA-256 against the tested binary.
- [x] Test Windows resource decoding and Linux sysfs parsing with synthetic data.
- [x] Suggest a candidate address from a live Windows resource map without writing hardware.
- [ ] Collect independent results on additional boards and both VRAM capacities.
- [ ] Build a simulator test case from each distinct resource layout.
- [ ] Validate a portable address-selection method against host bridge windows and reserved ranges before enabling writes.

The [automatic USB source](experimental/h110/src/h110.c), [Windows switch](experimental/h110/ReBAR.bat) and [32 simulated checks](experimental/h110/tests/profile.c) live here. The switch is tied to the exact reference EFI hash. A freshly staged package starts with writes disabled. See [verification runs](https://github.com/Aporis3674/RX580-ReBAR/actions/workflows/verify.yml) and the [earlier one-shot experiment](https://github.com/eduhd2412/ReBarLab/pull/1).

## Credits

Thanks to [eduhd2412/ReBarLab](https://github.com/eduhd2412/ReBarLab) for the UEFI project behind the first test and [xCuri0/ReBarUEFI](https://github.com/xCuri0/ReBarUEFI) for earlier work on Resizable BAR on older systems.

Independent community project. AMD and Radeon are trademarks of their respective owners.
