{
  UART for STM32F429 (USART1-3, UART4-5, USART6)

  Reception uses an interrupt and a ring buffer, because the peripheral holds
  only one byte. Transmission is polled, with a time limit.
}
unit uart;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429, gpio, clocks, irq, stm32;

const
  UART_COUNT = 6;
  UART_RX_BUFFER = 256;  { power of two }

  uart1_hw: PUART_HW = PUART_HW(USART1_BASE);
  uart2_hw: PUART_HW = PUART_HW(USART2_BASE);
  uart3_hw: PUART_HW = PUART_HW(USART3_BASE);
  uart4_hw: PUART_HW = PUART_HW(UART4_BASE);
  uart5_hw: PUART_HW = PUART_HW(UART5_BASE);
  uart6_hw: PUART_HW = PUART_HW(USART6_BASE);

{ 8N1. Returns the actual baud rate, 0 when the UART is unknown. }
function uart_init(uart: PUART_HW; baudrate: LongWord): LongWord;
procedure uart_deinit(uart: PUART_HW);
function uart_set_baudrate(uart: PUART_HW; baudrate: LongWord): LongWord;

{ data_bits 7 or 8, stop_bits 1 or 2, parity True = even.
  7 bits without parity does not exist on this chip and returns False. }
function uart_set_format(uart: PUART_HW; data_bits, stop_bits: LongWord; parity: Boolean): Boolean;
procedure uart_set_pin(uart: PUART_HW; tx_pin, rx_pin: LongWord);

function uart_is_writable(uart: PUART_HW): Boolean;
function uart_is_readable(uart: PUART_HW): Boolean;
procedure uart_putc(uart: PUART_HW; c: Char);
procedure uart_puts(uart: PUART_HW; const s: string);

{ Waits without limit. Control code should use uart_read_timeout. }
function uart_getc(uart: PUART_HW): Char;

{ Reads up to len bytes and returns how many arrived within timeout_us }
function uart_read_timeout(uart: PUART_HW; dst: PByte; len, timeout_us: LongWord): LongWord;

{ Returns False when the data was not fully sent within timeout_us }
function uart_write_timeout(uart: PUART_HW; src: PByte; len, timeout_us: LongWord): Boolean;

{ Half-duplex RS485: raises de_pin, sends, waits for the last stop bit, then
  lowers de_pin. Configure de_pin as an output first. }
function uart_rs485_write(uart: PUART_HW; de_pin: LongWord; src: PByte; len, timeout_us: LongWord): Boolean;

procedure uart_rx_flush(uart: PUART_HW);

{ Parity, framing and overrun errors since uart_init }
function uart_error_count(uart: PUART_HW): LongWord;

implementation

const
  USART_SR_PE    = $00000001;
  USART_SR_FE    = $00000002;
  USART_SR_ORE   = $00000008;
  USART_SR_RXNE  = $00000020;
  USART_SR_TC    = $00000040;
  USART_SR_TXE   = $00000080;

  USART_CR1_RE     = $00000004;
  USART_CR1_TE     = $00000008;
  USART_CR1_RXNEIE = $00000020;
  USART_CR1_PCE    = $00000400;
  USART_CR1_M      = $00001000;
  USART_CR1_UE     = $00002000;
  USART_CR2_STOP_1 = $00002000;

  PUTC_LIMIT = 10000000;

  uart_tab: array[0..UART_COUNT - 1] of PUART_HW = (
    PUART_HW(USART1_BASE), PUART_HW(USART2_BASE), PUART_HW(USART3_BASE),
    PUART_HW(UART4_BASE), PUART_HW(UART5_BASE), PUART_HW(USART6_BASE));

  irq_tab: array[0..UART_COUNT - 1] of LongWord = (
    USART1_IRQn, USART2_IRQn, USART3_IRQn, UART4_IRQn, UART5_IRQn, USART6_IRQn);

  clock_tab: array[0..UART_COUNT - 1] of LongWord = (
    RCC_APB2ENR_USART1EN, RCC_APB1ENR_USART2EN, RCC_APB1ENR_USART3EN,
    RCC_APB1ENR_UART4EN, RCC_APB1ENR_UART5EN, RCC_APB2ENR_USART6EN);

var
  rx_buf: array[0..UART_COUNT - 1, 0..UART_RX_BUFFER - 1] of Byte;
  rx_head: array[0..UART_COUNT - 1] of LongWord;  { written by the interrupt }
  rx_tail: array[0..UART_COUNT - 1] of LongWord;  { written by the reader }
  rx_errors: array[0..UART_COUNT - 1] of LongWord;
  rx_mask: array[0..UART_COUNT - 1] of Byte;

