/* SSTV (v188): a imagem de TV de varredura lenta, ouvida pelo microfone do radio: o som de fora (um celular, outro
 * radio) tocado perto dele.
 *
 * O que o proprio radio recebe nao da para decodificar (secoes 52 e 53): o audio da recepcao vai do BK4819 ao
 * amplificador e nao chega ao JieLi, e o pino que liga o amplificador (o PR1) leva o microfone junto, pela placa. Por
 * isso a tela deixa o alto-falante desligado, e a ajuda (a tecla #) diz isso. O SSTV leva a imagem na frequencia do tom
 * (1500 Hz o preto, 2300 Hz o branco, 1200 Hz o sincronismo), e nao no volume: o caminho pelo ar deforma a amplitude e
 * quase nao mexe na frequencia. A tela abre o microfone, pelas mesmas rotinas de baixo nivel que a fabrica usa no PTT
 * (0x01E41CBA), sem o DAC e sem a NR. A interrupcao do audio so copia cada bloco de 256 amostras a 16 kHz para um anel
 * de 128 ms, e o laco da tela as consome.
 *
 * O caminho de cada amostra: o corte da corrente continua; a mistura com 2 kHz (8 fases exatas) e o filtro de 31
 * coeficientes (1100 Hz), que tira a imagem do espelho e decima a 8 kHz; a frequencia pelo angulo entre duas
 * amostras complexas seguidas. Dela saem tres coisas:
 *  - o VIS (o cabecalho: 1900 Hz por 300 ms, o bit de partida em 1200, 7 bits e a paridade em 1100/1300 Hz, 30 ms
 *    cada, e o de parada), lido na media de cada milissegundo; o codigo escolhe o modo;
 *  - o sincronismo de cada linha (a frequencia abaixo de 1350 Hz pelo tempo do pulso do modo), que acerta o tempo de
 *    cada linha por um laco de fase e de periodo: o relogio do ADC e o do transmissor nunca batem, e sem isso a
 *    imagem entorta;
 *  - os pixels, 64 ms atras (ATRASO), para o sincronismo de cada linha ja ter sido visto quando os pixels dela
 *    chegam: cada canal de cor e repartido no tempo em 160 colunas, e a media da frequencia em cada uma e o pixel.
 *
 * A imagem vai para a tela inteira pelo maior lado: todo modo e mais largo que alto, entao a largura vira os 160 px
 * da tela, e a altura segue na mesma proporcao (320x256 -> 160x128, 320x240 -> 160x120, 640x496 -> 160x124). Cada
 * pixel da tela e a media dos pixels de origem que caem nele (as colunas pelo tempo, as linhas somadas), o que reduz
 * sem serrilhar e sem guardar a imagem: so uma linha da tela em montagem e quatro prontas, que o laco da tela desenha.
 *
 * Os modos e os tempos sao os do Barber ("Proposal for SSTV Mode Specifications", Dayton 2000); as cores do Robot e
 * do PD, as do slowrx (YCbCr de faixa cheia). O teste do PC (tests/teste_sstv.py) gera o audio de cada modo, com
 * chiado, corte de amplitude e relogio fora, e confere a imagem.
 *
 * Nada aqui tem .data nem .bss: o estado inteiro mora num bloco pedido ao malloc de fabrica na entrada da tela.
 */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef int s32;
typedef short s16;

#define LARGURA      160u
#define ALTURA       128u
#define HZ           8000u                    /* depois da decimacao */
#define UNIDADES(us) ((u32)(us) * 16u / 125u) /* o tempo: 1/16 de amostra a 8 kHz, 128000 por segundo */
#define MS           128u
#define ATRASO       512u                     /* 64 ms: os pixels andam atras do sincronismo */
#define ANEL         1024u
#define VIS_ANEL     640u
#define TAPS         31u
#define FILA         4u
#define ENTRADA      2048u                    /* o anel do microfone: 128 ms */
#define AGENDA       12u
#define LIMIAR_SYNC  1350                     /* entre o sincronismo (1200) e o preto (1500) */
#define MARGEM       64u                      /* 0,5 ms nas pontas de cada canal: o filtro mistura o vizinho */
#ifdef DEPURACAO
#define DEPURA(...)  printf(__VA_ARGS__)
#else
#define DEPURA(...)
#endif

enum { MARTIN, SCOTTIE, ROBOT36, PD };
enum { ESPERA, IMAGEM, FIM, PERDIDA };        /* o estado */

struct modo {
    u8 vis, tipo;
    u16 periodos, altura, largura;            /* periodos: os pulsos de sincronismo da imagem */
    u32 sync_us, canal_us;                    /* o pulso e cada canal de cor (no Robot 36, o Y) */
    char nome[12];
};

