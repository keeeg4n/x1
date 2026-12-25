"""Compare a dependent RV64I stream against sequential architectural state."""
import random
import cocotb
from cocotb.triggers import Timer


@cocotb.test()
async def pipeline(dut):
    rng = random.Random(213)
    regs = [0] * 32
    model = [0] * 8
    ram = model.copy()
    trace = []
    mask = (1 << 64) - 1
    for n in range(2048):
        d, s, t = rng.choices(range(8), k=3)
        if n % 3 and trace:
            s = trace[-1][1]
        k = rng.randrange(8)
        off = k * 8
        kind = rng.randrange(5)
        if kind == 0:
            ins = off << 20 | 0x3003
            result = model[k]
        elif kind == 1:
            ins = (off >> 5) << 25 | s << 20 | (off & 31) << 7 | 0x3023
            model[k] = regs[s]
            d = result = 0
        elif kind == 2:
            imm = rng.randrange(-2048, 2048)
            ins = (imm & 4095) << 20 | s << 15 | 0x13
            result = regs[s] + imm
        elif kind == 3:
            ins = t << 20 | s << 15 | 0x33
            result = regs[s] + regs[t]
        else:
            ins = t << 20 | s << 15 | 0x4033
            result = regs[s] ^ regs[t]
        if d:
            regs[d] = result & mask
        trace.append((ins | d << 7, d, regs[d]))

    dut.time_value.value = dut.software_irq.value = dut.external_irq.value = 0
    dut.clk.value = dut.timer_irq.value = dut.fetch_error.value = 0
    dut.err.value = dut.ack.value = dut.rdata.value = dut.instruction.value = 0
    dut.reset.value = 1
    index = 0
    held = None
    for cycle in range(20000):
        dut.reset.value = int(cycle < 3)
        await Timer(1, unit="ns")
        if cycle >= 3:
            pc = int(dut.pc.value) // 4
            dut.instruction.value = trace[pc][0] if pc < len(trace) else 0x100073
            req = int(dut.request.value)
            assert req or held is None
            dut.ack.value = 0
            if req:
                addr = int(dut.addr.value)
                we = int(dut.we.value)
                data = int(dut.wdata.value) if we else 0
                assert int(dut.sel.value) == 255 and addr % 8 == 0
                payload = (addr, we, data)
                if held is None:
                    delay = rng.randrange(7)
                else:
                    assert held == payload
                held = payload
                if delay:
                    delay -= 1
                else:
                    held = None
                    dut.ack.value = 1
                    dut.rdata.value = ram[addr // 8]
                    if we:
                        ram[addr // 8] = data
        await Timer(1, unit="ns")
        dut.clk.value = 1
        await Timer(1, unit="ns")
        dut.clk.value = 0
        if int(dut.rvfi_valid.value):
            assert int(dut.rvfi_pc_rdata.value) == index * 4
            actual = (int(dut.rvfi_insn.value), int(dut.rvfi_rd_addr.value),
                      int(dut.rvfi_rd_wdata.value))
            assert actual == trace[index], (index, actual, trace[index])
            index += 1
        if int(dut.halted.value):
            assert int(dut.cause.value) == 3 and index == len(trace)
            assert ram == model
            dut._log.info("Matched %d retirements and final RAM", index)
            return
    raise AssertionError("pipeline timeout")


if __name__ == "__main__":
    from pathlib import Path
    from cocotb_tools.runner import get_runner, get_results
    runner = get_runner("icarus")
    runner.build(sources=sorted(Path("rtl/core").glob("*.sv")), hdl_toplevel="core",
                 build_dir="build/pipeline", timescale=("1ns", "1ps"))
    tests, failed = get_results(runner.test(hdl_toplevel="core", test_module="pipeline", seed=213))
    if failed or not tests:
        raise SystemExit(1)
