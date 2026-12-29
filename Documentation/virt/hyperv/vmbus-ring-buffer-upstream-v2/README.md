# VMBus review history

<!--
Author: Emerson Busson
Email: emersonbusson@gmail.com
GitHub: https://github.com/emersonbusson
LinkedIn: https://www.linkedin.com/in/emersonbusson
Source: https://github.com/emersonbusson/WSL2-Linux-Kernel
File: Documentation/virt/hyperv/vmbus-ring-buffer-upstream-v2/README.md
-->

This directory was linked from the [WSL listener discussion](https://github.com/microsoft/WSL/pull/41690#issuecomment-5833246055).
The October [v2 series](https://lists.openwall.net/linux-kernel/2026/10/07/1669)
covered VMBus, network and UIO changes. The maintainers asked for a smaller
series. The [v3 submission](https://lists.openwall.net/linux-kernel/2026/11/24/3152)
focuses on VMBus buffer lifetime and allocation under fragmentation.

The [channel implementation](../../../../drivers/hv/channel.c) and
[ring buffer code](../../../../drivers/hv/ring_buffer.c) here reflect
the historical experiment. The branch retains its original code for
comparison. The newer [6.18.64.1 backport](https://github.com/emersonbusson/WSL2-Linux-Kernel/tree/vmbus-v3-netvsc-v1-wsl-6.18.64.1)
has a separate history.
