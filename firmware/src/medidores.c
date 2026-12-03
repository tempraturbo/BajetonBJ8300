/* SIGNAL (v190): a tela que mostra tudo o que o BK4819 mede do sinal recebido, na pasta TOOLS.
 *
 * O audio da recepcao nao chega ao JieLi (secao 52), mas o chip de radio mede o sinal por dentro, e varios desses
 * registradores nao estao em documento nenhum da Beken; a secao 53 conta como cada um foi conferido no radio (o formato
 * e a escala estao no medidores.h). A tela le uma rodada de registradores a cada 25 ms, tira a media de cada janela de
 * 250 ms e a desenha: a forca (dBm e S), a relacao sinal/ruido, o desvio de frequencia do transmissor (o AFC interno),
 * o tom do audio, o nivel do audio, quem esta nos canais ao lado e o ruido. O alto-falante segue o squelch, como numa
 * tela de escuta (o REG_0C, o squelch de RSSI e ruido: o CTCSS/DCS do canal nao entra). O OK congela, o EXIT sai.
 *
 * O * liga o TRACK: a correcao automatica de um transmissor fora de frequencia (ou do Doppler de um satelite). A cada
 * 2 s, com sinal, a sintonia anda metade do que o AFC interno ainda corrige (o AFC leva ~3,4 s para assentar: de meio
 * em meio passo, sem oscilar), ate +-15 kHz; a sintonia vai direto no 0x38/0x39, a partir da frequencia que o chip
 * tinha na entrada (que ja traz a correcao do cristal), desligando e religando o 0x30, como o espectro de fabrica
 * (0x01E4AF1E). O canal gravado nao muda, e o TX nao entra: na saida o radio sintoniza de novo (ESTADO_RX).
 * Sinal e o squelch aberto ou, desde a v191, a SNR em 50% ou mais: uma portadora na borda do canal (12,5 kHz fora) deixa
 * o squelch de ruido fechado com a SNR em ~76%, e o TRACK nem comecava (no chiado a SNR fica em ~24%). Sem sinal por
 * 5 s, o TRACK volta a frequencia da entrada e espera o proximo, de qualquer lado.
 *
 * As leituras sao espacadas de proposito: o barramento do chip ocupado sem parar vazava para o audio demodulado (o
 * apito da v122, secao 24), e 25 ms por rodada (~5 ms de barramento) e o ritmo que o APRS RX usa desde entao.
 *
 * Nada aqui tem .data nem .bss: o estado mora na pilha do set do item. */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef int s32;
typedef short s16;

#include "medidores.h"

#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

FIRMWARE(REG_R, 0x01E407C0);           unsigned REG_R(unsigned);
FIRMWARE(REG_W, 0x01E39D82);           void REG_W(unsigned, unsigned);
FIRMWARE(WDT, 0x01E37E76);             void WDT(void);
FIRMWARE(ESPERA_2MS, 0x01E36286);      void ESPERA_2MS(unsigned);
FIRMWARE(COLUNAS, 0x01E43CF4);         void COLUNAS(unsigned);
FIRMWARE(ACORDA, 0x01E39EE4);          void ACORDA(void);
FIRMWARE(DESARMA_DW, 0x01E3FDE4);      void DESARMA_DW(void);
FIRMWARE(TEMPO_MENU, 0x01E484F8);      void TEMPO_MENU(void);
FIRMWARE(AUDIO_DO_CHIP, 0x01E39E22);   void AUDIO_DO_CHIP(unsigned);
FIRMWARE(PEDE_AMPLI, 0x01E39E2C);      void PEDE_AMPLI(unsigned);
FIRMWARE(AMPLI, 0x01E39CFC);           void AMPLI(unsigned);
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
void tela_sinal(const struct medidas *m, unsigned congelado);   /* telas.c */
#define TIQUE_MS     RAM(u32, 0x00014810)
#define SAVE         RAM(u8, 0x00014B6D)
#define SQL_NIVEL    RAM(u8, 0x00014B6C)
#define ESTADO_RX    RAM(u8, 0x00015367)   /* 0 e 1 sintoniza, 2 espera, 3 vigia, 4 recebendo (mensagem.c) */
#define TECLA_OK     2
#define TECLA_EXIT   5
#define TECLA_ESTRELA 9
#define TRACK_MAX    1500           /* +-15 kHz, em 10 Hz */
#define SNR_SINAL    97             /* v191: o 0x61 que conta como sinal no TRACK, 50% (24 = 0%, 170 = 100%) */
#define TRACK_VOLTA  5000           /* v191: ms sem sinal ate o TRACK voltar a frequencia da entrada */

