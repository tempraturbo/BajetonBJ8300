/* Exercise Bluetooth message assembly, TX decisions and the chat replies with simulated radio state. */
#include <assert.h>
#include <stdio.h>
#include <string.h>

static unsigned clock_ms, ptt_gpio = 0x1000, voice_ptt[2] = {0, 0x1000};
static unsigned short ble_handle = 7;
static unsigned char tx_state, screen_mode, alarm, beep, message, tx_timeout, messages;
static unsigned char sent[40][20];
static unsigned sizes[40], replies;

#define RAM(type, address) ram_##address
#define ram_0x00014810 clock_ms
#define ram_0x000146D2 ble_handle
#define ram_0x0001533C tx_state
#define ram_0x0001533D screen_mode
#define ram_0x00014950 alarm
#define ram_0x00014924 beep
#define ram_0x00014BF0 message
#define ram_0x00014BF2 messages
#define ram_0x001E5004 ptt_gpio
#define ram_0x00014B71 tx_timeout

struct morse_job;
static volatile struct morse_job *mock_job;
#define JOB mock_job
#define TEST_BLE_MORSE
static void *ZALLOC(unsigned size);
static void RESPONDE(const void *p, unsigned n);
static void LE_FLASH(unsigned a, void *p, unsigned n);
#include "../firmware/src/morse_ble.c"

static struct morse_job storage;
static unsigned char record[128];
static unsigned callsign = 1, numbers;

static void *ZALLOC(unsigned size)
{
    assert(size == sizeof storage);
    memset(&storage, 0, sizeof storage);
    return &storage;
}

static void RESPONDE(const void *p, unsigned n)
{
    assert(n <= 20 && replies < 40);
    memcpy(sent[replies], p, n);
    sizes[replies++] = n;
}

