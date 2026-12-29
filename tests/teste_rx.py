"""O laco do APRS RX (firmware/src/mensagem.c, aprs_rx_grava) inteiro no PC (v75).

Compila o mensagem.c com o tests/teste_rx.h (TESTE_RX: o modem do BK4819, a flash, as teclas e a tela
imitados, como estao mapeados) e roda o laco com transmissoes montadas aqui, conferindo:
  1. dois quadros na mesma transmissao, separados por uma flag so, entram os dois (da v71 a v73 o
     segundo se perdia);
  2. o preambulo parado em 2200 Hz (a outra polaridade) tambem sincroniza;
  3. a copia do mesmo quadro (o digipeater) nao entra de novo;
  4. a mensagem para mim com numero sai do laco com o ack armado, e o ack e ":ORIGEM   :ackNUMERO";
  5. o historico em anel guarda os ultimos 31 a 62, em ordem, e o da v74 ("HST2") e apagado;
  6. a tela, gastando 15 ms por faixa, nao faz a FIFO transbordar numa rajada;
  7. as teclas: o * apaga a luz e a tecla seguinte so a acende; a seta da a volta; segurada, repete;
     o EXIT segurado apaga o historico e o curto sai;
  10. a tela MESSAGES (v112): o # pede a caixa da mensagem, e segurado a do TO; a volta (gancho_teclas)
     e a caixa (aprs_caixa_abre e o set do TO).
Uso: python -I tests/teste_rx.py   (precisa do zig: pip install ziglang)
"""
import os
import random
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


_temporaria = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
pasta = _temporaria.name
exe = os.path.join(pasta, 'teste_rx.exe')
r = subprocess.run([sys.executable, '-m', 'ziglang', 'cc', '-O1', '-UNDEBUG', '-Wall', '-Wextra', '-DTESTE_RX',
                    '-I', os.path.join(RAIZ, 'tests'), '-o', exe, os.path.join(RAIZ, 'tests', 'teste_rx.c')],
                   capture_output=True, text=True)
if r.returncode or 'warning' in r.stderr:
    sys.exit('nao compilou limpo:\n' + r.stderr)


# ---------- os quadros (AX.25 UI, como um TNC os manda) ----------
def crc_x25(dados):
    c = 0xFFFF
    for b in dados:
        c ^= b
        for _ in range(8):
            c = (c >> 1) ^ 0x8408 if c & 1 else c >> 1
    return c ^ 0xFFFF


def endereco(ind, comando=False, ultimo=False):
    nome, _, ssid = ind.upper().partition('-')
    return (bytes(ord(c) << 1 for c in nome[:6].ljust(6)) +
            bytes([0x60 | (int(ssid or 0) & 15) << 1 | (0x80 if comando else 0) | (1 if ultimo else 0)]))


def quadro(origem, info, digis=('WIDE1-1',)):
    q = endereco('APRS', comando=True) + endereco(origem, ultimo=not digis)
    for i, d in enumerate(digis):
        q += endereco(d, ultimo=i == len(digis) - 1)
    q += b'\x03\xf0' + info.encode('latin-1')
    c = crc_x25(q)
    return q + bytes([c & 0xFF, c >> 8])


def transmissao(quadros, parado_na_marca=True, preambulo=40, entre=1):
    """Os bits de linha de uma transmissao: o preambulo de flags, os quadros separados por `entre` flags
    e duas de fecho. A linha (1 = marca, 1200 Hz) troca a cada bit 0 (NRZI); parado_na_marca escolhe a
    polaridade das flags (o "tipo B", que o FE FE pega; senao o "tipo A")."""
    bits = []

    def flags(n):
        for _ in range(n):
            bits.extend((0x7E >> k) & 1 for k in range(8))

    flags(preambulo)
    for i, q in enumerate(quadros):
        uns = 0
        for v in q:
            for k in range(8):
                b = (v >> k) & 1
                bits.append(b)
                uns = uns + 1 if b else 0
                if uns == 5:
                    bits.append(0)
                    uns = 0
        flags(entre if i < len(quadros) - 1 else 2)
    linha, nivel = [], 0 if parado_na_marca else 1
    for b in bits:
        if not b:
            nivel ^= 1
        linha.append(nivel)
    return linha


