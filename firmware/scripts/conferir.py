"""Confere um firmware montado com os bancos, antes de gravar no radio.

Uso: python -I conferir.py <firmware.anc> <bancos.bin> [original.anc]

Verifica, sem precisar do radio:
  - todos os CRCs do arquivo;
  - que o codigo novo e a tabela de menus nova estao nas 6 imagens, no mesmo endereco, e que
    decifrados pelo SFC saem iguais ao que foi montado (gravar em claro ali seria lixo);
  - que o app.bin decifrado e o mesmo nas 6 imagens, de modo que os remendos conferidos na
    primeira valem para todas;
  - que os simbolos que o menu aponta caem dentro do codigo novo;
  - que o diretorio das vozes esta como o de fabrica (desde a v187 o codigo nao mora mais nele) e que a tela B
    esta no lugar do decodificador G.729, fora do registro dos decodificadores e sem porta nova para la;
  - que a tabela nova, no vetor menu_tabela do .livre (v43), tem os itens de fabrica que ficam
    (saem os de montar.ITENS_FORA) e os nossos certos, cada um uma vez num grupo (v53), que o
    firmware vai contar exatamente os grupos, e que cada item tem tantas opcoes quantas a lista dele (v212);
  - que cada chamada trocada aponta o gancho certo e que o ponteiro da tabela virou a chamada do
    menu_abre;
  - que no app.bin mudou **so** o que esta previsto, nada em area protegida.
"""
import hashlib
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jlfw
import montar

montar.S.update(montar.le_simbolos(os.path.join(
    os.path.dirname(os.path.abspath(__file__)), '..', 'build', 'simbolos.txt')))

novo, codigo = sys.argv[1], sys.argv[2]
original = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..',
                                                                'original', 'BJ8300_V0.12.anc')
blob = open(codigo, 'rb').read()
erros = []


def partes(caminho):
    dados = jlfw.kdh_scramble(open(caminho, 'rb').read())
    _, entradas = jlfw.ufw_entries(dados)
    img = next(e for e in entradas if e['type'] == 0)
    flash = dados[img['offset']:img['offset'] + img['size']]
    chave = jlfw.find_chipkey(flash)
    _, base, sub = jlfw.app_dir(flash, chave)
    ent = next(s for s in sub if s['name'] == 'app.bin')
    app = jlfw.sfc(flash[base + ent['offset']:base + ent['offset'] + ent['size']], chave, ent['offset'])
    return dados, entradas, chave, app


dados, entradas, chave, app = partes(novo)
dados_velhos, entradas_velhas, _, app_velho = partes(original)
fonte = ''.join(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', f),
                     encoding='utf-8').read() for f in ('bancos.c', 'tela.c', 'telas.c', 'mensagem.c', 'remoto.c',
                                                        'sstv.c', 'medidores.c', 'ajustes.c', 'som.c',
                                                        'rapido.c', 'morse_ble.c', 'banda.c'))   # v188 a v210
declaradas = {int(e, 16): n for n, e in re.findall(r'^FIRMWARE\((\w+), (0x[0-9A-Fa-f]+)\)', fonte, re.M)}


def declaradas_por_nome(nome):
    """O endereco de uma rotina declarada em FIRMWARE() no bancos.c ou no tela.c."""
    return next(a for a, n in declaradas.items() if n == nome)


def define(nome):
    """O endereco de um #define de variavel do firmware no bancos.c ou no tela.c: (*(volatile u8 *)0x..),
    ((volatile u8 *)0x..), RAM(u8, 0x..) ou o numero puro."""
    return int(re.search(r'#define\s+%s\s+(?:\(\*?\((?:const )?volatile u\d+ \*\)|RAM\(u\d+, )?(0x[0-9A-Fa-f]+)'
                         % nome, fonte).group(1), 16)


def imediato(endereco):
    """O valor de 32 bits de um "rX = imm32" (cX ff + 4 bytes) do firmware de fabrica."""
    o = endereco - montar.BASE_APP
    assert app_velho[o + 1] == 0xFF and app_velho[o] & 0xF0 == 0xC0, hex(endereco)
    return struct.unpack('<I', app_velho[o + 2:o + 6])[0]

# 1. CRCs de todas as entradas
for e in entradas:
    corpo = dados[e['offset']:e['offset'] + e['size']]
    if e['type'] in jlfw.FLASH_TYPES:
        ok = jlfw.crc16(corpo) == e['crc']
    elif e['size'] == 0:
        ok = True
    else:
        ok = jlfw.crc16(corpo) == e['crc'] or jlfw.crc16(jlfw.sfc(corpo, chave, e['offset'])) == e['crc']
    if not ok:
        erros.append(f"CRC de {e['name']} nao confere")
print(f'1. CRCs das {len(entradas)} entradas: ' + ('ok' if not erros else 'FALHOU'))


def simbolos_do_elf(elf):
    """(nome, endereco, tamanho, tipo) de cada simbolo da .symtab: o tipo 1 e dado (STT_OBJECT), o 2, rotina (STT_FUNC)."""
    e = open(elf, 'rb').read()
    shoff = struct.unpack_from('<I', e, 0x20)[0]
    tam_sh, n_sh = struct.unpack_from('<HH', e, 0x2E)
    secoes = [struct.unpack_from('<10I', e, shoff + i * tam_sh) for i in range(n_sh)]
    for sh in secoes:
        if sh[1] != 2:                                      # SHT_SYMTAB
            continue
        nomes = secoes[sh[6]][4]                            # os nomes, na .strtab dela
        for o in range(sh[4], sh[4] + sh[5], sh[9]):
            nome, valor, tamanho, info = struct.unpack_from('<IIIB', e, o)
            yield e[nomes + nome:e.index(b'\0', nomes + nome)].decode(), valor, tamanho, info & 0xF


# 2. codigo novo e tabela presentes, decifrados, nas 6 imagens
elf = os.path.splitext(codigo)[0] + '.elf'
livre_em, tela = montar.codigo_ligado(elf, '.livre')
# a copia certa da tabela sai do firmware de fabrica (e os nomes dos nossos itens, do .text e do .livre)
tabela_esperada, textos_esperados = montar.monta_menu(app_velho, blob, tela)
# v43: a tabela do menu mora no vetor menu_tabela do .livre, e desde a v53 os textos dos grupos no
# menu_textos - o que vai a flash e o .livre com os dois
blob_gravado, tela_gravada = montar.com_menu(blob, tela, tabela_esperada, textos_esperados)   # v187: a tabela no .text
reserva_em, reserva = montar.codigo_ligado(elf, '.reserva')     # v140: na tabela de menu de fabrica, morta
caminhos_em, caminhos = montar.codigo_ligado(elf, '.caminhos')   # v138: no lugar dos caminhos das vozes
sons_em, sons = montar.codigo_ligado(elf, '.sons')               # v144: nas entradas mortas da tabela de caminhos
mortos = [montar.codigo_ligado(elf, f'.mortos{i + 1}', de) for i, (de, _) in enumerate(montar.MORTOS)]   # v152: nos nomes de item mortos; v164: a vazia vale vazia
mortos = list(zip([e for e, _ in mortos], montar.mortos_com_radio(app_velho, [b for _, b in mortos])))   # v174: as tabelas do radio
blocos = [('codigo', montar.ENDERECO_CODIGO, blob_gravado), ('tela B', livre_em, tela_gravada),
          ('caminhos', caminhos_em, caminhos),
          ('reserva', reserva_em, reserva),
          ('sons', sons_em, sons),
          *((f'mortos{i + 1}', e, b) for i, (e, b) in enumerate(mortos)),
          ('tabela', montar.S[montar.TABELA_SIMBOLO], tabela_esperada),
          ('textos dos grupos', montar.S[montar.TEXTOS_SIMBOLO], textos_esperados)]
for nome, endereco, esperado in blocos:
    copias = 0
    for e in entradas:
        if e['type'] not in jlfw.FLASH_TYPES:
            continue
        img = dados[e['offset']:e['offset'] + e['size']]
        _, base, _ = jlfw.app_dir(img, chave)
        pos = endereco - montar.BASE_APP + base + 0x100
        lido = jlfw.sfc(img[pos:pos + len(esperado)], chave, pos - base)
        if lido == esperado:
            copias += 1
        elif img[pos:pos + len(esperado)] == esperado:
            erros.append(f"{nome} gravado EM CLARO em {e['name']}: o SFC vai entregar lixo")
        else:
            erros.append(f"{nome} ausente ou diferente em {e['name']}")
    print(f'2. {nome} ({len(esperado)} B) em {endereco:#x}, decifrado: {copias}/6 imagens')

# 2b. os simbolos caem todos dentro do codigo novo: o .text no arquivo TEMPRA (v187; ate a v186, no fim da imagem e,
# o espectro, no espaco das vozes) ou o .livre no lugar dos decodificadores G.729 e MP3 (v36, v37). Das rotinas que o
# firmware chama, no .livre so as da tela B (montar.NA_LIVRE), e as outras - a partida, o cabo, os menus, o espectro -
# no .text.
fim_codigo = montar.ENDERECO_CODIGO + len(blob)
fim_livre = livre_em + len(tela)
no_texto = lambda a: montar.ENDERECO_CODIGO <= a < fim_codigo
na_livre = lambda a: livre_em <= a < fim_livre
# v138: no .caminhos so o que o nosso codigo chama ou le - nenhuma das rotinas que o firmware chama (PRECISA), menos as
# do montar.NOS_MORTOS (v210), que tem de morar la
nos_caminhos = lambda a: (caminhos_em <= a < caminhos_em + len(caminhos) or reserva_em <= a < reserva_em + len(reserva)
                          or sons_em <= a < sons_em + len(sons) or any(e <= a < e + len(b) for e, b in mortos))
fora = {n: a for n, a in montar.S.items()
        if not no_texto(a) and not na_livre(a) and not nos_caminhos(a)
        and n != 'fim_tempra'}      # v187: o fim do .text, que o MEMORY usa (bancos.ld)
trocados = sorted(n for n in montar.PRECISA
                  if na_livre(montar.S[n]) != (n in montar.NA_LIVRE)
                  or nos_caminhos(montar.S[n]) != (n in montar.NOS_MORTOS))
lugares = (livre_em == montar.LIVRE and fim_livre <= montar.LIVRE_FIM
           and caminhos_em == montar.CAMINHOS and caminhos_em + len(caminhos) <= montar.CAMINHOS_FIM
           and reserva_em == montar.RESERVA and reserva_em + len(reserva) <= montar.RESERVA_FIM
           and sons_em == montar.SONS and sons_em + len(sons) <= montar.SONS_FIM
           and all(e == de and e + len(b) <= ate for (e, b), (de, ate) in zip(mortos, montar.MORTOS)))
print(f'2b. simbolos dentro de {montar.ENDERECO_CODIGO:#x}..{fim_codigo:#x} (o TEMPRA) ou {livre_em:#x}..'
      f'{fim_livre:#x} (a faixa do G.729 e do MP3 vai ate {montar.LIVRE_FIM:#x}); na faixa livre so os '
      f'{len(montar.NA_LIVRE)} da tela B: '
      + ('ok' if not fora and not trocados and lugares else 'FALHOU ' + str({n: hex(a) for n, a in fora.items()})
         + (f' fora do lugar: {trocados}' if trocados else '')))
if fora:
    erros.append('simbolo fora do codigo novo: ' + ', '.join(fora))
if trocados:
    erros.append('rotina no lugar errado (.text x .livre x .caminhos): ' + ', '.join(trocados))
if not lugares:
    erros.append('.livre ou .caminhos fora do lugar aceito')

