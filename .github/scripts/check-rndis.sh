#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Author: Emerson Busson
# Email: emersonbusson@gmail.com
# GitHub: https://github.com/emersonbusson
# LinkedIn: https://www.linkedin.com/in/emersonbusson
# Source: https://github.com/emersonbusson/WSL2-Linux-Kernel
# File: .github/scripts/check-rndis.sh

set -euo pipefail
arch=${1:?specify x86_64 or arm64}
case "$arch" in
    x86_64) pages=4KB ;;
    arm64) pages=64KB ;;
    *) echo "Unsupported architecture $arch" >&2; exit 2 ;;
esac

out=$(mktemp -d "${TMPDIR:-/tmp}/wsl-kunit.XXXXXXXX")
trap 'rm -rf -- "$out"' EXIT

cat > "$out/rndis.config" <<'CONFIG'
CONFIG_KUNIT=y
CONFIG_NET=y
CONFIG_INET=y
CONFIG_NETDEVICES=y
CONFIG_PCI=y
CONFIG_HYPERV=y
CONFIG_HYPERV_VMBUS=y
CONFIG_HYPERV_NET=y
CONFIG_HYPERV_NET_KUNIT_TEST=y
CONFIG
options=()
if [[ "$arch" == arm64 ]]; then
  options+=(--cross_compile=aarch64-linux-gnu- --kconfig_add=CONFIG_ARM64_64K_PAGES=y)
else
  options+=(--kconfig_add=CONFIG_HYPERVISOR_GUEST=y)
fi
./tools/testing/kunit/kunit.py run --build_dir="$out/build" --arch="$arch" \
  --kunitconfig="$out/rndis.config" --jobs="${JOBS:-$(nproc)}" --timeout=180 \
  "${options[@]}" --json="$out/results.json" hv_netvsc_rndis
grep -Fx "CONFIG_PAGE_SIZE_${pages}=y" "$out/build/.config"
python3 - "$out/results.json" <<'PYTHON'
import json
import sys

with open(sys.argv[1]) as f:
    groups = json.load(f)["sub_groups"]
suites = [group for group in groups if group["name"] == "hv_netvsc_rndis"]
if len(suites) != 1:
    sys.exit("Expected one hv_netvsc_rndis suite")
cases = suites[0]["test_cases"]
required = {"rndis_request_layout_test", "rndis_request_lifetime_test",
            "rndis_request_vmalloc_test"}
if not required.issubset(case["name"] for case in cases):
    sys.exit("Missing RNDIS test case")
if any(case["status"] != "PASS" for case in cases):
    sys.exit("RNDIS test failed or skipped")
PYTHON