/* VIS, familia, periodos, a imagem (altura x largura), o pulso e o canal (Barber). */
static const struct modo MODOS[] = {
    {0x2C, MARTIN, 256, 256, 320, 4862, 146432, "MARTIN 1"},
    {0x28, MARTIN, 256, 256, 320, 4862, 73216, "MARTIN 2"},
    {0x3C, SCOTTIE, 256, 256, 320, 9000, 138240, "SCOTTIE 1"},
    {0x38, SCOTTIE, 256, 256, 320, 9000, 88064, "SCOTTIE 2"},
    {0x4C, SCOTTIE, 256, 256, 320, 9000, 345600, "SCOTTIE DX"},
    {0x08, ROBOT36, 240, 240, 320, 9000, 88000, "ROBOT 36"},
    {0x63, PD, 128, 256, 320, 20000, 170240, "PD90"},
    {0x5F, PD, 248, 496, 640, 20000, 121600, "PD120"},
    {0x62, PD, 200, 400, 512, 20000, 195584, "PD160"},
    {0x60, PD, 248, 496, 640, 20000, 183040, "PD180"},
    {0x61, PD, 248, 496, 640, 20000, 244480, "PD240"},
    {0x5E, PD, 308, 616, 800, 20000, 228800, "PD290"},
};
#define N_MODOS (sizeof MODOS / sizeof MODOS[0])

/* O filtro passa-baixa do I e do Q: 31 coeficientes de Hamming, 1100 Hz a 16 kHz, soma 32768 (-3 dB em 900 Hz,
 * -63 dB de 2 kHz para cima). */
static const s16 FILTRO[TAPS] = {11, -16, -59, -129, -219, -297, -312, -197, 103, 617, 1330, 2174, 3039, 3792, 4305,
                                 4484, 4305, 3792, 3039, 2174, 1330, 617, 103, -197, -312, -297, -219, -129, -59, -16, 11};
/* cos(2 pi 2000 n / 16000), Q14: oito fases exatas */
static const s16 COS8[8] = {16384, 11585, 0, -11585, -16384, -11585, 0, 11585};

struct agendado {                             /* um canal de cor esperado */
    u32 ini, dur;
    s16 linha;
    u8 buf, ultimo;
};

struct sstv {
    /* o microfone, no molde do de fabrica (0x01E41CBA): a saida na lista do ADC (a lista, o priv e o tratador),
     * o objeto do microfone (o ganho em b[+0], a taxa em h[+4], o ADC em [+12]) e o buffer de 512 amostras */
    u32 saida[4];
    u32 mic[8];
    s16 buffer[512];
    /* o que a interrupcao entrega, ate o laco da tela consumir: 128 ms a 16 kHz */
    s16 entrada[ENTRADA];
    volatile u16 ent_ini, ent_fim;
    u16 perdidos;
    /* a entrada */
    s32 dc_x, dc_y;
    s32 ri[TAPS], rq[TAPS];
    u8 pos, fase;
    s32 ai, aq;
    /* a frequencia, a 8 kHz */
    u32 n;
    s16 f[ANEL];
    s16 ma[8];
    s32 ma_soma;
    /* o VIS, em medias de 1 ms */
    u16 vis[VIS_ANEL];
    u16 vis_pos, vis_total;
    s32 vis_soma;
    u8 vis_conta;
    /* o sincronismo */
    u8 em_sync, cand_pos, cand_ok;
    u32 sync_ini;
    u32 cand[8];
    /* a imagem */
    volatile u8 estado, modo, cancela;
    u8 achados, falhas, ag_ini, ag_fim;
    s16 k, k0;
    u32 t0, esperado, periodo, nominal, janela, canal, sync, porch_scottie;
    struct agendado ag[AGENDA];
    u16 soma[LARGURA];
    u8 conta[LARGURA];
    u8 buf[4][LARGURA];
    u16 acc[3][LARGURA];
    u8 acc_n, alt_saida, y0;
    s16 acc_linha;
    /* as linhas prontas, para o laco da tela */
    u16 fila[FILA][LARGURA];
    u8 fila_y[FILA];
    volatile u8 fila_ini, fila_fim;
    volatile u16 linhas;
    /* o que a tela de espera mostra: a frequencia media e o pico do microfone, a cada 1/4 s */
    volatile u16 tom, nivel;
    s32 tom_soma;
    u16 tom_n, pico;
};

/* ---------- o angulo ---------- */

/* atan2(y, x) em 1/32768 de pi (-32768..32767), com erro de ~0,0015 rad: atan(t) ~ t pi/4 + t (1 - t) (0,2447 +
 * 0,0663 t) no primeiro octante. */
static s32 angulo(s32 y, s32 x)
{
    u32 ax = x < 0 ? -x : x, ay = y < 0 ? -y : y, t, u;
    s32 a;

    if (!ax && !ay)
        return 0;
    while ((ax | ay) >> 16) {
        ax >>= 1;
        ay >>= 1;
    }
    if (ax >= ay) {
        t = (ay << 15) / ax;
        u = t * (32768 - t) >> 15;
        a = (t >> 2) + (u * (2552 + (691 * t >> 15)) >> 15);
    } else {
        t = (ax << 15) / ay;
        u = t * (32768 - t) >> 15;
        a = 16384 - (s32)((t >> 2) + (u * (2552 + (691 * t >> 15)) >> 15));
    }
    if (x < 0)
        a = 32768 - a;
    return y < 0 ? -a : a;
}

