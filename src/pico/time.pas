unit time;

{$mode objfpc}
{$H+}

interface

uses
  rp2040;

// Get the current timestamp in microseconds (32-bit)
function time_us_32: LongWord; inline;

// Get the current timestamp in microseconds (64-bit) 
function time_us_64: QWord;

// function for delay (Busy-wait delay)
procedure delay_us(us: LongWord);
procedure delay_ms(ms: LongWord);
procedure delay_s(s: LongWord);

implementation

const
  // Register Hardware Timer RP2040
  TIMER_TIMEHR = TIMER_BASE + $08; // Read High 32-bit
  TIMER_TIMELR = TIMER_BASE + $0C; // Read Low 32-bit
  TIMER_RAWL   = TIMER_BASE + $28; // Raw Low 32-bit (Konter 1 microsecond)

function time_us_32: LongWord; inline;
begin
  // Bridge direct reading of the raw timer low register
  Result := PLongWord(TIMER_RAWL)^;
end;

function time_us_64: QWord;
var
  h1, h2, l: LongWord;
begin
  // Handle race-condition when reading 64-bit register (two 32-bit registers)
  repeat
    h1 := PLongWord(TIMER_TIMEHR)^;
    l  := PLongWord(TIMER_TIMELR)^;
    h2 := PLongWord(TIMER_TIMEHR)^;
  until h1 = h2;
  
  Result := (QWord(h1) shl 32) or QWord(l);
end;

procedure delay_us(us: LongWord);
var
  start: LongWord;
begin
  if us = 0 then Exit;
  start := time_us_32();
  
  // Operation (now - start) based on unsigned integer (LongWord) 
  // is automatically safe from overflow/rollover issues every 71 minutes.
  while (time_us_32() - start) < us do;
end;

procedure delay_ms(ms: LongWord);
begin
  delay_us(ms * 1000);
end;

procedure delay_s(s: LongWord);
begin
  delay_ms(s * 1000);
end;

end.