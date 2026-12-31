/* BLE Morse messages are staged in RAM and transmitted by the normal radio TX state machine. */
#include "morse_ble.h"

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#ifndef RAM
#define RAM(type, address) (*(volatile type *)(address))
#endif
#define FIRMWARE(name, address) __asm__(".set " #name ", " #address)

#ifndef TEST_BLE_MORSE
FIRMWARE(ZALLOC, 0x01E1B43E);   void *ZALLOC(unsigned);
FIRMWARE(RESPONDE, 0x01E431E8); void RESPONDE(const void *, unsigned);
#endif
volatile u32 *ptt_c(unsigned);

#define CLOCK_MS    RAM(u32, 0x00014810)
#define BLE_HANDLE  RAM(u16, 0x000146D2)
#define TX_STATE    RAM(u8, 0x0001533C)
#define SCREEN_MODE RAM(u8, 0x0001533D)
#define ALARM       RAM(u8, 0x00014950)
#define BEEP        RAM(u8, 0x00014924)
#define MESSAGE     RAM(u8, 0x00014BF0)
#define PTT_UP      (RAM(u32, 0x001E5004) & 0x1000)
#define TX_TIMEOUT  RAM(u8, 0x00014B71)

enum { IDLE, PARTIAL, READY, ACTIVE };
enum { ACCEPTED = 1, SENT, BUSY, STOPPED, INVALID_TEXT };

struct morse_job {
    u32 since;                  /* Last chunk while staged, TX start once accepted. */
    u16 handle;
    u8 state, id, length, cancel;
    char text[BLE_MORSE_SIZE];
};

/* The pointer replaces four unused cached settings bytes in ajustes.c. */
#ifndef TEST_BLE_MORSE
#define JOB (*(volatile struct morse_job *volatile *)0x0000D4B0)
#endif

void ble_morse_init(void)
{
    JOB = ZALLOC(sizeof(struct morse_job));
}

void ble_morse_reset(void)
{
    if (JOB)
        JOB->state = IDLE;
}

/* A 20-byte write: '~' 'M' id offset length, 14 payload bytes, checksum.
 * The top bit of offset marks the final chunk. Offset 255 with length 0 cancels the matching ID.
 * The BLE callback only assembles the request. The signal loop starts TX and sends replies. */
void ble_morse_receive(const volatile u8 *frame)
{
    volatile struct morse_job *job = JOB;
    unsigned offset = frame[3], n = frame[4], i, last = offset & 128u;
    u16 handle = BLE_HANDLE;

    if (!job || !handle)
        return;
    if (offset == 255 && !n) {
        if (job->id == frame[2] && job->handle == handle)
            job->cancel = 1;
        return;
    }
    offset &= 127;
    if (!n || n > 14 || offset + n > BLE_MORSE_SIZE || job->state >= READY)
        return;
    if (!offset) {
        job->state = PARTIAL;
        job->length = 0;
        job->id = frame[2];
        job->handle = handle;
        job->cancel = 0;
        job->since = CLOCK_MS;
    }
    if (job->state != PARTIAL || job->id != frame[2] || job->handle != handle ||
        job->length != offset || job->cancel || CLOCK_MS - job->since > 3000)
        return;
    for (i = 0; i < n; i++)
        job->text[offset + i] = frame[5 + i];
    job->length = (u8)(offset + n);
    if (last)
        job->state = READY;
}

static void reply(const volatile struct morse_job *job, unsigned status)
{
    u8 frame[5] = {'~', 'm', job->id, (u8)status, 0};

    if (!BLE_HANDLE || job->handle != BLE_HANDLE)
        return;
    frame[4] = (u8)('~' + 'm' + frame[2] + status);
    RESPONDE(frame, sizeof frame);
}

void ble_morse_done(unsigned sent)
{
    volatile struct morse_job *job = JOB;

    MESSAGE = 0;
    reply(job, sent ? SENT : STOPPED);
    job->state = IDLE;
}

unsigned ble_morse_start(void)
{
    volatile struct morse_job *job = JOB;
    volatile u32 *ptt;
    unsigned i, nonspace = 0;

    if (!job)
        return 0;
    if (job->state == ACTIVE && MESSAGE == BLE_MORSE_TX && TX_STATE != 1)
        ble_morse_done(0);
    if (job->state != READY)
        return 0;
    if (job->cancel || CLOCK_MS - job->since > 3000 || job->handle != BLE_HANDLE) {
        reply(job, STOPPED);
        job->state = IDLE;
        return 0;
    }
    ptt = ptt_c(12);
    if (MESSAGE || TX_STATE || SCREEN_MODE || ALARM || BEEP || !PTT_UP || (ptt && !(ptt[1] & 0x1000))) {
        reply(job, BUSY);
        job->state = IDLE;
        return 0;
    }
    for (i = 0; i < job->length; i++) {
        unsigned c = (u8)job->text[i];

        if (c != ' ') {
            if (!ble_morse_char(c)) {
                reply(job, INVALID_TEXT);
                job->state = IDLE;
                return 0;
            }
            nonspace = 1;
        }
    }
    if (!nonspace) {
        reply(job, INVALID_TEXT);
        job->state = IDLE;
        return 0;
    }
    if (job->cancel) {
        reply(job, STOPPED);
        job->state = IDLE;
        return 0;
    }
    job->since = CLOCK_MS;
    job->state = ACTIVE;
    MESSAGE = BLE_MORSE_TX;
    reply(job, ACCEPTED);
    return 1;
}

unsigned ble_morse_stop(void)
{
    const volatile struct morse_job *job = JOB;
    unsigned timeout = TX_TIMEOUT;

    if (!job || job->state != ACTIVE || job->cancel || job->handle != BLE_HANDLE)
        return 1;
    return timeout && CLOCK_MS - job->since >= (timeout == 6 ? 60000u : timeout * 30000u);
}

const char *ble_morse_text(unsigned *length)
{
    const volatile struct morse_job *job = JOB;

    *length = job->length;
    return (const char *)job->text;
}
