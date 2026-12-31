"""Confere no PC o manipulador de Morse (v210; docs/engenharia-reversa.md, secao 72): o que cada PTT, as laterais, o VOX, a
lanterna e o alarme fazem com ele ligado e desligado, em cada tela.

As rotinas saem dos proprios fontes: a ida do PTT, os ganchos dela e a lanterna (mensagem.c), o ptt_c e as palhetas
(remoto.c), as laterais (rapido.c), os ajustes (ajustes.c) e a letra do TX SIDE (bancos.c). Elas rodam sobre a ida do PTT,
o inicio da TX e a parada da busca de fabrica, imitadas como estao no desmontado (0x01E43E8A, 0x01E41022 e 0x01E46ED2).
Confere:
  1. desligado: em toda tela, o PTT do radio, o do app e o VOX fazem o mesmo que a ida de fabrica sem os ganchos, e o PTTB,
     o PTTC e o PF3 seguem os de antes;
  2. ligado: o PTT do radio nunca comeca a voz, com o QSK ligado ou nao; ele fecha o menu, a busca, o espectro e o resto,
     sai do radio AM/FM e para o alarme, e a palheta so vale depois de soltar; e o mesmo no QUICK ACCESS, na SIGNAL INFO
     e na WATERFALL, que tem laco proprio (v213);
  3. ligado: o PTTC e o PTT do app seguem voz, e o VOX nao;
  4. a palheta toca so no alto-falante no treino, e com o QSK vai ao ar no lado do TX SIDE, que volta no fim;
  5. o SEND sai no lado do TX SIDE, com o menu fechado antes da troca, e o ack no lado que recebeu;
  6. a lanterna acesa: o PTT e o PF2 a apagam, e as palhetas nao valem; e o PF2 para o alarme (v213);
  7. a partida, o RESET e os ajustes pelo cabo desligam o TX KEYER e o TX QSK, e o resto fica;
  8. a mensagem que foi ao ar so vai ao historico com a portadora fora do ar, uma vez, e a palheta espera.
Roda antes os dois testes em C do PR 6 (test_keyer.c, a escolha dos elementos, e test_morse_ble.c, o texto pelo Bluetooth).
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_manipulador.py
"""
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RAIZ, 'firmware', 'src')


def fonte(nome):
    return open(os.path.join(SRC, nome), encoding='utf-8').read()


def pedaco(texto, de, ate):
    i = texto.index(de)
    return texto[i:texto.index(ate, i)]


mensagem, remoto, rapido, ajustes, bancos = map(fonte, ('mensagem.c', 'remoto.c', 'rapido.c', 'ajustes.c', 'bancos.c'))
mensagem = re.sub(r'\bBIPE\b', 'BIPE_TOCA', mensagem)     # la, o b[0x14924]; no rapido.c, a rotina que bipa
cabecas = fonte('rapido.h') + fonte('iambic.h') + fonte('teclado.h')

