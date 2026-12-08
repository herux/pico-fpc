{
  Interrupt control for STM32F429

  A handler is a normal procedure that takes over the weak symbol in
  startup_stm32f429.S:

    procedure MyHandler; [public, alias: 'USART3_IRQHandler'];
}
unit irq;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429;

procedure irq_set_enabled(num: LongWord; enabled: Boolean);

{ 0 = most urgent, 15 = least urgent }
procedure irq_set_priority(num, priority: LongWord);

function save_and_disable_interrupts: LongWord; external name 'mcu_irq_save';
procedure restore_interrupts(status: LongWord); external name 'mcu_irq_restore';

implementation

procedure irq_set_enabled(num: LongWord; enabled: Boolean);
var
  offset, mask: LongWord;
begin
  offset := (num shr 5) * 4;
  mask := LongWord(1) shl (num and 31);
  if enabled then
  begin
    PLongWord(LongWord(NVIC_ICPR) + offset)^ := mask;
    PLongWord(LongWord(NVIC_ISER) + offset)^ := mask;
  end
  else
    PLongWord(LongWord(NVIC_ICER) + offset)^ := mask;
end;

procedure irq_set_priority(num, priority: LongWord);
begin
  { STM32F4 implements the upper 4 bits; NVIC_IPR allows byte access }
  PByte(LongWord(NVIC_IPR) + num)^ := Byte((priority and 15) shl 4);
end;

end.