{ UART_COUNT when unknown }
function uart_get_index(uart: PUART_HW): LongWord;
var
  i: LongWord;
begin
  Result := UART_COUNT;
  for i := 0 to UART_COUNT - 1 do
    if uart_tab[i] = uart then
      Result := i;
end;

function on_apb2(idx: LongWord): Boolean;
begin
  Result := (idx = 0) or (idx = 5);
end;

procedure uart_rx_irq(idx: LongWord);
var
  hw: PUART_HW;
  sr, data, next: LongWord;
begin
  hw := uart_tab[idx];
  sr := hw^.sr;
  { Reading SR and then DR clears RXNE and the error flags }
  data := hw^.dr;

  if (sr and (USART_SR_PE or USART_SR_FE or USART_SR_ORE)) <> 0 then
    Inc(rx_errors[idx]);

  { A byte with a parity or framing error is dropped }
  if ((sr and USART_SR_RXNE) = 0) or ((sr and (USART_SR_PE or USART_SR_FE)) <> 0) then
    Exit;

  next := (rx_head[idx] + 1) and (UART_RX_BUFFER - 1);
  if next = rx_tail[idx] then
    Inc(rx_errors[idx])
  else
  begin
    rx_buf[idx, rx_head[idx]] := Byte(data) and rx_mask[idx];
    rx_head[idx] := next;
  end;
end;

procedure usart1_irq; [public, alias: 'USART1_IRQHandler'];
begin
  uart_rx_irq(0);
end;

procedure usart2_irq; [public, alias: 'USART2_IRQHandler'];
begin
  uart_rx_irq(1);
end;

procedure usart3_irq; [public, alias: 'USART3_IRQHandler'];
begin
  uart_rx_irq(2);
end;

procedure uart4_irq; [public, alias: 'UART4_IRQHandler'];
begin
  uart_rx_irq(3);
end;

procedure uart5_irq; [public, alias: 'UART5_IRQHandler'];
begin
  uart_rx_irq(4);
end;

procedure usart6_irq; [public, alias: 'USART6_IRQHandler'];
begin
  uart_rx_irq(5);
end;

function uart_set_baudrate(uart: PUART_HW; baudrate: LongWord): LongWord;
var
  idx, pclk, divisor: LongWord;
begin
  Result := 0;
  idx := uart_get_index(uart);
  if (idx >= UART_COUNT) or (baudrate = 0) then
    Exit;

  if on_apb2(idx) then
    pclk := clock_get_hz(clk_pclk2)
  else
    pclk := clock_get_hz(clk_pclk1);

  { With 16x oversampling BRR is simply pclk / baudrate }
  divisor := (pclk + (baudrate div 2)) div baudrate;
  if (divisor < 16) or (divisor > $FFFF) then
    Exit;
  uart^.brr := divisor;
  Result := pclk div divisor;
end;

function uart_init(uart: PUART_HW; baudrate: LongWord): LongWord;
var
  idx: LongWord;
begin
  Result := 0;
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;

  irq_set_enabled(irq_tab[idx], False);
  if on_apb2(idx) then
  begin
    hw_set_bits(rcc_hw^.apb2enr, clock_tab[idx]);
    { The reset bits have the same positions as the clock bits }
    hw_set_bits(rcc_hw^.apb2rstr, clock_tab[idx]);
    hw_clear_bits(rcc_hw^.apb2rstr, clock_tab[idx]);
  end
  else
  begin
    hw_set_bits(rcc_hw^.apb1enr, clock_tab[idx]);
    hw_set_bits(rcc_hw^.apb1rstr, clock_tab[idx]);
    hw_clear_bits(rcc_hw^.apb1rstr, clock_tab[idx]);
  end;

  rx_head[idx] := 0;
  rx_tail[idx] := 0;
  rx_errors[idx] := 0;
  rx_mask[idx] := $FF;

  Result := uart_set_baudrate(uart, baudrate);
  if Result = 0 then
    Exit;

  uart^.cr2 := 0;
  uart^.cr3 := 0;
  uart^.cr1 := USART_CR1_UE or USART_CR1_TE or USART_CR1_RE or USART_CR1_RXNEIE;
  irq_set_priority(irq_tab[idx], 5);
  irq_set_enabled(irq_tab[idx], True);
end;

procedure uart_deinit(uart: PUART_HW);
var
  idx: LongWord;
begin
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;
  irq_set_enabled(irq_tab[idx], False);
  uart^.cr1 := 0;
  if on_apb2(idx) then
    hw_clear_bits(rcc_hw^.apb2enr, clock_tab[idx])
  else
    hw_clear_bits(rcc_hw^.apb1enr, clock_tab[idx]);
end;

function uart_set_format(uart: PUART_HW; data_bits, stop_bits: LongWord; parity: Boolean): Boolean;
var
  idx, bits: LongWord;
