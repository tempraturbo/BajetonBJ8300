"""Confere no PC a tecla BAND do BJ-7800 (v210; firmware/src/banda.c e docs/engenharia-reversa.md, secao 72).

O banda.c roda inteiro sobre o radio imitado: o registro de VFO de cada lado, a corrente e a sombra dela, a faixa e a
potencia do lado, a conta de fabrica que diz se o radio aceita a frequencia e o setor das faixas no chip de dados, com a
marca e a soma. Confere:
  1. a volta pelas sete faixas, na ordem e com as frequencias da fabrica do BJ-7800, e a volta ao comeco;
  2. a faixa abre onde estava, com os tons, o passo e a potencia dela, no A, no B e na C, cada um com as suas;
  3. a frequencia digitada e as setas guardam a faixa que deixam, so com a BAND em uso, e fora disso nada se grava;
  4. a faixa que o radio nao aceita e pulada; um registro estragado abre no padrao; o setor de outro dono nao se toca;
  5. em canal, ou sem memoria, so o bipe, com o VFO como estava;
  6. o mesmo resultado nao se regrava no chip.
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_banda.py
"""
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RAIZ, 'firmware', 'src')
banda = open(os.path.join(SRC, 'banda.c'), encoding='utf-8').read()
banda = banda[:banda.index('/* A entrada do evento 26 no tbh')]
banda = re.sub(r'#define RAM\(.*\n|#define FIRMWARE\(.*\n|#include .*\n|typedef unsigned (char|short|int) u\d+;\n', '', banda)
banda = re.sub(r'\((const )?u8 \*\)0x(0001[0-9A-F]{4})', r'(\1u8 *)(ram + 0x\2)', banda)

