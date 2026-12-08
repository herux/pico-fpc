unit dshot600;

{$mode objfpc}
{$H+}

interface

uses
  rp2040, gpio, resets;

function dshot_prepare_packet(throttle: Word; telemetry: Boolean = False): Word;
procedure dshot_pio_init(pio_base: LongWord; sm: LongWord; gpio_pin: LongWord);
procedure dshot_send_packet(pio_base: LongWord; sm: LongWord; packet: Word);

implementation

const 
  DSHOT_PIO_INSTRUCTIONS: array[0..6] of Word = (
    $80a0, // 0: pull block       side 0
    $e03f, // 1: set x, 15        side 0
           // bitloop:
    $6421, // 2: out y, 1         side 1 [4] ; HIGH 5+1 = 6 cycles
    $1026, // 3: jmp !y, 6        side 1     ; If 0, jump to 6 (HIGH total 6 cycles)
    $5500, // 4: nop              side 1 [5] ; if 1, HIGH again 6 cycles (HIGH total 12 cycles)
    $0006, // 5: jmp 6            side 0     ; end HIGH
           // bit_zero / bit_end:
    $0042  // 6: jmp x--, 2       side 0     ; Next Bit 
  );

function dshot_prepare_packet(throttle: Word; telemetry: Boolean = False): Word;
var
  packet: Word;
  csum: Word;
begin
  if throttle > 2047 then 
    throttle := 2047;

  packet := (throttle shl 1) or (Ord(telemetry) and 1);

  csum := (packet xor (packet shr 4) xor (packet shr 8)) and $0F;

  Result := (packet shl 4) or csum;
end;

procedure dshot_pio_init(pio_base: LongWord; sm: LongWord; gpio_pin: LongWord);
var 
  i: integer;
  instr_ptr: PWord;
  clkdiv: LongWord;
begin
  if pio_base = PIO0_BASE then
    gpio_set_function(gpio_pin, gfPIO0)
  else
    gpio_set_function(gpio_pin, gfPIO1);

  // 1. Load Program DShot to PIO Instruction Memory
  instr_ptr := PWord(pio_base + $000); // PIO Instr MEM Offset
  for i := 0 to High(DSHOT_PIO_INSTRUCTIONS) do
    instr_ptr[i] := DSHOT_PIO_INSTRUCTIONS[i];

  // 2. CConfigure Peripheral Clock Divider (Target 9.6 MHz from 125 MHz SysClock)
  // Divisor = 125.000.000 / (600.000 * 16) = 13.0208
  // Integer = 13 ($0D), Frac4 = 0
  clkdiv := (13 shl 16);
  PLongWord(pio_base + $0c8 + (sm * $18))^ := clkdiv; // SMx_CLKDIV

  // 3. Configure Side-set & Pin Control
  // Configure Side-set & Pin Control for the State Machine
  PLongWord(pio_base + $0cc + (sm * $18))^ := (1 shl 29) or (gpio_pin shl 0) or (1 shl 16); // SMx_EXECCTRL & PINCTRL

  // 4. Activate State Machine
  PLongWord(pio_base + $000 + $004)^ := PLongWord(pio_base + $000 + $004)^ or (1 shl sm); // CTRL register (Enable SM)
end;

procedure dshot_send_packet(pio_base: LongWord; sm: LongWord; packet: Word);
begin
  // Enter the 16-bit data packet aligned to the left (MSB First) into the PIO TX FIFO
  PLongWord(pio_base + $010 + (sm * 4))^ := LongWord(packet) shl 16;
end;

end.