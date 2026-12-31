# 📻 As funções do rádio

<p align="center">
  <a href="radio.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

O manual do Bajeton BJ-8300, do [Bajeton BJ-7800](bj-7800.md) e do [KSUN HF123D](ksun-hf123d.md) com o firmware TEMPRA
**V4.8T**: o teclado, a tela principal, o menu e cada item das 20 pastas, na ordem em que aparecem no rádio. O número de cada item (`14-2`) é o mesmo que se digita no menu para ir direto a ele. O
que mudou de uma versão para outra fica na página [Versões](versoes.md).

## 📑 Índice

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [🔢 O teclado e os atalhos](#-o-teclado-e-os-atalhos)
- [📺 A tela principal](#-a-tela-principal)
- [📁 Como usar o menu](#-como-usar-o-menu): [O editor de texto](#o-editor-de-texto)
- [1 APRS (SMS)](#1-aprs-sms): [CALLSIGN](#1-1-callsign) · [DECODE](#1-2-decode) · [MESSAGES](#1-3-messages) · [PATH](#1-4-path) · [SSID](#1-5-ssid) · [TO](#1-6-to)
- [2 AUDIO](#2-audio): [DE-EMPHASIS](#2-1-de-emphasis) · [EQ BASS](#2-2-eq-bass) · [EQ TREBLE](#2-3-eq-treble) · [EXPANDER](#2-4-expander) · [NOISE GATE](#2-5-noise-gate)
- [3 BANKS](#3-banks): [ACTIVE](#3-1-active) · [CHANNELS](#3-2-channels) · [NAME](#3-3-name)
- [4 CALIBRATION](#4-calibration): [CRYSTAL FINE](#4-1-crystal-fine) · [LIGHT PWM](#4-2-light-pwm) · [MODEM GAIN](#4-3-modem-gain) · [RX GAIN](#4-4-rx-gain)
- [5 CH MEMORY](#5-ch-memory): [CH NAME](#5-1-ch-name) · [DELETE](#5-2-delete) · [SAVE](#5-3-save)
- [6 CHANNEL](#6-channel): [BANDWIDTH](#6-1-bandwidth) · [BUSY LOCK](#6-2-busy-lock) · [ENCRYPT](#6-3-encrypt) · [RX MODULATION](#6-4-rx-modulation) · [SCRAMBLE](#6-5-scramble) · [STEP](#6-6-step) · [TX POWER](#6-7-tx-power)
- [7 DISPLAY](#7-display): [BACKLIGHT TIME](#7-1-backlight-time) · [BRIGHTNESS](#7-2-brightness) · [MENU EXIT TIME](#7-3-menu-exit-time) · [POWER-ON MSG](#7-4-power-on-msg) · [SHOW A](#7-5-show-a) · [SHOW B](#7-6-show-b) · [SHOW C](#7-7-show-c)
- [8 DTMF](#8-dtmf): [DTMF CODE](#8-1-dtmf-code) · [DTMF DELAY](#8-2-dtmf-delay) · [DTMF GROUP](#8-3-dtmf-group) · [DTMF SIDETONE](#8-4-dtmf-sidetone)
- [9 KEYS](#9-keys): [AUTOLOCK](#9-1-autolock) · [KEY BEEP](#9-2-key-beep) · [PF2](#9-3-pf2) · [PF2 LONG](#9-4-pf2-long) · [PF3](#9-5-pf3) · [PF3 LONG](#9-6-pf3-long) · [QUICK ACCESS](#9-7-quick-access)
- [10 MIC](#10-mic): [COMPRESSOR](#10-1-compressor) · [EQ BASS](#10-2-eq-bass) · [EQ TREBLE](#10-3-eq-treble) · [MIC AGC](#10-4-mic-agc) · [MIC GAIN](#10-5-mic-gain) · [NOISE REDUCTION](#10-6-noise-reduction)
- [11 MORSE](#11-morse): [MESSAGES](#11-1-messages) · [QSK DELAY](#11-2-qsk-delay) · [SPEED](#11-3-speed) · [TONE](#11-4-tone) · [TX KEYER](#11-5-tx-keyer) · [TX MODE](#11-6-tx-mode) · [TX QSK](#11-7-tx-qsk) · [TX REVERSE](#11-8-tx-reverse)
- [12 REPEATER](#12-repeater): [Receber numa frequência e transmitir em outra](#receber-numa-frequência-e-transmitir-em-outra) · [OFFSET](#12-1-offset) · [RPT TAIL CUT](#12-2-rpt-tail-cut) · [RPT TAIL DELAY](#12-3-rpt-tail-delay) · [TONE BURST](#12-4-tone-burst) · [TX SHIFT](#12-5-tx-shift)
- [13 SCAN](#13-scan): [RESUME TIME](#13-1-resume-time) · [SCAN ADD](#13-2-scan-add) · [SCAN LAMP](#13-3-scan-lamp) · [SCAN RESUME](#13-4-scan-resume) · [STOP BEEP](#13-5-stop-beep) · [THRESHOLD](#13-6-threshold)
- [14 SQL](#14-sql): [HANG TIME](#14-1-hang-time) · [MODE](#14-2-mode) · [NORMAL LEVEL](#14-3-normal-level) · [SNR LEVEL](#14-4-snr-level) · [TAIL CUT](#14-5-tail-cut) · [VOICE LEVEL](#14-6-voice-level)
- [15 STYLE](#15-style): [FREQ COLOR](#15-1-freq-color) · [S-METER](#15-2-s-meter) · [THEME](#15-3-theme)
- [16 SYSTEM](#16-system): [ALARM MODE](#16-1-alarm-mode) · [BATTERY SAVE](#16-2-battery-save) · [BLUETOOTH](#16-3-bluetooth) · [CABLE SPEED](#16-4-cable-speed) · [KEYPAD](#16-5-keypad) · [MEMORY](#16-6-memory) · [RESET](#16-7-reset) · [VERSION](#16-8-version)
- [17 TONES](#17-tones): [RX CTCSS](#17-1-rx-ctcss) · [RX DCS](#17-2-rx-dcs) · [TX CTCSS](#17-3-tx-ctcss) · [TX DCS](#17-4-tx-dcs)
- [18 TOOLS](#18-tools): [FLASHLIGHT](#18-1-flashlight) · [NOAA](#18-2-noaa) · [RADIO](#18-3-radio) · [SIGNAL INFO](#18-4-signal-info) · [SPECTRUM](#18-5-spectrum) · [SSTV](#18-6-sstv) · [WATERFALL](#18-7-waterfall)
- [19 TX](#19-tx): [ROGER](#19-1-roger) · [TX TIMEOUT](#19-2-tx-timeout) · [VOX](#19-3-vox) · [VOX DELAY](#19-4-vox-delay)
- [20 WATCH](#20-watch): [MULTI WATCH](#20-1-multi-watch) · [RX WAKE](#20-2-rx-wake) · [TX SIDE](#20-3-tx-side) · [WATCH](#20-4-watch)
- [🔒 O que a gravação do firmware não muda](#-o-que-a-gravação-do-firmware-não-muda)
<!-- /indice -->

## 🔢 O teclado e os atalhos

| Tecla | Toque | Segurada (1 s) |
|---|---|---|
| **PTT** | transmite, pela vigia que o [TX SIDE](#20-3-tx-side) escolhe | – |
| **MENU** | abre o [menu](#-como-usar-o-menu); dentro dele, é o OK | troca entre VFO e canal; na tela do [rádio AM/FM/SSB](#18-3-radio), entre a frequência e as memórias |
| **▲ ▼** | andam um passo no VFO, ou um canal | repetem |
| **EXIT** (A/B) | troca a vigia em evidência: A → B → C → A (no SINGLE, fica no A); no menu, volta | abre o **scan QT**, que acha o tom CTCSS ou DCS de quem está transmitindo e o mostra no cartão do estado |
| **0 a 9** | digitam a frequência (no VFO) ou o número do canal | **0**: o [QUICK ACCESS](#9-7-quick-access) · **1**: o [espectro](#18-5-spectrum) · **2 a 9**: um item do menu direto, sem passar pelas pastas (o menu rápido de fábrica) |
| **\*** | durante a busca, para a busca | liga a busca (SCAN) |
| **#** | abre a caixa do DTMF; durante a busca, para a busca | trava e destrava o teclado (o cadeado na barra de cima) |
| **PF2** (lateral) | a função escolhida em [PF2](#9-3-pf2) | a de [PF2 LONG](#9-4-pf2-long) |
| **PF3** (lateral) | a função escolhida em [PF3](#9-5-pf3) | a de [PF3 LONG](#9-6-pf3-long) |

- **Com a tela apagada,** o primeiro toque só a acende, nas teclas da frente e nas laterais, e o segundo faz a função. O
  PTT, o PTTB e o PTTC transmitem de primeira. **Transmitindo,** a tecla acende a tela e já toca o tom, no mesmo toque.
- **Num KSUN HF123D,** com o [KEYPAD](#16-5-keypad) em HF123D, a VFO/MR e a A/B também funcionam, e algumas teclas
  mudam: [a tabela do KSUN HF123D](ksun-hf123d.md#-as-teclas). **Num BJ-7800,** com o KEYPAD em BJ-7800, é igual, com a
  tecla **BAND** a mais: [a tabela do BJ-7800](bj-7800.md#-as-teclas).
- **Com o manipulador de Morse ligado** ([TX KEYER](#11-5-tx-keyer)), o PTT, o PF2 e o PF3 viram as teclas dele na tela
  principal.
- **Os números segurados (2 a 9)** abrem um item só, já aberto para mudar o valor; o EXIT fecha. O SAVE do CH MEMORY é
  um deles.
- **Nas telas da TOOLS e nas telas MESSAGES,** as teclas mudam de função; cada uma está explicada no item dela.
- **Nos editores de texto,** as teclas digitam letras ([o editor](#o-editor-de-texto)).

## 📺 A tela principal

<a id="-a-cara-nova"></a>

| | |
|:---:|:---:|
| <img src="../imagens/tela-inicio.png" alt="A tela principal" width="360"> | <img src="../imagens/tela-single.png" alt="A tela principal em SINGLE" width="360"> |
| **DUAL:** o lado em evidência num cartão de borda verde, com o nome, o canal, a frequência grande e a barra S; o outro lado, compacto, numa faixa | **SINGLE:** só o lado A, da barra ao pé da tela, com a frequência ainda maior e, com deslocamento, a frequência de transmissão embaixo |
| <img src="../imagens/tela-triple-a.png" alt="TRIPLE com o A em evidência" width="360"> | <img src="../imagens/tela-triple-c-recebendo.png" alt="TRIPLE com a C recebendo" width="360"> |
| **TRIPLE:** o lado em evidência no cartão e os outros dois em faixas, na ordem A, B, C, cada uma com a letra, o texto e o canal | **Quem recebe** fica em âmbar, com o S no lugar do canal |

- **Quantas vigias** aparecem (SINGLE, DUAL ou TRIPLE) é o [WATCH](#20-4-watch). A C é um lado completo, em VFO ou em
  canal, como o A e o B.
- **A barra S** tem 24 segmentos: 2 por S, do S1 ao S9, e 1 por 10 dB acima, até o S9+60. O S escrito ao lado fica verde
  até o S3, amarelo até o S8 e vermelho do S9 para cima. Transmitindo, ela mostra o nível do microfone, com MIC.
- **As etiquetas** embaixo da frequência: a potência (**H** vermelho, **M** âmbar, **L** verde), FM ou AM, **AIR** de 108
  a 136 MHz, o tom (CT ou DCS; transmitindo, o de TX em vermelho), a banda estreita, o deslocamento, o scramble, **NO TX**
  em vermelho num canal gravado sem TX e, em canal, os bancos da vigia em ciano (`BK03` com um banco, `BK+` com mais de
  um, `ALL` sem banco).
- **A barra de cima** mostra só o que está ligado: RX (bolinha verde) e TX (vermelha), a escuta ligada (DW no DUAL, TW no
  TRIPLE), VOX, MO (o monitor), NR (a redução de ruído do microfone) e NG (a porta de ruído), DTMF ST, o Bluetooth, o
  cadeado, a tensão em volts e a bateria, que fica com contorno vermelho e pisca quando está fraca. Com o
  [manipulador](#11-5-tx-keyer) ligado, **PRACT** (âmbar, o treino) ou **QSK** (vermelho, transmite) toma o lugar da VOX, da
  MO e do DTMF ST.
- **As cores** da tela, da frequência e da barra S se escolhem na pasta [STYLE](#15-style).
- **Digitando,** a frequência entra no lugar dela, sobre a máscara `---.---`, e o canal, na etiqueta do canal.
- **Recebendo com o menu aberto,** a barra de cima mostra, numa caixa âmbar, a letra e o nome de quem recebe.

<p align="center"><img src="../imagens/tela-menu-recebendo.png" alt="Quem recebe, com o menu aberto" width="360"></p>

## 📁 Como usar o menu

<a id="-menu-novo-tudo-em-pastas"></a>

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-menu-pastas.png" alt="As pastas do menu" width="260"> | <img src="../imagens/tela-menu-itens.png" alt="Os itens de uma pasta" width="260"> | <img src="../imagens/tela-menu.png" alt="Um item aberto" width="260"> |
| **As pastas:** ▲▼ escolhem, os itens dela aparecem embaixo, e os pontinhos mostram qual das 20 está escolhida | **Dentro da pasta:** o item do cursor num cartão e o valor dele embaixo, em verde; quando a lista não cabe, as setas e a barra mostram que tem mais | **O item aberto:** a pasta e o número (`3-1`) numa etiqueta, o valor gravado marcado com um ponto verde e, em cima, o lado em evidência resumido |

- **MENU** abre as pastas, que ficam em ordem alfabética, e o menu reabre na última pasta usada.
- **OK** abre a pasta e, nela, já abre o item para mudar o valor. Gravando ou cancelando, volta para a pasta, no mesmo
  item. **EXIT** volta para as pastas, e de novo sai do menu.
- **O número digitado** vai direto: `3` escolhe a pasta 3 e, dentro dela, `2` vai ao item `3-2`.
- **Cada OK que grava um valor** já o guarda no chip: desligar com o menu aberto não perde nada.
- **Os itens de marcar vários** (o ACTIVE e o CHANNELS dos BANKS) gravam a cada OK e continuam abertos; o EXIT volta.
- **Os itens só de leitura** (o VERSION e o MEMORY) abrem e saem pelo EXIT.
- **Sem tecla,** o menu fecha sozinho no [MENU EXIT TIME](#7-3-menu-exit-time).
- **Cada pasta tem um ícone,** no título dela e na lista do [QUICK ACCESS](#9-7-quick-access).

### O editor de texto

<p align="center"><img src="../imagens/tela-editor.png" alt="O editor de texto" width="360"></p>

Os nomes (de canal, de banco, de memória), as mensagens e o indicativo se escrevem no mesmo editor: o texto num cartão,
o cursor âmbar, quantos caracteres de quantos e o modo (`ABC` ou `123`) numa etiqueta.

- **As teclas** digitam como num celular antigo: o 2 é `A B C`, o 3 é `D E F`, e assim por diante; o `#` troca entre
  `ABC` e `123`.
- **O 0** começa no espaço e traz `- / = + @ ( ) * #`.
- **O EXIT** apaga a última letra; com a caixa vazia, ou segurado, sai sem gravar. **O OK** grava.
- Só há maiúsculas. As mensagens vão a 37 caracteres, em duas linhas.

## 1 APRS (SMS)

Mensagens de APRS: o seu indicativo, o caminho, o destinatário e a tela onde as mensagens chegam e de onde saem. O
rádio gera o AFSK de 1200 bps e o põe na entrada do microfone, como um TNC de placa de som: o APRSdroid e os TNCs leem.

<p align="center"><img src="../imagens/tela-aprs.png" alt="A pasta APRS (SMS)" width="360"></p>

### 1-1 CALLSIGN

O seu indicativo, sem o SSID, até 6 caracteres, no editor de texto. Sem ele, o `#` da tela MESSAGES pede o indicativo
antes da mensagem, e nada vai ao ar sem pacote.

### 1-2 DECODE

Como a tela MESSAGES mostra o que chega: **ON** decodifica a mensagem, a posição, o tempo, os objetos e o Mic-E; **OFF**
mostra o pacote como veio.

**Valores:** ON, OFF.

### 1-3 MESSAGES

<a id="-a-tela-messages-do-aprs-na-v32t"></a>

A tela onde as mensagens chegam e de onde saem.

| | |
|:---:|:---:|
| <img src="../imagens/tela-aprs-rx.png" alt="A tela MESSAGES" width="360"> | <img src="../imagens/tela-aprs-caixa-mensagem.png" alt="A caixa MESSAGE TO SEND" width="360"> |
| **A tela:** a mensagem recebida num cartão, com o MORE embaixo quando não cabe, o histórico embaixo e, no rodapé, o P (o total de syncs) e as teclas | **O `#`** abre a caixa **MESSAGE TO SEND**, com a última mensagem e até 37 caracteres; a primeira tecla troca tudo |
| <img src="../imagens/tela-aprs-caixa-to.png" alt="A caixa TO" width="360"> | <img src="../imagens/tela-aprs-rx-sem-filtro.png" alt="A tela com o FILTER desligado" width="360"> |
| **O `#` segurado** (0,6 s) abre a caixa **TO**, com o destinatário gravado | **O 0** desliga o FILTER, para comparar |

- **As teclas:** `#` a mensagem, `#` segurado o TO, `0` o FILTER, OK abre a mensagem inteira, `*` apaga a tela e o EXIT
  segurado limpa o histórico.
- **As cores:** em branco, o que chega; em âmbar, o que chega para o seu indicativo; em **ciano**, o que você mandou, que entra no
  histórico depois de ir ao ar. A sua mensagem repetida por um digipeater não entra de novo.
- **O envio:** o OK da caixa manda a mensagem ao [TO](#1-6-to) (vazio, ela vai como status), com um número novo, pela vigia do
  [TX SIDE](#20-3-tx-side). O ack automático sai na vigia que recebeu. O rádio
  só transmite com o menu fechado: depois do envio, e do ack automático do que chega para o seu indicativo, a tela
  MESSAGES reabre sozinha. Uma tecla ou o PTT nesse meio interrompem a volta. Enquanto vai ao ar, a tela mostra só
  **SENDING**.
- **O FILTER:** a tela abre com FM, o filtro largo, sem scramble nem compressor, os graves em −3 dB, os agudos em +4 dB e o
  SAVE desligado. O 0 o desliga, e tudo volta ao do menu ao sair.
- **A recepção** usa o modem do chip de rádio, que só acerta o pacote que chega sem erro: pega menos que um TNC. O ganho
  dele é o [MODEM GAIN](#4-3-modem-gain).
- **O som:** a tela é calada, com ou sem sinal; com o squelch em 0, ouve-se tudo.
- **Na caixa,** o EXIT com ela vazia, ou segurado, cancela. Enquanto se digita, a recepção fica parada.
- **No celular e no PC,** a página **Mensagens** do Tempra Link mostra estas mesmas mensagens como numa conversa, e manda outras,
  pelo Bluetooth ([no celular](celular.md#4-mensagens), [no PC](tempra-link.md#10-mensagens)).

<p align="center"><img src="../imagens/tela-aprs-enviada.png" alt="Uma mensagem enviada, em ciano" width="360"></p>

### 1-4 PATH

O caminho pelos digipeaters.

**Valores:** WIDE1-1, WIDE1-1,WIDE2-1, NONE.

### 1-5 SSID

O SSID que vai junto do indicativo.

**Valores:** NONE e de -1 a -15.

### 1-6 TO

O destinatário das mensagens, até 9 caracteres (indicativo e SSID). Em branco, a mensagem vai como status. Também se
muda pelo `#` segurado da tela MESSAGES.

## 2 AUDIO

O áudio que se ouve: a equalização e os filtros da recepção.

| | |
|:---:|:---:|
| <img src="../imagens/tela-audio.png" alt="A pasta AUDIO" width="360"> | <img src="../imagens/tela-eq.png" alt="O EQ BASS aberto" width="360"> |

### 2-1 DE-EMPHASIS

A de-ênfase do FM. **OFF** deixa o áudio bem mais agudo.

**Valores:** ON, OFF. **De fábrica:** ON.

### 2-2 EQ BASS

<a id="eq"></a>

Os graves do que se ouve, pelo equalizador do próprio chip de rádio. **DEFAULT** é o de fábrica, que já corta 1 dB.

**Valores:** DEFAULT, −3, −2, 0 e de +1 a +4 dB. **De fábrica:** DEFAULT.

### 2-3 EQ TREBLE

Os agudos do que se ouve.

**Valores:** DEFAULT, −1 e de +1 a +4 dB. **De fábrica:** DEFAULT.

### 2-4 EXPANDER

O expansor do áudio recebido: abaixo de um nível, cada dB a menos vira 2, 3 ou 4. Desfaz a compressão de quem transmite
com compander e cala o chiado nas pausas.

**Valores:** OFF, LOW (2:1), MID (3:1), HIGH (4:1). **De fábrica:** OFF.

### 2-5 NOISE GATE

Corta o áudio abaixo de um nível, do que menos corta ao que mais corta. Ligada, aparece **NG** na barra de cima.

**Valores:** OFF, LOW, DEFAULT, MID, HIGH. **De fábrica:** DEFAULT.

## 3 BANKS

<a id="usando-os-bancos-no-rádio"></a>

Os 16 bancos de canais. Cada banco tem um nome de até 12 caracteres, e um canal pode estar em quantos bancos quiser. Com
bancos ligados, o sobe e desce e a busca só veem os canais deles; sem nenhum, o rádio mostra todos os canais.

| | |
|:---:|:---:|
| <img src="../imagens/tela-banks-canais.png" alt="Os canais de um banco" width="360"> | <img src="../imagens/tela-banco-da-vigia.png" alt="A etiqueta BK03" width="360"> |
| **CHANNELS:** os canais salvos, com os do banco em âmbar e o nome dele no título | **A etiqueta dos bancos** da vigia, em ciano, logo depois da potência |

- **Cada vigia tem os seus bancos:** o A, o B e a C. O ACTIVE mexe nos da vigia em evidência, e a etiqueta mostra os
  dela: `BK03` com um banco, `BK+` com mais de um, `ALL` sem banco ou com todos os que têm canais. No VFO, que não passa
  por banco, a etiqueta não aparece.
- **A numeração não muda:** o canal 500 continua sendo o 500 na tela, de 1 a 960. O que muda é só o que o sobe e desce e
  a busca enxergam.
- **Banco sem canal** não liga (`BANK EMPTY`), e apagar o último canal à vista refaz o filtro: sem nada à vista, o rádio
  mostra todos.
- **Os bancos ficam no chip de dados,** fora da área dos canais: sobrevivem a desligar o rádio, e regravar os canais
  pelo CHIRP não os apaga. Gravados pelo cabo, valem depois de desligar e ligar o rádio.

### 3-1 ACTIVE

A lista dos 16 bancos, como `01 - REPETIDORAS`, com os ligados em âmbar. O OK liga e desliga na hora, e a lista fica
aberta para mexer em vários; o EXIT volta. Na pasta, embaixo do item, aparece `2 ON` ou `ALL CHANNELS`.

### 3-2 CHANNELS

Primeiro se escolhe o banco; depois vêm só os canais salvos, como `102 - PIGAO 3`, a partir do que está em uso, com os
do banco em âmbar. O OK põe e tira o canal na hora. O EXIT volta aos bancos, e de novo à pasta. Sem canal salvo,
aparece `NO SAVED CHANNELS`.

### 3-3 NAME

O nome do banco, até 12 caracteres, no editor de texto. Em branco, o banco volta ao nome de fábrica, como `BANK 01`.
Cancelar não grava.

## 4 CALIBRATION

Ajustes finos do rádio. Mexa só sabendo o que está fazendo.

<p align="center"><img src="../imagens/tela-calibration.png" alt="A pasta CALIBRATION" width="360"></p>

### 4-1 CRYSTAL FINE

O ajuste fino do cristal, somado à calibração de fábrica: de −2000 a +2000 Hz em 435,5 MHz, de 10 em 10, proporcional
à frequência. Corrige um rádio que transmite ou recebe um pouco fora; a [SIGNAL INFO](#18-4-signal-info) mostra o
desvio de quem transmite.

### 4-2 LIGHT PWM

A frequência do PWM que escurece a luz da tela (o [BRIGHTNESS](#7-2-brightness)), para tirar a interferência num
receptor encostado no rádio.

**Valores:** 240 Hz, 580 Hz, 1 kHz, 5 kHz, 25 kHz.

### 4-3 MODEM GAIN

O ganho do modem do chip de rádio, que as telas MESSAGES do APRS usam.

**Valores:** OFF, LOW, MID, HIGH.

### 4-4 RX GAIN

Os cinco degraus do controle de ganho do receptor, do sinal mais fraco ao mais forte.

**Valores:** DEFAULT (os de fábrica: −2, −17, −40, −57 e −71 dB) e MAX (0, −6, −15, −30 e −50 dB, mais ganho em cada
degrau; o de cima já é o máximo do chip). **De fábrica:** DEFAULT.

## 5 CH MEMORY

<a id="-o-ch-memory-e-os-banks-na-v36t"></a>

Salvar, nomear e apagar canais. As listas mostram só o que serve e, no lugar de lista vazia, aparece um aviso
(`NO SAVED CHANNELS`, `MEMORY FULL`).

| | |
|:---:|:---:|
| <img src="../imagens/tela-ch-memory-lista.png" alt="A lista do DELETE" width="360"> | <img src="../imagens/tela-ch-memory-apagar.png" alt="A pergunta DELETE?" width="360"> |
| **As listas:** o canal em uso, ou o mais perto, no meio; o número digitado vai ao mais perto da lista | **O DELETE pergunta:** o OK apaga, e a lista segue no mais perto, para apagar vários |

### 5-1 CH NAME

O nome de um canal salvo, até 12 caracteres, no editor de texto. A lista mostra só os canais salvos. Só o OK do editor
grava; em VFO, aparece `SAVE CHANNEL FIRST`, e o OK leva ao SAVE.

### 5-2 DELETE

Apaga um canal salvo. O rádio pergunta antes (`DELETE?`): o OK apaga, e o EXIT desiste.

### 5-3 SAVE

Salva o lado em evidência num canal livre. A lista mostra só os números livres; o OK abre o editor do nome, e o OK do
editor grava o canal com o nome (em branco, ele fica com o número, como `CH 101`). Cancelar não salva. Depois de
salvar, o lado fica no canal salvo. Com os 960 usados, aparece `MEMORY FULL`.

O deslocamento da TX e os tons vão junto: veja
[como receber numa frequência e transmitir em outra](#receber-numa-frequência-e-transmitir-em-outra).

<p align="center"><img src="../imagens/tela-save-nome.png" alt="O editor do nome depois do SAVE" width="360"></p>

## 6 CHANNEL

O canal ou o VFO do lado em evidência: cada lado (A, B e C) tem os seus valores.

### 6-1 BANDWIDTH

A largura do canal.

**Valores:** WIDE (25 kHz), NARROW (12,5 kHz).

### 6-2 BUSY LOCK

Em **ON**, o rádio não transmite com o canal ocupado.

**Valores:** OFF, ON.

### 6-3 ENCRYPT

A criptografia de voz de fábrica, em três modos. Só outro rádio no mesmo modo entende.

**Valores:** OFF, ENCRY1, ENCRY2, ENCRY3.

### 6-4 RX MODULATION

A modulação da recepção: **AM** para a aviação (de 108 a 136 MHz a tela mostra também a etiqueta **AIR**).

**Valores:** FM, AM.

### 6-5 SCRAMBLE

O embaralhador de voz, pela frequência de inversão. O **3400 Hz** é o ON de fábrica, que fala com outros BJ-8300; os
modos 1, 2 e 3 do Baofeng UV-17L caem, cada um, numa destas frequências.

**Valores:** OFF e de 2700 a 3400 Hz, de 100 em 100.

<p align="center"><img src="../imagens/tela-scramble.png" alt="O SCRAMBLE" width="360"></p>

### 6-6 STEP

O passo das setas no VFO.

**Valores:** 2,5, 5, 6,25, 8,33, 10, 12,5, 20, 25 e 50 kHz.

### 6-7 TX POWER

A potência de transmissão, que a etiqueta mostra (H, M ou L).

**Valores:** HIGH, MIDDLE, LOW.

## 7 DISPLAY

A tela.

### 7-1 BACKLIGHT TIME

Quanto tempo a luz fica acesa depois da última tecla. **ON** a deixa sempre acesa.

**Valores:** ON, 5, 10, 15, 20 e 30 s, 1, 2 e 3 minutos.

### 7-2 BRIGHTNESS

O brilho da tela, por PWM (a frequência é o [LIGHT PWM](#4-2-light-pwm)).

**Valores:** 100%, 60%, 35%, 20%, 10%. **De fábrica:** 100%.

<p align="center"><img src="../imagens/tela-brilho.png" alt="O BRIGHTNESS" width="360"></p>

### 7-3 MENU EXIT TIME

Quanto tempo o menu (e o QUICK ACCESS) fica aberto sem tecla antes de fechar sozinho.

**Valores:** de 5 a 50 s, de 5 em 5, e 60 s.

### 7-4 POWER-ON MSG

O que a tela mostra ao ligar: o **LOGO** (que o [Tempra Link](tempra-link.md#8-logo-de-abertura) troca) ou a
**VOLTAGE**, a tensão da bateria.

**Valores:** LOGO, VOLTAGE.

### 7-5 SHOW A

O que o lado A mostra quando está em canal: o nome, a frequência ou o número do canal.

**Valores:** NAME, FREQUENCY, CHANNEL.

### 7-6 SHOW B

O mesmo, no lado B.

### 7-7 SHOW C

O mesmo, na C (a faixa dela no TRIPLE).

## 8 DTMF

Os tons DTMF: o código que vai junto de cada transmissão (o PTT-ID) e o que se ouve deles. Os 15 códigos se gravam pelo
Tempra Link ou pelo CHIRP; o `#` da tela principal abre a caixa para mandar dígitos à mão.

### 8-1 DTMF CODE

Quando o código DTMF vai ao ar: no começo da transmissão (**BOT**), no fim (**EOT**) ou nos dois (**BOTH**).

**Valores:** OFF, BOT, EOT, BOTH.

### 8-2 DTMF DELAY

A espera, depois do PTT, antes de o código ir ao ar.

**Valores:** NONE, 100, 200, 400, 600, 800 e 1000 ms.

### 8-3 DTMF GROUP

Qual dos 15 códigos gravados vai ao ar.

**Valores:** de 1 a 15.

### 8-4 DTMF SIDETONE

O que se ouve no alto-falante: os tons das teclas (**DT-ST**), o do código (**ANI-ST**) ou os dois.

**Valores:** OFF, DT-ST, ANI-ST, DT+ANI.

## 9 KEYS

As teclas: a trava, o bipe, as laterais e o QUICK ACCESS.

### 9-1 AUTOLOCK

Trava o teclado sozinho depois desse tempo sem tecla. Destrava com o `#` segurado.

**Valores:** OFF, 5, 10 e 15 s.

### 9-2 KEY BEEP

O bipe das teclas, também no [QUICK ACCESS](#9-7-quick-access).

**Valores:** OFF, ON.

### 9-3 PF2

<p align="center"><img src="../imagens/tela-menu-pf2.png" alt="O PF2" width="360"></p>

O que o toque na lateral PF2 faz. As quatro laterais (o PF2, o PF2 LONG, o PF3 e o PF3 LONG) têm as mesmas 11 funções:

- **RADIO:** abre o [rádio AM/FM/SSB](#18-3-radio).
- **TX POWER:** troca a potência.
- **SCAN:** liga a busca.
- **SEARCH:** a função SEARCH de fábrica.
- **NOAA:** abre o [NOAA](#18-2-noaa).
- **SOS:** dispara o alarme, como o [ALARM MODE](#16-1-alarm-mode) manda. Qualquer tecla o para, e o PTT também.
- **SPECTRUM:** abre o [espectro](#18-5-spectrum).
- **MONITOR:** abre o squelch do lado em evidência, com a barra S lendo o sinal (aparece **MO** na barra de cima). No toque, ele liga e
  desliga; segurado, fica aberto até soltar a tecla, e volta sozinho depois de uma transmissão no meio.
- **FLASHLIGHT:** a [lanterna de tela](#18-1-flashlight).
- **QUICK ACCESS:** abre o [QUICK ACCESS](#9-7-quick-access).
- **BAND:** a tecla [BAND do BJ-7800](bj-7800.md#-a-tecla-band), em qualquer dos três rádios: no VFO, pula para a próxima faixa
  (27, 54, 118, 144, 220, 350 e 462 MHz), com o VFO como estava na última vez nela. Num canal, só bipa.

Com a tela apagada, o primeiro toque numa lateral só a acende, e o segundo faz a função. Com o
[manipulador de Morse](#11-5-tx-keyer) ligado, o PF2 e o toque no PF3 são dele na tela principal.

### 9-4 PF2 LONG

O que o PF2 segurado faz: as mesmas funções, que agem uma vez, no tempo do toque longo, e mais o **PTTB**. Com o PTTB,
segurando a tecla, do tempo do toque longo até soltar, o rádio transmite na vigia B, como com o PTT; o toque rápido faz a
função do [PF2](#9-3-pf2). Sem a vigia B (no SINGLE), ele transmite como o PTT do rádio.

### 9-5 PF3

O que o toque na lateral PF3 faz, com as mesmas funções do [PF2](#9-3-pf2).

### 9-6 PF3 LONG

O que o PF3 segurado faz: as mesmas funções e mais o **PTTC**, que transmite na vigia C enquanto a tecla fica segurada
(sem a C, no SINGLE e no DUAL, como o PTT do rádio).

**De fábrica:** MONITOR.

<p align="center"><img src="../imagens/tela-menu-pf3-long.png" alt="O PF3 LONG" width="360"></p>

### 9-7 QUICK ACCESS

Até 5 atalhos, na ordem que você escolher: pastas do menu ou telas da TOOLS. No item, cada uma das 5 vagas recebe uma
pasta, uma tela ou NONE; escolher numa vaga o que já está em outra troca as duas de lugar.

<p align="center"><img src="../imagens/tela-quick-access.png" alt="A lista do QUICK ACCESS" width="360"></p>

- **Abre** segurando o `0` na tela principal, ou por uma lateral programada como QUICK ACCESS.
- **Na lista,** o número ou as setas e o OK abrem o destino. O EXIT de uma pasta aberta por ela volta à lista, com o
  cursor no último destino.
- **O PTT** fecha a lista e transmite. **Sem tecla,** ela fecha no [MENU EXIT TIME](#7-3-menu-exit-time).
- **Com nada escolhido,** a lista mostra uma ajuda, e o OK vai direto às vagas.

## 10 MIC

O áudio que se transmite: o ganho, o compressor, a equalização e a redução de ruído do microfone.

<p align="center"><img src="../imagens/tela-menu-mic.png" alt="A pasta MIC" width="360"></p>

### 10-1 COMPRESSOR

O compressor do áudio de TX, que o chip tem e a fábrica deixava desligado.

**Valores:** OFF, LOW (1,33:1), MID (2:1), HIGH (4:1). **De fábrica:** OFF.

### 10-2 EQ BASS

Os graves do que se transmite.

**Valores:** DEFAULT, −3, −2, −1 e de +1 a +4 dB. **De fábrica:** DEFAULT.

### 10-3 EQ TREBLE

Os agudos do que se transmite. O DEFAULT de fábrica já corta um pouco.

**Valores:** DEFAULT, −1, 0 e de +1 a +4 dB. **De fábrica:** DEFAULT.

### 10-4 MIC AGC

O controle automático de ganho do microfone.

**Valores:** ON, OFF. **De fábrica:** ON.

### 10-5 MIC GAIN

O ganho do microfone. **DEFAULT** é a calibração de fábrica do próprio rádio, e entra em ordem de valor entre os outros
(no rádio de teste, HIGH 31, DEFAULT 30, MID 25 e LOW 19).

**Valores:** HIGH, MID, LOW, DEFAULT. **De fábrica:** DEFAULT.

### 10-6 NOISE REDUCTION

A redução de ruído do microfone, feita pelo processador de áudio do rádio. Ligada, aparece **NR** na barra de cima.

**Valores:** OFF, LOW, MID, DEFAULT, HIGH. **De fábrica:** DEFAULT.

## 11 MORSE

O Morse: a tela que lê o que chega e manda o que você escreve, e o manipulador, para bater à mão nas teclas do rádio.

<p align="center"><img src="../imagens/tela-morse.png" alt="A pasta MORSE" width="360"></p>

### 11-1 MESSAGES

<a id="-a-tela-messages-do-morse-na-v37t"></a>

A mesma tela do APRS, sem o FILTER e o P: o Morse que chega vira texto, palavra por palavra, e as mensagens ficam
guardadas, as suas também, em ciano.

| | |
|:---:|:---:|
| <img src="../imagens/tela-morse-messages.png" alt="A tela MESSAGES do Morse" width="360"> | <img src="../imagens/tela-morse-caixa.png" alt="A caixa SEND" width="360"> |
| **A tela:** a última mensagem num cartão, o histórico embaixo e, no rodapé, a velocidade lida (WPM) e as teclas | **O `#`** abre a caixa **SEND**, com a última mensagem e até 37 caracteres; o OK envia |

- **O envio:** 0,5 s de portadora muda, para o squelch de quem recebe abrir, o KA, o texto e o AR, em FM, pelo gerador
  de tom, na vigia do [TX SIDE](#20-3-tx-side). O PTT ou qualquer tecla param no meio. Enquanto vai ao ar, a tela mostra só
  **SENDING**.
- **A leitura** sai do nível do sinal no chip de rádio, porque o áudio recebido não chega ao processador: no ar, até
  **15 wpm**, e o melhor tom é **700 Hz**.
- **O som:** a tela é calada, com ou sem sinal; com o squelch em 0, ouve-se tudo.
- **No celular e no PC,** a página **Mensagens** do Tempra Link mostra estas mesmas mensagens como numa conversa, e manda outras,
  pelo Bluetooth ([no celular](celular.md#4-mensagens), [no PC](tempra-link.md#10-mensagens)).

<p align="center"><img src="../imagens/tela-morse-enviada.png" alt="Uma mensagem enviada, em ciano, em cima da recebida" width="360"></p>

### 11-2 QSK DELAY

Só com o [TX MODE](#11-6-tx-mode) em CW: quanto o rádio espera, depois do último elemento, antes de voltar a receber. Uma palheta
apertada nesse tempo continua a mesma transmissão.

**Valores:** 50, 100, 200, 300 e 500 ms e 1 s. **De fábrica:** 200 ms.

### 11-3 SPEED

A velocidade do Morse, das mensagens e do manipulador.

**Valores:** de 5 a 40 wpm. Em [CW](#11-6-tx-mode), o manipulador vai até 25.

### 11-4 TONE

O tom do Morse, das mensagens e do manipulador.

**Valores:** de 400 a 1200 Hz, de 50 em 50.

### 11-5 TX KEYER

O **manipulador**: bater Morse à mão nas teclas do rádio, como num manipulador de duas palhetas. Ligado, na tela principal, o
**PTT** faz o ponto e o **PF2**, o traço. Segurar uma repete o elemento; segurar as duas alterna ponto e traço.

| | |
|:---:|:---:|
| <img src="../imagens/tela-morse-pract.png" alt="O manipulador no treino" width="360"> | <img src="../imagens/tela-morse-qsk.png" alt="O manipulador transmitindo" width="360"> |
| **PRACT:** o treino, com o tom só no alto-falante do rádio | **QSK:** o que você bate também vai ao ar |

- **IAMBIC A** e **IAMBIC B:** ao soltar as duas palhetas, o A termina o elemento em curso, e o B acrescenta mais um, o oposto.
- **Para usar:** escolha o modo aqui, volte à tela principal e bata. Ele começa sempre no treino; o toque no **PF3** liga e desliga a
  transmissão (o [TX QSK](#11-7-tx-qsk)).
- **Enquanto ele está ligado, o PTT do rádio não transmite voz,** em tela nenhuma, nem o VOX. O PTTB, o PTTC e o PTT do Tempra Link
  seguem transmitindo voz.
- **Fora da tela principal** o PTT só fecha o que estiver aberto (o menu, o QUICK ACCESS, o SPECTRUM, a SIGNAL INFO, a WATERFALL, o NOAA ou
  o rádio AM/FM/SSB) ou para a busca, sem transmitir. As outras teclas são as de sempre.
- **Com o alarme tocando ou a lanterna acesa,** o PTT e o PF2 não batem: param o alarme e apagam a lanterna.
- **Ao ligar o rádio** ele está sempre em OFF, e um RESET também o desliga: as teclas voltam a ser as do rádio.

**Valores:** OFF, IAMBIC A, IAMBIC B.

### 11-6 TX MODE

Como o manipulador transmite:

- **FM TONE:** um tom de áudio em FM, como o das mensagens. A portadora fica no ar entre os elementos e cai um pouco depois do
  último. Quem recebe ouve com qualquer rádio FM.
- **CW:** a portadora liga e desliga a cada elemento, como num rádio de CW, sem tom, até 25 wpm e sem o roger no fim. Quem recebe
  precisa de um receptor de CW ou SSB. **Em teste: o sinal ainda não foi medido num rádio.** Até lá, só o use numa carga, sem antena.

**Valores:** FM TONE, CW. **De fábrica:** FM TONE.

### 11-7 TX QSK

Em **OFF**, o manipulador só treina: o tom sai no alto-falante, nada vai ao ar, e aparece **PRACT** na barra de cima. Em **ON**, ele
transmite, na vigia do [TX SIDE](#20-3-tx-side), e aparece **QSK**. Na tela principal, o toque no **PF3** troca entre os dois; com a tela
apagada, o primeiro toque só a acende, e com o teclado travado ou o manipulador no ar ele não troca.

- **O limite de tempo** é o do [TX TIMEOUT](#19-2-tx-timeout), e 60 s com ele em OFF. Depois dele, solte as duas palhetas para recomeçar.

**Valores:** OFF, ON. Ao ligar o rádio, está sempre em OFF.

### 11-8 TX REVERSE

Troca as palhetas: o PTT faz o traço e o PF2, o ponto. Vale no treino e na transmissão.

**Valores:** OFF, ON. **De fábrica:** OFF.

## 12 REPEATER

Repetidoras: o deslocamento da TX e os tempos de cauda. O TX SHIFT e o OFFSET valem no VFO; num canal, abrem com
`VFO ONLY`, porque o canal já guarda a frequência de TX.

<p align="center"><img src="../imagens/tela-aviso-vfo.png" alt="O aviso VFO ONLY" width="360"></p>

### Receber numa frequência e transmitir em outra

É o caso da repetidora, e dá para fazer tudo no rádio, sem cabo e sem celular: monta-se no VFO e salva-se num canal. O
exemplo recebe em 439.000 e transmite em 439.500.

1. **Vá para o VFO:** segure **MENU** até a etiqueta do lado em evidência mostrar `VFO` (no KSUN HF123D e no BJ-7800, é
   um toque na **VFO/MR**) e digite `439000`.
2. **Diga de quanto é a diferença:** em **REPEATER > [OFFSET](#12-1-offset)**, aperte OK, digite `005000` e, quando a
   tela mostrar `0.5000`, OK de novo.
3. **Diga para que lado:** em **REPEATER > [TX SHIFT](#12-5-tx-shift)**, escolha **+** (transmite acima) ou **−**
   (transmite abaixo) e OK.
4. **Se a repetidora pede um tom,** ponha-o em **TONES > [TX CTCSS](#17-3-tx-ctcss)** ou **[TX DCS](#17-4-tx-dcs)**.
5. **Salve:** em **CH MEMORY > [SAVE](#5-3-save)**, escolha um número livre e OK; escreva o nome e OK.

| | |
|:---:|:---:|
| <img src="../imagens/tela-offset.png" alt="O OFFSET com 0.5000" width="360"> | <img src="../imagens/tela-canal-deslocado.png" alt="O canal com o + e a frequência de TX" width="360"> |
| **No passo 2:** os seis algarismos viram `0.5000`, e só falta o OK | **Pronto:** o canal mostra o **+** e, no SINGLE, também a frequência de TX |

- **Para conferir,** aperte o PTT: a frequência na tela muda para `439.500`.
- **Um canal já salvo** não se muda por aqui (`VFO ONLY`): acerte-o no [Tempra Link](tempra-link.md), ou apague-o no
  [DELETE](#5-2-delete) e salve de novo no mesmo número.
- **O VFO continua deslocado** depois de salvar. Quando voltar a ele, ponha o TX SHIFT em OFF.

### 12-1 OFFSET

O tamanho do deslocamento da TX em relação à RX. O valor se digita, e as setas não o mudam.

Com o item aberto, digite **seis algarismos**, contados de 100 em 100 Hz: no sexto, a tela mostra o valor em MHz, e o OK
grava.

| Deslocamento | Digite | A tela mostra |
|---|---|---|
| 0,5 MHz | `005000` | `0.5000` |
| 0,6 MHz | `006000` | `0.6000` |
| 5 MHz | `050000` | `5.0000` |

- **O engano mais fácil:** `000500` dá `0.0500`, que são 0,05 MHz.
- **Enquanto você digita,** o ponto aparece em outro lugar (`005.00--`); vale o que a tela mostrar no sexto algarismo.
- **Errou?** Depois do sexto, o próximo algarismo começa de novo. Com menos de seis, o OK não grava.

### 12-2 RPT TAIL CUT

O corte da cauda da repetidora (o RP-STE de fábrica): tira o chiado que sobra no fim da transmissão dela.

**Valores:** OFF e de 100 a 1000 ms, de 100 em 100.

### 12-3 RPT TAIL DELAY

O atraso da cauda da repetidora (o RPT-RL de fábrica).

**Valores:** OFF e de 100 a 1000 ms, de 100 em 100.

### 12-4 TONE BURST

A frequência do tom de abertura de repetidora (o 1750 Hz das europeias). Para mandá-lo, segure o **PF3** durante a transmissão: o tom sai
enquanto ele fica apertado, qualquer que seja a função do [PF3](#9-5-pf3).

**Valores:** 1000, 1450, 1750, 2100 Hz.

### 12-5 TX SHIFT

O sentido do deslocamento: a TX acima (**+**) ou abaixo (**−**) da RX, pelo [OFFSET](#12-1-offset).

**Valores:** OFF, +, −.

## 13 SCAN

A busca: por onde ela passa, quando para e quando volta a andar. Ela anda a um canal a cada 60 ms, nos canais e no VFO,
e no canal o número acompanha o canal visitado. O `*` segurado a liga; o `*` ou o `#` a param.

<p align="center"><img src="../imagens/tela-threshold.png" alt="O THRESHOLD" width="360"></p>

### 13-1 RESUME TIME

Quanto tempo a busca fica parada num sinal antes de voltar a andar, com o SCAN RESUME em TIME.

**Valores:** 1, 2, 3, 5, 8, 10 e 15 s. **De fábrica:** 5 s.

### 13-2 SCAN ADD

Se o canal em uso entra na busca. Em VFO, aparece `SAVE CHANNEL FIRST`, e o OK leva ao SAVE.

### 13-3 SCAN LAMP

Acende a luz quando a busca para num sinal.

**Valores:** OFF, ON.

### 13-4 SCAN RESUME

Quando a busca volta a andar: depois do [RESUME TIME](#13-1-resume-time) (**TIME**), quando o sinal some (**CARRIER**)
ou nunca: ela para no sinal e fica (**SEARCH**).

**Valores:** TIME (TO), CARRIER (CO), SEARCH (SE).

### 13-5 STOP BEEP

Um bip-bip agudo quando a busca para num sinal.

**Valores:** OFF, ON.

### 13-6 THRESHOLD

Na busca, o canal que abre o squelch abaixo do S escolhido é pulado. O `#` da [SIGNAL INFO](#18-4-signal-info) o põe
logo abaixo do sinal da tela.

**Valores:** de S1 a S9. **De fábrica:** S1 (como o rádio de fábrica).

## 14 SQL

O squelch: o que abre o áudio, a que nível e por quanto tempo.

### 14-1 HANG TIME

Segura o áudio aberto depois que o sinal some, para não cortar o fim das falas.

**Valores:** OFF, 0,5, 1, 2 e 3 s.

### 14-2 MODE

O jeito de abrir o squelch: **NORMAL** (o de fábrica, pelo nível do [NORMAL LEVEL](#14-3-normal-level)), **SNR** (pela
relação sinal/ruído do chip, no [SNR LEVEL](#14-4-snr-level)) ou **VOICE** (só abre com fala, pelo
[VOICE LEVEL](#14-6-voice-level)).

**Valores:** NORMAL, SNR, VOICE. **De fábrica:** NORMAL.

### 14-3 NORMAL LEVEL

O nível do squelch normal (o SQUELCH de fábrica). **0** deixa o áudio sempre aberto.

**Valores:** de 0 a 9.

### 14-4 SNR LEVEL

A relação sinal/ruído que abre o squelch no MODE SNR, a mesma medida que a [SIGNAL INFO](#18-4-signal-info) mostra.

**Valores:** de 25% a 70%, de 5 em 5.

### 14-5 TAIL CUT

O corte da cauda (o STE de fábrica): tira o chiado no fim da transmissão de quem fala.

**Valores:** OFF, ON.

### 14-6 VOICE LEVEL

O nível de voz que abre o squelch no MODE VOICE, a mesma medida que a SIGNAL INFO mostra.

**Valores:** de 25 a 70 dB, de 5 em 5.

## 15 STYLE

<a id="style"></a>

A cara do rádio: a cor das telas, a da frequência e o desenho da barra S. A troca vale na hora, em todas as telas, e o
controle remoto do Tempra Link mostra a tela nas mesmas cores.

<p align="center"><img src="../imagens/tela-style.png" alt="A pasta STYLE" width="360"></p>

### 15-1 FREQ COLOR

A cor da frequência grande (ou do nome) do lado em evidência. **THEME** é a cor do tema.

**Valores:** WHITE, THEME, AMBER, CYAN. **De fábrica:** WHITE.

### 15-2 S-METER

O desenho da barra S, a grande e as fininhas das vigias que não estão em evidência: **CLASSIC**, os segmentos em verde,
amarelo e vermelho; **THEME**, os segmentos na cor do tema; **SOLID**, uma barra cheia, sem os espaços.

**Valores:** CLASSIC, THEME, SOLID. **De fábrica:** CLASSIC.

### 15-3 THEME

A cor das telas: o fundo, os cartões, as molduras, a etiqueta do lado e as barras do espectro. **GREEN** é a de sempre.
As cores que avisam ficam iguais em todos: o âmbar do menu e de quem recebe, o vermelho do TX e o ciano dos bancos. O
**NIGHT** é a exceção: põe tudo em vermelho, para não ofuscar no escuro.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-inicio.png" alt="O tema GREEN" width="260"> | <img src="../imagens/tela-tema-blue.png" alt="O tema BLUE" width="260"> | <img src="../imagens/tela-tema-cyan.png" alt="O tema CYAN" width="260"> |
| **GREEN** | **BLUE** | **CYAN** |
| <img src="../imagens/tela-tema-purple.png" alt="O tema PURPLE" width="260"> | <img src="../imagens/tela-tema-pink.png" alt="O tema PINK" width="260"> | <img src="../imagens/tela-tema-orange.png" alt="O tema ORANGE" width="260"> |
| **PURPLE** | **PINK** | **ORANGE** |
| <img src="../imagens/tela-tema-gray.png" alt="O tema GRAY" width="260"> | <img src="../imagens/tela-tema-night.png" alt="O tema NIGHT" width="260"> | <img src="../imagens/tela-theme.png" alt="STYLE > THEME" width="260"> |
| **GRAY** | **NIGHT** | **STYLE > THEME** |

**Valores:** GREEN, BLUE, CYAN, PURPLE, PINK, ORANGE, GRAY, NIGHT. **De fábrica:** GREEN.

## 16 SYSTEM

O sistema: o alarme, a bateria, o Bluetooth, o cabo, o reset e as informações do rádio.

### 16-1 ALARM MODE

O que o alarme (o SOS das laterais) faz: soa só no rádio (**ON SITE**), transmite a sirene (**SEND SOUND**) ou
transmite um código (**SEND CODE**).

**Para parar o alarme,** aperte qualquer tecla ou o PTT. No SEND CODE, segure até ele parar: a cada 6 s o código sai por 1 s, e
enquanto isso o rádio não lê tecla nenhuma.

**Valores:** ON SITE, SEND SOUND, SEND CODE.

### 16-2 BATTERY SAVE

A economia de bateria: o receptor dorme entre uma olhada e outra, mais tempo nos modos mais fortes.

**Valores:** OFF, NORMAL MODE, SUPER MODE, DEEP MODE.

### 16-3 BLUETOOTH

Liga o Bluetooth, para o [Tempra Link](tempra-link.md) do PC e o do celular. Com uma ligação aberta, ele fica ligado também
durante a transmissão.

O nome com que o rádio aparece acompanha o [KEYPAD](#16-5-keypad): **BJ8300-TEMPRA**, **HF123D-TEMPRA** ou **BJ7800-TEMPRA**. Os
Tempra Link acham os três.

**Valores:** OFF, ON.

### 16-4 CABLE SPEED

A velocidade do cabo de programação. Escolher outra grava e reinicia o rádio; se o cabo deixar de conversar, volte à
última que funcionou. O Tempra Link e o driver do CHIRP acham a velocidade sozinhos.

**Valores:** 57600, 115200, 460800 bps. **De fábrica:** 57600.

<p align="center"><img src="../imagens/tela-cable-speed.png" alt="SYSTEM > CABLE SPEED" width="360"></p>

### 16-5 KEYPAD

De qual rádio é o teclado da frente: **BJ-8300**, **HF123D** (o [KSUN HF123D](ksun-hf123d.md)) ou **BJ-7800** (o
[Bajeton BJ-7800](bj-7800.md)). Os três são o mesmo rádio, com teclas a mais na frente: a VFO/MR e a A/B no KSUN HF123D, e elas e a
BAND no BJ-7800. Com a opção certa, elas passam a funcionar, e as outras agem como no rádio de fábrica
([no KSUN HF123D](ksun-hf123d.md#-as-teclas), [no BJ-7800](bj-7800.md#-as-teclas)).

| | |
|:---:|:---:|
| <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="360"> | <img src="../imagens/tela-keypad-aviso.png" alt="A pergunta antes de trocar" width="360"> |
| **O item,** com os três rádios | **Trocar pergunta antes:** OK troca, EXIT cancela |

Num BJ-8300, deixe em BJ-8300. O [nome do rádio no Bluetooth](#16-3-bluetooth) muda junto, na hora; com o Tempra Link ligado nele, só
quando a ligação acaba.

**Valores:** BJ-8300, HF123D, BJ-7800. **De fábrica:** BJ-8300.

### 16-6 MEMORY

Só leitura: o tamanho da flash e o espaço de código que sobra, o chip de dados e o espaço livre dele, e a RAM.

<p align="center"><img src="../imagens/tela-memory.png" alt="SYSTEM > MEMORY" width="360"></p>

### 16-7 RESET

O reset de fábrica. O rádio pergunta antes (`Sure to Reset?`). Faça um backup pelo Tempra Link antes de usar.

### 16-8 VERSION

Só leitura: a versão do firmware (`Firmware: V4.8T`).

## 17 TONES

Os tons de acesso do lado em evidência: CTCSS (subtom analógico) ou DCS (código digital). Com tom de RX, o rádio só
abre o áudio para quem manda o mesmo tom; o de TX vai junto da transmissão. A etiqueta mostra CT ou DCS.

### 17-1 RX CTCSS

O subtom de recepção.

**Valores:** OFF e os tons CTCSS, de 67,0 a 254,1 Hz.

### 17-2 RX DCS

O código DCS de recepção.

**Valores:** OFF e os códigos DCS (`D023N` e os outros).

### 17-3 TX CTCSS

O subtom de transmissão.

### 17-4 TX DCS

O código DCS de transmissão.

## 18 TOOLS

As ferramentas: o OK vai direto à função, sem passar pela tela das vigias.

<p align="center"><img src="../imagens/tela-tools.png" alt="A pasta TOOLS" width="360"></p>

### 18-1 FLASHLIGHT

A lanterna de tela: a tela toda branca, no brilho máximo, sem apagar por tempo. O EXIT, o PF2 ou o PF3 a apagam, e o
brilho volta ao que estava. O PTT transmite sem apagá-la; com o [manipulador](#11-5-tx-keyer) ligado, ele só a apaga.

### 18-2 NOAA

O rádio do tempo NOAA, das estações americanas.

### 18-3 RADIO

<a id="-o-rádio-de-am-fm-e-ssb-na-v42t"></a>

O rádio de AM, FM e SSB (LSB, USB e CW). Ele tem dois modos: o **modo frequência**, que sintoniza qualquer frequência, e
o **modo memória**, que anda só pelas estações salvas. São 15 memórias por banda, cada uma com nome: as do FM, as do AM e
as do SSB, que o LSB, o USB e o CW dividem.

| | |
|:---:|:---:|
| <img src="../imagens/tela-radio.png" alt="O rádio no modo frequência" width="360"> | <img src="../imagens/tela-radio-memoria.png" alt="O rádio numa memória" width="360"> |
| **Modo frequência:** a etiqueta `VFO` e `FREQUENCY MODE`; STEP, BW, LNA e BFO em quatro cartões | **Modo memória:** o número da memória (`M003`) e o nome dela; sem nome, `NO NAME` |
| <img src="../imagens/tela-menu-radio.png" alt="A pasta dos ajustes do rádio" width="360"> | <img src="../imagens/tela-menu-radio-memoria.png" alt="A pasta CH MEMORY do rádio" width="360"> |
| **O menu do rádio,** em duas pastas: a dos ajustes, com o nome da banda de agora, e a CH MEMORY | **CH MEMORY:** NAME, DELETE e SAVE |

- **Trocar de modo:** segure o **MENU**. Ele só passa ao modo memória se a banda tiver alguma salva; nele, ▲▼ andam só
  pelas salvas.
- **O menu:** o MENU, num toque curto, abre as duas pastas: a dos ajustes (no FM, o MODE; no AM, o MODE, a BAND, o STEP e
  o LNA; no LSB, no USB e no CW, o MODE, o STEP, a BW, o LNA e o BFO) e a CH MEMORY.
- **SAVE:** a lista mostra só as memórias livres da banda; o OK abre o editor do nome, e o OK do editor guarda ali a
  frequência de agora (no SSB, também a largura e o BFO). Com as 15 usadas, `MEMORY FULL`.
- **DELETE:** pergunta antes de apagar. **NAME:** troca o nome de uma memória salva (até 12 letras).
- **No PC,** o [Tempra Link](tempra-link.md#6-rádio-amfmssb) e o driver do CHIRP leem e gravam as memórias e os nomes.

### 18-4 SIGNAL INFO

Os números do sinal que chega: o RSSI em dBm e em S, a SNR, o desvio de frequência de quem transmite (OFFSET, pelo AFC),
o tom do áudio, o nível do áudio, os canais vizinhos (DN e UP), o ruído e os glitches.

<p align="center"><img src="../imagens/tela-signal-info.png" alt="A SIGNAL INFO" width="360"></p>

- **OK** congela a tela (HOLD).
- **`*`** liga o **TRACK**, que ressintoniza o RX até o desvio sumir (um transmissor fora de frequência, ou o Doppler de
  um satélite, até ±15 kHz), sem mudar o canal nem o TX.
- **`#`** é o **SET SQL**: põe o [THRESHOLD](#13-6-threshold), o [SNR LEVEL](#14-4-snr-level) e o
  [VOICE LEVEL](#14-6-voice-level) um degrau abaixo do sinal da tela.
- **O PTT** fecha a tela e transmite.

### 18-5 SPECTRUM

<a id="espectro"></a>

O espectro em volta da frequência: a frequência que roda em tamanho grande, o pico da passada em verde com o dBm, a
coluna medida em branco e a linha do limite tracejada em âmbar. A luz não apaga enquanto ele está na tela. Também abre
pelo `1` segurado.

<p align="center"><img src="../imagens/tela-espectro.png" alt="O espectro" width="360"></p>

- **OK** troca o passo; **`#`** troca a quantidade de pontos (até 640); **`*`** troca o FM e o AM.
- **Os números** digitam o centro: com 6 dígitos, a janela recentra.
- **▲▼** sobem e descem a linha do limite; parado num sinal achado, continuam a varredura. Seguradas, repetem.

### 18-6 SSTV

Decodifica imagens de SSTV tocadas perto do rádio (por um celular ou outro rádio), pelo **microfone**: 13 modos, Martin,
Scottie, Robot 36 e PD. O som recebido pelo rádio não chega ao decodificador (um limite da placa), por isso ele vem de
fora. A tela mostra o estado, o modo da última imagem, o tom que chega e o nível do microfone; a imagem, reduzida à
tela, aparece enquanto chega. O **`#`** abre a ajuda.

<p align="center"><img src="../imagens/tela-sstv.png" alt="O SSTV" width="360"></p>

### 18-7 WATERFALL

A cascata em volta da frequência, colorida pela força, com o centro em tamanho grande e o começo e o fim da janela dos
lados.

<p align="center"><img src="../imagens/tela-waterfall.png" alt="A WATERFALL" width="360"></p>

- **OK** troca o passo (de 6,25 a 25 kHz); **`*`** troca o FM e o AM; **os números** digitam o centro; **`#`** congela.
- **O gráfico de cima** anda o tempo todo, e cada passada dele vira uma linha da cascata, que guarda as últimas 29.
- **O PTT** fecha a tela e transmite. O passo e o FM ou AM ficam guardados para a próxima vez.

## 19 TX

A transmissão: o som do fim do câmbio, o limite de tempo e o VOX.

### 19-1 ROGER

<a id="roger-custom"></a>

O som que toca no fim de cada transmissão. O PTT apertado de novo o corta.

<p align="center"><img src="../imagens/tela-roger.png" alt="O ROGER" width="360"></p>

- **BEEP 1:** o roger de fábrica. **BEEP 2:** quatro tons (1125, 1857, 1359 e 931 Hz), uns 0,4 s. **COIN:** a moeda.
  **TONE1200:** um tom de 1200 Hz.
- **CUSTOM 1 a 3:** três melodias de até 32 notas e 3 s, compostas no
  [Tempra Link](tempra-link.md#73-o-roger-custom) (com piano, linha do tempo e importação de MIDI e de som).
- **SOUND 1 a 3:** até 3 s de um MP3 ou WAV, que o [Tempra Link](tempra-link.md#74-o-roger-sound) converte e grava.

**Valores:** OFF, BEEP 1, BEEP 2, COIN, TONE1200, CUSTOM 1 a 3, SOUND 1 a 3.

### 19-2 TX TIMEOUT

Corta a transmissão depois desse tempo, para o rádio não ficar transmitindo com o PTT preso. Ela só recomeça depois de soltar o
PTT. No firmware de fábrica, e no TEMPRA até a V4.7T, o corte só vinha no dobro do tempo escolhido.

**Valores:** OFF, 15, 30, 45, 60 e 75 s.

### 19-3 VOX

Transmite com a voz, sem o PTT, na sensibilidade escolhida. Ligado, aparece **VOX** na barra de cima.

**Valores:** OFF e de 1 a 9.

### 19-4 VOX DELAY

Quanto tempo a transmissão continua depois que a voz para.

**Valores:** de 0,5 a 2,0 s, de 0,1 em 0,1.

## 20 WATCH

<a id="-triple-o-bj-8300-escutando-três-frequências"></a>

As vigias: quantas aparecem, se o rádio escuta todas e por qual delas o PTT transmite. O firmware de fábrica só tem o A
e o B; o TEMPRA tem uma terceira, a **C**, e o rádio vigia três frequências ao mesmo tempo.

| | |
|:---:|:---:|
| <img src="../imagens/tela-triple-c.png" alt="A C em evidência" width="360"> | <img src="../imagens/tela-triple-tx-c.png" alt="Transmitindo na C" width="360"> |
| **A C em evidência** (EXIT): ela ganha o cartão, transmite e muda de canal como o A e o B | **Transmitindo na C** com o TX SIDE em C: ela fica em evidência enquanto o PTT está apertado, e volta ao soltar |

### 20-1 MULTI WATCH

A escuta das vigias: ligada, o rádio passa por todas (A → B, ou A → B → C), com o mesmo tempo em cada uma, e para na que
recebe; a barra de cima mostra **DW** com duas e **TW** com três. Desligada, só a que está em evidência recebe.

**Valores:** OFF, ON.

### 20-2 RX WAKE

Se o sinal recebido acende a tela apagada. Em **OFF**, a tela apagada fica apagada no RX (o LED verde mostra que há
sinal) até uma tecla, o PTT incluído, a acender. Com a tela acesa, ela fica acesa durante o RX nos dois casos, e o
[BACKLIGHT TIME](#7-1-backlight-time) não muda.

**Valores:** OFF, ON. **De fábrica:** ON.

### 20-3 TX SIDE

<img src="../imagens/tela-menu-txabc.png" alt="O TX SIDE" width="360" align="right">

Por qual vigia o PTT do rádio transmite. Em **OFF**, pela que está em evidência; em **A**, **B** ou **C**, sempre por ela,
qualquer que seja a vigia em evidência. Se a escolhida não existe (a C no DUAL, e o B e a C no SINGLE), vale a que está
em evidência. O PTTB e o PTTC das laterais passam na frente enquanto ficam segurados. Os envios das telas MESSAGES e o
[manipulador de Morse](#11-5-tx-keyer) seguem o mesmo lado.

- Em B ou C, a vigia fica em evidência enquanto o PTT está apertado, e tudo volta como estava ao soltar.
- Num canal sem TX, o lado da TX fica à vista com o aviso **NO TX** até soltar o PTT.

**Valores:** OFF, A, B, C.

### 20-4 WATCH

Quantas vigias a tela principal mostra: **SINGLE** (só o A, em tela cheia; o EXIT não troca), **DUAL** (o A e o B) ou
**TRIPLE** (o A, o B e a C). O que a faixa da C mostra é o [SHOW C](#7-7-show-c).

**Valores:** SINGLE, DUAL, TRIPLE.

## 🔒 O que a gravação do firmware não muda

- **Canais, ajustes e calibração** ficam num chip à parte e **não são tocados** pela gravação do firmware.
- O **modo de gravação** (`UPDATE`) é lido antes de qualquer parte modificada, e o script de montagem recusa escrever
  nele.
- **Voltar ao de fábrica** é só gravar o [firmware original](gravar.md#-voltar-ao-de-fábrica) do seu rádio, do mesmo
  jeito.

As imagens desta página saem da prévia no PC ([firmware/previa/](../../firmware/previa/)), que roda o mesmo código de
desenho que vai para o rádio.