# 2c. o codigo foi gravado exatamente onde o linker o ligou. Na v20 o .text saiu ligado para
# 0x01E96124 (o linker alinhou a secao a 4 por causa de uma tabela de ponteiros) e foi gravado em
# 0x01E96122: os conferes acima passavam, porque todos usavam o mesmo endereco fixo dos dois lados,
# e o radio entrou em bootloop. Aqui o endereco e o conteudo vem do proprio ELF.
ligado, conteudo = montar.codigo_ligado(elf)
ok = ligado == montar.ENDERECO_CODIGO and conteudo == blob
print(f'2c. .text ligado para {ligado:#x}, gravado em {montar.ENDERECO_CODIGO:#x}, mesmo conteudo: '
      + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append(f'codigo ligado para {ligado:#x} e gravado em {montar.ENDERECO_CODIGO:#x}')

# 2d. de ponta a ponta: todo call/goto do app.bin remendado que vai para o codigo novo tem de cair
# no inicio de uma funcao nossa, e os bytes que estao LA na flash, decifrados, nas 6 imagens, tem de
# ser os do ELF. E a conferencia que teria pego a v20 sozinha. Para o .livre, so dos sitios que o montar.py poe
# la: os do envio e da limpeza da tela principal e as entradas das treze rotinas da tela B.
# Contam os desvios que nos gravamos (bytes diferentes dos de fabrica), fora do proprio .livre - as
# chamadas de dentro do codigo novo sao a 4g. Os 4 bytes lidos em cada
# deslocamento par tambem casam com o fim de uma instrucao e o comeco da seguinte - 0x01E16A12, o
# meio da chamada em 0x01E16A10, "vai" para 0x01E79878 -, e nenhum desvio de fabrica de verdade
# leva ao codigo novo: o fim da imagem era espaco livre, no espaco das vozes so caem os
# desvios do fim do app.bin, que e a copia do que roda na RAM e os dados iniciais (secao 15), e no
# G.729 nada de fora entra (secao 16; a 2h confere de novo).
funcoes = {a: n for n, a in montar.le_simbolos(os.path.join(
    os.path.dirname(os.path.abspath(__file__)), '..', 'build', 'simbolos.txt')).items()}
sitios_vozes = ({montar.ESPECTRO_EM} | {s for s, _, _, _ in montar.ESPECTRO_CHAMADAS}
                | {e for e, _, _, _ in montar.ESPECTRO_FUNCOES})
sitios_livre = ({s for s, _ in montar.REALCE_SITIOS_GANCHO} | {s for s, _ in montar.LIMPA_SITIOS} | {s_ for s_, _, _ in montar.ENVIA_SITIOS}
               | {e for e, _, _, _, _ in montar.TELA_DESVIOS} | {s for s, _, _, _ in montar.ESPECTRO_B_CHAMADAS}
               | {e for e, _, _, _ in montar.ESPECTRO_B_FUNCOES} | {e for e, _, _, _ in montar.RADIO_B_FUNCOES}
               | {s for s, _, _, _ in montar.CHAMADAS_LIVRE + montar.GOTOS_LIVRE + montar.CHAMADAS_NO_LUGAR}
               | {s for s, _, _, _, _, _ in montar.MENU_DESVIOS} | {s for s, _ in montar.SETAS}
               | {montar.PONTEIRO_EM})   # v53: call menu_abre
# v156: o meio (+2) de um call/goto de 4 bytes que o montar grava nao e comeco de instrucao: o deslocamento dele com o
# comeco da instrucao seguinte casou com um call (o goto do desvio_exit_lista em 0x01E4D4F4, "fe ea be ea", lido em
# 0x01E4D4F6 como "be ea d8 ee"), so pelo lugar onde o .livre caiu
meio_nosso = {s + 2 for s in sitios_vozes | sitios_livre
              if app[s - montar.BASE_APP + 1] == 0xEA and app[s - montar.BASE_APP] & 0x80}
imagens = []
for e in entradas:
    if e['type'] in jlfw.FLASH_TYPES:
        img = dados[e['offset']:e['offset'] + e['size']]
        imagens.append((e['name'], img, jlfw.app_dir(img, chave)[1]))
desvios_novos, ruins = 0, []
for o in range(0, len(app) - 3, 2):
    if (app[o + 1] != 0xEA or not app[o] & 0x80 or app[o:o + 4] == app_velho[o:o + 4]
            or na_livre(montar.BASE_APP + o) or nos_caminhos(montar.BASE_APP + o) or montar.BASE_APP + o in meio_nosso):
        continue
    d22 = ((app[o] & 0x3F) << 16) | (app[o + 3] << 8) | app[o + 2]
    destino = montar.BASE_APP + o + 4 + 2 * (d22 - 0x400000 if d22 & 0x200000 else d22)
    if no_texto(destino):
        secao, inicio = conteudo, ligado
    elif na_livre(destino):
        secao, inicio = tela, livre_em
        if montar.BASE_APP + o not in sitios_livre:
            ruins.append(f'{montar.BASE_APP + o:#x} -> {destino:#x} (vai para o .livre de um sitio que o montar nao '
                         'poe la)')
    elif nos_caminhos(destino):
        ruins.append(f'{montar.BASE_APP + o:#x} -> {destino:#x} (o firmware nao chama o .caminhos, v138)')
        continue
    else:
        continue
    desvios_novos += 1
    if destino not in funcoes:
        ruins.append(f'{montar.BASE_APP + o:#x} -> {destino:#x} (nao e inicio de funcao)')
        continue
    for nome_img, img, base in imagens:
        pos = destino - montar.BASE_APP + base + 0x100
        if jlfw.sfc(img[pos:pos + 16], chave, pos - base) != secao[destino - inicio:destino - inicio + 16]:
            ruins.append(f'{montar.BASE_APP + o:#x} -> {funcoes[destino]}: bytes diferentes em {nome_img}')
print(f'2d. {desvios_novos} desvios do firmware para o codigo novo, destino conferido na flash das '
      f'{len(imagens)} imagens, os que vao para o .livre so dos sitios previstos: '
      + ('ok' if not ruins else 'FALHOU'))
for r in ruins:
    print('    ' + r)
    erros.append('desvio para o codigo novo errado: ' + r)

# 2e. o app.bin inteiro, decifrado, e o mesmo nas 6 imagens (no de fabrica tambem e): o que se
# confere daqui em diante no app da imagem tipo 0 - remendos do roger e do scramble, textos - vale
# para todas.
diferentes = []
for e in entradas:
    if e['type'] in jlfw.FLASH_TYPES:
        img = dados[e['offset']:e['offset'] + e['size']]
        _, base, sub = jlfw.app_dir(img, chave)
        ent = next(s for s in sub if s['name'] == 'app.bin')
        if jlfw.sfc(img[base + ent['offset']:base + ent['offset'] + ent['size']], chave, ent['offset']) != app:
            diferentes.append(e['name'])
print(f'2e. app.bin decifrado igual nas {len(imagens)} imagens: '
      + ('ok' if not diferentes else 'FALHOU em ' + ', '.join(diferentes)))
if diferentes:
    erros.append('app.bin diferente em ' + ', '.join(diferentes))

# 2f. o arquivo TEMPRA (v187). Cada imagem com o tamanho de fabrica + o do TEMPRA, o uboot e a tabela de particoes
# iguais aos de fabrica e os ultimos 32 bytes apagados (ali o uboot guarda o marcador BOOT_START_FIRST); a corrente da
# area do app com o TEMPRA entre o cfg_tool.bin e o eq_cfg_hw.bin, o eq_cfg_hw.bin com os mesmos bytes de fabrica e os
# dados do TEMPRA como o montar.monta_tempra os faz; o fim da imagem onde o programa o calcula da corrente (0x01E13138:
# o fim dela + a unidade + 31, arredondado para baixo; so nas imagens de 4 KB, porque as de 256 B ja nao seguem a regra
# na fabrica); e a imagem terminando antes da VM (endereco absoluto, mais o deslocamento que o carregador tira do CRC
# do app_dir_head). docs/engenharia-reversa.md, secoes 50 e 51.
problemas = []
dados_tempra, tamanho_tempra = montar.monta_tempra(blob_gravado)
for e in entradas:
    if e['type'] not in jlfw.FLASH_TYPES:
        continue
    v = next(x for x in entradas_velhas if x['name'] == e['name'])
    img = dados[e['offset']:e['offset'] + e['size']]
    velha = dados_velhos[v['offset']:v['offset'] + v['size']]
    if len(img) != len(velha) + tamanho_tempra:
        problemas.append(f"{e['name']}: {len(img):#x} B, esperado {len(velha) + tamanho_tempra:#x}")
        continue
    topo, base, sub = jlfw.app_dir(img, chave)
    _, base_velha, sub_velha = jlfw.app_dir(velha, chave)
    if base != base_velha or img[:base] != velha[:base]:
        problemas.append(f"{e['name']}: uboot ou cabecalho diferente")
    if ({s['name']: (s['offset'], s['size'], s['attr']) for s in sub if s['name'] not in ('app.bin', 'app_area_head')}
            != {s['name']: (s['offset'], s['size'], s['attr']) for s in sub_velha
                if s['name'] not in ('app.bin', 'app_area_head')}):
        problemas.append(f"{e['name']}: tabela de particoes diferente")
    if any(b != 0xFF for b in img[-32:]):
        problemas.append(f"{e['name']}: os ultimos 32 bytes nao estao apagados")
    _, arqs = jlfw.corrente(img, chave)
    _, arqs_velhos = jlfw.corrente(velha, chave)
    if [a['name'] for a in arqs] != ['app_area_head', 'tone', 'cfg_tool.bin', 'TEMPRA', 'eq_cfg_hw.bin']:
        problemas.append(f"{e['name']}: corrente {[a['name'] for a in arqs]}")
        continue
    tempra, eq, eq_velho = arqs[3], arqs[4], arqs_velhos[3]
    if montar.BASE_APP - 0x100 + tempra['pos'] != montar.TEMPRA_CAB or tempra['ultimo'] or not eq['ultimo']:
        problemas.append(f"{e['name']}: TEMPRA em {tempra['pos']:#x} ou a marca de fim fora do lugar")
    if (jlfw.dados_de(img, chave, base, tempra) != dados_tempra or jlfw.crc16(dados_tempra) != tempra['crc']
            or tempra['size'] != tamanho_tempra):
        problemas.append(f"{e['name']}: dados do TEMPRA diferentes do montado, CRC ou tamanho errado")
    if (jlfw.sfc(img[base + eq['pos']:base + eq['pos'] + eq['size']], chave, eq['pos'])
            != jlfw.sfc(velha[base + eq_velho['pos']:base + eq_velho['pos'] + eq_velho['size']], chave, eq_velho['pos'])):
        problemas.append(f"{e['name']}: eq_cfg_hw.bin diferente do de fabrica")
    unidade = 0x1000 if jlfw.enc(img[:32], 0xFFFF)[0xD] == 0x10 else 0x100
    fim_corrente = base + eq['pos'] + eq['size']
    if unidade == 0x1000 and (fim_corrente + unidade + 31) & ~(unidade - 1) != len(img):
        problemas.append(f"{e['name']}: o fim da imagem ({len(img):#x}) nao e o que o programa calcula da corrente")
    cab_dir = next(t for t in topo if t['name'] == 'app_dir_head')
    deslocamento = ((((cab_dir['crc'] >> 8) + 1) & 0xFF) + ((cab_dir['crc'] * 0x10 + 0x10) & 0xFF0)) << 12
    vm = next(s for s in sub if s['name'] == 'VM')
    if deslocamento + len(img) > vm['offset']:
        problemas.append(f"{e['name']}: a imagem passa do inicio da VM ({vm['offset']:#x})")
print(f'2f. {len(imagens)} imagens com o TEMPRA ({tamanho_tempra // montar.TEMPRA_SETOR} setores), uboot e particoes '
      'intactos, ultimos 32 B apagados, eq_cfg_hw.bin intacto, fim pela regra do programa e antes da VM: '
      + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas:
    print('    ' + p_)
    erros.append(p_)

# 2k. a gravacao simulada (scripts/carregador.py, a regra do carregador da secao 50): de cada .anc que pode estar no
# radio e que o repositorio tem (o de fabrica e o de firmware/releases/), nas 6 imagens, a flash tem de ficar igual a
# imagem nova. E o que pega, por exemplo, um TEMPRA novo com o mesmo CRC de cabecalho do de antes (que o carregador
# pularia) ou um codigo fora de uma faixa que ele regrava. A unica diferenca aceita: nas imagens de 256 B, os
# cabecalhos dos arquivos de dentro do diretorio tone que caem fora da unidade do cabecalho dele, que o carregador nao
# regrava (0x0000C3B2 so poe a unidade do diretorio; os arquivos que mudaram entram so com os dados). Ali so mudam os
# do C0 e do C1, e so no CRC: as vozes nao tocam (secao 15), e nada abre esses arquivos.
import glob
import carregador
anteriores = [original] + sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'releases',
                                                        '*.anc')))
problemas = []
for anterior in anteriores:
    for e in entradas:
        if e['type'] not in jlfw.FLASH_TYPES:
            continue
        velha, _ = carregador.imagem(anterior, e['name'])
        nova = dados[e['offset']:e['offset'] + e['size']]
        _, _, diferentes = carregador.grava(velha, nova, chave)
        if jlfw.enc(nova[:32], 0xFFFF)[0xD] != 0x10:
            base_n, arqs_n = jlfw.corrente(nova, chave)
            tone = next(a for a in arqs_n if a['name'] == 'tone')
            lista = base_n + tone['pos'] + 0x20
            lista_fim = lista + 0x20 * len(carregador._entradas(nova, chave, base_n, tone['pos'], 'tone'))
            aceitos = [i for i in diferentes if lista <= i < lista_fim]
            diferentes = [i for i in diferentes if not lista <= i < lista_fim]
            if aceitos:
                print(f"    de {os.path.basename(anterior)}, {e['name']}: {len(aceitos)} B nos cabecalhos de dentro do "
                      'tone, que o carregador nao regrava (aceitos)')
        if diferentes:
            problemas.append(f"de {os.path.basename(anterior)}, {e['name']}: {len(diferentes)} B ficariam diferentes, "
                             f"o primeiro em {diferentes[0]:#x}")