C = r'''
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
static u8 ram[0x20000];
#define RAM(tipo, endereco)  (*(volatile tipo *)(ram + (endereco)))
#define FIRMWARE(nome, endereco)  typedef int fw_##nome
''' + open(os.path.join(SRC, 'rapido.h'), encoding='utf-8').read() + r'''
static u8 setor[4096];
static int do_outro, tem, gravou, bipes[8], paradas, sintonias, aberto, sem_heap, em_uso, recusada = -1;
static unsigned vigia[2] = {0, 1};
static void *ZALLOC(unsigned n) { if (sem_heap) return 0; aberto++; return calloc(1, n); }
static void LIBERA(void *p) { aberto -= p != 0; free(p); }
static void COPIA_MEM(void *d, const void *o, unsigned n) { memcpy(d, o, n); }
static int COMPARA_MEM(const void *a, const void *b, unsigned n) { return memcmp(a, b, n); }
static void PARA_DW(void) { paradas++; }
static void SINTONIZA(void) { sintonias++; }
static void REDESENHA(void) {}
static void CARREGA_LADO(void) {}
static void BIPE(unsigned n) { bipes[n]++; }
unsigned vigia_do_lado(unsigned l) { return vigia[l]; }
unsigned banda_em_uso(void) { return em_uso; }
int le_registro(u32 em, void *d, unsigned n)
{
    if (em != 0xF1000 || !tem || do_outro) {
        memset(d, 0, n);
        return 0;
    }
    memcpy(d, setor, n);
    return 1;
}
void grava_registro(u32 em, void *d, unsigned n)
{
    if (em != 0xF1000 || do_outro)
        return;
    memcpy(setor, d, n);
    tem = 1;
    gravou++;
}
/* 0x01E38C3A: as faixas que o radio aceita, em 10 Hz, com a faixa em b[0x15E42] (18 a 32, 50 a 600 MHz e a aviacao) */
static int VALIDA_FREQ(u32 f)
{
    u32 m = f / 100000;
    int faixa = m < 32 ? 0 : m < 108 ? 1 : m < 136 ? 6 : m < 200 ? 2 : m < 300 ? 3 : m < 400 ? 4 : 5;

    if (m < 18 || (m >= 32 && m < 50) || m >= 600 || faixa == recusada)
        return 0;
    ram[0x15E42] = (u8)faixa;
    return 1;
}
static void SALVA_VFO(unsigned l) { memcpy(ram + 0x14E42 + 32 * l, ram + 0x15E80, 32); }
''' + banda + r'''
static void poe_freq(u8 *v, u32 f) { for (int k = 8; k--; f /= 10) v[k] = (u8)(f % 10); }

/* a frequencia digitada: a corrente muda, e o registro do lado ainda e o de antes (0x01E45614) */
static void digita(unsigned l, u32 f, unsigned tom)
{
    poe_freq(ram + 0x15E80, f);
    VALIDA_FREQ(f);
    ram[0x15E80 + 18] = ram[0x15E42];
    ram[0x15E80 + 9] = (u8)tom;
    banda_muda(l);
}

/* o lado l em evidencia, no VFO f, com o tom e a potencia */
static void lado(unsigned l, u32 f, unsigned tom, unsigned pot)
{
    LADO_B = l;
    memcpy(ram + 0x15E80, ram + 0x14E42 + 32 * l, 32);
    poe_freq(ram + 0x15E80, f);
    ram[0x15E80 + 9] = (u8)tom;
    ram[0x15E80 + 16] = (u8)pot;
    VALIDA_FREQ(f);
    ram[0x15E80 + 18] = ram[0x15E42];
    SALVA_VFO(l);
}

static u32 agora(void) { return vfo_freq(ram + 0x15E80); }
static int falhas;
static void confere(const char *nome, int ok)
{
    printf("%s: %s\n", nome, ok ? "ok" : "FALHOU");
    falhas += !ok;
}

int main(void)
{
    static const u32 fabrica[8] = {22002500, 35002500, 46256250, 2700000, 5402500, 11805000, 14412500, 22002500};
    int ok = 1, ok2 = 1, i, g;
    u8 copia[32];

    em_uso = 1;
    lado(0, 14452000, 0, 2);
    for (i = 0; i < 7; i++) {
        banda_proxima();
        ok &= agora() == (i == 6 ? 14452000 : fabrica[i]);
        ok2 &= !memcmp(ram + 0x15E80, ram + 0x15EA4, 36) && !memcmp(ram + 0x15E80, ram + 0x14E42, 32) &&
               ram[0x15E80 + 18] == ram[0x15E42] && ram[0x15E30] == (ram[0x15E80 + 16] & 15);
    }
    confere("a volta pelas sete faixas, nas frequencias da fabrica, ate a de partida como estava", ok);
    confere("a corrente, a sombra, o registro do lado, a faixa e a potencia acompanham", ok2);
    confere("cada toque bipa, desarma a dupla escuta e sintoniza uma vez, e a memoria volta ao monte",
            bipes[6] == 7 && !bipes[0] && paradas == 7 && sintonias == 7 && !aberto);

    /* onde estava, em cada lado */
    memset(setor, 0, sizeof setor); tem = 0;
    lado(0, 14452000, 7, 2);
    banda_proxima();                       /* 220 */
    digita(0, 22350000, 5);                /* na mesma faixa: nada a guardar ainda */
    ok = agora() == 22350000;
    for (i = 0; i < 6; i++)
        banda_proxima();
    ok &= agora() == 14452000 && ram[0x15E80 + 9] == 7 && ram[0x15E30] == 2;
    banda_proxima();
    ok &= agora() == 22350000 && ram[0x15E80 + 9] == 5;
    confere("a faixa volta a frequencia, ao tom e a potencia em que ficou", ok);
    lado(1, 14600000, 1, 0);
    banda_proxima();
    ok = agora() == 22002500;              /* o B nao conhece os 223,5 do A */
    vigia[1] = 2;
    lado(1, 15000000, 3, 0);
    banda_proxima();
    ok &= agora() == 22002500;             /* nem a C */
    digita(1, 23000000, 0);
    for (i = 0; i < 7; i++)
        banda_proxima();
    ok &= agora() == 23000000;
    vigia[1] = 1;
    lado(1, 14600000, 1, 0);
    banda_proxima();
    ok &= agora() == 22002500;
    lado(0, 14452000, 7, 2);
    banda_proxima();
    ok &= agora() == 22350000;
    confere("o A, o B e a C tem cada um as suas", ok);

    /* a frequencia digitada e as setas */
    memset(setor, 0, sizeof setor); tem = 0;
    lado(0, 14452000, 9, 1);
    digita(0, 46256250, 0);
    ok = agora() == 46256250 && ram[0x14E42 + 0] == 4;
    lado(0, 13600000, 0, 0);               /* a borda: 135,995 -> 136,000 pelas setas */
    digita(0, 13599500, 0);
    for (i = 0; i < 7 && banda_de(ram + 0x15E80) != 3; i++)
        banda_proxima();
    ok &= agora() == 13600000;
    confere("a frequencia digitada e as setas guardam a faixa que deixam", ok);
    memset(setor, 0, sizeof setor); tem = 0; gravou = 0; em_uso = 0;
    lado(0, 14452000, 9, 1);
    digita(0, 46256250, 0);
    confere("sem a BAND em uso, a frequencia digitada nao grava nada, e o VFO muda como antes",
            !gravou && !tem && agora() == 46256250 && ram[0x14E42] == 4);
    em_uso = 1;

    /* o que nao serve */
    memset(setor, 0, sizeof setor); tem = 0;
    recusada = 3;                          /* um radio que nao aceita os 220 */
    lado(0, 14452000, 0, 1);
    banda_proxima();
    confere("a faixa que o radio nao aceita e pulada", agora() == 35002500);
    recusada = -1;
    for (i = 0; i < 7; i++)                /* lixo com a marca e a soma certas */
        memset(((struct bandas *)setor)->vfo[0][i], 0xEE, 32);
    lado(0, 14452000, 0, 1);
    banda_proxima();
    ok = agora() == 22002500;
    poe_freq(((struct bandas *)setor)->vfo[0][5], 14600000);   /* a frequencia de outra faixa */
    banda_proxima();
    confere("um registro estragado, ou de outra faixa, abre no padrao", ok && agora() == 35002500);
    memset(setor, 0x5A, sizeof setor); do_outro = 1; gravou = 0;
    lado(0, 14452000, 0, 1);
    banda_proxima();
    for (i = 0, ok = agora() == 22002500 && !gravou; i < 4096; i++)
        ok &= setor[i] == 0x5A;
    confere("o setor de outro dono nao se toca, e a tecla segue pelos padroes", ok);
    do_outro = 0; tem = 0;

    /* o canal, e sem memoria */
    lado(0, 14452000, 0, 1);
    memcpy(copia, ram + 0x15E80, 32);
    bipes[0] = sintonias = gravou = 0;
    ram[0x15E12] = 1;
    banda_proxima();
    ok = bipes[0] == 1 && !sintonias && !gravou && !memcmp(copia, ram + 0x15E80, 32);
    ram[0x15E12] = 0;
    sem_heap = 1;
    banda_proxima();
    ok &= bipes[0] == 2 && !sintonias && !gravou && !memcmp(copia, ram + 0x15E80, 32);
    digita(0, 46256250, 0);                /* e as setas seguem gravando o VFO */
    ok &= ram[0x14E42] == 4;
    sem_heap = 0;
    confere("em canal, ou sem memoria, so o bipe, e o VFO fica", ok);

    /* o chip */
    lado(0, 14452000, 0, 1);
    for (i = 0; i < 7; i++)
        banda_proxima();
    g = gravou;
    for (i = 0; i < 14; i++)
        banda_proxima();
    confere("mais duas voltas sem mudar nada nao gravam no chip, e nenhuma memoria ficou presa", gravou == g && !aberto);

    printf(falhas ? "%d teste(s) falharam\n" : "todos os testes passaram\n", falhas);
    return falhas != 0;
}
'''

with tempfile.TemporaryDirectory() as pasta:
    arq, exe = os.path.join(pasta, 'banda.c'), os.path.join(pasta, 'banda.exe')
    open(arq, 'w', encoding='utf-8').write(C)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-Wall', '-Wno-unused-function', arq, '-o', exe], check=True)
    sys.exit(subprocess.run([exe]).returncode)
