# Source from the repository root. Keep the downloaded tree unchanged.
h=.tools/server/HardFloat-1/source
mkdir -p build/fp
# Release 1 redeclares an ANSI output wire, rejected by Icarus.
sed '/^    wire sqrtOpOut;/d' "$h/divSqrtRecFN_small.v" >build/fp/div.v
files=("$h"/[!d]*.v build/fp/div.v "$h"/RISCV/*.v)
