/* Os ajustes novos (v190) e a pasta SQL.
 *
 * O bloco de ajustes que o cabo enxerga (0x14B6C..0x14B8B e 0x14BCC..0x14BEB) e o resto dos 39 B gravados estao cheios
 * desde a v187. Os ajustes novos moram num registro do chip de dados, em 0xDC000 (livre no levantamento da secao 3), com
 * marca e soma como o Morse (0xD4000) e o APRS (0xD5000); o CHIRP e o Tempra Link o leem e gravam pelo comando estendido.
 * Os que o radio consulta a toda hora (o squelch, a cada 10 ms) tem copia na RAM, em 0xD4A8..0xD4BF: 24 B que nada do
 * firmware de fabrica usa, entre o fim do que a partida copia para a RAM (54440 B, 0x01E0016E) e a guarda da pilha
 * principal (0x5A5A5A5A em 0xD4C0, 0x01E53B82; o limite de pilha do processador vai de 0xD4D0 a 0xDCD0, 0x01E5402C).
 * Nenhuma instrucao referencia a faixa (secao 54). Na partida ela tem lixo: a MAGIA diz se a copia vale, e sem ela tudo
 * se comporta como o radio de fabrica.
 *
 * A pasta SQL junta o squelch: o MODE (NORMAL, o de fabrica; SNR, pela relacao sinal/ruido do chip, o 0x61; VOICE, so
 * com voz), o NORMAL LEVEL (o SQUELCH de fabrica, com o nome novo), o SNR LEVEL, o VOICE LEVEL, o HANG TIME (quanto o
 * audio fica aberto depois que o sinal some) e o TAIL CUT de fabrica. Os modos entram em dois pontos do laco do sinal
 * (secao 54): a vigia (o estado 3, 0x01E47C98, que pede 5 confirmacoes seguidas antes de abrir) chama sql_abre no lugar
 * de 0x01E44818, e a recepcao (os estados 4 e 6, 0x01E47502 e 0x01E47516) chama sql_fecha no lugar de 0x01E4487E. Com o
 * SQL em OFF (o NORMAL LEVEL em 0) tudo fica como a fabrica: aberto sempre. O CTCSS/DCS do canal continua sendo
 * conferido pela fabrica depois da abertura.
 *
 * O VOICE e desenho nosso (o "smart squelch" do vuurwerk exige licenca comercial para ser portado): com a SNR acima do
 * limiar, ele soma pontos quando o tom do audio (0x6E, o N/R de 20 ms) muda e o nivel (0x6F) passa do piso - a fala
 * muda de tom o tempo todo -, e perde pontos com portadora muda, tom parado (um apito, dados) ou chiado. Abre com os
 * pontos acima do limiar do VOICE LEVEL e fecha quando eles zeram ou a SNR cai, depois do HANG TIME. Desde a v191 so
 * conta a janela nova do 0x6E (ele muda a cada ~20 ms): na v190 cada leitura repetida tirava um ponto, e a fala quase
 * nao abria (no radio do dono, so gritando e so no nivel 1).
 *
 * Desde a v197 os dois niveis tem 10 posicoes com o numero que a SIGNAL INFO mostra, de 25 a 70 de 5 em 5: o SNR LEVEL
 * e a SNR em %, e o VOICE LEVEL o piso do AUDIO (o 0x6F, em dB pela Beken). O registro guarda a posicao (1 a 10), e o
 * que ja estava gravado (1 a 9) vale a posicao de mesmo numero. O SET SQL da SIGNAL INFO (a tecla #) grava os dois.
 *
 * As leituras do chip no estado 4 vao a cada terceira chamada (30 ms): com o audio aberto, o barramento ocupado sem
 * parar vazava para o alto-falante (o apito da v122, secao 24). */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef int s32;
typedef short s16;

#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

FIRMWARE(REG_R, 0x01E407C0);           unsigned REG_R(unsigned);
FIRMWARE(SQL_ABERTO, 0x01E44818);      unsigned SQL_ABERTO(void);   /* 1 = abriu (ou o SQL em OFF) */
FIRMWARE(SQL_FECHOU, 0x01E4487E);      unsigned SQL_FECHOU(void);   /* 1 = fechou (0 com o SQL em OFF) */
int le_registro(u32, void *, unsigned);          /* bancos.c: marca e soma conferidas, ou zerado */
void grava_registro(u32, void *, unsigned);      /* bancos.c: so em setor apagado ou ja nosso */
#define TIQUE_MS     RAM(u32, 0x00014810)
#define SQL_NIVEL    RAM(u8, 0x00014B6C)
#define SQL_TRAVADO  RAM(u8, 0x00015372)   /* 1: a fabrica responde "fechado" sempre (0x01E44818) */
#define VALOR        RAM(u16, 0x00014BFC)  /* o valor do item em edicao (o motor de menus) */

