<p align="center">
  <img src="assets/rx580.png" width="300" alt="Dual-fan Radeon RX 580 graphics card">
</p>
<p align="center">
  <img src="assets/resizable-bar.png" width="860" alt="RX 580 — Resizable BAR">
</p>
<p align="center">
  <img alt="Status: experimental" src="https://img.shields.io/badge/status-experimental-E44736?style=flat-square">
  <img alt="GPU: Radeon RX 580" src="https://img.shields.io/badge/Radeon-RX%20580-B31B26?style=flat-square">
  <img alt="Diagnostic: Windows x64" src="https://img.shields.io/badge/diagnostic-Windows%20x64-2271B3?style=flat-square">
  <a href="https://github.com/Aporis3674/RX580-ReBAR/issues"><img alt="Open reports" src="https://img.shields.io/github/issues/Aporis3674/RX580-ReBAR?style=flat-square&label=open%20reports&color=208864"></a>
</p>

<h1 align="center">RX580-ReBAR</h1>
<p align="center"><strong>Which motherboards can give a Radeon RX 580 access to a full-size BAR?</strong></p>
<p align="center">
  <a href="#compatibility">Compatibility</a> ·
  <a href="#check-your-card">Check your card</a> ·
  <a href="https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml">Report a system</a> ·
  <a href="#development">Development</a>
</p>

We’re building a public compatibility map for RX 580 owners. Our goal is to make Resizable BAR work across as many motherboard, firmware and driver combinations as possible. A report from a machine that stays at **256 MiB** is just as useful as a successful boot.

**First confirmed result** — Windows assigned an **8 GiB** BAR to an 8 GiB RX 580 on an ASUS H110-PLUS. The driver started without a device error. We have one tested configuration so far.

> [!WARNING]
> The tool in this repository only reads Windows resource assignments. The experimental firmware linked below uses addresses specific to one machine. Reusing them on another PC could cause a black screen, a boot failure or a resource conflict. No universal EFI installer is available here.

## Compatibility

| Motherboard | BIOS | GPU | Driver | Baseline | Confirmed in Windows |
| --- | --- | --- | --- | ---: | --- |
| [ASUS H110-PLUS](reports/asus-h110-plus.md) | 4210 | RX 580 8 GiB | 31.0.21927.6001 | 256 MiB | 512 MiB and 8192 MiB |

**What counts as confirmed?** The operating system must show the expected memory range after boot and the graphics driver must load. A successful firmware probe alone only tells us that a candidate layout was found. Game stability and performance are tracked separately.

Resizable BAR changes how much video memory the CPU can address through the PCIe window at once. It does not add VRAM. A larger window by itself does not establish an FPS improvement.

## Check your card

1. Download the [source ZIP](https://github.com/Aporis3674/RX580-ReBAR/archive/refs/heads/main.zip) and extract it.
2. Review [Measure-RadeonBar.ps1](tools/Measure-RadeonBar.ps1). Open a 64-bit PowerShell terminal in the extracted project folder.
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

## Add your result

[**Open a compatibility report →**](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml)

Start with your current configuration. No firmware changes are needed to contribute. Include your motherboard revision, BIOS version, GPU model and VRAM, driver, observed range and any errors. Reports from 4 GiB cards and other chipsets are especially useful.

For performance comparisons, use the same scene, resolution, quality settings, frame cap and VSync setting. Warm up first, then run each configuration at least three times. Report the individual runs and median FPS. Include 1% lows if available. Remove usernames, serial numbers and device instance paths from screenshots.

## Development

- [x] Verify a boot with BAR0 moved from below 4 GiB to an 8 GiB window on H110-PLUS.
- [x] Provide a read-only Windows measurement tool.
- [ ] Collect independent results on additional boards and both VRAM capacities.
- [ ] Build a simulator test case from each distinct resource layout.
- [ ] Validate a portable address-selection method against host bridge windows and reserved ranges before enabling writes.

The [reference implementation and simulator](https://github.com/Aporis3674/ReBarLab/tree/d4805f9eee061db1db96408fb6afdb1a1ba2025c/experimental-h110-8g) are preserved in a separate experimental branch. See [ReBarLab PR #1](https://github.com/eduhd2412/ReBarLab/pull/1) for the upstream discussion.

## Credits

Thanks to [eduhd2412/ReBarLab](https://github.com/eduhd2412/ReBarLab) for the UEFI project behind the first test and [xCuri0/ReBarUEFI](https://github.com/xCuri0/ReBarUEFI) for earlier work on Resizable BAR on older systems.

Independent community project. AMD and Radeon are trademarks of their respective owners.