def ar_com(*partes, ruido=True):
    """Monta o ar: (segundo em que comeca, bits de linha) por transmissao, ruido no resto (no ruido o
    modem as vezes sincroniza por acaso e captura 13,6 s, como no radio; sem ruido, a linha parada)."""
    rnd = random.Random(75)
    ar = []
    for comeco, linha in sorted(partes, key=lambda p: p[0]):
        alvo = int(comeco * 1200)
        while len(ar) < alvo:
            ar.append(rnd.getrandbits(1) if ruido else 1)
        ar.extend(linha)
    return ar


TECLA = {'OK': 2, 'CIMA': 3, 'BAIXO': 4, 'EXIT': 5, 'ESTRELA': 9, 'ZERO': 13, 'CERQUILHA': 17}


def roda(ar, teclas, meu='PY2ABC', ssid=7, faixa_us=15000, flash_antes=None, nome='ar', tela=0, injeta=0):
    arq = os.path.join(pasta, nome + '.txt')
    open(arq, 'w').write(''.join(map(str, ar)))
    rot = ','.join(f'{int(de * 1000)}:{int(ate * 1000)}:{TECLA[t]}' for de, ate, t in teclas) or '-'
    antes = '-'
    if flash_antes is not None:
        antes = os.path.join(pasta, nome + '.antes')
        open(antes, 'wb').write(flash_antes)
    depois = os.path.join(pasta, nome + '.depois')
    s = subprocess.run([exe, arq, rot, meu, str(ssid), str(faixa_us), antes, depois, str(tela), str(injeta)],
                       capture_output=True, text=True, timeout=120)
    if s.returncode:
        sys.exit(f'o laco falhou ({s.returncode}):\n{s.stdout}\n{s.stderr}')
    saida = {'R': [], 'A': None}
    for l in s.stdout.splitlines():
        if l.startswith('R '):
            saida['R'].append(l[2:])
        elif l.startswith('H '):
            saida['H'] = int(l[2:])
        elif l.startswith('E '):
            saida['E'] = tuple(int(x) for x in l[2:].split())
        elif l.startswith('A '):
            saida['A'] = bytes.fromhex(l[2:])
        elif l.startswith('F '):
            saida.setdefault('F', []).append(tuple(int(x, 16) for x in l[2:].split()))
        elif l.startswith('G '):
            g = l[2:].split()
            saida['G'] = (tuple(int(x, 16) for x in g[:6]), int(g[6]))
        elif l.startswith('M'):
            saida['M'] = [int(x, 16) for x in l[1:].split()]
        elif l.startswith('V '):
            saida['V'] = tuple(int(x) for x in l[2:].split())
        elif l.startswith('T '):
            saida['T'] = tuple(int(x) for x in l[2:].split())
        elif l.startswith('C '):
            c = [int(x) for x in l[2:].split()]
            saida['C'] = dict(zip(('marca', 'espaco', 'bad', 'fix', 'transbordou', 'faixas', 'ms', 'luz', 'pos',
                                   'vazias'), c))
            if saida['C']['vazias']:           # v128: o laco nunca le a FIFO vazia (lixo no hdlc_bit)
                confere(f'{nome}: nenhuma leitura da FIFO vazia', saida['C']['vazias'], 0)
    saida['flash'] = open(depois, 'rb').read()
    return saida


SAI = (0.0, 0.0, 'OK')                         # (o OK que abriu a tela, ja solto)


def sai_em(t):
    return [(t, t + 0.1, 'EXIT')]


# 1 e 6. dois quadros colados (uma flag entre eles), com a tela gastando 15 ms por faixa
a1 = quadro('PU2XYZ-9', '!2300.00S/04600.00W>primeiro')
a2 = quadro('PU2XYZ-9', '>segundo, colado ao primeiro')
s = roda(ar_com((1.0, transmissao([a1, a2], entre=1))), sai_em(4.0), nome='colados')
confere('1. dois quadros com uma flag entre eles: entram os dois',
        s['R'], ['0 PU2XYZ-9: 23 00.00S 046 00.00W CAR primeiro', '0 PU2XYZ-9: >segundo, colado ao primeiro'])
confere('6. a FIFO nao transborda com a tela gastando 15 ms por faixa', s['C']['transbordou'], 0)

# 2. as duas polaridades do preambulo, cada uma sozinha (dentro dos 13,6 s de captura de um sync, o quadro
# seguinte entra sem sync nenhum, de qualquer polaridade)
for parado, nome, chave in ((True, 'marca', 'marca'), (False, 'espaco', 'espaco')):
    s = roda(ar_com((1.0, transmissao([quadro('PU2AAA-1', '>parado na ' + nome)], parado_na_marca=parado)),
                    ruido=False), sai_em(4.0), nome='polaridade_' + nome)
    confere(f'2. o preambulo parado na {nome} sincroniza e entra', (s['R'], s['C'][chave] >= 1),
            (['0 PU2AAA-1: >parado na ' + nome], True))