#define SETOR_EXTRA  0x000DC000u
#include "rapido.h"
#include "iambic.h"
#include "teclado.h"
unsigned teclado_confirma(unsigned novo);         /* rapido.c: o aviso do KEYPAD; 1 o OK */

/* O registro no chip de dados: 32 B, a marca "XTR1" (bancos.c, marca_de), os ajustes e a soma. Zerado vale o padrao:
 * NORMAL, os niveis no meio (5), o HANG TIME em OFF e o resto desligado, menos o RX WAKE (v204), cujo bit e o do OFF. */
struct extra {
    u16 marca[2];
    u8 sql_modo, snr_nivel, voz_nivel, espera;        /* espera: o HANG TIME */
    u8 busca_tempo, busca_flags, tx_aviso, tx_flags;
    u8 lead_in, prior_flags, prior_lo, prior_hi;
    u8 cascata_passo, cascata_am;                     /* v195: a WATERFALL; o passo + 1 (0: o padrao, 12,5 kHz) */
    u8 rapido[5];                                     /* v198: as vagas do QUICK ACCESS (rapido.h), 0 a vazia */
    u8 estilo;                                        /* v206: a pasta STYLE (tela.c), 0 o de fabrica */
    u8 teclado;                                       /* v207: o SYSTEM > KEYPAD (teclado.h) */
    u8 reservado_1;
    u8 keyer_reversed, keyer_cw, keyer_hold;          /* v210: a pasta MORSE; o QSK DELAY + 1 (0: o padrao) */
    u8 reservado_2;
    u16 soma;
};
typedef char confere_extra[sizeof(struct extra) == 32 ? 1 : -1];

/* A copia na RAM: os ajustes e o estado do squelch. 24 B, exatos. */
struct ram_extra {
    u8 magia;
    u8 sql_modo : 4, teclado : 4;          /* v207: o KEYPAD (teclado.h), onde os apps o leem no retrato */
    u8 snr_nivel : 4, voz_nivel : 4;       /* v206: juntos (1 a 10 cada), e o byte que sobrou e o do STYLE */
    u8 estilo;                             /* 0xD4AB: o tela.c o le */
    u8 espera, busca_tempo, busca_flags;
    u8 remote_keyer;                       /* 0xD4AF: o manipulador do app (remoto.c) */
    u32 ble_morse_job;                     /* 0xD4B0: o pedido do app (morse_ble.c) */
    u8 cw_bias;                            /* 0xD4B4: o bias calibrado do PA na TX em CW (bancos.c, gancho_pa) */
    u8 voz_pontos;                         /* os pontos do VOICE */
    u8 voz_tom;                            /* o tom da ultima janela, em 16 Hz */
    u8 vez;                                /* conta as chamadas do estado 4 (le a cada terceira) */
    u16 espera_ate;                        /* o fim do HANG TIME (os 16 bits de baixo do TIQUE_MS); 0 sem espera */
    u16 voz_bruto;                         /* v191: o 0x6E da ultima janela contada (o VOICE so conta a nova) */
    u8 keyer : 2, keyer_qsk : 1, keyer_reversed : 1, keyer_cw : 1, keyer_hold : 3;   /* 0xD4BC (iambic.h) */
    u8 keyer_espera;                       /* 0xD4BD: as palhetas tem de soltar antes de valer; um byte so dele, que o
                                            * laco do sinal escreve enquanto o menu escreve o de cima */
    u8 aberto;                             /* o que o sql_fecha respondeu por ultimo (0 aberto) */
    u8 rapido;                             /* v198: o estado do QUICK ACCESS (rapido.c e mensagem.c, em 0xD4BF) */
};
typedef char confere_ram[sizeof(struct ram_extra) == 24 ? 1 : -1];
typedef char confere_estilo[__builtin_offsetof(struct ram_extra, estilo) == 0xD4AB - 0xD4A8 ? 1 : -1];
typedef char confere_remoto[__builtin_offsetof(struct ram_extra, remote_keyer) == 0xD4AF - 0xD4A8 ? 1 : -1];
typedef char confere_pedido[__builtin_offsetof(struct ram_extra, ble_morse_job) == 0xD4B0 - 0xD4A8 ? 1 : -1];
typedef char confere_bias[__builtin_offsetof(struct ram_extra, cw_bias) == KEYER_CW_BIAS_ADDR - 0xD4A8 ? 1 : -1];
typedef char confere_keyer[__builtin_offsetof(struct ram_extra, keyer_espera) == KEYER_RAM + 1 - 0xD4A8 ? 1 : -1];
typedef char confere_rapido[__builtin_offsetof(struct ram_extra, rapido) == 0xD4BF - 0xD4A8 ? 1 : -1];
#define EXTRA        (*(volatile struct ram_extra *)0x0000D4A8)
#define MAGIA        0x5Eu

