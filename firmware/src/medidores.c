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
 * 5 s, o TRACK volta a frequencia da entrada e espera o proximo, de qualquer lado. Desde a v195 ele so sintoniza quando
 * a correcao muda, e da um passo de 5 kHz pelo vizinho quando o AFC nao enxerga o sinal (rastreio_passo).
 *
 * O AFC so volta a zero quando o receptor sintoniza de novo (o 0x30 desligado e religado). Sem isso ele vai somando: o
 * dono deixou a tela numa repetidora, sem o TRACK, e o OFFSET subiu sem parar (+8954 Hz na foto), e com o TRACK ligado,
 * que sintoniza, baixou e assentou. Desde a v196 a tela sintoniza na entrada, a cada 5 s sem sinal (com o squelch
 * fechado o alto-falante esta mudo e nao estala) e na hora em que o AFC passa do que alcanca (AFC_TETO).
 *
 * Desde a v197 o S e o da tela principal e do THRESHOLD (o RSSI acima do primeiro degrau de fabrica da faixa, que fica no
 * chiado): a escala da IARU (S9 = -93 dBm) punha o chiado em S7 ou S8 aqui e em S2 la, porque este RSSI le o chiado em
 * -115 a -100 dBm (a foto do dono: -101 dBm, S7 aqui). E o # e o SET SQL (sql_pela_tela): o THRESHOLD, o SNR LEVEL e o
 * VOICE LEVEL um degrau abaixo do que a tela mostra (com o HOLD, o que ficou congelado); por 2 s a barra mostra o que
 * gravou.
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
#include "rapido.h"

#ifdef TESTE_PC                            /* tests/teste_cascata.py: a RAM e as rotinas de fabrica imitadas */
extern u8 memoria[];
#define RAM(tipo, endereco)       (*(volatile tipo *)(memoria + (endereco)))
#define FIRMWARE(nome, endereco)
#else
#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)
#endif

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
FIRMWARE(COPIA_MEM, 0x021127A8);       void COPIA_MEM(void *, const void *, unsigned);   /* o memcpy da ROM (bancos.c) */
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
unsigned ptt_fecha(void);              /* remoto.c: o PTT apertado, que fecha a tela (v213) */
void tela_sinal(const struct medidas *m, unsigned congelado);   /* telas.c */
void sql_niveis(unsigned snr, unsigned voz);                     /* ajustes.c: o SNR LEVEL e o VOICE LEVEL (1 a 10) */
#define TIQUE_MS     RAM(u32, 0x00014810)
#define SAVE         RAM(u8, 0x00014B6D)
#define SQL_NIVEL    RAM(u8, 0x00014B6C)
#define LIMIAR       RAM(u8, 0x00014BCE)   /* o THRESHOLD: 0xD0 + o S - 1 (bancos.c, limiar_grava) */
#define ESTADO_RX    RAM(u8, 0x00015367)   /* 0 e 1 sintoniza, 2 espera, 3 vigia, 4 recebendo (mensagem.c) */
/* O primeiro degrau de fabrica da faixa sintonizada, no 0x67: o S1 do medidor (bancos.c, segmentos_rssi) */
#define FAIXA_MEDIDOR RAM(u8, 0x00015E42)
#define S1_DA_FAIXA() (((const volatile u8 *)0x01E5EB8C)[(FAIXA_MEDIDOR < 5 ? FAIXA_MEDIDOR : 0) * 4 + 3])
#define TECLA_OK     2
#define TECLA_EXIT   5
#define TECLA_ESTRELA 9
#define TECLA_CERQUILHA 17
#define TRACK_MAX    1500           /* +-15 kHz, em 10 Hz */
#define SNR_SINAL    97             /* v191: o 0x61 que conta como sinal no TRACK, 50% (24 = 0%, 170 = 100%) */
#define TRACK_VOLTA  5000           /* v191: ms sem sinal ate o TRACK voltar a frequencia da entrada (v196: e o AFC a zero) */
#define AFC_TETO     12500          /* v196: Hz; alem disso o AFC nao alcanca (secao 53): ele se perdeu */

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
    m->sobre_s1 = (s16)(j->dbm / n - S1_DA_FAIXA());   /* v197: o S da tela principal */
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