print(f'2k. gravacao simulada pela regra do carregador, de {", ".join(os.path.basename(a) for a in anteriores)}, nas '
      '6 imagens: a flash fica igual a imagem nova: ' + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas:
    print('    ' + p_)
    erros.append(p_)

# 2g. vozes fora: os tres remendos (de fabrica e novos), a tabela de caminhos lida num lugar so (o remendado), e o
# diretorio "tone" igual ao de fabrica nas 6 imagens. Da v33 a v186 o codigo do espectro morava nos dados do C0 e do C1
# (o carregador recusa a imagem que muda mais arquivos de voz, v35); desde a v187 ele esta no TEMPRA, e as vozes voltam
# a ser as de fabrica (num radio que tinha o espectro ali, o carregador regrava o C0 e o C1 com os dados de fabrica).
problemas = []
for sitio, antes, depois, oque in montar.VOZES_REMENDOS:
    o = sitio - montar.BASE_APP
    if bytes(app_velho[o:o + len(antes)]) != antes or bytes(app[o:o + len(antes)]) != depois:
        problemas.append(f'remendo das vozes em {sitio:#x} ({oque})')
leituras = [o for o in range(0, len(app_velho) - 5, 2)
            if app_velho[o + 1] == 0xFF and app_velho[o] & 0xF0 == 0xC0
            and struct.unpack_from('<I', app_velho, o + 2)[0] == 0x01E5E8FC]
if [montar.BASE_APP + o for o in leituras] != [0x01E40634]:
    problemas.append('a tabela de caminhos dos sons e lida fora de 0x01E40634: '
                     + ', '.join(hex(montar.BASE_APP + o) for o in leituras))
for e in entradas:
    if e['type'] not in jlfw.FLASH_TYPES:
        continue
    v = next(x for x in entradas_velhas if x['name'] == e['name'])
    img = dados[e['offset']:e['offset'] + e['size']]
    velha = dados_velhos[v['offset']:v['offset'] + v['size']]
    base_n, arqs_n = jlfw.corrente(img, chave)
    base_v, arqs_v = jlfw.corrente(velha, chave)
    tn = next(a for a in arqs_n if a['name'] == 'tone')
    tv = next(a for a in arqs_v if a['name'] == 'tone')
    if (tn['pos'] != tv['pos'] or img[base_n + tn['pos']:base_n + tn['pos'] + tn['size']]
            != velha[base_v + tv['pos']:base_v + tv['pos'] + tv['size']]):
        problemas.append(f"{e['name']}: o diretorio tone nao e o de fabrica")
print(f'2g. vozes fora: {len(montar.VOZES_REMENDOS)} remendos, tabela lida so no remendado, diretorio tone igual ao '
      f'de fabrica nas {len(imagens)} imagens: ' + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas:
    print('    ' + p_)
    erros.append(p_)

# 2h. a tela B no lugar dos decodificadores G.729 e MP3 (v36 e v37). O registro dos decodificadores
# (3 de 68 B) muda so no tipo dos dois, que vai a 0; o tela.o esta gravado no comeco da faixa; e a
# faixa e fechada no firmware de fabrica e no novo: nenhum valor de 32 bits (ponteiro ou imediato) de
# fora dela e dos dois registros cai dentro, nem call/goto de 4 bytes - os da flash pelo endereco
# dela, os da copia que roda na RAM pelo endereco de la (0x02000000). A unica excecao e uma instrucao
# cujos bytes, lidos como 32 bits, caem na faixa (montar.CODIFICACOES_FORA), e ela so vale com os bytes
# exatos. A prova inteira, com o desmontado (os desvios curtos e condicionais, as tabelas de casos, o
# alcance), esta em docs/engenharia-reversa.md, secao 16; isto aqui confere que nada mudou nela e que
# o nosso codigo nao abriu porta nova.
problemas = []
for reg, tipo, entradas_dec, oque in montar.DECODIFICADORES:
    o = reg - montar.BASE_APP
    if (struct.unpack_from('<5I', app_velho, o) != (tipo,) + entradas_dec or bytes(app[o:o + 4]) != bytes(4)
            or app[o + 4:o + montar.TAM_REGISTRO] != app_velho[o + 4:o + montar.TAM_REGISTRO]):
        problemas.append(f'registro do {oque} em {reg:#x} diferente do previsto')
o = montar.LIVRE - montar.BASE_APP
if bytes(app[o:o + len(tela_gravada)]) != tela_gravada:
    problemas.append('tela B ausente do app.bin no lugar dos decodificadores')
excecoes = {}
for endereco, codificacao, oque in montar.CODIFICACOES_FORA:
    o = endereco - montar.BASE_APP
    if bytes(app_velho[o:o + 4]) != codificacao or bytes(app[o:o + 4]) != codificacao:
        problemas.append(f'{endereco:#x} nao e mais {oque} ({codificacao.hex()})')
    excecoes[endereco] = codificacao
SEG2_OFF, RAM = 0x6AC0C, 0x02000000      # o que roda na RAM: app.bin + 0x6AC0C em diante, la em 0x02000000
dentro = lambda a: montar.LIVRE <= a < montar.LIVRE_FIM
registro = lambda a: any(r <= a < r + montar.TAM_REGISTRO for r, _, _, _ in montar.DECODIFICADORES)
for nome_app, binario in (('de fabrica', app_velho), ('novo', app)):
    for o in range(0, len(binario) - 3, 2):
        onde = montar.BASE_APP + o
        if dentro(onde) or registro(onde) or (binario is app and nos_caminhos(onde)):   # v138: codigo nosso
            continue
        v = struct.unpack_from('<I', binario, o)[0]
        # v43: o ponteiro da tabela do menu ("r5 = menu_tabela", os 32 bits em PONTEIRO_EM + 2) e a unica
        # porta nova, e de dado: o firmware le a tabela, nao executa
        if (binario is app and onde == montar.PONTEIRO_EM + 2
                and v == montar.S[montar.TABELA_SIMBOLO]):
            continue
        # v65: o ponteiro da tecla 0 do editor, tambem de dado (a sequencia de letras dela)
        if binario is app and any(onde == s_ and v == montar.S[n_] for s_, _, n_, _ in montar.PONTEIROS_LIVRE):
            continue
        if dentro(v & ~1) and excecoes.get(onde) != bytes(binario[o:o + 4]):
            problemas.append(f'{nome_app}: valor {v:#x} em {onde:#x} aponta para dentro da faixa')
        if binario[o + 1] == 0xEA and binario[o] & 0x80:
            d22 = ((binario[o] & 0x3F) << 16) | (binario[o + 3] << 8) | binario[o + 2]
            pc = (onde if o < SEG2_OFF else RAM + o - SEG2_OFF) + 4
            if (dentro(pc + 2 * (d22 - 0x400000 if d22 & 0x200000 else d22)) and onde not in sitios_livre
                    and not (binario is app and onde in meio_nosso)):
                problemas.append(f'{nome_app}: call/goto em {onde:#x} cai dentro da faixa')
print(f'2h. tela B ({len(tela)} B) em {montar.LIVRE:#x}, no lugar do G.729 e do MP3 (ate '
      f'{montar.LIVRE_FIM:#x}); tipo dos dois no registro de fabrica para 0, o resto dos registros intacto; '
      f'nada de fora aponta para a faixa, nem no de fabrica nem no novo (fora os sitios da tela B e '
      f'{len(excecoes)} instrucao conferida byte a byte): ' + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas[:20]:
    print('    ' + p_)
erros += problemas

# 2j. o .caminhos no lugar dos caminhos das vozes (v138). A faixa de fabrica e a dos caminhos (sha256), o
# .caminhos esta gravado nela, os remendos das vozes que matam os valores que caem nela estao no lugar, e o
# "*" do editor saiu dela para o do B0. E a faixa e fechada, no firmware de fabrica e no novo: nenhum valor de
# 32 bits de fora dela cai dentro - em TODO deslocamento, par e impar, porque ponteiro de tabela compactada fica
# em endereco impar -, nem call/goto de 4 bytes (os da flash pelo endereco dela, os da copia da RAM pelo de
# la). As excecoes valem so com os bytes de fabrica: as entradas mortas (montar.CAMINHOS_MORTOS) e, so no de
# fabrica, o "*" (montar.CAMINHOS_REMENDOS). No novo, o .livre e o proprio .caminhos sao codigo nosso, que
# pode chamar e ler la. Prova inteira em docs/engenharia-reversa.md, secao 29.
problemas = []
o = montar.CAMINHOS - montar.BASE_APP
if hashlib.sha256(bytes(app_velho[o:o + montar.CAMINHOS_FIM - montar.CAMINHOS])).hexdigest() != montar.CAMINHOS_SHA256:
    problemas.append('a faixa de fabrica nao e a dos caminhos das vozes')
if bytes(app[o:o + len(caminhos)]) != caminhos:
    problemas.append('.caminhos ausente do app.bin no lugar dos caminhos das vozes')
if bytes(app[montar.RESERVA - montar.BASE_APP:montar.RESERVA - montar.BASE_APP + len(reserva)]) != reserva:
    problemas.append('.reserva ausente do app.bin na tabela de menu de fabrica')
if bytes(app[montar.SONS - montar.BASE_APP:montar.SONS - montar.BASE_APP + len(sons)]) != sons:
    problemas.append('.sons ausente do app.bin nas entradas mortas da tabela de caminhos')
for e, b in mortos:
    if bytes(app[e - montar.BASE_APP:e - montar.BASE_APP + len(b)]) != b:
        problemas.append(f'.mortos ausente do app.bin em {e:#x}')
for sitio, _, novo, oque in montar.VOZES_REMENDOS:
    s = sitio - montar.BASE_APP
    if sitio in (0x01E40628, 0x01E55ABE) and bytes(app[s:s + len(novo)]) != novo:
        problemas.append(f'o remendo das vozes em {sitio:#x} ({oque}) nao esta no lugar')
star = {}
# v140: o menu rapido do 3 segurado usa as mesmas rotinas do SAVE da pasta
o_r = montar.TABELA_RAPIDA_SAVE - montar.BASE_APP
if bytes(app_velho[o_r:o_r + len(montar.RAPIDA_SAVE_ERA)]) != montar.RAPIDA_SAVE_ERA:
    problemas.append('o menu rapido do MEMCH de fabrica nao e o esperado')
for campo, simbolo in montar.RAPIDA_SAVE_CAMPOS:
    if struct.unpack_from('<I', app, o_r + montar.CAMPO[campo])[0] != montar.S[simbolo]:
        problemas.append(f'o menu rapido do SAVE: {campo} nao aponta para {simbolo}')
for sitio, antes, novo, oque in montar.CAMINHOS_REMENDOS:
    s, alvo = sitio - montar.BASE_APP, int.from_bytes(novo, 'little') - montar.BASE_APP
    if bytes(app_velho[s:s + 4]) != antes or bytes(app[s:s + 4]) != novo or bytes(app[alvo:alvo + 2]) != b'*\0':
        problemas.append(f'{sitio:#x} ({oque}): {antes.hex()} -> {novo.hex()} nao conferiu')
    star[sitio] = antes
faixas_c = [(montar.CAMINHOS, montar.CAMINHOS_FIM), (montar.RESERVA, montar.RESERVA_FIM), (montar.SONS, montar.SONS_FIM),
            *montar.MORTOS]
enderecos_c = {a for de, ate in faixas_c for a in range(de, ate)}      # um conjunto: a pergunta se faz milhoes de vezes
dentro_c = enderecos_c.__contains__
morto = lambda a: any(i <= a and a + 4 <= f for i, f, _ in montar.CAMINHOS_MORTOS)
excecoes_c = 0
for nome_app, binario in (('de fabrica', app_velho), ('novo', app)):
    for o in range(0, len(binario) - 3):
        onde = montar.BASE_APP + o
        if dentro_c(onde) or (binario is app and (na_livre(onde) or no_texto(onde))):
            continue
        v = struct.unpack_from('<I', binario, o)[0]
        # v140: "cN ff" + 32 bits e o imediato de um registrador (o 0x0001E630 e o 0x0001E634, enderecos de RAM): lido
        # um byte antes, o ff e os tres bytes de baixo dele caem na reserva sem ser ponteiro
        if dentro_c(v & ~1) and not (o and binario[o] == 0xFF and binario[o - 1] & 0xF0 == 0xC0 and binario[o + 4] == 0):
            if morto(onde) and binario[o:o + 4] == app_velho[o:o + 4]:
                excecoes_c += 1
            elif onde == montar.TABELA_SONS_BASE and v == montar.SONS:   # v144: a leitura da tabela, so das entradas vivas
                excecoes_c += 1
            # v174: a entrada do menu do radio acha a tabela dele, que mora no codigo morto do desenho do radio (v176: a
            # das duas pastas)
            elif binario is app and onde in {s_ + 2 for s_, _ in montar.RADIO_TABELA_EM} and v == montar.S['radio_pastas']:
                excecoes_c += 1
            # v176: o OK de fabrica segue apontando para a tabela de FM e AM, onde agora moram os ajustes do menu do radio
            elif onde in {s_ + 2 for s_ in montar.RADIO_AJUSTES_EM} and v == montar.S['radio_ajustes']:
                excecoes_c += 1
            elif binario is app_velho and star.get(onde) == bytes(binario[o:o + 4]):
                excecoes_c += 1
            # v152: os menus rapidos de fabrica apontavam para os nomes mortos, e o RAPIDA_NOMES os troca: na imagem nova nao apontam
            elif binario is app_velho and any(de <= v < ate for de, ate in montar.MORTOS) and app[o:o + 4] != app_velho[o:o + 4]:
                excecoes_c += 1
            else:
                problemas.append(f'{nome_app}: valor {v:#x} em {onde:#x} aponta para dentro dos caminhos')
        if o % 2 == 0 and binario[o + 1] == 0xEA and binario[o] & 0x80:
            d22 = ((binario[o] & 0x3F) << 16) | (binario[o + 3] << 8) | binario[o + 2]
            pc = (onde if o < SEG2_OFF else RAM + o - SEG2_OFF) + 4
            if dentro_c(pc + 2 * (d22 - 0x400000 if d22 & 0x200000 else d22)):
                # v156: as rotinas do espectro mortas inteiras eram chamadas na fabrica de sitios que o montar trocou
                if binario is app_velho and app[o:o + 4] != app_velho[o:o + 4]:
                    excecoes_c += 1
                else:
                    problemas.append(f'{nome_app}: call/goto em {onde:#x} cai dentro dos caminhos')
print(f'2j. .caminhos ({len(caminhos)} B) em {montar.CAMINHOS:#x}, no lugar dos caminhos das vozes (ate '
      f'{montar.CAMINHOS_FIM:#x}); remendos das vozes no lugar, o "*" do editor no B0; nada de fora aponta para '
      f'a faixa, em todo deslocamento, nem no de fabrica nem no novo ({excecoes_c} valores mortos conferidos byte '
      'a byte): ' + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas[:20]:
    print('    ' + p_)
erros += problemas

# 3. a copia da tabela: nenhum item de fabrica perdido e os dos bancos no lugar certo
T = montar.TAM_ITEM
velha = app_velho[montar.TABELA - montar.BASE_APP:]
# Os itens em ITENS_FORA saem de proposito; qualquer outro que suma e erro.
esperados = [i for i in range(montar.ITENS_ORIGINAIS) if i not in montar.ITENS_FORA]


def com_mudancas(i):
    """O item de fabrica i com os campos de ITENS_MUDADOS trocados - e so eles."""
    item = bytearray(velha[i * T:(i + 1) * T])
    for campo, valor in montar.ITENS_MUDADOS.get(i, {}).items():
        if campo == 'maximo':
            struct.pack_into('<H', item, 1, valor)
        elif campo == 'flags':
            item[0] = valor
        else:
            struct.pack_into('<I', item, montar.CAMPO[campo], montar.S[valor])
    return bytes(item)


na_copia = {tabela_esperada[j * T:(j + 1) * T] for j in range(len(tabela_esperada) // T)}
faltando = [i for i in esperados if com_mudancas(i) not in na_copia]
sobrando = [i for i in montar.ITENS_FORA if velha[i * T:(i + 1) * T] in na_copia]
print(f'3. os {len(esperados)} itens de fabrica que ficam estao na copia: '
      + ('ok' if not faltando else f'FALHOU, faltam {faltando}')
      + f'; fora de proposito: {list(montar.ITENS_FORA)}'
      + (f' (mas {sobrando} continuam la!)' if sobrando else '')
      + ''.join(f'; item {i} com {", ".join(sorted(m))} trocados' for i, m in montar.ITENS_MUDADOS.items()))
if faltando:
    erros.append(f'itens de fabrica perdidos: {faltando}')
if sobrando:
    erros.append(f'itens que deviam sair continuam na tabela: {sobrando}')

# o item nosso e achado pelo nome e pelo set (desde a v53 a posicao e a do grupo dele, em ordem
# alfabetica; desde a v111 o EQ BASS e o EQ TREBLE das pastas AUDIO e MIC dividem o titulo)
posicao = {(struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO['nome'])[0],
            struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO['set'])[0]): o // T
           for o in range(0, len(tabela_esperada), T)}
for quem in montar.ordem_da_copia():
    if isinstance(quem, int):
        continue
    molde = velha[quem['molde'] * T:(quem['molde'] + 1) * T]
    # get e set nulos (v187, o MEMORY no molde do VERSION, que nao tem): os do molde
    rotina = lambda c: montar.S[quem[c]] if quem[c] else struct.unpack_from('<I', molde, montar.CAMPO[c])[0]
    pos = posicao.get((montar.S[quem['titulo']], rotina('set')), 0)
    o = pos * T
    flags = tabela_esperada[o]
    maximo = struct.unpack_from('<H', tabela_esperada, o + 1)[0]
    nomes = ('get', 'set', 'nome', 'nome_cn', 'exibe', 'opcoes_cn')
    campos = {c: struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO[c])[0] for c in nomes}
    esperado = {'get': rotina('get'), 'set': rotina('set'),
                'nome': montar.S[quem['titulo']], 'nome_cn': montar.S[quem['titulo']]}
    # exibir e opcoes em chines: as nossas, ou as do molde (o MDF-C usa as do MDF-A)
    for c in ('exibe', 'opcoes_cn'):
        esperado[c] = montar.S[quem[c]] if quem.get(c) else struct.unpack_from('<I', molde, montar.CAMPO[c])[0]
    flags_esperadas = molde[0] if quem['flags'] is None else quem['flags']
    bate = flags == flags_esperadas and maximo == quem['maximo'] and campos == esperado
    print(f"   item {pos:2d} {quem['nome']:10s} flags={flags:#04x} max={maximo:4d} -> "
          + ('ok' if bate else 'FALHOU'))
    if not bate:
        erros.append(f"item {quem['nome']} errado")

# 3a. a quantidade de opcoes de cada item e o tamanho da lista dele, quando a lista e nossa: na v210 a BAND entrou na do
# PF3 LONG, a quantidade ficou em 11, e o PTTC, o ultimo, sumiu do menu do radio (v212)
listas = {valor: (nome, tamanho // 4) for nome, valor, tamanho, tipo in simbolos_do_elf(elf) if tipo == 1}
com_lista = [(o // T, *listas[lista], struct.unpack_from('<H', tabela_esperada, o + 1)[0])
             for o in range(0, len(tabela_esperada), T)
             for lista in struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO['exibe']) if lista in listas]
curtas = [f'item {p}, {nome}: {tem} opcoes na lista e {quantas} no item' for p, nome, tem, quantas in com_lista
          if tem != quantas]
print(f'3a. a quantidade de opcoes dos {len(com_lista)} itens com lista nossa e o tamanho dela: '
      + ('ok' if com_lista and not curtas else 'FALHOU ' + '; '.join(curtas)))
if curtas or not com_lista:
    erros.append('quantidade de opcoes diferente da lista: ' + '; '.join(curtas))


# 3b. os grupos do menu (v53), lidos da tabela e dos textos GRAVADOS na imagem, com a regra do C
# (telas.c, menu_inicio): os grupos primeiro, os itens do grupo g depois dos grupos e dos itens dos
# anteriores, a quantidade no maximo do item do grupo e a de grupos no byte 0 do menu_textos. Cada
# item de fabrica que fica e cada um dos nossos aparece uma vez so, dentro de um grupo; grupos e itens
# em ordem alfabetica; o grupo e uma lista sem get nem set cujas opcoes sao os nomes dos itens dele.
def gravado(endereco, n):
    """O que a flash.bin montada tem no endereco de execucao, decifrado: o app.bin ou, desde a v187, o TEMPRA."""
    _, img, base = imagens[0]
    pos = endereco - montar.BASE_APP + base + 0x100
    return jlfw.sfc(img[pos:pos + n], chave, pos - base)


tab = gravado(montar.S[montar.TABELA_SIMBOLO], montar.MENU_VAGAS * T)
txt = gravado(montar.S[montar.TEXTOS_SIMBOLO], montar.TEXTOS_VAGAS)
campo = lambda p, c: struct.unpack_from('<I', tab, p * T + montar.CAMPO[c])[0]


def cadeia(endereco):
    return montar.texto_em(endereco, app_velho, blob, tela)


grupos = txt[0]
problemas = [] if grupos == len(montar.GRUPOS) else [f'{grupos} grupos no menu_textos']
vistos, nomes_grupos, p = [], [], grupos
for g in range(grupos):
    n = struct.unpack_from('<H', tab, g * T + 1)[0]
    o = campo(g, 'nome') - montar.S[montar.TEXTOS_SIMBOLO]
    nome = txt[o:txt.index(0, o)].decode('latin1') if 0 <= o < len(txt) else '?'
    nomes_grupos.append(nome)
    filhos = [cadeia(campo(p + i, 'nome')) for i in range(n)]
    lista = campo(g, 'exibe') - montar.S[montar.TEXTOS_SIMBOLO]
    opcoes = [struct.unpack_from('<I', txt, lista + 4 * i)[0] for i in range(n)] if 0 <= lista < len(txt) else []
    if (tab[g * T] != 0 or campo(g, 'get') or campo(g, 'set') or campo(g, 'nome_cn') != campo(g, 'nome')
            or campo(g, 'opcoes_cn') != campo(g, 'exibe') or tab[g * T + 0x1B]
            or opcoes != [campo(p + i, 'nome') for i in range(n)]):
        problemas.append(f'o item do grupo {nome} nao e uma lista sem get nem set com os nomes dos itens')
    # um item so desde a v59 (o CALIBRATION): o desvio_menu_um (4t) faz o EXIT editando voltar a lista
    if filhos != sorted(filhos) or not 1 <= n <= montar.ITENS_POR_GRUPO:
        problemas.append(f'{nome}: {n} itens, ou fora de ordem: {filhos}')
    marcas = [txt[4 + p + i] for i in range(n)]       # v55: SEM_VALOR e VARIOS, por posicao
    # as marcas e os textos pela chave de cada posicao (v83: o texto da MORSE e da APRS nao e a chave)
    chaves = sorted(montar.GRUPOS.get(nome, ()))
    if marcas != [montar.MENU_MARCAS.get((nome, k), 0) for k in chaves] or any(txt[4 + g:5 + g]):
        problemas.append(f'{nome}: marcas {marcas} erradas')
    if filhos != [montar.rotulo(k) for k in chaves]:
        problemas.append(f'{nome}: os textos {filhos} nao sao os do montar')
    # v112: a caixa e a volta da tela MESSAGES acham o item pela posicao (mensagem.c, ITEM_MESSAGES e ITEM_TO)
    # v138: e o CALLSIGN, que o # pede antes da caixa quando falta o indicativo (ITEM_CALLSIGN)
    if nome == 'BANKS' and filhos != ['ACTIVE', 'CHANNELS', 'NAME']:      # v141: idem
        problemas.append(f'BANKS: os itens fora das posicoes 0, 1 e 2 que a lista usa: {filhos}')
    if nome == 'CH MEMORY' and g != 4:                                    # v141: GRUPO_CH_MEMORY, o tela.c
        problemas.append('CH MEMORY: nao e mais o grupo 5, o do OK do SAVE CHANNEL FIRST (GRUPO_CH_MEMORY, tela.c)')
    if nome == 'CH MEMORY' and filhos != ['CH NAME', 'DELETE', 'SAVE']:   # v140: o item diz a lista (lista_item)
        problemas.append(f'CH MEMORY: os itens fora das posicoes 0, 1 e 2 que a lista usa: {filhos}')
    if nome == 'APRS (SMS)' and filhos[0:1] + filhos[2:3] + filhos[5:6] != ['CALLSIGN', 'MESSAGES', 'TO']:
        problemas.append(f'APRS: o CALLSIGN, o MESSAGES e o TO fora das posicoes 0, 2 e 5 que a tela usa: {filhos}')
    print(f'3b. {g + 1:2d} {nome:9s} ' + ', '.join(f + ('*' * bool(m)) for f, m in zip(filhos, marcas)))
    vistos += [bytes(tab[(p + i) * T:(p + i + 1) * T]) for i in range(n)]
    p += n
if nomes_grupos != sorted(nomes_grupos):
    problemas.append(f'grupos fora de ordem: {nomes_grupos}')
certos = [com_mudancas(i) for i in esperados] + [tabela_esperada[o_ * T:(o_ + 1) * T]
                                                  for q in montar.ordem_da_copia() if isinstance(q, dict)
                                                  for o_ in [posicao.get((montar.S[q['titulo']],
                                                                          montar.S[q['set']] if q['set'] else
                                                                          struct.unpack_from('<I', velha,
                                                                              q['molde'] * T + montar.CAMPO['set'])[0]),
                                                                         0)]]
if sorted(vistos) != sorted(certos):
    problemas.append('os itens dos grupos nao sao, uma vez cada, os de fabrica que ficam e os nossos')
if any(tab[p * T:]):
    problemas.append('sobra coisa na tabela depois do ultimo item do ultimo grupo')
if txt[1] != p:
    problemas.append(f'{txt[1]} posicoes no menu_textos, e a tabela tem {p}')
print(f'3b. {grupos} grupos com {len(vistos)} itens, da tabela gravada: '
      + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas:
    print('    ' + p_)
    erros.append('grupos do menu: ' + p_)

itens = len(montar.GRUPOS)
o = montar.CONTAGEM_EM - montar.BASE_APP
atual = bytes(app[o:o + len(montar.CONTAGEM_ANTES)])
ok = atual == montar.monta_contagem(itens)
print(f'   quantidade de itens fixada em {montar.CONTAGEM_EM:#x} = {itens} (os grupos): '
      + ('ok' if ok else f'FALHOU ({atual.hex()})'))
if not ok:
    erros.append('quantidade de itens errada')

if montar.SETAS_INVERTIDAS:
    trocadas = 0
    for sitio, era in montar.SETAS:
        o = sitio - montar.BASE_APP
        if bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S[montar.SETA_GANCHO[era]]):
            trocadas += 1
    print(f'   setas invertidas: {trocadas}/{len(montar.SETAS)} sitios')
    if trocadas != len(montar.SETAS):
        erros.append('sentido das setas nao foi trocado em todos os sitios')

# 4. gancho e ponteiro da tabela
o = montar.GANCHO_EM - montar.BASE_APP
atual = bytes(app[o:o + 4])
ok = atual == montar.monta_call(montar.GANCHO_EM, montar.S['gancho_partida'])
print(f'4. gancho em {montar.GANCHO_EM:#x}: ' + ('ok' if ok else f'FALHOU ({atual.hex()})'))
if not ok:
    erros.append('gancho errado')

for sitio, papel in montar.CABO_SITIOS:
    o = sitio - montar.BASE_APP
    ok = bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S['gancho_cabo'])
    print(f'4d. gancho do cabo em {sitio:#x} ({papel}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'gancho do cabo errado em {sitio:#x}')

# 4r. TRIPLE (v42, v44): a ida e a volta da dupla escuta e a tecla A/B passam pelos ganchos da C; e
# (v49) a chamada que apaga a luz, pelo gancho que a deixa acesa no espectro
previsto_tripla = []
for sitio, era, gancho, oque in montar.CHAMADAS_LIVRE:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 4]) == montar.monta_call(sitio, era)
          and bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S[gancho]))
    print(f'4r. {sitio:#x}: {era:#x} -> {gancho} ({oque}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'gancho errado em {sitio:#x} ({oque})')
    previsto_tripla.append((sitio, sitio + 3, oque))
for sitio, era, gancho, oque in montar.GOTOS_LIVRE:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 4]) == montar.monta_goto(sitio, era)
          and bytes(app[o:o + 4]) == montar.monta_goto(sitio, montar.S[gancho]))
    print(f'4r. {sitio:#x}: goto {era:#x} -> {gancho} ({oque}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'goto errado em {sitio:#x} ({oque})')
    previsto_tripla.append((sitio, sitio + 3, oque))
for sitio, era, gancho, oque in montar.CHAMADAS_NO_LUGAR:   # v50: instrucoes trocadas por chamada + nop
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + len(era)]) == era
          and bytes(app[o:o + len(era)]) == montar.monta_call(sitio, montar.S[gancho]) + montar.NOP[:len(era) - 4])
    print(f'4r. {sitio:#x}: {era.hex()} -> call {gancho} + nop ({oque}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'chamada no lugar errada em {sitio:#x} ({oque})')
    previsto_tripla.append((sitio, sitio + len(era) - 1, oque))

o = montar.SCAN_EM - montar.BASE_APP
ok = bytes(app[o:o + 4]) == montar.monta_call(montar.SCAN_EM, montar.S['gancho_scan'])
print(f'4a. gancho do scan em {montar.SCAN_EM:#x}: ' + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('gancho do scan errado')

o = montar.PONTEIRO_EM - montar.BASE_APP
atual = bytes(app[o:o + len(montar.PONTEIRO_ANTES)])
ok = (bytes(app_velho[o:o + len(montar.PONTEIRO_ANTES)]) == montar.PONTEIRO_ANTES
      and atual == montar.monta_ponteiro())
print(f'4b. ponteiro da tabela em {montar.PONTEIRO_EM:#x}: de fabrica "r0 = 13368; r5 = r6 + r0", agora '
      f'"call menu_abre ({montar.S["menu_abre"]:#x}); r5 = r0" (v53: a tabela dos grupos, no .livre): '
      + ('ok' if ok else f'FALHOU ({atual.hex()})'))
if not ok:
    erros.append('ponteiro da tabela errado')

# 5. nada escrito fora dos trechos previstos - e nada em area protegida
previsto = [(montar.PONTEIRO_EM, montar.PONTEIRO_EM + len(montar.PONTEIRO_ANTES) - 1, 'ponteiro da tabela'),
            *[(s_, s_ + 5, 'menu do radio: a tabela') for s_, _ in montar.RADIO_TABELA_EM],
            *[(s_, s_ + 3, 'menu do radio: o + 0 do SSB') for s_, _ in montar.RADIO_SSB_EM],
            (montar.RADIO_CONTA_EM[0], montar.RADIO_CONTA_EM[0] + 3, 'menu do radio: a contagem das pastas'),
            *[(s_, s_ + 1, 'menu do radio: a contagem') for s_, _, _, _ in montar.RADIO_CONTA],
            (montar.CONTAGEM_EM, montar.CONTAGEM_EM + len(montar.CONTAGEM_ANTES) - 1, 'contagem')]
previsto += [(e, e + len(v), f'texto {v}') for e, v, _ in montar.TEXTOS]
previsto += [(sitio, sitio + 3, 'setas') for sitio, _ in (montar.SETAS if montar.SETAS_INVERTIDAS else ())]
previsto += [(montar.GANCHO_EM, montar.GANCHO_EM + 3, 'gancho')]
previsto += [(montar.SCAN_EM, montar.SCAN_EM + 3, 'gancho do scan')]
previsto += previsto_tripla
# v173: as rotinas de fabrica que desenham o radio, trocadas inteiras por um goto para o gancho
for entrada, antes, nova, oque in montar.RADIO_B_FUNCOES:
    o = entrada - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 4]) == antes
          and bytes(app[o:o + 4]) == montar.monta_goto(entrada, montar.S[nova]))
    print(f'4h. radio {entrada:#x} trocada por {nova} ({oque}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'rotina do radio mal trocada em {entrada:#x}')
previsto += [(e, e + 3, 'radio') for e, _, _, _ in montar.RADIO_B_FUNCOES]
if montar.ESPECTRO_TECLAS:
    o = montar.ESPECTRO_EM - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 4]) == montar.ESPECTRO_ANTES
          and bytes(app[o:o + 4]) == montar.monta_call(montar.ESPECTRO_EM, montar.S['gancho_tecla_espectro']))
    print(f'4h. gancho das teclas do espectro em {montar.ESPECTRO_EM:#x}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append('gancho das teclas do espectro errado')
    previsto += [(montar.ESPECTRO_EM, montar.ESPECTRO_EM + 3, 'gancho das teclas do espectro')]
    for sitio, era, gancho, oque in montar.ESPECTRO_CHAMADAS:
        o = sitio - montar.BASE_APP
        ok = (bytes(app_velho[o:o + 4]) == montar.monta_call(sitio, era)
              and bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S[gancho]))
        print(f'4h. espectro {sitio:#x}: {era:#x} -> {gancho} ({oque}): ' + ('ok' if ok else 'FALHOU'))
        if not ok:
            erros.append(f'chamada do espectro errada em {sitio:#x}')
    for entrada, antes, nova, oque in montar.ESPECTRO_FUNCOES:
        o = entrada - montar.BASE_APP
        ok = (bytes(app_velho[o:o + 4]) == antes
              and bytes(app[o:o + 4]) == montar.monta_goto(entrada, montar.S[nova]))
        print(f'4h. espectro {entrada:#x} trocada por {nova} ({oque}): ' + ('ok' if ok else 'FALHOU'))
        if not ok:
            erros.append(f'rotina do espectro mal trocada em {entrada:#x}')
    # v41, o espectro na tela B: as chamadas e as rotinas trocadas que vao para o .livre.
    for sitio, era, gancho, oque in montar.ESPECTRO_B_CHAMADAS:
        o = sitio - montar.BASE_APP
        ok = (bytes(app_velho[o:o + 4]) == montar.monta_call(sitio, era)
              and bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S[gancho]))
        print(f'4h. espectro B {sitio:#x}: {era:#x} -> {gancho} ({oque}): ' + ('ok' if ok else 'FALHOU'))
        if not ok:
            erros.append(f'chamada do espectro B errada em {sitio:#x}')
    for entrada, antes, nova, oque in montar.ESPECTRO_B_FUNCOES:
        o = entrada - montar.BASE_APP
        ok = (bytes(app_velho[o:o + 4]) == antes
              and bytes(app[o:o + 4]) == montar.monta_goto(entrada, montar.S[nova]))
        print(f'4h. espectro B {entrada:#x} trocada por {nova} ({oque}): ' + ('ok' if ok else 'FALHOU'))
        if not ok:
            erros.append(f'rotina do espectro B mal trocada em {entrada:#x}')
    previsto += [(s, s + 3, 'espectro B') for s, _, _, _ in montar.ESPECTRO_B_CHAMADAS]
    previsto += [(e, e + 3, 'espectro B') for e, _, _, _ in montar.ESPECTRO_B_FUNCOES]
    previsto += [(s, s + 3, 'espectro') for s, _, _, _ in montar.ESPECTRO_CHAMADAS]
    previsto += [(e, e + 3, 'espectro') for e, _, _, _ in montar.ESPECTRO_FUNCOES]
    # Os enderecos que os ganchos do espectro usam, tirados das instrucoes do firmware que os usam
    # (o "rX = imm32" de cada uma, mais o deslocamento com que ela acessa), nunca digitados.
    for nome, instrucao, soma in (('ESPECTRO_ESTADO', 0x01E4AEAE, 0), ('ESP_BRUTO', 0x01E4AECA, 0),
                                  ('ESP_MIN', 0x01E4ADA2, 0), ('ESP_MAX', 0x01E4AE80, 0),
                                  ('ESP_INDICE', 0x01E4AE4A, 0), ('ESP_PASSO', 0x01E4AE66, 0),
                                  ('ESP_FREQ', 0x01E4AA68, 0), ('ESP_PICO_FREQ', 0x01E4AA68, 4),
                                  ('ESP_CENTRO', 0x01E4AA68, 8), ('ESP_FIM', 0x01E4AA68, 12),
                                  ('ESP_INICIO', 0x01E4AA68, 16), ('ALTURAS', 0x01E4AD8E, 3739),
                                  ('CFG_PONTOS', 0x01E4A9C2, 4), ('CFG_PASSO', 0x01E4A99C, 8),
                                  ('CFG_FILTRO', 0x01E4A99C, 16), ('ESP_PEDACO', 0x01E4B422, 23),
                                  ('CFG_LINHA', 0x01E4B974, 21), ('ESP_LINHA', 0x01E4B94A, 0)):
        no_c, no_firmware = define(nome), imediato(instrucao) + soma
        ok = no_c == no_firmware
        print(f'4f. {nome} = {no_c:#x}, o firmware usa {no_firmware:#x} ({instrucao:#x} + {soma}): '
              + ('ok' if ok else 'FALHOU'))
        if not ok:
            erros.append(f'{nome} nao e o endereco que o firmware usa')
