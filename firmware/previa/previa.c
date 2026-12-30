/* Previa da tela B no PC: o src/tela.c compilado com -DPREVIA, com a RAM, a janela() e o envia()
 * do firmware imitados como estao mapeados em docs/mapa-da-tela.md. Cada cenario poe o estado do
 * radio na RAM imitada, nos enderecos de verdade, e a tela o le de la como no radio. A tela de
 * 160 x 128 sai em RGB565 (byte alto primeiro, como o buffer de video) num arquivo .rgb565.
 *
 * A maquina (a RAM, a janela, o envio, o chip e as tabelas do menu) esta no maquina.c (v162); aqui, o que cada
 * cenario escolhe e os cenarios.
 *
 * Uso: previa <pasta de saida>   (o previa.py compila, roda e converte para PNG)
 */
#include "maquina.c"

/* O WATCH (bancos.c le do cabecalho dos bancos): aqui cada cenario escolhe. */
static unsigned previa_vista, previa_canal_c, previa_mdf_c, previa_c_no_lugar, previa_outro_rx;
unsigned watch_vista(void)
{
    return previa_vista;
}

u32 watch_le_tudo(void)
{
    return previa_vista | previa_mdf_c << 8 | previa_canal_c << 16;
}

/* v80: a NOISE REDUCTION e a NOISE GATE como o bancos.c as le (0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH) */
u16 nr_le(void)
{
    return memoria[0x14BDE] < 5 ? memoria[0x14BDE] : 1;
}

u16 porta_le(void)
{
    return (memoria[0x14BDD] & 0xF8) == 0xE8 && (memoria[0x14BDD] & 7) < 5 ? memoria[0x14BDD] & 7 : 1;
}

/* o modo para a tela (3 = TRIPLE com a C no lado B) | MDF-C << 8, e a terceira: canal | MDF << 16 */
static u32 previa_alvo;                /* v51: bit 31 e o canal da terceira no cartao do lado B (TX-A/B/C) */
unsigned watch_tela(void)
{
    return previa_vista | previa_mdf_c << 8 | previa_alvo;
}

static unsigned previa_terceira, previa_mdf_terceira;
u32 terceira(void)
{
    return previa_terceira | previa_mdf_terceira << 16;
}

/* v49: a C em VFO (bit 24 de terceira()) - a frequencia do VFO dela, em dezenas de Hz */
static u32 previa_freq_vfo;
u32 freq_terceira(u32 t)
{
    (void)t;
    return previa_freq_vfo;
}

/* o rodizio do TRIPLE (bancos.c): a C no lugar do outro lado, e o outro lado recebendo */
unsigned c_no_lugar(void)
{
    return previa_c_no_lugar;
}

unsigned outro_recebendo(void)
{
    return previa_outro_rx;
}


static const char *pasta;

static void grava(const char *nome)
{
    char caminho[512];
    FILE *f;
    unsigned x, y;

    snprintf(caminho, sizeof caminho, "%s/%s.rgb565", pasta, nome);
    if (!(f = fopen(caminho, "wb"))) {
        perror(caminho);
        exit(1);
    }
    for (y = 0; y < 128; y++)
        for (x = 0; x < 160; x++) {
            fputc(tela[y][x] >> 8, f);
            fputc(tela[y][x] & 0xFF, f);
        }
    fclose(f);
}

static void poe32(u32 a, u32 v)
{
    memoria[a] = v;
    memoria[a + 1] = v >> 8;
    memoria[a + 2] = v >> 16;
    memoria[a + 3] = v >> 24;
}

unsigned marcas_do_item(void);
unsigned lista_item(void)
{
    /* na pasta CH MEMORY, o item diz a lista; a da pasta BANKS vem depois (mensagem.c) */
    return memoria[0x14BFA] + (marcas_do_item() & 16 ? 4 : 0);
}

static unsigned previa_canal = 1;       /* o lado em evidencia em canal: o aviso do que so vale no VFO */
unsigned em_canal(void)
{
    return previa_canal;
}

/* v181: a etiqueta do banco (bancos.c); desde a v182 sempre: 0 (ou 0x80) e o ALL */
static unsigned previa_banco;
unsigned banco_etiqueta(unsigned vigia)
{
    (void)vigia;
    return previa_banco;
}

/* O menu no item i do grupo g (nos grupos com NOS_GRUPOS), como os ganchos do tela.c o poem. */
#define NOS_GRUPOS 0xFFu
static void menu_em(unsigned g, unsigned i)
{
    unsigned p = g == NOS_GRUPOS ? 0 : menu_inicio(g);

    poe32(0x14BF4, MENU_BASE + p * TAM_ITEM);
    memoria[0x14BF8] = g == NOS_GRUPOS ? MENU_PREVIA_GRUPOS : menu_previa_itens[g];
    memoria[0x14BFA] = i;
}

/* O grupo pelo nome, e o menu no item de nome i dele (v59: com o MIC e o CALIBRATION, os numeros dos
 * grupos que vem depois mudaram, e o MIC GAIN saiu do TX). */
static unsigned grupo(const char *g)
{
    unsigned n;

    for (n = 0; n < MENU_PREVIA_GRUPOS; n++)
        if (!strcmp(menu_previa_nomes[n], g))
            return n;
    fprintf(stderr, "grupo %s nao existe\n", g);
    exit(1);
}

static void menu_no(const char *g, const char *i)
{
    unsigned n = grupo(g), p = menu_inicio(n), k;

    for (k = 0; k < menu_previa_itens[n]; k++)
        if (!strcmp(menu_previa_nomes[p + k], i)) {
            menu_em(n, k);
            return;
        }
    fprintf(stderr, "item %s nao existe no grupo %s\n", i, g);
    exit(1);
}

/* O radio em repouso: bateria cheia em 8,1 V, sem recepcao, sem zona, os dois lados em canal. */
static void limpa(void)
{
    memset(memoria, 0, sizeof memoria);
    memoria[0x149BC] = 183;            /* 183 x 444 / 1000 = 81 decimos */
    poe32(0x149C0, 3);
    memoria[0x14BD4] = 1;
    memoria[0x14B86] = 0x11;
    if (getenv("ESTILO")) {            /* v206: todas as telas num estilo so (o byte do tela.c, estilo_cor) */
        memoria[0xD4A8] = 0x5E;
        memoria[0xD4AB] = (u8)atoi(getenv("ESTILO"));
    }
}

/* canal 0 = VFO (o nibble do modo de trabalho vira 0); senao, 1..960. */
static void lado(unsigned i, u32 rx, u32 tx, const char *nome, unsigned canal, unsigned exibicao,
                 unsigned potencia)
{
    u32 r = 0x14DC4 + i * 31;

    poe32(r, rx);
    poe32(r + 5, tx);
    memset(&memoria[r + 15], 0xFF, 12);
    memcpy(&memoria[r + 15], nome, strlen(nome));
    if (canal) {
        memoria[0x15E0C + i * 4] = (canal - 1) & 0xFF;
        memoria[0x15E0D + i * 4] = (canal - 1) >> 8;
    } else
        memoria[0x14B86] &= i ? 0x0F : 0xF0;
    memoria[0x14B79 + i] = exibicao;
    memoria[0x15E30 + i] = potencia;
}

static void digitando(const char *d)
{
    memoria[0x14A35] = strlen(d);
    memcpy(&memoria[0x14A3A], d, strlen(d));
}

