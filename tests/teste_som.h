/* O hardware do firmware/src/som.c no PC (tests/teste_som.py): o chip de dados num vetor, o relogio, o ROGER, o
 * ESTADO_MSG, o PTT e o tocador numa variavel. O WDT e as esperas fazem as vezes da interrupcao do microfone: cada 16 ms
 * de tempo que passa, um bloco de 256 amostras de 16 kHz pelo som_bloco, como o gancho_mic faria. */
extern u8 chip[0x100000];
extern u32 tique;
extern u8 roger, estado_msg;
extern int ptt_solto;
extern struct tocador toca;
#define TIQUE_MS     tique
#define ROGER        roger
#define ESTADO_MSG   estado_msg
#define PTT_SOLTO()  ptt_solto
#define TOCA         (&toca)
unsigned REG_R(unsigned r);
void REG_W(unsigned r, unsigned v);
void LE_FLASH(u32 a, void *p, u32 n);
void WDT(void);
void ESPERA_2MS(unsigned n);
