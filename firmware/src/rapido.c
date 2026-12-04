/* QUICK ACCESS (v198): ate 5 pastas do menu ou telas da TOOLS, na ordem que o dono escolhe, a um toque, como no UV-17L.
 *
 * A lista abre com o 0 segurado (a acao 33 das teclas, que mostrava a tensao, b_rapido_zero) e com as laterais
 * programadas como QUICK ACCESS, que poem o mesmo evento 33 na fila (v200: laterais_tecla, abaixo). Ela e uma tela
 * parada, como a SIGNAL INFO: o numero ou as setas e o OK escolhem, e o EXIT volta. Vazia, mostra uma ajuda, e o OK
 * vai as vagas.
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
FIRMWARE(LUZ_ABR, 0x01E3951C);         void LUZ_ABR(void);          /* acende a luz e recarrega o tempo do ABR */
FIRMWARE(TEMPO_MENU, 0x01E484F8);      void TEMPO_MENU(void);       /* o MENU EXIT TIME de novo */
unsigned ferr_pede(unsigned v);        /* medidores.c: o item da TOOLS que age pelo pedido */
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
void rapido_vagas_le(u8 *v);           /* ajustes.c */
void rapido_vagas_grava(const u8 *v);
void rapido_resumo(char *s);
u32 menu_rapido_pasta(unsigned g, unsigned item);   /* tela.c: o menu na pasta g, no item */
#define SQL_NIVEL      RAM(u8, 0x00014B6C)
#define ESTADO_RX      RAM(u8, 0x00015367)
#define TIQUE_MS       RAM(u32, 0x00014810)
#define MENU_CONTA     RAM(u16, 0x00014C0A)  /* o MENU EXIT TIME, que o tique (0x01E41954) desce sempre, em 0,1 s */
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

/* A tela, da lista ou das vagas, ate o EXIT ou a escolha: devolve o destino escolhido (1..23), ou 0.
 * v199: a lista abre no ultimo destino escolhido (o R_DESTINO, que fica depois da injecao); a tela sai antes de soltar
 * a tecla que a abriu; e a seta segurada repete, como na tela MESSAGES (mensagem.c): a partir de 0,8 s, a cada 0,15 s.
 * v200: ela sai sozinha no MENU EXIT TIME, como os menus (o tempo e o deles, que cada tecla rearma), e a luz fica acesa
 * com ela aberta, como no menu: o tempo da luz recomeca na saida, e ela apaga esse tempo depois. (Na v199 ela apagava a
 * luz pelo tempo do ABR, lido no endereco errado, e nada fechava a tela.) */
#define REPETE_DEPOIS 800u
#define REPETE_CADA   150u

