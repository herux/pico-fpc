{
  Board definitions: NUCLEO-F429ZI

  Copy this unit and change the values for a custom board.
  A pin number is PIN_x + 0..15, for example PIN_B + 7 for PB7.
}
unit platform;

{$mode objfpc}
{$H+}

interface

const
  BOARD_NAME = 'nucleo_f429zi';

  PIN_A = 0;
  PIN_B = 16;
  PIN_C = 32;
  PIN_D = 48;
  PIN_E = 64;
  PIN_F = 80;
  PIN_G = 96;
  PIN_H = 112;
  PIN_NONE = $FFFFFFFF;

  { The Nucleo gets 8 MHz from the ST-LINK (bypass). Set BOARD_HSE_BYPASS to
    False for a board with its own crystal. BOARD_HSE_HZ must be an even
    number of MHz, because the PLL input is 2 MHz. }
  BOARD_HSE_HZ = 8000000;
  BOARD_HSE_BYPASS = True;

  DEFAULT_LED_PIN = PIN_B + 0;    { LD1 green }
  LED_BLUE_PIN    = PIN_B + 7;    { LD2 }
  LED_RED_PIN     = PIN_B + 14;   { LD3 }
  BUTTON_PIN      = PIN_C + 13;   { B1, high when pressed }

  { USART3 is connected to the ST-LINK virtual COM port }
  DEFAULT_UART_TX_PIN = PIN_D + 8;
  DEFAULT_UART_RX_PIN = PIN_D + 9;
  DEFAULT_UART_BAUD_RATE = 115200;

  { SPI3, reserved for the W5500. SPI1 is avoided: its PA7 is also wired to
    the Ethernet PHY on the Nucleo. }
  DEFAULT_SPI_SCK_PIN = PIN_C + 10;
  DEFAULT_SPI_RX_PIN  = PIN_C + 11;  { MISO }
  DEFAULT_SPI_TX_PIN  = PIN_C + 12;  { MOSI }
  DEFAULT_SPI_CSN_PIN = PIN_D + 2;   { driven as a normal GPIO }

  { CAN1, needs an external transceiver }
  DEFAULT_CAN_RX_PIN = PIN_D + 0;
  DEFAULT_CAN_TX_PIN = PIN_D + 1;

implementation

end.
