/* As medidas do BK4819 que a tela SIGNAL mostra (v190): o medidores.c as le e tira a media de cada janela, e o telas.c
 * (tela_sinal) as desenha. Cada uma ja na unidade da tela; o que nao vale fica em MEDIDA_NADA. Os registradores e as
 * escalas, conferidos no radio (docs/engenharia-reversa.md, secao 53):
 *  - dbm: o 0x67 (9 bits), / 2 - 160;
 *  - snr: o 0x61 em %, de 24 (o chiado ficou em 59) a 170 (sinal forte, o teto);
 *  - desvio: o 0x6D, a correcao do AFC interno, x 6,15 Hz, positivo com o transmissor ACIMA; so com o AFC ligado
 *    (0x73 bit 4 em 0), e leva ~3,4 s para assentar;
 *  - tom: o 0x6E, N ciclos em R tiques de 25.390,625 Hz (a janela de ~20 ms), so com o squelch aberto;
 *  - audio: o 0x6F, o nivel do audio em dB (7 bits);
 *  - abaixo e acima: o 0x66, os bytes TROCADOS em relacao ao driver do fagci (o alto e o canal de BAIXO), resposta
 *    larga (~15 kHz): "tem alguem ao lado";
 *  - ruido (0x65) e glitch (0x63);
 *  - rastreio: o TRACK (a tecla *) ligado, e o desvio passa a ser o total: o quanto a sintonia andou + o que o AFC
 *    ainda corrige;
 *  - sobre_s1 (v197): o 0x67 acima do S1 da faixa, em 0,5 dB, a regua do medidor da tela principal e do THRESHOLD
 *    (bancos.c, segmentos_rssi): S n de 12 x (n - 1) em diante, S9 de 96;
 *  - sql_s, sql_snr e sql_voz (v197): o que o SET SQL (a tecla #) acabou de gravar, o aviso da barra de cima: o
 *    THRESHOLD (S1 a S9; 0, nenhum aviso) e as posicoes do SNR LEVEL e do VOICE LEVEL (1 a 10). Ficam depois das
 *    medidas: a copia das medidas para a tela (MEDIDAS_TAM) nao os leva. */
#ifndef MEDIDORES_H
#define MEDIDORES_H

#define MEDIDA_NADA  (-32768)

struct medidas {
    short dbm, snr, desvio, tom, audio, abaixo, acima, ruido, glitch, sobre_s1;
    unsigned char aberto, afc_ligado, rastreio;
    unsigned char sql_s, sql_snr, sql_voz;
};
#define MEDIDAS_TAM  __builtin_offsetof(struct medidas, sql_s)

/* O S de um sobre_s1, como o medidor da tela principal: S1 no chiado, 2 segmentos de 3 dB por S, S9 de 96 em diante. */
#define S_DE(v)  ((v) < 0 ? 1 : (v) >= 96 ? 9 : 1 + (v) / 12)

/* A WATERFALL: os pontos de uma passada (2 px cada), as passadas guardadas (2 px cada, v208) e as tres pinturas dela
 * (telas.c): a tela inteira, so os pontos i0 a i1 - 1 do espectro, no meio da passada, e so a cascata, no fim dela. */
#define CASCATA_PONTOS 80u
#define CASCATA_LINHAS 29u
void tela_cascata(const unsigned char *atual, const unsigned char *linhas, unsigned centro, unsigned passo,
                  unsigned congelado, unsigned am, const char *digitos);
void tela_cascata_pontos(const unsigned char *atual, unsigned i0, unsigned i1);
void tela_cascata_linhas(const unsigned char *linhas);

#endif