static unsigned rapido_tela(unsigned modo)
{
    struct rapido_vista t;
    unsigned k, antes = 255, total, da_lista = 0, aberto = 2, a, v = 0, ultimo = RAPIDO_ESTADO & R_DESTINO;
    u32 desde = 0;
    int d;

    rapido_vagas_le(t.vagas);
    monta(&t);
    t.modo = (u8)modo;
    t.cursor = t.vaga = t.inicio = 0;
    for (k = 0; modo == RAPIDO_LISTA && k < t.n; k++)
        if (t.itens[k] == ultimo)
            t.cursor = (u8)k;
    TEMPO_MENU();
    tela_rapido(&t);
    espera_soltar();                           /* o 0 segurado, a lateral ou o OK que abriu */
    for (;;) {
        WDT();
        a = !SQL_NIVEL || REG_R(0x0C) >> 1 & 1;
        if (a != aberto)
            alto_falante(aberto = a);
        if (!MENU_CONTA)
            break;                             /* o MENU EXIT TIME: como o EXIT */
        k = tecla();
        if (k == 255 || (k == antes && ((k != TECLA_CIMA && k != TECLA_BAIXO) || TIQUE_MS - desde < REPETE_DEPOIS))) {
            antes = k;
            ESPERA_2MS(5);
            continue;
        }
        desde = k == antes ? TIQUE_MS - REPETE_DEPOIS + REPETE_CADA : TIQUE_MS;
        antes = k;
        TEMPO_MENU();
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
    LUZ_ABR();
    return v;
}

/* O 0 segurado (a acao 33, no lugar da tensao; desvio_rapido_zero, tela.c): a lista, e o que ela escolheu pelos OK
 * injetados. Devolve 1: o desvio segue para o redesenho da tela inteira, como a tensao fazia. */
u32 b_rapido_zero(void)
{
    unsigned v = rapido_tela(RAPIDO_LISTA);

    if (v && !ferr_pede(v)) {                  /* v200: a FLASHLIGHT, o NOAA, o RADIO e o SPECTRUM, direto */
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

    RAPIDO_ESTADO &= R_DESTINO;                /* v199: o destino fica, e a lista volta com o cursor nele */
    v = rapido_tela(RAPIDO_LISTA);
    if (!v)
        return 0;
    if (ferr_pede(v))
        return 1;                              /* v200: o pedido fecha o menu e age, com a tela parada */
    menu_rapido_pasta(v <= RAPIDO_PASTAS ? v - 1 : GRUPO_TOOLS, 0);
    RAPIDO_ESTADO = (u8)(v | R_DA_LISTA | (v > RAPIDO_PASTAS ? R_INJETA : 0));
    if (v > RAPIDO_PASTAS) {
        INJETA = (u8)(BEEP_PROMPT << 7);
        BEEP_PROMPT = 0;
    }
    return 1;
}

/* v199: no lugar da limpeza da caixa da tensao na acao 33 (LIMPA(5) em 0x01E4CE98, montar.py): nada. Ela deixava a tela
 * preta, com um risco branco no meio, ate a lista abrir; a lista desenha a tela inteira. */
void rapido_sem_limpa(void)
{
}

/* KEYS > QUICK ACCESS: as vagas, ate o EXIT, que volta ao menu. */
const char titulo_rapido[] = "QUICK ACCESS";

void rapido_grava(void)
{
    rapido_tela(RAPIDO_VAGAS);
}

/* As laterais (v200: todas as funcoes em todas; ate a v199, cada uma tinha as suas). Os bytes sao os de fabrica, o PF2,
 * o PF2 LONG e o PF3 em b[0x14BD7..0x14BD9], e o nosso PF3 LONG (v152) em b[0x14BDA]; a partida os aceita ate 15
 * (AJUSTES_REMENDOS, montar.py; de fabrica, ate 8). Nos tres de fabrica o valor e o da funcao: 0 a 6 as da tabela de
 * 0x01E5FDC5 (RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3, SPECTRUM 36), 8 o QUICK ACCESS (v198), 9 o
 * MONITOR, 10 a FLASHLIGHT e, so no PF2 LONG, 11 o PTTB. No PF3 LONG ficam os valores que ja tinha, 0 o MONITOR, 1 o
 * QUICK ACCESS e 8 a FLASHLIGHT (os bits 7:4 sao da lanterna acesa, mensagem.c), as de fabrica vao de 9 a 15 e o PTTC
 * e o 2. */
#define VALOR      RAM(u16, 0x00014BFC)      /* o valor do item em edicao (o motor de menus) */
static const u8 pf_valor[LAT_PTT + 1] = {0, 1, 2, 3, 4, 5, 6, 9, 10, 8, PF_PTT};
static const u8 pf3_longo_valor[LAT_PTT + 1] = {9, 10, 11, 12, 13, 14, 15, 0, 8, 1, PF3_LONGO_PTT};
const char *const pf_opcoes[LAT_PTT] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM", "MONITOR",
                                        "FLASHLIGHT", "QUICK ACCESS"};
const char *const pf2_longo_opcoes[LAT_PTT + 1] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM",
                                                   "MONITOR", "FLASHLIGHT", "QUICK ACCESS", "PTTB"};
const char *const pf3_longo_opcoes[LAT_PTT + 1] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM",
                                                   "MONITOR", "FLASHLIGHT", "QUICK ACCESS", "PTTC"};
const char titulo_pf3_longo[] = "PF3 LONG";

/* A funcao do valor v (n funcoes na tabela t), ou LAT_NADA. */
static unsigned pf_funcao(const u8 *t, unsigned n, unsigned v)
{
    unsigned f;

    for (f = 0; f < n && t[f] != v; f++)
        ;
    return f < n ? f : LAT_NADA;
}

/* O byte da lateral (0 o PF2, 1 o PF2 LONG, 2 o PF3, 3 o PF3 LONG) e a funcao dele; o PTT so nos longos. */
static unsigned pf_lateral(unsigned l)
{
    unsigned v = RAM(u8, 0x00014BD7 + l), n = LAT_PTT + (l & 1);

    return l == 3 ? pf_funcao(pf3_longo_valor, n, v & 15u) : pf_funcao(pf_valor, n, v);
}

static u16 pf_le(unsigned l)
{
    unsigned f = pf_lateral(l);

    return (u16)(f == LAT_NADA ? 0 : f);
}

static void pf_grava(unsigned l)
{
    RAM(u8, 0x00014BD7 + l) = l == 3 ? pf3_longo_valor[VALOR] : pf_valor[VALOR];
}

u16 pf2_le(void) { return pf_le(0); }
void pf2_grava(void) { pf_grava(0); }
u16 pf2_longo_le(void) { return pf_le(1); }
void pf2_longo_grava(void) { pf_grava(1); }
u16 pf3_le(void) { return pf_le(2); }
void pf3_grava(void) { pf_grava(2); }
u16 pf3_longo_le(void) { return pf_le(3); }
void pf3_longo_grava(void) { pf_grava(3); }

