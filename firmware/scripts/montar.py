"""Monta o firmware do BJ-8300 com os bancos de canais.

Uso: python -I montar.py <original.anc> <bancos.bin> <saida.anc> [simbolos.txt]

Os enderecos das funcoes novas sao lidos do arquivo de simbolos gerado pelo llvm-nm (por padrao
build/simbolos.txt, que o build.sh escreve). Antes eles ficavam escritos aqui, e bastava recompilar
para o menu passar a apontar para o lugar errado sem ninguem perceber.

O que faz:
  1. grava o codigo novo no espaco livre do fim de cada imagem de flash;
  2. grava a tabela do menu principal nova no vetor menu_tabela do .livre (v43), em grupos (v53) -
     os itens de fabrica, menos os de ITENS_FORA, e os nossos -, poe a chamada do menu_abre no lugar
     do calculo do ponteiro dela e fixa a quantidade de itens (a de grupos);
  3. troca as chamadas (e a instrucao do espectro) em que os ganchos entram: partida, scan, cabo,
     realce, limpeza e teclas do espectro; desvia a entrada das treze rotinas da tela principal para
     a tela B (TELA_DESVIOS); inverte as setas do menu e revisa os textos;
  4. grava o codigo novo no arquivo TEMPRA (v187; o espectro morava no espaco das vozes) e a tela B no lugar dos decodificadores
     G.729 e MP3, dentro do app.bin, zerando o tipo dos dois no registro dos decodificadores;
  5. recalcula todos os CRCs e escreve o .anc.

Dentro do app.bin so muda o que esta na lista de escritas, que passa pela trava antes; o
conferir.py prova depois que nenhum byte mudou fora dela.

TRAVA DE SEGURANCA: recusa qualquer escrita que caia nas funcoes que o radio executa antes de
checar o combo PTT2+atalho, ou que fazem o modo UPDATE funcionar. Elas sao o caminho de
recuperacao pelo cabo: se um firmware ruim quebrasse esse caminho, o radio so voltaria abrindo o
aparelho. Os limites foram lidos no Ghidra e estao em PROTEGIDAS.
"""
import hashlib
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jlfw

BASE_APP = 0x01E00100
# a versao do firmware, a mesma que o cabo responde (src/versao.h, v170)
VERSAO = re.search(r'#define VERSAO "([^"]+)"',
                   open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'versao.h')).read())[1]

PROTEGIDAS = [
    (0x01E57472, 0x01E57A40, 'main do app: inicializa o hardware e escolhe o modo'),
    (0x01E56BB6, 0x01E56CF7, 'inicializacao do app: le as teclas do combo de recuperacao'),
    (0x01E432FC, 0x01E43355, 'desenha a tela UPDATE'),
    (0x01E4DEA8, 0x01E4DF60, 'tick periodico que decide se a interface roda'),
    (0x01E55AF4, 0x01E55C99, 'parte do modo UPDATE'),
    (0x01E3CFD2, 0x01E3CFD5, 'parte do modo UPDATE'),
]

# Onde o codigo novo roda (igual nas 6 imagens; ver bancos.ld): desde a v187, no arquivo TEMPRA. Tem de ser o
# endereco para onde o linker ligou o .text - conferido no ELF por codigo_ligado(), porque na v20 o linker alinhou a
# secao 2 bytes adiante e o radio entrou em bootloop.
ENDERECO_CODIGO = 0x01E95C28
# O arquivo TEMPRA (v187, jlfw.insere_tempra): o cabecalho onde a corrente de fabrica tinha o eq_cfg_hw.bin, os dados
# logo depois (3 bytes ate o codigo, o .text e o resto apagado), num numero inteiro de setores de 4 KB, o menor que
# cabe. Com 53 a imagem de 4 KB termina onde a VM comeca (0xCF000 na flash.bin; docs/engenharia-reversa.md, secao 50).
TEMPRA_CAB = 0x01E95C05
TEMPRA_SETOR = 0x1000
TEMPRA_SETORES_MAX = 53


