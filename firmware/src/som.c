/* O ROGER em som (v192): ate 3 s de um MP3 ou WAV do dono, no fim da TX, nos slots SOUND 1 a 3 do item ROGER.
 *
 * O radio nao decodifica MP3: o decodificador de fabrica da JieLi virou o .livre (secao 29). Quem abre o MP3 ou o WAV e
 * o Tempra Link, no PC ou no celular, que corta em 3 s, converte para 8 kHz e 8 bits e acerta o volume, e grava pelo cabo
 * num slot do chip de dados: 6 setores cada (24 KB), em 0xDF000, 0xE5000 e 0xEB000, livres no mapa da secao 3. O
 * comeco do slot e o cabecalho (struct som), e as amostras vem logo depois.
 *
 * O som vai ao ar pelo caminho do APRS, que ja funciona no ar (secao 24): no fim da TX, antes do fim de fabrica, o ADC do
 * microfone do BK4819 fica ligado (o bit 2 do 0x30, que a passagem ao passo 3 desliga) e o gancho do microfone poe as
 * amostras do som no lugar das do microfone, direto no DAC, a 16 kHz (cada amostra de 8 kHz vira duas, a media com a
 * anterior e ela). O scramble e o subtom ficam como na voz: o som passa por eles como passaria a fala. O laco daqui le o
 * chip aos pedacos para um anel na memoria de video (a interface nao roda enquanto o conteudo toca, como no APRS), e a
 * interrupcao do microfone o esvazia. O PTT apertado de novo corta o som.
 *
 * O slot so toca se o cabecalho confere: a marca, o tamanho e a soma de todas as amostras, numa primeira passada. O que
 * nao confere (o slot apagado, ou com sobra de outra coisa) nao vai ao ar, e o fim de fabrica segue sem roger. */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef short s16;

#define SOM_DAC      'S'                                 /* o ESTADO_MSG enquanto o som toca (o gancho_mic o le) */

#define ROGER_SOM1   8u                                  /* os valores do ROGER: SOUND 1, 2 e 3 (bancos.c) */
#define SOM_SLOT(k)  (0x000DF000u + (k) * 0x6000u)
#define SOM_MARCA    0x31444E53u                         /* "SND1" */
#define SOM_MAX      24000u                              /* 3 s a 8 kHz */
#define SOM_DADOS    16u                                 /* as amostras comecam depois do cabecalho */

/* O cabecalho, 16 B: a marca, quantas amostras, a soma (0x1234 mais todos os bytes das amostras, em 16 bits) e um nome
 * curto para o Tempra Link mostrar o que esta no slot. */
struct som {
    u16 marca[2];
    u16 n, soma;
    char nome[8];
};

/* O estado na memoria de video (0x10190), como o AFSK do APRS: o anel e as duas pontas. */
#define ANEL         2048u
struct tocador {
    u16 le, escreve;                                     /* le: a interrupcao; escreve: o laco */
    u16 resta;                                           /* amostras que ainda nao foram para o anel */
    u8 anterior, acabou;
    u8 anel[ANEL];
    u8 pedaco[256];                                      /* o que se le do chip: fora da pilha do laco do sinal */
};
#ifdef TESTE_PC
#include "teste_som.h"                               /* tests/: o chip, o PTT e a interrupcao no PC */
#else
#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

FIRMWARE(REG_R, 0x01E407C0);           unsigned REG_R(unsigned);
FIRMWARE(REG_W, 0x01E39D82);           void REG_W(unsigned, unsigned);
FIRMWARE(LE_FLASH, 0x01E390AC);        void LE_FLASH(u32, void *, u32);
FIRMWARE(WDT, 0x01E37E76);             void WDT(void);
FIRMWARE(ESPERA_2MS, 0x01E36286);      void ESPERA_2MS(unsigned);
#define TIQUE_MS     RAM(u32, 0x00014810)
#define ROGER        RAM(u8, 0x00014B83)
#define ESTADO_MSG   RAM(u8, 0x00014BF0)
#define PTT_SOLTO()  (RAM(u32, 0x001E5004) & 0x1000)    /* PA12; 0 = apertado (mensagem.c) */
#define TOCA         ((volatile struct tocador *)0x00010190)
#endif

