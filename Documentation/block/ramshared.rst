.. SPDX-License-Identifier: GPL-2.0-only

..
   Author: Emerson Busson
   Email: emersonbusson@gmail.com
   GitHub: https://github.com/emersonbusson
   LinkedIn: https://www.linkedin.com/in/emersonbusson
   Source: https://github.com/emersonbusson/ramshared-kernel
   File: Documentation/block/ramshared.rst

========================
RamShared PCI block I/O
========================

This experimental Linux driver exposes a dedicated PCI BAR0 storage aperture
as a volatile block device. Queue handling uses blk-mq. The CPU copies data
with ``memcpy_toio()`` and ``memcpy_fromio()`` through a write-combining map.

Device selection
================

The probe requires an explicit match between ``storage_aperture`` and the PCI
slot name. With no selection the probe refuses the device. The operator
must first establish that the entire region belongs to the storage function.
Selecting a slot cannot verify ownership or turn a register BAR into storage.

Never detach a graphics driver or repurpose an active adapter for this
experiment. Treat any reset as potential data loss. Keep persistent data
and live swap off this device. The driver has no qualified GPU list.

Limits and reporting
====================

* ``capacity_mb`` defaults to 1024 MiB. The complete range must fit the BAR
  and the mapping width. The start address must be page-aligned.
* ``queue_depth`` defaults to 256 and is clamped to 16 through 1024.
* ``RAMSHARED_IOC_GET_INFO`` reports capacity and queue depth. A valid
  ``RAMSHARED_IOC_SET_PARAM`` request returns ``EOPNOTSUPP``.
* Disk attributes include ``capacity_bytes``, ``read_bytes``, ``write_bytes``
  and ``dma_transfers_total``. The last name is historical. It counts
  operations and cannot establish bus-master DMA throughput.

Validation
==========

Run ``.github/scripts/check-drivers.sh x86_64`` from the kernel source root
to compile the driver with the WSL configuration. The standalone
`RamShared Kernel <https://github.com/emersonbusson/ramshared-kernel>`_
repository provides source-level checks via ``make check``. Device
qualification requires separate hardware tests for data integrity, removal
and recovery.
