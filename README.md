# WSL2 Linux kernel

When a WSL2 session stalls under memory pressure, the guest can still have
free memory distributed across small regions. This fork tests how Hyper-V
channels and network requests behave when large contiguous allocations fail.

This branch builds on [Microsoft's 6.18.68.2 source](https://github.com/microsoft/WSL2-Linux-Kernel/commit/973583ffa754d182305783311dfd0635c68f53a5).
Changes here are experimental. Each upstream submission has its own review
and test history.

## Areas of work

| Area | Code and discussion |
| --- | --- |
| VMBus | [Ring allocation and buffer ownership](drivers/hv/channel.c) · [WSL session startup](https://github.com/microsoft/WSL/issues/40795) · [Linux patch series](https://lists.openwall.net/linux-kernel/2026/11/24/3152) |
| NetVSC | [RNDIS requests](drivers/net/hyperv/rndis_filter.c) · [KUnit tests](drivers/net/hyperv/rndis_request_test.c) |
| File sharing | [9P message allocation](net/9p/client.c) · [Upstream change by Pierre Barre](https://github.com/torvalds/linux/commit/e21d451a82f39e91b7635c4fc3ff5ac082873ec3) |
| Memory and storage | [x86-64](arch/x86/configs/config-wsl) and [arm64](arch/arm64/configs/config-wsl-arm64) · [ublk and zram writeback](https://github.com/microsoft/WSL/issues/41054) |
| RamShared | [PCI storage requirements](Documentation/block/ramshared.rst) · [Standalone source v1.0.0](https://github.com/emersonbusson/ramshared-kernel/releases/tag/v1.0.0) |

The 9P backport lets file descriptor transports use virtually contiguous
message buffers when physical memory is fragmented. Transports that need
contiguous buffers retain their original allocation path. This change does
not control how much memory a build consumes.

The x86-64 configuration builds RamShared as an optional module. It requires
a PCI aperture reserved for storage. Keep it unloaded on display adapters
and hardware with an unknown BAR layout. Keep live swap and persistent data
off this experimental device.

## Build and test

Use a case-sensitive Linux filesystem. Install the dependencies in the
[Microsoft build guide](https://github.com/microsoft/WSL2-Linux-Kernel/blob/973583ffa754d182305783311dfd0635c68f53a5/README.md#build-instructions).
To build the x86-64 kernel and its modules in a separate directory, use the following commands.

```bash
mkdir -p out
cp arch/x86/configs/config-wsl out/.config
make O=out ARCH=x86_64 olddefconfig
make O=out ARCH=x86_64 -j4 bzImage modules
make -s O=out ARCH=x86_64 kernelrelease
```

Keep the image and modules from the same build.

### Driver checks

To reproduce the [CI workflow](.github/workflows/wsl-kernel.yml) locally,
install QEMU for x86 and Arm and the AArch64 cross compiler. On Ubuntu,
the additional packages are `qemu-system-x86`, `qemu-system-arm` and
`gcc-aarch64-linux-gnu`. Run the checks from the source root.

```bash
for arch in x86_64 arm64; do
    JOBS=4 .github/scripts/check-drivers.sh "$arch" || exit 1
    JOBS=4 .github/scripts/check-rndis.sh "$arch" || exit 1
done
```

The first script compiles the affected WSL drivers, checks that the RNDIS
suite links into modular `hv_netvsc` and verifies that disabling the driver
also disables the suite. The second boots a small KUnit kernel in QEMU
with 4 KiB pages on x86-64 and 64 KiB pages on arm64. It checks the request
layout, allocation and release, and splits across Hyper-V and Linux page
boundaries. Live Hyper-V channels, confidential guests and PCI hardware
require separate validation.

## Review

The [6.18.64.1 backport](https://github.com/emersonbusson/WSL2-Linux-Kernel/tree/vmbus-v3-netvsc-v1-wsl-6.18.64.1)
remains available for readers of the [WSL discussion](https://github.com/microsoft/WSL/pull/41690#issuecomment-7145588760).
When reporting a result, include the branch, commit, kernel release,
architecture, page size and steps to reproduce it.

[Linux contribution guide](Documentation/process/submitting-patches.rst) ·
[Microsoft WSL issues](https://github.com/microsoft/WSL/issues) ·
[License](COPYING)