def monta_tempra(texto):
    """(dados do TEMPRA, tamanho dele com o cabecalho, que e tambem o quanto as imagens crescem)."""
    antes = ENDERECO_CODIGO - TEMPRA_CAB - 32
    setores = -(-(32 + antes + len(texto)) // TEMPRA_SETOR)
    if setores > TEMPRA_SETORES_MAX:
        raise SystemExit(f'o codigo ({len(texto)} B) passa dos {TEMPRA_SETORES_MAX} setores do TEMPRA')
    tamanho = setores * TEMPRA_SETOR
    return bytes(antes) + texto + b'\xff' * (tamanho - 32 - antes - len(texto)), tamanho

# Vozes fora (v30, a pedido do dono). Os sons moram no diretorio "tone" logo depois do app.bin:
# index.idx, as vozes C0..C49 (chines) e E0..E67 (ingles) e os bipes B0..B7. Toda voz toca por um de
# tres caminhos (mapeados em docs/engenharia-reversa.md, secao 14), e cada um vira o "sem voz" que ja
# existe nele (sitio, bytes de fabrica, bytes novos, o que e):
#  - a fila de sons (0x01E405E2), a unica que le a tabela de caminhos (0x01E5E8FC, lida so em
#    0x01E40634): "ifs (r5 >= 118) {" vira "if (r5 < 118) goto" o retorno - numero de voz (0..117)
#    sai da fila sem tocar; os bipes (118..125) seguem como eram, inclusive o bloco que o ifs guardava;
#  - a rotina terminal que o main escolhe (0x01E55AAE) e toca o C16 se b[0x153F3]: o desvio do caso
#    "sem voz" vira incondicional;
#  - a intermediaria dos eventos (0x01E555C6, chamada so pelo tratador 0x01E55740 com C1, C2, C3 e
#    C15): o desvio que volta sem tocar vira incondicional.
# Codificacoes conferidas no llvm-objdump; nenhum desvio cai no meio dos trechos.
VOZES_REMENDOS = (
    (0x01E40628, bytes.fromhex('35e97680'), bytes.fromhex('85f91cec'), 'fila de sons: voz sai sem tocar'),
    (0x01E55ABE, bytes.fromhex('0153'), bytes.fromhex('0493'), 'C16 do main: sempre sem voz'),
    (0x01E555D6, bytes.fromhex('0350'), bytes.fromhex('0490'), 'vozes dos eventos: sempre volta sem tocar'),
)
# Da v33 a v186 o codigo do espectro morava nos dados do C0 e do C1 (o espaco das vozes, 0x01E797A0..0x01E956F0;
# o carregador recusa a imagem que muda mais arquivos de voz, v35). Desde a v187 ele esta no TEMPRA, e o diretorio
# "tone" volta a ser o de fabrica (a 2g do conferir.py confere).

# Os decodificadores G.729 e MP3 (v36 e v37). O G.729 e o das vozes .wtg, que nao tocam mais; o MP3
# nao tem arquivo nenhum para tocar. Codigo e tabelas dos dois ocupam, colados, LIVRE..LIVRE_FIM,
# dentro do app.bin, e ali mora o tela.o (secao .livre do bancos.ld). Provado no desmontado de
# fabrica (docs/engenharia-reversa.md, secao 16):
#  - a unica porta e o registro dos decodificadores (3 de 68 B a partir de 0x01E34838), lido so
#    pelas duas buscas 0x01E2F1D2 (tipo exato) e 0x01E2F2CE (mascara), que so chamam um
#    decodificador cujo tipo bate com o pedido;
#  - o tipo e pedido so pelo tocador de sons (0x01E40318): o .sin vai ao decodificador 0x100, e
#    qualquer outro arquivo pelo tipo da extensao, na tabela 0x01E60D40 (wtg = 0x40, mp3 = 0x01;
#    extensao desconhecida = 0x40). No diretorio de sons, os unicos que nao sao .sin sao as vozes;
#  - nenhum desvio, imediato ou valor de 32 bits de fora da faixa aponta para dentro dela, a nao
#    ser o registro. Os "desvios" que o desmontador mostra la de fora sao tabela que nada alcanca, e
#    o valor que cai dentro, em 0x01E05AD4, e uma instrucao (CODIFICACOES_FORA).
# A trava a mais: o tipo dos dois no registro vira 0, que nenhuma das buscas casa (a exata recebe
# sempre um bit so; a de mascara exige tipo & mascara != 0). Assim eles nao sao escolhidos nem por
# um caminho que tenha escapado do mapa - um pedido de .wtg ou .mp3 sai pelo "sem decodificador" de
# fabrica.
LIVRE, LIVRE_FIM = 0x01E257E0, 0x01E2EFC4
# (registro, tipo de fabrica, os 4 primeiros ponteiros, o que e). O primeiro ponteiro do G.729 e a
# entrada da faixa; o MP3 comeca em 0x01E278C8, logo depois do G.729.
DECODIFICADORES = (
    (0x01E34838, 0x40, (0x01E257E0, 0x01E25838, 0x01E2587E, 0x01E258C8), 'G.729 (wtg)'),
    (0x01E3487C, 0x01, (0x01E2EC52, 0x01E2ECBE, 0x01E2ED60, 0x01E2ED9A), 'MP3'),
)
TAM_REGISTRO = 68
# Bytes de fora da faixa que, lidos como 32 bits, caem dentro dela sem serem ponteiro: (endereco,
# bytes, o que e). O conferir.py exige os bytes exatos, para a excecao nao esconder ponteiro nenhum.
CODIFICACOES_FORA = ((0x01E05AD4, bytes.fromhex('87e8e201'), 'a instrucao "if (r0 != r7) goto -60"'),)

# Os caminhos das vozes (v138): os 114 nomes "mnt/sdfile/res/tone/C0.*" a "E67.*" (0x01E5AB5E..0x01E5B6E0)
# ficaram mortos com as vozes (v30): a tabela de caminhos (0x01E5E8FC) so e lida em 0x01E40634, depois do
# remendo 0x01E40628 que tira da fila todo numero de voz, e o caminho do C16 (o imediato em 0x01E55AD0) fica
# no trecho que o remendo 0x01E55ABE pula. De CAMINHOS (alinhado) ate antes do caminho do B0 mora o
# .caminhos: so o que o NOSSO codigo chama ou le (nenhum simbolo de PRECISA), sem desvio de fabrica para la.
# A varredura (valor de 32 bits em todo deslocamento, par e impar; call/goto de 4 bytes da flash e da copia
# da RAM) achou um unico valor vivo apontando para dentro: o "*" da tecla * do editor no modo 123
# (0x01E60B58), que reaproveitava o fim do "C10.*"; ele vai para o "*" do B0 (0x01E5B6F8), que fica. Prova em
# docs/engenharia-reversa.md, secao 29; o conferir.py a refaz (2j). Os bytes de fabrica da faixa se conferem
# pelo sha256 antes de gravar.
CAMINHOS, CAMINHOS_FIM = 0x01E5AB60, 0x01E5B6E0
# A reserva (v140): a tabela de menu de fabrica (TABELA), morta desde a v43: o unico acesso a ela era o ponteiro
# PONTEIRO_EM, que passou ao menu_abre. O .reserva segue as regras do .caminhos, e o conferir.py refaz a varredura nela
# (2j). O montar le a tabela para os moldes antes de gravar por cima.
RESERVA, RESERVA_FIM = 0x01E62F98, 0x01E63580
# A tabela de caminhos (v144): so o 0x01E40634 a le, e o remendo 0x01E40628 tira da fila todo numero de voz, entao as
# entradas 0..117 nunca sao lidas: 472 B com as regras do .caminhos. O unico valor que aponta para a faixa e o da leitura
# (TABELA_SONS_BASE, o imediato em 0x01E40636), que so soma indice de 118 em diante. As entradas 118 a 125, os bipes, ficam.
SONS, SONS_FIM = 0x01E5E8FC, 0x01E5EAD4
TABELA_SONS_BASE = 0x01E40636
# v152: trechos dos nomes de item de fabrica, 0x01E5A766..0x01E5AA30, sem nenhum valor de 32 bits apontando para dentro, em
# nenhum deslocamento da imagem montada: quem os lia era a tabela de menu de fabrica, morta desde a v43. As mesmas regras do
# .caminhos. Entre eles ficam textos vivos (as opcoes), que nao mudam.
MORTOS = ((0x01E5A768, 0x01E5A7D0), (0x01E5A7E0, 0x01E5A82E), (0x01E5AA00, 0x01E5AA30), (0x01E5A872, 0x01E5A8A0),
          (0x01E5A9BC, 0x01E5A9E8), (0x01E5A96E, 0x01E5A98C), (0x01E5A8AE, 0x01E5A8C6), (0x01E5A90E, 0x01E5A920),
          (0x01E5A748, 0x01E5A758), (0x01E5A934, 0x01E5A942))
# v156: o codigo de fabrica do espectro que os ganchos dele deixaram sem chamador. Cinco rotinas trocadas inteiras por
# um goto na entrada (ESPECTRO_FUNCOES e ESPECTRO_B_FUNCOES), da instrucao depois do goto ao fim delas (no b_esp_freq,
# ate a segunda entrada, 0x01E45DE6, que o laco do sinal chama), e duas rotinas inteiras: a do registro do ponto
# (0x01E4AD7C, as duas chamadas trocadas pelo gancho_registra) e a da linha do limite (0x01E4AAA8, a chamada do
# grafico trocada pelo gancho_limite; as outras quatro sao do b_esp_eixo, morto). Prova sobre a imagem montada, com
# o pedaco da RAM desmontado em 0x02000000: nenhum valor de 32 bits aponta para dentro, em nenhum deslocamento, e
# nenhum desvio de fora cai dentro (docs/engenharia-reversa.md, secao 38). Recebem rotinas do mensagem.c como estao,
# e o .livre que elas deixam recebe o remoto.c.
MORTOS += ((0x01E4AB2E, 0x01E4ABDC), (0x01E4ABE0, 0x01E4AC74), (0x01E4AFC6, 0x01E4B04C), (0x01E4AD7C, 0x01E4ADFE),
           (0x01E4AAA8, 0x01E4AB2A), (0x01E4B050, 0x01E4B0A0), (0x01E45D9A, 0x01E45DE6), (0x01E4AE02, 0x01E4AE44),
           (0x01E4A9A0, 0x01E4A9C2), (0x01E4A9C6, 0x01E4A9E6))
# v164: as rotinas de fabrica (o get, o set e a exibicao) dos itens do menu que sairam (o VOICE, o LANGUAGE e o Zone Or
# Channel, ITENS_FORA) ou que trocaram de rotina na tabela nova (o CH-NAME, o ROGER, o NOISE REDUCTION e o get do
# SCRAMBLE): so a tabela de fabrica, morta desde a v43 (o .reserva), apontava para elas. Cada faixa vai da entrada a
# entrada seguinte, e a instrucao antes dela e um retorno ou um goto. Prova sobre a imagem de fabrica e a montada: nenhum
# desvio de 2 ou de 4 bytes de fora cai dentro (os da copia da RAM pelo endereco de la, e os do codigo nosso), e nenhum
# valor de 32 bits aponta para dentro, em nenhum deslocamento (docs/engenharia-reversa.md, secao 39). Recebem rotinas
# que so o nosso codigo chama (o conferir.py 2b recusa as do PRECISA nelas), e o .text que elas deixam recebe o roger.
MORTOS += ((0x01E3E25A, 0x01E3E32C), (0x01E3C6E8, 0x01E3C7AA), (0x01E3C7BE, 0x01E3C82E), (0x01E3CDAA, 0x01E3CDE2),
           (0x01E39928, 0x01E39956), (0x01E3D0E0, 0x01E3D10C), (0x01E3C91E, 0x01E3C946), (0x01E3C9A8, 0x01E3C9D0),
           (0x01E3D058, 0x01E3D06C), (0x01E3E242, 0x01E3E256))
# v173: os corpos das rotinas de fabrica que desenham o radio (RADIO_B_FUNCOES), da instrucao depois do goto ao comeco
# da rotina seguinte (o da frequencia a partir de 0x01E449C0: a tabela do radio que mora nele pede 4 B de alinhamento).
MORTOS += ((0x01E449C0, 0x01E44B28), (0x01E44B2C, 0x01E44C68), (0x01E44FB4, 0x01E4508C), (0x01E4519C, 0x01E4526C),
           (0x01E4907C, 0x01E49184))
# v174: o que o menu do radio novo deixa sem uso: a exibicao, o titulo e o get do MEMCH de fabrica (so as tabelas velhas
# apontavam para eles; o set 0x01E3D462 fica, as listas o chamam) e as duas tabelas velhas (so o 0x01E49026 e o 0x01E49A3C
# apontavam para elas, e o montar os troca); o item zerado depois de cada uma fica.
MORTOS += ((0x01E3D1DA, 0x01E3D284), (0x01E61168, 0x01E611F4), (0x01E6137C, 0x01E61424))
# v186: o corpo da 0x01E45BD2, o tom achado do scan QT (RADIO_B_FUNCOES), da instrucao depois do goto a rotina seguinte.
MORTOS += ((0x01E45BD6, 0x01E45CBA),)
CAMINHOS_SHA256 = '8080d5e5e38c725b194295fa99e78806369f0dbda4ed50024e4568bba5fc3934'
CAMINHOS_REMENDOS = ((0x01E60B58, bytes.fromhex('25ace501'), bytes.fromhex('f8b6e501'),
                      'editor 123: o "*" da tecla * no caminho do B0, fora da faixa'),)
# Os valores de fora que caem na faixa e estao mortos (inicio, fim, o que e): o conferir.py exige os bytes de
# fabrica e os remendos das vozes que os matam.
CAMINHOS_MORTOS = ((0x01E55AD0, 0x01E55AD6, 'o caminho do C16 no main, no trecho que o remendo pula'),)

# A tela principal B (v35, src/tela.c): treze rotinas de fabrica que desenham a tela de dois VFOs
# ganham um desvio de 4 bytes na entrada (goto para o desvio_* do tela.c, na faixa .livre). O
# desvio chama o gancho em C (b_*) com os argumentos da rotina; se ele desenhou a tela B, volta a quem
# chamou com r0..r3 intactos; se nao, refaz as instrucoes de fabrica que o goto cobriu e segue a
# rotina. (entrada, bytes de fabrica cobertos - instrucoes inteiras, sem nada relativo ao endereco -,
# desvio, gancho em C, o que e.) Conferido no desmontado de fabrica: nenhum desvio nem constante cai
# dentro dos bytes cobertos, e nenhuma das treze le argumento da pilha de quem chama.
TELA_DESVIOS = (
    (0x01E3C132, bytes.fromhex('7704e29e'), 'desvio_tela', 'b_tela', 'a tela de dois VFOs inteira'),
    (0x01E3ADBC, bytes.fromhex('7704c0ff406f4001'), 'desvio_envia', 'remoto_envia',
     'o envio ao LCD: a lanterna segura a tela branca; o espelho do controle remoto (v156)'),
    (0x01E3B05C, bytes.fromhex('7604e29d'), 'desvio_barra', 'b_barra', 'a barra de cima'),
    (0x01E3B03E, bytes.fromhex('c1ff80460100'), 'desvio_nivel_bateria', 'b_barra', 'o nivel da bateria'),
    (0x01E3AE50, bytes.fromhex('7504e29d'), 'desvio_cadeado', 'b_barra', 'o icone do cadeado'),
    (0x01E3AF1E, bytes.fromhex('7904e29a'), 'desvio_bateria', 'b_bateria', 'a pilha (e a bateria fraca piscando)'),
    (0x01E3AEB0, bytes.fromhex('7604e29d'), 'desvio_monitor', 'b_monitor', 'o icone MO'),
    (0x01E453E0, bytes.fromhex('760440e09217'), 'desvio_evidencia', 'b_evidencia', 'o lado em evidencia (troca de canal)'),
    (0x01E4B29C, bytes.fromhex('7504e29b'), 'desvio_numero', 'b_digitando', 'o numero de canal sendo digitado'),
    (0x01E4B1DE, bytes.fromhex('7804e29a'), 'desvio_freq_digitada', 'b_digitando', 'a frequencia sendo digitada'),
    (0x01E413BE, bytes.fromhex('7604e29e'), 'desvio_lado', 'b_lado', 'um lado'),
    (0x01E3B2C4, bytes.fromhex('7a04e29c'), 'desvio_informacoes', 'b_lado', 'a linha de informacoes'),
    (0x01E3B592, bytes.fromhex('7c04e29c'), 'desvio_medidor', 'b_medidor', 'o medidor (RX)'),
    (0x01E40F1C, bytes.fromhex('7604e29e'), 'desvio_transmissao', 'b_transmissao', 'a transmissao (inicio e fim)'),
    # v37, as outras telas (src/telas.c): os ajustes do radio (modo de tela 2) e o scan QT (modo 17); o redesenho, a
    # frequencia, o nome, o medidor S e a frequencia digitada do radio sao trocados inteiros desde a v173
    # (RADIO_B_FUNCOES)
    (0x01E44C68, bytes.fromhex('7d04e299'), 'desvio_radio_ajustes', 'b_radio_ajustes', 'a seta e os ajustes do radio'),
    (0x01E45A82, bytes.fromhex('7604e29a'), 'desvio_scanqt', 'b_scanqt', 'o scan QT (titulo e estado)'),
    # v38: o editor de nome (tipo 7 editando) - o indicador do modo, que desenha o editor inteiro, e a
    # moldura direto no LCD (0x01E4865C le a cor da pilha de quem chama: o desvio so a le se voltar a
    # rotina de fabrica, com a pilha ja como estava)
    (0x01E48720, bytes.fromhex('7604e29c'), 'desvio_editor_modo', 'b_editor_modo', 'o editor de nome (indicador do modo)'),
    (0x01E4865C, bytes.fromhex('7e042916'), 'desvio_editor_quadro', 'b_editor_quadro', 'a moldura do editor (direto no LCD)'),
    # v60: a luz da tela (0x01E394D6), por PWM no TIMER2 e no canal de saida 2 (tela.c); nada desvia para
    # dentro dos 8 bytes cobertos ([--sp] = rets; r1 = 83584)
    (0x01E394D6, bytes.fromhex('1004c1ff80460100'), 'desvio_luz', 'b_luz', 'a luz da tela (PWM)'),
    # v62: a leitura do nivel do sinal (0x01E46166), que no menu poe na barra quem recebe (tela.c); nada
    # desvia para dentro dos 8 bytes cobertos ([--sp] = {rets, r7-r4}; r5 = 83584)
    (0x01E46166, bytes.fromhex('7704c5ff80460100'), 'desvio_sinal', 'b_sinal', 'a leitura do nivel do sinal (menu: quem recebe)'),
)
# v173: as rotinas de fabrica que desenham o radio (o modo de tela 2) sao trocadas inteiras por um goto na entrada, para o
# gancho em C (tela.c), e o corpo delas, da instrucao depois do goto ao comeco da rotina seguinte, vira espaco de codigo
# (.mortos31 a 35). Ate a v172 eram desvios da tela B, que voltavam a rotina de fabrica fora do modo 2. Provado no
# desmontado de fabrica (docs/engenharia-reversa.md, secao 44): os corpos so desenham (na pilha e na memoria de video,
# pelo janela() e pelo envia(), e os auxiliares 0x01E448A4, 0x01E44920 e 0x01E38988 tambem), e o que gravam fora disso
# o gancho grava sempre: a banda e a faixa do AM (0x01E44FD6, 0x01E45020) e o nivel do medidor S (0x01E451BA). Nenhuma
# delas devolve valor (todas terminam no envia()), e o conferir.py (2j) prova que nada aponta nem desvia para dentro
# dos corpos.
RADIO_B_FUNCOES = (
    (0x01E44FB0, bytes.fromhex('7704e29b'), 'b_radio', 'o radio inteiro'),
    (0x01E449BA, bytes.fromhex('7904e29a'), 'b_radio_freq', 'a frequencia do radio'),
    (0x01E44B28, bytes.fromhex('7504e295'), 'b_radio_nome', 'o nome da memoria do radio'),
    (0x01E45198, bytes.fromhex('7b04e29c'), 'b_radio_sinal', 'o medidor S do radio'),
    (0x01E49078, bytes.fromhex('7704e29b'), 'b_radio_digita', 'a frequencia digitada no radio'),
    # v186: o tom que o scan QT achou (modo 17), que a de fabrica escrevia no lugar do estado da tela antiga, por cima
    # do cartao do SCANNING. Os tres chamadores (0x01E47050, 0x01E479D8 e 0x01E47E7E) sao da busca de tom e nao leem o
    # que ela devolve; o corpo so escreve na pilha (o texto, pelo sprintf 0x01E19DCC) e na memoria de video (janela(),
    # escreve() e envia()) - docs/engenharia-reversa.md, secao 49.
    (0x01E45BD2, bytes.fromhex('7704e29a'), 'b_scanqt_tom', 'o tom achado do scan QT'),
)
RADIO_B_FIM = {0x01E44FB0: 0x01E4508C, 0x01E449BA: 0x01E44B28, 0x01E44B28: 0x01E44C68, 0x01E45198: 0x01E4526C,
               0x01E49078: 0x01E49184, 0x01E45BD2: 0x01E45CBA}
# Os ajustes do radio (0x01E44C68) gravam o valor alem de desenhar: o gancho chama a de fabrica
# inteira por aqui (os bytes que o desvio cobre e a volta) e depois desenha.
AJUSTES_FABRICA = ('radio_ajustes_fabrica', 0x01E44C68)

# Chamadas do envia() de fabrica (0x01E3ADBC) que passam a chamar um gancho da tela B (src/tela.c),
# que desenha a faixa dela no lugar ou, fora da tela dela, chama o envia() como antes. (sitio,
# gancho, o que e.) Todas conferidas no desmontado de fabrica: 4 bytes de "call envia".
ENVIA_ERA = 0x01E3ADBC
ENVIA_SITIOS = (
    # v37: o motor de menus (0x01E489E0), o titulo e cada linha
    (0x01E48E82, 'gancho_menu_titulo', 'menu: titulo do item'),
    (0x01E48ECA, 'gancho_menu_linha', 'menu: cada linha de opcao'),
    # v37: "Radio Initialization / Please Wait..." na partida do radio (0x01E4A780..0x01E4A7D4, com o
    # modo de tela ja em 2, gravado em 0x01E4A612)
    (0x01E4A7D4, 'gancho_radio_inicio', 'espera da partida do radio'),
    # v38: a piscada do menu no laco do sinal - o numero do item e, editando, a linha do cursor na
    # fonte de fabrica (0x01E47062, 0x01E47290, 0x01E472EA, 0x01E47332 e o cursor do editor de nome)
    (0x01E476E4, 'gancho_menu_pisca', 'menu: piscada do laco do sinal'),
    # v38: os dois envia() dos ajustes do radio (0x01E44C68), que o gancho dela roda e depois redesenha
    (0x01E44CA8, 'gancho_radio_mudo', 'radio: a seta dos ajustes de fabrica'),
    (0x01E44FA8, 'gancho_radio_mudo', 'radio: a fileira dos ajustes de fabrica'),
    # v38: o "SEEK..." que a interface escreve no lugar da frequencia (0x01E4D3D4..0x01E4D3F8)
    (0x01E4D3F8, 'gancho_radio_seek', 'radio: SEEK...'),
    # v38: a troca de modulacao (set do item Modulation do menu do radio, 0x01E3DE52): o titulo em
    # chines e em ingles; o "Please Wait..." depois dele vira nop (NOP_SITIOS)
    (0x01E3DEBE, 'gancho_radio_inicio', 'radio: troca de modulacao (chines)'),
    (0x01E3DEEA, 'gancho_radio_inicio', 'radio: troca de modulacao'),
    # v38: a caixa do DTMF (tecla #, modo de tela 7): abrindo, nos dois lados, e a cada digito
    (0x01E4DA88, 'gancho_dtmf', 'DTMF: a caixa'),
    (0x01E4A93C, 'gancho_dtmf', 'DTMF: os digitos'),
    # v38: a tensao na partida (0x01E55E9C, mensagem de partida em tensao)
    (0x01E55F40, 'gancho_tensao', 'tensao na partida'),
    # v52: a caixa da tensao com o 0 segurado (0x01E4CF1C) saiu na v198: a acao 33 abre o QUICK ACCESS (MENU_DESVIOS)
    # v38: a linha do texto do editor de nome ("%15s" em y 110), que o desvio do indicador ja desenhou
    (0x01E48FE0, 'gancho_editor_linha', 'editor de nome: a linha do texto'),
)
# Chamadas do envia() de fabrica que viram dois nop (00 00, o de 0x01E0019A): o que elas mandariam
# ja esta na tela B. (sitio, o que e.)
NOP_SITIOS = (
    (0x01E3DF10, 'radio: o "Please Wait..." da troca de modulacao, ja na espera da tela B'),
)
NOP = bytes.fromhex('00000000')

# A troca de banda do radio (0x01E3DDBA) desliga o chip e espera 0,6 s (0x01E3DBCC) e depois espera
# mais duas vezes 1,5 s (ESPERA_2MS(750)) antes de liga-lo, nos dois caminhos: SSB (0x01E3DDE0,
# 0x01E3DDEC) e FM/AM (0x01E3DE06, 0x01E3DE12). Na v40 cada uma das duas vira 0,25 s: "r0 = 750" vira
# "r0 = 125", a mesma instrucao (imediato de 16 bits), e a troca de modulacao fica ~2,5 s mais rapida.
ESPERAS_RADIO = (0x01E3DDE0, 0x01E3DDEC, 0x01E3DE06, 0x01E3DE12)
ESPERA_ANTES, ESPERA_NOVA = bytes.fromhex('40e0ee02'), bytes.fromhex('40e07d00')
ENVIA_GANCHOS = tuple(sorted({g for _, g, _ in ENVIA_SITIOS}))
TELA_SIMBOLOS = tuple(d for _, _, d, _, _ in TELA_DESVIOS) + tuple(sorted({g for _, _, _, g, _ in TELA_DESVIOS}))
# O que o firmware chama no tela.o: os desvios, os ganchos e o envio e a limpeza da tela principal.
NA_LIVRE = TELA_SIMBOLOS + ('gancho_envia', 'gancho_limpa', 'radio_ajustes_fabrica') + ENVIA_GANCHOS

PRECISA = ('gancho_cabo', 'gancho_scan', 'gancho_envia', 'gancho_limpa', 'gancho_tecla_espectro',
           'gancho_espectro', 'gancho_registra', 'gancho_avanca', 'gancho_janela', 'gancho_coluna', 'mostra_pico',
           'espectro_pontos', 'espectro_passo', 'espectro_rotulos',
           'roger_le', 'roger_grava', 'roger_opcoes', 'gancho_roger_tons',
           'watch_le', 'watch_grava', 'watch_opcoes', 'titulo_watch', 'tdr_grava',
           'mdf_c_le', 'mdf_c_grava', 'titulo_mdf_c', 'menu_tabela', 'gancho_troca_dw',
           'gancho_volta_dw', 'gancho_ab', 'gancho_menu_fecha', 'gancho_luz', 'mic_le', 'mic_grava', 'mic_exibe', 'titulo_mic',
           'gancho_ajustes', 'gancho_tx_abc', 'gancho_tx_desarma', 'gancho_tx_volta', 'gancho_tx_recusada',
           'titulo_txabc', 'txabc_opcoes',
           'scramble_le', 'scramble_grava', 'scramble_freqs', 'scramble_valor', 'scramble_posicao',
           'scramble_opcoes', 'gancho_partida',
           'titulo_ativo', 'titulo_canais', 'titulo_nome') + TELA_SIMBOLOS + ('radio_ajustes_fabrica',) + ENVIA_GANCHOS


def codigo_ligado(elf, secao='.text', vazia=None):
    """(endereco, conteudo) de uma secao do bancos.elf, lidos do cabecalho de secoes do ELF32. Com vazia (o comeco da
    faixa), a secao que o ligador nao criou (nada foi posto nela) vale vazia ali."""
    e = open(elf, 'rb').read()
    shoff = struct.unpack_from('<I', e, 0x20)[0]
    tam, quantas, nomes = struct.unpack_from('<HHH', e, 0x2E)
    secoes = [struct.unpack_from('<10I', e, shoff + i * tam) for i in range(quantas)]
    base_nomes = secoes[nomes][4]
    for nome, _, _, endereco, deslocamento, tamanho, *_ in secoes:
        if e[base_nomes + nome:e.index(b'\0', base_nomes + nome)] == secao.encode():
            return endereco, e[deslocamento:deslocamento + tamanho]
    if vazia is not None:
        return vazia, b''
    raise SystemExit(f'{elf} nao tem secao {secao}')


def secao_ligada(codigo, secao, inicio, fim, vazia=False):
    """Uma secao do bancos.elf, conferida: ligada para inicio e cabendo ate fim (com vazia, a que nao existe vale
    vazia: uma faixa morta que ainda nao recebeu nada, v164)."""
    endereco, conteudo = codigo_ligado(os.path.splitext(codigo)[0] + '.elf', secao, inicio if vazia else None)
    if endereco != inicio or endereco + len(conteudo) > fim:
        raise SystemExit(f'{secao} ligada para {endereco:#x}..{endereco + len(conteudo):#x}, fora de '
                         f'{inicio:#x}..{fim:#x}. Recusado.')
    return conteudo


def confere_ligacao(codigo, blob):
    """O bloco gravado em ENDERECO_CODIGO tem de ser o .text, ligado exatamente para ali."""
    elf = os.path.splitext(codigo)[0] + '.elf'
    endereco, conteudo = codigo_ligado(elf)
    if endereco != ENDERECO_CODIGO:
        raise SystemExit(f'o .text foi ligado para {endereco:#x}, mas o codigo e gravado em '
                         f'{ENDERECO_CODIGO:#x}: todo gancho cairia fora do lugar. Recusado.')
    if conteudo != blob:
        raise SystemExit(f'{codigo} nao e o .text de {elf}. Recusado.')
    return endereco


def le_simbolos(caminho):
    """Le a saida do llvm-nm ("endereco T nome") e confere que nao falta nenhum simbolo."""
    tabela = {}
    with open(caminho) as f:
        for linha in f:
            partes = linha.split()
            # R: as secoes so de dados, que o llvm-nm nao marca T (v176: os ajustes do menu do radio, o mortos37 e o 38)
            if len(partes) == 3 and partes[1] in 'TtR':
                tabela[partes[2]] = int(partes[0], 16)
    faltando = [n for n in PRECISA if n not in tabela]
    if faltando:
        raise SystemExit(f'faltam simbolos em {caminho}: {", ".join(faltando)}')
    return tabela


S = {}   # preenchido em main() a partir do arquivo de simbolos

# Campos de um item de menu (28 bytes, compactado, confirmado no motor 0x01E489E0):
#   +0 flags | +1 valor maximo (u16) | +3 get | +7 set | +0xb nome | +0xf nome_cn
#   +0x13 exibe (ou lista de opcoes em ingles) | +0x17 opcoes em chines | +0x1b id do item
# Os dois ultimos campos nao sao tocados: ficam como estavam no item aproveitado. O motor le o
# maximo como u16 (h[0x14C0E]) e aceita 960 - e o que ele mesmo faz com o MEMCH em Full Channel.
CAMPO = {'get': 3, 'set': 7, 'nome': 0xB, 'nome_cn': 0xF, 'exibe': 0x13, 'opcoes_cn': 0x17}
FLAGS_NUMERO = 0x80   # +0x13 e funcao de exibicao, chamada por linha desenhada (como era a zona)
FLAGS_LISTA = 0x84    # v140: tambem o numero digitado, o tipo 4
FLAGS_EDITOR = 0x07   # abre o editor de texto (como o CH-NAME)

# A tabela viva do menu principal, com 53 itens de 28 bytes (o item 0 e o SQL), seguida do item
# zerado que a encerra. Quem a carrega e o laco da interface, em PONTEIRO_EM, com "r0 = 13368;
# r5 = r6 + r0" (r6 = 0x01E5FB60) - por ser soma de registradores, procurar o endereco pronto no
# desmontado nao acha nada.
#
# A tabela nova (54 itens) e gravada NO LUGAR da original: 53 itens + o item zerado = 54 vagas,
# exatamente. Ate a v18 ela ia para a area livre da imagem, depois do codigo, com o ponteiro trocado
# - e ocupava 1512 dos 3294 bytes da area livre. Provado em 2026-10-24 que mais nada le a tabela
# original: o unico acesso e este ponteiro (a unica carga de 13368 no firmware); nenhum ponteiro de
# dados nem constante de 32 bits cai dentro dela; as outras duas contagens de itens (0x01E4B3FE,
# 0x01E4C3C4) apontam a estrutura do menu para OUTRAS tabelas antes de contar; e as tres constantes
# com valor na faixa de deslocamentos (13720, 13912, 14357) sao conta e registradores do chip de
# radio, nao enderecos. O ponteiro fica como esta e so e conferido.
TABELA = 0x01E62F98
ITENS_ORIGINAIS = 53
TAM_ITEM = 0x1C
VAGAS = ITENS_ORIGINAIS + 1                        # os itens de fabrica + o item zerado do fim
PONTEIRO_EM = 0x01E4CBB2
PONTEIRO_ANTES = bytes.fromhex('40e03834651c')     # r0 = 13368 ; r5 = r6 + r0
# v43: a tabela nova sai do lugar da original e vai para a faixa livre, no vetor menu_tabela do
# tela.c (64 vagas): a original tinha 54, e o WATCH, o CH-C e o MDF-C nao cabiam. O ponteiro vira
# "r5 = menu_tabela" (c5 ff + 32 bits), os mesmos 6 bytes. O r0 que o calculo deixava nao e lido:
# a chamada seguinte (0x01E3AC52) o sobrescreve antes de ler, e o r6 e sobrescrito em 0x01E4CBC0.
# Mais nada le a tabela original (ver acima): o resto do firmware a acha pelo ponteiro que este
# trecho guarda em [0x14BF4] (0x01E4CBC4).
# v53: os 6 bytes viram "call menu_abre; r5 = r0" (05 16, a codificacao de 0x01E2A43A): menu_abre
# devolve a tabela e, se o menu foi fechado de dentro de um grupo, poe o grupo em [+6], que a entrada
# le logo depois (0x01E4CBCA). Na chamada, r1..r3 estao mortos (escritos antes de lidos depois dela)
# e o r4 (0, lido em 0x01E4CBC6) a chamada preserva.
MENU_VAGAS = 128                                   # v187: 128, no TEMPRA; v65: 87 com as pastas MORSE e APRS; v108: 97 com o EQ; v112: 95; v113: 96; v144: 95; v167: 97; v178: 98
TABELA_SIMBOLO = 'menu_tabela'
TEXTOS_SIMBOLO, TEXTOS_VAGAS = 'menu_textos', 704   # Includes the QSK DELAY menu item.
R5_R0 = bytes.fromhex('0516')

# v53: os grupos do menu (src/telas.c), um nivel acima dos itens, a pedido do dono. Cada item fica em
# um grupo so, pelo nome que o radio mostra; grupos e itens entram em ordem alfabetica (sorted), para
# um item novo cair sozinho no lugar. Grupo de um item so desde a v59 (o CALIBRATION): com 1 item, o
# EXIT editando fechava o menu inteiro, como nos menus rapidos (0x01E4D53C: "if (conta == 1)" vai a
# saida); o desvio_menu_um (MENU_DESVIOS) o faz voltar a lista do grupo.
GRUPOS = {
    'AUDIO': ('EXPANDER', 'NOISE GATE', 'DE-EMPHASIS', 'EQ BASS RX', 'EQ TREBLE RX'),   # v190: o SQUELCH e o TAIL CUT foram para a SQL
    'BANKS': ('ACTIVE', 'CHANNELS', 'NAME'),
    'CALIBRATION': ('CRYSTAL FINE',),
    'CHANNEL': ('BANDWIDTH', 'BUSY LOCK', 'ENCRYPT', 'RX MODULATION', 'SCRAMBLE', 'STEP', 'TX POWER'),
    'DISPLAY': ('BACKLIGHT TIME', 'BRIGHTNESS', 'MENU EXIT TIME', 'POWER-ON MSG', 'SHOW A', 'SHOW B', 'SHOW C'),
    'DTMF': ('DTMF CODE', 'DTMF DELAY', 'DTMF GROUP', 'DTMF SIDETONE'),
    'KEYS': ('AUTOLOCK', 'KEY BEEP', 'PF2', 'PF2 LONG', 'PF3', 'PF3 LONG'),
    'CH MEMORY': ('CH NAME', 'DELETE', 'SAVE'),
    'MIC': ('COMPRESSOR', 'MIC AGC', 'MIC GAIN', 'NOISE REDUCTION',    # a NR e do microfone (v80)
            'EQ BASS TX', 'EQ TREBLE TX'),                             # v108
    'REPEATER': ('OFFSET', 'RPT TAIL CUT', 'RPT TAIL DELAY', 'TONE BURST', 'TX SHIFT'),
    'SCAN': ('RESUME TIME', 'SCAN ADD', 'SCAN LAMP', 'SCAN RESUME', 'STOP BEEP', 'THRESHOLD'),   # v167: o THRESHOLD; v190: os tempos
    'SYSTEM': ('ALARM MODE', 'BATTERY SAVE', 'BLUETOOTH', 'CABLE SPEED', 'KEYPAD', 'MEMORY', 'RESET',   # v178: o CABLE SPEED; v187: o MEMORY
               'VERSION'),                                                                  # v207: o KEYPAD (ajustes.c)
    'TONES': ('RX CTCSS', 'RX DCS', 'TX CTCSS', 'TX DCS'),
    'TX': ('ROGER', 'TX TIMEOUT', 'VOX', 'VOX DELAY'),
    'WATCH': ('MULTI WATCH', 'RX WAKE', 'TX SIDE', 'WATCH'),   # v204: o RX WAKE (ajustes.c)
}
# v141: os nomes claros, os mesmos do UV-17L, no lugar dos de fabrica: o indice do item e o simbolo do nome novo
# (bancos.c), que o GRUPOS lista. RAPIDA_NOMES: os menus rapidos que mostram um deles, a tabela e o simbolo.
RENOMES = {0: 'nome_squelch', 2: 'nome_tx_power', 5: 'nome_bandwidth', 6: 'nome_backlight', 7: 'nome_multi_watch',
           8: 'nome_key_beep', 9: 'nome_tx_timeout', 14: 'nome_rx_ctcss', 15: 'nome_rx_dcs', 16: 'nome_tx_ctcss',
           17: 'nome_tx_dcs', 23: 'nome_busy_lock', 24: 'nome_scan_resume', 26: 'nome_pf2_long', 29: 'nome_tx_shift',
           31: 'nome_dtmf_group', 33: 'nome_dtmf_sidetone', 36: 'nome_tone_burst', 37: 'nome_dtmf_delay',
           40: 'nome_rpt_tail_cut', 41: 'nome_rpt_tail_delay', 42: 'nome_show_a', 43: 'nome_show_b',
           45: 'nome_tail_cut', 46: 'nome_alarm_mode'}
RAPIDA_NOMES = ((0x01E5E574, 'nome_scan_resume'), (0x01E5E61C, 'nome_tx_power'), (0x01E5E654, 'nome_squelch'),
                (0x01E5E68C, 'nome_multi_watch'), (0x01E5E6C4, 'nome_tx_ctcss'), (0x01E5E6FC, 'nome_tx_shift'))
ITENS_POR_GRUPO = 8       # o maior grupo (o APRS, v76); a janela de pasta mostra 6 linhas e rola o resto (telas.c, pasta_cena)
# v55: as marcas de cada item (grupo, nome), no menu_textos: SEM_VALOR nao mostra o "L" do valor na
# janela de pasta (acoes, e a lista dos canais do banco); VARIOS continua editando depois do OK, para
# marcar varios seguidos, e o EXIT sai (b_menu_marca, tela.c).
# v138: NOMEIA, depois do OK da lista do SAVE e do CH NAME, abre o editor do nome (lista_editor_abre).
# v140: LISTA, as listas de canais, com as setas e o EXIT delas (mensagem.c).
# v141: BANKS, as listas dos bancos; VFO e CANAL, o que so vale num modo, e no outro abre com o aviso.
MARCA_SEM_VALOR, MARCA_VARIOS, MARCA_NOMEIA, MARCA_LISTA, MARCA_BANKS, MARCA_VFO, MARCA_CANAL = 1, 2, 4, 8, 16, 32, 64
MENU_MARCAS = {('BANKS', 'ACTIVE'): MARCA_LISTA | MARCA_BANKS | MARCA_VARIOS,
               ('BANKS', 'CHANNELS'): MARCA_LISTA | MARCA_BANKS | MARCA_VARIOS | MARCA_SEM_VALOR,
               ('BANKS', 'NAME'): MARCA_LISTA | MARCA_BANKS | MARCA_NOMEIA | MARCA_SEM_VALOR,
               ('REPEATER', 'OFFSET'): MARCA_VFO, ('REPEATER', 'TX SHIFT'): MARCA_VFO, ('SCAN', 'SCAN ADD'): MARCA_CANAL,
               ('CH MEMORY', 'CH NAME'): MARCA_LISTA | MARCA_NOMEIA,
               ('CH MEMORY', 'DELETE'): MARCA_LISTA | MARCA_VARIOS, ('CH MEMORY', 'SAVE'): MARCA_LISTA | MARCA_NOMEIA,
               ('SYSTEM', 'RESET'): MARCA_SEM_VALOR}

# Como o firmware conta os itens varrendo a tabela ate o item zerado, e a tabela nova ocupa a vaga
# dele, a contagem e trocada por uma constante na propria chamada que a pedia (4 bytes, no lugar
# exato) - assim a varredura nunca passa do fim.
CONTAGEM_EM = 0x01E4CBE8
CONTAGEM_ANTES = bytes.fromhex('bfea17ee')         # call FUN_01E4A81A (conta itens da tabela)

# Itens dos bancos na tabela nova. Eles entram JUNTOS, no lugar do Zone Or Channel e do ZONE (que
# saem, ver ITENS_FORA), com todos os outros itens de fabrica. Cada um copia o molde de um item do
# mesmo tipo que funciona (o
# ZONE para numero com exibicao propria, o CH-NAME para o editor de texto), o que traz de graca os
# campos que nao mexemos: opcoes em chines (+0x17) e numero do aviso falado (+0x1B, 0 nos dois
# moldes = nao fala nada).
ZONE, ZONA_OU_CANAL, CH_NAME = 11, 10, 19
# Itens de fabrica que NAO entram na copia, a pedido do usuario: o ZONE e o "Zone Or Channel"
# (escolher entre navegar por zona ou por canal cheio), que sem o ZONE nao tem mais serventia. Com
# eles fora, os 54 itens da tabela nova cabem exatamente nas 54 vagas da original (ver VAGAS).
# O VOICE (indice 21, liga e desliga as vozes) sai tambem (v30): as vozes nao tocam mais. E o
# LANGUAGE (indice 22, get 0x01E3C9A8 e set 0x01E3C9B8) sai na v37: o radio fica sempre em ingles, e
# o gancho da partida zera o idioma (bancos.c).
VOICE_ITEM, LANGUAGE_ITEM = 21, 22
ITENS_FORA = (ZONA_OU_CANAL, ZONE, VOICE_ITEM, LANGUAGE_ITEM)
# Itens de fabrica que ficam, mas com campos trocados na tabela nova. O ROGER (indice 20) ganha o
# BEEP 2 e o BEEP 3: quantidade de opcoes 5 (o "maximo" de um item de lista e a quantidade de
# opcoes - era 3), get e set nossos (posicao no menu <-> valor gravado) e a tabela de nomes das
# opcoes (as de fabrica moram na RAM, em 0x6E3C/0x6E30, com outros dados colados depois - nao
# crescem no lugar). Sem o chines (v37), o campo das opcoes em chines aponta a mesma tabela inglesa.
# Detalhes no bancos.c.
ROGER_ITEM = 20
# O SCRAMBLE (indice 47) passa a ter 9 opcoes, OFF e de 2700 a 3400 Hz em ordem crescente, com get
# e set nossos (posicao no menu <-> valor gravado; o set grava pelo de fabrica). Detalhes no bancos.c.
SCRAMBLE_ITEM = 47
# O TDR (indice 7, a dupla escuta) ganha o set nosso (v42): no WATCH em SINGLE ele fica em 0. O de
# fabrica (0x01E3957C) so grava o byte. O MDF-A (indice 42) e o molde do MDF-C.
TDR_ITEM = 7
VERSION_ITEM = 52     # v187: o molde do MEMORY (flags 0x88, so leitura, exibicao por linha em 0x01E3D006)
MDF_A_ITEM = 42
# O TX-A/B (indice 44: OFF, A e B) vira TX-A/B/C (v50): quatro opcoes, com o C, e o titulo novo. O get
# e o set de fabrica (0x01E3CA30 / 0x01E3CA40) so copiam o byte b[0x14B7F] e ficam; o C so vale no
# PTT, pelos ganchos da TX (bancos.c).
TX_AB_ITEM = 44
ITENS_MUDADOS = {ROGER_ITEM: dict(maximo=11, get='roger_le', set='roger_grava',   # v192: 3 CUSTOM e 3 SOUND
                                  exibe='roger_opcoes', opcoes_cn='roger_opcoes'),
                 TDR_ITEM: dict(set='tdr_grava'),
                 SCRAMBLE_ITEM: dict(maximo=9, get='scramble_le', set='scramble_grava',
                                     exibe='scramble_opcoes', opcoes_cn='scramble_opcoes'),
                 TX_AB_ITEM: dict(maximo=4, nome='titulo_txabc', nome_cn='titulo_txabc',
                                  exibe='txabc_opcoes', opcoes_cn='txabc_opcoes')}

# Na rotina que aplica o scramble (0x01E408E2), o trecho que escolhe a frequencia de inversao:
#   0x01E4092E  40 21              r0 = 1
#   0x01E40930  34 e8 01 00        if (r4 == 1) {
#   0x01E40934  40 20                  r0 = 0 }
#   0x01E40936  c1 ff 18 8b e6 01  r1 = 0x01E68B18          (tabela de fabrica, 2 entradas)
#   0x01E4093C  d8 ed 18 10        r1 = h[r1 + r0<<1]       (fica: le a frequencia)
# r4 e o valor gravado no canal (chega em r0 e a rotina o guarda em r4, que a chamada de 0x01E4092A
# preserva). Vira "r0 = r4 & 0xF; nop; r1 = scramble_freqs", e a frequencia sai da nossa tabela
# pelo valor. As codificacoes sao as do proprio firmware: 40 16 (r0 = r4, 0x01E005E6), 60 e1 0f 00
# (r0 = r0 & 0xF, 0x01E00350) e 00 00 (nop, 0x01E0019A). A tabela de fabrica fica intacta.
SCRAMBLE_EM = 0x01E4092E
SCRAMBLE_ANTES = bytes.fromhex('4021' '34e80100' '4020' 'c1ff188be601')


def monta_scramble():
    """Os 14 bytes novos do trecho que escolhe a frequencia de inversao."""
    return bytes.fromhex('4016' '60e10f00' '0000' 'c1ff') + struct.pack('<I', S['scramble_freqs'])
ITENS = [
    # v42: quantas frequencias a tela principal mostra (bancos.c), uma lista no molde do TDR - as
    # opcoes vao no campo de exibir e no das opcoes em chines, como as do ROGER (a exibicao da C, o
    # MDF-C, fica depois do MDF-B: ITENS_DEPOIS). O CH-C, o canal da C, saiu na v53: a C e um lado
    # como o A e o B desde a v49, e a tecla A/B sempre chega nela no TRIPLE (gancho_ab, bancos.c)
    dict(nome='WATCH', molde=TDR_ITEM, flags=0, maximo=3, get='watch_le', set='watch_grava',
         titulo='titulo_watch', exibe='watch_opcoes', opcoes_cn='watch_opcoes'),
    # v141: as tres listas dos BANKS, no motor das listas de canais (mensagem.c)
    dict(nome='ACTIVE', molde=ZONE, flags=FLAGS_LISTA, maximo=960, get='lista_le', set='ativo_grava',
         titulo='titulo_ativo', exibe='lista_exibe'),
    dict(nome='NAME', molde=ZONE, flags=FLAGS_LISTA, maximo=960, get='lista_le', set='nome_grava',
         titulo='titulo_nome', exibe='lista_exibe'),
    dict(nome='CHANNELS', molde=ZONE, flags=FLAGS_LISTA, maximo=960, get='lista_le', set='canais_grava',
         titulo='titulo_canais', exibe='lista_exibe'),
    # v167: o S minimo para a busca parar (bancos.c), uma lista no molde do TDR, como o BRIGHTNESS
    dict(nome='THRESHOLD', molde=TDR_ITEM, flags=0, maximo=9, get='limiar_le', set='limiar_grava',
         titulo='titulo_limiar', exibe='limiar_opcoes', opcoes_cn='limiar_opcoes'),
    # v178: a velocidade da serial do cabo (bancos.c), uma lista no molde do TDR; o set grava e reinicia o radio
    dict(nome='CABLE SPEED', molde=TDR_ITEM, flags=0, maximo=3, get='cabo_le', set='cabo_grava',
         titulo='titulo_cabo', exibe='cabo_opcoes', opcoes_cn='cabo_opcoes'),
    # v187: o estado das memorias (bancos.c, memoria_exibe), tres linhas so de leitura no molde do VERSION
    dict(nome='MEMORY', molde=VERSION_ITEM, flags=None, maximo=3, get=None, set=None,
         titulo='titulo_memoria', exibe='memoria_exibe'),
]

# Itens nossos logo depois de um de fabrica (indice original -> itens): o MDF-C na sequencia do MDF-A e
# do MDF-B, no molde do MDF-A, com as opcoes dele (v44, pedido do dono).
MDF_B_ITEM = 43
# v49: o MIC GAIN (o ganho do microfone, tres niveis: bancos.c) logo depois do NOISE REDUCTION, perto do
# fim, para renumerar so os ultimos itens; uma lista no molde do TDR, como o WATCH.
NR_ITEM = 48
# v80: a NOISE REDUCTION e a supressao de ruido do microfone, com niveis (bancos.c): OFF, DEFAULT, LOW, MID e
# HIGH, no mesmo byte do item de fabrica
ITENS_MUDADOS[NR_ITEM] = dict(maximo=5, get='nr_menu_le', set='nr_grava', exibe='nr_opcoes',
                              opcoes_cn='nr_opcoes')
ITENS_DEPOIS = {MDF_B_ITEM: [dict(nome='SHOW C', molde=MDF_A_ITEM, flags=None, maximo=3,
                                  get='mdf_c_le', set='mdf_c_grava', titulo='titulo_mdf_c')],
                # v138: o MIC GAIN com o DEFAULT (a calibracao) em ordem de valor: um numero com exibicao
                # propria, como o CRYSTAL FINE, porque a posicao do DEFAULT muda de radio para radio
                NR_ITEM: [dict(nome='MIC GAIN', molde=ZONE, flags=FLAGS_NUMERO, maximo=4, get='mic_le',
                               set='mic_grava', titulo='titulo_mic', exibe='mic_exibe'),
                          # v59: o resto da pasta MIC, duas listas como o MIC GAIN, e o ajuste do
                          # cristal, um numero com exibicao propria (401 linhas, de -2000 a +2000 Hz)
                          # como o BANK
                          dict(nome='COMPRESSOR', molde=TDR_ITEM, flags=0, maximo=4, get='compressor_le',
                               set='compressor_grava', titulo='titulo_compressor',
                               exibe='compressor_opcoes', opcoes_cn='compressor_opcoes'),
                          dict(nome='MIC AGC', molde=TDR_ITEM, flags=0, maximo=2, get='agc_le',
                               set='agc_grava', titulo='titulo_agc', exibe='agc_opcoes',
                               opcoes_cn='agc_opcoes'),
                          dict(nome='CRYSTAL FINE', molde=ZONE, flags=FLAGS_NUMERO, maximo=401,
                               get='cristal_le', set='cristal_grava', titulo='titulo_cristal',
                               exibe='cristal_exibe'),
                          # v61: a intensidade da luz, uma lista como o MIC GAIN
                          dict(nome='BRIGHTNESS', molde=TDR_ITEM, flags=0, maximo=5, get='brilho_le',
                               set='brilho_grava', titulo='titulo_brilho', exibe='brilho_opcoes',
                               opcoes_cn='brilho_opcoes'),
                          # v79: o expansor do RX e a porta de ruido (a pasta AUDIO), listas como o
                          # COMPRESSOR
                          dict(nome='EXPANDER', molde=TDR_ITEM, flags=0, maximo=4, get='expansor_le',
                               set='expansor_grava', titulo='titulo_expansor', exibe='expansor_opcoes',
                               opcoes_cn='expansor_opcoes'),
                          dict(nome='NOISE GATE', molde=TDR_ITEM, flags=0, maximo=5, get='porta_menu_le',
                               set='porta_grava', titulo='titulo_porta', exibe='porta_opcoes',
                               opcoes_cn='porta_opcoes'),
                          # v85: a de-enfase do RX (o bit 8 do reg 0x2B em FM)
                          dict(nome='DE-EMPHASIS', molde=TDR_ITEM, flags=0, maximo=2, get='deenfase_le',
                               set='deenfase_grava', titulo='titulo_deenfase', exibe='deenfase_opcoes',
                               opcoes_cn='deenfase_opcoes'),
                          # v108: o equalizador do BK4819, graves e agudos do RX (AUDIO) e do TX (MIC);
                          # as duas pastas mostram EQ BASS e EQ TREBLE
                          dict(nome='EQ BASS RX', texto='EQ BASS', molde=TDR_ITEM, flags=0, maximo=8,
                               get='eq_graves_rx_le', set='eq_graves_rx_grava', titulo='titulo_eq_graves',
                               exibe='eq_graves_rx_opcoes', opcoes_cn='eq_graves_rx_opcoes'),
                          dict(nome='EQ TREBLE RX', texto='EQ TREBLE', molde=TDR_ITEM, flags=0, maximo=6,
                               get='eq_agudos_rx_le', set='eq_agudos_rx_grava', titulo='titulo_eq_agudos',
                               exibe='eq_agudos_rx_opcoes', opcoes_cn='eq_agudos_rx_opcoes'),
                          dict(nome='EQ BASS TX', texto='EQ BASS', molde=TDR_ITEM, flags=0, maximo=8,
                               get='eq_graves_tx_le', set='eq_graves_tx_grava', titulo='titulo_eq_graves',
                               exibe='eq_graves_tx_opcoes', opcoes_cn='eq_graves_tx_opcoes'),
                          dict(nome='EQ TREBLE TX', texto='EQ TREBLE', molde=TDR_ITEM, flags=0, maximo=7,
                               get='eq_agudos_tx_le', set='eq_agudos_tx_grava', titulo='titulo_eq_agudos',
                               exibe='eq_agudos_tx_opcoes', opcoes_cn='eq_agudos_tx_opcoes')]}

# ---- revisao dos textos em ingles do menu (ver notas/textos-revisao.md) ----
# As cadeias vem coladas na flash, sem folga: trocar no lugar so pode ter tamanho igual ou menor
# (o resto vai a zero, e o texto termina no zero). O padrao e CAIXA ALTA, que e o que 90% dos
# textos ja usa, com a unidade fisica mantendo a grafia certa (Hz). Duas cadeias do STEP sao
# sufixo de outras - "2.5 K" dentro de "12.5 K" e "5.0 K" dentro de "25.0 K" -, entao so a maior
# entra aqui e a menor sai corrigida junto.
TEXTOS = [
    (0x01E5A560, 'Middle', 'MIDDLE'),
    (0x01E5A4A0, 'Normal Mode', 'NORMAL MODE'),
    (0x01E5A4AC, 'Super  Mode', 'SUPER MODE'),
    (0x01E5A4B8, 'Deep   Mode', 'DEEP MODE'),
    (0x01E5A581, '6.25 K', '6.25K'),
    (0x01E5A588, '8.33 K', '8.33K'),
    (0x01E5A58F, '10.0 K', '10.0K'),
    (0x01E5A596, '12.5 K', '12.5K'),
    (0x01E5A59D, '20.0 K', '20.0K'),
    (0x01E5A5A4, '25.0 K', '25.0K'),
    (0x01E5A5AB, '50.0 K', '50.0K'),
    (0x01E5A7B3, 'Zone Or Channel', 'ZONE OR CHANNEL'),
    (0x01E5A71A, 'Zone Mode', 'ZONE MODE'),
    (0x01E5A724, 'Full Channel', 'FULL CHANNEL'),
    (0x01E5A8F4, 'POWER ON MSG', 'POWER-ON MSG'),
    (0x01E5A6A1, 'Delet', 'DEL'),
    (0x01E5A6A7, 'Add', 'ADD'),
    (0x01E5A613, '1000hz', '1000Hz'),
    (0x01E5A61A, '1450hz', '1450Hz'),
    (0x01E5A621, '1750hz', '1750Hz'),
    (0x01E5A628, '2100hz', '2100Hz'),
    (0x01E5A60F, 'All', 'ALL'),
    (0x01E5AA81, 'RX Modulation', 'RX MODULATION'),
    # versao do firmware, que o item VERSION mostra (o hardware V01T32 fica como esta)
    (0x01E5FD10, 'V0.12', VERSAO),
    # o nome chines do item e 语音加密 (criptografia de voz): VOICEPRI engana
    (0x01E5A82F, 'VOICEPRI', 'ENCRYPT'),
    # a dupla escuta virou tripla com o TRIPLE (v42): TDR -> TTR, pedido do dono (v48). A cadeia e
    # unica no app.bin; apontam para ela o item 7 da tabela de menus (0x01E63067) e a outra lista de
    # itens de fabrica (0x01E5E697, a de MEMCH, STEP, TXP, SQL...), e as duas passam a dizer TTR
    (0x01E5A782, 'TDR', 'TTR'),
    # v179: o nome do Bluetooth, pedido do dono, para os Tempra Link procurarem so ele. Sao 13 letras, como as de
    # fabrica: a copia na RAM 0x716C (0x01E56C00) leva 13 bytes fixos daqui, e o anuncio e a resposta a procura
    # (0x01E3CEC8) os 13 de la (v213, AJUSTES_REMENDOS). As 6 primeiras seguem o KEYPAD (ajustes.c, ble_nome)
    (0x01E600F4, 'walkie-talkie', 'BJ8300-TEMPRA'),
]
TEXTOS = [t for t in TEXTOS if not any(de <= t[0] < ate for de, ate in MORTOS)]   # v152: quem caiu num trecho morto nao se le mais

# Chamada no fim do carregamento de configuracao, trocada pelo gancho que aplica o filtro.
GANCHO_EM = 0x01E56AE8
GANCHO_ERA = 0x01E3951C

# Gancho do cabo: as DUAS chamadas que o tratador faz para a rotina de dados 0x01E43970 - a do 'R'
# (le, argumento 0) e a do 'W' (grava, argumento 1). O gancho repassa o argumento, entao um unico
# gancho atende os dois. Com o tamanho de sempre (bit 7 em zero) nada muda e o CHIRP continua
# funcionando; com o bit 7 ligado, os outros 7 bits do tamanho sao o terceiro byte do endereco e o
# bloco e de 64 B - a leitura alcanca o chip inteiro e a gravacao so a area dos bancos.
CABO_SITIOS = ((0x01E4BB66, 'R, leitura'), (0x01E4C0FA, 'W, gravacao'))
CABO_ERA = 0x01E43970

# Gancho do scan: a chamada que avanca o canal durante a varredura passa a pedir o redesenho da
# tela, senao a barra de sinal fica no nivel do ultimo canal achado e o numero descasa do nome.
SCAN_EM = 0x01E46EB6
SCAN_ERA = 0x01E458E4

# v42, TRIPLE: o rodizio da C na dupla escuta (bancos.c, gancho_troca_dw). Na ida do laco do sinal ao
# outro lado (0x01E48220..0x01E48280), a chamada da decodificacao (0x01E3900A, que nao recebe
# argumento: escreve r0 e r1 antes de ler) passa pelo gancho, que na vez da C poe o canal dela na
# corrente antes de decodificar. Depois da chamada o trecho so usa r5, r6 e r8, que o gancho preserva.
DW_TROCA_EM = 0x01E4826E
DW_TROCA_ERA = 0x01E3900A
# v44: a volta do outro lado (0x01E481C6: b[0x15378] = 0 e 0x01E3FD9E, que nao recebe argumento -
# escreve r0 antes de ler -, chamada em 0x01E481CC; depois o trecho so poe o estado em 1, com r0 e r1
# novos) passa pelo gancho, que no TRIPLE vai a terceira antes de voltar; e a tecla A/B (codigo 18
# sem digitos: o caso 18 do tbh das acoes 0x01E4BE28 -> 0x01E4CC10 -> 0x01E4D44A, "r0 = 1" e a troca
# 0x01E40E52 em 0x01E4D44C; depois so 0x01E3AC52, que escreve r0 antes de ler) passa por gancho_ab.
DW_VOLTA_EM = 0x01E481CC
DW_VOLTA_ERA = 0x01E3FD9E
AB_EM = 0x01E4D44C
AB_ERA = 0x01E40E52
TRIPLE_CHAMADAS = ((DW_TROCA_EM, DW_TROCA_ERA, 'gancho_troca_dw', 'TRIPLE: ida da dupla escuta ao outro lado'),
                   (DW_VOLTA_EM, DW_VOLTA_ERA, 'gancho_volta_dw', 'TRIPLE: volta da dupla escuta (a terceira)'),
                   (AB_EM, AB_ERA, 'gancho_ab', 'TRIPLE: tecla A/B: A, B e C'))
# v49: a luz da tela fica acesa no espectro. No laco do sinal, "r0 = 0" e a chamada que apaga a luz
# (0x01E394D6, em 0x01E46578; o unico chamador com 0) quando a contagem do ABR chega a 0; o gancho
# so a repassa fora do modo 20. Depois da chamada o laco segue em 0x01E4657C, que le r0 de novo.
LUZ_EM = 0x01E46578
LUZ_ERA = 0x01E394D6
# As chamadas trocadas por ganchos do .livre, cada uma com o rotulo que o montar e o conferir mostram.
CHAMADAS_LIVRE = TRIPLE_CHAMADAS + ((LUZ_EM, LUZ_ERA, 'gancho_luz', 'luz acesa no espectro'),)
# v78: no SINGLE so o A. A saida do menu (0x01E3C29C, a dos 11 caminhos que o fecham) zera o modo de tela
# (0x01E3C322..0x01E3C336) e chama a limpeza dos digitos (0x01E3AC52, que escreve r0 antes de ler) em
# 0x01E3C33A, antes do redesenho (0x01E3C33E, que poe o proprio r0); a chamada passa pelo gancho, que no
# SINGLE com o B ou a C em evidencia volta ao A pela tecla A/B e depois limpa os digitos.
CHAMADAS_LIVRE += ((0x01E3C33A, 0x01E3AC52, 'gancho_menu_fecha', 'saida do menu: no SINGLE volta ao A'),)
# v80: os niveis da NOISE REDUCTION (a do microfone, no JieLi). A inicializacao da supressao (0x01E41E4E) grava
# o piso e a forca no bloco dela ([r4+120], [r4+124]) e chama 0x01E245F8 com r0 = r4 em 0x01E42078; o gancho
# troca os dois nos niveis LOW, MID e HIGH e segue, com r0..r3 como vieram.
CHAMADAS_LIVRE += ((0x01E42078, 0x01E245F8, 'gancho_nr_inicia', 'NR do microfone: o piso e a forca do nivel'),)
# v85: a DE-EMPHASIS. A fabrica so grava o reg 0x2B na troca de AM e FM (0x01E4404E: "r0 = 43; r1 = 0;
# call" em 0x01E440BE no FM) e na do espectro (0x01E4B0A0: o mesmo em salto de cauda, 0x01E4B0FC, depois de
# desempilhar); o AM grava 0x0500 por outros caminhos (0x01E44090, 0x01E4B0D0), que ficam. As duas escritas
# do FM passam pelo gancho_2b_fm, que poe o valor do item.
REG_W = 0x01E39D82
CHAMADAS_LIVRE += ((0x01E440BE, REG_W, 'gancho_2b_fm', 'DE-EMPHASIS: o 0x2B do FM'),)
# v49: o MIC GAIN vale na hora quando os ajustes mudam por fora do menu. O retorno aos ajustes de
# fabrica (0x01E4842E) os grava com uma chamada (0x01E4845A; 0x01E3AB36 nao le registrador de
# entrada), e o 'W' do bloco 0x9000 pelo cabo termina num goto para a mesma gravacao (0x01E43A50,
# depois de desempilhar; so o ramo do 0x9000 da gravacao chega ali, 0x01E439F2). Os dois passam
# pelo gancho_ajustes, que poe o ganho do nivel novo e grava.
AJUSTES_ERA = 0x01E3AB36
CHAMADAS_LIVRE += ((0x01E4845A, AJUSTES_ERA, 'gancho_ajustes', 'ajustes de fabrica: o MIC GAIN na hora'),)
GOTOS_LIVRE = ((0x01E43A50, AJUSTES_ERA, 'gancho_ajustes', 'ajustes pelo cabo: o MIC GAIN na hora'),
               (0x01E4B0FC, REG_W, 'gancho_2b_fm', 'DE-EMPHASIS: o 0x2B do FM no espectro'))
# v50: o TX-A/B/C (bancos.c). O inicio da TX desarma a dupla escuta no lado em evidencia (0x01E3FDE4,
# que nao recebe argumento, chamada em 0x01E410EA) e so depois le a frequencia de TX decodificada
# (b[0x15341]); as duas destrocas do PTT, 0x01E40E52(0) na TX recusada (0x01E411AE) e no fim da TX
# (0x01E473EE), so acontecem com a marca b[0x15384], que o firmware zera logo depois delas.
TX_TROCA_ERA = 0x01E40E52
# v203: a destroca da TX recusada (0x01E411AE) saiu (AJUSTES_REMENDOS): ela acontece quando o PTT solta, pelo
# gancho_tx_recusada, na chamada do aviso que o laco do sinal faz com a TX recusada (0x01E4676E, 0x01E40DC0(0)).
CHAMADAS_LIVRE += ((0x01E410EA, 0x01E3FDE4, 'gancho_tx_desarma', 'TX-A/B/C: a terceira no inicio da TX'),
                   (0x01E473EE, TX_TROCA_ERA, 'gancho_tx_volta', 'TX-A/B/C: a destroca no fim da TX'),
                   (0x01E4676E, 0x01E40DC0, 'gancho_tx_recusada', 'TX recusada: a destroca quando o PTT solta'))
# v172: a entrada do espectro (0x01E4CF82, o PARA_DW logo depois de o modo virar 20 em 0x01E4CF7E) poe o limite no
# padrao de fabrica antes de a janela (0x01E4CFBC) converte-lo em altura (bancos.c, gancho_espectro_entra).
CHAMADAS_LIVRE += ((0x01E4CF82, 0x01E3FDE4, 'gancho_espectro_entra', 'espectro: a linha volta ao padrao na entrada'),)
# v52: o editor de nome. O get do CH-NAME (0x01E3C732) media o nome com o strlen da ROM (0x021127C0),
# que so para no 0, e o CHIRP completa o nome com 0xFF: o editor abria com 12/12 e os 0xFF como
# letras. O tamanho e a copia para o editor (COPIA_MEM, com o tamanho + 1) passam pelos ganchos, que
# param no 0 ou no 0xFF como o resto do firmware, e o editor abre em ABC.
# v156: o controle remoto (src/remoto.c). As duas chamadas do conferidor do PROGRAMBT11U fora da sessao (a do cabo, no
# laco da interface, e a do BLE, 0x01E41706) passam pelo remoto_cabo, que atende os quadros do PC e devolve o resto ao
# conferidor; e as cinco leituras do PTT da execucao (0x01E001BA com r0 = 12, testando o bit 12 do +4) passam pelo
# ptt_porta, que guarda o r2 e o r3 (a de fabrica so mexe no r0 e no r1, e o 0x01E43C1A le o r2 depois). As duas da
# partida (0x01E5679A e a protegida 0x01E56CBC) ficam.
MAGIC_ERA, PORTA_ERA = 0x01E3FD12, 0x01E001BA
CHAMADAS_LIVRE += ((0x01E4B4B4, MAGIC_ERA, 'remoto_cabo', 'remoto: os quadros do PC pelo cabo'),
                   (0x01E41762, MAGIC_ERA, 'remoto_cabo', 'remoto: os quadros do PC pelo BLE'),
                   (0x01E40DEA, PORTA_ERA, 'ptt_porta', 'remoto: o PTT em 0x01E40DC0'),
                   (0x01E43C0A, PORTA_ERA, 'ptt_porta', 'remoto: o PTT em 0x01E43B64'),
                   (0x01E43EBE, PORTA_ERA, 'ptt_porta', 'remoto: o PTT na ida do PTT'),
                   (0x01E46E78, PORTA_ERA, 'ptt_porta', 'remoto: o PTT no laco do sinal, TX recusada'),
                   (0x01E47988, PORTA_ERA, 'ptt_porta', 'remoto: o PTT no laco do sinal'))
# v166: o inicio da TX, com o BLUETOOTH em ON, desliga o BLE (0x01E3CFD6, o ble_module_enable(0), so chamado ali, no
# set do item e na partida), e o fim da TX o religa (0x01E3CFD2, em 0x01E473D4): o celular perdia o controle remoto a
# cada PTT. A chamada do inicio passa pelo ble_tx, que so desliga sem ligacao aberta.
BLE_DESLIGA_ERA = 0x01E3CFD6
CHAMADAS_LIVRE += ((0x01E41212, BLE_DESLIGA_ERA, 'ble_tx', 'remoto: o BLE fica no TX com a ligacao aberta'),)
# v164: o get do CH-NAME de fabrica morreu (o CH NAME de hoje e nosso, das listas de canais), e as duas chamadas
# sairam: a faixa dele e o .mortos22.
# v52: o editor de nome so com ABC e 123. A tecla # (0x01E4A590..0x01E4A5AE) soma 1 ao modo
# (b[0x14A38]: 0 abc, 1 ABC, 2 123) e o volta a 0 no 3 (no 4 em chines, que saiu na v37); voltando a 1,
# ela alterna ABC e 123. O "r0 = 0" e a instrucao do "if (r2 >= r1) {...}", do mesmo tamanho. Ninguem
# mais escreve o modo, so a limpeza 0x01E3AC52 (zera 0x14A34..0x14A49); os dois editores o poem em ABC
# ao abrir.
EDITOR_REMENDOS = ((0x01E4A5AA, bytes.fromhex('4020'), bytes.fromhex('4021'),
                    'a tecla # volta ao ABC, nao ao abc'),)
# v53: os grupos do menu (telas.c e tela.c). No modo de menu (o tbh das teclas do modo 1, 0x01E4B9C6),
# o OK (tecla 17) chama 0x01E49996 em 0x01E4C924 - inclusive no editor de nome com o cursor no comeco -
# e o digito (16) chama 0x01E4A0FE em 0x01E4B9FA; os dois devolvem em r0 o que o bipe de 0x01E4D59C usa.
# v141: no fim do OK, o redesenho deixa o cursor da lista no meio; e os menus rapidos, que terminam num goto para o
# OK de fabrica (e por isso ja abrem no item), passam pelo gancho dele: o 3 segurado com a memoria cheia abre no aviso.
CHAMADAS_LIVRE += ((0x01E49C7C, 0x01E489E0, 'gancho_menu_redesenha', 'menu: o cursor da lista no meio'),)
GOTOS_LIVRE += ((0x01E4B412, 0x01E49996, 'gancho_menu_ok', 'menu rapido: o aviso do SAVE'),)
CHAMADAS_LIVRE += ((0x01E4C924, 0x01E49996, 'gancho_menu_ok', 'menu: OK abre o grupo'),
                   (0x01E4B9FA, 0x01E4A0FE, 'gancho_menu_digito', 'menu: o numero digitado, de 1'))
# O EXIT fora da edicao: 0x01E4D4F4 desvia para 0x01E4D54A quando nao edita, e dali o menu fecha
# (0x01E3C29C) e segue ao bipe de 0x01E4D59A. O "r0 = 349" do comeco vira um goto para o desvio, que
# volta aos grupos e segue ao mesmo bipe, ou refaz a instrucao e volta. (sitio, bytes cobertos, desvio,
# gancho, onde segue quando o gancho resolve, o que e.)
MENU_DESVIOS = ((0x01E4D54A, bytes.fromhex('40e05d01'), 'desvio_menu_sai', 'b_menu_sai', 0x01E4D59A,
                 'menu: EXIT dentro de um grupo volta aos grupos'),)
# v55: o OK editando, depois do set (0x01E49A00; so 0x01E49A0A desvia para 0x01E49A7A, e o set nulo pula
# para 0x01E49A98): em 0x01E49A86, no modo de menu, o firmware zera o estado da recepcao (b[0x15367]) e
# fecha a edicao, e em 0x01E49C7C redesenha e volta. Nos itens de marcar varios o desvio zera o estado
# e segue direto para 0x01E49C7C, e a edicao continua.
MENU_DESVIOS += ((0x01E49A86, bytes.fromhex('40e0e70c'), 'desvio_menu_marca', 'b_menu_marca', 0x01E49C7C,
                  'menu: OK nos itens de marcar varios continua editando'),)
# v59: o EXIT editando, depois de cancelar a edicao (0x01E4D4F4..0x01E4D538): "r0 = 1400" (0x01E4D53C) le
# a quantidade de itens da tabela, e com 1 o menu fecha (0x01E4D566, para 0x01E3C29C); com mais, segue ao
# bipe de 0x01E4D59A. Num grupo o desvio segue sempre ao bipe: a edicao fecha e a lista do grupo fica,
# tambem no CALIBRATION, de um item so.
MENU_DESVIOS += ((0x01E4D53C, bytes.fromhex('40e07805'), 'desvio_menu_um', 'b_menu_um', 0x01E4D59A,
                  'menu: EXIT editando num grupo de um item volta a lista do grupo'),)
# v140: o EXIT das listas de canais, onde o de fabrica fecharia a edicao (0x01E4D4F4, "r0 = 1401"): a pergunta do
# DELETE e o editor do SAVE e do CH NAME voltam a lista.
MENU_DESVIOS += ((0x01E4D4F4, bytes.fromhex('40e07905'), 'desvio_exit_lista', 'b_exit_lista', 0x01E4D534,
                  'menu: EXIT na pergunta e no editor das listas de canais volta a lista'),)
# v139: o EXIT num item de texto (tipo 7): "r0 = 951" (0x01E4D48A) le o cursor para apagar a letra, sem olhar se
# o editor esta aberto, e os itens com o cursor no fim do texto pediam um EXIT por letra para voltar. Fora da
# edicao o desvio segue ao resto do EXIT (0x01E4D4F4), como com o cursor em 0.
MENU_DESVIOS += ((0x01E4D48A, bytes.fromhex('40e0b703'), 'desvio_exit_apaga', 'b_exit_apaga', 0x01E4D4F4,
                  'menu: EXIT fora da edicao nao apaga letra do editor'),)
# v167: a fase 9 do laco do sinal ("r0 = r9; r0 = b[r6+r0]", o modo de tela, no caso 9 do tbh de 0x01E469EC, que so
# faz algo no modo 4): nos modos da busca (3 e 11) segue para a tarefa da busca da fase 4 (0x01E46AC0), que de fabrica
# so rodava a cada 100 ms. O goto cobre os 4 primeiros bytes; os 2 que sobram nao rodam (a volta e 0x01E46C24).
MENU_DESVIOS += ((0x01E46C1E, bytes.fromhex('9016d8ee6000'), 'desvio_busca_fase9', 'b_busca_fase9', 0x01E46AC0,
                  'busca: a fase 9 do laco do sinal roda a tarefa da busca nos modos 3 e 11'),)
# v176: o menu fechando pelo tempo (0x01E46B14..): "r0 = 349" (0x01E46B2C) le a tabela, que 0x01E46B34 e 0x01E46B3C
# comparam com as duas do radio de fabrica, para voltar ao radio; nas pastas e na CH MEMORY do radio o gancho a troca pela
# dos ajustes, que mora la, e devolve sempre 0 (o desvio refaz a instrucao e segue em 0x01E46B30).
MENU_DESVIOS += ((0x01E46B2C, bytes.fromhex('40e05d01'), 'desvio_menu_tempo', 'b_menu_tempo', 0x01E46B30,
                  'menu do radio: fechando pelo tempo, volta ao radio'),)
MENU_SIMBOLOS = ('desvio_busca_fase9', 'b_busca_fase9', 'desvio_menu_tempo', 'b_menu_tempo',
                 'menu_abre', 'gancho_menu_ok', 'gancho_menu_redesenha', 'gancho_menu_digito', 'desvio_menu_sai', 'b_menu_sai',
                 'desvio_menu_marca', 'b_menu_marca', 'desvio_menu_um', 'b_menu_um', 'desvio_exit_apaga',
                 'b_exit_apaga', 'desvio_exit_lista', 'b_exit_lista', 'nome_tamanho')
# Instrucoes trocadas por uma chamada e nop no resto: na ida do PTT, a leitura do TX-A/B ("r0 = 1279;
# r0 = b[r4+r0]", 0x01E43F92) vira "call gancho_tx_abc; nop; nop". O r0 que ele devolve e o que o
# trecho de fabrica testa em seguida (0x01E43F9A); r1..r3 sao escritos antes de lidos, e o r4 (a base
# 0x14680) a chamada preserva.
CHAMADAS_NO_LUGAR = ((0x01E43F92, bytes.fromhex('40e0ff04d8ee4000'), 'gancho_ida_abc',
                      'TX-A/B/C: a leitura do TX-A/B na ida do PTT'),)

# Gancho das teclas do espectro: parado num sinal achado, a seta continua a varredura em vez de
# mexer no limite. Entra no lugar do "r1 = r0 - 16" que escolhe o caso do tbh das teclas do modo
# 20 (0x01E4BFBE, destino do caso 20 do tbh dos modos em 0x01E4B988 e de nenhum outro desvio).
# Nao e chamada trocada: e uma instrucao de 4 bytes que vira uma chamada de 4 bytes, e o gancho
# devolve em r0 e r1 o que a instrucao deixava. r2 e r3, que a chamada passa a sujar, estao
# mortos dali em diante em todos os caminhos (conferido no desmontado, inclusive dentro das
# rotinas chamadas antes de qualquer escrita deles).
ESPECTRO_TECLAS = True
ESPECTRO_EM = 0x01E4BFBE
ESPECTRO_ANTES = bytes.fromhex('31e1f00f')         # r1 = r0 + -16

# O resto do espectro (passo de 10 kHz, 320 e 640 pontos, um ponto por volta do laco, pico seguro):
# chamadas trocadas pelos ganchos (sitio, para onde ia, gancho) - todas call de 4 bytes - e tres
# rotinas trocadas inteiras por um goto de 4 bytes na entrada (a rotina nossa volta direto para
# quem chamou, porque o goto nao mexe no rets). Ninguem desvia para o meio dessas tres rotinas:
# todo desvio para elas cai na entrada (conferido no desmontado). Detalhes no bancos.c.
ESPECTRO_CHAMADAS = (
    (0x01E4D5B2, 0x01E4AEAC, 'gancho_espectro', 'varredura no laco principal: um ponto por volta'),
    (0x01E4AEE0, 0x01E4AD7C, 'gancho_registra', 'registro do ponto, parado num achado'),
    (0x01E4AF7A, 0x01E4AD7C, 'gancho_registra', 'registro do ponto, varrendo'),
    (0x01E4AF86, 0x01E4AE44, 'gancho_avanca', 'proximo ponto: varredura e retomada'),
    (0x01E4C6B8, 0x01E4AE44, 'gancho_avanca', 'proximo ponto depois da tecla 2'),
    (0x01E4C054, 0x01E4AA3C, 'gancho_janela', 'janela pela frequencia digitada'),
    (0x01E4CFBC, 0x01E4AA3C, 'gancho_janela', 'janela na entrada do espectro'),
    (0x01E4AEA4, 0x01E45D96, 'mostra_pico', 'pico da passada, na segunda linha'),
    (0x01E4D600, 0x01E4AAA8, 'gancho_coluna', 'barras da faixa 0 do grafico'),
    (0x01E4D644, 0x01E4AAA8, 'gancho_coluna', 'barras da faixa 1 do grafico'),
    (0x01E4D688, 0x01E4AAA8, 'gancho_coluna', 'barras da faixa 2 do grafico'),
    (0x01E4D6CC, 0x01E4AAA8, 'gancho_coluna', 'barras da faixa 3 do grafico'),
    (0x01E4D710, 0x01E4AAA8, 'gancho_coluna', 'barras da faixa 4 do grafico'),
)
# Roger BEEP 2 e BEEP 3, na rotina de fim de transmissao 0x01E44604 (sitio, bytes de fabrica, o que vira):
#  - 0x01E4461E: "if (r0 != 1) goto 388" vira "if (r0 == 0) goto 388" (mesmo destino, 0x01E447A6):
#    os valores 3 e 4 passam a entrar no caminho do BEEP; o 2 ja foi desviado antes, para o TONE1200.
#    Codificacao conferida no llvm-objdump ("00 f8 c2 00" = if (r0 == 0) goto 388).
#  - 0x01E44638: "r5 = r4 + 2051; r6 = 17; goto 18" (o comeco do laco dos dois tons) vira
#    "call gancho_roger_tons; goto 0x01E44656" (o fim do laco). Ninguem de fora desvia para dentro
#    do laco; r5 e r6 sao escritos antes de lidos dali em diante; r0..r3 ja chegavam ali como lixo
#    de chamada (o laco termina numa espera).
ROGER_DESVIO_EM = 0x01E4461E
ROGER_DESVIO_ANTES, ROGER_DESVIO_DEPOIS = bytes.fromhex('80f8c202'), bytes.fromhex('00f8c200')
ROGER_LACO_EM, ROGER_LACO_FIM = 0x01E44638, 0x01E44656
ROGER_LACO_ANTES = bytes.fromhex('05e1034846310489')

ESPECTRO_FUNCOES = (
    (0x01E4A9C2, bytes.fromhex('c0ffc06e'), 'espectro_pontos', 'quantos pontos a varredura tem'),
    (0x01E4A99C, bytes.fromhex('c0ffc06e'), 'espectro_passo', 'passo entre colunas'),
    (0x01E4ABDC, bytes.fromhex('7904e29b'), 'espectro_rotulos', 'rotulos dos pontos e do passo'),
)

# v41, o espectro na tela B (src/telas.c e src/tela.c), com destino no .livre. Cada rotina de fabrica
# que desenha um pedaco dele e trocada inteira (goto de 4 bytes na entrada), e a limpeza da entrada, a
# janela de cada fatia do grafico e a linha do limite sao chamadas trocadas. Provado no desmontado de
# fabrica (docs/engenharia-reversa.md, secao 11): todo sitio so e alcancado pelas portas do modo 20
# (o caso 20 do tbh dos modos, o caso 36 do das acoes de tecla, a queda do "se o modo nao for 20" do
# laco principal e o "se o modo for 20" do laco do sinal, 0x01E46B8E); as cinco rotinas so sao
# chamadas desses sitios, nenhuma constante aponta para elas, nada desvia para o meio delas, e elas so
# desenhavam. Os quatro imediatos que a v26 e a v34 mudavam dentro do dBm e do AM/FM sairam com elas.
ESPECTRO_B_CHAMADAS = (
    (0x01E4CFE2, 0x01E3ACBA, 'gancho_espectro_limpa', 'limpeza na entrada'),
    (0x01E4D5DA, 0x01E3AD34, 'gancho_fatia', 'janela da faixa 0 do grafico'),
    (0x01E4D61E, 0x01E3AD34, 'gancho_fatia', 'janela da faixa 1 do grafico'),
    (0x01E4D662, 0x01E3AD34, 'gancho_fatia', 'janela da faixa 2 do grafico'),
    (0x01E4D6A6, 0x01E3AD34, 'gancho_fatia', 'janela da faixa 3 do grafico'),
    (0x01E4D6EA, 0x01E3AD34, 'gancho_fatia', 'janela da faixa 4 do grafico'),
    (0x01E4D72E, 0x01E4AAA8, 'gancho_limite', 'linha do limite'),
)
ESPECTRO_B_FUNCOES = (
    (0x01E45D96, bytes.fromhex('7604e29b'), 'b_esp_freq', 'a frequencia (MOSTRA_FREQ)'),
    (0x01E4AFC2, bytes.fromhex('7804e29b'), 'b_esp_digitos', 'a frequencia sendo digitada'),
    (0x01E4B04C, bytes.fromhex('7704e29b'), 'b_esp_modo', 'AM/FM'),
    (0x01E4ADFE, bytes.fromhex('7704e29b'), 'b_esp_dbm', 'o dBm'),
    (0x01E4AB2A, bytes.fromhex('7804e29b'), 'b_esp_eixo', 'as pontas da janela (ROTULOS_FREQ)'),
)
ESPECTRO_B = (tuple(sorted({g for _, _, g, _ in ESPECTRO_B_CHAMADAS}))
              + tuple(n for _, _, n, _ in ESPECTRO_B_FUNCOES))
NA_LIVRE += ESPECTRO_B
NA_LIVRE += tuple(n for _, _, n, _ in RADIO_B_FUNCOES)
NA_LIVRE += (TEXTOS_SIMBOLO,) + MENU_SIMBOLOS  # v52 e v53: o editor de nome e os grupos do menu
PRECISA += MENU_SIMBOLOS
# v44: o WATCH e o TRIPLE do bancos.c tambem moram no .livre (a area do fim da imagem nao os cabia)
NA_LIVRE += ('watch_le', 'watch_grava', 'watch_opcoes', 'titulo_watch', 'tdr_grava',
             'mdf_c_le', 'mdf_c_grava', 'titulo_mdf_c', 'gancho_troca_dw', 'gancho_volta_dw', 'gancho_ab',
             'gancho_menu_fecha', 'gancho_luz', 'mic_le', 'mic_grava', 'mic_exibe', 'titulo_mic', 'gancho_ajustes',
             'gancho_tx_abc', 'gancho_tx_desarma', 'gancho_tx_volta', 'gancho_tx_recusada', 'titulo_txabc',
             'txabc_opcoes')
# v59: a pasta MIC e a CALIBRATION, no .livre como o MIC GAIN
MIC_CAL = ('compressor_le', 'compressor_grava', 'compressor_opcoes', 'titulo_compressor', 'agc_le',
           'agc_grava', 'agc_opcoes', 'titulo_agc', 'cristal_le', 'cristal_grava', 'cristal_exibe',
           'titulo_cristal',
           'expansor_le', 'expansor_grava', 'expansor_opcoes', 'titulo_expansor',   # v79, a pasta AUDIO
           'porta_le', 'porta_menu_le', 'porta_grava', 'porta_opcoes', 'titulo_porta',
           'nr_le', 'nr_menu_le', 'nr_grava', 'nr_opcoes', 'gancho_nr_inicia',
           'deenfase_le', 'deenfase_grava', 'deenfase_opcoes', 'titulo_deenfase', 'gancho_2b_fm')   # v85                                  # v80, a NR com niveis
NA_LIVRE += MIC_CAL
PRECISA += MIC_CAL
LUZ = ('luz_inicia', 'luz_aplica', 'brilho_le', 'brilho_grava', 'brilho_opcoes', 'titulo_brilho')
NA_LIVRE += LUZ                            # v60 e v61: a luz por PWM e o BRIGHTNESS
PRECISA += LUZ
PRECISA += ESPECTRO_B
REMOTO = ('remoto_cabo', 'ptt_porta', 'ble_tx')   # v156: as entradas do controle remoto (o remoto_envia vem pelo
                                                 # TELA_DESVIOS); v166: o ble_tx
NA_LIVRE += REMOTO
PRECISA += REMOTO
BUSCA = ('busca_sinal', 'limiar_le', 'limiar_grava', 'limiar_opcoes', 'titulo_limiar')   # v167: a busca e o THRESHOLD
NA_LIVRE += BUSCA
PRECISA += BUSCA
PRECISA += ('busca_sintonizou', 'noaa_avanca')   # v168: a espera por canal (no .text; a do modo 3 e o gancho_scan)
# v181: os bancos ligados de cada vigia (A, B e C). Os mapas de canais sao os da vigia em evidencia, e a recarga dos
# dois lados de fabrica (0x01E3A812) revalida cada lado contra eles: as tres chamadas dela que rodam fora da partida
# passam pelo recarrega_lados (no .text), que a roda com a uniao dos bancos das duas vigias a vista - o fim do SAVE
# (0x01E3AB2E, na gravacao do canal), o nibble do modo de um lado (0x01E3E234) e a tecla VFO/MR (0x01E4DC9E). A de
# dentro do DELCH (0x01E3C6C4) fica: o unico chamador do DELCH e o nosso DELETE (banco_apaga), que ja poe a uniao.
CHAMADAS_LIVRE += ((0x01E3AB2E, 0x01E3A812, 'recarrega_lados', 'bancos por vigia: a recarga do SAVE'),
                   (0x01E3E234, 0x01E3A812, 'recarrega_lados', 'bancos por vigia: a recarga do nibble do modo'),
                   (0x01E4DC9E, 0x01E3A812, 'recarrega_lados', 'bancos por vigia: a recarga da tecla VFO/MR'))
PRECISA += ('recarrega_lados',)
CABO = ('cabo_le', 'cabo_grava', 'cabo_vigia', 'cabo_opcoes', 'titulo_cabo')   # v178: o CABLE SPEED
NA_LIVRE += CABO
PRECISA += CABO

# v65: o Morse e o APRS (src/mensagem.c, inteiro no .livre). Duas pastas novas, e o envio pela TX de
# fabrica: o SEND so arma, a chamada da ida do PTT no laco do sinal (0x01E46540) liga a TX como o PTT,
# e a chamada do fim da TX no passo 3 (0x01E46D8C, a unica que o passo 3 faz) toca o Morse ou o AFSK
# no lugar do roger. O editor de texto vai a 37 caracteres: o limite fixo de 15 da insercao
# (0x01E4A0F0, "if (r2 > 14)", so no caminho do editor, 0x01E4A0CC <- 0x01E4A4CA) vira 36, e as tres
# copias "%15s" do texto (sprintf para buffers de 27 e 28 bytes) passam pelo texto15. A tecla 0 do
# editor (ABC) ganha o espaco primeiro e o - / = + @, que nenhuma tecla alcancava (o ponteiro dela na
# tabela 0x01E60B60).
# v210: o TX MODE > CW so com a chave dele ligada (iambic.h): em 0, o item fica com o FM TONE.
KEYER_COM_CW = int(re.search(r'#define KEYER_COM_CW (\d)', open(os.path.join(os.path.dirname(os.path.abspath(__file__)),
                             '..', 'src', 'iambic.h'), encoding='utf-8').read())[1])
ITENS_DEPOIS[ROGER_ITEM] = [
    # v144: a tela de receber e mandar, a mesma do APRS; o MESSAGE e o SEND foram para a caixa dela
    dict(nome='MORSE MESSAGES', texto='MESSAGES', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le',
         set='morse_rx_grava', titulo='titulo_aprs_rx', exibe='aprs_rx_opcoes', opcoes_cn='aprs_rx_opcoes'),
    dict(nome='MORSE SPEED', texto='SPEED', molde=ZONE, flags=FLAGS_NUMERO, maximo=36, get='morse_wpm_le',
         set='morse_wpm_grava', titulo='titulo_morse_wpm', exibe='morse_wpm_exibe'),
    dict(nome='MORSE TONE', texto='TONE', molde=ZONE, flags=FLAGS_NUMERO, maximo=17, get='morse_tom_le',
         set='morse_tom_grava', titulo='titulo_morse_tom', exibe='morse_tom_exibe'),
    dict(nome='MORSE TX KEYER', texto='TX KEYER', molde=TDR_ITEM, flags=0, maximo=3, get='keyer_get_mode',
         set='keyer_set_mode', titulo='keyer_mode_title', exibe='keyer_mode_options', opcoes_cn='keyer_mode_options'),
    dict(nome='MORSE TX QSK', texto='TX QSK', molde=TDR_ITEM, flags=0, maximo=2, get='keyer_get_qsk',
         set='keyer_set_qsk', titulo='keyer_qsk_title', exibe='keyer_qsk_options', opcoes_cn='keyer_qsk_options'),
    dict(nome='MORSE TX REVERSE', texto='TX REVERSE', molde=TDR_ITEM, flags=0, maximo=2, get='keyer_get_reverse',
         set='keyer_save_reverse', titulo='keyer_reverse_title', exibe='liga_opcoes', opcoes_cn='liga_opcoes'),
    dict(nome='MORSE TX MODE', texto='TX MODE', molde=TDR_ITEM, flags=0, maximo=1 + KEYER_COM_CW, get='keyer_get_format',
         set='keyer_save_format', titulo='keyer_format_title', exibe='keyer_format_options', opcoes_cn='keyer_format_options'),
    dict(nome='MORSE QSK DELAY', texto='QSK DELAY', molde=TDR_ITEM, flags=0, maximo=6, get='keyer_get_hold',
         set='keyer_save_hold', titulo='keyer_hold_title', exibe='keyer_hold_options', opcoes_cn='keyer_hold_options'),
    dict(nome='APRS CALLSIGN', texto='CALLSIGN', molde=CH_NAME, flags=FLAGS_EDITOR, maximo=0, get='aprs_ind_le',
         set='aprs_ind_grava', titulo='titulo_aprs_ind', exibe='aprs_ind_exibe'),
    dict(nome='APRS SSID', texto='SSID', molde=ZONE, flags=FLAGS_NUMERO, maximo=16, get='aprs_ssid_le',
         set='aprs_ssid_grava', titulo='titulo_aprs_ssid', exibe='aprs_ssid_exibe'),
    dict(nome='APRS TO', texto='TO', molde=CH_NAME, flags=FLAGS_EDITOR, maximo=0, get='aprs_dest_le',
         set='aprs_dest_grava', titulo='titulo_aprs_dest', exibe='aprs_dest_exibe'),
    dict(nome='APRS PATH', texto='PATH', molde=TDR_ITEM, flags=0, maximo=3, get='aprs_caminho_le',
         set='aprs_caminho_grava', titulo='titulo_aprs_caminho', exibe='aprs_caminho_opcoes',
         opcoes_cn='aprs_caminho_opcoes'),
    # v112: o RX vira MESSAGES, e a mensagem e o envio vao para a caixa da tela (o # e o # segurado, com o
    # editor no item TO); o MESSAGE e o SEND saem
    dict(nome='APRS MESSAGES', texto='MESSAGES', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le',
         set='aprs_rx_grava', titulo='titulo_aprs_rx', exibe='aprs_rx_opcoes', opcoes_cn='aprs_rx_opcoes'),
    # v76: os formatos decodificados (Mic-E, comprimida, tempo...) ou a info como veio; o 0x903F
    # v152: a PF3 segurada: o MO de fabrica ou a lanterna de tela (v200: as funcoes das laterais e o PTTC, rapido.c; v212:
    # as 12, que a v210 pos a BAND na lista e esqueceu a quantidade, e o PTTC, o ultimo, ficou fora do menu)
    dict(nome='PF3 LONG', texto='PF3 LONG', molde=TDR_ITEM, flags=0, maximo=12, get='pf3_longo_le', set='pf3_longo_grava',
         titulo='titulo_pf3_longo', exibe='pf3_longo_opcoes', opcoes_cn='pf3_longo_opcoes'),
    dict(nome='APRS DECODE', texto='DECODE', molde=TDR_ITEM, flags=0, maximo=2, get='aprs_decode_le', set='aprs_decode_grava',
         titulo='titulo_aprs_decode', exibe='aprs_decode_opcoes', opcoes_cn='aprs_decode_opcoes'),
]
# v67: a frequencia do PWM da luz (tela.c), na pasta CALIBRATION (a DISPLAY esta cheia); o 0x903B
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='LIGHT PWM', molde=TDR_ITEM, flags=0, maximo=5, get='luz_pwm_le', set='luz_pwm_grava',
         titulo='titulo_luz_pwm', exibe='luz_pwm_opcoes', opcoes_cn='luz_pwm_opcoes'),
]
# v73: o ganho de entrada do modem do APRS RX (mensagem.c), na pasta CALIBRATION; o 0x903D
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='MODEM GAIN', molde=TDR_ITEM, flags=0, maximo=4, get='modem_ganho_le', set='modem_ganho_grava',
         titulo='titulo_modem_ganho', exibe='modem_ganho_opcoes', opcoes_cn='modem_ganho_opcoes'),
]
# v113: o ganho do receptor (bancos.c, a tabela do AGC), DEFAULT ou MAX (MIN desde a v123); o 0x9040
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='RX GAIN', molde=TDR_ITEM, flags=0, maximo=3, get='rx_ganho_le', set='rx_ganho_grava',
         titulo='titulo_rx_ganho', exibe='rx_ganho_opcoes', opcoes_cn='rx_ganho_opcoes'),
]
GRUPOS['CALIBRATION'] = ('CRYSTAL FINE', 'LIGHT PWM', 'MODEM GAIN', 'RX GAIN')
RX_GAIN = ('rx_ganho_le', 'rx_ganho_grava', 'titulo_rx_ganho', 'rx_ganho_opcoes')
NA_LIVRE += RX_GAIN
PRECISA += RX_GAIN
LUZ_PWM = ('luz_pwm_le', 'luz_pwm_grava', 'titulo_luz_pwm', 'luz_pwm_opcoes')
NA_LIVRE += LUZ_PWM
PRECISA += LUZ_PWM
GRUPOS['MORSE'] = ('MORSE MESSAGES', 'MORSE SPEED', 'MORSE TONE', 'MORSE TX KEYER', 'MORSE TX QSK',
                  'MORSE TX REVERSE', 'MORSE TX MODE', 'MORSE QSK DELAY')
