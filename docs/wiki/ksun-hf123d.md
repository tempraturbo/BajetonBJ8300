# 📟 No KSUN HF123D

<p align="center">
  <a href="ksun-hf123d.en.md"><img src="../imagens/botao-english.svg" alt="English version" height="56"></a>
</p>

[📖 Wiki](README.md) · [🏠 Página inicial](../../README.md)

O **KSUN HF123D** é um BJ-8300 com outro nome e duas teclas a mais na frente. O firmware TEMPRA serve nos dois, **com o
mesmo arquivo**: no KSUN HF123D, depois de gravar, só falta dizer ao rádio de quem é o teclado, no **SYSTEM > KEYPAD**.

**Em resumo:** grave a V4.8T → **SYSTEM > KEYPAD > HF123D** → OK.

- [🔍 O que é igual e o que muda](#-o-que-é-igual-e-o-que-muda)
- [📥 Gravar o TEMPRA no KSUN HF123D](#-gravar-o-tempra-no-ksun-hf123d)
- [🔘 As teclas](#-as-teclas)
- [🔙 Voltar ao de fábrica (V0.09)](#-voltar-ao-de-fábrica-v009)
- [🆘 Se algo não bater](#-se-algo-não-bater)
- [🧪 O que já foi testado](#-o-que-já-foi-testado)

## 🔍 O que é igual e o que muda

| | BJ-8300 | KSUN HF123D |
|---|---|---|
| O circuito e o chip | os mesmos | os mesmos |
| O cabo, o driver e o modo UPDATE (PTT2 + atalho) | os mesmos | os mesmos |
| O arquivo do TEMPRA | `BJ8300_BANK_v4.8T.anc` | o mesmo |
| O Tempra Link e o módulo do CHIRP | os mesmos | os mesmos |
| **As teclas da frente** | OK (MENU) e EXIT | OK (MENU), EXIT, **VFO/MR** e **A/B** |
| O **SYSTEM > KEYPAD** | **BJ-8300**, que já vem escolhido | **HF123D** |
| O firmware de fábrica | V0.12 | V0.09 |

**A única diferença é o teclado da frente.** A VFO/MR e a A/B ficam logo acima do OK e do EXIT. No BJ-8300, o que elas
fazem está nas teclas que ele tem: o EXIT troca a vigia, e o OK segurado troca entre VFO e canal.

## 📥 Gravar o TEMPRA no KSUN HF123D

1. **Guarde o que está no rádio.** Os canais e os ajustes ficam num chip à parte, que a gravação do firmware não toca, mas
   salve antes uma cópia deles pelo programa que você já usa com o KSUN HF123D.
2. **Baixe e abra** o `TempraLink-BJ8300_v1.8.exe`, do [release V4.8T](https://github.com/tempraturbo/BajetonBJ8300/releases/latest), e ligue o cabo no PC e no rádio
   ([o driver do cabo](gravar.md#-o-cabo-e-o-driver)).
3. Na página **Firmware**, clique em **Baixar e gravar a V4.8T**.
4. Quando ele pedir, **desligue o rádio e ligue-o segurando PTT2 + o botão de atalho**, até aparecer `UPDATE`, e confirme.
5. **Espere terminar**, uns 3 minutos, sem desligar o rádio nem tirar o cabo. Depois, desligue e ligue o rádio.
6. **Escolha o teclado:** aperte OK para abrir o menu, vá a **SYSTEM > KEYPAD** (ou digite `16` e depois `5`), escolha
   **HF123D** e aperte OK. O rádio pergunta se é isso mesmo: OK de novo.

| | |
|:---:|:---:|
| <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="360"> | <img src="../imagens/tela-keypad-aviso.png" alt="A pergunta antes de trocar o teclado" width="360"> |
| **SYSTEM > KEYPAD:** escolha HF123D | **A pergunta:** OK troca, EXIT cancela |

O KEYPAD também se troca no Tempra Link (página Ajustes, pasta SYSTEM) e no CHIRP (Settings, **Keypad**). Prefere o
gravador de fábrica? O [BinTalk](gravar.md#-opção-2-pelo-bintalk-o-gravador-de-fábrica) grava o mesmo arquivo.

## 🔘 As teclas

Na tela principal, com o KEYPAD em HF123D. Em negrito, o que é diferente do BJ-8300:

| Tecla | TEMPRA no BJ-8300 | KSUN HF123D de fábrica (V0.09) | TEMPRA no KSUN HF123D |
|---|---|---|---|
| **A/B** | não tem | troca a vigia | **troca a vigia: A → B → C** |
| **A/B** segurada | não tem | nada | **abre o [QUICK ACCESS](radio.md#9-7-quick-access)** |
| **VFO/MR** | não tem | troca entre VFO e canal | **troca entre VFO e canal** |
| **VFO/MR** segurada | não tem | abre o espectro | **abre o [espectro](radio.md#18-5-spectrum)** |
| **OK** | abre o menu | abre o menu | abre o menu |
| **OK** segurado | troca entre VFO e canal | nada | **nada** |
| **EXIT** | volta e troca a vigia | só volta | **só volta** |
| **EXIT** segurado | scan QT | scan QT | scan QT |
| **1** segurado | espectro | busca (SCAN) | **busca (SCAN)** |
| **0** segurado | QUICK ACCESS | rádio FM | **rádio FM** |
| **\*** segurado | busca (SCAN) | nada | **nada** |
| **2 a 9** segurados | um item do menu | um item do menu | um item do menu |
| **#**, tocada ou segurada | DTMF; trava o teclado | DTMF; trava o teclado | DTMF; trava o teclado |
| **▲ ▼** | VFO ou canal | VFO ou canal | VFO ou canal |
| **PF2 e PF3** (laterais) | a função do menu KEYS | a função do menu | a função do menu [KEYS](radio.md#9-keys) |

- **É o teclado do KSUN HF123D de fábrica,** com uma exceção: a A/B segurada, que lá não faz nada, abre o QUICK ACCESS, porque o
  `0` segurado é o rádio FM nele.
- **No menu, tudo igual** ao do BJ-8300: o OK confirma, e o EXIT volta.
- **No [controle remoto](tempra-link.md#9-controle-remoto)** do Tempra Link, as duas teclas aparecem quando o rádio está em
  HF123D. No teclado do PC, o **F4** é a VFO/MR e o **F5**, a A/B.

Todo o resto do firmware funciona como no manual das [funções do rádio](radio.md).

## 🔙 Voltar ao de fábrica (V0.09)

O firmware de fábrica do KSUN HF123D está guardado no projeto, em
[firmware/original/HF123D_V0.09_260126.anc](../../firmware/original/). O jeito mais fácil é pelo Tempra Link:

1. Na página **Firmware**, clique em **Voltar ao de fábrica...** e escolha **KSUN HF123D (V0.09)**.
2. Ele baixa o arquivo, confere e pergunta antes de gravar. Ponha o rádio no `UPDATE`, como na ida, e confirme.
3. No fim, desligue e ligue o rádio.

<p align="center"><img src="../imagens/tempralink-voltar.png" alt="Voltar ao de fábrica: os três rádios" width="800"></p>

> [!WARNING]
> **Cada rádio com o seu:** o V0.09 é do KSUN HF123D, o V0.12, do BJ-8300, e o V0.17, do BJ-7800. O TEMPRA serve nos três, mas os de
> fábrica não: escolha o do rádio que está no cabo.

Com o de fábrica, o Tempra Link deixa de ler e gravar o rádio, até o TEMPRA ser gravado de novo. O BinTalk também grava
esse `.anc`.

## 🆘 Se algo não bater

- **A VFO/MR e a A/B não fazem nada:** o KEYPAD ainda está em BJ-8300. Escolha HF123D.
- **Um BJ-8300 com as teclas estranhas** (o EXIT não troca mais a vigia): o KEYPAD está em HF123D ou em BJ-7800. Volte-o a BJ-8300.
- **O rádio não respondeu na gravação,** ou outro erro: [Se der errado](gravar.md#-se-der-errado).

## 🧪 O que já foi testado

O TEMPRA foi gravado num HF123D e funcionou, com as teclas do BJ-8300: foi daí que nasceu o KEYPAD. A opção HF123D foi
feita a partir do firmware de fábrica do KSUN HF123D e testada no PC, mas **ainda não num HF123D**, e a volta ao V0.09 pelo
Tempra Link também não. Testou no seu? Conte numa [issue](https://github.com/tempraturbo/BajetonBJ8300/issues).

Como o teclado e o firmware dele foram lidos: [engenharia reversa](../engenharia-reversa.md), seções 69 e 71.