/* As somas de uma janela de 250 ms. */
struct janela {
    s32 dbm, snr, desvio, audio, abaixo, acima, ruido, glitch;
    u32 tom;
    u16 n, ntom;
};

static unsigned tecla(void)
{
    unsigned k = remoto_tecla();

    COLUNAS(60);
    return k;
}

static void espera_soltar(void)
{
    while (tecla() != 255) {
        WDT();
        ESPERA_2MS(5);
    }
}

/* O audio da recepcao como o squelch de fabrica o abre (0x01E47E0A: o audio do chip e o amplificador pedido, k = 1) e
 * fecha (k = 0). */
static void alto_falante(unsigned k)
{
    AUDIO_DO_CHIP(k);
    PEDE_AMPLI(6 - k);
    AMPLI(k);
}

/* Campo a campo: um "= {0}" vira chamada ao memset, que nao existe aqui (-ffreestanding). */
static void zera(struct janela *j)
{
    j->dbm = j->snr = j->desvio = j->audio = j->abaixo = j->acima = j->ruido = j->glitch = 0;
    j->tom = 0;
    j->n = j->ntom = 0;
}

/* Uma rodada: cada registrador uma vez. O tom so conta com o squelch aberto (no chiado o 0x6E da ~1100 Hz). */
static void le(struct janela *j, unsigned afc, unsigned aberto)
{
    unsigned v = REG_R(0x6E), n = v >> 9 & 0x7F, r = v & 0x1FF;

    if (aberto && n && r) {
        j->tom += n * 25390625u / r / 1000u;
        j->ntom++;
    }
    j->dbm += (s32)(REG_R(0x67) & 0x1FF);
    j->snr += (s32)(REG_R(0x61) & 0xFF);
    if (afc)
        j->desvio += (s16)REG_R(0x6D);
    j->audio += (s32)(REG_R(0x6F) & 0x7F);
    v = REG_R(0x66);
    j->abaixo += (s32)(v >> 8 & 0xFF);
    j->acima += (s32)(v & 0xFF);
    j->ruido += (s32)(REG_R(0x65) & 0x7F);
    j->glitch += (s32)(REG_R(0x63) & 0xFF);
    j->n++;
}

/* A media da janela, na unidade da tela, e a janela zerada. */
static void fecha(struct janela *j, struct medidas *m, unsigned afc, unsigned aberto)
{
    s32 n = j->n, s = j->snr / n;

    m->dbm = (s16)((j->dbm / n - 320) / 2);
    m->snr = (s16)(s <= 24 ? 0 : s >= 170 ? 100 : (s - 24) * 100 / 146);
    m->desvio = afc && (aberto || s >= SNR_SINAL) ? (s16)(j->desvio / n * 615 / 100) : MEDIDA_NADA;
    m->tom = j->ntom * 2 > j->n ? (s16)(j->tom / j->ntom) : MEDIDA_NADA;
    m->audio = (s16)(j->audio / n);
    m->abaixo = (s16)(j->abaixo / n);
    m->acima = (s16)(j->acima / n);
    m->ruido = (s16)(j->ruido / n);
    m->glitch = (s16)(j->glitch / n);
    m->aberto = (u8)aberto;
    m->afc_ligado = (u8)afc;
    zera(j);
}

/* Sintoniza o chip em f (10 Hz, com a correcao do cristal), como o espectro de fabrica (0x01E4AF1E). */
static void sintoniza(u32 f)
{
    unsigned r30;

    REG_W(0x38, f & 0xFFFF);
    REG_W(0x39, f >> 16);
    r30 = REG_R(0x30);
    REG_W(0x30, 0);
    REG_W(0x30, r30);
}

