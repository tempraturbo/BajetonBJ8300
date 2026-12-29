# 🛠️ Desenvolvimento

<p align="center">
  <a href="desenvolvimento.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

## Ferramentas pelo cabo

Em [tools/cabo/](../../tools/cabo/), em PowerShell, sem instalar nada:

| Script | Para que serve |
|---|---|
| `cabo.ps1` | Biblioteca: handshake, `Le-Bloco`, `Grava-Bloco` (as outras usam) |
| `mapa_memoria.ps1` | Prova a leitura de 24 bits, diz se os dados vêm crus, acha o **tamanho real do chip** e lista o que existe acima de 64 KB |
| `ler_memoria.ps1` | Despeja os 64 KB que o protocolo de fábrica alcança e confere canais e calibração (só leitura) |
| `teste_cabo_grava.ps1` | Prova a gravação na área dos bancos e que o firmware **recusa** gravar fora dela; limpa no fim |
| `logo.ps1` | Lê (e, num firmware que libere a faixa, grava) a imagem de abertura |

Conversão da imagem de abertura: `python -I firmware/scripts/logo_bmp.py para-radio entrada.bmp
saida.bin previa.png` (BMP 160×138 de 24 bits → RGB565, o mesmo que o CPS11 produz, conferido byte
a byte).

> **Nunca mande nada antes do magic** (nem `E`, nem zeros): o rádio compara o magic desde o início
> do buffer e qualquer byte à frente faz todas as tentativas seguintes falharem até desligar o
> aparelho. E o magic termina em `U`, que é comando do modo UPDATE — insistir com o rádio fora de
> sincronia faz ele entrar em UPDATE sozinho.

## Compilar

Qualquer pessoa compila o firmware no Windows só com o que está no repositório: o compilador da JieLi
(clang para `pi32v2`) vem junto, em [`tools/jl-toolchain-2.5.3`](../../tools/jl-toolchain-2.5.3/LEIA-ME.md),
e faltam só dois programas gratuitos.

**1. Instale, uma vez só:**

| Programa | Onde | Detalhe |
|---|---|---|
| **Git para Windows** | <https://git-scm.com/download/win> | o instalador com as opções padrão serve; ele traz o `bash` que roda o build |
| **Python 3.8 ou mais novo** | <https://www.python.org/downloads/> | na primeira tela do instalador, marque **"Add python.exe to PATH"** |

**2. Baixe o repositório:** `git clone https://github.com/tempraturbo/BajetonBJ8300.git`, ou, no
GitHub, **Code → Download ZIP** (e descompacte).

**3. Compile:** dois cliques em **`compilar.bat`**, na raiz do repositório. Ou, no Git Bash, dentro da
pasta do repositório:

```sh
sh firmware/build.sh
```

