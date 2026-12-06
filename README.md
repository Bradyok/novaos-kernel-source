# NovaOS kernel source

The Linux kernel source of NovaOS releases, published under the GNU General Public License, version 2.

Each release is a tag here with a GitHub Release attached:

| Release | Kernel | Boards | Complete source |
|---|---|---|---|
| [r180](https://github.com/Bradyok/novaos-kernel-source/releases/tag/r180) | Linux 6.12.120 (Rockchip 6.12 BSP + kernel.org 6.12 stable), 33 patches | RK3399: DHO800 / DHO900, MHO900 | `linux-6.12.120-novaos-r180.tar.xz` |
| [r136](https://github.com/Bradyok/novaos-kernel-source/releases/tag/r136) (also r137's kernel) | Linux 6.12.115 (Rockchip 6.12 BSP + kernel.org 6.12 stable), 32 patches | RK3399: DHO800 / DHO900, MHO900 | `linux-6.12.115-novaos-r136.tar.xz` |
| [r119](https://github.com/Bradyok/novaos-kernel-source/releases/tag/r119) | Linux 6.12.114 (Rockchip 6.12 BSP + kernel.org 6.12 stable), 32 patches | RK3399: DHO800 / DHO900, MHO900 | `linux-6.12.114-novaos-r119.tar.xz` |
| [r96](https://github.com/Bradyok/novaos-kernel-source/releases/tag/r96) | Linux 6.12.114 (Rockchip 6.12 BSP + kernel.org 6.12 stable), 30 patches | RK3399: DHO800 / DHO900, MHO900 | `linux-6.12.114-novaos-r96.tar.xz` |

## The downloads

**The complete source tree** (`linux-<version>-novaos-<release>.tar.xz`) is what to download. It holds:

- `linux/`: the kernel, with every patch, board device tree and built-in firmware applied;
- `novaos-<release>.config`: its configuration;
- `xdma/` and `rtw89/`: the out-of-tree drivers the release builds, as built;
- `build.sh`: builds the kernel image, the device tree blobs and every module from the archive alone, with no
  network, and fails if either of the two modules below is missing;
- `README.txt`: the written offer.

**The patch set** (`linux-rk3399-scope-<release>.tar.xz`, also readable here under `<release>/`) is the same
release as our changes only: the patches in the order they apply, the configuration, the device trees and the
build scripts, and (from r136) `install/`, which puts a kernel you built into the release's boot image. Its
`linux/build.sh` downloads the base tree, [Bradyok/linux-rockchip](https://github.com/Bradyok/linux-rockchip) at the
commit `linux/BASE.env` names (tagged there for every release that uses it), and applies them.

Every release is checked before it is published. A build from either archive alone matches the release's own
kernel image, device trees and modules byte for byte. The complete tree is also built in a fresh directory with
every network tool disabled.

## The base tree: linux-rockchip

The releases in this README whose kernel is the Rockchip 6.12 BSP are built on
[Bradyok/linux-rockchip](https://github.com/Bradyok/linux-rockchip). That tree is Rockchip's `develop-6.12` kernel (github.com/rockchip-linux/kernel) with kernel.org's 6.12 longterm releases
merged in as they come out. This section is that repository's front page: its own tree holds the kernel only.

Rockchip's public branch stays on the 6.12 point release it was based on, and kernel.org ships a new 6.12 release
about once a week. The base tree carries them: the newest "Merge v6.12.N" commit at the top of its `main` names the
release it is on today. No release number is written here, because it would be out of date within a week.

### How it is made

- `main` is Rockchip's branch plus one merge commit per kernel.org release (`git merge --no-ff` of kernel.org's
  release tag). Rockchip's work is never rebased or re-applied.
- When Rockchip's branch moves, its new head is merged in first, the same way.
- A merge that conflicts is resolved by hand, and the merge commit's message says, for every conflicted file, which
  side was kept and why. The rule: where Rockchip rewrote the code, Rockchip's version stays, and the stable fix is
  carried over only if it fixes code Rockchip still has. Where Rockchip merely lags, stable wins.
- Sometimes a stable fix does not fit Rockchip's code and is left out. The merge message names each one. So this
  tree does not hold every stable fix.
- When a stable release changes an interface that only Rockchip's drivers use, those drivers are adapted in the
  merge commit and listed in its message under "Adapted to build".
- `main` is never force-pushed.

### What is checked before a merge is published

- The merged tree states the release it merged (`SUBLEVEL` in the `Makefile`).
- The kernel is built for nine of our boards across three chips (RK3566, RK3328, RK3128), each with its own device
  tree, configuration and patches. If one fails, nothing is published.
- That is a build check: it compiles and links, and boots nothing. A merge is not boot-tested before it is pushed.

### How to check these claims yourself

    git clone https://github.com/Bradyok/linux-rockchip && cd linux-rockchip
    make kernelversion                      # the release main is on
    git remote add rk https://github.com/rockchip-linux/kernel
    git fetch rk develop-6.12
    git show rk/develop-6.12:Makefile | head -4
                                            # the release Rockchip's branch is on
    git log --first-parent --oneline rk/develop-6.12..main
                                            # one line per merge, plus three small build fixes (below)
    git log --first-parent --no-merges --oneline rk/develop-6.12..main
                                            # everything on main that is not a merge
    git show -s <a merge commit>            # its conflict notes

The second parent of each "Merge v6.12.N" commit is the kernel.org tag's own commit. Compare it with
`git ls-remote https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git 'v6.12.N^{}'`.

### What is on main besides Rockchip and stable

Three small commits of ours, made right after the first merge, which let Rockchip-only code build on the newer
stable release: two in the bcmdhd Wi-Fi driver, one in the Rockchip DRM fbdev code. Nothing else. No product patches
and no board files of ours are on `main`.

### What it is not

- Not a mainline kernel. It is Rockchip's vendor tree. For mainline Rockchip support use kernel.org.
- Not a newer kernel than 6.12. It follows the 6.12 longterm line only.
- Not Rockchip's work, and not endorsed by Rockchip. Not a Rockchip SDK release.
- Not a promise that a given board boots. Board support depends on the device trees in Rockchip's tree.
- Not a complete product kernel. The patches our products add on top are the releases published in this repository,
  with the written offer below. Tags named `novaos-rN` in the base tree mark the base commit of each published
  release.

Every file of the base tree keeps its own license notice (the kernel's `COPYING` and `LICENSES/`), and a merge
resolution is under the license of the file it touches.

## The boot loaders

The source of the boot loaders NovaOS builds for the same scopes (mainline U-Boot with our patches, and
Trusted Firmware-A) is in [Bradyok/novaos-boot-source](https://github.com/Bradyok/novaos-boot-source).

## Building

On a Linux host with make, bc, flex, bison, the OpenSSL headers and an `aarch64-linux-gnu-` cross compiler:

    tar -xJf linux-6.12.120-novaos-r180.tar.xz
    sh linux-6.12.120-novaos-r180/build.sh /path/to/workdir

`BUILDING.txt` in the archive names the toolchain that gives byte-identical output.

### What the build makes, and where

The build is out of tree: nothing is written into the unpacked `linux/`. In the work directory:

| What | Where |
|---|---|
| The kernel image | `kbuild-6.12-dho900/arch/arm64/boot/Image` |
| The device tree blobs | `kbuild-6.12-dho900/arch/arm64/boot/dts/rockchip/rk3399-rigol-dho900.dtb`, `rk3399-rigol-mho900.dtb` |
| Every module, installed (r136: 380) | `modroot/lib/modules/<kernel release>/` (`6.12.115+` for r136), the out-of-tree drivers in its `updates/` |

Two of the modules carry the scope's acquisition data, and both must stay modules:

- `kernel/drivers/pci/controller/pcierockchiphost.ko`: the RK3399 PCIe host (`CONFIG_PCIE_ROCKCHIP_HOST=m`). Its
  sources are `pcie-rockchip-host.c` and `pcie-rockchip.c`, which kbuild links into one module named
  `pcierockchiphost`, so no build makes a `pcie-rockchip-host.ko`. The host trains the PCIe link once, when it
  probes, and the link to the acquisition FPGA trains only after the FPGA has booted its acquisition image. Built
  into the kernel (Rockchip's `rockchip_linux_defconfig` has it `=y`), it probes at boot, before the FPGA is up,
  and the link fails. Build with the release's own `.config`.
- `updates/xdma.ko`: Xilinx's XDMA driver with our patch, built by the same `build.sh`.

NovaOS loads `pcierockchiphost`, and then `xdma` with `poll_mode=1`, by name once the FPGA has booted, from its
own FPGA service, which is not part of this source. Its `/etc/modprobe.d/nova-dho900.conf` blacklists both, so
udev does not load either one early by its alias. On another root file system with udev, blacklist both the same way.

## License and credit

The Linux kernel is licensed under GPL-2.0. Our patches to it are under the license of the files they change. Our
board device trees are dual-licensed `GPL-2.0+ OR MIT`.

Copyright (C) 2026 Olympian LED, Inc. for the patches and the files they create. Keep these notices when you
redistribute them.

## Written offer

For three years from the date you received a NovaOS release, Olympian LED, Inc. will give anyone a copy of that
release's kernel source on a physical medium for no more than the cost of making and sending it. Write to
Olympian LED, Inc., brady@aioscilloscope.com, naming the release.
