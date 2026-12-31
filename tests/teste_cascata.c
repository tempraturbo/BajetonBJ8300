/* Roda o laco da WATERFALL (firmware/src/medidores.c, cascata_grava) no PC, com a tela de verdade (tela.c e telas.c na
 * maquina da previa), para o teste_cascata.py. O tempo e simulado, em us:
 *  - cada acesso ao BK4819 custa <acesso>, e cada pedaco enviado a tela, 15 ms por 10240 bytes;
 *  - o ESPERA_2MS e o de fabrica: espera 2n no relogio que anda 2 a cada 2 ms;
 *  - o RSSI sobe do chiado ao nivel do ponto em <assenta>, a partir da gravacao do 0x30 que religa o receptor.
 * Uso: teste_cascata <acesso us> <assenta us> [ponto em que o PTT aperta]. Imprime "nome valor" por conferencia, e o teste_cascata.py compara. */
static unsigned ptt_no_ponto, pontos, agora, acesso, assenta, religou, acessos, pedacos, bytes, regs[128];
#define ENVIADO(n) (pedacos++, bytes += (n), agora += (n) * 15000u / 10240u)
#include "../firmware/previa/maquina.c"

static u8 bloco[80 + 80 * 80];             /* o malloc de fabrica: o atual[80] e, depois dele, as linhas */
static u32 tamanho, livre, guardou = 99, voltas, limite, novo, novo_igual;

unsigned watch_tela(void) { return 0; }
u32 terceira(void) { return 0; }
u32 freq_terceira(u32 t) { (void)t; return 0; }
u32 watch_le_tudo(void) { return 0; }
unsigned c_no_lugar(void) { return 0; }
unsigned outro_recebendo(void) { return 0; }
u16 nr_le(void) { return 0; }
u16 porta_le(void) { return 0; }
unsigned em_canal(void) { return 0; }
unsigned lista_item(void) { return 0; }
unsigned banco_etiqueta(unsigned v) { (void)v; return 0; }

static u32 sintonizada(void) { return regs[0x38] | regs[0x39] << 16; }

/* O ar: o chiado em -124 dBm, uma portadora de -50 dBm em 145,250 MHz (abaixo da virada do 0x39, 145,48992) e uma de
 * -84 dBm em 145,750. O valor do 0x67 e (dBm + 160) x 2. */
static unsigned nivel(u32 f)
{
    return f == 14525000 ? 220 : f == 14575000 ? 152 : 72 + f / 1250 % 5;
}

unsigned REG_R(unsigned r)
{
    unsigned alvo, dt;

    agora += acesso;
    acessos++;
    if (r != 0x67)
        return regs[r];
    alvo = nivel(sintonizada());
    dt = agora - religou;
    return dt >= assenta ? alvo : 60 + (alvo - 60) * dt / assenta;
}

void REG_W(unsigned r, unsigned v)
{
    agora += acesso;
    acessos++;
    regs[r] = v;
    if (r == 0x30 && v)
        religou = agora;
}

void ESPERA_2MS(unsigned n)
{
    u32 fim = agora / 2000 * 2 + 2 * n;

    if (agora / 2000 * 2 < fim)
        agora = fim * 1000;
}

void WDT(void) {}
unsigned ptt_fecha(void) { return ptt_no_ponto && pontos >= ptt_no_ponto; }
void COLUNAS(unsigned c) { (void)c; }
void ACORDA(void) {}
void DESARMA_DW(void) {}
void TEMPO_MENU(void) {}
void AUDIO_DO_CHIP(unsigned k) { (void)k; }
void PEDE_AMPLI(unsigned k) { (void)k; }
void AMPLI(unsigned k) { (void)k; }
void MODO_AM(unsigned k) { (void)k; }
void COPIA_MEM(void *d, const void *o, unsigned n) { memcpy(d, o, n); }
void TELA_TODA(void) {}                    /* daqui ao menu_tabela, o que o resto do medidores.c pede */
void POSTA_EVENTO(u8 *e) { (void)e; }
void lanterna_acende(void) {}
const unsigned char menu_tabela[1];
void sql_niveis(unsigned a, unsigned b) { (void)a; (void)b; }
unsigned cascata_le(void) { return 3; }    /* 12,5 kHz, em FM */
void cascata_guarda(unsigned p, unsigned am) { guardou = p | am << 3; }
void LIBERA(void *p) { livre = p == bloco; }

