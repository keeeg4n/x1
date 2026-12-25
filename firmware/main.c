#define UART (*(volatile unsigned char *)0x10000000UL)
#define STATUS (*(volatile unsigned char *)0x10000001UL)
#define TIME (*(volatile unsigned long *)0x10000008UL)
#define GPIO (*(volatile unsigned long *)0x10000010UL)
#define COMPARE (*(volatile unsigned long *)0x10000018UL)

static volatile unsigned long scratch[16];

int main(void)
{
    unsigned long start = TIME;
    COMPARE = start + 100;
    for (unsigned i = 0; i < 16; ++i) {
        if (scratch[i]) return 1;
        scratch[i] = 0xdeadbeef01234567UL ^ i;
    }
    for (unsigned i = 0; i < 16; ++i)
        if (scratch[i] != (0xdeadbeef01234567UL ^ i)) return 2;
    if (TIME <= start || COMPARE != start + 100) return 3;
    GPIO = 1;
    if (GPIO != 1) return 4;
    const char *p = "x1 RISC-V Server Processor\n"
                    "Hardware initialization successful\n"
                    "CPU online\n"
                    "Memory initialization successful\n"
                    "UART online\n"
                    "System ready\n";
    while (*p) UART = *p++;
    while (!(STATUS & 1)) {}
    GPIO = 0x51;
    return 0;
}
