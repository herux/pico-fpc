/*
 * Startup code for Free Pascal on STM32F429 (Cortex-M4)
 *
 * Handler names follow ST's CMSIS names. Every handler is weak: a Pascal
 * procedure declared with [public, alias: 'USART3_IRQHandler'] replaces it.
 */

.syntax unified
.cpu cortex-m4
.thumb

.section .vectors, "a", %progbits
.align 2
.global __vectors
.type __vectors, %object
__vectors:
    .word __StackTop
    .word Reset_Handler
    .word NMI_Handler                     /* exception 2 */
    .word HardFault_Handler               /* exception 3 */
    .word MemManage_Handler               /* exception 4 */
    .word BusFault_Handler                /* exception 5 */
    .word UsageFault_Handler              /* exception 6 */
    .word 0                               /* exception 7 */
    .word 0                               /* exception 8 */
    .word 0                               /* exception 9 */
    .word 0                               /* exception 10 */
    .word SVC_Handler                     /* exception 11 */
    .word DebugMon_Handler                /* exception 12 */
    .word 0                               /* exception 13 */
    .word PendSV_Handler                  /* exception 14 */
    .word SysTick_Handler                 /* exception 15 */
    .word WWDG_IRQHandler                 /* IRQ 0 */
    .word PVD_IRQHandler                  /* IRQ 1 */
    .word TAMP_STAMP_IRQHandler           /* IRQ 2 */
    .word RTC_WKUP_IRQHandler             /* IRQ 3 */
    .word FLASH_IRQHandler                /* IRQ 4 */
    .word RCC_IRQHandler                  /* IRQ 5 */
    .word EXTI0_IRQHandler                /* IRQ 6 */
    .word EXTI1_IRQHandler                /* IRQ 7 */
    .word EXTI2_IRQHandler                /* IRQ 8 */
    .word EXTI3_IRQHandler                /* IRQ 9 */
    .word EXTI4_IRQHandler                /* IRQ 10 */
    .word DMA1_Stream0_IRQHandler         /* IRQ 11 */
    .word DMA1_Stream1_IRQHandler         /* IRQ 12 */
    .word DMA1_Stream2_IRQHandler         /* IRQ 13 */
    .word DMA1_Stream3_IRQHandler         /* IRQ 14 */
    .word DMA1_Stream4_IRQHandler         /* IRQ 15 */
    .word DMA1_Stream5_IRQHandler         /* IRQ 16 */
    .word DMA1_Stream6_IRQHandler         /* IRQ 17 */
    .word ADC_IRQHandler                  /* IRQ 18 */
    .word CAN1_TX_IRQHandler              /* IRQ 19 */
    .word CAN1_RX0_IRQHandler             /* IRQ 20 */
    .word CAN1_RX1_IRQHandler             /* IRQ 21 */
    .word CAN1_SCE_IRQHandler             /* IRQ 22 */
    .word EXTI9_5_IRQHandler              /* IRQ 23 */
    .word TIM1_BRK_TIM9_IRQHandler        /* IRQ 24 */
    .word TIM1_UP_TIM10_IRQHandler        /* IRQ 25 */
    .word TIM1_TRG_COM_TIM11_IRQHandler   /* IRQ 26 */
    .word TIM1_CC_IRQHandler              /* IRQ 27 */
    .word TIM2_IRQHandler                 /* IRQ 28 */
    .word TIM3_IRQHandler                 /* IRQ 29 */
    .word TIM4_IRQHandler                 /* IRQ 30 */
    .word I2C1_EV_IRQHandler              /* IRQ 31 */
    .word I2C1_ER_IRQHandler              /* IRQ 32 */
    .word I2C2_EV_IRQHandler              /* IRQ 33 */
    .word I2C2_ER_IRQHandler              /* IRQ 34 */
    .word SPI1_IRQHandler                 /* IRQ 35 */
    .word SPI2_IRQHandler                 /* IRQ 36 */
    .word USART1_IRQHandler               /* IRQ 37 */
    .word USART2_IRQHandler               /* IRQ 38 */
    .word USART3_IRQHandler               /* IRQ 39 */
    .word EXTI15_10_IRQHandler            /* IRQ 40 */
    .word RTC_Alarm_IRQHandler            /* IRQ 41 */
    .word OTG_FS_WKUP_IRQHandler          /* IRQ 42 */
    .word TIM8_BRK_TIM12_IRQHandler       /* IRQ 43 */
    .word TIM8_UP_TIM13_IRQHandler        /* IRQ 44 */
    .word TIM8_TRG_COM_TIM14_IRQHandler   /* IRQ 45 */
    .word TIM8_CC_IRQHandler              /* IRQ 46 */
    .word DMA1_Stream7_IRQHandler         /* IRQ 47 */
    .word FMC_IRQHandler                  /* IRQ 48 */
    .word SDIO_IRQHandler                 /* IRQ 49 */
    .word TIM5_IRQHandler                 /* IRQ 50 */
    .word SPI3_IRQHandler                 /* IRQ 51 */
    .word UART4_IRQHandler                /* IRQ 52 */
    .word UART5_IRQHandler                /* IRQ 53 */
    .word TIM6_DAC_IRQHandler             /* IRQ 54 */
    .word TIM7_IRQHandler                 /* IRQ 55 */
    .word DMA2_Stream0_IRQHandler         /* IRQ 56 */
    .word DMA2_Stream1_IRQHandler         /* IRQ 57 */
    .word DMA2_Stream2_IRQHandler         /* IRQ 58 */
    .word DMA2_Stream3_IRQHandler         /* IRQ 59 */
    .word DMA2_Stream4_IRQHandler         /* IRQ 60 */
    .word ETH_IRQHandler                  /* IRQ 61 */
    .word ETH_WKUP_IRQHandler             /* IRQ 62 */
    .word CAN2_TX_IRQHandler              /* IRQ 63 */
    .word CAN2_RX0_IRQHandler             /* IRQ 64 */
    .word CAN2_RX1_IRQHandler             /* IRQ 65 */
    .word CAN2_SCE_IRQHandler             /* IRQ 66 */
    .word OTG_FS_IRQHandler               /* IRQ 67 */
    .word DMA2_Stream5_IRQHandler         /* IRQ 68 */
    .word DMA2_Stream6_IRQHandler         /* IRQ 69 */
    .word DMA2_Stream7_IRQHandler         /* IRQ 70 */
    .word USART6_IRQHandler               /* IRQ 71 */
    .word I2C3_EV_IRQHandler              /* IRQ 72 */
    .word I2C3_ER_IRQHandler              /* IRQ 73 */
    .word OTG_HS_EP1_OUT_IRQHandler       /* IRQ 74 */
    .word OTG_HS_EP1_IN_IRQHandler        /* IRQ 75 */
    .word OTG_HS_WKUP_IRQHandler          /* IRQ 76 */
    .word OTG_HS_IRQHandler               /* IRQ 77 */
    .word DCMI_IRQHandler                 /* IRQ 78 */
    .word 0                               /* IRQ 79 */
    .word HASH_RNG_IRQHandler             /* IRQ 80 */
    .word FPU_IRQHandler                  /* IRQ 81 */
    .word UART7_IRQHandler                /* IRQ 82 */
    .word UART8_IRQHandler                /* IRQ 83 */
    .word SPI4_IRQHandler                 /* IRQ 84 */
    .word SPI5_IRQHandler                 /* IRQ 85 */
    .word SPI6_IRQHandler                 /* IRQ 86 */
    .word SAI1_IRQHandler                 /* IRQ 87 */
    .word LTDC_IRQHandler                 /* IRQ 88 */
    .word LTDC_ER_IRQHandler              /* IRQ 89 */
    .word DMA2D_IRQHandler                /* IRQ 90 */