s = roda(ar_com((1.0, transmissao([quadro('PU2AAA-1', '>um')], parado_na_marca=True)),
                (3.0, transmissao([quadro('PU2BBB-2', '>outro')], parado_na_marca=False))), sai_em(6.0),
         nome='polaridades')
confere('2. dentro da captura, a outra polaridade entra pelos mesmos bits', s['R'],
        ['0 PU2AAA-1: >um', '0 PU2BBB-2: >outro'])

# 3. o mesmo quadro de novo 1 s depois (o digipeater): uma vez so; 40 s depois, entra de novo
c1 = quadro('PU2CCC-3', '>uma vez so')
s = roda(ar_com((1.0, transmissao([c1])), (2.5, transmissao([c1])), (45.0, transmissao([c1]))), sai_em(48.0),
         nome='copias')
confere('3. a copia em 30 s nao entra; depois de 30 s, entra', s['R'], ['0 PU2CCC-3: >uma vez so'] * 2)

# 4. a mensagem para mim com numero: o laco sai com o ack armado
m1 = quadro('PU2XYZ-9', ':PY2ABC-7 :Oi, tudo bem?{12')
s = roda(ar_com((1.0, transmissao([m1]))), sai_em(9.0), nome='ack')
confere('4. a mensagem para mim entra em ambar', s['R'], ['1 PU2XYZ-9> Oi, tudo bem?'])
confere('4. o laco saiu antes do EXIT, com o ack armado e a volta pedida (v112)',
        (s['E'][0], s['C']['ms'] < 8000, s['T']), (ord('K'), True, (8, 0, 0, 0)))
info = s['A'][s['A'].index(b'\x03\xf0') + 2:-2] if s['A'] else b''   # sem o FCS
confere('4. o ack: ":PU2XYZ-9 :ack12", do meu indicativo', (info, s['A'][7:14] if s['A'] else b''),
        (b':PU2XYZ-9 :ack12', endereco('PY2ABC-7', ultimo=False)[:6] + bytes([s['A'][13]]) if s['A'] else b''))
m2 = quadro('PU2XYZ-9', ':PY5ZZZ   :para outro{3')
s = roda(ar_com((1.0, transmissao([m2]))), sai_em(4.0), nome='sem_ack')
confere('4. a mensagem para outro nao arma ack', s['E'][0], 0)

# 5. o anel: 70 quadros, em rajadas de 5; ficam os ultimos, em ordem
partes = [(1.0 + 3 * k, transmissao([quadro('PU2D-1', f'>n{5 * k + j:03d}') for j in range(5)])) for k in range(14)]
s = roda(ar_com(*partes), sai_em(1.0 + 3 * 14 + 2), nome='anel')
ultimos = [int(t[-3:]) for t in s['R']]
confere('5. depois de 70, o historico tem de 31 a 62, os ultimos e em ordem',
        (31 <= s['H'] <= 62, ultimos == list(range(70 - s['H'], 70))), (True, True))
confere('5. a rajada que caiu na troca de setor nao transbordou', s['C']['transbordou'], 0)

# 5. um setor do historico com outra coisa
outro = bytearray(b'\xff' * 0x10000)
outro[0x7000:0x7004] = b'XYZW'                   # o 0xD7000 com outra coisa: nada e gravado
s = roda(ar_com((1.0, transmissao([quadro('PU2EEE-5', '>novo')]))), sai_em(3.0), flash_antes=bytes(outro),
         nome='alheio')
confere('5. com o 0xD7000 ocupado por outra coisa, nada e gravado nele nem no 0xD6000',
        (s['H'], s['flash'][0x7000:0x7004], s['flash'][0x6000:0x6004]), (-1, b'XYZW', b'\xff' * 4))

# 5. no Morse (v147) a faixa e livre: o resto de um diagnostico antigo sai, e o historico recomeca
outro = bytearray(b'\xff' * 0x10000)
outro[0x8000:0x8004] = outro[0x9000:0x9004] = b'RAW1'
s = roda(ar_com(), sai_em(1.0), flash_antes=bytes(outro), nome='alheio_morse', tela=16)
confere('5. no Morse, o setor com outra coisa e apagado e recebe o cabecalho',
        (s['flash'][0x8000:0x8004], s['flash'][0x9000:0x9004]), (b'HST3', b'\xff' * 4))

