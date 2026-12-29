# 🛠️ Development

<p align="center">
  <a href="desenvolvimento.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

## Cable tools

In [tools/cabo/](../../tools/cabo/), PowerShell, nothing to install:

| Script | Purpose |
|---|---|
| `cabo.ps1` | Library: handshake, `Le-Bloco`, `Grava-Bloco` (the others use it) |
| `mapa_memoria.ps1` | Proves the 24-bit read, tells whether data comes raw, finds the **real chip size** and lists what lives above 64 KB |
| `ler_memoria.ps1` | Dumps the 64 KB the stock protocol reaches and checks channels and calibration (read only) |
| `teste_cabo_grava.ps1` | Proves writing to the banks area and that the firmware **refuses** to write outside it; cleans up at the end |
| `logo.ps1` | Reads (and, on a firmware that unlocks the range, writes) the boot image |

Boot image conversion: `python -I firmware/scripts/logo_bmp.py para-radio input.bmp output.bin
preview.png` (24-bit 160×138 BMP → RGB565, the same the CPS11 produces, checked byte for byte).

> **Never send anything before the magic** (not `E`, not zeros): the radio matches the magic from
> the start of the buffer and any byte in front makes every following attempt fail until the radio
> is turned off. And the magic ends in `U`, which is an UPDATE-mode command — insisting with the
> radio out of sync makes it drop into UPDATE by itself.

## Building

Anyone can build the firmware on Windows with just what is in the repository: the JieLi compiler
(clang for `pi32v2`) comes with it, in [`tools/jl-toolchain-2.5.3`](../../tools/jl-toolchain-2.5.3/LEIA-ME.md),
and only two free programs are missing.

**1. Install, once:**

| Program | Where | Detail |
|---|---|---|
| **Git for Windows** | <https://git-scm.com/download/win> | the installer with its default options will do; it brings the `bash` that runs the build |
| **Python 3.8 or newer** | <https://www.python.org/downloads/> | on the installer's first screen, tick **"Add python.exe to PATH"** |

**2. Get the repository:** `git clone https://github.com/tempraturbo/BajetonBJ8300.git`, or, on GitHub,
**Code → Download ZIP** (and unzip it).

**3. Build:** double-click **`compilar.bat`**, at the repository root. Or, in Git Bash, inside the
repository folder:

```sh
sh firmware/build.sh
```

