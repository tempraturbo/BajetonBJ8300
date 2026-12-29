/* As mensagens do Tempra Link pelo Bluetooth: o envio de um texto, em Morse ou em APRS, e a conversa, que e o historico da
 * tela MESSAGES lido pelo app. O envio em Morse e do Hazok652 (PR 6 do repositorio); a v210 juntou o APRS, o envio com a
 * MESSAGES aberta e a conversa (docs/engenharia-reversa.md, secao 72).
 *
 * O tratador do BLE (ble_morse_receive e chat_recebe) so guarda o que chegou: quem responde e quem transmite e o laco do
 * sinal, ou o da tela MESSAGES. Cada escrita do app e cada notificacao levam ate 20 bytes.
 *   '~' 'M' id deslocamento tamanho 14-de-dados soma     um pedaco do envio. No deslocamento, o bit 7 marca o ultimo; no
 *                                      tamanho, o bit 7 marca o APRS, que traz os 9 do TO antes do texto. O deslocamento
 *                                      255 com o tamanho 0 cancela o envio desse id
 *   '~' 'm' id estado soma             a resposta: os estados estao logo abaixo
 *   '~' 'H' pedido geracao lugar 0 soma    a conversa: o que se quer (o enum do morse_ble.h) e o ultimo registro que o app tem
 *   '~' 'h' lugar geracao deslocamento 14-do-registro soma    o registro seguinte, em ate 9 pedacos: no lugar, o bit 5 marca
 *                                      o Morse e o bit 7 o ultimo pedaco; os de texto depois do fim dele nao saem
 *   '~' 'k' estado geracao lugar soma  nada de novo: o estado da tela e o ultimo registro que ha */
#include "morse_ble.h"

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#ifndef RAM
#define RAM(type, address) (*(volatile type *)(address))
#endif

#ifndef TEST_BLE_MORSE
#define FIRMWARE(name, address) __asm__(".set " #name ", " #address)
FIRMWARE(ZALLOC, 0x01E1B43E);   void *ZALLOC(unsigned);
FIRMWARE(RESPONDE, 0x01E431E8); void RESPONDE(const void *, unsigned);
FIRMWARE(LE_FLASH, 0x01E390AC); void LE_FLASH(u32, void *, u32);
#endif
volatile u32 *ptt_c(unsigned);

#define CLOCK_MS    RAM(u32, 0x00014810)
#define BLE_HANDLE  RAM(u16, 0x000146D2)
#define TX_STATE    RAM(u8, 0x0001533C)
#define SCREEN_MODE RAM(u8, 0x0001533D)
#define ALARM       RAM(u8, 0x00014950)
#define BEEP        RAM(u8, 0x00014924)
#define MESSAGE     RAM(u8, 0x00014BF0)
#define MESSAGES_BACK (RAM(u8, 0x00014BF2) & 8u)   /* a VOLTA (mensagem.c): a tela MESSAGES reabre sozinha */
#define PTT_UP      (RAM(u32, 0x001E5004) & 0x1000)
#define TX_TIMEOUT  RAM(u8, 0x00014B71)
#define WAIT_MS     5000u                   /* o que falta para transmitir (um bipe, um pacote chegando) tem este prazo */

enum { IDLE, PARTIAL, READY, ACTIVE, SAVING };
enum { ACCEPTED = 1, SENT, BUSY, STOPPED, INVALID_TEXT, NO_CALLSIGN };

