"""Compila o radio do teste da conversa (tests/radio_dll.c: o mensagem.c e o morse_ble.c do firmware) numa DLL de 32 bits,
que o TesteTempraLink carrega para o Tempra Link conversar com ele. Precisa do zig (pip install ziglang).
Uso: python -I tests/radio_dll.py <saida.dll>
"""
import os
import subprocess
import sys

PASTA = os.path.dirname(os.path.abspath(__file__))

r = subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-target', 'x86-windows-gnu', '-shared', '-s', '-O2', '-Wall', '-Wextra',
                    '-Wno-unused-function', '-Wno-unused-variable', '-DTESTE_RX', '-I', PASTA, '-o', sys.argv[1],
                    os.path.join(PASTA, 'radio_dll.c')], capture_output=True, text=True)
if r.returncode or 'warning' in r.stderr:
    sys.exit('nao compilou limpo:\n' + r.stderr)
