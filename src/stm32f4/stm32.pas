{
  STM32F429 main unit: startup and timing

  Same names as the "pico" unit, so an application can switch between the two
  with one ifdef STM32F429 in its uses clause. See docs/STM32F429.md.
}
unit stm32;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429, clocks;

{ Call first. Sets the clocks and starts the 1 ms tick. }
procedure stdio_init_all;

procedure sleep_ms(ms: LongWord);
procedure sleep_us(us: LongWord);
procedure busy_wait_us(us: LongWord);
procedure busy_wait_ms(ms: LongWord);

{ For both timers keep the LongWord() cast when comparing: without it FPC may
  compute the difference in 64 bits and the wrap-around no longer works. }

{ Wraps after 49.7 days. Compare with LongWord(time_ms_32 - start) >= period. }
function time_ms_32: LongWord;

{ Wraps after 71 minutes. Compare with LongWord(time_us_32 - start) >= period. }
function time_us_32: LongWord;

function time_us_64: QWord;

procedure system_reset; external name 'mcu_system_reset';

implementation

var
  tick_lo: LongWord;
  tick_hi: LongWord;
  cycles_per_us: LongWord;

procedure systick_irq; [public, alias: 'SysTick_Handler'];
begin
  Inc(tick_lo);
  if tick_lo = 0 then
    Inc(tick_hi);
end;

{ One consistent sample: milliseconds and microseconds within the tick }
procedure read_time(out hi, lo, us: LongWord);
var
  val: LongWord;
  pending: Boolean;
begin
  repeat
    hi := tick_hi;
    lo := tick_lo;
    val := systick_hw^.val;
    pending := (PLongWord(SCB_ICSR)^ and SCB_ICSR_PENDSTSET_Msk) <> 0;
  until (lo = tick_lo) and (hi = tick_hi);

  { Interrupts masked: the counter wrapped but the tick is not counted yet }
  if pending then
  begin
    val := systick_hw^.val;
    Inc(lo);
    if lo = 0 then
      Inc(hi);
  end;

  us := LongWord(systick_hw^.load - val) div cycles_per_us;
end;

procedure stdio_init_all;
begin
  clocks_init;
  cycles_per_us := clock_get_hz(clk_sys) div 1000000;
  systick_hw^.ctrl := 0;
  systick_hw^.load := cycles_per_us * 1000 - 1;
  systick_hw^.val := 0;
  systick_hw^.ctrl := 7;  { core clock, interrupt, enable }
end;

function time_ms_32: LongWord;
begin
  Result := tick_lo;
end;

function time_us_32: LongWord;
var
  hi, lo, us: LongWord;
begin
  read_time(hi, lo, us);
  Result := lo * 1000 + us;
end;

function time_us_64: QWord;
var
  hi, lo, us: LongWord;
begin
  read_time(hi, lo, us);
  Result := ((QWord(hi) shl 32) or QWord(lo)) * 1000 + us;
end;

procedure busy_wait_us(us: LongWord);
var
  start: LongWord;
begin
  start := time_us_32;
  while LongWord(time_us_32 - start) < us do
    { wait };
end;

procedure busy_wait_ms(ms: LongWord);
var
  i: LongWord;
begin
  i := ms;
  while i > 0 do
  begin
    busy_wait_us(1000);
    Dec(i);
  end;
end;

procedure sleep_us(us: LongWord);
begin
  busy_wait_us(us);
end;

procedure sleep_ms(ms: LongWord);
begin
  busy_wait_ms(ms);
end;

end.