partes = [
    pedaco(ajustes, 'struct extra {', 'typedef char confere_extra'),
    pedaco(ajustes, 'struct ram_extra {', 'typedef char confere_ram'),
    '#define EXTRA (*(volatile struct ram_extra *)(ram + 0xD4A8))\n#define MAGIA 0x5Eu\n',
    pedaco(ajustes, 'enum { SQL_NORMAL', '/* O registro chegou pelo cabo'),
    pedaco(ajustes, '/* Um campo do registro mudou', '/* A WATERFALL (medidores.c'),
    pedaco(remoto, '#define REM ', '/* A soma de n bytes'),
    pedaco(remoto, 'static const u32 portas_falsas', '/* O inicio da TX (0x01E41212'),
    pedaco(mensagem, 'static NO_FIM unsigned keyer_mode(void)', '#define ITEM_CALLSIGN'),
    pedaco(mensagem, '/* A lanterna de tela (v152', '/* O QUICK ACCESS (v198'),
    pedaco(mensagem, '/* v210: fechar o que esta na tela', '/* v210: a conversa do Tempra Link'),
    re.search(r'struct vigia \{.*?\n\};', bancos, re.S).group(0) + '\n',
    ''.join(re.search(r'^#define %s\b.*$' % n, bancos, re.M).group(0) + '\n'
            for n in ('WATCH_DUAL', 'WATCH_SINGLE', 'WATCH_TRIPLE', 'LADO_B', 'TX_TROCA', 'TX_TERCEIRA', 'TX_NO_B',
                      'TX_TROCOU', 'TX_CALA', 'TX_ABC')),
    '@IMITA@',
    pedaco(bancos, 'NA_LIVRE_COD static unsigned tx_lado(', 'NA_LIVRE_COD void gancho_tx_desarma'),
    pedaco(mensagem, '/* v210: o TX SIDE em evidencia', 'static NO_FIM void keyer_play_locally(unsigned paddles);'),
    pedaco(mensagem, 'void gancho_ida_ptt(void)', 'static unsigned play_morse_message'),
    pedaco(rapido, '/* As laterais (v200', '/* O evento das teclas da frente'),
]
bloco = '\n'.join(partes)
bloco = re.sub(r'\(\*\(volatile (u8|u16|u32) \*\)0x(000[01][0-9A-Fa-f]{4})u?\)', r'RAM(\1, 0x\2)', bloco)
assert bloco.count('(volatile u8 *)0x0000716C') == 1                               # o nome do Bluetooth (ajustes.c)
bloco = bloco.replace('(volatile u8 *)0x0000716C', '(volatile u8 *)(ram + 0x716C)')
bloco = bloco.replace('@IMITA@', r'''
static struct vigia vigia_falsa;
static unsigned terceira_falsa = 0xFFFF;
#define le_vigia(v) (*(v) = vigia_falsa)
static unsigned terceira_de(const struct vigia *v) { (void)v; return terceira_falsa; }
''')

