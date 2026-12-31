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
#include "teclado.h"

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
FIRMWARE(BIPE, 0x01E38B4C);            void BIPE(unsigned);         /* poe o bipe das teclas na fila (o KEY BEEP) */
FIRMWARE(FILA_SONS, 0x01E405E2);       void FILA_SONS(void);        /* serve a fila: comeca o som, ou o fecha */
FIRMWARE(SOM_PARA, 0x01E402AC);        void SOM_PARA(void);         /* para o som e devolve o tocador */
FIRMWARE(SOM_TRATADOR, 0x01E2F256);    void SOM_TRATADOR(u32, u32, u32);
unsigned ferr_pede(unsigned v);        /* medidores.c: o item da TOOLS que age pelo pedido */
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
unsigned keyer_active(void);
unsigned keyer_read_paddles(void);
unsigned ptt_fecha(void);              /* remoto.c: o PTT apertado, que fecha a tela */
void keyer_toggle_qsk(void);
void redraw_keyer_status(void);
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

/* O bipe das teclas (v205; secao 67). O BIPE so poe o som na fila, e quem a serve e a interface, parada enquanto a tela
 * esta aberta; e o fim do som chega em duas mensagens para a mesma tarefa, que nao as le: o som ficaria "tocando", com o
 * receptor desligado (o 0x30 em 0), ate a tela fechar. Entao a tela serve a fila (som_passo, a cada volta) e fecha o som
 * quando o decodificador acaba, com a parada que a fabrica usa quando uma tecla corta o bipe da outra.
 * O tocador e o [0x14098]: o [+8] e o arquivo .sin, que comeca pelo decodificador, e o [+16] o item da lista dele, com a
 * rotina do fim no [28]. O b[94] do decodificador e o estado: 1 gera amostras, 3 espera a saida esvaziar (quase o som
 * todo), 4 ela esvaziou e 2 acabou, quando a fabrica manda a mensagem do fim. Ate a v208 a tela fechava o som em
 * qualquer um que nao fosse o 1: ele era cortado mal comecava, e saia um chiado no lugar do bipe (v209).
 * Nenhuma das duas mensagens sai, porque ficariam na fila da tarefa, duas por tecla: o gancho_som_fim registra o som sem
 * o tratador do decodificador (com a tela aberta, o INJETA em SOM_NOSSO; a contagem da injecao vai so ate 112), e o item
 * fica sem a rotina do fim. */
#define SOM_ATIVO    RAM(u8, 0x00014924)     /* a fila: [0] ativa, [1] tocando */
#define SOM_TOCANDO  RAM(u8, 0x00014925)
#define SOM_TOCADOR  RAM(u32, 0x00014098)
#define SQL_SEGURA   RAM(u8, 0x0001534F)     /* o fechamento do som o poe em 8, e o tique o desce: o squelch assenta */
#define SOM_NOSSO    127u
#define SOM_ACABOU   2

void gancho_som_fim(u32 decodificador, u32 tratador, u32 id)
{
    SOM_TRATADOR(decodificador, INJETA == SOM_NOSSO ? 0 : tratador, id);
}

/* desde: o TIQUE_MS do bipe. Os sons vao ate ~110 ms; em 500 ele fecha de qualquer jeito, para a tela nao prender o
 * radio se o decodificador parar. */
static void som_passo(u32 desde)
{
    u32 t = SOM_TOCADOR, sin;

    if (SOM_TOCANDO) {
        sin = t ? RAM(u32, t + 8) : 0;
        if (sin && RAM(u8, RAM(u32, sin) + 94) != SOM_ACABOU && TIQUE_MS - desde < 500)
            return;
        SOM_TOCANDO = 0;
        SOM_PARA();                            /* na ordem da fabrica: o som, e depois o amplificador */
        PEDE_AMPLI(4);
    }
    FILA_SONS();
    t = SOM_TOCADOR;
    if (SOM_TOCANDO && t && RAM(u32, t + 16))
        RAM(u32, RAM(u32, t + 16) + 28) = 0;
}