GRUPOS['APRS (SMS)'] = ('APRS CALLSIGN', 'APRS DECODE', 'APRS MESSAGES', 'APRS PATH', 'APRS SSID', 'APRS TO')
MARCA_DIRETO = 128                         # v151: o OK ja executa, e o "OK TO LISTEN" fica na pasta, como no UV-17L
MENU_MARCAS.update({('MORSE', 'MORSE MESSAGES'): MARCA_DIRETO, ('APRS (SMS)', 'APRS MESSAGES'): MARCA_DIRETO})
# v188: o SSTV (src/sstv.c, no TEMPRA): o item que abre a tela e decodifica pelo microfone a imagem que o alto-falante
# toca; o OK ja executa, como o MESSAGES. Sem ajuste guardado: o get e o acao_le. Ate a v197, o RECEIVE da pasta SSTV;
# desde a v198, o SSTV da TOOLS (a pedido do dono: e uma ferramenta, e a pasta sozinha enchia o menu).
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='SSTV', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='sstv_grava',
         titulo='titulo_sstv', exibe='sstv_opcoes', opcoes_cn='sstv_opcoes'),
]
PRECISA += ('sstv_grava', 'titulo_sstv', 'sstv_opcoes')
# v190: a pasta TOOLS com a tela SIGNAL (src/medidores.c, no TEMPRA): tudo o que o BK4819 mede do sinal recebido. O OK
# ja executa, como o MESSAGES e o SSTV; sem ajuste guardado: o get e o acao_le.
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='SIGNAL INFO', texto='SIGNAL', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='sinal_grava',
         titulo='titulo_sinal', exibe='sinal_opcoes', opcoes_cn='sinal_opcoes'),
]
# v190: e a cascata (WATERFALL, medidores.c): a varredura propria em volta da frequencia, com as ultimas 64 passadas.
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='WATERFALL', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='cascata_grava',
         titulo='titulo_cascata', exibe='cascata_opcoes', opcoes_cn='cascata_opcoes'),
]
# v194: e o SPECTRUM, que abre o espectro de fabrica como a tecla lateral programada como SPECTRUM (medidores.c)
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='SPECTRUM', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='espectro_pede',
         titulo='titulo_espectro', exibe='espectro_opcoes', opcoes_cn='espectro_opcoes'),
]
# v199: e o que so as laterais abriam: o RADIO e o NOAA, pelo evento da tecla deles depois de fechar o menu, como o
# SPECTRUM (medidores.c), e a FLASHLIGHT, a lanterna de tela do PF3 LONG (mensagem.c), que acende com o menu fechado
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='RADIO', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='radio_pede',
         titulo='titulo_ferr_radio', exibe='espectro_opcoes', opcoes_cn='espectro_opcoes'),
    dict(nome='NOAA', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='noaa_pede',
         titulo='titulo_ferr_noaa', exibe='espectro_opcoes', opcoes_cn='espectro_opcoes'),
    dict(nome='FLASHLIGHT', molde=TDR_ITEM, flags=0, maximo=1, get='acao_le', set='lanterna_pede',
         titulo='titulo_lanterna', exibe='lanterna_opcoes', opcoes_cn='lanterna_opcoes'),
]
GRUPOS['TOOLS'] = ('FLASHLIGHT', 'NOAA', 'RADIO', 'SIGNAL INFO', 'SPECTRUM', 'SSTV', 'WATERFALL')
MENU_MARCAS[('TOOLS', 'SPECTRUM')] = MARCA_DIRETO
MENU_MARCAS[('TOOLS', 'SSTV')] = MARCA_DIRETO
for n_ in ('FLASHLIGHT', 'NOAA', 'RADIO'):
    MENU_MARCAS[('TOOLS', n_)] = MARCA_DIRETO
