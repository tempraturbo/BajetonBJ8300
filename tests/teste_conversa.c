/* A conversa do Tempra Link com o radio (v210, docs/engenharia-reversa.md, secao 72), inteira no PC: o mensagem.c e o
 * morse_ble.c de verdade, com o modem, a flash e as teclas do teste_rx.h, e em volta
 *  - o radio: a tela principal, o menu, a busca, a luz, a trava e a TX, como os ganchos os veem;
 *  - o app: pede a cada 200 ms, monta os registros que chegam e manda mensagens, tudo por uma "interrupcao" que cai a
 *    qualquer instante, no meio do que o radio estiver fazendo;
 *  - o ar: pacotes de APRS montados com o proprio ax_quadro, no meio do ruido.
 * Cada cenario e uma lista de passos com hora marcada. Uso: teste_conversa   (tests/teste_conversa.py)
 * Com o RADIO_DLL, so o radio e o ar: o app e o Tempra Link de verdade (radio_dll.c). */
#define TESTE_CONVERSA
#include "../firmware/src/mensagem.c"

#define TEST_BLE_MORSE
static volatile struct morse_job *trabalho;
#define JOB trabalho
static void *ZALLOC(unsigned n) { return calloc(1, n); }
static u32 porta_ptt[2] = {0, 0x1000};
volatile u32 *ptt_c(unsigned n) { (void)n; return porta_ptt; }
#include "../firmware/src/morse_ble.c"

void som_bloco(short *b, unsigned n) { (void)b, (void)n; }
unsigned roger_som(void) { return 0; }

#define LUZ_ACESA   RAM(u8, 0x00015386)
#define AGORA       ((unsigned)(relogio_us / 1000))
#define PASTA(g)    (MENU_BASE + 0x1000u + (g) * 0x100u)

/* ---------- o app ---------- */
struct visto { unsigned char ger, lugar, ambar, morse; char texto[TEXTO_MAX + 1], para[10], id[7]; };
static struct {
    unsigned ligado, tipo, abre, fecha, tem, ger, lugar, estado, estados, reinicios, n, proxima, pedido_id;
    unsigned monta, monta_ger, proximo;    /* o registro em montagem: o byte do lugar, a geracao e o proximo pedaco */
    unsigned char registro[REG_HIST], respostas[16];
    unsigned n_respostas, perdidos, voltas;
    struct visto lista[400];
} app;

static void app_registro(void)
{
    const struct registro_rx *r = (const struct registro_rx *)app.registro;
    unsigned lugar = app.monta & 31, i;
    struct visto *v;

    if (app.tem && !((app.monta_ger == app.ger && lugar == app.lugar + 1) ||
                     (app.monta_ger == ((app.ger + 1) & 255) && lugar == 1))) {
        if (app.monta_ger == app.ger && lugar == app.lugar)
            return;                        /* o mesmo outra vez */
        app.reinicios++;
        app.n = 0;
    }
    v = &app.lista[app.n++];
    app.tem = 1;
    app.ger = v->ger = app.monta_ger;
    app.lugar = v->lugar = lugar;
    v->morse = app.monta >> 5 & 1;
    v->ambar = r->ambar;
    memcpy(v->texto, r->texto, sizeof v->texto);
    memcpy(v->para, r->para, 9);
    v->para[9] = 0;
    for (i = 0; i < 6 && r->id[i] && (u8)r->id[i] != 0xFF; i++)
        v->id[i] = r->id[i];
    v->id[i] = 0;
}

