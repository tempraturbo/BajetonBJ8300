#ifndef MORSE_BLE_H
#define MORSE_BLE_H

#define BLE_MORSE_TX 'n'
#define BLE_MORSE_SIZE 37u

void ble_morse_init(void);
void ble_morse_reset(void);
void ble_morse_receive(const volatile unsigned char *frame);
unsigned ble_morse_char(unsigned c);
unsigned ble_morse_start(void);
unsigned ble_morse_stop(void);
const char *ble_morse_text(unsigned *length);
void ble_morse_done(unsigned sent);

#endif
