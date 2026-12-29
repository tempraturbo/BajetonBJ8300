"""Confere no PC a conversa do Tempra Link com o radio (v210): as mensagens de Morse e de APRS pelo Bluetooth, com a tela
MESSAGES aberta (firmware/src/mensagem.c e morse_ble.c, inteiros; docs/engenharia-reversa.md, secao 72). O radio, o app e o
ar em volta estao no tests/teste_conversa.c, e o modem, a flash e as teclas no tests/teste_rx.h.
Precisa do zig (pip install ziglang). Uso: python -I tests/teste_conversa.py
"""
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as pasta:
    exe = os.path.join(pasta, 'teste_conversa.exe')
    r = subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O2', '-UNDEBUG', '-Wall', '-Wextra', '-Wno-unused-function',
                        '-Wno-unused-variable', '-DTESTE_RX', '-I', os.path.join(RAIZ, 'tests'), '-o', exe,
                        os.path.join(RAIZ, 'tests', 'teste_conversa.c')], capture_output=True, text=True)
    if r.returncode or 'warning' in r.stderr:
        sys.exit('nao compilou limpo:\n' + r.stderr)
    r = subprocess.run([exe], capture_output=True, text=True, errors='replace', timeout=300)
    print(r.stdout, end='')
sys.exit(r.returncode)
