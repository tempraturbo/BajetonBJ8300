"""A WATERFALL (firmware/src/medidores.c, cascata_grava, v208) no PC.

Compila o laco dela com a tela de verdade (tests/teste_cascata.c, na maquina da previa) e um BK4819 simulado, em que o
RSSI leva um tempo para subir depois da sintonia, e confere, com o acesso ao chip a 0,5 ms e a 1,36 ms (os dois tempos
medidos no radio):
  1. desenhada aos pedacos (o espectro durante a passada, a cascata no fim), a tela e igual a desenhada inteira;
  2. o espectro ja anda depois de 8 pontos, sem esperar a passada acabar;
  3. com o # nada se desenha, e a volta mostra o que se mediu enquanto estava parada;
  4. cada sinal cai no seu ponto com o seu nivel, dos dois lados da virada do 0x39 (que so se grava quando muda);
  5. o centro digitado recomeca a passada nele;
  6. na saida o 0x30 fica como estava, a memoria e solta e o passo se guarda;
  7. a conta da velocidade: 4 acessos ao chip por ponto, e a passada no tempo previsto;
  8. o PTT sai no mesmo ponto, com o 0x30, a memoria e o passo como na saida pelo EXIT (v213).
Os tempos sao do modelo: a tecla e o desenho nao contam. No radio so a gravacao do dono os confirma.
Uso: python -I tests/teste_cascata.py   (precisa do zig: pip install ziglang)
"""
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, 'firmware', 'previa'))
import tela_pc  # noqa: E402

falhas = []


def confere(nome, obtido, esperado):
    ok = obtido == esperado
    print(f'{nome}: {"ok" if ok else "FALHOU"}')
    if not ok:
        print(f'    obtido:   {obtido!r}\n    esperado: {esperado!r}')
        falhas.append(nome)


def main():
    pasta = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
    exe = os.path.join(pasta.name, 'teste_cascata.exe')
    tela_pc.prepara()                      # a fonte e os nomes do menu, em firmware/build
    subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-Wall', '-Wextra', '-Wno-unused-parameter',
                    '-Wno-pointer-to-int-cast', '-DPREVIA', '-DTESTE_PC', '-I', os.path.join(RAIZ, 'firmware', 'build'),
                    '-o', exe, os.path.join(RAIZ, 'tests', 'teste_cascata.c'),
                    os.path.join(RAIZ, 'firmware', 'src', 'medidores.c')], check=True)
    for acesso, teto in ((500, 550), (1360, 750)):
        r = subprocess.run([exe, str(acesso), '1500'], capture_output=True, text=True, check=True)
        c = dict(linha.split() for linha in r.stdout.splitlines())
        n = {k: int(v) for k, v in c.items() if k != 'r30'}
        q = f' [{acesso / 1000:.2f} ms por acesso]'
        confere('1. aos pedacos, igual a tela inteira (4 passadas e a volta do HOLD)' + q, n['iguais'], 5)
        confere('2. depois de 8 pontos, o primeiro pedaco do espectro (4 faixas da entrada + 1)' + q, n['vivo'], 5)
        confere('3. parada, nada vai a tela' + q, n['parada'], 1)
        confere('4. -50 dBm em 145,250, -84 em 145,750 e o chiado no centro' + q,
                (n['sinal1'], n['sinal2'], n['centro']), (110, 76, 36))
        confere('5. o centro digitado: o 145,750 no meio, e a tela igual' + q, (n['novo'], n['novo_igual']), (76, 1))
        confere('6. o 0x30, a memoria e o passo' + q, (c['r30'], n['livre'], n['guardou'], n['bloco']),
                ('bff1', 1, 3, 80 + 29 * 80))
        confere('7. ate 4 acessos por ponto, com as releituras dos 2 sinais' + q, n['acessos'] <= 4 * 80 + 10, True)
        ms = n['passada_us'] // 1000
        confere(f'7b. a passada em {ms} ms (ate {teto}), a tela cheia em {29 * ms / 1000:.0f} s' + q, ms <= teto, True)
        r = subprocess.run([exe, str(acesso), '1500', '100'], capture_output=True, text=True, check=True)
        c = dict(linha.split() for linha in r.stdout.splitlines())
        confere('8. o PTT sai no mesmo ponto' + q, (c['pontos'], c['r30'], c['livre'], c['guardou']), ('100', 'bff1', '1', '3'))
    print('tudo certo' if not falhas else '%d FALHARAM: %s' % (len(falhas), ', '.join(falhas)))
    return not falhas


if __name__ == '__main__':
    sys.exit(0 if main() else 1)