/* a tecla solta e o bipe acabado */
static void espera_soltar(u32 desde)
{
    while (tecla() != 255 || SOM_ATIVO) {
        som_passo(desde);
        WDT();
        ESPERA_2MS(5);
    }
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

    if (t->modo == RAPIDO_AVISO)
        return 1;                              /* v207: o OK do aviso do KEYPAD */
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
 * luz pelo tempo do ABR, lido no endereco errado, e nada fechava a tela.)
 * v205: as teclas bipam, com os sons do menu (6 o OK e o numero, 1 e 2 as setas, 2 o EXIT, 3 o que fecha e 0 a tecla
 * sem funcao; a seta segurada, so no comeco), e a abertura tambem. A tela so volta com o som fechado. Na volta do EXIT de
 * uma pasta (volta), a fabrica ainda toca o bipe do EXIT depois dela (0x01E4D59A): o da saida fica com ele, menos
 * indo a uma tela da TOOLS, que o cala.
 * v207: e o aviso do SYSTEM > KEYPAD (teclado_confirma), com o teclado escolhido no volta: o OK devolve 1, e o EXIT ou o
 * MENU EXIT TIME, 0; as outras teclas so bipam.
 * v213: o PTT a fecha, como fecha o menu, e a TX comeca em seguida; ate a v212 ela o ignorava. */
#define REPETE_DEPOIS 800u
#define REPETE_CADA   150u

static unsigned rapido_tela(unsigned modo, unsigned volta)
{
    struct rapido_vista t;
    unsigned k, antes = 255, total, da_lista = 0, aberto = 2, a, v = 0, sai = 0, b, repete;
    unsigned ultimo = RAPIDO_ESTADO & R_DESTINO;
    u32 desde = 0, som = TIQUE_MS;
    int d;

    INJETA = SOM_NOSSO;
    rapido_vagas_le(t.vagas);
    monta(&t);
    t.modo = (u8)modo;
    t.cursor = t.vaga = t.inicio = 0;
    if (modo == RAPIDO_AVISO) {
        t.cursor = (u8)volta;
        t.n = 0;
        volta = 0;
    }
    for (k = 0; modo == RAPIDO_LISTA && k < t.n; k++)
        if (t.itens[k] == ultimo)
            t.cursor = (u8)k;
    TEMPO_MENU();
    tela_rapido(&t);
    if (modo == RAPIDO_LISTA)                  /* as vagas abrem com o bipe do OK do menu, que ja esta na fila */
        BIPE(volta ? 2 : 6);
    espera_soltar(som);                        /* o 0 segurado, a lateral ou o OK que abriu */
    while (!sai && MENU_CONTA && !ptt_fecha()) {   /* o MENU EXIT TIME e o PTT: como o EXIT */
        WDT();
        som_passo(som);
        a = !SQL_NIVEL || REG_R(0x0C) >> 1 & 1;
        if (SOM_ATIVO)
            aberto = 2;                        /* o som desliga o receptor: depois dele, o alto-falante de novo */
        else if (a != aberto && !SQL_SEGURA)
            alto_falante(aberto = a);
        k = tecla();
        repete = k == antes;
        if (k == 255 || (repete && ((k != TECLA_CIMA && k != TECLA_BAIXO) || TIQUE_MS - desde < REPETE_DEPOIS))) {
            antes = k;
            ESPERA_2MS(5);
            continue;
        }
        desde = repete ? TIQUE_MS - REPETE_DEPOIS + REPETE_CADA : TIQUE_MS;
        antes = k;
        TEMPO_MENU();
        total = t.modo == RAPIDO_ESCOLHE ? RAPIDO_OPCOES : t.modo == RAPIDO_VAGAS ? RAPIDAS : t.n;
        d = digito(k);
        b = 6;
        if (total && (k == TECLA_CIMA || k == TECLA_BAIXO)) {
            t.cursor = (u8)((t.cursor + (k == TECLA_CIMA ? total - 1 : 1)) % total);
            b = k == TECLA_CIMA ? 1 : 2;
        } else if (k == TECLA_OK || (t.modo != RAPIDO_ESCOLHE && d >= 1 && (unsigned)d <= total)) {
            if (k != TECLA_OK)
                t.cursor = (u8)(d - 1);
            v = escolhe(&t, &da_lista);
            sai = v != 0;
        } else if (k != TECLA_EXIT)
            b = 0;
        else if (t.modo == RAPIDO_ESCOLHE) {
            t.modo = RAPIDO_VAGAS;
            t.cursor = t.vaga;
            b = 2;
        } else if (da_lista) {                 /* nas vagas, abertas pela lista vazia */
            t.modo = RAPIDO_LISTA;
            t.cursor = 0;
            da_lista = 0;
            monta(&t);
            b = 2;
        } else {
            sai = 1;
            b = t.modo == RAPIDO_LISTA ? 3 : 2;
        }
        if (!repete && !(sai && volta && v <= RAPIDO_PASTAS)) {
            BIPE(b);
            som = TIQUE_MS;
        }
        if (!b || sai)
            continue;
        if (t.cursor < t.inicio)
            t.inicio = t.cursor;
        else if (t.cursor >= t.inicio + 6u)
            t.inicio = (u8)(t.cursor - 5u);
        tela_rapido(&t);
    }
    espera_soltar(som);
    /* como a saida da SIGNAL INFO: com o SQL, o alto-falante fecha, e o radio sintoniza de novo */
    if (SQL_NIVEL)
        alto_falante(0);
    ESTADO_RX = 0;
    INJETA = 0;
    LUZ_ABR();
    return v;
}

