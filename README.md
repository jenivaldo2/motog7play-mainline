# Linux for Motorola Moto G7 Play (channel) — Mainline kernel

> **Status: work in progress.** This is a heavily modified and customized
> derivative, maintained by Jenivaldo as part of the Nura Ports Motorola
> project. It is **not** an official release of the original project or of
> postmarketOS.

## About this port

This repository contains a mainline Linux port for the Motorola Moto G7 Play
(codename **channel**), with a custom device tree (DTS) that differs
substantially from the base project.

- **Kernel version (pinned): 7.0.9** — not the latest postmarketOS kernel.
- The drivers and kernel modules (`.ko`) in this port were built specifically
  for kernel **7.0.9**. Modules built for a different kernel version will
  generally not load, so the kernel version is pinned in the build
  configuration. Do not let pmbootstrap silently switch to a newer kernel.

## Repository layout

```
.
├── dts/        Custom device tree sources for channel
├── drivers/    Driver source code (not only compiled .ko files)
├── configs/    Kernel 7.0.9 configuration (.config)
├── patches/    Patches applied on top of the base
├── pmaports/   postmarketOS packaging, pinning kernel 7.0.9
├── scripts/    (reserved)
├── *.sh        Build/install scripts (see below)
├── MODULES.md  Kernel modules and the Wi-Fi fix
├── LICENSES/   License texts (see "License" below)
└── CREDITS.md  Credits and upstream acknowledgements
```

## Hardware status

<!-- TODO (Jenivaldo): confirm/update this list before publishing.
     Based on the status reported on 2026-12-19. -->

Working:
- Wi-Fi
- Bluetooth
- Display and touchscreen
- Battery
- GPU (basic)

Partially working:
- Speaker / 3.5 mm (P2) connector
- Battery charging percentage

Not working yet:
- Full GPU drivers
- Modem / radio
- GPS

## Download

<!-- TODO (Jenivaldo): add the release link once the image is published. -->

The system image (`.img`, ~4 GB uncompressed) is **not** stored in this Git
repository. It is published as a compressed asset on the GitHub Releases
page, together with a `sha256` checksum so you can verify the download:

```bash
sha256sum -c <image-file>.img.xz.sha256
xz -d <image-file>.img.xz
```

> Flashing an experimental image can brick your device. Back up your data
> and proceed at your own risk.

## Building

```bash
./dependencies-install.sh   # build dependencies (postmarketOS/Alpine)
./download-kernel.sh        # pinned kernel v7.0.9-r0 (msm8953-mainline)
./compile.sh                # builds sdm632-motorola-channel.dtb
./install-modules.sh ./modules
```

`env.sh` sets `PROJECT_DIR`, `KERNEL_DIR` and `K` from the current folder.
The build pins kernel **7.0.9**, its `.config` (in `configs/`) and the
compiler version used, so the resulting modules match the shipped drivers
even if postmarketOS moves to a newer default kernel.

Known issue: Wi-Fi does not work on a fresh postmarketOS image until
`wcn36xx.ko` is installed — see [MODULES.md](MODULES.md).

## Credits

This project is based on **moto-g7-play-mainline by harbefas**:
https://github.com/harbefas/moto-g7-play-mainline

It has been heavily modified and customized by Jenivaldo, including a
different DTS and a pinned 7.0.9 kernel. See [CREDITS.md](CREDITS.md) for
the full list of upstream credits.

## License

Per-file SPDX headers apply, following the base project:

- Device tree sources: **BSD-3-Clause**
- Kernel drivers: **GPL-2.0-only**
- sxmo device profile: **AGPL-3.0-only**
- Battery script: **GPL-2.0-only**

See the [LICENSES](LICENSES/) folder. Original copyright and SPDX headers
must be preserved in every file.
