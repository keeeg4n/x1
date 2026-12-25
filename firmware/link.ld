ENTRY(_start)
MEMORY {
  rom (rx) : ORIGIN = 0, LENGTH = 4K
  ram (rw) : ORIGIN = 0x10000, LENGTH = 16K
}
SECTIONS {
  .text : { *(.init) *(.text*) *(.rodata*) *(.srodata*) } >rom
  .data : { *(.data*) *(.sdata*) } >ram
  ASSERT(SIZEOF(.data) == 0, "startup does not copy data")
  .bss (NOLOAD) : { _bss = .; *(.bss*) *(.sbss*) . = ALIGN(8); _end = .; } >ram
  _stack = ORIGIN(ram) + LENGTH(ram);
  ASSERT(_end <= _stack - 1024, "stack overlap")
}