for sitio, oque in montar.REALCE_SITIOS_GANCHO:
    o = sitio - montar.BASE_APP
    ok = bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S['gancho_envia'])
    print(f'4e. gancho do realce em {sitio:#x} ({oque.split(",")[0]}): '
          + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'gancho do realce errado em {sitio:#x}')
previsto += [(e, e + 3, 'gancho do realce') for e, _ in montar.REALCE_SITIOS_GANCHO]
for sitio, oque in montar.LIMPA_SITIOS:
    o = sitio - montar.BASE_APP
    ok = bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S['gancho_limpa'])
    print(f'4e. gancho da limpeza em {sitio:#x} ({oque.split(":")[0]}): '
          + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'gancho da limpeza errado em {sitio:#x}')
previsto += [(e, e + 3, 'gancho da limpeza') for e, _ in montar.LIMPA_SITIOS]

# 4f. os enderecos que o gancho le sao os que a janela() grava - tirados das PROPRIAS instrucoes
# dela no firmware de fabrica, nunca convertidos a mao. Na v15 eles foram convertidos errado do
# decimal do objdump (0x40 a menos) e o gancho lia tres variaveis alheias.
for nome, instrucao, papel in (('JAN_Y0', 0x01E3AD3E, 'y0'), ('JAN_Y1', 0x01E3AD5E, 'y1'),
                               ('JAN_LINHA', 0x01E3AD6E, 'bytes por linha'),
                               ('VIDEO', 0x01E3AD86, 'buffer de video')):
    no_c, no_firmware = define(nome), imediato(instrucao)
    ok = no_c == no_firmware
    print(f'4f. {nome} = {no_c:#x}, a janela() usa {no_firmware:#x} ({papel}, '
          f'{instrucao:#x}): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'{nome} nao e o endereco que a janela() usa')

# 4g. todo call/goto do codigo novo vai para dentro dele mesmo ou para uma rotina do firmware
# declarada em FIRMWARE() no bancos.c. As rotinas viraram simbolos absolutos e a chamada e
# relativa, resolvida pelo linker: aqui o destino de cada uma e recalculado do proprio deslocamento
# que esta nos bytes (com ou sem rotulo no desmontado), e chamada por registrador e recusada,
# porque o destino dela nao se confere. E nada do .text nem do .livre chama o .vozes: o que roda na
# partida, no cabo, nos menus e na tela principal nunca chega ao espaco que era das vozes. Os desvios
# da tela B voltam para dentro da rotina de fabrica, logo depois dos bytes cobertos; esse goto e
# conferido na 4m.
voltas = {e + len(c) for e, c, _, _, _ in montar.TELA_DESVIOS}
usadas, estranhas = {}, []
desmontado = open(os.path.join(os.path.dirname(codigo), 'bancos.dis'), encoding='utf-8',
                  errors='replace').read().splitlines()


def faixas_de_codigo(elf):
    """[inicio, fim) de cada funcao do ELF (simbolo FUNC com tamanho, da .symtab). O desmontado le
    tudo como instrucao, e a .rodata do tela.o fica intercalada com o codigo na faixa .livre (o
    linker poe as secoes na ordem do arquivo): uma cadeia como "\\x85\\x86\\x87" sai como um goto."""
    return [(valor, valor + tamanho) for _, valor, tamanho, tipo in simbolos_do_elf(elf) if tipo == 2 and tamanho]


# o codigo: as funcoes em C e os desvios em assembly da tela B (sem tamanho no ELF; a 4m os confere
# byte a byte: a ida, o caminho de fabrica com os bytes cobertos e o goto de volta)
codigo_em = faixas_de_codigo(os.path.splitext(codigo)[0] + '.elf')
codigo_em += [(montar.S[d], montar.S[d + '_fabrica'] + 4 + len(c) + 4) for _, c, d, _, _ in montar.TELA_DESVIOS]
codigo_em.append((montar.S[montar.AJUSTES_FABRICA[0]], montar.S[montar.AJUSTES_FABRICA[0]] + 8))
for linha in desmontado:
    m = re.match(r'\s*([0-9a-f]+):\s+((?:[0-9a-f]{2} )+)\s*(call|goto)\s+(\S+)', linha)
    if not m:
        continue
    onde, tam, alvo = int(m.group(1), 16), len(m.group(2).split()), m.group(4)
    if not any(a <= onde < b for a, b in codigo_em):
        continue                                        # dado (.rodata) lido como instrucao
    if not re.fullmatch(r'-?\d+', alvo):
        estranhas.append(f'{onde:#x} {m.group(3)} {alvo} (por registrador)')
        continue
    destino = onde + tam + int(alvo)
    if (no_texto(destino) or na_livre(destino) or nos_caminhos(destino)
            or (na_livre(onde) and destino in voltas)):
        continue
    if destino in declaradas:
        usadas[declaradas[destino]] = usadas.get(declaradas[destino], 0) + 1
    else:
        estranhas.append(f'{onde:#x} {m.group(3)} -> {destino:#x} (fora do codigo e nao declarado)')
print(f'4g. chamadas ao firmware: {sum(usadas.values())}, todas para enderecos declarados '
      f'({len(usadas)} rotinas): ' + ('ok' if not estranhas else 'FALHOU'))
for e in estranhas:
    print('    ' + e)
    erros.append('chamada com destino nao conferido: ' + e)

# 4m. a tela B. Cada uma das treze entradas tem de fabrica os bytes que o montar cobre e, remendada,
# um goto para o desvio dela. E o desvio, no .livre, e exatamente: guarda rets e r0..r3 (10 04 60 04,
# as formas de 0x01E3C290 e 0x01E51358), chama o gancho em C, desvia para o caminho de fabrica se ele
# devolver 0 (00 43: "if (r0 == 0) goto" 6 adiante), senao restaura (40 04 88 04) e volta (80 00). O
# caminho de fabrica restaura, refaz os bytes cobertos, iguais aos de fabrica, e desvia de volta para
# logo depois deles na rotina.
problemas = []
for entrada, cobertos, desvio, gancho, oque in montar.TELA_DESVIOS:
    o, d = entrada - montar.BASE_APP, montar.S[desvio]
    v, fab = d - livre_em, montar.S[desvio + '_fabrica'] - livre_em
    volta = montar.S[desvio + '_fabrica'] + 4 + len(cobertos)
    certo = (bytes(app_velho[o:o + len(cobertos)]) == cobertos
             and bytes(app[o:o + 4]) == montar.monta_goto(entrada, d) and na_livre(d)
             and tela[v:v + 4] == bytes.fromhex('10046004')
             and tela[v + 4:v + 8] == montar.monta_call(d + 4, montar.S[gancho])
             and tela[v + 8:v + 16] == bytes.fromhex('0043400488048000') and fab == v + 16
             and tela[fab:fab + 4] == bytes.fromhex('40048804')
             and tela[fab + 4:fab + 4 + len(cobertos)] == cobertos
             and tela[fab + 4 + len(cobertos):fab + 8 + len(cobertos)] == montar.monta_goto(volta, entrada + len(cobertos)))
    if not certo:
        problemas.append(f'{entrada:#x} ({oque}) -> {desvio} -> {gancho}')
print(f'4m. tela B: {len(montar.TELA_DESVIOS)} desvios de entrada, bytes de fabrica, goto, desvio e volta '
      'conferidos byte a byte: ' + ('ok' if not problemas else 'FALHOU'))
for p_ in problemas:
    print('    ' + p_)
    erros.append('desvio da tela B errado: ' + p_)
# Os ajustes do radio de fabrica chamados como rotina (radio_ajustes_fabrica): exatamente os bytes que
# o desvio dela cobre e um goto para logo depois deles. E as chamadas trocadas (ENVIA_SITIOS), todas
# antes chamadas do envia() de fabrica, e as que viram nop (NOP_SITIOS).
nome_fab, entrada_fab = montar.AJUSTES_FABRICA
cobertos_fab = next(c for e, c, _, _, _ in montar.TELA_DESVIOS if e == entrada_fab)
c = montar.S[nome_fab]
v = c - livre_em
certo = (na_livre(c) and tela[v:v + len(cobertos_fab)] == cobertos_fab
         and tela[v + len(cobertos_fab):v + len(cobertos_fab) + 4]
         == montar.monta_goto(c + len(cobertos_fab), entrada_fab + len(cobertos_fab)))
for sitio, gancho, _ in montar.ENVIA_SITIOS:
    o = sitio - montar.BASE_APP
    certo = (certo and bytes(app_velho[o:o + 4]) == montar.monta_call(sitio, montar.ENVIA_ERA)
             and bytes(app[o:o + 4]) == montar.monta_call(sitio, montar.S[gancho]))
for sitio, _ in montar.NOP_SITIOS:
    o = sitio - montar.BASE_APP
    certo = (certo and bytes(app_velho[o:o + 4]) == montar.monta_call(sitio, montar.ENVIA_ERA)
             and bytes(app[o:o + 4]) == montar.NOP)
print(f'4m. {nome_fab}: os {len(cobertos_fab)} bytes de fabrica e o goto para {entrada_fab + len(cobertos_fab):#x}; '
      f'{len(montar.ENVIA_SITIOS)} chamadas do envia() trocadas pelos ganchos e {len(montar.NOP_SITIOS)} por nop: '
      + ('ok' if certo else 'FALHOU'))
if not certo:
    erros.append('radio_ajustes_fabrica ou chamada trocada errados')
previsto_tela = [(e, e + 3, 'tela B') for e, _, _, _, _ in montar.TELA_DESVIOS]
previsto_tela += [(s_, s_ + 3, o_) for s_, _, o_ in montar.ENVIA_SITIOS]
previsto_tela += [(s_, s_ + 3, o_) for s_, o_ in montar.NOP_SITIOS]

# 4q. as esperas da troca de banda do radio (v40): os 4 "r0 = 750" de fabrica viram "r0 = 125".
ok = all(bytes(app_velho[e - montar.BASE_APP:e - montar.BASE_APP + 4]) == montar.ESPERA_ANTES
         and bytes(app[e - montar.BASE_APP:e - montar.BASE_APP + 4]) == montar.ESPERA_NOVA
         for e in montar.ESPERAS_RADIO)
print(f'4q. as {len(montar.ESPERAS_RADIO)} esperas da troca de banda do radio: de 1,5 s para 0,25 s: '
      + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('esperas da troca de banda do radio erradas')
previsto_tela += [(e, e + 3, 'espera da troca de banda') for e in montar.ESPERAS_RADIO]

# 4s. o editor de nome so com ABC e 123 (v52): o "r0 = 0" da tecla # vira "r0 = 1". As duas chamadas da
# ROM no get do CH-NAME (o tamanho e a copia do nome) estao na 4r, com as outras chamadas trocadas.
for sitio, antes, depois, oque in montar.EDITOR_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
    print(f'4s. editor de nome {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'editor de nome: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'editor de nome: ' + d_) for s_, a_, _, d_ in montar.EDITOR_REMENDOS]
# 4u. a NOISE GATE (v100): na carga dos ajustes da partida, o "r1 = 0" da conferencia do 0x14BDD vira nop;
# e (v111) o 'W' do bloco 0x9000 pelo cabo copia 32 B, nao 39, na 2a metade.
for sitio, antes, depois, oque in montar.AJUSTES_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
    print(f'4u. ajustes {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'ajustes: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'ajustes: ' + d_) for s_, a_, _, d_ in montar.AJUSTES_REMENDOS]