Leva uns dois minutos. No fim aparecem `RESULTADO: tudo certo`, as quatro linhas da pilha com `ok` e o
arquivo pronto, **`firmware/build/BJ8300_BANK.anc`**: é ele que se grava no rádio
([como gravar](../../README.md#-como-gravar-o-firmware-passo-a-passo)). Se faltar o Git ou o Python, o
`compilar.bat` diz qual e onde baixar.

O build compila `firmware/src/bancos.c` e `firmware/src/tela.c`, monta o `.anc` a partir do original e
**confere** o resultado: CRCs das 12 entradas, código e tabela de menus presentes e iguais nas 6
imagens de flash, itens de menu, todos os ganchos e remendos, textos, e que nenhum byte foi alterado
fora dos trechos previstos — nem perto das áreas protegidas. Depois mede a **pilha**
(`firmware/scripts/pilha.py`): o código novo roda na pilha de quem o chama, e o caminho mais fundo
dele não pode passar do que o firmware de fábrica já usa ali. O build é reprodutível: o mesmo fonte
dá o mesmo `.anc`, byte a byte, então dá para comparar o sha256 com o do release. Antes de compilar
ele confere o sha256 dos cinco arquivos do compilador; para usar outra cópia do compilador, aponte a
variável `JL_TOOLCHAIN` para ela.

**Opcionais:**

- **Prévia da tela no PC** (abaixo): `pip install ziglang`.
- **Teste do Morse e do APRS** (o pacote, o AFSK, o decodificador e a leitura do Morse nas capturas do rádio, no PC):
  `python -I tests/teste_mensagem.py`,
  com o mesmo zig; e o laço da recepção do APRS inteiro, com o modem, a flash e as teclas imitados:
  `python -I tests/teste_rx.py`.
- **Testes das teclas, do manipulador e da conversa** (o código do firmware compilado para o PC, com o mesmo zig):
  `teste_laterais.py`, `teste_manipulador.py`, `teste_banda.py`, `teste_conversa.py` e `teste_remoto.py`, em `tests/`.
- **Testes do driver do CHIRP:** `python -I tests/teste_bj8300.py` não precisa de nada;
  `python -I tests/teste_chirp_real.py` precisa do CHIRP
  (`pip install https://codeload.github.com/kk7ds/chirp/tar.gz/refs/heads/master --no-deps`).
- **Estudar o firmware de fábrica:** o build deixa o desmontado inteiro em `firmware/build/app.dis`, e
  os scripts de `firmware/scripts` trabalham sobre ele: `desmonta.sh` (um trecho), `contexto.py` (quem
  chama um endereço, com os argumentos), `fluxo.py` (os caminhos dentro de uma rotina) e
  `escritas.py` (quem lê ou grava um endereço de RAM).

**Orçamento de espaço:** desde a v187 o código novo mora principalmente no **arquivo TEMPRA**, que o montador põe na
corrente de arquivos da área do app (a seção 51 da [engenharia reversa](../engenharia-reversa.md)). Ele tem o menor
número de setores de 4 KB em que o código cabe, até 53 (212 KB), e começa no mesmo endereço nas 6 imagens,
`0x01E95C28`. A V4.8T usa 9 setores, com 33000 bytes, contando a tabela do menu, que tem 128 vagas.

O resto continua onde estava, dentro do `app.bin`:

- **o lugar dos decodificadores G.729 e MP3**, com as telas B, o WATCH, o TRIPLE, o menu em pastas e o APRS (38884
  bytes, dos quais a V4.8T usa 37968);
- **os caminhos das vozes**, só com o que o nosso código chama (2944 bytes, dos quais a V4.8T usa 2944);
- **a tabela de menu de fábrica**, morta desde a v43 (1512 bytes, dos quais a V4.8T usa 1510);
- **a parte morta da tabela de caminhos** (`.sons`; 472 bytes, dos quais a V4.8T usa 468);
- **os nomes de item de fábrica sem ponteiro** (`.mortos1` a `.mortos10`), em 10 pedaços (422 bytes, dos quais a V4.8T
  usa 391);
- **trechos de fábrica mortos** (`.mortos11` a `.mortos20`), com as rotinas do Morse e do APRS levadas para lá na v156
  (1004 bytes, dos quais a V4.8T usa 876);
- **as rotinas de fábrica dos itens que saíram do menu** (`.mortos21` a `.mortos30`), sem chamador desde a v43 (782
  bytes, dos quais a V4.8T usa 732);
- **as rotinas de fábrica do desenho do rádio e do item de memória dele, e as tabelas do menu do rádio**
  (`.mortos31` a `.mortos38`), trocadas pela tela nova e pelo CH MEMORY do rádio desde a v173 (1842 bytes, dos quais
  a V4.8T usa 1786);
- **a rotina de fábrica do tom achado do scan QT** (`.mortos39`), trocada pela tela nova na V4.5T (228 bytes, dos
  quais a V4.8T usa 222).

Até a v186 o código ficava também no fim da imagem (3260 bytes, depois do `eq_cfg_hw.bin`), e o do espectro nos
arquivos de voz C0 e C1 (1066 bytes). Os dois foram para o TEMPRA, e as vozes voltaram a ser as de fábrica. A tabela
do menu morou no lugar do G.729 e do MP3 da v43 à v186, num vetor de 98 vagas, todas ocupadas. Desde a v187 ela está
no TEMPRA, com 128, e a V4.8T usa 127: as 20 pastas e os 107 itens. O SYSTEM > MEMORY mostra no rádio quanto espaço de
código sobra. [docs/engenharia-reversa.md](../engenharia-reversa.md) explica como medir, onde já foi economizado e
por que esses lugares são seguros.

**Prévia da tela B no PC:** `python -I previa/previa.py <pasta>`, de dentro de `firmware/`, grava
cada cenário da tela em PNG. Precisa do zig (`pip install ziglang`), que faz o papel de compilador
de C.

## A aba Wiki do GitHub

A [aba Wiki](https://github.com/tempraturbo/BajetonBJ8300/wiki) é gerada desta pasta, `docs/wiki`, que é a fonte: as
mudanças entram aqui, no mesmo commit do que elas descrevem, e vão para a wiki pelo
[`tools/gera_wiki.py`](../../tools/gera_wiki.py):

```
git clone https://github.com/tempraturbo/BajetonBJ8300.wiki.git ../BajetonBJ8300.wiki
python -I tools/gera_wiki.py ../BajetonBJ8300.wiki
cd ../BajetonBJ8300.wiki && git add -A && git commit -m "Wiki do commit <commit>" && git push
```

O script tira o título do alto (a wiki já mostra o nome da página), troca os links entre as páginas pelos nomes da
wiki, as imagens pelo endereço do `raw.githubusercontent.com` e o resto do repositório pelo `github.com`, e escreve o
menu lateral e o rodapé. Página nova em `docs/wiki` entra na tabela `PAGINAS` dele, senão ele para.

## Estrutura do repositório

```
compilar.bat    compila com dois cliques (Git para Windows e Python 3)
TempraLink-BJ8300.exe  o Tempra Link: programa o rádio pelo cabo (ou, experimental, pelo Bluetooth)
firmware/
  src/          bancos.c (bancos, menus, espectro, cabo), tela.c (a tela principal B) e bancos.ld
  fonte/        a fonte 5x7 da tela B e os ícones, em texto
  previa/       prévia da tela B no PC
  scripts/      montagem (.anc), conferência, pilha, desassemblador, análise
  original/     os de fábrica: BJ8300_V0.12.anc, BJ7800_CN_EN_V0.17_20251126.anc e HF123D_V0.09_260126.anc (o do KSUN HF123D)
  releases/     .anc prontos para gravar
  build.sh      compila, monta e confere
chirp/          driver do CHIRP (bj8300_v4.8TEMPRA.py)
tools/
  jl-toolchain-2.5.3/  o compilador da JieLi (os 5 executáveis que o build usa)
  anc-bootloader/  gravador BinTe ANC Bootloader (BinTalk V1.1)
  ch340-driver/    driver do cabo USB
  cabo/            ferramentas PowerShell que falam com o rádio
  ghidra-scripts/  scripts usados na análise
  gera_wiki.py     gera a aba Wiki a partir de docs/wiki
logo/           imagem de abertura (BMP) e conversor
tests/          testes do firmware no PC e do driver do CHIRP
tempralink/     o código do Tempra Link (Delphi), o gerador do menu e os testes
docs/           wiki/ (a documentação completa, fonte da aba Wiki), engenharia reversa, histórico, mapa da tela, imagens e notas de trabalho
```