/* ---------- a imagem ---------- */

static void emite(struct sstv *s)
{
    unsigned x, n = s->acc_n ? s->acc_n : 1, cheia = (u8)(s->fila_fim - s->fila_ini) >= FILA;
    u16 *p = s->fila[s->fila_fim % FILA];

    for (x = 0; x < LARGURA; x++) {
        unsigned r = s->acc[0][x] / n, g = s->acc[1][x] / n, b = s->acc[2][x] / n;

        if (!cheia)
            p[x] = (u16)((r >> 3) << 11 | (g >> 2) << 5 | b >> 3);
        s->acc[0][x] = s->acc[1][x] = s->acc[2][x] = 0;
    }
    if (!cheia) {
        s->fila_y[s->fila_fim % FILA] = (u8)(s->y0 + s->acc_linha);
        s->fila_fim++;
    }
    s->linhas = (u16)(s->acc_linha + 1);
    s->acc_n = 0;
}

/* A linha i da imagem de origem vai para a linha i x altura da tela / altura da imagem; a anterior sai pronta. */
static void linha_comeca(struct sstv *s, unsigned i)
{
    const struct modo *m = &MODOS[s->modo];
    s16 r = (s16)(i * s->alt_saida / m->altura);

    if (r != s->acc_linha) {
        if (s->acc_linha >= 0)
            emite(s);
        s->acc_linha = r;
    }
    s->acc_n++;
}

static unsigned limita(s32 v)
{
    return v < 0 ? 0 : v > 255 ? 255 : (unsigned)v;
}

/* YCbCr de faixa cheia, como o slowrx: R = Y + 1,40 Cr, G = Y - 0,71 Cr - 0,33 Cb, B = Y + 1,78 Cb. */
static void linha_ycc(struct sstv *s, unsigned i, const u8 *y, const u8 *cr, const u8 *cb)
{
    unsigned x;

    linha_comeca(s, i);
    for (x = 0; x < LARGURA; x++) {
        s32 l = 100 * y[x];

        s->acc[0][x] += limita((l + 140 * cr[x] - 17850) / 100);
        s->acc[1][x] += limita((l - 71 * cr[x] - 33 * cb[x] + 13260) / 100);
        s->acc[2][x] += limita((l + 178 * cb[x] - 22695) / 100);
    }
}

static void linha_rgb(struct sstv *s, unsigned i)
{
    unsigned x;

    linha_comeca(s, i);
    for (x = 0; x < LARGURA; x++) {
        s->acc[0][x] += s->buf[2][x];
        s->acc[1][x] += s->buf[0][x];
        s->acc[2][x] += s->buf[1][x];
    }
}

/* O canal acabou: a media de cada coluna vira o valor (1500 Hz = 0, 2300 Hz = 255); o ultimo da linha a monta. */
static void canal_fecha(struct sstv *s, const struct agendado *a)
{
    unsigned x;
    s32 f = 1500;

    for (x = 0; x < LARGURA && !s->conta[x]; x++)
        ;
    if (x < LARGURA)                           /* a coluna sem amostra (a margem) repete a vizinha */
        f = s->soma[x] / s->conta[x];
    for (x = 0; x < LARGURA; x++) {
        if (s->conta[x])
            f = s->soma[x] / s->conta[x];
        s->buf[a->buf][x] = (u8)limita((f - 1500) * 255 / 800);
        s->soma[x] = 0;
        s->conta[x] = 0;
    }
    if (!a->ultimo || a->linha < 0)
        return;
    switch (MODOS[s->modo].tipo) {
    case MARTIN:
    case SCOTTIE:
        linha_rgb(s, a->linha);
        break;
    case ROBOT36:                              /* o Cr nas linhas pares, o Cb nas impares: cada uma usa o da outra */
        linha_ycc(s, a->linha, s->buf[0], s->buf[1], s->buf[2]);
        break;
    default:                                   /* PD: o Y das duas linhas, com o Cr e o Cb do par */
        linha_ycc(s, 2 * a->linha, s->buf[0], s->buf[1], s->buf[2]);
        linha_ycc(s, 2 * a->linha + 1, s->buf[3], s->buf[1], s->buf[2]);
        break;
    }
}

static void agenda(struct sstv *s, u32 ini, u32 dur, s32 linha, unsigned buf, unsigned ultimo)
{
    struct agendado *a = &s->ag[s->ag_fim % AGENDA];

    a->ini = ini;
    a->dur = dur;
    a->linha = (s16)linha;
    a->buf = (u8)buf;
    a->ultimo = (u8)ultimo;
    s->ag_fim++;
}

