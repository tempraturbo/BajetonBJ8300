/* O laco do APRS RX (firmware/src/mensagem.c, aprs_rx_grava) no PC, para o teste_rx.py (v75). Imita o que
 * o laco toca no radio:
 *  - o relogio, em microssegundos, que cada chamada ao "firmware" adianta um pouco; o TIQUE_MS anda de 2 em 2
 *    ms, como o tique do TIMER1, e o ESPERA_2MS vai ate o tique seguinte, como o 0x01E36286; cada acesso ao
 *    BK4819 custa 0,3 ms (o barramento da v125) (v128, da auditoria: com 20 us e o TIQUE de 1 em 1 a imitacao
 *    escondia a leitura da FIFO vazia das v124 a v127);
 *  - o modem FSK do BK4819 em captura crua, como o mapeamos: armado pelo 0x59, ele so sincroniza quando
 *    os ultimos 16 bits de linha sao o padrao do 0x5A; depois passa 2048 bytes de bits crus pela FIFO de
 *    8 palavras (o primeiro bit no bit 7 da palavra, o nono no 15), avisa de quase cheia com o limite do
 *    0x5E e conta as palavras que nao couberam (transbordou) e as leituras da FIFO vazia. Como o aviso
 *    nasce no chip nao se sabe: com RX_BORDA no ambiente, so na palavra que leva a FIFO ao limite; sem,
 *    a cada palavra com a FIFO no limite ou acima (o teste_rx.py roda os dois);
 *  - os bits do ar, 1200 por segundo, de um arquivo; depois dele, ruido;
 *  - a flash do chip de dados (de 0xD0000 a 0xDFFFF), que so grava de 1 para 0 e apaga por setor;
 *  - o teclado, por um roteiro de intervalos; a luz; e a tela, que gasta um tempo por faixa.
 * O resto do firmware que o mensagem.c chama nao faz nada aqui. */
#include <stdarg.h>
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static u8 ram_pc[0x20000];
#define RAM(tipo, endereco)       (*(volatile tipo *)(ram_pc + ((endereco) & 0x1FFFF)))
#define FIRMWARE(nome, endereco)  typedef int firmware_##nome
#define TIQUE_MS                  RAM(u32, 0x00014810)
#define MENU_BASE                 0x01E30000u     /* a tabela dos grupos do menu (v112) */

/* ---------- o relogio e o modem ---------- */
static unsigned long long relogio_us;
static const u8 *ar;                       /* os bits de linha no ar, desde o tempo 0 */
static unsigned ar_n, bit_ar;
static unsigned regs[128], armado, capturando, deslocado, palavra, nbits, palavras;
static unsigned fifo[8], fifo_ini, fifo_n, avisos, avisos_lidos;
static unsigned syncs_modem[2];             /* os syncs que o modem deu, no FE FE e no 01 01 */
static unsigned transbordou, faixas_desenhadas, tempo_faixa_us = 15000, luz = 1, ultima_posicao, ultimo_num[7];
static unsigned vazias, borda;              /* as leituras da FIFO vazia; o aviso so na palavra do limite */
#define CUSTO_REG_US 300u
static unsigned escritas_58[32], n_58;      /* o que o laco gravou no 0x58 (o modo e o ganho) */

static void modem_bit(unsigned b)
{
    deslocado = (deslocado << 1 | b) & 0xFFFF;
    if (!capturando) {
        if (armado && deslocado == (regs[0x5A] & 0xFFFF)) {
            syncs_modem[deslocado == 0x0101]++;
            capturando = 1;
            avisos |= 0x0002;
            nbits = palavra = palavras = 0;
        }
        return;
    }
    palavra |= b << (nbits < 8 ? 7 - nbits : 23 - nbits);
    if (++nbits < 16)
        return;
    if (fifo_n == 8)
        transbordou++;
    else
        fifo[(fifo_ini + fifo_n++) & 7] = palavra;
    if (borda ? fifo_n == (regs[0x5E] & 7) : fifo_n >= (regs[0x5E] & 7))   /* o limite do 0x5E (bits 2:0) */
        avisos |= 0x1000;
    nbits = palavra = 0;
    if (++palavras == 1024) {              /* os 2048 bytes do 0x5D */
        capturando = armado = 0;
        avisos |= 0x2000;
    }
}

static void (*interrompe)(void);           /* v210: o que chega a qualquer instante (teste_conversa.c) */

