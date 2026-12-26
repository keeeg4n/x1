ENTRY(_start)
SECTIONS {
    . = 0x80000000;
    .text : { *(.entry) *(.text*) }
    .rodata : { *(.rodata* .srodata*) }
    .data : { *(.data* .sdata*) }
    .bss : { *(.bss* .sbss*) *(COMMON) }
    ASSERT(. <= 0x80010000, "image overlaps completion mailbox")
}