# v213: os nomes do Bluetooth, um por KEYPAD: 6 letras cada, na ordem do teclado.h, sobre as 13 da flash, que a partida leva
# para a mesma RAM de onde o anuncio agora sai (o "r0 = r3 + 316" do 0x01E56C06, com o r3 em 0x7030)
o, c = 0x01E600F4 - montar.BASE_APP, 0x01E56C00 - montar.BASE_APP
nome = bytes(app[o:o + 14])
nosso_bin = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'build', 'bancos.bin'), 'rb').read()
ok = (nome == b'BJ8300-TEMPRA\0' and nosso_bin.count(b'BJ8300HF123DBJ7800') == 1
      and bytes(app[c:c + 12]) == bytes(app_velho[c:c + 12]) == bytes.fromhex('c8fff400e601' '00e13c31' '8116'))
print('4j. Bluetooth: o nome de cada KEYPAD, BJ8300-, HF123D- e BJ7800-TEMPRA, na RAM que o anuncio le: ' + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('Bluetooth: os nomes')
# 4v. o medidor S (v109): as entradas do tbh do contador lento para os tiques 4 e 5 vao da do fim do laco
# a do medidor, a mesma dos tiques 3 e 8 (e a do 3 continua 0x0120).
for sitio, antes, depois, oque in montar.SINAL_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
          and (sitio < 0x01E46A40 or bytes(app[0x01E46A3E - montar.BASE_APP:0x01E46A40 - montar.BASE_APP]) == depois))
    print(f'4v. laco do sinal {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'laco do sinal: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'laco do sinal: ' + d_) for s_, a_, _, d_ in montar.SINAL_REMENDOS]