enum { SQL_NORMAL, SQL_SNR, SQL_VOZ };
#define NIVEIS          10u               /* v197: as posicoes do SNR LEVEL e do VOICE LEVEL */
#define NIVEL_VALOR(n)  (20u + 5u * (n))  /* a posicao (1 a 10) no numero que o menu mostra: 25 a 70 */

/* O registro, conferido; sem registro valido, o padrao. */
static void extra_le(struct extra *e)
{
    unsigned k;

    if (!le_registro(SETOR_EXTRA, e, sizeof *e)) {
        e->snr_nivel = e->voz_nivel = 5;
    }
    if (e->sql_modo > SQL_VOZ)
        e->sql_modo = SQL_NORMAL;
    if (e->snr_nivel < 1 || e->snr_nivel > NIVEIS)
        e->snr_nivel = 5;
    if (e->voz_nivel < 1 || e->voz_nivel > NIVEIS)
        e->voz_nivel = 5;
    if (e->espera > 4)
        e->espera = 0;
    for (k = 0; k < RAPIDAS; k++)
        if (e->rapido[k] >= RAPIDO_OPCOES)
            e->rapido[k] = 0;
    if (e->estilo >> 5 > 2)
        e->estilo = 0;
    if (e->teclado > KEYPAD_BJ7800)
        e->teclado = 0;
}

/* v213: o nome do Bluetooth diz de que radio e o teclado: BJ8300-TEMPRA, HF123D-TEMPRA ou BJ7800-TEMPRA (os Tempra Link
 * procuram o fim dele). As 13 letras moram na RAM, onde a partida as copia da flash (0x01E56C00), onde a ligacao as le
 * (a caracteristica 2A00, 0x01E4E16C) e de onde sai o anuncio (montar.py, AJUSTES_REMENDOS); o KEYPAD so troca as 6
 * primeiras. Com o anuncio no ar ele se refaz, como no fim de cada TX. Com uma ligacao aberta a fabrica nada faz aqui, e o
 * refaz quando ela acaba (0x01E4E5AC). Na partida o Bluetooth ainda esta desligado, e ja liga com o nome certo. */
#define NOME_BLE     ((volatile u8 *)0x0000716C)
#define BLE_LIGADO   RAM(u8, 0x0001479C)
FIRMWARE(BLE_ANUNCIA, 0x01E3CF5A);     void BLE_ANUNCIA(unsigned liga);

static void ble_nome(void)
{
    static const char modelo[][6] = {"BJ8300", "HF123D", "BJ7800"};   /* na ordem do KEYPAD (teclado.h) */
    const char *m = modelo[EXTRA.teclado];
    unsigned i, muda = 0;

    for (i = 0; i < sizeof *modelo; i++) {
        muda |= NOME_BLE[i] ^ (u8)m[i];
        NOME_BLE[i] = (u8)m[i];
    }
    if (muda && BLE_LIGADO) {
        BLE_ANUNCIA(0);
        BLE_ANUNCIA(1);
    }
}

/* A copia na RAM a partir do registro: na partida e quando o cabo grava os ajustes. */
void extra_carrega(void)
{
    struct extra e;

    extra_le(&e);
    EXTRA.magia = 0;                       /* invalida enquanto copia: o squelch nao le meia copia */
    EXTRA.sql_modo = e.sql_modo;
    EXTRA.snr_nivel = e.snr_nivel;
    EXTRA.voz_nivel = e.voz_nivel;
    EXTRA.estilo = e.estilo;
    EXTRA.teclado = e.teclado;
    EXTRA.keyer_reversed = e.keyer_reversed == 1;
    EXTRA.keyer_cw = KEYER_COM_CW && e.keyer_cw == 1;
    EXTRA.keyer_hold = e.keyer_hold && e.keyer_hold <= KEYER_HOLD_OPTIONS ? e.keyer_hold - 1 : KEYER_HOLD_DEFAULT;
    EXTRA.keyer_espera = 1;
    EXTRA.espera = e.espera;
    EXTRA.busca_tempo = e.busca_tempo;
    EXTRA.busca_flags = e.busca_flags;
    EXTRA.remote_keyer = 0;
    EXTRA.cw_bias = 0;
    EXTRA.voz_pontos = EXTRA.voz_tom = EXTRA.vez = 0;
    EXTRA.espera_ate = EXTRA.voz_bruto = 0;
    EXTRA.aberto = 0;
    EXTRA.magia = MAGIA;                   /* o rapido fica: o zera_envio (bancos.c) o zera, e o menu o usa entre cargas */
    ble_nome();
}

