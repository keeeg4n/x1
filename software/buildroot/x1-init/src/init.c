// Freestanding Linux PID 1. Probe the mounted initramfs, kernel and console.
static long call(long nr, long x, long y, long z)
{
    register long a7 asm("a7") = nr;
    register long a0 asm("a0") = x;
    register long a1 asm("a1") = y;
    register long a2 asm("a2") = z;
    asm volatile("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2) : "memory");
    return a0;
}

static void print(const char *s)
{
    long n = 0;
    while (s[n]) ++n;
    call(64, 1, (long)s, n);
}

static void uname(void)
{
    char name[6][65];
    if (call(160, (long)name, 0, 0) == 0) {
        print(name[0]); print(" "); print(name[2]); print(" ");
        print(name[4]); print("\n");
    }
}

void _start(void)
{
    long fd = call(56, -100, (long)"/etc/issue", 0);
    char buf[64];
    long len = call(63, fd, (long)buf, sizeof(buf));
    if (len > 0 && call(172,0,0,0) == 1) {
        call(64, 1, (long)buf, len);
        uname();
        print("PID 1 online\n");
    }
    call(57, fd, 0, 0);
    for (;;) {
        print("x1> ");
        len = call(63, 0, (long)buf, sizeof(buf));
        if (len > 0 && buf[0]=='u') uname();
        else print("Commands: uname, help\n");
    }
}
