# Tempra Link no celular (Android): o manual

<p align="center">
  <a href="celular.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

O **Tempra Link** do celular controla e programa o rádio pelo Bluetooth, sem cabo: a tela do rádio ao vivo no celular, as
teclas e o PTT, os canais, os bancos, os ajustes, o ROGER, o logo de abertura e os backups. É de graça, em português e em
inglês, e serve no **Bajeton BJ-8300** e no **KSUN HF123D** com o firmware TEMPRA.

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Baixar%20na%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Baixar o Tempra Link na Play Store" height="44"></a>
</p>

<p align="center"><a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="../imagens/celular-destaque.png" alt="Tempra Link: controle e programe o BJ-8300 pelo Bluetooth" width="760"></a></p>

| | | |
|:---:|:---:|:---:|
| <a href="#3-controle-remoto"><img src="../imagens/celular-remoto.png" alt="O controle remoto, com a tela do rádio" width="240"></a> | <a href="#5-canais"><img src="../imagens/celular-canais.png" alt="A lista dos canais, com a busca" width="240"></a> | <a href="#6-bancos"><img src="../imagens/celular-bancos.png" alt="Os 16 bancos de canais" width="240"></a> |
| [**Controle remoto**](#3-controle-remoto) | [**Canais**](#5-canais) | [**Bancos**](#6-bancos) |
| <a href="#8-ajustes"><img src="../imagens/celular-ajustes.png" alt="As pastas dos ajustes do rádio" width="240"></a> | <a href="#9-roger-custom-e-sound"><img src="../imagens/celular-roger.png" alt="O ROGER, as melodias e os sons" width="240"></a> | <a href="#4-ler-o-rádio-e-gravar-de-volta"><img src="../imagens/celular-mais.png" alt="A aba Mais: ler, gravar e os backups" width="240"></a> |
| [**Ajustes**](#8-ajustes) | [**ROGER**](#9-roger-custom-e-sound) | [**Ler, gravar e backups**](#4-ler-o-rádio-e-gravar-de-volta) |

## 📑 Índice

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [1. Antes de começar](#1-antes-de-começar)
- [2. Conectar ao rádio](#2-conectar-ao-rádio): [A primeira vez](#21-a-primeira-vez) · [Os rádios usados antes](#22-os-rádios-usados-antes) · [O firmware que o app não conhece](#23-o-firmware-que-o-app-não-conhece) · [A demonstração, sem rádio](#24-a-demonstração-sem-rádio)
- [3. Controle remoto](#3-controle-remoto): [As teclas](#31-as-teclas) · [O PTT](#32-o-ptt) · [A chave Tela do rádio](#33-a-chave-tela-do-rádio) · [Quando a ligação cai](#34-quando-a-ligação-cai)
- [4. Ler o rádio e gravar de volta](#4-ler-o-rádio-e-gravar-de-volta)
- [5. Canais](#5-canais): [A lista e a busca](#51-a-lista-e-a-busca) · [Criar e editar](#52-criar-e-editar) · [Vários de uma vez](#53-vários-de-uma-vez) · [As ferramentas](#54-as-ferramentas)
- [6. Bancos](#6-bancos)
- [7. Rádio AM/FM/SSB](#7-rádio-amfmssb)
- [8. Ajustes](#8-ajustes)
- [9. ROGER CUSTOM e SOUND](#9-roger-custom-e-sound)
- [10. Logo de abertura](#10-logo-de-abertura)
- [11. Backups](#11-backups)
- [12. Aviso de recepção](#12-aviso-de-recepção)
- [13. Anúncios e privacidade](#13-anúncios-e-privacidade)
- [14. Problemas comuns](#14-problemas-comuns)
- [15. O que só o do Windows faz](#15-o-que-só-o-do-windows-faz)
<!-- /indice -->

## 1. Antes de começar

- **O celular:** Android 8.0 ou mais novo, de 64 bits, com Bluetooth. O idioma segue o do Android: português, ou inglês
  nos outros.
- **O rádio** precisa estar com o **firmware TEMPRA**, da **V4.3T** em diante (o melhor é a mais nova, a V4.7T). Com o de
  fábrica o app não acha o rádio. **O celular não grava firmware:** isso se faz uma vez, pelo cabo, com o Tempra Link do
  Windows ou com o BinTalk ([como gravar](gravar.md)).
- **O Bluetooth do rádio:** em **MENU > SYSTEM > BLUETOOTH > ON**. Ele passa a aparecer como **BJ8300-TEMPRA**. **Não o pareie**
  nas configurações do Android: quem conecta é o app.
- **Sem rádio por perto?** A [demonstração](#24-a-demonstração-sem-rádio) abre o app inteiro com um rádio simulado.

## 2. Conectar ao rádio

### 2.1 A primeira vez

1. Ligue o **BLUETOOTH** no rádio e abra o app.
2. Toque em **Procurar o rádio**. O Android pede a permissão de **dispositivos por perto**: aceite. No Android 11 ou mais
   antigo ele pede a de localização, porque ali o sistema só deixa procurar aparelhos Bluetooth com ela; o app não usa a
   sua localização.
3. A procura leva 6 segundos. Toque no rádio em **Achados agora**, e o app abre no controle remoto.
4. Vá à aba **Mais** e toque em [**Ler do rádio**](#4-ler-o-rádio-e-gravar-de-volta), para ver e mudar os canais e os ajustes.

### 2.2 Os rádios usados antes

Depois da primeira vez, o rádio fica em **Usados antes**: ao abrir o app, é só tocar nele para conectar, sem procurar. O app
o guarda depois de uns segundos no controle remoto, ou de uma leitura ou gravação que deu certo. Em cada um:

- **Apelido** dá um nome a ele ("o do carro"), bom para quem tem mais de um: todos se chamam BJ8300-TEMPRA.
- **Esquecer** tira o rádio da lista. Os backups ficam.

Para usar outro rádio, toque em **Mais > Trocar de rádio**. A memória lida é a do rádio de antes e não passa para o outro; para
levar os canais de um rádio a outro, use um [backup](#11-backups).

### 2.3 O firmware que o app não conhece

O app trabalha com as versões do TEMPRA que conhece. Com uma mais nova que ele, avisa e oferece a Play Store, para você
atualizar o app. Com uma mais velha, avisa e oferece a página do release, porque o firmware se grava pelo cabo, no PC.

### 2.4 A demonstração, sem rádio

**Demonstração, sem rádio**, no pé da tela de conectar, abre o app com um BJ-8300 simulado: a tela com o sinal andando, canais,
bancos e ajustes. Ler e gravar funcionam nele, e nada vai a rádio nenhum.

## 3. Controle remoto

<p align="center"><img src="../imagens/celular-remoto.png" alt="O controle remoto no celular" width="300"></p>

É a aba **Rádio**: a frente do rádio no celular, com a **tela dele ao vivo**. A tela do celular não apaga enquanto ela está
aberta.

### 3.1 As teclas

Estão todas: **MENU/OK**, **▲**, **▼**, **EXIT**, os números, **\***, **#**, **PF2** e **PF3**. Elas valem como as do rádio:
um toque é o curto, e **segurar 1 segundo é o longo**. No **KSUN HF123D**, com o **SYSTEM > KEYPAD** em HF123D, aparecem também a
**VFO/MR** e a **A/B**.

### 3.2 O PTT

**Segure para transmitir** e solte para parar. O áudio é o do rádio: fala-se no microfone dele e ouve-se no alto-falante dele.
O PTT solta sozinho quando você sai da aba ou o app deixa a tela, e, se a ligação cair, o próprio rádio o solta em 1 segundo.

> [!WARNING]
> O PTT do celular **transmite de verdade**. Só o use com a antena no rádio e dentro da sua licença.

### 3.3 A chave Tela do rádio

No alto, à direita. Desligada, ela **apaga a tela do rádio** e poupa a bateria dele. No celular a tela continua aparecendo.

### 3.4 Quando a ligação cai

O app avisa e se reconecta sozinho. Se não conseguir, a mensagem fica no visor: toque nele para tentar de novo. O que
aconteceu fica em [**Mais > Registro**](#14-problemas-comuns).

## 4. Ler o rádio e gravar de volta

<p align="center"><img src="../imagens/celular-mais.png" alt="A aba Mais" width="300"></p>

1. **Mais > Ler do rádio.** Vêm os canais, os bancos, os ajustes, os textos e as memórias do rádio. Num rádio com 77 canais
   levou uns 20 segundos. Cada leitura guarda um [backup](#11-backups) sozinha.
2. **Mude o que quiser** nas abas Canais e Ajustes. Nada vai ao rádio enquanto você não gravar, e **Desfazer a última mudança**
   volta uma por vez.
3. **Gravar**, o botão âmbar no alto, que aparece quando há mudanças, ou **Mais > Gravar no rádio**. O app diz quantas mudanças
   vão e pergunta antes. O rádio fica mudo enquanto grava.
4. Se os **bancos** mudaram, desligue e ligue o rádio: é ao ligar que ele os monta.

- **Se o rádio mudou depois da leitura** (alguém mexeu num canal nele, por exemplo), o app não grava nada e pede para ler de
  novo, para não passar por cima.
- **As mudanças não se perdem** se o Android fechar o app: ao conectar de novo, ele pergunta se você quer continuar com elas.

## 5. Canais

<p align="center"><img src="../imagens/celular-canais.png" alt="A aba Canais" width="300"></p>

### 5.1 A lista e a busca

A aba **Canais** mostra os canais lidos, com a busca no alto (por nome, número ou frequência). No começo dela ficam o **Novo
canal**, os [**Bancos**](#6-bancos), o [**rádio AM/FM/SSB**](#7-rádio-amfmssb) e as **Ferramentas**.

### 5.2 Criar e editar

- **Novo canal:** no número vazio que você quiser. Para pôr um num número ocupado, abra o canal que está lá e toque em **Pôr um
  canal novo aqui**: ele e os logo abaixo descem uma posição.
- **Toque num canal** para editar: nome (até 12 letras), recepção e transmissão em MHz (a transmissão vazia faz um canal que
  só recebe), tons CTCSS e DCS, potência, largura, modulação, varredura, canal ocupado, DTMF e bancos.
- Na mesma página: mudar o número, duplicar e apagar, com ou sem os de baixo subirem.

### 5.3 Vários de uma vez

**Segure o dedo num canal** e toque nos outros (ou **Ferramentas > Escolher vários canais**). Com eles escolhidos:

- **Editar os escolhidos:** a potência, os tons, os bancos e o resto, em todos ao mesmo tempo.
- **Copiar**, e depois **Ferramentas > Colar**, a partir do número que você disser.
- **Apagar**, deixando os números vazios ou subindo os canais de baixo.

### 5.4 As ferramentas

- **Mostrar os números vazios:** um toque num deles cria um canal ali.
- **Compactar:** os canais ficam em 1, 2, 3..., sem vazios no meio.
- **CSV do CHIRP:** **Importar**, **Salvar** num arquivo ou **Compartilhar**.

## 6. Bancos

<p align="center"><img src="../imagens/celular-bancos.png" alt="Os bancos no celular" width="300"></p>

Em **Canais > Bancos**: os [16 bancos](radio.md#3-banks) do rádio. Em cada um, o nome, os canais e em quais vigias ele está
ligado (A, B e C). Dá para mudar a ordem deles e para criar os bancos a partir das zonas de fábrica. Os bancos de um canal
também se escolhem na página dele, ou em vários canais de uma vez.

## 7. Rádio AM/FM/SSB

Em **Canais**: as memórias do rádio de AM, FM e SSB, com nome, frequência e, onde se aplica, a largura e o BFO. São as mesmas
da página [Rádio AM/FM/SSB](tempra-link.md#6-rádio-amfmssb) do Tempra Link do Windows.

## 8. Ajustes

<p align="center"><img src="../imagens/celular-ajustes.png" alt="As pastas dos ajustes" width="300"></p>

O **menu inteiro do rádio**, nas mesmas pastas e com os mesmos nomes, com uma busca que procura em todas. O que cada item faz
está em [Funções do rádio](radio.md). Aqui se escreve com o teclado do celular o que no rádio dá trabalho: os textos do APRS e
do Morse, os códigos DTMF, as frequências dos VFOs e o deslocamento de repetidora. O que você mudou fica em âmbar até gravar.

## 9. ROGER CUSTOM e SOUND

<p align="center"><img src="../imagens/celular-roger.png" alt="O ROGER no celular" width="300"></p>

Em **Ajustes > TX**, os sons que o rádio toca ao soltar o PTT. O item **ROGER**, na mesma página, escolhe qual ele usa.

- **CUSTOM 1, 2 e 3:** melodias de até 32 notas e 3 segundos. Comece por um dos **Modelos**, **importe de um MIDI ou som** (com o
  trecho que você disser) ou monte nota por nota, e **ouça no celular** antes de gravar.
- **SOUND 1, 2 e 3:** até 3 segundos de um **MP3 ou WAV** seu. Precisa do firmware **V4.6T** ou mais novo. O som vai ao rádio por
  um botão próprio, na página dele, e não pelo Gravar dos canais.

## 10. Logo de abertura

Em **Mais > Logo de abertura**, a imagem que o rádio mostra ao ligar:

1. **Ler do rádio** e **Salvar como PNG**, para guardar a que está nele.
2. **Escolha uma imagem** do celular (PNG ou JPG). Ajuste o **enquadramento** (inteira, com faixas, ou preenchendo a tela) e **gire**
   se preciso. O que aparece é o que vai ao rádio.
3. **Gravar no rádio.** Precisa do firmware **V4.6T** ou mais novo.

## 11. Backups

Em **Mais > Backups**:

- **Automáticos:** cada leitura guarda um, e ficam os 30 mais novos.
- **Guardar um backup agora:** com o nome que você der. Esses só saem se você apagar.
- **Salvar em um arquivo** (nos Documentos ou no Drive) ou **Compartilhar**, para outro celular ou para o PC.
- **Abrir um backup:** um dos guardados ou um arquivo de fora. O formato, `.tempra`, é o mesmo do Tempra Link do Windows: o que
  se guarda num abre no outro.
- **Restaurar:** com o backup aberto, **Gravar no rádio** põe nele tudo o que for diferente. A calibração do rádio fica como está.

Os backups moram na pasta do app, que o **Android apaga quando você o desinstala**. Guarde os importantes em um arquivo.

## 12. Aviso de recepção

Em **Mais > Aviso de recepção**, o celular avisa quando o rádio recebe, com o controle remoto aberto. Escolha o **lado** (qualquer,
A, B ou C) e se o aviso tem **som**. Vem desligado, e o Android só pede a permissão de notificações quando você o liga.

## 13. Anúncios e privacidade

- **O app é de graça e mostra anúncios:** ao abrir (qualquer toque seu na tela o cancela), depois de ler e depois de gravar.
  Sempre com 3 minutos ou mais entre um e outro, e **nunca no controle remoto**. Nas duas primeiras vezes que você abre o app não
  há nenhum.
- **24 horas sem anúncios:** em **Mais**, assista a um vídeo até o fim. Outro vídeo soma mais 24 horas.
- **Sem internet**, no lugar do anúncio de depois de ler ou de gravar entra um aviso de 5 segundos. O que você fez no rádio já
  está feito quando ele aparece, e o app inteiro funciona sem internet.
- **Não há cadastro nem login.** Os canais e os backups ficam no celular e no rádio. O que os anúncios do Google usam está na
  [política de privacidade](https://tempraturbo.com.br/tempralink/privacidade.html), que se abre também em **Mais**.

## 14. Problemas comuns

- **"Nenhum rádio achado":** confira o **SYSTEM > BLUETOOTH** do rádio em ON, o Bluetooth do celular ligado e o rádio perto. O
  firmware precisa ser o TEMPRA V4.3T ou mais novo: com um de antes, o rádio aparece com outro nome e o app não o mostra.
- **O app não procura:** falta a permissão de dispositivos por perto. Ela se dá nas Configurações do Android, na página do app.
- **O rádio não aparece, ou aparece e não conecta:** ele não pode estar conectado nem pareado com outro celular ou computador.
  Feche o Tempra Link do PC, tire o rádio da lista de pareados do outro aparelho, desligue e ligue o **BLUETOOTH** do rádio e
  tente de novo.
- **O cabo parou de responder depois do Bluetooth:** desligue e ligue o rádio ([por quê](tempra-link.md#13-bluetooth-experimental)).
- **Para pedir ajuda:** **Mais > Registro** guarda o que aconteceu na ligação, e o **Compartilhar** dele manda o texto. Abra uma
  [issue](https://github.com/tempraturbo/BajetonBJ8300/issues) com ele e com a versão do app, que está em **Mais > Sobre**.

## 15. O que só o do Windows faz

- **Gravar o firmware** do rádio, e voltar ao de fábrica.
- Usar o **cabo** de programação.
- O **piano** do ROGER CUSTOM e a edição dos canais como numa planilha.

O manual dele: [Tempra Link do Windows](tempra-link.md). O código do app está em
[tempralink/celular](../../tempralink/LEIAME.md#o-app-do-celular-android), e quem tem o Delphi pode compilá-lo.
