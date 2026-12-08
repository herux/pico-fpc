{
  SPI master for STM32F429 (SPI1-6), 8-bit frames

  Chip select is a normal GPIO that the caller drives.
  Transfers return the number of bytes done: less than len means a timeout.
}
unit spi;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429, gpio, clocks;

type
  TSPI_CPOL = (SPI_CPOL_0 = 0, SPI_CPOL_1 = 1);
  TSPI_CPHA = (SPI_CPHA_0 = 0, SPI_CPHA_1 = 1);
  TSPI_Order = (SPI_MSB_FIRST = 0, SPI_LSB_FIRST = 1);

const
  SPI_COUNT = 6;

  spi1_hw: PSPI_HW = PSPI_HW(SPI1_BASE);
  spi2_hw: PSPI_HW = PSPI_HW(SPI2_BASE);
  spi3_hw: PSPI_HW = PSPI_HW(SPI3_BASE);
  spi4_hw: PSPI_HW = PSPI_HW(SPI4_BASE);
  spi5_hw: PSPI_HW = PSPI_HW(SPI5_BASE);
  spi6_hw: PSPI_HW = PSPI_HW(SPI6_BASE);

{ Mode 0, MSB first. Returns the actual rate: the highest one that does not
  exceed baudrate, or the slowest possible. 0 when the SPI is unknown. }
function spi_init(spi: PSPI_HW; baudrate: LongWord): LongWord;
procedure spi_deinit(spi: PSPI_HW);
function spi_set_baudrate(spi: PSPI_HW; baudrate: LongWord): LongWord;
procedure spi_set_format(spi: PSPI_HW; cpol: TSPI_CPOL; cpha: TSPI_CPHA; order: TSPI_Order);
procedure spi_set_pin(spi: PSPI_HW; sck_pin, tx_pin, rx_pin: LongWord);

function spi_is_readable(spi: PSPI_HW): Boolean;
function spi_is_writable(spi: PSPI_HW): Boolean;
function spi_is_busy(spi: PSPI_HW): Boolean;

{ txbuf = nil sends zeros, rxbuf = nil discards the received bytes }
function spi_write_read_blocking(spi: PSPI_HW; txbuf, rxbuf: PByte; len: LongWord): LongWord;
function spi_write_blocking(spi: PSPI_HW; src: PByte; len: LongWord): LongWord;
function spi_read_blocking(spi: PSPI_HW; repeated_tx_data: Byte; dst: PByte; len: LongWord): LongWord;

implementation

const
  SPI_CR1_CPHA     = $00000001;
  SPI_CR1_CPOL     = $00000002;
  SPI_CR1_MSTR     = $00000004;
  SPI_CR1_BR       = $00000038;
  SPI_CR1_SPE      = $00000040;
  SPI_CR1_LSBFIRST = $00000080;
  SPI_CR1_SSI      = $00000100;
  SPI_CR1_SSM      = $00000200;
  SPI_SR_RXNE      = $00000001;
  SPI_SR_TXE       = $00000002;
  SPI_SR_BSY       = $00000080;

  { Loop count per byte. Far longer than one byte at the slowest rate. }
  SPI_LIMIT = 200000;

  spi_tab: array[0..SPI_COUNT - 1] of PSPI_HW = (
    PSPI_HW(SPI1_BASE), PSPI_HW(SPI2_BASE), PSPI_HW(SPI3_BASE),
    PSPI_HW(SPI4_BASE), PSPI_HW(SPI5_BASE), PSPI_HW(SPI6_BASE));

  clock_tab: array[0..SPI_COUNT - 1] of LongWord = (
    RCC_APB2ENR_SPI1EN, RCC_APB1ENR_SPI2EN, RCC_APB1ENR_SPI3EN,
    RCC_APB2ENR_SPI4EN, RCC_APB2ENR_SPI5EN, RCC_APB2ENR_SPI6EN);

{ SPI_COUNT when unknown }
function spi_get_index(spi: PSPI_HW): LongWord;
var
  i: LongWord;
begin
  Result := SPI_COUNT;
  for i := 0 to SPI_COUNT - 1 do
    if spi_tab[i] = spi then
      Result := i;
end;

function on_apb1(idx: LongWord): Boolean;
begin
  Result := (idx = 1) or (idx = 2);
end;

function spi_set_baudrate(spi: PSPI_HW; baudrate: LongWord): LongWord;
var
  idx, rate, br: LongWord;
begin
  Result := 0;
  idx := spi_get_index(spi);
  if idx >= SPI_COUNT then
    Exit;

  if on_apb1(idx) then
    rate := clock_get_hz(clk_pclk1) div 2
  else
    rate := clock_get_hz(clk_pclk2) div 2;
  br := 0;
  while (rate > baudrate) and (br < 7) do
  begin
    rate := rate div 2;
    Inc(br);
  end;

  hw_clear_bits(spi^.cr1, SPI_CR1_SPE);
  hw_write_masked(spi^.cr1, br shl 3, SPI_CR1_BR);
  hw_set_bits(spi^.cr1, SPI_CR1_SPE);
  Result := rate;
end;

procedure spi_set_format(spi: PSPI_HW; cpol: TSPI_CPOL; cpha: TSPI_CPHA; order: TSPI_Order);
var
  bits: LongWord;
