"""O decodificador de SSTV do radio (firmware/src/sstv.c, v188) no PC, contra um codificador independente, o pysstv.

Para cada modo, gera o audio de uma imagem de teste (barras de cor, rampas de cinza e de cada cor, um circulo e uma
diagonal), estraga o sinal e o passa pelo tests/teste_sstv.c (o sstv.c compilado com TESTE_PC, em blocos de 256
amostras a 16 kHz, como a interrupcao do audio os entrega), conferindo:
  1. o VIS escolhe o modo certo e a imagem chega ao fim;
  2. a tela (160x128, a imagem reduzida pelo maior lado e centrada na vertical) fica perto da imagem reduzida aqui: o
     erro medio por canal de cor, de 0 a 255, abaixo do limite de cada estrago.
Os estragos: limpo; chiado (~10 dB de relacao sinal/ruido); corte (o som saturado ate quase a onda quadrada, filtrado
antes do ADC, como no sigma-delta do JieLi); relogio (o ADC 0,3% fora do relogio do transmissor); e tudo junto com o
alto-falante pequeno (graves cortados, agudos caindo) e o relogio para o outro lado.
O Scottie 1 do pysstv nao manda o pulso de 9 ms antes da primeira linha (Barber); o S1pulso o acrescenta.
Uso: python -I tests/teste_sstv.py [modo ...] [--png pasta]
     (precisa do zig, do numpy, do Pillow e do pysstv: pip install ziglang numpy pillow pysstv)
"""
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
try:
    import numpy as np
    from PIL import Image, ImageDraw
    import pysstv.color as C
except ImportError:
    sys.exit('precisa do numpy, do Pillow e do pysstv: pip install numpy pillow pysstv')

TAXA = 16000
falhas = []


class ScottieS1Pulso(C.ScottieS1):
    """O Scottie 1 do pysstv com o pulso de 9 ms antes da primeira linha (Barber)."""
    def gen_image_tuples(self):
        yield 1200, 9
        yield from super().gen_image_tuples()


MODOS = {
    'M1': (C.MartinM1, 'MARTIN 1'), 'M2': (C.MartinM2, 'MARTIN 2'),
    'S1': (C.ScottieS1, 'SCOTTIE 1'), 'S2': (C.ScottieS2, 'SCOTTIE 2'), 'SDX': (C.ScottieDX, 'SCOTTIE DX'),
    'S1pulso': (ScottieS1Pulso, 'SCOTTIE 1'), 'R36': (C.Robot36, 'ROBOT 36'),
    'PD90': (C.PD90, 'PD90'), 'PD120': (C.PD120, 'PD120'), 'PD160': (C.PD160, 'PD160'), 'PD180': (C.PD180, 'PD180'),
    'PD240': (C.PD240, 'PD240'), 'PD290': (C.PD290, 'PD290'),
}
TAMANHO = {'M2': (320, 256)}   # a imagem que o modo mostra (o Martin 2 manda 160 colunas de uma tela de 320x256)
# o erro medio aceito em cada estrago (de 0 a 255)
ESTRAGOS = {'limpo': 15, 'chiado': 30, 'corte': 30, 'relogio0.3': 30, 'falante+corte+chiado+relogio-0.2': 40}