struct morse_job {
    u32 since;                  /* First chunk while staged, TX start once accepted. */
    u16 handle;
    u8 state, id, length, cancel, aprs;
    u8 chat, generation, slot;  /* o pedido da conversa, com o CHAT_PEDIDO ate alguem o atender */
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

void ble_morse_receive(const volatile u8 *frame)
{
    volatile struct morse_job *job = JOB;
    unsigned offset = frame[3], n = frame[4] & 127u, aprs = frame[4] >> 7, i, last = offset & 128u;
    u16 handle = BLE_HANDLE;

    if (!job || !handle)
        return;
    if (offset == 255 && !n) {
        if (job->id == frame[2] && job->handle == handle)
            job->cancel = 1;
        return;
    }
    offset &= 127;
    if (!n || n > 14 || offset + n > (aprs ? BLE_MORSE_SIZE : BLE_TEXT_SIZE) || job->state >= READY)
        return;
    if (!offset) {
        job->state = PARTIAL;
        job->length = 0;
        job->id = frame[2];
        job->aprs = (u8)aprs;
        job->handle = handle;
        job->cancel = 0;
        job->since = CLOCK_MS;
    }
    if (job->state != PARTIAL || job->id != frame[2] || job->aprs != aprs || job->handle != handle ||
        job->length != offset || job->cancel || CLOCK_MS - job->since > WAIT_MS)
        return;
    for (i = 0; i < n; i++)
        job->text[offset + i] = frame[5 + i];
    job->length = (u8)(offset + n);
    if (last)
        job->state = READY;
}

static u8 sum(const u8 *b, unsigned n)
{
    unsigned s = 0;

    while (n--)
        s += *b++;
    return (u8)s;
}

static void reply(const volatile struct morse_job *job, unsigned status)
{
    u8 frame[5] = {'~', 'm', job->id, (u8)status, 0};

    if (!BLE_HANDLE || job->handle != BLE_HANDLE)
        return;
    frame[4] = sum(frame, 4);
    RESPONDE(frame, sizeof frame);
}

/* O envio acabou sem ir ao ar. */
static unsigned refuse(volatile struct morse_job *job, unsigned status)
{
    reply(job, status);
    job->state = IDLE;
    return 0;
}

/* O conteudo acabou: o que foi inteiro fica aqui ate a mensagem.c o guardar no historico (ble_morse_saved). */
void ble_morse_done(unsigned sent)
{
    volatile struct morse_job *job = JOB;

    MESSAGE = !sent ? 0 : job->aprs ? GUARDA_APRS : GUARDA_MORSE;
    reply(job, sent ? SENT : STOPPED);
    job->state = sent ? SAVING : IDLE;
}

/* Guardada: o envio seguinte ja pode chegar. */
void ble_morse_saved(void)
{
    volatile struct morse_job *job = JOB;

    if (job && job->state == SAVING)
        job->state = IDLE;
}

/* No laco da tela MESSAGES: 1 com um envio pronto, e o laco sai para ele ir ao ar. Com uma mensagem chegando ele espera, e
 * no fim do prazo o app sabe que o radio esta ocupado. */
unsigned ble_morse_ready(unsigned chegando)
{
    volatile struct morse_job *job = JOB;

    if (!job || job->state != READY)
        return 0;
    if (!chegando)
        return 1;
    return job->cancel ? refuse(job, STOPPED) : CLOCK_MS - job->since > WAIT_MS ? refuse(job, BUSY) : 0;
}

/* O TO so com o que o AX.25 aceita, e os espacos no fim. */
static unsigned to_valid(const volatile char *to)
{
    unsigned i, c, blank = 0;

    for (i = 0; i < BLE_TO_SIZE; i++) {
        c = (u8)to[i];
        if (c == ' ')
            blank = 1;
        else if (blank || !((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '-'))
            return 0;
    }
    return 1;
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
    if (!GUARDA(MESSAGE))                   /* o RESET ou os ajustes pelo cabo desistiram de guardar */
        ble_morse_saved();
    if (job->state != READY)
        return 0;
    if (job->cancel || job->handle != BLE_HANDLE)
        return refuse(job, STOPPED);
    ptt = ptt_c(12);
    /* o menu aberto so serve se e o da tela MESSAGES, que o envio fecha e a volta reabre */
    if (MESSAGE || TX_STATE || (SCREEN_MODE && !(SCREEN_MODE == 1 && MESSAGES_BACK)) || ALARM || BEEP || !PTT_UP ||
        (ptt && !(ptt[1] & 0x1000)))
        return CLOCK_MS - job->since > WAIT_MS ? refuse(job, BUSY) : 0;
    if (job->aprs && (job->length < BLE_TO_SIZE || !to_valid(job->text)))
        return refuse(job, INVALID_TEXT);
    for (i = job->aprs ? BLE_TO_SIZE : 0; i < job->length; i++) {
        unsigned c = (u8)job->text[i];

        if (c == ' ')
            continue;
        nonspace = 1;
        /* no APRS, o { abre o numero da mensagem, e o | e o ~ sao de outros usos */
        if (job->aprs ? c < ' ' || c > '}' || c == '{' || c == '|' : !ble_morse_char(c))
            return refuse(job, INVALID_TEXT);
    }
    if (!nonspace)
        return refuse(job, INVALID_TEXT);
    if (job->aprs && !aprs_numera())
        return refuse(job, NO_CALLSIGN);
    if (job->cancel)
        return refuse(job, STOPPED);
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

unsigned ble_morse_aprs(void)
{
    return JOB->aprs;
}

/* O texto do app, no ar ou a guardar, ou 0 se a mensagem e a do radio. No APRS, o TO esta nos BLE_TO_SIZE bytes antes. */
const char *ble_morse_text(unsigned *length)
{
    const volatile struct morse_job *job = JOB;
    unsigned to;

    if (!job || job->state < ACTIVE)
        return 0;
    to = job->aprs ? BLE_TO_SIZE : 0;
    *length = job->length - to;
    return (const char *)job->text + to;
}

/* ---------- a conversa ---------- */
void chat_recebe(const volatile u8 *quadro)
{
    volatile struct morse_job *job = JOB;

    if (!job || !BLE_HANDLE)
        return;
    job->generation = quadro[3];
    job->slot = quadro[4];
    job->chat = quadro[2] | CHAT_PEDIDO;
}

/* O pedido que ninguem atendeu, uma vez: as marcas, o lugar nos bits 15:8 e a geracao nos 23:16. 0 sem nenhum. */
unsigned chat_pedido(void)
{
    volatile struct morse_job *job = JOB;
    unsigned p;

    if (!job || !(job->chat & CHAT_PEDIDO))
        return 0;
    p = job->chat | job->slot << 8 | job->generation << 16;
    job->chat = 0;
    return p;
}

void chat_estado(unsigned estado, unsigned geracao, unsigned lugar)
{
    u8 b[6] = {'~', 'k', (u8)estado, (u8)geracao, (u8)lugar, 0};

    b[5] = sum(b, 5);
    RESPONDE(b, sizeof b);
}

/* O registro inteiro de uma vez: ate 9 pedacos, 234 B na fila do BLE, que tem 736 (secao 37). */
#define DO_REGISTRO  14u
#define REGISTRO_FIM 126u                   /* os dois ultimos bytes sao da hora, que o app nao usa */
#define TEXTO_FIM    107u                   /* o texto vai de 2 a 106; depois dele, a estacao e o numero (mensagem.c) */

void chat_manda(unsigned registro, unsigned geracao, unsigned lugar)
{
    u8 b[20];
    unsigned k, em, acabou = 0;

    b[0] = '~';
    b[1] = 'h';
    b[3] = (u8)geracao;
    for (em = 0; em < REGISTRO_FIM; em += DO_REGISTRO) {
        if (acabou && em + DO_REGISTRO <= TEXTO_FIM)
            continue;
        b[2] = (u8)(lugar | (em + DO_REGISTRO == REGISTRO_FIM ? 128u : 0));
        b[4] = (u8)em;
        LE_FLASH(registro + em, b + 5, DO_REGISTRO);
        for (k = em ? 0 : 2; k < DO_REGISTRO; k++)
            acabou |= !b[5 + k];
        b[19] = sum(b, 19);
        RESPONDE(b, sizeof b);
    }
}
