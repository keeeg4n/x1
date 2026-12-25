#define RVMODEL_BOOT .globl _start; _start:
#define RVMODEL_HALT li gp,1; la t0,tohost; sd gp,0(t0); ebreak
#define RVMODEL_DATA_BEGIN .balign 16; .global begin_signature; begin_signature:
#define RVMODEL_DATA_END .balign 16; .global end_signature; end_signature:; .section .host,"aw"; .globl tohost,fromhost; tohost: .dword 0; fromhost: .dword 0
#define RVMODEL_IO_INIT
#define RVMODEL_IO_ASSERT_GPR_EQ(...)
#define RVMODEL_IO_WRITE_STR(...)
#define RVMODEL_FENCEI fence.i
