/* O ROGER em som (firmware/src/som.c, v192) no PC: le o chip de dados de um arquivo (1 MB), toca o slot que o ROGER pede
 * e grava o que a interrupcao do microfone mandaria ao DAC (s16, 16 kHz). Imprime o que o roger_som devolveu, quantas
 * amostras foram, o 0x30 antes, durante e depois, e o ESTADO_MSG no fim.
 * Uso: teste_som <chip.bin> <roger> <saida.raw> [ms do PTT apertado de novo, ou 0]  (tests/teste_som.py) */
#define TESTE_PC
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

struct tocador;
#include "../firmware/src/som.c"

u8 chip[0x100000];
u32 tique;
u8 roger, estado_msg;
int ptt_solto = 1;
struct tocador toca;
static unsigned r30 = 0xBFF1, r30_durante, corte_ms;
static FILE *saida;
static unsigned amostras;
static u32 proximo_bloco;

unsigned REG_R(unsigned r)
{
    return r == 0x30 ? r30 : 0;
}

void REG_W(unsigned r, unsigned v)
{
    if (r == 0x30) {
        r30 = v;
        if (v & 4u)
            r30_durante = v;
    }
}

void LE_FLASH(u32 a, void *p, u32 n)
{
    memcpy(p, chip + (a & 0xFFFFF), n);
}

/* o tempo anda 1 ms; a cada 16 ms, um bloco do microfone */
static void anda(unsigned ms)
{
    short b[256];

    while (ms--) {
        tique++;
        if (corte_ms && tique >= corte_ms)
            ptt_solto = 0;
        if (tique >= proximo_bloco) {
            proximo_bloco = tique + 16;
            if (estado_msg == SOM_DAC) {
                som_bloco(b, 256);
                fwrite(b, 2, 256, saida);
                amostras += 256;
            }
        }
    }
}

void WDT(void)
{
    anda(1);
}

void ESPERA_2MS(unsigned n)
{
    anda(2 * n);
}

int main(int argc, char **argv)
{
    FILE *f;
    unsigned r;

    if (argc < 4 || !(f = fopen(argv[1], "rb")))
        return 2;
    if (fread(chip, 1, sizeof chip, f) != sizeof chip)
        return 2;
    fclose(f);
    roger = (u8)atoi(argv[2]);
    corte_ms = argc > 4 ? (unsigned)atoi(argv[4]) : 0;
    if (!(saida = fopen(argv[3], "wb")))
        return 2;
    tique = 1000;
    proximo_bloco = tique + 16;
    if (corte_ms)
        corte_ms += tique;
    r = roger_som();
    fclose(saida);
    printf("devolveu=%u amostras=%u r30_antes=%x r30_durante=%x r30_depois=%x estado=%u\n", r, amostras, 0xBFF1u,
           r30_durante, r30, estado_msg);
    return 0;
}
