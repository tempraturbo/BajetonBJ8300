"""O carregador de atualizacao do radio (o uart_update.bin, decompilado: docs/engenharia-reversa.md, secao 50),
imitado para conferir antes de gravar o que ele regravaria de uma imagem por cima de outra.

Uso: python -I carregador.py <antigo.anc> <novo.anc> [imagem]

A regra, lida no 0x0000C136 do carregador: ele anda a corrente de arquivos da area do app a partir do app_dir, com o
cabecalho que esta no radio e o da imagem nova na mesma posicao, avancando pelo tamanho do novo e parando depois do
antigo que tem a marca de fim (bytes 14-15). Cabecalhos iguais: nada. Tamanhos diferentes: regrava da unidade de
apagamento do arquivo ate o fim da imagem nova, e para. Mesmo tamanho, diretorio (attr & 0xF == 3): regrava as
entradas de dentro que mudaram (menos o VM e as de attr & 0x11) e a unidade do cabecalho do diretorio, mas nao os
cabecalhos dessas entradas que caem fora dela. Mesmo tamanho, arquivo: CRC do cabecalho diferente regrava o arquivo
inteiro. Se algo mudou, regrava ainda a ultima unidade da imagem nova e a primeira do app_dir.
Regravar e apagar e escrever os bytes da imagem nova; o resto da flash fica como estava.

O modelo acertou a atualizacao real V4.4T -> V4.5T, e o diagnostico de 01/12 o confirmou no radio.
"""
import functools
import struct
import sys

import jlfw


@functools.lru_cache(maxsize=None)
def _abre(caminho):
    data = jlfw.kdh_scramble(open(caminho, 'rb').read())
    _, entradas = jlfw.ufw_entries(data)
    fe = next(e for e in entradas if e['type'] == 0)
    return data, entradas, jlfw.find_chipkey(data[fe['offset']:fe['offset'] + fe['size']])


def imagem(caminho, nome='flash.bin'):
    """(bytes da imagem `nome` do .anc, chave do chip)."""
    data, entradas, chave = _abre(caminho)
    e = next(x for x in entradas if x['name'] == nome)
    return bytes(data[e['offset']:e['offset'] + e['size']]), chave


def _cabecalho(img, chave, base, pos):
    raw = jlfw.sfc(img[base + pos:base + pos + 32], chave, pos)
    return raw, jlfw.jlfs_entry(raw), struct.unpack_from('<H', raw, 14)[0]


def _entradas(img, chave, base, pos, diretorio):
    """As entradas de dentro de um diretorio: no app_area_head, a lista do app_dir (app.bin, VM...), com os dados em
    app_dir + offset; no tone, os arquivos dele, com os dados em tone + offset."""
    saida, k = [], 1
    while True:
        p = pos + 0x20 * k
        raw = jlfw.sfc(img[base + p:base + p + 32], chave, p)
        e = jlfw.jlfs_entry(raw)
        if not e['ok']:
            return saida
        inicio = e['offset'] if diretorio == 'app_area_head' else pos + e['offset']
        saida.append((raw, dict(e, inicio=inicio)))
        k += 1


def regioes(velha, nova, chave):
    """As faixas [inicio, fim) da imagem que o carregador apaga e regrava, e o registro do que ele viu."""
    _, base, _ = jlfw.app_dir(nova, chave)
    unidade = 0x1000 if jlfw.enc(nova[:32], 0xFFFF)[0xD] == 0x10 else 0x100
    abaixo = lambda a: a - a % unidade
    acima = lambda a: -(-a // unidade) * unidade
    faixas, mudou, pos, registro = [], False, 0, []
    while True:
        raw_v, v, fim_v = _cabecalho(velha, chave, base, pos)
        raw_n, n, _ = _cabecalho(nova, chave, base, pos)
        if not v['ok']:
            registro.append(f'{pos:#x}: cabecalho antigo invalido, fim')
            break
        if not n['ok']:
            raise SystemExit(f'{pos:#x}: cabecalho novo invalido, o carregador desiste')
        if raw_v != raw_n:
            mudou = True
            inicio = base + pos
            if v['size'] != n['size']:
                faixas.append((abaixo(inicio), len(nova)))
                registro.append(f"{pos:#x}: {v['name']} ({v['size']:#x}) -> {n['name']} ({n['size']:#x}), tamanho "
                                f"diferente: regrava de {abaixo(inicio):#x} ate o fim")
                break
            if v['attr'] & 0xF == 3:
                faixas.append((abaixo(inicio), abaixo(inicio) + unidade))    # a unidade do cabecalho (0x0000C3B2)
                for (a_raw, _), (b_raw, b) in zip(_entradas(velha, chave, base, pos, v['name']),
                                                  _entradas(nova, chave, base, pos, n['name'])):
                    if a_raw != b_raw and not b['attr'] & 0x11 and b['name'] != 'VM':
                        i = base + b['inicio']
                        faixas.append((abaixo(i), acima(i + b['size'])))
                        registro.append(f"{pos:#x}/{b['name']}: mudou")
            elif raw_v[:2] != raw_n[:2]:
                faixas.append((abaixo(inicio), acima(inicio + n['size'])))
                registro.append(f"{pos:#x}: {n['name']} mudou")
        if fim_v:
            break
        pos += n['size']
    if mudou:
        faixas += [(len(nova) - unidade, len(nova)), (base, base + unidade)]
    return faixas, registro


def grava(velha, nova, chave):
    """A flash depois da gravacao: a imagem velha (e, depois dela, o que houver: marcado como desconhecido) com as faixas
    regravadas da nova. Devolve (faixas, registro, [posicoes da imagem nova que ficariam diferentes])."""
    faixas, registro = regioes(velha, nova, chave)
    flash = bytearray(velha[:len(nova)]) + bytearray(max(0, len(nova) - len(velha)))
    conhecido = bytearray(b'\1' * min(len(velha), len(nova))) + bytearray(max(0, len(nova) - len(velha)))
    for a, b in faixas:
        flash[a:b] = nova[a:b]
        conhecido[a:b] = b'\1' * (b - a)
    diferentes = [i for i in range(len(nova)) if not conhecido[i] or flash[i] != nova[i]]
    return faixas, registro, diferentes


def main():
    velha, chave = imagem(sys.argv[1], sys.argv[3] if len(sys.argv) > 3 else 'flash.bin')
    nova, _ = imagem(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else 'flash.bin')
    faixas, registro, diferentes = grava(velha, nova, chave)
    print('\n'.join(registro))
    print('regravadas: ' + ', '.join(f'{a:#x}..{b:#x}' for a, b in faixas))
    print('a flash fica igual a imagem nova' if not diferentes else f'{len(diferentes)} B ficariam diferentes')


if __name__ == '__main__':
    main()