/* O set do item SIGNAL INFO: a tela, ate o EXIT. */
void sinal_grava(void)
{
    struct medidas m;
    struct janela j;
    unsigned k, antes = 255, congelado = 0, aberto = 2, v, era_save = SAVE;
    unsigned afc = !(REG_R(0x73) >> 4 & 1);   /* o bit 4 desliga o AFC interno; a fabrica o deixa ligado */
    u32 t_le = TIQUE_MS, t_tela = TIQUE_MS, t_track = TIQUE_MS, t_sinal = TIQUE_MS;
    u32 base = REG_R(0x38) | REG_R(0x39) << 16;
    s32 corr = 0;                             /* o quanto o TRACK andou, em 10 Hz */
    unsigned track = 0;

    SAVE = 0;
    ACORDA();
    DESARMA_DW();
    espera_soltar();                          /* o OK que abriu */
    zera(&j);
    m.dbm = m.desvio = m.tom = MEDIDA_NADA;   /* a primeira tela, antes da primeira janela */
    m.snr = m.audio = m.abaixo = m.acima = m.ruido = m.glitch = 0;
    m.aberto = m.rastreio = 0;
    m.afc_ligado = (u8)afc;
    tela_sinal(&m, 0);
    for (;;) {
        WDT();
        k = tecla();
        if (k != antes && k == TECLA_EXIT)
            break;
        if (k != antes && k == TECLA_OK) {
            congelado ^= 1;
            tela_sinal(&m, congelado);
        }
        if (k != antes && k == TECLA_ESTRELA && afc) {
            track ^= 1;
            if (!track && corr) {              /* desligado: de volta a frequencia de antes */
                corr = 0;
                sintoniza(base);
            }
            t_track = t_sinal = TIQUE_MS;
        }
        antes = k;
        if (TIQUE_MS - t_le >= 25) {
            t_le = TIQUE_MS;
            v = !SQL_NIVEL || REG_R(0x0C) >> 1 & 1;
            if (v != aberto)
                alto_falante(aberto = v);
            le(&j, afc, aberto);
        }
        if (TIQUE_MS - t_tela >= 250 && j.n) {
            t_tela = TIQUE_MS;
            fecha(&j, &m, afc, aberto);
            m.rastreio = (u8)track;
            if (track && m.desvio == MEDIDA_NADA && corr && TIQUE_MS - t_sinal >= TRACK_VOLTA) {
                corr = 0;                       /* sem sinal: de volta a frequencia da entrada */
                sintoniza(base);
            }
            if (track && m.desvio != MEDIDA_NADA) {
                t_sinal = TIQUE_MS;
                if (TIQUE_MS - t_track >= 2000) {   /* meio passo a cada 2 s */
                    t_track = TIQUE_MS;
                    corr += m.desvio / 20;
                    corr = corr > TRACK_MAX ? TRACK_MAX : corr < -TRACK_MAX ? -TRACK_MAX : corr;
                    sintoniza(base + (u32)corr);
                }
                m.desvio = (s16)(m.desvio + corr * 10);   /* o total: o que andou + o que o AFC corrige */
            }
            if (!congelado)
                tela_sinal(&m, 0);
        }
        ESPERA_2MS(1);
    }
    /* como a saida da tela MESSAGES: com o SQL, o alto-falante fecha, e o radio sintoniza de novo (o OK de fabrica,
     * 0x01E49A86), para a recepcao passar outra vez pelo estado 4, que reabre o audio se houver portadora (v114) */
    if (SQL_NIVEL)
        alto_falante(0);
    ESTADO_RX = 0;
    TEMPO_MENU();
    espera_soltar();
    SAVE = era_save;
}

const char titulo_sinal[] = "SIGNAL";
const char *const sinal_opcoes[1] = {"OK TO OPEN"};