/* O slot k confere? Devolve o numero de amostras, ou 0. */
static unsigned som_confere(unsigned k)
{
    struct som c;
    volatile u8 *b = TOCA->pedaco;
    unsigned i, n, lido, soma = 0x1234u;

    LE_FLASH(SOM_SLOT(k), &c, sizeof c);
    if (c.marca[0] != (u16)SOM_MARCA || c.marca[1] != (u16)(SOM_MARCA >> 16) || c.n == 0 || c.n > SOM_MAX)
        return 0;
    for (lido = 0; lido < c.n; lido += n) {
        n = c.n - lido < 256u ? c.n - lido : 256u;
        LE_FLASH(SOM_SLOT(k) + SOM_DADOS + lido, (void *)b, n);
        for (i = 0; i < n; i++)
            soma += b[i];
        WDT();
    }
    return (u16)soma == c.soma ? c.n : 0;
}

/* Do gancho do microfone (mensagem.c), com o som tocando: n amostras de 16 kHz. O anel vazio da silencio. */
void som_bloco(short *b, unsigned n)
{
    volatile struct tocador *t = TOCA;
    unsigned i, x;

    for (i = 0; i + 1 < n; i += 2) {
        if (t->le != t->escreve) {
            x = t->anel[t->le];
            t->le = (u16)((t->le + 1) & (ANEL - 1));
        } else {
            x = 128;                                     /* o meio: silencio */
            if (!t->resta)
                t->acabou = 1;
        }
        b[i] = (short)((((int)t->anterior + (int)x) - 256) << 5);   /* a media com a anterior: +-8128, o nivel do AFSK */
        b[i + 1] = (short)(((int)x - 128) << 6);
        t->anterior = (u8)x;
    }
    if (i < n)
        b[i] = 0;
}

/* No fim de uma TX de voz, antes do fim de fabrica (gancho_fim_tx, mensagem.c): com o ROGER num SOUND, toca o slot e
 * devolve 1, e o gancho chama o fim de fabrica com o roger zerado; com o ROGER em outra coisa, devolve 0. O fim de
 * fabrica fica no gancho, e nao aqui dentro: a pilha do laco do sinal nao passa da de fabrica. */
unsigned roger_som(void)
{
    volatile struct tocador *t = TOCA;
    unsigned k = ROGER - ROGER_SOM1, n, s30;
    u32 pos, t0;

    if (k > 2u)
        return 0;
    n = som_confere(k);
    if (n) {
        t->le = t->escreve = 0;
        t->resta = (u16)n;
        t->anterior = 128;
        t->acabou = 0;
        pos = SOM_SLOT(k) + SOM_DADOS;
        s30 = REG_R(0x30);
        REG_W(0x30, s30 | 4u);                           /* o ADC do microfone do chip, como no APRS (v88) */
        ESTADO_MSG = SOM_DAC;
        t0 = TIQUE_MS;
        /* o anel cheio aos pedacos de 256; acaba quando a interrupcao esvaziou tudo, com o PTT de novo, ou no prazo
         * (se os blocos do microfone nao vierem, a TX nao trava) */
        while (!t->acabou && PTT_SOLTO() && TIQUE_MS - t0 < 4000u) {
            unsigned livre = (t->le - t->escreve - 1u) & (ANEL - 1), m = t->resta < 256u ? t->resta : 256u, i;

            if (m && livre >= m) {
                LE_FLASH(pos, (void *)t->pedaco, m);
                for (i = 0; i < m; i++) {
                    t->anel[t->escreve] = t->pedaco[i];
                    t->escreve = (u16)((t->escreve + 1) & (ANEL - 1));
                }
                pos += m;
                t->resta = (u16)(t->resta - m);
            }
            WDT();
        }
        ESPERA_2MS(30);                                  /* o DAC esvazia em silencio */
        ESTADO_MSG = 0;
        REG_W(0x30, s30);
    }
    return 1;
}
