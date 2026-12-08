{
  Clock setup for STM32F429

  Target: SYSCLK 168 MHz, APB1 42 MHz, APB2 84 MHz.
  168 MHz instead of 180 MHz keeps over-drive mode off.
  If the external clock is missing, the PLL runs from the internal 16 MHz
  oscillator. The frequencies are the same but less accurate: good enough to
  report a fault, not good enough for CAN in production.
}
unit clocks;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429, platform;

const
  clk_sys   = 0;
  clk_pclk1 = 1;
  clk_pclk2 = 2;
  CLK_COUNT = 3;

type
  TClockSource = (csHSI, csPLL_HSI, csPLL_HSE);

function clocks_init: TClockSource;
function clock_source: TClockSource;
function clock_get_hz(clk_index: LongWord): LongWord;

implementation

const
  CLOCK_TIMEOUT = 1000000;
  HSI_HZ = 16000000;

  { PLL input 2 MHz; VCO 336 MHz; /2 = 168 MHz; /7 = 48 MHz }
  PLL_IN_HZ = 2000000;
  PLL_N = 168;
  PLL_Q = 7;

var
  configured_freq: array[0..CLK_COUNT - 1] of LongWord;
  current_source: TClockSource;

function wait_bits(var reg: LongWord; mask, expected: LongWord): Boolean;
var
  n: LongWord;
begin
  n := CLOCK_TIMEOUT;
  while ((reg and mask) <> expected) and (n > 0) do
    Dec(n);
  Result := (reg and mask) = expected;
end;

procedure set_freq(sys, pclk1, pclk2: LongWord);
begin
  configured_freq[clk_sys] := sys;
  configured_freq[clk_pclk1] := pclk1;
  configured_freq[clk_pclk2] := pclk2;
end;

function clocks_init: TClockSource;
var
  use_hse: Boolean;
  pll: LongWord;
begin
  { Start from a known state: run on HSI with the PLL off }
  hw_set_bits(rcc_hw^.cr, RCC_CR_HSION);
  wait_bits(rcc_hw^.cr, RCC_CR_HSIRDY, RCC_CR_HSIRDY);
  hw_clear_bits(rcc_hw^.cfgr, RCC_CFGR_SW);
  wait_bits(rcc_hw^.cfgr, RCC_CFGR_SWS, 0);
  rcc_hw^.cfgr := 0;
  hw_clear_bits(rcc_hw^.cr, RCC_CR_PLLON);
  wait_bits(rcc_hw^.cr, RCC_CR_PLLRDY, 0);
  set_freq(HSI_HZ, HSI_HZ, HSI_HZ);
  current_source := csHSI;
  Result := csHSI;

  { Regulator scale 1, needed above 144 MHz }
  hw_set_bits(rcc_hw^.apb1enr, RCC_APB1ENR_PWREN);
  pll := rcc_hw^.apb1enr;
  hw_set_bits(pwr_hw^.cr, PWR_CR_VOS);

  { The bypass bit can only change while HSE is off }
  hw_clear_bits(rcc_hw^.cr, RCC_CR_HSEON);
  wait_bits(rcc_hw^.cr, RCC_CR_HSERDY, 0);
  if BOARD_HSE_BYPASS then
    hw_set_bits(rcc_hw^.cr, RCC_CR_HSEBYP)
  else
    hw_clear_bits(rcc_hw^.cr, RCC_CR_HSEBYP);
  hw_set_bits(rcc_hw^.cr, RCC_CR_HSEON);
  use_hse := wait_bits(rcc_hw^.cr, RCC_CR_HSERDY, RCC_CR_HSERDY);

  if use_hse then
    pll := (BOARD_HSE_HZ div PLL_IN_HZ) or RCC_PLLCFGR_PLLSRC_HSE
  else
    pll := HSI_HZ div PLL_IN_HZ;
  { PLLP field 0 means divide by 2 }
  pll := pll or (LongWord(PLL_N) shl 6) or (LongWord(PLL_Q) shl 24);
  rcc_hw^.pllcfgr := pll;

  hw_set_bits(rcc_hw^.cr, RCC_CR_PLLON);
  if not wait_bits(rcc_hw^.cr, RCC_CR_PLLRDY, RCC_CR_PLLRDY) then
    Exit;

  { Flash wait states must be in place before the clock goes up }
  flash_hw^.acr := FLASH_ACR_LATENCY_5WS or FLASH_ACR_PRFTEN or
                   FLASH_ACR_ICEN or FLASH_ACR_DCEN;
  if not wait_bits(flash_hw^.acr, $0000000F, FLASH_ACR_LATENCY_5WS) then
    Exit;

  rcc_hw^.cfgr := RCC_CFGR_PPRE1_DIV4 or RCC_CFGR_PPRE2_DIV2;
  hw_write_masked(rcc_hw^.cfgr, RCC_CFGR_SW_PLL, RCC_CFGR_SW);
  if not wait_bits(rcc_hw^.cfgr, RCC_CFGR_SWS, RCC_CFGR_SWS_PLL) then
  begin
    rcc_hw^.cfgr := 0;
    Exit;
  end;

  set_freq(168000000, 42000000, 84000000);
  if use_hse then
    current_source := csPLL_HSE
  else
    current_source := csPLL_HSI;
  Result := current_source;
end;

function clock_source: TClockSource;
begin
  Result := current_source;
end;

function clock_get_hz(clk_index: LongWord): LongWord;
begin
  if clk_index < CLK_COUNT then
    Result := configured_freq[clk_index]
  else
    Result := 0;
end;

end.