#ifndef RADIO_DLL
static void RESPONDE(const void *p, unsigned n)
{
    const u8 *b = p;

    anda(100);
    if (sum(b, n - 1) != b[n - 1] || b[0] != '~') {
        printf("X resposta com a soma errada\n");
        exit(5);
    }
    if (b[1] == 'm' && n == 5) {
        app.pedido_id = b[2];
        app.respostas[app.n_respostas++ & 15] = b[3];
    } else if (b[1] == 'k' && n == 6) {
        app.estado = b[2];
        app.estados++;
        app.voltas += b[2] == CHAT_VOLTA;
        if ((b[2] & CHAT_ABERTA) && app.tem && (app.ger != b[3] || app.lugar != b[4])) {
            app.reinicios++;
            app.tem = app.n = 0;
        }
    } else if (b[1] == 'h' && n == 20) {
        app.estado = CHAT_ABERTA | (b[2] >> 5 & 1);
        if (!b[4]) {
            memset(app.registro, 0, sizeof app.registro);
            app.monta = b[2] & 127;
            app.monta_ger = b[3];
        } else if (app.monta != (b[2] & 127u) || app.monta_ger != b[3] || b[4] < app.proximo) {
            app.perdidos++;
        }
        memcpy(app.registro + b[4], b + 5, 14);
        app.proximo = b[4] + 14;
        if (b[2] & 128)
            app_registro();
    } else {
        printf("X resposta desconhecida %02x %u\n", b[1], n);
        exit(5);
    }
}
#endif

static void app_pede(void)
{
    u8 q[7] = {'~', 'H', 0, 0, 0, 0, 0};

    q[2] = (u8)(app.tipo | (app.abre && !(app.estado & CHAT_ABERTA) ? CHAT_ABRE : 0) | (app.fecha ? CHAT_FECHA : 0) |
                (app.tem ? 0 : CHAT_TUDO));
    if (app.abre && (app.estado & CHAT_ABERTA) && (app.estado & CHAT_MORSE) != app.tipo) {
        q[2] |= CHAT_ABRE;                 /* a outra conversa: o historico e outro */
        app.tem = app.n = 0;
        q[2] |= CHAT_TUDO;
    }
    q[3] = (u8)app.ger;
    q[4] = (u8)app.lugar;
    q[6] = sum(q, 6);
    chat_recebe(q);
    if (app.abre && (app.estado & CHAT_ABERTA) && (app.estado & CHAT_MORSE) == app.tipo)
        app.abre = 0;                      /* abriu: se o radio a fechar, ela fica fechada */
    if (app.fecha && !(app.estado & CHAT_ABERTA))
        app.fecha--;                       /* por mais 1 s: um OK injetado ainda pode abrir o menu */
}

static void app_manda(unsigned id, unsigned aprs, const char *t)
{
    unsigned n = (unsigned)strlen(t), o, k;
    u8 b[20];

    for (o = 0; o < n; o += k) {
        k = n - o < 14 ? n - o : 14;
        memset(b, 0, sizeof b);
        b[0] = '~';
        b[1] = 'M';
        b[2] = (u8)id;
        b[3] = (u8)(o | (o + k == n) << 7);
        b[4] = (u8)(k | aprs << 7);
        memcpy(b + 5, t + o, k);
        ble_morse_receive(b);
    }
}

/* ---------- os passos do cenario ---------- */
enum { LIGA, ABRE, FECHA, MANDA_MORSE, MANDA_APRS, CANCELA, APERTA, SOLTA, CAIXA_APRS, FIM };
static struct passo { unsigned ms; int acao; unsigned n; const char *texto; } passos[24];
static unsigned n_passos, passo, dentro_da_tela, no_ar, elementos, tom_ligado, id_manda;
static unsigned long long bloco_us;
static char foi_ao_ar[16][64];             /* o que cada TX levou, decodificado do AFSK */
static unsigned n_foi, decodificada, ocupado;

/* O AFSK que esta no DAC de volta a texto, pelo decodificador do proprio radio. */
static void decodifica(void)
{
    const volatile struct afsk_dac *d = DAC_ESTADO;
    struct hdlc h;
    u8 q[136];
    char id[6], *s = foi_ao_ar[n_foi++ & 15];
    unsigned i, n = 0;

    hdlc_comeca(&h, q, sizeof q);
    for (i = 0; i < d->bits && !n; i++)
        n = hdlc_bit(&h, d->linha[i >> 3] >> (i & 7) & 1);
    if (n)
        aprs_texto(s, q, n, "", 0, id);
    else
        strcpy(s, "nada");
}

