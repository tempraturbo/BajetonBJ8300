"""Confere a tecla A/B com os bancos de cada vigia (v181 a v184 do firmware/src/bancos.c) no PC: as rotinas da troca de
vigia e do filtro saem do proprio bancos.c e rodam sobre uma imitacao das de fabrica, como o desmontado as mostra
(docs/engenharia-reversa.md, secoes 18 e 46):

  - a troca de lados (0x01E40E52): desarma a dupla escuta, inverte o lado em evidencia e troca as sombras do lado em
    evidencia e do outro (o modo, o canal, a zona, o canal cru e o VFO), sem tocar no canal guardado de cada lado
    (h[0x15E0C] o do A, h[0x15E10] o do B);
  - a revalidacao (0x01E3A700): em canal, o canal corrente vai ao primeiro que esta no mapa (0x01E39FCE) a partir dele
    e fica guardado como o do lado em evidencia (0x01E3A42A); o carregador (0x01E3A650) le o canal cru e o copia para
    a sombra do lado em evidencia;
  - a recarga dos dois lados (0x01E3A812): o lado de fora pela partida dele (0x01E3A486 o A, 0x01E3A796 o B: o canal
    guardado) e a revalidacao, com o lado em evidencia invertido em volta; depois o lado em evidencia, do mesmo jeito;
  - a seta (o canal novo na corrente e 0x01E40B9E(0, 1)): a sombra do lado em evidencia e o canal guardado.

Com 300 canais, o BK02 com os canais 100 a 149 e o BK06 com os 200 a 209, confere que o A, o B e a C ficam nos canais
em que estavam depois das trocas de vigia, com os bancos que o dono tinha (o A e o B em ALL, a C no BK06) e com as
outras combinacoes; que os mapas ficam os da vigia em evidencia; e que, com os mesmos bancos nas tres, a tecla A/B nao
remonta os mapas. Precisa do zig (pip install ziglang).
Uso: python -I tests/teste_vigias.py [bancos.c]   (outro bancos.c, por exemplo o de uma versao anterior)
"""
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BANCOS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, 'firmware', 'src', 'bancos.c')
falhas = []


def confere(nome, obtido, esperado):
    ok = obtido == esperado
    print(f'{nome}: {"ok" if ok else "FALHOU"}')
    if not ok:
        print(f'    obtido:   {obtido!r}\n    esperado: {esperado!r}')
        falhas.append(nome)


fonte = open(BANCOS, encoding='utf-8').read()


def funcao(nome):
    m = re.search(r'^[^\n;]*\b' + nome + r'\([^;{]*?\)[^\n;{]*\n\{', fonte, re.M)
    return m.start(), fonte[m.start():fonte.index('\n}\n', m.start()) + 3]


FUNCOES = ('zera', 'soma_de', 'marca_de', 'marca_ok', 'chip_de_1mb', 'setor_livre', 'le_registro', 'grava_registro', 'le_cabeca',
           'grava_cabeca', 'existe_no_registro', 'canal_existe', 'reconstroi_mapas', 'vigia_do_lado', 'mascara_do_lado',
           'uniao_pedaco', 'filtra', 'aplica_filtro', 'filtra_uniao', 'recarrega_lados', 'vfc_existe', 'terceira_de',
           'deslocada', 'terceira', 'watch_tela', 'recolhe_b', 'poe_no_b', 'vai_c', 'volta_b', 'c_alcancavel',
           'troca_vigia', 'gancho_ab', 'menu_fecha_decide', 'banco_etiqueta')
FORA = ('FIRMWARE', 'NA_LIVRE_COD', 'DADO_NA_LIVRE', 'NOS_MORTOS', 'DADO_NOS_MORTOS')
# os #define (com as linhas de continuacao) e as estruturas, e as funcoes na ordem do arquivo
defines = [d for d in re.findall(r'^#define (?:[^\n]*\\\n)*[^\n]*', fonte, re.M)
           if re.match(r'#define (\w+)', d).group(1) not in FORA]