/* O quanto o TRACK anda numa volta de 2 s, em 10 Hz (v195).
 * - Metade do que o AFC interno corrige; abaixo de 150 Hz, nada: o AFC cuida do resto, e cada sintonia nova desliga e
 *   religa o receptor, um estalo no alto-falante e um TONE falso (a v190 sintonizava a cada 2 s, mesmo sem mudar).
 * - O AFC so enxerga ate ~12,5 kHz (secao 53), e na borda um lado cai fora: com o transmissor 12,5 kHz abaixo, a foto do
 *   dono deu OFFSET -10 Hz com a SNR em 75%, o GLITCH em 156 e o DN em ambar (o UP perto de 30). Com sinal pela SNR,
 *   glitches (o canal limpo da 0), o AFC quase parado e um vizinho ocupado (55 ou mais, o ambar da tela) bem acima do
 *   outro, o TRACK da 5 kHz para o lado dele: a 7,5 kHz o AFC ja le, e o meio passo assume. */
#define TRACK_MINIMO 150                    /* Hz */
#define TRACK_BORDA  500                    /* Hz: abaixo disso, o AFC "parado" */
#define TRACK_SALTO  500                    /* 5 kHz, em 10 Hz */
#define VIZINHO_OCUPADO 55
#define VIZINHO_FOLGA   20

static s32 rastreio_passo(const struct medidas *m)
{
    s32 maior = m->abaixo > m->acima ? m->abaixo : m->acima, menor = m->abaixo > m->acima ? m->acima : m->abaixo;

    if (m->glitch >= 20 && m->desvio < TRACK_BORDA && m->desvio > -TRACK_BORDA && maior >= VIZINHO_OCUPADO &&
        maior >= menor + VIZINHO_FOLGA)
        return m->abaixo > m->acima ? -TRACK_SALTO : TRACK_SALTO;
    if (m->desvio < TRACK_MINIMO && m->desvio > -TRACK_MINIMO)
        return 0;
    return m->desvio / 20;
}

/* O SET SQL (a tecla #, v197): o THRESHOLD, o SNR LEVEL e o VOICE LEVEL um degrau abaixo do que a tela mostra, para o
 * sinal medido passar com folga (a tela mostra a media de 250 ms, e o squelch le cada momento): o S de 6 dB abaixo, e
 * a SNR e o AUDIO 5 abaixo, no numero da lista logo abaixo (AUDIO 51 da 45). O THRESHOLD vai para a RAM dos ajustes,
 * que o menu grava ao fechar, como o set dele (limiar_grava); os dois niveis, para o registro (ajustes.c). */
static unsigned nivel_abaixo(int v)
{
    v = (v - 5) / 5 - 4;                      /* 25 a 70 nas posicoes 1 a 10 */
    return v < 1 ? 1 : v > 10 ? 10 : (unsigned)v;
}

static void sql_pela_tela(struct medidas *v)
{
    v->sql_s = (u8)S_DE(v->sobre_s1 - 12);
    v->sql_snr = (u8)nivel_abaixo(v->snr);
    v->sql_voz = (u8)nivel_abaixo(v->audio);
    LIMIAR = (u8)(0xD0 + v->sql_s - 1);
    sql_niveis(v->sql_snr, v->sql_voz);
}