.size __vectors, . - __vectors

.section .text.Reset_Handler, "ax", %progbits
.thumb_func
.global Reset_Handler
.type Reset_Handler, %function
Reset_Handler:
    cpsid i
    ldr r0, =__StackTop
    mov sp, r0

    /* Vector table may sit behind a bootloader, so set VTOR explicitly */
    ldr r0, =0xE000ED08
    ldr r1, =__vectors
    str r1, [r0]

    /* Copy .data from flash to RAM */
    ldr r1, =__data_source
    ldr r2, =__data_start
    ldr r3, =__data_end
1:  cmp r2, r3
    bhs 2f
    ldr r0, [r1], #4
    str r0, [r2], #4
    b 1b

    /* Clear .bss */
2:  ldr r1, =__bss_start
    ldr r2, =__bss_end
    movs r0, #0
3:  cmp r1, r2
    bhs 4f
    str r0, [r1], #4
    b 3b

4:  dsb
    isb
    cpsie i
    bl PASCALMAIN
    b _haltproc
.size Reset_Handler, . - Reset_Handler

/*
 * Unhandled interrupt, fault, or end of program: stop here. If the watchdog
 * is running it resets the chip, so the outputs return to their safe state.
 */
.section .text.Default_Handler, "ax", %progbits
.thumb_func
.global _haltproc
.type _haltproc, %function
_haltproc:
    cpsid i