static void anda(unsigned us)
{
    relogio_us += us;
    if (relogio_us > 300000000ull) {       /* 5 min sem o laco sair: preso */
        printf("X o laco nao saiu\n");
        exit(4);
    }
    TIQUE_MS = (u32)(relogio_us / 2000) * 2;
    while ((unsigned long long)bit_ar * 1000000 / 1200 < relogio_us) {
        modem_bit(bit_ar < ar_n ? ar[bit_ar] : (unsigned)(rand() & 1));
        bit_ar++;
    }
    if (interrompe)
        interrompe();
}

static void REG_W(unsigned reg, unsigned valor)
{
    anda(CUSTO_REG_US);
    regs[reg & 127] = valor;
    if (reg == 0x58 && n_58 < 32)
        escritas_58[n_58++] = valor;
    if (reg == 0x59) {
        if (valor & 0x4000)
            fifo_n = 0;
        armado = (valor & 0x1000) != 0;
        if (!armado)
            capturando = 0;
    } else if (reg == 0x02) {              /* zera os avisos; o 0x02 lido depois diz quais eram */
        avisos_lidos = avisos;
        avisos = 0;
    }
}

static unsigned REG_R(unsigned reg)
{
    unsigned w;

    anda(CUSTO_REG_US);
    if (reg == 0x0C)
        return avisos != 0;
    if (reg == 0x02)
        return avisos_lidos;
    if (reg == 0x0B)
        return 0;
    if (reg == 0x5F) {
        if (!fifo_n) {
            vazias++;
            return 0;
        }
        w = fifo[fifo_ini++ & 7];
        fifo_n--;
        return w;
    }
    return regs[reg & 127];
}

static void TOM(unsigned f1, unsigned f2)
{
    REG_W(0x71, f1);
    REG_W(0x72, f2);
}

static void ESPERA_2MS(unsigned n)
{
    while (n--)                            /* ate o tique seguinte, como o 0x01E36286 */
        anda((unsigned)(2000 - relogio_us % 2000));
}

/* ---------- a flash do chip de dados ---------- */
static u8 flash_d[0x10000];
static u8 flash_canais[0x8000];            /* v140: os 960 canais, 0x0000..0x77FF, para as listas */
static u8 flash_nomes[0x1000];             /* v174: o setor dos nomes das memorias do radio, 0xC000..0xCFFF */

static u8 *flash_em(u32 a, unsigned n)
{
    if (a + n <= sizeof flash_canais)
        return flash_canais + a;
    if (a >= 0xC000 && a + n <= 0xD000)
        return flash_nomes + (a - 0xC000);
    if (a < 0xD0000 || a + n > 0xE0000) {
        printf("X flash fora: %x\n", (unsigned)a);
        exit(3);
    }
    return flash_d + (a - 0xD0000);
}

static void LE_FLASH(u32 a, void *p, u32 n)
{
    anda(10 + n);
    memcpy(p, flash_em(a, n), n);
}

static void GRAVA_FLASH(u32 a, const void *p, u32 n)
{
    u8 *f = flash_em(a, n);
    u32 i;

    anda(1000);
    for (i = 0; i < n; i++)
        f[i] &= ((const u8 *)p)[i];        /* a flash so vai de 1 para 0 */
}

static void APAGA_SETOR(u32 a)
{
    anda(60000);
    memset(flash_em(a & ~0xFFFu, 0x1000), 0xFF, 0x1000);
}

/* ---------- as teclas, a luz e a tela ---------- */
static struct {
    unsigned de, ate, tecla;               /* em ms */
} roteiro[32];
static unsigned n_roteiro;

/* Os filtros do RX (0x43, 0x31, 0x28 e 0x2B) no comeco de cada tecla do roteiro: o que a tecla anterior
 * deixou (v102). */
static unsigned fotos[16][6], n_fotos, foto_de = ~0u, save_na_tela = ~0u;   /* o SAVE na primeira tecla */

static unsigned tecla_forcada = 255;      /* v112: a tecla do teste da volta (teste_rx.c, volta) */
#ifdef RADIO_DLL
static void remoto_responde(void);         /* v210: a resposta do remoto sai na varredura (radio_dll.c) */
#endif

static unsigned TECLAS(void)
{
    unsigned i;

    anda(50);
#ifdef RADIO_DLL
    remoto_responde();
#endif
    if (tecla_forcada != 255)
        return tecla_forcada;
    for (i = 0; i < n_roteiro; i++)
        if (TIQUE_MS >= roteiro[i].de && TIQUE_MS < roteiro[i].ate) {
            if (foto_de != roteiro[i].de && n_fotos < 16) {
                foto_de = roteiro[i].de;
                if (!n_fotos)
                    save_na_tela = RAM(u8, 0x00014B6D);
                fotos[n_fotos][0] = regs[0x43];
                fotos[n_fotos][1] = regs[0x31];
                fotos[n_fotos][2] = regs[0x28];
                fotos[n_fotos][3] = regs[0x2B];
                fotos[n_fotos][4] = regs[0x54];    /* o EQ do RX (v111): os graves e os agudos */
                fotos[n_fotos++][5] = regs[0x75];
            }
            return roteiro[i].tecla;
        }
    return 255;
}

