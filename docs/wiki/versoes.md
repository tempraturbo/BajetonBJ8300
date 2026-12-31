# 🗂️ As versões

<p align="center">
  <a href="versoes.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

## Versões anteriores

A última fica em [firmware/releases/](../../firmware/releases/). As lançadas estão na
[página de Releases](https://github.com/tempraturbo/BajetonBJ8300/releases), e todas, as de teste inclusive, no
histórico do git. A história completa, com o que quebrou e por quê, está no [histórico](../historico.md).

| Arquivo | Estado |
|---|---|
| `BJ8300_BANK_v4.8T.anc` | **em teste, ainda não lançada** — a v213: a V4.7T + o **manipulador de Morse** nas teclas do rádio (o treino no alto-falante, o FM TONE e o CW), as **mensagens enviadas** no histórico do Morse e do APRS, em ciano, a **conversa** de Morse e APRS nos apps pelo Bluetooth, o **KEYPAD BJ-7800** e a **BAND**, o SEND do Morse e do APRS no [TX SIDE](radio.md#20-3-tx-side), o [TX TIMEOUT](radio.md#19-2-tx-timeout) no tempo certo e o nome no Bluetooth de cada modelo; use com o Tempra Link 1.8 (no Android, o 1.2) e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.7T.anc` | **estável, a recomendada** — a v209 com o nome: a V4.6T + a pasta **STYLE** (os 8 temas de cor, a cor da frequência e o desenho da barra S), o **SYSTEM > KEYPAD** para o [KSUN HF123D](ksun-hf123d.md), a **WATERFALL** mais rápida, as laterais que só acendem a tela no primeiro toque, o bipe no QUICK ACCESS e as telas mais fáceis de ler; use com o Tempra Link 1.7 e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.6T.anc` | estável anterior — a v204 com o nome: a V4.5T + a pasta **TOOLS** (o SSTV pelo microfone, a SIGNAL INFO com o TRACK, a WATERFALL, o SPECTRUM, o NOAA, o RADIO e a FLASHLIGHT), o **QUICK ACCESS**, a pasta **SQL** (o squelch pela SNR ou pela voz), o **ROGER** com três melodias e três sons, as laterais com todas as funções e o **PTTB e o PTTC**, o **MULTI WATCH** e o **RX WAKE**, o logo pelo cabo e o **SYSTEM > MEMORY**; use com o Tempra Link 1.6 (quem vem da V4.5T grava a V4.6T pela primeira vez com ele, ou pelo BinTalk) e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.5T.anc` | estável anterior — a v186 com o nome: a V4.4T + o **tom achado do scan QT** no cartão do estado, em âmbar (a rotina de fábrica que o escrevia na tela antiga foi trocada); use com o Tempra Link 1.5 (a janela em qualquer escala da tela) e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.4T.anc` | estável anterior — a v185: a V4.3T + os **bancos de cada vigia** (o ACTIVE liga os da vigia em evidência), a **etiqueta dos bancos** na linha de informações (`BK03`, `BK+` ou `ALL`, em ciano, só em canal), o banco nunca gravado que não conta e o canal que voltava errado na troca de vigia do TRIPLE; use com o Tempra Link 1.4 e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.3T.anc` | estável anterior — a v180: a V4.2T + o **SYSTEM > CABLE SPEED** (57600, o padrão, a de fábrica, 115200 ou 460800), a tela do controle remoto pelo Bluetooth (a fila de saída do BLE com 736 B) e o nome **BJ8300-TEMPRA** no Bluetooth; use com o Tempra Link 1.3 e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.2T.anc` | estável anterior — a v177: a V3.7T + as memórias do rádio de AM, FM e SSB com nome (SAVE, DELETE e NAME na pasta CH MEMORY), o menu do rádio em duas pastas, a etiqueta VFO do modo frequência, a seta segurada no espectro, o controle remoto pelo cabo e pelo Bluetooth (com a tela do rádio no PC e a tela apagada a pedido), o ROGER CUSTOM, a busca a cada 60 ms com o THRESHOLD, o número do canal na busca e o `*` curto que a para, o Bluetooth que fica no TX, o cabo a 460800, a versão pelo cabo e pelo Bluetooth, o SCR em todas as frequências do scramble e o VERSION que abre com o firmware e o hardware e a linha do espectro que sobe sempre e volta ao padrão na entrada; use com o Tempra Link e o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v4.1T.anc` | nunca lançada — a v172 com o nome; as memórias do rádio de AM, FM e SSB (v173 a v177) entraram antes do lançamento, como V4.2T |
| `BJ8300_BANK_v4.0T.anc` | nunca lançada — a v171 com o nome; a correção da linha do espectro (v172) entrou antes do lançamento, como V4.1T |
| `BJ8300_BANK_v3.7T.anc` | estável anterior — a v154: a V3.6T + a tela MESSAGES do Morse (o que chega, o histórico e a caixa SEND), a tela SENDING, as caixas abrindo com a última mensagem, as telas caladas, o MESSAGES num clique, o MONITOR no lado em evidência, o PF3 LONG e a lanterna de tela; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v3.6T.anc` | estável anterior — a v142: a V3.5T + o CH MEMORY, os BANKS refeitos, os avisos de modo, as listas com o cursor no meio, os nomes claros, o TRIPLE WATCH com DW e TW na barra e a pasta APRS (SMS); use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v3.5T.anc` | estável anterior — a v139: a V3.2T + o SAVE que já pede o nome, as etiquetas do tom de TX e AIR, o MIC GAIN com DEFAULT, o teto de 90% no PA, o CALLSIGN antes do envio, o OK que grava o canal e um EXIT só nos itens de texto; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v3.2T.anc` | estável anterior — a v115: a V3.1T + a tela MESSAGES no lugar do RX, do MESSAGE e do SEND do APRS (o `#` abre a caixa da mensagem e o `#` segurado a do TO, e a tela volta sozinha depois do envio), o rodapé com o P e o RX GAIN na CALIBRATION; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v3.1T.anc` | estável anterior — a v111: a V3.0T + o EQ no CHIRP (que a V3.0T voltava a DEFAULT a cada gravação pelo cabo), o APRS RX com o FILTER pondo os graves em −3 dB, os agudos em +4 dB e o SAVE desligado, a tecla 0 que liga e desliga o FILTER, o rodapé com S, B e F, o MORE embaixo da mensagem e a limpeza do firmware; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v3.0T.anc` | estável anterior — a v110: a V2.9T + as pastas APRS (o envio pela entrada do microfone, a recepção com o FILTER, o histórico e o ack) e MORSE, o EQ de graves e agudos na recepção e na transmissão, a barra S de 24 segmentos, a pasta AUDIO (EXPANDER, NOISE GATE e DE-EMPHASIS), a NOISE REDUCTION com níveis, o LIGHT PWM, o MODEM GAIN, o NO TX e cada ajuste gravado no OK; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v2.9T.anc` | estável anterior — a v64: a V2.8T + a pasta MIC (COMPRESSOR, MIC AGC e o MIC GAIN, que saiu do TX), a pasta CALIBRATION com o CRYSTAL FINE, o BRIGHTNESS no DISPLAY, quem recebe na barra de cima com o menu aberto (sem o bloco antigo por cima do menu) e o driver do CHIRP em Bajeton; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v2.8T.anc` | estável anterior — a v58: a V2.7T com o fundo âmbar do 3º item de cada pasta e do menu do rádio inteiro; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v2.7T.anc` | o menu em pastas com o fundo do 3º item pela metade — a v57: a V2.6T + o menu em 13 pastas (com o valor do item, a rolagem, OK abrindo já na edição, BANK e CHANNEL de marcar vários e o VERSION só leitura), a letra do menu maior, o menu do rádio na mesma janela, sem o item CH-C, o editor de nome contando só as letras e só com ABC e 123, e a tensão do `0` segurado no tema novo, mas o fundo âmbar do 3º item sai pela metade; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v2.6T.anc` | a escuta tripla com o menu numa lista só — a v51: a v41 + o WATCH (SINGLE, DUAL e TRIPLE), o lado C completo (VFO ou canal), o TX-A/B/C, o MIC GAIN, a luz acesa no espectro, o TTR e a caixa do DTMF no tema novo; use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v2.0T.anc` | a tela nova sem o WATCH — a v41 com o nome da versão (mesmo arquivo); use com o driver do CHIRP do mesmo release |
| `BJ8300_BANK_v45.anc` | v41 + o menu `WATCH` (SINGLE: um lado em tela cheia; DUAL: o A/B de sempre; TRIPLE: uma terceira frequência, a C, escolhida no `CH-C` e mostrada como o `MDF-C` pede, que a dupla escuta vigia com o mesmo tempo das outras e a tecla A/B põe em evidência) — testado no rádio |
| `BJ8300_BANK_v41.anc` | v39 + o espectro no tema B, os ajustes do rádio conferidos na entrada e na troca de modulação, a troca de modulação ~2,5 s mais rápida e o S da fonte média — testado no rádio |
| `BJ8300_BANK_v39.anc` | v36 + as outras telas no tema B (menu com a fonte média, editor de nome, rádio, scan QT, DTMF e a tensão na partida), sem o idioma chinês, os dois lados no banco e o menu `VERSION` em `V2.0T` — testado no rádio (um travamento na troca para USB/LSB vinha do que estava salvo nele: [histórico](../historico.md), v40) |
| `BJ8300_BANK_v36.anc` | v34 + a tela principal nova (tema B): cartão do lado em evidência com a frequência grande e o medidor, etiquetas coloridas de potência, modulação e tons, e a barra de cima só com o que está ligado; no idioma chinês a tela fica a de fábrica — testado no rádio |
| `BJ8300_BANK_v34.anc` | v32 + o espectro no espaço das vozes, o pico em verde e o dBm inteiro na troca de AM/FM; a última com a tela principal de fábrica — testado no rádio |
| `BJ8300_BANK_v32.anc` | v27 sem as vozes (e sem o item VOICE), roger COIN (a moeda), leitura de memória pelo cabo; abre ~112 KB de espaço para o tema novo da tela — testado no rádio |
| `BJ8300_BANK_v27.anc` | v1.0T + espectro com a barra atual em branco, a frequência que roda, a linha do pico e o dBm à direita; roger BEEP 3 (a moeda, chamada de COIN desde a v31) — testado no rádio |
| `BJ8300_BANK_v1.0T.anc` | a primeira estável, com a tela de fábrica — a v25 com o nome da versão (mesmo arquivo) |
| `BJ8300_BANK_v24.anc` | v23 + scramble 2900 Hz (o do Baofeng UV-17L no modo 3) — testado no rádio |
| `BJ8300_BANK_v23.anc` | v21 + roger BEEP 2 — testado no rádio |
| `BJ8300_BANK_v21.anc` | v19 + espectro duas vezes mais rápido, passo de 10 kHz, 320 e 640 pontos e pico seguro; verde do realce mais escuro (a v20 sem o bootloop; a v20 foi retirada) — testado no rádio |
| `BJ8300_BANK_v19.anc` | v18 + a seta continua o espectro parado num achado; a tabela de menus no lugar da original — testado no rádio |
| `BJ8300_BANK_v18.anc` | v17 com o fundo verde também na caixinha do RX/TX — não testado no rádio |
| `BJ8300_BANK_v17.anc` | realce do bloco do VFO sem as faixas pretas ([mapa da tela](../mapa-da-tela.md)) — testado no rádio |
| `BJ8300_BANK_v16.anc` | primeiro realce funcionando; sobram faixas finas pretas entre as linhas do bloco |
| `BJ8300_BANK_v14.anc` | tentativa anterior do realce: o verde só saía na barra de sinal |
| `BJ8300_BANK_v12.anc` | bancos, setas, textos, correção do scan e o cabo de 24 bits — testado no rádio |
| `firmware/original/BJ8300_V0.12.anc` | firmware de fábrica do BJ-8300, para voltar atrás |
| `firmware/original/HF123D_V0.09_260126.anc` | firmware de fábrica do KSUN HF123D, para voltar atrás nele |
| `firmware/original/BJ7800_CN_EN_V0.17_20251126.anc` | firmware de fábrica do BJ-7800, para voltar atrás nele |

## ✨ O que mudou da V0.12 de fábrica para a V4.8T

<a id="-o-que-mudou-da-v012-de-fábrica-para-a-v46t"></a>

<a id="-o-que-mudou-da-v012-de-fábrica-para-a-v47t"></a>

A página [Funções do rádio](radio.md) explica cada função como ela é hoje; aqui fica o que mudou em relação
ao firmware de fábrica, e o que a V4.8T, a V4.7T, a V4.6T e a V3.0T trouxeram ao menu.

### 🆕 Recursos novos

| Recurso | &#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;Tela&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199; |
|---|:---:|
| 📁 **Menu em pastas**<ul><li>Os itens do menu ficam em **20 pastas** por assunto, em ordem alfabética, numa janela âmbar.</li><li>A janela mostra os itens de cada pasta e, dentro dela, o valor do item do cursor, com rolagem quando a lista não cabe.</li><li>**OK** no item já abre a edição, e gravar ou cancelar volta para a pasta.</li><li>O menu do rádio (FM/AM/SSB) usa a mesma janela, em duas pastas ([veja nas funções do rádio](radio.md#18-3-radio)).</li></ul> | <img src="../imagens/tela-menu-pastas.png" alt="Menu em pastas" width="300"> |
| 📨 **APRS**<ul><li>Pasta nova **APRS (SMS)**: CALLSIGN, SSID, PATH (WIDE1-1, WIDE1-1,WIDE2-1 ou nenhum), TO, DECODE e a tela **MESSAGES**, onde as mensagens chegam e de onde saem ([veja nas funções do rádio](radio.md#1-3-messages)).</li><li>**Envio:** o **#** abre a caixa da mensagem (até 37 caracteres), com a última, e o OK a manda ao TO (vazio, um status) em AX.25. O **# segurado** abre a caixa do TO. Depois do envio, a tela volta sozinha.</li><li>Sem **CALLSIGN** gravado, o **#** pede o indicativo antes, e nada vai ao ar sem pacote.</li><li>O AFSK de 1200 bps é gerado no rádio e posto na entrada do microfone, como um TNC de placa de som: o APRSdroid e os TNCs leem.</li><li>**FILTER:** a tela abre com FM, o filtro largo, sem scramble nem compressor, os graves em −3 dB, os agudos em +4 dB e o SAVE desligado. A tecla 0 o desliga para comparar, e tudo volta ao do menu ao sair.</li><li>**Recepção:** a mensagem, a posição, o tempo, os objetos e o Mic-E decodificados (ou como vieram, com o DECODE em OFF), o ack do que chega para o seu indicativo, o histórico e a conta dos syncs (P).</li><li>A recepção usa o modem do chip de rádio, que só acerta o pacote que chega sem erro: pega menos que um TNC.</li></ul> | <img src="../imagens/tela-aprs-caixa-mensagem.png" alt="A tela MESSAGES com a caixa da mensagem" width="300"> |
| 📻 **Morse**<ul><li>Pasta nova **MORSE**: **MESSAGES**, SPEED (5 a 40 wpm) e TONE (400 a 1200 Hz).</li><li>Sai em FM pelo gerador de tom, como o roger; o PTT ou qualquer tecla param no meio.</li><li>O editor de texto das mensagens vai a 37 caracteres, em duas linhas quando não cabe numa.</li></ul> | <img src="../imagens/tela-morse.png" alt="MORSE SPEED" width="300"> |
| 📻 **Tela MESSAGES do Morse**<ul><li>O **MESSAGES** lê o Morse que chega, palavra por palavra, e guarda as mensagens, como o do APRS ([veja nas funções do rádio](radio.md#11-1-messages)).</li><li>O **#** abre a caixa da mensagem, com o último texto, e a primeira tecla troca tudo, como na caixa do APRS.</li><li>O envio leva 0,5 s de portadora muda, para o squelch de quem recebe abrir, e o KA no começo e o AR no fim. Enquanto vai ao ar, a tela mostra só **SENDING**, no Morse e no APRS.</li><li>As duas telas MESSAGES são caladas, com ou sem sinal; com o SQUELCH em OFF, ouve-se tudo.</li><li>No ar, lê até 15 wpm, e o melhor tom é 700 Hz.</li></ul> | <img src="../imagens/tela-morse-messages.png" alt="MORSE MESSAGES" width="300"> |
| 🔦 **PF3 LONG e lanterna de tela**<ul><li>Item novo na pasta KEYS: o que a PF3 segurada faz, **MONITOR** (o padrão) ou **FLASHLIGHT**.</li><li>**MONITOR** abre o squelch do lado em evidência, com a barra S lendo o sinal.</li><li>**FLASHLIGHT**: 1 s de PF3 na tela principal deixa a tela toda branca, no brilho máximo, sem apagar por tempo.</li><li>Só a PF3 e o EXIT saem, e o brilho volta ao que estava. As outras teclas não fazem nada, e o PTT transmite sem apagá-la.</li></ul> | <img src="../imagens/tela-menu-pf3-long.png" alt="PF3 LONG" width="300"> |
| 📤 **Tela SENDING**<ul><li>Enquanto o Morse ou o APRS vão ao ar, a tela mostra só a palavra.</li><li>O ack automático não a mostra.</li></ul> | <img src="../imagens/tela-enviando.png" alt="SENDING" width="300"> |
| 🎚️ **EQ**<ul><li>**EQ BASS** e **EQ TREBLE** na pasta AUDIO (o que se ouve) e na MIC (o que se transmite).</li><li>Graves de −3 a +4 dB e agudos de −1 a +4 dB, pelo equalizador do próprio chip de rádio.</li><li>DEFAULT é o de fábrica. O CHIRP também os ajusta.</li></ul> | <img src="../imagens/tela-eq.png" alt="EQ BASS" width="300"> |
| 📶 **Barra S**<ul><li>O medidor de cada lado virou uma barra S de **24 segmentos**: 2 por S do S1 ao S9 e 1 por 10 dB acima, até S9+60.</li><li>O S escrito ao lado: verde até o S3, amarelo até o S8 e vermelho do S9 para cima.</li><li>O S1 começa no chiado de cada faixa, pela calibração de fábrica, e a leitura é 4 vezes por segundo.</li><li>No SINGLE, no DUAL (também no lado compacto) e no TRIPLE (na faixa de quem recebe, no lugar do canal).</li><li>Transmitindo, mostra o nível do microfone, com MIC.</li></ul> | <img src="../imagens/tela-barra-s.png" alt="Barra S" width="300"> |
| 🔊 **Pasta AUDIO**<ul><li>**EXPANDER** (OFF, LOW, MID, HIGH): o expansor do áudio recebido, que o chip tem e a fábrica deixava desligado.</li><li>**NOISE GATE** (OFF, LOW, DEFAULT, MID, HIGH): corta o áudio abaixo de um nível; DEFAULT é o de fábrica.</li><li>**DE-EMPHASIS**: ON, a de fábrica, ou OFF.</li><li>Com o SQUELCH, o TAIL CUT e o EQ.</li></ul> | <img src="../imagens/tela-audio.png" alt="Pasta AUDIO" width="300"> |
| 🔺 **WATCH: SINGLE, DUAL e TRIPLE**<ul><li>Item novo do menu.</li><li>**SINGLE** mostra só o lado A, em tela cheia (a tecla A/B não troca): a frequência em tamanho grande, uma barra larga e, com deslocamento, a frequência de transmissão embaixo (a escuta fica desligada).</li><li>**DUAL** é o A/B de sempre.</li><li>**TRIPLE** põe um terceiro lado, a C, e a escuta passa pelas três ([veja nas funções do rádio](radio.md#20-watch)).</li><li>Com a escuta ligada, o item **MULTI WATCH**, a barra de cima mostra **DW** com dois lados e **TW** com três.</li></ul> | <img src="../imagens/tela-single.png" alt="SINGLE" width="300"> |
| 📡 **O lado C**<ul><li>Um lado completo, em VFO ou em canal, com as mesmas opções do A e do B.</li><li>A tecla A/B passa por A → B → C → A, e com a C em evidência ela transmite e muda como os outros, canal incluído.</li><li>Menu novo: `SHOW C` (como a faixa dela aparece: nome, frequência ou canal).</li></ul> | <img src="../imagens/tela-triple-c.png" alt="A C em evidência" width="300"> |
| 📤 **TX SIDE**<ul><li>O `TX-A/B` de fábrica (em que lado o PTT transmite com a escuta ligada) vira `TX SIDE`: OFF, A, B e C.</li><li>Desde a v201 vale também com a escuta desligada, e a vigia que não existe fica no lado em evidência.</li><li>No TRIPLE, em C, a C fica em evidência enquanto o PTT está apertado, como o A e o B ficam, mesmo estando fora dos dois lados.</li><li>Ao soltar, tudo volta como estava, sem gravar nada.</li></ul> | <img src="../imagens/tela-menu-txabc.png" alt="TX SIDE" width="300"> |
| 🎙️ **Pasta MIC**<ul><li>**MIC GAIN** com **HIGH** (31), **MID** (25), **LOW** (19) e **DEFAULT**, a calibração do próprio rádio, em ordem de valor entre eles.</li><li>**COMPRESSOR** do áudio de TX (OFF, LOW, MID e HIGH: 1,33:1, 2:1 e 4:1), que o chip tem e a fábrica deixava desligado.</li><li>**MIC AGC**: ON, o de fábrica, ou OFF.</li><li>**NOISE REDUCTION** com níveis: OFF, LOW, MID, DEFAULT e HIGH; DEFAULT é o ON de fábrica.</li><li>O EQ da transmissão.</li></ul> | <img src="../imagens/tela-menu-mic.png" alt="Pasta MIC" width="300"> |
| 🎯 **Pasta CALIBRATION**<ul><li>**CRYSTAL FINE**: o ajuste fino do cristal, de −2000 a +2000 Hz em 435,5 MHz, de 10 em 10, proporcional à frequência e somado à calibração de fábrica.</li><li>**LIGHT PWM**: a frequência do PWM que escurece a luz (240 Hz a 25 kHz), para tirar a interferência de um receptor encostado.</li><li>**MODEM GAIN**: o ganho do modem que a tela MESSAGES usa.</li><li>**RX GAIN**: os cinco degraus do AGC do receptor, em **DEFAULT** (os de fábrica: −2, −17, −40, −57 e −71 dB, do sinal mais fraco para o mais forte) ou **MAX** (0, −6, −15, −30 e −50 dB), com mais ganho em cada degrau; o de cima já é o máximo do chip.</li></ul> | <img src="../imagens/tela-calibration.png" alt="Pasta CALIBRATION" width="300"> |
| 🔆 **BRIGHTNESS**<ul><li>Na pasta DISPLAY: a luz da tela em 100% (a de fábrica), 60%, 35%, 20% ou 10%, por PWM.</li><li>A 100% e com a luz apagada o pino fica como de fábrica, sem PWM.</li></ul> | <img src="../imagens/tela-brilho.png" alt="BRIGHTNESS" width="300"> |
| 📡 **Quem recebe, com o menu aberto**<ul><li>Recebendo com o menu aberto, a barra de cima mostra, numa caixa âmbar, a letra do lado (A, B ou C) e o nome, a frequência ou o canal, como o MDF dele pede.</li><li>A caixa some quando o sinal acaba.</li></ul> | <img src="../imagens/tela-menu-recebendo.png" alt="Quem recebe no menu" width="300"> |
| 🏷️ **Etiqueta do tom de TX**<ul><li>Transmitindo, a etiqueta mostra o tom de TX em vermelho, CT ou DCS.</li><li>Sem tom de TX ela some, mesmo com tom no RX.</li></ul> | <img src="../imagens/tela-tom-tx.png" alt="CT em vermelho, transmitindo" width="300"> |
| ✈️ **Etiqueta AIR**<ul><li>De 108 a 135,99999 MHz, ao lado do AM.</li></ul> | <img src="../imagens/tela-air.png" alt="A etiqueta AIR" width="300"> |
| 🎚️ **MIC GAIN com DEFAULT**<ul><li>O **DEFAULT** é a calibração de fábrica do próprio rádio.</li><li>Ele entra em ordem de valor entre os níveis, no rádio e no CHIRP: no rádio de teste, HIGH 31, DEFAULT 30, MID 25 e LOW 19.</li></ul> | <img src="../imagens/tela-menu-mic-gain.png" alt="MIC GAIN com DEFAULT" width="300"> |
| 🆔 **CALLSIGN antes do envio**<ul><li>Sem indicativo gravado, o **#** da tela MESSAGES abre o CALLSIGN na mesma caixa.</li><li>Gravado, abre a caixa da mensagem.</li><li>Nada vai ao ar sem pacote.</li></ul> | <img src="../imagens/tela-aprs-caixa-callsign.png" alt="A caixa do CALLSIGN" width="300"> |
| 💾 **SAVE que já pede o nome**<ul><li>Depois de salvar em canal, o editor do nome abre vazio.</li><li>O lado fica no canal salvo, também vindo do VFO.</li></ul> | <img src="../imagens/tela-save-nome.png" alt="O editor do nome depois do SAVE" width="300"> |
| 🔋 **Teto de 90% no PA**<ul><li>Nenhum bias do amplificador de potência passa de 229, 90% de 255, em todas as potências.</li><li>No rádio de teste só o H de VHF e de UHF mudam. É o teto da polarização, não de watts.</li></ul> | |
| 🚫 **NO TX**<ul><li>O canal gravado sem frequência de TX (como o CHIRP grava um canal só de escuta) mostra NO TX em vermelho.</li><li>No SINGLE, no lugar da linha de TX; no DUAL e no TRIPLE, nas etiquetas.</li></ul> | <img src="../imagens/tela-sem-tx.png" alt="NO TX" width="300"> |
| ⌨️ **Editor de texto**<ul><li>No NAME dos BANKS, no CH NAME, na mensagem do Morse e nas caixas do APRS.</li><li>O **EXIT segurado** (0,6 s) sai sem gravar.</li><li>A **tecla 0** começa no espaço e traz `- / = + @ ( ) * #`, que nenhuma tecla alcançava, para o SSID e as mensagens.</li><li>As mensagens vão a 37 caracteres, em duas linhas.</li></ul> | <img src="../imagens/tela-editor.png" alt="Editor de mensagem" width="300"> |
| 🖥️ **Tela nova em todo o rádio**<ul><li>Todas as telas foram redesenhadas ([veja nas funções do rádio](radio.md#-a-tela-principal)).</li><li>A principal: o lado em evidência num cartão com a frequência grande e a barra S, etiquetas coloridas de potência, modulação e tons, e a barra de cima só com o que está ligado.</li><li>Os menus e o editor de nome, o rádio FM/AM/SSB, o scan QT, o DTMF, o espectro e a tensão na partida.</li></ul> | <img src="../imagens/tela-inicio.png" alt="Tela principal" width="300"> |
| 💾 **CH MEMORY**<ul><li>A pasta de salvar e nomear canais: **SAVE**, **DELETE** e **CH NAME**, com listas só do que serve ([veja nas funções do rádio](radio.md#5-ch-memory)).</li><li>O **DELETE** pergunta antes de apagar, e cancelar não salva.</li><li>No lugar de lista vazia, um aviso.</li></ul> | <img src="../imagens/tela-ch-memory-lista.png" alt="A lista do DELETE" width="300"> |
| 📻 **Memórias do rádio de AM, FM e SSB**<ul><li>15 por banda, com nome, como os canais: **SAVE**, **DELETE** e **NAME** na pasta **CH MEMORY** do menu do rádio ([veja nas funções do rádio](radio.md#18-3-radio)).</li><li>O menu do rádio em duas pastas: os ajustes da banda e a CH MEMORY.</li><li>Na tela, a etiqueta `VFO` com `FREQUENCY MODE` no modo frequência, e o número e o nome no modo memória. O **MENU segurado** troca um pelo outro.</li></ul> | <img src="../imagens/tela-radio-memoria.png" alt="Uma memória do rádio" width="300"> |
| ⚠️ **Avisos de modo**<ul><li>O TX SHIFT e o OFFSET em canal abrem com `VFO ONLY`.</li><li>O SCAN ADD e o CH NAME em VFO mostram `SAVE CHANNEL FIRST`, e o OK leva ao SAVE.</li><li>De fábrica, um dava só o bipe de erro e o outro não fazia nada.</li></ul> | <img src="../imagens/tela-aviso-vfo.png" alt="O aviso VFO ONLY" width="300"> |
| 🗂️ **16 bancos de canais**<ul><li>Cada banco tem **nome de 12 caracteres**, e um canal pode estar em **quantos bancos quiser**.</li><li>Dá para ligar **vários bancos ao mesmo tempo**: o sobe/desce e a busca passam a ver só os canais dos bancos ligados.</li><li>Sem nenhum ligado, o rádio funciona como de fábrica.</li><li>Pasta nova **BANKS**, com `ACTIVE`, `CHANNELS` e `NAME` ([como usar](radio.md#3-banks)).</li></ul> | <img src="../imagens/tela-menu.png" alt="BANKS, o ACTIVE" width="300"> |
| 🏷️ **Os bancos de cada vigia** (desde a V4.4T)<ul><li>O A, o B e a C têm cada um os seus bancos ligados: o **ACTIVE** liga e desliga os da vigia em evidência, e o sobe/desce e a busca nela só veem os canais deles ([como usar](radio.md#3-banks)).</li><li>A linha de etiquetas mostra os da vigia em evidência, logo depois da potência, em ciano: `BK03` com um banco, `BK+` com mais de um, `ALL` sem banco ou com todos os bancos com canais.</li><li>No VFO, que não passa por banco, a etiqueta não aparece.</li></ul> | <img src="../imagens/tela-banco-da-vigia.png" alt="A etiqueta BK03 dos bancos da vigia" width="300"> |
| 🔐 **Scramble com 8 frequências**<ul><li>O `SCRAMBLE` passa de OFF/ON para **OFF e de 2700 a 3400 Hz, de 100 em 100**, em ordem crescente.</li><li>O **3400 Hz** é o ON de fábrica (fala com outros BJ-8300).</li><li>Os **modos 1, 2 e 3 do Baofeng UV-17L** caem, cada um, numa dessas frequências. Testado com os três modos.</li></ul> | <img src="../imagens/tela-scramble.png" alt="SCRAMBLE" width="300"> |
| 🔔 **Roger BEEP 2 e COIN**<ul><li>O `ROGER` ganha duas opções: OFF, BEEP 1 (o de fábrica), **BEEP 2**, **COIN** e TONE1200.</li><li>**BEEP 2**: quatro tons (1125, 1857, 1359 e 931 Hz), ~0,4 s no total.</li><li>**COIN**: a moeda.</li></ul> | <img src="../imagens/tela-roger.png" alt="ROGER" width="300"> |
| 🎵 **ROGER CUSTOM**<ul><li>O `ROGER` ganha o **CUSTOM**: até 32 notas, de 300 a 3000 Hz, e até 3 s, compostas no Tempra Link (o piano, a linha do tempo e a importação de MIDI e de som).</li><li>As notas vão para o rádio pelo Tempra Link; o CHIRP só escolhe o CUSTOM.</li><li>Como o do Baofeng UV-17L.</li></ul> | <img src="../imagens/tela-roger-custom.png" alt="ROGER CUSTOM" width="300"> |
| 🔎 **Busca mais rápida e THRESHOLD**<ul><li>A busca (o SCAN, nos canais e no VFO) passa de 3 a 5 canais por segundo para **um canal a cada 60 ms**, como a do Baofeng UV-17L, e para no sinal com as mesmas confirmações de fábrica.</li><li>Na busca em canal, o número acompanha o canal visitado, e o `*` curto também para a busca, como o `#` curto.</li><li>**THRESHOLD** na pasta SCAN, de **S1 a S9**: na busca, o canal que abre o squelch abaixo do S escolhido é pulado. S1 é como de fábrica.</li></ul> | <img src="../imagens/tela-threshold.png" alt="THRESHOLD" width="300"> |
| 🔎 **O tom achado no scan QT** (desde a V4.5T)<ul><li>Achado o tom, o scan QT (EXIT segurado) o mostra no cartão do estado, em âmbar, no estilo da tela nova: `136.5` no CTCSS, `D023N` no DCS.</li><li>Um DCS fora da tabela aparece em hexadecimal, e `NONE` quando não há tom.</li><li>Até a V4.4T, o tom saía em branco no lugar do estado da tela antiga, e sobrava a metade de baixo do `SCANNING`.</li></ul> | <img src="../imagens/tela-scanqt-tom.png" alt="O tom 136.5 achado no scan QT" width="300"> |
| 🧰 **Pasta TOOLS** (desde a V4.6T)<ul><li>As ferramentas num lugar só: **FLASHLIGHT**, **NOAA**, **RADIO**, **SIGNAL INFO**, **SPECTRUM**, **SSTV** e **WATERFALL**.</li><li>O OK vai direto à função, sem passar pelos grupos nem pela tela dos vigias.</li><li>O SPECTRUM, o NOAA, o RADIO e a lanterna antes só abriam por uma tecla lateral.</li></ul> | <img src="../imagens/tela-tools.png" alt="A pasta TOOLS" width="300"> |
| 📶 **SIGNAL INFO e TRACK** (desde a V4.6T)<ul><li>O RSSI em dBm e em S, a SNR, o desvio do transmissor pelo AFC (OFFSET), o tom do áudio, o nível do áudio, os canais vizinhos, o ruído e os glitches.</li><li>O **OK** congela; o **`*`** liga o **TRACK**, que ressintoniza o RX até o desvio sumir (um transmissor fora de frequência, ou o Doppler de um satélite, até ±15 kHz), sem mudar o canal nem o TX.</li><li>O **`#` (SET SQL)** põe o THRESHOLD, o SNR LEVEL e o VOICE LEVEL um degrau abaixo do sinal da tela.</li></ul> | <img src="../imagens/tela-signal-info.png" alt="A SIGNAL INFO" width="300"> |
| 🌊 **WATERFALL** (desde a V4.6T)<ul><li>A cascata em volta da frequência, colorida pela força, com o centro grande e o começo e o fim da janela dos lados.</li><li>O **OK** troca o passo (de 6,25 a 25 kHz), o **`*`** o FM e o AM, os números digitam o centro e o **`#`** congela.</li><li>O passo e o FM ou AM ficam guardados para a próxima vez.</li><li>Desde a V4.7T, o gráfico de cima anda o tempo todo, e a tela enche em cerca de um terço do tempo (na simulação do PC).</li></ul> | <img src="../imagens/tela-waterfall.png" alt="A WATERFALL" width="300"> |
| 🖼️ **SSTV pelo microfone** (desde a V4.6T)<ul><li>Decodifica imagens de SSTV tocadas perto do rádio (por um celular ou outro rádio), pelo microfone: 13 modos, Martin, Scottie, Robot 36 e PD.</li><li>O som recebido pelo rádio não chega ao decodificador (um limite da placa), por isso ele vem de fora; o **`#`** abre a ajuda.</li></ul> | <img src="../imagens/tela-sstv.png" alt="O SSTV" width="300"> |
| ⚡ **QUICK ACCESS** (desde a V4.6T)<ul><li>Até 5 pastas do menu ou telas da TOOLS, na ordem escolhida em **KEYS > QUICK ACCESS**.</li><li>Abre segurando o **`0`** ou por uma lateral programada como QUICK ACCESS; o EXIT de uma pasta aberta por ela volta à lista, e sem tecla ela fecha no MENU EXIT TIME.</li><li>Cada pasta ganhou um ícone, no título e na lista.</li></ul> | <img src="../imagens/tela-quick-access.png" alt="O QUICK ACCESS" width="300"> |
| 🔇 **Pastas SQL e SCAN** (desde a V4.6T)<ul><li>O **MODE** escolhe o squelch: **NORMAL** (o de fábrica), **SNR** (pela relação sinal/ruído do chip) ou **VOICE** (só abre com fala).</li><li>O **SNR LEVEL** e o **VOICE LEVEL** usam os números da SIGNAL INFO; o **HANG TIME** segura o áudio de 0,5 a 3 s depois do sinal; o NORMAL LEVEL (o SQUELCH) e o TAIL CUT vieram da AUDIO.</li><li>Na SCAN: o **RESUME TIME** (1 a 15 s), o **SCAN LAMP** e o **STOP BEEP** da parada.</li></ul> |  |
| 🔊 **ROGER com melodias e sons** (desde a V4.6T)<ul><li>O ROGER ganha **CUSTOM 1 a 3**, três melodias compostas no Tempra Link, e **SOUND 1 a 3**, até 3 s de um **MP3 ou WAV** que o Tempra Link converte e grava.</li><li>O som toca no fim da TX, e o PTT apertado de novo o corta.</li></ul> | <img src="../imagens/tela-roger.png" alt="O ROGER" width="300"> |
| 🎛️ **Laterais com todas as funções, PTTB e PTTC** (desde a V4.6T)<ul><li>O PF2, o PF2 LONG, o PF3 e o PF3 LONG têm as mesmas 11 funções: RADIO, TX POWER, SCAN, SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT, QUICK ACCESS e, desde a V4.8T, BAND.</li><li>O **PTTB** (no PF2 LONG) e o **PTTC** (no PF3 LONG) transmitem na vigia B ou na C enquanto a tecla fica segurada; o toque rápido faz a função do curto.</li></ul> | <img src="../imagens/tela-menu-pf2.png" alt="O PF2" width="300"> |
| 💾 **SYSTEM > MEMORY e o logo pelo cabo** (desde a V4.6T)<ul><li>O **MEMORY** mostra o tamanho da flash e o espaço de código que sobra, o chip de dados e o livre dele, e a RAM.</li><li>O logo de abertura passa a ser gravado pelo cabo: o Tempra Link o grava e confere lendo de volta.</li><li>O código novo mora num arquivo próprio da flash, com espaço para crescer até 212 KB.</li></ul> | <img src="../imagens/tela-memory.png" alt="SYSTEM > MEMORY" width="300"> |
| 🎨 **Pasta STYLE** (desde a V4.7T)<ul><li>**THEME:** 8 cores para as telas, do GREEN de sempre ao NIGHT, todo vermelho, para o escuro.</li><li>**FREQ COLOR:** a cor da frequência grande. **S-METER:** o desenho da barra S.</li><li>As cores que avisam (o vermelho do TX, o âmbar de quem recebe, o ciano dos bancos) ficam.</li></ul> | <img src="../imagens/tela-tema-purple.png" alt="O tema PURPLE" width="300"> |
| 📟 **SYSTEM > KEYPAD, para o KSUN HF123D** (desde a V4.7T)<ul><li>O mesmo firmware serve no KSUN HF123D, que tem duas teclas a mais: em **HF123D**, a VFO/MR e a A/B funcionam, e as outras agem como nele ([a página do KSUN HF123D](ksun-hf123d.md)).</li><li>Trocar pergunta antes.</li></ul> | <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="300"> |
| 💡 **Laterais com a tela apagada** (desde a V4.7T)<ul><li>O primeiro toque só acende a tela, como nas teclas da frente, e o segundo faz a função.</li><li>O PTTB e o PTTC transmitem de primeira, como o PTT.</li></ul> | |
| 🎹 **Manipulador de Morse** (desde a V4.8T)<ul><li>O **TX KEYER** liga o manipulador de duas palhetas, IAMBIC A ou B: na tela principal, o PTT faz o ponto e o PF2, o traço ([como usar](radio.md#11-5-tx-keyer)).</li><li>Começa sempre no treino (**PRACT**), só no alto-falante; o PF3 liga a transmissão (**QSK**).</li><li>Transmite em FM TONE ou em CW. O CW ainda não foi medido num rádio.</li><li>Veio do [PR #6](https://github.com/tempraturbo/BajetonBJ8300/pull/6), do Hazok652.</li></ul> | <img src="../imagens/tela-morse-qsk.png" alt="O manipulador transmitindo" width="300"> |
| 💬 **Conversas de Morse e APRS** (desde a V4.8T)<ul><li>As telas MESSAGES guardam também o que você manda, em ciano.</li><li>No Tempra Link do PC e do celular, a página **Mensagens** mostra tudo como numa conversa, pelo Bluetooth, e manda mensagens, com a confirmação de entrega no APRS ([no PC](tempra-link.md#10-mensagens), [no celular](celular.md#4-mensagens)).</li></ul> | <img src="../imagens/tela-aprs-enviada.png" alt="Uma mensagem enviada, em ciano" width="300"> |
| 📶 **BJ-7800 e a BAND** (desde a V4.8T)<ul><li>O mesmo firmware para o Bajeton BJ-7800, com o SYSTEM > KEYPAD em **BJ-7800** ([a página do BJ-7800](bj-7800.md)). Ainda não testado num BJ-7800.</li><li>A tecla **BAND** dele pula entre sete faixas, de 27 a 462 MHz, e lembra o VFO em cada uma. Nos outros dois rádios, ela pode ir para uma lateral.</li></ul> | <img src="../imagens/tela-keypad-aviso-7800.png" alt="A pergunta do KEYPAD, com o BJ-7800" width="300"> |
| 🕹️ **Controle remoto**<ul><li>Pelo cabo, o Tempra Link mostra a tela do rádio ao vivo, desenhada no PC com o mesmo código da tela do firmware, e manda as teclas, com o toque longo, e o PTT.</li><li>Pelo Bluetooth, o mesmo, com a tela mais lenta e parada enquanto o PTT está apertado. A tela pelo Bluetooth chegou na V4.3T: até a V4.2T, o rádio perdia o fim de cada uma.</li><li>A tela do rádio pode ficar apagada com o remoto ligado, para poupar a bateria; uma tecla do rádio a acende.</li><li>Se o PC parar de mandar por 1 s, o rádio solta a tecla e o PTT sozinho ([o manual](tempra-link.md#9-controle-remoto)).</li></ul> | <img src="../imagens/tempralink-remoto.png" alt="O controle remoto no Tempra Link" width="300"> |
| 💻 **Tempra Link**<ul><li>O programa para Windows deste firmware, sem instalar nada.</li><li>Lê, edita e grava os 960 canais, os 16 bancos, as memórias do rádio de AM, FM e SSB, os ajustes do menu, os textos, o DTMF e o ROGER CUSTOM, e guarda um backup a cada leitura.</li><li>Grava o firmware pelo cabo, conferindo o arquivo antes, e baixa sozinho do GitHub a versão certa.</li><li>[O manual, com as telas](tempra-link.md).</li></ul> | <img src="../imagens/tempralink-canais.png" alt="O Tempra Link" width="300"> |
| 📊 **Espectro**<ul><li>**320 e 640 pontos** além dos 160 de fábrica, e **passo de 10 kHz**.</li><li>**Pico seguro**: a barra sobe na hora e desce aos poucos.</li><li>A coluna medida em branco, a frequência que roda no alto e a do pico de cada passada em verde, com o dBm.</li><li>A luz não apaga enquanto ele está na tela.</li></ul> | <img src="../imagens/tela-espectro.png" alt="Espectro" width="300"> |
| 🔌 **Driver do CHIRP próprio**<ul><li>Lê e grava os bancos (aba **Banks**), os nomes, o roger e o scramble novos, o WATCH, o VFO C, a pasta MIC, o CRYSTAL FINE, o BRIGHTNESS, o LIGHT PWM, o MODEM GAIN, a pasta AUDIO, o EQ, a pasta **APRS (SMS)**, a pasta **Morse**, o DECODE, o PF3 LONG, o THRESHOLD e o ROGER CUSTOM (as notas, só o Tempra Link grava).</li><li>Tudo numa sessão só pelo cabo; fica na lista do **Bajeton**.</li><li>Recusa gravar num rádio com o firmware de fábrica ou com um TEMPRA de outra versão ([como usar](chirp.md#-como-usar-o-chirp-com-este-firmware)).</li></ul> | |
| 🧰 **Comando estendido no cabo**<ul><li>Leitura do chip de dados inteiro (endereço de 24 bits).</li><li>Gravação só nas áreas do firmware novo: os bancos, o WATCH, o VFO C, o Morse, o APRS e o ROGER CUSTOM.</li><li>A leitura de `0x3F0000` responde a versão do firmware (`TEMPRA V4.2T`).</li><li>A serial a 460800 bauds.</li><li>É o que o Tempra Link e o driver do CHIRP usam.</li></ul> | |

### 🖥️ A tela nova, tela por tela

Desde a V2.0T, **todas** as telas do firmware de fábrica dão lugar a um tema escuro em verde, com
etiquetas coloridas e uma fonte própria:

| Tela | O que mudou |
|---|---|
| **Principal** (os dois lados) | O lado em evidência fica num **cartão de borda verde**, com o nome, o canal, a **frequência grande** (os dois últimos dígitos pequenos) e a **barra S** com o S escrito ao lado. O outro lado fica compacto, numa faixa fina, também com a barra e o S. Etiquetas coloridas: potência (**H** vermelho, **M** âmbar, **L** verde), FM/AM, tom (CT/DCS), banda estreita, deslocamento, scramble, zona, NO TX e os bancos da vigia (`BK03`, `BK+` ou `ALL`, em ciano, só em canal) |
| **Principal em SINGLE** | Só o lado A, da barra ao pé da tela: a frequência ainda maior, as etiquetas, a barra S larga e, com deslocamento, a frequência de transmissão embaixo |
| **Principal em TRIPLE** | O lado em evidência no cartão e os outros dois em faixas, na ordem A, B, C, cada uma com a letra, o texto e o canal (ou `VFO`). A faixa que está recebendo fica em âmbar, com o S no lugar do canal ([veja nas funções do rádio](radio.md#20-watch)) |
| **Barra de cima** | Mostra **só o que está ligado**: RX e TX numa etiqueta com bolinha (verde no RX, vermelha no TX), a escuta ligada (DW no DUAL, TW no TRIPLE), VOX, MO, a redução de ruído do microfone (NR) e a porta de ruído do RX (NG), na cor de sempre no DEFAULT e verde, amarela e vermelha no LOW, MID e HIGH, DTMF ST, Bluetooth e cadeado; a **tensão em volts** e a bateria, que fica com contorno vermelho e pisca quando está fraca. Com o menu aberto, recebendo, quem recebe numa caixa âmbar no lugar dos ícones |
| **Transmitindo** | A linha grande passa para a frequência de transmissão, e a barra mostra o **nível do microfone**, em vermelho, com MIC; a potência fica na etiqueta H/M/L |
| **Digitando** | A frequência entra no lugar dela, sobre a máscara `---.---`; o canal, na etiqueta do canal |
| **DTMF** (tecla `#`) | Uma caixa âmbar no lugar do cartão do lado em uso, com os dígitos |
| **Menus** | As pastas e os itens numa **janela âmbar** ([veja nas funções do rádio](radio.md#-índice)). O item aberto: a pasta e o número (`12-2`) numa etiqueta verde e o título; três opções, a do cursor num cartão e o **valor gravado marcado com um ponto verde**; mudando o valor, o cartão ganha a borda verde e as setas, sem piscar. Em cima, o lado em evidência resumido. Tudo na letra do menu, um pouco maior que a média |
| **Editor de texto** (NAME dos BANKS, CH NAME, a mensagem do Morse e as caixas do APRS) | O texto num cartão, em tamanho grande quando cabe e em duas linhas nas mensagens, com o cursor âmbar, quantos caracteres de quantos e o modo (`ABC` ou `123`, trocado pelo `#`) numa etiqueta âmbar |
| **APRS MESSAGES** | O FILTER (apagado quando a tecla 0 o desliga) e a página no alto, a mensagem ou o pacote decodificado num cartão, com o MORE em vermelho embaixo quando não cabe, o histórico embaixo, e no rodapé o P (o total de syncs) e as teclas: `#` MSG, `#` segurado TO, `0` FLT (o FILTER), OK OPEN, `*` OFF (apaga a tela) e EXIT segurado CLR (limpa o histórico). As caixas do `#` abrem por cima da metade de baixo, numa borda âmbar, com o título (MESSAGE TO SEND ou TO), o modo (`ABC` ou `123`) e quantos caracteres de quantos, e a tela fica atrás delas |
| **Morse MESSAGES** | A mesma tela do APRS, sem o FILTER e o P: o texto chega no cartão, palavra por palavra, e o rodapé mostra a velocidade lida (WPM). O `#` abre a caixa **SEND** por cima |
| **SENDING** | Só a palavra em vermelho, no meio da tela, enquanto o Morse ou o APRS vão ao ar |
| **Bancos** (ACTIVE e CHANNELS, na pasta BANKS) | Os bancos ligados, e os canais do banco aberto, em **âmbar**, com o nome do banco no título |
| **Rádio FM/AM/SSB** | Medidor S de 9 degraus, a banda numa etiqueta, a **frequência grande** com a unidade, um cartão com o número e o nome da memória (sem nome, `NO NAME`, no lugar do `Unknow`) ou, no modo frequência, a etiqueta `VFO` e `FREQUENCY MODE`, e **STEP, BW, LNA e BFO em quatro cartões**, o que está sendo mudado em âmbar. O `SEEK...` e a espera da partida (`RADIO STARTING...`) também no tema novo, e o menu dele em duas pastas, na janela do menu |
| **Espectro** | A frequência que roda em tamanho grande, pontos e passo em etiquetas, o **pico da passada em verde** com o dBm, o gráfico num painel com grade, a coluna medida em branco, a **linha do limite tracejada em âmbar** e as pontas da janela embaixo |
| **Scan QT** (EXIT segurado) | O título, o que ele procura (CTCSS / DCS) e o estado: SCANNING num cartão verde, STOP em âmbar e, desde a V4.5T, o tom achado no mesmo cartão, em âmbar (`136.5` no CTCSS, `D023N` no DCS) |
| **SIGNAL INFO** (TOOLS) | O título e o estado do squelch, e uma linha por medida: o RSSI em dBm e o S, a SNR em barra, o OFFSET, o TONE, o AUDIO em barra e em dB, os vizinhos (DN e UP), o NOISE e o GLITCH; o rodapé com o HOLD, o TRACK e o SET SQL |
| **WATERFALL** (TOOLS) | O centro grande com o começo e o fim da janela, o FM ou AM e o passo no título, e a cascata colorida pela força |
| **SSTV** (TOOLS) | O estado no título, o modo da última imagem, o tom que chega e o nível do microfone; a imagem, reduzida à tela, aparece enquanto chega |
| **QUICK ACCESS** (`0` segurado) | A lista das até 5 pastas e telas escolhidas, cada uma com o ícone dela, na janela âmbar das pastas |
| **MEMORY** (SYSTEM) | Três linhas, como as do VERSION: a flash e o espaço de código que sobra, o chip de dados e o livre dele, e a RAM |
| **Tensão** | Na partida (com a mensagem de partida em tensão) e segurando o `0` na tela inicial, a tensão aparece num cartão, em volts. Desde a V4.6T, o `0` segurado abre o QUICK ACCESS, e a tensão fica na barra de cima |

### ⚡ Melhorias

| O que | Detalhe |
|---|---|
| 💾 **Todo ajuste grava no OK** | A fábrica só gravava os ajustes ao fechar o menu. Agora cada OK que confirma um valor já o guarda no chip, e desligar com o menu aberto não perde nada |
| 🚀 **Espectro duas vezes mais rápido** | 160 pontos em ≈ 2,5 s. Parado num sinal achado, a seta de baixo continua a varredura, e a de cima sobe a linha do limite; ao entrar no espectro, a linha volta ao padrão de fábrica |
| 🟩 **Lado em evidência destacado** | O lado ativo fica num cartão de borda verde, com a frequência grande e a barra S; o outro fica compacto |
| 📻 **Rádio FM/AM/SSB** | A troca de modulação ficou ~2,5 s mais rápida, e os ajustes salvos (passo, largura, LNA, BFO e as memórias) são conferidos ao entrar e a cada troca: valor fora dos limites dos menus volta ao padrão |
| ↕️ **Setas do menu invertidas** | A seta de cima passa a subir na lista, em vez de avançar o valor |
| 🔤 **Textos em inglês revisados** | 25 cadeias corrigidas e padronizadas (ex.: `VOICEPRI` → `ENCRYPT`), o `TDR` virou `TRIPLE WATCH`, porque com o TRIPLE a escuta é tripla (desde a v202, `MULTI WATCH`), e o `TX-A/B` virou `TX SIDE`. O menu `VERSION` mostra `Firmware: V4.8T` |
| 🏷️ **Nomes claros no menu** | Os nomes curtos de fábrica viraram nomes que dizem o que o item faz, iguais aos do Baofeng UV-17L: `SQL` é `SQUELCH`, `STE` é `TAIL CUT`, `BCL` é `BUSY LOCK`, `TXP` é `TX POWER`, `W/N` é `BANDWIDTH`, `TOT` é `TX TIMEOUT` e `MDF-A` é `SHOW A`, entre outros. A [tabela das pastas](radio.md#-índice) traz todos, e a [seção 35](../engenharia-reversa.md#35-os-nomes-do-menu-desde-a-v141) lista o nome antigo de cada um |
| 📶 **Bluetooth no TX** | O de fábrica desliga o Bluetooth a cada PTT, e o celular perdia o controle remoto. Com uma ligação aberta, ele agora fica ligado; sem ligação, é como de fábrica |
| 📶 **Nome no Bluetooth** | O rádio aparece como **BJ8300-TEMPRA**, no lugar do walkie-talkie de fábrica (desde a V4.3T), e como **HF123D-TEMPRA** ou **BJ7800-TEMPRA**, conforme o SYSTEM > KEYPAD (desde a V4.8T). O Tempra Link do PC e o do celular procuram só os nomes que terminam em -TEMPRA |
| 🔌 **A velocidade do cabo no menu**<ul><li>Em **SYSTEM > CABLE SPEED**, desde a V4.3T: **57600** (o padrão, a de fábrica), **115200** ou **460800**.</li><li>Escolher outra grava e reinicia o rádio; se o cabo deixar de conversar, volte à última que funcionou.</li><li>Da V4.0T à V4.2T o cabo ia sempre a 460800, e com alguns cabos nem o Tempra Link nem o CHIRP conversavam ([issues #1 e #3](https://github.com/tempraturbo/BajetonBJ8300/issues/1)).</li><li>O Tempra Link e o driver do CHIRP acham a velocidade sozinhos, e o Tempra Link a mostra no canto da janela.</li></ul> | <img src="../imagens/tela-cable-speed.png" alt="SYSTEM > CABLE SPEED" width="300"> |
| 👁️ **MULTI WATCH, TX SIDE e RX WAKE** (desde a V4.6T)<ul><li>O TRIPLE WATCH virou **MULTI WATCH**, porque liga a escuta no DUAL e no TRIPLE.</li><li>O **TX SIDE** vale também com a escuta desligada, e o PTT do rádio o segue com o PTTB e o PTTC nas laterais; a vigia que não existe fica no lado em evidência.</li><li>O **RX WAKE** em OFF: o RX não acende a tela apagada, só uma tecla ou o PTT.</li><li>Num canal sem TX, o lado da TX fica à vista com o aviso até soltar o PTT.</li></ul> | <img src="../imagens/tela-menu-txabc.png" alt="O TX SIDE" width="300"> |

### 🐞 Correções

| Problema da V0.12 | Na V4.8T |
|---|---|
| Ao abrir o menu, a tela piscava preta com um traço branco no meio antes do menu | O menu aparece direto |
| Os ajustes do menu só iam para o chip ao fechar o menu: desligado com ele aberto, o que mudou se perdia | Cada OK grava na hora |
| O medidor de sinal tinha 5 degraus e já enchia num sinal fraco (entre −117 e −96 dBm) | A barra S, do chiado (S1) a S9+60 |
| Com o menu aberto, ao receber, o lado em evidência aparecia por cima da janela no formato antigo (e a C saía como B) | Não aparece mais; a barra de cima mostra quem recebe |
| Durante o scan, a barra de sinal ficava congelada no último canal achado, e o número do canal descasava do nome | A tela acompanha cada canal da varredura |
| Na partida com a tensão, e segurando o `0`, o texto `   Voltage` tinha a tensão escrita por cima, e o "ge" sumia | `VOLTAGE` inteiro, com a tensão num cartão |
| Nome de canal gravado pelo CHIRP abria no editor com `?` no fim e `12/12`: o editor contava os bytes de preenchimento | O editor conta só as letras, como a tela já mostrava |
| No rádio, estação sem nome aparecia como `Unknow` | `NO NAME` na memória sem nome, e `VFO` com `FREQUENCY MODE` no modo frequência |
| O MO (PF3 segurada), com portadora no outro lado da escuta, abria aquele lado, e o medidor piscava cheio | Abre sempre o lado em evidência, e a barra S começa vazia e lê o sinal |
| O TX TIMEOUT cortava no dobro do tempo escolhido: com 15S, em 30 s | Corta no tempo escolhido |
| O MO (PF3 segurada) não voltava depois de uma transmissão no meio | Volta, se a tecla ainda estiver apertada |
| O alarme só parava com o PTT ou com a tecla do SOS | Qualquer tecla o para |
| Transmitindo com a tela apagada, o primeiro toque nas teclas da frente só a acendia | Acende e já toca o tom |

### ➖ Removido

| O que | Por quê |
|---|---|
| Itens de menu `ZONE` e `Zone Or Channel` | Os bancos fazem o papel das zonas, com mais liberdade. A função de zona continua no firmware, e o driver do CHIRP sempre grava **Full Channel**, para o rádio nunca ficar preso em modo zona |
| As vozes e o item `VOICE` | A pedido: o rádio deixa de falar os números e os modos, e o espaço delas guarda parte do código novo |
| O idioma chinês e o item `LANGUAGE` | A tela nova só tem letras latinas; o rádio fica sempre em inglês |
| O item `CH-C` | A C virou um lado completo: o canal dela se escolhe com a tecla A/B, como no A e no B. O CHIRP ainda o grava |
| As minúsculas (`abc`) no editor de nome | A fonte só tem maiúsculas: ficam `ABC` e `123` |

### 🆕 O que a V4.8T trouxe ao menu

As pastas são as mesmas 20 da V4.7T. A **MORSE** ganhou cinco itens, e os que ela tinha mudaram de número: o SPEED passou de 11-2 a 11-3, e
o TONE, de 11-3 a 11-4.

- **[MORSE > TX KEYER](radio.md#11-5-tx-keyer)**, novo: o manipulador, em OFF, IAMBIC A ou IAMBIC B. Com ele vêm:
  - [TX QSK](radio.md#11-7-tx-qsk): o treino ou a transmissão, que o PF3 também troca;
  - [TX MODE](radio.md#11-6-tx-mode): FM TONE ou CW;
  - [QSK DELAY](radio.md#11-2-qsk-delay): no CW, a espera antes de voltar a receber;
  - [TX REVERSE](radio.md#11-8-tx-reverse): troca as palhetas.
- **[SYSTEM > KEYPAD](radio.md#16-5-keypad):** a opção **BJ-7800**.
- **[KEYS > PF2, PF2 LONG, PF3 e PF3 LONG](radio.md#9-3-pf2):** a função **BAND**.
- **As mensagens que você manda** ficam no histórico das telas MESSAGES, em ciano. A sua, repetida por um digipeater, não entra de novo.
- **O SEND do Morse e o do APRS** saem na vigia do [TX SIDE](radio.md#20-3-tx-side), como o PTT. A confirmação automática do APRS sai na
  vigia em que a mensagem chegou.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-morse-pract.png" alt="O manipulador no treino" width="260"> | <img src="../imagens/tela-morse-qsk.png" alt="O manipulador transmitindo" width="260"> | <img src="../imagens/tela-morse.png" alt="A pasta MORSE" width="260"> |
| **PRACT:** o treino, só no alto-falante | **QSK:** o que você bate vai ao ar | **A pasta MORSE,** com os itens novos |
| <img src="../imagens/tela-morse-enviada.png" alt="Uma mensagem de Morse enviada" width="260"> | <img src="../imagens/tela-aprs-enviada.png" alt="Uma mensagem de APRS enviada" width="260"> | <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="260"> |
| **O Morse enviado,** em ciano | **O APRS enviado,** com o destino | **SYSTEM > KEYPAD:** os três rádios |

### 🆕 O que a V4.7T trouxe ao menu

A V4.7T tem 20 pastas. A **STYLE** é a 15, e as de depois andaram um número: a SYSTEM é a 16, a TONES a 17, a TOOLS a 18, a
TX a 19 e a WATCH a 20.

- **[STYLE](radio.md#15-style)**, nova:
  - THEME: GREEN, a cor de sempre, BLUE, CYAN, PURPLE, PINK, ORANGE, GRAY e NIGHT, todo vermelho, para o escuro;
  - FREQ COLOR: a frequência grande em WHITE, THEME, AMBER ou CYAN;
  - S-METER: CLASSIC, THEME ou SOLID, também nas barrinhas das outras vigias.
- **[SYSTEM > KEYPAD](radio.md#16-5-keypad)**, novo: BJ-8300 ou HF123D, para o [KSUN HF123D](ksun-hf123d.md), que tem duas
  teclas a mais na frente. O MEMORY, o RESET e o VERSION passaram a 16-6, 16-7 e 16-8.
- **TOOLS > WATERFALL:** o gráfico de cima anda durante a medição, cada passada vira uma linha com o dobro da altura, e a
  espera por ponto caiu de 6 para 4 ms.
- **As laterais com a tela apagada:** o primeiro toque só a acende, como nas teclas da frente; o PTTB e o PTTC transmitem de
  primeira.
- **O QUICK ACCESS bipa** com o KEY BEEP ligado, e as telas da TOOLS ganharam o ícone dela na lista.
- **Mais fácil de ler:** as linhas do menu mais separadas, o vermelho das etiquetas mais claro e o rodapé do APRS e do Morse
  longe da borda.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-style.png" alt="A pasta STYLE" width="260"> | <img src="../imagens/tela-tema-blue.png" alt="O tema BLUE" width="260"> | <img src="../imagens/tela-tema-night.png" alt="O tema NIGHT" width="260"> |
| **A pasta STYLE:** a cor da frequência, a barra S e o tema | **O tema BLUE,** um dos oito | **O NIGHT:** tudo em vermelho, para o escuro |
| <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="260"> | <img src="../imagens/tela-keypad-aviso.png" alt="A pergunta do KEYPAD" width="260"> | <img src="../imagens/tela-waterfall.png" alt="A WATERFALL" width="260"> |
| **SYSTEM > KEYPAD:** o teclado do BJ-8300 ou o do HF123D (o do BJ-7800 é da V4.8T) | **A pergunta** antes de trocar o teclado | **A WATERFALL,** com as linhas mais altas |

### 🆕 O que a V4.6T trouxe ao menu

A V4.5T tinha 17 pastas. A V4.6T tem 19, e os números das que vêm depois da SCAN mudaram:

- **SQL**, nova: HANG TIME, MODE, NORMAL LEVEL, SNR LEVEL, TAIL CUT, VOICE LEVEL. O SNR LEVEL (25% a 70%) e o VOICE
  LEVEL (25 a 70 dB) usam os números da SIGNAL INFO.
  - O NORMAL LEVEL é o antigo SQUELCH.
  - O MODE escolhe o squelch: NORMAL, o de fábrica; SNR, pela relação sinal/ruído; VOICE, só com fala.
  - O HANG TIME segura o áudio aberto de 0,5 a 3 s depois que o sinal some.
  - O SQUELCH e o TAIL CUT saem da AUDIO.
- **TX > ROGER** ganha CUSTOM 1 a 3 (três melodias do Tempra Link) e SOUND 1 a 3 (até 3 s de um MP3 ou WAV, que o
  Tempra Link grava).
- **SCAN** ganha:
  - o RESUME TIME, de 1 a 15 s, o tempo até a busca voltar a andar (5 s é o de fábrica);
  - o SCAN LAMP, que acende a luz quando a busca para;
  - o STOP BEEP, um bip-bip agudo nessa hora.
- **TOOLS**, nova:
  - FLASHLIGHT, NOAA e RADIO (desde a v199): o OK faz o que a lateral programada assim faria (a lanterna de tela, que
    o EXIT, o PF2 ou o PF3 apagam; o NOAA; o rádio AM/FM/SSB), indo direto do menu à função (v200);
  - SIGNAL INFO: a força, a relação sinal/ruído, o desvio de frequência de quem transmite, o tom, os canais vizinhos,
    o TRACK, que corrige o desvio sozinho, e o `#` (SET SQL), que põe o THRESHOLD, o SNR LEVEL e o VOICE LEVEL logo
    abaixo do sinal da tela;
  - SPECTRUM: abre o espectro, que antes só abria por uma tecla lateral programada como SPECTRUM;
  - WATERFALL: a cascata em volta da frequência, com as teclas do espectro (o OK troca o passo, o `*` o
    FM e AM, os números digitam o centro) e o `#`, que congela;
  - SSTV: decodifica imagens de SSTV pelo microfone, com o som tocado perto do rádio (até a v197, a pasta SSTV).
- **KEYS > QUICK ACCESS**, novo: até 5 pastas do menu ou telas da TOOLS, na ordem que você escolher, a um toque.
  - Segurar o `0` na tela principal abre a lista, e o PF2, o PF2 LONG, o PF3 e o PF3 LONG também, programados como
    QUICK ACCESS. O número ou as setas e o OK abrem; o EXIT de uma pasta aberta por ela volta à lista, com o cursor
    no último destino. Sem tecla, ela fecha no MENU EXIT TIME, como os menus (v200).
  - No item, as 5 vagas: escolher numa vaga o que já está em outra troca as duas de lugar.
  - Com nada escolhido, a lista mostra uma ajuda, e o OK vai direto às vagas.
  - Segurar o `0` mostrava a tensão, que continua na barra de cima.
- **Cada pasta tem um ícone próprio**, no título dela e nas listas do QUICK ACCESS.
- **KEYS > PF2, PF2 LONG, PF3 e PF3 LONG** (desde a v200): as quatro laterais têm as mesmas 10 funções, RADIO, TX POWER,
  SCAN, SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT e QUICK ACCESS.
  - O **PTTB**, só no PF2 LONG, e o **PTTC**, só no PF3 LONG: segurando a tecla, do tempo do toque longo até soltar, o
    rádio transmite na vigia B ou na C, como com o PTT. O toque rápido faz a função do curto.
  - Sem a vigia (a C no DUAL, e o B e a C no SINGLE), eles transmitem como o PTT do rádio. O PTT do rádio segue o
    `TX SIDE`, com eles configurados ou não (desde a v201).
  - As outras funções do longo agem uma vez, no tempo do toque longo.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-quick-access.png" alt="A lista do QUICK ACCESS" width="260"> | <img src="../imagens/tela-tools.png" alt="A pasta TOOLS" width="260"> | <img src="../imagens/tela-menu-pf2.png" alt="O PF2 no QUICK ACCESS" width="260"> |
| **A lista do QUICK ACCESS**, aberta pelo `0` segurado: as pastas e as telas escolhidas, com o ícone de cada uma | **A pasta TOOLS**, com a FLASHLIGHT, o NOAA e o RADIO (v199), que só as laterais faziam | **O PF2** com as funções novas: MONITOR, FLASHLIGHT e QUICK ACCESS, em todas as laterais (v200) |
| <img src="../imagens/tela-signal-info.png" alt="A SIGNAL INFO" width="260"> | <img src="../imagens/tela-waterfall.png" alt="A WATERFALL" width="260"> | <img src="../imagens/tela-sstv.png" alt="O SSTV" width="260"> |
| **A SIGNAL INFO:** a força em dBm e em S, a SNR, o desvio de quem transmite (OFFSET), o tom e os vizinhos; o `*` liga o TRACK, e o `#` é o SET SQL | **A WATERFALL:** a cascata em volta do centro, com o passo e o FM ou AM no título; o `#` congela | **O SSTV:** o som tocado perto do microfone, com o modo da última imagem e o nível do microfone embaixo |

### 🆕 O que a V3.0T trouxe ao menu

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-audio.png" alt="A pasta AUDIO" width="260"> | <img src="../imagens/tela-eq.png" alt="O EQ BASS aberto" width="260"> | <img src="../imagens/tela-aprs.png" alt="A pasta APRS (SMS)" width="260"> |
| **A pasta AUDIO:** o EQ, o EXPANDER, a NOISE GATE e a DE-EMPHASIS da recepção (o SQUELCH e o TAIL CUT foram para a pasta SQL na V4.6T) | **O EQ BASS aberto,** em +2 dB: os graves de −3 a +4 dB; os agudos, de −1 a +4 dB | **A pasta APRS (SMS)** (desde a V3.2T; o nome é da V3.6T): o indicativo, o DECODE, a tela MESSAGES, o PATH, o SSID e o destinatário (TO) |

- **EQ BASS e EQ TREBLE:** na AUDIO valem para o que se ouve, na MIC para o que se transmite. DEFAULT é o de
  fábrica, que já corta 1 dB dos graves na recepção e um pouco dos agudos na transmissão.
- **EXPANDER:** o gêmeo do compressor, no áudio recebido: abaixo de um nível, cada dB a menos vira 2, 3 ou 4
  (LOW, MID, HIGH). Desfaz a compressão de quem transmite com compander e cala o chiado nas pausas.
- **NOISE GATE:** corta o áudio abaixo de um nível (OFF, LOW, DEFAULT, MID, HIGH, do que menos corta ao que
  mais corta). DEFAULT é o de fábrica.
- **DE-EMPHASIS:** ON é o de fábrica; OFF deixa o áudio de FM bem mais agudo.
- **MORSE:** o MESSAGES lê o Morse que chega, e o `#` dele abre a caixa da mensagem (até 37 caracteres). O SPEED vai de 5 a
  40 wpm, e o TONE, de 400 a 1200 Hz ([veja abaixo](radio.md#11-1-messages)).
- **CALIBRATION:** o LIGHT PWM (a frequência do PWM que escurece a luz, para fugir da interferência), o
  MODEM GAIN (o ganho do modem que a tela MESSAGES usa) e, desde a V3.2T, o RX GAIN (o ganho do receptor).