int main(int argc, char **argv)
{
    pasta = argc > 1 ? argv[1] : ".";

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14DC4 + 4] = 1;          /* CT no A */
    memoria[0x14B70] = 1;              /* DW */
    memoria[0x14BDE] = 1;              /* reducao de ruido */
    memoria[0x14B89] = 1;              /* bluetooth */
    tela_b();
    tela_b_medidor(0, 6, 0);           /* o RX desenha o degrau 2 (nivel 6) */
    grava("1-a-em-evidencia-recebendo");
    /* v181: a etiqueta dos bancos da vigia em evidencia: um banco, mais de um, e o ALL (sem banco, ou com todos os
     * bancos com canais ligados; desde a v182 a de todas as telas) */
    previa_banco = 0x83;
    tela_b();
    tela_b_medidor(0, 6, 0);
    grava("1b-banco-da-vigia");
    previa_banco = 0x91;
    tela_b();
    tela_b_medidor(0, 6, 0);
    grava("1c-bancos-da-vigia");
    previa_banco = 0x80;
    tela_b();
    tela_b_medidor(0, 6, 0);
    grava("1d-todos-os-canais-na-vigia");
    previa_banco = 0;

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 1, 2);
    memoria[0x15E04] = 1;
    memoria[0x14B70] = 1;
    memoria[0x14B87] = 1;              /* trava */
    memoria[0x14B75] = 1;              /* DTMF ST */
    tela_b();
    tela_b_medidor(0, 2, 0);           /* DW parou no A: degrau 0 (nivel 2) no A */
    grava("2-b-em-evidencia-dw-no-a");

    limpa();
    lado(0, 12500000, 12500000, "", 0, 1, 2);
    lado(1, 43900000, 43900000, "", 0, 1, 0);
    memoria[0x14DC4 + 11] = 1;         /* N */
    memoria[0x14DC4 + 10] = 2;         /* - */
    memoria[0x14DC4 + 4] = 2;          /* DCS */
    memoria[0x149BC] = 162;            /* 7,1 V */
    poe32(0x149C0, 5);                 /* bateria fraca: contorno vermelho */
    tela_b();
    tela_b_medidor(0, 10, 0);          /* sinal no maximo */
    grava("3-vfo-aereo-am-bateria-fraca");

    limpa();
    lado(0, 43912500, 43912500, "REPETIDORA S", 960, 0, 1);
    lado(1, 14600000, 14600000, "APRS 2M", 1, 2, 0);
    memoria[0x14DC4 + 14] = 1;         /* SCR */
    memoria[0x15E28] = 1;              /* R */
    memoria[0x15370] = 1;              /* MO */
    memoria[0x14B6E] = 1;              /* VOX */
    tela_b();
    grava("4-nome-grande-e-numero");

    limpa();
    lado(0, 14612500, 14672500, "REPETIDORA", 25, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14DC4 + 10] = 1;         /* + */
    memoria[0x14685] = 2;              /* transmitindo */
    memoria[0x14DC4 + 9] = 1;          /* CT na TX: a etiqueta em vermelho (v138) */
    tela_b();
    grava("5-transmitindo");

    /* v138: com tom so no RX, a etiqueta some na TX */
    limpa();
    lado(0, 14612500, 14672500, "REPETIDORA", 25, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14DC4 + 10] = 1;         /* + */
    memoria[0x14DC4 + 4] = 1;          /* CT so no RX */
    memoria[0x14685] = 2;              /* transmitindo */
    tela_b();
    grava("5b-tx-sem-tom");

    /* v138: a faixa aerea, de 108 a 135,99999 MHz, com a etiqueta AIR */
    limpa();
    lado(0, 11810000, 11810000, "APP SP", 30, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    tela_b();
    grava("5c-air");

    limpa();
    lado(0, 14552500, 14552500, "", 0, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    digitando("4391");
    tela_b();
    tela_b_digitando();
    grava("6-digitando-frequencia");

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 1, 2);
    memoria[0x15E04] = 1;
    digitando("12");
    tela_b();
    tela_b_digitando();
    grava("7-digitando-canal");

    /* WATCH em SINGLE (v42): so o lado em evidencia, em tela cheia */
    previa_vista = 1;
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14DC4 + 4] = 1;          /* CT */
    memoria[0x14BDE] = 4;              /* NR em HIGH: vermelha (v80) */
    memoria[0x14BDD] = 0xE8 | 3;       /* NOISE GATE em MID: amarela */
    tela_b();
    tela_b_medidor(0, 7, 0);
    grava("33-single-canal-recebendo");
    previa_banco = 0x85;               /* v181: a etiqueta do banco no SINGLE */
    tela_b();
    grava("33d-single-banco-da-vigia");
    previa_banco = 0;
    memoria[0x14BDE] = 1;
    memoria[0x14BDD] = 0;
    /* v81: um canal de aviacao em AM, sem TX (o CHIRP grava 0xFFFFFFFF, que a decodificacao da como
     * 166666665): NO TX em vermelho, sem o "+" e sem a linha de TX */
    limpa();
    lado(0, 11810000, 166666665, "AVIACAO AM", 200, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    tela_b();
    grava("33b-single-am-sem-tx");
    previa_vista = 0;                  /* o mesmo no DUAL: NO TX nas etiquetas (v82) */
    tela_b();
    grava("33c-dual-am-sem-tx");
    previa_vista = 1;

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 14652000, 14712000, "", 0, 1, 0);
    memoria[0x14DC4 + 31 + 10] = 1;    /* + */
    memoria[0x15E04] = 1;
    tela_b();
    grava("34-single-vfo-com-deslocamento");
    /* o canal que o SAVE deixa: recebe em 439.000 e transmite em 439.500 (a tela do manual, 12-1 OFFSET) */
    limpa();
    lado(0, 43900000, 43950000, "REPETIDORA", 103, 1, 0);
    memoria[0x14DC4 + 10] = 1;         /* + */
    tela_b();
    grava("34b-single-canal-com-deslocamento");

    limpa();
    lado(0, 14612500, 14672500, "REPETIDORA", 25, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14DC4 + 10] = 1;         /* + */
    memoria[0x14685] = 2;              /* transmitindo */
    tela_b();
    grava("35-single-transmitindo");

    /* o DTMF (modo 7) em SINGLE (v47: ate a v46 a caixa saia sempre a de fabrica, gancho_dtmf) */
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x1533D] = 7;
    digitando("123*5666");
    tela_b();
    grava("35b-dtmf-single");

    /* WATCH em TRIPLE (v42): a C e o canal 5 da memoria, gravado no chip imitado como o radio grava
     * (32 B por canal, RX em BCD com o byte baixo primeiro, nome em +20) */
    previa_vista = 2;
    previa_canal_c = 4;
    previa_mdf_c = 0;
    previa_terceira = 4;               /* a C, fora dos dois lados */
    previa_mdf_terceira = 0;
    {
        static const u8 canal5[32] = {0x00, 0x25, 0x56, 0x14, 0x00, 0x25, 0x56, 0x14};
        memset(&chip[4 * 32], 0xFF, 32);
        memcpy(&chip[4 * 32], canal5, 8);           /* 145.62500 */
        memcpy(&chip[4 * 32 + 20], "APRS 2M", 7);
    }
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14B70] = 1;              /* TDR: as tres vigiadas */
    tela_b();
    tela_b_medidor(0, 6, 0);
    grava("36-triple-a-recebendo");

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14B70] = 1;
    previa_c_no_lugar = 1;
    previa_outro_rx = 1;               /* a dupla escuta parou na C */
    tela_b();
    grava("37-triple-c-recebendo");
    tela_b_medidor(0, 4, 1);           /* v109: o medidor S no lado da C, S8: na faixa, no lugar do canal */
    grava("37b-triple-c-recebendo-s8");
    previa_c_no_lugar = 0;

    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14B70] = 1;
    memoria[0x15E04] = 1;              /* B em evidencia: a faixa do A em cima, a C embaixo */
    previa_mdf_terceira = 1;           /* a C pela frequencia */
    tela_b();
    grava("38-triple-b-em-evidencia-a-recebendo");
    tela_b_medidor(0, 3, 0);           /* v109: o medidor S no A, S6 */
    grava("38d-triple-a-recebendo-s6");
    previa_outro_rx = 0;

    /* o DTMF no TRIPLE com o B em evidencia */
    memoria[0x1533D] = 7;
    digitando("123*5666");
    tela_b();
    grava("38b-dtmf-triple-b");

    /* v49: a C em VFO, com o A em evidencia - a faixa dela com a frequencia e "VFO" */
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
    memoria[0x14B70] = 1;
    previa_terceira = 4 | 1u << 24;
    previa_freq_vfo = 14652000;
    tela_b();
    grava("38c-triple-c-em-vfo");
    previa_terceira = 4;

    /* a C em evidencia (tecla A/B): ela no lado B, e o B (canal 10) fora, como terceira */
    {
        static const u8 canal10[32] = {0x50, 0x62, 0x25, 0x46, 0x50, 0x62, 0x25, 0x46};
        memset(&chip[9 * 32], 0xFF, 32);
        memcpy(&chip[9 * 32], canal10, 8);          /* 462.56250 */
        memcpy(&chip[9 * 32 + 20], "BF888-10", 8);
    }
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 14562500, 14562500, "APRS 2M", 5, 0, 0);
    memoria[0x14B70] = 1;
    memoria[0x15E04] = 1;
    previa_vista = 3;
    previa_mdf_c = 0;
    previa_terceira = 9;
    previa_mdf_terceira = 0;
    tela_b();
    tela_b_medidor(0, 4, 1);
    grava("39-triple-c-em-evidencia");

    /* o DTMF no TRIPLE com a C em evidencia (a foto do dono, na v45) */
    memoria[0x1533D] = 7;
    digitando("123*5666");
    tela_b();
    grava("39b-dtmf-triple-c");

    /* v51: TX-A/B/C em C, com o A em evidencia e a C fora dos lados. O PTT pos o lado B em evidencia e
     * a C nele so pela RAM: o registro de tela do B com os dados dela, o canal dado por watch_tela (bit
     * 31), e as vagas do lado B ainda as do B (canal 10), que aparece na faixa de baixo */
    limpa();
    lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
    lado(1, 14562500, 14562500, "APRS 2M", 10, 0, 0);
    memoria[0x14B70] = 1;
    memoria[0x15E04] = 1;
    memoria[0x14685] = 2;              /* transmitindo */
    memoria[0x15384] = 0xE0;           /* a C no lado B, o A estava em evidencia */
    previa_alvo = 1u << 31 | 5u << 16;
    tela_b();
    tela_b_medidor(1, 10, 1);
    grava("39c-triple-tx-na-c");
    previa_alvo = 0;
    previa_vista = 0;

    /* as outras telas (v37 e v38), com o estado das fotos do dono (PIGAO 2 no canal 101) posto na
     * RAM nos enderecos que o firmware usa, e lido pelo mesmo le_telas() do radio */
    {
        static const char *const roger[3] = {"BEEP 2", "COIN", "TONE1200"};
        unsigned i;

#define BASE_TELAS()                                                            \
        limpa();                                                                \
        lado(0, 44062500, 44062500, "PIGAO 2", 101, 0, 0);                       \
        lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);                       \
        memoria[0x14B70] = 1;                                                   \
        memoria[0x14BDE] = 1;                                                   \
        memoria[0x14B75] = 1
