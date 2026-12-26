"""Run unmodified upstream instruction bodies against x1 and Spike."""
from pathlib import Path
import re
import subprocess as sp
import sys

out = Path("build/arch")
out.mkdir(parents=True, exist_ok=True)
base = Path(".tools/tests/isa")
cross = "riscv64-unknown-elf-"
architectural = {
    "act": ("I", 50, "rv64i_zicsr_zifencei"),
    "act-m": ("M", 13, "rv64im_zicsr_zifencei"),
    "act-a": ("A", 18, "rv64ima_zicsr_zifencei"),
    "act-c": ("C", 32, "rv64imac_zicsr_zifencei"),
    "act-fence": ("Zifencei", 1, "rv64i_zicsr_zifencei"),
}
integer = {"i": "rv64i_zifencei", "m": "rv64im", "a": "rv64ima",
           "c": "rv64imac", "corners": "rv64im", "mixed": "rv64imac"}
for group in sys.argv[1:] or ["i"]:
    fp = group in ("f", "d", "random-fp")
    out = Path("build/fp" if fp else "build/arch")
    act = group in architectural
    if act:
        root = Path(".tools/act" if group == "act" else "build/qual/act")
        suite = root / "riscv-test-suite"
        extension, expected, isa = architectural[group]
        sources = sorted((suite/"rv64i_m"/extension/"src").glob("*.S"))
        if group == "act-c":
            # Exclude Zcb and the test requiring a machine trap handler.
            sources = [src for src in sources if 'RVTEST_ISA("RV64IC")' in src.read_text()]
        if len(sources) != expected:
            sys.exit(f"{group}: expected {expected} programs under {suite}")
    else:
        isa = "rv64imafdc_zicsr" if fp else integer[group]
        sources = sorted((base / ("rv64u" + group)).glob("*.S"))
        if group == "corners":
            sources = [out / f"m-corners-{i}.S" for i in range(3)]
        if group == "mixed":
            sources = [out / f"mixed-{seed}.S" for seed in (17, 983, 2026)]
        if group == "random-fp":
            sources = [out / "random-fp.S"]
    if not sources:
        sys.exit("Missing upstream sources. Run make spike")
    count = total = 0
    for src in sources:
        if src.stem in ("ma_data",):
            continue
        elf = str(out / src.stem)
        opts = (["-DXLEN=64","-DTEST_CASE_1","-I"+str(suite/"env"),
                 "-Wl,--defsym=HOST=0x801ffff0"] if act else ["-DX1_FP"] if fp else [])
        sp.run([cross+"gcc", *opts, "-march="+isa, "-mabi=lp64", "-mno-relax", "-nostdlib",
                "-Iverification/arch", "-I"+str(base/"macros/scalar"),
                "-Tverification/arch/link.ld", src, "-o", elf], check=True)
        sp.run([cross+"objcopy", "-O", "binary", elf, out/"raw"], check=True)
        image = (out/"raw").read_bytes()
        with (out/"image.hex").open("w") as file:
            for i in range(0, len(image), 8):
                print(image[i:i+8][::-1].hex(), file=file)
        args = []
        if act:
            symbols = sp.check_output([cross+"nm",elf], text=True)
            for arg,label in (("first","begin"),("last","end")):
                found = re.search(r"^(\w+) \w "+label+"_signature$",symbols,re.M)
                offset = int(found[1],16)-0x80000000
                assert 0 <= offset < 2097152 and offset%16==0
                args.append(f"+{arg}={offset//8}")
        runner = "compressed-run" if group == "act-c" else "act-run" if act else "run"
        rtl = sp.run(["vvp", out/runner, *args], stdout=sp.PIPE, text=True, timeout=15)
        if rtl.returncode:
            sys.exit(f"{src}: {rtl.stdout[-400:]}")
        got = []
        for line in rtl.stdout.splitlines():
            if re.match(r"^[0-9a-f]{16} ", line):
                pc, ins, rd, data = line.split()
                got.append((int(pc,16), int(ins,16), int(rd), int(data,16)))
        ref = sp.run([".tools/spike-fp/spike" if fp else ".tools/spike/spike", "--isa="+isa, "--log-commits", f"+signature={out}/spike.sig", elf],
                     stderr=sp.PIPE, text=True, timeout=10)
        if ref.returncode:
            sys.exit(f"{src}: {ref.stderr[-500:]}")
        want = []
        for line in ref.stderr.splitlines():
            m = re.search(r" 3 (0x\w+) \((0x\w+)\)(?: c[0-9]+_\w+ 0x\w+)*(?: x *(\d+) +(0x\w+))?", line)
            if m and int(m[1],16) >= 0x80000000:
                want.append((int(m[1],16), int(m[2],16), int(m[3] or 0), int(m[4] or "0",16)))
        if fp:
            writes = [(int(pc,16), int(rd), int(data,16)) for pc,rd,data in
                      re.findall(r"^freg (\w+) +(\d+) (\w+)", rtl.stdout, re.M)]
            reference = [(int(pc,16), int(rd), int(data,16)) for pc,rd,data in
                         re.findall(r" 3 (0x\w+) .*? f *(\d+) +(0x\w+)", ref.stderr)]
            if writes != reference:
                i = next((i for i,pair in enumerate(zip(writes, reference)) if pair[0]!=pair[1]),
                         min(len(writes),len(reference)))
                sys.exit(f"{src} FP write {i} RTL {writes[i:i+1]} Spike {reference[i:i+1]}")
        if not want or got != want:
            n = next((i for i,(x,y) in enumerate(zip(got,want)) if x!=y),min(len(got),len(want)))
            sys.exit(f"{src}:{n} RTL {got[n:n+2]} Spike {want[n:n+2]}")
        if act:
            signature = [line[4:] for line in rtl.stdout.splitlines() if line.startswith("sig ")]
            if not signature or signature != (out/"spike.sig").read_text().splitlines():
                sys.exit(f"{src}: RAM signature mismatch")
        total += len(got)
        count += 1
    print(f"{isa}: {count} programs, {total} matching retirements")
