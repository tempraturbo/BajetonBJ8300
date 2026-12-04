/* O QUICK ACCESS (v198, rapido.c): a tela do 0 segurado e das laterais, com ate 5 pastas do menu ou telas da TOOLS, e
 * as vagas dela, em KEYS > QUICK ACCESS. O desenho e o do telas.c (tela_rapido). */
#define RAPIDAS        5u
#define RAPIDO_PASTAS  19u                 /* as pastas do menu, na ordem dele (montar.py confere) */
#define RAPIDO_TELAS   4u                  /* SIGNAL INFO, SPECTRUM, SSTV e WATERFALL, os itens da TOOLS */
#define RAPIDO_OPCOES  (1u + RAPIDO_PASTAS + RAPIDO_TELAS)   /* 0 nenhuma, 1..19 a pasta, 20..23 a tela */
#define GRUPO_TOOLS    16u                 /* a pasta TOOLS (montar.py confere) */

enum { RAPIDO_LISTA, RAPIDO_VAGAS, RAPIDO_ESCOLHE };

/* O que a tela mostra: o modo, o cursor, a vaga que se escolhe e o topo da escolha; na lista, os destinos das vagas
 * usadas, em ordem; nas vagas e na escolha, as 5 vagas. */
struct rapido_vista {
    u8 modo, cursor, vaga, inicio, n;
    u8 itens[RAPIDAS];
    u8 vagas[RAPIDAS];
};

void tela_rapido(const struct rapido_vista *v);           /* telas.c */
const char *rapido_nome(unsigned v, char *s);             /* telas.c: o nome do destino v (s: 12 letras) */