PRECISA += ('radio_pede', 'noaa_pede', 'titulo_ferr_radio', 'titulo_ferr_noaa', 'lanterna_pede', 'titulo_lanterna',
            'lanterna_opcoes')
PRECISA += ('espectro_pede', 'titulo_espectro', 'espectro_opcoes', 'espectro_injeta')
MENU_MARCAS[('TOOLS', 'SIGNAL INFO')] = MARCA_DIRETO
MENU_MARCAS[('TOOLS', 'WATERFALL')] = MARCA_DIRETO
PRECISA += ('sinal_grava', 'titulo_sinal', 'sinal_opcoes', 'cascata_grava', 'titulo_cascata', 'cascata_opcoes')
# v198: o QUICK ACCESS (src/rapido.c): na KEYS, o item das 5 vagas, um numero com exibicao propria (as vagas usadas no
# "L", rapido_exibe) e o OK que ja executa; o set e a tela das vagas.
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='QUICK ACCESS', molde=ZONE, flags=FLAGS_NUMERO, maximo=1, get='acao_le', set='rapido_grava',
         titulo='titulo_rapido', exibe='rapido_exibe'),
]
GRUPOS['KEYS'] = tuple(GRUPOS['KEYS']) + ('QUICK ACCESS',)
MENU_MARCAS[('KEYS', 'QUICK ACCESS')] = MARCA_DIRETO
# As laterais de fabrica (o PF2, o PF2 LONG e o PF3, b[0x14BD7..0x14BD9]) ganham o QUICK ACCESS (v198) e, na v200, todas
# as funcoes em todas, com o PTTB so no PF2 LONG e o PTTC so no PF3 LONG, em get e set nossos (rapido.c): o get de
# fabrica le so os 3 bits de baixo. As teclas e o PTT sao do rapido.c e do remoto.c; a partida aceita ate 15
# (AJUSTES_REMENDOS).
PF2_ITEM, PF2_LONGO_ITEM, PF3_ITEM = 25, 26, 27
ITENS_MUDADOS.setdefault(PF2_ITEM, {}).update(maximo=11, get='pf2_le', set='pf2_grava', exibe='pf_opcoes',
                                              opcoes_cn='pf_opcoes')
