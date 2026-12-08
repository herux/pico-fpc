{
  Watchdog test for NUCLEO-F429ZI

  Green LED blinks while the main loop runs. Press the blue button to hang the
  program on purpose: the chip resets within a few seconds and the red LED
  shows that the watchdog caused the reset.
}
program watchdog_test;

{$mode objfpc}
{$H+}

uses
  stm32, gpio, watchdog, platform;

begin
  stdio_init_all;

  gpio_init(DEFAULT_LED_PIN);
  gpio_set_dir(DEFAULT_LED_PIN, gdOutput);
  gpio_init(LED_RED_PIN);
  gpio_set_dir(LED_RED_PIN, gdOutput);
  gpio_init(BUTTON_PIN);

  gpio_put(LED_RED_PIN, watchdog_caused_reboot);
  watchdog_enable(1000);

  while True do
  begin
    watchdog_update;
    gpio_toggle(DEFAULT_LED_PIN);
    sleep_ms(100);
    if gpio_get(BUTTON_PIN) then
      while True do
        { hang on purpose };
  end;
end.