/* Os canais do periodo k, a partir do sincronismo dele em t. */
static void agenda_periodo(struct sstv *s, s32 k, u32 t)
{
    const struct modo *m = &MODOS[s->modo];
    u32 d = s->canal, i;

    switch (m->tipo) {
    case MARTIN:                               /* pulso, 0,572 ms, G, 0,572, B, 0,572, R, 0,572 */
        for (i = 0; i < 3; i++)
            agenda(s, t + s->sync + UNIDADES(572) + i * (d + UNIDADES(572)), d, k, i, i == 2);
        break;
    case SCOTTIE:                              /* pulso, 1,5 ms, R; 1,5, G e 1,5, B da linha seguinte */
        if (k >= 0)
            agenda(s, t + UNIDADES(10500), d, k, 2, 1);
        if (k + 1 < m->periodos) {
            agenda(s, t + UNIDADES(12000) + d, d, k + 1, 0, 0);
            agenda(s, t + UNIDADES(13500) + 2 * d, d, k + 1, 1, 0);
        }
        break;
    case ROBOT36:                              /* pulso, 3 ms, Y (88), 4,5 + 1,5 ms, a cor (44) */
        agenda(s, t + UNIDADES(12000), d, k, 0, 0);
        agenda(s, t + UNIDADES(106000), d / 2, k, 1 + (k & 1), 1);
        break;
    default:                                   /* PD: pulso, 2,08 ms, Y, Cr, Cb, Y */
        for (i = 0; i < 4; i++)
            agenda(s, t + UNIDADES(22080) + i * d, d, k, i, i == 3);
        break;
    }
}

static u32 periodo_us(const struct modo *m)
{
    switch (m->tipo) {
    case MARTIN:
        return m->sync_us + 4 * 572 + 3 * m->canal_us;
    case SCOTTIE:
        return 13500 + 3 * m->canal_us;
    case ROBOT36:
        return 150000;
    default:
        return 22080 + 4 * m->canal_us;
    }
}

static void imagem_fim(struct sstv *s, unsigned estado)
{
    if (s->acc_linha >= 0 && s->acc_n)
        emite(s);
    s->ag_ini = s->ag_fim = 0;
    s->vis_total = 0;
    s->estado = (u8)estado;
}

/* O VIS acabou agora (t): o modo m comeca. No Martin, no Robot e no PD o primeiro pulso vem logo depois do bit de
 * parada; no Scottie, um pulso de 9 ms e o G e o B da linha 0 vem antes dele (o periodo -1). */
static void imagem_comeca(struct sstv *s, unsigned m, u32 t)
{
    const struct modo *mo = &MODOS[m];
    unsigned x;

    s->modo = (u8)m;
    s->canal = UNIDADES(mo->canal_us);
    s->sync = UNIDADES(mo->sync_us);
    s->periodo = s->nominal = UNIDADES(periodo_us(mo));
    s->janela = s->periodo * 3 / 100;
    if (s->janela < 8 * MS)
        s->janela = 8 * MS;
    if (s->janela > 20 * MS)
        s->janela = 20 * MS;
    s->alt_saida = (u8)(mo->altura * LARGURA / mo->largura);
    s->y0 = (u8)((ALTURA - s->alt_saida) / 2);
    s->acc_linha = -1;
    s->acc_n = 0;
    s->achados = s->falhas = 0;
    s->ag_ini = s->ag_fim = 0;
    s->cand_ok = 0;
    s->linhas = 0;
    for (x = 0; x < LARGURA; x++)              /* a cor neutra, antes da primeira linha do Robot */
        s->buf[1][x] = s->buf[2][x] = 128;
    s->k = 0;
    s->esperado = t;
    if (mo->tipo == SCOTTIE) {
        agenda_periodo(s, -1, t - UNIDADES(1500) - s->canal);
        s->esperado = t + UNIDADES(12000) + 2 * s->canal;
    }
    s->estado = IMAGEM;
}

/* O periodo k: o pulso achado mais perto do esperado, dentro da janela, acerta a fase (metade do erro) e o periodo
 * (1/16 dele, no maximo 3% fora do nominal); sem pulso, segue o esperado. */
static void decide(struct sstv *s)
{
    u32 w = s->k ? s->janela : 20 * MS, t;
    s32 melhor = 0, e, lim = (s32)(s->nominal * 3 / 100);
    unsigned i, achou = 0;

    for (i = 0; i < 8; i++) {
        if (!(s->cand_ok >> i & 1))
            continue;
        e = (s32)(s->cand[i] - s->esperado);
        if ((u32)(e < 0 ? -e : e) <= w && (!achou || (e < 0 ? -e : e) < (melhor < 0 ? -melhor : melhor))) {
            melhor = e;
            achou = 1;
        }
    }
    if (achou) {
        t = s->esperado + melhor;
        s->falhas = 0;
        if (!s->achados) {                     /* o primeiro pulso: a referencia do periodo */
            s->k0 = s->k;
            s->t0 = t;
        }
        if (s->achados < 4) {                  /* travando: o pulso manda na fase; no 4o, o periodo medido */
            if (++s->achados == 4) {
                e = (s32)((t - s->t0) / (u32)(s->k - s->k0)) - (s32)s->nominal;
                s->periodo = s->nominal + (e > lim ? lim : e < -lim ? -lim : e);
            }
        } else {                               /* travado: metade do erro na fase, 1/32 no periodo */
            t = s->esperado + melhor / 2;
            e = (s32)(s->periodo - s->nominal) + melhor / 32;
            s->periodo = s->nominal + (e > lim ? lim : e < -lim ? -lim : e);
        }
    } else {
        s->falhas++;
        t = s->esperado;
    }
    DEPURA("k=%d esperado=%u achou=%u erro=%d t=%u periodo=%u\n", s->k, s->esperado, achou, melhor, t, s->periodo);
    agenda_periodo(s, s->k, t);
    s->k++;
    s->esperado = t + s->periodo;
    if ((s->k == 12 && !s->achados) || s->falhas >= 30)
        imagem_fim(s, PERDIDA);
}