/* ---------- WATERFALL (v190): a cascata, na pasta TOOLS ----------
 * Uma varredura propria em volta da frequencia em que o chip esta (a do 0x38/0x39 na entrada): 80 pontos, no passo
 * escolhido (a seta para cima troca: 6,25, 12,5, 25, 50 e 100 kHz; 12,5 de entrada), cada um sintonizado direto como no
 * espectro de fabrica, 6 ms de espera e uma leitura do RSSI (0x67). Cada passada vira uma linha: as 64 ultimas ficam
 * no malloc de fabrica enquanto a tela esta aberta (5 KB), a mais nova em cima, com a cor pela forca (do azul do ruido
 * ao vermelho do sinal forte), e em cima delas o espectro da passada atual. O alto-falante fica mudo (a sintonia anda o
 * tempo todo); o OK congela a tela, o EXIT sai e o radio sintoniza de novo. Uma passada leva ~0,7 s: transmissao mais
 * curta que isso pode aparecer como um ponto, ou passar. */
FIRMWARE(ZALLOC, 0x01E1B43E);          void *ZALLOC(unsigned);
FIRMWARE(LIBERA, 0x01E1B43C);          void LIBERA(void *);
#define TECLA_CIMA   3
#define CASCATA_PONTOS 80u
#define CASCATA_LINHAS 64u
void tela_cascata(const u8 *atual, const u8 *linhas, u32 centro, unsigned passo, unsigned congelado);   /* telas.c */

struct cascata {
    u8 atual[CASCATA_PONTOS];              /* a passada em curso, em dBm + 160 */
    u8 linhas[CASCATA_LINHAS][CASCATA_PONTOS];
};

static const u16 CASCATA_PASSOS[5] = {625, 1250, 2500, 5000, 10000};   /* em 10 Hz */

void cascata_grava(void)
{
    struct cascata *c = ZALLOC(sizeof *c);
    unsigned k, antes = 255, congelado = 0, p = 1, i, j, v, sai = 0, era_save = SAVE;
    u32 base = REG_R(0x38) | REG_R(0x39) << 16;

    SAVE = 0;
    ACORDA();
    DESARMA_DW();
    alto_falante(0);
    espera_soltar();                          /* o OK que abriu */
    if (c) {
        tela_cascata(c->atual, &c->linhas[0][0], base, CASCATA_PASSOS[p], 0);
        while (!sai) {
            for (i = 0; i < CASCATA_PONTOS && !sai; i++) {
                WDT();
                k = tecla();
                if (k != antes) {
                    if (k == TECLA_EXIT) {
                        sai = 1;
                    } else if (k == TECLA_OK) {
                        congelado ^= 1;
                        tela_cascata(c->atual, &c->linhas[0][0], base, CASCATA_PASSOS[p], congelado);
                    } else if (k == TECLA_CIMA) {
                        p = (p + 1) % 5;      /* passo novo: o historico de outro passo nao vale */
                        for (j = 0; j < sizeof c->linhas; j++)
                            (&c->linhas[0][0])[j] = 0;
                        i = (unsigned)-1;     /* a passada recomeca do primeiro ponto */
                    }
                }
                antes = k;
                if (sai || i == (unsigned)-1)
                    continue;
                sintoniza(base + (u32)(((s32)i - (s32)(CASCATA_PONTOS / 2)) * CASCATA_PASSOS[p]));
                ESPERA_2MS(3);
                v = (REG_R(0x67) & 0x1FF) >> 1;   /* dBm + 160 */
                c->atual[i] = (u8)(v > 255 ? 255 : v);
            }
            if (sai)
                break;
            for (j = sizeof c->linhas - 1; j >= CASCATA_PONTOS; j--)   /* as linhas descem uma */
                (&c->linhas[0][0])[j] = (&c->linhas[0][0])[j - CASCATA_PONTOS];
            for (j = 0; j < CASCATA_PONTOS; j++)
                c->linhas[0][j] = c->atual[j];
            if (!congelado)
                tela_cascata(c->atual, &c->linhas[0][0], base, CASCATA_PASSOS[p], 0);
        }
        LIBERA(c);
    }
    if (!SQL_NIVEL)                           /* com o SQL em OFF, aberto de novo, como a fabrica o deixa */
        alto_falante(1);
    ESTADO_RX = 0;                            /* e sintoniza de novo (o OK de fabrica, 0x01E49A86) */
    TEMPO_MENU();
    espera_soltar();
    SAVE = era_save;
}

