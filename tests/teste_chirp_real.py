"""Testa o driver contra o CHIRP DE VERDADE, sem radio e sem interface.

Uso: python -I tests/teste_chirp_real.py
Precisa do pacote chirp instalado (pip install https://codeload.github.com/kk7ds/chirp/tar.gz/refs/heads/master --no-deps).
Se ele nao estiver, o teste sai avisando, sem falhar.

O outro teste (teste_bj8300.py) usa stubs e cobre a aritmetica dos bancos. Este aqui cobre o que
stub nenhum cobre: se o driver **encaixa na API real do CHIRP** - se a classe registra, se o
modelo de bancos responde o que o editor de bancos espera, se os ajustes aplicam pelo caminho que
o CHIRP usa (`apply_to` + `run_apply_callback`) e se tudo isso termina gravado na imagem.

O que NAO da para testar aqui: a conversa com o radio pelo cabo (sync_in/sync_out). Essa parte foi
validada a mao com as ferramentas de tools/cabo contra o radio real.
"""
import importlib.util
import os
import struct
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

try:
    from chirp import chirp_common, memmap, settings
except ImportError:
    print('chirp nao instalado - nada a testar aqui (o teste_bj8300.py cobre o resto)')
    sys.exit(0)

CAMINHO = os.path.join(RAIZ, 'chirp', 'bj8300_v4.8TEMPRA.py')
_nome = 'chirp.loaded.%s' % os.path.splitext(os.path.basename(CAMINHO))[0]
_spec = importlib.util.spec_from_file_location(_nome, CAMINHO)
bj = importlib.util.module_from_spec(_spec)
sys.modules[_nome] = bj
_spec.loader.exec_module(bj)


def imagem(ativos=0x0005, escolhido=2, bancos=((0, 'test', [42]), (2, 'bnk', [41]))):
    """Imagem .img: a parte de fabrica zerada + a area dos bancos como o radio grava.

    A parte de fabrica vai em 0x00, nao em 0xFF: o driver de base decodifica a frequencia dos VFO
    em BCD ao montar os ajustes, e 0xFF nao e BCD valido - com a imagem apagada ele levanta
    InternalError antes de chegar no que interessa aqui. Zero e BCD valido e deixa todo ajuste no
    primeiro valor da lista.
    """
    cab = bytearray(bj.HEADER_MAGIC + struct.pack('<HBB', ativos, escolhido, 0) + b'\x00\x00')
    cab[8:10] = struct.pack('<H', bj._checksum(bytes(cab[:8])))
    setores = [bytes(cab).ljust(bj.SECTOR_SIZE, b'\xff')]
    conteudo = {n: (nome, canais) for n, nome, canais in bancos}
    for b in range(bj.NUM_BANKS):
        if b not in conteudo:
            setores.append(b'\xff' * bj.SECTOR_SIZE)
            continue
        nome, canais = conteudo[b]
        reg = bytearray(bj.BANK_MAGIC + b'\x00' * (bj.RECORD_LEN - 4))
        reg[4:4 + len(nome)] = nome.encode()
        for c in canais:
            reg[16 + (c >> 3)] |= 1 << (c & 7)
        reg[136:138] = struct.pack('<H', bj._checksum(bytes(reg[:136])))
        setores.append(bytes(reg).ljust(bj.SECTOR_SIZE, b'\xff'))
    return memmap.MemoryMapBytes(b'\x00' * bj.BLOB_BASE + b''.join(setores))


def registro_watch(modo, mdf, canal, c_no_b=0, canal_b=0, vfo=0):
    """O bloco do WATCH como o firmware grava (struct vigia, grava_registro): 14 bytes e o resto apagado."""
    reg = bytearray(bj.WATCH_MAGIC + struct.pack('<BBHBBH', modo, mdf, canal, c_no_b, vfo, canal_b) + b'\x00\x00')
    reg[12:14] = struct.pack('<H', bj._checksum(bytes(reg[:12])))
    return bytes(reg) + b'\xff' * (bj.EXT_BLOCK - bj.WATCH_LEN)


def watch_de(radio):
    """WATCH, CH-C e MDF-C como o Settings > VFO A/B/C Channel mostra, e se o CH-C aceita mudanca."""
    w = {s.get_name(): s for s in radio.get_settings().walk()}
    return (str(w['watch_mode'].value), int(w['watch_channel_c'].value), str(w['watch_mdf_c'].value),
            w['watch_channel_c'].value.get_mutable())


def ajuste_de(radio, nome):
    return {s.get_name(): s for s in radio.get_settings().walk()}[nome]


def _VfcStore_valido(radio):
    return bj._VfcStore.valid(bj._VfcStore(radio).block())


def muda_ajustes(radio, **valores):
    """Muda ajustes pelo nome e aplica como o set_settings da base: os MemSetting na memoria e, dos outros,
    so os callbacks dos que mudaram aqui (os das frequencias dos VFO nao leem a imagem zerada dos testes)."""
    ajustes = radio.get_settings()
    w = {s.get_name(): s for s in ajustes.walk()}
    for nome, valor in valores.items():
        w[nome].value.set_value(valor)
    for s in ajustes.apply_to(radio._memobj):
        if s.has_apply_callback() and s.get_name() in valores:
            s.run_apply_callback()


def muda_watch(radio, **valores):
    """Muda ajustes da pagina Watch e aplica como o set_settings da base: os MemSetting na memoria e,
    dos outros, os callbacks - so os da pagina Watch, porque os das frequencias dos VFO nao leem a
    imagem zerada dos testes (como o aplica() dos bancos faz com os bank_)."""
    ajustes = radio.get_settings()
    w = {s.get_name(): s for s in ajustes.walk()}
    for nome, valor in valores.items():
        w[nome].value.set_value(valor)
    for s in ajustes.apply_to(radio._memobj):
        if s.has_apply_callback() and s.get_name().startswith(('watch_', 'vfoc_')):
            s.run_apply_callback()