# 4y. as teclas da busca (v168): a entrada do * curto (23) no tbh das teclas do modo 3 passa a ser a da parada, a
# mesma da entrada seguinte, a do # curto (24), que fica como de fabrica.
for sitio, antes, depois, oque in montar.TECLAS_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
          and bytes(app_velho[o + 2:o + 4]) == depois == bytes(app[o + 2:o + 4]))
    print(f'4y. teclas {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'teclas: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'teclas: ' + d_) for s_, a_, _, d_ in montar.TECLAS_REMENDOS]
# 4y. as teclas a mais do KSUN HF123D (v207) e do BJ-7800 (v210): as tres posicoes da matriz sao as unicas vazias dela,
# os codigos novos sao os do teclado.h, a entrada do evento 30 vai ao mesmo ponto que a do EXIT sem digitos alcanca - o
# "r0 = 1" logo antes da troca de lado (AB_EM) -, e a do 26, que so bipava, ao tecla_banda (banda.c), que chama a
# banda_proxima e segue para o fim dos eventos que ja bipam. As duas o tbh soma a partir de 0x01E4BE2A.
teclado_h = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'teclado.h'), encoding='utf-8').read()
cruas = [int(re.search(r'#define %s\s+(\d+)u' % n, teclado_h)[1]) for n in ('TECLA_AB', 'TECLA_BANDA', 'TECLA_VM')]
matriz = [app_velho[montar.MATRIZ - montar.BASE_APP + 4 * k] for k in range(20)]
matriz_nova = [app[montar.MATRIZ - montar.BASE_APP + 4 * k] for k in range(20)]
ok = (sorted(matriz) == list(range(1, 18)) + [255] * 3 and matriz[0] == matriz[1] == matriz[7] == 255
      and matriz_nova == cruas[:2] + matriz[2:7] + cruas[2:] + matriz[8:] and cruas == [18, 20, 19])
alvo = 0x01E4BE2A + 2 * struct.unpack_from('<H', app, 0x01E4BE62 - montar.BASE_APP)[0]
ok = ok and alvo == montar.AB_EM - 2 and 0x01E4BE62 == montar.TBH_TELA + 2 * (30 - 2)
o = montar.TBH_BANDA - montar.BASE_APP
alvo = montar.TBH_TELA + 2 * struct.unpack_from('<H', app, o)[0]
ok = (ok and bytes(app_velho[o:o + 4]) == montar.TBH_BANDA_ERA * 2 and bytes(app[o + 2:o + 4]) == montar.TBH_BANDA_ERA
      and alvo == montar.S['tecla_banda']
      and bytes(app[alvo - montar.BASE_APP:alvo - montar.BASE_APP + 8])
      == montar.monta_call(alvo, montar.S['banda_proxima']) + montar.monta_goto(alvo + 4, 0x01E4D5A0))
ok = ok and all(bytes(app_velho[s_ - montar.BASE_APP:s_ - montar.BASE_APP + len(a_)]) == a_
                and bytes(app[s_ - montar.BASE_APP:s_ - montar.BASE_APP + len(n_)]) == n_
                for s_, a_, n_, _ in montar.KSUN_REMENDOS)
print('4y. as teclas do KSUN HF123D e do BJ-7800: a A/B, a VFO/MR e a BAND nas posicoes vazias da matriz, o evento 30 na '
      'troca de vigia e o 26 na BAND: '
      + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('teclado do KSUN HF123D e do BJ-7800: remendo errado')
previsto_tela += [(s_, s_ + len(a_) - 1, 'teclas: ' + d_) for s_, a_, _, d_ in montar.KSUN_REMENDOS]
previsto_tela += [(montar.TBH_BANDA, montar.TBH_BANDA + 1, 'teclas: a acao 26, a BAND')]
# 4y. as laterais no QUICK ACCESS (v198): o "r1 = n" do evento fixo do valor acima de 7 vira "r1 = 33", e o "if (r0 > 7)"
# (ou "<= 7") de fabrica logo depois fica.
for sitio, antes, depois, seguinte, oque in montar.LATERAIS_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
          and bytes(app_velho[o + 2:o + 6]) == seguinte == bytes(app[o + 2:o + 6]))
    print(f'4y. laterais {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'laterais: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'laterais: ' + d_) for s_, a_, _, _, d_ in montar.LATERAIS_REMENDOS]
# 4w. o barramento do BK4819 (v125): as esperas de cada bit da escrita e da leitura vao de 7 a 1, e cada sitio e
# o "r0 = 7" logo antes de uma chamada a espera 0x01E38554 (a instrucao seguinte, "call", de 4 bytes).
for sitio, antes, depois, oque in montar.BARRAMENTO_REMENDOS:
    o = sitio - montar.BASE_APP
    ok = (bytes(app_velho[o:o + len(antes)]) == antes and bytes(app[o:o + len(antes)]) == depois
          and app_velho[o + 2:o + 4] == app[o + 2:o + 4] and app_velho[o + 3] == 0xEA)
    print(f'4w. barramento {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'barramento: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'barramento: ' + d_) for s_, a_, _, d_ in montar.BARRAMENTO_REMENDOS]
# 4x. a serial do cabo (v157 a 115200, v160 a 460800): o "r0 = 0xE100" de antes da ligacao da UART na partida vira o
# "r0 = imediato" da mesma forma que a fabrica usa ao entrar no modo UPDATE (o 0x1C200, que fica), com o valor de
# montar.SERIAL_BAUD, e a chamada seguinte continua sendo a da ligacao.
for sitio, antes, depois, oque in montar.SERIAL_REMENDOS:
    o, u = sitio - montar.BASE_APP, montar.SERIAL_UPDATE_EM - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 4]) == antes and bytes(app[o:o + 4]) == depois
          and montar.imediato_rotacionado(antes) == 57600 and montar.imediato_rotacionado(depois) == montar.SERIAL_BAUD
          and bytes(app_velho[u:u + 4]) == bytes(app[u:u + 4]) and bytes(app[u:u + 2]) == depois[:2]
          and montar.imediato_rotacionado(app[u:u + 4]) == 115200
          and bytes(app[o + 4:o + 8]) == bytes(app_velho[o + 4:o + 8]) == montar.monta_call(sitio + 4, montar.SERIAL_LIGA)
          and bytes(app[u + 4:u + 8]) == montar.monta_call(montar.SERIAL_UPDATE_EM + 4, montar.SERIAL_LIGA))
    print(f'4x. serial {sitio:#x}: {oque}, na forma do modo UPDATE em {montar.SERIAL_UPDATE_EM:#x}, que fica a 115200: '
          + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'serial: remendo errado em {sitio:#x}')