It takes about two minutes. At the end you see `RESULTADO: tudo certo`, the four stack lines with `ok`
and the finished file, **`firmware/build/BJ8300_BANK.anc`**: that is what you flash on the radio
([how to flash](../../README.en.md#-how-to-flash-the-firmware-step-by-step)). If Git or Python is missing, `compilar.bat`
says which and where to get it.

The build compiles `firmware/src/bancos.c` and `firmware/src/tela.c`, builds the `.anc` from the original
and **checks** the result: CRCs of all 12 entries, code and menu table present and identical in all 6
flash images, menu items, every hook and patch, texts, and that no byte changed outside the expected
ranges — nowhere near the protected areas. Then it measures the **stack**
(`firmware/scripts/pilha.py`): the new code runs on its caller's stack, and its deepest path must not
go past what the stock firmware already uses there. The build is reproducible: the same source gives
the same `.anc`, byte for byte, so you can compare the sha256 with the release's. Before building it
checks the sha256 of the compiler's five files; to use another copy of the compiler, point the
`JL_TOOLCHAIN` variable at it.

**Optional:**

- **Screen preview on the PC** (below): `pip install ziglang`.
- **Morse and APRS test** (the packet, the AFSK, the decoder and the Morse reader on the radio's captures, on the PC):
  `python -I tests/teste_mensagem.py`,
  with the same zig; and the whole APRS receive loop, with the modem, the flash and the keys imitated:
  `python -I tests/teste_rx.py`.
- **Tests of the keys, the keyer and the chat** (the firmware's code compiled for the PC, with the same zig):
  `teste_laterais.py`, `teste_manipulador.py`, `teste_banda.py`, `teste_conversa.py` and `teste_remoto.py`, in `tests/`.
- **CHIRP driver tests:** `python -I tests/teste_bj8300.py` needs nothing;
  `python -I tests/teste_chirp_real.py` needs CHIRP
  (`pip install https://codeload.github.com/kk7ds/chirp/tar.gz/refs/heads/master --no-deps`).
- **Studying the stock firmware:** the build leaves the whole disassembly at `firmware/build/app.dis`,
  and the scripts in `firmware/scripts` work on it: `desmonta.sh` (one stretch), `contexto.py` (who calls
  an address, with the arguments), `fluxo.py` (the paths inside a routine) and `escritas.py` (who
  reads or writes a RAM address).

**Space budget:** since v187 the new code lives mainly in the **TEMPRA file**, which the assembler puts in the app
area's file chain (section 51 of [reverse engineering](../reverse-engineering.md)). It has the fewest 4 KB sectors the
code fits in, up to 53 (212 KB), and starts at the same address in the 6 images, `0x01E95C28`. V4.8T uses 9 sectors,
with 33000 bytes, counting the menu table, which has 128 slots.

The rest stays where it was, inside `app.bin`:

- **the place of the G.729 and MP3 decoders**, with the B screens, WATCH, TRIPLE, the folder menu and APRS (38884
  bytes, of which V4.8T uses 37968);
- **the voice paths**, only with what our code calls (2944 bytes, of which V4.8T uses 2944);
- **the stock menu table**, dead since v43 (1512 bytes, of which V4.8T uses 1510);
- **the dead part of the path table** (`.sons`; 472 bytes, of which V4.8T uses 468);
- **stock item names with no pointers** (`.mortos1` to `.mortos10`), in 10 pieces (422 bytes, of which V4.8T uses 391);
- **dead stock code** (`.mortos11` to `.mortos20`), with the Morse and APRS routines moved there in v156 (1004 bytes,
  of which V4.8T uses 876);
- **the stock routines of the items that left the menu** (`.mortos21` to `.mortos30`), with no caller since v43 (782
  bytes, of which V4.8T uses 732);
- **the stock routines that drew the radio and its memory item, and the radio menu tables** (`.mortos31` to
  `.mortos38`), replaced by the new screen and the radio's CH MEMORY since v173 (1842 bytes, of which V4.8T uses 1786);
- **the stock routine of the QT scan's found tone** (`.mortos39`), replaced by the new screen in V4.5T (228 bytes, of
  which V4.8T uses 222).

Until v186 the code also sat at the end of the image (3260 bytes, after `eq_cfg_hw.bin`), and the spectrum's in the
voice files C0 and C1 (1066 bytes). Both moved to TEMPRA, and the voices are back to the stock ones. The menu table
lived in the place of G.729 and MP3 from v43 to v186, in a 98-slot array, all taken. Since v187 it is in TEMPRA, with
128, and V4.8T uses 127: the 20 folders and the 107 items. SYSTEM > MEMORY shows on the radio how much code room is left.
[docs/reverse-engineering.md](../reverse-engineering.md) explains how to measure it, where space was already saved and
why these places are safe.

**Screen B preview on the PC:** `python -I previa/previa.py <folder>`, from inside `firmware/`,
writes every screen scenario as PNG. It needs zig (`pip install ziglang`), which serves as the C
compiler.

## The GitHub Wiki tab

The [Wiki tab](https://github.com/tempraturbo/BajetonBJ8300/wiki) is generated from this folder, `docs/wiki`, which is
the source: changes go in here, in the same commit as what they describe, and reach the wiki through
[`tools/gera_wiki.py`](../../tools/gera_wiki.py):

```
git clone https://github.com/tempraturbo/BajetonBJ8300.wiki.git ../BajetonBJ8300.wiki
python -I tools/gera_wiki.py ../BajetonBJ8300.wiki
cd ../BajetonBJ8300.wiki && git add -A && git commit -m "Wiki from commit <commit>" && git push
```

The script drops the title at the top (the wiki already shows the page name), turns links between pages into wiki
page names, images into `raw.githubusercontent.com` addresses and the rest of the repository into `github.com`
addresses, and writes the sidebar and the footer. A new page in `docs/wiki` goes into its `PAGINAS` table, or it
stops.

## Repository layout

```
compilar.bat    double-click build (Git for Windows and Python 3)
TempraLink-BJ8300.exe  Tempra Link: programs the radio through the cable (or, experimentally, Bluetooth)
firmware/
  src/          bancos.c (banks, menus, spectrum, cable), tela.c (main screen B) and bancos.ld
  fonte/        screen B's 5x7 font and icons, as text
  previa/       screen B preview on the PC
  scripts/      build (.anc), checks, stack, disassembler, analysis
  original/     the stock ones: BJ8300_V0.12.anc, BJ7800_CN_EN_V0.17_20251126.anc and HF123D_V0.09_260126.anc (the KSUN HF123D's)
  releases/     .anc files ready to flash
  build.sh      compiles, builds and checks
chirp/          CHIRP driver (bj8300_v4.8TEMPRA.py)
tools/
  jl-toolchain-2.5.3/  the JieLi compiler (the 5 executables the build uses)
  anc-bootloader/  BinTe ANC Bootloader flasher (BinTalk V1.1)
  ch340-driver/    USB cable driver
  cabo/            PowerShell tools that talk to the radio
  ghidra-scripts/  scripts used during analysis
  gera_wiki.py     generates the Wiki tab from docs/wiki
logo/           boot image (BMP) and converter
tests/          tests of the firmware on the PC and of the CHIRP driver
tempralink/     Tempra Link's source (Delphi), the menu generator and the tests
docs/           wiki/ (the full documentation, source of the Wiki tab), reverse engineering, changelog, screen map, images and working notes
```