estruturas = re.findall(r'^struct \w+ \{.*?\n\};', fonte, re.M | re.S)
bloco = '\n'.join(defines + estruturas + [t for _, t in sorted(funcao(n) for n in FUNCOES)])
# os enderecos da RAM do radio (0x00000000 a 0x0001FFFF, sempre num cast) viram posicoes de um vetor
bloco = re.sub(r'\b0x(000[01][0-9A-Fa-f]{4})u?\b', r'(RAMB + 0x\1)', bloco)

programa = r'''#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
static u8 ram[0x20000] __attribute__((aligned(16)));
static u8 flash[0x100000];
static unsigned leituras;                   /* registros de 16 B lidos da memoria de canais: 960 por remontagem */
#define RAMB ((unsigned long long)ram)
#define FIRMWARE(nome, endereco)
#define NA_LIVRE_COD
#define DADO_NA_LIVRE
#define NOS_MORTOS(n)
#define DADO_NOS_MORTOS(n)
#define B(a) (*(volatile u8 *)(ram + (a)))
#define H(a) (*(volatile u16 *)(ram + (a)))
/* as sombras: a corrente (o que a sintonia usa), a do lado em evidencia e a do outro */
#define CORR_MODO  0x15E12
#define EVID_MODO  0x15E13
#define OUTRO_MODO 0x15E14
#define CORR_ZONA  0x15E15
#define EVID_ZONA  0x15E16
#define OUTRO_ZONA 0x15E17
#define CORR_CANAL  0x15E3C
#define EVID_CANAL  0x15E3E
#define OUTRO_CANAL 0x15E40
#define CORR_CRU  0x15E44
#define EVID_CRU  0x15E58
#define OUTRO_CRU 0x15E6C
#define CORR_VFO  0x15E80
#define EVID_VFO  0x15EA4
#define OUTRO_VFO 0x15EC8

void LE_FLASH(u32 a, void *p, u32 n) { leituras += a < 960 * 32 && n == 16; memcpy(p, flash + a, n); }
void GRAVA_FLASH(u32 a, const void *p, u32 n) { memcpy(flash + a, p, n); }
void APAGA_SETOR(u32 a) { memset(flash + a, 0xFF, 4096); }
void COPIA_MEM(void *d, const void *s, unsigned n) { memmove(d, s, n); }
int VALIDA_FREQ(u32 f) { return f != 0; }
void SALVA_AJUSTES(void) {}
void TELA_INTEIRA(void) {}
void LIMPA_DIGITOS(void) {}
void DECODIFICA(void) {}
void VOLTA_DW(void) {}
unsigned watch_tela(void);
unsigned banco_etiqueta(unsigned vigia);
u32 terceira(void);
void recarrega_lados(void);

unsigned CANAL_VALE(unsigned c, unsigned busca)        /* 0x01E39FCE */
{
    return ram[(busca ? 0x15D12 : 0x15D8B) + (c >> 3)] >> (c & 7) & 1;
}

static void troca(unsigned a, unsigned b, unsigned n)
{
    u8 t[36];

    memcpy(t, ram + a, n);
    memcpy(ram + a, ram + b, n);
    memcpy(ram + b, t, n);
}

static void sombra_da_corrente(unsigned modo, unsigned canal, unsigned zona)
{
    B(modo) = B(CORR_MODO);
    H(canal) = H(CORR_CANAL);
    B(zona) = B(CORR_ZONA);
}

void PARA_DW(void)                                      /* 0x01E3FDE4: a corrente volta ao lado em evidencia */
{
    B(0x15378) = 0;
    B(CORR_MODO) = B(EVID_MODO);
    H(CORR_CANAL) = H(EVID_CANAL);
    B(CORR_ZONA) = B(EVID_ZONA);
    memcpy(ram + CORR_CRU, ram + EVID_CRU, 20);
    memcpy(ram + CORR_VFO, ram + EVID_VFO, 36);
}

void SALVA_VFO(unsigned lado)                           /* 0x01E3A4FE */
{
    memcpy(ram + 0x14E42 + lado * 32, ram + CORR_VFO, 32);
}

static void carrega(void)                               /* 0x01E3A650 */
{
    if (B(CORR_MODO) == 0) {
        memcpy(ram + CORR_VFO, ram + 0x14E42 + B(0x15E04) * 32, 32);
        memcpy(ram + EVID_VFO, ram + CORR_VFO, 36);
        return;
    }
    memcpy(ram + CORR_CRU, flash + H(CORR_CANAL) * 32, 20);
    memcpy(ram + EVID_CRU, ram + CORR_CRU, 20);
}

void REVALIDA(void)                                     /* 0x01E3A700, no modo de canal cheio */
{
    unsigned i;

    if (B(CORR_MODO) == 1) {
        for (i = 0; i < 960 && !CANAL_VALE(H(CORR_CANAL), 0); i++)
            H(CORR_CANAL) = (H(CORR_CANAL) + 1) % 960;
        H(0x15E0C + B(0x15E04) * 4) = H(CORR_CANAL);   /* 0x01E3A42A */
    }
    carrega();
}

static void partida_lado(unsigned l)                    /* 0x01E3A486 (o A) e 0x01E3A796 (o B) */
{
    B(CORR_ZONA) = B(0x14BDB + l) % 15;
    if ((B(0x14B86) >> 4 * l & 15) == 1 && H(0x15E06)) {
        H(CORR_CANAL) = H(0x15E0C + 4 * l);
        B(CORR_MODO) = 1;
    } else {
        B(CORR_MODO) = 0;
        B(0x14B86) &= ~(15u << 4 * l);
    }
}

void RECARREGA_LADOS(void)                              /* 0x01E3A812 */
{
    unsigned lado = B(0x15E04), fora = !lado;

    B(0x15E04) = fora;
    partida_lado(fora);
    REVALIDA();
    sombra_da_corrente(OUTRO_MODO, OUTRO_CANAL, OUTRO_ZONA);
    partida_lado(lado);
    B(0x15E04) = lado;
    B(EVID_ZONA) = B(CORR_ZONA);
    memcpy(ram + OUTRO_VFO, ram + CORR_VFO, 36);
    memcpy(ram + OUTRO_CRU, ram + CORR_CRU, 20);
    REVALIDA();
    H(EVID_CANAL) = H(CORR_CANAL);
    B(EVID_MODO) = B(CORR_MODO);
}

void TROCA_AB(unsigned grava)                           /* 0x01E40E52 */
{
    PARA_DW();
    B(0x15E04) = !B(0x15E04);
    B(0x14B84) = B(0x15E04);
    troca(EVID_MODO, OUTRO_MODO, 1);
    troca(EVID_CANAL, OUTRO_CANAL, 2);
    troca(EVID_ZONA, OUTRO_ZONA, 1);
    troca(EVID_CRU, OUTRO_CRU, 20);
    troca(EVID_VFO, OUTRO_VFO, 36);
    PARA_DW();
}
''' + bloco + r'''

static void seta(unsigned canal)                        /* o canal novo na corrente e 0x01E40B9E(0, 1) */
{
    H(CORR_CANAL) = canal;
    H(EVID_CANAL) = canal;
    carrega();
    H(0x15E0C + B(0x15E04) * 4) = canal;
}

static void grava_banco_teste(unsigned n, unsigned de, unsigned ate)
{
    struct banco b;
    unsigned c;

    memset(&b, 0, sizeof b);
    b.marca[0] = (u16)MARCA_BANCO;
    b.marca[1] = (u16)(MARCA_BANCO >> 16);
    for (c = de; c <= ate; c++)
        b.canais[c >> 3] |= 1u << (c & 7);
    grava_registro(SETOR_BANCO(n), &b, sizeof b);
}

static unsigned vistos(void)
{
    unsigned c, n = 0;

    for (c = 0; c < 960; c++)
        n += CANAL_VALE(c, 0);
    return n;
}

static void estado(const char *passo)
{
    struct vigia v;

    le_vigia(&v);
    printf("%s lado=%u ev=%u outro=%u a=%u b=%u c=%u cnob=%u vistos=%u remontagens=%u\n", passo, B(0x15E04),
           H(EVID_CANAL), H(OUTRO_CANAL), H(0x15E0C), H(0x15E10), v.canal_c, v.c_no_b, vistos(), leituras / 960);
}

/* uso: vigias <mascara A> <mascara B> <mascara C> <modo> <canal A> <canal B> <canal C> passos...
 * passos: s<n> a seta ate o canal n, ab a tecla A/B, w<m> o WATCH em m (o set do item so grava o registro), menu a
 * saida do menu (o gancho_menu_fecha) */
int main(int argc, char **argv)
{
    struct cabeca c;
    struct vigia v;
    unsigned k;
    int i;

    memset(flash, 0xFF, sizeof flash);
    for (k = 0; k < 300; k++) {                         /* 145,0xxx MHz, em BCD do menos significativo; na busca */
        memset(flash + k * 32, 0, 32);
        flash[k * 32 + 1] = (u8)(k % 10 | (k / 10 % 10) << 4);
        flash[k * 32 + 2] = 0x50;
        flash[k * 32 + 3] = 0x14;
        flash[k * 32 + 15] = 0x04;
    }
    grava_banco_teste(1, 100, 149);
    grava_banco_teste(5, 200, 209);
    memset(&c, 0, sizeof c);
    c.marca[0] = (u16)MARCA_CAB;
    c.marca[1] = (u16)(MARCA_CAB >> 16);
    c.ativos = (u16)strtoul(argv[1], 0, 0);
    c.ativos_b = (u16)strtoul(argv[2], 0, 0);
    c.ativos_c = (u16)strtoul(argv[3], 0, 0);
    c.todos = 8;
    grava_cabeca(&c);
    memset(&v, 0, sizeof v);
    v.marca[0] = (u16)MARCA_WATCH;
    v.marca[1] = (u16)(MARCA_WATCH >> 16);
    v.modo = (u8)atoi(argv[4]);
    v.canal_c = (u16)atoi(argv[7]);
    grava_registro(SETOR_WATCH, &v, sizeof v);
    /* a partida: os dois lados com os mapas inteiros (0x01E56A9E), depois o filtro e a revalidacao do lado em evidencia */
    B(0x14BD4) = 1;                                     /* o modo de canal cheio */
    B(0x14B86) = 0x11;                                  /* os dois lados em canal */
    H(0x15E0C) = (u16)atoi(argv[5]);
    H(0x15E10) = (u16)atoi(argv[6]);
    filtra(1, 0);
    RECARREGA_LADOS();
    aplica_filtro(1);
    REVALIDA();
    leituras = 0;
    estado("partida");
    for (i = 8; i < argc; i++) {
        if (argv[i][0] == 's')
            seta((unsigned)atoi(argv[i] + 1));
        else if (!strcmp(argv[i], "ab"))
            gancho_ab();
        else if (argv[i][0] == 'w') {
            le_vigia(&v);
            v.modo = (u8)atoi(argv[i] + 1);
            grava_vigia(&v);
        } else if (!strcmp(argv[i], "menu") && menu_fecha_decide())
            TROCA_AB(1);
        estado(argv[i]);
    }
    return 0;
}
'''

