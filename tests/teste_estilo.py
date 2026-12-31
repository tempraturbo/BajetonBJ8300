"""Confere no PC a pasta STYLE (v206) e as vagas do QUICK ACCESS com ela.

As cores: o bloco do STYLE sai do proprio firmware/src/tela.c e roda com as 65536 cores em cada um dos 96 estilos: o de
fabrica nao toca em nada; o FREQ COLOR e o S-METER em THEME so trocam as cores deles; o THEME, so a familia do verde; e
o NIGHT deixa tudo vermelho, na ordem de claridade. Confere tambem o que fica fora: a janela de uma linha (a imagem do
SSTV), a RAM em volta do buffer e o byte sem a marca da copia.

O registro: o bloco do ajustes.c roda com o le_registro e o grava_registro imitados: cada item da pasta muda so os bits
dele, um byte invalido vale o de fabrica, e as vagas gravadas antes da STYLE (de 1 a 26) abrem o mesmo de antes.
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_estilo.py
"""
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(RAIZ, 'firmware', 'src')
sys.path.insert(0, os.path.join(RAIZ, 'firmware', 'scripts'))
import montar                                                                   # noqa: E402  (as pastas do menu)


def fonte(nome):
    return open(os.path.join(SRC, nome), encoding='utf-8').read()


def pedaco(texto, de, ate):
    i = texto.index(de)
    return texto[i:texto.index(ate, i)]


tela, ajustes = fonte('tela.c'), fonte('ajustes.c')
cores = '\n'.join(re.findall(r'^#define COR_\w+ +0x[0-9A-F]{4}u.*?$', tela, re.M))
cores = re.sub(r'/\*.*', '', cores)
estilo = pedaco(tela, '/* ---------- o STYLE', '/* Abre a janela [x0')
registro = pedaco(ajustes, 'struct extra {', '/* ---------- o squelch') + ajustes[ajustes.index('/* ---------- a pasta STYLE'):]
for de, para in (('(volatile struct ram_extra *)0x0000D4A8', '(volatile struct ram_extra *)(ram + 0xD4A8)'),
                 ('(volatile u8 *)0x0000716C', '(volatile u8 *)(ram + 0x716C)')):
    assert registro.count(de) == 1, de
    registro = registro.replace(de, para)

PASTAS = sorted(montar.GRUPOS)
TOOLS = sorted(montar.GRUPOS['TOOLS'])