ITENS_MUDADOS.setdefault(PF2_LONGO_ITEM, {}).update(maximo=12, get='pf2_longo_le', set='pf2_longo_grava',
                                                    exibe='pf2_longo_opcoes', opcoes_cn='pf2_longo_opcoes')
ITENS_MUDADOS.setdefault(PF3_ITEM, {}).update(maximo=11, get='pf3_le', set='pf3_grava', exibe='pf_opcoes',
                                              opcoes_cn='pf_opcoes')
PRECISA += ('rapido_grava', 'titulo_rapido', 'rapido_exibe', 'b_rapido_zero', 'desvio_rapido_zero', 'rapido_volta',
            'pf2_le', 'pf2_grava', 'pf_opcoes', 'pf2_longo_le', 'pf2_longo_grava', 'pf2_longo_opcoes', 'pf3_le',
            'pf3_grava', 'pf3_longo_le', 'pf3_longo_grava', 'titulo_pf3_longo', 'pf3_longo_opcoes')
# O 0 segurado (a acao 33 das teclas, 0x01E4CE96..0x01E4CF2C), que mostrava a tensao por 1 s: depois da limpeza
# (LIMPA(5), 0x01E4CE98) e do "r0 = 1", o "r9 = 1" (0x01E4CE9E) vira o desvio para a lista do QUICK ACCESS, que segue
# sempre para o redesenho da tela inteira (0x01E4CF28, que a tensao chamava depois de esperar).
MENU_DESVIOS += ((0x01E4CE9E, bytes.fromhex('49e00100'), 'desvio_rapido_zero', 'b_rapido_zero', 0x01E4CF28,
                  'o 0 segurado abre o QUICK ACCESS (era a tensao)'),)
NA_LIVRE += ('desvio_rapido_zero',)       # o desvio mora no tela.c, como os do menu; o gancho, no TEMPRA
# v199: antes do desvio, a limpeza da caixa da tensao (LIMPA(5), 0x01E4CE98) deixava a tela preta, com um risco branco no
# meio, ate a lista abrir. A chamada vai a uma rotina vazia: a lista desenha a tela inteira, e o redesenho do fim a refaz.
CHAMADAS_LIVRE += ((0x01E4CE98, 0x01E3ACBA, 'rapido_sem_limpa', 'o 0 segurado: sem a limpeza da caixa da tensao'),)
PRECISA += ('rapido_sem_limpa',)
# v205: o bipe das teclas no QUICK ACCESS (rapido.c, som_passo): o registro do tratador do decodificador, na partida dele
# (0x01E306B0, "call 0x01E2F256"), passa pelo gancho, que com a tela aberta registra nenhum: o fim do som nao vira
# mensagem para a tarefa da interface, parada na tela.
CHAMADAS_LIVRE += ((0x01E306B0, 0x01E2F256, 'gancho_som_fim', 'QUICK ACCESS: o fim do bipe sem mensagem para a interface'),)
PRECISA += ('gancho_som_fim',)

# v190: a pasta SQL (src/ajustes.c, no TEMPRA): o MODE (NORMAL, SNR e VOICE), o NORMAL LEVEL (o SQUELCH de fabrica com o
# nome novo, nome_squelch), o SNR LEVEL, o VOICE LEVEL, o HANG TIME e o TAIL CUT de fabrica. Os quatro novos guardam no
# registro de 0xDC000 (ajustes.c), com copia na RAM; os modos entram na vigia (o estado 3) e na recepcao (os estados 4 e
# 6) do laco do sinal, no lugar das duas rotinas de fabrica que leem o squelch (docs/engenharia-reversa.md, secao 54).
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='MODE', molde=TDR_ITEM, flags=0, maximo=3, get='sql_modo_le', set='sql_modo_grava',
         titulo='titulo_sql_modo', exibe='sql_modo_opcoes', opcoes_cn='sql_modo_opcoes'),
    # v197: 10 posicoes, com o numero da SIGNAL INFO (25 a 70: a SNR em % e o AUDIO em dB)
    dict(nome='SNR LEVEL', molde=TDR_ITEM, flags=0, maximo=10, get='snr_nivel_le', set='snr_nivel_grava',
         titulo='titulo_snr_nivel', exibe='snr_opcoes', opcoes_cn='snr_opcoes'),
    dict(nome='VOICE LEVEL', molde=TDR_ITEM, flags=0, maximo=10, get='voz_nivel_le', set='voz_nivel_grava',
         titulo='titulo_voz_nivel', exibe='voz_opcoes', opcoes_cn='voz_opcoes'),
    dict(nome='HANG TIME', molde=TDR_ITEM, flags=0, maximo=5, get='espera_le', set='espera_grava',
         titulo='titulo_espera', exibe='espera_opcoes', opcoes_cn='espera_opcoes'),
]
GRUPOS['SQL'] = ('HANG TIME', 'MODE', 'NORMAL LEVEL', 'SNR LEVEL', 'TAIL CUT', 'VOICE LEVEL')
PRECISA += ('sql_modo_le', 'sql_modo_grava', 'titulo_sql_modo', 'sql_modo_opcoes', 'snr_nivel_le', 'snr_nivel_grava',
            'titulo_snr_nivel', 'snr_opcoes', 'voz_opcoes', 'voz_nivel_le', 'voz_nivel_grava', 'titulo_voz_nivel',
            'espera_le', 'espera_grava', 'titulo_espera', 'espera_opcoes', 'sql_abre', 'sql_fecha', 'extra_carrega')
SQL_ABERTO_DE_FABRICA, SQL_FECHOU_DE_FABRICA = 0x01E44818, 0x01E4487E
# v190: a busca (o item 2 do relatorio de 01/12, ajustes.c): o RESUME TIME no lugar do "r0 = 50; h[r4+0] = r0" das
# quatro retomadas, e o SCAN LAMP e o STOP BEEP no "r0 = 1270" do ponto em que a busca para num sinal (modos 3 e 11).
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='RESUME TIME', molde=TDR_ITEM, flags=0, maximo=7, get='retomada_le', set='retomada_grava',
         titulo='titulo_retomada', exibe='retomada_opcoes', opcoes_cn='retomada_opcoes'),
    dict(nome='SCAN LAMP', molde=TDR_ITEM, flags=0, maximo=2, get='busca_luz_le', set='busca_luz_grava',
         titulo='titulo_busca_luz', exibe='liga_opcoes', opcoes_cn='liga_opcoes'),
    dict(nome='STOP BEEP', molde=TDR_ITEM, flags=0, maximo=2, get='busca_bipe_le', set='busca_bipe_grava',
         titulo='titulo_busca_bipe', exibe='liga_opcoes', opcoes_cn='liga_opcoes'),
    # v204: o RX WAKE, na pasta WATCH (o bit 3 das flags da busca, ajustes.c)
    dict(nome='RX WAKE', molde=TDR_ITEM, flags=0, maximo=2, get='rx_luz_le', set='rx_luz_grava',
         titulo='titulo_rx_luz', exibe='liga_opcoes', opcoes_cn='liga_opcoes'),
]
PRECISA += ('retomada_le', 'retomada_grava', 'titulo_retomada', 'retomada_opcoes', 'busca_luz_le', 'busca_luz_grava',
            'titulo_busca_luz', 'liga_opcoes', 'busca_bipe_le', 'busca_bipe_grava', 'titulo_busca_bipe',
            'retomada_tempo', 'busca_parou', 'rx_luz_le', 'rx_luz_grava', 'titulo_rx_luz', 'gancho_rx_luz')
# v206: a pasta STYLE (ajustes.c; as cores trocam no envio ao LCD, estilo_pinta no tela.c)
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='THEME', molde=TDR_ITEM, flags=0, maximo=8, get='tema_le', set='tema_grava',
         titulo='titulo_tema', exibe='tema_opcoes', opcoes_cn='tema_opcoes'),
    dict(nome='FREQ COLOR', molde=TDR_ITEM, flags=0, maximo=4, get='freq_cor_le', set='freq_cor_grava',
         titulo='titulo_freq_cor', exibe='freq_cor_opcoes', opcoes_cn='freq_cor_opcoes'),
    dict(nome='S-METER', molde=TDR_ITEM, flags=0, maximo=3, get='medidor_le', set='medidor_grava',
         titulo='titulo_medidor', exibe='medidor_opcoes', opcoes_cn='medidor_opcoes'),
]
GRUPOS['STYLE'] = ('FREQ COLOR', 'S-METER', 'THEME')
PRECISA += ('tema_le', 'tema_grava', 'titulo_tema', 'tema_opcoes', 'freq_cor_le', 'freq_cor_grava', 'titulo_freq_cor',
            'freq_cor_opcoes', 'medidor_le', 'medidor_grava', 'titulo_medidor', 'medidor_opcoes', 'estilo_pinta')
# v207: o SYSTEM > KEYPAD (docs/engenharia-reversa.md, secao 69): as teclas da frente do KSUN HF123D, um BJ-8300 com a A/B
# e a VFO/MR em duas posicoes da matriz que o BJ deixa vazias (0xFF em 0x01E60DD4, a tabela do 0x01E43D50: 5 colunas de 4
# linhas, 4 B cada). Elas ganham os codigos crus 18 e 19 (teclado.h), que so o nosso codigo ve (rapido.c). O evento 30,
# sem acao no BJ, troca a vigia na tela principal, como no KSUN HF123D: a entrada dele no tbh de 0x01E4BE28 (0x33A, o
# bipe de 0x01E4C49E) vai a 0xB10, a troca do EXIT sem digitos (0x01E4D44A, que passa pelo gancho_ab). E o evento das
# outras teclas passa pelo ksun_evento, que com o KEYPAD no KSUN HF123D troca os que la sao outros.
ITENS_DEPOIS[ROGER_ITEM] += [
    dict(nome='KEYPAD', molde=TDR_ITEM, flags=0, maximo=3, get='teclado_le', set='teclado_grava',
         titulo='titulo_teclado', exibe='teclado_opcoes', opcoes_cn='teclado_opcoes'),
]
PRECISA += ('teclado_le', 'teclado_grava', 'titulo_teclado', 'teclado_opcoes', 'ksun_evento')
MATRIZ, MATRIZ_VAZIA = 0x01E60DD4, bytes.fromhex('ff')
KSUN_REMENDOS = ((MATRIZ, MATRIZ_VAZIA, bytes([18]), 'KSUN HF123D: a tecla A/B (coluna 0, linha 0)'),
                 (MATRIZ + 16 + 12, MATRIZ_VAZIA, bytes([19]), 'KSUN HF123D: a tecla VFO/MR (coluna 1, linha 3)'),
                 (0x01E4BE62, bytes.fromhex('3a03'), bytes.fromhex('100b'),
                  'KSUN HF123D: o evento 30 (a A/B) troca a vigia, como o EXIT sem digitos'))
CHAMADAS_LIVRE += ((0x01E4651E, 0x01E43E84, 'ksun_evento', 'KEYPAD: o evento das teclas da frente do KSUN HF123D'),)
# v210: o BJ-7800 (secao 72): o teclado do KSUN HF123D mais a BAND, na outra posicao vazia da matriz, com o codigo cru
# 20. O evento 26 dela, sem acao no BJ, tem a entrada no mesmo tbh levada ao tecla_banda (banda.c), numa area morta que o
# deslocamento de 16 bits alcanca; e a frequencia nova, digitada ou das setas, passa pelo banda_muda antes de ir ao
# registro do VFO.
KSUN_REMENDOS += ((MATRIZ + 4, MATRIZ_VAZIA, bytes([20]), 'BJ-7800: a tecla BAND (coluna 0, linha 1)'),)
TBH_TELA = 0x01E4BE2A                         # a tabela das acoes 2 a 52 da tela principal: (alvo - TBH_TELA) / 2
TBH_BANDA, TBH_BANDA_ERA = TBH_TELA + 2 * (26 - 2), bytes.fromhex('3a03')
CHAMADAS_LIVRE += ((0x01E45614, 0x01E3A4FE, 'banda_muda', 'BAND: a frequencia que muda de faixa guarda a antiga'),)
PRECISA += ('tecla_banda', 'banda_proxima', 'banda_muda')
NOS_MORTOS = ('tecla_banda',)                 # as que o firmware chama e que tem de morar numa area morta (conferir, 2b)
# v204: o RX WAKE: a luz que a abertura do RX acende (0x01E47E02, "call 0x01E3951C") passa pelo gancho_rx_luz (ajustes.c)
CHAMADAS_LIVRE += ((0x01E47E02, 0x01E3951C, 'gancho_rx_luz', 'RX WAKE: a abertura do RX so acende a tela apagada em ON'),)
PRECISA += ('roger_som', 'som_bloco')   # v192: o ROGER em som (som.c), do gancho do fim da TX e do microfone
CHAMADAS_NO_LUGAR += tuple((s_, bytes.fromhex('4832c860'), 'retomada_tempo', 'busca: o RESUME TIME na retomada')
                           for s_ in (0x01E46EB2, 0x01E46ECC, 0x01E46F4E, 0x01E46F68))
CHAMADAS_NO_LUGAR += tuple((s_, bytes.fromhex('40e0f604'), 'busca_parou', 'busca: SCAN LAMP e STOP BEEP ao parar')
                           for s_ in (0x01E47748, 0x01E47768))
CHAMADAS_LIVRE += ((0x01E47C98, SQL_ABERTO_DE_FABRICA, 'sql_abre', 'SQL: a vigia (estado 3) pelo MODE'),
                   (0x01E47502, SQL_FECHOU_DE_FABRICA, 'sql_fecha', 'SQL: a recepcao (estado 4) pelo MODE e o HANG TIME'),
                   (0x01E47516, SQL_FECHOU_DE_FABRICA, 'sql_fecha', 'SQL: a recepcao (estado 6) pelo MODE e o HANG TIME'))
CHAMADAS_LIVRE += ((0x01E46540, 0x01E43E8A, 'gancho_ida_ptt', 'Morse e APRS: o envio armado liga a TX'),
                   (0x01E46D8C, 0x01E44604, 'gancho_fim_tx', 'Morse e APRS: o conteudo no lugar do roger'),
                   (0x01E46CCE, 0x01E19DCC, 'texto15', 'editor: a copia do texto na piscada, ate 24'),
                   (0x01E476BE, 0x01E19DCC, 'texto15', 'editor: a outra copia da piscada, ate 24'),
                   (0x01E48FBA, 0x01E19DCC, 'texto15', 'editor: a copia para o TEXTO, ate 24'),
                   # v72: o EXIT segurado no editor sai sem salvar (a leitura das teclas do laco do sinal;
                   # o gancho da v70, na rotina do EXIT, nunca via o EXIT apertado: o toque vai no solto)
                   (0x01E46280, 0x01E43D50, 'gancho_teclas', 'editor: EXIT segurado 0,6 s sai sem salvar'),
                   # v112: o EXIT que cancela o editor limpa a tela (LIMPA(2)); com a caixa da tela
                   # MESSAGES aberta, nao: a tela do RX fica no LCD ate voltar
                   (0x01E4D524, 0x01E3ACBA, 'gancho_limpa_caixa', 'APRS: o EXIT que fecha a caixa nao limpa a tela'),
                   # v114: a entrada do menu limpa embaixo da barra (LIMPA(2), com o traco em y 55); com a tela
                   # MESSAGES voltando, nao: o menu calado nao desenha por cima. v200: nunca (tela.c): o 0x01E3C7AA
                   # limpa de novo logo antes do motor do menu, e o traco piscava a cada entrada no menu
                   (0x01E4CBAE, 0x01E3ACBA, 'gancho_limpa_volta', 'a entrada do menu nao limpa a tela (o traco)'),
                   # v203: a limpeza do 0x01E3C7AA (LIMPA(5), que tambem pinta o traco) e as das outras tres entradas
                   # de menu: as quatro entradas chamam o 0x01E3C7AA e seguem para o motor do menu, que a tela B
                   # desenha inteiro (tela.c, gancho_limpa_volta)
                   (0x01E3C7B4, 0x01E3ACBA, 'gancho_limpa_volta', 'a entrada do menu nao limpa a tela (o LIMPA(5))'),
                   (0x01E49004, 0x01E3ACBA, 'gancho_limpa_volta', 'a entrada do menu de 0x01E49000 nao limpa a tela'),
                   (0x01E4B3BE, 0x01E3ACBA, 'gancho_limpa_volta', 'o menu rapido nao limpa a tela'),
                   (0x01E4C392, 0x01E3ACBA, 'gancho_limpa_volta', 'a entrada do menu de 0x01E4C388 nao limpa a tela'))
EDITOR_REMENDOS += ((0x01E4A0F0, bytes.fromhex('02fc041c'), bytes.fromhex('02fc0448'),
                     'o limite fixo da insercao vai de 15 a 37 letras'),
                    # v112: a saida do editor no EXIT que cancela (call 0x01E3C7AA) vira nop: o gancho_limpa_caixa,
                    # na chamada de antes, faz as duas fora da caixa da tela MESSAGES
                    (0x01E4D528, bytes.fromhex('bfea3f79'), bytes.fromhex('00000000'),
                     'APRS: a saida do editor no EXIT que cancela vai pelo gancho_limpa_caixa'))
# v100: a NOISE GATE (v79/v80) mora no 0x9031 dos ajustes (b[0x14BDD]) como 0xE8 + o nivel, e a carga dos
# ajustes na partida (0x01E55C9A) zera esse byte quando ele passa de 1: "if (r1 >= 2) { r1 = 0; b[r4+r0] =
# r1 }" em 0x01E55D2C, com r0 = 1373 (0x14BDD - 0x14680) vindo de r1 + 6, o que a varredura da v59 nao via.
# Nada mais de fabrica le ou grava o byte. O "r1 = 0" vira nop e a escrita devolve o mesmo valor: a NOISE GATE
# passa a sobreviver ao desligar. Os outros bytes que essa carga confere sao de fabrica e ficam (o PF2, o PF2
# LONG PRESS e o PF3 em 0x14BD7..0x14BD9, ate 8; a zona dos lados em 0x14BDB e 0x14BDC, ate 15).
# v111: o 'W' do bloco 0x9000 pelo cabo (0x01E43A32) devolve a 2a metade dos 64 B com um memcpy de 39 B
# (0x01E43A4A; "r2 = 39" em 0x01E43A48), o tamanho da copia da partida e da gravacao. Os 7 a mais vem de
# depois do buffer (0x14E02 + 64 = 0x14E42), onde o 'W' do 0x8000, que o CHIRP grava logo antes, deixa o VFO
# A: o 0x9040..0x9046 recebia os 7 primeiros bytes dele (a frequencia em BCD). Com 32 so os 32 B que chegam
# vao para os ajustes, e o 0x9040..0x9046 (o envio armado e o EXIT segurado, mensagem.c) fica como estava.
# v201: a ida do PTT (0x01E43E8A) so le o TX SIDE com o TDR em 1 ("r0 = b[0x14B70]; if (r0 != 1) goto 0x01E43FC0", em
# 0x01E43F86..0x01E43F8E), e com o MULTI WATCH em OFF o PTTB e o PTTC nao saiam no B nem na C. O "if" vira nop: o
# gancho_tx_abc (bancos.c), logo depois, roda sempre, e o r0 do TDR ele sobrescreve.
# v203: na TX recusada (0x01E4118C..0x01E411CC), a destroca ("call 0x01E40E52", que era o gancho_tx_volta) e o zerar
# da marca ("b[0x15384] = 0") viram nop: o lado da TX fica a vista ate o PTT soltar, com a marca, e o
# gancho_tx_recusada destroca (CHAMADAS_LIVRE, 0x01E4676E). O "if (marca == 0)" de antes so pula os nops.
AJUSTES_REMENDOS = ((0x01E55D30, bytes.fromhex('4120'), bytes.fromhex('0000'),
                     'NOISE GATE: a partida nao zera mais o 0x9031'),
                    (0x01E55D18, bytes.fromhex('35e90900'), bytes.fromhex('35e91000'),
                     'as laterais: a partida zera os quatro PF de 16 em diante, e nao de 9 (v200, rapido.c)'),
                    (0x01E43A48, bytes.fromhex('4a27'), bytes.fromhex('4a20'),
                     "o 'W' do bloco 0x9000 pelo cabo copia so os 32 B que chegam (r2 = 39 -> 32)"),
                    (0x01E43F8E, bytes.fromhex('80f81702'), NOP,
                     'TX SIDE: a ida do PTT o le tambem com o MULTI WATCH em OFF (o "if (TDR != 1)" vira nop; v201)'),
                    (0x01E411AE, bytes.fromhex('bfea50fed8ee4167'), NOP + NOP,
                     'TX recusada: a destroca e o zerar da marca viram nop, e a troca fica ate o PTT soltar (v203)'))
