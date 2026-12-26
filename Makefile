.DEFAULT_GOAL := build
.DELETE_ON_ERROR:
SHELL := /bin/bash
.SHELLFLAGS := -ec
.ONESHELL:
RTL := $(wildcard rtl/*/*.sv)
CROSS := riscv64-unknown-elf-
FLAGS := -march=rv64i -mabi=lp64 -Os -ffreestanding -nostdlib -mno-relax -Wall -Werror -T firmware/link.ld
.PHONY: build firmware bootrom sim test-soc lint synth legacy
build: build/boot
build/boot: $(RTL) verification/boot.sv build/boot.hex
	source scripts/env
	iverilog -g2012 -Wall -s boot -o $@ $(RTL) verification/boot.sv
firmware bootrom: build/boot.hex
build/boot.hex: firmware/main.c firmware/start.S firmware/link.ld
	source scripts/env
	mkdir -p build
	$(CROSS)gcc $(FLAGS) firmware/start.S firmware/main.c -o build/boot.elf
	$(CROSS)objdump -d build/boot.elf > build/boot.asm
	$(CROSS)objcopy -O binary --pad-to=4096 build/boot.elf build/boot.bin
	od -An -v -tx8 -w8 --endian=little build/boot.bin > $@
test-soc sim: build
	source scripts/env
	vvp build/boot
	diff -u verification/banner.txt build/uart.txt
lint:
	source scripts/env
	verilator --lint-only --top-module x1_soc $(RTL)
	verilator --lint-only --top core -GPRIV=1 -GC=1 -GEXT=1 rtl/core/*.sv
legacy:
	source scripts/env
	mkdir -p build
	iverilog -g2012 -Wall -s tb -o build/legacy x1.v tb.sv
	vvp build/legacy
synth: firmware
	source scripts/env
	yosys -ql build/synth.log -p 'read_verilog -sv $(RTL); synth -top x1_soc -run :fine; check -assert; tee -o build/stat.txt stat; write_json build/soc.json'
.PHONY: test-core programs faults
test-core: faults programs
faults: firmware
	source scripts/env
	iverilog -g2012 -s faults -o build/faults $(RTL) verification/faults.sv
	vvp build/faults
programs:
	source scripts/env
	mkdir -p build
	iverilog -g2012 -s program_test -o build/program $(RTL) verification/program.sv
	for name in isa serial irq; do
	  $(CROSS)gcc $(FLAGS) -march=rv64i_zicsr verification/$$name.S -o build/$$name.elf
	  $(CROSS)objcopy -O binary --pad-to=4096 build/$$name.elf build/program.bin
	  od -An -v -tx8 -w8 --endian=little build/program.bin > build/program.hex
	  echo $$name
	  vvp build/program
	done
.PHONY: test-uart
test-uart:
	source scripts/env
	mkdir -p build
	iverilog -g2012 -s serial_test -o build/serial $(RTL) verification/uart.sv
	vvp build/serial

.PHONY: setup doctor test regression random formal docs clean reference gates benchmark
setup:
	bash scripts/setup.sh
doctor:
	bash scripts/doctor.sh
test: legacy test-core test-uart test-soc random
regression: privileged walk lint test formal synth gates docs
random:
	source scripts/env
	python3 verification/arithmetic.py
	python3 verification/pipeline.py
formal:
	source scripts/env
	mkdir -p build
	yosys -ql build/proof.log -p 'read_verilog -sv rtl/core/execute.sv verification/properties.sv; prep -top properties -flatten; sat -verify -prove violation 0'
gates: programs
	source scripts/env
	yosys -ql build/core.log -p 'read_verilog -sv rtl/core/*.sv; synth -top core; check -assert; tee -o build/core-stat.txt stat; write_verilog -noattr build/core.v'
	iverilog -g2012 -s program_test -o build/gates build/core.v rtl/peripherals/*.sv rtl/soc/*.sv verification/program.sv
	vvp build/gates
reference:
	source scripts/env
	mkdir -p build
	test -d "$$root/lib/u-boot" || root=/usr
	timeout 10 qemu-system-riscv64 -M virt -nographic -net none -bios "$$root/lib/riscv64-linux-gnu/opensbi/generic/fw_dynamic.bin" -kernel "$$root/lib/u-boot/qemu-riscv64_smode/u-boot.bin" > build/reference.log 2>&1 || test $$? = 124
	grep -E '^OpenSBI |^U-Boot ' build/reference.log
	grep '^=>' build/reference.log
benchmark: test-soc
	@echo 'Boot workload only. UART wait time included.'
docs:
	for doc in product-requirements architecture microarchitecture instruction-set memory-map cache-coherence interconnect interrupts boot-process power-management security verification-plan physical-design performance-targets roadmap; do
	  grep -q '^# ' docs/$$doc.md
	done
	for file in README STATUS ROADMAP AGENTS CHANGELOG; do test -s $$file.md; done
clean:
	rm -rf build
.PHONY: linux run-linux timing power fpga physical gds
timing power fpga physical gds:
	@echo "$@ is unavailable. See STATUS.md for prerequisites." >&2
	exit 1

.PHONY: spike arch
spike:
	bash scripts/spike.sh
SUITES ?= i m a c act
arch:
	source scripts/env
	mkdir -p build/arch
	iverilog -g2012 -s run -o build/arch/run rtl/core/*.sv verification/arch/run.sv
	iverilog -g2012 -s run -Prun.AW=21 -Prun.C=0 -o build/arch/act-run rtl/core/*.sv verification/arch/run.sv
	python3 verification/arch/check.py $(SUITES)

.PHONY: privileged
PRIV_TESTS := traps pmp modes virtual split vector csr
privileged:
	source scripts/env
	mkdir -p build/priv
	iverilog -g2012 -s run -Prun.PRIV=1 -o build/priv/run rtl/core/*.sv verification/arch/run.sv
	for name in $(PRIV_TESTS); do
	  echo $$name
	  $(CROSS)gcc -march=rv64ima_zicsr_zifencei -mabi=lp64 -mno-relax -nostdlib -Iverification/arch -Tverification/arch/link.ld verification/arch/$$name.S -o build/priv/$$name
	  $(CROSS)objcopy -O binary build/priv/$$name build/priv/raw
	  od -An -v -tx8 -w8 --endian=little build/priv/raw > build/priv/image.hex
	  opts=""; if test "$$name" = vector; then opts=+pending; fi
	  vvp build/priv/run $$opts > build/priv/$$name.log || { tail build/priv/$$name.log; exit 1; }
	  tail -2 build/priv/$$name.log
	done

.PHONY: platform
platform: build/verilator/Vcore build/x1.dtb build/reset.bin
build/verilator/Vcore: simulation/platform.cpp simulation/memory.hpp $(wildcard rtl/core/*.sv)
	source scripts/env
	mkdir -p build/verilator
	verilator --cc --exe --build -j 5 --top-module core -GRESET_PC=64\'h1000 -GPRIV=1 -GEXT=1 -GC=1 --Mdir build/verilator rtl/core/*.sv $(abspath simulation/platform.cpp)
build/reset.bin: simulation/reset.S
	source scripts/env
	mkdir -p build
	$(CROSS)gcc -march=rv64i -mabi=lp64 -nostdlib -Ttext=0x1000 $< -o build/reset.elf
	$(CROSS)objcopy -O binary build/reset.elf $@
build/x1.dtb: simulation/x1.dts
	source scripts/env
	mkdir -p build
	dtc -I dts -O dtb -o $@ $<

.PHONY: walk setup-linux rootfs verify-all
walk:
	source scripts/env
	mkdir -p build
	iverilog -g2012 -s walk_test -o build/walk rtl/core/sv39.sv verification/arch/walk.sv
	vvp build/walk
	iverilog -g2012 -s region_test -o build/regions rtl/core/pmp.sv verification/arch/regions.sv
	vvp build/regions
setup-linux:
	bash scripts/os-setup.sh
KERNEL := .tools/os/linux-source-6.12/arch/riscv/boot/Image
$(KERNEL): scripts/kernel.sh
	bash scripts/kernel.sh
rootfs: build/initramfs.cpio
build/initramfs.cpio: $(KERNEL) scripts/rootfs.sh scripts/initramfs.sh $(shell find software/buildroot -type f)
	bash scripts/rootfs.sh
	bash scripts/initramfs.sh
linux: platform rootfs
run-linux: linux
	bash scripts/check-boot.sh
verify-all: regression arch machine-tests synth-extended run-linux

.PHONY: machine-tests
machine-tests: privileged
	source scripts/env
	for name in mcsr zicntr pmpaddr instret_overflow; do
	  echo $$name
	  $(CROSS)gcc -march=rv64ima_zicsr -mabi=lp64 -mno-relax -nostdlib -Iverification/arch -I.tools/tests/isa/macros/scalar -Tverification/arch/link.ld .tools/tests/isa/rv64mi/$$name.S -o build/priv/$$name
	  $(CROSS)objcopy -O binary build/priv/$$name build/priv/raw
	  od -An -v -tx8 -w8 --endian=little build/priv/raw > build/priv/image.hex
	  vvp build/priv/run > build/priv/$$name.log || { tail build/priv/$$name.log; exit 1; }
	  tail -2 build/priv/$$name.log
	done

.PHONY: synth-extended
synth-extended:
	source scripts/env
	mkdir -p build
	yosys -ql build/extended.log -p 'read_verilog -sv rtl/core/*.sv; chparam -set PRIV 1 -set EXT 1 -set C 1 core; synth -top core -run :fine; check -assert; tee -o build/extended.txt stat'

# Independent server regression. The original run-linux target stays pinned.
HARTS ?= 1
CACHE ?= 1
LATENCY ?= 0
SERVER_MIB ?= 64
SERVER_LIMIT ?= 300000000
SERVER_ARGS = $(HARTS) $(CACHE) $(SERVER_MIB) $(LATENCY) $(SERVER_LIMIT)
.PHONY: setup-server server server-images run-server check-server server-units test-server benchmark-server synth-server spike-fp test-fp
setup-server:
	bash scripts/server-setup.sh
	bash scripts/musl.sh
	bash scripts/busybox.sh
	bash scripts/server-kernel.sh
server:
	bash scripts/server-build.sh $(HARTS) $(CACHE)
server-images:
	bash scripts/server-images.sh
run-server: server server-images
	bash scripts/server-run.sh $(SERVER_ARGS)
check-server: server server-images
	bash scripts/check-server.sh $(SERVER_ARGS)
server-units:
	source scripts/env
	mkdir -p build/server
	iverilog -g2012 -s device_test -o build/server/devices rtl/server/devices.sv rtl/peripherals/*.sv verification/server/devices.sv
	vvp build/server/devices
	iverilog -g2012 -s cache_test -o build/server/cache rtl/server/line_cache.sv verification/server/cache.sv
	vvp build/server/cache
	iverilog -g2012 -s fabric_test -o build/server/fabric rtl/server/*.sv rtl/peripherals/*.sv verification/server/fabric.sv
	vvp build/server/fabric
benchmark-server:
	unset X1_LATENCY_SEED
	bash scripts/server-images.sh reset
	for config in "1 0" "1 1" "2 1" "4 1" "8 1"; do
	  bash scripts/server-build.sh $$config
	done
	(
	  set -e
	  for config in "1 0" "1 1" "2 1" "4 1" "8 1"; do
	    bash scripts/shared.sh $$config 64 3
	  done
	) >build/server/benchmark.txt
	cat build/server/benchmark.txt
	python3 verification/server/benchmark.py build/server/benchmark.txt
test-server: server-units benchmark-server
	bash scripts/shared.sh 8 1 512 0
	bash scripts/shared.sh 8 1 128 9
	bash scripts/shared.sh 8 1 64 4 message
	for seed in 17 983 2026; do
	  X1_LATENCY_SEED=$$seed bash scripts/shared.sh 8 1 64 11
	  X1_LATENCY_SEED=$$seed bash scripts/shared.sh 8 1 64 11 message
	done
synth-server:
	source scripts/env
	mkdir -p build/server
	yosys -ql build/server/yosys-$(HARTS).log -p 'read_verilog -sv rtl/core/*.sv rtl/peripherals/*.sv rtl/server/*.sv; chparam -set N $(HARTS) server; synth -top server -run :fine; check -assert; tee -o build/server/stat-$(HARTS).txt stat'
spike-fp:
	bash scripts/spike-fp.sh
test-fp:
	bash scripts/fp-test.sh
.PHONY: synth-fp
synth-fp:
	source scripts/env
	source scripts/hardfloat.sh
	yosys -ql build/fp/yosys.log -p "read_verilog -defer -sv -DX1_FP -I$$h -I$$h/RISCV $${files[*]} rtl/core/*.sv rtl/fpu/*.sv; chparam -set PRIV 1 -set EXT 1 -set C 1 core; synth -top core -run :fine; check -assert; tee -o build/fp/stat.txt stat"
.PHONY: server-fp
server-fp:
	source scripts/env
	bash scripts/server-images.sh reset
	bash scripts/server-build.sh 1 1 fp
	$(CROSS)gcc -nostdlib -march=rv64imafdc_zicsr -mabi=lp64 -Ttext=0x80000000 verification/server/floating.S -o build/server/floating
	$(CROSS)objcopy -O binary build/server/floating build/server/floating.bin
	build/server/v1-1fp/Vserver 64 3 10000 build/server/floating.bin

.PHONY: formal-cache
formal-cache:
	source scripts/env
	mkdir -p build/server
	yosys -ql build/server/cache-proof.log -p 'read_verilog -sv rtl/server/line_cache.sv verification/formal/cache.sv; prep -top cache_pair -flatten; memory_map; opt; sat -seq 4 -set reset 0 -set-at 1 reset 1 -set-at 4 shared_hit 1 -show shared_hit; sat -verify -seq 8 -set reset 0 -set-at 1 reset 1 -prove-skip 1 -prove violation 0'
	grep -q 'SAT solving finished - model found' build/server/cache-proof.log

# v0.4 qualification. Serialize runs sharing build/server or build/arch.
.PHONY: qual-arch qual-matrix qual-bench qual-linux qual-map qual-fpga qual-check qual-estimates qualify
qual-arch:
	bash scripts/qual-setup.sh act
	source scripts/env
	mkdir -p build/arch
	iverilog -g2012 -s run -o build/arch/run rtl/core/*.sv verification/arch/run.sv
	python3 verification/arch/mixed.py
	iverilog -g2012 -s run -Prun.AW=21 -Prun.C=0 -o build/arch/act-run rtl/core/*.sv verification/arch/run.sv
	iverilog -g2012 -s run -Prun.AW=21 -o build/arch/compressed-run rtl/core/*.sv verification/arch/run.sv
	python3 verification/arch/check.py mixed act-fence act-a act-m act-c
qual-matrix:
	bash scripts/qual.sh
	python3 scripts/qual-summary.py build/qual/matrix.txt > build/qual/matrix.csv
qual-bench:
	bash scripts/qual-setup.sh bench
	bash scripts/server-images.sh reset
	bash scripts/server-build.sh 1 1 qual
	bash scripts/qual-bench.sh
	python3 scripts/qual-summary.py build/qual/bench.txt > build/qual/bench.csv
qual-linux:
	bash scripts/qual-linux.sh
qual-map:
	bash scripts/qual-setup.sh cells
	for tech in $(or $(TECH),sky130hd nangate45 asap7); do
	  for block in $(or $(BLOCK),devices core); do
	    bash scripts/qual-map.sh $$block $$tech
	  done
	done
qual-fpga:
	bash scripts/qual-fpga.sh
qual-check:
	sha256sum -c reports/qual/inputs.sha256
	python3 scripts/qual-summary.py build/qual/matrix.txt build/qual/bench.txt > build/qual/all.csv
	for name in matrix bench; do
	  cmp reports/v5/$$name.txt build/qual/$$name.txt
	  python3 scripts/qual-summary.py build/qual/$$name.txt | cmp reports/v5/$$name.csv -
	done
	python3 scripts/qual-summary.py reports/qual/matrix.txt reports/qual/bench.txt | cmp reports/qual/all.csv -
	python3 scripts/qual-estimates.py reports/qual > build/qual/reference.csv
	cmp reports/qual/estimates.csv build/qual/reference.csv
qual-estimates:
	python3 scripts/qual-estimates.py build/qual > build/qual/estimates.csv
qualify:
	for goal in doctor verify-all test-server formal-cache synth-server test-fp server-fp synth-fp qual-arch qual-matrix qual-bench qual-check qual-linux qual-fpga qual-map qual-estimates; do
	  $(MAKE) -j1 $$goal HARTS=8
	done

# Local physical trials. Keep the largest mappings and routes sequential on WSL.
.PHONY: physical-setup physical-map physical-power physical-route physical-results
physical-setup:
	bash scripts/physical-setup.sh
	bash scripts/physical-road.sh -version
physical-map:
	for tech in sky130hd nangate45 asap7; do
	  bash scripts/physical-map.sh $$tech core devices fabric tile cache64 cache128 machine sv39 pmp execute amo decompress muldiv
	done
physical-power:
	bash scripts/physical-trace.sh
	bash scripts/physical-power.sh
physical-route:
	for tech in $(or $(TECH),sky130hd nangate45 asap7); do
	  for block in $(or $(BLOCK),devices core); do
	    export TECH=$$tech BLOCK=$$block
	    bash scripts/physical-road.sh scripts/physical-road.tcl > build/physical/$$block-$$tech.route 2>&1
	    if [[ $$block == core ]]; then
	      PLACED=1 SAIF=stream bash scripts/physical-road.sh scripts/physical-road.tcl > build/physical/$$tech.stream.placed 2>&1
	    fi
	  done
	done
physical-results:
	python3 scripts/physical-results.py

# Shares the arch runner with arch and qual-arch. Run serially.
.PHONY: test-m-control test-m-corners
test-m-control:
	source scripts/env
	mkdir -p build/arch
	iverilog -g2012 -s m_control -o build/arch/control rtl/core/muldiv.sv verification/arch/m-control.sv
	vvp build/arch/control
test-m-corners: test-m-control
	source scripts/env
	python3 verification/arch/m-corners.py
	iverilog -g2012 -s run -o build/arch/run rtl/core/*.sv verification/arch/run.sv
	python3 verification/arch/check.py corners

.PHONY: test-cache-latency
test-cache-latency:
	source scripts/env
	mkdir -p build/server
	for depth in 64 256 1024; do
	  iverilog -g2012 -s cache_latency -Pcache_latency.LINES=$$depth -o build/server/latency rtl/server/line_cache.sv verification/server/cache-latency.sv
	  vvp build/server/latency
	done

.PHONY: clockgate-study
clockgate-study:
	bash scripts/clockgate-study.sh

.PHONY: physical-100
physical-100:
	for tech in $(or $(TECH),sky130hd nangate45 asap7); do
	  out=build/physical/core-$$tech.100
	  TARGET100=1 TECH=$$tech BLOCK=core bash scripts/physical-road.sh scripts/physical-road.tcl > $$out 2>&1
	  grep -E 'Startpoint:|Endpoint:|slack \(' $$out
	done

.PHONY: compare-v5
compare-v5: physical-results
	cp build/qual/matrix.csv build/qual/matrix.txt build/qual/bench.txt reports/v5/
	python3 scripts/qual-summary.py build/qual/bench.txt > reports/v5/bench.csv
	python3 scripts/compare-v5.py

.PHONY: check-pmp-v5
check-pmp-v5:
	bash scripts/check-pmp-v5.sh

.PHONY: boot-baseline-v5
boot-baseline-v5:
	bash scripts/boot-baseline-v5.sh $(HARTS)