/* As teclas das laterais, na leitura do laco do sinal (gancho_teclas, mensagem.c), que guarda a crua.
 * O PTT (o PTTB no PF2 LONG, o PTTC no PF3 LONG): no tempo do longo a laterais_tecla poe o bit 6 do 0x9046, que o ptt_c
 * (remoto.c) le como o PTT apertado, ate a tecla soltar: aqui, a TECLA_PRESA segue em 5 com ela apertada e, solta ha 5
 * leituras (o rebote), o bit sai e a TX para. A fabrica nao ve a tecla. */
#define TELA_APRS      RAM(u8, 0x00014BF2)   /* 0x9046: o bit 6, o PTTC apertado */
#define TECLA_PRESA    RAM(u8, 0x00014BF1)   /* mensagem.c */
#define CONTA_TECLA    RAM(u8, 0x00014680)   /* voltas com a mesma tecla aceita */
#define ANTERIOR       RAM(u8, 0x00007030)   /* a tecla aceita */
#define LIDA_1         RAM(u8, 0x000146F1)   /* as duas leituras anteriores, que a aceitacao compara */
#define LIDA_2         RAM(u8, 0x000146F2)
#define MODO_TELA      RAM(u8, 0x0001533D)
#define TX_ESTADO      RAM(u8, 0x0001533C)
#define ALARME         RAM(u8, 0x00014950)
#define LUZ_ACESA      RAM(u8, 0x00015386)
#define TRAVA          RAM(u8, 0x00014B87)
#define TECLA_PF2      0u
#define TECLA_PF3      1u
FIRMWARE(POSTA_EVENTO, 0x01E43E84);    void POSTA_EVENTO(u8 *);
FIRMWARE(BIPE, 0x01E38B4C);            void BIPE(unsigned);
void lanterna_acende(void);            /* mensagem.c */

void lateral_ptt(unsigned k)
{
    if (!(TELA_APRS & 64u))
        return;
    if (k == TECLA_PF2 || k == TECLA_PF3)
        TECLA_PRESA = 5;
    else if (!TECLA_PRESA)
        TELA_APRS &= (u8)~64u;
}

/* O segurado na 98a volta (a fabrica manda o longo na 100a) e o curto quando a fabrica aceita a mudanca (a mesma leitura
 * tres vezes, 0x01E46280..0x01E462F8). Nos dois a tecla aceita vai a 255, e a fabrica nao manda nada. No menu e no
 * alarme (que para com a tecla) a fabrica faz outra coisa com elas e fica com tudo, menos o PTT, que vale em qualquer
 * tela, como o do radio; transmitindo, o resto nada faz. O que age: o PTT, o evento da tecla, como o leitor das
 * laterais o poria (0x01E464E4: o de 16 em diante so com a luz acesa e sem a trava, senao o bipe dele), a lanterna ou
 * o QUICK ACCESS (estes dois so na tela principal). Devolve 1 se a tecla foi dela. */
static const u8 evento_lateral[LAT_RAPIDO + 1] = {7, 10, 28, 29, 12, 3, 36, 5, 0, 33};

unsigned laterais_tecla(unsigned k)
{
    unsigned a = ANTERIOR, longa = k == a && CONTA_TECLA >= 98, f;
    u8 ev[2] = {0, 0};

    if ((a != TECLA_PF2 && a != TECLA_PF3) || (!longa && (k == a || LIDA_1 != k || LIDA_2 != k)))
        return 0;
    f = pf_lateral(a == TECLA_PF3 ? 2u + longa : longa);
    if (ALARME == 1 || (MODO_TELA == 1 && f != LAT_PTT))
        return 0;
    ANTERIOR = 255;
    if (longa)
        TECLA_PRESA = 5;
    if (f == LAT_PTT)
        TELA_APRS |= 64u;
    if (f == LAT_PTT || TX_ESTADO == 1)
        return 1;
    if (f == LAT_LANTERNA && !MODO_TELA)
        lanterna_acende();
    if (f > LAT_RAPIDO || f == LAT_LANTERNA || (f == LAT_RAPIDO && MODO_TELA))
        return 1;
    ev[1] = evento_lateral[f];
    if (ev[1] >= 16 && (!LUZ_ACESA || TRAVA))
        BIPE(0);
    else
        POSTA_EVENTO(ev);
    return 1;
}

/* Embaixo do item, no "L": as vagas usadas, enquanto cabem (rapido_resumo, ajustes.c). */
#define TEXTO  ((char *)0x000129B0)          /* 28 B: o texto que o exibe devolve (mensagem.c, aprs_ssid_exibe) */

char *rapido_exibe(void)
{
    rapido_resumo(TEXTO);
    return TEXTO;
}
