{
  CAN loopback test for NUCLEO-F429ZI

  Runs inside the chip: no transceiver and no wiring needed.
  Green LED blinks: every frame came back correct. Red LED: failure.
}
program can_test;

{$mode objfpc}
{$H+}

uses
  stm32, gpio, can, platform;

var
  tx, rx: TCANFrame;
  i, counter, start: LongWord;
  got, ok: Boolean;

begin
  stdio_init_all;

  gpio_init(DEFAULT_LED_PIN);
  gpio_set_dir(DEFAULT_LED_PIN, gdOutput);
  gpio_init(LED_RED_PIN);
  gpio_set_dir(LED_RED_PIN, gdOutput);

  can_set_pin(DEFAULT_CAN_RX_PIN, DEFAULT_CAN_TX_PIN);
  ok := can_init(500000, cmLoopback);
  counter := 0;

  while True do
  begin
    if ok then
    begin
      tx.id := $601;
      tx.extended := False;
      tx.rtr := False;
      tx.dlc := 8;
      for i := 0 to 7 do
        tx.data[i] := Byte(counter + i);

      ok := can_send(tx);
      got := False;
      start := time_us_32;
      while (not got) and (LongWord(time_us_32 - start) < 10000) do
        got := can_receive(rx);

      ok := ok and got;
      if got then
      begin
        ok := ok and (rx.id = tx.id) and (rx.dlc = 8) and (not rx.extended);
        for i := 0 to 7 do
          if rx.data[i] <> tx.data[i] then
            ok := False;
      end;
      Inc(counter);
    end;

    gpio_put(LED_RED_PIN, not ok);
    if ok then
      gpio_toggle(DEFAULT_LED_PIN);
    sleep_ms(100);
  end;
end.
