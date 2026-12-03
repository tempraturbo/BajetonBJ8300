/* O decodificador de SSTV do radio (firmware/src/sstv.c) no PC: le amostras a 16 kHz (s16, mono) de um arquivo, em
 * blocos de 256 como a interrupcao do audio as entrega, e grava a tela de 160x128 (RGB, 3 bytes por pixel) que as
 * linhas prontas desenhariam. Imprime cada troca de estado e, no fim, o modo, os pulsos achados e o periodo medido.
 * Uso: teste_sstv <entrada.raw> <tela.rgb>  (tests/teste_sstv.py) */
#define TESTE_PC
#include <stdio.h>
#include <string.h>

#include "../firmware/src/sstv.c"

static struct sstv s;
static unsigned char tela[ALTURA][LARGURA][3];

int main(int argc, char **argv)
{
    FILE *e, *t;
    short b[256];
    size_t n, total = 0;
    unsigned visto = ESPERA, x, imagens = 0;

    if (argc != 3 || !(e = fopen(argv[1], "rb")))
        return 2;
    sstv_inicia(&s);
    while ((n = fread(b, 2, 256, e)) > 0) {
        sstv_bloco(&s, b, (unsigned)n);
        total += n;
        while (s.fila_ini != s.fila_fim) {
            const u16 *p = s.fila[s.fila_ini % FILA];
            unsigned y = s.fila_y[s.fila_ini % FILA];

            for (x = 0; x < LARGURA; x++) {
                tela[y][x][0] = (unsigned char)((p[x] >> 11) * 255 / 31);
                tela[y][x][1] = (unsigned char)((p[x] >> 5 & 63) * 255 / 63);
                tela[y][x][2] = (unsigned char)((p[x] & 31) * 255 / 31);
            }
            s.fila_ini++;
        }
        if (s.estado != visto) {
            visto = s.estado;
            if (visto == IMAGEM)
                imagens++;
            printf("t=%.3f estado=%u modo=%s k=%d achados=%u falhas=%u linhas=%u periodo=%.5f\n", total / 16000.0,
                   visto, sstv_nome(s.modo), s.k, s.achados, s.falhas, s.linhas,
                   s.nominal ? (double)s.periodo / s.nominal : 0.0);
        }
    }
    fclose(e);
    printf("fim estado=%u modo=%s imagens=%u linhas=%u\n", s.estado, sstv_nome(s.modo), imagens, s.linhas);
    if (!(t = fopen(argv[2], "wb")))
        return 2;
    fwrite(tela, 1, sizeof tela, t);
    fclose(t);
    return 0;
}