static void chega(void)
{
    short b[256];
    unsigned t;

    if (ocupado)
        return;
    ocupado = 1;
    if (ESTADO_MSG == 'D') {               /* os blocos do microfone, a 16 kHz */
        if (!decodificada) {
            decodificada = 1;
            decodifica();
            bloco_us = relogio_us;
        }
        for (; relogio_us >= bloco_us; bloco_us += 16000)
            gancho_mic(0, b, sizeof b);
    } else {
        decodificada = 0;
    }
    t = TX_ESTADO == 1 && regs[0x71] != 0;
    elementos += t && !tom_ligado;
    tom_ligado = t;
    if (app.ligado && AGORA >= app.proxima) {
        app.proxima = AGORA + 200;
        app_pede();
    }
    while (passo < n_passos && AGORA >= passos[passo].ms) {
        const struct passo *p = &passos[passo++];

        switch (p->acao) {
        case LIGA: app.ligado = p->n; break;
        case ABRE: app.ligado = app.abre = 1; app.fecha = 0; app.tipo = p->n; break;
        case FECHA: app.fecha = 5; app.abre = 0; break;
        case MANDA_MORSE: app_manda(++id_manda, 0, p->texto); break;
        case MANDA_APRS: app_manda(++id_manda, 1, p->texto); break;
        case CANCELA: b[0] = 0; { u8 c[20] = {'~', 'M', (u8)id_manda, 255, 0}; ble_morse_receive(c); } break;
        case APERTA: tecla_forcada = p->n; break;
        case SOLTA: tecla_forcada = 255; break;
        }
    }
#ifdef RADIO_DLL
    vez_do_app();
#endif
    ocupado = 0;
}

/* ---------- o radio em volta da tela ---------- */
static u8 lida0, lida1, lida2, aceita;
static unsigned grupo, recusas, errados, tx_desde, fim_feito, cauda_ate;

static void ACORDA(void) {}
static void IDA_PTT(void) {}
static void LUZ_ABR(void) { LUZ_ACESA = 1; }

static void MENU_FECHA(void)
{
    if (MODO_TELA == 1)
        MODO_TELA = 0;
}

static void FECHA_TELAS(unsigned x)
{
    unsigned m = MODO_TELA;

    (void)x;
    if (m == 4 || m == 20 || m == 11 || m == 17 || m == 2)
        MODO_TELA = 0;
    else
        MENU_FECHA();
}

static void POSTA_EVENTO(const u8 *e)      /* o 6 fecha o MONITOR (0x01E4BDFE); fora dele, nada */
{
    if (e[1] == 6 && MODO_TELA == 5)
        MODO_TELA = 0;
}

static void INICIO_TX(void)
{
    FECHA_TELAS(0);
    if (MODO_TELA)
        return;
    TX_ESTADO = 1;
    tx_desde = AGORA;
    fim_feito = 0;
    no_ar++;
}

static void fim_da_portadora(void) { cauda_ate = AGORA + 250; }

/* O OK de fabrica, na soltura: com a luz apagada so a acende, e com a trava nao faz nada (0x01E464E8). */
static void aperta_ok(void)
{
    unsigned vale = LUZ_ACESA && !TRAVA;

    LUZ_ABR();
    if (!vale) {
        recusas++;
        return;
    }
    if (!MODO_TELA) {
        MODO_TELA = 1;
        MENU_TABELA = MENU_BASE;
        MENU_NUMERO = (u8)grupo;
    } else if (MENU_TABELA == MENU_BASE) {
        grupo = MENU_NUMERO;
        MENU_TABELA = PASTA(grupo);
        MENU_NUMERO = 3;                   /* o cursor onde ficou */
    } else if (MENU_TABELA == PASTA(GRUPO_APRS) && MENU_NUMERO == ITEM_MESSAGES) {
        dentro_da_tela++;
        aprs_rx_grava();
    } else if (MENU_TABELA == PASTA(GRUPO_MORSE) && !MENU_NUMERO) {
        dentro_da_tela++;
        morse_rx_grava();
    } else {
        errados++;
    }
}

