{
  Blink for NUCLEO-F429ZI

  Green LED: 500 ms on, 500 ms off. Blue LED on: the external clock works.
  Red LED on: running from the internal oscillator.
}
program blink;

{$mode objfpc}
{$H+}

uses
  stm32, clocks, gpio, platform;

begin
  stdio_init_all;

  gpio_init(DEFAULT_LED_PIN);
  gpio_set_dir(DEFAULT_LED_PIN, gdOutput);
  gpio_init(LED_BLUE_PIN);
  gpio_set_dir(LED_BLUE_PIN, gdOutput);
  gpio_init(LED_RED_PIN);
  gpio_set_dir(LED_RED_PIN, gdOutput);

  gpio_put(LED_BLUE_PIN, clock_source = csPLL_HSE);
  gpio_put(LED_RED_PIN, clock_source <> csPLL_HSE);

  while True do
  begin
    gpio_toggle(DEFAULT_LED_PIN);
    sleep_ms(500);
  end;
end.
