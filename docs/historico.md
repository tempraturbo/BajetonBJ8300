# Histórico das versões

> 🇬🇧 English: [changelog.md](changelog.md)

Datas de 2026. Cada versão foi gravada e testada no rádio; o que quebrou está registrado com a
causa, porque é isso que evita repetir.

## v213 (V4.8T) — 30/12 — o que o dono achou no rádio (em teste)

O primeiro teste da V4.8T no rádio: o treino do manipulador e o PF3 passaram, e o resto virou esta versão. Os detalhes estão na
[seção 74](engenharia-reversa.md#74-o-que-o-dono-achou-no-rádio-em-3012-v213).

**No rádio**

- **O TX TIMEOUT corta no tempo escrito.** Até aqui, e já no firmware de fábrica, ele cortava no dobro: com 15S, em 30 s. Quem tem um valor
  escolhido passa a ter metade do tempo que tinha. Vale para o PTT, o manipulador e as mensagens mandadas pelo app.
- **Transmitindo com a tela apagada,** qualquer tecla acende a tela e já toca o tom. Antes, só o PF3 fazia as duas coisas; nas teclas da
  frente, o primeiro toque só acendia, como na fábrica.
- **O MONITOR segurado volta** depois de uma transmissão no meio, com a tecla ainda apertada. Na fábrica ele não volta.
- **O PTT fecha o QUICK ACCESS, a SIGNAL INFO e a WATERFALL,** e transmite. Desde a V4.6T, essas telas o ignoravam. Com o manipulador ligado,
  ele só as fecha.
- **Qualquer tecla para o alarme,** como no UV-17L. Antes, só o PTT e a tecla do SOS.
- **Com o manipulador ligado, o PTT apaga a lanterna,** sem transmitir. Antes, só o PF2, o PF3 e o EXIT.
- **O nome no Bluetooth segue o KEYPAD:** BJ8300-TEMPRA, HF123D-TEMPRA ou BJ7800-TEMPRA. Pedido do dono.
- **A MESSAGES pedida pelo app** abre também com o MONITOR ou a lanterna ligados.

**No Tempra Link 1.8 (Windows) e 1.2 (Android)**

- **O aviso de que a tela MESSAGES foi fechada no rádio** virou uma caixa âmbar, com o **Abrir de novo** dentro: passava despercebido.
- **A conexão pelo Bluetooth tenta de novo sozinha,** até três vezes, quando o rádio abre a tela PROGRAM e a resposta não chega. No PC do dono,
  isso aconteceu em duas de três tentativas. A causa não foi provada.
- **A procura mostra todo rádio cujo nome termina em `-TEMPRA`,** e assim um modelo novo não pede um app novo. O 1.7 e o 1.1 só acham o
  BJ8300-TEMPRA.
- **Numa janela pequena, a página rola com as barras à vista** (só no Windows). Desde o 1.5, a janela com menos de 1180×720 rolava sem mostrar
  barra nenhuma, e cortava o menu da esquerda. Agora a lista das páginas, o alto e a barra de baixo ficam sempre no lugar, e só a página rola.

O driver do CHIRP é o mesmo da v210. O manual explica cada ponto.

**Testado só no PC:** a bateria do firmware (20 testes), cada ponto pelas teclas no emulador do processador, 44 casos sorteados contra a v212, o
teste do Tempra Link (a conexão e as mensagens, que os dois apps usam) e a janela do Windows de 100% a 200%, em três tamanhos. **As correções
ainda não rodaram em rádio.**

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.285.024 B, sha256 `ba77bbc92cf73a1a35c984741cd4ddfe93ce07443fc6926a04aa26e69bd862d9`.

`TempraLink-BJ8300.exe` (o 1.8): sha256 `ab567191834aae54e7f587ea7cf94bdc8a343c1edf9204305fb69e5af20a0e89`.

## v212 (V4.8T) — 30/12 — o PTTC de volta no menu do PF3 LONG (em teste)

O dono achou no rádio: o **KEYS > PF3 LONG** não oferecia o **PTTC**. Era defeito da v210: a BAND entrou na lista de funções dele, e a
quantidade de opções do item continuou em 11. O PTTC, o último das 12, ficou fora do alcance das setas. A função nunca deixou de
funcionar: quem já a tinha, ou a escolheu pelo Tempra Link ou pelo CHIRP, seguiu com ela. A V4.7T não tem o defeito.

- **A correção** é a quantidade, no `montar.py`. No firmware muda um byte em cada uma das 6 imagens, e os CRCs.
- **O build passou a conferir isso em todos os itens:** a `3a` do `conferir.py` compara a quantidade de opções com o tamanho da lista, nos
  52 itens que têm lista nossa, e recusa o firmware se alguma for diferente. Com o erro de volta, ela o acusa.

Nenhum ajuste mudou: o Tempra Link 1.8 e o driver do CHIRP são os mesmos da v210.

**Testado só no PC:** a bateria do firmware e o `.anc` no emulador do processador, pelas teclas: as quatro laterais abertas no menu, com
todas as opções ao alcance, e o PTTC escolhido, gravado e, com o PF3 segurado, transmitindo na C até soltar. **A correção ainda não rodou em
rádio.**

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.285.024 B, sha256 `3210ac949bf780372ad98a2732f0f325b17ef6313aef17fbbe7df027db6b600a`.

## v211 (V4.8T) — 30/12 — o tom que ficava no ar e o MONITOR que não fechava (em teste)

Três defeitos nas teclas, achados a partir de uma correção do **Hazok652** no PR 6 (`a26749c`). O segundo é da própria fábrica. Os detalhes
estão na [seção 73](engenharia-reversa.md#73-a-soltura-que-a-fábrica-tem-de-ver-o-tom-na-tx-e-o-monitor-v211).

- **O PF3 durante a transmissão.** Segurado, ele manda o tom de abertura de repetidora (o TONE BURST). Desde a V4.6T, ao soltar, o tom não
  parava, e o rádio seguia no ar mesmo sem o PTT. Agora o tom acaba com a tecla.
- **O 1 do teclado durante a transmissão** fazia o mesmo com o tom do DTMF, já no firmware de fábrica dos três rádios. As outras teclas da
  frente também, se a luz apagasse ou a trava entrasse com elas apertadas, ou se elas soltassem bem na hora do PTT. Agora, com o tom ligado
  e nenhuma tecla apertada, o firmware o desliga.
- **O MONITOR segurado** (de fábrica, no PF3) ficava aberto depois de soltar, também desde a V4.6T. Agora ele fecha, como na fábrica. No
  toque, ele continua ligando e desligando.

Nenhum ajuste mudou: o Tempra Link 1.8 e o driver do CHIRP são os mesmos da v210. O manual passou a explicar o tom do TONE BURST, o MONITOR
segurado e o PF3 com o manipulador no ar.

**Testado só no PC:** a bateria do firmware (62 casos no `teste_laterais.py`), a pilha, a conferência do `.anc`, as telas da prévia (iguais às
da v210) e o `.anc` inteiro num emulador do processador, com toques sorteados, contra a V0.12 e a v210. **Nada rodou em rádio.**

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.285.024 B, sha256 `68a87921d023fbf0b63877e76e02d59715f2d365bb6ff724468b19af18b8eef0`.

## v210 (V4.8T) — 28/12 — o manipulador de Morse, a conversa no Tempra Link e o BJ-7800 (em teste)

Nasceu do [PR #6](https://github.com/tempraturbo/BajetonBJ8300/pull/6), do **Hazok652**: o manipulador de Morse no rádio e no app do Android.
O PR foi feito em cima da V4.7T e quebrava parte dela; aqui ele entrou corrigido, com o que o dono pediu junto. Os detalhes estão na
[seção 72](engenharia-reversa.md#72-o-manipulador-de-morse-o-bj-7800-e-a-conversa-pelo-bluetooth-v210).

**No rádio**

- **O manipulador** (MORSE > TX KEYER, TX QSK, TX MODE, QSK DELAY e TX REVERSE): o PTT faz o ponto e o PF2, o traço, nos modos iâmbicos A e
  B; o treino sai só no alto-falante, e a transmissão, em FM TONE ou em CW.
- **As mensagens enviadas** entram no histórico das telas MESSAGES, em ciano, no Morse e no APRS. O eco de um digipeater não entra de novo.
- **O SEND do Morse e o do APRS seguem o TX SIDE**, que eles ignoravam desde que existem. O ack automático sai no lado que recebeu.
- **O BJ-7800:** o SYSTEM > KEYPAD ganhou a opção dele, com a tecla **BAND**, que também é uma função das laterais nos três rádios. O
  firmware de fábrica dele (V0.17) está em `firmware/original/`.
- **O envio e a leitura das mensagens pelo Bluetooth**, para o Tempra Link.

**O que o PR quebrava, e foi corrigido:** o PTT fora da tela principal abria uma TX curta de voz com o manipulador ligado, até no treino, e o
VOX também; o PF3 ligava a transmissão com a tela apagada ou o teclado travado; o manipulador ignorava o TX SIDE; o PTT e o PF2 não
paravam o alarme nem apagavam a lanterna; o RESET não o desligava inteiro; a etiqueta dele empurrava os ícones; e o KEYPAD tinha perdido o
espaço da terceira opção, com o que o Tempra Link mostrava o teclado do KSUN HF123D num BJ-8300.

**No Tempra Link 1.8 (Windows) e 1.2 (Android)**

- **A página Mensagens:** o Morse e o APRS como numa conversa, pelo Bluetooth, com o envio, o cancelamento e a confirmação de entrega. O botão
  Morse TX do PR saiu: o envio dele virou o Enviar desta página.
- **O manipulador no Android**, com as palhetas do PR na tela, em português e em inglês. O PTT do app se solta se a ligação cair, também do PR.
- **Os três rádios** no alto dos dois apps, no KEYPAD, no controle remoto (o F6 do PC é a BAND) e, no Windows, no **Voltar ao de fábrica**.
- **As teclas do controle remoto do Windows** saíam no tamanho de 100% em telas a 125% ou mais, já na 1.7: corrigido.
- **No Android**, a barra de rolagem fica à vista em toda lista que rola, e a busca não fica mais atrás do teclado.

**O driver do CHIRP** traz os ajustes do manipulador que o rádio guarda, a BAND e o BJ-7800.

**O manual** ganhou, em 30/12, o passo a passo de [receber numa frequência e transmitir em outra](wiki/radio.md#receber-numa-frequência-e-transmitir-em-outra)
só pelo rádio, com a digitação do OFFSET, que conta de 100 em 100 Hz. Foi escrito pela leitura do código e vale também para a V4.7T; no rádio,
falta conferir.

**Testado só no PC:** a bateria do firmware (as teclas, o manipulador, a BAND, a conversa, a pilha e a conferência do `.anc`), a prévia das telas
contra as da V4.7T, os testes do Tempra Link e das janelas de 100% a 200%, e o driver contra o CHIRP. **Nada rodou em rádio nem em celular
ainda.** O sinal do CW ainda não foi medido, e o BJ-7800 nunca recebeu este firmware.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.285.024 B, sha256 `8064ccdad3e85ad1c4c2269c13cd164a9dfc11f2f4063409f0a546edd3d7e802`.
`TempraLink-BJ8300.exe` (o 1.8): sha256 `7f3ce5e7b95087bdea8ab12d19bac9367939e4ce21d9b316ece3accde260ce26`.

## Tempra Link do Android — 23/12 — rolar a lista de rádios não conecta mais neles (depois da 1.1)

- **O toque que vira rolagem.** Na tela de conectar, rolar a lista começando em cima de um rádio conectava nele ao soltar o
  dedo: o FMX clica ao soltar mesmo depois de uma rolagem, porque o cartão anda junto com o dedo. Agora o clique só vale se o dedo
  subiu perto de onde desceu (20 dp). A lista de canais já decidia isso sozinha, e o PTT e as teclas do controle remoto não usam
  esse clique: neles nada muda.
- **A correção do timer do FMX gasta menos.** O timer parado agora só se libera quando o seguinte morre. Antes a liberação passava
  pela fila da thread principal e a acordava umas dez vezes por segundo com o app parado. Dois ajustes da janela só funcionavam por
  causa disso e passaram para um timer: as margens das barras do sistema, no Android 15 em diante, e o sublinhado do campo de busca.

O toque foi testado no PC, na tela de verdade e com o toque imitado: os oito casos certos, e sem a correção rolar a lista conectava.
**No celular nada disto rodou ainda.** Entra na próxima versão da Play Store.

## Tempra Link do Android 1.1 — 23/12 — o rádio lembrado e os anúncios que o dono pediu

A versão 1.0 está na [Play Store](https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink) desde 23/12. Usando-a com o rádio, o dono viu
que o app não lembrava o último rádio, e pediu mais anúncios e um aviso para quando não há internet.

- **O rádio lembrado.** Só o controle remoto guardava o rádio, uns segundos depois de conectar. Quem conectava e ia direto aos
  Canais para ler nunca o tinha guardado. Agora uma leitura ou uma gravação concluída também o guarda.
- **Anúncios:** ao abrir o app (tem 5 s para carregar, e qualquer toque o cancela: quem abre pode querer falar na hora), depois de
  ler e depois de gravar, cada um com o seu bloco no AdMob. O mínimo entre dois cai de 5 para 3 minutos, e passa a valer também
  depois de fechar e abrir o app, porque o horário do último fica guardado. Continua sem nenhum nas duas primeiras aberturas e
  no controle remoto, e o vídeo premiado continua dando 24 horas sem eles.
- **Sem internet** (`TelaSemInternet.pas`): no lugar do anúncio de depois de ler ou de gravar entra uma tela com uma barra de 5 s,
  que só fecha quando a barra enche. Na abertura não aparece nada. Bloquear a internet só do app não tira os anúncios: quem os
  pede é o Google Play Services.
- **O app de teste** tem um pacote próprio, `com.tempraturbo.tempralink.teste`, e fica ao lado do da loja sem apagar os backups dele;
  o `compilar.ps1 -R8` passa o lado Java pelo R8, como na versão da loja.

**Desde a 1.0:** o pacote passou a `com.tempraturbo.tempralink`; a compra única saiu do app antes do lançamento (só o vídeo tira os
anúncios); o `loja.ps1` gera o `.aab` assinado, com os IDs de verdade do AdMob e o certificado fora do repositório; o R8 encolhe
o lado Java; e a `libtelabj.so` tem o RELRO em páginas de 16 KB.

Testado num Redmi K20 Pro (Android 16), só com anúncios de teste do Google: as duas primeiras aberturas sem anúncio, a terceira com
ele, e o toque que o cancela; o de depois de ler e o de depois de gravar (este na demonstração); os 3 minutos, também ao fechar e
abrir o app; a tela sem internet, com a barra e o voltar presos até o fim; e o vídeo, que só deu as 24 horas visto até o fim. A
abertura, a leitura e o vídeo foram vistos também num build com o R8. No rádio, pelo Bluetooth: conectar e ir direto ler (77 canais,
20 s), o rádio lembrado ao abrir de novo e a tela no controle remoto (75 quadros inteiros, nenhum estragado). No PC, os testes do
Tempra Link passaram. **A gravação num rádio de verdade não foi repetida na 1.1**; na 1.0, o dono a fez pelo Bluetooth.
A 1.1 foi aprovada pela Play Store e entrou no ar no mesmo dia.

**A documentação.** O app ganhou uma [página própria na wiki](wiki/celular.md), com as telas, e uma seção no README, as duas com o
botão da Play Store. As telas (`docs/imagens/celular-*.png`) são as capturas da demonstração, sem a barra do Android.

## v209 (V4.7T) — 22/12 — o bipe do QUICK ACCESS igual ao do menu: a V4.7T do release

O dono ouviu no rádio, no QUICK ACCESS da v208, um chiado estourado no lugar do bipe do menu.

- **A causa:** a tela fechava o som quando o estado do decodificador deixava de ser 1, e ele passa quase o som todo no 3, à
  espera da saída esvaziar. O bipe era cortado mal começava.
- **A correção** (`rapido.c`): o som só fecha no estado 2, o do fim, como na fábrica, e o amplificador solta depois dele. Vale
  também para KEYS > QUICK ACCESS e para o aviso do KEYPAD, que são a mesma tela. Os sons de cada tecla não mudam, e com o KEY
  BEEP em OFF nada toca.
- **O teste** (`teste_rapido.py`) imita agora o ciclo do decodificador e a duração de cada bipe, e reprova o código da v208.
- **O UV-17L** não tem o defeito: lá todo bipe de tecla sai da mesma rotina, em qualquer tela.

O mapa dos estados: `docs/engenharia-reversa.md`, seção 67. O dono gravou esta versão e aprovou o bipe, e ela passou
a ser a **V4.7T** do release, no lugar da v208: `firmware/releases/BJ8300_BANK_v4.7T.anc`, sha256
`5495c6beee7efc0a5f8744af7e6ce53e57be00fd27b193eb1c200f76115ad041`. O nome e a versão não
mudam, nem o Tempra Link 1.7 e o módulo do CHIRP. Testado no PC: as conferências, a pilha e 16 suítes (a do SSTV não rodou,
por falta das bibliotecas dela).

## V4.7T — 22/12 — a STYLE, o KSUN HF123D, a WATERFALL mais rápida e o Tempra Link 1.7

A v208 vira a **V4.7T**: o mesmo código (o `VERSION` e o cabo já respondiam `V4.7T` desde a v206). Entra no release tudo o que
veio da v205 à v208: a pasta **STYLE** (os 8 temas, a cor da frequência e a barra S), o **SYSTEM > KEYPAD** para o KSUN
HF123D, a **WATERFALL** mais rápida, as laterais que só acendem a tela no primeiro toque, o bipe do QUICK ACCESS, o vermelho
mais claro e as telas com mais espaço. O firmware: `BJ8300_BANK_v4.7T.anc`, sha256
`e30b1e1657173b02a91129012c30da46fab1d4b6998a54a20c84f780cc83ebe5`; no mesmo dia, o arquivo
do release foi trocado pelo da v209, acima.

- **O KSUN HF123D.** O firmware de fábrica dele entra no repositório, `firmware/original/HF123D_V0.09_260126.anc` (sha256
  `b3f9c9251a6d61df1e158eb94cc05540221a6b78fde6eed55a206806aa774050`), e o Tempra Link passa a perguntar, no **Voltar ao de
  fábrica...**, de qual rádio é: o V0.12 do BJ-8300 ou o V0.09 do KSUN HF123D. Um arquivo do tamanho do dele que não seja o V0.09 é
  recusado. O que se mediu no arquivo: `docs/engenharia-reversa.md`, seção 71.
- **Tempra Link 1.7:** sai no release como `TempraLink-BJ8300_v1.7.exe` (sha256 `8080e99390bba080462b9b3b55a70f6bc19fad5702890c959c7c78ba69a957bf`),
  com a `FAIXA` até a V4.7T, a STYLE, o KEYPAD com a pergunta, a VFO/MR e a A/B no controle remoto e a escolha do de fábrica.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.7TEMPRA.py` (modelo `BJ8300_v4.7TEMPRA`), com o da V4.6T no
  `MODEL_COMPAT`.
- **A documentação:** o README e a wiki passam à V4.7T, com uma página nova só do KSUN HF123D (o que é igual, as teclas, como
  gravar e como voltar) e um resumo dela no README. O manual do rádio ganha a STYLE (15) e o KEYPAD (16-5), e as pastas de
  depois andam um número. As telas do rádio foram refeitas pela prévia, e as fotos do Tempra Link, com o 1.7.
- **O app do Android** ainda não sai: virá pela Play Store.

Testado no PC: as conferências e a pilha do build, 16 suítes (a do SSTV não rodou, por falta das bibliotecas dela) e os testes
do Tempra Link, com a gravação simulada do V0.09. No rádio, o dono confirmou o
bipe do QUICK ACCESS (na v209). **Do resto, da v205 em diante, não há registro de teste no rádio**: a espera de 4 ms da WATERFALL,
a VFO/MR e a A/B num HF123D e a volta ao V0.09 pelo Tempra Link seguem por provar.

## Tempra Link do celular — 22/12 — o app do Android com o que o do Windows faz (em teste)

A pedido do dono, para o lançamento do app:

- **O que ele ganhou:** a busca nos canais, nos ajustes e nos bancos; a escolha de vários canais (editar, copiar, apagar);
  mudar o número, duplicar, inserir, compactar e colar; o CSV do CHIRP; a ordem dos bancos e os bancos pelas zonas; o
  número da memória de AM, FM e SSB; o logo de abertura; os modelos do ROGER e a melodia de um MIDI ou som; os backups com
  nome, por arquivo e pelo Compartilhar; o aviso de firmware novo; e o inglês.
- **Defeitos corrigidos:** o app atualizado por cima de outro ficava com o `menu-bj8300.txt` e a demonstração do antigo (o
  `System.StartUpCopy` da RTL não troca o que já existe; agora se lê direto do pacote); um backup feito à mão tomava o
  lugar do automático; o PTT podia ficar apertado com o app fora da frente; arrastar a lista no fim dela valia como toque;
  um aviso que chegasse com o app fora da frente (uma gravação que termina com a pessoa noutro app) derrubava o app.
- **Mais seguro:** as mudanças não gravadas voltam se o Android fechar o app, só para o mesmo rádio, e trocar de rádio
  esvazia a memória do outro.
- **Android 16:** `targetSdk` 36, com a janela entre as barras do sistema, e a correção do timer do FMX
  (a `tempralink/celular/CorrecoesFMX.pas` troca o serviço de timer dele; com o log do Looper ligado num Redmi,
  nenhum timer já liberado voltou a ser chamado).

**Anúncios e a compra que os tira** (a pedido do dono; o AdMob é o do JapaMala, em `tempralink/celular/play`):

- **Tela cheia** só depois de uma gravação concluída, com 5 minutos ou mais entre dois, e nunca nas duas primeiras
  aberturas. Nenhum no controle remoto, na leitura, na gravação nem ao abrir o app.
- **Vídeo premiado**, na aba Mais: 24 horas sem anúncios. Só vale visto até o fim: sem internet, com erro ou fechado antes,
  não dá o prêmio.
- **Compra única** (`sem_anuncios`, Google Play Billing 8.3.0) tira os anúncios para sempre, e **Restaurar a compra**
  a traz de volta noutro celular. O Billing 9 não serve: usa um método que o `androidx.core` do Delphi 12.2 não tem.
- As bibliotecas do Google não vão no repositório: o `play/prepara.ps1` baixa cada uma e confere o SHA-256.
- No Debug os anúncios são os de teste do Google e a compra é simulada. Os IDs de verdade entram na versão da loja.

Testado na demonstração, na versão de PC do app e num Redmi K20 Pro com Android 16. Pelo Bluetooth, no rádio, a leitura e a
gravação nunca foram provadas; a compra de verdade só se prova com o app na Play Console.

## v208 (V4.7T) — 22/12 — a WATERFALL mais rápida e o vermelho mais claro (em teste)

A pedido do dono, que achou a WATERFALL lenta demais para desenhar. Ela só mudava no fim de cada passada de 80 pontos, e
eram 58 passadas para encher a tela.

- **O espectro anda o tempo todo:** 8 pontos por vez, durante a passada.
- **Cada passada tem 2 px de altura:** a tela enche com 29, e guarda metade do histórico de antes.
- **A espera por ponto** baixou de 6 para 4 ms no relógio de fábrica, que anda de 2 em 2: de 2 a 4 ms de verdade (eram de
  4 a 6).
- **Menos trabalho por ponto:** 4 acessos ao BK4819, e não 6, e só vai à tela o pedaço que mudou.

Na simulação do PC, com o código de verdade e os tempos já medidos no rádio, a passada cai de 0,71 para 0,52 s e a tela
cheia, de 41 para 15 s. **Falta o rádio dizer** se o RSSI assenta na espera menor: um sinal fraco que apareça no SPECTRUM e
suma na WATERFALL é sinal de que não.

**O vermelho** das etiquetas (H, TX, NR, NO TX, CT), da barra da TX e da bateria fraca ficou mais claro (#F87171, era
#EF4444): o contraste no H passou de 4,5 para 6,4. O dono escolheu entre as duas prévias.

O teste novo é o `tests/teste_cascata.py`. Como funciona: `docs/engenharia-reversa.md`, seção 70. O UV-17L recebeu o mesmo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.235.872 B, sha256 `e30b1e1657173b02a91129012c30da46fab1d4b6998a54a20c84f780cc83ebe5`. Testado no PC (o build, as
conferências, a pilha e 16 suítes; a do SSTV não rodou, por falta das bibliotecas dela), não no rádio.

## v207 (V4.7T) — 22/12 — o SYSTEM > KEYPAD, para o KSUN HF123D, e as telas com mais espaço (em teste)

A pedido do dono. O **KSUN HF123D** é um BJ-8300 com o mesmo circuito e duas teclas a mais na frente, a **VFO/MR** e a
**A/B**. O firmware já rodava nele, com as teclas do BJ; agora o **SYSTEM > KEYPAD** diz de qual rádio é o teclado:

- **BJ-8300** (o padrão): tudo como antes.
- **HF123D:** a A/B troca a vigia e, segurada, abre o QUICK ACCESS; a VFO/MR troca entre VFO e canal e, segurada, abre o
  espectro; o EXIT só volta; o 1 segurado é a busca (SCAN); o 0 segurado, o rádio FM; o OK e o \* segurados não fazem nada.
  É como no firmware de fábrica dele, menos a A/B segurada, que lá não faz nada. No menu, tudo igual ao do BJ.
- **Trocar pergunta antes,** no rádio, no Tempra Link e no CHIRP: a opção é só para o rádio com aquele nome. OK troca, EXIT
  cancela.
- **O Tempra Link** (Windows e Android) mostra as duas teclas no controle remoto quando o rádio está em HF123D; no teclado
  do PC, o F4 é a VFO/MR e o F5, a A/B.

**As telas,** numa revisão de legibilidade: as linhas do menu e do QUICK ACCESS ficam 1 px mais separadas, com as mesmas
seis à vista; as telas da TOOLS ganham o ícone dela no QUICK ACCESS, alinhadas com as pastas; o nome da memória do rádio
AM/FM/SSB sai de cima da moldura; e o rodapé do APRS e do Morse, da borda.

Só no BJ: o UV-17L não tem clone com esse teclado. Como funciona: `docs/engenharia-reversa.md`, seção 69.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.235.872 B, sha256 `45d09764605c1d69c738ee4ca29c49b3dcf8c8af9eb0b95e135eb77e363cd814`. Testado no PC (o build e as conferências, a
pilha e os testes); no rádio, não, nem no BJ nem no KSUN HF123D.

## v206 (V4.7T) — 22/12 — a pasta STYLE (em teste)

A pedido do dono, o rádio com a cara de quem o usa. A pasta **STYLE** (a 15, entre a SQL e a SYSTEM):

- **THEME:** GREEN (o de sempre), BLUE, CYAN, PURPLE, PINK, ORANGE, GRAY e NIGHT. Só o verde da tela muda: o fundo, os
  cartões, as molduras, a etiqueta do lado e as barras do espectro. As cores de aviso (o âmbar do menu, o vermelho do TX, o
  ciano dos bancos) ficam. O NIGHT põe tudo em vermelho, para o escuro.
- **FREQ COLOR:** a frequência (ou o nome) em destaque em WHITE, THEME, AMBER ou CYAN.
- **S-METER:** CLASSIC (os segmentos em verde, amarelo e vermelho), THEME (na cor do tema) ou SOLID (a barra cheia). Vale
  também para as barras finas das vigias que não estão em evidência.
- **A STYLE entra no QUICK ACCESS**, e quem já tinha vagas escolhidas não as perde.

O Tempra Link e o driver do CHIRP ganham os três ajustes, e o controle remoto mostra a tela nas cores do rádio.

Como funciona: `docs/engenharia-reversa.md`, seção 68.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.235.872 B, sha256 `38656149289506eef3b6caaf7d0f60e750c3871256cf9cb13578a7d7f4d16bf6`. Testado no PC, com o
`teste_estilo.py` novo (as 65536 cores nos 96 estilos); no rádio, não.

## v205 — 22/12 — as laterais com a tela apagada e o bipe do QUICK ACCESS (em teste)

A pedido do dono:

- **As laterais com a tela apagada:** o primeiro toque só acende a tela, como nas teclas da frente, e o segundo faz a
  função. Vale para todas as funções, no curto e no segurado. O PTTB e o PTTC transmitem de primeira, como o PTT.
- **O QUICK ACCESS bipa** com o KEY BEEP ligado, na lista e em KEYS > QUICK ACCESS, com os mesmos sons do menu.
- **O UV-17L** ganha os dois.

Os detalhes: `docs/engenharia-reversa.md`, seção 67. Testado no PC (o build e as conferências, a pilha e os testes, com o
`teste_rapido.py` novo); no rádio, não.

## Documentação — 04/12 — as funções do rádio e o Tempra Link como manuais, com o índice na lateral da wiki

A pedido do dono, as duas páginas maiores da wiki viram manuais na ordem do que se vê:

- **Funções do rádio:** o teclado e os atalhos, a tela principal, como usar o menu (com o editor de texto) e as 19 pastas,
  na ordem do rádio, cada item com o número dele (`14-2`), o que faz, os valores e o de fábrica quando se sabe. As telas
  que já havia ficam junto do item delas. O que estava organizado por versão (o que mudou da V0.12, o que a V4.6T e a
  V3.0T trouxeram ao menu) passa à página **Versões**.
- **Manual do Tempra Link:** na ordem das páginas do programa (Canais, Bancos, Rádio AM/FM/SSB, Ajustes, Logo de
  abertura, Controle remoto, Firmware, Backup, Registro), cada página com as partes dela; o ROGER CUSTOM e o ROGER SOUND
  entram em Ajustes, onde ficam no programa, e as versões do firmware e o Tempra Link mais novo, em Firmware.
- **O índice:** no alto de cada manual e na lateral da wiki, com as seções abaixo do nome da página e os itens de cada
  pasta abrindo e fechando. O `tools/gera_wiki.py` o tira dos títulos (`--indices` o refaz nas páginas), e a geração da
  wiki para se ele estiver desatualizado.
- **Os atalhos do teclado,** tirados do firmware de fábrica: a tabela dos toques longos (`0x01E6037B`) com a dos eventos
  das laterais (`0x01E5FDC5`) mostra o `1` segurado no espectro (36) e o `*` segurado na busca (28), e os números de 2
  a 9 segurados no menu rápido (51, pelo vetor `0x01E5E7A0`: SCAN RESUME, SAVE, STEP, TX POWER, NORMAL LEVEL, MULTI
  WATCH, TX CTCSS, TX SHIFT, OFFSET). Qual número abre qual item, o `*` curto fora da busca e a função SEARCH das
  laterais ficam para o dono conferir no rádio.
- **Os links:** o README, a página de gravação e o índice da wiki apontam para as seções novas, e as âncoras antigas
  continuam valendo no lugar novo de cada assunto (`<a id>`), para os links de fora.

Conferido no PC: os links e as âncoras de todas as páginas, e a wiki gerada.

## V4.6T — 04/12 — a TOOLS, o SSTV, o QUICK ACCESS, a pasta SQL, o ROGER com sons e o Tempra Link 1.6

A v204, que o dono testou e aprovou, vira a **V4.6T**: o mesmo código (o `VERSION` e o cabo já respondiam `V4.6T` desde
a v187). Entra no release tudo o que veio da v187 à v204: a pasta **TOOLS** (o SSTV pelo microfone, a SIGNAL INFO com o
TRACK e o SET SQL, a WATERFALL, o SPECTRUM, o NOAA, o RADIO e a FLASHLIGHT), o **QUICK ACCESS**, a pasta **SQL** (o
squelch pela SNR ou pela voz, o HANG TIME), os tempos da busca, o **ROGER** com três melodias e três sons de MP3 ou WAV,
as laterais com todas as funções e o **PTTB e o PTTC**, o **MULTI WATCH**, o TX SIDE com a escuta desligada, o
**RX WAKE**, o logo pelo cabo e o **SYSTEM > MEMORY**. O firmware: `firmware/releases/BJ8300_BANK_v4.6T.anc`, sha256
`09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`.

- **Tempra Link 1.6:** sai no release como `TempraLink-BJ8300_v1.6.exe` (sha256 `b388548ee0c0821c7cb8cef425d78d14c38b8bcc88cfe1a77c57a084b00b580f`), com a `FAIXA` da V3.8T à
  V4.6T. O `.anc` da V4.6T é maior (traz o arquivo TEMPRA), e o Tempra Link 1.5 não o aceita: quem vem da V4.5T grava a
  V4.6T pela primeira vez com o 1.6 (o recomendado; o 1.5 o acha no GitHub e se atualiza) ou pelo BinTalk. O README, a
  gravação e as notas do release dizem isso em destaque. A atualização do 1.5 para o 1.6 foi testada no
  PC contra o release já publicado: o 1.5 mostra no alto a faixa do Tempra Link novo, e o **Atualizar...** com
  o **Sim** baixa o 1.6, confere, põe no lugar dele e abre de novo como 1.6 (o `.exe` que fica é o do release).
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.6TEMPRA.py` (modelo `BJ8300_v4.6TEMPRA`), com o da V4.5T no
  `MODEL_COMPAT`.
- **A documentação:** o README e a wiki passam à V4.6T e ao Tempra Link 1.6. O README ganha duas linhas de telas (o
  SSTV, a SIGNAL INFO, a WATERFALL, o QUICK ACCESS, a TOOLS e as laterais), e a página das funções do rádio, a tabela
  das 19 pastas, as linhas novas do que mudou e quatro telas novas (`tela-signal-info.png`, `tela-waterfall.png`,
  `tela-sstv.png` e `tela-memory.png`, das cenas 64, 65, 63b e 48b da prévia). As fotos do manual do Tempra Link foram
  refeitas com a V4.6T e o Tempra Link 1.6, em português e em inglês.
- **A licença:** a parte própria passa da 0BSD à **MIT**. Continua livre para usar, copiar, modificar e distribuir,
  e quem redistribuir mantém o aviso de copyright, que dá o crédito ao projeto. O `LICENSE` fica só com o texto da MIT (assim o GitHub a
  reconhece), e o que ela não cobre, as partes de terceiros, vai para o `NOTICE`. O repositório ganha o
  `.github/FUNDING.yml`, com o PayPal do projeto no botão Sponsor.

Testado no PC: o build ("tudo certo"), os testes do firmware, os do driver do CHIRP e os do Tempra Link, com o de
layout nas cinco escalas. No rádio, o dono testou a v204. Publicada no
[release V4.6T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.6T), com o Tempra Link, o
módulo do CHIRP, o gravador e o driver do cabo.

## v204 — 04/12 — o RX WAKE (a V4.6T, em teste)

O dono pediu um item novo na pasta WATCH, o **RX WAKE**:

- **ON** (de fábrica, como era): o RX acende a tela apagada.
- **OFF**: com a tela apagada, o RX não a acende (o LED verde mostra que está recebendo); só uma tecla, o PTT
  incluído, a acende.
- **Nos dois:** com a tela acesa, ela fica acesa durante o RX e depois apaga no BACKLIGHT TIME. O tempo da luz não
  muda.
- **O CHIRP, os dois Tempra Link e o UV-17L** ganham o item.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`. Testado no PC (o build, as conferências,
a pilha, e os testes do firmware, dos dois Tempra Link e dos dois drivers do CHIRP); no rádio, o dono testou e
aprovou.
[Seção 66](engenharia-reversa.md#66-o-rx-wake-v204).

## v203 — 04/12 — o menu sem o traço, a ida à C direta e o NO TX à vista (a V4.6T, em teste)

O dono testou a v202 e achou três coisas:

- **O menu pelo OK** ainda mostrava a tela preta com o traço antes de aparecer (o QUICK ACCESS, não). Era a segunda
  limpeza da entrada, que a v200 não tirou: agora nenhuma das entradas de menu limpa a tela antes do desenho dele.
- **A TX na C com o A em evidência** (o TX SIDE em C ou o PTTC) mostrava o B no caminho, do A ao B e do B à C. Agora a
  tela vai do A direto à C.
- **Num canal sem TX** (como o da aviação), o rádio ia ao lado da TX, tocava o aviso e voltava na hora. Agora o lado
  fica à vista com o aviso até soltar o PTT (ou o PTTB e o PTTC), e só então volta.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `25dc8ec1b303d037fcde815845f1a4a79111bdc2a520111e1d47a96eca6192a2`. Testado no PC (o build, as conferências,
a pilha, e os testes do firmware, com 40 casos no `teste_laterais.py`, do Tempra Link e do CHIRP); no rádio, o
dono testou e aprovou.
[Seção 65](engenharia-reversa.md#65-a-entrada-no-menu-sem-o-traço-a-ida-à-terceira-direta-e-o-no-tx-à-vista-v203).

## v202 — 04/12 — a vigia que não existe no PTT do rádio, e o MULTI WATCH (a V4.6T, em teste)

O dono testou a v201 e pediu:

- **A vigia que não existe cai no PTT do rádio**, e não mais no A: o PTTB e o PTTC sem a vigia deles (a C no DUAL, e o
  B e a C no SINGLE) transmitem como o PTT do rádio, que segue o TX SIDE; e o TX SIDE numa vigia que não existe
  transmite na vigia em evidência, como em OFF.
- **O TRIPLE WATCH vira MULTI WATCH**, porque o item liga a escuta no DUAL e no TRIPLE. O nome muda também no CHIRP,
  nos dois Tempra Link e na wiki.
- **O UV-17L** ganha os dois.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `c8e65caf8233194d9298958c90dceafdebe76ef9576206c305612e2bed4f44f9`. Testado no PC (o build, as conferências,
a pilha, e os testes do firmware, do Tempra Link e do CHIRP); no rádio, não.
[Seção 64](engenharia-reversa.md#64-o-fallback-no-ptt-do-rádio-e-o-multi-watch-v202).

## v201 — 04/12 — o PTT do rádio no TX SIDE, com o PTTB e o PTTC nas laterais (a V4.6T, em teste)

O dono testou a v200: com o PTTB ou o PTTC em alguma lateral, o PTT do rádio transmitia sempre no A. A regra que ele
pediu:

- **O PTT do rádio segue o TX SIDE**, tenha ou não o PTTB e o PTTC nas laterais: em OFF, transmite na vigia em
  evidência; em A, B ou C, direto nela, qualquer que seja a vigia em evidência.
- **A vigia que não existe vai ao A**, no TX SIDE e no PTTB e no PTTC: no SINGLE só há o A, e no DUAL não há a C. Antes,
  o TX SIDE em C no DUAL transmitia na vigia em evidência.
- **Com o TRIPLE WATCH em OFF** o TX SIDE de fábrica não valia, e o PTTB e o PTTC transmitiam na vigia em evidência:
  agora valem com ele desligado também.
- **O UV-17L** ganha a mesma regra.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `e132f9030c8ff71ef02fe7ccb670ecafe7023c53daac2bbc2a06cdcdaee3425f`. Testado no PC (o build, as conferências,
com o remendo novo, a pilha, e os testes do firmware, com 38 casos no `teste_laterais.py`); no rádio, não.
[Seção 63](engenharia-reversa.md#63-o-ptt-do-rádio-no-tx-side-v201).

## v200 — 04/12 — as laterais com todas as funções, o PTTB e o PTTC, e o QUICK ACCESS no tempo do menu (a V4.6T, em teste)

O dono testou a v199 e pediu:

- **As quatro laterais com todas as funções:** o PF2, o PF2 LONG, o PF3 e o PF3 LONG têm as mesmas 10 (RADIO, TX POWER,
  SCAN, SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT e QUICK ACCESS). Antes, o MONITOR e a FLASHLIGHT eram só do PF3
  LONG, e as de fábrica só dos outros três.
- **O PTTB no PF2 LONG e o PTTC no PF3 LONG:** segurada a tecla, do tempo do toque longo até soltar, o rádio transmite
  na vigia B ou na C, como com o PTT. O toque rápido faz a função do curto (o PF2 em SPECTRUM abre o espectro e não
  transmite). Sem a vigia (a C no DUAL), o A; no SINGLE, o canal da tela. Com algum deles configurado, o PTT do rádio
  transmite no A, como o PTTB de fábrica fazia. O PTTB de fábrica (que ficava no PF2 curto) passa para o PF2 LONG
  sozinho, na partida.
- **O QUICK ACCESS no tempo do menu:** a lista, aberta pelo `0`, por uma lateral ou na KEYS, fecha no MENU EXIT TIME, e
  a tela apaga o BACKLIGHT TIME depois, como nos menus. A v199 lia o tempo da luz no endereço errado e não apagava.
- **A TOOLS sem os passos no meio:** a FLASHLIGHT, o NOAA, o RADIO e o SPECTRUM, pelo menu, vão direto à função, sem
  passar pelos grupos e pela tela dos vigias; pelo QUICK ACCESS, nem abrem o menu.
- **A entrada no menu sem a piscada:** a tela preta com um traço branco que aparecia antes do menu saiu.
- **A lanterna** apaga também pelo PF2.
- **O UV-17L** ganha o PTTB no PF2 LONG e o PTTC no PF3 LONG e o QUICK ACCESS no MENU EXIT TIME; as laterais dele já
  tinham todas as funções em todas. O CHIRP e os dois Tempra Link mostram as listas novas.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `c54238c11bbc95c787afc29c095ba03fdd4ed6d19b04611daf6dd88ec867a3ea`. Testado no PC (o build, as conferências,
a pilha, os testes do firmware, com o `teste_laterais.py` novo, do Tempra Link e do CHIRP); no rádio, não.
[Seção 62](engenharia-reversa.md#62-as-laterais-com-todas-as-funções-o-pttb-e-o-pttc-e-o-quick-access-no-tempo-do-menu-v200).

## v199 — 04/12 — os quatro defeitos do QUICK ACCESS, e o RADIO, o NOAA e a FLASHLIGHT na TOOLS (a V4.6T, em teste)

O teste da v198 no rádio achou quatro defeitos, e o dono pediu na TOOLS o que só as laterais faziam:

- **A seta segurada** no QUICK ACCESS (na lista, nas vagas e na escolha) não repetia: agora repete como nos menus, a
  partir de 0,8 s, a cada 0,15 s.
- **A tela preta com um risco branco** que aparecia antes da lista (até soltar, no PF3 LONG; um piscar, no PF3) era a
  caixa da tensão do `0` segurado de fábrica, que a ação 33 ainda limpava: a limpeza saiu, e a lista se desenha antes de
  esperar a tecla soltar.
- **A lista volta com o cursor no último destino**, e não mais no primeiro: pelo EXIT da pasta e ao abrir de novo.
- **A luz não apagava** com a lista aberta, e apagava no EXIT, com o tempo já vencido: quem apaga é o laço do sinal,
  parado enquanto a lista roda. Agora a lista apaga a luz no tempo do BACKLIGHT TIME, a primeira tecla com ela apagada
  só a acende, e cada tecla recarrega o tempo.
- **TOOLS > FLASHLIGHT, NOAA e RADIO:** o OK fecha o menu e faz o que a lateral faria (a lanterna de tela, que o EXIT ou
  o PF3 apagam; o NOAA; o rádio AM/FM/SSB). Entram também no QUICK ACCESS, depois das 19 pastas; as vagas que tinham uma
  tela da TOOLS na v198 precisam ser escolhidas de novo (os números mudaram).
- **Achado na leitura do código, sem teste no rádio:** o SPECTRUM aberto pelo QUICK ACCESS voltava à lista no EXIT
  que fecha o menu, em vez de abrir; e o SPECTRUM pelo menu deixava o BEEP PROMPT gravado desligado até a gravação
  seguinte dos ajustes (o fechar do menu gravava com o bipe calado). Os dois estão consertados.
- **O UV-17L** ganha o cursor no último destino, a FLASHLIGHT (a lanterna dele, que o OK acende ou apaga) e o FM RADIO
  na TOOLS. O CHIRP e os dois Tempra Link mostram as opções novas das vagas.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `9504a21db43da50daf38bd110161739a001ed160058a402f64bf71b098ceec75`. Testado no PC (o build, as conferências,
a pilha, os testes do firmware, do Tempra Link e do CHIRP, e a prévia); no rádio, não.
[Seção 61](engenharia-reversa.md#61-os-defeitos-do-quick-access-e-o-radio-o-noaa-e-a-flashlight-na-tools-v199).

## v198 — 04/12 — o QUICK ACCESS, o SSTV na TOOLS e os ícones das pastas (a V4.6T, em teste)

- **KEYS > QUICK ACCESS:** até 5 pastas do menu ou telas da TOOLS, na ordem escolhida. O `0` segurado (era a tensão) e
  as laterais programadas como QUICK ACCESS abrem a lista, e o EXIT de uma pasta aberta por ela volta à lista.
- **O SSTV** é um item da TOOLS, e a pasta SSTV sai: as pastas ficam as 19 do UV-17L.
- **Cada pasta tem um ícone**, no título e nas listas do QUICK ACCESS.
- **O UV-17L**, o CHIRP e os dois Tempra Link ganham o mesmo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.211.296 B, sha256 `5034ae7a484d1399154eeb29414a0222407143f0ccab4ecadd3fd8034ec16774`. Testado no PC (o build, as conferências, a pilha, os testes do
firmware, do Tempra Link e do CHIRP, e a prévia); no rádio, não.
[Seção 60](engenharia-reversa.md#60-o-quick-access-o-sstv-na-tools-e-os-ícones-das-pastas-v198).

## v197 — 03/12 — os níveis do SQL pelo número da SIGNAL INFO, e o SET SQL (a V4.6T, em teste)

- **O SNR LEVEL e o VOICE LEVEL** têm 10 posições, com o número que a SIGNAL INFO mostra: 25% a 70% de SNR, e 25 a
  70 dB de AUDIO para o VOICE. O que já estava gravado vale a posição de mesmo número.
- **O `#` da SIGNAL INFO (SET SQL)** põe o THRESHOLD, o SNR LEVEL e o VOICE LEVEL um degrau abaixo do sinal da tela
  (com o HOLD, o que ficou congelado), e por 2 s mostra o que gravou.
- **O S da SIGNAL INFO** é o da tela principal: o mesmo chiado dava S2 lá e S7 aqui. O AUDIO leva o DB.
- **O UV-17L**, o CHIRP e os dois Tempra Link ganham o mesmo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `887e045883b3936a122f6b20ebd5a8511ed8158cf597a5be21f612107192790e`. Testado no PC (o build, o desmontado
da tela, os testes do firmware, do Tempra Link e do CHIRP, e a prévia); no rádio, não.
[Seção 59](engenharia-reversa.md#59-os-níveis-do-sql-pelo-número-da-signal-info-o-set-sql-e-o-s-da-tela-principal-v197).

## v196 — 03/12 — o OFFSET que somava sem o TRACK (a V4.6T, em teste)

- **O OFFSET do SIGNAL INFO:** o dono deixou a tela numa repetidora, sem o TRACK, e o OFFSET subiu sem parar (+8954 Hz
  na foto); com o TRACK ligado, ele baixou e assentou. O AFC do chip só volta a zero quando o receptor sintoniza de
  novo, e só o TRACK sintonizava. Agora a tela sintoniza na entrada, a cada 5 s sem sinal (com o squelch fechado, sem
  estalo) e na hora em que o AFC passa de 12,5 kHz, além do que ele alcança.
- **O UV-17L** ganha o mesmo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `9794245880e33b079030fb2319ad1d26f6c42f387789850cf6d69aec914f0a98`. Testado no PC (o build, os testes do
firmware e o desmontado da tela); no rádio, não.
[Seção 54](engenharia-reversa.md#54-os-medidores-a-pasta-sql-e-os-tempos-da-busca-v190).

## Tempra Link — 03/12 — o que o do UV-17L tinha

- **O Desfazer** volta também as notas do ROGER CUSTOM na tela, como no Tempra Link do UV (antes a aba não as
  recarregava).
- **O logo gravado pela metade:** quando a gravação do logo falha depois de começar, o registro avisa que ele pode ter
  ficado pela metade e que o rádio funciona normal.
- O Tempra Link do UV ganhou tudo o que só o do BJ tinha (as faixas, o estado no controle remoto, a página do rádio).
- Entra no Tempra Link 1.6, ainda sem release. O exe tem sha256 `bf2f988bbd61bd01660f1051e5ff08415443682a417144ffc7ef1714acd3c873`.

Testado no PC: os testes, a conferência pelo driver e o layout nas cinco escalas.

## Tempra Link — 03/12 — as faixas de versão nova em âmbar

- **As faixas do Tempra Link novo e do firmware novo** passam ao âmbar da faixa da velocidade do cabo, a pedido do
  dono: no verde-escuro dos canais elas passavam despercebidas.
- **A página Firmware**, na lista da esquerda, fica em âmbar e negrito enquanto houver versão nova do Tempra Link ou
  do firmware, e dentro dela a linha da versão nova também.
- **O Tempra Link do UV-17L** ganha as mesmas faixas, que ele não tinha (só perguntava numa janela ao abrir).
- Entra no Tempra Link 1.6, ainda sem release. O exe tem sha256
  `863d414b6b3f85c5124e90449d7e1d6ce184e6a8056b4a3d49a8eaf3e4c2398e`.

Testado no PC: os testes e o layout nas cinco escalas, e as faixas numa cópia ligada a um GitHub de mentira.

## v195 — 03/12 — a WATERFALL nova, o TRACK na borda do canal e a barra do espectro (a V4.6T, em teste)

- **A WATERFALL nova**, a pedido do dono:
  - em cima, o centro grande, com o começo e o fim da janela dos lados; no título, o passo, o FM ou AM e o HOLD;
  - as teclas do espectro: o OK troca o passo, pelos 6 dele (6,25, 8,33, 10, 12,5, 20 e 25 kHz), o `*` troca FM e AM, e
    os números digitam o centro (6 dígitos, em kHz); o EXIT apaga o dígito ou sai;
  - o `#` congela, e o rodapé não mostra mais o EXIT;
  - o passo e o FM/AM ficam guardados para a próxima vez.
- **O TRACK na borda do canal:** com o transmissor 12,5 kHz abaixo, o AFC do chip não o enxerga (a foto do dono: OFFSET
  −10 Hz, SNR 75%, DN em âmbar), e o TRACK ficava parado. Agora, com sinal, o AFC quase parado e um vizinho ocupado bem
  acima do outro, ele dá um passo de 5 kHz para aquele lado, e a 7,5 kHz o AFC já lê.
- **O estalo do TRACK:** ele sintonizava a cada 2 s mesmo sem mudar nada, e cada sintonia estalava e fazia o TONE
  piscar. Agora só sintoniza quando a correção muda, e deixa menos de 150 Hz para o AFC do chip.
- **A barra do espectro pela metade:** com uma portadora forte, a primeira leitura sai bem abaixo da do ponto parado (nas
  fotos do dono, −58 dBm varrendo e −19 parado). A medida lê de novo, a cada 2 ms, enquanto o valor sobe (até ~40 ms); no
  chiado, uma leitura só. A WATERFALL mede igual.
- **O SIGNAL INFO** também perde o EXIT do rodapé.
- **O UV-17L** ganha o mesmo.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `1784c52cdd3c97afa736d0d11f7f846dd4e6e8e629381fde0671ac576f2f1991`. Testado no PC (o build, os testes do
firmware e do driver do CHIRP, o Tempra Link e a prévia das telas novas); no rádio, não.
[Seção 58](engenharia-reversa.md#58-a-waterfall-nova-o-track-na-borda-e-a-medida-do-espectro-v195).

## v194 — 02/12 — TOOLS > SPECTRUM (a V4.6T, em teste)

- **TOOLS > SPECTRUM:** o OK fecha o menu e abre o espectro, como a tecla lateral programada como SPECTRUM. Antes ele só
  abria por essa tecla. O item põe na fila o mesmo evento que a tecla põe, depois de o menu fechar.
- O resto é a v193.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `8dd1f26d795c5253cce0dedb5908499819129d553bd80fe824ce55bb96e89e69`. Testado no PC; no rádio, não.
[Seção 57](engenharia-reversa.md#57-tools--spectrum-v194).

## v193 — 02/12 — o VOICE LEVEL recalibrado de novo (a V4.6T, em teste)

- **O VOICE LEVEL 8 da v191 passa a ser o 4**, a pedido do dono, com a escala mantida para cima e para baixo: o nível n
  é o n + 4 de antes (o 1 tem o piso 34 e 3 pontos; o 9, o piso 50 e 7 pontos).
- O resto é a v192.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `91fc47523493dbc352784d6dc236edb234ea6949efafe45e27d94950b3481cdb`. Testado no PC; no rádio, não.
[Seção 56](engenharia-reversa.md#v193-o-voice-level-de-novo).

## v192 — 02/12 — o ROGER com três melodias e três sons, e o bip-bip da parada da busca (a V4.6T, em teste)

- **O ROGER ganha seis opções:** CUSTOM 1 a 3, as melodias do teclado do Tempra Link, uma por slot (a 1 é o CUSTOM de
  antes), e SOUND 1 a 3, até 3 s de um MP3 ou WAV.
  - O Tempra Link abre o arquivo, converte para 8 kHz e 8 bits e grava no slot.
  - O rádio toca o som no fim da TX pelo caminho do APRS, trocando as amostras do microfone pelas do som.
  - O PTT apertado de novo corta o som.
  - O decodificador de MP3 de fábrica não existe mais (virou espaço de código), e não faz falta.
- **O STOP BEEP da busca** passa do bipe de tecla para o B4 de fábrica: 1400 Hz, pausa, 1400 Hz, pelo mesmo caminho, que
  não estala.
- **O Tempra Link 1.6, ainda sem release:** na pasta TX, as abas CUSTOM 1 a 3 (o editor de notas) e SOUND 1 a 3 (abrir,
  ouvir, gravar e apagar).
  - Os sons não entram no backup nem na leitura, que só traz o começo de cada slot.
  - O app do celular tem o mesmo, com o MP3 ou WAV aberto pelo Android.
  - O exe tem sha256 `cb483cb067fa9b3cfd15c54192e861262531c00f88368b45fed1895d54b25f65`.
- **O CHIRP** mostra as 11 opções do ROGER; as notas e os sons só o Tempra Link grava.
- **A compatibilidade:** o backup de antes abre nos apps novos com as melodias 2 e 3 vazias, e um firmware de antes
  recusa as melodias 2 e 3 e os sons com o aviso pedindo a v192.
- **O SYSTEM > MEMORY** passa a mostrar 228 KB livres no chip de dados, e não 308 (as melodias e os sons ocupam 80 KB).
- **O UV-17L** ganha as três melodias (sem os sons: o microfone dele vai direto ao BK4819).

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `290eee25264accbae36a6b0b7856428924abd1f0054e5bf5b6a1b3c64df2319f`.

Testado no PC:
- o build, com a pilha de fábrica;
- o teste novo do som (`tests/teste_som.py`, 11 casos) e o das melodias;
- os testes do firmware e do driver do CHIRP;
- os dois Tempra Link, com o layout nas cinco escalas;
- os APKs, compilados e não instalados.

No rádio, a v192 ainda não foi testada.
[Seção 56](engenharia-reversa.md#56-o-roger-com-três-melodias-e-três-sons-e-o-bipe-da-parada-da-busca-v192).

## v191 — 02/12 — os ajustes pelo menu, o squelch recalibrado, o TRACK pela SNR e as pastas do Tempra Link (a V4.6T, em teste)

O primeiro teste da v190 no rádio do dono achou três coisas.

- **Os itens novos da SQL e da SCAN não gravavam pelo menu:** o setor deles (`0xDC000`) tinha a sobra de um diagnóstico
  (muito provavelmente a captura da v147d), e a trava que protege o logo recusava gravar num setor que não estivesse
  apagado. Agora esse setor sujo se apaga, só com o chip de dados de 1 MB ou mais. Os outros seguem com a trava.
- **O squelch recalibrado pelo teste:** o SNR LEVEL 4 da v190 vira o 6, e o VOICE LEVEL 1 ou 2 da v190 vira o 8. O
  VOICE agora só conta a janela nova do medidor de tom, que muda a cada ~20 ms; antes as leituras repetidas comiam os
  pontos da fala.
- **O TRACK pela SNR:** ele reconhece o sinal também pela SNR em 50% ou mais, e não só pelo squelch aberto. Assim pega
  uma portadora na borda do canal. Sem sinal por 5 s, ele volta à frequência do canal.
- **O Tempra Link 1.6, ainda sem release, mostra e limpa as pastas que enche sozinho.**
  - Na página Backup: quantos backups automáticos há, **Abrir a pasta** e **Limpar...**. Ficam os 30 mais novos.
  - Na página Firmware: quantos firmwares foram baixados, com os mesmos dois botões. Ficam os 5 baixados por último.
  - O app do celular também fica com os 30 backups mais novos.
  - O exe tem sha256 `597e6656df988a7a2192c97cde9ecddb4e5d9140e9b7bdc370bde200526db4f9`.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256
`6e7cec3f8c3d5c1f2cf07600269520f139b5a06ef1bc5b421b155f710e33396e`.

Testado no PC: o build, os testes do firmware e do driver do CHIRP, os dois Tempra Link, com o teste novo das pastas e
o layout nas cinco escalas, e o APK do Android (compilado, não instalado). No rádio, a v191 ainda não foi testada.
[Seção 55](engenharia-reversa.md#55-o-setor-sujo-dos-ajustes-o-squelch-recalibrado-e-o-track-pela-snr-v191).

## v190 — 02/12 — o SSTV pelo microfone, os medidores, a pasta SQL e os tempos da busca (a V4.6T, em teste)

O dono pediu tudo numa versão só, para gravar uma vez e testar junto. A v190 junta a v188 e a v189, que não saíram
sozinhas, e o que veio dos medidores do BK4819.

- **O SSTV (v188 e v189):** o SSTV > RECEIVE decodifica pelo microfone o som de fora, um celular ou outro rádio
  tocando perto. São 13 modos: Martin, Scottie, Robot 36 e PD. A imagem vai reduzida à tela pelo maior lado.
  - A tela não mostra o canal (o rádio não ouve o que recebe) e tem o rodapé das telas MESSAGES.
  - O `#` abre uma ajuda que explica o limite da placa.
  - O alto-falante fica mudo enquanto ela está aberta.
  - Na v188, a imagem de um celular saiu no rádio. O teste do PC (`tests/teste_sstv.py`, contra o pysstv) passa nos 65
    casos.
- **TOOLS > SIGNAL INFO:** o RSSI em dBm e em S, a SNR, o desvio do transmissor pelo AFC, o tom do áudio em Hz, o nível do
  áudio, os canais vizinhos, o ruído e os glitches.
  - O OK congela.
  - O `*` liga o TRACK, que vai ressintonizando o RX até o desvio sumir: um transmissor fora de frequência, ou o Doppler
    de um satélite, até ±15 kHz, sem mudar o canal nem o TX.
- **TOOLS > WATERFALL:** a cascata de 80 pontos, com o passo de 6,25 a 100 kHz na seta para cima e as 64 últimas
  passadas coloridas pela força.
- **A pasta SQL:**
  - o MODE: NORMAL, o de fábrica; SNR, pela relação sinal/ruído do chip; VOICE, só com fala;
  - o NORMAL LEVEL, o antigo SQUELCH;
  - o SNR LEVEL e o VOICE LEVEL;
  - o HANG TIME;
  - o TAIL CUT.

  O SQUELCH e o TAIL CUT saíram da AUDIO.
- **A pasta SCAN:**
  - o RESUME TIME, de 1 a 15 s; 5 s é o de fábrica;
  - o SCAN LAMP, que acende a luz quando a busca para;
  - o STOP BEEP, um bipe nessa hora.
- **Os ajustes novos:** moram num registro do chip de dados (`0xDC000`), porque o bloco que o cabo grava estava cheio, e
  numa cópia em 24 B de RAM que nada de fábrica usa.
  - O driver do CHIRP ganhou o grupo **SQL and scan**.
  - O Tempra Link 1.6, ainda sem release, ganhou os itens no menu. Recompilado, o exe tem sha256
    `d71e03d995a1ad12e17084e510eaa071c3ba4901f060f754a3526606d0ad865a`.
  - O SYSTEM > MEMORY passa a mostrar 308 KB livres no chip de dados, e não 312.
- **Ficou para depois:** os alertas de TX e o canal prioritário. O bipe de fábrica não toca durante a TX, e a RAM livre
  acabou.

`BJ8300_BANK.anc` (fora de `firmware/releases/`): 4.186.720 B, sha256 `149f332672c39787612fa85f3546d45c424e89cd61f0a50ac204d30e80ed05cc`.

**Testado no PC:**
- o build ("tudo certo", e a pilha nas três raízes);
- a prévia das telas novas;
- os testes do driver do CHIRP;
- os do Tempra Link, com a conferência pelo driver e o layout nas cinco escalas;
- o do SSTV;
- o APK do Android, compilado e não instalado.

**No rádio, a v190 ainda não foi testada.**
[Seção 54](engenharia-reversa.md#54-os-medidores-a-pasta-sql-e-os-tempos-da-busca-v190).

## Diagnósticos — 02/12 — o SSTV pelo receptor e os medidores do BK4819 (não lançados)

O SSTV da v188, em desenvolvimento, decodifica pelo microfone ouvindo um celular, mas não o que o próprio rádio recebe.
Quatro diagnósticos sobre ela mostraram por quê e o que sobra. O alto-falante só toca com o áudio do chip e o PR1
ligados, e o PR1, pela placa, leva o microfone junto: nenhum ganho o traz de volta. Dos registradores de medição do
BK4819, o `0x6E`, que nenhum documento da Beken traz, mede a frequência do áudio: Nout ciclos em Rout tiques de
25.390,625 Hz (a fórmula de um firmware do fagci, conferida com um tom de 400 Hz lido como 400,3 Hz). Mas mede em
janelas de ~20 ms, a largura do campo de 9 bits, e isso dá ~7 pontos por linha no Martin 1: o SSTV pelo receptor
só com um fio na placa, como o UV-K1 e o UV-K5 V3 já trazem de fábrica (o app de SSTV do armel lê o áudio por ele). A
nota de aplicação v1.0 da Beken, o trecho do driver do fagci, com os outros medidores sem manual (SNR, RSSI de pico,
canais vizinhos, AFC), e o app de SSTV do armel entraram nas [referências](referencias/README.md). Mais três diagnósticos, sobre a v189,
conferiram os outros medidores no BK4819 do BJ: o AFC (`0x6D`) vale ~6,15 Hz por unidade, e não os × 5/6 do fagci, que
é do BK4829; os bytes do `0x66` vêm trocados; e o RSSI de pico do LNA e a potência do `0x7E` dão sempre 0. Os arquivos e os
sha256 estão na [seção 53](engenharia-reversa.md#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212).

## Diagnóstico — 01/12 — o áudio recebido e a entrada de linha (não lançado)

Para um fone ou uma caixa Bluetooth, o áudio do RX teria de chegar ao JieLi. Sobre a v187, a tela MESSAGES trocada
pela leitura do PA0 e do PA1 pelo ADC de áudio (o caminho do tocador de linha de fábrica), com o pico e a média de cada
um. No rádio, o ADC andou, e o chiado com o SQL aberto deu os mesmos números do silêncio: o áudio recebido não chega aos
dois pinos (o único pulo, no PA1, é o amplificador ligando). Ouvir pelo Bluetooth pediria mexer na placa.
`BJ8300_DIAG_LINHA.anc` (fora de `firmware/releases/`, e o código fora do repositório): sha256
`bb89930cd65cfe7df7167f9911f4ada0b3195f6cd15f5b31865f69a13696cc96`. [Seção 52](engenharia-reversa.md#52-o-áudio-recebido-não-chega-à-entrada-de-linha-diagnóstico-de-0112).

## Tempra Link 1.6 — 01/12 — o .anc maior da V4.6T e o logo

O `.anc` da V4.6T é maior que os 4.063.840 B de antes, porque traz o arquivo TEMPRA, e o Tempra Link 1.5 o recusaria.
O 1.6 aceita o tamanho de fábrica ou maior, em passos de 6 x 4 KB (as 6 imagens crescem juntas), até 53 setores. O
resto da conferência fica como era. A faixa vai até a V4.6T. Na página do logo, o texto diz que a V4.6T grava o logo
pelo cabo, e o aviso de quando o rádio não guardou o logo diz que só a V4.6T ou mais nova grava. O exe:
`TempraLink-BJ8300.exe`, sha256 `8c34ddcc4d41beed4e722837139251a10d6c5008b2ddb90711fe902c08ef6f2d`.

Testado no PC: os testes do Tempra Link (os novos do tamanho do `.anc` e o do `.anc` do build, que confere com 4.112.992
B), a conferência pelo driver do CHIRP e o layout nas cinco escalas. Não testado no rádio.

## v187 — 01/12 — o espaço da flash aberto, o logo pelo cabo e o SYSTEM > MEMORY (a V4.6T, em teste)

O código novo passa a morar no arquivo TEMPRA, que o montador põe na corrente de arquivos da área do app, entre o
`cfg_tool.bin` e o `eq_cfg_hw.bin`, o jeito que o diagnóstico de 01/12 provou no rádio. O firmware tinha 141 B livres
e agora tem espaço para crescer até 212 KB. O TEMPRA tem o menor número de setores de 4 KB em que o código cabe (2,
nesta versão), e as 6 imagens crescem esse tanto.

- **O que foi para o TEMPRA:** o código do fim da imagem (3260 B), o do espectro, que morava nos arquivos de voz C0 e
  C1 (as vozes voltam a ser as de fábrica), e a tabela do menu, com 128 vagas (eram 98, todas ocupadas).
- **O logo pelo cabo:** até a v186 o rádio respondia o ACK sem gravar o logo, e o Tempra Link avisava na leitura de
  volta. Gravar o logo que o rádio já tinha passava, porque a leitura de volta batia, e foi isso que confundiu um teste
  do dono: o PNG salvo do rádio passava, e outra imagem não. Agora o cabo grava os 11 setores do logo.
- **SYSTEM > MEMORY:** três linhas, como as do VERSION.
  - `FLASH 1MB FREE 204K`: o tamanho da flash lido do chip na partida e o espaço de código que sobra.
  - `DATA 1MB FREE 312K`: o tamanho do chip de dados, pelo espelho, e o livre do mapa.
  - `RAM 208K USED 125K`.
- **O build:** o `carimbo_fim` saiu, porque o CRC do TEMPRA já faz o carregador regravá-lo. Entram três conferências:
  a corrente com o TEMPRA (2f), o diretório `tone` igual ao de fábrica (2g) e a gravação simulada pela regra do
  carregador, vinda da V0.12 e da V4.5T (2k, `scripts/carregador.py`). Montado sem o TEMPRA, o build dá a V4.5T byte a
  byte.
- **A V4.6T:** a versão já leva o nome (o VERSION e o cabo respondem `V4.6T`), com a faixa do Tempra Link e os
  `FIRMWARES` do driver do CHIRP até ela. O módulo do CHIRP segue com o nome publicado. `BJ8300_BANK.anc` (fora de
  `firmware/releases/`), 4.112.992 B, sha256 `b27113959823b1a849c398d4c19cb1d9af6806fba1f5b51415aa5476ecc6e779`.

Testado no PC: o build ("tudo certo", a pilha nas três raízes), os testes do firmware, os do driver do CHIRP, os do
Tempra Link e a prévia, com a cena nova do MEMORY. No rádio, a v187 ainda não foi testada.
[Seção 51](engenharia-reversa.md#51-o-arquivo-tempra-o-logo-pelo-cabo-e-o-system--memory-v187-a-v46t-em-teste).

## Diagnóstico — 01/12 — o espaço da flash até a VM (não lançado)

O dono pediu para descobrir o tamanho da flash do firmware e se dava para abrir espaço nela, que estava cheia (141 B
livres). O uboot e o carregador da gravação, que esta documentação dava como cifrados com uma cifra desconhecida, se
leem: o uboot tem o cabeçalho e o corpo cifrados à parte com a chave de sempre, e o carregador usa a cifra CrcDecode.
Deles saíram:

- a regra do carregador: ele só regrava os arquivos que mudaram e o último setor da imagem;
- a causa real do bootloop da v28: o código novo tinha deixado de estar no último setor e não foi gravado;
- o lugar certo da VM: ela começa em `0xCF000`, e cabem 212 KB entre o fim da imagem e ela.

O diagnóstico, sobre a V4.5T, põe um arquivo novo na corrente de arquivos da área do app (onde o carregador o
regrava), com 212 KB de padrão de teste e uma rotina que roda de lá, e mostra o resultado na linha do Hardware do
SYSTEM > VERSION. No rádio: `EXT 211K 1MB`. Os 212 KB foram gravados e lidos certos, o código rodou do espaço novo, e
a flash é de 1 MB. `BJ8300_DIAG_FLASH.anc` (fora de `firmware/releases/`, e o código fora do repositório): sha256
`f629bc94e6514e16ff468ee88ea20731dd818239dc14747a74cd7c3f48b6cfcc`.
[Seção 50](engenharia-reversa.md#50-o-uboot-o-carregador-e-o-espaço-até-a-vm-diagnóstico-de-0112).

## V4.5T — 01/12 — o tom achado do scan QT e o Tempra Link em qualquer escala da tela

A v186 vira a **V4.5T**, a pedido do dono: o mesmo código, com o nome da versão (o `VERSION` e o cabo respondem
`V4.5T`). Entram no release o **tom achado do scan QT** no cartão do estado, em âmbar, sem a sobra do `SCANNING` (v186),
e o **Tempra Link 1.5**, com a janela em qualquer escala e resolução da tela. O firmware:
`firmware/releases/BJ8300_BANK_v4.5T.anc`, sha256 `7daf19e5588edaf36866be0b6b16a414f79cbfe3c9d2be38f77c1f447baa5f7a`.

- **Tempra Link 1.5:** sai no release como `TempraLink-BJ8300_v1.5.exe`, com a `FAIXA` da V3.8T à V4.5T; sha256
  `ec0f341ab92a7de47c9a900769387dec021b806ad25c7fce5ac580dce442d828`.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.5TEMPRA.py` (modelo `BJ8300_v4.5TEMPRA`), com o da V4.4T no
  `MODEL_COMPAT`, e os `FIRMWARES` vão até a V4.5T.
- **A documentação:** o README e a wiki passam à V4.5T e ao Tempra Link 1.5, com o que há de novo; a página das
  funções do rádio descreve o tom achado no scan QT, com a tela dele (`tela-scanqt-tom.png`, da cena 13b da
  prévia), e o espaço na página do desenvolvimento ganha o `.mortos39`; as fotos do manual do Tempra Link foram
  refeitas com a V4.5T e o Tempra Link 1.5, e a do firmware de fábrica volta a mostrar a pergunta que oferece a
  versão (a da V4.4T foi tirada no meio da leitura).

Testado no PC: o build ("tudo certo"), os testes do firmware, os do driver do CHIRP e os do Tempra Link, com o de
layout nas cinco escalas. No rádio, a v186 não foi testada até o lançamento. Publicada no
[release V4.5T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.5T), com o Tempra Link, o
módulo do CHIRP, o gravador e o driver do cabo.

## Tempra Link 1.5 — 30/11 — a janela em qualquer escala da tela

Um usuário mandou a foto (issue #4): no ROGER CUSTOM, com a tela do Windows a 125% (1920 × 1080), a linha do tempo
cobria os botões Tocar, Da escolhida, Notas novas, + Pausa e Apagar. A linha do tempo e o piano eram criados com
números de 96 dpi, e o resto da página, que vem do `.dfm`, já estava na escala. Um teste novo, que abre a janela de
verdade fingindo a escala, reproduziu a foto e achou mais pontos que quebravam fora dos 100%:

- o ROGER inteiro: a linha do tempo sobre os botões, a dica cortada na última linha e, a 175% e a 200%, o título sobre
  o resumo das notas e os modelos fora do painel;
- as notas dos bancos, do rádio e do firmware, que a 150% e a 175% pediam mais linhas do que cabiam;
- a marca sobre o modelo, no alto da navegação, a 150%;
- no tamanho mínimo da janela, que deixava encolher abaixo do que as páginas pedem (até a 100%): o título da página
  sobre a escolha da porta, o botão do Tempra Link abaixo da página do firmware e as notas do controle remoto abaixo da
  página.

O que mudou:

- As telas partem das medidas do projeto (a 100%), na escala da janela, e crescem onde o texto pedir: um rótulo de
  várias linhas fica com a altura do texto, um botão com a largura do texto, e o que vem depois anda o mesmo tanto; uma
  fila de botões que não cabe quebra para a linha de baixo (`AjustaAltura` e `Enfileira`, no `Visual.pas`). A 100%, as
  páginas ficam iguais às de antes, pixel a pixel.
- O conteúdo nunca fica menor que o do projeto (1180 × 720 a 100%): numa janela menor, ele rola em vez de encolher. A
  janela abre dentro da área útil do monitor, e o mínimo dela não passa dessa área: num 1366 × 768, ou num
  1920 × 1080 a 175%, ela cabe na tela e rola.
- A linha de estado, embaixo, corta com reticências como antes, e agora a mensagem inteira aparece na dica do mouse; o
  título da página e o do ROGER também.
- As faixas do alto ficam da altura do texto.
- O `compilar.bat` roda o teste novo (`tempralink/testes/TesteLayout.dpr`) a 100%, 125%, 150%, 175% e 200%.
- O Tempra Link passa à 1.5 (o exe da raiz); o release V4.4T segue com o 1.4.

Testado no PC: o teste novo nas cinco escalas, com a janela no tamanho normal, no mínimo e numa janela pequena, e com as
quatro faixas (1.924 controles por escala); antes da correção, ele reprova a 125% no ROGER, como na foto. Os testes do
Tempra Link e a conferência pelo driver do CHIRP. A 100%, as fotos de todas as páginas, antes e depois, são iguais,
fora a hora no Registro e 1 pixel no resumo das notas do ROGER. O mesmo vale para o Tempra Link do UV-17L. No PC do
usuário, nada ainda.

## v186 — 30/11 — o tom achado do scan QT no cartão do estado (em teste)

Um usuário mandou a foto (issue #4): no scan QT, achado o tom, a tela mostrava o 136.5 e, logo embaixo, a metade de
baixo do `SCANNING`. O tom achado ainda vinha da rotina de fábrica (`0x01E45BD2`), que o escrevia em branco na linha
do estado da tela antiga e só limpava até a metade do cartão novo. Agora essa rotina é trocada inteira, e o tom vai no
próprio cartão do estado, em âmbar, como no UV-17L: `136.5` no CTCSS, `D023N` no DCS, a palavra crua em hexadecimal
no DCS fora da tabela e `NONE` quando não há tom. O título e a linha `CTCSS / DCS` ficam como estão.

- O espaço: o corpo da rotina de fábrica (228 B) vira o `.mortos39` e recebe o código novo e o `desenha_resumo`, que
  saiu do `.livre`. Ficaram 14 B livres no `.livre` (eram 2), 4 no fim e 6 no `.mortos39`.
- A pilha: o `pilha.py` passa a contar as rotinas trocadas inteiras do rádio (desde a v173) e a do tom; antes media a
  de fábrica no lugar delas.
- O controle remoto do Tempra Link: o retrato não muda (versão 195), e o Tempra Link 1.4 segue desenhando a tela. Com
  o tom achado, o PC mostra o `STOP`: o tom vem só do parâmetro da rotina, e a RAM não diz se é CTCSS ou DCS.
- O item `VERSION` continua `V4.4T`: nada mudou no que o firmware guarda ou responde.
- `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `bcca82e98ff5d23c85755559f011a7f5f977da34f920be8f31daf0dd0d2249ac`.

Testado no PC:
- o build confere tudo, com a troca da rotina (4h) e a pilha nas três raízes nos 740, 620 e 696 B da fábrica;
- o desmontado mostra a entrada `0x01E45BD2` como `goto` para o `b_scanqt_tom`;
- a prévia: as cenas novas `13b-scanqt-ctcss` e `13c-scanqt-dcs`, pela mesma rotina que o rádio chama, por cima da
  tela do `SCANNING`;
- o `tests/teste_scanqt.py` (novo) confere os quatro textos e as pontas;
- os testes do firmware, o do driver do CHIRP e o desenho da tela do Tempra Link: as 105 cenas que o retrato leva
  continuam iguais.

A prévia pegou dois defeitos antes do rádio: um laço sem fim no `digitos` e o tom cortado em 8 bits (136.5 saía 8.5);
os dois estão na
[seção 49 da engenharia reversa](engenharia-reversa.md#49-o-tom-achado-do-scan-qt-no-cartão-do-estado-v186). No rádio,
nada ainda.

## V4.4T — 30/11 — os bancos de cada vigia, com a etiqueta deles, e o Tempra Link 1.4

A v185 vira a **V4.4T**, a pedido do dono. Entram no release os **bancos de cada vigia** (v181: o ACTIVE liga os da
vigia em evidência, e o sobe/desce e a busca nela só veem os canais deles), a **etiqueta dos bancos** na linha de
informações (v182 a v185: `BK03`, `BK+` ou `ALL`, sempre, em ciano, e só com o lado em canal), o banco nunca gravado
que não conta (v183) e o canal que voltava errado na troca de vigia do TRIPLE (v184), com o **Tempra Link 1.4**. O
firmware é o da v185, que já tinha o nome da versão: `firmware/releases/BJ8300_BANK_v4.4T.anc`, sha256
`ef3f74020e70520a4cec6e323a1362427cab819c73c8a8f14a36475f736115b5`.

- **Tempra Link 1.4:** sai no release, como `TempraLink-BJ8300_v1.4.exe`, com as sugestões de um usuário (os canais
  como numa planilha: colar em várias células, digitar nas listas, mover, inserir, remover e compactar linhas; subir e
  descer banco; os bancos pelas zonas de fábrica; o teclado do PC no remoto), os bancos de cada vigia e o que veio do
  teste do dono (as setas no remoto, as páginas paradas com o remoto ligado e a mudança que vale na hora). A `FAIXA`
  já ia da V3.8T à V4.4T desde a v181.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.4TEMPRA.py` (modelo `BJ8300_v4.4TEMPRA`), com o da V4.3T no
  `MODEL_COMPAT`; os `FIRMWARES` já iam até a V4.4T, e o **Enabled on A/B/C** de cada banco veio na v181.
- **A documentação:** o README e a wiki passam à V4.4T, com o que há de novo. As 22 telas da documentação com a linha
  de etiquetas foram refeitas da prévia, agora com a etiqueta dos bancos; a página das funções do rádio ganha a tela
  dos bancos da vigia (uma cena da prévia que já existia); e as fotos do manual do Tempra Link foram refeitas com a
  V4.4T e o Tempra Link 1.4.

Testado no PC: o build ("tudo certo", o mesmo sha da v185), os testes do firmware, os do driver do CHIRP e os do
Tempra Link. No rádio do dono, a v181 e a v182 foram testadas; da v183 à v185, nada registrado no rádio até o
lançamento. Publicada no [release V4.4T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.4T),
com o Tempra Link, o módulo do CHIRP, o gravador e o driver do cabo.

## v185 — 30/11 — a etiqueta dos bancos em ciano, e só em canal (a V4.4T, em teste)

O dono achou o azul forte da etiqueta dos bancos fora do tema da tela e escolheu, numa prévia com cinco cores, a que
segue o desenho das etiquetas coloridas do tema (o H, o NR, o NG e o RX): fundo escuro (`#0e3a44`) e texto ciano
(`#67e8f9`), em vez do fundo azul (`#1d4f91`) com o texto claro das outras. O controle remoto do Tempra Link a desenha
igual (o desenho da tela dele foi recompilado), e o UV-17L ganhou a mesma cor.

Na mesma rodada, o dono achou a etiqueta confusa no VFO, que não passa por canal nem por banco (as setas mudam a
frequência, a busca varre frequências, e o SAVE grava o canal sem mexer em banco): agora ela só aparece com o lado
em canal, e no VFO a linha começa pela potência e segue no FM/AM.

- O espaço: o texto na cor própria custou 10 B na `info`, e o teste do VFO 12 B no `informacoes`; os textos da
  potência (a tabela de 12 B) foram ao fim da imagem, onde já estavam as cores dela. Ficaram 2 B livres no `.livre` e
  4 no fim.
- `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `ef3f74020e70520a4cec6e323a1362427cab819c73c8a8f14a36475f736115b5`.

Testado no PC: o build confere tudo (a pilha nas três raízes nos 740, 620 e 696 B da fábrica), o desmontado da `info`
(as duas cores novas no banco e as de sempre nas outras etiquetas) e do `informacoes` (o `l->canal` em 0 pula a
etiqueta sem mudar o x), a prévia (as cenas em VFO sem a etiqueta, as em canal com ela), os testes do firmware, o
desenho da tela do Tempra Link (as 105 cenas que o retrato leva iguais à prévia, pixel a pixel, e as amostras dos
testes refeitas) e a bateria do Tempra Link. No rádio, nada ainda.

## v184 — 29/11 — o A e o B que mudavam de canal na volta da C (a V4.4T, em teste)

O dono, no TRIPLE, com o A e o B em ALL e a C no BK06: o A num canal, mudado para o 100, e A → B → C → A, e o A voltava
num canal que ele não tinha posto (no exemplo dele, o 200); o B também, e a C ficava no dela. A tecla A/B da C para o A
devolve o B ao lado B e recarrega os dois lados pela rotina de fábrica (`0x01E3A812`), que leva cada lado ao primeiro
canal dos mapas a partir do dele e o guarda ali. Os mapas ainda eram os da C (o BK06), porque o `filtra_uniao` só os
refazia com os bancos dos dois lados diferentes, e o A e o B estavam iguais: os dois iam ao primeiro canal do BK06 a
partir do seu. O mesmo valia no B → C com o A e a C iguais e o B diferente, e na saída do menu no SINGLE com a C em
evidência. Agora os mapas só ficam como estão quando as três vigias têm os mesmos bancos; senão a recarga roda com a
união dos bancos dos dois lados. No DUAL a tecla A/B não passa pela recarga, e o defeito não aparecia (pela leitura do
código e pelo teste novo).

- O espaço: o `vigia_do_lado` passou do `.livre` ao fim da imagem (o `.livre` estourava em 2 B).
- `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `db5225e0a3249f30289c26423fa98e307bf775baf164090160e2ccc8da796e5a`.

Testado no PC: o build confere tudo (a pilha nas três raízes nos 740, 620 e 696 B da fábrica), os testes do firmware e o
novo `tests/teste_vigias.py`, que roda as rotinas da troca de vigia e do filtro do `bancos.c` sobre uma imitação das de
fábrica (a troca de lados, a revalidação, a recarga e a seta, como o desmontado as mostra). Com o `bancos.c` da v183 ele
reproduz o defeito (o A e o B no primeiro canal do BK06); com o da v184 os canais ficam no lugar, com quatro combinações
de bancos no TRIPLE, a saída para o SINGLE e o DUAL, e com os mesmos bancos nas três a tecla A/B continua sem remontar os
mapas. No rádio, nada ainda.

## Tempra Link 1.4 — 29/11 — o teclado do remoto, as páginas paradas e a mudança que vale na hora

O dono testou o controle remoto e a edição das células e pediu três coisas:

- **As setas no controle remoto:** com o foco num botão da página (o Conectar, depois do clique nele), as setas andavam
  com o foco pelos botões e não chegavam ao rádio, e o Enter apertava o Desconectar. A VCL pede essas teclas à janela
  como teclas de diálogo antes de o teclado do remoto vê-las. Agora, com o controle remoto ligado e a página dele
  aberta, as setas, o Enter e o Esc vão ao rádio onde estiver o foco (fora de um campo ou de uma lista); as setas para
  os lados, que o rádio não tem, não fazem nada.
- **As outras páginas paradas:** com o controle remoto ligado, as outras páginas aparecem apagadas na navegação, e o
  clique numa delas fica no controle remoto, com um aviso de que é preciso tocar em Desconectar. Antes dava para ir até
  elas, com os botões parados.
- **A mudança vale na hora:** a lista da célula escolhida com o mouse fechava mostrando o valor novo, que só valia (e só
  acendia o Gravar no rádio) ao sair da célula; com as setas, só no Enter. A causa: a grade da VCL fica com o aviso
  (o `WM_COMMAND`) dos controles de dentro dela que não são o editor dela, e os editores da célula do Tempra Link ficavam
  sem o `OnChange`, o `OnSelect` e o `OnCloseUp`. A grade do Tempra Link agora os devolve. A escolha na lista vale na
  hora, com ela ainda aberta (as escolhas de uma vez num Desfazer só, e o Esc volta ao valor de antes), e o texto
  diferente do da célula já acende o Gravar no rádio. Ao gravar, ao ler, ao abrir um backup e ao fechar a janela, o
  texto que ainda está na célula entra como mudança.

A versão sobe para 1.4 (o `VERSAO_TEMPRA_LINK` e o `Recursos.rc`). O Tempra Link do UV-17L ganhou o mesmo, sem mudar de
versão. O app do celular não precisa: a página do rádio desliga o controle remoto ao sair dela, e as escolhas e os
textos já valem no toque e no OK (pela leitura do código, sem teste no celular).

Testado no PC: a cópia do programa ligada ao rádio simulado, com as teclas e os cliques mandados pela fila da janela,
reproduziu antes da correção os três defeitos (o foco andando com as setas e o Enter desligando o remoto; a lista
escolhida com o mouse e a mudada pelas setas sem valer; o texto digitado sem acender o botão) e, depois dela, as setas,
o Enter e o Esc chegando ao rádio simulado, o clique em três páginas ficando no remoto com o aviso, a navegação de volta
ao desconectar, a lista valendo na hora, o Esc voltando ao valor de antes, três setas num Desfazer só e o texto indo
junto ao clicar no Gravar no rádio. O teste da janela de verdade passa inteiro (63 conferências), e o do UV-17L, com 18
conferências novas da 1.4, também. A bateria do Tempra Link passa nos dois. No rádio, nada ainda.

## v183 — 29/11 — o banco nunca gravado não tem canal (a V4.4T, em teste)

O dono testou a v182: um banco, vários, todos e nenhum funcionaram, mas com só os bancos que têm canais ligados a
etiqueta continuava `BK+`, e os bancos sem canais ligavam. A conta dos bancos com canais lia o mapa de cada banco direto
da flash, e um banco que nunca foi gravado é um setor apagado (`0xFF`), lido como um mapa com todos os canais: os bancos
que ele nunca usou contavam como cheios. Agora o banco cujo registro não começa com o `B` da marca `BCO1` não tem canal:
a etiqueta dá `ALL` com os bancos de verdade ligados, e o ACTIVE recusa o banco nunca gravado (`BANK EMPTY`), como já
recusava o gravado sem canais.

- O espaço: o `MARCA_DE`, que se expandia inteiro no `le_registro` e no `setor_livre`, virou uma rotina só com os
  quatro setores depois dos bancos numa tabela (62 B a menos).
- `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `7c7dace1cdc9ac3ee4fe4e61c2ff23bc81f27f5a1de6aa7dd198aedd9a194f5b`.

Testado no PC: o build confere tudo (a pilha nas três raízes nos 740, 620 e 696 B da fábrica) e os testes do firmware.
No rádio, nada ainda.

## v182 — 29/11 — a etiqueta dos bancos sempre, e azul (a V4.4T, em teste)

O dono testou a v181 no rádio: os bancos de cada vigia funcionaram, mas com os 6 bancos dele ligados nas três a
etiqueta não aparecia (as vigias tinham os mesmos bancos), e aparecia em todas assim que uma mudava. Ele pediu a
etiqueta sempre, com o `ALL` também quando todos os bancos que têm canais estão ligados, e numa cor própria.

- **A etiqueta sempre**, logo depois da potência, num fundo azul (`#1d4f91`), fora das cores da potência: `BK03` com um
  banco, `BK+` com mais de um, `ALL` sem banco ligado ou com todos os bancos com canais ligados. O controle remoto a
  mostra igual.
- **A marca dos bancos todos ligados** mora no byte 7 do cabeçalho dos bancos (era o reservado, gravado em 0): o bit de
  cada vigia e o bit 3 de marca feita. O rádio a refaz na partida e sempre que os bancos mudam pelo menu (o ACTIVE, o
  CHANNELS e o DELETE), lendo o mapa de cada banco contra os canais que existem, e só grava o cabeçalho quando ela
  muda. O cabeçalho de 10 bytes de antes sai no formato novo na primeira partida. O firmware de antes, o Tempra Link e
  o CHIRP copiam o byte como está.
- **O espaço** (a marca custou uns 170 B, e sobravam 16): as listas de opções iguais viraram uma só por outro nome (a
  do COMPRESSOR, a do EXPANDER e a do MODEM GAIN; a do MIC AGC, a da DE-EMPHASIS e a do DECODE), os textos repetidos
  entre os arquivos também (o `DEFAULT` das listas, o `CALLSIGN`, o `SAVE`, o `NAME`, o `CH NAME`, o `RADIO` e os
  nomes dos ajustes do rádio), os oito registradores do modem na entrada da tela MESSAGES saem de uma tabela, na
  ordem de sempre, e três rotinas pequenas foram para o `.livre`. A cor escolhe-se dentro da rotina das etiquetas, sem
  mudar a pilha. Todas as cenas da prévia que não têm a linha de etiquetas saíram iguais pixel a pixel.
- `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `96dcb98fcb5c8f0b9b94d76c0eafe33a1ec0a952bb520065f2cc5e11df8f11b7`.

Testado no PC: o build confere tudo (`RESULTADO: tudo certo`, a pilha nas três raízes nos 740, 620 e 696 B da
fábrica), os testes do firmware, a prévia (as 60 cenas com a linha de etiquetas mudaram só nela), o retrato do
controle remoto, os testes do Tempra Link e os do CHIRP. No rádio, nada ainda.

## Diagnóstico — 29/11 — o botão do volume (não lançado)

Sobre a v181, a tela MESSAGES trocada pela leitura dos canais 0 a 14 do ADC lento (a média e o pico a pico de cada um),
para ver se o botão do volume chega ao processador: o dono quer o nível dele na tela. Do mínimo ao máximo, com o SQL
ligado e em OFF, nenhum canal acompanhou o botão; ele é do caminho do áudio, e o nível dele na tela pediria mexer na
placa. `BJ8300_DIAG_ADC.anc` (fora de `firmware/releases/`, e o código fora do repositório): sha256
`12668eee7cf095652ef523fc80c9b647b0087fb956c8983a61cc85ce4c533907`. [Seção 47](engenharia-reversa.md#47-o-botão-do-volume-não-chega-ao-processador-diagnóstico-de-2911).

## v181 — 29/11 — os bancos de cada vigia (a V4.4T, em teste)

O usuário que mandou as sugestões do Tempra Link pediu o item 7 delas: ligar um banco no A não ligar no B e na C. Agora
o **BANKS > ACTIVE** liga e desliga os bancos da vigia em evidência (o A, o B ou a C, que a tecla A/B põe em
evidência), e o sobe/desce, a busca e o número digitado nela só veem os canais deles.

- **A etiqueta.** Quando as vigias não têm os mesmos bancos, a linha de etiquetas do lado em evidência mostra os dela,
  logo depois da potência: `BK03` com um banco, `BK+` com mais de um, `ALL` com todos os canais. O controle remoto a
  mostra também (o retrato leva um byte a mais).
- **O cabeçalho dos bancos** tem 16 bytes: os 10 de antes, que o firmware antigo continua lendo, e os ligados do B e da
  C, com uma soma nova. Um cabeçalho de antes vale para as três vigias: quem atualiza não perde os bancos ligados.
- **Os mapas** são os da vigia em evidência e se refazem na troca de vigia. A recarga dos dois lados de fábrica (a do
  SAVE, a da tecla VFO/MR e a do nibble do modo) e o DELCH do DELETE rodam com a união das duas vigias à vista, para um
  lado não ir parar num canal dos bancos do outro; depois, cada lado se confere contra os bancos da vigia dele.
- **O espaço.** O firmware tinha 141 B livres e o item custou uns 500. A varredura de alcance da imagem inteira mostrou
  que o código de fábrica sem chamador já tinha sido todo aproveitado (sobram 412 B em pedaços), e que trocar inteiras as
  rotinas de fábrica da tela principal mudaria telas que rodam nelas (o NOAA, o DTMF, a sessão do cabo). O espaço saiu
  do código nosso: o cartão do DUAL e do TRIPLE e o do SINGLE viraram uma rotina só (600 B), sem mudar um pixel nas 121
  cenas da prévia. A pilha da interface e a do laço do sinal ficaram nos 740 e nos 620 B da fábrica.
- O Tempra Link (Windows e Android) ganhou uma coluna de ativo por vigia na página Bancos, e o driver do CHIRP o
  Enabled on A, on B e on C. A faixa dos dois vai até a V4.4T.
- **A V4.4T:** em teste, com a v181. `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256
  `eee683685002f15a3cb0831ae1889d084295a06aa23c9d5752585c27de74b662`.

Testado no PC: o build confere tudo (`RESULTADO: tudo certo`, a pilha nas três raízes), os testes do firmware (o do
APRS RX e o do controle remoto com as rotinas novas imitadas), a prévia (125 cenas, as 4 da etiqueta novas), o retrato
do controle remoto (105 cenas iguais pixel a pixel no app), os 182 testes do Tempra Link, o teste da janela de verdade
e os do CHIRP. No rádio, nada ainda.

## Tempra Link — 29/11 — colar como numa planilha, o teclado e a ordem dos canais

O usuário que achou o defeito do backup mandou sugestões para o Tempra Link, depois de usá-lo com os canais que vieram
do firmware de fábrica.

- **Copiar e colar como numa planilha:** escolhida a partir da coluna Nº, vai o canal inteiro, como antes; de outra
  coluna, só as células. Um valor colado em várias células escolhidas vai para todas, e um bloco vai a partir da célula
  escolhida. Um valor que não serve na coluna (uma potência que não existe, um banco 17) desfaz a colagem e diz qual.
- **Digitar nas células de lista:** a letra escolhe a opção que começa com ela, nas linhas escolhidas ("1" e "5" em
  seguida dão o grupo 15), num Desfazer só. Na coluna Bancos, o número do banco o põe ou tira; o 1 espera 0,8 s, o
  Enter ou o segundo algarismo (10 a 16).
- **O seletor de bancos com várias linhas** muda só o banco marcado ou desmarcado. Antes ele punha em todas o conjunto da
  linha do cursor, e os outros bancos de cada canal se perdiam.
- **A ordem dos canais:** escrever outro número na coluna Nº muda o canal de lugar (o ocupado e os de logo depois descem
  até o primeiro número livre); pelo botão direito, Inserir linha (Ctrl++), Remover linha (Ctrl+-) e Compactar a
  numeração. O registro vai inteiro, com os bancos, e o canal da C do TRIPLE acompanha; o do A e o do B o rádio guarda
  no log da flash (`0xE000`), que o cabo não grava, e eles ficam no número em que estavam. Uma faixa no alto conta o que
  mudou de número, com o Desfazer.
- **Os bancos:** subir e descer um banco, com o nome, os canais e o ligado, e os bancos pelas zonas de fábrica: as 15
  zonas de 64 canais do firmware de fábrica nos bancos 1 a 15, para quem gravou o TEMPRA por cima dele (os canais estavam
  nas zonas, que o TEMPRA não usa, e ficaram fora de qualquer banco).
- **O teclado do PC no controle remoto:** as setas, o Enter (MENU), o Backspace e o Esc (EXIT), os números, o * e o #
  (pelo teclado de cada país), o F2 e o F3 (o PF2 e o PF3) e o espaço (o PTT, que só transmite pelo Bluetooth). Segurar
  a tecla segura a do rádio, e ela se solta sozinha se a janela perder o foco.

O logo de abertura animado ficou de fora: o firmware não tem espaço para os quadros nem para o código. Os bancos ligados
por lado (A, B e C) dependem de abrir espaço no firmware, e ficaram para estudo. O Tempra Link do UV-17L ganhou o mesmo,
menos as zonas, que o firmware de fábrica dele não tinha.

Testado no PC: 15 testes novos na bateria (no rádio simulado, a ordem byte a byte, os bancos de cada canal sem herdar o
bit de um canal apagado, o canal da C, a tabela cheia, as zonas, a troca de dois bancos e a gravação), e um teste da
janela de verdade, com 61 conferências (copiar, colar, digitar, os bancos, mover, inserir, remover, compactar, as zonas e
as teclas do remoto). No rádio, nada ainda. Entra no Tempra Link 1.4.

## Tempra Link 1.3 — 28/11 — o Tempra Link do release V4.3T

A pedido do dono, o Tempra Link 1.3 passa a ser o do [release V4.3T](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T): o `TempraLink-BJ8300_v1.2.exe` saiu dele e
entrou o `TempraLink-BJ8300_v1.3.exe`, que é o `TempraLink-BJ8300.exe` do commit `e8a3903` (sha256
`aa5af3c14f947c52c8c9cb52831a88284262591a63c4162e347c4a8c97e9ece0`), e as notas do release contam a troca. A tag não muda. Quem está com o 1.1 ou o 1.2 recebe o aviso da versão
nova no próprio programa, que acha o Tempra Link mais novo pelo nome do arquivo nos releases. O README, a página de
gravar, a de versões e o manual do Tempra Link passam a citar o 1.3; as fotos do manual ainda mostram "versão 1.1" no
canto. O app do celular, que também restaura o backup, segue na 1.0, sem APK no release.

## Tempra Link 1.3 — 28/11 — o backup aberto restaura

Um usuário mudou canais e bancos no Tempra Link, mexeu no rádio e, ao gravar, ouviu do programa que o rádio tinha mudado
desde a leitura. Salvou um backup, leu o rádio de novo e abriu o backup: tudo apareceu, mas o **Gravar no rádio** ficou
apagado, e mudando o nome de um canal foi só aquele canal, sem os bancos. O `Abre` punha o backup como o lido e como o
atual ao mesmo tempo, e a gravação manda o que difere entre os dois: num backup aberto, nada. O "restaurar" de antes só
pulava a conferência contra o lido.

- **Um backup aberto se restaura:** o **Gravar no rádio** vale logo ao abrir, mesmo sem mudança, e vão todos os pedaços
  que se gravam; o que o rádio já tem igual pula, e o resto vai por cima (canais, ajustes, bancos, textos, DTMF, VFOs,
  memórias do rádio e ROGER). A calibração, que é de cada rádio, não se grava: ela se lê, e a memória fica com a do
  rádio (o DEFAULT do MIC GAIN depende dela). A pergunta antes de gravar diz que é uma restauração.
- **O VFO C com o C no lado B** (TRIPLE) se confere pelo WATCH que o rádio tem na hora, e não pelo do backup ou da
  leitura, e só quando o VFO C precisa mesmo ir.
- **O aviso de desligar e ligar o rádio** sai do que foi gravado de verdade.
- **O texto da página Backup** cresce com ele: a frase nova, a do que a restauração grava, cortava a última linha.

O app do celular ganhou o mesmo, e o Tempra Link do UV-17L também. O teste novo segue o caminho do usuário (as
mudanças, o rádio mexido, o conflito, o backup, a releitura e o backup aberto) e confere o rádio simulado byte a byte
com o backup, a calibração do rádio e que uma segunda restauração não grava nada; com o código de antes, 6 das 10
conferências reprovam. Numa cópia do programa com o rádio simulado, pela tela: o botão aceso ao abrir o backup, a
pergunta da restauração, "Gravado e conferido" e a releitura com o canal que só o backup tinha. No rádio, nada ainda.
A versão do Tempra Link passa a 1.3, com esta mudança.

## Tempra Link 1.2 — 28/11 — o Tempra Link do release V4.3T

A pedido do dono, o Tempra Link 1.2 passa a ser o do
[release V4.3T](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T): o `TempraLink-BJ8300_v1.1.exe` saiu
dele e entrou o `TempraLink-BJ8300_v1.2.exe`, que é o `TempraLink-BJ8300.exe` do commit `9610d3f` (sha256
`17d5604c481f50b520510ad335ed773000462b590284e61e818fc5488431712c`), e as notas do release contam a troca. A tag não muda. Quem está com o 1.1 recebe o aviso da versão nova
no próprio programa, que acha o Tempra Link mais novo pelo nome do arquivo nos releases. O README, a página de gravar,
a de versões e o manual do Tempra Link passam a citar o 1.2; as fotos do manual ainda mostram "versão 1.1" no canto. O
app do celular segue na 1.0, sem APK no release.

## Tempra Link 1.2 — 28/11 — o PTT do remoto só pelo Bluetooth, e o cabo de volta depois dele

O dono apertou o PTT do controle remoto pelo cabo, e a ligação caiu com "Um dispositivo conectado ao sistema não está
funcionando": o chip USB do cabo travou com o RF do rádio transmitindo (o plugue fica ao lado da antena). Só replugar o
USB a trouxe de volta, sem desligar o rádio. E, usado o controle remoto pelo Bluetooth, o cabo não conectava mais ("O
rádio respondeu B7 em vez de entrar no modo de programação") até o rádio ser desligado e ligado.

- **O PTT do controle remoto só transmite pelo Bluetooth.** Pelo cabo, apertá-lo abre um aviso na hora (o RF trava o
  chip USB do cabo; o plugue ocupa o conector do microfone e do alto-falante, então a voz pode nem ir ao ar; use o
  Bluetooth), e o rádio não transmite. A tecla se solta antes de o aviso abrir, porque o soltar do mouse vai para ele.
- **O cabo de volta depois do Bluetooth.** Toda escrita pelo Bluetooth faz o rádio ignorar o cabo até o fim de uma
  sessão ou a partida ([seção 37](engenharia-reversa.md#37-o-cabo-do-tempra-link-o-bluetooth-e-o-espaço-para-o-controle-remoto-estudo-de-1711)),
  e o controle remoto não abre sessão. Agora, ao desconectar pelo Bluetooth, ele abre e fecha uma curta, a mesma de
  quando conecta; antes, joga fora o que ainda vem do rádio até a ligação calar, senão a sessão leria a resposta ao
  último quadro (um `7E`) como a dela. Se ela não dá certo, o Registro manda desligar e ligar o rádio, e a mensagem de
  quando o cabo não responde lembra o Bluetooth.

O rádio simulado dos testes ganhou a marca do firmware (a escrita pelo Bluetooth a liga, o fim da sessão a desliga), e
o teste novo para o controle remoto logo depois de um pedido da tela, com o retrato ainda vindo: ele reprova sem a
sessão do fim e sem o descarte. No rádio do dono: o aviso apareceu ao apertar o PTT pelo cabo, e o cabo voltou a
conectar depois do controle remoto pelo Bluetooth, sem desligar o rádio. O manual do Tempra Link (o PTT e a seção do
Bluetooth) diz as duas coisas. O `B7` que o rádio mandou pelo cabo não está explicado.

## Tempra Link 1.2 — 28/11 — a tela nova depois da tecla, pelo Bluetooth

O dono, com a correção anterior: às vezes a tela do remoto mudava logo depois da tecla, e às vezes demorava quase 2 s.
O código do firmware mostra por quê: o `remoto_cabo` guarda só o quadro mais novo do PC (o `REM`,
`firmware/src/remoto.c`), e o rádio o atende na volta seguinte do laço das teclas. Quando o pedido da tela chegava e,
antes de o rádio o atender, chegava o quadro de soltar a tecla, que vai sem a tela, o pedido sumia, e o app só o
repetia depois dos 2 s do `RETRATO_ESPERA_MS`. Com o rádio ocupado com a tecla, isso acontece justamente quando se
espera ver o efeito dela.

- **O pedido que sumiu se pede de novo na hora:** cada resposta do rádio diz se o quadro atendido pedia a tela. Se a
  resposta que fecha a conta do pedido vem sem esse bit, o app pede a tela outra vez, sem esperar.
- **A conta das respostas da fila:** a resposta com o bit da tela acerta a conta de tudo o que foi escrito até o pedido.
  Até aqui, cada quadro que o rádio não atendeu ficava devendo na conta, e com as telas vindo sem parar ela não se
  acertava pelo silêncio: depois de quatro, o app achava a fila do rádio cheia e segurava a tela.

O rádio simulado dos testes passou a guardar o quadro mais novo e a atendê-lo na volta do laço, como o firmware, e a
parar o laço depois de uma tecla nova (o tempo parado no rádio de verdade não se sabe; o teste usa 400 ms). O teste
novo clica em horas sorteadas por 120 s e mede do clique à tela nova: com o código de antes, 13 pedidos sumiram e a
maior demora foi de 2,8 s; com o novo, 18 sumiram, todos se pediram de novo, e a maior demora foi de 1,12 s. Simulado
também o firmware corrigido (o bit da tela guardado quando chega um quadro mais novo): não melhora nada em cima do app
novo, e o firmware não muda. No rádio do dono, pelo Bluetooth do PC: 152 telas inteiras e nenhuma estragada em 61 s.

- **Tempra Link 1.2:** a versão do programa (o `VERSAO_TEMPRA_LINK` e o recurso de versão do exe) passa a 1.2, com as
  três mudanças de 28/11: a mensagem de quando o Bluetooth não conecta, a tela na ligação lenta e esta. O release ainda
  não saiu; o app do celular segue na 1.0.

## Tempra Link — 28/11 — a tela do remoto pelo Bluetooth numa ligação lenta

Um usuário com o Tempra Link 1.1 e o Bluetooth do PC tinha as teclas do controle remoto funcionando, mas o aviso "a
tela parou de vir" aparecia e sumia sem parar, e o remoto ficava lento. No registro dele, as telas vinham a cada 0,8 a
1,6 s, e de 1% a 3% chegavam estragadas. O rádio simulado dos testes, com a ligação a 40-80 ms por pacote, mostrou o
porquê: a tela que passava de 2 s dava o aviso e era pedida de novo enquanto ainda chegava; a segunda entrava na fila do
rádio (736 B) atrás da primeira, não cabia, e as seguintes chegavam estragadas.

- **A tela que está chegando não se pede de novo:** enquanto os pedaços dela vêm com menos de 0,5 s entre um e outro, o
  app espera, e só a pede de novo quando ela para de vir.
- **O aviso pelo Bluetooth** só aparece com 5 s sem tela, e nunca enquanto uma está chegando: o APRS, o Morse e o
  firmware antigo não mandam tela nenhuma, e a ligação lenta não chega a tanto. Pelo cabo segue 1,5 s.
- **A tela seguinte só se pede quando cabe na fila do rádio:** cada quadro do PC (das teclas e o do vigia, a cada 0,7 s)
  deixa lá uma resposta de 15 B, e a fila só tem lugar para 3 além da tela. Numa ligação lenta, uma tecla apertada
  enquanto a tela saía passava disso, e a tela seguinte, a que mostra o efeito da tecla, chegava estragada. O app conta
  as respostas que ainda não vieram e espera o lugar; as que a fila perdeu se dão por perdidas quando nada chega nem sai
  por 0,5 s.

O teste da tela pelo Bluetooth ganhou a ligação de 80 ms por pacote e a que varia de 40 a 70 ms, que reprovam com o
código de antes; e a tecla do teste passou a ser apertada no primeiro estado depois do 3º segundo, porque na ligação
lenta os estados vêm a mais de 2 s um do outro. No rádio simulado, em 120 s: de 21 avisos e 21 telas estragadas para
nenhum dos dois, com a mesma velocidade na ligação rápida. No rádio do dono, pelo Bluetooth do PC: 169 telas inteiras e
nenhuma estragada em 79 s, uma a cada 0,47 s. O usuário ainda não testou. Entra no Tempra Link 1.2.

## Tempra Link — 28/11 — a mensagem de quando o Bluetooth acha o rádio e não conecta

Um usuário escolheu o rádio pelo Bluetooth do PC, que a procura achou como BJ8300-TEMPRA, e 23 s depois o Tempra Link
disse que o aparelho não mostrou nenhum serviço Bluetooth e mandou conferir se o BLUETOOTH do rádio estava ON. Estava:
a procura só acha o rádio com ele ligado. No Windows, o `Connect` do Delphi não faz nada; a ligação acontece dentro do
`DiscoverServices`, que esconde o motivo da falha (o `Status` do `GetGattServicesAsync`) e devolve a lista vazia. Lista
vazia é ligação que não se fez.

- **A mensagem nova** diz que o rádio foi encontrado e que o PC (ou o celular) não conseguiu se conectar a ele, e
  explica a quem não é do ramo o que conferir: o rádio não pode estar conectado nem pareado com nenhum outro computador
  ou celular (Android ou iPhone, inclusive pelo aplicativo de fábrica); em cada um deles, o rádio sai da lista do
  Bluetooth (ele aparece como BJ8300-TEMPRA ou walkie-talkie), e neste PC também, porque o Tempra Link se conecta sem
  parear; depois, com o rádio perto, o BLUETOOTH dele se desliga e se liga de novo.

Testado no PC: os testes do Tempra Link e a conferência pelo driver do CHIRP. A mensagem não foi vista numa falha de
verdade, e a causa da falha desse usuário ainda não se sabe. Entra no Tempra Link 1.2; o 1.1 do release não a tem.

## V4.3T — 27/11 — a velocidade do cabo no menu, a tela do remoto pelo Bluetooth e o nome BJ8300-TEMPRA

A v180 vira a **V4.3T**, a pedido do dono, depois de ele gravá-la e ver a tela do controle remoto pelo Bluetooth do PC.
Entram no release o **SYSTEM > CABLE SPEED** (v178), o nome **BJ8300-TEMPRA** no Bluetooth (v179) e a fila de saída do
BLE que leva a tela do remoto (v180), com o Tempra Link 1.1. O firmware é o da v180, que já tinha o nome da versão:
`firmware/releases/BJ8300_BANK_v4.3T.anc`, sha256 `eaba1c6a3d4a17ec3250b30ac45ca513d0870c0b899ea3a4afe3cea4780593ab`.

- **Tempra Link 1.1:** sai no release, como `TempraLink-BJ8300_v1.1.exe`. A `FAIXA` já ia da V3.8T à V4.3T desde a
  v178.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.3TEMPRA.py` (modelo `BJ8300_v4.3TEMPRA`), com o da V4.2T no
  `MODEL_COMPAT`; os `FIRMWARES` já iam até a V4.3T.
- **A documentação:** o README e a wiki passam à V4.3T. A página das funções do rádio ganha a tela do **SYSTEM > CABLE
  SPEED** (uma cena nova da prévia), e a de gravar e o manual do Tempra Link, o que fazer quando, com a V4.2T, o cabo
  não conversa (issues #1 e #3): gravar a V4.3T pelo BinTalk, que ela parte a 57600. O README mostra também o ROGER
  CUSTOM e o logo de abertura no Tempra Link, e as fotos do manual foram refeitas com a V4.3T e o Tempra Link 1.1.

Testado no PC: o build ("tudo certo", o mesmo sha da v180), os testes do firmware, os do driver do CHIRP e os do Tempra
Link. No rádio do dono, a v180 gravou, e a tela do controle remoto pelo Bluetooth do PC deu certo; o CABLE SPEED a
115200 e a 460800 e os cabos das issues #1 e #3 ainda não. Publicada no
[release V4.3T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T), com o Tempra Link, o
módulo do CHIRP, o gravador e o driver do cabo.

## v180 — 27/11 — a tela do controle remoto pelo Bluetooth (V4.3T em teste)

O dono gravou a v179 e ligou o controle remoto pelo Bluetooth no Tempra Link do PC: as teclas chegavam ao rádio, e a
tela não vinha. O desmontado mostrou por quê, e vale também para o celular: a tela pelo Bluetooth nunca chegou inteira
([seção 37](engenharia-reversa.md#37-o-cabo-do-tempra-link-o-bluetooth-e-o-espaço-para-o-controle-remoto-estudo-de-1711)).

- **A fila do Bluetooth:** o rádio manda pelo BLE por uma fila da biblioteca do chip, de 512 B, em que cada notificação
  ocupa o que leva e mais 6, e a que não cabe se perde, calada. A resposta e a tela saem de uma vez (27 notificações de
  até 20 B, 687 B na fila), e os 7 últimos pedaços, com as somas, nunca saíam. Muda um byte: o rádio passa à biblioteca
  o MTU 23 no lugar do 247, e a fila vai a 736 B, no mesmo buffer de 947. A imagem não cresce. A programação pelo
  Bluetooth, que nunca foi testada, passa a ir em pacotes de até 23 B.
- **A V4.3T:** segue em teste, agora com a v180. `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256
  `eaba1c6a3d4a17ec3250b30ac45ca513d0870c0b899ea3a4afe3cea4780593ab`, no lugar do da v179.
- **Tempra Link, no PC e no celular:** pelo Bluetooth, a tela seguinte só se pede depois de a anterior chegar, ou de 2 s
  sem ela; e, enquanto ela não chega, o quadro do PC vai só a cada 700 ms, o bastante para o vigia de 1 s do rádio,
  porque cada resposta entra na fila atrás da tela e tira lugar da seguinte. O Registro diz, ao fim de cada ligação,
  quantas telas chegaram inteiras e quantas estragadas. Pelo cabo nada muda.
- **Driver do CHIRP:** não usa o Bluetooth, e nada muda.

Testado no PC: o build ("tudo certo"; um byte a mais que a v179), com a conferência nova de que a resposta e a tela
cabem na fila, e o `tests/teste_bj8300.py`; o `compilar.bat` (todos os testes passaram), com o rádio simulado ganhando a
fila do Bluetooth: na de 512 B nenhuma tela chega inteira; na de 736 todas chegam, com uma tecla apertada no meio e
também numa ligação lenta (um pacote a cada 50 ms); e, sem o pedido de uma por vez, a ligação lenta enche a fila de
novo. E o APK do celular. No rádio do dono, gravada: o controle remoto pelo Bluetooth no Tempra Link do PC, com a tela,
"deu certo". O celular, e quão depressa a tela vem, ficaram sem registro. Antes, a v179: as teclas pelo Bluetooth, e a
tela não.

## v179 — 27/11 — o nome do Bluetooth: BJ8300-TEMPRA (V4.3T em teste)

Pedido do dono: o rádio anunciava `walkie-talkie`, o nome de fábrica, e a procura pelo Bluetooth listava junto os fones,
celulares e TVs em volta.

- **O nome:** `BJ8300-TEMPRA`, com as 13 letras do de fábrica. O anúncio, a resposta à procura e a cópia na RAM copiam
  13 bytes fixos da mesma cadeia, que se troca no lugar, sem código
  ([seção 37](engenharia-reversa.md#37-o-cabo-do-tempra-link-o-bluetooth-e-o-espaço-para-o-controle-remoto-estudo-de-1711)).
- **A V4.3T:** segue em teste, agora com a v179. `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256
  `fb53011d6dc5cf09b653bef9ad3f4cd84d347e51c4755ba77515adcf93619dfb`, no lugar do da v178.
- **Tempra Link, no PC e no celular:** a procura pelo Bluetooth mostra só os rádios que anunciam `BJ8300-TEMPRA`, pelo
  nome que veio no anúncio (no Android, o nome guardado do aparelho pode ser o de uma ligação de antes). Com um firmware
  de antes, o rádio não aparece, e o aviso diz para gravar a V4.3T pelo cabo; os rádios lembrados no celular seguem
  conectando pelo endereço. A `FAIXA` não muda.
- **Driver do CHIRP:** não usa o Bluetooth, e nada muda.

Testado no PC: o build ("tudo certo"; 12 bytes a mais que a v178, porque o hífen já estava no lugar), o `compilar.bat`
(todos os testes passaram) e o APK do celular. No rádio do dono: o `BJ8300-TEMPRA` na procura do PC, por onde o controle
remoto ligou (as teclas vieram, e a tela só com a v180); no celular, sem registro. Antes, a v178 no rádio do dono:
gravou, e o controle remoto funcionou pelo cabo e pelo Bluetooth, este sem a tela, que o Tempra Link do PC ainda não
pedia por ele.

## Tempra Link 1.1 — 27/11 — o Bluetooth do Windows, as faixas de versão nova e a velocidade do cabo (sem teste no rádio)

Das issues #1 e #3 do GitHub e de um erro que o dono achou no Tempra Link 1.0:

- **A escrita pelo Bluetooth no Windows:** a `WriteCharacteristic` do Delphi volta antes de mandar, e o valor era lido
  depois, quando já podia ser o do pedido seguinte; com mais de 20 B, o rádio recebia os pedidos embaralhados e recusava
  a cifra ("The radio did not accept the protocol's cipher", na issue #1). Agora cada escrita espera a confirmação dela
  (até 3 s) antes da próxima. No Android nada muda.
- **O erro ao escolher o Bluetooth:** a procura do Windows (o watcher do WinRT) roda numa thread sem o COM, e dava
  violação de acesso ao fechar a lista de portas. O programa agora liga o COM do processo (`CoIncrementMTAUsage`) ao
  abrir.
- **As faixas no alto da janela:** a do Tempra Link novo, no lugar da pergunta ao abrir (o botão pergunta e atualiza); a
  do firmware novo, depois de ler o rádio, quando o GitHub tem um TEMPRA mais novo que o dele (o botão leva à página
  Firmware); e a da velocidade do cabo, quando a V4.3T conversou abaixo de 460800: explica o SYSTEM > CABLE SPEED e diz
  para voltar à última velocidade que funcionou, com **Não mostrar mais**. O × esconde a faixa até fechar o programa.
- **"O rádio não respondeu"**, pelo cabo, ganha a dica de voltar o CABLE SPEED do rádio para a velocidade de antes.
- **A velocidade na janela:** o canto direito da barra de baixo mostra a velocidade em que o rádio respondeu na última
  conversa (`Cabo a 460800 bps`), ou `Bluetooth`. Fica vazio antes de ele responder e ao trocar a porta; lendo ou
  gravando, a barra de andamento o cobre.
- **O controle remoto que se reconecta:** depois de uma queda do USB, a porta reaberta voltava sempre a 460800, e com o
  CABLE SPEED em 115200 ou 57600 o remoto ficava em "Reconectando..." para sempre. Agora ele volta na velocidade em que
  o rádio falava e, sem resposta, tenta as outras, uma por vez: o CABLE SPEED trocado pelo próprio remoto reinicia o
  rádio na nova.
- **A tela do rádio no controle remoto pelo Bluetooth:** o Tempra Link do PC passa a pedi-la também por ele, como o
  app do celular: uma de cada vez, e nenhuma com o PTT apertado. Até aqui vinha só pelo cabo. Precisa da v180: até a
  v179, a fila do Bluetooth do rádio perdia o fim de toda tela.

Testado no PC: o `compilar.bat` (todos os testes passaram), as faixas numa cópia com valores forçados, a velocidade no
canto numa cópia com o texto forçado e a reconexão do remoto no rádio simulado (a queda nas três velocidades e a troca
de 115200 para 57600 e de 57600 para 460800; antes da correção, as quedas a 115200 e a 57600 não voltavam). O erro ao
escolher o Bluetooth foi reproduzido e corrigido num programa pequeno; a escrita pelo Bluetooth com o rádio, a faixa de
um Tempra Link novo publicado, a da velocidade e a reconexão do remoto com o rádio, ainda não. A tela pelo Bluetooth do
PC deu certo no rádio com a v180.

## v178 — 27/11 — SYSTEM > CABLE SPEED, a velocidade do cabo, e a V4.3T em teste (sem teste no rádio)

As issues #1 e #3 do GitHub: rádios que saíram do firmware de fábrica para a V4.2T funcionavam, mas nem o Tempra Link
nem o CHIRP conversavam pelo cabo, e nenhum byte voltava em nenhuma das três velocidades; o mesmo cabo funcionava a 57600
com o CPS de fábrica e a 115200 na gravação. A única coisa que só o cabo da V4.2T tinha era a UART a 460800 (v160).
Hipótese, sem prova no rádio deles.

- **O item SYSTEM > CABLE SPEED:** 57600, 115200 e 460800. O padrão é 57600, a velocidade de fábrica, e com ele a
  partida fica igual à de fábrica. Escolher outra grava e reinicia o rádio; escolher a mesma não reinicia. A troca é uma
  vez depois da partida, pela mesma sequência que a fábrica usa na entrada do modo UPDATE
  ([seção 45](engenharia-reversa.md#45-a-velocidade-do-cabo-system--cable-speed-v178-a-v43t)).
- **A V4.3T:** a v178 já sai com o nome dela, para virar a estável sem compilar de novo se passar nos testes do dono.
  `BJ8300_BANK.anc` (fora de `firmware/releases/`): sha256 `8ef7991299c49c44b46da7d194dce5ec3cd3cb910542f3203e99ccb880fcce85`.
- **Tempra Link e app do celular:** a `FAIXA` vai até a V4.3T, e o desenho da tela do remoto (`tempralink/tela`) foi
  recompilado com o item novo.
- **Driver do CHIRP:** os `FIRMWARES` vão até a V4.3T, e o módulo segue `bj8300_v4.2TEMPRA.py` até o release. Ele já
  tentava as três velocidades.
- **Os scripts do cabo** (`tools/cabo`) tentam as três velocidades, a partir de 57600.

Testado no PC: o build ("tudo certo", as pilhas iguais às de fábrica e a imagem do mesmo tamanho), os testes do firmware,
os do driver do CHIRP, os do desenho do remoto e os do Tempra Link. No rádio, ainda não: falta escolher 115200 e 460800 e
ver o Tempra Link conversar na velocidade escolhida, e conferir que o modo UPDATE e a luz por PWM seguem iguais.

## V4.2T — 20/11 — as memórias do rádio de AM, FM e SSB, a seta segurada no espectro e a etiqueta VFO

A v177 vira a **V4.2T**, a pedido do dono, no lugar da V4.1T, que não chegou a sair: entram no release as memórias do
rádio de AM, FM e SSB (v173 a v176), a seta segurada no espectro (v175) e a etiqueta VFO (v177). O firmware é o da v177
com o nome da versão: `firmware/releases/BJ8300_BANK_v4.2T.anc`, sha256 `4489d0e85f7c49dbf463aefdd11897924856c552ca30cb6377d23c720e13f5c1`.

- **Tempra Link e app do celular:** a `FAIXA` vai da V3.8T à V4.2T, e o desenho da tela do controle remoto
  (`tempralink/tela`, do `tela_pc.py`) foi recompilado com a tela nova: as pastas do menu do rádio e a etiqueta `VFO`.
  Os dois seguem na versão 1.0, que não chegou a sair.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.2TEMPRA.py` (modelo `BJ8300_v4.2TEMPRA`), com o da V4.1T no
  `MODEL_COMPAT`, e os `FIRMWARES` vão da V3.8T à V4.2T.
- **A documentação:** o README e a wiki passam à V4.2T, e a página das funções do rádio ganha o rádio de AM, FM e SSB: o
  modo frequência e o modo memória, a troca pelo MENU segurado, as duas pastas do menu e o SAVE, o DELETE e o NAME. No
  passo a passo da gravação, o README e a wiki dizem agora para aguardar o fim dela (uns 3 minutos, em média).
  As fotos do manual do Tempra Link, que mostram a versão do firmware, passaram à V4.2T logo depois do lançamento.

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware, os
do driver do CHIRP, os do desenho do remoto (100 telas iguais à prévia, pixel por pixel) e os do Tempra Link. Publicada
no [release V4.2T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.2T), com o Tempra Link, o
módulo do CHIRP, o gravador e o driver do cabo.

## v177 — 20/11 — a etiqueta VFO na tela do rádio

Testando a v176, o dono achou que o `NO STATION NAME` da tela do rádio, fora das memórias, parecia uma estação sem
nome. Das duas prévias, ele escolheu a etiqueta `VFO` no lugar do número da memória e `FREQUENCY MODE` ao lado: o mesmo
cartão da memória (`M003` e o nome), como o VFO da tela principal ([seção 44](engenharia-reversa.md#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)). A tela B ficou do mesmo
tamanho.

- `BJ8300_BANK.anc` da v177 com o nome da V4.1T (fora de `firmware/releases/`): sha256 `39e9ee97b7497e32665e023e04591563f580b1f9b45f20e461153e1346dc2ace`; com o nome da V4.2T,
  é o da release, acima.

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware e
o do desenho do remoto (100 telas iguais à prévia, pixel por pixel).

## v176 — 20/11 — o menu do rádio em duas pastas e o DELETE que apaga (sem teste no rádio)

Testando a v175, o dono achou o menu do rádio misturado e viu o DELETE apagar só o nome. Agora
([seção 44](engenharia-reversa.md#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)):

- **Duas pastas**, como no menu principal: a `RADIO FM` (ou a banda de agora) com os ajustes (MODE e, conforme a banda,
  BAND, STEP, BW, LNA e BFO) e a `CH MEMORY` com o NAME, o DELETE e o SAVE. ▲▼ trocam a pasta, o OK entra e o EXIT
  volta.
- **O DELETE apaga a memória.** Até a v175 ela seguia na lista, sem nome e com a frequência 0: a recontagem de fábrica
  nunca desliga o bit de uma memória.
- **O NAME mostra o nome da memória em uso** logo abaixo dele, sem abrir, como o CH NAME.
- **A troca de MODE com o menu aberto.** Pelo código, na v174 e na v175 ela levava o menu a uma tabela que já não
  existia, e o EXIT do menu do rádio seguia o caminho da saída do menu principal; as tabelas dos ajustes voltaram aos
  endereços de fábrica, onde o firmware as procura.
- **Navegar pelas memórias** já existia: na tela do rádio, o MENU segurado troca entre a frequência e as memórias, como o
  VFO/MR da tela principal, e as setas andam pelas salvas (mapeado, não testado).
- `BJ8300_BANK.anc` da v176 (fora de `firmware/releases/`): sha256 `53b96fefd5136bf6945903dcf80fd1f239dccc3c4cbb53cfc9d36faf13d30614`

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware (o
`teste_rx` agora imita a recontagem como ela é: sem a correção, falham o DELETE e o SAVE seguinte), as tabelas lidas
de volta da imagem e a entrada desmontada. No rádio, ainda não.

## v175 — 20/11 — a seta segurada no espectro (sem teste no rádio)

Segurando a seta no espectro, o rádio bipava várias vezes por segundo e a linha do limite ficava parada: só andava com
toques curtos. No UV-17L ela anda. Agora a seta segurada vale como a seta tocada dez vezes por segundo, de 1,5 s em
diante: a linha sobe ou desce 2 a cada vez, sem bipe, e, parada num sinal, a de baixo segue a busca, como o toque
([seção 11](engenharia-reversa.md#11-espectro)). Do fundo ao topo, uns 5,5 s.

- O toque curto continua como era, com o bipe.
- Para caber, quatro tabelas (as do passo do espectro e a do RX GAIN) mudaram de lugar na imagem, sem mudar nada no uso.
- `BJ8300_BANK.anc` da v175 (fora de `firmware/releases/`): sha256 `126af61ad415c5d5c07f2132bac7d96a1a7ab1dab01b234ee96241e25f78a7a4`

Testado no PC: o build ("tudo certo", a imagem do mesmo tamanho) e os testes do firmware, e o código gerado conferido
contra os casos das setas de fábrica. No rádio, ainda não.

## v173 e v174 — 20/11 — as memórias do rádio de AM, FM e SSB como os canais (sem teste no rádio)

O menu do rádio era confuso: o item de memória (`FMMEMCH`, `AMMEMCH`, `SSBMEMCH`) salvava, mas não apagava nem dava
nome (só pelo computador), e os nomes eram os de fábrica. Agora ele tem o **NAME**, o **DELETE** e o **SAVE** do CH
MEMORY, logo depois do MODE, com as mesmas telas e teclas, para ninguém precisar reaprender
([seção 44](engenharia-reversa.md#44-as-memórias-do-rádio-de-am-fm-e-ssb-como-os-canais-v173-e-v174)).

- **As listas:** o NAME e o DELETE mostram só as memórias salvas da banda (`01 - NOTICIAS`, ou a frequência quando não
  tem nome), e o SAVE só os números livres, com a memória em uso no meio. O LSB, o USB e o CW usam as do SSB. Sem
  nenhuma, `NO SAVED MEMORIES`; com as 15 usadas, `MEMORY FULL`.
- **O SAVE** guarda a frequência de agora (no SSB, a largura e o BFO também) e abre o editor do nome, com `FM 02`,
  `AM 03` ou `SSB 01` no título. O EXIT do editor volta à lista sem gravar; sem nome, a memória fica sem.
- **O DELETE** pergunta, e o OK apaga a frequência e o nome e segue na mais próxima, para apagar várias.
- **O NAME** abre o editor com o nome da memória; só espaços apagam o nome.
- **Nomes curtos:** MODE, BAND, STEP, BW, LNA e BFO no lugar de Modulation, Work Band, Frequency Step e Bandwidth.
- **Onde mora:** a memória e o nome nos mesmos lugares em que o driver do CHIRP e o Tempra Link os gravam, que não
  mudam. Para trocar um nome, o setor dos nomes passa pelo `0xDB000`, que estava livre.
- **O espaço (v173):** as cinco rotinas de fábrica que desenham o rádio foram trocadas inteiras pelas da tela B, e os
  corpos delas (1366 B) viraram espaço de código; a v174 usou quase tudo.
- `BJ8300_BANK.anc` da v174 (fora de `firmware/releases/`): sha256 `2b62f73135ede07b307a0265781b306fe8a99d92ecf42ed92fb55ba89e19d4fc`

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware e
as três listas nas três bandas, com o chip e as rotinas de fábrica imitados (o `teste_rx.py`, seção 13). No rádio,
ainda não.

## Tempra Link — 20/11 — a gravação por setor inteiro e a página do rádio de AM, FM e SSB

- **A gravação estragava canais (o Tempra Link 1.0, ainda não lançado).** O rádio só apaga um setor de 4 KB do chip
  quando o bloco gravado pelo cabo começa nele (`0x01E43A68`); os outros blocos ele grava por cima, e a flash, sem
  apagar, só zera bits. O Tempra Link gravava só os blocos de 64 B que mudaram: um canal no começo de um setor apagava
  os outros do setor, e um no meio saía misturado com o velho ("ABC" virando "ABD" ficava "AB@"). Agora um setor das
  áreas de fábrica em que algo mudou vai inteiro, do começo, como o driver do CHIRP grava. O simulador dos testes
  gravava como RAM e o teste só olhava os canais mudados; agora ele grava como o rádio, e o teste confere o rádio
  inteiro, byte a byte, depois da gravação. Pelo desmontado e pelo simulador; no rádio, ainda não.
- **A página Rádio AM/FM/SSB** (no Windows e no celular): as 15 memórias de cada modo, com a frequência, o nome e, no
  SSB, a largura e o BFO, como os canais (só as salvas, Mostrar as vazias, uma vazia nasce pela frequência, Apagar). O
  cabo traz o bloco do rádio da RAM em `0xB000`, `0xB040` e `0xB080` (153 B; o `0xB080` só tem 25 e é o que manda o
  rádio guardar o bloco, então vai por último), e os nomes vêm do setor `0xC000`. Apagar é o que o driver do CHIRP
  faz: a frequência 0 (no SSB, os 5 B) e o nome em `FF`. Os testes conferem a leitura e a gravação pelo driver.

## V4.1T — 20/11 — a V4.0T com a linha do espectro corrigida (nunca lançada: virou a V4.2T)

A v172 vira a **V4.1T**, a pedido do dono, no lugar da V4.0T, que não chegou a sair: entre a preparação dela e o
lançamento, um usuário achou o defeito da linha do espectro, e a correção (a v172, abaixo) entra no release. O firmware
é o da v172 com o nome da versão: `firmware/releases/BJ8300_BANK_v4.1T.anc`, sha256 `d3d6eb3c77df8df2f892779f2a7897cb133562303b46e99944c92a66649d8084`.

- **Tempra Link e app do celular:** a `FAIXA` vai da V3.8T à V4.1T. Os dois continuam na versão 1.0, que não chegou a
  sair.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.1TEMPRA.py` (modelo `BJ8300_v4.1TEMPRA`), com o da V4.0T no
  `MODEL_COMPAT`, e os `FIRMWARES` vão da V3.8T à V4.1T.
- **A documentação:** o README, a wiki, o manual e as fotos do Tempra Link passam à V4.1T.

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware,
os do driver do CHIRP e os do Tempra Link. No rádio, ainda não.

## v172 — 20/11 — a linha do espectro sobe sempre e volta ao padrão na entrada (sem teste no rádio)

Um usuário desceu a linha do limite do espectro até o fundo e ela não subiu mais, nem desligando o rádio. Com a linha
no fundo, a busca para em todo ponto, e da v19 à v171 as setas, com a busca parada, só a continuavam: ela andava um
ponto, parava de novo, e a linha nunca mudava. E a configuração do espectro mora no chip de dados, que gravar firmware
não toca: a linha voltava sempre no fundo ([seção 11](engenharia-reversa.md#11-espectro)).

- **A seta de cima** sobe a linha em qualquer estado, como a de fábrica; com a busca parada, ela retoma sozinha quando
  o sinal fica abaixo da linha. **A de baixo**, com a busca parada, continua a busca, como desde a v19.
- **A entrada do espectro** põe a linha no padrão de fábrica (−60, na unidade do medidor, entre −130 e −20).

No firmware de fábrica, pelo código, a seta de cima sobe a linha 2 por toque (do fundo ao padrão são 35 toques); o
relato de que ela também ficou presa lá, e de que só voltou depois de gravar a V3.2T e a V3.7T, não se explica pelo
código e não foi reproduzido.

- `BJ8300_BANK.anc` da v172 (fora de `firmware/releases/`): sha256 `e49b8a54ffd4bcb5f697f83424f9e5d79c0d37757007ddaad4f683bec16dfdd8`

Testado no PC: o build ("tudo certo", a imagem do mesmo tamanho, o SCRAMBLE morto com 20 de 20 bytes) e os testes do
firmware. No rádio, ainda não.

## V4.0T — 20/11 — o Tempra Link, o controle remoto, o ROGER CUSTOM e a busca mais rápida (nunca lançada: virou a V4.1T)

A v171 vira a **V4.0T**, a pedido do dono, com o primeiro release do **Tempra Link** do Windows. O firmware é o da v171
com o nome da versão no `firmware/src/versao.h` (o item VERSION a mostra e o cabo a responde):
`firmware/releases/BJ8300_BANK_v4.0T.anc`, sha256 `caa0e07ccbe571d5b6cbfbb44654d93fec18959d435aa7930a8efb6aa301ef5e`. O que a V3.7T não tinha está nas
entradas de baixo, da v155 à v171. A V3.8T, o nome que a v170 e a v171 mostravam, não sai como release; o Tempra Link e o
driver do CHIRP continuam trabalhando com ela.

- **Tempra Link 1.0** (`TempraLink-BJ8300_v1.0.exe` no release): a `FAIXA` vai da V3.8T à V4.0T. O título do editor do
  ROGER CUSTOM, em inglês, encurtou: o fim dele ficava cortado. O teste que confere a `FAIXA.Maxima` contra o `versao.h`
  lia uma variável local chamada `Faixa`, que no Delphi esconde a constante `FAIXA` (maiúsculas não contam), e passava
  por coincidência; a variável mudou de nome, e o teste agora confere a constante.
- **App do celular 1.0** (versionCode 2): a versão no projeto e na tela Sobre. O APK ainda não sai no release.
- **Driver do CHIRP:** o módulo passa a `bj8300_v4.0TEMPRA.py` (modelo `BJ8300_v4.0TEMPRA`), com o `BJ8300_v3.7TEMPRA`
  no `MODEL_COMPAT`, e os `FIRMWARES` vão da V3.8T à V4.0T.
- **A documentação:** o README ficou curto e direto, a pedido do dono: a doação no alto, as telas do rádio e do Tempra
  Link, os dois caminhos para sair do firmware de fábrica (o Tempra Link, automático, e o BinTalk) e um bloco que leva
  à documentação completa, que foi para a **wiki** em [docs/wiki](wiki/README.md): as funções do rádio, a gravação, o
  CHIRP, as versões, o desenvolvimento e o manual do Tempra Link, com as telas, em português e em inglês. Duas telas
  novas da prévia, o ROGER CUSTOM e o THRESHOLD. As fotos do manual saíram de uma cópia do programa ligada ao rádio simulado dos testes, numa porta COM3 de mentira, e
  a um GitHub local com o release como ele vai sair: são as telas do próprio programa, sem rádio de verdade.

Testado no PC: o build ("tudo certo", a pilha igual à de fábrica e a imagem do mesmo tamanho), os testes do firmware, os
do driver do CHIRP, os do Tempra Link (o `.anc` da V4.0T se confere no gravador, com a versão) e o app do celular
compilado para o PC. No rádio, a gravação pelo Tempra Link já foi feita (a v169, no registro do dono de 19/11), e o dono
usa a v170; a v171 e a V4.0T ainda não foram gravadas.

## Tempra Link — 19/11 — a gravação em destaque e sem espera à toa, e o GitHub que ainda não tem o firmware

- **A gravação em destaque:** enquanto o firmware grava, a barra de baixo fica vermelha, com o texto claro e uma roda
  que gira o tempo todo, porque a barra de andamento chega a parar por uns segundos (a ida do programa de gravação ao
  rádio, a 10000 bauds, levou 29 s na gravação da V3.7T). As frases do registro dizem o que acontece em palavras simples
  ("Mandando ao rádio o programa que grava o firmware...") e lembram de não desligar o rádio nem tirar o cabo.
- **Sem espera à toa:** o gravador só lê a serial quando falta byte do pedido do rádio. Antes, com o pedido já inteiro na
  memória, cada passo do processamento esperava os 20 ms da leitura, umas três vezes por pedido, com o rádio parado
  esperando a resposta ([seção 42](engenharia-reversa.md#42-a-gravação-do-firmware-pelo-cabo-o-protocolo-do-bintalk)).
  No rádio simulado dos testes, as leituras vazias de uma gravação foram de 26 a 0; quanto encurta a gravação de verdade
  (2 min 08 s depois do carregador, na V3.7T) ainda não foi medido.
- **O GitHub sem o firmware da faixa:** a página Firmware e o registro dizem por quê ("O GitHub ainda não tem o firmware
  com que este Tempra Link trabalha (V3.8T): o mais novo de lá é a V3.7T."), no lugar de "não há firmware".
- **Os avisos da recusa numa caixa:** os que não perguntam nada (o erro do GitHub, o Tempra Link mais novo, o Verificar)
  iam só para a barra de baixo, que mostra uma linha, e a segunda parte deles não aparecia.

Testado no PC: os testes do programa, com a prova nova de que o gravador não espera à toa, e, numa cópia do programa que
liga o destaque sozinho, a barra vermelha e a roda girando na tela (em 20 de 20 cópias da tela; sem o desenho fora da
tela, a roda piscava e aparecia em 14). No rádio, nada ainda.

## v171 — 19/11 — o VERSION abre com o firmware e o hardware (sem teste no rádio)

O SYSTEM > VERSION abria vazio desde a v55, e o firmware e o hardware só apareciam depois de uma seta. Com o item aberto,
o motor de menus desenha as linhas a partir do valor do item, e o gancho que abre o VERSION não o punha: o motor partia
do número do item na pasta (4, o 5º do SYSTEM), além das duas linhas dele. Agora o gancho zera o valor antes de
desenhar, como a seta fazia ([seção 21](engenharia-reversa.md#21-o-menu-em-pastas-v53-a-v57)). O item continua mostrando
a V3.8T: nada muda no que o firmware guarda ou responde, e o Tempra Link e o driver do CHIRP ficam como estão.

- `BJ8300_BANK.anc` da v171 (fora de `firmware/releases/`): sha256 `953d1bf51d72a258e23bee7c54d4003996a2e4c30a364ab1cbbd001b0395a644`

Testado no PC: o build ("tudo certo", 4 bytes a mais no gancho do OK) e os testes do firmware. No rádio, ainda não.

## Tempra Link — 19/11 — os avisos de quando o GitHub não responde e de quando o rádio não responde

- Com um firmware de fora da faixa e a procura no GitHub com erro (sem internet, ou o GitHub recusando), a caixa da
  recusa diz o erro e sugere o Verificar ou o arquivo da página Firmware, em vez de dizer que no GitHub não há firmware
  com que ele trabalhe.
- O rádio que não respondeu ao Verificar aparece na página Firmware como "não respondeu (...)", sem o ", com que este
  Tempra Link não trabalha" que vinha emendado.

Testado no PC: os testes do programa. As duas mensagens só aparecem conversando com um rádio pelo cabo, e não foram
vistas na tela.

## Tempra Link — 19/11 — a versão do rádio, a atualização sozinha e os rádios lembrados (sem teste no rádio)

- **A versão do rádio:** cada sessão, pelo cabo ou pelo Bluetooth, lê a versão do firmware e a confere contra a faixa
  do programa (`Compatibilidade.pas` e a `FAIXA` do `CaboBJ.pas`, hoje só a V3.8T). Com o de fábrica, com um TEMPRA de
  antes da v170 ou com uma versão de fora, ele não lê nem grava nada e oferece o certo: baixar do GitHub e gravar o
  firmware mais novo da faixa ou, quando o rádio é mais novo que o programa, o Tempra Link novo. O controle remoto
  confere antes do primeiro quadro, e os textos de "V3.7T ou mais novo" saíram.
- **A atualização do programa:** ao abrir, ele lê a lista de releases do GitHub (o firmware e o programa, com a versão
  no nome do arquivo: `TempraLink-BJ8300_v1.1.exe`) e, com um Tempra Link mais novo, pergunta se atualiza: baixa,
  confere pelo SHA-256, põe o novo no lugar do que está aberto e o abre. Também pelo botão da página Firmware.
- **O app do celular:** com um firmware com que não trabalha, ele só avisa e abre a página de releases (o celular não
  grava firmware). A primeira tela lembra os rádios já usados, com um apelido para cada e o Esquecer, e um toque num
  deles conecta por uma procura que para assim que ele aparece.

Testado no PC: os testes do programa (o rádio simulado com e sem a versão, o de fábrica, o antigo e o mais novo, a
lista de releases, a troca do programa numa pasta de teste e o Windows renomeando o programa aberto), e o APK
compilado e instalado no celular. No rádio, nada ainda.

## Driver do CHIRP — 19/11 — só as versões que ele conhece

O driver lê a versão do rádio (da v170 em diante ele a responde) e só trabalha com as da faixa dele, `FIRMWARES`, hoje
só a V3.8T: com um TEMPRA que não diz a versão, com um mais velho ou com um mais novo, ele recusa antes de gravar,
dizendo o motivo. A recusa do firmware de fábrica continua. O `tests/teste_clonagem.py` confere a recusa no download e
no upload, e que nada foi gravado. O módulo segue com o nome `bj8300_v3.7TEMPRA.py` até a release da V3.8T.

## v170 — 19/11 — o firmware diz a versão (sem teste no rádio)

A leitura estendida de `0x3F0000` responde `TEMPRA V3.8T`, para o Tempra Link e o driver do CHIRP saberem com qual
firmware falam ([seção 43](engenharia-reversa.md#43-a-versão-pelo-cabo-e-a-compatibilidade-v170)). A versão passa a morar no `firmware/src/versao.h`, e o item VERSION mostra a
V3.8T, a próxima release. O resto é a v169.

- `BJ8300_BANK.anc` da v170 (fora de `firmware/releases/`): sha256 `4e6a9a9568fb5e05d023deb67ad3a9698c8b79e958ae25c112b0ed99b0053ce3`

## Tempra Link — 19/11 — a gravação do firmware, o release mais novo e a volta ao de fábrica (sem teste no rádio)

O protocolo está na [seção 42](engenharia-reversa.md#42-a-gravação-do-firmware-pelo-cabo-o-protocolo-do-bintalk) da
engenharia reversa.

- **A página Firmware grava o `.anc`** pelo cabo, com o rádio no modo UPDATE (PTT2 + atalho), pelo mesmo protocolo do
  BinTe ANC Bootloader (BinTalk V1.1), lido no CIL dele: as mesmas velocidades, os mesmos pacotes, as 5 repetições de
  2 s. A janela não fecha enquanto grava, e o Cancelar só vale antes de o rádio responder.
- **O arquivo se confere inteiro antes de gravar:** o tamanho, a camada KDH, os CRCs do cabeçalho, da tabela e de cada
  entrada (as do SFC decifradas com a chave do chip), a marca do hardware do BJ-8300 e a versão. O que não passa não vai
  para o rádio; o de fábrica (V0.12) passa igual.
- **O release mais novo do GitHub,** procurado sozinho ao abrir o programa, e o botão **Baixar e gravar**: o download
  se confere pelo tamanho e pelo SHA-256 do GitHub, e depois pela conferência do `.anc`. **Voltar ao de fábrica** usa o
  `firmware/original/BJ8300_V0.12.anc` ao lado do programa ou o baixa do repositório, conferido pelo SHA-256 fixo.
- **O firmware do rádio:** em qualquer conversa pelo cabo (e no botão Verificar), o programa diz se o rádio está com o
  de fábrica ou com o TEMPRA, e a faixa da versão pela velocidade do cabo.

Testado no PC: os pacotes contra os do próprio BinTalk, a gravação inteira contra um rádio simulado no modo UPDATE
(com as falhas), a conferência dos dois `.anc`, e o release e os downloads contra o GitHub de verdade. A gravação num
rádio ainda não foi testada.

## Tempra Link — 19/11 — a tela do remoto com o retrato da v168

- A tela do controle remoto acompanha o retrato da v168 (o número do canal na busca; versão 141), no Windows e no
  celular. Com um firmware de outra rodada, o programa avisa que não conhece a tela dele.

## v168 e v169 — 19/11 — a busca que para no sinal, o número do canal na busca e o asterisco curto (sem release)

O que o firmware mostrou está na [seção 41](engenharia-reversa.md#41-a-espera-por-canal-o-número-do-canal-na-busca-e-o-asterisco-curto-v168-e-v169)
da engenharia reversa.

- **v168:** a v167 tirou a espera de cada canal, e a busca deixava o canal na primeira medida, antes de o squelch
  abrir: no rádio, não parava nem num sinal S9+60 ao lado, e andava uns dois canais para cada um do UV-17L. Agora cada
  canal fica pelo menos 100 ms, medidos no relógio de milissegundos do rádio, com as medidas e as quatro confirmações
  de fábrica no meio. Na busca em canal, o número acompanha o canal visitado (ficava o de partida, desde a tela nova).
  E o `*` curto para a busca, como o `#` curto (que já parava) e o `*` longo. No rádio: parou no sinal, o número anda,
  e do canal 003 o BJ foi ao 022 no tempo em que o UV-17L foi ao 033.
- **v169:** a espera vai a 60 ms, a do UV-17L. Só compilada e testada no PC.

Build deste commit (a v169): sha256 `886568ad…`, sem release; a v168 deu `ac11afa2…`. O `build.sh` dá "tudo certo",
com a pilha igual à de fábrica e a imagem do mesmo tamanho. Testes: o novo `tests/teste_busca.py` e os de sempre.

## Tempra Link — 18/11 — o app do celular, o THRESHOLD e o PTT que não derruba o remoto

- **O app do celular** (Android, `tempralink/celular`): a primeira tela procura o rádio pelo Bluetooth (ou abre a
  demonstração, com um BJ-8300 simulado), e depois vêm quatro abas: **Rádio** (o controle remoto, com a tela do rádio e
  a chave Tela do rádio), **Canais** (os canais e os bancos), **Ajustes** (as pastas do menu, os textos, os VFOs, os
  códigos DTMF e o ROGER CUSTOM) e **Mais** (ler, gravar, desfazer, os backups, o aviso de recepção, trocar de rádio e
  o registro). As unidades da memória, do menu, do remoto, do Bluetooth e do ROGER são as do programa do Windows, e a
  tela do rádio é a `libtelabj.so`, agora alinhada em 16 KB (o Android 15 em diante avisava que o app não era
  compatível). O `compilar.ps1` compila sem a IDE e instala pelo adb; com `-Windows`, sai para o PC, para testar as
  telas com o rádio simulado.
- **O THRESHOLD** na pasta SCAN dos ajustes, de S1 a S9, no Windows e no celular (o menu sai do driver do CHIRP).
- **O PTT no controle remoto:** com o PTT apertado, o rádio calado não derruba mais o remoto (a conta recomeça quando
  ele solta), e o celular não pede a tela durante o TX. Quem derrubava a ligação era o firmware (v166).
- **A tela do remoto** acompanha o retrato da v167; com um firmware de outra rodada, o programa avisa que não conhece a
  tela dele.

No rádio: o controle remoto pelo Bluetooth do celular funcionou, e o PTT derrubava a ligação (até a v165). A leitura,
a gravação e o aviso pelo Bluetooth, e o remoto com a v166 e a v167, ainda não foram testados.

## Driver do CHIRP — 18/11 — o THRESHOLD

- O **Scan threshold** (S1 a S9) logo depois do Scan Resume Method, no byte `0x9022` (`0xD0` + a opção; firmware v167
  ou mais novo). Sem a marca, S1, como no rádio. O `tests/teste_chirp_real.py` confere a leitura, a gravação e o
  lugar na página.

## v166 e v167 — 18/11 — o Bluetooth que fica no TX, a busca no compasso do UV-17L e o THRESHOLD (sem release; sem teste no rádio)

O que o firmware mostrou está na [seção 40](engenharia-reversa.md#40-o-bluetooth-no-tx-a-busca-no-compasso-do-uv-17l-e-o-threshold-v166-e-v167)
da engenharia reversa.

- **v166:** o início da TX desligava o Bluetooth do rádio (com o BLUETOOTH em ON), e o fim o religava: o celular
  perdia o controle remoto a cada PTT, do rádio ou do app, e o PTT do app durava 1 s. Agora, com uma ligação aberta, o
  Bluetooth fica; sem ligação, como de fábrica. O código não diz por que a fábrica o desliga: falta ouvir, num segundo
  rádio, se o TX com ele ligado tem ruído.
- **v167 (contém a v166):** a busca (o SCAN, nos canais e no VFO) passa de 3 a 5 canais por segundo para um a cada
  50 ms, como a do UV-17L (60 ms): a tarefa da busca roda duas vezes a cada 100 ms, e cada canal novo não espera mais
  dois tiques de 100 ms. E o **THRESHOLD** na pasta SCAN, logo depois do SCAN RESUME, de S1 a S9: na busca, o canal
  que abre o squelch abaixo do S escolhido é pulado; S1 é como antes. Parada num sinal, a retomada segue com o
  squelch. O retrato da tela muda de versão (o menu mudou): o controle remoto pede o Tempra Link desta rodada.

Build deste commit (a v167): sha256 `913e0ed3…`, sem release; a v166 sozinha deu `3826916f…`. O `build.sh` dá "tudo
certo", com a pilha igual à de fábrica e a imagem do mesmo tamanho. Testes: o `tests/teste_remoto.py` (58
conferências, com as duas do `ble_tx`) e os de sempre. Nenhuma das duas foi gravada no rádio ainda.

## Tempra Link — 18/11 — a tela do remoto desenhada no PC, o ROGER CUSTOM, a chave da tela e o remoto que se reconecta

- **A tela do controle remoto** vem do retrato (o firmware da mesma rodada) e se desenha com o código da tela do
  firmware, embutido no programa (`tempralink/tela`, compilado pelo `firmware/previa/tela_pc.py` com o zig). O visor só
  repinta quando a tela muda, e sem apagar antes (piscava a cada retrato).
- **O ROGER CUSTOM** na pasta TX dos ajustes, com o editor do Tempra Link do UV-17L: o piano, a linha do tempo, os
  modelos e a importação de MIDI e de som. As notas vão para o setor `0xDA000` (v164 ou mais novo); com um firmware de
  antes, o programa avisa que o rádio não as guardou. Os backups de antes abrem sem notas.
- **A chave "Tela do rádio"** (Acesa/Apagada) no controle remoto, no lugar da caixa de marcar da v164: apaga a tela do
  rádio, para poupar a bateria, e volta sozinha a Acesa quando uma tecla do rádio a acende (v165).
- **O remoto se reconecta sozinho:** depois de falar com o rádio, a ligação que cai (o RF do PTT pode derrubar o USB
  do cabo, que volta como outro aparelho) se refaz a cada segundo, pela mesma porta ou pelo cabo CH340 que aparecer,
  até o Desconectar. Antes, só fechando o programa.
- **O começo do app do celular** (`tempralink/celular`, ainda sem projeto): a tela do remoto em FMX; o `Idioma`, o
  `Logo` (com o `LogoFormato`) e o `Bluetooth` passaram a servir aos dois.

No rádio: a tela do remoto até a v163 (aprovada) e a tela apagada da v164; a chave, a reconexão (v165) e o ROGER CUSTOM
só no simulador e no PC.

## Driver do CHIRP — 18/11 — o ROGER CUSTOM

- O ROGER ganha o CUSTOM (o valor 5, nos mesmos 3 bits do roger). As notas, o CHIRP não edita: quem as grava é o
  Tempra Link. O `tests/teste_chirp_real.py` confere que o 5 abre como CUSTOM e que cada opção grava o valor do rádio.

## v162 a v165 — 18/11 — a tela do rádio desenhada no PC, a tela apagada pelo remoto e o ROGER CUSTOM (sem release; a v165 sem teste no rádio)

O remoto da seção 38 troca o espelho pelo retrato da tela, e a rodada traz o ROGER CUSTOM do UV-17L. O que o firmware
mostrou está na [seção 39](engenharia-reversa.md#39-o-retrato-da-tela-a-tela-apagada-o-roger-custom-e-as-rotinas-mortas-do-menu-v162-a-v165)
da engenharia reversa.

- **v162:** o espelho sai; com a tela pedida, o rádio manda o retrato dela (uns 500 B: o que a tela lê da RAM e da
  flash), e o PC a desenha com o mesmo código da tela (`tela.c` e `telas.c`, compilados para o PC). O retrato sai do
  laço do sinal, e não da leitura de tecla, que também roda no fundo do Morse sem pilha para ele. No rádio, o visor
  piscava e o menu saía sem as pastas.
- **v163:** o retrato leva o endereço da tabela do menu, que muda a cada compilação (o PC comparava com o da prévia e
  desenhava o menu de fábrica). No rádio, aprovada ("muito rápido e responsivo").
- **v164:** a tela apagada pelo remoto (o LED em 0% pelo PWM, com a luz acesa para o firmware: as teclas do PC valem de
  primeira, e uma tecla do rádio a acende pelo tempo do ABR) e o ROGER CUSTOM, como o do UV-17L (até 32 notas e 3 s,
  num setor do chip de dados que o Tempra Link grava). Para caber, as rotinas de fábrica dos itens que saíram do menu
  (782 B, sem chamador desde a v43) passaram a receber código. No rádio, a tela apagou, mas depois de uma tecla do
  rádio o pedido de novo não a apagava mais.
- **v165:** o pedido novo apaga na hora, e a resposta diz ao PC que uma tecla do rádio acendeu a tela. Só compilada e
  testada no PC.

Build deste commit (a v165): sha256 `250bc3dc…`, sem release. O `build.sh` dá "tudo certo", com a pilha igual à de
fábrica e a imagem do mesmo tamanho. Testes: o `tests/teste_remoto.py` (56 conferências), os novos
`tests/teste_tela_pc.py` (o desenho do PC contra a prévia) e `tests/teste_roger.py` (o `roger_custom` do próprio
`bancos.c` sobre um chip imitado) e os de sempre.

## Tempra Link e driver do CHIRP — 18/11 — o controle remoto, o cabo a 460800 e as listas SIM/NÃO

O Tempra Link do BJ acompanha a rodada da v156 à v161, num commit com o driver do CHIRP, porque os testes do programa
conferem as velocidades do cabo dele contra as do driver.

- **O controle remoto** (página nova; o `Remoto.pas`, sem nada de janela, serve também ao app de Android): o teclado do
  rádio, com o toque longo segurando, e o PTT; pelo cabo, a tela do rádio ao vivo; pelo Bluetooth, o estado. A tela
  inteira vem por fatias, do tamanho que a imagem que se tem diz que cabe, a começar pela linha seguinte à última que
  chegou antes da perda; a fatia sem nenhuma linha (a TX, uma digitação) se pede de novo sem se partir. Um clique fica
  no rádio pelo menos 150 ms, e com uma tecla ou o PTT apertados, e 200 ms depois, nenhuma fatia vai (o redesenho
  deixava o rádio sem ler o teclado, e cliques se perdiam). Precisa da v159 ou mais nova.
- **O cabo a 460800**, com volta a 115200 (v157 a v159) e a 57600 (o de fábrica e o TEMPRA até a v156), na leitura, no
  remoto e no driver do CHIRP. O primeiro Tempra Link abria a 115200, copiado do UV, e nunca falava com o rádio.
- **As listas.** A caixa de escolha fica do tamanho da coluna (abria com pelo menos 120 pixels), e só a parte que abre
  cresce até a opção mais comprida; o BCL, a varredura e o banco ligado viram uma lista SIM/NÃO, como os outros campos
  (antes "Sim" ou vazio, trocados pela barra de espaço). O mesmo no Tempra Link do UV-17L.

No rádio: a leitura e o remoto até a v160, com a tela lenta e cliques perdidos, o que esta rodada corrige; as
correções desta rodada (e as listas) só no simulador e no PC.

## v156 a v161 — 18/11 — o controle remoto pelo cabo (sem release; a v161 sem teste no rádio)

O controle remoto que a seção 37 estudou: as teclas, o PTT, um estado de 9 bytes (quem o medidor mede, o S-meter, a
tensão) e o espelho da tela, pelo cabo e pelo Bluetooth (este sem o espelho). O que o firmware mostrou está na
[seção 38](engenharia-reversa.md#38-o-controle-remoto-v156-a-v161) da engenharia reversa.

- **v156:** o `remoto.c` inteiro na faixa livre, com dez rotinas do `mensagem.c` levadas sem mudança para trechos de
  fábrica mortos (`mortos11` a `mortos20`); o `pilha.py` passou a contar o `{rets, r5, r4}`, que dava 0 (a v155 já
  passava 32 B da pilha de fábrica, e a tela B foi enxugada até 740/620/696). No rádio, o Tempra Link (a 115200,
  copiado do UV) não falava com o rádio a 57600, e os quadros do PC apertavam o PTT: o PA12 é o fio do RX da serial.
- **v157:** a serial do cabo a 115200 desde a partida; com o remoto ligado pelo cabo, o PTT é só o do quadro. No
  rádio, leu e as teclas chegaram; o espelho travava, e só o alto da tela chegava.
- **v158:** o espelho não espera mais (a saída da UART não anda enquanto a tela se desenha), e a tela inteira vem por
  fatias de uma árvore das linhas. No rádio, as teclas ficaram rápidas e a tela, lenta; as medidas estão na seção 38.
- **v159:** a marca da perda de fora das fatias, que só a resposta limpa (a fatia seguinte a apagava), o carimbo do
  vigia em 5 bits e o lado em bits crus, com a letra calculada no PC.
- **v160:** a serial do cabo a 460800. No rádio, funcionou.
- **v161:** a luz não apaga com o remoto ligado (apagada, a primeira tecla só a acendia) e a fatia não se redesenha no
  meio de uma digitação (a digitação sumia do visor). Só compilada e testada no PC.

Build deste commit (a v161): sha256 `be68d671…`, sem release. O `build.sh` dá "tudo certo", com a pilha igual à de
fábrica e a imagem do mesmo tamanho. Testes: o novo `tests/teste_remoto.py` (44 conferências, com o espelho
decodificado por um leitor escrito à parte) e os de sempre.

## Tempra Link do BJ-8300 — 17/11 — o rádio pelo PC (sem teste no rádio)

O Tempra Link do Baofeng UV-17L ganhou o irmão daqui, a pedido do dono: um programa separado, neste repositório, para
ninguém usar o de um rádio no outro (`tempralink/`, e o `TempraLink-BJ8300.exe` na raiz).

- **O protocolo** (`CaboBJ.pas`) é o de fábrica que o CHIRP usa, com o estendido do TEMPRA. A sessão confere a
  identificação e o firmware TEMPRA antes de tudo, e fecha com o `E` também quando o rádio é de fábrica.
- **A memória** (`BJ8300.pas`) segue as áreas do driver do CHIRP: os canais, os VFOs, os ajustes, o DTMF, o FM, o modo,
  a calibração (só no backup) e os setores do TEMPRA (os bancos, o WATCH, o VFO C, o Morse e o APRS). Um registro que
  não confere vale como o rádio o lê (zerado com a assinatura, e o VFO C como cópia do B). Antes de gravar, as regras
  do `sync_out` do driver: sem zonas, sem TRIPLE WATCH no SINGLE e sem banco ligado vazio.
- **Os ajustes** vêm do `tempralink/menu-bj8300.txt`, que o `tempralink/gera_menu.py` tira do driver do CHIRP: aplica
  cada opção e anota os bits que mudam, com a marca dos bytes de áudio (EXPANDER, EQ, NOISE GATE, MODEM GAIN), o byte
  inteiro onde o driver grava o byte inteiro, e o valor que o rádio mostra quando o byte não bate com nenhum. O MIC GAIN
  entra na ordem da calibração de cada rádio (`0xF210`), como no menu.
- **Os testes** (`tempralink/testes/`) montam um BJ pelo driver do CHIRP (`fixtures.py`), leem pelo rádio simulado e
  conferem 137 linhas contra o que o driver lê; depois gravam mudanças, e o driver confere o resultado. Também: o
  firmware de fábrica, o rádio mudo, o rádio que mudou desde a leitura, o firmware que confirma e não guarda, o VFO C
  com o C no lado B, os registros apagados, o backup, o CSV e o logo.
- **O logo** se lê; gravar, a V3.7T não grava (o estendido só aceita `0xC1000..0xD5FFF`), e o programa avisa.
- **O Bluetooth** vai experimental: pela leitura do firmware (seção 37 da engenharia reversa), o BLE entrega os bytes
  ao mesmo buffer do cabo, pela característica FFE1.

Nada disto foi testado no rádio ainda.

## v155 — 08/11 — o SCR em todas as frequências do scramble (commitada antes do teste)

O UV-17L ganhou a etiqueta SCR do scramble, e a comparação mostrou um defeito aqui. A rotina de fábrica `0x01E39184` copia o scramble do
lado (`b[0x15E2C]`, o nibble inteiro) para o `+14` do registro da tela, e o desenho de fábrica testa `& 3` (`0x01E3B52A`), que bastava
para o OFF/ON. A tela B herdou o `& 3`, e desde a v25, com as oito frequências, o SCR sumia nos valores 4 (2800 Hz) e 8 (3300 Hz). Agora
ela testa o byte inteiro. O `+14` já vem zerado na faixa aérea, e ali o SCR continua de fora. O [mapa da tela](mapa-da-tela.md) deixa de
dar o SCR como "significado sem prova".

Compilada e conferida pelo `build.sh` ("tudo certo"), mas ainda não gravada no rádio. Build deste commit: sha256 `d841ac41…`, sem release.

## V3.7T — 07/11 — a tela MESSAGES do Morse, o SENDING, o PF3 LONG e a lanterna de tela

A v154 virou a **V3.7T**, a pedido do dono, sem outro build: `firmware/releases/BJ8300_BANK_v3.7T.anc` (sha256 `fc0890e4…`), gravada e
aprovada no rádio. O módulo do CHIRP passou a `bj8300_v3.7TEMPRA.py` (modelo `BJ8300_v3.7TEMPRA`), e as imagens salvas com o
`BJ8300_v3.6TEMPRA` abrem nele (`MODEL_COMPAT`). No README, a V3.7T no alto, uma seção da tela MESSAGES do Morse, as linhas do PF3 LONG, da
lanterna e do SENDING, o orçamento de espaço com os sete lugares, 2 telas refeitas e 4 novas. A pasta de releases troca a V3.6T pela
V3.7T; a V3.6T segue no release dela no GitHub. Publicada no [release V3.7T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.7T), com o módulo do CHIRP, o gravador
e o driver do cabo.

## Driver do CHIRP — 07/11 — o PF3 LONG e a mensagem do APRS

O driver acompanha a rodada da V3.7T. Na página **Specific** entra o **PF3 Key (Long Press)**, logo depois do PF3: MONITOR ou FLASHLIGHT,
no `0x902E` (o `topkey_sp` da classe base, que guarda 0 ou 8, e não a posição na lista). A **Message** volta à página APRS (SMS), com até
37 caracteres, sem `{`, `|` e `~`, porque a caixa do `#` agora abre com ela. Na página Morse, a ajuda passa a falar da caixa do MESSAGES.
O nome do módulo só muda no commit da release.

## v150 a v154 — 07/11 — o LED, o `#`, o MO, o MESSAGES num clique, o PF3 LONG e a lanterna de tela (gravada e aprovada)

Na v149 o texto chegando, o `?MENSAGEM+`, o som e a tela SENDING passaram no rádio. O dono achou mais quatro coisas, e esta rodada traz
também o que ele pediu no meio do teste. A **v150** não chegou a sair: foi junto na v151.

- **O erro da v149.** O `0x01E40CD2`, que ela chamava para acender o LED, é a escolha do caminho de RF (1 RX, 2 TX, 0 desligado), e podia
  deixar o rádio surdo a sinal fraco com o SQUELCH ligado. A v151 tirou a chamada, e a linha da v149 aqui embaixo fica como registro.
- **O LED verde.** Na sequência de fábrica ao abrir o squelch, além do áudio só mudam os dois pinos do amplificador, e o LED deve vir
  deles. As telas agora os acompanham, com o áudio do chip fechado, e o alto-falante segue mudo. O dono não voltou a citar o defeito,
  mas também não confirmou o LED, e por isso ele fica como não provado.
- **O `#` depois de muito tempo** na tela voltava à tela principal, com uma tela preta riscada no meio. O MENU EXIT TIME corria com a
  tela aberta, e agora é renovado ao sair dela.
- **O MESSAGES num clique,** no APRS e no Morse, como no UV: o OK já entra, e a pasta mostra `OK TO LISTEN`.
- **O MO** (PF3 segurada) abre sempre o lado em evidência; com portadora no outro lado da escuta, abria aquele. A barra começa vazia,
  sem o cheio de fábrica, que piscava. A **v153** fez o medidor ler no MO, mas o dono viu que ele ainda não andava, e a **v154** o
  desenha também no modo de tela 5, que é o que o MO usa.
- **A v152** trouxe o **PF3 LONG** na pasta KEYS (MONITOR, o padrão, ou FLASHLIGHT) e a **lanterna de tela**: PF3 segurada por 1 s na
  tela principal, tudo branco e no brilho máximo, sem apagar por tempo. Só a PF3 e o EXIT saem, o brilho volta ao que estava, as outras
  teclas não fazem nada, e o PTT transmite com ela acesa. O item VERSION já mostra **V3.7T**, a pedido do dono, para não precisar de outro build.
- **O espaço:** 10 trechos de nomes de item de fábrica sem ponteiro viraram as áreas `.mortos1` a `.mortos10`, com 422 B. O texto em
  chinês não ajudou: são pedaços de até 40 B.

Gravada no rádio e aprovada pelo dono. Ainda fora de `firmware/releases/`, porque o `.anc` entra no commit da release. Build deste
commit: sha256 `fc0890e4…`. [Seção 36](engenharia-reversa.md#36-a-tela-messages-do-morse-v144-a-v148).

## v149 — 07/11 — o texto chegando, o LED verde, a tela SENDING e a caixa do APRS (commitada antes do teste)

A v148 aprovada mostrou o resto do uso. O dono também mediu o limite no ar: o BJ lê até 15 WPM, o UV até 20, e o melhor tom é 700 Hz.

- **O texto chegando.** No BJ o cartão ficava verde e vazio, e o texto só aparecia no fim. O laço real, rodando no PC com a captura,
  mandava desenhar `ABC`. A suspeita é o `le_linha`, que tomava por flash todo endereço de `0xC0000` para cima, e há dados da RAM em
  `0x10F000`. Agora só `0xD0000..0xDFFFF` vai à flash.
- **O LED verde,** nas duas telas MESSAGES, pela mesma chamada que o laço de fábrica faz ao abrir o squelch (errado: a chamada é outra
  coisa, e a v151 a tirou).
- **O áudio do APRS** segue a regra do Morse: só se ouve com o SQUELCH em OFF.
- **A caixa do APRS** abre com a última mensagem, e a primeira tecla troca tudo, como a do Morse.
- **O `?MENSAGEM+`** do primeiro envio: 0,5 s de portadora muda, o AR sempre fecha a mensagem e um código desconhecido no começo não
  entra. Saiu a regra que cortava a letra solta do fim.
- **A tela de enviando:** só a palavra SENDING, no Morse e no APRS, a pedido do dono.

Espaço: rotinas pequenas foram para o `.caminhos` e o `.reserva`, e sobram poucos bytes em cada área. Commitada a pedido do dono **antes**
do teste no rádio: o texto chegando, o LED e o `?` ainda não estão provados. Build deste commit: sha256 `f4b8bac0…`, sem release.
[Seção 36](engenharia-reversa.md#36-a-tela-messages-do-morse-v144-a-v148).

## v144 a v148 — 06 e 07/11 — a tela MESSAGES do Morse (gravada e aprovada)

A pasta MORSE passa a **MESSAGES, SPEED e TONE**. O MESSAGES abre a tela do APRS, sem CALLSIGN, TO, FILTER e P: lê o Morse que
chega, guarda as mensagens e, no `#`, abre a caixa SEND, com a mensagem e o envio, que eram itens. O UV-17L tem a mesma tela.
[Seção 36](engenharia-reversa.md#36-a-tela-messages-do-morse-v144-a-v148).

- **v144:** a tela, o histórico em `0xD8000` e `0xD9000`, a área nova `.sons` (472 B) e o envio com 0,3 s de portadora muda, o KA
  e o AR. O dono achou o OK da caixa reiniciando o rádio, o número do WPM errado e nada lido.
- **v145:** o reinício saiu. Com o `MENU_TIPO` em 7 fora da edição, o motor do menu chamava uma tabela de dados como função.
- **v145d e v146d (diagnóstico):** a medida do `0x6F` na tela, e depois a captura de 49 s, em dois setores de `0xDA000` a `0xDDFFF`,
  mostraram que este rádio não se porta como o UV: o tom é um ciclo que passa de 127 e dá a volta.
- **v146:** a regra daqui, com as duas capturas no teste. O envio do BJ já era lido pelo UV, mas o BJ seguia sem mostrar nada.
- **v147d (diagnóstico) e v147:** a captura do laço real, com o alto-falante aberto e fechado, leu `KA ABC DEF AR` nas duas. A
  perda era depois da leitura: as capturas `RAW1` da v92 ainda ocupavam os setores do histórico, e ele recusava gravar. O do Morse
  agora apaga o que não é dele. O do APRS segue recusando.
- **v148:** a tela fica calada, com ou sem sinal, e só se ouve com o SQUELCH em OFF, a pedido do dono.

Nenhuma delas vai para `firmware/releases/`: a V3.6T segue a estável. O build deste commit é o que foi gravado e aprovado, sha256
`d9ea35d3…`. A prova no ar é a 15 WPM e 700 Hz, e a captura de 700 Hz é a única medida: outros valores de SPEED e TONE podem ler pior.

## V3.6T — 06/11 — o CH MEMORY, os BANKS refeitos, os nomes claros e o TRIPLE WATCH

A v143 virou a **V3.6T**, a pedido do dono: `firmware/releases/BJ8300_BANK_v3.6T.anc` (sha256 `4d696529…`), a v142 aprovada
no rádio com dois textos que não foram gravados antes do lançamento, o nome da versão no item VERSION e a pasta APRS (SMS).
O módulo do CHIRP passou a `bj8300_v3.6TEMPRA.py` (modelo `BJ8300_v3.6TEMPRA`), e as imagens salvas com o
`BJ8300_v3.5TEMPRA` abrem nele (`MODEL_COMPAT`). No README, a V3.6T no alto, os nomes novos nas tabelas e nos passos, uma
seção do CH MEMORY e dos BANKS, o uso dos bancos no rádio reescrito e uma linha por recurso novo, com 27 telas refeitas e 5
novas. O orçamento de espaço passou a contar a quinta área, a tabela de menu de fábrica. A pasta de releases troca a V3.5T
pela V3.6T; a V3.5T segue no release dela no GitHub. Publicada no
[release V3.6T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.6T), com o módulo do CHIRP, o gravador e o driver do cabo.

## Driver do CHIRP — 06/11 — a APRS (SMS) e o banco do menu

O grupo de ajustes acompanha a pasta do rádio: **APRS (SMS)**. Sai da página dos bancos o **Bank edited by the radio menu**,
que não fazia mais nada: desde a v141 o CHANNELS e o NAME do rádio escolhem o banco numa lista. O byte do cabeçalho fica como
está, e a imagem e a gravação não mudam. O módulo segue `bj8300_v3.5TEMPRA.py` até a release. O `teste_chirp_real.py` confere
o nome novo e que o ajuste saiu.

## v143 — 06/11 — a pasta APRS (SMS)

A v142 com a pasta APRS renomeada para **APRS (SMS)**, a pedido do dono e igual à do UV-17L. Ela segue sendo a pasta 1, e
os itens não mudam. O nome maior pediu mais 8 B no `menu_textos`, que vai a 536 B dentro da folga do `.livre`. A prévia
mostra o nome inteiro na lista e com a pasta aberta. É uma troca de texto sobre a v142 aprovada, e não foi gravada à parte.
[Seção 35](engenharia-reversa.md#35-os-nomes-do-menu-desde-a-v141).

## Driver do CHIRP — 06/11 — os nomes do rádio

Os rótulos e os textos de ajuda do módulo acompanham o menu do rádio: TRIPLE WATCH (TTR), TX SIDE (TX-A/B/C), SHOW A, B e C
(MDF-A, B e C) e DTMF GROUP (S-CODE). A imagem e a gravação não mudam, e o módulo segue `bj8300_v3.5TEMPRA.py` até a
release. O `teste_chirp_real.py` confere os rótulos novos.

## v142 — 06/11 — TRIPLE WATCH, e DW e TW na barra (gravada e aprovada)

`BJ8300_BANK_v142.anc` (sha256 `32fa87ad…`), fora dos commits como as outras de teste: a v141 com dois nomes acertados, a
pedido do dono e iguais aos do UV-17L. O item DUAL RX, que é a escuta de todos os lados, passa a **TRIPLE WATCH**, também
no menu rápido, e a barra de cima mostra **DW** no DUAL e **TW** no TRIPLE, no lugar de DR e TR. O dono a aprovou no rádio,
e com ela as novidades da v140 e da v141, que não foram gravadas sozinhas.

## v141 — 06/11 — os BANKS no molde do CH MEMORY, os avisos de modo e os nomes claros (aprovada na v142)

`BJ8300_BANK_v141.anc` (sha256 `8a78cc20…`), fora dos commits como as outras de teste: a v140 com a pasta BANKS refeita,
igual à do UV-17L, com o que faltava para os dois rádios funcionarem igual. Foi ao rádio dentro da v142.

- **ACTIVE** (era BANK). A lista dos 16 bancos, como `01 - REPETIDORAS`, com o ligado em âmbar. O OK liga e desliga na hora
  e a lista fica, para mexer em vários. Banco sem canais não liga: aparece `BANK EMPTY`, e a lista volta nele. Na pasta,
  embaixo do item, `2 ON` ou `ALL CHANNELS`.
- **CHANNELS** (era CHANNEL). Primeiro se escolhe o banco; depois vêm só os canais salvos, como `102 - PIGAO 3`, a partir do
  que está em uso, com os do banco em âmbar e o nome do banco no título. O OK põe e tira, na hora. O EXIT volta aos bancos,
  e de novo à pasta. Sem nenhum canal salvo, `NO SAVED CHANNELS`.
- **NAME.** A lista dos bancos abre o editor, vazio se o banco não tem nome e com `BANK 01` no título. O OK grava; em branco,
  ou só com espaços, o banco volta ao nome de fábrica; cancelar não grava.
- **Banco vazio não some com os canais.** Sem nada à vista, o rádio mostra todos, nos dois rádios. Apagar o último canal à
  vista refaz o filtro.
- **Os avisos de modo, que só o UV tinha.** O TX SHIFT e o OFFSET em canal abrem com `VFO ONLY`, e o SCAN ADD em VFO com
  `SAVE CHANNEL FIRST`, em que o OK leva ao SAVE. De fábrica, um dava só o bipe de erro e o outro não fazia nada. Na pasta,
  embaixo deles, `VFO` ou `CHANNEL`.
- **As listas abrem com o cursor no meio**, com o anterior em cima e o próximo embaixo: de fábrica ele abria na última
  linha, e só ia ao meio na primeira seta.
- **O 3 segurado com a memória cheia** abre em `MEMORY FULL`. O menu rápido já terminava no OK de fábrica; agora passa pelo
  gancho dele.
- **Os nomes claros**, os mesmos nos dois rádios: SQUELCH (SQL), TAIL CUT (STE), BUSY LOCK (BCL), TX POWER (TXP), BANDWIDTH
  (W/N), BACKLIGHT TIME (ABR), SHOW A, B e C (MDF-A, B e C), DTMF SIDETONE (DTMFST), DTMF DELAY (PTT-LT), DTMF GROUP (S-CODE),
  KEY BEEP (BEEP PROMPT), PF2 LONG (PF2 LONG PRESS), RPT TAIL CUT (RP-STE), RPT TAIL DELAY (RPT-RL), TX SHIFT (SFT-D), TONE
  BURST (TONE), SCAN RESUME (SC-REV), ALARM MODE (AL-MOD), RX e TX CTCSS e DCS (R- e T-), TX TIMEOUT (TOT), DUAL RX (TTR) e TX
  SIDE (TX-A/B/C). Os itens seguem em ordem alfabética, então vários mudam de número na pasta. Os menus rápidos mostram os
  mesmos nomes.

Detalhes na [seção 34](engenharia-reversa.md#34-os-banks-e-os-avisos-de-modo-v141).

## v140 — 06/11 — o menu de canais: CH MEMORY, com listas, confirmação e cancelar sem salvar (aprovada na v142)

`BJ8300_BANK_v140.anc` (sha256 `dc59c121…`), fora dos commits como as outras de teste: a V3.5T com o menu de salvar e
nomear canais refeito a pedido do dono, igual ao do UV-17L, para ficar óbvio. Foi ao rádio dentro da v142.

- **Os nomes.** A pasta MEMORY virou **CH MEMORY**, e os itens viraram **CH NAME**, **DELETE** e **SAVE**. O SAVE da
  bateria, na pasta SYSTEM, virou **BATTERY SAVE**, para não haver dois. A pasta muda de lugar na ordem alfabética: é a
  5, e CHANNEL, DISPLAY, DTMF e KEYS andam uma casa.
- **As listas.** O DELETE e o CH NAME só mostram canais salvos, como `102 - PIGAO 3` (sem nome, a frequência), e o SAVE
  só números livres. Todas abrem no canal do lado em evidência ou no mais perto da lista, com o empate para cima, e as
  setas dão a volta. O número digitado vai ao mais perto. O 3 segurado abre o mesmo SAVE.
- **Os avisos.** No lugar da lista vazia: `NO SAVED CHANNELS`, `MEMORY FULL` e, no CH NAME em VFO, `SAVE CHANNEL FIRST`,
  em que o OK leva ao SAVE. Em VFO o CH NAME não mostra canal nenhum: o marcado não seria o sintonizado.
- **Cancelar não salva.** O SAVE e o CH NAME só gravam no OK do editor. O EXIT com a caixa vazia, ou segurado, volta à
  lista sem gravar. O OK em branco grava `CH 101`.
- **O DELETE pergunta.** `DELETE?` com o canal, OK apaga e a lista segue no mais perto, para apagar vários; EXIT desiste.
- **O espaço.** Abriu-se a reserva, a tabela de menu de fábrica, morta desde a v43: 1.512 B, com a mesma prova dos
  caminhos das vozes. Sobram 940 B nela, 298 B nos caminhos e 122 B no `.livre`.

[Seção 32](engenharia-reversa.md#32-o-menu-de-canais-ch-memory-v140). Dos modos de operação (GMRS, Super e os outros),
que o dono pediu para conferir, nenhum trava o firmware: [seção 33](engenharia-reversa.md#33-os-modos-de-operação).

## V3.5T — 06/11 — o SAVE com nome, as etiquetas, o MIC GAIN com DEFAULT e os ajustes do APRS

A v139 virou a **V3.5T**, número escolhido pelo dono (não houve V3.3T nem V3.4T):
`firmware/releases/BJ8300_BANK_v3.5T.anc` (sha256 `22ea6752…`), a v139 gravada e aprovada no rádio com o nome da
versão no item VERSION. O módulo do CHIRP passou a `bj8300_v3.5TEMPRA.py` (modelo `BJ8300_v3.5TEMPRA`), e as imagens
salvas com o `BJ8300_v3.2TEMPRA` abrem nele (`MODEL_COMPAT`). No README, a V3.5T no alto, uma linha por recurso novo na
tabela do que mudou desde a V0.12, com as telas novas do tom de TX, do AIR, do MIC GAIN, do CALLSIGN e do SAVE (a
prévia ganhou as cenas 9c e 27b), e as duas telas da faixa aérea, que agora mostram o AIR. A pasta de releases troca a
V3.2T pela V3.5T; a V3.2T segue no release dela no GitHub. Publicada no
[release V3.5T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.5T), com o módulo do CHIRP, o gravador e o driver do cabo.

## Driver do CHIRP — 06/11 — o Mic Gain com o DEFAULT

O Mic Gain ganha o DEFAULT da v138, a calibração do próprio rádio, na mesma ordem que o rádio mostra: a lista sai da
calibração da imagem (o byte `0xF210`), com o DEFAULT em ordem de valor entre os níveis, e o ajuste grava o código,
não a posição (`_MicGainSetting`). Um código fora da lista, como o 171 do RESET, aparece como DEFAULT. Numa firmware
anterior à v138, o DEFAULT vale HIGH. O módulo segue `bj8300_v3.2TEMPRA.py` até a release (ele muda de nome no commit
dela). O `teste_chirp_real.py` confere a lista com a calibração 30 e o código gravado.

## v139 — 06/11 — a rodada da v138 sem o bipe novo, e um EXIT só nos itens de texto (gravada e aprovada)

`BJ8300_BANK_v139.anc` (sha256 `0aa0f360…`), fora dos commits como as outras de teste: a v138 sem o bipe novo e com
um conserto que o dono achou testando.

- **O bipe voltou a ser o de fábrica.** Com o bipe novo da v138, o dono achou o estalo até pior, e ele saiu inteiro:
  a fila, o desvio e o teste. A causa não foi achada. O mapa do bipe, que continua valendo, está na
  [seção 30](engenharia-reversa.md#30-o-bipe-das-teclas-mapa-o-bipe-pelo-bk4819-saiu-na-v139).
- **Um EXIT só nos itens de texto.** Na pasta APRS, o CALLSIGN de 6 letras pedia 7 EXIT para voltar ao menu. O `get`
  do item roda na lista, com o item só marcado, e deixava o cursor do editor no fim do texto, e o EXIT de fábrica
  apaga a letra atrás do cursor sem olhar se o editor está aberto. Cada toque tirava uma letra da cópia do editor,
  sem nada na tela, até ela zerar; o gravado nunca mudou. O mesmo valia para o TO, o MESSAGE do MORSE e, com o
  cursor sobrando de uma edição, o CH-NAME e o NAME. Agora o EXIT só apaga letra com o editor aberto
  ([seção 21](engenharia-reversa.md#21-o-menu-em-pastas-v53-a-v57)).
- **O espaço.** O `mic_e` foi para os caminhos das vozes, o que deixa 558 B livres no `.livre` e cerca de 1,2 KB
  nos caminhos.

## v138 — 06/11 — a rodada de ajustes pedida pelo dono, com o bipe pelo BK4819 (gravada: o bipe voltou atrás na v139)

`BJ8300_BANK_v138.anc` (sha256 `7ae44879…`), fora dos commits como as outras de teste: a v137 com os itens que
esperavam espaço.

- **O espaço.** Tirar os textos chineses não libera nada que sirva: são 1.040 B em pedaços de até 40 B, colados aos
  ingleses, e os glifos ficam no chip de dados, no meio das fontes ASCII que a tela usa. O espaço veio dos caminhos
  das vozes, mortos desde a v30: 2.944 B novos, com a prova de que nada vivo lê a faixa
  ([seção 29](engenharia-reversa.md#29-o-espaço-dos-caminhos-das-vozes-v138)).
- **As cópias entre partidas.** A hora do registro é o tempo desde a partida, e um pacote de outra partida com a
  hora parecida bloqueava o mesmo pacote. O registro guarda agora a sessão em que entrou, como no UV-17L.
- **O `?25`.** A mensagem para outra estação aparece sem o `{nn` do número; o `{` nem existe na fonte.
- **O tom de TX.** Transmitindo, a etiqueta é a do tom de TX, em vermelho, e some sem tom de TX. Era a do RX, por
  engano.
- **O SAVE como no UV-17L.** Depois de salvar em canal, o editor do nome abre vazio, e o lado fica no canal salvo
  também vindo do VFO ([seção 31](engenharia-reversa.md#31-o-save-que-já-pede-o-nome-v138)).
- **A etiqueta AIR** de 108 a 135,99999 MHz, ao lado do AM.
- **O teto do PA.** Nenhum bias passa de 229, 90% de 255, em nenhuma potência
  ([seção 20](engenharia-reversa.md#20-a-potência-de-tx)).
- **O MIC GAIN com DEFAULT**, a calibração do próprio rádio, em ordem de valor entre os níveis; código fora da lista
  vale DEFAULT ([seção 19](engenharia-reversa.md#19-o-ganho-do-microfone-e-o-mic-gain-v49)).
- **Nada vai ao ar sem indicativo.** Sem CALLSIGN gravado, o `#` da tela MESSAGES pede o CALLSIGN antes, e gravado
  abre a caixa da mensagem. Até aqui o envio subia só a portadora.
- **O OK que grava o canal.** Da v101 à v137 o `salva_menu` lia quatro endereços de outra base, e o canal só ia ao
  chip na saída do menu, como na V0.12. Agora ele compara com o chip e grava na hora
  ([seção 26](engenharia-reversa.md#26-os-ajustes-que-se-perdiam-a-noise-gate-e-a-gravação-no-ok-v100-e-v101)).
- **O bipe das teclas pelo BK4819**, o remédio do UV-17L, saiu na v139.

Testes: o `teste_rx.py` ganhou as cópias entre partidas (e falha sem a sessão) e o CALLSIGN antes da caixa.

## v137 — 06/11 — o FILTER sem o filtro de DC do RX e a tela parada 2 s (testada junto com a v138)

`BJ8300_BANK_v137.anc` (sha256 `7cd704a1…`), fora dos commits: a v128 com as duas ajudas baratas que sobraram da
investigação abaixo. O FILTER desliga o filtro de DC do RX (`0x7E` = `0xB038`), o melhor placar das medições, e a
tela espera 2 s depois de cada sync para desenhar. Nenhuma das duas muda o limite.

## v129 a v136 — 05 e 06/11 — diagnósticos: por que o BJ lê mal o UV-17L (não lançadas)

Oito versões de diagnóstico, fora dos commits, para sair das amostras pequenas na rede, em que cada rodada dava um
número. A v132 parou de decodificar e passou a gravar no histórico os bits crus da FIFO, lidos depois pelo cabo; a
v133 e a v134 estenderam a captura até virar quase contínua; a v135 e a v136 compararam estados na tecla 0, com
textos enviados pelo UV-17L de outro cômodo.

- **O modem do BJ entrega quadros do UV perfeitos**, em 20 a 50% dos envios, e o firmware decodifica esses bits.
  O decodificador está certo.
- **Os que falham têm o demodulador puxando para um tom**, num ponto qualquer do quadro: flags 6:2 em vez de 7:1 e,
  no pior trecho, a linha presa ~130 ms.
- **Nada do que o firmware alcança muda o placar:** FILTER 5/18, FILTER desligado 1/6, AFC desligado 0/6, DC do RX
  desligado 3/7, tela apagada 1/5, bomba de carga no máximo 1/5, no mínimo 1/5, regulador do cristal 0/5.

A conclusão é o limite da placa, com o PLL sem regulador próprio. Um demodulador por software pediria um fio soldado,
porque o áudio de RX não chega ao JieLi. [Seção 24](engenharia-reversa.md#a-captura-crua-por-que-o-bj-lê-mal-o-uv-17l-v129-a-v136).

## v128 — 05/11 — o AGC travado no FILTER e o laço do APRS RX auditado (gravada: o BJ ainda não leu o UV)

`BJ8300_BANK_v128.anc` (sha256 `f3d13be9…`), fora dos commits como as outras de teste: a v125 com o FILTER levando
o AGC travado e o laço da tela MESSAGES corrigido. Gravada pelo dono: o BJ seguiu sem ler o APRS do UV-17L de
perto; o teste na rede, lado a lado com o UV, estava em andamento neste commit.

- **O AGC travado no FILTER.** O estalo a cada 60,50 ms que se ouvia com sinal forte, em qualquer tela, era o AGC
  automático do BK4819 trocando de degrau, e não o rearme da v124 (v126, abaixo). Com o FILTER ligado, o AGC fica
  fixo no degrau de cima, o mesmo em que ele fica com o sinal fraco da rede; desligado e na saída, volta o de
  fábrica. A pedido do dono, que testou os estados da v126.
- **O laço do APRS RX, auditado.** Uma auditoria independente do laço, numa imitação fiel ao rádio, achou um
  defeito grave das v124 a v127: lendo o aviso do modem a cada 20 ms, o aviso de quase cheia que nascia durante
  as 4 leituras da FIFO ficava velho, e a verificação seguinte lia a FIFO vazia e jogava lixo no decodificador.
  O pacote abortava sem nem contar como erro, e o P subia normalmente. Agora o aviso velho sai depois das 4
  leituras; o rearme e o apagamento de setor só acontecem logo depois de uma leitura sem nada pendente; a
  polaridade troca a cada 40 ms (era ~120, e um preâmbulo curto se perdia); o apagamento do setor do histórico
  saiu do meio das palavras do aviso; e um texto longo não passa mais do tamanho do registro.
- **O teste ficou fiel.** O `teste_rx.py` imita agora o tique de 2 ms, a espera até o tique seguinte e 0,3 ms
  por acesso ao chip, reprova a leitura da FIFO vazia e roda nos dois jeitos possíveis do aviso do chip. A v125
  falha 20 verificações nele; a v128 passa com o barramento a 0,1, 0,3 e 1,36 ms por acesso.
  [Seção 24](engenharia-reversa.md#a-auditoria-do-laço-do-aprs-rx-v128).

## v127 — 05/11 — diagnóstico: os registradores do sintetizador do UV-17L (não lançada)

`BJ8300_BANK_v127_diagnostico.anc` (sha256 `4b5326d1…`): o FILTER já com o AGC travado, e a tecla 0 da MESSAGES
passando pelo `0x1F`, o `0x3E` e o `0x1E` do UV-17L, separados e juntos, e pelo regulador de RF em 2,7 V. Na rede,
o `0x1F` do UV deixa o receptor surdo; com os três ele ouve, e nenhum estado decodificou. Esses resultados de
leitura valem pouco: a v127 ainda tinha o defeito do laço que a v128 corrige.
[Seção 24](engenharia-reversa.md#os-registradores-do-sintetizador-v127).

## v126 — 05/11 — diagnóstico: o estalo de 60,50 ms é o AGC (não lançada)

`BJ8300_BANK_v126_diagnostico.anc` (sha256 `d97f5a9c…`): a tecla 0 da MESSAGES passando pelo AGC fixo no degrau de
cima e num do meio, pelo AFC desligado, pelos dois, e pelo `0x7E` e pelo `0x77` do UV-17L. **Com o AGC fixo, o
estalo some; só com o AFC desligado, não.** Ele vinha do receptor do BJ, com qualquer rádio transmitindo, e não do
rearme da tela MESSAGES, como a v124 dizia. Nenhum estado fez o BJ ler a rede, mas também aqui o defeito do laço
(v128) contaminava a leitura. O Morse ficou fora só nela, pelo espaço.
[Seção 24](engenharia-reversa.md#o-estalo-de-6050-ms-o-agc-automático-v126).

## v125 — 05/11 — o barramento do BK4819 mais rápido (testada: o rádio funciona igual, e a leitura do APRS não mudou)

`BJ8300_BANK_v125.anc` (sha256 `a50461fc…`), fora dos commits como as outras de teste: a v124 e quatro bytes.
Depois da v124, o envio do UV-17L foi medido e corrigido no repositório dele (um tranco a cada bit e a velocidade
0,5% abaixo, porque o processador dele roda sem cristal), e o BJ leu um pacote do UV pela primeira vez, mas pouco.
O suspeito seguinte era o próprio barramento do BJ: cada acesso ao BK4819 leva 1,36 ms, e durante um pacote o laço
lê a FIFO (uns 8 ms a cada ~53 ms), o mesmo tipo de tráfego que dava o apito.

- **O que mudou.** A escrita e a leitura de registrador mandam bit a bit, e cada bit esperava duas vezes pela
  rotina de espera com 7 (multiplicado por 4 ou 16, em voltas de `nop`). As quatro esperas de cada bit passam a 1;
  as do começo, do fim e da troca de direção do SDATA ficam. O BK4819 aceita o SCK até 8 MHz, com 25 ns em alto e
  em baixo, e o BJ segue na faixa dos microssegundos.
- **O resultado.** O rádio recebe e transmite como antes, e a leitura do APRS não mudou: o tráfego do barramento
  durante os pacotes não era o limite. Com o envio do UV igual ao do BJ (a forma, os tons, o nível, as trocas e a
  velocidade, medidos), e o mesmo modem lendo 9 de cada 10 no UV, o que sobra é o receptor do BJ, que também lê
  pouco da rede: a placa (o PLL sem o regulador interno, que o BJ exige) e não o firmware.
  [Seção 24](engenharia-reversa.md#o-barramento-do-bk4819-v125).

## v124 — 05/11 — o apito e o estalo da tela MESSAGES: o laço fala menos com o chip (testada)

`BJ8300_BANK_v124.anc` (sha256 `5a36a200…`), fora dos commits como as outras de teste. O item VERSION continua
V3.2T. **A recepção do APRS do BJ não era o teto do modem.** Na mesma frequência, com o tráfego real e os mesmos
ajustes de menu, o UV-17L do dono, com firmware nosso e a mesma rotina portada daqui, lia uns 9 de cada 10 pacotes,
e o BJ 1 ou 2. As versões de diagnóstico v116 a v122 (não lançadas) compararam os registradores do BK4819 dos dois,
um por um; a v123 juntou o que serviu, e a v124 achou e corrigiu a sujeira. O dono testou: "parou o chiado".

- **O apito e o estalo.** Com o RX GAIN em MIN, o chiado da recepção cai, e na tela MESSAGES apareceu, mesmo sem
  sinal, um apito e um "pa pa pa". Numa gravação do dono, o apito é um tom de 500,0 Hz com os harmônicos (1000,
  1500, 2000 e 2500 Hz, em cima dos tons do APRS), e o estalo vem a cada 60 ms. Os dois são do laço da tela: ele
  lia o pedido de interrupção do modem logo depois de cada tique de 2 ms, e cada leitura leva 1,36 ms no BJ, então o
  barramento do BK4819 ficava ocupado 2/3 do tempo, e o rearme do modem esperando o sync (4 escritas) vinha a cada
  ~52 ms. A tela principal não tem o apito. **Agora o laço lê o pedido a cada 20 ms** (o aviso vem com 4 palavras,
  ~53 ms antes de a FIFO encher) **e rearma a cada 100 ms**; o estalo do rearme só acontece antes de um pacote
  começar.
- **O 0x2F do UV no FILTER** (v123). Dos registradores que diferem entre os dois, só ele melhorou a leitura: o
  `F49B` do UV (o padrão do chip) sobe o áudio demodulado; a partida do BJ grava `9890`. O FILTER o grava, e o
  desligado e a saída da tela devolvem o de fábrica.
- **RX GAIN MIN** (v123), a pedido do dono, para testar rádios lado a lado: o ajuste de cada estágio do DEFAULT pela
  metade, −79, −73, −58, −46 e −82 dB. A lista fica MIN, DEFAULT, MAX; o DEFAULT e o MAX não mudam.
- **O que as versões de diagnóstico descartaram:** os valores do UV para o sintetizador calam o receptor do BJ (o
  BJ precisa do regulador do PLL desviado e do bit 15 do `0x37`); o `0x1D` do UV põe um zumbido; o `0x2A`, o `0x42`,
  os analógicos sem documentação, a janela do AGC e a tabela do RSSI não mudaram nada; o ganho do receptor, o do
  modem, o PWM da luz e o CRYSTAL FINE não mexiam no estalo. A tecla 0 dessas versões passava pelos estados para
  comparar na mesma gravação.
- **O espaço.** O seno do envio do APRS guarda só o primeiro quarto (17 pontos; os 64 saem iguais, conferidos) e
  foi para a sobra do C1. Sobram 22 B no `.livre`; a pilha fica em 740, 620 e 696 B, e o set do MESSAGES em 740 de
  740. O `teste_rx.py` roda o laço com a leitura a cada 20 ms sem perder bit.
  [Seção 24](engenharia-reversa.md#o-apito-e-o-estalo-do-laço-v116-a-v124).

## 04/11 — `firmware/releases/` fica só com a versão do momento

Os `.anc` das versões anteriores saíram da pasta, e ficou a V3.2T: as lançadas (v1.0T, V2.0T, V2.6T, V2.7T, V2.8T,
V2.9T, V3.0T e V3.1T) e as de teste que registravam um passo (v12, v14, v16 a v19, v21, v23, v24, v27, v32, v34,
v36, v39, v41 e v45). Nada se perdeu: as lançadas continuam nos
[releases do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases), com o mesmo arquivo, e todas, as de
teste inclusive, ficam no histórico do git. `git show 919b9ec:firmware/releases/<arquivo>` traz qualquer uma de
volta, e o sha256 de cada uma está na entrada dela, abaixo.

## V3.2T — 31/10 — a tela MESSAGES do APRS e o RX GAIN

A v115 virou a **V3.2T**: `firmware/releases/BJ8300_BANK_v3.2T.anc` (sha256 `1bba2f5b…`, o mesmo arquivo; o item
VERSION já mostrava V3.2T desde a v112). O dono a gravou e testou no rádio, e tudo funcionou: as caixas do # e do #
segurado, a volta sozinha depois do envio e do cancelamento, com som, e o RX GAIN MAX; o teclado não trava mais. O
módulo do CHIRP passou a `bj8300_v3.2TEMPRA.py` (modelo `BJ8300_v3.2TEMPRA`), e as imagens salvas com o
`BJ8300_v3.1TEMPRA` abrem nele (`MODEL_COMPAT`). No README, a V3.2T no alto, uma seção com a tela MESSAGES e as duas
caixas, as telas novas da pasta APRS, da CALIBRATION e do MESSAGES (a prévia já tinha as cenas 62d e 62e), o RX GAIN
na tabela do que mudou desde a V0.12 e a coluna das telas dessa tabela mais larga: o GitHub encolhia as imagens a
uns 45 px, porque a descrição longa ao lado tomava o espaço, e agora elas saem com 300 px (um título que não quebra
segura a largura da coluna). Publicada no
[release V3.2T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.2T), com o módulo do CHIRP,
o gravador e o driver do cabo. Depois do release, a pedido do dono, a mesma tabela passou a dar cada função num
tópico, com o nome do recurso no alto da célula; sem a coluna estreita dos nomes, o texto ficou mais largo.

## v115 — 31/10 — a tecla presa só solta de vez: o # segurado não trava mais o teclado (testada: virou a V3.2T)

`BJ8300_BANK_v115.anc` (sha256 `1bba2f5b…`), fora dos commits como as outras de teste. **A v114 travou o teclado do
rádio do dono**: segurando o # na tela MESSAGES, a caixa do TO abriu e, um instante depois, o rádio ligou a trava
do teclado de fábrica, que fica gravada nos ajustes e não sai regravando o firmware (as teclas bipam e não fazem
nada; só o PTT e as laterais funcionam). Lido pelo cabo, o registro de ajustes em uso só diferia do anterior no
`0x901B`, a trava, de 0 para 1. A trava liga e desliga com o # segurado 1 s, na tela principal ou no menu: é
assim que ela sai.

- **A causa.** A v114 marcava o # como "preso" até soltar, mas soltava a marca na primeira leitura sem ele. A
  leitura de teclas de fábrica às vezes devolve 0 com a tecla apertada; com uma dessas, a marca saía, a fábrica via
  o # ainda apertado e, 1 s depois, ligava a trava.
- **O acerto.** Depois de uma tecla agir segurada (o # da tela MESSAGES e o EXIT segurado no editor), toda leitura
  vale "nenhuma" até a tecla ficar 5 leituras seguidas solta; qualquer leitura com tecla, a falsa inclusive,
  recomeça a conta. O `teste_rx.py` confere a leitura falsa no meio.
- O resto é a v114. Sobram 6 B; a pilha segue nos 740, 620 e 696 B, e o set do MESSAGES em 732.

## v114 — 31/10 — os acertos do teste da v113: o som na volta, o # segurado, sem a tela preta, e o MAX mais alto (travou o teclado: ver a v115)

`BJ8300_BANK_v114.anc` (sha256 `c99f8920…`), fora dos commits como as outras de teste. O item VERSION mostra
**V3.2T**. O dono testou a v113 e achou três defeitos na tela MESSAGES:

- **O som mudo na volta.** Com o SQL aberto, depois da caixa do TO (pelo OK ou pelo EXIT) ou da caixa da mensagem
  cancelada, a tela voltava sem som. Ela abria antes de a recepção se acertar depois do bipe da tecla e da
  sintonia nova, e o laço dela para o resto do rádio. Agora a volta espera não haver bipe tocando e a recepção ter
  saído da sintonia, e fica um ciclo parada antes do primeiro OK; o EXIT que cancela sintoniza de novo, como o OK.
- **O # segurado** abre a caixa do TO aos 0,6 s, ainda apertado, como o EXIT segurado apaga o histórico; o # fica
  preso até soltar, para o editor não o ler.
- **A tela preta com um traço**, que aparecia entre o envio e a volta: é a limpeza da entrada do menu, que agora
  não roda durante a volta. Fica a tela principal até a do RX voltar.
- **RX GAIN MAX**, a pedido do dono, com os degraus de cima mais altos: 0, −6, −15, −30 e −50 dB (na v113, 0, −10,
  −25, −40 e −65). Não há ganho acima de 0 dB: o degrau de cima já é o máximo do chip.
- O espaço: as legendas do rodapé numa cadeia só. Sobram 14 B; a pilha segue nos 740, 620 e 696 B, e o set do
  MESSAGES vai a 732 de 740. O `teste_rx.py` confere o # segurado, a tecla presa, a espera da sintonia e o ciclo
  parado. [Seção 24](engenharia-reversa.md#a-tela-messages-as-caixas-e-a-volta-v112).

## v113 — 31/10 — o RX GAIN na CALIBRATION, com a tela MESSAGES da v112 (testada: os acertos vieram na v114)

`BJ8300_BANK_v113.anc` (sha256 `f8d994ba…`), fora dos commits como as outras de teste: a v112 inteira e o RX GAIN.
O item VERSION mostra **V3.2T**, e se o teste do dono passar ela vira a release.

- **CALIBRATION > RX GAIN**, com DEFAULT e MAX: a tabela dos cinco degraus do AGC do receptor. DEFAULT é a de
  fábrica (−2, −17, −40, −57 e −71 dB, do sinal mais fraco para o mais forte); MAX, a pedido do dono, 0, −10,
  −25, −40 e −65 dB. Com sinal fraco só o degrau de cima conta, 2 dB a mais no LNA; o último ficou em −65, e não
  em −80, porque o AGC sobe e desce numa janela de 35 dB e um salto maior que ela o faz pular entre dois
  degraus. Vale na hora, na partida e depois de um RESET ou de uma gravação pelo cabo.
- **O espaço** veio das rotinas de número e de cópia de texto, que existiam duas vezes: o `mensagem.c` passa a
  usar as da tela (78 B). Sobram 78 B no `.livre`, e a pilha fica nos 740, 620 e 696 B; o set do MESSAGES vai a
  736 de 740.
- [Seção 28](engenharia-reversa.md#28-o-ganho-do-receptor-o-rx-gain-v113).

## Driver do CHIRP — 31/10 — a mensagem do APRS sai

A página Settings > APRS perde o campo Message: desde a v112 a mensagem é digitada na caixa da tela MESSAGES, que
abre vazia, e o texto que o rádio guarda é só o da última enviada. O TO continua, e mudá-lo ainda dá à próxima
mensagem um número novo. O módulo segue `bj8300_v3.1TEMPRA.py` até a release (ele muda de nome no commit dela). O
`teste_chirp_real.py` (seção 11) e o `teste_clonagem.py` (seção 8) deixam de usar o campo.

## v112 — 31/10 — a tela MESSAGES: a caixa da mensagem e do TO no #, a volta sozinha e o P (não gravada: foi junto na v113)

`BJ8300_BANK_v112.anc` (sha256 `3931a362…`), fora dos commits como as outras de teste. O item VERSION mostra
**V3.2T**.

- **A pasta APRS** ficou com CALLSIGN, DECODE, MESSAGES, PATH, SSID e TO: o RX virou **MESSAGES**, e o MESSAGE
  e o SEND saíram. A mensagem e o envio passaram para a tela.
- **O # na tela MESSAGES** abre por cima dela a caixa **MESSAGE TO SEND**, sempre vazia, até 37 caracteres. O
  OK manda para o TO (vazio, como status), e a tela volta sozinha depois da transmissão; o EXIT com a caixa
  vazia, ou segurado, cancela e volta. Cada mensagem leva um número novo. **O # segurado** (0,6 s) abre a caixa
  **TO** com o destinatário gravado; o OK grava, em branco inclusive, e volta.
- **A caixa é o editor de texto de fábrica**, aberto no item TO da pasta sem a limpeza da tela, numa borda
  âmbar. A tela B cala a barra de cima, o resumo e as duas limpezas do EXIT que cancela, e a tela do RX fica no
  LCD atrás dela. Enquanto se digita, a recepção do APRS fica parada.
- **A volta.** O rádio só transmite com o menu fechado. Depois do envio, e do ack automático, que até a v111
  deixava o rádio na tela principal, o firmware aperta o OK sozinho na leitura das teclas: na tela principal o
  OK abre o menu, que reabre na pasta APRS; ali o item vai ao MESSAGES, e mais dois OKs abrem a tela. O bipe
  das teclas fica calado nesse meio; uma tecla de verdade ou o PTT desistem, e ela desiste sozinha depois de 7
  OKs.
- **O FILTER** fica como estava na volta da caixa ou do envio; entrando pelo menu, abre ligado, como antes.
- **O rodapé** troca o S, o B e o F pelo **P**, o total de syncs (os quadros com o FCS errado ou consertados
  começam todos por um sync), e ganha as legendas do # (MSG) e do # segurado (TO); o 0 virou FLT.
- **O espaço.** A tela das caixas não cabia nos 78 B que sobravam. Saíram os dois itens (56 B da tabela do
  menu e 12 dos textos), e o desenho dos rótulos e das barras do espectro foi para a área das vozes, ao lado dos
  ganchos do espectro que o chamam (356 B; a área continua só com o espectro). Sobram 34 B no `.livre` e 70 nas
  vozes, e a pilha segue nos 740, 620, 696 e 728 B.
- Testes: o `teste_rx.py` ganhou a seção 10 (o # curto e segurado, o FILTER na volta, a volta pelo
  `gancho_teclas` e a caixa pelo set do TO). [Seção 24](engenharia-reversa.md#a-tela-messages-as-caixas-e-a-volta-v112).

## V3.1T — 31/10 — o EQ no CHIRP, o FILTER com EQ e a tecla 0 no APRS RX, e a limpeza

A v111 virou a **V3.1T**: `firmware/releases/BJ8300_BANK_v3.1T.anc` (sha256 `a3cba1cd…`, o mesmo arquivo; o item
VERSION já mostrava V3.1T na v111). O dono a gravou e testou no rádio: o envio do Morse e do APRS e o EXIT
segurado no editor, cujos bytes mudaram de lugar, funcionam. O módulo do CHIRP passou a `bj8300_v3.1TEMPRA.py`
(modelo `BJ8300_v3.1TEMPRA`), e as imagens salvas com o `BJ8300_v3.0TEMPRA` abrem nele (`MODEL_COMPAT`). No
README, a V3.1T no alto, uma seção com o APRS RX com e sem o FILTER, a tela nova do APRS RX, uma tela para o
SCRAMBLE (a prévia ganhou a cena 9b) e, na tabela do que mudou desde a V0.12, o editor de texto (o EXIT segurado
e a tecla 0), que faltava. Publicada no
[release V3.1T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.1T), com o módulo do
CHIRP, o gravador e o driver do cabo.

## Driver do CHIRP — 31/10 — o EQ

O módulo mostra o EQ bass e o EQ treble do RX (logo depois do De-emphasis) e do TX (depois do Mic AGC), em
Settings > Specific, com as listas do menu do rádio, nos bytes `0x903A` e `0x903C` da V3.1T. O Expander e o
De-emphasis passaram a usar a mesma rotina de dois ajustes num byte. O `teste_chirp_real` ganhou os testes 10zq a
10zt. Precisa da v111: numa V3.0T esses bytes são o envio armado, que o rádio zera depois do cabo, e a marca do
EXIT segurado, que se apaga na primeira tecla.

## v111 — 31/10 — o EQ no CHIRP, o FILTER com EQ e a tecla 0, o SAVE desligado no APRS RX, o MORE embaixo e a limpeza (a testar)

`BJ8300_BANK_v111.anc` (sha256 `1a18ea2d…`), fora de `firmware/releases/` como as outras de teste. O item
VERSION mostra **V3.1T**.

- **O EQ mudou de lugar.** Da v108 à v110 os quatro níveis moravam no `0x9040..0x9043`, fora dos 64 B de
  ajustes que o cabo troca. O desmontado mostrou que cada gravação pelo CHIRP os voltava a DEFAULT: o 'W' de
  fábrica do bloco `0x9000` copia 39 B da segunda metade, e não 32, e os 7 a mais vêm do bloco dos VFOs, que o
  CHIRP grava logo antes. Agora o EQ do RX fica no `0x903A` e o do TX no `0x903C`, graves e agudos no mesmo
  byte, com a marca `10` nos bits 7:6. O envio armado do Morse e do APRS e a marca do EXIT segurado, que moravam
  ali, foram para o `0x9044` e o `0x9045`. A cópia de fábrica passa a 32 B (`r2 = 39` vira `32` em
  `0x01E43A48`), e o EQ que chega pelo cabo vale na hora. O EQ ajustado na V3.0T volta a DEFAULT uma vez.
- **O FILTER põe o EQ do RX** com os graves em −3 dB e os agudos em +4 dB, o que o dono achou que decodifica
  mais.
- **A tecla 0 na tela do APRS RX** liga e desliga o FILTER, a pedido do dono, para testar o que o filtro troca.
  Desligado, o rádio fica como a saída da tela o deixa: o canal, o de-ênfase, o expansor, a porta de ruído, o
  filtro de RF do canal e o EQ do menu. A etiqueta FILTER fica apagada, e os contadores recomeçam, para comparar
  os dois. O rodapé ficou com S, B e F e a tecla 0.
- **O SAVE fica desligado na tela do APRS RX**, a pedido do dono: a economia de bateria não põe o receptor para
  dormir no meio de um pacote. Na saída, com o FILTER ligado ou não, tudo volta ao do menu: o SAVE, o EQ, o
  canal e os itens das pastas AUDIO e MIC.
- **O MORE** vai para a linha de baixo do registro, no vão antes do traço, e a segunda linha usa a largura
  toda. Na tela aberta, as linhas sobem 2 px para o MORE da sexta caber antes do rodapé.
- **A limpeza**, a pedido do dono. Saíram do firmware a leitura de memória pelo cabo (o diagnóstico da v31, 22
  B no fim da imagem), a conversão do histórico das v70 a v74 (versões de teste nunca publicadas), os títulos
  repetidos (EQ BASS, EQ TREBLE, MESSAGE, SEND e o WIDE1-1 do PATH), a folga do vetor dos textos do menu (532
  de 640 B), o limite conferido duas vezes no espectro e o retorno sem uso do Morse. Do fonte saíram o
  diagnóstico DIAG_RX (ele usava o byte do envio armado e, compilado, poderia transmitir sozinho), o envio do
  APRS pelo gerador de tom que só os testes ainda usavam, as chaves de diagnóstico e as sempre ligadas dos
  scripts, macros sem uso e o `tests/teste.c`. A limpeza do fonte não mudou nenhum byte do firmware. O
  `conferir.py` passou a achar cada item do menu pelo título e pelo set.
- **A pilha.** A rotina que abre o histórico do APRS ficou fora do laço: menor sem a conversão, ela passou a
  ser colada nele, e as variáveis dela levavam o laço a 744 B, acima dos 740 de fábrica. Fora dele, o laço
  ficou em 728 B (eram 736).
- **O que sobra:** 22 B no fim da imagem, 54 B na faixa livre e 392 B no espaço das vozes (o C0 e o C1), que só
  o espectro usa.

## V3.0T — 31/10 — APRS e Morse, o EQ, a barra S e a pasta AUDIO

A v110 virou a **V3.0T**: `firmware/releases/BJ8300_BANK_v3.0T.anc` (sha256 `8a6c9425…`, o mesmo arquivo; o item
VERSION já mostrava V3.0T desde a v76). É a V2.9T com as pastas APRS e MORSE (o envio pela entrada do
microfone, a recepção com o FILTER, a decodificação, o ack e o histórico), o EQ, a barra S, a pasta AUDIO
(EXPANDER, NOISE GATE e DE-EMPHASIS), a NOISE REDUCTION com níveis, o LIGHT PWM, o MODEM GAIN, o NO TX e a
gravação no OK. Lançada a pedido do dono antes de a v110 ser gravada: as funções foram testadas nas versões de
teste, e a v110 corrige a barra S no PTT e a escala. O módulo do CHIRP passou a `bj8300_v3.0TEMPRA.py` (modelo
`BJ8300_v3.0TEMPRA`), e as imagens salvas com o `BJ8300_v2.9TEMPRA` abrem nele (`MODEL_COMPAT`). No README, a
tabela de recursos ganhou uma coluna com uma tela de cada, e as telas foram refeitas pela prévia, com as cenas
novas da pasta AUDIO e do EQ. Publicada no
[release V3.0T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.0T), com o módulo do
CHIRP, o gravador e o driver do cabo.

## Driver do CHIRP — 31/10 — as pastas APRS e Morse, e o APRS DECODE

O módulo lê e grava os registros do Morse (`0xD4000`: a mensagem, a velocidade e o tom) e do APRS (`0xD5000`:
o indicativo, o SSID, o PATH, o destinatário e a mensagem), um bloco de 64 B cada na imagem, depois do VFO C, e
mostra o APRS DECODE (`0x903F`). Ficam em Settings > APRS e Settings > Morse. Como no rádio, o indicativo e o
destinatário vão em maiúsculas, só com letras e números (e o `-` no destinatário), a mensagem do Morse só com o
que tem código, e o número da mensagem do APRS anda quando o destinatário ou o texto mudam. Gravar os dois
precisa do firmware v110: até a v109 o cabo ignora o bloco, e o driver avisa. Uma imagem salva antes não mexe
nos registros do rádio. O EQ ainda não está no CHIRP: mora em `0x9040`, fora dos 64 B de ajustes que o cabo
transfere. O `teste_chirp_real` ganhou os testes 11 a 11k e o `teste_clonagem` os 8 a 8h, com o rádio simulado
gravando até `0xD5FFF`.

## v110 — 31/10 — a barra S no PTT, o chiado no S1, 24 segmentos e o cabo com o Morse e o APRS (a testar)

`BJ8300_BANK_v110.anc` (sha256 `8a6c9425…`), fora de `firmware/releases/` como as outras de teste. Com a v109 o
dono viu a barra parada no PTT e o chiado em S6. Transmitindo, a barra não lia o microfone: o medidor desistia
pelo byte do estado do TX antes de conferir o TX. A escala agora começa o S1 no primeiro degrau de fábrica de
cada faixa, que fica no chiado, e a barra tem 24 segmentos: 2 por S até o S9 e 1 por 10 dB acima, até S9+60,
verde até o S3, amarelo até o S8 e vermelho do S9 para cima, a pedido do dono. O nível do microfone vai de 4 em
4 dB, com a escala ainda a conferir. O cabo passou a gravar os registros do Morse e do APRS, para o CHIRP.
[Seção 27](engenharia-reversa.md#27-o-equalizador-e-o-medidor-s-v108-a-v110).

## v109 — 31/10 — a barra S (testada)

`BJ8300_BANK_v109.anc` (sha256 `e6d63a81…`). O medidor de fábrica tinha 5 degraus e enchia a barra entre −117
e −96 dBm. A v109 lê o RSSI 4 vezes por segundo e mostra S1 a S9 e S9+10 a S9+50, com o texto à direita da
barra no SINGLE, no DUAL (o cartão e o compacto) e no TRIPLE (na faixa âmbar de quem recebe, no lugar do
canal); transmitindo, o nível do microfone, com a potência na etiqueta H/M/L. No rádio, a barra ficou parada
no PTT e o chiado deu S6 (a v110 conserta os dois). [Seção 27](engenharia-reversa.md#27-o-equalizador-e-o-medidor-s-v108-a-v110).

## v108 — 31/10 — o EQ: graves e agudos na recepção e na transmissão (a testar)

`BJ8300_BANK_v108.anc` (sha256 `de78ceab…`). EQ BASS e EQ TREBLE nas pastas AUDIO (a recepção) e MIC (a
transmissão), com o DEFAULT primeiro (o que a fábrica faz) e o resto em ordem: graves de −3 a +4 dB e agudos de
−1 a +4 dB. A tabela de cada passo vem de um bloco desligado do firmware do OneOfEleven para o UV-K5, e a
linha de −1 dB dos graves é exatamente o que a partida de fábrica grava. Grava no OK, como todo ajuste.
[Seção 27](engenharia-reversa.md#27-o-equalizador-e-o-medidor-s-v108-a-v110).

## v105 a v107 — 31/10 — os fluxos inteiros da recepção do APRS (diagnósticos, não lançados)

A v105 testou o filtro largo e a DE-EMPHASIS em OFF na recepção normal, com o APRSdroid ouvindo o alto-falante:
nada mudou. A v106 e a v107 (sha256 `118d224f…`) voltaram à captura crua da v92, e a v107 guardou o fluxo
inteiro de cada sync. O erro está nos bits que o modem do chip decide, já no primeiro byte depois do
preâmbulo, e nenhuma das ideias de contorno tem onde agir. A recepção ficou a da v104.
[Seção 24](engenharia-reversa.md#os-fluxos-inteiros-de-cada-sync-v105-a-v107-diagnóstico).

## v102 a v104 — 31/10 — o FILTER do APRS RX e a tela nova dele

`BJ8300_BANK_v104.anc` (sha256 `11f9f201…`). A tela do APRS RX abre sempre com o FILTER: FM, sem scramble nem
compressor, o filtro largo do espectro e o cancelamento de corrente contínua, e na saída tudo volta como
estava. Saíram as teclas do ganho (#) e do filtro (0). O rodapé virou células (SYNC, BAD em vermelho, FIX em
verde), a mensagem cortada ganha a etiqueta MORE em vermelho, e o HOLD e o EXIT dividem uma etiqueta preta,
antes do CLR. [Seção 24](engenharia-reversa.md#o-filter-do-aprs-rx-v102-a-v104).

## v100 e v101 — 31/10 — a NOISE GATE fica, e o OK grava (em teste)

`BJ8300_BANK_v101.anc` (sha256 `d9f94f2d…`), fora de `firmware/releases/` como as outras de teste. O dono viu o
SQL em 0 voltar a 1 depois de desligar o rádio. A causa é de fábrica: os ajustes do menu só iam para o chip ao
fechar o menu, e desligado com ele aberto, mesmo numa pasta, o que mudou se perdia. Desde a v101, cada OK que
confirma uma edição grava na hora o que a saída do menu gravaria: o log dos ajustes e o canal ou o VFO do lado,
só o que mudou. A auditoria de todos os itens achou um defeito nosso: a conferência dos ajustes na partida
zerava o byte da NOISE GATE, que voltava ao padrão a cada partida; a v100 (só essa correção, sha256
`127ba2a7…`, nunca gravada) a desligou para esse byte. Saiu também o diagnóstico do COMBO, e a recepção do APRS
é a da v88. O `build.sh` e o `conferir.py` passaram a usar o firmware original do próprio repositório
(`firmware/original/`), e não mais uma cópia fora dele. [Seção 26](engenharia-reversa.md#26-os-ajustes-que-se-perdiam-a-noise-gate-e-a-gravação-no-ok-v100-e-v101).

## v93 a v99 — 30 e 31/10 — o fim dos diagnósticos da recepção do APRS (não lançadas)

O modem a 2400 e a 4800 bps (v93; os tons escalam junto e os bits saem ao acaso), os registradores de medição do
BK4819 (v94 e v95; nenhum traz o áudio), os pinos pelo ADC do JieLi (v96; nenhum recebe o áudio, nem mudo nem
com o alto-falante ligado), o AFC e o filtro de corrente contínua (v97) e um COMBO com o filtro de RF no
máximo, o cancelamento de corrente contínua e as bandas do modem (v98 e v99): nenhum mudou a recepção além do
acaso. A v93 também passou o envio antigo pelo gerador de tom para os testes do PC (uns 260 B a mais no
`.livre`). O firmware de fábrica traz um segundo receptor, um Si473x, para LW, MW e SW. A recepção ficou a da
v88. [Seção 24](engenharia-reversa.md#o-limite-do-modem-na-recepção-v89-a-v99).

## v89 a v92 — 30/10 — diagnósticos da recepção do APRS (não lançadas)

A v89 mostrava no menu os registradores das portas A e B (só leitura), para achar uma entrada de linha do
JieLi com o áudio recebido; a v90 e a v91 deixavam a tecla 0 do APRS RX trocar o `0x43` (filtros e ganho
depois do demodulador); a v92 gravava no chip de dados os bits crus de cada sync, lidos depois pelo cabo. O
resultado: nenhum pino livre comprovado para o áudio, os ajustes do `0x43` mudam o som e não a decodificação,
e o modem do chip erra bits no meio dos pacotes (o teto dele com o APRS). A recepção ficou a da v88.
[Seção 24](engenharia-reversa.md#o-limite-do-modem-na-recepção-v89-a-v99).

## v88 — 30/10 — o APRS sai pelo microfone (testada)

`firmware/releases/BJ8300_BANK_v88.anc` (sha256 `0e15392f…`). O envio do APRS (a mensagem e o ack) sai como de um
TNC de placa de som: o JieLi gera o AFSK em amostras de 16 kHz no lugar das do microfone, e elas vão pelo DAC
à entrada de microfone do BK4819, com o ADC do microfone do chip religado durante o pacote (o passo 3 da TX o
desliga). Testada: o APRSdroid, ouvindo um Baofeng ao lado, leu de primeira, mesmo com o volume do Baofeng
quase no mínimo. [Seção 24](engenharia-reversa.md#o-envio-pelo-microfone-v86-a-v88).

## v87 — 30/10 — diagnóstico do envio pelo microfone (não lançada)

O PTT de voz saía como um tom de 1 kHz pelo DAC, e o SEND terminava com bipes que diziam se os blocos do
microfone tinham chegado. Mostrou que o DAC chega ao microfone do BK4819 e que os blocos chegam durante o
envio: faltava o ADC do microfone do chip, que o passo 3 da TX desliga.

## v86 — 30/10 — o APRS pelo DAC, a primeira tentativa (não lançada)

O AFSK gerado no JieLi no lugar das amostras do microfone. No ar, só portadora muda.

## v85 — 30/10 — a DE-EMPHASIS na pasta AUDIO, e o envio do APRS de volta ao da v83 (a testar)

`firmware/releases/BJ8300_BANK_v85.anc` (sha256 `14199f1f…`). AUDIO > **DE-EMPHASIS**: ON (a de fábrica) e OFF, a
de-ênfase do áudio de RX em FM, guardada no byte do EXPANDER. As variantes T1 a T6 do envio da v84 saíram:
nenhuma foi decodificada. Correção na seção 22: no `0x43`, o `0x3028` é o largo e o `0x4008` o estreito (o
texto os trazia trocados; o rádio está certo). [Seção 25](engenharia-reversa.md#a-de-emphasis-v85),
[seção 24](engenharia-reversa.md#o-aprsdroid-o-direwolf-e-o-envio-v84-experimental).

## Driver do CHIRP — 30/10 — a De-emphasis

- **De-emphasis** (On, Off), depois da Noise gate, nos bits 3:2 do `0x9034` (firmware v85). O Expander e ela
  gravam cada um o seu campo sem mexer no outro, e a marca do byte passou a ser o nibble alto.
- O `teste_chirp_real` ganhou a `10zo` e a `10zp`, e a `10p` conta a De-emphasis.

## v84 — 30/10 — variantes do envio do APRS e o RX FILTER (experimental, não lançada)

Cada envio de mensagem usava uma variante (T1 a T6: o ganho do tom, os passa-baixas do TX e a pré-ênfase no
próprio envio), com a etiqueta no fim do texto, e a pasta AUDIO tinha o RX FILTER (DEFAULT, DE-EMPH e
NO 3K LPF, no `0x2B`). Nenhuma variante foi lida pelo APRSdroid; o RX FILTER mostrou a de-ênfase de fábrica
ligada e virou a DE-EMPHASIS da v85. [Seção 24](engenharia-reversa.md#o-aprsdroid-o-direwolf-e-o-envio-v84-experimental).

## v83 — 29/10 — DR e TR na barra, e as pastas MORSE e APRS sem o prefixo (a testar)

`firmware/releases/BJ8300_BANK_v83.anc` (sha256 `46d66db6…`). A pedido do dono: a escuta ligada aparece na barra
de cima como **DR** no DUAL e **TR** no TRIPLE (era DW nos dois), e os itens das pastas MORSE e APRS perderam o
prefixo, que a pasta já diz (MESSAGE, SEND, SPEED, TONE; CALLSIGN, DECODE, MESSAGE, PATH, RX, SEND, SSID, TO).
[Seção 25](engenharia-reversa.md#a-nr-com-níveis-na-pasta-mic-v80).

## Driver do CHIRP — 29/10 — a Noise reduction e a Noise gate em ordem, e o Mid

- A **Noise reduction** e a **Noise gate** vão na ordem de quanto cortam, como no menu do rádio (firmware
  v82): Off, Low, Mid, Default, High e Off, Low, Default, Mid, High. Gravam o código, não a posição.
- O **Modem gain** mostra Mid, e não Medium.
- O `teste_chirp_real` ganhou a `10zn`, e a `10c4` a `10c6` passaram a usar os nomes da lista.

## v82 — 29/10 — o NO TX no lugar certo, os níveis em ordem, o MID e o TDR depois do RESET (a testar)

`firmware/releases/BJ8300_BANK_v82.anc` (sha256 `f124825e…`). A pedido do dono: o **NO TX** do canal sem TX vai
no lugar da linha de TX no SINGLE e fica nas etiquetas, depois do AM, no DUAL, no TRIPLE e no resumo do menu;
as opções da NOISE GATE (OFF, LOW, DEFAULT, MID, HIGH) e da NR (OFF, LOW, MID, DEFAULT, HIGH) vão em ordem de
quanto cortam, com os mesmos códigos gravados; e o ganho médio do modem aparece como MID, no menu e na tela do
APRS. Mapeado o RESET de fábrica (VFO e ALL): nenhum dos dois toca nos nossos setores, os itens novos voltam
ao padrão de hoje, e com o WATCH em SINGLE o TDR, que o reset liga, volta a 0.
[Seção 25](engenharia-reversa.md#a-nr-com-níveis-na-pasta-mic-v80).

## v81 — 29/10 — o canal sem TX com NO TX, e a NOISE GATE mais suave no MID e no HIGH (a testar)

`firmware/releases/BJ8300_BANK_v81.anc` (sha256 `70ae32af…`). Nos canais de aviação em AM gravados sem TX, a
tela principal mostrava "+" e, no SINGLE, "TX 1666.66665": o CHIRP grava `0xFFFFFFFF` na frequência de TX, e
a conversão de BCD de fábrica dá 1666,66665 MHz. Agora o TX acima de 999,99999 MHz vale "sem TX": some o
"+" e a linha de TX, e aparece um **NO TX** vermelho nas etiquetas. A NOISE GATE em HIGH (160) deixava o
rádio mudo: o MID e o HIGH baixaram para 76 e 88. O item VERSION mostra V3.0T desde a v76.
[Mapa da tela](mapa-da-tela.md).

## Driver do CHIRP — 29/10 — o Modem gain, o Expander, a Noise gate e os níveis da NR

- No **BJ8300_v2.9TEMPRA Specific**, depois do Light PWM, o **Modem gain** (o `0x903D`, fora do struct de
  ajustes da classe base, lido e gravado como byte cru): Off, Low, Medium e High, como o MODEM GAIN da
  CALIBRATION (firmware v73). Sem a marca `0xA0` (o rádio que nunca o mudou), High, o de fábrica.
- Logo depois da **Noise reduction**, o **Expander** (`0x9034`, `0xC0` + o nível: Off, Low, Mid e High) e a
  **Noise gate** (`0x9031`, `0xE8` + a opção: Off, Default, Low, Mid e High), da pasta AUDIO (firmware v79 e
  v80). Sem a marca, o de fábrica, Off e Default. A classe base chama o `0x9031` de noise reduction e o
  `0x9034` de FM interrupt, que não valem no BJ-8300.
- A **Noise reduction** (o `0x9032`) virou lista: Off, Default (o On de fábrica), Low, Mid e High (firmware
  v80); acima de 4, como o reset de fábrica deixa, Default.
- O `teste_chirp_real` ganhou a `10ze` a `10zm`.

## v80 — 29/10 — a NR com níveis na pasta MIC, a NOISE GATE com cinco opções e as etiquetas coloridas (a testar)

`firmware/releases/BJ8300_BANK_v80.anc` (sha256 `812bd533…`). A pedido do dono: a NOISE REDUCTION, que é a do
microfone, passa à pasta MIC com OFF, DEFAULT (o ligado de fábrica), LOW, MID e HIGH, que mudam o quanto ela
corta; a NOISE GATE ganha o MID (OFF, DEFAULT, LOW, MID e HIGH); e as duas aparecem na barra de cima como NR
e NG, na cor de sempre no DEFAULT e verde, amarela e vermelha no LOW, MID e HIGH. Os padrões continuam os de
fábrica.
[Seção 25](engenharia-reversa.md#a-nr-com-níveis-na-pasta-mic-v80).

## v79 — 29/10 — a pasta AUDIO com o EXPANDER e a NOISE GATE (a testar)

`firmware/releases/BJ8300_BANK_v79.anc` (sha256 `557f2752…`). A pedido do dono, a pasta AUDIO ganha o
EXPANDER (o expansor do áudio de RX, OFF, LOW, MID e HIGH, como o COMPRESSOR) e a NOISE GATE (a porta de
ruído do áudio de RX: DEFAULT, o de hoje, OFF, LOW e HIGH). Sem mexer neles, o rádio fica como sempre
foi. E a documentação se corrige: o que ela chamava de NR no chip é a
configuração do AM, e a NOISE REDUCTION de verdade é a redução de ruído do microfone, no TX, feita pelo
processador. O áudio recebido não passa por ele.
[Seção 25](engenharia-reversa.md#25-a-pasta-audio-o-expander-e-a-noise-gate-e-o-que-é-a-nr-v79).

## v78 — 29/10 — só o A no SINGLE, e os modos da v77 fora (a testar)

`firmware/releases/BJ8300_BANK_v78.anc` (sha256 `68bf2d45…`). A pedido do dono, o WATCH em SINGLE fica sempre
no A: a tecla A/B não leva mais ao B nem à C, e o WATCH posto em SINGLE com o B ou a C em evidência volta
ao A quando o menu fecha. Os dez modos do modem da v77 não decodificaram mais que o de sempre e saíram.
Quatro gravações do ar feitas pelo celular não decodificaram nem num demodulador em software: o próximo
passo é medir o sinal sem o caminho acústico.
[Seção 18](engenharia-reversa.md#18-a-dupla-escuta-e-o-triple-v42-a-v51) e
[seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v77 — 29/10 — os modos do modem na tecla 0, para testar no ar (experimental)

`firmware/releases/BJ8300_BANK_v77.anc` (sha256 `33d4bf71…`). Na v75, o MODEM GAIN em MEDIUM foi o melhor, e
mesmo assim a maior parte dos pacotes ouvidos não vira quadro: o modem do chip só conhece pares fixos de
tom na recepção, e nenhum é o 1200/2200 do APRS. A tecla 0 do APRS RX passa por 10 modos do modem, o de
antes (M1) e nove combinações do registrador 0x58 nunca testadas (bits sem documentação, as bandas do NOAA
SAME e a sem nome, e os modos de RX sem documentação), com uma etiqueta `M1` a `M10` na barra de cima ao
lado do ganho. É para achar no ar se algum decodifica mais que o M1.
[Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v76 — 29/10 — o Mic-E, a posição comprimida, o tempo e os objetos decodificados, e a V3.0T (a testar)

`firmware/releases/BJ8300_BANK_v76.anc` (sha256 `1fe18080…`). A pedido do dono, os formatos do APRS que
chegavam ilegíveis saem decodificados: o Mic-E (o dos rádios Kenwood e Yaesu, inclusive o que vem por
igate), a posição comprimida, o rumo e a velocidade em km/h, o PHG dos digipeaters, a altitude em metros, as
estações de tempo (temperatura, umidade, pressão e vento) e os objetos e itens. O item APRS DECODE mostra a
info como veio, para conferir. Para caber na pilha, o registro em montagem passou para a memória de vídeo,
como o firmware de fábrica faz ao regravar canal. O item VERSION mostra V3.0T.
[Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v75 — 29/10 — o ack automático, o histórico em anel e sem cópias, a tela apagada no * e as setas que repetem (a testar)

`firmware/releases/BJ8300_BANK_v75.anc` (sha256 `ba8efe26…`). A segunda fase da auditoria e os pedidos do dono
para a tela do RX. A mensagem para mim com número é confirmada sozinha: a tela sai e o rádio manda o ack. O
SEND repete o mesmo número, o indicativo e o destinatário vão em maiúsculas e só com o que o AX.25 aceita, e
o scramble e o subtom ficam desligados durante o pacote. O histórico virou um anel de dois setores (ficam os
últimos 31 a 62, sem apagar tudo de uma vez), sem as cópias de 30 s, com o setor apagado fora dos bits e o
registro à prova de queda de energia. O laço não espera mais tecla soltar; o `*` apaga a tela e continua
recebendo; a seta segurada repete e o histórico dá a volta; o rodapé ganhou um fundo que se vê. O laço
inteiro roda no PC (`tests/teste_rx.py`).
[Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v74 — 29/10 — o APRS RX sem perder o quadro seguinte, o texto inteiro no OK, e a auditoria (a testar)

`firmware/releases/BJ8300_BANK_v74.anc` (sha256 `84b1d6e2…`). No rádio, a v73 mostrou mais syncs que quadros, e
um texto cortado. A causa do nosso lado: desde a v71, o quadro bom parava a leitura no meio do bloco da
FIFO, e o começo do quadro seguinte da mesma transmissão ia fora. A v74 lê todos os bits, guarda o quadro na
hora e desenha a tela uma faixa por vez; guarda o texto inteiro (até 120 caracteres, num histórico de dois
setores) e o abre no OK; tira o acento das letras; e destaca o quadro selecionado e o rodapé. Uma auditoria
independente do APRS achou o microfone no ar antes do pacote, o preâmbulo do TX na polaridade que o BK4819
não pega, ~1% de quadros errados aceitos pela correção e contadores que mediam outra coisa: os quatro
saíram na v74, junto com ajustes da conversão em texto. O resto da auditoria ficou anotado para a próxima
fase. [Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v73 — 29/10 — o ganho do modem na CALIBRATION, e o APRS RX troca de ganho no # (a testar)

`firmware/releases/BJ8300_BANK_v73.anc` (sha256 `9a49fb6c…`). A pedido do dono, o ganho de entrada do modem
virou o item **MODEM GAIN** da pasta CALIBRATION (OFF, LOW, MEDIUM e HIGH; HIGH, o de fábrica, enquanto o
item nunca for mudado). O APRS RX entra com ele, o `#` troca o ganho só ali para comparar (no lugar dos modos
M1 a M4), e a saída deixa o modem desligado como o roger de fábrica, agora devolvendo também os limites da
FIFO (`0x5E`). [Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v72 — 29/10 — o EXIT segurado no editor sai de verdade, e a tela do RX responde na hora (não gravada: a v73 a inclui)

`firmware/releases/BJ8300_BANK_v72.anc` (sha256 `2dcc2550…`). No rádio, a v71 decodificou uns metade dos
pacotes no modo 1 (o resto quase todo em BAD; os modos sem o de-ênfase iguais aos com ele, e o 1200/2400
pior), e o EXIT segurado no editor não saía. A causa: a fábrica só manda o toque curto de uma tecla quando
ela é solta, e o gancho da v70 na rotina do EXIT nunca a via apertada. A v72 vigia o EXIT na leitura das
teclas do laço: aos 0,6 s no editor, sai sem salvar com a tecla ainda apertada. Na tela do APRS RX, o EXIT
segurado apaga o histórico e a tela já mostra na hora, antes de soltar.
[Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v71 — 29/10 — o APRS RX nas duas polaridades do preâmbulo, o MDF no alto, o EXIT segurado apaga o histórico (testada: a v72 conta o resultado)

`firmware/releases/BJ8300_BANK_v71.anc` (sha256 `0496be72…`). No rádio, a v70 só decodificava as mesmas
estações, e em ~95% dos pacotes nem o SYNC subia; os modos 2 a 4 não ajudaram. WAVs tocados num Baofeng
mostraram a causa: o chip só sincroniza no preâmbulo parado em 1200 Hz, e a outra metade dos transmissores
para em 2200 Hz. A v71 procura as duas polaridades (troca o padrão do sync a cada 50 ms), segue capturando
depois do sync (os quadros seguintes vêm pelos mesmos bits, de qualquer polaridade), separa os syncs das
duas no contador, troca os modos por variações do 1 (1200/2400 e sem o de-ênfase), mostra o pacote de igate
pela estação de dentro, põe no alto o canal como o MDF pede e, a pedido do dono, o EXIT segurado apaga o
histórico. [Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## v70 — 29/10 — a recepção do APRS de qualquer tamanho, com correção, contadores e histórico, e o EXIT segurado (testada: a v71 conta o resultado)

`firmware/releases/BJ8300_BANK_v70.anc` (sha256 `0cb2b580…`). No rádio, a v69 decodificou do ar um beacon
real (PY2ARS-14, "REDE APRS-SP-C"), mas só esse do tráfego do canal. A causa do nosso lado: o decodificador
descartava todo quadro com mais de 128 B. Na v70 o FCS é calculado byte a byte (qualquer tamanho), o quadro
com o FCS errado passa pela correção de um bit ou de dois vizinhos (como o Direwolf), a tela mostra os
syncs, os quadros com FCS errado e os consertados, a tecla # troca entre quatro modos do modem para
comparar, a posição sai em graus com o símbolo, as mensagens com origem e destino, e os pacotes vão para um
histórico de 63 na flash, que as setas rolam. E, a pedido do dono, segurar o EXIT no editor de texto sai sem
salvar (o EXIT curto continua apagando a última letra). [Seção 24](engenharia-reversa.md#24-morse-e-aprs-v65).

## Driver do CHIRP — 29/10 — o Light PWM

- No **BJ8300_v2.9TEMPRA Specific**, depois do Brightness, o **Light PWM** (o `0x903B`): 240 Hz, 580 Hz,
  1 kHz, 5 kHz e 25 kHz, em ordem de frequência, como no menu do rádio. A lista grava o valor do rádio, não
  a posição (240 Hz = 3, 580 Hz = 4, 1 kHz = 0, 5 kHz = 1, 25 kHz = 2), e valor fora da faixa (o 189 do
  reset de fábrica) lê 240 Hz, o padrão da v69.
- O `teste_chirp_real` ganhou a `10za` a `10zd`.

## v69 — 29/10 — o LIGHT PWM em 240 Hz de padrão, e meio segundo de portadora antes do APRS (a testar)

`firmware/releases/BJ8300_BANK_v69.anc` (sha256 `5936c260…`). O teste da v68: a 240 Hz, "não deu
cintilação e não deu interferência". Ele vira o padrão: valor fora da faixa (o reset de fábrica deixa 189
no `0x903B`) vale 240 Hz, e os valores já gravados continuam os mesmos. E, a pedido do dono, o APRS ganhou
0,5 s de portadora sem modulação antes das flags, para o rádio do outro lado (economia de bateria, squelch
lento) abrir antes do pacote.

## v68 — 29/10 — o LIGHT PWM também em 240 e 580 Hz ✔️ testada: 240 Hz sem cintilação nem interferência

`firmware/releases/BJ8300_BANK_v68.anc` (sha256 `5125f62b…`). A 1 kHz o rádio encostado ainda pegou
interferência. A pedido do dono, o LIGHT PWM ganhou 240 Hz e 580 Hz, para comparar; o menu mostra as cinco
em ordem de frequência, e os valores já gravados continuam os mesmos (1 kHz segue o padrão).

## v67 — 29/10 — o LIGHT PWM em 1 kHz, sem o teste da força do pino ✔️ testada: 1 kHz ainda com interferência

`firmware/releases/BJ8300_BANK_v67.anc` (sha256 `77d092dd…`). O teste da v66: o LIGHT DRIVE (a força do
pino da luz) não mudou nada na luz, e saiu; o pino fica como o de fábrica. O LIGHT PWM a 1 kHz não deu
interferência no rádio encostado ("ficou melhor e não gerou interferência"), e fica como ajuste de verdade,
na pasta CALIBRATION, com 1 kHz de padrão: gravado no `0x903B` (1 kHz, 5 kHz ou 25 kHz). O resto é a v65
(Morse e APRS), ainda em teste.

## v66 — 29/10 — a v65 e o teste das bordas da luz ✔️ testada: a força do pino não mudou nada, 1 kHz sem interferência

`firmware/releases/BJ8300_BANK_v66.anc` (sha256 `44586860…`). A v65 com dois itens provisórios na pasta
CALIBRATION, para achar o que tira a interferência do PWM da luz num rádio encostado: o **LIGHT PWM**
(25 kHz, 5 kHz ou 1 kHz) e o **LIGHT DRIVE** (a força de saída do pino da luz, as quatro combinações do
HD0 e do HD, mostrando ao abrir a que está no pino). Nada é gravado: ao religar, volta tudo. Só valem com
a luz abaixo de 100%. [Seção 23](engenharia-reversa.md#23-a-luz-da-tela-por-pwm-v60-diagnóstico).

## v65 — 29/10 — as pastas MORSE e APRS (substituída pela v66, sem ser gravada)

`firmware/releases/BJ8300_BANK_v65.anc` (sha256 `2e297940…`). O dono pediu Morse e APRS por serem padrões:
o rádio passa a conversar com qualquer outro, de qualquer marca e firmware. Detalhes na
[seção 24](engenharia-reversa.md#24-morse-e-aprs-v65) da engenharia reversa.

- **Pasta MORSE:** MORSE MESSAGE (até 37 letras), MORSE SEND, MORSE SPEED (5 a 40 wpm) e MORSE TONE
  (400 a 1200 Hz). O Morse sai em FM pelo gerador de tom, como o roger.
- **Pasta APRS:** APRS CALLSIGN, APRS SSID, APRS TO (o destinatário; vazio manda status), APRS MESSAGE,
  APRS SEND, APRS PATH (WIDE1-1, WIDE1-1,WIDE2-1 ou nenhum) e APRS RX. O envio é o AX.25 do APRS em AFSK
  Bell 202 (1200/2200 Hz) pelo gerador de tom, com o tempo de cada bit tirado do TIMER1; a recepção usa o
  modem FSK do chip em captura crua, e a decodificação (NRZI, destuffing, FCS) é nossa.
- **O envio pela TX de fábrica:** o SEND só arma; um gancho na ida do PTT liga a TX como o PTT (o menu
  fecha, como com o PTT no menu) e outro no fim da TX toca a mensagem no lugar do roger. O PTT ou qualquer
  tecla param o Morse no meio.
- **O editor de texto vai a 37 caracteres** (o maior que cabe na RAM dele), mostra o que não cabe numa
  linha em duas, e a tecla 0 ganhou o espaço no primeiro toque e o `- / = + @`.
- O Morse, o pacote, o AFSK e o decodificador foram conferidos no PC contra implementações independentes
  (`tests/teste_mensagem.py`). No rádio falta provar: a recepção pelo modem do chip (o espaço do APRS é
  2200 Hz e o modem é 1200/1800) e o AFSK num receptor de verdade.
- O `pilha.py` trata o salto do nosso código para outra rotina como o de fábrica (a V2.9T dá os mesmos
  números com ele).

## V2.9T — 29/10 — a pasta MIC, a CALIBRATION, o brilho da tela e quem recebe no menu ✅

A v64 virou a **V2.9T**: `firmware/releases/BJ8300_BANK_v2.9T.anc` (sha256 `f782e4a6…`, o mesmo
arquivo; a v64 já saiu com o nome V2.9T). Testada no rádio: "funcionou perfeito o que precisávamos".
É a V2.8T com a pasta MIC (COMPRESSOR, MIC AGC e o MIC GAIN, que saiu do TX), a pasta CALIBRATION com
o CRYSTAL FINE, o BRIGHTNESS no DISPLAY, quem recebe numa caixa âmbar na barra de cima com o menu
aberto (sem o bloco antigo por cima do menu) e o driver do CHIRP em Bajeton (`bj8300_v2.9TEMPRA.py`).

Publicada no [release V2.9T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.9T), com o módulo do CHIRP, o gravador e o driver do cabo. O
README aponta para ela, mostra as 15 pastas e as telas novas (quem recebe, a pasta MIC e o CRYSTAL
FINE) e mantém a V2.8T entre as anteriores.

## Driver do CHIRP — 29/10 — o nome da V2.9T, em Bajeton, e os ajustes novos

- O módulo virou `chirp/bj8300_v2.9TEMPRA.py`, e o modelo no CHIRP, `Bajeton → BJ8300_v2.9TEMPRA`: o
  dono pediu que ele saísse na lista do Bajeton, e não na do Baojie. O `MODEL_COMPAT` aceita as
  imagens salvas como Baojie (do v1.0T ao `BJ8300_v2.8TEMPRA`) e como Bajeton, e todas abrem neste.
- No **BJ8300_v2.9TEMPRA Specific**, depois do Mic Gain: o **Compressor** (`0x9035`), o **Mic AGC**
  (`0x9036`), o **Crystal fine** (`0x9037..0x9038`, em Hz, de −2000 a +2000 de 10 em 10) e o
  **Brightness** (`0x9039`). O que o reset de fábrica deixa nesses bytes (197, 181, `0xC4C0` e 163) lê
  Off, On, 0 e 100%, como o firmware.
- O `teste_chirp_real` ganhou a `10v` a `10z` (os ajustes novos) e a `2c6` a `2c8` (as imagens Baojie
  e Bajeton).

## v64 — 29/10 — o indicador some, redesenhando a barra sempre ✅ (é a V2.9T)

`firmware/releases/BJ8300_BANK_v64.anc` (sha256 `f782e4a6…`), com o nome V2.9T. O diagnóstico respondeu (fotos do
dono, com o menu aberto): parado, `E3 A0 F0 G0 28`; recebendo, `● RX E4 A1 F1 G0 41`; depois do PTT do outro
rádio, `E3 A0 F0 G0 5x`. O contador continuou andando, então a leitura do nível segue sendo chamada depois da
recepção (perto de uma vez por segundo), e o estado e o pedido do amplificador voltam ao normal na hora. O
defeito era a marca do que a barra mostra: a v62 e a v63 a guardavam em `b[0x7031]`, o nível do medidor já
desenhado, e o firmware o zera por conta própria (`b[0x7031] = 255` em `0x01E45A70`, que o laço chama em
`0x01E46F52`). Com a marca zerada, o indicador achava a barra limpa e não a redesenhava. Agora, no menu, o
`b_sinal` redesenha a barra em toda chamada, sem marca nenhuma, como o diagnóstico fez no rádio; o
`b[0x7031]` volta a ser só do firmware.

O build passou ("tudo certo", com a pilha da etapa 6 igual à de fábrica) e é reprodutível.

## Repositório — 29/10 — compila sozinho, e o diagnóstico do fim da recepção

- **Compilar sem instalar o compilador.** O dono pediu que uma pessoa leiga consiga compilar com tudo
  à mão. Os cinco executáveis da toolchain JieLi 2.5.3 que o build usa (37 MB dos 155 MB da
  instalação) foram para `tools/jl-toolchain-2.5.3`, com o `SHA256SUMS` e a origem no `LEIA-ME.md`;
  compilar com só eles dá o mesmo firmware, byte a byte. O `build.sh` e o `desmonta.sh` os usam (ou a
  pasta da variável `JL_TOOLCHAIN`), e o build confere o sha256 deles e o Python antes de compilar. O
  `compilar.bat`, na raiz, compila com dois cliques e diz o que falta se o Git ou o Python não
  estiverem instalados. Uma cópia só com os arquivos do repositório, sem a pasta de build e sem nada
  em `C:\tools`, compilou a v63 igual.
- **A pilha no build.** Os scripts que medem a pilha moravam no rascunho de sessões antigas; agora são
  o `firmware/scripts/pilha_fabrica.py` e o `pilha.py`, e o build os roda no fim (a etapa 6: as três
  raízes e o pior get/set/exibe dos menus) e para se algum passar do de fábrica. O desmontado de
  fábrica (`build/app.dis`) é gerado na primeira vez.
- **Os scripts de análise** desta rodada entraram em `firmware/scripts`: `contexto.py` (quem chama um
  endereço, com os argumentos), `fluxo.py` (os caminhos dentro de uma rotina) e `escritas.py` (quem lê
  ou grava um endereço de RAM, a validar antes num endereço conhecido).
- O README explica a compilação passo a passo, para quem nunca compilou nada.

**Diagnóstico do fim da recepção** (`firmware/releases/BJ8300_DIAG_RX.anc`, sha256 `7a81c174…`): com a
v63, o indicador em âmbar aparecia mas ainda não sumia no fim da recepção. Com `-DDIAG_RX` (o `build.sh`
aceita `CFLAGS_EXTRA`), no menu a barra mostra, no lugar dos ícones, o estado da recepção (E), o pedido
do amplificador da recepção (A), os sinalizadores `b[0x1536F]` (F) e `b[0x15368]` (G) e um contador
que anda a cada chamada do `b_sinal` (no `0x903A` dos ajustes, livre pela varredura validada), e o
`b_sinal` redesenha a barra em toda chamada. Sem a opção, o firmware sai igual à v63.

## v63 — 29/10 — o indicador some no fim da recepção, em âmbar, e o nome V2.9T (testada: em âmbar, mas ainda não sumia)

`firmware/releases/BJ8300_BANK_v63.anc` (sha256 `ddabab5a…`). O dono, com a v62: "agora ele aparece, mas
quando largo o PTT do outro rádio ele não some ... pra voltar eu tenho que mexer no menu".

- **O indicador some.** A v62 olhava só o estado da recepção (`b[0x15367]` = 4), e no menu ele não
  sai do 4 quando a portadora cai. Do estado 4, o código do laço não chega a nenhuma escrita do
  estado: a volta para a espera acontece dentro de rotinas chamadas. A marca do que a barra mostra
  (`b[0x7031]`) não é a culpada: uma varredura, validada antes nas leituras conhecidas do `0x706D`,
  só acha escritas dela na varredura de canais, no scan QT e na própria leitura do nível. Agora o
  indicador também exige o áudio da recepção aberto: o pedido do amplificador da recepção
  (`b[0x129D4]`, que `PEDE_AMPLI(5)` liga na entrada da recepção, `0x01E47E1A`, antes de pôr o estado
  em 4, e `PEDE_AMPLI(6)` solta quando o sinal cai, `0x01E47A9E`, nos dois sem olhar o modo de tela).
  É o mesmo áudio que se ouve abrir e fechar. A prévia ganhou o byte nas telas 57.
- **Em âmbar**, a pedido do dono: a letra e o texto numa caixa como a faixa que recebe na tela
  principal (o fundo âmbar escuro, o selo âmbar com a letra escura e o texto âmbar), começando depois
  do `● RX`, que fica como estava.
- **O nome V2.9T**, a pedido do dono: o `VERSION` mostra `V2.9T`, e o driver do CHIRP virou
  `chirp/bj8300_v2.9TEMPRA.py` (modelo `Bajeton → BJ8300_v2.9TEMPRA`). As imagens salvas com
  qualquer nome antigo, Baojie ou Bajeton, abrem nele (`teste_chirp_real`: `2c` a `2c8`). O README e o
  release do GitHub vêm quando ela for testada.

O build passou ("tudo certo"), a pilha é a de fábrica nas três raízes e o build é reprodutível.

## v62 — 29/10 — o indicador do menu de verdade, a luz sem PWM a 100% e apagada, e o CHIRP em Bajeton (testada: o indicador aparecia e não sumia)

`firmware/releases/BJ8300_BANK_v62.anc` (sha256 `baa4c988…`): a v61 com três correções, depois dos testes
do dono.

- **O indicador de quem recebe no menu não aparecia** (v59): "aquele tag com o nome do MDF que fica na
  barra quando tá no menu e alguém manda sinal ... não tá saindo, porém parou de aparecer aquela
  mensagem com grafia antiga do canal". A v59 contava com o medidor, mas o laço do sinal só o chama
  nos modos de tela 0 e 3 (`0x01E46216`), e o fim da recepção nem passa por ele. A prévia simulava a
  chamada que o rádio não faz, e por isso mostrava o indicador. Agora ele sai da rotina que lê o nível
  do sinal (`0x01E46166`), que o laço chama a cada 50 voltas em qualquer modo de tela: no menu, um
  desvio na entrada dela compara o estado da recepção (4 = recebendo) com o que a barra mostra e a
  redesenha quando muda, e toda barra desenhada no menu já sai com quem recebe. A prévia deixou de
  chamar o medidor nessas telas e usa o estado da recepção.
- **A interferência da luz escurecida.** O dono, com a v60: "quando eu deixo 2 rádios muito
  próximos ... o Baofeng fica pegando ruído ... e às vezes o próprio Bajeton pega, mas raro", e
  "quando a luz apaga a interferência some". Cada borda do PWM espalha um pouco de RF, que um receptor
  encostado ouve. Agora o PWM só existe com a luz acesa abaixo de 100%: a 100%, o padrão, e com a luz
  apagada, o pino sai do canal e volta a ser saída comum, exatamente como de fábrica, sem borda
  nenhuma. A ajuda do Brightness no CHIRP avisa da interferência.
- **O CHIRP em Bajeton.** A pedido do dono, o fabricante do driver passou de Baojie para Bajeton, a
  marca do rádio, onde o CHIRP também lista o BJ7800. As imagens salvas com Baojie, inclusive as do
  módulo da V2.8T, abrem nele pelo `MODEL_COMPAT` (`teste_chirp_real`: `2c6` e `2c7`). O README muda
  quando a versão for lançada: hoje ele explica o módulo da V2.8T, que é Baojie.

O build passou ("tudo certo", a `4m` com 24 desvios de entrada), a pilha é a de fábrica nas três
raízes (o desvio novo chega a 388 B, dentro dos 620 do laço do sinal) e o build é reprodutível.

## v61 — 28/10 — o BRIGHTNESS (substituída pela v62, sem ser gravada)

`firmware/releases/BJ8300_BANK_v61.anc` (sha256 `19b9a190…`): a v60 com o item **BRIGHTNESS** na pasta
DISPLAY, no lugar do nível fixo do diagnóstico: 100%, 60%, 35%, 20% e 10%, espaçados para o olho e sem
0%, para a tela nunca ficar ilegível. 100% é o padrão, o brilho de fábrica. O nível fica no `0x9039` dos
ajustes (`b[0x14BE5]`), livre como os da v59; o RESET de fábrica deixa 163 nele, que vale 100%. Ele
vale na partida, no set do item (a luz está acesa no menu, e muda na hora) e quando os ajustes mudam por
fora do menu. O driver do CHIRP ganhou o Brightness, logo depois do Crystal fine (`teste_chirp_real`:
`10y` e `10z`), e a prévia, a tela 58.

**A prova dos bytes livres, refeita.** A varredura da v59 que dizia que nada lê nem grava o `0x9035` ao
`0x9038` procurava o endereço errado: o deslocamento foi somado de cabeça (`0x14680` + 2401 =
`0x14FE1`; o certo é + 1377, `0x14BE1`). O código estava certo, só a prova não valia. Refeita por script
para o `0x9035` ao `0x9039` (a constante, o deslocamento de `0x14680`, meia palavra e palavra), ela não
acha nada, e a mesma varredura acha os quatro usos reais do byte vizinho do NOISE REDUCTION
(`0x14BDE`), o que mostra que ela funciona.

O build passou ("tudo certo"), a pilha é a de fábrica nas três raízes e o build é reprodutível.

## v60 — 28/10 — diagnóstico da luz por PWM, nível fixo em 25% ✔️ testada

`firmware/releases/BJ8300_DIAG_LUZ25.anc` (sha256 `f914160a…`): é a v59 com a luz da tela por PWM, num
nível fixo de 25%, sem item no menu. O dono pediu um ajuste de intensidade; o PWM sai de um
temporizador que o firmware não usa e chega ao pino da luz por um canal de saída do chip, e o que não
dá para responder no desmontado, só no rádio: se a luz escurece sem piscar, se o PWM faz zumbido no
áudio do RX ou do TX, e como ela se comporta no ABR, no SAVE e na volta do modo de gravação. Se der
certo, o item BRIGHTNESS entra na pasta DISPLAY. O que foi provado antes de montar está na
[engenharia reversa, seção 23](engenharia-reversa.md#23-a-luz-da-tela-por-pwm-v60-diagnóstico).

O build passou ("tudo certo", a `4m` com 23 desvios de entrada), a pilha é a de fábrica nas três
raízes e o build é reprodutível. Testada no rádio: "a luz funcionou, ficou mais fraca e não teve ruído,
nem no rádio, nem no TX, nem no RX".

## v59 — 28/10 — a pasta MIC, a CALIBRATION e o menu recebendo ✔️ testada

Três pedidos do dono numa versão só:

- **O menu recebendo.** Com o menu aberto, ao receber, aparecia por cima da janela de pasta o bloco de
  fábrica do lado em evidência: o selo antigo (a C saía B), o nome e o número do canal. Era a tela
  inteira de fábrica, que o laço do sinal chama recebendo; o gancho dela e o do lado em evidência
  devolviam o desenho à de fábrica fora da tela principal. No menu eles não desenham mais. No lugar,
  como o dono propôs, a barra de cima mostra quem recebe: `● RX`, o selo da letra (A, B ou C) e o nome,
  a frequência ou o número do canal, como o MDF daquele lado pede, no lugar dos ícones, que voltam
  quando o sinal some. O menu não fecha ao receber, e continua só o lado em evidência recebendo, como
  de fábrica: a entrada do menu desarma a dupla escuta, que só arma na tela principal, porque a ida
  dela ao outro lado troca o canal "corrente", que é o que os itens do menu leem e gravam.
- **A pasta MIC:** COMPRESSOR (OFF, LOW, MID e HIGH), MIC AGC (ON e OFF) e o MIC GAIN, que sai do TX. O
  chip de rádio é um BK4819, agora com prova: a tabela que a partida escreve no registrador `0x09` é a
  do UV-K5. Ele tem um compressor no áudio de TX, que o firmware deixa configurado em 2:1 e desligado,
  e o AGC do microfone ligado. LOW, MID e HIGH comprimem 1,33:1, 2:1 e 4:1.
- **A pasta CALIBRATION**, com o CRYSTAL FINE: o ajuste fino do cristal, de −2000 a +2000 Hz em
  435,5 MHz, de 10 em 10, somado à calibração de fábrica, que no rádio de teste é zero (índice 8, sem
  o valor fino). Ele é proporcional à frequência, como o erro de um cristal: +120 Hz em 435,5 MHz são
  +40 Hz em 145 MHz. Em 0, a de fábrica fica exatamente como está. O limite é 4,6 ppm, que em 520 MHz
  dá 2,4 kHz, dentro do canal; a faixa grossa de fábrica é ±4 ppm. Os números digitados não andam
  nele, só as setas.
- **Uma pasta de um item só:** o EXIT editando fecharia o menu inteiro, como num menu rápido de um
  item; um desvio novo (`0x01E4D53C`) o faz voltar à lista da pasta. O menu tem agora 15 pastas.
- Os três ajustes ficam em bytes livres do bloco de ajustes (`0x9035` a `0x9038`), e o que o RESET de
  fábrica deixa neles vale OFF, ON e 0.
- **O driver do CHIRP** ganhou Compressor, Mic AGC e Crystal fine (Hz at 435.5 MHz), logo depois do Mic
  Gain; o `teste_chirp_real` ganhou as `10v` a `10x`.
- **A prévia** acha as pastas e os itens pelo nome (os números mudaram com as pastas novas), desenha o
  medidor do menu como o `b_medidor` (só a barra) e ganhou as telas 53 a 57d.

O build passou ("tudo certo", com a `3b` aceitando a pasta de um item e a `4t` conferindo o desvio
novo), a pilha é a de fábrica nas três raízes, os get, set e exibe novos ficam em até 320 B, e o
sha256 é `d0b9ff28…`. O `VERSION` ainda mostra `V2.8T`. Testada no rádio (com a v60, que a contém): "testei o mic
e o cristal e tudo funcionou". Detalhes na
[engenharia reversa, seção 22](engenharia-reversa.md#22-a-pasta-mic-o-crystal-fine-e-o-menu-recebendo-v59).

## V2.8T — 27/10 — o menu em pastas, com o cartão do 3º item inteiro ✅

A v58 virou a **V2.8T**: `firmware/releases/BJ8300_BANK_v2.8T.anc` (sha256 `11efdc26…`). Testada no rádio: "deu certo
aqui". É a V2.7T com o fundo âmbar do 3º item de cada pasta, e do menu do rádio, inteiro; o menu
`VERSION` mostra `V2.8T` (`0x01E5FD10`). O dono pediu o nome novo depois do teste, e por isso a v58
gravada no rádio ainda mostrava `V2.7T`: fora esse texto, o firmware é o mesmo.

Publicada no [release V2.8T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.8T), junto com o módulo do CHIRP, o gravador e o
driver do cabo. O README aponta para ela, conta a correção no quadro do topo e manteve a V2.7T entre
as anteriores, com o defeito; as telas dos itens e do menu do rádio já tinham sido refeitas com o
cartão inteiro.

## Driver do CHIRP — 27/10 — o nome da V2.8T

- O módulo virou `chirp/bj8300_v2.8TEMPRA.py`, e o modelo no CHIRP, `Baojie → BJ8300_v2.8TEMPRA`. O
  `MODEL_COMPAT` ganhou o `BJ8300_v2.7TEMPRA`, e uma imagem salva com qualquer um dos cinco nomes
  antigos abre neste. O `teste_chirp_real` ganhou a `2c5`.
- Fora o nome, nada mudou: a V2.8T só corrige o desenho do menu.

## v58 — 27/10 — o cartão do 3º item inteiro ✅ (é a V2.8T)

O dono, usando a V2.7T: "sempre no terceiro item de cada menu o fundo âmbar fica pela metade", em
qualquer pasta e também no menu do rádio. A janela de pasta é desenhada em faixas de 32 linhas a
partir de y 16 (16, 48, 80, 112), e cada linha da lista só era desenhada na faixa em que cai o topo
dela (y − 2 a y + 12). O cartão do cursor cobre também a linha do valor, até y + 23: no 3º item ele
vai de y 63 a 87 e atravessa a divisa de y 80, e a faixa de baixo não pintava o que passa dela, a
metade de baixo da linha do valor. Nas outras posições o cartão cabe numa faixa só, ou a faixa de
baixo já desenhava a linha (o 4º item); com a lista rolada, o cursor fica na 5ª linha. Agora a linha
do cursor é desenhada em toda faixa que o cartão toca. O dono confirmou o desenho: o fundo âmbar
cobrindo o item e o valor do "L", quando há valor, agrupa a seleção.

A prévia não pegou porque desenhava em faixas a partir de 0 (0, 32, 64, 96): nela o corte caía no 2º
item (y 64), e passou despercebido nas telas 43 e 45 e nas duas imagens do README tiradas delas. A
prévia agora divide o menu nas mesmas faixas do firmware (a janela de pasta a partir de 16; fora dela
o resumo, o título e cada linha à parte) e ganhou as telas 47b e 51b, com o cursor no 3º item. As
imagens dos itens e do menu do rádio no README foram refeitas.

Testada no rádio: "deu certo aqui". O build passou ("tudo certo"), a pilha é a de fábrica nas três
raízes, os menus ficam em 640 B, e o sha256 é `301a399b…`.

## V2.7T — 26/10 — o menu em pastas ✅

A v57 virou a **V2.7T**: `firmware/releases/BJ8300_BANK_v2.7T.anc` (sha256 `93bf62bb…`). A v56, que já
trazia tudo das v52 a v55, foi testada no rádio ("funcionou", menos o grupo CHANNEL vazio), e a v57 é
ela com essa correção. O menu `VERSION` mostra `V2.7T` (`0x01E5FD10`) desde a v52: o dono pediu o
nome novo junto com as correções.

Publicada no [release V2.7T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.7T), junto com o módulo do CHIRP, o gravador e o
driver do cabo. O README ganhou, em destaque, a seção do menu em pastas, com três telas da prévia (a
escolha do grupo, os itens de um grupo com o valor no "L" e o menu do rádio) e a tabela dos 13
grupos; as duas telas do menu que já estavam lá (a lista e o TX-A/B/C) foram refeitas na janela de
pasta, para não mostrar o menu antigo.

Um relato sem prova: no teste da v56, um texto no formato antigo apareceu uma vez no título e apagou
logo. Não foi achado no desmontado; o dono vai avisar se voltar.

## Driver do CHIRP — 26/10 — o nome da V2.7T

- O módulo virou `chirp/bj8300_v2.7TEMPRA.py`, e o modelo no CHIRP, `Baojie → BJ8300_v2.7TEMPRA`. O
  `MODEL_COMPAT` ganhou o `BJ8300_v2.6TEMPRA`, e uma imagem salva com qualquer um dos quatro nomes
  antigos abre neste. O `teste_chirp_real` ganhou a `2c4`.
- A ajuda do banco escolhido cita `BANKS > NAME` e `BANKS > CHANNEL`, os nomes novos no menu, e os
  textos citam a V2.7T (o TX-A/B/C com o C pede "a V2.6T ou depois").
- O campo CH-C continua: o item saiu do menu do rádio na v54, mas o canal da C ainda é por onde ela
  começa no TRIPLE, e o cabo o grava.

## v57 — 26/10 — o grupo CHANNEL de novo com os itens ✅ (é a V2.7T)

O teste da v56 deu "funcionou", menos o grupo 3, CHANNEL, que na escolha do grupo aparecia sem
nenhum item. Escolhendo o grupo não há cursor (`FORA`, 255), e a conta da rolagem o usava: no
CHANNEL, o único grupo com 7 itens e por isso o único que rola, o início da lista ia além do fim e
nenhuma linha era desenhada. Agora a lista só rola escolhendo o item, e escolhendo o grupo mostra
os primeiros. A prévia já mostrava a tela 41 vazia e passou, porque só se olharam as telas que
deviam mudar: desde então, olha-se toda tela que mudou.

## v56 — 26/10 — a letra maior e o menu do rádio na pasta ✔️ testada: "funcionou", menos o CHANNEL vazio

Os dois pedidos do dono depois de ver a v55:

- **A letra do menu maior**, na janela de pasta e no item aberto (o título e as opções), sem passar
  da barra de rolagem. É a média com a linha do meio também de 2 px (10 de altura: as barras do A,
  E, F, H, P e R saem iguais às de cima e de baixo) e 1 px a mais entre as letras; o que não cabe
  sai na média de antes (o NOISE REDUCTION). A janela passou a 6 linhas de 12 px.
- **O menu do rádio** (FM, AM, SSB) na mesma janela. É o mesmo motor, com uma de duas tabelas de
  fábrica (`0x01E61168` FM e AM, `0x01E6137C` SSB e CW, escolhidas na entrada `0x01E49000`) e quantos
  itens a banda tem (`0x01E3DE36`: FM 2, AM 5, SSB e CW 6). Fica numa pasta só, com `RADIO` e a
  banda no título e sem os pontos dos grupos; o item de memória, que tem o título montado por função
  (`0x01E3D20E`: `FM`, `AM` ou `SSB` e `MEMCH`), não tem o "L". Os números contam de 1, como no menu
  principal, e o EXIT da lista volta ao rádio, como de fábrica.
- A pilha: com os dois textos da janela em 28 B cada, a interface ia a 744 B, 4 acima dos 740 de
  fábrica. Eles ficaram com 12 e 20 B, e ela voltou aos 740.

## v55 — 26/10 — o menu do jeito que o dono desenhou

Depois de ver os grupos ("menu aprovado"), o dono mudou o uso:

- **A janela de pasta também dentro do grupo.** Os itens numerados; o do cursor num cartão, com a
  seta do OK, e o valor dele logo embaixo, num "L" verde que o cursor não seleciona. Só o item do
  cursor mostra o valor, e os de ação (RESET, MEMCH, DELCH e o CHANNEL dos BANKS) não têm "L". O
  valor sai das linhas que o motor já montou (`0x01E487BC`): a marcada como gravada (`02 10`) ou,
  sem marca (o nome, o OFFSET, o VERSION e o BFO), a primeira.
- **OK abre o item já editando** (o OK de fábrica); gravar ou cancelar volta à janela, no mesmo
  item; EXIT volta aos grupos, no grupo.
- **O VERSION só para ler**: o OK o abre sem cursor, o OK e os números não fazem nada com ele aberto,
  e só o EXIT sai.
- **O BANK e o CHANNEL dos BANKS marcam vários**: cada OK grava e a edição continua; o EXIT sai. Um
  desvio logo depois do set (`0x01E49A86`) zera o estado da recepção, como o de fábrica faz depois
  de mudar um ajuste, e segue para o redesenho sem fechar a edição.
- **A rolagem.** Com mais linhas que a janela, a lista rola para o cursor e o valor ficarem à vista;
  as setas de cima e de baixo só aparecem quando há o que rolar, e entre elas fica um risco com a
  barra da posição, mais grossa que ele. Os pontos dos grupos ficam.
- O DELCH continua apagando um canal por vez.

## v54 — 26/10 — sem o item CH-C

Pedido do dono: desde a v49 a C é um lado com VFO, como o A e o B, e o item que escolhia o canal
dela não fazia mais sentido. Sem ele, um canal da C vazio (apagado, ou nunca escolhido) a deixaria
fora do alcance da tecla A/B; agora, no TRIPLE, a tecla sempre chega à C: com o canal dela vazio,
vai ao próximo que existe (`canal_existe`, pelo número do canal; o próximo canal de fábrica conta
dentro da zona no modo zona), e sem nenhum canal a C vai em VFO. O grupo WATCH ficou com TTR,
TX-A/B/C e WATCH, e o menu com 55 itens. O canal da C continua no registro do WATCH, e o CHIRP ainda
o grava pelo cabo.

## v53 — 26/10 — os grupos do menu (nunca gravada; foi direto para a v54)

Pedido do dono: agrupar os itens por assunto, sempre em ordem alfabética, de um jeito que leigo
entenda, e mostrar quando o item é um grupo.

- **13 grupos**, cada um com os itens em ordem alfabética: AUDIO, BANKS, CHANNEL, DISPLAY, DTMF,
  KEYS, MEMORY, REPEATER, SCAN, SYSTEM, TONES, TX e WATCH (a tabela está no README). O BANK NAME e o
  BANK CH viraram NAME e CHANNEL, dentro de BANKS.
- **Dois níveis no mesmo motor.** A tabela do menu, agora com 80 vagas, traz os grupos e depois os
  itens de cada um; entrar num grupo é pôr a tabela dele no estado do menu (`0x14BF4`), e voltar é
  pôr a dos grupos. Cada grupo é um item de lista sem get nem set, com os nomes dos itens nas
  opções. Os ganchos ficam na entrada do menu (`0x01E4CBB2`, que reabre no grupo de onde se saiu),
  no OK (`0x01E4C924`), nos números (`0x01E4B9FA`, contando de 1, como a tela mostra) e no EXIT fora
  da edição (`0x01E4D54A`, que volta aos grupos).
- **A janela de pasta**, em âmbar, na escolha do grupo: a pasta, o número e o nome do grupo na barra
  de título, os itens dele no corpo e um ponto por grupo embaixo. Dentro do grupo, o título do item
  ganhou o chip `G-k` (grupo e item).
- O mapa está na [engenharia reversa, seção 21](engenharia-reversa.md#21-o-menu-em-pastas-v53-a-v57)
  e no [mapa da tela, seção 15](mapa-da-tela.md#15-a-janela-de-pasta-do-menu-v53-a-v57).

## v52 — 26/10 — o nome vindo do CHIRP, o editor só em maiúsculas e a tensão do 0

Os três pedidos do dono depois da V2.6T:

- **O nome gravado pelo CHIRP abria com `??` no fim** (o editor mostrava `SBST RADIO??`, 12/12). O
  nome tem sempre 12 B na memória; o que sobra, o rádio completa com 0 (`0x01E3C7BE`) e o CHIRP com
  `0xFF`. A exibição para no primeiro dos dois, mas o get do CH-NAME (`0x01E3C732`) media o nome com
  o strlen da ROM (`0x021127C0`, chamado em `0x01E3C784`), que só para no 0, e abria o editor com os
  `0xFF` como letras. As duas chamadas da ROM no get (o strlen e a cópia, `0x01E3C792`) agora passam
  por `nome_tamanho` e `nome_para_editor`: as letras até o primeiro 0 ou `0xFF`, e zero até o fim do
  buffer, com que o `%15s` de fábrica e a inserção de letra (`0x01E49664`) contam. O BANK NAME, o
  único outro editor de nome do firmware (varrido o app inteiro), usa a mesma conta.
- **O editor de nome só com maiúsculas e números**, abrindo em `ABC`. A tecla `#` ciclava `abc` →
  `ABC` → `123`; o "r0 = 0" de `0x01E4A5AA` virou "r0 = 1", e o ciclo ficou `ABC` ↔ `123`. Os dois
  editores abrem em `ABC`.
- **O 0 segurado** (a ação 33 das teclas, `0x01E4CE96`) mostrava a caixa de tensão de fábrica, o
  `VOLTAGE` no estilo antigo. O envio dela (`0x01E4CF1C`) passa pelo `gancho_tensao_tecla`, que
  desenha o cartão da partida por cima da tela; depois o firmware espera 1 s e redesenha tudo, como
  antes. O texto ` VOLTAGE` saiu dos textos traduzidos, porque só essa ação o usava.
- O `VERSION` passou a mostrar `V2.7T`.

## V2.6T — 26/10 — três frequências de uma vez ✅

A v51 virou a **V2.6T**, a terceira versão estável: `firmware/releases/BJ8300_BANK_v2.6T.anc` (sha256
`9ef7cf3e…`). Testada no rádio: "agora funcionou tudo". O menu `VERSION` mostra `V2.6T`
(`0x01E5FD10`). A V2.5T não chegou a ser lançada (abaixo): o teste da v50 mostrou a TX na C sem a C em
evidência, e a correção saiu com o nome novo.

Publicada no [release V2.6T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.6T), junto com o módulo do CHIRP, o gravador e o
driver do cabo. O README ganhou a seção do TRIPLE, com seis telas da prévia (o A recebendo, a C
recebendo pela escuta, a C em evidência, a C em VFO, a TX na C e o menu TX-A/B/C), e o que mudou
desde a V0.12 passou a contar o WATCH, o lado C, o TX-A/B/C, o MIC GAIN, a luz no espectro e o TTR.

No uso, o dono achou a tela e os comandos da v49 um pouco mais lentos que na v45 (a tela de três
lados e o desenho ao começar a receber), mas aceitável. Pelo código, os caminhos do desenho e da
recepção são os mesmos da v45; o que pesa mais é a tecla A/B indo à C ou voltando dela, que desde a
v49 grava o setor dos VFOs, o registro de VFO do B e os ajustes. Fica para observar no dia a dia.

## Driver do CHIRP — 26/10 — o nome da V2.6T

- O módulo virou `chirp/bj8300_v2.6TEMPRA.py`, e o modelo no CHIRP, `Baojie → BJ8300_v2.6TEMPRA`. O
  `bj8300_v2.5TEMPRA.py` só existiu no repositório (a V2.5T não foi lançada), mas uma imagem salva com
  ele abre neste também: o `MODEL_COMPAT` registra os três nomes antigos. O `teste_chirp_real` ganhou
  a `2c3`.
- O texto de ajuda do TX-A/B/C e o aviso de rádio sem o firmware dos bancos citam a V2.6T.

## v51 — 26/10 — a terceira em evidência enquanto o PTT está apertado ✅ (é a V2.6T)

Testada no rádio: "agora funcionou tudo". O teste da v50 mostrou que, com o TX-A/B/C em C, a TX saía
na frequência da C, mas a C não ia para evidência como o A e o B vão. Agora vai, e continua sem
gravar nada:

- **Na ida do PTT**, para a terceira, `gancho_tx_abc` põe o lado B em evidência com a troca de
  fábrica (`0x01E40E52(0)`, a mesma do TX-A/B), se o A estava nela, e marca `b[0x15384]`: o bit 7 é a
  terceira, o bit 5 diz que a troca foi nossa.
- **No início da TX**, depois do desarme, `gancho_tx_desarma` põe a terceira na corrente do lado B e a
  decodifica sem inverter o lado, como o carregador de canal faz com o lado em evidência; põe a
  potência dela no lado B e refaz o registro de tela do B com os dados dela (`0x01E39128`:
  frequências, tons, potência e o nome pelo canal corrente). Marca o bit 6 e guarda a potência do B
  nos bits 0..3. As vagas do lado B (o modo, o canal e a sombra) ficam como estavam.
- **A tela** mostra o que o PTT pôs no lado B: com o bit 6, `watch_tela()` inverte o `c_no_b` (o
  cartão do B ganha a letra e o MDF da terceira) e dá, nos bits 16..30, o canal dela para o cartão; e
  `terceira()` passa a ser quem saiu do lado B, lida das vagas dele (o VFO pela sombra do lado em
  evidência, `0x15EA4`). O cartão mostra a terceira transmitindo, com o medidor vermelho, como o A e o
  B. A faixa vermelha da v50 saiu.
- **Na volta** (fim da TX e TX recusada), `gancho_tx_volta` zera a marca, devolve a potência, a sombra
  do B à corrente (`0x01E3FD9E`) e o registro de tela do B, e volta ao A com a troca de fábrica se foi
  ela que o tirou de evidência.
- O rodízio e a TX leem a terceira pela mesma rotina (`le_terceira`); só o rodízio decodifica com o
  lado invertido.
- O build passou ("tudo certo"), a pilha é a de fábrica nas três raízes (o `gancho_tx_abc`, que agora
  faz a troca, chega a 504 B no sítio), o ponto mais fundo dos menus ficou em 640 B, e as 43 telas da
  prévia saem iguais; a da TX na C (39c) mostra a C no cartão.

## V2.5T — 26/10 — ❌ nunca lançada, superada pela V2.6T

A v50 seria a V2.5T: foi commitada com o nome (`firmware/releases/BJ8300_BANK_v2.5T.anc`) e o README
já apontava para o release, mas o release ficou esperando o teste no rádio. O teste mostrou que a TX
na C não punha a C em evidência; a correção (v51) saiu como V2.6T, e o `.anc` da V2.5T saiu de
`firmware/releases/`.

## v50 — 26/10 — o TX-A/B/C e o selo C no menu ✔️ testada: a TX saía na C, sem a C em evidência

Os dois pedidos do dono depois de usar a v49.

- **TX-A/B/C.** O TX-A/B de fábrica (item 44; `b[0x14B7F]`, o `0x9013` dos ajustes: 0 OFF, 1 A,
  2 B) escolhe em que lado o PTT transmite, e só vale com a escuta ligada (TDR/TTR). Na ida do PTT
  (`0x01E43E8A`), se o lado escolhido não está em evidência, o firmware troca os lados
  (`0x01E40E52(0)`, que não grava nada) e marca `b[0x15384] = 1`. No fim da TX (`0x01E473DC`) e na TX
  recusada (`0x01E411A6`), com a marca, ele destroca. O get e o set do item só copiam o byte, e nada
  mais o lê (rastreio de base + deslocamento no desmontado inteiro). O item ganha o C, vira
  **TX-A/B/C** (quatro opções, título novo) e continua no mesmo byte.
- **A TX na terceira, só pela RAM.** A letra que não está em nenhum dos dois lados (a C, ou o B
  quando a C está no lado B) é a terceira. Levá-la ao lado B a cada PTT, como a tecla A/B faz,
  gravaria dois setores na ida e dois na volta. Por isso a TX sai dela como o rodízio a ouve:
  - a leitura do TX-A/B na ida do PTT (`0x01E43F92`, "r0 = 1279; r0 = b[r4+r0]") vira
    `call gancho_tx_abc` + nop, que devolve ao trecho de fábrica o lado (1 A, 2 B) ou 0 e, para a
    terceira, marca `b[0x15384]` com o bit 7;
  - o início da TX (`0x01E41022`) desarma a dupla escuta (`0x01E3FDE4`, em `0x01E410EA`) e só
    depois lê a frequência de TX decodificada (`b[0x15341]`, escrita pela decodificação
    `0x01E38DE6`). Ali, `gancho_tx_desarma` põe a terceira na corrente e a potência dela no lado em
    evidência, porque a TX tira a potência de `b[0x15E30 + lado em evidência]` (`0x01E475A2`). A de
    cada canal ou VFO é o nibble baixo do byte 14 do canal cru ou do 16 do VFO (`0x01E3A6D0`,
    `0x01E3A682`). A do lado fica guardada na marca;
  - as duas destrocas (`0x01E411AE` e `0x01E473EE`) passam por `gancho_tx_volta`: com a terceira na
    corrente, devolvem a potência e o lado em evidência à corrente (`0x01E3FD9E`) e refazem a tela;
    sem a marca, a destroca de fábrica. O firmware zera a marca logo depois delas, e a partida
    também (`0x01E56B3A`).
- **Quem ganha.** Fora do TRIPLE o C não vale (fica como OFF). Se o PTT já trocou de lado antes do
  TX-A/B (a marca já posta), ele ganha, como no firmware de fábrica.
- **Na tela**, a TX na terceira deixava o cartão do lado em evidência como estava e pintava a faixa
  da terceira de vermelho; na barra, TX. No rádio, a faixa não apareceu vermelha, e o dono pediu a C
  em evidência, como o A e o B: a v51 refez assim.
- **O selo do resumo no topo do menu e do scan QT** mostrava B com a C em evidência: o resumo
  desenhava a letra do lado (`'A' + lado`), e não a de `LETRA()`, que o cartão e as faixas já usam.
- O build passou ("tudo certo", com a `4r` conferindo os quatro sítios novos), a pilha é a de
  fábrica nas três raízes, o ponto mais fundo dos menus foi de 636 para 644 B (abaixo dos 740 B de
  fábrica), e as 43 telas da prévia saem iguais, com duas novas (a TX na C e o menu TX-A/B/C com a
  C em evidência).

## Driver do CHIRP — 26/10 — o Mic Gain, o TX-A/B/C e o nome da V2.5T

- **O módulo com o nome da versão.** O `bj8300_v2.0TEMPRA.py` virou `chirp/bj8300_v2.5TEMPRA.py`, e o
  modelo no CHIRP, `Baojie → BJ8300_v2.5TEMPRA`. O `directory.MODEL_COMPAT` registra os dois nomes
  antigos (`BJ8300_v1.0TEMPRA` e `BJ8300_v2.0TEMPRA`), e as imagens salvas com eles abrem neste. O
  `teste_chirp_real` ganhou a `2c2` (a imagem com o nome da V2.0T).
- **Mic Gain** no BJ8300_v2.5TEMPRA Specific, logo depois do Noise reduction: HIGH, MID e LOW, no
  byte `0x9033`, o mesmo do item MIC GAIN do rádio. Um valor fora da faixa aparece como HIGH, como o
  firmware o lê. Testes 10p a 10r do `teste_chirp_real`. O texto de ajuda diz os valores (31, 25 e
  19) e não a escala em dB, que vem da folha de dados de um chip que o firmware não prova.
- **TX-A/B/C** (firmware v50) no VFO A/B/C Channel, logo depois do TTR, com que ele funciona: o TX-A/B
  da base (`0x9013`, 2 bits) com o C. Testes 10s a 10u.

## Driver do CHIRP — 26/10 — VFO A/B/C Channel, o VFO C, o NR e a Voice Privacy do A

- **Settings em outra ordem, a pedido do dono.** O VFO A/B Channel virou **VFO A/B/C Channel** e,
  com o FM/AM/SSB Modulation, saiu de dentro do BJ8300_v2.0TEMPRA Specific para o topo da árvore. O
  WATCH e o **TTR** (o TDR, que saiu do Specific) vêm primeiro. Os três MDF ficam cada um no bloco do
  seu lado, sempre em 2º e com o mesmo nome (`Memory Display Format A (MDF-A)`…), e saíram do Basic
  Settings. O grupo Watch deixou de existir.
- **VFO C (firmware v49).** O bloco VFO C Channel tem os mesmos campos do A e do B (Frequency,
  Tuning Step, TX Power, Bandwidth, os tons, Voice Privacy, Offset, Offset Direction, S-CODE,
  Scramble e RX Modulation), mais o Work Mode, o MDF-C e o CH-C. O formato do VFO é o do próprio
  driver de base (o `struct vfo` dele), lido sobre o bloco novo do `.img`.
- **No `.img`, o bloco do VFO C (128 B, dois blocos do cabo) vai depois do do WATCH.** O download o
  lê de `0xD3000`. Sem ele, o VFO C mostra o do B, que é como o rádio começa a C, e a primeira
  mudança cria o bloco. O upload só o grava quando o VFO da C muda e o lê de volta; com o firmware
  da v46 à v48, avisa que precisa da v49.
- **Com a C no lado B no rádio,** o modo e o VFO dela estão nas vagas do B, e o bloco guarda os do B.
  O VFO C mostra os da C e o VFO B mostra o B guardado, os dois só de leitura, e o upload não toca no
  bloco.
- **Noise reduction lido do byte certo.** O driver de base o lê em `0x9031`, um byte que o BJ-8300
  não usa, e o CHIRP mostrava desligado com o NR ligado. O cabo monta o bloco `0x9000` da RAM, e o
  item NOISE REDUCTION guarda em `b[0x14BDE]`, que cai em `0x9032`. Conferidos os outros 30 itens do
  menu que moram no bloco: todos estão onde o driver de base os põe.
- **Voice Privacy do VFO A gravada.** No driver de base ela é um ajuste sem callback, e o
  `set_settings` dele só grava MemSettings e callbacks: o valor nunca chegava ao rádio (o do B é um
  MemSetting). Provado rodando o driver de base: com ENCRY2 aplicado, o campo fica em 0.
- Testes novos: no `teste_chirp_real`, do 10c ao 10c6 (a árvore e o NR) e do 10k ao 10o (o VFO C, o
  modo, a C no lado B e a Voice Privacy); no `teste_clonagem`, do 7 ao 7f (o cabo, com a janela da
  v49 e a da v46 à v48).

## v49 — 26/10 — o VFO C, a luz acesa no espectro e o MIC GAIN ✔️ testada

Testada no rádio; com os consertos da v50 e da v51, é a V2.6T. A pedido do dono, a C passa a ter as
mesmas opções do A e do B. Até a v48 ela era só um canal da memória (o CH-C); desde a v49 é um lado
como os outros: modo (VFO ou canal), VFO de 32 B e canal.

- **Onde mora.** O modo da C, e o do B guardado, ficam no byte 9 do registro do WATCH, que era
  reservado e gravado em 0 (canal, como até a v48). Os VFOs ficam no setor `0xD3000` (`struct vfc`,
  "VFC1", 70 B: o da C e o do B guardado), no formato do registro de VFO de cada lado. Ficam fora do
  registro do WATCH porque a tela B lê aquele a cada desenho, e 64 B a mais na pilha de quem o lê
  passariam da de fábrica.
- **A tecla A/B, do B para a C,** guarda o modo, o canal e o VFO do B e põe os da C nas vagas do
  lado B: o nibble do B em `0x14B86`, o canal do lado em `h[0x15E10]` e o registro de VFO do B
  (`0x14E62`, pelo VFO corrente e `0x01E3A4FE(1)`, que grava o log `0x8000`). Depois remonta os dois
  lados pela rotina da tecla VFO/MR (`0x01E3A812`) e grava os ajustes (`0x01E3AB36`). Da C para o A,
  faz o contrário e a troca de fábrica. Enquanto a C está no lado B, tudo o que mexe nele (VFO/MR,
  setas, digitação, STEP, TXP, tons…) é o firmware de fábrica mexendo nela. Até a v48 era o caminho
  das setas, que só servia com o B e a C em canal.
- **O rodízio do TRIPLE**, com a C em VFO, põe os 32 B do VFO dela no VFO corrente (`0x15E80`), como
  o carregador de fábrica faz (`0x01E3A5E8` também só copia os 32 B do registro). A faixa da C mostra
  a frequência com "VFO".
- **A luz da tela fica acesa no espectro.** O laço do sinal apaga a luz quando a contagem do ABR
  (`h[0x14F80]`) chega a 0, por `0x01E394D6(0)` em `0x01E46578`, o único lugar que a apaga. O gancho
  só repassa essa chamada fora do modo 20. Nada é gravado: ao sair do espectro, ou ao religar o rádio
  (que nunca parte no modo 20; só a entrada por tecla o grava, `0x01E4CF7E`), o ABR volta a valer.
- **O cabo grava também o setor dos VFOs:** a janela vai até `0xD3FFF`.
- **O MIC GAIN**, pedido do dono depois de ouvir o ganho do microfone mudado pelo cabo (o `0xF210`
  da calibração de 30 para 18 e para 31: "mudou bastante"). Item novo logo depois do NOISE
  REDUCTION, com HIGH, MID e LOW, que põem 31, 25 e 19 no ganho que o firmware escreve no
  registrador `0x7D` a cada transmissão. O nível fica no `0x9033` do bloco de ajustes, um byte que o
  firmware não usa. Vale na partida (depois da cópia da calibração, que fica intacta no chip), no
  menu, e também no retorno aos ajustes de fábrica e no upload do CHIRP: o `gancho_ajustes` entra na
  gravação dos ajustes desses dois caminhos (uma chamada em `0x01E4845A` e um `goto` em
  `0x01E43A50`). Detalhes na [seção 19](engenharia-reversa.md#19-o-ganho-do-microfone-e-o-mic-gain-v49)
  da engenharia reversa.
- O build passou ("tudo certo"), a pilha é a de fábrica nas três raízes, o ponto mais fundo dos
  menus foi de 628 para 636 B (abaixo dos 740 B de fábrica) e as 85 telas da prévia saem iguais, com
  uma nova (a C em VFO).

## v48 — 26/10 — TTR no lugar de TDR ⏳ superada pela v49, nunca gravada

A pedido do dono, o item TDR do menu virou **TTR** (Transmitter Triple Receiver), porque no TRIPLE a
escuta é tripla. A cadeia "TDR" é única no `app.bin` (`0x01E5A782`). Apontam para ela o item 7 da
tabela de menus e a outra lista de itens de fábrica (`0x01E5E697`), e as duas passam a dizer TTR.

## v47 — 26/10 — a caixa do DTMF nova e o carimbo do fim ⏳ superada pela v49, nunca gravada

- **A caixa do DTMF da tela B nunca tinha aparecido, da v38 à v46.** O `gancho_dtmf` perguntava se
  a tela de dois VFOs estava ativa, e a rotina que responde (`0x01E3B1A2`) devolve 0 com o modo da
  tela acima de 5 (`0x01E3B1B4`). A tecla # (caso 24 do `tbh` das ações, `0x01E4BE28`) grava o 7 no
  modo (`0x01E4CD06`) antes de abrir a caixa. Por isso saía sempre a de fábrica, com o título em
  chinês virado lixo desde a v37. Agora o gancho desenha quando o modo é 7.
- **Os caminhos, provados no desmontado.** O `0x01E4DA88` só é alcançado pelo caso 24 (nos modos 0
  e 8; o 8 é a sessão do cabo) e pela digitação da frequência do rádio (só no modo 2, que segue com o
  envio de fábrica). O `0x01E4A93C` só é alcançado pelo caso do modo 7. A prévia ganhou o DTMF em
  SINGLE e no TRIPLE.
- **O carimbo do fim.** A v46 não gravava por cima da v45 (abaixo). O `build.sh` liga duas vezes e
  grava o CRC16 do código do fim da imagem no `carimbo_fim`, dentro do `app.bin`. Assim toda
  mudança no fim muda também o CRC do `app.bin`, e o carregador a grava. O `conferir.py` confere
  (`2i`).

## Driver do CHIRP — 26/10 — WATCH, CH-C e MDF-C

- **Settings → Watch**, com os três itens do menu do rádio: o WATCH (SINGLE, DUAL e TRIPLE), o
  canal da C (CH-C, de 1 a 960) e o MDF-C (Name, Frequency e Channel, como o MDF-A e o MDF-B).
- **No `.img`, o bloco do WATCH (64 bytes) vai logo depois dos bancos.** O download o lê junto com
  os bancos, pelo comando estendido. Uma imagem salva antes ganha o bloco apagado, e o upload dela
  não toca no WATCH do rádio.
- **O upload grava o bloco só quando ele muda, e o lê de volta.** O firmware até a v45 ignora a
  gravação fora dos bancos e responde ACK assim mesmo. Nesse caso o upload termina com um aviso de
  que o WATCH precisa da v46, depois de já ter gravado canais, ajustes e bancos.
- **O que é do rádio vem do rádio.** Se a C está no lado B, e o canal que o B tinha, o upload tira
  do registro que está no rádio na hora, e não da imagem: uma tecla A/B apertada entre o download
  e o upload não é desfeita. Da imagem vêm só o WATCH, o CH-C e o MDF-C.
- **Com a C em evidência no rádio, o CH-C fica só de leitura**, porque o rádio grava por cima dele o
  canal em que a C estiver quando sair do lado B.
- **SINGLE desliga o TDR no upload**, a mesma regra do firmware.
- Testes novos: no `teste_chirp_real`, do 10 ao 10j (o registro na imagem e a página Watch); no
  `teste_clonagem`, o 1h e do 6 ao 6h (o cabo, com um rádio simulado com a janela da v46 e com a
  de antes).

## v46 — 26/10 — o cabo grava o registro do WATCH ❌ o rádio com a v45 não a gravou

**O carregador não a gravou: no gravador, 4 a 5% e pulava para 100%, e o rádio voltava na v45.**
É o mesmo de quando a v34 foi gravada por cima dela mesma (25/10). A v46 só mudava 1 byte do
código do fim da imagem (`0x01E96124` em diante), que nenhum CRC de dentro da imagem cobre: o do
`app_area_head` vai só até o fim do `app.bin`. Todos os CRCs saíram iguais aos da v45, e o
carregador só regrava o que tem CRC novo (v30). Todas as versões que gravaram mudaram o
`app.bin`; a v27, que também só mudava o fim, foi gravada por cima da v28. A v46 saiu de
`firmware/releases/`; da v47 em diante, o carimbo do fim resolve.

- **A janela de gravação do cabo inclui o setor do WATCH.** A gravação estendida só aceitava
  `0xC1000..0xD1FFF` (o cabeçalho e os 16 bancos), e o registro do WATCH fica logo depois, em
  `0xD2000`: o CHIRP não tinha como gravá-lo. O `gancho_cabo` passa a aceitar até `0xD2FFF`, um
  setor a mais na mesma comparação (no compilado, `if (r1 > 17)`).
- **Fora da janela, nada muda:** o bloco é ignorado e o ACK sai do mesmo jeito, porque quem o manda
  é o tratador de fábrica, depois do gancho. É por isso que o driver lê o bloco de volta depois de
  gravar.
- Do resto, a v46 é a v45: a imagem tem o mesmo tamanho, a pilha é a de fábrica nas três raízes, e
  as 78 telas da prévia saem iguais.

## v45 — 26/10 — a tela acompanha a tecla A/B até a C ✔️ testada

Testada no rádio: "agora tá ok". O teste da v44 mostrou que, no TRIPLE, a segunda tecla A/B
seguida deixava o B na tela. Por dentro a C já estava no lado B: mudando o canal, ela aparecia em
evidência, no canal seguinte ao dela, e funcionava.

- **A causa.** O caminho das setas (`0x01E40B9E`), que põe a C no lado B, carrega o canal e não
  redesenha. Quem o chama é que redesenha: a seta (`0x01E453E0`), a digitação do número
  (`0x01E4DDD0` → `0x01E41486`, os dois lados) e o retorno à tela principal (`0x01E4BDBE`, logo
  depois de `0x01E40B9E(0, 1)`, chama `0x01E3C290`). A troca de lados de fábrica (`0x01E40E52`)
  termina na mesma `0x01E3C290` (`0x01E40EF4`), e por isso a volta ao A aparecia.
- **A correção.** Depois de pôr a C no lado B, o `gancho_ab` chama `0x01E3C290`, que limpa, refaz a
  barra e a tela inteira (`0x01E3C132(0)`). O redesenho é o inteiro, e não o dos dois lados, porque
  no TRIPLE a C em evidência muda a disposição: o cartão desce para y 59 e o B vira faixa em 38. O
  mesmo vale no caminho raro em que o B volta ao lado B depois de a tecla ir do A para o B.
- **Por que só a tela.** Na v44 a tecla já levava a C ao lado B, mudava o canal dela e voltava ao A
  com o B no lugar. O que faltava era o desenho.

## v44 — 26/10 — a C como um lado a mais ✔️ testada, a tela não acompanhava a tecla A/B

O teste da v43 mostrou o rodízio ouvindo as três frequências, e o dono pediu três coisas. A tecla
A/B tinha de chegar à C, e a C tinha de funcionar "igualzinho" à A e à B. O MDF-C tinha de vir na
sequência do MDF-A e do MDF-B. E as três tinham de ter o mesmo tempo de escuta.

- **A tecla A/B passa por A → B → C → A.** A tecla é o código 18 sem dígitos: o caso 18 do `tbh`
  das ações (`0x01E4BE28`) vai a `0x01E4CC10` e a `0x01E4D44A`, que faz `r0 = 1` e chama a troca
  de lados de fábrica (`0x01E40E52`) em `0x01E4D44C`. Essa chamada passa pelo `gancho_ab`:
  - A → B: a troca de fábrica;
  - B → C: guarda o canal do B e põe o da C no lado B pelo caminho das setas (`0x01E40B9E(0, 1)`:
    carrega o canal por `0x01E3A650` e grava o canal do lado e o log da flash por `0x01E3A42A`).
    Assim a C transmite, muda de canal pelas setas e pela digitação, e continua lá depois de
    desligar;
  - C → A: guarda o canal em que a C ficou (o CH-C passa a valer esse), devolve o B ao lado B e faz
    a troca de fábrica.

  Só com o B num canal: com o B num VFO, a tecla fica no A e no B. Mudar o CH-C com a C em
  evidência carrega o canal novo nela.
- **O mesmo tempo para as três.** Na v43 a ida ao outro lado alternava entre o B e a C, e o ciclo
  era A, B, A, C: o lado em evidência ficava com metade do tempo. Agora o gancho entra na volta
  (`0x01E481CC`, a chamada de `0x01E3FD9E` logo depois de `b[0x15378] = 0`). Voltando do outro lado,
  a dupla escuta vai à terceira em vez de voltar ao lado em evidência, e só na volta seguinte a de
  fábrica o restaura. O ciclo vira A → B → C → A, cada um com os mesmos 50 tiques do firmware. Com a
  C em evidência, a terceira é o B.
- **O MDF-C logo depois do MDF-B.** A montagem ganhou os itens que entram depois de um item de
  fábrica (`ITENS_DEPOIS` do `montar.py`). O WATCH e o CH-C continuam antes do BANK.
- **A tela com a C em evidência:** A e B em faixas em cima e o cartão da C embaixo (y 59). Cada um
  tem a letra e o lugar dele: o cartão em 18, 39 ou 59, conforme a letra, e as faixas de 20 em 20,
  a partir de 18 acima do cartão e de 88 abaixo.
- **O registro do WATCH ganhou o canal do B e se a C está no lado B** (14 bytes). O de 10 bytes da
  v43 deixa de valer, e o rádio volta ao DUAL: depois de gravar, o WATCH, o CH-C e o MDF-C se
  escolhem de novo.
- **O código do WATCH e do TRIPLE foi para a faixa livre** (`.livre.bancos`), porque a área do fim
  da imagem (`.text`, 3260 bytes) tinha estourado por 24. Ela fica com 2248.

## v43 — 26/10 — TRIPLE: a C vigiada pela dupla escuta ✔️ testada

Testada no rádio: "ele ouviu as 3 frequências". Os dois problemas do teste (a tecla A/B não chegava
à C, e o MDF-C fora da sequência) e o pedido de tempo igual foram para a v44.

- **TRIPLE:** a C é um canal da memória, escolhido no item novo **CH-C** (de 1 a 960, como o
  BANK CH; canal vazio com ` -`), e aparece como o **MDF-C** pede: nome, frequência ou número, com
  as opções do MDF-A.
- **A tela:** o lado em evidência no cartão de sempre, e os outros dois em faixas de 19 px, cada uma
  com a letra, o texto e o canal. Recebendo, a faixa fica em âmbar escuro com o texto âmbar, como a
  etiqueta do RX.
- **O rodízio** entrava na ida da dupla escuta ao outro lado (`0x01E4826E`, a chamada da
  decodificação `0x01E3900A`): uma vez o B, outra a C, com o canal cru da C (20 B) lido da memória
  como o carregador de canal de fábrica lê. O estado fica em `b[0x14BD0]`, que nada no firmware lê
  ou grava fora das cópias do bloco de ajustes.
- **O registro do WATCH num setor só dele**, `0xD2000`, logo depois dos 16 bancos e fora da janela
  que o cabo grava. Marca `WTC1` e soma, como os bancos. Sem registro válido, DUAL. Na v42 o valor
  ficava no byte reservado do cabeçalho dos bancos, que não cabia o canal da C.
- **A tabela do menu saiu do lugar da original** para a faixa livre, num vetor de 64 vagas: a
  original tem 54, e o WATCH, o CH-C e o MDF-C não cabiam. O ponteiro em `0x01E4CBB2` passa de
  "r0 = 13368; r5 = r6 + r0" para "r5 = menu_tabela", nos mesmos 6 bytes. A original fica intacta.

## v42 — 26/10 — WATCH: SINGLE e DUAL (não gravada; a v43 a inclui)

- **O item WATCH** (SINGLE, DUAL e TRIPLE), no molde do TDR, antes do BANK. O nome e as opções
  foram escolhidos pelo dono.
- **SINGLE:** só o lado em evidência, da barra ao pé da tela. A frequência em 3x (em 2x se não
  couber) com os dois últimos dígitos em 2x, as etiquetas, um medidor de 12 px e, com deslocamento,
  a frequência de transmissão embaixo.
- **A dupla escuta segue a regra do dono.** No SINGLE fica desligada, e só a frequência mostrada
  recebe: o WATCH em SINGLE zera o TDR, o set do TDR (item 7, agora `tdr_grava`) o mantém em 0 e a
  partida o zera de novo, para o caso de um upload do CHIRP o ter religado. No DUAL e no TRIPLE, o
  TDR ligado escuta todas, e desligado só a que está em evidência.
- **Uma armadilha de pilha.** Chamar as etiquetas de dentro do cartão do SINGLE somava os quadros, e
  a pilha passava 28 bytes da de fábrica. Elas vêm da cena, como no DUAL. A vista entrou no byte que
  sobrava dos dígitos, e a estrutura do estado não cresceu.

## V2.0T — 26/10 — a tela nova ✅

A v41 virou a **V2.0T**, a segunda versão estável. É o mesmo arquivo, byte a byte (sha256
`57dcf09b…`), agora com o nome da versão: `firmware/releases/BJ8300_BANK_v2.0T.anc`. O menu
`VERSION` do rádio já mostra `Firmware: V2.0T` desde a v38.

Publicada no [release V2.0T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.0T), junto com o módulo do CHIRP, o gravador e o driver
do cabo. O README ganhou a seção "A cara nova", com quatro telas tiradas da prévia (a principal, o
espectro, o rádio e o menu BANK), e o que mudou desde a V0.12 passou a contar a tela nova, o
espectro, o rádio, o roger COIN e o que saiu (as vozes e o idioma chinês).


**O módulo do CHIRP com o nome da versão.** A pedido do dono, o `bj8300_v1.0TEMPRA.py` virou
`chirp/bj8300_v2.0TEMPRA.py`, e o modelo no CHIRP, `Baojie → BJ8300_v2.0TEMPRA`. Uma imagem `.img`
guarda o fabricante e o modelo com que foi salva, e o CHIRP só a abre com um driver do mesmo modelo
(`directory.get_radio_by_image`). Por isso o módulo registra o nome antigo em
`directory.MODEL_COMPAT`, e as imagens salvas com o módulo antigo abrem nele sem um segundo modelo
na lista. O `teste_chirp_real` ganhou a `2c` (a imagem com o nome antigo abre, com o modelo novo) e
a `2d` (um modelo desconhecido continua recusado). O arquivo do release V2.0T foi trocado pelo
novo, e o da v1.0T continua lá.

## v41 — 26/10 — o espectro no tema B ✅

Testada no rádio: "ficou excelente". É a última tela que faltava no tema novo.

- **A mesma disposição da tela de fábrica, no tema B.** Embaixo da barra de cima:
  - a linha 1 tem a quantidade de pontos numa etiqueta, a frequência que roda (grande, com os dois
    últimos dígitos pequenos) e AM ou FM;
  - a linha 2 tem o passo numa etiqueta, a frequência do pico da passada em verde, com um ▲, e o
    dBm (o número em branco e a unidade em cinza);
  - o gráfico (160 × 64) fica num painel verde-escuro com linhas de 1/4 em 1/4: barras verdes com o
    topo claro, a coluna sendo medida em branco e a linha do limite tracejada em âmbar;
  - embaixo, as duas pontas da janela, a linha de base e as marcas do começo, do meio e do fim.
- **Cada pedaço pela rotina de fábrica que o desenha.** As cinco rotinas de desenho do espectro
  são trocadas inteiras, com um `goto` na entrada: a frequência (`0x01E45D96`), os dígitos
  digitados (`0x01E4AFC2`), o AM/FM (`0x01E4B04C`), o dBm (`0x01E4ADFE`) e as pontas
  (`0x01E4AB2A`). Viram chamadas da tela B a limpeza da entrada (`0x01E4CFE2`), a janela de cada
  uma das 5 fatias do gráfico e a linha do limite (`0x01E4D72E`). Os ganchos que já eram nossos
  (rótulos, pico, barras) passaram a desenhar no tema B.
- **Provado no desmontado** que só o modo 20 chega a esses sítios, que essas cinco rotinas só são
  chamadas deles, que nenhuma constante aponta para elas e que nada desvia para o meio delas.
  Tudo está na [seção 11 da engenharia reversa](engenharia-reversa.md#11-espectro).
- **A barra de cima do tema B também no espectro.** Com a tecla MO no espectro, a rotina de
  fábrica desenharia o medidor por cima do gráfico; na tela B só a barra acende.
- **O `.vozes` caiu de 996 para 674 bytes**, porque o desenho passou para o `tela.o`. Saíram os
  quatro imediatos que a v26 e a v34 mudavam dentro do dBm e do AM/FM, e a `4f` do formato e da
  fonte de 12, que o pico não usa mais.
- **Uma armadilha de pilha.** A primeira montagem passava 4 bytes do máximo de fábrica. O
  `janela_b()` era sempre chamado com a cor de fundo, e o compilador tinha tirado esse argumento.
  Chamado pela fatia com outra cor, o argumento voltou para a pilha e o quadro da `desenha()`
  cresceu 8 bytes. A fatia passou a chamar o `JANELA()` de fábrica direto, e a pilha voltou a ser
  a de fábrica nas três raízes.
- **A prévia chama os próprios ganchos**, na ordem em que o firmware os chama (cenário 32), e a
  imagem tem de sair igual à da tela composta (30).

## v40 — 26/10 — os ajustes do rádio conferidos e a troca de modulação mais rápida ✔️ testada

Testada no rádio: "funcionou tudo".

- **O travamento da troca para USB/LSB dependia do que estava salvo no rádio, não do código.** A
  v36, a v38 e a v39 travavam, e a v25 e a v34 não. Cada diagnóstico funcionou: montagens com só
  uma parte dos ganchos, escolhidas pela variável `BJ8300_DIAG_GANCHOS` do `montar.py`. Depois a
  própria v39, gravada de novo, também funcionou. O uso em SSB na v25 tinha regravado os ajustes, e
  o valor que travava não ficou provado.
- **Os ajustes do rádio passam por uma conferência** (`confere_radio`, no `telas.c`) na entrada no
  rádio e em cada troca de modulação, antes de o chip receber os valores. Volta ao padrão o que
  estiver fora dos limites que os próprios menus aceitam (`0x01E44C68`):
  - banda, faixa do AM e o modo memória;
  - o índice da memória do FM, do AM e do SSB;
  - os passos do AM e do SSB e o LNA dos dois;
  - o BFO do VFO e, em cada uma das 15 memórias do SSB, a largura e o BFO;
  - as cópias que o chip recebe.

  Valor válido não muda. A `4p` do `conferir.py` refaz os endereços novos dos bytes de fábrica. O
  `deslocamento()` dela lia o registrador de destino junto com o deslocamento, e foi corrigido.
- **A troca de modulação ficou ~2,5 s mais rápida.** A troca de banda do rádio (`0x01E3DDBA`)
  desliga o chip, espera 0,6 s e espera mais duas vezes 1,5 s antes de ligá-lo. Cada uma das duas
  passou para 0,25 s (`ESPERA_2MS(750)` virou 125, nos dois caminhos), conferida pela `4q`. No SSB,
  o resto da espera é o envio do patch do chip por I2C.
- **O S da fonte média.** Letra sem haste vertical (S, Z, 2) saía fina e mais estreita que as
  outras. Agora as duas colunas das pontas dela têm 2 px. A largura de cada coluna vem pronta do
  `fonte.py` (`fonte_b_media`), e a primeira versão, que contava os pontos a cada letra, passava
  4 bytes da pilha.
- **O item MEMCH do menu do rádio** (FM, AM e SSB) grava: o OK guarda a frequência atual no número
  escolhido (no SSB, também a largura e o BFO), e "CH-xx" marca um número já usado. Ele não muda a
  sintonia. As memórias se chamam pelo modo memória (a tecla de código 31, `0x01E4C8CA`), e o nome
  das estações só vem pelo PC.

## v39 — 26/10 — o editor de nome na tela B, âmbar e TX vermelho ✔️ testada

O que o teste da v38 mostrou, corrigido. O menu `VERSION` mostra `Firmware: V2.0T`, a pedido do
dono, desde a v38.

- **O editor de nome (BANK NAME e CH-NAME) na tela B.** O título fica em cima, e à direita vai um
  chip âmbar com o modo (`abc`, `ABC` ou `123`, trocado pelo `#`). O texto aparece num cartão de
  borda verde, em 2x se couber, com o cursor âmbar no fim e quantos caracteres de quantos. O motor
  de menus chama o indicador do modo (`0x01E48720`) em toda passada do editor, e é ele que desenha o
  editor inteiro: ao abrir, a limpeza de fábrica (`0x01E49B1C`) acabou de apagar tudo. A moldura
  que o firmware desenha direto no LCD (`0x01E4865C`) e a linha do texto (`0x01E48FE0`) não vão
  mais à tela. Detalhes na [seção 13 do mapa da tela](mapa-da-tela.md#13-as-outras-telas-v37-a-v39).
- **Banco ligado e canal no banco em âmbar**, no lugar do verde, que mal se via. O " IN" do
  BANK CH saiu, como o " ON" do BANK já tinha saído.
- **TX:** o chip da barra de cima ganhou a bolinha, como o RX, em vermelho, e a barra de sinal
  inteira fica nesse vermelho durante a transmissão (era âmbar).
- **`conferir.py`:** a `4g` só lê instrução dentro das funções (o tamanho de cada uma vem da
  tabela de símbolos do ELF) e dos desvios. A `.rodata` do `tela.o` fica intercalada com o código,
  e a cadeia dos ícones `abc` aparecia como um `goto` para fora.

No primeiro teste o rádio travou ao trocar a modulação de AM ou FM para USB ou LSB. Gravada de
novo, depois dos diagnósticos, ela funcionou: o travamento dependia do que estava salvo no rádio
(ver a v40).

## v38 — 26/10 — o que a v37 mostrou ✔️ testada, com defeitos

Testada no rádio. As correções funcionaram. Ficaram de fora o editor de nome, ainda o de fábrica,
o verde do banco ligado, pouco visível, e o travamento na troca para USB/LSB.

- **Seis endereços de RAM do rádio estavam errados na v37.** O desmontado escreve `h[base+i<<1]`
  para base + i × 2, e eles foram lidos como base + i: a frequência é `h[0x14CA6]` (não
  `0x14993`), a banda `b[0x12A1B]`, o modo memória `b[0x129F9]`, os passos `b[0x12A6F]` e
  `b[0x12A6E]` e o BFO `h[0x14CBC]`. A prévia não pegava, porque imita a RAM com os mesmos
  endereços. O `conferir.py` ganhou a `4p`, que refaz cada endereço dos bytes de fábrica da rotina
  que o lê.
- **Menu:** a piscada de fábrica (o número do item em (133, 57) e, em edição, a linha do cursor na
  fonte antiga) sai toda por um `envia()` do laço do sinal (`0x01E476E4`), que a tela B cala; o
  valor em edição fica parado, com a borda verde e as setas. O marcador da linha
  (`02 10`, dois espaços ou nada) é lido do conteúdo: o nome (tipo 7) e o "NONE" não têm, e o
  BANK NAME perdia as duas primeiras letras ("MOTOROLA" virava "TOROLA").
- **A fonte média**, de 9 px, no menu inteiro: a mesma letra, com cada coluna de haste ou vazia em
  2 px e as outras em 1, e a 2ª e a 6ª linha em 2 px. "NOISE REDUCTION" cabe inteiro.
- **Rádio:** a digitação da frequência (`0x01E49078`), o "SEEK..." (`0x01E4D3F8`) e a espera da
  troca de modulação (o set do item Modulation, `0x01E3DE52`) na tela B. Os dois `envia()` dos
  ajustes de fábrica ficam calados no modo rádio, e a fileira de fábrica parou de piscar.
- **DTMF** (tecla `#`, modo de tela 7): uma caixa com contorno e texto âmbar no lugar do cartão
  do lado em uso.
- **Tensão na partida:** um cartão "VOLTAGE" no lugar de "Volta 8.1V". O firmware escrevia a tensão
  sobre a 8ª posição de "   Voltage" e comia o "ge"; o texto de fábrica que sobra em outro lugar
  virou " VOLTAGE".
- **Os dois lados no banco:** desligar ou ligar um banco põe os dois lados num canal que vale, como
  o DELCH de fábrica faz (`0x01E3C5D6..`: o canal de cada lado que saiu do mapa pula para o próximo,
  e `0x01E3A812` recarrega os dois). Antes só o lado em evidência mudava.
- **A pilha das chamadas por ponteiro.** Os get/set/exibe dos menus são chamados por ponteiro, e a
  análise de pilha não os seguia. Medidos agora no ponto da chamada, ficam em até 652 B, abaixo dos
  740 B de fábrica. Salvar um BANK NAME passava em 40 B desde a v35, porque a saída do editor
  redesenha a tela inteira com a estrutura do banco ainda na pilha; a gravação foi separada.

**Travamento na troca para USB/LSB** (já na v37): o patch do SSB que o rádio manda ao chip
receptor (`0x01E64D40..0x01E68B18`, 15.832 B, enviado em `0x01E3DC42`) está igual ao de fábrica.
O laço do sinal roda dentro da interface, sem concorrência com a carga. A causa não está provada,
e o próximo passo é testar a v36, que não mexia no rádio.

## v37 — 25/10 — as outras telas no tema B, sem chinês ✔️ testada, com defeitos

Testada no rádio. O scan QT ficou bom; o menu, o rádio e a espera do rádio mostraram os defeitos
corrigidos na v38.

- **Menu, rádio, scan QT e espera do rádio no tema B**, desenhados pelo `firmware/src/telas.c` a
  partir das rotinas de fábrica de cada um, sem gancho no `envia()` geral: assim avisos como
  "Sure to Reset?" passam como os de fábrica.
- **Sem chinês:** o item LANGUAGE saiu do menu, o gancho da partida põe o idioma em inglês, e as
  opções em chinês dos itens apontam as tabelas em inglês. O driver do CHIRP esconde o ajuste de
  idioma.
- **A faixa livre cresceu:** o decodificador de MP3 sai junto com o G.729
  (`0x01E257E0..0x01E2EFC4`, 38.884 B; [seção 16](engenharia-reversa.md#16-o-g729-e-o-mp3-fora-v36-e-v37)).
- **O medidor apagado mais claro**, para não se confundir com o preto, também no medidor S do
  rádio.

## v36 — 25/10 — a tela B no lugar do G.729 ✅

**Testada no rádio: gravou inteira e "funcionou tudo, perfeito".** O roteiro de teste foi o da
v35, abaixo.

A v35 com a tela B em outro lugar, porque o rádio recusou gravar a v35. O código da tela é o
mesmo, ligado em outro endereço.

- **A tela B mora no lugar do decodificador G.729**, o das vozes `.wtg`, que não tocam desde a
  v30: `0x01E257E0..0x01E278C8`, 8.424 B dentro do `app.bin`, dos quais a tela usa 5.636. A prova
  de que ele nunca roda está na [seção 16](engenharia-reversa.md#16-o-g729-e-o-mp3-fora-v36-e-v37).
- **O G.729 sai do registro dos decodificadores:** o tipo dele vai de `0x40` para 0, que nenhuma
  busca casa. Assim ele não é escolhido nem por um caminho que tenha escapado do mapa.
- **Nas vozes fica só o espectro**, no C0 e no C1, byte a byte igual ao da v34. Em relação ao rádio
  na v34, muda só o `app.bin`.
- **O `conferir.py`** ganhou a `2h` (o registro, o lugar e nenhuma porta nova para a faixa, no de
  fábrica e no novo) e, na `2g`, a trava de que só o C0 e o C1 mudam.

## v35 — 25/10 — a tela principal B ❌ **o rádio não gravou**

**O carregador recusou a imagem inteira.** No gravador, ela parava nos 5% e pulava para 100%, e o
rádio reiniciava na versão anterior. Nas versões boas ele vai até ~78% antes de pular. Ela não
fica em `firmware/releases/`, porque o rádio não a grava.

Cinco tentativas, todas iguais:

- a v35 por cima da v34 e por cima da V0.12;
- duas imagens de teste: a v34 com só os arquivos de voz C2..C11 trocados, uma com o código da v35
  ali e outra com zeros.

A v34 por cima da V0.12 gravou inteira. Lido o rádio pelo cabo depois, o diretório `tone` estava
byte a byte como o da v34. O carregador decide antes de escrever, e o que ele recusa é a imagem que
muda os arquivos de voz C0..C11. O conteúdo não importa, nem o que já estava no rádio. Mudar só o
C0 e o C1 (v33 e v34) passa, e mudar o `app.bin` sempre passou.

O carregador é o `uart_update.bin` padrão da JieLi, que vem dentro do `ota.bin`, compilado em
19/05/2023. Ele é cifrado, então a regra exata não se lê. Ver a
[seção 14](engenharia-reversa.md#14-flash-interna-partições-e-quem-grava).

O que a v35 trazia, e que a v36 leva:

- **lado em evidência:** cartão com borda verde, nome, canal, frequência grande e medidor de 20 segmentos;
- **etiquetas:** potência (H vermelho, M âmbar, L verde), FM/AM, N, +/−, CT/DCS, R/T, SC, SCR e zona;
- **o outro lado:** compacto;
- **barra de cima:** só o que está ligado (VOX, DW, MO, NR, DTMF ST, Bluetooth, trava), mais RX/TX, tensão e pilha;
- **fonte:** própria, 5×7, ampliada por 2 na frequência.

O firmware continua decidindo quando redesenhar. A tela B entra pela entrada de treze rotinas de
desenho, por um desvio que devolve r0..r3 intactos; fora da tela de dois VFOs, ele refaz as
instruções de fábrica e segue a rotina. A pilha nunca passa do que o firmware de fábrica já usa no
mesmo lugar. Detalhes nas seções 11 e 12 do [mapa da tela](mapa-da-tela.md#12-a-tela-b-v35).

**Para testar:** a tela principal em uso normal: trocar de canal, A/B, receber (o medidor e o RX),
transmitir (TX e a frequência de TX), digitar frequência e canal, mudar potência e modulação, os
ícones de cima (DW, trava, NR…), a bateria; e entrar e sair do menu e do espectro. Com o idioma
chinês a tela fica a de fábrica.

## v34 — 25/10 — pico em verde e o dBm inteiro na troca de AM/FM ✅

A v33 passou no rádio: o espectro funcionou normal rodando do espaço que era das vozes, e o
processador executa dali.

- **dBm inteiro na troca de AM/FM.** A rotina do AM/FM (`0x01E4B04C`) abria a janela
  `127..159 × 17..49` e limpava de preto o dBm, que desde a v26 fica em `112..160 × 36..48`: sobrava
  o "-1" até o fim da passada. O texto dela é de 12 px em y 20, então a janela passa a terminar em
  y 33, como a do "x160" (`0x01E4B066`, `r3 = 49 → 33`). Ela só é chamada pela tecla 23 e pela
  entrada do espectro.
- **Pico em verde.** A frequência do pico sai no verde do tema novo (`#34D399`, `0x3693` em
  RGB565), pela primeira rotina de texto em cor: o caminho ASCII de 12 px do `escreve()` de
  fábrica, com a cor da letra que se pede no lugar do branco fixo. A `4f` confere que a fonte, o
  passo de 12 bytes e a rotina do glifo são os do firmware.

**Para testar:** no espectro, a linha do pico em verde, e trocar AM/FM durante a varredura com o
dBm inteiro.

## v33 — 25/10 — o espectro no espaço das vozes ✅

O código e as tabelas do espectro (946 B) saem da área do fim da imagem para o espaço que era das
vozes. Lá ficam 2268 dos 3260 B, e sobram 992 B para a tela nova. É a prova de que o processador
**executa** dali, e não só lê.

Foi o espectro porque nada dele roda sem o modo de tela 20. No desmontado de fábrica, todo caminho
até os ganchos dele passa pelo caso 20 do tratador de modos, pela entrada do espectro (a única
escrita de 20 no modo) ou pelo "se o modo não for 20, pula" do laço principal. Se a execução dali
falhar, só o espectro cai: a partida, o cabo e o PTT2 + atalho não passam por ele.

A canária saiu, porque o próprio código prova que o dado chega. O `conferir.py` passa a exigir que
só as rotinas do espectro morem no `.vozes`, que só os sítios do espectro desviem para lá e que
nada do `.text` chame o `.vozes` (`2b`, `2d`, `4g`), e as três pegaram o erro numa montagem errada
de propósito. Detalhes na [seção 15 da engenharia reversa](engenharia-reversa.md#15-vozes-fora).

**Para testar:** entrar no espectro e usar como sempre (varredura, OK, #, setas parado num sinal,
dígitos da frequência) e sair. O resto do rádio não muda.

## Driver do CHIRP — 25/10 — COIN e sem Voice Prompts

- **Roger com cinco opções**, como o rádio: OFF, BEEP 1, BEEP 2, **COIN** e TONE1200. O COIN grava o
  valor 4, que não cabe nos 2 bits do roger da classe base: o módulo lê e grava 3 bits, sendo o
  terceiro o bit baixo do byte de cima (`unused_9017`, sem uso no rádio).
- **Sem "Voice Prompts"** no Settings: desde a v30 o firmware não toca voz nenhuma, e o item VOICE
  saiu do menu do rádio.

O teste ganhou os casos do valor 4 (abre como COIN, grava o byte certo) e da página sem o ajuste
de voz. O módulo do release v1.0T não mudou: este acompanha a v32.

## v32 — 25/10 — o espaço das vozes, provado ✅

A v31 com o diretório `tone` consistente: o `repack` refaz o CRC de cada arquivo cujo conteúdo
mudou e o do próprio diretório (`jlfw.refaz_crcs_tone`), do jeito que a ferramenta da JieLi os
grava. A canária virou `BVOZTV32`.

Lida pelo cabo no rádio: ela está lá, e o cabeçalho do `tone` chegou com o CRC novo. A causa da
v30 era essa: **a atualização só regrava arquivo de recurso cujo CRC mudou**. Com isso, os ~112 KB
das vozes (`0x01E797A0..0x01E956F0`) são espaço nosso, lido pelo processador e gravado pela
atualização, sem mudar o tamanho da imagem nem a tabela de partições. Detalhes na
[seção 15 da engenharia reversa](engenharia-reversa.md#15-vozes-fora).

## v31 — 25/10 — diagnóstico: memória pelo cabo, e o COIN

- **Leitura de memória pelo cabo.** No `R` estendido, endereço com o bit 22 ligado (0x400000 em
  diante, que o chip de dados de 1 MB não tem) devolve o que o processador enxerga a partir de
  `0x01E00000`, pelo `memcpy` da ROM do chip (`0x021127A8`, 191 chamadores no app). Só leitura; a
  gravação pelo cabo não mudou.
- **COIN.** O BEEP 3 passa a se chamar COIN no menu, e a moeda volta a tocar da tabela normal.
- **O que a leitura mostrou:** o começo do `app.bin`, o nosso código, o cabeçalho do `tone` e o
  `index.idx` iguais ao `.anc`; em `0x01E797A0`, a voz original do C0, e logo depois dos 18 bytes
  da canária o rádio e o `.anc` voltam a ser iguais. O processador lê a região certinho; quem não a
  gravou foi a atualização.

## v30 — 25/10 — vozes fora ⚠️ **a canária não apareceu**

A pedido do dono, nenhuma voz toca mais (nem em chinês nem em inglês), para o espaço delas virar
código. Toda voz toca por um de três caminhos, e cada um vira o "sem voz" que já existe nele:

- a **fila de sons** (`0x01E40628`): `ifs (r5 >= 118) {` vira `if (r5 < 118) goto` o retorno — voz
  sai da fila sem tocar, e os bipes seguem como eram;
- o **modo que toca o C16** (`0x01E55ABE`, escolhido pelo `main`): o desvio do caso sem voz vira
  incondicional;
- os **eventos** (C1, C2, C3 e C15, `0x01E555D6`): a rotina intermediária volta sempre sem tocar.

O item **VOICE** saiu do menu (53 itens). Os bipes (B0–B7), o `index.idx` e o `cfg_tool.bin` ficam.
No rádio: nenhuma voz, os bipes de tecla certos.

A canária — a tabela do BEEP 3 com uma assinatura, no começo do espaço das vozes — falhou: o roger
tocou o BEEP 2, o caminho de segurança. A v31 mostrou por quê.

## v29 — 25/10 — de volta ao tamanho de fábrica (não gravada)

A v27 sem a extensão da v28, mais duas coisas:

- **48 bytes a menos:** os rótulos de pontos e passo do espectro vão direto para a rotina de texto,
  sem a cópia com `SPRINTF("%s ")` — a janela já é limpa de preto, e o espaço a mais só pintava
  preto.
- **Código até 3260 bytes,** para terminar antes dos últimos 32 bytes da menor imagem, onde o uboot
  guarda o marcador `BOOT_START_FIRST` (documentado para a família anterior por
  [kagaimiq](https://kagaimiq.github.io/jielie/datafmt/br17-fw.html)). Nas imagens flash2/4/6 o
  código da v26 e da v27 terminava dentro deles.

A conferência `2f` passa a exigir, nas 6 imagens, o tamanho de fábrica, o uboot e a tabela de
partições idênticos e os últimos 32 bytes apagados. Rodada sobre a v27, ela aponta exatamente as
três imagens menores.

## v28 — 25/10 — imagem 8 KB maior ❌ **bootloop, não fica em releases**

Para ganhar espaço de código, as 6 imagens cresceram 8 KB, para dentro da faixa sem partição entre
o fim da imagem e a VM (~224 KB nas 6 variantes). O desmontado mostrava que nada do firmware grava
ali ([seção 14](engenharia-reversa.md#14-flash-interna-partições-e-quem-grava)). O gravador
terminou com sucesso, e o rádio ficou em **bootloop**: logo e reset em menos de 1 s. Voltou pelo
PTT2 + atalho, com a v27.

O caminho da partida era idêntico byte a byte ao da v27, então quem quebrou foi o crescimento.
**Causa não provada:** o uboot e o carregador da UART são cifrados com uma cifra que não é a do
`enc`/`sfc` (testadas as 65536 chaves dos dois), e não dá para ver o que eles fazem com o tamanho
da imagem. A suspeita é a partição PRCT, que a ferramenta da JieLi sempre grava com o tamanho da
imagem (`CODE_LEN`) e que ficou com o antigo.

Da tentativa ficou uma lição de formato: as entradas do UFW vêm uma atrás da outra, e três delas
(`isd_config.ini`, `script.ver`, `blimit.bin`) são cifradas **pela posição no arquivo** — crescer
uma imagem as muda de lugar, e elas têm de ser cifradas de novo. A conferência `1` pegou isso na
primeira montagem.

## v27 — 25/10 — passo alinhado com o pico e o dBm ✅

O rótulo do passo (`25.0k`) desce de y 34 para 37, a altura do pico e do dBm na segunda linha.
Testada no rádio.

## v26 — 25/10 — espectro com a barra atual e o pico; roger BEEP 3 ✅

- **Barra atual em branco.** A coluna do ponto que a varredura está medindo sai em branco (as outras
  continuam azuis), com 3 px no mínimo para aparecer onde não há sinal. Com 80, 40 ou 20 pontos,
  as 2, 4 ou 8 colunas do ponto.
- **Frequência que roda.** A frequência grande de cima acompanha a varredura, trocando junto com a
  barra branca (a cada 5 voltas do laço; cada troca manda 3 KB ao LCD). Com dígitos sendo
  digitados, ela não escreve por cima.
- **Linha do pico.** A frequência mais forte da última passada vai para a segunda linha, onde ficava
  o dBm, e fica até a passada seguinte terminar. Some quando a janela muda.
- **dBm à direita**, embaixo do AM/FM, com o mesmo conteúdo de antes.
- **Roger BEEP 3:** a moeda do Super Mario World, medida do mp3 do dono — 2000 Hz por 70 ms e
  2672 Hz por 330 ms. O menu do roger passa a ter cinco opções, e o BEEP 3 grava o valor 4 (o rádio
  guarda o roger num byte inteiro). Na v31 ele virou **COIN**.

Detalhes nas seções [11](engenharia-reversa.md#11-espectro) e
[12](engenharia-reversa.md#12-roger) da engenharia reversa. Testada no rádio.

## Driver do CHIRP — 24/10 — todo em inglês, e os bancos em blocos no Settings

O firmware é o mesmo da v1.0T; muda só o `bj8300_v1.0TEMPRA.py`.

- **Todo em inglês**, porque o módulo é usado por gente do mundo todo: os textos da tela, os
  avisos, as mensagens de erro, os comentários e os nomes internos.
- **Settings → Banks** com um bloco por banco (**BANK 1** a **BANK 16**), cada um com **Name**
  (editável), **Channels** (quantos canais gravados ele tem, só leitura) e **Enabled**. Até aqui
  havia só uma lista de "Banco N ligado", e o nome só se editava na aba Banks (duplo clique no
  cabeçalho da coluna, que continua valendo).
- **Banco sem canal gravado não liga**, a mesma regra do firmware. O CHIRP desmarca o checkbox na
  hora, e a regra é conferida no clique, não pela contagem de quando a página abriu. Tirar o
  último canal de um banco na aba Banks o desliga sozinho, e o upload desliga qualquer banco
  ativo e vazio antes de gravar.
- **Name e Enabled só são gravados quando mudam nesta página.** O CHIRP monta a página uma vez,
  então um nome dado na aba Banks depois disso não é desfeito pelo valor velho da página.
- O checkbox que fica cinza depois de marcar e desmarcar é do CHIRP, não do módulo: o "Voice
  Prompts" do driver de fábrica fica igual, e o valor gravado sai certo.

Conferido no CHIRP de verdade (com o wxPython), lendo o rádio pelo cabo, só leitura: a página
mostra os 16 blocos com os nomes e as contagens do rádio. O banco 8, vazio, não ligou. O banco 1
ligou, e o nome digitado no Settings foi gravado na imagem. Os três testes passam, com os casos
novos (blocos, contagem, recusa, validação no clique, desligar sozinho, valor velho que não volta,
e o upload que desliga banco vazio).

No [release v1.0T](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v1.0T), o
`bj8300_v1.0TEMPRA.py` foi trocado por este (sha256 `073c73b5…`, conferido baixando sem login) e
as notas do release ganharam um aviso da troca. Os outros arquivos do release não mudaram.

## v1.0T — 24/10 — a primeira versão estável ✅

A v25 virou a **v1.0T** ("T" de Tempra), a primeira versão estável. É o mesmo arquivo, byte a
byte (sha256 `e8b18e68…`), agora com o nome da versão: `firmware/releases/BJ8300_BANK_v1.0T.anc`.
O menu `VERSION` do rádio já mostrava `Firmware: V1.0T` desde a revisão dos textos.

Publicada no [release v1.0T do GitHub](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v1.0T), junto com o módulo do CHIRP, o gravador e o
driver do cabo. O README ganhou, logo no começo, tudo o que mudou desde a V0.12 e o passo a passo
da gravação e do CHIRP (modo desenvolvedor, carregar o módulo, achar o rádio em **Baojie** →
**BJ8300_v1.0TEMPRA**), com o aviso de não usar os modelos de fábrica do CHIRP nem módulos
antigos com este firmware.

## v25 — 24/10 — scramble de 2700 a 3400 Hz ✅

- **SCRAMBLE com nove opções, em ordem crescente: OFF e de 2700 a 3400 Hz, de 100 em 100.** É
  para cobrir os outros modos do Baofeng, e não só o 3 (2900 Hz). Os valores que já estavam
  gravados nos canais não mudam: o 1 continua 3400 Hz (o ON de fábrica, o que fala com os outros
  BJ-8300) e o 2 continua 2900 Hz. As frequências novas ficam do 3 ao 8.
- **Como:** a rotina que aplica o scramble escolhia entre duas frequências por "valor é 1 ou
  não". Agora 14 bytes dela leem a frequência de uma tabela nossa, pelo valor gravado, com o índice
  mascarado em 4 bits. O get e o set do item são nossos e traduzem posição e valor, e o set grava
  pelo de fábrica. A tabela de fábrica volta a ficar intacta. Detalhes na
  [seção 13 da engenharia reversa](engenharia-reversa.md#13-scramble).
- **Driver do CHIRP:** as nove opções no canal e nos VFO A e B, na mesma ordem do rádio. O teste
  tira do `bancos.c` o valor que cada opção grava.
- **Conferência:** a `4k` foi refeita. Ela confere cada frequência, a ordem do menu, os nomes, a
  ida e volta posição ↔ valor e os 14 bytes do remendo, e foi testada trocando duas posições.

Código: 3012 B de 3292. Build reprodutível, zero desvios em remendo, os três testes passando.
**Testada no rádio** (24/10): os modos 1, 2 e 3 do UV-17L se entendem com o BJ-8300, cada um
numa das frequências do menu.

## v24 — 24/10 — scramble que fala com o Baofeng UV-17L ✅

- **SCRAMBLE com três opções: OFF, 3400 Hz, 2900 Hz.** O scramble do chip é inversão de espectro,
  e a frequência de inversão sai de uma tabela de duas entradas no firmware. A primeira entrada
  (3400 Hz) é a que a opção ON de fábrica usa. A segunda (3500 Hz) nenhuma opção alcançava, e
  agora vale **2900 Hz**, que é onde o UV-17L inverte no modo 3. As duas frequências foram medidas
  na gravação do dono, com um tom de 1 kHz. Os modos 1 e 2 do UV-17L não batem com o BJ-8300.
  O get e o set do item continuam os de fábrica; mudam só a quantidade de opções, os nomes e os
  2 bytes da tabela. Detalhes na [seção 13 da engenharia reversa](engenharia-reversa.md#13-scramble).
- **Driver do CHIRP:** o scramble do canal e o dos VFO A e B mostram e gravam as três opções. No
  VFO, a base parte o valor em dois campos, e o driver grava como o rádio grava: o nibble alto do
  byte e mais nada.
- **Conferência:** a `4k` confere a tabela do scramble. A `2e` é nova e vale para tudo: o app.bin
  decifrado tem de ser o mesmo nas 6 imagens. Até aqui só o código e a tabela de menus eram
  conferidos nas seis; os remendos do roger e do scramble, só na primeira. As duas foram testadas
  com o defeito que devem pegar (a v23, sem o remendo, e uma cópia com um byte trocado só na
  segunda imagem).

Código: 2804 B de 3292. Build reprodutível, zero desvios em remendo, os três testes passando (6
conferências novas do scramble no CHIRP de verdade). **Testada no rádio** (24/10): com o
scramble em 2900 Hz, o BJ-8300 e o UV-17L no modo 3 se entendem.

## v23 — 24/10 — BEEP 2 na velocidade do mp3 ✅

Na v22 o BEEP 2 funcionou, mas levava 0,8 a 1 s, contra ~0,4 s do mp3. A causa está no firmware: a
rotina de espera que o roger usa (`0x01E36286`) conta em **unidades de 2 ms**, não em ms — o
temporizador interrompe a cada 48000 ciclos de 24 MHz (2 ms, `0x01E3E44C`) e a espera vai até o
contador andar o dobro do que se pede. Os `100` da v22 davam 200 ms por tom. Agora cada tom espera
50 unidades = **100 ms**, e o BEEP 2 inteiro fica em ~0,4 s. (O BEEP de fábrica, com 40 unidades,
sempre teve 80 ms por tom; ele não mudou.)

Só muda o número da espera; código e ganchos são os da v22. **Testada no rádio** (24/10): funcionou.

## v22 — 24/10 — roger BEEP 2, e o driver do CHIRP numa sessão só

- **ROGER com quatro opções: OFF, BEEP 1, BEEP 2, TONE1200.** O BEEP 1 é o BEEP de fábrica
  (1000 Hz e 850 Hz, 80 ms cada); o **BEEP 2** toca os quatro tons do mp3 que o dono mandou —
  **1125, 1857, 1359 e 931 Hz, 100 ms cada** —, transmitindo, logo antes de o rádio voltar a
  receber. Os valores gravados continuam os de fábrica (BEEP 1, TONE1200 = 2) e o BEEP 2 é o 3, que
  cabe nos 2 bits do ajuste; o menu troca a ordem. Os quatro tons saem com o mesmo volume (no mp3 o
  segundo é mais baixo). Detalhes na [seção 12 da engenharia reversa](engenharia-reversa.md#12-roger).
- **Driver do CHIRP:** a leitura falhava no rádio com "Radio returned unknown identification
  string". O driver lia canais e ajustes numa sessão, saía com `E` e abria outra para os bancos;
  mapeado no firmware, o `E` responde com um ACK que o CHIRP não lê, e a sessão só fecha numa volta
  do laço sem bytes chegando — o `PROGRAM…` da segunda sessão era descartado e o CHIRP lia o ACK que
  sobrou. Agora é **uma sessão só** para tudo, e na gravação a conferência do firmware vem antes de
  gravar qualquer coisa (num rádio de fábrica nada é gravado). O driver também mostra e grava o
  BEEP 2. O rádio simulado do teste passou a se comportar como o firmware no `E`, e com ele o driver
  antigo falha exatamente com a mensagem que apareceu no rádio.

Código: 2764 B de 3292. Build reprodutível, zero desvios em remendo, os três testes passando (6
conferências novas do roger no CHIRP de verdade, 4 novas na clonagem). **No rádio:** o BEEP 2
funcionou, mas com 200 ms por tom em vez de 100 (corrigido na v23).

## v21 — 24/10 — a v20 sem o bootloop ✅

O mesmo conteúdo da v20 (espectro 2× mais rápido, passo de 10 kHz, 320/640 pontos, pico seguro,
verde `0x0240`), com o código gravado onde o linker o ligou. Código e ganchos são byte a byte os da
v20; muda só o lugar do bloco na flash.

**Por que a v20 entrava em bootloop:** o linker alinha a seção de código pelo maior alinhamento
que encontra dentro dela, e a v20 trouxe as tabelas de ponteiros dos rótulos novos (alinhamento 4):
o código saiu ligado para `0x01E96124`, mas o montador gravava num endereço fixo, `0x01E96122`. Tudo
ficou 2 bytes fora do lugar, e o primeiro gancho a rodar — o do fim da partida, logo depois do logo
— pulava para o meio de uma instrução. Nenhuma conferência pegou porque todas usavam o mesmo
endereço fixo dos dois lados.

**O que impede de novo:** o código começa no primeiro endereço múltiplo de 4 (`0x01E96124`); o
`montar.py` lê o endereço do código no ELF e recusa montar se não for onde ele grava; e o
`conferir.py` ganhou a `2c` (endereço ligado = gravado) e a `2d`, de ponta a ponta: cada um dos 33
desvios do firmware para o código novo é seguido até a flash, e os bytes que estão lá, decifrados,
nas 6 imagens, têm de ser os do ELF. Rodadas contra a v20, as duas reprovam — a `2d` aponta
exatamente o gancho da partida.

Código: 2558 B de 3292. Build reprodutível, zero desvios em remendo, os três testes passando.
**Testada no rádio** (24/10): "funcionou perfeito"; a varredura ficou cerca de 1 s mais rápida.

## v20 — 24/10 — espectro mais rápido, 10 kHz, 320/640 pontos, pico seguro, verde mais escuro ❌ **bootloop, retirada**

- **Espectro duas vezes mais rápido:** cada volta do laço passa a medir um ponto e já sintonizar o
  seguinte, em vez de gastar uma volta para cada coisa. O chip continua tendo uma volta inteira
  entre sintonizar e medir, como de fábrica, então a medida sai igual: 160 pontos em ≈ 2,5 s
  (eram 5 s).
- **Passo de 10 kHz:** o OK passa por 6,25 → 8,33 → **10** → 12,5 → 20 → 25 kHz (filtro do chip o
  mesmo do 8,33 e do 12,5).
- **320 e 640 pontos:** o # passa por 160 → 80 → 40 → 20 → **640** → **320**. O gráfico continua
  com 160 colunas; cada coluna mede 2 ou 4 frequências e mostra a maior, e parar num sinal acontece
  na frequência exata dele. Com 25 kHz, 640 pontos cobrem 16 MHz; a varredura leva ≈ 5 s (320) e
  ≈ 10 s (640).
- **Pico seguro:** a barra sobe na hora e, quando o sinal some, desce a metade do caminho a cada
  passada. Um sinal curto fica marcado por algumas passadas e o ruído para de piscar. Trocar de
  janela (digitar frequência, OK, #, entrar no espectro) limpa o gráfico.
- **Verde do realce mais escuro:** `0x0240` (#004900, degrau 18), contra o `0x02C0` (#005900, 22)
  da v17 à v19.
- Os índices novos (640, 320 e 10 kHz) entram no fim da configuração que o rádio grava, então os de
  fábrica mantêm o valor. **Antes de voltar para uma versão anterior**, deixe o # num de 160/80/40/20
  e o passo fora do 10 kHz: as versões anteriores não conhecem os novos e mostrariam lixo.

Duas coisas do plano saíram diferentes do proposto, por motivo concreto:
- **"Redesenhar o texto do pico só quando muda"** não tinha o que ganhar: mapeado, o texto em dBm
  só é desenhado uma vez por passada e quando a varredura para — não a cada coluna, como eu tinha
  dito.
- **"Média de leituras por ponto"** não entrou como várias leituras seguidas: sem saber de quanto em
  quanto tempo o chip renova o RSSI, ler duas vezes seguidas pode devolver o mesmo número e não
  limpar nada, e custaria tempo. A descida pela metade do pico já é uma média entre a passada nova
  e a anterior. "Sempre 160 pontos" é o que o # em 160, 320 e 640 já dá; com 20/40/80 os degraus
  são o próprio significado de medir menos pontos.

Mapa completo na [seção 11 da engenharia reversa](engenharia-reversa.md#11-espectro). Código: 2558 B
de 3294. Build reprodutível, zero desvios em remendo, os três testes passando. **No rádio: bootloop**
— o logo aparece e o rádio reinicia em menos de 1 s, em laço. Causa e correção na v21.

## v19 — 24/10 — seta continua o espectro, e a tabela de menus no lugar ✅

- **Espectro:** parado num sinal achado, a seta (de cima ou de baixo) **continua a varredura** e,
  dessa vez, não mexe no limite. Enquanto varre, a seta faz o que sempre fez (sobe ou desce o
  limite). A continuação é exatamente a retomada que o próprio firmware faz quando o sinal cai
  (`0x01E4AEFC`: fecha o áudio e passa ao próximo ponto), e o build confere isso nos bytes de
  fábrica (verificação `4i`). O gancho entra numa instrução de 4 bytes do tratador de teclas do
  espectro (`0x01E4BFBE`); os registradores que a chamada nova suja foram conferidos mortos ali em
  todos os caminhos. Detalhes na [seção 11 da engenharia reversa](engenharia-reversa.md#11-espectro).
  O bipe dessa tecla passa a ser o das teclas sem função no espectro (código 0), não o da seta.
  Se o sinal for forte, a varredura pode parar de novo no ponto vizinho do mesmo sinal: aí é
  apertar de novo.
- **Espaço:** a tabela de menus nova passa a ser gravada **no lugar da original** (as 54 vagas, com
  o item zerado do fim, são exatamente os 54 itens dela), em vez de ocupar 1512 bytes da área livre.
  O código tem agora 3294 bytes disponíveis, contra 1782. Provado antes que mais nada lê a tabela
  original; o ponteiro dela fica como era. O código e a tabela saíram byte a byte iguais aos da
  v18, só a tabela em outro lugar.

Código: 1792 B de 3294. Build reprodutível, zero desvios em remendo, os três testes passando.
**Testada no rádio** (24/10): para no sinal, a seta continua sem mexer no limite, e o bipe ficou bom.

## Driver do CHIRP — 24/10 — sem zonas, e a trava do firmware refeita

Revisão geral do `chirp/bj8300_v1.0TEMPRA.py`, com um teste novo (`tests/teste_clonagem.py`) que
roda o `sync_in`/`sync_out` inteiros do CHIRP contra um rádio simulado, nos dois firmwares:

- **Zonas:** o driver já não mostrava nada de zona (a base BJ7800 esconde, e o modelo de 15 zonas
  fixas é trocado pelos bancos) — levantado ajuste por ajuste no CHIRP real: 111 ajustes em 4
  grupos, nenhum de zona. O que faltava era o **modo**: ele continua no firmware (`b[0x14BD4]`,
  que o cabo lê e grava em `0x9028` — deduzido da rotina que salva os ajustes, `0x01E3AB36`, e
  conferido no formato do CHIRP), e sem o item de menu o rádio não sairia dele. Agora todo upload
  grava **Full Channel**. O rádio do dono já estava em Full Channel (dump de 24/10).
- **Trava do firmware:** comparava a leitura estendida de `0x0C0000` com a leitura normal de
  `0x0000` — mas a normal volta decifrada e a estendida crua, então nunca coincidiam. Contra um
  rádio de fábrica ela só segurava porque a resposta longa dele (4 + `0x8C` bytes, lido no tratador
  `0x01E4BB6E`) dessincronizava o cabo, e a mensagem era um "Failed to read block" genérico. Agora
  o driver lê o cabeçalho da resposta: `0x40` = firmware dos bancos; outra coisa = fábrica,
  descarta o resto e para com a mensagem certa.
- Rodado contra o driver antigo, o teste novo falha exatamente nesses pontos (Full Channel,
  mensagem, cabo dessincronizado) e passa no que importava: nenhuma gravação estendida chegava ao
  firmware de fábrica.

Os bancos em si (formato, marca, soma, pertinência múltipla, só os setores mudados) passaram em
tudo: 27 + 20 + 16 conferências.

## v18 — 24/10 — fundo verde também no RX/TX

Na v17 a caixinha do **RX/TX**, na ponta da barra, ficava com fundo preto (e os fiozinhos entre os
segmentos da barra também, enquanto recebe ou transmite).

Ao receber ou transmitir, o firmware passa por outro caminho (`0x01E40F1C` com argumento 1 ou 2):
redesenha a barra do lado afetado numa **janela própria** `(19, 140, y, y+9)` — segmentos e o texto
RX/TX em x=127 — e manda por `0x01E3B7CA`; no modo frequência, redesenha ainda a linha grande, que
sai por `0x01E41008`. Os dois envios entraram no gancho do envio, com a mesma trava: só fica verde a
janela que cai na área do lado em evidência. O envio de `0x01E3B7CA` fica dentro de um bloco
condicional (`if (r8 != 0)`); conferido no arquivo final que o prefixo do bloco ficou intacto e só
o destino da chamada mudou.

Sem código novo (1732 B), 16 sítios no envio e 2 na limpeza, build reprodutível, zero desvios em
remendo. **Ainda não testada no rádio.**

## v17 — 24/10 — bloco inteiro verde, sem faixas pretas, e verde mais escuro ✅

**Testada no rádio:** "ficou excelente, tá perfeito" — muda de lado, fica da cor certa, sem as faixas
pretas. Só a caixinha do RX/TX continuou com fundo preto (v18).

Fecha as faixas finas pretas que sobravam na v16 (entre o nome e a frequência, e entre a frequência
e a barra), mapeadas e conferidas pixel a pixel nas fotos.

- **De onde vinham:** nenhuma janela desenha ali, então o gancho do envio não tinha o que
  recolorir, e a faixa ficava com o que a limpeza da tela deixou: preto.
- **Quem limpa:** `0x01E3ACBA(2)` enche de preto a área do lado em evidência (72 linhas a partir
  de 16 com o A, de 56 com o B), a do outro lado, e desenha **a linha separadora branca** (88 ou
  55). É a mesma limpeza que a troca de lado faz, então nunca sobra verde velho de um layout no
  outro.
- **O conserto:** um gancho nas duas chamadas que limpam e redesenham a tela principal
  (`0x01E3C294` — partida, saída do menu e mais 14 chamadores — e `0x01E40F66`, a troca de lado)
  deixa a limpeza correr e enche de verde a área do lado em evidência. As janelas vêm por cima, e
  nos vãos fica o verde. A entrada do menu também limpa assim, mas por outra chamada, e não é
  tocada; o redesenho sem limpeza (o da varredura, por exemplo) também não, para não piscar.
- **Verde mais escuro:** `0x02C0` (#005900), entre o `0x0380` da v16 (claro demais no bloco
  inteiro) e o `0x0280` (que tinha sido pedido mais claro).
- **Espaço:** as rotinas do firmware passaram a ser chamadas por símbolo absoluto (`FIRMWARE()`),
  e cada chamada caiu de 8 para 4 bytes — mesmo destino. O código ficou em 1732 dos 1782 bytes,
  com o gancho novo dentro. A verificação nova `4g` recalcula o destino de cada `call`/`goto`
  gerado e reprova qualquer um que não seja uma função interna ou uma rotina declarada; testada
  tirando uma declaração, acusou.

Build reprodutível, zero desvios em remendo, 16/16 sítios nas seis imagens. **Ainda não testada
no rádio.**

## v16 — 24/10 — endereços da janela corrigidos ✅ **realce funcionando**

**Testado no rádio:** o bloco do lado escolhido fica verde — linha do `H`, nome, frequência, número
e barra — e, ao trocar de lado, o anterior volta a preto e o novo fica verde. Ficam **faixas finas
pretas** onde nenhuma janela desenha (entre o nome e a frequência, e entre a frequência e a barra);
as fotos batem pixel a pixel com o que o mapa previa — ver [mapa-da-tela.md](mapa-da-tela.md),
seção 8.

**A v15 não pintava nada por um erro de conversão de endereço**, não de lógica. O `llvm-objdump`
mostra os imediatos em decimal: a `janela()` grava y0 em `b[83466]`, y1 em `b[83470]` e os bytes por
linha em `h[83472]` — que são **`0x1460A`, `0x1460E` e `0x14610`**. Eles tinham sido convertidos
como `0x145CA`, `0x145CE` e `0x145D0` (0x40 a menos; o erro veio do mapa da sessão anterior), e o
gancho lia três variáveis alheias. Na "conferência" do código gerado comparei o rótulo hex com o que
eu acreditava, em vez de comparar 83402 com 83466.

Como foi achado: com a v15 confirmada no rádio (sem `ZONE` no menu), cada elo foi provado de novo —
os 13 sítios nas **seis** imagens do arquivo gravado, a trava (a barra de fábrica só aparece porque
o `layout()` devolve 2 ali), o acesso de 16 bits à RAM de vídeo (`0x01E6C18E` grava 32 bits dentro
dela), o DMA (`0x01E38540` lê de `0x10190` e espera terminar). Sobrou o endereço, e em decimal o
erro ficou óbvio.

Mudou:

- `JAN_Y0`, `JAN_Y1` e `JAN_LINHA` com os endereços certos, anotados com o decimal ao lado.
- **Verificação nova (`4f`)**: a montagem lê os endereços das próprias instruções da `janela()` no
  firmware de fábrica (`0x01E3AD3E`, `0x01E3AD5E`, `0x01E3AD6E`, `0x01E3AD86`) e compara com os
  `#define`. Testada com o valor errado da v15: reprova.
- **14º sítio**: a linha de informações do lado em evidência (`0x01E3B2C4`, a do `H`), y 18 com o
  A e 57 com o B. Ela só é desenhada para o lado expandido, então entra sempre verde.

Mesmo tamanho (1776 B), build reprodutível, zero desvios em remendo, 14/14 sítios nas seis imagens.

## v15 — 24/10 — realce no envio ao LCD ⚠️ **não pintou nada**

**Testado no rádio:** tudo preto, inclusive a barra ao trocar de canal. Causa na v16, acima: três
endereços convertidos errado do decimal. O desenho abaixo (gancho no envio, trava pelo `layout()`)
continua valendo na v16.


Feito depois de mapear o caminho de desenho inteiro, o que explicou com endereço os dois sintomas
que o usuário relatou na v14 (detalhes em [mapa-da-tela.md](mapa-da-tela.md)):

1. **«o verde só sai no fundo da barra de sinal, e só ao mudar de canal com a seta»** — os três
   ganchos da v14 estavam todos em **atualizações parciais**. O redesenho completo, que é o que
   corre ao trocar de A para B, passa por `0x01E3C132` (as três faixas de barra) e pelo desenhador
   de bloco `0x01E3BD04`, que **não tinham gancho nenhum**.
2. **«o quadrado completo continua preto»** — o fundo do texto não vem de `janela()`: cada rotina de
   texto enche a célula de cada caractere com uma cor própria, preta fixa (o `r8 = 0` de
   `0x01E3BAD8`, que vai para o desenhador de glifo `0x01E388EC` e para o vão `0x01E38978`). Trocar
   a cor da janela nunca ia pintar o bloco.

Agora o gancho entra **no envio** (`envia()`, `0x01E3ADBC`) e troca por verde todo pixel preto do
pedaço antes de ele ir para o LCD: fundo da janela, célula de caractere e vão ficam verdes de uma
vez, e o que tem cor própria (texto branco, segmentos da barra) passa intacto. São **13 sítios**,
todas as chamadas de `envia()` dentro das seis funções que desenham a tela de dois VFOs — `call` de
4 bytes trocada no lugar, sem crescer o código.

Qual bloco está em evidência sai da **própria rotina do firmware** (`0x01E3B1A2`), a mesma que ele
usa para posicionar cada linha: ela devolve 2 com o A em evidência, 1 com o B e **0 quando a tela
não é a de dois VFOs** (a de um VFO só grava 4 em `b[0x1533D]`). É isso que mantém o verde fora das
outras telas, que usam essas mesmas funções. Os limites de `y` (89 e 57) saem de três tabelas do
firmware e têm folga larga: 74 contra 91 com o A em evidência, 41 contra 69 com o B.

O gancho **não desenha nada** — só lê os limites que `janela()` já gravou e escreve dentro do
buffer, com trava no tamanho dele; o estouro da v13 é impossível por construção. Conferido no
código de máquina gerado em `0x01E963FA`, instrução por instrução.

Código novo: 1776 B dos 1782 disponíveis. Montagem fecha em `RESULTADO: tudo certo`, build
reprodutível (mesmo sha256 depois de apagar `build/`) e zero desvios caindo dentro de remendo.

## v14 — 24/10 — realce refeito a partir do mapa da tela ⚠️ **não funcionou**

Consertou os dois defeitos da v13, cada um achado no desassemblado:

1. **O reset** era estouro do buffer de vídeo. A v13 pintava o bloco inteiro numa chamada só — 71
   linhas em largura cheia = **22.720 bytes** — e o buffer em 0x10190 tem **10.240** (uma banda de
   160×32). `janela()` não tem trava de tamanho (laço em `0x01E3AD8E`), então o excedente caía em
   cima do buffer de texto, da base global e das flags de redesenho.
2. **O realce não aparecer** era variável errada: `tx_ab` (`0x14B84`, o ajuste gravado na memória de
   dados) em vez de **`b[0x15E04]`**, que é o estado da tela que o próprio firmware consulta.

O gancho passou a entrar em **três janelas** (nome+frequência em `0x01E4B270`, barra de sinal em
`0x01E41468`, número do canal em `0x01E4B314`), sem mexer na geometria.

**Testado no rádio:** liga, troca de A para B e **não reinicia mais** — o estouro estava mesmo
resolvido, e essa parte é definitiva. Mas o realce continuou errado: verde só no fundo da barra de
sinal e só ao mudar de canal com a seta.

**Erro de método, e vale registrar:** os três sítios foram escolhidos a partir de um levantamento
*parcial* da tela, que parou nas atualizações parciais e não chegou ao redesenho completo nem às
rotinas de texto. As duas causas estão na v15, acima.

## v13 — 24/10 — realce do VFO ⚠️ **com problema conhecido**

- **Realce do bloco do VFO selecionado** (gancho em `0x01E41468`, a chamada que pinta a faixa da
  barra de sinal).
- **`ZONE` e `Zone Or Channel` removidos** do menu (a pedido), devolvendo 56 bytes de tabela.
- `setor_livre` saiu do caminho de gravação pelo cabo (a área já é comprovadamente exclusiva).

**Observado no teste, ainda não corrigido:**

1. O rádio liga e troca de A para B normalmente.
2. O realce **não aparece**: os dois lados continuam com fundo preto.
3. **O rádio reinicia** ao trocar de canal com a seta no lado em evidência — em A ou em B, mesmo
   comportamento.

Causa ainda **não determinada**. O levantamento de qual rotina desenha cada parte da tela principal
está em [mapa-da-tela.md](mapa-da-tela.md); enquanto ele não fechar com evidência no
desassemblado, não sai v14.

**Corrigido na v14** (acima). A v12 continua sendo a última versão testada no rádio.

## v12 — 24/10 — cabo de 24 bits, para ler e gravar

- Comando estendido no cabo: **bit 7 do tamanho** liga endereço de 24 bits, bloco de 64 B. Leitura
  alcança o chip inteiro; gravação só em `0xC1000..0xD1FFF`.
- Um gancho só atende os dois comandos, porque `'R'` e `'W'` chamam **a mesma rotina**
  (`0x01E43970`, 0 lê / 1 grava).
- Validado no rádio: `BNK3` lido em `0xC1000`, gravação conferida byte a byte, trava recusando
  endereço fora da área, e os bancos do próprio usuário lidos com as somas batendo.
- Espaço: as marcas dos registros viraram dois `u16` comparados em dois acessos e a marca passou a
  ser deduzida do endereço — 70 bytes economizados, formato gravado inalterado.

**Corrigiu dois erros do v11:** a base do pacote do cabo era `0x16671` (e não `0x16691`), e o
tratador dispara com **4** bytes, então pacote de 5 não funciona — o byte extra ainda envenenava o
comando seguinte.

## v11 — 24/10 — primeira tentativa de leitura estendida ❌

Pacote de 5 bytes. Não funcionou (ver acima) e travava o cabo até desligar o rádio.

## v10 — 24/10 — saída do editor de texto

Gravar nome de banco deixava o `abc` do teclado preso no cabeçalho do menu: faltavam as duas
chamadas que o `CH-NAME` faz ao terminar (`0x01E3ACBA(2)` e `0x01E3C7AA`).

## v9 — 24/10 — barra de sinal no scan

Durante a varredura a barra ficava congelada no nível do último canal achado e o número do canal
descasava do nome: a chamada que avança o canal (`0x01E46EB6`) não marcava a tela como suja.

## v8 — 23/10 — bancos em `0xC1000` (fim da faixa branca)

A imagem de abertura mora em `0x10000` — exatamente onde os bancos estavam sendo gravados. Apagar o
setor do cabeçalho e o do banco 1 comia as primeiras linhas do logo (flash apagada lê 0xFF, que em
16 bits é branco). Bancos movidos para `0xC1000`, mais a trava `setor_livre`, que só grava em setor
apagado ou que já seja nosso.

## v7 e anteriores — 22 a 23/10 — a feature

- 16 bancos, nome de 12 caracteres, canal em quantos bancos quiser, vários ligados ao mesmo tempo.
- Filtro reescrevendo os dois mapas de bits que o firmware já usa, sem alterar nenhuma função.
- Menu hierárquico: `BANK`, `BANK NAME`, `BANK CH`, juntos no lugar dos itens de zona.
- Setas do menu invertidas e 25 textos em inglês revisados (versão `V1.0T`).

Erros corrigidos no caminho, todos com causa identificada:

| Sintoma | Causa |
|---|---|
| Rádio não ligava | O blob foi gravado em claro numa área que o SFC decifra por endereço |
| Valor do item sempre errado | O valor do menu está em `0x14BFC`, não no endereço suposto antes |
| Tela riscada e checksum falhando | `0x10190` é a **memória de vídeo**, não um buffer de setor |
| Faixa branca no logo | Bancos gravados em cima da imagem de abertura (`0x10000`) |

## Diagnósticos de tela — 24/10

Três firmwares de diagnóstico foram gravados para descobrir qual chamada pinta qual pedaço da tela
(o firmware não tem símbolos e as coordenadas mudam conforme o VFO selecionado):

1. **diag** — duas faixas candidatas em cores diferentes. Resultado: a faixa da barra de sinal é
   pintada por `0x01E41468`; a outra candidata não aparece nessa tela.
2. **diag2** — **bootloop**. Pintou 23 "cargas de cor" de uma vez; em `0x01E45ED8` aquele
   registrador zera um buffer de 15 bytes antes de virar cor, e em `0x01E3C156`/`0x01E3C17E` ele
   vira o `x0` da chamada. Recuperado pelo combo PTT2 + atalho.
3. **diag3** — 12 sítios, cada um conferido no desassemblado. Resultado: na tela de dois VFOs, só a
   faixa da barra passa por `janela()`; nome e frequência recebem o fundo dentro da rotina de
   texto.

**Lição que ficou:** mexer em constante no meio do código exige olhar o registrador antes — se a
carga não está colada no uso, ela provavelmente serve para outra coisa.