# 5. entre partidas (v138): a hora e o ms desde a partida, entao o mesmo pacote 2 s depois da hora gravada, em outra
# partida, parece a copia de 2 s atras; ele entra, uma vez, e dentro da mesma partida a copia nao entra
igual = transmissao([quadro('PU2FFF-5', '>igual')])
s = roda(ar_com((1.0, igual), (3.0, igual)), sai_em(5.0), nome='partida1')
confere('5. a copia dentro da mesma partida nao entra', s['H'], 1)
s = roda(ar_com((3.0, igual), (5.0, igual)), sai_em(7.0), flash_antes=s['flash'], nome='partida2')
confere('5. o mesmo pacote em outra partida entra, uma vez', (s['H'], s['R'].count(s['R'][0])), (2, 2))

# 7. as teclas, com 5 quadros no historico
partes = [(1.0, transmissao([quadro('PU2F-1', f'>t{j}') for j in range(5)]))]
s = roda(ar_com(*partes), [(3.0, 3.1, 'ESTRELA'), (4.0, 4.1, 'EXIT')] + sai_em(7.0), nome='estrela')
confere('7. o * apaga a luz; a tecla seguinte (o EXIT) so a acende, e o laco segue ate o EXIT de 7 s',
        (s['C']['luz'], s['C']['ms'] >= 7000), (1, True))
s = roda(ar_com(*partes), [(3.0, 3.1, 'OK'), (4.0, 4.1, 'EXIT')] + sai_em(7.0), nome='aberta')
confere('7. com a mensagem aberta, o EXIT curto a fecha, e o seguinte sai', s['C']['ms'] >= 7000, True)
s = roda(ar_com(*partes), [(3.0, 3.1, 'CIMA')] + sai_em(5.0), nome='volta')
confere('7. a seta para cima no mais novo vai ao mais velho', s['C']['pos'], 5)
s = roda(ar_com(*partes), [(3.0, 5.0, 'BAIXO')] + sai_em(6.0), nome='repete')
confere('7. a seta segurada 2 s repete (mais de uma volta em 5)', s['C']['pos'] != 2, True)
s = roda(ar_com(*partes), [(3.0, 3.8, 'EXIT')] + sai_em(5.0), nome='limpa')
confere('7. o EXIT segurado apaga o historico e o laco segue', (s['H'], s['C']['ms'] >= 5000), (0, True))

# 8. o modem: o 0x58 montado campo a campo, pelos comentarios do driver do BK4819 do UV-K5 (o modo de RX 7
# = FFSK 1200/1800, a banda 1, os bits 7:6 em 3), com o ganho do MODEM GAIN (HIGH de fabrica, a RAM zerada); a
# saida desliga o modem. O # (v103: nao troca mais o ganho) sai da tela, e desde a v112 pede a caixa.
def reg58(rx, banda, b76, ganho):
    return 1 << 13 | rx << 10 | ganho << 8 | b76 << 6 | banda << 1 | 1


s = roda(ar_com(), sai_em(2.0), nome='ganho')
confere('8. a entrada poe o ganho do MODEM GAIN, e a saida desliga o modem', s['M'], [reg58(7, 1, 3, 3), 0])
s = roda(ar_com(), [(1.0, 1.1, 'CERQUILHA')], nome='cerquilha')
confere('8. o # sai da tela', (s['M'], s['C']['ms'] < 1500), ([reg58(7, 1, 3, 3), 0], True))

# 9. o FILTER (v102; sempre ligado desde a v103): a entrada poe o filtro largo do espectro (0x43 = 0x49A8),
# FM sem scramble nem compressor (0x31), o expansor e a porta desligados (0x28 = 0x0A00) e os filtros de
# audio do RX de fabrica com o cancelamento de corrente continua (0x2B = 0x4000) e (v111) o EQ do RX com os
# graves em -3 dB (0x54 = 0x935A) e os agudos em +4 dB (0x75 = 0xCC35); a saida devolve o canal e os menus,
# o EQ inclusive. Cada foto e o que estava no comeco da tecla.
s = roda(ar_com(), [(1.0, 1.1, 'CIMA')] + sai_em(2.0), nome='filtro')
antes = (0x3028, 0x000A, 0x2A40, 0x0100, 0x91C1, 0xF50B)
ligado = (0x49A8, 0x0000, 0x0A00, 0x4000, 0x935A, 0xCC35)
confere('9. a entrada liga o FILTER, e a saida devolve o canal e os menus',
        (s['F'], s['G']), ([ligado, ligado], (antes, 1)))