# v213: o TX TIMEOUT cortava no dobro do que o menu escreve. O texto e o valor x 15 s (0x01E395FE), e o passo 1 da TX arma
# a contagem com o valor x 300 (0x01E46D04), que o tique desce uma vez a cada 100 ms: 30 s por passo. O dono viu no radio, com
# 15S (e a V0.12 faz igual). Com x 150, 15S corta em 15 s; o manipulador e os envios do app seguem (mensagem.c, morse_ble.c).
AJUSTES_REMENDOS += ((0x01E46D04, bytes.fromhex('e1e1962f'), bytes.fromhex('e1e19620'),
                      'TX TIMEOUT: 15 s por passo, como o menu escreve (r2 * 300 -> r2 * 150; v213)'),
                     # o "r9 = 0x01E600F4", o nome do Bluetooth na flash, vira "r9 = 0x716C", a copia dele na RAM
                     (0x01E3CEC8, bytes.fromhex('c9fff400e601'), bytes.fromhex('c9ff6c710000'),
                      'Bluetooth: o anuncio leva o nome da RAM, que segue o KEYPAD (ajustes.c, ble_nome; v213)'))
# v109: o medidor S (tela.c, b_sinal) 4 vezes por segundo. O laco do sinal (0x01E4622A, a cada 10 ms) poe
# o contador lento b[0x14614] de 0 a 9, um passo a cada 10 voltas, e escolhe a tarefa dele no tbh de
# 0x01E46A38 (r0 = lento - 1; acima de 7, nenhuma): 1 e 6 em 0x01E46A4A, 2 e 7 em 0x01E46C72, 3 e 8 no
# medidor (0x01E46C7A: "call 0x01E46166; goto" o fim do laco, 0x01E4772E) e 4 e 5 direto no fim. As
# entradas do 4 e do 5 (meias palavras em 0x01E46A40 e 0x01E46A42, destino = 0x01E46A3A + 2 x entrada)
# passam de 0x067A, o fim, a 0x0120, a do medidor: ele roda nos tiques 3, 4, 5 e 8.
# v151: o MO sempre pelo caminho que volta ao lado em evidencia (0x01E3FDE4): com portadora no outro lado da escuta, ele abria
# aquele; e o medidor comeca vazio, sem o cheio de fabrica, que piscava antes do nivel de verdade
MO_REMENDOS = ((0x01E4534C, bytes.fromhex('bfea64fa'), bytes.fromhex('40204020'), 'MO: nao olha a portadora do lado que esta na escuta'),
               (0x01E45382, bytes.fromhex('402a'), bytes.fromhex('4020'), 'MO: o medidor comeca vazio'))
SINAL_REMENDOS = ((0x01E46A40, bytes.fromhex('7a06'), bytes.fromhex('2001'),
                   'tique lento 4: o medidor, no lugar de nada'),
                  (0x01E46A42, bytes.fromhex('7a06'), bytes.fromhex('2001'),
                   'tique lento 5: o medidor, no lugar de nada'))
SINAL_REMENDOS += MO_REMENDOS
# v168: a espera por canal em milissegundos (bancos.c). Cada canal novo carregava 2 tiques de 100 ms no h[0x14618]
# ("r0 = 2; h[r4+0] = r0" nas duas rotinas que avancam, a do modo 3 e a do 11, que esperam ele zerar); a v167 o zerou,
# e cada canal ficou com uma medida so, antes de o squelch abrir. Agora o avanco guarda ali a hora da sintonia, e as
# duas chamadas dele no passo 1 da tarefa (fechado) passam pelo gancho_scan (o SCAN_EM, no modo 3) e pelo noaa_avanca
# (no 11), que so deixam o canal ESPERA_CANAL ms depois. Nos passos 2 e 3 (a retomada, com o 50 que a parada poe) a
# trava de fabrica fica. Depois do
# "h = r0" vem a volta ({pc, r5, r4} = [sp++]): o r0 que o busca_sintonizou devolve (0, como na v167) e o que o avanco
# devolve, e nenhum chamador o le: na tarefa, 0x01E46EBA e 0x01E46F56 o escrevem; nas setas (0x01E4C324, 0x01E4C472) vem
# a 0x01E40BE6, que tambem o escreve antes de ler.
CHAMADAS_NO_LUGAR += ((0x01E45946, bytes.fromhex('4022c860'), 'busca_sintonizou',
                       'busca: a hora da sintonia no h[0x14618] (modo 3)'),
                      (0x01E45A7C, bytes.fromhex('4022c860'), 'busca_sintonizou',
                       'busca: a hora da sintonia no h[0x14618] (modo 11, o NOAA)'))
AVANCA_NOAA_ERA = 0x01E45A42
CHAMADAS_LIVRE += ((0x01E46F52, AVANCA_NOAA_ERA, 'noaa_avanca', 'busca: o canal so sai depois da espera (modo 11)'),)
# v168: o * curto (evento 23) para a busca, como o # curto (24) e o * longo (28): a entrada dele no tbh das teclas do
# modo 3 (0x01E4BD72, eventos 19 a 28) vai do caso que nao faz nada (0x395, 0x01E4C49E) ao da parada (0xA, 0x01E4BD88),
# o mesmo da entrada seguinte, a do # curto (o conferir.py 4y confere as duas).
TECLAS_REMENDOS = ((0x01E4BD7C, bytes.fromhex('9503'), bytes.fromhex('0a00'), 'busca: o * curto para, como o # curto'),)
# v198: o leitor das teclas do laco do sinal (0x01E46478..0x01E464E2) troca a funcao da lateral por um evento pela tabela de
# 0x01E5FDC5 (secao 57), e o valor acima de 7 vai a um evento fixo: 7 (RADIO) no PF2, 28 (SCAN) no PF2 LONG e 10 (TX
# POWER) no PF3, cada um um "r1 = n" antes do "if (r0 > 7)". Os tres viram "r1 = 33", o evento do 0 segurado, que a
# interface leva a acao 33 na tela principal: a lista do QUICK ACCESS. (sitio, antes, depois, o "if" de fabrica que vem
# logo depois e fica, o que e; o conferir.py, 4z, confere os quatro.)
LATERAIS_REMENDOS = ((0x01E46480, bytes.fromhex('4127'), bytes.fromhex('4921'), bytes.fromhex('00fc2e0e'),
                      'PF2 em 8: o QUICK ACCESS (evento 33)'),
                     (0x01E464B4, bytes.fromhex('412a'), bytes.fromhex('4921'), bytes.fromhex('80fc0f0e'),
                      'PF3 em 8: o QUICK ACCESS (evento 33)'),
                     (0x01E464D2, bytes.fromhex('413c'), bytes.fromhex('4921'), bytes.fromhex('00fc050e'),
                      'PF2 LONG em 8: o QUICK ACCESS (evento 33)'))
# v195: a leitura do RSSI da medida do espectro (0x01E4ACFC, que a varredura e o ponto parado chamam, de 0x01E4AF6E e
# 0x01E4AED8) passa pelo espectro_rssi (medidores.c), que le de novo enquanto o valor sobe: com uma portadora forte, a
# primeira leitura saia bem abaixo da do ponto parado. So r0 vai e volta, como na leitura de fabrica (0x01E407C0).
CHAMADAS_LIVRE += ((0x01E4AD00, 0x01E407C0, 'espectro_rssi', 'espectro: o RSSI lido de novo enquanto sobe'),)
PRECISA += ('espectro_rssi',)
# v167: o THRESHOLD (bancos.c): as duas medidas do squelch do passo 1 da busca, as que decidem parar, passam pelo
# busca_sinal. As das retomadas (0x01E46EAA, 0x01E46EC2, 0x01E46F46, 0x01E46F5E) ficam com o squelch.
SQL_ABERTO_ERA = 0x01E44818
CHAMADAS_LIVRE += ((0x01E46AEC, SQL_ABERTO_ERA, 'busca_sinal', 'busca: o THRESHOLD no passo 1 (modo 3)'),
                   (0x01E46F20, SQL_ABERTO_ERA, 'busca_sinal', 'busca: o THRESHOLD no passo 1 (modo 11)'))
# v125: o barramento do BK4819 mais rapido. A escrita de registrador (0x01E39D82) e a leitura (0x01E407C0)
# mandam bit a bit, e cada bit espera duas vezes pela 0x01E38554 com r0 = 7 (ela multiplica por 4 ou 16 e da
# tantas voltas de nop em 0x01E35E62): cada acesso leva 1,36 ms, e o trafego vazava para o audio (o apito da
# v124). O BK4819 aceita o SCK a 8 MHz, com 25 ns em alto e em baixo (TRM, tabela 2-1): as esperas de cada bit
# passam de 7 a 1 (4 ou 16 voltas, nunca 0, que daria 2^32). A do comeco, a do fim e a da troca de direcao do
# SDATA na leitura ficam. O 0x01E39D22, que manda os bytes, so e chamado pela escrita e pela leitura.
BARRAMENTO_REMENDOS = ((0x01E39D60, bytes.fromhex('4027'), bytes.fromhex('4021'), 'envio de bit: espera antes do SCK subir'),
                       (0x01E39D70, bytes.fromhex('4027'), bytes.fromhex('4021'), 'envio de bit: espera depois do SCK subir'),
                       (0x01E40844, bytes.fromhex('4027'), bytes.fromhex('4021'), 'leitura de bit: espera com o SCK alto'),
                       (0x01E4085C, bytes.fromhex('4027'), bytes.fromhex('4021'), 'leitura de bit: espera com o SCK baixo'))
# v157: a serial do cabo a 115200 fora do modo UPDATE. A partida liga a UART pelo 0x01E4381A(baud) em 0x01E54A92 com
# "r0 = 0xE100" (57600) na instrucao de antes; a troca para o modo UPDATE (0x01E4C092..0x01E4C096) a liga de novo com
# "r0 = 0x1C200" (115200), na mesma forma de 4 bytes, que e a que entra aqui. O 0x01E4381A so tem esses dois
# chamadores, e o modo UPDATE (a recuperacao pelo BinTalk) segue igual: ele poe os 115200 dele. O CHIRP e o Tempra
# Link tentam 115200 e, sem resposta, 57600 (o firmware de fabrica e o TEMPRA ate a v156).
# v160: 460800, para o espelho do controle remoto (a tela inteira, 8 KB, levava 0,7 s so de serial a 115200). O
# imediato dessa instrucao e o (0x80 | os 7 bits de baixo) rotacionado pelos 9 de cima: 0xE1 rotacionado da 57600
# (0c61), 115200 (0be1) e 460800 (0ae1), conferido no montador da JieLi. O modo UPDATE fica nos 115200 dele. O CHIRP e
# o Tempra Link tentam 460800, 115200 (v157 a v159) e 57600.
# v178: a partida volta aos 57600 de fabrica (o remendo saiu), e o CABLE SPEED (bancos.c, cabo_vigia) passa a 115200 ou
# a 460800 depois dela, pela sequencia da entrada do UPDATE. O conferir.py confere os bytes de fabrica.
SERIAL_REMENDOS = ()
# v180: a fila do que o radio manda pelo BLE. A ligacao abre a fila da biblioteca (0x01E4E4D0: o comando 7, o
# ATT_SEND_INIT, com o buffer de 947 B em 0x13BC4 e o MTU 247), que o parte (0x01E0A4B0) em 188 B de controle, o MTU
# (o maior pacote que sai: a troca de MTU fica no menor dos dois, 0x01E10C2A) e a fila, o resto: 512 B. Cada
# notificacao ocupa nela o que leva e mais 6 (0x01E0A33C), e o envio (0x01E4E884) descarta, calado, a que nao cabe: o
# estado e o retrato da tela (27 notificacoes, 687 B) perdiam os 7 ultimos pedacos, com as somas, e a tela nunca
# chegava pelo Bluetooth. Com o MTU 23 (pacotes de ate 23 B; os do retrato tem 20), a fila vai a 736 B no mesmo buffer.
BLE_REMENDOS = ((0x01E4E4D6, bytes.fromhex('7837'), bytes.fromhex('4037'),
                 'a fila de saida com 736 B, e nao 512: o MTU da biblioteca vai de 247 a 23'),)
BLE_FILA_EM, BLE_FILA_COMANDO = 0x01E4E4EA, 0x01E0A5BE   # a chamada do ATT_SEND_INIT, e a dos comandos do BLE
SERIAL_EM, SERIAL_FABRICA = 0x01E54A8E, bytes.fromhex('60e0610c')
SERIAL_BAUD = 57600
SERIAL_LIGA, SERIAL_UPDATE_EM = 0x01E4381A, 0x01E4C092


def imediato_rotacionado(b):
    """O valor do "r0 = imediato" de 4 bytes (60 e0 + meia palavra): (0x80 | h & 0x7F) rotacionado h >> 7 a direita."""
    h = b[2] | b[3] << 8
    r = h >> 7 & 31
    v = 0x80 | h & 0x7F
    return (v >> r | v << (32 - r)) & 0xFFFFFFFF
# (onde, o ponteiro de fabrica, o simbolo novo, o que e)
PONTEIROS_LIVRE = ((0x01E60B60, 0x01E5B7AA, 'tecla_zero', 'editor: a tecla 0 com o espaco primeiro e - / = + @'),
                   # v86 (experimental): o APRS pelo DAC. A abertura do microfone (0x01E41CBA) entrega a
                   # interrupcao de audio o 0x01E41C06, que leva cada bloco ao DAC ou a NR, num "r0 = imm32"
                   # em 0x01E41CEC (o valor nos 4 ultimos bytes, 0x01E41CEE); o gancho_mic poe o AFSK no lugar
                   # das amostras durante o envio e, fora dele, segue para o 0x01E41C06.
                   (0x01E41CEE, 0x01E41C06, 'gancho_mic', 'APRS pelo DAC: o bloco do microfone pelo gancho'))
MENSAGEM = ('texto15', 'gancho_teclas', 'gancho_ida_ptt', 'gancho_fim_tx', 'gancho_mic', 'tecla_zero', 'acao_le',
            'morse_rx_grava', 'morse_wpm_le', 'morse_wpm_grava', 'morse_wpm_exibe', 'titulo_morse_wpm',
            'morse_tom_le', 'morse_tom_grava', 'morse_tom_exibe', 'titulo_morse_tom',
            'aprs_ind_le', 'aprs_ind_grava', 'aprs_ind_exibe', 'titulo_aprs_ind',
            'aprs_ssid_le', 'aprs_ssid_grava', 'aprs_ssid_exibe', 'titulo_aprs_ssid',
            'aprs_dest_le', 'aprs_dest_grava', 'aprs_dest_exibe', 'titulo_aprs_dest',
            'aprs_caixa_abre', 'gancho_limpa_caixa', 'gancho_limpa_volta', 'aprs_caminho_le', 'aprs_caminho_grava',
            'aprs_caminho_opcoes', 'titulo_aprs_caminho', 'aprs_rx_grava', 'aprs_rx_opcoes', 'titulo_aprs_rx',
            'modem_ganho_le', 'modem_ganho_grava', 'titulo_modem_ganho', 'modem_ganho_opcoes',
            'aprs_decode_le', 'aprs_decode_grava', 'titulo_aprs_decode', 'aprs_decode_opcoes')
NA_LIVRE += MENSAGEM
PRECISA += MENSAGEM
CHAMADAS_LIVRE += ((0x01E477FC, 0x01E3FF3E, 'keyer_audio_tx', 'Morse: mute the microphone at TX start'),)
# v210: com o manipulador ligado, o PTT do radio e uma palheta em qualquer tela, e nem ele nem o VOX abrem a voz
CHAMADAS_LIVRE += ((0x01E43FC4, 0x01E41022, 'gancho_ida_voz', 'manipulador: a palheta nao abre a voz'),
                   (0x01E4749A, 0x01E41022, 'gancho_vox', 'manipulador: o VOX nao abre a voz'))
PRECISA += ('gancho_ida_abc', 'gancho_ida_voz', 'gancho_vox')
PRECISA += ('keyer_audio_tx', 'keyer_get_mode', 'keyer_set_mode', 'keyer_mode_title', 'keyer_mode_options')
PRECISA += ('keyer_get_qsk', 'keyer_set_qsk', 'keyer_qsk_title', 'keyer_qsk_options')
PRECISA += ('keyer_get_reverse', 'keyer_save_reverse', 'keyer_reverse_title')

# v138: o PA no maximo em 90% (bancos.c, gancho_pa): o passo 0 da TX chama 0x01E44526 com o P da calibracao, e
# e a unica chamada com o P (o fim da TX chama com 0); o gancho limita o P a 229.
CHAMADAS_LIVRE += ((0x01E478BA, 0x01E44526, 'gancho_pa', 'TX: o bias do PA no maximo 229 (90%)'),)
V138 = ('gancho_pa',)
NA_LIVRE += V138
PRECISA += V138
# v140: o menu de canais, como no UV-17L (mensagem.c). O CH-NAME, o DELCH e o MEMCH viram listas: numeros com exibicao
# propria, no tipo 4 do MEMCH e com o maximo de 960 que o motor ja usa nele. Os nomes novos ficam em titulos nossos, e o
# SAVE da bateria vira BATTERY SAVE, para nao haver dois SAVE. O menu rapido do 3 segurado (a tabela de um item em
# 0x01E5E5AC) usa as mesmas rotinas. As setas passam pelos ganchos nos quatro sitios de SETAS, que ja trocavam o
# sentido; as duas rotinas nao se desviam na entrada, porque o "call" relativo do comeco delas nao se refaz em outro
# lugar.
SAVE_BATERIA_ITEM, MEMCH_ITEM, DELCH_ITEM = 3, 12, 13
LISTA_CAMPOS = dict(maximo=960, get='lista_le', exibe='lista_exibe')
ITENS_MUDADOS[CH_NAME] = dict(LISTA_CAMPOS, flags=0x84, set='chname_grava', nome='titulo_ch_nome', nome_cn='titulo_ch_nome')
ITENS_MUDADOS[DELCH_ITEM] = dict(LISTA_CAMPOS, set='delete_grava', nome='titulo_apaga', nome_cn='titulo_apaga')
ITENS_MUDADOS[MEMCH_ITEM] = dict(LISTA_CAMPOS, set='save_grava', nome='titulo_salva', nome_cn='titulo_salva')
ITENS_MUDADOS[SAVE_BATERIA_ITEM] = dict(nome='titulo_bateria', nome_cn='titulo_bateria')
for i_, s_ in RENOMES.items():
    ITENS_MUDADOS.setdefault(i_, {}).update(nome=s_, nome_cn=s_)
TABELA_RAPIDA_SAVE = 0x01E5E5AC
RAPIDA_SAVE_ERA = bytes.fromhex('84c0031e8ae301')
RAPIDA_SAVE_CAMPOS = (('get', 'lista_le'), ('set', 'save_grava'), ('nome', 'titulo_salva'), ('exibe', 'lista_exibe'))
# o CH NAME e o DELETE so estao na nossa tabela de menu; as tres rotinas do menu rapido ficam no .livre, porque ele
# esta no app.bin de fabrica, e dali nada aponta para os caminhos nem para a reserva
V140 = ('gancho_seta_mais', 'gancho_seta_menos', 'lista_le', 'lista_exibe', 'save_grava',
        'titulo_ch_nome', 'titulo_apaga', 'titulo_salva', 'titulo_bateria')
NA_LIVRE += V140 + tuple(s_ for _, s_ in RAPIDA_NOMES)
PRECISA += V140 + tuple(RENOMES.values())

# Envio da tela de dois VFOs (gancho_envia, no tela.c). O gancho entra no ENVIO do pedaco para o
# LCD (envia(), 0x01E3ADBC): se uma rotina de fabrica da tela de dois VFOs chegar la com a tela B
# desenhando, ele redesenha da tela B o lado a que a janela pertence; fora da tela de dois VFOs
# (layout 0), faz o envio de fabrica. Ate a v36 ele tambem pintava o realce verde do lado em
# evidencia (dai o nome), que so aparecia no idioma chines; o chines saiu na v37, e o realce com ele.
#
# Os sitios abaixo sao TODAS as chamadas de envia() dentro das seis funcoes que desenham a tela de
# dois VFOs, lidas uma por uma no desmontado. Sao call de 4 bytes trocadas no lugar: nao cresce o
# codigo.
#
# O que faltava na v14 estava aqui: ela so tinha os tres sitios de atualizacao PARCIAL (barra,
# numero e nome), que correm quando se troca de canal. O redesenho completo - que e o que acontece
# ao trocar de A para B - passa por 0x01E3C132 e pelo desenhador de bloco 0x01E3BD04, que nao
# tinham gancho nenhum. Era por isso que o verde so aparecia na barra e so ao mudar de canal.
REALCE_ERA = 0x01E3ADBC
REALCE_SITIOS_GANCHO = (
    # desenhador de bloco (0x01E3BD04), um bloco por lado: frequencia, nome e o que o modo pedir
    (0x01E3BF38, 'bloco: modo 2, linha do nome'),
    (0x01E3BF8E, 'bloco: modos 1 e 3, linha do nome'),
    (0x01E3C014, 'bloco: modo 4, frequencia'),
    (0x01E3C066, 'bloco: frequencia (saida comum)'),
    # complemento do bloco (0x01E3C06E): a faixa da direita, y = 56/95 no lado em evidencia e
    # 19/91 no compacto - os mesmos limites, por outra tabela (0x01E3C0BE). O primeiro sitio so
    # corre na tela de um VFO (com r0 == 0 o desvio em 0x01E3C07C pula janela e envio); fica na
    # lista por completude, e o gancho nao pinta nada la.
    (0x01E3C0A4, 'complemento: marca do lado, (0,18,41,55), so na tela de um VFO'),
    (0x01E3C12A, 'complemento: faixa da direita, (132,160,y,y+22)'),
    # linha de informacoes do lado em evidencia (0x01E3B2C4: o "H" de potencia e companhia), y = 18
    # com o A e 57 com o B; so e desenhada para o lado expandido (layout 0 e 3 pulam janela e envio)
    (0x01E3B4AE, 'informacoes: linha do H, (0,160,y,y+12), y=18 no A e 57 no B'),
    # tela principal (0x01E3C132): as tres faixas de barra de sinal
    (0x01E3C176, 'tela: barra do A compacto, (0,160,41,55)'),
    (0x01E3C19E, 'tela: barra do A expandido, (0,160,74,88)'),
    (0x01E3C1D0, 'tela: barra do B, (0,160,114,128)'),
    # recepcao e transmissao (0x01E40F1C com argumento 1 ou 2): a barra do lado que recebe ou
    # transmite e redesenhada em janela propria, com os segmentos e o texto RX/TX em x=127; e,
    # no modo frequencia, a linha grande tambem
    (0x01E3B7CA, 'RX/TX: barra e texto RX/TX, janela propria (19,140,y,y+9), y=77 no A e 115 no B'),
    (0x01E41008, 'RX/TX: linha grande no modo frequencia, (0,160,y,y+24), y=30 no A e 69 no B'),
    # atualizacoes parciais, que correm ao trocar de canal
    (0x01E41452, 'parcial: barra de sinal'),
    (0x01E4147E, 'parcial: barra de sinal (nivel)'),
    (0x01E4B294, 'parcial: nome e frequencia, y=30 no A e 69 no B'),
    (0x01E4B322, 'parcial: numero do canal, y=62 no A e 101 no B'),
)
# As duas chamadas que limpam a tela e a redesenham inteira passam pelo gancho_limpa (tela.c): na
# tela de dois VFOs a limpeza de fabrica nao roda, porque a tela inteira vem logo depois e a tela B
# a desenha toda; fora dela (layout 0), a limpeza de fabrica. Ate a v36 ele tambem enchia de verde
# o lado em evidencia, que as janelas nao cobrem inteiro. A entrada do menu tambem limpa no modo 2,
# mas por outra chamada (0x01E4CBAE), e nao e tocada.
LIMPA_ERA = 0x01E3ACBA
LIMPA_SITIOS = (
    (0x01E3C294, 'limpa e redesenha (0x01E3C290): partida, saida do menu e mais 14 chamadores'),
    (0x01E40F66, 'limpa e redesenha na troca de lado (0x01E40F1C)'),
)

