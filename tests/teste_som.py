"""O ROGER em som (firmware/src/som.c, v192) no PC.

Compila o som.c com o tests/teste_som.c (TESTE_PC: o chip de dados num vetor, o PTT e a interrupcao do microfone
imitados, um bloco de 256 amostras a cada 16 ms) e confere:
  1. o SOUND 1 com um som valido toca: a saida a 16 kHz traz, seguidas, as amostras de 8 kHz e as medias com a
     anterior, no nivel do AFSK (+-8128), e o resto e silencio;
  2. durante o som o 0x30 fica com o bit 2 (o ADC do microfone), e depois volta ao que era; o ESTADO_MSG volta a 0;
  3. o slot apagado, a soma errada e o tamanho acima de 3 s nao tocam (mas devolvem 1: o roger e um SOUND, e o fim de
     fabrica segue sem roger);
  4. o ROGER em outra coisa (o CUSTOM 1) devolve 0, sem tocar;
  5. o PTT apertado de novo corta o som;
  6. os 3 s inteiros (24000 amostras) cabem no prazo de 4 s.
Uso: python -I tests/teste_som.py   (precisa do zig: pip install ziglang)
"""
import math
import os
import struct
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
falhas = []


def confere(nome, obtido, esperado):
    ok = obtido == esperado
    print(f'{nome}: {"ok" if ok else "FALHOU"}')
    if not ok:
        print(f'    obtido:   {obtido!r}\n    esperado: {esperado!r}')
        falhas.append(nome)


def slot(k):
    return 0xDF000 + k * 0x6000


def grava_som(chip, k, amostras, soma=None, n=None):
    s = (0x1234 + sum(amostras)) & 0xFFFF if soma is None else soma
    cab = b'SND1' + struct.pack('<HH', len(amostras) if n is None else n, s) + b'TESTE\0\0\0'
    chip[slot(k):slot(k) + 16 + len(amostras)] = cab + bytes(amostras)


def esperado(amostras):
    """A saida de 16 kHz de som_bloco para as amostras, a partir da anterior 128, e a media da ultima com o silencio que
    vem depois dela."""
    saida, anterior = [], 128
    for x in amostras:
        saida += [(anterior + x - 256) * 32, (x - 128) * 64]
        anterior = x
    return saida + [(anterior - 128) * 32]


def roda(exe, pasta, chip, roger, corte=0):
    bin_ = os.path.join(pasta, 'chip.bin')
    raw = os.path.join(pasta, 'saida.raw')
    with open(bin_, 'wb') as f:
        f.write(bytes(chip))
    r = subprocess.run([exe, bin_, str(roger), raw, str(corte)], capture_output=True, text=True, check=True)
    campos = dict(c.split('=') for c in r.stdout.split())
    dados = open(raw, 'rb').read()
    saida = list(struct.unpack('<%dh' % (len(dados) // 2), dados))
    return campos, saida


def contem(saida, quer):
    """Onde a sequencia quer aparece inteira na saida, com o resto em silencio; -1 se nao."""
    for i in range(len(saida) - len(quer) + 1):
        if saida[i:i + len(quer)] == quer:
            resto = saida[:i] + saida[i + len(quer):]
            return i if not any(resto) else -2
    return -1


def main():
    pasta = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
    exe = os.path.join(pasta.name, 'teste_som.exe')
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-Wall', '-Wextra', '-I',
                    os.path.join(RAIZ, 'tests'), '-o', exe, os.path.join(RAIZ, 'tests', 'teste_som.c')], check=True)
    # meio segundo de 1000 Hz, 8 bits sem sinal, comecando fora do meio (para a primeira amostra nao ser 0)
    tom = [int(128 + 100 * math.sin(2 * math.pi * 1000 * (i + 1) / 8000)) for i in range(4000)]
    chip = bytearray(b'\xff' * 0x100000)
    grava_som(chip, 0, tom)

    c, saida = roda(exe, pasta.name, chip, 8)
    confere('1. o SOUND 1 valido toca: devolve 1', c['devolveu'], '1')
    confere('1b. e a saida traz o som inteiro, interpolado a 16 kHz, com silencio em volta',
            contem(saida, esperado(tom)) >= 0, True)
    confere('1c. no nivel do AFSK: o pico em +-8128 ou menos', max(abs(x) for x in saida) <= 8128, True)
    confere('2. o 0x30 com o bit 2 durante o som, e de volta ao que era',
            (int(c['r30_durante'], 16) & 4, c['r30_depois']), (4, 'bff1'))
    confere('2b. o ESTADO_MSG de volta a 0', c['estado'], '0')

    c, saida = roda(exe, pasta.name, chip, 9)
    confere('3. o slot apagado nao toca, mas devolve 1 (o fim de fabrica sem roger)',
            (c['devolveu'], c['amostras'], c['r30_durante']), ('1', '0', '0'))
    ruim = bytearray(chip)
    grava_som(ruim, 0, tom, soma=1)
    c, _ = roda(exe, pasta.name, ruim, 8)
    confere('3b. a soma errada nao toca', (c['devolveu'], c['amostras']), ('1', '0'))
    ruim = bytearray(chip)
    grava_som(ruim, 0, tom, n=24001)
    c, _ = roda(exe, pasta.name, ruim, 8)
    confere('3c. o tamanho acima de 3 s nao toca', (c['devolveu'], c['amostras']), ('1', '0'))

    c, _ = roda(exe, pasta.name, chip, 5)
    confere('4. o CUSTOM 1 devolve 0, sem tocar', (c['devolveu'], c['amostras']), ('0', '0'))

    c, saida = roda(exe, pasta.name, chip, 8, corte=200)
    confere('5. o PTT apertado de novo corta o som (menos de 250 ms tocados)',
            (c['devolveu'], int(c['amostras']) < 250 * 16, c['estado'], c['r30_depois']), ('1', True, '0', 'bff1'))

    longo = [128 + (i * 7) % 100 for i in range(24000)]
    grava_som(chip, 2, longo)
    c, saida = roda(exe, pasta.name, chip, 10)
    confere('6. os 3 s inteiros do SOUND 3 tocam no prazo', contem(saida, esperado(longo)) >= 0, True)

    print('tudo certo' if not falhas else '%d FALHARAM: %s' % (len(falhas), ', '.join(falhas)))
    return not falhas


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