/* A amostra p (ATRASO atras da mais nova): a decisao do periodo seguinte, o canal em curso e o fim da imagem. */
static void pixel(struct sstv *s, u32 p)
{
    const struct modo *m = &MODOS[s->modo];
    u32 t = p * 16;
    struct agendado *a;

    if (s->k < m->periodos && (s32)(t - (s->esperado - (s->k ? s->janela : 20 * MS))) >= 0) {
        decide(s);
        if (s->estado != IMAGEM)
            return;
    }
    while (s->ag_ini != s->ag_fim) {
        a = &s->ag[s->ag_ini % AGENDA];
        if ((s32)(t - (a->ini + a->dur)) >= 0) {
            canal_fecha(s, a);
            s->ag_ini++;
            continue;
        }
        if ((s32)(t - a->ini) >= (s32)MARGEM && a->ini + a->dur - t > MARGEM) {
            unsigned x = (t - a->ini) * LARGURA / a->dur;

            s->soma[x] += s->f[p % ANEL];
            s->conta[x]++;
        }
        return;
    }
    if (s->k >= m->periodos)
        imagem_fim(s, FIM);
}

/* ---------- o VIS ---------- */

/* A media dos valores de "de" a "ate" milissegundos atras (1 = o mais novo). */
static s32 media(const struct sstv *s, unsigned de, unsigned ate)
{
    s32 soma = 0;
    unsigned j;

    for (j = ate; j <= de; j++)
        soma += s->vis[(s->vis_pos + VIS_ANEL - j) % VIS_ANEL];
    return soma / (s32)(de - ate + 1);
}

static unsigned perto(s32 v, s32 alvo, s32 folga)
{
    return v > alvo - folga && v < alvo + folga;
}

/* O cabecalho acabando agora: o bit de parada (1 a 30 ms atras), os 8 bits (241 a 270 ms atras o primeiro), o de
 * partida (271 a 300) e os 300 ms de 1900 Hz antes dele; de cada pedaco de 30 ms so os 20 do meio. Devolve o modo, ou
 * N_MODOS. */
static unsigned vis_confere(const struct sstv *s)
{
    unsigned i, codigo = 0, uns = 0;
    s32 v;

    if (s->vis_total < 600 || !perto(media(s, 25, 6), 1200, 70) || !perto(media(s, 295, 276), 1200, 70))
        return N_MODOS;
    for (i = 0; i < 8; i++) {
        v = media(s, 265 - 30 * i, 246 - 30 * i);
        if (perto(v, 1100, 70)) {
            codigo |= 1u << i;
            uns++;
        } else if (!perto(v, 1300, 70)) {
            return N_MODOS;
        }
    }
    if ((uns & 1) || !perto(media(s, 580, 321), 1900, 100))
        return N_MODOS;
    for (i = 0; i < N_MODOS; i++)
        if (MODOS[i].vis == (codigo & 0x7F))
            return i;
    return N_MODOS;
}

/* O fim do VIS, pela borda do bit de partida: o conferir passa ate 5 ms antes do fim de verdade (as janelas tem folga),
 * e o bit de parada emenda no primeiro pulso, os dois em 1200 Hz. A descida de 1900 para 1200 Hz no comeco do bit de
 * partida, 300 ms antes do fim, e nitida: o valor de cada milissegundo e a media de 8 amostras, e o cruzamento de 1550
 * Hz entre dois deles, interpolado, cai na borda. Sem borda entre 290 e 310 ms atras, o fim e agora. n e a amostra
 * mais nova; o valor de j ms atras cobre as amostras n - 8j + 1 .. n - 8j + 8, com o centro em n - 8j + 4,5. */
static u32 vis_fim(const struct sstv *s, u32 n)
{
    unsigned j;
    s32 a, b;

    for (j = 310; j > 290; j--) {
        a = s->vis[(s->vis_pos + VIS_ANEL - j) % VIS_ANEL];
        b = s->vis[(s->vis_pos + VIS_ANEL - j + 1) % VIS_ANEL];
        if (a >= 1550 && b < 1550)
            return (n - 8 * j + 2400) * 16 + 72 + (u32)((a - 1550) * 128 / (a - b));
    }
    return (n + 1) * 16;
}

/* ---------- cada amostra ---------- */