/* O 0 segurado (a acao 33, no lugar da tensao; desvio_rapido_zero, tela.c): a lista, e o que ela escolheu pelos OK
 * injetados. Devolve 1: o desvio segue para o redesenho da tela inteira, como a tensao fazia. */
u32 b_rapido_zero(void)
{
    unsigned v = rapido_tela(RAPIDO_LISTA, 0);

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
    v = rapido_tela(RAPIDO_LISTA, 1);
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
    rapido_tela(RAPIDO_VAGAS, 0);
}

/* SYSTEM > KEYPAD (v207, ajustes.c, teclado_grava): o aviso antes de trocar o teclado; 1 o OK. */
unsigned teclado_confirma(unsigned novo)
{
    return rapido_tela(RAPIDO_AVISO, novo);
}

/* As laterais (v200: todas as funcoes em todas; ate a v199, cada uma tinha as suas). Os bytes sao os de fabrica, o PF2,
 * o PF2 LONG e o PF3 em b[0x14BD7..0x14BD9], e o nosso PF3 LONG (v152) em b[0x14BDA]; a partida os aceita ate 15
 * (AJUSTES_REMENDOS, montar.py; de fabrica, ate 8). Nos tres de fabrica o valor e o da funcao: 0 a 6 as da tabela de
 * 0x01E5FDC5 (RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3, SPECTRUM 36), 8 o QUICK ACCESS (v198), 9 o
 * MONITOR, 10 a FLASHLIGHT e, so no PF2 LONG, 11 o PTTB. No PF3 LONG ficam os valores que ja tinha, 0 o MONITOR, 1 o
 * QUICK ACCESS e 8 a FLASHLIGHT (os bits 7:4 sao da lanterna acesa, mensagem.c), as de fabrica vao de 9 a 15 e o PTTC
 * e o 2. v210: a BAND e o 12 nas tres de fabrica e o 3 no PF3 LONG. */
#define VALOR      RAM(u16, 0x00014BFC)      /* o valor do item em edicao (o motor de menus) */
static const u8 pf_valor[LAT_PTT + 1] = {0, 1, 2, 3, 4, 5, 6, 9, 10, 8, 12, PF_PTT};
static const u8 pf3_longo_valor[LAT_PTT + 1] = {9, 10, 11, 12, 13, 14, 15, 0, 8, 1, 3, PF3_LONGO_PTT};
const char *const pf_opcoes[LAT_PTT] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM", "MONITOR",
                                        "FLASHLIGHT", "QUICK ACCESS", "BAND"};
const char *const pf2_longo_opcoes[LAT_PTT + 1] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM",
                                                   "MONITOR", "FLASHLIGHT", "QUICK ACCESS", "BAND", "PTTB"};
const char *const pf3_longo_opcoes[LAT_PTT + 1] = {"RADIO", "TX POWER", "SCAN", "SEARCH", "NOAA", "SOS", "SPECTRUM",
                                                   "MONITOR", "FLASHLIGHT", "QUICK ACCESS", "BAND", "PTTC"};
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

