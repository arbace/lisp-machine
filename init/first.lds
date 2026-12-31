PHDRS { code PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
ENTRY(_start)
SECTIONS
{
  . = 0x400000;
  .text : { *(.text) } :code
  .rodata : { *(.rodata) *(.rodata.*) }
  . = 0x600000;
  .data : { *(.data) } :data
  .bss : { *(.bss) }
}