static void LUZ(unsigned acende)
{
    luz = acende;
}

void tela_aprs(u32 a0, u32 a1, unsigned aberto, const u16 *num, unsigned faixas)
{
    unsigned i;

    (void)a0, (void)a1, (void)aberto;
    for (i = 0; i < 5; i++)
        ultimo_num[i] = num[i];
    ultima_posicao = num[1];
    for (; faixas; faixas &= faixas - 1) {
        faixas_desenhadas++;
        anda(tempo_faixa_us);
    }
}

/* o registro do APRS (o indicativo), como o bancos.c o le */
static u8 registro_aprs[64], registro_morse[64];
#define REGISTRO(setor)  ((setor) == 0xD4000u ? registro_morse : registro_aprs)

int le_registro(u32 setor, void *p, unsigned n)
{
    memcpy(p, REGISTRO(setor), n);
    return 1;
}

void grava_registro(u32 setor, void *p, unsigned n)
{
    memcpy(REGISTRO(setor), p, n);
}

/* ---------- o resto do firmware: nada ---------- */
static void WDT(void) { anda(5); }
static void COLUNAS(unsigned c) { (void)c; anda(5); }
static void DESARMA_DW(void) {}
#ifdef TESTE_CONVERSA                      /* v210: o radio em volta da tela, no teste_conversa.c */
static void ACORDA(void);
static void IDA_PTT(void);
static void LUZ_ABR(void);
static void INICIO_TX(void);
static void MENU_FECHA(void);
static void FECHA_TELAS(unsigned);
static void POSTA_EVENTO(const u8 *);
static void RESPONDE(const void *, unsigned);
#else
static void ACORDA(void) {}
static void IDA_PTT(void) {}
static void LUZ_ABR(void) {}
static void INICIO_TX(void) {}
static void MENU_FECHA(void) {}
static void FECHA_TELAS(unsigned x) { (void)x; }
static void POSTA_EVENTO(const u8 *e) { (void)e; }
static void RESPONDE(const void *p, unsigned n) { (void)p, (void)n; }
#endif
/* v210: a troca de lado do TX SIDE e as telas que o PTT fecha; quem as confere e o tests/teste_manipulador.py */
static void TROCA_AB(unsigned x) { (void)x; }
static unsigned gancho_tx_abc(void) { return 0; }
static unsigned ptt_lateral(void) { return 0; }
static unsigned cw_test, cw_rekey, cw_pa_bias, cw_steps, cw_peak_bias, cw_finish_calls;

static unsigned test_keyer_paddles(void)
{
    return cw_rekey && TIQUE_MS >= 190 && TIQUE_MS < 210 ? 1u : 0u;
}

static void KEYER_PA(unsigned bias)
{
    cw_pa_bias = bias;
    if (!cw_test || !bias)
        return;
    assert((regs[0x30] & 8u) && !(regs[0x40] & 0x1FFFu));
    assert(regs[0x50] & 0x8000u);
    if (bias > cw_peak_bias)
        cw_peak_bias = bias;
    ++cw_steps;
}

#ifdef TESTE_CONVERSA
static void fim_da_portadora(void);
#endif

