/* QUICK ACCESS (v198): ate 5 pastas do menu ou telas da TOOLS, na ordem que o dono escolhe, a um toque, como no UV-17L.
 *
 * A lista abre com o 0 segurado (a acao 33 das teclas, que mostrava a tensao, b_rapido_zero) e com as laterais
 * programadas como QUICK ACCESS (o PF2, o PF2 LONG e o PF3 em 8, que o leitor das teclas leva ao mesmo evento 33, e o
 * PF3 LONG em 1, que a lanterna_tecla poe na fila: mensagem.c). Ela e uma tela parada, como a SIGNAL INFO: o numero ou
 * as setas e o OK escolhem, e o EXIT volta. Vazia, mostra uma ajuda, e o OK vai as vagas.
 * As vagas (KEYS > QUICK ACCESS, o set rapido_grava, ou o OK da lista vazia): o numero ou as setas e o OK escolhem a
 * vaga, e a escolha mostra NONE, as 19 pastas e as 4 telas da TOOLS; o que ja esta em outra vaga mostra o numero dela,
 * e escolhe-lo troca as duas de lugar (e assim a ordem muda). Elas moram no registro de 0xDC000 (ajustes.c).
 * O que a lista escolhe abre pelo menu: da tela principal, pelos OK injetados (rapido_injeta, mensagem.c), como a volta
 * da tela MESSAGES; a pasta aberta assim marca R_DA_LISTA, e o EXIT dela volta a lista (rapido_volta, pelo b_menu_sai
 * do tela.c), que dali abre a pasta direto. As telas da TOOLS abrem pelo OK no item delas, como no menu.
 * O alto-falante segue o squelch enquanto a tela esta aberta, como na SIGNAL INFO (o laco do sinal para), e na saida o
 * radio sintoniza de novo. */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#include "rapido.h"

#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

FIRMWARE(REG_R, 0x01E407C0);           unsigned REG_R(unsigned);
FIRMWARE(WDT, 0x01E37E76);             void WDT(void);
FIRMWARE(ESPERA_2MS, 0x01E36286);      void ESPERA_2MS(unsigned);
FIRMWARE(COLUNAS, 0x01E43CF4);         void COLUNAS(unsigned);
FIRMWARE(AUDIO_DO_CHIP, 0x01E39E22);   void AUDIO_DO_CHIP(unsigned);
FIRMWARE(PEDE_AMPLI, 0x01E39E2C);      void PEDE_AMPLI(unsigned);
FIRMWARE(AMPLI, 0x01E39CFC);           void AMPLI(unsigned);
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
void rapido_vagas_le(u8 *v);           /* ajustes.c */
void rapido_vagas_grava(const u8 *v);
void rapido_resumo(char *s);
u32 menu_rapido_pasta(unsigned g, unsigned item);   /* tela.c: o menu na pasta g, no item */
#define SQL_NIVEL      RAM(u8, 0x00014B6C)
#define ESTADO_RX      RAM(u8, 0x00015367)
#define INJETA         RAM(u8, 0x00014BEF)   /* mensagem.c: as leituras do OK injetado, e o BEEP PROMPT no bit 7 */
#define BEEP_PROMPT    RAM(u8, 0x00014B72)
#define RAPIDO_ESTADO  RAM(u8, 0x0000D4BF)   /* ajustes.c: o ultimo byte da copia na RAM */
#define R_DESTINO      31u                   /* o destino que os OK injetados abrem */
#define R_INJETA       64u
#define R_DA_LISTA     128u
#define TECLA_OK       2
#define TECLA_CIMA     3
#define TECLA_BAIXO    4
#define TECLA_EXIT     5
#define TECLA_ESTRELA  9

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

/* O digito de uma tecla crua (6 a 8 o 1 a 3, 10 a 12 o 4 a 6, 14 a 16 o 7 a 9, 13 o 0), ou -1. */
static int digito(unsigned k)
{
    if (k == 13)
        return 0;
    if (k < 6 || k > 16 || k == TECLA_ESTRELA)
        return -1;
    return (int)(k - (k < 9 ? 5u : k < 13 ? 6u : 7u));
}

static void alto_falante(unsigned k)
{
    AUDIO_DO_CHIP(k);
    PEDE_AMPLI(6 - k);
    AMPLI(k);
}

