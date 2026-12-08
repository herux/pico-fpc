{
  CAN1 for STM32F429 (bxCAN), classic CAN up to 1 Mbit/s

  Received frames go through an interrupt into a ring buffer.
  Sending never waits: can_send returns False when all mailboxes are full.
}
unit can;

{$mode objfpc}
{$H+}

interface

uses
  stm32f429, gpio, clocks, irq, stm32;

const
  CAN_RX_BUFFER = 32;  { power of two }

type
  TCANMode = (cmNormal, cmLoopback);  { cmLoopback needs no transceiver }

  TCANFrame = record
    id: LongWord;
    extended: Boolean;
    rtr: Boolean;
    dlc: Byte;
    data: array[0..7] of Byte;
  end;

  TCANStatus = record
    tx_errors: LongWord;      { 0..255 }
    rx_errors: LongWord;      { 0..255 }
    bus_off: Boolean;
    error_passive: Boolean;
    rx_overruns: LongWord;    { frames lost since can_init }
  end;

procedure can_set_pin(rx_pin, tx_pin: LongWord);

{ False when the bit rate does not divide 3 MHz evenly (125k, 250k, 500k and
  1M do) or when the controller does not see an idle bus within 10 ms }
function can_init(bitrate: LongWord; mode: TCANMode): Boolean;

function can_send(const frame: TCANFrame): Boolean;
function can_receive(out frame: TCANFrame): Boolean;
procedure can_get_status(out status: TCANStatus);

implementation

const
  can1_hw: PCAN_HW = PCAN_HW(CAN1_BASE);

  CAN_MCR_INRQ  = $00000001;
  CAN_MCR_TXFP  = $00000004;
  CAN_MCR_ABOM  = $00000040;
  CAN_MSR_INAK  = $00000001;
  CAN_TSR_TME0  = $04000000;
  CAN_RF0R_FMP0  = $00000003;
  CAN_RF0R_FOVR0 = $00000010;
  CAN_RF0R_RFOM0 = $00000020;
  CAN_IER_FMPIE0 = $00000002;
  CAN_ESR_EPVF  = $00000002;
  CAN_ESR_BOFF  = $00000004;
  CAN_BTR_LBKM  = $40000000;
  CAN_BTR_SILM  = $80000000;
  CAN_FMR_FINIT = $00000001;
  CAN_TI0R_TXRQ = $00000001;
  CAN_TI0R_RTR  = $00000002;
  CAN_TI0R_IDE  = $00000004;

  CAN_AF = 9;
  CAN_TIMEOUT_US = 10000;

  { 1 + 11 + 2 = 14 time quanta per bit, sample point at 85.7% }
  CAN_TQ_PER_BIT = 14;
  CAN_BS1 = 11;
  CAN_BS2 = 2;

var
  rx_ring: array[0..CAN_RX_BUFFER - 1] of TCANFrame;
  rx_head: LongWord;  { written by the interrupt }
  rx_tail: LongWord;  { written by the reader }
  rx_lost: LongWord;

procedure unpack_frame(out frame: TCANFrame);
var
  rir, lo, hi, i: LongWord;
begin
  rir := can1_hw^.sfifomailbox[0].rir;
  lo := can1_hw^.sfifomailbox[0].rdlr;
  hi := can1_hw^.sfifomailbox[0].rdhr;
  frame.extended := (rir and CAN_TI0R_IDE) <> 0;
  frame.rtr := (rir and CAN_TI0R_RTR) <> 0;
  if frame.extended then
    frame.id := rir shr 3
  else
    frame.id := rir shr 21;
  frame.dlc := Byte(can1_hw^.sfifomailbox[0].rdtr and 15);
  if frame.dlc > 8 then
    frame.dlc := 8;
  for i := 0 to 3 do
  begin
    frame.data[i] := Byte((lo shr (i * 8)) and $FF);
    frame.data[i + 4] := Byte((hi shr (i * 8)) and $FF);
  end;
end;

procedure can1_rx0_irq; [public, alias: 'CAN1_RX0_IRQHandler'];
var
  next: LongWord;
begin
  if (can1_hw^.rf0r and CAN_RF0R_FOVR0) <> 0 then
  begin
    can1_hw^.rf0r := CAN_RF0R_FOVR0;
    Inc(rx_lost);
  end;

  { One frame per interrupt: the flag stays set while more are waiting }
  if (can1_hw^.rf0r and CAN_RF0R_FMP0) = 0 then
    Exit;

  next := (rx_head + 1) and (CAN_RX_BUFFER - 1);
  if next = rx_tail then
    Inc(rx_lost)
  else
  begin
    unpack_frame(rx_ring[rx_head]);
    rx_head := next;
  end;
  can1_hw^.rf0r := CAN_RF0R_RFOM0;

  { The hardware needs a moment to release the mailbox }
  while (can1_hw^.rf0r and CAN_RF0R_RFOM0) <> 0 do
    { wait, a few bus clocks };
end;

procedure can_set_pin(rx_pin, tx_pin: LongWord);
begin
  gpio_set_function(rx_pin, CAN_AF);
  gpio_set_function(tx_pin, CAN_AF);
  gpio_pull_up(rx_pin);
  gpio_set_speed(tx_pin, gsFast);