const char titulo_cascata[] = "WATERFALL";
const char *const cascata_opcoes[1] = {"OK TO OPEN"};

/* ---------- TOOLS > SPECTRUM (v194) ----------
 * O espectro de fabrica (o modo de tela 20) so abre pela tecla lateral programada como SPECTRUM. O leitor das teclas,
 * no laco do sinal (0x01E46478..0x01E464E2), troca a funcao do PF2, do PF2 LONG ou do PF3 (b[0x14BD7..0x14BD9]) pela
 * tabela de 0x01E5FDC5 (RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3, SPECTRUM 36; o PTTB tem caminho
 * proprio) e poe o evento {0, codigo} na fila (0x01E43E84: a fila de 32 de 0x01E43DE4, op 1 no fim). Na tela principal
 * a interface leva o codigo a acao de mesmo numero (0x01E4B946, modo 0 -> 0x01E4BE1C, o tbh), e a 36 e a entrada do
 * espectro (0x01E4CF78), que volta pela cauda comum (0x01E4C662) ao laco: nada nesse caminho le o primeiro byte. A
 * entrada e um caso do tratador das teclas e usa os registradores dele: nao se chama de fora. E o set do item roda
 * dentro do motor do menu, entao ele so pede: a leitura das teclas (gancho_teclas, mensagem.c) espera um ciclo parado
 * (o motor termina o OK), injeta o EXIT (5 leituras apertado, 11 solto, como o OK da volta da tela MESSAGES) ate o modo
 * de tela sair do menu e, na tela principal, poe o evento 36. Uma tecla de verdade, o PTT ou 6 EXIT sem fechar desistem;
 * o bipe das teclas fica calado ate o fim. O estado e o bit 5 do 0x9046 (b[0x14BF2], o da tela MESSAGES: os bits 0 a 4
 * sao dela e o 7 e do amplificador, rx_portadora) e a conta e a mesma da volta (0x9043, b[0x14BEF]). */
FIRMWARE(POSTA_EVENTO, 0x01E43E84);    void POSTA_EVENTO(u8 *);
#define TELA_APRS    RAM(u8, 0x00014BF2)
#define INJETA       RAM(u8, 0x00014BEF)
#define BEEP_PROMPT  RAM(u8, 0x00014B72)
#define MODO_TELA    RAM(u8, 0x0001533D)
#define PTT_SOLTO()  (RAM(u32, 0x001E5004) & 0x1000)
#define ESPECTRO_PEDIDO  32u
#define EVENTO_ESPECTRO  36u

const char titulo_espectro[] = "SPECTRUM";
const char *const espectro_opcoes[1] = {"OK TO OPEN"};

void espectro_pede(void)
{
    espera_soltar();                          /* o OK que abriu: a injecao comeca com as teclas soltas */
    INJETA = (u8)(BEEP_PROMPT << 7);          /* as leituras, e o bipe das teclas calado ate o fim */
    BEEP_PROMPT = 0;
    TELA_APRS |= ESPECTRO_PEDIDO;
}

static void espectro_fim(void)
{
    BEEP_PROMPT = INJETA >> 7;
    INJETA = 0;
    TELA_APRS &= (u8)~ESPECTRO_PEDIDO;
}

/* Na leitura das teclas, com o pedido: a tecla que o firmware ve. */
unsigned espectro_injeta(unsigned k)
{
    unsigned j = INJETA & 0x7F;
    u8 ev[2] = {0, EVENTO_ESPECTRO};

    if (k != 255 || !PTT_SOLTO() || j >= 7 * 16) {
        espectro_fim();
        return k;
    }
    if (MODO_TELA != 1) {                     /* o menu fechou: na tela principal, o evento da tecla SPECTRUM */
        if (MODO_TELA == 0)
            POSTA_EVENTO(ev);
        espectro_fim();
        return 255;
    }
    INJETA = (u8)(INJETA + 1);
    return j >= 16 && (j & 15) < 5 ? TECLA_EXIT : 255;   /* o primeiro ciclo parado */
}