def main():
    falhas = []

    def confere(nome, obtido, esperado):
        ok = obtido == esperado
        print('%-64s %s' % (nome, 'ok' if ok else 'FALHOU (%r != %r)' % (obtido, esperado)))
        if not ok:
            falhas.append(nome)

    # 1. a classe e um radio do CHIRP, registrado e com o nome combinado
    confere('1. deriva de CloneModeRadio', issubclass(bj.BJ8300, chirp_common.CloneModeRadio), True)
    confere('1b. nome do modelo', (bj.BJ8300.VENDOR, bj.BJ8300.MODEL), ('Bajeton', 'BJ8300_v4.8TEMPRA'))
    confere('1c. 960 canais, como o radio', bj.BJ8300._upper, 960)

    # 2. abre uma imagem (e o caminho que o CHIRP usa ao carregar um .img)
    radio = bj.BJ8300(imagem())
    # o PF3 LONG (V3.7T): no 0x902E, 0 o MO e 8 a lanterna (v200: e as de fabrica de 9 a 15)
    confere('2. PF3 LONG comeca no Monitor', str(ajuste_de(radio, 'settings_topkey_sp').value), 'Monitor')
    muda_ajustes(radio, settings_topkey_sp='Flashlight')
    confere('2. PF3 LONG Flashlight grava 8', bytes(radio._mmap[0x902E:0x902F])[0], 8)
    confere('2. e volta na pagina', str(ajuste_de(radio, 'settings_topkey_sp').value), 'Flashlight')
    muda_ajustes(radio, settings_topkey_sp='Spectrum')
    confere('2. PF3 LONG Spectrum grava 15 (v200)', bytes(radio._mmap[0x902E:0x902F])[0], 15)
    muda_ajustes(radio, settings_topkey_sp='Monitor')
    confere('2. PF3 LONG Monitor grava 0', bytes(radio._mmap[0x902E:0x902F])[0], 0)
    # v200: todas as funcoes nas quatro; o PTTB so no PF2 LONG (11) e o PTTC so no PF3 LONG (2)
    muda_ajustes(radio, settings_skey2_sp1='Spectrum', settings_skey2_lp='PTTB', settings_skey3_sp='Monitor',
                 settings_topkey_sp='PTTC')
    confere('2. PF2 Spectrum 6, PF2 LONG PTTB 11, PF3 Monitor 9, PF3 LONG PTTC 2', bytes(radio._mmap[0x902B:0x902F]),
            bytes([6, 11, 9, 2]))
    confere('2. e o PTTC volta na pagina', str(ajuste_de(radio, 'settings_topkey_sp').value), 'PTTC')
    muda_ajustes(radio, settings_skey2_sp1='Radio', settings_skey2_lp='Quick Access', settings_skey3_sp='Flashlight',
                 settings_topkey_sp='Monitor')
    confere('2. Radio grava 0, Quick Access 8, Flashlight 10', bytes(radio._mmap[0x902B:0x902E]), bytes([0, 8, 10]))
    # v210: a BAND, 12 nas tres de fabrica e 3 no PF3 LONG
    muda_ajustes(radio, settings_skey2_sp1='Band', settings_skey2_lp='Band', settings_skey3_sp='Band',
                 settings_topkey_sp='Band')
    confere('2. Band grava 12, e no PF3 LONG 3 (v210)', bytes(radio._mmap[0x902B:0x902F]), bytes([12, 12, 12, 3]))
    confere('2. e volta na pagina', [str(ajuste_de(radio, n).value) for n in
                                     ('settings_skey2_sp1', 'settings_skey2_lp', 'settings_skey3_sp', 'settings_topkey_sp')],
            ['Band'] * 4)
    muda_ajustes(radio, settings_skey2_sp1='Radio', settings_topkey_sp='Monitor')
    muda_ajustes(radio, settings_skey2_lp='Radio', settings_skey3_sp='Radio')
    rf = radio.get_features()
    confere('2. tem banco e nome de banco', (rf.has_bank, rf.has_bank_names), (True, True))
    confere('2b. limites de canal', rf.memory_bounds, (1, 960))

    # 2c. o .img guarda fabricante e modelo, e o CHIRP so o abre com um driver do mesmo modelo
    # (directory.get_radio_by_image): a imagem salva com os modulos antigos (BJ8300_v1.0TEMPRA,
    # BJ8300_v2.0TEMPRA e BJ8300_v2.5TEMPRA) tem de abrir neste, pelo MODEL_COMPAT que ele registra - e um modelo que
    # ninguem conhece, nao
    from chirp import directory, errors

    class Antigo(bj.BJ8300):                 # so para gravar o .img com o nome antigo; nao registra
        pass

    with tempfile.TemporaryDirectory() as pasta:
        arq = os.path.join(pasta, 'antigo.img')
        # ate o modulo da V2.8T o fabricante era Baojie; desde entao e Bajeton (v62), e as imagens
        # salvas com Baojie, inclusive as do BJ8300_v2.8TEMPRA, abrem neste (o da V4.2T)
        Antigo.VENDOR = 'Baojie'
        for letra, Antigo.MODEL in (('', 'BJ8300_v1.0TEMPRA'), ('2', 'BJ8300_v2.0TEMPRA'),
                                    ('3', 'BJ8300_v2.5TEMPRA'), ('4', 'BJ8300_v2.6TEMPRA'),
                                    ('5', 'BJ8300_v2.7TEMPRA'), ('6', 'BJ8300_v2.8TEMPRA')):
            Antigo(imagem()).save_mmap(arq)
            aberto = directory.get_radio_by_image(arq)
            confere(f'2c{letra}. .img Baojie do {Antigo.MODEL} abre neste, como Bajeton',
                    (isinstance(aberto, bj.BJ8300), aberto.VENDOR, aberto.MODEL),
                    (True, 'Bajeton', 'BJ8300_v4.8TEMPRA'))
        Antigo.VENDOR = 'Bajeton'
        for letra, Antigo.MODEL in (('7', 'BJ8300_v2.8TEMPRA'), ('8', 'BJ8300_v2.9TEMPRA'),
                                    ('9', 'BJ8300_v3.0TEMPRA'), ('a', 'BJ8300_v3.1TEMPRA'),
                                    ('b', 'BJ8300_v3.2TEMPRA'), ('c', 'BJ8300_v3.5TEMPRA'), ('d', 'BJ8300_v3.6TEMPRA'),
                                    ('e', 'BJ8300_v3.7TEMPRA'), ('f', 'BJ8300_v4.0TEMPRA'),
                                    ('g', 'BJ8300_v4.1TEMPRA'),
                                    ('h', 'BJ8300_v4.2TEMPRA'),
                                    ('i', 'BJ8300_v4.3TEMPRA'),
                                    ('j', 'BJ8300_v4.4TEMPRA'),
                                    ('k', 'BJ8300_v4.5TEMPRA'),
                                    ('l', 'BJ8300_v4.6TEMPRA'),
                                    ('m', 'BJ8300_v4.7TEMPRA'),
                                    ('n', 'BJ8300_v4.8TEMPRA')):
            Antigo(imagem()).save_mmap(arq)
            aberto = directory.get_radio_by_image(arq)
            confere(f'2c{letra}. .img Bajeton do {Antigo.MODEL} abre neste',
                    (isinstance(aberto, bj.BJ8300), aberto.VENDOR, aberto.MODEL),
                    (True, 'Bajeton', 'BJ8300_v4.8TEMPRA'))
        Antigo.MODEL = 'BJ8300_v9.9XYZ'
        Antigo(imagem()).save_mmap(arq)
        try:
            directory.get_radio_by_image(arq)
            recusou = False
        except errors.ImageMetadataInvalidModel:
            recusou = True
        confere('2d. e um modelo desconhecido continua recusado', recusou, True)

    # 3. imagem curta (salva pelo driver RT-920) ganha area de bancos apagada em vez de estourar
    curta = bj.BJ8300(memmap.MemoryMapBytes(b'\xff' * bj.BLOB_BASE))
    confere('3. imagem sem area de bancos abre vazia',
            [b.get_name() for b in curta.get_bank_model().get_mappings()][:2],
            ['BANK 1', 'BANK 2'])

    # 4. o modelo de bancos responde o que o editor de bancos do CHIRP chama
    modelo = radio.get_bank_model()
    confere('4. e um MappingModel do CHIRP', isinstance(modelo, chirp_common.MappingModel), True)
    confere('4b. 16 bancos', modelo.get_num_mappings(), 16)
    nomes = [b.get_name() for b in modelo.get_mappings()]
    confere('4c. nomes lidos da imagem', (nomes[0], nomes[2], nomes[5]), ('test', 'bnk', 'BANK 6'))

    mem43 = radio.get_memory(43)
    confere('4d. canal 43 esta no banco 1',
            [b.get_index() for b in modelo.get_memory_mappings(mem43)], [1])
    modelo.add_memory_to_mapping(mem43, modelo.get_mappings()[2])
    confere('4e. depois de marcar, esta nos bancos 1 e 3',
            [b.get_index() for b in modelo.get_memory_mappings(mem43)], [1, 3])
    confere('4f. o banco 3 manteve o que ja tinha e o nome',
            ([m.number for m in modelo.get_mapping_memories(modelo.get_mappings()[2])],
             modelo.get_mappings()[2].get_name()), ([42, 43], 'bnk'))
    modelo.remove_memory_from_mapping(mem43, modelo.get_mappings()[0])
    confere('4g. depois de desmarcar, so no banco 3',
            [b.get_index() for b in modelo.get_memory_mappings(mem43)], [3])
    modelo.get_mappings()[4].set_name('BANDA 2M')
    confere('4h. renomear grava na imagem', modelo.get_mappings()[4].get_name(), 'BANDA 2M')

    # 5. Settings > Banks: um bloco por banco (Name, Channels, Enabled) e o banco do menu do radio.
    #    Aplica pelo caminho do CHIRP: apply_to devolve os nossos e os callbacks rodam como no
    #    set_settings da classe base (so os nossos: o da frequencia do VFO nao funciona com a
    #    imagem zerada deste teste).
    radio = bj.BJ8300(imagem())
    for n in (42, 43):                        # grava os canais que os bancos 1 (43) e 3 (42) tem
        mem = radio.get_memory(n)
        mem.empty, mem.freq = False, 146520000 + n * 25000
        radio.set_memory(mem)
    modelo = radio.get_bank_model()
    banco = bj._BankStore(radio)

    def aplica(ajustes):
        for s in ajustes.apply_to(radio._memobj):
            if s.has_apply_callback() and s.get_name().startswith('bank_'):
                s.run_apply_callback()

    ajustes = radio.get_settings()
    grupos = [g for g in ajustes if g.get_name() == 'banks']
    confere('5. grupo Banks nos ajustes', [g.get_shortname() for g in grupos], ['Banks'])
    ajuste = {s.get_name(): s for s in grupos[0].walk()}
    blocos = [e for e in grupos[0].values() if isinstance(e, settings.RadioSettingSubGroup)]
    confere('5b. um bloco por banco, de BANK 1 a BANK 16', [b.get_shortname() for b in blocos],
            ['BANK %i' % i for i in range(1, 17)])
    confere('5c. cada bloco com Name, Channels e o Enabled de cada vigia (V4.4T)',
            {tuple(s.get_shortname() for s in b.values()) for b in blocos},
            {('Name', 'Channels', 'Enabled on A', 'Enabled on B', 'Enabled on C')})
    confere('5d. bancos 1 a 3: nome, canais gravados e ligado',
            [(str(ajuste['bank_%i_name' % i].value), str(ajuste['bank_%i_channels' % i].value),
              bool(ajuste['bank_%i_enabled' % i].value)) for i in (1, 2, 3)],
            [('test', '1', True), ('', '0', False), ('bnk', '1', True)])
    confere('5e. Channels e so leitura', ajuste['bank_1_channels'].value.get_mutable(), False)
    confere('5f. o banco do menu saiu da pagina: desde a v141 o radio o escolhe na lista',
            'bank_selected' in ajuste, False)

    ajuste['bank_2_name'].value.set_value('REPEATERS')
    aplica(ajustes)
    confere('5g. renomear pelo Settings grava na imagem', banco.name(1), 'REPEATERS')
    modelo.get_mappings()[0].set_name('NOVO')         # renomeado na aba Banks, com a pagina aberta
    aplica(ajustes)
    confere('5h. valor antigo da pagina nao desfaz o nome dado na aba Banks', banco.name(0), 'NOVO')

    e2 = ajuste['bank_2_enabled']
    e2.value.set_value(True)
    aplica(ajustes)
    confere('5i. banco sem canal gravado nao liga (o CHIRP desmarca)',
            (bool(e2.value), banco.enabled_mask() >> 1 & 1), (False, 0))
    modelo.add_memory_to_mapping(radio.get_memory(42), modelo.get_mappings()[3])
    e4 = ajuste['bank_4_enabled']                     # a pagina ainda mostra 0 canais nele
    e4.value.set_value(True)
    aplica(ajustes)
    confere('5j. a regra confere na hora: canal posto na aba Banks deixa ligar',
            (bool(e4.value), banco.enabled_mask() >> 3 & 1), (True, 1))
    modelo.remove_memory_from_mapping(radio.get_memory(43), modelo.get_mappings()[0])
    confere('5k. tirar o ultimo canal do banco o desliga sozinho', banco.enabled_mask() & 1, 0)
    aplica(ajustes)                                   # a pagina ainda tem o banco 1 marcado
    confere('5l. e o valor antigo da pagina nao o religa', banco.enabled_mask() & 1, 0)
    ajuste['bank_4_enabled_c'].value.set_value(True)
    aplica(ajustes)
    confere('5m. o Enabled on C liga o banco so na C (V4.4T)',
            tuple(banco.enabled_mask(w) >> 3 & 1 for w in range(3)), (1, 0, 1))
    modelo.remove_memory_from_mapping(radio.get_memory(42), modelo.get_mappings()[3])
    confere('5n. e tirar o ultimo canal do banco o desliga nas tres', tuple(banco.enabled_mask(w) >> 3 & 1 for w in range(3)),
            (0, 0, 0))

    # 6. o que foi mexido esta mesmo nos bytes da imagem, com marca e soma validas
    crua = radio._mmap.get_packed()
    cab = crua[bj.BLOB_BASE:bj.BLOB_BASE + bj.HEADER_LEN]
    confere('6. cabecalho com marca e as duas somas que fecham (a dos 8 e, desde a V4.4T, a dos 14)',
            (cab[:4], struct.unpack('<H', cab[8:10])[0], struct.unpack('<H', cab[14:16])[0]),
            (bj.HEADER_MAGIC, bj._checksum(cab[:8]), bj._checksum(cab[:14])))
    reg4 = crua[bj.BLOB_BASE + 4 * bj.SECTOR_SIZE:bj.BLOB_BASE + 4 * bj.SECTOR_SIZE + bj.RECORD_LEN]
    confere('6b. banco 4 (que ganhou canal no 5j) com marca e soma que fecham',
            (reg4[:4], struct.unpack('<H', reg4[136:])[0]), (bj.BANK_MAGIC, bj._checksum(reg4[:136])))
    confere('6c. tamanho da imagem = fabrica + 17 setores + WATCH + os 2 do VFO C + MORSE + APRS + os ajustes novos',
            len(crua), bj.BLOB_BASE + (bj.NUM_BANKS + 1) * bj.SECTOR_SIZE + 6 * bj.EXT_BLOCK)

    # 7. os pacotes do cabo (o que o radio vai receber)
    confere('7. comando de leitura de 0xC1000', bj._command(b'R', 0x0C1000),
            bytes([0x52, 0x10, 0x00, 0x8C]))
    confere('7b. os 17 enderecos dos setores',
            (bj._sector_addresses()[0], bj._sector_addresses()[-1], len(bj._sector_addresses())),
            (0x0C1000, 0x0D1000, 17))

    # 8. roger com o BEEP 2, o COIN e o CUSTOM: os valores 3, 4 e 5 (que a classe base nao conhece; o 4
    # e o 5 passam dos 2 bits dela) abrem, mostram na ordem do radio e gravam o byte certo - e a lista
    # da classe base, que outros radios usam, nao muda
    from chirp.drivers import radtel_rt900
    radio = bj.BJ8300(imagem())
    ajuste = radio._memobj.settings

    def byte_9017():
        return int(ajuste.unused_9017) << 2 | int(ajuste.roger)

    def roger_de(r):
        return [x for x in r.get_settings().walk() if x.get_name() == 'settings_roger']

    ajuste.roger = 3
    roger = roger_de(radio)
    confere('8. ajuste do roger presente, uma vez so', len(roger), 1)
    roger = roger[0]
    confere('8b. as onze opcoes na ordem do radio (v192)', roger.value.get_options(),
            ['OFF', 'BEEP 1', 'BEEP 2', 'COIN', 'TONE1200', 'CUSTOM 1', 'CUSTOM 2', 'CUSTOM 3', 'SOUND 1', 'SOUND 2',
             'SOUND 3'])
    confere('8c. valor 3 aparece como BEEP 2', str(roger.value), 'BEEP 2')
    confere('8d. a imagem continua com o valor 3', byte_9017(), 3)
    ajuste.roger, ajuste.unused_9017 = 0, 1
    confere('8g. valor 4 aparece como COIN', str(roger_de(radio)[0].value), 'COIN')
    confere('8h. a imagem continua com o valor 4', byte_9017(), 4)
    ajuste.roger, ajuste.unused_9017 = 1, 1
    confere('8i. valor 5 aparece como CUSTOM 1 (v164, o CUSTOM)', str(roger_de(radio)[0].value), 'CUSTOM 1')
    confere('8j. a imagem continua com o valor 5', byte_9017(), 5)
    ajuste.roger, ajuste.unused_9017 = 2, 2
    confere('8k. valor 10 aparece como SOUND 3 (v192, o bit 3 no unused_9017)', str(roger_de(radio)[0].value),
            'SOUND 3')
    ajuste.roger, ajuste.unused_9017 = 0, 0x3D
    confere('8l. os 4 bits altos do unused_9017 nao entram no valor', str(roger_de(radio)[0].value), 'COIN')
    ajuste.roger, ajuste.unused_9017 = 1, 1
    gravados = []
    for nome in ('OFF', 'BEEP 1', 'BEEP 2', 'COIN', 'TONE1200', 'CUSTOM 1', 'CUSTOM 2', 'CUSTOM 3', 'SOUND 1',
                 'SOUND 2', 'SOUND 3'):
        ajustes = radio.get_settings()
        r = [x for x in ajustes.walk() if x.get_name() == 'settings_roger'][0]
        r.value.set_value(nome)
        # a parte do set_settings que aplica os MemSetting (o roger e um); o resto do set_settings
        # roda os callbacks da classe base, e o da frequencia do VFO nao funciona com a imagem
        # zerada deste teste
        ajustes.apply_to(radio._memobj)
        gravados.append(byte_9017())
    confere('8e. a lista grava 0/1/3/4/2 e 5 a 10', gravados, [0, 1, 3, 4, 2, 5, 6, 7, 8, 9, 10])
    nomes = [x.get_name() for x in radio.get_settings().walk()]
    confere('8g2. o Voice Prompts saiu (o firmware nao toca mais voz)', 'settings_voice' in nomes, False)
    confere('8g3. o Language saiu (o firmware fica sempre em ingles, v37)', 'settings_language' in nomes, False)
    confere('8g4. o resto da pagina continua (Beep, DTMF ST)', ['settings_beep' in nomes, 'settings_dtmfst' in nomes],
            [True, True])
    confere('8f. a lista da classe base nao mudou', radtel_rt900.ROGER_LIST,
            ['OFF', 'BEEP', 'TONE1200'])

    # 9. scramble de 2700 a 3400 Hz. Os bytes entram e saem crus, como o radio os grava: o set do
    # item (0x01E3D06C) poe o valor no nibble alto (byte 14 do canal, 16 do VFO) e guarda o nibble
    # baixo - aqui com bits ligados de proposito, para ver que ninguem os apaga sem querer. Qual
    # valor cada opcao grava sai do firmware (scramble_valor no bancos.c), nao do driver.
    import re
    with open(os.path.join(RAIZ, 'firmware', 'src', 'bancos.c'), encoding='utf-8') as f:
        valor = [int(v) for v in re.search(r'scramble_valor\[9\] = \{([^}]*)\}', f.read()).group(1).split(',')]
    opcoes = ['Off'] + ['%d Hz' % hz for hz in range(2700, 3401, 100)]

    def poe_byte(obj, pos, valor):
        cru = bytearray(obj.get_raw())
        cru[pos] = valor
        obj.set_raw(bytes(cru))

    radio = bj.BJ8300(imagem())
    mem = radio.get_memory(10)                 # o registro zerado da imagem conta como canal vazio
    mem.empty, mem.freq = False, 146520000
    mem.power = radio.get_features().valid_power_levels[1]
    radio.set_memory(mem)
    baixo = radio._memobj.memory[9].get_raw()[14] & 0x0F                   # a potencia, entre outros
    poe_byte(radio._memobj.memory[9], 14, 0x20 | baixo)                    # canal 10 em 2900 Hz
    mem = radio.get_memory(10)
    confere('9. canal: OFF e de 2700 a 3400 Hz, em ordem crescente',
            mem.extra['scramble'].value.get_options(), opcoes)
    confere('9b. canal com o valor 2 aparece como 2900 Hz', str(mem.extra['scramble'].value), '2900 Hz')
    gravados = []
    for nome in opcoes:
        mem = radio.get_memory(10)
        mem.extra['scramble'].value.set_value(nome)
        radio.set_memory(mem)
        gravados.append(radio._memobj.memory[9].get_raw()[14])
    confere('9c. canal: cada opcao grava o valor do firmware, potencia junto',
            (baixo != 0, gravados), (True, [v << 4 | baixo for v in valor]))

    poe_byte(radio._memobj.vfo.a, 16, 0x2E)                   # VFO A: 2900 Hz, nibble baixo 0xE
    poe_byte(radio._memobj.vfo.b, 16, 0x91)                   # VFO B: valor 9 (o radio: 3400 Hz)
    ajustes = {s.get_name(): s for s in radio.get_settings().walk()}
    confere('9d. VFO A e B lidos do nibble alto (o 9 como 3400 Hz)',
            (str(ajustes['vfo_a_scramble'].value), str(ajustes['vfo_b_scramble'].value)),
            ('2900 Hz', '3400 Hz'))
    gravados = []
    for nome in opcoes:
        ajustes = radio.get_settings()
        [s for s in ajustes.walk() if s.get_name() == 'vfo_a_scramble'][0].value.set_value(nome)
        ajustes.apply_to(radio._memobj)                       # ver a nota do 8e
        gravados.append((radio._memobj.vfo.a.get_raw()[16], radio._memobj.vfo.b.get_raw()[16]))
    # o B volta como 1: o apply_to grava todo ajuste, e o 9 e o 1 invertem nos mesmos 3400 Hz
    confere('9e. VFO A: cada opcao grava o valor do firmware; resto do byte fica; B em 3400 Hz',
            gravados, [(v << 4 | 0x0E, 0x11) for v in valor])
    confere('9f. o mapa da classe base nao mudou', radtel_rt900.RT900BT._scramble_map,
            [('Off', 0x00), ('On', 0x04)])

    # 10. WATCH, CH-C e MDF-C (firmware v46): o registro WTC1, no bloco depois dos bancos
    r = bj.BJ8300(imagem())
    confere('10. imagem sem WATCH ganha os blocos apagados (WATCH, VFO C, MORSE, APRS, os ajustes novos) depois dos bancos',
            (len(r._mmap), bytes(r._mmap[bj.WATCH_BASE:bj.IMAGE_SIZE])),
            (bj.BLOB_BASE + 17 * bj.SECTOR_SIZE + 6 * 64, b'\xff' * 6 * 64))
    confere('10b. sem registro: DUAL, a C no canal 1, MDF-C Name', watch_de(r), ('DUAL', 1, 'Name', True))
    aj = r.get_settings()
    confere('10c. VFO A/B/C Channel e FM/AM/SSB Modulation fora do Specific, no topo',
            [g.get_shortname() for g in aj],
            ['Basic Settings', 'DTMF Settings', 'BJ8300_v4.8TEMPRA Specific', 'VFO A/B/C Channel',
             'FM/AM/SSB Modulation', 'APRS (SMS)', 'Morse', 'Style', 'SQL and scan', 'Banks'])
    # o SYSTEM > KEYPAD (firmware v207): depois do Bluetooth, com a pergunta ao trocar, e nenhuma ao voltar ao de antes
    sistema = next(g for g in aj if 'keypad' in g)
    chaves = list(sistema.keys())
    kp = sistema['keypad']
    confere('10c1. o Keypad logo depois do Bluetooth, com a pergunta so para trocar',
            (chaves[chaves.index('settings_bluetooth') + 1], [str(o) for o in kp.value.get_options()], str(kp.value),
             kp.get_warning('BJ-8300') is None, 'HF123D' in (kp.get_warning('HF123D') or ''),
             'BJ-7800' in (kp.get_warning('BJ-7800') or '')),
            ('keypad', ['BJ-8300', 'HF123D', 'BJ-7800'], 'BJ-8300', True, True, True))
    abc = aj['abblock']
    confere('10c2. o WATCH e o MULTI WATCH primeiro no VFO A/B/C Channel, e um bloco para cada lado',
            (abc.keys()[:2], abc['settings_tdr'].get_shortname(), 'settings_tdr' in aj['spec'],
             [k for k, e in abc.items() if isinstance(e, settings.RadioSettingSubGroup)]),
            (['watch_mode', 'settings_tdr'], 'MULTI WATCH', False,
             ['achannel', 'bchannel', 'cchannel']))
    # o NOISE REDUCTION: o cabo entrega o 0x9000 da RAM (0x01E43A94), e o item do radio guarda em
    # b[0x14BDE] (get 0x01E3D0E0), que la cai em 0x9032 - e nao em 0x9031, onde a base o le
    r._mmap[0x9031] = 0
    r._mmap[0x9032] = 1
    nr = {s.get_name(): s for s in r.get_settings().walk()}
    confere('10c4. Noise reduction lido de 0x9032 (o byte do radio), so ele',
            (str(nr['settings_unknown_9032'].value), nr['settings_unknown_9032'].get_shortname(),
             'settings_noise_reduction' in nr),
            ('Default', 'Noise reduction', False))
    ajustes = r.get_settings()
    {s.get_name(): s for s in ajustes.walk()}['settings_unknown_9032'].value.set_value('Off')
    ajustes.apply_to(r._memobj)
    confere('10c5. e gravado em 0x9032, sem mexer em 0x9031', bytes(r._mmap[0x9031:0x9033]), b'\x00\x00')
    r._mmap[0x9031] = 1
    ajustes = r.get_settings()
    {s.get_name(): s for s in ajustes.walk()}['settings_unknown_9032'].value.set_value('Default')
    ajustes.apply_to(r._memobj)
    confere('10c6. ligar (Default, o On de fabrica) grava 1 em 0x9032 e deixa 0x9031 como estava', bytes(r._mmap[0x9031:0x9033]), b'\x01\x01')
    confere('10c3. os 3 MDF so no bloco do lado, no mesmo lugar e com o mesmo nome',
            ([abc[b].keys()[1] for b in ('achannel', 'bchannel', 'cchannel')],
             [abc[b].values()[1].get_shortname() for b in ('achannel', 'bchannel', 'cchannel')],
             sorted(s.get_name() for s in aj.walk() if 'mdf' in s.get_name())),
            (['settings_mdfa', 'settings_mdfb', 'watch_mdf_c'],
             ['Memory Display Format %s (SHOW %s)' % (x, x) for x in 'ABC'],
             ['settings_mdfa', 'settings_mdfb', 'watch_mdf_c']))
    muda_watch(r, watch_mode='TRIPLE', watch_channel_c=5, watch_mdf_c='Frequency')
    bloco = bytes(r._mmap[bj.WATCH_BASE:bj.VFC_BASE])
    confere('10d. TRIPLE, canal 5 e Frequency no registro, como o firmware le', bloco,
            registro_watch(2, 1, 4))
    confere('10e. e lidos de volta pela pagina', watch_de(r), ('TRIPLE', 5, 'Frequency', True))
    muda_watch(r, watch_mode='SINGLE')
    confere('10f. mudar so o WATCH deixa o resto do registro', r._mmap[bj.WATCH_BASE:bj.VFC_BASE],
            registro_watch(1, 1, 4))
    r._mmap[bj.WATCH_BASE] = registro_watch(2, 0, 9, 1, 3)    # a C esta no lado B, no radio
    confere('10g. com a C no lado B, o CH-C e so leitura', watch_de(r), ('TRIPLE', 10, 'Name', False))
    muda_watch(r, watch_mode='DUAL', watch_mdf_c='Channel')
    confere('10h. e mudar o WATCH e o MDF-C nao mexe na C no lado B nem no canal do B',
            r._mmap[bj.WATCH_BASE:bj.VFC_BASE], registro_watch(0, 2, 9, 1, 3))
    r._mmap[bj.WATCH_BASE] = registro_watch(7, 5, 2000)
    confere('10i. valores fora da faixa leem o padrao, como o firmware', watch_de(r), ('DUAL', 1, 'Name', True))
    r._mmap[bj.WATCH_BASE] = registro_watch(2, 1, 4)[:12] + b'\x00\x00' + b'\xff' * 50
    confere('10j. soma errada: registro invalido, DUAL', watch_de(r), ('DUAL', 1, 'Name', True))

    # 10k. VFO C (firmware v49): as mesmas opcoes do A e do B, no bloco vfc depois do WATCH
    r = bj.BJ8300(imagem())
    r._mmap[0x8020] = bytes([1, 4, 6, 5, 2, 0, 0, 0])            # o VFO B em 146.52000
    c = ajuste_de(r, 'vfoc_freq')
    confere('10k. sem o bloco do VFO C: ele mostra o do B, e a C em canal',
            (str(c.value), str(ajuste_de(r, 'watch_c_mode').value), _VfcStore_valido(r)),
            ('146.520000', 'Channel Mode', False))
    muda_watch(r, vfoc_freq='145.500000', vfoc_txpower='Low', watch_c_mode='VFO Mode')
    vfo_b = bytes(r._mmap[0x8020:0x8040])
    blk = bytes(r._mmap[bj.VFC_BASE:bj.VFC_BASE + bj.VFC_LEN])
    confere('10l. mudar o VFO C cria o bloco: a C e a copia do B com a mudanca, o B guardado e o B',
            (blk[:4], blk[4:12], blk[36:68] == vfo_b, _VfcStore_valido(r)),
            (bj.VFC_MAGIC, bytes([1, 4, 5, 5, 0, 0, 0, 0]), True, True))
    confere('10m. e lidos de volta pela pagina; o Work Mode da C no bit 0 do byte 9 do WATCH',
            (str(ajuste_de(r, 'vfoc_freq').value), str(ajuste_de(r, 'vfoc_txpower').value),
             str(ajuste_de(r, 'watch_c_mode').value), r._mmap[bj.WATCH_BASE + 9][0] & 1),
            ('145.500000', 'Low', 'VFO Mode', 1))
    # a C no lado B, no radio: o modo e o VFO dela estao nas vagas do B, e o bloco guarda os do B
    r._mmap[bj.WATCH_BASE] = registro_watch(2, 0, 4, 1, 9, bj.WATCH_B_VFO)
    r._mmap[0x8020] = bytes([1, 4, 7, 0, 0, 0, 0, 0])            # a vaga do B tem a C: 147.00000
    aj = {s.get_name(): s for s in r.get_settings().walk()}
    bloco_b = r.get_settings()['abblock']['bchannel']
    confere('10n. com a C no lado B: o VFO C mostra o do lado B, o VFO B o guardado, so leitura',
            (str(aj['vfoc_freq'].value), str(aj['vfob_saved_freq'].value), str(aj['vfob_saved_mode'].value),
             bloco_b.keys()[:3], aj['vfoc_freq'].value.get_mutable(), aj['vfob_saved_freq'].value.get_mutable(),
             aj['watch_c_mode'].value.get_mutable(), 'vfo.b.freq' in aj),
            ('147.000000', '146.520000', 'VFO Mode', ['vfob_saved_mode', 'settings_mdfb', 'vfob_saved_freq'],
             False, False, False, False))
    # 10o. a Voice Privacy do VFO A: a da base nao tinha como ser gravada (sem callback, nao MemSetting)
    r = bj.BJ8300(imagem())
    aj = r.get_settings()
    {s.get_name(): s for s in aj.walk()}['vfo_a_voicepri'].value.set_value('ENCRY2')
    aj.apply_to(r._memobj)
    confere('10o. Voice Privacy do VFO A gravada', int(r._memobj.vfo.a.voicepri), 2)
    # 10p. MIC GAIN (firmware v49): o byte 0x9033 do bloco de ajustes, depois do Noise reduction e dos da
    # pasta AUDIO (v79, v85 e o EQ do RX da V3.1T)
    r = bj.BJ8300(imagem())
    aj = r.get_settings()
    spec = aj['spec']
    mic = {s.get_name(): s for s in aj.walk()}['settings_unknown_9033']
    i = spec.keys().index('settings_unknown_9032')
    confere('10p. Mic Gain no Specific, depois do Noise reduction, do Expander, do Noise gate, da De-emphasis '
            'e do EQ do RX, em HIGH com o byte em 0', (spec.keys()[i + 1:i + 7], mic.get_shortname(), str(mic.value)),
            (['expander', 'noise_gate', 'deemphasis', 'eq_rx_bass', 'eq_rx_treble', 'settings_unknown_9033'],
             'Mic Gain', 'HIGH'))
    # v138: o DEFAULT (a calibracao do proprio radio, 0xF210 na imagem) entra em ordem de valor entre os niveis
    cal = r._mmap[0xF210][0] & 0x1F
    ordem = [n for n, g in (('HIGH', 31), ('MID', 25), ('LOW', 19)) if g > cal]
    ordem += ['DEFAULT'] + [n for n, g in (('HIGH', 31), ('MID', 25), ('LOW', 19)) if g <= cal]
    confere(f'10p2. a lista do Mic Gain na ordem do radio, com a calibracao {cal} da imagem',
            list(mic.value.get_options()), ordem)
    r30 = bj.BJ8300(imagem())
    r30._mmap[0xF210] = bytes([30])                 # a calibracao do radio do dono
    confere('10p3. com a calibracao 30: HIGH, DEFAULT, MID, LOW',
            list(ajuste_de(r30, 'settings_unknown_9033').value.get_options()), ['HIGH', 'DEFAULT', 'MID', 'LOW'])
    mic.value.set_value('LOW')
    aj.apply_to(r._memobj)
    confere('10q. LOW grava 2 em 0x9033', r._mmap[0x9033], bytes([2]))
    mic.value.set_value('DEFAULT')
    aj.apply_to(r._memobj)
    confere('10q2. DEFAULT grava 3 em 0x9033 (v138)', r._mmap[0x9033], bytes([3]))
    r._mmap[0x9033] = bytes([7])
    confere('10r. valor fora da faixa le DEFAULT, como o firmware (v138)',
            str(ajuste_de(r, 'settings_unknown_9033').value), 'DEFAULT')
    # 10s. TX-A/B/C (firmware v50): o TX-A/B de fabrica (0x9013, 2 bits) com o C, logo depois do TTR
    r = bj.BJ8300(imagem())
    aj = r.get_settings()
    abc = aj['abblock']
    tx = {s.get_name(): s for s in aj.walk()}['settings_dualtx']
    i = abc.keys().index('settings_tdr')
    confere('10s. o RX WAKE (v204) e o TX SIDE no VFO A/B/C Channel, logo depois do MULTI WATCH, com as 4 opcoes',
            (abc.keys()[i + 1:i + 3], tx.get_shortname(), list(tx.value.get_options())),
            (['rx_wake', 'settings_dualtx'], 'TX SIDE', ['Off', 'A', 'B', 'C']))
    r._mmap[0x9013] = bytes([0xFC])                 # os 6 bits de cima, do driver de base, ficam
    aj = r.get_settings()
    {s.get_name(): s for s in aj.walk()}['settings_dualtx'].value.set_value('C')
    aj.apply_to(r._memobj)
    confere('10t. C grava 3 nos 2 bits de 0x9013, sem mexer nos outros', r._mmap[0x9013], bytes([0xFF]))
    confere('10u. e le de volta C', str(ajuste_de(r, 'settings_dualtx').value), 'C')
    # 10v. a pasta MIC e o CALIBRATION (firmware v59): 0x9035 o compressor, 0x9036 o AGC e 0x9037..0x9038
    # o cristal, em 10 Hz com sinal, logo depois do Mic Gain (o EQ do TX, da V3.1T, entre o AGC e o cristal);
    # o que o reset de fabrica deixa (197, 181 e 0xC4C0) le Off, On e 0, como o firmware
    r = bj.BJ8300(imagem())
    r._mmap[0x9035] = bytes([197, 181, 0xC0, 0xC4])
    aj = r.get_settings()
    spec = aj['spec']
    i = spec.keys().index('settings_unknown_9033')
    confere('10v. Compressor, Mic AGC, EQ do TX e Crystal fine depois do Mic Gain; o lixo do reset le Off, On e 0',
            (spec.keys()[i + 1:i + 6], str(ajuste_de(r, 'settings_unknown_9035').value),
             str(ajuste_de(r, 'settings_unknown_9036').value), int(ajuste_de(r, 'settings_unknown_9037').value)),
            (['settings_unknown_9035', 'settings_unknown_9036', 'eq_tx_bass', 'eq_tx_treble', 'settings_unknown_9037'],
             'Off', 'On', 0))
    aj = r.get_settings()
    s = {x.get_name(): x for x in aj.walk()}
    s['settings_unknown_9035'].value.set_value('High')
    s['settings_unknown_9036'].value.set_value('Off')
    s['settings_unknown_9037'].value.set_value(-300)
    aj.apply_to(r._memobj)
    confere('10w. High grava 3, Off grava 1 e -300 Hz grava -30 (0xFFE2)', r._mmap[0x9035:0x9039],
            bytes([3, 1, 0xE2, 0xFF]))
    confere('10x. e le de volta High, Off e -300', (str(ajuste_de(r, 'settings_unknown_9035').value),
            str(ajuste_de(r, 'settings_unknown_9036').value), int(ajuste_de(r, 'settings_unknown_9037').value)),
            ('High', 'Off', -300))
    # 10y. BRIGHTNESS (firmware v61): 0x9039, depois do Crystal fine; o 163 do reset de fabrica le 100%
    r = bj.BJ8300(imagem())
    r._mmap[0x9039] = bytes([163])
    aj = r.get_settings()
    spec = aj['spec']
    s = {x.get_name(): x for x in aj.walk()}
    confere('10y. Brightness depois do Crystal fine; o 163 do reset le 100%',
            (spec.keys()[spec.keys().index('settings_unknown_9037') + 1], str(s['settings_unknown_9039'].value)),
            ('settings_unknown_9039', '100%'))
    s['settings_unknown_9039'].value.set_value('20%')
    aj.apply_to(r._memobj)
    confere('10z. 20% grava 3 em 0x9039', r._mmap[0x9039], bytes([3]))
    # 10za. LIGHT PWM (firmware v67 a v69): 0x903B, depois do Brightness, em ordem de frequencia; o 189 do
    # reset de fabrica le 240 Hz, o padrao, e a lista grava o valor do radio, nao a posicao
    r = bj.BJ8300(imagem())
    r._mmap[0x903B] = bytes([189])
    aj = r.get_settings()
    spec = aj['spec']
    s = {x.get_name(): x for x in aj.walk()}
    confere('10za. Light PWM depois do Brightness; o 189 do reset le 240 Hz',
            (spec.keys()[spec.keys().index('settings_unknown_9039') + 1], str(s['settings_unknown_903b'].value)),
            ('settings_unknown_903b', '240 Hz'))
    s['settings_unknown_903b'].value.set_value('580 Hz')
    aj.apply_to(r._memobj)
    confere('10zb. 580 Hz grava 4 em 0x903B (o valor do radio, nao a posicao)', r._mmap[0x903B], bytes([4]))
    s['settings_unknown_903b'].value.set_value('240 Hz')
    aj.apply_to(r._memobj)
    confere('10zc. 240 Hz grava 3', r._mmap[0x903B], bytes([3]))
    r._mmap[0x903B] = bytes([0])
    confere('10zd. o 0 gravado (o padrao da v67 e da v68) le 1 kHz',
            str(ajuste_de(r, 'settings_unknown_903b').value), '1 kHz')

    # 10ze. MODEM GAIN (firmware v73): 0x903D, fora do struct da base, depois do Light PWM; 0xA0 + o ganho,
    # e qualquer outro valor (o 198 do reset de hoje) le High
    r = bj.BJ8300(imagem())
    r._mmap[0x903D] = bytes([198])
    aj = r.get_settings()
    spec = aj['spec']
    s = {x.get_name(): x for x in aj.walk()}
    confere('10ze. Modem gain depois do Light PWM; o 198 do reset le High',
            (spec.keys()[spec.keys().index('settings_unknown_903b') + 1], str(s['modem_gain'].value)),
            ('modem_gain', 'High'))
    s['modem_gain'].value.set_value('Low')
    for x in aj.apply_to(r._memobj):
        if x.has_apply_callback() and x.get_name() == 'modem_gain':
            x.run_apply_callback()
    confere('10zf. Low grava 0xA1 em 0x903D, sem mexer no 0x903C', (r._mmap[0x903D], r._mmap[0x903C]),
            (bytes([0xA1]), bytes([0])))
    r._mmap[0x903D] = bytes([0xA2])
    confere('10zg. o 0xA2 do radio le Mid', str(ajuste_de(r, 'modem_gain').value), 'Mid')

    # 10zh. EXPANDER e NOISE GATE (firmware v79; a porta com cinco opcoes desde a v80): 0xC0 + o nivel em
    # 0x9034 e 0xE8 + a opcao (Off, Default, Low, Mid, High) em 0x9031; sem a marca (o reset deixa 208 e 0),
    # o de fabrica: Off e Default
    r = bj.BJ8300(imagem())
    r._mmap[0x9034] = bytes([208])
    r._mmap[0x9031] = bytes([0])
    aj = r.get_settings()
    s = {x.get_name(): x for x in aj.walk()}
    confere('10zh. o reset le Expander Off e Noise gate Default', (str(s['expander'].value), str(s['noise_gate'].value)),
            ('Off', 'Default'))
    s['expander'].value.set_value('Mid')
    s['noise_gate'].value.set_value('Off')
    for x in aj.apply_to(r._memobj):
        if x.has_apply_callback() and x.get_name() in ('expander', 'noise_gate'):
            x.run_apply_callback()
    confere('10zi. Mid grava 0xC2 em 0x9034 e Off grava 0xE8 em 0x9031, sem mexer no 0x9032 nem no 0x9033',
            (r._mmap[0x9034], r._mmap[0x9031], r._mmap[0x9032], r._mmap[0x9033]),
            (bytes([0xC2]), bytes([0xE8]), bytes([0]), bytes([0])))
    r._mmap[0x9034] = bytes([0xC3])
    r._mmap[0x9031] = bytes([0xEB])
    confere('10zj. o 0xC3 e o 0xEB do radio leem High e Mid',
            (str(ajuste_de(r, 'expander').value), str(ajuste_de(r, 'noise_gate').value)), ('High', 'Mid'))
    for v in (1, 0xE1, 0xED):
        r._mmap[0x9031] = bytes([v])
        confere('10zk. o %#x no 0x9031 (o 1 da base, o Off da v79, fora da faixa) le Default' % v,
                str(ajuste_de(r, 'noise_gate').value), 'Default')

    # 10zo. DE-EMPHASIS (firmware v85): nos bits 3:2 do byte do Expander (1 = Off), com a marca so no nibble
    # alto; o 208 do reset e o 0xC0..0xC3 de antes leem On, e cada um grava o seu campo sem mexer no outro
    r = bj.BJ8300(imagem())
    for v, esperado in ((208, ('Off', 'On')), (0xC2, ('Mid', 'On')), (0xC4, ('Off', 'Off')), (0xC7, ('High', 'Off')),
                        (0xC9, ('Low', 'On')), (0xD4, ('Off', 'On'))):
        r._mmap[0x9034] = bytes([v])
        confere('10zo. o %#x no 0x9034 le Expander %s e De-emphasis %s' % ((v,) + esperado),
                (str(ajuste_de(r, 'expander').value), str(ajuste_de(r, 'deemphasis').value)), esperado)
    for v, mexe, valor, novo in ((208, 'deemphasis', 'Off', 0xC4), (0xC2, 'deemphasis', 'Off', 0xC6),
                                 (0xC6, 'deemphasis', 'On', 0xC2), (0xC4, 'expander', 'High', 0xC7),
                                 (0xC7, 'expander', 'Off', 0xC4)):
        r._mmap[0x9034] = bytes([v])
        aj = r.get_settings()
        s = {x.get_name(): x for x in aj.walk()}
        s[mexe].value.set_value(valor)
        for x in aj.apply_to(r._memobj):
            if x.has_apply_callback() and x.get_name() in ('expander', 'deemphasis'):
                x.run_apply_callback()
        confere('10zp. %s %s sobre o %#x grava %#x' % (mexe, valor, v, novo), r._mmap[0x9034], bytes([novo]))

    # 10zl. NOISE REDUCTION com niveis (firmware v80): o proprio 0x9032, 0 Off, 1 Default (o On de fabrica),
    # 2 Low, 3 Mid, 4 High; acima de 4 (o reset deixa 200), Default
    r = bj.BJ8300(imagem())
    for v, nome in ((200, 'Default'), (0, 'Off'), (1, 'Default'), (2, 'Low'), (4, 'High')):
        r._mmap[0x9032] = bytes([v])
        confere('10zl. o %d no 0x9032 le %s' % (v, nome), str(ajuste_de(r, 'settings_unknown_9032').value), nome)
    aj = r.get_settings()
    {x.get_name(): x for x in aj.walk()}['settings_unknown_9032'].value.set_value('Mid')
    aj.apply_to(r._memobj)
    confere('10zm. Mid grava 3 no 0x9032', r._mmap[0x9032], bytes([3]))
    # 10zn. as duas listas na ordem de quanto cortam, como no menu do radio (firmware v82)
    confere('10zn. a ordem da Noise reduction e da Noise gate',
            ([str(x) for x in ajuste_de(r, 'settings_unknown_9032').value.get_options()],
             [str(x) for x in ajuste_de(r, 'noise_gate').value.get_options()]),
            (['Off', 'Low', 'Mid', 'Default', 'High'], ['Off', 'Low', 'Default', 'Mid', 'High']))

    # 10zq. EQ BASS e EQ TREBLE (firmware V3.1T): o do RX no 0x903A, o do TX no 0x903C, dois por byte: a marca
    # 10 nos bits 7:6, os agudos nos 5:3 e os graves nos 2:0, como posicoes nas listas do menu (0 = DEFAULT)
    EQ = ('eq_rx_bass', 'eq_rx_treble', 'eq_tx_bass', 'eq_tx_treble')

    def eq_de(radio):
        w = {s.get_name(): s for s in radio.get_settings().walk()}
        return tuple(str(w[n].value) for n in EQ)

    r = bj.BJ8300(imagem())
    w = {s.get_name(): s for s in r.get_settings().walk()}
    confere('10zq. os nomes dizem RX e TX', [w[n].get_shortname() for n in EQ],
            ['EQ bass (RX)', 'EQ treble (RX)', 'EQ bass (TX)', 'EQ treble (TX)'])
    confere('10zr. as opcoes, como no menu do radio', [[str(x) for x in w[n].value.get_options()] for n in EQ],
            [['DEFAULT', '-3 dB', '-2 dB', '0 dB', '+1 dB', '+2 dB', '+3 dB', '+4 dB'],
             ['DEFAULT', '-1 dB', '+1 dB', '+2 dB', '+3 dB', '+4 dB'],
             ['DEFAULT', '-3 dB', '-2 dB', '-1 dB', '+1 dB', '+2 dB', '+3 dB', '+4 dB'],
             ['DEFAULT', '-1 dB', '0 dB', '+1 dB', '+2 dB', '+3 dB', '+4 dB']])
    # 10zs. cada valor lido de um byte montado; sem a marca (o 0xCA e o 0xC7 do reset, o 'M' e o 1 que ate a v110
    # moravam ali, o 0 das imagens antigas, as marcas 00 e 01) ou com os agudos fora da lista (6 no RX, 7 no TX),
    # os dois DEFAULT
    for rx, tx, esperado in ((0x80, 0x80, ('DEFAULT',) * 4), (0x8B, 0x93, ('0 dB', '-1 dB', '-1 dB', '0 dB')),
                             (0xAF, 0xB1, ('+4 dB', '+4 dB', '-3 dB', '+4 dB')),
                             (0x91, 0xB2, ('-3 dB', '+1 dB', '-2 dB', '+4 dB')),
                             (0xCA, 0xC7, ('DEFAULT',) * 4), (0x4D, 0x01, ('DEFAULT',) * 4),
                             (0x00, 0x00, ('DEFAULT',) * 4), (0x0B, 0x4B, ('DEFAULT',) * 4),
                             (0xB2, 0xBA, ('DEFAULT',) * 4)):
        r._mmap[0x903A] = bytes([rx])
        r._mmap[0x903C] = bytes([tx])
        confere('10zs. %#04x no 0x903A e %#04x no 0x903C leem %s' % (rx, tx, ' / '.join(esperado)), eq_de(r), esperado)
    # 10zt. gravar um campo mantem o outro e a marca; sobre um byte sem valor (o reset, o lixo de antes, os agudos
    # fora da lista) a marca entra e o outro vai DEFAULT (0); mudar os dois de uma vez junta os dois; os vizinhos
    # (Light PWM no 0x903B, Modem gain no 0x903D) ficam como estavam, e a pagina le de volta o que gravou
    for rx, tx, valores, novo in ((0xAF, 0xB1, {'eq_rx_bass': '-3 dB'}, (0xA9, 0xB1)),
                                  (0xAF, 0xB1, {'eq_rx_treble': 'DEFAULT'}, (0x87, 0xB1)),
                                  (0xAF, 0xB1, {'eq_tx_treble': '0 dB'}, (0xAF, 0x91)),
                                  (0xAF, 0xB1, {'eq_tx_bass': '+4 dB'}, (0xAF, 0xB7)),
                                  (0xCA, 0xC7, {'eq_rx_treble': '+2 dB'}, (0x98, 0xC7)),
                                  (0xCA, 0xC7, {'eq_tx_bass': '+4 dB'}, (0xCA, 0x87)),
                                  (0xB2, 0x01, {'eq_rx_bass': '0 dB'}, (0x83, 0x01)),
                                  (0x4D, 0x01, {'eq_tx_bass': '-1 dB', 'eq_tx_treble': '+1 dB'}, (0x4D, 0x9B))):
        r = bj.BJ8300(imagem())
        r._mmap[0x903A] = bytes([rx, 4, tx, 0xA2])
        muda_ajustes(r, **valores)
        w = {s.get_name(): s for s in r.get_settings().walk()}
        confere('10zt. %s sobre %#04x/%#04x grava %#04x/%#04x' % (
                    ', '.join('%s %s' % kv for kv in valores.items()), rx, tx, novo[0], novo[1]),
                (r._mmap[0x903A:0x903E], [str(w[n].value) for n in valores]),
                (bytes([novo[0], 4, novo[1], 0xA2]), list(valores.values())))

    # 10zu. THRESHOLD (firmware v167): o 0x9022 inteiro, 0xD0 + o S - 1 (bancos.c); sem a marca (o 0 das imagens de
    # antes, o 0xFF) ou fora da lista, S1, como o limiar_le do radio. Gravar poe a marca, e ele fica logo depois do
    # Scan resume, como no menu do radio
    r = bj.BJ8300(imagem())
    for v, nome in ((0x00, 'S1'), (0xFF, 'S1'), (0xD0, 'S1'), (0xD4, 'S5'), (0xD8, 'S9'), (0xD9, 'S1'), (0xCF, 'S1')):
        r._mmap[0x9022] = bytes([v])
        confere('10zu. o %#04x no 0x9022 le %s' % (v, nome), str(ajuste_de(r, 'settings_unused_9022').value), nome)
    for nome, v in (('S1', 0xD0), ('S6', 0xD5), ('S9', 0xD8)):
        r._mmap[0x9022] = bytes([0xFF])
        muda_ajustes(r, settings_unused_9022=nome)
        confere('10zv. %s grava %#04x no 0x9022' % (nome, v), r._mmap[0x9022], bytes([v]))
    # na ordem em que a pagina mostra (a do iterador do grupo; o walk segue a da insercao)
    nomes = [x.get_name() for x in bj._find(r.get_settings(), 'settings_screv')[0]]
    confere('10zw. o Scan threshold logo depois do Scan resume', nomes[nomes.index('settings_screv') + 1],
            'settings_unused_9022')

    NOMES_11 =('aprs_callsign', 'aprs_ssid', 'aprs_path', 'aprs_to', 'aprs_message', 'aprs_decode',
                'morse_message', 'morse_speed', 'morse_tone')
    # 11. APRS e MORSE (firmware v65; gravados pelo cabo desde a v110): os registros APR1 e MRS1, um bloco
    # cada depois do VFO C. Sem registro (o bloco apagado), o que o radio mostra: os padroes. A mensagem do
    # APRS saiu da pagina na V3.2T: ela vai na caixa da tela MESSAGES, que abre vazia.
    r = bj.BJ8300(imagem())
    r._mmap[0x903F] = bytes([229])                 # o RESET de fabrica: DECODE On
    w = {s.get_name(): s for s in r.get_settings().walk()}
    v = {n: str(w[n].value) for n in NOMES_11}
    confere('11. sem registro: indicativo e textos vazios, sem SSID, WIDE1-1, DECODE On, 15 WPM, 700 Hz',
            [v[n] for n in NOMES_11],
            ['', 'None', 'WIDE1-1', '', '', 'On', '', '15 WPM', '700 Hz'])
    confere('11a. a mensagem do APRS esta na pagina (V3.7T: a caixa abre com ela)', 'aprs_message' in w, True)
    muda_ajustes(r, aprs_callsign='n0call', aprs_ssid='-9', aprs_path='None', aprs_to='n0call-7',
                 aprs_decode='Off', morse_message='CQ CQ TEST', morse_speed='20 WPM', morse_tone='800 Hz')
    a = bytes(r._mmap[bj.APRS_BASE:bj.APRS_BASE + bj.EXT_BLOCK])
    m = bytes(r._mmap[bj.MORSE_BASE:bj.MORSE_BASE + bj.EXT_BLOCK])
    confere('11b. o registro do APRS: marca, tamanhos, SSID, PATH e numero 1 (o destino mudou)',
            (a[:4], tuple(a[4:10])), (bj.APRS_MAGIC, (6, 8, 0, 9, 2, 1)))
    confere('11c. os textos do APRS: o indicativo e o destino em maiusculas, sem mensagem',
            (a[10:16], a[16:25], a[25:62]), (b'N0CALL', b'N0CALL-7\x00', bytes(37)))
    confere('11d. o registro do APRS fecha a soma, e o resto do bloco fica apagado',
            (struct.unpack('<H', a[62:64])[0], a[64:]), (bj._checksum(a[:62]), b''))
    confere('11e. o registro do Morse: marca, tamanho, 20 WPM, 800 Hz (80), o texto, a soma e o resto apagado',
            (m[:4], tuple(m[4:8]), m[8:18], m[18:46], struct.unpack('<H', m[46:48])[0], m[48:]),
            (bj.MORSE_MAGIC, (10, 20, 80, 0), b'CQ CQ TEST', bytes(28), bj._checksum(m[:46]), b'\xff' * 16))
    confere('11f. DECODE Off grava 0xB1 no 0x903F', r._mmap[0x903F], bytes([0xB1]))
    w = {s.get_name(): s for s in r.get_settings().walk()}
    v = {n: str(w[n].value) for n in NOMES_11}
    confere('11g. e a pagina le de volta o que gravou',
            [v[n] for n in NOMES_11],
            ['N0CALL', '-9', 'None', 'N0CALL-7', '', 'Off', 'CQ CQ TEST', '20 WPM', '800 Hz'])
    # V3.7T: a caixa do APRS abre com a ultima mensagem, e ela volta a pagina; o { fica de fora, porque fecha o texto
    muda_ajustes(r, aprs_message='Ola 73')
    confere('11. a mensagem do APRS vai ao registro', (bj._aprs_store(r).record()[6], bytes(bj._aprs_store(r).record()[25:31])),
            (6, b'Ola 73'))
    confere('11. e volta na pagina', str(ajuste_de(r, 'aprs_message').value), 'Ola 73')
    try:
        muda_ajustes(r, aprs_message='A{B')
        confere('11. o { nao entra na mensagem', 'aceitou', 'recusou')
    except Exception:
        confere('11. o { nao entra na mensagem', 'recusou', 'recusou')
    muda_ajustes(r, aprs_to='N0CALL-7', aprs_decode='On')
    confere('11h. o mesmo destino nao muda o numero; DECODE On grava 0xB0',
            (r._mmap[bj.APRS_BASE + 9], r._mmap[0x903F]), (bytes([1]), bytes([0xB0])))
    muda_ajustes(r, aprs_to='abc', aprs_callsign='')
    a = bytes(r._mmap[bj.APRS_BASE:bj.APRS_BASE + bj.APRS_LEN])
    confere('11i. destino novo: numero 2 e o resto do campo zerado; indicativo vazio: tamanho 0',
            (a[9], a[4], a[5], a[16:25]), (2, 0, 3, b'ABC' + bytes(6)))
    try:
        muda_ajustes(r, morse_message='A|B')
        confere('11j. o Morse recusa o que nao tem codigo', 'aceitou', 'recusou')
    except settings.InvalidValueError:
        confere('11j. o Morse recusa o que nao tem codigo', 'recusou', 'recusou')
    # o que o radio gravou com um caractere fora da lista (o * da tecla 0) abre a pagina e fica legivel
    rec = bytearray(bj.MORSE_MAGIC + bytes([3, 0, 0, 0]) + b'A*B' + bytes(35) + b'\x00\x00')
    rec[46:48] = struct.pack('<H', bj._checksum(bytes(rec[:46])))
    r._mmap[bj.MORSE_BASE] = bytes(rec)
    confere('11k. o * do radio na mensagem do Morse le de volta, e os campos zerados como os padroes',
            (str(ajuste_de(r, 'morse_message').value), str(ajuste_de(r, 'morse_speed').value),
             str(ajuste_de(r, 'morse_tone').value)), ('A*B', '15 WPM', '700 Hz'))

    print()
    print('FALHAS: %d' % len(falhas) if falhas else 'tudo certo')
    return 1 if falhas else 0


if __name__ == '__main__':
    sys.exit(main())