unsigned banda_em_uso(void)
{
    unsigned l;

    for (l = 0; l < 4; l++)
        if (pf_lateral(l) == LAT_BANDA)
            return 1;
    return KEYPAD == KEYPAD_BJ7800;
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
#define TOM_LIGADO     RAM(u8, 0x00015382)   /* na TX, o tom do PF3 ou do DTMF: so o evento de soltar o desliga */
#define LUZ_ACESA      RAM(u8, 0x00015386)
#define TRAVA          RAM(u8, 0x00014B87)
#define TECLA_PF2      0u
#define TECLA_PF3      1u
FIRMWARE(POSTA_EVENTO, 0x01E43E84);    void POSTA_EVENTO(const u8 *);
FIRMWARE(ACORDA, 0x01E39EE4);          void ACORDA(void);           /* sai da economia de bateria */
void lanterna_acende(void);            /* mensagem.c */

/* v207: e devolve a tecla do laco. As teclas a mais do KSUN HF123D e do BJ-7800 (teclado.h) nao passam com a TX no ar:
 * nela a fabrica poe um evento ja no aperto, pelas tabelas de 18 entradas, que elas nao tem; fora dela o aperto nao poe
 * nada (0x01E46398).
 * v211: com o tom ligado e nenhuma tecla aceita, a soltura se perdeu, e a TX nunca acabaria (0x01E46D7E): ela vai aqui.
 * A fabrica a perde com o 1 (0x01E463B6: o evento de soltar sai igual ao de apertar) e, nas outras teclas da frente,
 * com a luz que apaga ou a trava que entra durante o aperto (0x01E464EC), ou solta no instante em que o PTT entra.
 * E o MONITOR segurado fecha quando a tecla solta, se ainda estiver aberto (o modo 5; o PTT o fecha antes): da v200 a
 * v210 ele ficava aberto. No toque ele liga e desliga, porque o evento 5 no modo 5 tambem o fecha (0x01E4BDFE).
 * v213, os achados do dono no radio:
 * - o MONITOR segurado volta depois da TX que o fechou, com a tecla ainda apertada e o radio ja sintonizado de novo;
 * - qualquer tecla para o alarme, como no UV-17L, e nada mais faz; de fabrica so o PTT e a tecla do SOS o param. Ele para
 *   pelo evento 4, que a fabrica ja trata assim com ele tocando (0x01E4B734: o 3 e o 4) e que sem ele nada faz. A tecla que
 *   o ligou esta presa ate soltar, e nao conta;
 * - na TX com a tela apagada, a tecla acende a tela e toca o tom no mesmo aperto. De fabrica so o PF3 fazia isso: os
 *   eventos de 16 em diante so valem com a luz acesa (0x01E464E8), e nas teclas da frente o primeiro toque se perdia.
 *   Aqui a luz acende na primeira leitura, antes de a fabrica aceitar a tecla, e nao apaga com ela apertada. */
unsigned lateral_ptt(unsigned k)
{
    static const u8 solta[2] = {0x80, 5};    /* o bit 7: a tecla soltou */
    static const u8 abre_mo[2] = {0, 5};
    static const u8 fecha_mo[2] = {0, 6};    /* o que a fabrica manda ao soltar o MO (0x01E46404) */
    static const u8 para_alarme[2] = {0, 4};
    unsigned p = TECLA_PRESA;

    if (p & PRESA_MONITOR) {
        if (!(p & PRESA_CONTA)) {
            TECLA_PRESA = 0;
            if (MODO_TELA == 5)
                POSTA_EVENTO(fecha_mo);
        } else if (TX_ESTADO) {
            TECLA_PRESA = (u8)(p | PRESA_VOLTA);
        } else if ((p & PRESA_VOLTA) && k != 255 && !MODO_TELA && ESTADO_RX >= 2) {
            TECLA_PRESA = (u8)(p & ~PRESA_VOLTA);
            POSTA_EVENTO(abre_mo);
        }
    } else if (ALARME == 1 && !p && k != 255 && LIDA_1 == k && LIDA_2 == k) {   /* aceita como a fabrica aceita */
        TECLA_PRESA = 5;
        POSTA_EVENTO(para_alarme);
        LUZ_ABR();
        ACORDA();
    }
    if (TELA_APRS & 64u) {
        if (k == TECLA_PF2 || k == TECLA_PF3)
            TECLA_PRESA = 5;
        else if (!TECLA_PRESA)
            TELA_APRS &= (u8)~64u;
    }
    if (TX_ESTADO != 1 || ALARME == 1)
        return k;
    if (k != 255 && !TECLA_PRESA)
        LUZ_ABR();
    if (TOM_LIGADO && ANTERIOR == 255)
        POSTA_EVENTO(solta);
    return TECLA_A_MAIS(k) ? 255 : k;
}

/* O segurado na 98a volta (a fabrica manda o longo na 100a) e o curto quando a fabrica aceita a mudanca (a mesma leitura
 * tres vezes, 0x01E46280..0x01E462F8). Nos dois a tecla aceita vai a 255, e a fabrica nao manda nada. No menu a fabrica
 * faz outra coisa com elas e fica com tudo, menos o PTT, que vale em qualquer tela, como o do radio; no alarme elas sao
 * uma tecla qualquer, que o para (lateral_ptt). Transmitindo, o PF3 e so da fabrica (v211): e o tom de chamada (o TONE BURST), que ela liga no
 * aperto e so desliga com a soltura, e a TX nao acaba com ele ligado (0x01E46D7E); da v200 a v210 a soltura parava aqui,
 * e o radio seguia no ar com o tom depois de tudo solto. As outras nada fazem nela. O que age: o PTT, o evento da tecla,
 * como o leitor das laterais o poria (0x01E464E4: o de 16 em diante so sem a trava, senao o bipe dele), a lanterna ou o
 * QUICK ACCESS (estes dois so na tela principal).
 * v205: com a tela apagada, o toque so a acende, com o bipe 0, como nas teclas da frente (0x01E464F0); a funcao fica para
 * o toque seguinte, menos o PTT. E, como depois de todo evento de tecla (0x01E46538 e 0x01E4653C), o tempo da luz
 * recomeca e o radio sai da economia de bateria: da v200 a v204 nada disso acontecia, e a lateral nem acendia a tela, porque
 * a fabrica nao via a tecla. Devolve 1 se a tecla foi dela.
 * v207: as duas teclas do KSUN HF123D (teclado.h), pelo mesmo caminho e com os eventos do radio dele: a A/B troca a vigia
 * (o 30, que o montar.py leva a troca do EXIT) e, segurada, abre o QUICK ACCESS (o 33), que la nada faz; a VFO/MR troca
 * o VFO e o canal (o 31, o do OK segurado no BJ) e, segurada, abre o espectro (o 36). A fabrica nunca as solta: o curto e
 * o longo dela leriam as tabelas de 18 entradas. No menu e nas outras telas o evento segue, e cada uma o trata como la
 * (o radio AM/FM/SSB usa o 31; as demais so bipam); so o QUICK ACCESS, como nas laterais, e da tela principal.
 * v210: a BAND do BJ-7800 tambem: o 26, que o montar.py leva a banda.c, e o NOAA segurada, como no radio dele. */
enum { LAT_AB = LAT_NADA + 1, LAT_VM,            /* so das teclas a mais: a troca de vigia, e o VFO e o canal */
       LAT_QSK };                                /* o PF3 com o manipulador ligado: o TX QSK */
static const u8 evento_lateral[LAT_QSK + 1] = {7, 10, 28, 29, 12, 3, 36, 5, 0, 33, 26, 0, 0, 30, 31, 0};
/* O curto e o segurado de cada uma, na ordem do teclado.h. */
static const u8 funcao_a_mais[6] = {LAT_AB, LAT_RAPIDO, LAT_VM, LAT_ESPECTRO, LAT_BANDA, LAT_NOAA};

/* A funcao da tecla a, ou FICA_COM_A_FABRICA. A parte, para a laterais_tecla nao
 * passar da pilha de antes: a lanterna, embaixo dela, e o caminho mais fundo do laco do sinal (scripts/pilha.py). */
#define FICA_COM_A_FABRICA 255u

__attribute__((noinline)) static unsigned tecla_funcao(unsigned a, unsigned longa)
{
    unsigned f;

    if (TECLA_A_MAIS(a))
        return funcao_a_mais[(a - TECLA_AB) * 2 + longa];
    if (a == TECLA_PF3 && TX_ESTADO == 1)
        return FICA_COM_A_FABRICA;             /* v211: o tom de chamada, que a fabrica tem de ver soltar */
    if (a == TECLA_PF3 && !longa && keyer_active())
        return LAT_QSK;
    f = pf_lateral(a * 2 + longa);
    return ALARME == 1 || (MODO_TELA == 1 && f != LAT_PTT) ? FICA_COM_A_FABRICA : f;
}

/* O PF3 com o manipulador: o TX QSK liga e desliga; com a trava, so o bipe. A varredura de fabrica olha o PF2 antes das
 * outras (0x01E43D5E): apertado, ele esconde o PF3, que parece ter soltado; com uma palheta apertada, nada muda. */
__attribute__((noinline)) static void qsk_troca(void)
{
    if (TRAVA) {
        BIPE(0);
    } else if (!keyer_read_paddles()) {
        keyer_toggle_qsk();
        redraw_keyer_status();
    }
}

unsigned laterais_tecla(unsigned k)
{
    unsigned a = ANTERIOR, longa = k == a && CONTA_TECLA >= 98, f;
    u8 ev[2] = {0, 0};

    if ((a > TECLA_PF3 && !TECLA_A_MAIS(a)) || (!longa && (k == a || LIDA_1 != k || LIDA_2 != k)))
        return 0;
    f = tecla_funcao(a, longa);
    if (f == FICA_COM_A_FABRICA)
        return 0;
    ANTERIOR = 255;
    if (longa)
        TECLA_PRESA = 5;
    if (f == LAT_PTT)
        TELA_APRS |= 64u;
    if (f == LAT_PTT || (TX_ESTADO == 1 && ALARME != 1))
        return 1;
    k = LUZ_ACESA;
    LUZ_ABR();
    ACORDA();
    if (!k) {
        BIPE(0);
        return 1;
    }
    if (f == LAT_LANTERNA && !MODO_TELA)
        lanterna_acende();
    if (f == LAT_QSK)
        qsk_troca();
    ev[1] = evento_lateral[f];
    if (!ev[1] || (f == LAT_RAPIDO && MODO_TELA))
        return 1;                              /* a lanterna, o QSK, ou um valor sem funcao */
    if (ev[1] >= 16 && TRAVA)
        BIPE(0);
    else
        POSTA_EVENTO(ev);
    if (longa && f == LAT_MONITOR)
        TECLA_PRESA = PRESA_MONITOR + 5;
    return 1;
}

/* O evento das teclas da frente, no lugar em que a fabrica o poe na fila (0x01E4651E), com o KEYPAD no KSUN HF123D (v207)
 * ou no BJ-7800 (v210), iguais nisto. As acoes de cada evento sao as mesmas nos tres radios, tela por tela; o que muda e
 * o evento de cada tecla:
 *   o OK segurado      31 (o VFO e o canal, que la e a VFO/MR)   nada
 *   o EXIT             18 (volta; sem digitos, troca a vigia)    na tela principal e sem digitos, so o bipe
 *   o 1 segurado       36 (o espectro)                           28, a busca
 *   o 0 segurado       33 (o QUICK ACCESS)                       7, o radio FM
 *   o * segurado       28 (a busca)                              nada, so o bipe
 * No menu nada muda. Na TX (o DTMF) os codigos sao outros. As laterais e as duas teclas novas poem os delas direto na
 * fila, sem passar aqui; so no alarme e no menu a fabrica fica com as laterais. A chamada do fim e um salto: a pilha do
 * laco do sinal e a de fabrica. */
#define DIGITOS_N      RAM(u8, 0x00014A35)   /* quantos digitos ha na tela principal */
#define EVENTO_NENHUM  255u                  /* o tratador o ignora (0x01E4B950) */
#define EVENTO_SO_BIPE 34u                   /* sem acao em nenhuma tela: o bipe da tecla sem funcao (0x01E4C4A4) */

void ksun_evento(u8 *ev)
{
    unsigned e = ev[1];

    if (KEYPAD_KSUN && !TX_ESTADO && MODO_TELA != 1) {
        if (e == 31)
            e = EVENTO_NENHUM;
        else if (e == 36)
            e = 28;
        else if (e == 33)
            e = 7;
        else if (e == 28 || (e == 18 && !MODO_TELA && !DIGITOS_N))
            e = EVENTO_SO_BIPE;
        ev[1] = (u8)e;
    }
    POSTA_EVENTO(ev);
}

/* Embaixo do item, no "L": as vagas usadas, enquanto cabem (rapido_resumo, ajustes.c). */
#define TEXTO  ((char *)0x000129B0)          /* 28 B: o texto que o exibe devolve (mensagem.c, aprs_ssid_exibe) */

char *rapido_exibe(void)
{
    rapido_resumo(TEXTO);
    return TEXTO;
}
