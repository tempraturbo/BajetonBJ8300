"""Confere as laterais da v200 (firmware/src/rapido.c e o ptt_lateral do remoto.c) no PC: as rotinas saem dos proprios
fontes e rodam sobre uma imitacao da maquina de teclas de fabrica (docs/engenharia-reversa.md, secao 62), a cada 10 ms:
a leitura (o gancho_teclas, com a lateral_ptt, a TECLA_PRESA e a laterais_tecla, na ordem do mensagem.c) entra no
historico de tres leituras (b[0x146F0..0x146F2]); com as tres iguais a fabrica aceita: a tecla nova (b[0x7030], a
conta b[0x14680] em 1), a mesma (a conta sobe, e na 100a manda o codigo longo) ou a soltura (manda o curto, a nao ser
depois do longo). Confere que a funcao de cada lateral age no curto ou no segurado, e a fabrica nao manda nada; o
menu fica com a fabrica; qualquer tecla para o alarme, uma vez, e nada mais faz, menos a que o ligou, ate soltar (v213); na
TX as laterais calam, menos o PF3, que e o tom de chamada de fabrica: ele e os tons do DTMF ligam no aperto, tambem com a
tela apagada, que acende junto (v213), desligam na soltura e deixam a TX acabar, em qualquer ordem de soltar e com a soltura
que a fabrica perde (v211); o MONITOR segurado volta depois da TX que o fechou (v213); a trava barra os eventos de 16 em diante (com o bipe), como o leitor de fabrica (0x01E464E4);
as duas teclas do KSUN HF123D (v207) e a BAND do BJ-7800 (v210), que a fabrica
nunca pode ver soltar nem segurar, e o evento das outras com o KEYPAD num dos dois (ksun_evento); o PF3 curto com o
manipulador de Morse ligado (o TX QSK), pelo mesmo caminho das outras funcoes; com a tela apagada o primeiro toque so a
acende, em todas as funcoes menos o PTT, e o seguinte age (v205); o PTTB e o PTTC nos longos (o toque rapido faz a funcao
do curto, e segurada a tecla transmite do tempo do longo ate soltar, tambem no menu); a letra do gancho_tx_abc; a passagem
do PTT antigo para o longo (bancos.c); e os gets e sets das quatro.
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_laterais.py
"""
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RAIZ, 'firmware', 'src')
rapido = open(os.path.join(SRC, 'rapido.c'), encoding='utf-8').read()
remoto = open(os.path.join(SRC, 'remoto.c'), encoding='utf-8').read()
bancos = open(os.path.join(SRC, 'bancos.c'), encoding='utf-8').read()
cabeca = open(os.path.join(SRC, 'rapido.h'), encoding='utf-8').read()
teclado = open(os.path.join(SRC, 'teclado.h'), encoding='utf-8').read().replace('0x0000D4A', 'RAMB + 0x0000D4A')

bloco = rapido[rapido.index('/* As laterais (v200'):rapido.index('/* Embaixo do item, no "L"')]
i = remoto.index('/* v200: o PTT das laterais')
bloco += remoto[i:remoto.index('volatile u32 *ptt_c(unsigned n)', i)]
# a letra do PTT (bancos.c): o gancho_tx_abc, com a vigia, a troca de lados e a terceira imitadas
bloco += re.search(r'struct vigia \{.*?\n\};', bancos, re.S).group(0) + '\n'
bloco += ''.join(re.search(r'^#define %s\b.*$' % n, bancos, re.M).group(0) + '\n'
                 for n in ('WATCH_DUAL', 'WATCH_SINGLE', 'WATCH_TRIPLE', 'LADO_B', 'TX_TROCA', 'TX_TERCEIRA', 'TX_NO_B',
                           'TX_TROCOU', 'TX_CALA', 'TX_ABC'))   # o TX_ESTADO vem do rapido.c
bloco += '''
static struct vigia vigia_falsa;
static unsigned terceira_falsa, trocas, marca_na_troca, voltas, ptt_solto;
#define le_vigia(v) (*(v) = vigia_falsa)
static unsigned terceira_de(const struct vigia *v) { (void)v; return terceira_falsa; }
static void TROCA_AB(unsigned n) { (void)n; trocas++; marca_na_troca = TX_TROCA; LADO_B ^= 1; }
static void TX_RECUSADA(unsigned n) { if (!n && ptt_solto) TX_ESTADO = 0; }   /* 0x01E40DC0: solto, o estado vai a 0 */
static void gancho_tx_volta(unsigned n) { (void)n; voltas++; }
#define NA_LIVRE_COD
'''
i = bancos.index('NA_LIVRE_COD static unsigned tx_lado(')
bloco += bancos[i:bancos.index('NA_LIVRE_COD void gancho_tx_desarma', i)]
i = bancos.index('NA_LIVRE_COD void gancho_tx_recusada(')
bloco += bancos[i:bancos.index('\n}\n', i) + 3]
i = bancos.index('#define PF_BYTE(n)')
bloco += bancos[i:bancos.index('void gancho_partida(void)', i)]
bloco = re.sub(r'\b0x(000[01][0-9A-Fa-f]{4})u?\b', r'(RAMB + 0x\1)', bloco)