begin
  bits := 0;
  if cpha = SPI_CPHA_1 then
    bits := bits or SPI_CR1_CPHA;
  if cpol = SPI_CPOL_1 then
    bits := bits or SPI_CR1_CPOL;
  if order = SPI_LSB_FIRST then
    bits := bits or SPI_CR1_LSBFIRST;
  hw_clear_bits(spi^.cr1, SPI_CR1_SPE);
  hw_write_masked(spi^.cr1, bits, SPI_CR1_CPHA or SPI_CR1_CPOL or SPI_CR1_LSBFIRST);
  hw_set_bits(spi^.cr1, SPI_CR1_SPE);
end;

function spi_init(spi: PSPI_HW; baudrate: LongWord): LongWord;
var
  idx: LongWord;
begin
  Result := 0;
  idx := spi_get_index(spi);
  if idx >= SPI_COUNT then
    Exit;

  if on_apb1(idx) then
  begin
    hw_set_bits(rcc_hw^.apb1enr, clock_tab[idx]);
    hw_set_bits(rcc_hw^.apb1rstr, clock_tab[idx]);
    hw_clear_bits(rcc_hw^.apb1rstr, clock_tab[idx]);
  end
  else
  begin
    hw_set_bits(rcc_hw^.apb2enr, clock_tab[idx]);
    hw_set_bits(rcc_hw^.apb2rstr, clock_tab[idx]);
    hw_clear_bits(rcc_hw^.apb2rstr, clock_tab[idx]);
  end;

  { Software chip select, held high so the chip stays master }
  spi^.cr1 := SPI_CR1_MSTR or SPI_CR1_SSM or SPI_CR1_SSI;
  spi^.cr2 := 0;
  Result := spi_set_baudrate(spi, baudrate);
end;

procedure spi_deinit(spi: PSPI_HW);
var
  idx: LongWord;
begin
  idx := spi_get_index(spi);
  if idx >= SPI_COUNT then
    Exit;
  hw_clear_bits(spi^.cr1, SPI_CR1_SPE);
  if on_apb1(idx) then
    hw_clear_bits(rcc_hw^.apb1enr, clock_tab[idx])
  else
    hw_clear_bits(rcc_hw^.apb2enr, clock_tab[idx]);
end;

procedure spi_set_pin(spi: PSPI_HW; sck_pin, tx_pin, rx_pin: LongWord);
var
  af: LongWord;
begin
  { SPI3 uses AF6 on PB3-5 and PC10-12, the others AF5 }
  if spi = spi3_hw then
    af := 6
  else
    af := 5;
  gpio_set_function(sck_pin, af);
  gpio_set_function(tx_pin, af);
  gpio_set_function(rx_pin, af);
  gpio_set_speed(sck_pin, gsFast);
  gpio_set_speed(tx_pin, gsFast);
end;

function spi_is_readable(spi: PSPI_HW): Boolean;
begin
  Result := (spi^.sr and SPI_SR_RXNE) <> 0;
end;

function spi_is_writable(spi: PSPI_HW): Boolean;
begin
  Result := (spi^.sr and SPI_SR_TXE) <> 0;
end;

function spi_is_busy(spi: PSPI_HW): Boolean;
begin
  Result := (spi^.sr and SPI_SR_BSY) <> 0;
end;

function transfer_byte(spi: PSPI_HW; tx: Byte; out rx: Byte): Boolean;
var
  n: LongWord;
begin
  Result := False;
  rx := 0;
  n := SPI_LIMIT;
  while (not spi_is_writable(spi)) and (n > 0) do
    Dec(n);
  if n = 0 then
    Exit;
  spi^.dr := tx;
  n := SPI_LIMIT;
  while (not spi_is_readable(spi)) and (n > 0) do
    Dec(n);
  if n = 0 then
    Exit;
  rx := Byte(spi^.dr and $FF);
  Result := True;
end;

{ The caller may raise chip select right after a transfer, so wait for BSY }
procedure wait_idle(spi: PSPI_HW);
var
  n: LongWord;
begin
  n := SPI_LIMIT;
  while spi_is_busy(spi) and (n > 0) do
    Dec(n);
end;

function spi_write_read_blocking(spi: PSPI_HW; txbuf, rxbuf: PByte; len: LongWord): LongWord;
var
  tx, rx: Byte;
begin
  Result := 0;
  while Result < len do
  begin
    tx := 0;
    if txbuf <> nil then
    begin
      tx := txbuf^;
      Inc(txbuf);
    end;
    if not transfer_byte(spi, tx, rx) then
      Exit;
    if rxbuf <> nil then
    begin
      rxbuf^ := rx;
      Inc(rxbuf);
    end;
    Inc(Result);
  end;
  wait_idle(spi);
end;

function spi_write_blocking(spi: PSPI_HW; src: PByte; len: LongWord): LongWord;
begin
  Result := spi_write_read_blocking(spi, src, nil, len);
end;

function spi_read_blocking(spi: PSPI_HW; repeated_tx_data: Byte; dst: PByte; len: LongWord): LongWord;
var
  rx: Byte;
begin
  Result := 0;
  while Result < len do
  begin
    if not transfer_byte(spi, repeated_tx_data, rx) then
      Exit;
    if dst <> nil then
    begin
      dst^ := rx;
      Inc(dst);
    end;
    Inc(Result);
  end;
  wait_idle(spi);
end;

end.
