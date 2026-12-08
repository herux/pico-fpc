{
  UART echo for NUCLEO-F429ZI

  Uses USART3, which appears as a serial port over the ST-LINK USB cable.
  Serial config: 115200 8N1
}
program uart_echo;

{$mode objfpc}
{$H+}

uses
  stm32, uart, platform;

var
  buf: array[0..63] of Byte;
  count: LongWord;

begin
  stdio_init_all;
  uart_set_pin(uart3_hw, DEFAULT_UART_TX_PIN, DEFAULT_UART_RX_PIN);
  uart_init(uart3_hw, DEFAULT_UART_BAUD_RATE);
  uart_puts(uart3_hw, 'uart_echo ready'#13#10);

  while True do
  begin
    count := uart_read_timeout(uart3_hw, @buf[0], SizeOf(buf), 2000);
    if count > 0 then
      uart_write_timeout(uart3_hw, @buf[0], count, 20000);
  end;
end.