/* O registro chegou pelo cabo (gancho_cabo, bancos.c): 1 se o STYLE mudou, para a tela se refazer. */
unsigned extra_do_cabo(void)
{
    unsigned antes = EXTRA.estilo;

    extra_carrega();
    return EXTRA.estilo != antes;
}

/* Um campo do registro mudou pelo menu: grava o registro e refaz a copia. */
static void extra_muda(unsigned campo, unsigned valor)
{
    struct extra e;

    extra_le(&e);
    ((u8 *)&e)[campo] = (u8)valor;
    grava_registro(SETOR_EXTRA, &e, sizeof e);
    extra_carrega();
}
#define CAMPO(c)  ((unsigned)(unsigned long)&((struct extra *)0)->c)

/* ---------- o manipulador, na pasta MORSE (v210; o do Hazok652, no PR 6) ----------
 * O TX KEYER liga as palhetas (o PTT e o PF2) na tela principal, e o TX QSK diz se elas transmitem ou so treinam no
 * alto-falante. Os dois nunca sao gravados: a partida, o RESET e os ajustes pelo cabo os desligam. */
const char keyer_mode_title[] = "TX KEYER";
const char *const keyer_mode_options[] = {"OFF", "IAMBIC A", "IAMBIC B"};
const char keyer_qsk_title[] = "TX QSK";
const char keyer_reverse_title[] = "TX REVERSE";
const char *const keyer_qsk_options[] = {"OFF", "ON"};
const char keyer_format_title[] = "TX MODE";
const char *const keyer_format_options[1 + KEYER_COM_CW] = {"FM TONE",
#if KEYER_COM_CW
    "CW"
#endif
};
const char keyer_hold_title[] = "QSK DELAY";
const char *const keyer_hold_options[KEYER_HOLD_OPTIONS] = {"50 MS", "100 MS", "200 MS", "300 MS", "500 MS", "1 S"};
static const u16 keyer_hold_ms[KEYER_HOLD_OPTIONS] = {50, 100, 200, 300, 500, 1000};

u16 keyer_get_hold(void)
{
    unsigned hold = EXTRA.keyer_hold;

    return EXTRA.magia == MAGIA && hold < KEYER_HOLD_OPTIONS ? hold : KEYER_HOLD_DEFAULT;
}

void keyer_save_hold(void)
{
    extra_muda(CAMPO(keyer_hold), VALOR < KEYER_HOLD_OPTIONS ? VALOR + 1 : 0);
}

unsigned keyer_get_hold_ms(void)
{
    return keyer_hold_ms[keyer_get_hold()];
}

u16 keyer_get_format(void)
{
    return EXTRA.magia == MAGIA && EXTRA.keyer_cw;
}

void keyer_save_format(void)
{
    extra_muda(CAMPO(keyer_cw), VALOR == 1);
}

u16 keyer_get_mode(void)
{
    return KEYER_MODE_RAM();
}

void keyer_set_mode(void)
{
    EXTRA.keyer_espera = 1;
    EXTRA.keyer = VALOR <= KEYER_B ? VALOR : KEYER_OFF;
    if (!EXTRA.keyer)
        EXTRA.keyer_qsk = 0;
}

/* A partida, o RESET e os ajustes pelo cabo: as teclas voltam a ser as do radio. */
void keyer_desliga(void)
{
    EXTRA.keyer = KEYER_OFF;
    EXTRA.keyer_qsk = 0;
}

u16 keyer_get_qsk(void)
{
    return EXTRA.magia == MAGIA && EXTRA.keyer_qsk;
}

void keyer_set_qsk(void)
{
    EXTRA.keyer_qsk = VALOR == 1;
}

void keyer_toggle_qsk(void)
{
    EXTRA.keyer_qsk = !EXTRA.keyer_qsk;
}

u16 keyer_get_reverse(void)
{
    return EXTRA.magia == MAGIA && EXTRA.keyer_reversed;
}

void keyer_save_reverse(void)
{
    extra_muda(CAMPO(keyer_reversed), VALOR == 1);
}

/* Um aperto so vale depois de as duas palhetas soltarem. */
unsigned keyer_accept_press(unsigned paddles)
{
    unsigned armed = !EXTRA.keyer_espera;

    EXTRA.keyer_espera = paddles != 0;
    return armed && paddles;
}

/* A WATERFALL (medidores.c, v195): o passo (0 a 5, os do espectro) e, no bit 3, o AM da ultima vez. O CHIRP e o Tempra
 * Link regravam o registro com os bytes que nao conhecem como leram. */
#define CASCATA_PADRAO 3u                  /* 12,5 kHz */