end;

function wait_inak(expected: LongWord): Boolean;
var
  start: LongWord;
begin
  Result := True;
  start := time_us_32;
  while (can1_hw^.msr and CAN_MSR_INAK) <> expected do
    if LongWord(time_us_32 - start) >= CAN_TIMEOUT_US then
    begin
      Result := False;
      Exit;
    end;
end;

function can_init(bitrate: LongWord; mode: TCANMode): Boolean;
var
  tq_rate, prescaler, btr: LongWord;
begin
  Result := False;
  if bitrate = 0 then
    Exit;

  tq_rate := clock_get_hz(clk_pclk1) div CAN_TQ_PER_BIT;
  prescaler := tq_rate div bitrate;
  if (prescaler = 0) or (prescaler > 1024) or (prescaler * bitrate <> tq_rate) then
    Exit;

  irq_set_enabled(CAN1_RX0_IRQn, False);
  hw_set_bits(rcc_hw^.apb1enr, RCC_APB1ENR_CAN1EN);
  hw_set_bits(rcc_hw^.apb1rstr, RCC_APB1ENR_CAN1EN);
  hw_clear_bits(rcc_hw^.apb1rstr, RCC_APB1ENR_CAN1EN);
  rx_head := 0;
  rx_tail := 0;
  rx_lost := 0;

  { Leave sleep and enter initialization. ABOM recovers from bus-off without
    software; TXFP sends frames in the order they were queued. }
  can1_hw^.mcr := CAN_MCR_INRQ or CAN_MCR_ABOM or CAN_MCR_TXFP;
  if not wait_inak(CAN_MSR_INAK) then
    Exit;

  btr := (prescaler - 1) or (LongWord(CAN_BS1 - 1) shl 16) or (LongWord(CAN_BS2 - 1) shl 20);
  if mode = cmLoopback then
    btr := btr or CAN_BTR_LBKM or CAN_BTR_SILM;
  can1_hw^.btr := btr;

  { Filter 0 accepts every frame into FIFO 0 }
  hw_set_bits(can1_hw^.fmr, CAN_FMR_FINIT);
  hw_clear_bits(can1_hw^.fa1r, 1);
  hw_set_bits(can1_hw^.fs1r, 1);
  hw_clear_bits(can1_hw^.fm1r, 1);
  hw_clear_bits(can1_hw^.ffa1r, 1);
  can1_hw^.sfilterregister[0].fr1 := 0;
  can1_hw^.sfilterregister[0].fr2 := 0;
  hw_set_bits(can1_hw^.fa1r, 1);
  hw_clear_bits(can1_hw^.fmr, CAN_FMR_FINIT);

  { Leaving initialization needs 11 recessive bits on the bus }
  hw_clear_bits(can1_hw^.mcr, CAN_MCR_INRQ);
  if not wait_inak(0) then
    Exit;

  can1_hw^.ier := CAN_IER_FMPIE0;
  irq_set_priority(CAN1_RX0_IRQn, 4);
  irq_set_enabled(CAN1_RX0_IRQn, True);
  Result := True;
end;

function can_send(const frame: TCANFrame): Boolean;
var
  i, mailbox, tir, lo, hi: LongWord;
begin
  Result := False;
  if frame.dlc > 8 then
    Exit;

  mailbox := 0;
  while (mailbox < 3) and ((can1_hw^.tsr and (LongWord(CAN_TSR_TME0) shl mailbox)) = 0) do
    Inc(mailbox);
  if mailbox = 3 then
    Exit;

  if frame.extended then
    tir := ((frame.id and $1FFFFFFF) shl 3) or CAN_TI0R_IDE
  else
    tir := (frame.id and $7FF) shl 21;
  if frame.rtr then
    tir := tir or CAN_TI0R_RTR;

  lo := 0;
  hi := 0;
  for i := 0 to 3 do
  begin
    lo := lo or (LongWord(frame.data[i]) shl (i * 8));
    hi := hi or (LongWord(frame.data[i + 4]) shl (i * 8));
  end;

  can1_hw^.stxmailbox[mailbox].tdtr := frame.dlc;
  can1_hw^.stxmailbox[mailbox].tdlr := lo;
  can1_hw^.stxmailbox[mailbox].tdhr := hi;
  can1_hw^.stxmailbox[mailbox].tir := tir or CAN_TI0R_TXRQ;
  Result := True;
end;

function can_receive(out frame: TCANFrame): Boolean;
begin
  Result := rx_head <> rx_tail;
  if not Result then
    Exit;
  frame := rx_ring[rx_tail];
  rx_tail := (rx_tail + 1) and (CAN_RX_BUFFER - 1);
end;

procedure can_get_status(out status: TCANStatus);
var
  esr: LongWord;
begin
  esr := can1_hw^.esr;
  status.tx_errors := (esr shr 16) and $FF;
  status.rx_errors := esr shr 24;
  status.bus_off := (esr and CAN_ESR_BOFF) <> 0;
  status.error_passive := (esr and CAN_ESR_EPVF) <> 0;
  status.rx_overruns := rx_lost;
end;

end.
