{
  Independent watchdog (IWDG) for STM32F429

  Runs from its own LSI oscillator and cannot be stopped once enabled. LSI is
  nominally 32 kHz but varies widely between chips, so the real timeout can
  be roughly half or double the requested value. Leave margin.
}
unit watchdog;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429;

{ delay_ms 1..32760, nominal. False when the hardware did not accept it;
  the watchdog then still runs with its default of about 0.5 s. }
function watchdog_enable(delay_ms: LongWord): Boolean;

{ Call from the main loop only, never from an interrupt: an interrupt can keep
  running while the main loop hangs }
procedure watchdog_update;

{ True when the last reset came from the watchdog }
function watchdog_caused_reboot: Boolean;

implementation

const
  IWDG_KEY_RELOAD = $AAAA;
  IWDG_KEY_ACCESS = $5555;
  IWDG_KEY_START  = $CCCC;
  IWDG_LIMIT = 10000000;

var
  cause_read: Boolean;
  cause_watchdog: Boolean;

function watchdog_enable(delay_ms: LongWord): Boolean;
var
  prescaler, reload, n: LongWord;
begin
  if delay_ms < 1 then
    delay_ms := 1;
  if delay_ms > 32760 then
    delay_ms := 32760;

  if delay_ms <= 4095 then
  begin
    prescaler := 3;          { /32, 1 ms per count }
    reload := delay_ms;
  end
  else
  begin
    prescaler := 6;          { /256, 8 ms per count }
    reload := (delay_ms + 7) div 8;
  end;

  iwdg_hw^.kr := IWDG_KEY_START;
  iwdg_hw^.kr := IWDG_KEY_ACCESS;
  iwdg_hw^.pr := prescaler;
  iwdg_hw^.rlr := reload;
  n := IWDG_LIMIT;
  while (iwdg_hw^.sr <> 0) and (n > 0) do
    Dec(n);
  iwdg_hw^.kr := IWDG_KEY_RELOAD;
  Result := n > 0;
end;

procedure watchdog_update;
begin
  iwdg_hw^.kr := IWDG_KEY_RELOAD;
end;

function watchdog_caused_reboot: Boolean;
begin
  if not cause_read then
  begin
    cause_watchdog := (rcc_hw^.csr and RCC_CSR_IWDGRSTF) <> 0;
    { Clear the flags so the next reset is judged on its own }
    hw_set_bits(rcc_hw^.csr, RCC_CSR_RMVF);
    cause_read := True;
  end;
  Result := cause_watchdog;
end;

end.