TRIPLE, SINGLE, DUAL = 2, 1, 0
ALL, BK02, BK06 = 0, 1 << 1, 1 << 5

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as pasta:
    c = os.path.join(pasta, 'vigias.c')
    exe = os.path.join(pasta, 'vigias.exe')
    open(c, 'w', encoding='utf-8').write(programa)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-w', '-o', exe, c], check=True)

    def roda(*args):
        """O estado depois de cada passo: {passo: {campo: valor}} (um passo repetido fica com o ultimo)."""
        saida = subprocess.run([exe] + [str(a) for a in args], capture_output=True, text=True, check=True).stdout
        passos = []
        for linha in saida.splitlines():
            nome, *campos = linha.split()
            passos.append((nome, {k: int(x) for k, x in (f.split('=') for f in campos)}))
        return passos

    def canais(p):
        return p['a'], p['b'], p['c']

    # o caso do dono (29/11): o A e o B em ALL, a C no BK06; o A no 150 vai ao 100, e A -> B -> C -> A
    r = roda(ALL, ALL, BK06, TRIPLE, 150, 50, 205, 's100', 'ab', 'ab', 'ab')
    confere('TRIPLE, A e B em ALL e a C no BK06: na C, o lado B mostra o canal dela e so os 10 do BK06 se veem',
            (r[3][1]['lado'], r[3][1]['ev'], r[3][1]['cnob'], r[3][1]['vistos']), (1, 205, 1, 10))
    confere('  de volta ao A: o A no 100 (onde o dono o pos), o B no 50 e a C no 205, com os 300 canais a vista',
            (r[4][1]['lado'], r[4][1]['ev'], r[4][1]['outro'], *canais(r[4][1]), r[4][1]['vistos']),
            (0, 100, 50, 100, 50, 205, 300))
    r = roda(ALL, ALL, BK06, TRIPLE, 150, 50, 205, 'ab', 's60', 'ab', 'ab', 'ab', 'ab')
    confere('  o B mudado (50 -> 60) e a volta ate ele: B no 60, o A no 150',
            (r[5][1]['lado'], r[5][1]['ev'], *canais(r[5][1])[:2]), (1, 60, 150, 60))
    # o mesmo engano no B -> C: o A e a C com os mesmos bancos e o B noutro
    r = roda(ALL, BK06, ALL, TRIPLE, 150, 205, 50, 's100', 'ab', 'ab', 'ab')
    confere('TRIPLE, o A e a C em ALL e o B no BK06: na C, ela no 50 e o A no 100, com os 300 a vista',
            (r[3][1]['ev'], r[3][1]['outro'], r[3][1]['a'], r[3][1]['vistos']), (50, 100, 100, 300))
    confere('  de volta ao A: o A no 100, o B no 205 e a C no 50', canais(r[4][1]), (100, 205, 50))
    # cada vigia com o seu banco
    r = roda(BK02, ALL, BK06, TRIPLE, 120, 50, 205, 's130', 'ab', 'ab', 'ab')
    confere('TRIPLE, o A no BK02, o B em ALL e a C no BK06: os mapas de cada uma na vez dela (50, 300, 10, 50)',
            [p['vistos'] for _, p in r[1:]], [50, 300, 10, 50])
    confere('  de volta ao A: o A no 130, o B no 50 e a C no 205', canais(r[4][1]), (130, 50, 205))
    # o WATCH posto em SINGLE com a C em evidencia: a saida do menu volta ao A (menu_fecha_decide)
    r = roda(ALL, ALL, BK06, TRIPLE, 150, 50, 205, 's100', 'ab', 'ab', 'w1', 'menu')
    confere('SINGLE a partir da C (o menu fecha): o A em evidencia no 100, o B no 50, a C no 205',
            (r[5][1]['lado'], r[5][1]['ev'], *canais(r[5][1]), r[5][1]['cnob']), (0, 100, 100, 50, 205, 0))
    # o DUAL nunca passou pela recarga na tecla A/B
    r = roda(ALL, ALL, BK06, DUAL, 150, 50, 205, 's100', 'ab', 'ab')
    confere('DUAL, A e B em ALL e a C no BK06: A -> B -> A, o A no 100 e o B no 50',
            (r[3][1]['lado'], r[3][1]['ev'], *canais(r[3][1])[:2]), (0, 100, 100, 50))
    # os mesmos bancos nas tres: a tecla A/B nao remonta os mapas (le os 960 canais) e os canais ficam
    for m, nome in ((ALL, 'ALL'), (BK06, 'BK06')):
        a, b, cc = (150, 50, 205) if m == ALL else (205, 201, 209)
        r = roda(m, m, m, TRIPLE, a, b, cc, 's' + str(a - 1 if m == ALL else 203), 'ab', 'ab', 'ab')
        confere(f'TRIPLE, as tres em {nome}: A -> B -> C -> A sem remontar os mapas, e os canais no lugar',
                (r[4][1]['remontagens'], *canais(r[4][1])), (0, a - 1 if m == ALL else 203, b, cc))

print('\ntodos os testes passaram' if not falhas else f'\n{len(falhas)} FALHARAM: ' + ', '.join(falhas))
sys.exit(1 if falhas else 0)
