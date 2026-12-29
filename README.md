# Bajeton BJ-8300, BJ-7800 e KSUN HF123D — firmware TEMPRA V4.8T

<p align="center">
  <a href="README.en.md"><img src="docs/imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

Firmware novo para o rádio **Baojie/Bajeton BJ-8300**, feito por engenharia reversa do firmware de fábrica V0.12:
**menu em pastas**, **escuta tripla**, **APRS e Morse**, **16 bancos de canais**, uma **tela nova** em todo o rádio e o
**controle remoto pelo PC**. Junto vem o **Tempra Link**, o programa que grava o firmware e programa o rádio pelo cabo.
O "T" da versão é de **Tempra**.

**📟 Tem um KSUN HF123D ou um Bajeton BJ-7800?** São o mesmo rádio com teclas a mais na frente, e este firmware é para eles também:
[o KSUN HF123D](#-ksun-hf123d-o-mesmo-firmware-serve) e [o BJ-7800](#-bj-7800-o-mesmo-firmware-ainda-sem-teste).

<p align="center">
  <a href="https://github.com/tempraturbo/BajetonBJ8300/releases/latest"><img src="https://img.shields.io/badge/Baixar%20a%20V4.8T-2ea44f?style=for-the-badge&logo=github&logoColor=white" alt="Baixar a V4.8T"></a>
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/App%20para%20Android-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="O app para Android, na Play Store"></a>
  <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki"><img src="https://img.shields.io/badge/Documenta%C3%A7%C3%A3o%20completa-0969da?style=for-the-badge&logo=bookstack&logoColor=white" alt="Documentação completa"></a>
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="https://img.shields.io/badge/Doar%20com-PayPal-00457C?style=for-the-badge&logo=paypal&logoColor=white" alt="Doar com PayPal"></a>
</p>

> [!TIP]
> **💚 Este projeto é livre e gratuito, e vive de doações.** Se o seu BJ-8300 ficou melhor com ele, pague um café para
> o projeto: cada doação vira tempo para novas funções, equipamento para testar e a próxima versão saindo.
> [**Doar com PayPal**](https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6) · [o QR code](#-apoie-o-projeto)

### 📑 Nesta página

- [📻 O que o rádio ganha](#-o-que-o-rádio-ganha)
- [💻 Tempra Link: o rádio pelo PC](#-tempra-link-o-rádio-pelo-pc)
- [📱 **Tempra Link no celular: o rádio pelo Android**](#-tempra-link-no-celular-o-rádio-pelo-android)
- [📥 Como gravar o firmware](#-como-gravar-o-firmware-passo-a-passo): [pelo Tempra Link](#-pelo-tempra-link-automático) ou [pelo BinTalk](#-pelo-bintalk-o-gravador-de-fábrica)
- [📟 **KSUN HF123D: o mesmo firmware serve**](#-ksun-hf123d-o-mesmo-firmware-serve)
- [📟 **BJ-7800: o mesmo firmware, ainda sem teste**](#-bj-7800-o-mesmo-firmware-ainda-sem-teste)
- [🔌 Como usar o CHIRP](#-como-usar-o-chirp-com-este-firmware)
- [📖 Documentação completa](#-documentação-completa)
- [💚 Apoie o projeto](#-apoie-o-projeto)
- [📜 Créditos e licença](#créditos-e-licença)

> [!NOTE]
> **🎉 Novo na V4.8T:** o **[manipulador de Morse](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#11-5-tx-keyer)**, para bater à mão no PTT e no PF2, treinando no
> alto-falante ou transmitindo (contribuição do Hazok652); as **conversas de Morse e APRS** no Tempra Link, no PC e no celular, pelo Bluetooth;
> as mensagens que você manda guardadas no rádio, em ciano; o mesmo firmware no **[BJ-7800](#-bj-7800-o-mesmo-firmware-ainda-sem-teste)**, com a
> tecla **BAND** dele, que também pode ir para uma lateral dos outros dois; e o **Tempra Link 1.8**, que volta ao de fábrica dos três rádios.
> [Tudo o que mudou](https://github.com/tempraturbo/BajetonBJ8300/wiki/Vers%C3%B5es)

<a id="vindo-de-outra-versao"></a>
<a id="vindo-da-v45t"></a>

> [!IMPORTANT]
> **Já usa o TEMPRA? Atualize primeiro o Tempra Link para o 1.8 e grave a V4.8T por ele.** O 1.7 só conhece até a V4.7T,
> e o 1.5 e os de antes não aceitam o arquivo dela, que é maior. Dois jeitos:
>
> 1. **✅ O recomendado: pelo Tempra Link 1.8.** Ao abrir, o que você já tem mostra no alto **Há um Tempra Link novo: a
>    versão 1.8**: clique em **Atualizar...** e em **Sim**, e ele baixa o 1.8, confere, põe no lugar dele e abre de novo
>    (ou baixe o `TempraLink-BJ8300_v1.8.exe` do [release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)). Depois, na página Firmware, **Baixar e gravar a V4.8T**.
> 2. **Ou grave a V4.8T pelo BinTalk**, o gravador de fábrica, com o `BJ8300_BANK_v4.8T.anc` do release.

---

## 📻 O que o rádio ganha

| | | |
|:---:|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#11-5-tx-keyer"><img src="docs/imagens/tela-morse-qsk.png" alt="O manipulador de Morse transmitindo" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#10-mensagens"><img src="docs/imagens/tela-aprs-enviada.png" alt="As mensagens enviadas, em ciano" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-BJ-7800"><img src="docs/imagens/tela-keypad-aviso-7800.png" alt="O KEYPAD do BJ-7800" width="260"></a> |
| 🆕 [**Manipulador de Morse** no PTT e no PF2](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#11-5-tx-keyer) | 🆕 [**Conversas de Morse e APRS** no PC e no celular](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#10-mensagens) | 🆕 [**Também no BJ-7800,** com a BAND](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-BJ-7800) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-style"><img src="docs/imagens/tela-tema-blue.png" alt="O tema BLUE" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-3-theme"><img src="docs/imagens/tela-tema-purple.png" alt="O tema PURPLE" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-2-s-meter"><img src="docs/imagens/tela-tema-pink.png" alt="O tema PINK" width="260"></a> |
| [**STYLE:** o rádio com a sua cor](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-style) | [**8 temas,** e o NIGHT para o escuro](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-3-theme) | [**Barra S e frequência** à sua escolha](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#15-2-s-meter) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-7-waterfall"><img src="docs/imagens/tela-waterfall.png" alt="A WATERFALL" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#16-5-keypad"><img src="docs/imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#9-7-quick-access"><img src="docs/imagens/tela-quick-access.png" alt="O QUICK ACCESS" width="260"></a> |
| [**WATERFALL** mais rápida](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-7-waterfall) | [**Também no KSUN HF123D**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#16-5-keypad) | [**QUICK ACCESS:** 5 atalhos a um toque](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#9-7-quick-access) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-6-sstv"><img src="docs/imagens/tela-sstv.png" alt="O SSTV" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-4-signal-info"><img src="docs/imagens/tela-signal-info.png" alt="A SIGNAL INFO" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-tools"><img src="docs/imagens/tela-tools.png" alt="A pasta TOOLS" width="260"></a> |
| [**SSTV** pelo microfone](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-6-sstv) | [**SIGNAL INFO:** sinal, SNR e TRACK](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-4-signal-info) | [**TOOLS:** as ferramentas num lugar](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-tools) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-principal"><img src="docs/imagens/tela-inicio.png" alt="A tela principal nova" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-como-usar-o-menu"><img src="docs/imagens/tela-menu-pastas.png" alt="O menu em pastas" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#20-watch"><img src="docs/imagens/tela-triple-c.png" alt="O TRIPLE" width="260"></a> |
| [**Tela nova**, com a barra S](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-principal) | [**Menu em 20 pastas**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-como-usar-o-menu) | [**TRIPLE:** três frequências](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#20-watch) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#1-3-messages"><img src="docs/imagens/tela-aprs-rx.png" alt="O APRS" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#11-1-messages"><img src="docs/imagens/tela-morse-messages.png" alt="O Morse" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#3-banks"><img src="docs/imagens/tela-banks-canais.png" alt="Os bancos de canais" width="260"></a> |
| [**APRS:** mensagens e posição](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#1-3-messages) | [**Morse:** lê, envia e bate à mão](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#11-1-messages) | [**16 bancos de canais**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#3-banks) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-5-spectrum"><img src="docs/imagens/tela-espectro.png" alt="O espectro" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#19-1-roger"><img src="docs/imagens/tela-roger-custom.png" alt="O ROGER CUSTOM" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#2-2-eq-bass"><img src="docs/imagens/tela-eq.png" alt="O EQ" width="260"></a> |
| [**Espectro** mais rápido](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#18-5-spectrum) | [**ROGER CUSTOM**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#19-1-roger) | [**EQ** no RX e no TX](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#2-2-eq-bass) |

**E mais:** as laterais com todas as funções e o PTT da vigia B e da C, o squelch pela SNR ou só com voz (pasta SQL), o ROGER com três melodias e três sons de MP3 ou WAV, o
RX WAKE, o logo gravado pelo cabo, o SYSTEM > MEMORY, a barra S do S1 ao S9+60, as memórias do rádio de AM, FM e SSB com nome, scramble que fala com o Baofeng
UV-17L, busca a um canal por 60 ms com o THRESHOLD, compressor e AGC do microfone, ajuste fino do cristal, brilho da
tela, o lado C completo, o controle remoto pelo cabo e pelo Bluetooth e a velocidade do cabo no menu. **[Todas as funções, explicadas na wiki →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio)**

---

## 💻 Tempra Link: o rádio pelo PC

O programa para Windows que vem com este firmware. Ele **grava o firmware sozinho** (do de fábrica para o TEMPRA, sem
baixar nada à mão) e depois programa o rádio inteiro pelo cabo. Um `.exe` só, sem instalar nada.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#9-controle-remoto"><img src="docs/imagens/tempralink-remoto.png" alt="O controle remoto, com a tela do rádio no PC" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#4-canais"><img src="docs/imagens/tempralink-canais.png" alt="Os canais, como numa planilha" width="430"></a> |
| [**Controle remoto:** a tela, o teclado e o PTT do rádio no PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#9-controle-remoto) | [**Canais:** os 960, como numa planilha](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#4-canais) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#73-o-roger-custom"><img src="docs/imagens/tempralink-roger.png" alt="O ROGER CUSTOM, composto num piano" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#8-logo-de-abertura"><img src="docs/imagens/tempralink-logo.png" alt="O logo de abertura do rádio" width="430"></a> |
| [**ROGER CUSTOM:** o seu bipe de fim de câmbio, composto num piano](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#73-o-roger-custom) | [**Logo de abertura:** o que o rádio mostra ao ligar, lido e salvo no PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#8-logo-de-abertura) |

- 🔥 **Grava o firmware:** baixa a versão certa do GitHub, confere e grava pelo cabo; e volta ao de fábrica, o do BJ-8300, o
  do KSUN HF123D ou o do BJ-7800.
- 📻 **Canais e bancos:** como numa planilha (colar em várias células, digitar, mover e inserir linhas), o CSV do
  CHIRP, os bancos de cada vigia e as **memórias do rádio** de AM, FM e SSB, com nome.
- ⌨️ **Teclado do PC** no controle remoto: as setas, os números, o MENU, o EXIT e o PTT.
- 💬 **Mensagens:** as conversas de Morse e de APRS do rádio, para ler e responder pelo Bluetooth.
- ⚙️ **Ajustes:** o menu do rádio, os VFOs, os textos do APRS e do Morse e o DTMF.
- 🎵 **ROGER CUSTOM e SOUND:** três melodias compostas num piano (ou importadas de MIDI e de som) e três sons de
  MP3 ou WAV, que tocam no fim do câmbio.
- 💾 **Backup** a cada leitura, e **se atualiza sozinho** pelo GitHub.
- 📱 **No celular também:** [o app para Android](#-tempra-link-no-celular-o-rádio-pelo-android), pelo Bluetooth.

**[⬇️ Baixar o Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)** ·
**[📖 O manual, com todas as telas](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link)**

---

## 📱 Tempra Link no celular: o rádio pelo Android

O Tempra Link também é um app, **de graça na Play Store**. Pelo Bluetooth, sem cabo nenhum, o celular vira o **controle
remoto** do rádio, com a tela dele ao vivo, mostra as mensagens de Morse e de APRS e programa tudo: canais, bancos e ajustes.

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Baixar%20na%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Baixar o Tempra Link na Play Store" height="44"></a>
</p>

| | | | |
|:---:|:---:|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#3-controle-remoto"><img src="docs/imagens/celular-remoto.png" alt="O controle remoto no celular, com a tela do rádio" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#6-canais"><img src="docs/imagens/celular-canais.png" alt="Os canais no celular" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#7-bancos"><img src="docs/imagens/celular-bancos.png" alt="Os bancos no celular" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#10-roger-custom-e-sound"><img src="docs/imagens/celular-roger.png" alt="O ROGER no celular" width="170"></a> |
| [**Controle&nbsp;remoto**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#3-controle-remoto) | [**Canais&nbsp;e&nbsp;busca**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#6-canais) | [**Os&nbsp;16&nbsp;bancos**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#7-bancos) | [**O&nbsp;seu&nbsp;ROGER**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android#10-roger-custom-e-sound) |

- 🎛️ **O rádio na mão, à distância:** a tela dele ao vivo, todas as teclas e o PTT.
- 💬 **Mensagens de Morse e de APRS** como numa conversa, e o **manipulador de Morse** com as palhetas na tela (com o firmware V4.8T).
- 📻 **Canais e bancos:** criar, buscar, duplicar e mudar vários de uma vez, o CSV do CHIRP e as memórias de AM, FM e SSB.
- ⚙️ **O menu inteiro do rádio**, com busca, e os textos escritos no teclado do celular.
- 🎵 **ROGER e logo de abertura:** a sua melodia, até 3 segundos de um MP3 ou WAV, e a sua imagem.
- 💾 **Backups** que abrem também no Tempra Link do Windows.
- 🔔 **Aviso no celular** quando o rádio recebe.
- 🧪 **Sem rádio por perto?** A demonstração abre o app inteiro com um rádio simulado.

> [!IMPORTANT]
> O rádio precisa estar com o **firmware TEMPRA V4.3T ou mais novo** e com o **SYSTEM > BLUETOOTH** em ON. O celular não grava
> firmware: isso se faz uma vez, pelo cabo, [no PC](#-como-gravar-o-firmware-passo-a-passo). Serve no BJ-8300, no BJ-7800 e no KSUN HF123D, em
> Android 8.0 ou mais novo, de 64 bits.

**[⬇️ Baixar na Play Store](https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink)** ·
**[📖 O manual do app, com as telas](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android)**

---

## 📥 Como gravar o firmware, passo a passo

> [!WARNING]
> **Já usa o TEMPRA?** Atualize primeiro o Tempra Link para o **1.8** e grave a V4.8T por ele, ou grave-a pelo
> BinTalk. [Os detalhes](#vindo-de-outra-versao)

**Do firmware de fábrica para o TEMPRA em uns 3 minutos**, pelo cabo de programação USB do rádio (o de chip CH340, o
mesmo do CPS de fábrica). Dois caminhos:

### 🚀 Pelo Tempra Link: automático

1. Baixe e abra o `TempraLink-BJ8300_v1.8.exe`, do [release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest).
2. Com o rádio ligado e o cabo no PC, clique em **Ler do rádio**. Vendo o firmware de fábrica, ele oferece baixar e
   gravar a V4.8T: **Sim**.
3. Quando ele pedir, desligue o rádio e ligue-o segurando **PTT2 + atalho**, até aparecer `UPDATE`, e confirme.
4. Aguarde a gravação terminar, que dura em média uns 3 minutos, e então desligue e ligue o rádio: `SYSTEM > VERSION`
   mostra `Firmware: V4.8T`.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware#-op%C3%A7%C3%A3o-1-pelo-tempra-link-autom%C3%A1tico"><img src="docs/imagens/tempralink-fabrica.png" alt="Com o firmware de fábrica, ele oferece a V4.8T" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#111-gravar-o-firmware-passo-a-passo"><img src="docs/imagens/tempralink-gravando.png" alt="A gravação em andamento" width="430"></a> |
| [Ele vê o firmware de fábrica e oferece a V4.8T](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware#-op%C3%A7%C3%A3o-1-pelo-tempra-link-autom%C3%A1tico) | [A gravação: a barra vermelha até o fim](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#111-gravar-o-firmware-passo-a-passo) |

### 🔧 Pelo BinTalk: o gravador de fábrica

1. Baixe do [release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest) o `BJ8300_BANK_v4.8T.anc` e o
   `BinTalk-V1.1.zip`, e abra o `BinTe ANC Bootloader.exe`.
2. Escolha o `.anc`, a COM do cabo e **115200**.
3. Desligue o rádio e ligue-o segurando **PTT2 + atalho**, até aparecer `UPDATE`, e clique em **Update**.
4. Espere o `Finish` e desligue e ligue o rádio.

Canais, ajustes e calibração não são tocados pela gravação, e o modo UPDATE roda antes de qualquer parte modificada:
dá para voltar ao de fábrica quando quiser. **[O passo a passo completo: o driver do cabo, o que fazer se der erro e a
volta ao de fábrica →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware)**

---

## 📟 KSUN HF123D: o mesmo firmware serve

<p align="center"><a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-KSUN-HF123D"><img src="docs/imagens/tela-keypad.png" alt="SYSTEM > KEYPAD, com os três rádios" width="300"></a></p>

O **KSUN HF123D** é um BJ-8300 com outro nome: por dentro é o mesmo rádio, e o arquivo a gravar é o mesmo.
**A única diferença são duas teclas a mais na frente dele, a VFO/MR e a A/B.**

| | BJ-8300 | KSUN HF123D |
|---|:---:|:---:|
| O cabo, o modo UPDATE e o arquivo do TEMPRA | os mesmos | os mesmos |
| Teclas **VFO/MR** e **A/B** na frente | não tem | **tem** |
| O que escolher em **SYSTEM > KEYPAD** | BJ-8300 (já vem assim) | **HF123D** |
| Firmware de fábrica, para voltar | V0.12 | V0.09 |

**Para usar no KSUN HF123D:**

1. No Tempra Link, página **Firmware**, clique em **Baixar e gravar a V4.8T** e siga os
   [passos da gravação](#-como-gravar-o-firmware-passo-a-passo).
2. No rádio, abra **SYSTEM > KEYPAD**, escolha **HF123D** e confirme com OK. Pronto: a VFO/MR e a A/B passam a funcionar.

**Para voltar ao de fábrica:** página **Firmware** → **Voltar ao de fábrica...** → **KSUN HF123D (V0.09)**.

O TEMPRA já foi gravado num HF123D e funcionou, com as teclas do BJ. A opção HF123D e a volta ao V0.09 ainda não foram
testadas num deles. **[O que cada tecla faz, e o passo a passo completo →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-KSUN-HF123D)**

---

## 📟 BJ-7800: o mesmo firmware, ainda sem teste

O **Bajeton BJ-7800** é um BJ-8300 com três teclas a mais na frente: a **VFO/MR**, a **A/B** e a **BAND**, que pula de faixa em faixa. O
arquivo a gravar é o mesmo, e os passos também: no fim, escolha **BJ-7800** em **SYSTEM > KEYPAD**. Para voltar: **Voltar ao de
fábrica...** → **BJ-7800 (V0.17)**.

> [!WARNING]
> **Ninguém o gravou num BJ-7800 ainda.** Ele foi feito a partir do firmware de fábrica dele, que usa o mesmo circuito, e testado no PC.
> **[O que se sabe, o que cada tecla faz e o passo a passo →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-BJ-7800)**

---

## 🔌 Como usar o CHIRP com este firmware

Carregue no CHIRP o módulo `bj8300_v4.8TEMPRA.py` do [release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)
(**File → Load Module**, com o modo desenvolvedor ligado) e escolha **Bajeton → BJ8300_v4.8TEMPRA**. Os modelos de
fábrica do CHIRP (Bajeton BJ7800 e Radtel RT-920) não servem para este firmware.
**[O passo a passo →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usando-o-CHIRP)**

---

## 📖 Documentação completa

> [!IMPORTANT]
> **Cada função do rádio e do Tempra Link está explicada em detalhe, com as telas, na
> [📖 wiki do projeto](https://github.com/tempraturbo/BajetonBJ8300/wiki).**

| | |
|---|---|
| 📻 **[Funções do rádio](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio)** | o manual do rádio: o teclado e os atalhos, a tela principal, o menu e cada item das 20 pastas |
| 💻 **[Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link)** | o manual, na ordem das páginas do programa, com as telas |
| 📱 **[Tempra Link no Android](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-no-Android)** | o app do celular: conectar, o controle remoto, as mensagens, os canais, os ajustes e os backups |
| 📥 **[Gravar o firmware](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware)** | os dois caminhos, o driver do cabo, os erros e a volta ao de fábrica |
| 📟 **[No KSUN HF123D](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-KSUN-HF123D)** | as teclas, como gravar e como voltar ao de fábrica dele |
| 📟 **[No BJ-7800](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usar-no-BJ-7800)** | o mesmo, com a tecla BAND (ainda sem teste num deles) |
| 🔌 **[CHIRP](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usando-o-CHIRP)** | o módulo, os bancos no CHIRP e como o driver funciona |
| 🗂️ **[Versões](https://github.com/tempraturbo/BajetonBJ8300/wiki/Vers%C3%B5es)** e **[histórico](docs/historico.md)** | cada versão, o que mudou e por quê, e tudo o que mudou desde a V0.12 |
| 🔬 **[Engenharia reversa](docs/engenharia-reversa.md)** | como o firmware de fábrica foi aberto e modificado |
| 🛠️ **[Desenvolvimento](https://github.com/tempraturbo/BajetonBJ8300/wiki/Desenvolvimento)** | compilar, as ferramentas do cabo, o espaço e a estrutura do repositório |

---

## 💚 Apoie o projeto

Este firmware nasceu de muitas horas de engenharia reversa: o firmware de fábrica aberto byte a
byte, sem nenhuma documentação do fabricante, cada rotina mapeada no desmontado e 49 versões, quase
todas gravadas e testadas num rádio de verdade, até chegar à tela nova e à escuta tripla. Tudo aqui
é e vai continuar **livre e gratuito**, para usar, estudar e modificar.

Se o seu BJ-8300 ficou melhor — os bancos organizaram seus canais, o TRIPLE vigia três frequências,
o scramble passou a falar com o Baofeng do colega, o espectro ficou mais rápido —, considere pagar
um café para o projeto. Qualquer valor ajuda: é tempo para novas funções, equipamento para testar e a próxima versão saindo.

<p align="center">
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="https://img.shields.io/badge/Doar%20com-PayPal-00457C?style=for-the-badge&logo=paypal&logoColor=white" alt="Doar com PayPal"></a>
  <br><br>
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="docs/imagens/doacao-paypal.png" alt="QR code para doar pelo PayPal" width="128"></a>
  <br>
  <sub>Aponte a câmera do celular para o QR code, ou clique no botão.</sub>
</p>

**Obrigado!** Cada doação é um sinal de que vale a pena continuar. 📻

---

## Créditos e licença

- O **manipulador de Morse** (as palhetas, os modos A e B, o CW e o envio pelo Bluetooth) nasceu do
  [PR #6](https://github.com/tempraturbo/BajetonBJ8300/pull/6), do **Hazok652**, sob a mesma licença MIT. Obrigado!
- O driver do CHIRP **deriva** do `chirp/drivers/radtel_rt900.py` (Copyright 2025, 2026 Fred
  Trimble; 2024 Pavel Moravec, OK2MOP; 2023 Jim Unroe), distribuído sob **GPL-2.0-or-later** — a
  mesma licença se aplica a ele.
- O firmware de fábrica (e a parte dele dentro das releases `.anc`), o gravador BinTe, o driver
  CH340 (WCH), o compilador da JieLi (`tools/jl-toolchain-2.5.3`) e o logo `bajeton` são dos respectivos fabricantes e estão aqui só para
  reprodutibilidade e recuperação.
- Os documentos de `docs/referencias/` (os manuais da Beken e da Skyworks, um trecho de firmware do
  fagci e o app de SSTV do armel, este sob **Apache-2.0**) são dos fabricantes e dos autores, cada
  um nos termos dele ([lista](docs/referencias/README.md)).
- O restante (código dos bancos, scripts, ferramentas, o Tempra Link e a documentação) é de **tempraturbo**, sob a
  licença **[MIT](LICENSE)** (até a V4.5T, a 0BSD): use, copie, modifique e distribua para o que quiser, inclusive
  em projetos comerciais, **mantendo o aviso de copyright do [LICENSE](LICENSE)**, que dá o crédito a tempraturbo e
  a este projeto. O que a MIT não cobre está no [NOTICE](NOTICE).

Sem garantia de espécie alguma. Você é responsável pelo que grava no seu rádio.