/* A frequencia de uma amostra a 8 kHz: a medida da tela, o VIS ou o sincronismo, e o pixel atrasado. */
static void frequencia(struct sstv *s, s32 f)
{
    u32 n = s->n;
    s32 g;

    f = f < 800 ? 800 : f > 3000 ? 3000 : f;
    s->f[n % ANEL] = (s16)f;
    s->ma_soma += f - s->ma[n % 8];
    s->ma[n % 8] = (s16)f;
    g = s->ma_soma >> 3;
    s->tom_soma += f;
    if (++s->tom_n == HZ / 4) {
        s->tom = (u16)(s->tom_soma / (HZ / 4));
        s->nivel = s->pico;
        s->tom_soma = 0;
        s->tom_n = 0;
        s->pico = 0;
    }
    if (s->estado != IMAGEM) {
        unsigned m;

        s->vis_soma += f;
        if (++s->vis_conta == 8) {
            s->vis[s->vis_pos] = (u16)(s->vis_soma >> 3);
            s->vis_pos = (u16)((s->vis_pos + 1) % VIS_ANEL);
            if (s->vis_total < VIS_ANEL)
                s->vis_total++;
            s->vis_soma = 0;
            s->vis_conta = 0;
            m = vis_confere(s);
            if (m < N_MODOS) {
                imagem_comeca(s, m, vis_fim(s, n));
                s->em_sync = 1;                /* o bit de parada e o primeiro pulso sao o mesmo 1200 Hz: o pulso */
                s->sync_ini = n + 1;           /* conta daqui */
            }
        }
    } else {
        /* o pulso: da descida abaixo do limiar a subida, com 0,5 a 3 vezes a largura do modo (o primeiro vem colado ao
         * bit de parada). O tempo sai da subida: depois do pulso sempre vem o preto (1500 Hz), e a media de 8 cruza o
         * limiar 3,5 amostras depois do fim dele; a descida depende da cor que vinha antes (do branco, 2 amostras
         * mais tarde que do preto) */
        if (!s->em_sync && g < LIMIAR_SYNC) {
            s->em_sync = 1;
            s->sync_ini = n;
        } else if (s->em_sync && g >= LIMIAR_SYNC) {
            u32 largura = (n - s->sync_ini) * 16;

            s->em_sync = 0;
            if (largura * 2 >= s->sync && largura <= s->sync * 3) {
                s->cand[s->cand_pos] = n * 16 - 56 - s->sync;
                DEPURA("  pulso %u largura %u\n", s->cand[s->cand_pos], largura);
                s->cand_ok |= (u8)(1u << s->cand_pos);
                s->cand_pos = (u8)((s->cand_pos + 1) % 8);
            }
        }
        if (n >= ATRASO)
            pixel(s, n - ATRASO);
    }
    s->n = n + 1;
}

/* Um bloco de amostras a 16 kHz (a interrupcao do audio, ou o teste do PC). */
void sstv_bloco(struct sstv *s, const s16 *d, unsigned n)
{
    unsigned i, j, a;

    if (s->cancela) {
        imagem_fim(s, ESPERA);
        s->cancela = 0;
    }
    for (i = 0; i < n; i++) {
        s32 x = d[i], y = x - s->dc_x + (s->dc_y * 255 >> 8), c, q, si, sq;

        s->dc_x = x;
        s->dc_y = y;
        y = y > 32767 ? 32767 : y < -32767 ? -32767 : y;
        a = (unsigned)(y < 0 ? -y : y);
        if (a > s->pico)
            s->pico = (u16)a;
        c = COS8[s->fase];
        q = COS8[(s->fase + 6) & 7];          /* sin = cos(fase - 90 graus) */
        s->ri[s->pos] = y * c >> 14;
        s->rq[s->pos] = -(y * q >> 14);
        s->pos = (u8)((s->pos + 1) % TAPS);
        s->fase = (u8)((s->fase + 1) & 7);
        if (s->fase & 1)
            continue;
        si = sq = 0;
        for (j = 0; j < TAPS; j++) {
            unsigned k = (s->pos + j) % TAPS;

            si += FILTRO[j] * s->ri[k];
            sq += FILTRO[j] * s->rq[k];
        }
        si >>= 16;
        sq >>= 16;
        /* o angulo de z[n] z*[n-1]: f = 2000 + angulo x 8000 / 2 pi = 2000 + a x 125 / 1024 */
        frequencia(s, 2000 + (angulo(sq * s->ai - si * s->aq, si * s->ai + sq * s->aq) * 125 >> 10));
        s->ai = si;
        s->aq = sq;
    }
}

/* Comeca do zero (o bloco ja vem zerado do malloc; no PC, tambem). */
void sstv_inicia(struct sstv *s)
{
    s->modo = 255;
    s->estado = ESPERA;
}

const char *sstv_nome(unsigned m)
{
    return m < N_MODOS ? MODOS[m].nome : "";
}

/* ---------- a tela (so no radio) ---------- */
#ifndef TESTE_PC
#define RAM(tipo, endereco)       (*(volatile tipo *)(endereco))
#define FIRMWARE(nome, endereco)  __asm__(".set " #nome ", " #endereco)

