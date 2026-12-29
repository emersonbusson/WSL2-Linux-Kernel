# WSL2 Linux kernel

[![WSL kernel](https://github.com/emersonbusson/WSL2-Linux-Kernel/actions/workflows/wsl-kernel.yml/badge.svg?branch=linux-msft-wsl-6.18.y)](https://github.com/emersonbusson/WSL2-Linux-Kernel/actions/workflows/wsl-kernel.yml)

When a WSL2 session stalls under memory pressure, the guest can still have
free memory distributed across small regions. This fork tests how Hyper-V
channels and network requests behave when large contiguous allocations fail.

The integration branch builds on [Microsoft's 6.18.68.2 source](https://github.com/microsoft/WSL2-Linux-Kernel/commit/973583ffa754d182305783311dfd0635c68f53a5).
Changes here are experimental. Each upstream submission has its own review
and test history.

## Areas of work

| Area | Code and discussion |
| --- | --- |
| VMBus | [Ring allocation and buffer ownership](drivers/hv/channel.c) · [WSL session startup](https://github.com/microsoft/WSL/issues/40795) · [Linux patch series](https://lists.openwall.net/linux-kernel/2026/11/24/3152) |
| NetVSC | [RNDIS requests](drivers/net/hyperv/rndis_filter.c) · [KUnit tests](drivers/net/hyperv/rndis_request_test.c) |
| Memory and storage | [x86-64](arch/x86/configs/config-wsl) and [arm64](arch/arm64/configs/config-wsl-arm64) · [ublk and zram writeback](https://github.com/microsoft/WSL/issues/41054) |
| RamShared | [PCI storage requirements](Documentation/block/ramshared.rst) · [Standalone source v1.0.0](https://github.com/emersonbusson/ramshared-kernel/releases/tag/v1.0.0) |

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

Keep the image and modules from the same build. The [CI workflow](.github/workflows/wsl-kernel.yml)
compiles affected drivers with WSL configurations, checks the modular
network driver and boots small KUnit kernels in QEMU. These tests exercise
RNDIS request handling. Validation of live Hyper-V channels, confidential
guests and PCI hardware requires separate environments.

## Review

The [6.18.64.1 backport](https://github.com/emersonbusson/WSL2-Linux-Kernel/tree/vmbus-v3-netvsc-v1-wsl-6.18.64.1)
remains available for readers of the [WSL discussion](https://github.com/microsoft/WSL/pull/41690#issuecomment-7145588760).
When reporting a result, include the branch, commit, kernel release,
architecture, page size and steps to reproduce it.

[Linux contribution guide](Documentation/process/submitting-patches.rst) ·
[Microsoft WSL issues](https://github.com/microsoft/WSL/issues) ·
[License](COPYING)
