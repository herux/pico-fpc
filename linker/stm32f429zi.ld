/*
 * STM32F429ZI linker script for Free Pascal
 * 2 MB flash, 192 KB SRAM (SRAM1-3). The 64 KB CCM at 0x10000000 is not used.
 *
 * The stack sits at the bottom of RAM on purpose: an overflow runs into an
 * unmapped address and faults at once instead of corrupting variables.
 */
MEMORY
{
    FLASH (rx)  : ORIGIN = 0x08000000, LENGTH = 2048K
    RAM   (rwx) : ORIGIN = 0x20000000, LENGTH = 192K
}

ENTRY(Reset_Handler)

__stack_size = 8K;

SECTIONS
{
    .text : ALIGN(4)
    {
        KEEP(*(.vectors))
        *(.text .text.*)
        *(.rodata .rodata.*)
        *(.fpc .fpc.*)
        . = ALIGN(4);
    } > FLASH

    .stack (NOLOAD) : ALIGN(8)
    {
        __StackBottom = .;
        . = . + __stack_size;
        . = ALIGN(8);
        __StackTop = .;
    } > RAM

    .data : ALIGN(4)
    {
        __data_start = .;
        *(.data .data.*)
        . = ALIGN(4);
        __data_end = .;
    } > RAM AT> FLASH

    __data_source = LOADADDR(.data);

    .bss (NOLOAD) : ALIGN(4)
    {
        __bss_start = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > RAM

    /* Names the FPC embedded RTL may refer to */
    PROVIDE(_stack_top = __StackTop);
    PROVIDE(_data = __data_start);
    PROVIDE(_edata = __data_end);
    PROVIDE(_bss_start = __bss_start);
    PROVIDE(_bss_end = __bss_end);
    PROVIDE(_end = __bss_end);
    PROVIDE(end = __bss_end);

    /DISCARD/ :
    {
        *(.ARM.exidx*)
        *(.ARM.extab*)
    }
}
