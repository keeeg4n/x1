"""Deterministic register and immediate differential vectors."""
import random
import cocotb
from cocotb.triggers import Timer


def signed(x, width):
    sign = 1 << (width - 1)
    return (x & (sign - 1)) - (x & sign)


@cocotb.test()
async def integer(dut):
    rng = random.Random(0x51)
    mask = (1 << 64) - 1
    dut.pc.value = 0
    count = 0
    for op in (0x13, 0x33, 0x1B, 0x3B):
        width = 32 if op & 8 else 64
        reg = bool(op & 32)
        for f in range(8):
            if width == 32 and f not in (0, 1, 5):
                continue
            for alt in range(2 if f == 5 or (reg and f == 0) else 1):
                for k in range(128):
                    a = rng.getrandbits(64) if k > 3 else [0, mask, 1 << 31, 1 << 63][k]
                    b = rng.getrandbits(64)
                    sh = k % width
                    b = (b & -width) | sh
                    if reg:
                        high = (alt << 10) | 2
                    elif f in (1, 5):
                        high = (alt << 10) | sh
                    else:
                        high = b & 4095
                        b = signed(high, 12) & mask
                    ins = high << 20 | 1 << 15 | f << 12 | 3 << 7 | op
                    dut.ins.value = ins
                    dut.a.value = a
                    dut.b.value = b
                    await Timer(1, unit="ns")
                    right = signed(a, width) if alt else a % (1 << width)
                    expected = [
                        a - b if alt else a + b, a << sh,
                        signed(a, 64) < signed(b, 64), a < b,
                        a ^ b, right >> sh, a | b, a & b,
                    ][f]
                    assert int(dut.cause.value) == 31
                    assert int(dut.result.value) == signed(expected, width) & mask, hex(ins)
                    count += 1
    dut._log.info("Checked %d ALU vectors", count)


if __name__ == "__main__":
    from cocotb_tools.runner import get_runner
    runner = get_runner("icarus")
    runner.build(sources=["rtl/core/execute.sv"], hdl_toplevel="execute",
                 build_dir="build/alu", timescale=("1ns", "1ps"))
    results = runner.test(hdl_toplevel="execute", test_module="arithmetic", seed=81)
    from cocotb_tools.runner import get_results
    tests, failed = get_results(results)
    if failed or not tests:
        raise SystemExit(1)