static void volta_do_laco(void)
{
    unsigned k;

    anda(10000 - relogio_us % 10000);
    if (MODO_TELA == 3 && BUSCA_PASSO == 5)    /* a busca para (0x01E46ED2) */
        MODO_TELA = 0;
    lida2 = lida1;
    lida1 = lida0;
    lida0 = (u8)gancho_teclas();
    k = lida0;
    if (k == lida1 && k == lida2 && k != aceita) {
        if (k == 255 && aceita == TECLA_OK) {
            aceita = 255;
            aperta_ok();
        } else if (k == 255 && aceita == TECLA_EXIT) {
            MENU_FECHA();
        }
        aceita = (u8)k;
    }
    gancho_ida_ptt();
    if (TX_ESTADO == 1 && !fim_feito && AGORA - tx_desde >= 60) {
        fim_feito = 1;
        gancho_fim_tx();
    }
    if (TX_ESTADO == 1 && fim_feito && AGORA >= cauda_ate)
        TX_ESTADO = 0;
}

/* ---------- o ar ---------- */
#define SEGUNDOS 130u
static u8 bits_no_ar[SEGUNDOS * 1200];

static void poe_quadro(unsigned ms, const char *origem, const char *info, unsigned digi)
{
    unsigned i = ms * 1200 / 1000, k, j, uns = 0, nivel = 0, n;
    u8 q[200];

    n = ax_quadro(q, origem, (unsigned)strlen(origem), 1, info, (unsigned)strlen(info));
    if (digi) {                            /* o WIDE1 usado: o bit 7 do endereco dele, e o FCS de novo */
        q[20] |= 128;
        k = fcs(q, n - 2);
        q[n - 2] = (u8)k;
        q[n - 1] = (u8)(k >> 8);
    }
#define LINHA(b) (nivel ^= !(b), bits_no_ar[i++] = (u8)nivel)
    for (k = 0; k < 40 * 8; k++)
        LINHA(0x7E >> (k & 7) & 1);
    for (k = 0; k < n; k++)
        for (j = 0; j < 8; j++) {
            unsigned b = q[k] >> j & 1;

            LINHA(b);
            uns = b ? uns + 1 : 0;
            if (uns == 5) {
                LINHA(0);
                uns = 0;
            }
        }
    for (k = 0; k < 2 * 8; k++)
        LINHA(0x7E >> (k & 7) & 1);
}
static void poe_no_ar(unsigned ms, const char *origem, const char *info) { poe_quadro(ms, origem, info, 0); }

/* ---------- os cenarios ---------- */
static int falhas;
static void confere(const char *nome, int ok)
{
    printf("%s: %s\n", nome, ok ? "ok" : "FALHOU");
    falhas += !ok;
}

/* O radio na tela principal com a luz apagada, o teclado travado, o bipe ligado e o cursor do menu noutra pasta. */
static void comeca(void)
{
    struct aprs *a = (struct aprs *)registro_aprs;
    unsigned i;

    interrompe = 0;
    ocupado = 0;
    memset(ram_pc, 0, sizeof ram_pc);
    memset(flash_d, 0xFF, sizeof flash_d);
    memset(registro_aprs, 0, sizeof registro_aprs);
    memset(registro_morse, 0, sizeof registro_morse);
    memset(&app, 0, sizeof app);
    memset(foi_ao_ar, 0, sizeof foi_ao_ar);
    memset(regs, 0, sizeof regs);
    srand(75);
    for (i = 0; i < sizeof bits_no_ar; i++)
        bits_no_ar[i] = (u8)(rand() & 1);
    ar = bits_no_ar;
    ar_n = sizeof bits_no_ar;
    relogio_us = bit_ar = 0;
    armado = capturando = deslocado = fifo_n = avisos = transbordou = vazias = 0;
    n_passos = passo = dentro_da_tela = no_ar = elementos = tom_ligado = id_manda = n_foi = decodificada = 0;
    recusas = errados = fim_feito = cauda_ate = tx_desde = 0;
    lida0 = lida1 = lida2 = aceita = 255;
    tecla_forcada = 255;
    grupo = 5;
    RAM(u32, 0x001E5004) = 0x1000;
    ESTADO_RX = 2;
    BEEP_PROMPT = 1;
    TRAVA = 1;
    a->tam_ind = 6;
    memcpy(a->ind, "N1CALL", 6);
    a->ssid = 7;
    ble_morse_init();
    BLE_HANDLE = 5;
}

static void marca(unsigned ms, int acao, unsigned n, const char *texto)
{
    passos[n_passos++] = (struct passo){ms, acao, n, texto};
}

static void ate(unsigned ms)
{
    interrompe = chega;
    while (AGORA < ms)
        volta_do_laco();
}