.thumb_func
.global Default_Handler
.type Default_Handler, %function
Default_Handler:
    b Default_Handler
.size Default_Handler, . - Default_Handler

/*
 * FPC emits this RTL stub without a Thumb function type, and GNU ld refuses to
 * call it. stm32.mk makes the RTL copy weak, so this one is used instead.
 */
.section .text.system_exit, "ax", %progbits
.thumb_func
.global SYSTEM_$$_SYSTEM_EXIT
.type SYSTEM_$$_SYSTEM_EXIT, %function
SYSTEM_$$_SYSTEM_EXIT:
    b _haltproc

/* function save_and_disable_interrupts: LongWord */
.section .text.mcu_irq_save, "ax", %progbits
.thumb_func
.global mcu_irq_save
.type mcu_irq_save, %function
mcu_irq_save:
    mrs r0, primask
    cpsid i
    bx lr

/* procedure restore_interrupts(status: LongWord) */
.section .text.mcu_irq_restore, "ax", %progbits
.thumb_func
.global mcu_irq_restore
.type mcu_irq_restore, %function
mcu_irq_restore:
    msr primask, r0
    isb
    bx lr

/* procedure mcu_reset: full system reset through AIRCR */
.section .text.mcu_system_reset, "ax", %progbits
.thumb_func
.global mcu_system_reset
.type mcu_system_reset, %function
mcu_system_reset:
    dsb
    ldr r0, =0xE000ED0C
    ldr r1, =0x05FA0004
    str r1, [r0]
    dsb
5:  b 5b

.macro weak_handler name
    .weak \name
    .thumb_set \name, Default_Handler
.endm