/* O set do item SIGNAL INFO: a tela, ate o EXIT ou o PTT. */
void sinal_grava(void)
{
    struct medidas m, vista;                  /* vista: o que a tela mostra (o HOLD a congela, o SET SQL a le) */
    struct janela j;
    unsigned k, antes = 255, congelado = 0, aberto = 2, v, era_save = SAVE;
    unsigned afc = !(REG_R(0x73) >> 4 & 1);   /* o bit 4 desliga o AFC interno; a fabrica o deixa ligado */
    u32 t_le = TIQUE_MS, t_tela = TIQUE_MS, t_track = TIQUE_MS, t_sinal = TIQUE_MS, t_set = 0;
    u32 base = REG_R(0x38) | REG_R(0x39) << 16;
    s32 corr = 0, novo;                       /* o quanto o TRACK andou, em 10 Hz */
    unsigned track = 0;

    SAVE = 0;
    ACORDA();
    DESARMA_DW();
    sintoniza(base);                          /* v196: o AFC a zero, como estiver o da escuta */
    espera_soltar();                          /* o OK que abriu */
    zera(&j);
    m.dbm = m.desvio = m.tom = MEDIDA_NADA;   /* a primeira tela, antes da primeira janela */
    m.snr = m.audio = m.abaixo = m.acima = m.ruido = m.glitch = m.sobre_s1 = 0;
    m.aberto = m.rastreio = 0;
    m.afc_ligado = (u8)afc;
    COPIA_MEM(&vista, &m, MEDIDAS_TAM);
    vista.sql_s = 0;
    tela_sinal(&vista, 0);
    for (;;) {
        WDT();
        k = tecla();
        if ((k != antes && k == TECLA_EXIT) || ptt_fecha())
            break;
        if (k != antes && k == TECLA_OK) {
            congelado ^= 1;
            if (!congelado)
                COPIA_MEM(&vista, &m, MEDIDAS_TAM);
            tela_sinal(&vista, congelado);
        }
        if (k != antes && k == TECLA_CERQUILHA && vista.dbm != MEDIDA_NADA) {
            sql_pela_tela(&vista);
            t_set = TIQUE_MS;
            tela_sinal(&vista, congelado);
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
            if (m.desvio != MEDIDA_NADA && (m.desvio > AFC_TETO || m.desvio < -AFC_TETO)) {
                m.desvio = MEDIDA_NADA;         /* v196: o AFC se perdeu: recomeca de zero, onde o TRACK esta */
                sintoniza(base + (u32)corr);
            } else if (afc && m.desvio == MEDIDA_NADA && TIQUE_MS - t_sinal >= TRACK_VOLTA) {
                t_sinal = TIQUE_MS;             /* sem sinal, a cada 5 s: a frequencia da entrada e o AFC a zero */
                corr = 0;
                sintoniza(base);
            }
            if (m.desvio != MEDIDA_NADA)
                t_sinal = TIQUE_MS;
            if (track && m.desvio != MEDIDA_NADA) {
                if (TIQUE_MS - t_track >= 2000) {   /* meio passo a cada 2 s */
                    t_track = TIQUE_MS;
                    novo = corr + rastreio_passo(&m);
                    novo = novo > TRACK_MAX ? TRACK_MAX : novo < -TRACK_MAX ? -TRACK_MAX : novo;
                    if (novo != corr) {             /* v195: a sintonia so quando muda (cada uma estala) */
                        corr = novo;
                        sintoniza(base + (u32)corr);
                    }
                }
                m.desvio = (s16)(m.desvio + corr * 10);   /* o total: o que andou + o que o AFC corrige */
            }
            if (vista.sql_s && TIQUE_MS - t_set >= 2000) {   /* o aviso do SET SQL fica 2 s */
                vista.sql_s = 0;
                if (congelado)
                    tela_sinal(&vista, 1);
            }
            if (!congelado) {
                COPIA_MEM(&vista, &m, MEDIDAS_TAM);
                tela_sinal(&vista, 0);
            }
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

/* ---------- a medida do espectro (v195) ----------
 * No lugar da leitura do RSSI na medida do espectro de fabrica (0x01E4ACFC: a chamada em 0x01E4AD00, que a varredura
 * e o ponto parado usam, 0x01E4AF6E e 0x01E4AED8) e na WATERFALL. Com uma portadora forte, a primeira leitura sai bem
 * abaixo do que o mesmo ponto da depois de parado ali (na foto do dono, -58 dBm varrendo e -19 parado, e a barra
 * subindo com o espectro parado no ponto): o receptor ainda assenta, e o espectro de fabrica le uma vez so. Acima do
 * chiado, a leitura se repete a cada 2 ms enquanto sobe (1 dB ou mais), ate ~40 ms, e vale a maior; no chiado, uma
 * leitura so, e a varredura segue na mesma velocidade. */
#define RSSI_CHIADO  100u                   /* o 0x67 de -110 dBm (dBm = valor / 2 - 160) */

unsigned espectro_rssi(unsigned reg)
{
    unsigned v = REG_R(reg) & 0x1FF, maior = v, n, parado = 0;

    if (v < RSSI_CHIADO)
        return v;
    for (n = 0; n < 20 && parado < 2; n++) {
        ESPERA_2MS(1);
        v = REG_R(reg) & 0x1FF;
        if (v >= maior + 2) {
            maior = v;
            parado = 0;
        } else {
            parado++;
        }
    }
    return maior;
}

/* ---------- WATERFALL (v190; a tela e as teclas da v195): a cascata, na pasta TOOLS ----------
 * Uma varredura propria em volta da frequencia em que o chip esta (a do 0x38/0x39 na entrada, ou a digitada): 80
 * pontos, no passo escolhido (o OK troca, pelos 6 do espectro: 6,25, 8,33, 10, 12,5, 20 e 25 kHz), cada um sintonizado
 * direto como no espectro de fabrica, a espera e o RSSI (0x67) pelo espectro_rssi. Cada passada vira uma linha de 2 px:
 * as 29 ultimas ficam no malloc de fabrica enquanto a tela esta aberta (2,4 KB), a mais nova em cima, com a cor pela
 * forca (do azul do ruido ao vermelho do sinal forte), e em cima delas o espectro da passada atual. Como no espectro, o *
 * troca AM e FM (a rotina de fabrica 0x01E440C4: 1 e AM; ela so grava os registradores quando o modo muda) e os numeros
 * digitam o centro (6 digitos, em kHz); o # congela a tela, o EXIT apaga o ultimo digito ou sai, e o PTT sai. Na saida o radio
 * sintoniza de novo, e o passo e o AM ficam no registro dos ajustes para a proxima vez (ajustes.c). O alto-falante fica
 * mudo (a sintonia anda o tempo todo). Transmissao mais curta que uma passada pode aparecer como um ponto, ou passar.
 *
 * A velocidade (v208; ate a v207 a tela so mudava no fim da passada, e levava perto de 1 min para encher):
 * - a espera do ponto e ESPERA_2MS(2), 4 ms no relogio que anda de 2 em 2: de 2 a 4 ms de verdade (era (3), de 4 a 6);
 * - so vai ao chip o que muda: o 0x30 se le uma vez, na entrada (o MODO_AM so grava o 0x31, o 0x42, o 0x2A e o 0x2B), e
 *   o 0x39, a metade alta da frequencia, so se grava quando muda: 4 acessos por ponto, e nao 6;
 * - o espectro anda durante a passada, 8 pontos por vez, num pedaco de 16 x 20 px; no fim dela so a cascata se desenha,
 *   e a tela inteira, so quando uma tecla muda alguma coisa. */
#define CASCATA_VIVO 8u
FIRMWARE(ZALLOC, 0x01E1B43E);          void *ZALLOC(unsigned);
FIRMWARE(LIBERA, 0x01E1B43C);          void LIBERA(void *);
FIRMWARE(MODO_AM, 0x01E440C4);         void MODO_AM(unsigned);
unsigned cascata_le(void);                       /* ajustes.c: o passo (0 a 5) e, no bit 3, o AM */
void cascata_guarda(unsigned passo, unsigned am);
#define CASCATA_DIGITOS 6u

struct cascata {
    u8 atual[CASCATA_PONTOS];              /* a passada em curso, em dBm + 160 */
    u8 linhas[CASCATA_LINHAS][CASCATA_PONTOS];
};

static const u16 CASCATA_PASSOS[6] = {625, 833, 1000, 1250, 2000, 2500};   /* em 10 Hz, os do espectro */

/* O digito de uma tecla crua (remoto.c: 6 a 8 o 1 a 3, 10 a 12 o 4 a 6, 14 a 16 o 7 a 9, 13 o 0), ou -1. */
static int digito(unsigned k)
{
    if (k == 13)
        return 0;
    if (k < 6 || k > 16 || k == TECLA_ESTRELA)
        return -1;
    return (int)(k - (k < 9 ? 5u : k < 13 ? 6u : 7u));
}

void cascata_grava(void)
{
    struct cascata *c = ZALLOC(sizeof *c);
    unsigned k, antes = 255, congelado = 0, ajuste = cascata_le(), p = ajuste & 7, am = ajuste >> 3 & 1, i, j, v;
    unsigned n = 0, limpa, sai = 0, era_save = SAVE;
    int d;
    char dig[CASCATA_DIGITOS + 1];
    u32 base = REG_R(0x38) | REG_R(0x39) << 16, f, alto = ~0u, r30 = REG_R(0x30);

    dig[0] = 0;
    SAVE = 0;
    ACORDA();
    DESARMA_DW();
    alto_falante(0);
    espera_soltar();                          /* o OK que abriu */
    MODO_AM(am);
    if (c) {
        tela_cascata(c->atual, &c->linhas[0][0], base, CASCATA_PASSOS[p], 0, am, dig);
        while (!sai) {
            for (i = 0; i < CASCATA_PONTOS && !sai; i++) {
                WDT();
                k = tecla();
                limpa = 0;
                sai = ptt_fecha();
                if (k != antes && k != 255) {
                    d = digito(k);
                    if (k == TECLA_EXIT) {
                        if (n)
                            dig[--n] = 0;
                        else
                            sai = 1;
                    } else if (k == TECLA_CERQUILHA) {
                        congelado ^= 1;
                    } else if (k == TECLA_ESTRELA) {
                        am ^= 1;
                        MODO_AM(am);
                    } else if (k == TECLA_OK) {
                        p = (p + 1) % 6;      /* passo novo: o historico de outro passo nao vale */
                        limpa = 1;
                    } else if (d >= 0) {
                        dig[n++] = (char)('0' + d);
                        dig[n] = 0;
                        if (n == CASCATA_DIGITOS) {   /* o centro novo, em kHz, de 18 MHz para cima */
                            for (f = 0, j = 0; j < n; j++)
                                f = f * 10 + (u32)(dig[j] - '0');
                            dig[n = 0] = 0;
                            if (f >= 18000) {
                                base = f * 100;
                                limpa = 1;
                            }
                        }
                    }
                    if (limpa) {
                        for (j = 0; j < sizeof c->linhas; j++)
                            (&c->linhas[0][0])[j] = 0;
                        for (j = 0; j < CASCATA_PONTOS; j++)
                            c->atual[j] = 0;
                    }
                    if (!sai)
                        tela_cascata(c->atual, &c->linhas[0][0], base, CASCATA_PASSOS[p], congelado, am, dig);
                }
                antes = k;
                if (sai)
                    continue;
                if (limpa) {
                    i = (unsigned)-1;         /* a passada recomeca do primeiro ponto */
                    continue;
                }
                f = base + (u32)(((s32)i - (s32)(CASCATA_PONTOS / 2)) * CASCATA_PASSOS[p]);
                REG_W(0x38, f & 0xFFFF);      /* como o sintoniza(), so com o que muda */
                if (f >> 16 != alto) {
                    alto = f >> 16;
                    REG_W(0x39, alto);
                }
                REG_W(0x30, 0);
                REG_W(0x30, r30);
                ESPERA_2MS(2);
                v = espectro_rssi(0x67) >> 1;   /* dBm + 160 */
                c->atual[i] = (u8)(v > 255 ? 255 : v);
                if (!congelado && i % CASCATA_VIVO == CASCATA_VIVO - 1)
                    tela_cascata_pontos(c->atual, i + 1 - CASCATA_VIVO, i + 1);
            }
            if (sai)
                break;
            for (j = sizeof c->linhas - 1; j >= CASCATA_PONTOS; j--)   /* as linhas descem uma */
                (&c->linhas[0][0])[j] = (&c->linhas[0][0])[j - CASCATA_PONTOS];
            for (j = 0; j < CASCATA_PONTOS; j++)
                c->linhas[0][j] = c->atual[j];
            if (!congelado)
                tela_cascata_linhas(&c->linhas[0][0]);
        }
        LIBERA(c);
    }
    cascata_guarda(p, am);                    /* so grava se mudou */
    MODO_AM(0);                               /* o FM; a sintonia de novo poe o AM onde o canal pede (0x01E47B74) */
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
#define RAPIDO_ESTADO   RAM(u8, 0x0000D4BF)          /* rapido.c */
#define R_DESTINO       31u
#define MENU_TABELA     RAM(u32, 0x00014BF4)
extern const unsigned char menu_tabela[];
/* v199: o RADIO, o NOAA e a FLASHLIGHT da TOOLS, que so as laterais abriam, pelo mesmo caminho. O bit 5 do 0x9046 e o
 * pedido, e o que fazer e o destino do QUICK ACCESS (o b[0xD4BF], rapido.h), que o set poe com o item: na tela principal,
 * o evento da tecla lateral (a tabela de 0x01E5FDC5, secao 57) ou, na FLASHLIGHT, a lanterna do PF3 LONG
 * (lanterna_acende, mensagem.c). Ela acende so depois de o menu fechar, porque usa bytes dos ajustes, que o OK do item
 * (salva_menu) e o fechar do menu gravam; e o bipe das teclas volta antes do EXIT que fecha o menu, pelo mesmo motivo
 * (ate a v198 o SPECTRUM deixava o BEEP PROMPT gravado em 0 ate a gravacao seguinte). Pedido pelo QUICK ACCESS, o EXIT
 * injetado vai aos grupos, e nao a lista de novo (b_menu_sai, tela.c): o destino substitui o estado inteiro.
 * v200: com o pedido, nada vai ao LCD (remoto_envia, remoto.c): o menu fica parado ate a tela da funcao, sem passar
 * pelos grupos e pela tela principal; e o QUICK ACCESS pede direto da tela principal, sem abrir o menu. */
#define ESPECTRO_PEDIDO  32u
static const u8 evento_ferr[RAPIDO_TELAS] = {[FERR_NOAA - FERR_LANTERNA] = 12, [FERR_RADIO - FERR_LANTERNA] = 7,
                                             [FERR_ESPECTRO - FERR_LANTERNA] = 36};

const char titulo_espectro[] = "SPECTRUM";
const char titulo_ferr_radio[] = "RADIO";
const char titulo_ferr_noaa[] = "NOAA";
const char titulo_lanterna[] = "FLASHLIGHT";
const char *const lanterna_opcoes[1] = {"OK TO TURN ON"};
const char *const espectro_opcoes[1] = {"OK TO OPEN"};

static void pede(unsigned item)
{
    espera_soltar();                          /* o OK que abriu: a injecao comeca com as teclas soltas */
    INJETA = (u8)(BEEP_PROMPT << 7);          /* as leituras, e o bipe das teclas calado ate o fim */
    BEEP_PROMPT = 0;
    RAPIDO_ESTADO = (u8)item;
    TELA_APRS |= ESPECTRO_PEDIDO;
}

/* v200: o QUICK ACCESS (rapido.c) pede direto, sem abrir o menu, o item da TOOLS que age pelo pedido; 0 nos outros. */
unsigned ferr_pede(unsigned v)
{
    unsigned f = v - FERR_LANTERNA;

    if (f >= RAPIDO_TELAS || (f && !evento_ferr[f]))
        return 0;
    pede(v);
    return 1;
}

void espectro_pede(void) { pede(FERR_ESPECTRO); }
void radio_pede(void) { pede(FERR_RADIO); }
void noaa_pede(void) { pede(FERR_NOAA); }
void lanterna_pede(void) { pede(FERR_LANTERNA); }

static void espectro_fim(void)
{
    BEEP_PROMPT = INJETA >> 7;
    INJETA = 0;
    TELA_APRS &= (u8)~ESPECTRO_PEDIDO;
}

void lanterna_acende(void);
FIRMWARE(TELA_TODA, 0x01E44812);    void TELA_TODA(void);
/* Na leitura das teclas, com o pedido: a tecla que o firmware ve. */
unsigned espectro_injeta(unsigned k)
{
    unsigned j = INJETA & 0x7F, f = (RAPIDO_ESTADO & R_DESTINO) - FERR_LANTERNA;
    u8 ev[2] = {0, f < RAPIDO_TELAS ? evento_ferr[f] : 0};

    if (k != 255 || !PTT_SOLTO() || j >= 7 * 16) {
        espectro_fim();
        if (MODO_TELA == 0)
            TELA_TODA();                      /* desistiu com a tela parada: a principal inteira (no menu, a tecla) */
        return k;
    }
    if (MODO_TELA != 1) {                     /* o menu fechou: na tela principal, o evento da tecla lateral */
        espectro_fim();
        if (MODO_TELA == 0 && ev[1])
            POSTA_EVENTO(ev);                 /* a acao desenha a tela dela inteira (o NOAA no modo 11, a 0x01E4CABC) */
        else if (MODO_TELA == 0 && f == 0)
            lanterna_acende();
        else if (MODO_TELA == 0)
            TELA_TODA();
        return 255;
    }
    INJETA = (u8)(INJETA + 1);
    if (j < 16 || (j & 15) >= 5)
        return 255;                           /* o primeiro ciclo, parado, e o EXIT solto */
    if (MENU_TABELA == (u32)menu_tabela)
        BEEP_PROMPT = INJETA >> 7;            /* nos grupos o EXIT fecha o menu, que grava os ajustes */
    return TECLA_EXIT;
}