/* O registro i do historico do APRS (morse 0) ou do Morse. */
static int historico(unsigned morse, unsigned *anel)
{
    int n;

    TELA_APRS = morse ? TELA_MORSE : 0;
    n = hist_abre(anel);
    return n;
}

static const struct registro_rx *registro(unsigned morse, int i)
{
    unsigned anel;
    int n = historico(morse, &anel);
    u32 e = hist_endereco(n, anel, i < 0 ? n + i : i);

    TELA_APRS = 0;
    return e ? (const struct registro_rx *)flash_em(e, REG_HIST) : 0;
}

static int quantos(unsigned morse)
{
    unsigned anel;
    int n = historico(morse, &anel);

    TELA_APRS = 0;
    return n;
}

/* O app tem o historico do radio, na ordem? O que o anel do radio ja apagou, ele ainda tem. */
static int igual(unsigned morse)
{
    int i, n = quantos(morse), antes = (int)app.n - n;

    if (antes < 0)
        return 0;
    for (i = 0; i < n; i++) {
        const struct registro_rx *r = registro(morse, i);
        const struct visto *v = &app.lista[antes + i];

        if (r->ambar != v->ambar || strcmp(r->texto, v->texto) || v->morse != morse)
            return 0;
    }
    return 1;
}

static int tem(unsigned morse, int i, unsigned ambar, const char *texto)
{
    const struct registro_rx *r = registro(morse, i);
    int ok = r && r->ambar == ambar && !strcmp(r->texto, texto);

    if (!ok)
        printf("    tem %d \"%s\", e nao %u \"%s\"\n", r ? r->ambar : -1, r ? r->texto : "", ambar, texto);
    return ok;
}

static int respostas(const char *esperadas)
{
    unsigned i;

    for (i = 0; esperadas[i]; i++)
        if (i >= app.n_respostas || app.respostas[i] != (unsigned)(esperadas[i] - '0')) {
            printf("    respostas:");
            for (i = 0; i < app.n_respostas; i++)
                printf(" %u", app.respostas[i]);
            printf(", e nao %s\n", esperadas);
            return 0;
        }
    return i == app.n_respostas;
}

/* o radio como estava antes da conversa: na tela principal, com a trava, o bipe e nada pendente */
static int como_estava(void)
{
    return !MODO_TELA && TRAVA == 1 && BEEP_PROMPT == 1 && !TELA_APRS && !INJETA && !ESTADO_MSG && !TX_ESTADO;
}

static void enche(unsigned morse, unsigned n)
{
    struct registro_rx r;
    unsigned anel, i;
    int h = historico(morse, &anel);

    for (i = 0; i < n; i++) {
        memset(&r, 0xFF, sizeof r);
        r.usado = USADO;
        r.ambar = 0;
        r.sobra[0] = 40;
        sprintf(r.texto, "N5CALL-%u: %.*s%u", i % 16, (int)(i * 7 % 90),
                "um texto de tamanho variado, para os pedacos que saem e os que nao precisam sair do radio, com fim ", i);
        r.hora = 1000000u + i;
        hist_grava(&h, &anel, &r);
    }
    TELA_APRS = 0;
}

