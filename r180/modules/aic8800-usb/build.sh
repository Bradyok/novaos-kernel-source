#!/usr/bin/env bash
# Build the AIC8800 USB Wi-Fi modules (aic8800-usb-pin.env) out of tree against a kernel build directory:
#   build.sh KDIR OUTDIR ARCH CROSS_COMPILE
# It fetches the pinned source (AICSemi's Linux SDK as Radxa packages it for Debian), exports its sources without the
# firmware, makes their line endings LF, applies Radxa's series (debian/patches/series) in order and then the patches
# beside this script in name order, checks the firmware root, the device ids and the forced DPD calibration the build
# relies on, names the fdrv module aic8800_usb_fdrv, builds with the build directory mapped away (-ffile-prefix-map)
# and copies the modules AIC8800_USB_MODULES names to OUTDIR.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ "$#" -eq 4 ] || { echo "usage: $0 KDIR OUTDIR ARCH CROSS_COMPILE" >&2; exit 2; }
KDIR="$1"; OUT="$2"; ARCH="$3"; CROSS="$4"
. "$HERE/aic8800-usb-pin.env"
[ -f "$KDIR/Module.symvers" ] || { echo "FATAL: $KDIR has no Module.symvers -- build the kernel first" >&2; exit 1; }
for sym in CONFIG_CFG80211 CONFIG_USB; do
    grep -Eq "^${sym}=(y|m)$" "$KDIR/.config" || { echo "FATAL: $KDIR/.config lacks ${sym}=y|m (aic8800-usb needs it)" >&2; exit 1; }
done
SRC="${NOVA_AIC8800_USB_SRC:-$(dirname "$KDIR")/aic8800-usb-src}"
if [ ! -d "$SRC/.git" ]; then
    git init -q "$SRC"
    git -C "$SRC" remote add origin "$AIC8800_USB_REPO"
fi
if [ "$(git -C "$SRC" rev-parse -q --verify 'HEAD^{commit}' 2>/dev/null || :)" != "$AIC8800_USB_COMMIT" ]; then
    ok=0
    for try in 1 2 3; do
        if git -C "$SRC" -c http.version=HTTP/1.1 fetch -q --depth 1 origin "$AIC8800_USB_COMMIT"; then ok=1; break; fi
        echo "aic8800-usb: fetch try $try failed; retrying" >&2; sleep $((try * 10))
    done
    [ "$ok" = 1 ] || { echo "FATAL: could not fetch $AIC8800_USB_REPO $AIC8800_USB_COMMIT" >&2; exit 1; }
    git -C "$SRC" checkout -q -f --detach FETCH_HEAD
fi
[ "$(git -C "$SRC" rev-parse HEAD)" = "$AIC8800_USB_COMMIT" ] || { echo "FATAL: $SRC is not at $AIC8800_USB_COMMIT" >&2; exit 1; }
[ -z "$(git -C "$SRC" status --porcelain)" ] || { echo "FATAL: $SRC has local changes; it must stay the pinned tree" >&2; exit 1; }

W="${NOVA_AIC8800_USB_WORK:-$(dirname "$KDIR")/aic8800-usb-build-$(basename "$KDIR")}"
rm -rf "$W"; mkdir -p "$W"
git -C "$SRC" archive HEAD -- src debian/patches ':!src/USB/driver_fw/fw' ':!src/SDIO/driver_fw/fw' ':!src/PCIE/driver_fw/fw' \
    | tar -x -C "$W"
find "$W/src" "$W/debian/patches" -type f \
     \( -name '*.c' -o -name '*.h' -o -name Makefile -o -name Kconfig -o -name '*.mk' -o -name '*.patch' \) \
     -exec sed -i 's/\r$//' {} +
n=0
while IFS= read -r p; do
    case "$p" in ''|'#'*) continue;; esac
    patch -d "$W" -p1 -s -N --no-backup-if-mismatch < "$W/debian/patches/$p" \
        || { echo "FATAL: debian/patches/$p does not apply at $AIC8800_USB_COMMIT" >&2; exit 1; }
    n=$((n + 1))
done < "$W/debian/patches/series"
for p in "$HERE"/*.patch; do
    [ -e "$p" ] || continue
    patch -d "$W" -p1 -s -N --no-backup-if-mismatch < "$p" \
        || { echo "FATAL: $(basename "$p") does not apply after the series" >&2; exit 1; }
    n=$((n + 1))
done
B="$W/$AIC8800_USB_SUBDIR"
grep -q "aic_default_fw_path = \"$AIC8800_USB_FW_PATH\"" "$B/aic_load_fw/aicbluetooth.c" \
    || { echo "FATAL: aic_load_fw's firmware root is not $AIC8800_USB_FW_PATH; re-check the series" >&2; exit 1; }
grep -q 'USB_PRODUCT_ID_AIC8800DE, 0xff, 0xff, 0xff' "$B/aic8800_fdrv/aicwf_usb.c" \
    || { echo "FATAL: aic8800_fdrv has no a69c:88de entry; re-check the series" >&2; exit 1; }
grep -q 'USB_VENDOR_ID_AIC_V2, USB_PRODUCT_ID_AIC8800FC_CUS6, 0xff, 0xff, 0xff' "$B/aic8800_fdrv/aicwf_usb.c" \
    || { echo "FATAL: aic8800_fdrv has no 368b:88e5 entry; re-check the patches beside build.sh (the 368b customer ids)" >&2; exit 1; }
grep -Eq '^CONFIG_FORCE_DPD_CALIB = y' "$B/aic8800_fdrv/Makefile" \
    || { echo "FATAL: aic8800_fdrv no longer forces DPD calibration; it would write into the firmware directory" >&2; exit 1; }
grep -q '^MODULE_NAME = aic8800_fdrv$' "$B/aic8800_fdrv/Makefile" \
    || { echo "FATAL: aic8800_fdrv's Makefile no longer sets MODULE_NAME; re-check build.sh" >&2; exit 1; }
sed -i 's/^MODULE_NAME = aic8800_fdrv$/MODULE_NAME = aic8800_usb_fdrv/' "$B/aic8800_fdrv/Makefile"
grep -q '^MODULE_NAME = aic8800_usb_fdrv$' "$B/aic8800_fdrv/Makefile" || { echo "FATAL: rename failed" >&2; exit 1; }
make -C "$KDIR" M="$B" ARCH="$ARCH" CROSS_COMPILE="$CROSS" \
     KCFLAGS="${KCFLAGS:-} -ffile-prefix-map=$W/= -Wno-missing-prototypes -Wno-missing-declarations" \
     -j"${NOVA_JOBS:-$(nproc)}" modules
mkdir -p "$OUT"
for m in $AIC8800_USB_MODULES; do
    ko="$(find "$B" -name "$m.ko" -print -quit)"
    [ -n "$ko" ] || { echo "FATAL: $m.ko was not built" >&2; exit 1; }
    cp "$ko" "$OUT/"
done
echo "aic8800-usb $AIC8800_USB_COMMIT ($n patches): $(cd "$OUT" && ls aic_load_fw.ko aic8800_usb_fdrv.ko | tr '\n' ' ')"
