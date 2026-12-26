# Dependency and license manifest

The integer build uses original RTL. The optional F/D build loads Berkeley HardFloat from the local tools directory. Build tools run as separate executables. Local Debian versions and integrity checks are in scripts/debian.lock and scripts/debian.sha256. Inspect extracted usr/share/doc/<package>/copyright for component terms before redistribution. The local package cache is ignored.

| Dependency | License family | Role |
|---|---|---|
| GCC, binutils | GPL-3.0-or-later, GCC runtime exception where applicable | freestanding compile and conversion, no runtime linked |
| Icarus | GPL-2.0-or-later | simulation |
| Verilator | LGPL-3.0 or Artistic-2.0 | lint |
| Yosys, ABC | ISC, permissive Berkeley terms | structural synthesis and SAT |
| cocotb, find-libpython | BSD-3-Clause, MIT | simulation adapter |
| CMake, Ninja | BSD-3-Clause, Apache-2.0 | auxiliary build tools |
| DTC, QEMU | GPL-2.0-or-later, GPL-2.0 with component exceptions | reference tools |
| OpenSBI, U-Boot | BSD-2-Clause, GPL-2.0-or-later with component exceptions | OpenSBI for RTL and reference, U-Boot for reference only |
| OpenSTA, Z3 | GPL-3.0 family, MIT | analysis tools |

Before importing IP record exact revision, file-level SPDX terms, notices, interface tests and distribution obligations. Evaluate LiteDRAM for supported FPGA memory PHY combinations and LiteEth for MAC integration after bus verification. Neither selected for server PHY implementation. Original repository has no license grant. Obtain owner approval before licensing or distributing.

## Linux and verification inputs

All fetched source and binary dependencies remain outside tracked project RTL. The software packages are compiled or executed as separate programs. Redistributing firmware, kernel images or filesystems requires a separate review of corresponding source, notices and applicable file licenses.

| Input | Revision | License and use |
|---|---|---|
| [Spike](https://github.com/riscv-software-src/riscv-isa-sim) | 78cc59e5ef665e37cb397f14d32713a85f56bde3 | BSD-style, reference execution with IMAC, privileged and overlapping opcodes enabled |
| Berkeley SoftFloat | afdc157e71f0d97508301ac0965defead49c679b | BSD-style Spike build dependency |
| [riscv-tests](https://github.com/riscv-software-src/riscv-tests) | d11abcf43810c3f3abcb3e033d4b7de165cd07e7 | BSD-style self-checking instruction tests |
| [riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test) | 241b1fe294567751bd3ae6f338b1dbfc40c41a20 | RV64I files and macros carry BSD-3-Clause notices, additional repository terms in COPYING files |
| OpenSBI | Debian 1.6-1 | BSD-2-Clause generic fw_jump, executed by x1 RTL |
| Linux | Debian linux-source-6.12 6.12.107-1 | GPL-2.0-only kernel, Linux syscall note for UAPI |
| [Buildroot](https://github.com/buildroot/buildroot) | 6824cf90ae0fb88c63f8f2f8cfde0ee105eb3317 | GPL-2.0-or-later with file exceptions, skeleton and external package build |
| RISC-V Linux binutils | Debian 2.44-3 | GPL-3.0-or-later linker for the kernel and vDSO |

scripts/os.lock and scripts/os.sha256 record supplementary Debian packages. The Buildroot dependency check uses PATH to locate the locally extracted file utility. The freestanding package never invokes libtool. No external CPU RTL or board IP is imported.

## Server additions

| Source | Pin | Terms and use |
|---|---|---|
| [Berkeley HardFloat](https://www.jhauser.us/arithmetic/HardFloat-1.zip) | Release 1 | BSD-3-Clause. RISC-V specialization in the optional arithmetic unit. Retain notices and disclaimer for source and binary redistribution. No endorsement. |
| [musl mirror](https://github.com/ifduyue/musl) | 0784374d561435f7c787a555aeab8ede699ed298 | MIT and compatible per-file terms in COPYRIGHT. Static LP64 C library for BusyBox. |
| [BusyBox](https://busybox.net/downloads/busybox-1.37.0.tar.bz2) | 1.37.0 | GPL-2.0-only. Separate Linux userspace executable. Supply corresponding source and build inputs if distributing a binary. |

Archive SHA-256 pins are in scripts/server-setup.sh. The build removes one redundant wire declaration in an ignored copy of the divider for Icarus compatibility. The local tree retains the license header. Verilator width waivers are scoped to HardFloat sources. Linux UAPI headers from linux-libc-dev supply syscall definitions. No external IP sources, firmware binaries or root filesystems are redistributed here.

## Qualification inputs

scripts/qual-setup.sh checks exact Git revisions and rejects dirty working trees in build/qual. These are local test and design analysis inputs. No external sources, libraries or binaries are included in the report.

| Source | Revision | Use and terms |
|---|---|---|
| riscv-arch-test | 241b1fe294567751bd3ae6f338b1dbfc40c41a20 | Same revision and terms as the base suite, separate sparse checkout of M, A, C and Zifencei |
| [CoreMark](https://github.com/eembc/coremark) | 96a71e474305e2ba177bcc5427a46f5429582bc8 | Apache-2.0 source, separate trademark and acceptable-use terms in LICENSE.md. Local functional testing only. No standard score. |
| [Embench IoT](https://github.com/embench/embench-iot) | 09c2ed8c3b7008c95d08b038de4a3f6dc103ed70 | GPL-3.0-or-later support and individual workload notices. Retain corresponding sources and license obligations if distributing binaries. |
| [OpenROAD Flow Scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts) | ab3f839e9229a2276ae3d50084233c7431d7bd2b | Library data only. Nangate45 Apache-2.0 research library, SKY130 HD open standard cells under Apache-2.0, ASAP7 RVT BSD-3-Clause library headers. Keep notices with local inputs. No SRAM, fake cell, layout or fabrication files incorporated. |

### Physical characterization tools

The optional physical setup unpacks OpenROAD 26Q4-4849-gaa87c1b836 (BSD-3-Clause) and checksum-pinned Debian dependencies locally in build/physical. Dependencies retain their own licenses under usr/share/doc. See [archive hashes](../scripts/physical.sha256). No tool binaries, platform libraries or macro layouts are redistributed here.
