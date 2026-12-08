{
  STM32F429 register definitions

  Register blocks are plain records on purpose. With a packed record FPC
  writes each register one byte at a time, which peripherals do not accept.
  For the same reason the base pointers are typed constants and not
  "absolute" variables.

  Layout checked against ST's cmsis_device_f4 header (tests/check_registers.py).
}
unit stm32f429;

{$mode objfpc}
{$H+}

interface

const
  FLASH_R_BASE = $40023C00;
  RCC_BASE     = $40023800;
  PWR_BASE     = $40007000;
  IWDG_BASE    = $40003000;
  GPIOA_BASE   = $40020000;
  GPIO_STRIDE  = $00000400;
  USART1_BASE  = $40011000;
  USART2_BASE  = $40004400;
  USART3_BASE  = $40004800;
  UART4_BASE   = $40004C00;
  UART5_BASE   = $40005000;
  USART6_BASE  = $40011400;
  SPI1_BASE    = $40013000;
  SPI2_BASE    = $40003800;
  SPI3_BASE    = $40003C00;
  SPI4_BASE    = $40013400;
  SPI5_BASE    = $40015000;
  SPI6_BASE    = $40015400;
  CAN1_BASE    = $40006400;
  SYSTICK_BASE = $E000E010;
  NVIC_ISER    = $E000E100;
  NVIC_ICER    = $E000E180;
  NVIC_ICPR    = $E000E280;
  NVIC_IPR     = $E000E400;
  SCB_ICSR     = $E000ED04;

type
  TRCC_HW = record
    cr: LongWord;
    pllcfgr: LongWord;
    cfgr: LongWord;
    cir: LongWord;
    ahb1rstr: LongWord;
    ahb2rstr: LongWord;
    ahb3rstr: LongWord;
    _pad0: LongWord;
    apb1rstr: LongWord;
    apb2rstr: LongWord;
    _pad1: array[0..1] of LongWord;
    ahb1enr: LongWord;
    ahb2enr: LongWord;
    ahb3enr: LongWord;
    _pad2: LongWord;
    apb1enr: LongWord;
    apb2enr: LongWord;
    _pad3: array[0..1] of LongWord;
    ahb1lpenr: LongWord;
    ahb2lpenr: LongWord;
    ahb3lpenr: LongWord;
    _pad4: LongWord;
    apb1lpenr: LongWord;
    apb2lpenr: LongWord;
    _pad5: array[0..1] of LongWord;
    bdcr: LongWord;
    csr: LongWord;
  end;
  PRCC_HW = ^TRCC_HW;

  TFLASH_HW = record
    acr: LongWord;
    keyr: LongWord;
    optkeyr: LongWord;
    sr: LongWord;
    cr: LongWord;
    optcr: LongWord;
    optcr1: LongWord;
  end;
  PFLASH_HW = ^TFLASH_HW;

  TPWR_HW = record
    cr: LongWord;
    csr: LongWord;
  end;
  PPWR_HW = ^TPWR_HW;

  TIWDG_HW = record
    kr: LongWord;
    pr: LongWord;
    rlr: LongWord;
    sr: LongWord;
  end;
  PIWDG_HW = ^TIWDG_HW;

  TGPIO_HW = record
    moder: LongWord;
    otyper: LongWord;
    ospeedr: LongWord;
    pupdr: LongWord;
    idr: LongWord;
    odr: LongWord;
    bsrr: LongWord;
    lckr: LongWord;
    afr: array[0..1] of LongWord;
  end;
  PGPIO_HW = ^TGPIO_HW;

  TUART_HW = record
    sr: LongWord;
    dr: LongWord;
    brr: LongWord;
    cr1: LongWord;
    cr2: LongWord;
    cr3: LongWord;
    gtpr: LongWord;
  end;
  PUART_HW = ^TUART_HW;

  TSPI_HW = record
    cr1: LongWord;
    cr2: LongWord;
    sr: LongWord;
    dr: LongWord;
    crcpr: LongWord;
    rxcrcr: LongWord;
    txcrcr: LongWord;
    i2scfgr: LongWord;
    i2spr: LongWord;
  end;
  PSPI_HW = ^TSPI_HW;

  TCAN_TX_MAILBOX = record
    tir: LongWord;
    tdtr: LongWord;
    tdlr: LongWord;
    tdhr: LongWord;
  end;

  TCAN_RX_FIFO = record
    rir: LongWord;
    rdtr: LongWord;
    rdlr: LongWord;
    rdhr: LongWord;
  end;

  TCAN_FILTER = record
    fr1: LongWord;
    fr2: LongWord;
  end;

  TCAN_HW = record
    mcr: LongWord;
    msr: LongWord;
    tsr: LongWord;
    rf0r: LongWord;
    rf1r: LongWord;
    ier: LongWord;
    esr: LongWord;
    btr: LongWord;
    _pad0: array[0..87] of LongWord;
    stxmailbox: array[0..2] of TCAN_TX_MAILBOX;
    sfifomailbox: array[0..1] of TCAN_RX_FIFO;
    _pad1: array[0..11] of LongWord;
    fmr: LongWord;
    fm1r: LongWord;
    _pad2: LongWord;
    fs1r: LongWord;
    _pad3: LongWord;
    ffa1r: LongWord;
    _pad4: LongWord;
    fa1r: LongWord;
    _pad5: array[0..7] of LongWord;
    sfilterregister: array[0..27] of TCAN_FILTER;
  end;
  PCAN_HW = ^TCAN_HW;

  TSYSTICK_HW = record
    ctrl: LongWord;
    load: LongWord;
    val: LongWord;
    calib: LongWord;
  end;
  PSYSTICK_HW = ^TSYSTICK_HW;