unsigned cascata_le(void)
{
    struct extra e;

    extra_le(&e);
    return (e.cascata_passo >= 1 && e.cascata_passo <= 6 ? e.cascata_passo - 1u : CASCATA_PADRAO) |
           (e.cascata_am == 1 ? 8u : 0u);
}

/* Na saida da tela: grava o registro so se mudou (cada gravacao reescreve o setor). */
void cascata_guarda(unsigned passo, unsigned am)
{
    struct extra e;

    if (cascata_le() == (passo | am << 3))
        return;
    extra_le(&e);
    e.cascata_passo = (u8)(passo + 1);
    e.cascata_am = (u8)am;
    grava_registro(SETOR_EXTRA, &e, sizeof e);
}

/* ---------- o QUICK ACCESS (v198, rapido.c) ---------- */

/* No registro, a pasta STYLE (v206) e o numero depois do ultimo que havia, e as outras ficam com o delas: as vagas
 * gravadas antes dela, no radio, no CHIRP e nos backups, abrem o mesmo de sempre. No radio, a ordem e a do menu. */
#define VAGA_STYLE   (RAPIDO_OPCOES - 1u)

void rapido_vagas_le(u8 *v)
{
    struct extra e;
    unsigned k, d;

    extra_le(&e);
    for (k = 0; k < RAPIDAS; k++) {
        d = e.rapido[k];
        v[k] = (u8)(d == VAGA_STYLE ? RAPIDO_STYLE : d + (d >= RAPIDO_STYLE));
    }
}

/* As vagas mudadas pela tela: grava o registro so se mudou (cada gravacao reescreve o setor). */
void rapido_vagas_grava(const u8 *v)
{
    struct extra e;
    unsigned k, d, muda = 0;

    extra_le(&e);
    for (k = 0; k < RAPIDAS; k++) {
        d = v[k] == RAPIDO_STYLE ? VAGA_STYLE : v[k] - (v[k] > RAPIDO_STYLE);
        muda |= e.rapido[k] != d;
        e.rapido[k] = (u8)d;
    }
    if (muda)
        grava_registro(SETOR_EXTRA, &e, sizeof e);
}

/* O "L" do item: as vagas usadas, separadas por virgula, enquanto cabem nas 19 letras; depois, "..". */
void rapido_resumo(char *s)
{
    u8 v[RAPIDAS];
    char nome[12], *p = s;
    const char *n;
    unsigned k, l;

    rapido_vagas_le(v);
    *p = 0;
    for (k = 0; k < RAPIDAS; k++) {
        if (!v[k])
            continue;
        n = rapido_nome(v[k], nome);
        for (l = 0; n[l]; l++)
            ;
        if (p - s + 2 + l > 17) {
            *p++ = '.';
            *p++ = '.';
            break;
        }
        if (p > s) {
            *p++ = ',';
            *p++ = ' ';
        }
        while (*n)
            *p++ = *n++;
    }
    if (p == s) {
        *p++ = 'N';
        *p++ = 'O';
        *p++ = 'N';
        *p++ = 'E';
    }
    *p = 0;
}

/* ---------- o squelch ---------- */

/* O limiar da SNR (o 0x61): o chiado fica perto de 59 e um sinal forte em 170 (secao 53). Desde a v197 o nivel e a SNR
 * em % da SIGNAL INFO ((0x61 - 24) x 100 / 146), de 25% a 70%: o limiar e o primeiro 0x61 que a tela mostra com aquele %
 * ou mais, de 61 a 127 (os 62 a 126 da v191 eram os niveis 1 a 9, 26% a 69%). */
static unsigned limiar_snr(unsigned nivel)
{
    return 24 + (NIVEL_VALOR(nivel) * 146 + 99) / 100;
}
#define VOZ_SNR_MIN  72u   /* no VOICE, abaixo disso e chiado de todo e fecha (o limiar do nivel 1 da v190) */
#define VOZ_PONTOS   5u    /* v197: os pontos para abrir, fixos (os do nivel 5 de antes); o nivel e so o piso do AUDIO */

/* O VOICE: a janela nova do tom e o nivel do audio, e os pontos sobem com fala e descem com o resto. Devolve 1 com voz.
 * O piso do AUDIO e o VOICE LEVEL, o mesmo numero da SIGNAL INFO (v197; no teste do dono a fala deu AUDIO 64, a
 * portadora muda 24 e o chiado 73, que a SNR barra). Os pontos variavam de 3 a 7 com o nivel: cada janela com fala vale
 * 3, e a diferenca era de 20 a 40 ms, entao ficaram fixos. */