C = r'''
#include <stdio.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
static u8 ram[0x20000];
static u32 porta21[2] = {0, 32};          /* o +4: o bit 5 em 1, o PF2 solto */
#define RAMB ((unsigned long long)ram)
#define RAM(tipo, endereco) (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)
#define B(a) (*(volatile u8 *)(ram + (a)))
#define ESTADO_RX B(0x15367)
static int eventos[64], n_eventos, bipes, lanternas, luzes, acordes;
static unsigned keyer, paddles, qsk, qsk_redraws;
static int fila_tx[64], n_fila;           /* na TX, o evento inteiro, que o trata_tx le no fim da volta */
void POSTA_EVENTO(const u8 *e)
{
    eventos[n_eventos++ & 63] = e[1];
    if (B(0x1533C) == 1 && n_fila < 64)
        fila_tx[n_fila++] = e[0] << 8 | e[1];
}
void BIPE(unsigned n) { (void)n; bipes++; }
void lanterna_acende(void) { lanternas++; }
void LUZ_ABR(void) { luzes++; B(0x15386) = 1; }
void ACORDA(void) { acordes++; }
volatile u32 *PORTA(unsigned n) { return n == 21 ? porta21 : 0; }
unsigned keyer_active(void) { return B(0x1533D) == 0 ? keyer : 0; }
unsigned keyer_read_paddles(void) { return paddles; }
void keyer_toggle_qsk(void) { qsk ^= 1; }
void redraw_keyer_status(void) { qsk_redraws++; }
''' + cabeca + teclado + bloco + r'''
/* a fabrica: o que ela mandou (o curto e o longo de cada tecla crua) */
static int fab_curto, fab_longo, fab_fora;
static void zera(void) { n_eventos = bipes = lanternas = luzes = acordes = fab_curto = fab_longo = n_fila = 0; }

/* A fabrica na TX: o aperto e a soltura vao a fila (0x01E46338), o do PF3 com o 5, sempre, e os da frente com o 16, so
 * com a luz acesa e sem a trava (0x01E464E8); o do 1 (a crua 6) e igual nos dois (0x01E463B6). O tratador liga o tom ate
 * o passo 2 e o desliga com qualquer soltura (0x01E4B8FE); com ele ligado, o passo 3 nao anda (0x01E46D7E). */
#define TOM_NO_AR B(0x15382)
#define PASSO_TX  B(0x1534A)
static int ptt, cauda;
static void fab_tx(unsigned k, unsigned tipo)
{
    u8 e[2] = {(u8)(k == 6 ? 0x31 : tipo | 2), k == 1 ? 5 : 16};

    if (B(0x1533C) == 1 && B(0x14950) != 1 && k && (k == 1 || (B(0x15386) && !B(0x14B87))))
        POSTA_EVENTO(e);
}
static void trata_tx(void)
{
    for (int i = 0; i < n_fila; i++)
        if (TOM_NO_AR ? fila_tx[i] & 0x8000 : !(fila_tx[i] & 0x8000) && PASSO_TX <= 2)
            TOM_NO_AR ^= 1;
    n_fila = 0;
    if (PASSO_TX == 2 && !ptt)
        PASSO_TX = 3;
    else if (PASSO_TX == 3 && !TOM_NO_AR) {
        PASSO_TX = 4;
        cauda = 40;
    } else if (PASSO_TX == 4 && !--cauda)
        PASSO_TX = B(0x1533C) = 0;
}

/* o gancho_teclas, so o que toca as laterais, na ordem dele */
static unsigned gancho(unsigned k)
{
    k = lateral_ptt(k);
    if (B(0x14BF1)) {
        B(0x14BF1) = k == 255 ? B(0x14BF1) - 1 : (B(0x14BF1) & (PRESA_MONITOR | PRESA_VOLTA)) + 5;
        k = 255;
    }
    if (laterais_tecla(k))
        return 255;
    return k;
}

/* uma volta do laco: o historico anda (0x01E46270), a leitura e a aceitacao de fabrica (0x01E46280..0x01E462F8) */
static void volta(unsigned crua)
{
    unsigned r, a;

    B(0x146F2) = B(0x146F1);
    B(0x146F1) = B(0x146F0);
    r = gancho(crua);
    B(0x146F0) = (u8)r;
    if (B(0x146F1) != r || B(0x146F2) != r)
        return;
    a = B(0x7030);
    /* as tabelas de fabrica tem 18 entradas: solta, segurada ou, na TX, apertada, uma tecla de fora as leria alem */
    if (a >= 18 && a != 255 && (a != r || B(0x14680) >= 99))
        fab_fora++;
    if (r >= 18 && r != 255 && B(0x1533C) == 1 && B(0x14950) != 1)
        fab_fora++;
    if (a != r)
        fab_tx(a == 255 ? r : a, a == 255 ? 0x10 : 0x80);
    if (r == 255) {
        if (a != 255 && !B(0x146F4))
            fab_curto++;
        B(0x7030) = 255;
        B(0x14680) = 0;
        B(0x146F4) = 0;
    } else if (a == 255) {
        B(0x7030) = (u8)r;
        B(0x14680) = 1;
    } else if (a != r) {
        if (!B(0x146F4))
            fab_curto++;
        B(0x7030) = 255;
        B(0x14680) = 0;
        B(0x146F4) = 0;
    } else if (++B(0x14680) == 100) {
        fab_longo++;
        B(0x146F4) = 1;
    }
}

static void aperta(unsigned crua, int voltas)
{
    while (voltas--)
        volta(crua);
    for (int i = 0; i < 10; i++)
        volta(255);
}

/* O tratador dos eventos do MONITOR: na tela principal o 5 o abre (o modo 5); nele, o 5, o 6 e o 18 (o EXIT) o fecham, e
 * o resto nada faz (0x01E4BDFE). O 6 fora dele seria um bipe a toa (n_seis). Devolve se ele esta aberto. */
static int visto, n_seis;
static int monitor_volta(unsigned crua, int voltas)
{
    while (voltas--) {
        volta(crua);
        for (; visto < n_eventos; visto++) {
            int e = eventos[visto & 63];
            if (B(0x1533D) == 5)
                B(0x1533D) = e == 5 || e == 6 || e == 18 ? 0 : 5;
            else if (e == 5)
                B(0x1533D) = 5;
            else
                n_seis += e == 6;
        }
    }
    return B(0x1533D) == 5;
}

/* O tratador no alarme: o 3 e o 4 o param (0x01E4B734), com a TX dele. Devolve se ele ainda toca. */
static int alarme_volta(unsigned crua, int voltas)
{
    while (voltas--) {
        volta(crua);
        for (; visto < n_eventos; visto++)
            if (B(0x14950) == 1 && (eventos[visto & 63] == 3 || eventos[visto & 63] == 4))
                B(0x14950) = B(0x1533C) = 0;
    }
    return B(0x14950);
}

/* Uma TX do PTT com a tecla k por n voltas, e o PTT solto d voltas antes (ou -d depois) dela; no_meio muda algo com ela
 * apertada: 1 a luz apaga, 2 a trava entra; com 3 a luz ja estava apagada antes do aperto. Devolve 1 se o tom durou o aperto e a TX acabou com nada mais no ar. */
static int uma_tx(unsigned k, int n, int d, int no_meio)
{
    int certo = 1, fim;

    B(0x1533C) = 1;
    PASSO_TX = 2;
    ptt = 1;
    zera();
    for (int i = 0; i < 20; i++) { volta(255); trata_tx(); }
    certo &= !n_eventos && !TOM_NO_AR;     /* sem tecla, nenhum evento */
    B(0x15386) = no_meio != 3;
    for (int i = 0; i < n; i++) {
        if (d > 0 && i == n - d) ptt = 0;
        if (no_meio && no_meio < 3 && i == n / 2) B(no_meio == 1 ? 0x15386 : 0x14B87) = no_meio == 2;
        volta(k); trata_tx();
        certo &= i < 3 || TOM_NO_AR == 1;  /* o aperto e aceito na terceira leitura */
        certo &= !ptt_lateral();           /* o longo nao arma o PTTB nem o PTTC */
    }
    if (d == 0) ptt = 0;
    for (fim = 0; fim < 200 && (B(0x1533C) || TOM_NO_AR); fim++) {
        if (-d == fim) ptt = 0;
        volta(255); trata_tx();
        certo &= fim < 4 || !TOM_NO_AR;    /* a soltura, tres leituras, e a volta da guarda */
    }
    certo &= fim < 50 + (d < 0 ? -d : 0);
    B(0x15386) = 1;
    B(0x14B87) = 0;
    zera();
    for (int i = 0; i < 20; i++) volta(255);
    return certo && !n_eventos && !lanternas && B(0x7030) == 255;
}

static int falhas;
static void confere(const char *nome, int ok)
{
    printf("%s %s\n", ok ? "ok    " : "FALHOU", nome);
    falhas += !ok;
}

int main(void)
{
    for (int i = 0x146F0; i <= 0x146F2; i++)
        B(i) = 255;
    B(0x7030) = 255;
    B(0x15386) = 1;                        /* a luz acesa */

    /* os gets e sets: a posicao do menu e o byte; o PTT so nos longos */
    static const u8 bytes_pf[12] = {0, 1, 2, 3, 4, 5, 6, 9, 10, 8, 12, 11};
    static const u8 bytes_longo[12] = {9, 10, 11, 12, 13, 14, 15, 0, 8, 1, 3, 2};
    int ok = 1;
    for (int p = 0; p < 12; p++) {
        RAM(u16, RAMB + 0x14BFC) = (u16)p;
        pf2_longo_grava();
        pf3_longo_grava();
        ok &= B(0x14BD8) == bytes_pf[p] && pf2_longo_le() == p && B(0x14BDA) == bytes_longo[p] &&
              pf3_longo_le() == p;
        if (p < 11) {
            pf2_grava();
            pf3_grava();
            ok &= B(0x14BD7) == bytes_pf[p] && pf2_le() == p && B(0x14BD9) == bytes_pf[p] && pf3_le() == p;
        }
    }
    confere("menu: as 11 posicoes do PF2 e do PF3 e as 12 dos longos (com o PTTB e o PTTC), ida e volta", ok);
    ok = 1;
    for (int l = 0; l < 4; l++) {          /* a BAND em cada lateral, e em nenhuma */
        B(0x14BD7) = B(0x14BD8) = B(0x14BD9) = B(0x14BDA) = 0;
        ok &= !banda_em_uso();
        B(0x14BD7 + l) = l == 3 ? 3 : 12;
        ok &= banda_em_uso() == 1;
    }
    B(0x14BDA) = 0;
    B(0xD4A8) = 0x5E;
    for (int t = 0; t < 3; t++) {
        B(0xD4A9) = (u8)(t << 4);
        ok &= banda_em_uso() == (t == KEYPAD_BJ7800);
    }
    B(0xD4A8) = B(0xD4A9) = 0;
    confere("banda_em_uso: com a BAND em qualquer lateral ou com o KEYPAD no BJ-7800, e so ai", ok);
    B(0x14BDA) = 0;
    ok = pf3_longo_le() == LAT_MONITOR;
    B(0x14BDA) = 8;
    ok &= pf3_longo_le() == LAT_LANTERNA;
    B(0x14BDA) = 1;
    ok &= pf3_longo_le() == LAT_RAPIDO;
    B(0x14BDA) = 8 | 0x80 | 0x30;          /* a lanterna acesa: os bits 3:0 */
    ok &= pf3_longo_le() == LAT_LANTERNA;
    confere("menu: o PF3 LONG le os valores de antes (0 MONITOR, 1 QUICK, 8 FLASHLIGHT, e acesa)", ok);
    B(0x14BD7) = 11;
    confere("menu: o PTT gravado num curto aparece como RADIO", pf2_le() == 0);

    /* o curto e o segurado, com a fabrica calada */
    B(0x14BD7) = 0; B(0x14BD8) = 9; B(0x14BD9) = 6; B(0x14BDA) = 15;
    zera(); aperta(0, 20);
    confere("PF2 curto (RADIO): o evento 7, e a fabrica nada", n_eventos == 1 && eventos[0] == 7 && !fab_curto && !fab_longo);
    zera(); aperta(0, 150);
    confere("PF2 segurado (MONITOR): o evento 5, uma vez, e a fabrica nada",
            n_eventos == 1 && eventos[0] == 5 && !fab_curto && !fab_longo);
    /* o MONITOR (v211): segurado, dura ate soltar; no toque, liga e desliga */
    ok = 1;
    for (unsigned t = 0; t < 2; t++) {
        B(0x14BD7) = B(0x14BD9) = 3; B(0x14BD8) = t ? 6 : 9; B(0x14BDA) = t ? 0 : 15;
        for (int n = 100; n < 400; n += 37) {
            zera(); visto = 0;
            ok &= !monitor_volta(t, 95) && monitor_volta(t, n) && monitor_volta(255, 4);   /* o rebote nao o fecha */
            ok &= monitor_volta(t, 30) && monitor_volta(255, 1) && monitor_volta(t, 1) && !monitor_volta(255, 10);
            ok &= n_eventos == 2 && eventos[0] == 5 && eventos[1] == 6 && !B(0x14BF1) && !fab_curto && !fab_longo;
        }
        zera(); visto = 0;                 /* o PTT o fecha antes: soltar nao manda nada */
        ok &= monitor_volta(t, 130);
        B(0x1533D) = 0; B(0x1533C) = 1;
        ok &= !monitor_volta(t, 30) && !monitor_volta(255, 20) && n_eventos == 1 && !B(0x14BF1);
        B(0x1533C) = 0;
        zera(); visto = 0;                 /* a tela apagada: o segurado so a acende, e soltar nao manda nada */
        B(0x15386) = 0;
        ok &= !monitor_volta(t, 130) && !monitor_volta(255, 20) && !n_eventos && bipes == 1;
        zera(); visto = 0;                 /* aberto no toque da outra: o segurado o fecha, e soltar nao manda nada */
        B(t ? 0x14BD7 : 0x14BD9) = 9;
        ok &= !monitor_volta(!t, 20) && monitor_volta(255, 60) && !monitor_volta(t, 130) && !monitor_volta(255, 20);
        ok &= n_eventos == 2 && eventos[1] == 5;
        ok &= !monitor_volta(!t, 20) && monitor_volta(255, 60) && monitor_volta(!t, 20) && !monitor_volta(255, 60);
        zera(); visto = 0;                 /* aberto no toque dela: segurar outra funcao nao o fecha */
        B(t ? 0x14BD9 : 0x14BD7) = 9; B(t ? 0x14BDA : 0x14BD8) = t ? 9 : 0;
        ok &= !monitor_volta(t, 20) && monitor_volta(255, 60) && monitor_volta(t, 130) && monitor_volta(255, 20);
        B(0x15386) = 0;                    /* e segurar o MONITOR com a tela apagada so a acende */
        B(t ? 0x14BDA : 0x14BD8) = t ? 0 : 9;
        ok &= monitor_volta(t, 130) && monitor_volta(255, 20);
        B(0x1533D) = 0;
    }
    confere("o MONITOR: segurado, fecha ao soltar (o evento 6), e o rebote nao o fecha; no toque, liga e desliga", ok && !n_seis);
    ok = 1;
    for (unsigned t = 0; t < 2; t++) {     /* v213: o PTT com o MONITOR segurado */
        B(0x14BD7) = B(0x14BD9) = 3; B(0x14BD8) = t ? 6 : 9; B(0x14BDA) = t ? 0 : 15;
        for (int txs = 1; txs < 4; txs++) {
            zera(); visto = 0; ESTADO_RX = 5;
            ok &= monitor_volta(t, 130);
            for (int i = 0; i < txs; i++) {
                B(0x1533D) = 0; B(0x1533C) = 1; ESTADO_RX = 0;       /* a ida do PTT o fecha */
                ok &= !monitor_volta(t, 40);
                B(0x1533C) = 0;                                      /* a TX acabou, e o receptor ainda sintoniza */
                ok &= !monitor_volta(t, 6);
                ESTADO_RX = 2;
                ok &= monitor_volta(t, 1) && monitor_volta(t, 30);   /* volta, uma vez */
            }
            ok &= !monitor_volta(255, 10) && n_eventos == 2 + txs && eventos[n_eventos - 1] == 6 && !B(0x14BF1);
            ok &= !fab_curto && !fab_longo && !bipes;
        }
        zera(); visto = 0;                 /* solto com a TX no ar, ou com o receptor sintonizando: nao volta */
        for (int i = 0; i < 2; i++) {
            ESTADO_RX = 5;
            ok &= monitor_volta(t, 130);
            B(0x1533D) = 0; B(0x1533C) = 1; ESTADO_RX = 0;
            ok &= !monitor_volta(t, 40) && !monitor_volta(i ? t : 255, 10);
            B(0x1533C) = 0;
            ok &= !monitor_volta(255, 10);
            ESTADO_RX = 2;
            ok &= !monitor_volta(255, 30) && n_eventos == 1 + i && !B(0x14BF1);
        }
        zera(); visto = 0; ESTADO_RX = 5;  /* a TX que abriu outra tela no lugar: so quando ela fechar */
        ok &= monitor_volta(t, 130);
        B(0x1533D) = 0; B(0x1533C) = 1;
        ok &= !monitor_volta(t, 20);
        B(0x1533C) = 0; ESTADO_RX = 2; B(0x1533D) = 1;
        ok &= !monitor_volta(t, 20) && n_eventos == 1;
        B(0x1533D) = 0;
        ok &= monitor_volta(t, 5) && !monitor_volta(255, 10) && n_eventos == 3;
    }
    ESTADO_RX = 0;
    confere("o MONITOR segurado volta depois da TX, com o receptor pronto, tantas vezes quantas ela vier; solto nela, nao volta",
            ok && !n_seis);
    B(0x14BD7) = 0; B(0x14BD8) = 9; B(0x14BD9) = 6; B(0x14BDA) = 15;

    zera(); aperta(1, 20);
    confere("PF3 curto (SPECTRUM): o evento 36", n_eventos == 1 && eventos[0] == 36 && !fab_curto);
    zera(); aperta(1, 150);
    confere("PF3 segurado (SPECTRUM, o 15): o evento 36", n_eventos == 1 && eventos[0] == 36 && !fab_longo && !fab_curto);
    zera(); aperta(0, 2);
    confere("toque de 2 leituras (a fabrica nao aceita): nada", n_eventos == 0 && !fab_curto);
    zera();
    for (int i = 0; i < 30; i++) volta(i == 15 ? 255 : 0);
    for (int i = 0; i < 10; i++) volta(255);
    confere("rebote de uma leitura no meio do toque: um curto so", n_eventos == 1 && !fab_curto);
    zera();
    for (int i = 0; i < 20; i++) volta(0);
    for (int i = 0; i < 20; i++) volta(5);    /* o EXIT apertado sem soltar o PF2 */
    for (int i = 0; i < 10; i++) volta(255);
    confere("PF2 solto direto em outra tecla: o curto dele, e a outra segue para a fabrica",
            n_eventos == 1 && eventos[0] == 7 && fab_curto == 1);

    /* a lanterna e o QUICK ACCESS, so na tela principal */
    B(0x14BD7) = 10; B(0x14BD9) = 8;
    zera(); aperta(0, 20);
    confere("PF2 em FLASHLIGHT: acende, sem evento", lanternas == 1 && n_eventos == 0);
    zera(); aperta(1, 20);
    confere("PF3 em QUICK ACCESS: o evento 33", n_eventos == 1 && eventos[0] == 33);
    B(0x1533D) = 20;                       /* o espectro */
    zera(); aperta(0, 20); aperta(1, 20);
    confere("fora da tela principal, a lanterna e o QUICK ACCESS nao agem (e a fabrica nada)",
            lanternas == 0 && n_eventos == 0 && !fab_curto);
    B(0x14BD7) = 0;
    zera(); aperta(0, 20);
    confere("fora da tela principal, o RADIO vai (como a fabrica faria)", n_eventos == 1 && eventos[0] == 7);
    B(0x1533D) = 0;

    /* a trava, a luz, o menu, o alarme e a TX */
    B(0x14BD7) = 2; B(0x14BD9) = 4; B(0x14B87) = 1;
    zera(); aperta(0, 20); aperta(1, 20);
    confere("travado: o SCAN (28) so bipa, o NOAA (12) vai", n_eventos == 1 && eventos[0] == 12 && bipes == 1);
    B(0x14B87) = 0; B(0x15386) = 0;
    zera(); aperta(0, 20);
    confere("tela apagada: o primeiro toque so a acende, com o bipe", n_eventos == 0 && bipes == 1 && luzes == 1 &&
            acordes == 1 && B(0x15386) && !fab_curto);
    zera(); aperta(0, 20);
    confere("e o segundo age (o SCAN), e o tempo da luz recomeca", n_eventos == 1 && eventos[0] == 28 && luzes == 1 &&
            acordes == 1);
    ok = 1;
    for (int f = LAT_RADIO; f <= LAT_BANDA; f++) {       /* todas, no curto e no longo */
        B(0x14BD7) = bytes_pf[f];
        B(0x14BD8) = bytes_pf[f];
        for (int longo = 0; longo < 2; longo++) {
            B(0x15386) = 0;
            zera(); aperta(0, longo ? 150 : 20);
            ok &= !n_eventos && !lanternas && luzes == 1 && bipes == 1 && !fab_curto && !fab_longo;
            zera(); aperta(0, longo ? 150 : 20);
            ok &= n_eventos + lanternas == 1 && !bipes;
        }
    }
    confere("tela apagada: as 11 funcoes, no curto e no longo, so acendem no primeiro toque e agem no segundo", ok);
    B(0x14BD7) = 2; B(0x14BD8) = 11; B(0x15386) = 0;
    zera(); porta21[1] = 0;
    for (int i = 0; i < 150; i++) volta(0);
    ok = ptt_lateral() == 2;
    porta21[1] = 32;
    for (int i = 0; i < 10; i++) volta(255);
    confere("tela apagada: o PTTB segurado transmite de primeira, como o PTT", ok && !n_eventos && !bipes);
    B(0x14BD8) = 9;
    B(0x15386) = 1; B(0x1533D) = 1;
    zera(); aperta(0, 20);
    confere("no menu: a fabrica", n_eventos == 0 && fab_curto == 1);
    B(0x1533D) = 0;
    B(0xD4A8) = 0x5E; B(0xD4A9) = 0x20;    /* as 21 teclas, com o BJ-7800 no KEYPAD */
    ok = 1;
    for (int c = 0; c < 21 * 2 * 2 * 2 * 2; c++) {   /* o alarme no lugar ou no ar, com a trava, com a tela apagada, curta e longa */
        unsigned k = (unsigned)c % 21;

        B(0x14950) = 1; B(0x1533C) = c / 21 & 1; B(0x14B87) = c / 42 & 1; B(0x15386) = c / 84 & 1;
        zera(); visto = 0;
        ok &= alarme_volta(k, 2) && !n_eventos && !alarme_volta(k, c / 168 ? 150 : 20) && !alarme_volta(255, 10);
        ok &= n_eventos == 1 && eventos[0] == 4 && luzes == 1 && !lanternas && !bipes && !fab_curto && !fab_longo && !B(0x14BF1);
        ok &= !B(0x1533D) && B(0x7030) == 255;
        B(0x14950) = B(0x1533C) = B(0x14B87) = 0;
    }
    B(0xD4A8) = B(0xD4A9) = 0; B(0x15386) = 1;
    confere("no alarme: qualquer tecla o para (o evento 4), uma vez, com a trava ou a tela apagada, e nada mais faz", ok);
    ok = 1;
    for (unsigned t = 0; t < 2; t++) {     /* a que o ligou, segurada: so depois de soltar */
        B(0x14BD8) = 5; B(0x14BDA) = 14;
        zera(); visto = 0;
        for (int i = 0; i < 110; i++) volta(t);
        ok &= n_eventos == 1 && eventos[0] == 3;     /* a funcao SOS */
        visto = n_eventos; B(0x14950) = 1;
        ok &= alarme_volta(t, 300) && alarme_volta(255, 10) && n_eventos == 1;
        ok &= !alarme_volta(t, 20) && n_eventos == 2 && !alarme_volta(255, 10);
    }
    confere("no alarme: a tecla que o ligou segurada nao o para; solta e apertada de novo, para", ok);
    B(0x14BD8) = 9; B(0x14BDA) = 15;
    B(0x1533C) = 1;
    zera(); aperta(0, 20); aperta(0, 150);
    confere("transmitindo, o PF2: nada, nem a fabrica", n_eventos == 0 && !fab_curto && !fab_longo);
    B(0x1533C) = 0;

    /* o tom de chamada do PF3 e o DTMF na TX (v211) */
    static const int solta_antes[7] = {-20, -1, 0, 1, 2, 5, 15};
    ok = 1;
    for (int f = 0; f < 12 * 12 * 2 * 2 * 7; f++) {      /* as funcoes do PF3, curto e longo, o tempo e a ordem de soltar */
        B(0x14BD9) = bytes_pf[f % 12];
        B(0x14BDA) = bytes_longo[f / 12 % 12];
        keyer = f / 144 % 2;
        ok &= uma_tx(1, f / 288 % 2 ? 150 : 20, solta_antes[f / 576], 0);
    }
    keyer = 0;
    confere("transmitindo, o PF3: o tom enquanto apertado, qualquer que seja a funcao dele e a ordem de soltar, e a TX acaba",
            ok);
    ok = 1;
    for (int m = 0; m < 3; m++)
        for (int f = 0; f < 14; f++)
            ok &= uma_tx(1, f / 7 ? 150 : 20, solta_antes[f % 7], m);
    confere("transmitindo, o PF3 com a luz apagando ou a trava entrando no meio: o mesmo", ok);
    ok = 1;
    for (int k = 2; k < 18; k++)
        for (int m = 0; m < 3; m++)
            for (int f = 0; f < 14; f++)
                ok &= uma_tx((unsigned)k, f / 7 ? 150 : 20, solta_antes[f % 7], m);
    confere("transmitindo, o DTMF das 16 teclas da frente (o 1 tambem): o tom solta e a TX acaba, com a luz ou a trava no meio",
            ok);
    ok = 1;
    for (int k = 1; k < 18; k++)
        for (int f = 0; f < 14; f++)
            ok &= uma_tx((unsigned)k, f / 7 ? 150 : 20, solta_antes[f % 7], 3);
    confere("transmitindo com a tela apagada, o PF3 e as 16 da frente: o mesmo aperto acende a tela e toca o tom", ok);
    B(0x14BD8) = 11; B(0x15386) = 1;       /* o PTTB segurado nao prende a luz acesa */
    zera(); porta21[1] = 0;
    for (int i = 0; i < 110; i++) volta(0);
    B(0x1533C) = 1; B(0x15386) = 0; zera();
    for (int i = 0; i < 50; i++) volta(0);
    ok = ptt_lateral() == 2 && !luzes && !B(0x15386);
    porta21[1] = 32;
    for (int i = 0; i < 10; i++) volta(255);
    B(0x1533C) = 0; B(0x15386) = 1; B(0x14BD8) = 9;
    confere("transmitindo pelo PTTB, a tecla dele nao segura a tela acesa", ok);
    B(0x1533C) = B(0x14950) = TOM_NO_AR = 1;
    zera();
    for (int i = 0; i < 20; i++) volta(255);
    confere("no alarme, que tambem transmite, a guarda do tom nao manda nada (qualquer evento o pararia)", !n_eventos);
    B(0x1533C) = B(0x14950) = TOM_NO_AR = 0;
    zera();

    /* o PTTB e o PTTC, nos longos: o curto faz a funcao dele, e segurada a tecla transmite ate soltar */
    B(0x14BD7) = 6; B(0x14BD8) = 11; B(0x14BD9) = 4; B(0x14BDA) = 2;
    confere("ptt_lateral: com os dois no PTT e nada segurado, 0", ptt_lateral() == 0);
    zera(); porta21[1] = 0; aperta(0, 20); porta21[1] = 32;
    confere("PF2 rapido (SPECTRUM, com o PTTB no longo): o espectro, e sem TX",
            n_eventos == 1 && eventos[0] == 36 && ptt_lateral() == 0 && !fab_curto && !fab_longo);
    zera(); porta21[1] = 0;
    for (int i = 0; i < 95; i++) volta(0);
    ok = ptt_lateral() == 0;               /* antes do tempo do longo, nada */
    for (int i = 0; i < 100; i++) volta(0);
    ok &= ptt_lateral() == 2 && (B(0x14BF2) & 64);
    porta21[1] = 32;
    volta(255);
    ok &= ptt_lateral() > 1;               /* o rebote: segue */
    for (int i = 0; i < 10; i++) volta(255);
    confere("PF2 segurado (PTTB): nada antes do longo, o B do longo ate soltar (e 5 leituras), sem evento",
            ok && ptt_lateral() == 0 && !(B(0x14BF2) & 64) && n_eventos == 0 && !fab_curto && !fab_longo);
    zera(); aperta(1, 20);
    confere("PF3 rapido (NOAA, com o PTTC no longo): o NOAA, e sem TX", n_eventos == 1 && eventos[0] == 12);
    zera();
    for (int i = 0; i < 150; i++) volta(1);
    ok = ptt_lateral() == 3;
    for (int i = 0; i < 10; i++) volta(255);
    confere("PF3 segurado (PTTC): a C ate soltar", ok && ptt_lateral() == 0 && n_eventos == 0 && !fab_longo);
    B(0x1533D) = 1;                        /* no menu */
    zera(); aperta(0, 20);
    ok = fab_curto == 1 && n_eventos == 0;
    zera(); porta21[1] = 0;
    for (int i = 0; i < 150; i++) volta(0);
    ok &= ptt_lateral() == 2 && !fab_longo;
    porta21[1] = 32;
    for (int i = 0; i < 10; i++) volta(255);
    confere("no menu: o rapido e da fabrica, e o PTTB segurado transmite", ok);
    B(0x1533D) = 0;
    B(0x14BD8) = 4;                        /* o NOAA no PF2 LONG */
    zera(); aperta(0, 150);
    confere("PF2 LONG em NOAA: o NOAA uma vez, no tempo do longo, e sem TX",
            n_eventos == 1 && eventos[0] == 12 && !(B(0x14BF2) & 64));
    B(0x14BDA) = 0;
    confere("ptt_lateral: sem nenhum no PTT, 0", ptt_lateral() == 0);
    B(0x14BF2) = 3;
    B(0x14BD8) = 11;
    zera(); porta21[1] = 0;
    for (int i = 0; i < 150; i++) volta(0);
    porta21[1] = 32;
    for (int i = 0; i < 10; i++) volta(255);
    confere("o PTT poe e tira o bit 6 sem tocar nos da tela MESSAGES", !(B(0x14BF2) & 64) && (B(0x14BF2) & 3) == 3);
    B(0x14BF2) = 0;

    /* a letra (gancho_tx_abc, que a ida do PTT chama desde a v201 tambem com o MULTI WATCH em OFF): a vigia que nao
     * existe cai no PTT do radio (v202), o TX SIDE, e sem a dele (ou em OFF) o lado em evidencia */
    B(0x14BD8) = 11; B(0x14BDA) = 2; B(0x14B7F) = 0;
    vigia_falsa.modo = WATCH_DUAL;
    B(0x14BF2) = 64; porta21[1] = 0;
    ok = gancho_tx_abc() == 2;
    porta21[1] = 32;
    ok &= gancho_tx_abc() == 0;            /* o PTTC, sem a C: o PTT do radio, com o TX SIDE em OFF */
    B(0x14BF2) = 0;
    ok &= gancho_tx_abc() == 0;            /* o PTT do radio, com o TX SIDE em OFF: o lado em evidencia */
    confere("DUAL: o PTTB no B, e o PTTC sem a C e o PTT do radio no TX SIDE (OFF: o lado em evidencia)", ok);
    B(0x14B7F) = 1;
    ok = gancho_tx_abc() == 1;
    B(0x14BF2) = 64;
    ok &= gancho_tx_abc() == 1;            /* o PTTC, sem a C: o TX SIDE em A */
    B(0x14BF2) = 0; B(0x14B7F) = 2;
    ok &= gancho_tx_abc() == 2;
    B(0x14B7F) = 3;
    ok &= gancho_tx_abc() == 0;            /* no DUAL nao ha a C: o lado em evidencia */
    B(0x14BF2) = 64; porta21[1] = 0;
    ok &= gancho_tx_abc() == 2;            /* o PTTB segurado ganha do TX SIDE */
    porta21[1] = 32; B(0x14BF2) = 0;
    confere("DUAL: o PTT do radio no TX SIDE (A, B; a C no lado em evidencia), o PTTB no B e o PTTC no TX SIDE", ok);
    vigia_falsa.modo = WATCH_SINGLE;
    ok = gancho_tx_abc() == 0;             /* o TX SIDE em C */
    B(0x14B7F) = 2;
    ok &= gancho_tx_abc() == 0;
    B(0x14B7F) = 1;
    ok &= gancho_tx_abc() == 1;
    B(0x14BF2) = 64; porta21[1] = 0;
    ok &= gancho_tx_abc() == 1;            /* o PTTB, sem o B: o TX SIDE em A */
    B(0x14B7F) = 0;
    ok &= gancho_tx_abc() == 0;
    porta21[1] = 32;
    ok &= gancho_tx_abc() == 0;
    B(0x14BF2) = 0;
    confere("SINGLE: o TX SIDE em A no A, em B, C ou OFF no lado em evidencia; o PTTB e o PTTC no TX SIDE", ok);
    vigia_falsa.modo = WATCH_DUAL;
    B(0x14BD8) = 0; B(0x14BDA) = 0; B(0x14B7F) = 2;
    confere("DUAL sem PTT nas laterais: o TX SIDE de antes (B)", gancho_tx_abc() == 2);
    B(0x14B7F) = 0;
    confere("DUAL sem PTT nas laterais e TX SIDE OFF: o lado da tela", gancho_tx_abc() == 0);
    B(0x14BDA) = 2;
    B(0x14BF2) = 64;
    confere("so o PTTC no PTT: segurado, a C (no DUAL, o PTT do radio)", ptt_lateral() == 3 && gancho_tx_abc() == 0);
    B(0x14BF2) = 0;

    B(0x14BD8) = 11; B(0x14BDA) = 2;
    vigia_falsa.modo = WATCH_TRIPLE;
    vigia_falsa.c_no_b = 0;
    terceira_falsa = 5;
    B(0x14BF2) = 64; porta21[1] = 0;
    ok = gancho_tx_abc() == 2;             /* o B esta no lado B */
    porta21[1] = 32;
    B(0x15384) = 0; B(0x15E04) = 0; trocas = 0;
    ok &= gancho_tx_abc() == 0 && B(0x15384) == (TX_TERCEIRA | TX_TROCOU) && trocas == 1 && B(0x15E04) == 1;
    confere("TRIPLE com o B no lado B: o PTTB no B; o PTTC pela terceira, trocando ao lado B", ok);
    confere("a troca a caminho da terceira com a tela calada (TX_CALA, v203)", marca_na_troca == TX_CALA);
    vigia_falsa.c_no_b = 1;
    ok = gancho_tx_abc() == 2;             /* a C esta no lado B */
    B(0x15384) = 0; B(0x15E04) = 1; trocas = 0;
    porta21[1] = 0;
    ok &= gancho_tx_abc() == 0 && B(0x15384) == TX_TERCEIRA && trocas == 0;
    porta21[1] = 32;
    confere("TRIPLE com a C no lado B: o PTTC no B; o PTTB pela terceira, ja no lado B", ok);
    B(0x15384) = 0; B(0x14BF2) = 0;
    ok = gancho_tx_abc() == 0;             /* o TX SIDE em OFF: o lado em evidencia, com o PTTB e o PTTC nas laterais */
    B(0x14B7F) = 1;
    ok &= gancho_tx_abc() == 1;
    B(0x14B7F) = 2;                        /* com a C no lado B, o B e a terceira */
    terceira_falsa = 0xFFFF; trocas = 0;
    ok &= gancho_tx_abc() == 0 && trocas == 0 && B(0x15384) == 0;
    B(0x14B7F) = 1; B(0x14BF2) = 64; porta21[1] = 0;
    ok &= gancho_tx_abc() == 1 && trocas == 0 && B(0x15384) == 0;   /* o PTTB, terceira sem canal: o TX SIDE em A */
    porta21[1] = 32; B(0x14BF2) = 0;
    terceira_falsa = 5; B(0x14B7F) = 0;
    confere("TRIPLE: o PTT do radio no TX SIDE (OFF, o lado em evidencia); a terceira sem canal cai no PTT do radio", ok);

    /* a TX recusada (v203): a troca fica ate o PTT soltar */
    B(0x1533C) = 2; B(0x15384) = 1; voltas = 0; ptt_solto = 0;
    gancho_tx_recusada(0);
    ok = voltas == 0 && B(0x15384) == 1 && B(0x1533C) == 2;
    ptt_solto = 1;
    gancho_tx_recusada(0);
    ok &= voltas == 1 && B(0x15384) == 0 && B(0x1533C) == 0;
    B(0x1533C) = 2; ptt_solto = 1;
    gancho_tx_recusada(0);
    ok &= voltas == 1 && B(0x1533C) == 0;
    confere("TX recusada: o lado da TX fica com o PTT apertado, e volta (uma vez) quando ele solta", ok);
    ptt_solto = 0;

    /* a passagem do PTT antigo para o longo (bancos.c, na partida e nos ajustes pelo cabo) */
    B(0x14BD7) = 7; B(0x14BD8) = 4; B(0x14BD9) = 3; B(0x14BDA) = 0;
    laterais_migra();
    ok = B(0x14BD7) == 0 && B(0x14BD8) == 11 && B(0x14BD9) == 3 && B(0x14BDA) == 0;
    B(0x14BD7) = 11; B(0x14BD9) = 11; B(0x14BDA) = 8;
    laterais_migra();
    ok &= B(0x14BD7) == 0 && B(0x14BD8) == 11 && B(0x14BD9) == 0 && B(0x14BDA) == 2;
    B(0x14BD7) = 6; B(0x14BD8) = 9; B(0x14BD9) = 4; B(0x14BDA) = 15;
    laterais_migra();
    ok &= B(0x14BD7) == 6 && B(0x14BD8) == 9 && B(0x14BD9) == 4 && B(0x14BDA) == 15;
    confere("o PTTB de fabrica e o PTT curto da previa vao ao longo; o resto fica", ok);

    /* as teclas do KSUN HF123D (v207) e a BAND do BJ-7800 (v210) */
    B(0x14BD8) = 9; B(0x14BDA) = 0;
    static const u8 novas[6][3] = {{18, 0, 30}, {18, 1, 33}, {19, 0, 31}, {19, 1, 36}, {20, 0, 26}, {20, 1, 12}};
    B(0xD4A8) = 0x5E; B(0xD4A9) = 0x20;
    ok = 1;
    for (int i = 0; i < 6; i++) {
        zera(); aperta(novas[i][0], novas[i][1] ? 150 : 20);
        ok &= n_eventos == 1 && eventos[0] == novas[i][2] && !fab_curto && !fab_longo && !bipes;
    }
    confere("teclas a mais: a A/B da o 30 e segurada o 33, a VFO/MR o 31 e o 36, a BAND o 26 e o 12, uma vez, e a "
            "fabrica nada", ok);
    ok = 1;
    for (int i = 0; i < 6; i++) {
        B(0x15386) = 0;
        zera(); aperta(novas[i][0], novas[i][1] ? 150 : 20);
        ok &= !n_eventos && bipes == 1 && luzes == 1 && B(0x15386);
        B(0x14B87) = 1;
        zera(); aperta(novas[i][0], novas[i][1] ? 150 : 20);
        ok &= n_eventos == (i == 5) && bipes == (i != 5);  /* o NOAA (12) passa pela trava, como nas laterais */
        B(0x14B87) = 0;
        B(0x1533C) = 1;
        zera(); aperta(novas[i][0], novas[i][1] ? 150 : 20);
        ok &= !n_eventos && !bipes;
        B(0x1533C) = 0;
        B(0x1533D) = 1;
        zera(); aperta(novas[i][0], novas[i][1] ? 150 : 20);
        ok &= n_eventos == (i != 1) && !fab_curto;       /* no menu, o evento segue, menos o QUICK ACCESS */
        B(0x1533D) = 0;
    }
    confere("teclas a mais: a tela apagada so acende, a trava so bipa, a TX nada, e o menu recebe o evento", ok);
    /* a TX que comeca com a tecla ja segurada, e a tecla solta direto noutra */
    zera();
    for (unsigned t = 18; t <= 20; t++) {
        for (int i = 0; i < 30; i++) volta(t);
        B(0x1533C) = 1;
        for (int i = 0; i < 100; i++) volta(t);
        B(0x1533C) = 0;
        for (int i = 0; i < 10; i++) volta(255);
        for (int i = 0; i < 20; i++) volta(t == 20 ? 18 : t + 1);
        for (int i = 0; i < 20; i++) volta(5);
        for (int i = 0; i < 10; i++) volta(t);
        for (int i = 0; i < 10; i++) volta(255);
    }
    confere("teclas a mais: em nenhum caso a fabrica le as tabelas alem das 18 entradas", !fab_fora);

    u8 ev[2] = {0, 0};
    static const u8 troca[256] = {[31] = 255, [36] = 28, [33] = 7, [28] = 34};
    ok = 1;
    for (int teclado = 0; teclado < 3; teclado++)
        for (int tela = 0; tela < 24; tela++)
            for (int tx = 0; tx < 3; tx++)
                for (int digitos = 0; digitos < 2; digitos++)
                    for (int e = 0; e < 256; e++) {
                        int esperado = e;

                        B(0xD4A9) = (u8)(teclado << 4 | 2);
                        B(0x1533D) = (u8)tela; B(0x1533C) = (u8)tx; B(0x14A35) = (u8)digitos;
                        if (teclado && !tx && tela != 1) {
                            if (troca[e])
                                esperado = troca[e];
                            if (e == 18 && !tela && !digitos)
                                esperado = 34;
                        }
                        ev[1] = (u8)e;
                        n_eventos = 0;
                        ksun_evento(ev);
                        ok &= n_eventos == 1 && eventos[0] == esperado;
                    }
    confere("KEYPAD: com o BJ-8300, no menu e na TX nenhum evento muda; no HF123D e no BJ-7800, so os seis da tabela", ok);
    B(0xD4A8) = 0; B(0xD4A9) = 0x10; B(0x1533D) = B(0x1533C) = B(0x14A35) = 0;
    ev[1] = 31; n_eventos = 0;
    ksun_evento(ev);
    confere("KEYPAD: sem a marca da copia dos ajustes, o do BJ-8300", eventos[0] == 31);

    /* o manipulador de Morse (v210): o PF3 curto e o TX QSK, na tela principal */
    B(0x14BD9) = 4; B(0x14BDA) = 15; B(0x15386) = 1; keyer = 1;
    zera(); aperta(1, 20);
    confere("QSK: o PF3 curto liga, uma vez, no lugar da funcao dele", qsk == 1 && qsk_redraws == 1 && !n_eventos && !fab_curto);
    paddles = 2;
    zera(); aperta(1, 20);
    confere("QSK: com uma palheta apertada nada muda", qsk == 1 && qsk_redraws == 1 && !n_eventos);
    paddles = 0;
    zera(); aperta(1, 20);
    confere("QSK: o segundo toque desliga", qsk == 0 && qsk_redraws == 2);
    zera(); aperta(1, 150);
    confere("QSK: segurado, o PF3 faz a funcao do PF3 LONG", qsk == 0 && n_eventos == 1 && eventos[0] == 36);
    B(0x15386) = 0;
    zera(); aperta(1, 20);
    ok = !qsk && bipes == 1 && luzes == 1 && B(0x15386);
    zera(); aperta(1, 20);
    confere("QSK: com a tela apagada, o primeiro toque so a acende, e o segundo liga", ok && qsk == 1);
    B(0x14B87) = 1;
    zera(); aperta(1, 20);
    confere("QSK: com a trava, so o bipe", qsk == 1 && bipes == 1 && !n_eventos);
    B(0x14B87) = 0;
    confere("QSK: transmitindo (a voz do app e das laterais), o PF3 e o tom de chamada, e o QSK nao muda",
            uma_tx(1, 20, 0, 0) && qsk == 1 && !bipes);
    keyer = 0;
    zera(); aperta(1, 20);
    confere("QSK: com o manipulador em OFF, o PF3 curto e o dele", qsk == 1 && n_eventos == 1 && eventos[0] == 12);

    printf(falhas ? "%d teste(s) falharam\n" : "todos os testes passaram\n", falhas);
    return falhas != 0;
}
'''

with tempfile.TemporaryDirectory() as pasta:
    fonte = os.path.join(pasta, 'teste.c')
    exe = os.path.join(pasta, 'teste.exe')
    open(fonte, 'w', encoding='utf-8').write(C)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-Wall', '-Wno-unused-function', fonte, '-o', exe],
                   check=True)
    sys.exit(subprocess.run([exe]).returncode)