/* uma linha de opcao como 0x01E487BC a monta: marca 2 = valor gravado (02 10), 1 = outra opcao
 * (dois espacos), 0 = sem marcador (o nome, tipo 7) */
#define LINHA(r, marca, texto)                                                  \
        do {                                                                    \
            u8 *l_ = &memoria[0x154AF + (r) * 27];                              \
            memset(l_, 0, 27);                                                  \
            if ((marca) == 2) { l_[0] = 2; l_[1] = 0x10; l_ += 2; }             \
            else if ((marca) == 1) { l_[0] = ' '; l_[1] = ' '; l_ += 2; }       \
            strcpy((char *)l_, texto);                                          \
        } while (0)
#define RADIO_EM(f)                                                             \
        do { memoria[0x14CA6] = (f) & 0xFF; memoria[0x14CA7] = (f) >> 8; } while (0)

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "ROGER");
        menu_no("TX", "ROGER");
        for (i = 0; i < 3; i++)
            LINHA(i, i == 1 ? 2 : 1, roger[i]);
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("9-menu-roger");

        /* v138: o MIC GAIN com o DEFAULT em ordem de valor, como no radio de teste (a calibracao em 30) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "MIC GAIN");
        menu_no("MIC", "MIC GAIN");
        LINHA(0, 1, "HIGH");
        LINHA(1, 2, "DEFAULT");
        LINHA(2, 1, "MID");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("9c-menu-mic-gain");

        /* v111: o SCRAMBLE com as 8 frequencias, no 3300 Hz (o 3400 Hz e o ON de fabrica) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "SCRAMBLE");
        menu_no("CHANNEL", "SCRAMBLE");
        LINHA(0, 1, "3200 Hz");
        LINHA(1, 2, "3300 Hz");
        LINHA(2, 1, "3400 Hz");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("9b-menu-scramble");

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "NORMAL LEVEL");   /* v190: na pasta SQL */
        menu_no("SQL", "NORMAL LEVEL");
        LINHA(0, 2, "1");
        LINHA(1, 1, "2");
        LINHA(2, 1, "3");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("10-menu-sql-mudando-o-valor");

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "NOISE REDUCTION");
        menu_no("MIC", "NOISE REDUCTION");   /* v80: a NR e do microfone */
        LINHA(0, 1, "OFF");
        LINHA(1, 1, "LOW");
        LINHA(2, 1, "MID");
        LINHA(3, 2, "DEFAULT");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("11-menu-titulo-longo");

        /* v50: o TX-A/B/C, com a C em evidencia (TRIPLE, a C no lado B): o resumo de cima com o selo C
         * (ate a v49 saia B) */
        BASE_TELAS();
        previa_vista = 3;
        memoria[0x15E04] = 1;
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "TX SIDE");
        menu_no("WATCH", "TX SIDE");
        LINHA(0, 1, "B");
        LINHA(1, 2, "C");
        LINHA(2, 1, "OFF");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("11b-menu-txabc-com-a-c");
        previa_vista = 0;

        /* v174: as memorias do radio nas listas do CH MEMORY (v176: na pasta CH MEMORY do radio). O SAVE (o 3o item) so
         * com as livres, no SSB */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "SAVE");
        poe32(0x14BF4, RADIO_TAB_MEMORIAS);
        memoria[0x14BF8] = 3;
        memoria[0x14BFA] = 2;
        memoria[0x14BF9] = 1;
        memoria[0x14C00] = 4;
        memoria[0x12A1B] = 3;
        LINHA(0, 1, "04");
        LINHA(1, 2, "05");
        LINHA(2, 1, "06");
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("29-menu-radio-save");
        /* o DELETE (o 2o item) no FM, a pergunta e o aviso da banda sem memoria */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "DELETE");
        poe32(0x14BF4, RADIO_TAB_MEMORIAS);
        memoria[0x14BF8] = 3;
        memoria[0x14BFA] = 1;
        memoria[0x14BF9] = 1;
        memoria[0x14C00] = 4;
        memoria[0x12A1B] = 0;
        LINHA(0, 1, "01 - NOTICIAS");
        LINHA(1, 2, "02 - MUSICA");
        LINHA(2, 1, "03 - 105.70");
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("29b-menu-radio-delete");
        memoria[0x14C00] = 8;
        telas_b(1, 0);
        grava("29c-menu-radio-delete-pergunta");
        memoria[0x14BFC] = 965 & 255;
        memoria[0x14BFD] = 965 >> 8;
        telas_b(1, 0);
        grava("29d-menu-radio-sem-memoria");
        memoria[0x14BFC] = 0;
        memoria[0x14BFD] = 0;
        /* o NAME (o 1o item): a lista e o editor, com a memoria no titulo */
        strcpy((char *)&memoria[0x15494], "NAME");
        memoria[0x14BFA] = 0;
        memoria[0x14C00] = 4;
        telas_b(1, 0);
        grava("29e-menu-radio-name");
        strcpy((char *)&memoria[0x15494], "FM 02");
        memoria[0x14C00] = 7;
        digitando("MUSICA");
        memoria[0x14A36] = 12;
        memoria[0x14A38] = 1;
        telas_b(1, 0);
        grava("29f-menu-radio-name-editor");

        /* o ACTIVE (v141): o banco ligado vem com o byte 0x01 no fim (bancos.c, banco_texto) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "ACTIVE");
        menu_no("BANKS", "ACTIVE");
        memoria[0x14C00] = 4;
        LINHA(0, 1, "16 - BANK 16");
        LINHA(1, 1, "01 - REPETIDORAS\x01");
        LINHA(2, 1, "02 - BANK 02");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("18-active-ligados");
        memoria[0x14C00] = 8;
        memoria[0x14BFC] = (976 + 1) & 255;
        memoria[0x14BFD] = (976 + 1) >> 8;
        telas_b(1, 0);
        grava("18b-active-banco-vazio");
        memoria[0x14BFC] = 0;
        memoria[0x14BFD] = 0;

        /* o CHANNELS: a escolha do banco e os canais dele, com o titulo no nome do banco */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "CHANNELS");
        menu_no("BANKS", "CHANNELS");
        memoria[0x14C00] = 4;
        LINHA(0, 1, "16 - BANK 16");
        LINHA(1, 1, "01 - REPETIDORAS");
        LINHA(2, 1, "02 - BANK 02");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("18c-channels-escolhe");
        strcpy((char *)&memoria[0x15494], "REPETIDORAS");
        LINHA(0, 1, "003 - BF888-03");
        LINHA(1, 1, "103 - RPT BRAGANCA\x01");
        LINHA(2, 1, "200 - SBST RADIO");
        telas_b(1, 0);
        grava("18d-channels-do-banco");

        /* os avisos de VFO e canal (v141), na pasta o modo no lugar do valor */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "TX SHIFT");
        menu_no("REPEATER", "TX SHIFT");
        memoria[0x14C00] = 8;
        memoria[0x14BF9] = 1;
        memoria[0x14BFC] = 963 & 255;
        memoria[0x14BFD] = 963 >> 8;
        telas_b(1, 0);
        grava("18e-sft-d-em-canal");
        memoria[0x14BFC] = 0;
        memoria[0x14BFD] = 0;
        memoria[0x14BF9] = 0;
        memoria[0x14C00] = 0;
        LINHA(0, 2, "OFF");
        telas_b(1, 0);
        grava("18f-sft-d-na-pasta");
        previa_canal = 0;
        strcpy((char *)&memoria[0x15494], "SCAN ADD");
        menu_no("SCAN", "SCAN ADD");
        telas_b(1, 0);
        grava("18g-scan-add-na-pasta");
        memoria[0x14C00] = 8;
        memoria[0x14BF9] = 1;
        memoria[0x14BFC] = 960 & 255;
        memoria[0x14BFD] = 960 >> 8;
        telas_b(1, 0);
        grava("18h-scan-add-em-vfo");
        previa_canal = 1;
        memoria[0x14BFC] = 0;
        memoria[0x14BFD] = 0;

        /* o NAME e o CH-NAME (tipo 7): uma linha so, sem marcador, e o cursor do motor parado em
         * outra linha (o tipo 7 nao mexe nele) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "NAME");
        menu_no("BANKS", "NAME");
        memoria[0x14C00] = 7;
        LINHA(0, 0, "MOTOROLA");
        memoria[0x14C10] = 2;
        telas_b(1, 0);
        grava("19-menu-bank-name");

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "CH NAME");
        menu_no("CH MEMORY", "CH NAME");
        memoria[0x14C00] = 7;
        LINHA(0, 0, "BF888-01");
        telas_b(1, 0);
        grava("20-menu-ch-name");

        /* v140: as listas de canais. O DELETE abre no canal do lado, o SAVE so nos numeros livres; a pergunta do
         * DELETE, e os avisos no lugar da lista */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "DELETE");
        menu_no("CH MEMORY", "DELETE");
        memoria[0x14C00] = 4;
        LINHA(0, 1, "003 - BF888-03");
        LINHA(1, 2, "103 - RPT BRAGANCA");
        LINHA(2, 1, "200 - SBST RADIO");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("20b-delete-lista");
        memoria[0x14C00] = 8;
        telas_b(1, 0);
        grava("20c-delete-pergunta");
        memoria[0x14BFC] = 960 & 255;
        memoria[0x14BFD] = 960 >> 8;
        telas_b(1, 0);
        grava("20d-delete-sem-canais");

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "SAVE");
        menu_no("CH MEMORY", "SAVE");
        memoria[0x14C00] = 4;
        LINHA(0, 1, "102");
        LINHA(1, 2, "104");
        LINHA(2, 1, "105");
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("20e-save-lista");
        memoria[0x14C00] = 8;
        memoria[0x14BFC] = 960 & 255;
        memoria[0x14BFD] = 960 >> 8;
        telas_b(1, 0);
        grava("20f-save-memoria-cheia");

        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "CH NAME");
        menu_no("CH MEMORY", "CH NAME");
        memoria[0x14C00] = 8;
        memoria[0x14BFC] = 960 & 255;
        memoria[0x14BFD] = 960 >> 8;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("20g-ch-name-em-vfo");
        memoria[0x14C00] = 7;
        strcpy((char *)&memoria[0x15494], "CH 104");
        digitando("");
        memoria[0x14A36] = 12;
        memoria[0x14A38] = 1;
        telas_b(1, 0);
        grava("20h-editor-do-canal");

        /* o editor de nome (tipo 7 editando): o texto em 0x14A3A, o tamanho em b[0x14A35], o maximo
         * em b[0x14A36] e o modo em b[0x14A38] (1 = ABC); um nome curto em 2x e um longo no medio */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "NAME");
        menu_no("BANKS", "NAME");
        memoria[0x14C00] = 7;
        memoria[0x14BF9] = 1;
        digitando("MOTOR");
        memoria[0x14A36] = 12;
        memoria[0x14A38] = 1;
        telas_b(1, 0);
        grava("27-editor-de-nome");
        /* v138: o SAVE abre o editor do CH-NAME vazio, no canal salvo */
        strcpy((char *)&memoria[0x15494], "CH NAME");
        menu_no("CH MEMORY", "CH NAME");
        memoria[0x14C00] = 7;
        digitando("");
        memoria[0x14A36] = 12;
        telas_b(1, 0);
        grava("27b-editor-depois-do-save");
        strcpy((char *)&memoria[0x15494], "NAME");
        menu_no("BANKS", "NAME");
        memoria[0x14C00] = 7;
        digitando("REPETIDORA 2");
        memoria[0x14A38] = 2;              /* 123: a tecla # so alterna ABC e 123 (v52) */
        telas_b(1, 0);
        grava("28-editor-de-nome-longo");

        /* o OFFSET sendo digitado (tipo 3, 0x01E4881A): a linha 0 com os digitos sobre "----.----" */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "OFFSET");
        menu_no("REPEATER", "OFFSET");
        memoria[0x14C00] = 3;
        LINHA(0, 1, "123.4---");
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("21-menu-offset-digitando");
        /* e com os seis algarismos (005000, de 100 em 100 Hz): a linha passa ao valor em MHz antes do OK, com o lado
         * em VFO, onde o item abre (a tela do manual, 12-1 OFFSET) */
        lado(0, 43900000, 43900000, "", 0, 0, 0);
        LINHA(0, 1, "0.5000");
        telas_b(1, 0);
        grava("21b-menu-offset-digitado");

        /* v53: os grupos do menu, a janela de pasta - o BANKS (3 itens) e o CHANNEL (7, o maior) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        menu_em(NOS_GRUPOS, grupo("BANKS"));
        telas_b(1, 0);
        grava("40-menu-grupos-banks");
        menu_em(NOS_GRUPOS, grupo("CHANNEL"));
        telas_b(1, 0);
        grava("41-menu-grupos-channel");
        menu_em(NOS_GRUPOS, grupo("WATCH"));
        telas_b(1, 0);
        grava("42-menu-grupos-watch");

        /* v55: escolhendo o item dentro do grupo, na mesma janela - o cursor num cartao e o valor em
         * "L" embaixo (das linhas que o motor montou para ele); o CHANNEL (7 itens + o valor) rola */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        menu_no("TX", "ROGER");
        LINHA(0, 1, "BEEP 2");
        LINHA(1, 2, "COIN");
        LINHA(2, 1, "TONE1200");
        telas_b(1, 0);
        grava("43-menu-item-roger");
        menu_no("BANKS", "NAME");
        memoria[0x14C00] = 7;
        LINHA(0, 0, "MOTOROLA");
        LINHA(1, 0, "");
        LINHA(2, 0, "");
        telas_b(1, 0);
        grava("44-menu-item-nome");
        memoria[0x14C00] = 0;
        menu_no("CHANNEL", "ENCRYPT");
        LINHA(0, 2, "OFF");
        LINHA(1, 1, "ON");
        LINHA(2, 0, "");
        telas_b(1, 0);
        grava("45-menu-item-rola-para-baixo");
        menu_no("CHANNEL", "BANDWIDTH");
        LINHA(0, 1, "WIDE");
        LINHA(1, 2, "NARROW");
        telas_b(1, 0);
        grava("46-menu-item-rola-para-cima");
        menu_no("SYSTEM", "RESET");
        LINHA(0, 2, "VFO");
        LINHA(1, 1, "ALL");
        telas_b(1, 0);
        grava("47-menu-item-sem-valor");
        /* v58: o cursor no 3o item, com o valor - o cartao (y 63..87) atravessa a divisa das faixas do
         * firmware em y 80, e ate a v57 a faixa de baixo nao o pintava */
        menu_no("CHANNEL", "RX MODULATION");
        LINHA(0, 2, "FM");
        LINHA(1, 1, "AM");
        LINHA(2, 0, "");
        telas_b(1, 0);
        grava("47b-menu-item-terceiro");

        /* v56: o menu do radio na janela de pasta, com "RADIO" e a banda no titulo. v176: em duas pastas, como o
         * principal; escolhendo a pasta, a barra acesa com o OK, os itens dela e os dois pontos: a dos ajustes no FM (so o
         * MODE) e a CH MEMORY */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        memoria[0x12A1B] = 0;
        poe32(0x14BF4, RADIO_TAB_PASTAS);
        memoria[0x14BF8] = 2;
        memoria[0x14BFA] = 0;
        telas_b(1, 0);
        grava("49a-menu-radio-pastas");
        memoria[0x14BFA] = 1;
        telas_b(1, 0);
        grava("49b-menu-radio-pastas-memoria");
        /* dentro da pasta dos ajustes, no USB os 5, o BW com o valor */
        memoria[0x12A1B] = 3;
        poe32(0x14BF4, RADIO_TAB_AJUSTES_SSB);
        memoria[0x14BF8] = 5;
        memoria[0x14BFA] = 2;
        LINHA(0, 1, "1.2K");
        LINHA(1, 2, "2.2K");
        LINHA(2, 1, "3.0K");
        telas_b(1, 0);
        grava("49-menu-radio-usb");
        /* dentro da CH MEMORY: o NAME, com a seta da lista e a memoria em uso no "L" (como o CH NAME) */
        poe32(0x14BF4, RADIO_TAB_MEMORIAS);
        memoria[0x14BF8] = 3;
        memoria[0x14BFA] = 0;
        LINHA(0, 0, "01 - NOTICIAS");
        LINHA(1, 0, "02 - MUSICA");
        LINHA(2, 0, "05 - 99.90");
        telas_b(1, 0);
        grava("50-menu-radio-memoria");
        /* os 4 ajustes do AM */
        memoria[0x12A1B] = 1;
        poe32(0x14BF4, RADIO_TAB_AJUSTES);
        memoria[0x14BF8] = 4;
        memoria[0x14BFA] = 0;
        LINHA(0, 1, "FM");
        LINHA(1, 2, "AM");
        LINHA(2, 1, "LSB");
        telas_b(1, 0);
        grava("51-menu-radio-am");
        memoria[0x14BFA] = 2;                /* v58: o 3o item (v176: o STEP do AM) */
        LINHA(0, 1, "1K");
        LINHA(1, 2, "5K");
        LINHA(2, 1, "10K");
        telas_b(1, 0);
        grava("51b-menu-radio-terceiro");
        memoria[0x14BFA] = 0;
        LINHA(0, 1, "FM");
        LINHA(1, 2, "AM");
        LINHA(2, 1, "LSB");
        strcpy((char *)&memoria[0x15494], "MODE");
        memoria[0x14BF9] = 1;
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("52-menu-radio-aberto");

        /* o VERSION aberto (v55): so leitura, sem cursor - o EXIT o fecha */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "VERSION");
        menu_no("SYSTEM", "VERSION");
        memoria[0x14C00] = 8;
        memoria[0x14BF9] = 1;
        LINHA(0, 0, "Firmware:V2.7T");
        LINHA(1, 0, "Hardware:V01T32");
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("48-menu-version-aberto");

        /* v187: o MEMORY aberto, no molde do VERSION: as tres linhas como o memoria_exibe as monta */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        strcpy((char *)&memoria[0x15494], "MEMORY");
        menu_no("SYSTEM", "MEMORY");
        memoria[0x14C00] = 8;
        memoria[0x14BF9] = 1;
        LINHA(0, 0, "FLASH 1MB FREE 194K");
        LINHA(1, 0, "DATA 1MB FREE 228K");
        LINHA(2, 0, "RAM 208K USED 125K");
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("48b-menu-memory-aberto");

        /* v59: a pasta CALIBRATION nos grupos, o COMPRESSOR na pasta MIC e o CRYSTAL FINE, na pasta e
         * aberto (as linhas como o cristal_exibe as monta) */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        menu_em(NOS_GRUPOS, grupo("CALIBRATION"));
        telas_b(1, 0);
        grava("53-menu-grupos-calibration");
        menu_no("MIC", "COMPRESSOR");
        LINHA(0, 1, "LOW");
        LINHA(1, 2, "MID");
        LINHA(2, 1, "HIGH");
        telas_b(1, 0);
        grava("54-menu-mic-compressor");
        menu_no("CALIBRATION", "CRYSTAL FINE");
        LINHA(0, 1, "+110 Hz");
        LINHA(1, 2, "+120 Hz");
        LINHA(2, 1, "+130 Hz");
        telas_b(1, 0);
        grava("55-menu-calibration-cristal");
        strcpy((char *)&memoria[0x15494], "CRYSTAL FINE");
        memoria[0x14BF9] = 1;
        memoria[0x14C10] = 1;
        telas_b(1, 0);
        grava("56-menu-cristal-aberto");
        memoria[0x14BF9] = 0;

        /* v61: o BRIGHTNESS na pasta DISPLAY, com o valor em 35% */
        menu_no("DISPLAY", "BRIGHTNESS");
        LINHA(0, 1, "60%");
        LINHA(1, 2, "35%");
        LINHA(2, 1, "20%");
        telas_b(1, 0);
        grava("58-menu-display-brightness");

        /* v108: a pasta AUDIO nos grupos (o EQ, o EXPANDER, a NOISE GATE e a DE-EMPHASIS), e o EQ BASS dela
         * em +2 dB */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        menu_em(NOS_GRUPOS, grupo("AUDIO"));
        telas_b(1, 0);
        grava("63-menu-grupos-audio");
        menu_no("AUDIO", "EQ BASS");
        LINHA(0, 1, "+1 dB");
        LINHA(1, 2, "+2 dB");
        LINHA(2, 1, "+3 dB");
        telas_b(1, 0);
        grava("63b-menu-audio-eq-bass");

        /* v59 e v62: o menu aberto recebendo (o estado da recepcao em 4, que o b_sinal acompanha e o
         * le_estado le) - o lado em evidencia na barra de cima, no lugar dos icones: o B pelo nome, a C
         * (TRIPLE, a C no lado B) pela frequencia, um nome longo cortado antes da tensao, e o sinal sumindo */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        memoria[0x15E04] = 1;
        memoria[0x15367] = 4;
        memoria[0x129D4] = 1;              /* v63: o audio da recepcao aberto */
        menu_em(NOS_GRUPOS, grupo("AUDIO"));
        telas_b(1, 0);
        grava("57-menu-recebendo-b");
        previa_vista = 3;
        previa_mdf_c = 1;
        telas_b(1, 0);
        grava("57b-menu-recebendo-c");
        previa_vista = 0;
        previa_mdf_c = 0;
        memoria[0x15E04] = 0;
        lado(0, 44062500, 44062500, "REPETIDORA 2", 101, 0, 0);
        telas_b(1, 0);
        grava("57c-menu-recebendo-nome-longo");
        memoria[0x15367] = 2;
        memoria[0x129D4] = 0;
        telas_b(1, 0);
        grava("57d-menu-sinal-sumiu");

        /* v65: as pastas MORSE e APRS, o indicativo, a velocidade, uma mensagem de 37 letras no editor (em
         * duas linhas) e a tela do APRS RX, com uma mensagem para o meu indicativo em ambar */
        BASE_TELAS();
        memoria[0x1533D] = 1;
        menu_em(NOS_GRUPOS, grupo("APRS (SMS)"));
        telas_b(1, 0);
        grava("59-menu-grupos-aprs");
        menu_no("APRS (SMS)", "CALLSIGN");     /* o texto exibido (v83) */
        LINHA(0, 0, "PY2ABC");
        telas_b(1, 0);
        grava("59b-menu-aprs-callsign");
        menu_no("MORSE", "SPEED");
        LINHA(0, 1, "14 WPM");
        LINHA(1, 2, "15 WPM");
        LINHA(2, 1, "16 WPM");
        telas_b(1, 0);
        grava("60-menu-morse-speed");
        menu_no("KEYS", "PF3 LONG");
        LINHA(0, 2, "MONITOR");
        LINHA(1, 1, "FLASHLIGHT");
        LINHA(2, 0, "");
        telas_b(1, 0);
        grava("60k-menu-pf3-long");
        /* V4.0T: o CUSTOM do ROGER (v164) e o THRESHOLD da pasta SCAN (v167), para o README */
        menu_no("TX", "ROGER");
        LINHA(0, 1, "TONE1200");
        LINHA(1, 2, "CUSTOM 1");
        LINHA(2, 0, "");
        telas_b(1, 0);
        grava("60m-menu-roger-custom");
        menu_no("SCAN", "THRESHOLD");
        LINHA(0, 1, "S3");
        LINHA(1, 2, "S4");
        LINHA(2, 1, "S5");
        telas_b(1, 0);
        grava("60n-menu-scan-threshold");
        /* V4.3T: o CABLE SPEED da pasta SYSTEM (v178), com o padrao de fabrica gravado, para o README */
        menu_no("SYSTEM", "CABLE SPEED");
        LINHA(0, 2, "57600");
        LINHA(1, 1, "115200");
        LINHA(2, 1, "460800");
        telas_b(1, 0);
        grava("60o-menu-cable-speed");
        /* v198: o QUICK ACCESS na KEYS, com as vagas usadas no "L", o PF2 nele e a TOOLS com o SSTV */
        menu_no("KEYS", "QUICK ACCESS");
        LINHA(0, 0, "SQL, AUDIO, SCAN");
        LINHA(1, 0, "");
        LINHA(2, 0, "");
        memoria[0x14C10] = 0;
        memoria[0x14BF9] = 0;
        telas_b(1, 0);
        grava("60p-menu-keys-quick-access");
        strcpy((char *)&memoria[0x15494], "PF2");
        menu_no("KEYS", "PF2");             /* v200: todas as funcoes (o PTTB e so do PF2 LONG) */
        LINHA(0, 1, "FLASHLIGHT");
        LINHA(1, 2, "QUICK ACCESS");
        LINHA(2, 1, "BAND");                /* v210 */
        memoria[0x14C10] = 1;
        memoria[0x14BF9] = 1;
        telas_b(1, 0);
        grava("60q-menu-pf2-quick-access");
        memoria[0x14C10] = 0;
        menu_em(NOS_GRUPOS, grupo("TOOLS"));
        telas_b(1, 0);
        grava("60r-menu-grupos-tools");
        /* v206 e v207: a STYLE nas pastas e o THEME dela, com a tela no tema, e o KEYPAD da SYSTEM, para o README e a wiki */
        memoria[0xD4A8] = 0x5E;
        memoria[0xD4AB] = 3;
        menu_em(NOS_GRUPOS, grupo("STYLE"));
        telas_b(1, 0);
        grava("60s-menu-grupos-style");
        menu_no("STYLE", "THEME");
        strcpy((char *)&memoria[0x15494], "THEME");
        memoria[0x14C10] = 1;
        LINHA(0, 1, "CYAN");
        LINHA(1, 2, "PURPLE");
        LINHA(2, 1, "PINK");
        telas_b(1, 0);
        grava("60t-menu-style-theme");
        memoria[0xD4A8] = memoria[0xD4AB] = 0;
        menu_no("SYSTEM", "KEYPAD");
        strcpy((char *)&memoria[0x15494], "KEYPAD");
        memoria[0x14C10] = 0;
        LINHA(0, 2, "BJ-8300");
        LINHA(1, 1, "HF123D");
        LINHA(2, 1, "BJ-7800");             /* v210 */
        telas_b(1, 0);
        grava("60u-menu-system-keypad");
        BASE_TELAS();
        memoria[0x1533D] = 1;
        {
            /* dois registros do historico (v74: a tela os le da flash), aqui num canto do chip imitado */
            static const char *const rx[2] = {
                "PU2XYZ-9> OLA, RECEBI O SEU TESTE DO BJ-8300. ESTOU NA ESTRADA E CHAMO DE NOVO MAIS TARDE, 73",
                "PY2ARS-14: 23 18.07S 046 35.59W DIGI REDE APRS-S"};
            static u16 num[7] = {0, 1, 57, 9, 3, 2, 1};   /* o FILTER ligado, posicao, quantos, S, B, F */
            unsigned i;

            for (i = 0; i < 2; i++) {
                chip[0x8000 + i * 128] = 0x5A;
                chip[0x8001 + i * 128] = i == 0;
                strcpy((char *)chip + 0x8002 + i * 128, rx[i]);
            }
            tela_sstv("WAITING", "", 0, 120);         /* v188: o SSTV esperando, sem ouvir nada */
            grava("63-sstv-espera");
            tela_sstv("WAITING", "PD120", 1903, 14200);   /* ouvindo o tom de 1900 Hz, com o ultimo modo */
            grava("63b-sstv-ouvindo");
            tela_sstv("NO MEMORY", "", 0, 0);
            grava("63c-sstv-sem-memoria");
            tela_sstv_ajuda();                            /* a ajuda, na tecla # */
            grava("63d-sstv-ajuda");
            {   /* v190: a tela SIGNAL, recebendo (um transmissor 125 Hz acima, com o tom de 1750) e no chiado */
                /* o S pela regua da tela principal (v197): o 0x67 acima do S1 da faixa, 89 em UHF */
                struct medidas m = {-73, 72, 125, 1750, 96, 18, 70, 8, 0, 174 - 89, 1, 1, 0, 0, 0, 0};

                tela_sinal(&m, 0);
                grava("64-signal");
                m.sql_s = 7;                              /* v197: o SET SQL (#) acabou de gravar S7, 65% e 70 dB */
                m.sql_snr = 9;
                m.sql_voz = 10;
                tela_sinal(&m, 0);
                grava("64d-signal-set-sql");
                m.sql_s = 0;
                m.rastreio = 1;                           /* o TRACK ligado: o desvio total do transmissor */
                m.desvio = 2480;
                m.dbm = -56;
                m.sobre_s1 = 208 - 89;                    /* S9+11 */
                tela_sinal(&m, 0);
                grava("64c-signal-track");
                m.rastreio = 0;
                m.desvio = 125;
                m.dbm = -101;                             /* o chiado da foto do dono (03/12): S7 na escala da IARU */
                m.sobre_s1 = 118 - 89;
                m.snr = 23;
                m.desvio = m.tom = MEDIDA_NADA;
                m.audio = 73;
                m.abaixo = 25;
                m.acima = 40;
                m.ruido = 46;
                m.glitch = 49;
                m.aberto = 0;
                tela_sinal(&m, 0);
                grava("64b-signal-chiado");
            }
            {   /* v190: a cascata, com dois sinais fortes fixos, um intermitente e o ruido */
                static unsigned char atual[80], linhas[CASCATA_LINHAS][80];
                unsigned r, i, v;

                for (r = 0; r < CASCATA_LINHAS; r++)
                    for (i = 0; i < 80; i++) {
                        v = 34 + (r * 7 + i * 13) % 9;                       /* o ruido, perto de -122 dBm */
                        if (i >= 21 && i <= 23)
                            v = i == 22 ? 105 : 82;                           /* um repetidor forte */
                        if (i >= 56 && i <= 57 && (r / 3) % 3 != 2)
                            v = 74;                                           /* um sinal que vai e volta */
                        if (i == 40 && r % 8 < 3)
                            v = 92;                                           /* uma conversa no centro */
                        linhas[r][i] = (unsigned char)v;
                    }
                for (i = 0; i < 80; i++)
                    atual[i] = linhas[0][i];
                tela_cascata(atual, &linhas[0][0], 14550000, 1250, 0, 0, "");
                grava("65-waterfall");
                tela_cascata(atual, &linhas[0][0], 12000000, 833, 1, 1, "");   /* congelada, em AM, no passo de 8,33 kHz */
                grava("65b-waterfall-hold");
                tela_cascata(atual, &linhas[0][0], 14550000, 1250, 0, 0, "4390");   /* digitando o centro */
                grava("65c-waterfall-digitando");
            }
            tela_aprs(0x8000, 0x8080, 0, num, 15);
            grava("62-aprs-rx");
            tela_aprs(0x8000, 0x8080, 1, num, 15);
            grava("62b-aprs-rx-aberta");
            num[0] = 1;                    /* a tecla 0 desligou o FILTER (v111) */
            tela_aprs(0x8000, 0x8080, 0, num, 15);
            grava("62c-aprs-rx-sem-filtro");
            /* v210: a mensagem que eu mandei, na cor dela, entre a confirmacao que voltou e as recebidas */
            num[0] = 0;
            {
                static const char *const tx[2] = {"PU2XYZ-9> ACK 12", "TO PU2XYZ-9: RECEBI SIM, CHEGO EM 10 MINUTOS"};

                for (i = 0; i < 2; i++) {
                    memset(chip + 0x8200 + i * 128, 0, 128);
                    chip[0x8200 + i * 128] = 0x5A;
                    chip[0x8201 + i * 128] = (u8)(1 + i);
                    strcpy((char *)chip + 0x8202 + i * 128, tx[i]);
                }
                tela_aprs(0x8200, 0x8280, 0, num, 15);
                grava("62k-aprs-enviada");
                tela_aprs(0x8280, 0x8000, 1, num, 15);
                grava("62l-aprs-enviada-aberta");
            }
            /* v112: a caixa por cima da tela, o editor de nome no item TO: o # abre a da mensagem (vazia, e
             * aqui ja digitada) e o # segurado a do TO (com o gravado) */
            num[0] = 0;
            tela_aprs(0x8000, 0x8080, 0, num, 15);
            memoria[0x1533D] = 1;
            memoria[0x14BF2] = 1;
            memoria[0x14C00] = 7;
            memoria[0x14BF9] = 1;
            memoria[0x14BFA] = 5;          /* o item TO: no CALLSIGN, o titulo e outro (v138) */
            digitando("OLA, TUDO BEM? 73");
            memoria[0x14A36] = 37;
            memoria[0x14A38] = 1;
            caixa_b();
            grava("62d-aprs-caixa-mensagem");
            /* v138: sem indicativo, o # pede o CALLSIGN na mesma caixa, e gravado abre a da mensagem */
            tela_aprs(0x8000, 0x8080, 0, num, 15);
            memoria[0x14BFA] = 0;
            digitando("PY2ABC");
            memoria[0x14A36] = 6;
            caixa_b();
            grava("62f-aprs-caixa-callsign");
            memoria[0x14BFA] = 5;
            tela_aprs(0x8000, 0x8080, 0, num, 15);
            memoria[0x14BF2] = 2;
            digitando("PU2XYZ-9");
            memoria[0x14A36] = 9;
            caixa_b();
            grava("62e-aprs-caixa-to");
            /* v144: a tela do Morse: o historico, uma mensagem chegando (na RAM, no radio) e a caixa do #, com o ultimo
             * texto */
            {
                static const char *const mx[3] = {"CQ CQ DE PY2ABC PY2ABC K", "QTH BRAGANCA PTA", "PY2XYZ DE PY2ABC"};
                static u16 nm[7] = {0, 1, 3, 15, 0, 0, 0};

                for (i = 0; i < 3; i++) {
                    memset(chip + 0x8000 + i * 128, 0, 128);
                    chip[0x8000 + i * 128] = 0x5A;
                    strcpy((char *)chip + 0x8002 + i * 128, mx[i]);
                }
                memoria[0x14BF2] = 0;
                memoria[0x1533D] = 0;
                tela_aprs(0x8000, 0x8080, 64, nm, 15);
                grava("62g-morse-messages");
                tela_aprs(0x8100, 0x8000, 64, nm, 15);
                grava("62h-morse-chegando");
                chip[0x8001] = 2;              /* v210: a minha, na cor das enviadas */
                tela_aprs(0x8000, 0x8080, 64, nm, 15);
                grava("62m-morse-enviada");
                chip[0x8001] = 0;
                tela_aprs(0, 0, 33, 0, 15);
                grava("62j-enviando");
                tela_aprs(0x8000, 0x8080, 64, nm, 15);
                memoria[0x1533D] = 1;
                memoria[0x14BF2] = 1 | 16;
                memoria[0x14BFA] = 0;
                memoria[0x14C00] = 7;
                memoria[0x14BF9] = 1;
                digitando("CQ CQ DE PY2ABC");
                memoria[0x14A36] = 37;
                caixa_b();
                grava("62i-morse-caixa");
                tela_aprs(0x8000, 0x8080, 64, nm, 15);
                digitando("CQ CQ DE PY2ABC PY2ABC K 73 GL 5NN TU");
                memoria[0x14A36] = 37;
                memoria[0x14A38] = 1;
                caixa_b();
                grava("61-editor-mensagem-37");
                tela_aprs(0x8000, 0x8080, 64, nm, 15);
                digitando("CQ CQ DE PY2ABC K 73");
                caixa_b();
                grava("61b-editor-mensagem-20");
            }
            memoria[0x14BF2] = 0;
        }

        BASE_TELAS();
        memoria[0x1533D] = 17;
        memoria[0x148D0] = 2;              /* o estado do scan QT, como o firmware o deixa (v162: o app o le) */
        telas_b(17, 1);
        grava("12-scanqt-rodando");
        memoria[0x148D0] = 1;
        telas_b(17, 0);
        grava("13-scanqt-parado");
        /* v186: o tom achado, como no radio - a tela do SCANNING e, por cima, a rotina do tom (0x01E45BD2) com os
         * argumentos dos chamadores de fabrica; depois o firmware deixa o estado em 3 (0x01E47E84) */
        memoria[0x148D0] = 2;
        telas_b(17, 1);
        b_scanqt_tom(1, 1365, 0);
        memoria[0x148D0] = 3;
        grava("13b-scanqt-ctcss");
        memoria[0x148D0] = 2;
        telas_b(17, 1);
        b_scanqt_tom(2, 023, 1);
        memoria[0x148D0] = 3;
        grava("13c-scanqt-dcs");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        RADIO_EM(10210);                          /* 102,10 MHz */
        memoria[0x14CCF] = 30;                    /* nivel 5 */
        telas_b(2, 0);
        grava("14-radio-fm");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        memoria[0x12A1B] = 1;                     /* AM */
        memoria[0x14CA5] = 1;                     /* MW */
        RADIO_EM(540);                            /* abaixo de 1000 sai em kHz */
        memoria[0x129F9] = 1;                     /* memorias */
        memoria[0x14CB4] = 2;                     /* a terceira */
        strcpy((char *)&chip[0xC110 + 2 * 16], "RADIO BAND");
        memoria[0x14CCF] = 45;                    /* nivel 7 */
        memoria[0x12A6F] = 2;                     /* passo 10K */
        memoria[0x14CD4] = 2;                     /* mudando o BW */
        telas_b(2, 0);
        grava("15-radio-am-mudando-bw");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        memoria[0x12A1B] = 2;                     /* LSB */
        RADIO_EM(7074);                           /* 7,074 MHz */
        memoria[0x14CCF] = 75;                    /* S9 + 20 */
        memoria[0x12A6E] = 0;                     /* passo 1K */
        memoria[0x14CBA] = 3;                     /* 2.2K */
        memoria[0x14CBB] = 1;                     /* LNA 0 */
        memoria[0x14CBC] = (u8)-300;              /* BFO -300 */
        memoria[0x14CBD] = (u16)-300 >> 8;
        memoria[0x14CD4] = 4;                     /* mudando o BFO */
        telas_b(2, 0);
        grava("16-radio-lsb-mudando-bfo");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        RADIO_EM(10210);
        memoria[0x14CCF] = 30;
        digitando("98");                          /* 0x01E49078: "98-.--" MHz */
        telas_b(2, RADIO_DIGITANDO);
        grava("22-radio-digitando");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        RADIO_EM(10210);
        memoria[0x14CCF] = 30;
        telas_b(2, RADIO_BUSCANDO);
        grava("23-radio-seek");

        BASE_TELAS();
        memoria[0x1533D] = 2;
        telas_b(TELA_INICIO_RADIO, 0);
        grava("17-radio-iniciando");

        /* o espectro (modo 20): 160 pontos de 6,25 kHz em 145 MHz, um sinal forte que passou do
         * limite e um fraco, o ruido embaixo, a coluna 95 sendo medida */
        {
            static struct espectro_previa p;
            unsigned c;

            p.inicio = 14500000;
            p.fim = 14500000 + 159 * 625;
            p.atual = 95;
            p.freq = p.inicio + p.atual * 625;
            p.pico = p.inicio + 70 * 625;
            p.dbm = -71;
            p.limite = 40;
            for (c = 0; c < 160; c++) {
                int d1 = (int)c - 70, d2 = (int)c - 124, h = 3 + (c * 7 + c / 3) % 5;

                h += d1 * d1 < 36 ? 50 - d1 * d1 : 0;
                h += d2 * d2 < 16 ? 22 - 3 * (d2 < 0 ? -d2 : d2) : 0;
                p.alturas[c] = h > 64 ? 64 : h;
            }
            BASE_TELAS();
            memoria[0x1533D] = 20;
            espectro_b(&p);
            grava("30-espectro");

            /* o mesmo pelos ganchos, na ordem em que o firmware os chama: a entrada (a limpeza e
             * os pedacos de cima e de baixo), as 5 fatias do grafico (janela, cada coluna com x
             * relativo e o topo de fabrica, a linha do limite) e, no fim da passada, o dBm e o pico.
             * Tem de sair igual ao 30. */
            {
                unsigned k, i;

                BASE_TELAS();
                memoria[0x1533D] = 20;
                telas_b(20, 0);
                b_esp_freq(p.freq);
                b_esp_rotulos(p.pontos, p.passo);
                b_esp_modo(p.modo);
                b_esp_eixo(p.inicio, p.fim);
                for (k = 0; k < 5; k++) {
                    gancho_fatia(k * 32, k * 32 + 32, 49, 113);
                    for (i = 0; i < 32; i++)
                        b_esp_coluna(i, 64 - p.alturas[k * 32 + i], k * 32 + i == p.atual);
                    gancho_limite(0, 31, 64 - p.limite, 64 - p.limite);
                    ENVIA();
                }
                b_esp_dbm(p.dbm);
                b_esp_pico(p.pico);
                grava("32-espectro-pelos-ganchos");
            }

            BASE_TELAS();
            memoria[0x1533D] = 20;
            strcpy((char *)&memoria[0x14A3A], "1452");
            memoria[0x14A35] = 4;
            p.digitando = 1;
            p.pontos = 2;
            p.passo = 5;
            p.modo = 1;
            espectro_b(&p);
            grava("31-espectro-digitando-am");
        }

        /* o DTMF (modo 7) sobre o lado em evidencia, A e depois B */
        limpa();
        lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
        lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
        memoria[0x1533D] = 7;
        digitando("123*5666");
        tela_b();
        grava("24-dtmf-no-a");
        memoria[0x15E04] = 1;
        tela_b();
        grava("25-dtmf-no-b");

        tensao_b(81);
        grava("26-tensao-na-partida");

        /* v198: o QUICK ACCESS (rapido.c), no lugar da tensao do 0 segurado: a lista, vazia com a ajuda, as vagas e a
         * escolha da vaga 4, no fim (as telas da TOOLS) e no meio (as pastas que ja estao em outra vaga, com o numero) */
        limpa();
        lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
        lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
        {
            /* a 4a vaga, o SIGNAL INFO */
            struct rapido_vista r = {RAPIDO_LISTA, 0, 3, 0, 4, {14, 2, 13, FERR_SINAL, 0}, {14, 2, 13, FERR_SINAL, 0}};

            tela_rapido(&r);
            grava("26b-quick-access");
            r.n = 0;
            tela_rapido(&r);
            grava("26c-quick-access-vazio");
            r.modo = RAPIDO_VAGAS;
            r.cursor = 4;
            tela_rapido(&r);
            grava("26d-quick-access-vagas");
            r.modo = RAPIDO_ESCOLHE;
            r.cursor = FERR_SINAL;
            r.inicio = FERR_SINAL - 2;
            tela_rapido(&r);
            grava("26e-quick-access-escolha");
            r.cursor = 14;
            r.inicio = 12;
            tela_rapido(&r);
            grava("26f-quick-access-escolha-usadas");
            /* v207: o aviso do SYSTEM > KEYPAD, para o KSUN HF123D e de volta ao BJ-8300 */
            r.modo = RAPIDO_AVISO;
            r.cursor = 1;
            tela_rapido(&r);
            grava("26g-keypad-aviso-hf123d");
            r.cursor = 0;
            tela_rapido(&r);
            grava("26h-keypad-aviso-bj8300");
            r.cursor = 2;                  /* v210: o BJ-7800 */
            tela_rapido(&r);
            grava("26i-keypad-aviso-bj7800");
        }

        /* v206: a pasta STYLE: o DUAL em cada THEME, com um FREQ COLOR e um S-METER, recebendo no A em evidencia ou no
         * B (a dupla escuta parada nele, com a barra fina do lado de fora); os tres S-METER no GREEN; e, no fim, sem a
         * marca da copia, em que o byte nao vale */
        {
            static const struct { const char *nome; u8 estilo, lado; } estilos[] = {
                {"66-style-blue", 1, 0}, {"66-style-blue-b", 1, 1}, {"66-style-cyan-amber", 2 | 2 << 3, 1},
                {"66-style-purple-theme", 3 | 1 << 3 | 1 << 5, 0}, {"66-style-purple-theme-b", 3 | 1 << 3 | 1 << 5, 1},
                {"66-style-pink-solid", 4 | 2 << 5, 0}, {"66-style-pink-solid-b", 4 | 2 << 5, 1},
                {"66-style-orange", 5, 0}, {"66-style-gray-cyan-solid", 6 | 3 << 3 | 2 << 5, 1}, {"66-style-night", 7, 0},
                {"66-style-night-tudo-b", 7 | 3 << 3 | 1 << 5, 1}, {"66-style-green-theme-b", 1 << 5, 1},
                {"66-style-green-solid-b", 2 << 5, 1}, {"66-style-sem-marca", 0, 0}};
            unsigned k;

            for (k = 0; k < CONTA_DE(estilos); k++) {
                limpa();
                lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
                lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
                memoria[0xD4A8] = estilos[k].estilo ? 0x5E : 0;
                memoria[0xD4AB] = estilos[k].estilo ? estilos[k].estilo : 7;
                memoria[0x15367] = 4;
                memoria[0x15378] = estilos[k].lado;
                tela_b();
                tela_b_medidor(0, estilos[k].lado ? 7 : 9, estilos[k].lado);
                grava(estilos[k].nome);
            }
        }

        /* v210: a etiqueta do manipulador (MORSE > TX KEYER) na barra: o treino, e o QSK recebendo e no ar */
        {
            static const struct { const char *nome; u8 keyer, estado, tx; } manipulador[] = {
                {"67-keyer-pract", 1, 2, 0}, {"67b-keyer-qsk", 2 | 4, 4, 0}, {"67c-keyer-qsk-tx", 2 | 4, 2, 1}};
            unsigned k;

            for (k = 0; k < CONTA_DE(manipulador); k++) {
                limpa();
                lado(0, 44105000, 44105000, "PIGAO 3", 102, 1, 0);
                lado(1, 46256250, 46256250, "BF888-10", 10, 0, 2);
                memoria[0xD4A8] = 0x5E;
                memoria[0xD4BC] = manipulador[k].keyer;
                memoria[0x15367] = manipulador[k].estado;
                memoria[0x14685] = (u8)(2 * manipulador[k].tx);
                memoria[0x14B87] = 1;          /* a trava, no fim da barra */
                tela_b();
                if (manipulador[k].estado == 4)
                    tela_b_medidor(0, 7, 0);
                grava(manipulador[k].nome);
            }
        }
    }

    /* a fonte inteira: as 64 letras e os icones em 1x, e os digitos em 2x */
    for (unsigned y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        texto(4, 4, " !\"#$%&'()*+,-./", 1, COR_TEXTO);
        texto(4, 16, "0123456789:;<=>?", 1, COR_TEXTO);
        texto(4, 28, "@ABCDEFGHIJKLMNO", 1, COR_TEXTO);
        texto(4, 40, "PQRSTUVWXYZ[\\]^_", 1, COR_TEXTO);
        texto(110, 40, ICONE_NOTA " " ICONE_BLUETOOTH " " ICONE_CADEADO, 1, COR_VERDE);
        texto(4, 58, "01234", 2, COR_BRANCO);
        texto(4, 78, "56789", 2, COR_BRANCO);
        texto(4, 100, "2 5 2.5 25", 2, COR_VERDE);
        texto(80, 58, "MEDIA 0123", MEDIA, COR_BRANCO);
        texto(80, 72, "NOISE RED.", MEDIA, COR_TEXTO_AMBAR);
        ENVIA();
    }
    grava("8-fonte");
    return 0;
}
