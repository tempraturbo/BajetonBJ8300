"""Confere o tom achado do scan QT (v186) no PC: o tom_qt do firmware/src/telas.c, que monta o texto do cartao do estado
no lugar da rotina de fabrica 0x01E45BD2 (docs/engenharia-reversa.md, secao 49), contra o que ela escrevia sem os
espacos ("   %3d.%0.1d" no CTCSS, "   D" + tres octais + "N" no DCS do codigo, "   %6X" no DCS cru e "   NONE ").
As variantes sao as do b_scanqt_tom (tela.c): 2 + tipo + do_codigo, dos tres chamadores de fabrica. Compila o
firmware/previa/previa.c, que inclui o tela.c, com o main trocado pelo do teste. Precisa do zig (pip install ziglang).
Uso: python -I tests/teste_scanqt.py
"""
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIRMWARE = os.path.join(RAIZ, 'firmware')
# (tipo, tom, do_codigo) como os chamadores de fabrica passam, e o texto esperado
CASOS = ((0, 0, 0, 'NONE'), (1, 1365, 0, '136.5'), (1, 670, 0, '67.0'), (1, 2541, 0, '254.1'), (1, 1000, 0, '100.0'),
         (2, 0o23, 1, 'D023N'), (2, 0o754, 1, 'D754N'), (2, 0, 1, 'D000N'), (2, 0x2A5B3C, 0, '2A5B3C'),
         (2, 0x7FFFFF, 0, '7FFFFF'), (2, 0, 0, '0'),
         # as pontas de 32 bits, que o buffer de 16 B tem de caber (a de fabrica tambem usava 16)
         (2, 0xFFFFFFFF, 0, 'FFFFFFFF'), (2, 0xFFFFFFFF, 1, 'D37777777777N'), (1, 0xFFFFFFFF, 0, '429496729.5'))

C = r'''#define main previa_main
#include "%s"
#undef main

int main(int argc, char **argv)
{
    char s[16];
    int i;

    for (i = 1; i + 2 < argc; i += 3)   /* tipo, tom, do_codigo: a variante como o b_scanqt_tom a soma */
        printf("%%s\n", tom_qt(s, 2 + strtoul(argv[i], 0, 0) + strtoul(argv[i + 2], 0, 0), strtoul(argv[i + 1], 0, 0)));
    return 0;
}
''' % os.path.join(FIRMWARE, 'previa', 'previa.c').replace('\\', '/')

sys.path.insert(0, os.path.join(FIRMWARE, 'previa'))
import tela_pc  # noqa: E402

tela_pc.prepara()       # os .h gerados que a tela usa (a fonte e as tabelas do menu), como a previa os gera
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as pasta:
    c, exe = os.path.join(pasta, 'teste_scanqt.c'), os.path.join(pasta, 'teste_scanqt.exe')
    open(c, 'w', encoding='utf-8').write(C)
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-w', '-DPREVIA', '-I', os.path.join(FIRMWARE, 'build'),
                    '-o', exe, c], check=True)
    args = [str(v) for t, tom, d, _ in CASOS for v in (t, tom, d)]
    obtidos = subprocess.run([exe] + args, capture_output=True, text=True, check=True, timeout=30).stdout.split()

falhas = []
for (t, tom, d, esperado), obtido in zip(CASOS, obtidos + [None] * len(CASOS)):
    ok = obtido == esperado
    print(f'tipo {t}, tom {tom:#x}, do_codigo {d}: {obtido!r} ' + ('ok' if ok else f'FALHOU (esperado {esperado!r})'))
    if not ok:
        falhas.append((t, tom, d))
print('tudo certo' if not falhas else f'FALHOU: {len(falhas)}')
sys.exit(1 if falhas else 0)
