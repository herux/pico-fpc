program main_dshot;

{$mode objfpc}
{$H+}

uses
  rp2040, dshot600;

const
  MOTOR1_PIN = 2; // GPIO 2

var
  pkt: Word;
begin
  // Initialization of DShot600 on PIO0, State Machine 0, GPIO 2
  dshot_pio_init(PIO0_BASE, 0, MOTOR1_PIN);

  // Main Loop for PID (sending DShot600 signals)
  while True do
  begin
    // Example sending throttle 10% (value ~248)
    pkt := dshot_prepare_packet(248);
    dshot_send_packet(PIO0_BASE, 0, pkt);
    
    // DShot sending interval (e.g., every 1ms / 1kHz Loop Rate)
    sleep_us(1000);
  end;
end.