static unsigned voz_conta(void)
{
    unsigned v = REG_R(0x6E), n = v >> 9 & 0x7F, r = v & 0x1FF, nv = EXTRA.voz_nivel, f, t, p = EXTRA.voz_pontos;

    if (v != EXTRA.voz_bruto) {            /* so a janela nova conta: o 0x6E muda a cada ~20 ms */
        EXTRA.voz_bruto = (u16)v;
        f = r ? n * 25390625u / r / 1000u : 0;
        t = f >> 4;                        /* em 16 Hz */
        if ((REG_R(0x6F) & 0x7F) < NIVEL_VALOR(nv) || f < 150 || f > 2600)
            p = p > 2 ? p - 2 : 0;         /* portadora muda, ou tom fora da faixa da voz */
        else if (t + 1 < EXTRA.voz_tom || t > EXTRA.voz_tom + 1u)
            p = p < 60 ? p + 3 : 60;      /* o tom mudou de verdade: fala */
        else
            p = p ? p - 1 : 0;             /* o tom parado: apito ou dados */
        EXTRA.voz_tom = (u8)t;
        EXTRA.voz_pontos = (u8)p;
    }
    return p >= VOZ_PONTOS;
}

/* A vigia, no lugar de 0x01E44818: 1 = pode abrir. */
unsigned sql_abre(void)
{
    unsigned modo = EXTRA.sql_modo, snr;

    if (!SQL_NIVEL || EXTRA.magia != MAGIA || modo == SQL_NORMAL)
        return SQL_ABERTO();
    if (SQL_TRAVADO == 1)
        return 0;
    snr = REG_R(0x61) & 0xFF;
    if (modo == SQL_SNR)
        return snr >= limiar_snr(EXTRA.snr_nivel);
    if (snr < VOZ_SNR_MIN) {               /* no VOICE, so o chiado de todo fecha pela SNR */
        EXTRA.voz_pontos = 0;
        return 0;
    }
    return voz_conta();
}

/* O HANG TIME, em ms: OFF, 0,5, 1, 2 e 3 s. */
static unsigned espera_ms(unsigned k)
{
    return k == 0 ? 0 : k == 1 ? 500 : 1000 * (k - 1);
}

/* A recepcao, no lugar de 0x01E4487E: 1 = fechou. */
unsigned sql_fecha(void)
{
    unsigned modo = EXTRA.sql_modo, fechou, snr;
    u16 agora = (u16)TIQUE_MS;

    if (!SQL_NIVEL || EXTRA.magia != MAGIA)
        return SQL_FECHOU();
    if (modo == SQL_NORMAL) {
        fechou = SQL_FECHOU();
    } else if (++EXTRA.vez < 3) {
        return EXTRA.aberto ? 0 : 1;       /* entre as leituras, a mesma resposta */
    } else {
        EXTRA.vez = 0;
        snr = REG_R(0x61) & 0xFF;
        if (modo == SQL_SNR)
            fechou = snr + 6 < limiar_snr(EXTRA.snr_nivel) || snr < 60;   /* 6 de folga, e o chiado (~59) fecha */
        else
            fechou = snr < VOZ_SNR_MIN || (!voz_conta() && !EXTRA.voz_pontos);
    }
    if (!fechou) {
        EXTRA.espera_ate = 0;
        EXTRA.aberto = 1;
        return 0;
    }
    if (EXTRA.espera) {                    /* o HANG TIME: fica aberto mais um pouco */
        if (!EXTRA.espera_ate)
            EXTRA.espera_ate = (u16)(agora + espera_ms(EXTRA.espera)) | 1;
        if ((s16)(EXTRA.espera_ate - agora) > 0)
            return 0;
    }
    EXTRA.espera_ate = 0;
    EXTRA.aberto = 0;
    EXTRA.voz_pontos = 0;
    return 1;
}

/* ---------- os itens da pasta SQL ---------- */
const char titulo_sql_modo[] = "MODE";
const char *const sql_modo_opcoes[3] = {"NORMAL", "SNR", "VOICE"};
const char titulo_snr_nivel[] = "SNR LEVEL";
const char titulo_voz_nivel[] = "VOICE LEVEL";
const char *const snr_opcoes[NIVEIS] = {"25%", "30%", "35%", "40%", "45%", "50%", "55%", "60%", "65%", "70%"};
const char *const voz_opcoes[NIVEIS] = {"25 DB", "30 DB", "35 DB", "40 DB", "45 DB", "50 DB", "55 DB", "60 DB", "65 DB",
                                        "70 DB"};
const char titulo_espera[] = "HANG TIME";
const char *const espera_opcoes[5] = {"OFF", "0.5 S", "1 S", "2 S", "3 S"};

u16 sql_modo_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.sql_modo;
}

void sql_modo_grava(void)
{
    extra_muda(CAMPO(sql_modo), VALOR <= SQL_VOZ ? VALOR : SQL_NORMAL);
}

