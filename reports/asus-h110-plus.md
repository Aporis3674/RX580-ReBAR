# ASUS H110-PLUS · RX 580 8 GiB

[Back to the compatibility table](../README.md#compatibility)

| Component | Observed configuration |
| --- | --- |
| Board | ASUS H110-PLUS, BIOS 4210 |
| Boot | UEFI, GPT, Above 4G Decoding on, CSM off |
| Graphics | Radeon RX 580 Series, 8 GiB, PCI ID 1002:67DF |
| Driver | 31.0.21927.6001 |
| Method | Experimental ReBarLab USB profiles for this machine |

## What worked

Firmware initially placed BAR0 below 4 GiB even with Above 4G Decoding enabled. The original probe stopped there. A board-specific relocation moved BAR0 and its adjacent 2 MiB range together and adjusted the parent bridge.

| Boot | Largest GPU memory range in Windows | Driver |
| --- | ---: | --- |
| Baseline | 256 MiB | OK |
| One-shot 512 MiB test | 512 MiB | OK |
| One-shot 8 GiB test | 8192 MiB | OK |
| Subsequent probe-only boot | 256 MiB | OK |
| Automatic USB profile | 8192 MiB | OK |

The 8 GiB run reported ReBAR control code 13. Windows assigned 8192 MiB to the GPU's main range and another 2 MiB to its companion range. The bridge covered 8194 MiB in total. The driver reported device error code 0.

## What remains open

The automatic USB build reapplies the setting at boot. It has not been validated on another PC. A controlled gaming comparison, graphics API checks and sleep/resume testing are still needed. The initial Forza Horizon 5 observations were excluded because the FPS cap and VSync were not controlled across runs.

[Experimental source and test notes](https://github.com/eduhd2412/ReBarLab/pull/1)