#ifndef RADIO_DLL
int main(void)
{
    struct aprs *a = (struct aprs *)registro_aprs;
    unsigned i, k, ok, morse;
    char s[80];

    setvbuf(stdout, 0, _IONBF, 0);

    /* 1. abrir e fechar, com a luz apagada, a trava, e o radio em cada tela */
    {
        static const u8 telas[] = {0, 1, 2, 3, 4, 5, 11, 17, 20};   /* o 5, o MONITOR */

        for (morse = 0; morse < 2; morse++) {
            ok = 1;
            for (i = 0; i < sizeof telas; i++) {
                comeca();
                MODO_TELA = telas[i];
                MENU_TABELA = PASTA(3);
                BUSCA_PASSO = 1;
                marca(500, ABRE, morse, 0);
                marca(5000, FECHA, 0, 0);
                ate(4800);                 /* a tela aberta segura o laco ate o app a fechar */
                k = dentro_da_tela == 1 && !recusas && !errados && app.estados && !app.reinicios;
                ate(6500);
                k &= como_estava() && dentro_da_tela == 1 && !(app.estado & CHAT_ABERTA) && LUZ_ACESA;
                if (!k)
                    printf("    tela %u: dentro %u, recusas %u, errados %u, modo %u, trava %u, bipe %u, tela %u, injeta %u\n",
                           telas[i], dentro_da_tela, recusas, errados, MODO_TELA, TRAVA, BEEP_PROMPT, TELA_APRS, INJETA);
                ok &= k;
            }
            sprintf(s, "1. o app abre e fecha a tela %s, com o radio em qualquer uma, travado e apagado",
                    morse ? "do Morse" : "do APRS");
            confere(s, ok);
        }
        ok = 1;
        for (i = 520; i < 2400; i += 40) {     /* desistir em qualquer ponto da abertura */
            comeca();
            marca(500, ABRE, 0, 0);
            marca(i, FECHA, 0, 0);
            ate(5000);
            k = como_estava();
            if (!k)
                printf("    fechada aos %u ms: modo %u, trava %u, bipe %u, tela %u, injeta %u\n", i, MODO_TELA, TRAVA,
                       BEEP_PROMPT, TELA_APRS, INJETA);
            ok &= k;
        }
        confere("1. o app desiste em qualquer ponto da abertura, e a trava e o bipe voltam", ok);
        comeca();
        marca(500, ABRE, 0, 0);
        marca(5000, APERTA, TECLA_EXIT, 0);
        marca(5100, SOLTA, 0, 0);
        ate(12000);
        confere("1. o EXIT no radio fecha a tela, e o app nao a reabre", dentro_da_tela == 1 && !app.estado &&
                TRAVA == 1 && BEEP_PROMPT == 1);
    }

    /* 2. o historico inteiro no app, com pacotes chegando no meio, sem perder nenhum */
    for (morse = 0; morse < 2; morse++) {
        comeca();
        enche(morse, 58);
        k = (unsigned)quantos(morse);
        marca(500, ABRE, morse, 0);
        for (i = 0; !morse && i < 12; i++) {
            sprintf(s, ">pacote numero %u, no meio da leitura", i);
            poe_no_ar(4000 + i * 2500, "N6CALL-3", s);
        }
        marca(40000, FECHA, 0, 0);
        ate(42000);
        confere(morse ? "2. o app le o historico inteiro do Morse" : "2. o app le o historico inteiro do APRS, com 12 pacotes no meio",
                igual(morse) && k == 58 && app.n == (morse ? 58 : 70) && !app.perdidos && !app.reinicios);
        if (!morse) {
            for (i = 0, ok = 1; i < 12; i++) {
                sprintf(s, "N6CALL-3: >pacote numero %u, no meio da leitura", i);
                ok &= tem(0, (int)i - 12, 0, s);
            }
            confere("2. e nenhum pacote se perde", ok && !transbordou && !vazias);
        }
    }

    /* 3. mandar com a tela aberta: a mensagem vai, entra no historico, a tela volta, o eco nao entra, e a confirmacao casa */
    comeca();
    marca(500, ABRE, 0, 0);
    poe_no_ar(3000, "N7CALL", ">antes da mensagem");
    marca(6000, MANDA_APRS, 0, "N2CALL-9 BOM DIA, TUDO CERTO?");
    poe_quadro(12000, "N1CALL-7", ":N2CALL-9 :BOM DIA, TUDO CERTO?{1", 1); /* o meu, repetido por um digipeater */
    poe_no_ar(15000, "N7CALL", ">antes da mensagem");                     /* a copia de um de antes do envio */
    poe_no_ar(18000, "N2CALL-9", ":N1CALL-7 :ack1");
    poe_no_ar(21000, "N2CALL-9", ":N1CALL-7 :TUDO, E AI?{42");             /* pede confirmacao: o radio a manda sozinho */
    poe_no_ar(26500, "N0CALL", "}N1CALL-7>APRS,TCPIP,N0CALL*::N2CALL-9 :BOM DIA, TUDO CERTO?{1");  /* e por um igate */
    poe_quadro(30000, "N1CALL-7", ":N2CALL-9 :OUTRA COISA{9", 1);         /* o meu indicativo noutro radio */
    poe_no_ar(33000, "N1CALL-7", ":N2CALL-9 :BOM DIA, TUDO CERTO?{8");    /* e ele, direto, com o mesmo texto */
    marca(36000, FECHA, 0, 0);
    ate(38000);
    confere("3. o app manda com a tela aberta, e sabe que foi", respostas("12") && app.pedido_id == 1);
    confere("3. o que foi ao ar", !strcmp(foi_ao_ar[0], "N1CALL-7>N2CALL-9: BOM DIA, TUDO CERTO?") && no_ar == 2);
    confere("3. a confirmacao do radio sai sozinha, e nao entra no historico",
            !strcmp(foi_ao_ar[1], "N1CALL-7>N2CALL-9: ACK 42") && quantos(0) == 6);
    confere("3. o historico: a recebida, a enviada, a confirmacao, a resposta, e outro radio com o meu indicativo",
            tem(0, 0, 0, "N7CALL: >antes da mensagem") && tem(0, 1, ENVIADA, "TO N2CALL-9: BOM DIA, TUDO CERTO?") &&
            tem(0, 2, 1, "N2CALL-9> ACK 1") && tem(0, 3, 1, "N2CALL-9> TUDO, E AI?") &&
            tem(0, 4, 0, "N1CALL-7>N2CALL-9: OUTRA COISA") && tem(0, 5, 0, "N1CALL-7>N2CALL-9: BOM DIA, TUDO CERTO?"));
    confere("3. o app tem tudo, com o destino e o numero da enviada",
            igual(0) && !strcmp(app.lista[1].para, "N2CALL-9 ") && !strcmp(app.lista[1].id, "1") &&
            !strcmp(app.lista[2].para, "N2CALL-9 "));
    confere("3. a tela volta depois de cada envio, e fecha no fim", dentro_da_tela == 3 && !recusas && !errados && como_estava());
    confere("3. fechada para mandar, o app sabe que ela volta sozinha", app.voltas > 5 && !app.estado);

    /* 4. sem destino, um status; e o texto mais comprido */
    comeca();
    marca(500, ABRE, 0, 0);
    marca(4000, MANDA_APRS, 0, "         QRV 145.570");
    marca(10000, MANDA_APRS, 0, "N2CALL-151234567890123456789012345678901234567");
    marca(17000, FECHA, 0, 0);
    ate(19000);
    confere("4. sem destino vai um status, e o texto de 37 cabe",
            respostas("1212") && !strcmp(foi_ao_ar[0], "N1CALL-7: >QRV 145.570") &&
            !strcmp(foi_ao_ar[1], "N1CALL-7>N2CALL-15: 1234567890123456789012345678901234567") &&
            tem(0, 0, ENVIADA, "QRV 145.570") && tem(0, 1, ENVIADA, "TO N2CALL-15: 1234567890123456789012345678901234567") &&
            igual(0) && app.lista[0].para[0] == ' ' && !app.lista[0].id[0]);

    /* 5. com um pacote chegando, o envio espera o fim dele; e sem o indicativo, nada vai ao ar */
    comeca();
    marca(500, ABRE, 0, 0);
    poe_no_ar(4000, "N8CALL", ">um pacote que chega na hora do envio");
    marca(4600, MANDA_APRS, 0, "N2CALL   OI");
    marca(12000, FECHA, 0, 0);
    ate(14000);
    confere("5. o envio espera o pacote que esta chegando", respostas("12") &&
            tem(0, 0, 0, "N8CALL: >um pacote que chega na hora do envio") && tem(0, 1, ENVIADA, "TO N2CALL: OI") && igual(0));
    comeca();
    a->tam_ind = 0;
    marca(500, ABRE, 0, 0);
    marca(4000, MANDA_APRS, 0, "N2CALL   OI");
    marca(8000, FECHA, 0, 0);
    ate(10000);
    confere("5. sem o indicativo, o app sabe, nada vai ao ar e a tela volta", respostas("6") && !no_ar && !quantos(0) &&
            dentro_da_tela == 2 && como_estava());

    /* 6. o Morse: mandar, parar no meio, e trocar de conversa */
    comeca();
    marca(500, ABRE, CHAT_MORSE, 0);
    marca(4000, MANDA_MORSE, 0, "CQ");
    marca(16000, MANDA_MORSE, 0, "PARE NO MEIO DISTO");
    marca(20000, CANCELA, 0, 0);
    marca(26000, FECHA, 0, 0);
    ate(28000);
    confere("6. o Morse vai inteiro, o cancelado para, e so o que foi entra no historico",
            respostas("1214") && tem(1, 0, ENVIADA, "CQ") && quantos(1) == 1 && !quantos(0) && igual(1) && no_ar == 2 &&
            dentro_da_tela == 3 && como_estava());
    comeca();
    marca(3000, MANDA_MORSE, 0, "CQ");         /* da tela principal, sem a conversa */
    ate(14000);
    confere("6. da tela principal, os 18 elementos do KA, C, Q e AR, e a tela nao abre",
            respostas("12") && elementos == 18 && tem(1, 0, ENVIADA, "CQ") && !dentro_da_tela && como_estava());
    comeca();
    enche(1, 3);
    enche(0, 4);
    marca(500, ABRE, 0, 0);
    marca(6000, ABRE, CHAT_MORSE, 0);
    marca(12000, FECHA, 0, 0);
    ate(5900);
    k = 0;
    ate(14000);
    confere("6. a outra conversa abre a outra tela, com o historico dela", dentro_da_tela == 2 && !errados && igual(1) &&
            app.n == 3 && como_estava());

    /* 7. o SEND da caixa do radio entra no historico, e o app o ve */
    for (morse = 0; morse < 2; morse++) {
        struct morse *m = (struct morse *)registro_morse;

        comeca();
        a->tam_dest = 6;
        memcpy(a->dest, "N4CALL", 6);
        a->tam_msg = m->tam = 5;
        memcpy(a->msg, "TESTE", 5);
        memcpy(m->texto, "MORSE", 5);
        a->id = 33;
        ESTADO_MSG = morse ? ARMADO_MORSE : ARMADO_APRS;
        TELA_APRS = VOLTA | (morse ? TELA_MORSE : 0);
        TRAVA = 0;
        LUZ_ACESA = 1;
        marca(100, LIGA, 1, 0);
        app.tipo = morse;
        marca(20000, FECHA, 0, 0);
        ate(22000);
        TRAVA = 1;
        confere(morse ? "7. o Morse da caixa do radio entra no historico, e o app o ve"
                      : "7. o APRS da caixa do radio entra no historico, com o numero, e o app o ve",
                tem(morse, 0, ENVIADA, morse ? "MORSE" : "TO N4CALL: TESTE") && igual(morse) && no_ar == 1 &&
                dentro_da_tela == 1 && (morse || !strcmp(app.lista[0].id, "33")) && !app.n_respostas && como_estava());
    }

    /* 8. o historico apagado no radio: o app comeca de novo */
    comeca();
    enche(0, 9);
    marca(500, ABRE, 0, 0);
    marca(6000, APERTA, TECLA_EXIT, 0);
    marca(7000, SOLTA, 0, 0);
    for (i = 0; i < 11; i++) {
        sprintf(s, ">depois de apagar %u", i);
        poe_no_ar(8000 + i * 2000, "N9CALL", s);
    }
    marca(33000, FECHA, 0, 0);
    ate(35000);
    confere("8. apagado no radio, o app comeca de novo, mesmo com mais mensagens que antes", app.reinicios == 1 && app.n == 11 &&
            igual(0) && tem(0, 0, 0, "N9CALL: >depois de apagar 0"));

    /* 9. o historico que nao e nosso: o app sabe */
    comeca();
    flash_d[0x6000] = 'X';
    marca(500, ABRE, 0, 0);
    marca(5000, FECHA, 0, 0);
    ate(4000);
    k = app.estado;
    ate(7000);
    confere("9. com o setor ocupado por outra coisa, nada se grava, e a tela abre e fecha", flash_d[0x6000] == 'X' &&
            flash_d[0x6001] == 0xFF && dentro_da_tela == 1 && !app.n && como_estava());

    printf(falhas ? "%d teste(s) falharam\n" : "todos os testes passaram\n", falhas);
    return falhas != 0;
}
#endif