u16 snr_nivel_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.snr_nivel - 1;
}

void snr_nivel_grava(void)
{
    extra_muda(CAMPO(snr_nivel), (VALOR < NIVEIS ? VALOR : 4) + 1);
}

u16 voz_nivel_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.voz_nivel - 1;
}

void voz_nivel_grava(void)
{
    extra_muda(CAMPO(voz_nivel), (VALOR < NIVEIS ? VALOR : 4) + 1);
}

/* O SET SQL da SIGNAL INFO (medidores.c, v197): o SNR LEVEL e o VOICE LEVEL (posicoes 1 a 10) numa gravacao so. */
void sql_niveis(unsigned snr, unsigned voz)
{
    struct extra e;

    extra_le(&e);
    e.snr_nivel = (u8)snr;
    e.voz_nivel = (u8)voz;
    grava_registro(SETOR_EXTRA, &e, sizeof e);
    extra_carrega();
}

u16 espera_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.espera;
}

void espera_grava(void)
{
    extra_muda(CAMPO(espera), VALOR <= 4 ? VALOR : 0);
}

/* ---------- a busca (o item 2 do relatorio de 01/12) ----------
 * RESUME TIME: parada num sinal, a busca de fabrica espera o 50 que ela poe no h[0x14618] (5 s no tique de 100 ms) nos
 * quatro sitios da retomada (0x01E46EB2 e 0x01E46ECC no modo 3, 0x01E46F4E e 0x01E46F68 no 11): o "r0 = 50; h[r4+0] =
 * r0" vira "call retomada_tempo", que poe o tempo escolhido (r4 e o 0x14618 nos quatro; depois de cada sitio o r0 e
 * reescrito antes de ser lido). SCAN LAMP e STOP BEEP: a busca para na quarta medida aberta seguida (0x01E46AFA) e vai a
 * 0x01E47748 (0x01E47768 no modo 11), cujo "r0 = 1270" vira "call busca_parou", que acende a luz pelo ABR e bipa, e
 * devolve o 1270 (os destinos dos desvios logo depois so leem o r0, o r4 e o r6). */
#define RETOMADA     RAM(u16, 0x00014618)  /* o tique de 100 ms o desconta (0x01E417B4) */
#define BEEP_PROMPT  RAM(u8, 0x00014B72)   /* o KEY BEEP: o bipe de fabrica so toca com ele */
FIRMWARE(LUZ_ABR, 0x01E3951C);         void LUZ_ABR(void);          /* acende a luz pelo ABR */
FIRMWARE(BIPE, 0x01E38B4C);            void BIPE(unsigned);         /* o tom 134 + n */
#define BUSCA_LUZ    2u
#define BUSCA_BIPE   4u
static const u8 RETOMADAS[7] = {10, 20, 30, 50, 80, 100, 150};   /* em 100 ms; o 5 s (50) e o de fabrica */

void retomada_tempo(void)
{
    unsigned k = EXTRA.magia == MAGIA ? EXTRA.busca_tempo : 0;

    RETOMADA = k && k <= 7 ? RETOMADAS[k - 1] : 50;
}

unsigned busca_parou(void)
{
    unsigned bp;

    if (EXTRA.magia == MAGIA) {
        if (EXTRA.busca_flags & BUSCA_LUZ)
            LUZ_ABR();
        if (EXTRA.busca_flags & BUSCA_BIPE) {
            bp = BEEP_PROMPT;              /* o bipe de parada toca mesmo com o KEY BEEP desligado */
            BEEP_PROMPT = 1;
            BIPE(4);                       /* v192: o B4, 1400 Hz, pausa, 1400 Hz (o B6 e o de tecla) */
            BEEP_PROMPT = (u8)bp;
        }
    }
    return 1270;                           /* o "r0 = 1270" que a chamada substitui */
}

const char titulo_retomada[] = "RESUME TIME";
const char *const retomada_opcoes[7] = {"1 S", "2 S", "3 S", "5 S", "8 S", "10 S", "15 S"};
const char titulo_busca_luz[] = "SCAN LAMP";
const char titulo_busca_bipe[] = "STOP BEEP";
const char *const liga_opcoes[2] = {"OFF", "ON"};

u16 retomada_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.busca_tempo && e.busca_tempo <= 7 ? e.busca_tempo - 1 : 3;
}

void retomada_grava(void)
{
    extra_muda(CAMPO(busca_tempo), (VALOR < 7 ? VALOR : 3) + 1);
}

static u16 bit_le(unsigned campo, unsigned bit)
{
    struct extra e;

    extra_le(&e);
    return (((u8 *)&e)[campo] & bit) != 0;
}

