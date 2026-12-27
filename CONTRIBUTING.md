# Contributing a configuration

**A baseline is enough.** Leave firmware settings alone and measure the card in its current state. Use the [report form](https://github.com/Aporis3674/RX580-ReBAR/issues/new?template=compatibility.yml) even if the driver failed to load.

1. Follow the [quick guide](README.md#report-your-rx-580-setup) or [راهنمای فارسی](README.fa.md). Paste the reviewed output into **System report** once. Add any missing board revision, BIOS, GPU model, OS or driver details if known. Select physical VRAM separately.
2. If the summary lacks a measurement, try the [Windows](README.md#windows) or [Linux](README.md#linux) instructions. Keep the boot method and the measurement from the same boot.
3. For an existing experiment, distinguish capability detection, a successful firmware write, OS allocation, and tested workloads. If recovery was required, describe it.
4. Redact usernames, serial numbers, full instance paths and unrelated log entries. Never post credentials or disk recovery keys.

## Evidence levels

| Level | Minimum evidence |
| --- | --- |
| Baseline | Original GPU memory range and configuration |
| Probe | Firmware identified a candidate layout without writing |
| OS confirmed | GPU range after boot and a working driver |
| Workload tested | OS confirmation plus named workloads, duration, observed errors and repeat runs |

A new result should link to its issue from the matrix. Keep separate rows when the same board has different outcomes with other firmware or GPU capacities. Do not infer universal compatibility from one PCI ID.

## Code changes

- Keep inspection tools read-only. Add synthetic fixtures with no personal data.
- Run `python -m unittest discover -s tests -v` and `pwsh -NoProfile -File tests/Test-Resources.ps1` from the repository root.
- For firmware work, follow the [isolated build guide](experimental/h110/README.md). Cover conflicts, rejected writes and rollback before any hardware trial. Document the provenance of host windows. Do not repurpose the H110 addresses.
- Include test results in your PR. Keep binaries, live activation markers and raw logs out of commits.