# Sentido das setas no menu. De fabrica a seta de cima AVANCA o valor/item - que esta desenhado
# mais abaixo na tela - e a de baixo retrocede: logico pelo numero, estranho pela posicao. As duas
# rotinas abaixo atendem as duas telas (lista de itens quando b[0x14BF9] != 1, lista de valores
# quando == 1) e so mexem na estrutura do menu em 0x14BF4, entao inverter nao afeta o sobe/desce
# de canal da tela inicial nem a busca. Sao quatro sitios de chamada (duas de cada), um par por
# contexto de tecla; trocando os quatro, cada contexto passa a andar para o outro lado. O editor
# de texto tem caminho proprio no tratador e nao passa por aqui.
SETAS_INVERTIDAS = True
AVANCA, RETROCEDE = 0x01E49F60, 0x01E49FF4
SETAS = ((0x01E4D094, AVANCA), (0x01E4D12A, AVANCA),
         (0x01E4D0A4, RETROCEDE), (0x01E4D0AA, RETROCEDE))
SETA_GANCHO = {AVANCA: 'gancho_seta_menos', RETROCEDE: 'gancho_seta_mais'}   # v140: o de cada sitio, ja invertido


def monta_call(origem, destino):
    """Codifica a instrucao de chamada do pi32v2 (4 bytes, deslocamento de 23 bits em palavras)."""
    d = (destino - origem - 4) // 2
    if not -0x200000 <= d < 0x200000:
        raise SystemExit(f'chamada de {origem:#x} para {destino:#x} esta longe demais')
    d &= 0x3FFFFF
    return bytes([0x80 | ((d >> 16) & 0x3F), 0xEA, d & 0xFF, (d >> 8) & 0xFF])


def monta_goto(origem, destino):
    """O desvio de 4 bytes: mesmo formato da chamada, com 0xC0 no lugar de 0x80 no primeiro byte
    (conferido contra o llvm-objdump: "c0 ea 79 08" = goto 4338, "ff ea c7 f5" = goto -5234)."""
    return bytes([0x40 | monta_call(origem, destino)[0]]) + monta_call(origem, destino)[1:]


def confere_trava(escritas):
    for endereco, tamanho, descricao in escritas:
        for ini, fim, oque in PROTEGIDAS:
            if endereco <= fim and ini <= endereco + tamanho - 1:
                raise SystemExit(f'TRAVA: "{descricao}" escreveria em {endereco:#x}..'
                                 f'{endereco + tamanho - 1:#x}, dentro de {ini:#x}..{fim:#x} ({oque}). Recusado.')
    print(f'trava: {len(escritas)} escritas conferidas contra {len(PROTEGIDAS)} areas protegidas - ok')


def monta_imm8(reg, valor):
    """Instrucao de 2 bytes "rX = imm8" (codificacao conferida em scripts/retangulos.py)."""
    if not 0 <= reg <= 7 or not 0 <= valor <= 0xFF:
        raise SystemExit(f'r{reg} = {valor} nao cabe na instrucao de 2 bytes')
    return bytes((0x40 | ((valor >> 5) & 7) << 3 | reg, 0x20 | (valor & 0x1F)))


# v199: as constantes do QUICK ACCESS (src/rapido.h) contra o menu: as pastas, a TOOLS e os itens dela na ordem
FERRAMENTAS = {'FERR_LANTERNA': 'FLASHLIGHT', 'FERR_NOAA': 'NOAA', 'FERR_RADIO': 'RADIO', 'FERR_SINAL': 'SIGNAL INFO',
               'FERR_ESPECTRO': 'SPECTRUM', 'FERR_SSTV': 'SSTV', 'FERR_CASCATA': 'WATERFALL'}
def confere_rapido(grupos):
    h = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'rapido.h'), encoding='utf-8').read()
    d = {m[0]: int(m[1]) for m in re.findall(r'#define\s+(RAPIDO_PASTAS|RAPIDO_TELAS|GRUPO_\w+|RAPIDO_STYLE)\s+(\d+)u', h)}
    ferr = re.search(r'enum\s*\{\s*(FERR_[^}]*)\}', h)[1]
    ferr = [n.split('=')[0].strip() for n in ferr.split(',')]
    erros = []
    if d.get('RAPIDO_PASTAS') != len(grupos):
        erros.append(f'RAPIDO_PASTAS {d.get("RAPIDO_PASTAS")}, e o menu tem {len(grupos)} pastas')
    for nome, pasta in (('GRUPO_TOOLS', 'TOOLS'), ('GRUPO_APRS', 'APRS (SMS)'), ('GRUPO_MORSE', 'MORSE')):
        if d.get(nome) != grupos.index(pasta):
            erros.append(f'{nome} {d.get(nome)}, e a {pasta} e a {grupos.index(pasta)}')
    if d.get('RAPIDO_STYLE') != grupos.index('STYLE') + 1:
        erros.append(f'RAPIDO_STYLE {d.get("RAPIDO_STYLE")}, e a STYLE e o destino {grupos.index("STYLE") + 1}')
    if d.get('RAPIDO_TELAS') != len(GRUPOS['TOOLS']):
        erros.append(f'RAPIDO_TELAS {d.get("RAPIDO_TELAS")}, e a TOOLS tem {len(GRUPOS["TOOLS"])} itens')
    if [FERRAMENTAS.get(n) for n in ferr] != sorted(GRUPOS['TOOLS']):
        erros.append(f'os FERR_ do rapido.h ({", ".join(ferr)}) nao seguem a TOOLS ({", ".join(sorted(GRUPOS["TOOLS"]))})')
    if erros:
        raise SystemExit('rapido.h: ' + '; '.join(erros))


def ordem_da_copia():
    """Posicoes da copia: os itens de fabrica (menos o ZONE) com os dos bancos no lugar dele.

    Cada elemento e o indice do item original ou o dicionario de um item novo.

    Saem dois itens de fabrica, a pedido do usuario: o **ZONE** (indice 11) e o **Zone Or Channel**
    (indice 10), que escolhe entre navegar por zona ou por canal cheio - sem o ZONE ele nao tem mais
    serventia. O banco faz o papel dos dois, com muito mais liberdade. Com os dois fora, a tabela
    nova tem 54 itens e cabe exatamente nas 54 vagas da original. As FUNCOES continuam no
    firmware; o que sai sao os itens de menu delas.
    """
    de_fabrica = [i for i in range(ITENS_ORIGINAIS) if i not in ITENS_FORA]
    ordem = []
    for i in de_fabrica[:ZONA_OU_CANAL] + list(ITENS) + de_fabrica[ZONA_OU_CANAL:]:
        ordem.append(i)
        if isinstance(i, int):
            ordem += ITENS_DEPOIS.get(i, [])
    return ordem


def itens_da_copia(app):
    """Os itens do menu (28 bytes cada), na ordem da copia: os de fabrica que ficam, com os campos de
    ITENS_MUDADOS trocados, e os nossos, cada um no molde dele."""
    inicio = TABELA - BASE_APP
    original = app[inicio:inicio + ITENS_ORIGINAIS * TAM_ITEM]
    itens = []
    for quem in ordem_da_copia():
        molde = quem if isinstance(quem, int) else quem['molde']
        item = bytearray(original[molde * TAM_ITEM:(molde + 1) * TAM_ITEM])
        if isinstance(quem, int):
            for campo, valor in ITENS_MUDADOS.get(quem, {}).items():
                if campo == 'maximo':
                    struct.pack_into('<H', item, 1, valor)
                elif campo == 'flags':
                    item[0] = valor
                else:
                    struct.pack_into('<I', item, CAMPO[campo], S[valor])
        else:
            if quem['flags'] is not None:      # None: as do molde (o MDF-C, uma lista como o MDF-A)
                item[0] = quem['flags']
            struct.pack_into('<H', item, 1, quem['maximo'])
            for campo, chave in (('get', quem['get']), ('set', quem['set']), ('nome', quem['titulo']),
                                 ('nome_cn', quem['titulo']), ('exibe', quem.get('exibe')),
                                 ('opcoes_cn', quem.get('opcoes_cn'))):
                if chave:
                    struct.pack_into('<I', item, CAMPO[campo], S[chave])
        itens.append(bytes(item))
    return itens


def texto_em(endereco, app, codigo, tela):
    """A cadeia em `endereco` como o radio a mostra: no app.bin (com a revisao dos TEXTOS), no .text
    (codigo) ou no .livre (tela)."""
    for e, _, novo in TEXTOS:
        if e == endereco:
            return novo
    # o .livre primeiro: ele fica dentro da faixa do app.bin, no lugar dos decodificadores
    for base, dados in ((LIVRE, tela), (ENDERECO_CODIGO, codigo), (BASE_APP, app)):
        o = endereco - base
        if 0 <= o < len(dados):
            return bytes(dados[o:dados.index(0, o)]).decode('latin1')
    raise SystemExit(f'nome de item fora do app, do .text e do .livre: {endereco:#x}')


def rotulo(nome):
    """O que o radio mostra de um item do menu: o texto de um item nosso que tem um (v83: os da MORSE e da APRS,
    sem o prefixo da pasta, que as duas pastas repetem: MESSAGE e SEND); senao, o proprio nome."""
    for quem in ordem_da_copia():
        if isinstance(quem, dict) and quem['nome'] == nome:
            return quem.get('texto', nome)
    return nome


def monta_menu(app, codigo, tela):
    """A tabela do menu (v53: os grupos, e depois os itens de cada grupo, na ordem dos grupos) e o
    menu_textos (a quantidade de grupos e de posicoes da tabela, uma marca por posicao - v55 -, as
    listas com os nomes dos itens de cada grupo e os nomes dos grupos), grupos e itens em ordem
    alfabetica. Cada grupo e um item de lista sem get nem set (como o
    RESET de fabrica: com o get nulo, a preparacao do item zera valor e cursor, 0x01E485C8), com a
    quantidade de itens no maximo e os nomes deles nas opcoes."""
    itens = {}
    for quem, item in zip(ordem_da_copia(), itens_da_copia(app)):
        texto = texto_em(struct.unpack_from('<I', item, CAMPO['nome'])[0], app, codigo, tela)
        nome = quem['nome'] if isinstance(quem, dict) else texto
        if isinstance(quem, dict) and texto != rotulo(nome):
            raise SystemExit(f'o item {nome} mostra {texto!r}, e o montar espera {rotulo(nome)!r}')
        if nome in itens:
            raise SystemExit(f'dois itens de menu chamados {nome}')
        itens[nome] = item
    listados = [n for g in GRUPOS.values() for n in g]
    erros = ([f'{n} em mais de um grupo' for n in sorted(set(listados)) if listados.count(n) > 1]
             + [f'{n} sem grupo' for n in sorted(set(itens) - set(listados))]
             + [f'{n} nao e item do menu' for n in sorted(set(listados) - set(itens))]
             + [f'o grupo {g} tem {len(n)} itens' for g, n in GRUPOS.items()
                if not 1 <= len(n) <= ITENS_POR_GRUPO])
    erros += [f'marca para {g}/{n}, que nao e item do grupo' for g, n in MENU_MARCAS if n not in GRUPOS.get(g, ())]
    if erros:
        raise SystemExit('grupos do menu: ' + '; '.join(erros))
    grupos = sorted(GRUPOS)
    confere_rapido(grupos)
    base = S[TEXTOS_SIMBOLO]
    posicoes = len(grupos) + len(itens)
    textos = bytearray([len(grupos), posicoes, 0, 0]) + bytes(len(grupos))
    for g in grupos:
        textos += bytes(MENU_MARCAS.get((g, n), 0) for n in sorted(GRUPOS[g]))
    textos += bytes(-len(textos) % 4)                 # as listas sao de ponteiros: alinhadas em 4
    listas = []
    for g in grupos:
        listas.append(base + len(textos))
        for n in sorted(GRUPOS[g]):
            textos += itens[n][CAMPO['nome']:CAMPO['nome'] + 4]
    tabela = bytearray()
    for g, lista in zip(grupos, listas):
        item = bytearray(TAM_ITEM)
        struct.pack_into('<H', item, 1, len(GRUPOS[g]))
        for campo, valor in (('nome', base + len(textos)), ('nome_cn', base + len(textos)),
                             ('exibe', lista), ('opcoes_cn', lista)):
            struct.pack_into('<I', item, CAMPO[campo], valor)
        textos += g.encode('ascii') + b'\0'
        tabela += item
    for g in grupos:
        for n in sorted(GRUPOS[g]):
            tabela += itens[n]
    return bytes(tabela), bytes(textos)


# v174 e v176: o menu do radio (docs/engenharia-reversa.md, secao 44). Desde a v176 em duas pastas, como o principal: a
# entrada (0x01E49000) poe a tabela delas (tela.c radio_pastas, no .mortos31); a primeira abre os ajustes da banda e a
# segunda a CH MEMORY do radio (radio_memorias, no .mortos31: NAME, DELETE e SAVE, listas no molde do MEMCH de fabrica, o
# item 1, tipo 4, com as rotinas das listas do CH MEMORY, mensagem.c). Os ajustes (radio_ajustes e radio_ajustes_ssb, os
# itens de fabrica com o nome curto) moram no lugar exato das tabelas de fabrica (0x01E61168 e 0x01E6137C, o .mortos37 e
# o .mortos38 so com eles): o set do MODE (0x01E3DF26: r4 + 4345 e r4 + 4877), o OK (0x01E49A3C e + 532), o EXIT
# (0x01E4D552: r6 + 5640 e + 6172) e o tempo de saida do menu (0x01E46B34) as procuram ali e ficam como de fabrica. Na
# v174 e na v175 as tabelas eram outras: o set do MODE levava o menu a tabela de fabrica, que ja era codigo nosso.
RADIO_FABRICA = {'radio_ajustes': 0x01E61168, 'radio_ajustes_ssb': 0x01E6137C, 'radio_memorias': 0x01E61168}
RADIO_MEMCH = 1
RADIO_LISTAS = {'NAME': ('chname_grava', 'titulo_nome'), 'DELETE': ('delete_grava', 'titulo_apaga'),
                'SAVE': ('save_grava', 'titulo_salva')}
RADIO_TABELAS = (
    ('radio_ajustes', ((0, 'radio_nome_mode'), (2, 'radio_nome_band'), (3, 'radio_nome_step'), (4, 'radio_nome_lna'))),
    ('radio_ajustes_ssb', ((0, 'radio_nome_mode'), (2, 'radio_nome_step'), (3, 'radio_nome_bw'), (4, 'radio_nome_lna'),
                           (5, 'radio_nome_bfo'))),
    ('radio_memorias', ('NAME', 'DELETE', 'SAVE')),
)
# as duas pastas, itens de lista sem get nem set como os grupos do principal (monta_menu): o nome, de onde as opcoes
# comecam em radio_opcoes e quantas (o MODE na dos ajustes; o NAME, o DELETE e o SAVE na CH MEMORY)
RADIO_PASTAS = (('radio_nome_radio', 0, 1), ('radio_nome_memoria', 1, 3))
# A entrada acha a tabela pela banda: "r1 = a de FM e AM" (0x01E49026) e "r0 = r1 + 532" para a de SSB (0x01E4902C), que
# viram as pastas e "+ 0" (imediato de 12 bits: o byte 2 e o nibble baixo do 3); a contagem dela (a chamada de 0x01E3DE36
# em 0x01E49054) vira "r0 = 2". A contagem por banda, que o set do MODE usa para os ajustes ("r2 = 5" no AM em
# 0x01E3DE40, "r2 = 2" no FM em 0x01E3DE46, "r0 = 6" no SSB em 0x01E3DE48), vira 4, 1 e 5: sem o MEMCH.
RADIO_TABELA_EM = ((0x01E49026, bytes.fromhex('c1ff6811e601')),)
# o OK (0x01E49A3C) segue com o endereco de fabrica: e o dos ajustes de FM e AM (o +532, os de SSB)
RADIO_AJUSTES_EM = (0x01E49A3C,)
RADIO_SSB_EM = ((0x01E4902C, bytes.fromhex('00f11412')),)
RADIO_CONTA_EM = (0x01E49054, bytes.fromhex('bfeaefa6'), bytes.fromhex('40e00200'))
RADIO_CONTA = ((0x01E3DE40, bytes.fromhex('4225'), bytes.fromhex('4224'), 'AM: 5 -> 4'),
               (0x01E3DE46, bytes.fromhex('4222'), bytes.fromhex('4221'), 'FM: 2 -> 1'),
               (0x01E3DE48, bytes.fromhex('4026'), bytes.fromhex('4025'), 'SSB: 6 -> 5'))
RADIO_SIMBOLOS = ('radio_pastas', 'radio_memorias', 'radio_ajustes', 'radio_ajustes_ssb', 'radio_opcoes',
                  'radio_nome_radio', 'radio_nome_memoria', 'radio_nome_mode', 'radio_nome_band', 'radio_nome_step',
                  'radio_nome_bw', 'radio_nome_lna', 'radio_nome_bfo')


def monta_radio(app, simbolo, itens):
    """Os itens de uma tabela do radio: o de fabrica com o nome curto, ou a lista no molde do MEMCH."""
    base = RADIO_FABRICA[simbolo] - BASE_APP
    saida = bytearray()
    for it in itens:
        if isinstance(it, tuple):
            i, nome = it
            item = bytearray(app[base + i * TAM_ITEM:base + (i + 1) * TAM_ITEM])
            for campo in ('nome', 'nome_cn'):
                struct.pack_into('<I', item, CAMPO[campo], S[nome])
        else:
            item = bytearray(app[base + RADIO_MEMCH * TAM_ITEM:base + (RADIO_MEMCH + 1) * TAM_ITEM])
            item[0] = 0x84
            struct.pack_into('<H', item, 1, 960)
            set_, nome = RADIO_LISTAS[it]
            for campo, valor in (('get', 'lista_le'), ('set', set_), ('nome', nome), ('nome_cn', nome),
                                 ('exibe', 'lista_exibe'), ('opcoes_cn', 'lista_exibe')):
                struct.pack_into('<I', item, CAMPO[campo], S[valor])
        saida += item
    return bytes(saida)


def monta_pastas():
    """As duas pastas do menu do radio (v176), como os grupos do principal: sem get nem set, com as opcoes no maximo."""
    saida = bytearray()
    for nome, de, quantas in RADIO_PASTAS:
        item = bytearray(TAM_ITEM)
        struct.pack_into('<H', item, 1, quantas)
        for campo, valor in (('nome', S[nome]), ('nome_cn', S[nome]), ('exibe', S['radio_opcoes'] + 4 * de),
                             ('opcoes_cn', S['radio_opcoes'] + 4 * de)):
            struct.pack_into('<I', item, CAMPO[campo], valor)
        saida += item
    return bytes(saida)


def mortos_com_radio(app, mortos):
    """As secoes mortas com as tabelas do radio nos vetores (que saem do compilador com 0xFF e zeros); os ajustes tem de
    ficar no lugar das tabelas de fabrica."""
    for simbolo in ('radio_ajustes', 'radio_ajustes_ssb'):
        if S[simbolo] != RADIO_FABRICA[simbolo]:
            raise SystemExit(f'{simbolo} em {S[simbolo]:#x}, e nao no lugar da tabela de fabrica '
                             f'({RADIO_FABRICA[simbolo]:#x})')
    mortos = list(mortos)
    tabelas = [(s_, monta_radio(app, s_, i_)) for s_, i_ in RADIO_TABELAS] + [('radio_pastas', monta_pastas())]
    for simbolo, dados in tabelas:
        k = next(i for i, (de, ate) in enumerate(MORTOS) if de <= S[simbolo] < ate)
        o = S[simbolo] - MORTOS[k][0]
        b = bytearray(mortos[k])
        if bytes(b[o:o + len(dados)]) != b'\xff' + bytes(len(dados) - 1):
            raise SystemExit(f'{simbolo} ({S[simbolo]:#x}) nao e o vetor vazio')
        b[o:o + len(dados)] = dados
        mortos[k] = bytes(b)
    return mortos


def remenda_radio(app):
    """A entrada do menu do radio nas duas pastas (a tabela, o + 0 do SSB e a contagem 2) e a contagem dos ajustes."""
    for sitio, antes in RADIO_TABELA_EM:
        o = sitio - BASE_APP
        if bytes(app[o:o + 6]) != antes:
            raise SystemExit(f'{sitio:#x} nao e o endereco da tabela do radio: {bytes(app[o:o + 6]).hex()}')
        app[o + 2:o + 6] = struct.pack('<I', S['radio_pastas'])
    for sitio, antes in RADIO_SSB_EM:
        o = sitio - BASE_APP
        if bytes(app[o:o + 4]) != antes:
            raise SystemExit(f'{sitio:#x} nao e o +532 da tabela do SSB: {bytes(app[o:o + 4]).hex()}')
        app[o + 2] = 0
        app[o + 3] &= 0xF0
    for sitio, antes, depois, _ in ((*RADIO_CONTA_EM, 'a contagem das pastas'),) + RADIO_CONTA:
        o = sitio - BASE_APP
        if bytes(app[o:o + len(antes)]) != antes:
            raise SystemExit(f'{sitio:#x} nao e a contagem do menu do radio: {bytes(app[o:o + len(antes)]).hex()}')
        app[o:o + len(antes)] = depois
    print(f'  menu do radio: as pastas em {S["radio_pastas"]:#x}, a CH MEMORY em {S["radio_memorias"]:#x}, os ajustes '
          f'em {S["radio_ajustes"]:#x} e {S["radio_ajustes_ssb"]:#x}; contagem 2 na entrada, 1/4/5 nos ajustes')


def com_menu(texto, tela, tabela, textos):
    """O .text com a tabela do menu no vetor menu_tabela (v43; desde a v187 no TEMPRA) e o .livre com os textos dos
    grupos no menu_textos (v53), como o montar grava e o conferir espera. Os vetores saem do compilador com 0xFF no
    primeiro byte e zero no resto (o 0xFF os mantem no .rodata): qualquer outra coisa ali e recusada."""
    blocos = {'.text': (ENDERECO_CODIGO, bytearray(texto)), '.livre': (LIVRE, bytearray(tela))}
    for simbolo, vagas, dados in ((TABELA_SIMBOLO, MENU_VAGAS * TAM_ITEM, tabela),
                                  (TEXTOS_SIMBOLO, TEXTOS_VAGAS, textos)):
        base, b = next((v for v in blocos.values() if v[0] <= S[simbolo] < v[0] + len(v[1])), (None, None))
        if b is None:
            raise SystemExit(f'{simbolo} ({S[simbolo]:#x}) nao esta no .text nem no .livre')
        o = S[simbolo] - base
        vazio = b'\xff' + bytes(vagas - 1)
        if bytes(b[o:o + len(vazio)]) != vazio:
            raise SystemExit(f'{simbolo} ({S[simbolo]:#x}) nao e o vetor vazio')
        if len(dados) > vagas:
            raise SystemExit(f'{simbolo}: {len(dados)} bytes, e o vetor so tem {vagas}')
        b[o:o + len(dados)] = dados
    return bytes(blocos['.text'][1]), bytes(blocos['.livre'][1])


def monta_ponteiro():
    """"call menu_abre; r5 = r0" (v53), no lugar de "r0 = 13368; r5 = r6 + r0"."""
    return monta_call(PONTEIRO_EM, S['menu_abre']) + R5_R0


def monta_contagem(itens):
    """Instrucao de 4 bytes que poe a quantidade de itens em r0, no lugar da chamada que a contava."""
    return b'\x40\xe0' + struct.pack('<H', itens)