C = r'''
#include <stdio.h>
#include <string.h>
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef short s16;
static u8 ram[0x20000];
#define RAM(tipo, endereco) (*(volatile tipo *)(ram + (u32)(endereco)))
#define FIRMWARE(nome, endereco) typedef int fw_##nome
#define NO_TEMPRA
#define DADO_NO_TEMPRA
#define VIDEO     0x10190u
#define JAN_Y0    RAM(u8, 0x1460A)
#define JAN_Y1    RAM(u8, 0x1460E)
#define JAN_LINHA RAM(u16, 0x14610)
#define VALOR     RAM(u16, 0x14BFC)
#define SETOR_EXTRA 0xDC000u
''' + cores + '\n' + fonte('rapido.h') + fonte('iambic.h') + fonte('teclado.h') + r'''
static const char *const pastas[] = {"-", ''' + ', '.join(f'"{p}"' for p in PASTAS) + r'''};
static const char *const telas[] = {''' + ', '.join(f'"{p}"' for p in TOOLS) + r'''};
const char *rapido_nome(unsigned d, char *s)
{
    return strcpy(s, d <= RAPIDO_PASTAS ? pastas[d] : telas[d - RAPIDO_PASTAS - 1]);
}
static u8 chip[32];
static int tem, gravou;
int le_registro(u32 setor, void *d, unsigned n)
{
    if (tem && setor == SETOR_EXTRA)
        memcpy(d, chip, n);
    else
        memset(d, 0, n);
    return tem;
}
static unsigned aceita, avisos, avisado;
unsigned teclado_confirma(unsigned novo) { avisos++; avisado = novo; return aceita; }
void grava_registro(u32 setor, void *d, unsigned n) { (void)setor; memcpy(chip, d, n); tem = 1; gravou++; }
/* o anuncio do Bluetooth (0x01E3CF5A): 0 o tira do ar, 1 o refaz com o nome da RAM */
static char anuncio[14];
static unsigned anuncios, no_ar;
void BLE_ANUNCIA(unsigned liga)
{
    anuncios++;
    no_ar = liga;
    if (liga)
        memcpy(anuncio, ram + 0x716C, 13);
}
''' + estilo + registro + r'''
static int ruins;
static void confere(const char *nome, int ok)
{
    printf("%s: %s\n", nome, ok ? "ok" : "FALHOU");
    ruins += !ok;
}
static u16 fora[65536];

/* As 65536 cores pelo caminho do firmware, em janelas de 64 x 64 (o buffer tem 10240 B), com a RAM em volta marcada. */
static int passa(unsigned e)
{
    unsigned c, k;
    u8 *v = ram + VIDEO;

    RAM(u8, 0xD4A8) = 0x5E;
    RAM(u8, 0xD4AB) = (u8)e;
    JAN_Y0 = 10;
    JAN_Y1 = 74;
    JAN_LINHA = 128;
    v[-1] = v[8192] = v[8193] = 0x26;          /* metade de uma cor da familia: uma escrita a mais apareceria */
    for (c = 0; c < 65536; c += 4096) {
        for (k = 0; k < 4096; k++) {
            v[2 * k] = (u8)((c + k) >> 8);
            v[2 * k + 1] = (u8)(c + k);
        }
        estilo_pinta();
        for (k = 0; k < 4096; k++)
            fora[c + k] = (u16)(v[2 * k] << 8 | v[2 * k + 1]);
    }
    return v[-1] == 0x26 && v[8192] == 0x26 && v[8193] == 0x26;
}

static int na_familia(unsigned c)
{
    for (unsigned k = 0; k < TEMA_CORES; k++)
        if (tema_verde[k] == c)
            return (int)k;
    return -1;
}

int main(void)
{
    static const u16 freq[4] = {COR_FREQ, COR_VERDE, COR_TEXTO_AMBAR, COR_TEXTO_BANCO};
    unsigned e, c, k, d;
    int borda = 1, certo = 1, noite = 1, so = 1;
    u8 v[RAPIDAS], w[RAPIDAS];
    char s[40];

    for (e = 0; e < 96; e++) {
        unsigned tema = e & 7;
        borda &= passa(e);
        for (c = 0; c < 65536; c++) {
            unsigned q = c;
            if (q == COR_FREQ)
                q = freq[e >> 3 & 3];
            if (e >> 5 == 1 && (q == COR_MED_VERDE || q == COR_MED_AMARELO || q == COR_MED_VERMELHO))
                q = COR_VERDE;
            if (tema == 7) {
                unsigned r = fora[c] >> 11, g = fora[c] >> 5 & 63, b = fora[c] & 31;
                noite &= g <= r && b * 4 <= r + 3 && (q < 0x0841 || r > 0) && fora[c] == fora[q];
            } else if (tema && na_familia(q) >= 0) {
                certo &= fora[c] == tema_cores[tema - 1][na_familia(q)];
            } else {
                so &= fora[c] == q;
            }
        }
    }
    confere("cores: o FREQ COLOR, o S-METER e o THEME trocam cada um as suas (96 estilos, 65536 cores)", certo && so);
    confere("cores: o NIGHT deixa todas vermelhas, e nenhuma cor visivel some", noite);
    confere("cores: nada escrito fora da janela", borda);
    passa(7);
    confere("cores: no NIGHT, o branco mais claro que o cinza, que o verde escuro, que o fundo",
            fora[0xFFFF] > fora[COR_CINZA] && fora[COR_CINZA] > fora[COR_SEG_FUNDO] && fora[COR_SEG_FUNDO] > fora[COR_FUNDO]);
    for (c = 0, d = 1; c < TEMA_CORES; c++)
        for (e = 0; e < c; e++)
            d &= tema_verde[c] != tema_verde[e];
    confere("cores: a familia do verde sem repeticao", d);

    /* o que fica como veio: a linha do SSTV, o byte sem a marca e o estilo de fabrica com o SOLID */
    JAN_Y0 = 40;
    JAN_Y1 = 41;
    JAN_LINHA = 320;
    RAM(u8, 0xD4AB) = 7;
    for (k = 0; k < 160; k++)
        RAM(u16, VIDEO + 2 * k) = 0xFFFF;
    estilo_pinta();
    for (k = 0, d = 1; k < 160; k++)
        d &= RAM(u16, VIDEO + 2 * k) == 0xFFFF;
    confere("cores: a janela de uma linha (o SSTV) fica como veio", d);
    JAN_Y1 = 60;
    RAM(u8, 0xD4A8) = 0;
    estilo_pinta();
    confere("cores: sem a marca da copia na RAM, nada muda", RAM(u16, VIDEO) == 0xFFFF && !MEDIDOR_CHEIO);
    RAM(u8, 0xD4A8) = 0x5E;
    RAM(u8, 0xD4AB) = 2 << 5;
    confere("medidor: o SOLID, e so ele, tira o vao", MEDIDOR_CHEIO && (RAM(u8, 0xD4AB) = 1 << 5, !MEDIDOR_CHEIO));

    /* o registro */
    memset(ram, 0xAA, sizeof ram);
    tem = 0;
    extra_carrega();
    confere("registro: sem ele, o estilo de fabrica e os niveis em 5",
            RAM(u8, 0xD4AB) == 0 && EXTRA.snr_nivel == 5 && EXTRA.voz_nivel == 5 && RAM(u8, 0xD4BF) == 0xAA);
    d = 1;
    for (e = 0; e < 96; e++) {
        VALOR = e & 7;
        tema_grava();
        VALOR = e >> 3 & 3;
        freq_cor_grava();
        VALOR = e >> 5;
        medidor_grava();
        d &= chip[23] == e && RAM(u8, 0xD4AB) == e && RAM(u8, 0xD4A8) == 0x5E && tema_le() == (e & 7) &&
             freq_cor_le() == (e >> 3 & 3) && medidor_le() == e >> 5 && chip[5] == 5 && chip[6] == 5;
    }
    confere("registro: cada item muda so os bits dele, no byte 23, e a copia na RAM acompanha", d);
    for (e = 96, d = 1; e < 256; e++) {
        chip[23] = (u8)e;
        extra_carrega();
        d &= RAM(u8, 0xD4AB) == 0;
    }
    confere("registro: um byte invalido vale o de fabrica", d);
    for (e = 1, d = 1; e <= 10; e++)
        for (c = 1; c <= 10; c++) {
            chip[5] = (u8)e;
            chip[6] = (u8)c;
            extra_carrega();
            d &= EXTRA.snr_nivel == e && EXTRA.voz_nivel == c;
        }
    confere("registro: o SNR LEVEL e o VOICE LEVEL, de 1 a 10, na copia de 4 bits cada", d);

    chip[23] = 0;
    extra_carrega();
    chip[8] = 7;
    d = extra_do_cabo() == 0 && EXTRA.busca_tempo == 7;
    chip[23] = 5;
    d &= extra_do_cabo() == 1 && RAM(u8, 0xD4AB) == 5 && extra_do_cabo() == 0;
    confere("registro: pelo cabo, vale na hora, e so o estilo mudado pede a tela inteira", d);

    /* o SYSTEM > KEYPAD (v207): o byte 24 do registro e os 4 bits de cima do 0xD4A9, com o SQL MODE nos de baixo */
    chip[4] = 2;
    chip[24] = 0;
    extra_carrega();
    d = teclado_le() == 0 && RAM(u8, 0xD4A9) == 2;
    gravou = 0;
    VALOR = 0;
    teclado_grava();
    d &= !avisos && !gravou && VALOR == 0;
    confere("KEYPAD: de fabrica o BJ-8300, e gravar o que ja esta nao avisa nem grava", d);
    VALOR = 1;
    teclado_grava();
    d = avisos == 1 && avisado == 1 && !gravou && VALOR == 0 && teclado_le() == 0 && RAM(u8, 0xD4A9) == 2;
    confere("KEYPAD: o aviso cancelado nao grava nada, e o menu volta a mostrar o de antes", d);
    aceita = 1;
    VALOR = 1;
    teclado_grava();
    d = avisos == 2 && gravou == 1 && VALOR == 1 && teclado_le() == 1 && RAM(u8, 0xD4A9) == 0x12 && chip[24] == 1;
    VALOR = 0;
    teclado_grava();
    d &= avisos == 3 && avisado == 0 && gravou == 2 && teclado_le() == 0 && RAM(u8, 0xD4A9) == 2;
    confere("KEYPAD: com o OK grava, vale na hora nos dois sentidos, e o SQL MODE nao muda", d);
    VALOR = 2;                                /* v210: o do BJ-7800, ida e volta */
    teclado_grava();
    d = avisado == 2 && chip[24] == 2 && teclado_le() == 2 && RAM(u8, 0xD4A9) == 0x22;
    chip[24] = 0;
    extra_carrega();
    d &= teclado_le() == 0;
    chip[24] = 2;
    extra_carrega();
    d &= teclado_le() == 2 && RAM(u8, 0xD4A9) == 0x22;
    confere("KEYPAD: o do BJ-7800 grava e volta na partida", d);
    for (e = 3, d = 1; e < 256; e++) {
        chip[24] = (u8)e;
        extra_carrega();
        d &= teclado_le() == 0 && RAM(u8, 0xD4A9) == 2;
    }
    chip[24] = 0;
    confere("KEYPAD: um byte invalido vale o BJ-8300", d);

    /* o nome do Bluetooth (v213): as 13 letras da RAM, que a partida copia da flash, e o anuncio refeito so se preciso */
    {
        static const char *const nomes[3] = {"BJ8300-TEMPRA", "HF123D-TEMPRA", "BJ7800-TEMPRA"};
        for (e = 0, d = 1; e < 3; e++) {              /* a partida, com o Bluetooth ainda desligado */
            memcpy(ram + 0x716C, nomes[0], 13);
            RAM(u8, 0x1479C) = 0;
            anuncios = 0;
            chip[24] = (u8)e;
            extra_carrega();
            d &= !memcmp(ram + 0x716C, nomes[e], 13) && !anuncios && ram[0x716B] == 0xAA && ram[0x716C + 13] == 0xAA;
        }
        confere("Bluetooth: na partida o nome ja e o do KEYPAD, sem mexer no anuncio nem na RAM em volta", d);
        RAM(u8, 0x1479C) = 1;
        for (e = 0, d = 1; e < 9; e++) {              /* o menu, de qualquer um para qualquer um, com ele ligado */
            VALOR = e / 3;
            teclado_grava();
            anuncios = 0;
            VALOR = e % 3;
            teclado_grava();
            d &= !memcmp(ram + 0x716C, nomes[e % 3], 13) && anuncios == (e / 3 == e % 3 ? 0 : 2) &&
                 (!anuncios || no_ar && !memcmp(anuncio, nomes[e % 3], 13));
        }
        confere("Bluetooth: trocar o KEYPAD no menu refaz o anuncio com o nome novo, e o mesmo nao mexe nele", d);
        aceita = 0;
        anuncios = 0;
        VALOR = 0;
        teclado_grava();
        d = !anuncios && !memcmp(ram + 0x716C, nomes[2], 13);
        aceita = 1;
        chip[24] = 1;                                 /* o KEYPAD gravado pelo cabo */
        extra_do_cabo();
        d &= anuncios == 2 && !memcmp(anuncio, nomes[1], 13);
        RAM(u8, 0x1479C) = 0;
        chip[24] = 0;
        extra_do_cabo();
        d &= anuncios == 2 && !memcmp(ram + 0x716C, nomes[0], 13);
        confere("Bluetooth: o aviso cancelado nao troca o nome, o cabo troca, e desligado ele nao liga sozinho", d);
        anuncios = 0;
        chip[7] = 3;                                  /* outro ajuste pelo cabo */
        RAM(u8, 0x1479C) = 1;
        extra_do_cabo();
        confere("Bluetooth: os outros ajustes nao mexem no anuncio", !anuncios);
        chip[7] = 0;
    }

    /* o manipulador (v210): os bytes 26 a 28, com o que ja estava gravado como estava */
    chip[23] = 5;
    chip[24] = 2;
    chip[26] = chip[27] = chip[28] = 0;       /* o registro da V4.7T */
    d = keyer_get_mode() != KEYER_OFF;        /* o lixo da RAM, que a partida limpa (bancos.c, zera_envio) */
    keyer_desliga();
    extra_carrega();
    d &= keyer_get_reverse() == 0 && keyer_get_format() == 0 && keyer_get_hold() == KEYER_HOLD_DEFAULT;
    VALOR = 1;
    keyer_save_reverse();
    VALOR = 1;
    keyer_save_format();
    for (e = 0; e < KEYER_HOLD_OPTIONS; e++) {
        VALOR = e;
        keyer_save_hold();
        d &= chip[28] == e + 1 && keyer_get_hold() == e;
    }
    d &= chip[26] == 1 && chip[27] == 1 && chip[23] == 5 && chip[24] == 2 && chip[4] == 2;
    extra_carrega();
    d &= keyer_get_reverse() == 1 && keyer_get_format() == 1 && keyer_get_hold() == KEYER_HOLD_OPTIONS - 1 &&
         keyer_get_mode() == KEYER_OFF && keyer_get_qsk() == 0 && teclado_le() == 2;
    chip[26] = chip[27] = 7;                  /* um byte invalido */
    chip[28] = 99;
    extra_carrega();
    d &= keyer_get_reverse() == 0 && keyer_get_format() == 0 && keyer_get_hold() == KEYER_HOLD_DEFAULT;
    memset(chip + 23, 0, 6);
    confere("manipulador: os tres ajustes gravam so os bytes deles, e o registro da V4.7T abre no padrao", d);

    /* as vagas */
    for (e = 0, d = 1; e < RAPIDO_OPCOES; e++) {
        memset(chip + 18, 0, 5);
        chip[18] = (u8)e;
        rapido_vagas_le(v);
        gravou = 0;
        rapido_vagas_grava(v);
        d &= v[0] < RAPIDO_OPCOES && gravou == 0 && chip[18] == e;
        for (c = 0; c < e; c++) {              /* e nenhuma repete o destino de outra */
            chip[18] = (u8)c;
            rapido_vagas_le(w);
            d &= w[0] != v[0];
        }
        chip[18] = (u8)e;
        printf("vaga %u %s\n", e, e ? rapido_nome(v[0], s) : "-");
    }
    confere("vagas: ler e gravar de volta nao muda o registro", d);
    memset(chip + 18, 0, 5);
    chip[19] = 27;
    chip[20] = 15;
    rapido_resumo(s);
    confere("vagas: o resumo do menu diz STYLE e SYSTEM", !strcmp(s, "STYLE, SYSTEM"));
    return ruins;
}
'''

