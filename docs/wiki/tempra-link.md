# Tempra Link do Windows: o manual

<p align="center">
  <a href="tempra-link.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

O **Tempra Link** é o programa para Windows do firmware TEMPRA do **Bajeton BJ-8300**, do **Bajeton BJ-7800** e do **KSUN HF123D**.
Pelo cabo de programação, ele lê, edita e grava os canais, os bancos, as memórias do rádio de AM, FM e SSB e os ajustes do rádio,
guarda backups, faz de **controle remoto**, com a tela do rádio ao vivo no PC, e **grava o próprio firmware**. Pelo Bluetooth, mostra e
manda as **mensagens** de Morse e de APRS. É um `.exe` só, sem instalar nada.
Este manual segue a ordem das páginas do programa, na lista da esquerda.

<p align="center"><img src="../imagens/tempralink-remoto.png" alt="O controle remoto, com a tela do rádio no PC" width="900"></p>

## 📑 Índice

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [1. Antes de começar](#1-antes-de-começar)
- [2. A janela](#2-a-janela): [O alto](#21-o-alto) · [A lista das páginas](#22-a-lista-das-páginas) · [As faixas de aviso](#23-as-faixas-de-aviso) · [A barra de baixo](#24-a-barra-de-baixo)
- [3. Ler o rádio e gravar de volta](#3-ler-o-rádio-e-gravar-de-volta)
- [4. Canais](#4-canais): [A grade](#41-a-grade) · [Editar](#42-editar) · [Buscar e Mostrar os vazios](#43-buscar-e-mostrar-os-vazios) · [Novo canal e Apagar](#44-novo-canal-e-apagar) · [Copiar e colar](#45-copiar-e-colar) · [Importar e Exportar CSV](#46-importar-e-exportar-csv) · [Os bancos de cada canal](#47-os-bancos-de-cada-canal) · [A ordem dos canais](#48-a-ordem-dos-canais)
- [5. Bancos](#5-bancos): [A grade](#51-a-grade) · [Subir e Descer o banco](#52-subir-e-descer-o-banco) · [Bancos pelas zonas de fábrica](#53-bancos-pelas-zonas-de-fábrica)
- [6. Rádio AM/FM/SSB](#6-rádio-amfmssb): [As memórias](#61-as-memórias) · [Mostrar as vazias e Apagar](#62-mostrar-as-vazias-e-apagar)
- [7. Ajustes](#7-ajustes): [As pastas e a busca](#71-as-pastas-e-a-busca) · [Além do menu](#72-além-do-menu) · [O ROGER CUSTOM](#73-o-roger-custom) · [O ROGER SOUND](#74-o-roger-sound)
- [8. Logo de abertura](#8-logo-de-abertura): [Ler do rádio e Salvar como PNG](#81-ler-do-rádio-e-salvar-como-png) · [Escolher imagem](#82-escolher-imagem) · [Gravar no rádio](#83-gravar-no-rádio)
- [9. Controle remoto](#9-controle-remoto): [Conectar e Desconectar](#91-conectar-e-desconectar) · [A tela do rádio no PC](#92-a-tela-do-rádio-no-pc) · [O teclado na tela](#93-o-teclado-na-tela) · [O teclado do PC](#94-o-teclado-do-pc) · [O PTT](#95-o-ptt) · [Tela do rádio: Acesa ou Apagada](#96-tela-do-rádio-acesa-ou-apagada) · [Quando a ligação cai](#97-quando-a-ligação-cai) · [Pelo Bluetooth](#98-pelo-bluetooth)
- [10. Mensagens](#10-mensagens): [Abrir a conversa](#101-abrir-a-conversa) · [Enviar](#102-enviar)
- [11. Firmware](#11-firmware): [Gravar o firmware, passo a passo](#111-gravar-o-firmware-passo-a-passo) · [Se não der certo](#112-se-não-der-certo) · [Voltar ao de fábrica](#113-voltar-ao-de-fábrica) · [As versões do firmware](#114-as-versões-do-firmware) · [O Tempra Link mais novo](#115-o-tempra-link-mais-novo) · [Os firmwares baixados](#116-os-firmwares-baixados)
- [12. Backup](#12-backup): [Os backups automáticos](#121-os-backups-automáticos) · [Salvar e Abrir backup](#122-salvar-e-abrir-backup) · [Restaurar](#123-restaurar) · [O que o backup guarda](#124-o-que-o-backup-guarda)
- [13. Registro](#13-registro)
- [14. Bluetooth (experimental)](#14-bluetooth-experimental)
- [15. Problemas comuns](#15-problemas-comuns)
- [16. O app do celular (Android)](#16-o-app-do-celular-android)
<!-- /indice -->

## 1. Antes de começar

- **O firmware do rádio.** O Tempra Link 1.8 trabalha com o firmware TEMPRA **V4.8T** (e com a V4.7T, a V4.6T, a V4.5T, a V4.4T, a V4.3T, a
  V4.2T e a V3.8T, que só existiu em teste). Com o firmware de fábrica ou com um TEMPRA de antes, ele não lê nem grava
  nada, mas grava o firmware certo: veja [Gravar o firmware](#111-gravar-o-firmware-passo-a-passo).
- **O cabo** é o de programação USB do rádio, com o chip CH340, o mesmo do CPS de fábrica e do CHIRP. Se o Windows não o
  reconhece, instale o driver do `CH340-driver.zip` do release (veja na
  [página de gravar](gravar.md#-o-cabo-e-o-driver)).
- **Baixe** o `TempraLink-BJ8300_v1.8.exe` da
  [página do release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest) e ponha numa pasta sua.
  Ele não instala nada: os backups ficam na pasta do usuário ([Backup](#12-backup)).
- **Na primeira vez,** o Windows pode avisar que o programa é de um editor desconhecido (o SmartScreen), porque o `.exe`
  não é assinado: **Mais informações** → **Executar assim mesmo**.
- **O idioma** segue o do Windows: português num Windows em português, inglês nos outros.
- **A internet** só serve para, ao abrir, procurar no GitHub o firmware e o Tempra Link mais novos (sem login). Sem ela,
  todo o resto funciona, e o firmware se grava de um `.anc` baixado antes.
- **Feche o CHIRP, o CPS e o BinTalk** antes de usar o cabo: só um programa por vez abre a porta.

## 2. A janela

Numa janela pequena, a página que não cabe rola, pelas barras ou pela roda do mouse. A lista das páginas, o alto e a barra de baixo ficam
sempre no lugar.

### 2.1 O alto

A **porta** do cabo (`USB-SERIAL CH340 (COMx)`; a última opção da lista procura o rádio pelo
[Bluetooth](#14-bluetooth-experimental)), **Atualizar** (a lista das portas, depois de ligar o cabo), **Desfazer**
(também Ctrl+Z), **Ler do rádio** e **Gravar no rádio**. Embaixo do título, o rádio, a versão do firmware e de onde veio
a memória que está na tela (a leitura, com a hora, ou o backup aberto); em âmbar, quantas mudanças ainda não foram para o
rádio.

### 2.2 A lista das páginas

À esquerda: **Canais**, **Bancos**, **Rádio AM/FM/SSB**, **Ajustes**, **Logo de abertura**, **Controle remoto**,
**Mensagens**, **Firmware**, **Backup** e **Registro**, na ordem deste manual. Com versão nova do Tempra Link ou do firmware, a
**Firmware** fica em âmbar.

### 2.3 As faixas de aviso

Faixas âmbar aparecem no alto da janela:

- **O Tempra Link mais novo:** "Há um Tempra Link novo"; o **Atualizar...** pergunta antes de atualizar
  ([O Tempra Link mais novo](#115-o-tempra-link-mais-novo)).
- **O firmware mais novo,** depois de ler o rádio, quando o GitHub tem um TEMPRA mais novo que o dele: o botão leva à
  página Firmware.
- **A velocidade do cabo,** se ele conversou abaixo de 460800: explica como subir o **SYSTEM > CABLE SPEED** e tem a
  opção **Não mostrar mais**.

O **×** esconde a faixa até fechar o programa.

### 2.4 A barra de baixo

A última mensagem (todas ficam na página [Registro](#13-registro)). No canto direito, a velocidade em que o rádio
respondeu da última vez (`Cabo a 460800 bps`), ou `Bluetooth`. Enquanto o firmware grava, essa barra fica vermelha, com
uma roda girando.

## 3. Ler o rádio e gravar de volta

1. Ligue o rádio normalmente (fora do modo UPDATE) e ligue o cabo nele e no PC.
2. Escolha a porta do cabo no alto (**Atualizar**, se ela não aparece).
3. **Ler do rádio.** Vêm os canais, os bancos, as memórias do rádio de AM, FM e SSB, os ajustes, os textos do APRS e do
   Morse, o DTMF, os VFOs e as notas do ROGER CUSTOM, e cada leitura guarda sozinha um backup.
4. Mude o que quiser nas páginas. **Desfazer** volta uma mudança por vez.
5. **Gravar no rádio.** Só vai o que mudou: das áreas de fábrica, o setor de 4 KB inteiro em que houve mudança, como o
   CHIRP grava (o rádio só apaga o setor quando a gravação começa nele). Antes, o Tempra Link confere que o rádio não
   mudou desde a leitura (se mudou, nada se grava: leia de novo); depois, lê de volta o que gravou nos setores dos
   bancos e dos registros do TEMPRA. Com um backup aberto, o botão vale logo ao abrir, mesmo sem mudança, e grava por
   cima tudo o que o backup tem de diferente do rádio, menos a calibração, que é de cada rádio: é assim que se restaura.
6. **Mudou os bancos?** Desligue e ligue o rádio: ele monta os bancos na partida.

## 4. Canais

<p align="center"><img src="../imagens/tempralink-canais.png" alt="A página Canais" width="900"></p>

### 4.1 A grade

Os 960 canais, como numa planilha: o nome (até 12 letras), o RX e o TX, os tons, a potência, a largura, a modulação, o
BCL, a varredura, o scramble, o encrypt, o grupo DTMF, o PTT-ID e os bancos de cada um.

### 4.2 Editar

Dois cliques na célula, ou Enter, F2 ou espaço; num campo de texto, é só começar a digitar. Enter confirma e desce para
a linha de baixo, e Esc desiste. As colunas de opções abrem a lista do rádio, e começar a digitar nelas escolhe a opção
que começa assim ("b" põe Baixa na potência; "1" e "5" em seguida, o grupo 15). Com várias linhas escolhidas, a mudança
vale para todas. A opção escolhida na lista vale na hora (o Esc volta à de antes), e o texto digitado já acende o
**Gravar no rádio**, antes de sair da célula.

### 4.3 Buscar e Mostrar os vazios

**Buscar** procura por nome, frequência ou tom. **Mostrar os vazios** mostra também os números livres.

### 4.4 Novo canal e Apagar

**Novo canal** pega o primeiro número livre e abre a frequência de RX. **Apagar** (ou Delete) apaga os canais
escolhidos.

### 4.5 Copiar e colar

Ctrl+C e Ctrl+V, ou pelo botão direito, como numa planilha: escolhida a partir da coluna **Nº**, vai o canal inteiro; de
outra coluna, só as células. Um valor colado em várias células escolhidas vai para todas (o mesmo banco ou a mesma
potência em vários canais), e um bloco vai a partir da célula escolhida. Um valor que não serve na coluna não muda nada,
e o motivo aparece embaixo.

### 4.6 Importar e Exportar CSV

No formato do CHIRP, para trazer os canais de outro rádio ou de uma planilha, e para levá-los.

### 4.7 Os bancos de cada canal

A última coluna diz em quais dos 16 bancos o canal está; na célula, cada banco se marca e desmarca. Com várias linhas
escolhidas, o seletor muda só o banco marcado ou desmarcado, e os outros bancos de cada canal ficam. Digitar o número do
banco na célula o põe ou o tira (o 1 espera um instante pelo segundo algarismo, de 10 a 16, ou pelo Enter).

### 4.8 A ordem dos canais

Escrever outro número na coluna **Nº** muda o canal de lugar; se o número estiver ocupado, ele e os que vêm logo depois
descem uma posição, até o primeiro número livre. Pelo botão direito (ou Ctrl++ e Ctrl+-):

- **Inserir linha** abre um número vazio no canal escolhido e desce os de baixo;
- **Remover linha** tira o canal e sobe os de baixo;
- **Compactar a numeração** põe os canais em 1, 2, 3..., na ordem, sem os números vazios no meio.

Os bancos vão com cada canal, e o canal da C do TRIPLE acompanha; o do A e o do B o rádio guarda à parte, e eles ficam
no número em que estavam. Uma faixa no alto conta o que mudou de número, com um **Desfazer**.

## 5. Bancos

<p align="center"><img src="../imagens/tempralink-bancos.png" alt="A página Bancos" width="900"></p>

### 5.1 A grade

Os 16 bancos: o **nome** (até 12 letras), o ativo em cada vigia (as colunas **A**, **B** e **C**, SIM ou NÃO) e quantos
**canais** cada um tem. Cada vigia tem os seus desde a V4.4T; até a V4.3T o rádio usa os do A nas três.

- Com bancos ativos, o rádio mostra só os canais deles, no sobe e desce e na busca; sem nenhum, mostra todos.
- Para pôr um canal num banco, use a [coluna Bancos](#47-os-bancos-de-cada-canal) da página Canais.
- Um banco ativo sem canal o rádio recusa: ele sai desligado na gravação.
- Depois de gravar os bancos, desligue e ligue o rádio.

### 5.2 Subir e Descer o banco

Levam o banco escolhido na grade ao lugar do vizinho, com o nome, os canais e o ligado.

### 5.3 Bancos pelas zonas de fábrica

O firmware de fábrica guardava os canais em 15 zonas de 64 (1 a 64, 65 a 128...), e o TEMPRA não as usa, então quem
gravou o TEMPRA por cima do de fábrica fica com os canais fora de qualquer banco. O botão põe os canais de cada zona no
banco do mesmo número (1 a 15), sem tirá-los dos bancos em que já estão.

## 6. Rádio AM/FM/SSB

<p align="center"><img src="../imagens/tempralink-radio.png" alt="A página Rádio AM/FM/SSB" width="900"></p>

### 6.1 As memórias

As memórias do rádio de AM, FM e SSB: 15 de cada modo (o LSB, o USB e o CW usam as do SSB), como o rádio as guarda: a
frequência e o nome (até 12 letras) e, no SSB, a largura e o BFO. No rádio, elas se chamam pelo modo memória, e o nome
aparece na tela ([o rádio de AM, FM e SSB](radio.md#18-3-radio)). O CHIRP mostra as mesmas memórias nos sub-rádios
**FM Broadcast**, **AM Broadcast** e **HF**.

### 6.2 Mostrar as vazias e Apagar

Como nos canais, só as salvas aparecem, e **Mostrar as vazias** mostra as 45. Uma vazia nasce pela frequência: FM de 64
a 108 MHz (`101.1`), AM de 153 a 279, de 520 a 1710 e de 2300 a 30000 kHz (`1530`, ou `7.2 MHz`), SSB de 150 a 30000
kHz. **Apagar** (ou Delete) apaga as escolhidas: a frequência e o nome.

## 7. Ajustes

<p align="center"><img src="../imagens/tempralink-ajustes.png" alt="A página Ajustes, na pasta SCAN" width="900"></p>

### 7.1 As pastas e a busca

As pastas do menu do rádio, com os mesmos nomes e os mesmos valores ([cada item explicado](radio.md)). A busca, no alto,
procura o item em todas. Edita-se como na página Canais.

As cores do rádio ficam na pasta **STYLE**. Trocar o **KEYPAD**, na SYSTEM, pergunta antes, como no rádio: a opção é só
para o rádio com aquele nome (o BJ-8300, o [KSUN HF123D](ksun-hf123d.md) ou o [BJ-7800](bj-7800.md)).

### 7.2 Além do menu

- **Também aqui:** as frequências dos VFOs A, B e C (na pasta CHANNEL), o OFFSET deles (REPEATER), os 15 códigos DTMF
  (DTMF) e os textos do APRS e do Morse (APRS (SMS) e MORSE).
- **Ficam de fora** o que é ação ou tela no rádio (MESSAGES, CH MEMORY, RESET, VERSION e SCAN ADD), os bancos (página
  própria) e o RX GAIN.

### 7.3 O ROGER CUSTOM

<a id="8-roger-custom"></a>

<p align="center"><img src="../imagens/tempralink-roger.png" alt="O editor do ROGER CUSTOM, na pasta TX" width="900"></p>

O ROGER CUSTOM toca, no fim de cada transmissão, uma melodia de até **32 notas** e **3 s**, cada nota de **300 a
3000 Hz** (ou uma pausa) e de **10 a 1000 ms**. Ela se compõe na pasta **TX** dos ajustes e vai para o rádio com o resto,
no **Gravar no rádio**. Desde a V4.6T são três melodias, **CUSTOM 1 a 3**, uma por aba.

1. Escolha **CUSTOM 1**, **2** ou **3** no ROGER, o primeiro item da pasta TX, e a aba dela.
2. Clique numa tecla do piano para ouvi-la; dois cliques, ou arrastar a tecla para a linha do tempo, põem a nota.
3. Na linha, arraste a nota para cima e para baixo (o tom), pela ponta direita (a duração) e para os lados (a ordem).
   **Notas novas** escolhe a duração das próximas, e **+ Pausa** põe um silêncio.
4. **Tocar** (ou a barra de espaço) toca tudo no PC, e **Da escolhida**, a partir da nota escolhida. **Apagar** (ou
   Delete) tira a nota escolhida. Em **Nota escolhida**, o tom (Hz) e a duração (ms) também se digitam.
5. **Modelos...** traz melodias prontas, e **Importar MIDI ou som...** tira a melodia de um arquivo MIDI ou de um som, a
   partir de **Começar em** e por **Duração** segundos. A melodia que sai de um som é aproximada.
6. **Gravar no rádio.**

### 7.4 O ROGER SOUND

Nas abas **SOUND 1 a 3**, o próprio som de um MP3 ou WAV, até **3 s**, vai para o rádio e toca no fim da transmissão.

1. **Abrir MP3 ou WAV...** e, se o arquivo passar de 3 s, **Começar em**.
2. **Ouvir** toca no PC o que vai para o rádio (8 kHz, a qualidade de um rádio).
3. **Gravar no rádio** grava só esse som, na hora; **Apagar do rádio** o tira.
4. Escolha **SOUND 1**, **2** ou **3** no ROGER.

Os sons não entram no backup.

## 8. Logo de abertura

<a id="9-logo-de-abertura"></a>

<p align="center"><img src="../imagens/tempralink-logo.png" alt="A página Logo de abertura, com o logo lido do rádio" width="900"></p>

### 8.1 Ler do rádio e Salvar como PNG

**Ler do rádio** traz a imagem que o rádio mostra ao ligar (160 × 138), e **Salvar como PNG...** a guarda.

### 8.2 Escolher imagem

**Escolher imagem...** abre uma imagem do PC. As de 160 × 138 vão como estão, e as outras se ajustam: preenchendo a tela
(corta as sobras) ou inteiras (com faixas pretas).

### 8.3 Gravar no rádio

Grava o logo a partir da V4.6T, e confere lendo de volta. A V4.5T e as de antes não gravam o logo pelo cabo: o Tempra
Link avisa. Gravar nelas o logo que o rádio já tem passa, porque a leitura de volta bate sem nada ter sido gravado. No
rádio, o logo aparece na partida com o [POWER-ON MSG](radio.md#7-4-power-on-msg) em LOGO.

## 9. Controle remoto

<a id="10-controle-remoto"></a>

<p align="center"><img src="../imagens/tempralink-remoto.png" alt="O controle remoto ligado pelo cabo" width="900"></p>

### 9.1 Conectar e Desconectar

Com o rádio ligado normalmente, **Conectar** liga o controle remoto, e o rádio continua funcionando como sempre.
Enquanto ele está ligado, as outras páginas ficam paradas: aparecem apagadas na lista, e para usá-las é só tocar em
**Desconectar**. Ao lado do Desconectar, o estado: quem recebe, o S e a tensão.

### 9.2 A tela do rádio no PC

Pelo cabo, a tela do rádio aparece no PC, nas cores do tema dele, e muda com ela. Ela é desenhada no PC com o mesmo código da tela do firmware, a
partir do que o rádio manda.

### 9.3 O teclado na tela

Cada tecla fica apertada no rádio enquanto o botão do mouse está apertado nela; segurar 1 s é o toque longo
([o que cada tecla faz](radio.md#-o-teclado-e-os-atalhos)). Com o rádio em [HF123D](ksun-hf123d.md#-as-teclas), aparecem
também a **VFO/MR** e a **A/B**, e em [BJ-7800](bj-7800.md#-as-teclas), elas e a **BAND**.

<p align="center"><img src="../imagens/tempralink-remoto-bj7800.png" alt="O controle remoto com as teclas do BJ-7800" width="900"></p>

### 9.4 O teclado do PC

Com esta página aberta, onde estiver o foco (fora de um campo ou de uma lista): as setas são o ▲ e o ▼, o Enter é o
MENU, o Backspace e o Esc são o EXIT, os números, o * e o # são os do rádio, o F2 e o F3 são o PF2 e o PF3, o F4 e o F5
são a VFO/MR e a A/B do KSUN HF123D e do BJ-7800, o F6 é a BAND do BJ-7800, e a barra de espaço é o PTT (que só transmite pelo Bluetooth). Segurar a tecla segura a do rádio, e ela se solta sozinha se a janela
perder o foco.

### 9.5 O PTT

Transmite enquanto estiver apertado, e o TX TIMEOUT do rádio vale também. Se o PC parar de mandar por 1 s, o rádio solta
a tecla e o PTT sozinho. **Só pelo Bluetooth:** pelo cabo, ele não transmite e mostra um aviso, porque o RF do rádio
transmitindo com o cabo plugado trava o chip USB do cabo (medido: o Windows diz que o dispositivo não está funcionando, e
a ligação só volta replugando o USB).

### 9.6 Tela do rádio: Acesa ou Apagada

Em **Apagada**, a tela do rádio fica apagada, para poupar a bateria. Uma tecla do rádio a acende, e a chave volta a
**Acesa**.

### 9.7 Quando a ligação cai

O RF do PTT pode derrubar o USB do cabo, que volta como outra porta. O Tempra Link se reconecta sozinho, a cada segundo,
até o **Desconectar**. Pelo cabo, ele volta na velocidade em que o rádio falava e, sem resposta, tenta as outras: o
**CABLE SPEED** trocado pelo próprio controle remoto reinicia o rádio na nova.

### 9.8 Pelo Bluetooth

Vem também a tela, uma de cada vez, mais devagar que pelo cabo, e parada enquanto o PTT está apertado. Ela precisa da
V4.3T: até a V4.2T, a fila do Bluetooth do rádio perdia o fim de cada tela, e ela nunca chegava. Ao fim de cada ligação,
o Registro diz quantas telas chegaram inteiras e quantas estragadas. No rádio, deu certo no Tempra Link do PC.

Com o cabo plugado, o microfone e o alto-falante do rádio podem passar a ser os do plugue: isso não foi testado no BJ.

## 10. Mensagens

<p align="center"><img src="../imagens/tempralink-mensagens.png" alt="A página Mensagens, no APRS" width="900"></p>

As mensagens de **Morse** e de **APRS** do rádio, como numa conversa: as mesmas das telas MESSAGES dele
([a do Morse](radio.md#11-1-messages) e [a do APRS](radio.md#1-3-messages)). **Só pelo Bluetooth** e com o firmware **V4.8T** ou mais novo:
pelo cabo, a página avisa e não envia, porque o rádio transmitindo trava o chip USB do cabo, como no [PTT](#95-o-ptt).

### 10.1 Abrir a conversa

1. Escolha o rádio pelo [Bluetooth](#14-bluetooth-experimental), na lista do alto, e clique em **Conectar**, nesta página ou na do
   controle remoto: a ligação é a mesma, e com ela dá para ir de uma página à outra.
2. Escolha **Morse** ou **APRS**. O rádio vai para a tela MESSAGES dele, porque é só com ela aberta que ele recebe mensagens, e fica nela
   enquanto esta página está à vista.
3. **Desconectar**, ou ir a outra página, fecha a tela no rádio. Se alguém a fechar nele, um aviso em âmbar diz que o
   rádio parou de receber, com o botão **Abrir de novo**.

- **As cores** são as do rádio: em âmbar, o que chega para o seu indicativo; em ciano, à direita, o que você mandou.
- **✓ entregue:** o outro lado confirmou a sua mensagem de APRS.
- **Mostrar tudo,** no APRS, põe também as posições, os status e as confirmações.
- **Ajustes do Morse...** e **Ajustes do APRS...** abrem a pasta deles nos [Ajustes](#7-ajustes), depois de desconectar.
- **Botão direito** numa mensagem: **Copiar o texto**.

### 10.2 Enviar

Escreva até **37 letras** e clique em **Enviar**, ou aperte Enter: o rádio transmite **na hora**, na frequência em que ele está e na vigia do
[TX SIDE](radio.md#20-3-tx-side). **Parar** corta no meio. A caixa abre com o texto que está gravado no rádio, e mandar outro não o muda.
Os acentos saem ao enviar.

- **No APRS,** o **Para** é o indicativo de quem recebe. Vazio, o texto vai para todos, como status. Clique numa mensagem para responder a
  quem a mandou. O rádio precisa do seu indicativo no [CALLSIGN](radio.md#1-1-callsign).
- **No Morse,** a mensagem vai em tom no FM, com o SPEED e o TONE do rádio.
- **Uma mensagem longa** para no [TX TIMEOUT](radio.md#19-2-tx-timeout) do rádio: em Morse, 37 letras a 10 WPM levam uns 40 s.
- **Se o rádio estiver ocupado,** com o PTT ou uma tecla apertada, nada vai, e a página diz por quê.

A conversa mora no rádio, no histórico das telas MESSAGES. Se a ligação cair, o rádio continua na tela dele: o EXIT a fecha.

## 11. Firmware

<a id="10-firmware"></a>

<p align="center"><img src="../imagens/tempralink-firmware.png" alt="A página Firmware" width="900"></p>

A página **Firmware** grava o `.anc` pelo cabo, com o rádio no modo **UPDATE**, pelo mesmo protocolo do gravador de
fábrica (o BinTalk). Antes, o arquivo se confere inteiro: o tamanho, a camada KDH, os CRCs do cabeçalho, da tabela e de
cada parte, e a marca do hardware do BJ-8300. O que não passa não vai para o rádio. Os de fábrica (o V0.12 do
BJ-8300, o V0.17 do BJ-7800 e o V0.09 do KSUN HF123D) passam igual. Os canais, os ajustes e a calibração ficam num chip à parte, que a gravação do firmware não toca.

### 11.1 Gravar o firmware, passo a passo

<a id="101-gravar-o-firmware-passo-a-passo"></a>

<a id="11-gravar-o-firmware"></a>

1. **Leia o rádio antes** (página Canais), para ter o backup dos canais e dos ajustes.
2. **O arquivo.** O mais fácil é o botão **Baixar e gravar a V4.8T**: ele baixa do GitHub o firmware mais novo com que
   este Tempra Link trabalha, confere pelo tamanho e pelo SHA-256 e segue para a gravação. Ou **Escolher...** um `.anc`
   do PC; um `BJ8300_BANK_v*.anc` na pasta do programa já abre sozinho.
3. **A porta** é a do cabo, no alto: o firmware não se grava pelo Bluetooth.
4. **O modo UPDATE:** desligue o rádio e ligue-o segurando o **PTT2** e o **atalho**, até aparecer `UPDATE` na tela.
5. **Gravar** (ou **Baixar e gravar**). O Tempra Link pergunta antes, e a gravação começa.
6. **Espere, sem desligar o rádio nem tirar o cabo.** A barra de baixo fica vermelha, com uma roda girando, e diz o que
   acontece:
   - *chamando o rádio no modo UPDATE*: ele tenta 5 vezes, de 2 em 2 s;
   - *Mandando ao rádio o programa que grava o firmware (leva uns 30 segundos)*: nessa hora a barra de andamento fica
     parada;
   - *Gravando o firmware no rádio*: uns 2 minutos;
   - *O rádio terminou a gravação.*
7. **Desligue e ligue o rádio.** Em **SYSTEM > VERSION** aparece `Firmware: V4.8T`. O botão **Verificar o rádio e o
   GitHub**, com o rádio ligado normalmente, mostra a versão também.
8. **Só num KSUN HF123D ou num BJ-7800:** no rádio, escolha o seu em **SYSTEM > KEYPAD** ([a página do KSUN HF123D](ksun-hf123d.md),
   [a do BJ-7800](bj-7800.md)).

<p align="center"><img src="../imagens/tempralink-gravando.png" alt="A gravação em andamento: a barra de baixo em vermelho" width="900"></p>

O **Cancelar** só vale antes de o rádio responder: depois, parar o deixaria sem firmware, e a gravação segue até o fim.

### 11.2 Se não der certo

- **"O rádio não respondeu"** na gravação: confira o `UPDATE` na tela, o cabo e a porta, e que nenhum outro programa está
  com ela. Desligue o rádio, ponha-o de novo no UPDATE e grave de novo.
- **Uma gravação interrompida** (o cabo que saiu, a bateria que acabou) não foi testada. O modo UPDATE roda na partida,
  antes de qualquer parte que o TEMPRA modifica, e foi assim que o rádio voltou de um firmware de teste que não ligava;
  o mesmo caminho é a primeira coisa a tentar.

### 11.3 Voltar ao de fábrica

**Voltar ao de fábrica...** pergunta de qual rádio é e grava o firmware de fábrica dele: **BJ-8300 (V0.12)**,
**KSUN HF123D (V0.09)** ou **BJ-7800 (V0.17)**. O arquivo é o de `firmware/original/` ao lado do programa ou, sem ele, o deste repositório, baixado
e conferido por um SHA-256 fixo.

<p align="center"><img src="../imagens/tempralink-voltar.png" alt="A escolha do firmware de fábrica" width="900"></p>

Escolha o do rádio que está no cabo. Com o de fábrica, o Tempra Link deixa de falar com o rádio até o TEMPRA ser gravado de
novo; no BJ-8300, os canais se editam pelo CHIRP, nos modelos de fábrica.

### 11.4 As versões do firmware

<a id="13-as-versões-do-firmware"></a>

Desde a V3.8T, o rádio diz a versão do firmware pelo cabo e pelo Bluetooth, e o Tempra Link só trabalha com as que
conhece, porque cada versão pode guardar as coisas em outro lugar da memória. Com outra, ele não lê nem grava nada e
oferece o certo:

| No rádio | O que o Tempra Link 1.8 faz |
|---|---|
| TEMPRA V4.8T, V4.7T, V4.6T, V4.5T, V4.4T, V4.3T, V4.2T ou V3.8T | tudo |
| TEMPRA de antes, até a V3.7T (não diz a versão) | não lê nem grava; oferece baixar e gravar a V4.8T |
| o firmware de fábrica (V0.12) | não lê nem grava; oferece baixar e gravar a V4.8T |
| TEMPRA mais novo que a V4.8T | não lê nem grava; oferece o Tempra Link mais novo |

O driver do CHIRP faz o mesmo: cada release traz o módulo da versão dele.

### 11.5 O Tempra Link mais novo

Ao abrir, o Tempra Link procura no GitHub também uma versão mais nova dele mesmo. Havendo, a faixa "Há um Tempra Link
novo" aparece no alto: o **Atualizar...** pergunta, baixa, confere pelo SHA-256, põe a nova no lugar desta e a abre. O
botão **Atualizar o Tempra Link**, nesta página, faz o mesmo.

### 11.6 Os firmwares baixados

Ficam em `%LOCALAPPDATA%\TempraLink\firmware`, e ficam os 5 baixados por último. A página diz quantos há, com **Abrir a
pasta** e **Limpar...**; um firmware apagado se baixa de novo do GitHub.

## 12. Backup

<a id="11-backup"></a>

<a id="12-backup-e-registro"></a>

### 12.1 Os backups automáticos

Cada leitura do rádio guarda um backup sozinha, em `%LOCALAPPDATA%\TempraLink\backups`, e ficam os 30 mais novos. A
página Backup diz quantos há, e tem **Abrir a pasta** e **Limpar...**, que pergunta antes e apaga só os automáticos deste
rádio.

### 12.2 Salvar e Abrir backup

**Salvar backup...** guarda a memória que está na tela, com as mudanças que ainda não foram para o rádio, e **Abrir
backup...** a traz de volta.

### 12.3 Restaurar

Abra o backup e clique em **Gravar no rádio**: com um backup aberto, o botão vale mesmo sem mudança, e grava tudo o que o
backup tem de diferente do rádio, menos a calibração, que é de cada rádio.

### 12.4 O que o backup guarda

O backup (`.tempra`) guarda os canais, os ajustes, os bancos, os textos, o DTMF, o WATCH, o VFO C, as notas do ROGER
CUSTOM (as três melodias) e a calibração do rádio. Os sons do ROGER SOUND não entram. Um backup de antes abre, com as
melodias que ele não tem vazias. O do Tempra Link do Baofeng UV-17L não abre aqui, e o deste não abre lá.

## 13. Registro

<a id="12-registro"></a>

<p align="center"><img src="../imagens/tempralink-registro.png" alt="A página Registro" width="900"></p>

Tudo o que aconteceu desde que o programa abriu, com a hora: é o que ajuda a entender um problema.

## 14. Bluetooth (experimental)

<a id="13-bluetooth-experimental"></a>

Com o **BLUETOOTH** do rádio em ON (pasta SYSTEM), a última opção da lista de portas procura o rádio pelo Bluetooth do PC
por 6 s, e os achados entram na lista. Só aparecem os rádios cujo nome termina em **-TEMPRA**: o **BJ8300-TEMPRA**, o
**HF123D-TEMPRA** e o **BJ7800-TEMPRA**, conforme o [SYSTEM > KEYPAD](radio.md#16-5-keypad) dele. Com um firmware de antes da V4.3T,
que se chama walkie-talkie como o de fábrica, grave a V4.8T pelo cabo. O Tempra Link 1.7 e os de antes só acham o BJ8300-TEMPRA.

Se o rádio não responde logo que a ligação abre, o Tempra Link tenta de novo sozinho, até três vezes.

Pelo Bluetooth vão a leitura, a gravação dos canais e o controle remoto, com a tela; o firmware só se grava pelo cabo. No rádio,
o controle remoto pelo Bluetooth, com a tela, que precisa da V4.3T, funcionou com o [app do celular](celular.md) e com o do PC. A
leitura e a gravação por ele funcionaram com o app do celular; com o do PC ainda não foram testadas.

**Do Bluetooth para o cabo.** Depois de qualquer conversa pelo Bluetooth, o rádio deixa de ouvir o cabo até o fim de
uma leitura ou gravação, ou até ser desligado e ligado. A leitura e a gravação terminam assim por conta própria, e o
controle remoto também: ao desconectar, ele abre e fecha uma sessão curta, e o cabo volta a funcionar. Se o Bluetooth
cair no meio, ou se o rádio foi usado por outro programa pelo Bluetooth, desligue e ligue o rádio antes de usar o cabo.

## 15. Problemas comuns

<a id="14-problemas-comuns"></a>

- **A porta não aparece:** ligue o cabo e clique em **Atualizar**. Se ainda não aparece, instale o driver do CH340.
- **"O rádio não respondeu"** ao ler ou no controle remoto: o rádio tem de estar ligado normalmente, fora do UPDATE, com
  o plugue do cabo bem encaixado. Feche o CHIRP, o CPS e o BinTalk. Se você subiu o **SYSTEM > CABLE SPEED** e o PC
  deixou de achar o rádio, volte-o para a velocidade de antes: o cabo não aguenta a mais alta. Com a V4.2T, que fala só
  a 460800, grave a V4.8T pelo BinTalk: ela parte a 57600 ([Gravar o firmware](gravar.md#-se-der-errado)).
- **"Este rádio está com o firmware ..., antigo para este Tempra Link"**, ou com o de fábrica: grave a V4.8T pela página
  Firmware ([As versões do firmware](#114-as-versões-do-firmware)).
- **"O rádio mudou desde a leitura (...). Nada foi gravado"**: o rádio foi mexido depois da leitura. Leia de novo e refaça
  as mudanças (ou salve um backup antes de ler, e grave a partir dele).
- **O GitHub não responde** (sem internet, ou um firewall que barra o programa): o resto funciona. Para o firmware, use um
  `.anc` baixado da página de releases.

## 16. O app do celular (Android)

<a id="15-o-app-do-celular-android"></a>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Baixar%20na%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Baixar o Tempra Link na Play Store" height="40"></a>
</p>

O Tempra Link também está no celular, pelo Bluetooth do rádio: o controle remoto com a tela dele, as mensagens, os canais, os bancos, os
ajustes, o ROGER, o logo de abertura e os backups, que abrem no do PC e os do PC nele. É de graça.

**[📱 O manual do app do celular](celular.md)**, com as telas.

O celular não grava firmware: isso continua neste, pelo cabo ([Firmware](#11-firmware)).

---

O código do Tempra Link, os testes e o funcionamento por dentro estão em [tempralink/](../../tempralink/LEIAME.md).