/* O microfone pelas rotinas que a abertura de fabrica chama (0x01E41CBA) e o fechamento dela (0x01E3FF98). */
FIRMWARE(MIC_ABRE, 0x01E33C2A);        void MIC_ABRE(void *);
FIRMWARE(MIC_GANHO, 0x01E33D22);       void MIC_GANHO(void *, unsigned);
FIRMWARE(MIC_TAXA, 0x01E33D3C);        void MIC_TAXA(void *);          /* 16 kHz */
FIRMWARE(MIC_BUFFER, 0x01E33D44);      void MIC_BUFFER(void *);        /* 512 amostras, blocos de 256 */
FIRMWARE(MIC_COMECA, 0x01E33EE6);      void MIC_COMECA(void *);
FIRMWARE(MIC_FECHA, 0x01E33B78);       void MIC_FECHA(void *);         /* para o ADC */
FIRMWARE(ADC_SAIDA_POE, 0x01E33D5C);   void ADC_SAIDA_POE(void *);
FIRMWARE(ADC_SAIDA_TIRA, 0x01E33ACA);  void ADC_SAIDA_TIRA(void *);
FIRMWARE(ZALLOC, 0x01E1B43E);          void *ZALLOC(unsigned);
FIRMWARE(LIBERA, 0x01E1B43C);          void LIBERA(void *);
#define ADC_CANAIS   RAM(u8, 0x000140B0)   /* b[hdl+16]: os canais abertos do ADC de audio */
#define GANHO_MIC    3u                    /* o que a fabrica poe no PTT (b[0x14A7E] = 3, 0x01E478EA) */

FIRMWARE(JANELA, 0x01E3AD34);          void JANELA(unsigned, unsigned, unsigned, unsigned, unsigned, unsigned);
FIRMWARE(ENVIA, 0x01E3ADBC);           void ENVIA(void);
#define VIDEO        0x00010190u

FIRMWARE(WDT, 0x01E37E76);             void WDT(void);
FIRMWARE(ESPERA_2MS, 0x01E36286);      void ESPERA_2MS(unsigned);
FIRMWARE(COLUNAS, 0x01E43CF4);         void COLUNAS(unsigned);
FIRMWARE(ACORDA, 0x01E39EE4);          void ACORDA(void);
FIRMWARE(DESARMA_DW, 0x01E3FDE4);      void DESARMA_DW(void);
FIRMWARE(TEMPO_MENU, 0x01E484F8);      void TEMPO_MENU(void);
FIRMWARE(AUDIO_DO_CHIP, 0x01E39E22);   void AUDIO_DO_CHIP(unsigned);
FIRMWARE(PEDE_AMPLI, 0x01E39E2C);      void PEDE_AMPLI(unsigned);
FIRMWARE(AMPLI, 0x01E39CFC);           void AMPLI(unsigned);
unsigned remoto_tecla(void);           /* remoto.c: a varredura, ou a tecla do controle remoto */
void tela_sstv(const char *estado, const char *modo, unsigned tom, unsigned nivel);   /* telas.c */
void tela_sstv_ajuda(void);
#define TIQUE_MS     RAM(u32, 0x00014810)
#define SAVE         RAM(u8, 0x00014B6D)
#define SQL_NIVEL    RAM(u8, 0x00014B6C)
#define ESTADO_RX    RAM(u8, 0x00015367)   /* 0 e 1 sintoniza, 2 espera, 3 vigia, 4 recebendo (mensagem.c) */
#define TECLA_OK     2
#define TECLA_EXIT   5
#define TECLA_CERQUILHA 17

static unsigned tecla(void)
{
    unsigned k = remoto_tecla();

    COLUNAS(60);
    return k;
}

static void espera_soltar(void)
{
    while (tecla() != 255) {
        WDT();
        ESPERA_2MS(5);
    }
}

/* Na interrupcao do audio, (priv, amostras, bytes), so a copia para o anel: a conta, 260 B de pilha, roda no laco da tela, que o pilha.py mede (o
 * tratador de fabrica usa 84 B, e a tarefa da interface ja chega aos 740 dela). Anel cheio: o bloco se perde. */
static void tratador(struct sstv *s, s16 *d, unsigned bytes)
{
    unsigned i, n = bytes / 2, fim = s->ent_fim;
    volatile s16 *a = s->entrada;

    if ((u16)(fim - s->ent_ini) > ENTRADA - n) {
        s->perdidos++;
        return;
    }
    for (i = 0; i < n; i++)
        a[(fim + i) % ENTRADA] = d[i];
    s->ent_fim = (u16)(fim + n);
}

/* O que chegou do microfone, em pedacos continuos do anel. */
static void consome(struct sstv *s)
{
    unsigned i, n;

    while (s->ent_ini != s->ent_fim) {
        i = s->ent_ini % ENTRADA;
        n = (u16)(s->ent_fim - s->ent_ini);
        if (n > ENTRADA - i)
            n = ENTRADA - i;
        sstv_bloco(s, s->entrada + i, n);
        s->ent_ini = (u16)(s->ent_ini + n);
    }
}