static void FIM_TX(void)
{
#ifdef TESTE_CONVERSA
    fim_da_portadora();
#endif
    if (!cw_test)
        return;
    assert(!cw_pa_bias && !(regs[0x30] & 8u));
    assert(!regs[0x71] && !regs[0x72]);
    assert(!RAM(u8, 0x14B80) && !RAM(u8, 0x14B83));
    RAM(u8, 0x1534D) = RAM(u8, 0x15353) = 40;
    RAM(u8, 0x1534E) = RAM(u8, 0x15354) = 1;
    ++cw_finish_calls;
}
static void GERADOR(unsigned x) { (void)x; }
/* As listas de canais (v140): o que as rotinas de fabrica fazem no chip, com o VALOR como no radio. */
#define VALOR_TESTE (*(volatile u16 *)(ram_pc + 0x14BFC))
static int existe_no_registro(const u8 *p) { return p[0] != 0xFF && p[3] != 0; }
static void DELCH_FABRICA(void) { memset(flash_canais + (VALOR_TESTE << 5), 0xFF, 32); }
/* O menu do radio (v174): o endereco da tabela da CH MEMORY (v176) e as rotinas de fabrica das memorias, como as
 * mapeamos: a recontagem (0x01E3D2B0) liga, no mapa de bits de cada banda na RAM (FM 0x14CAA, AM 0x14CAF, SSB 0x14CB5,
 * 2 B), o bit das usadas, as de frequencia na faixa da banda, e nunca desliga nenhum (a partida comeca com a RAM
 * zerada); 0x01E3D1A0 le o bit da banda atual; o set do MEMCH (0x01E3D462) poe a frequencia de agora (no SSB os 5 B do
 * VFO de HF: a frequencia, a largura e o BFO) na memoria do VALOR e reconta; a gravacao do bloco (0x01E438A6) so se
 * conta. O bloco fica em 0x129D8: o FM em +2, o AM em +36 (2 B cada) e o SSB em +74 (5 B); os VFOs em +0, +34 e +69.
 * Ate a v175 a imitacao refazia o mapa inteiro, e o DELETE que deixava a memoria apagada na lista passava aqui. */
#define RADIO_MEMORIAS 0x01E449F8u
static const unsigned radio_mapa_em[3] = {0x14CAA, 0x14CAF, 0x14CB5};
static unsigned radio_salvas;
static unsigned radio_banco_teste(void) { return ram_pc[0x12A1B] > 2 ? 2 : ram_pc[0x12A1B]; }
static unsigned radio_valida(unsigned b, unsigned f)
{
    if (b == 0)
        return f >= 6400 && f <= 10800;
    if (b == 1)
        return (f >= 153 && f <= 279) || (f >= 520 && f <= 1710) || (f >= 2300 && f <= 30000);
    return f >= 150 && f <= 30000;
}
static void RADIO_RECONTA(void)
{
    static const unsigned em[3] = {0x129DA, 0x129FC, 0x12A22}, passo[3] = {2, 2, 5};
    unsigned b, n;

    for (b = 0; b < 3; b++)
        for (n = 0; n < 15; n++)
            if (radio_valida(b, ram_pc[em[b] + passo[b] * n] | ram_pc[em[b] + passo[b] * n + 1] << 8))
                ram_pc[radio_mapa_em[b] + (n >> 3)] |= (u8)(1u << (n & 7));
}
static unsigned RADIO_USADA(unsigned n) { return ram_pc[radio_mapa_em[radio_banco_teste()] + (n >> 3)] >> (n & 7) & 1; }
static void RADIO_MEMCH(void)
{
    unsigned b = radio_banco_teste(), n = VALOR_TESTE;

    if (b == 2)
        memcpy(ram_pc + 0x12A22 + 5 * n, ram_pc + 0x12A1D, 5);
    else
        memcpy(ram_pc + (b ? 0x129FC : 0x129DA) + 2 * n, ram_pc + (b ? 0x129FA : 0x129D8), 2);
    RADIO_RECONTA();
}
static void RADIO_SALVA(void) { radio_salvas++; }
static void GRAVA_CANAL(unsigned n, const void *cru, const void *nome)
{
    memcpy(flash_canais + (n << 5), cru, 20);
    memcpy(flash_canais + (n << 5) + 20, nome, 12);
}
static void memch_grava(const char *nome)
{
    static const u8 vfo[20] = {0x00, 0x25, 0x46, 0x14};

    GRAVA_CANAL(VALOR_TESTE, vfo, nome);
}
/* Os BANKS (v141): o que o bancos.c faz no chip, aqui em memoria. */
static unsigned marcas_teste;
static u16 ligados_teste;
static u8 bancos_teste[16][120];
static char nomes_teste[16][13];
static unsigned marcas_do_item(void) { return marcas_teste; }
static void banco_padrao(unsigned n, char *s) { sprintf(s, "BANK %02u", n + 1); }
static unsigned le_nome(unsigned n, char *d)
{
    unsigned t = (u8)nomes_teste[n][0] <= ' ' ? 0 : (unsigned)strlen(nomes_teste[n]);

    memcpy(d, nomes_teste[n], t);
    d[t] = 0;
    return t;
}
static void banco_nome(unsigned n, char *s)
{
    if (!le_nome(n, s))
        banco_padrao(n, s);
}
static char *banco_texto(unsigned n, unsigned ativo)
{
    char *t = (char *)(ram_pc + 0x129B0), nome[13];

    banco_nome(n, nome);
    sprintf(t, "%02u - %s%s", n + 1, nome, ativo && (ligados_teste >> n & 1) ? "\x01" : "");
    return t;
}
static char *banco_resumo(void)
{
    char *t = (char *)(ram_pc + 0x129B0);
    unsigned m, k = 0;

    for (m = ligados_teste; m; m &= m - 1)
        k++;
    if (!k)
        return "ALL CHANNELS";
    sprintf(t, "%u ON", k);
    return t;
}
static unsigned banco_tem(unsigned b, unsigned canal) { return bancos_teste[b][canal >> 3] >> (canal & 7) & 1; }
static unsigned banco_liga(unsigned n)
{
    unsigned k;

    if (!(ligados_teste >> n & 1)) {
        for (k = 0; k < 960 && !(banco_tem(n, k) && existe_no_registro(flash_canais + (k << 5))); k++)
            ;
        if (k == 960)
            return 0;
    }
    ligados_teste ^= (u16)(1u << n);
    return 1;
}
static void banco_canal(unsigned b, unsigned canal) { bancos_teste[b][canal >> 3] ^= (u8)(1u << (canal & 7)); }
static void banco_nomeia(unsigned n)
{
    unsigned t = *(volatile u8 *)(ram_pc + 0x14A35);

    memcpy(nomes_teste[n], (char *)(ram_pc + 0x14A3A), t);
    nomes_teste[n][t] = 0;
}
static void RECARREGA_LADOS(void) {}
/* v181: as de bancos.c que rodam as de fabrica com os bancos das duas vigias a vista; aqui, as de fabrica */
static void recarrega_lados(void) { RECARREGA_LADOS(); }
static void banco_apaga(void) { DELCH_FABRICA(); }
/* v182: os titulos das listas, do bancos.c (um texto so) */
const char titulo_salva[] = "SAVE", titulo_nome[] = "NAME", titulo_ch_nome[] = "CH NAME";
static u32 MOTOR_MENU(void) { return 0; }
static void TEMPO_MENU(void) {}
static void AUDIO_TX(unsigned x) { (void)x; }
static void AF(unsigned x) { (void)x; }
static void PEDE_AMPLI(unsigned x) { (void)x; }
static void MIC_BLOCO(unsigned r0, short *b, unsigned n) { (void)r0; (void)b; (void)n; }   /* v86 */
static unsigned MIC_DAC(short *b, unsigned n) { (void)b; return n; }
static void LIMPA(unsigned x) { (void)x; }
static void SAI_DO_EDITOR(void) {}

