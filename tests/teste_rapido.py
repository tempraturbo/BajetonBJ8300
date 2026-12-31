"""Confere no PC a tela do QUICK ACCESS (firmware/src/rapido.c, rapido_tela) com o bipe das teclas (v205). A tela sai do
proprio fonte e roda sobre uma imitacao do tempo, das teclas, da fila de sons (0x01E38B4C e 0x01E405E2) e do
decodificador (docs/engenharia-reversa.md, secao 67): o som desliga o receptor e, no fim, mandaria duas mensagens para a
tarefa da interface, parada na tela. Confere qual bipe cada tecla da, que cada um toca inteiro (v209), que nenhuma
mensagem sai, que o receptor e o alto-falante voltam depois de cada som, que a tela so devolve com o som fechado, que o
PTT a fecha em qualquer modo sem escolher nada (v213), e que um decodificador que nunca acaba nao prende o radio.
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_rapido.py
"""
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RAIZ, 'firmware', 'src')
rapido = open(os.path.join(SRC, 'rapido.c'), encoding='utf-8').read()
cabeca = open(os.path.join(SRC, 'rapido.h'), encoding='utf-8').read()
bloco = rapido[rapido.index('#define SQL_NIVEL'):rapido.index('/* O 0 segurado (a acao 33')]

