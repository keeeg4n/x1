#define RVTEST_RV64U
#define RVTEST_RV64M
#define TESTNUM gp
#define RVTEST_CODE_BEGIN .section .text; .globl _start; _start:
#define RVTEST_CODE_END
#define RVTEST_PASS li gp,1; j finish
#define RVTEST_FAIL slli gp,gp,1; ori gp,gp,1; j finish
#define RVTEST_DATA_BEGIN
#define RVTEST_DATA_END .text; .option norvc; finish: la t0,tohost; sd gp,0(t0); ebreak; .section .host,"aw"; .globl tohost,fromhost; tohost: .dword 0; fromhost: .dword 0