static void bit_grava(unsigned campo, unsigned bit)
{
    struct extra e;

    extra_le(&e);
    extra_muda(campo, VALOR ? ((u8 *)&e)[campo] | bit : ((u8 *)&e)[campo] & ~bit);
}

u16 busca_luz_le(void)
{
    return bit_le(CAMPO(busca_flags), BUSCA_LUZ);
}

void busca_luz_grava(void)
{
    bit_grava(CAMPO(busca_flags), BUSCA_LUZ);
}

u16 busca_bipe_le(void)
{
    return bit_le(CAMPO(busca_flags), BUSCA_BIPE);
}

void busca_bipe_grava(void)
{
    bit_grava(CAMPO(busca_flags), BUSCA_BIPE);
}

/* ---------- o RX WAKE (v204, pasta WATCH) ----------
 * A abertura do RX no laco do sinal (0x01E47E02, logo antes de o estado da recepcao ir a 4) acende a luz pelo ABR
 * (0x01E3951C): a tela apagada acende sozinha, e a acesa recarrega o tempo. Em OFF, a apagada fica apagada (o LED verde
 * mostra o RX) ate uma tecla, o PTT incluido, a acender; a acesa recarrega como antes, e o laco nao a apaga durante o
 * RX (o estado 4, 0x01E4655A). O tempo da luz nao muda. O bit 3 das flags da busca guarda o OFF: zerado, o registro vale
 * ON, como a fabrica. */
#define RX_ESCURO    8u
#define LUZ_ACESA    RAM(u8, 0x00015386)   /* a marca da luz (0x01E394D6) */

void gancho_rx_luz(void)
{
    if (EXTRA.magia != MAGIA || !(EXTRA.busca_flags & RX_ESCURO) || LUZ_ACESA)
        LUZ_ABR();
}

const char titulo_rx_luz[] = "RX WAKE";

u16 rx_luz_le(void)
{
    return !bit_le(CAMPO(busca_flags), RX_ESCURO);
}

void rx_luz_grava(void)
{
    struct extra e;

    extra_le(&e);
    extra_muda(CAMPO(busca_flags), VALOR ? e.busca_flags & ~RX_ESCURO : e.busca_flags | RX_ESCURO);
}

/* ---------- a pasta STYLE (v206) ----------
 * O THEME, o FREQ COLOR e o S-METER num byte do registro (o formato no tela.c, estilo_cor); o OK vale na hora, porque o
 * menu redesenha a tela depois do set. */
const char titulo_tema[] = "THEME", titulo_freq_cor[] = "FREQ COLOR", titulo_medidor[] = "S-METER";
const char *const tema_opcoes[] = {"GREEN", "BLUE", "CYAN", "PURPLE", "PINK", "ORANGE", "GRAY", "NIGHT"};
const char *const freq_cor_opcoes[] = {"WHITE", "THEME", "AMBER", "CYAN"};
const char *const medidor_opcoes[] = {"CLASSIC", "THEME", "SOLID"};

static unsigned estilo_de(unsigned desloca, unsigned mascara)
{
    struct extra e;

    extra_le(&e);
    return e.estilo >> desloca & mascara;
}

static void estilo_muda(unsigned desloca, unsigned mascara)
{
    struct extra e;

    extra_le(&e);
    extra_muda(CAMPO(estilo), (e.estilo & ~(mascara << desloca)) | (VALOR & mascara) << desloca);
}

u16 tema_le(void)         { return (u16)estilo_de(0, 7); }
void tema_grava(void)     { estilo_muda(0, 7); }
u16 freq_cor_le(void)     { return (u16)estilo_de(3, 3); }
void freq_cor_grava(void) { estilo_muda(3, 3); }
u16 medidor_le(void)      { return (u16)estilo_de(5, 3); }
void medidor_grava(void)  { estilo_muda(5, 3); }

/* ---------- SYSTEM > KEYPAD (v207) ----------
 * As teclas da frente do BJ-8300, as do KSUN HF123D ou, na v210, as do BJ-7800 (teclado.h). Escolher outro abre um aviso
 * (rapido.c), que diz para que radio ele e: so o OK dele troca. O EXIT, ou o MENU EXIT TIME, deixa como estava, e o
 * item mostra o de antes. */
const char titulo_teclado[] = "KEYPAD";
const char *const teclado_opcoes[] = {"BJ-8300", "HF123D", "BJ-7800"};

u16 teclado_le(void)
{
    struct extra e;

    extra_le(&e);
    return e.teclado;
}

void teclado_grava(void)
{
    unsigned era = teclado_le();

    if (VALOR != era && teclado_confirma(VALOR))
        extra_muda(CAMPO(teclado), VALOR);
    else
        VALOR = (u16)era;
}
