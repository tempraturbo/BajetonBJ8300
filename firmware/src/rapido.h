/* O QUICK ACCESS (v198, rapido.c): a tela do 0 segurado e das laterais, com ate 5 pastas do menu ou telas da TOOLS, e
 * as vagas dela, em KEYS > QUICK ACCESS. O desenho e o do telas.c (tela_rapido). */
#define RAPIDAS        5u
#define RAPIDO_PASTAS  20u                 /* as pastas do menu, na ordem dele (montar.py confere) */
#define RAPIDO_TELAS   7u                  /* os itens da TOOLS, na ordem dela (v199: FLASHLIGHT, NOAA e RADIO) */
#define RAPIDO_OPCOES  (1u + RAPIDO_PASTAS + RAPIDO_TELAS)   /* 0 nenhuma, 1..20 a pasta, 21..27 a tela */
#define GRUPO_TOOLS    17u                 /* a pasta TOOLS (montar.py confere) */
#define GRUPO_APRS     0u                  /* as das telas MESSAGES (v210; montar.py confere) */
#define GRUPO_MORSE    10u
#define RAPIDO_STYLE   15u                 /* a pasta STYLE como destino (v206; montar.py confere) */
/* Os itens da TOOLS como destinos, na ordem dela (montar.py confere); o pedido da medidores.c diz qual por eles. */
enum { FERR_LANTERNA = RAPIDO_PASTAS + 1, FERR_NOAA, FERR_RADIO, FERR_SINAL, FERR_ESPECTRO, FERR_SSTV, FERR_CASCATA };

/* v207: o RAPIDO_AVISO e o do SYSTEM > KEYPAD (rapido.c, teclado_confirma), com o teclado escolhido no cursor. */
enum { RAPIDO_LISTA, RAPIDO_VAGAS, RAPIDO_ESCOLHE, RAPIDO_AVISO };

/* v200: as laterais (rapido.c): a funcao de cada uma, na ordem do menu delas; o PTT (o PTTB no PF2 LONG, o PTTC no PF3
 * LONG) so nos longos. PF_PTT e o valor dele no PF2 LONG, e PF3_LONGO_PTT no PF3 LONG. A BAND e a tecla do BJ-7800
 * (v210, banda.c). */
enum { LAT_RADIO, LAT_POTENCIA, LAT_SCAN, LAT_BUSCA, LAT_NOAA, LAT_SOS, LAT_ESPECTRO, LAT_MONITOR, LAT_LANTERNA,
       LAT_RAPIDO, LAT_BANDA, LAT_PTT, LAT_NADA };
#define PF_PTT         11u
#define PF3_LONGO_PTT  2u
#define PRESA_MONITOR  128u               /* na TECLA_PRESA (b[0x14BF1]): a tecla segurada abriu o MONITOR,
                                           * que fecha quando ela solta (v211) */
#define PRESA_VOLTA    64u                /* e uma TX o fechou com ela ainda apertada: ele volta depois da TX (v213) */
#define PRESA_CONTA    7u                 /* as leituras soltas que ainda faltam */
unsigned banda_em_uso(void);              /* rapido.c: a tecla do BJ-7800, ou uma lateral com ela */

/* O que a tela mostra: o modo, o cursor, a vaga que se escolhe e o topo da escolha; na lista, os destinos das vagas
 * usadas, em ordem; nas vagas e na escolha, as 5 vagas. */
struct rapido_vista {
    u8 modo, cursor, vaga, inicio, n;
    u8 itens[RAPIDAS];
    u8 vagas[RAPIDAS];
};

void tela_rapido(const struct rapido_vista *v);           /* telas.c */
const char *rapido_nome(unsigned v, char *s);             /* telas.c: o nome do destino v (s: 12 letras) */
