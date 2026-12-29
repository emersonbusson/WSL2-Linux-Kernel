#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Author: Emerson Busson
# Email: emersonbusson@gmail.com
# GitHub: https://github.com/emersonbusson
# LinkedIn: https://www.linkedin.com/in/emersonbusson
# Source: https://github.com/emersonbusson/WSL2-Linux-Kernel
# File: .github/scripts/check-drivers.sh

set -euo pipefail
export ARCH=${1:?specify x86_64 or arm64}
case "$ARCH" in
    x86_64) config=arch/x86/configs/config-wsl; export CROSS_COMPILE= ;;
    arm64)  config=arch/arm64/configs/config-wsl-arm64; export CROSS_COMPILE=aarch64-linux-gnu- ;;
    *) echo "Unsupported architecture $ARCH" >&2; exit 2 ;;
esac

jobs=${JOBS:-$(nproc)}
out=$(mktemp -d "${TMPDIR:-/tmp}/wsl-drivers.XXXXXXXX")
trap 'rm -rf -- "$out"' EXIT
export KBUILD_OUTPUT="$out"

cp "$config" "$out/.config"
make -s olddefconfig
make -s kernelrelease
for opt in HYPERV_NET=y HYPERV_VMBUS=y DXGKRNL=y BLK_DEV_UBLK=m ZRAM_WRITEBACK=y; do
  grep -Fx "CONFIG_$opt" "$out/.config"
done
targets=(drivers/hv/ drivers/net/hyperv/ drivers/block/ublk_drv.o drivers/block/zram/)
objects=(hv/channel hv/ring_buffer hv/vmbus_drv hv/dxgkrnl/dxgvmbus
         net/hyperv/netvsc net/hyperv/netvsc_drv net/hyperv/rndis_filter
         block/ublk_drv block/zram/zram_drv)
if [[ "$ARCH" == x86_64 ]]; then
  grep -Fx CONFIG_BLK_DEV_RAMSHARED=m "$out/.config"
  targets+=(drivers/block/ramshared/ drivers/uio/uio_hv_generic.o)
  objects+=(block/ramshared/ramshared uio/uio_hv_generic)
fi
make -j"$jobs" W=1 "${targets[@]}"
for obj in "${objects[@]}"; do test -s "$out/drivers/$obj.o"; done

# Build the suite inside the modular driver.
scripts/config --file "$out/.config" -e KUNIT -m HYPERV_NET -e HYPERV_NET_KUNIT_TEST
make -s olddefconfig
grep -Fx CONFIG_HYPERV_NET=m "$out/.config"
grep -Fx CONFIG_HYPERV_NET_KUNIT_TEST=y "$out/.config"
make -j"$jobs" W=1 drivers/net/hyperv/
"${CROSS_COMPILE}nm" "$out/drivers/net/hyperv/hv_netvsc.o" | grep -w rndis_request_suite

# The suite must disappear with its parent driver.
scripts/config --file "$out/.config" -d HYPERV_NET -e HYPERV_NET_KUNIT_TEST
make -s olddefconfig
if grep -Eq '^CONFIG_HYPERV_NET(_KUNIT_TEST)?=' "$out/.config"; then
  echo 'RNDIS tests or driver enabled in the negative control' >&2
  exit 1
fi