weak_handler NMI_Handler
weak_handler HardFault_Handler
weak_handler MemManage_Handler
weak_handler BusFault_Handler
weak_handler UsageFault_Handler
weak_handler SVC_Handler
weak_handler DebugMon_Handler
weak_handler PendSV_Handler
weak_handler SysTick_Handler
weak_handler WWDG_IRQHandler
weak_handler PVD_IRQHandler
weak_handler TAMP_STAMP_IRQHandler
weak_handler RTC_WKUP_IRQHandler
weak_handler FLASH_IRQHandler
weak_handler RCC_IRQHandler
weak_handler EXTI0_IRQHandler
weak_handler EXTI1_IRQHandler
weak_handler EXTI2_IRQHandler
weak_handler EXTI3_IRQHandler
weak_handler EXTI4_IRQHandler
weak_handler DMA1_Stream0_IRQHandler
weak_handler DMA1_Stream1_IRQHandler
weak_handler DMA1_Stream2_IRQHandler
weak_handler DMA1_Stream3_IRQHandler
weak_handler DMA1_Stream4_IRQHandler
weak_handler DMA1_Stream5_IRQHandler
weak_handler DMA1_Stream6_IRQHandler
weak_handler ADC_IRQHandler
weak_handler CAN1_TX_IRQHandler
weak_handler CAN1_RX0_IRQHandler
weak_handler CAN1_RX1_IRQHandler
weak_handler CAN1_SCE_IRQHandler
weak_handler EXTI9_5_IRQHandler
weak_handler TIM1_BRK_TIM9_IRQHandler
weak_handler TIM1_UP_TIM10_IRQHandler
weak_handler TIM1_TRG_COM_TIM11_IRQHandler
weak_handler TIM1_CC_IRQHandler
weak_handler TIM2_IRQHandler
weak_handler TIM3_IRQHandler
weak_handler TIM4_IRQHandler
weak_handler I2C1_EV_IRQHandler
weak_handler I2C1_ER_IRQHandler
weak_handler I2C2_EV_IRQHandler
weak_handler I2C2_ER_IRQHandler
weak_handler SPI1_IRQHandler
weak_handler SPI2_IRQHandler
weak_handler USART1_IRQHandler
weak_handler USART2_IRQHandler
weak_handler USART3_IRQHandler
weak_handler EXTI15_10_IRQHandler
weak_handler RTC_Alarm_IRQHandler
weak_handler OTG_FS_WKUP_IRQHandler
weak_handler TIM8_BRK_TIM12_IRQHandler
weak_handler TIM8_UP_TIM13_IRQHandler
weak_handler TIM8_TRG_COM_TIM14_IRQHandler
weak_handler TIM8_CC_IRQHandler
weak_handler DMA1_Stream7_IRQHandler
weak_handler FMC_IRQHandler
weak_handler SDIO_IRQHandler
weak_handler TIM5_IRQHandler
weak_handler SPI3_IRQHandler
weak_handler UART4_IRQHandler
weak_handler UART5_IRQHandler
weak_handler TIM6_DAC_IRQHandler
weak_handler TIM7_IRQHandler
weak_handler DMA2_Stream0_IRQHandler
weak_handler DMA2_Stream1_IRQHandler
weak_handler DMA2_Stream2_IRQHandler
weak_handler DMA2_Stream3_IRQHandler
weak_handler DMA2_Stream4_IRQHandler
weak_handler ETH_IRQHandler
weak_handler ETH_WKUP_IRQHandler
weak_handler CAN2_TX_IRQHandler
weak_handler CAN2_RX0_IRQHandler
weak_handler CAN2_RX1_IRQHandler
weak_handler CAN2_SCE_IRQHandler
weak_handler OTG_FS_IRQHandler
weak_handler DMA2_Stream5_IRQHandler
weak_handler DMA2_Stream6_IRQHandler
weak_handler DMA2_Stream7_IRQHandler
weak_handler USART6_IRQHandler
weak_handler I2C3_EV_IRQHandler
weak_handler I2C3_ER_IRQHandler
weak_handler OTG_HS_EP1_OUT_IRQHandler
weak_handler OTG_HS_EP1_IN_IRQHandler
weak_handler OTG_HS_WKUP_IRQHandler
weak_handler OTG_HS_IRQHandler
weak_handler DCMI_IRQHandler
weak_handler HASH_RNG_IRQHandler
weak_handler FPU_IRQHandler
weak_handler UART7_IRQHandler
weak_handler UART8_IRQHandler
weak_handler SPI4_IRQHandler
weak_handler SPI5_IRQHandler
weak_handler SPI6_IRQHandler
weak_handler SAI1_IRQHandler
weak_handler LTDC_IRQHandler
weak_handler LTDC_ER_IRQHandler
weak_handler DMA2D_IRQHandler