/* a lista: as vagas usadas, na ordem */
static void monta(struct rapido_vista *t)
{
    unsigned k;

    t->n = 0;
    for (k = 0; k < RAPIDAS; k++)
        if (t->vagas[k])
            t->itens[t->n++] = t->vagas[k];
}

/* o topo da escolha com o cursor c na terceira linha (no comeco e no fim, encostado) */
static unsigned topo(unsigned c)
{
    return c < 2 ? 0 : c > RAPIDO_OPCOES - 4 ? RAPIDO_OPCOES - 6 : c - 2;
}

/* O OK (ou o numero) no cursor: devolve o destino escolhido na lista, ou 0 e a tela segue. */
static unsigned escolhe(struct rapido_vista *t, unsigned *da_lista)
{
    unsigned j;

    if (t->modo == RAPIDO_LISTA) {
        if (t->n)
            return t->itens[t->cursor];
        t->modo = RAPIDO_VAGAS;                /* vazia: o OK vai as vagas, e o EXIT delas volta aqui */
        *da_lista = 1;
        t->cursor = 0;
    } else if (t->modo == RAPIDO_VAGAS) {
        t->vaga = t->cursor;
        t->modo = RAPIDO_ESCOLHE;
        t->cursor = t->vagas[t->vaga];
        t->inicio = (u8)topo(t->cursor);
    } else {
        for (j = 0; t->cursor && j < RAPIDAS; j++)
            if (t->vagas[j] == t->cursor)
                t->vagas[j] = t->vagas[t->vaga];
        t->vagas[t->vaga] = t->cursor;
        rapido_vagas_grava(t->vagas);          /* so grava se mudou */
        t->modo = RAPIDO_VAGAS;
        t->cursor = t->vaga;
    }
    return 0;
}

/* A tela, da lista ou das vagas, ate o EXIT ou a escolha: devolve o destino escolhido (1..23), ou 0. */
static unsigned rapido_tela(unsigned modo)
{
    struct rapido_vista t;
    unsigned k, antes = TECLA_OK, total, da_lista = 0, aberto = 2, a, v = 0;
    int d;

    rapido_vagas_le(t.vagas);
    monta(&t);
    t.modo = (u8)modo;
    t.cursor = t.vaga = t.inicio = 0;
    espera_soltar();                           /* o 0 segurado, a lateral ou o OK que abriu */
    tela_rapido(&t);
    for (;;) {
        WDT();
        a = !SQL_NIVEL || REG_R(0x0C) >> 1 & 1;
        if (a != aberto)
            alto_falante(aberto = a);
        k = tecla();
        if (k == antes || k == 255) {
            antes = k;
            ESPERA_2MS(5);
            continue;
        }
        antes = k;
        total = t.modo == RAPIDO_ESCOLHE ? RAPIDO_OPCOES : t.modo == RAPIDO_VAGAS ? RAPIDAS : t.n;
        d = digito(k);
        if (total && (k == TECLA_CIMA || k == TECLA_BAIXO))
            t.cursor = (u8)((t.cursor + (k == TECLA_CIMA ? total - 1 : 1)) % total);
        else if (t.modo != RAPIDO_ESCOLHE && d >= 1 && (unsigned)d <= total) {
            t.cursor = (u8)(d - 1);
            if ((v = escolhe(&t, &da_lista)) != 0)
                break;
        } else if (k == TECLA_OK) {
            if ((v = escolhe(&t, &da_lista)) != 0)
                break;
        } else if (k == TECLA_EXIT && t.modo == RAPIDO_ESCOLHE) {
            t.modo = RAPIDO_VAGAS;
            t.cursor = t.vaga;
        } else if (k == TECLA_EXIT && t.modo == RAPIDO_VAGAS && da_lista) {
            t.modo = RAPIDO_LISTA;
            t.cursor = 0;
            da_lista = 0;
            monta(&t);
        } else if (k == TECLA_EXIT)
            break;
        else
            continue;
        if (t.cursor < t.inicio)
            t.inicio = t.cursor;
        else if (t.cursor >= t.inicio + 6u)
            t.inicio = (u8)(t.cursor - 5u);
        tela_rapido(&t);
    }
    /* como a saida da SIGNAL INFO: com o SQL, o alto-falante fecha, e o radio sintoniza de novo */
    if (SQL_NIVEL)
        alto_falante(0);
    ESTADO_RX = 0;
    espera_soltar();
    return v;
}