def imagem_teste(largura, altura):
    im = Image.new('RGB', (largura, altura))
    d = ImageDraw.Draw(im)
    cores = [(255, 255, 255), (255, 255, 0), (0, 255, 255), (0, 255, 0), (255, 0, 255), (255, 0, 0), (0, 0, 255),
             (0, 0, 0)]
    for i, c in enumerate(cores):
        d.rectangle([i * largura // 8, 0, (i + 1) * largura // 8 - 1, altura // 2 - 1], fill=c)
    for x in range(largura):
        v = x * 255 // (largura - 1)
        for k, cor in enumerate(((v, v, v), (v, 0, 0), (0, v, 0), (0, 0, v))):
            d.line([x, altura * (4 + k) // 8, x, altura * (5 + k) // 8 - 1], fill=cor)
    d.ellipse([largura // 3, altura // 8, 2 * largura // 3, 3 * altura // 8], outline=(0, 0, 0),
              width=max(2, largura // 80))
    d.line([0, 0, largura - 1, altura - 1], fill=(255, 128, 0), width=max(2, largura // 100))
    return im


def audio(nome):
    cls = MODOS[nome][0]
    largura, altura = TAMANHO.get(nome, (cls.WIDTH, cls.HEIGHT))
    im = imagem_teste(largura, altura)
    fonte = im.resize((cls.WIDTH, cls.HEIGHT), Image.BOX) if (cls.WIDTH, cls.HEIGHT) != (largura, altura) else im
    return np.fromiter(cls(fonte, TAXA, 16).gen_samples(), dtype=np.int16).astype(np.float64), im


def estraga(x, como, rng):
    x = np.concatenate([np.zeros(TAXA), x / 32768.0, np.zeros(TAXA)])   # 1 s de silencio antes e depois
    for e in como.split('+'):
        if e == 'chiado':
            x = x + rng.normal(0, np.sqrt(np.mean(x ** 2) / 10), len(x))
        elif e == 'corte':                     # saturado no analogico (a 64 kHz) e filtrado antes do ADC
            h = np.sinc(np.arange(-48, 49) / 4) * np.hamming(97)
            h /= h.sum()
            x4 = np.zeros(len(x) * 4)
            x4[::4] = x * 4
            x4 = np.clip(np.convolve(x4, h, mode='same') * 8, -0.5, 0.5)
            x = np.convolve(x4, h, mode='same')[::4]
        elif e.startswith('relogio'):
            t = np.arange(0, len(x) - 1, 1 + float(e[7:]) / 100)
            x = np.interp(t, np.arange(len(x)), x)
        elif e == 'falante':                   # passa-baixa leve (~1,7 kHz) e sem o que fica abaixo de ~250 Hz
            x = np.convolve(x, np.ones(9) / 9, mode='same')
            x = x - np.convolve(x, np.ones(64) / 64, mode='same')
    return np.clip(x * 32767, -32768, 32767).astype('<i2')


def main():
    args = sys.argv[1:]
    png = None
    if '--png' in args:
        i = args.index('--png')
        png = args[i + 1]
        del args[i:i + 2]
    nomes = args or list(MODOS)
    pasta = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
    exe = os.path.join(pasta.name, 'teste_sstv.exe')
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O2', '-Wall', '-o', exe,
                    os.path.join(RAIZ, 'tests', 'teste_sstv.c')], check=True)
    raw, rgb = os.path.join(pasta.name, 'entrada.raw'), os.path.join(pasta.name, 'tela.rgb')
    rng = np.random.default_rng(1)
    for nome in nomes:
        cls, modo = MODOS[nome]
        x, im = audio(nome)
        largura, altura = TAMANHO.get(nome, (cls.WIDTH, cls.HEIGHT))
        alt = altura * 160 // largura
        y0 = (128 - alt) // 2
        ref = np.asarray(im.resize((160, alt), Image.BOX)).astype(np.int32)
        for como, limite in ESTRAGOS.items():
            estraga(x, como, rng).tofile(raw)
            r = subprocess.run([exe, raw, rgb], capture_output=True, text=True)
            fim = next((l for l in r.stdout.splitlines() if l.startswith('fim')), r.stdout + r.stderr)
            tela = np.fromfile(rgb, dtype=np.uint8).reshape(128, 160, 3).astype(np.int32) if not r.returncode else None
            erro = np.abs(tela[y0:y0 + alt] - ref).mean() if tela is not None else 255.0
            ok = 'modo=%s imagens=1' % modo in fim and erro < limite
            print('%-9s %-34s erro %5.1f (< %d)  %s  %s' % (nome, como, erro, limite, fim, 'ok' if ok else 'FALHOU'))
            if not ok:
                falhas.append('%s %s' % (nome, como))
            if png and tela is not None:
                os.makedirs(png, exist_ok=True)
                fundo = np.pad(ref, ((y0, 128 - y0 - alt), (0, 0), (0, 0)))
                Image.fromarray(np.concatenate([tela, fundo], axis=1).astype(np.uint8)).resize(
                    (640, 256), Image.NEAREST).save(os.path.join(png, '%s-%s.png' % (nome, como.replace('+', '_'))))
    print('tudo certo' if not falhas else '%d FALHARAM: %s' % (len(falhas), ', '.join(falhas)))
    return not falhas


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