C = r'''
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
static u8 ram[0x20000];
#define RAM(tipo, endereco) (*(volatile tipo *)(ram + (u32)(endereco)))
''' + cabeca + r'''
/* o tocador, o arquivo, o decodificador e o item, em lugares livres da RAM imitada */
#define TOCADOR 0x1000u
#define ARQUIVO 0x1100u
#define DECOD   0x1200u
#define ITEM    0x1300u

struct toque { u32 de, ate; unsigned k; };
static const struct toque *toques;
static int n_toques, receptor, falante, portadora, travado, mensagens, preso, desenhos, sons, cortados, ampli;
static u32 agora, som_ate;
static int bipes[64], n_bipes;
static u8 vagas[RAPIDAS];

void gancho_som_fim(u32, u32, u32);
void SOM_TRATADOR(u32 d, u32 tratador, u32 id) { (void)id; RAM(u32, d + 60) = tratador; }
static void passa(u32 ms)
{
    while (ms--) {
        agora++;
        RAM(u32, 0x14810) = agora;
        if (agora % 10 == 0 && RAM(u8, 0x1534F))
            RAM(u8, 0x1534F)--;
        if (agora % 100 == 0 && RAM(u16, 0x14C0A))
            RAM(u16, 0x14C0A)--;
        if (!RAM(u32, 0x14098) || RAM(u8, DECOD + 94) == 2)
            continue;
        if (agora >= som_ate && !travado) {
            RAM(u8, DECOD + 94) = 2;
            mensagens += (RAM(u32, DECOD + 60) != 0) + (RAM(u32, ITEM + 28) != 0);
        } else                                 /* 1 gera, 3 a saida cheia (quase o som todo), 4 ela esvaziou */
            RAM(u8, DECOD + 94) = agora % 8 == 0 ? 4 : agora % 8 == 1 ? 1 : 3;
    }
}
unsigned remoto_tecla(void)
{
    if (agora > 60000) {                       /* a tela nao saiu: o radio estaria preso */
        printf("FALHOU a tela ficou presa\n");
        fflush(stdout);
        _Exit(1);
    }
    for (int i = 0; i < n_toques; i++)
        if (agora >= toques[i].de && agora < toques[i].ate)
            return toques[i].k;
    return 255;
}
static u32 ptt_de;                             /* o PTT apertado dali em diante; 0, nunca */
unsigned ptt_fecha(void) { return ptt_de && agora >= ptt_de; }
void COLUNAS(unsigned n) { (void)n; }
void WDT(void) {}
void ESPERA_2MS(unsigned n) { passa(2 * n); }
unsigned REG_R(unsigned r) { return r == 0x0C && portadora && receptor ? 2 : 0; }
void AUDIO_DO_CHIP(unsigned k) { falante = (int)k; }
void PEDE_AMPLI(unsigned k)
{
    if (k == 4)                                /* como a fabrica: o som para, e depois o amplificador solta */
        ampli = 0, cortados += RAM(u32, 0x14098) != 0;
}
void AMPLI(unsigned k) { (void)k; }
void LUZ_ABR(void) {}
void TEMPO_MENU(void) { RAM(u16, 0x14C0A) = 80; }
void rapido_vagas_le(u8 *v) { memcpy(v, vagas, RAPIDAS); }
void rapido_vagas_grava(const u8 *v) { memcpy(vagas, v, RAPIDAS); }
static int visto;
void tela_rapido(const struct rapido_vista *v) { visto = v->modo * 16 + v->cursor; desenhos++; }
void BIPE(unsigned n)
{
    if (!RAM(u8, 0x14B72))
        return;
    bipes[n_bipes++] = (int)n;
    RAM(u8, 0x14924) = 1;
    RAM(u8, 0x14925) = 0;
    RAM(u8, 0x14926) = 1;
}
/* a tela so para o som que acabou; quem corta um bipe pelo outro e a FILA_SONS, como na fabrica */
void SOM_PARA(void)
{
    cortados += RAM(u32, 0x14098) && RAM(u8, DECOD + 94) != 2 && !travado;
    RAM(u32, 0x14098) = 0;
}
/* a duracao dos .sin de fabrica, em ms: do B0 ao B7 */
static const u8 dura[] = {38, 87, 87, 94, 178, 80, 106, 1};
void FILA_SONS(void)
{
    if (RAM(u8, 0x14924) != 1 || RAM(u8, 0x14925))
        return;
    if (!RAM(u8, 0x14926)) {                   /* fecha: o receptor de volta, e o squelch comeca de novo */
        RAM(u8, 0x14924) = 0;
        RAM(u8, 0x1534F) = 8;
        receptor = 1;
        return;
    }
    RAM(u8, 0x14926)--;
    receptor = falante = 0;
    ampli = 1;
    RAM(u32, 0x14098) = TOCADOR;
    RAM(u32, TOCADOR + 8) = ARQUIVO;
    RAM(u32, TOCADOR + 16) = ITEM;
    RAM(u32, ARQUIVO) = DECOD;
    RAM(u32, ITEM + 28) = 0x01E3FCF6;
    RAM(u8, DECOD + 94) = 1;
    gancho_som_fim(DECOD, 0x01E3FCF6, 7);
    RAM(u8, 0x14925) = 1;
    som_ate = agora + dura[bipes[n_bipes - 1]];
    sons++;
}
''' + bloco + r'''
static int falhas;
static void confere(const char *nome, int ok)
{
    printf("%s %s\n", ok ? "ok    " : "FALHOU", nome);
    falhas += !ok;
}

static unsigned roda(unsigned modo, unsigned volta, const struct toque *t, int n)
{
    unsigned v;

    toques = t;
    n_toques = n;
    n_bipes = mensagens = desenhos = sons = cortados = ampli = 0;
    agora = 0;
    receptor = 1;
    RAM(u32, 0x14810) = 0;
    if (modo == RAPIDO_VAGAS || modo == RAPIDO_AVISO)
        BIPE(6);                               /* o do OK do menu, que ja vem na fila */
    v = rapido_tela(modo, volta);
    preso = RAM(u8, 0x14924) || RAM(u8, 0x14925) || !receptor || RAM(u8, 0x14BEF);
    return v;
}

static int seq(int n, const int *b)
{
    return n == n_bipes && !memcmp(b, bipes, sizeof(int) * (size_t)n);
}
#define SEQ(...) seq(sizeof((int[]){__VA_ARGS__}) / sizeof(int), (int[]){__VA_ARGS__})
#define RODA(modo, volta, ...) \
    roda(modo, volta, (struct toque[]){__VA_ARGS__}, sizeof((struct toque[]){__VA_ARGS__}) / sizeof(struct toque))
#define LIMPO (!preso && !mensagens && !cortados && !ampli)

int main(void)
{
    unsigned v;

    RAM(u8, 0x14B72) = 1;                      /* o KEY BEEP ligado */
    RAM(u8, 0x14B6C) = 3;                      /* o SQL em 3 */
    vagas[0] = 4; vagas[1] = 7; vagas[2] = 22;

    v = RODA(RAPIDO_LISTA, 0, {0, 300, 13}, {600, 700, 4}, {900, 1000, 3}, {1200, 1300, 4}, {1500, 1600, 2});
    confere("lista: abre com o 6, a de baixo 2, a de cima 1, o OK 6, e devolve o destino", v == 7 && SEQ(6, 2, 1, 2, 6));
    confere("lista: cada bipe tocou inteiro, nenhuma mensagem saiu, e a volta e com o som fechado", sons == 5 && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 8});
    confere("lista: o numero 3 da o 6 e devolve a terceira", v == 22 && SEQ(6, 6) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 5});
    confere("lista: o EXIT da o 3, o de fechar", v == 0 && SEQ(6, 3) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 16}, {800, 900, 1}, {1100, 1200, 5});
    confere("lista: um numero sem vaga e uma lateral dao o 0", v == 0 && SEQ(6, 0, 0, 3) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 2500, 4}, {2800, 2900, 5});
    confere("a seta segurada repete, e bipa uma vez so", desenhos > 6 && SEQ(6, 2, 3) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 540, 4}, {560, 600, 4}, {620, 660, 4}, {900, 1000, 5});
    confere("toques mais rapidos que o som: um bipe corta o outro", SEQ(6, 2, 2, 2, 3) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 520, 255});
    confere("o MENU EXIT TIME fecha calado", v == 0 && SEQ(6) && LIMPO && agora > 7000);

    v = RODA(RAPIDO_LISTA, 1, {500, 600, 5});
    confere("volta de uma pasta: abre com o 2, e o da saida fica com a fabrica", v == 0 && SEQ(2) && LIMPO);
    v = RODA(RAPIDO_LISTA, 1, {500, 600, 6});
    confere("volta: a pasta tambem", v == 4 && SEQ(2) && LIMPO);
    v = RODA(RAPIDO_LISTA, 1, {500, 600, 8});
    confere("volta: a tela da TOOLS da o 6", v == 22 && SEQ(2, 6) && LIMPO);

    v = RODA(RAPIDO_VAGAS, 0, {0, 100, 2}, {500, 600, 10}, {900, 1000, 4}, {1300, 1400, 2}, {1700, 1800, 5});
    confere("vagas: o OK do menu, a vaga 4, a seta, o OK que grava e o EXIT",
            v == 0 && vagas[3] == 1 && SEQ(6, 6, 2, 6, 2) && sons == 5 && LIMPO);
    v = RODA(RAPIDO_VAGAS, 0, {500, 600, 2}, {900, 1000, 5}, {1300, 1400, 5});
    confere("vagas: o EXIT da escolha volta as vagas com o 2", v == 0 && SEQ(6, 6, 2, 2) && LIMPO);
    vagas[0] = vagas[1] = vagas[2] = vagas[3] = 0;
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 2}, {900, 1000, 5}, {1300, 1400, 5});
    confere("lista vazia: o OK vai as vagas (6), o EXIT volta a lista (2), e o outro fecha (3)",
            v == 0 && SEQ(6, 6, 2, 3) && LIMPO);
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 4}, {900, 1000, 5});
    confere("lista vazia: a seta nao faz nada (0)", v == 0 && SEQ(6, 0, 3) && LIMPO);

    /* o alto-falante: com a portadora, volta depois de cada som; sem ela, fica fechado */
    vagas[0] = 4;
    portadora = 1;
    static const struct toque para[] = {{500, 600, 4}, {3000, 3100, 5}};
    toques = para; n_toques = 2;
    roda(RAPIDO_LISTA, 0, para, 2);
    confere("com a portadora: a saida fecha o alto-falante e sintoniza de novo", falante == 0 && RAM(u8, 0x15367) == 0 && LIMPO);
    /* o meio da tela: o MENU EXIT TIME em SQL OFF nao fecha o alto-falante na saida, e mostra o estado que ela deixou */
    RAM(u8, 0x14B6C) = 0;
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 4});
    confere("o alto-falante volta a abrir depois do bipe (SQL em OFF)", falante == 1 && SEQ(6, 2) && LIMPO);
    RAM(u8, 0x14B6C) = 3;
    portadora = 0;

    RAM(u8, 0x14B72) = 0;
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 4}, {900, 1000, 2});
    confere("KEY BEEP desligado: nenhum som, e a tela igual", v == 4 && !n_bipes && !sons && LIMPO);
    RAM(u8, 0x14B72) = 1;

    travado = 1;
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 4}, {1500, 1600, 2});
    confere("decodificador que nunca acaba: o som fecha em 0,5 s, e a tela sai", v == 4 && LIMPO && agora < 2300);
    travado = 0;

    /* o aviso do SYSTEM > KEYPAD (v207): so o OK troca */
    v = RODA(RAPIDO_AVISO, 1, {500, 600, 2});
    confere("aviso do KEYPAD: abre com o 6 do OK do menu, mostra o HF123D, e o OK devolve 1",
            v == 1 && visto == RAPIDO_AVISO * 16 + 1 && SEQ(6, 6) && LIMPO);
    v = RODA(RAPIDO_AVISO, 0, {500, 600, 5});
    confere("aviso do KEYPAD: a volta ao BJ-8300 tambem avisa, e o EXIT devolve 0", v == 0 && visto == RAPIDO_AVISO * 16 && LIMPO);
    v = RODA(RAPIDO_AVISO, 1, {500, 600, 4}, {900, 1000, 3}, {1300, 1400, 8}, {1700, 1800, 1}, {2100, 2200, 5});
    confere("aviso do KEYPAD: as setas, os numeros e as laterais so bipam, sem escolher nada",
            v == 0 && visto == RAPIDO_AVISO * 16 + 1 && LIMPO);
    v = RODA(RAPIDO_AVISO, 1, {500, 520, 255});
    confere("aviso do KEYPAD: o MENU EXIT TIME cancela", v == 0 && LIMPO && agora > 7000);

    /* v213: o PTT fecha a tela, sem bipe, e a TX comeca em seguida */
    vagas[0] = 4; vagas[1] = 7; vagas[2] = 22;
    ptt_de = 800;
    v = RODA(RAPIDO_LISTA, 0, {500, 600, 4}, {900, 1000, 2});
    confere("o PTT fecha a lista na hora, sem abrir nada", v == 0 && SEQ(6, 2) && LIMPO && agora < 830);
    v = RODA(RAPIDO_VAGAS, 0, {500, 600, 2}, {700, 760, 4}, {900, 1000, 2});
    confere("o PTT fecha as vagas, e a que se escolhia fica como estava",
            v == 0 && vagas[0] == 4 && vagas[1] == 7 && vagas[2] == 22 && LIMPO && agora < 900);
    v = RODA(RAPIDO_AVISO, 1, {900, 1000, 2});
    confere("o PTT no aviso do KEYPAD cancela", v == 0 && LIMPO && agora < 830);
    v = RODA(RAPIDO_LISTA, 1, {780, 850, 4});
    confere("o PTT no meio de um bipe: a tela sai com o som fechado", v == 0 && LIMPO && agora < 1000);
    v = RODA(RAPIDO_LISTA, 0, {0, 700, 13});
    confere("o PTT logo depois do 0 segurado que a abriu: o mesmo", v == 0 && LIMPO && agora < 830);
    ptt_de = 0;

    /* fora da tela, o som e o de fabrica */
    RAM(u8, 0x14BEF) = 0;
    gancho_som_fim(DECOD, 0x01E3FCF6, 7);
    confere("com a tela fechada, o tratador de fabrica fica", RAM(u32, DECOD + 60) == 0x01E3FCF6);

    printf(falhas ? "%d FALHA(S)\n" : "tudo certo\n", falhas);
    return falhas != 0;
}
'''

with tempfile.TemporaryDirectory() as pasta:
    fonte, exe = os.path.join(pasta, 'teste.c'), os.path.join(pasta, 'teste.exe')
    open(fonte, 'w', encoding='utf-8').write(C)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-Wall', '-Wno-unused-function',
                    '-Wno-unused-but-set-variable', '-Wno-format-extra-args', fonte, '-o', exe], check=True)
    sys.exit(subprocess.run([exe]).returncode)