/* O FILTER (v102): a troca de AM e FM de fabrica (0x01E440C4, que nao faz nada se o modo ja e o pedido), o
 * FILTRO do espectro (0x01E4A980), o aplica_audio, que aqui poe os "menus" do teste (o expansor ligado, a
 * DE-EMPHASIS em OFF), e o aplica_eq (v111), que poe o EQ dos menus (os graves do RX em -1 dB e os agudos em
 * 0 dB, os de fabrica). */
static unsigned modo_am, n_audio;
static void AM_FM(unsigned am)
{
    if ((am == 1) == modo_am)
        return;
    modo_am = am == 1;
    REG_W(0x31, modo_am ? regs[0x31] | 1 : regs[0x31] & ~1u);
    REG_W(0x42, modo_am ? 0x6F5C : 0x6B5A);
    REG_W(0x2A, modo_am ? 0x7434 : 0x7400);
    REG_W(0x2B, modo_am ? 0x0500 : 0);
}
static void FILTRO(unsigned i) { REG_W(0x43, i == 2 ? 0x3658 : i == 1 ? 0x4808 : 0x49A8); }
static void aplica_audio(void)
{
    n_audio++;
    REG_W(0x28, 0x2A40);
    REG_W(0x31, regs[0x31] | 8);
    if (!(regs[0x31] & 1))
        REG_W(0x2B, 0x0100);
}
static void aplica_eq(void)
{
    REG_W(0x54, 0x91C1);
    REG_W(0x55, 0x3040);
    REG_W(0x75, 0xF50B);
}

static int SPRINTF(char *d, const char *formato, ...)
{
    va_list v;
    int n;

    va_start(v, formato);
    n = vsprintf(d, formato, v);
    va_end(v);
    return n;
}

/* O numero em texto e a copia de texto da tela (tela.c), que o firmware usa (v113). */
static char *numero(char *s, unsigned v, unsigned digitos)
{
    unsigned m = 1;

    while (--digitos)
        m *= 10;
    while (v / m >= 10)
        m *= 10;
    for (; m; m /= 10)
        *s++ = '0' + v / m % 10;
    *s = 0;
    return s;
}

static char *junta(char *s, const char *t)
{
    while ((*s = *t++) != 0)
        s++;
    return s;
}
