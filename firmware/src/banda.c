/* A tecla BAND do BJ-7800 (v210; docs/engenharia-reversa.md, secao 72): em VFO, o toque leva a proxima das sete faixas,
 * com o VFO como estava na ultima vez nela; o segurado e o NOAA (rapido.c). A rotina de fabrica dele e a 0x01E4B064 do
 * V0.17; esta e nossa, com as mesmas faixas, a mesma ordem, os mesmos padroes e as mesmas rotinas de fabrica no fim, que
 * o BJ-8300 tambem tem. Vale tambem numa lateral dos tres radios (a funcao BAND).
 * A memoria: os 32 B do registro de VFO (a frequencia, os tons, a potencia, o passo) de cada faixa, para o A, o B e a C,
 * num setor so, livre no mapa da secao 3. Ela grava quando o VFO deixa a faixa: pela BAND e, com a BAND em uso, pela
 * frequencia digitada e pelas setas (banda_muda). A de fabrica grava a cada mudanca de frequencia. */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#include "rapido.h"

#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

FIRMWARE(ZALLOC, 0x01E1B43E);          void *ZALLOC(unsigned);
FIRMWARE(LIBERA, 0x01E1B43C);          void LIBERA(void *);
FIRMWARE(COPIA_MEM, 0x021127A8);       void COPIA_MEM(void *, const void *, unsigned);
FIRMWARE(COMPARA_MEM, 0x021127B0);     int COMPARA_MEM(const void *, const void *, unsigned);   /* 0: iguais */
FIRMWARE(PARA_DW, 0x01E3FDE4);         void PARA_DW(void);          /* desarma a dupla escuta, no lado em evidencia */
FIRMWARE(VALIDA_FREQ, 0x01E38C3A);     int VALIDA_FREQ(u32);        /* 1 se o radio a aceita, com a faixa em FAIXA */
FIRMWARE(SALVA_VFO, 0x01E3A4FE);       void SALVA_VFO(unsigned);    /* o VFO corrente no registro do lado e no chip */
FIRMWARE(CARREGA_LADO, 0x01E3923E);    void CARREGA_LADO(void);     /* decodifica a corrente e o registro de tela */
FIRMWARE(SINTONIZA, 0x01E39F20);       void SINTONIZA(void);        /* fecha o audio e sintoniza de novo */
FIRMWARE(REDESENHA, 0x01E41486);       void REDESENHA(void);        /* os dois lados */
FIRMWARE(BIPE, 0x01E38B4C);            void BIPE(unsigned);
int le_registro(u32 endereco, void *buf, unsigned tam);             /* bancos.c: marca e soma certas, ou zerado */
void grava_registro(u32 endereco, void *buf, unsigned tam);         /* bancos.c: so em setor apagado ou ja nosso */
unsigned vigia_do_lado(unsigned l);                                 /* bancos.c: 0 o A, 1 o B, 2 a C no lado B */

#define LADO_B           RAM(u8, 0x00015E04)
#define CORRENTE_MODO    RAM(u8, 0x00015E12)          /* 1 = canal */
#define FAIXA            RAM(u8, 0x00015E42)
#define POTENCIA_LADO(l) RAM(u8, 0x00015E30 + (l))
#define CORRENTE_VFO     ((u8 *)0x00015E80)           /* 36 B; o registro sao os 32 primeiros */
#define EVIDENCIA_VFO    ((u8 *)0x00015EA4)           /* a sombra dela */
#define REGISTRO_VFO(l)  ((const u8 *)0x00014E42 + (l) * 32u)

#define SETOR_BANDAS     0x000F1000u
#define BANDAS           7u
#define TAM_VFO          32u
struct bandas {
    u16 marca[2];
    u8 vfo[3][BANDAS][TAM_VFO];            /* o zerado nunca foi usado: a faixa abre no padrao */
    u16 soma;
};
typedef char confere_bandas[sizeof(struct bandas) == 678 ? 1 : -1];

/* Onde cada faixa acaba, em MHz (as da fabrica: 0x01E38C04 e a da aviacao, na 0x01E38C3A), e onde ela abre na primeira
 * vez, em 12,5 kHz: 27,000, 54,025, 118,050, 144,125, 220,025, 350,025 e 462,5625 MHz. */
static const u16 fim[BANDAS - 1] = {32, 108, 136, 200, 300, 400};
static const u16 padrao[BANDAS] = {2160, 4322, 9444, 11530, 17602, 28002, 37005};