previsto_tela += [(s_, s_ + len(a_) - 1, 'serial: ' + d_) for s_, a_, _, d_ in montar.SERIAL_REMENDOS]
# v178: sem remendo, a partida liga o cabo a 57600, com os bytes de fabrica, e a entrada do UPDATE segue a 115200; a
# troca para o CABLE SPEED (bancos.c, cabo_vigia) chama as duas rotinas da entrada do UPDATE.
if not montar.SERIAL_REMENDOS:
    o, u = montar.SERIAL_EM - montar.BASE_APP, montar.SERIAL_UPDATE_EM - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 8]) == bytes(app[o:o + 8])
          and bytes(app[o:o + 4]) == montar.SERIAL_FABRICA and montar.imediato_rotacionado(app[o:o + 4]) == 57600
          and bytes(app[o + 4:o + 8]) == montar.monta_call(montar.SERIAL_EM + 4, montar.SERIAL_LIGA)
          and bytes(app_velho[u:u + 8]) == bytes(app[u:u + 8]) and montar.imediato_rotacionado(app[u:u + 4]) == 115200
          and bytes(app[u - 4:u]) == montar.monta_call(montar.SERIAL_UPDATE_EM - 4, 0x01E433A0))
    print(f'4x. serial {montar.SERIAL_EM:#x}: a partida a 57600 de fabrica, e a entrada do UPDATE '
          f'({montar.SERIAL_UPDATE_EM - 4:#x}: fecha, liga a 115200) intacta: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append('serial: a partida ou a entrada do UPDATE mudou')
# 4z. a fila do BLE (v180): o "r0 = 247" do MTU vira "r0 = 23" na abertura da fila (o comando 7 da biblioteca, o
# ATT_SEND_INIT), e o resto dela segue de fabrica: o buffer de 947 B em 0x13BC4 (que a biblioteca parte em 188 B de
# controle, o MTU e a fila) e a chamada dos comandos.
for sitio, antes, depois, oque in montar.BLE_REMENDOS:
    o, c = sitio - montar.BASE_APP, montar.BLE_FILA_EM - montar.BASE_APP
    ok = (bytes(app_velho[o:o + 2]) == antes and bytes(app[o:o + 2]) == depois
          and bytes(app_velho[o + 2:c + 4]) == bytes(app[o + 2:c + 4])
          and bytes(app[o + 2:o + 6]) == bytes.fromhex('44f0b303')
          and bytes(app[o + 8:c]) == bytes.fromhex('c3ffc43b0100' '4027' '4124' '8420')
          and bytes(app[c:c + 4]) == montar.monta_call(montar.BLE_FILA_EM, montar.BLE_FILA_COMANDO))
    print(f'4z. bluetooth {sitio:#x}: {oque} (947 - 188 - 23): ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'bluetooth: remendo errado em {sitio:#x}')
# e a resposta (9 B) com o retrato da tela atras (o tamanho do retrato.h, mais o cabecalho e as somas, em pedacos de
# 20) cabem nela de uma vez, cada notificacao com os 6 B que a biblioteca poe nela
tamanho = re.search(r'#define RETRATO_TAMANHO\s*\(([^)]*)\)', open(os.path.join(
    os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'retrato.h'), encoding='utf-8').read())[1]
retrato = 5 + sum(map(int, re.findall(r'(\d+)u', tamanho))) + 2
ocupa = 9 + 6 + retrato + 6 * -(-retrato // 20)
ok = ocupa <= 947 - 188 - 23 and ocupa > 947 - 188 - 247
print(f'4z. bluetooth: a resposta e o retrato ({retrato} B) ocupam {ocupa} B da fila: cabem nos 736, nao cabiam nos '
      '512: ' + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('bluetooth: o retrato nao cabe na fila do BLE')
previsto_tela += [(s_, s_ + len(a_) - 1, 'bluetooth: ' + d_) for s_, a_, _, d_ in montar.BLE_REMENDOS]
# v65: o ponteiro da tecla 0 do editor: de fabrica o da sequencia original, remendado o da nossa, que
# tem de estar no .livre e trazer o espaco primeiro e o 0 no fim. v86: o do bloco do microfone, o
# gancho_mic, tambem no .livre.
for sitio, era, simbolo, oque in montar.PONTEIROS_LIVRE:
    o = sitio - montar.BASE_APP
    novo = montar.S[simbolo]
    ok = (struct.unpack_from('<I', app_velho, o)[0] == era and struct.unpack_from('<I', app, o)[0] == novo
          and montar.LIVRE <= novo < montar.LIVRE_FIM
          and (simbolo != 'tecla_zero' or app[novo - montar.BASE_APP:].split(b'\0', 1)[0] == b' -/=+@()*#0'))
    print(f'4s. {sitio:#x}: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append(f'ponteiro errado em {sitio:#x}')
previsto_tela += [(s_, s_ + 3, d_) for s_, _, _, d_ in montar.PONTEIROS_LIVRE]

# 4t. o EXIT dos grupos do menu (v53): no sitio, de fabrica os bytes cobertos e, remendado, um goto para
# o desvio; o desvio, no .livre, e exatamente o da 4m com "goto feito" no lugar do rts: guarda rets e
# r0..r3, chama o gancho, desvia para o caminho de fabrica se ele devolver 0 (00 44: 8 adiante), senao
# restaura e segue para onde a saida de fabrica tambem termina; o caminho de fabrica restaura, refaz os
# bytes cobertos e volta para logo depois deles.
for sitio, cobertos, desvio, gancho, feito, oque in montar.MENU_DESVIOS:
    o, d = sitio - montar.BASE_APP, montar.S[desvio]
    v, fab = d - livre_em, montar.S[desvio + '_fabrica'] - livre_em
    volta = montar.S[desvio + '_fabrica'] + 4 + len(cobertos)
    certo = (bytes(app_velho[o:o + len(cobertos)]) == cobertos
             and bytes(app[o:o + 4]) == montar.monta_goto(sitio, d) and na_livre(d)
             and tela[v:v + 4] == bytes.fromhex('10046004')
             and tela[v + 4:v + 8] == montar.monta_call(d + 4, montar.S[gancho])
             and tela[v + 8:v + 14] == bytes.fromhex('004440048804')
             and tela[v + 14:v + 18] == montar.monta_goto(d + 14, feito) and fab == v + 18
             and tela[fab:fab + 4] == bytes.fromhex('40048804')
             and tela[fab + 4:fab + 4 + len(cobertos)] == cobertos
             and tela[fab + 4 + len(cobertos):fab + 8 + len(cobertos)] == montar.monta_goto(volta, sitio + len(cobertos)))
    print(f'4t. {sitio:#x} -> {desvio} -> {gancho}, resolvido segue para {feito:#x} ({oque}): '
          + ('ok' if certo else 'FALHOU'))
    if not certo:
        erros.append(f'desvio errado em {sitio:#x} ({oque})')
previsto_tela += [(s_, s_ + 3, o_) for s_, _, _, _, _, o_ in montar.MENU_DESVIOS]

# 4n. o codigo novo nao tem dados em RAM (.data, .bss): nao ha RAM nossa, e o bancos.ld so poe codigo e
# tabelas na flash. Uma variavel global sem const viraria uma dessas secoes e cairia num lugar qualquer.
elf_bytes = open(os.path.splitext(codigo)[0] + '.elf', 'rb').read()
shoff = struct.unpack_from('<I', elf_bytes, 0x20)[0]
tam_sh, n_sh, i_nomes = struct.unpack_from('<HHH', elf_bytes, 0x2E)
cab = [struct.unpack_from('<10I', elf_bytes, shoff + i * tam_sh) for i in range(n_sh)]
nome_de = lambda i: elf_bytes[cab[i_nomes][4] + i:elf_bytes.index(b'\0', cab[i_nomes][4] + i)].decode()
em_ram = [nome_de(c[0]) for c in cab if nome_de(c[0]).startswith(('.data', '.bss', '.sdata', '.sbss')) and c[5]]
print('4n. nenhuma secao de dados em RAM no ELF: ' + ('ok' if not em_ram else 'FALHOU ' + ', '.join(em_ram)))
if em_ram:
    erros.append('secao em RAM no codigo novo: ' + ', '.join(em_ram))

# 4i. a seta do espectro faz a MESMA retomada do firmware. Os quatro passos sao tirados dos bytes
# do firmware de fabrica (o bloco 0x01E4AEFC..0x01E4AF10, que roda quando o sinal achado cai, e a
# chamada do proximo ponto em 0x01E4AF86, para onde ele desvia), nunca digitados: cada call tem de
# ir para uma rotina declarada em FIRMWARE() com o r0 da instrucao logo antes. Depois, o gancho tem
# de fazer as mesmas chamadas, com os mesmos r0, na mesma ordem, e a variavel de estado que ele
# zera tem de ser a que o firmware zera (r6 do proprio tratador, 0x01E4AEAE).
if montar.ESPECTRO_TECLAS:
    retomada = []
    for chamada, r0_em in ((0x01E4AF00, 0x01E4AEFC), (0x01E4AF06, 0x01E4AF04),
                           (0x01E4AF0C, 0x01E4AF0A), (0x01E4AF86, None)):
        o = chamada - montar.BASE_APP
        alvo = next((a for a in declaradas if bytes(app_velho[o:o + 4]) == montar.monta_call(chamada, a)),
                    None)
        r0 = next((v for v in range(256) if r0_em and
                   bytes(app_velho[r0_em - montar.BASE_APP:r0_em - montar.BASE_APP + 2])
                   == montar.monta_imm8(0, v)), None)
        retomada.append((r0, alvo))
    no_gancho, r0, dentro = [], None, False
    for linha in desmontado:
        if re.match(r'^[^.\s]\S*:$', linha.strip()):    # rotulo de funcao; ".GJTIS..." e tabela de salto local
            dentro = linha.strip() == 'gancho_tecla_espectro:'
            continue
        m = re.match(r'\s*([0-9a-f]+):\s+((?:[0-9a-f]{2} )+)\s*(.*)$', linha)
        if not dentro or not m:
            continue
        texto = m.group(3).strip()
        v = re.match(r'r0 = (\d+)$', texto)
        if v:
            r0 = int(v.group(1))
        c = re.match(r'call (-?\d+)', texto)
        if c:
            no_gancho.append((r0, int(m.group(1), 16) + len(m.group(2).split()) + int(c.group(1))))
            r0 = None
    # O proximo ponto passa pelo gancho_avanca (sub-pontos), no firmware remendado e no gancho: a
    # retomada esperada e a de fabrica com a quarta chamada no lugar dele, e o sitio 0x01E4AF86 tem
    # de estar trocado por ele (conferido acima, na lista das chamadas do espectro).
    esperada = retomada[:3] + [(None, montar.S['gancho_avanca'])]
    o = 0x01E4AF86 - montar.BASE_APP
    estado = imediato(0x01E4AEAE)
    ok = (None not in [a for _, a in retomada] and declaradas.get(retomada[3][1]) == 'ESPECTRO_AVANCA'
          and bytes(app[o:o + 4]) == montar.monta_call(0x01E4AF86, montar.S['gancho_avanca'])
          and any(no_gancho[i:i + 4] == esperada for i in range(len(no_gancho)))
          and define('ESPECTRO_ESTADO') == estado)
    print('4i. seta do espectro = retomada do firmware: '
          + ', '.join(f"{declaradas.get(a, hex(a or 0))}({'' if v is None else v})" for v, a in retomada)
          + ' (o ultimo pelo gancho_avanca)'
          + f', estado em {estado:#x}: ' + ('ok' if ok else 'FALHOU (gancho: '
                                            + ', '.join(f'{a:#x}({v})' for v, a in no_gancho) + ')'))
    if not ok:
        erros.append('a seta do espectro nao repete a retomada do firmware')


def imediato16(endereco):
    """O valor de 16 bits de um "rX = imm16" (4X e0 + 2 bytes) do firmware de fabrica."""
    o = endereco - montar.BASE_APP
    assert app_velho[o + 1] == 0xE0 and app_velho[o] & 0xF8 == 0x40, hex(endereco)
    return struct.unpack('<H', app_velho[o + 2:o + 4])[0]


def campo_do_item(get, campo):
    """Um campo de 32 bits do item da tabela nova cujo get e a rotina nossa dada."""
    for o in range(0, len(tabela_esperada), montar.TAM_ITEM):
        if struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO['get'])[0] == montar.S[get]:
            return struct.unpack_from('<I', tabela_esperada, o + montar.CAMPO[campo])[0]


# 4o. sem o chines (v37). O IDIOMA que o gancho da partida zera e o byte que o get do item LANGUAGE de
# fabrica le (0x01E3C9A8: "r0 = 1268; r1 = 83584; r0 = b[r1+r0]"), e o item saiu da tabela (ITENS_FORA).
idioma_get = imediato(0x01E3C9AC) + imediato16(0x01E3C9A8)
ok = (define('IDIOMA') == idioma_get and montar.LANGUAGE_ITEM in montar.ITENS_FORA
      and struct.unpack_from('<I', app_velho, montar.TABELA - montar.BASE_APP
                             + montar.LANGUAGE_ITEM * montar.TAM_ITEM + montar.CAMPO['get'])[0] == 0x01E3C9A8)
print(f"4o. IDIOMA = {define('IDIOMA'):#x}, o get do LANGUAGE le {idioma_get:#x}, e o item "
      f'{montar.LANGUAGE_ITEM} (o LANGUAGE) saiu do menu: ' + ('ok' if ok else 'FALHOU'))
if not ok:
    erros.append('IDIOMA nao e o byte do LANGUAGE, ou o item ficou no menu')


def deslocamento(endereco):
    """O deslocamento de um "rX = b[rY+imm]" (50 ee + 2 bytes: rY no nibble alto do 3o byte, rX no do
    4o, e o deslocamento nos dois nibbles baixos, o do 4o em cima) do firmware de fabrica."""
    o = endereco - montar.BASE_APP
    assert app_velho[o:o + 2] == b'\x50\xee', hex(endereco)
    return (app_velho[o + 3] & 0x0F) << 4 | app_velho[o + 2] & 0x0F


# 4p. os enderecos de RAM do radio (e do editor de nome) no telas.c (v38; na v37 seis sairam errados, lidos sem o indice
# x 2 do desmontado). Cada um e refeito dos bytes de fabrica da rotina que o le: a base carregada em
# 32 bits e o indice de 16 bits (deslocado como no acesso, h[] x 2 e [] x 4) ou o deslocamento do
# proprio acesso. O RADIO_NIVEL e o byte antes do RADIO_SINAL (0x01E451AA: r1 += -1).
radio_ram = [
    ('RADIO_BANDA', imediato(0x01E44FC8) + deslocamento(0x01E44FCE)),
    ('RADIO_MEMORIAS', imediato(0x01E449D0) + deslocamento(0x01E44AD2)),
    ('RADIO_PASSO_AM', imediato(0x01E44CBC) + deslocamento(0x01E44D22)),
    ('RADIO_PASSO_SSB', imediato(0x01E44CBC) + deslocamento(0x01E44D30)),
    ('RADIO_FAIXA_AM', imediato(0x01E45010) + imediato16(0x01E4500C)),
    ('RADIO_FREQ', imediato(0x01E449CA) + (imediato16(0x01E449C6) << 1)),
    ('RADIO_MEMORIA', imediato(0x01E449CA) + imediato16(0x01E44ADE)),
    ('RADIO_SINAL', imediato(0x01E451A0) + imediato16(0x01E4519C)),
    ('RADIO_NIVEL', imediato(0x01E451A0) + imediato16(0x01E4519C) - 1),
    ('RADIO_LARGURA', imediato(0x01E44D6E) + imediato16(0x01E44DC2)),
    ('RADIO_LNA', imediato(0x01E44D6E) + imediato16(0x01E44E4A)),
    ('RADIO_BFO', imediato(0x01E44D6E) + (imediato16(0x01E44F12) << 1)),
    ('RADIO_ITEM', imediato(0x01E49344) + (imediato16(0x01E49340) << 2)),
    ('DIGITA_MODO', imediato(0x01E49094) + imediato16(0x01E4909C)),
    ('EDITOR_MODO', imediato(0x01E48728) + imediato16(0x01E48724)),
    # v56: a tabela do menu do radio de FM e AM, que a entrada dele carrega (0x01E49026); a de SSB e CW
    # e ela + 532 (0x01E4902C), e a saida as compara (0x01E4D552, 0x01E4D55C: r6 + 5640 e r6 + 6172). Desde a v176 os
    # ajustes da banda moram nelas (radio_ajustes, radio_ajustes_ssb, que o montar.py confere)
    ('RADIO_TAB_AJUSTES', imediato(0x01E49026)),
    # v42: a dupla escuta, que o set do TDR e o WATCH mantem em 0 no SINGLE: o get do item TDR
    ('TDR', imediato(0x01E39570) + imediato16(0x01E3956C)),
    # v40, a conferencia dos ajustes do radio
    ('RADIO_MEM_FM', imediato(0x01E49186) + deslocamento(0x01E4923A)),
    ('RADIO_MEM_AM', imediato(0x01E49186) + deslocamento(0x01E491A8)),
    ('RADIO_MEM_SSB', imediato(0x01E49186) + deslocamento(0x01E491C8)),
    ('RADIO_LNA_AM', imediato(0x01E3DA1E) + deslocamento(0x01E3DA6A)),
    ('RADIO_LNA_SSB', imediato(0x01E3DCC8) + deslocamento(0x01E3DCCE)),
    # "r3 = r1 + 68" (0x01E3DB42) e "r3 = h[r3+4]" (0x01E3DB4E): o BFO do VFO e o LNA do AM + 4
    ('RADIO_BFO_VFO', imediato(0x01E3DA1E) + deslocamento(0x01E3DA6A) + 4),
    # v176: as duas pastas e a CH MEMORY do menu do radio, onde o firmware montado as poe: a previa (e o Tempra Link, que
    # desenha a tela com ela e recebe do radio o ponteiro da tabela aberta) as reconhece por esses enderecos
    ('RADIO_TAB_PASTAS', montar.S['radio_pastas']),
    ('RADIO_TAB_MEMORIAS', montar.S['radio_memorias']),
]
errados = [f'{n} {define(n):#x} (o firmware le {a:#x})' for n, a in radio_ram if define(n) != a]
print(f'4p. {len(radio_ram)} enderecos de RAM do radio refeitos dos bytes de fabrica: '
      + ('ok' if not errados else 'FALHOU ' + ', '.join(errados)))
erros += ['endereco do radio errado: ' + e for e in errados]

# 4j. roger BEEP 2 e BEEP 3. Os enderecos saem das instrucoes do firmware: a variavel e a que o get do item
# (0x01E3C91E) e a propria rotina do roger (0x01E44606) leem; a tabela do BEEP e a que o laco
# de fabrica percorre (r4 de 0x01E44614 + 2051, dois pares de tras para frente); as rotinas de tom e
# de espera sao as que o laco chama. Os dois remendos: os bytes de fabrica e os novos.
roger_get = imediato(0x01E3C922) + imediato16(0x01E3C91E)
roger_rotina = imediato(0x01E4460A) + imediato16(0x01E44606)
beep_tabela = imediato(0x01E44614) + 2051 - 6
o_laco, o_desvio = montar.ROGER_LACO_EM - montar.BASE_APP, montar.ROGER_DESVIO_EM - montar.BASE_APP
verificacoes = [
    ('ROGER e a variavel do item e da rotina', define('ROGER') == roger_get == roger_rotina),
    ('tabela do BEEP de fabrica', define('BEEP_FABRICA') == beep_tabela),
    ('TOM e a rotina que o laco chamava', bytes(app_velho[o_laco + 0xC:o_laco + 0x10])
     == montar.monta_call(montar.ROGER_LACO_EM + 0xC, declaradas_por_nome('TOM'))),
    ('ESPERA_2MS e a rotina que o laco chamava', bytes(app_velho[o_laco + 0x12:o_laco + 0x16])
     == montar.monta_call(montar.ROGER_LACO_EM + 0x12, declaradas_por_nome('ESPERA_2MS'))),
    ('so o 2 desvia antes, para o TONE1200 ("if (r0 == 2) goto 82")',
     bytes(app_velho[o_desvio - 4:o_desvio]) == bytes.fromhex('00f82904')),
    ('desvio dos valores 3 e 4', bytes(app_velho[o_desvio:o_desvio + 4]) == montar.ROGER_DESVIO_ANTES
     and bytes(app[o_desvio:o_desvio + 4]) == montar.ROGER_DESVIO_DEPOIS),
    ('laco dos tons', bytes(app_velho[o_laco:o_laco + 8]) == montar.ROGER_LACO_ANTES
     and bytes(app[o_laco:o_laco + 8]) == montar.monta_call(montar.ROGER_LACO_EM, montar.S['gancho_roger_tons'])
     + montar.monta_goto(montar.ROGER_LACO_EM + 4, montar.ROGER_LACO_FIM)),
    ('opcoes em chines = as em ingles (sem o chines, v37)',
     campo_do_item('roger_le', 'opcoes_cn') == campo_do_item('roger_le', 'exibe') == montar.S['roger_opcoes']),
]
for oque, ok in verificacoes:
    print(f'4j. roger: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append('roger: ' + oque)
previsto += [(montar.ROGER_DESVIO_EM, montar.ROGER_DESVIO_EM + 3, 'roger: desvio'),
             (montar.ROGER_LACO_EM, montar.ROGER_LACO_EM + 7, 'roger: laco')]

# 4k. scramble de 2700 a 3400 Hz. A conta Hz -> registro sai da 1a entrada da tabela de fabrica
# (a que o r1 de 0x01E40936 apontava), 3400 Hz - a frequencia medida na gravacao do dono -, e a
# tabela de fabrica tem de continuar intacta. Do blob saem a tabela nova, as traducoes posicao <->
# valor e os nomes das opcoes: o menu em ordem crescente de 100 em 100, cada posicao gravando um
# valor que inverte na frequencia do nome, e todo valor de 0 a 15 aparecendo no menu com a
# frequencia em que o radio inverte de verdade.
def do_blob(nome, formato, n):
    return struct.unpack_from('<%d%s' % (n, formato), blob, montar.S[nome] - montar.ENDERECO_CODIGO)


def texto_do_blob(endereco):
    o = endereco - montar.ENDERECO_CODIGO
    return blob[o:blob.index(b'\0', o)].decode() if 0 <= o < len(blob) else None


fabrica = imediato(0x01E40936)
o = fabrica - montar.BASE_APP
hz_por_unidade = 3400 / struct.unpack_from('<H', app_velho, o)[0]
freqs = [round(v * hz_por_unidade) for v in do_blob('scramble_freqs', 'H', 16)]
erro_hz = max(abs(v * hz_por_unidade - f) for v, f in zip(do_blob('scramble_freqs', 'H', 16), freqs))
valor, posicao = do_blob('scramble_valor', 'B', 9), do_blob('scramble_posicao', 'B', 16)
nomes = [texto_do_blob(p) for p in do_blob('scramble_opcoes', 'I', 9)]
menu = [None] + [freqs[valor[p]] for p in range(1, 9)]        # frequencia que cada posicao grava
o_rem = montar.SCRAMBLE_EM - montar.BASE_APP
verificacoes = [
    ('tabela de fabrica intacta', app[o:o + 4] == app_velho[o:o + 4]),
    (f'tabela nova: cada entrada a menos de {erro_hz:.2f} Hz da frequencia redonda', erro_hz < 0.5),
    ('valores 1 = 3400 Hz (ON de fabrica) e 2 = 2900 Hz (v24)', freqs[1] == 3400 and freqs[2] == 2900),
    ('menu de 2700 a 3400 Hz, de 100 em 100: ' + ' '.join(map(str, menu[1:])),
     menu[1:] == list(range(2700, 3401, 100)) and valor[0] == 0),
    ('nomes das opcoes', nomes == ['OFF'] + [f'{f} Hz' for f in menu[1:]]),
    ('opcoes em chines = as em ingles (sem o chines, v37)',
     campo_do_item('scramble_le', 'opcoes_cn') == campo_do_item('scramble_le', 'exibe')
     == montar.S['scramble_opcoes']),
    ('posicao <-> valor: ida e volta', all(posicao[valor[p]] == p for p in range(9))),
    ('valores 0 a 15: o menu mostra a frequencia em que o radio inverte',
     posicao[0] == 0 and all(menu[posicao[v]] == freqs[v] for v in range(1, 16))),
    (f'remendo em {montar.SCRAMBLE_EM:#x}: r0 = r4 & 0xF; r1 = scramble_freqs',
     bytes(app_velho[o_rem:o_rem + 14]) == montar.SCRAMBLE_ANTES
     and bytes(app[o_rem:o_rem + 14]) == montar.monta_scramble()
     and struct.unpack_from('<I', app, o_rem + 10)[0] == montar.S['scramble_freqs']),
]
for oque, ok in verificacoes:
    print(f'4k. scramble: {oque}: ' + ('ok' if ok else 'FALHOU'))
    if not ok:
        erros.append('scramble: ' + oque)
previsto.append((montar.SCRAMBLE_EM, montar.SCRAMBLE_EM + 13, 'scramble: frequencia pelo valor'))
previsto += [(s_, s_ + len(a_) - 1, 'vozes: ' + d_) for s_, a_, _, d_ in montar.VOZES_REMENDOS]
previsto += previsto_tela
previsto += [(montar.LIVRE, montar.LIVRE + len(tela) - 1, 'tela B no lugar do G.729 e do MP3')]
previsto += [(r, r + 3, f'tipo do {d} no registro') for r, _, _, d in montar.DECODIFICADORES]
# v138: o .caminhos no lugar dos caminhos das vozes, e o "*" do editor que sai de la
previsto += [(montar.RESERVA, montar.RESERVA + len(reserva) - 1, 'codigo novo na tabela de menu de fabrica, morta')]
previsto += [(montar.SONS, montar.SONS + len(sons) - 1, 'codigo novo nas entradas mortas da tabela de caminhos')]
previsto += [(e, e + len(b) - 1, 'codigo novo nos nomes de item mortos') for e, b in mortos]
previsto += [(montar.CAMINHOS, montar.CAMINHOS + len(caminhos) - 1, 'codigo novo no lugar dos caminhos das vozes')]
previsto += [(montar.TABELA_RAPIDA_SAVE + montar.CAMPO[c_], montar.TABELA_RAPIDA_SAVE + montar.CAMPO[c_] + 3,
              'menu rapido do SAVE: ' + c_) for c_, _ in montar.RAPIDA_SAVE_CAMPOS]
previsto += [(t_ + montar.CAMPO[c_], t_ + montar.CAMPO[c_] + 3, 'menu rapido: o nome claro ' + s_)
             for t_, s_ in montar.RAPIDA_NOMES for c_ in ('nome', 'nome_cn')]
previsto += [(s_, s_ + len(a_) - 1, 'caminhos: ' + d_) for s_, a_, _, d_ in montar.CAMINHOS_REMENDOS]

previsto += [(s, s + 3, f'gancho do cabo ({p})') for s, p in montar.CABO_SITIOS]
mudados = [i for i in range(len(app)) if app[i] != app_velho[i]]
certos = 0
for endereco, velho, texto in montar.TEXTOS:
    o = endereco - montar.BASE_APP
    if bytes(app[o:o + len(texto) + 1]) == texto.encode() + b'\0':
        certos += 1
print(f'4c. textos revisados: {certos}/{len(montar.TEXTOS)} cadeias')
if certos != len(montar.TEXTOS):
    erros.append('texto revisado faltando')

print(f'5. bytes alterados no app.bin: {len(mudados)} '
      f'(previstos: ate {sum(fim - ini + 1 for ini, fim, _ in previsto)}, em {len(previsto)} trechos)')
for i in mudados:
    endereco = montar.BASE_APP + i
    for ini, fim, oque in montar.PROTEGIDAS:
        if ini <= endereco <= fim:
            erros.append(f'{endereco:#x} esta em area protegida ({oque})')
    if not any(ini <= endereco <= fim for ini, fim, _ in previsto):
        erros.append(f'{endereco:#x} mudou fora dos trechos previstos')
print('   todos dentro dos trechos previstos, nada em area protegida: '
      + ('ok' if not any(('protegida' in x or 'mudou fora' in x) for x in erros) else 'FALHOU'))

print()
print('RESULTADO: ' + ('tudo certo' if not erros else 'PROBLEMAS: ' + '; '.join(erros)))
sys.exit(1 if erros else 0)
