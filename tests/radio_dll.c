/* O radio do teste_conversa.c numa DLL de 32 bits, para o Tempra Link de verdade (o Remoto.pas e o Mensagens.pas, no
 * TesteTempraLink) conversar com o mensagem.c e o morse_ble.c de verdade (tempralink/testes/ProvaRadio.pas).
 * O radio e uma fibra: o radio_anda o deixa correr ate a hora pedida, e ele para onde estiver, no meio de um laco, como o
 * BLE o interrompe. O que o app escreve entra ali, e o que o radio responde fica para o radio_le.
 * Compilar: python -I tests/radio_dll.py <saida.dll> */
#define RADIO_DLL
static void vez_do_app(void);
#include "teste_conversa.c"

/* so o que se usa do windows.h, que tem nomes demais */
__declspec(dllimport) void *__stdcall ConvertThreadToFiber(void *);
__declspec(dllimport) void *__stdcall CreateFiber(unsigned long, void(__stdcall *)(void *), void *);
__declspec(dllimport) void __stdcall SwitchToFiber(void *);
__declspec(dllimport) void __stdcall DeleteFiber(void *);
#define DO_APP __declspec(dllexport)

static void *fibra_app, *fibra_radio;
static unsigned long long alvo_us;
static u8 saida[1 << 16];
static unsigned saida_n;
static u8 quadro[8], pendente;             /* o ultimo quadro do remoto (o REM do remoto.c) */

static void vez_do_app(void)
{
    if (relogio_us >= alvo_us)
        SwitchToFiber(fibra_app);
}

static void RESPONDE(const void *p, unsigned n)
{
    anda(100);
    if (saida_n + n <= sizeof saida) {
        memcpy(saida + saida_n, p, n);
        saida_n += n;
    }
}

/* A resposta do remoto_tecla (remoto.c; quem a confere e o teste_remoto.py), e a tecla do app. */
static void remoto_responde(void)
{
    u8 e[9] = {'~', 'r', (u8)((quadro[2] < 21 ? quadro[2] + 1 : 0) | (quadro[3] & 3) << 5), TX_ESTADO, ESTADO_RX, 0, 0,
               160, 0};

    if (!pendente)
        return;
    pendente = 0;
    e[8] = sum(e, 8);
    RESPONDE(e, sizeof e);
}

static void __stdcall o_radio(void *x)
{
    (void)x;
    interrompe = chega;
    for (;;)
        volta_do_laco();
}

DO_APP void radio_liga(void)
{
    if (!fibra_app)
        fibra_app = ConvertThreadToFiber(0);
    if (fibra_radio)
        DeleteFiber(fibra_radio);
    comeca();
    alvo_us = 0;
    saida_n = pendente = 0;
    fibra_radio = CreateFiber(1 << 20, o_radio, 0);
}

DO_APP void radio_anda(unsigned us)
{
    alvo_us = relogio_us + us;
    SwitchToFiber(fibra_radio);
}

DO_APP unsigned radio_agora(void)
{
    return AGORA;
}

/* O remoto_cabo do remoto.c, pelo BLE: a escrita de 20 bytes de um envio, ou os quadros de 7. */
DO_APP void radio_escreve(const u8 *b, unsigned n)
{
    unsigned i;

    if (n == 20 && b[0] == '~' && b[1] == 'M') {
        if (sum(b, 19) == b[19])
            ble_morse_receive(b);
        return;
    }
    for (i = 0; i + 7 <= n; i++)
        if (b[i] == '~' && sum(b + i, 6) == b[i + 6]) {
            if (b[i + 1] == 'H')
                chat_recebe(b + i);
            if (b[i + 1] != 'R')
                continue;
            memcpy(quadro, b + i, 7);
            pendente = 1;
            tecla_forcada = quadro[2] < 21 ? quadro[2] : 255;
        }
}

DO_APP unsigned radio_le(u8 *b, unsigned max)
{
    unsigned n = saida_n < max ? saida_n : max;

    memcpy(b, saida, n);
    memmove(saida, saida + n, saida_n -= n);
    return n;
}

/* Um pacote de APRS no ar, na hora dada: direto, ou repetido por um digipeater. */
DO_APP void radio_ar(unsigned ms, const char *origem, const char *info, unsigned digi)
{
    poe_quadro(ms, origem, info, digi);
}

DO_APP void radio_enche(unsigned morse, unsigned n)
{
    enche(morse, n);
}

DO_APP void radio_indicativo(const char *s)
{
    struct aprs *a = (struct aprs *)registro_aprs;

    a->tam_ind = (u8)strlen(s);
    memcpy(a->ind, s, a->tam_ind);
}

/* O historico, com o radio parado no meio do que for: a tela que ele tem aberta fica como estava. */
DO_APP int radio_registro(unsigned morse, int i, u8 *r)
{
    u8 tela = TELA_APRS;
    int n = quantos(morse);
    const struct registro_rx *p = i < n ? registro(morse, i) : 0;

    if (p)
        memcpy(r, p, REG_HIST);
    TELA_APRS = tela;
    return p != 0;
}

DO_APP int radio_como_estava(void)
{
    return como_estava();
}

DO_APP unsigned radio_na_tela(void)
{
    return dentro_da_tela;
}

/* O pacote da TX numero i, decodificado; no Morse, so os elementos, em todas. */
DO_APP const char *radio_foi_ao_ar(unsigned i)
{
    return foi_ao_ar[i & 15];
}

DO_APP unsigned radio_elementos(void)
{
    return elementos;
}