confere('9. o SAVE fica desligado na tela e volta ao do menu na saida (v111)', s['V'], (0, 3))
# 9b. a tecla 0 (v111) desliga o FILTER, deixando o canal e os menus como a saida deixa, e liga de novo
s = roda(ar_com(), [(1.0, 1.1, 'ZERO'), (1.5, 1.6, 'CIMA'), (2.0, 2.1, 'ZERO'), (2.5, 2.6, 'CIMA')] + sai_em(3.0),
         nome='filtro0')
confere('9b. o 0 desliga o FILTER e o 0 seguinte o liga de novo; a saida devolve o canal',
        (s['F'], s['G']), ([ligado, antes, antes, ligado, ligado], (antes, 2)))   # os menus no 0 e na saida

# 10. a tela MESSAGES (v112). O # curto (solto antes de 0,6 s) pede a caixa da mensagem (b[0x14BF2] = 1); o
# segurado, a do TO (2), aos 0,6 s e ainda apertado (v114), e sai sem esperar soltar, com a tecla presa
# (b[0x14BF1] = 5) para a fabrica nao o ver; o FILTER desligado pela tecla 0 vai no bit 2.
s = roda(ar_com(), [(1.0, 1.1, 'CERQUILHA')], nome='caixa_msg')
confere('10. o # curto pede a caixa da mensagem', s['T'], (1, 0, 0, 0))
s = roda(ar_com(), [(1.0, 2.0, 'CERQUILHA')], nome='caixa_to')
confere('10. o # segurado pede a do TO aos 0,6 s, ainda apertado, e fica preso',
        (s['T'], 1550 <= s['C']['ms'] < 1800), ((2, 0, 0, 5), True))
s = roda(ar_com(), [(1.0, 1.1, 'ZERO'), (1.5, 1.6, 'CERQUILHA')], nome='caixa_filtro')
confere('10. com o FILTER desligado, a caixa leva o bit dele', s['T'], (5, 0, 0, 0))
s = roda(ar_com(), sai_em(2.0), nome='saida_normal')
confere('10. o EXIT nao pede nada', s['T'], (0, 0, 0, 0))
# de volta (o b[0x14BF2] com a volta e o FILTER desligado; o b[0x14BEF] com o bipe calado, que estava em 1, e 5
# leituras): o FILTER continua desligado na entrada, o bipe volta e o estado zera
s = roda(ar_com(), [(1.0, 1.1, 'CIMA')] + sai_em(2.0), nome='de_volta', tela=4 | 8, injeta=0x80 | 5)
confere('10. de volta, o FILTER como estava (desligado), o bipe de volta e o estado zerado',
        (s['F'], s['T']), ([antes, antes], (0, 0, 1, 0)))


def roda_modo(modo):
    r = subprocess.run([exe, modo], capture_output=True, text=True, errors='replace', timeout=60)
    if r.returncode:
        sys.exit(f'o teste {modo} falhou ({r.returncode}):\n{r.stdout}\n{r.stderr}')
    return [l.split(' ') for l in r.stdout.splitlines()]

confere('CW keeps FM deviation and TX audio off and drops the PA before the tail',
        roda_modo('cw'), [['CW', 'RF', 'gate', 'verified']])
confere('CW accepts another dit during QSK delay without restarting TX',
        roda_modo('cw-rekey'), [['CW', 'RF', 'gate', 'verified']])


# a volta: espera o envio; um ciclo parado (v114) e um OK por ciclo, apertado 5 leituras e solto 11; na pasta
# poe o MESSAGES (o item 2, valor 2, tipo 0); uma tecla de verdade desiste e devolve o bipe; a caixa fechada
# pelo EXIT vira volta e sintoniza de novo, e a volta espera a sintonia (o estado 2 ou mais); presa, desiste
# depois de 7 ciclos; a tecla presa (v115) devolve "nenhuma" ate 5 leituras seguidas sem tecla, e a leitura
# falsa 0 da fabrica no meio nao a solta
v = roda_modo('volta')
ciclo = [2] * 5 + [255] * 11
k = [list(map(int, l[1:])) for l in v if l[0] == 'K']
rr = [tuple(map(int, l[1:])) for l in v if l[0] == 'R']
presa = [255] * 16 + [2 if (c & 15) < 5 else 255 for c in range(16, 112)] + [255]
confere('10. a volta: espera o envio, um ciclo parado, um OK por ciclo, o MESSAGES na pasta, a tecla desiste',
        (k[:6], rr[:6]),
        ([[255] * 3, [255] * 16, ciclo, [2], [4], [255]],
         [(8, 0, 1, 0, 0, 0, 4, 0), (8, 144, 0, 0, 0, 0, 4, 0), (8, 160, 0, 0, 0, 0, 4, 0), (8, 161, 0, 2, 2, 0, 4, 0),
          (0, 0, 1, 2, 2, 0, 4, 0), (12, 0, 1, 2, 2, 0, 0, 0)]))
