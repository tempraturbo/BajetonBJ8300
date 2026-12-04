# Bajeton BJ-8300 — firmware TEMPRA V4.6T

<p align="center">
  <a href="README.en.md"><img src="docs/imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

Firmware novo para o rádio **Baojie/Bajeton BJ-8300**, feito por engenharia reversa do firmware de fábrica V0.12:
**menu em pastas**, **escuta tripla**, **APRS e Morse**, **16 bancos de canais**, uma **tela nova** em todo o rádio e o
**controle remoto pelo PC**. Junto vem o **Tempra Link**, o programa que grava o firmware e programa o rádio pelo cabo.
O "T" da versão é de **Tempra**.

<p align="center">
  <a href="https://github.com/tempraturbo/BajetonBJ8300/releases/latest"><img src="https://img.shields.io/badge/Baixar%20a%20V4.6T-2ea44f?style=for-the-badge&logo=github&logoColor=white" alt="Baixar a V4.6T"></a>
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
- [📥 Como gravar o firmware](#-como-gravar-o-firmware-passo-a-passo): [pelo Tempra Link](#-pelo-tempra-link-automático) ou [pelo BinTalk](#-pelo-bintalk-o-gravador-de-fábrica)
- [🔌 Como usar o CHIRP](#-como-usar-o-chirp-com-este-firmware)
- [📖 Documentação completa](#-documentação-completa)
- [💚 Apoie o projeto](#-apoie-o-projeto)
- [📜 Créditos e licença](#créditos-e-licença)

> [!NOTE]
> **🎉 Novo na V4.6T:** a pasta **TOOLS**, com o **SSTV** pelo microfone, a **SIGNAL INFO** (força, SNR, desvio do
> transmissor e o TRACK que o corrige), a **WATERFALL**, o espectro, o NOAA, o rádio e a lanterna; o **QUICK ACCESS**,
> até 5 pastas ou telas a um toque; a pasta **SQL**, com o squelch pela **SNR** ou só com **voz**; o **ROGER** com três
> melodias e três **sons de MP3 ou WAV**; o **PTTB e o PTTC** nas laterais; o **RX WAKE**; o logo pelo cabo; e o
> **Tempra Link 1.6**, que grava os sons do ROGER. [Tudo o que mudou](https://github.com/tempraturbo/BajetonBJ8300/wiki/Vers%C3%B5es)

<a id="vindo-da-v45t"></a>

> [!IMPORTANT]
> **Vem da V4.5T ou de antes? Leia isto antes de gravar a V4.6T.** O arquivo da V4.6T é maior, e o Tempra Link 1.5
> (e os de antes) não o aceita nem o oferece. A primeira gravação da V4.6T tem de ser de um destes dois jeitos:
>
> 1. **✅ O recomendado: atualize o Tempra Link para o 1.6 e grave a V4.6T por ele.** Ao abrir, o Tempra Link 1.5
>    mostra no alto **Há um Tempra Link novo: a versão 1.6**: clique em **Atualizar...** e em **Sim**, e ele baixa o
>    1.6, confere, põe no lugar dele e abre de novo (ou baixe o `TempraLink-BJ8300_v1.6.exe` do
>    [release V4.6T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)). Depois, na página Firmware, **Baixar e gravar a V4.6T**.
> 2. **Ou grave a V4.6T pelo BinTalk**, o gravador de fábrica, com o `BJ8300_BANK_v4.6T.anc` do release.
>
> Da V4.6T em diante, o Tempra Link 1.6 grava as versões seguintes normalmente.

---

## 📻 O que o rádio ganha

| | | |
|:---:|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-sstv.png" alt="O SSTV" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-signal-info.png" alt="A SIGNAL INFO" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-waterfall.png" alt="A WATERFALL" width="260"></a> |
| 🆕 [**SSTV** pelo microfone](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) | 🆕 [**SIGNAL INFO:** sinal, SNR e TRACK](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) | 🆕 [**WATERFALL**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-quick-access.png" alt="O QUICK ACCESS" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-tools.png" alt="A pasta TOOLS" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu"><img src="docs/imagens/tela-menu-pf2.png" alt="As laterais" width="260"></a> |
| 🆕 [**QUICK ACCESS:** 5 atalhos a um toque](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) | 🆕 [**TOOLS:** as ferramentas num lugar](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) | 🆕 [**Laterais** com tudo, PTTB e PTTC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-o-que-a-v46t-trouxe-ao-menu) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-cara-nova"><img src="docs/imagens/tela-inicio.png" alt="A tela principal nova" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-menu-novo-tudo-em-pastas"><img src="docs/imagens/tela-menu-pastas.png" alt="O menu em pastas" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-triple-o-bj-8300-escutando-tr%C3%AAs-frequ%C3%AAncias"><img src="docs/imagens/tela-triple-c.png" alt="O TRIPLE" width="260"></a> |
| [**Tela nova**, com a barra S](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-cara-nova) | [**Menu em 19 pastas**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-menu-novo-tudo-em-pastas) | [**TRIPLE:** três frequências](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-triple-o-bj-8300-escutando-tr%C3%AAs-frequ%C3%AAncias) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-messages-do-aprs-na-v32t"><img src="docs/imagens/tela-aprs-rx.png" alt="O APRS" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-messages-do-morse-na-v37t"><img src="docs/imagens/tela-morse-messages.png" alt="O Morse" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#usando-os-bancos-no-r%C3%A1dio"><img src="docs/imagens/tela-banks-canais.png" alt="Os bancos de canais" width="260"></a> |
| [**APRS:** mensagens e posição](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-messages-do-aprs-na-v32t) | [**Morse:** lê e envia](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#-a-tela-messages-do-morse-na-v37t) | [**16 bancos de canais**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#usando-os-bancos-no-r%C3%A1dio) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#espectro"><img src="docs/imagens/tela-espectro.png" alt="O espectro" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#roger-custom"><img src="docs/imagens/tela-roger-custom.png" alt="O ROGER CUSTOM" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#eq"><img src="docs/imagens/tela-eq.png" alt="O EQ" width="260"></a> |
| [**Espectro** mais rápido](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#espectro) | [**ROGER CUSTOM**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#roger-custom) | [**EQ** no RX e no TX](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio#eq) |

**E mais:** o squelch pela SNR ou só com voz (pasta SQL), o ROGER com três melodias e três sons de MP3 ou WAV, o
RX WAKE, o logo gravado pelo cabo, o SYSTEM > MEMORY, a barra S do S1 ao S9+60, as memórias do rádio de AM, FM e SSB com nome, scramble que fala com o Baofeng
UV-17L, busca a um canal por 60 ms com o THRESHOLD, compressor e AGC do microfone, ajuste fino do cristal, brilho da
tela, o lado C completo, o controle remoto pelo cabo e pelo Bluetooth e a velocidade do cabo no menu. **[Todas as funções, explicadas na wiki →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio)**

---

## 💻 Tempra Link: o rádio pelo PC

O programa para Windows que vem com este firmware. Ele **grava o firmware sozinho** (do de fábrica para o TEMPRA, sem
baixar nada à mão) e depois programa o rádio inteiro pelo cabo. Um `.exe` só, sem instalar nada.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#10-controle-remoto"><img src="docs/imagens/tempralink-remoto.png" alt="O controle remoto, com a tela do rádio no PC" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#4-canais"><img src="docs/imagens/tempralink-canais.png" alt="Os canais, como numa planilha" width="430"></a> |
| [**Controle remoto:** a tela, o teclado e o PTT do rádio no PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#10-controle-remoto) | [**Canais:** os 960, como numa planilha](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#4-canais) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#8-roger-custom"><img src="docs/imagens/tempralink-roger.png" alt="O ROGER CUSTOM, composto num piano" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#9-logo-de-abertura"><img src="docs/imagens/tempralink-logo.png" alt="O logo de abertura do rádio" width="430"></a> |
| [**ROGER CUSTOM:** o seu bipe de fim de câmbio, composto num piano](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#8-roger-custom) | [**Logo de abertura:** o que o rádio mostra ao ligar, lido e salvo no PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#9-logo-de-abertura) |

- 🔥 **Grava o firmware:** baixa a versão certa do GitHub, confere e grava pelo cabo; e volta ao de fábrica.
- 📻 **Canais e bancos:** como numa planilha (colar em várias células, digitar, mover e inserir linhas), o CSV do
  CHIRP, os bancos de cada vigia e as **memórias do rádio** de AM, FM e SSB, com nome.
- ⌨️ **Teclado do PC** no controle remoto: as setas, os números, o MENU, o EXIT e o PTT.
- ⚙️ **Ajustes:** o menu do rádio, os VFOs, os textos do APRS e do Morse e o DTMF.
- 🎵 **ROGER CUSTOM e SOUND:** três melodias compostas num piano (ou importadas de MIDI e de som) e três sons de
  MP3 ou WAV, que tocam no fim do câmbio.
- 💾 **Backup** a cada leitura, e **se atualiza sozinho** pelo GitHub.

**[⬇️ Baixar o Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)** ·
**[📖 O manual, com todas as telas](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link)**

---

## 📥 Como gravar o firmware, passo a passo

> [!WARNING]
> **Vem da V4.5T ou de antes?** Atualize primeiro o Tempra Link para o **1.6** e grave a V4.6T por ele, ou grave a
> V4.6T pelo BinTalk: o 1.5 não aceita o arquivo da V4.6T. [Os detalhes](#vindo-da-v45t)

**Do firmware de fábrica para o TEMPRA em uns 3 minutos**, pelo cabo de programação USB do rádio (o de chip CH340, o
mesmo do CPS de fábrica). Dois caminhos:

### 🚀 Pelo Tempra Link: automático

1. Baixe e abra o `TempraLink-BJ8300_v1.6.exe`, do [release V4.6T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest).
2. Com o rádio ligado e o cabo no PC, clique em **Ler do rádio**. Vendo o firmware de fábrica, ele oferece baixar e
   gravar a V4.6T: **Sim**.
3. Quando ele pedir, desligue o rádio e ligue-o segurando **PTT2 + atalho**, até aparecer `UPDATE`, e confirme.
4. Aguarde a gravação terminar, que dura em média uns 3 minutos, e então desligue e ligue o rádio: `SYSTEM > VERSION`
   mostra `Firmware: V4.6T`.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware#-op%C3%A7%C3%A3o-1-pelo-tempra-link-autom%C3%A1tico"><img src="docs/imagens/tempralink-fabrica.png" alt="Com o firmware de fábrica, ele oferece a V4.6T" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#11-gravar-o-firmware"><img src="docs/imagens/tempralink-gravando.png" alt="A gravação em andamento" width="430"></a> |
| [Ele vê o firmware de fábrica e oferece a V4.6T](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware#-op%C3%A7%C3%A3o-1-pelo-tempra-link-autom%C3%A1tico) | [A gravação: a barra vermelha até o fim](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link#11-gravar-o-firmware) |

### 🔧 Pelo BinTalk: o gravador de fábrica

1. Baixe do [release V4.6T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest) o `BJ8300_BANK_v4.6T.anc` e o
   `BinTalk-V1.1.zip`, e abra o `BinTe ANC Bootloader.exe`.
2. Escolha o `.anc`, a COM do cabo e **115200**.
3. Desligue o rádio e ligue-o segurando **PTT2 + atalho**, até aparecer `UPDATE`, e clique em **Update**.
4. Espere o `Finish` e desligue e ligue o rádio.

Canais, ajustes e calibração não são tocados pela gravação, e o modo UPDATE roda antes de qualquer parte modificada:
dá para voltar ao de fábrica quando quiser. **[O passo a passo completo: o driver do cabo, o que fazer se der erro e a
volta ao de fábrica →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware)**

---

## 🔌 Como usar o CHIRP com este firmware

Carregue no CHIRP o módulo `bj8300_v4.6TEMPRA.py` do [release V4.6T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)
(**File → Load Module**, com o modo desenvolvedor ligado) e escolha **Bajeton → BJ8300_v4.6TEMPRA**. Os modelos de
fábrica do CHIRP (Bajeton BJ7800 e Radtel RT-920) não servem para este firmware.
**[O passo a passo →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usando-o-CHIRP)**

---

## 📖 Documentação completa

> [!IMPORTANT]
> **Cada função do rádio e do Tempra Link está explicada em detalhe, com as telas, na
> [📖 wiki do projeto](https://github.com/tempraturbo/BajetonBJ8300/wiki).**

| | |
|---|---|
| 📻 **[Funções do rádio](https://github.com/tempraturbo/BajetonBJ8300/wiki/Fun%C3%A7%C3%B5es-do-r%C3%A1dio)** | o menu em 19 pastas, o TRIPLE, o APRS, o Morse, os bancos, a tela nova e tudo o que mudou da V0.12 |
| 💻 **[Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/wiki/Manual-do-Tempra-Link)** | o manual, página por página, com as telas |
| 📥 **[Gravar o firmware](https://github.com/tempraturbo/BajetonBJ8300/wiki/Gravar-o-firmware)** | os dois caminhos, o driver do cabo, os erros e a volta ao de fábrica |
| 🔌 **[CHIRP](https://github.com/tempraturbo/BajetonBJ8300/wiki/Usando-o-CHIRP)** | o módulo, os bancos no CHIRP e como o driver funciona |
| 🗂️ **[Versões](https://github.com/tempraturbo/BajetonBJ8300/wiki/Vers%C3%B5es)** e **[histórico](docs/historico.md)** | cada versão, o que mudou e por quê |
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