ANTES = ['APRS (SMS)', 'AUDIO', 'BANKS', 'CALIBRATION', 'CH MEMORY', 'CHANNEL', 'DISPLAY', 'DTMF', 'KEYS', 'MIC', 'MORSE',
         'REPEATER', 'SCAN', 'SQL', 'SYSTEM', 'TONES', 'TOOLS', 'TX', 'WATCH']      # as pastas da V4.6T, na ordem dela

with tempfile.TemporaryDirectory() as pasta:
    arq, exe = os.path.join(pasta, 'estilo.c'), os.path.join(pasta, 'estilo.exe')
    open(arq, 'w', encoding='utf-8').write(C)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O2', '-w', '-o', exe, arq], check=True)
    r = subprocess.run([exe], capture_output=True, text=True)
vagas = {int(n): nome for n, nome in re.findall(r'^vaga (\d+) (.*)$', r.stdout, re.M)}
print('\n'.join(x for x in r.stdout.splitlines() if not x.startswith('vaga ')))
ok = [vagas.get(k) for k in range(1, 28)] == ANTES + TOOLS + ['STYLE']
print('vagas: os numeros de 1 a 26 do registro abrem o mesmo da V4.6T, e o 27, a STYLE:', 'ok' if ok else f'FALHOU {vagas}')
sys.exit(r.returncode != 0 or not ok)