confere('10. a volta presa desiste depois de 7 ciclos, com o bipe de volta', (k[6], rr[6]),
        (presa, (0, 0, 1, 0, 2, 0, 2, 0)))        # v210: nos grupos, o cursor vai a pasta da tela
confere('10. a tecla presa: nada passa ate 5 leituras soltas seguidas, nem a leitura falsa 0',
        (k[7:13], [r[7] for r in rr[7:13]]),
        ([[255] * 3, [255], [255] * 4, [255], [255] * 5, [17]], [5, 5, 1, 5, 0, 0]))

# a caixa: abre no TO (item 5, tipo 7), a da mensagem com a ultima (v149) ate 37 e a do TO com o gravado ate 9; o OK da
# mensagem a grava com o numero seguinte e arma o envio ('A'), vazia nao arma; o TO em branco se grava; fora da
# caixa, o TO da pasta como sempre (maiusculas); sem indicativo, o # pede o CALLSIGN (o item 0) e so depois a
# caixa, e nada vai ao ar sem ele (v138)
c = [' '.join(l) for l in roda_modo('caixa')]
confere('10. a caixa e o set do TO', c,
        ['B 0 0 0 0 0 ', 'B 1 5 7 0 37 ', 'D 12 65 8 6 8 PU2XYZ-9|Ola 73', 'B 1 5 7 6 37 Ola 73', 'D 8 0 8 0 9 PU2XYZ-9|',
         'B 1 5 7 8 9 PU2XYZ-9', 'D 8 0 0 0 10 |', 'D 0 0 5 0 11 PY5ZZ|',
         'B 1 0 7 0 6 ', 'B 1 0 7 0 6 ', 'I 1 PY2ABC', 'B 1 5 7 0 37 ', 'D 8 0 5 3 12 PY5ZZ|Ola'])