void *ZALLOC(unsigned n)
{
    tamanho = n;
    memset(bloco, 0, sizeof bloco);
    return bloco;
}

static u16 foto[128][160];
static u32 inicio, passada_us, passada_ac, passada_by, iguais, primeira_mudou, congelada_igual, base = 14550000;
static u32 t0, a0, b0;

/* A tela de agora contra a mesma, desenhada inteira do que esta guardado. */
static unsigned igual_inteira(const char *digitos)
{
    unsigned r;

    memcpy(foto, tela, sizeof tela);
    tela_cascata(bloco, bloco + 80, base, 1250, 0, 0, digitos);
    r = !memcmp(foto, tela, sizeof tela);
    memcpy(tela, foto, sizeof tela);
    return r;
}

/* Uma leitura de tecla por ponto (v, desde a entrada). A tela se confere no fim das passadas 1 a 4; na 5 o # a congela e
 * na 7 a solta; do 650 em diante, seis digitos (145750, um a cada 2 pontos): a passada recomeca no centro novo, e o EXIT
 * sai 170 pontos depois. */
unsigned remoto_tecla(void)
{
    static const u8 cru[6] = {6, 10, 11, 14, 11, 13};   /* 1 4 5 7 5 0, em codigo cru (medidores.c, digito) */
    static u32 n;
    u32 sa = agora, sp = pedacos, sb = bytes, v;

    if (!inicio) {                         /* o espera_soltar da entrada */
        inicio = 1;
        return 255;
    }
    if (livre)
        return 255;
    v = pontos = n++;
    if (v == 8)                            /* 8 pontos medidos: o pedaco do espectro ja mudou, sem a passada acabar */
        primeira_mudou = pedacos;
    if (v == 160) {
        t0 = agora;
        a0 = acessos;
        b0 = bytes;
    }
    if (v == 240) {
        passada_us = agora - t0;
        passada_ac = acessos - a0;
        passada_by = bytes - b0;
    }
    if (v == 80 || v == 160 || v == 240 || v == 320) {
        iguais += igual_inteira("");
        agora = sa;
        pedacos = sp;
        bytes = sb;
    }
    if (v == 330)
        return 17;                         /* congela */
    if (v == 331)
        limite = pedacos;
    if (v == 480) {
        congelada_igual = limite == pedacos;
        return 17;                         /* e volta */
    }
    if (v == 481) {
        iguais += igual_inteira("");       /* a tela inteira, com o que se mediu enquanto estava parada */
        agora = sa;
        pedacos = sp;
        bytes = sb;
    }
    if (v == 640)
        voltas = bloco[80 + 20] | bloco[80 + 60] << 8 | bloco[80 + 40] << 16;   /* os dois sinais e o centro */
    if (v >= 650 && v < 662)
        return v & 1 ? 255 : cru[(v - 650) / 2];
    if (v == 662 + 160 - 1) {              /* o ultimo digito foi no 660: do 661 em diante, duas passadas inteiras */
        base = 14575000;
        novo = bloco[80 + 40];
        novo_igual = igual_inteira("");
    }
    return v == 830 ? 5 : 255;
}

void cascata_grava(void);

int main(int n, char **a)
{
    if (n < 3)
        return 2;
    acesso = atoi(a[1]);
    assenta = atoi(a[2]);
    ptt_no_ponto = n > 3 ? atoi(a[3]) : 0;
    regs[0x30] = 0xBFF1;
    regs[0x38] = base & 0xFFFF;
    regs[0x39] = base >> 16;
    cascata_grava();
    printf("pontos %u\n", pontos);
    printf("bloco %u\nlivre %u\nguardou %u\niguais %u\nvivo %u\nparada %u\n", tamanho, livre, guardou, iguais,
           primeira_mudou, congelada_igual);
    printf("sinal1 %u\nsinal2 %u\ncentro %u\nr30 %x\n", voltas & 255, voltas >> 8 & 255, voltas >> 16, regs[0x30]);
    printf("novo %u\nnovo_igual %u\n", novo, novo_igual);
    printf("passada_us %u\nacessos %u\nbytes %u\n", passada_us, passada_ac, passada_by);
    return 0;
}