static void LE_FLASH(unsigned a, void *p, unsigned n)
{
    assert(a >= 0xD6000 && a - 0xD6000 + n <= sizeof record);
    memcpy(p, record + (a - 0xD6000), n);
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

unsigned aprs_numera(void)
{
    numbers += callsign;
    return callsign;
}

static void frame(unsigned char id, unsigned char offset, unsigned aprs, const char *text)
{
    unsigned char b[20] = {'~', 'M', id, offset, 0};
    size_t n = strlen(text);

    assert(n <= 14);
    b[4] = (unsigned char)(n | aprs << 7);
    memcpy(b + 5, text, n);
    ble_morse_receive(b);
}

static void check_reply(unsigned id, unsigned status)
{
    const unsigned char *b = sent[replies - 1];

    assert(replies && sizes[replies - 1] == 5);
    assert(b[0] == '~' && b[1] == 'm' && b[2] == id && b[3] == status);
    assert(b[4] == (u8)('~' + 'm' + id + status));
    replies = 0;
}

/* Start, play everything, and store the message as mensagem.c does. */
static void complete(unsigned id, unsigned aprs)
{
    assert(ble_morse_start() && message == BLE_MORSE_TX && ble_morse_aprs() == aprs);
    check_reply(id, ACCEPTED);
    ble_morse_done(1);
    check_reply(id, SENT);
    assert(message == (aprs ? GUARDA_APRS : GUARDA_MORSE));
}

static void test_morse(void)
{
    unsigned n;
    const char *text;

    frame(1, 0, 0, "ABCDEFGHIJKLMN");
    frame(1, 0x80 | 28, 0, "123456789");   /* Missing middle chunk. */
    assert(!ble_morse_start() && !replies && !ble_morse_text(&n));
    frame(1, 14, 0, "OPQRSTUVWXYZ 0");
    frame(1, 0x80 | 28, 0, "123456789");
    assert(!ble_morse_text(&n));           /* The radio's own text is still the one to play. */
    assert(ble_morse_start() && message == BLE_MORSE_TX && !ble_morse_aprs());
    check_reply(1, ACCEPTED);
    text = ble_morse_text(&n);
    assert(n == BLE_TEXT_SIZE && !memcmp(text, "ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789", n));
    tx_state = 1;
    frame(2, 0x80, 0, "OTHER");
    assert(!ble_morse_start() && !ble_morse_stop());
    frame(1, 255, 0, "");
    assert(ble_morse_stop());
    ble_morse_done(0);
    check_reply(1, STOPPED);
    assert(!message && !ble_morse_text(&n));

    tx_state = 0;
    frame(2, 0x80, 0, "CQ");
    assert(ble_morse_start());
    assert(!ble_morse_start() && !message); /* Stock TX did not start. */
    check_reply(2, STOPPED);

    /* One character more than the box takes. */
    frame(3, 0, 0, "ABCDEFGHIJKLMN");
    frame(3, 14, 0, "ABCDEFGHIJKLMN");
    frame(3, 0x80 | 28, 0, "1234567890");
    clock_ms += WAIT_MS + 1;
    assert(!ble_morse_start() && !replies);

    frame(4, 0x80, 0, " ");
    assert(!ble_morse_start() && !message);
    check_reply(4, INVALID_TEXT);

    frame(5, 0x80, 0, "CQ");
    assert(ble_morse_start() && !ble_morse_stop());
    tx_timeout = 1;                        /* 15 s a step, as the menu says (v213) */
    clock_ms += 14999;
    assert(!ble_morse_stop());
    clock_ms++;
    assert(ble_morse_stop());
    ble_morse_done(0);
    check_reply(5, STOPPED);
    tx_timeout = 0;

    /* The text stays until it is stored, and nothing else gets in before that. */
    frame(6, 0x80, 0, "CQ");
    complete(6, 0);
    frame(7, 0x80, 0, "NO");
    assert(!ble_morse_start() && !replies);
    text = ble_morse_text(&n);
    assert(n == 2 && !memcmp(text, "CQ", 2));
    message = 0;
    ble_morse_saved();
    assert(!ble_morse_text(&n));

    /* A RESET between the end and the storing gives up on it, and the next message still works. */
    frame(8, 0x80, 0, "CQ");
    complete(8, 0);
    message = 0;
    assert(!ble_morse_start());
    frame(9, 0x80, 0, "CQ");
    complete(9, 0);
    message = 0;
    ble_morse_saved();

    frame(10, 0x80, 0, "CQ");              /* The link changed. */
    ble_handle = 8;
    assert(!ble_morse_start() && !message && !replies);
    ble_handle = 7;
}

/* What passes by itself (a beep, the TX of an ack, a voice PTT) has 5 s; then the app hears that the radio is busy. */
static void test_wait(void)
{
    static unsigned char *const busy[] = {&beep, &tx_state, &alarm, &screen_mode, &message};
    unsigned i;

    for (i = 0; i < sizeof busy / sizeof busy[0]; i++) {
        *busy[i] = i == 4 ? 'K' : 1;
        frame(20 + i, 0x80, 0, "CQ");
        assert(!ble_morse_start() && !replies);
        clock_ms += WAIT_MS;
        assert(!ble_morse_start() && !replies);
        *busy[i] = 0;
        assert(ble_morse_start());
        check_reply(20 + i, ACCEPTED);
        ble_morse_done(0);
        check_reply(20 + i, STOPPED);

        *busy[i] = i == 4 ? 'K' : 1;
        frame(30 + i, 0x80, 0, "CQ");
        clock_ms += WAIT_MS + 1;
        assert(!ble_morse_start());
        check_reply(30 + i, BUSY);
        *busy[i] = 0;
        assert(!ble_morse_start() && !replies);
    }
    voice_ptt[1] = 0;
    frame(40, 0x80, 0, "CQ");
    assert(!ble_morse_start() && !replies);
    frame(40, 255, 0, "");                  /* Cancelled while it waits. */
    assert(!ble_morse_start());
    check_reply(40, STOPPED);
    voice_ptt[1] = 0x1000;

    /* The menu is fine only when it is the MESSAGES screen that will come back. */
    screen_mode = 1;
    messages = 8;
    frame(41, 0x80, 0, "CQ");
    assert(ble_morse_start());
    check_reply(41, ACCEPTED);
    ble_morse_done(0);
    check_reply(41, STOPPED);
    screen_mode = messages = 0;

    /* The MESSAGES loop: it leaves for a ready message, unless something is being received. */
    assert(!ble_morse_ready(0) && !ble_morse_ready(1));
    frame(42, 0, 0, "CQ ");
    assert(!ble_morse_ready(0));
    frame(42, 0x80 | 3, 0, "TEST");
    assert(!ble_morse_ready(1) && !replies && ble_morse_ready(0));
    clock_ms += WAIT_MS + 1;
    assert(!ble_morse_ready(1));
    check_reply(42, BUSY);
    assert(!ble_morse_ready(0));
}

static void test_aprs(void)
{
    unsigned n, before = numbers;
    const char *text;

    frame(50, 0, 1, "N1CALL-7 BOM D");
    frame(50, 0x80 | 14, 1, "IA, TUDO?");
    complete(50, 1);
    text = ble_morse_text(&n);
    assert(n == 14 && !memcmp(text, "BOM DIA, TUDO?", n) && !memcmp(text - BLE_TO_SIZE, "N1CALL-7 ", BLE_TO_SIZE));
    assert(numbers == before + 1);
    message = 0;
    ble_morse_saved();

    frame(51, 0, 1, "         STATU");       /* No destination: a status. */
    frame(51, 0x80 | 14, 1, "S");
    complete(51, 1);
    message = 0;
    ble_morse_saved();

    frame(52, 0, 1, "N1CALL-15ABCDE");       /* The longest one. */
    frame(52, 14, 1, "FGHIJKLMNOPQRS");
    frame(52, 28, 1, "TUVWXYZ0123456");
    frame(52, 0x80 | 42, 1, "789!");
    complete(52, 1);
    ble_morse_text(&n);
    assert(n == BLE_TEXT_SIZE);
    message = 0;
    ble_morse_saved();

    {
        static const char *const bad[] = {"N1CALL   A{1", "N1CALL   A|B", "N1CALL   A~B", "N1C ALL  OI", "n1call   OI",
                                          "N1C/A    OI", "N1CALL   ", "N1CALL      ", "N1CAL", "N1CALL   A\x1F"};

        before = numbers;
        for (n = 0; n < sizeof bad / sizeof bad[0]; n++) {
            frame(60 + n, 0x80, 1, bad[n]);
            assert(!ble_morse_start() && !message);
            check_reply(60 + n, INVALID_TEXT);
        }
        assert(numbers == before);
    }

    callsign = 0;
    frame(80, 0x80, 1, "N1CALL   OI");
    assert(!ble_morse_start() && !message);
    check_reply(80, NO_CALLSIGN);
    callsign = 1;

    frame(81, 0, 1, "N1CALL   OI");         /* The two kinds do not mix in one message. */
    frame(81, 0x80 | 11, 0, "!");
    assert(!ble_morse_start() && !replies);
}

/* The record comes back whole from the chunks, and the empty middle of the text does not go. */
static void test_chat(void)
{
    static const struct { const char *text; unsigned chunks; } cases[] = {
        {"", 3}, {"N1CALL> OI", 3}, {"N1CALL> 1234", 4},
        {"N1CALL-7>N3CALL: 73", 4},
        {"0123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789ABCD", 9}};
    static const unsigned char ask[7] = {'~', 'H', CHAT_ABRE | CHAT_MORSE, 9, 31, 0, 0};
    unsigned c, i, j;

    assert(!chat_pedido());
    chat_recebe(ask);
    assert(chat_pedido() == (CHAT_PEDIDO | CHAT_ABRE | CHAT_MORSE | 31 << 8 | 9 << 16) && !chat_pedido());
    ble_handle = 0;
    chat_recebe(ask);
    ble_handle = 7;
    assert(!chat_pedido());

    chat_estado(CHAT_ABERTA | CHAT_CHEGANDO, 3, 17);
    assert(replies == 1 && sizes[0] == 6 && !memcmp(sent[0], "~k\6\3\21", 5));
    assert(sent[0][5] == (u8)('~' + 'k' + 6 + 3 + 17));
    replies = 0;

    for (c = 0; c < sizeof cases / sizeof cases[0]; c++) {
        unsigned char got[128];

        memset(record, 0xFF, sizeof record);
        record[0] = 0x5A;
        record[1] = (unsigned char)(c % 3);
        strcpy((char *)record + 2, cases[c].text);
        memcpy(record + 107, "N1CALL   12\0\xFF\xFF\xFF\5", 16);
        memset(got, 0, sizeof got);
        chat_manda(0xD6000, 4, 31 | 32);
        assert(replies == cases[c].chunks);
        for (i = 0; i < replies; i++) {
            const unsigned char *b = sent[i];

            assert(sizes[i] == 20 && b[0] == '~' && b[1] == 'h' && b[3] == 4 && b[4] % 14 == 0 && b[4] <= 112);
            assert(b[2] == (31 | 32 | (i + 1 == replies ? 128 : 0)) && b[19] == sum(b, 19));
            memcpy(got + b[4], b + 5, 14);
        }
        assert(got[0] == 0x5A && got[1] == c % 3 && !strcmp((char *)got + 2, cases[c].text));
        for (j = 107; j < 126; j++)
            assert(got[j] == record[j]);
        replies = 0;
    }
}

int main(void)
{
    ble_morse_init();
    test_morse();
    test_wait();
    test_aprs();
    test_chat();
    puts("Bluetooth messages: assembly, reply, cancellation, timeout, waiting, APRS, storing and chat checks passed");
    return 0;
}