def main():
    origem, codigo, destino = sys.argv[1], sys.argv[2], sys.argv[3]
    simbolos = sys.argv[4] if len(sys.argv) > 4 else os.path.join(
        os.path.dirname(os.path.abspath(__file__)), '..', 'build', 'simbolos.txt')
    S.update(le_simbolos(simbolos))
    print(f'simbolos lidos de {os.path.normpath(simbolos)}: {len(S)}')

    dados = jlfw.kdh_scramble(open(origem, 'rb').read())
    _, entradas = jlfw.ufw_entries(dados)
    img = next(e for e in entradas if e['type'] == 0)
    flash = dados[img['offset']:img['offset'] + img['size']]
    chave = jlfw.find_chipkey(flash)
    _, base, sub = jlfw.app_dir(flash, chave)
    ent = next(s for s in sub if s['name'] == 'app.bin')
    app = bytearray(jlfw.sfc(flash[base + ent['offset']:base + ent['offset'] + ent['size']],
                             chave, ent['offset']))

    blob = open(codigo, 'rb').read()
    print(f'  .text ligado para {confere_ligacao(codigo, blob):#x} = onde o codigo e gravado: ok')
    tela = secao_ligada(codigo, '.livre', LIVRE, LIVRE_FIM)
    tabela, textos = monta_menu(app, blob, tela)
    blob, tela = com_menu(blob, tela, tabela, textos)
    caminhos = secao_ligada(codigo, '.caminhos', CAMINHOS, CAMINHOS_FIM)
    reserva = secao_ligada(codigo, '.reserva', RESERVA, RESERVA_FIM)
    sons = secao_ligada(codigo, '.sons', SONS, SONS_FIM)
    mortos = [secao_ligada(codigo, f'.mortos{i + 1}', de, ate, True) for i, (de, ate) in enumerate(MORTOS)]
    mortos = mortos_com_radio(app, mortos)     # v174: as tabelas do menu do radio

    # Monta a lista de escritas no app.bin e passa pela trava antes de tocar em qualquer byte.
    escritas = [(GANCHO_EM, 4, 'gancho do filtro na partida'), (SCAN_EM, 4, 'gancho do redesenho no scan')]
    if ESPECTRO_TECLAS:
        escritas.append((ESPECTRO_EM, len(ESPECTRO_ANTES), 'gancho das teclas do espectro'))
        escritas += [(s, 4, f'espectro: {d}') for s, _, _, d in ESPECTRO_CHAMADAS]
        escritas += [(e, 4, f'espectro: {d}') for e, _, _, d in ESPECTRO_FUNCOES]
        escritas += [(s, 4, f'espectro B: {d}') for s, _, _, d in ESPECTRO_B_CHAMADAS]
        escritas += [(e, 4, f'espectro B: {d}') for e, _, _, d in ESPECTRO_B_FUNCOES]
    escritas += [(e, 4, f'radio: {d}') for e, _, _, d in RADIO_B_FUNCOES]
    escritas += [(s, len(a), f'vozes: {d}') for s, a, _, d in VOZES_REMENDOS]
    escritas += [(s, len(a), f'editor de nome: {d}') for s, a, _, d in EDITOR_REMENDOS]
    escritas += [(s, len(a), f'ajustes: {d}') for s, a, _, d in AJUSTES_REMENDOS]
    escritas += [(s, len(a), f'laco do sinal: {d}') for s, a, _, d in SINAL_REMENDOS]
    escritas += [(s, len(a), f'teclas: {d}') for s, a, _, d in TECLAS_REMENDOS + KSUN_REMENDOS]
    escritas += [(TBH_BANDA, 2, 'teclas: a acao 26, a BAND')]
    escritas += [(s, len(a), f'laterais: {d}') for s, a, _, _, d in LATERAIS_REMENDOS]
    escritas += [(s, len(a), f'barramento: {d}') for s, a, _, d in BARRAMENTO_REMENDOS]
    escritas += [(s, len(a), f'serial: {d}') for s, a, _, d in SERIAL_REMENDOS]
    escritas += [(s, len(a), f'bluetooth: {d}') for s, a, _, d in BLE_REMENDOS]
    escritas += [(s, 4, d) for s, _, _, d in PONTEIROS_LIVRE]
    escritas += [(ROGER_DESVIO_EM, 4, 'roger: valores 3 e 4 no caminho do BEEP'),
                 (ROGER_LACO_EM, len(ROGER_LACO_ANTES), 'roger: laco dos tons'),
                 (SCRAMBLE_EM, len(SCRAMBLE_ANTES), 'scramble: frequencia pelo valor')]
    escritas += [(s, 4, f'gancho do cabo ({p})') for s, p in CABO_SITIOS]
    escritas += [(CAMINHOS, len(caminhos), 'codigo novo no lugar dos caminhos das vozes')]
    escritas += [(RESERVA, len(reserva), 'codigo novo na tabela de menu de fabrica, morta')]
    escritas += [(SONS, len(sons), 'codigo novo nas entradas mortas da tabela de caminhos')]
    escritas += [(de, len(b), 'codigo novo nos nomes de item mortos') for (de, _), b in zip(MORTOS, mortos)]
    escritas += [(s, len(a), f'caminhos: {d}') for s, a, _, d in CAMINHOS_REMENDOS]
    escritas += [(TABELA_RAPIDA_SAVE + CAMPO[c], 4, f'menu rapido do SAVE: {c}') for c, _ in RAPIDA_SAVE_CAMPOS]
    escritas += [(t_ + CAMPO[c], 4, f'menu rapido: o nome claro ({s_})') for t_, s_ in RAPIDA_NOMES for c in ('nome', 'nome_cn')]
    escritas += [(s_, 6, 'menu do radio: a tabela das pastas') for s_, _ in RADIO_TABELA_EM]
    escritas += [(s_, 4, 'menu do radio: o + 0 do SSB') for s_, _ in RADIO_SSB_EM]
    escritas += [(RADIO_CONTA_EM[0], 4, 'menu do radio: a contagem das pastas')]
    escritas += [(s_, 2, f'menu do radio: a contagem dos ajustes ({d_})') for s_, _, _, d_ in RADIO_CONTA]
    escritas += [(PONTEIRO_EM, len(PONTEIRO_ANTES), 'ponteiro da tabela de menus, para a faixa livre'),
                 (CONTAGEM_EM, len(CONTAGEM_ANTES), 'quantidade de itens do menu')]
    if SETAS_INVERTIDAS:
        escritas += [(s, 4, 'sentido das setas no menu') for s, _ in SETAS]
    escritas += [(e, 4, f'gancho do realce ({o})') for e, o in REALCE_SITIOS_GANCHO]
    escritas += [(e, 4, f'tela B: {o}') for e, _, _, _, o in TELA_DESVIOS]
    escritas += [(s_, 4, o_) for s_, _, _, _, _, o_ in MENU_DESVIOS]
    escritas += [(s_, 4, o_) for s_, _, o_ in ENVIA_SITIOS]
    escritas += [(s_, 4, o_) for s_, o_ in NOP_SITIOS]
    escritas += [(s_, 4, 'espera da troca de banda do radio') for s_ in ESPERAS_RADIO]
    escritas += [(s_, 4, o_) for s_, _, _, o_ in CHAMADAS_LIVRE + GOTOS_LIVRE]
    escritas += [(s_, len(a_), o_) for s_, a_, _, o_ in CHAMADAS_NO_LUGAR]
    escritas += [(LIVRE, len(tela), 'tela B no lugar dos decodificadores G.729 e MP3')]
    escritas += [(r, 4, f'tipo do {d} no registro dos decodificadores') for r, _, _, d in DECODIFICADORES]
    escritas += [(e, len(v) + 1, f'texto "{v}"') for e, v, _ in TEXTOS]
    confere_trava(escritas)

    # 1. gancho do filtro
    o = GANCHO_EM - BASE_APP
    antes = bytes(app[o:o + 4])
    if antes != monta_call(GANCHO_EM, GANCHO_ERA):
        raise SystemExit(f'{GANCHO_EM:#x} nao e a chamada esperada para {GANCHO_ERA:#x}: {antes.hex()}')
    app[o:o + 4] = monta_call(GANCHO_EM, S['gancho_partida'])
    print(f"  gancho {GANCHO_EM:#x}: chamada para {GANCHO_ERA:#x} -> {S['gancho_partida']:#x}")

    for sitio, papel in CABO_SITIOS:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + 4])
        if antes != monta_call(sitio, CABO_ERA):
            raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {CABO_ERA:#x}: {antes.hex()}')
        app[o:o + 4] = monta_call(sitio, S['gancho_cabo'])
        print(f"  gancho do cabo {sitio:#x} ({papel}): chamada para {CABO_ERA:#x} -> "
              f"{S['gancho_cabo']:#x}")

    o = SCAN_EM - BASE_APP
    antes = bytes(app[o:o + 4])
    if antes != monta_call(SCAN_EM, SCAN_ERA):
        raise SystemExit(f'{SCAN_EM:#x} nao e a chamada esperada para {SCAN_ERA:#x}: {antes.hex()}')
    app[o:o + 4] = monta_call(SCAN_EM, S['gancho_scan'])
    print(f"  gancho do scan {SCAN_EM:#x}: chamada para {SCAN_ERA:#x} -> {S['gancho_scan']:#x} "
          '(pede redesenho a cada canal da varredura)')

    for sitio, era, gancho, oque in CHAMADAS_LIVRE:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + 4])
        if antes != monta_call(sitio, era):
            raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {era:#x}: {antes.hex()}')
        app[o:o + 4] = monta_call(sitio, S[gancho])
        print(f"  {sitio:#x}: {era:#x} -> {gancho} {S[gancho]:#x} ({oque})")
    for sitio, era, gancho, oque in GOTOS_LIVRE:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + 4])
        if antes != monta_goto(sitio, era):
            raise SystemExit(f'{sitio:#x} nao e o goto esperado para {era:#x}: {antes.hex()}')
        app[o:o + 4] = monta_goto(sitio, S[gancho])
        print(f"  {sitio:#x}: goto {era:#x} -> {gancho} {S[gancho]:#x} ({oque})")
    for sitio, era, gancho, oque in CHAMADAS_NO_LUGAR:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + len(era)])
        if antes != era:
            raise SystemExit(f'{sitio:#x} nao e o trecho esperado ({era.hex()}): {antes.hex()}')
        app[o:o + len(era)] = monta_call(sitio, S[gancho]) + NOP[:len(era) - 4]
        print(f"  {sitio:#x}: {era.hex()} -> call {gancho} {S[gancho]:#x} + nop ({oque})")

    if ESPECTRO_TECLAS:
        o = ESPECTRO_EM - BASE_APP
        antes = bytes(app[o:o + len(ESPECTRO_ANTES)])
        if antes != ESPECTRO_ANTES:
            raise SystemExit(f'{ESPECTRO_EM:#x} nao e o "r1 = r0 - 16" das teclas do espectro: {antes.hex()}')
        app[o:o + 4] = monta_call(ESPECTRO_EM, S['gancho_tecla_espectro'])
        print(f"  gancho das teclas do espectro {ESPECTRO_EM:#x} -> {S['gancho_tecla_espectro']:#x} "
              '(setas parado num achado, OK e #)')
        for sitio, era, gancho, oque in ESPECTRO_CHAMADAS + ESPECTRO_B_CHAMADAS:
            o = sitio - BASE_APP
            antes = bytes(app[o:o + 4])
            if antes != monta_call(sitio, era):
                raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {era:#x}: {antes.hex()}')
            app[o:o + 4] = monta_call(sitio, S[gancho])
            print(f'  espectro {sitio:#x}: chamada para {era:#x} -> {gancho} ({oque})')
        for entrada, antes_esperado, nova, oque in ESPECTRO_FUNCOES + ESPECTRO_B_FUNCOES:
            o = entrada - BASE_APP
            if bytes(app[o:o + 4]) != antes_esperado:
                raise SystemExit(f'{entrada:#x} nao comeca como esperado: {bytes(app[o:o + 4]).hex()}')
            app[o:o + 4] = monta_goto(entrada, S[nova])
            print(f'  espectro {entrada:#x}: rotina trocada por {nova} ({oque})')
    for entrada, antes_esperado, nova, oque in RADIO_B_FUNCOES:
        o = entrada - BASE_APP
        if bytes(app[o:o + 4]) != antes_esperado:
            raise SystemExit(f'{entrada:#x} nao comeca como esperado: {bytes(app[o:o + 4]).hex()}')
        app[o:o + 4] = monta_goto(entrada, S[nova])
        print(f'  radio {entrada:#x}: rotina trocada por {nova} ({oque})')

    # 3b2. vozes fora: os tres caminhos que tocam voz viram o "sem voz" de cada um; e (v52) a tecla #
    # do editor de nome
    for rotulo, remendos in (('vozes', VOZES_REMENDOS), ('editor de nome', EDITOR_REMENDOS),
                             ('ajustes', AJUSTES_REMENDOS), ('laco do sinal', SINAL_REMENDOS), ('teclas', TECLAS_REMENDOS + KSUN_REMENDOS),
                             ('laterais', tuple((s, a, d, o) for s, a, d, _, o in LATERAIS_REMENDOS)),
                             ('barramento', BARRAMENTO_REMENDOS), ('serial', SERIAL_REMENDOS),
                             ('bluetooth', BLE_REMENDOS)):
        for sitio, antes, depois, oque in remendos:
            o = sitio - BASE_APP
            if bytes(app[o:o + len(antes)]) != antes:
                raise SystemExit(f'{sitio:#x} nao e o esperado: {bytes(app[o:o + len(antes)]).hex()}')
            app[o:o + len(antes)] = depois
            print(f'  {rotulo} {sitio:#x}: {oque} ({antes.hex()} -> {depois.hex()})')
    o = TBH_BANDA - BASE_APP                               # v210: a acao 26 no tecla_banda
    if bytes(app[o:o + 2]) != TBH_BANDA_ERA:
        raise SystemExit(f'{TBH_BANDA:#x} nao e a entrada esperada: {bytes(app[o:o + 2]).hex()}')
    struct.pack_into('<H', app, o, (S['tecla_banda'] - TBH_TELA) // 2)    # fora do alcance, o pack recusa
    print(f"  teclas {TBH_BANDA:#x}: a acao 26 -> tecla_banda {S['tecla_banda']:#x} (a BAND do BJ-7800)")
    for sitio, era, simbolo, oque in PONTEIROS_LIVRE:      # v65: a tecla 0 do editor
        o = sitio - BASE_APP
        if struct.unpack_from('<I', app, o)[0] != era:
            raise SystemExit(f'{sitio:#x} nao e o ponteiro esperado ({era:#x})')
        struct.pack_into('<I', app, o, S[simbolo])
        print(f'  {sitio:#x}: ponteiro {era:#x} -> {simbolo} {S[simbolo]:#x} ({oque})')

    # 3c. roger BEEP 2 e 3: os valores 3 e 4 entram no caminho do BEEP, e o laco dos tons e nosso
    o = ROGER_DESVIO_EM - BASE_APP
    if bytes(app[o:o + 4]) != ROGER_DESVIO_ANTES:
        raise SystemExit(f'{ROGER_DESVIO_EM:#x} nao e o desvio esperado: {bytes(app[o:o + 4]).hex()}')
    app[o:o + 4] = ROGER_DESVIO_DEPOIS
    o = ROGER_LACO_EM - BASE_APP
    if bytes(app[o:o + len(ROGER_LACO_ANTES)]) != ROGER_LACO_ANTES:
        raise SystemExit(f'{ROGER_LACO_EM:#x} nao e o laco esperado: {bytes(app[o:o + 8]).hex()}')
    app[o:o + 8] = (monta_call(ROGER_LACO_EM, S['gancho_roger_tons'])
                    + monta_goto(ROGER_LACO_EM + 4, ROGER_LACO_FIM))
    print(f"  roger: valores 3 e 4 no caminho do BEEP ({ROGER_DESVIO_EM:#x}) e laco dos tons -> "
          f"gancho_roger_tons ({ROGER_LACO_EM:#x}, depois desvia para {ROGER_LACO_FIM:#x})")

    # 3d. scramble: a frequencia de inversao sai da nossa tabela, pelo valor gravado
    o = SCRAMBLE_EM - BASE_APP
    if bytes(app[o:o + len(SCRAMBLE_ANTES)]) != SCRAMBLE_ANTES:
        raise SystemExit(f'{SCRAMBLE_EM:#x} nao e a escolha da frequencia do scramble: '
                         f'{bytes(app[o:o + len(SCRAMBLE_ANTES)]).hex()}')
    app[o:o + len(SCRAMBLE_ANTES)] = monta_scramble()
    print(f"  scramble: frequencia de inversao pelo valor, de scramble_freqs ({S['scramble_freqs']:#x}), "
          f'em {SCRAMBLE_EM:#x}')

    # 2 e 3. o ponteiro da tabela de menus (a tabela ja foi para o .livre), e a quantidade fixa.
    itens = len(tabela) // TAM_ITEM
    o = PONTEIRO_EM - BASE_APP
    if bytes(app[o:o + len(PONTEIRO_ANTES)]) != PONTEIRO_ANTES:
        raise SystemExit(f'{PONTEIRO_EM:#x} nao e o calculo esperado do endereco da tabela')
    app[o:o + len(PONTEIRO_ANTES)] = monta_ponteiro()
    remenda_radio(app)
    print(f'  tabela de menus em {S[TABELA_SIMBOLO]:#x}, no TEMPRA ({itens} de {MENU_VAGAS} vagas: '
          f'{len(GRUPOS)} grupos, os {ITENS_ORIGINAIS - len(ITENS_FORA)} itens de fabrica que ficam e os '
          f'{sum(isinstance(q, dict) for q in ordem_da_copia())} nossos); '
          f'{PONTEIRO_EM:#x} chama menu_abre {S["menu_abre"]:#x}')
    for g, grupo in enumerate(sorted(GRUPOS)):
        print(f'    {g + 1:2d} {grupo}: ' + ', '.join(f'{g + 1}-{i + 1} {n}'
                                                   for i, n in enumerate(sorted(GRUPOS[grupo]))))

    o = CONTAGEM_EM - BASE_APP
    antes = bytes(app[o:o + len(CONTAGEM_ANTES)])
    if antes != CONTAGEM_ANTES:
        raise SystemExit(f'{CONTAGEM_EM:#x} nao e a chamada esperada da contagem: {antes.hex()}')
    app[o:o + len(CONTAGEM_ANTES)] = monta_contagem(len(GRUPOS))
    print(f'  quantidade de itens {CONTAGEM_EM:#x}: contagem na tabela -> {len(GRUPOS)} fixo (os grupos)')

    # 4. sentido das setas no menu
    if SETAS_INVERTIDAS:
        for sitio, era in SETAS:
            o = sitio - BASE_APP
            antes = bytes(app[o:o + 4])
            if antes != monta_call(sitio, era):
                raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {era:#x}: {antes.hex()}')
            app[o:o + 4] = monta_call(sitio, S[SETA_GANCHO[era]])
        print(f'  setas do menu invertidas em {len(SETAS)} sitios: a de cima passa a subir na lista')

    # 4b. envio e limpeza da tela de dois VFOs: as chamadas passam pelos ganchos da tela B
    for sitio, oque in REALCE_SITIOS_GANCHO:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + 4])
        if antes != monta_call(sitio, REALCE_ERA):
            raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {REALCE_ERA:#x}: '
                             f'{antes.hex()}')
        app[o:o + 4] = monta_call(sitio, S['gancho_envia'])
        print(f"  gancho do realce {sitio:#x} -> {S['gancho_envia']:#x}: {oque}")
    for sitio, oque in LIMPA_SITIOS:
        o = sitio - BASE_APP
        antes = bytes(app[o:o + 4])
        if antes != monta_call(sitio, LIMPA_ERA):
            raise SystemExit(f'{sitio:#x} nao e a chamada esperada para {LIMPA_ERA:#x}: '
                             f'{antes.hex()}')
        app[o:o + 4] = monta_call(sitio, S['gancho_limpa'])
        print(f"  gancho da limpeza {sitio:#x} -> {S['gancho_limpa']:#x}: {oque}")

    # 4b2. a tela B: um goto na entrada de cada uma das treze rotinas, sobre os bytes de fabrica
    for entrada, antes, desvio, _, oque in TELA_DESVIOS:
        o = entrada - BASE_APP
        if bytes(app[o:o + len(antes)]) != antes:
            raise SystemExit(f'{entrada:#x} nao comeca com {antes.hex()}: {bytes(app[o:o + len(antes)]).hex()}')
        app[o:o + 4] = monta_goto(entrada, S[desvio])
        print(f'  tela B {entrada:#x} -> {desvio} ({S[desvio]:#x}): {oque}')
    for sitio, antes, desvio, _, feito, oque in MENU_DESVIOS:
        o = sitio - BASE_APP
        if bytes(app[o:o + len(antes)]) != antes:
            raise SystemExit(f'{sitio:#x} nao e {antes.hex()}: {bytes(app[o:o + len(antes)]).hex()}')
        app[o:o + 4] = monta_goto(sitio, S[desvio])
        print(f'  {sitio:#x} -> {desvio} ({S[desvio]:#x}), que segue para {feito:#x}: {oque}')
    for sitio, gancho, oque in ENVIA_SITIOS:
        o = sitio - BASE_APP
        if bytes(app[o:o + 4]) != monta_call(sitio, ENVIA_ERA):
            raise SystemExit(f'{sitio:#x} nao e a chamada do envia(): {bytes(app[o:o + 4]).hex()}')
        app[o:o + 4] = monta_call(sitio, S[gancho])
        print(f'  {sitio:#x}: envia() -> {gancho} ({oque})')
    for sitio, oque in NOP_SITIOS:
        o = sitio - BASE_APP
        if bytes(app[o:o + 4]) != monta_call(sitio, ENVIA_ERA):
            raise SystemExit(f'{sitio:#x} nao e a chamada do envia(): {bytes(app[o:o + 4]).hex()}')
        app[o:o + 4] = NOP
        print(f'  {sitio:#x}: envia() -> nop ({oque})')
    for sitio in ESPERAS_RADIO:
        o = sitio - BASE_APP
        if bytes(app[o:o + 4]) != ESPERA_ANTES:
            raise SystemExit(f'{sitio:#x} nao e "r0 = 750": {bytes(app[o:o + 4]).hex()}')
        app[o:o + 4] = ESPERA_NOVA
    print(f'  esperas da troca de banda do radio: {len(ESPERAS_RADIO)} de 1,5 s para 0,25 s')

    # 4b3. o tela.o na faixa dos decodificadores G.729 e MP3, e os dois fora do registro. Antes,
    # confere que cada registro e o de fabrica: o tipo e as quatro primeiras rotinas.
    for registro, tipo, entradas, oque in DECODIFICADORES:
        o = registro - BASE_APP
        campos = struct.unpack_from('<5I', app, o)
        if campos != (tipo,) + entradas:
            raise SystemExit(f'{registro:#x} nao e o registro do {oque} de fabrica: '
                             + ' '.join(f'{x:#x}' for x in campos))
        app[o:o + 4] = bytes(4)
        print(f'  tipo do {oque} no registro {registro:#x}: {tipo:#x} -> 0')
    if DECODIFICADORES[0][2][0] != LIVRE:
        raise SystemExit(f'a faixa livre nao comeca na entrada do G.729 ({DECODIFICADORES[0][2][0]:#x})')
    o = LIVRE - BASE_APP
    app[o:o + len(tela)] = tela
    print(f'  tela B: {len(tela)} B em {LIVRE:#x} (cabem {LIVRE_FIM - LIVRE} no lugar do G.729 e do MP3)')

    # 4b4. o .caminhos no lugar dos caminhos das vozes (v138): a faixa tem de ser a de fabrica, os remendos que
    # matam os valores que caem nela tem de estar no lugar, e o "*" do editor sai dela antes
    o = CAMINHOS - BASE_APP
    if hashlib.sha256(bytes(app[o:o + CAMINHOS_FIM - CAMINHOS])).hexdigest() != CAMINHOS_SHA256:
        raise SystemExit(f'{CAMINHOS:#x}..{CAMINHOS_FIM:#x} nao sao os caminhos das vozes de fabrica')
    for sitio, _, novo, oque in VOZES_REMENDOS:
        if sitio in (0x01E40628, 0x01E55ABE) and bytes(app[sitio - BASE_APP:sitio - BASE_APP + len(novo)]) != novo:
            raise SystemExit(f'o remendo das vozes em {sitio:#x} ({oque}) nao esta no lugar')
    for sitio, antes, novo, oque in CAMINHOS_REMENDOS:
        s = sitio - BASE_APP
        alvo = int.from_bytes(novo, 'little') - BASE_APP
        if bytes(app[s:s + len(antes)]) != antes or bytes(app[alvo:alvo + 2]) != b'*\0':
            raise SystemExit(f'{sitio:#x} ({oque}) nao e o de fabrica, ou o alvo novo nao e "*"')
        app[s:s + len(novo)] = novo
        print(f'  caminhos: {sitio:#x} {antes.hex()} -> {novo.hex()} ({oque})')
    o_rapida = TABELA_RAPIDA_SAVE - BASE_APP
    if bytes(app[o_rapida:o_rapida + len(RAPIDA_SAVE_ERA)]) != RAPIDA_SAVE_ERA:
        raise SystemExit(f'{TABELA_RAPIDA_SAVE:#x} nao e o menu rapido do MEMCH de fabrica')
    for campo, simbolo in RAPIDA_SAVE_CAMPOS:
        struct.pack_into('<I', app, o_rapida + CAMPO[campo], S[simbolo])
    for tabela_, simbolo in RAPIDA_NOMES:
        for campo in ('nome', 'nome_cn'):
            struct.pack_into('<I', app, tabela_ + CAMPO[campo] - BASE_APP, S[simbolo])
    app[o:o + len(caminhos)] = caminhos
    app[RESERVA - BASE_APP:RESERVA - BASE_APP + len(reserva)] = reserva
    print(f'  .reserva: {len(reserva)} B em {RESERVA:#x} (cabem {RESERVA_FIM - RESERVA})')
    app[SONS - BASE_APP:SONS - BASE_APP + len(sons)] = sons
    print(f'  .sons: {len(sons)} B em {SONS:#x} (cabem {SONS_FIM - SONS})')
    for i, ((de, ate), b) in enumerate(zip(MORTOS, mortos)):
        app[de - BASE_APP:de - BASE_APP + len(b)] = b
        print(f'  .mortos{i + 1}: {len(b)} B em {de:#x} (cabem {ate - de})')
    print(f'  .caminhos: {len(caminhos)} B em {CAMINHOS:#x} (cabem {CAMINHOS_FIM - CAMINHOS} no lugar dos '
          f'caminhos das vozes)')

    # 5. revisao dos textos em ingles
    for endereco, velho, texto in TEXTOS:
        o = endereco - BASE_APP
        if bytes(app[o:o + len(velho) + 1]) != velho.encode() + b'\0':
            raise SystemExit(f'{endereco:#x} nao contem "{velho}"')
        if len(texto) > len(velho):
            raise SystemExit(f'"{texto}" nao cabe no lugar de "{velho}"')
        app[o:o + len(velho) + 1] = texto.encode() + bytes(len(velho) + 1 - len(texto))
    print(f'  textos revisados: {len(TEXTOS)} cadeias, nenhum byte a mais')

    # 6. codigo novo e CRCs (a tabela ja esta dentro do app.bin)
    dados, tamanho = monta_tempra(blob)
    print(f'codigo novo: {len(blob)} B em {ENDERECO_CODIGO:#x} (ultimo byte {ENDERECO_CODIGO + len(blob) - 1:#x}), '
          f'no arquivo TEMPRA de {tamanho // TEMPRA_SETOR} setores ({tamanho:#x} B, cabecalho em {TEMPRA_CAB:#x}); '
          f'as imagens crescem {tamanho:#x} B')
    jlfw.repack(origem, bytes(app), destino, tempra=(dados, tamanho))
    print(f'gerado: {destino}')


if __name__ == '__main__':
    main()