begin
  Result := False;
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;
  if (stop_bits < 1) or (stop_bits > 2) then
    Exit;

  { The word length counts the parity bit: 8E1 is a 9-bit word }
  if (data_bits = 8) and parity then
    bits := USART_CR1_M or USART_CR1_PCE
  else if (data_bits = 8) then
    bits := 0
  else if (data_bits = 7) and parity then
    bits := USART_CR1_PCE
  else
    Exit;

  hw_clear_bits(uart^.cr1, USART_CR1_UE);
  hw_write_masked(uart^.cr1, bits, USART_CR1_M or USART_CR1_PCE);
  if stop_bits = 2 then
    uart^.cr2 := USART_CR2_STOP_1
  else
    uart^.cr2 := 0;
  if data_bits = 7 then
    rx_mask[idx] := $7F
  else
    rx_mask[idx] := $FF;
  hw_set_bits(uart^.cr1, USART_CR1_UE);
  Result := True;
end;

procedure uart_set_pin(uart: PUART_HW; tx_pin, rx_pin: LongWord);
var
  idx, af: LongWord;
begin
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;
  if idx <= 2 then
    af := 7
  else
    af := 8;
  gpio_set_function(tx_pin, af);
  gpio_set_function(rx_pin, af);
  { Keeps the line idle when nothing is connected }
  gpio_pull_up(rx_pin);
end;

function uart_is_writable(uart: PUART_HW): Boolean;
begin
  Result := (uart^.sr and USART_SR_TXE) <> 0;
end;

function uart_is_readable(uart: PUART_HW): Boolean;
var
  idx: LongWord;
begin
  Result := False;
  idx := uart_get_index(uart);
  if idx < UART_COUNT then
    Result := rx_head[idx] <> rx_tail[idx];
end;

procedure uart_putc(uart: PUART_HW; c: Char);
var
  n: LongWord;
begin
  n := PUTC_LIMIT;
  while (not uart_is_writable(uart)) and (n > 0) do
    Dec(n);
  if n > 0 then
    uart^.dr := Ord(c);
end;

procedure uart_puts(uart: PUART_HW; const s: string);
var
  i: LongInt;
begin
  for i := 1 to Length(s) do
    uart_putc(uart, s[i]);
end;

function pop_byte(idx: LongWord): Byte;
begin
  Result := rx_buf[idx, rx_tail[idx]];
  rx_tail[idx] := (rx_tail[idx] + 1) and (UART_RX_BUFFER - 1);
end;

function uart_getc(uart: PUART_HW): Char;
var
  idx: LongWord;
begin
  Result := #0;
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;
  while rx_head[idx] = rx_tail[idx] do
    { wait };
  Result := Chr(pop_byte(idx));
end;

function uart_read_timeout(uart: PUART_HW; dst: PByte; len, timeout_us: LongWord): LongWord;
var
  idx, start: LongWord;
begin
  Result := 0;
  idx := uart_get_index(uart);
  if idx >= UART_COUNT then
    Exit;
  start := time_us_32;
  while Result < len do
  begin
    if rx_head[idx] <> rx_tail[idx] then
    begin
      dst^ := pop_byte(idx);
      Inc(dst);
      Inc(Result);
    end
    else if LongWord(time_us_32 - start) >= timeout_us then
      Exit;
  end;
end;

function uart_write_timeout(uart: PUART_HW; src: PByte; len, timeout_us: LongWord): Boolean;
var
  start: LongWord;
begin
  Result := False;
  start := time_us_32;
  while len > 0 do
  begin
    while not uart_is_writable(uart) do
      if LongWord(time_us_32 - start) >= timeout_us then
        Exit;
    uart^.dr := src^;
    Inc(src);
    Dec(len);
  end;
  while (uart^.sr and USART_SR_TC) = 0 do
    if LongWord(time_us_32 - start) >= timeout_us then
      Exit;
  Result := True;
end;

function uart_rs485_write(uart: PUART_HW; de_pin: LongWord; src: PByte; len, timeout_us: LongWord): Boolean;
begin
  gpio_put(de_pin, True);
  Result := uart_write_timeout(uart, src, len, timeout_us);
  gpio_put(de_pin, False);
end;

procedure uart_rx_flush(uart: PUART_HW);
var
  idx: LongWord;
begin
  idx := uart_get_index(uart);
  if idx < UART_COUNT then
    rx_tail[idx] := rx_head[idx];
end;

function uart_error_count(uart: PUART_HW): LongWord;
var
  idx: LongWord;
begin
  Result := 0;
  idx := uart_get_index(uart);
  if idx < UART_COUNT then
    Result := rx_errors[idx];
end;

end.
