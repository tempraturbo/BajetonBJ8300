/* Exercise Bluetooth Morse assembly and TX decisions with simulated radio state. */
#include <assert.h>
#include <stdio.h>
#include <string.h>

static unsigned clock_ms, ptt_gpio = 0x1000, voice_ptt[2] = {0, 0x1000};
static unsigned short ble_handle = 7;
static unsigned char tx_state, screen_mode, alarm, beep, message, tx_timeout;
static unsigned char reply_bytes[5];
static unsigned replies;

#define RAM(type, address) ram_##address
#define ram_0x00014810 clock_ms
#define ram_0x000146D2 ble_handle
#define ram_0x0001533C tx_state
#define ram_0x0001533D screen_mode
#define ram_0x00014950 alarm
#define ram_0x00014924 beep
#define ram_0x00014BF0 message
#define ram_0x001E5004 ptt_gpio
#define ram_0x00014B71 tx_timeout

struct morse_job;
static volatile struct morse_job *mock_job;
#define JOB mock_job
#define TEST_BLE_MORSE
static void *ZALLOC(unsigned size);
static void RESPONDE(const void *p, unsigned n);
#include "../firmware/src/morse_ble.c"

static struct morse_job storage;

static void *ZALLOC(unsigned size)
{
    assert(size == sizeof storage);
    memset(&storage, 0, sizeof storage);
    return &storage;
}

static void RESPONDE(const void *p, unsigned n)
{
    assert(n == sizeof reply_bytes);
    memcpy(reply_bytes, p, n);
    replies++;
}

volatile u32 *ptt_c(unsigned pin)
{
    assert(pin == 12);
    return voice_ptt;
}

unsigned ble_morse_char(unsigned c)
{
    return (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9');
}

static void frame(unsigned char id, unsigned char offset, const char *text)
{
    unsigned char b[20] = {'~', 'M', id, offset, 0};
    size_t n = strlen(text);

    assert(n <= 14);
    b[4] = (unsigned char)n;
    memcpy(b + 5, text, n);
    ble_morse_receive(b);
}

static void check_reply(unsigned id, unsigned status)
{
    assert(reply_bytes[0] == '~' && reply_bytes[1] == 'm');
    assert(reply_bytes[2] == id && reply_bytes[3] == status);
    assert(reply_bytes[4] == (u8)('~' + 'm' + id + status));
}

int main(void)
{
    unsigned n;
    const char *text;

    ble_morse_init();
    frame(1, 0, "ABCDEFGHIJKLMN");
    frame(1, 0x80 | 28, "123456789");      /* Missing middle chunk. */
    assert(!ble_morse_start() && !replies);
    frame(1, 14, "OPQRSTUVWXYZ 0");
    frame(1, 0x80 | 28, "123456789");
    assert(ble_morse_start() && message == BLE_MORSE_TX);
    check_reply(1, ACCEPTED);
    text = ble_morse_text(&n);
    assert(n == BLE_MORSE_SIZE && !memcmp(text, "ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789", n));
    tx_state = 1;
    frame(2, 0x80, "OTHER");
    assert(!ble_morse_start() && !ble_morse_stop());
    frame(1, 255, "");
    assert(ble_morse_stop());
    ble_morse_done(0);
    check_reply(1, STOPPED);
    assert(!message);

    tx_state = 0;
    frame(2, 0x80, "CQ");
    assert(ble_morse_start());
    assert(!ble_morse_start() && !message); /* Stock TX did not start. */
    check_reply(2, STOPPED);

    frame(3, 0x80, "CQ");
    voice_ptt[1] = 0;
    assert(!ble_morse_start() && !message);
    check_reply(3, BUSY);
    voice_ptt[1] = 0x1000;

    frame(4, 0x80, " ");
    assert(!ble_morse_start() && !message);
    check_reply(4, INVALID_TEXT);

    frame(5, 0x80, "CQ");
    assert(ble_morse_start() && !ble_morse_stop());
    tx_timeout = 1;
    clock_ms += 30000;
    assert(ble_morse_stop());
    ble_morse_done(0);
    check_reply(5, STOPPED);

    frame(6, 0x80, "CQ");
    assert(ble_morse_start());
    ble_morse_done(1);
    check_reply(6, SENT);

    frame(7, 0x80, "CQ");
    ble_handle = 8;
    assert(!ble_morse_start() && !message);
    check_reply(6, SENT);
    puts("Bluetooth Morse: assembly, reply, cancellation, timeout and TX checks passed");
    return 0;
}
