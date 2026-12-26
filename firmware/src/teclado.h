/* As duas teclas da frente que o KSUN HF123D tem a mais (v207; docs/engenharia-reversa.md, secao 69): ele e um BJ-8300
 * com o mesmo circuito, e a A/B e a VFO/MR dele ficam em duas posicoes da matriz que o BJ deixa vazias. O montar.py poe
 * nelas os dois codigos crus depois do ultimo de fabrica (17, o #), que so o nosso codigo ve: as tabelas de fabrica tem
 * 18 entradas (rapido.c, ksun_tecla). O SYSTEM > KEYPAD diz de qual radio e o teclado: a copia do registro dos ajustes
 * novos (ajustes.c, struct ram_extra), com a marca dela. */
#define TECLA_AB       18u
#define TECLA_VM       19u
#define TECLA_KSUN(k)  ((k) - TECLA_AB < 2u)
#define KEYPAD_KSUN    (RAM(u8, 0x0000D4A8) == 0x5E && (RAM(u8, 0x0000D4A9) & 0x10))