/* A frequencia do registro (os 8 primeiros bytes, um digito em cada), em 10 Hz. */
static u32 vfo_freq(const u8 *v)
{
    u32 f = 0;
    unsigned k;

    for (k = 0; k < 8; k++)
        f = f * 10 + v[k];
    return f;
}

static unsigned banda_de(const u8 *v)
{
    u32 mhz = vfo_freq(v) / 100000;
    unsigned b;

    for (b = 0; b < BANDAS - 1 && mhz >= fim[b]; b++)
        ;
    return b;
}

/* O registro v pronto para a faixa b: o guardado ou, sem ele, o padrao dela. 0: o radio nao aceita a frequencia. */
static int banda_pronta(u8 *v, unsigned b)
{
    u32 f = vfo_freq(v);
    unsigned k;

    if (banda_de(v) != b || !VALIDA_FREQ(f)) {
        f = padrao[b] * 1250u;
        for (k = TAM_VFO; k--;) {
            v[k] = 0;
            if (k < 8) {
                v[k] = (u8)(f % 10);
                f /= 10;
            }
        }
        f = padrao[b] * 1250u;
    }
    return VALIDA_FREQ(f);
}

/* As faixas do lado l, com o VFO dele guardado na sua. 0 sem memoria para le-las. */
static struct bandas *banda_guarda(unsigned l, const u8 *vfo)
{
    struct bandas *m = ZALLOC(sizeof *m);
    u8 *v;

    if (!m)
        return 0;
    le_registro(SETOR_BANDAS, m, sizeof *m);
    v = m->vfo[vigia_do_lado(l)][banda_de(vfo)];
    if (COMPARA_MEM(v, vfo, TAM_VFO)) {
        COPIA_MEM(v, vfo, TAM_VFO);
        grava_registro(SETOR_BANDAS, m, sizeof *m);
    }
    return m;
}

/* O evento 26 na tela principal, que no BJ-8300 so bipa (tecla_banda, abaixo). Em canal, so o bipe, como no de fabrica. */
void banda_proxima(void)
{
    unsigned l = LADO_B != 0, b, n;
    struct bandas *m;
    u8 (*v)[TAM_VFO];

    PARA_DW();
    if (CORRENTE_MODO == 1 || !(m = banda_guarda(l, CORRENTE_VFO))) {
        BIPE(0);
        return;
    }
    v = m->vfo[vigia_do_lado(l)];
    n = b = banda_de(CORRENTE_VFO);
    do
        n = n < BANDAS - 1 ? n + 1 : 0;
    while (!banda_pronta(v[n], n) && n != b);
    v[n][18] = FAIXA;                          /* como a frequencia digitada (0x01E4DAF8) */
    COPIA_MEM(CORRENTE_VFO, v[n], TAM_VFO);
    COPIA_MEM(EVIDENCIA_VFO, CORRENTE_VFO, 36);
    POTENCIA_LADO(l) = v[n][16] & 15;
    LIBERA(m);
    SALVA_VFO(l);
    CARREGA_LADO();
    BIPE(6);
    SINTONIZA();
    REDESENHA();
}

/* No lugar do SALVA_VFO que grava a frequencia nova, digitada ou das setas (0x01E45614): a corrente ja a tem, e o registro
 * do lado, ainda a antiga. Mudou de faixa: a antiga fica na memoria da dela. So com a BAND em uso: fora disso nada muda. */
void banda_muda(unsigned l)
{
    const u8 *antes = REGISTRO_VFO(l);

    if (banda_em_uso() && banda_de(antes) != banda_de(CORRENTE_VFO))
        LIBERA(banda_guarda(l, antes));
    SALVA_VFO(l);
}

/* A entrada do evento 26 no tbh da tela principal (0x01E4BE5A, montar.py) so alcanca o codigo de fabrica: o caminho ate a
 * banda_proxima mora numa das areas mortas dele, e segue para o fim dos eventos que ja bipam (0x01E4D5A0). */
__asm__(".set tecla_banda_fim, 0x01E4D5A0\n"
        ".section .mortos37.tecla_banda,\"ax\"\n"
        ".globl tecla_banda\n"
        "tecla_banda:\n\t"
        "call banda_proxima\n\t"
        "goto tecla_banda_fim\n\t"
        ".previous");