const
  RCC_CR_HSION     = $00000001;
  RCC_CR_HSIRDY    = $00000002;
  RCC_CR_HSEON     = $00010000;
  RCC_CR_HSERDY    = $00020000;
  RCC_CR_HSEBYP    = $00040000;
  RCC_CR_PLLON     = $01000000;
  RCC_CR_PLLRDY    = $02000000;
  RCC_PLLCFGR_PLLSRC_HSE = $00400000;
  RCC_CFGR_SW      = $00000003;
  RCC_CFGR_SWS     = $0000000C;
  RCC_CFGR_SW_PLL  = $00000002;
  RCC_CFGR_SWS_PLL = $00000008;
  RCC_CFGR_PPRE1_DIV4 = $00001400;
  RCC_CFGR_PPRE2_DIV2 = $00008000;
  RCC_CSR_RMVF     = $01000000;
  RCC_CSR_IWDGRSTF = $20000000;

  RCC_APB1ENR_SPI2EN   = $00004000;
  RCC_APB1ENR_SPI3EN   = $00008000;
  RCC_APB1ENR_USART2EN = $00020000;
  RCC_APB1ENR_USART3EN = $00040000;
  RCC_APB1ENR_UART4EN  = $00080000;
  RCC_APB1ENR_UART5EN  = $00100000;
  RCC_APB1ENR_CAN1EN   = $02000000;
  RCC_APB1ENR_PWREN    = $10000000;
  RCC_APB2ENR_USART1EN = $00000010;
  RCC_APB2ENR_USART6EN = $00000020;
  RCC_APB2ENR_SPI1EN   = $00001000;
  RCC_APB2ENR_SPI4EN   = $00002000;
  RCC_APB2ENR_SPI5EN   = $00100000;
  RCC_APB2ENR_SPI6EN   = $00200000;

  PWR_CR_VOS        = $0000C000;
  FLASH_ACR_LATENCY_5WS = $00000005;
  FLASH_ACR_PRFTEN  = $00000100;
  FLASH_ACR_ICEN    = $00000200;
  FLASH_ACR_DCEN    = $00000400;

  SCB_ICSR_PENDSTSET_Msk = $04000000;

  USART1_IRQn   = 37;
  USART2_IRQn   = 38;
  USART3_IRQn   = 39;
  UART4_IRQn    = 52;
  UART5_IRQn    = 53;
  USART6_IRQn   = 71;
  CAN1_RX0_IRQn = 20;

  { Register pointers - typed constants, same pattern as rp2040.pas }
  rcc_hw: PRCC_HW = PRCC_HW(RCC_BASE);
  flash_hw: PFLASH_HW = PFLASH_HW(FLASH_R_BASE);
  pwr_hw: PPWR_HW = PPWR_HW(PWR_BASE);
  iwdg_hw: PIWDG_HW = PIWDG_HW(IWDG_BASE);
  systick_hw: PSYSTICK_HW = PSYSTICK_HW(SYSTICK_BASE);

{ Plain read-modify-write. Not atomic: guard with save_and_disable_interrupts
  when an interrupt handler changes the same register. }
procedure hw_set_bits(var reg: LongWord; mask: LongWord);
procedure hw_clear_bits(var reg: LongWord; mask: LongWord);
procedure hw_write_masked(var reg: LongWord; values, mask: LongWord);

implementation

procedure hw_set_bits(var reg: LongWord; mask: LongWord);
begin
  reg := reg or mask;
end;

procedure hw_clear_bits(var reg: LongWord; mask: LongWord);
begin
  reg := reg and (not mask);
end;

procedure hw_write_masked(var reg: LongWord; values, mask: LongWord);
begin
  reg := (reg and (not mask)) or (values and mask);
end;

end.
