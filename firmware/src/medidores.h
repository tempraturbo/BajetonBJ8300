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
 *    ainda corrige. */
#ifndef MEDIDORES_H
#define MEDIDORES_H

#define MEDIDA_NADA  (-32768)

struct medidas {
    short dbm, snr, desvio, tom, audio, abaixo, acima, ruido, glitch;
    unsigned char aberto, afc_ligado, rastreio;
};

#endif