# 12. as listas de canais (v140): so os salvos ou so os livres, o mais perto ao abrir, as setas dando a volta; o SAVE e
# o CH NAME so gravam no OK do editor, com "CH 101" em branco; o DELETE pergunta, e em VFO o CH NAME nao mostra canal
c = [' '.join(l) for l in roda_modo('canais')]
for k, (nome, esperado) in enumerate((
        ('abre no mais perto', 'L [006 - BF888-06] [103 - PIGAO 3] [104 - 144.62500] 102 4'),
        ('a seta anda na lista', 'L [103 - PIGAO 3] [104 - 144.62500] [002 - BF888-02] 103 4'),
        ('e da a volta', 'L [104 - 144.62500] [002 - BF888-02] [006 - BF888-06] 1 4'),
        ('a seta de volta', 'L [103 - PIGAO 3] [104 - 144.62500] [002 - BF888-02] 103 4'),
        ('o numero digitado vale pelo mais perto', 'L [002 - BF888-02] [006 - BF888-06] [103 - PIGAO 3] 50 4'),
        ('o SAVE so nos livres', 'L [100] [101] [102] 100 4'),
        ('a seta pula os ocupados', 'L [102] [105] [106] 104 4'),
        ('no GMRS, os 30 primeiros fora', 'L [960] [031] [032] 0 4'),
        ('o SAVE abre o editor, com o canal no titulo', 'L [100] [101] [102] 100 4'),
        ('', 'A 1 7 CH 101'),
        ('o EXIT do editor volta a lista', 'C 1 4'),
        ('sem gravar', 'S SAVE 0'),
        ('o OK em branco grava CH 101', 'N CH 101'),
        ('', 'F 0 4'),
        ('com nome', 'N TESTE'),
        ('so espacos valem como em branco', 'N CH 106'),
        ('o CH NAME em VFO nao mostra canal', 'V 960 ---'),
        ('o CH NAME abre no canal', 'L [101 - CH 101] [103 - PIGAO 3] [104 - 144.62500] 102 4'),
        ('com o nome no editor', 'E PIGAO 3 CH 103'),
        ('o nome novo', 'N NOVO'),
        ('o cru do canal fica', 'R 25'),
        ('o EXIT do CH NAME volta a lista', 'X 1'),
        ('sem mexer no nome', 'N NOVO'),
        ('em branco, CH 103', 'N CH 103'),
        ('o DELETE abre no canal', 'L [101 - CH 101] [103 - CH 103] [104 - 144.62500] 102 4'),
        ('e pergunta, sem apagar', 'P 8 1'),
        ('o EXIT da pergunta volta a lista', 'Q 1 4'),
        ('o OK apaga e segue no mais perto', 'D 103 4 0'),
        ('com um canal so, so ele', 'L [] [008 - UM] [] 7 4'),
        ('o ultimo deixa o aviso', 'Z 8 961'),
        ('a memoria cheia', 'M 962'),
        ('ACTIVE: na pasta, sem ligado', 'W 0 [ALL CHANNELS]'),
        ('ACTIVE: abre no primeiro', 'L [16 - BANK 16] [01 - BANK 01] [02 - BANK 02] 0 4'),
        ('ACTIVE: o OK liga na hora, e o ligado vem marcado', 'L [16 - BANK 16] [01 - BANK 01\x01] [02 - BANK 02] 0 4'),
        ('ACTIVE: na pasta, quantos', 'W [1 ON]'),
        ('', 'L [16 - BANK 16] [01 - BANK 01\x01] [02 - BANK 02] 0 4'),
        ('ACTIVE: banco sem canal nao liga', 'B 8 977 1'),
        ('ACTIVE: o aviso volta ao banco', 'C 1 4 1'),
        ('ACTIVE: o numero digitado', 'L [15 - BANK 15] [16 - BANK 16] [01 - BANK 01\x01] 50 4'),
        ('CHANNELS: a escolha do banco, sem marca', 'L [16 - BANK 16] [01 - BANK 01] [02 - BANK 02] 0 4'),
        ('CHANNELS: abre o banco, no canal mais perto', 'T BANK 01 102 1'),
        ('CHANNELS: os salvos, com o do banco marcado', 'L [] [103 - PIGAO 3\x01] [002 - BF888-02] 102 4'),
        ('CHANNELS: o OK tira', 'L [] [103 - PIGAO 3] [002 - BF888-02] 102 4'),
        ('CHANNELS: o OK poe', 'L [] [002 - BF888-02\x01] [103 - PIGAO 3] 1 4'),
        ('CHANNELS: o EXIT volta aos bancos, nele', 'C 1 4 0 CHANNELS'),
        ('CHANNELS: e o seguinte fica para o de fabrica', 'Y 0 0'),
        ('NAME: abre no primeiro', 'L [16 - BANK 16] [01 - BANK 01] [02 - BANK 02] 0 4'),
        ('NAME: sem nome, vazio, e o titulo diz qual', 'A 1 0 BANK 01'),
        ('NAME: o EXIT volta a lista', 'C 1 4 NAME'),
        ('NAME: o OK fecha', 'F 0 4'),
        ('NAME: o nome na lista', 'L [16 - BANK 16] [01 - REPETIDORAS] [02 - BANK 02] 0 4'),
        ('NAME: com nome, abre nele', 'E REPETIDORAS BANK 01'),
        ('NAME: em branco, o de fabrica', 'L [16 - BANK 16] [01 - BANK 01] [02 - BANK 02] 0 4'),
        ('sem canal salvo, o CHANNELS avisa', 'H 961'),
        ('e o ACTIVE abre', 'H 0'),
        ('so no VFO: em canal, o aviso', 'H 963'),
        ('so no VFO: no VFO abre', 'H 0'),
        ('so no canal: no VFO, o aviso', 'H 960'),
        ('so no canal: em canal abre', 'H 0'))):
    if nome:
        confere(f'12. {nome}', c[k], esperado)
    else:
        confere(f'12. a linha {k}', c[k], esperado)

