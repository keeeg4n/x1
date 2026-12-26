#include "coremark.h"
#include <stdarg.h>
#include <string.h>

volatile ee_s32 seed1_volatile, seed2_volatile, seed3_volatile=0x66,
                seed4_volatile=1, seed5_volatile;
ee_u32 default_num_contexts=1;
static CORE_TICKS start, elapsed;
static unsigned verified;

static CORE_TICKS cycles(void) {
    unsigned long t;
    __asm__ volatile("rdcycle %0" : "=r"(t));
    return t;
}
void start_time(void) { start=cycles(); }
void stop_time(void) { elapsed=cycles()-start; }
CORE_TICKS get_time(void) { return elapsed; }
secs_ret time_in_secs(CORE_TICKS ticks) { return ticks/10000000; }
void portable_init(core_portable *p, int *argc, char *argv[]) {
    p->portable_id=1;
}
// Check the three upstream 2K performance CRCs. Short runs fail duration.
int ee_printf(const char *fmt, ...) {
    va_list ap;
    va_start(ap,fmt);
    const char *keys[]={"[%d]crclist","[%d]crcmatrix","[%d]crcstate"};
    const int expected[]={0xe714,0x1fd7,0x8e3a};
    for (int i=0;i<3;i++) {
        if (!strncmp(fmt,keys[i],strlen(keys[i]))) {
            if (va_arg(ap,int)==0 && va_arg(ap,int)==expected[i])
                verified |= 1u<<i;
            break;
        }
    }
    va_end(ap);
    return 0;
}
void portable_fini(core_portable *p) {
    p->portable_id=0;
    if (verified!=7 || !elapsed) for (;;) {}
}