C = r'''
#include <stdio.h>
#include <string.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef short s16;
static u8 ram[0x20000];
#define RAM(tipo, endereco)  (*(volatile tipo *)(ram + ((endereco) & 0x1FFFF)))
#define FIRMWARE(nome, endereco)  typedef int fw_##nome
#define B(a)                 RAM(u8, a)
#define NO_FIM
#define NO_TEMPRA
#define NA_LIVRE_COD
#define NOS_MORTOS(n)
#define SETOR_EXTRA          0xDC000u
#define TIQUE_MS             RAM(u32, 0x00014810)
#define PELO_BLE             RAM(u8, 0x000153A0)
#define MODO_TELA            RAM(u8, 0x0001533D)
#define TX_ESTADO            RAM(u8, 0x0001533C)
#define ALARME               RAM(u8, 0x00014950)
#define BIPE_TOCA            RAM(u8, 0x00014924)
#define ESTADO_MSG           RAM(u8, 0x00014BF0)
#define TECLA_PRESA          RAM(u8, 0x00014BF1)
#define TX_SIDE              RAM(u8, 0x00014B7F)
#define ESTADO_RX            RAM(u8, 0x00015367)
#define KEYER_CW_BIAS        RAM(u8, KEYER_CW_BIAS_ADDR)
#define PTT_SOLTO()          (RAM(u32, 0x001E5004) & 0x1000)
#define ARMADO_MORSE   'M'
#define ARMADO_APRS    'A'
#define ARMADO_ACK     'K'
#define NO_AR(e)       ((e) | 0x20)
#define ARMADO(e)      ((e) == ARMADO_MORSE || (e) == ARMADO_APRS || (e) == ARMADO_ACK)
#define TECLA_EXIT     5u
#define TECLA_PF2      0u
#define TECLA_PF3      1u
#define VALOR          RAM(u16, 0x00014BFC)
unsigned keyer_active(void);
#include "morse_ble.h"
''' + cabecas + r'''
static u8 chip[32];
static int tem_registro;
int le_registro(u32 setor, void *d, unsigned n)
{
    (void)setor;
    if (tem_registro)
        memcpy(d, chip, n);
    else
        memset(d, 0, n);
    return tem_registro;
}
void grava_registro(u32 setor, void *d, unsigned n) { (void)setor; memcpy(chip, d, n); tem_registro = 1; }
void BLE_ANUNCIA(unsigned liga) { (void)liga; }

/* o radio imitado: o PF2, o que cada rotina de fabrica fez */
static u32 porta12[2], porta21[2] = {0, 32};
static volatile u32 *PORTA(unsigned n) { porta12[1] = RAM(u32, 0x001E5004); return n == 21 ? porta21 : porta12; }
static int voz, conteudo, local_, trocas, menu_fechado_no_lado, eventos[16], n_eventos, bipes, acesa, lado_da_tx, redesenhos;
static unsigned ble_pede, sem_ganchos;     /* sem_ganchos: a ida de fabrica, como na V4.7T */
void TROCA_AB(unsigned r0);
void POSTA_EVENTO(const u8 *e)
{
    eventos[n_eventos++ & 15] = e[1];
    if (ALARME == 1 && (e[1] == 3 || e[1] == 4))   /* o tratador, 0x01E4B734 */
        ALARME = TX_ESTADO = 0;
}
void BIPE(unsigned n) { (void)n; bipes++; }
void LUZ_ABR(void) { B(0x15386) = 1; }
void ESPERA_2MS(unsigned n) { TIQUE_MS += 2 * n; }
void ACORDA(void) {}
void lanterna_acende(void) { acesa++; B(0x14BDA) |= 0x80; }
void redraw_keyer_status(void) { redesenhos++; }
unsigned ble_morse_start(void) { unsigned v = ble_pede; ble_pede = 0; if (v) ESTADO_MSG = BLE_MORSE_TX; return v; }
static void MENU_FECHA(void);
static void INICIO_TX(void);
static void IDA_PTT(void);
static void keyer_play_locally(unsigned paddles);
static void FECHA_TELAS(unsigned r0);
static int guardadas[2];
static void guarda_enviada(unsigned morse) { guardadas[morse]++; }
''' + bloco + r'''
#undef BIPE
static void lanterna(unsigned liga) { if (!liga) { acesa = 0; B(0x14BDA) = 8; } }
void TROCA_AB(unsigned r0) { (void)r0; trocas++; LADO_B ^= 1; }

/* 0x01E3C29C: grava o lado em evidencia e zera o modo; fora do menu, nada */
static void MENU_FECHA(void)
{
    if (MODO_TELA != 1)
        return;
    MODO_TELA = 0;
    menu_fechado_no_lado = LADO_B;
}

/* 0x01E40768: o modo 4, o espectro, a busca do NOAA, o SCAN QT, o radio e o menu */
static void FECHA_TELAS(unsigned r0)
{
    unsigned m = MODO_TELA;

    (void)r0;
    if (m == 4 || m == 20 || m == 11 || m == 17 || m == 2)
        MODO_TELA = 0;
    else
        MENU_FECHA();
}

/* 0x01E41022 */
static void INICIO_TX(void)
{
    if (MODO_TELA == 7)
        MODO_TELA = 0;
    if (MODO_TELA == 2) {
        MODO_TELA = 0;
        return;
    }
    FECHA_TELAS(0);
    if (MODO_TELA == 3 && BUSCA_PASSO != 4) {
        MODO_TELA = 0;
        BUSCA_PASSO = 0;
        return;
    }
    TX_ESTADO = 1;
    lado_da_tx = LADO_B;
    if (ESTADO_MSG)
        conteudo++;                        /* a TX e do conteudo: o Morse, o APRS, a palheta */
    else
        voz++;
}

/* 0x01E43E8A */
static void IDA_PTT(void)
{
    volatile u32 *p;
    unsigned t;

    if ((TX_ESTADO == 1 && ALARME != 1) || TX_ESTADO == 2)
        return;
    p = ptt_c(12);
    if (p && (p[1] & 0x1000))
        return;
    if (ALARME == 1)
        ALARME = TX_ESTADO = 0;
    if (BIPE_TOCA)
        return;
    if (MODO_TELA == 1)
        MENU_FECHA();
    t = sem_ganchos ? gancho_tx_abc() : gancho_ida_abc();
    if (t && t - 1 != LADO_B) {
        if (!TX_TROCA)
            TROCA_AB(0);
        TX_TROCA = 1;
    }
    LUZ_ABR();
    if (sem_ganchos)
        INICIO_TX();
    else
        gancho_ida_voz();
}

/* o fim da TX (0x01E473DC) */
static void fim_da_tx(void)
{
    TX_ESTADO = 0;
    ESTADO_MSG = 0;
    if (TX_TROCA)
        TROCA_AB(0);
    TX_TROCA = 0;
}

static void keyer_play_locally(unsigned paddles) { local_ += paddles != 0; }

/* uma volta do laco: o passo da busca, as teclas e a ida do PTT */
static unsigned crua = 255;
static void volta(void)
{
    unsigned k = crua;

    TIQUE_MS += 10;
    if (MODO_TELA == 3 && BUSCA_PASSO == 5) {      /* 0x01E46ED2 */
        MODO_TELA = 0;
        BUSCA_PASSO = 0;
    }
    B(0x146F2) = B(0x146F1);
    B(0x146F1) = B(0x146F0);
    if (k == TECLA_PF2 && keyer_active())          /* as linhas do gancho_teclas */
        k = 255;
    k = lateral_ptt(k);
    if (TECLA_PRESA) {
        TECLA_PRESA = k == 255 ? TECLA_PRESA - 1 : (TECLA_PRESA & (PRESA_MONITOR | PRESA_VOLTA)) + 5;
        k = 255;
    }
    if (lanterna_tecla(k) || laterais_tecla(k))
        k = 255;
    B(0x146F0) = (u8)k;
    if (B(0x146F1) == k && B(0x146F2) == k) {      /* a aceitacao de fabrica */
        if (k == 255) {
            B(0x7030) = 255;
            B(0x14680) = 0;
        } else if (B(0x7030) == 255) {
            B(0x7030) = (u8)k;
            B(0x14680) = 1;
        } else {
            B(0x14680)++;
        }
    }
    gancho_ida_ptt();
}

static void voltas(int n) { while (n--) volta(); }
static void ptt(int apertado) { RAM(u32, 0x001E5004) = apertado ? 0 : 0x1000; }
static void pf2(int apertado) { porta21[1] = apertado ? 0 : 32; crua = apertado ? 0 : 255; }

/* o PTT do app pelo Bluetooth: o bit 5 do REM, com o carimbo em dia */
static void app(int apertado)
{
    PELO_BLE = 1;
    B(0x14BEE) = apertado ? 32 : 0;
    B(0x14BED) = TIQUE_MS >> 6 & 31;
}

/* O radio na tela m, com o manipulador no modo k e o QSK q, tudo solto. */
static void poe(unsigned m, unsigned k, unsigned q)
{
    memset(ram, 0, sizeof ram);
    tem_registro = 0;
    memset(&vigia_falsa, 0, sizeof vigia_falsa);
    vigia_falsa.modo = WATCH_DUAL;
    terceira_falsa = 0xFFFF;
    extra_carrega();
    RAM(u16, 0x14BFC) = (u16)k;
    keyer_set_mode();
    RAM(u16, 0x14BFC) = (u16)q;
    keyer_set_qsk();
    ptt(0);
    pf2(0);
    B(0x146F0) = B(0x146F1) = B(0x146F2) = B(0x7030) = 255;
    B(0x15386) = 1;
    B(0x14BD9) = 4;                        /* o PF3 curto em NOAA */
    B(0x14BDA) = 15;                       /* o PF3 LONG em SPECTRUM */
    voz = conteudo = local_ = trocas = n_eventos = bipes = acesa = redesenhos = guardadas[0] = guardadas[1] = 0;
    lado_da_tx = menu_fechado_no_lado = -1;
    voltas(3);
    MODO_TELA = (u8)m;
    BUSCA_PASSO = m == 3 ? 1 : 0;
    voltas(1);
}

static int falhas;
static void confere(const char *nome, int ok)
{
    printf("%s: %s\n", nome, ok ? "ok" : "FALHOU");
    falhas += !ok;
}

int main(void)
{
    static const u8 telas[] = {0, 1, 2, 3, 4, 7, 11, 17, 20};
    unsigned i, k, q, m;
    int ok, ok2, ok3;
    u8 antes[sizeof ram];

    /* 1. desligado: a RAM inteira e as contas iguais as da ida de fabrica sem os ganchos */
    ok = ok2 = 1;
    for (i = 0; i < sizeof telas; i++)
        for (k = 0; k < 4; k++)                                     /* o TX SIDE */
            for (q = 0; q < 6; q++) {                               /* o PTT do radio e o do app, em cada lado; a busca que avanca */
                int v[2];

                for (sem_ganchos = 2; sem_ganchos--;) {
                    poe(telas[i], KEYER_OFF, 0);
                    TX_SIDE = (u8)k; LADO_B = q >> 1 & 1;
                    if (q > 3 && telas[i] == 3)
                        BUSCA_PASSO = 4;
                    if (q & 1)
                        app(1);
                    else
                        ptt(1);
                    volta();
                    v[sem_ganchos] = voz;
                    if (sem_ganchos)
                        memcpy(antes, ram, sizeof ram);
                }
                sem_ganchos = 0;
                ok &= v[0] == v[1] && !memcmp(antes, ram, sizeof ram) && !conteudo && !local_;
                ok2 &= v[0] == (telas[i] != 2 && (telas[i] != 3 || q > 3));
            }
    confere("desligado: o PTT do radio e o do app fazem o mesmo que na ida de fabrica, em toda tela", ok);
    confere("desligado: e comecam a voz, menos no radio AM/FM e na busca, de onde so saem", ok2);
    ok = 1;
    for (i = 0; i < sizeof telas; i++) {
        poe(telas[i], KEYER_OFF, 0);
        INICIO_TX();
        k = voz;
        poe(telas[i], KEYER_OFF, 0);
        gancho_vox();
        ok &= voz == (int)k;
    }
    confere("desligado: o VOX tambem", ok);
    poe(0, KEYER_OFF, 0);
    B(0x14BD8) = PF_PTT; B(0x14BDA) = PF3_LONGO_PTT; TX_SIDE = 1;
    pf2(1); voltas(120);
    ok = voz == 1 && lado_da_tx == 1 && trocas == 1;                /* o PTTB, no B */
    fim_da_tx();
    pf2(0); voltas(10);
    crua = 1; voltas(120);
    ok &= voz == 2 && lado_da_tx == 0;                              /* o PTTC sem a C: o TX SIDE em A */
    confere("desligado: o PTTB no B e o PTTC, como antes", ok);
    poe(0, KEYER_OFF, 0);
    crua = 1; voltas(20); crua = 255; voltas(5);
    confere("desligado: o PF3 curto faz a funcao dele", n_eventos == 1 && eventos[0] == 12 && !redesenhos);

    /* 2. ligado: o PTT do radio nunca e voz */
    ok = ok2 = ok3 = 1;
    for (i = 0; i < sizeof telas; i++)
        for (k = KEYER_A; k <= KEYER_B; k++)
            for (q = 0; q < 2; q++) {
                m = telas[i];
                poe(m, k, q);
                ptt(1); voltas(30);
                ok &= voz == 0;
                ok2 &= MODO_TELA == (m == 7 ? 7 : 0);
                if (m)                                              /* segurada, a palheta que fechou a tela nao vale */
                    ok3 &= !conteudo && !local_;
                ptt(0); voltas(5);
                if (m && m != 7) {                                  /* solta e apertada de novo, vale */
                    ptt(1); voltas(1);
                    ok3 &= q ? conteudo == 1 && !local_ : !conteudo && local_ == 1;
                }
            }
    confere("ligado: o PTT do radio nunca comeca a voz, em nenhuma tela, com o QSK ligado ou nao", ok);
    confere("ligado: ele fecha o menu, o radio, a busca, o espectro, o NOAA e o SCAN QT (a caixa do DTMF fica)", ok2);
    confere("ligado: a palheta que fechou uma tela so vale depois de soltar", ok3);
    ok = ok2 = 1;
    for (k = KEYER_OFF; k <= KEYER_B; k++)                          /* v213: a tela com laco proprio, e a volta ao principal */
        for (q = 0; q < 2; q++)
            for (m = 0; m < 2; m++) {                               /* a do QUICK ACCESS (o modo 0) e as da TOOLS (o menu) */
                poe(m, k, q);
                ok &= !ptt_fecha();
                ptt(1);
                ok &= ptt_fecha() == 1;
                voltas(30);
                if (!k) {
                    ok2 &= voz == 1 && !conteudo && !local_;
                    continue;
                }
                ok &= !voz && !conteudo && !local_ && MODO_TELA == 0;
                ptt(0); voltas(5); ptt(1); volta();
                ok &= !voz && (q ? conteudo == 1 && !local_ : !conteudo && local_ == 1);
            }
    confere("ligado: o PTT que fechou o QUICK ACCESS ou uma tela da TOOLS nada bate; solto e apertado, vale", ok);
    confere("desligado: esse PTT transmite em seguida, uma vez", ok2);
    ok = 1;
    for (i = 0; i <= 5; i++) {                                      /* a busca em qualquer passo */
        poe(3, KEYER_B, 1);
        BUSCA_PASSO = i;
        ptt(1); volta(); ptt(0); voltas(2);
        ok &= !voz && !conteudo && MODO_TELA == 0;
    }
    confere("ligado: um toque curto no PTT para a busca, em qualquer passo dela", ok);
    poe(0, KEYER_A, 1);
    ALARME = 1; TX_ESTADO = 1;
    ptt(1); voltas(3);
    ok = ALARME == 0 && !voz && !conteudo;
    ptt(0); voltas(3); ptt(1); volta();
    confere("ligado: o PTT para o alarme, sem voz nem palheta, e solto e apertado vale", ok && conteudo == 1);
    ok = 1;
    for (k = 0; k < 4; k++) {                                       /* o alarme no lugar e no ar, com o QSK ou nao */
        poe(0, KEYER_A, k & 1);
        ALARME = 1; TX_ESTADO = (u8)(k >> 1);
        pf2(1); voltas(20);
        ok &= ALARME == 0 && n_eventos == 1 && eventos[0] == 4 && !voz && !conteudo && !local_;
        pf2(0); voltas(8); pf2(1); volta();
        ok &= k & 1 ? conteudo == 1 && !local_ : !conteudo && local_ == 1;
    }
    confere("ligado: o PF2 para o alarme, sem virar palheta nem fazer a funcao dele, e solto e apertado vale", ok);

    /* 3. os outros PTT e o VOX */
    ok = ok2 = 1;
    for (i = 0; i < sizeof telas; i++) {
        m = telas[i];
        for (k = 1; k <= 3; k++) {                                  /* como com ele desligado, volta a volta */
            poe(m, KEYER_OFF, 0);
            app(1); voltas(k);
            q = voz * 256 + MODO_TELA;
            poe(m, KEYER_B, 1);
            app(1); voltas(k);
            ok &= q == voz * 256 + MODO_TELA && !conteudo && !local_;
        }
        ok &= voz == 1;
        poe(m, KEYER_B, 1);
        gancho_vox();
        ok2 &= voz == 0 && MODO_TELA == m;
    }
    confere("ligado: o PTT do app segue voz em toda tela", ok);
    confere("ligado: o VOX nao comeca a voz nem fecha a tela", ok2);
    poe(0, KEYER_B, 1);
    B(0x14BDA) = PF3_LONGO_PTT;
    crua = 1; voltas(120);
    confere("ligado: o PTTC segue voz", voz == 1 && !conteudo);
    poe(0, KEYER_B, 1);
    app(1); voltas(3); ptt(1); voltas(3);
    confere("ligado: com o PTT do app no ar, a palheta nao toma a TX", voz == 1 && !conteudo);

    /* 4. o treino e o QSK, no lado do TX SIDE */
    poe(0, KEYER_B, 0);
    ptt(1); volta(); ptt(0); voltas(5); pf2(1); volta(); pf2(0); voltas(5);
    confere("treino: as duas palhetas tocam no alto-falante, e nada vai ao ar", local_ == 2 && !voz && !conteudo);
    ok = 1;
    for (i = 0; i < 4; i++) {                                       /* o TX SIDE: OFF, A, B e C (no DUAL, sem a C) */
        for (k = 0; k < 2; k++) {
            int esperado = i == 1 ? 0 : i == 2 ? 1 : (int)k;
            poe(0, KEYER_A, 1);
            TX_SIDE = (u8)i; LADO_B = (u8)k;
            ptt(1); volta();
            ok &= conteudo == 1 && !voz && lado_da_tx == esperado && ESTADO_MSG == (0xC0 | IAMBIC_DIT);
            ptt(0);
            fim_da_tx();
            ok &= LADO_B == k && !TX_TROCA;
        }
    }
    confere("QSK: a palheta vai ao ar no lado do TX SIDE, e o fim da TX volta ao de antes", ok);
    poe(0, KEYER_A, 1);
    vigia_falsa.modo = WATCH_TRIPLE; terceira_falsa = 7; TX_SIDE = 3;
    ptt(1); volta();
    confere("QSK: com o TX SIDE em C, pela terceira vigia", conteudo == 1 && lado_da_tx == 1 && TX_TROCA == (TX_TERCEIRA | TX_TROCOU));
    poe(0, KEYER_A, 1);
    RAM(u16, 0x14BFC) = 1;
    keyer_save_format();
    volta(); ptt(1); volta();
    confere("QSK: com o TX MODE em CW, o envio leva a marca do CW", ESTADO_MSG == (0xC0 | KEYER_TX_CW_FLAG | IAMBIC_DIT));
    poe(0, KEYER_A, 1);
    RAM(u16, 0x14BFC) = 1;
    keyer_save_reverse();
    volta(); ptt(1); volta();
    confere("TX REVERSE: o PTT faz o traco", ESTADO_MSG == (0xC0 | IAMBIC_DAH));

    /* 5. o SEND, o ack e o app */
    ok = 1;
    for (k = 0; k < 2; k++) {
        poe(1, k ? KEYER_B : KEYER_OFF, 0);
        TX_SIDE = 2; ESTADO_MSG = ARMADO_MORSE;
        volta();
        ok &= conteudo == 1 && !voz && lado_da_tx == 1 && menu_fechado_no_lado == 0 && trocas == 1;
        fim_da_tx();
        ok &= LADO_B == 0;
    }
    confere("SEND: sai no lado do TX SIDE, com o menu fechado (e o ajuste gravado) antes da troca", ok);
    poe(0, KEYER_OFF, 0);
    TX_SIDE = 2; ESTADO_MSG = ARMADO_ACK;
    volta();
    confere("SEND: o ack sai no lado que recebeu", conteudo == 1 && lado_da_tx == 0 && !trocas);
    poe(0, KEYER_OFF, 0);
    TX_SIDE = 2; ble_pede = 1;
    volta();
    confere("SEND: o do app tambem segue o TX SIDE", conteudo == 1 && lado_da_tx == 1);
    poe(0, KEYER_A, 0);
    ESTADO_MSG = ARMADO_MORSE;
    volta(); ptt(1); voltas(3);
    ok = ESTADO_MSG == NO_AR(ARMADO_MORSE);                          /* o conteudo e quem para (o para, no fim da TX) */
    poe(0, KEYER_OFF, 0);
    ESTADO_MSG = ARMADO_MORSE;
    volta(); ptt(1); voltas(3);
    confere("SEND: a palheta no comeco dele nao vira voz (e o PTT, desligado, vira, como antes)", ok && ESTADO_MSG == 0);

    /* 6. a lanterna */
    ok = ok2 = 1;
    for (k = 0; k < 2; k++)
        for (q = 0; q < 2; q++) {
            poe(0, KEYER_B, q);
            lanterna_acende(); voltas(2);
            if (k)
                ptt(1);
            else
                pf2(1);
            voltas(30);
            ok &= !acesa && !voz && !conteudo && !local_ && !n_eventos;   /* o toque que apagou nao e uma palheta */
            ptt(0); pf2(0); voltas(8);
            if (k)
                ptt(1);
            else
                pf2(1);
            volta();
            ok2 &= !voz && (q ? conteudo == 1 && !local_ : !conteudo && local_ == 1);
        }
    confere("lanterna: acesa, o PTT e o PF2 a apagam, e as palhetas nao valem", ok);
    confere("lanterna: apagada, os dois voltam a ser as palhetas depois de soltar", ok2);
    poe(0, KEYER_OFF, 0);
    lanterna_acende(); voltas(2);
    ptt(1); voltas(5);
    confere("lanterna: sem o manipulador, o PTT transmite sem apaga-la, como antes", acesa == 1 && voz == 1);

    /* o PF3 e as laterais com ele ligado */
    poe(0, KEYER_B, 0);
    crua = 1; voltas(20); crua = 255; voltas(8);
    ok = keyer_get_qsk() == 1 && redesenhos == 1 && !n_eventos;
    crua = 1; voltas(20); crua = 255; voltas(8);
    ok &= keyer_get_qsk() == 0 && redesenhos == 2;
    crua = 1; voltas(120); crua = 255; voltas(8);
    confere("PF3: o curto liga e desliga o QSK, e o segurado faz a funcao do PF3 LONG",
            ok && n_eventos == 1 && eventos[0] == 36 && keyer_get_qsk() == 0);
    poe(1, KEYER_B, 0);
    pf2(1); voltas(20);
    confere("PF2: no menu ele e o de sempre, e a fabrica o ve", B(0x7030) == 0 && !local_);

    /* 7. o que fica gravado */
    poe(0, KEYER_B, 1);
    RAM(u16, 0x14BFC) = 4;
    keyer_save_hold();
    ok = keyer_get_mode() == KEYER_B && keyer_get_qsk() == 1 && keyer_get_hold() == 4;   /* outro item nao os desliga */
    keyer_desliga();
    extra_carrega();
    ok &= keyer_get_mode() == KEYER_OFF && keyer_get_qsk() == 0 && keyer_get_hold() == 4 && keyer_get_hold_ms() == 500;
    chip[28] = 0;                                                   /* o registro de uma versao anterior */
    extra_carrega();
    ok &= keyer_get_hold() == KEYER_HOLD_DEFAULT && keyer_get_hold_ms() == 200;
    chip[28] = 200;
    extra_carrega();
    ok &= keyer_get_hold() == KEYER_HOLD_DEFAULT;
    confere("ajustes: o TX KEYER e o TX QSK desligam na partida e no cabo, o resto fica, e o byte invalido vale o padrao", ok);
    keyer_desliga();
    ptt(1); voltas(4);
    confere("ajustes: desligado assim, o PTT volta a ser a voz", voz == 1);

    ok = 1;
    for (i = 0; i < 2; i++) {
        poe(0, 1, 0);
        ESTADO_MSG = i ? GUARDA_MORSE : GUARDA_APRS;
        TX_ESTADO = 1;
        voltas(5);
        ok &= !guardadas[0] && !guardadas[1] && ESTADO_MSG;
        TX_ESTADO = 0;
        ptt(1);
        voltas(1);
        ok &= guardadas[i] == 1 && !guardadas[!i] && !ESTADO_MSG && !local_ && !voz;
        voltas(5);
        ok &= guardadas[i] == 1 && !guardadas[!i] && !voz;
    }
    confere("enviada: vai ao historico uma vez, so com a portadora fora do ar", ok);

    printf(falhas ? "%d teste(s) falharam\n" : "todos os testes passaram\n", falhas);
    return falhas != 0;
}
'''


def compila_e_roda(nome, arquivo, pasta, *opcoes):
    exe = os.path.join(pasta, nome + '.exe')
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-UNDEBUG', '-w', '-I', SRC, *opcoes, arquivo, '-o', exe],
                   check=True)                             # o zig desliga o assert com -O1
    return subprocess.run([exe]).returncode


with tempfile.TemporaryDirectory() as pasta:
    ruins = 0
    for nome in ('test_keyer', 'test_morse_ble'):
        ruins += compila_e_roda(nome, os.path.join(RAIZ, 'tests', nome + '.c'), pasta) != 0
    integra = os.path.join(pasta, 'integra.c')
    open(integra, 'w', encoding='utf-8').write(C)
    ruins += compila_e_roda('integra', integra, pasta) != 0
sys.exit(ruins != 0)
