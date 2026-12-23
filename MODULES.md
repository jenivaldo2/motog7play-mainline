# Kernel modules (kernel 7.0.9-msm8953)

> Experimental. These modules were built for one exact kernel build:
> **7.0.9-msm8953** on the Motorola Moto G7 Play (channel). A module built
> for a different kernel build, configuration or architecture will generally
> refuse to load. Check before installing:
>
> ```bash
> uname -r
> modinfo -F vermagic <module>.ko
> ```
>
> The start of `vermagic` must match `uname -r`.

## Known issue: Wi-Fi on a fresh postmarketOS image

On a freshly installed postmarketOS image, Wi-Fi does not work out of the
box. Adding `wcn36xx.ko` (installed under
`/lib/modules/7.0.9-msm8953/updates/`) makes Wi-Fi work again.

<!-- TODO (Jenivaldo): confirm the root cause with
     zcat /proc/config.gz | grep CONFIG_WCN36XX
     If it shows "# CONFIG_WCN36XX is not set", the stock kernel was built
     without the driver and this module fills the gap. -->

## Module list

Installed in `/lib/modules/7.0.9-msm8953/updates/` (takes priority over
in-tree modules of the same name):

- `wcn36xx.ko` — Wi-Fi
- `novatek-nvt-ts.ko` — touchscreen
- `tas2560.ko` — audio amplifier
- `venus-core.ko`, `venus-dec.ko`, `venus-enc.ko` — video codec

Installed in `/lib/modules/7.0.9-msm8953/extra/`:

- `drv2624.ko` — haptics
- `panel-motorola-channel-569-djn.ko` — display panel
  (panel-specific: may not match every channel variant)

## Installing

```bash
./install-modules.sh ./modules   # folder containing the .ko files
```

The script checks the running kernel, validates each module's `vermagic`,
installs into `updates/` or `extra/`, runs `depmod -a` and loads `wcn36xx`.

Compiled `.ko` files are published on the GitHub Releases page with
`sha256` checksums, together with the corresponding GPL-2.0 source code
in `drivers/`. Back up your device first; kernel modules run with full
privileges.
