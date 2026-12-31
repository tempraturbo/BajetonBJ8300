# O que foi descoberto no BJ-8300

> 🇬🇧 English: [reverse-engineering.md](reverse-engineering.md)

Tudo abaixo saiu do firmware de fábrica **V0.12** e de medições no próprio rádio. Cada endereço
foi conferido no desassemblado (`firmware/scripts/desmonta.sh`) ou provado pelo cabo. Onde a
conclusão veio de experimento, está dito qual.

## 1. O aparelho

| | |
|---|---|
| CPU | JieLi **AC695X**, núcleo **pi32v2** (toolchain JieLi 2.5.3, clang) |
| Tela | 160×128, RGB565, memória de vídeo em **0x10190** (10240 B por banda de 160×32) |
| Canais | 960, registros de 32 bytes |
| Família no CHIRP | Radtel **RT-920** / Bajeton **BJ7800** (mesmo protocolo e formato) |
| Rádio | Beken **BK4819**, de 18 MHz para cima ([seção 22](#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59)) |
| Receptor de HF | um **Si473x** da Silicon Labs: o firmware traz o programa de SSB do Si4735 (15.832 B em `0x01E64D40`, 1979 comandos de 8 B começados por `0x15` ou `0x16`, no formato que o chip recebe) e as bandas LW, MW e SW do RX MODULATION |

Os manuais do BK4819 (datasheet, listas de registradores, manual técnico e notas de aplicação) e o
guia de programação dos Si47xx estão em [`docs/referencias/`](referencias/README.md).

São **duas memórias diferentes**, e confundi-las custa caro:

- **Flash do firmware (1 MB)** — onde o `.anc` é gravado. É ela que limita o tamanho do código. O
  tamanho foi medido no rádio pelo diagnóstico de 01/12, com o identificador JEDEC que o próprio firmware
  lê na partida ([seção 50](#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112)).
- **Chip de dados (1 MB)** — canais, ajustes, logo, fontes e os bancos. O firmware fala com ele por
  `LE_FLASH`/`GRAVA_FLASH`; o PC, pelo cabo.

A RAM do processador (a família BR23 da JieLi) tem 208 KB, segundo o [kagaimiq](https://kagaimiq.github.io/jielie/chips/br23/):
176 KB de RAM0, 16 KB de RAM1 e 16 KB de cache de instruções. Na partida, o firmware copia 53 KB de código e
valores iniciais para o começo dela, põe a pilha em `0xDCD0` e zera as variáveis de `0xDD20` a `0x1EE74`; o que ele
usa vai até `0x1F2E8`, uns 125 KB.

## 2. O arquivo `.anc`

Formato UFW da JieLi com embaralhamento KDH. São 12 entradas:

```
flash.bin  630784 B   flash2.bin 626688 B   flash3.bin 630784 B
flash4.bin 626688 B   flash5.bin 630784 B   flash6.bin 626688 B
ota.bin    285590 B   isd_config.ini 4514 B  blimit.bin 144 B  tail.bin 64 B
info.log, script.ver
```

As seis imagens de flash são variantes para chips diferentes; **todas** têm que ser alteradas, com
CRCs refeitos (`firmware/scripts/jlfw.py`).

- O `app.bin` tem 491.740 bytes e roda em **0x01E00100**. Os últimos 0xD4A8 bytes são copiados para
  a RAM na partida (rodam em 0x0200xxxx).
- Tudo que fica **depois do diretório do app** é lido pelo **SFC**, que decifra por endereço em
  blocos de 32 bytes. Gravar código em claro ali faz o processador executar lixo — foi o primeiro
  erro grave do projeto.
- **Área livre comum às 6 imagens: `0x1E96121..0x1E96DFF` = 3295 bytes.** É o único espaço para
  código novo. Medir com `firmware/scripts/espaco_livre.py`. Desde a v19 é todo do código: desde a v21, 3292
  bytes a partir do primeiro endereço múltiplo de 4, `0x01E96124` (ver "pegadinhas", 7); até a v18 a cópia da tabela de menus ocupava 1512
  deles e o código só ia até 1782.
- **Chamar o firmware por símbolo absoluto, não por ponteiro.** `((void (*)(void))0x01E3ADBC)()`
  compila como "carrega o endereço num registrador (6 bytes) e chama por ele (2)"; declarado com
  `FIRMWARE(ENVIA, 0x01E3ADBC)` (um `.set` no `bancos.c`), sai como `call` relativo de 4 bytes,
  resolvido pelo linker no endereço exato. Foi o que abriu espaço para o gancho da limpeza (v17), e a
  verificação `4g` do `conferir.py` recalcula o destino de cada `call`/`goto` gerado.
- **A tabela de menus nova fica no lugar da original (v19).** A original (`0x01E62F98`, 53 itens)
  vem seguida do item zerado que a encerra: 53 + 1 = 54 vagas, exatamente os 54 itens da tabela
  nova. Provado antes de mudar que mais nada lê a original: o único acesso é o cálculo do ponteiro
  em `0x01E4CBB2` (a única carga de 13368 no firmware); nenhum ponteiro de dados nem constante de
  32 bits cai dentro dela; os outros dois chamadores da contagem (`FUN_01E4A81A`, em `0x01E4B3FE` e
  `0x01E4C3C4`) apontam a estrutura do menu para **outras** tabelas antes de contar; e as três
  constantes com valor na faixa dos deslocamentos (13720, 13912, 14357) são conta e registradores do
  chip de rádio. O ponteiro fica como era (o `conferir.py` confere), e a v19 saiu com código e
  tabela byte a byte iguais aos da v18, só a tabela em outro lugar.

## 3. Mapa do chip de dados (1 MB)

Levantado pelo cabo em 2026-10-24 com `tools/cabo/mapa_memoria.ps1`, que acha o tamanho real
procurando onde o conteúdo começa a espelhar o endereço 0:

| Faixa | Conteúdo |
|---|---|
| `0x00000–0x09FFF` | 960 canais de 32 B (até `0x077FF`); em `0x8000` o log dos VFOs de A e B, e em `0x9000` o log dos ajustes ([seção 26](#26-os-ajustes-que-se-perdiam-a-noise-gate-e-a-gravação-no-ok-v100-e-v101)) |
| `0x0A000–0x0FFFF` | ajustes; em `0xC010`, `0xC110` e `0xC210` os nomes das memórias do rádio de FM, AM e SSB ([seção 44](#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)); `0x0F000–0x0F24F` é calibração de fábrica (potência de TX em `0xF000–0xF0BF`, [seção 20](#20-a-potência-de-tx); ganho do microfone em `0xF210`, [seção 19](#19-o-ganho-do-microfone-e-o-mic-gain-v49); squelch, subtom e cristal, [seção 22](#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59)) |
| `0x10000–0x1AFFF` | **imagem de abertura**: 160×138 em RGB565 little-endian, 44160 B |
| `0x20000–0x99FFF` | fontes e textos em chinês (~480 KB) |
| `0xC0000–0xC0FFF` | 64 registros de 60 B que o firmware usa |
| **`0xC1000–0xD1FFF`** | **os bancos** (cabeçalho + 16 setores de 4 KB) |
| **`0xD2000–0xD2FFF`** | **o registro do WATCH** (v43; o cabo o grava desde a v46; [seção 18](#18-a-dupla-escuta-e-o-triple-v42-a-v51)) |
| **`0xD3000–0xD3FFF`** | **os VFOs da C** (v49: o da C e o do B guardado; [seção 18](#18-a-dupla-escuta-e-o-triple-v42-a-v51)) |
| **`0xD4000–0xD4FFF`** | **a mensagem do Morse**, a velocidade e o tom (v65; [seção 24](#24-morse-e-aprs-v65)) |
| **`0xD5000–0xD5FFF`** | **o APRS**: indicativo, SSID, destinatário, mensagem e caminho (v65) |
| **`0xD6000–0xD7FFF`** | **o histórico do APRS RX**: até 62 pacotes, em anel, um cabeçalho por setor (v70; o `0xD7000` desde a v74; o anel desde a v75) |
| **`0xD8000–0xD9FFF`** | **o histórico do Morse**: o mesmo anel ([seção 36](#36-a-tela-messages-do-morse-v144-a-v148)) |
| **`0xDA000–0xDAFFF`** | **o ROGER CUSTOM**: as notas que o Tempra Link grava (v164; [seção 39](#39-o-retrato-da-tela-a-tela-apagada-o-roger-custom-e-as-rotinas-mortas-do-menu-v162-a-v165)) |
| **`0xDB000–0xDBFFF`** | **a cópia do setor dos nomes do rádio** ao trocar um nome (v174; [seção 44](#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)) |
| **`0xDC000–0xDCFFF`** | **os ajustes novos** (v190): a pasta SQL e os tempos da busca, o registro `XTR1` ([seção 54](#54-os-medidores-a-pasta-sql-e-os-tempos-da-busca-v190)) |
| `0xFA000` | 4 KB de uso do firmware |
| **`0xDD000–0xDEFFF`** | **o ROGER CUSTOM 2 e 3**: as notas, um setor cada (v192; [seção 56](#56-o-roger-com-três-melodias-e-três-sons-e-o-bipe-da-parada-da-busca-v192)) |
| **`0xDF000–0xF0FFF`** | **o ROGER SOUND 1 a 3**: os sons, 6 setores cada (`0xDF000`, `0xE5000`, `0xEB000`; v192) |
| **`0xF1000–0xF1FFF`** | **a memória da BAND**: o VFO de cada uma das sete faixas, para o A, o B e a C (v210; [seção 72](#72-o-manipulador-de-morse-o-bj-7800-e-a-conversa-pelo-bluetooth-v210)) |
| livre | `0x1B000–0x1FFFF`, `0x9A000–0xBFFFF`, `0xF2000–0xF9FFF`, `0xFB000–0xFFFFF` ≈ **224 KB** |

O firmware **não** mora nesse chip: nenhuma amostra bate com as imagens do `.anc`, nem cruas nem
decifradas. Ou seja, sobra espaço de **dados** à vontade, mas espaço de **código** continua sendo
os 3295 bytes da imagem.

## 4. Protocolo do cabo

57600 8N1. Igual ao driver `radtel_rt900.py` do CHIRP:

| Passo | Bytes |
|---|---|
| Entrar | `PROGRAMBT11U` → ACK `0x06` |
| Identificar | `F` → 8 B (`01 36 01 80 04 00 05 20`) + 8 B (`02 00 02 60 01 03 30 04`) |
| Cifra | `SEND \x01\x01` + 18 zeros → ACK |
| Ler | `R` + endereço **16 bits BE** + tamanho → eco de 4 B + dados |
| Gravar | `W` + endereço + tamanho + **64 B** → ACK |
| Sair | `E` → ACK `0x06` |

Abaixo de `0xF000` os dados trafegam **cifrados** (XOR com a chave `CO 7`, pulando 0x00, 0xFF,
espaço na chave e os bytes iguais à chave ou ao inverso dela). O comando novo entrega **cru**.

**Como o tratador funciona** (base `r13 = 0x14680`, carregada em `0x01E4B422`):

- pacote em **`0x16671`** (letra, endereço alto, endereço baixo, tamanho), dados e resposta a
  partir de **`0x16675`**; comprimento recebido em **`h[0x1666C]`**;
- `'R'` dispara com **4 bytes** no buffer (`0x01E4BB52`), `'W'` com **68** (`0x01E4C0E8`);
- os dois chamam **a mesma rotina `0x01E43970`** — 0 para ler, 1 para gravar;
- depois de responder, o contador é zerado (`0x01E4BB7C`, e `0x01E416C4` no caminho do `'W'`).

Três armadilhas que custaram tempo:

- **Não existe pacote de 5 bytes.** O quinto byte chega depois do disparo, fica pendente e engole o
  comando seguinte — inclusive o magic. O rádio só volta desligando.
- **Nada pode ser enviado antes do magic.** A comparação é desde o início do buffer, e o magic
  termina em `U`, que é comando do modo UPDATE: insistir fora de sincronia faz o rádio entrar em
  UPDATE sozinho.
- **Uma sessão só por operação.** O `E` responde com um ACK (`0x01E4C0D0` → `0x01E416C4`) e só
  põe a sessão no estado 3; ela fecha numa volta do laço em que nenhum byte chegue
  (`0x01E4BA96`). Um `PROGRAM…` mandado logo depois do `E` cai no estado 3 e é descartado — e o
  CHIRP, que não lê o ACK do `E`, toma esse byte que sobrou como a resposta. Era o "Radio
  returned unknown identification string" do driver até a v22, que abria uma segunda sessão
  para os bancos.

### Comando estendido (deste firmware)

Cabe nos mesmos 4 bytes: **bit 7 do tamanho ligado** = endereço de 24 bits, com os outros 7 bits
valendo o terceiro byte; o bloco é sempre de 64 B. Bit 7 em zero = comportamento de fábrica, byte a
byte — o CHIRP não vê diferença. Alcance: 8 MB.

Gravação estendida só em `0xC1000..0xDAFFF` (até a v45, `0xD1FFF`; a v46 incluiu o registro do
WATCH, a v49 os VFOs da C, a v110 o Morse e o APRS e a v164 os históricos e o ROGER CUSTOM), apagando o setor quando o bloco começa nele. Qualquer outro endereço é ignorado sem escrever
nada (provado com `tools/cabo/teste_cabo_grava.ps1`), e o ACK sai do mesmo jeito.

**O bloco de ajustes `0x9000` vem da RAM.** O tratador do cabo trata o `0x9000` à parte
(`0x01E439B4`): monta os 64 B da RAM (`0x01E43A94`: bytes 0..31 de `0x14B6C`, 32..63 de `0x14BCC`) e,
na gravação, devolve para lá (`0x01E43A32`). No chip, os ajustes são um log de registros de 96 B
(`0x9010 + n × 0x60`, gravado por `0x01E3AB36`). O NOISE REDUCTION (`b[0x14BDE]`, get `0x01E3D0E0`)
cai em `0x9032`; o driver de base o lia em `0x9031`. Os outros 30 itens do menu do bloco batem.
O `0x8000` é parecido: o cabo recarrega os VFOs de A e B do log (`0x01E3A5E8`) e manda `0x14E42`.

**A segunda metade do `0x9000` copiava 39 B (até a v110).** As duas cópias usam o tamanho da gravação e da
partida: a leitura põe 39 B de `0x14BCC` no buffer (`0x14E02` + 32), e a gravação devolve 39 B do buffer para
`0x14BCC` (o `memcpy` em `0x01E43A4A`, com `r2 = 39` em `0x01E43A48`). O cabo só manda 64 B, então os 7 a mais
da gravação vêm de depois do buffer, `0x14E42`: o VFO A, que o `W` do `0x8000`, gravado pelo CHIRP logo antes,
deixa ali. Ou seja, todo upload punha os 7 primeiros bytes do VFO A (a frequência em BCD) no `0x9040..0x9046`,
e o rádio os gravava. Desde a v111 o `r2` é 32 (`AJUSTES_REMENDOS`, `montar.py`): só o que chega vai para os
ajustes. A leitura continua copiando 39 B para o buffer, o que só suja a cópia do VFO A que o `R` do `0x8000`
recarrega antes de mandar.

**Leitura de memória (v31 a v110, diagnóstico).** No `R` estendido, endereço com o bit 22 ligado
(`0x400000` em diante, que o chip de 1 MB não tem) devolvia 64 B da memória do processador em
`0x01E00000 + (endereço − 0x400000)`: o que o firmware enxerga da flash interna (e da RAM em
`0x02000000`). A cópia é o `memcpy` da ROM do chip (`0x021127A8`, 191 chamadores no app, destino
em r0, origem em r1, tamanho em r2). Só leitura. Foi ela que mostrou o caso das vozes
([seção 15](#15-vozes-fora)). Saiu na v111, para abrir espaço.

## 5. Rotinas do firmware usadas

| Endereço | O que é |
|---|---|
| `0x01E19DCC` | `sprintf` (no máximo dois valores, como os itens de fábrica usam) |
| `0x01E390AC` | `LE_FLASH(endereço 24 bits, destino, tamanho)` — chip de dados |
| `0x01E3A126` | `APAGA_SETOR(endereço)` — 4 KB |
| `0x01E3A25A` | `GRAVA_FLASH(endereço, origem, tamanho)` — fatia em páginas de 256 B |
| `0x01E38C3A` | `VALIDA_FREQ(freq)` — 1 se cai numa faixa permitida |
| `0x01E3A700` | `REVALIDA()` — pula para o próximo canal válido |
| `0x01E3AD34` | **`janela(x0, x1, y0, y1, limpar, cor)`** — define a área de desenho e, com `limpar != 0`, enche com `cor` (RGB565) |
| `0x01E43970` | dados do cabo: 0 lê, 1 grava |
| `0x01E489E0` | motor de menus |
| `0x01E458E4` | avança o canal (usada pelo scan) |
| `0x01E3951C` | fim do carregamento de configuração e canais (onde o filtro entra) |
| `0x01E4AE44` | espectro: próximo ponto da varredura (ou recomeça a janela) |
| `0x01E39E22` | saída de áudio do chip de rádio (registradores `0x47`/`0x48`): 1 abre, 0 fecha |
| `0x01E39E2C` | pedido ao amplificador, por origem (seis flags em `0x129D2`): ímpar pede, par solta; o espectro usa 5 e 6 |
| `0x01E39CFC` | o outro pino do áudio (flag em `0x129D1`): 1 liga, 0 desliga |
| `0x01E38B4C` | bipe de tecla: enfileira o tom `134 + r0` (o código que cada tecla passa só escolhe o tom) |
| `0x01E44604` | fim da transmissão: toca o roger e volta para a recepção |
| `0x01E43B4E` | frequências dos dois geradores de tom (registradores `0x71`/`0x72`, Hz × 10,32444) |
| `0x01E43AFE` | liga (1) / desliga (0) o modo de tom do chip |
| `0x01E408E2` | aplica o scramble: bit 1 do registrador `0x31` e a frequência de inversão no `0x71` (seção 13) |
| `0x01E36286` | espera ocupada em **unidades de 2 ms**: o temporizador interrompe a cada 48000 ciclos de 24 MHz = 2 ms (`0x01E3E44C`) e soma 2 ao contador `[0x14810]` (`0x01E51356`), que anda 1 por ms; a espera vai até ele andar `2n` |

### Memória usada

| Endereço | O que é |
|---|---|
| `0x00010190` | **memória de vídeo** (não é buffer de setor — ver "pegadinhas") |
| `0x000129B0` | buffer de texto que vai para a tela |
| `0x00014BFC` | valor do item de menu em edição |
| `0x00014B6C` | espelho do bloco de ajustes `0x9000`; **`0x14B84` = `tx_ab`** (VFO ativo) |
| `0x00015D8B` | mapa de bits "canal existe" (120 B) |
| `0x00015D12` | mapa de bits "canal entra na busca" (120 B) |
| `0x00015D10`, `0x00015E06`, `0x00015E08` | máscaras por zona |
| `0x00015E3C` | canal atual |
| `0x00015367`, `0x0001536F` | flags de "redesenhar" |
| `0x00016671` / `0x0001666C` | pacote do cabo / comprimento recebido |
| `0x00014B83` | roger: 0 OFF, 1 BEEP, 2 TONE1200; 3 = BEEP 2 (v22) |
| `0x00014BDF` | MIC GAIN: 0 HIGH, 1 MID, 2 LOW (v49; o `0x9033` dos ajustes, seção 19) |
| `0x0000706C` | ganho do microfone posto no registrador `0x7D` a cada TX (cópia do `0xF210`; desde a v49, do MIC GAIN) |
| `0x00014BE1` / `0x00014BE2` | COMPRESSOR (0 OFF, 1 a 3 = 1,33:1, 2:1 e 4:1) e MIC AGC (0 ON, 1 OFF): o `0x9035` e o `0x9036` dos ajustes (v59, seção 22) |
| `0x00014BDD` / `0x00014BE0` | NOISE GATE (`0xE8` + 0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; v80) e EXPANDER (`0xC0` + 0 OFF a 3 HIGH); sem a marca, DEFAULT e OFF: o `0x9031` e o `0x9034` dos ajustes (v79, seção 25) |
| `0x00014BE3` | CRYSTAL FINE, 16 bits com sinal, em 10 Hz a 435,5 MHz: o `0x9037` dos ajustes (v59, seção 22) |
| `0x00007076`..`0x00007079` | a correção do cristal da calibração (cópia de `0xF21A`; desde a v59, com o CRYSTAL FINE somado; seção 22) |
| `0x00014B7F` | TX-A/B (`0x9013` dos ajustes): 0 OFF, 1 A, 2 B; desde a v50, 3 = C (seção 18) |
| `0x00015384` | marca da troca de lado do PTT: 1 = trocou (destroca no fim da TX); desde a v51, bit 7 = TX na terceira, bit 6 = ela já está no lado B, bit 5 = a troca para o B foi do TX-A/B/C, bits 0..3 = a potência do B |
| `0x00015E2C` / `0x000129A4` | scramble do canal ou VFO atual / o da sintonia: 0 OFF, 1 3400 Hz, 2 2900 Hz, 3–8 = 2700, 2800, 3000…3300 Hz (v25) |
| `0x01E68B18` | frequências de inversão de fábrica (u16, Hz × 10,32444): 35103 = 3400 Hz e 36135 = 3500 Hz; desde a v25 ninguém a lê (seção 13) |
| `0x0001533D` | modo da tela (20 = espectro) |
| `0x00014654` | estado da varredura do espectro: 0 sintoniza, 1 mede, 2 parado num achado |
| `0x00014648` / `0x0001464C` | nível medido / limite que faz parar, os dois em altura do gráfico (0..64) |
| `0x000148DC`..`0x000148EC` | espectro: frequência sintonizada, a do pico, centro, fim e início da janela (u32) |
| `0x0001551B` | alturas do gráfico do espectro, 160 colunas de 0..64 (83584 + 3739) |
| `0x00006EC0` | configuração do espectro: `+4` pontos (160 >> n), `+8` índice do passo, `+0x14` modulação (0 FM, 1 AM, 2 USB; a tecla 23 alterna FM e AM), `+0x15` limite, `+0x19`/`+0x1D` mínimo e máximo dele |

## 6. Motor de menus

A tabela do menu principal fica em **`0x01E62F98`**, com **53 itens de 28 bytes**:

```
flags(1) | máximo(u16) | get(4) | set(4) | nome_en(4) | nome_cn(4) | exibe|opções(4) | opções_cn(4) | id(1)
```

- `flags` 0x80 = item numérico com função de exibição própria; 0x07 = abre o editor de texto.
- O byte `id` **não** é o número mostrado na tela (os valores se repetem e vários são 0).
- O ponteiro da tabela é montado em `0x01E4CBB2` e a contagem vem de `FUN_01E4A81A`, fixada em
  `0x01E4CBE8`. Até a v42 a tabela nova era gravada por cima da original (que tem 54 vagas,
  contando o item zerado). Desde a v43 ela fica na faixa livre, no vetor `menu_tabela` de 64 vagas
  do `tela.c`, porque o WATCH, o CH-C e o MDF-C não cabiam mais. O cálculo do ponteiro em
  `0x01E4CBB2` ("r0 = 13368; r5 = r6 + r0") vira "r5 = menu_tabela" (`c5 ff` + 32 bits), nos mesmos
  6 bytes. O r0 que sobrava não é lido (a chamada seguinte, `0x01E3AC52`, o escreve antes de ler),
  e o r6 é sobrescrito em `0x01E4CBC0`. O resto do firmware acha a tabela pelo ponteiro que esse
  trecho guarda em `[0x14BF4]` (`0x01E4CBC4`), e a original fica intacta. A contagem é uma
  constante: 55 desde a v43. Desde a v53 o vetor tem 80 vagas e traz os grupos antes dos itens, o
  trecho virou "call menu_abre; r5 = r0" e a contagem é a dos grupos, 13
  ([seção 21](#21-o-menu-em-pastas-v53-a-v57)).
- Um item novo entra no lugar dos de zona (o WATCH, o CH-C e os do BANK) ou logo depois de um de
  fábrica (o MDF-C, depois do MDF-B: `ITENS_DEPOIS` do `montar.py`), e copia o resto do item que
  serve de molde.
- **O motor não tem submenu.** O nibble baixo das `flags` escolhe entre 7 tipos de tela (0 =
  lista/valor, 2 = CTCSS, 3 = frequência, 4 = MEMCH/DELCH, 7 = editor de texto, 8 = VERSION, 10 =
  DCS) e nenhum abre uma lista dentro de outra. Dois níveis (BANK → banco → renomear/canais) seriam
  possíveis trocando a tabela corrente de dentro do nosso próprio handler, como `FUN_01E4B3A0(id)`
  faz nos menus rápidos. Foi o que a v53 fez para os grupos ([seção 21](#21-o-menu-em-pastas-v53-a-v57)).

## 7. Como o filtro dos bancos funciona

O rádio decide quais canais existem lendo dois mapas de bits na RAM, montados na partida varrendo a
memória de canais. **`FUN_01E39FCE` é o único leitor deles.** O filtro reescreve esses mapas com a
interseção entre "o que existe" e a união dos bancos ligados — por isso navegação, busca e
revalidação passam a respeitar os bancos **sem alterar nenhuma função do firmware**.

Para desfazer, os mapas são remontados do zero com o mesmo critério da partida (4 bytes por canal,
BCD, `VALIDA_FREQ`), em vez de guardar cópia: assim não existe estado nosso em RAM e canal gravado
ou apagado pelo MEMCH/DELCH entra na conta na hora.

Depois de o filtro mudar pelo menu (o BANK e o CHANNEL dos BANKS; o BANK CH até a v52), **os dois lados** vão para um canal que
vale (v38), como o DELCH de fábrica faz depois de apagar um canal (`0x01E3C5D6..0x01E3C6C4`): em
canal cheio, o canal de cada lado (`h[0x15E0C]`, `h[0x15E10]`) que saiu do mapa pula para o
próximo que vale (`0x01E3C4C0`), e `0x01E3A812` recarrega os dois lados, revalidando cada um.
Até a v37 só o `REVALIDA()` rodava, e ele olha só o lado em evidência. Na partida continua só ele,
porque a partida já recarregou os dois lados (`0x01E56A9E`) antes do gancho, e uma segunda recarga
pediria redesenho por cima do logo. No modo por zona, que o driver do CHIRP desliga em todo
upload, também fica só o `REVALIDA()`.

### Formato gravado

```
0xC1000  cabeçalho: "BNK3" | ativos(u16) | escolhido(u8) | reservado | soma(u16)
0xC2000 + n*0x1000  banco n: "BCO1" | nome(12) | mapa(120 B = 960 bits) | soma(u16)
```

`soma_de`: começa em `0x1234` e faz `soma = (soma << 1) + byte`. **Atenção:** registro que termina
em 16 bytes zerados sempre dá soma 0 — ou seja, nos bancos quem protege de verdade é a marca.

## 8. Codificação de instrução útil

`rX = imm8` em **2 bytes** (achada comparando casos conhecidos, conferida contra o `llvm-objdump`):

```
byte1 & 0xE0 == 0x20   e   byte0 & 0xC0 == 0x40
imm = (byte1 & 0x1F) | ((byte0 >> 3) & 7) << 5        reg = byte0 & 7
```

É o que permite trocar uma cor de preenchimento **sem crescer o código** — e é por isso que cores
de realce ficam limitadas a 0..255, que em RGB565 são só verdes e azuis escuros (o vermelho mora
nos bits altos).

## 9. Pegadinhas que custaram caro

1. **`0x10190` é a memória de vídeo**, não um buffer de setor. O firmware só a empresta ao regravar
   canal, aceitando sujar a tela. Guardar a tabela dos bancos ali fazia a interface pintar por cima
   dela.
2. **O logo fica em `0x10000`** — e a primeira versão dos bancos gravava exatamente ali. Apagar
   dois setores comeu as primeiras linhas da imagem: era a "faixa branca" no logo. Daí a trava
   `setor_livre`, que só grava em setor apagado ou que já seja nosso.
3. **Espelhamento**: em chip de 64/128/256 KB, `0xC1000` cairia em `0x1000`, em cima de canal. O
   dump provou que não acontece neste rádio (1 MB, sem marca `BNK3` nos 64 KB baixos).
4. **Medir tamanho de código**: somar `.text` + `.rodata` + `.rodata.str1.1` do `.o`; **não**
   incluir `.rela.text`.
5. **Trocar uma constante no meio do código exige olhar o registrador.** Um diagnóstico que trocou
   23 "cargas de cor" de uma vez derrubou o rádio em bootloop: em uma delas o mesmo registrador
   zerava um buffer de 15 bytes antes de virar cor, e em outras duas ele vira o `x0` da chamada
   seguinte. Regra: só mexer quando a carga está colada no uso e o registrador não serve para mais
   nada até a chamada.
6. **`janela()` não confere sinal**: ela faz `(x1-x0) * (y1-y0) * 2` e sai escrevendo. Altura ou
   largura negativa vira um tamanho enorme e corrompe memória.
7. **O código tem de ser gravado onde o linker o ligou** (v20, bootloop). O linker alinha a seção
   `.text` pelo maior alinhamento que encontra dentro dela: a v20 trouxe tabelas de ponteiros
   (alinhamento 4) e o `.text` saiu ligado para `0x01E96124`, enquanto o montador gravava num
   endereço fixo, `0x01E96122`. Todo o código ficou 2 bytes fora do lugar, e o primeiro gancho a
   rodar (o da partida, logo depois do logo) pulava para o meio de uma instrução: reset em menos de
   1 s, em laço. Nenhuma conferência pegou porque todas usavam o mesmo endereço fixo dos dois
   lados. Desde a v21 o código começa no primeiro múltiplo de 4, o `montar.py` lê o endereço do
   `.text` no ELF e recusa montar se não bater, e o `conferir.py` confere de ponta a ponta
   (`2c` e `2d`: cada desvio do firmware para o código novo, com os bytes que estão de fato no
   destino, decifrados, nas 6 imagens).
8. **Crescer a imagem derruba o rádio** (v28, bootloop). As 6 imagens cresceram 8 KB para dentro
   da faixa sem partição depois delas, onde o desmontado provava que nada do firmware grava
   ([seção 14](#14-flash-interna-partições-e-quem-grava)). O gravador terminou com sucesso, e o
   rádio ficou em reset contínuo logo depois do logo. Desde então a `2f` exige o tamanho de fábrica e o
   uboot e a tabela de partições idênticos. A causa só saiu em 01/12, com o carregador decompilado
   ([seção 50](#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112)): ele regrava só os
   arquivos que mudaram e o último setor da imagem, e o código novo, que tinha deixado de estar no último
   setor, nunca foi gravado. A PRCT, que era a suspeita, é só a proteção de escrita.
9. **A atualização pula arquivo de recurso cujo CRC não mudou** (v30). Dado novo dentro de um
   arquivo do diretório `tone`, com o CRC velho na entrada, não chega ao rádio: ele fica com o
   conteúdo antigo. O `repack` refaz os CRCs do diretório (`refaz_crcs_tone`, v32).
10. **Três entradas do UFW são cifradas pela posição no arquivo** (`isd_config.ini`, `script.ver`,
    `blimit.bin`: o CRC só bate decifrando com o deslocamento delas). Mudar o tamanho de uma
    entrada anterior as move, e elas têm de ser cifradas de novo.
11. **O carregador também pula a imagem inteira cujos CRCs de dentro não mudam** (v46). A v46 só
    mudava o código do fim da imagem, fora de todo CRC, e o rádio com a v45 parou nos 5% e voltou
    nela, como a v34 gravada por cima da própria v34. Desde a v47 o `carimbo_fim` (o CRC16 do
    código do fim) mora dentro do `app.bin`, e o `conferir.py` o confere (`2i`).

## 10. Prova de que não brica

A inicialização do app lê as teclas (`0x01E56C70/C7E/C8C`) **antes** de carregar configuração e
canais; com PTT2 + atalho ela desenha `UPDATE` e fica esperando gravação. O script de montagem tem
uma trava (`PROTEGIDAS`) que **recusa** qualquer escrita nessas rotinas e nas do modo UPDATE, e a
conferência final refaz essa checagem byte a byte.

Desde a v29, a conferência `2f` exige ainda, nas 6 imagens: o tamanho de fábrica, o uboot e a
tabela de partições idênticos e os últimos 32 bytes apagados (o marcador `BOOT_START_FIRST` do
uboot). Os remendos das vozes (seção 15) ficam fora do caminho do UPDATE: a tela dele é desenhada a
partir da leitura das teclas (`0x01E56C9A`), que segue para `0x01E55AF4`.

## 11. Espectro

O SPECTRUM é o modo de tela 20 (`b[0x1533D]`). A cada volta do laço principal, depois de tratar a
tecla, `0x01E4D5A0` chama a máquina de estados da varredura, `0x01E4AEAC(255)`, e desenha um dos 5
pedaços do gráfico de 160×64 (32 colunas por volta, a partir das alturas em `0x1551B`).

O laço principal (`0x01E4DEA8`) é um temporizador de software de 10 ms, registrado em `0x01E56D20`.
De fábrica cada ponto custa duas voltas (uma sintoniza, a seguinte mede): com o desenho, ~31 ms por
ponto, e os 5 s que o dono cronometrou para 160 pontos.

**Varredura** (estado em `b[0x14654]`):

- **0, sintoniza:** grava a frequência do ponto (`[0x148DC]`) nos registradores `0x38`/`0x39` do
  chip de rádio, alterna o `0x30` e vai para 1.
- **1, mede:** `0x01E4ACFC` lê o RSSI (registrador `0x67`, 9 bits) e devolve 1 quando a medida está
  pronta (leitura diferente de 0); as 10 frequências da lista de ruídos internos (`0x6EE1`) valem
  1. Guarda a leitura crua em `h[0x1463C]` e na lista `0x15944` (u16 × 160, pelo índice do ponto) e
  a altura correspondente em `h[0x14648]`. `0x01E4AD7C` registra o ponto: maior e menor leitura da
  passada (`h[0x14644]`/`h[0x14640]`), onde está a maior (`[0x148E0]`) e a altura nas colunas do
  ponto (160 / pontos colunas por ponto). Se o nível (`h[0x14648]`) chega ao limite
  (`h[0x1464C]`), **para**: abre o áudio (`0x01E39E22(1)`, `0x01E39E2C(5)`, `0x01E39CFC(1)`), mostra
  a frequência e vai para 2. Senão, próximo ponto (`0x01E4AE44`) e volta a 0.
- **2, parado num achado:** continua medindo o mesmo ponto. Quando o nível cai abaixo do limite,
  faz a **retomada** (`0x01E4AEFC`): estado 0, fecha o áudio (`0x01E39E22(0)`, `0x01E39E2C(6)`,
  `0x01E39CFC(0)`) e passa ao próximo ponto.

**Janela** (`0x01E4AA3C(centro)`): passo da tabela `0x01E5EBC0` pelo índice `[0x6EC8]` (rotina
`0x01E4A99C`) — 625, 833, 1250, 2000, 2500 (6,25 / 8,33 / 12,5 / 20 / 25 kHz); 160 >> `[0x6EC4]`
pontos (rotina `0x01E4A9C2`: 160, 80, 40, 20); largura = pontos × passo. Grava início
`[0x148EC]`, fim `[0x148E8]`, centro `[0x148E4]` e o passo entre pontos `h[0x14650]`. O limite
(`[0x6ED5]`, entre `[0x6ED9]` e `[0x6EDD]`) vira altura de gráfico (0..64) em `0x01E4A9F2`.

Os rótulos de pontos e passo são desenhados por `0x01E4ABDC(pontos, passo)`, com as tabelas de
ponteiros `0x01E601E0` ("x160 ", " x80 ", " x40 ", " x20 ", formato `"%s "`) e `0x01E6044C`
("6.25k" … "25.0k"); o filtro de cada passo vem de `0x01E60460` (2, 1, 1, 0, 0), e logo depois dela
já há texto — nenhuma das três cresce no lugar. A configuração inteira (73 bytes em `0x6EC0`) é
**gravada** ao sair do espectro (`0x01E3FE38`) e **lida** na partida (`0x01E55E8A`), conferida só
pela soma.

O texto em dBm (`0x01E4ADFE`) é desenhado na volta ao começo da janela (o pico da passada, junto
com a frequência dele) e quando a varredura para num sinal — não a cada ponto.

**Teclas** (o código vem de `b[sp+13]`, lido em `0x01E4B946`; o tratador do espectro é
`0x01E4BFBE`, com `tbh` para os códigos 16..24):

| Código | O que faz no espectro |
|---|---|
| 16 | dígito da frequência; com 6 dígitos, recentra a janela (`0x01E4AA3C`) |
| 17 (OK) | passo seguinte (índice + 1 mod 5) e o filtro correspondente (registrador `0x43`, `0x01E4A980`); desde a v20, pela nossa ordem com o 10 kHz |
| 18 | apaga um dígito; sem dígito, chama `0x01E3FEE4` |
| 19 | **seta de cima**: limite + 2, até o máximo |
| 21 | **seta de baixo**: limite − 2, até o mínimo |
| 23 | alterna FM e AM (`[0x6ED4]`, registradores `0x31`/`0x42`/`0x2A`/`0x2B`) |
| 24 (#) | quantidade de pontos seguinte (`[0x6EC4]` + 1 mod 4); desde a v20, com 640 e 320 |
| 20, 22 | a seta segurada (a de cima e a de baixo): até a v174 nada, só o bipe; desde a v175, a seta, sem o bipe |

19 e 21 são as setas também no modo principal: lá elas levam ao `AVANCA` (19) e ao `RETROCEDE`
(21) do menu. Toda saída do tratador passa pelo bipe `0x01E38B4C` com 0 (teclas sem função), 1
(seta de cima) ou 2 (seta de baixo) — menos 17 e 24, que voltam direto para `0x01E4D5A0` e não
bipam.

**A seta continua a varredura (v19).** De fábrica, parado num achado, a seta só mexe no limite: o
jeito de seguir era subir o limite até passar do sinal. O gancho entra no lugar do `r1 = r0 − 16`
com que o tratador escolhe o caso do `tbh` (`0x01E4BFBE`, 4 bytes, alcançado só pelo caso 20 do
`tbh` dos modos): devolve a tecla em r0 e o caso em r1. Parado (estado 2), seta de cima ou de
baixo fazem exatamente a retomada do firmware e viram o caso 20, que não faz nada além do bipe; o
limite fica como estava. Em qualquer outro estado, e para qualquer outra tecla, o caso é o de
fábrica. Três coisas conferidas antes:

- **Dois valores de volta de uma função C:** o clang do pi32v2 devolve `u64` com a metade de baixo
  em r0 e a de cima em r1 (`r1_r0 = r5_r4` no desmontado). É o que permite trocar uma instrução que
  deixa dois registradores por uma chamada.
- **r2 e r3 mortos no ponto do gancho.** Nesta ABI só r0..r3 são livres para o chamado (r4..r15 são
  salvos nos prólogos, `{rets, r15-r4}` inclusive). A chamada nova suja r2 e r3 onde antes não
  havia chamada, então eles têm de estar mortos ali: conferido caminho a caminho, de `0x01E4BFC2`
  em diante, seguindo os casos dos `tbh` e entrando nas rotinas chamadas antes de qualquer escrita
  deles. Nenhum caminho lê r2 ou r3 antes de escrevê-los; o único que sai do app é
  `0x020015C2`, a entrada de seção crítica (`cli`, contador, `sti`), que não os lê.
- **A retomada é a do firmware, conferida no build:** a verificação `4i` do `conferir.py` tira dos
  bytes de fábrica as quatro chamadas da retomada (`0x01E4AF00/06/0C` e `0x01E4AF86`) e o r0 de cada
  uma, e exige que o gancho faça as mesmas, na mesma ordem, e zere a mesma variável de estado.

Se o sinal for forte, os pontos vizinhos do mesmo sinal também podem passar do limite — é o que o
gráfico mostra como um morro de vários pontos — e a varredura para de novo logo ao lado. Fazer a
seta pular o morro inteiro precisa guardar "estou pulando" entre uma volta e outra, ou seja, um
byte de RAM nosso, e este firmware ainda não tem RAM comprovadamente livre.

**A linha que não subia mais (v172).** Um usuário desceu a linha do limite até o fundo e ela não subiu mais, nem
desligando o rádio. Duas coisas juntas:

- **Com a linha no fundo, a busca para em todo ponto.** O limite vira altura entre o mínimo e o máximo (−130 e −20, no
  fim de `0x01E4AA3C`), e no mínimo dá 0: todo nível chega a ele, a varredura vai ao estado 2 no primeiro ponto e só
  sai dali quando o nível cair abaixo de 0, o que não acontece. Da v19 à v171, as duas setas, parado num achado, só
  faziam a retomada: a busca andava um ponto, parava de novo, e o limite nunca mudava. De fábrica, as setas mexem no
  limite em qualquer estado (`0x01E4C532` e `0x01E4C586`: +2 até o máximo e −2 até o mínimo, com `smin` e `smax`).
- **A configuração atravessa tudo.** Os 73 bytes de `0x6EC0` vão para o chip de dados (`0xC0000`, 64 registros de
  60 B) ao sair do espectro (`0x01E3FE38`) e voltam na partida (`0x01E55E8A`, conferidos só pela soma); gravar
  firmware não mexe nesse chip.

A correção tem duas partes. A seta de cima volta a ser a de fábrica em todo estado: sobe o limite, e a busca retoma
sozinha quando o sinal fica abaixo dele. Só a de baixo, parado num achado, continua a busca. E a entrada do espectro
põe o limite no padrão de fábrica, −60: a chamada do `PARA_DW` logo depois de o modo virar 20 (`0x01E4CF82`, antes da
janela de `0x01E4CFBC`, que converte o limite em altura) vai ao `gancho_espectro_entra`. Ele é um `goto`, no fim da
imagem, para o corpo no SCRAMBLE morto (`mortos29`, 20 de 20 bytes), porque o firmware não pode chamar os trechos
mortos direto (a prova de que estão mortos é ninguém de fábrica apontar para eles). O corpo grava os quatro bytes do
limite em `0x6ED5`, sem alinhamento, como o firmware os grava, e segue para o `PARA_DW`; só usa r0 e r1, que o
`PARA_DW` já suja. O padrão sai da configuração inicial, `app.bin + 0x6AC0C + 0x6EC0` (o trecho que a partida copia
para a RAM): pontos 1 (80), passo 4 (25 kHz), FM, limite −60, mínimo −130 e máximo −20.

**A seta segurada (v175).** Segurando a seta no espectro, o BJ bipava várias vezes por segundo e a linha ficava parada;
no UV-17L ela anda. A máquina de teclas ([O EXIT segurado, de verdade](#o-exit-segurado-de-verdade-v72)) conta as voltas
da tecla apertada em `b[0x14680]`: com 100 (1 s) manda o código longo e marca a tecla, para o solto não mandar o toque
curto; com 150 põe a contagem em 140, e a cada vez que ela chega a 150 (de 1,5 s em diante, a cada 100 ms) manda a
repetição, que só as setas têm (`0x01E463C2`): o código cru 3, a de cima, vira o 20, e o 4, a de baixo, o 22. O longo
delas é o 255, que não faz nada. Na tela principal o 20 e o 22 vão às rotinas das setas com 1 (`0x01E4B11C` e
`0x01E4B17C`), que bipam uma vez, na primeira repetição (marcada em `b[0x14734]`, que o solto zera); no espectro o `tbh`
os levava ao caso que só bipa (`0x01E4C49E`, o bipe 0). Desde a v175 o gancho das teclas os trata como a seta, como no
UV-17L: a linha anda 2 a cada repetição, como nos casos das setas (`0x01E4C532` e `0x01E4C586`, refeitos no
`linha_segurada`, no `.mortos37` (desde a v176, no `.mortos32`): o limite, entre o mínimo e o máximo, e a altura da linha em `h[0x1464C]` pela rotina
de fábrica `0x01E4A9F2`), e, parada num achado, a de baixo retoma a busca, como o toque. Volta como a tecla 255 no caso
20, que pula o bipe: nenhuma repetição bipa, como no espectro do UV-17L, que não tem bipe de tecla. Do fundo ao topo
(−130 a −20) são 55 repetições, uns 5,5 s, depois de 1,5 s segurando (no UV a repetição começa em 1,1 s). Para caber, as
tabelas do passo e do RX GAIN (`passo_de`, `filtro_de`, `passo_seguinte` e `agc_degraus`, 54 B) passaram do `.vozes`
para o `.mortos38` (desde a v176, o `.mortos32`), e o `.vozes` ficou com 1054 de 1066 B. O `conferir.py` (4f) tira os dois endereços das instruções de
fábrica: o da linha (`0x6ED5`, `0x01E4B974` + 21) e o da altura (`0x1464C`, o r8 de `0x01E4B94A`).

**Passo de 10 kHz, 320 e 640 pontos, velocidade e pico (v20).**

- **Índices compatíveis:** como a configuração é gravada, os índices de fábrica mantêm o
  significado (pontos 0..3, passo 0..4) e os novos entram no fim: pontos 4 = 640 e 5 = 320, passo
  5 = 10 kHz (filtro 1, o mesmo do 8,33 e do 12,5). Só a ordem das teclas muda: o # faz 160 → 80 →
  40 → 20 → 640 → 320, e o OK faz 6,25 → 8,33 → 10 → 12,5 → 20 → 25. Valor fora da faixa vale como
  o primeiro.
- **Rotinas trocadas inteiras** por um `goto` de 4 bytes na entrada (o `goto` não mexe no `rets`,
  então a nossa volta direto para quem chamou): `0x01E4A9C2` (pontos), `0x01E4A99C` (passo) e
  `0x01E4ABDC` (rótulos). Nenhum desvio do firmware cai no meio delas — todos vão à entrada. As
  teclas 17 e 24 passam a ser tratadas no gancho das teclas, que faz o mesmo que o firmware faz em
  seguida (`0x01E4C628..0x01E4C664`: filtro, janela, frequência, rótulos, varredura do começo).
- **320 e 640 pontos:** o índice do ponto é um byte e o gráfico tem 160 colunas, então a máquina
  do firmware continua varrendo 160 colunas, com o passo entre colunas × 2 ou × 4, e cada coluna
  mede 2 ou 4 sub-pontos no passo de verdade e fica com o maior. Qual sub-ponto está sintonizado
  sai da própria frequência (`(freq − início) / passo % sub-pontos`), sem memória nova; o próximo
  ponto (chamadas `0x01E4AF86` e `0x01E4C6B8`) passa pelo `gancho_avanca`, que anda dentro da
  coluna e só no último sub-ponto deixa o firmware passar para a coluna seguinte. Simulado para as
  36 combinações: toda frequência da janela uma vez por passada, na ordem e na coluna certa.
- **Um ponto por volta do laço:** na chamada da varredura (`0x01E4D5B2`), quando a volta mediu e
  passou ao ponto seguinte, a mesma volta já o sintoniza. Ele só é medido na volta seguinte, como
  no firmware: o chip tem o mesmo tempo para estabilizar, e a medida sai nas mesmas condições. É o
  dobro da velocidade (≈ 2,5 s para 160 pontos). Ir além disso exige encurtar a espera do chip
  entre sintonizar e ler, e nenhum ponto do firmware diz quanto ela pode ser.
- **Pico seguro:** o registro do ponto (chamadas `0x01E4AEE0` e `0x01E4AF7A`) passa pelo
  `gancho_registra`, que faz o mesmo que `0x01E4AD7C` com uma diferença: a barra sobe na hora e,
  quando o sinal cai, desce a metade do caminho a cada passada. A janela nova (frequência digitada,
  `0x01E4C054`; entrada, `0x01E4CFBC`; e OK/#) zera as alturas antes, para as barras de outra
  janela não ficarem descendo por cima.
- **Registradores:** este compilador aproveita, entre funções do mesmo arquivo, quais registradores
  cada uma suja. As chamadas e rotinas trocadas sujavam todos de r0 a r3 (direto ou pelas que
  chamam), e as nossas não sujam nada além disso; então nenhum chamador do firmware pode contar com
  r0..r3 depois delas.
- **Conferido no build:** cada chamada trocada (de onde vinha e para onde vai) e cada `goto` de
  entrada (`4h`), os endereços das variáveis tirados das instruções do firmware que as usam
  (`4f`), e a retomada da seta (`4i`, agora pelo `gancho_avanca`).

**Barra atual, frequência que roda, pico e dBm (v26–v27).**

- **Barra atual em branco.** O `gancho_coluna` entra nas cinco chamadas que desenham as barras
  (`0x01E4D600`, `0x01E4D644`, `0x01E4D688`, `0x01E4D6CC`, `0x01E4D710`), no lugar de
  `0x01E4AAA8`, que desenha um retângulo x0..x1 × y0..y1 com a cor no 5º argumento (na pilha, como
  o firmware a passa). O laço redesenha uma faixa de 32 colunas por volta, em `b[0x14697]`
  (a `4f` tira o endereço do `r13 = 0x14680` de `0x01E4B422`), e cada barra chega com x relativo à
  faixa. A coluna é faixa × 32 + x, contra `ESP_INDICE × (160 / pontos)`; as colunas do ponto
  saem em `0xFFFF`, com o topo limitado a 61 (3 px no mínimo). A chamada da linha do limite
  (`0x01E4D72E`) não passa pelo gancho.
- **Frequência que roda.** No `gancho_espectro`, a volta que sintonizou um ponto novo chama
  `MOSTRA_FREQ(ESP_FREQ)` só quando a faixa que o laço vai redesenhar é a do ponto: a frequência e
  a barra branca trocam juntas, a cada 5 voltas. Com `b[0x14A35]` diferente de zero (dígitos
  sendo digitados, a mesma checagem que o firmware faz antes de mostrar o pico) não escreve.
- **Pico na segunda linha.** A chamada do fim da passada que mostrava o pico na linha de cima
  (`0x01E4AEA4`, para `MOSTRA_FREQ`) vai para o `mostra_pico`: janela 40..112 × 36..48, fonte de 12,
  no formato do firmware (`"%03d.%05d"` em `0x01E5FF26`, conferido pela `4f` contra o de
  `0x01E45DB2`). O `gancho_janela` a apaga quando a janela muda.
- **dBm à direita.** Três imediatos da rotina dele (`0x01E4ADFE`): `r0 = 40 → 112` em
  `0x01E4AE12` e `r1 = 120 → 160` em `0x01E4AE14` (a janela), `r1 = 56 → 116` em `0x01E4AE30` (o
  x do texto). O AM/FM tem a janela 127..159 × 17..49 com o texto em y 20, e o dBm começa em y 36.
- **Passo (v27).** O rótulo do passo é desenhado em y 37, a altura do pico e do dBm.
- **AM/FM sem apagar o dBm (v34).** A rotina do AM/FM (`0x01E4B04C`, chamada só pela tecla 23 e pela
  entrada) abre a janela `127..159 × 17..49`, limpa e escreve em 12 px em y 20; o fim dela passou de
  y 49 para 33 (`r3` em `0x01E4B066`), porque o dBm mora em `112..160 × 36..48`.
- **Pico em verde (v34).** O `mostra_pico` escreve pelo `escreve_cor`, o caminho ASCII de 12 px do
  `escreve()` com a cor da letra no lugar do branco fixo (mapa em
  [mapa-da-tela.md](mapa-da-tela.md#10-texto-escreve-as-fontes-e-o-glifo)).

**O desenho do espectro e o tema B (v41).** O firmware desenha o espectro em pedaços, cada um pela
sua rotina e na sua janela:

| Rotina | Janela de fábrica | Quem chama |
|---|---|---|
| limpeza `LIMPA(0)` (`0x01E3ACBA`) | faixa de cima `0x2965` (y 0..17) e o resto preto | entrada (`0x01E4CFE2`) |
| frequência (`0x01E45D96`, `"%03d.%05d"` na fonte de 16) | 42..128 × 20..38 | entrada, fim da passada, achado, teclas 16 e 18, OK e #, e o fim da digitação no laço do sinal |
| dígitos digitados (`0x01E4AFC2`, máscara `"---.-----"`) | a mesma | teclas 16 e 18 |
| AM/FM (`0x01E4B04C(m)`, texto `0x01E5EBB4[m & 1]`) | 127..159 × 17..49 (33 desde a v34) | entrada e tecla 23 |
| dBm (`0x01E4ADFE(v)`, `"%03ddBm"`) | 40..120 × 36..48 (112..160 desde a v26) | fim da passada, achado e cada volta parado num achado |
| pontas (`0x01E4AB2A(início, fim)`) | 0..160 × 113..128: linha, marcas em x 14, 80 e 145, e as duas frequências | entrada, tecla 16, OK e # |
| gráfico, no laço principal | 5 janelas de 32 × 64 em y 49..113, uma por volta, cheias de preto | `0x01E4D5DA`, `0x01E4D61E`, `0x01E4D662`, `0x01E4D6A6`, `0x01E4D6EA` |
| barras (`0x01E4AAA8`) e a linha do limite (`0x07E0`) | x relativo à fatia, topo = 64 − altura | o `gancho_coluna` e `0x01E4D72E` |

Na v41 as cinco rotinas da frequência, dos dígitos, do AM/FM, do dBm e das pontas são trocadas
inteiras por um `goto` na entrada (`ESPECTRO_B_FUNCOES` no `montar.py`). A limpeza da entrada, as
cinco janelas das fatias e a linha do limite viram chamadas trocadas (`ESPECTRO_B_CHAMADAS`). Os
destinos ficam no `tela.o`, e os ganchos do `.vozes` (rótulos, pico, janela nova e barras) só
chamam as peças de lá. Cada peça abre a sua janela e só desenha o que é dela: o pico e o dBm mudam
em momentos diferentes, e não há RAM onde guardar um para redesenhar junto com o outro. A prova:

- **Os sítios novos só são alcançados pelas portas do modo 20.** O fecho para trás (`so_por.py`)
  de cada um para no caso 20 do `tbh` dos modos, no caso 36 das ações de tecla ou na queda do laço
  principal.
- **O sítio do laço do sinal** (`0x01E46E5C`) tem uma porta própria, o `if (r0 == 20)` de
  `0x01E46B8E`, que lê `b[r6 + r9]`. A rotina vai de `0x01E4622A` a `0x01E48336`, e nada de fora
  desvia para o meio dela. No grafo da rotina, montado com as tabelas dos `tbb`/`tbh`, todo caminho
  da entrada até ali passa por `r9 = 3261` (`0x01E46544`) e por `r6 = 83584` (`0x01E46268`). O
  `r9` não é escrito em outro lugar, e do `r6 += 3264` de `0x01E4726E` não se volta ali sem passar
  de novo pelo `r6 = 83584`.
- **As cinco rotinas só são chamadas desses sítios** (as chamadas de 4 bytes, varridas no `app.bin`
  inteiro, e as de 2 bytes do dBm, no desmontado). Nenhuma constante de 32 bits aponta para elas,
  nenhum desvio cai no meio delas e elas só desenham: janela, texto num buffer local, `envia()`.

Os quatro imediatos que a v26 e a v34 mudavam dentro do dBm e do AM/FM saíram, porque as rotinas
inteiras não rodam mais.

**A luz acesa no espectro (v49).** A contagem do ABR fica em `h[0x15380]` (`0x14680 + 1664 × 2`; até a v199 esta
seção dizia `0x14F80`, e a v199 leu o lugar errado): quem acende a luz
(`0x01E3951C`) a carrega pelo ABR e chama `0x01E394D6(1)`, e o tique a desce nos modos 0, 2, 3 e
11 (a máscara 2061 em `0x01E41876`) e no 20 (`0x01E41A0C`). Quem apaga é o laço do sinal, na
cabeça dele (`0x01E4655A`, por onde todos os modos passam a cada volta): com o ABR ligado, fora do
modo 4 e com a contagem em 0, `0x01E394D6(0)` em `0x01E46578`. É o único chamador que passa 0 (a
marca da luz, `b[0x15386]`, só vai a 0 dentro dela; os outros três acendem). O `gancho_luz` entra
nessa chamada e não a repassa no modo 20. Nada é gravado: ao sair do espectro, ou ao religar o
rádio (a partida não grava 20 no modo; só a entrada por tecla, `0x01E4CF7E`), o ABR volta a valer.

## 12. Roger

O item ROGER do menu (índice 20 de fábrica) guarda o valor em **`b[0x14B83]`** (offset `0x17` do
bloco de ajustes; `0x9017` no cabo, 2 bits no CHIRP): 0 OFF, 1 BEEP, 2 TONE1200. As tabelas de
nomes das opções moram na RAM (`0x6E3C` em inglês, `0x6E30` em chinês), com outros dados colados
depois. A partida (`0x01E55C9A`) corrige a faixa de seis campos dos ajustes, e o roger não está
entre eles.

O roger é tocado no **fim da transmissão**, `0x01E44604`, chamada ao soltar o PTT
(`0x01E46D8C`), num segundo fim de TX (`0x01E47A12`) e num caminho de desligamento
(`0x01E4D806`). Ela toca o tom ainda transmitindo e depois volta para a recepção:

- **BEEP:** liga o gerador de tom (`0x01E43AFE(1)`: registradores `0x24`, `0x70` = `0xE0E0`,
  `0x3F`) e toca dois pares de frequências de uma tabela (`0x01E60DC8`), 80 ms cada (espera de 40 unidades de 2 ms), por
  `0x01E43B4E(f1, f2)` (registradores `0x71` e `0x72`): **1000 Hz e 850 Hz**. Depois desliga.
- **TONE1200:** não é tom, é um pacote de dados FSK — programa o modulador do chip (`0x58`–`0x5F`)
  e manda 14 palavras a 1200 Hz.
- A frequência no registrador é **Hz × 10,32444**: 10324 = 1000 Hz, 8776 = 850 Hz e 12389 = 1200 Hz
  (o TONE1200), tudo lido dos bytes de fábrica.

**BEEP 2 (v22):** a opção nova, com o valor 3 (cabe nos 2 bits). O menu mostra OFF, BEEP 1,
BEEP 2, TONE1200; o get e o set do item são nossos e trocam posição e valor (2 ↔ 3), então BEEP e
TONE1200 continuam com os valores de fábrica, e o driver do CHIRP faz a mesma troca. Na rotina de
fim de TX, o desvio `0x01E4461E` "se não for 1, pula" (`80 f8 c2 02`) virou "se for 0, pula"
(`00 f8 c2 00`, conferido no `llvm-objdump`): o valor 3 entra no caminho do BEEP. E o laço dos tons
(`0x01E44638`) virou uma chamada para o nosso `gancho_roger_tons` e um desvio para o fim dele
(`0x01E44656`): com o BEEP 1 ele faz o mesmo que o laço fazia; com o BEEP 2 toca **1125, 1857, 1359
e 931 Hz, 100 ms cada** (o mp3 que o dono mandou, medido em janelas de 1 ms; na v22 saíam 200 ms
cada, porque a espera conta em unidades de 2 ms — corrigido na v23). Conferido antes:
ninguém de fora desvia para dentro do laço, r5 e r6 são escritos antes de lidos dali em diante, e
r0..r3 já chegavam ali como lixo de chamada. A verificação `4j` do `conferir.py` tira dos bytes de
fábrica a variável, a tabela do BEEP e as rotinas de tom e de espera, e confere os dois remendos.

**COIN (v26; chamado de BEEP 3 até a v30).** Valor 4. O menu tem cinco opções (OFF, BEEP 1,
BEEP 2, COIN, TONE1200) e duas tabelas traduzem posição ↔ valor (`roger_valor`,
`roger_posicao`). O desvio `0x01E4461E` (se for 0, pula) já leva o 4 ao caminho do BEEP, e o 2
desvia antes, em `0x01E4461A` (`if (r0 == 2)`, de fábrica, conferido pela `4j`). Os tons: a moeda
do Super Mario World medida do mp3 do dono, 2000 Hz por 70 ms e 2672 Hz por 330 ms (`TOM(20649)`,
`ESPERA_2MS(35)`, `TOM(27587)`, `ESPERA_2MS(165)`). No CHIRP o valor tem 3 bits: os 2 do roger e
o bit baixo do `unused_9017`.

## 13. Scramble

O SCRAMBLE do chip é **inversão de espectro** da voz, não criptografia: o áudio é espelhado em
torno de uma frequência, e quem recebe precisa espelhar na mesma para entender. É o bit 1 do
registrador `0x31` do chip de rádio, e a frequência de inversão vai no registrador `0x71`, o mesmo
que o gerador de tom usa (Hz × 10,32444, a conta do roger).

O caminho do valor, do menu até o chip:

1. **Item SCRAMBLE** (índice 47 de fábrica, 2 opções: OFF e ON). O get `0x01E3D058` devolve
   `b[0x15E2C] & 3`. O set `0x01E3D06C` grava o valor no **nibble alto** do byte 14 do registro do
   canal (`0x15E52`) ou do byte 16 do VFO (`0x15E90`), mantendo o nibble baixo.
2. **Carga do canal** (`0x01E3900C`): `b[0x15E2C] = byte 14 >> 4`, o nibble inteiro (no VFO, o byte
   16).
3. **Sintonia** (`0x01E43FCA`): guarda o valor em `b[0x129A4]`.
4. **Aplicação** (`0x01E408E2`): com 0, ou na faixa aérea (108–136 MHz), apaga o bit 1 do `0x31`.
   Senão, liga o bit e escreve no `0x71` uma entrada da tabela **`0x01E68B18`**: o valor 1 usa a
   primeira, **35103 = 3400 Hz**, e qualquer valor maior usa a segunda, 36135 = 3500 Hz, que
   nenhuma opção do menu alcançava.

Todos os leitores de `b[0x129A4]` (`0x01E43B40`, `0x01E4431A`, `0x01E443D2`) só testam zero ou não
zero, e a única instrução que aponta a tabela é `0x01E40936` (o byte seguinte, `0x01E68B1C`, já é
outra tabela, lida por `0x01E1440C`).

**Medido** numa gravação do dono, com um tom de 1 kHz transmitido com scramble e recebido sem: o
BJ-8300 inverte em **3400 Hz**, o que confirma a tabela. O Baofeng UV-17L inverte em **2900 Hz** no
modo 3, com a portadora residual visível em 2900 Hz (−45 dB). É o mesmo método, só que em outra
frequência. Os modos 1 e 2 do UV-17L também não batem com o BJ-8300 (testado pelo dono). O tom
de chamada do menu TONE (1000/1450/1750/2100 Hz, tecla lateral, `0x01E412D4` → `0x01E408CA`) usa o
mesmo registrador `0x71`, e por isso não serve para medir o scramble.

**v24:** a segunda entrada da tabela passou a 29941 = 2900 Hz, e o item ganhou a terceira opção
(OFF, 3400 Hz, 2900 Hz), com o get e o set de fábrica. Testada com o UV-17L no modo 3: os dois se
entendem.

**v25: de 2700 a 3400 Hz, de 100 em 100**, para cobrir os outros modos do Baofeng. São nove
opções em ordem crescente: OFF, 2700, 2800, …, 3400 Hz. Testada: os modos 1, 2 e 3 do UV-17L
se entendem com o BJ-8300, cada um numa dessas frequências.
- **Frequência pelo valor.** Na aplicação, os 14 bytes que escolhiam a entrada (`0x01E4092E`:
  `r0 = 1; se r4 == 1, r0 = 0; r1 = 0x01E68B18`) viraram `r0 = r4 & 0xF; nop; r1 =
  scramble_freqs`. A instrução seguinte, de fábrica (`r1 = h[r1 + r0<<1]`), passa a ler a
  frequência da nossa tabela de 16 entradas, pelo valor gravado. As codificações saíram do próprio
  firmware (`40 16` em `0x01E005E6`, `60 e1 0f 00` em `0x01E00350`, `00 00` em `0x01E0019A`), e o
  trecho foi conferido no `llvm-objdump` da v25. O r4 é o valor que a rotina recebeu em r0, e a
  chamada de `0x01E4092A` o preserva. Com a máscara, qualquer byte cai dentro da tabela, e por isso
  não foi preciso provar a origem de cada caminho até aqui. A tabela de fábrica fica intacta, e
  ninguém mais a lê.
- **Valores que não mudam.** O 1 continua 3400 Hz (o ON de fábrica, o que fala com os outros
  BJ-8300) e o 2 continua 2900 Hz (o da v24). Os novos são 3 = 2700, 4 = 2800, 5 = 3000, 6 = 3100,
  7 = 3200 e 8 = 3300 Hz. De 9 a 15, valores que nenhum menu grava, o rádio inverte em 3400 Hz e o
  menu mostra 3400 Hz.
- **Menu em ordem.** O get (`scramble_le`) e o set (`scramble_grava`) são nossos e traduzem
  posição ↔ valor. O set põe o valor em `h[0x14BFC]`, chama o set de fábrica e devolve a posição.
  Assim o nibble do canal ou do VFO e o `b[0x15E2C]` continuam gravados pelo firmware. O get e o set
  de fábrica só eram usados pelo item 47 da tabela de menus.
- **CHIRP.** O campo scramble do canal pega os bits 7–2 do byte 14, então cada opção é o valor
  << 2. No VFO, o formato da base parte o nibble em `unknown3` (bits 7–5) e `scramble` (bits 4–2),
  e o driver troca esse ajuste pelo dele. O teste lê do `bancos.c` o valor que cada opção grava.
- **Conferência `4k`.** Tira a conta Hz → registro da tabela de fábrica (3400 Hz) e confere no
  blob cada frequência, o menu de 2700 a 3400 Hz de 100 em 100, os nomes, a ida e volta
  posição ↔ valor, que todo valor de 0 a 15 aparece no menu com a frequência em que o rádio
  inverte, e os 14 bytes do remendo. Foi testada trocando duas posições no blob, e quatro dessas
  conferências acusaram.

## 14. Flash interna: partições e quem grava

Levantado em 2026-10-25 no diretório do app de cada uma das 6 imagens e no desmontado.

| Faixa (`flash.bin`, 1 MB) | O que é |
|---|---|
| `0x00A0–0x2088` | uboot (formato BANKCB: o cabeçalho e o corpo cifrados à parte com o ENC `0xFFFF`, [seção 50](#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112)) |
| `0x2088–0x210D` | `isd_config.ini` embutido (SPI, UART do uboot, RESET, EOFFSET) |
| `0x3000` | diretório do app (`app_dir_head`) |
| `0x3100–0x7B1DC` | `app.bin` |
| `0x7B1DC–0x9886C` | diretório `tone`: vozes e bipes ([seção 15](#15-vozes-fora)) |
| `0x9886C–0x99121` | `cfg_tool.bin` e `eq_cfg_hw.bin` (dados do SDK) |
| `0x99121–0x9A000` | sobra apagada: o nosso código, até 32 B antes do fim |
| `0x9A000–0xCF000` | sem partição (212 KB) |
| `0xCF000–0xEB000` | VM (os ajustes) |
| `0xEC000` em diante | BTIF (`0xEC000`), USER (`0xED000`), USERLOGO (`0xF5000`) e `key_mac` (`0xFF000`) |

As outras variantes seguem o mesmo desenho: o app em `0x2300` (flash2/4/6) e flash de 2 MB
(flash3/4). Para o processador, o endereço é `0x01E00000 + (posição − início do app_dir)`, e por
isso é o mesmo nas 6. As posições da VM, da PRCT, da BTIF, da USER e da USERLOGO na tabela do diretório são
**absolutas** (relativas, a USERLOGO passaria do fim de 1 MB e cairia na `key_mac`); até a seção 50 esta tabela
punha a VM em `0xD2000`. Nas variantes com deslocamento a imagem inteira fica 4 KB (flash5/6) ou 64 KB (flash3/4)
adiante, e essas posições junto. A partição **PRCT** tem o tamanho da imagem (0x9A000 ou 0x99000: o `CODE_LEN` da
ferramenta): é a proteção de escrita da área do código, que a ferramenta de fábrica aplica (`PRCT_OPT=2`, "proteger
a região ao gravar", na [documentação da JieLi](https://doc.zh-jieli.com/Tools/zh-cn/dev_tools/toolchains/ini_cfg.html)).
Os últimos 32 bytes de cada imagem são do marcador `BOOT_START_FIRST` do uboot (documentado para a família anterior
por kagaimiq), e o nosso código termina antes deles.

**Quem grava na flash interna.** Todas as chamadas das primitivas de escrita (`0x01E37A9A`, e
`0x01E37A28` direto) caem em:

- o driver da VM (`0x01E37AB8..`, `0x01E514E0..`): só nos dois bancos da VM;
- a **atualização pela UART**, que grava um carregador (`uart_update.bin`, 21,5 KB, de dentro do
  `ota.bin`) como `LOADER.BIN` antes de reiniciar (`0x01E37FB2`, chamada só de `0x01E69780`). A
  posição sai do início e do tamanho da VM atual (lidos na partida, `0x01E130E4`), da VM do
  firmware que está chegando (o cabeçalho dele, `0x01E696D2`) e do tamanho da flash, alinhada a
  128 KB: o topo da VM, e a rotina recusa (erro 255) qualquer posição abaixo do início dela;
- um registro de 80 bytes no fim da flash (`0x01E381E4`);
- o bloco `exif` (`0x01E50B7A`): a partição não existe, a base fica 0 e os deslocamentos são de
  16 bits;
- a escrita genérica de arquivo (`0x01E13492`): só dentro da partição aberta.

Nada grava na faixa sem partição — e **mesmo assim crescer a imagem para dentro dela derrubou o
rádio** (v28). A causa saiu do carregador decompilado ([seção 50](#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112)):
ele só regrava o que mudou, e o código novo da v28 não foi gravado. O tamanho das imagens e a tabela de partições
ficam como a JieLi fez (`2f`); o espaço até a VM se abre por um arquivo novo na corrente, como a seção 50 mostra.

**O carregador recusa mudança demais nas vozes (v35).** Na gravação pelo BinTalk, o rádio pula para
o carregador, o `uart_update.bin` padrão da JieLi (de 19/05/2023, dentro do `ota.bin`). É ele que
pede os pedaços do `.anc` e grava. Até 01/12 ele era dado como cifrado e ilegível; o corpo usa a cifra CrcDecode e
se decompila ([seção 50](#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112)), mas a regra que recusou
a v35 ainda não foi lida nele. O que foi medido no rádio ([histórico](historico.md), v35):

- uma imagem que muda os arquivos de voz C0..C11 é recusada antes de qualquer escrita. Lido pelo
  cabo depois, o `tone` estava byte a byte o da v34. Não importa o conteúdo, nem o que havia no
  rádio;
- mudar só o C0 e o C1 passa;
- mudar o `app.bin` sempre passou.

O porquê (quantidade de arquivos, de setores ou de bytes) ainda não foi lido no carregador. O
código novo grande foi para dentro do `app.bin` ([seção 16](#16-o-g729-e-o-mp3-fora-v36-e-v37)), e a `2g` recusa
montar se mudar qualquer arquivo de voz além do C0 e do C1.

**O carregador pula a imagem cujos CRCs de dentro não mudam (v46).** Gravar a v34 por cima da
própria v34 parava nos 5% e voltava (25/10), e a v46 por cima da v45 fez o mesmo (26/10): ela só
mudava 1 byte do código do fim da imagem, que o CRC do `app_area_head` não cobre (ele vai só até o
fim do `app.bin`). Todas as versões que gravaram mudaram o `app.bin`. Desde a v47 o build grava o
CRC16 do código do fim no `carimbo_fim`, dentro do `app.bin`, e a `2i` confere.

## 15. Vozes fora

O diretório `tone` vem logo depois do `app.bin` (para o processador, `0x01E781DC`), com 127
arquivos: o `index.idx` (assinatura `TIDX`, em `+0x1000`), as vozes **C0–C49** (chinês, 47,5 KB) e
**E0–E67** (inglês, 66 KB), contínuas de `+0x15C0` a `+0x1D514`, e os bipes **B0–B7** (272 B). Os
deslocamentos contam do cabeçalho do diretório, e os dados são cifrados em SFC como o resto. O
`md5.bin` citado nas strings não é lido por ninguém.

**Quem toca.** Conferido em toda carga de endereço que cai nas strings dos caminhos, inclusive as
que servem de base para um deslocamento:

| Caminho | O que toca |
|---|---|
| fila de sons (`0x01E405E2`), a única que lê a tabela de 126 caminhos (`0x01E5E8FC`, lida só em `0x01E40634`) | números 0–117 = vozes, 118–125 = bipes |
| modo terminal que o `main` escolhe (`0x01E55AAE`, chamado em `0x01E57A2E`) | C16, se `b[0x153F3]` |
| tratador de eventos (`0x01E55740`), pela intermediária `0x01E555C6` | C1, C2, C3 e C15 (base + 0, 25, 50 e 100) |
| outro modo terminal (`0x01E55A60`) e o fim de transmissão | B4 e B7 |

**Os três remendos (v30).** Codificações conferidas no `llvm-objdump`, e nenhum desvio cai no meio
dos trechos:

| Sítio | De fábrica | Novo |
|---|---|---|
| `0x01E40628` | `35 e9 76 80` `ifs (r5 >= 118) {` | `85 f9 1c ec` `if (r5 < 118) goto 56` (o retorno) |
| `0x01E55ABE` | `01 53` `if (r1 == 0) goto 38` | `04 93` `goto 38` |
| `0x01E555D6` | `03 50` `if (r3 == 0) goto 32` | `04 90` `goto 32` |

Cada um vira o caminho "sem voz" que já existia ali. O ajuste VOICE fica em `b[0x14B73]` (o "falar
número", `0x01E409A2`, já o confere), e o item saiu do menu.

**O espaço:** `0x01E797A0..0x01E956F0` (114.512 B), a seção `.vozes` do linker, no mesmo endereço
nas 6 imagens, dentro da imagem de fábrica.

**A atualização pula recurso com CRC inalterado.** Cada entrada guarda o CRC16 do conteúdo
decifrado do arquivo, e o cabeçalho do diretório guarda o de tudo depois dele. Na v30 o conteúdo do
C0 mudou com o CRC velho na entrada, e o rádio ficou com a voz original: lido pela memória do cabo
na v31, só os bytes trocados diferiam, e os vizinhos batiam com o `.anc`. Na v32 o `repack` refaz
os CRCs (`refaz_crcs_tone`), e o dado chegou. A `2g` confere os remendos, que a tabela de caminhos
é lida num lugar só, que o bloco `.vozes` cai dentro das vozes nas 6 imagens, que o resto do
diretório é o de fábrica menos os CRCs, e que todo CRC confere com o conteúdo.

**Código no espaço das vozes (v33).** O espectro mora ali: as 10 rotinas que o firmware chama (os
ganchos das teclas, da varredura, do registro, do próximo ponto, da janela, das barras e do pico, e
as três rotinas trocadas inteiras), as ajudantes e as tabelas, 946 B (`.vozes.text` e
`.vozes.rodata`). A área do fim da imagem fica com o resto, 2268 dos 3260 B.

Nada do espectro roda sem o modo de tela 20 (`b[0x1533D]`). A prova é um fecho para trás, no
desmontado de fábrica, a partir de cada sítio de gancho. Ele junta toda instrução que pode chegar
ali:

- a anterior, quando cai nela (dentro de um bloco `if (...) {` conta como se caísse sempre);
- a origem de todo desvio;
- todo caso de `tbb`/`tbh`, com a tabela lida do `app.bin` e a quantidade de casos pela guarda (os
  bytes da tabela não contam como instrução).

Falha se chegar a uma entrada de rotina, a uma constante igual ao endereço, a um `tbb`/`tbh` sem
guarda ou a uma instrução a que nada leva. Todo sítio para numa destas três portas:

| Porta | Leva a |
|---|---|
| caso 20 do `tbh` dos modos (`0x01E4B988`) | tratador das teclas do espectro (`0x01E4BFBE`) |
| caso 36 do `tbh` das ações de tecla (`0x01E4BE28`) | entrada do espectro (`0x01E4CF78`), que grava o 20 no modo |
| queda do `if (r0 != 20) goto` do laço principal (`0x01E4D5AC`) | varredura e barras (`0x01E4D5B0`) |

As rotinas de fábrica do meio do caminho (`0x01E4AEAC` varredura, `0x01E4AE44` próximo ponto,
`0x01E4AD7C` registro, `0x01E4AA3C` janela, `0x01E4A9E6`, e as trocadas `0x01E4A99C`, `0x01E4A9C2`
e `0x01E4ABDC`) só são chamadas dessas portas ou umas pelas outras, sempre pela entrada, e nenhuma
constante de 32 bits aponta para elas. O modo também foi conferido:

- das 25 escritas de byte nele, só a de `0x01E4CF7E` grava 20; as outras gravam 0, 1, 2, 3, 4, 7,
  8, 11 e 17;
- nenhuma escrita de 16 ou 32 bits cobre o byte;
- ele fica fora dos dados iniciais da RAM, que vão até `0xD4D0`.

Se o código dali não rodasse, o rádio cairia ao entrar no espectro. A partida, o cabo e o PTT2 +
atalho não passam por ele.

No build:

- a `2b` exige essas 10 no `.vozes` e as outras no `.text`;
- a `2d` exige que só os sítios do espectro desviem para o `.vozes`;
- a `4g` exige que nada do `.text` chame o `.vozes`.

As três falharam numa montagem com a partida e o `zera` no `.vozes`. A `2d` passou a contar só os
desvios que nós gravamos, os bytes diferentes dos de fábrica. Lida a cada deslocamento par, ela
também acha "desvios" no meio de uma instrução: o meio da chamada em `0x01E16A10` "vai" para
`0x01E79878`. Desvio de fábrica de verdade para o código novo não existe:

- o fim da imagem era espaço livre;
- no espaço das vozes só caem 56 "desvios" do fim do `app.bin` (`0x01E734C6..0x01E77CBA`), a
  cópia do código que roda na RAM e os dados iniciais, lidos fora do endereço deles;
- o código da RAM, desmontado no endereço dele, não desvia para lá.

**Tela principal B (v35, daqui para fora na v36).** Na v35 o `tela.o` inteiro morava aqui também
(6,6 KB contando o espectro), e o carregador recusou a imagem, porque ela mudava os arquivos C0..C11
([seção 14](#14-flash-interna-partições-e-quem-grava)). Desde a v36 a tela mora no lugar do G.729
([seção 16](#16-o-g729-e-o-mp3-fora-v36-e-v37)), e aqui fica só o espectro, dentro do C0 e do C1.

## 16. O G.729 e o MP3 fora (v36 e v37)

A tela B (5.636 B) foi para dentro do `app.bin`, no lugar do decodificador G.729, o das vozes
`.wtg`, que não tocam desde a v30.

**A faixa.** `0x01E257E0..0x01E278C8`, 8.424 B, com:

- o código do G.729;
- as tabelas da norma: a de cossenos em `0x01E2686C` e o dicionário LSP em `0x01E2696C`;
- as rotinas da biblioteca dele, apontadas pela tabela de operações `0x01E26730`.

Logo antes, em `0x01E257C8..0x01E257DF`, há duas estruturas de 12 B do tocador, lidas em `0x01E3000A`
e `0x01E30012`, que ficam. Logo depois, em `0x01E278C8`, começa o decodificador de MP3: ele é chamado
de `0x01E2ECAA` e apontado pela tabela `0x01E2C084`.

**Como um decodificador é escolhido.** O registro `0x01E34838` tem três decodificadores de 68 B
cada, com o tipo e as rotinas:

| Tipo | O que é | Rotinas |
|---|---|---|
| `0x40` | G.729 (`wtg`) | `0x01E257E0..`, na faixa |
| `0x01` | MP3 | `0x01E2EC52..` |
| `0x100` | seno, para os bipes `.sin` | na RAM (`0x472C..`) |

Só duas buscas leem o registro; são as únicas cargas do endereço dele:

- `0x01E2F1D2`, por tipo exato;
- `0x01E2F2CE`, por máscara: o tipo tem de ter algum bit em comum com a máscara pedida.

A partida do decodificador (`0x01E30646`, chamada só de `0x01E308BE`) usa a busca exata quando a
máscara pedida tem um bit só, e a de máscara nos outros casos. A cópia que roda na RAM chama a
exata com `0x100`.

**Quem pede o tipo `0x40`.** Decodificador só é criado por `0x01E3022E`. Ela é chamada por três
rotinas, e as três só são chamadas pelo tocador de sons (`0x01E40318`):

- `0x01E3041C`, para o arquivo que não é `.sin`. O tipo sai da extensão pela tabela `0x01E60D40`
  (`wtg` `0x40`, `msbc` `0x20`, `sbc` `0x10`, `mty` `0x400`, `aac` `0x200`, `mp3` `0x01`,
  `wma` `0x02`, `wav` `0x04`). Extensão desconhecida dá 0, e aí vale a entrada padrão
  `0x01E30BE4`, que é `0x40` de novo;
- `0x01E3039A`, para o `.sin`, e `0x01E302E0`, para o seno pelo índice: as duas usam a entrada
  `0x01E30C18`, de tipo `0x100`.

O tocador decide pela extensão do arquivo aberto, comparando-a com `"sin"` (`0x01E5FBCE`) em
`0x01E1A608` (3 letras, sem diferenciar caixa). No diretório de sons, os arquivos que não são
`.sin` são as vozes e o `index.idx`, que ninguém toca, e toda voz está cortada desde a v30
([seção 15](#15-vozes-fora)). O `ring.*` das strings não existe no diretório: o arquivo não abre,
e o tocador volta antes de criar o decodificador.

**Nada de fora entra.** No desmontado de fábrica, da flash e da cópia da RAM, o que aponta para
dentro da faixa vindo de fora dela é:

- os 6 ponteiros do registro;
- dez "desvios" que o desmontador mostra, e que são tabela. Oito caem no meio dos 4 KB de pesos da
  redução de ruído (`0x01E21C78..0x01E22788`, dentro do bloco `0x01E21A2C` que o descritor dela
  aponta em `0x01E77FA0`); os outros dois, `0x01E257D0` e `0x01E257D8`, caem nas estruturas de 12 B
  logo antes da faixa. Nem o alcance mais conservador, cujas raízes são a entrada e todo valor de
  32 bits que caia em código, chega a algum deles.

Fora o registro, nenhum imediato `rX = imm` e nenhum valor de 32 bits solto, em todo o `app.bin`,
aponta para a faixa.

**A trava.** O tipo do G.729 no registro vira 0, e nenhuma das duas buscas casa o 0:

- a busca exata sempre recebe um tipo com um bit só (ou o `0x100` da cópia da RAM);
- a de máscara exige pelo menos um bit em comum.

Um pedido de `.wtg` que tivesse escapado do mapa sai pelo mesmo caminho de fábrica que um formato
sem decodificador toma, em vez de executar a tela B como se fosse áudio.

**A redução de ruído fica.** Os ~32 KB de `0x01E1C02C..0x01E22B2C`, que pareciam livres por não
serem código, são os pesos da redução de ruído. Os descritores deles estão em `0x01E77EC0..`, que vai
para a RAM em `0xD1B4..`, e a rotina que os lê (`0x01E23168`) trabalha a 16 kHz com quadros de 512.
Ela está em uso.

**No build:**

- a `2b` exige o `tela.o` no `.livre` (no `.g729` até a v36), e só ele;
- a `2h` confere o registro e o lugar, e que nada de fora aponte para a faixa, no de fábrica e no
  novo, fora os sítios da tela B. Vale para valor de 32 bits e para `call`/`goto` de 4 bytes, estes
  pelo endereço da flash e pelo da RAM. Ela foi testada com a faixa 8 B mais larga, quando acusa
  as estruturas vizinhas e o MP3, e sem excluir o registro, quando acusa os 6 ponteiros.

**O MP3 também (v37).** O decodificador de MP3 começa logo depois do G.729, em `0x01E278C8`, e não
tem arquivo nenhum para tocar: no diretório de sons, o que não é `.sin` são as vozes `.wtg` e o
`index.idx`. Ele sai pelo mesmo caminho, e a faixa passa a ser `0x01E257E0..0x01E2EFC4`, 38.884 B,
com o código e as tabelas dos dois colados:

- o tipo dele no registro (`0x01E3487C`, o segundo de 68 B) também vira 0;
- o que aponta para dentro do MP3 vindo de fora da faixa nova é só o registro. A chamada de
  `0x01E2ECAA` e a tabela `0x01E2C084` ficam dentro da faixa;
- a única exceção é `0x01E05AD4`: os bytes `87 e8 e2 01`, lidos como 32 bits, caem na faixa, mas são
  a instrução `if (r0 != r7) goto -60`. O `conferir.py` só aceita a exceção com esses bytes exatos.

Na v39 a tela B usa 11.650 B dos 38.884.

## 17. Sem chinês (v37)

O rádio fica sempre em inglês, a pedido do dono:

- **o item LANGUAGE sai do menu** (o 22 de fábrica, get `0x01E3C9A8` e set `0x01E3C9B8`), junto com
  o ZONE, o "Zone Or Channel" e o VOICE;
- **o gancho da partida zera o idioma** (`b[0x14B74]`, que o get do LANGUAGE lê) logo depois de os
  ajustes virem do chip de dados. Um idioma chinês gravado por outro programa vira inglês antes da
  tela inicial, e o primeiro ajuste salvo (`0x01E3AB36`) grava o 0 no chip. Fora dali, só o set do
  LANGUAGE gravava o idioma, e o retorno aos ajustes de fábrica (`0x01E4842E`) o preserva;
- **as opções em chinês dos itens mudados** (o campo `+0x17` do ROGER e do SCRAMBLE) apontam as
  tabelas em inglês;
- **o modo pinyin do editor de nome some**: a troca de modo (`0x01E4A59C`) cicla 3 modos em inglês e
  4 em chinês.

O driver do CHIRP esconde o ajuste de idioma. O `conferir.py` confere na `4o` que o byte que o
gancho zera é o que o get do LANGUAGE lê e que o item saiu da tabela.

## 18. A dupla escuta e o TRIPLE (v42 a v51)

O firmware só tem dois lados, A e B. O WATCH escolhe quantas frequências a tela principal mostra
(SINGLE, DUAL ou TRIPLE), e o TRIPLE põe uma terceira, a C, sem mexer no motor da dupla escuta:
são ganchos em três chamadas e um registro próprio no chip de dados.

**O motor de fábrica** é o laço do sinal (`0x01E4622A`):

| Endereço | O que é |
|---|---|
| `b[0x14B70]` | o TDR: a dupla escuta ligada. O laço o lê na hora, e o set de fábrica do item (`0x01E3957C`) só grava o byte |
| `b[0x15367]` | o estado da recepção: 0 e 1 sintoniza, 2 espera, 3 vigia, 4 recebendo, 5 MO (o `tbh` de `0x01E467A6`) |
| `b[0x15378]` | 1 = a dupla escuta está fora do lado em evidência |
| `b[0x1537A]` | os tiques que faltam para trocar: 50 sem sinal num lado e ela vai ao próximo |
| `b[0x15E04]` | o lado em evidência (0 A, 1 B) |
| `0x01E48220` | a ida ao outro lado: copia a sombra do "outro" para a "corrente" (canal cru `0x15E6C` → `0x15E44`, 20 B; VFO cru `0x15EC8` → `0x15E80`, 36 B; modo `b[0x15E14]` → `b[0x15E12]`; canal `h[0x15E40]` → `h[0x15E3C]`; zona `b[0x15E17]` → `b[0x15E15]`), põe `b[0x15378] = 1` e decodifica (`0x01E3900A`, chamada em `0x01E4826E`) com o lado em evidência invertido em volta da chamada. A sintonia lê o que foi decodificado |
| `0x01E481C6` | a volta: `b[0x15378] = 0` e `0x01E3FD9E` (a sombra do lado em evidência → corrente, e decodifica), chamada em `0x01E481CC` |
| `0x01E3FDE4` | desarma a dupla escuta no lado em evidência. A transmissão a chama antes (`0x01E41022`), e por isso o TX sai sempre do lado em evidência |

Nada disso grava na flash, nem mexe no registro da tela (`0x14DC4` + lado × 31).

**O rodízio** (`gancho_volta_dw`, na chamada de `0x01E481CC`). No TRIPLE, voltando do outro lado,
a dupla escuta vai à terceira em vez de voltar ao lado em evidência: põe `b[0x15378]` de novo em
1, lê o canal cru da terceira da memória (20 B de canal × 32, como o carregador de canal de fábrica
`0x01E3A650` lê), marca canal no modo `b[0x15E12]` e no número `h[0x15E3C]`, e decodifica como a
ida. A decodificação grava a potência do lado invertido (`0x01E38F34`, com `b[0x153A1] = 165`), e o
gancho devolve a que estava. Na volta seguinte, a de fábrica restaura o lado em evidência. O ciclo
é A → B → C → A, cada um com os 50 tiques. A terceira é a C, ou o B quando a C está no lado B. A
ida (`gancho_troca_dw`, na chamada de `0x01E4826E`) só marca que não está na terceira e decodifica.

O estado do rodízio fica em `b[0x14BD0]` (2 = na terceira), o `0x9024` do bloco de ajustes, que no
RT-900 BT é o "Single Mode" e que este firmware não usa: fora as cópias do bloco (gravar ajustes,
padrão, partida e cabo), nada o lê nem o grava, conferido no desmontado inteiro. Gravar ajustes o
leva junto para o chip de dados, e um upload do CHIRP o sobrescreve: os dois só mudam quem vem
primeiro no rodízio.

**A tecla A/B** é o código 18 sem dígitos: o caso 18 do `tbh` das ações (`0x01E4BE28`) vai a
`0x01E4CC10` e a `0x01E4D44A`, que faz `r0 = 1` e chama a troca de lados de fábrica (`0x01E40E52`)
em `0x01E4D44C`. Depois da chamada o trecho só chama `0x01E3AC52`, que escreve o r0 antes de ler.
O `gancho_ab` entra no lugar:

- A → B: a troca de fábrica;
- B → C (TRIPLE, com o B num canal e a C num canal gravado): guarda o canal do B no registro e põe o
  da C no lado B pelo caminho das setas, `0x01E40B9E(0, 1)`. Ele copia o canal para `h[0x15E3E]`,
  limpa os dígitos (`0x01E3AC52`), carrega o canal (`0x01E3A650`: o registro do flash, a potência
  `b[0x15E30 + lado]`, a sombra do lado em evidência, a decodificação, o registro da tela e o
  silêncio) e grava o canal do lado e o log da flash em `0xE000` (`0x01E3A42A`). Ele **não
  redesenha**: quem o chama é que redesenha (a seta em `0x01E453E0`, a digitação do número por
  `0x01E41486`, o retorno à tela principal em `0x01E4BDBE` com `0x01E3C290`). O gancho chama
  `0x01E3C290`, que limpa e refaz a barra e a tela inteira (`0x01E3C132(0)`), como a troca de
  fábrica faz no fim (`0x01E40EF4`). Sem isso, na v44, a tela ficava no B até a próxima seta;
- C → A: guarda o canal em que a C ficou (as setas e a digitação a mudam como a qualquer lado),
  devolve o B ao lado B pelo mesmo caminho e faz a troca de fábrica, que redesenha.

Desde a v54 não há o item CH-C, e no TRIPLE a tecla sempre chega à C: com o canal dela vazio (apagado,
ou nunca escolhido), `c_alcancavel` a leva ao próximo canal que existe, pelo número do canal (o
próximo de fábrica, `0x01E3C4C0`, conta dentro da zona no modo zona), e sem nenhum canal a C vai em VFO.

A troca de lados de fábrica (`0x01E40E52`) desarma a dupla escuta, inverte `b[0x15E04]`, troca as
sombras dos dois lados, decodifica, refaz o registro da tela (`0x01E39128`) e a barra
(`0x01E3B05C`), grava os ajustes (`0x01E3AB36`, com r0 ≠ 0), redesenha (`0x01E3C290`) e silencia
(`0x01E39F20`).

**O registro do WATCH** fica num setor só dele, `0xD2000`, logo depois dos 16 bancos, com 14 bytes:

| Bytes | Campo |
|---|---|
| 0–3 | a marca `WTC1` |
| 4 | o modo: 0 DUAL, 1 SINGLE, 2 TRIPLE |
| 5 | o MDF-C: 0 nome, 1 frequência, 2 número |
| 6–7 | o canal da C (0 a 959) |
| 8 | 1 = a C está no lado B |
| 9 | desde a v49: bit 0 = a C em VFO; bit 1 = o B guardado em VFO (até a v48, reservado e 0) |
| 10–11 | o canal do B, guardado enquanto a C está no lado B |
| 12–13 | a soma dos bytes 0 a 11, a mesma dos bancos |

Sem registro válido (marca ou soma errada), o rádio fica em DUAL. A v43 tinha 10 bytes, sem os
campos 8 a 11, e o registro dela deixou de valer na v44. A tela B lê o registro a cada desenho.
Desde a v46 a janela de gravação do cabo o inclui, e o CHIRP grava o WATCH, o CH-C e o MDF-C. O
item CH-C saiu do menu na v54; o canal da C continua no registro, e o CHIRP ainda o grava.

**O VFO C (v49).** A C ganha modo (VFO ou canal) e VFO, como o A e o B. Os VFOs ficam no setor
`0xD3000` (`struct vfc`, "VFC1", 70 B: o da C, o do B guardado e a soma), no formato do registro
de VFO de cada lado (`0x14E42` o do A, `0x14E62` o do B, os 32 B do log `0x8000`). O estado de cada
lado, que a troca de fábrica mostra, é por "em evidência" e "outro", e não por A e B:

| O quê | corrente | em evidência | outro |
|---|---|---|---|
| modo (0 VFO, 1 canal) | `b[0x15E12]` | `b[0x15E13]` | `b[0x15E14]` |
| canal | `h[0x15E3C]` | `h[0x15E3E]` | `h[0x15E40]` |
| zona | `b[0x15E15]` | `b[0x15E16]` | `b[0x15E17]` |
| VFO cru, 36 B | `0x15E80` | `0x15EA4` | `0x15EC8` |
| canal cru, 20 B | `0x15E44` | `0x15E58` | `0x15E6C` |

O que é guardado é por A e B: o modo de cada lado num nibble de `b[0x14B86]` (o `0x901A` dos
ajustes, 1 = canal), o canal de cada lado em `h[0x15E0C + lado × 4]` e o registro de VFO.
`0x01E3A4FE(lado)` copia os 32 B do VFO corrente para o registro e, se mudou, grava o log.
`0x01E3A812` (a rotina da tecla VFO/MR, que só inverte o nibble e a chama) remonta os dois lados a
partir do que está guardado: a partida de cada lado (`0x01E3A486` o A, `0x01E3A796` o B) e
`0x01E3A700`, que em canal grava o canal do lado e o log (`0x01E3A42A`) e carrega pelo carregador
de fábrica (`0x01E3A650`, que em VFO copia os 32 B do registro). A tecla A/B do B para a C troca
o que está guardado no lado B pelo da C e chama essa remontagem; da C para o A faz o contrário e a
troca de fábrica. No rodízio, a C em VFO entra com os 32 B dela no VFO corrente e o modo 0.

**A regra do TDR**, do dono: no SINGLE a dupla escuta fica desligada, e só a frequência mostrada
recebe. O WATCH em SINGLE zera o TDR, o set do item TDR (o 7, `tdr_grava` no lugar de
`0x01E3957C`) o mantém em 0, e a partida o zera de novo. No DUAL e no TRIPLE, ligada escuta todas,
e desligada só a que está em evidência. Na barra de cima, a escuta ligada aparece como **DW** no DUAL e
**TW** no TRIPLE (até a v82, DW nos dois; da v83 à v141, DR e TR).

**Só o A no SINGLE (v78)**, a pedido do dono: o SINGLE mostra e escuta sempre o A, e a tecla A/B não leva
ao B nem à C. Até a v77 ela trocava os lados também no SINGLE, e a tela passava a mostrar o B.

- **A tecla A/B** (`gancho_ab`): no SINGLE, com o A em evidência, não faz nada; com o B ou a C (o WATCH
  posto em SINGLE fora do A), volta ao A pelos caminhos B → A e C → A de sempre.
- **O WATCH posto em SINGLE** com o B ou a C em evidência volta ao A quando o menu fecha. O set do item
  roda com o menu aberto, e nenhum chamador de fábrica da troca de lados (`0x01E40E52`: a tecla A/B, o
  PTT, o fim da TX e a TX recusada) roda assim. A saída do menu (`0x01E3C29C`), por onde passam os 11
  caminhos que o fecham (teclas, PTT, laço do sinal e partida), zera o modo de tela (`0x01E3C322..`) e
  chama a limpeza dos dígitos (`0x01E3AC52`) em `0x01E3C33A`, antes de redesenhar. Essa chamada passa pelo
  `gancho_menu_fecha`: ele limpa os dígitos e, no SINGLE fora do A, devolve o B ao lado B se a C estava
  nele e faz a troca de fábrica, que redesenha (a saída redesenha de novo).
- **A pilha.** A interface e o laço do sinal, que fecham o menu, já estão no limite de fábrica (740 e
  620 B). A troca chamada de dentro de uma rotina os passava em 36 B (o registro do WATCH na pilha) e,
  só com o `rets`, em 4. Por isso a decisão fica em C (`menu_fecha_decide`), e o gancho, em assembly,
  desempilha o `rets` e salta para a troca: o caminho fica o da troca de fábrica, e as três raízes
  ficam em 740, 620 e 696 B. O compilador não faz o salto de cauda numa chamada condicional.

Um rádio que já estava no SINGLE com o B em evidência liga no B: a primeira tecla A/B, ou o menu
aberto e fechado, o leva ao A.

**O TX-A/B/C (v50).** O TX-A/B de fábrica (item 44, `b[0x14B7F]`: 0 OFF, 1 A, 2 B) escolhe o lado do
PTT e só vale com a escuta ligada. A ida do PTT (`0x01E43E8A`) testa o TDR (`0x01E43F86`), lê o
byte (`0x01E43F92`) e, se o lado (valor − 1) não está em evidência, troca os lados
(`0x01E40E52(0)`, sem gravar) e marca `b[0x15384] = 1`, que no fim da TX (`0x01E473DC`) e na TX
recusada (`0x01E411A6`) faz a destroca; a partida zera a marca (`0x01E56B3A`). Um trecho anterior
da mesma rotina faz o mesmo com o lado do PTT apertado (`b[0x15383]`), e esse ganha. O get e o set
do item só copiam o byte, e nada mais o lê. Com o C (3), a conta de fábrica trocaria os lados a
cada PTT, então a leitura vira `call gancho_tx_abc` + nop:

| Com o TX-A/B/C em | No DUAL / SINGLE | No TRIPLE |
|---|---|---|
| OFF, A | como de fábrica | como de fábrica |
| B | como de fábrica | lado B, ou a terceira se a C está no lado B |
| C | nada (como OFF) | lado B se a C está nele, senão a terceira |

Desde a v201 ([seção 63](#63-o-ptt-do-rádio-no-tx-side-v201)) o gancho roda também com a escuta desligada, e desde a
v202 ([seção 64](#64-o-fallback-no-ptt-do-rádio-e-o-multi-watch-v202)) a vigia que não existe (o C no DUAL, e o B e o
C no SINGLE) cai no PTT do rádio.

A terceira fica em evidência enquanto o PTT está apertado, como o A e o B, e nada é gravado (v51;
na v50 a TX saía nela sem ela aparecer). `gancho_tx_abc` põe o lado B em evidência com a troca de
fábrica (`0x01E40E52(0)`) se o A estava nela, marca `b[0x15384]` com o bit 7 (e o 5, se trocou; só se
a marca estava zerada) e devolve 0. O início da TX (`0x01E41022`) desarma a dupla escuta
(`0x01E3FDE4`, em `0x01E410EA`) e depois lê a frequência de TX decodificada (`b[0x15341]`, escrita
pela decodificação `0x01E38DE6`); ali `gancho_tx_desarma` põe a terceira na corrente (`le_terceira`,
a mesma leitura do rodízio) e a decodifica sem inverter o lado, como o carregador de canal faz com o
lado em evidência (`0x01E3A650`). A TX tira a potência de `b[0x15E30 + lado em evidência]`
(`0x01E475A2`, gravada em `b[0x1299C]` por `0x01E43FCA`), e a decodificação só a escreve num caso
especial (`b[0x153A1] = 165`); a de um canal ou VFO é o nibble baixo do byte 14 do canal cru
(`0x15E52`) ou do 16 do VFO (`0x15E90`), como os carregadores de fábrica a tiram (`0x01E3A6D0`,
`0x01E3A682`). O gancho põe essa potência no lado B, guarda a dele nos bits 0..3 da marca com o bit
6, refaz o registro de tela do B com os dados da terceira (`0x01E39128`: as frequências e os tons
da decodificação e o nome lido do chip pelo canal corrente) e redesenha. As vagas do lado B (o
nibble de `b[0x14B86]`, `h[0x15E10]` e a sombra) não mudam. Com os bits 7 e 6, `watch_tela()`
inverte o `c_no_b` e dá o canal da terceira para o cartão (bits 16..30, com o bit 31), e
`terceira()` passa a ser a que saiu do lado B, lida dessas vagas (o VFO, da sombra do lado em
evidência, `0x15EA4`). As duas destrocas (`0x01E411AE` e `0x01E473EE`) passam por
`gancho_tx_volta`: com o bit 7, zeram a marca, devolvem a potência, a sombra do B à corrente
(`0x01E3FD9E`) e o registro de tela do B, e voltam ao A com a troca de fábrica se o bit 5 diz que
foi ela que o tirou; sem o bit 7, a destroca de fábrica.

**Conferido no build** (`conferir.py`): a `4r` confere os três pontos de troca byte a byte
(`0x01E4826E`, `0x01E481CC` e `0x01E4D44C`: a chamada de fábrica antes, a do gancho depois; desde a
v49, a da luz, `0x01E46578`; e desde a v50 os do TX-A/B/C: `0x01E410EA`, `0x01E411AE`, `0x01E473EE`
e a leitura trocada por chamada e nop em `0x01E43F92`); a `4b` confere o ponteiro da tabela do menu;
a pilha com os ganchos é a de fábrica nas três raízes.

## 19. O ganho do microfone e o MIC GAIN (v49)

**De fábrica.** O ganho do microfone fica nos 6 bits de baixo do registrador `0x7D` do chip de
rádio, escrito pela rotina de registrador `0x01E39D82(reg, valor)`. A partida escreve `0xE912` nele
(`0x01E566A4`; 18 nos bits de baixo), mas isso só vale até a primeira transmissão: a cada TX
(`0x01E477D8`), o firmware lê o registrador, troca os 6 bits de baixo por `b[0x706C]` e o grava de
volta. O `0x706C` é uma cópia da calibração de fábrica: a partida lê 16 B de `0xF210` do chip de
dados para lá (`0x01E561BE`..`0x01E561CC`). No rádio de teste o `0xF210` valia **30**. Nem o menu
nem o CHIRP de fábrica mexem nele (o CHIRP baixa a calibração, `0xF000..0xF24F`, e não a grava).

**A escala.** O firmware escreve 6 bits, e a folha de dados do BK4819 dá a sensibilidade do
microfone nos bits 4 a 0 (0 a 31, em degraus de 0,5 dB). Os outros registradores que o firmware
usa batem com esse chip (`0x36` amplificador, `0x43` filtro, `0x47`/`0x48` áudio, `0x71` scramble).
Nenhum texto do firmware diz o nome, e até a v58 não havia prova direta; a da v59 é a tabela que a
partida escreve no `0x09`, a do BK4819 do UV-K5 ([seção 22](#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59)).
Por isso o MIC GAIN não passa de 31. No rádio de teste, pelo cabo, o `0xF210` foi a 18
e depois a 31, e a diferença ouvida (18 → 31: "mudou bastante") combina com essa escala.

**O item MIC GAIN** (v49, logo depois do NOISE REDUCTION, no molde do TDR): HIGH, MID e LOW, que
põem **31, 25 e 19** em `b[0x706C]`. O nível fica em `b[0x14BDF]`, o `0x9033` do bloco de ajustes
(gravado com eles por `0x01E3AB36` e servido pelo cabo da RAM, seção 4). Nada no firmware lê ou
grava esse byte fora das cópias do bloco, conferido no desmontado inteiro. A tabela de ajustes
padrão o deixa em 171. Quem põe o ganho é o `aplica_mic`, chamado:

- na partida, pelo `gancho_partida`, que roda depois da cópia da calibração (todo caminho até ele
  passa por `0x01E561CC`): o MIC GAIN substitui o `0xF210`, que fica intacto no chip;
- no set do item (`mic_grava`): vale na próxima transmissão, sem desligar;
- no retorno aos ajustes de fábrica (`0x01E4842E`), que grava os ajustes com uma chamada em
  `0x01E4845A`, e no `W` do bloco `0x9000` pelo cabo, que termina num `goto` para a mesma gravação
  em `0x01E43A50` (só o ramo do `0x9000` chega ali, `0x01E439F2`). As duas passam pelo
  `gancho_ajustes`, que põe o ganho do nível novo e chama a gravação de fábrica (`0x01E3AB36` não
  lê registrador de entrada). Um upload do CHIRP vale na hora.

**Conferido no build** (`conferir.py`): a `4r` confere a chamada de `0x01E4845A` e o `goto` de
`0x01E43A50` byte a byte, os de fábrica antes e os do gancho depois. O `gancho_ajustes` usa 296 B de
pilha no ponto mais fundo, abaixo dos 740 B de fábrica da interface.

**O DEFAULT (v138).** Um quarto valor, o código 3: a calibração do próprio rádio, relida do `0xF210` do chip (a
cópia do `b[0x706C]` o MIC GAIN troca). Qualquer código fora da lista, como o 171 do RESET ou o 0xFF, também vale
DEFAULT, a pedido do dono. Na lista ele entra em ordem de valor entre os níveis, antes no empate: no rádio de teste,
HIGH 31, DEFAULT 30, MID 25, LOW 19. Como a posição muda de rádio para rádio, o item é um número com exibição própria,
como o CRYSTAL FINE: `mic_d` conta os níveis acima da calibração, `mic_le` e `mic_exibe` usam essa conta, e o
`mic_grava` guarda o código, não a posição. O CHIRP monta a mesma lista com a calibração da imagem. O `aplica_audio`,
que a tela MESSAGES chama com a pilha no limite, só escreve os níveis; o `LE_FLASH` do DEFAULT fica no `aplica_mic`.

## 20. A potência de TX

Mapeada a pedido do dono para saber se o H e o L ficam dentro dos limites. Até a v137 nada disso era mudado pelo
firmware modificado; desde a v138 há o teto do fim da seção.

- **O registrador.** `0x01E44526(bias)` escreve o `0x36` do chip de rádio: com bias 0 (o fim da TX,
  `0x01E44810`) põe 127; senão, `(bias << 8) | ganho`, com o ganho por nível na tabela
  `0x01E5BE4A` = {`0xFF` H, `0xD7` M, `0xE8` L}, indexada por `b[0x1299C] % 3` (0 H, 1 M, 2 L).
- **O bias** vem de tabelas de 16 B por faixa e nível, escolhidas na TX (`0x01E47800`..`0x01E478BA`)
  pela frequência, com ponteiros a partir de `0x01E5FB60`:

  | Faixa | Índice | Tabelas H, M, L na RAM |
  |---|---|---|
  | abaixo de 200 MHz | (MHz − 130) / 3, até 15 (abaixo de 130, 0) | `0x710C`, `0x711C`, `0x712C` |
  | 200 a 299 MHz | (MHz − 200) / 5, até 12 | `0x70DC`, `0x70EC`, `0x70FC` |
  | 300 a 399 MHz | abaixo de 350, 0; senão (MHz − 350) / 5 | `0x707C`, `0x708C`, `0x709C` |
  | 400 MHz ou mais | (MHz − 400) / 10, até 12 | `0x70AC`, `0x70BC`, `0x70CC` |

- **As tabelas são a calibração de fábrica**: a partida (`0x01E5609A` em diante) copia as linhas de
  16 B de `0xF000..0xF0BF` do chip de dados para a RAM (`0xF000` → `0x70AC`, `0xF010` → `0x710C`,
  `0xF020` → `0x70DC`, `0xF030` → `0x707C`, `0xF040` → `0x70BC`, `0xF050` → `0x711C`, `0xF060` →
  `0x70EC`, `0xF070` → `0x708C`, `0xF080` → `0x70CC`, `0xF090` → `0x712C`, `0xF0A0` → `0x70FC`,
  `0xF0B0` → `0x709C`).
- **No rádio de teste** (calibração lida pelo cabo): H entre 218 e 250, M entre 186 e 201, L entre
  158 e 166, num bias de 0 a 255 (255 só nos degraus que o índice nunca alcança). O firmware não
  sabe quantos watts isso dá: a saída em W depende do amplificador e só um wattímetro mede.
- **O teto (v138).** A pedido do dono, nenhum bias passa de 229, 90% de 255, em nenhuma potência: o `gancho_pa`
  entra na única chamada com o bias (`0x01E478BA`, para `0x01E44526`, o único escritor do `0x36`) e devolve
  `min(bias, 229)`. No rádio de teste só o H de UHF (250) e o de VHF (234 a 245) mudam. É o teto da tensão de
  polarização, não de watts: quanto cai na saída só um wattímetro diz.

## 21. O menu em pastas (v53 a v57)

O motor de menus (`0x01E489E0`) só conhece a tabela corrente, e o estado dele fica em `0x14BF4`:

| Endereço | O que é |
|---|---|
| `[0x14BF4]` | o ponteiro da tabela corrente |
| `b[0x14BF8]` | quantos itens ela tem |
| `b[0x14BF9]` | 1 = editando o item |
| `b[0x14BFA]`, `h[0x14BFC]` | o item; as setas escrevem os dois (`0x01E49F78`) |
| `h[0x14BFE]` | o número digitado (`0x01E4A2CE`) |
| `b[0x14C00]` | o tipo do item (o nibble baixo das flags) |
| `b[0x14C0C]` | o tempo do número: 15 a cada dígito, e o tique o desce (`0x01E4A326`) |

A entrada do menu (`0x01E4CBC4..0x01E4CBEC`), os menus rápidos (`0x01E4B3DC..0x01E4B402`) e as setas
(`0x01E49FA6..0x01E49FCC`) escrevem esses campos, e mudar de nível é escrevê-los do mesmo jeito:
recarregar o tempo de saída do menu (`0x01E484F8`), pôr a tabela, a conta, o item e o tipo, avisar o
item novo (`0x01E4851E`, que com o get nulo zera o valor e o cursor) e chamar o motor, que redesenha
(`menu_vai`, no `tela.c`).

**A tabela** (`menu_tabela`, 80 vagas de 28 B) traz primeiro os 13 grupos e depois os itens de cada
um, na ordem dos grupos, tudo em ordem alfabética: 68 vagas usadas. Cada grupo é um item de lista sem
get nem set (como o RESET), com a quantidade de itens no máximo e os nomes deles nas opções; o motor
monta as linhas com eles, e a tela B não as mostra nesse nível. O nível sai do ponteiro: a tabela dos
grupos é o nível 0; a do grupo g, o g + 1 (ela começa depois dos grupos e dos itens dos anteriores);
as duas do rádio, o `RADIO`; e qualquer outra (os menus rápidos) é `FORA`, que fica como de fábrica.

O `menu_textos` (512 B) leva o resto: no byte 0 a quantidade de grupos, no 1 a de posições da tabela,
a partir do 4 uma marca por posição (1 = sem valor no "L": RESET, MEMCH, DELCH e o CHANNEL dos BANKS;
2 = marcar vários: o BANK e o CHANNEL dos BANKS), e depois as listas de ponteiros e os nomes dos
grupos. O `montar.py` monta os dois a partir do `GRUPOS` e do `MENU_MARCAS`, e a `3b` do `conferir.py`
lê o que ficou gravado na imagem: os grupos e os itens em ordem alfabética, cada grupo uma lista sem
get nem set com os nomes dos itens dele, as marcas, e cada item de fábrica que fica e cada um dos
nossos uma vez só, dentro de um grupo. A quantidade de opções de um item de lista é um número à parte, no
item: as setas não passam dela, e uma opção além dela some do menu sem erro nenhum. A `3a` (v212) compara
as duas em todo item com lista nossa.

**Os ganchos:**

| Onde | Como | Gancho | O que faz |
|---|---|---|---|
| `0x01E4CBB2`, o ponteiro da tabela na entrada | "r5 = menu_tabela" vira "call menu_abre; r5 = r0" | `menu_abre` | a tabela dos grupos; se o menu foi fechado dentro de um grupo, reabre nele (a entrada lê o item de `[+6]` logo depois, `0x01E4CBCA`) |
| `0x01E4CBE8`, a contagem | constante | — | 13, os grupos |
| `0x01E4C924`, a chamada do OK (`0x01E49996`) | chamada trocada | `gancho_menu_ok` | nos grupos, abre o grupo no primeiro item; no VERSION, abre só para ler; no resto, o OK de fábrica, que abre o item editando |
| `0x01E4B9FA`, a chamada dos números (`0x01E4A0FE`) | chamada trocada | `gancho_menu_digito` | fora da edição, vai ao item de mesmo número, contando de 1 (o de fábrica conta de 0, `0x01E4A2DA`); dois dígitos antes do tempo acabar fazem um número só, como no de fábrica (`0x01E4A274..0x01E4A2CE`); com o VERSION aberto, nada |
| `0x01E4D54A`, o EXIT fora da edição ("r0 = 349", que começa a saída) | desvio no meio | `desvio_menu_sai` → `b_menu_sai` | dentro de um grupo, volta aos grupos e segue para o bipe do EXIT (`0x01E4D59A`); nos grupos e no rádio, a saída de fábrica |
| `0x01E49A86`, o OK editando depois do set ("r0 = 3303", que fecha a edição) | desvio no meio | `desvio_menu_marca` → `b_menu_marca` | nos itens de marcar vários, zera o estado da recepção (`b[0x15367]`, como o de fábrica) e segue para o redesenho e a volta (`0x01E49C7C`) sem fechar a edição |

O desvio no meio (`DESVIO_MEIO`, no `tela.c`) é o desvio de sempre com mais uma saída: quando o
gancho resolve, ele não volta para depois dos bytes cobertos, e sim para um ponto adiante da rotina,
onde o caminho de fábrica também passa (o bipe do EXIT, o redesenho do OK), com a mesma pilha. A `4t`
confere os dois byte a byte.

**O VERSION** (tipo 8) o OK de fábrica não abre: `0x01E49A2E` só toca a voz, que não há mais. O
gancho liga a edição, que a tela B desenha sem cursor; o OK e os números não fazem nada com ele
aberto, e o EXIT de fábrica o fecha (cancela a edição, `0x01E4D500`).

**O VERSION vazio (até a v170).** Editando, o motor desenha as linhas a partir de `h[0x14BFC]`, que ele copia para
`h[0x14C18]` (`0x01E48A0C`); fora da edição, esse campo é o número do item na pasta, e o OK de fábrica o troca pelo valor
antes de abrir (`0x01E49BB6`). O gancho do VERSION não passava por ali: com ele no 5º item do SYSTEM, as linhas
começavam na 4, e a exibição dele (`0x01E3D006`) só tem duas, que o motor só pede abaixo do máximo (`h[0x14C0E]`, posto
pelo `ITEM_MUDOU` ao andar na pasta, `0x01E48588`; `0x01E48BDE`). Só a seta, ao dar a volta e zerar o valor e o cursor
(`0x01E49FD4`), trazia o firmware e o hardware. Desde a v171 o gancho zera o valor antes do motor, e o EXIT continua
voltando ao item, porque devolve o número dele de `b[0x14BFA]` (`0x01E4D510`).

**O menu do rádio** (v56) é o mesmo motor, no modo de menu: a entrada (`0x01E49000`) põe uma de duas
tabelas de fábrica, `0x01E61168` (FM e AM) ou `0x01E6137C` (SSB e CW, 532 B adiante, `0x01E49026`), e
a conta da banda vem de `0x01E3DE36` (FM 2, AM 5, SSB e CW 6). O item de memória tem `0x20` nas
flags: o título é montado por função (`0x01E3D20E`, o prefixo da banda e `MEMCH`), e a tela B o monta
igual. Os números contam de 1, como no principal; o OK e o EXIT ficam os de fábrica. Desde a v176 ele tem duas pastas, como o principal ([seção 44](#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)).

**A pilha.** A janela de pasta é desenhada pelo envio do título, no fundo do motor de menus. Com os
dois textos da janela em 28 B cada, a interface ia a 744 B (v56), 4 acima da de fábrica; eles ficaram
com 12 e 20 B, e as três raízes voltaram aos 740, 620 e 696 B de fábrica.

**O EXIT nos itens de texto (v139).** O `get` do item roda a cada troca de item fora da edição (`0x01E4851E`, `call r1`
em `0x01E485CA`), então o de um item de texto roda na lista, com o item só marcado.
O de fábrica (`0x01E3C732`) e o `nome_le` preparam o texto e o tamanho e deixam o cursor (`b[0x14A37]`) como está; o
`aprs_texto_le` e o `morse_msg_le` passam pelo `editor_abre`, que o põe no fim do texto. Só que o EXIT de fábrica
(`0x01E4C7A0`) olha o tipo do item, 7, e não se a edição está aberta (`b[0x14BF9]`): com o cursor fora de 0 ele apaga a
letra atrás dele (`0x01E4D486`) e só com o cursor em 0 segue a saída (`0x01E4D4F4`). Na lista, cada toque tirava uma
letra da cópia do editor, sem nada na tela: o CALLSIGN de 6 letras pedia 7 EXIT. O texto gravado nunca mudou, porque
a cópia vem do chip a cada desenho. O `desvio_exit_apaga`, em `0x01E4D48A`, manda para a saída quando a edição não
está aberta, e isso cobre o CALLSIGN, o TO, o MESSAGE do MORSE e um cursor que sobre de outra edição no CH-NAME e no
NAME. As setas e os dígitos já olhavam a edição (`0x01E49F7C`, `gancho_menu_digito`).

## 22. A pasta MIC, o CRYSTAL FINE e o menu recebendo (v59)

**O chip de rádio é um BK4819.** Os 16 valores que a partida escreve no registrador `0x09`
(`0x01E566C0..0x01E56766`, de `0x006F` a `0xF09F`) são, um a um, os da inicialização do BK4819 no
UV-K5, e o `0x43` da largura de banda (`0x01E4416E`: `0x3028` no largo, `0x4008` no estreito; a escolha é o
bit 6 do byte 15 do canal, o `narrow` do CHIRP, que a decodificação `0x01E3900C` põe em `b[0x15E2A]`) bate
com o desenho dos bits dele. Toda escrita no chip passa por `0x01E39D82(reg, valor)`: são 154 pontos,
contando os `goto` de cauda (só os `call` dão 138). A leitura é `0x01E407C0(reg)`, que manda o
registrador com o bit 7 ligado.

**O compressor de TX** vem configurado e desligado. A partida põe `0xAA00` no `0x29` (`0x01E56602`:
razão 2:1 nos bits 15:14, ponto de 0 dB 84) e `0x0B40` no `0x28` (`0x01E565F8`: o expansor do RX, com
a razão 0, desligado), mas nada liga o bit 3 do `0x31`, que liga os dois. As escritas do `0x31` leem,
mudam o bit 0 (o AM, e não o NR, como dizia até a v78: `0x01E44078`, `0x01E440A2`, `0x01E4B0B8`,
`0x01E4B0DE`, [seção 25](#25-a-pasta-audio-o-expander-e-a-noise-gate-e-o-que-é-a-nr-v79)) ou o 1 (o scramble:
`0x01E4090E`, `0x01E4092A`, `0x01E4094A`) e gravam; o espectro guarda e devolve o `0x31` inteiro, com
mais dez (`0x01E3FEE4`, a lista de `0x01E5FF7B`: `0x13`, `0x30`, `0x31`, `0x37`, `0x3D`, `0x40`, `0x43`,
`0x47`, `0x48`, `0x7D`, `0x7E`). O bit posto por nós fica. **O AGC do microfone** é o bit 15 do `0x19`
(1 desliga), que só a partida escreve, com `0x1041` (`0x01E565EE`): ligado. Os registradores só voltam
ao padrão no reset da partida (`0x00`, `0x01E5653C`), na carga `0x01E56084`, que roda uma vez
(`0x01E56CB6`), antes do gancho da partida.

**A pasta MIC** junta COMPRESSOR (OFF, LOW, MID e HIGH: 1,33:1, 2:1 e 4:1 nos bits 15:14 do `0x29`, o
resto como a partida deixa; OFF devolve o `0xAA00` e desliga o bit 3), MIC AGC (ON e OFF) e o MIC
GAIN, que sai do TX. Os níveis ficam no `0x9035` e no `0x9036` dos ajustes (`b[0x14BE1]` e
`b[0x14BE2]`), que o firmware não usa: nenhuma instrução os lê nem grava fora das cópias do bloco,
conferido no desmontado inteiro (constante, base `0x14680` com deslocamento, meia palavra e palavra).
A gravação dos ajustes (`0x01E3AB36`) leva 39 B a partir de `0x14BCC`, então eles vão para o chip de
dados com os outros, e o cabo serve e recebe os 64 B do bloco da RAM ([seção 4](#4-protocolo-do-cabo)).
O padrão de fábrica (`0x01E4842E`) copia 39 B de `0x01E603C3`, mas a tabela acaba antes e segue com
o texto em chinês que vem depois: ficam 197 e 181, que valem OFF e ON, os de fábrica. O `aplica_mic`
põe os três na partida (no `gancho_partida`, depois do reset do chip), no set de cada item e quando
os ajustes mudam por fora do menu (`gancho_ajustes`: o upload do CHIRP e o RESET).

**O cristal.** Toda sintonia passa por `0x01E440CE(freq)`, com a frequência em 10 Hz: ela soma a
correção da calibração e grava o `0x38` e o `0x39`. Só o espectro escreve os dois direto
(`0x01E4AF1E`). A correção vem dos bytes 10 a 13 do bloco `0xF210`, que a partida copia para
`0x7076..0x7079` (`0x01E561BE`):

| Byte | RAM | O que é |
|---|---|---|
| `0xF21A` | `b[0x7076]` | índice grosso, de 0 a 16, na tabela `0x01E602E0` = {40, 35, …, 5, 0, 5, …, 40} décimos de ppm, negativos até o 8; 17 ou mais vale 8, o zero (e é regravado como 8) |
| `0xF21B` | `b[0x7077]` | `0xA0` = usa o fino no lugar do índice |
| `0xF21C`, `0xF21D` | `0x7078` | o fino, 16 bits com sinal: soma `freq / 100 × valor / 435500`, ou seja, 10 Hz por unidade em 435,5 MHz, proporcional à frequência |

No rádio de teste (calibração lida pelo cabo em 26/10) o índice é 8 e a marca `0xFF`: nenhuma
correção de fábrica.

**O CRYSTAL FINE** (pasta CALIBRATION) soma um ajuste ao que a fábrica gravou: de −2000 a +2000 Hz em
435,5 MHz, de 10 em 10 (401 linhas, um número com exibição própria, como o BANK). +2000 Hz são
4,6 ppm, e em 520 MHz dão 2,4 kHz, dentro do canal de 12,5 kHz; a faixa grossa de fábrica é ±4 ppm.
Com o ajuste diferente de 0, o `aplica_cristal` põe a marca e, no fino, o ajuste mais o de fábrica (o
fino dela, ou o índice convertido: 0,5 ppm = 21,775 unidades, arredondado); com 0, os quatro bytes de
fábrica voltam como estavam, relidos do chip de dados. O ajuste fica no `0x9037` e no `0x9038`
(`b[0x14BE3]`, 16 bits com sinal), livres como os da pasta MIC; o padrão de fábrica deixa `0xC4C0`,
fora da faixa, que vale 0. Vale na próxima sintonia, e o OK do menu a pede: depois do set o firmware
zera o estado da recepção (`0x01E49A86`). Com o item aberto, os números digitados não fazem nada
(`gancho_menu_digito`): escolheriam a linha do número, de −2000 Hz em diante.

**A pasta de um item só.** No EXIT editando, depois de cancelar a edição, `r0 = 1400` (`0x01E4D53C`)
lê a quantidade de itens da tabela, e com 1 o menu fecha inteiro (`0x01E4D566`, para `0x01E3C29C`),
como num menu rápido de um item; com mais, segue ao bipe do EXIT (`0x01E4D59A`). O `desvio_menu_um`
entra ali: num grupo segue sempre ao bipe, e a lista do grupo fica, também no CALIBRATION. Nada
desvia para os bytes cobertos, e o r0 é escrito em `0x01E4D59A` antes de ser lido.

**O menu recebendo.** Com o menu aberto, ao receber, aparecia por cima da janela de pasta o bloco de
fábrica do lado em evidência: o selo dela (que só conhece A e B: a C saía B), o nome e o número do
canal. O laço do sinal chama a tela inteira de fábrica (`0x01E3C132`, por `0x01E44812`), e só três
rotinas pintam o bloco e o complemento (`0x01E3BD04` e `0x01E3C06E`): ela, a do lado em evidência
(`0x01E453E0`) e a de um lado (`0x01E413BE`). As três têm desvio nosso; o da última já não desenhava
no menu, e os outros devolviam o desenho à de fábrica fora da tela principal (`layout()` em 0), onde
ela pinta na geometria do A compacto, por cima do título e da primeira linha da janela. Desde a v59,
`b_tela`, `b_evidencia` e `b_digitando` não desenham nada no modo de tela 1, e `b_tela` zera o estado
de TX como a de fábrica (só com 0: com 1, a tela de um VFO, `0x01E3C152` pula `0x01E3C1D4`). A saída do
menu (`0x01E3C29C`) zera o modo de tela (`0x01E3C322`) antes de redesenhar (`0x01E3C33E`), então a tela
principal volta inteira. O menu não fecha ao receber: a passagem para "recebendo"
(`0x01E47D98..0x01E47E38`) não mexe no modo de tela.

No lugar, a barra de cima mostra quem recebe: `● RX`, o selo da letra (`LETRA()`, então a C sai C) e o
texto que o MDF daquele lado pede, cortado antes da tensão, no lugar dos ícones (VOX, DW, MO, NR, a
nota, o Bluetooth e o cadeado), que voltam quando o sinal some. Quem recebe é sempre o lado em
evidência: a entrada do menu desarma a dupla escuta (`0x01E4CBBC`, para `0x01E3FDE4`) e o laço do sinal
só a arma no modo de tela 0 (`0x01E47C10`: `b[0x15379]`, o modo e `b[0x14950]` têm de estar zerados).
O lado que chega ao medidor no menu é sempre o A (`0x01E452E8`), e por isso o indicador não o usa. A
dupla escuta parada no menu é escolha de fábrica e ficou: a ida dela ao outro lado troca o canal
"corrente", que é o que os itens do menu leem e gravam.

**Outras calibrações mapeadas (só leitura).** O `0xF0C0` e o `0xF0D0` são os limiares de abrir e de
fechar do squelch por nível (10 B cada, para `0x7052` e `0x705F`, lidos em `0x01E4762C` e
`0x01E476A6`); o `0xF0E0`, o `0xF0F0` e o `0xF110` são correções por faixa lidas no mesmo caminho
(`0x01E4765E`, `0x01E47AE4` e `0x01E4769A`), e o `0xF100` vai para `0x1496C`, sem leitor conferido. O
`0xF211` (`b[0x706D]`) é o nível do subtom, posto nos bits 6:0 do `0x51` (`0x01E441A6`, `0x01E443C8`); no
rádio de teste, 70.

**Conferido no build:** a `3b` aceita grupo de um item, e a `4t` confere o `desvio_menu_um` byte a
byte. A pilha é a de fábrica nas três raízes (740, 620 e 696 B), e os get, set e exibe novos, medidos
no ponto da chamada, ficam em até 320 B.

## 23. A luz da tela por PWM (v60, diagnóstico)

**O pino.** A luz é o PB7 (pino 23). `0x01E001BA(pino)` devolve a base da porta pela tabela de
`0x01E006D0` (`0x1E5000`, `0x1E5040`, `0x1E5080`, `0x1E50C0`: as `JL_PORTA..D` do SDK da JieLi), e a
rotina da luz (`0x01E394D6`) só liga e desliga o bit 7 do OUT da porta B e grava a marca `b[0x15386]`.
Ela é chamada ao acender pelo ABR (`0x01E3951C`, que a chama em `0x01E39552`), ao apagar no laço do
sinal (`0x01E46578`, onde entra o `gancho_luz` da v49) e duas vezes na partida, que acende o logo
(`0x01E55FB0`, `0x01E5607E`). Fora da partida, só ela mexe no pino: a iniciação da placa
(`0x01E5483E`) e o `main` do SDK (`0x01E53D2E`) configuram o pino antes do gancho da partida.

**O PWM.** Os temporizadores do BR23 ficam em `0x1E0400`, `0x1E0500`, `0x1E0600` e `0x1E0700` (CON,
CNT, PRD e PWM): o TIMER0 faz as esperas, o TIMER1 é o tique de 2 ms (`0x01E3E44C`), e o TIMER2 não
aparece no app.bin. O PB7 não é pino fixo de PWM (os do SDK são PA05, PA12, PB03 e PB05), e o caminho
é o canal de saída 2, que leva o `CH2_T2_PWM_OUT` (46, `0x2E`). O firmware tem a rotina que liga um
canal, o `gpio_output_channle` do SDK em `0x01E4370A(pino, fonte)`: grupo = fonte >> 4, a fonte & 0xF
nos bits 11:8 do CON1 do IOMAP (`0x1E511C`) no CH0 ou nos bits 23:20 e 27:24 do CON3 (`0x1E5124`) no
CH1 e no CH2, e o pino com PU = PD = 1 e {OUT, DIE} = {0, 0}, {0, 1} ou {1, 0}. O `luz_inicia`, no fim
do gancho da partida, configura o TIMER2 como o `timer_pwm_init` do SDK (CON = `0x18`: o cristal de
24 MHz e /4; PRD = 240, 25 kHz, fora do áudio; o PWM = 60, 25%, com a luz acesa; CNT = 0; CON |= 1) e
liga o canal (23, `0x2E`). Sem o bit 8 do CON, que leva o PWM ao pino fixo do TIMER2 (o PB3, que não
é o da luz): o SDK também não o liga no caminho pelo canal.

**A rotina da luz trocada.** Com o pino no canal, o OUT escolhe o canal, e a rotina de fábrica, ao
apagar, passaria o pino para o CH0. O `desvio_luz` entra nela (8 bytes: `[--sp] = rets; r1 = 83584`,
nada desvia para dentro deles): com o TIMER2 contando, grava a marca como ela e põe o ciclo em 60 ou em
0; antes disso (a luz do logo), deixa a de fábrica rodar.

**O CH2 e as seriais.** A rotina do canal só tem dois chamadores. O cabo, na partida (`0x01E55AF4`, a
configuração de `0x01E5FCB6` = {62, 61, 0, 17}), é a UART1 no CH1. A abertura genérica (`0x01E6A974`,
pelo `0x01E4381A`, na troca para o modo de atualização em `0x01E4C096` e em `0x01E54A92`) pega a
primeira serial livre (o bit 0 do CON0 de `0x1E2000`, `0x1E2100` e `0x1E2200`, `0x01E6A94C`): a UART0
no CH0, a UART1 no CH1 e a UART2 no CH2. A UART0 pode vir ligada do carregador (o `main` a testa em
`0x01E53E5C` para as mensagens), então o CH2 só seria tomado com o cabo e ela ocupados. O
`luz_inicia` não liga o PWM com a UART2 ligada, para não tirar o canal de uma serial; se ela for
ligada depois, o pino só repete o TX dela enquanto durar.

**O que só o rádio responde:** se a luz escurece sem piscar a 25 kHz, se há zumbido no RX ou no TX, e
o comportamento no ABR, no SAVE e na volta do modo de gravação. O pior caso é a luz ficar cheia (o
pino fora do canal volta a ser saída com OUT = 1) ou apagada até gravar outra versão; nada disso toca
a partida antes do gancho dela nem o modo de gravação.

**Conferido no build:** a `4m` confere o `desvio_luz` byte a byte com os outros 22, e a pilha é a de
fábrica nas três raízes (o desvio pesa 28 B onde a luz é chamada).

**O item BRIGHTNESS (v61).** O diagnóstico funcionou no rádio: a luz ficou mais fraca, sem piscar e sem
ruído no RX nem no TX. O nível fixo virou o item BRIGHTNESS da pasta DISPLAY: 100%, 60%, 35%, 20% e
10% (os ciclos 240, 144, 84, 48 e 24 de 240), no `0x9039` dos ajustes (`b[0x14BE5]`; fora da faixa,
como o RESET de fábrica o deixa, vale 100%). O `luz_ciclo` lê o nível; o `luz_inicia` e o `b_luz` o
usam, e o `luz_aplica` o põe na hora, no set do item e no `gancho_ajustes`, com a marca da luz como
está. O `0x9039` é livre pela mesma varredura dos bytes da v59, refeita por script e validada no byte
do NOISE REDUCTION ([seção 22](#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59)).

**Sem PWM a 100% e apagada (v62).** Com a v60, o dono viu ruído num Baofeng encostado (e às vezes no
próprio rádio), que sumia com a luz apagada: cada borda do PWM espalha um pouco de RF. O `luz_poe`
leva o pino ao canal só com a luz acesa abaixo de 100% (o canal liga uma vez, enquanto o PD do PB7
estiver em 0); a 100% e apagada, o pino sai do canal e volta a ser saída comum, com o PD em 0, o DIE
em 1 e o OUT, como a iniciação da placa o deixa (`0x01E54844..0x01E54854`), sem borda nenhuma. O TIMER2
fica contando sem pino. Com a UART2 ligada, o nível escurecido fica em 100%.

**A correção do indicador de recepção no menu (v62).** O indicador da v59
([seção 22](#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59)) contava com o medidor, mas no rádio
ele não aparecia: o laço do sinal só chama o medidor nos modos de tela 0 e 3 (`0x01E46216`, na rotina
do nível do sinal), e o fim da recepção não passa por ele. A rotina do nível (`0x01E46166`) é chamada
em qualquer modo: o laço tem um contador rápido (`b[0x14612]`, de 0 a 9 a cada volta) e um lento
(`b[0x14614]`, que anda a cada 10), e na volta em que o rápido dá 0 o lento escolhe a tarefa (o `tbh` de
`0x01E46A38`); o 3 e o 8 vão a ela (`0x01E46C7A`), ou seja, a cada 50 voltas. O `desvio_sinal` entra na
entrada dela (8 bytes, `[--sp] = {rets, r7-r4}; r5 = 83584`; nada desvia para dentro deles): fora do
menu, a de fábrica; no menu, no lugar dela (que ali só leria o RSSI e o nível guardado em `b[0x7031]`),
compara o estado da recepção (`b[0x15367]` = 4) com o que a barra mostra, guardado no mesmo
`b[0x7031]` (0xFE recebendo, 0xFF não), e redesenha a barra quando muda. O `le_estado` põe o RX no
menu pelo mesmo estado, então toda barra desenhada ali (a bateria, o cadeado) concorda. Nos modos 0 e
3 nenhum nível (0 a 4) é 0xFE, e a volta do menu redesenha o medidor como depois do 0xFF de fábrica.

**O fim da recepção no menu (v63).** Com a v62 o indicador aparecia e não sumia: no menu o estado da
recepção não sai do 4 quando a portadora cai (do estado 4, o código do laço não chega a nenhuma
escrita do estado; a volta para a espera acontece dentro de rotinas chamadas). O indicador passou a
exigir também o pedido do amplificador da recepção: `0x01E39E2C(n)` (o `PEDE_AMPLI`) guarda um byte por
pedido a partir de `0x129D2` (1 e 2 o primeiro, 3 e 4 o segundo, 5 e 6 o terceiro, ...: liga e solta,
pelo `tbb` de `0x01E39E3A`) e liga o amplificador com o OU deles. O da recepção é `b[0x129D4]`: a entrada
da recepção o liga (`0x01E47E1A`, fora do scan QT) antes de pôr o estado em 4, e o sinal que cai o solta
(`0x01E47A9E`), nos dois sem olhar o modo de tela. `RECEBENDO_MENU` = estado 4 e esse byte ligado,
usado pelo `b_sinal` e pelo `le_estado`.

**O indicador sem marca (v64).** O diagnóstico com `-DDIAG_RX` mostrou no rádio que a leitura do nível é
chamada perto de uma vez por segundo também depois da recepção, e que o estado e o pedido do amplificador
voltam na hora (recebendo `E4 A1`, depois `E3 A0`). O que falhava era a marca em `b[0x7031]`: o firmware a
zera por conta própria (`b[0x7031] = 255` em `0x01E45A70`, chamada pelo laço em `0x01E46F52`), e com ela
zerada o `b_sinal` achava a barra limpa. Agora ele redesenha a barra em toda chamada, no menu, sem marca; e o
`b[0x7031]` só é escrito pelo firmware.

**O teste das bordas (v66) e o LIGHT PWM (v67).** Para achar o que tira a interferência do PWM num
rádio encostado, a v66 trouxe dois itens de teste na pasta CALIBRATION. O **LIGHT DRIVE** trocava a força
de saída do pino: o bit do PB7 nos dois registradores depois do PD da porta B, `0x1E5058` e `0x1E505C`, o
HD0 e o HD do `JL_PORT` do SDK (os seis primeiros, OUT a PD, estão provados pelas rotinas de pino de
fábrica, `0x01E001D2` e vizinhas; estes dois não). No rádio, nenhuma combinação mudou nada na luz, e o
item saiu: ou a borda depende do transistor da luz, ou esses não são os registradores de força. O
**LIGHT PWM** troca o PRD do TIMER2, e com ele a frequência do PWM: a energia das bordas que cai num canal
de VHF/UHF é proporcional a ela. A 1 kHz o rádio encostado não ouviu interferência, e desde a v67 é o
padrão. A escolha fica no `0x903B` dos ajustes (`b[0x14BE7]`, livre pela mesma varredura da v59: de
`0x14BDF` a `0x14BEB` nenhum acesso de fábrica fora as cópias do bloco, conferida no `0x14BDE` do NOISE
REDUCTION), 0 = 1 kHz (PRD 6000), 1 = 5 kHz (1200), 2 = 25 kHz (240) e, desde a v68, 3 = 240 Hz (25000) e
4 = 580 Hz (10345), que o menu mostra em ordem de frequência; fora da faixa vale 240 Hz desde a v69 (1 kHz na v67 e na v68).
O dono ainda ouviu interferência a 1 kHz: nenhuma frequência a elimina (a energia que cai num canal só
diminui com ela), e as mais baixas eram para comparar. Em 240 Hz não houve interferência nem
cintilação, e desde a v69 é o padrão: o reset de fábrica deixa 189 no `0x903B` (o byte do texto que vem
depois da tabela `0x01E603C3`), fora da faixa, e os valores já gravados continuam os da v68. O ciclo de cada nível vai na mesma escala (`ciclo × PRD / 240`), e a partida, o set e os ajustes
pelo cabo a aplicam (`luz_aplica`).

## 24. Morse e APRS (v65)

Duas pastas novas, para mandar texto num padrão que qualquer rádio entende. O código está no
`firmware/src/mensagem.c`, inteiro na faixa dos decodificadores (`.livre`), sem `.data` nem `.bss`.

| Pasta | Item | O que faz |
|---|---|---|
| APRS | APRS CALLSIGN | o indicativo, até 6 letras (editor de texto) |
| APRS | APRS SSID | 0 (nenhum) a 15 |
| APRS | APRS TO | o destinatário da mensagem, até 9 (com o SSID depois do `-`); vazio = status |
| APRS | APRS MESSAGE | a mensagem, até 37 (até a v111: desde a v112, a caixa do # na tela MESSAGES) |
| APRS | APRS SEND | OK manda (ação, sem valor na pasta; até a v111: desde a v112, o OK da caixa) |
| APRS | APRS PATH | WIDE1-1, WIDE1-1,WIDE2-1 ou NONE |
| APRS | APRS RX | OK escuta: a tela dos pacotes recebidos, qualquer tecla sai (o MESSAGES desde a v112, [abaixo](#a-tela-messages-as-caixas-e-a-volta-v112)) |
| MORSE | MORSE MESSAGE | a mensagem, até 37 |
| MORSE | MORSE SEND | OK manda |
| MORSE | MORSE SPEED | 5 a 40 palavras por minuto (padrão 15) |
| MORSE | MORSE TONE | 400 a 1200 Hz, de 50 em 50 (padrão 700) |

**Onde fica gravado.** Dois setores próprios, livres no levantamento pelo cabo (seção 3), no formato dos
outros (marca, soma e a trava de só gravar em setor apagado ou que já seja nosso, `grava_registro`):
`0xD4000` "MRS1" (48 B: tamanho, wpm, tom em dezenas de Hz, o texto) e `0xD5000` "APR1" (64 B: os
tamanhos, o SSID, o caminho, o número da mensagem, o indicativo, o destinatário e o texto). Zerado vale o
padrão.

### O editor de texto a 37 caracteres

O editor é o do CH-NAME. O mapa da RAM em volta do texto (`0x14A3A`):

| Endereço | O que é |
|---|---|
| `b[0x14A35]` / `b[0x14A36]` | tamanho / máximo (o máximo é o mesmo byte do modo de digitação da tela principal) |
| `b[0x14A37]` | **o cursor**, a posição de inserção (`0x01E49666`, `0x01E49F24`, `0x01E4D4BA`). O `b[0x12A74]` que a v38 chamava de cursor é a contagem do pinyin |
| `b[0x14A38]` / `b[0x14A39]` | modo (1 ABC, 2 123) / marca 0xAA (a primeira tecla troca o texto todo) |
| `0x14A3A..0x14A49` | os 16 bytes de fábrica do texto (a limpeza `0x01E3AC52` zera `0x14A34..0x14A49`) |
| `0x14A4A..0x14A5F` | os 11 registradores do chip que o espectro guarda ao entrar (`0x01E4CF9C`) e devolve ao sair (`0x01E3FF0E`, só no modo 20) |
| `0x14A60..0x14A77` | a estrutura do sistema de arquivos da flash do SDK (`0x01E12F1C` e vizinhas): **não se toca** |

Daí os 37: o texto e o zero do fim vão até `0x14A5F`. A cópia do espectro é segura: o editor só existe
no menu (modo 1), e o despacho das teclas por modo (`0x01E4B988`) manda tudo do modo 20 ao tratador do
espectro (`0x01E4BFBE`), que não abre o menu; o modo 1 só é gravado pela entrada do menu na tela
principal. O editor nunca fica aberto entre o espectro guardar e devolver.

Os remendos (`montar.py`):

- o limite fixo de 15 da inserção, `0x01E4A0F0` `02 fc 04 1c` (`if (r2 > 14)`), vira `02 fc 04 48`
  (`if (r2 > 36)`, a codificação conferida montando a instrução com o clang da JieLi). Esse caminho
  (`0x01E4A0CC`) só é chamado pelo editor (`0x01E4A4CA`); o CH-NAME e o NAME seguem limitados a 12 pelo
  máximo deles;
- as três cópias de fábrica do texto com `"%15s"` (`0x01E46CCE` e `0x01E476BE`, para `sp+21` no laço do
  sinal, com um `_` no 26º byte; `0x01E48FBA`, para o `TEXTO` de 28 B em `0x129B0`) chamam o `texto15`:
  o mesmo resultado até 15 letras, e no máximo 24. O tema B não mostra nenhuma delas;
- a tecla 0 do editor (o ponteiro em `0x01E60B60`, tabela das teclas no ABC) aponta para
  `" -/=+@()*#0"`: o espaço no primeiro toque e o `-` do SSID, que nenhuma tecla alcançava (as sequências
  `@$%&` e ` =+-_` são das teclas `:` e `;`, que o teclado não gera). A sequência de fábrica era
  `"()/\*# 0"`;
- o desenho do editor (`editor_cena`, `telas.c`) põe o que não cabe numa linha em duas, no médio ou no
  pequeno.

O get de cada texto preenche o editor (zera até o 38º byte, porque a inserção não escreve o zero do fim),
põe o cursor no fim e a marca 0xAA; o set copia `tamanho` letras e sai do editor como o CH-NAME
(`LIMPA(2)` e `0x01E3C7AA`). O OK no item chama o set sem comparar valor (`0x01E49A00`, depois do bipe
`0x01E38BD4(61, 6)`): por isso os SEND e o RX são listas de uma opção.

### A transmissão: a máquina de estados de fábrica

O firmware nunca transmite com o menu aberto, e a TX é uma máquina de estados no laço do sinal
(`0x01E4622A`, a cada 10 ms pelo `sys_timer` `0x01E4DEA8`):

| Variável | O que é |
|---|---|
| `b[0x1533C]` | 0 parado, 1 TX, 2 recusada (bipando até soltar o PTT) |
| `b[0x1534A]` | o passo: 0 liga (corta o áudio de RX, frequência, potência, reg 0x30 = 0xC1FE), 1 espera uma volta e arma o TOT, 2 TOT e PTT (solto vai ao 3), 3 chama o fim (`0x01E44604`), 4 cauda e desliga, 8 depois do TOT |
| `b[0x14950]` / `b[0x14924]` | alarme / bipe tocando (a ida do PTT não transmite com nenhum dos dois, `0x01E43F42`) |
| PA12, `[0x1E5004]` bit 12 | o PTT: 0 = apertado (`0x01E47986`) |

O início (`0x01E41022`) fecha o menu (`0x01E40768` → `0x01E3C29C`, que grava os ajustes), desarma a
dupla escuta, confere a faixa permitida e o canal ocupado. O fim (`0x01E44604`) toca o roger ainda
transmitindo, com o microfone cortado (reg 0x30 = 0xC3FA por `0x01E3FF3E(4)`), e volta à recepção.

O envio usa essa máquina inteira:

1. o SEND só arma: `b[0x14BF0] = 'M'` ou `'A'` (o byte `0x9044` dos ajustes; o padrão de fábrica deixa 0
   nele; até a v110, o `0x903A`, `b[0x14BE6]`, que agora é do EQ);
2. **gancho na chamada da ida do PTT** (`0x01E46540`, `call 0x01E43E8A`, em toda volta do laço): com o
   envio armado, sem bipe tocando (o do próprio OK), sem TX, sem alarme e com o PTT solto, põe o "no ar"
   (`'m'`/`'a'`) e chama o início da TX como a ida do PTT (`0x01E39EE4`, `0x01E3951C`, `0x01E41022`); a ida
   de fábrica vem por último, como salto. Com o PTT apertado ou a TX parada (recusada), o "no ar" é
   desfeito;
3. sem o PTT apertado, o passo 2 vai direto ao 3, e o **gancho na chamada do fim** (`0x01E46D8C`, a
   única que o passo 3 faz) toca o conteúdo no lugar do roger: o mesmo preparo e o mesmo desligar do roger
   BEEP (`0x01E43AFE(1)`, `0x01E3FF3E(4)`, `0x01E39DEA(1)`; `0x01E39E2C(10)`, `TOM(0, 0)`,
   `0x01E43AFE(0)`, `0x01E39DEA(0)`), o tom 2 desligado (reg 0x70 = 0xE000), e o fim de fábrica com o roger
   zerado em volta da chamada (o fim não grava os ajustes).

A partida e os ajustes que chegam pelo cabo ou pelo retorno aos de fábrica zeram o `b[0x14BF0]`: nada
transmite sozinho. Antes do conteúdo, o gancho espera as teclas soltarem (o OK que armou ainda pode estar
apertado).

**Watchdog.** De 4096 ms (a partida, `0x01E53BF4`: o índice 12 da tabela `0x01E5F1B4`), limpo pela
interface a cada volta (`0x01E4B41A`), pela `janela()`, pelas esperas longas e pelo próprio roger
(`0x01E44634`). Enquanto o conteúdo toca, a interface não roda: o nosso código chama `0x01E37E76` antes
de cada caractere e de cada elemento do Morse e em volta do pacote do APRS.

**Parar no meio.** O PTT ou qualquer tecla: a varredura `0x01E43D50()` (255 = nenhuma) seguida de
`0x01E43CF4(60)`, como o laço faz. Depois de uma tecla, espera soltar: o laço não rodou enquanto ela
descia e, ao voltar, a veria como tecla nova (o EXIT viraria o A/B na tela principal).

### Morse

Pelo gerador de tom, como o roger: `TOM(f, 0)` liga e `TOM(0, 0)` desliga, em FM (MCW). A unidade é
1200/wpm ms (a palavra PARIS): ponto 1, traço 3, 1 entre elementos, 3 entre letras e 7 entre palavras, pela
`ESPERA_2MS`. A tabela tem os 53 caracteres da ITU de `!` a `Z` (um byte cada: uma marca e um bit por
elemento), gerada e conferida na volta por script; os sem código (`# % * < >`) viram espaço. O tom de um
valor que só se sabe na hora usa a conta inteira Hz × 330382 / 32000 (= × 10,32444, a do roger).

### APRS: o pacote e o AFSK

**O pacote** é o AX.25 de UI do APRS: destino `APZBJ8` (APZ = software experimental), a origem com o SSID,
o caminho, controle `0x03`, PID `0xF0`, o campo de informação e o FCS (CRC-16 do X.25: polinômio 0x8408
refletido, começa em 0xFFFF, sai invertido, byte baixo primeiro). O campo é a mensagem
`:DESTINO  :texto{id` (o destinatário em 9 colunas, o número de 1 a 99 para o outro lado confirmar) ou,
sem destinatário, o status `>texto`.

**O AFSK.** O modem FSK do chip só faz pares fixos (FFSK 1200/1800 e 1200/2400; o reg 0x72 é a taxa de
bits; no UV-K5 mediram 1200/1800 no SDR), e o APRS é o Bell 202, **1200/2200 Hz**. Então o AFSK saía pelo
gerador de tom (até a v85; desde a v88, pelo microfone: [abaixo](#o-envio-pelo-microfone-v86-a-v88)): a cada bit 0 a frequência do tom 1 (reg 0x71) troca entre 1200 e 2200 Hz (NRZI), com bit
stuffing depois de cinco 1s, 40 flags de abertura (270 ms) e 3 de fecho. Antes das flags, desde a v69,
vão 0,5 s de portadora sem modulação, para o receptor (economia de bateria, squelch lento) abrir antes
do pacote. O tempo de cada bit (833,3 µs) sai
do relógio: `b[0x14810]` conta milissegundos, de 2 em 2 no tique do TIMER1, e o contador do TIMER1
(`0x1E0504`, de 0 ao PRD em `0x1E0508`) é a fração do tique, a conta de `0x01E4F888`. O alvo anda 833, 833
e 834 µs (2500 a cada 3 bits, sem acumular erro) e dá a volta nos 32 bits junto com o relógio.

**Conferido no PC** (`tests/teste_mensagem.py`, com o zig): o `mensagem.c` compila com o chip e o relógio
imitados (o relógio atravessa a volta dos 32 bits no meio do pacote); o quadro bate com um montador
independente; as trocas de tom viram áudio de fase contínua, e um demodulador independente (correlação em
1200 e 2200 Hz, relógio pelas transições, NRZI, destuffing, FCS) acha o quadro certo, com cada troca a
menos de 10 µs da grade de 833,3 µs; o decodificador HDLC acha só os quadros bons nas duas polaridades,
com ruído entre eles, um com um bit errado e um abortado; e o Morse volta igual a 12 e 20 wpm. O áudio
fica em `firmware/build/aprs.wav`.

### APRS: a recepção

Não achamos o áudio recebido num ADC do processador (o ADC lento em `0x1E3100` só lê a bateria), então a
recepção usa o modem do chip em captura crua, como o roger TONE1200 de fábrica e o TA1JS no UV-K5:
reg 0x58 = 0x3FC3 (FFSK 1200/1800), 0x72 = 0x3065 (1200 bps), 0x70 = 0x00E0, sync de 4 bytes = quatro flags
em NRZI (0x5A = 0x5B = 0xFEFE), sem o CRC do chip (0x5C = 0xAA30), quadro de 2048 bytes (0x5D = 0xFFE0),
quase cheia com 4 palavras (0x5E = 0x0204), avisos de sync, quase cheia e fim (0x3F = 0x3002), e
0x59 = 0x4008 / 0x1008 para limpar e ligar. O laço olha o pedido de interrupção (reg 0x0C bit 0) a cada
2 ms, limpa e lê o 0x02, e a cada quase cheia lê 4 palavras do 0x5F (a FIFO de RX tem 8, 107 ms). Os bits
vão ao `hdlc_bit`, o byte baixo da palavra primeiro e o bit alto de cada byte primeiro (a ordem do TX do
chip que o TA1JS usou com o aprs.fi decodificando). No sync, o decodificador começa já "dentro" de uma
flag, com o nível de linha da polaridade que o chip viu (reg 0x0B bit 7). Um quadro com o FCS certo, ou
2,5 s sem nada depois do sync, rearma a captura.

O laço é do set do item, com o menu aberto: o laço do sinal não roda, então a dupla escuta é desarmada
antes (`0x01E3FDE4`, que volta ao lado em evidência), o watchdog é limpo aqui, os registradores 0x3F, 0x70 e
0x72 são lidos antes e devolvidos no fim, e qualquer tecla sai. A tela (`tela_aprs`, `telas.c`) mostra os
2 quadros mais novos em duas linhas cada, a mensagem para o meu indicativo em âmbar (sem o `{id`), e
quantos chegaram.

**O que só o rádio prova:** se o demodulador FFSK 1200/1800 do chip separa o espaço de 2200 Hz da marca
(no UV-K5 há relato dos dois lados: o TA1JS decodificou um TH-D75; outro projeto não achou nenhum quadro
com FCS certo); se trocar o reg 0x71 no meio do tom é contínuo em fase; o desvio do AFSK com o ganho do
roger; e o tempo de uma escrita no chip.

### APRS: a recepção na v70

No rádio, o modo FFSK 1200/1800 decodificou um beacon real (o digipeater PY2ARS-14, da rede APRS-SP),
mas pouco do tráfego do canal. A v70 ataca as causas do nosso lado:

- **Quadro de qualquer tamanho.** Até a v69 o decodificador guardava o quadro inteiro para conferir o FCS
  e descartava o que passasse do buffer de 128 B: beacons de digipeater com comentário e quadros já
  repetidos passam disso. Agora o FCS é calculado byte a byte enquanto o quadro chega, e só os primeiros
  128 bytes ficam guardados, para a tela.
- **Correção de erro, como o FIX_BITS do Direwolf.** Quadro guardado inteiro com o FCS errado passa por
  uma busca de um bit errado ou de dois vizinhos (um tom trocado no ar vira dois bits errados seguidos
  depois do NRZI), pela linearidade do CRC: o registro que sobrou difere do certo (`0xF0B8`) pelo efeito
  do erro, e o de um bit na posição p é o passo do CRC aplicado (total − p) vezes a um 1, uma conta por
  posição, sem refazer o CRC. O conserto só vale se o quadro tiver forma de APRS (endereços de letras e
  números, de 2 a 10, controle 0x03, PID 0xF0): com ~2000 tentativas, uma em 30 acertaria o CRC por acaso.
- **Contadores na tela:** os syncs que o modem achou, os quadros com o FCS errado (BAD) e os consertados
  (FIX), para ver onde o tráfego se perde.
- **Quatro modos do modem na tecla #**, para comparar com o tráfego real: 1 o `0x3FC3`, 2 a banda de RX
  larga (`0x3FC9`, bits 3:1 = 100), 3 o FFSK 1200/2400 (`0x33C9`) e 4 o ganho de RX 0 (`0x3CC3`). A troca
  zera os contadores.
- **O receptor acordado** (`0x01E39EE4`) ao entrar: o laço não deixa a economia de bateria rodar.
- **A tela legível** (`aprs_texto`): a posição sem compressão (`!`, `=`, `/` e `@`, estes com a hora) em
  graus e minutos com o símbolo pelo nome (DIGI, GATE, CAR, HOME, WX…); a mensagem para outro como
  `ORIGEM>DESTINO: texto`, a para mim como `ORIGEM> texto`, e a confirmação como `ACK n`. O resto, como
  veio, até 48 caracteres, quebrados num espaço.
- **O histórico na flash**, no setor `0xD6000` ("HST1"): até 63 registros de 64 B (o texto e a cor), gravados
  sem apagar até o setor encher; cheio, ele é apagado e recomeça. Só é usado se estiver apagado ou já for
  nosso. As setas andam por ele, dois por vez.

Para a pilha, o laço chama a tela direto, sem rotina no meio, e a tela corta as linhas no próprio registro
(um zero por um instante no lugar da quebra) em vez de copiá-las: 732 B no ponto da chamada, de 740.

**O EXIT segurado no editor (v70).** No editor de texto, o EXIT apaga a última letra (`0x01E4D486`, só
alcançada pelo EXIT editando texto, de `0x01E4C7B4`). O gancho no lugar da primeira chamada dela (a recarga
do MENU EXIT TIME, `0x01E484F8`) espera enquanto o EXIT continua apertado: passando de ~0,6 s, põe o cursor
(`b[0x14A37]`) em 0, e o resto da rotina de fábrica, que com o cursor no começo sai da edição sem salvar
(`0x01E4D4F4`), faz o resto. Solto antes, apaga a letra, como sempre. Vale em todos os editores de texto. (No rádio não funcionou: o
EXIT chega a essa rotina já solto. Ver "O EXIT segurado, de verdade (v72)".)

### APRS: a polaridade do preâmbulo (v71)

**O que a v70 mostrou no rádio.** O modo 1 decodificou o beacon do digipeater e pacotes de um igate, sempre
das mesmas estações, e em ~95% dos pacotes do canal nenhum contador se mexia: nem SYNC, nem BAD. O modo 2
(banda larga) dava sync e nenhum quadro; o 3 (1200/2400 com banda larga) e o 4 (ganho 0) não ouviam nada.
Os WAVs tocados num Baofeng, com o alto-falante colado no microfone, contaram o porquê: com o tom de 2200 Hz
de −9 a +9 dB do de 1200 Hz, nenhum fez sync; com dois tipos alternados, o mesmo quadro com o preâmbulo
parado em 2200 Hz (tipo A) e em 1200 Hz (tipo B), o B fez sync todas as cinco vezes e o A nenhuma.

**A causa.** Numa flag em NRZI um tom fica 7 bits parado e o outro aparece 1 bit, e qual é qual depende do
estado do NRZI do transmissor ao começar. O chip só sincroniza no padrão do `0x5A`/`0x5B`: com `FE FE`, só
nas flags paradas na marca. O sync negativo, que o `0x0B` bit 7 indica no MDC1200 do OneOfEleven, não
aconteceu em nenhum quadro do tipo A.

**A v71:**

- **As duas polaridades.** Esperando, o laço troca a cada 50 ms entre `FE FE` e `01 01` (parado no espaço),
  com o sync de 2 bytes (`0x59` = `0x4000`/`0x1000`, bit 3 em 0) para caber folgado na janela. Sete bits de
  linha iguais só existem nas flags (o stuffing os corta dentro do quadro), então nenhum dos dois padrões
  aparece no meio de um. O nível de linha do começo vem da polaridade armada (`pol ^ 0x0B bit 7`).
- **A captura segue depois do sync.** O chip passa os bits crus do quadro dele inteiro, 2048 bytes
  (13,6 s), e o `hdlc_bit` acha sozinho as flags dos quadros seguintes, de qualquer polaridade. O laço não
  rearma mais depois de um quadro bom nem 2,5 s depois do sync: só no fim do quadro do chip (`0x02` bit
  13), ou se a FIFO parar de chegar por 300 ms. As 4 palavras de cada aviso saem todas, mesmo depois de um
  quadro achado, para a FIFO não encher.
- **Os contadores** separam os syncs das duas polaridades (`SYNC marca/espaço`).
- **Os modos**, cada um mudando uma coisa só do 1: 1 o `0x3FC3`; 2 o FFSK 1200/2400 com a banda do 1
  (`0x33C3`); 3 e 4 os mesmos sem o de-ênfase do RX, o bit 8 do `0x2B` (pela documentação do BK4819 da
  comunidade do UV-K5; a fábrica só grava 0 nele, em `0x01E440BE`, e a tela o devolve ao sair). O de-ênfase
  tira uns 5 dB do 2200 Hz em relação ao 1200 Hz.
- **Quadro de terceiros** (`}` no começo da info, o que um igate traz da internet): a tela mostra a estação
  de dentro e a info dela (posição, mensagem), em vez do cabeçalho cru.
- **Onde se ouve.** No alto, no lugar do "APRS RX", o lado em evidência como o MDF dele pede (nome,
  frequência ou número; no VFO, a frequência), lido da RAM como a tela principal (`0x14DC4`, `0x14B79`,
  `0x14B86`, `0x15E0C`), sem a cadeia do `le_estado`, que não caberia na pilha. Com a C no lado B (TRIPLE),
  o formato segue o MDF-B.
- **O EXIT segurado (~0,6 s) apaga o histórico** e fica na tela: o setor `0xD6000` é apagado e recebe a
  marca de novo (a mesma rotina do histórico cheio), só se o setor for nosso. O EXIT curto sai, como antes.

A pilha do laço caiu para 728 B no ponto da chamada, de 740.

### O EXIT segurado, de verdade (v72)

**O que a v71 mostrou.** A recepção passou a decodificar uns metade dos pacotes no modo 1, e o resto foi
quase todo para o BAD (o quadro chega inteiro, com bits errados). O modo 3 (sem o de-ênfase) ficou igual ao
1, e o 4 igual ao 2 (1200/2400, pior): o bit 8 do `0x2B` não muda nada que se veja. E o EXIT segurado no
editor (v70) não saía: segurando, nada acontecia, e ao soltar apagava a letra.

**A máquina de teclas de fábrica** (o laço do sinal, a cada 10 ms) lê a tecla em `0x01E46280`, só aceita a
mesma em três leituras seguidas, e conta as voltas dela em `b[0x14680]` (a anterior fica em `b[0x7030]`).
Fora da TX (`b[0x1533C]` diferente de 1), apertar não manda nada (`0x01E46372`, a tabela por tipo de
evento); com 100 voltas (1 s) manda o código longo da tecla (`0x01E6037B` + o código cru: 35 no EXIT) e marca
`b[0x146F4]`; o solto manda o toque curto (o código de `0x01E60369`, 18 no EXIT), a não ser que a marca do
longo esteja ligada. Ou seja: o EXIT do editor roda quando a tecla já foi solta, e o gancho da v70 na
rotina dele (`0x01E4D486`) nunca a via apertada. Ele saiu, e a chamada voltou a ser a de fábrica.

**A v72** troca a leitura das teclas do laço (`0x01E46280`, `call 0x01E43D50`) pelo `gancho_teclas`: com o
EXIT na 60ª volta (0,6 s) no editor de texto (`b[0x14C00]` = 7 e `b[0x14BF9]` = 1, como a tela B o
reconhece), põe o cursor (`b[0x14A37]`) em 0 e passa a devolver "nenhuma tecla". A fábrica vê o EXIT solto
depois de três leituras, manda o toque curto, e a rotina do EXIT do editor, com o cursor no começo, sai sem
salvar (`0x01E4D4F4`), com a tecla ainda apertada. Enquanto o EXIT continuar apertado a leitura segue
devolvendo "nenhuma", senão o solto de verdade viraria outro EXIT e subiria o menu. A marca disso fica no
byte `0x9045` dos ajustes (`b[0x14BF1]`; até a v110, o `0x903C`, `b[0x14BE8]`, que agora é do EQ): no
desmontado de fábrica não há acesso a ele, nem pela base `0x14680` (o deslocamento 1393 nunca é carregado),
nem pelo endereço. Um valor que sobre nele se apaga na primeira leitura sem o EXIT.

Na tela do APRS RX, que lê as teclas por conta própria, o EXIT segurado já apagava o histórico aos 0,6 s,
mas a tela só se redesenhava depois de soltar: agora o laço redesenha antes de esperar a tecla soltar, e
isso vale também para as setas e o `#`. A pilha do laço ficou em 740 B no ponto da chamada, de 740.

### O ganho do modem: CALIBRATION > MODEM GAIN (v73)

O ganho de entrada do modem FSK do chip são os bits 9:8 do `0x58`: 4 níveis, sem escala pública (a
documentação do UV-K5 só lhe dá o nome). A fábrica usa o 3 (o `0x3FC3` do roger TONE1200); o 0 (o modo 4 da
v70) não ouvia nada. Com o 2200 Hz fora do que o modem espera, um sinal forte demais pode saturar a entrada.

Na v73 ele vira um item da pasta CALIBRATION, **MODEM GAIN**: OFF, LOW, MEDIUM (MID desde a v82) e HIGH (0 a 3), gravado no
`0x903D` dos ajustes (`b[0x14BE9]`, livre pela varredura da v59) como `0xA0` + o ganho. Qualquer outro
valor vale HIGH, o de fábrica: é o caso do rádio que nunca mudou o item, e do RESET de fábrica, que põe no
byte o que vier depois da tabela `0x01E603C3` (hoje 198). O APRS RX entra com o ganho escolhido, e o `#` o
troca só ali, para comparar (no alto da tela, no lugar do M1 a M4 da v71, o nome do ganho); ao sair, a
próxima entrada volta ao da CALIBRATION.

O ganho só existe com o modem ligado, e só o APRS RX o usa na recepção: o único uso de fábrica do modem é o
roger TONE1200 (`0x01E44676..0x01E44790`), que só transmite, programa `0x58` (`0x3FC3`), `0x59`,
`0x5A..0x5D`, `0x3F`, `0x70` e `0x72` a cada vez, e no fim deixa o `0x58` em 0, o modem desligado. A saída do
APRS RX grava o mesmo 0 no `0x58` e, desde a v73, devolve também o `0x5E` (os limites da FIFO), que a
fábrica nunca grava e o RX mudava sem devolver. A recepção de voz não passa pelo modem.

Com o item, o laço do RX chegava a 744 B no ponto da chamada, de 740: o começo do quadro guardado para a
tela foi de 128 a 120 bytes (o FCS continua conferido no quadro inteiro, e a tela usa até 48 caracteres),
e a pilha ficou em 736 B.

### A v74: o texto inteiro, nenhum bit para trás e a auditoria

**Nenhum bit para trás.** Da v71 à v73, quando um quadro fechava certo, a leitura parava no meio do bloco
de 4 palavras da FIFO: até 63 bits depois dele iam fora. Um igate ou um digipeater que manda vários quadros
na mesma transmissão, separados por uma a três flags, perdia o começo do seguinte. Agora o quadro bom vira
texto e vai para o histórico ali mesmo (`guarda`, chamada no meio do laço dos 64 bits, antes de o seguinte
ocupar o `q`), e os bits seguem. A tela, que levava as 4 faixas de uma vez depois de cada quadro, vai uma
faixa de 32 linhas por volta do laço, entre as leituras do modem (`pede`): a FIFO nunca espera mais que uma
faixa.

**O texto inteiro.** O quadro em texto vai até 120 caracteres (`TEXTO_MAX`; eram 48, o que cabia em duas
linhas), e o histórico passou a registros de 128 B nos setores `0xD6000` e `0xD7000` (o mapa do chip de
dados dá os dois como livres), com a marca "HST2": ainda 63 registros. O histórico das v70 a v73 ("HST1",
registros de 64 B) é apagado na primeira entrada. A tela não guarda mais os textos na pilha: lê cada linha
da flash na hora de desenhar (`aprs_linhas`, de 25 em 25 bytes), e isso liberou a pilha para o `q` de 160 B.
Na lista, cada quadro tem duas linhas, e a segunda termina em `>` quando o texto continua; o **OK** abre o de
cima inteiro, em até 6 linhas, as setas seguem andando com ele aberto, e o OK ou o EXIT curto voltam à
lista. As letras de U+00C0 a U+00FF (UTF-8 `0xC3 xx`) aparecem sem o acento, e °, º e ª como o, o e a.

**A tela.** O quadro de cima, o da posição no alto, fica no fundo do selo do ganho, e os contadores e as
teclas, no fundo da barra de cima. O rodapé diz as teclas: `#:GAIN OK:OPEN HOLD EXIT:CLR` (aberto,
`OK:BACK`).

**A auditoria.** Uma revisão independente do código do APRS (o código e os fatos medidos, sem as
conclusões do autor; fuzz da conversão em texto e do decodificador, simulação de erros de tom e de ruído)
não achou erro crítico e confirmou o FCS, os endereços, os formatos, o tempo do AFSK, o HDLC e a memória.
Entraram na v74:

- **O microfone ia ao ar** nos 0,5 s de portadora muda antes do APRS (e enquanto o OK do SEND continuava
  apertado): o `AUDIO_TX(4)` (reg 0x30 = 0xC3FA) vinha depois das esperas. Agora vem logo no começo do
  `gancho_fim_tx`.
- **O preâmbulo do nosso TX parava em 2200 Hz**, a polaridade que o sync de um BK4819 não pega (o "tipo A"
  da v71): o AFSK começava na marca, e o primeiro bit 0 da flag já o trocava. Agora começa no espaço, e as
  flags param em 1200 Hz. Para o Direwolf e as TNCs tanto faz; um UV-K5 ou um BJ-8300 antigo passam a
  sincronizar.
- **A correção aceitava ~1% de quadros errados** (com 2 ou mais erros, a busca acerta o CRC por acaso, e o
  conferido era só o cabeçalho). A busca de um bit só saiu: o CRC-CCITT tem o fator (x+1), então a síndrome
  de um erro de peso par, que é todo tom trocado, tem paridade par, e a de um bit, ímpar; nunca casavam, e
  ela só aceitava falso positivo. O conserto agora também confere a info (de 0x1C em diante, CR e LF, como o
  sanity check do Direwolf) e é desfeito quando não passa. No teste, 40 quadros com dois tons trocados:
  nenhum aceito.
- **O BAD conta o que deve:** só o quadro com cabeçalho de APRS (`cabecalho_aprs`), alinhado ou não. Antes o
  ruído depois do pacote contava, e o quadro real que se desalinhava por um erro sumia sem contar. O quadro
  AX.25 de outro protocolo (controle diferente de UI ou PID diferente de 0xF0) não vai mais para a tela.
- **Na conversão em texto:** "ack" só é confirmação com o id de 1 a 5 caracteres e nada depois ("ackermann"
  não é); o símbolo só sai pelo nome na tabela primária (`/`); a letra do hemisfério é conferida; e
  caractere de controle ou acima de 0x7E no destinatário, no indicativo de terceiros ou no símbolo vira
  ponto.
- O buffer do rodapé foi de 16 a 18 B ("SYNC 65535/65535" e o 0), e o teste do PC apaga a pasta temporária
  (eram 1,4 MB a cada execução).

**A próxima fase** (achados da auditoria que mudam comportamento; feita na v75, abaixo):

- **ack automático** para a mensagem dirigida a mim (o remetente repete até receber) e o mesmo id ao
  reenviar a mesma mensagem (hoje cada SEND troca o id, e o outro lado a vê como nova);
- **histórico em anel**, um setor por vez, sem apagar os 63 de uma vez quando enche, e **sem as cópias** do
  mesmo pacote ouvido direto e pelos digipeaters (um resumo do texto nos bytes livres do registro);
- **ler o modem durante as esperas** de tecla (o redesenho inteiro depois de uma tecla, a espera do EXIT
  segurado, o soltar da tecla) e **apagar a flash fora do laço dos bits** (os dois setores do histórico
  cheio são apagados no meio de uma rajada);
- no envio, **desligar o scramble e o subtom** (o scramble usa o mesmo reg 0x71 do AFSK) e **recusar
  indicativo inválido** (com `-`, espaço ou `/`, que a tecla 0 dá);
- conferir de quem é o `0xD7000` antes de apagá-lo, e gravar o byte "usado" do registro por último (queda
  de energia no meio);
- passar o indicativo e o destinatário para maiúsculas ao gravar (o editor só tem ABC e 123, mas o RX
  compara letra a letra);
- testes no PC do laço do RX, do histórico e da tela, que hoje só rodam no rádio.

### A v75: a segunda fase da auditoria, o ack e as teclas

Tudo o que a auditoria deixou para a próxima fase entrou na v75, junto com pedidos do dono para a tela do RX.

**O ack automático.** A mensagem para mim com número (`{id`) arma o ack: o texto em `aprs_texto` devolve o
número (até 5, sem o `}` da resposta embutida, e achado mesmo quando o texto passa do limite da tela), o
registro do histórico guarda a origem em 9 colunas e o número, o `0x903E` dos ajustes (`b[0x14BEA]`, livre
pela varredura da v59) guarda qual registro é, e o estado do envio vai a `'K'`. O laço sai da tela sozinho,
porque o firmware nunca transmite com o menu aberto: a volta seguinte do laço do sinal (`gancho_ida_ptt`)
inicia a TX, o que fecha o menu, e o `gancho_fim_tx` manda `:ORIGEM   :ackNUMERO`, com o meu indicativo e o
caminho do menu, depois dos 0,5 s de portadora muda. Cada cópia da mensagem é confirmada, porque o ack
anterior pode não ter chegado. O SEND não troca mais o número: ele só anda quando o destinatário ou o texto
mudam (`aprs_guarda_texto`), e mandar de novo a mesma mensagem é repeti-la.

**O envio.** O indicativo e o destinatário são gravados em maiúsculas (o editor tem o modo abc) e só com
letras, números e, no destinatário, o `-` do SSID. Durante o conteúdo, o scramble (bit 1 do `0x31`) e o
subtom (bit 15 do `0x51`, que a fábrica liga com o nível em `0x01E441BE` e desliga com 0) ficam desligados,
e voltam antes do fim de fábrica: o scramble usa o mesmo `0x71` do tom.

**O histórico em anel** ("HST3"). Cada setor (`0xD6000` e `0xD7000`) tem o seu cabeçalho, a marca e uma
geração, um byte que anda a cada setor novo, e 31 registros de 128 B. Quando o setor que recebe enche, o
outro (o dos mais velhos) é apagado e recomeça com a geração seguinte: ficam sempre os últimos 31 a 62. O
setor que precisa ser apagado é apagado com a captura parada, fora dos bits (`hist_prepara`), e só por
último, se uma rajada não deixar, dentro da gravação. O registro guarda o texto (até 104 caracteres), a cor,
a origem e o número do ack e a hora da chegada (`TIQUE_MS`), e o byte "usado" é gravado por último: uma
queda de energia no meio deixa um lugar ocupado sem o "usado", que a tela pula. A cópia do mesmo texto da
mesma estação (com o mesmo número) chegada em até 30 s, a que vem direto e pelos digipeaters, não entra de
novo. O `0xD7000` só é usado apagado ou nosso; com outra coisa num dos dois, nada é gravado. O "HST2" da
v74 e o "HST1" das v70 a v73 são apagados na primeira entrada.

**O laço não para mais.** As teclas são lidas sem esperar soltar (a apertada só conta de novo depois de
solta), o EXIT segurado é medido no próprio laço (o toque curto vale ao soltar) e o redesenho depois de uma
tecla vai pelas faixas, entre as leituras do modem. A pilha do laço ficou em 736 B no ponto da chamada:
para caber, o buffer do quadro foi de 160 a 136 B, os quatro registradores devolvidos na saída cabem em
duas variáveis e a comparação das cópias lê 12 bytes por vez.

**A tela.** O `*` apaga a luz (`0x01E394D6(0)`, que o desvio da v60 atende pelo PWM) e o laço continua
recebendo; a tecla seguinte só a acende. A seta segurada repete (depois de 0,8 s, a cada 0,15 s), e o
histórico dá a volta nas duas pontas. O rodapé ganhou um fundo próprio, o dos segmentos apagados do
medidor (o da barra de cima saía quase preto no LCD), com o texto branco e o `*:OFF`.

**O teste do laço no PC** (`tests/teste_rx.py`). O `mensagem.c` compila inteiro com `TESTE_RX`, e o
`tests/teste_rx.h` imita o modem do BK4819 como está mapeado (só sincroniza no padrão do `0x5A`, passa os
bits crus por uma FIFO de 8 palavras com aviso em 4 e conta as que não couberam), a flash, as teclas, a
luz e a tela, que gasta 15 ms por faixa. Ele confere quadros separados por uma flag só (o defeito da v71 à
v73), as duas polaridades, as cópias, o ack e o quadro dele, o anel e a troca de setor, a conversão do
histórico velho, o setor alheio intocado, a FIFO sem transbordar e as teclas. O ruído antes de um pacote às
vezes dá um sync por acaso, que abre uma captura de 13,6 s: no rádio isso também acontece e não faz mal.

**O driver do CHIRP** mostra o MODEM GAIN (`0x903D`, fora do struct de ajustes da classe base, lido e
gravado como byte cru), depois do Light PWM.

### A v76: os formatos do APRS decodificados e a V3.0T

O `aprs_texto` passou a decodificar os formatos que chegavam ilegíveis, a pedido do dono, sempre em
unidades daqui (km/h, metros, graus Celsius, rumo em graus):

- **Mic-E** (`` ` `` e `'`), o dos rádios Kenwood e Yaesu e de muitos rastreadores: a latitude, os
  hemisférios, o deslocamento de 100° da longitude e a mensagem vêm nos 6 caracteres do destino; a
  longitude, a velocidade, o rumo e o símbolo, nos 8 bytes seguintes; depois, o tipo do rádio e a altitude
  `xxx}` em base 91. A mensagem padrão sai pelo nome (EN ROUTE, IN SERVICE, OFF DUTY, EMERGENCY...), e a
  própria (A-K) fica de fora. O Mic-E que chega por igate é decodificado pelo destino em texto do
  cabeçalho de dentro.
- **Posição comprimida** (`/YYYYXXXX$csT`, base 91): a latitude e a longitude, e o rumo e a velocidade do
  `cs` (o rumo de 4 em 4 graus, a velocidade 1,08^s − 1 nós). Com os bits 4:3 do `T` em 2, o `cs` é a
  altitude, que fica de fora.
- **Depois do símbolo** de uma posição comum: o rumo e a velocidade (`ddd/sss`), e o PHG do digipeater
  (`PHGphgd`: p² W, 10 × 2^h pés em metros, g dB).
- **No comentário:** a altitude `/A=pés` em metros, e o `!wXY!` da precisão extra (DAO) sai.
- **Tempo:** a estação com o símbolo `_` e o relatório sem posição (`_MMDDHHMM`): a temperatura, a umidade,
  a pressão e o vento.
- **Objeto** (`;`) e **item** (`)`): "OBJ NOME" ou "ITEM NOME" e a posição deles.

A conta da posição comprimida cabe em 32 bits: a parte inteira dos graus sai de `y / 380926` (ou
`x / 190463`), e o resto vezes 6000 é menor que 2^32. O `decimal`, que era recursivo, virou o `numero`, sem
recursão.

**APRS DECODE** (a pasta APRS, que passou a ter 8 itens): OFF mostra a info como veio, para conferir, e
vale para os quadros que chegam depois de mudar. No `0x903F` dos ajustes (`b[0x14BEB]`, livre pela
varredura da v59): OFF só com `0xB1`; o RESET de fábrica deixa 229, que vale ON.

**A pilha.** A decodificação, montada dentro do `guarda` em cima do registro de 128 B, levou o laço a
848 B, de 740. O registro em montagem passou para a memória de vídeo (`0x10190`, a faixa de 160×32 da tela),
que o firmware de fábrica já empresta como rascunho ao regravar canal: o `guarda` roda entre uma faixa e
outra, e a tela é redesenhada inteira depois de um quadro novo. Ficou em 720 B.

**A versão** que o item VERSION mostra passou a V3.0T (o texto `V0.12` em `0x01E5FD10`, no `montar.py`).

### Os modos do modem na tecla 0 (v77, experimental)

**O que a v75 mostrou.** Com os ganhos comparados no ar, o MEDIUM foi o melhor e os outros, piores; mesmo
nele, SYNC e BAD passam de 70% dos pacotes, e a maioria do que se ouve num outro rádio não vira quadro. O
limite é o do modem: na recepção o 0x58 só escolhe entre pares fixos, e nenhum registrador dá o tom (o
0x72 é a velocidade). Na transmissão o gerador de tom contorna isso (o 0x71 troca entre 1200 e 2200 Hz a
cada bit); na recepção não há atalho.

**Os campos do 0x58**, pelos comentários do driver do BK4819 no firmware do UV-K5 (o do OneOfEleven, no
`BK4819_enable_mdc1200_rx`): 15:13 o modo de TX (1 = FFSK 1200/1800, 3 = 1200/2400, 5 = NOAA SAME); 12:10 o
modo de RX (7 = FFSK 1200/1800, 4 = FFSK 1200/2400, 0 = FSK direto e NOAA SAME; 1-3 e 5-6 sem
documentação); 9:8 o ganho; 7:6 sem documentação; 5:4 o tipo de preâmbulo; 3:1 a banda de RX (1 = 1200/1800,
2 = NOAA SAME, 4 = FSK 2400 e 1200/2400; 3 e 5-7 sem documentação); 0 o modem ligado. Por eles, a "banda
larga" da v70 (`0x3FC9`) é a 4, a do 1200/2400, e o modo 3 da v70 (`0x33C9`) era o 1200/2400 com a banda
dele: o par casado, que não ouviu nada.

**A v77** põe na tecla 0 do APRS RX o que ainda não foi testado, cada um mudando uma coisa só do modo de
antes (o 1), com o ganho escolhido no `#`. Na barra de cima, ao lado do ganho, a etiqueta `M1` a `M10`; a
troca zera os contadores, e cada entrada começa no M1.

| Modo | 0x58 sem o ganho | O que muda do M1 |
|---|---|---|
| M1 | `0x3CC3` | nada: o de antes (RX 7, banda 1, bits 7:6 = 3) |
| M2 | `0x3C03` | os bits 7:6 em 0, como o receptor de MDC1200 do OneOfEleven |
| M3 | `0x3CC5` | a banda 2 (a do NOAA SAME) |
| M4 | `0x3CC7` | a banda 3 (sem documentação) |
| M5 | `0x20C5` | o caminho do NOAA SAME: RX 0 com a banda 2 |
| M6 a M10 | `0x24C3`, `0x28C3`, `0x2CC3`, `0x34C3`, `0x38C3` | o modo de RX 1, 2, 3, 5 e 6 (sem documentação) |

É um experimento: não há o que provar no desmontado (a fábrica só usa o `0x3FC3`, no roger TONE1200), e
o que cada modo faz só o ar mostra. Um valor sem documentação no 0x58 só mexe no modem; a saída grava 0
nele, como antes. O código 13 é a tecla 0: na tabela das teclas (`0x01E60369`) a última coluna da matriz
é `*` (9), 0 (13) e `#` (17), e o código longo do 13 é o 33, a ação do 0 segurado (a caixa de tensão). Até
a v76 ele saía da tela, como as outras teclas sem função.

**A pilha.** A conta do modo seguinte dentro do laço levava o quadro dele de 256 para 268 B (a pilha do
item a 732 B, de 740), mesmo com a escrita do 0x58 numa rotina à parte: é a alocação de registradores do
laço. A conta e a escrita juntas numa rotina que recebe a tecla (`modem_58`) devolvem os 720 B.

**Conferido no PC:** o `teste_rx.py` aperta o 0 onze vezes e o `#` uma, e confere cada valor gravado no
0x58 contra o registrador montado campo a campo.

### O resultado da v77 e as gravações do ar (v78)

**Os modos da v77**, testados no ar com o ganho em MEDIUM: nenhum decodificou mais que o M1, e eles saíram
na v78 (a tecla 0 volta a sair da tela, como as outras sem função). O registrador fica no `0x3CC3` de
antes, com o ganho do `#`.

**Quatro gravações** de pacotes do canal, feitas pelo dono com o celular perto do alto-falante (HE-AAC de
48 kb/s, de 0,9 a 1,2 s de sinal cada), passaram por um demodulador escrito para elas (filtro de 700 a
2800 Hz, correlação em 1200 e 2200 Hz numa janela de um bit, 13 compensações de torção de −12 a +12 dB,
relógio por PLL, NRZI, destuffing e FCS), conferido antes no WAV do nosso TX (`firmware/build/aprs.wav`):
ali ele acha o quadro e os indicativos. Nas quatro, nenhum quadro com o FCS certo; aparecem de 3 a 7
flags seguidas, e o que vem depois não forma indicativo. A potência entre 1000 e 2400 Hz fica só ~10 dB
acima da de 2800 a 3800 Hz (19 dB no WAV limpo), sem saturação: muito chiado. Pelo caminho acústico não
dá para separar o que já chega ruim pelo ar do que o alto-falante, o microfone e a compressão do celular
estragam.

**O próximo passo** é medir o sinal sem o caminho acústico: o áudio do rádio por cabo (a saída de fone)
numa entrada de áudio, ou um decodificador de APRS no celular ouvindo o alto-falante (o APRSdroid tem o
modo "AFSK via microfone"). Se um decodificador em software pega a maior parte do que se ouve, o limite é
o modem do chip, e vale procurar o áudio recebido numa entrada do JieLi para demodular em software; se
nem ele pega, os sinais chegam fracos, e nenhum firmware os recupera.

### O APRSdroid, o Direwolf e o envio (v84, experimental)

**A recepção.** Com o APRSdroid (o APK do site, no protocolo "AFSK via Speaker/Mic") ouvindo o alto-falante,
o dono contou: todo o tráfego do canal pelo de um Baofeng ao lado, e uns 5% pelo do Bajeton, também com as
antenas dos dois trocadas. Mas o Direwolf (`atest`) decodificou, sem correção, um pacote gravado do
alto-falante do Bajeton com a antena trocada: o sinal chega bom, e o que derruba o APRSdroid ali é o caminho
acústico (o alto-falante, o volume e a posição do celular). O limite do APRS RX do rádio continua sendo o
modem do chip, que não tem o par 1200/2200 Hz.

**Uma armadilha da comparação.** A primeira medida punha o 2200 Hz do pacote 5 dB acima do 1200 Hz no
alto-falante do Bajeton e 2 a 4 dB abaixo no do Baofeng, o que parecia um receptor sem de-ênfase. Eram
estações diferentes, e o equilíbrio entre os dois tons é de cada transmissor; no rádio, a de-ênfase de
fábrica está ligada ([seção 25](#a-de-emphasis-v85)).

**O envio.** O Direwolf lê o `firmware/build/aprs.wav` (o quadro do `mensagem.c`, gerado no PC): a
codificação está certa. No ar, nenhum pacote nosso, ouvido pelo Baofeng ao lado, foi decodificado pelo
APRSdroid, que decodificava as outras estações pelo mesmo caminho. Numa gravação, as frequências dos tons e
os 1200 bps conferem, mas o bit sozinho de 2200 Hz de cada flag do preâmbulo só chega a uns 1700 a 1800 Hz no
discriminador (nas outras estações chega aos 2200), e cerca de metade nem passa do meio do caminho: o
decodificador o lê como marca. A v84, experimental e não lançada, usava uma variante a cada envio, com " T1" a
" T6" no fim do texto: T1 como antes (o ganho do tom 1 no `0x70` em 96 de 127, o do roger); T2 e T3 o tom mais
fraco (64 e 40); T4 o passa-baixa 2 do TX (bits 8:6 do `0x43`, 0 de fábrica) em 6, o do largo nos firmwares
da comunidade do UV-K5; T5 o 64, o 6 e o passa-baixa 1 do TX desligado (bit 1 do `0x2B`); e T6 o ganho trocado
junto com o tom, 52 no 1200 Hz e 96 no 2200 Hz (+5,3 dB, a pré-ênfase de 750 µs). Em muitos envios, o
APRSdroid não leu nenhuma, e elas saíram na v85: o envio voltou ao da v83.

### O envio pelo microfone (v86 a v88)

Desde a v88 o APRS sai como de um TNC de placa de som. O microfone entra no ADC do JieLi, e cada bloco de
256 amostras a 16 kHz vai ao DAC (`0x01E41BA0` → `0x01E321F8`, ou, com a NR, pela tarefa `aec`,
`0x01E41BE8`) e dali à entrada de microfone do BK4819. A abertura do microfone (`0x01E41CBA`) entrega à
interrupção de áudio o endereço de `0x01E41C06`, que leva cada bloco ao DAC ou à NR, num `r0 = imm32` em
`0x01E41CEC`; o valor (os 4 últimos bytes, em `0x01E41CEE`) passou a ser o do `gancho_mic`. Fora do envio
ele segue para o `0x01E41C06`; durante o envio (o `ESTADO_MSG` em `'D'`), põe o AFSK no lugar das amostras e
chama direto o `0x01E41BA0`, sem a NR (é ele que duplica o bloco em L/R quando a saída é estéreo).

**O AFSK** (`dac_prepara` e `dac_bloco`, no `mensagem.c`): o quadro vira bits de linha (NRZI e bit
stuffing, como no `afsk_manda`: um bit de referência no espaço, as flags paradas na marca e o último bit
inteiro), e cada amostra anda a fase de um acumulador de 32 bits pelo passo de 1200 ou 2200 Hz a 16 kHz,
num seno de 64 pontos a −12 dB do fundo de escala; cada bit tem 13, 13 e 14 amostras (40 a cada 3 bits),
e a fase é contínua por construção. O estado (o acumulador, o bit em curso e até 1280 bits de linha) mora
na memória de vídeo (`0x10190`), como o registro do APRS RX (v76): enquanto o conteúdo toca, a interface
não roda. O envio espera o último bit com um prazo (se os blocos não vierem, a TX termina sozinha) e mais
120 ms mudos, para o DAC esvaziar. No PC, o `teste_mensagem.py` (2b) demodula as amostras, confere a fase e
grava o `firmware/build/aprs_dac.wav`, que o Direwolf decodifica.

**O que os testes mostraram.** Na v86 o SEND dava só portadora muda. A v87, de diagnóstico, trocava a voz do
PTT por um tom de 1 kHz pelo mesmo gancho e, depois do envio, tocava pelo gerador de tom um bipe agudo se os
blocos do microfone tinham chegado durante ele, ou dois graves se não: o Baofeng ouviu o tom no PTT (o DAC
chega ao microfone do BK4819) e um bipe agudo no SEND (os blocos chegavam). A causa: na passagem ao passo 3
da TX (o PTT solto, `0x01E47996..0x01E479AC`), a máquina de fábrica põe o passo em 3 e desliga o bit 2 do
`0x30`, o ADC do microfone do chip, e o conteúdo toca justamente no passo 3. A v88 religa o bit durante o
pacote e devolve o `0x30` depois. Com ela, o APRSdroid ouvindo um Baofeng ao lado leu o pacote de primeira,
mesmo com o volume do Baofeng quase no mínimo.

O nível do pacote no ar segue o caminho da voz (o MIC GAIN e o AGC do microfone). O Morse continua pelo
gerador de tom, e o `afsk_manda` fica no código, conferido no PC, como referência.

### O limite do modem na recepção (v89 a v99)

Com o envio resolvido, a recepção foi atrás do mesmo caminho ao contrário: o áudio recebido numa entrada do
JieLi, para demodular em software. O ADC dele tem o microfone e três pares de entrada de linha
(`0x01E33EFC(linha, máscara)`: 4, 8 e 12 no PA0/PA1; 16, 32 e 48 no PB7/PB8; 64, 128 e 192 no PB9/PB10). A
fábrica nunca abre nenhum: o rádio FM é o embutido no JieLi (`0x01E571E4` compara o dispositivo com
`fm_inside`), e o caminho pelo PB7/PB8 com o AMUX (`0x01E32A92`) é o do FM externo do SDK, que não se usa aqui
(o PB7 é a luz). O tocador de linha da fábrica (`0x01E4F5F4`) escolhe o par por um valor de configuração que
a fábrica deixa em `0xFF`, e então pula a abertura. A v89, de diagnóstico, mostrou no menu os registradores
das portas A e B com o rádio ligado: o PB8, o PB9 e o PB10 são saídas em 1, e só o PA0/PA1 está como entrada
analógica, sem pull, que é também o estado em que o SDK deixa um pino sem uso. O dono quer a recepção em
silêncio (o microfone ouvindo o alto-falante está fora) e sem abrir o rádio, então o caminho em software
ficou sem um fio comprovado para seguir.

No próprio chip, a v90 e a v91 deixaram a tecla 0 da tela do APRS RX trocar o `0x43`: o filtro de sinal fraco
igual ao forte, o filtro de RF dois passos mais largo, o ganho depois do demodulador em 0 dB, e os três
juntos, com cada um dos ganhos do modem. O som mudou; a decodificação, não.

A v92 gravou no chip de dados (`0xD8000..0xDFFFF`, livres no mapa da seção 3, em 32 lugares de 1 KB) as
palavras do `0x5F` depois de cada sync, com a polaridade, o `0x0B`, o ganho e o RSSI, e o cabo as leu pelo
`R` estendido. Em duas rodadas, cerca de 30 capturas:

- os pacotes chegam e o chip sincroniza neles: há preâmbulos de 30 a 41 flags seguidas, e num deles o
  cabeçalho saiu inteiro e certo (destino, origem, caminho, `03 F0` e o começo da informação, uns 24 bytes);
- mas no meio do quadro aparecem bits errados. O bit sozinho de um tom some, dobra ou adianta: no preâmbulo,
  o espaçamento entre os bits do tom minoritário tem o pico em 8, com muito 1, 6, 7 e 16. O quadro do
  cabeçalho certo não fecha nem com dois tons trocados em qualquer posição;
- os syncs falsos, um a cada ~15 s logo depois de cada rearme, são do ruído.

Na mesma rodada, o APRSdroid ouvindo um Baofeng ao lado leu uns 10 pacotes, e o Bajeton 2. Com os bits já
decididos pelo chip, sem a confiança de cada um, corrigir três ou mais tons num CRC de 16 bits daria mais
quadros falsos que verdadeiros. É o teto do modem do BK4819 com o Bell 202: só passa o pacote que chega sem
erro, ou com o tom trocado que a correção da v70 conserta.

**A v93** pôs o modem a 2400 e a 4800 bps (`0x72`), para ler 2 ou 4 vezes cada bit do APRS e decidir no
processador. Não dá: o `0x72` escala os tons junto com a velocidade (o par de 1200/1800 vira 2400/3600 e
4800/7200), e os bits saem ao acaso. Na mesma versão, o envio antigo pelo gerador de tom (o `struct afsk`, o
`afsk_manda` e o `agora_us`), sem uso no rádio desde a v88, passou a compilar só nos testes do PC, e uns 260 B
voltaram ao `.livre`.

**As v94 e v95** leram 256 vezes seguidas cada um dos 20 registradores de estado e medição do BK4819 (`0x0B`
a `0x0E` e `0x60` a `0x6F`; o `0x02` e a FIFO ficam de fora, porque ler mexe neles), com um tom DTMF contínuo
no ar, e gravaram no chip de dados. A v94 reiniciava nas 5120 leituras seguidas; a v95 lia e gravava um
registrador por vez, com o watchdog limpo. Cada leitura pelo barramento do chip leva 1,36 ms (736 por
segundo). Dezesseis ficaram parados, e os que mexeram são medições: o `0x6F` (o nível do áudio, um VU, não a
onda), o `0x6D` (em −14 e −15), o `0x6E` e o `0x66` em uma ou duas unidades. Nenhum registrador traz o áudio.

**A v96** leu os pinos com o ADC lento do JieLi, o da bateria (CON em `0x1E3100`, RES em `0x1E3104`). O
`adc_sample` de fábrica (`0x01E35EAA`) monta o CON como `0xF06E | canal << 8` e liga o bit 4 e o 6; o
diagnóstico usava o mesmo sem o bit 5 (o aviso de interrupção, que faria a `0x01E41B12` parar o ADC), esperava
o bit 7 e redisparava pelo 6, como o `0x01E35FCA`. A varredura da bateria (`0x01E41A30`, no timer) não faz nada
enquanto a vaga preemptiva da fila (`w[0x1514C]`) não é −1: o diagnóstico a ocupava, esperava a conversão dela
acabar e a devolvia no fim. Foram 512 leituras de cada canal de 0 a 14 (o 15 é o da PMU), a 1842 por segundo,
em duas passadas: o áudio como a tela do APRS RX o deixa, e o áudio do chip aberto com o amplificador pedido
(o `0x01E47E0A..1A` de fábrica). Pelo mapa de pinos do BR23 ([kagaimiq/jielie](https://github.com/kagaimiq/jielie/blob/main/chips/br23/iomap.md)),
o canal 6 é o PB3, o da bateria (791, como a leitura de fábrica), e o PA1 é o canal 0; o PA0 não tem canal
nesse ADC, só na entrada de linha do ADC de áudio. Nenhum canal trouxe o tom. O PA1 dá um pulo quando o
amplificador liga e volta devagar, como um pino solto; o canal 3 (PA10) vai de 0 a 1023 com o amplificador e o
11 (PC6, o microfone) cai a 0. O tom estava no ar: na segunda passada, a bateria oscila com ele (o alto-falante
puxando corrente), em meio degrau do ADC.

**A v97** passava, na tecla 0 do APRS RX, pelo AFC (`0x73`: bit 4 desliga, bits 13:11 a faixa, `000` a máxima;
pela documentação do BK4819, `BK4819_Registers_V1.1`, ele vem ligado na faixa máxima, e a fábrica nunca o
escreve), desligado e em três faixas, e pelo filtro de corrente contínua do RX (`0x7E` bits 2:0, 0 sem
filtro; a partida grava 6), em 0 e em 7. A decodificação não mudou; o 0 baixa o volume e o 7 o sobe.

**As v98 e v99** juntaram, num COMBO, os filtros de antes do modem na posição que a documentação indica para
o APRS: o filtro de RF no máximo, o de sinal fraco igual e o modo de 25 kHz que dobra os dois (`0x43` bits
14:12 e 11:9 em 7, 4,5 kHz, e 5:4 em 2), e o cancelamento de corrente contínua depois do demodulador (`0x2B`
bit 14, que vem ligado no chip e a fábrica desliga ao gravar 0 no `0x2B` em FM, `0x01E440BE`). O `0x3028` de
fábrica (3 kHz, e 1,7 kHz com sinal fraco, os dois dobrados) é o valor original da Quansheng no UV-K5, que o
firmware da comunidade abre para 3,75 kHz e 2,5 ou 3,75 kHz no fraco
([`BK4819_SetFilterBandwidth`](https://github.com/egzumer/uv-k5-firmware-custom/blob/main/driver/bk4819.c)). A
v99 acrescentou a banda 4 do modem (`0x3CC9`, a do par 1200/2400, que inclui o 2200 Hz inteiro) e o RX
1200/2400 com ela (`0x30C9`). As gravações do alto-falante que o dono fez com o celular apontavam o filtro de
RF: nos 7 pacotes do Bajeton o 2200 Hz chegava de 3,5 a 6,7 dB abaixo do 1200 Hz, e no do Baofeng de 2,7 a
5 dB acima (de estações diferentes, então é um indício). No ar, o COMBO leu um ou dois pacotes a mais numa
rodada, e nas seguintes nenhuma combinação se separou do acaso.

**O TA1JS** ([BI4MTL/uv-k5-firmware-ta1js](https://github.com/BI4MTL/uv-k5-firmware-ta1js), `app/aprs_minimal.c`)
recebe com a mesma receita (`0x58` = `0x3FC3`, sync `0xFEFE`, sem o CRC do chip, a FIFO em 4 palavras), sem
corrigir bit e sem publicar taxa de acerto; e transmite 1200/1800, que os TNCs de hardware não decodificam.

**O segundo receptor** do rádio, o Si473x ([seção 1](#1-o-aparelho)), não ajuda: vai até 30 MHz em AM e SSB e
de 64 a 108 MHz em FM, e o APRS daqui está em 145 MHz.

Com o rádio fechado, o áudio recebido não chega a nenhum pino que o JieLi lê, nenhum registrador o traz, e
nenhum filtro nem modo do BK4819 tira o modem do teto com o par 1200/2200. Os diagnósticos saíram, e a
recepção ficou a da v88. Daqui, só com o áudio do BK4819 levado por fio a uma entrada do JieLi e um
demodulador em software.

### O FILTER do APRS RX (v102 a v104)

A tela do APRS RX abre sempre com o FILTER, numa etiqueta fixa no alto. Na entrada, o `filtro_rx`
(`mensagem.c`) põe o rádio em FM (`0x01E440C4`, a troca de AM e FM de fábrica, com 0), tira o scramble e o
compressor ou expansor (bits 1 e 3 do `0x31`), grava no `0x43` o filtro largo do espectro (`0x01E4A980` com 0:
`0x49A8`), desliga o expansor e a porta de ruído (`0x28` = `0x0A00`) e, no `0x2B`, deixa os filtros de áudio do
RX como a fábrica os deixa em FM, com o cancelamento de corrente contínua ligado (`0x4000`, v103). Na saída tudo
volta: o modo, o `0x31` e o `0x43` que a entrada leu e, pelo `aplica_audio` (`bancos.c`), o `0x28`, o bit 3 do
`0x31` e, em FM, o `0x2B` dos itens das pastas AUDIO e MIC. As teclas do ganho (#) e do filtro (0) saíram (a do
filtro voltou na v111, [abaixo](#a-tecla-0-o-eq-no-filter-o-save-e-o-more-v111)). O
rodapé virou células (SYNC, BAD em vermelho quando passa de 0, FIX em verde), a mensagem cortada ganha a
etiqueta MORE em vermelho, e o HOLD (cinza) e o EXIT (branco) dividem uma etiqueta preta, antes do CLR (v104).
O teste 9 do `teste_rx.py` confere a entrada e a saída.

### Os fluxos inteiros de cada sync (v105 a v107, diagnóstico)

A v105 testou o filtro largo e a DE-EMPHASIS em OFF na recepção normal, com o APRSdroid ouvindo o
alto-falante: nada mudou. A v106 e a v107 voltaram à captura crua da v92, só dos syncs com RSSI de 100 para cima
(−110 dBm), e a v107 guardou o fluxo inteiro de cada sync: 16 lugares de 2 KB no chip de dados, os 13,6 s que o
chip entrega depois dele. Com um beacon fixo do APRSdroid mandado por um Baofeng ao lado:

- a maior parte dos syncs abre janelas de bits ao acaso (as sequências de sete 1 aparecem na taxa do ruído): é
  sync no fim do preâmbulo ou no meio dos dados;
- os preâmbulos de verdade (10 a 26 flags) vêm seguidos de conteúdo errado já no primeiro byte;
- o chip não fica surdo dentro da janela: entrega as flags dos pacotes seguintes.

As ideias de contorno (o sync de 1 byte, alternar a polaridade a cada 25 ms, corrigir dois tons, corrigir o
escorregão do relógio, rearmar mais cedo, varrer a taxa do `0x72`) não têm onde agir: o erro está nos bits que
o modem decide, antes de qualquer coisa que o firmware veja. A recepção ficou a da v104.

### A pilha

O conteúdo roda no slot do roger, no laço do sinal, e o laço do RX no set do item; os dois dentro do de
fábrica (620 e 740 B). O gancho da ida do PTT põe o "no ar" antes do início e chama o início e a ida de
fábrica como saltos (o quadro dele já desfeito), e o `pilha.py` passou a tratar o `goto` do nosso código
para outra rotina como no grafo de fábrica (salto de cauda: o quadro de quem salta não soma). A V2.9T dá
os mesmos números com o `pilha.py` novo.

### A tecla 0, o EQ no FILTER, o SAVE e o MORE (v111)

**A tecla 0** (o código cru 13) liga e desliga o FILTER, para comparar a recepção com e sem ele. Desligar é o
`filtro_rx(0, era3)` da saída: o modo, o `0x31` e o `0x43` que a entrada leu, os itens das pastas AUDIO e MIC
pelo `aplica_audio` e o EQ do menu pelo `aplica_eq`; ligar é o da entrada. Cada troca zera os contadores (S, B e
F), e a tela sempre abre com o FILTER ligado. O estado vai no `num[0]`, que até a v110 guardava o ganho do modem
e ninguém lia. O teste 9b do `teste_rx.py` confere as fotos dos registradores a cada tecla e a saída.

**O EQ no FILTER.** Ligado, o FILTER também grava o EQ do RX com os graves em −3 dB (`0x54` = `0x935A`, `0x55` =
`0x2EFF`) e os agudos em +4 dB (`0x75` = `0xCC35`), as pontas da tabela da [seção 27](#27-o-equalizador-e-o-medidor-s-v108-a-v110):
o dono achou que assim decodifica mais. São os mesmos registradores que o EQ BASS e o EQ TREBLE da pasta AUDIO
gravam, os que o dono usou no teste. O EQ do TX (`0x44`, `0x45` e `0x74`) fica.

**A tela.** No alto, a etiqueta FILTER fica sem o fundo do selo quando desligado. No rodapé, os contadores
viraram S, B e F em casas mais estreitas (0, 52 e 78), e a tecla 0 entra na mesma linha, depois deles. O MORE
desce para a linha de baixo do registro (`aprs_linhas`, `y + 9`), no vão antes do traço; a segunda linha deixou de
ser cortada para ele caber e usa a largura toda. Na tela aberta as seis linhas começam em `y = 22`, e o fundo
vai até o rodapé (`y = 102`), para o MORE da sexta caber.

**O SAVE desligado.** O SAVE do menu é o `b[0x14B6D]` (o `0x9001` dos ajustes; get `0x01E39342`, set
`0x01E39352`, com 4 opções). Fora deles, só uma instrução o lê: a decisão da economia de bateria no laço do
sinal (`0x01E48060`), que com ele em 0 não entra no ciclo de dormir. A entrada do APRS RX guarda o valor, põe 0 e
chama o `0x01E39EE4` (o `ACORDA`, que acorda o receptor se `b[0x15372]` é 1); a saída devolve o valor antes de o
OK gravar os ajustes (`salva_menu`, v101). O laço só sai por um `break`, para o caminho da saída, com o FILTER
ligado ou não. O teste 9 confere o SAVE em 0 na tela e o do menu de volta.

**A pilha.** Sem a conversão do histórico das v70 a v74, o `hist_abre` ficou pequeno e o compilador passou a
colá-lo no laço, com as variáveis dele no quadro do laço (de 320 para 328 B): o set do APRS RX foi a 744 B, acima
dos 740 de fábrica. Com o `hist_abre` fora (`noinline`), o quadro do laço ficou em 308 B, e o set em 724; com o
SAVE guardado, 728.

### A tela MESSAGES: as caixas e a volta (v112)

**A pasta.** O RX virou MESSAGES (`titulo_aprs_rx`), e o MESSAGE e o SEND saíram: a tabela do menu tem 95
vagas, e o `menu_textos` 520 B. A pasta APRS fica CALLSIGN, DECODE, MESSAGES, PATH, SSID e TO, e a caixa e a
volta acham o MESSAGES e o TO pelas posições 2 e 5 (`ITEM_MESSAGES` e `ITEM_TO`; a `3b` confere).

**O # na tela.** O código cru do # é o 17 (a última coluna da matriz, `0x01E60369`). O laço sai no aperto, como
com as outras teclas, com `b[0x14BF2]` = 1; a saída já espera a tecla soltar (`espera_soltar`), e se o # ficou
apertado 0,6 s a caixa pedida vira a do TO (2). O bit 2 leva o FILTER desligado pela tecla 0, e o ack sai com 8
(a volta). Desde a v114 o # segurado age aos 0,6 s, ainda apertado ([abaixo](#a-tela-messages-as-caixas-e-a-volta-v112)).

**A caixa.** O set do MESSAGES volta ao OK de fábrica (`0x01E49996`, que o chama em `0x01E49A00`), e o desvio
depois do set (`b_menu_marca`, `0x01E49A86`) chama o `aprs_caixa_abre`: o item vai ao TO (`b[0x14BFA]` = 5)
com o tipo 7 (`b[0x14C00]`), e o editor recebe o TO gravado (`aprs_texto_le`, até 9) ou nada (até 37). O
resto do estado da edição é o da abertura do MESSAGES (`0x01E49B20..0x01E49B32`: editando, o valor 0 e os
campos do digitado zerados), que o laço não mexeu. O desvio devolve 1 e segue para o redesenho (`0x01E49C7C`),
sem a limpeza que o OK de fábrica faz ao abrir um item de texto (`LIMPA(2)` em `0x01E49B1C`): a tela do RX
fica no LCD. Daí em diante as teclas são as do editor de fábrica (o # alterna ABC e 123, o EXIT apaga), e o OK
chama o set do TO (`aprs_dest_grava`). Com a caixa da mensagem, ele a grava no registro com o número seguinte e
arma o envio (`'A'`, se há indicativo e mensagem); com a do TO, grava o destinatário, vazio inclusive. Da caixa
ele não chama a saída do editor (`LIMPA(2)` e `0x01E3C7AA`), e pede a volta.

**O desenho.** Com a caixa aberta, a tela B desenha só o editor, de `y = 56` para baixo, numa borda âmbar de 2
px, com o título da caixa no lugar do número e do nome do item (`menu_cena`); a barra de cima (`desenha`), o
resumo (`b_lado`) e o resto do menu ficam calados (`calado`). O EXIT que cancela passa por duas limpezas de
fábrica, `LIMPA(2)` em `0x01E4D524` e a saída do editor em `0x01E4D528` (`0x01E3C7AA`: a bateria, `LIMPA(5)`,
que apaga de novo tudo abaixo da barra, e a tela). O `gancho_limpa_caixa`, na primeira, faz as duas fora da
caixa, na mesma ordem, e a segunda vira nop. A `0x01E3AC52`, no mesmo caminho e no do OK, só zera
`0x14A34..0x14A49` e marca `b[0x14686]`.

**A volta.** O rádio só transmite com o menu fechado (a entrada da TX, `0x01E41022`, fecha o menu), e a tela
volta pelo OK injetado na leitura das teclas do laço do sinal (`gancho_teclas`, `0x01E46280`): apertado 5
leituras (a fábrica só aceita a mesma tecla em três seguidas) e solto 11, para o toque curto (`0x01E60369`: 17)
sair no solto. O tratador das teclas da tela principal (fora do `tbh` dos modos, que vai de 1 a 20: o modo 0
cai em `0x01E4BE1C`, com o `tbh` dos eventos em `0x01E4BE28`) leva o 17 à entrada do menu (`0x01E4CBA2`), que
reabre na pasta APRS (`menu_abre`: o menu fechou dentro dela). Nos grupos, o OK entra na pasta; na pasta, o
gancho põe o item no MESSAGES (`b[0x14BFA]` e `h[0x14BFC]` = 2, tipo 0) antes do OK, que abre o item, e o OK
seguinte chama o set, e a tela volta. A volta espera o envio acabar (`b[0x14BF0]` e `b[0x1533C]` em 0) e só
aperta na tela principal ou no menu; uma tecla de verdade ou o PTT desistem, e depois de 7 OKs ela desiste
sozinha (o caminho pede 4 depois do envio, e 2 depois da caixa do TO ou do EXIT). O bipe das teclas
(`0x01E38B4C`, por onde passa também o do OK do menu, `0x01E38BD4`) só toca com o BEEP PROMPT (`b[0x14B72]`, 0
ou 1) ligado: a volta o põe em 0 e guarda o valor no bit 7 do `b[0x14BEF]`, e a entrada da tela o devolve. Nada
dela grava os ajustes com o bipe em 0: a entrada do menu e o OK que abre um item não gravam, e a tela o devolve
antes do OK que a fecha.

**Onde mora o estado.** No `0x9046` dos ajustes (`b[0x14BF2]`: a caixa nos bits 1:0, o FILTER desligado no 2,
a volta no 3) e no `0x9043` (`b[0x14BEF]`: as leituras do OK injetado e o bipe), livres pela varredura da v111
e fora dos 32 B que o cabo grava. A partida e os ajustes de fábrica zeram os dois, com o `0x9044` e o `0x9045`
(`zera_envio`).

**O espaço e a pilha.** Os 78 B livres do `.livre` não davam. Saíram o MESSAGE e o SEND (56 B da tabela do
menu, 12 do `menu_textos` e as rotinas deles), o rodapé com o P ficou menor que o de S, B e F, a caixa usa o
desenho do editor do menu, e o desenho dos rótulos e das colunas do espectro (`b_esp_rotulos`, `b_esp_coluna`,
`esp_pontos`, `esp_passo`, `esp_coluna` e as duas tabelas, 356 B) foi para o `.vozes`: só os ganchos do
espectro que já moram lá os chamam, e o espectro só roda no modo 20 ([seção 15](#15-vozes-fora); a `4g`
confere que nada do `.text` nem do `.livre` chama o `.vozes`). Ficam 34 B no `.livre` e 70 no `.vozes`. A
pilha: interface 740, laço do sinal 620, partida 696, e o set do MESSAGES 728 de 740.

**Os acertos da v114**, do teste do dono na v113:

- **O som mudo na volta.** Com o SQL aberto, depois da caixa do TO ou do EXIT que cancela a tela voltava sem
  som até a próxima volta por uma transmissão. O laço da tela para o laço do sinal, e o áudio do chip e o
  amplificador só voltam quando a recepção entra no estado 4 (`0x01E47E0A`, o áudio; `0x01E47E1A`, o pedido do
  amplificador): o OK que fecha a edição sintoniza de novo (`b[0x15367]` = 0, `0x01E49A86`). A tela abria
  antes de tudo isso assentar; depois da transmissão a volta já esperava o fim da TX e passava por mais OKs. Agora
  a volta só aperta com nenhum bipe tocando (`b[0x14924]`) e a recepção fora da sintonia (o estado 2 ou mais), e
  fica um ciclo parada antes do primeiro OK; o EXIT que cancela também sintoniza de novo, como o OK de fábrica.
- **O # segurado** age aos 0,6 s com a tecla ainda apertada, como o EXIT segurado (`ESPERA_CERQ` no laço). A
  saída não espera soltar: o # vai para a tecla presa (`b[0x14BF1]`, o `0x9045`, que até a v113 era só a marca do
  EXIT segurado no editor e agora guarda o código cru + 1 de qualquer tecla), e o `gancho_teclas` o devolve como
  "nenhuma" até soltar, para o editor não o ler como a troca de ABC e 123. A v112 dizia que generalizar a espera
  do EXIT custava 90 B: medido de novo, dá o mesmo tamanho de medir na saída.
- **A tela preta com o traço.** A entrada do menu limpa embaixo da barra (`LIMPA(2)` em `0x01E4CBAE`: preto de 16
  a 128 e um traço branco em y 55), e na volta o menu calado não desenha por cima. O `gancho_limpa_volta` pula
  essa limpeza com a volta pedida: a tela principal fica até a tela do RX voltar.
- **O espaço**: as legendas do rodapé numa cadeia só, separadas por 0, no lugar dos dois vetores de ponteiros (34
  B a menos). Sobram 14 B no `.livre`; a pilha fica em 740, 620 e 696, e o set do MESSAGES em 732 de 740.
- **A tecla presa da v114 travou o teclado (v115).** A marca soltava na primeira leitura sem a tecla, e a leitura de
  fábrica (`0x01E43D50`) às vezes devolve 0 com a tecla apertada (`0x01E43D5E`: o bit 5 de `[obj+4]` desligado; a
  fábrica aguenta porque só aceita a mesma tecla em três leituras seguidas). Com o # ainda apertado, a fábrica
  passava a vê-lo e, aos 100 passes, mandava o código longo do # (o 2, `0x01E6037B`), que na tela principal e no
  menu vai a `0x01E49630`: a trava do teclado, `b[0x14B87]` (o `0x901B` dos ajustes, gravado), alternada entre 0 e
  1. Lido pelo cabo no rádio do dono, o registro de ajustes em uso só diferia do anterior nesse byte. Desde a v115
  a marca é uma conta regressiva de 5 (`b[0x14BF1]`): enquanto ela não zera, toda leitura vale "nenhuma"; cada
  leitura sem tecla desconta 1, e qualquer leitura com tecla, a falsa inclusive, volta a 5.

### O apito e o estalo do laço (v116 a v124)

**A comparação com o UV-17L.** Na mesma frequência, com o tráfego real e os mesmos ajustes de menu, o UV-17L do
dono, com firmware nosso (o mesmo BK4819 e a rotina deste laço portada), lia uns 9 de cada 10 pacotes, e o BJ 1 ou
2: a conclusão da v99, o teto do modem, estava errada. Os registradores do UV foram lidos pelo console dele com a
tela MESSAGES aberta, e os do BJ reconstruídos das 154 escritas de `0x01E39D82` (a partida em
`0x01E5653C..0x01E56794`, os ganchos e o `filtro_rx`). As versões de diagnóstico v116 a v122 os trocavam pelo valor
do UV, primeiro juntos e depois um por estado da tecla 0:

- **O `0x37`** (TRM do BK4819, seção 12: bits 11 a 8 a tensão dos reguladores ANA, VCO, RF e PLL, 7 a 4 o desvio de
  cada um, 2 o DSP, 1 o cristal, 0 o bandgap): o BJ grava `9D1F` no RX (`0x01E466D0`, a volta de sintonizar; o TX,
  `9F1F`), com o regulador do PLL desviado, o de RF em 2,4 V e o bit 15, sem documentação; o UV, `1F0F`. Com o
  regulador do PLL ligado (`9D0F`, `9C0F`, `9F0F`), sem o bit 15 (`1D1F`) ou com o do UV, o receptor do BJ cala. O
  RF em 2,7 V (`9F1F`) não muda nada. O `0x1F` e o `0x3E` do UV iam junto na v116, que também calou.
- **O `0x1D`** do UV (`0000`; o BJ grava `E555`, o código da FI de 4,23 kHz do `0x3D`) põe um zumbido, os harmônicos
  de uma fundamental de 120 a 165 Hz.
- **O `0x2F`** do UV (`F49B`, o padrão do chip; a partida do BJ grava `9890` em `0x01E56620`) sobe muito o áudio
  demodulado, e foi o único que melhorou a leitura. Desde a v123 o FILTER o grava, e o `filtro_rx(0)` devolve o
  `9890`.
- O `0x2A`, o `0x42`, o `0x1C`, o `0x2C`, o `0x3A`, o `0x53`, o `0x4A`, o `0x26`, o `0x49` (a janela do AGC) e o `0x7B`
  (a tabela do RSSI) não mudaram nada. O `0x48` ficou de fora (o BJ o regrava em `0x01E39E20`), e os do squelch e do
  TX também.

**O apito e o estalo.** Com o `0x2F` do UV, a portadora de qualquer rádio saía com um estalo a cada ~61 ms, que
nem o RX GAIN, nem o MODEM GAIN, nem o PWM da luz, nem o CRYSTAL FINE (−2000 a +2000) mexiam. Com o RX GAIN em MIN
(seção 28) o chiado cai, e na tela MESSAGES com o FILTER ligado apareceram, mesmo sem sinal, o estalo e um apito.
Medidos numa gravação do dono: o apito é um tom de 500,0 Hz com os harmônicos (1000, 1500, 2000 e 2500 Hz) e, em volta
de cada um, linhas a ±16,7 Hz; o envelope bate a cada 60 ms. Sem o FILTER o apito fica fraco, e na tela principal não
existe. É o laço: ele lia o 0x0C logo depois de cada tique de 2 ms (o `ESPERA_2MS(1)`), e cada leitura leva 1,36 ms
no BJ (a do UV, ~0,3 ms), então o barramento do BK4819 ficava ocupado 2/3 do tempo num ritmo de 2 ms; o rearme do
modem esperando o sync, 4 escritas (5,4 ms), vinha a cada 52 ms mais as escritas, 60 ms. O tráfego vaza para o áudio
demodulado, e os harmônicos caem em cima dos tons do APRS.

**A correção (v124).** O laço lê o 0x0C a cada 20 ms (`olha`): o aviso de quase cheia vem com 4 palavras, ~53 ms
antes de a FIFO de 8 palavras encher, e a 1200 bps cada leitura de 4 palavras tira mais do que 20 ms trazem. O rearme
esperando passa a 100 ms: um preâmbulo de 113 ms ainda pega as duas polaridades, e o estalo dele só acontece antes de
um pacote começar (recebendo, não há rearme até o fim do quadro do chip). O registro de quem acabou de sincronizar
(`h.linha`, pelo `0x0B`) passa a ser lido até 20 ms depois do sync, ainda nas flags, e o `hdlc_bit` acha a flag sozinho
de qualquer jeito. Com o RX GAIN em MIN e o FILTER, o apito some. O `teste_rx.py` roda o laço inteiro assim, sem
perder bit.

**O espaço.** O seno de 64 pontos do envio (o `dac_bloco`) guarda só o primeiro quarto, 17 pontos (o segundo quarto o
espelha, e a segunda metade é a primeira negativa; os 64 saem iguais, conferidos um a um), e mora no `.vozes`, na
sobra do C1. Sobram 22 B no `.livre`; a pilha fica em 740, 620 e 696 B, e o set do MESSAGES em 740 de 740 (o `olha`).

### O barramento do BK4819 (v125)

A escrita de registrador (`0x01E39D82`) e a leitura (`0x01E407C0`) mandam bit a bit pelo `0x01E39D22`, que só elas
chamam (7 chamadas: 6 da escrita, 1 da leitura). Cada bit pega o endereço da porta do SCK e do SDATA pela
`0x01E001BA` (o pino / 16, numa tabela em `0x01E006D0`) e espera duas vezes pela `0x01E38554` com `r0 = 7`, que
multiplica por 4 ou por 16 (conforme `h[0xD408]`) e dá tantas voltas de `nop` em `0x01E35E62`. As quatro esperas de
cada bit (`0x01E39D60` e `0x01E39D70` no envio, `0x01E40844` e `0x01E4085C` na leitura) passam a `r0 = 1`, 4 ou 16
voltas, nunca 0 (que daria 2^32); a do começo, a do fim e a da troca de direção do SDATA ficam. O BK4819 aceita o
SCK até 8 MHz, com 25 ns em alto e em baixo (TRM, tabela 2-1). O `conferir.py` (4w) confere cada sítio e que a
instrução seguinte é a chamada. No rádio, nada mudou além disso: a leitura do APRS ficou como estava.

### O estalo de 60,50 ms: o AGC automático (v126)

**A correção da v124.** O estalo que se ouvia com a portadora de um rádio colado não era o rearme da tela
MESSAGES. Numa gravação do dono na tela principal (onde aquele laço nem roda), com uma portadora comum, os estalos
fortes vêm a cada **60,50 ms**, estáveis dentro de 0,8 ms, do começo ao fim. Numa gravação antiga da MESSAGES, o
mesmo período atravessa um pacote sem perder o compasso: um período só explica os estalos de antes e de depois, 12
períodos adiante, com erro de 1,4 ms. Nas gravações de outro Baofeng ouvindo o BJ e o UV-17L, nenhum trem; e o BJ
estala com qualquer rádio transmitindo. O estalo nasce no receptor do BJ. 60,50 ms são 3 x 2^19 ciclos dos 26 MHz
do cristal do BK4819 (60,495 ms); os tempos do JieLi são múltiplos de 2 e de 10 ms. O apito de 500 Hz da v124, esse
sim, era o laço.

**A v126** passou, pela tecla 0 da MESSAGES, pelo AGC fixo (o `0x7E`: bit 15 o modo fixo, bits 14:12 o degrau; a
partida grava `0x303E`, automático, e nada mais o grava além do espectro, que o guarda e devolve) no degrau de cima
(`B03E`) e no 2 (`A03E`), pelo AFC desligado (`0x73` bit 4; a fábrica nunca grava o `0x73`), pelos dois juntos, e
pelo `0x7E` e pelo `0x77` do UV-17L (`32EE` e `88EF`; o BJ grava `CCEF`, o squelch por RSSI e ruído). O dono: os
estados com o AGC fixo acabam com o estalo, e o do AFC desligado, não. O `0x51` não serve para desligar o detector
de tom (é a configuração do tom de TX); o de RX roda sempre, em 55,1 Hz sem tom no canal, para cortar a cauda.

**Desde a v128**, o FILTER ligado grava `B03E` no `0x7E` (o AGC fixo no degrau de cima, o mesmo em que ele fica
com o sinal fraco da rede) e a saída devolve o `303E`. Na placa do BJ, com o PLL sem o regulador interno, cada
troca de degrau do AGC vira um estalo no FM; no UV-17L, com o regulador, não.

### Os registradores do sintetizador (v127)

O que ainda diferia entre o BJ e o UV-17L, fora do que já foi testado, é do sintetizador e da FI, e só a partida
grava: o `0x1F` (a bomba de carga do PLL nos bits 3:0; BJ `865A`, UV `5454`), o `0x3E` (BJ `94C6`, UV `A037`) e o
`0x1E` (BJ `4C58`, UV `4C51`). Na v116 eles foram junto com o `0x37` do UV, que cala o BJ. A v127 os passou pela
tecla 0, separados e juntos, e com o regulador de RF em 2,7 V (`0x37` = `9F1F`), recalibrando o VCO a cada troca
(o `0x30` desliga e volta). O `0x1F` do UV sozinho, ou com o `0x3E`, deixa o receptor surdo; com os três, ele ouve.
Os outros que diferem não pesam no RX: `0x44`, `0x45` e `0x74` (o EQ do TX), `0x46` (o VOX) e `0x4D` a `0x4F` (os
limiares do squelch). Nenhum estado decodificou a rede, mas isso não prova nada: a v127 ainda tinha o defeito do
laço da v128.

### A auditoria do laço do APRS RX (v128)

Uma auditoria independente do laço da tela MESSAGES, com uma imitação ajustada ao rádio (o tique de 2 ms, a espera
até o tique seguinte, o custo de cada acesso ao chip e os dois jeitos possíveis do aviso de quase cheia: a cada
palavra com a FIFO no limite, ou só na palavra que a leva ao limite), achou:

- **O aviso velho e a FIFO lida vazia (v124 a v127).** O laço zera os avisos (`0x02`) antes de ler as 4 palavras;
  uma palavra que entra durante as leituras marca um aviso novo. Com o `0x0C` lido a cada 20 ms, a verificação
  seguinte achava esse aviso e lia 4 com 2 na FIFO: leituras vazias, lixo no `hdlc_bit`, o quadro abortado sem
  contar como BAD, e a fase travada a captura inteira, com o P contando normalmente. Agora, depois da 4ª leitura,
  `REG_W(0x02, 0)` e `f |= REG_R(0x02) & 0x2000`: o aviso velho sai e só o fim do quadro do chip fica. O aviso
  segue com 4 palavras (`0x5E` = `0x0204`): com 2, como uma versão intermediária tentou, a FIFO travaria se o
  aviso do chip for só na palavra do limite.
- **O rearme sem conferir o aviso.** O rearme de quem espera rodava até 20 ms depois da última leitura do `0x0C`,
  e um sync chegado nesse meio era apagado com o pacote. Agora o laço lê o `0x0C` a cada 20 ms e, entre as
  leituras, só desenha a tela; o rearme sai só no ramo "li o `0x0C` sem aviso".
- **A polaridade lenta.** Com o rearme só nas leituras, cada polaridade ficava ~120 ms armada, e um preâmbulo
  mais curto que ~150 ms começado na polaridade errada se perdia. Agora troca a cada 40 ms (a segunda leitura),
  e um preâmbulo de ~55 ms pega as duas. O UV-17L troca a cada 50.
- **O apagamento de setor no meio da captura.** Uma rajada que atravessa a troca de setor do histórico fazia o
  `hist_grava` apagar o outro setor (dezenas de ms) no meio das palavras do aviso, e a FIFO transbordava. Agora o
  setor se apaga num bloco no fim de cada volta com aviso, com a FIFO recém-lida, e, com o laço parado, logo
  depois de uma leitura sem aviso.
- **O texto longo.** Um `/A=` perto do 100º caractere passava do `TEXTO_MAX` sem o 0 do fim (no UV, um buffer
  maior e o corte). O `guarda` grava o 0 no `TEXTO_MAX`.
- **Pendentes:** a correção de bit "conserta" para um conteúdo errado cerca de 0,9% dos quadros com dois tons
  trocados (igual no UV); o filtro de cópias compara o tempo desde a partida, e o histórico sobrevive ao desligar
  (o UV já guarda a partida no registro); e o tempo real do `APAGA_SETOR` não foi medido.

**O espaço e a pilha.** A tabela dos degraus do RX GAIN foi para o `.vozes`, e a variável que lembrava o BAD e o
FIX saiu (o laço compara com o `num[5]` e o `num[6]` do último desenho): a pilha do set do MESSAGES ficou em 732 de
740 B. **O teste.** O `tests/teste_rx.h` imita agora o tique de 2 ms, a espera até o tique seguinte e 0,3 ms por
acesso, conta a leitura da FIFO vazia (o `teste_rx.py` a reprova) e, com `RX_BORDA` no ambiente, o aviso só na
palavra do limite; o `teste_rx.py` roda os dois. A v125 falha 20 verificações nessa imitação, com a FIFO vazia em
quase todo cenário; a v128 passa com 0,1, 0,3 e 1,36 ms por acesso.

### A captura crua: por que o BJ lê mal o UV-17L (v129 a v136)

Medir na rede dava um número por rodada: as estações variam, as amostras eram pequenas, e o que parecia melhora de
uma versão era ruído. As versões de diagnóstico mudaram a pergunta para o que o modem entrega de fato. A v132 parou de
decodificar: cada sync vira um registro no histórico com as 50 primeiras palavras cruas da FIFO (800 bits de linha,
com a polaridade e a hora), e o histórico se lê pelo cabo (`R` estendido de 24 bits em `0xD6000..0xD7FFF`). A v133
dispara na linha parada, o que a portadora muda do UV faz, e a v134 grava 20 registros seguidos, 13,3 s quase contínuos.
A v135 e a v136 passam por estados na tecla 0 e guardam só os trechos com menos de 320 trocas em 799, porque o chiado
puro fica perto de 390.

- **Os bits crus trazem quadros do UV perfeitos**, com o FCS certo, e o firmware os decodifica quando os recebe de
  volta num teste no PC. O decodificador não é o problema, e o preâmbulo de 40 flags chega sem erro.
- **Os que falham têm o demodulador puxando para um tom**: as flags saem 6:2 em vez de 7:1 num ponto qualquer do
  quadro e, no pior trecho, a linha fica presa ~130 ms. Não é áudio sumindo nem a gravação na flash, que caiu no meio
  de um quadro perfeito. O sintoma é o de uma deriva de frequência do receptor.
- **O placar por estado**, por pacote: FILTER 5/18, FILTER desligado 1/6, AFC desligado 0/6, filtro de DC do RX
  desligado 3/7 (e um quase), tela apagada 1/5, `0x1F` com a bomba de carga no máximo (`0x865F`) 1/5, no mínimo
  (`0x8653`) 1/5, regulador do cristal da Beken (`0xA65A`) 0/5. O bit 1 do `0x0C` também não segue o squelch na tela
  MESSAGES (v130), mesmo no SQL 1, e o **P** conta sobretudo syncs falsos no chiado.

**A conclusão** é o limite da placa: o PLL do BK4819 sem regulador próprio, o que já aparecia no `0x37`, que a placa
do BJ pede com o LDO do PLL em bypass ([O apito e o estalo do laço](#o-apito-e-o-estalo-do-laço-v116-a-v124)). A saída que sobra é um demodulador
AFSK por software, mas o áudio de RX não chega ao JieLi: as entradas analógicas PA0 e PA1 estão livres e pediriam um
fio soldado. Da investigação ficaram na v137 as duas ajudas baratas: o FILTER com o filtro de DC do RX desligado
(`0x7E` = `0xB038`) e a tela parada 2 s depois de cada sync (`sync_em`).

### As cópias entre partidas, o `{nn` e o CALLSIGN (v138)

- **A sessão.** O `registro_igual` só descarta a cópia dos últimos 30 s, mas a hora do registro é o `TIQUE_MS`, o tempo
  desde a partida: um registro de outra partida com a hora um pouco menor bloqueava o mesmo pacote. O registro guarda a
  sessão em que entrou no `sobra[0]`, e como a comparação é do registro inteiro, a cópia só cai dentro da mesma
  sessão. A sessão é a do último registro mais 1 numa entrada nova; na volta da caixa ou do ack ela continua, para a
  cópia do digipeater depois do ack seguir descartada. Ela vai nos bits 23:16 do modo, e o `num[1]` serve de buffer,
  porque a pilha do laço está no limite. Custou 188 B, e por isso só coube na v138.
- **O `{nn`.** Na mensagem para outra estação, o `aprs_texto` para no `{`, como já fazia na mensagem para mim. O `{`
  não existe na fonte e aparecia como `?`.
- **O CALLSIGN antes.** Sem indicativo, o `quadro_aprs` não monta pacote, e o envio armado subia só a portadora. O
  `aprs_dest_grava` só arma com indicativo, e o `aprs_caixa_abre`, sem ele, abre o editor do CALLSIGN (o item 0) na
  mesma caixa: o `aprs_ind_grava`, com a caixa da mensagem pedida, grava sem fechar o editor, e o desvio do OK chama
  o `aprs_caixa_abre` de novo, que agora abre a mensagem. Vazio, o CALLSIGN pede de novo; o EXIT volta à tela.

## 25. A pasta AUDIO: o EXPANDER e a NOISE GATE, e o que é a NR (v79)

**O EXPANDER** é o expansor do áudio de RX do BK4819, o gêmeo do compressor da pasta MIC: abaixo do ponto
de 0 dB, cada 1 dB a menos vira 2, 3 ou 4 (LOW, MID e HIGH: 1:2, 1:3 e 1:4 nos bits 15:14 do `0x28`, pela
documentação da comunidade do UV-K5). Ele desfaz a compressão de quem transmite com compander e cala o
chiado nas pausas; com uma estação comum, a voz fraca fica mais fraca. Liga pelo mesmo bit 3 do `0x31` que
o compressor, e só com ele o compressor fica na razão 0 (desligado). Ligado, os bits 13:9 do `0x28` vão a
`10101`, os da receita do UV-K5 (`0x6B38`, o ponto de 0 dB em 86); desligado, ficam os de fábrica.

**A NOISE GATE** é a porta de ruído do áudio de RX: pela tabela oficial da Beken citada na issue 739 do
firmware do UV-K5 v3, o bit 8 do mesmo `0x28` a liga e os bits 7:0 são o nível; os 11:9 são o filtro de
DC (`101` no RX), e os 13:12 não têm descrição. A partida grava `0x0B40` (`0x01E565F2`): o expansor
desligado e a porta ligada no nível 64. DEFAULT é isso; OFF desliga o bit 8; LOW, MID e HIGH usam os
níveis 32, 76 e 88. O nível é o limiar: quanto maior, mais corta. Na v80 o HIGH, em 160, deixou o rádio
mudo, e na v81 o MID e o HIGH baixaram de 96 e 160 para 76 e 88 (na v79 eram só LOW e HIGH, 32 e 128).

**No rádio.** O padrão é o de hoje: sem mexer nos itens, o `0x28`, o `0x29` e o `0x31` ficam como a partida
de fábrica os deixa. Só a partida escreve no `0x28` e no `0x29` (`0x01E565F2`, `0x01E565FC`), e o
espectro não os guarda. O `aplica_audio` (o antigo `aplica_mic`) põe tudo na partida, no set dos itens e
nos ajustes que chegam pelo cabo. Os níveis ficam em dois bytes dos ajustes que nada de fábrica lê nem
grava (a varredura da v59): o EXPANDER no `0x9034` (`b[0x14BE0]`), como `0xC0` + o nível, e a NOISE GATE no
`0x9031` (`b[0x14BDD]`), como `0xE8` + a opção (0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; o `0xE0` da v79,
com outra ordem, vale DEFAULT). Sem a marca vale o de fábrica, OFF e DEFAULT: o RESET deixa
208 e 0. Os dois entram no grupo AUDIO, em ordem alfabética antes do NOISE REDUCTION, e a tabela do menu
passa a 92 de 96 vagas. A pilha não muda.

**No CHIRP**, "Expander" e "Noise gate" vêm logo depois da Noise reduction, como bytes crus com a marca (o
molde do Modem gain). A classe base chama o `0x9031` de noise reduction e o `0x9034` de FM interrupt, mas
nenhum dos dois vale no BJ-8300: a noise reduction dele é o `0x9032`, e o FM interrupt é só do RT-920. Um
`1` que a base tenha gravado no `0x9031` lê DEFAULT.

**O APRS.** O decodificador do chip provavelmente pega o áudio antes desses blocos (na v71, desligar o
de-ênfase não mudou nada), e a tela do APRS não mexe no `0x28`.

### O que é o bit 0 do `0x31`, e o que é a NR

**Até a v78 esta documentação chamava de NR o bit 0 do `0x31`. Ele é do AM.** As quatro escritas
(`0x01E44078`, `0x01E440A2`, `0x01E4B0B8`, `0x01E4B0DE`) são das duas rotinas que põem o receptor em AM ou
em FM: `0x01E4404E` (pela entrada `0x01E440C4`: r0 = 1 é AM) e a do espectro (`0x01E4B0A0`, logo depois da
troca de AM/FM dele, `0x01E4B04C`). Em AM: o bit 0 do `0x31` ligado, `0x42` = `0x6F5C`, `0x2A` = `0x7434` e
`0x2B` = `0x0500` (sem o passa-alta de 300 Hz e sem o de-ênfase do RX); em FM, o bit 0 desligado,
`0x6B5A`, `0x7400` e `0`. A partida grava `0x6600` no `0x2A`. O laço do sinal põe o AM ao começar a
receber (`0x01E47B74..0x01E47BC6`) na faixa aeronáutica (108 a 136 MHz) ou, de 18 a 1000 MHz, com o RX
MODULATION (`b[0x15E2F]`, o get `0x01E3D10C`) em 1, e põe o FM no resto e ao voltar a sintonizar
(`0x01E466B6`).

**A NOISE REDUCTION é a redução de ruído do microfone, no TX, e roda no JieLi.** O item grava o bit 0 de
`b[0x14BDE]` (o `0x9032`; o get `0x01E3D0E0`), que tem dois leitores: o ícone da barra (`0x01E3B154`) e a
ida do PTT (`0x01E478F8`, logo depois do ganho do microfone, `0x01E477D8`), que monta o caminho do
microfone com `0x01E42080(0, NR, 4, 17)`. Provado no desmontado:

- o microfone entra no ADC do JieLi (canal MIC, aberto em `0x01E33C2A` por `0x01E41CBA`) a 16 kHz, em
  blocos de 256 amostras de 16 bits a cada 16 ms, entregues pela interrupção de áudio (`0x01E32488` →
  `0x01E34180`) ao `0x01E41C06`;
- com a NR em 0, cada bloco vai direto ao DAC (`0x01E41BA0` → `0x01E321F8`); em 1, à tarefa `aec` do SDK
  (`0x01E24522`), cuja saída vai ao DAC (`0x01E41BE8`). Do DAC à entrada de microfone do BK4819 é a fiação
  (suposição);
- a supressão (`0x01E23168`, rodando em `0x01E240BE`) é por faixa de frequência, com FFT de 512 e passo
  de 256: o ganho de cada faixa sai da estimativa de ruído com o piso em 0,02 (−34 dB), a força em 1,8 e o
  ganho de saída em 2,5, constantes da inicialização (`0x01E245F8`). Os pesos de ~32 KB em
  `0x01E1C02C..` são dela;
- o item só passa 0 ou 1. Há uma tabela de oito níveis (`0x01E41D26`), mas o 1 é sempre o usado, e não se
  achou quem leia os dois campos dela que pareciam a força;
- o caminho é desmontado no fim do TX (`0x01E445AC`) e só é montado com a licença `b[0x146A0]`, conferida
  na partida contra o identificador do chip.

**O áudio recebido não passa pelo JieLi.** No firmware de fábrica, o ADC do JieLi só lê o microfone (no
TX) e a entrada de linha do rádio FM interno dele (`0x01E571E4` → `0x01E33EFC`); o fechamento do squelch
(`0x01E47E8E..`) só mexe no BK4819 e no amplificador. Um demodulador de APRS em software precisaria do
áudio do BK4819 numa entrada do JieLi, e se a placa o liga a alguma, o firmware nunca a lê.
### A NR com níveis, na pasta MIC (v80)

Como a NOISE REDUCTION é do microfone, ela passou à pasta MIC, com OFF, DEFAULT, LOW, MID e HIGH no mesmo
byte do item de fábrica (`b[0x14BDE]`, o `0x9032`; o item 48 com o get, o set e as opções nossos, como o
ROGER e o SCRAMBLE): 0 OFF, 1 DEFAULT, 2 LOW, 3 MID e 4 HIGH. DEFAULT é o ligado de fábrica. A ida do PTT
passa o byte à montagem do caminho do microfone, que o trata como "ligada" se não for 0 e como índice da
tabela de presets de `0x01E41D06`, que pula o que passa de 7 (`0x01E41D08`) e cujos campos nada lê. Acima
de 4 (o RESET deixa 200), o byte vale DEFAULT, como a fábrica o trata (ligada; o menu de fábrica, que só
olhava o bit 0, mostrava OFF).

Os níveis mexem nas duas constantes do núcleo que decidem o quanto cortar. A inicialização da supressão
(`0x01E41E4E`) grava no bloco dela `[attr+120]` = 0,02 (`0x3CA3D70A`, o piso do ganho de cada faixa, −34 dB),
`[attr+124]` = 1,8 (`0x3FE66666`, a força), `[attr+128]` = 2,5 e `[attr+132]` = 0,3, e chama `0x01E245F8`
com `r0` = `attr` em `0x01E42078`; dali o piso e a força vão ao núcleo (`0x01E23168`, chamado em
`0x01E248AE` com os dois em `r2:r3`). A chamada passa pelo `gancho_nr_inicia`, que em LOW, MID e HIGH troca
os dois e segue em salto de cauda, com `r0..r3` como vieram:

| Nível | Piso | Força |
|---|---|---|
| DEFAULT | 0,02 (−34 dB, o de fábrica) | 1,8 |
| LOW | 0,1 (−20 dB) | 1,2 |
| MID | 0,05 (−26 dB) | 1,5 |
| HIGH | 0,01 (−40 dB) | 2,5 |

LOW e MID cortam menos que o DEFAULT, e HIGH mais. A escolha dos valores é de ouvido: a fórmula do ganho
(`g = s² / (força + (1 − força)·s²)`, limitado pelo piso) mostra o sentido, não o resultado no ar.

**Na barra de cima**, a NR e a NOISE GATE ganham etiquetas: fora em OFF; no DEFAULT, na cor das outras;
em LOW, MID e HIGH, verde, amarela e vermelha. Os dois níveis vão no byte `nr` da `struct estado`
(bits 3:0 e 7:4), que está no caminho mais fundo da pilha e não podia crescer, e a etiqueta é uma rotina
separada: embutida duas vezes, levava o quadro da barra de 44 a 52 B. Sem lugar antes da tensão, ela não
entra. As raízes continuam em 740, 620 e 696 B.

**Os nomes das pastas MORSE e APRS (v83).** Os itens delas perderam o prefixo, que a pasta já diz: CALLSIGN,
DECODE, MESSAGE, PATH, RX, SEND, SSID e TO na APRS, e MESSAGE, SEND, SPEED e TONE na MORSE. MESSAGE e SEND
existem nas duas, e o `montar.py`, que achava cada item pelo texto que o rádio mostra e recusava dois iguais,
passou a achá-los pela chave interna (`nome='APRS MESSAGE'`), com o texto num campo `texto` que ele confere
contra o título do firmware (`rotulo`); a prévia desenha o texto, e o `conferir.py` confere as marcas e os
textos de cada posição pela chave.

**A ordem no menu (v82).** As opções da NOISE GATE e da NR vão em ordem de quanto cortam: a NOISE GATE em
OFF, LOW (32), DEFAULT (64), MID (76) e HIGH (88), e a NR em OFF, LOW, MID, DEFAULT e HIGH (o DEFAULT de
fábrica corta mais que o MID). O código gravado não muda (0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; na NR, o
1 continua sendo o ligado de fábrica): o get e o set do menu (`porta_menu_le`, `nr_menu_le`) passam da posição
ao código por uma tabela, e a barra de cima e o `0x28` usam o código. No MODEM GAIN e na tela do APRS, o MEDIUM
e o MED viraram MID, como nos outros itens.

**O RESET (v82).** SYSTEM > RESET tem VFO e ALL. Os dois põem os ajustes de fábrica (`0x01E4842E`: os 32
primeiros bytes do bloco `0x9000` de `0x01E607B1` e os 39 seguintes de `0x01E603C3`), e o VFO também os VFOs
(`0x01E3A5C0`); o ALL, além disso, apaga o bloco de 32 KB do endereço 0 (o comando `0x52` da flash em
`0x01E4324C`, os canais) e grava os canais padrão (`0x01E48336`). Nenhum dos dois chega aos setores do
`0xC1000` em diante: os bancos, o WATCH, o VFO da C, o Morse, o APRS e o histórico ficam. Os bytes dos
nossos itens voltam ao padrão de hoje pela marca de cada um, e o `gancho_ajustes`, logo depois dos ajustes de
fábrica, desarma o envio e reaplica o áudio, o cristal e a luz. O reset liga o TDR (o 1 da tabela), e com o
WATCH em SINGLE o `gancho_ajustes` o zera desde a v82 (o mesmo vale para um upload do CHIRP).

### A DE-EMPHASIS (v85)

A pasta AUDIO ganhou a **DE-EMPHASIS**, a de-ênfase do áudio de RX em FM: ON, a de fábrica, e OFF. O `0x2B`
tem os filtros do áudio de RX; pela documentação da comunidade do UV-K5, os bits desligam (10 o passa-alta de
300 Hz, 9 o passa-baixa de 3 kHz e 8 a de-ênfase). A fábrica só o grava na troca de AM e FM (`0x01E4404E`: 0
em FM, em `0x01E440BE`, e `0x0500` em AM, em `0x01E44090`) e na do espectro (`0x01E4B0A0`: as mesmas, o FM em
salto de cauda em `0x01E4B0FC`); a partida não o toca. As duas escritas do FM passam pelo `gancho_2b_fm`, que
põe o valor do item, e o `aplica_audio` também o põe quando o rádio está em FM (o bit 0 do `0x31`
desligado); o AM fica com o `0x0500` de fábrica.

Conferido no rádio na v84, onde o item era um teste (RX FILTER, com três opções): com o bit 8 o áudio fica
bem mais agudo, ou seja, a de-ênfase vem ligada de fábrica e o bit a desliga; o bit 9 não muda nada que se
ouça e saiu (o corte em 3 kHz que as gravações mostram está em outro estágio).

O item mora nos bits 3:2 do byte do EXPANDER (`0x9034`, 1 = OFF), com o nível do expansor nos bits 1:0: a
marca passa a ser só o nibble alto, `0xC`. O `0xC0` a `0xC3` de antes vale ON, e o 208 (`0xD0`) do RESET
continua sem marca (EXPANDER OFF e DE-EMPHASIS ON). O driver do CHIRP ganhou a De-emphasis, e o Expander e
ela gravam cada um o seu campo sem mexer no outro.

## 26. Os ajustes que se perdiam: a NOISE GATE e a gravação no OK (v100 e v101)

**O log dos ajustes.** O setor `0x9000` do chip de dados tem 6 bytes de marcas e registros de 96 B em
`0x9010 + n × 0x60`. A gravação (`0x01E3AB36`) monta o registro com os 32 B de `0x14B6C` e os 39 de `0x14BCC`
e o CRC-16/XMODEM dos 94 primeiros nos bytes 94 e 95 (`0x01E3A34C`), o baixo primeiro. O registro em uso é o
do primeiro bit ainda em 1 nas marcas, do bit 0 do primeiro byte em diante (`0x01E3A30A`). Se o novo é igual
ao em uso (o CRC e os 64 primeiros bytes), nada é gravado; senão ele vai depois do em uso, e as marcas perdem
mais um bit (a tabela `FE FC F8 … 00` de `0x01E5A411`). Passado o registro 40, o setor é apagado e o novo vai
para `0x9010`. A partida (`0x01E55C9A`) lê o registro em uso e, com o CRC errado ou sem registro, põe os de
fábrica (`0x01E4842E`).

**A NOISE GATE na partida (v100).** Depois de copiar o registro, a partida zera os bytes fora da faixa:
`0x14BD7..0x14BDA` de 9 em diante (o PF2, o PF2 LONG PRESS, o PF3 e o PF3 LONG, desde a v152), `0x14BDB` e `0x14BDC` de 16 em
diante (a zona de cada lado) e `0x14BDD` de 2 em diante. Este último, o `0x9031`, é onde a NOISE GATE (v79 e
v80) guarda `0xE8` + o nível, e ela voltava ao padrão a cada partida. A varredura da v59 não viu a conferência
porque o deslocamento vem de `r1 + 6` (`0x01E55D26..0x01E55D34`: `if (r1 >= 2) { r1 = 0; b[r4+r0] = r1 }`). Nada
mais de fábrica lê ou grava o byte: o `r1 = 0` (`0x01E55D30`) vira nop e a escrita devolve o mesmo valor. A
NOISE GATE continua no `0x9031`, onde o driver do CHIRP a lê. Os outros bytes conferidos são de fábrica e a
conferência fica: os valores que o menu permite cabem nos limites.

**A gravação no OK (v101).** A fábrica só grava ao fechar o menu (`0x01E3C29C`), e só com o modo de tela no
menu (`b[0x1533D]` = 1): o log `0x9000` e o lado do menu. Com ele em canal (`b[0x15E12]` = 1, que
`0x01E3A4D0` põe com o número do canal em `h[0x15E3C]`), o canal (`0x01E3AC0A`, com o número mais a zona
`b[0x15E15]` × 64 na navegação por zona, e os 31 B do lado em `0x14DD3 + lado × 31`); em VFO, o VFO do lado
(`0x01E3A4FE`, `b[0x15E04]`). Desligado com o menu aberto, mesmo numa pasta, o que mudou se perdia. O
`salva_menu` (`bancos.c`) faz o mesmo, na mesma ordem (`0x01E3C2B0..0x01E3C30E`), a cada OK que confirma uma
edição: ele roda no `b_menu_marca`, que o desvio da v55 já chamava depois do set (`0x01E49A86`), e o firmware só
chega ali com o menu aberto. Todo tipo de item passa por ali, o editor de texto inclusive (o OK dele também é
o de `0x01E49996`). As três rotinas comparam com o chip e só gravam o que mudou. Na pilha, o desvio do OK
chega a 324 B e a interface fica nos 740 B de fábrica.

Onde cada item do menu grava (os get e set da tabela montada, conferidos no desmontado):

| Onde | Itens |
|---|---|
| o log `0x9000` | SQL, STE, EXPANDER, NOISE GATE, DE-EMPHASIS, os EQ (v108, seção 27), a pasta MIC, a DISPLAY (menos o MDF-C), DTMF, KEYS, RP-STE, RPT-RL, TONE, SC-REV, SYSTEM, ROGER, TOT, VOX, VOX DELAY, TTR, TX-A/B/C, CRYSTAL FINE, LIGHT PWM, MODEM GAIN e o DECODE do APRS |
| o canal ou o VFO do lado | a pasta CHANNEL (BCL, ENCRYPT, RX MODULATION, SCRAMBLE, STEP, TXP, W/N), OFFSET, SFT-D, a pasta TONES, SCAN ADD e CH-NAME |
| o setor próprio, no set | APRS (CALLSIGN, SSID, TO e, desde a v112, a mensagem da caixa; PATH), MORSE (MESSAGE, SPEED, TONE), BANKS, WATCH e MDF-C |

O SEND do APRS e do Morse (`0x9044`; até a v110, `0x903A`) a partida zera de propósito, para nada transmitir
sozinho.

**O canal no OK (v138).** Da v101 à v137 o `salva_menu` lia esses quatro endereços com a base errada (`0x15204`,
`0x15212`, `0x15215`, `0x1583C`; a de fábrica é `0x14680`, `0x01E3C29C`), e o canal só ia ao chip na saída do menu.
O `SALVA_CANAL` compara os 20 B com a sombra `0x15E44`, mas o nome com a sombra `0x15E58`, e regravaria o setor de 4 KB
a cada OK: por isso o `salva_menu` compara antes com os 32 B do chip e só chama a gravação quando algo mudou. O DELCH e
o RESET ficam certos: o DELCH move o lado para o canal válido seguinte e recarrega os dois lados
(`0x01E3C5D6..0x01E3C6C4`), e o RESET reinicia o rádio (nada zera o `b[0x1533E]` entre o apagamento e `0x01E3E256`).

## 27. O equalizador e o medidor S (v108 a v110)

### EQ BASS e EQ TREBLE (v108)

O BK4819 ajusta a resposta do áudio em 300 Hz e em 3 kHz, na recepção e na transmissão: é o `RF_SetAfResponse`
da nota de aplicação da Beken ([referências](referencias/README.md)), de −1 a +4 dB, sem a tabela de cada
passo. A tabela vem de um bloco desligado (`#if 0`) do `driver/bk4819.c` do
[OneOfEleven/uv-k5-firmware-custom](https://github.com/OneOfEleven/uv-k5-firmware-custom): 300 Hz nos regs
`0x54` e `0x55`, de −3 a +4 dB, e 3 kHz no `0x75`, de −1 a +4 dB.

| dB | `0x54` | `0x55` | `0x75` |
|---|---|---|---|
| −3 | `0x935A` | `0x2EFF` | |
| −2 | `0x920B` | `0x3010` | |
| −1 | `0x91C1` | `0x3040` | `0xFA02` |
| 0 | `0x9009` | `0x31A9` | `0xF50B` |
| +1 | `0x8F90` | `0x31F3` | `0xE61C` |
| +2 | `0x8F46` | `0x31E7` | `0xDF22` |
| +3 | `0x8ED8` | `0x3232` | `0xD42D` |
| +4 | `0x8D8F` | `0x3359` | `0xCC35` |

A linha de −1 dB dos 300 Hz é exatamente o que a partida de fábrica grava, e a de 0 dB é o padrão do chip. A
partida (`0x01E5676A..0x01E56794`) é o único lugar em que a fábrica grava esses registradores: `0x75` em 0 dB,
`0x54`/`0x55` em −1 dB e o `0x74` (os agudos do TX, pela lista da Beken) em `0xFEF0`, mais fraco que o −1 dB da
tabela; o `0x44` e o `0x45` (os graves do TX) ficam no padrão do chip, que é o mesmo dos do RX, e por isso a
mesma tabela vale para o TX. O reset do chip (`0x00`, `0x01E5653C`) roda antes, na mesma partida, e o gancho
dela (`0x01E56AE8`) grava o EQ depois (`aplica_eq`, `bancos.c`).

No menu, AUDIO e MIC ganharam EQ BASS e EQ TREBLE: DEFAULT é o que a fábrica faz, e o resto vem em ordem, sem
repetir o passo do DEFAULT. A tabela do menu passou de 96 para 97 vagas.

**Onde os níveis moram.** Da v108 à v110, no `0x9040` a `0x9043` do log dos ajustes (`b[0x14BEC..0x14BEF]`,
`0xB0` + a posição no menu), dentro dos 39 B que a gravação e a partida copiam (`0x01E55CFC`) e fora dos 64 B
que o cabo troca; e cada upload do CHIRP os voltava a DEFAULT ([seção 4](#4-protocolo-do-cabo)). Desde a v111,
no `0x903A` (o RX) e no `0x903C` (o TX), `b[0x14BE6]` e `b[0x14BE8]`, dentro da janela do cabo, para o CHIRP:
a posição dos agudos nos bits 5:3, a dos graves nos 2:0 e a marca `10` nos bits 7:6. Sem a marca, ou com os
agudos fora da lista, os dois valem DEFAULT: o padrão de fábrica deixa `0xCA` e `0xC7` neles, e até a v110 eles
guardavam o envio armado e o EXIT segurado, sempre abaixo de `0x80`. Os dois foram para o `0x9044` e o `0x9045`
(`b[0x14BF0]` e `b[0x14BF1]`): pela varredura, nada de fábrica os lê nem grava fora das cópias do bloco (nem
pelos deslocamentos 1392 e 1393 da base `0x14680`), e o padrão de fábrica deixa `00` e `20` neles. O EQ que
chega pelo cabo vale na hora (`aplica_eq` no `gancho_ajustes`). O `0x9040..0x9043` e o `0x9046` ficam livres.

### O medidor S (v109 e v110)

**O de fábrica.** A leitura do nível (`0x01E46166`) roda nos tiques 3 e 8 do contador lento do laço do sinal:
o laço é de 10 ms, o contador lento anda a cada 10 voltas e escolhe a tarefa no `tbh` de `0x01E46A38`, então
são 2 leituras por segundo. Recebendo, ela lê o RSSI (`0x67`) e o reduz a 5 degraus pelos limiares da faixa: a
tabela `0x01E5EB8C`, 4 bytes por faixa, do maior ao menor, com a faixa em `b[0x15E42]`, que as rotinas da
sintonia escolhem pela frequência (`0x01E38C1A`, `0x01E38CE4`; a aviação em AM fica em 6, fora das 5 da tabela).
Pela fórmula da Beken (dBm = RSSI / 2 − 160), o cheio fica entre −117 e −96 dBm, e o primeiro degrau, em −109
dBm na faixa 0 e −115,5 dBm na 1, cai no chiado. Só desenha nos modos de tela 0 e 3, e só quando o degrau muda
(`b[0x7031]`, que o firmware volta a 255 em `0x01E45A70`).

**O nosso.** O desvio na entrada dela (`b_sinal`, `tela.c`) faz o trabalho fora do menu; a medição é o
`medidor_s` (`bancos.c`). As condições são as de fábrica (nada com `b[0x1533C]` = 1; recebendo, o estado 4
com `b[0x15368]` ou `b[0x1536F]` em 1, e `b[0x14690]` em 5 ou mais), mais o MO (estado 5) e o TX. O
`b[0x1533C]` é o estado do TX (a entrada do TX o põe em 1, `0x01E411F4`, e o PTT solto o zera, `0x01E46E8C`); a
v109 o conferia antes do TX, e transmitindo o microfone nunca era lido. A v110 confere o TX primeiro. O nível
desenhado vai no mesmo `b[0x7031]`, com o bit 7 transmitindo, e a tela inteira repete o último (`le_estado`).
Os tiques 4 e 5, que não faziam nada, foram para a mesma tarefa: as entradas do `tbh` em `0x01E46A40` e
`0x01E46A42` passaram de `0x067A` (o fim do laço) a `0x0120` (a do medidor), e são 4 leituras por segundo.

**A escala.** A v109 usava a da IARU acima de 30 MHz (S9 = −93 dBm, 6 dB por S) sobre a fórmula da Beken, e o
chiado deste rádio, lido entre −115 e −105 dBm, dava S6. A v110 começa o S1 no primeiro degrau de fábrica da
faixa (fora das 5 da tabela, o da 0): 2 segmentos por S, de 3 dB, do S1 ao S9, e 1 por 10 dB acima, até S9+60.
São 24 segmentos de 3 px (96 px) com o texto à direita (S1 a S9, S9+10 a S9+60), verdes do S1 ao S3, amarelos do
S4 ao S8 e vermelhos do S9 para cima. O texto vai no cartão, no SINGLE e no compacto do DUAL; no TRIPLE, a faixa
âmbar de quem recebe mostra o S no lugar do canal. Transmitindo, a barra é o nível do microfone, em vermelho e
com MIC: o `0x6F` ("AF Tx/Rx Input Amplitude (dB)", 7 bits, da lista da Beken), de 4 em 4 dB, com a escala
ainda a conferir no rádio. A potência fica na etiqueta H/M/L; até a v108 a barra do TX mostrava a potência.

**Espaço e pilha.** O `aplica_audio` foi do `.livre` para o fim da imagem, que ficou com 22 B livres; o
`.livre`, com 46. A interface e o laço do sinal continuam nos 740 e 620 B de fábrica, com dois cuidados: o
`b_sinal` desenha pelo próprio `b_medidor`, sem uma rotina no meio (um gancho chamando outra rotina empilhava o
`rets`, 4 B a mais), e a faixa do TRIPLE leva o nível no mesmo parâmetro do "recebendo" (um sexto parâmetro
passava o quadro da `faixa_terceira` de 60 a 64 B, e ela é o caminho mais fundo da tela).

### O cabo com o Morse e o APRS (v110)

A janela da gravação estendida do cabo (`gancho_cabo`) vai agora até `0xD5FFF`: os registros do Morse
(`0xD4000`) e do APRS (`0xD5000`) entram, e o histórico do APRS RX (`0xD6000`) fica de fora. É o que o driver do
CHIRP usa para gravar os dois.

## 28. O ganho do receptor: o RX GAIN (v113)

**O AGC do BK4819** anda por cinco degraus, do 3 (o de mais ganho) ao −1, cada um um registrador: `0x13`, `0x12`,
`0x11`, `0x10` e `0x14`. Cada um soma quatro ganhos, pela tabela da Beken (`BK4819_Registers_V1.1`, em
`docs/referencias`): o LNA curto (bits 9:8: 0, −11, −16 e −19 dB), o LNA (7:5: 0, −2, −4, −6, −9, −14, −19 e −24
dB), o mixer (4:3: 0, −3, −6 e −8 dB) e o PGA (2:0: 0, −3, −6, −9, −15, −21, −27 e −33 dB). Não há ganho acima de
0 dB: o degrau com os quatro no máximo é o teto do chip. Ele desce um degrau
quando o nível passa do limite de cima do `0x49` e sobe quando cai abaixo do de baixo, 1 dB por passo; a fábrica
grava `0x2AB2`, 85 e 50, uma janela de 35 dB. Um salto entre degraus maior que a janela faz o AGC pular entre os
dois com um sinal forte. O `0x7E` (`0x303E`) deixa o AGC no automático.

**O de fábrica.** A partida grava os cinco uma vez só (`0x01E56558..0x01E56580`): `0x0318`, `0x033A`, `0x03DB`,
`0x03DF` e `0x0210` no `0x10` a `0x14`, −57, −40, −17, −2 e −71 dB. Nada mais os grava; o espectro guarda e
devolve o `0x13` (`0x01E3FEE4` e `0x01E3FF0E`). Com sinal fraco o AGC fica no degrau de cima, a 2 dB do máximo do
chip, com a falta toda no LNA. (Os números da comunidade do UV-K5 para o LNA curto, −24, −30 e −33 dB, não são
os da Beken: com eles o último degrau seria −84.)

**O item.** CALIBRATION > RX GAIN, DEFAULT ou MAX, no `0x9040` dos ajustes (`b[0x14BEC]`, livre desde a v111 e
fora da janela do cabo) como `0xA5`: nem o EQ das v108 a v110 (`0xB0` + a posição) nem a sujeira do cabo até a
v110 (a frequência do VFO A em BCD) deixam esse valor ali, e qualquer outro vale DEFAULT. O `aplica_agc`
(`bancos.c`) grava os cinco da tabela escolhida, na partida (depois da de fábrica), nos ajustes de fábrica ou do
cabo e no OK do item. MAX, a pedido do dono, desde a v114: `0x037A`, `0x03FB`, `0x03FD`, `0x03FF` e `0x0298`, −30,
−15, −6, 0 e −50 dB, saltos de 6 a 20 dB, com o LNA no máximo nos três de cima (na v113, `0x033A`, `0x033D`,
`0x03BD`, `0x03FF` e `0x0300`: −40, −25, −10, 0 e −65). Com sinal fraco só o degrau de cima conta; o de baixo, 21
dB acima do de fábrica, deixa um sinal muito forte saturar antes.

**O espaço.** O item custou ~150 B (a vaga da tabela do menu, 28; os textos do menu, 4; a tabela, as rotinas e
os textos dele). Veio das rotinas de número e de cópia de texto, que o `mensagem.c` tinha iguais às da tela, sem
o 0 do fim: ele passa a usar as do `tela.c` (`tela_numero` e `tela_junta`, apelidos das `static`, que lá dentro
ficam como antes). O 0 do fim cai onde o texto continua ou na folga do fim de cada buffer (o indicativo de 10, o
quadro com os 2 B do FCS). O `numero` da tela ficou com o vetor: com o jeito do `mensagem.c`, sem vetor, os
chamadores da tela guardavam mais registradores em volta da chamada, o código crescia 72 B e a pilha da
interface e a do laço do sinal passavam 8 B. Sobram 78 B no `.livre`, 14 no fim da imagem e 70 no `.vozes`. A
pilha: 740, 620 e 696 B, e o set do MESSAGES a 736 de 740 (o `numero` com vetor pesa mais no caminho da
decodificação).

**O MIN (v123).** A pedido do dono, para testar rádios lado a lado com bem pouco ganho: em cada degrau do DEFAULT, o
ajuste de cada estágio (LNA curto, LNA, mixer e PGA) pela metade, o código / 2: `0x0108`, `0x0109`, `0x0169`,
`0x016B` e, no de baixo, com o LNA curto em 0 para os degraus seguirem em ordem, `0x0008`. São −79, −73, −58, −46 e
−82 dB (o de cima, −46 contra −2 do DEFAULT), saltos de 3 a 15 dB, dentro da janela. Gravado como `0xA4`, que também
não é BCD; na lista em ordem de valor, MIN, DEFAULT, MAX (o item tem 3 opções, `montar.py`).

## 29. O espaço dos caminhos das vozes (v138)

**O chinês não dá espaço.** Os textos chineses dos menus somam 1.040 B, em pedaços de até 40 B colados aos ingleses,
e os glifos ficam no chip de dados, no meio das fontes ASCII de 12 e 16 px que a tela em inglês usa. Nada ali se apaga
com proveito.

**A faixa.** Os 114 nomes `mnt/sdfile/res/tone/C0.*` a `E67.*`, em `0x01E5AB5E..0x01E5B6E0`, morreram com as vozes
(v30). De `0x01E5AB60` (alinhado) até antes do caminho do B0 são 2.944 B, a seção `.caminhos`.

- **A tabela de caminhos** (`0x01E5E8FC`) só é lida em `0x01E40634`, depois do remendo `0x01E40628`, que tira da fila
  todo número de voz. As entradas 0 a 117 estão mortas, e continuam lá.
- **O caminho do C16** (o imediato em `0x01E55AD0`) fica no trecho que o remendo `0x01E55ABE` pula.
- **A varredura** procurou, em toda a imagem, valores de 32 bits em todo deslocamento, par e ímpar, porque ponteiro de
  tabela compactada fica em endereço ímpar, além de `call` e `goto` de 4 bytes da flash e da cópia da RAM. Achou um
  único valor vivo: o `*` da tecla * do editor no modo 123 (`0x01E60B58`, `25 ac e5 01`), que reaproveitava o fim do
  `C10.*`. Ele foi para o `*` do B0 (`f8 b6 e5 01`), que fica.
- **A exceção com cara de ponteiro**: os bytes `87 e8 e2 01` em `0x01E05AD4` são a instrução `if (r0 != r7) goto -60`.

**As regras.** O `.caminhos` só guarda o que o nosso código chama ou lê; nenhum símbolo que o firmware chama entra ali,
e nenhum desvio de fábrica aponta para lá. O `montar.py` confere o sha256 dos bytes de fábrica antes de gravar, e o
`conferir.py` refaz a varredura (`2j`), no de fábrica e no novo, com as exceções valendo só com os bytes exatos. Dois
testes negativos provaram que ela pega o erro: com a faixa um byte maior, ela acusa a entrada `0x01E5EAD4`, e sem a
exceção do `*`, o `0x01E60B58`.

**O que mora lá:** o `aprs_texto`, com o `mic_e` dentro, e 1,2 KB livres. Sobram de reserva, sem uso, as entradas
mortas `0x01E5E8FC..0x01E5EAD4` (472 B) e a tabela de menu de fábrica `0x01E62F98..0x01E63580` (1.512 B), morta desde a
v43.

## 30. O bipe das teclas (mapa; o bipe pelo BK4819 saiu na v139)

**O de fábrica.** O bipe é um arquivo `.sin` da JieLi, tocado pelo DAC da JieLi, e não pelo BK4819.

- `BIPE(n)` (`0x01E38B4C`) põe o bipe na fila `0x14924`: `[0]` ativa, `[1]` tocando, `[2]` quantos, `[3]` 134 + n.
  Recusa em TX (`b[0x1533C]` = 1), em alarme (`b[0x14950]`) e com o BEEP PROMPT desligado (`b[0x14B72]` = 0). O PTT não
  transmite com bipe tocando (`0x01E43F42`).
- A fila é servida por `0x01E405E2`, chamada em `0x01E4B83E`, `0x01E4B93E`, `0x01E4D5A0` e pelo `0x01E40694`, que
  enfileira e serve de uma vez.
- Para tocar, `0x01E4060C` põe o `0x30` em 0 (`0x01E3FF3E`(0)), toca o caminho 118 + n, marca `[1]` e pede o
  amplificador 14 ms depois de o seno começar (`0x01E39E2C`(3)). O fim assíncrono (`0x01E3FCF6`) solta o pedido (4).
- O fechamento (`0x01E40666`) zera `[0]`, segura a leitura do squelch (`h[0x1534F]` = 8) e religa o RX por `0x0200` e
  `0xBFF1` no `0x30`. Cada troca do `0x30` desliga e liga o DAC de áudio do BK4819.
- `0x01E39E2C` guarda seis pedidos do amplificador: ímpar pede, par solta, e ele só desliga com os seis soltos (5 e 6 o
  áudio do RX, 3 e 4 o `.sin`, 9 e 10 o gerador de tom do BK4819).

| Bipe | Hz e pontos (a 16 kHz) | Chamadas |
|---|---|---|
| B0 | 1500/600 | 12 |
| B1 | 450/390, 750/1000 | 11 |
| B2 | 750, depois 450 | 6 |
| B3 | 590/500, 700/1000 | 1 |
| B4 | 1400, silêncio, 1400 | nenhuma |
| B5 | 700/382, 590/900 | 2 |
| B6 | 930/600, 700/1100 | 6 |
| B7 | 930/10 (0,6 ms) | 3 |

**Uma correção.** O trecho `0x01E4B68C..0x01E4B70E`, que a seção 24 e um comentário do `mensagem.c` davam como o bipe,
é o envio de DTMF.

**O bipe pelo BK4819 (v138, desfeito na v139).** No UV-17L o estalo saiu com o RX ligado e o tom pela saída de "tom no
RX" (`0x47` em 2), com rampa no ganho. A v138 fez o mesmo por um desvio na entrada da fila, nas telas 0, 1, 3 e 5 e com
o bit 9 e o bit 0 do `0x30` ligados: a frequência primeiro, o amplificador com o tom mudo (pedido 9), 4 a 6 ms, rampa de 4
passos, o amplificador solto antes de o tom parar, e o volume dos tons locais de fábrica (`0x48` = `0xB0A3`). No rádio
o dono achou o estalo até pior, e o código saiu. A causa não foi achada. Duas pistas para quem retomar: o menu aberto
pela tela do rádio também é a tela 1, e o áudio do Si473x não passa pelo BK4819; e com o amplificador já ligado, com o
SQL aberto, a troca da saída de áudio para o tom e a volta dão um degrau.

## 31. O SAVE que já pede o nome (v138)

O MEMCH (item 12 da tabela, set de fábrica `0x01E3A906`) grava no canal `VALOR` o lado em evidência: em canal, os 20 B
do canal cru e o nome do registro de tela; em VFO, os 20 B montados do VFO e o nome que o canal de destino já tinha.
Depois recarrega os dois lados pelo nibble do modo de cada um (`b[0x14B86]`).

O `memch_grava` põe antes o nibble do lado em evidência em canal, para o lado ficar no canal salvo também vindo do VFO,
e depois zera o nome do registro de tela. O `salva_menu`, logo depois do set, grava o canal sem nome, como o UV-17L, e a
marca `MARCA_NOMEIA` faz o `b_menu_marca` chamar o `memch_nome_abre`, que abre o editor do CH-NAME vazio, no item 0 da
pasta, com o estado de fábrica do OK (`b[0x14BF9]` = 1, `h[0x14BFE]` = 0, `[0x14C04]` = 0, `b[0x14C08]` = 0). Na recusa
de fábrica (`b[0x153A1]` = 165 protege os 30 primeiros canais) só a fábrica age, e o editor não abre: o
`memch_nome_abre` confere se o lado ficou mesmo no canal salvo (`b[0x15E12]` = 1 e `h[0x15E3C]` = `VALOR`).

## 32. O menu de canais, CH MEMORY (v140)

O mesmo do UV-17L, feito sobre o motor de fábrica, que continua desenhando. O CH NAME, o DELETE e o SAVE (`mensagem.c`)
são números com exibição própria, no tipo 4 do MEMCH e com o máximo de 960; o `VALOR` é o canal.

- **O passo.** As setas já eram trocadas nos quatro sítios de `SETAS`, para inverter o sentido, e agora passam pelos
  `gancho_seta_mais` e `gancho_seta_menos`. Com uma lista aberta, `lista_seta` pula o que não está nela, dando a volta;
  o resto vai às rotinas de fábrica. Elas não se desviam na entrada: o `call` relativo do começo não se refaz em outro
  lugar.
- **As linhas.** O motor pede as três linhas com o `VALOR` de cada uma (`0x01E48B2E`) e devolve o de antes no fim
  (`0x01E48C76`). O `lista_exibe` traduz a distância até `h[0x14C18]` em passos da lista. Fora da edição só vale a linha
  marcada (`[0x14C14]`), que vira o valor da janela de pasta.
- **O digitado.** O número vai ao `VALOR` como veio, pelo `DIGITO_MENU`, e o `lista_perto` o acerta no desenho, nas setas
  e no set. O `VALOR` fica como está porque a fábrica só soma o dígito seguinte com `VALOR + 1` igual ao acumulado
  (`0x01E4A29A`).
- **O chip, não os mapas.** Os mapas de canais (`0x15D8B`) são filtrados pelos bancos ligados, e o SAVE mostraria como
  livre um canal ocupado. A lista lê os 4 B de cada canal no chip, com o critério da partida, e só até achar o vizinho.
- **O passo do item está no `MENU_TIPO`:** 4 a lista, 7 o editor e 8 o aviso ou a pergunta (o tipo só leitura do VERSION,
  que o `le_menu` e o `gancho_menu_digito` já tratam), o aviso com o `VALOR` em 960 e a pergunta com o canal.
- **Só o OK do editor grava.** Depois do set, no desvio do OK, a marca `MARCA_NOMEIA` chama o `lista_editor_abre`. O
  `VALOR` fica no canal durante o editor: nenhuma rotina do tipo 7 o lê. No OK do editor, o SAVE chama o `memch_grava`
  com o nome, e o `salva_menu` grava; o CH NAME lê os 20 B do canal e grava pelo `0x01E3A2BA`, que escreve qualquer canal,
  sem depender da sombra do lado, e relê os lados. O EXIT passa pelo `desvio_exit_lista` em `0x01E4D4F4`: a pergunta e o
  editor voltam à lista e seguem ao redesenho do próprio EXIT (`0x01E4D534`).
- **O menu rápido do 3 segurado** é uma tabela de um item em `0x01E5E5AC`: ela passa a apontar para as mesmas rotinas, que
  por isso ficam no `.livre`.

**A pilha.** A interface segue nos 740 B. Três coisas pediram cuidado: o redesenho do EXIT fica no caminho de fábrica; a
pergunta usa o tipo 8, porque um tipo novo crescia o quadro do `gancho_menu_digito`; e o aviso desenha na letra média.

**A reserva.** A tabela de menu de fábrica (`0x01E62F98..0x01E63580`, 1.512 B) está morta desde a v43, e o `.reserva` segue
as regras do `.caminhos` da seção 29, com a varredura `2j` valendo para as duas faixas. Os únicos valores que caem nela são
falsos: `cN ff` mais 32 bits é o imediato de um registrador, e `0x0001E630` e `0x0001E634`, endereços de RAM, lidos um byte
antes parecem `0x01E630FF`.

## 33. Os modos de operação

O byte `0xD000` do chip de dados (`b[0x153A1]`, lido na partida) escolhe o modo regional. É a opção *Radio Operating
Mode* do CHIRP, e a partida o troca segurando o PTT e uma tecla.

| Valor | No CHIRP | Tecla com o PTT | O que muda |
|---|---|---|---|
| `0xFF`, `0x00` | Default, Factory | código 5 (EXIT) põe `0x00` | as faixas normais |
| `0xA5` | GMRS | código 2 (OK) | canais 1 a 30 reservados, com as 22 frequências FRS/GMRS na tabela `0x01E61210`, e restrições de TX |
| `0x56` | Super | código 15 | faixas abertas de 18 a 999 MHz |
| `0x55` | 144-146/430-440 | código 7 | faixas de TX dos radioamadores, de uma tabela de 16 B |
| `0xAA` | não listado | código 8 | outra tabela de 16 B de faixas |

Trocado pelas teclas, o firmware grava o byte, mostra o nome do modo num cartão (`0x01E55FC0`) e para ali, até desligar.
Esse fim é de fábrica, e não um travamento. Pelo CHIRP o modo só vale na partida seguinte, sem cartão.

**As faixas de TX do PTT** (`0x01E41022`; conferido no desmontado, não no rádio). De 108 a 136 MHz o PTT sempre recusa. No
Super basta estar entre 18 e 1000 MHz, e no GMRS vale a tabela dele. Nos outros modos a frequência precisa cair numa de
quatro faixas que a partida monta em `h[0x1465C..0x14678]` (em 100 kHz, o fim de fora), ou, só no `0xFF` e no `0x00`, em
18 a 32 MHz. Fora delas, o PTT vai ao mesmo caminho das outras recusas (`0x01E4118C`). As quatro vêm de lugares diferentes:

| Modo | De onde | Faixas |
|---|---|---|
| `0x55` | tabela do firmware, `0x01E601C0` | 144-146, 430-440 e 50-54 MHz |
| `0xAA` | tabela do firmware, `0x01E601D0` | 144-146 e 430-440 MHz |
| os outros | área de calibração do chip: `0xF230` (três faixas) e `0xF240` (uma) | as gravadas no rádio; com o `0xF230` em branco (`0xFF`), 136-174, 400-520 e 220-260 MHz (`0x01E56B42`) |

Cada faixa do chip tem cinco bytes: um de liga e o começo e o fim em BCD, dois bytes cada (as centenas de MHz, depois as
dezenas e as unidades). Os bytes de liga vão a `b[0x15358..0x1535B]`, e o PTT confere o da banda (`0x01E38C04`: 108-200,
400 em diante, 200-300 e 300-400 MHz) **também no Super**, onde a banda é só abaixo ou acima de 300 MHz. Nem o CHIRP nem o
Tempra Link gravam essa área: o upload de fábrica vai até `0xD040`, e o Link só a guarda no backup.

**O firmware modificado não depende desse byte.** As rotinas que o leem são de fábrica e seguem no lugar, nenhuma foi
trocada inteira, e o setor `0xD000` não guarda nada nosso (os bancos e o resto ficam de `0xC1000` em diante). As listas de
canais tratam o GMRS: o SAVE não mostra os canais 1 a 30, e o DELETE segue a recusa de fábrica. Conferido no desmontado,
não no rádio.

## 34. Os BANKS e os avisos de modo (v141)

Os três itens dos BANKS são listas do mesmo motor da seção 32, no tipo 4 (`FLAGS_LISTA`, `0x84`) e com o máximo de 960: o
`lista_le`, o `lista_exibe` e as setas são os mesmos, e o `lista_item` passa a devolver mais quatro listas pela marca
`MARCA_BANKS`: `ITEM_NO_BANCO`, os canais salvos do banco aberto, e `ITEM_ACTIVE`, `ITEM_ESCOLHE` e `ITEM_NOME`, os 16 bancos,
pela posição na pasta (o `conferir.py`, 3b, confere a ordem). Nas listas de bancos, o `na_lista` é só `n < 16`, de modo que o
`lista_perto` e o `lista_passo` não mudam, e o número digitado cai no banco 16 se passar dele. O que mexe no chip fica no
`bancos.c`: `banco_liga`, `banco_canal` e `banco_nomeia`.

- **O banco aberto.** `b[0x14BF3]` (`BANCO_ABERTO`, o `0x9047` dos ajustes, livre pela varredura) guarda o banco + 1 no
  CHANNELS. O `lista_aviso`, que só roda ao abrir o item, o zera, e o `zera_envio` também, na partida e nos ajustes. O título
  é escrito direto em `0x15494`, que o motor só copia fora da edição.
- **O aviso dentro da lista.** O `VALOR` diz qual é o aviso: 960 `SAVE CHANNEL FIRST`, 961 `NO SAVED CHANNELS`, 962 `MEMORY
  FULL`, 963 `VFO ONLY`, e 976 mais o banco `BANK EMPTY`. Este último carrega o banco, e por isso o OK e o EXIT voltam a ele
  sem nenhum estado a mais (`lista_cancela`).
- **Por que o cursor vai a 0 no aviso.** O laço das linhas do motor, para item sem exibição própria, lê `opcoes[linha]` sem
  olhar o máximo nas linhas acima da base (`0x01E48B6A`). Com o `VALOR` em 963 e o cursor na linha 1, o SFT-D leria um
  ponteiro fora da tabela. Com o cursor na linha 0 não há linha acima, e as de baixo param no máximo (`0x01E48BDE`).
- **A saída do aviso.** O EXIT de fábrica devolve o `VALOR` e o tipo (`0x01E4D50A..0x01E4D51C`), mas não a base das linhas,
  `h[0x14C18]`, que a edição encheu com o aviso; o item ficaria sem o "L" até andar na pasta. Por isso o `b_exit_lista` e o OK
  do aviso passam pelo `menu_vai`, cujo `ITEM_MUDOU` a refaz.
- **O cursor no meio.** O OK de fábrica calcula a linha do cursor como `min(valor, 2)` (`0x01E49C5E..0x01E49C72`), e a lista
  abria com o canal na última linha. A chamada do motor no fim do OK (`0x01E49C7C`) passa pelo `gancho_menu_redesenha`, que a
  põe em 1 com a lista aberta. É a mesma chamada a que o `desvio_menu_marca` volta, e cobre o OK que mantém a lista.
- **O menu rápido.** A rotina dos menus rápidos (`0x01E4B3A0`) já termina em `goto` para o OK de fábrica (`0x01E4B412`), com o
  quadro desfeito: por isso o item abre direto. O `goto` agora vai ao `gancho_menu_ok`, e o SAVE com a memória cheia abre no
  aviso. O `pilha.py` passou a tratar os `GOTOS_LIVRE` como os `goto` de fábrica, sem somar o quadro de quem os faz.
- **Os nomes.** O `RENOMES` do `montar.py` entra no `ITENS_MUDADOS`, com o índice do item de fábrica e o símbolo do nome novo.
  Os seis que os menus rápidos também mostram (`RAPIDA_NOMES`) ficam no `.livre`, porque dali o app.bin de fábrica não aponta
  para os caminhos nem para a reserva.

No Bluetooth, no NOISE REDUCTION, no LIGHT PWM e no RPT TAIL DELAY não há paridade: são do hardware ou de funções que o UV-17L
não tem. O PTT-ID é o contrário: só o UV tem.

## 35. Os nomes do menu desde a v141

As seções anteriores usam o nome de cada item na época delas. Do lado de cá da v141, valem os da coluna da direita, iguais aos do
UV-17L. Os itens seguem em ordem alfabética, então vários mudaram de número na pasta.

| Até a V3.5T | Desde a V3.6T |
|---|---|
| Pasta APRS | APRS (SMS) (v143) |
| Pasta MEMORY: CH-NAME, DELCH, MEMCH | CH MEMORY: CH NAME, DELETE, SAVE (v140) |
| BANKS: BANK, CHANNEL | ACTIVE, CHANNELS |
| SQL, STE | SQUELCH, TAIL CUT |
| BCL, TXP, W/N | BUSY LOCK, TX POWER, BANDWIDTH |
| ABR, MDF-A, MDF-B, MDF-C | BACKLIGHT TIME, SHOW A, SHOW B, SHOW C |
| DTMFST, PTT-LT, S-CODE | DTMF SIDETONE, DTMF DELAY, DTMF GROUP |
| BEEP PROMPT, PF2 LONG PRESS | KEY BEEP, PF2 LONG |
| RP-STE, RPT-RL, SFT-D, TONE | RPT TAIL CUT, RPT TAIL DELAY, TX SHIFT, TONE BURST |
| SC-REV | SCAN RESUME |
| AL-MOD, SAVE (da SYSTEM) | ALARM MODE, BATTERY SAVE |
| R-CTCSS, R-DCS, T-CTCSS, T-DCS | RX CTCSS, RX DCS, TX CTCSS, TX DCS |
| TOT | TX TIMEOUT |
| TTR, TX-A/B/C | TRIPLE WATCH (v142; MULTI WATCH desde a v202), TX SIDE |

A pasta dos grupos não tem texto próprio: o nome é a chave do `GRUPOS` do `montar.py`, gravada no `menu_textos`, e por isso o
`APRS (SMS)` passou a ser a chave também no `MENU_MARCAS`, no `conferir.py` e na prévia. O vetor foi a 536 B na v143 (eram 528),
múltiplo de 4 porque as listas de ponteiros que ele guarda ficam alinhadas, e sobram 34 B no `.livre`. A posição da pasta não muda,
porque `APRS (SMS)` continua antes de `AUDIO` na ordem alfabética.

## 36. A tela MESSAGES do Morse (v144 a v148)

A pasta MORSE tem **MESSAGES, SPEED e TONE**. O MESSAGES abre a mesma tela do APRS, sem CALLSIGN, TO, FILTER e P: o que chega entra
numa lista, e o `#` abre a caixa da mensagem, com o título SEND e a velocidade no rodapé. A mensagem e o SEND, que eram itens,
moram nessa caixa. O `aprs_rx_grava` é o mesmo laço: o bit `MORSE` do `modo` escolhe o caminho, e o `q` do quadro guarda o estado da
leitura.

**O envio.** 0,5 s de portadora muda, para o squelch de quem recebe abrir (ele leva ~0,2 s, medido no UV-17L), o KA, o texto e o AR.
Até a v148 eram 0,3 s, e o primeiro envio podia chegar como `?MENSAGEM+`: a causa provável, ainda sem prova, é o primeiro traço do KA
cortado. O `gancho_fim_tx` desenha a tela de enviando antes do conteúdo: só a palavra SENDING, pelo bit 5 do `aberto` do `tela_aprs`, no
Morse e no APRS. O ack automático não a mostra.

**A leitura.** O áudio recebido não chega ao processador (v96), e o que sobra é o `0x6F` do BK4819. Medido na v146d, 49 s de 6 em 6 ms,
com o UV mandando `ABC DEF` a 15 WPM:

| No ar | O `0x6F` |
|---|---|
| portadora muda | de 12 a 42 |
| tom de 700 Hz | um ciclo de 5 amostras, `18 13 3 20 117`, que parece o medidor passando de 127 e dando a volta |
| depois do tom | desce de ~112 a ~23 em ~100 ms |
| chiado, sem portadora | de 0 a 126 |

No UV-17L o tom fica parado em ~87, e a regra de lá não serve aqui. Neste rádio é tom a amostra de até 11, que a portadora muda nunca
dá, ou de 100 para cima, e ele dura 42 ms além da última dessas. Só conta com o squelch aberto: o bit 1 do `0x0C` acompanha o squelch
com o AGC solto (a nota da v130 vale para o modo do APRS), e sem portadora vale como silêncio. Tom e pausa viram ponto, traço e fim
de letra pela unidade, que começa no SPEED e anda um quarto do que cada elemento pede. O número ao lado de WPM é essa unidade: ele
começa no SPEED e, sozinho, não prova que a leitura está certa.

O KA abre a mensagem, e o AR a fecha na hora, mesmo que o KA tenha se perdido (v149); só sem nada escrito ele é o `+`. Um código
desconhecido no começo não entra. Sem o KA, a mensagem só vale com 3 letras ou mais e 2 por palavra, em média: fala também passa do
limite, mas sai em letras soltas. A tela anda por palavra, quando sobra tempo antes do tom
seguinte. Toda mensagem entra no histórico, mesmo repetida: o filtro de cópias de 30 s é só do APRS.

**O reinício no OK (v145).** Com o `MENU_TIPO` em 7 fora da edição, o motor do menu chama o `+0x13` do item (`exibe`) como função, em
`0x01E48DE6`, e o item MESSAGES tem uma tabela de dados ali. A caixa zera o `MENU_TIPO` no OK e no cancelar.

**Por que nada aparecia (v147).** A v147d gravou o laço real da tela: o `0x6F`, o squelch e o relógio de cada passo, com o alto-falante
aberto (tecla 0) e fechado (tecla `*`), e no fim o estado da leitura. O passo deu 6 ms em todas as 3967 voltas, as duas capturas
leram `KA ABC DEF AR` no PC, e o texto estava na memória do rádio. A perda vinha depois: os setores `0xD8000` e `0xD9000` ainda tinham
as capturas `RAW1` da v92, o `hist_abre` não aceita setor que não seja apagado ou dele, e com o `hist` em -1 o `hist_grava` não
grava. O do Morse agora apaga o que não é dele e recomeça, porque a faixa é livre no mapa da seção 3. O do APRS segue recusando.

**O alto-falante (v148 e v149).** As duas telas MESSAGES são caladas, com ou sem sinal: o laço de fábrica, que o abriria, não roda aqui,
e a entrada o fecha com o SQUELCH ligado. Em OFF ele fica como estava, aberto. As duas capturas da v147d leram igual, então isso não muda
a leitura.

**O texto em branco (v149).** O cartão ficava verde e vazio no lugar do que estava chegando, e o texto só aparecia no fim. O laço real,
rodando no PC com a captura, mandava desenhar o texto certo, e o código compilado passava o endereço certo. O `le_linha` decidia entre
RAM e flash por `a >= 0xC0000`, e há dados da RAM em `0x10F0D0..0x10F1C4`. Se a pilha da tarefa estiver acima desse limite, o texto era
procurado na flash, o `0x5A` do registro não vinha, e a linha ficava em branco. Agora só `0xD0000..0xDFFFF` vai à flash. O endereço
da pilha não foi medido: quem confirma é o rádio.

**O LED verde (v149 e v151).** A v149 chamava `0x01E40CD2(b[0x15E42], 1)`, que vem logo depois de abrir o áudio no laço de fábrica
(`0x01E47BF2`), e tomou a rotina pelo LED por causa da posição dela. Estava errado: ela escolhe o caminho de RF (1 RX, 2 TX, 0 desligado),
e o `0x01E40CAC` que ela usa é o GPIO do `0x33` do BK4819. Com 0 no fim da portadora, o rádio podia ficar surdo a sinal fraco com o SQUELCH
ligado. A v151 tirou a chamada. Fora dela, a sequência de fábrica ao abrir o squelch só mexe no áudio e nos dois pinos do amplificador, e o
LED deve vir deles: o `rx_portadora` chama o `PEDE_AMPLI` (`0x01E39E2C`: 5 pede, 6 solta) e o `AMPLI` (`0x01E39CFC`) quando a portadora
muda, com o estado no bit 7 do `TELA_APRS`, e o áudio do chip fica fechado (`AUDIO_DO_CHIP`, `0x01E39E22`), o que mantém o alto-falante
mudo. O dono não voltou a citar o defeito, mas não confirmou o LED, e isso fica como não provado.

**A caixa (v149).** A do APRS abre com a última mensagem, como a do Morse, e a primeira tecla troca o texto todo: é a marca `0xAA` do
editor de fábrica.

**O `#` e o MENU EXIT TIME (v151).** A tela MESSAGES roda dentro do OK do menu, e o tique (`0x01E41954`) segue descontando o
`h[0x14680+709*2]`. Zerado, o `0x01E46B14` fecha o menu assim que o laço de fábrica volta: era o `#` depois de muito tempo, que caía na
tela principal e passava por uma tela preta riscada. Ao sair da tela, o `TEMPO_MENU` (`0x01E484F8`) rearma o tempo.

**Um clique (v151).** Os dois MESSAGES levam a `MARCA_DIRETO`: o `menu_ok_item` põe `MENU_EDITANDO` em 1 e chama o OK de fábrica uma vez só,
porque o set não usa o que a abertura faz. Na pasta, o valor do item é `OK TO LISTEN`, como no UV-17L.

**O MO (v151, v153 e v154).** A rotina de fábrica põe 5 no `MODO_TELA` em `0x01E45344`. O remendo de `0x01E4534C` vira nop o teste da
portadora do lado que está na escuta, e o caminho é sempre o de `0x01E3FDE4`, que volta ao lado em evidência. O de `0x01E45382` faz o
medidor começar vazio. A barra tinha dois bloqueios: o `medidor_s` esperava o `b[0x14690]` chegar a 5, e ele só conta no estado 3, que o
MO pula (`ESTADO_RX` em 5); e o `b_sinal` só desenhava nos modos de tela 0 e 3. A v153 resolveu o primeiro, e a v154, o segundo.

**O PF3 LONG e a lanterna (v152).** O `0x14BDA` (`0x902E` no cabo) é o quarto byte dos PF: a partida aceita até 8, e a fábrica não o lê. 0 é
o MO, e 8, a lanterna. A fábrica manda o código longo a 1 s, e o `lanterna_tecla` toma a tecla antes, na 98ª volta. Acesa, o bit 7 do byte
marca o estado, e os bits 6:4 guardam o BRIGHTNESS de antes. Ela é um estado, não um laço: o laço do sinal segue, e o PTT transmite. O
`desvio_envia` (`0x01E3ADBC`) segura o envio ao LCD enquanto ela está acesa, e o branco fica, com a TX ou com o que for.

**O espaço.** O `.sons` são as entradas 0..117 da tabela de caminhos (`0x01E5E8FC..0x01E5EAD4`, 472 B), que a fila não lê desde o remendo
de `0x01E40628`: só a leitura em `0x01E40636` aponta para a faixa, e ela soma índice de 118 em diante. O `.fim` entra na frente do
`.text`, na área do fim da imagem, e a caixa mora nele. Os nomes de item de fábrica sem ponteiro são as áreas `.mortos1` a `.mortos10` (v152, 422 B em 10 pedaços, de 14 a
104 B; o `montar.MORTOS` as lista, e o `conferir.py` as confere). Na v154 sobram 2 B na tela B, 4 B no `.sons`, 6 B no `.reserva`, 6 B no
`.fim` e nada no `.caminhos`: recurso novo aqui pede liberar espaço antes.

No ar, medido pelo dono, o BJ lê até 15 WPM, e o melhor tom é 700 Hz. A 20 WPM o ponto e a pausa têm 60 ms, e a pausa quase some nos
42 ms que o tom dura além da última amostra.

## 37. O cabo do Tempra Link, o Bluetooth e o espaço para o controle remoto (estudo de 17/11)

O Tempra Link do BJ (`tempralink/`) usa a seção 4 inteira: o magic, o `F`, a cifra, o `R` e o `W` de 64 bytes, o `E`
e o estendido de 24 bits. Duas coisas do estendido ficaram registradas nele:

- **O que se grava pelo estendido** é só `0xC1000..0xD5FFF` (o `gancho_cabo`): os bancos, o WATCH, o VFO C, o Morse e o
  APRS. O logo (`0x10000`) se lê, mas não se grava: o rádio responde o ACK e não grava nada. O comentário do
  `tools/cabo/logo.ps1`, que dava o logo como gravável desde a v13, estava errado.
- **O 0x9000 vem da RAM** (seção 4), então o rádio que mudou um ajuste desde a leitura aparece como conflito, e o
  programa não grava por cima.

O que segue foi **lido no código da v155, sem nenhum teste no rádio**, por um levantamento para o controle remoto.

**O Bluetooth é BLE GATT.** A tabela ATT em `0x01E61512` tem o serviço `FFE0` (a característica `FFE1`, handle `0x15`,
de leitura, escrita e notificação; a `FF31`, escrita de 20 bytes, que conta como uma autenticação; e a `FF32`, de
notificação) e o serviço da JieLi `AE00` (`AE01` de escrita e `AE02` de notificação). A escrita na `FFE1` (o tratador
`0x01E4E272`, um `tbh` por handle) chama `0x01E41706`, que copia os bytes para o **mesmo buffer** do cabo e roda a mesma
procura do magic (`0x01E41762`); a resposta sai por notificação no handle `0x15` (`0x01E4E884`). O SPP clássico não
chega a esse buffer: só `0x01E4B438` (a UART) e `0x01E41718` (o BLE) escrevem nele. Qualquer escrita pelo BLE põe
`b[0x153A0] = 1`, e a UART passa a ser ignorada (`0x01E4B47C`) até o fim da sessão (`0x01E4BAB8`) ou a partida
(`0x01E56B04`).

**O nome do Bluetooth** (v179; conferido no desmontado, e no rádio na procura do PC). O `walkie-talkie` de fábrica são
13 bytes em `0x01E600F4`, a única cópia no `app.bin`, e só dois lugares carregam esse endereço, os dois copiando 13
bytes fixos (`rep 13`). Em `0x01E3CEC8`, a montagem do anúncio, em `r7 + 1072`: as flags (`02 01 06`), a lista de UUIDs
de 16 bits (`03 02 E0 FF`, o `FFE0`), o nome (`0E 09` e os 13 bytes) e um dado do fabricante (`07 FF 11 02` e 4 bytes),
30 bytes ao todo; a resposta à procura leva o nome de novo (`0E 09` e os mesmos 13 bytes, 15 bytes). Em `0x01E56C00`, a
cópia para a RAM `0x716C`, que deve ser o nome lido na ligação. O tamanho (o `14` do `0E`) é imediato nos dois, então o
nome novo tem de ter 13 letras: a v179 grava `BJ8300-TEMPRA` no lugar, pela lista `TEXTOS` do `montar.py`, sem código.
Desde a v213, o anúncio sai da cópia na RAM, e o nome segue o KEYPAD
([seção 74](#74-o-que-o-dono-achou-no-rádio-em-3012-v213)).

**A fila do que sai pelo BLE** (v180; conferido no desmontado, e no rádio a tela veio pelo Bluetooth). O envio da
notificação no handle `0x15` (`0x01E4E884`, o `app_send_user_data` da JieLi) pergunta à biblioteca quanto cabe
(`0x01E4E7F2`, o comando 9, o `ATT_VAILD_LEN`) e só manda o que cabe: o resto volta com 1, e ninguém olha. A biblioteca
guarda o que vai sair numa fila, aberta a cada ligação em `0x01E4E4D0` (o comando 7, o `ATT_SEND_INIT`) com o buffer de
947 B em `0x13BC4` e o MTU 247; ela o parte (`0x01E0A4B0`) em 188 B de controle, o MTU (onde o pacote se monta) e a
fila, o resto: 512 B. O quanto cabe (`0x01E0A33C`) conta 6 B a mais por pacote, e a troca de MTU deixa o pacote no menor
dos dois, o do celular ou o dela (`0x01E10C2A`). A resposta do remoto (9 B) e o retrato (516 B, em 26 pedaços de 20,
`firmware/src/remoto.c`) saem de uma vez e ocupariam 687 B: com 512, os 7 últimos pedaços, com as somas, se perdiam, e
nenhum retrato chegava inteiro pelo Bluetooth (o estado, de um pacote só, chegava). A v180 troca o `r0 = 247` de
`0x01E4E4D6` por `r0 = 23`, e a fila vai a 947 - 188 - 23 = 736 B; o pacote fica em até 23 B, e o retrato já sai em 20.
O `conferir.py` confere a conta com o tamanho do `retrato.h`. Cabe um retrato por vez, com 49 B de folga, e o Tempra
Link pede o seguinte só depois de o anterior chegar.

**Fora da sessão, a UART só procura o magic.** O laço da interface (`0x01E4B416`) lê a UART a cada volta, até 72 bytes,
para `0x16671 + h[0x1666C]`; com 7 bytes ou mais chama `0x01E3FD12`, que procura o `G` e compara 7 bytes com
`0x01E5BE40`, e sem magic zera o buffer. A sessão de programação para o rádio (`MODO_TELA = 8` e a tela de sessão), e
por isso não serve para um controle remoto: ele teria de entrar pela chamada de `0x01E4B4B4`, com quadros próprios, e
deixar o resto seguir para o `0x01E3FD12`.

**O espaço.** Hoje sobram uns 50 bytes. Sem tirar função nenhuma, há código que os ganchos já deixaram sem chamador
(conferido com quatro variantes de alcance, inclusive os ponteiros de dado para o código da RAM): restos das rotinas de
espectro de fábrica, cerca de 1 KB em pedaços de 32 a 174 bytes; as funções de fábrica que só a tabela de menu antiga
apontava, 556 bytes; e restos do G.729 e do MP3, 196 bytes. Um controle remoto mínimo (tecla, PTT e estado) foi estimado
em uns 150 bytes, e com o espelho da tela em uns 340; a RAM livre para o estado seriam `b[0x14BED]` e `b[0x14BEE]`.
Nada disso virou firmware: cada pedaço precisa da prova no desassemblado antes de ser reaproveitado. (Virou na
v156, com a prova: seção 38.)

## 38. O controle remoto (v156 a v161)

O controle remoto mora no `firmware/src/remoto.c`, inteiro na faixa livre do G.729 e do MP3 (`.livre`). Para caber,
dez rotinas do `mensagem.c` foram, sem mudança, para trechos de fábrica que os ganchos do espectro deixaram sem
chamador (`mortos11` a `mortos20` no `bancos.ld`). A prova de que estão mortos desmonta o fim do `app.bin` (de
`0x6AC0C` em diante, o que é copiado para a RAM) no endereço dele, `0x02000000`: no endereço da flash, as chamadas de
lá não aparecem, e sete trechos que pareciam mortos estavam vivos. O protocolo e os bits estão no alto do `remoto.c`;
aqui fica o que o firmware mostrou.

**Os ganchos.**

- **Os quadros do PC** caem no buffer da sessão. As duas chamadas do conferidor do PROGRAMBT11U (`0x01E4B4B4`, o cabo,
  e `0x01E41762`, o BLE) passam pelo `remoto_cabo`, que procura o quadro `'~' 'R'` mais novo e devolve 0; sem quadro,
  segue para o conferidor, e o CHIRP fica como estava. O laço do cabo (`0x01E4B46E`) lê até 72 bytes por vez e, com 7
  ou mais, chama o conferidor; se ele não devolve 1, zera a conta (`0x01E4B4F8`). Por isso o PC manda os quadros comuns
  em dupla (um quadro cortado aparece inteiro na segunda cópia), e o pedido de fatia da tela num quadro só: duas
  cópias podiam ser atendidas duas vezes.
- **As teclas.** As duas leituras do `mensagem.c` (`0x01E43D50`) passam pelo `remoto_tecla`, que devolve a tecla do
  remoto quando nenhuma está apertada e manda a resposta de 9 bytes. A máquina de teclas de fábrica (seção 24) quer a
  mesma tecla em 3 leituras de 10 ms, e o toque curto sai na soltura, pela tabela `0x01E60369`; ali o `1` e o `0` têm
  eventos próprios (`0x60` e `0x22`), que viram algarismo em `0x01E4635C`. Com a luz apagada, a primeira tecla só a
  acende: medido pelo remoto, o primeiro toque depois de um tempo parado não mudou nada na tela, e o seguinte mudou.
- **O PTT.** As cinco leituras da execução (`call 0x01E001BA(12)` em `0x01E40DEA`, `0x01E43C0A`, `0x01E43EBE`,
  `0x01E46E78` e `0x01E47988`) passam pelo `ptt_porta`, que guarda o r2 e o r3. **O PA12, o PTT, é também o fio do RX
  da serial do cabo:** na v156 os quadros do PC apertavam o PTT (o rádio transmitiu do 5º quadro em diante; abrir a
  porta sem mandar nada não transmite). Desde a v157, com o remoto ligado pelo cabo, o PTT é só o do quadro.
- **O espelho.** O `desvio_envia` (`0x01E3ADBC`) chama o `remoto_envia`, que escreve cada linha da janela direto no
  anel da UART (`0x151AC`, 2400 B), com a mesma trava do `0x01E41676`.

**A saída da UART não anda enquanto a tela se desenha.** O `0x01E41676`, que põe bytes no anel, só trava, copia e
solta. Quem esvazia é o `0x01E4DFB6`: tira até 1200 B para o buffer `0x16A82` e chama a escrita do dispositivo (o
ponteiro em `[0x14784]`, + 20). Ele é chamado pelo tratador do fim do envio (`0x01E4DFFA`) e por um tique periódico
(`0x01E4E074`), e, medido no rádio, nenhum dos dois roda no meio de um redesenho: a tela inteira desenhada de uma vez
leva só 28 linhas (2048 B), a 115200 e a 460800, e uma tecla que muda a tela leva de 25 a 34 linhas. A v157 esperava
até 250 ms por lugar no anel, com o rádio parado e a saída também (só o alto da tela chegava ao PC). Desde a v158 a
linha sem lugar para o pior caso (160 corridas, 488 B) se perde na hora, e fica a marca.

**A tela inteira, por fatias (v158).** O PC pede um nó de uma árvore das 128 linhas, no 5º byte do quadro (o 1 é a
tela toda, o `n` tem os filhos `2n` e `2n + 1`); o rádio redesenha a tela inteira (`0x01E44812`, a principal, ou
`0x01E489E0`, o menu) e manda só as linhas do nó. A fatia que não cabe se parte ao meio, até 4 linhas (o pior caso,
4 × 488 B, cabe). Medido: a tela principal tem 8,3 KB e vem em 8 fatias de 16 linhas, em 1,3 s a 115200 e em 0,73 s a
460800; cada fatia leva uns 65 ms até a primeira linha. Uma compressão (a cor de duas corridas atrás num byte só)
deixaria as linhas com 58% do tamanho, medido com a tela de verdade, e ficou de fora por falta de espaço.

**As marcas (v159).** O bit 6 do `CONTA` diz que a última fatia não coube; o bit 5, que o espelho perdeu linha desde a
última resposta, e a resposta o leva (o bit 5 do lado) e o limpa. Na v158 era uma marca só, e a fatia seguinte a
apagava: com uma tecla apertada no meio da tela inteira, o PC terminava com um pedaço velho. O carimbo do vigia ficou
com 5 bits (16 a 31 carimbos de 64 ms: o bit 4 do tempo passado).

**O lado em bits crus (v159).** A resposta leva a vista do WATCH, a evidência no B, a dupla escuta parada no outro
lado e o rodízio com a terceira no lugar, e o PC faz a conta da letra que o medidor mede (o `remoto.c` ficou 14 B menor
que na v158).

**A serial do cabo a 460800 (v160).** A partida liga a UART pelo `0x01E4381A(baud)` em `0x01E54A92`, com
`r0 = 0xE100` (57600) na instrução de antes. O imediato dessa instrução de 4 bytes é `(0x80 | os 7 bits de baixo)`
rotacionado à direita pelos 9 de cima da meia palavra: `0c61` dá 57600, `0be1` dá 115200 (o do modo UPDATE, em
`0x01E4C092`, que fica) e `0ae1` dá 460800 (conferido no montador da JieLi). A v157 passou a 115200 e a v160 a 460800,
que funcionou no rádio; o `conferir.py` confere o valor pelo imediato e que o modo UPDATE segue a 115200.

**A v161 (sem teste no rádio).** A luz não apaga com o remoto ligado: o `gancho_luz` já estava na única chamada que
apaga (`0x01E46578`). E a fatia não se redesenha no meio de uma digitação (`b[0x14A35]`, os dígitos digitados): a
tela inteira mostra o lado normal, porque só as rotinas de digitação mostram os dígitos (o `tela.c`), e a digitação
sumia do visor em menos de 1 s, pelo PC ou pelo teclado do rádio. Ela não se perdia por dentro (a tela inteira só
zera o `b[0x14685]`, que vale 2 na TX).

## 39. O retrato da tela, a tela apagada, o ROGER CUSTOM e as rotinas mortas do menu (v162 a v165)

**O retrato (v162).** O espelho da seção 38 mandava a tela em pixels, e uma tela inteira passava de 8 KB. O retrato
manda o que a tela lê: os valores que ela pede ao `bancos.c` e ao `mensagem.c`, o que ela lê do chip de dados (o
começo e o nome do canal da terceira, o nome da memória do rádio) e 22 faixas da RAM, uns 500 B com as somas de
Fletcher, em pedaços de 20 B (o que uma notificação do BLE leva sem MTU negociado). As faixas saem do
`firmware/previa/retrato.py`, que roda as cenas da prévia com a `RAM()` instrumentada e junta os endereços constantes
do código e as tabelas lidas com índice; ele gera o `src/retrato.h`, com a versão (um byte do sha256 das faixas e das
tabelas do menu). O PC desenha com o mesmo código (`tela.c` e `telas.c`) sobre a máquina da prévia
(`firmware/previa/maquina.c` e `tela_pc.c`), compilado pelo zig para o Delphi (os `.obj` de 32 e 64 bits) e para o
Android (a `.so`). O `tests/teste_tela_pc.py` transforma cada cena da prévia no retrato que o firmware mandaria e
confere o desenho do PC contra a imagem da prévia: 91 cenas iguais pixel a pixel, e as 6 caixas da MESSAGES iguais na
região delas. Fica fora o que o firmware desenha com dado de parâmetro: as colunas do espectro, a tela do APRS e do
Morse (o laço deles desenha o histórico da flash, e o laço do sinal, que manda o retrato, fica parado), a busca e a
partida do rádio. O estado do scan QT (rodando ou parado) é o `b[0x148D0]` (`[0x14680 + 592]`, gravado em `0x01E46FE6`
e `0x01E474FC`), lido do desmontado e não provado no rádio.

**Quem manda o retrato.** O `remoto_tecla` responde e, com a tela pedida, marca o retrato pendente (o bit 5 do
`CONTA`); quem o manda é o `remoto_retrato`, chamado pelo `gancho_teclas` no laço do sinal. O `remoto_tecla` também
roda no fundo do Morse (o `tecla()` do `mensagem.c`), onde só sobravam 184 B de pilha, e a primeira versão, que
mandava dali, passou 60 B.

**O menu (v163).** O ponteiro do menu (`b[0x14BF4]`) traz o endereço do `menu_tabela` desta compilação
(`0x01E2AA74` na v163), e a prévia usa `0x01E30000`: sem bater, o `menu_nivel` dava "fora" e o PC desenhava o menu de
fábrica, sem as pastas. O retrato leva o endereço do `menu_tabela` nos valores, e o PC põe o ponteiro no mesmo lugar
da tabela da prévia. O teste diferencial não pegou porque montava o retrato da RAM da prévia; desde então ele põe o
ponteiro no endereço do `build/simbolos.txt`, e as 52 cenas de menu dependem disso.

**A tela apagada (v164 e v165).** No laço do sinal (`0x01E464E4`), todo evento de tecla chama `0x01E3951C`, que
acende a luz e recarrega o tempo do ABR; com a marca da luz (`b[0x15386]`) em 0, o evento se descarta
(`b[r3] = 255`): por isso, apagada, a primeira tecla só acende. O bit 4 do quadro vira o bit 6 do `CONTA` (o
ESCURO), e uma tecla do próprio rádio, o 7 (o ACORDADO). Com o ESCURO, a luz segue acesa para o firmware e as teclas
do PC valem de primeira, mas o `luz_ciclo` dá 0 ao PWM (seção 23); com o ACORDADO, a tela acende pelo tempo do ABR, e
o `gancho_luz`, a cada volta com o ABR vencido, o zera e reaplica a luz. O `gancho_teclas` reaplica a luz a toda volta
(no `remoto_retrato` a chamada passava 16 B da pilha de fábrica, em cima do quadro de 80 B dele), e o vigia apaga o
ESCURO com o REM. Na v164 o ACORDADO ficava até o fim do ABR, que cada tecla do PC recarrega: a tela acordada não
voltava a apagar com o pedido novo. Na v165 o ACORDADO só fica se o ESCURO já estava (o pedido novo apaga na hora), e
a resposta leva o ESCURO com o ACORDADO no bit 7 do rem, que o PC de antes ignora (o byte do lado acima de 63 ele
recusaria).

**O ROGER CUSTOM (v164).** O valor 5 no `0x9017`; o desvio do caminho do BEEP (`0x01E4461E`, "se for 0, pula", seção
12) já o leva ao `gancho_roger_tons`, que chama o `roger_custom`. As notas ficam no setor `0xDA000`, livre no mapa:
"BCO1" (a marca que o `MARCA_DE` dá a todo endereço que não é de outro registro), a quantidade, um byte livre, 32
notas (Hz e ms, u16) e a soma, 136 B. A soma é a das palavras de 16 bits mais `0x1234`: a dos outros registros
(`soma = (soma << 1) + byte`, em 16 bits) só enxerga os últimos 16 bytes, e o `tests/teste_roger.py` mostrou um byte
estragado no começo passando; os registros de antes ficam com a deles, para não invalidar o que está gravado. O
registro inteiro na pilha do fim da TX passava 16 B da de fábrica, e ele se lê nota a nota, duas vezes: uma confere a
marca, a quantidade, a soma e o total (até 3 s, o que segura a TX), a outra toca. A faixa de cada nota o Tempra Link
confere ao gravar. A janela da gravação estendida do cabo (`gancho_cabo`) vai até `0xDAFFF`.

**As rotinas mortas dos itens do menu (v164).** A tabela de menu de fábrica morreu na v43 (o `.reserva` mora nela), e
com ela as rotinas que só ela apontava: o get, o set e a exibição dos itens que saíram do menu ou que trocaram de
rotina na tabela nova.

| Faixa | Itens | B |
|---|---|---|
| `0x01E3E25A–0x01E3E32C` | Zone Or Channel: o set | 210 |
| `0x01E3C6E8–0x01E3C7AA` | CH-NAME: a exibição e o get | 194 |
| `0x01E3C7BE–0x01E3C82E` | CH-NAME: o set | 112 |
| `0x01E3CDAA–0x01E3CDE2` | LANGUAGE: a exibição | 56 |
| `0x01E39928–0x01E39956` | VOICE: o get e o set | 46 |
| `0x01E3D0E0–0x01E3D10C` | NOISE REDUCTION: o get e o set | 44 |
| `0x01E3C91E–0x01E3C946` | ROGER: o get e o set | 40 |
| `0x01E3C9A8–0x01E3C9D0` | LANGUAGE: o get e o set | 40 |
| `0x01E3D058–0x01E3D06C` | SCRAMBLE: o get | 20 |
| `0x01E3E242–0x01E3E256` | Zone Or Channel: o get | 20 |

Cada faixa vai da entrada da rotina à entrada seguinte, e a instrução de antes dela é um retorno ou um goto. A prova,
sobre a imagem de fábrica e a montada: nenhum desvio de 2 ou de 4 bytes de fora cai dentro (os da cópia da RAM pelo
endereço de lá, `0x02000000`, e os do código nosso pelo `bancos.dis`), e nenhum valor de 32 bits, em nenhum
deslocamento, aponta para dentro, fora a própria tabela de fábrica. O `conferir.py` (2j) refaz a dos valores e a dos
desvios de 4 bytes a cada build. Os dois remendos do `nome_tamanho` e do `nome_para_editor` (v52) estavam dentro do get
do CH-NAME de fábrica e saíram com ele (o `nome_para_editor` também). As faixas recebem rotinas que só o nosso código
chama (o 2b recusa as que o firmware chama): o `roger_custom` na 21, o `meu_indicativo` na 22 (v165) e o
`grava_registro`, o `soma_de` e os bipes na 23; as outras ficam com os bytes de fábrica (o `montar.py` e o
`conferir.py` aceitam a faixa vazia).

## 40. O Bluetooth no TX, a busca no compasso do UV-17L e o THRESHOLD (v166 e v167)

**O Bluetooth no TX (v166).** O início da TX (`0x01E41212`, dentro de `0x01E41022`) chama `0x01E3CFD6`, o
`ble_module_enable(0)`, quando o BLUETOOTH está em ON (`b[0x14B89]` = 1), e o fim dela (`0x01E473D4`) chama
`0x01E3CFD2`, o `enable(1)`; o set do item BLUETOOTH é outra rotina (`0x01E3CFDA`). O `enable(0)` fecha a ligação com
o motivo `0x13`: o celular a viu cair de 29 a 75 ms depois de cada PTT, do rádio ou do app, e o PTT do app durava 1 s
(o vigia do remoto, seção 38). O porquê da fábrica não está no código (poupar energia, ou o rádio do BLE no áudio do
TX). Na v166 a chamada do início passa pelo `ble_tx` (`remoto.c`), que só desliga sem ligação aberta: o handle dela
fica em `h[0x146D2]`, 0 sem ligação; e o `enable(1)` do fim, com a ligação aberta, não faz nada (`0x01E3CE3E`). O
desligar do Bluetooth inteiro (`0x01E4F420`) é outro caminho: só o evento de tecla 133 (`0x01E55740`) e a partida o
chamam.

**A busca de fábrica.** O laço do sinal (`0x01E4622A`) reparte o trabalho em 10 fases
(`b[0x14612]`, de 0 a 9; o tbh de `0x01E469EC`). Na fase 4 roda a tarefa da busca (`0x01E46AC0`), nos modos de tela 3
(a busca nos canais e no VFO) e 11 (a do NOAA; `b[0x1533D]`); a fase 9 (`0x01E46C1E`) só faz algo no modo 4, e a 0 leva ao
despachante lento (`0x01E46A38`). O passo da tarefa fica em `[0x148BC]`: 1 mede o squelch (`0x01E44818`: o bit 1 do
registrador `0x0C`, ou 1 com o SQL em 0), 2 e 3 são a retomada, 4 avança e 5 para. As rotinas que avançam
(`0x01E458E4` no modo 3, `0x01E45A42` no 11) voltam sem fazer nada enquanto `h[0x14618]` não é 0 e, depois de
avançar, o põem em 2; quem o desconta é o tique de 100 ms (`0x01E417B4`), e só fora do TX (`b[0x1533C]` = 0). Daí 3 a
5 canais por segundo, no canal e no VFO. As setas seguradas são rápidas porque o tratador das teclas zera o
`h[0x14618]` e chama o avanço direto.

**A busca da v167.** O `desvio_busca_fase9` (`tela.c`) troca os 4 primeiros bytes da fase 9 (`0x01E46C1E`, "r0 = r9;
r0 = b[r6+r0]", que lê o modo): nos modos 3 e 11 segue para a tarefa da fase 4 (`0x01E46AC0`, que lê o modo de novo),
com os mesmos registradores, porque os dois casos saem do mesmo tbh; nos outros volta a `0x01E46C24`. E o 2 das duas
rotinas que avançam vira 0 (`0x01E45946` e `0x01E45A7C`). A tarefa roda duas vezes por volta do laço, e cada canal
ficou com uma medida só, na chamada seguinte à sintonia: foi por isso que a busca não parava (seção 41). Na tarefa, os passos que não são o 1 nem o 4 só vão às conferências
dos modos 11 e 17 e ao fim (`0x01E4772E`); a retomada (o SCAN RESUME parado num sinal) espera o 50 que ela mesma põe
no `h[0x14618]`, contado pelo tique de 100 ms, e o 0 das teclas e do fim da busca fica como era. Medido só no código.

**O THRESHOLD (v167).** O `0x9022` dos ajustes (`b[0x14BCE]`) nada de fábrica lê nem grava: nenhum acesso pela base
e deslocamento, nenhum ponteiro de 32 bits e nenhum deslocamento de 16 bits (1358) para ele, e o saneamento da
partida só olha de `0x14BD7` a `0x14BDD`. O driver `rt900` do CHIRP o chama de `unused_9022:7` e `tailcode:1`. O
THRESHOLD guarda ali `0xD0` + o S - 1, e lê S1 fora disso (o `0xFF` da flash apagada, o 0 das imagens de antes). O
`busca_sinal` (`bancos.c`) entra no lugar das duas medidas do squelch que decidem parar (o passo 1: `0x01E46AEC` no
modo 3, `0x01E46F20` no 11): com o squelch aberto e um THRESHOLD acima de S1, o sinal abaixo do S escolhido conta como
silêncio. O S é o do medidor da barra (seção 27: S n com 2n - 1 segmentos ou mais), pela conta do `medidor_s` sem as
condições dele (`segmentos_rssi`), porque o medidor só mede com o rádio recebendo e a busca mede logo depois de
sintonizar. As medidas das retomadas (`0x01E46EAA`, `0x01E46EC2`, `0x01E46F46`, `0x01E46F5E`) ficam com o squelch.
Quem abre o áudio é o firmware de fábrica, por outro caminho: abaixo do THRESHOLD, um estalo curto antes de pular é
possível, e não foi testado.

**O espaço.** O item ocupa uma posição a mais no `menu_tabela` (97, de 28 B). O `segmentos_rssi` (94 B) foi para a
faixa morta 22 (seção 39), com o `meu_indicativo`; e para o `.livre` caber, o `linha_poe`, o `troca_par`, o
`editor_texto` e o `fcs` do `mensagem.c`, que só o nosso código chama, foram para as faixas 24 a 27. Sobram 18 B no
`.livre` e 114 B no `.text`. O retrato muda de versão (195 para 57), porque a versão leva as tabelas do menu.

## 41. A espera por canal, o número do canal na busca e o asterisco curto (v168 e v169)

**Por que a busca da v167 não parava.** Na tarefa da busca, o passo 1 mede o squelch: aberto, a conta (`b[0x14691]`;
`b[0x14695]` no modo 11) sobe, e a busca para na quarta medida aberta seguida (`0x01E46AFA`, `if (r0 > 2)`, para
`0x01E47748`); fechado, chama o avanço (`0x01E46EB6`, `0x01E46F52`) e zera a conta. De fábrica o avanço volta sem fazer
nada enquanto `h[0x14618]` não é 0, e o 2 que ele mesmo põe ali deixava cada canal de 100 a 200 ms, medido mais de uma
vez. A v167 zerou esse 2: o primeiro "fechado" já levava ao canal seguinte, e cada canal ficava com uma medida só, logo
depois da sintonia, antes de o squelch do chip abrir (o atraso de abertura do squelch do BK4819, no `0x4E`, vem de
fábrica em `0x3815`, com o campo 13:11 em 7). No rádio, a busca não parava nem num sinal S9+60, e andava uns dois
canais para cada um do UV-17L: a volta do laço do sinal é bem mais curta que os 10 ms por fase que a seção 40 supunha.

**A espera em milissegundos (v168).** O relógio de `b[0x14810]` anda 2 a cada interrupção do timer (`0x01E51364`, com
`b[0x14814]` ligado), e o `ESPERA_2MS` de fábrica (`0x01E36286`) espera `2n` nele: é milissegundo. O
`r0 = 2; h[r4+0] = r0` de dentro dos dois avanços (`0x01E45946`, `0x01E45A7C`) vira `call busca_sintonizou`, que guarda
ali a hora da sintonia (os 16 bits de baixo, ímpar, nunca 0) e devolve 0; a volta do avanço vem logo depois, e nenhum
chamador lê o r0 (a tarefa o escreve em `0x01E46EBA` e `0x01E46F56`; as setas chamam em seguida `0x01E40BE6`, que
também o escreve). Nos passos 1 e 4, o `gancho_scan` (o que já pedia o redesenho a cada canal, em `0x01E46EB6`) e o
`noaa_avanca` (novo, em `0x01E46F52`) só deixam o canal quando a hora guardada tem `ESPERA_CANAL` ms, e zeram o
`h[0x14618]` para a trava de fábrica deixar avançar; antes disso as medidas seguem, e o redesenho só se pede quando o
canal sai. Nos passos 2 e 3 o `h[0x14618]` é a retomada: a parada num sinal põe ali 50 no TO e no CO (`0x01E480D8` e
`0x01E46ECC`) e 10 no SE (`0x01E480C8`), e o avanço fica com a trava de fábrica. O tique de 100 ms desce a hora
guardada de 1 (a espera fica 1% mais curta), e as setas (`0x01E4C2F4`, `0x01E4C30C`) zeram o `h[0x14618]` e chamam o
avanço, que guarda a hora como na busca. O modo 11 é a busca do NOAA (o avanço roda `b[0x14BD3]` de 0 a 9, os 10
canais do tempo). Com 100 ms, a v168 parou no sinal, e do canal 003 andou até o 022 no tempo em que o UV-17L andou até
o 033. A v169 usa 60 ms, como o UV-17L. O `tests/teste_busca.py` roda o bloco da busca do `bancos.c` (com o
`gancho_scan`) sobre uma imitação da tarefa de fábrica tirada do desmontado: o tempo por canal, a parada no sinal que
abre antes da espera, a retomada TO, a seta e o THRESHOLD.

**O número do canal na busca.** O nome e a frequência mudavam a cada canal, mas o número ficava o do canal de partida
(desde a tela nova): na busca o avanço carrega o canal com `0x01E40B9E(1, 0)`, que volta em `0x01E40BC4` antes de
gravar o `CANAL` do lado (`0x01E3A42A`). O canal que a busca visita é o `h[0x15E3C]`, e o lado só o recebe quando ela
para (`0x01E40B9E(0, 1)`, na parada pelas teclas e pelo PTT). Desde a v168, com o modo de tela em 3 e o lado em
evidência em canal, a tela mostra o `h[0x15E3C] + 1`, e o retrato ganha a faixa dele (23 faixas, versão 141).

**O asterisco curto.** As teclas do modo de tela 3 caem no tbh de `0x01E4BD72`, com os eventos 19 a 28: o `#` curto
(24), o 25 e o `*` longo (28) vão à parada (`0x01E4BD88`), e o `*` curto (23) ia ao caso que não faz nada
(`0x01E4C49E`). Os eventos saem das tabelas de `0x01E60369` (o toque curto) e de `0x01E6037B` (o longo), mais o código
cru da tecla (o `*` é o 9). Na v168 a entrada do 23 (`0x01E4BD7C`) passa de `0x395` a `0xA`, a da parada, a mesma do
`#` curto; o `conferir.py` (4y) confere as duas.

**O espaço.** O `.livre` não coube por 30 bytes com o código novo do `tela.c`: o `volta_fim` do `mensagem.c` (34 B, só
o nosso código o chama) foi para a faixa morta 28 (seção 39), e sobram 4 B no `.livre`. As rotinas novas do `bancos.c`
ficam no `.text`.

## 42. A gravação do firmware pelo cabo (o protocolo do BinTalk)

O gravador da fabricante (`tools/anc-bootloader/BinTe ANC Bootloader.exe`, a janela BinTalk V1.1) é um programa .NET,
e o protocolo saiu do CIL dele (o `KDH_Bootloader.BootHelper`, o `PackageFmt` e o `BootHelper.Decrypt`); os pacotes do
`PackageFmt.Packing`, chamado por reflexão, são os vetores do teste. O `tempralink/GravadorBJ.pas` faz o mesmo, e a
página Firmware do Tempra Link o usa.

**O pacote**, nos dois sentidos: `AA 55`, o tamanho da carga (2 bytes, o baixo primeiro), a carga e o CRC16-XMODEM
(polinômio `0x1021`, começo 0) de tudo o que vem antes dele, também com o byte baixo primeiro. O primeiro byte da carga
é o comando.

| Sentido | Carga | O que é |
|---|---|---|
| PC → rádio | `06` | começa (o botão Update) |
| | `01` + velocidade (4 B) | 10000 duas vezes, e depois a de trabalho (115200) |
| | `02` + endereço (4 B) + n (4 B) + os bytes | o pedaço pedido do `.anc`, sem a camada KDH |
| | `03` | o fim |
| rádio → PC | `01` | pronto: anda um passo |
| | `02` + endereço (4 B) + n (4 B) | pede n bytes do arquivo a partir do endereço |
| | `03` | terminou |
| | `04` | pede o `03` |

**A conversa.** A serial abre a 9600 8N1, sem controle de fluxo, com o DTR e o RTS ligados, e o PC manda o `06`. A
cada `01` do rádio, um passo: no primeiro (o modo UPDATE respondeu) o PC manda `01 10000` e passa a serial a 10000; no
segundo (a velocidade valeu) manda `01 10000` de novo, e o rádio pede o carregador em pedaços; no terceiro (o rádio
pulou para o carregador) manda `01 115200` e, 20 ms depois, passa a serial a 115200; daí em diante o `01` é só o
andamento, e o PC manda de novo a última carga montada. Quem decide o que gravar é o rádio, que pede os pedaços do
arquivo: o carregador e uma das seis imagens de flash, uns 1/6 do arquivo, que é a conta do andamento do BinTalk. Perto
do fim do arquivo o PC manda o que há, com a carga do tamanho pedido completada com zeros e o n com os bytes que vieram
do arquivo. No fim, o rádio manda `04`, o PC responde `03`, e o rádio termina com `03`.

**Os tempos.** O BinTalk tem um temporizador de 2 s que nasce ligado, que o envio liga se estiver parado, que o `AA`
recomeça e que o pacote certo para; sem pacote certo em 2 s, o último pacote vai de novo, até 5 vezes, e então
"Failure". O Tempra Link faz igual, com duas diferenças: um comando que o BinTalk não conhece (que o deixaria esperando
para sempre) também conta como falta de resposta, e a gravação inteira tem um limite de 15 minutos. Ele troca a
velocidade pelo `SetCommState`, sem fechar a porta (o BinTalk fecha e abre). E só lê a serial quando o estado espera
bytes que ainda não chegaram: a leitura espera até 20 ms pelo primeiro byte, e com o pedido do rádio inteiro na fila
cada passo do processamento esperava esse tempo à toa, umas três vezes por pedido, com o rádio parado esperando a
resposta (o rádio simulado dos testes confere que não sobra nenhuma leitura vazia). O Cancelar só vale antes de o rádio
responder: depois, parar no meio deixaria o carregador esperando, e a janela não fecha enquanto grava.

**A conferência do `.anc`, antes de gravar.** O `ConfereAnc` refaz o que o `firmware/scripts/jlfw.py` confere: o
tamanho do `.anc` do BJ-8300 (4063840 bytes, o de fábrica e os deste projeto); a camada KDH (o `BootHelper.Decrypt`:
KDHT e RBGI por bloco de 1 KB conforme o bloco % 3, nos blocos 2 a n-3); o cabeçalho UFW com o CRC dele e o da tabela
de entradas; o chip AC695X; cada entrada dentro do arquivo; as seis imagens de flash (os tipos 0 e `0x20` a `0x24`) com
os CRCs delas; a chave do chip, achada na entrada `app_area_head` do diretório da primeira imagem; o CRC de cada uma
das outras entradas, decifradas pelo SFC com essa chave; e no `app.bin` a marca do hardware do BJ-8300 (`V01T32`) e a
versão (o texto do item VERSION, no deslocamento `0x5FC10`: `V0.12` no de fábrica). O de fábrica passa igual, e é por
ele que se volta. Um byte trocado em qualquer lugar do arquivo, um byte a menos e o arquivo vazio são recusados
(testado). O download do GitHub se confere antes pelo tamanho e pelo SHA-256 que o GitHub dá; o de fábrica, pelo
SHA-256 fixo no programa (`49525854…`).

**O firmware do rádio, pelo cabo.** A versão em si não vem pelo cabo: o firmware não mora no chip de dados (seção 3), e
a leitura da memória do processador saiu na v111. O que a conversa mostra é se ele é o de fábrica (o estendido responde
com o tamanho pedido) ou o TEMPRA, e a velocidade em que respondeu dá a faixa: 57600 até a v156 (a V3.7T ou anterior),
115200 da v157 à v159 e 460800 da v160 em diante. A versão exata está no rádio, em SYSTEM > VERSION.

**O que se testou.** Os pacotes contra os do `PackageFmt.Packing`; a conversa inteira contra um rádio simulado no modo
UPDATE (`tempralink/testes/SimuladorUpdate.pas`: as velocidades na ordem, os pedaços pedidos iguais ao arquivo, o `04`
e o `03`, a resposta perdida, o CRC errado, o comando desconhecido, o rádio mudo, o que cala no meio e o cancelamento);
a conferência dos dois `.anc`; o firmware do rádio pelo cabo simulado; e o release e os downloads contra o GitHub de
verdade. **A gravação pelo Tempra Link num rádio ainda não foi testada.** O que o rádio faz quando a gravação para no
meio também não se sabe; o que se sabe é que o combo PTT2 + atalho trouxe o rádio de volta de um bootloop (histórico).

## 43. A versão pelo cabo e a compatibilidade (v170)

Até a v169 o firmware não dizia a versão a ninguém: o item VERSION mostrava V3.7T em todas as versões de teste, e pelo
cabo só dava para separar o de fábrica do TEMPRA (pela resposta à leitura estendida) e uma faixa da versão, pela
velocidade da serial; pelo Bluetooth, nem isso. Desde a v170 a versão mora num lugar só, o `firmware/src/versao.h`: o
`montar.py` a grava no item VERSION (no lugar do `V0.12`, em `0x01E5FD10`, com no máximo 5 letras), e o cabo a responde.

**A pergunta:** a leitura estendida de qualquer endereço de `0x3F0000` a `0x3FFFFF` (o tamanho `0xBF`) volta com o
bloco de 64 bytes começando por `TEMPRA ` e a versão (`TEMPRA V3.8T`); o resto do bloco fica com o que o pacote tinha.
O endereço foi escolhido para não mudar nada nos firmwares de antes:

- a faixa fica perto dos 4 MB, longe do chip de dados de 1 MB: o `LE_FLASH` (`0x01E390AC`) manda o comando `0x03` e os
  três bytes do endereço sem conferir nada, e o chip ignora os bits de cima, então um firmware de antes lê ali o fim do
  chip (`0x0F0000`), sem o `TEMPRA ` no começo;
- o bit 22 fica em zero: da v31 à v110 ele ligava o diagnóstico que devolvia a memória do processador.

**O código**, no `gancho_cabo`: com o tamanho `0xBF`, uma cauda para o memcpy da ROM (`COPIA_MEM`, `0x021127A8`) com o
texto `versao_cabo` (13 bytes, no `.mortos23`); com qualquer outro, o `LE_FLASH` de sempre. No desmontado:
`r0 = r1.b0 (s)` e `if (r0 != -65) goto` (o `LE_FLASH`); senão, `r0 = p + 4`, `r1 = versao_cabo`, `r2 = 13` e
`goto COPIA_MEM`. O gancho cresceu 28 bytes e o fim da imagem tinha 22: o `zera` (12 bytes, chamado só pelo nosso
código) foi para o `.mortos21`, que ficou cheio, e o fim da imagem usa 3254 dos 3260 bytes. O build dá `tudo certo`.

**Quem pergunta:** o Tempra Link (Windows e Android, `CaboBJ.pas`) e o driver do CHIRP leem a versão logo depois de
ver que o firmware é TEMPRA, e cada um só trabalha com as versões que conhece (a `FAIXA` do programa e os `FIRMWARES`
do driver, cuja ponta de cima é sempre a do `versao.h`; os testes conferem). Com o de fábrica, com um TEMPRA que não
diz a versão (o de antes da v170) ou com uma versão de fora da faixa, nada se lê nem se grava, porque o rádio pode
guardar outra coisa onde eles gravam. O controle remoto confere numa sessão curta do cabo antes do primeiro quadro, e
espera o silêncio que fecha a sessão (1,5 s). Mudou o que o firmware guarda ou responde, muda a versão, e o programa e
o driver mudam junto.

Sem teste no rádio: falta ver a v170 responder, e um firmware de antes (a v169) ler o endereço novo sem nada mudar.

## 44. As memórias do rádio de AM, FM e SSB como os canais (v173 e v174)

Até a v172 o menu do rádio tinha o item de memória de fábrica (`FMMEMCH`, `AMMEMCH`, `SSBMEMCH`): escolhia um número de
1 a 15 e o OK gravava ali a frequência de agora. Não apagava, não dava nome (só pelo computador) e mostrava os nomes de
fábrica (`Modulation`, `Work Band`, `Frequency Step`). Na v174 e na v175 o menu do rádio teve o **NAME**, o **DELETE**
e o **SAVE** do CH MEMORY, nos itens 2 a 4, com as mesmas telas, teclas e avisos, e os outros itens com nome curto
(desde a v176, em duas pastas, como está mais abaixo):

| Banda | Itens |
|---|---|
| FM | MODE, NAME, DELETE, SAVE (o BAND, o STEP e o LNA seguem escondidos, como na fábrica, que no FM mostrava 2) |
| AM | MODE, NAME, DELETE, SAVE, BAND, STEP, LNA |
| LSB, USB e CW | MODE, NAME, DELETE, SAVE, STEP, BW, LNA, BFO |

**O espaço (v173).** As cinco rotinas de fábrica que desenham o rádio (o modo de tela 2) eram desvios da tela B que
voltavam à de fábrica fora do modo 2. Viraram trocas inteiras: um goto na entrada para o gancho em C, e o corpo, da
instrução depois do goto ao começo da rotina seguinte, vira espaço de código (`montar.py`, `RADIO_B_FUNCOES`):

| Rotina | O que desenha | Corpo livre |
|---|---|---|
| `0x01E44FB0` | o rádio inteiro | `.mortos33`, 216 B |
| `0x01E449BA` | a frequência | `.mortos31`, 360 B (de `0x01E449C0`, alinhado a 4 para a tabela) |
| `0x01E44B28` | o nome da memória | `.mortos32`, 316 B |
| `0x01E45198` | o medidor S | `.mortos34`, 208 B |
| `0x01E49078` | a frequência digitada | `.mortos35`, 264 B |

No desmontado de fábrica os corpos só desenham, na pilha e na memória de vídeo, pelo `janela()` e pelo `envia()` (e os
auxiliares `0x01E448A4`, `0x01E44920` e `0x01E38988` também); o que gravam fora disso o gancho grava sempre: a banda e a
faixa do AM (`0x01E44FD6`, `0x01E45020`) e o nível do medidor S (`0x01E451BA`). Nenhuma devolve valor (todas terminam
no `envia()`), e o `conferir.py` (2j) prova que nada aponta nem desvia para dentro dos corpos.

**As tabelas (v174).** O motor acha a tabela do rádio pela banda em dois lugares, a entrada do menu do rádio
(`0x01E49000`) e o OK (`0x01E49996`): `r = 0x01E61168` (FM e AM, em `0x01E49026` e `0x01E49A3C`) e `+532` para a do SSB
(`0x01E4902C` e `0x01E49A46`). No OK, antes de abrir um item de uma delas, ele chama o get do item e, se vier `0xFFFF`,
mostra a mensagem 62 e não abre; o get das listas nunca devolve isso. A quantidade de itens vem de `0x01E3DE36`
(`r2 = 5` no AM em `0x01E3DE40`, `r2 = 2` no FM em `0x01E3DE46`, `r0 = 6` no SSB em `0x01E3DE48`), e não da varredura
até o item zerado (`FUN_01E4A81A`, cujos outros chamadores, `0x01E4B3FE` e `0x01E4C3C4`, contam as tabelas dos menus
rápidos em `0x01E5E7A0` e `0x01E6066A`). As tabelas novas, `radio_fm_am` (7 itens, no `.mortos31`) e `radio_ssb` (8, no
`.mortos32`), saem do `tela.c` com `0xFF` e zeros, e o `montar.py` as enche a partir das de fábrica: o item de fábrica
com o nome curto, ou a lista no molde do MEMCH (o item 1, tipo 4). Os remendos: os dois `imm32` passam a `radio_fm_am`,
os dois `+532` a `+364` (a distância entre as duas; imediato de 12 bits, o byte 2 e o nibble baixo do byte 3) e a
contagem 2, 5 e 6 a 4, 7 e 8. Morreram também a exibição, o título e o get do MEMCH de fábrica (`0x01E3D1DA` a
`0x01E3D284`, `.mortos36`; só as tabelas velhas apontavam para eles) e as duas tabelas velhas (`.mortos37` e `.mortos38`).
O set do MEMCH (`0x01E3D462`) fica: as listas o chamam.

**As listas.** NAME, DELETE e SAVE são listas como as do CH MEMORY ([seção 32](#32-o-menu-de-canais-ch-memory-v140)):
tipo 4, flags `0x84`, máximo 960, get `lista_le`, sets `chname_grava`, `delete_grava` e `save_grava`. O `lista_item` dá
o número do item − 1 quando a tabela aberta é uma das do rádio, o que cai na ordem do CH MEMORY (CH NAME, DELETE, SAVE),
e só a origem muda: as 15 memórias da banda no lugar dos 960 canais (o LSB, o USB e o CW usam as do SSB). Usada é a de
frequência na faixa da banda, pelo mapa de bits que a recontagem de fábrica (`0x01E3D2B0`, na partida e depois de cada
gravação) monta e `0x01E3D1A0` lê. A linha mostra `01 - NOTICIAS` ou, sem nome, a frequência (o FM em MHz, `105.70`;
o AM e o SSB em kHz); no SAVE, só o número. A lista abre na memória em uso da banda (os bytes `+32`, `+66` e `+149` do
bloco). Sem nenhuma, o aviso novo `NO SAVED MEMORIES` (965); com as 15 usadas, o SAVE avisa `MEMORY FULL`. O OK do NAME e
do SAVE abre o editor, com `FM 02`, `AM 03` ou `SSB 01` no título.

**Gravar.** O SAVE é o set do MEMCH de fábrica (a frequência de agora e, no SSB, a largura e o BFO, na memória do
`VALOR`, e a recontagem), a gravação do bloco do rádio no registro do `0xB000` (`0x01E438A6`, sem argumentos) e o nome.
O DELETE é o que o driver do CHIRP faz: a frequência 0 (no SSB, os 5 B), a recontagem, a gravação do bloco e o nome em
`FF`. Sem nome no editor, a memória fica sem nome (a tela do rádio mostra `NO NAME` ao lado do número), e não `CH 101`
como no canal. A gravação do bloco usa 324 B de pilha: o `save_grava` chega a 640 B no ponto da chamada, e o pior set do menu
continua o `morse_rx_grava`, com 728 de 740.

**Os nomes** ficam onde o driver do CHIRP e o Tempra Link os gravam: no setor `0xC000`, em `0xC010` (FM), `0xC110` (AM)
e `0xC210` (SSB), 16 B por memória, 12 letras e `FF`. Para trocar um, o setor vai para o `0xDB000` (livre) e volta, em
pedaços de 64 B na pilha, com os 12 B trocados (sem os espaços do fim; só espaços, nome nenhum), porque o firmware não
tem buffer de setor sobrando (o dele e a memória de vídeo estão em uso). Se a energia cair entre apagar o `0xC000` e
regravá-lo, os nomes ficam só na cópia do `0xDB000`, e nada os traz de volta sozinho.

**As teclas.** O menu do rádio abre como o principal (`0x01E484F8`, `0x01E4851E` e `b[0x1533D] = 1`) e o OK é o mesmo,
então o editor, a pergunta do DELETE, os avisos e o EXIT de volta à lista do CH MEMORY valem lá. Na tela B, o NAME e o
SAVE têm a marca de abrir o editor depois do OK, o DELETE a de apagar vários, e o título por função do MEMCH (o flag
`0x20`) saiu.

**O espaço depois.** `.mortos31` 352 de 360 B, `.mortos32` 310 de 316, `.mortos33` 214 de 216, `.mortos34` 172 de 208,
`.mortos35` 264 de 264, `.mortos36` 60 de 170, `.mortos37` e `.mortos38` vazios (140 e 168), `.caminhos` 2906 de 2944,
`.reserva` 1498 de 1512, e o fim da imagem 3258 B, como antes. Para caber, o `em_canal`, o `na_lista`, o
`delete_grava`, o `lista_inicio` e o `resumo_texto` saíram do `.caminhos` para os corpos livres.

**As duas pastas (v176).** No rádio, o dono achou o menu misturado e pediu as duas páginas do menu principal: os ajustes
da banda numa pasta e a CH MEMORY noutra. Desde a v176 a entrada do menu do rádio abre na escolha da pasta, como o
principal abre na dos grupos: a `RADIO FM` (ou `AM`, `LSB`, `USB`, `CW`, a banda de agora), com a barra acesa, o `OK ▸`
e os itens dela no corpo, e a `CH MEMORY`. `▲▼` trocam de pasta, os dois pontos embaixo mostram qual, o OK entra e o
EXIT volta às pastas e, delas, ao rádio.

| Pasta | Itens |
|---|---|
| RADIO FM | MODE |
| RADIO AM | MODE, BAND, STEP, LNA |
| RADIO LSB, USB e CW | MODE, STEP, BW, LNA, BFO |
| CH MEMORY | NAME, DELETE, SAVE |

- **As tabelas.** As dos ajustes (`radio_ajustes` e `radio_ajustes_ssb`, os itens de fábrica com o nome curto) moram no
  lugar exato das de fábrica (`0x01E61168` e `0x01E6137C`; o `.mortos37` e o `.mortos38` só com elas, o que o
  `montar.py` confere), porque o firmware as procura ali em quatro pontos: o set do MODE (`0x01E3DF26`: `r4 + 4345` e
  `r4 + 4877`, com `r4 = 0x01E6006F`), o OK (`0x01E49A3C` e `+532`), o EXIT (`0x01E4D552`: `r6 + 5640` e `+6172`) e o
  tempo de saída do menu (`0x01E46B34`, as mesmas). As duas pastas (`radio_pastas`, itens de lista sem get nem set, como
  os grupos do principal) e a CH MEMORY (`radio_memorias`) ficam no `.mortos31`, em `0x01E449C0` e `0x01E449F8`, os
  endereços pelos quais a prévia e o Tempra Link as reconhecem (o `conferir.py`, 4p, compara).
- **A entrada** (`0x01E49000`) só tem trocados a tabela (`0x01E49026`, as pastas), o `+532` do SSB (`0x01E4902C`, `+0`)
  e a contagem (a chamada de `0x01E3DE36` em `0x01E49054` vira `r0 = 2`). A contagem por banda, que agora só o set do
  MODE usa, passa a 1, 4 e 5, sem o MEMCH.
- **O que a v174 e a v175 deixavam errado** (mapeado no desmontado, não visto no rádio): o set do MODE regrava a tabela
  e a contagem do menu aberto com a tabela de fábrica da banda nova (`0x01E3DF38`). Nelas a de fábrica já não era a do
  menu, e o item de memória dela apontava para rotinas que viraram código nosso (o `.mortos36`); na v175 a própria
  tabela virou código e dados. E a saída do menu só volta ao rádio com uma das duas tabelas de fábrica aberta
  (`0x01E4D556`, `0x01E46B38`); com as nossas, seguia o caminho da saída do menu principal (`0x01E4D566`). Na v176 os
  ajustes estão nos endereços de fábrica; nas pastas, o EXIT põe a tabela dos ajustes antes de sair (`b_menu_sai`), e um
  desvio novo faz o mesmo no tempo de saída, nas pastas e na CH MEMORY (`desvio_menu_tempo`, em `0x01E46B2C`, cujo
  gancho devolve sempre 0).
- **Os ganchos** são os do menu principal: o OK nas pastas abre a pasta (`gancho_menu_ok`, com `radio_pasta`), o EXIT
  dentro de uma volta às pastas, e o EXIT editando um item fecha só o item (`b_menu_um`: a pasta dos ajustes do FM tem
  um item só, e com um item o firmware fecharia o menu inteiro).
- **O NAME** mostra no "L" a memória em uso (`01 - NOTICIAS`), como o CH NAME; o DELETE e o SAVE, não.

**O DELETE que não apagava (v176).** No rádio a memória apagada seguia na lista, sem nome e com `0` (a frequência
zerada). A recontagem de fábrica (`0x01E3D2B0`) só liga os bits das memórias válidas (`0x01E3D2EE`, `0x01E3D36C` e
`0x01E3D3DE`) e nunca os desliga, porque na partida a RAM vem zerada. O `radio_apaga` agora zera o mapa da banda (FM
`0x14CAA`, AM `0x14CAF`, SSB `0x14CB5`, 2 B, o que `0x01E3D1A0` lê) antes de recontar. A imitação do `teste_rx.h`
refazia o mapa inteiro, e por isso o teste não pegou: agora ela só liga bits, como a de fábrica, e sem a correção o
teste falha no DELETE, no SAVE seguinte e no SSB.

**Navegar pelas memórias** já existe de fábrica, e é o mesmo gesto do VFO/MR da tela principal, o MENU segurado (o
código 31, `0x01E4CE56`): na tela do rádio o MENU segurado (`0x01E4C8CA`) troca entre a frequência e as memórias da
banda (`b[0x129F9]`), se houver alguma salva, e as setas andam só pelas salvas (`0x01E49184`). Mapeado no desmontado,
não testado no rádio.

**A etiqueta VFO (v177).** Fora das memórias, o cartão do nome mostrava `NO STATION NAME` sem etiqueta, e no rádio o
dono achou que parecia uma estação sem nome. Desde a v177 ele mostra a etiqueta `VFO` no lugar do número da memória e
`FREQUENCY MODE` ao lado (no `radio_cena`, do `telas.c`, pelo `b[0x129F9]`), como o VFO da tela principal; numa
memória, o número (`M003`) e o nome, ou `NO NAME`. A tela B ficou do mesmo tamanho (38858 B), e o desenho do controle
remoto do Tempra Link, que é o mesmo código, foi recompilado (`tela_pc.py`).

**O espaço na v176.** `.mortos31` 328 de 360 B, `.mortos32` 302 de 316, `.mortos33` 202 de 216, `.mortos34` 206 de 208,
`.mortos35` 256 de 264, `.mortos36` 146 de 170, `.mortos37` 112 de 140, `.mortos38` 140 de 168, o `.livre` com 26 B
livres e o fim da imagem 3258 B. Para caber, a `radio_pasta` foi para o `.mortos35`, o `radio_apaga` para o `.mortos36`,
e a `cabem` e a `menu_pasta` (da tela, só o nosso código as chama) para o `.mortos32` e o `.mortos34`; a
`linha_segurada` e as tabelas do espectro e do RX GAIN (v175) saíram do `.mortos37` e do `.mortos38` para o `.mortos32`.
Os ganchos que os desvios chamam ficam no `.livre` (`conferir.py`, 2b).

**O Tempra Link e o CHIRP** não mudam: o bloco do rádio e os nomes são os mesmos, e o `0xDB000` fica fora do que eles
leem.

Testado no PC: o build (`tudo certo`, a pilha e a imagem do mesmo tamanho), os testes do firmware e, no `teste_rx.py`
(seção 13), as três listas nas três bandas, com o setor dos nomes e as rotinas de fábrica imitados como estão mapeados
acima (38 conferências). No rádio, ainda não.

## 45. A velocidade do cabo: SYSTEM > CABLE SPEED (v178, a V4.3T)

**Por quê.** A issue #1 do GitHub (um BJ-8300 V01T32 que veio com o V0.13): com a V4.2T, nem o Tempra Link nem o CHIRP
conversavam pelo cabo, e nenhum byte voltava em nenhuma das três velocidades; o mesmo cabo funcionava a 57600 (o CPS de
fábrica, com o V0.12) e a 115200 (a gravação, no modo UPDATE); pelo Bluetooth o rádio aceitou o magic e respondeu o `F`.
A única coisa que só o cabo da V4.2T tinha era a UART a 460800 (seção 38, v160). Hipótese, sem prova no rádio dele.

**A partida.** A placa (`0x01E546E8`, chamada em `0x01E574A2` pela partida `0x01E57472`) zera a configuração da serial
(`0x01E4335A`: as rotinas da configuração em `0x1475C` viram as vazias e as marcas `b[0x14778]` e `b[0x1477C]` vão a 0) e,
em `0x01E54A92`, chama `0x01E4381A(baud)`, que guarda a configuração (a abertura `0x01E4378A` em `+0`, a velocidade em
`[0x14760]`, o tique `0x01E4E074` em `+20` e o fim do envio `0x01E4DFFA` em `+24`) e liga `b[0x14778]`; com a marca
`b[0x1477C]` em 0, não abre. Quem abre na partida normal não foi achado no desmontado (nenhum ponteiro de 32 bits para a
configuração, nenhuma leitura do `+0` dela): o dispositivo aberto fica em `[0x14784]`, que só a abertura grava
(`0x01E437E6`), e o envio pela serial (`0x01E4DFB6`) depende dele. A carga dos ajustes (`0x01E56084`, chamada em
`0x01E56CB6`: os ajustes em `0x01E564A0`, o `gancho_partida` em `0x01E56AE8`) vem **depois** da placa: o valor salvo não
serve no ponto da partida. O outro caminho da partida (`0x01E56CA2`, o modo de tela 5 sem a carga) fecha a serial em
`0x01E55AF4`.

**A troca com o rádio ligado.** A entrada do modo UPDATE (`0x01E4C08E`) chama `0x01E433A0` (as rotinas vazias, fecha o
dispositivo se `[0x14784]` não é 0, refaz os anéis e liga `b[0x1477C]`) e `0x01E4381A(115200)`, que, com a marca, abre na
hora nos pinos 61 e 62 (`0x01E4378A(baud, 61, 62)`). São os dois únicos chamadores do `0x01E4381A` e, com o `0x01E55AF8`,
os do `0x01E433A0`.

**A v178.** A partida fica nos 57600 de fábrica (o remendo da v160 saiu; o `conferir.py` confere os bytes e a entrada do
UPDATE). A escolha mora no `0x9023` dos ajustes (`b[0x14BCF]`), que nada de fábrica lê nem grava (o deslocamento 1359 não
aparece no desmontado da flash nem no da RAM, os vizinhos 1357 e 1367 aparecem, e a conferência da partida só olha de
`0x14BD7` a `0x14BDD`): `0xD0` + a posição (0 57600, 1 115200, 2 460800); fora disso, 57600. O `cabo_vigia` (no
`gancho_teclas`, a cada volta do laço do sinal) troca uma vez, com a serial aberta (`[0x14784]`), ainda nos 57600 da
partida (`[0x14760]`) e fora da sessão (`b[0x1666A]`), pelo mesmo par da entrada do UPDATE; os 57600 guardados só existem
antes da troca, e o UPDATE põe 115200, então nada mais muda. O set (`cabo_grava`) faz o que o set de fábrica do Zone Or
Channel fazia (`0x01E3E25A`, morto desde a v43): grava (aqui pelo `salva_menu`, como o OK) e reinicia pela rotina de
fábrica `0x01E3E256` (um `goto` para a RAM `0x0200010A`, que liga o bit 4 do registrador `0xA0`), e a velocidade vale
desde a partida. Escolher a mesma não reinicia.

**O espaço.** O item pede uma vaga a mais na tabela (98, 28 B) e 4 B no `menu_textos` (548). Para caber no `.livre`,
saíram dele, para as faixas mortas, rotinas e tabelas que só o nosso código usa: o `coordenada` para o `.caminhos`, o
`calado` para o `.mortos31` (o `bancos.ld` põe as tabelas do rádio antes, no lugar que o `telas.c` lê), o `le32` para o
`.mortos36`, o `radio_banda` para o `.mortos30`, o `junta` para o `.mortos32`, o `luz_prd` para o `.mortos33`, o
`luz_ciclos` para o `.mortos35`, o `nr_piso` para o `.reserva` e as quatro tabelinhas da porta e da NR para o `.mortos1`,
`.mortos5`, `.mortos23` e `.mortos28`. O `.mortos37` e o `.mortos38` seguem só com as tabelas do rádio. Os textos das
opções são vetores com nome no `.livre` (os anônimos iriam para o fim da imagem, que tem 2 B).

Testado no PC: o build (`tudo certo`, as quatro pilhas iguais às de fábrica: o `gancho_teclas` com o vigia fica em
496 B), os testes do firmware e do driver (o `teste_clonagem.py` com as três velocidades). No rádio, ainda não: falta
provar a troca na partida (escolher 115200 e 460800 e ver o Tempra Link conversar na velocidade escolhida) e que o
modo UPDATE e a luz por PWM seguem iguais depois dela.

## 46. Os bancos de cada vigia (v181, a V4.4T)

Até a v180 os bancos ligados eram os mesmos nas três vigias (A, B e C). Desde a v181 o **BANKS > ACTIVE** liga e
desliga os da vigia em evidência, e cada uma tem os seus. O que foi conferido no desmontado, e não no rádio:

**O cabeçalho** (`0xC1000`) tem 16 bytes: os 10 de antes (`BNK3`, os ligados do A em 4-5, o escolhido em 6 e a soma
dos 8 de cima em 8-9) e os ligados do B em 10-11, os da C em 12-13 e a soma dos 14 em 14-15. O firmware de antes lê só
os 10 primeiros, com a soma dele certa; o de agora lê os 16 e, com a soma do fim errada, os 10, com os do A nas três
vigias (`le_cabeca`). O Tempra Link e o driver do CHIRP fazem o mesmo.

**Os mapas** (`MAPA_EXISTE`, `MAPA_BUSCA`; o único leitor deles é `0x01E39FCE`, seção 7) são os da vigia em evidência:
o `filtra` os monta com a máscara dela, e a vigia de um lado sai do `watch_tela` (3 = a C no lado B, a mesma conta da
letra do cartão). Eles se refazem na troca de vigia: a tecla A/B (`gancho_ab`, só quando as vigias não têm os mesmos
bancos) e a saída do menu no SINGLE, que volta ao A (`menu_fecha_decide`). As outras trocas de lado de fábrica
(`0x01E40E52`) são as da TX (`0x01E43F7C`, `0x01E43FB6`, e as destrocas em `0x01E411AE` e `0x01E473EE`), que se desfazem
no fim dela, e a adiada do laço do sinal (`0x01E4772A`), que só roda com `b[0x1537C]` em 1: nada no firmware grava esse
1 (só a leitura em `0x01E40F08` e em `0x01E47708`, e a limpeza em `0x01E47724`).

**A recarga dos dois lados** (`0x01E3A812`) revalida cada lado contra os mapas, invertendo o lado em evidência em volta;
com os mapas de uma vigia, o lado de fora iria para um canal dos bancos da outra. As três chamadas dela que rodam fora
da partida passam pelo `recarrega_lados`, que, com máscaras diferentes, a roda com a união das duas vigias à vista e
depois volta aos mapas da vigia em evidência: o fim do SAVE (`0x01E3AB2E`), o nibble do modo de um lado (`0x01E3E234`)
e a tecla VFO/MR (`0x01E4DC9E`). A da partida (`0x01E56A9E`) roda antes do filtro, com os mapas inteiros. A de dentro do
DELCH (`0x01E3C6C4`) fica: o único chamador do DELCH é o nosso DELETE (o `delete_grava`, no `.mortos32`), que passa
pelo `banco_apaga` com a união. Depois de mudar os bancos (o ACTIVE, o CHANNELS, o DELETE), o `revalida_lados` confere
cada lado contra os bancos da vigia dele.

**A recarga na troca de vigia do TRIPLE (v184).** O B → C, o C → A e a saída do menu no SINGLE com a C em evidência
trocam quem está no lado B (o `c_no_b` do registro do WATCH) e só depois chamam o `recarrega_lados` (no `poe_no_b`), com
os mapas ainda da vigia que estava no lado B. Até a v183 o `filtra_uniao` só refazia os mapas com os bancos dos dois
lados diferentes: com os dois lados iguais e a vigia que saiu diferente (o A e o B em ALL e a C no BK06, no C → A), a
recarga revalidava o A e o B contra os bancos da C, e o `REVALIDA` (`0x01E3A700`) levava cada um ao primeiro canal do
BK06 a partir do seu e o guardava como o canal do lado (`h[0x15E0C]`, `h[0x15E10]`, pelo `0x01E3A42A`). Desde a v184 o
`filtra_uniao` só deixa os mapas como estão quando as três vigias têm os mesmos bancos (o bit `0x40` do
`banco_etiqueta`); senão refaz com a união dos dois lados, iguais ou não. Com as vigias diferentes e os dois lados
iguais, o SAVE, a tecla VFO/MR e o nibble do modo passam a remontar os mapas duas vezes (a leitura dos 960 canais), como
o B → C já fazia. O DUAL não passa pela recarga na tecla A/B. O `tests/teste_vigias.py` roda as rotinas do `bancos.c`
sobre uma imitação da troca de lados (`0x01E40E52`), da revalidação, da recarga, das partidas de cada lado
(`0x01E3A486`, `0x01E3A796`), do carregador (`0x01E3A650`) e da seta (`0x01E40B9E(0, 1)`), e reproduz o defeito com o
`bancos.c` da v183. O `vigia_do_lado` passou do `.livre` ao fim da imagem: ficou o fim com 3.244 de 3.260 B, o `.livre`
com 38.870 de 38.884, e a pilha nos 740, 620 e 696 B da fábrica.

**O filtro em duas passadas.** O `aplica_filtro` de antes guardava a união dos bancos na pilha (120 B). Como a troca de
vigia filtra de dentro da interface, o `filtra` passa duas vezes pelos mapas dos bancos, em pedaços de 24 B: a primeira
só diz se sobra canal, a segunda corta. A partida ficou com menos pilha (de 312 para 188 B no ponto do gancho).

**A etiqueta** (`banco_etiqueta`, chamada pela linha de informações do lado em evidência, com a letra do cartão): com
as vigias diferentes, `BK03`, `BK+` ou `ALL` logo depois da potência. Ela lê o cabeçalho direto do chip, conferindo a
marca e a soma ali mesmo, e não pelo `le_cabeca`: a linha de informações está no fundo da pilha da tela, e cada quadro
conta. Pedida pelo `le_estado`, ela fazia os chamadores dele guardarem mais registradores (uns 80 B de código), porque
o compilador sabe quais registradores cada rotina do mesmo arquivo estraga, e não as de fora. O retrato do controle
remoto leva o valor dela num byte a mais (`RETRATO_VALORES` de 26 para 27).

**O espaço.** Sobravam 141 B, e o item custou uns 500.

- A varredura de alcance da imagem montada (todo valor de 32 bits que aponte para código conta como chamador, as
  tabelas `tbh`/`tbb` até o primeiro destino, e a instrução que o `llvm-objdump` não conhece segue adiante) achou só
  412 B de código de fábrica sem caminho na flash, em pedaços de 26 a 110 B: os `.mortos1` a `.mortos38` já tinham
  colhido o resto.
- As treze rotinas de fábrica da tela de dois VFOs que têm desvio para a tela B (3,3 KB de corpo, e mais o bloco
  `0x01E3BD04` e o complemento `0x01E3C06E`, 1.070 B, que só elas chamam) não viraram trocas inteiras como as do rádio
  na v173: o `LAYOUT` (`0x01E3B1A2`) só dá diferente de 0 nos modos de tela 0, 3 e 5, e fora deles os corpos de fábrica
  desenham nos outros modos (o 4, o 7 do DTMF, o 8 da sessão do cabo, o 11 do NOAA, o 17 e o 20 do espectro, que o
  firmware grava nos tratadores de tecla `0x01E4B4D2`, `0x01E4CAEC`, `0x01E4CD06` e `0x01E4CDCA`, entre outros).
- O espaço saiu do código nosso: o cartão do DUAL e do TRIPLE e o do SINGLE viraram uma rotina só (o `cartao`, de 848 e
  872 B para 1.170), sem mudar um pixel nas 121 cenas da prévia. Para o cartão junto caber na pilha, `unico`,
  `digitando` e `frequencia_grande` se recalculam a cada uso: guardados, atravessavam a chamada da letra grande e o
  quadro passava de 36 para 52 B de locais (com eles recalculados, 28).
- Para fechar as regiões: as tabelas `watch_valor` e `watch_posicao` foram para o `.mortos7` e o `.mortos25`, e as cores
  da linha de informações para o `.mortos32` e o fim da imagem (`.fim.tela.rodata`). O `.mortos37` e o `.mortos38` só
  podem ter as tabelas do menu do rádio, no lugar das de fábrica (o `montar.py` recusa outra coisa antes delas).

Ficou: o fim da imagem com 3.254 de 3.260 B, o `.livre` com 38.874 de 38.884, e a pilha da interface, do laço do sinal e
da partida nos 740, 620 e 696 B da fábrica.

## 47. O botão do volume não chega ao processador (diagnóstico de 29/11)

O dono quis o nível do botão do volume na tela, e tem de ser o do botão (um volume pelas teclas não serve). O firmware
de fábrica não o lê: o ADC lento só lê a bateria, e o áudio recebido vai do BK4819 ao amplificador sem passar pelo
JieLi ([seção 24](#o-limite-do-modem-na-recepção-v89-a-v99)). A v96 tinha lido os 15 canais do ADC lento, mas sem girar
o botão.

Um firmware de diagnóstico sobre a v181 (não lançado, e o código não ficou no repositório) trocou a tela MESSAGES pela
leitura dos canais 0 a 14 (o 15 é o da PMU), cada um com a média e o pico a pico de 32 conversões, umas três vezes por
segundo. O caminho é o da v96, conferido de novo no desmontado de fábrica:

- o `adc_sample` (`0x01E35EAA`) põe no CON (`0x1E3100`) `0xF06E | canal << 8` e liga os bits 4 e 6; para os canais
  0 a 14 não faz mais nada (só o 15 mexe na PMU);
- a interrupção (`0x01E41B12`) guarda o RES (`0x1E3104`) em `h[0x146C8]` e zera o CON;
- a varredura da bateria (`0x01E41A30`, no timer) sai sem fazer nada com a vaga `w[0x1514C]` diferente de −1 ou com o
  bit 4 do CON ligado; no firmware inteiro, só ela lê a vaga (os outros dois `691` são bytes de outra estrutura);
- o diagnóstico ocupava a vaga, esperava o bit 4 apagar e convertia sem o bit 5 (o da interrupção), esperando o bit 7 e
  redisparando pelo 6, como o `0x01E35FCA`; a primeira conversão depois da troca de canal ficava de fora. Na saída, o
  CON como a interrupção o deixa (`0x40` e `0`) e a vaga em −1.

Com o SQL ligado (rádio calado) e com o SQL em OFF (o chiado passando pelo botão), do mínimo ao máximo, **nenhum canal
acompanhou o botão**, nem a média nem o pico a pico. O botão é do caminho do áudio, e a posição dele não chega a
nenhuma entrada que o processador leia: mostrar o nível dele na tela pediria mexer na placa.

## 48. A etiqueta dos bancos sempre, e a marca dos bancos todos ligados (v182)

Desde a v182 a linha de etiquetas mostra sempre os bancos da vigia em evidência (`banco_etiqueta`, no `bancos.c`): `ALL`
sem banco ligado ou com todos os bancos que têm canais ligados, `BK03` com um, `BK+` com mais de um. Os bits 0x80 e 0x40
do valor continuam: o 0x40 diz que as vigias têm bancos diferentes, e só então a tecla A/B refiltra (`gancho_ab`).

**Onde mora a marca.** Saber quais bancos têm canal pede ler o mapa de cada um (120 B) contra o mapa dos canais que
existem, e a etiqueta é desenhada no caminho mais fundo da pilha da interface, que está nos 740 B da fábrica: não dá
para ler 16 mapas ali. A conta se faz quando os bancos mudam (`marca_todos`, chamada pela `revalida_lados`, que o OK do
ACTIVE, o do CHANNELS e o DELETE chamam) e na partida, e o resultado fica no byte 7 do cabeçalho (`0xC1007`, o antigo
reservado): o bit de cada vigia e o bit 3 de marca feita. A etiqueta já lê o cabeçalho da flash para os bancos, e o bit
vem junto. A RAM do firmware não tem bytes livres provados para isso: o `0x15D8A`, entre os dois mapas, é o 121º byte
do vetor do mapa da busca (a partida zera os dois vetores de 121 B juntos, `0x01E568C4`), e um laço de fábrica que o
percorra inteiro veria nele canais que não existem.

**Os casos de borda.** O cabeçalho só se grava quando a marca muda. O de 10 bytes de antes (a soma dos 14 errada) tem o
byte em 0, sem o bit 3, e por isso sai no formato novo na primeira partida, com os bancos do A nas três vigias. O
Tempra Link e o CHIRP copiam o byte; o que eles mudam pelo cabo vale na partida seguinte, como o filtro.

**O espaço.** A marca custou uns 170 B, e sobravam 16 (6 no fim da imagem e 10 no `.livre`). Saíram, sem mudar nada na
tela nem no menu:

- três listas de opções iguais viraram uma (`compressor_opcoes`, com `expansor_opcoes` e `modem_ganho_opcoes` como
  `alias`), e outras três (`agc_opcoes`, com `deenfase_opcoes` e `aprs_decode_opcoes`): o `montar.py` acha cada nome no
  mesmo endereço;
- os textos repetidos entre os arquivos: o `DEFAULT` das listas (o `mic_padrao`), o `CALLSIGN`, o `SAVE`, o `NAME` e o
  `CH NAME` (os títulos do `bancos.c`) e o `RADIO`, o `STEP`, o `BW`, o `LNA` e o `BFO` da tela do rádio (os nomes do
  menu do rádio, no `.mortos31` e no `.mortos33`);
- os oito registradores do modem na entrada da tela MESSAGES, de uma tabela, na mesma ordem (o `0x58` leva o ganho do
  MODEM GAIN);
- a conta dos bancos com canais lê o mapa byte a byte, sem buffer na pilha, e o `banco_liga` usa a mesma conta;
- o `banco_refiltra` (só chamava a `revalida_lados`) saiu, e o `grava_cabeca`, o `aplica_filtro` e o `filtra_uniao`
  foram para o `.livre`.

A cor da etiqueta (`#1d4f91`, só o fundo) escolhe-se dentro da `info`, pelo texto: `BK03`, `BK+` e `ALL` são os únicos
daquela linha com `K` ou `L` na segunda letra. Chamar a `etiqueta` direto custava uns 40 B (ela entra inteira em cada
chamador), e um laço que desenhasse a potência e o banco na mesma chamada passava a pilha da interface e a do laço do
sinal em 16 B. Ficou: o fim da imagem com 3.258 de 3.260 B, o `.livre` com 38.878 de 38.884, e a pilha da interface, do
laço do sinal e da partida nos 740, 620 e 696 B da fábrica.

**As cores da etiqueta (v185).** O dono achou o azul forte fora do tema e escolheu, numa prévia com cinco cores, a
do desenho das etiquetas coloridas do tema (o H, o NR, o NG e o RX): fundo escuro `#0e3a44` (`0x09C8`) e texto ciano
`#67e8f9` (`0x675F`). A `info` escolhe as duas pelo mesmo teste do texto; no desmontado, o banco carrega 2504 e 26463,
e as outras etiquetas 4549 e 61341 (`0x11C5` e `0xEF9D`), com os mesmos registradores guardados. O texto custou 10 B (a
`info` passou de 112 a 122 B). Na mesma rodada a etiqueta saiu do VFO, que não passa por banco: o `informacoes` lê o
`l->canal` (`h[r13+4]`) e, com 0, pula para o FM/AM sem mudar o x (12 B, 686 para 698). Os textos da potência
(`potencias`, 12 B) foram ao fim da imagem, no `.fim.tela.rodata`, junto das cores dela: o `.livre` ficou com 38.882 de
38.884 B, o fim com 3.256 de 3.260, e a pilha nos 740, 620 e 696 B da fábrica.

**O banco nunca gravado (v183).** O mapa de cada banco se lia direto da flash, e um banco que nunca foi gravado é um
setor apagado: lido como mapa, ele tem todos os canais. Na v182 isso fazia os bancos nunca usados contarem como cheios
(com só os bancos de verdade ligados, a etiqueta dava `BK+`), e o ACTIVE os deixava ligar. A conta da `marca_todos`
agora pula o banco cujo registro não começa com o `B` da marca `BCO1` (`0xC2000 + n * 0x1000`). O filtro (`uniao_pedaco`)
e a lista do CHANNELS (`banco_tem`) continuam lendo o mapa cru, como sempre: um banco nunca gravado que já estava ligado
mostra todos os canais, e a lista dele os mostra todos marcados até o primeiro OK gravar o registro. O espaço saiu do
`MARCA_DE`, que se expandia inteiro no `le_registro` e no `setor_livre` e virou uma rotina com os quatro setores depois
dos bancos numa tabela.

## 49. O tom achado do scan QT no cartão do estado (v186)

Um usuário mandou a foto (issue #4): achado o tom (136.5), a tela do scan QT mostrava o tom e, logo embaixo, a metade de
baixo do `SCANNING`. A tela B desenha o título e o estado do scan QT pelo desvio da `0x01E45A82` (`b_scanqt`, desde a
v37), mas o tom achado vinha de outra rotina de fábrica, que tinha ficado como era: `0x01E45BD2(tipo, tom, do_codigo)`.

**A rotina de fábrica.** Ela abre a janela `(0, 160, 95, 111)` cheia de preto (`0x01E45BF6`), monta o texto com o
`sprintf` de fábrica (`0x01E19DCC`) num buffer de 14 espaços na pilha e o escreve com o `escreve()` na fonte de 16, em
branco, em y 95 e x 32 (`0x01E45CAE`), e manda (`0x01E45CB2`). Era a linha do estado da tela de fábrica, onde o tom
tomava o lugar do `Scanning`. Na tela B o cartão do estado ocupa as linhas 100 a 119 (`TOPO_ESTADO_QT` + 4 a + 24), e
a janela dela só limpa até a 110: sobravam as linhas 111 a 119 do `SCANNING`. Os textos, de `0x01E5FB60`:

| `tipo`, `do_codigo` | o texto |
|---|---|
| 0 | `"   NONE "` (+763) |
| 1 | `"   %3d.%0.1d"` (+1308) com `tom / 10` e `tom % 10`: o CTCSS em décimos de Hz |
| 2 ou mais, 1 | `"   D"` (+321), os três octais do tom (`tom >> 6`, `(tom >> 3) & 7`, `tom & 7`) e `N` |
| 2 ou mais, outro | `"   %6X"` (+571): a palavra crua, em hexadecimal |

**Os chamadores.** São três, todos da busca de tom, dentro do laço do sinal (`0x01E4622A`), e nenhum lê o que ela
devolve:

- `0x01E47050`, com `(1, tom, 0)`: o CTCSS achado; depois vai ao `0x01E47E82`, que põe o estado (`[0x14680 + 592]`,
  o `0x148D0`) em 3;
- `0x01E479D8`, com `(0, 0, 0)`: o `NONE`, quando a medida fica abaixo do limite de `0x01E4703C`;
- `0x01E47E7E`, com `(2, tom, do_codigo)`: o DCS. Do `0x01E474D0` vem com `do_codigo` = 1 e o código que a
  `0x01E474A2` achou na tabela; do `0x01E474B8` (código fora da tabela) vem com 0 e a palavra crua (`[0x14680 + 596]`).
  Depois o estado vai a 3.

Depois da volta, o `0x01E47054` recarrega o r0, o `0x01E479DC` grava o r4 e o `0x01E47E82` põe 3 no r0. O corpo só
escreve na pilha e na memória de vídeo.

**A troca.** A rotina passa a ser trocada inteira por um `goto` na entrada, como as do rádio na v173 (`RADIO_B_FUNCOES`
no `montar.py`, conferida pelo `conferir.py` na 4h), e o corpo, de `0x01E45BD6` a `0x01E45CBA` (228 B, até a rotina
seguinte), vira o `.mortos39`, com a mesma prova de que nada desvia nem aponta para dentro dele. O `b_scanqt_tom` (no
`telas.c`, para a prévia poder chamá-lo) só desenha no modo 17: abre a faixa do estado (y 96 a 127) com o fundo,
desenha o cartão em âmbar, como o do UV-17L, com o texto do `tom_qt`, e manda. O `tom_qt` monta os mesmos textos da
fábrica, sem os espaços: `136.5`, `D023N`, a palavra crua em hexadecimal e `NONE`. A variante dele é `2 + tipo +
do_codigo`, exata para os três chamadores: 2 `NONE`, 3 CTCSS, 4 DCS cru e 5 DCS do código.

**Por que o tom não vai pela RAM.** O `item` da `struct telas` é de 8 bits, e o tom do CTCSS (até 2541) e a palavra
crua (23 bits) não cabem nele. O `0x148D4` guarda o tom nos três casos achados, mas nada na RAM diz se ele é CTCSS, DCS
do código ou palavra crua. Além disso, ler o `0x148D4` no código da tela juntaria a faixa dele à do estado (o `0x148D0`,
4 B antes) no `retrato.h`, o que mudaria o retrato e a versão dele, e o Tempra Link 1.4 deixaria de desenhar o
controle remoto. Por isso a faixa do estado é redesenhada direto, sem passar pela `struct telas`. O retrato fica igual
(versão 195), e o PC mostra o `STOP` com o estado em 3.

**O espaço e a pilha.** No `.mortos39` (222 de 228 B) ficam o `digitos`, o `tom_qt`, o `desenha_resumo` (que saiu do
`.livre`) e os dois textos fixos da tela (`SCAN QT` e `CTCSS / DCS`). O `.livre` ficou com 38.870 de 38.884 B, e o fim
da imagem com 3.256 de 3.260. O `pilha.py` não contava as rotinas trocadas inteiras do `RADIO_B_FUNCOES`, só as do
espectro, e media a de fábrica no lugar delas. Agora conta, e as três raízes continuam nos 740, 620 e 696 B da fábrica:

- as do rádio (desde a v173) chegam a 404 B, contra 200 a 320 B das de fábrica;
- a do tom chega a 140 B (com o texto num buffer de 16 B, como o da fábrica), contra 268 B da de fábrica.

**Os dois defeitos que a prévia pegou antes do rádio.** O laço do `digitos` com o contador sem sinal não parava: o
`--n` passava de 0 a 0xFFFFFFFF. E a primeira versão passava o tom pelo `item` da `struct telas`, de 8 bits, e o 136.5
saía 8.5 (1365 é 0x555). Por isso as cenas novas da prévia (`13b-scanqt-ctcss` e `13c-scanqt-dcs`) chamam o próprio
`b_scanqt_tom` por cima da tela do `SCANNING`, como o rádio faz, e o `tests/teste_scanqt.py` confere o `tom_qt` nos
quatro casos e nas pontas.

## 50. O uboot, o carregador e o espaço até a VM (diagnóstico de 01/12)

O dono pediu para descobrir o tamanho da flash do firmware e se dava para abrir espaço nela. Até aqui esta
documentação dizia que o uboot e o carregador da gravação eram cifrados com uma cifra desconhecida, e o bootloop da
v28 tinha causa não provada. Os dois se leem, e a causa saiu deles.

**O uboot.** O `uboot.boot` (`0xA0`, `0x1FE8` B) está no formato BANKCB que o
[kagaimiq](https://kagaimiq.github.io/jielie/datafmt/bankcb.html) documenta: um cabeçalho de 16 B (quantos bancos, o
tamanho, onde carrega, onde estão os dados, o CRC dos dados e o do cabeçalho) e o corpo, **cifrados à parte**, os dois
com o ENC de chave `0xFFFF`. É um banco só, de 8152 B, que roda em `0x4000`, código pi32v2 em claro (o bit `0x40` do
atributo, o da compressão LZ4, está em zero). A tentativa antiga aplicava a chave ao bloco inteiro, e por isso as
65.536 chaves falhavam. O uboot procura o `app_dir_head` na tabela do topo (`0x4D8A`; o `app_dir_head2`, de dupla
cópia, não existe aqui), confere o cabeçalho do primeiro arquivo do diretório e pula para o programa: não anda na
corrente de arquivos nem olha o tamanho da imagem.

**O carregador.** O `uart_update.bin` está dentro do `ota.bin` com um cabeçalho JLFS de 32 B e um corpo de 21.944 B que
roda em `0x9000`, cifrado com a cifra [CrcDecode](https://kagaimiq.github.io/jielie/misc/cipher.html) (o CRC16 de uma
tabela de 16 bytes, com a chave `0xFFFFFFFF`). Decifrado, é código pi32v2 com os nomes que ele procura (`flash.bin`,
`app_dir_head`, `cfg_tool.bin`, `VM`, `BTIF`, `UPDATE_JUMP`), e o Ghidra o decompila.

**Qual das 6 imagens ele grava.** A que casa com o cabeçalho da flash que já está no rádio (`0x0000B96C`): o byte
`0xD` do cabeçalho (`0x10` = apaga de 4 KB em 4 KB, `0x01` = de 256 B em 256 B) e o deslocamento da imagem, que o
`app_dir_head` guarda no campo do CRC (`0xFFFF` = 0, `0x00FF` = 4 KB, `0xFF00` = 64 KB; a conta é a de `0x0000B114`).
As 6 imagens são três desenhos (1 MB sem deslocamento, 1 MB com 4 KB, 2 MB com 64 KB) vezes os dois alinhamentos. O
tamanho da flash ele tira do identificador JEDEC (o byte de capacidade, `0x0000DB52`).

**O que ele regrava** (`0x0000C136`, que enfileira; `0x0000B5AA` apaga cada faixa da fila). A área do app é uma
**corrente**: cada arquivo tem um cabeçalho JLFS de 32 B, o próximo começa onde ele acaba (pelo campo do tamanho), e o
último tem os bytes 14 e 15 diferentes de zero. Na V0.12: `app_area_head` (o diretório e o `app.bin`) → `tone` →
`cfg_tool.bin` → `eq_cfg_hw.bin`, o último. O carregador lê, na mesma posição, o cabeçalho que está no rádio e o da
imagem nova, e:

- iguais, não faz nada;
- tamanho diferente: regrava da unidade de apagamento desse arquivo **até o fim da imagem nova**, e para;
- mesmo tamanho, e é diretório (`attr & 0xF == 3`: o `app_area_head` e o `tone`): compara as entradas de dentro e
  regrava os arquivos que mudaram, menos o `VM` e os de `attr & 0x11` (as áreas reservadas);
- mesmo tamanho, e é arquivo: com o CRC do cabeçalho diferente, regrava o arquivo inteiro;
- anda pelo tamanho do novo e para depois do antigo que tem a marca de fim.

Se alguma coisa mudou, regrava ainda a primeira unidade do diretório e **a última unidade da imagem nova**. O resto da
flash não é tocado. A fila tem 12 lugares (`0x00009308`, 0x200 B).

**A v28 e a v46.** O nosso código do fim (`0x01E96124`) só funciona porque mora no último setor da imagem, que se
regrava em toda versão que muda alguma coisa; o `carimbo_fim` (v47) garante que o `app.bin` muda junto. A v28 cresceu
as imagens 8 KB: aquele setor deixou de ser o último, nenhum arquivo o cobria, e o código novo nunca foi gravado. O
rádio rodou o que tinha ficado da v27 nos endereços novos. A v46, que mudava só o fim, não gravou nada pela mesma
regra. A PRCT é a proteção de escrita da área do código (seção 14) e não teve nada com isso.

**O programa anda a mesma corrente.** O sdfile (`0x01E1352E`, chamado pela busca por nome em `0x01E13658` e pela
contagem de arquivos) e a partida (`0x01E130E4`) andam pelo tamanho até a marca de fim. A busca separa os arquivos
pela extensão depois do ponto. Na partida, o programa lê ainda 16 bytes do fim da imagem: o fim da corrente, mais a
unidade, mais 31, arredondado para baixo, menos 16. Por isso a imagem tem de acabar logo depois da corrente, como a
ferramenta da JieLi faz.

**Onde a imagem pode ir.** As posições da tabela do diretório são absolutas (seção 14). A VM começa em `0xCF000` na
`flash.bin`, e não em `0xD2000`, como esta documentação dizia. Entre o fim da imagem (`0x9A000`) e ela cabem **53
setores, 212 KB**, o mesmo nas 6 variantes (a VM anda junto com o deslocamento).

**O diagnóstico.** O `BJ8300_DIAG_FLASH.anc`, com o código fora do repositório, é a V4.5T com:

- um arquivo novo na corrente, `TEMPRA`, entre o `cfg_tool.bin` e o `eq_cfg_hw.bin`, de `0x34EE0` B: os 53 setores
  inteiros, com as imagens terminando na VM;
- dentro dele, uma rotina e um padrão de teste: cada palavra é o próprio endereço `^ 0x5AA5C33C`;
- o código do fim levado para o novo último setor.

No SYSTEM > VERSION, a linha do Hardware (o `sprintf` de `0x01E3D050`) passa a mostrar `EXT <KB> <MB>`:

- os KB vêm da rotina que mora no arquivo novo, chamada só depois de a soma do código dela conferir: ela conta os KB
  certos do padrão;
- o tamanho da flash é o que o programa calcula na partida a partir do identificador JEDEC (`[0x14D2C]`, gravado em
  `0x01E6B47E`).

Antes de ir ao rádio, um simulador da regra do carregador acertou a atualização real V4.4T → V4.5T. Com ele, a flash
saiu igual à imagem do diagnóstico vindo da V4.5T, da V4.4T e da V0.12, nas três variantes de 4 KB. Se a regra tivesse
sido lida errado, o rádio ficaria com a corrente antiga e mostraria `EXT 0K`.

**No rádio (01/12): `EXT 211K 1MB`.** Os 212 KB foram gravados e lidos certos, o código rodou de lá, e a flash do
firmware é de **1 MB**.

## 51. O arquivo TEMPRA, o logo pelo cabo e o SYSTEM > MEMORY (v187, a V4.6T em teste)

O diagnóstico da seção 50 virou o jeito de montar o firmware. O código novo sai dos 141 B que sobravam e passa a
morar num arquivo da corrente, o `TEMPRA`, com espaço para crescer até 212 KB.

**O arquivo.** O `jlfw.insere_tempra` o põe entre o `cfg_tool.bin` e o `eq_cfg_hw.bin`:

- o cabeçalho JLFS fica em `0x01E95C05`, onde a corrente de fábrica tinha o `eq_cfg_hw.bin`;
- os dados começam logo depois, e o código em `0x01E95C28`, o primeiro múltiplo de 4;
- o nome não tem ponto, porque a busca do programa separa os arquivos pela extensão;
- o `eq_cfg_hw.bin` vai para depois dele com os mesmos bytes (cifrados no lugar novo), e continua o último.

O `TEMPRA` tem um número inteiro de setores de 4 KB, o menor em que o código cabe (`montar.monta_tempra`), até 53. As 6
imagens crescem esse tanto, e o fim de cada uma fica onde o programa o calcula da corrente (seção 50). O resto do
arquivo vai apagado.

**Por que o carregador o grava.** Vindo de qualquer versão sem ele, na posição em que o rádio tem o `eq_cfg_hw.bin` a
imagem nova tem o `TEMPRA`, de outro tamanho: o carregador regrava dali até o fim da imagem. Entre versões que têm o
`TEMPRA`, o código novo muda o CRC dele, e o carregador regrava o arquivo inteiro. Por isso o `carimbo_fim` (v47), que
levava o CRC do código do fim para dentro do `app.bin`, saiu, e o build liga uma vez só.

**O que mora nele:**

- o código que ficava no fim da imagem (`0x01E96124`, 3260 B) até a v186;
- o código do espectro, que da v33 à v186 morava nos dados do C0 e do C1. As vozes voltam a ser as de fábrica (num
  rádio que tinha o espectro ali, o carregador regrava o C0 e o C1);
- a tabela do menu principal, que sai do `.livre` com 128 vagas (eram 98, todas ocupadas);
- o SYSTEM > MEMORY.

**O que o build confere de novo:**

- **2f:** a corrente com o `TEMPRA`, o `eq_cfg_hw.bin` com os bytes de fábrica, os dados do `TEMPRA` como montados, o
  fim de cada imagem pela regra do programa e antes da VM, e o uboot e a tabela de partições como os de fábrica;
- **2g:** o diretório `tone` igual ao de fábrica nas 6 imagens;
- **2k:** a gravação simulada pelo `scripts/carregador.py` (a regra da seção 50, que acertou a atualização real V4.4T →
  V4.5T), vinda do firmware de fábrica e da release de `firmware/releases/`: a flash tem de ficar igual à imagem nova
  nas 6 imagens. É o que pega um `TEMPRA` com o mesmo CRC de cabeçalho do anterior, que o carregador pularia (o CRC é
  de 16 bits; o do `app.bin` tem o mesmo risco desde sempre).

A 2k aceita uma diferença só, nas imagens de 256 B. Quando um diretório muda, o carregador regrava a unidade do
cabeçalho dele (`0x0000C3B2`) e os dados dos arquivos que mudaram, mas não os cabeçalhos desses arquivos que caem fora
daquela unidade. Nas imagens de 256 B, os do C0 e do C1 ficam com o CRC velho. Isso não tem efeito, porque as vozes não
tocam e nada abre esses arquivos. Nas imagens de 4 KB, como a do rádio do dono, nada fica para trás.

**Sem crescimento, o `.anc` sai igual.** O `repack` remonta o UFW com as entradas uma atrás da outra, como a ferramenta
da JieLi as põe. As entradas que vão cifradas pela posição no arquivo se cifram de novo no lugar novo. O enchimento até
o alinhamento de 32 B vai como veio: não é zero nem segue uma regra conhecida, e nada o lê. Montado sem o `TEMPRA`, o
build dá o `.anc` da V4.5T byte a byte (`7daf19e5…`).

**O logo pelo cabo.** Até a v186 o `gancho_cabo` só gravava de `0xC1000` a `0xDAFFF`. Uma gravação no logo
(`0x10000`) era ignorada, e o rádio respondia o ACK do mesmo jeito. O Tempra Link conferia lendo de volta e avisava que
o firmware não grava o logo. Gravar o logo que já estava no rádio passava, porque a leitura de volta batia sem nada ter
sido gravado, e foi isso que confundiu um teste do dono (o PNG salvo do rádio passava, outra imagem não). Desde a v187
o cabo grava também os 11 setores do logo (`0x10000..0x1AFFF`), apagando cada setor no bloco que o abre, como nos
bancos. O Tempra Link continua conferindo lendo de volta.

**O SYSTEM > MEMORY.** É uma cópia do VERSION de fábrica (o item 52: flags `0x88`, só leitura, sem get nem set), com
três linhas. O motor chama o `memoria_exibe` uma vez por linha, com o número dela em `h[0x14BFC]` (a do VERSION lê dali,
`0x01E3D016`):

| Linha | O que mostra | De onde vem |
|---|---|---|
| `FLASH 1MB FREE …K` | o tamanho da flash do firmware e o espaço de código que sobra no `TEMPRA` | o tamanho que o firmware calcula do JEDEC na partida (`[0x14D2C]`); o que sobra, do fim do `.text` (`fim_tempra`, no `bancos.ld`) ao máximo dos 53 setores |
| `DATA 1MB FREE 312K` | o tamanho do chip de dados e o que o mapa da seção 3 deixa livre | o tamanho pelo espelho: num chip de 1 MB, `0x10F000` devolve o mesmo que `0xF000`, a calibração de fábrica, que nunca está apagada; o livre é o do mapa, e não uma leitura |
| `RAM 208K USED 125K` | a RAM do processador e o que o firmware usa | os 208 KB da família BR23 (kagaimiq) e os 125 KB da seção 1, fixos |

**Tempra Link 1.6.** O `.anc` da V4.6T é maior que os 4.063.840 B de antes, e o 1.5 o recusaria. O `ConfereAnc` passa
a aceitar o tamanho de fábrica ou maior, em passos de 6 × 4 KB (as 6 imagens crescem juntas), até 53 setores
(`TamanhoAncValido`). O resto da conferência (a camada KDH, os CRCs, as 6 imagens, a marca do BJ-8300 e a versão) fica
como era. A faixa vai até a V4.6T, e o driver do CHIRP também.

Testado no PC: o build e as conferências, a pilha nas três raízes, os testes do firmware, os do driver do CHIRP e os do
Tempra Link. No rádio, a v187 ainda não foi testada.

## 52. O áudio recebido não chega à entrada de linha (diagnóstico de 01/12)

O dono quis usar o rádio com fone ou caixa Bluetooth: ouvir, falar pelo microfone do fone e o PTT no botão. O firmware
de fábrica tem o Bluetooth clássico (SDP, L2CAP, RFCOMM), mas o único serviço publicado é um SPP (o registro SDP
`JL_SPP`, RFCOMM no canal 2, em `0xA155` do `app.bin`); não há A2DP, HFP, HSP nem AVRCP, nem os comandos AT do HFP. E,
antes da pilha, o áudio: o do TX passa pelo JieLi (o microfone no ADC dele, a NR, o DAC e a entrada de microfone do
BK4819, [seção 25](#25-a-pasta-audio-o-expander-e-a-noise-gate-e-o-que-é-a-nr-v79)); o do RX, pelo que se sabia, vai do
BK4819 direto ao amplificador ([seção 24](#o-limite-do-modem-na-recepção-v89-a-v99)). O EQ, o EXPANDER e a NOISE GATE
do RX são registradores do BK4819 (`0x54`/`0x55`/`0x75` e `0x28`), e não dizem que o áudio passa pelo JieLi. Faltava a
entrada de linha do ADC de áudio no PA0 e no PA1, o único par que a v89 achou como entrada analógica sem uso (o PB7 é a
luz, e o PB8 a PB10 são saídas em uso); a v96 só tinha lido o PA1, pelo ADC lento.

Um firmware de diagnóstico sobre a v187 (não lançado, e o código não ficou no repositório) trocou a tela MESSAGES pela
leitura do PA0 e do PA1 pelo ADC de áudio, pelo caminho do tocador de linha de fábrica (`0x01E4F5F4`, que a fábrica
nunca chama, porque o par de configuração fica em `0xFF`):

- o objeto no `malloc` com zeros (`0x01E1B43E`): a linha (16 B), a saída (16 B: a lista, o `priv` e o tratador) e o
  buffer de 1024 amostras;
- a abertura (`0x01E33EFC(linha, 12)`, o `audio_adc_linein_open` do SDK: o 12 é o PA0 e o PA1, e soma 2 aos canais
  abertos em `b[0x140B0]`), a taxa de 16 kHz (`0x01E34120`), o ganho de fábrica (`0x01E34126`), o buffer
  (`0x01E34146`: 1024 amostras divididas pelos canais, e meio buffer por bloco), o tratador na lista do ADC
  (`0x01E33D5C`) e o começo (`0x01E3416C`, que leva ao `0x01E33D84(linha, 0)`);
- a interrupção do ADC (`0x01E34180`) chama `tratador(priv, amostras, len)`, com `len` em bytes por canal e os canais
  intercalados; o tratador guardava o pico e a soma do módulo de cada um;
- na saída, como o tocador fecha (`0x01E36D24`): `0x01E33A94(0x140A0)`, que para o ADC e zera os canais, a saída fora
  da lista (`0x01E33ACA`) e o `free` (`0x01E1B43C`);
- a fábrica só abre o microfone na ida do PTT (`0x01E478F8`) e o fecha no fim do TX (`0x01E445AC`), então no RX o ADC
  está livre; com algum canal aberto, o diagnóstico não abria.

No rádio, o ADC andou (perto de 4000 amostras por canal a cada 1/4 s), e **o áudio recebido não apareceu em nenhum dos
dois pinos**. Com o SQL aberto, o chiado no alto-falante, a média ficou igual à do silêncio com o SQL fechado (3 no
PA0, 0 no PA1; o pico em 70 e em 5). O único pulo foi no PA1 (pico 3576, média 167) quando a portadora de outro rádio
abriu o squelch com o SQL fechado: é o amplificador ligando, que cai em segundos e não acontece quando ele já estava
ligado (a portadora com o SQL aberto não mudou nada), o mesmo pulo que a v96 tinha visto no PA1 pelo ADC lento. Ao
abrir a tela, os números começam altos e caem: o ADC se acomodando.

Com isso o áudio do RX não chega a nenhuma entrada do JieLi, e um fone ou uma caixa Bluetooth não tem o que tocar: só
com um fio na placa (o áudio do BK4819, por um capacitor, até o PA0, que fica livre). O microfone do fone e o botão
dele, sem o RX, ficaram de fora a pedido do dono.

## 53. O SSTV pelo receptor e os medidores do BK4819 (diagnósticos de 02/12)

O dono pediu o SSTV no rádio (01/12), com a imagem reduzida à tela pelo maior lado. A v188 ([abaixo](#o-sstv-que-ficou-só-pelo-microfone-v188-e-v189))
decodifica pelo microfone do JieLi, aberto na recepção pelas rotinas de baixo
nível da abertura de fábrica: `0x01E33C2A` abre, `0x01E33D22` o ganho, `0x01E33D3C` os 16 kHz, `0x01E33D44` o buffer,
`0x01E33D5C` a saída e `0x01E33EE6` começa; fecham `0x01E33B78` e `0x01E33ACA`. No rádio, com um celular tocando SSTV
perto do microfone, a imagem saiu. Recebendo pelo próprio rádio, não: quando a portadora abre o squelch, o microfone
morre. Quatro diagnósticos sobre a v188 (não lançados, e o código fora do repositório) procuraram outro caminho.

### O alto-falante cala o microfone

No `BJ8300_DIAG_SSTV_MIC.anc`, na tela do SSTV, a seta para cima liga e desliga o áudio do chip (`AUDIO_DO_CHIP`,
`0x01E39E22`, que grava o `0x47` e o `0x48` do BK4819), a seta para baixo o pino PR1 (`PEDE_AMPLI`, `0x01E39E2C`) e o
`*` o PR0 (`AMPLI`, `0x01E39CFC`); os dois pinos passam por `0x01E51BE0`, que muda um bit do `0x8099`/`0x809A` do P33.
O alto-falante só toca com o áudio do chip e o PR1 ligados (o PR0 não muda nada que se ouça), e nesse estado o
microfone morre. O `BJ8300_DIAG_SSTV_MIC2.anc` trocava o ganho do microfone de 3 (o do PTT de fábrica) até 14: com o
alto-falante tocando, o nível ficou em ~256 no ganho 3 e ~190 no 14 (o ganho não sobe o número, então não é sinal),
contra mais de 3000 com o microfone vivo, e nenhum ganho decodificou. É o que a v96 já tinha visto pelo ADC lento: o
PC6, o pino do microfone, cai a 0 com o amplificador ([seção 24](#o-limite-do-modem-na-recepção-v89-a-v99)).

No desassemblado, quem mexe no PC6 é a abertura do microfone (`0x01E33C2A`, `0x01E33D04`), os `gpio_*` do SDK com o
caso especial do PC6 (`0x01E00472` e `0x01E00554` levam a `0x01E33AF0`, o modo analógico do pino, em `b[0xD3FD]`), as
rotinas que põem os pinos em repouso para dormir (`0x01E3F02A`, `0x01E539EE`) e a que configura pinos por tabela
(`0x01E3EB6A`); nenhuma está no caminho do amplificador. O PR1 liga o amplificador e, pela placa, leva o microfone
junto: por software, o rádio não ouve o próprio alto-falante. O áudio do Si473x também não entra no JieLi: o tocador
de linha (`0x01E4F5F4`) não abre (o par de configuração fica em `0xFF`, [seção 52](#52-o-áudio-recebido-não-chega-à-entrada-de-linha-diagnóstico-de-0112)),
e o AMUX do PB7 e do PB8 (`0x01E571E4`) é o do rádio FM externo do SDK (a string `fm_inside`), que a fábrica não usa;
o PB7 é a luz.

### Os medidores do BK4819

Sem o áudio, sobram os registradores de medição. O `BJ8300_DIAG_NIVEIS.anc` lê sem parar nove deles (`0x6F`, `0x64`,
`0x65`, `0x63`, `0x67`, `0x66`, `0x6D`, `0x6E` e `0x68`): na tabela, a média, o mínimo e o máximo de cada um por
segundo; no gráfico, um só, como um osciloscópio, com 1, 4 ou 16 leituras por coluna. O `BJ8300_DIAG_NIVEIS2.anc`
acrescenta as escalas de 64 e 256 leituras por coluna (~5 s e ~20 s na tela). O laço só de leituras contou ~2000 por
segundo, 0,5 ms cada (a v95 tinha medido 1,36 ms, em outro laço). Com chiado e com voz, o `0x6F`, o `0x6E`, o `0x66`, o
`0x65` e o `0x63` acompanham o som.

Os testes usaram três áudios, tocados por um celular no microfone de outro rádio transmitindo no canal (fase contínua,
−6 dBFS, gerados por um script que ficou fora do repositório):

- **degraus:** 3 × [silêncio, 1100, 1300, 1500, 1700, 1900, 2100 e 2300 Hz, 1,5 s cada];
- **rápido:** 2 × [400 Hz por 4 s, depois 1200 e 2300 Hz trocando a cada 20 ms por 8 s];
- **rampa:** 20 s de triângulo, de 1100 a 2300 Hz em 200 ms e de volta em 200 ms.

| Teste | O que se viu |
|---|---|
| degraus, x256 | no `0x6E`, uma escada reta, um degrau por tom; o `0x6F` sobe com o tom (de ~38 a ~65 entre 1100 e 2300 Hz, a pré-ênfase do transmissor), mas é nível e depende do volume; o `0x66` quase não muda, só cai no silêncio |
| rápido, x1 | no 400 Hz, o `0x6E` parado em 4028 e 4029; no trinado, uma onda quadrada de ~40 leituras por degrau, entre 13809 e 23025 |
| rampa, x1 | degraus planos de ~40 leituras (~20 ms), e não uma reta |
| rampa, x4 | o triângulo em escadinha, com degraus de ~20 ms |

### O `0x6E`: a frequência do áudio, em janelas de 20 ms

Nenhum documento da Beken traz o `0x6E`, nem o `0x61`, o `0x62`, o `0x66` e o `0x6D`: as duas listas de registradores,
o manual técnico e as duas notas de aplicação ([referências](referencias/README.md)) pulam do `0x6A` para o `0x6F`, e a
tabela de valores padrão da `BK4819_Registers_V1.1` os dá como `-`. O formato veio do código do fagci, de um firmware
para o UV-K1, cujo chip é o BK4829 ([`fagci/k1-scaner`](https://github.com/fagci/k1-scaner/blob/836303a84f5871b9c84d67637d103545e99a1be8/src/driver/bk4829.c#L1277-L1336);
o trecho está nas referências): os bits 15:9 são o **Nout**, os ciclos inteiros do áudio contados, e os 8:0 o
**Rout**, a duração deles em tiques de 25.390,625 Hz (26 MHz ÷ 1024). A frequência é **Nout × 25390,625 ÷ Rout**, e as
medidas do BJ batem com ela:

| Valor lido | Nout | Rout | Frequência | Janela | O que tocava |
|---|---|---|---|---|---|
| 4028 | 7 | 444 | 400,3 Hz | 17,5 ms | 400 Hz |
| 4029 | 7 | 445 | 399,4 Hz | 17,5 ms | 400 Hz |
| 13809 | 26 | 497 | 1328 Hz | 19,6 ms | o trinado, no 1200 Hz |
| 23025 | 44 | 497 | 2248 Hz | 19,6 ms | o trinado, no 2300 Hz |
| 11753 | 22 | 489 | 1142 Hz | 19,3 ms | a rampa, no x1 |
| 15853 | 30 | 493 | 1545 Hz | 19,4 ms | a rampa, no x1 |

O trinado sai no meio-termo (1328 e 2248 Hz em vez de 1200 e 2300) porque a janela junta um pedaço de cada tom. A
janela é a largura do campo: o chip conta ciclos inteiros até o Rout, de 9 bits, chegar perto de 511 tiques (20,1 ms),
e só então entrega o valor; nas leituras ele ficou entre 444 e 498. Os ~20 ms vêm do silício, e nenhum documento
mostra ajuste para eles. O datasheet (p. 7) dá 30 ms de resposta ao SELCALL, com tons de 400 a 3000 Hz, e 20 ms ao
DTMF; a dedução, sem documento que a confirme, é que o `0x6E` é a medida do detector de tom do SELCALL e do tom único.
Lido como um número só, o valor parece "Hz × 10,3", a escala do `0x71`/`0x72`, mas é coincidência do empacotamento; e
as médias de várias leituras (x16, x256) misturam os dois campos, então nelas vale a forma do gráfico, não o número.

### Por que o SSTV não sai pelo `0x6E`

Com uma medida a cada ~20 ms, são ~7 pontos por linha de cor no Martin 1 (146 ms), ~11 no PD290 e ~17 no Scottie DX,
o mais lento, contra os 160 da tela. Ler mais depressa não ajuda: o laço já lê 40 vezes por medida, e o valor só muda
quando o chip fecha a janela. Uma imagem de 1 bit pelo modem FSK (como o [APRS RX](#aprs-a-recepção)), com a média do
`0x6E` por cima, foi descartada pelo dono, porque sairia grosseira. O SSTV pelo próprio rádio só sai com um fio na
placa: o áudio do BK4819, por um capacitor, até o PA0 ([seção 52](#52-o-áudio-recebido-não-chega-à-entrada-de-linha-diagnóstico-de-0112)),
de onde a decodificação da v188 leria a 16 kHz. É o caminho dos únicos rádios da família que achamos recebendo SSTV: o
app de SSTV do firmware do armel para o UV-K1 e o UV-K5 V3 (BK4829) lê o áudio de RX no PA4, um pino do ADC do
processador que a placa desses rádios liga ao áudio, a 9,6 kHz, o mesmo do APRS RX deles, e desenha em cinza numa tela
de 1 bit; o README e o código dele estão nas [referências](referencias/README.md).

### Os outros medidores sem manual

Do mesmo trecho do fagci, que é do BK4829. Três diagnósticos sobre a v189 conferiram cada um no BK4819 do BJ (02/12),
e três leituras do fagci não valem aqui: a escala do AFC, a ordem dos bytes do `0x66` e os dois medidores que no BK4819
dão sempre 0.

- O `BJ8300_DIAG_SINAL.anc` mostra cada registrador em número (a média, o mínimo e o máximo de 0,5 s), com o chiado,
  com uma portadora no canal e com ela a 2,5 kHz e a 12,5 kHz de cada lado.
- O `BJ8300_DIAG_VARREDURA.anc` desloca o próprio BJ de −30 a +30 kHz, de 1 kHz em 1 kHz, em volta de uma portadora
  fixa, e desenha o `0x6D`, os dois bytes do `0x66` e o RSSI. A sintonia é a do espectro de fábrica (`0x01E4AF1E`):
  grava o `0x38` e o `0x39` direto e desliga e religa o `0x30`. O `*` liga e desliga o AFC interno (o bit 4 do `0x73`).
  A primeira versão só desenhava no fim da passada, 12 s depois, e parecia travada; a `BJ8300_DIAG_VARREDURA2.anc`
  desenha a cada 6 pontos.
- O `BJ8300_DIAG_AFC.anc` para 4 s em cada um de nove deslocamentos, de −5 a +5 kHz, e anota o `0x6D` do fim, o tempo
  até ele chegar a 10% do final e o RSSI.

| Registrador | Bits | O que é, segundo o fagci | No BK4819 do BJ |
|---|---|---|---|
| `0x61` | 7:0 | a relação sinal/ruído | confere: ~59 no chiado, 170 com uma portadora forte (o teto) |
| `0x62` | 7:0 | o RSSI de pico do LNA | sempre 0: não existe no BK4819 |
| `0x62` | 15:8 | o RSSI depois do ADC de RX, em dB | segue o sinal (37 no chiado, 85 com a portadora forte); a escala não foi conferida |
| `0x63` | 7:0 | os glitches contados em 10 ms (a Beken só diz "Glitch indicator") | 49 no chiado, 0 com a portadora |
| `0x66` | 15:8 e 7:0 | a potência relativa do canal de cima e a do canal de baixo | **trocados**: o byte alto é o canal de **baixo**, e o baixo o de cima; a resposta é larga (arcos de ~15 kHz), então ele indica vizinho, mas não mede um canal exato |
| `0x6D` | 15:0, com sinal | o AFC, o desvio da portadora: × 5/6 dá Hz | **~6,15 Hz por unidade** (162 por kHz), positivo com o transmissor **acima** do BJ; é a correção do AFC interno, então só vale com ele ligado (o bit 4 do `0x73` em 0; o de fábrica é `0x4682`, ligado); reto até ±5 kHz e diferente de 0 até ~±12,5 kHz; leva ~3,4 s para chegar a 10% do final |
| `0x6E` | 15:9 e 8:0 | o Nout e o Rout | confere (acima) |
| `0x7E` | 11:6 | a potência do sinal (a Beken só documenta os outros bits do `0x7E`) | sempre 0: não existe no BK4819 |

No `BJ8300_DIAG_AFC`, o BJ deslocado de −2,5, −1, −0,5, 0, +0,5, +1, +2,5 e +5 kHz deu 395, 151, 69, −9, −92, −173,
−419 e −827 (o de −5 kHz saiu com a portadora parando): o transmissor de teste estava ~55 Hz abaixo. Com o RSSI (`0x67`,
dBm = valor/2 − 160, do manual) e o `0x6F` (o nível do áudio em dB, também do manual), esses medidores viraram a tela
SIGNAL INFO e o TRACK da v190 ([seção 54](#54-os-medidores-a-pasta-sql-e-os-tempos-da-busca-v190)).

### O SSTV que ficou: só pelo microfone (v188 e v189)

O dono decidiu manter o SSTV só pelo microfone (02/12), com o som de fora: um celular ou outro rádio tocando perto. A
pasta SSTV tem um item, RECEIVE, que abre a tela direto (`MARCA_DIRETO`). O código está em `firmware/src/sstv.c`, no
TEMPRA.

- **O microfone (v188):** a tela o abre pelas rotinas acima, com o ganho 3 do PTT, a 16 kHz, sem o DAC e sem a NR.
  - A interrupção do áudio só copia cada bloco de 256 amostras para um anel de 128 ms, e a DSP roda no laço da tela:
    na interrupção, ela pedia 264 B de pilha, contra os 84 da de fábrica.
  - O estado inteiro mora num bloco de 12.420 B do malloc de fábrica, devolvido na saída. Se o malloc falha, a tela
    diz `NO MEMORY`.
- **O caminho de cada amostra:**
  - o corte da corrente contínua;
  - a mistura com 2 kHz (8 fases exatas) e um FIR de 31 coeficientes (1100 Hz), que decima a 8 kHz;
  - a frequência, pelo ângulo entre duas amostras complexas seguidas.
- **O que sai da frequência:**
  - **O VIS**, lido na média de cada milissegundo, com o fim acertado pela borda 1900→1200 Hz do bit de partida.
  - **O sincronismo de cada linha**, pela subida do pulso (a descida depende da cor de antes). Ele acerta um laço de
    fase e de período: os 4 primeiros pulsos travam, e depois cada um corrige uma fração do erro (1/2 e 1/32). O relógio do ADC e o do
    transmissor nunca batem, e sem o laço a imagem entorta.
  - **Os pixels**, que andam 64 ms atrás, com 0,5 ms de margem nas pontas de cada canal.
- **Os modos:** Martin 1 e 2, Scottie 1, 2 e DX, Robot 36 e PD90, 120, 160, 180, 240 e 290, com os tempos do Barber e as
  cores do slowrx (YCbCr de faixa cheia). A imagem vai à tela pelo maior lado, centrada na vertical:
  - 320x256 vira 160x128;
  - 320x240 vira 160x120;
  - 640x496 vira 160x124.

  Cada pixel da tela é a média dos de origem que caem nele.
- **A tela (v189):** sem o canal e a frequência, porque o rádio não ouve o que recebe.
  - Mostra o MODE e o LAST MODE, o tom em letra dupla e `PLAY SSTV NEAR THE MIC`.
  - O rodapé é o das telas MESSAGES: a barra do nível do microfone, `OK CLEAR`, `# HELP` e `EXIT BACK`.
  - O `#` abre a ajuda, que explica o limite da placa. O `#`, o OK e o EXIT a fecham, e uma imagem que começa também.
  - O alto-falante fica mudo a tela inteira: uma portadora no meio não corta nada.
  - Na saída, com o SQL em OFF o alto-falante reabre, e o rádio sintoniza de novo (`ESTADO_RX = 0`), como a caixa da
    MESSAGES.
- **O teste do PC:** o `tests/teste_sstv.py` compila o `sstv.c` com o `tests/teste_sstv.c` e passa nele o áudio do
  pysstv, um codificador independente, de cada modo.
  - Os estragos: limpo, com chiado, saturado, com o relógio 0,3% fora e com tudo junto e um alto-falante pequeno.
  - Os 65 casos chegam ao fim no modo certo. O erro médio por canal de cor vai de 1 a 9 (em 255) nos limpos e chega a
    25 com tudo junto.
  - O Scottie 1 do pysstv não manda o pulso de 9 ms antes da primeira linha; o caso `S1pulso` o acrescenta.

No rádio, a v188 decodificou a imagem de um celular tocando perto do microfone (02/12). A tela da v189 não foi testada
no rádio.

### Os diagnósticos

Os quatro primeiros sobre a v188 e os outros sobre a v189, todos não lançados, fora de `firmware/releases/` e com o
código fora do repositório:

| Arquivo | sha256 |
|---|---|
| `BJ8300_DIAG_SSTV_MIC.anc` | `8ce52916ebc66aa9bb8afaf4615db4235fd63b756d8964ff477ef76f7881c0e3` |
| `BJ8300_DIAG_SSTV_MIC2.anc` | `d6f61ff84022e6c6d444cd8e0a24a93aaac954a63fdd4aaf7d6bb277c95ab58f` |
| `BJ8300_DIAG_NIVEIS.anc` | `e30a5e0ccc86ccd66d888ea518fb67877ecba9531fedd7f99afd4f35642eb315` |
| `BJ8300_DIAG_NIVEIS2.anc` | `c29d95ebc103a1c053eb4bfb3213529a108d27e920dc9eac2614a5c65965bfa5` |
| `BJ8300_DIAG_SINAL.anc` | `bc65b9dc224e189fc11ac0f3be972c1b08874737b27fde86a55ea2e2c590b6f3` |
| `BJ8300_DIAG_VARREDURA.anc` | `426f73e30df139bffe833a0dcfad04ae2783ef919c184b2b7c9df49d4838ad3a` |
| `BJ8300_DIAG_VARREDURA2.anc` | `3da7576347982dc2c60ee3429af8aa86a1f913e0d2d08f98b98746c102503567` |
| `BJ8300_DIAG_AFC.anc` | `bd4077ea43b08719b813c66da3d0fb0d286dba1985725e9081e97115d6d9513c` |

## 54. Os medidores, a pasta SQL e os tempos da busca (v190)

O dono pediu tudo numa versão só (02/12), para gravar uma vez e testar junto. Com o que a [seção 53](#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212)
achou nos medidores do BK4819, ele pediu uma tela de sinal, a correção automática de um transmissor fora de frequência
(o Doppler de satélite incluído), o indicador dos canais vizinhos, uma cascata, um squelch que só abre com voz e uma
pasta só para o squelch. Da pesquisa de funções de outros rádios, pediu os tempos da busca. A v190 traz isso. Os alertas
de TX, o canal prioritário e o Morse com filtro pelo tom ficaram para depois ([abaixo](#o-que-ficou-para-depois)).

### A RAM e o registro dos ajustes novos

O bloco de ajustes que o cabo enxerga (`0x14B6C..0x14B8B` e `0x14BCC..0x14BEB`) e o resto dos 39 B gravados, até
`0x14BF3`, não têm mais byte livre. Os ajustes novos moram num registro do chip de dados em `0xDC000`, livre no mapa do
chip ([seção 3](#3-mapa-do-chip-de-dados-1-mb)). O registro tem a marca `XTR1` e a soma de `le_registro`/`grava_registro`, como o do Morse (`0xD4000`) e o do APRS
(`0xD5000`). Zerado, cada campo vale o de fábrica.

| Byte | Item | Valores |
|---|---|---|
| 0–3 | a marca | `XTR1` |
| 4 | SQL > MODE | 0 NORMAL, 1 SNR, 2 VOICE |
| 5 | SQL > SNR LEVEL | 1 a 9 (fora disso, 5) |
| 6 | SQL > VOICE LEVEL | 1 a 9 (fora disso, 5) |
| 7 | SQL > HANG TIME | 0 OFF, 1 = 0,5 s, 2 = 1 s, 3 = 2 s, 4 = 3 s |
| 8 | SCAN > RESUME TIME | 1 a 7 = 1, 2, 3, 5, 8, 10 e 15 s; 0, ou fora disso, = 5 s, o de fábrica |
| 9 | SCAN > SCAN LAMP e STOP BEEP | o bit 1 e o bit 2 |
| 10–29 | reservados (os quatro primeiros para o TX e o canal prioritário) | 0 |
| 30–31 | a soma | |

O squelch consulta o modo a cada 10 ms, e ali não dá para ler o chip de dados. Por isso a cópia vai para a RAM, em
`0xD4A8..0xD4BF`: 24 B que nada do firmware de fábrica usa.

- **Onde fica:** a partida copia 54.440 B da flash para a RAM (`0x01E0016E`), até `0xD4A8`. A pilha principal começa
  com a guarda `0x5A5A5A5A` em `0xD4C0` (`0x01E53B82`), e o limite de pilha do processador vai de `0xD4D0` a `0xDCD0`
  (`0x01E37614(1, 0xD4D0, 0xDCD0)` em `0x01E5402C`). Nenhuma instrução referencia a faixa entre os dois: só o 54.440
  aparece, como tamanho da cópia.
- **O resto da RAM está todo repartido:**
  - o bss em `0xDD20..0x1EE74`, e os dados até `0x1F2E8`;
  - o malloc em `0x1F2E8..0x2BF00` e `0x2D200..0x2FF80`, em páginas de 128 B (`0x01E53A24`);
  - os 4.608 B do Bluetooth em `0x2C000..0x2D200`.
- **Validação:** na partida a faixa tem lixo. O primeiro byte (`0x5E`) diz se a cópia vale; sem ele, o rádio age como
  o de fábrica.
- **Quem carrega a cópia:**
  - a partida (`gancho_partida`);
  - o cabo, que aceita gravar o setor `0xDC000` (`gancho_cabo`) e recarrega a cópia depois;
  - o set de cada item, que grava o registro e recarrega a cópia.
- **O SYSTEM > MEMORY** passa a mostrar 308 KB livres no chip de dados (`DADOS_LIVRES_K`), e não os 312 da v187.

### TOOLS > SIGNAL INFO

O item abre a tela direto (`MARCA_DIRETO`). Ela lê uma rodada de registradores a cada 25 ms, tira a média de
cada janela de 250 ms e a desenha. Leituras mais juntas ocupariam o barramento sem parar, e isso vazava para o áudio
demodulado ([o apito da v122](#o-apito-e-o-estalo-do-laço-v116-a-v124)): 25 ms é o ritmo que o APRS RX usa
desde então.

| Linha | De onde vem |
|---|---|
| RSSI | o `0x67`, em dBm, e o S ao lado (S9 = −93 dBm, 6 dB por S; acima, S9+dB) |
| SNR | o `0x61`, em barra e em % ((valor − 24) × 100 / 146: 24 é o piso, 170 o teto) |
| OFFSET | o `0x6D` × 6,15 Hz: o quanto o transmissor está fora. Verde abaixo de 500 Hz, âmbar até 2 kHz, vermelho acima. `AFC OFF` com o AFC interno desligado (o bit 4 do `0x73`), e um traço com o squelch fechado |
| TONE | o `0x6E` em Hz (Nout × 25.390,625 / Rout), só com o squelch aberto: no chiado ele dá ~1100 Hz |
| AUDIO | o `0x6F`, o nível do áudio |
| NEAR | o `0x66`: DN é o byte alto (o canal de baixo), UP o baixo (o de cima), em âmbar a partir de 55 |
| NOISE e GLITCH | o `0x65` e o `0x63` |

- **O alto-falante:** segue o squelch de RSSI e ruído do chip (o bit 1 do `REG_0C`). O CTCSS/DCS do canal não entra.
- **As teclas:** o OK congela (`HOLD`) e o EXIT sai. Na saída, o rádio sintoniza de novo (`ESTADO_RX = 0`), como a
  caixa da MESSAGES.
- **O TRACK (`*`), só com o AFC interno ligado:** corrige um transmissor fora de frequência ou o Doppler de um
  satélite.
  - A cada 2 s, com o squelch aberto, a sintonia anda metade do que o AFC interno ainda corrige (a correção acumulada
    soma o desvio / 20, em passos de 10 Hz).
  - Anda de meio em meio passo porque o AFC leva ~3,4 s para assentar, e assim não oscila. O limite é ±15 kHz.
  - A sintonia vai direto no `0x38`/`0x39`, a partir da frequência que o chip tinha na entrada (que já traz a correção
    do cristal), desligando e religando o `0x30`, como o espectro de fábrica (`0x01E4AF1E`). A geral, `0x01E440CE`,
    passaria pela correção do cristal de novo.
  - O OFFSET passa a mostrar o total: o que a sintonia andou mais o que o AFC ainda corrige.
  - O canal gravado não muda e o TX fica na frequência nominal. O `*` de novo volta à frequência da entrada.
- **O AFC a zero (v196):** o AFC do chip só volta a zero quando o receptor sintoniza de novo (o `0x30` desligado e
  religado). A tela não sintonizava sem o TRACK, e o AFC ia somando: o dono a deixou numa repetidora e o OFFSET subiu
  sem parar (+8954 Hz na foto, com −70 dBm e a SNR em só 44%); ligando o TRACK, que sintoniza, ele baixou e assentou.
  Agora a tela sintoniza na entrada, a cada 5 s sem sinal (com o squelch fechado o alto-falante está mudo e não estala;
  com o TRACK, é a volta à frequência da entrada, que já existia) e na hora em que o AFC passa de 12,5 kHz, além do
  que ele alcança (aí no ponto em que o TRACK está). Com o SQL em OFF o squelch nunca fecha, e só a última vale.

### TOOLS > WATERFALL

Uma varredura própria em volta da frequência em que o chip está (a do `0x38`/`0x39` na entrada), em 80 pontos.

- **O passo:** a seta para cima troca entre 6,25, 12,5, 25, 50 e 100 kHz, e a tela entra em 12,5. Trocar o passo
  apaga o histórico.
- **Cada ponto:** sintonizado direto, como no TRACK, com 6 ms de espera e uma leitura do RSSI. Uma passada leva ~0,7 s:
  uma transmissão mais curta que isso pode aparecer como um ponto, ou passar.
- **A tela:** cada passada vira uma linha. As 64 últimas ficam num bloco de 5,2 KB do malloc de fábrica enquanto a tela
  está aberta, a mais nova em cima, com a cor pela força: oito tons, do azul do ruído (abaixo de 40, o RSSI / 2) ao
  vermelho (100 ou mais). Em cima delas, 30 px com o espectro da passada atual.
- **O som e as teclas:** o alto-falante fica mudo, porque a sintonia anda o tempo todo. O OK congela, o EXIT sai e o
  rádio sintoniza de novo.

### A pasta SQL

O mapa do squelch de fábrica no laço do sinal (a tabela dos estados é o `tbh` em `0x01E467A6`):

- **`0x01E44818` responde "abriu?":**
  - 1 com o SQL em OFF;
  - 0 com `b[0x15372] == 1`;
  - senão, o bit 1 do `REG_0C`, o squelch de RSSI e ruído do chip.
- **Quem chama o `0x01E44818`:** a vigia (o estado 3, em `0x01E47C98`, que pede 5 confirmações seguidas antes de ir ao
  estado 4), a busca (`0x01E46A7A..0x01E46FEC`) e `0x01E4532C`.
- **`0x01E4487E` responde "fechou?":** 0 com o SQL em OFF, senão o bit 1 invertido. Chamam a recepção, nos estados 4
  (`0x01E47502`) e 6 (`0x01E47516`).

A v190 troca as três chamadas da recepção (`CHAMADAS_LIVRE`): `sql_abre` no lugar da da vigia, `sql_fecha` no lugar das
duas da recepção. A busca segue com a de fábrica. Com o SQL em OFF (o NORMAL LEVEL em 0), tudo fica como a fábrica:
aberto sempre. O CTCSS/DCS do canal continua sendo conferido pela fábrica depois da abertura.

| Item | O que faz |
|---|---|
| MODE | **NORMAL**, o squelch de fábrica. **SNR** abre com o `0x61` em 62 + 10 × o SNR LEVEL ou mais (72 no 1, 152 no 9; o chiado dá ~59, uma portadora forte 170) e fecha quando ele cai 8 abaixo disso, para não picotar no limiar. **VOICE** abre só com fala (abaixo) |
| NORMAL LEVEL | o SQUELCH de fábrica, com o nome novo (o `RENOMES` do montador), de 0 (OFF) a 9 |
| SNR LEVEL e VOICE LEVEL | de 1 (abre fácil) a 9 (exigente); 5 de padrão |
| HANG TIME | quanto o áudio fica aberto depois que o sinal some: OFF, 0,5, 1, 2 ou 3 s. Vale nos três modos |
| TAIL CUT | o de fábrica, que veio da pasta AUDIO |

O VOICE é desenho nosso: o "smart squelch" do vuurwerk exige licença comercial para ser portado. Ele conta pontos a cada
leitura:

- **soma 3** quando o tom do áudio (o `0x6E`, em passos de 16 Hz) muda mais de um passo, com o nível (`0x6F`) em 40 ou
  mais e o tom entre 150 e 2600 Hz: a fala muda de tom o tempo todo;
- **tira 1** com o tom parado (um apito, dados);
- **tira 2** com o áudio baixo ou o tom fora da faixa (portadora muda, chiado);
- **o teto é 60.**

Abre com a SNR acima do limiar do nível 1 (72) e os pontos em 2 + 3 × o VOICE LEVEL ou mais (5 a 29). Fecha quando a SNR
cai abaixo de 72, ou quando não há fala e os pontos zeram. Na recepção, os modos SNR e VOICE leem o chip a cada terceira
chamada (30 ms) e repetem a resposta entre elas, pelo mesmo motivo do apito da v122. Os limiares são de partida: o
teste no rádio é que vai acertá-los.

### Os tempos da busca

- **RESUME TIME:** a busca arma os 5 s de fábrica num contador de 100 ms (`h[0x14618]`, descontado pelo tique em
  `0x01E417B4`). Ela faz isso com `r0 = 50; h[r4+0] = r0` (os bytes `4832c860`) em quatro lugares: `0x01E46EB2` e
  `0x01E46ECC`, num modo da busca, e `0x01E46F4E` e `0x01E46F68`, no outro. Os quatro viram uma chamada a
  `retomada_tempo` (`CHAMADAS_NO_LUGAR`), que põe o tempo escolhido: 1, 2, 3, 5, 8, 10 ou 15 s.
- **SCAN LAMP e STOP BEEP:** onde a busca para num sinal, a fábrica faz `r0 = 1270` (os bytes `40e0f604`, em
  `0x01E47748` e `0x01E47768`). A troca é por `busca_parou`, que devolve o mesmo 1270 e, conforme os bits:
  - acende a luz pelo ABR (`0x01E3951C`);
  - pede o bipe 6 (`0x01E38B4C`).
- **O bipe de fábrica, `0x01E38B4C`:**
  - só toca com o KEY BEEP (`b[0x14B72]`) ligado, então `busca_parou` o liga durante a chamada e o devolve depois;
  - recusa tocar durante a TX (`b[0x1533C] == 1`) e com `b[0x14950]` diferente de 0;
  - só põe o tom na fila (`b[0x14924..]`, que o laço espera esvaziar antes de seguir).

  O tocador não foi mapeado. Se ele conferir o KEY BEEP de novo, o STOP BEEP não toca com o KEY BEEP desligado.
- **A volta à origem no EXIT** (o "scan return" de outros rádios) ficou de fora: não há RAM para guardar a origem.

### O CHIRP e o Tempra Link

- **O driver do CHIRP** lê o setor `0xDC000` com os outros e o grava, como o Morse e o APRS, só quando ele muda.
  - Na imagem, o bloco vem depois do APRS, e a imagem cresce 64 B. Uma imagem de antes ganha o bloco apagado.
  - Os itens ficam no grupo **SQL and scan**: o modo, os dois níveis, o hang time, o resume time, a luz e o bipe da
    busca. O NORMAL LEVEL e o TAIL CUT seguem no Basic, como o squelch e o STE de fábrica.
  - Num firmware de antes da v190, o rádio responde o ACK sem gravar, e a leitura de volta dá o erro pedindo a v190.
- **O Tempra Link** (Windows e Android) lê e grava a área `$DC000` (`AREA_EXTRA`). O menu dele vem do `gera_menu.py`,
  com a pasta SQL e os itens novos da SCAN.
  - O gerador agora refaz a soma dos registros antes de provar se um ajuste grava o byte inteiro. Sem isso, o driver lia
    o registro como apagado, e os dois bits da busca, que dividem o byte 9, viravam o byte inteiro: um apagaria o outro.
  - Um backup de antes da v190 abre com a área apagada.
  - Um rádio de antes da v190 dá o erro próprio.

### O que ficou para depois

- **Os alertas de TX** (o aviso antes do TOT, o alerta de fim de TX, os cronômetros, a bateria em %, o lead-in do
  CTCSS) dependem do que o rádio faz hoje:
  - O bipe de fábrica não toca durante a TX (acima), então um aviso sonoro do TOT não tem caminho pronto.
  - O passo 2 da TX (`0x01E46D3E`) arma o TOT em `b[0x1534B]`/`b[0x1534C]` (em 100 ms; o TX TIMEOUT × 300, ou 600 no
    índice 6, em `0x01E46CDC`; × 150 desde a v213). Nos últimos 10 s (a conta em 99 ou menos: o 99 é imediato em `0x01E46D5E`), a cada
    0,5 s, ele chama `0x01E4132A(2)`, que alterna o bit `0x40` do `0x33` do BK4819 (o GPIO do chip, `0x01E40CAC`).
    Hipótese: é o LED piscando como pré-aviso de fábrica. Falta ver no rádio.
  - Os cronômetros e a % mexem na tela B, no `.livre`, que tem pouco espaço.
- **O canal prioritário** (item 10 da pesquisa) pede mapear a busca e a vigia, e RAM, que acabou: sobra 1 B na faixa
  `0xD4A8`. A saída seria um bloco do malloc pedido na partida, com o endereço / 4 num campo de 16 bits.
- **O Morse com filtro pelo tom** (o `0x6E`) mexeria no RX do Morse, aprovado no ar.
- **Um ROGER de até 3 s em MP3** está em análise. O decodificador de MP3 de fábrica virou o `.livre`, então o caminho
  provável é o Tempra Link converter o som e o rádio tocá-lo pelo DAC, como o AFSK do APRS.

### O build e o que foi testado

O código novo passa a 17.677 B no TEMPRA, em 5 setores (as 6 imagens crescem `0x5000` B). O `.livre` tem 1.447 B
livres, e a tabela do menu, 112 de 128 vagas (20 pastas). `BJ8300_BANK.anc` (fora de `firmware/releases/`) tem
4.186.720 B, sha256 `149f332672c39787612fa85f3546d45c424e89cd61f0a50ac204d30e80ed05cc`.

**Testado no PC:**
- o build ("tudo certo", e a pilha igual à de fábrica nas três raízes; o pior set de menu com 728 de 740 B);
- a prévia das telas novas;
- os testes do driver do CHIRP (`teste_clonagem` com o 8f a 8h novos, e `teste_chirp_real`);
- os do Tempra Link (o rádio simulado que grava o setor, um firmware de antes, o backup de antes e a conferência pelo
  driver), com o layout nas cinco escalas;
- o APK do Android, compilado e não instalado.

**No rádio, nada da v190 foi testado.**

## 55. O setor sujo dos ajustes, o squelch recalibrado e o TRACK pela SNR (v191)

O primeiro teste da v190 no rádio do dono (02/12) achou três coisas, e a v191 corrige as três. O Tempra Link ganhou, no
mesmo dia, o controle das pastas que ele enche sozinho.

### Os itens novos que não gravavam pelo menu

- **O sintoma:** os itens da SQL e da SCAN abriam, deixavam escolher e voltavam ao valor de antes; os de fábrica
  gravavam. Depois que o Tempra Link gravou o MODE, todos passaram a gravar também pelo menu.
- **A causa:** `grava_registro` só grava num setor apagado ou com a nossa marca (`setor_livre`, a trava de 24/10 que
  protege o logo). O `0xDC000` do rádio do dono não estava apagado. O cabo apaga o setor antes de escrever, e por isso
  o Tempra Link passava, e deixava o setor com a marca.
- **O que havia lá:** o backup automático do Tempra Link, feito na leitura de antes da gravação, trouxe os 64 B. São 32
  pares de bytes: um vai de 0 a 127, e o outro sobe de 6 em 6 (`0xC6`, `0xCC`, `0xD2`… até `0x80`). É o formato de uma
  captura de diagnóstico, com um nível de 7 bits e um relógio de 6 ms por passo. A v147d gravou exatamente isso do laço
  do Morse ([seção 36](#36-a-tela-messages-do-morse-v144-a-v148)), e é muito provável que seja sobra dela, gravada
  depois do mapa de 24/10, que achou o setor apagado. O endereço que ela usava não ficou registrado. Um rádio que nunca
  rodou diagnóstico deve ter o setor apagado.
- **A correção:** `setor_livre` aceita o setor dos ajustes sujo e o apaga, como o histórico do Morse faz desde a v147.
  - Só faz isso com o chip de dados de 1 MB ou mais (`chip_de_1mb`): num de 512 KB o `0x8F000` espelha a calibração de
    `0xF000`, e o `0xDC000` cairia nas fontes, então a recusa fica.
  - Os outros setores seguem com a trava.
  - No rádio do dono, que o cabo já limpou, a correção não tem como ser vista.

### O squelch recalibrado

- **O VOICE quase não abria:** só gritando, e só no nível 1. Na SIGNAL INFO, a fala do dono deu AUDIO 64, TONE 741 Hz
  e SNR 97%, e a portadora muda, AUDIO 24. O piso de 40 da v190 ficava no meio, então ele não explica tudo.
  - O VOICE tirava 1 ponto a cada leitura em que o tom não mudava, e o `0x6E` só traz uma janela nova a cada ~20 ms.
  - A hipótese, porque a cadência das chamadas não foi medida, é que as leituras repetidas da mesma janela comiam os
    pontos que a fala ganhava.
  - Desde a v191 ele guarda o `0x6E` da última janela (`voz_bruto`, no lugar do `busca_ate`, que nada usava) e só
    conta a janela nova.
- **As escalas novas, pelo pedido do dono:** o SNR LEVEL 4 da v190 vira o 6, e o VOICE LEVEL 1 ou 2 da v190 vira o 8.

| Nível | SNR: abre com o `0x61` em | VOICE: piso do `0x6F` | VOICE: pontos para abrir |
|---|---|---|---|
| 1 | 62 | 26 | 1 |
| 2 | 70 | 28 | 2 |
| 3 | 78 | 30 | 2 |
| 4 | 86 | 32 | 3 |
| 5 | 94 | 34 | 3 |
| 6 | 102 | 36 | 4 |
| 7 | 110 | 38 | 4 |
| 8 | 118 | 40 | 5 |
| 9 | 126 | 42 | 5 |

- **O fechamento:**
  - o SNR fecha 6 abaixo do limiar, ou abaixo de 60 (o chiado dá ~59);
  - o VOICE fecha com a SNR abaixo de 72 (`VOZ_SNR_MIN`, o nível 1 da v190), ou quando os pontos zeram.
- **Os pontos do VOICE:** a janela com fala soma 3 (até 60), a de tom parado tira 1, e a de áudio baixo ou tom fora de
  150 a 2600 Hz tira 2. Com 60 pontos e o silêncio tirando 2 por janela, o áudio ainda fica ~0,6 s depois da fala.

### O TRACK pela SNR

- **O que a foto mostrou:** com a portadora 12,5 kHz abaixo do canal, RSSI −24 dBm, SNR 76%, NOISE 55 e GLITCH 208. O
  squelch de ruído ficou fechado, e o TRACK, que só andava com ele aberto, nem começou. A barra DN acendeu, o que confere
  que o byte alto do `0x66` é o canal de baixo.
- **A mudança:** sinal passa a ser o squelch aberto ou a SNR em 50% ou mais (97 no `0x61`; o chiado fica em ~24%), e o
  OFFSET aparece nesse caso também.
- **A volta sozinha:** sem sinal por 5 s, o TRACK volta à frequência da entrada e espera o próximo, de qualquer lado.
  Antes ele ficava onde parou, e uma portadora do outro lado do canal ficava 25 kHz longe, fora do alcance do AFC.
- **O que não se sabe:** se o AFC dá uma leitura útil com o sinal na borda do filtro. Só o rádio vai dizer.

### As pastas que o Tempra Link enche sozinho

O dono não sabia que o Tempra Link guarda um backup a cada leitura e os firmwares baixados em `%LOCALAPPDATA%\TempraLink`,
e pediu para ver e limpar.

- **A unit `Guardados`**, a mesma nos dois Tempra Link e no app do celular:
  - fica com os 30 backups automáticos mais novos, reconhecidos pelo nome com os segundos (`BJ8300-aaaammdd-hhnnss`);
    o salvo pelo botão leva só a hora e o minuto, e o do outro rádio tem outro prefixo, e nenhum dos dois entra;
  - fica com os 5 firmwares baixados por último, pela data da gravação na pasta, porque a versão no nome não ordena (a
    V4.10T viria antes da V4.9T). O que já estava baixado e é usado de novo ganha a data de agora.
- **As páginas:**
  - a Backup diz quantos backups automáticos há e onde, com **Abrir a pasta** e **Limpar...**, que pergunta antes;
  - a Firmware diz numa linha quantos firmwares foram baixados, com os mesmos dois botões.
- **No celular:** só a limpeza dos 30. Lá o backup guardado pelo botão tem o mesmo nome e entra na conta.
- **Os testes:** o `TesteGuardados` (BJ e UV) confere as duas limpezas com arquivos dos dois rádios e de outros nomes. O
  teste de layout pegou o rótulo da nota do backup com `AutoSize`, que encolhia para 57 px, e a página Firmware do BJ
  passando do fim a 125%. Agora as cinco escalas passam nos dois.

### O build e o que foi testado

O código novo tem 17.765 B no TEMPRA, nos mesmos 5 setores. `BJ8300_BANK.anc` (fora de `firmware/releases/`) tem
4.186.720 B, sha256 `6e7cec3f8c3d5c1f2cf07600269520f139b5a06ef1bc5b421b155f710e33396e`.

**Testado no PC:**
- o build ("tudo certo", e a pilha igual à de fábrica);
- os testes do firmware e do driver do CHIRP;
- os dois Tempra Link, com o layout nas cinco escalas;
- o APK do Android, compilado e não instalado.

**No rádio, a v191 ainda não foi testada.**

## 56. O ROGER com três melodias e três sons, e o bipe da parada da busca (v192)

O dono pediu (02/12):
- até três sons próprios como roger, de um MP3 ou WAV de até 3 s;
- as melodias do teclado do Tempra Link em três slots;
- um bipe de parada da busca que se ouça: "um tom só, tipo bip-bip, que não estale e não seja chato".

Pediu também que nada disso estrague as versões de antes, nem os backups (abaixo, [A compatibilidade](#a-compatibilidade)).

### O item ROGER

São 11 opções: OFF, BEEP 1, BEEP 2, COIN, TONE1200, **CUSTOM 1 a 3** (5 a 7) e **SOUND 1 a 3** (8 a 10). O CUSTOM de
antes é o CUSTOM 1, e o valor dele continua o 5.

- **O caminho no firmware:** o fim da TX de fábrica (`0x01E44604`) leva todo valor que não é 0 nem 2 pelo caminho do
  BEEP ([seção 39](#39-o-retrato-da-tela-a-tela-apagada-o-roger-custom-e-as-rotinas-mortas-do-menu-v162-a-v165)).
  - De 5 a 7, o `gancho_roger_tons` chama o `roger_custom` com o setor da melodia.
  - De 8 a 10, o `gancho_fim_tx` toca o som antes do fim de fábrica e chama o fim com o roger zerado.
  - Um firmware de antes da v192, com 6 a 10 no byte, toca o BEEP de fábrica, e nada estraga.
- **No CHIRP:** o valor passa a ter 4 bits, os 2 do `roger` da classe base e os 2 de baixo do `unused_9017`. As notas e
  os sons, como antes, só o Tempra Link grava.

### As três melodias

O CUSTOM 1 fica onde estava, em `0xDA000`. O 2 e o 3 vão para `0xDD000` e `0xDE000`, livres no mapa, logo depois do
setor dos ajustes novos. Cada melodia tem o setor dela, para o Tempra Link gravar uma sem apagar as outras: o cabo apaga
o setor inteiro no primeiro bloco. O registro é o mesmo de antes (seção 39).

No Tempra Link:
- as duas áreas novas entram no fim da lista ($DD000 e $DE000, de $C0 cada);
- o editor de notas ganha as abas CUSTOM 1 a 3.

### Os três sons

**O decodificador de MP3:** o de fábrica da JieLi não existe mais, porque virou o `.livre`
([seção 29](#29-o-espaço-dos-caminhos-das-vozes-v138)). Quem abre o arquivo é o Tempra Link, e o rádio só toca o som
pronto.

- **O formato:** um cabeçalho de 16 B e as amostras logo depois.
  - O cabeçalho tem `SND1`, o número de amostras (até 24.000, ou 3 s), a soma (0x1234 mais todos os bytes das
    amostras, em 16 bits) e um nome de 8 letras.
  - As amostras são de 8 kHz, em 8 bits sem sinal (128 é o silêncio).
  - Cada slot ocupa 6 setores (24 KB): `0xDF000`, `0xE5000` e `0xEB000`. O cabo grava de `0xDC000` a `0xF0FFF`.
- **No ar (`firmware/src/som.c`):** é o caminho do APRS ([seção 24](#24-morse-e-aprs-v65)), que já funciona no ar.
  1. O `roger_som` confere o slot inteiro pela soma. O que não confere não toca, e o fim de fábrica segue sem roger.
  2. Ele liga o bit 2 do `0x30` (o ADC do microfone do BK4819) e põe o `ESTADO_MSG` em `'S'`.
  3. O gancho do microfone (`gancho_mic`) chama o `som_bloco`, que troca as amostras do microfone pelas do som, direto
     no DAC, a 16 kHz. Cada amostra de 8 kHz vira duas: a média com a anterior, e ela.
  4. O nível é o do AFSK, ±8.128.
  5. O scramble e o subtom ficam como na voz.
- **A memória:** o laço lê o chip aos pedaços de 256 B para um anel de 2 KB. Os dois ficam na memória de vídeo
  (`0x10190`), que a interface não usa enquanto o conteúdo toca, e assim saem da pilha.
- **Como acaba:** o PTT apertado de novo corta o som, e um prazo de 4 s segura a TX se os blocos do microfone não
  vierem. Depois, 60 ms de silêncio para o DAC esvaziar.
- **A pilha:** a primeira versão chamava o fim de fábrica de dentro do `roger_som`, e a pilha do laço do sinal e da
  interface passou 52 B da de fábrica. O build recusou. O fim de fábrica ficou no `gancho_fim_tx`, como era, e as três
  raízes voltaram ao tamanho de fábrica.

**No Tempra Link do PC (`tempralink/SomRoger.pas`, sem nada de janela):**
- O MP3 ou WAV abre pelo Media Foundation do Windows, a mesma leitura do "Importar MIDI ou som".
- O `SomDe8kHz` converte para 8 kHz:
  - um seno janelado (Hann) com o corte em 3,6 kHz, ±8 amostras;
  - fora do arquivo o som vale 0, e a divisão é sempre pela soma inteira do filtro. Dividir só pela parte dentro do
    arquivo dava um pico falso na borda, que o teste pegou;
  - sem a componente contínua, sem o silêncio do fim (abaixo de 2% do pico) e com o pico no cheio.
- Na pasta TX, as abas SOUND 1 a 3 ficam no lugar do teclado: **Abrir MP3 ou WAV**, o começo, **Ouvir**, **Gravar no
  rádio** e **Apagar do rádio**.
- A leitura do rádio traz só o começo de cada slot, três blocos, para mostrar o que está lá.
- Os sons não entram no backup: ler 72 KB a cada leitura triplicaria o tempo dela.

**No celular (`tempralink/celular/SomCelular.pas`):**
- O arquivo vem do seletor do Android (`ACTION_OPEN_DOCUMENT`, `audio/*`).
- O MediaExtractor e o MediaCodec o decodificam em PCM de 16 bits; daí em diante é a mesma `SomRoger`.
- A pasta TX tem as linhas CUSTOM 1 a 3 e SOUND 1 a 3.
- Isso não foi testado num celular.

### O bipe da parada da busca

Era o B6 (930 e 700 Hz), o próprio bipe de tecla ([seção 30](#30-o-bipe-das-teclas-mapa-o-bipe-pelo-bk4819-saiu-na-v139)).
Passou a ser o B4: 1400 Hz, pausa, 1400 Hz, um `.sin` de fábrica que nenhuma tecla usa. Ele sai pelo mesmo DAC da JieLi,
que não estala; o caminho pelo BK4819 estalava na v138.

### O UV-17L

Paridade no que cabe:
- as três melodias, CUSTOM 1 a 3, em `0x1E0000`, `0x1E1000` e `0x1E2000`;
- o firmware cresceu 32 B, e sobram 576;
- o Tempra Link do UV ganhou as abas.

Os sons não entram. O diagnóstico de 02/12 no rádio mediu: o PWM das vozes de fábrica do UV (PA11) toca no
alto-falante, mas não chega ao transmissor, e o microfone só chega ao processador como o envelope do VOX (PA0).

### A compatibilidade

- **O backup de antes nos apps novos** abre, e as áreas que ele não tem vêm apagadas: as melodias 2 e 3, como o ROGER
  (v164) e os ajustes novos (v190). Os testes cortam do arquivo as áreas do fim e o abrem: no BJ as quatro últimas, no
  UV as duas.
- **O backup novo nos apps de antes:** pelo código do `Abre` deles, que só procura as áreas que conhece, as áreas novas
  são ignoradas. Isso não foi testado com os executáveis antigos.
- **Um firmware de antes com o app novo:** o que ele não guarda (as melodias 2 e 3, os sons) dá o erro pedindo a v192,
  depois que o resto já gravou: as áreas novas são as últimas da gravação. Os testes usam o rádio simulado sem os
  setores novos, no BJ e no UV (onde a recusa vem do próprio firmware, com o `!`).
- **O driver do CHIRP de antes** lê 3 bits do ROGER (`(unused_9017 & 1) << 2 | roger`). Com 6 a 10 no rádio, ele cai
  fora da lista dele e mostra OFF. Só se o roger for mexido na tela dele a escolha do rádio muda; as notas e os sons
  ficam. Isso vem da leitura do código e não foi testado no CHIRP.

### O build e o que foi testado

**O SYSTEM > MEMORY** passa a mostrar 228 KB livres no chip de dados (`DADOS_LIVRES_K`), e não 308: os 80 KB de
`0xDD000` a `0xF0FFF` são das melodias e dos sons, gravados ou não.

O código novo tem 18.353 B no TEMPRA, nos mesmos 5 setores, e o `.livre` tem 1.403 B livres. `BJ8300_BANK.anc` (fora de
`firmware/releases/`) tem 4.186.720 B, sha256 `290eee25264accbae36a6b0b7856428924abd1f0054e5bf5b6a1b3c64df2319f`.

**Testado no PC:**
- o build ("tudo certo", e a pilha igual à de fábrica);
- o `tests/teste_som.py`, novo, com 11 casos: o som inteiro interpolado a 16 kHz, o `0x30` de volta, o slot apagado, a
  soma errada, o tamanho acima de 3 s, o CUSTOM que não toca som, o PTT que corta e os 3 s inteiros no prazo;
- o `teste_roger.py`, com os três slots, e o resto dos testes do firmware e do driver do CHIRP;
- os dois Tempra Link: o `TesteSomRoger` (a conversão, o registro, o cabeçalho, gravar e apagar pelo cabo, o firmware de
  antes), as melodias por slot e o backup de antes, com o layout nas cinco escalas e o painel do SOUND;
- os testes do firmware do UV.

**No rádio, nada da v192 foi testado.**

### v193: o VOICE LEVEL de novo

O dono testou o VOICE da v191 e pediu (02/12) que o nível 8 passasse a ser o 4, com a escala mantida para cima e para
baixo. O nível n é agora o n + 4 da v191: piso do `0x6F` em `32 + 2n` e `(n + 6) / 2` pontos para abrir.

| Nível | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| Piso do `0x6F` | 34 | 36 | 38 | 40 | 42 | 44 | 46 | 48 | 50 |
| Pontos para abrir | 3 | 4 | 4 | 5 | 5 | 6 | 6 | 7 | 7 |

Até o 9 a fala do dono passa do piso (ela deu AUDIO 64 na SIGNAL INFO). A contagem, o fechamento e o SNR não mudam.
`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `91fc47523493dbc352784d6dc236edb234ea6949efafe45e27d94950b3481cdb`. Testado no PC (o build e os testes do
firmware); no rádio, não.

## 57. TOOLS > SPECTRUM (v194)

O espectro de fábrica (o modo de tela 20) só abria por uma tecla lateral programada como SPECTRUM, no PF2, no PF2 LONG
ou no PF3. O dono pediu (02/12) um item no menu.

**O caminho da tecla, no desmontado:**
1. O leitor das teclas, no laço do sinal (`0x01E46478..0x01E464E2`), lê a função da lateral apertada (`b[0x14BD7]`,
   `b[0x14BD8]` ou `b[0x14BD9]`, o `0x902B`, o `0x902C` e o `0x902D` dos ajustes).
2. Ele a troca por um evento pela tabela de `0x01E5FDC5`: RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3 e
   SPECTRUM 36. O PTTB (a função 7) tem caminho próprio.
3. Ele põe na fila o evento de dois bytes `{0, código}`, pelo `0x01E43E84`. A fila (`0x01E43DE4`) tem 32 posições, com o
   primeiro byte em `0x14B4C` e o código em `0x14B2C`; a operação 0 tira, a 1 põe no fim e a 2 põe na frente.
4. A interface tira o evento (`0x01E4832E`, para `b[sp+12]` e `b[sp+13]`) e, na tela principal (o modo 0), leva o
   código à ação de mesmo número (`0x01E4B946` para `0x01E4BE1C`, o `tbh` das ações).
5. A ação 36 é a entrada do espectro (`0x01E4CF78`), que volta pela cauda comum (`0x01E4C662`) ao laço.

Nada nesse caminho lê o primeiro byte do evento: as leituras de `b[sp+12]` do tratador ficam em outros caminhos.

**Por que o item não chama a entrada:** ela é um caso do tratador das teclas e usa os registradores dele (`r4`, `r10`,
`r13`). E o set do item roda dentro do motor do menu, que depois do set ainda fecha a edição e redesenha.

**O item (`medidores.c`):**
- O set (`espectro_pede`) espera o OK soltar e só pede.
- A leitura das teclas do laço do sinal (`gancho_teclas`, `mensagem.c`) fica com o resto:
  1. espera um ciclo parado, para o motor terminar o OK;
  2. injeta o EXIT (5 leituras apertado, 11 solto, como o OK da volta da tela MESSAGES) até o modo de tela sair do
     menu;
  3. na tela principal, põe o evento 36, o mesmo que a tecla poria.
- Uma tecla de verdade, o PTT ou 6 EXIT sem fechar o menu desistem, e o bipe das teclas fica calado até o fim.
- O pedido é o bit 5 do `0x9046` (`b[0x14BF2]`). Os bits 0 a 4 são da tela MESSAGES, e o 7 é do amplificador. A conta
  das leituras é a mesma da volta (`0x9043`, `b[0x14BEF]`).

**A pilha:** a do laço do sinal e a da interface continuam as de fábrica (620 e 740 B). A tabela do menu tem 113 de 128
vagas.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `8dd1f26d795c5253cce0dedb5908499819129d553bd80fe824ce55bb96e89e69`. Testado no PC (o build e os testes do
firmware); no rádio, não.

## 58. A WATERFALL nova, o TRACK na borda e a medida do espectro (v195)

O dono testou a v194 e mandou fotos (03/12): o TRACK não corrigia um transmissor 12,5 kHz abaixo, estalava a cada ~2 s
e fazia o TONE piscar, e a barra do espectro, varrendo, não subia além da metade numa portadora forte. Pediu também uma
WATERFALL com as teclas do espectro.

**A WATERFALL** (`medidores.c`, `cascata_grava`; a tela no `telas.c`, `tela_cascata`):
- **As teclas** são as do espectro. As cruas (as do `remoto.c`): 6 a 8 o 1 a 3, 10 a 12 o 4 a 6, 14 a 16 o 7 a 9, 13 o 0,
  9 o `*` e 17 o `#`. O centro digitado (6 dígitos, em kHz) vale de 18 MHz para cima, e o EXIT apaga o último dígito
  antes de sair.
- **O AM/FM** é a rotina de fábrica `0x01E4404E`, pela entrada `0x01E440C4` (r0 = 1 é AM, o resto é FM): ela grava o
  `0x31`, o `0x42`, o `0x2A` e o `0x2B` só quando o modo muda (o estado fica em `b[0x129AC]`). Na saída a tela põe o FM,
  e a sintonia de novo (o `ESTADO_RX` em 0) põe o AM onde o canal pede (`0x01E47B74`).
- **O passo e o AM** ficam em dois dos 14 bytes reservados do registro `XTR1` (`0xDC000`): `cascata_passo` (o passo + 1;
  0, o de um registro antigo, é o padrão, 12,5 kHz) e `cascata_am`. O registro só se grava na saída da tela, e só se
  mudou. O CHIRP e o Tempra Link regravam o registro com os bytes que não conhecem como os leram.
- **A tela:** o centro na letra grande, o começo e o fim (as pontas da janela de 80 pontos, arredondadas para kHz)
  pequenos dos lados, as marcas do começo, do meio e do fim, o espectro da passada num painel de 20 px e 58 passadas
  (eram 64).

**O TRACK** (`rastreio_passo`), a cada 2 s com sinal:
- **Metade do que o AFC corrige**, como antes, mas nada abaixo de 150 Hz. A sintonia (`0x38`/`0x39` e o `0x30`
  desligado e religado) só acontece quando a correção muda: até a v194 ela se repetia a cada 2 s, e cada uma estalava
  no alto-falante e dava um TONE falso.
- **Na borda:** o AFC só enxerga até ~12,5 kHz ([seção 53](#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212)),
  e na foto do dono, com o transmissor 12,5 kHz abaixo, o OFFSET deu −10 Hz, com a SNR em 75%, NOISE 62, GLITCH 156 e o
  DN em âmbar (~63), o UP perto de 27. Com 20 glitches ou mais (o canal limpo dá 0), o AFC abaixo de 500 Hz e um vizinho
  em 55 ou mais (o âmbar da tela) e 20 acima do outro, o TRACK anda 5 kHz para o lado dele. A 7,5 kHz o AFC lê, e o meio
  passo assume. Sem sinal por 5 s, ele volta à frequência da entrada, como antes.

**A medida do espectro.** A medida de fábrica (`0x01E4ACFC`) lê o `0x67` uma vez (a chamada em `0x01E4AD00`), e a
varredura (`0x01E4AF6E`) e o ponto parado (`0x01E4AED8`) a chamam. Desde a v20 cada ponto é medido na volta do laço
seguinte à que o sintonizou, a pelo menos 10 ms. Mesmo assim, com uma portadora forte, a leitura varrendo saiu em −58 dBm,
e a do ponto parado em −19, com a barra subindo enquanto o espectro ficava parado ali: o receptor ainda assenta. A
chamada em `0x01E4AD00` passa ao `espectro_rssi` (`medidores.c`): acima de −110 dBm ele lê de novo a cada 2 ms enquanto
o valor sobe 1 dB ou mais, até 20 vezes, e devolve o maior; no chiado, uma leitura só, e a varredura segue na mesma
velocidade. A WATERFALL usa a mesma leitura. A causa (o AGC do chip, provavelmente) não foi medida: o teste no rádio é
que diz se basta.

**O SIGNAL INFO** perde o EXIT do rodapé, como a WATERFALL. **O UV-17L** recebe o mesmo, e o rodapé das telas dele
passa a ter a tecla numa etiqueta escura, como o do BJ.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `1784c52cdd3c97afa736d0d11f7f846dd4e6e8e629381fde0671ac576f2f1991`. Testado no PC (o build, com a pilha de
fábrica, e os testes do firmware e do driver do CHIRP); no rádio, não.

## 59. Os níveis do SQL pelo número da SIGNAL INFO, o SET SQL e o S da tela principal (v197)

O dono perguntou (03/12) como o SNR e o VOICE se calibravam e propôs trocar os níveis de 1 a 9 por valores que a SIGNAL
INFO mostra, em 10 posições, para escolher o limite olhando o sinal que se quer filtrar. Pediu também uma tecla na SIGNAL
INFO que pusesse o SQL logo abaixo do sinal da tela, e o dB no AUDIO. E mostrou, com duas fotos, que o mesmo chiado dava
S2 na tela principal e S7 na SIGNAL INFO.

**Os níveis** (`ajustes.c`):
- O SNR LEVEL e o VOICE LEVEL têm 10 posições, de 25 a 70 de 5 em 5. O SNR LEVEL é em %, a SNR da SIGNAL INFO
  ((`0x61` − 24) × 100 / 146). O VOICE LEVEL é em dB, o piso do AUDIO: o `0x6F`, que a lista da Beken dá em dB; a escala
  não foi conferida no rádio.
- O limiar do SNR é o primeiro `0x61` que a tela mostra com aquele % ou mais, `24 + ⌈% × 146 / 100⌉`: de 61 (25%) a 127
  (70%). Aberto, ele fecha como antes, 6 abaixo do limiar ou abaixo de 60.
- O VOICE abre com 5 pontos fixos. Eles iam de 3 a 7 com o nível, mas cada janela com fala vale 3, e a diferença era de
  20 a 40 ms. A SNR mínima dele segue em 72 (~32%).
- O registro guarda a posição, de 1 a 10, e o que já estava gravado (1 a 9) vale a posição de mesmo número: o SNR 5 de
  antes (47%) vira 45%, e o VOICE 4 da v193 (o piso 40) segue em 40.
- Na foto do dono o chiado deu AUDIO 73, acima da voz do dono (64): no VOICE, quem barra o chiado é a SNR mínima e o tom,
  não o AUDIO.

**O S da SIGNAL INFO.** A tela usava a escala da IARU (S9 = −93 dBm, 6 dB por S), e este RSSI lê o chiado em −115 a
−100 dBm: na foto, −101 dBm deram S7. A tela principal ([seção 27](#27-o-equalizador-e-o-medidor-s-v108-a-v110)) e o
THRESHOLD contam do primeiro degrau de fábrica da faixa (a tabela `0x01E5EB8C`, pela faixa em `b[0x15E42]`), que fica
no chiado. A SIGNAL INFO passa a fazer a mesma conta (`sobre_s1`: o `0x67` médio menos esse degrau, em 0,5 dB): S n de
12 × (n − 1) em diante, S9 de 96, e acima do S9 o S9+dB. O dBm não muda.

**O SET SQL** (a tecla `#`, `sql_pela_tela` no `medidores.c`):
- Grava o THRESHOLD, o SNR LEVEL e o VOICE LEVEL um degrau abaixo do que a tela mostra: o S de 6 dB abaixo, e a SNR e o
  AUDIO 5 abaixo, no número da lista logo abaixo (AUDIO 51 dá 45). A tela mostra a média de 250 ms, e o squelch lê cada
  momento: o degrau é a folga.
- Com o HOLD, vale o que ficou congelado. A tela desenha uma cópia das medidas (`vista`), que só recebe as novas sem o
  HOLD, e o `#` lê dela.
- O THRESHOLD vai para a RAM dos ajustes (`b[0x14BCE]`, `0xD0` + o S − 1), que o menu grava ao fechar, como o set dele
  (`limiar_grava`). O SNR LEVEL e o VOICE LEVEL vão numa gravação só do registro `XTR1` (`sql_niveis`).
- Por 2 s a barra de cima mostra o que gravou, em verde (`SQL S7 65% 70 DB`). O MODE não muda.

**A tela:** o AUDIO leva o `DB`, e o rodapé ganha o `# SET SQL`.

**O UV-17L** recebe o mesmo. No rodapé dele, de 148 px, o vão entre as teclas passou de 4 para 2 px.

**O CHIRP e o Tempra Link** mostram as listas novas, nos dois drivers e nos dois menus (o do BJ gerado do driver, o do
UV do firmware). Os bytes gravados são os mesmos.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `887e045883b3936a122f6b20ebd5a8511ed8158cf597a5be21f612107192790e`. Testado no PC: o build (com a pilha de
fábrica), o desmontado da tela (a cópia de 23 B, o `0x14BCE`, a tabela da faixa e os 2 s do aviso), os testes do
firmware, do Tempra Link e dos dois drivers do CHIRP, a prévia das telas e, no UV, os limiares nas pontas (o SNR de 25%
abre em 61 e o de 70% em 127; o VOICE em 25 e em 70). No rádio, nada.

## 60. O QUICK ACCESS, o SSTV na TOOLS e os ícones das pastas (v198)

O dono pediu (03/12) o SSTV dentro da TOOLS, sem pasta própria, e um acesso rápido: até 5 menus escolhidos, abertos
por uma tecla lateral ou pelo 0 segurado, no lugar da tensão. Aprovou a prévia das telas e, ao vê-la, pediu um ícone em
cada pasta.

**O SSTV** é o item `SSTV` da TOOLS, com o set `sstv_grava` de sempre. A pasta SSTV sai, e as 19 pastas ficam as do
UV-17L, com os mesmos números.

**Os ícones** (`fonte/fonte_b.txt`): 19 ícones de 7 linhas, um por pasta, na ordem do menu, e o raio do QUICK ACCESS.
- O título da pasta (`pasta_cena`) e o cabeçalho do item aberto mostram o da pasta (`icone_grupo`).
- O menu do rádio FM/AM/SSB fica com a pasta de sempre.
- O `fonte.py` cerca as tabelas com `FONTE_B_SO_ICONES`, para o overlay do UV-17L usar só os códigos.

**A lista e as vagas** (`rapido.c`, e o desenho em `tela_rapido`, no `telas.c`):
- A tela é parada, como a SIGNAL INFO: o alto-falante segue o squelch, e na saída o rádio sintoniza de novo.
- A lista mostra as vagas usadas, numeradas, com o ícone da pasta. O número, ou as setas e o OK, abrem, e o EXIT sai.
  Vazia, ela mostra uma ajuda, e o OK vai às vagas.
- Nas vagas, o número, ou as setas e o OK, escolhem a vaga. A escolha mostra NONE, as 19 pastas e as 4 telas da TOOLS.
  O que já está em outra vaga mostra o número dela, e escolhê-lo troca as duas de lugar: é assim que a ordem muda.
- As 5 vagas moram no registro `XTR1` (`0xDC000`), nos bytes 18 a 22 (`rapido[5]`, tirados dos 12 reservados): 0 é a
  vazia, 1 a 19 a pasta e 20 a 23 a tela. O registro só é gravado quando elas mudam, e o setor sujo se apaga desde a v191
  ([seção 55](#55-o-setor-sujo-dos-ajustes-o-squelch-recalibrado-e-o-track-pela-snr-v191)).
- O item KEYS > QUICK ACCESS é um número com exibição própria (o molde do ZONE): o `L` mostra as vagas usadas, enquanto
  cabem (`rapido_exibe`).

**O 0 segurado** (a ação 33 das teclas, `0x01E4CE96..0x01E4CF2C`) mostrava a tensão por 1 s e redesenhava a tela.
- O `r9 = 1` de `0x01E4CE9E`, depois do `LIMPA(5)` e do `r0 = 1`, vira o `desvio_rapido_zero`. Ele abre a lista
  (`b_rapido_zero`) e segue sempre para o redesenho da tela inteira (`0x01E4CF28`, que chama `0x01E3C290`, que põe o
  próprio `r0`).
- O gancho da caixa da tensão (`0x01E4CF1C`, v52) saiu. A tensão segue na barra de cima.

**As laterais:**
- O leitor das teclas (`0x01E46478..0x01E464E2`, [seção 57](#57-tools--spectrum-v194)) leva o valor acima de 7 a um
  evento fixo, um `r1 = n` antes do `if (r0 > 7)`: 7 no PF2 (`0x01E46480`), 28 no PF2 LONG (`0x01E464D2`) e 10 no PF3
  (`0x01E464B4`). Os três viram `r1 = 33` (`49 21`, a codificação de `0x01E2EE98`), e o PF em 8 manda o evento do 0
  segurado. A partida zera esses bytes só de 9 em diante.
- O get de fábrica lê só os 3 bits de baixo (`0x01E3CD34`), e os três itens ganham get e set nossos. No PF2, a lista de
  fábrica tem o PTTB (7), e o QUICK ACCESS vem depois, no 8. No PF2 LONG e no PF3, sem o PTTB, o QUICK ACCESS é a 8ª
  opção e o valor 8.
- O PF3 LONG (nosso, v152) ganha a 3ª opção, o valor 1: a `lanterna_tecla` põe o evento 33 na fila (`0x01E43E84`), como
  o SPECTRUM faz.

**O que a lista escolhe abre pelo menu,** onde as telas da TOOLS já rodam:
- Da tela principal, pelos OK injetados na leitura das teclas (`rapido_injeta`, no `mensagem.c`), como a volta da tela
  MESSAGES. O OK abre o menu; nos grupos, o cursor vai à pasta do destino, e o OK a abre; na TOOLS, o cursor vai à tela,
  e o OK a abre.
- A injeção acaba com a pasta aberta, ou depois de apertar o OK da tela e antes de soltá-lo: o set da tela roda na
  interface quando o OK solta, e o SPECTRUM começa a injeção dele no mesmo `INJETA`. Uma tecla, o PTT ou 7 ciclos
  desistem.
- O estado mora no último byte da cópia dos ajustes na RAM (`0xD4BF`, o que sobrava do `ram_extra`): o destino (bits
  4:0), o OK da tela já apertado (5), a injeção correndo (6) e a pasta que veio da lista (7). O `zera_envio` o zera na
  partida e nos ajustes pelo cabo, e a entrada do menu sem injeção (`menu_abre`) também.
- O EXIT numa pasta que veio da lista (`b_menu_sai`) abre a lista de novo (`rapido_volta`). A pasta escolhida abre
  direto (`menu_rapido_pasta`), a tela da TOOLS pelo OK injetado, e o EXIT da lista fecha o menu.

**O espaço e a pilha:**
- O código novo foi para o TEMPRA (22.982 B), que passou de 5 para 6 setores. O `.anc` cresce 24 KB (6 imagens × 4 KB),
  dentro dos 53 setores da [seção 51](#51-o-arquivo-tempra-o-logo-pelo-cabo-e-o-system--memory-v187-a-v46t-em-teste), e
  o Tempra Link 1.6 o aceita.
- A tela B tem 1.055 B livres.
- A pilha da interface, do laço do sinal, da partida e dos menus continua a de fábrica: o `pilha.py` segue o desvio da
  ação 33 e o do EXIT.

**O UV-17L** recebe o mesmo: o QUICK ACCESS como a quarta tela do overlay (`overlay/rapido.c`), as vagas em `r.op`, o 0
segurado (era o NORMAL LEVEL do SQL), a opção 11 das laterais e os ícones. O `struct item` do menu dele passou de 36
para 28 B, com os três bytes juntos no fim, e isso liberou 752 B do firmware principal.

**O CHIRP e o Tempra Link** mostram as 5 vagas e a opção nas laterais, nos dois drivers e nos dois menus.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `5034ae7a484d1399154eeb29414a0222407143f0ccab4ecadd3fd8034ec16774`. Testado no PC: o build e as conferências (as três laterais e o desvio da ação 33), a pilha, os
testes do firmware, do Tempra Link e dos dois drivers do CHIRP, e a prévia das telas. No rádio, nada.


## 61. Os defeitos do QUICK ACCESS, e o RADIO, o NOAA e a FLASHLIGHT na TOOLS (v199)

O dono testou a v198 (04/12) e achou quatro defeitos; e pediu na TOOLS o NOAA, o RADIO e a FLASHLIGHT, que só as
laterais faziam.

**A seta segurada.** A lista (`rapido_tela`, `rapido.c`) é um laço próprio, que lê as teclas cruas e só agia na tecla
nova. A seta segurada agora repete como na tela MESSAGES: a partir de 0,8 s, a cada 0,15 s, pelo relógio de ms
(`u[0x14810]`).

**A tela preta com o risco.** A ação 33 de fábrica (o `0` segurado, que mostrava a tensão) chama `LIMPA(5)` em
`0x01E4CE98`, a caixa da tensão, antes do nosso desvio: era o retângulo preto com a borda. A chamada vira uma rotina
vazia (`rapido_sem_limpa`, conferida no `4r`), e a lista se desenha antes de esperar a tecla que a abriu soltar.

**O cursor.** O destino escolhido fica nos bits 4:0 do estado (`0xD4BF`) depois da injeção (`rapido_fim` e
`rapido_volta`), e a lista abre com o cursor nele.

**A luz.** O tique desce o tempo da luz (`h[0x14F80]`, recarregado de `b[0x14B6F]` pelo `0x01E3951C`), mas quem apaga é
o começo do laço do sinal (`0x01E4655A`: com o ABR ligado, fora do modo 4 e o tempo em 0, chama `0x01E394D6(0)`, que é
o nosso `gancho_luz`). Com a lista aberta o laço do sinal fica parado: a luz nunca apagava, e o primeiro ciclo depois
do EXIT a apagava. A lista agora faz o mesmo teste a cada volta e chama o `gancho_luz(0)`; e, como o leitor de
fábrica, a tecla com a luz apagada (`b[0x15386]` em 0) só acende, e toda tecla chama o `0x01E3951C`. **Na v200 isto
saiu** ([seção 62](#62-as-laterais-com-todas-as-funções-o-pttb-e-o-pttc-e-o-quick-access-no-tempo-do-menu-v200)): o tempo
estava em `h[0x15380]`, e não em `h[0x14F80]`, e a lista passou a fechar no MENU EXIT TIME, como os menus.

**O RADIO, o NOAA e a FLASHLIGHT.** Seguem o caminho do SPECTRUM ([seção 57](#57-tools--spectrum-v194)): o set espera o
OK soltar e pede, e a leitura das teclas injeta o EXIT até o menu fechar. Na tela principal:
- o RADIO e o NOAA põem na fila o evento da tecla lateral deles, 7 e 12 (a tabela de `0x01E5FDC5`). No leitor das
  laterais (`0x01E464E4..0x01E4651E`), o código abaixo de 16 vai sempre à fila pelo `0x01E43E84`, sem outra condição;
- a FLASHLIGHT acende a lanterna do PF3 LONG (v152). Os bits 3:0 do byte dela (`b[0x14BDA]`) guardam, acesa, o que o
  PF3 LONG faz (0, 1 ou 8), e a `lanterna_tecla` os devolve ao apagar: ela acende com o PF3 LONG em qualquer opção.

O que fazer vem do item: o set põe no estado do QUICK ACCESS (`0xD4BF`) o destino do item da TOOLS (`FERR_*`, no
`rapido.h`, que o `montar.py` confere contra a ordem da pasta), e o pedido continua sendo o bit 5 do `0x9046`. O bit 6,
que a primeira versão usava, ficou livre.

**Por que a lanterna acende só com o menu fechado.** O estado dela mora em bytes dos ajustes: o bit 7 e o brilho de
antes no `b[0x14BDA]`, e o BRIGHTNESS (`b[0x14BE5]`) em 0. O OK do item grava os ajustes logo depois do set
(`salva_menu`, v101), e o fechar do menu grava de novo (`0x01E3C29C`). Acesa no set, ela ficaria gravada: desligado
assim, o rádio voltaria com o PF3 LONG em MONITOR (a partida zera o byte de 9 em diante) e o brilho no máximo.

**O que a leitura achou, sem teste no rádio:**
- **O EXIT do SPECTRUM pelo QUICK ACCESS.** A pasta aberta pela lista marca o bit 7 do estado, e o EXIT injetado pelo
  pedido passava pelo `b_menu_sai`, que abria a lista de novo, em vez de seguir aos grupos e fechar o menu. O pedido
  agora troca o estado inteiro pelo destino do item, sem a marca.
- **O BEEP PROMPT gravado em 0.** O pedido cala o bipe das teclas (`b[0x14B72]`) durante a injeção, e o fechar do menu
  gravava os ajustes com ele em 0; a RAM voltava ao certo no fim, e o chip ficava com 0 até a gravação seguinte. Agora,
  nos grupos (`u[0x14BF4]` no começo da tabela), o bipe volta antes do EXIT que fecha o menu. Esse EXIT bipa, como o
  apertado à mão.

**As opções do QUICK ACCESS** passam a 27 (nenhuma, 19 pastas e 7 itens da TOOLS, em ordem alfabética). As vagas da
v198 que tinham uma tela da TOOLS mudam de sentido, e precisam ser escolhidas de novo; as das pastas ficam.

**O UV-17L** já agia nas laterais com a luz e as teclas do laço principal, e a lista dele já repetia a seta: dos quatro
defeitos, só o cursor vale lá (o `rapido_ultimo`, que o `ui_rapido_segue` grava). A TOOLS dele ganha a FLASHLIGHT (a
lanterna de LED, como o toque da lateral, com o texto `OK TO TURN OFF` acesa) e o FM RADIO; o NOAA não existe nele.

**O espaço e a pilha:** o TEMPRA tem 23.338 B, nos mesmos 6 setores. A pilha da interface, do laço do sinal, da partida
e dos menus continua a de fábrica.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `9504a21db43da50daf38bd110161739a001ed160058a402f64bf71b098ceec75`. Testado no PC: o build e as conferências
(o `4r` da limpeza, as três laterais, a conferência nova do `rapido.h`, que acusa a ordem e o número da pasta
trocados), a pilha, os testes do firmware, do Tempra Link e dos dois drivers do CHIRP, e a prévia. No rádio, nada.


## 62. As laterais com todas as funções, o PTTB e o PTTC, e o QUICK ACCESS no tempo do menu (v200)

O dono testou a v199 (04/12) e pediu: todas as funções em todas as laterais, com o PTTB só no PF2 LONG e o PTTC só no
PF3 LONG, que transmitem nas vigias B e C enquanto a tecla fica segurada; o QUICK ACCESS fechando no tempo do menu; a
TOOLS sem os passos no meio; e a entrada no menu sem a tela preta com o traço.

**A máquina de teclas de fábrica** (o laço do sinal, a cada 10 ms):
- Antes de ler (`0x01E46270`), o histórico anda: `b[0x146F2]` ← `b[0x146F1]` ← `b[0x146F0]`. A leitura (`0x01E46280`, o
  nosso `gancho_teclas`) vai a `b[0x146F0]`, e só vale com as três iguais.
- Aceita, a tecla nova vai à anterior (`b[0x7030]`) com a conta (`b[0x14680]`) em 1. A mesma sobe a conta, e na 100ª
  manda o código longo (`0x01E6037B` + o código cru) e marca `b[0x146F4]`. A soltura manda o curto (`0x01E60369` + o
  cru), menos depois do longo.
- O PF2 é o cru 0 (o pino `PORTA(21)` bit 5, lido antes da matriz, `0x01E43D52`): o curto é o código 80 e o longo o 81.
  O PF3 é o cru 1, na matriz: o curto é o 82 e o longo é o 5, a ação do MO (`0x01E4C336` → `0x01E4532C`).
- O leitor das laterais (`0x01E46462..0x01E4651E`) troca o 80, o 81 e o 82 pelo byte do PF e pela tabela de
  `0x01E5FDC5` (RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3, SPECTRUM 36). O código abaixo de 16 vai
  sempre à fila. O de 16 em diante só vai com a luz acesa (`b[0x15386]`) e sem a trava (`b[0x14B87]`); senão, o
  `0x01E38B4C(0)`. O primeiro byte do evento é 0 (a tabela de `0x01E60357` para os crus 0 e 1).

**As laterais nossas (`laterais_tecla`, `rapido.c`):**
- O longo é tomado na 98ª volta, antes do da fábrica.
- O curto é tomado quando a fábrica aceitaria a mudança: a leitura nova igual às duas do histórico e diferente da
  anterior.
- Nos dois casos, a anterior vai a 255, e a fábrica não vê soltura nem longo.
- O que age:
  - o evento da função, com as mesmas condições do leitor;
  - a FLASHLIGHT (a lanterna do PF3 LONG, `lanterna_acende`), só na tela principal, e que agora apaga também pelo PF2;
  - o QUICK ACCESS (o evento 33), também só na tela principal;
  - o MONITOR, que é o evento 5, o mesmo do PF3 segurado de fábrica. Segurado, ele fecha ao soltar desde a v211
    ([seção 73](#73-a-soltura-que-a-fábrica-tem-de-ver-o-tom-na-tx-e-o-monitor-v211)).
- No menu e no alarme, a fábrica fica com a tecla, menos o PTT. O alarme para com qualquer tecla.
- Transmitindo, as outras funções não agem. Desde a v211, o PF3 fica com a fábrica na TX: é o tom de chamada
  ([seção 73](#73-a-soltura-que-a-fábrica-tem-de-ver-o-tom-na-tx-e-o-monitor-v211)).

**Os bytes.** Os quatro PF são `b[0x14BD7..0x14BDA]`. A partida zerava os quatro de 9 em diante (`0x01E55D18`); o
remendo `35e90900` → `35e91000` deixa até 15 (desmontado: `if (r5 >= 16)`).
- No PF2, no PF2 LONG e no PF3, o valor é a função:
  - 0 a 6, as de fábrica;
  - 8, o QUICK ACCESS;
  - 9, o MONITOR;
  - 10, a FLASHLIGHT;
  - 11, o PTTB (só no PF2 LONG).
- O PF3 LONG fica com os valores de antes:
  - 0, o MONITOR;
  - 1, o QUICK ACCESS;
  - 8, a FLASHLIGHT;
  - 9 a 15, as de fábrica;
  - 2, o PTTC.
- Os bits 7:4 do PF3 LONG continuam sendo da lanterna acesa.
- O `laterais_migra` (`bancos.c`, na partida e nos ajustes pelo cabo) passa o PTTB de fábrica para o longo: o 7 no PF2
  vira 11 no PF2 LONG, e o PF2 fica em RADIO. Ele faz o mesmo com o PTT curto de uma prévia desta versão. Assim, os
  cinco trechos de TX da fábrica que testam o PF2 em 7 (`0x01E40DF6`, `0x01E43ECA`/`0x01E43EE8`, `0x01E46DCE` e
  `0x01E4795E`) não agem mais.

**O PTTB e o PTTC.** O PTT da fábrica lê o pino PA12 em cinco pontos, que já passam pelo `ptt_c` (v156, o PTT do
controle remoto).
- No tempo do longo, a `laterais_tecla` põe o bit 6 do `0x9046` (`b[0x14BF2]`, livre desde a v199).
- O `ptt_c` devolve a porta falsa apertada enquanto o bit 6 está posto.
- O `lateral_ptt` segura a tecla na `TECLA_PRESA` enquanto ela fica apertada, e tira o bit 5 leituras depois de
  soltar. A TX para, e a fábrica não vê a tecla.
- A ida do PTT passa pelo caminho do PTT do rádio, com o lado em evidência no `b[0x15383]` e sem a troca do PTTB de
  fábrica. Então:
  - o `gancho_tx_abc` escolhe a letra: o PTTB é o B e o PTTC é a C;
  - sem a C (no DUAL), o PTTC vai ao A;
  - com algum deles configurado, o PTT do rádio vai ao A;
  - com os dois configurados, o pino do PF2 diz qual tecla está segurada;
  - no SINGLE a dupla escuta está desligada e o gancho não roda: tudo transmite no lado da tela.
- A v201 mudou o terceiro e o quinto item ([seção 63](#63-o-ptt-do-rádio-no-tx-side-v201)).

**O QUICK ACCESS no tempo do menu.** A lista é um laço dentro da interface, e o laço do sinal (que apaga a luz e fecha
o menu, `0x01E46B14`) fica parado.
- O tique (`0x01E41954`) segue descendo o tempo do menu (`h[0x14C0A]`). O `TEMPO_MENU` (`0x01E484F8`) o recarrega com o
  MENU EXIT TIME (`b[0x14BCD]` × 50 + 50, em 0,1 s).
- A lista recarrega o tempo a cada tecla e sai com ele em 0, como o EXIT.
- Na saída, o `0x01E3951C` recarrega a luz, que apaga o BACKLIGHT TIME depois.
- Nas vagas (KEYS), o motor fecha o menu logo depois, com o tempo vencido.
- A v199 lia o tempo da luz em `h[0x14F80]`, o endereço que a seção 11 dava; o certo é `h[0x15380]` (o `0x01E3951C`
  grava `h[0x14680 + 1664 × 2]`).

**A TOOLS sem os passos no meio.**
- Com o pedido da TOOLS posto (o bit 5 do `0x9046`), o gancho do LCD (`remoto_envia`) não deixa nada passar: o menu
  fica parado enquanto os EXIT injetados o fecham.
- A ação desenha a tela dela inteira: o NOAA passa ao modo 11 em `0x01E4CABC`, e o SPECTRUM ao 20.
- Se o pedido desiste com a tela parada, a tela principal é redesenhada (`0x01E44812`).
- Pelo QUICK ACCESS, o pedido sai direto da tela principal (`ferr_pede`), sem abrir o menu.

**A entrada no menu sem o traço.** A ação que abre o menu chama `LIMPA(2)` (`0x01E4CBAE`: preto de 16 a 128 e o traço
branco em y 55) e só desenha o menu depois do bipe do OK. Logo antes do motor do menu, `0x01E3C7AA` desenha a bateria,
apaga de novo abaixo da barra (`LIMPA(5)`) e redesenha a tela (`0x01E3C132(1)`). O `gancho_limpa_volta`, que desde a
v114 pulava o primeiro só na volta da tela MESSAGES, pula sempre. A v203 achou o traço também no `LIMPA(5)`
([seção 65](#65-a-entrada-no-menu-sem-o-traço-a-ida-à-terceira-direta-e-o-no-tx-à-vista-v203)).

**O `pilha.py`.** O desmontado junta a cada rotina os dados que vêm depois dela (os textos do `.rodata`, sem símbolo).
Um byte desses lido como desvio para o começo do `laterais_tecla` virava chamada: o `rapido_exibe` aparecia com 784 B,
de 740. Agora cada rotina vai só até o tamanho dela no `.symtab` (STT_FUNC), e o pior do menu volta a 728 B.

**O UV-17L.** As laterais já tinham todas as funções em todas.
- O PTTB e o PTTC são a opção 12 dos longos. No `EV_LONGO`, o `radio_ptt_lateral` guarda a tecla, e o `radio_ptt`
  transmite até a tecla firme (`teclas_firme`) mudar.
- O `lado_tx` escolhe a letra com as mesmas regras.
- O QUICK ACCESS (a tela do overlay) fecha no MENU EXIT TIME, como o menu.

**Os testes.** O `tests/teste_laterais.py` roda as rotinas do `rapido.c`, do `remoto.c` e do `bancos.c` sobre uma
imitação da máquina de teclas. São 35 casos: o curto e o longo de cada função, o rebote, a troca direta de tecla, o
menu, o alarme, a TX, a trava, a luz, o PTTB e o PTTC (o toque rápido com a função do curto, nada antes do longo, até
soltar, também no menu), a letra no DUAL e no TRIPLE, e a passagem do PTT antigo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `c54238c11bbc95c787afc29c095ba03fdd4ed6d19b04611daf6dd88ec867a3ea`. Testado no PC: o build e as conferências
(o remendo da partida, `4u`), a pilha, os testes do firmware, do Tempra Link e dos dois drivers do CHIRP. No rádio,
nada.

## 63. O PTT do rádio no TX SIDE (v201)

O dono testou a v200 (04/12): com o PTTB ou o PTTC em alguma lateral, o PTT do rádio transmitia sempre no A. A regra
que ele pediu é a do TX SIDE para o PTT do rádio, com o A no lugar de toda vigia que não existe:

| | SINGLE | DUAL | TRIPLE |
|---|---|---|---|
| TX SIDE em OFF | a vigia em evidência | a vigia em evidência | a vigia em evidência |
| TX SIDE em A | A | A | A |
| TX SIDE em B | A | B | B |
| TX SIDE em C | A | A | C (a terceira sem canal: A) |
| PTTB segurado | A | B | B |
| PTTC segurado | A | A | C (a terceira sem canal: A) |

A v202 trocou o A pelo PTT do rádio na vigia que não existe ([seção 64](#64-o-fallback-no-ptt-do-rádio-e-o-multi-watch-v202)).

**A causa.** Sem a tecla segurada, o `ptt_lateral` (`remoto.c`) devolvia 1 com algum dos dois nas laterais, e o
`gancho_tx_abc` tomava o 1 por cima do TX SIDE: era a cópia do PTTB de fábrica, que manda o PTT do rádio ao A
(`0x01E43ECA`: com o PF2 em 7, `b[0x15383]` = o pino do PF2). Agora ele devolve 0 sem a tecla, e o gancho lê o TX SIDE.

**O gancho.** O `gancho_tx_abc` (`bancos.c`) toma a letra do PTTB ou do PTTC segurado, senão a do TX SIDE; com 0 (ou
acima de 3), devolve 0, e a ida do PTT fica no lado em evidência. Fora do TRIPLE, devolve 2 só para o B no DUAL, e 1
(o A) para o resto. No TRIPLE, a terceira sem canal (`terceira_de` = `0xFFFF`) devolve 1, e não mais 0.

**O TRIPLE WATCH em OFF.** A ida do PTT (`0x01E43E8A`) só lê o TX SIDE com o TDR em 1:

```
0x01E43F86  r0 = 1264              ; b[0x14B70], o TDR
0x01E43F8A  r0 = b[r4+r0] (u)
0x01E43F8E  if (r0 != 1) goto 46   ; para 0x01E43FC0, depois do bloco do TX SIDE
0x01E43F92  call gancho_tx_abc     ; v50: a leitura do TX SIDE
```

Com o TRIPLE WATCH (o item do TDR) em OFF no DUAL ou no TRIPLE, nem o TX SIDE nem o PTTB e o PTTC saíam na vigia
certa. O `if` vira nop (`80f81702` → `00000000`, nos `AJUSTES_REMENDOS` do `montar.py`; o `conferir.py` confere em
`4u`). O gancho escreve o r0 que o `if` testava. A troca de lados e a terceira não dependem da dupla escuta:
- o PTTB de fábrica já troca os lados com ela desligada: o trecho de `0x01E43EE8..0x01E43F82` não lê o TDR;
- o `0x01E3FDE4` (que o início da TX chama sempre) só devolve a sombra se a escuta estava no outro lado
  (`b[0x15378]` = 1);
- a volta da terceira (`gancho_tx_volta`) lê pelo `0x01E3FD9E` a sombra do lado em evidência (`0x15E58` do canal e
  `0x15EA4` do VFO), que a fábrica grava junto com a corrente sem olhar o TDR: o carregador de canal (`0x01E3A650`) e
  a digitação do VFO (`0x01E39FB6`, os 36 B de `0x15E80` para `0x15EA4`).

No SINGLE o TDR fica em 0, e agora o gancho roda: o A está sempre em evidência (v78), e só o rádio que liga no SINGLE
com o B em evidência troca para o A durante a TX.

**O UV-17L.** O `lado_tx` (`radio.c`) segue a mesma tabela: o PTTB e o PTTC segurados, senão o TX-A/B/C, e o lado em
evidência com OFF. No SINGLE só o A conta, e no DUAL não há a C. O TX SIDE dele já não dependia do TDR. No SINGLE do UV,
a tecla EXIT ainda troca o lado em evidência (no BJ, não desde a v78), e com o TX SIDE em OFF ele transmite no lado
mostrado.

**Os testes.** O `tests/teste_laterais.py` tem 38 casos. Os três novos são o TX SIDE com o PTTB e o PTTC nas laterais
no DUAL, no SINGLE e no TRIPLE, com a terceira sem canal. Rodando com o `bancos.c` e o `remoto.c` da v200, 8 falham.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `e132f9030c8ff71ef02fe7ccb670ecafe7023c53daac2bbc2a06cdcdaee3425f`. Testado no PC: o build e as conferências
(o remendo novo, `4u`), a pilha e os testes do firmware. No rádio, nada.

## 64. O fallback no PTT do rádio e o MULTI WATCH (v202)

O dono testou a v201 (04/12) e pediu duas mudanças: a vigia que não existe cai no PTT do rádio, e não mais no A; e o
TRIPLE WATCH vira MULTI WATCH, porque o item liga a escuta no DUAL e no TRIPLE.

| | SINGLE | DUAL | TRIPLE |
|---|---|---|---|
| TX SIDE em OFF | a vigia em evidência | a vigia em evidência | a vigia em evidência |
| TX SIDE em A | A | A | A |
| TX SIDE em B | a vigia em evidência | B | B (a terceira sem canal: a vigia em evidência) |
| TX SIDE em C | a vigia em evidência | a vigia em evidência | C (a terceira sem canal: a vigia em evidência) |
| PTTB segurado | o PTT do rádio | B | B (a terceira sem canal: o PTT do rádio) |
| PTTC segurado | o PTT do rádio | o PTT do rádio | C (a terceira sem canal: o PTT do rádio) |

"O PTT do rádio" é a linha do TX SIDE na mesma coluna. No SINGLE do BJ a vigia em evidência é sempre o A (v78).

**O gancho.** O `gancho_tx_abc` passa por um auxiliar, o `tx_lado(t, v)`, que devolve o lado da letra t (1 o A, 2 o B,
3 a terceira) ou 0 se a vista não tem essa vigia: no SINGLE só há o A, no DUAL não há a C, e a terceira sem canal
(`terceira_de` = `0xFFFF`) não vale. O gancho tenta a letra do PTTB ou do PTTC segurado, depois a do TX SIDE, e com 0
nas duas devolve 0, o lado em evidência. O registro do WATCH (14 B do chip de dados) é lido em toda ida do PTT, como na
v50.

**O nome.** O `nome_multi_watch` (`bancos.c`, no `RENOMES` e no `RAPIDA_NOMES` do `montar.py`) e a ordem da pasta
(`GRUPOS`): MULTI WATCH, TX SIDE e WATCH, a mesma de antes. Na letra grande do título do item aberto, MULTI WATCH cabe
(a prévia conferida com a cena do título longo). Das cenas da prévia, só a `42-menu-grupos-watch` mostra o nome, e
nenhuma foto da `docs/imagens` vem dela. Mudam junto o driver do CHIRP (o rótulo e os textos de ajuda), o Tempra Link (o
`gera_menu.py`, o `menu-bj8300.txt` e a tela do controle remoto em `tempralink/tela`, que desenha os nomes do `GRUPOS`)
e a wiki.

**O UV-17L.** O `lado_tx` (`radio.c`) segue a mesma tabela: a letra do PTTB ou do PTTC se a vista a tem, senão a do
TX-A/B/C se a vista a tem, senão o lado em evidência. O item vira MULTI WATCH (`ui_tela.c`), e mudam o menu do Tempra
Link, o driver do CHIRP, as READMEs e a tela 46 da prévia.

**Os testes.** O `tests/teste_laterais.py` segue com 38 casos, agora com a vigia que não existe caindo no PTT do rádio
no DUAL, no SINGLE e no TRIPLE (a terceira sem canal).

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `c8e65caf8233194d9298958c90dceafdebe76ef9576206c305612e2bed4f44f9`. Testado no PC: o build e as
conferências, a pilha, e os testes do firmware, do Tempra Link (com o layout) e do driver do CHIRP. No rádio, nada.

## 65. A entrada no menu sem o traço, a ida à terceira direta e o NO TX à vista (v203)

O dono testou a v202 (04/12) e achou três coisas.

**A entrada no menu.** Pelo OK, nos vigias, a tela preta com o traço ainda aparecia antes do menu. A v200 tirou o
`LIMPA(2)` de `0x01E4CBAE`, mas a seção 62 leu errado o `LIMPA(5)` do `0x01E3C7AA`, que a entrada chama logo antes do
motor do menu: o caso 5 do `tbb` de `0x01E3ACBA` (`0x01E3ACFC`) pinta de preto de 16 a 55 e de 56 a 128, e o traço
branco em y 55, como o 2. No modo do menu, o redesenho que vem depois (`0x01E3C132(1)`, o `b_tela`) não desenha nada, e
o traço ficava até o motor do menu desenhar.
- Os chamadores do `0x01E3C7AA` são as quatro entradas de menu: `0x01E4CC04` (a do OK), `0x01E49070`, `0x01E4B408` (a
  dos menus rápidos) e `0x01E4C3D4`. Todas põem o modo de tela em 1 e seguem para o motor do menu, e cada uma começa
  por um `LIMPA(2)` (`0x01E4CBAE`, `0x01E49004`, `0x01E4B3BE` e `0x01E4C392`).
- O `LIMPA(5)` (`0x01E3C7B4`) e os três `LIMPA(2)` que faltavam passam pelo `gancho_limpa_volta`, que não faz nada.
- O menu se desenha inteiro pela tela B (o `telas_modo` só olha o modo): na janela de pasta, o título pinta de baixo
  da barra até o fim; no item aberto, o resumo, o título e as três linhas cobrem de 16 a 128.
- O QUICK ACCESS não piscava porque não passa pelo `0x01E3C7AA`.

**A ida à terceira.** Com o A em evidência e a TX na C (o TX SIDE em C ou o PTTC), o `gancho_tx_abc` põe o lado B em
evidência pela troca de fábrica (`0x01E40E52`, que redesenha no fim por `0x01E3C290`), e o `gancho_tx_desarma` desenha a
C depois: a tela ia do A ao B e do B à C. Agora a troca corre com o bit 4 da marca (`TX_CALA` em `b[0x15384]`; a troca
de fábrica não lê nem escreve esse byte), e o `b_tela` não desenha com ele. A tela vai do A direto à C. A volta já era
um passo só: a C sai do lado B sem redesenho, e a troca ao A redesenha.

**O NO TX à vista.** Na TX recusada (o canal sem TX, como o da aviação), o início da TX (`0x01E4118C..0x01E411CC`) liga
o aviso (`0x01E40DC0(1)`), desfazia a troca na hora (`0x01E411AE`), zerava a marca (`0x01E411B2`) e põe o estado de TX
(`b[0x1533C]`) em 2.
- Com o 2, o laço do sinal só chama o aviso com 0 (`0x01E4676E`), que cala o aviso e zera o estado quando o PTT solta
  (`0x01E40E2A`; o PTT lido pelo `ptt_c` em `0x01E40DEA`: o do rádio, o do remoto e o das laterais).
- A ida do PTT não roda com o 2 (`0x01E43EB8`), e a interface ignora as teclas (`0x01E4B8DC`).
- Agora a destroca e o zerar viram nops (8 B, nos `AJUSTES_REMENDOS`), e a chamada de `0x01E4676E` passa pelo
  `gancho_tx_recusada`: depois do aviso, com o estado em 0 e a marca posta, ele desfaz a troca pelo `gancho_tx_volta`,
  como o fim da TX, e zera a marca.
- O lado da TX (e a etiqueta da terceira, que lê a marca) fica à vista com o aviso até o PTT soltar.
- A outra saída do laço com o PTT solto (`0x01E46E76`) é a do corte da TX, que já passou pelo fim da TX.

**O UV-17L.** O UV não troca o lado em evidência para transmitir: o medidor do lado da TX fica vermelho, e a recusa
mostra NO TX na barra até o PTT soltar. A entrada no menu dele é desenho nosso, sem a limpeza de fábrica. Os três itens
não valem lá.

**Os testes.** O `tests/teste_laterais.py` tem 40 casos. Os dois novos conferem o `TX_CALA` durante a troca e o
`gancho_tx_recusada`: o lado fica com o PTT apertado e volta uma vez quando ele solta.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `25dc8ec1b303d037fcde815845f1a4a79111bdc2a520111e1d47a96eca6192a2`. Testado no PC: o build e as
conferências (os cinco sítios novos em `4r` e o remendo em `4u`), a pilha (o laço do sinal segue em 620 B), e os testes
do firmware, do Tempra Link (refeito, porque o `tela.c` mudou) e do driver do CHIRP. No rádio, nada.

## 66. O RX WAKE (v204)

O dono pediu um item na pasta WATCH: em ON, a tela apagada acende com um RX, como de fábrica; em OFF, ela fica apagada
(o LED verde mostra o RX) até uma tecla, o PTT incluído, a acender. Com a tela acesa, ela fica acesa durante o RX e
depois apaga no BACKLIGHT TIME, nos dois casos. O tempo da luz não muda.

**Onde o RX acende a luz.** A luz pelo ABR (`0x01E3951C`) recarrega `h[0x15380]` e chama `0x01E394D6(1)`.
- Dos chamadores dela, o único do RX é a abertura dele no laço do sinal, `0x01E47E02`, logo antes de o estado da
  recepção (`b[0x15367]`) ir a 4.
- Os outros são a tecla (`0x01E46538`), a ida do PTT (`0x01E43FC0`), a partida, o set do ABR, duas caixas de aviso
  (`0x01E41654`, `0x01E4334E`) e o espectro (`0x01E4A7FE`, `0x01E4AF9E`).
- O fim do RX não acende. O laço só apaga fora do estado 4 (`0x01E4655A`), e é isso que segura a luz acesa durante o
  RX.
- Do nosso código, só o SCAN LAMP (`busca_parou`) acende a tela por um sinal. Ele é um ajuste próprio e fica como está.

**O gancho.** A chamada de `0x01E47E02` passa pelo `gancho_rx_luz` (`ajustes.c`), que acende pelo ABR como antes, a
não ser com o RX WAKE em OFF e a luz apagada (`b[0x15386]` em 0). Com a tela acesa, o tempo recarrega como antes.

**O ajuste.** O bit 3 do byte 9 do registro dos ajustes novos (`0xDC000`, as flags da busca: o bit 1 é o SCAN LAMP e o
2 o STOP BEEP) guarda o OFF, e o registro zerado, ou sem marca, vale ON, como a fábrica. O item vai na pasta WATCH
(`GRUPOS`: MULTI WATCH, RX WAKE, TX SIDE e WATCH), com o molde do TDR, a lista OFF/ON e o get e o set no `ajustes.c`
(`rx_luz_le`, `rx_luz_grava`). O TX SIDE passa a ser o item 3 da pasta, e a foto `tela-menu-txabc.png` foi refeita.

**O CHIRP e o Tempra Link.** O driver mostra o RX WAKE em VFO A/B/C Channel, logo depois do MULTI WATCH (o
`_flag_setting` ganhou o bit que vale OFF), e o `menu-bj8300.txt` o leva (`DC009/08`: 08 OFF, 00 ON).

**O UV-17L.**
- A opção `RX_LUZ` entra no fim da lista, com ON de fábrica: os ajustes gravados antes dela têm 0xFF ali e caem no
  padrão. O item vai na pasta WATCH.
- O laço principal acendia a luz a cada mudança do rádio com o squelch aberto. Agora só acende com o RX WAKE em ON ou a
  luz já acesa.
- O PTT recusado passa a acender a tela, como no BJ: antes, só o que transmitia acendia.
- O menu do Tempra Link, a tabela do CHIRP (o byte 56 dos ajustes) e a tela 46 da prévia foram refeitos.

**Os testes.** O `teste_clonagem.py` confere o bit pelo cabo: ON com o registro de antes, e o OFF grava o bit 3 sem
mexer no SCAN LAMP e lê de volta. O `teste_chirp_real.py` confere a ordem na pasta, e os testes dos dois Tempra Link, o
item e a contagem.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`. Testado no PC: o build e as
conferências (o sítio novo em `4r`), a pilha, e os testes do firmware, dos dois Tempra Link e dos dois drivers. No
rádio, nada.

## 67. As laterais com a tela apagada e o bipe do QUICK ACCESS (v205)

O dono pediu duas coisas: com a tela apagada, o primeiro toque numa lateral só a acende, como nas teclas da frente, e o
segundo age; e o QUICK ACCESS bipa com o KEY BEEP ligado, na lista e nas vagas.

**A tela apagada.** O leitor de fábrica (`0x01E464E4`) descarta com o bipe 0 o evento de 16 em diante que chega com a luz
(`b[0x15386]`) apagada, e termina todo evento de tecla com a luz pelo ABR (`0x01E3951C`, em `0x01E46538`) e a saída da
economia de bateria (`0x01E39EE4`, em `0x01E4653C`). Desde a v200 a `laterais_tecla` toma as laterais antes dele e punha o
evento direto na fila, sem nenhum dos dois. Agora ela faz o mesmo: com a luz apagada, acende, bipa e para ali, em todas as
funções, no curto e no longo; com a luz acesa, age e recarrega o tempo. O PTTB e o PTTC transmitem de primeira, como o PTT.

**O bipe, de fábrica.**
- `0x01E38B4C` só põe o som na fila: `b[0x14924]` ativa, `[+1]` tocando, `[+2]` quantos, `[+3]` o som (134 + n). Ele
  respeita o KEY BEEP (`b[0x14B72]`), a TX e o alarme.
- `0x01E405E2`, que a interface chama, serve a fila. Para começar, desliga o receptor (o reg `0x30` em 0) e chama o
  `tone_play` (`0x01E405AE`). Com a fila vazia, fecha: religa o receptor e põe 8 em `b[0x1534F]`, a espera do squelch.
- O fim do som chega por mensagem à tarefa que o começou: uma do decodificador (o tratador que `0x01E2F256` registra,
  chamado só em `0x01E306B0`) e outra do item da lista do tocador (o `[28]` dele).
- O tocador é o `[0x14098]`: `[+8]` o arquivo, que começa pelo decodificador, e `[+16]` o item. O `b[94]` do decodificador
  é o estado (os cinco valores, abaixo). `0x01E402AC` para o som e devolve tudo; é a que o `tone_play` chama quando uma tecla
  corta o bipe da outra.

**Por que a tela era muda.** O QUICK ACCESS roda dentro da interface e a segura até sair. Um bipe ficaria na fila; e, só
servindo a fila, a mensagem do fim não seria lida, e o receptor ficaria desligado até a tela fechar.

**A correção** (`rapido.c`). A cada volta da tela, o `som_passo` serve a fila e, quando o decodificador acaba, fecha o som
com a parada de fábrica. As duas mensagens não saem, para não encher a fila da tarefa: a chamada de `0x01E306B0` passa pelo
`gancho_som_fim`, que com a tela aberta (o `INJETA` em 127) registra nenhum tratador, e o item fica sem a rotina do fim.
Depois de cada som o alto-falante segue o squelch de novo, e um som que não acabe em 0,5 s é fechado à força. A tela só
volta com o som fechado.

**O bipe chiado (v209).** Até a v208 o dono ouvia ali um chiado estourado, e não o bipe do menu. O `som_passo` fechava o som
quando o `b[94]` deixava de ser 1, e o 1 não é "tocando". O laço da tarefa do decodificador (`0x51A6`, na RAM) mostra o ciclo:

| `b[94]` | O que é | Quem põe |
|---|---|---|
| 1 | gerando amostras | o começo (`0x01E2F26C`) e o laço, ao retomar (`0x5324`) |
| 3 | a saída encheu: espera ela esvaziar, que é quase o som todo | a escrita na saída (`0x5394`) |
| 4 | a saída esvaziou | `0x516E`; o laço o põe em 1 |
| 5 | parado por outro som | `0x01E2F3A8` |
| 2 | acabou: sai a mensagem do fim | o laço (`0x534A`), ou a leitura do arquivo (`0x01E2F3BA`) |

Assim a tela cortava o som na primeira volta em que a saída estava cheia, no meio da onda, em vez de tocar os 38 a 106 ms do
bipe. Agora ela só fecha no 2, o mesmo momento da mensagem de fábrica, e na mesma ordem: o som para, e depois o amplificador
solta. O `teste_rapido.py` imitava o decodificador parado no 1 até o fim, e por isso não viu; agora faz o ciclo, com a duração
de cada `.sin`, e reprova o som cortado.

Os sons são os do menu: 6 o OK, o número e a abertura; 1 e 2 as setas; 2 o EXIT que volta e 3 o que fecha; 0 a tecla sem
função. A seta segurada bipa só no começo. Na volta de uma pasta, o bipe da saída fica com a fábrica (`0x01E4D59A`). A
SIGNAL INFO, a WATERFALL, a MESSAGES e o SSTV continuam mudos: o bipe desliga o receptor, que é o que elas medem.

**O UV-17L** tinha os dois. A `lateral` (`main.c`) agia no primeiro toque com a luz apagada, e o bipe ficava fora de toda
tela do overlay; agora só fica fora das que medem.

**Os scripts.** O `crc16` do `jlfw.py` passa ao `binascii.crc_hqx`, a mesma conta em C, e a cifra guarda as sequências das
chaves. O build cai de 3 min 50 s para cerca de 1 min, com o `.anc` igual byte a byte.

**Os testes.** O `teste_rapido.py`, novo, roda a tela sobre uma imitação da fila e do decodificador (20 casos, com o
decodificador que nunca acaba). O `teste_laterais.py` ganha quatro casos, com as dez funções no curto e no longo. No UV, o
`teste_lateral.c`.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `e5296b32db6164ced686cef993727db49bbbd2dbe81f85f77918e1b974bcc586`. Testado no PC: o build e as conferências (o
sítio novo em `4r`), a pilha e os testes. No rádio, nada.

## 68. A pasta STYLE: a cor trocada na saída (v206)

**Num ponto só.** Tudo o que o firmware desenha passa pelo buffer da janela de pintura antes de ir ao LCD. O `estilo_pinta()`
(`tela.c`), chamado pelo `remoto_envia()`, troca ali as cores do tema, e nenhuma tela precisa saber do estilo. Com tudo de
fábrica ele volta na primeira linha.

**As cores que mudam** são as 16 da família do verde (`tema_verde`), trocadas pela de mesmo lugar na linha do tema
(`tema_cores`). A frequência em destaque e os segmentos da barra S usam cores próprias, um passo ao lado das de antes
(`COR_FREQ` 0xFFDF em vez de 0xFFFF, `COR_MED_*`), para o FREQ COLOR e o S-METER as acharem sem mexer no resto do que é branco,
verde ou vermelho. O NIGHT não usa tabela: a claridade da cor vira o vermelho.

**O controle remoto** manda o buffer depois da troca, e o retrato da tela (seção do controle remoto) leva o byte do estilo:
o Tempra Link desenha com o mesmo código e a mesma cor.

**Onde fica:** um byte do registro `XTR1` (0xDC017: bits 2:0 o THEME, 4:3 o FREQ COLOR, 6:5 o S-METER), com a cópia em
0xD4AB. Um valor gravado por versão mais velha (0xFF) conta como o de fábrica. Quando o cabo grava o byte, a tela principal
se redesenha inteira, para não ficar metade em cada cor.

**As vagas do QUICK ACCESS** guardam o número do destino. A STYLE entrou no meio da lista do menu, mas no registro ela é a
27, no fim: as vagas gravadas antes continuam apontando para o mesmo lugar.

## 69. O SYSTEM > KEYPAD: o teclado do KSUN HF123D (v207)

**O rádio.** O KSUN HF123D é um BJ-8300 com duas teclas a mais na frente. O `HF123D_V0.09_260126.anc` dele abre com a mesma
chave do chip, a varredura da matriz é a mesma (`0x01E434F0` nele, `0x01E43D50` no V0.12 do BJ), com os mesmos pinos, e as duas
teclas estão em posições que a matriz do BJ (`0x01E60DD4`, 5 colunas de 16 B) deixa em 0xFF: a A/B na coluna 0, linha 0, e a
VFO/MR na coluna 1, linha 3 (`0x01E60DF0`).

**As duas teclas.** O `montar.py` põe nelas os códigos crus 18 e 19. As tabelas de fábrica têm 18 entradas (0 a 17), uma colada
na outra, e um 18 leria a seguinte: por isso os dois param no `laterais_tecla` (`rapido.c`), que os trata como laterais de função
fixa, e com o KEYPAD em BJ-8300 não fazem nada. O remoto os aceita do PC também só com o KEYPAD em HF123D.

**As outras teclas.** As ações de cada evento são as mesmas nos dois firmwares; o que muda é o evento que cada tecla põe na
fila. O `ksun_evento`, no lugar da chamada de `0x01E4651E`, troca o evento com o KEYPAD em HF123D, fora do menu e da TX:

| Tecla | Evento do BJ | Vira |
|---|---|---|
| OK segurado | 31, VFO/canal | nenhum |
| EXIT, na tela principal e sem dígitos | 18, troca a vigia | 34, só o bipe |
| 1 segurado | 36, o espectro | 28, a busca |
| 0 segurado | 33, o QUICK ACCESS | 7, o rádio FM |
| \* segurado | 28, a busca | 34, só o bipe |

**A troca da vigia** é o evento 30, que no BJ não tem ação: a entrada dele na tabela de saltos (`0x01E4BE62`) passa a apontar
para a troca que o EXIT já fazia, com o SINGLE, o DUAL e o TRIPLE.

**Onde fica:** o byte 24 do registro `XTR1` (0xDC018: 0 o BJ-8300, 1 o HF123D), com a cópia nos 4 bits de cima de 0xD4A9. Um valor
fora disso conta como BJ-8300.

**A pergunta** ao trocar usa a janela e o laço do QUICK ACCESS (`RAPIDO_AVISO`), só quando o valor muda. A decisão da função
de cada tecla ficou numa rotina à parte (`tecla_funcao`): embutida, levava a pilha da interface a 748 B, e o limite é 740.

**No Tempra Link,** o retrato da tela já leva o 0xD4A9, e o `tela_bj_teclado()` (`tela_pc.c`) o lê: é assim que o controle
remoto sabe que teclado mostrar.

## 70. A WATERFALL aos pedaços (v208)

**O relógio de fábrica anda de 2 em 2.** O `ESPERA_2MS(n)` (`0x01E36286`) espera o contador passar de `2n`, e ele só muda a
cada 2 ms: a espera real fica entre `2n − 2` e `2n`. Um `ESPERA_2MS(1)` pode voltar quase na hora, e o `ESPERA_2MS(3)` de
antes dava de 4 a 6 ms. A v208 usa o `(2)`, de 2 a 4 ms.

**Os acessos ao chip.** O `sintoniza()` faz 5 por ponto. O 0x30 não muda durante a tela (o `MODO_AM`, `0x01E440C4`, só grava o
0x31, o 0x42, o 0x2A e o 0x2B), então basta lê-lo na entrada; e o 0x39, a metade alta da frequência, só muda ao cruzar
um múltiplo de 655,36 kHz. Sobram 4 por ponto, com a leitura do RSSI.

**A tela tem três pinturas** (`telas.c`): a inteira, nas teclas; `tela_cascata_pontos`, uma janela de 16 × 20 px com 8 pontos do
espectro; e `tela_cascata_linhas`, a cascata em duas janelas de 29 linhas, no fim da passada. As três usam as mesmas rotinas,
e o `tests/teste_cascata.py` confere que o resultado é igual pixel por pixel.

**Uma armadilha:** todo `janela_b()` tem de abrir com `COR_FUNDO`. Com outra cor em um só lugar, ela deixa de ser constante
dentro dele, e a pilha da tela principal passa em 8 B do limite de fábrica (748 de 740). O `scripts/pilha.py` pega.

## 71. O firmware de fábrica do KSUN HF123D (V0.09)

O `firmware/original/HF123D_V0.09_260126.anc` (4.088.384 B, sha256 `b3f9c925…`) comparado ao `BJ8300_V0.12.anc`, para o Tempra
Link o reconhecer e o gravar:

| | BJ-8300 V0.12 | HF123D V0.09 |
|---|---|---|
| Tamanho do `.anc` | 4.063.840 B | 4.088.384 B |
| Chip e chave | AC695X, 0xC70F | iguais |
| Imagens | 6 | 6, todas com os CRCs certos |
| O que vem antes do app (o uboot e a configuração dele) | – | idêntico, byte a byte |
| O carregador (`ota.bin`) | – | idêntico |
| Marca do hardware no `app.bin` | `V01T32` | `V01T32` |
| Texto da versão no `app.bin` | 0x5FC10 | 0x5E012 |
| `SUPPORTED_LIST` do `isd_config.ini` | A, B, D, E, F, G | A, B, D, E |

**A partida é a mesma,** e por isso o modo UPDATE e a gravação também são. O código do protocolo do cabo é o mesmo, 0x176 bytes
adiante; não foi provado se o HF123D se identifica pelo cabo com os mesmos bytes do BJ-8300. Por isso a documentação manda
gravar o TEMPRA nele pelo **Baixar e gravar**, que não depende de o rádio se identificar.

**O de fábrica de cada um é só dele.** O V0.09 não lista as revisões F e G do chip, que o V0.12 lista. O TEMPRA parte do V0.12 e
já rodou num HF123D.

**No Tempra Link** (`GravadorBJ.pas`, `FABRICAS`), o tamanho diz de qual rádio é: os 24.544 B a mais do HF123D não são um
múltiplo do passo de 24.576 B com que o arquivo TEMPRA cresce, e as duas famílias não se confundem. Com esse tamanho, a versão
tem de ser `V0.09`, ou o arquivo é recusado.

## 72. O manipulador de Morse, o BJ-7800 e a conversa pelo Bluetooth (v210)

O manipulador e o envio de um texto em Morse pelo Bluetooth são do Hazok652 (PR 6). A v210 corrige o que eles quebravam na V4.7T
e junta o BJ-7800, as mensagens enviadas no histórico e a conversa de Morse e APRS no Tempra Link. Tudo aqui foi lido no código e
testado no PC: **nada rodou em rádio ainda**.

### O manipulador

**As palhetas** são o PTT (`PA12`, o ponto) e o PF2 (o traço), lidos direto das portas (`keyer_read_paddles`, `remoto.c`), sem a
espera que o PTT de voz tem. Elas só valem na tela principal, sem alarme e sem a lanterna acesa (`keyer_active`, `mensagem.c`). O
autômato iâmbico é o `iambic.h`, nos modos A e B, e o laço é o `keyer_play`: ele olha as palhetas a cada 2 ms e só aceita uma
mudança que se repete em duas leituras.

- **O treino (TX QSK em OFF):** o chip continua em RX, e o tom sai pelo caminho do bipe local: o `0x30` sem o PA, o microfone e o
  DSP de TX, e o tom 1 na saída de áudio. No fim, os seis registradores mudados voltam.
- **FM TONE:** o rádio transmite pelo mesmo caminho do SEND (a TX armada pelo `ESTADO_MSG`, e o conteúdo no gancho do fim dela,
  `gancho_fim_tx`). A portadora fica no ar entre os elementos e cai um ponto e 300 ms depois do último.
- **CW:** a portadora liga e desliga. O bias do PA (`0x01E44526`) sobe e desce em 6 passos de 2 ms (`keyer_ramp`), e o bit 3 do
  `0x30`, que é o PA do chip, só fica ligado durante o elemento. O desvio do `0x40` vai a zero, o áudio de TX fica mudo (bit 15 do
  `0x50`), e o scramble e o subtom saem. A 48 ms por ponto, o limite é de 25 WPM. No fim não há roger nem cauda.
- **O limite de tempo** é o do TX TIMEOUT, e 60 s com ele em OFF.

**Onde ficam os ajustes.** O TX KEYER e o TX QSK só existem na RAM (`0xD4BC`): a partida, o RESET e os ajustes pelo cabo os desligam.
O TX REVERSE, o TX MODE e o QSK DELAY moram nos bytes 26, 27 e 28 do registro `XTR1` (`0xDC01A` a `0xDC01C`), que eram zero.

**A chave do CW.** O `KEYER_COM_CW`, no `iambic.h`, tira o CW do menu e ignora o que estiver gravado: serve para lançar uma versão
antes de o sinal ser medido. **O que falta medir**, numa carga de 50 Ω e com atenuador: a portadora que sobra entre os elementos,
com o sintetizador ligado e o PA desligado; o espalhamento da subida e da descida; a frequência no começo de cada elemento; e a
potência e o calor, contra o FM na mesma potência.

### O que o PR quebrava

| O que acontecia com o manipulador ligado | Como ficou |
|---|---|
| O PTT apertado no menu ou no SPECTRUM abria uma TX curta de voz, com o roger, até no treino: o `ptt_c` só mentia na tela principal | A ida da TX de fábrica pergunta se o PTT é palheta (`gancho_ida_abc`, `gancho_ida_voz`): fora da principal ele fecha a tela, como antes, e a voz não vai ao ar. O VOX também não (`gancho_vox`) |
| O PF3 ligava o QSK com a tela apagada ou o teclado travado, porque o manipulador o tratava antes da regra das laterais | O QSK virou uma função das laterais (`LAT_QSK`, `rapido.c`): o primeiro toque só acende a tela, e a trava só deixa o bipe |
| O PTT e o PF2 não paravam o alarme, e o PF2 não apagava a lanterna | Com um dos dois ligado, o `keyer_active` dá a vez à função de sempre |
| O RESET e os ajustes pelo cabo desligavam só o QSK | Desligam os dois (`keyer_desliga`) |
| O KEYPAD, em `0xD4A9`, perdia 3 dos 4 bits, e o Tempra Link lia um HF123D num BJ-8300 | O byte volta a ser do SQL e do KEYPAD; os bits do manipulador foram para o `0xD4BC` |
| A etiqueta do manipulador empurrava os ícones por cima da tensão | Ela toma o lugar da VOX, da MO e da nota do DTMF, que não valem com ele (`barra_etiquetas`, `tela.c`) |

**O TX SIDE nos envios.** O SEND do Morse e o do APRS chamavam o início da TX direto, sem passar pela troca de vigia que a ida do PTT
faz (`0x01E43F92` a `0x01E43FBC`), e saíam sempre no lado em evidência. O `tx_side` (`mensagem.c`) faz o que ela faz, nos envios e
no manipulador: fecha o menu, pergunta ao `gancho_tx_abc` e troca de lado, e o fim da TX destroca. O ack automático do APRS é a
exceção: sai no lado que recebeu.

### O BJ-7800

O `firmware/original/BJ7800_CN_EN_V0.17_20251126.anc` (sha256 `1509800a…`) abre com a mesma chave, com os CRCs certos:

| | BJ-8300 V0.12 | HF123D V0.09 | BJ-7800 V0.17 |
|---|---|---|---|
| Tamanho do `.anc` | 4.063.840 B | 4.088.384 B | 4.014.656 B |
| Chip e chave | AC695X, 0xC70F | iguais | iguais |
| Texto da versão no `app.bin` | 0x5FC10 | 0x5E012 | 0x5E0D4 |

**Pelo código, o circuito é o mesmo** dos outros dois: os 34 pinos, a varredura do teclado, o envio à tela, o PA e a leitura do chip
são iguais. O modo UPDATE também: a partida lê as mesmas três portas, com a mesma lógica (`0x01E54FB4` nele, `0x01E56BB6` no BJ-8300).
As teclas são as do KSUN HF123D ([seção 69](#69-o-system--keypad-o-teclado-do-ksun-hf123d-v207)), com os mesmos eventos,
mais a **BAND**, na coluna 0, linha 1 da matriz (`0x01E60DD8`, em 0xFF no BJ-8300).

**A BAND** põe o evento 26 no toque e o 12, o NOAA, segurada. No V0.17 o toque é a rotina `0x01E4B064`, que o V0.12 não tem: em VFO,
pula entre sete faixas e volta à última frequência usada em cada uma. O `banda.c` faz o mesmo com código nosso:

- **As faixas** acabam em 32, 108, 136, 200, 300 e 400 MHz, e na primeira vez abrem em 27,000, 54,025, 118,050, 144,125, 220,025,
  350,025 e 462,5625 MHz.
- **A memória** é um registro de 678 B no setor `0xF1000`, livre até aqui: os 32 B do VFO (a frequência, os tons, a potência e o passo)
  de cada faixa, para o A, o B e a C. A de fábrica grava a cada mudança de frequência; a nossa, só quando o VFO sai da faixa, e só com
  a BAND em uso (a tecla do BJ-7800, ou uma lateral com ela).
- **O evento 26** no BJ-8300 só bipava. A entrada dele no `tbh` da tela principal (`0x01E4BE5A`) alcança só o código de fábrica, então o
  desvio (`tecla_banda`) mora numa área morta dele.

O KEYPAD guarda o 2 no byte 24 do `XTR1`, e a BAND também é uma função das quatro laterais, nos três rádios (o valor 12, e o 3 no PF3
LONG). **No Tempra Link**, o tamanho do arquivo diz de qual rádio é o de fábrica, como na [seção 71](#71-o-firmware-de-fábrica-do-ksun-hf123d-v009).

### As mensagens enviadas no histórico

O registro de 128 B do histórico tem um byte que dizia se a mensagem era para o meu indicativo (âmbar). O valor 2 nele é a **enviada**,
que a tela mostra em ciano. Ela só é gravada se a mensagem foi inteira ao ar, e depois de a portadora cair (`guarda_enviada`). No APRS o
texto é `TO DESTINO: texto`, com o número da mensagem no campo do ack, com que o Tempra Link casa a confirmação.

**O eco.** Um digipeater repete a própria mensagem, e ela voltava como recebida. O `eco` compara o quadro com as enviadas dos últimos 30 s,
entre os 8 registros mais novos: se começa pelo meu indicativo e acaba no mesmo texto, ele não entra. A comparação só vale para quadro
**repetido** (`repetido`): o que tem o bit 7 de um digipeater marcado no caminho, ou o que um igate reenvia dentro de outro, com o `}` na
frente. O mesmo texto ouvido direto, de outro rádio com o mesmo indicativo, entra como recebido.

**Voltando à V4.7T,** o histórico continua válido, com as enviadas em âmbar, e os ajustes também: provado no PC, com o código das duas
versões sobre o mesmo registro. Muda só o que ela não conhece: o KEYPAD em BJ-7800 vira BJ-8300, e uma lateral em BAND fica sem função.

### A conversa pelo Bluetooth

O histórico da tela MESSAGES, lido pelo Tempra Link, e o envio de um texto. Só pelo Bluetooth: transmitir com o cabo ligado derruba o
USB. Cada quadro tem até 20 bytes, e acaba na soma dos anteriores (`morse_ble.c`):

| Quadro | Quem manda | O que é |
|---|---|---|
| `~M` id, deslocamento, tamanho, 14 de dados | app | um pedaço do texto. O bit 7 do deslocamento marca o último; o do tamanho, o APRS, com os 9 do TO na frente. Deslocamento 255 com tamanho 0 cancela |
| `~m` id, estado | rádio | 1 aceito, 2 transmitido, 3 ocupado, 4 parado, 5 texto inválido, 6 sem o indicativo |
| `~H` pedido, geração, lugar, 0 | app | o que se quer (1 a do Morse, 2 abrir a tela, 4 fechar, 8 desde o começo) e o último registro que ele tem |
| `~h` lugar, geração, deslocamento, 14 do registro | rádio | o registro seguinte, em até 9 pedaços |
| `~k` estado, geração, lugar | rádio | nada de novo: 1 a do Morse, 2 aberta, 4 chegando uma mensagem, 8 sem histórico, 16 a tela vai abrir sozinha |

- **Quem responde é o laço da tela,** entre uma leitura e outra do chip; o tratador do Bluetooth só guarda o pedido. No APRS, ele fica
  calado por 2 s depois de cada sync, para não atrasar a leitura de um pacote.
- **A geração** é a do setor do histórico, que anda a cada volta do anel e no apagar: é por ela que o app sabe que ele recomeçou.
- **Abrir a tela** com o menu, a busca ou outra tela aberta fecha o que estiver aberto e segue pelo caminho da volta sozinha
  (os OK injetados), que agora também acende a luz e passa pela trava. **Um envio** com a tela aberta sai dela, vai ao ar e volta.
- **Se a ligação cai,** a tela fica aberta no rádio, recebendo: o EXIT a fecha.

**As palhetas do app** vão no pedido do controle remoto (`~R`), nos dois últimos bytes: `K` e os bits (0 e 1 as palhetas, 2 e 3 o modo,
4 o QSK, 5 o invertido, 6 ligado). O bit 7 do lado em evidência, na resposta, diz ao app que o firmware as entende.

### O TX TIMEOUT de fábrica

Uma diferença do V0.12, achada ao conferir o limite do manipulador: o menu escreve o valor vezes 15 (`0x01E395FE`: 15S, 30S... 75S), mas o
passo 1 da TX arma a contagem com o valor vezes 300 (`0x01E46D04`), e quem a desconta é o tique de 2 ms, uma vez a cada 50 (`0x01E417B4`,
registrado em `0x01E56CFC`): 30 s por passo, o dobro do que está escrito. O dono viu no rádio, em 30/12, que com 15S ele não cortava em 15 s,
e no emulador o V0.12 e a V4.7T cortam em 30,0 s com 15S e em 60,0 s com 30S. **A v213 o corrigiu**
([seção 74](#74-o-que-o-dono-achou-no-rádio-em-3012-v213)). O manipulador e os envios do app seguem a contagem, como o PTT.

### O que os testes cobrem

`teste_manipulador.py` (as palhetas, o PTT, o PF3, o VOX, o alarme e a lanterna, no código do firmware), `teste_banda.py`,
`teste_conversa.py` e o `tests/radio_dll.py`: o `mensagem.c` e o `morse_ble.c` compilados numa DLL, com que o teste do Tempra Link conversa
pelo mesmo controle remoto que usa com o rádio.

## 73. A soltura que a fábrica tem de ver: o tom na TX e o MONITOR (v211)

No PR 6, o Hazok652 corrigiu (`a26749c`) o PF3 que, apertado transmitindo, deixava o tom no ar depois de solto. O defeito era nosso, da v200
(a V4.6T). Procurando o que mais perdia a soltura de uma tecla, apareceram outros dois: um da própria fábrica e o do MONITOR.

**Na TX, a fábrica** põe um evento já no aperto da tecla, e outro ao soltar, com o bit 7 no primeiro byte:
- O PF3 liga o tom do TONE BURST (`0x01E4BC64`: o valor de `b[0x14B8A]`, para 1000, 1450, 1750 ou 2100 Hz), e as teclas da frente, os tons do
  DTMF. A rotina é a mesma (`0x01E48484`), e deixa `b[0x15382]` em 1.
- Só o evento com o bit 7 desliga o tom (`0x01E4B8FE`), e a TX não acaba com ele ligado: o passo 3 (`0x01E46D7E`) espera essa marca sair, mesmo
  com o PTT solto.

**Quem perdia a soltura:**
- **O PF3, da v200 à v210.** A `laterais_tecla` a tomava para a função da lateral. Agora, com a TX no ar, o PF3 fica com a fábrica
  (`tecla_funcao`), qualquer que seja a função dele.
- **O 1 do teclado, já na V0.12** (e, com os mesmos bytes, no KSUN HF123D V0.09 e no BJ-7800 V0.17): o evento de soltar dele sai igual ao de
  apertar (`0x01E463B6`).
- **As outras teclas da frente, também de fábrica:** se a luz apaga ou a trava entra com a tecla apertada (`0x01E464EC`), ou se ela solta no
  instante em que o PTT entra.

**A guarda.** Em vez de um conserto por caminho, a `lateral_ptt` põe o evento de soltar (`0x80`, 5) quando o tom está ligado e não há tecla
aceita (`b[0x7030]` = 255). No uso normal a fábrica já o desligou, e a guarda não tem o que fazer; um evento desses a mais também não muda nada.

**O MONITOR segurado.** De fábrica, o PF3 segurado abre o MO com o evento 5 (`0x01E4532C`: `b[0x15370]` em 1 e o modo 5), e a soltura depois do
longo põe o 6 (`0x01E46404`), que o fecha (`0x01E4BDFE`, pela rotina `0x01E40D68`). Com a soltura tomada desde a v200, ele ficava aberto até
segurar de novo, o EXIT ou o PTT. Agora a `laterais_tecla` marca o bit 7 da tecla presa (`PRESA_MONITOR`, em `b[0x14BF1]`), e a `lateral_ptt`, com
a tecla solta há cinco leituras, põe o 6, se o MO ainda estiver aberto. Vale no PF2 LONG e no PF3 LONG. No toque ele liga e desliga, porque no
modo 5 o evento 5 também o fecha.

**O manipulador no ar** não passa por aqui: os elementos saem de um laço próprio, que não lê o PF3. Tocado durante a TX, ele não manda tom nem
muda o TX QSK.

**Os testes.** O `teste_laterais.py` tem 62 casos: a imitação da fábrica agora cobre as teclas na TX e o MO, com a soltura perdida de cada jeito.
Fora do repositório, um emulador do pi32v2 rodou o `.anc` inteiro, com toques sorteados: contra a V0.12, com o PF3, o DTMF e o PTT, as mesmas
ações no chip; contra a v210, diferença só no tom e no MONITOR, e nenhuma TX presa. Em rádio, nada.

## 74. O que o dono achou no rádio em 30/12 (v213)

Os testes da V4.8T no rádio trouxeram estes pontos. Quatro já eram assim na fábrica, e a V0.12 no emulador faz igual: o TX TIMEOUT, a tecla na
TX com a tela apagada, o MONITOR que não voltava e o alarme. As telas que ignoravam o PTT são nossas, desde a V4.6T, e a lanterna com o
manipulador é da V4.8T. As correções foram rodadas no emulador do pi32v2; **em rádio, ainda não**.

**O TX TIMEOUT corta no tempo escrito.** O `r2 * 300` do `0x01E46D04` virou `r2 * 150` (`e1e1962f` → `e1e19620`, `AJUSTES_REMENDOS`). O
manipulador (`keyer_tx_limit`) e os envios do app (`ble_morse_stop`), que imitavam os 30 s por passo, também passaram a 15. No corte, a
máquina da TX vai ao passo 8 (`b[0x1534A]`) com o `TX_ESTADO` ainda em 1, o amplificador e o chip já desligados, e fica ali até o PTT soltar.

**A tecla na TX com a tela apagada.** Os eventos de 16 em diante só valem com a luz acesa (`0x01E464E8`). Por isso o PF3 tocava o tom já no
primeiro toque, e as teclas da frente só acendiam a tela. A `lateral_ptt` agora acende a luz na primeira leitura, antes de a fábrica aceitar a
tecla, e o tom sai no mesmo toque. Fora da TX nada mudou: o primeiro toque só acende.

**O MONITOR que volta.** O PTT com o PF3 segurado no MONITOR o fechava de vez. Agora a TX marca o bit 6 da tecla presa (`PRESA_VOLTA`, em
`b[0x14BF1]`), e, com ela acabada, o receptor de volta (`b[0x15367]` ≥ 2) e a tecla ainda apertada, o evento 5 o abre de novo.

**O PTT nas telas com laço próprio.** O QUICK ACCESS, a SIGNAL INFO e a WATERFALL rodam no laço delas, que não lia o PTT: nem fechavam, nem
transmitiam. A `ptt_fecha` (`remoto.c`) o lê três vezes, a cada 10 ms, porque o PA12 é também o RX da serial, e a tela sai; a TX começa no laço
do sinal, que o vê ainda apertado. Com o manipulador ligado, o PTT só conta como palheta depois de soltar. O SSTV e a MESSAGES continuam a
ignorá-lo.

**O alarme para com qualquer tecla,** como no UV-17L. De fábrica, só com o PTT e a tecla do SOS. A `lateral_ptt` põe o evento 4, que com o
alarme tocando a fábrica já trata assim (`0x01E4B734`, o 3 e o 4), e a tecla não faz mais nada. No **SEND CODE** há uma janela sem leitura: a
cada 6 s o código DTMF ocupa o rádio por 1,1 s, e nela nem a fábrica lê tecla ou PTT. Segurada, a tecla o para no fim da janela.

**A lanterna com o manipulador.** O PTT, que é palheta, não a apagava. O `fecha_tela` passou a apagá-la, e o pedido do app de abrir a
MESSAGES também, que com ela acesa não abria. Com o MONITOR aberto o pedido também não abria: agora ele o fecha antes, pelo evento 6.

### O nome do Bluetooth segue o KEYPAD

`BJ8300-TEMPRA`, `HF123D-TEMPRA` ou `BJ7800-TEMPRA`, sempre com 13 letras, porque o tamanho é fixo no anúncio. O `ble_nome` (`ajustes.c`) troca
as seis primeiras na cópia da RAM (`0x716C`), de onde a característica 2A00 já saía, e o anúncio passou a sair dela também: em `0x01E3CEC8`, o
`r9 = 0x01E600F4` virou `r9 = 0x716C`. Ele roda no fim do `extra_carrega`, ou seja, na partida, ao trocar o KEYPAD no menu e quando os ajustes
chegam pelo cabo. Se o nome mudou e o Bluetooth está ligado, o anúncio se refaz (`0x01E3CF5A`). Com uma ligação aberta, a fábrica só o refaz
quando ela acaba (`0x01E4E5AC`).

Os Tempra Link procuram o fim do nome, `-TEMPRA`: um quarto rádio só precisa do nome dele no firmware. Os lançados até aqui (o 1.7 do Windows e
o 1.1 do Android) só procuram o `BJ8300-TEMPRA`.

### A sessão que falha logo depois de conectar

No PC do dono, em duas de três tentativas, o rádio abria a tela PROGRAM e a sessão falhava: "O rádio não se identificou" (a resposta do `F`) e
"O rádio não respondeu". O que se sabe do lado do rádio:

- Cada byte que chega põe 200 em `h[0x1666E]`, e a sessão (`b[0x1666A]`, a tela PROGRAM) fecha 2 s depois do último. Até lá ele não responde a
  outro magic.
- O envio (`0x01E4E884`) perde, sem aviso, a resposta que não cabe na fila da biblioteca.
- No Windows, a escrita na `FFE1` vai sem confirmação: um pedaço perdido não volta.

**A causa não foi provada:** no emulador, centenas de sessões deram certo, com o rádio parado, dormindo, no meio da troca de tela e com o
manipulador ligado. Por isso a correção é nos apps, para qualquer pedaço perdido: a entrada se repete até três vezes, com 2,5 s de silêncio
entre elas, para a sessão velha fechar, e a terceira refaz a ligação; a leitura de um bloco se repete uma vez. A gravação não se repete, porque
sem um pedaço dela o rádio fica à espera do resto. O Registro mostra o que chegou em cada tentativa.

### Os testes

A bateria do firmware ganhou casos em `teste_laterais.py`, `teste_manipulador.py`, `teste_rapido.py`, `teste_cascata.py`, `teste_remoto.py`,
`teste_conversa.py` e `teste_estilo.py`, e o `TesteTempraLink`, a conexão com pedaços perdidos num rádio simulado. No emulador, o `.anc` inteiro
rodou cada achado pelas teclas, e 44 casos sorteados contra a v212 só diferiram no que mudou de propósito.