static void preto(unsigned y0, unsigned y1)
{
    unsigned y;

    for (y = y0; y < y1; y += 32) {
        JANELA(0, LARGURA, y, y + 32 < y1 ? y + 32 : y1, 1, 0);
        ENVIA();
    }
}

/* O audio da recepcao como o squelch de fabrica o abre (0x01E47E0A: o audio do chip e o amplificador pedido, k = 1) e
 * fecha (k = 0). */
static void alto_falante(unsigned k)
{
    AUDIO_DO_CHIP(k);
    PEDE_AMPLI(6 - k);
    AMPLI(k);
}

/* O set do item SSTV RECEIVE: a tela, ate o EXIT. Sem imagem, a espera (o tom e o nivel do microfone, que dizem se ele
 * ouve o som); com o VIS, a imagem, linha a linha; o OK limpa e volta a espera; o # abre a ajuda, que o #, o OK ou o
 * EXIT fecham (uma imagem que comeca tambem). O alto-falante fica desligado: ligado, o PR1 cala o microfone. O PTT nao
 * transmite: o laco de fabrica, que o le, nao roda aqui. */
void sstv_grava(void)
{
    struct sstv *s = 0;
    unsigned k, antes = 255, na_tela = 0, ajuda = 0, visto = ESPERA, era_save = SAVE, x;
    u32 desde = TIQUE_MS - 1000;
    const char *aviso = 0;

    SAVE = 0;
    ACORDA();
    DESARMA_DW();
    alto_falante(0);
    espera_soltar();                          /* o OK que abriu */
    if (ADC_CANAIS)
        aviso = "AUDIO BUSY";
    else if (!(s = ZALLOC(sizeof *s)))
        aviso = "NO MEMORY";
    else {
        sstv_inicia(s);
        s->saida[2] = (u32)s;
        s->saida[3] = (u32)tratador;
        MIC_ABRE(s->mic);
        MIC_GANHO(s->mic, GANHO_MIC);
        MIC_TAXA(s->mic);
        MIC_BUFFER(s->buffer);
        ADC_SAIDA_POE(s->saida);
        MIC_COMECA(s->mic);
    }
    for (;;) {
        WDT();
        k = tecla();
        if (k != antes) {
            if (ajuda && (k == TECLA_CERQUILHA || k == TECLA_OK || k == TECLA_EXIT)) {
                ajuda = 0;                     /* de volta a espera */
                desde = TIQUE_MS - 1000;
            } else if (k == TECLA_EXIT) {
                break;
            } else if (k == TECLA_OK && s) {
                s->cancela = 1;
                na_tela = 0;
                desde = TIQUE_MS - 1000;
            } else if (k == TECLA_CERQUILHA && !na_tela) {
                ajuda = 1;
                tela_sstv_ajuda();
            }
        }
        antes = k;
        if (s && s->estado != visto) {
            visto = s->estado;
            if (visto == IMAGEM) {             /* a imagem nova: a tela toda preta, e as linhas por cima */
                preto(0, ALTURA);
                na_tela = 1;
                ajuda = 0;
            } else if (visto == PERDIDA && !s->linhas) {
                na_tela = 0;                   /* um VIS sem pulso nenhum depois: a espera de novo, com o aviso */
            }
        }
        if (s)
            consome(s);
        while (s && s->fila_ini != s->fila_fim) {
            volatile u16 *v = &RAM(u16, VIDEO);
            const u16 *p = s->fila[s->fila_ini % FILA];
            unsigned y = s->fila_y[s->fila_ini % FILA];

            JANELA(0, LARGURA, y, y + 1, 1, 0);
            for (x = 0; x < LARGURA; x++)
                v[x] = (u16)(p[x] >> 8 | p[x] << 8);
            ENVIA();
            s->fila_ini++;
        }
        if (!na_tela && !ajuda && TIQUE_MS - desde >= 250) {
            desde = TIQUE_MS;
            if (!s)
                tela_sstv(aviso, "", 0, 0);
            else
                tela_sstv(s->estado == PERDIDA ? "NO SYNC" : "WAITING", sstv_nome(s->modo), s->tom, s->nivel);
        }
        ESPERA_2MS(1);
    }
    if (s) {
        MIC_FECHA(s->mic);
        ADC_SAIDA_TIRA(s->saida);
        LIBERA(s);
    }
    if (!SQL_NIVEL)                           /* com o SQL em OFF, aberto de novo, como a fabrica o deixa */
        alto_falante(1);
    /* e sintoniza de novo, como o OK de fabrica (0x01E49A86) e a caixa da MESSAGES (v114): o audio so volta quando a
     * recepcao entra no estado 4, e uma portadora que ja estava no ar na entrada ficaria muda ate a seguinte */
    ESTADO_RX = 0;
    TEMPO_MENU();
    espera_soltar();
    SAVE = era_save;
}

const char titulo_sstv[] = "SSTV";      /* v198: o item da TOOLS (ate a v197, o RECEIVE da pasta SSTV) */
const char *const sstv_opcoes[1] = {"OK TO RECEIVE"};
#endif