# 13. as memorias do radio nas mesmas listas (v174): o NAME, o DELETE e o SAVE do menu do radio com as rotinas do CH
# MEMORY, as 15 da banda no lugar dos canais (o SSB serve o LSB, o USB e o CW); os nomes no setor 0xC000, que fica
# inteiro fora dos 12 B trocados
c = [' '.join(l) for l in roda_modo('radio')]
for k, (nome, esperado) in enumerate((
        ('NAME: abre na memoria em uso, com o nome ou a frequencia', 'L [01 - NOTICIAS] [02 - 105.70] [05 - 99.90] 1 4'),
        ('NAME: a seta anda nas usadas e da a volta', 'L [02 - 105.70] [05 - 99.90] [01 - NOTICIAS] 4 4'),
        ('NAME: o editor vazio, com a memoria no titulo', 'E |FM 02'),
        ('NAME: o nome sem os espacos do fim', 'N MUSICA..........'),
        ('NAME: o nome na lista', 'L [01 - NOTICIAS] [02 - MUSICA] [05 - 99.90] 1 4'),
        ('NAME: so espacos apagam o nome', 'N ................'),
        ('o resto do setor dos nomes fica', 'X FABRICA OUTRO NOTICIAS'),
        ('DELETE: abre na memoria em uso', 'L [01 - NOTICIAS] [02 - MUSICA] [05 - 99.90] 1 4'),
        ('DELETE: pergunta, sem apagar', 'P 8 1'),
        ('DELETE: o EXIT da pergunta volta a lista', 'Q 1 4'),
        ('DELETE: o OK apaga e segue no mais perto', 'D 0 4 0'),
        ('DELETE: a frequencia zerada e o bloco gravado', 'M 0 1'),
        ('DELETE: e o nome apagado', 'N ................'),
        ('SAVE: so as livres, so o numero', 'L [15] [02] [03] 1 4'),
        ('SAVE: o editor, com a memoria no titulo', 'A 1 7 FM 02'),
        ('SAVE: o EXIT do editor volta a lista', 'C 1 4 SAVE'),
        ('SAVE: sem gravar', 'M 0 1'),
        ('SAVE: o OK grava a frequencia de agora e o bloco', 'M 10230 2'),
        ('SAVE: com o nome', 'N RADIO X.........'),
        ('SAVE: na lista do NAME', 'L [01 - NOTICIAS] [02 - RADIO X] [05 - 99.90] 1 4'),
        ('SAVE: sem nome, a memoria fica sem (nao CH)', 'N ................'),
        ('SAVE: e a lista mostra a frequencia', 'L [01 - NOTICIAS] [02 - RADIO X] [03 - 102.30] 1 4'),
        ('AM: as suas memorias, em kHz', 'L [] [03 - 1010] [] 2 4'),
        ('AM: o titulo do editor', 'E |AM 03'),
        ('AM: o nome no 0xC110', 'N CBN.............'),
        ('AM: o do FM nao muda', 'N ................'),
        ('SSB: sem memoria, o aviso', 'V 965'),
        ('SSB: o SAVE nas livres', 'L [15] [01] [02] 0 4'),
        ('SSB: a frequencia, a largura e o BFO', 'M 7100 4 -150 4'),
        ('SSB: o nome no 0xC210', 'N QSO 40M.........'),
        ('SSB: na lista do NAME', 'L [] [01 - QSO 40M] [] 0 4'),
        ('SSB: na do DELETE', 'L [] [01 - QSO 40M] [] 0 4'),
        ('SSB: apagar a ultima deixa o aviso', 'D 965 8'),
        ('SSB: os 5 B zerados', 'M 0 0 0 5'),
        ('SSB: e o nome', 'N ................'),
        ('o SAVE com as 15 usadas avisa', 'H 962'),
        ('e o setor dos nomes segue inteiro', 'X FABRICA OUTRO NOTICIAS'))):
    confere(f'13. {nome}', c[k] if k < len(c) else None, esperado)
confere('13. nenhuma linha a mais', len(c), 37)

print()
modelo = 'aviso so na palavra do limite' if os.environ.get('RX_BORDA') else 'aviso a cada palavra no limite'
print(f'[{modelo}] ' + ('tudo certo' if not falhas else f'{len(falhas)} FALHARAM: ' + ', '.join(falhas)))
if not os.environ.get('RX_BORDA'):         # v128: o outro modelo do aviso do chip, que nao se sabe qual e
    print('\n=== de novo, com o aviso so na palavra que leva a FIFO ao limite ===')
    falhou = subprocess.run([sys.executable, '-I', os.path.abspath(__file__)],
                            env=dict(os.environ, RX_BORDA='1')).returncode
    sys.exit(1 if falhas or falhou else 0)
sys.exit(1 if falhas else 0)
