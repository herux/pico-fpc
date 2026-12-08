{
  GPIO for STM32F429

  Pin numbers come from the platform unit: PIN_B + 7 is PB7.
}
unit gpio;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429;

const
  NUM_GPIOS = 128;  { ports A to H }

type
  TGpioDirection = (gdInput = 0, gdOutput = 1);
  TGpioSpeed = (gsLow = 0, gsMedium = 1, gsFast = 2, gsHigh = 3);

{ Input, no pull, output latch low }
procedure gpio_init(gpio: LongWord);

{ For an output that must start high, call gpio_put before gpio_set_dir }
procedure gpio_set_dir(gpio: LongWord; direction: TGpioDirection);
procedure gpio_put(gpio: LongWord; value: Boolean);
procedure gpio_toggle(gpio: LongWord);
function gpio_get(gpio: LongWord): Boolean;

procedure gpio_pull_up(gpio: LongWord);
procedure gpio_pull_down(gpio: LongWord);
procedure gpio_disable_pulls(gpio: LongWord);
procedure gpio_set_open_drain(gpio: LongWord; enabled: Boolean);
procedure gpio_set_speed(gpio: LongWord; speed: TGpioSpeed);

{ Connect the pin to a peripheral, af = 0..15 from the datasheet }
procedure gpio_set_function(gpio, af: LongWord);

implementation

function port_of(gpio: LongWord): PGPIO_HW;
begin
  Result := PGPIO_HW(LongWord(GPIOA_BASE) + (gpio shr 4) * LongWord(GPIO_STRIDE));
end;

procedure enable_port(gpio: LongWord);
var
  dummy: LongWord;
begin
  hw_set_bits(rcc_hw^.ahb1enr, LongWord(1) shl (gpio shr 4));
  dummy := rcc_hw^.ahb1enr;  { wait until the clock is on }
  if dummy = 0 then
    Exit;
end;

procedure set_field2(var reg: LongWord; pin, value: LongWord);
begin
  hw_write_masked(reg, value shl (pin * 2), LongWord(3) shl (pin * 2));
end;

procedure gpio_init(gpio: LongWord);
begin
  if gpio >= NUM_GPIOS then
    Exit;
  enable_port(gpio);
  set_field2(port_of(gpio)^.moder, gpio and 15, 0);
  set_field2(port_of(gpio)^.pupdr, gpio and 15, 0);
  hw_clear_bits(port_of(gpio)^.otyper, LongWord(1) shl (gpio and 15));
  gpio_put(gpio, False);
end;

procedure gpio_set_dir(gpio: LongWord; direction: TGpioDirection);
begin
  if gpio < NUM_GPIOS then
    set_field2(port_of(gpio)^.moder, gpio and 15, LongWord(Ord(direction)));
end;

procedure gpio_put(gpio: LongWord; value: Boolean);
begin
  if gpio >= NUM_GPIOS then
    Exit;
  { BSRR changes one pin in a single write, safe from interrupts }
  if value then
    port_of(gpio)^.bsrr := LongWord(1) shl (gpio and 15)
  else
    port_of(gpio)^.bsrr := LongWord(1) shl ((gpio and 15) + 16);
end;

procedure gpio_toggle(gpio: LongWord);
begin
  if gpio < NUM_GPIOS then
    gpio_put(gpio, (port_of(gpio)^.odr and (LongWord(1) shl (gpio and 15))) = 0);
end;

function gpio_get(gpio: LongWord): Boolean;
begin
  Result := False;
  if gpio < NUM_GPIOS then
    Result := (port_of(gpio)^.idr and (LongWord(1) shl (gpio and 15))) <> 0;
end;

procedure gpio_pull_up(gpio: LongWord);
begin
  if gpio < NUM_GPIOS then
    set_field2(port_of(gpio)^.pupdr, gpio and 15, 1);
end;

procedure gpio_pull_down(gpio: LongWord);
begin
  if gpio < NUM_GPIOS then
    set_field2(port_of(gpio)^.pupdr, gpio and 15, 2);
end;

procedure gpio_disable_pulls(gpio: LongWord);
begin
  if gpio < NUM_GPIOS then
    set_field2(port_of(gpio)^.pupdr, gpio and 15, 0);
end;

procedure gpio_set_open_drain(gpio: LongWord; enabled: Boolean);
begin
  if gpio >= NUM_GPIOS then
    Exit;
  if enabled then
    hw_set_bits(port_of(gpio)^.otyper, LongWord(1) shl (gpio and 15))
  else
    hw_clear_bits(port_of(gpio)^.otyper, LongWord(1) shl (gpio and 15));
end;

procedure gpio_set_speed(gpio: LongWord; speed: TGpioSpeed);
begin
  if gpio < NUM_GPIOS then
    set_field2(port_of(gpio)^.ospeedr, gpio and 15, LongWord(Ord(speed)));
end;

procedure gpio_set_function(gpio, af: LongWord);
var
  pin, shift: LongWord;
begin
  if gpio >= NUM_GPIOS then
    Exit;
  enable_port(gpio);
  pin := gpio and 15;
  shift := (pin and 7) * 4;
  hw_write_masked(port_of(gpio)^.afr[pin shr 3], (af and 15) shl shift, LongWord(15) shl shift);
  set_field2(port_of(gpio)^.moder, pin, 2);
end;

end.