/* O 0 segurado (a acao 33, no lugar da tensao; desvio_rapido_zero, tela.c): a lista, e o que ela escolheu pelos OK
 * injetados. Devolve 1: o desvio segue para o redesenho da tela inteira, como a tensao fazia. */
u32 b_rapido_zero(void)
{
    unsigned v = rapido_tela(RAPIDO_LISTA);

    if (v) {
        INJETA = (u8)(BEEP_PROMPT << 7);       /* as leituras, e o bipe das teclas calado ate o fim */
        BEEP_PROMPT = 0;
        RAPIDO_ESTADO = (u8)(v | R_INJETA | R_DA_LISTA);
    }
    return 1;
}

/* O EXIT na pasta que a lista abriu (b_menu_sai, tela.c): a lista de novo. A pasta escolhida abre direto, e a tela da
 * TOOLS pelo OK injetado no item dela. Devolve 0 para o menu fechar (o EXIT da lista), ou 1. */
u32 rapido_volta(void)
{
    unsigned v;

    RAPIDO_ESTADO = 0;
    v = rapido_tela(RAPIDO_LISTA);
    if (!v)
        return 0;
    menu_rapido_pasta(v <= RAPIDO_PASTAS ? v - 1 : GRUPO_TOOLS, 0);
    RAPIDO_ESTADO = (u8)(R_DA_LISTA | (v > RAPIDO_PASTAS ? v | R_INJETA : 0));
    if (v > RAPIDO_PASTAS) {
        INJETA = (u8)(BEEP_PROMPT << 7);
        BEEP_PROMPT = 0;
    }
    return 1;
}

/* KEYS > QUICK ACCESS: as vagas, ate o EXIT, que volta ao menu. */
const char titulo_rapido[] = "QUICK ACCESS";

void rapido_grava(void)
{
    rapido_tela(RAPIDO_VAGAS);
}

/* As laterais de fabrica (o PF2, o PF2 LONG e o PF3, b[0x14BD7..0x14BD9]) ganham o QUICK ACCESS, o valor 8, que o leitor
 * das teclas leva ao evento 33, o do 0 segurado (montar.py, LATERAIS_REMENDOS). O get de fabrica le so os 3 bits de baixo
 * (0x01E3CD34). No PF2 ele vem depois do PTTB (7); no PF2 LONG e no PF3, sem o PTTB, e a 8a opcao do menu e o valor 8. */
#define VALOR      RAM(u16, 0x00014BFC)      /* o valor do item em edicao (o motor de menus) */
#define PF_RAPIDO  8u
const char *const pf2_opcoes[9] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM", "PTTB",
                                   "QUICK ACCESS"};
const char *const pf_opcoes[8] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM", "QUICK ACCESS"};

u16 pf2_le(void)
{
    unsigned v = RAM(u8, 0x00014BD7);

    return v <= PF_RAPIDO ? v : 0;
}

void pf2_grava(void)
{
    RAM(u8, 0x00014BD7) = (u8)VALOR;
}

/* o PF2 LONG e o PF3: a opcao 7 e o valor 8 */
static u16 pf_le(unsigned v)
{
    return v == PF_RAPIDO ? 7 : v < 7 ? v : 0;
}

u16 pf2_longo_le(void)
{
    return pf_le(RAM(u8, 0x00014BD8));
}

void pf2_longo_grava(void)
{
    RAM(u8, 0x00014BD8) = (u8)(VALOR == 7 ? PF_RAPIDO : VALOR);
}

u16 pf3_le(void)
{
    return pf_le(RAM(u8, 0x00014BD9));
}

void pf3_grava(void)
{
    RAM(u8, 0x00014BD9) = (u8)(VALOR == 7 ? PF_RAPIDO : VALOR);
}

/* Embaixo do item, no "L": as vagas usadas, enquanto cabem (rapido_resumo, ajustes.c). */
#define TEXTO  ((char *)0x000129B0)          /* 28 B: o texto que o exibe devolve (mensagem.c, aprs_ssid_exibe) */

char *rapido_exibe(void)
{
    rapido_resumo(TEXTO);
    return TEXTO;
}
