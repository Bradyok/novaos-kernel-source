NovaOS r180 -- Linux kernel source
==================================================

Copyright (C) 2026 Olympian LED, Inc.

Linux and the other programs below are free software under their own licenses (GPL-2.0, LGPL and
others: each package names its own); our changes to them are under the same license as the file they
change.

This directory is the complete corresponding source of the Linux kernel 6.12.120+ of NovaOS r180 and its kernel modules:

  linux/    the Linux kernel 6.12.120+: the public base (BASE.env), our 33 patches in series order,
            the complete .config, the board device trees, and build.sh, which rebuilds the Image, the
            device trees and the modules from exactly these.
  modules/  the out-of-tree kernel modules: Xilinx's XDMA driver at its public commit with our patch,
            the rtw89 USB Wi-Fi driver at its public commit, and the AIC8800 USB Wi-Fi driver at its
            public commit with our patch; build.sh builds them against linux/'s output.
  install/  INSTALLING.txt, and the script that puts a kernel, device tree or initramfs you built
            into the release's boot images (tools/boot/rk_bootimg.py).

WRITTEN OFFER. For three years from the date you received this release, Olympian LED, Inc. will give anyone
a copy of this source on a physical medium for no more than the cost of making and sending it.
Write to Olympian LED, Inc., brady@aioscilloscope.com, naming the release (r180).

NovaOS's own programs are not copyleft and are not part of this source.
