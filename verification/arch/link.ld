ENTRY(_start)
SECTIONS {
  . = 0x80000000;
  .text : { *(.text*) }
  . = ALIGN(4096);
  .data : { *(.data*) *(.rodata*) *(.bss*) }
  .host (DEFINED(HOST) ? HOST : 0x8000fff0) : { *(.host) }
}
