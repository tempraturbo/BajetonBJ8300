/* As teclas da frente que o KSUN HF123D (v207) e o BJ-7800 (v210) tem a mais (docs/engenharia-reversa.md, secoes 69 e
 * 72): os dois sao um BJ-8300 com o mesmo circuito, e a A/B, a VFO/MR e a BAND, que so o BJ-7800 tem, ficam nas tres
 * posicoes da matriz que o BJ deixa vazias. O montar.py poe nelas os tres codigos crus depois do ultimo de fabrica (17,
 * o #), que so o nosso codigo ve: as tabelas de fabrica tem 18 entradas (rapido.c, laterais_tecla). O SYSTEM > KEYPAD
 * diz de qual radio e o teclado: os 4 bits de cima do 0xD4A9, na copia do registro dos ajustes novos (ajustes.c, struct
 * ram_extra), com a marca dela. O do BJ-7800 e o do KSUN HF123D com a BAND: em tudo o mais as teclas dos dois sao as
 * mesmas. */
#define TECLA_AB       18u
#define TECLA_VM       19u
#define TECLA_BANDA    20u
#define TECLA_A_MAIS(k)  ((k) - TECLA_AB < 3u)
enum { KEYPAD_BJ8300, KEYPAD_HF123D, KEYPAD_BJ7800 };
#define KEYPAD         (RAM(u8, 0x0000D4A8) == 0x5E ? RAM(u8, 0x0000D4A9) >> 4 : KEYPAD_BJ8300)
#define KEYPAD_KSUN    (KEYPAD != KEYPAD_BJ8300)
