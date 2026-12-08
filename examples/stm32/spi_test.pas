{
  SPI loopback test for NUCLEO-F429ZI

  Connect PC12 (MOSI) to PC11 (MISO), both on connector CN8.
  Green LED: data matches. Red LED: mismatch or timeout.
}
program spi_test;

{$mode objfpc}
{$H+}

uses
  stm32, gpio, spi, platform;

const
  PATTERN_LEN = 4;

var
  tx_buf: array[0..PATTERN_LEN - 1] of Byte = ($55, $AA, $0F, $F0);
  rx_buf: array[0..PATTERN_LEN - 1] of Byte;
  i: LongWord;
  ok: Boolean;

begin
  stdio_init_all;

  gpio_init(DEFAULT_LED_PIN);
  gpio_set_dir(DEFAULT_LED_PIN, gdOutput);
  gpio_init(LED_RED_PIN);
  gpio_set_dir(LED_RED_PIN, gdOutput);

  spi_set_pin(spi3_hw, DEFAULT_SPI_SCK_PIN, DEFAULT_SPI_TX_PIN, DEFAULT_SPI_RX_PIN);
  spi_init(spi3_hw, 1000000);

  while True do
  begin
    for i := 0 to PATTERN_LEN - 1 do
      rx_buf[i] := 0;

    ok := spi_write_read_blocking(spi3_hw, @tx_buf[0], @rx_buf[0], PATTERN_LEN) = PATTERN_LEN;
    for i := 0 to PATTERN_LEN - 1 do
      if rx_buf[i] <> tx_buf[i] then
        ok := False;

    gpio_put(DEFAULT_LED_PIN, ok);
    gpio_put(LED_RED_PIN, not ok);
    sleep_ms(200);
  end;
end.
