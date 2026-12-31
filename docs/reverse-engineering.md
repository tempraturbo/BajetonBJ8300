# What was found inside the BJ-8300

> 🇧🇷 Português: [engenharia-reversa.md](engenharia-reversa.md)

Everything below came out of the stock **V0.12** firmware and from measurements on the radio
itself. Every address was checked in the disassembly (`firmware/scripts/desmonta.sh`) or proven
over the cable. Where a conclusion came from an experiment, it says so.

## 1. The hardware

| | |
|---|---|
| CPU | JieLi **AC695X**, **pi32v2** core (JieLi toolchain 2.5.3, clang) |
| Display | 160×128, RGB565, video memory at **0x10190** (10240 B per 160×32 band) |
| Channels | 960, 32-byte records |
| CHIRP family | Radtel **RT-920** / Bajeton **BJ7800** (same protocol and layout) |
| Radio | Beken **BK4819**, from 18 MHz up ([section 22](#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59)) |
| HF receiver | a Silicon Labs **Si473x**: the firmware carries the Si4735 SSB patch (15,832 B at `0x01E64D40`, 1979 8-byte commands starting with `0x15` or `0x16`, in the format the chip takes) and the LW, MW and SW bands of RX MODULATION |

The BK4819 manuals (datasheet, register lists, technical reference and application notes) and the
Si47xx programming guide are in [`docs/referencias/`](referencias/README.en.md).

There are **two separate memories**, and mixing them up is expensive:

- **Firmware flash (1 MB)** — where the `.anc` is written. This is what limits code size. The size was
  measured on the radio by the Dec 1 diagnostic, from the JEDEC ID the firmware itself reads at boot
  ([section 50](#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic)).
- **Data flash (1 MB)** — channels, settings, boot logo, fonts and the banks. The firmware reaches
  it through `LE_FLASH`/`GRAVA_FLASH`; the PC reaches it over the cable.

The processor's RAM (JieLi's BR23 family) is 208 KB, according to [kagaimiq](https://kagaimiq.github.io/jielie/chips/br23/):
176 KB of RAM0, 16 KB of RAM1 and 16 KB of instruction cache. At boot the firmware copies 53 KB of code and initial
values to its start, sets the stack at `0xDCD0` and clears the variables from `0xDD20` to `0x1EE74`; what it uses goes up
to `0x1F2E8`, about 125 KB.

## 2. The `.anc` file

JieLi UFW format with KDH scrambling. Twelve entries:

```
flash.bin  630784 B   flash2.bin 626688 B   flash3.bin 630784 B
flash4.bin 626688 B   flash5.bin 630784 B   flash6.bin 626688 B
ota.bin    285590 B   isd_config.ini 4514 B  blimit.bin 144 B  tail.bin 64 B
info.log, script.ver
```

The six flash images are variants for different chips; **all** of them must be patched, with CRCs
recomputed (`firmware/scripts/jlfw.py`).

- `app.bin` is 491,740 bytes and runs at **0x01E00100**. Its last 0xD4A8 bytes are copied to RAM at
  startup (they run at 0x0200xxxx).
- Everything **after the app directory** is read through the **SFC**, which decrypts by address in
  32-byte blocks. Writing plain code there makes the CPU execute garbage — the project's first
  serious mistake.
- **Free area common to all 6 images: `0x1E96121..0x1E96DFF` = 3295 bytes.** That is the only room
  for new code. Measure it with `firmware/scripts/espaco_livre.py`. Since v19 it is all for code
  (since v21, 3292 bytes from the first multiple-of-4 address, `0x01E96124` — see "traps", 7); up to v18 the menu table copy took 1512 of them and
  code could only go up to 1782.
- **Call the firmware through absolute symbols, not pointers.** `((void (*)(void))0x01E3ADBC)()`
  compiles to "load the address into a register (6 bytes) and call through it (2)"; declared with
  `FIRMWARE(ENVIA, 0x01E3ADBC)` (a `.set` in `bancos.c`), it comes out as a 4-byte relative `call`,
  resolved by the linker to the exact address. That is what made room for the clear hook (v17), and
  check `4g` in `conferir.py` recomputes the target of every generated `call`/`goto`.
- **The new menu table sits where the original was (v19).** The original (`0x01E62F98`, 53 items)
  is followed by the all-zero item that ends it: 53 + 1 = 54 slots, exactly the 54 items of the new
  table. Proven before changing it that nothing else reads the original: the only access is the
  pointer computation at `0x01E4CBB2` (the only load of 13368 in the firmware); no data pointer and
  no 32-bit constant falls inside it; the other two callers of the count (`FUN_01E4A81A`, at
  `0x01E4B3FE` and `0x01E4C3C4`) point the menu structure at **other** tables before counting; and
  the three constants valued in the offset range (13720, 13912, 14357) are arithmetic and radio-chip
  registers. The pointer stays as it was (`conferir.py` checks it), and v19 came out with code and
  table byte-for-byte equal to v18's, only the table in another place.

## 3. Data flash map (1 MB)

Mapped over the cable on 2026-10-24 with `tools/cabo/mapa_memoria.ps1`, which finds the real size
by looking for where content starts mirroring address 0:

| Range | Contents |
|---|---|
| `0x00000–0x09FFF` | 960 channels, 32 B each (up to `0x077FF`); at `0x8000` the log of the A and B VFOs, and at `0x9000` the settings log ([section 26](#26-settings-that-got-lost-noise-gate-and-saving-on-ok-v100-and-v101)) |
| `0x0A000–0x0FFFF` | settings; at `0xC010`, `0xC110` and `0xC210` the names of the FM, AM and SSB radio memories ([section 44](#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)); `0x0F000–0x0F24F` is factory calibration (TX power at `0xF000–0xF0BF`, [section 20](#20-tx-power); microphone gain at `0xF210`, [section 19](#19-microphone-gain-and-mic-gain-v49); squelch, sub-tone and crystal, [section 22](#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59)) |
| `0x10000–0x1AFFF` | **boot image**: 160×138 RGB565 little-endian, 44160 B |
| `0x20000–0x99FFF` | fonts and Chinese text (~480 KB) |
| `0xC0000–0xC0FFF` | 64 records of 60 B used by the firmware |
| **`0xC1000–0xD1FFF`** | **the banks** (header + 16 sectors of 4 KB) |
| **`0xD2000–0xD2FFF`** | **the WATCH record** (v43; the cable writes it since v46; [section 18](#18-dual-watch-and-triple-v42-to-v51)) |
| **`0xD3000–0xD3FFF`** | **C's VFOs** (v49: C's and the saved B's; [section 18](#18-dual-watch-and-triple-v42-to-v51)) |
| **`0xD4000–0xD4FFF`** | **the Morse message**, speed and tone (v65; [section 24](#24-morse-and-aprs-v65)) |
| **`0xD5000–0xD5FFF`** | **APRS**: callsign, SSID, addressee, message and path (v65) |
| **`0xD6000–0xD7FFF`** | **the APRS RX history**: up to 62 packets, as a ring, one header per sector (v70; `0xD7000` since v74; the ring since v75) |
| **`0xD8000–0xD9FFF`** | **the Morse history**: the same ring ([section 36](#36-the-morse-messages-screen-v144-to-v148)) |
| **`0xDA000–0xDAFFF`** | **ROGER CUSTOM**: the notes the Tempra Link writes (v164; [section 39](#39-the-screen-portrait-the-dark-screen-roger-custom-and-the-menus-dead-routines-v162-to-v165)) |
| **`0xDB000–0xDBFFF`** | **the copy of the radio names sector** while changing a name (v174; [section 44](#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)) |
| **`0xDC000–0xDCFFF`** | **the new settings** (v190): the SQL folder and the scan times, the `XTR1` record ([section 54](#54-the-meters-the-sql-folder-and-the-scan-times-v190)) |
| `0xFA000` | 4 KB used by the firmware |
| **`0xDD000–0xDEFFF`** | **ROGER CUSTOM 2 and 3**: the notes, one sector each (v192; [section 56](#56-roger-with-three-melodies-and-three-sounds-and-the-scan-stop-beep-v192)) |
| **`0xDF000–0xF0FFF`** | **ROGER SOUND 1 to 3**: the sounds, 6 sectors each (`0xDF000`, `0xE5000`, `0xEB000`; v192) |
| **`0xF1000–0xF1FFF`** | **BAND's memory**: the VFO of each of the seven bands, for A, B and C (v210; [section 72](#72-the-morse-keyer-the-bj-7800-and-the-conversation-over-bluetooth-v210)) |
| free | `0x1B000–0x1FFFF`, `0x9A000–0xBFFFF`, `0xF2000–0xF9FFF`, `0xFB000–0xFFFFF` ≈ **224 KB** |

The firmware does **not** live on this chip: no sample matches the `.anc` images, raw or decrypted.
So there is plenty of room for **data**, while **code** space remains the 3295 bytes in the image.

## 4. Cable protocol

57600 8N1. Same as CHIRP's `radtel_rt900.py` driver:

| Step | Bytes |
|---|---|
| Enter | `PROGRAMBT11U` → ACK `0x06` |
| Identify | `F` → 8 B (`01 36 01 80 04 00 05 20`) + 8 B (`02 00 02 60 01 03 30 04`) |
| Crypto setup | `SEND \x01\x01` + 18 zeros → ACK |
| Read | `R` + **16-bit BE** address + size → 4-byte echo + data |
| Write | `W` + address + size + **64 B** → ACK |
| Exit | `E` → ACK `0x06` |

Below `0xF000` data travels **encrypted** (XOR with the key `CO 7`, skipping 0x00, 0xFF, a space in
the key, and bytes equal to the key or its complement). The new command delivers it **plain**.

**How the handler works** (base `r13 = 0x14680`, loaded at `0x01E4B422`):

- packet at **`0x16671`** (letter, address high, address low, size), data and response from
  **`0x16675`**; received length in **`h[0x1666C]`**;
- `'R'` fires with **4 bytes** in the buffer (`0x01E4BB52`), `'W'` with **68** (`0x01E4C0E8`);
- both call **the same routine `0x01E43970`** — 0 to read, 1 to write;
- after answering, the counter is cleared (`0x01E4BB7C`, and `0x01E416C4` on the `'W'` path).

Three traps that cost time:

- **There is no 5-byte packet.** The fifth byte arrives after dispatch, stays pending and swallows
  the next command — including the magic. Only a power cycle clears it.
- **Nothing may be sent before the magic.** Matching starts at the beginning of the buffer, and the
  magic ends in `U`, which is an UPDATE-mode command: retrying against an out-of-sync radio makes
  it jump into UPDATE by itself.
- **One session per operation.** `E` answers with an ACK (`0x01E4C0D0` → `0x01E416C4`) and only
  puts the session in state 3; it closes on a loop turn with no byte arriving (`0x01E4BA96`). A
  `PROGRAM…` sent right after `E` lands in state 3 and is dropped — and CHIRP, which does not
  read the `E` ACK, takes that leftover byte as its answer. That was the driver's "Radio returned
  unknown identification string" up to v22, which opened a second session for the banks.

### Extended command (this firmware)

It fits in the same 4 bytes: **bit 7 of the size byte set** means a 24-bit address, with the other
7 bits carrying the third address byte; the block is always 64 B. Bit 7 clear is byte-for-byte
stock behaviour — CHIRP sees no difference. Reach: 8 MB.

Extended writes are only accepted in `0xC1000..0xDAFFF` (up to v45, `0xD1FFF`; v46 added the
WATCH record, v49 C's VFOs, v110 Morse and APRS and v164 the histories and ROGER CUSTOM), erasing the sector when the block starts it. Any other address is ignored without
writing anything (proven with `tools/cabo/teste_cabo_grava.ps1`), and the ACK goes out anyway.

**The `0x9000` settings block comes from RAM.** The cable handler treats `0x9000` apart
(`0x01E439B4`): it builds the 64 bytes from RAM (`0x01E43A94`: bytes 0..31 from `0x14B6C`, 32..63
from `0x14BCC`) and, on a write, puts them back there (`0x01E43A32`). In the chip, the settings are
a log of 96-byte records (`0x9010 + n × 0x60`, written by `0x01E3AB36`). NOISE REDUCTION
(`b[0x14BDE]`, get `0x01E3D0E0`) lands at `0x9032`; the base driver read it at `0x9031`. The other 30
menu items in the block match. `0x8000` is similar: the cable reloads A's and B's VFOs from the
log (`0x01E3A5E8`) and sends `0x14E42`.

**The second half of `0x9000` copied 39 B (up to v110).** Both copies use the size of saving and startup: the
read puts 39 B from `0x14BCC` into the buffer (`0x14E02` + 32), and the write puts 39 B of the buffer back at
`0x14BCC` (the `memcpy` at `0x01E43A4A`, with `r2 = 39` at `0x01E43A48`). The cable only sends 64 B, so the
write's 7 extra bytes come from past the buffer, `0x14E42`: VFO A, which the `W` of `0x8000`, written by CHIRP
right before, leaves there. So every upload put VFO A's first 7 bytes (the frequency in BCD) into
`0x9040..0x9046`, and the radio saved them. Since v111 `r2` is 32 (`AJUSTES_REMENDOS`, `montar.py`): only what
arrives goes into the settings. The read still copies 39 B into the buffer, which only dirties the VFO A copy
that the `R` of `0x8000` reloads before sending.

**Memory read (v31 to v110, diagnostic).** In the extended `R`, an address with bit 22 set (`0x400000` and
up, which the 1 MB chip does not have) returned 64 B of the processor's memory at
`0x01E00000 + (address − 0x400000)`: what the firmware sees of the internal flash (and of the RAM
at `0x02000000`). The copy is the chip ROM's `memcpy` (`0x021127A8`, 191 callers in the app,
destination in r0, source in r1, size in r2). Read only. It is what showed the voice case
([section 15](#15-voices-removed)). It was removed in v111, to free space.

## 5. Firmware routines used

| Address | What it is |
|---|---|
| `0x01E19DCC` | `sprintf` (at most two values, like the stock menu entries use) |
| `0x01E390AC` | `LE_FLASH(24-bit address, dest, size)` — data flash |
| `0x01E3A126` | `APAGA_SETOR(address)` — erase 4 KB |
| `0x01E3A25A` | `GRAVA_FLASH(address, src, size)` — splits into 256-byte pages |
| `0x01E38C3A` | `VALIDA_FREQ(freq)` — 1 if it falls in an allowed band |
| `0x01E3A700` | `REVALIDA()` — jump to the next valid channel |
| `0x01E3AD34` | **`janela(x0, x1, y0, y1, clear, colour)`** — sets the drawing window and, with `clear != 0`, fills it with `colour` (RGB565) |
| `0x01E43970` | cable data: 0 reads, 1 writes |
| `0x01E489E0` | menu engine |
| `0x01E458E4` | advance channel (used by scan) |
| `0x01E3951C` | end of config/channel loading (where the filter hooks in) |
| `0x01E4AE44` | spectrum: next sweep point (or restart the window) |
| `0x01E39E22` | radio chip audio output (registers `0x47`/`0x48`): 1 opens, 0 closes |
| `0x01E39E2C` | amplifier request, per source (six flags at `0x129D2`): odd requests, even releases; the spectrum uses 5 and 6 |
| `0x01E39CFC` | the other audio pin (flag at `0x129D1`): 1 on, 0 off |
| `0x01E38B4C` | key beep: queues tone `134 + r0` (the code each key passes only picks the tone) |
| `0x01E44604` | end of transmission: plays the roger and switches back to receive |
| `0x01E43B4E` | frequencies of the two tone generators (registers `0x71`/`0x72`, Hz × 10.32444) |
| `0x01E43AFE` | turns the chip's tone mode on (1) / off (0) |
| `0x01E408E2` | applies the scramble: bit 1 of register `0x31` and the inversion frequency in `0x71` (section 13) |
| `0x01E36286` | busy wait in **2 ms units**: the timer interrupts every 48000 cycles of 24 MHz = 2 ms (`0x01E3E44C`) and adds 2 to the counter `[0x14810]` (`0x01E51356`), which advances 1 per ms; the wait runs until it advances `2n` |

### Memory used

| Address | What it is |
|---|---|
| `0x00010190` | **video memory** (not a sector buffer — see "traps") |
| `0x000129B0` | text buffer that goes to the screen |
| `0x00014BFC` | value of the menu entry being edited |
| `0x00014B6C` | mirror of settings block `0x9000`; **`0x14B84` = `tx_ab`** (active VFO) |
| `0x00015D8B` | "channel exists" bitmap (120 B) |
| `0x00015D12` | "channel is in scan" bitmap (120 B) |
| `0x00015D10`, `0x00015E06`, `0x00015E08` | per-zone masks |
| `0x00015E3C` | current channel |
| `0x00015367`, `0x0001536F` | redraw flags |
| `0x00016671` / `0x0001666C` | cable packet / received length |
| `0x00014B83` | roger: 0 OFF, 1 BEEP, 2 TONE1200; 3 = BEEP 2 (v22) |
| `0x00014BDF` | MIC GAIN: 0 HIGH, 1 MID, 2 LOW (v49; `0x9033` of the settings, section 19) |
| `0x0000706C` | microphone gain put into register `0x7D` on every TX (copy of `0xF210`; since v49, of MIC GAIN) |
| `0x00014BE1` / `0x00014BE2` | COMPRESSOR (0 OFF, 1 to 3 = 1.33:1, 2:1 and 4:1) and MIC AGC (0 ON, 1 OFF): `0x9035` and `0x9036` of the settings (v59, section 22) |
| `0x00014BDD` / `0x00014BE0` | NOISE GATE (`0xE8` + 0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; v80) and EXPANDER (`0xC0` + 0 OFF to 3 HIGH); without the mark, DEFAULT and OFF: `0x9031` and `0x9034` of the settings (v79, section 25) |
| `0x00014BE3` | CRYSTAL FINE, signed 16 bits, in 10 Hz at 435.5 MHz: `0x9037` of the settings (v59, section 22) |
| `0x00007076`..`0x00007079` | the calibration's crystal correction (copy of `0xF21A`; since v59, with CRYSTAL FINE added; section 22) |
| `0x00014B7F` | TX-A/B (`0x9013` of the settings): 0 OFF, 1 A, 2 B; since v50, 3 = C (section 18) |
| `0x00015384` | PTT side-swap flag: 1 = swapped (swaps back at the end of TX); since v51, bit 7 = TX on the third, bit 6 = it is already on side B, bit 5 = the swap to B was TX-A/B/C's, bits 0..3 = B's power |
| `0x00015E2C` / `0x000129A4` | scramble of the current channel or VFO / the tuned one: 0 OFF, 1 3400 Hz, 2 2900 Hz, 3–8 = 2700, 2800, 3000…3300 Hz (v25) |
| `0x01E68B18` | stock inversion frequencies (u16, Hz × 10.32444): 35103 = 3400 Hz and 36135 = 3500 Hz; since v25 nothing reads it (section 13) |
| `0x0001533D` | screen mode (20 = spectrum) |
| `0x00014654` | spectrum sweep state: 0 tune, 1 measure, 2 stopped on a find |
| `0x00014648` / `0x0001464C` | measured level / threshold that stops the sweep, both in graph height (0..64) |
| `0x000148DC`..`0x000148EC` | spectrum: tuned frequency, the peak's, centre, end and start of the window (u32) |
| `0x0001551B` | spectrum graph heights, 160 columns of 0..64 (83584 + 3739) |
| `0x00006EC0` | spectrum settings: `+4` points (160 >> n), `+8` step index, `+0x14` modulation (0 FM, 1 AM, 2 USB; key 23 toggles FM and AM), `+0x15` threshold, `+0x19`/`+0x1D` its minimum and maximum |

## 6. Menu engine

The main menu table is at **`0x01E62F98`**, **53 entries of 28 bytes**:

```
flags(1) | max(u16) | get(4) | set(4) | name_en(4) | name_cn(4) | show|options(4) | options_cn(4) | id(1)
```

- `flags` 0x80 = numeric entry with its own display function; 0x07 = opens the text editor.
- The `id` byte is **not** the number shown on screen (values repeat and several are 0).
- The table pointer is built at `0x01E4CBB2` and the count comes from `FUN_01E4A81A`, pinned at
  `0x01E4CBE8`. Up to v42 the new table was written over the original (which has 54 slots,
  counting the zero item). Since v43 it lives in the free range, in the 64-slot `menu_tabela`
  array of `tela.c`, because WATCH, CH-C and MDF-C no longer fitted. The pointer computation at
  `0x01E4CBB2` ("r0 = 13368; r5 = r6 + r0") becomes "r5 = menu_tabela" (`c5 ff` + 32 bits), in the
  same 6 bytes. The leftover r0 is not read (the next call, `0x01E3AC52`, writes it before reading
  it), and r6 is overwritten at `0x01E4CBC0`. The rest of the firmware finds the table through the
  pointer this code stores at `[0x14BF4]` (`0x01E4CBC4`), and the original stays intact. The count
  is a constant: 55 since v43. Since v53 the array has 80 slots and holds the groups before the
  items, the code became "call menu_abre; r5 = r0" and the count is the groups', 13
  ([section 21](#21-the-menu-in-folders-v53-to-v57)).
- A new item goes in place of the zone ones (WATCH, CH-C and the BANK ones) or right after a stock
  one (MDF-C, after MDF-B: `ITENS_DEPOIS` in `montar.py`), and copies the rest of the item it is
  modelled on.
- **The engine has no submenus.** The low nibble of `flags` picks one of 7 screen types (0 =
  list/value, 2 = CTCSS, 3 = frequency, 4 = MEMCH/DELCH, 7 = text editor, 8 = VERSION, 10 = DCS)
  and none of them opens a list inside another. Two levels (BANK → bank → rename/channels) would be
  possible by swapping the current table from inside our own handler, the way `FUN_01E4B3A0(id)`
  does for the quick menus. That is what v53 did for the groups
  ([section 21](#21-the-menu-in-folders-v53-to-v57)).

## 7. How the bank filter works

The radio decides which channels exist by reading two RAM bitmaps built at startup while scanning
channel memory. **`FUN_01E39FCE` is their only reader.** The filter rewrites those bitmaps with the
intersection of "what exists" and the union of the enabled banks — so navigation, scan and
revalidation start respecting banks **without changing a single firmware function**.

To undo it, the bitmaps are rebuilt from scratch with the same criteria the startup uses (4 bytes
per channel, BCD, `VALIDA_FREQ`) instead of keeping a copy: that way no state of ours lives in RAM,
and a channel stored or deleted through MEMCH/DELCH counts immediately.

After the filter changes through the menu (BANK and the BANKS CHANNEL; BANK CH up to v52), **both sides** move to a valid
channel (v38), as the stock DELCH does after deleting a channel (`0x01E3C5D6..0x01E3C6C4`): in full
channel mode, each side's channel (`h[0x15E0C]`, `h[0x15E10]`) that left the bitmap jumps to the
next valid one (`0x01E3C4C0`), and `0x01E3A812` reloads both sides, revalidating each. Up to v37
only `REVALIDA()` ran, and it looks only at the highlighted side. At power-on it is still only
that, because boot already reloaded both sides (`0x01E56A9E`) before the hook, and a second reload
would request a redraw over the logo. In zone mode, which the CHIRP driver turns off on every
upload, it also stays `REVALIDA()` only.

### Stored format

```
0xC1000  header: "BNK3" | enabled(u16) | selected(u8) | reserved | checksum(u16)
0xC2000 + n*0x1000  bank n: "BCO1" | name(12) | bitmap(120 B = 960 bits) | checksum(u16)
```

`soma_de`: starts at `0x1234` and does `sum = (sum << 1) + byte`. **Careful:** any record ending in
16 zero bytes always checksums to 0 — so for bank records it is really the marker that protects.

## 8. A useful instruction encoding

`rX = imm8` in **2 bytes** (found by comparing known cases, verified against `llvm-objdump`):

```
byte1 & 0xE0 == 0x20   and   byte0 & 0xC0 == 0x40
imm = (byte1 & 0x1F) | ((byte0 >> 3) & 7) << 5        reg = byte0 & 7
```

This is what allows swapping a fill colour **without growing the code** — and why highlight colours
are limited to 0..255, which in RGB565 means only dark greens and blues (red lives in the high
bits).

## 9. Traps that cost dearly

1. **`0x10190` is video memory**, not a sector buffer. The firmware only borrows it when rewriting
   a channel, accepting a dirty screen. Keeping the bank table there made the UI paint over it.
2. **The boot logo lives at `0x10000`** — exactly where the first bank version wrote. Erasing two
   sectors ate the top lines of the image: that was the "white band" on the logo. Hence the
   `setor_livre` guard, which only writes into an erased sector or one already ours.
3. **Mirroring**: on a 64/128/256 KB chip, `0xC1000` would land on `0x1000`, on top of channels.
   The dump proved it does not happen on this radio (1 MB, no `BNK3` marker in the low 64 KB).
4. **Measuring code size**: add `.text` + `.rodata` + `.rodata.str1.1` from the `.o`; do **not**
   include `.rela.text`.
5. **Swapping a constant mid-code requires looking at the register.** A diagnostic that changed 23
   "colour loads" at once put the radio in a boot loop: in one of them the same register zeroed a
   15-byte buffer before becoming the colour, and in two others it becomes the `x0` of the call
   that follows. Rule: only patch when the load sits right next to its use and the register serves
   nothing else until the call.
6. **`janela()` does not check signs**: it computes `(x1-x0) * (y1-y0) * 2` and starts writing. A
   negative height or width becomes a huge size and corrupts memory.
7. **Code must be written where the linker linked it** (v20, boot loop). The linker aligns the
   `.text` section to the largest alignment it finds inside it: v20 brought pointer tables
   (alignment 4) and `.text` came out linked for `0x01E96124`, while the build script wrote it at
   a fixed address, `0x01E96122`. All the code sat 2 bytes off, and the first hook to run (the
   startup one, right after the logo) jumped into the middle of an instruction: reset in under
   1 s, in a loop. No check caught it because all of them used the same fixed address on both
   sides. Since v21 the code starts at the first multiple of 4, `montar.py` reads the `.text`
   address from the ELF and refuses to build if it does not match, and `conferir.py` checks end
   to end (`2c` and `2d`: every firmware branch into the new code, against the bytes actually at
   the target, decrypted, in all 6 images).
8. **Growing the image breaks the radio** (v28, boot loop). The 6 images grew 8 KB into the
   unpartitioned range after them, where the disassembly proved nothing in the firmware writes
   ([section 14](#14-internal-flash-partitions-and-who-writes)). The flasher finished
   successfully, and the radio kept resetting right after the logo. Since then `2f` requires the stock
   size and the uboot and the partition table identical. The cause only came out on Dec 1, with the
   decompiled loader ([section 50](#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic)):
   it rewrites only the files that changed and the image's last sector, and the new code, no longer in the
   last sector, was never written. PRCT, the suspect, is only the write protection.
9. **The update skips a resource file whose CRC did not change** (v30). New data inside a file of
   the `tone` directory, with the old CRC in its entry, never reaches the radio: it keeps the old
   content. `repack` redoes the directory's CRCs (`refaz_crcs_tone`, v32).
10. **Three UFW entries are encrypted by their position in the file** (`isd_config.ini`,
    `script.ver`, `blimit.bin`: the CRC only matches when decrypted with their offset). Changing
    the size of an earlier entry moves them, and they have to be encrypted again.
11. **The loader also skips a whole image whose inner CRCs do not change** (v46). v46 only changed
    the code at the end of the image, outside every CRC, and the radio on v45 stopped at 5% and
    came back on it, like v34 flashed over v34. Since v47 `carimbo_fim` (the CRC16 of the end code)
    lives inside `app.bin`, and `conferir.py` checks it (`2i`).

## 10. Why it cannot brick

The app's startup reads the keys (`0x01E56C70/C7E/C8C`) **before** loading configuration and
channels; with PTT2 + the shortcut key it draws `UPDATE` and waits for a flash. The build script
has a guard (`PROTEGIDAS`) that **refuses** any write into those routines and into the UPDATE-mode
ones, and the final verification repeats that check byte by byte.

Since v29, check `2f` also requires, in the 6 images: the stock size, the uboot and the partition
table identical, and the last 32 bytes erased (the uboot's `BOOT_START_FIRST` marker). The voice
patches (section 15) stay off the UPDATE path: its screen is drawn from the key read
(`0x01E56C9A`), which goes on to `0x01E55AF4`.

## 11. Spectrum

SPECTRUM is screen mode 20 (`b[0x1533D]`). On every turn of the main loop, after handling the key,
`0x01E4D5A0` calls the sweep state machine, `0x01E4AEAC(255)`, and draws one of the 5 chunks of the
160×64 graph (32 columns per turn, from the heights at `0x1551B`).

The main loop (`0x01E4DEA8`) is a 10 ms software timer, registered at `0x01E56D20`. On stock
firmware each point costs two turns (one tunes, the next measures): with the drawing, ~31 ms per
point, and the 5 s the owner timed for 160 points.

**Sweep** (state in `b[0x14654]`):

- **0, tune:** writes the point's frequency (`[0x148DC]`) to the radio chip's registers `0x38`/`0x39`,
  toggles `0x30` and moves to 1.
- **1, measure:** `0x01E4ACFC` reads the RSSI (register `0x67`, 9 bits) and returns 1 once the
  reading is ready (non-zero); the 10 frequencies in the internal-noise list (`0x6EE1`) count as 1.
  It keeps the raw reading in `h[0x1463C]` and in the list at `0x15944` (u16 × 160, by point index)
  and the matching height in `h[0x14648]`. `0x01E4AD7C` records the point: the sweep's highest and
  lowest reading (`h[0x14644]`/`h[0x14640]`), where the highest is (`[0x148E0]`) and the height in
  the point's columns (160 / points columns per point). If the level (`h[0x14648]`) reaches the
  threshold (`h[0x1464C]`), it **stops**: opens the audio (`0x01E39E22(1)`, `0x01E39E2C(5)`,
  `0x01E39CFC(1)`), shows the frequency and moves to 2. Otherwise, next point (`0x01E4AE44`) and
  back to 0.
- **2, stopped on a find:** keeps measuring the same point. When the level drops below the
  threshold it **resumes** (`0x01E4AEFC`): state 0, closes the audio (`0x01E39E22(0)`,
  `0x01E39E2C(6)`, `0x01E39CFC(0)`) and moves to the next point.

**Window** (`0x01E4AA3C(centre)`): step from the table at `0x01E5EBC0` by the index `[0x6EC8]`
(routine `0x01E4A99C`) — 625, 833, 1250, 2000, 2500 (6.25 / 8.33 / 12.5 / 20 / 25 kHz);
160 >> `[0x6EC4]` points (routine `0x01E4A9C2`: 160, 80, 40, 20); width = points × step. It writes
start `[0x148EC]`, end `[0x148E8]`, centre `[0x148E4]` and the step between points `h[0x14650]`.
The threshold (`[0x6ED5]`, between `[0x6ED9]` and `[0x6EDD]`) is turned into graph height (0..64)
by `0x01E4A9F2`.

The points and step labels are drawn by `0x01E4ABDC(points, step)`, with the pointer tables at
`0x01E601E0` ("x160 ", " x80 ", " x40 ", " x20 ", format `"%s "`) and `0x01E6044C` ("6.25k" …
"25.0k"); each step's filter comes from `0x01E60460` (2, 1, 1, 0, 0), which is followed right away
by text — none of the three can grow in place. The whole configuration (73 bytes at `0x6EC0`) is
**saved** when leaving the spectrum (`0x01E3FE38`) and **loaded** at startup (`0x01E55E8A`), checked
only by its checksum.

The dBm text (`0x01E4ADFE`) is drawn when the window starts over (the sweep's peak, with its
frequency) and when the sweep stops on a signal — not on every point.

**Keys** (the code comes from `b[sp+13]`, read at `0x01E4B946`; the spectrum handler is
`0x01E4BFBE`, with a `tbh` for codes 16..24):

| Code | What it does in the spectrum |
|---|---|
| 16 | frequency digit; with 6 digits it re-centres the window (`0x01E4AA3C`) |
| 17 (OK) | next step (index + 1 mod 5) and the matching filter (register `0x43`, `0x01E4A980`); since v20, in our order with 10 kHz |
| 18 | deletes a digit; with no digit, calls `0x01E3FEE4` |
| 19 | **up arrow**: threshold + 2, up to the maximum |
| 21 | **down arrow**: threshold − 2, down to the minimum |
| 23 | toggles FM and AM (`[0x6ED4]`, registers `0x31`/`0x42`/`0x2A`/`0x2B`) |
| 24 (#) | next number of points (`[0x6EC4]` + 1 mod 4); since v20, with 640 and 320 |
| 20, 22 | the held arrow (up and down): up to v174 nothing, just the beep; since v175, the arrow, without the beep |

19 and 21 are the arrows in the main mode too: there they lead to the menu's `AVANCA` (19) and
`RETROCEDE` (21). Every exit of the handler goes through the beep `0x01E38B4C` with 0 (keys with no
function), 1 (up arrow) or 2 (down arrow) — except 17 and 24, which go straight back to
`0x01E4D5A0` and do not beep.

**The arrow continues the sweep (v19).** On stock firmware, stopped on a find, the arrow only
changes the threshold: the way to move on was to raise the threshold past the signal. The hook
replaces the `r1 = r0 − 16` with which the handler picks the `tbh` case (`0x01E4BFBE`, 4 bytes,
reached only by case 20 of the mode `tbh`): it returns the key in r0 and the case in r1. When
stopped (state 2), the up or down arrow does exactly the firmware's resume and becomes case 20,
which does nothing but beep; the threshold stays as it was. In any other state, and for any other
key, the case is the stock one. Three things checked first:

- **Two return values from a C function:** the pi32v2 clang returns a `u64` with the low half in r0
  and the high half in r1 (`r1_r0 = r5_r4` in the disassembly). That is what lets an instruction
  that leaves two registers be replaced by a call.
- **r2 and r3 dead at the hook point.** In this ABI only r0..r3 are free for the callee (r4..r15
  are saved in prologues, `{rets, r15-r4}` included). The new call clobbers r2 and r3 where there
  used to be no call, so they must be dead there: checked path by path from `0x01E4BFC2` on,
  following the `tbh` cases and stepping into the called routines before any write to them. No
  path reads r2 or r3 before writing them; the only one that leaves the app is `0x020015C2`, the
  critical-section entry (`cli`, counter, `sti`), which does not read them.
- **The resume is the firmware's, checked at build time:** check `4i` in `conferir.py` takes the
  resume's four calls (`0x01E4AF00/06/0C` and `0x01E4AF86`) and each one's r0 from the stock bytes,
  and requires the hook to make the same calls, in the same order, and clear the same state
  variable.

If the signal is strong, neighbouring points of the same signal may also pass the threshold — the
graph shows that as a hill several points wide — and the sweep stops again right next to it. Making
the arrow skip the whole hill needs to remember "I am skipping" from one turn to the next, i.e. a
byte of RAM of our own, and this firmware has no proven-free RAM yet.

**The line that would not come back up (v172).** A user lowered the threshold line all the way down and it never came
back up, not even after turning the radio off. Two things together:

- **With the line at the bottom, the sweep stops at every point.** The threshold becomes a height between the minimum
  and the maximum (−130 and −20, at the end of `0x01E4AA3C`), and at the minimum it is 0: every level reaches it, the
  sweep goes to state 2 on the first point and only leaves it when the level drops below 0, which never happens. From
  v19 to v171, both arrows, stopped on a find, only resumed: the sweep moved one point, stopped again, and the
  threshold never changed. In the stock firmware the arrows move the threshold in any state (`0x01E4C532` and
  `0x01E4C586`: +2 up to the maximum and −2 down to the minimum, with `smin` and `smax`).
- **The settings survive everything.** The 73 bytes at `0x6EC0` go to the data chip (`0xC0000`, 64 records of 60 B)
  when leaving the spectrum (`0x01E3FE38`) and come back at power-up (`0x01E55E8A`, checked only by the sum); flashing
  firmware does not touch that chip.

The fix has two parts. The up arrow is the stock one again in every state: it raises the threshold, and the sweep
resumes by itself once the signal is below it. Only the down arrow, stopped on a find, carries on with the sweep. And
entering the spectrum puts the threshold back at the stock default, −60: the `PARA_DW` call right after the mode
becomes 20 (`0x01E4CF82`, before the window at `0x01E4CFBC`, which turns the threshold into a height) goes to
`gancho_espectro_entra`. It is a `goto`, at the end of the image, to the body in the dead SCRAMBLE code (`mortos29`, 20
of 20 bytes), because the firmware cannot call the dead stretches directly (the proof that they are dead is that
nothing stock points at them). The body writes the threshold's four bytes at `0x6ED5`, unaligned, the way the firmware
writes them, and goes on to `PARA_DW`; it only uses r0 and r1, which `PARA_DW` already clobbers. The default comes from
the initial settings, `app.bin + 0x6AC0C + 0x6EC0` (the stretch the start-up copies to RAM): points 1 (80), step 4
(25 kHz), FM, threshold −60, minimum −130 and maximum −20.

**The held arrow (v175).** Holding an arrow in the spectrum, the BJ beeped several times a second and the line stayed
put; on the UV-17L it moves. The key machine ([Holding EXIT, for real](#holding-exit-for-real-v72)) counts the turns of
the pressed key in `b[0x14680]`: at 100 (1 s) it sends the long code and marks the key, so the release does not send the
short press; at 150 it sets the count to 140, and every time it reaches 150 (from 1.5 s on, every 100 ms) it sends the
repeat, which only the arrows have (`0x01E463C2`): raw code 3, the up arrow, becomes 20, and 4, the down arrow, 22.
Their long code is 255, which does nothing. On the main screen 20 and 22 go to the arrow routines with 1 (`0x01E4B11C`
and `0x01E4B17C`), which beep once, on the first repeat (marked in `b[0x14734]`, which the release clears); in the
spectrum the `tbh` sent them to the case that only beeps (`0x01E4C49E`, beep 0). Since v175 the key hook treats them as
the arrow, as on the UV-17L: the line moves 2 on each repeat, as in the arrow cases (`0x01E4C532` and `0x01E4C586`,
redone in `linha_segurada`, in `.mortos37` (since v176, in `.mortos32`): the threshold, between the minimum and the maximum, and the line's height in
`h[0x1464C]` through the stock routine `0x01E4A9F2`), and, stopped on a find, the down arrow resumes the sweep, like a
press. It returns key 255 in case 20, which skips the beep: no repeat beeps, as in the UV-17L spectrum, which has no key
beep. From the bottom to the top (−130 to −20) is 55 repeats, about 5.5 s, after holding for 1.5 s (on the UV the repeat
starts at 1.1 s). To fit, the step and RX GAIN tables (`passo_de`, `filtro_de`, `passo_seguinte` and `agc_degraus`, 54
B) moved from `.vozes` to `.mortos38` (since v176, `.mortos32`), leaving `.vozes` at 1054 of 1066 B. `conferir.py` (4f) takes both addresses from
the stock instructions: the line's (`0x6ED5`, `0x01E4B974` + 21) and the height's (`0x1464C`, the r8 of `0x01E4B94A`).

**10 kHz step, 320 and 640 points, speed and peak (v20).**

- **Compatible indices:** since the configuration is saved, the stock indices keep their meaning
  (points 0..3, step 0..4) and the new ones go at the end: points 4 = 640 and 5 = 320, step 5 =
  10 kHz (filter 1, the same as 8.33 and 12.5). Only the key order changes: # goes 160 → 80 → 40 →
  20 → 640 → 320, and OK goes 6.25 → 8.33 → 10 → 12.5 → 20 → 25. An out-of-range value counts as the
  first one.
- **Routines replaced whole** by a 4-byte `goto` at the entry (the `goto` leaves `rets` alone, so
  ours returns straight to the caller): `0x01E4A9C2` (points), `0x01E4A99C` (step) and `0x01E4ABDC`
  (labels). No firmware branch lands in the middle of them — all go to the entry. Keys 17 and 24 are
  now handled in the key hook, which does what the firmware does next (`0x01E4C628..0x01E4C664`:
  filter, window, frequency, labels, sweep from the start).
- **320 and 640 points:** the point index is a byte and the graph has 160 columns, so the
  firmware's state machine keeps sweeping 160 columns, with the step between columns × 2 or × 4,
  and each column measures 2 or 4 sub-points at the real step and keeps the highest. Which
  sub-point is tuned comes from the frequency itself (`(freq − start) / step % sub-points`), with no
  new memory; the next point (calls at `0x01E4AF86` and `0x01E4C6B8`) goes through `gancho_avanca`,
  which moves inside the column and only on the last sub-point lets the firmware move to the next
  column. Simulated for all 36 combinations: every frequency of the window once per sweep, in order
  and in the right column.
- **One point per loop turn:** at the sweep call (`0x01E4D5B2`), when the turn measured and moved to
  the next point, the same turn already tunes it. It is only measured on the next turn, as in the
  firmware: the chip gets the same time to settle, and the reading is taken under the same
  conditions. That is twice the speed (≈ 2.5 s for 160 points). Going beyond that means shortening
  the chip's wait between tuning and reading, and nothing in the firmware says how short it can be.
- **Peak hold:** recording the point (calls at `0x01E4AEE0` and `0x01E4AF7A`) goes through
  `gancho_registra`, which does what `0x01E4AD7C` did with one difference: the bar rises at once
  and, when the signal drops, comes down half the way on each sweep. A new window (typed frequency,
  `0x01E4C054`; entry, `0x01E4CFBC`; and OK/#) clears the heights first, so another window's bars
  do not linger on top.
- **Registers:** this compiler tracks, between functions of the same file, which registers each one
  clobbers. The replaced calls and routines clobbered all of r0 to r3 (directly or through the ones
  they call), and ours clobber nothing beyond that; so no firmware caller can rely on r0..r3 after
  them.
- **Checked at build time:** every replaced call (where it went and where it goes now) and every
  entry `goto` (`4h`), the variable addresses taken from the firmware instructions that use them
  (`4f`), and the arrow's resume (`4i`, now through `gancho_avanca`).

**Current bar, running frequency, peak and dBm (v26–v27).**

- **Current bar in white.** `gancho_coluna` takes the five calls that draw the bars
  (`0x01E4D600`, `0x01E4D644`, `0x01E4D688`, `0x01E4D6CC`, `0x01E4D710`), in place of
  `0x01E4AAA8`, which draws an x0..x1 × y0..y1 rectangle with the color as the 5th argument (on the
  stack, as the firmware passes it). The loop redraws one 32-column strip per turn, at
  `b[0x14697]` (`4f` takes the address from the `r13 = 0x14680` at `0x01E4B422`), and each bar
  arrives with x relative to the strip. The column is strip × 32 + x, against
  `ESP_INDICE × (160 / points)`; the point's columns come out `0xFFFF`, with the top clamped to 61
  (3 px at least). The threshold line's call (`0x01E4D72E`) does not go through the hook.
- **Running frequency.** In `gancho_espectro`, the turn that tuned a new point calls
  `MOSTRA_FREQ(ESP_FREQ)` only when the strip the loop is about to redraw is the point's: the
  frequency and the white bar change together, every 5 turns. With `b[0x14A35]` non-zero (digits
  being typed, the same check the firmware does before showing the peak) it does not write.
- **Peak on the second line.** The end-of-pass call that showed the peak on the top line
  (`0x01E4AEA4`, to `MOSTRA_FREQ`) goes to `mostra_pico`: window 40..112 × 36..48, 12 px font, in
  the firmware's format (`"%03d.%05d"` at `0x01E5FF26`, checked by `4f` against the one at
  `0x01E45DB2`). `gancho_janela` clears it when the window changes.
- **dBm on the right.** Three immediates of its routine (`0x01E4ADFE`): `r0 = 40 → 112` at
  `0x01E4AE12` and `r1 = 120 → 160` at `0x01E4AE14` (the window), `r1 = 56 → 116` at `0x01E4AE30`
  (the text's x). AM/FM has the window 127..159 × 17..49 with its text at y 20, and the dBm starts
  at y 36.
- **Step (v27).** The step label is drawn at y 37, the height of the peak and the dBm.
- **AM/FM without erasing the dBm (v34).** The AM/FM routine (`0x01E4B04C`, called only by key 23
  and by the entry) opens the window `127..159 × 17..49`, clears it and writes in 12 px at y 20; its
  end went from y 49 to 33 (`r3` at `0x01E4B066`), because the dBm lives at `112..160 × 36..48`.
- **Green peak (v34).** `mostra_pico` writes through `escreve_cor`, the 12 px ASCII path of
  `escreve()` with the letter color instead of the fixed white (map in
  [screen-map.md](screen-map.md#10-text-escreve-the-fonts-and-the-glyph)).

**How the spectrum is drawn, and theme B (v41).** The firmware draws the spectrum in pieces, each
by its own routine and in its own window:

| Routine | Factory window | Called by |
|---|---|---|
| clear `LIMPA(0)` (`0x01E3ACBA`) | top band `0x2965` (y 0..17) and the rest black | entry (`0x01E4CFE2`) |
| frequency (`0x01E45D96`, `"%03d.%05d"` in the 16 px font) | 42..128 × 20..38 | entry, end of sweep, find, keys 16 and 18, OK and #, and the end of typing in the signal loop |
| typed digits (`0x01E4AFC2`, mask `"---.-----"`) | the same | keys 16 and 18 |
| AM/FM (`0x01E4B04C(m)`, text `0x01E5EBB4[m & 1]`) | 127..159 × 17..49 (33 since v34) | entry and key 23 |
| dBm (`0x01E4ADFE(v)`, `"%03ddBm"`) | 40..120 × 36..48 (112..160 since v26) | end of sweep, find and every pass while stopped on a find |
| ends (`0x01E4AB2A(start, end)`) | 0..160 × 113..128: line, marks at x 14, 80 and 145, and the two frequencies | entry, key 16, OK and # |
| graph, in the main loop | 5 windows of 32 × 64 at y 49..113, one per pass, filled black | `0x01E4D5DA`, `0x01E4D61E`, `0x01E4D662`, `0x01E4D6A6`, `0x01E4D6EA` |
| bars (`0x01E4AAA8`) and the threshold line (`0x07E0`) | x relative to the slice, top = 64 − height | `gancho_coluna` and `0x01E4D72E` |

In v41 the five routines for the frequency, the digits, AM/FM, the dBm and the ends are replaced
whole by a `goto` at the entry (`ESPECTRO_B_FUNCOES` in `montar.py`). The clear at the entry, the
five slice windows and the threshold line become replaced calls (`ESPECTRO_B_CHAMADAS`). The
targets live in `tela.o`, and the `.vozes` hooks (labels, peak, new window and bars) only call the
pieces there. Each piece opens its own window and draws only what belongs to it: the peak and the
dBm change at different moments, and there is no RAM to keep one in order to redraw it along with
the other. The proof:

- **The new sites are reached only through the mode 20 doors.** The backward closure
  (`so_por.py`) of each one stops at case 20 of the modes `tbh`, at case 36 of the key actions or
  at the fall-through of the main loop.
- **The signal loop site** (`0x01E46E5C`) has a door of its own, the `if (r0 == 20)` at
  `0x01E46B8E`, which reads `b[r6 + r9]`. The routine runs from `0x01E4622A` to `0x01E48336`, and
  nothing outside jumps into its middle. In the routine's graph, built with the `tbb`/`tbh` tables,
  every path from the entry to that point goes through `r9 = 3261` (`0x01E46544`) and
  `r6 = 83584` (`0x01E46268`). `r9` is written nowhere else, and from the `r6 += 3264` at
  `0x01E4726E` there is no way back there without passing `r6 = 83584` again.
- **The five routines are called only from those sites** (the 4-byte calls, scanned across the
  whole `app.bin`, and the 2-byte ones of the dBm, in the disassembly). No 32-bit constant points
  at them, no branch lands in their middle, and they only draw: window, text in a local buffer,
  `envia()`.

The four immediates that v26 and v34 changed inside the dBm and AM/FM routines are gone, because
the whole routines no longer run.

**The light on in the spectrum (v49).** The ABR count is at `h[0x15380]` (`0x14680 + 1664 × 2`; up to v199 this
section said `0x14F80`, and v199 read the wrong place): whoever turns the
light on (`0x01E3951C`) loads it from ABR and calls `0x01E394D6(1)`, and the tick counts it down in
modes 0, 2, 3 and 11 (mask 2061 at `0x01E41876`) and in 20 (`0x01E41A0C`). The signal loop turns
it off, at its head (`0x01E4655A`, which every mode goes through on every turn): with ABR on, out
of mode 4 and the count at 0, `0x01E394D6(0)` at `0x01E46578`. It is the only caller that passes 0
(the light flag, `b[0x15386]`, only goes to 0 inside it; the other three turn it on). `gancho_luz`
takes that call and does not pass it on in mode 20. Nothing is saved: on leaving the spectrum, or
on powering the radio back on (power-up does not write 20 to the mode; only the key entry does,
`0x01E4CF7E`), ABR applies again.

## 12. Roger

The ROGER menu entry (stock index 20) keeps its value at **`b[0x14B83]`** (offset `0x17` of the
settings block; `0x9017` over the cable, 2 bits in CHIRP): 0 OFF, 1 BEEP, 2 TONE1200. The option
name tables live in RAM (`0x6E3C` in English, `0x6E30` in Chinese), with other data right after
them. Startup (`0x01E55C9A`) range-checks six settings fields, and roger is not one of them.

The roger is played at **end of transmission**, `0x01E44604`, called on PTT release
(`0x01E46D8C`), on a second end-of-TX path (`0x01E47A12`) and on a power-off path (`0x01E4D806`).
It plays the tone while still transmitting and then switches back to receive:

- **BEEP:** turns the tone generator on (`0x01E43AFE(1)`: registers `0x24`, `0x70` = `0xE0E0`,
  `0x3F`) and plays two frequency pairs from a table (`0x01E60DC8`), 80 ms each (a wait of 40 units of 2 ms), through
  `0x01E43B4E(f1, f2)` (registers `0x71` and `0x72`): **1000 Hz and 850 Hz**. Then turns it off.
- **TONE1200:** not a tone but an FSK data burst — it programs the chip's modulator (`0x58`–`0x5F`)
  and sends 14 words at 1200 Hz.
- The register value is **Hz × 10.32444**: 10324 = 1000 Hz, 8776 = 850 Hz and 12389 = 1200 Hz (the
  TONE1200), all read from the stock bytes.

**BEEP 2 (v22):** the new option, with value 3 (fits in the 2 bits). The menu shows OFF, BEEP 1,
BEEP 2, TONE1200; the entry's get and set are ours and swap position and value (2 ↔ 3), so BEEP and
TONE1200 keep their stock values, and the CHIRP driver does the same swap. In the end-of-TX routine,
the branch `0x01E4461E` "if not 1, skip" (`80 f8 c2 02`) became "if 0, skip" (`00 f8 c2 00`,
checked with `llvm-objdump`): value 3 takes the BEEP path. And the tone loop (`0x01E44638`) became a
call to our `gancho_roger_tons` plus a branch to its end (`0x01E44656`): with BEEP 1 it does what the
loop did; with BEEP 2 it plays **1125, 1857, 1359 and 931 Hz, 100 ms each** (the owner's mp3,
measured in 1 ms windows; v22 played 200 ms each, because the wait counts in 2 ms units — fixed in
v23). Checked first: nothing outside branches into the loop, r5 and r6 are
written before being read from there on, and r0..r3 already arrived there as call garbage. Check
`4j` in `conferir.py` takes the variable, the BEEP table and the tone and delay routines from the
stock bytes, and verifies both patches.

**COIN (v26; called BEEP 3 up to v30).** Value 4. The menu has five options (OFF, BEEP 1, BEEP 2,
COIN, TONE1200) and two tables translate position ↔ value (`roger_valor`, `roger_posicao`). The
branch at `0x01E4461E` (if 0, skip) already takes 4 to the BEEP path, and 2 branches off earlier,
at `0x01E4461A` (`if (r0 == 2)`, stock, checked by `4j`). The tones: the Super Mario World coin
measured from the owner's mp3, 2000 Hz for 70 ms and 2672 Hz for 330 ms (`TOM(20649)`,
`ESPERA_2MS(35)`, `TOM(27587)`, `ESPERA_2MS(165)`). In CHIRP the value has 3 bits: the roger's 2
and the low bit of `unused_9017`.

## 13. Scramble

The chip's SCRAMBLE is voice **spectrum inversion**, not encryption. The audio is mirrored around
a frequency, and the receiver has to mirror it around the same one to understand it. It is bit 1
of the radio chip's register `0x31`, and the inversion frequency goes into register `0x71`, the
same one the tone generator uses (Hz × 10.32444, the roger arithmetic).

The value's path, from the menu to the chip:

1. **SCRAMBLE item** (stock index 47, 2 options: OFF and ON). The get `0x01E3D058` returns
   `b[0x15E2C] & 3`. The set `0x01E3D06C` writes the value into the **high nibble** of byte 14 of
   the channel record (`0x15E52`) or of byte 16 of the VFO (`0x15E90`), keeping the low nibble.
2. **Channel load** (`0x01E3900C`): `b[0x15E2C] = byte 14 >> 4`, the whole nibble (byte 16 for the
   VFO).
3. **Tuning** (`0x01E43FCA`): stores the value in `b[0x129A4]`.
4. **Apply** (`0x01E408E2`): with 0, or in the airband (108–136 MHz), it clears bit 1 of `0x31`.
   Otherwise it sets the bit and writes into `0x71` an entry from the table **`0x01E68B18`**.
   Value 1 uses the first entry, **35103 = 3400 Hz**. Any higher value uses the second one,
   36135 = 3500 Hz, which no menu option could reach.

Every reader of `b[0x129A4]` (`0x01E43B40`, `0x01E4431A`, `0x01E443D2`) only tests zero against
non-zero. The only instruction that points to the table is `0x01E40936`. The next byte,
`0x01E68B1C`, is already another table, read by `0x01E1440C`.

**Measured** from a recording made by the owner: a 1 kHz tone transmitted with scramble on and
received with it off. The BJ-8300 inverts at **3400 Hz**, which confirms the table. The Baofeng
UV-17L inverts at **2900 Hz** in mode 3, with the residual carrier visible at 2900 Hz (−45 dB).
Same method, different frequency. The owner also tested UV-17L modes 1 and 2, and neither matches
the BJ-8300. The TONE menu's call tone (1000/1450/1750/2100 Hz, side key, `0x01E412D4` →
`0x01E408CA`) uses the same register `0x71`, so it cannot be used to measure the scramble.

**v24:** the table's second entry became 29941 = 2900 Hz, and the item gained a third option (OFF,
3400 Hz, 2900 Hz), with the stock get and set. Tested with the UV-17L in mode 3: the two radios
understand each other.

**v25: 2700 to 3400 Hz, in 100 Hz steps**, to cover the Baofeng's other modes. There are nine
options in ascending order: OFF, 2700, 2800, …, 3400 Hz. Tested: the UV-17L's modes 1, 2 and 3
all talk to the BJ-8300, each on one of these frequencies.
- **Frequency by value.** In the apply routine, the 14 bytes that picked the entry (`0x01E4092E`:
  `r0 = 1; if r4 == 1, r0 = 0; r1 = 0x01E68B18`) became `r0 = r4 & 0xF; nop; r1 =
  scramble_freqs`. The next stock instruction (`r1 = h[r1 + r0<<1]`) now reads the frequency from
  our 16-entry table, by the stored value. The encodings come from the firmware itself (`40 16` at
  `0x01E005E6`, `60 e1 0f 00` at `0x01E00350`, `00 00` at `0x01E0019A`), and the stretch was
  checked with `llvm-objdump` on v25. r4 is the value the routine received in r0, and the call at
  `0x01E4092A` preserves it. With the mask, any byte lands inside the table, so there was no need
  to prove where each path into here gets its value. The stock table stays intact, and nothing
  reads it anymore.
- **Values that do not change.** 1 is still 3400 Hz (the stock ON, the one that talks to other
  BJ-8300s) and 2 is still 2900 Hz (v24's). The new ones are 3 = 2700, 4 = 2800, 5 = 3000,
  6 = 3100, 7 = 3200 and 8 = 3300 Hz. For 9 to 15, values no menu writes, the radio inverts at
  3400 Hz and the menu shows 3400 Hz.
- **Sorted menu.** The get (`scramble_le`) and set (`scramble_grava`) are ours and translate
  position ↔ value. The set puts the value in `h[0x14BFC]`, calls the stock set and restores the
  position. So the channel or VFO nibble and `b[0x15E2C]` are still written by the firmware. The
  stock get and set were only used by item 47 of the menu table.
- **CHIRP.** The channel's scramble field takes bits 7–2 of byte 14, so each option is the value
  << 2. In the VFO, the base format splits the nibble into `unknown3` (bits 7–5) and `scramble`
  (bits 4–2), and the driver replaces that setting with its own. The test reads from `bancos.c`
  the value each option writes.
- **Check `4k`.** Takes the Hz → register ratio from the stock table (3400 Hz) and checks, in the
  blob, every frequency, the menu from 2700 to 3400 Hz in 100 Hz steps, the names, the position ↔
  value round trip, that every value from 0 to 15 shows in the menu with the frequency the radio
  really inverts at, and the 14 patched bytes. It was tested by swapping two positions in the
  blob, and four of those checks failed.

## 14. Internal flash: partitions and who writes

Surveyed on 2026-10-25 from the app directory of each of the 6 images and from the disassembly.

| Range (`flash.bin`, 1 MB) | What it is |
|---|---|
| `0x00A0–0x2088` | uboot (BANKCB format: header and body encrypted separately with ENC `0xFFFF`, [section 50](#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic)) |
| `0x2088–0x210D` | embedded `isd_config.ini` (SPI, uboot UART, RESET, EOFFSET) |
| `0x3000` | app directory (`app_dir_head`) |
| `0x3100–0x7B1DC` | `app.bin` |
| `0x7B1DC–0x9886C` | `tone` directory: voices and beeps ([section 15](#15-voices-removed)) |
| `0x9886C–0x99121` | `cfg_tool.bin` and `eq_cfg_hw.bin` (SDK data) |
| `0x99121–0x9A000` | erased slack: our code, up to 32 B before the end |
| `0x9A000–0xCF000` | no partition (212 KB) |
| `0xCF000–0xEB000` | VM (the settings) |
| `0xEC000` and up | BTIF (`0xEC000`), USER (`0xED000`), USERLOGO (`0xF5000`) and `key_mac` (`0xFF000`) |

The other variants follow the same design: the app at `0x2300` (flash2/4/6) and 2 MB flash
(flash3/4). For the processor, the address is `0x01E00000 + (position − start of app_dir)`, which
is why it is the same in all 6. The positions of VM, PRCT, BTIF, USER and USERLOGO in the directory table are
**absolute** (as relative ones, USERLOGO would run past the end of 1 MB and into `key_mac`); until section 50 this
table put the VM at `0xD2000`. In the variants with an offset the whole image sits 4 KB (flash5/6) or 64 KB
(flash3/4) further on, and those positions with it. The **PRCT** partition has the image's size (0x9A000 or 0x99000:
the tool's `CODE_LEN`): it is the code area's write protection, which the factory tool applies (`PRCT_OPT=2`,
"protect the region when flashing", in [JieLi's documentation](https://doc.zh-jieli.com/Tools/zh-cn/dev_tools/toolchains/ini_cfg.html)).
The last 32 bytes of each image belong to the uboot's `BOOT_START_FIRST` marker (documented for the previous family
by kagaimiq), and our code ends before them.

**Who writes to the internal flash.** Every call of the write primitives (`0x01E37A9A`, and
`0x01E37A28` directly) lands in:

- the VM driver (`0x01E37AB8..`, `0x01E514E0..`): only in the VM's two banks;
- the **UART update**, which writes a loader (`uart_update.bin`, 21.5 KB, from inside `ota.bin`) as
  `LOADER.BIN` before rebooting (`0x01E37FB2`, called only from `0x01E69780`). The position comes
  from the current VM's start and size (read at boot, `0x01E130E4`), from the VM of the incoming
  firmware (its header, `0x01E696D2`) and from the flash size, aligned to 128 KB: the top of the
  VM, and the routine refuses (error 255) any position below its start;
- an 80-byte record at the end of the flash (`0x01E381E4`);
- the `exif` block (`0x01E50B7A`): the partition does not exist, the base stays 0 and the offsets
  are 16-bit;
- the generic file write (`0x01E13492`): only inside the open partition.

Nothing writes to the unpartitioned range — and **still, growing the image into it broke the
radio** (v28). The cause came out of the decompiled loader ([section 50](#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic)):
it only rewrites what changed, and v28's new code was never written. The image sizes and the partition table stay as
JieLi made them (`2f`); the room up to the VM opens through a new file in the chain, as section 50 shows.

**The loader refuses too much change in the voices (v35).** When flashing through BinTalk, the radio
jumps to the loader, JieLi's stock `uart_update.bin` (from 2023-05-19, inside `ota.bin`). It is
the loader that asks for the pieces of the `.anc` and writes them. Until Dec 1 it was taken as encrypted and
unreadable; its body uses the CrcDecode cipher and decompiles ([section 50](#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic)),
but the rule that refused v35 has not been read in it yet. What was measured on the radio ([changelog](changelog.md), v35):

- an image that changes the voice files C0..C11 is refused before any write. Read over the cable
  afterwards, `tone` was byte for byte v34's. The content does not matter, nor what was on the
  radio;
- changing only C0 and C1 goes through;
- changing `app.bin` always went through.

Why (number of files, of sectors or of bytes) has not been read in the loader yet. The large
new code went inside `app.bin` ([section 16](#16-g729-and-mp3-out-v36-and-v37)), and `2g` refuses to build if any
voice file other than C0 and C1 changes.

**The loader skips an image whose inner CRCs do not change (v46).** Flashing v34 over v34 itself
stopped at 5% and came back (Oct 25), and v46 over v45 did the same (Oct 26): it only changed 1
byte of the code at the end of the image, which `app_area_head`'s CRC does not cover (it only goes
to the end of `app.bin`). Every version that flashed changed `app.bin`. Since v47 the build writes
the CRC16 of the end code into `carimbo_fim`, inside `app.bin`, and `2i` checks it.

## 15. Voices removed

The `tone` directory comes right after `app.bin` (for the processor, `0x01E781DC`), with 127 files:
`index.idx` (signature `TIDX`, at `+0x1000`), the voices **C0–C49** (Chinese, 47.5 KB) and
**E0–E67** (English, 66 KB), contiguous from `+0x15C0` to `+0x1D514`, and the beeps **B0–B7**
(272 B). Offsets count from the directory header, and the data is SFC-encrypted like the rest.
The `md5.bin` named in the strings is read by nobody.

**Who plays them.** Checked against every address load that lands in the path strings, including
the ones used as a base for an offset:

| Path | What it plays |
|---|---|
| sound queue (`0x01E405E2`), the only reader of the 126-path table (`0x01E5E8FC`, read only at `0x01E40634`) | numbers 0–117 = voices, 118–125 = beeps |
| terminal mode chosen by `main` (`0x01E55AAE`, called at `0x01E57A2E`) | C16, if `b[0x153F3]` |
| event handler (`0x01E55740`), through the go-between `0x01E555C6` | C1, C2, C3 and C15 (base + 0, 25, 50 and 100) |
| another terminal mode (`0x01E55A60`) and the end of transmission | B4 and B7 |

**The three patches (v30).** Encodings checked in `llvm-objdump`, and no branch lands inside the
patched spans:

| Site | Stock | New |
|---|---|---|
| `0x01E40628` | `35 e9 76 80` `ifs (r5 >= 118) {` | `85 f9 1c ec` `if (r5 < 118) goto 56` (the return) |
| `0x01E55ABE` | `01 53` `if (r1 == 0) goto 38` | `04 93` `goto 38` |
| `0x01E555D6` | `03 50` `if (r3 == 0) goto 32` | `04 90` `goto 32` |

Each one becomes the "no voice" path that already existed there. The VOICE setting lives at
`b[0x14B73]` (the "say number" routine, `0x01E409A2`, already checks it), and the item left the
menu.

**The space:** `0x01E797A0..0x01E956F0` (114,512 B), the linker's `.vozes` section, at the same
address in all 6 images, inside the stock image.

**The update skips a resource whose CRC did not change.** Each entry keeps the CRC16 of the file's
decrypted content, and the directory header keeps the one of everything after it. In v30 the C0
content changed with the old CRC in its entry, and the radio kept the original voice: read through
the cable memory read in v31, only the replaced bytes differed, and their neighbors matched the
`.anc`. In v32 `repack` redoes the CRCs (`refaz_crcs_tone`), and the data arrived. `2g` checks the
patches, that the path table is read in one place only, that the `.vozes` block lands inside the
voices in the 6 images, that the rest of the directory is the stock one except the CRCs, and that
every CRC matches the content.

**Code in the voice space (v33).** The spectrum lives there: the 10 routines the firmware calls
(the hooks for the keys, the scan, the point record, the next point, the window, the bars and the
peak, and the three routines replaced whole), the helpers and the tables, 946 B (`.vozes.text` and
`.vozes.rodata`). The area at the end of the image keeps the rest, 2268 of its 3260 B.

None of the spectrum runs without screen mode 20 (`b[0x1533D]`). The proof is a backward closure,
over the stock disassembly, from each hook site. It gathers every instruction that can reach it:

- the previous one, when it falls through (inside an `if (...) {` block it counts as always
  falling through);
- the source of every branch;
- every `tbb`/`tbh` case, with the table read from `app.bin` and the case count from the guard
  (the table bytes do not count as instructions).

It fails if it reaches a routine entry, a constant equal to the address, a `tbb`/`tbh` without a
guard or an instruction nothing leads to. Every site stops at one of these three gates:

| Gate | Leads to |
|---|---|
| case 20 of the mode `tbh` (`0x01E4B988`) | the spectrum key handler (`0x01E4BFBE`) |
| case 36 of the key-action `tbh` (`0x01E4BE28`) | the spectrum entry (`0x01E4CF78`), which writes 20 to the mode |
| fall-through of the main loop's `if (r0 != 20) goto` (`0x01E4D5AC`) | the scan and the bars (`0x01E4D5B0`) |

The stock routines along the way (`0x01E4AEAC` scan, `0x01E4AE44` next point, `0x01E4AD7C` record,
`0x01E4AA3C` window, `0x01E4A9E6`, and the replaced `0x01E4A99C`, `0x01E4A9C2` and `0x01E4ABDC`)
are called only from those gates or by one another, always at the entry, and no 32-bit constant
points to them. The mode was checked too:

- of the 25 byte writes to it, only the one at `0x01E4CF7E` writes 20; the others write 0, 1, 2,
  3, 4, 7, 8, 11 and 17;
- no 16- or 32-bit write covers the byte;
- it lies outside the RAM's initial data, which ends at `0xD4D0`.

If code there did not run, the radio would go down on entering the spectrum. Boot, the cable and
PTT2 + shortcut never go through it.

In the build:

- `2b` requires those 10 in `.vozes` and the others in `.text`;
- `2d` requires that only the spectrum sites branch to `.vozes`;
- `4g` requires that nothing in `.text` calls `.vozes`.

All three failed on a build with boot and `zera` in `.vozes`. `2d` now counts only the branches we
wrote, the bytes that differ from stock. Read at every even offset, it also finds "branches" in the
middle of an instruction: the middle of the call at `0x01E16A10` "goes" to `0x01E79878`. No real
stock branch leads to the new code:

- the end of the image was free space;
- the only "branches" into the voice space are 56 at the end of `app.bin`
  (`0x01E734C6..0x01E77CBA`), the copy of the code that runs in RAM and the initial data, read away
  from their own address;
- the RAM code, disassembled at its own address, does not branch there.

**Main screen B (v35, moved out in v36).** In v35 the whole `tela.o` lived here too (6.6 KB counting
the spectrum), and the loader refused the image, because it changed the files C0..C11
([section 14](#14-internal-flash-partitions-and-who-writes)). Since v36 the screen lives in place of
G.729 ([section 16](#16-g729-and-mp3-out-v36-and-v37)), and only the spectrum stays here, inside C0 and C1.

## 16. G.729 and MP3 out (v36 and v37)

Screen B (5,636 B) went inside `app.bin`, in place of the G.729 decoder, the one for the `.wtg`
voices, which have not played since v30.

**The range.** `0x01E257E0..0x01E278C8`, 8,424 B, with:

- the G.729 code;
- the standard's tables: the cosine table at `0x01E2686C` and the LSP codebook at `0x01E2696C`;
- its library routines, pointed to by the operations table `0x01E26730`.

Just before, at `0x01E257C8..0x01E257DF`, there are two 12 B structures of the player, read at
`0x01E3000A` and `0x01E30012`, which stay. Just after, at `0x01E278C8`, the MP3 decoder starts: it
is called from `0x01E2ECAA` and pointed to by the table `0x01E2C084`.

**How a decoder is chosen.** The registry at `0x01E34838` holds three decoders of 68 B each, with
the type and the routines:

| Type | What it is | Routines |
|---|---|---|
| `0x40` | G.729 (`wtg`) | `0x01E257E0..`, in the range |
| `0x01` | MP3 | `0x01E2EC52..` |
| `0x100` | sine, for the `.sin` beeps | in RAM (`0x472C..`) |

Only two lookups read the registry; they are the only loads of its address:

- `0x01E2F1D2`, by exact type;
- `0x01E2F2CE`, by mask: the type must share a bit with the requested mask.

The decoder start (`0x01E30646`, called only from `0x01E308BE`) uses the exact lookup when the
requested mask has a single bit, and the mask lookup otherwise. The copy that runs in RAM calls the
exact one with `0x100`.

**Who asks for type `0x40`.** A decoder is only created by `0x01E3022E`. It is called by three
routines, and all three are called only by the sound player (`0x01E40318`):

- `0x01E3041C`, for a file that is not `.sin`. The type comes from the extension through the table
  `0x01E60D40` (`wtg` `0x40`, `msbc` `0x20`, `sbc` `0x10`, `mty` `0x400`, `aac` `0x200`,
  `mp3` `0x01`, `wma` `0x02`, `wav` `0x04`). An unknown extension gives 0, and then the default
  input `0x01E30BE4` applies, which is `0x40` again;
- `0x01E3039A`, for `.sin`, and `0x01E302E0`, for the sine by index: both use the input
  `0x01E30C18`, of type `0x100`.

The player decides by the extension of the opened file, comparing it with `"sin"` (`0x01E5FBCE`) in
`0x01E1A608` (3 letters, case-insensitive). In the sound directory, the files that are not `.sin`
are the voices and `index.idx`, which nobody plays, and every voice is cut since v30
([section 15](#15-voices-removed)). The `ring.*` in the strings does not exist in the directory:
the file does not open, and the player returns before creating the decoder.

**Nothing from outside gets in.** In the stock disassembly, of the flash and of the RAM copy, what
points into the range from outside it is:

- the registry's 6 pointers;
- ten "branches" the disassembler shows, which are table. Eight fall in the middle of the 4 KB of
  noise-reduction weights (`0x01E21C78..0x01E22788`, inside the block `0x01E21A2C` that its
  descriptor points to at `0x01E77FA0`); the other two, `0x01E257D0` and `0x01E257D8`, fall in the
  12 B structures just before the range. Not even the most conservative reachability, whose roots
  are the entry and every 32-bit value that lands in code, reaches any of them.

Apart from the registry, no `rX = imm` immediate and no loose 32-bit value, in the whole `app.bin`,
points into the range.

**The lock.** G.729's type in the registry becomes 0, and neither lookup matches 0:

- the exact lookup always gets a single-bit type (or the `0x100` of the RAM copy);
- the mask lookup needs at least one bit in common.

A `.wtg` request that slipped through the map takes the same stock path that a format without a
decoder takes, instead of running screen B as if it were audio.

**Noise reduction stays.** The ~32 KB at `0x01E1C02C..0x01E22B2C`, which looked free because they
are not code, are the noise-reduction weights. Their descriptors are at `0x01E77EC0..`, which goes
to RAM at `0xD1B4..`, and the routine that reads them (`0x01E23168`) works at 16 kHz with 512-sample
frames. It is in use.

**In the build:**

- `2b` requires `tela.o` in `.livre` (`.g729` up to v36), and only it;
- `2h` checks the registry and the place, and that nothing from outside points into the range, in
  the stock firmware and the new one, apart from screen B's sites. That covers 32-bit values and
  4-byte `call`/`goto`, the latter by the flash address and by the RAM one. It was tested with the
  range 8 B wider, when it flags the neighboring structures and MP3, and without excluding the
  registry, when it flags the 6 pointers.

**MP3 too (v37).** The MP3 decoder starts right after G.729, at `0x01E278C8`, and has no file to
play: in the sound directory, what is not `.sin` is the `.wtg` voices and `index.idx`. It goes out
the same way, and the range becomes `0x01E257E0..0x01E2EFC4`, 38,884 B, with the code and tables of
both side by side:

- its type in the registry (`0x01E3487C`, the second 68 B entry) also becomes 0;
- the only thing pointing into MP3 from outside the new range is the registry. The call from
  `0x01E2ECAA` and the table `0x01E2C084` are inside the range;
- the one exception is `0x01E05AD4`: the bytes `87 e8 e2 01`, read as 32 bits, fall in the range, but
  they are the instruction `if (r0 != r7) goto -60`. `conferir.py` only accepts the exception with
  those exact bytes.

In v39 screen B uses 11,650 B of the 38,884.

## 17. No Chinese (v37)

The radio always runs in English, as the owner asked:

- **the LANGUAGE item leaves the menu** (stock item 22, get `0x01E3C9A8` and set `0x01E3C9B8`),
  together with ZONE, "Zone Or Channel" and VOICE;
- **the power-on hook zeroes the language** (`b[0x14B74]`, which LANGUAGE's get reads) right after the
  settings come from the data chip. A Chinese language written by another program turns into
  English before the home screen, and the first saved setting (`0x01E3AB36`) writes the 0 to the
  chip. Elsewhere only LANGUAGE's set wrote the language, and the reset to factory settings
  (`0x01E4842E`) keeps it;
- **the Chinese options of the changed items** (the `+0x17` field of ROGER and SCRAMBLE) point at the
  English tables;
- **the name editor's pinyin mode is gone**: the mode switch (`0x01E4A59C`) cycles 3 modes in English
  and 4 in Chinese.

The CHIRP driver hides the language setting. `conferir.py` checks in `4o` that the byte the hook
zeroes is the one LANGUAGE's get reads and that the item left the table.

## 18. Dual watch and TRIPLE (v42 to v51)

The firmware only has two sides, A and B. WATCH picks how many frequencies the main screen shows
(SINGLE, DUAL or TRIPLE), and TRIPLE adds a third one, C, without touching the dual watch engine:
hooks on three calls and a record of its own in the data chip.

**The stock engine** is the signal loop (`0x01E4622A`):

| Address | What it is |
|---|---|
| `b[0x14B70]` | TDR: dual watch on. The loop reads it live, and the item's stock setter (`0x01E3957C`) only writes the byte |
| `b[0x15367]` | the receive state: 0 and 1 tune, 2 wait, 3 watch, 4 receiving, 5 MO (the `tbh` at `0x01E467A6`) |
| `b[0x15378]` | 1 = dual watch is off the side in focus |
| `b[0x1537A]` | ticks left before switching: 50 with no signal on a side and it moves to the next |
| `b[0x15E04]` | the side in focus (0 A, 1 B) |
| `0x01E48220` | the trip to the other side: copies the "other" shadow into the "current" one (raw channel `0x15E6C` → `0x15E44`, 20 B; raw VFO `0x15EC8` → `0x15E80`, 36 B; mode `b[0x15E14]` → `b[0x15E12]`; channel `h[0x15E40]` → `h[0x15E3C]`; zone `b[0x15E17]` → `b[0x15E15]`), sets `b[0x15378] = 1` and decodes (`0x01E3900A`, called at `0x01E4826E`) with the side in focus inverted around the call. Tuning reads what was decoded |
| `0x01E481C6` | the way back: `b[0x15378] = 0` and `0x01E3FD9E` (the shadow of the side in focus → current, and decode), called at `0x01E481CC` |
| `0x01E3FDE4` | disarms dual watch on the side in focus. Transmit calls it first (`0x01E41022`), which is why TX always goes out on the side in focus |

None of this writes to flash, or touches the screen record (`0x14DC4` + side × 31).

**The round-robin** (`gancho_volta_dw`, on the call at `0x01E481CC`). In TRIPLE, coming back from
the other side, dual watch goes to the third one instead of returning to the side in focus: it sets
`b[0x15378]` back to 1, reads the third one's raw channel from memory (20 B at channel × 32, as the
stock channel loader `0x01E3A650` reads it), marks channel in the mode `b[0x15E12]` and the number
`h[0x15E3C]`, and decodes like the trip out. Decoding writes the power of the inverted side
(`0x01E38F34`, with `b[0x153A1] = 165`), and the hook puts back the one that was there. On the next
return, the stock code restores the side in focus. The cycle is A → B → C → A, each with the 50
ticks. The third one is C, or B when C is on side B. The trip out (`gancho_troca_dw`, on the call
at `0x01E4826E`) only marks that it is not on the third one and decodes.

The round-robin state lives at `b[0x14BD0]` (2 = on the third one), the `0x9024` of the settings
block, which on the RT-900 BT is "Single Mode" and which this firmware does not use: apart from the
block copies (save settings, defaults, power-up and cable), nothing reads or writes it, checked
over the whole disassembly. Saving settings takes it along to the data chip, and a CHIRP upload
overwrites it: both only change who comes first in the round-robin.

**The A/B key** is code 18 with no digits: case 18 of the actions `tbh` (`0x01E4BE28`) goes to
`0x01E4CC10` and `0x01E4D44A`, which sets `r0 = 1` and calls the stock side swap (`0x01E40E52`) at
`0x01E4D44C`. After the call the code only calls `0x01E3AC52`, which writes r0 before reading it.
`gancho_ab` takes its place:

- A → B: the stock swap;
- B → C (TRIPLE, with B on a channel and C on a programmed channel): saves B's channel in the
  record and puts C's on side B through the arrow path, `0x01E40B9E(0, 1)`. It copies the channel
  to `h[0x15E3E]`, clears the digits (`0x01E3AC52`), loads the channel (`0x01E3A650`: the record
  from flash, the power `b[0x15E30 + side]`, the shadow of the side in focus, the decode, the
  screen record and the mute) and writes the side's channel and the flash log at `0xE000`
  (`0x01E3A42A`). It **does not redraw**: its callers do (the arrow at `0x01E453E0`, number entry
  through `0x01E41486`, the return to the main screen at `0x01E4BDBE` with `0x01E3C290`). The hook
  calls `0x01E3C290`, which clears and redraws the bar and the whole screen (`0x01E3C132(0)`), as
  the stock swap does at its end (`0x01E40EF4`). Without it, in v44, the screen stayed on B until
  the next arrow;
- C → A: saves the channel C ended on (the arrows and number entry change it as on any side), gives
  side B back to B the same way and does the stock swap, which redraws.

Since v54 there is no CH-C item, and in TRIPLE the key always reaches C: with its channel empty
(deleted, or never chosen), `c_alcancavel` takes it to the next channel that exists, by channel
number (stock's next one, `0x01E3C4C0`, counts inside the zone in zone mode), and with no channel at
all C goes on its VFO.

The stock side swap (`0x01E40E52`) disarms dual watch, flips `b[0x15E04]`, swaps the two sides'
shadows, decodes, rebuilds the screen record (`0x01E39128`) and the bar (`0x01E3B05C`), saves the
settings (`0x01E3AB36`, with r0 ≠ 0), redraws (`0x01E3C290`) and mutes (`0x01E39F20`).

**The WATCH record** lives in a sector of its own, `0xD2000`, right after the 16 banks, 14 bytes:

| Bytes | Field |
|---|---|
| 0–3 | the `WTC1` magic |
| 4 | the mode: 0 DUAL, 1 SINGLE, 2 TRIPLE |
| 5 | MDF-C: 0 name, 1 frequency, 2 number |
| 6–7 | C's channel (0 to 959) |
| 8 | 1 = C is on side B |
| 9 | since v49: bit 0 = C on VFO; bit 1 = the saved B on VFO (up to v48, reserved and 0) |
| 10–11 | B's channel, kept while C is on side B |
| 12–13 | the checksum of bytes 0 to 11, the same as the banks |

With no valid record (wrong magic or checksum), the radio stays in DUAL. v43's record had 10
bytes, without fields 8 to 11, and stopped being valid in v44. Screen B reads the record on every
draw. Since v46 the cable write window includes it, and CHIRP writes WATCH, CH-C and MDF-C. The
CH-C item left the menu in v54; C's channel stays in the record, and CHIRP still writes it.

**VFO C (v49).** C gets a mode (VFO or channel) and a VFO, like A and B. The VFOs are in sector
`0xD3000` (`struct vfc`, "VFC1", 70 bytes: C's, the saved B's and the checksum), in the format of
each side's VFO record (`0x14E42` A's, `0x14E62` B's, the 32 bytes of the `0x8000` log). Each
side's state, which the stock swap shows, is by "in focus" and "other", not by A and B:

| What | current | in focus | other |
|---|---|---|---|
| mode (0 VFO, 1 channel) | `b[0x15E12]` | `b[0x15E13]` | `b[0x15E14]` |
| channel | `h[0x15E3C]` | `h[0x15E3E]` | `h[0x15E40]` |
| zone | `b[0x15E15]` | `b[0x15E16]` | `b[0x15E17]` |
| raw VFO, 36 bytes | `0x15E80` | `0x15EA4` | `0x15EC8` |
| raw channel, 20 bytes | `0x15E44` | `0x15E58` | `0x15E6C` |

What is saved is by A and B: each side's mode in a nibble of `b[0x14B86]` (the settings'
`0x901A`, 1 = channel), each side's channel at `h[0x15E0C + side × 4]` and the VFO record.
`0x01E3A4FE(side)` copies the current VFO's 32 bytes to the record and, if it changed, writes the
log. `0x01E3A812` (the VFO/MR key's routine, which only flips the nibble and calls it) rebuilds both
sides from what is saved: each side's power-up (`0x01E3A486` A, `0x01E3A796` B) and `0x01E3A700`,
which on a channel writes the side's channel and the log (`0x01E3A42A`) and loads through the
stock loader (`0x01E3A650`, which on VFO copies the record's 32 bytes). The A/B key from B to C
swaps what is saved for side B with C's and calls that rebuild; from C to A it does the reverse
and the stock swap. In the round-robin, C on VFO goes in with its 32 bytes in the current VFO and
mode 0.

**The TDR rule**, the owner's: in SINGLE dual watch is off, and only the frequency shown receives.
WATCH set to SINGLE clears TDR, the TDR item's setter (item 7, `tdr_grava` instead of
`0x01E3957C`) keeps it at 0, and power-up clears it again. In DUAL and TRIPLE, on listens to all of
them, and off only to the one in focus. On the top bar, the watch when on shows as **DW** in DUAL and **TW**
in TRIPLE (up to v82, DW in both; v83 to v141, DR and TR).

**Only A in SINGLE (v78)**, at the owner's request: SINGLE always shows and listens to A, and the A/B key
does not go to B or C. Up to v77 it swapped the sides in SINGLE too, and the screen then showed B.

- **The A/B key** (`gancho_ab`): in SINGLE, with A in focus, it does nothing; with B or C (WATCH set to
  SINGLE away from A), it goes back to A through the usual B → A and C → A paths.
- **WATCH set to SINGLE** with B or C in focus goes back to A when the menu closes. The item's setter
  runs with the menu open, and no stock caller of the side swap (`0x01E40E52`: the A/B key, PTT, the
  end of TX and a refused TX) runs like that. The menu exit (`0x01E3C29C`), which all 11 paths that close
  the menu go through (keys, PTT, the signal loop and power-up), clears the screen mode
  (`0x01E3C322..`) and calls the digit cleanup (`0x01E3AC52`) at `0x01E3C33A`, before redrawing. That
  call goes through `gancho_menu_fecha`: it clears the digits and, in SINGLE away from A, returns B to
  side B if C was on it and does the stock swap, which redraws (the exit redraws again).
- **The stack.** The interface and the signal loop, which close the menu, are already at the stock
  limit (740 and 620 B). The swap called from inside a routine went over by 36 B (the WATCH record on the
  stack) and, with only `rets`, by 4. So the decision is in C (`menu_fecha_decide`), and the hook, in
  assembly, pops `rets` and jumps to the swap: the path is the stock swap's, and the three roots stay at
  740, 620 and 696 B. The compiler does not emit a tail jump for a conditional call.

A radio that was already in SINGLE with B in focus powers up on B: the first A/B press, or opening and
closing the menu, takes it to A.

**TX-A/B/C (v50).** The stock TX-A/B (item 44, `b[0x14B7F]`: 0 OFF, 1 A, 2 B) picks the PTT side and
only works with the watch on. PTT press (`0x01E43E8A`) tests TDR (`0x01E43F86`), reads the byte
(`0x01E43F92`) and, if the side (value − 1) is not in focus, swaps the sides (`0x01E40E52(0)`,
saving nothing) and sets `b[0x15384] = 1`, which swaps back at the end of TX (`0x01E473DC`) and on a
refused TX (`0x01E411A6`); boot clears the flag (`0x01E56B3A`). An earlier part of the same routine
does the same with the side of the PTT pressed (`b[0x15383]`), and that one wins. The item's get and
set only copy the byte, and nothing else reads it. With C (3), the stock arithmetic would swap the
sides on every PTT, so the read becomes `call gancho_tx_abc` + nop:

| With TX-A/B/C on | In DUAL / SINGLE | In TRIPLE |
|---|---|---|
| OFF, A | as stock | as stock |
| B | as stock | side B, or the third if C is on side B |
| C | nothing (as OFF) | side B if C is on it, else the third |

Since v201 ([section 63](#63-the-radios-ptt-on-tx-side-v201)) the hook also runs with the watch off, and since v202
([section 64](#64-the-fallback-to-the-radios-ptt-and-multi-watch-v202)) a watch that does not exist (C in DUAL, and B
and C in SINGLE) falls back to the radio's PTT.

The third comes into focus while PTT is pressed, as A and B do, and nothing is written (v51; in
v50 TX went out on it without it showing). `gancho_tx_abc` brings side B into focus with the stock
swap (`0x01E40E52(0)`) if A was in focus, sets bit 7 of `b[0x15384]` (and bit 5, if it swapped; only
if the flag was clear) and returns 0. TX start (`0x01E41022`) disarms dual watch (`0x01E3FDE4`, at
`0x01E410EA`) and then reads the decoded TX frequency (`b[0x15341]`, written by the decoder
`0x01E38DE6`); there `gancho_tx_desarma` puts the third in the current slot (`le_terceira`, the
round-robin's own read) and decodes it without inverting the side, as the channel loader does with
the side in focus (`0x01E3A650`). TX takes the power from `b[0x15E30 + side in focus]`
(`0x01E475A2`, stored in `b[0x1299C]` by `0x01E43FCA`), and the decoder only writes it in a special
case (`b[0x153A1] = 165`); a channel's or VFO's power is the low nibble of byte 14 of the raw channel
(`0x15E52`) or byte 16 of the VFO (`0x15E90`), as the stock loaders take it (`0x01E3A6D0`,
`0x01E3A682`). The hook puts that power on side B, keeps B's own in bits 0..3 of the flag with bit
6, rebuilds B's screen record with the third's data (`0x01E39128`: the decoder's frequencies and
tones and the name read from the chip through the current channel) and redraws. Side B's slots (the
nibble of `b[0x14B86]`, `h[0x15E10]` and the shadow) do not change. With bits 7 and 6,
`watch_tela()` inverts `c_no_b` and gives the third's channel to the card (bits 16..30, with bit
31), and `terceira()` becomes the one that left side B, read from those slots (the VFO from the
shadow of the side in focus, `0x15EA4`). Both swap-backs (`0x01E411AE` and `0x01E473EE`) go through
`gancho_tx_volta`: with bit 7, they clear the flag, give the power back, bring B's shadow back to
the current slot (`0x01E3FD9E`) and B's screen record, and go back to A with the stock swap if bit 5
says that is what took it out; without bit 7, the stock swap-back.

**Checked at build time** (`conferir.py`): `4r` checks the three swapped call sites byte by byte
(`0x01E4826E`, `0x01E481CC` and `0x01E4D44C`: the stock call before, the hook's after; since v49,
the light's, `0x01E46578`; and since v50 the TX-A/B/C ones: `0x01E410EA`, `0x01E411AE`,
`0x01E473EE` and the read replaced by a call and nop at `0x01E43F92`); `4b` checks the menu table
pointer; the stack with the hooks is the stock one at all three roots.

## 19. Microphone gain and MIC GAIN (v49)

**Stock.** The microphone gain is the low 6 bits of the radio chip's register `0x7D`, written by
the register routine `0x01E39D82(reg, value)`. Boot writes `0xE912` to it (`0x01E566A4`; 18 in the
low bits), but that only lasts until the first transmission: on every TX (`0x01E477D8`) the
firmware reads the register, replaces the low 6 bits with `b[0x706C]` and writes it back. `0x706C`
is a copy of the factory calibration: boot reads 16 B from `0xF210` in the data chip into it
(`0x01E561BE`..`0x01E561CC`). On the test radio `0xF210` was **30**. Neither the menu nor the stock
CHIRP touches it (CHIRP downloads the calibration, `0xF000..0xF24F`, and does not write it).

**The scale.** The firmware writes 6 bits, and the BK4819 datasheet puts the microphone
sensitivity in bits 4 to 0 (0 to 31, in 0.5 dB steps). The other registers the firmware uses match
that chip (`0x36` amplifier, `0x43` filter, `0x47`/`0x48` audio, `0x71` scramble). No text in the
firmware names it, and up to v58 there was no direct proof; v59's is the table boot writes to `0x09`,
the UV-K5's BK4819 one ([section 22](#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59)).
That is why MIC GAIN does not go above 31. On the test radio, over the cable, `0xF210` went to 18 and then to 31,
and the difference heard (18 → 31: "it changed a lot") fits that scale.

**The MIC GAIN item** (v49, right after NOISE REDUCTION, modelled on TDR): HIGH, MID and LOW, which
put **31, 25 and 19** in `b[0x706C]`. The level lives in `b[0x14BDF]`, `0x9033` of the settings
block (saved with them by `0x01E3AB36` and served by the cable from RAM, section 4). Nothing in the
firmware reads or writes that byte outside the block copies, checked across the whole
disassembly. The default settings table leaves it at 171. The gain is set by `aplica_mic`, called:

- at boot, by `gancho_partida`, which runs after the calibration copy (every path to it goes
  through `0x01E561CC`): MIC GAIN replaces `0xF210`, which stays intact in the chip;
- in the item's set (`mic_grava`): it takes effect on the next transmission, without a restart;
- on the reset to factory settings (`0x01E4842E`), which saves the settings with a call at
  `0x01E4845A`, and on the cable `W` of the `0x9000` block, which ends in a `goto` to the same save
  at `0x01E43A50` (only the `0x9000` branch gets there, `0x01E439F2`). Both go through
  `gancho_ajustes`, which sets the gain for the new level and calls the stock save (`0x01E3AB36`
  reads no input register). A CHIRP upload takes effect at once.

**Checked at build time** (`conferir.py`): `4r` checks the call at `0x01E4845A` and the `goto` at
`0x01E43A50` byte by byte, the stock ones before and the hook's after. `gancho_ajustes` uses 296 B
of stack at its deepest point, below the interface's stock 740 B.

**DEFAULT (v138).** A fourth value, code 3: the radio's own calibration, read again from the chip's `0xF210` (MIC GAIN
replaces the `b[0x706C]` copy). Any code outside the list, like RESET's 171 or 0xFF, also counts as DEFAULT, at the
owner's request. In the list it goes in value order among the levels, first on a tie: on the test radio, HIGH 31,
DEFAULT 30, MID 25, LOW 19. Since the position changes from radio to radio, the item is a number with its own display,
like CRYSTAL FINE: `mic_d` counts the levels above the calibration, `mic_le` and `mic_exibe` use that count, and
`mic_grava` stores the code, not the position. CHIRP builds the same list from the calibration in the image.
`aplica_audio`, which the MESSAGES screen calls with the stack at its limit, only writes the levels; DEFAULT's
`LE_FLASH` stays in `aplica_mic`.

## 20. TX power

Mapped at the owner's request to know whether H and L stay within limits. Until v137 the modified firmware changed
none of it; since v138 there is the cap at the end of the section.

- **The register.** `0x01E44526(bias)` writes the radio chip's `0x36`: with bias 0 (end of TX,
  `0x01E44810`) it writes 127; otherwise `(bias << 8) | gain`, with the gain per level from the
  table at `0x01E5BE4A` = {`0xFF` H, `0xD7` M, `0xE8` L}, indexed by `b[0x1299C] % 3` (0 H, 1 M,
  2 L).
- **The bias** comes from 16 B tables per band and level, picked at TX (`0x01E47800`..`0x01E478BA`)
  by the frequency, through pointers from `0x01E5FB60`:

  | Band | Index | H, M, L tables in RAM |
  |---|---|---|
  | below 200 MHz | (MHz − 130) / 3, up to 15 (below 130, 0) | `0x710C`, `0x711C`, `0x712C` |
  | 200 to 299 MHz | (MHz − 200) / 5, up to 12 | `0x70DC`, `0x70EC`, `0x70FC` |
  | 300 to 399 MHz | below 350, 0; otherwise (MHz − 350) / 5 | `0x707C`, `0x708C`, `0x709C` |
  | 400 MHz and up | (MHz − 400) / 10, up to 12 | `0x70AC`, `0x70BC`, `0x70CC` |

- **The tables are the factory calibration**: boot (`0x01E5609A` on) copies the 16 B rows of
  `0xF000..0xF0BF` from the data chip to RAM (`0xF000` → `0x70AC`, `0xF010` → `0x710C`, `0xF020` →
  `0x70DC`, `0xF030` → `0x707C`, `0xF040` → `0x70BC`, `0xF050` → `0x711C`, `0xF060` → `0x70EC`,
  `0xF070` → `0x708C`, `0xF080` → `0x70CC`, `0xF090` → `0x712C`, `0xF0A0` → `0x70FC`, `0xF0B0` →
  `0x709C`).
- **On the test radio** (calibration read over the cable): H between 218 and 250, M between 186 and
  201, L between 158 and 166, on a 0 to 255 bias (255 only in the steps the index never reaches).
  The firmware does not know how many watts that gives: the output in W depends on the amplifier,
  and only a wattmeter measures it.
- **The cap (v138).** At the owner's request, no bias goes above 229, 90% of 255, at any power: `gancho_pa` sits on
  the only call with the bias (`0x01E478BA`, to `0x01E44526`, the only writer of `0x36`) and passes on
  `min(bias, 229)`. On the test radio only UHF H (250) and VHF H (234 to 245) change. It caps the bias voltage, not
  the watts: only a wattmeter says how much the output drops.

## 21. The menu in folders (v53 to v57)

The menu engine (`0x01E489E0`) only knows the current table, and its state lives at `0x14BF4`:

| Address | What it is |
|---|---|
| `[0x14BF4]` | the pointer to the current table |
| `b[0x14BF8]` | how many items it has |
| `b[0x14BF9]` | 1 = editing the item |
| `b[0x14BFA]`, `h[0x14BFC]` | the item; the arrows write both (`0x01E49F78`) |
| `h[0x14BFE]` | the typed number (`0x01E4A2CE`) |
| `b[0x14C00]` | the item type (the low nibble of the flags) |
| `b[0x14C0C]` | the number timer: 15 on each digit, and the tick counts it down (`0x01E4A326`) |

The menu entry (`0x01E4CBC4..0x01E4CBEC`), the quick menus (`0x01E4B3DC..0x01E4B402`) and the arrows
(`0x01E49FA6..0x01E49FCC`) write these fields, and changing level is writing them the same way:
reload the menu exit timer (`0x01E484F8`), set the table, the count, the item and the type, announce
the new item (`0x01E4851E`, which with a null get clears the value and the cursor) and call the
engine, which redraws (`menu_vai`, in `tela.c`).

**The table** (`menu_tabela`, 80 slots of 28 B) holds the 13 groups first and then each group's
items, in group order, everything alphabetical: 68 slots used. Each group is a list item with no
get or set (like RESET), with its item count as the maximum and their names as the options; the
engine builds the lines from them, and screen B does not show them at that level. The level comes
from the pointer: the groups' table is level 0; group g's table, g + 1 (it starts after the groups
and the earlier groups' items); the radio's two, `RADIO`; and any other (the quick menus) is `FORA`,
which stays stock.

`menu_textos` (512 B) carries the rest: byte 0 the number of groups, byte 1 the number of table
positions, from byte 4 a mark per position (1 = no value in the "L": RESET, MEMCH, DELCH and the
BANKS CHANNEL; 2 = tick several: BANK and the BANKS CHANNEL), and then the pointer lists and the
group names. `montar.py` builds both from `GRUPOS` and `MENU_MARCAS`, and `conferir.py`'s `3b` reads
what was written into the image: groups and items in alphabetical order, each group a list with no
get or set and its items' names, the marks, and each stock item that stays and each of ours exactly
once, inside a group. The number of options of a list item is a separate figure, in the item: the arrows do
not go past it, and an option beyond it vanishes from the menu with no error at all. `3a` (v212) compares the
two on every item with a list of ours.

**The hooks:**

| Where | How | Hook | What it does |
|---|---|---|---|
| `0x01E4CBB2`, the table pointer at the entry | "r5 = menu_tabela" becomes "call menu_abre; r5 = r0" | `menu_abre` | the groups' table; if the menu was closed inside a group, it reopens there (the entry reads the item from `[+6]` right after, `0x01E4CBCA`) |
| `0x01E4CBE8`, the count | constant | — | 13, the groups |
| `0x01E4C924`, the OK call (`0x01E49996`) | call swapped | `gancho_menu_ok` | on the groups, opens the group on its first item; on VERSION, opens it read-only; elsewhere, stock OK, which opens the item editing |
| `0x01E4B9FA`, the digits call (`0x01E4A0FE`) | call swapped | `gancho_menu_digito` | outside editing, goes to the item with that number, counting from 1 (stock counts from 0, `0x01E4A2DA`); two digits before the timer runs out make one number, as stock does (`0x01E4A274..0x01E4A2CE`); with VERSION open, nothing |
| `0x01E4D54A`, EXIT outside editing ("r0 = 349", which starts the exit) | mid-routine detour | `desvio_menu_sai` → `b_menu_sai` | inside a group, goes back to the groups and on to the EXIT beep (`0x01E4D59A`); on the groups and in the radio, the stock exit |
| `0x01E49A86`, OK while editing, after the set ("r0 = 3303", which closes the edit) | mid-routine detour | `desvio_menu_marca` → `b_menu_marca` | on the tick-several items, clears the reception state (`b[0x15367]`, as stock does) and goes on to the redraw and the return (`0x01E49C7C`) without closing the edit |

The mid-routine detour (`DESVIO_MEIO`, in `tela.c`) is the usual detour with one more exit: when the
hook handles it, it does not return to just after the covered bytes but to a point further along the
routine, one the stock path also goes through (the EXIT beep, the OK redraw), with the same stack.
`4t` checks both byte by byte.

**VERSION** (type 8) is not opened by stock OK: `0x01E49A2E` only plays the voice, which no longer
exists. The hook turns editing on, which screen B draws without a cursor; OK and the digits do
nothing while it is open, and stock EXIT closes it (cancels the edit, `0x01E4D500`).

**Empty VERSION (up to v170).** While editing, the engine draws the lines from `h[0x14BFC]`, which it copies to
`h[0x14C18]` (`0x01E48A0C`); outside editing, that field is the item's number in the folder, and stock OK replaces it
with the value before opening (`0x01E49BB6`). The VERSION hook did not go through there: with it as the 5th item in
SYSTEM, the lines started at 4, and its display (`0x01E3D006`) has only two, which the engine only asks for below the
maximum (`h[0x14C0E]`, set by `ITEM_MUDOU` when walking the folder, `0x01E48588`; `0x01E48BDE`). Only the arrow, by
wrapping around and zeroing the value and the cursor (`0x01E49FD4`), brought the firmware and the hardware. Since v171
the hook zeroes the value before the engine, and EXIT still goes back to the item, because it restores its number from
`b[0x14BFA]` (`0x01E4D510`).

**The radio menu** (v56) is the same engine, in menu mode: the entry (`0x01E49000`) sets one of two
stock tables, `0x01E61168` (FM and AM) or `0x01E6137C` (SSB and CW, 532 B further, `0x01E49026`), and
the band's count comes from `0x01E3DE36` (FM 2, AM 5, SSB and CW 6). The memory item has `0x20` in
its flags: the title is built by a function (`0x01E3D20E`, the band prefix plus `MEMCH`), and screen
B builds it the same way. Digits count from 1, as in the main menu; OK and EXIT stay stock. Since v176 it has two folders, like the main menu ([section 44](#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)).

**The stack.** The folder window is drawn by the title send, at the bottom of the menu engine. With
the window's two texts at 28 B each, the interface reached 744 B (v56), 4 above stock; they became 12
and 20 B, and the three roots are back at stock's 740, 620 and 696 B.

**EXIT on text items (v139).** The item's `get` runs on every item change outside editing (`0x01E4851E`, `call r1` at
`0x01E485CA`), so a text item's runs in the list, with the item only highlighted. The factory one
(`0x01E3C732`) and `nome_le` prepare the text and the length and leave the cursor (`b[0x14A37]`) alone;
`aprs_texto_le` and `morse_msg_le` go through `editor_abre`, which puts it at the end of the text. But the factory
EXIT (`0x01E4C7A0`) looks at the item type, 7, and not at whether editing is open (`b[0x14BF9]`): with the cursor off 0
it deletes the letter behind it (`0x01E4D486`), and only with the cursor at 0 does it go on to the exit (`0x01E4D4F4`).
In the list, each press took one letter from the editor's copy, with nothing on screen: the 6-letter CALLSIGN took 7
EXITs. The saved text never changed, because the copy comes from the chip on every draw. `desvio_exit_apaga`, at
`0x01E4D48A`, goes to the exit when editing is not open, which covers CALLSIGN, TO, the MORSE MESSAGE and a cursor left
over from another edit on CH-NAME and NAME. The arrows and the digits already looked at editing (`0x01E49F7C`,
`gancho_menu_digito`).

## 22. The MIC folder, CRYSTAL FINE and the menu while receiving (v59)

**The radio chip is a BK4819.** The 16 values boot writes to register `0x09`
(`0x01E566C0..0x01E56766`, from `0x006F` to `0xF09F`) are, one by one, the BK4819 initialization of
the UV-K5, and the bandwidth register `0x43` (`0x01E4416E`: `0x3028` wide, `0x4008` narrow; the choice is bit 6
of channel byte 15, CHIRP's `narrow`, which the decode `0x01E3900C` puts in `b[0x15E2A]`) matches
its bit layout. Every write to the chip goes through `0x01E39D82(reg, value)`: 154 sites, counting
tail `goto`s (the `call`s alone give 138). The read is `0x01E407C0(reg)`, which sends the register
with bit 7 set.

**The TX compressor** comes configured and off. Boot puts `0xAA00` in `0x29` (`0x01E56602`: 2:1 ratio
in bits 15:14, 0 dB point 84) and `0x0B40` in `0x28` (`0x01E565F8`: the RX expander, with ratio 0,
off), but nothing sets bit 3 of `0x31`, which turns both on. The writes to `0x31` read it, change bit
0 (AM, not NR as it said up to v78: `0x01E44078`, `0x01E440A2`, `0x01E4B0B8`, `0x01E4B0DE`,
[section 25](#25-the-audio-folder-expander-and-noise-gate-and-what-nr-is-v79)) or bit 1 (scramble: `0x01E4090E`,
`0x01E4092A`, `0x01E4094A`) and write it back; the spectrum saves and restores the whole `0x31`, with
ten more (`0x01E3FEE4`, the list at `0x01E5FF7B`: `0x13`, `0x30`, `0x31`, `0x37`, `0x3D`, `0x40`,
`0x43`, `0x47`, `0x48`, `0x7D`, `0x7E`). The bit we set stays. **The microphone AGC** is bit 15 of
`0x19` (1 turns it off), which only boot writes, with `0x1041` (`0x01E565EE`): on. The registers only
go back to their defaults on boot's reset (`0x00`, `0x01E5653C`), in the loader `0x01E56084`, which
runs once (`0x01E56CB6`), before the boot hook.

**The MIC folder** gathers COMPRESSOR (OFF, LOW, MID and HIGH: 1.33:1, 2:1 and 4:1 in bits 15:14 of
`0x29`, the rest as boot leaves it; OFF puts `0xAA00` back and clears bit 3), MIC AGC (ON and OFF) and
MIC GAIN, which leaves TX. The levels live in `0x9035` and `0x9036` of the settings (`b[0x14BE1]` and
`b[0x14BE2]`), which the firmware does not use: no instruction reads or writes them outside the block
copies, checked across the whole disassembly (constant, `0x14680` base with offset, halfword and
word). Saving the settings (`0x01E3AB36`) takes 39 B from `0x14BCC`, so they go to the data flash with
the others, and the cable serves and receives the block's 64 B from RAM
([section 4](#4-cable-protocol)). The factory defaults (`0x01E4842E`) copy 39 B from `0x01E603C3`, but
the table ends early and runs into the Chinese text after it: 197 and 181 land there, which count as
OFF and ON, the stock ones. `aplica_mic` sets all three at boot (in `gancho_partida`, after the chip
reset), in each item's set, and when the settings change outside the menu (`gancho_ajustes`: the CHIRP
upload and RESET).

**The crystal.** Every tuning goes through `0x01E440CE(freq)`, with the frequency in 10 Hz: it adds
the calibration's correction and writes `0x38` and `0x39`. Only the spectrum writes the two directly
(`0x01E4AF1E`). The correction comes from bytes 10 to 13 of the `0xF210` block, which boot copies to
`0x7076..0x7079` (`0x01E561BE`):

| Byte | RAM | What it is |
|---|---|---|
| `0xF21A` | `b[0x7076]` | coarse index, 0 to 16, into the table at `0x01E602E0` = {40, 35, …, 5, 0, 5, …, 40} tenths of ppm, negative up to 8; 17 or more counts as 8, zero (and is written back as 8) |
| `0xF21B` | `b[0x7077]` | `0xA0` = use the fine value instead of the index |
| `0xF21C`, `0xF21D` | `0x7078` | the fine value, signed 16 bits: adds `freq / 100 × value / 435500`, i.e. 10 Hz per unit at 435.5 MHz, proportional to the frequency |

On the test radio (calibration read over the cable on Oct 26) the index is 8 and the mark `0xFF`: no
factory correction at all.

**CRYSTAL FINE** (CALIBRATION folder) adds an adjustment on top of what the factory wrote: −2000 to
+2000 Hz at 435.5 MHz, in 10 Hz steps (401 lines, a number with its own display, like BANK). +2000 Hz
is 4.6 ppm, and at 520 MHz that is 2.4 kHz, inside a 12.5 kHz channel; the stock coarse range is ±4
ppm. With the adjustment other than 0, `aplica_cristal` sets the mark and puts the adjustment plus the
factory one in the fine value (its fine value, or the index converted: 0.5 ppm = 21.775 units,
rounded); with 0, the four factory bytes go back as they were, read again from the data flash. The
adjustment lives in `0x9037` and `0x9038` (`b[0x14BE3]`, signed 16 bits), free like the MIC folder's;
the factory defaults leave `0xC4C0`, out of range, which counts as 0. It takes effect on the next
tuning, and the menu's OK asks for one: after the set the firmware clears the receive state
(`0x01E49A86`). With the item open, typed digits do nothing (`gancho_menu_digito`): they would pick
the line of that number, from −2000 Hz up.

**A one-item folder.** On EXIT while editing, after cancelling the edit, `r0 = 1400` (`0x01E4D53C`)
reads the table's item count, and with 1 the whole menu closes (`0x01E4D566`, to `0x01E3C29C`), as in a
one-item quick menu; with more it goes on to EXIT's beep (`0x01E4D59A`). `desvio_menu_um` hooks in
there: in a group it always goes to the beep, and the group's list stays, CALIBRATION included.
Nothing branches into the covered bytes, and r0 is written at `0x01E4D59A` before it is read.

**The menu while receiving.** With the menu open, on receive, the stock block of the side in focus
showed up over the folder window: its badge (which only knows A and B: C came out as B), the name and
the channel number. The signal loop calls stock's whole screen (`0x01E3C132`, through `0x01E44812`),
and only three routines paint the block and the complement (`0x01E3BD04` and `0x01E3C06E`): that one,
the side-in-focus one (`0x01E453E0`) and the one-side one (`0x01E413BE`). All three have our detour;
the last one already drew nothing in the menu, and the others handed the drawing back to stock outside
the main screen (`layout()` at 0), where it paints in the compact-A geometry, over the window's title
and first line. Since v59, `b_tela`, `b_evidencia` and `b_digitando` draw nothing in screen mode 1,
and `b_tela` clears the TX state as stock does (only with 0: with 1, the one-VFO screen, `0x01E3C152`
skips `0x01E3C1D4`). Leaving the menu (`0x01E3C29C`) clears the screen mode (`0x01E3C322`) before
redrawing (`0x01E3C33E`), so the main screen comes back whole. The menu does not close on receive: the
step into "receiving" (`0x01E47D98..0x01E47E38`) does not touch the screen mode.

Instead, the top bar shows who is receiving: `● RX`, the letter's badge (`LETRA()`, so C shows C) and
the text that side's MDF asks for, cut before the voltage, in place of the icons (VOX, DW, MO, NR, the
note, Bluetooth and the padlock), which come back when the signal goes. Who receives is always the
side in focus: entering the menu disarms dual watch (`0x01E4CBBC`, to `0x01E3FDE4`) and the signal
loop only arms it in screen mode 0 (`0x01E47C10`: `b[0x15379]`, the mode and `b[0x14950]` must be
zero). The side that reaches the meter in the menu is always A (`0x01E452E8`), which is why the
indicator does not use it. Dual watch paused in the menu is a stock choice and it stays: its trip to
the other side swaps the "current" channel, which is what the menu items read and write.

**Other calibrations mapped (read only).** `0xF0C0` and `0xF0D0` are the squelch's open and close
thresholds per level (10 B each, to `0x7052` and `0x705F`, read at `0x01E4762C` and `0x01E476A6`);
`0xF0E0`, `0xF0F0` and `0xF110` are per-band corrections read on the same path (`0x01E4765E`,
`0x01E47AE4` and `0x01E4769A`), and `0xF100` goes to `0x1496C`, with no reader checked. `0xF211`
(`b[0x706D]`) is the sub-tone level, put in bits 6:0 of `0x51` (`0x01E441A6`, `0x01E443C8`); 70 on the
test radio.

**Checked at build time:** `3b` accepts a one-item group, and `4t` checks `desvio_menu_um` byte by
byte. The stack is stock's at the three roots (740, 620 and 696 B), and the new get, set and exibe,
measured at the call site, stay at up to 320 B.

## 23. The screen backlight by PWM (v60, diagnostic)

**The pin.** The backlight is PB7 (pin 23). `0x01E001BA(pin)` returns the port base from the table at
`0x01E006D0` (`0x1E5000`, `0x1E5040`, `0x1E5080`, `0x1E50C0`: JieLi's SDK `JL_PORTA..D`), and the
backlight routine (`0x01E394D6`) only sets and clears bit 7 of port B's OUT and writes the mark
`b[0x15386]`. It is called to light up by ABR (`0x01E3951C`, which calls it at `0x01E39552`), to turn
off in the signal loop (`0x01E46578`, where v49's `gancho_luz` hooks in) and twice at boot, which
lights the logo (`0x01E55FB0`, `0x01E5607E`). Outside boot only it touches the pin: board init
(`0x01E5483E`) and the SDK's `main` (`0x01E53D2E`) configure the pin before the boot hook.

**The PWM.** The BR23 timers sit at `0x1E0400`, `0x1E0500`, `0x1E0600` and `0x1E0700` (CON, CNT, PRD
and PWM): TIMER0 does the waits, TIMER1 is the 2 ms tick (`0x01E3E44C`), and TIMER2 does not appear in
app.bin. PB7 is not a fixed PWM pin (the SDK's are PA05, PA12, PB03 and PB05), so the path is output
channel 2, which carries `CH2_T2_PWM_OUT` (46, `0x2E`). The firmware has the routine that sets up a
channel, the SDK's `gpio_output_channle` at `0x01E4370A(pin, source)`: group = source >> 4, source & 0xF
into bits 11:8 of IOMAP CON1 (`0x1E511C`) for CH0 or bits 23:20 and 27:24 of CON3 (`0x1E5124`) for CH1
and CH2, and the pin with PU = PD = 1 and {OUT, DIE} = {0, 0}, {0, 1} or {1, 0}. `luz_inicia`, at the end
of the boot hook, sets TIMER2 up as the SDK's `timer_pwm_init` does (CON = `0x18`: the 24 MHz crystal and
/4; PRD = 240, 25 kHz, above audio; PWM = 60, 25%, with the backlight on; CNT = 0; CON |= 1) and sets up
the channel (23, `0x2E`). Without CON bit 8, which drives the PWM onto TIMER2's fixed pin (PB3, which
is not the backlight's): the SDK does not set it on the channel path either.

**The backlight routine replaced.** With the pin on the channel, OUT selects the channel, and the stock
routine, turning off, would move the pin to CH0. `desvio_luz` hooks into it (8 bytes: `[--sp] = rets;
r1 = 83584`, nothing branches into them): with TIMER2 counting, it writes the mark as stock does and
sets the duty to 60 or 0; before that (the logo's light) it lets stock run.

**CH2 and the UARTs.** The channel routine has only two callers. The cable, at boot (`0x01E55AF4`, the
configuration at `0x01E5FCB6` = {62, 61, 0, 17}), is UART1 on CH1. The generic open (`0x01E6A974`,
through `0x01E4381A`, on the switch to update mode at `0x01E4C096` and at `0x01E54A92`) takes the first
free UART (bit 0 of CON0 at `0x1E2000`, `0x1E2100` and `0x1E2200`, `0x01E6A94C`): UART0 on CH0, UART1
on CH1 and UART2 on CH2. UART0 may come on from the bootloader (`main` tests it at `0x01E53E5C` for its
messages), so CH2 would only be taken with the cable and it busy. `luz_inicia` does not start the PWM
with UART2 on, so as not to take the channel from a UART; if it comes on later, the pin just echoes its
TX while it lasts.

**What only the radio can answer:** whether the backlight dims without flicker at 25 kHz, whether there
is hum on RX or TX, and how it behaves with ABR, SAVE and on the way back from flashing mode. The worst
case is the backlight stuck full (the pin off the channel goes back to an output with OUT = 1) or off
until another version is flashed; none of it touches boot before its hook or the flashing mode.

**Checked at build time:** `4m` checks `desvio_luz` byte by byte with the other 22, and the stack is
stock's at the three roots (the detour weighs 28 B where the backlight is called).

**The BRIGHTNESS item (v61).** The diagnostic worked on the radio: the backlight got dimmer, with no
flicker and no noise on RX or TX. The fixed level became the BRIGHTNESS item of the DISPLAY folder:
100%, 60%, 35%, 20% and 10% (duties 240, 144, 84, 48 and 24 of 240), at `0x9039` of the settings
(`b[0x14BE5]`; out of range, as the factory RESET leaves it, counts as 100%). `luz_ciclo` reads the level;
`luz_inicia` and `b_luz` use it, and `luz_aplica` applies it at once, on the item's set and in
`gancho_ajustes`, with the backlight's mark as it is. `0x9039` is free by the same scan as v59's bytes,
redone by script and validated on the NOISE REDUCTION byte
([section 22](#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59)).

**No PWM at 100% and when off (v62).** With v60 the owner heard noise on a Baofeng right next to it (and
now and then on the radio itself), which stopped with the backlight off: every PWM edge spreads a
little RF. `luz_poe` puts the pin on the channel only with the backlight on below 100% (the channel is
set up once, while PB7's PD is 0); at 100% and when off, the pin leaves the channel and is a plain
output again, with PD at 0, DIE at 1 and OUT, as board init leaves it (`0x01E54844..0x01E54854`), with no
edges at all. TIMER2 keeps counting with no pin. With UART2 on, a dimmed level stays at 100%.

**The fix for the menu's receive indicator (v62).** v59's indicator
([section 22](#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59)) relied on the meter,
but on the radio it never showed: the signal loop only calls the meter in screen modes 0 and 3
(`0x01E46216`, in the signal-level routine), and the end of a reception does not go through it. The
level routine (`0x01E46166`) is called in any mode: the loop has a fast counter (`b[0x14612]`, 0 to 9 on
every pass) and a slow one (`b[0x14614]`, which moves every 10), and on the pass where the fast one is
0 the slow one picks the task (the `tbh` at `0x01E46A38`); 3 and 8 go to it (`0x01E46C7A`), that is,
every 50 passes. `desvio_sinal` hooks its entry (8 bytes, `[--sp] = {rets, r7-r4}; r5 = 83584`; nothing
branches into them): outside the menu, stock; in the menu, instead of it (there it would only read RSSI
and the level kept at `b[0x7031]`), it compares the receive state (`b[0x15367]` = 4) with what the bar
shows, kept in the same `b[0x7031]` (0xFE receiving, 0xFF not), and redraws the bar when they differ.
`le_estado` sets RX in the menu from the same state, so every bar drawn there (battery, padlock)
agrees. In modes 0 and 3 no level (0 to 4) is 0xFE, and leaving the menu redraws the meter as after
stock's 0xFF.

**The end of a reception in the menu (v63).** With v62 the indicator showed and never went away: in the
menu the receive state does not leave 4 when the carrier drops (from state 4 the loop's code reaches no
write of the state; the return to waiting happens inside called routines). The indicator now also
requires the receive amplifier request: `0x01E39E2C(n)` (`PEDE_AMPLI`) keeps one byte per request from
`0x129D2` (1 and 2 the first, 3 and 4 the second, 5 and 6 the third, ...: set and clear, through the
`tbb` at `0x01E39E3A`) and turns the amplifier on with their OR. The receive one is `b[0x129D4]`:
entering reception sets it (`0x01E47E1A`, outside the QT scan) before setting the state to 4, and the
dropping signal clears it (`0x01E47A9E`), neither looking at the screen mode. `RECEBENDO_MENU` = state 4
and that byte set, used by `b_sinal` and `le_estado`.

**The indicator without a mark (v64).** The `-DDIAG_RX` diagnostic showed on the radio that the level
reading is called about once a second after the reception too, and that the state and the amplifier request
go back at once (receiving `E4 A1`, afterwards `E3 A0`). What failed was the mark in `b[0x7031]`: the firmware
resets it on its own (`b[0x7031] = 255` at `0x01E45A70`, called by the loop at `0x01E46F52`), and with it reset
`b_sinal` thought the bar was clear. Now it redraws the bar on every call, in the menu, with no mark; and
`b[0x7031]` is written by the firmware alone.

**The edge test (v66) and LIGHT PWM (v67).** To find what removes the PWM interference on a radio held
close, v66 brought two test items in the CALIBRATION folder. **LIGHT DRIVE** changed the pin's output
strength: PB7's bit in the two registers after port B's PD, `0x1E5058` and `0x1E505C`, the SDK `JL_PORT`'s
HD0 and HD (the first six, OUT to PD, are proven by the stock pin routines, `0x01E001D2` and neighbours;
these two are not). On the radio no combination changed anything in the light, and the item was removed:
either the edge depends on the backlight transistor, or these are not the strength registers. **LIGHT
PWM** changes TIMER2's PRD, and with it the PWM frequency: the edge energy that lands in a VHF/UHF channel
is proportional to it. At 1 kHz the radio held close heard no interference, and since v67 it is the
default. The choice lives in settings byte `0x903B` (`b[0x14BE7]`, free per the same v59 scan: from
`0x14BDF` to `0x14BEB` no stock access other than the block copies, checked on NOISE REDUCTION's
`0x14BDE`), 0 = 1 kHz (PRD 6000), 1 = 5 kHz (1200), 2 = 25 kHz (240) and, since v68, 3 = 240 Hz (25000) and
4 = 580 Hz (10345), which the menu shows in frequency order; out of range means 240 Hz since v69 (1 kHz in v67 and v68).
The owner still heard interference at 1 kHz: no frequency removes it (the energy landing in a channel only
falls with it), and the lower ones were there to compare. At 240 Hz there was no interference and no
flicker, and since v69 it is the default: the factory reset leaves 189 at `0x903B` (the byte of the text
after the `0x01E603C3` table), out of range, and values already saved keep their v68 meaning. Each level's duty goes on the same scale (`duty × PRD / 240`), and power-up, the set and the
settings by cable apply it (`luz_aplica`).

## 24. Morse and APRS (v65)

Two new folders, to send text in a standard any radio understands. The code is in
`firmware/src/mensagem.c`, all of it in the decoders' area (`.livre`), with no `.data` or `.bss`.

| Folder | Item | What it does |
|---|---|---|
| APRS | APRS CALLSIGN | the callsign, up to 6 letters (text editor) |
| APRS | APRS SSID | 0 (none) to 15 |
| APRS | APRS TO | the message's addressee, up to 9 (with the SSID after the `-`); empty = status |
| APRS | APRS MESSAGE | the message, up to 37 (until v111: since v112, the # box on the MESSAGES screen) |
| APRS | APRS SEND | OK sends (an action, no value in the folder; until v111: since v112, the box's OK) |
| APRS | APRS PATH | WIDE1-1, WIDE1-1,WIDE2-1 or NONE |
| APRS | APRS RX | OK listens: the received packets screen, any key leaves (MESSAGES since v112, [below](#the-messages-screen-the-boxes-and-the-return-v112)) |
| MORSE | MORSE MESSAGE | the message, up to 37 |
| MORSE | MORSE SEND | OK sends |
| MORSE | MORSE SPEED | 5 to 40 words per minute (default 15) |
| MORSE | MORSE TONE | 400 to 1200 Hz, in steps of 50 (default 700) |

**Where it is stored.** Two sectors of our own, free in the cable survey (section 3), in the same format as
the others (marker, checksum and the lock of only writing an erased sector or one that is already ours,
`grava_registro`): `0xD4000` "MRS1" (48 B: length, wpm, tone in tens of Hz, the text) and `0xD5000`
"APR1" (64 B: the lengths, the SSID, the path, the message number, the callsign, the addressee and the
text). Zeroed means the default.

### The text editor at 37 characters

The editor is CH-NAME's. The RAM map around the text (`0x14A3A`):

| Address | What it is |
|---|---|
| `b[0x14A35]` / `b[0x14A36]` | length / maximum (the maximum is the same byte as the main screen's digit-entry mode) |
| `b[0x14A37]` | **the cursor**, the insertion position (`0x01E49666`, `0x01E49F24`, `0x01E4D4BA`). The `b[0x12A74]` that v38 called the cursor is the pinyin count |
| `b[0x14A38]` / `b[0x14A39]` | mode (1 ABC, 2 123) / 0xAA marker (the first key replaces the whole text) |
| `0x14A3A..0x14A49` | the stock 16 bytes of text (the clear routine `0x01E3AC52` zeroes `0x14A34..0x14A49`) |
| `0x14A4A..0x14A5F` | the 11 chip registers the spectrum saves on entry (`0x01E4CF9C`) and restores on exit (`0x01E3FF0E`, mode 20 only) |
| `0x14A60..0x14A77` | the SDK flash file system structure (`0x01E12F1C` and neighbours): **never touched** |

Hence 37: the text and its closing zero reach `0x14A5F`. The spectrum copy is safe: the editor only exists
in the menu (mode 1), and the per-mode key dispatch (`0x01E4B988`) sends everything in mode 20 to the
spectrum handler (`0x01E4BFBE`), which does not open the menu; mode 1 is only written by the menu entry
from the main screen. The editor is never open between the spectrum saving and restoring.

The patches (`montar.py`):

- the insertion's fixed 15 limit, `0x01E4A0F0` `02 fc 04 1c` (`if (r2 > 14)`), becomes `02 fc 04 48`
  (`if (r2 > 36)`, the encoding checked by assembling the instruction with JieLi's clang). That path
  (`0x01E4A0CC`) is only called by the editor (`0x01E4A4CA`); CH-NAME and NAME stay limited to 12 by
  their own maximum;
- the three stock copies of the text with `"%15s"` (`0x01E46CCE` and `0x01E476BE`, into `sp+21` in the
  signal loop, with a `_` in the 26th byte; `0x01E48FBA`, into the 28 B `TEXTO` at `0x129B0`) call
  `texto15`: the same result up to 15 letters, and at most 24. Theme B shows none of them;
- the editor's 0 key (the pointer at `0x01E60B60`, the ABC key table) points to `" -/=+@()*#0"`: a space
  on the first press and the SSID's `-`, which no key reached (the `@$%&` and ` =+-_` sequences belong to
  the `:` and `;` keys, which the keypad never produces). The stock sequence was `"()/\*# 0"`;
- the editor drawing (`editor_cena`, `telas.c`) puts what does not fit one line on two, in the medium or
  the small font.

Each text's get fills the editor (zeroing up to the 38th byte, because the insertion does not write the
closing zero), puts the cursor at the end and the 0xAA marker; the set copies `length` letters and leaves
the editor like CH-NAME does (`LIMPA(2)` and `0x01E3C7AA`). OK on the item calls the set without
comparing values (`0x01E49A00`, after the `0x01E38BD4(61, 6)` beep): that is why SEND and RX are
single-option lists.

### Transmitting: the stock state machine

The firmware never transmits with the menu open, and TX is a state machine in the signal loop
(`0x01E4622A`, every 10 ms through the `0x01E4DEA8` `sys_timer`):

| Variable | What it is |
|---|---|
| `b[0x1533C]` | 0 idle, 1 TX, 2 refused (beeping until PTT is released) |
| `b[0x1534A]` | the step: 0 keys up (mutes RX audio, frequency, power, reg 0x30 = 0xC1FE), 1 waits one pass and arms TOT, 2 TOT and PTT (released goes to 3), 3 calls the end (`0x01E44604`), 4 tail and keys down, 8 after TOT |
| `b[0x14950]` / `b[0x14924]` | alarm / beep playing (the PTT press does not transmit with either, `0x01E43F42`) |
| PA12, `[0x1E5004]` bit 12 | the PTT: 0 = pressed (`0x01E47986`) |

The start (`0x01E41022`) closes the menu (`0x01E40768` → `0x01E3C29C`, which saves the settings),
disarms dual watch, checks the allowed band and the busy channel. The end (`0x01E44604`) plays the roger
while still transmitting, with the microphone cut (reg 0x30 = 0xC3FA through `0x01E3FF3E(4)`), and goes back
to receive.

Sending uses that whole machine:

1. SEND only arms: `b[0x14BF0] = 'M'` or `'A'` (byte `0x9044` of the settings; the factory default leaves
   0 in it; up to v110, `0x903A`, `b[0x14BE6]`, which is now the EQ's);
2. **a hook on the PTT-press call** (`0x01E46540`, `call 0x01E43E8A`, on every loop pass): with a send
   armed, no beep playing (OK's own), no TX, no alarm and PTT released, it sets "on air" (`'m'`/`'a'`)
   and calls the TX start like the PTT press does (`0x01E39EE4`, `0x01E3951C`, `0x01E41022`); the stock
   PTT press comes last, as a jump. With PTT pressed or TX idle (refused), "on air" is undone;
3. with PTT not pressed, step 2 goes straight to 3, and the **hook on the end call** (`0x01E46D8C`, the
   only one step 3 makes) plays the content in the roger's place: the same setup and teardown as the
   BEEP roger (`0x01E43AFE(1)`, `0x01E3FF3E(4)`, `0x01E39DEA(1)`; `0x01E39E2C(10)`, `TOM(0, 0)`,
   `0x01E43AFE(0)`, `0x01E39DEA(0)`), tone 2 off (reg 0x70 = 0xE000), and the stock end with the roger
   zeroed around the call (the end does not save the settings).

Power-on and the settings that arrive by cable or by the factory reset zero `b[0x14BF0]`: nothing
transmits on its own. Before the content, the hook waits for the keys to be released (the OK that armed
it may still be held).

**Watchdog.** 4096 ms (power-on, `0x01E53BF4`: index 12 of the `0x01E5F1B4` table), cleared by the
interface on every pass (`0x01E4B41A`), by `janela()`, by the long waits and by the roger itself
(`0x01E44634`). While the content plays the interface does not run: our code calls `0x01E37E76` before
each Morse character and element and around the APRS packet.

**Stopping midway.** PTT or any key: the `0x01E43D50()` scan (255 = none) followed by
`0x01E43CF4(60)`, as the loop does. After a key, it waits for the release: the loop did not run while it
went down and, back, would see it as a new key (EXIT would become A/B on the main screen).

### Morse

Through the tone generator, like the roger: `TOM(f, 0)` on and `TOM(0, 0)` off, in FM (MCW). The unit is
1200/wpm ms (the word PARIS): dot 1, dash 3, 1 between elements, 3 between letters and 7 between words,
through `ESPERA_2MS`. The table has the 53 ITU characters from `!` to `Z` (one byte each: a marker and one
bit per element), generated and checked back by script; the ones with no code (`# % * < >`) become a
space. A tone known only at run time uses the integer formula Hz × 330382 / 32000 (= × 10.32444, the
roger's).

### APRS: the packet and the AFSK

**The packet** is APRS's AX.25 UI frame: destination `APZBJ8` (APZ = experimental software), the source
with its SSID, the path, control `0x03`, PID `0xF0`, the information field and the FCS (X.25 CRC-16:
reflected polynomial 0x8408, starts at 0xFFFF, inverted, low byte first). The field is the message
`:ADDRESSEE:text{id` (the addressee in 9 columns, the number from 1 to 99 for the other side to
acknowledge) or, with no addressee, the status `>text`.

**The AFSK.** The chip's FSK modem only does fixed pairs (FFSK 1200/1800 and 1200/2400; reg 0x72 is the bit
rate; on the UV-K5 1200/1800 was measured with an SDR), and APRS is Bell 202, **1200/2200 Hz**. So the AFSK
came from the tone generator (up to v85; since v88, through the microphone: [below](#transmitting-through-the-microphone-v86-to-v88)): on each 0 bit the frequency of tone 1 (reg 0x71) switches between 1200 and
2200 Hz (NRZI), with bit stuffing after five 1s, 40 opening flags (270 ms) and 3 closing ones. Before the flags, since
v69, there is 0.5 s of unmodulated carrier, so the receiver (battery saving, slow squelch) opens before
the packet. Each bit's
time (833.3 µs) comes from the clock: `b[0x14810]` counts milliseconds, 2 at a time on the TIMER1 tick,
and the TIMER1 counter (`0x1E0504`, from 0 to the PRD at `0x1E0508`) is the fraction of the tick, the
`0x01E4F888` formula. The target moves 833, 833 and 834 µs (2500 every 3 bits, with no accumulated
error) and wraps around 32 bits together with the clock.

**Checked on the PC** (`tests/teste_mensagem.py`, with zig): `mensagem.c` compiles with the chip and the
clock mocked (the clock crosses the 32-bit wrap in the middle of the packet); the frame matches an
independent builder; the tone switches become phase-continuous audio, and an independent demodulator
(correlation at 1200 and 2200 Hz, clock from the transitions, NRZI, destuffing, FCS) finds the right
frame, with every switch less than 10 µs off the 833.3 µs grid; the HDLC decoder finds only the good
frames in both polarities, with noise between them, one with a wrong bit and one aborted; and the Morse
comes back the same at 12 and 20 wpm. The audio is left at `firmware/build/aprs.wav`.

### APRS: receiving

We did not find the received audio on any of the processor's ADCs (the slow ADC at `0x1E3100` only reads
the battery), so receiving uses the chip's modem in raw capture, like the stock TONE1200 roger and TA1JS
on the UV-K5: reg 0x58 = 0x3FC3 (FFSK 1200/1800), 0x72 = 0x3065 (1200 bps), 0x70 = 0x00E0, a 4-byte sync =
four NRZI flags (0x5A = 0x5B = 0xFEFE), no chip CRC (0x5C = 0xAA30), a 2048-byte frame (0x5D = 0xFFE0),
almost full at 4 words (0x5E = 0x0204), sync, almost-full and end interrupts (0x3F = 0x3002), and
0x59 = 0x4008 / 0x1008 to clear and start. The loop checks the interrupt request (reg 0x0C bit 0) every
2 ms, clears and reads 0x02, and on each almost-full reads 4 words from 0x5F (the RX FIFO holds 8, 107 ms).
The bits go to `hdlc_bit`, the word's low byte first and each byte's top bit first (the chip's TX order
that TA1JS used with aprs.fi decoding). On sync, the decoder starts already "inside" a flag, with the line
level of the polarity the chip saw (reg 0x0B bit 7). A frame with a good FCS, or 2.5 s with nothing after
the sync, rearms the capture.

The loop belongs to the item's set, with the menu open: the signal loop does not run, so dual watch is
disarmed first (`0x01E3FDE4`, which goes back to the side in focus), the watchdog is cleared here,
registers 0x3F, 0x70 and 0x72 are read first and restored at the end, and any key leaves. The screen
(`tela_aprs`, `telas.c`) shows the 2 newest frames on two lines each, a message to my callsign in amber
(without the `{id`), and how many have arrived.

**What only the radio can prove:** whether the chip's FFSK 1200/1800 demodulator tells the 2200 Hz space
from the mark (on the UV-K5 there are reports both ways: TA1JS decoded a TH-D75; another project found no
frame with a good FCS); whether switching reg 0x71 mid-tone is phase continuous; the AFSK deviation with the
roger's gain; and how long one chip write takes.

### APRS: receiving in v70

On the radio, the FFSK 1200/1800 mode decoded a real beacon (the PY2ARS-14 digipeater, of the APRS-SP
network), but little of the channel's traffic. v70 goes after the causes on our side:

- **Frames of any length.** Up to v69 the decoder kept the whole frame to check the FCS and dropped what
  did not fit the 128 B buffer: digipeater beacons with a comment and already repeated frames go past
  that. Now the FCS is computed byte by byte as the frame comes in, and only the first 128 bytes are
  kept, for the screen.
- **Error correction, like Direwolf's FIX_BITS.** A frame kept whole with a bad FCS goes through a search
  for one wrong bit or two adjacent ones (one wrong tone on the air becomes two wrong bits in a row after
  NRZI), using the CRC's linearity: the remaining register differs from the right one (`0xF0B8`) by the
  error's effect, and that of one bit at position p is the CRC step applied (total − p) times to a 1, one
  step per position, without redoing the CRC. The fix only counts if the frame looks like APRS (addresses
  of letters and digits, 2 to 10 of them, control 0x03, PID 0xF0): with ~2000 tries, one in 30 would hit
  the CRC by chance.
- **Counters on the screen:** the syncs the modem found, the frames with a bad FCS (BAD) and the fixed
  ones (FIX), to see where the traffic is lost.
- **Four modem modes on the # key**, to compare with real traffic: 1 `0x3FC3`, 2 the wide RX band
  (`0x3FC9`, bits 3:1 = 100), 3 FFSK 1200/2400 (`0x33C9`) and 4 RX gain 0 (`0x3CC3`). Switching zeroes the
  counters.
- **The receiver woken up** (`0x01E39EE4`) on entry: the loop keeps battery saving from running.
- **A readable screen** (`aprs_texto`): an uncompressed position (`!`, `=`, `/` and `@`, these with the
  time) in degrees and minutes with the symbol by name (DIGI, GATE, CAR, HOME, WX…); a message to someone
  else as `SOURCE>ADDRESSEE: text`, one to me as `SOURCE> text`, and an acknowledgement as `ACK n`. The
  rest as it came, up to 48 characters, broken at a space.
- **The history in flash**, in sector `0xD6000` ("HST1"): up to 63 records of 64 B (the text and the
  colour), written without erasing until the sector fills up; full, it is erased and starts over. It is
  only used if erased or already ours. The arrows move through it, two at a time.

For the stack, the loop calls the screen directly, with no routine in between, and the screen cuts the
lines in the record itself (a zero for a moment at the break) instead of copying them: 732 B at the call
point, out of 740.

**Holding EXIT in the editor (v70).** In the text editor, EXIT deletes the last letter (`0x01E4D486`,
only reached by EXIT while editing text, from `0x01E4C7B4`). The hook in place of its first call (the MENU
EXIT TIME reload, `0x01E484F8`) waits while EXIT stays pressed: past ~0.6 s it sets the cursor
(`b[0x14A37]`) to 0, and the rest of the stock routine, which with the cursor at the start leaves editing
without saving (`0x01E4D4F4`), does the rest. Released earlier, it deletes the letter, as always. It
applies to every text editor. (On the radio it did not work: EXIT reaches that routine already released.
See "Holding EXIT, for real (v72)".)

### APRS: the preamble polarity (v71)

**What v70 showed on the radio.** Mode 1 decoded the digipeater's beacon and packets from an igate, always
from the same stations, and on ~95% of the channel's packets no counter moved at all: neither SYNC nor BAD.
Mode 2 (wide band) gave syncs and no frames; 3 (1200/2400 with the wide band) and 4 (gain 0) heard nothing.
WAVs played into a Baofeng, with the phone speaker against the microphone, told why: with the 2200 Hz tone
from −9 to +9 dB of the 1200 Hz one, none synced; with two types alternating, the same frame with the
preamble resting on 2200 Hz (type A) and on 1200 Hz (type B), B synced all five times and A never did.

**The cause.** In an NRZI flag one tone rests for 7 bits and the other shows up for 1, and which is which
depends on the transmitter's NRZI state when it starts. The chip only syncs on the pattern in `0x5A`/`0x5B`:
with `FE FE`, only on flags resting on mark. The negative sync, which bit 7 of `0x0B` signals in
OneOfEleven's MDC1200, did not happen on any type A frame.

**v71:**

- **Both polarities.** While waiting, the loop switches every 50 ms between `FE FE` and `01 01` (resting on
  space), with the 2-byte sync (`0x59` = `0x4000`/`0x1000`, bit 3 at 0) to fit the window with room to
  spare. Seven equal line bits only exist in flags (stuffing breaks them up inside the frame), so neither
  pattern shows up in the middle of one. The starting line level comes from the armed polarity
  (`pol ^ 0x0B bit 7`).
- **Capture goes on after the sync.** The chip hands over the raw bits of its whole frame, 2048 bytes
  (13.6 s), and `hdlc_bit` finds the flags of the following frames by itself, of either polarity. The loop
  no longer re-arms after a good frame or 2.5 s after the sync: only at the end of the chip's frame (`0x02`
  bit 13), or if the FIFO stops coming for 300 ms. All 4 words of each notice are read, even after a frame
  is found, so the FIFO does not fill up.
- **The counters** split the syncs of the two polarities (`SYNC mark/space`).
- **The modes**, each changing one thing only from 1: 1 `0x3FC3`; 2 FFSK 1200/2400 with mode 1's band
  (`0x33C3`); 3 and 4 the same without RX de-emphasis, bit 8 of `0x2B` (per the UV-K5 community's BK4819
  documentation; the stock firmware only writes 0 to it, at `0x01E440BE`, and the screen restores it on
  exit). De-emphasis takes about 5 dB off 2200 Hz relative to 1200 Hz.
- **Third-party frames** (`}` at the start of the info, what an igate brings from the internet): the screen
  shows the inner station and its info (position, message) instead of the raw header.
- **Where it listens.** At the top, in place of "APRS RX", the side in focus as its MDF asks (name,
  frequency or number; on VFO, the frequency), read from RAM like the main screen (`0x14DC4`, `0x14B79`,
  `0x14B86`, `0x15E0C`), without the `le_estado` chain, which would not fit the stack. With C on side B
  (TRIPLE), the format follows MDF-B.
- **Holding EXIT (~0.6 s) clears the history** and stays on the screen: sector `0xD6000` is erased and gets
  its marker again (the same routine as a full history), only if the sector is ours. A short EXIT leaves,
  as before.

The loop's stack went down to 728 B at the call point, out of 740.

### Holding EXIT, for real (v72)

**What v71 showed.** Reception started decoding about half the packets in mode 1, and nearly all the rest
went to BAD (the frame arrives whole, with wrong bits). Mode 3 (without de-emphasis) behaved like 1, and 4
like 2 (1200/2400, worse): bit 8 of `0x2B` changes nothing visible. And holding EXIT in the editor (v70) did
not leave: while held nothing happened, and on release it deleted the letter.

**The stock key machine** (the signal loop, every 10 ms) reads the key at `0x01E46280`, only accepts the
same one on three reads in a row, and counts its rounds in `b[0x14680]` (the previous one is kept in
`b[0x7030]`). Outside TX (`b[0x1533C]` other than 1), pressing sends nothing (`0x01E46372`, the table by
event type); at 100 rounds (1 s) it sends the key's long code (`0x01E6037B` + the raw code: 35 for EXIT) and
sets `b[0x146F4]`; release sends the short press (the code from `0x01E60369`, 18 for EXIT), unless the long
mark is set. In other words: the editor's EXIT runs when the key has already been released, and v70's hook
in that routine (`0x01E4D486`) never saw it held. It is gone, and the call is the stock one again.

**v72** replaces the loop's key read (`0x01E46280`, `call 0x01E43D50`) with `gancho_teclas`: with EXIT on
its 60th round (0.6 s) in the text editor (`b[0x14C00]` = 7 and `b[0x14BF9]` = 1, as screen B recognises
it), it sets the cursor (`b[0x14A37]`) to 0 and starts returning "no key". The stock code sees EXIT
released after three reads, sends the short press, and the editor's EXIT routine, with the cursor at the
start, leaves without saving (`0x01E4D4F4`), with the key still held. While EXIT stays held the read keeps
returning "no key", otherwise the real release would become another EXIT and go up the menu. The mark for
this lives in settings byte `0x9045` (`b[0x14BF1]`; up to v110, `0x903C`, `b[0x14BE8]`, which is now the
EQ's): the stock disassembly has no access to it, neither through the `0x14680` base (offset 1393 is never
loaded) nor by address. A value left in it is cleared on the first read without EXIT.

On the APRS RX screen, which reads the keys itself, holding EXIT already cleared the history at 0.6 s, but
the screen was only redrawn after release: the loop now redraws before waiting for the key to be released,
which also applies to the arrows and `#`. The loop's stack is at 740 B at the call point, out of 740.

### The modem gain: CALIBRATION > MODEM GAIN (v73)

The chip's FSK modem input gain is bits 9:8 of `0x58`: 4 levels, with no public scale (the UV-K5
documentation only names it). The stock firmware uses 3 (the roger TONE1200's `0x3FC3`); 0 (v70's mode 4)
heard nothing. With 2200 Hz outside what the modem expects, too strong a signal can saturate the input.

In v73 it becomes an item of the CALIBRATION folder, **MODEM GAIN**: OFF, LOW, MEDIUM (MID since v82) and HIGH (0 to 3),
stored in settings byte `0x903D` (`b[0x14BE9]`, free per the v59 scan) as `0xA0` + the gain. Any other value
means HIGH, the stock one: that is the case of a radio that never changed the item, and of the stock RESET,
which puts in the byte whatever follows the `0x01E603C3` table (198 today). APRS RX starts with the chosen
gain, and `#` changes it there only, to compare (at the top of the screen, in place of v71's M1 to M4, the
gain's name); on leaving, the next entry goes back to the CALIBRATION one.

The gain only exists with the modem on, and only APRS RX uses it for receiving: the modem's only stock use
is the roger TONE1200 (`0x01E44676..0x01E44790`), which only transmits, programs `0x58` (`0x3FC3`), `0x59`,
`0x5A..0x5D`, `0x3F`, `0x70` and `0x72` every time, and at the end leaves `0x58` at 0, the modem off. Leaving
APRS RX writes the same 0 to `0x58` and, since v73, also restores `0x5E` (the FIFO thresholds), which the
stock firmware never writes and RX used to change without restoring. Voice reception does not go through
the modem.

With the item, the RX loop reached 744 B at the call point, out of 740: the start of the frame kept for the
screen went from 128 to 120 bytes (the FCS is still checked over the whole frame, and the screen uses up to
48 characters), and the stack is at 736 B.

### v74: the whole text, no bit left behind, and the audit

**No bit left behind.** From v71 to v73, when a frame closed correctly, reading stopped in the middle of the
FIFO's 4-word block: up to 63 bits after it were thrown away. An igate or digipeater that sends several
frames in one transmission, separated by one to three flags, lost the start of the next one. Now the good
frame becomes text and goes to the history right there (`guarda`, called inside the 64-bit loop, before the
next frame takes over `q`), and the bits go on. The screen, which took all 4 strips at once after each frame,
now goes one 32-line strip per loop round, between modem reads (`pede`): the FIFO never waits for more than
one strip.

**The whole text.** The frame as text goes up to 120 characters (`TEXTO_MAX`; it was 48, what fit in two
lines), and the history moved to 128 B records in sectors `0xD6000` and `0xD7000` (the data chip map gives
both as free), with the "HST2" marker: still 63 records. The v70 to v73 history ("HST1", 64 B records) is
erased on the first entry. The screen no longer keeps the texts on the stack: it reads each line from flash
when drawing (`aprs_linhas`, 25 bytes at a time), which freed the stack for a 160 B `q`. In the list each
frame has two lines, and the second ends in `>` when the text goes on; **OK** opens the top one whole, in up
to 6 lines, the arrows keep moving with it open, and OK or a short EXIT go back to the list. Letters from
U+00C0 to U+00FF (UTF-8 `0xC3 xx`) show without the accent, and °, º and ª as o, o and a.

**The screen.** The top frame, the one whose position is at the top, sits on the gain chip's background,
and the counters and keys on the top bar's background. The footer lists the keys: `#:GAIN OK:OPEN HOLD
EXIT:CLR` (open, `OK:BACK`).

**The audit.** An independent review of the APRS code (the code and the measured facts, without the
author's conclusions; fuzzing of the text conversion and the decoder, simulation of tone errors and noise)
found no critical bug and confirmed the FCS, the addresses, the formats, the AFSK timing, HDLC and memory
safety. Into v74 went:

- **The microphone went on air** during the 0.5 s of silent carrier before APRS (and while the SEND's OK
  stayed pressed): `AUDIO_TX(4)` (reg 0x30 = 0xC3FA) came after the waits. It now comes right at the start
  of `gancho_fim_tx`.
- **Our TX preamble rested on 2200 Hz**, the polarity a BK4819's sync does not catch (v71's "type A"): the
  AFSK started on mark, and the flag's first 0 bit switched it right away. It now starts on space, and the
  flags rest on 1200 Hz. Direwolf and TNCs do not care; a UV-K5 or an older BJ-8300 now sync.
- **The correction accepted ~1% of wrong frames** (with 2 or more errors the search hits the CRC by chance,
  and only the header was checked). The single-bit search is gone: CRC-CCITT has the (x+1) factor, so the
  syndrome of an even-weight error, which every wrong tone is, has even parity, and a single bit's has odd
  parity; they never matched, and it only accepted false positives. The fix now also checks the info (0x1C
  and up, CR and LF, like Direwolf's sanity check) and is undone when it fails. In the test, 40 frames with
  two wrong tones: none accepted.
- **BAD counts what it should:** only frames with an APRS header (`cabecalho_aprs`), aligned or not. Before,
  the noise after a packet counted, and a real frame thrown out of alignment by an error vanished uncounted.
  An AX.25 frame of another protocol (control other than UI or PID other than 0xF0) no longer reaches the
  screen.
- **In the text conversion:** "ack" is only an acknowledgement with a 1 to 5 character id and nothing after
  it ("ackermann" is not); the symbol only shows by name in the primary table (`/`); the hemisphere letter is
  checked; and a control character or one above 0x7E in the addressee, the third-party callsign or the
  symbol becomes a dot.
- The footer buffer went from 16 to 18 B ("SYNC 65535/65535" and the 0), and the PC test deletes its temp
  folder (1.4 MB every run).

**The next phase** (audit findings that change behaviour; done in v75, below):

- **automatic ack** for a message addressed to me (the sender repeats until it gets one), and the same id
  when resending the same message (today each SEND changes the id, and the other side sees it as new);
- **ring history**, one sector at a time, without erasing all 63 when it fills up, and **without the
  copies** of the same packet heard direct and through digipeaters (a digest of the text in the record's
  spare bytes);
- **reading the modem during key waits** (the full redraw after a key, the held-EXIT wait, the key
  release) and **erasing flash outside the bit loop** (the full history's two sectors are erased in the
  middle of a burst);
- on send, **turning off scramble and the subtone** (scramble uses the same reg 0x71 as the AFSK) and
  **refusing an invalid callsign** (with `-`, space or `/`, which key 0 gives);
- checking who owns `0xD7000` before erasing it, and writing the record's "used" byte last (power loss in
  the middle);
- uppercasing the callsign and addressee when saving (the editor only has ABC and 123, but RX compares
  letter by letter);
- PC tests for the RX loop, the history and the screen, which today only run on the radio.

### v75: the audit's second phase, the ack and the keys

Everything the audit left for the next phase went into v75, together with the owner's requests for the RX
screen.

**Automatic ack.** A message to me with a number (`{id`) arms the ack: the text in `aprs_texto` returns the
number (up to 5, without the `}` of an embedded reply, and found even when the text runs past the screen
limit), the history record keeps the source in 9 columns and the number, settings byte `0x903E`
(`b[0x14BEA]`, free per the v59 scan) keeps which record it is, and the send state goes to `'K'`. The loop
leaves the screen by itself, because the firmware never transmits with the menu open: the signal loop's
next round (`gancho_ida_ptt`) starts TX, which closes the menu, and `gancho_fim_tx` sends
`:SOURCE   :ackNUMBER`, with my callsign and the menu's path, after the 0.5 s of silent carrier. Every copy
of the message is acknowledged, since the previous ack may not have arrived. SEND no longer changes the
number: it only moves when the addressee or the text change (`aprs_guarda_texto`), and sending the same
message again repeats it.

**Sending.** The callsign and the addressee are saved in uppercase (the editor has an abc mode) and only
with letters, digits and, in the addressee, the SSID's `-`. During the content, scramble (bit 1 of `0x31`)
and the subtone (bit 15 of `0x51`, which the stock firmware turns on with the level at `0x01E441BE` and off
with 0) are off, and come back before the stock end: scramble uses the same `0x71` as the tone.

**The ring history** ("HST3"). Each sector (`0xD6000` and `0xD7000`) has its own header, the marker and a
generation, a byte that moves on with every new sector, and 31 records of 128 B. When the receiving sector
fills up, the other one (the oldest) is erased and starts over with the next generation: the last 31 to 62
always stay. The sector that needs erasing is erased with capture stopped, outside the bits
(`hist_prepara`), and only as a last resort, if a burst does not allow it, inside the write. The record keeps
the text (up to 104 characters), the colour, the ack's source and number and the arrival time
(`TIQUE_MS`), and the "used" byte is written last: a power loss in the middle leaves an occupied slot
without "used", which the screen skips. A copy of the same text from the same station (with the same
number) arriving within 30 s, the one heard direct and through digipeaters, does not go in again.
`0xD7000` is only used erased or ours; with something else in either sector, nothing is written. v74's
"HST2" and v70 to v73's "HST1" are erased on the first entry.

**The loop no longer stops.** Keys are read without waiting for release (a held key only counts again once
released), held EXIT is timed inside the loop (a short press counts on release) and the redraw after a key
goes through the strips, between modem reads. The loop's stack is at 736 B at the call point: to fit, the
frame buffer went from 160 to 136 B, the four registers restored on exit fit in two variables and the copy
comparison reads 12 bytes at a time.

**The screen.** `*` turns the backlight off (`0x01E394D6(0)`, which v60's detour serves through the PWM)
and the loop keeps receiving; the next key only turns it back on. A held arrow repeats (after 0.8 s, every
0.15 s), and the history wraps around at both ends. The footer got its own background, the meter's unlit
segments one (the top bar's came out almost black on the LCD), with white text and `*:OFF`.

**The loop test on the PC** (`tests/teste_rx.py`). `mensagem.c` compiles whole with `TESTE_RX`, and
`tests/teste_rx.h` imitates the BK4819 modem as mapped (it only syncs on the `0x5A` pattern, hands raw bits
through an 8-word FIFO with a notice at 4 and counts the words that did not fit), the flash, the keys, the
backlight and the screen, which spends 15 ms per strip. It checks frames separated by a single flag (the v71
to v73 bug), both polarities, copies, the ack and its frame, the ring and the sector switch, the old history
conversion, the foreign sector left untouched, the FIFO without overflow and the keys. Noise before a packet
sometimes gives a sync by chance, which opens a 13.6 s capture: that happens on the radio too, and it does
no harm.

**The CHIRP driver** shows MODEM GAIN (`0x903D`, past the base class settings struct, read and written as a
raw byte), after Light PWM.

### v76: the APRS formats decoded, and V3.0T

`aprs_texto` now decodes the formats that used to arrive unreadable, at the owner's request, always in
local units (km/h, metres, degrees Celsius, course in degrees):

- **Mic-E** (`` ` `` and `'`), used by Kenwood and Yaesu radios and many trackers: the latitude, the
  hemispheres, the longitude's 100° offset and the message come in the 6 destination characters; the
  longitude, speed, course and symbol, in the next 8 bytes; then the radio type and the `xxx}` altitude in
  base 91. A standard message shows by name (EN ROUTE, IN SERVICE, OFF DUTY, EMERGENCY...), and a custom one
  (A-K) is left out. Mic-E arriving through an igate is decoded from the inner header's text destination.
- **Compressed position** (`/YYYYXXXX$csT`, base 91): latitude and longitude, and the course and speed in
  `cs` (course in 4-degree steps, speed 1.08^s − 1 knots). With bits 4:3 of `T` at 2, `cs` is the
  altitude, which is left out.
- **After the symbol** of a plain position: course and speed (`ddd/sss`), and a digipeater's PHG
  (`PHGphgd`: p² W, 10 × 2^h feet in metres, g dB).
- **In the comment:** the `/A=feet` altitude in metres, and the extra precision `!wXY!` (DAO) is dropped.
- **Weather:** a station with the `_` symbol and the positionless report (`_MMDDHHMM`): temperature,
  humidity, pressure and wind.
- **Object** (`;`) and **item** (`)`): "OBJ NAME" or "ITEM NAME" and their position.

The compressed position maths fits in 32 bits: the whole degrees come from `y / 380926` (or `x / 190463`),
and the remainder times 6000 is below 2^32. `decimal`, which was recursive, became `numero`, without
recursion.

**APRS DECODE** (the APRS folder, which now has 8 items): OFF shows the info as it came, to check it, and
applies to frames arriving after the change. In settings byte `0x903F` (`b[0x14BEB]`, free per the v59
scan): OFF only with `0xB1`; the stock RESET leaves 229, which means ON.

**The stack.** Decoding, done inside `guarda` on top of the 128 B record, took the loop to 848 B, out of
740. The record being built moved to video memory (`0x10190`, the screen's 160×32 strip), which the stock
firmware already borrows as scratch when rewriting a channel: `guarda` runs between one strip and the next,
and the screen is redrawn whole after a new frame. It is at 720 B.

**The version** shown by the VERSION item is now V3.0T (the `V0.12` text at `0x01E5FD10`, in `montar.py`).

### The modem modes on the 0 key (v77, experimental)

**What v75 showed.** With the gains compared on air, MEDIUM was the best and the others worse; even with
it, SYNC and BAD exceed 70% of the packets, and most of what is heard on another radio never becomes a
frame. That is the modem's limit: on receive, 0x58 only picks between fixed pairs, and no register sets the
tone (0x72 is the bit rate). On transmit the tone generator gets around it (0x71 switches between 1200 and
2200 Hz on every bit); on receive there is no shortcut.

**The 0x58 fields**, from the comments of the BK4819 driver in the UV-K5 firmware (OneOfEleven's, in
`BK4819_enable_mdc1200_rx`): 15:13 the TX mode (1 = FFSK 1200/1800, 3 = 1200/2400, 5 = NOAA SAME); 12:10 the
RX mode (7 = FFSK 1200/1800, 4 = FFSK 1200/2400, 0 = direct FSK and NOAA SAME; 1-3 and 5-6 undocumented);
9:8 the gain; 7:6 undocumented; 5:4 the preamble type; 3:1 the RX band (1 = 1200/1800, 2 = NOAA SAME, 4 =
FSK 2400 and 1200/2400; 3 and 5-7 undocumented); 0 the modem on. By them, v70's "wide band" (`0x3FC9`) is
band 4, the 1200/2400 one, and v70's mode 3 (`0x33C9`) was 1200/2400 with its own band: the matched pair,
which heard nothing.

**v77** puts on the APRS RX 0 key what has not been tested yet, each changing a single thing from the
previous mode (1), with the gain chosen on `#`. On the top bar, next to the gain, the `M1` to `M10` tag;
switching zeroes the counters, and each entry starts on M1.

| Mode | 0x58 without the gain | What changes from M1 |
|---|---|---|
| M1 | `0x3CC3` | nothing: the previous one (RX 7, band 1, bits 7:6 = 3) |
| M2 | `0x3C03` | bits 7:6 at 0, like OneOfEleven's MDC1200 receiver |
| M3 | `0x3CC5` | band 2 (the NOAA SAME one) |
| M4 | `0x3CC7` | band 3 (undocumented) |
| M5 | `0x20C5` | the NOAA SAME path: RX 0 with band 2 |
| M6 to M10 | `0x24C3`, `0x28C3`, `0x2CC3`, `0x34C3`, `0x38C3` | RX mode 1, 2, 3, 5 and 6 (undocumented) |

It is an experiment: there is nothing to prove in the disassembly (the stock firmware only uses `0x3FC3`, in
the TONE1200 roger), and only the air shows what each mode does. An undocumented value in 0x58 only touches
the modem; leaving writes 0 to it, as before. Code 13 is the 0 key: in the key table (`0x01E60369`) the last
column of the matrix is `*` (9), 0 (13) and `#` (17), and the long code of 13 is 33, the action of holding
0 (the voltage box). Up to v76 it left the screen, like the other keys without a function.

**The stack.** Computing the next mode inside the loop took its frame from 256 to 268 B (the item's stack
to 732 B, out of 740), even with the 0x58 write in a separate routine: it is the loop's register
allocation. The maths and the write together in a routine that takes the key (`modem_58`) bring it back
to 720 B.

**Checked on the PC:** `teste_rx.py` presses 0 eleven times and `#` once, and checks each value written to
0x58 against the register built field by field.

### The v77 result and the on-air recordings (v78)

**The v77 modes**, tested on air with the gain at MEDIUM: none decoded more than M1, and they were removed
in v78 (the 0 key leaves the screen again, like the other keys without a function). The register stays at
the previous `0x3CC3`, with the gain from `#`.

**Four recordings** of packets on the channel, made by the owner with a phone near the speaker (HE-AAC at
48 kb/s, 0.9 to 1.2 s of signal each), went through a demodulator written for them (a 700 to 2800 Hz
filter, correlation at 1200 and 2200 Hz over a one-bit window, 13 twist compensations from −12 to +12 dB,
a PLL clock, NRZI, destuffing and FCS), checked first on our TX's WAV (`firmware/build/aprs.wav`), where it
finds the frame and the callsigns. In all four, no frame with a good FCS; 3 to 7 flags in a row show up,
and what follows does not form a callsign. The power between 1000 and 2400 Hz is only ~10 dB above that
between 2800 and 3800 Hz (19 dB in the clean WAV), with no clipping: a lot of hiss. Through the acoustic
path there is no telling what already arrives bad over the air from what the speaker, the microphone and
the phone's compression spoil.

**The next step** is to measure the signal without the acoustic path: the radio's audio by cable (the
earphone output) into an audio input, or an APRS decoder on the phone listening to the speaker (APRSdroid
has an "AFSK via microphone" mode). If a software decoder gets most of what is heard, the limit is the
chip's modem, and it is worth looking for the received audio on a JieLi input to demodulate in software;
if not even it does, the signals arrive weak, and no firmware will recover them.

### APRSdroid, Direwolf and the transmission (v84, experimental)

**Receiving.** With APRSdroid (the APK from its site, on the "AFSK via Speaker/Mic" protocol) listening to
the speaker, the owner counted all the channel's traffic through a Baofeng's next to it, and about 5% through
the Bajeton's, also with the two radios' antennas swapped. But Direwolf (`atest`) decoded, without any fix, a
packet recorded from the Bajeton's speaker with the antenna swapped: the signal arrives fine, and what brings
APRSdroid down there is the acoustic path (the speaker, the volume and where the phone sits). The limit of
the radio's APRS RX is still the chip's modem, which has no 1200/2200 Hz pair.

**A trap in the comparison.** The first measurement put the packet's 2200 Hz 5 dB above 1200 Hz on the
Bajeton's speaker and 2 to 4 dB below on the Baofeng's, which looked like a receiver without de-emphasis.
They were different stations, and the balance between the two tones belongs to each transmitter; on the
radio, the stock de-emphasis is on ([section 25](#the-de-emphasis-v85)).

**Transmitting.** Direwolf reads `firmware/build/aprs.wav` (the frame from `mensagem.c`, made on the PC): the
encoding is right. On the air, none of our packets, heard by the Baofeng next to it, was decoded by
APRSdroid, which decoded the other stations through the same path. In a recording, the tone frequencies and
the 1200 bps check out, but the lone 2200 Hz bit of each preamble flag only reaches about 1700 to 1800 Hz on
the discriminator (on the other stations it reaches 2200), and about half do not even pass the midpoint: the
decoder reads them as mark. v84, experimental and not released, used one variant per send, with " T1" to
" T6" at the end of the text: T1 as before (tone 1's gain in `0x70` at 96 of 127, the roger's); T2 and T3 a
weaker tone (64 and 40); T4 TX low-pass 2 (bits 8:6 of `0x43`, 0 from the factory) at 6, the wide one in the
UV-K5 community firmwares; T5 64, the 6 and TX low-pass 1 off (bit 1 of `0x2B`); and T6 the gain switched
with the tone, 52 at 1200 Hz and 96 at 2200 Hz (+5.3 dB, the 750 µs pre-emphasis). Over many sends,
APRSdroid read none of them, and they were removed in v85: transmitting is back to v83's.

### Transmitting through the microphone (v86 to v88)

Since v88, APRS goes out like it would from a sound-card TNC. The microphone goes into the JieLi's ADC, and
each block of 256 samples at 16 kHz goes to the DAC (`0x01E41BA0` → `0x01E321F8`, or, with NR, through the
`aec` task, `0x01E41BE8`) and from there to the BK4819's microphone input. Opening the microphone
(`0x01E41CBA`) hands the audio interrupt the address of `0x01E41C06`, which takes each block to the DAC or to
NR, in an `r0 = imm32` at `0x01E41CEC`; the value (the last 4 bytes, at `0x01E41CEE`) is now `gancho_mic`'s.
Outside a send it goes on to `0x01E41C06`; during a send (`ESTADO_MSG` at `'D'`), it puts the AFSK in place
of the samples and calls `0x01E41BA0` directly, skipping NR (that routine duplicates the block into L/R
when the output is stereo).

**The AFSK** (`dac_prepara` and `dac_bloco`, in `mensagem.c`): the frame becomes line bits (NRZI and bit
stuffing, as in `afsk_manda`: a reference bit on space, the flags resting on mark and the last bit whole),
and each sample advances a 32-bit phase accumulator by the 1200 or 2200 Hz step at 16 kHz, on a 64-point
sine at −12 dB from full scale; each bit has 13, 13 and 14 samples (40 every 3 bits), and the phase is
continuous by construction. The state (the accumulator, the current bit and up to 1280 line bits) lives in
video memory (`0x10190`), like the APRS RX record (v76): while the content plays, the interface does not
run. The send waits for the last bit with a deadline (if the blocks never come, TX ends on its own) plus
120 ms of silence for the DAC to drain. On the PC, `teste_mensagem.py` (2b) demodulates the samples, checks
the phase and writes `firmware/build/aprs_dac.wav`, which Direwolf decodes.

**What the tests showed.** In v86, SEND gave only a silent carrier. v87, a diagnostic, replaced the PTT
voice with a 1 kHz tone through the same hook and, after a send, played through the tone generator one high
beep if microphone blocks had arrived during it, or two low ones if not: the Baofeng heard the tone on PTT
(the DAC reaches the BK4819's microphone) and one high beep on SEND (the blocks did arrive). The cause: on
the way into TX step 3 (PTT released, `0x01E47996..0x01E479AC`), the stock state machine sets the step to 3
and clears bit 2 of `0x30`, the chip's microphone ADC, and the content plays exactly in step 3. v88 turns
the bit back on during the packet and restores `0x30` afterwards. With it, APRSdroid listening to a
Baofeng next to it read the packet at the first try, even with the Baofeng's volume nearly at minimum.

The packet's level on air follows the voice path (MIC GAIN and the microphone AGC). Morse still uses the
tone generator, and `afsk_manda` stays in the code, checked on the PC, as a reference.

### The modem's limit on receive (v89 to v99)

With transmitting solved, receiving went after the same path in reverse: the received audio on a JieLi input,
to demodulate in software. Its ADC has the microphone and three line-in pairs (`0x01E33EFC(line, mask)`: 4, 8
and 12 on PA0/PA1; 16, 32 and 48 on PB7/PB8; 64, 128 and 192 on PB9/PB10). The factory never opens any: the FM
radio is the JieLi's built-in one (`0x01E571E4` compares the device with `fm_inside`), and the PB7/PB8 path
with the AMUX (`0x01E32A92`) is the SDK's external-FM one, unused here (PB7 is the backlight). The factory
line-in player (`0x01E4F5F4`) picks the pair by a configuration value the factory leaves at `0xFF`, and then
skips opening it. v89, a diagnostic, showed the port A and B registers in the menu with the radio on: PB8, PB9
and PB10 are outputs at 1, and only PA0/PA1 is an analog input without pulls, which is also how the SDK leaves
an unused pin. The owner wants silent reception (the microphone listening to the speaker is out) and no
opening of the radio, so the software path was left without a proven wire to follow.

On the chip itself, v90 and v91 let the 0 key on the APRS RX screen change `0x43`: the weak-signal filter equal
to the strong one, the RF filter two steps wider, the gain after the demodulator at 0 dB, and all three, with
each of the modem gains. The sound changed; decoding did not.

v92 stored on the data chip (`0xD8000..0xDFFFF`, free in the section 3 map, in 32 slots of 1 KB) the `0x5F`
words after each sync, with the polarity, `0x0B`, the gain and the RSSI, and the cable read them with the
extended `R`. Over two rounds, about 30 captures:

- the packets arrive and the chip syncs on them: there are preambles of 30 to 41 flags in a row, and in one of
  them the header came out whole and right (destination, source, path, `03 F0` and the start of the
  information, about 24 bytes);
- but wrong bits show up in the middle of the frame. A tone's lone bit disappears, doubles or comes early: in
  the preamble, the spacing between the minority tone's bits peaks at 8, with plenty of 1, 6, 7 and 16. The
  frame with the right header does not close even with two tones swapped at any position;
- the false syncs, one every ~15 s right after each re-arm, come from noise.

In the same round, APRSdroid listening to a Baofeng next to it read about 10 packets, and the Bajeton 2. With
the bits already decided by the chip, without each one's confidence, fixing three or more tones on a 16-bit
CRC would give more false frames than true ones. It is the BK4819 modem's ceiling with Bell 202: only a packet
that arrives without errors gets through, or with the one swapped tone the v70 fix repairs.

**v93** ran the modem at 2400 and 4800 bps (`0x72`), to read each APRS bit 2 or 4 times and decide on the
processor. It does not work: `0x72` scales the tones along with the speed (the 1200/1800 pair becomes
2400/3600 and 4800/7200), and the bits come out at random. In the same version, the old send through the tone
generator (`struct afsk`, `afsk_manda` and `agora_us`), unused on the radio since v88, became PC-test only, and
about 260 B went back to `.livre`.

**v94 and v95** read each of the BK4819's 20 status and measurement registers 256 times in a row (`0x0B` to
`0x0E` and `0x60` to `0x6F`; `0x02` and the FIFO are left out, because reading changes them), with a steady DTMF
tone on air, and stored them on the data chip. v94 rebooted during the 5120 reads in a row; v95 read and stored
one register at a time, with the watchdog cleared. Each read over the chip's bus takes 1.36 ms (736 a second).
Sixteen stayed still, and the ones that moved are measurements: `0x6F` (the audio level, a VU, not the
waveform), `0x6D` (at −14 and −15), `0x6E` and `0x66` by one or two units. No register carries the audio.

**v96** read the pins with the JieLi's slow ADC, the battery one (CON at `0x1E3100`, RES at `0x1E3104`). The
stock `adc_sample` (`0x01E35EAA`) builds CON as `0xF06E | channel << 8` and sets bits 4 and 6; the diagnostic
used the same without bit 5 (the interrupt request, which would make `0x01E41B12` stop the ADC), waited for bit 7
and restarted through bit 6, as `0x01E35FCA` does. The battery scan (`0x01E41A30`, on the timer) does nothing
while the queue's preemptive slot (`w[0x1514C]`) is not −1: the diagnostic took it, waited for the scan's
conversion to end and gave it back at the end. It took 512 readings of each channel from 0 to 14 (15 is the
PMU's), at 1842 a second, in two passes: the audio as the APRS RX screen leaves it, and the chip's audio open
with the amplifier requested (the stock `0x01E47E0A..1A`). By the BR23 pin map
([kagaimiq/jielie](https://github.com/kagaimiq/jielie/blob/main/chips/br23/iomap.md)), channel 6 is PB3, the
battery one (791, like the stock reading), and PA1 is channel 0; PA0 has no channel on this ADC, only on the
audio ADC's line input. No channel carried the tone. PA1 jumps when the amplifier turns on and slowly comes
back, like a floating pin; channel 3 (PA10) goes from 0 to 1023 with the amplifier and channel 11 (PC6, the
microphone) drops to 0. The tone was on air: in the second pass, the battery wobbles with it (the speaker
drawing current), by half an ADC step.

**v97** went, on the APRS RX 0 key, through the AFC (`0x73`: bit 4 disables, bits 13:11 the range, `000` the
widest; per the BK4819 documentation, `BK4819_Registers_V1.1`, it comes on at the widest range, and the factory
never writes it), off and in three ranges, and through the RX DC filter (`0x7E` bits 2:0, 0 is no filter; the
startup writes 6), at 0 and at 7. Decoding did not change; 0 lowers the volume and 7 raises it.

**v98 and v99** put together, in a COMBO, the filters before the modem in the position the documentation points
to for APRS: the RF filter at its widest, the weak-signal one the same, and the 25 kHz mode that doubles both
(`0x43` bits 14:12 and 11:9 at 7, 4.5 kHz, and 5:4 at 2), and the DC cancellation after the demodulator (`0x2B`
bit 14, which comes on in the chip and the factory turns off by writing 0 to `0x2B` in FM, `0x01E440BE`). The
stock `0x3028` (3 kHz, and 1.7 kHz on a weak signal, both doubled) is Quansheng's original UV-K5 value, which
the community firmware opens to 3.75 kHz and 2.5 or 3.75 kHz on a weak signal
([`BK4819_SetFilterBandwidth`](https://github.com/egzumer/uv-k5-firmware-custom/blob/main/driver/bk4819.c)). v99
added the modem's band 4 (`0x3CC9`, the 1200/2400 pair's, which holds the whole 2200 Hz) and the 1200/2400 RX
with it (`0x30C9`). The owner's phone recordings of the speaker pointed at the RF filter: in the Bajeton's 7
packets the 2200 Hz came 3.5 to 6.7 dB below the 1200 Hz, and in the Baofeng's 2.7 to 5 dB above (from
different stations, so it is a hint). On air, the COMBO read one or two packets more in one round, and in the
next ones no combination stood apart from chance.

**TA1JS** ([BI4MTL/uv-k5-firmware-ta1js](https://github.com/BI4MTL/uv-k5-firmware-ta1js), `app/aprs_minimal.c`)
receives with the same recipe (`0x58` = `0x3FC3`, sync `0xFEFE`, no chip CRC, the FIFO at 4 words), without
fixing bits and without publishing a success rate; and it transmits 1200/1800, which hardware TNCs do not
decode.

**The radio's second receiver**, the Si473x ([section 1](#1-the-hardware)), does not help: it goes up to 30 MHz
in AM and SSB and 64 to 108 MHz in FM, and APRS here is on 145 MHz.

With the radio closed, the received audio reaches no pin the JieLi reads, no register carries it, and no BK4819
filter or mode takes the modem off its ceiling with the 1200/2200 pair. The diagnostics were removed, and
receiving stayed as in v88. From here, only with the BK4819's audio taken by a wire to a JieLi input and a
demodulator in software.

### The APRS RX FILTER (v102 to v104)

The APRS RX screen always opens with the FILTER, on a fixed label at the top. On entry, `filtro_rx`
(`mensagem.c`) puts the radio in FM (`0x01E440C4`, the factory's AM/FM switch, with 0), drops scramble and the
compressor or expander (bits 1 and 3 of `0x31`), writes the spectrum's wide filter to `0x43` (`0x01E4A980` with
0: `0x49A8`), turns off the expander and noise gate (`0x28` = `0x0A00`) and, in `0x2B`, leaves the RX audio
filters as the factory leaves them in FM, with DC cancelling on (`0x4000`, v103). On leaving everything comes
back: the mode, the `0x31` and `0x43` read on entry and, through `aplica_audio` (`bancos.c`), `0x28`, bit 3 of
`0x31` and, in FM, the `0x2B` of the AUDIO and MIC folder items. The gain (#) and filter (0) keys are gone (the
filter one came back in v111, [below](#key-0-the-eq-in-the-filter-save-and-more-v111)). The
footer became cells (SYNC, BAD in red when above 0, FIX in green), a cut message gets a red MORE label, and HOLD
(grey) and EXIT (white) share one black label, before CLR (v104). Test 9 of `teste_rx.py` checks entry and exit.

### The whole stream of each sync (v105 to v107, diagnostic)

v105 tried the wide filter and DE-EMPHASIS OFF on normal receive, with APRSdroid listening to the speaker:
nothing changed. v106 and v107 went back to v92's raw capture, only for syncs with RSSI 100 and up (−110 dBm),
and v107 kept the whole stream after each sync: 16 slots of 2 KB in the data chip, the 13.6 s the chip delivers
after it. With a fixed APRSdroid beacon sent by a Baofeng nearby:

- most syncs open windows of random bits (runs of seven 1s show up at the noise rate): a sync at the end of
  the preamble or inside the data;
- real preambles (10 to 26 flags) are followed by wrong content from the first byte;
- the chip does not go deaf inside the window: it delivers the flags of the following packets.

The workaround ideas (a 1-byte sync, switching polarity every 25 ms, fixing two tones, fixing the clock slip,
re-arming earlier, sweeping the `0x72` rate) have nowhere to act: the errors are in the bits the modem decides,
before anything the firmware sees. Receiving stays v104's.

### The stack

The content runs in the roger's slot, in the signal loop, and the RX loop in the item's set; both within
stock (620 and 740 B). The PTT-press hook sets "on air" before the start and calls the start and the stock
PTT press as jumps (its frame already popped), and `pilha.py` now treats a `goto` from our code to
another routine as in the stock graph (a tail call: the jumping routine's frame does not add up). V2.9T
gives the same numbers with the new `pilha.py`.

### Key 0, the EQ in the FILTER, SAVE and MORE (v111)

**Key 0** (raw code 13) turns the FILTER on and off, to compare reception with and without it. Off is the exit's
`filtro_rx(0, era3)`: the mode, the `0x31` and `0x43` the entry read, the AUDIO and MIC folder items through
`aplica_audio` and the menu's EQ through `aplica_eq`; on is the entry's. Each switch zeroes the counters (S, B
and F), and the screen always opens with the FILTER on. The state goes in `num[0]`, which up to v110 held the
modem gain and nobody read. Test 9b of `teste_rx.py` checks the register snapshots at each key and the exit.

**The EQ in the FILTER.** When on, the FILTER also writes the RX EQ with the bass at −3 dB (`0x54` = `0x935A`,
`0x55` = `0x2EFF`) and the treble at +4 dB (`0x75` = `0xCC35`), the ends of the table in
[section 27](#27-the-equalizer-and-the-s-meter-v108-to-v110): the owner found it decodes more that way. They are
the same registers the AUDIO folder's EQ BASS and EQ TREBLE write, the ones the owner used in the test. The TX EQ (`0x44`,
`0x45` and `0x74`) stays.

**The screen.** At the top, the FILTER tag loses its chip background when off. In the footer, the counters
became S, B and F in narrower cells (0, 52 and 78), and key 0 sits on the same line, after them. MORE moves to
the line below the record (`aprs_linhas`, `y + 9`), in the gap before the divider; the second line is no longer
cut to make room for it and uses the full width. On the open screen the six lines start at `y = 22` and the
background goes down to the footer (`y = 102`), so the sixth line's MORE fits.

**SAVE off.** The menu's SAVE is `b[0x14B6D]` (settings byte `0x9001`; get `0x01E39342`, set `0x01E39352`,
with 4 options). Outside them, a single instruction reads it: the battery-saving decision in the signal loop
(`0x01E48060`), which with it at 0 does not enter the sleep cycle. The APRS RX entry saves the value, writes 0
and calls `0x01E39EE4` (`ACORDA`, which wakes the receiver if `b[0x15372]` is 1); the exit puts the value back
before OK saves the settings (`salva_menu`, v101). The loop only leaves through a `break`, to the exit path,
with the FILTER on or not. Test 9 checks SAVE at 0 on the screen and the menu's value back.

**The stack.** Without the v70 to v74 history conversion, `hist_abre` got small and the compiler began inlining
it into the loop, with its variables in the loop's frame (from 320 to 328 B): the APRS RX set reached 744 B,
above the stock 740. With `hist_abre` kept out (`noinline`), the loop's frame is 308 B and the set 724; with
SAVE saved, 728.

### The MESSAGES screen: the boxes and the return (v112)

**The folder.** RX became MESSAGES (`titulo_aprs_rx`), and MESSAGE and SEND came out: the menu table has 95
slots, and `menu_textos` 520 B. The APRS folder is CALLSIGN, DECODE, MESSAGES, PATH, SSID and TO, and the box
and the return find MESSAGES and TO at positions 2 and 5 (`ITEM_MESSAGES` and `ITEM_TO`; `3b` checks them).

**# on the screen.** The raw code of # is 17 (the matrix's last column, `0x01E60369`). The loop leaves on the
press, like with the other keys, with `b[0x14BF2]` = 1; the exit already waits for the key to be released
(`espera_soltar`), and if # stayed pressed 0.6 s the requested box becomes TO's (2). Bit 2 carries the FILTER
turned off by key 0, and the ack leaves with 8 (the return). Since v114 holding # acts at 0.6 s, still pressed
([below](#the-messages-screen-the-boxes-and-the-return-v112)).

**The box.** MESSAGES' set returns to the stock OK (`0x01E49996`, which calls it at `0x01E49A00`), and the
detour after the set (`b_menu_marca`, `0x01E49A86`) calls `aprs_caixa_abre`: the item moves to TO
(`b[0x14BFA]` = 5) with type 7 (`b[0x14C00]`), and the editor gets the saved TO (`aprs_texto_le`, up to 9) or
nothing (up to 37). The rest of the editing state is the one MESSAGES was opened with (`0x01E49B20..0x01E49B32`:
editing, value 0 and the typed-number fields zeroed), which the loop did not touch. The detour returns 1 and goes
on to the redraw (`0x01E49C7C`), without the clear the stock OK does when opening a text item (`LIMPA(2)` at
`0x01E49B1C`): the RX screen stays on the LCD. From there the keys are the stock editor's (# toggles ABC and 123,
EXIT deletes), and OK calls TO's set (`aprs_dest_grava`). With the message box, it stores the message in the
record with the next number and arms the sending (`'A'`, if there is a callsign and a message); with TO's box, it
stores the addressee, empty included. From a box it does not call the editor exit (`LIMPA(2)` and
`0x01E3C7AA`), and asks for the return.

**Drawing.** With the box open, screen B draws only the editor, from `y = 56` down, in a 2 px amber frame, with
the box's title instead of the item's number and name (`menu_cena`); the top bar (`desenha`), the summary
(`b_lado`) and the rest of the menu stay quiet (`calado`). The cancelling EXIT goes through two stock clears,
`LIMPA(2)` at `0x01E4D524` and the editor exit at `0x01E4D528` (`0x01E3C7AA`: the battery, `LIMPA(5)`, which
again wipes everything below the bar, and the screen). `gancho_limpa_caixa`, on the first, does both outside the
box, in the same order, and the second becomes a nop. `0x01E3AC52`, on the same path and on OK's, only zeroes
`0x14A34..0x14A49` and marks `b[0x14686]`.

**The return.** The radio only transmits with the menu closed (TX start, `0x01E41022`, closes the menu), and the
screen comes back through an OK injected in the signal loop's key reading (`gancho_teclas`, `0x01E46280`):
pressed for 5 reads (the firmware only accepts the same key in three in a row) and released for 11, so the short
press (`0x01E60369`: 17) goes out on release. The main screen's key handler (outside the mode `tbh`, which goes
from 1 to 20: mode 0 falls to `0x01E4BE1C`, with the event `tbh` at `0x01E4BE28`) takes 17 to the menu entry
(`0x01E4CBA2`), which reopens in the APRS folder (`menu_abre`: the menu closed inside it). At the groups, OK
enters the folder; in the folder, the hook moves the item to MESSAGES (`b[0x14BFA]` and `h[0x14BFC]` = 2, type
0) before the OK that opens it, and the next OK calls the set, and the screen is back. The return waits for the
sending to finish (`b[0x14BF0]` and `b[0x1533C]` at 0) and only presses on the main screen or in the menu; a real
key or PTT gives up, and after 7 OKs it gives up by itself (the path takes 4 after sending, and 2 after TO's box
or EXIT). The key beep (`0x01E38B4C`, which the menu OK's beep, `0x01E38BD4`, also goes through) only sounds with
BEEP PROMPT (`b[0x14B72]`, 0 or 1) on: the return sets it to 0 and keeps the value in bit 7 of `b[0x14BEF]`, and
the screen's entry puts it back. Nothing in it saves the settings with the beep at 0: the menu entry and the OK
that opens an item do not save, and the screen restores it before the OK that closes it.

**Where the state lives.** In settings byte `0x9046` (`b[0x14BF2]`: the box in bits 1:0, the FILTER off in 2,
the return in 3) and `0x9043` (`b[0x14BEF]`: the injected OK's reads and the beep), free by v111's sweep and
outside the 32 B the cable writes. Boot and the factory settings zero both, along with `0x9044` and `0x9045`
(`zera_envio`).

**Space and stack.** The 78 B free in `.livre` were not enough. MESSAGE and SEND came out (56 B of the menu
table, 12 of `menu_textos` and their routines), the footer with P got smaller than the S, B and F one, the box
uses the menu editor's drawing, and drawing the spectrum's labels and columns (`b_esp_rotulos`,
`b_esp_coluna`, `esp_pontos`, `esp_passo`, `esp_coluna` and the two tables, 356 B) moved to `.vozes`: only the
spectrum hooks that already live there call them, and the spectrum only runs in mode 20
([section 15](#15-voices-removed); `4g` checks that nothing in `.text` or `.livre` calls `.vozes`). 34 B remain in
`.livre` and 70 in `.vozes`. The stack: interface 740, signal loop 620, boot 696, and MESSAGES' set 728 of 740.

**v114's fixes**, from the owner's test of v113:

- **No sound after the return.** With SQL open, after TO's box or the cancelling EXIT the screen came back with
  no sound until the next return through a transmission. The screen's loop stops the signal loop, and the chip's
  audio and the amplifier only come back when reception enters state 4 (`0x01E47E0A`, the audio; `0x01E47E1A`,
  the amplifier request): the OK that closes the editing retunes (`b[0x15367]` = 0, `0x01E49A86`). The
  screen opened before all that settled; after a transmission the return already waited for the TX to end and went
  through more OKs. Now the return only presses with no beep playing (`b[0x14924]`) and reception out of tuning
  (state 2 or above), and it waits one cycle before the first OK; the cancelling EXIT also retunes, like the stock
  OK.
- **Holding #** acts at 0.6 s with the key still pressed, like holding EXIT (`ESPERA_CERQ` in the loop). The exit
  does not wait for the release: # goes into the held key (`b[0x14BF1]`, `0x9045`, which until v113 was only the
  mark of EXIT held in the editor and now keeps any key's raw code + 1), and `gancho_teclas` returns it as "none"
  until it is released, so the editor does not read it as the ABC/123 toggle. v112 said that extending EXIT's wait
  cost 90 B: measured again, it is the same size as measuring on the exit.
- **The black screen with the line.** The menu entry clears below the bar (`LIMPA(2)` at `0x01E4CBAE`: black from
  16 to 128 and a white line at y 55), and on the return the quiet menu draws nothing over it.
  `gancho_limpa_volta` skips that clear when the return is pending: the main screen stays until the RX screen is
  back.
- **Space**: the footer labels in a single string, separated by 0, instead of the two pointer arrays (34 B less).
  14 B remain in `.livre`; the stack stays at 740, 620 and 696, and MESSAGES' set at 732 of 740.
- **v114's held key locked the keypad (v115).** The mark cleared on the first read without the key, and the stock
  read (`0x01E43D50`) sometimes returns 0 with the key pressed (`0x01E43D5E`: bit 5 of `[obj+4]` clear; the stock
  firmware copes because it only accepts the same key in three reads in a row). With # still pressed, the firmware
  started seeing it and, at 100 passes, sent #'s long code (2, `0x01E6037B`), which on the main screen and in the
  menu goes to `0x01E49630`: the keypad lock, `b[0x14B87]` (settings byte `0x901B`, saved), toggled between 0 and 1.
  Read through the cable on the owner's radio, the settings record in use only differed from the previous one in
  that byte. Since v115 the mark is a countdown from 5 (`b[0x14BF1]`): until it reaches zero every read counts as
  "none"; each read without a key takes 1 off, and any read with a key, the false one included, sets it back to 5.

### The whistle and the pop of the loop (v116 to v124)

**The comparison with the UV-17L.** On the same frequency, with real traffic and the same menu settings, the owner's
UV-17L, running our firmware (the same BK4819 and this loop's routine ported), read about 9 packets out of 10 and the
BJ 1 or 2: v99's conclusion, the modem's ceiling, was wrong. The UV's registers were read through its console with the
MESSAGES screen open, and the BJ's rebuilt from the 154 writes of `0x01E39D82` (the start-up at
`0x01E5653C..0x01E56794`, the hooks and `filtro_rx`). The diagnostic versions v116 to v122 set them to the UV's value,
first all together and then one per state of the 0 key:

- **`0x37`** (BK4819 TRM, section 12: bits 11 to 8 the voltage of the ANA, VCO, RF and PLL regulators, 7 to 4 the
  bypass of each, 2 the DSP, 1 the crystal, 0 the bandgap): the BJ writes `9D1F` in RX (`0x01E466D0`, the return
  from tuning; TX writes `9F1F`), with the PLL regulator bypassed, RF at 2.4 V and bit 15, undocumented; the UV writes
  `1F0F`. With the PLL regulator on (`9D0F`, `9C0F`, `9F0F`), without bit 15 (`1D1F`) or with the UV's value, the BJ's
  receiver goes silent. RF at 2.7 V (`9F1F`) changes nothing. The UV's `0x1F` and `0x3E` went along in v116, which also
  went silent.
- **The UV's `0x1D`** (`0000`; the BJ writes `E555`, the 4.23 kHz IF code of `0x3D`) adds a buzz, the harmonics of a
  120 to 165 Hz fundamental.
- **The UV's `0x2F`** (`F49B`, the chip's default; the BJ's start-up writes `9890` at `0x01E56620`) raises the
  demodulated audio a lot, and was the only one that improved the reading. Since v123 FILTER writes it, and
  `filtro_rx(0)` puts `9890` back.
- `0x2A`, `0x42`, `0x1C`, `0x2C`, `0x3A`, `0x53`, `0x4A`, `0x26`, `0x49` (the AGC window) and `0x7B` (the RSSI table)
  changed nothing. `0x48` was left out (the BJ rewrites it at `0x01E39E20`), and so were the squelch and TX ones.

**The whistle and the pop.** With the UV's `0x2F`, any radio's carrier came out with a pop every ~61 ms, which neither
RX GAIN, nor MODEM GAIN, nor the light PWM, nor CRYSTAL FINE (−2000 to +2000) affected. With RX GAIN at MIN
(section 28) the hiss drops, and on the MESSAGES screen with FILTER on the pop and a whistle showed up even with no
signal. Measured in a recording by the owner: the whistle is a 500.0 Hz tone with its harmonics (1000, 1500, 2000 and
2500 Hz) and, around each one, lines at ±16.7 Hz; the envelope beats every 60 ms. Without FILTER the whistle is faint,
and on the main screen it does not exist. It is the loop: it read 0x0C right after every 2 ms tick (`ESPERA_2MS(1)`),
and each read takes 1.36 ms on the BJ (on the UV, ~0.3 ms), so the BK4819's bus was busy 2/3 of the time at a 2 ms
rhythm; the modem re-arm while waiting for sync, 4 writes (5.4 ms), came every 52 ms plus the writes, 60 ms. The
traffic leaks into the demodulated audio, and the harmonics land right on the APRS tones.

**The fix (v124).** The loop reads 0x0C every 20 ms (`olha`): the almost-full alert comes with 4 words, ~53 ms before
the 8-word FIFO fills, and at 1200 bps each 4-word read takes out more than 20 ms bring in. The re-arm while waiting
goes to 100 ms: a 113 ms preamble still catches both polarities, and its pop only happens before a packet starts
(while receiving there is no re-arm until the end of the chip's frame). The register of whoever just synced
(`h.linha`, from `0x0B`) is now read up to 20 ms after the sync, still in the flags, and `hdlc_bit` finds the flag on
its own anyway. With RX GAIN at MIN and FILTER, the whistle is gone. `teste_rx.py` runs the whole loop this way
without losing a bit.

**Space.** The transmit side's 64-point sine (`dac_bloco`) keeps only its first quarter, 17 points (the second quarter
mirrors it, and the second half is the first one negated; all 64 come out the same, checked one by one), and lives in
`.vozes`, in the spare room of C1. 22 B remain in `.livre`; the stack stays at 740, 620 and 696 B, and MESSAGES' set
at 740 of 740 (`olha`).

### The BK4819 bus (v125)

The register write (`0x01E39D82`) and read (`0x01E407C0`) send bit by bit through `0x01E39D22`, which only they call
(7 calls: 6 from the write, 1 from the read). Each bit gets the port address of SCK and SDATA from `0x01E001BA` (the
pin / 16, in a table at `0x01E006D0`) and waits twice on `0x01E38554` with `r0 = 7`, which multiplies by 4 or by 16
(depending on `h[0xD408]`) and spins that many `nop` loops at `0x01E35E62`. The four per-bit delays (`0x01E39D60` and
`0x01E39D70` when sending, `0x01E40844` and `0x01E4085C` when reading) become `r0 = 1`, 4 or 16 loops, never 0 (which
would be 2^32); the ones at the start, at the end and at the SDATA direction change stay. The BK4819 takes SCK up to
8 MHz, with 25 ns high and low (TRM, table 2-1). `conferir.py` (4w) checks each site and that the next instruction is
the call. On the radio nothing else changed: APRS reading stayed as it was.

### The 60.50 ms pop: the automatic AGC (v126)

**v124's correction.** The pop heard with the carrier of a radio right next to it was not the MESSAGES screen's
re-arm. In a recording by the owner on the main screen (where that loop does not even run), with a plain carrier,
the strong pops come every **60.50 ms**, steady within 0.8 ms, from start to end. In an old MESSAGES recording, the
same period crosses a packet without losing the beat: a single period explains the pops before and after, 12
periods apart, with an error of 1.4 ms. In the recordings of another Baofeng listening to the BJ and the UV-17L,
no train; and the BJ pops with any radio transmitting. The pop is born in the BJ's receiver. 60.50 ms is 3 x 2^19
cycles of the BK4819's 26 MHz crystal (60.495 ms); the JieLi's times are multiples of 2 and 10 ms. v124's 500 Hz
whistle, on the other hand, was the loop.

**v126** went, through the MESSAGES 0 key, through the fixed AGC (`0x7E`: bit 15 the fixed mode, bits 14:12 the
step; boot writes `0x303E`, automatic, and nothing else writes it besides the spectrum, which saves and restores
it) on the top step (`B03E`) and on step 2 (`A03E`), the AFC off (`0x73` bit 4; the factory never writes `0x73`),
both together, and the UV-17L's `0x7E` and `0x77` (`32EE` and `88EF`; the BJ writes `CCEF`, squelch by RSSI and
noise). The owner: the states with the fixed AGC end the pop, and the AFC-off one does not. `0x51` cannot turn
the tone detector off (it is the TX tone setup); the RX one always runs, at 55.1 Hz with no tone on the channel,
to cut the tail.

**Since v128**, FILTER on writes `B03E` to `0x7E` (the AGC fixed on the top step, the same one it sits on with the
network's weak signals) and the exit restores `303E`. On the BJ's board, with the PLL without the internal
regulator, each AGC step change becomes an FM pop; on the UV-17L, with the regulator, it does not.

### The synthesizer registers (v127)

What still differed between the BJ and the UV-17L, apart from what was already tested, belongs to the synthesizer
and the IF, and only boot writes it: `0x1F` (the PLL charge pump in bits 3:0; BJ `865A`, UV `5454`), `0x3E` (BJ
`94C6`, UV `A037`) and `0x1E` (BJ `4C58`, UV `4C51`). In v116 they went together with the UV's `0x37`, which
silences the BJ. v127 went through them on the 0 key, separately and together, and with the RF regulator at 2.7 V
(`0x37` = `9F1F`), recalibrating the VCO at each change (`0x30` off and back). The UV's `0x1F` alone, or with
`0x3E`, makes the receiver deaf; with all three, it hears. The others that differ do not weigh on RX: `0x44`,
`0x45` and `0x74` (the TX EQ), `0x46` (VOX) and `0x4D` to `0x4F` (the squelch thresholds). No state decoded the
network, but that proves nothing: v127 still had the loop defect of v128.

### The audit of the APRS RX loop (v128)

An independent audit of the MESSAGES screen loop, with a simulation adjusted to the radio (the 2 ms tick, the wait
until the next tick, the cost of each chip access and both possible behaviors of the almost-full alert: on every
word with the FIFO at the threshold, or only on the word that brings it to the threshold), found:

- **The stale alert and the empty FIFO read (v124 to v127).** The loop clears the alerts (`0x02`) before reading
  the 4 words; a word that comes in during the reads sets a new alert. With `0x0C` read every 20 ms, the next
  check found that alert and read 4 with 2 in the FIFO: empty reads, garbage in `hdlc_bit`, the frame aborted
  without counting as BAD, and the phase locked for the whole capture, with P counting as usual. Now, after the
  4th read, `REG_W(0x02, 0)` and `f |= REG_R(0x02) & 0x2000`: the stale alert is cleared and only the chip's
  frame end stays. The alert keeps 4 words (`0x5E` = `0x0204`): with 2, as an intermediate version tried, the
  FIFO would lock up if the chip's alert is only on the threshold word.
- **Re-arming without checking the alert.** The waiting re-arm ran up to 20 ms after the last `0x0C` read, and a
  sync that arrived in between was erased with the packet. Now the loop reads `0x0C` every 20 ms and, between
  reads, only draws the screen; the re-arm happens only in the "read `0x0C`, no alert" branch.
- **The slow polarity.** With re-arming only at reads, each polarity stayed armed ~120 ms, and a preamble shorter
  than ~150 ms that started in the wrong polarity was lost. Now it switches every 40 ms (the second read), and a
  ~55 ms preamble catches both. The UV-17L switches every 50.
- **The sector erase in the middle of a capture.** A burst crossing the history's sector change made
  `hist_grava` erase the other sector (tens of ms) in the middle of the alert's words, and the FIFO overflowed.
  Now the sector is erased in a block at the end of each pass with an alert, with the FIFO just read, and, with
  the loop idle, right after a read with no alert.
- **The long text.** A `/A=` near the 100th character ran past `TEXTO_MAX` with no ending 0 (on the UV, a larger
  buffer and the cut). `guarda` writes the 0 at `TEXTO_MAX`.
- **Pending:** the bit correction "fixes" about 0.9% of frames with two swapped tones into wrong content (the same
  on the UV); the duplicate filter compares the time since boot, and the history survives power-off (the UV now
  keeps the boot in the record); and the real time of `APAGA_SETOR` was not measured.

**Space and stack.** The RX GAIN steps table went to `.vozes`, and the variable that remembered BAD and FIX left
(the loop compares with the last drawing's `num[5]` and `num[6]`): the MESSAGES set's stack ended at 732 of 740 B.
**The test.** `tests/teste_rx.h` now simulates the 2 ms tick, the wait until the next tick and 0.3 ms per access,
counts empty FIFO reads (`teste_rx.py` fails on them) and, with `RX_BORDA` in the environment, the alert only on
the threshold word; `teste_rx.py` runs both. v125 fails 20 checks in this simulation, with the FIFO empty in
almost every scenario; v128 passes with 0.1, 0.3 and 1.36 ms per access.

### The raw capture: why the BJ reads the UV-17L badly (v129 to v136)

Measuring on the network gave a different number each round: stations vary, the samples were small, and what looked like
one version's improvement was noise. The diagnostic versions changed the question to what the modem actually delivers.
v132 stopped decoding: each sync becomes a history record with the FIFO's first 50 raw words (800 line bits, with the
polarity and the time), and the history is read over the cable (24-bit extended `R` at `0xD6000..0xD7FFF`). v133 triggers
on a still line, which the UV's silent carrier produces, and v134 saves 20 records in a row, a nearly continuous 13.3 s.
v135 and v136 step through states on key 0 and keep only the stretches with fewer than 320 transitions in 799, because
pure noise sits near 390.

- **The raw bits carry perfect UV frames**, with the right FCS, and the firmware decodes them when it gets them back
  in a PC test. The decoder is not the problem, and the 40-flag preamble arrives with no errors.
- **The failures have the demodulator pulling to one tone**: flags come out 6:2 instead of 7:1 at any point of the frame
  and, in the worst stretch, the line stays stuck for ~130 ms. It is neither audio vanishing nor the flash write, which
  fell in the middle of a perfect frame. The symptom is that of a frequency drift in the receiver.
- **The score per state**, per packet: FILTER 5/18, FILTER off 1/6, AFC off 0/6, RX DC filter off 3/7 (and a near miss),
  screen off 1/5, `0x1F` with the charge pump at maximum (`0x865F`) 1/5, at minimum (`0x8653`) 1/5, Beken crystal
  regulator (`0xA65A`) 0/5. Bit 1 of `0x0C` does not follow the squelch on the MESSAGES screen either (v130), even at SQL
  1, and **P** mostly counts false syncs on noise.

**The conclusion** is the board's limit: the BK4819's PLL without its own regulator, which already showed in `0x37`, which
the BJ's board wants with the PLL LDO in bypass ([The whistle and the pop of the
loop](#the-whistle-and-the-pop-of-the-loop-v116-to-v124)). The way out left is a software AFSK demodulator, but the RX
audio does not reach the JieLi: the analog inputs PA0 and PA1 are free and would take a soldered wire. What stayed from
the investigation, in v137, are the two cheap aids: FILTER with the RX DC filter off (`0x7E` = `0xB038`) and the screen
still for 2 s after each sync (`sync_em`).

### Copies across boots, the `{nn` and the CALLSIGN (v138)

- **The session.** `registro_igual` only drops a copy from the last 30 s, but a record's time is `TIQUE_MS`, the time
  since boot: a record from another boot with a slightly lower time blocked the same packet. The record keeps the
  session it came in at `sobra[0]`, and since the comparison covers the whole record, a copy only falls within the same
  session. The session is the last record's plus 1 on a new entry; on the way back from the box or the ack it carries on,
  so the digipeater's copy after the ack stays dropped. It travels in bits 23:16 of the mode, with `num[1]` as a buffer,
  because the loop's stack is at its limit. It cost 188 B, which is why it only fit in v138.
- **The `{nn`.** In a message to another station, `aprs_texto` stops at the `{`, as it already did in a message to me.
  The `{` is not in the font and showed as `?`.
- **The CALLSIGN first.** With no callsign, `quadro_aprs` builds no packet, and the armed send keyed up only the carrier.
  `aprs_dest_grava` only arms with a callsign, and `aprs_caixa_abre`, without one, opens the CALLSIGN editor (item 0) in
  the same box: `aprs_ind_grava`, with the message box requested, saves without closing the editor, and the OK hook
  calls `aprs_caixa_abre` again, which now opens the message. Empty, CALLSIGN asks again; EXIT goes back to the screen.

## 25. The AUDIO folder: EXPANDER and NOISE GATE, and what NR is (v79)

**EXPANDER** is the BK4819's RX audio expander, the twin of the MIC folder's compressor: below the 0 dB
point, each dB less becomes 2, 3 or 4 (LOW, MID and HIGH: 1:2, 1:3 and 1:4 in bits 15:14 of `0x28`, per the
UV-K5 community documentation). It undoes the compression of a station transmitting with a compander and
quiets the hiss in the pauses; with a plain station, a weak voice gets weaker. It is enabled by the same bit
3 of `0x31` as the compressor, and with it alone the compressor stays at ratio 0 (off). When on, bits 13:9 of
`0x28` go to `10101`, the UV-K5 recipe's (`0x6B38`, the 0 dB point at 86); when off, they stay as stock.

**NOISE GATE** is the RX audio noise gate: per the official Beken table cited in issue 739 of the UV-K5 v3
firmware, bit 8 of the same `0x28` turns it on and bits 7:0 are the level; 11:9 are the DC filter (`101` on
RX), and 13:12 are not described. Power-up writes `0x0B40` (`0x01E565F2`): the expander off and the gate on
at level 64. DEFAULT is that; OFF clears bit 8; LOW, MID and HIGH use levels 32, 76 and 88. The level is the threshold: the higher, the more it cuts. On
v80 HIGH, at 160, left the radio silent, and on v81 MID and HIGH went down from 96 and 160 to 76 and 88 (on
v79 there were only LOW and HIGH, 32 and 128).

**On the radio.** The default is today's: without touching the items, `0x28`, `0x29` and `0x31` stay as the
stock power-up leaves them. Only power-up writes `0x28` and `0x29` (`0x01E565F2`, `0x01E565FC`), and the
spectrum does not save them. `aplica_audio` (formerly `aplica_mic`) applies everything at power-up, in the
items' setters and in settings arriving by cable. The levels live in two settings bytes that nothing in the
stock firmware reads or writes (the v59 scan): EXPANDER at `0x9034` (`b[0x14BE0]`), as `0xC0` + the level,
and NOISE GATE at `0x9031` (`b[0x14BDD]`), as `0xE8` + the option (0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; v79's `0xE0`,
in another order, counts as DEFAULT). Without the mark the stock behaviour
holds, OFF and DEFAULT: RESET leaves 208 and 0. Both join the AUDIO group, alphabetically before NOISE
REDUCTION, and the menu table goes to 92 of 96 slots. The stack does not change.

**In CHIRP**, "Expander" and "Noise gate" come right after Noise reduction, as raw bytes with the mark (the
Modem gain pattern). The base class calls `0x9031` noise reduction and `0x9034` FM interrupt, but neither
applies to the BJ-8300: its noise reduction is `0x9032`, and FM interrupt is RT-920 only. A `1` the base
may have written to `0x9031` reads DEFAULT.

**APRS.** The chip's decoder probably takes the audio before these blocks (on v71, turning off de-emphasis
changed nothing), and the APRS screen does not touch `0x28`.

### What bit 0 of `0x31` is, and what NR is

**Up to v78 this document called bit 0 of `0x31` NR. It is AM.** The four writes (`0x01E44078`,
`0x01E440A2`, `0x01E4B0B8`, `0x01E4B0DE`) belong to the two routines that put the receiver in AM or FM:
`0x01E4404E` (through the entry `0x01E440C4`: r0 = 1 is AM) and the spectrum's (`0x01E4B0A0`, right after
its AM/FM switch, `0x01E4B04C`). In AM: bit 0 of `0x31` set, `0x42` = `0x6F5C`, `0x2A` = `0x7434` and
`0x2B` = `0x0500` (no 300 Hz high-pass and no RX de-emphasis); in FM, bit 0 clear, `0x6B5A`, `0x7400` and
`0`. Power-up writes `0x6600` to `0x2A`. The signal loop sets AM when reception starts
(`0x01E47B74..0x01E47BC6`) in the airband (108 to 136 MHz) or, from 18 to 1000 MHz, with RX MODULATION
(`b[0x15E2F]`, getter `0x01E3D10C`) at 1, and FM otherwise and when tuning again (`0x01E466B6`).

**NOISE REDUCTION is the microphone noise reduction, on TX, and it runs on the JieLi.** The item writes bit
0 of `b[0x14BDE]` (`0x9032`; getter `0x01E3D0E0`), which has two readers: the bar icon (`0x01E3B154`) and
the PTT path (`0x01E478F8`, right after the microphone gain, `0x01E477D8`), which builds the microphone path
with `0x01E42080(0, NR, 4, 17)`. Proven in the disassembly:

- the microphone goes into the JieLi ADC (MIC channel, opened at `0x01E33C2A` by `0x01E41CBA`) at 16 kHz, in
  blocks of 256 16-bit samples every 16 ms, handed by the audio interrupt (`0x01E32488` → `0x01E34180`) to
  `0x01E41C06`;
- with NR at 0, each block goes straight to the DAC (`0x01E41BA0` → `0x01E321F8`); at 1, to the SDK's `aec`
  task (`0x01E24522`), whose output goes to the DAC (`0x01E41BE8`). From the DAC to the BK4819's microphone
  input is wiring (assumption);
- the suppression (`0x01E23168`, running in `0x01E240BE`) is per frequency bin, with a 512 FFT and a 256 hop:
  each bin's gain comes from the noise estimate with the floor at 0.02 (−34 dB), strength 1.8 and output gain
  2.5, constants from the initialisation (`0x01E245F8`). The ~32 KB of weights at `0x01E1C02C..` are its own;
- the item only passes 0 or 1. There is an eight-level table (`0x01E41D26`), but level 1 is always the one
  used, and nothing was found reading its two fields that looked like the strength;
- the path is torn down at the end of TX (`0x01E445AC`) and is only built with the licence byte
  `b[0x146A0]`, checked at power-up against the chip's identifier.

**Received audio does not go through the JieLi.** In the stock firmware the JieLi ADC only reads the
microphone (on TX) and the line input of its internal FM radio (`0x01E571E4` → `0x01E33EFC`); closing the
squelch (`0x01E47E8E..`) only touches the BK4819 and the amplifier. A software APRS demodulator would need
the BK4819's audio on a JieLi input, and if the board wires it to one, the firmware never reads it.
### NR with levels, in the MIC folder (v80)

Since NOISE REDUCTION belongs to the microphone, it moved to the MIC folder, with OFF, DEFAULT, LOW, MID and
HIGH in the stock item's own byte (`b[0x14BDE]`, `0x9032`; item 48 with our getter, setter and options, like
ROGER and SCRAMBLE): 0 OFF, 1 DEFAULT, 2 LOW, 3 MID and 4 HIGH. DEFAULT is the stock On. The PTT path passes
the byte to the microphone path setup, which treats it as "on" if not 0 and as an index into the preset
table at `0x01E41D06`, which skips anything above 7 (`0x01E41D08`) and whose fields nothing reads. Above 4
(RESET leaves 200), the byte counts as DEFAULT, as the stock firmware treats it (on; the stock menu, which
only looked at bit 0, showed OFF).

The levels change the two core constants that decide how much to cut. The suppression's initialisation
(`0x01E41E4E`) writes into its block `[attr+120]` = 0.02 (`0x3CA3D70A`, the floor of each bin's gain,
−34 dB), `[attr+124]` = 1.8 (`0x3FE66666`, the strength), `[attr+128]` = 2.5 and `[attr+132]` = 0.3, and
calls `0x01E245F8` with `r0` = `attr` at `0x01E42078`; from there the floor and the strength go to the core
(`0x01E23168`, called at `0x01E248AE` with both in `r2:r3`). The call goes through `gancho_nr_inicia`,
which at LOW, MID and HIGH swaps the two and carries on with a tail jump, `r0..r3` as they came:

| Level | Floor | Strength |
|---|---|---|
| DEFAULT | 0.02 (−34 dB, stock) | 1.8 |
| LOW | 0.1 (−20 dB) | 1.2 |
| MID | 0.05 (−26 dB) | 1.5 |
| HIGH | 0.01 (−40 dB) | 2.5 |

LOW and MID cut less than DEFAULT, and HIGH more. The values were picked by ear: the gain formula
(`g = s² / (strength + (1 − strength)·s²)`, limited by the floor) shows the direction, not the on-air result.

**On the top bar**, NR and NOISE GATE get tags: hidden at OFF; at DEFAULT, in the colour of the others; at
LOW, MID and HIGH, green, yellow and red. Both levels go into the `nr` byte of `struct estado` (bits 3:0 and
7:4), which sits on the deepest stack path and could not grow, and the tag is a separate routine: inlined
twice, it took the bar's frame from 44 to 52 B. Without room before the voltage, it is left out. The roots
stay at 740, 620 and 696 B.

**The MORSE and APRS folder names (v83).** Their items lost the prefix the folder already gives: CALLSIGN,
DECODE, MESSAGE, PATH, RX, SEND, SSID and TO in APRS, and MESSAGE, SEND, SPEED and TONE in MORSE. MESSAGE and
SEND exist in both, and `montar.py`, which found each item by the text the radio shows and refused two equal
ones, now finds them by the internal key (`nome='APRS MESSAGE'`), with the text in a `texto` field that it
checks against the firmware title (`rotulo`); the preview draws the text, and `conferir.py` checks each
position's marks and texts by the key.

**The menu order (v82).** The NOISE GATE and NR options go in the order of how much they cut: NOISE GATE as
OFF, LOW (32), DEFAULT (64), MID (76) and HIGH (88), and NR as OFF, LOW, MID, DEFAULT and HIGH (the stock
DEFAULT cuts more than MID). The stored code does not change (0 OFF, 1 DEFAULT, 2 LOW, 3 MID, 4 HIGH; for NR,
1 is still the stock On): the menu getter and setter (`porta_menu_le`, `nr_menu_le`) map position to code
through a table, and the top bar and `0x28` use the code. In MODEM GAIN and on the APRS screen, MEDIUM and MED
became MID, as in the other items.

**RESET (v82).** SYSTEM > RESET has VFO and ALL. Both apply the factory settings (`0x01E4842E`: the first 32
bytes of the `0x9000` block from `0x01E607B1` and the next 39 from `0x01E603C3`), and VFO also the VFOs
(`0x01E3A5C0`); ALL also erases the 32 KB block at address 0 (flash command `0x52` at `0x01E4324C`, the
channels) and writes the default channels (`0x01E48336`). Neither reaches the sectors from `0xC1000` up: the
banks, WATCH, C's VFO, Morse, APRS and the history stay. Our items' bytes go back to today's defaults through
each one's mark, and `gancho_ajustes`, right after the factory settings, disarms sending and reapplies the
audio, the crystal and the backlight. The reset turns TDR on (the table's 1), and with WATCH in SINGLE
`gancho_ajustes` clears it since v82 (the same goes for a CHIRP upload).

### The DE-EMPHASIS (v85)

The AUDIO folder gained **DE-EMPHASIS**, the FM RX audio de-emphasis: ON, the stock one, and OFF. `0x2B`
holds the RX audio filters; per the UV-K5 community documentation, its bits turn things off (10 the 300 Hz
high-pass, 9 the 3 kHz low-pass and 8 the de-emphasis). The factory only writes it when switching between AM
and FM (`0x01E4404E`: 0 in FM, at `0x01E440BE`, and `0x0500` in AM, at `0x01E44090`) and in the spectrum's
switch (`0x01E4B0A0`: the same ones, FM as a tail jump at `0x01E4B0FC`); startup does not touch it. Both FM
writes go through `gancho_2b_fm`, which puts the item's value, and `aplica_audio` also puts it when the radio
is in FM (bit 0 of `0x31` off); AM keeps the stock `0x0500`.

Checked on the radio in v84, where the item was a test (RX FILTER, with three options): with bit 8 the audio
gets much brighter, that is, the de-emphasis comes on from the factory and the bit turns it off; bit 9 makes
no audible difference and was removed (the 3 kHz cut the recordings show is in another stage).

The item lives in bits 3:2 of the EXPANDER byte (`0x9034`, 1 = OFF), with the expander level in bits 1:0: the
mark becomes the high nibble alone, `0xC`. The earlier `0xC0` to `0xC3` read ON, and the RESET's 208 (`0xD0`)
still has no mark (EXPANDER OFF and DE-EMPHASIS ON). The CHIRP driver gained De-emphasis, and the Expander and
it each write their own field without touching the other.

## 26. Settings that got lost: NOISE GATE and saving on OK (v100 and v101)

**The settings log.** Sector `0x9000` of the data chip has 6 bytes of marks and 96 B records at
`0x9010 + n × 0x60`. The save (`0x01E3AB36`) builds the record from the 32 B at `0x14B6C` and the 39 at
`0x14BCC`, with the CRC-16/XMODEM of the first 94 in bytes 94 and 95 (`0x01E3A34C`), low byte first. The record
in use is the one of the first bit still at 1 in the marks, from bit 0 of the first byte on (`0x01E3A30A`). If
the new one equals the one in use (the CRC and the first 64 bytes), nothing is written; otherwise it goes after
the one in use, and the marks lose one more bit (the `FE FC F8 … 00` table at `0x01E5A411`). Past record 40,
the sector is erased and the new one goes to `0x9010`. Startup (`0x01E55C9A`) reads the record in use and, with
a wrong CRC or no record, puts the factory ones (`0x01E4842E`).

**NOISE GATE at startup (v100).** After copying the record, startup zeroes the bytes out of range:
`0x14BD7..0x14BDA` from 9 up (PF2, PF2 LONG PRESS, PF3 and PF3 LONG, since v152), `0x14BDB` and `0x14BDC` from 16 up (each
side's zone) and `0x14BDD` from 2 up. That last one, `0x9031`, is where NOISE GATE (v79 and v80) keeps `0xE8` +
the level, and it went back to the default at every startup. The v59 scan missed the check because the offset
comes from `r1 + 6` (`0x01E55D26..0x01E55D34`: `if (r1 >= 2) { r1 = 0; b[r4+r0] = r1 }`). Nothing else in the
stock firmware reads or writes the byte: the `r1 = 0` (`0x01E55D30`) becomes a nop and the write puts back the
same value. NOISE GATE stays at `0x9031`, where the CHIRP driver reads it. The other checked bytes are the
factory's and their check stays: the values the menu allows fit the limits.

**Saving on OK (v101).** The factory only saves when the menu closes (`0x01E3C29C`), and only with the screen
mode on the menu (`b[0x1533D]` = 1): the `0x9000` log and the menu's side. With it on a channel (`b[0x15E12]` =
1, which `0x01E3A4D0` sets with the channel number in `h[0x15E3C]`), the channel (`0x01E3AC0A`, with the number
plus the zone `b[0x15E15]` × 64 when browsing by zone, and the side's 31 B at `0x14DD3 + side × 31`); on VFO,
the side's VFO (`0x01E3A4FE`, `b[0x15E04]`). Switched off with the menu open, even inside a folder, whatever had
changed was lost. `salva_menu` (`bancos.c`) does the same, in the same order (`0x01E3C2B0..0x01E3C30E`), on
every OK that confirms an edit: it runs in `b_menu_marca`, which the v55 detour already called after the set
(`0x01E49A86`), and the firmware only gets there with the menu open. Every kind of item goes through there, the
text editor included (its OK is also the one at `0x01E49996`). The three routines compare with the chip and
only write what changed. On the stack, the OK detour reaches 324 B and the interface stays at the stock 740 B.

Where each menu item saves (the get and set of the built table, checked in the disassembly):

| Where | Items |
|---|---|
| the `0x9000` log | SQL, STE, EXPANDER, NOISE GATE, DE-EMPHASIS, the EQs (v108, section 27), the MIC folder, DISPLAY (except MDF-C), DTMF, KEYS, RP-STE, RPT-RL, TONE, SC-REV, SYSTEM, ROGER, TOT, VOX, VOX DELAY, TTR, TX-A/B/C, CRYSTAL FINE, LIGHT PWM, MODEM GAIN and the APRS DECODE |
| the side's channel or VFO | the CHANNEL folder (BCL, ENCRYPT, RX MODULATION, SCRAMBLE, STEP, TXP, W/N), OFFSET, SFT-D, the TONES folder, SCAN ADD and CH-NAME |
| its own sector, on set | APRS (CALLSIGN, SSID, TO and, since v112, the box's message; PATH), MORSE (MESSAGE, SPEED, TONE), BANKS, WATCH and MDF-C |

Startup clears the APRS and Morse SEND (`0x9044`; up to v110, `0x903A`) on purpose, so nothing transmits by
itself.

**The channel on OK (v138).** From v101 to v137 `salva_menu` read those four addresses off the wrong base (`0x15204`,
`0x15212`, `0x15215`, `0x1583C`; the factory's is `0x14680`, `0x01E3C29C`), and the channel only reached the chip on
leaving the menu. `SALVA_CANAL` compares the 20 B with the shadow at `0x15E44`, but the name with the shadow at `0x15E58`,
and it would rewrite the 4 KB sector on every OK: so `salva_menu` first compares with the chip's 32 B and only calls the
save when something changed. DELCH and RESET stay right: DELCH moves the side to the next valid channel and reloads both
sides (`0x01E3C5D6..0x01E3C6C4`), and RESET reboots the radio (nothing clears `b[0x1533E]` between the erase and
`0x01E3E256`).

## 27. The equalizer and the S-meter (v108 to v110)

### EQ BASS and EQ TREBLE (v108)

The BK4819 adjusts the audio response at 300 Hz and at 3 kHz, on receive and on transmit: Beken's application
note calls it `RF_SetAfResponse` ([references](referencias/README.en.md)), from −1 to +4 dB, without the table
for each step. The table comes from a disabled block (`#if 0`) of `driver/bk4819.c` in
[OneOfEleven/uv-k5-firmware-custom](https://github.com/OneOfEleven/uv-k5-firmware-custom): 300 Hz in registers
`0x54` and `0x55`, from −3 to +4 dB, and 3 kHz in `0x75`, from −1 to +4 dB.

| dB | `0x54` | `0x55` | `0x75` |
|---|---|---|---|
| −3 | `0x935A` | `0x2EFF` | |
| −2 | `0x920B` | `0x3010` | |
| −1 | `0x91C1` | `0x3040` | `0xFA02` |
| 0 | `0x9009` | `0x31A9` | `0xF50B` |
| +1 | `0x8F90` | `0x31F3` | `0xE61C` |
| +2 | `0x8F46` | `0x31E7` | `0xDF22` |
| +3 | `0x8ED8` | `0x3232` | `0xD42D` |
| +4 | `0x8D8F` | `0x3359` | `0xCC35` |

The −1 dB row of 300 Hz is exactly what the factory startup writes, and the 0 dB one is the chip default. The
startup (`0x01E5676A..0x01E56794`) is the only place the factory writes these registers: `0x75` at 0 dB,
`0x54`/`0x55` at −1 dB and `0x74` (TX treble, per Beken's list) at `0xFEF0`, weaker than the table's −1 dB;
`0x44` and `0x45` (TX bass) stay at the chip default, the same as the RX ones, which is why the same table
applies to TX. The chip reset (`0x00`, `0x01E5653C`) runs earlier in the same startup, and its hook
(`0x01E56AE8`) writes the EQ afterwards (`aplica_eq`, `bancos.c`).

In the menu, AUDIO and MIC got EQ BASS and EQ TREBLE: DEFAULT is what the factory does, and the rest come in
order, without repeating DEFAULT's step. The menu table went from 96 to 97 slots.

**Where the levels live.** From v108 to v110, at `0x9040` to `0x9043` of the settings log
(`b[0x14BEC..0x14BEF]`, `0xB0` + the menu position), inside the 39 B that saving and startup copy
(`0x01E55CFC`) and outside the 64 B the cable exchanges; and every CHIRP upload put them back to DEFAULT
([section 4](#4-cable-protocol)). Since v111, at `0x903A` (RX) and `0x903C` (TX), `b[0x14BE6]` and
`b[0x14BE8]`, inside the cable window, for CHIRP: the treble position in bits 5:3, the bass in 2:0 and the mark
`10` in bits 7:6. Without the mark, or with the treble past its list, both read DEFAULT: the factory defaults
leave `0xCA` and `0xC7` there, and up to v110 those bytes held the armed send and the held-EXIT mark, always
below `0x80`. Those two moved to `0x9044` and `0x9045` (`b[0x14BF0]` and `b[0x14BF1]`): per the scan, nothing in
the factory reads or writes them outside the block copies (nor through offsets 1392 and 1393 of the `0x14680`
base), and the factory defaults leave `00` and `20` there. An EQ that arrives by cable applies at once
(`aplica_eq` in `gancho_ajustes`). `0x9040..0x9043` and `0x9046` are free.

### The S-meter (v109 and v110)

**The factory's.** The level reading (`0x01E46166`) runs on ticks 3 and 8 of the signal loop's slow counter:
the loop is 10 ms, the slow counter moves every 10 turns and picks the task in the `tbh` at `0x01E46A38`, so
that is 2 readings a second. On receive it reads the RSSI (`0x67`) and reduces it to 5 steps by the band's
thresholds: the table at `0x01E5EB8C`, 4 bytes per band, highest first, with the band in `b[0x15E42]`, which the
tuning routines pick by frequency (`0x01E38C1A`, `0x01E38CE4`; AM airband is 6, outside the table's 5). By
Beken's formula (dBm = RSSI / 2 − 160), full scale sits between −117 and −96 dBm, and the first step, at −109
dBm in band 0 and −115.5 dBm in band 1, falls on the hiss. It only draws in screen modes 0 and 3, and only when
the step changes (`b[0x7031]`, which the firmware sets back to 255 at `0x01E45A70`).

**Ours.** The detour at its entry (`b_sinal`, `tela.c`) does the work outside the menu; the measuring is
`medidor_s` (`bancos.c`). The conditions are the factory's (nothing with `b[0x1533C]` = 1; on receive, state 4
with `b[0x15368]` or `b[0x1536F]` at 1, and `b[0x14690]` at 5 or more), plus MO (state 5) and TX. `b[0x1533C]`
is the TX state (TX entry sets it to 1, `0x01E411F4`, and releasing PTT clears it, `0x01E46E8C`); v109 checked
it before TX, so while transmitting the microphone was never read. v110 checks TX first. The drawn level goes in
the same `b[0x7031]`, with bit 7 for transmitting, and a full redraw repeats the last one (`le_estado`). Ticks 4
and 5, which did nothing, went to the same task: the `tbh` entries at `0x01E46A40` and `0x01E46A42` went from
`0x067A` (the loop's end) to `0x0120` (the meter's), so that is 4 readings a second.

**The scale.** v109 used the IARU one above 30 MHz (S9 = −93 dBm, 6 dB per S) over Beken's formula, and this
radio's hiss, read between −115 and −105 dBm, showed S6. v110 starts S1 at the factory's first step for the band
(outside the table's 5, band 0's): 2 segments per S, 3 dB each, from S1 to S9, and 1 per 10 dB above, up to
S9+60. That is 24 segments of 3 px (96 px) with the text on the right (S1 to S9, S9+10 to S9+60), green from S1
to S3, yellow from S4 to S8 and red from S9 up. The text goes on the card, in SINGLE and on DUAL's compact side;
in TRIPLE, the amber strip of the side receiving shows the S in place of the channel. While transmitting, the
bar is the microphone level, in red with MIC: `0x6F` ("AF Tx/Rx Input Amplitude (dB)", 7 bits, from Beken's
list), in 4 dB steps, with the scale still to be checked on the radio. The power stays on the H/M/L label; up to
v108 the TX bar showed the power.

**Space and stack.** `aplica_audio` moved from `.livre` to the end of the image, which has 22 B left; `.livre`
has 46. The interface and the signal loop stay at the factory's 740 and 620 B, with two precautions: `b_sinal`
draws through `b_medidor` itself, with no routine in between (a hook calling another routine pushed `rets`, 4 B
more), and the TRIPLE strip takes the level in the same parameter as "receiving" (a sixth parameter took
`faixa_terceira`'s frame from 60 to 64 B, and it is the deepest path of the screen).

### The cable with Morse and APRS (v110)

The cable's extended write window (`gancho_cabo`) now goes up to `0xD5FFF`: the Morse (`0xD4000`) and APRS
(`0xD5000`) records are in, and the APRS RX history (`0xD6000`) stays out. That is what the CHIRP driver uses to
write both.

## 28. The receiver gain: RX GAIN (v113)

**The BK4819's AGC** moves through five steps, from 3 (the most gain) to −1, each a register: `0x13`, `0x12`,
`0x11`, `0x10` and `0x14`. Each one adds four gains, by Beken's table (`BK4819_Registers_V1.1`, in
`docs/referencias`): the short LNA (bits 9:8: 0, −11, −16 and −19 dB), the LNA (7:5: 0, −2, −4, −6, −9, −14, −19
and −24 dB), the mixer (4:3: 0, −3, −6 and −8 dB) and the PGA (2:0: 0, −3, −6, −9, −15, −21, −27 and −33 dB).
There is no gain above 0 dB: the step with all four at maximum is the chip's ceiling. It
steps down when the level goes above `0x49`'s upper threshold and up when it falls below the lower one, 1 dB per
step; the stock firmware writes `0x2AB2`, 85 and 50, a 35 dB window. A jump between steps bigger than the window
makes the AGC bounce between the two with a strong signal. `0x7E` (`0x303E`) leaves the AGC on automatic.

**The stock table.** Boot writes the five once (`0x01E56558..0x01E56580`): `0x0318`, `0x033A`, `0x03DB`, `0x03DF`
and `0x0210` in `0x10` to `0x14`, −57, −40, −17, −2 and −71 dB. Nothing else writes them; the spectrum saves and
restores `0x13` (`0x01E3FEE4` and `0x01E3FF0E`). With a weak signal the AGC stays on the top step, 2 dB below the
chip's maximum, all of it in the LNA. (The UV-K5 community's numbers for the short LNA, −24, −30 and −33 dB, are
not Beken's: with them the last step would be −84.)

**The item.** CALIBRATION > RX GAIN, DEFAULT or MAX, in settings byte `0x9040` (`b[0x14BEC]`, free since v111 and
outside the cable window) as `0xA5`: neither the v108 to v110 EQ (`0xB0` + the position) nor the cable's garbage
up to v110 (VFO A's frequency in BCD) leaves that value there, and any other value means DEFAULT. `aplica_agc`
(`bancos.c`) writes the chosen table's five, at boot (after the stock one), on factory or cable settings and on the
item's OK. MAX, at the owner's request, since v114: `0x037A`, `0x03FB`, `0x03FD`, `0x03FF` and `0x0298`, −30, −15,
−6, 0 and −50 dB, jumps of 6 to 20 dB, with the LNA at maximum on the top three (in v113, `0x033A`, `0x033D`,
`0x03BD`, `0x03FF` and `0x0300`: −40, −25, −10, 0 and −65). With a weak signal only the top step counts; the bottom
one, 21 dB above the stock one, lets a very strong signal saturate sooner.

**Space.** The item cost ~150 B (the menu table slot, 28; the menu texts, 4; its table, routines and texts). It
came from the number and text copy routines, which `mensagem.c` had just like the screen's, without the final 0:
it now uses `tela.c`'s (`tela_numero` and `tela_junta`, aliases of the `static` ones, which stay as before in
there). The final 0 lands where the text goes on or in the slack at the end of each buffer (the 10-byte callsign,
the frame with the FCS's 2 B). The screen's `numero` kept its array: done `mensagem.c`'s way, without it, the
screen's callers saved more registers around the call, the code grew 72 B and the interface and signal loop stacks
went 8 B over. 78 B remain in `.livre`, 14 at the end of the image and 70 in `.vozes`. The stack: 740, 620 and 696
B, and MESSAGES' set at 736 of 740 (the `numero` with the array weighs more on the decoding path).

**MIN (v123).** At the owner's request, for testing radios side by side with very little gain: in each step of
DEFAULT, each stage's setting (short LNA, LNA, mixer and PGA) halved, the code / 2: `0x0108`, `0x0109`, `0x0169`,
`0x016B` and, in the bottom one, with the short LNA at 0 so the steps stay in order, `0x0008`. That is −79, −73, −58,
−46 and −82 dB (the top one, −46 against DEFAULT's −2), steps of 3 to 15 dB, inside the window. Saved as `0xA4`, which
is not BCD either; in the list, in order of value, MIN, DEFAULT, MAX (the item has 3 options, `montar.py`).

## 29. The space of the voice paths (v138)

**Chinese gives no space.** The menus' Chinese texts add up to 1,040 B, in pieces of up to 40 B glued to the English ones,
and the glyphs live in the data chip, in the middle of the 12 and 16 px ASCII fonts the English screen uses. Nothing
there can be erased to any profit.

**The range.** The 114 names `mnt/sdfile/res/tone/C0.*` to `E67.*`, at `0x01E5AB5E..0x01E5B6E0`, died with the voices
(v30). From `0x01E5AB60` (aligned) up to just before B0's path there are 2,944 B, the `.caminhos` section.

- **The path table** (`0x01E5E8FC`) is only read at `0x01E40634`, after the `0x01E40628` patch, which takes every voice
  number out of the queue. Entries 0 to 117 are dead, and they are still there.
- **C16's path** (the immediate at `0x01E55AD0`) sits in the stretch the `0x01E55ABE` patch skips.
- **The sweep** looked through the whole image for 32-bit values at every offset, even and odd, because a packed table's
  pointer sits at an odd address, plus 4-byte `call` and `goto` from the flash and from the RAM copy. It found a single
  live value: the `*` of the editor's * key in 123 mode (`0x01E60B58`, `25 ac e5 01`), which reused the end of `C10.*`. It
  moved to B0's `*` (`f8 b6 e5 01`), which stays.
- **The exception that looks like a pointer:** the bytes `87 e8 e2 01` at `0x01E05AD4` are the instruction
  `if (r0 != r7) goto -60`.

**The rules.** `.caminhos` only holds what our code calls or reads; no symbol the firmware calls goes there, and no factory
branch points to it. `montar.py` checks the sha256 of the factory bytes before writing, and `conferir.py` redoes the sweep
(`2j`), on the factory image and on the new one, with the exceptions valid only with the exact bytes. Two negative tests
proved it catches the mistake: with the range one byte wider it flags the entry at `0x01E5EAD4`, and without the `*`
exception, `0x01E60B58`.

**What lives there:** `aprs_texto`, with `mic_e` inside it, and 1.2 KB free. Left in reserve, unused, are the dead entries
`0x01E5E8FC..0x01E5EAD4` (472 B) and the factory menu table `0x01E62F98..0x01E63580` (1,512 B), dead since v43.

## 30. The key beep (map; the BK4819 beep left in v139)

**The factory one.** The beep is a JieLi `.sin` file, played by the JieLi DAC, not by the BK4819.

- `BIPE(n)` (`0x01E38B4C`) puts the beep in the queue at `0x14924`: `[0]` active, `[1]` playing, `[2]` count, `[3]` 134 + n.
  It refuses in TX (`b[0x1533C]` = 1), in alarm (`b[0x14950]`) and with BEEP PROMPT off (`b[0x14B72]` = 0). PTT does not
  transmit with a beep playing (`0x01E43F42`).
- The queue is served by `0x01E405E2`, called at `0x01E4B83E`, `0x01E4B93E`, `0x01E4D5A0` and by `0x01E40694`, which queues
  and serves in one go.
- To play, `0x01E4060C` puts `0x30` at 0 (`0x01E3FF3E`(0)), plays path 118 + n, sets `[1]` and requests the amplifier 14 ms
  after the sine starts (`0x01E39E2C`(3)). The asynchronous end (`0x01E3FCF6`) releases the request (4).
- The closing (`0x01E40666`) clears `[0]`, holds off the squelch reading (`h[0x1534F]` = 8) and turns RX back on through
  `0x0200` and `0xBFF1` in `0x30`. Each `0x30` change turns the BK4819's audio DAC off and on.
- `0x01E39E2C` keeps six amplifier requests: odd requests, even releases, and it only turns off with all six released (5
  and 6 the RX audio, 3 and 4 the `.sin`, 9 and 10 the BK4819's tone generator).

| Beep | Hz and points (at 16 kHz) | Calls |
|---|---|---|
| B0 | 1500/600 | 12 |
| B1 | 450/390, 750/1000 | 11 |
| B2 | 750, then 450 | 6 |
| B3 | 590/500, 700/1000 | 1 |
| B4 | 1400, silence, 1400 | none |
| B5 | 700/382, 590/900 | 2 |
| B6 | 930/600, 700/1100 | 6 |
| B7 | 930/10 (0.6 ms) | 3 |

**A correction.** The stretch `0x01E4B68C..0x01E4B70E`, which section 24 and a comment in `mensagem.c` gave as the beep, is
the DTMF send.

**The beep through the BK4819 (v138, undone in v139).** On the UV-17L the pop went away with RX on and the tone through the
"tone in RX" output (`0x47` at 2), with a ramp on the gain. v138 did the same through a hook at the queue's entry, on
screens 0, 1, 3 and 5 and with bits 9 and 0 of `0x30` set: the frequency first, the amplifier with the tone silent (request
9), 4 to 6 ms, a 4-step ramp, the amplifier released before the tone stops, and the volume of the factory's local tones
(`0x48` = `0xB0A3`). On the radio the owner found the pop even worse, and the code came out. The cause was not found. Two
leads for whoever picks it up: the menu opened from the radio screen is also screen 1, and the Si473x's audio does not go
through the BK4819; and with the amplifier already on, with SQL open, switching the audio output to the tone and back
gives a step.

## 31. The SAVE that asks for the name (v138)

MEMCH (item 12 of the table, factory set `0x01E3A906`) saves the side in evidence to channel `VALOR`: on a channel, the raw
channel's 20 B and the name from the screen record; on VFO, the VFO's assembled 20 B and the name the target channel
already had. Then it reloads both sides by each one's mode nibble (`b[0x14B86]`).

`memch_grava` first puts the nibble of the side in evidence on channel, so the side stays on the saved channel even coming
from the VFO, and afterwards clears the screen record's name. `salva_menu`, right after the set, saves the channel with no
name, like the UV-17L, and the `MARCA_NOMEIA` mark makes `b_menu_marca` call `memch_nome_abre`, which opens the CH-NAME
editor empty, on the folder's item 0, with the factory OK's state (`b[0x14BF9]` = 1, `h[0x14BFE]` = 0, `[0x14C04]` = 0,
`b[0x14C08]` = 0). On the factory's refusal (`b[0x153A1]` = 165 protects the first 30 channels) only the factory acts, and
the editor does not open: `memch_nome_abre` checks that the side really stayed on the saved channel (`b[0x15E12]` = 1 and
`h[0x15E3C]` = `VALOR`).

## 32. The channel menu, CH MEMORY (v140)

The same as the UV-17L's, built on the factory engine, which keeps drawing. CH NAME, DELETE and SAVE (`mensagem.c`) are
numbers with their own display, on MEMCH's type 4 and with the maximum of 960; `VALOR` is the channel.

- **The step.** The arrows were already swapped at the four `SETAS` sites, to invert the direction, and now go through
  `gancho_seta_mais` and `gancho_seta_menos`. With a list open, `lista_seta` skips what is not in it, wrapping around; the
  rest goes to the factory routines. They are not hooked at the entry: the relative `call` at their start cannot be
  replayed elsewhere.
- **The lines.** The engine asks for the three lines with each one's `VALOR` (`0x01E48B2E`) and puts the old one back at
  the end (`0x01E48C76`). `lista_exibe` turns the distance to `h[0x14C18]` into steps of the list. Outside editing only the
  marked line counts (`[0x14C14]`), which becomes the folder window's value.
- **The typed number.** It goes to `VALOR` as it came, through `DIGITO_MENU`, and `lista_perto` corrects it in the drawing,
  the arrows and the set. `VALOR` stays as it is because the factory only adds the next digit with `VALOR + 1` equal to the
  running total (`0x01E4A29A`).
- **The chip, not the maps.** The channel maps (`0x15D8B`) are filtered by the enabled banks, and SAVE would show a taken
  channel as free. The list reads each channel's 4 B from the chip, with the boot criterion, and only until it finds the
  neighbour.
- **The item's step is in `MENU_TIPO`:** 4 the list, 7 the editor and 8 the warning or the question (VERSION's read-only
  type, which `le_menu` and `gancho_menu_digito` already handle), the warning with `VALOR` at 960 and the question with the
  channel.
- **Only the editor's OK writes.** After the set, in the OK hook, the `MARCA_NOMEIA` mark calls `lista_editor_abre`. `VALOR`
  stays on the channel during the editor: no type 7 routine reads it. On the editor's OK, SAVE calls `memch_grava` with the
  name and `salva_menu` writes; CH NAME reads the channel's 20 B and writes through `0x01E3A2BA`, which writes any channel
  without relying on the side's shadow, and reloads the sides. EXIT goes through `desvio_exit_lista` at `0x01E4D4F4`: the
  question and the editor return to the list and carry on to EXIT's own redraw (`0x01E4D534`).
- **The quick menu of holding 3** is a one-item table at `0x01E5E5AC`: it now points to the same routines, which is why they
  stay in `.livre`.

**The stack.** The interface stays at 740 B. Three things took care: EXIT's redraw stays on the factory path; the question
uses type 8, because a new type grew `gancho_menu_digito`'s frame; and the warning draws in the medium font.

**The reserve.** The factory menu table (`0x01E62F98..0x01E63580`, 1,512 B) has been dead since v43, and `.reserva` follows
the rules of section 29's `.caminhos`, with the `2j` sweep covering both ranges. The only values falling in it are false:
`cN ff` plus 32 bits is a register immediate, and `0x0001E630` and `0x0001E634`, RAM addresses, read one byte early look
like `0x01E630FF`.

## 33. The operating modes

Byte `0xD000` of the data chip (`b[0x153A1]`, read at boot) picks the regional mode. It is CHIRP's *Radio Operating Mode*
option, and boot changes it with PTT and a key held.

| Value | In CHIRP | Key with PTT | What changes |
|---|---|---|---|
| `0xFF`, `0x00` | Default, Factory | code 5 (EXIT) sets `0x00` | the normal bands |
| `0xA5` | GMRS | code 2 (OK) | channels 1 to 30 reserved, with the 22 FRS/GMRS frequencies in the table at `0x01E61210`, and TX restrictions |
| `0x56` | Super | code 15 | open bands from 18 to 999 MHz |
| `0x55` | 144-146/430-440 | code 7 | amateur TX bands, from a 16 B table |
| `0xAA` | not listed | code 8 | another 16 B band table |

Changed by the keys, the firmware writes the byte, shows the mode's name on a card (`0x01E55FC0`) and stops there, until
power-off. That ending is the factory's, not a lockup. Through CHIRP the mode only applies on the next boot, with no card.

**The PTT TX bands** (`0x01E41022`; checked in the disassembly, not on the radio). From 108 to 136 MHz the PTT always
refuses. In Super it only has to be between 18 and 1000 MHz, and in GMRS its own table applies. In the other modes the
frequency has to fall in one of four bands that boot builds at `h[0x1465C..0x14678]` (in 100 kHz, the end excluded),
or, only in `0xFF` and `0x00`, in 18 to 32 MHz. Outside them, the PTT goes to the same path as the other refusals
(`0x01E4118C`). The four come from different places:

| Mode | From | Bands |
|---|---|---|
| `0x55` | firmware table, `0x01E601C0` | 144-146, 430-440 and 50-54 MHz |
| `0xAA` | firmware table, `0x01E601D0` | 144-146 and 430-440 MHz |
| the others | the chip's calibration area: `0xF230` (three bands) and `0xF240` (one) | the ones stored in the radio; with `0xF230` blank (`0xFF`), 136-174, 400-520 and 220-260 MHz (`0x01E56B42`) |

Each band in the chip has five bytes: an enable byte and the start and end in BCD, two bytes each (the hundreds of MHz,
then the tens and units). The enable bytes go to `b[0x15358..0x1535B]`, and the PTT checks the one for the band
(`0x01E38C04`: 108-200, 400 and up, 200-300 and 300-400 MHz) **in Super too**, where the band is only below or above
300 MHz. Neither CHIRP nor Tempra Link writes that area: the stock upload goes up to `0xD040`, and Tempra Link only keeps
it in the backup.

**The modified firmware does not depend on this byte.** The routines that read it are the factory's and stay in place, none
was replaced whole, and sector `0xD000` holds nothing of ours (the banks and the rest start at `0xC1000`). The channel lists
handle GMRS: SAVE does not show channels 1 to 30, and DELETE follows the factory refusal. Checked in the disassembly, not on
the radio.

## 34. BANKS and the mode warnings (v141)

The three BANKS items are lists of the same engine as section 32, in type 4 (`FLAGS_LISTA`, `0x84`) with a maximum of 960:
`lista_le`, `lista_exibe` and the arrows are the same, and `lista_item` now returns four more lists through the
`MARCA_BANKS` mark: `ITEM_NO_BANCO`, the saved channels of the open bank, and `ITEM_ACTIVE`, `ITEM_ESCOLHE` and `ITEM_NOME`,
the 16 banks, by their position in the folder (`conferir.py`, 3b, checks the order). On bank lists, `na_lista` is just
`n < 16`, so `lista_perto` and `lista_passo` do not change, and a typed number past it lands on bank 16. What touches the
chip stays in `bancos.c`: `banco_liga`, `banco_canal` and `banco_nomeia`.

- **The open bank.** `b[0x14BF3]` (`BANCO_ABERTO`, setting `0x9047`, free by the sweep) holds the bank + 1 in CHANNELS.
  `lista_aviso`, which only runs when an item opens, clears it, and so does `zera_envio`, at boot and on settings. The title
  is written straight to `0x15494`, which the engine only copies outside editing.
- **The warning inside the list.** `VALOR` says which warning it is: 960 `SAVE CHANNEL FIRST`, 961 `NO SAVED CHANNELS`, 962
  `MEMORY FULL`, 963 `VFO ONLY`, and 976 plus the bank `BANK EMPTY`. That last one carries the bank, which is why OK and EXIT
  return to it with no extra state (`lista_cancela`).
- **Why the cursor goes to 0 on a warning.** The engine's line loop, for an item with no display routine of its own, reads
  `opcoes[line]` without checking the maximum on the lines above the base (`0x01E48B6A`). With `VALOR` at 963 and the cursor on
  line 1, SFT-D would read a pointer outside the table. With the cursor on line 0 there is no line above, and the ones below
  stop at the maximum (`0x01E48BDE`).
- **Leaving the warning.** The factory EXIT restores `VALOR` and the type (`0x01E4D50A..0x01E4D51C`), but not the line base,
  `h[0x14C18]`, which editing filled with the warning; the item would lose its "L" until moving in the folder. So
  `b_exit_lista` and the warning's OK go through `menu_vai`, whose `ITEM_MUDOU` redoes it.
- **The cursor in the middle.** The factory OK computes the cursor line as `min(value, 2)` (`0x01E49C5E..0x01E49C72`), and the
  list opened with the channel on the last line. The engine call at the end of OK (`0x01E49C7C`) goes through
  `gancho_menu_redesenha`, which sets it to 1 with a list open. It is the same call `desvio_menu_marca` returns to, and it
  covers the OK that keeps the list.
- **The quick menu.** The quick menu routine (`0x01E4B3A0`) already ends in a `goto` to the factory OK (`0x01E4B412`), with the
  frame undone: that is why the item opens directly. That `goto` now goes to `gancho_menu_ok`, and SAVE with the memory full
  opens on the warning. `pilha.py` now treats `GOTOS_LIVRE` like factory `goto`s, without adding the caller's frame.
- **The names.** `RENOMES` in `montar.py` goes into `ITENS_MUDADOS`, with the factory item index and the new name's symbol. The
  six that the quick menus also show (`RAPIDA_NOMES`) stay in `.livre`, because the factory app.bin does not point from there
  to the paths or the reserve.

Bluetooth, NOISE REDUCTION, LIGHT PWM and RPT TAIL DELAY have no parity: they belong to hardware or functions the UV-17L does
not have. PTT-ID is the opposite: only the UV has it.

## 35. The menu names since v141

The earlier sections use each item's name at the time. From v141 on, the names in the right-hand column apply, the same as the
UV-17L's. The items stay in alphabetical order, so several changed number inside their folder.

| Up to V3.5T | Since V3.6T |
|---|---|
| APRS folder | APRS (SMS) (v143) |
| MEMORY folder: CH-NAME, DELCH, MEMCH | CH MEMORY: CH NAME, DELETE, SAVE (v140) |
| BANKS: BANK, CHANNEL | ACTIVE, CHANNELS |
| SQL, STE | SQUELCH, TAIL CUT |
| BCL, TXP, W/N | BUSY LOCK, TX POWER, BANDWIDTH |
| ABR, MDF-A, MDF-B, MDF-C | BACKLIGHT TIME, SHOW A, SHOW B, SHOW C |
| DTMFST, PTT-LT, S-CODE | DTMF SIDETONE, DTMF DELAY, DTMF GROUP |
| BEEP PROMPT, PF2 LONG PRESS | KEY BEEP, PF2 LONG |
| RP-STE, RPT-RL, SFT-D, TONE | RPT TAIL CUT, RPT TAIL DELAY, TX SHIFT, TONE BURST |
| SC-REV | SCAN RESUME |
| AL-MOD, SAVE (in SYSTEM) | ALARM MODE, BATTERY SAVE |
| R-CTCSS, R-DCS, T-CTCSS, T-DCS | RX CTCSS, RX DCS, TX CTCSS, TX DCS |
| TOT | TX TIMEOUT |
| TTR, TX-A/B/C | TRIPLE WATCH (v142; MULTI WATCH since v202), TX SIDE |

A folder has no text of its own: its name is the key in `montar.py`'s `GRUPOS`, written to `menu_textos`, so `APRS (SMS)` also
became the key in `MENU_MARCAS`, in `conferir.py` and in the preview. The vector grew to 536 B in v143 (it was 528), a multiple of
4 because the pointer lists it holds stay aligned, and 34 B remain in `.livre`. The folder keeps its place, because `APRS (SMS)`
still sorts before `AUDIO`.

## 36. The Morse MESSAGES screen (v144 to v148)

The MORSE folder has **MESSAGES, SPEED and TONE**. MESSAGES opens the same screen as APRS, without CALLSIGN, TO, FILTER and P: what
arrives goes into a list, and `#` opens the message box, titled SEND, with the speed in the footer. The message and SEND, which used to
be items, live in that box. `aprs_rx_grava` is the same loop: the `MORSE` bit of `modo` picks the path, and the frame's `q` holds the
reader's state.

**Sending.** 0.5 s of silent carrier, so the receiver's squelch opens (it takes ~0.2 s, measured on the UV-17L), KA, the text and AR.
Up to v148 it was 0.3 s, and the first send could arrive as `?MESSAGE+`: the likely cause, not proven yet, is the first dash of KA being
cut. `gancho_fim_tx` draws the sending screen before the content: only the word SENDING, through bit 5 of `tela_aprs`'s `aberto`, for
Morse and APRS. The automatic ack does not show it.

**Reading.** Received audio does not reach the processor (v96), and what is left is the BK4819's `0x6F`. Measured in v146d, 49 s every
6 ms, with the UV sending `ABC DEF` at 15 WPM:

| On the air | `0x6F` |
|---|---|
| silent carrier | 12 to 42 |
| 700 Hz tone | a 5-sample cycle, `18 13 3 20 117`, which looks like the meter passing 127 and wrapping around |
| after the tone | falls from ~112 to ~23 in ~100 ms |
| noise, no carrier | 0 to 126 |

On the UV-17L the tone sits at ~87, and that rule does not work here. On this radio a sample of 11 or less, which a silent carrier never
gives, or of 100 or more is tone, and the tone lasts 42 ms past the last such sample. It only counts with the squelch open: bit 1 of
`0x0C` tracks the squelch with the AGC free (the v130 note applies to the APRS mode), and with no carrier it counts as silence. Tone and
pause become dot, dash and end of letter through the unit, which starts at SPEED and moves a quarter of what each element asks. The
number next to WPM is that unit: it starts at SPEED and, alone, does not prove the reading is right.

KA opens the message, and AR closes it at once, even if KA was lost (v149); only with nothing written is it `+`. An unknown code at the
start stays out. Without KA, a message only counts with 3 or more letters and 2 per word on average: speech also crosses the limit, but
comes out as loose letters. The screen moves word by word,
when there is time before the next tone. Every message enters the history, even a repeated one: the 30 s copy filter is APRS only.

**The reboot on OK (v145).** With `MENU_TIPO` at 7 outside editing, the menu engine calls the item's `+0x13` (`exibe`) as a function, at
`0x01E48DE6`, and the MESSAGES item has a data table there. The box clears `MENU_TIPO` on OK and on cancel.

**Why nothing showed up (v147).** v147d recorded the screen's real loop: `0x6F`, the squelch and the clock of each step, with the speaker
open (key 0) and closed (key `*`), and the reader's state at the end. The step was 6 ms on all 3967 turns, both captures read
`KA ABC DEF AR` on the PC, and the text was in the radio's memory. The loss came afterwards: sectors `0xD8000` and `0xD9000` still held
the `RAW1` captures from v92, `hist_abre` accepts no sector that is neither erased nor its own, and with `hist` at -1 `hist_grava`
writes nothing. The Morse history now erases what is not its own and starts over, because the range is free in the section 3 map. The
APRS one still refuses.

**The speaker (v148 and v149).** Both MESSAGES screens are silent, with or without a signal: the factory loop, which would open it, does
not run here, and entering closes it with SQUELCH on. With OFF it stays as it was, open. Both v147d captures read the same, so this does
not change the reading.

**The blank text (v149).** The card went green and empty in place of what was arriving, and the text only appeared at the end. The real
loop, run on the PC with the capture, asked to draw the right text, and the compiled code passed the right address. `le_linha` chose
between RAM and flash by `a >= 0xC0000`, and there is RAM data at `0x10F0D0..0x10F1C4`. If the task's stack sits above that limit, the
text was looked up in flash, the record's `0x5A` did not come back, and the line stayed blank. Now only `0xD0000..0xDFFFF` goes to flash.
The stack address was not measured: the radio is what confirms it.

**The green LED (v149 and v151).** v149 called `0x01E40CD2(b[0x15E42], 1)`, which comes right after opening the audio in the factory loop
(`0x01E47BF2`), and took the routine for the LED because of its place. That was wrong: it selects the RF path (1 RX, 2 TX, 0 off), and the
`0x01E40CAC` it uses is the BK4819's `0x33` GPIO. With 0 at the end of the carrier, the radio could go deaf to weak signals with SQUELCH on.
v151 removed the call. Apart from it, the factory sequence on squelch open only touches the audio and the two amplifier pins, and the LED
should come from them: `rx_portadora` calls `PEDE_AMPLI` (`0x01E39E2C`: 5 asks, 6 releases) and `AMPLI` (`0x01E39CFC`) when the carrier
changes, with the state in bit 7 of `TELA_APRS`, and the chip's audio stays closed (`AUDIO_DO_CHIP`, `0x01E39E22`), which keeps the speaker
silent. The owner did not bring the defect up again, but did not confirm the LED, and that stands as unproven.

**The box (v149).** The APRS one opens with the last message, like the Morse one, and the first key replaces all the text: that is the
factory editor's `0xAA` mark.

**`#` and MENU EXIT TIME (v151).** The MESSAGES screen runs inside the menu's OK, and the tick (`0x01E41954`) keeps counting down
`h[0x14680+709*2]`. At zero, `0x01E46B14` closes the menu as soon as the factory loop comes back: that was `#` after a long time, which fell to
the main screen through a black screen with a line across it. On leaving the screen, `TEMPO_MENU` (`0x01E484F8`) re-arms the time.

**One click (v151).** Both MESSAGES items carry `MARCA_DIRETO`: `menu_ok_item` sets `MENU_EDITANDO` to 1 and calls the factory OK only once,
because the set does not use what opening does. In the folder, the item's value is `OK TO LISTEN`, like on the UV-17L.

**MO (v151, v153 and v154).** The factory routine puts 5 in `MODO_TELA` at `0x01E45344`. The patch at `0x01E4534C` turns the carrier test of
the watch side into nops, and the path is always the one at `0x01E3FDE4`, which returns to the side in focus. The one at `0x01E45382` makes
the meter start empty. The bar had two blocks: `medidor_s` waited for `b[0x14690]` to reach 5, and it only counts in state 3, which MO
skips (`ESTADO_RX` at 5); and `b_sinal` only drew in screen modes 0 and 3. v153 solved the first, and v154 the second.

**PF3 LONG and the flashlight (v152).** `0x14BDA` (`0x902E` on the cable) is the fourth PF byte: startup accepts up to 8, and the factory does
not read it. 0 is MO, and 8 the flashlight. The factory sends the long code at 1 s, and `lanterna_tecla` takes the key before that, on turn
98. While lit, bit 7 of the byte marks the state, and bits 6:4 keep the previous BRIGHTNESS. It is a state, not a loop: the signal loop goes
on, and PTT transmits. `desvio_envia` (`0x01E3ADBC`) holds back sending to the LCD while it is lit, and the white stays, on TX or anything else.

**Space.** `.sons` is entries 0..117 of the path table (`0x01E5E8FC..0x01E5EAD4`, 472 B), which the queue has not read since the patch at
`0x01E40628`: only the read at `0x01E40636` points to the range, and it adds indexes from 118 up. `.fim` goes in front of `.text`, in
the area at the end of the image, and the box lives there. Factory item names with no pointers are the `.mortos1` to `.mortos10` areas (v152, 422 B in 10 pieces, from 14 to
104 B; `montar.MORTOS` lists them and `conferir.py` checks them). In v154 2 B remain in screen B, 4 B in `.sons`, 6 B in `.reserva`, 6 B in
`.fim` and nothing in `.caminhos`: a new feature here needs space freed first.

On the air, measured by the owner, the BJ reads up to 15 WPM, and the best tone is 700 Hz. At 20 WPM the dot and the pause are 60 ms, and
the pause nearly vanishes in the 42 ms the tone lasts past the last sample.

## 37. Tempra Link's cable, Bluetooth and room for the remote control (study of Nov 17)

The BJ's Tempra Link (`tempralink/`) uses all of section 4: the magic, `F`, the cipher, the 64-byte `R` and `W`, `E`
and the 24-bit extended command. Two things about the extended command are recorded in it:

- **What the extended command writes** is only `0xC1000..0xD5FFF` (`gancho_cabo`): banks, WATCH, VFO C, Morse and APRS.
  The logo (`0x10000`) can be read but not written: the radio acknowledges and writes nothing. The comment in
  `tools/cabo/logo.ps1`, which had the logo writable since v13, was wrong.
- **0x9000 comes from RAM** (section 4), so a radio whose settings changed since the read shows up as a conflict, and
  the program does not overwrite it.

What follows was **read in v155's code, with no test on the radio**, by a survey for the remote control.

**Bluetooth is BLE GATT.** The ATT table at `0x01E61512` has service `FFE0` (characteristic `FFE1`, handle `0x15`, read,
write and notify; `FF31`, a 20-byte write that counts as an authentication; and `FF32`, notify) and JieLi's service
`AE00` (`AE01` write and `AE02` notify). A write to `FFE1` (handler `0x01E4E272`, a `tbh` by handle) calls `0x01E41706`,
which copies the bytes into the **same buffer** as the cable and runs the same magic search (`0x01E41762`); the answer
goes out as a notification on handle `0x15` (`0x01E4E884`). Classic SPP does not reach that buffer: only `0x01E4B438`
(the UART) and `0x01E41718` (BLE) write to it. Any BLE write sets `b[0x153A0] = 1`, and the UART is then ignored
(`0x01E4B47C`) until the session ends (`0x01E4BAB8`) or power-up (`0x01E56B04`).

**The Bluetooth name** (v179; checked in the disassembly, and on the radio in the PC's search). The stock
`walkie-talkie` is 13 bytes at `0x01E600F4`, the only copy in `app.bin`, and only two places load that address, both
copying 13 fixed bytes (`rep 13`). At `0x01E3CEC8`, building the advertisement at `r7 + 1072`: the flags (`02 01 06`),
the list of 16-bit UUIDs (`03 02 E0 FF`, the `FFE0`), the name (`0E 09` and the 13 bytes) and manufacturer data (`07 FF
11 02` and 4 bytes), 30 bytes in all; the scan response carries the name again (`0E 09` and the same 13 bytes, 15
bytes). At `0x01E56C00`, the copy to RAM `0x716C`, which is probably the name read on connection. The length (the `14`
in `0E`) is an immediate in both, so the new name must be 13 letters: v179 writes `BJ8300-TEMPRA` in its place, through
the `TEXTOS` list in `montar.py`, with no code. Since v213, the advertisement comes from the copy in RAM, and the name
follows KEYPAD ([section 74](#74-what-the-owner-found-on-the-radio-on-dec-30-v213)).

**The queue for what goes out over BLE** (v180; checked in the disassembly, and on the radio the screen came over
Bluetooth). Sending the notification on handle `0x15` (`0x01E4E884`, JieLi's `app_send_user_data`) asks the library how
much fits (`0x01E4E7F2`, command 9, `ATT_VAILD_LEN`) and sends only what fits: the rest returns 1, and nobody looks. The
library keeps what is going out in a queue, opened on each connection at `0x01E4E4D0` (command 7, `ATT_SEND_INIT`) with
the 947 B buffer at `0x13BC4` and MTU 247; it splits it (`0x01E0A4B0`) into 188 B of control, the MTU (where the packet
is built) and the queue, the rest: 512 B. How much fits (`0x01E0A33C`) counts 6 B more per packet, and the MTU exchange
leaves the packet at the smaller of the two, the phone's or its own (`0x01E10C2A`). The remote's answer (9 B) and the
portrait (516 B, in 26 pieces of 20, `firmware/src/remoto.c`) go out at once and would take 687 B: with 512, the last 7
pieces, with the checksums, were lost, and no portrait ever arrived whole over Bluetooth (the state, a single packet,
did). v180 replaces the `r0 = 247` at `0x01E4E4D6` with `r0 = 23`, and the queue grows to 947 - 188 - 23 = 736 B; the
packet stays at up to 23 B, and the portrait already goes out in 20. `conferir.py` checks the sum against the size in
`retrato.h`. One portrait fits at a time, with 49 B to spare, and Tempra Link asks for the next one only after the
previous one arrives.

**Outside a session, the UART only looks for the magic.** The interface loop (`0x01E4B416`) reads the UART every turn,
up to 72 bytes, into `0x16671 + h[0x1666C]`; with 7 bytes or more it calls `0x01E3FD12`, which looks for `G` and
compares 7 bytes with `0x01E5BE40`, and without the magic it clears the buffer. The programming session stops the
radio (`MODO_TELA = 8` and the session screen), so it cannot serve a remote control: that would have to come in
through the call at `0x01E4B4B4`, with its own frames, letting the rest go on to `0x01E3FD12`.

**The room.** About 50 bytes are left today. Without removing any feature, there is code the hooks already left with no
caller (checked with four reachability variants, including data pointers to the RAM code): leftovers of the stock
spectrum routines, about 1 KB in pieces of 32 to 174 bytes; the stock functions only the old menu table pointed to,
556 bytes; and leftovers of G.729 and MP3, 196 bytes. A minimal remote control (key, PTT and status) was estimated at
about 150 bytes, and with the screen mirror at about 340; the free RAM for its state would be `b[0x14BED]` and
`b[0x14BEE]`. None of it became firmware: every piece needs its proof in the disassembly before it is reused. (It
did in v156, with the proof: section 38.)

## 38. Remote control (v156 to v161)

The remote control lives in `firmware/src/remoto.c`, entirely in the free G.729 and MP3 range (`.livre`). To make
room, ten `mensagem.c` routines moved, unchanged, into stock code that the spectrum hooks left with no caller
(`mortos11` to `mortos20` in `bancos.ld`). The proof that they are dead disassembles the end of `app.bin` (from
`0x6AC0C` on, the part copied to RAM) at its own address, `0x02000000`: at the flash address the calls from there do
not show, and seven ranges that looked dead were alive. The protocol and the bits are at the top of `remoto.c`; this
is what the firmware showed.

**The hooks.**

- **The PC frames** land in the session buffer. Both calls to the PROGRAMBT11U matcher (`0x01E4B4B4`, the cable, and
  `0x01E41762`, BLE) go through `remoto_cabo`, which looks for the newest `'~' 'R'` frame and returns 0; with no frame,
  it goes on to the matcher, and CHIRP works as before. The cable loop (`0x01E4B46E`) reads up to 72 bytes at a time
  and, with 7 or more, calls the matcher; if it does not return 1, the count is zeroed (`0x01E4B4F8`). That is why the
  PC sends plain frames twice (a cut frame shows whole in the second copy) and a screen slice request only once: two
  copies could be served twice.
- **Keys.** Both key reads in `mensagem.c` (`0x01E43D50`) go through `remoto_tecla`, which returns the remote key when
  no key is pressed and sends the 9-byte reply. The stock key machine (section 24) wants the same key in 3 reads 10 ms
  apart, and the short press fires on release, from the table at `0x01E60369`; there `1` and `0` have their own events
  (`0x60` and `0x22`), which become digits at `0x01E4635C`. With the backlight off, the first key only turns it on:
  measured through the remote, the first press after idling changed nothing on screen, and the next one did.
- **PTT.** The five runtime reads (`call 0x01E001BA(12)` at `0x01E40DEA`, `0x01E43C0A`, `0x01E43EBE`, `0x01E46E78` and
  `0x01E47988`) go through `ptt_porta`, which keeps r2 and r3. **PA12, the PTT, is also the RX wire of the cable's
  serial port:** in v156 the PC frames pressed PTT (the radio transmitted from the 5th frame on; opening the port
  without sending does not transmit). Since v157, with the remote on over the cable, the PTT is the frame's only.
- **The mirror.** `desvio_envia` (`0x01E3ADBC`) calls `remoto_envia`, which writes each window line straight into the
  UART ring (`0x151AC`, 2400 B), with the same lock as `0x01E41676`.

**The UART output does not move while the screen draws.** `0x01E41676`, which puts bytes in the ring, only locks,
copies and unlocks. The ring is drained by `0x01E4DFB6`: it takes up to 1200 B into the `0x16A82` buffer and calls the
device write (the pointer at `[0x14784]`, + 20). It is called by the end-of-send handler (`0x01E4DFFA`) and by a
periodic tick (`0x01E4E074`), and, measured on the radio, neither runs in the middle of a redraw: the whole screen
drawn at once carries only 28 lines (2048 B), at 115200 and at 460800, and a key that changes the screen carries 25 to
34 lines. v157 waited up to 250 ms for room in the ring, with the radio stuck and the output too (only the top of the
screen reached the PC). Since v158 a line with no room for the worst case (160 runs, 488 B) is dropped at once, and the
loss is flagged.

**The whole screen, in slices (v158).** The PC asks for a node of a tree of the 128 lines, in the frame's 5th byte (1
is the whole screen, `n` has children `2n` and `2n + 1`); the radio redraws the whole screen (`0x01E44812`, the main
one, or `0x01E489E0`, the menu) and sends only the node's lines. A slice that does not fit is split in half, down to 4
lines (the worst case, 4 × 488 B, fits). Measured: the main screen is 8.3 KB and comes in 8 slices of 16 lines, in
1.3 s at 115200 and in 0.73 s at 460800; each slice takes about 65 ms to its first line. A compression (the color from
two runs back in a single byte) would bring lines to 58% of their size, measured on the real screen, and was left out
for lack of room.

**The flags (v159).** Bit 6 of `CONTA` says the last slice did not fit; bit 5, that the mirror lost a line since the
last reply, which the reply carries (bit 5 of the side byte) and clears. In v158 it was a single flag, and the next
slice cleared it: with a key pressed in the middle of a whole-screen pass, the PC ended with a stale piece. The watchdog
timestamp went down to 5 bits (16 to 31 ticks of 64 ms: bit 4 of the elapsed time).

**The side as raw bits (v159).** The reply carries the WATCH view, B in focus, dual watch stopped on the other side and
the rotation with the third in place, and the PC works out the letter the meter measures (`remoto.c` got 14 B smaller
than in v158).

**The cable's serial port at 460800 (v160).** Boot starts the UART through `0x01E4381A(baud)` at `0x01E54A92`, with
`r0 = 0xE100` (57600) in the instruction before. That 4-byte instruction's immediate is `(0x80 | the low 7 bits)`
rotated right by the high 9 bits of the halfword: `0c61` gives 57600, `0be1` gives 115200 (the UPDATE mode's, at
`0x01E4C092`, which stays) and `0ae1` gives 460800 (checked with the JieLi assembler). v157 went to 115200 and v160 to
460800, which worked on the radio; `conferir.py` checks the value through the immediate and that UPDATE mode stays at
115200.

**v161 (not tested on the radio).** The backlight does not go off with the remote on: `gancho_luz` was already on the
only call that turns it off (`0x01E46578`). And the slice is not redrawn in the middle of digit entry (`b[0x14A35]`,
the digits typed): the whole screen shows the normal side, because only the entry routines show the digits
(`tela.c`), and the entry vanished from the display in under 1 s, from the PC or from the radio's keypad. It was not
lost inside (the whole screen only zeroes `b[0x14685]`, which is 2 during TX).

## 39. The screen portrait, the dark screen, ROGER CUSTOM and the menu's dead routines (v162 to v165)

**The portrait (v162).** Section 38's mirror sent the screen in pixels, and a whole screen took over 8 KB. The
portrait sends what the screen reads: the values it asks `bancos.c` and `mensagem.c` for, what it reads from the data
chip (the start and the name of the third's channel, the radio memory's name) and 22 RAM ranges, about 500 B with
Fletcher checksums, in 20 B pieces (what a BLE notification carries with no negotiated MTU). The ranges come from
`firmware/previa/retrato.py`, which runs the preview's scenes with an instrumented `RAM()` and adds the code's constant
addresses and the tables read by index; it writes `src/retrato.h`, with the version (one byte of the sha256 of the
ranges and the menu tables). The PC draws with the same code (`tela.c` and `telas.c`) on top of the preview's machine
(`firmware/previa/maquina.c` and `tela_pc.c`), compiled by zig for Delphi (the 32 and 64-bit `.obj`) and for Android
(the `.so`). `tests/teste_tela_pc.py` turns every preview scene into the portrait the firmware would send and checks
the PC's drawing against the preview image: 91 scenes identical pixel by pixel, and the 6 MESSAGES boxes identical in
their area. What the firmware draws from parameters stays out: the spectrum's columns, the APRS and Morse screen
(their loop draws the history from flash, and the signal loop, which sends the portrait, is stopped), and the radio's
seek and startup. The QT scan's state (running or stopped) is `b[0x148D0]` (`[0x14680 + 592]`, written at
`0x01E46FE6` and `0x01E474FC`), read from the disassembly and not proven on the radio.

**Who sends the portrait.** `remoto_tecla` answers and, with the screen requested, marks the portrait pending (bit 5
of `CONTA`); `remoto_retrato`, called by `gancho_teclas` in the signal loop, sends it. `remoto_tecla` also runs deep
inside Morse (`mensagem.c`'s `tecla()`), where only 184 B of stack were left, and the first version, which sent it
from there, went 60 B over.

**The menu (v163).** The menu pointer (`b[0x14BF4]`) holds the address of this build's `menu_tabela`
(`0x01E2AA74` in v163), and the preview uses `0x01E30000`: with no match, `menu_nivel` said "outside" and the PC drew
the stock menu, without the folders. The portrait carries `menu_tabela`'s address in the values, and the PC moves the
pointer to the same place in the preview's table. The differential test missed it because it built the portrait from
the preview's RAM; since then it puts the pointer at the address from `build/simbolos.txt`, and the 52 menu scenes
depend on it.

**The dark screen (v164 and v165).** In the signal loop (`0x01E464E4`), every key event calls `0x01E3951C`, which
lights the backlight and reloads the ABR time; with the backlight mark (`b[0x15386]`) at 0, the event is dropped
(`b[r3] = 255`): that is why, when dark, the first key only lights it. Frame bit 4 becomes bit 6 of `CONTA` (DARK),
and a key on the radio itself, bit 7 (AWAKE). With DARK, the backlight stays on for the firmware and the PC's keys
work at once, but `luz_ciclo` gives 0 to the PWM (section 23); with AWAKE, the screen lights for the ABR time, and
`gancho_luz`, on every pass with the ABR expired, clears it and reapplies the backlight. `gancho_teclas` reapplies the
backlight on every pass (in `remoto_retrato` the call went 16 B over the stock stack, on top of its 80 B frame), and
the watchdog clears DARK along with REM. In v164 AWAKE stayed until the end of the ABR, which every PC key reloads: the
woken screen did not go dark again with a new request. In v165 AWAKE only stays if DARK was already set (a new
request darkens at once), and the reply carries DARK with AWAKE in bit 7 of rem, which the older PC ignores (it would
reject the side byte above 63).

**ROGER CUSTOM (v164).** Value 5 at `0x9017`; the BEEP path's branch (`0x01E4461E`, "if 0, skip", section 12) already
takes it to `gancho_roger_tons`, which calls `roger_custom`. The notes live in sector `0xDA000`, free in the map:
"BCO1" (the mark `MARCA_DE` gives every address that is not another record's), the count, a spare byte, 32 notes (Hz
and ms, u16) and the checksum, 136 B. The checksum is the sum of the 16-bit words plus `0x1234`: the other records'
one (`soma = (soma << 1) + byte`, in 16 bits) only sees the last 16 bytes, and `tests/teste_roger.py` showed a
corrupted byte at the start getting through; the older records keep theirs, so as not to invalidate what is stored.
The whole record on the end-of-TX stack went 16 B over the stock one, so it is read note by note, twice: one pass
checks the mark, the count, the checksum and the total (up to 3 s, which bounds the TX), the other plays. The Tempra
Link checks each note's range when writing. The cable's extended write window (`gancho_cabo`) goes up to `0xDAFFF`.

**The menu items' dead routines (v164).** The stock menu table died in v43 (`.reserva` lives in it), and with it the
routines only it pointed to: the get, set and display of the items that left the menu or got new routines in the new
table.

| Range | Items | B |
|---|---|---|
| `0x01E3E25A–0x01E3E32C` | Zone Or Channel: set | 210 |
| `0x01E3C6E8–0x01E3C7AA` | CH-NAME: display and get | 194 |
| `0x01E3C7BE–0x01E3C82E` | CH-NAME: set | 112 |
| `0x01E3CDAA–0x01E3CDE2` | LANGUAGE: display | 56 |
| `0x01E39928–0x01E39956` | VOICE: get and set | 46 |
| `0x01E3D0E0–0x01E3D10C` | NOISE REDUCTION: get and set | 44 |
| `0x01E3C91E–0x01E3C946` | ROGER: get and set | 40 |
| `0x01E3C9A8–0x01E3C9D0` | LANGUAGE: get and set | 40 |
| `0x01E3D058–0x01E3D06C` | SCRAMBLE: get | 20 |
| `0x01E3E242–0x01E3E256` | Zone Or Channel: get | 20 |

Each range runs from the routine's entry to the next entry, and the instruction before it is a return or a goto. The
proof, on the stock image and the built one: no 2 or 4-byte branch from outside lands inside (those of the RAM copy
at its own address, `0x02000000`, and ours from `bancos.dis`), and no 32-bit value, at any offset, points inside,
except the stock table itself. `conferir.py` (2j) redoes the value and 4-byte branch checks on every build. The two
patches for `nome_tamanho` and `nome_para_editor` (v52) were inside the stock CH-NAME get and left with it
(`nome_para_editor` too). The ranges take routines only our code calls (2b rejects the ones the firmware calls):
`roger_custom` in 21, `meu_indicativo` in 22 (v165), and `grava_registro`, `soma_de` and the beeps in 23; the others
keep the stock bytes (`montar.py` and `conferir.py` accept an empty range).

## 40. Bluetooth during TX, the scan at the UV-17L's pace and THRESHOLD (v166 and v167)

**Bluetooth during TX (v166).** The start of TX (`0x01E41212`, inside `0x01E41022`) calls `0x01E3CFD6`,
`ble_module_enable(0)`, when BLUETOOTH is ON (`b[0x14B89]` = 1), and its end (`0x01E473D4`) calls `0x01E3CFD2`,
`enable(1)`; the BLUETOOTH item's set is another routine (`0x01E3CFDA`). `enable(0)` closes the link with reason
`0x13`: the phone saw it drop 29 to 75 ms after every PTT, from the radio or from the app, and the app's PTT lasted 1
s (the remote's watchdog, section 38). The factory's reason is not in the code (saving power, or the BLE radio in the
TX audio). In v166 the call at the start goes through `ble_tx` (`remoto.c`), which only turns it off with no open
link: the link's handle is at `h[0x146D2]`, 0 with no link; and `enable(1)` at the end does nothing with the link
open (`0x01E3CE3E`). Turning the whole Bluetooth off (`0x01E4F420`) is another path: only key event 133
(`0x01E55740`) and power-up call it.

**The stock scan.** The signal loop (`0x01E4622A`) splits the work into 10 phases (`b[0x14612]`,
0 to 9; the tbh at `0x01E469EC`). Phase 4 runs the scan task (`0x01E46AC0`) in screen modes 3 (scanning channels and
the VFO) and 11 (the NOAA one; `b[0x1533D]`); phase 9 (`0x01E46C1E`) only does something in mode 4, and phase 0 leads to the slow
dispatcher (`0x01E46A38`). The task's step is at `[0x148BC]`: 1 measures the squelch (`0x01E44818`: bit 1 of
register `0x0C`, or 1 with SQL at 0), 2 and 3 are the resume, 4 advances and 5 stops. The advancing routines
(`0x01E458E4` in mode 3, `0x01E45A42` in 11) return without doing anything while `h[0x14618]` is not 0 and, after
advancing, set it to 2; the 100 ms tick (`0x01E417B4`) counts it down, and only outside TX (`b[0x1533C]` = 0). Hence 3
to 5 channels a second, on channels and on the VFO. Holding the arrows is fast because the key handler zeroes
`h[0x14618]` and calls the advance directly.

**The v167 scan.** `desvio_busca_fase9` (`tela.c`) replaces the first 4 bytes of phase 9 (`0x01E46C1E`, "r0 = r9; r0 =
b[r6+r0]", which reads the mode): in modes 3 and 11 it goes on to phase 4's task (`0x01E46AC0`, which reads the mode
again), with the same registers, since both cases come from the same tbh; otherwise it returns to `0x01E46C24`. And the
2 of both advancing routines becomes 0 (`0x01E45946` and `0x01E45A7C`). The task runs twice per loop round, and each
channel got a single measurement, on the call right after tuning: that is why the scan did not stop (section 41). In the task, the steps other than 1 and 4 only go to the
mode 11 and 17 checks and to the end (`0x01E4772E`); the resume (SCAN RESUME stopped on a signal) waits for the 50 it
puts in `h[0x14618]` itself, counted by the 100 ms tick, and the 0 from the keys and from the end of the scan stays as
it was. Measured in the code only.

**THRESHOLD (v167).** The settings' `0x9022` (`b[0x14BCE]`) is neither read nor written by anything stock: no access
by base and offset, no 32-bit pointer and no 16-bit offset (1358) to it, and the power-up sanitizer only looks at
`0x14BD7` to `0x14BDD`. CHIRP's `rt900` driver calls it `unused_9022:7` and `tailcode:1`. THRESHOLD keeps `0xD0` +
S - 1 there, and reads S1 otherwise (the erased flash's `0xFF`, older images' 0). `busca_sinal` (`bancos.c`) replaces
the two squelch measurements that decide to stop (step 1: `0x01E46AEC` in mode 3, `0x01E46F20` in 11): with the
squelch open and a THRESHOLD above S1, a signal below the chosen S counts as silence. The S is the bar meter's (section
27: S n with 2n - 1 segments or more), through `medidor_s`'s arithmetic without its conditions (`segmentos_rssi`),
because the meter only measures while the radio is receiving and the scan measures right after tuning. The resume's
measurements (`0x01E46EAA`, `0x01E46EC2`, `0x01E46F46`, `0x01E46F5E`) keep the squelch. The stock firmware opens the
audio, through another path: below THRESHOLD, a short click before skipping is possible, and was not tested.

**Room.** The item takes one more slot in `menu_tabela` (97, of 28 B). `segmentos_rssi` (94 B) went to dead range 22
(section 39), with `meu_indicativo`; and for `.livre` to fit, `mensagem.c`'s `linha_poe`, `troca_par`, `editor_texto`
and `fcs`, which only our code calls, went to ranges 24 to 27. 18 B are left in `.livre` and 114 B in `.text`. The
portrait changes version (195 to 57), because the version covers the menu tables.

## 41. The wait per channel, the channel number while scanning and the short asterisk (v168 and v169)

**Why the v167 scan did not stop.** In the scan task, step 1 measures the squelch: open, the count (`b[0x14691]`;
`b[0x14695]` in mode 11) goes up, and the scan stops on the fourth open measurement in a row (`0x01E46AFA`,
`if (r0 > 2)`, to `0x01E47748`); closed, it calls the advance (`0x01E46EB6`, `0x01E46F52`) and zeroes the count. Stock,
the advance returns without doing anything while `h[0x14618]` is not 0, and the 2 it puts there itself kept each
channel for 100 to 200 ms, measured more than once. v167 zeroed that 2: the first "closed" already moved to the next
channel, and each channel got a single measurement, right after tuning, before the chip's squelch opened (the BK4819's
squelch open delay, in `0x4E`, comes from the factory as `0x3815`, with field 13:11 at 7). On the radio, the scan did
not stop even on an S9+60 signal, and moved about two channels for each one of the UV-17L's: the signal loop's round
is much shorter than the 10 ms per phase section 40 assumed.

**The wait in milliseconds (v168).** The clock at `b[0x14810]` moves 2 on every timer interrupt (`0x01E51364`, with
`b[0x14814]` on), and the stock `ESPERA_2MS` (`0x01E36286`) waits `2n` on it: it is milliseconds. The
`r0 = 2; h[r4+0] = r0` inside both advances (`0x01E45946`, `0x01E45A7C`) becomes `call busca_sintonizou`, which keeps
the tuning time there (the low 16 bits, odd, never 0) and returns 0; the advance's return comes right after, and no
caller reads r0 (the task writes it at `0x01E46EBA` and `0x01E46F56`; the arrows then call `0x01E40BE6`, which writes it
too). In steps 1 and 4, `gancho_scan` (the one that already asked for a redraw on every channel, at `0x01E46EB6`) and
`noaa_avanca` (new, at `0x01E46F52`) only leave the channel once the kept time is `ESPERA_CANAL` ms old, and zero
`h[0x14618]` so the stock lock lets the advance through; until then the measurements go on, and the redraw is only
asked for when the channel leaves. In steps 2 and 3, `h[0x14618]` is the resume: stopping on a signal puts 50 there in
TO and CO (`0x01E480D8` and `0x01E46ECC`) and 10 in SE (`0x01E480C8`), and the advance keeps the stock lock. The 100 ms
tick takes 1 off the kept time (the wait gets 1% shorter), and the arrows (`0x01E4C2F4`, `0x01E4C30C`) zero
`h[0x14618]` and call the advance, which keeps the time as in the scan. Mode 11 is the NOAA scan (the advance cycles
`b[0x14BD3]` from 0 to 9, the 10 weather channels). With 100 ms, v168 stopped on the signal, and from channel 003 it
went to 022 in the time the UV-17L went to 033. v169 uses 60 ms, like the UV-17L. `tests/teste_busca.py` runs the scan
block of `bancos.c` (with `gancho_scan`) over an imitation of the stock task taken from the disassembly: the time per
channel, stopping on a signal that opens before the wait, the TO resume, the arrow and THRESHOLD.

**The channel number while scanning.** The name and the frequency changed on every channel, but the number stayed at
the starting channel (since the new screen): while scanning, the advance loads the channel with `0x01E40B9E(1, 0)`,
which returns at `0x01E40BC4` before writing the side's `CANAL` (`0x01E3A42A`). The channel the scan visits is
`h[0x15E3C]`, and the side only gets it when the scan stops (`0x01E40B9E(0, 1)`, on the stop by the keys and by PTT).
Since v168, with screen mode 3 and the side in focus on a channel, the screen shows `h[0x15E3C] + 1`, and the portrait
gets its range (23 ranges, version 141).

**The short asterisk.** Screen mode 3's keys fall into the tbh at `0x01E4BD72`, with events 19 to 28: short `#` (24),
25 and long `*` (28) go to the stop (`0x01E4BD88`), and short `*` (23) went to the case that does nothing
(`0x01E4C49E`). The events come from the tables at `0x01E60369` (short press) and `0x01E6037B` (long), plus the key's
raw code (`*` is 9). In v168, event 23's entry (`0x01E4BD7C`) goes from `0x395` to `0xA`, the stop's, the same as short
`#`; `conferir.py` (4y) checks both.

**Room.** `.livre` did not fit by 30 bytes with the new `tela.c` code: `mensagem.c`'s `volta_fim` (34 B, only our code
calls it) went to dead range 28 (section 39), and 4 B are left in `.livre`. The new `bancos.c` routines stay in
`.text`.

## 42. Flashing the firmware over the cable (the BinTalk protocol)

The maker's flasher (`tools/anc-bootloader/BinTe ANC Bootloader.exe`, the BinTalk V1.1 window) is a .NET program, and
the protocol came out of its CIL (`KDH_Bootloader.BootHelper`, `PackageFmt` and `BootHelper.Decrypt`); the packets of
`PackageFmt.Packing`, called through reflection, are the test vectors. `tempralink/GravadorBJ.pas` does the same, and
Tempra Link's Firmware page uses it.

**The packet**, both ways: `AA 55`, the payload length (2 bytes, low first), the payload and the CRC16-XMODEM
(polynomial `0x1021`, start 0) of everything before it, also low byte first. The payload's first byte is the command.

| Direction | Payload | What it is |
|---|---|---|
| PC → radio | `06` | start (the Update button) |
| | `01` + speed (4 B) | 10000 twice, then the working one (115200) |
| | `02` + address (4 B) + n (4 B) + the bytes | the requested piece of the `.anc`, without the KDH layer |
| | `03` | the end |
| radio → PC | `01` | ready: one step forward |
| | `02` + address (4 B) + n (4 B) | asks for n bytes of the file from the address |
| | `03` | finished |
| | `04` | asks for the `03` |

**The conversation.** The serial port opens at 9600 8N1, no flow control, with DTR and RTS on, and the PC sends `06`.
Each `01` from the radio is a step: on the first (UPDATE mode answered) the PC sends `01 10000` and switches the port to
10000; on the second (the speed took) it sends `01 10000` again, and the radio asks for the loader in pieces; on the
third (the radio jumped to the loader) it sends `01 115200` and, 20 ms later, switches the port to 115200; from then on
`01` is only progress, and the PC sends the last built payload again. The radio decides what to write, asking for the
file's pieces: the loader and one of the six flash images, about 1/6 of the file, which is BinTalk's progress
arithmetic. Near the end of the file the PC sends what there is, with the payload of the requested size padded with
zeros and n holding the bytes that came from the file. At the end the radio sends `04`, the PC answers `03`, and the
radio finishes with `03`.

**The timing.** BinTalk has a 2 s timer that starts running, that sending starts if it is stopped, that `AA` restarts
and that a valid packet stops; without a valid packet in 2 s, the last packet goes again, up to 5 times, and then
"Failure". Tempra Link does the same, with two differences: a command BinTalk does not know (which would leave it
waiting forever) also counts as no answer, and the whole flash has a 15-minute limit. It changes the speed with
`SetCommState`, without closing the port (BinTalk closes and reopens it). And it only reads the serial port when the
state waits for bytes that have not arrived yet: a read waits up to 20 ms for the first byte, and with the radio's
request whole in the queue each processing step waited that time for nothing, about three times per request, with the
radio stopped waiting for the answer (the tests' simulated radio checks that no empty read is left). Cancel only works before the radio answers:
after that, stopping halfway would leave the loader waiting, and the window does not close while flashing.

**Checking the `.anc` before flashing.** `ConfereAnc` redoes what `firmware/scripts/jlfw.py` checks: the size of the
BJ-8300 `.anc` (4063840 bytes, the factory one and this project's); the KDH layer (`BootHelper.Decrypt`: KDHT and RBGI
per 1 KB block according to block % 3, on blocks 2 to n-3); the UFW header with its CRC and the entry table's; the
AC695X chip; every entry inside the file; the six flash images (types 0 and `0x20` to `0x24`) with their CRCs; the chip
key, found in the `app_area_head` entry of the first image's directory; the CRC of each of the other entries, decrypted
through SFC with that key; and in `app.bin` the BJ-8300 hardware tag (`V01T32`) and the version (the VERSION item's
text, at offset `0x5FC10`: `V0.12` on the factory one). The factory one passes the same way, and it is how one goes
back. A byte changed anywhere in the file, one byte short and the empty file are refused (tested). A download from
GitHub is checked first by its size and the SHA-256 GitHub gives; the factory one, by the SHA-256 fixed in the program
(`49525854…`).

**The radio's firmware, over the cable.** The version itself does not come over the cable: the firmware does not live
on the data chip (section 3), and reading the processor's memory left in v111. What the conversation shows is whether
it is the factory one (the extended read answers with the requested size) or TEMPRA, and the speed it answered at gives
the range: 57600 up to v156 (V3.7T or older), 115200 from v157 to v159 and 460800 from v160 on. The exact version is on
the radio, in SYSTEM > VERSION.

**What was tested.** The packets against `PackageFmt.Packing`'s; the whole conversation against a radio simulated in
UPDATE mode (`tempralink/testes/SimuladorUpdate.pas`: the speeds in order, the requested pieces equal to the file, the
`04` and the `03`, a lost answer, a bad CRC, an unknown command, a mute radio, one that goes quiet halfway and
cancelling); checking both `.anc` files; the radio's firmware over the simulated cable; and the release and the
downloads against the real GitHub. **Flashing through Tempra Link has not been tested on a radio yet.** What the radio
does when flashing stops halfway is not known either; what is known is that the PTT2 + shortcut combo brought the
radio back from a bootloop (history).

## 43. The version over the cable and compatibility (v170)

Up to v169 the firmware told its version to nobody: the VERSION item showed V3.7T on every test build, and over the
cable all one could tell apart was stock from TEMPRA (from the reply to the extended read) and a version range, from
the serial speed; over Bluetooth, not even that. From v170 on the version lives in one place, `firmware/src/versao.h`:
`montar.py` writes it into the VERSION item (in place of `V0.12`, at `0x01E5FD10`, at most 5 letters), and the cable
answers it.

**The question:** the extended read of any address from `0x3F0000` to `0x3FFFFF` (size `0xBF`) comes back with the
64-byte block starting with `TEMPRA ` and the version (`TEMPRA V3.8T`); the rest of the block keeps what the packet
had. The address was chosen so nothing changes on the older firmwares:

- the range sits near 4 MB, far from the 1 MB data chip: `LE_FLASH` (`0x01E390AC`) sends command `0x03` and the three
  address bytes without checking anything, and the chip ignores the top bits, so an older firmware reads the end of
  the chip there (`0x0F0000`), with no `TEMPRA ` at the start;
- bit 22 stays clear: from v31 to v110 it turned on the diagnostic that returned the processor's memory.

**The code**, in `gancho_cabo`: with size `0xBF`, a tail call to the ROM memcpy (`COPIA_MEM`, `0x021127A8`) with the
`versao_cabo` text (13 bytes, in `.mortos23`); with any other, the usual `LE_FLASH`. In the disassembly:
`r0 = r1.b0 (s)` and `if (r0 != -65) goto` (the `LE_FLASH`); otherwise `r0 = p + 4`, `r1 = versao_cabo`, `r2 = 13` and
`goto COPIA_MEM`. The hook grew 28 bytes and the end of the image had 22: `zera` (12 bytes, called only by our code)
moved to `.mortos21`, which is now full, and the end of the image uses 3254 of its 3260 bytes. The build says
`tudo certo`.

**Who asks:** Tempra Link (Windows and Android, `CaboBJ.pas`) and the CHIRP driver read the version right after seeing
the firmware is TEMPRA, and each one only works with the versions it knows (the program's `FAIXA` and the driver's
`FIRMWARES`, whose top end is always the one in `versao.h`; the tests check it). With the stock firmware, a TEMPRA
that does not report its version (the ones before v170) or a version outside the range, nothing is read or written,
because the radio may keep something else where they write. The remote control checks in a short cable session before
the first frame, and waits for the silence that closes the session (1.5 s). When what the firmware keeps or answers
changes, the version changes, and the program and the driver change with it.

Not tested on the radio: v170 answering is still to be seen, and an older firmware (v169) reading the new address
with nothing changing.

## 44. The AM, FM and SSB radio memories like the channels (v173 and v174)

Up to v172 the radio menu had the stock memory item (`FMMEMCH`, `AMMEMCH`, `SSBMEMCH`): it picked a number from 1 to 15
and OK stored the current frequency there. It did not delete, did not name (only from the computer) and showed the stock
names (`Modulation`, `Work Band`, `Frequency Step`). In v174 and v175 the radio menu had the **NAME**, **DELETE** and
**SAVE** of CH MEMORY, in items 2 to 4, with the same screens, keys and warnings, and the other items with short names
(since v176, in two folders, as described further down):

| Band | Items |
|---|---|
| FM | MODE, NAME, DELETE, SAVE (BAND, STEP and LNA stay hidden, as in the stock firmware, which showed 2 in FM) |
| AM | MODE, NAME, DELETE, SAVE, BAND, STEP, LNA |
| LSB, USB and CW | MODE, NAME, DELETE, SAVE, STEP, BW, LNA, BFO |

**The space (v173).** The five stock routines that draw the radio (screen mode 2) were screen-B detours that went back
to the stock routine outside mode 2. They became whole replacements: a goto at the entry to the C hook, and the body,
from the instruction after the goto to the start of the next routine, becomes code space (`montar.py`,
`RADIO_B_FUNCOES`):

| Routine | What it draws | Freed body |
|---|---|---|
| `0x01E44FB0` | the whole radio | `.mortos33`, 216 B |
| `0x01E449BA` | the frequency | `.mortos31`, 360 B (from `0x01E449C0`, 4-aligned for the table) |
| `0x01E44B28` | the memory name | `.mortos32`, 316 B |
| `0x01E45198` | the S meter | `.mortos34`, 208 B |
| `0x01E49078` | the typed frequency | `.mortos35`, 264 B |

In the stock disassembly the bodies only draw, on the stack and in the video memory, through `janela()` and `envia()`
(and the helpers `0x01E448A4`, `0x01E44920` and `0x01E38988` too); what they store outside that, the hook always
stores: the band and the AM range (`0x01E44FD6`, `0x01E45020`) and the S-meter level (`0x01E451BA`). None returns a
value (all end in `envia()`), and `conferir.py` (2j) proves nothing points or branches into the bodies.

**The tables (v174).** The engine finds the radio table by band in two places, the radio menu entry (`0x01E49000`) and
OK (`0x01E49996`): `r = 0x01E61168` (FM and AM, at `0x01E49026` and `0x01E49A3C`) and `+532` for the SSB one
(`0x01E4902C` and `0x01E49A46`). On OK, before opening an item of one of them, it calls the item's get and, if that
returns `0xFFFF`, shows message 62 and does not open; the lists' get never returns that. The item count comes from
`0x01E3DE36` (`r2 = 5` for AM at `0x01E3DE40`, `r2 = 2` for FM at `0x01E3DE46`, `r0 = 6` for SSB at `0x01E3DE48`), not
from the scan up to the zeroed item (`FUN_01E4A81A`, whose other callers, `0x01E4B3FE` and `0x01E4C3C4`, count the quick
menu tables at `0x01E5E7A0` and `0x01E6066A`). The new tables, `radio_fm_am` (7 items, in `.mortos31`) and `radio_ssb`
(8, in `.mortos32`), leave `tela.c` with `0xFF` and zeros, and `montar.py` fills them from the stock ones: the stock item
with the short name, or the list on the MEMCH mold (item 1, type 4). The patches: the two `imm32` become `radio_fm_am`,
the two `+532` become `+364` (the distance between the two; a 12-bit immediate, byte 2 and the low nibble of byte 3) and
the count 2, 5 and 6 becomes 4, 7 and 8. The stock MEMCH display, title and get also died (`0x01E3D1DA` to `0x01E3D284`,
`.mortos36`; only the old tables pointed to them), and so did the two old tables (`.mortos37` and `.mortos38`). The
MEMCH set (`0x01E3D462`) stays: the lists call it.

**The lists.** NAME, DELETE and SAVE are lists like the CH MEMORY ones ([section 32](#32-the-channel-menu-ch-memory-v140)):
type 4, flags `0x84`, maximum 960, get `lista_le`, sets `chname_grava`, `delete_grava` and `save_grava`. `lista_item`
gives the item number − 1 when the open table is one of the radio's, which falls in the CH MEMORY order (CH NAME,
DELETE, SAVE), and only the source changes: the band's 15 memories instead of the 960 channels (LSB, USB and CW use the
SSB ones). Used means a frequency inside the band's range, by the bitmap that the stock recount (`0x01E3D2B0`, at
power-on and after each store) builds and `0x01E3D1A0` reads. The line shows `01 - NEWS` or, without a name, the
frequency (FM in MHz, `105.70`; AM and SSB in kHz); in SAVE, only the number. The list opens on the band's memory in use
(bytes `+32`, `+66` and `+149` of the block). With none, the new warning `NO SAVED MEMORIES` (965); with all 15 used,
SAVE warns `MEMORY FULL`. OK on NAME and SAVE opens the editor, with `FM 02`, `AM 03` or `SSB 01` in the title.

**Storing.** SAVE is the stock MEMCH set (the current frequency and, in SSB, the width and the BFO, into memory
`VALOR`, and the recount), the radio block store into the `0xB000` log (`0x01E438A6`, no arguments) and the name.
DELETE is what the CHIRP driver does: frequency 0 (in SSB, the 5 B), the recount, the block store and the name as `FF`.
With no name in the editor, the memory stays unnamed (the radio screen shows `NO NAME` next to the number), not
`CH 101` as for a channel. The block store uses 324 B of stack: `save_grava` reaches 640 B at the call site, and the worst menu set is
still `morse_rx_grava`, at 728 of 740.

**The names** live where the CHIRP driver and Tempra Link write them: in sector `0xC000`, at `0xC010` (FM), `0xC110`
(AM) and `0xC210` (SSB), 16 B per memory, 12 letters and `FF`. To change one, the sector goes to `0xDB000` (free) and
back, in 64-B pieces on the stack, with the 12 B replaced (without trailing spaces; only spaces means no name), because
the firmware has no spare sector buffer (its own and the video memory are in use). If power fails between erasing
`0xC000` and rewriting it, the names are left only in the `0xDB000` copy, and nothing brings them back by itself.

**The keys.** The radio menu opens like the main one (`0x01E484F8`, `0x01E4851E` and `b[0x1533D] = 1`) and OK is the
same, so the editor, the DELETE question, the warnings and the EXIT back to the list of CH MEMORY work there. On screen
B, NAME and SAVE carry the mark that opens the editor after OK, DELETE the one for deleting several, and the MEMCH
title by function (flag `0x20`) is gone.

**The space afterwards.** `.mortos31` 352 of 360 B, `.mortos32` 310 of 316, `.mortos33` 214 of 216, `.mortos34` 172 of
208, `.mortos35` 264 of 264, `.mortos36` 60 of 170, `.mortos37` and `.mortos38` empty (140 and 168), `.caminhos` 2906
of 2944, `.reserva` 1498 of 1512, and the end of the image 3258 B, as before. To fit, `em_canal`, `na_lista`,
`delete_grava`, `lista_inicio` and `resumo_texto` moved out of `.caminhos` into the freed bodies.

**The two folders (v176).** On the radio, the owner found the menu jumbled and asked for the two pages of the main menu:
the band settings in one folder and CH MEMORY in another. Since v176 the radio menu entry opens on choosing the folder,
as the main one opens on choosing the group: `RADIO FM` (or `AM`, `LSB`, `USB`, `CW`, the current band), with the bar
lit, `OK ▸` and its items in the body, and `CH MEMORY`. `▲▼` switch folders, the two dots at the bottom show which, OK
enters and EXIT goes back to the folders and, from them, to the radio.

| Folder | Items |
|---|---|
| RADIO FM | MODE |
| RADIO AM | MODE, BAND, STEP, LNA |
| RADIO LSB, USB and CW | MODE, STEP, BW, LNA, BFO |
| CH MEMORY | NAME, DELETE, SAVE |

- **The tables.** The settings ones (`radio_ajustes` and `radio_ajustes_ssb`, the stock items with the short name) live
  exactly where the stock ones were (`0x01E61168` and `0x01E6137C`; `.mortos37` and `.mortos38` hold only them, which
  `montar.py` checks), because the firmware looks for them there in four places: the MODE set (`0x01E3DF26`: `r4 + 4345`
  and `r4 + 4877`, with `r4 = 0x01E6006F`), OK (`0x01E49A3C` and `+532`), EXIT (`0x01E4D552`: `r6 + 5640` and `+6172`)
  and the menu exit timer (`0x01E46B34`, the same ones). The two folders (`radio_pastas`, list items with no get or set,
  like the main menu groups) and CH MEMORY (`radio_memorias`) are in `.mortos31`, at `0x01E449C0` and `0x01E449F8`, the
  addresses by which the preview and Tempra Link recognise them (`conferir.py`, 4p, compares).
- **The entry** (`0x01E49000`) only has the table (`0x01E49026`, the folders), the SSB `+532` (`0x01E4902C`, `+0`) and
  the count (the call to `0x01E3DE36` at `0x01E49054` becomes `r0 = 2`) changed. The per-band count, which now only the
  MODE set uses, becomes 1, 4 and 5, without MEMCH.
- **What v174 and v175 got wrong** (mapped in the disassembly, not seen on the radio): the MODE set rewrites the open
  menu's table and count with the stock table of the new band (`0x01E3DF38`). In them the stock table was no longer the
  menu's, and its memory item pointed to routines that had become our code (`.mortos36`); in v175 the table itself had
  become code and data. And the menu exit only goes back to the radio with one of the two stock tables open
  (`0x01E4D556`, `0x01E46B38`); with ours, it took the main menu exit path (`0x01E4D566`). In v176 the settings are at
  the stock addresses; in the folders, EXIT sets the settings table before leaving (`b_menu_sai`), and a new detour does
  the same on the exit timer, in the folders and in CH MEMORY (`desvio_menu_tempo`, at `0x01E46B2C`, whose hook always
  returns 0).
- **The hooks** are the main menu's: OK in the folders opens the folder (`gancho_menu_ok`, with `radio_pasta`), EXIT
  inside one goes back to the folders, and EXIT while editing an item closes only the item (`b_menu_um`: the FM settings
  folder has a single item, and with one item the firmware would close the whole menu).
- **NAME** shows the memory in use in the "L" (`01 - NEWS`), like CH NAME; DELETE and SAVE do not.

**The DELETE that did not delete (v176).** On the radio the deleted memory stayed in the list, unnamed and showing `0`
(the zeroed frequency). The stock recount (`0x01E3D2B0`) only sets the bits of valid memories (`0x01E3D2EE`,
`0x01E3D36C` and `0x01E3D3DE`) and never clears them, because at power-up the RAM starts zeroed. `radio_apaga` now
zeroes the band's bitmap (FM `0x14CAA`, AM `0x14CAF`, SSB `0x14CB5`, 2 B, what `0x01E3D1A0` reads) before recounting.
The `teste_rx.h` emulation rebuilt the whole bitmap, which is why the test missed it: it now only sets bits, like the
stock one, and without the fix the test fails on DELETE, on the following SAVE and on SSB.

**Browsing the memories** already exists in the stock firmware, and it is the same gesture as VFO/MR on the main screen,
MENU held (code 31, `0x01E4CE56`): on the radio screen MENU held (`0x01E4C8CA`) switches between the frequency and the
band's memories (`b[0x129F9]`), if any is saved, and the arrows step only through the saved ones (`0x01E49184`). Mapped
in the disassembly, not tested on the radio.

**The VFO label (v177).** Off the memories, the name card showed `NO STATION NAME` with no label, and on the radio the
owner found it looked like a station with no name. Since v177 it shows the `VFO` label in place of the memory number
and `FREQUENCY MODE` beside it (in `radio_cena`, in `telas.c`, by `b[0x129F9]`), like the VFO on the main screen; on a
memory, the number (`M003`) and the name, or `NO NAME`. Screen B kept its size (38858 B), and Tempra Link's remote
control drawing, which is the same code, was rebuilt (`tela_pc.py`).

**The space in v176.** `.mortos31` 328 of 360 B, `.mortos32` 302 of 316, `.mortos33` 202 of 216, `.mortos34` 206 of 208,
`.mortos35` 256 of 264, `.mortos36` 146 of 170, `.mortos37` 112 of 140, `.mortos38` 140 of 168, `.livre` with 26 B free
and the end of the image 3258 B. To fit, `radio_pasta` went to `.mortos35`, `radio_apaga` to `.mortos36`, and `cabem`
and `menu_pasta` (screen code that only our code calls) to `.mortos32` and `.mortos34`; `linha_segurada` and the
spectrum and RX GAIN tables (v175) moved from `.mortos37` and `.mortos38` to `.mortos32`. The hooks that the detours
call stay in `.livre` (`conferir.py`, 2b).

**Tempra Link and CHIRP** do not change: the radio block and the names are the same, and `0xDB000` is outside what they
read.

Tested on the PC: the build (`tudo certo`, the stack and the image of the same size), the firmware tests and, in
`teste_rx.py` (section 13), the three lists in the three bands, with the names sector and the stock routines emulated as
mapped above (38 checks). On the radio, not yet.

## 45. The cable speed: SYSTEM > CABLE SPEED (v178, V4.3T)

**Why.** GitHub issue #1 (a BJ-8300 V01T32 that came with V0.13): with V4.2T neither Tempra Link nor CHIRP talked over
the cable, and no byte came back at any of the three speeds; the same cable worked at 57600 (the stock CPS, with V0.12)
and at 115200 (flashing, in UPDATE mode); over Bluetooth the radio accepted the magic and answered the `F`. The only
thing only V4.2T's cable had was the UART at 460800 (section 38, v160). A hypothesis, not proven on that radio.

**Boot.** The board setup (`0x01E546E8`, called at `0x01E574A2` by the boot `0x01E57472`) clears the serial
configuration (`0x01E4335A`: the routines of the configuration at `0x1475C` become the empty ones and the flags
`b[0x14778]` and `b[0x1477C]` go to 0) and, at `0x01E54A92`, calls `0x01E4381A(baud)`, which stores the configuration
(the open `0x01E4378A` at `+0`, the speed at `[0x14760]`, the tick `0x01E4E074` at `+20` and the end of sending
`0x01E4DFFA` at `+24`) and sets `b[0x14778]`; with flag `b[0x1477C]` at 0, it does not open. Who opens it on a normal
boot was not found in the disassembly (no 32-bit pointer to the configuration, no read of its `+0`): the open device is
in `[0x14784]`, which only the open writes (`0x01E437E6`), and sending over the serial (`0x01E4DFB6`) depends on it. The
settings load (`0x01E56084`, called at `0x01E56CB6`: the settings at `0x01E564A0`, `gancho_partida` at `0x01E56AE8`)
comes **after** the board setup: the saved value is no use at that point of boot. The other boot path (`0x01E56CA2`,
screen mode 5 without the load) closes the serial at `0x01E55AF4`.

**The switch with the radio on.** The UPDATE mode entry (`0x01E4C08E`) calls `0x01E433A0` (the empty routines, closes
the device if `[0x14784]` is not 0, rebuilds the rings and sets `b[0x1477C]`) and `0x01E4381A(115200)`, which, with the
flag, opens at once on pins 61 and 62 (`0x01E4378A(baud, 61, 62)`). They are the only two callers of `0x01E4381A` and,
with `0x01E55AF8`, those of `0x01E433A0`.

**v178.** Boot stays at the stock 57600 (the v160 patch is gone; `conferir.py` checks the bytes and the UPDATE entry).
The choice lives at `0x9023` of the settings (`b[0x14BCF]`), which nothing stock reads or writes (offset 1359 does not
appear in the flash or the RAM disassembly, its neighbors 1357 and 1367 do, and the boot check only looks from `0x14BD7`
to `0x14BDD`): `0xD0` + the position (0 57600, 1 115200, 2 460800); anything else, 57600. `cabo_vigia` (in
`gancho_teclas`, on every turn of the signal loop) switches once, with the serial open (`[0x14784]`), still at boot's
57600 (`[0x14760]`) and outside a session (`b[0x1666A]`), through the same pair as the UPDATE entry; the stored 57600
only exists before the switch, and UPDATE sets 115200, so nothing else changes. The set (`cabo_grava`) does what the
stock set of Zone Or Channel did (`0x01E3E25A`, dead since v43): it saves (here through `salva_menu`, like OK) and
restarts through the stock routine `0x01E3E256` (a `goto` to RAM `0x0200010A`, which sets bit 4 of register `0xA0`), and
the speed applies from boot. Picking the same one does not restart.

**The space.** The item needs one more slot in the table (98, 28 B) and 4 B in `menu_textos` (548). To fit in `.livre`,
routines and tables only our code uses moved out of it into the dead ranges: `coordenada` to `.caminhos`, `calado` to
`.mortos31` (`bancos.ld` puts the radio tables first, where `telas.c` reads them), `le32` to `.mortos36`, `radio_banda`
to `.mortos30`, `junta` to `.mortos32`, `luz_prd` to `.mortos33`, `luz_ciclos` to `.mortos35`, `nr_piso` to `.reserva`
and the four small port and NR tables to `.mortos1`, `.mortos5`, `.mortos23` and `.mortos28`. `.mortos37` and
`.mortos38` keep only the radio tables. The option texts are named arrays in `.livre` (anonymous ones would go to the
end of the image, which has 2 B).

Tested on the PC: the build (`tudo certo`, the four stacks the same as stock: `gancho_teclas` with the watcher stays at
496 B), the firmware and driver tests (`teste_clonagem.py` with the three speeds). On the radio, not yet: still to prove
the switch at boot (pick 115200 and 460800 and see Tempra Link talk at the chosen speed) and that UPDATE mode and the
PWM backlight stay the same after it.

## 46. Each watch's banks (v181, V4.4T)

Up to v180 the enabled banks were the same on the three watches (A, B and C). Since v181 **BANKS > ACTIVE** turns on
and off the ones of the watch in evidence, and each one has its own. What was checked in the disassembly, not on the
radio:

**The header** (`0xC1000`) has 16 bytes: the 10 from before (`BNK3`, A's enabled banks at 4-5, the selected bank at 6
and the checksum of the 8 above at 8-9) and B's enabled banks at 10-11, C's at 12-13 and the checksum of the 14 at
14-15. The old firmware reads only the first 10, with their checksum right; the current one reads the 16 and, with the
last checksum wrong, the 10, with A's on all three watches (`le_cabeca`). Tempra Link and the CHIRP driver do the same.

**The maps** (`MAPA_EXISTE`, `MAPA_BUSCA`; their only reader is `0x01E39FCE`, section 7) are the watch in evidence's:
`filtra` builds them with its mask, and a side's watch comes from `watch_tela` (3 = C on side B, the same sum as the
card's letter). They are rebuilt when the watch changes: the A/B key (`gancho_ab`, only when the watches do not have
the same banks) and leaving the menu in SINGLE, which goes back to A (`menu_fecha_decide`). The other stock side swaps
(`0x01E40E52`) are the TX ones (`0x01E43F7C`, `0x01E43FB6`, and the swaps back at `0x01E411AE` and `0x01E473EE`), undone at
its end, and the signal loop's deferred one (`0x01E4772A`), which only runs with `b[0x1537C]` at 1: nothing in the
firmware writes that 1 (only the reads at `0x01E40F08` and `0x01E47708`, and the clear at `0x01E47724`).

**The reload of both sides** (`0x01E3A812`) revalidates each side against the maps, swapping the side in evidence around
it; with one watch's maps, the other side would go to a channel of the other watch's banks. Its three calls that run
outside boot go through `recarrega_lados`, which, with different masks, runs it with the union of the two watches on
screen and then goes back to the maps of the watch in evidence: the end of SAVE (`0x01E3AB2E`), a side's mode nibble
(`0x01E3E234`) and the VFO/MR key (`0x01E4DC9E`). The boot one (`0x01E56A9E`) runs before the filter, with whole maps.
The one inside DELCH (`0x01E3C6C4`) stays: DELCH's only caller is our DELETE (`delete_grava`, in `.mortos32`), which goes
through `banco_apaga` with the union. After the banks change (ACTIVE, CHANNELS, DELETE), `revalida_lados` checks each
side against its own watch's banks.

**The reload on the TRIPLE watch change (v184).** B → C, C → A and leaving the menu in SINGLE with C in evidence change
who is on side B (`c_no_b` in the WATCH record) and only then call `recarrega_lados` (in `poe_no_b`), with the maps
still those of the watch that was on side B. Up to v183 `filtra_uniao` only rebuilt the maps with different banks on the
two sides: with both sides the same and the watch that left different (A and B on ALL and C on BK06, on C → A), the
reload revalidated A and B against C's banks, and `REVALIDA` (`0x01E3A700`) took each one to the first BK06 channel from
its own and stored it as the side's channel (`h[0x15E0C]`, `h[0x15E10]`, through `0x01E3A42A`). Since v184
`filtra_uniao` only leaves the maps as they are when the three watches have the same banks (bit `0x40` of
`banco_etiqueta`); otherwise it rebuilds them with the union of the two sides, the same or not. With different watches
and both sides the same, SAVE, the VFO/MR key and the mode nibble now rebuild the maps twice (reading the 960 channels),
as B → C already did. DUAL does not go through the reload on the A/B key. `tests/teste_vigias.py` runs the `bancos.c`
routines over an imitation of the side swap (`0x01E40E52`), the revalidation, the reload, each side's start
(`0x01E3A486`, `0x01E3A796`), the loader (`0x01E3A650`) and the arrow (`0x01E40B9E(0, 1)`), and reproduces the defect
with v183's `bancos.c`. `vigia_do_lado` moved from `.livre` to the end of the image: the end is left with 3,244 of
3,260 B, `.livre` with 38,870 of 38,884, and the stack at the stock 740, 620 and 696 B.

**The filter in two passes.** The old `aplica_filtro` kept the union of the banks on the stack (120 B). Since the watch
change filters from inside the interface, `filtra` goes twice over the banks' maps, in 24-byte pieces: the first only
says whether a channel is left, the second cuts. Boot ended up with less stack (from 312 to 188 B at the hook).

**The label** (`banco_etiqueta`, called by the information row of the side in evidence, with the card's letter): with
different watches, `BK03`, `BK+` or `ALL` right after the power. It reads the header straight from the chip, checking
the magic and the checksum right there, and not through `le_cabeca`: the information row is at the bottom of the
screen's stack, and every frame counts. Called from `le_estado`, it made its callers save more registers (about 80 B of
code), because the compiler knows which registers each routine of the same file clobbers, and not the outside ones.
The remote control's snapshot carries its value in one more byte (`RETRATO_VALORES` from 26 to 27).

**The space.** 141 B were left, and the item cost about 500.

- The reachability scan of the built image (any 32-bit value pointing at code counts as a caller, the `tbh`/`tbb`
  tables up to the first target, and an instruction `llvm-objdump` does not know falls through) found only 412 B of
  stock code with no path in flash, in pieces of 26 to 110 B: `.mortos1` to `.mortos38` had already harvested the rest.
- The thirteen stock routines of the two-VFO screen that have a detour to screen B (3.3 KB of body, plus the block
  `0x01E3BD04` and the complement `0x01E3C06E`, 1,070 B, which only they call) did not become whole replacements like the
  radio's in v173: `LAYOUT` (`0x01E3B1A2`) is only nonzero in screen modes 0, 3 and 5, and outside them the stock bodies
  draw in the other modes (4, 7 for DTMF, 8 for the cable session, 11 for NOAA, 17 and 20 for the spectrum, which the
  firmware writes in the key handlers `0x01E4B4D2`, `0x01E4CAEC`, `0x01E4CD06` and `0x01E4CDCA`, among others).
- The space came from our own code: the DUAL and TRIPLE card and the SINGLE one became a single routine (`cartao`, from
  848 and 872 B to 1,170), without changing a pixel in the preview's 121 scenes. For the merged card to fit the stack,
  `unico`, `digitando` and `frequencia_grande` are recomputed at each use: kept, they crossed the big letter's call and
  the frame went from 36 to 52 B of locals (with them recomputed, 28).
- To close the regions: the `watch_valor` and `watch_posicao` tables went to `.mortos7` and `.mortos25`, and the
  information row's colours to `.mortos32` and the end of the image (`.fim.tela.rodata`). `.mortos37` and `.mortos38` can
  only hold the radio menu's tables, in place of the stock ones (`montar.py` refuses anything before them).

What is left: the end of the image with 3,254 of 3,260 B, `.livre` with 38,874 of 38,884, and the interface's, the
signal loop's and boot's stack at the stock 740, 620 and 696 B.

## 47. The volume knob does not reach the processor (Nov 29 diagnostic)

The owner wanted the volume knob's level on the screen, and it has to be the knob's (a volume on the keys will not do).
The stock firmware does not read it: the slow ADC only reads the battery, and the received audio goes from the BK4819 to
the amplifier without passing through the JieLi ([section 24](#the-modems-limit-on-receive-v89-to-v99)). v96 had read
the 15 slow ADC channels, but without turning the knob.

A diagnostic firmware on top of v181 (not released, and its code did not stay in the repository) replaced the MESSAGES
screen with a reading of channels 0 to 14 (15 is the PMU's), each with the mean and the peak to peak of 32
conversions, about three times a second. The path is v96's, checked again in the stock disassembly:

- `adc_sample` (`0x01E35EAA`) puts `0xF06E | channel << 8` in CON (`0x1E3100`) and sets bits 4 and 6; for channels 0
  to 14 it does nothing else (only 15 touches the PMU);
- the interrupt (`0x01E41B12`) stores RES (`0x1E3104`) in `h[0x146C8]` and clears CON;
- the battery scan (`0x01E41A30`, on the timer) leaves without doing anything while the slot `w[0x1514C]` is not −1 or
  CON's bit 4 is set; in the whole firmware only it reads the slot (the other two `691`s are bytes of another
  structure);
- the diagnostic took the slot, waited for bit 4 to clear and converted without bit 5 (the interrupt's), waiting for
  bit 7 and retriggering through bit 6, like `0x01E35FCA`; the first conversion after a channel change was dropped. On
  the way out, CON as the interrupt leaves it (`0x40` then `0`) and the slot back at −1.

With the squelch on (radio silent) and with SQL OFF (the hiss going through the knob), from minimum to maximum, **no
channel followed the knob**, neither the mean nor the peak to peak. The knob is in the audio path, and its position
reaches no input the processor reads: showing its level on the screen would need a change on the board.

## 48. The bank label always, and the every-bank-on mark (v182)

Since v182 the label row always shows the banks of the watch in evidence (`banco_etiqueta`, in `bancos.c`): `ALL` with
no bank on or with every bank that has channels on, `BK03` with one, `BK+` with more than one. Bits 0x80 and 0x40 of
the value stay: 0x40 says the watches have different banks, and only then does the A/B key refilter (`gancho_ab`).

**Where the mark lives.** Knowing which banks have a channel means reading each one's map (120 B) against the map of the
channels that exist, and the label is drawn on the deepest path of the interface stack, which is at the stock 740 B:
reading 16 maps there is out. The count is made when the banks change (`marca_todos`, called by `revalida_lados`, which
ACTIVE's OK, CHANNELS's OK and DELETE call) and at boot, and the result stays in byte 7 of the header (`0xC1007`, the old
reserved one): one bit per watch and bit 3 for "mark made". The label already reads the header from flash for the
banks, and the bit comes along. The firmware's RAM has no free bytes proven for this: `0x15D8A`, between the two maps,
is the 121st byte of the scan map's array (boot clears both 121-byte arrays together, `0x01E568C4`), and a stock loop
going through the whole array would see channels that do not exist in it.

**Edge cases.** The header is only written when the mark changes. The old 10-byte header (the checksum of the 14 wrong)
has the byte at 0, without bit 3, so it comes out in the new format at the first boot, with A's banks on the three
watches. Tempra Link and CHIRP copy the byte; what they change over the cable counts at the next boot, like the filter.

**The space.** The mark cost about 170 B, with 16 free (6 at the end of the image and 10 in `.livre`). Out came, with
nothing changing on screen or in the menu:

- three equal option lists became one (`compressor_opcoes`, with `expansor_opcoes` and `modem_ganho_opcoes` as
  `alias`), and three more (`agc_opcoes`, with `deenfase_opcoes` and `aprs_decode_opcoes`): `montar.py` finds each name
  at the same address;
- the texts repeated across files: the lists' `DEFAULT` (`mic_padrao`), `CALLSIGN`, `SAVE`, `NAME` and `CH NAME`
  (the titles in `bancos.c`) and the radio screen's `RADIO`, `STEP`, `BW`, `LNA` and `BFO` (the radio menu's names, in
  `.mortos31` and `.mortos33`);
- the eight modem registers when the MESSAGES screen opens, from a table, in the same order (`0x58` carries the MODEM
  GAIN);
- the count of banks with channels reads the map byte by byte, with no buffer on the stack, and `banco_liga` uses the
  same count;
- `banco_refiltra` (it only called `revalida_lados`) went away, and `grava_cabeca`, `aplica_filtro` and `filtra_uniao`
  moved to `.livre`.

The label's colour (`#1d4f91`, the background only) is picked inside `info`, by the text: `BK03`, `BK+` and `ALL` are
the only ones in that row with `K` or `L` as the second letter. Calling `etiqueta` directly cost about 40 B (it is
inlined whole into each caller), and a loop drawing the power and the bank in the same call pushed the interface's and
the signal loop's stacks 16 B over. Result: the end of the image at 3,258 of 3,260 B, `.livre` at 38,878 of 38,884, and
the interface, signal loop and boot stacks at the stock 740, 620 and 696 B.

**The label's colours (v185).** The owner found the strong blue out of place in the theme and picked, from a
preview with five colours, the one that follows the theme's coloured labels (H, NR, NG and RX): a dark `#0e3a44`
background (`0x09C8`) and cyan `#67e8f9` text (`0x675F`). `info` picks both by the same text test; in the disassembly
the bank loads 2504 and 26463, and the other labels 4549 and 61341 (`0x11C5` and `0xEF9D`), with the same registers
saved. The text cost 10 B (`info` went from 112 to 122 B). In the same round the label left the VFO, which goes
through no bank: `informacoes` reads `l->canal` (`h[r13+4]`) and, at 0, jumps to FM/AM without changing x (12 B, 686
to 698). The power texts (`potencias`, 12 B) went to the end of the image, in `.fim.tela.rodata`, next to its
colours: `.livre` is left at 38,882 of 38,884 B, the end at 3,256 of 3,260, and the stack at the stock 740, 620 and
696 B.

**The never-written bank (v183).** Each bank's map was read straight from flash, and a bank that was never written is
an erased sector: read as a map, it holds every channel. In v182 this made the never-used banks count as full (with only
the real banks on, the label showed `BK+`), and ACTIVE let them turn on. The count in `marca_todos` now skips a bank
whose record does not start with the `B` of the `BCO1` mark (`0xC2000 + n * 0x1000`). The filter (`uniao_pedaco`) and
the CHANNELS list (`banco_tem`) still read the raw map, as always: a never-written bank that was already on shows every
channel, and its list shows them all ticked until the first OK writes the record. The space came from `MARCA_DE`, which
expanded whole inside `le_registro` and `setor_livre` and became a routine with the four sectors after the banks in a
table.

## 49. The QT scan's found tone in the state card (v186)

A user sent a photo (issue #4): with a tone found (136.5), the QT scan screen showed the tone and, right below it, the
bottom half of `SCANNING`. Screen B draws the QT scan's title and state through the detour at `0x01E45A82`
(`b_scanqt`, since v37), but the found tone came from another stock routine, which had been left as it was:
`0x01E45BD2(tipo, tom, do_codigo)`.

**The stock routine.** It opens the window `(0, 160, 95, 111)` filled with black (`0x01E45BF6`), builds the text with
the stock `sprintf` (`0x01E19DCC`) in a 14-space buffer on the stack, writes it with `escreve()` in the 16 font, white,
at y 95 and x 32 (`0x01E45CAE`), and sends it (`0x01E45CB2`). It was the state row of the stock screen, where the tone
took the place of `Scanning`. On screen B the state card takes rows 100 to 119 (`TOPO_ESTADO_QT` + 4 to + 24), and the
routine's window only clears down to row 110: rows 111 to 119 of `SCANNING` were left behind. The texts, from
`0x01E5FB60`:

| `tipo`, `do_codigo` | the text |
|---|---|
| 0 | `"   NONE "` (+763) |
| 1 | `"   %3d.%0.1d"` (+1308) with `tom / 10` and `tom % 10`: the CTCSS in tenths of a Hz |
| 2 or more, 1 | `"   D"` (+321), the tone's three octal digits (`tom >> 6`, `(tom >> 3) & 7`, `tom & 7`) and `N` |
| 2 or more, other | `"   %6X"` (+571): the raw word, in hexadecimal |

**The callers.** There are three, all from the tone search, inside the signal loop (`0x01E4622A`), and none reads what
it returns:

- `0x01E47050`, with `(1, tom, 0)`: the CTCSS found; it then goes to `0x01E47E82`, which sets the state
  (`[0x14680 + 592]`, `0x148D0`) to 3;
- `0x01E479D8`, with `(0, 0, 0)`: `NONE`, when the reading stays below the limit at `0x01E4703C`;
- `0x01E47E7E`, with `(2, tom, do_codigo)`: the DCS. From `0x01E474D0` it comes with `do_codigo` = 1 and the code that
  `0x01E474A2` found in the table; from `0x01E474B8` (a code not in the table) it comes with 0 and the raw word
  (`[0x14680 + 596]`). The state then goes to 3.

After the return, `0x01E47054` reloads r0, `0x01E479DC` writes r4 and `0x01E47E82` puts 3 in r0. The body only writes
to the stack and to video memory.

**The replacement.** The routine is now replaced whole by a `goto` at its entry, like the radio ones in v173
(`RADIO_B_FUNCOES` in `montar.py`, checked by `conferir.py` at 4h), and its body, from `0x01E45BD6` to `0x01E45CBA`
(228 B, up to the next routine), becomes `.mortos39`, with the same proof that nothing branches or points into it.
`b_scanqt_tom` (in `telas.c`, so the preview can call it) only draws in mode 17: it opens the state band (y 96 to 127)
with the background, draws the card in amber, like the UV-17L's, with the text from `tom_qt`, and sends it. `tom_qt`
builds the same texts as the stock routine, without the spaces: `136.5`, `D023N`, the raw word in hexadecimal and
`NONE`. Its variant is `2 + tipo + do_codigo`, exact for the three callers: 2 `NONE`, 3 CTCSS, 4 raw DCS and 5 coded
DCS.

**Why the tone does not go through RAM.** The `item` of `struct telas` is 8 bits wide, and neither the CTCSS tone (up
to 2541) nor the raw word (23 bits) fits in it. `0x148D4` holds the tone in all three found cases, but nothing in RAM
says whether it is a CTCSS, a coded DCS or a raw word. Besides, reading `0x148D4` in the screen code would merge its
range with the state's (`0x148D0`, 4 B before) in `retrato.h`, which would change the snapshot and its version, and
Tempra Link 1.4 would stop drawing the remote control. So the state band is redrawn directly, without going through
`struct telas`. The snapshot stays the same (version 195), and the PC shows `STOP` with the state at 3.

**Space and stack.** `.mortos39` (222 of 228 B) holds `digitos`, `tom_qt`, `desenha_resumo` (moved out of `.livre`)
and the screen's two fixed texts (`SCAN QT` and `CTCSS / DCS`). `.livre` is left at 38,870 of 38,884 B, and the end of
the image at 3,256 of 3,260. `pilha.py` did not count the routines replaced whole in `RADIO_B_FUNCOES`, only the
spectrum ones, and measured the stock routine in their place. It counts them now, and the three roots stay at the stock
740, 620 and 696 B:

- the radio ones (since v173) reach 404 B, against 200 to 320 B for the stock ones;
- the tone one reaches 140 B (with the text in a 16 B buffer, like the stock one), against 268 B for the stock one.

**The two bugs the preview caught before the radio.** The `digitos` loop, with an unsigned counter, never stopped:
`--n` went from 0 to 0xFFFFFFFF. And the first version passed the tone through the 8-bit `item` of `struct telas`, so
136.5 came out as 8.5 (1365 is 0x555). That is why the new preview scenes (`13b-scanqt-ctcss` and `13c-scanqt-dcs`)
call `b_scanqt_tom` itself on top of the `SCANNING` screen, as the radio does, and `tests/teste_scanqt.py` checks
`tom_qt` in all four cases and at the edges.

## 50. The uboot, the loader and the room up to the VM (Dec 1 diagnostic)

The owner asked to find out the size of the firmware flash and whether room could be opened in it. Until now this
document said the uboot and the flashing loader were encrypted with an unknown cipher, and v28's boot loop had no
proven cause. Both can be read, and the cause came out of them.

**The uboot.** `uboot.boot` (`0xA0`, `0x1FE8` B) is in the BANKCB format that
[kagaimiq](https://kagaimiq.github.io/jielie/datafmt/bankcb.html) documents: a 16-byte header (how many banks, the
size, where it loads, where the data is, the data CRC and the header CRC) and the body, **encrypted separately**, both
with ENC key `0xFFFF`. It is a single 8152-byte bank that runs at `0x4000`, plain pi32v2 code (bit `0x40` of the
attribute, the LZ4 compression one, is zero). The old attempt applied the key to the whole block, which is why all
65,536 keys failed. The uboot looks for `app_dir_head` in the top table (`0x4D8A`; `app_dir_head2`, for dual copies,
does not exist here), checks the header of the directory's first file and jumps to the program: it does not walk the
file chain or look at the image size.

**The loader.** `uart_update.bin` sits inside `ota.bin` with a 32-byte JLFS header and a 21,944-byte body that runs at
`0x9000`, encrypted with the [CrcDecode](https://kagaimiq.github.io/jielie/misc/cipher.html) cipher (the CRC16 of a
16-byte table, with key `0xFFFFFFFF`). Decrypted, it is pi32v2 code with the names it looks for (`flash.bin`,
`app_dir_head`, `cfg_tool.bin`, `VM`, `BTIF`, `UPDATE_JUMP`), and Ghidra decompiles it.

**Which of the 6 images it writes.** The one that matches the header of the flash already on the radio
(`0x0000B96C`): byte `0xD` of the header (`0x10` = erases 4 KB at a time, `0x01` = 256 B at a time) and the image
offset, which `app_dir_head` keeps in its CRC field (`0xFFFF` = 0, `0x00FF` = 4 KB, `0xFF00` = 64 KB; the formula is
at `0x0000B114`). The 6 images are three layouts (1 MB with no offset, 1 MB with 4 KB, 2 MB with 64 KB) times the two
alignments. It gets the flash size from the JEDEC ID (the capacity byte, `0x0000DB52`).

**What it rewrites** (`0x0000C136` queues; `0x0000B5AA` erases each range of the queue). The app area is a **chain**:
each file has a 32-byte JLFS header, the next one starts where it ends (by the size field), and the last one has
bytes 14 and 15 nonzero. In V0.12: `app_area_head` (the directory and `app.bin`) → `tone` → `cfg_tool.bin` →
`eq_cfg_hw.bin`, the last one. The loader reads, at the same position, the header on the radio and the new image's,
and:

- equal: does nothing;
- different size: rewrites from that file's erase unit **to the end of the new image**, and stops;
- same size, and a directory (`attr & 0xF == 3`: `app_area_head` and `tone`): compares the entries inside and
  rewrites the files that changed, except `VM` and those with `attr & 0x11` (the reserved areas);
- same size, and a file: with a different header CRC, rewrites the whole file;
- moves on by the new one's size and stops after the old one that carries the end mark.

If anything changed, it also rewrites the directory's first unit and **the new image's last unit**. The rest of the
flash is not touched. The queue has 12 slots (`0x00009308`, 0x200 B).

**v28 and v46.** Our end code (`0x01E96124`) only works because it lives in the image's last sector, which is
rewritten by every version that changes anything; `carimbo_fim` (v47) makes sure `app.bin` changes along with it.
v28 grew the images by 8 KB: that sector stopped being the last one, no file covered it, and the new code was never
written. The radio ran what was left of v27 at the new addresses. v46, which changed only the end, wrote nothing by
the same rule. PRCT is the code area's write protection (section 14) and had nothing to do with it.

**The program walks the same chain.** sdfile (`0x01E1352E`, called by the search by name at `0x01E13658` and by the
file count) and the boot (`0x01E130E4`) walk by size up to the end mark. The search sorts the files by the extension
after the dot. At boot the program also reads 16 bytes from the end of the image: the end of the chain, plus the
unit, plus 31, rounded down, minus 16. That is why the image has to end right after the chain, as JieLi's tool does.

**Where the image can go.** The positions in the directory table are absolute (section 14). The VM starts at
`0xCF000` in `flash.bin`, not at `0xD2000` as this document said. Between the end of the image (`0x9A000`) and it
there are **53 sectors, 212 KB**, the same in all 6 variants (the VM moves with the offset).

**The diagnostic.** `BJ8300_DIAG_FLASH.anc`, with its code outside the repository, is V4.5T with:

- a new file in the chain, `TEMPRA`, between `cfg_tool.bin` and `eq_cfg_hw.bin`, of `0x34EE0` B: all 53 sectors,
  with the images ending at the VM;
- inside it, a routine and a test pattern: each word is its own address `^ 0x5AA5C33C`;
- the end code moved to the new last sector.

In SYSTEM > VERSION, the Hardware line (the `sprintf` at `0x01E3D050`) shows `EXT <KB> <MB>`:

- the KB come from the routine that lives in the new file, called only after the sum of its code checks out: it
  counts the KB of the pattern that are right;
- the flash size is what the program works out at boot from the JEDEC ID (`[0x14D2C]`, written at `0x01E6B47E`).

Before going to the radio, a simulator of the loader's rule got the real V4.4T → V4.5T update right. With it, the
flash came out equal to the diagnostic image coming from V4.5T, V4.4T and V0.12, in the three 4 KB variants. Had the
rule been read wrong, the radio would keep the old chain and show `EXT 0K`.

**On the radio (Dec 1): `EXT 211K 1MB`.** The 212 KB were written and read back right, code ran from there, and the
firmware flash is **1 MB**.

## 51. The TEMPRA file, the logo over the cable and SYSTEM > MEMORY (v187, V4.6T in testing)

Section 50's diagnostic became the way the firmware is built. The new code leaves the 141 B that were left and moves
into a file of the chain, `TEMPRA`, with room to grow up to 212 KB.

**The file.** `jlfw.insere_tempra` puts it between `cfg_tool.bin` and `eq_cfg_hw.bin`:

- the JLFS header sits at `0x01E95C05`, where the stock chain had `eq_cfg_hw.bin`;
- the data starts right after it, and the code at `0x01E95C28`, the first multiple of 4;
- the name has no dot, because the program's search sorts files by extension;
- `eq_cfg_hw.bin` moves after it with the same bytes (encrypted at the new place), and stays the last one.

`TEMPRA` has a whole number of 4 KB sectors, the fewest the code fits in (`montar.monta_tempra`), up to 53. The 6
images grow by that much, and each one ends where the program works it out from the chain (section 50). The rest of the
file is left erased.

**Why the loader writes it.** Coming from any version without it, at the position where the radio has `eq_cfg_hw.bin`
the new image has `TEMPRA`, of another size: the loader rewrites from there to the end of the image. Between versions
that have `TEMPRA`, new code changes its CRC, and the loader rewrites the whole file. That is why `carimbo_fim` (v47),
which carried the end code's CRC into `app.bin`, is gone, and the build links only once.

**What lives in it:**

- the code that sat at the end of the image (`0x01E96124`, 3260 B) until v186;
- the spectrum code, which from v33 to v186 lived in the data of C0 and C1. The voices are back to the stock ones (on a
  radio that had the spectrum there, the loader rewrites C0 and C1);
- the main menu table, which leaves `.livre` with 128 slots (it had 98, all taken);
- SYSTEM > MEMORY.

**What the build checks now:**

- **2f:** the chain with `TEMPRA`, `eq_cfg_hw.bin` with the stock bytes, `TEMPRA`'s data as built, each image's end by
  the program's rule and before the VM, and the uboot and the partition table as the stock ones;
- **2g:** the `tone` directory equal to the stock one in the 6 images;
- **2k:** the flashing simulated by `scripts/carregador.py` (section 50's rule, which got the real V4.4T → V4.5T update
  right), coming from the stock firmware and from the release in `firmware/releases/`: the flash must end up equal to
  the new image in the 6 images. That is what catches a `TEMPRA` with the same header CRC as the previous one, which
  the loader would skip (the CRC is 16 bits; `app.bin`'s has always had the same risk).

2k accepts a single difference, in the 256 B images. When a directory changes, the loader rewrites the unit of its
header (`0x0000C3B2`) and the data of the files that changed, but not those files' headers that fall outside that
unit. In the 256 B images, C0's and C1's keep the old CRC. That has no effect, because the voices do not play and
nothing opens those files. In the 4 KB images, like the one on the owner's radio, nothing is left behind.

**Without growth, the `.anc` comes out the same.** `repack` rebuilds the UFW with the entries one after the other, as
JieLi's tool lays them out. The entries encrypted by their position in the file are encrypted again at the new place.
The padding up to the 32 B alignment goes as it came: it is not zero, follows no known rule, and nothing reads it.
Built without `TEMPRA`, the build gives V4.5T's `.anc` byte for byte (`7daf19e5…`).

**The logo over the cable.** Until v186 `gancho_cabo` only wrote from `0xC1000` to `0xDAFFF`. A write to the logo
(`0x10000`) was ignored, and the radio answered the ACK all the same. Tempra Link checked by reading back and warned
that the firmware does not write the logo. Writing the logo already on the radio went through, because the read-back
matched with nothing written, and that is what confused one of the owner's tests (the PNG saved from the radio went
through, another image did not). Since v187 the cable also writes the logo's 11 sectors (`0x10000..0x1AFFF`), erasing
each sector at the block that opens it, as with the banks. Tempra Link still checks by reading back.

**SYSTEM > MEMORY.** It is a copy of the stock VERSION (item 52: flags `0x88`, read-only, no get or set), with three
lines. The engine calls `memoria_exibe` once per line, with its number in `h[0x14BFC]` (VERSION's reads it from there,
`0x01E3D016`):

| Line | What it shows | Where it comes from |
|---|---|---|
| `FLASH 1MB FREE …K` | the size of the firmware flash and the code room left in `TEMPRA` | the size the firmware works out from the JEDEC ID at boot (`[0x14D2C]`); what is left, from the end of `.text` (`fim_tempra`, in `bancos.ld`) to the maximum of 53 sectors |
| `DATA 1MB FREE 312K` | the size of the data chip and what section 3's map leaves free | the size by mirroring: on a 1 MB chip, `0x10F000` returns the same as `0xF000`, the factory calibration, which is never erased; the free room is the map's, not a reading |
| `RAM 208K USED 125K` | the processor's RAM and what the firmware uses | the 208 KB of the BR23 family (kagaimiq) and section 1's 125 KB, fixed |

**Tempra Link 1.6.** V4.6T's `.anc` is larger than the 4,063,840 B of before, and 1.5 would refuse it. `ConfereAnc` now
takes the stock size or larger, in steps of 6 × 4 KB (the 6 images grow together), up to 53 sectors
(`TamanhoAncValido`). The rest of the check (the KDH layer, the CRCs, the 6 images, the BJ-8300 mark and the version)
stays as it was. The range goes up to V4.6T, and the CHIRP driver's too.

Tested on the PC: the build and its checks, the stack in the three roots, the firmware tests, the CHIRP driver's and
Tempra Link's. On the radio, v187 has not been tested yet.

## 52. The received audio does not reach the line input (Dec 1 diagnostic)

The owner wanted to use the radio with a Bluetooth headset or speaker: listening, talking through the headset's
microphone and PTT on its button. The stock firmware has classic Bluetooth (SDP, L2CAP, RFCOMM), but the only service
it publishes is an SPP (the `JL_SPP` SDP record, RFCOMM on channel 2, at `0xA155` in `app.bin`); there is no A2DP, HFP,
HSP or AVRCP, and none of HFP's AT commands. And, before the stack, the audio: TX audio goes through the JieLi (the
microphone in its ADC, the NR, the DAC and the BK4819's microphone input,
[section 25](#25-the-audio-folder-expander-and-noise-gate-and-what-nr-is-v79)); RX audio, from what was known, goes from
the BK4819 straight to the amplifier ([section 24](#the-modems-limit-on-receive-v89-to-v99)). RX EQ, EXPANDER and
NOISE GATE are BK4819 registers (`0x54`/`0x55`/`0x75` and `0x28`), and say nothing about the audio passing through the
JieLi. What was left was the audio ADC's line input on PA0 and PA1, the only pair v89 found as an unused analog input
(PB7 is the backlight, and PB8 to PB10 are outputs in use); v96 had only read PA1, through the slow ADC.

A diagnostic firmware on top of v187 (not released, and the code was not kept in the repository) replaced the MESSAGES
screen with a reading of PA0 and PA1 through the audio ADC, along the stock line player's path (`0x01E4F5F4`, which
the stock firmware never calls, because the pair setting is left at `0xFF`):

- the object from the zeroing `malloc` (`0x01E1B43E`): the line (16 B), the output (16 B: the list, `priv` and the
  handler) and a 1024-sample buffer;
- the open (`0x01E33EFC(line, 12)`, the SDK's `audio_adc_linein_open`: 12 is PA0 and PA1, and it adds 2 to the open
  channels in `b[0x140B0]`), the 16 kHz rate (`0x01E34120`), the stock gain (`0x01E34126`), the buffer (`0x01E34146`:
  1024 samples split by channel, and half a buffer per block), the handler on the ADC's list (`0x01E33D5C`) and the
  start (`0x01E3416C`, which leads to `0x01E33D84(line, 0)`);
- the ADC interrupt (`0x01E34180`) calls `handler(priv, samples, len)`, with `len` in bytes per channel and the
  channels interleaved; the handler kept the peak and the sum of the magnitude of each;
- on the way out, as the player closes (`0x01E36D24`): `0x01E33A94(0x140A0)`, which stops the ADC and clears the
  channels, the output off the list (`0x01E33ACA`) and `free` (`0x01E1B43C`);
- the stock firmware only opens the microphone when PTT goes down (`0x01E478F8`) and closes it at the end of TX
  (`0x01E445AC`), so on receive the ADC is free; with a channel open, the diagnostic did not open.

On the radio, the ADC ran (about 4000 samples per channel every 1/4 s), and **the received audio did not show up on
either pin**. With the squelch open, hiss in the speaker, the average was the same as silence with the squelch closed
(3 on PA0, 0 on PA1; the peak at 70 and at 5). The only jump was on PA1 (peak 3576, average 167) when another radio's
carrier opened the squelch with the squelch closed: that is the amplifier turning on, which fades in seconds and does
not happen when it was already on (the carrier with the squelch open changed nothing), the same jump v96 had seen on
PA1 through the slow ADC. When the screen opens, the numbers start high and fall: the ADC settling.

So RX audio reaches none of the JieLi's inputs, and a Bluetooth headset or speaker has nothing to play: only with a
wire on the board (the BK4819's audio, through a capacitor, to PA0, which is free). The headset's microphone and its
button, without RX, were left out at the owner's request.

## 53. SSTV through the receiver and the BK4819's meters (Dec 2 diagnostics)

The owner asked for SSTV on the radio (Dec 1), with the picture scaled to the screen by its longer side. v188
([below](#the-sstv-that-stayed-microphone-only-v188-and-v189)) decodes through the JieLi's microphone, opened during receive by
the low-level routines of the stock opening: `0x01E33C2A` opens, `0x01E33D22` the gain, `0x01E33D3C` the 16 kHz,
`0x01E33D44` the buffer, `0x01E33D5C` the output and `0x01E33EE6` starts; `0x01E33B78` and `0x01E33ACA` close. On the
radio, with a phone playing SSTV next to the microphone, the picture came out. Receiving through the radio itself, it
did not: when a carrier opens the squelch, the microphone dies. Four diagnostics on top of v188 (not released, and the
code outside the repository) looked for another way.

### The speaker silences the microphone

In `BJ8300_DIAG_SSTV_MIC.anc`, on the SSTV screen, the up arrow turns the chip's audio on and off (`AUDIO_DO_CHIP`,
`0x01E39E22`, which writes the BK4819's `0x47` and `0x48`), the down arrow the PR1 pin (`PEDE_AMPLI`, `0x01E39E2C`) and
`*` PR0 (`AMPLI`, `0x01E39CFC`); both pins go through `0x01E51BE0`, which changes one bit of P33's `0x8099`/`0x809A`.
The speaker only plays with the chip's audio and PR1 on (PR0 changes nothing audible), and in that state the
microphone dies. `BJ8300_DIAG_SSTV_MIC2.anc` stepped the microphone gain from 3 (the stock PTT one) up to 14: with the
speaker playing, the level stayed at ~256 at gain 3 and ~190 at 14 (the gain does not raise the number, so it is not
signal), against more than 3000 with the microphone alive, and no gain decoded. It is what v96 had already seen through
the slow ADC: PC6, the microphone pin, drops to 0 with the amplifier ([section 24](#the-modems-limit-on-receive-v89-to-v99)).

In the disassembly, what touches PC6 is the microphone opening (`0x01E33C2A`, `0x01E33D04`), the SDK's `gpio_*` with
the PC6 special case (`0x01E00472` and `0x01E00554` lead to `0x01E33AF0`, the pin's analog mode, at `b[0xD3FD]`), the
routines that park the pins for sleep (`0x01E3F02A`, `0x01E539EE`) and the one that configures pins from a table
(`0x01E3EB6A`); none is on the amplifier's path. PR1 turns the amplifier on and, through the board, takes the
microphone with it: in software, the radio cannot hear its own speaker. The Si473x's audio does not enter the JieLi
either: the line player (`0x01E4F5F4`) does not open (its configuration pair stays at `0xFF`,
[section 52](#52-the-received-audio-does-not-reach-the-line-input-dec-1-diagnostic)), and the PB7 and PB8 AMUX
(`0x01E571E4`) is the SDK's external FM radio (the `fm_inside` string), which the stock firmware does not use; PB7 is
the backlight.

### The BK4819's meters

Without the audio, the measurement registers are what is left. `BJ8300_DIAG_NIVEIS.anc` reads nine of them non-stop
(`0x6F`, `0x64`, `0x65`, `0x63`, `0x67`, `0x66`, `0x6D`, `0x6E` and `0x68`): in the table, the average, minimum and
maximum of each per second; in the graph, a single one, like an oscilloscope, with 1, 4 or 16 reads per column.
`BJ8300_DIAG_NIVEIS2.anc` adds the 64 and 256 reads-per-column scales (~5 s and ~20 s on screen). The read-only loop
counted ~2000 per second, 0.5 ms each (v95 had measured 1.36 ms, in another loop). With hiss and with voice, `0x6F`,
`0x6E`, `0x66`, `0x65` and `0x63` follow the sound.

The tests used three audio files, played by a phone into the microphone of another radio transmitting on the channel
(continuous phase, −6 dBFS, generated by a script that stayed outside the repository):

- **steps:** 3 × [silence, 1100, 1300, 1500, 1700, 1900, 2100 and 2300 Hz, 1.5 s each];
- **fast:** 2 × [400 Hz for 4 s, then 1200 and 2300 Hz alternating every 20 ms for 8 s];
- **ramp:** 20 s of triangle, from 1100 to 2300 Hz in 200 ms and back in 200 ms.

| Test | What showed |
|---|---|
| steps, x256 | on `0x6E`, a straight staircase, one step per tone; `0x6F` rises with the tone (from ~38 to ~65 between 1100 and 2300 Hz, the transmitter's pre-emphasis), but it is a level and depends on the volume; `0x66` barely changes, it only drops in silence |
| fast, x1 | at 400 Hz, `0x6E` steady at 4028 and 4029; in the trill, a square wave of ~40 reads per step, between 13809 and 23025 |
| ramp, x1 | flat steps of ~40 reads (~20 ms), not a straight line |
| ramp, x4 | the triangle as a staircase, with ~20 ms steps |

### `0x6E`: the audio frequency, in 20 ms windows

No Beken document has `0x6E`, nor `0x61`, `0x62`, `0x66` and `0x6D`: the two register lists, the technical reference
and the two application notes ([references](referencias/README.en.md)) jump from `0x6A` to `0x6F`, and the default
values table of `BK4819_Registers_V1.1` gives them as `-`. The format came from fagci's code, from a firmware for the
UV-K1, whose chip is the BK4829 ([`fagci/k1-scaner`](https://github.com/fagci/k1-scaner/blob/836303a84f5871b9c84d67637d103545e99a1be8/src/driver/bk4829.c#L1277-L1336);
the excerpt is in the references): bits 15:9 are **Nout**, the whole audio cycles counted, and bits 8:0 **Rout**, their
duration in ticks of 25,390.625 Hz (26 MHz ÷ 1024). The frequency is **Nout × 25390.625 ÷ Rout**, and the BJ's
measurements match it:

| Value read | Nout | Rout | Frequency | Window | What was playing |
|---|---|---|---|---|---|
| 4028 | 7 | 444 | 400.3 Hz | 17.5 ms | 400 Hz |
| 4029 | 7 | 445 | 399.4 Hz | 17.5 ms | 400 Hz |
| 13809 | 26 | 497 | 1328 Hz | 19.6 ms | the trill, on 1200 Hz |
| 23025 | 44 | 497 | 2248 Hz | 19.6 ms | the trill, on 2300 Hz |
| 11753 | 22 | 489 | 1142 Hz | 19.3 ms | the ramp, at x1 |
| 15853 | 30 | 493 | 1545 Hz | 19.4 ms | the ramp, at x1 |

The trill comes out in between (1328 and 2248 Hz instead of 1200 and 2300) because the window takes a piece of each
tone. The window is the width of the field: the chip counts whole cycles until the 9-bit Rout gets close to 511 ticks
(20.1 ms), and only then hands over the value; in the reads it stayed between 444 and 498. The ~20 ms come from the
silicon, and no document shows a setting for them. The datasheet (p. 7) gives 30 ms of response for SELCALL, with tones
from 400 to 3000 Hz, and 20 ms for DTMF; the deduction, with no document to confirm it, is that `0x6E` is the
measurement of the SELCALL and single-tone detector. Read as a single number, the value looks like "Hz × 10.3", the
scale of `0x71`/`0x72`, but that is a coincidence of the packing; and averages of several reads (x16, x256) mix both
fields, so there the shape of the graph counts, not the number.

### Why SSTV does not come out through `0x6E`

With one measurement every ~20 ms, that is ~7 points per colour line in Martin 1 (146 ms), ~11 in PD290 and ~17 in
Scottie DX, the slowest, against the screen's 160. Reading faster does not help: the loop already reads 40 times per
measurement, and the value only changes when the chip closes the window. A 1-bit picture through the FSK modem (like
[APRS RX](#aprs-receiving)), with `0x6E`'s average on top, was turned down by the owner, because it would come out
coarse. SSTV through the radio itself only works with a wire on the board: the BK4819's audio, through a capacitor, to
PA0 ([section 52](#52-the-received-audio-does-not-reach-the-line-input-dec-1-diagnostic)), from where v188's decoder
would read at 16 kHz. It is the path of the only radios of the family we found receiving SSTV: the SSTV app of armel's
firmware for the UV-K1 and UV-K5 V3 (BK4829) reads RX audio on PA4, a pin of the processor's ADC that those radios'
board wires to the audio, at 9.6 kHz, the same as their APRS RX, and draws in grey on a 1-bit screen; its README and
code are in the [references](referencias/README.en.md).

### The other meters without a manual

From the same fagci excerpt, which is for the BK4829. Three diagnostics on top of v189 checked each one on the BJ's
BK4819 (Dec 2), and three of fagci's readings do not hold here: the AFC scale, the byte order of `0x66` and the two
meters that always read 0 on the BK4819.

- `BJ8300_DIAG_SINAL.anc` shows each register as a number (the average, minimum and maximum over 0.5 s), with noise,
  with a carrier on the channel and with it 2.5 kHz and 12.5 kHz to each side.
- `BJ8300_DIAG_VARREDURA.anc` moves the BJ itself from −30 to +30 kHz, 1 kHz at a time, around a fixed carrier, and
  plots `0x6D`, both bytes of `0x66` and the RSSI. It tunes the way the stock spectrum does (`0x01E4AF1E`): it writes
  `0x38` and `0x39` directly and turns `0x30` off and on again. `*` turns the internal AFC (bit 4 of `0x73`) on and off.
  The first version only drew at the end of the pass, 12 s later, and looked frozen; `BJ8300_DIAG_VARREDURA2.anc` draws
  every 6 points.
- `BJ8300_DIAG_AFC.anc` stays 4 s on each of nine offsets, from −5 to +5 kHz, and records the final `0x6D`, the time it
  takes to get within 10% of the final value and the RSSI.

| Register | Bits | What it is, according to fagci | On the BJ's BK4819 |
|---|---|---|---|
| `0x61` | 7:0 | the signal-to-noise ratio | checks out: ~59 with noise, 170 with a strong carrier (the ceiling) |
| `0x62` | 7:0 | the LNA's peak RSSI | always 0: absent on the BK4819 |
| `0x62` | 15:8 | the RSSI after the RX ADC, in dB | follows the signal (37 with noise, 85 with the strong carrier); the scale was not checked |
| `0x63` | 7:0 | the glitches counted in 10 ms (Beken only says "Glitch indicator") | 49 with noise, 0 with the carrier |
| `0x66` | 15:8 and 7:0 | the relative power of the channel above and of the channel below | **swapped**: the high byte is the channel **below** and the low byte the one above; the response is broad (~15 kHz arcs), so it flags a neighbour but does not measure an exact channel |
| `0x6D` | 15:0, signed | the AFC, the carrier's offset: × 5/6 gives Hz | **~6.15 Hz per unit** (162 per kHz), positive with the transmitter **above** the BJ; it is the internal AFC's correction, so it only holds with the AFC on (bit 4 of `0x73` at 0; the stock value is `0x4682`, on); straight up to ±5 kHz and non-zero up to ~±12.5 kHz; it takes ~3.4 s to get within 10% of the final value |
| `0x6E` | 15:9 and 8:0 | Nout and Rout | checks out (above) |
| `0x7E` | 11:6 | the signal power (Beken only documents the other bits of `0x7E`) | always 0: absent on the BK4819 |

In `BJ8300_DIAG_AFC`, the BJ offset by −2.5, −1, −0.5, 0, +0.5, +1, +2.5 and +5 kHz gave 395, 151, 69, −9, −92, −173,
−419 and −827 (the −5 kHz one came out with the carrier stopping): the test transmitter was ~55 Hz low. With the RSSI
(`0x67`, dBm = value/2 − 160, from the manual) and `0x6F` (the audio level in dB, also from the manual), these meters
became the SIGNAL INFO screen and TRACK in v190 ([section 54](#54-the-meters-the-sql-folder-and-the-scan-times-v190)).

### The SSTV that stayed: microphone only (v188 and v189)

The owner decided to keep SSTV through the microphone only (Dec 2), with sound from outside: a phone or another radio
playing nearby. The SSTV folder has one item, RECEIVE, which opens the screen directly (`MARCA_DIRETO`). The code is in
`firmware/src/sstv.c`, in TEMPRA.

- **The microphone (v188):** the screen opens it through the routines above, with the PTT's gain of 3, at 16 kHz,
  without the DAC and without NR.
  - The audio interrupt only copies each block of 256 samples into a 128 ms ring, and the DSP runs in the screen's
    loop: in the interrupt it needed 264 B of stack, against the stock one's 84.
  - The whole state lives in a 12,420 B block from the stock malloc, given back on exit. If malloc fails, the screen
    says `NO MEMORY`.
- **Each sample's path:**
  - the DC cut;
  - mixing with 2 kHz (8 exact phases) and a 31-tap FIR (1100 Hz), which decimates to 8 kHz;
  - the frequency, from the angle between two consecutive complex samples.
- **What comes out of the frequency:**
  - **The VIS**, read on the average of each millisecond, with its end refined by the 1900→1200 Hz edge of the start
    bit.
  - **Each line's sync**, on the pulse's rising edge (the falling edge depends on the previous colour). It drives a
    phase and period loop: the first 4 pulses lock it, and after that each one corrects a fraction of the error (1/2
    and 1/32). The ADC's clock and the transmitter's never match, and without the loop the picture slants.
  - **The pixels**, which run 64 ms behind, with a 0.5 ms margin at the ends of each channel.
- **The modes:** Martin 1 and 2, Scottie 1, 2 and DX, Robot 36 and PD90, 120, 160, 180, 240 and 290, with Barber's
  timings and slowrx's colours (full-range YCbCr). The picture goes to the screen by its longer side, centred
  vertically:
  - 320x256 becomes 160x128;
  - 320x240 becomes 160x120;
  - 640x496 becomes 160x124.

  Each screen pixel is the average of the source pixels that fall on it.
- **The screen (v189):** without the channel and the frequency, because the radio cannot hear what it receives.
  - It shows MODE and LAST MODE, the tone in double-size text and `PLAY SSTV NEAR THE MIC`.
  - The footer is the MESSAGES screens' one: the microphone level bar, `OK CLEAR`, `# HELP` and `EXIT BACK`.
  - `#` opens the help, which explains the board's limit. `#`, OK and EXIT close it, and so does a picture starting.
  - The speaker stays muted for the whole screen: a carrier in the middle cuts nothing.
  - On exit, with SQL OFF the speaker opens again, and the radio retunes (`ESTADO_RX = 0`), like the MESSAGES box.
- **The PC test:** `tests/teste_sstv.py` compiles `sstv.c` with `tests/teste_sstv.c` and feeds it the audio of each
  mode from pysstv, an independent encoder.
  - The impairments: clean, with noise, clipped, with the clock 0.3% off, and all together with a small speaker.
  - All 65 cases reach the end in the right mode. The average error per colour channel goes from 1 to 9 (out of 255)
    on the clean ones and up to 25 with everything together.
  - pysstv's Scottie 1 does not send the 9 ms pulse before the first line; the `S1pulso` case adds it.

On the radio, v188 decoded the picture from a phone playing next to the microphone (Dec 2). The v189 screen was not
tested on the radio.

### The diagnostics

The first four on top of v188 and the others on top of v189, none released, outside `firmware/releases/` and with
the code outside the repository:

| File | sha256 |
|---|---|
| `BJ8300_DIAG_SSTV_MIC.anc` | `8ce52916ebc66aa9bb8afaf4615db4235fd63b756d8964ff477ef76f7881c0e3` |
| `BJ8300_DIAG_SSTV_MIC2.anc` | `d6f61ff84022e6c6d444cd8e0a24a93aaac954a63fdd4aaf7d6bb277c95ab58f` |
| `BJ8300_DIAG_NIVEIS.anc` | `e30a5e0ccc86ccd66d888ea518fb67877ecba9531fedd7f99afd4f35642eb315` |
| `BJ8300_DIAG_NIVEIS2.anc` | `c29d95ebc103a1c053eb4bfb3213529a108d27e920dc9eac2614a5c65965bfa5` |
| `BJ8300_DIAG_SINAL.anc` | `bc65b9dc224e189fc11ac0f3be972c1b08874737b27fde86a55ea2e2c590b6f3` |
| `BJ8300_DIAG_VARREDURA.anc` | `426f73e30df139bffe833a0dcfad04ae2783ef919c184b2b7c9df49d4838ad3a` |
| `BJ8300_DIAG_VARREDURA2.anc` | `3da7576347982dc2c60ee3429af8aa86a1f913e0d2d08f98b98746c102503567` |
| `BJ8300_DIAG_AFC.anc` | `bd4077ea43b08719b813c66da3d0fb0d286dba1985725e9081e97115d6d9513c` |

## 54. The meters, the SQL folder and the scan times (v190)

The owner asked for everything in a single version (Dec 2), to flash once and test it all together. With what
[section 53](#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics) found in the BK4819's meters, the owner
asked for a signal screen, automatic correction of an off-frequency transmitter (satellite Doppler included), the
adjacent-channel indicator, a waterfall, a squelch that only opens on voice and a folder just for the squelch. From the
survey of other radios' features, the scan times too. v190 brings these. The TX alerts, the priority channel
and Morse with a tone filter were left for later ([below](#what-was-left-for-later)).

### The RAM and the new settings record

The settings block the cable sees (`0x14B6C..0x14B8B` and `0x14BCC..0x14BEB`) and the rest of the 39 saved bytes, up to
`0x14BF3`, have no free byte left. The new settings live in a record on the data chip at `0xDC000`, free in the chip's
map ([section 3](#3-data-flash-map-1-mb)). The record has the `XTR1` mark and the `le_registro`/`grava_registro`
checksum, like the Morse one (`0xD4000`) and the APRS one (`0xD5000`). Zeroed, each field takes the stock value.

| Byte | Item | Values |
|---|---|---|
| 0–3 | the mark | `XTR1` |
| 4 | SQL > MODE | 0 NORMAL, 1 SNR, 2 VOICE |
| 5 | SQL > SNR LEVEL | 1 to 9 (anything else, 5) |
| 6 | SQL > VOICE LEVEL | 1 to 9 (anything else, 5) |
| 7 | SQL > HANG TIME | 0 OFF, 1 = 0.5 s, 2 = 1 s, 3 = 2 s, 4 = 3 s |
| 8 | SCAN > RESUME TIME | 1 to 7 = 1, 2, 3, 5, 8, 10 and 15 s; 0, or anything else, = 5 s, the stock one |
| 9 | SCAN > SCAN LAMP and STOP BEEP | bit 1 and bit 2 |
| 10–29 | reserved (the first four for TX and the priority channel) | 0 |
| 30–31 | the checksum | |

The squelch looks up the mode every 10 ms, and the data chip cannot be read there. So the copy goes to RAM, at
`0xD4A8..0xD4BF`: 24 B that nothing in the stock firmware uses.

- **Where it sits:** boot copies 54,440 B from flash to RAM (`0x01E0016E`), up to `0xD4A8`. The main stack starts with
  the `0x5A5A5A5A` guard at `0xD4C0` (`0x01E53B82`), and the processor's stack limit runs from `0xD4D0` to `0xDCD0`
  (`0x01E37614(1, 0xD4D0, 0xDCD0)` at `0x01E5402C`). No instruction references the range between the two: only the
  54,440 shows up, as the copy's size.
- **The rest of the RAM is all spoken for:**
  - the bss at `0xDD20..0x1EE74`, and the data up to `0x1F2E8`;
  - malloc at `0x1F2E8..0x2BF00` and `0x2D200..0x2FF80`, in 128 B pages (`0x01E53A24`);
  - Bluetooth's 4,608 B at `0x2C000..0x2D200`.
- **Validation:** at boot the range holds garbage. The first byte (`0x5E`) says whether the copy is valid; without it,
  the radio behaves like the stock one.
- **Who loads the copy:**
  - boot (`gancho_partida`);
  - the cable, which accepts writes to the `0xDC000` sector (`gancho_cabo`) and reloads the copy afterwards;
  - each item's set, which writes the record and reloads the copy.
- **SYSTEM > MEMORY** now shows 308 KB free on the data chip (`DADOS_LIVRES_K`), not v187's 312.

### TOOLS > SIGNAL INFO

The item opens the screen directly (`MARCA_DIRETO`). It reads a round of registers every 25 ms, averages each 250 ms
window and draws it. Reads closer together would keep the bus busy non-stop, and that leaked into the demodulated audio
([v122's whistle](#the-whistle-and-the-pop-of-the-loop-v116-to-v124)): 25 ms is the pace APRS RX has used since then.

| Row | Where it comes from |
|---|---|
| RSSI | `0x67`, in dBm, with the S unit next to it (S9 = −93 dBm, 6 dB per S; above that, S9+dB) |
| SNR | `0x61`, as a bar and in % ((value − 24) × 100 / 146: 24 is the floor, 170 the ceiling) |
| OFFSET | `0x6D` × 6.15 Hz: how far off the transmitter is. Green below 500 Hz, amber up to 2 kHz, red above. `AFC OFF` with the internal AFC off (bit 4 of `0x73`), and a dash with the squelch closed |
| TONE | `0x6E` in Hz (Nout × 25,390.625 / Rout), only with the squelch open: on noise it reads ~1100 Hz |
| AUDIO | `0x6F`, the audio level |
| NEAR | `0x66`: DN is the high byte (the channel below), UP the low byte (the one above), amber from 55 |
| NOISE and GLITCH | `0x65` and `0x63` |

- **The speaker:** follows the chip's RSSI-and-noise squelch (bit 1 of `REG_0C`). The channel's CTCSS/DCS does not
  count.
- **The keys:** OK freezes (`HOLD`) and EXIT leaves. On exit the radio retunes (`ESTADO_RX = 0`), like the MESSAGES
  box.
- **TRACK (`*`), only with the internal AFC on:** it corrects an off-frequency transmitter or a satellite's Doppler.
  - Every 2 s, with the squelch open, the tuning moves half of what the internal AFC is still correcting (the
    accumulated correction adds the offset / 20, in 10 Hz steps).
  - It moves half a step at a time because the AFC takes ~3.4 s to settle, and that way it does not oscillate. The
    limit is ±15 kHz.
  - The tuning goes straight into `0x38`/`0x39`, starting from the frequency the chip had on entry (which already
    includes the crystal correction), turning `0x30` off and on again, like the stock spectrum (`0x01E4AF1E`). The
    general one, `0x01E440CE`, would apply the crystal correction again.
  - OFFSET then shows the total: how far the tuning has moved plus what the AFC is still correcting.
  - The stored channel does not change, and TX stays on the nominal frequency. `*` again goes back to the entry
    frequency.
- **The AFC back to zero (v196):** the chip's AFC only goes back to zero when the receiver tunes again (`0x30`
  turned off and on). Without TRACK the screen never tuned, and the AFC kept adding up: the owner left it on a
  repeater and OFFSET climbed without stopping (+8954 Hz in the photo, at −70 dBm with SNR at only 44%); turning TRACK
  on, which tunes, brought it down and it settled. Now the screen tunes on entry, every 5 s without a signal (with the
  squelch closed the speaker is muted and does not click; with TRACK this is the return to the entry frequency, which
  already existed) and as soon as the AFC goes past 12.5 kHz, beyond its reach (then at the point TRACK is on). With
  SQL OFF the squelch never closes, and only the last one applies.

### TOOLS > WATERFALL

A sweep of its own around the frequency the chip is on (the `0x38`/`0x39` one on entry), in 80 points.

- **The step:** the up arrow cycles through 6.25, 12.5, 25, 50 and 100 kHz, and the screen starts at 12.5. Changing the
  step clears the history.
- **Each point:** tuned directly, as in TRACK, with a 6 ms wait and one RSSI read. A pass takes ~0.7 s: a transmission
  shorter than that may show up as a dot, or slip by.
- **The screen:** each pass becomes a row. The last 64 stay in a 5.2 KB block from the stock malloc while the screen is
  open, newest on top, coloured by strength: eight shades, from the blue of noise (below 40, the RSSI / 2) to red (100
  or more). Above them, 30 px with the current pass's spectrum.
- **Sound and keys:** the speaker stays muted, because the tuning moves all the time. OK freezes, EXIT leaves and the
  radio retunes.

### The SQL folder

The map of the stock squelch in the signal loop (the state table is the `tbh` at `0x01E467A6`):

- **`0x01E44818` answers "open?":**
  - 1 with SQL OFF;
  - 0 with `b[0x15372] == 1`;
  - otherwise bit 1 of `REG_0C`, the chip's RSSI-and-noise squelch.
- **Who calls `0x01E44818`:** the watch (state 3, at `0x01E47C98`, which asks for 5 confirmations in a row before going
  to state 4), the scan (`0x01E46A7A..0x01E46FEC`) and `0x01E4532C`.
- **`0x01E4487E` answers "closed?":** 0 with SQL OFF, otherwise bit 1 inverted. Reception calls it, in states 4
  (`0x01E47502`) and 6 (`0x01E47516`).

v190 swaps the three reception calls (`CHAMADAS_LIVRE`): `sql_abre` replaces the watch's, `sql_fecha` the two in
reception. The scan keeps the stock one. With SQL OFF (NORMAL LEVEL at 0), everything stays as stock: always open. The
channel's CTCSS/DCS is still checked by the stock code after the opening.

| Item | What it does |
|---|---|
| MODE | **NORMAL**, the stock squelch. **SNR** opens with `0x61` at 62 + 10 × SNR LEVEL or more (72 at 1, 152 at 9; noise gives ~59, a strong carrier 170) and closes when it drops 8 below that, so it does not chop at the threshold. **VOICE** only opens on speech (below) |
| NORMAL LEVEL | the stock SQUELCH, with the new name (the builder's `RENOMES`), from 0 (OFF) to 9 |
| SNR LEVEL and VOICE LEVEL | from 1 (opens easily) to 9 (demanding); 5 by default |
| HANG TIME | how long the audio stays open after the signal goes: OFF, 0.5, 1, 2 or 3 s. It applies in all three modes |
| TAIL CUT | the stock one, which came from the AUDIO folder |

VOICE is our own design: vuurwerk's "smart squelch" requires a commercial licence to be ported. It counts points on
each read:

- **adds 3** when the audio tone (`0x6E`, in 16 Hz steps) moves more than one step, with the level (`0x6F`) at 40 or
  more and the tone between 150 and 2600 Hz: speech changes pitch all the time;
- **subtracts 1** with a steady tone (a whistle, data);
- **subtracts 2** with low audio or the tone out of range (dead carrier, noise);
- **caps at 60.**

It opens with the SNR above the level-1 threshold (72) and the points at 2 + 3 × VOICE LEVEL or more (5 to 29). It
closes when the SNR drops below 72, or when there is no speech and the points reach zero. In reception, the SNR and VOICE
modes read the chip on every third call (30 ms) and repeat the answer in between, for the same reason as v122's whistle.
The thresholds are starting points: the test on the radio is what will settle them.

### The scan times

- **RESUME TIME:** the scan arms the stock 5 s on a 100 ms counter (`h[0x14618]`, counted down by the tick at
  `0x01E417B4`). It does so with `r0 = 50; h[r4+0] = r0` (bytes `4832c860`) in four places: `0x01E46EB2` and
  `0x01E46ECC`, in one scan mode, and `0x01E46F4E` and `0x01E46F68`, in the other. All four become a call to
  `retomada_tempo` (`CHAMADAS_NO_LUGAR`), which sets the chosen time: 1, 2, 3, 5, 8, 10 or 15 s.
- **SCAN LAMP and STOP BEEP:** where the scan stops on a signal, the stock code does `r0 = 1270` (bytes `40e0f604`, at
  `0x01E47748` and `0x01E47768`). It is swapped for `busca_parou`, which returns the same 1270 and, depending on the
  bits:
  - lights the backlight through ABR (`0x01E3951C`);
  - asks for beep 6 (`0x01E38B4C`).
- **The stock beep, `0x01E38B4C`:**
  - only plays with KEY BEEP (`b[0x14B72]`) on, so `busca_parou` turns it on for the call and restores it afterwards;
  - refuses to play during TX (`b[0x1533C] == 1`) and with `b[0x14950]` non-zero;
  - only puts the tone in the queue (`b[0x14924..]`, which the loop waits to empty before moving on).

  The player was not mapped. If it checks KEY BEEP again, STOP BEEP does not sound with KEY BEEP off.
- **Going back to the start on EXIT** (other radios' "scan return") was left out: there is no RAM to keep the starting
  point.

### CHIRP and Tempra Link

- **The CHIRP driver** reads the `0xDC000` sector with the others and writes it, like Morse and APRS, only when it
  changes.
  - In the image, the block comes after APRS, and the image grows by 64 B. An older image gets the block erased.
  - The items are in the **SQL and scan** group: the mode, the two levels, hang time, resume time, the scan's lamp and
    beep. NORMAL LEVEL and TAIL CUT stay in Basic, as the stock squelch and STE.
  - On firmware before v190 the radio answers the ACK without writing, and the read-back gives the error asking for
    v190.
- **Tempra Link** (Windows and Android) reads and writes the `$DC000` area (`AREA_EXTRA`). Its menu comes from
  `gera_menu.py`, with the SQL folder and the new SCAN items.
  - The generator now redoes the records' checksum before testing whether a setting writes the whole byte. Without it,
    the driver read the record as erased, and the scan's two bits, which share byte 9, became the whole byte: one would
    erase the other.
  - A backup from before v190 opens with the area erased.
  - A radio from before v190 gives its own error.

### What was left for later

- **The TX alerts** (the warning before TOT, the end-of-TX alert, the timers, battery in %, the CTCSS lead-in) depend on
  what the radio does today:
  - The stock beep does not play during TX (above), so an audible TOT warning has no ready-made path.
  - TX step 2 (`0x01E46D3E`) arms TOT at `b[0x1534B]`/`b[0x1534C]` (in 100 ms; TX TIMEOUT × 300, or 600 at index 6, at
    `0x01E46CDC`; × 150 since v213). In the last 10 s (the count at 99 or less: the 99 is an immediate at `0x01E46D5E`), every 0.5 s, it
    calls `0x01E4132A(2)`, which toggles bit `0x40` of the BK4819's `0x33` (the chip's GPIO, `0x01E40CAC`).
    Hypothesis: it is the LED blinking as a stock pre-warning. It still has to be seen on the radio.
  - The timers and the % touch screen B, in `.livre`, which has little room.
- **The priority channel** (item 10 of the survey) needs the scan and the watch mapped, and RAM, which has run out: 1 B
  is left in the `0xD4A8` range. The way out would be a malloc block requested at boot, with the address / 4 in a
  16-bit field.
- **Morse with a tone filter** (`0x6E`) would touch the Morse RX, approved on the air.
- **A ROGER of up to 3 s in MP3** is under analysis. The stock MP3 decoder became `.livre`, so the likely path is Tempra
  Link converting the sound and the radio playing it through the DAC, like the APRS AFSK.

### The build and what was tested

The new code grows to 17,677 B in TEMPRA, in 5 sectors (the 6 images grow by `0x5000` B). `.livre` has 1,447 B free,
and the menu table 112 of 128 slots (20 folders). `BJ8300_BANK.anc` (outside `firmware/releases/`) is 4,186,720 B,
sha256 `149f332672c39787612fa85f3546d45c424e89cd61f0a50ac204d30e80ed05cc`.

**Tested on the PC:**
- the build ("tudo certo", and the stack equal to stock at the three roots; the worst menu set at 728 of 740 B);
- the preview of the new screens;
- the CHIRP driver tests (`teste_clonagem` with the new 8f to 8h, and `teste_chirp_real`);
- the Tempra Link tests (the simulated radio writing the sector, an older firmware, an older backup and the check
  through the driver), with the layout at the five scales;
- the Android APK, built and not installed.

**On the radio, nothing in v190 was tested.**

## 55. The dirty settings sector, the recalibrated squelch and TRACK by SNR (v191)

The first test of v190 on the owner's radio (Dec 2) found three things, and v191 fixes all three. On the same day Tempra
Link gained control over the folders it fills by itself.

### The new items that did not save from the menu

- **The symptom:** the SQL and SCAN items opened, let a value be chosen and went back to the old one; the stock items
  saved. Once Tempra Link had written MODE, all of them saved from the menu too.
- **The cause:** `grava_registro` only writes to an erased sector or one with our mark (`setor_livre`, the Oct 24 guard
  that protects the logo). The owner's `0xDC000` was not erased. The cable erases the sector before writing, which is
  why Tempra Link got through, and left the sector with the mark.
- **What was there:** Tempra Link's automatic backup, taken on the read before the write, brought the 64 B. They are 32
  pairs of bytes: one goes from 0 to 127, and the other climbs by 6 (`0xC6`, `0xCC`, `0xD2`… up to `0x80`). That is the
  shape of a diagnostic capture, with a 7-bit level and a clock of 6 ms per step. v147d recorded exactly that from the
  Morse loop ([section 36](#36-the-morse-messages-screen-v144-to-v148)), and it is very likely a leftover from it, written
  after the Oct 24 map, which found the sector erased. The address it used was not recorded. A radio that never ran a
  diagnostic should have the sector erased.
- **The fix:** `setor_livre` accepts the dirty settings sector and erases it, as the Morse history has done since v147.
  - It only does so with a data chip of 1 MB or more (`chip_de_1mb`): on a 512 KB one `0x8F000` mirrors the
    calibration at `0xF000`, and `0xDC000` would land on the fonts, so the refusal stays.
  - The other sectors keep the guard.
  - On the owner's radio, which the cable already cleaned, the fix cannot be seen.

### The recalibrated squelch

- **VOICE hardly opened:** only when shouting, and only at level 1. On SIGNAL INFO, the owner's speech gave AUDIO 64,
  TONE 741 Hz and SNR 97%, and the dead carrier AUDIO 24. v190's floor of 40 sat in the middle, so it does not explain
  everything.
  - VOICE took 1 point off on every read where the tone had not changed, and `0x6E` only brings a new window every
    ~20 ms.
  - The hypothesis, since the call rate was not measured, is that repeated reads of the same window ate the points that
    speech earned.
  - Since v191 it keeps the `0x6E` of the last window (`voz_bruto`, in place of `busca_ate`, which nothing used) and
    only counts a new window.
- **The new scales, as the owner asked:** v190's SNR LEVEL 4 becomes 6, and v190's VOICE LEVEL 1 or 2 becomes 8.

| Level | SNR: opens with `0x61` at | VOICE: `0x6F` floor | VOICE: points to open |
|---|---|---|---|
| 1 | 62 | 26 | 1 |
| 2 | 70 | 28 | 2 |
| 3 | 78 | 30 | 2 |
| 4 | 86 | 32 | 3 |
| 5 | 94 | 34 | 3 |
| 6 | 102 | 36 | 4 |
| 7 | 110 | 38 | 4 |
| 8 | 118 | 40 | 5 |
| 9 | 126 | 42 | 5 |

- **Closing:**
  - SNR closes 6 below the threshold, or below 60 (noise gives ~59);
  - VOICE closes with the SNR below 72 (`VOZ_SNR_MIN`, v190's level 1), or when the points reach zero.
- **VOICE's points:** a window with speech adds 3 (up to 60), one with a steady tone takes 1 off, and one with low audio
  or a tone outside 150 to 2600 Hz takes 2 off. With 60 points and silence taking 2 per window, the audio stays ~0.6 s
  after the speech.

### TRACK by SNR

- **What the photo showed:** with the carrier 12.5 kHz below the channel, RSSI −24 dBm, SNR 76%, NOISE 55 and GLITCH
  208. The noise squelch stayed closed, and TRACK, which only moved with it open, never started. The DN bar lit up,
  which confirms that the high byte of `0x66` is the channel below.
- **The change:** a signal is now the squelch open or the SNR at 50% or more (97 on `0x61`; noise sits at ~24%), and
  OFFSET shows in that case too.
- **Going back by itself:** after 5 s without a signal, TRACK goes back to the entry frequency and waits for the next
  one, on either side. Before, it stayed where it stopped, and a carrier on the other side of the channel ended up 25 kHz
  away, outside the AFC's reach.
- **What is not known:** whether the AFC gives a useful reading with the signal at the edge of the filter. Only the
  radio will tell.

### The folders Tempra Link fills by itself

The owner did not know that Tempra Link keeps a backup on every read and the downloaded firmware in
`%LOCALAPPDATA%\TempraLink`, and asked to see and clear them.

- **The `Guardados` unit**, the same in both Tempra Links and in the phone app:
  - keeps the newest 30 automatic backups, recognised by the name with the seconds (`BJ8300-yyyymmdd-hhnnss`); one
    saved with the button only has the hour and minute, and the other radio's have another prefix, and neither counts;
  - keeps the last 5 downloaded firmware files, by the date they were written to the folder, because the version in the
    name does not sort (V4.10T would come before V4.9T). One that was already downloaded and is used again gets the
    current date.
- **The pages:**
  - Backup says how many automatic backups there are and where, with **Open the folder** and **Clear...**, which asks
    first;
  - Firmware says on one line how many firmware files were downloaded, with the same two buttons.
- **On the phone:** only the clean-up to 30. There, a backup kept with the button has the same name and counts.
- **The tests:** `TesteGuardados` (BJ and UV) checks both clean-ups with files from both radios and with other names.
  The layout test caught the backup note label with `AutoSize`, which shrank to 57 px, and the BJ's Firmware page going
  past the end at 125%. Now all five scales pass on both.

### The build and what was tested

The new code is 17,765 B in TEMPRA, in the same 5 sectors. `BJ8300_BANK.anc` (outside `firmware/releases/`) is
4,186,720 B, sha256 `6e7cec3f8c3d5c1f2cf07600269520f139b5a06ef1bc5b421b155f710e33396e`.

**Tested on the PC:**
- the build ("tudo certo", and the stack equal to stock);
- the firmware and CHIRP driver tests;
- both Tempra Links, with the layout at the five scales;
- the Android APK, built and not installed.

**On the radio, v191 has not been tested yet.**

## 56. ROGER with three melodies and three sounds, and the scan stop beep (v192)

The owner asked (Dec 2):
- for up to three sounds of their own as a roger, from an MP3 or WAV of up to 3 s;
- for Tempra Link's keyboard melodies in three slots;
- for a scan stop beep that can be heard: "a single tone, beep-beep, that does not click and is not annoying".

They also asked that none of this break the earlier versions or the backups (below, [Compatibility](#compatibility)).

### The ROGER item

There are 11 options: OFF, BEEP 1, BEEP 2, COIN, TONE1200, **CUSTOM 1 to 3** (5 to 7) and **SOUND 1 to 3** (8 to 10). The
old CUSTOM is CUSTOM 1, and its value is still 5.

- **The path in the firmware:** the stock end of TX (`0x01E44604`) takes every value other than 0 and 2 down the BEEP
  path ([section 39](#39-the-screen-portrait-the-dark-screen-roger-custom-and-the-menus-dead-routines-v162-to-v165)).
  - From 5 to 7, `gancho_roger_tons` calls `roger_custom` with the melody's sector.
  - From 8 to 10, `gancho_fim_tx` plays the sound before the stock end and calls the end with the roger zeroed.
  - A firmware before v192, with 6 to 10 in the byte, plays the stock BEEP, and nothing breaks.
- **In CHIRP:** the value now has 4 bits, the base class's 2 `roger` bits and the 2 low bits of `unused_9017`. The notes
  and the sounds, as before, only Tempra Link writes.

### The three melodies

CUSTOM 1 stays where it was, at `0xDA000`. 2 and 3 go to `0xDD000` and `0xDE000`, free in the map, right after the new
settings sector. Each melody has its own sector, so Tempra Link writes one without erasing the others: the cable erases
the whole sector on the first block. The record is the same as before (section 39).

In Tempra Link:
- the two new areas go at the end of the list ($DD000 and $DE000, $C0 each);
- the notes editor gains the CUSTOM 1 to 3 tabs.

### The three sounds

**The MP3 decoder:** JieLi's stock one no longer exists, because it became `.livre`
([section 29](#29-the-space-of-the-voice-paths-v138)). Tempra Link opens the file, and the radio only plays the ready
sound.

- **The format:** a 16 B header and the samples right after it.
  - The header holds `SND1`, the number of samples (up to 24,000, or 3 s), the checksum (0x1234 plus every sample byte,
    in 16 bits) and an 8-letter name.
  - The samples are 8 kHz, unsigned 8-bit (128 is silence).
  - Each slot takes 6 sectors (24 KB): `0xDF000`, `0xE5000` and `0xEB000`. The cable writes from `0xDC000` to `0xF0FFF`.
- **On the air (`firmware/src/som.c`):** it is the APRS path ([section 24](#24-morse-and-aprs-v65)), which already works
  on the air.
  1. `roger_som` checks the whole slot by its checksum. What does not check out does not play, and the stock end goes on
     with no roger.
  2. It sets bit 2 of `0x30` (the BK4819's microphone ADC) and sets `ESTADO_MSG` to `'S'`.
  3. The microphone hook (`gancho_mic`) calls `som_bloco`, which puts the sound's samples in place of the microphone's,
     straight into the DAC, at 16 kHz. Each 8 kHz sample becomes two: the average with the previous one, and itself.
  4. The level is the AFSK's, ±8,128.
  5. Scramble and the subtone stay as for voice.
- **The memory:** the loop reads the chip in 256 B chunks into a 2 KB ring. Both sit in video memory (`0x10190`), which
  the interface does not use while the content plays, and so they stay off the stack.
- **How it ends:** pressing PTT again cuts the sound, and a 4 s deadline holds TX if the microphone blocks do not come.
  After that, 60 ms of silence for the DAC to drain.
- **The stack:** the first version called the stock end from inside `roger_som`, and the signal loop's and the
  interface's stack went 52 B past stock. The build refused it. The stock end stayed in `gancho_fim_tx`, as it was, and
  the three roots went back to the stock size.

**In the PC Tempra Link (`tempralink/SomRoger.pas`, with nothing of a window):**
- The MP3 or WAV opens through Windows Media Foundation, the same reading as "Import MIDI or sound".
- `SomDe8kHz` converts to 8 kHz:
  - a windowed sinc (Hann) with the cutoff at 3.6 kHz, ±8 samples;
  - outside the file the sound is 0, and the division is always by the filter's whole sum. Dividing only by the part
    inside the file gave a false peak at the edge, which the test caught;
  - with no DC component, without the trailing silence (below 2% of the peak) and with the peak at full scale.
- In the TX folder, the SOUND 1 to 3 tabs take the keyboard's place: **Open MP3 or WAV**, the start, **Listen**, **Write
  to radio** and **Erase from radio**.
- Reading the radio brings only the start of each slot, three blocks, to show what is there.
- The sounds are not part of the backup: reading 72 KB on every read would triple its time.

**On the phone (`tempralink/celular/SomCelular.pas`):**
- The file comes from the Android picker (`ACTION_OPEN_DOCUMENT`, `audio/*`).
- MediaExtractor and MediaCodec decode it to 16-bit PCM; from there on it is the same `SomRoger`.
- The TX folder has the CUSTOM 1 to 3 and SOUND 1 to 3 rows.
- This was not tested on a phone.

### The scan stop beep

It was B6 (930 and 700 Hz), the key beep itself
([section 30](#30-the-key-beep-map-the-bk4819-beep-left-in-v139)). It is now B4: 1400 Hz, pause, 1400 Hz, a stock
`.sin` that no key uses. It goes out through the same JieLi DAC, which does not click; the BK4819 path clicked in v138.

### The UV-17L

Parity where it fits:
- the three melodies, CUSTOM 1 to 3, at `0x1E0000`, `0x1E1000` and `0x1E2000`;
- the firmware grew 32 B, and 576 are left;
- the UV's Tempra Link gained the tabs.

The sounds do not go in. The Dec 2 diagnostic on the radio measured it: the UV's stock voice PWM (PA11) plays on the
speaker but does not reach the transmitter, and the microphone only reaches the processor as the VOX envelope (PA0).

### Compatibility

- **An old backup in the new apps** opens, and the areas it lacks come erased: melodies 2 and 3, like ROGER (v164) and the
  new settings (v190). The tests cut the trailing areas off the file and open it: the last four on the BJ, the last two
  on the UV.
- **A new backup in the old apps:** by their `Abre` code, which only looks for the areas it knows, the new areas are
  ignored. This was not tested with the old executables.
- **An older firmware with the new app:** what it does not keep (melodies 2 and 3, the sounds) gives the error asking
  for v192, after the rest has been written: the new areas are the last ones written. The tests use the simulated
  radio without the new sectors, on the BJ and on the UV (where the refusal comes from the firmware itself, with `!`).
- **The older CHIRP driver** reads 3 bits of the ROGER (`(unused_9017 & 1) << 2 | roger`). With 6 to 10 in the radio,
  the value falls outside its list and it shows OFF. Only if the roger is touched on its screen does the radio's choice
  change; the notes and the sounds stay. This comes from reading the code and was not tested in CHIRP.

### The build and what was tested

**SYSTEM > MEMORY** now shows 228 KB free on the data chip (`DADOS_LIVRES_K`), not 308: the 80 KB from `0xDD000` to
`0xF0FFF` belong to the melodies and the sounds, written or not.

The new code is 18,353 B in TEMPRA, in the same 5 sectors, and `.livre` has 1,403 B free. `BJ8300_BANK.anc` (outside
`firmware/releases/`) is 4,186,720 B, sha256 `290eee25264accbae36a6b0b7856428924abd1f0054e5bf5b6a1b3c64df2319f`.

**Tested on the PC:**
- the build ("tudo certo", and the stack equal to stock);
- the new `tests/teste_som.py`, with 11 cases: the whole sound interpolated at 16 kHz, `0x30` restored, the erased slot,
  the wrong checksum, the length over 3 s, CUSTOM that plays no sound, the PTT that cuts and the full 3 s within the
  deadline;
- `teste_roger.py`, with the three slots, and the rest of the firmware and CHIRP driver tests;
- both Tempra Links: `TesteSomRoger` (the conversion, the record, the header, writing and erasing over the cable, the
  older firmware), the melodies by slot and the old backup, with the layout at the five scales and the SOUND panel;
- the UV firmware tests.

**On the radio, nothing in v192 was tested.**

### v193: VOICE LEVEL again

The owner tested v191's VOICE and asked (Dec 2) for level 8 to become 4, with the scale kept going up and down. Level n
is now v191's n + 4: the `0x6F` floor at `32 + 2n` and `(n + 6) / 2` points to open.

| Level | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| `0x6F` floor | 34 | 36 | 38 | 40 | 42 | 44 | 46 | 48 | 50 |
| Points to open | 3 | 4 | 4 | 5 | 5 | 6 | 6 | 7 | 7 |

Up to 9 the owner's speech clears the floor (it gave AUDIO 64 on SIGNAL INFO). The counting, the closing and SNR do not
change. `BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `91fc47523493dbc352784d6dc236edb234ea6949efafe45e27d94950b3481cdb`. Tested on the PC (the build and
the firmware tests); not on the radio.

## 57. TOOLS > SPECTRUM (v194)

The stock spectrum (screen mode 20) only opened from a side key set to SPECTRUM, on PF2, PF2 LONG or PF3. The owner
asked (Dec 2) for a menu item.

**The key's path, in the disassembly:**
1. The key reader, in the signal loop (`0x01E46478..0x01E464E2`), reads the pressed side key's function (`b[0x14BD7]`,
   `b[0x14BD8]` or `b[0x14BD9]`, settings `0x902B`, `0x902C` and `0x902D`).
2. It turns it into an event through the table at `0x01E5FDC5`: RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12,
   SOS 3 and SPECTRUM 36. PTTB (function 7) has its own path.
3. It queues the two-byte event `{0, code}` through `0x01E43E84`. The queue (`0x01E43DE4`) has 32 slots, with the first
   byte at `0x14B4C` and the code at `0x14B2C`; operation 0 takes, 1 puts at the end and 2 puts at the front.
4. The interface takes the event (`0x01E4832E`, into `b[sp+12]` and `b[sp+13]`) and, on the main screen (mode 0),
   takes the code to the action with the same number (`0x01E4B946` to `0x01E4BE1C`, the actions' `tbh`).
5. Action 36 is the spectrum entry (`0x01E4CF78`), which goes back through the common tail (`0x01E4C662`) to the loop.

Nothing on this path reads the event's first byte: the handler's reads of `b[sp+12]` are on other paths.

**Why the item does not call the entry:** it is a case of the key handler and uses its registers (`r4`, `r10`, `r13`).
And the item's set runs inside the menu engine, which after the set still closes the editing and redraws.

**The item (`medidores.c`):**
- The set (`espectro_pede`) waits for OK to be released and only asks.
- The signal loop's key reading (`gancho_teclas`, `mensagem.c`) does the rest:
  1. it waits one idle cycle, for the engine to finish the OK;
  2. it injects EXIT (5 readings pressed, 11 released, like the OK of the MESSAGES screen's return) until the screen
     mode leaves the menu;
  3. on the main screen, it queues event 36, the same one the key would.
- A real key, PTT or 6 EXITs without the menu closing give up, and the key beep stays silent until the end.
- The request is bit 5 of `0x9046` (`b[0x14BF2]`). Bits 0 to 4 belong to the MESSAGES screen, and 7 to the amplifier.
  The reading count is the same as the return's (`0x9043`, `b[0x14BEF]`).

**The stack:** the signal loop's and the interface's stay at stock (620 and 740 B). The menu table has 113 of 128 slots.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `8dd1f26d795c5253cce0dedb5908499819129d553bd80fe824ce55bb96e89e69`. Tested on the PC (the build and the
firmware tests); not on the radio.

## 58. The new WATERFALL, TRACK at the channel edge and the spectrum reading (v195)

The owner tested v194 and sent photos (Dec 3): TRACK did not correct a transmitter 12.5 kHz below, clicked every ~2 s
and flashed TONE, and the spectrum bar, sweeping, did not rise past half on a strong carrier. They also asked for a
WATERFALL with the spectrum's keys.

**WATERFALL** (`medidores.c`, `cascata_grava`; the screen in `telas.c`, `tela_cascata`):
- **The keys** are the spectrum's. The raw ones (those in `remoto.c`): 6 to 8 are 1 to 3, 10 to 12 are 4 to 6, 14 to 16
  are 7 to 9, 13 is 0, 9 is `*` and 17 is `#`. The typed centre (6 digits, in kHz) counts from 18 MHz up, and EXIT
  deletes the last digit before leaving.
- **AM/FM** is the factory routine `0x01E4404E`, through the entry `0x01E440C4` (r0 = 1 is AM, anything else FM): it
  writes `0x31`, `0x42`, `0x2A` and `0x2B` only when the mode changes (the state is in `b[0x129AC]`). On the way out the
  screen sets FM, and tuning again (`ESTADO_RX` at 0) sets AM where the channel asks for it (`0x01E47B74`).
- **The step and AM** live in two of the 14 reserved bytes of the `XTR1` record (`0xDC000`): `cascata_passo` (the step
  + 1; 0, an old record's, is the default, 12.5 kHz) and `cascata_am`. The record is only written when the screen
  closes, and only if it changed. CHIRP and Tempra Link rewrite the record with the bytes they do not know as they read
  them.
- **The screen:** the centre in the large font, the start and the end (the ends of the 80-point window, rounded to kHz)
  small on each side, the start, middle and end marks, the sweep's spectrum in a 20 px panel and 58 sweeps (it was 64).

**TRACK** (`rastreio_passo`), every 2 s with a signal:
- **Half of what the AFC corrects**, as before, but nothing below 150 Hz. Tuning (`0x38`/`0x39` and `0x30` turned off
  and on) only happens when the correction changes: up to v194 it was repeated every 2 s, and each one clicked in the
  speaker and gave a false TONE.
- **At the edge:** the AFC only sees up to ~12.5 kHz ([section 53](#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics)),
  and in the owner's photo, with the transmitter 12.5 kHz below, OFFSET read −10 Hz, with SNR at 75%, NOISE 62, GLITCH
  156 and DN in amber (~63), UP near 27. With 20 glitches or more (a clean channel gives 0), the AFC below 500 Hz and one
  neighbour at 55 or more (the screen's amber) and 20 above the other, TRACK moves 5 kHz towards it. At 7.5 kHz the AFC
  reads, and the half step takes over. With no signal for 5 s it goes back to the entry frequency, as before.

**The spectrum reading.** The factory reading (`0x01E4ACFC`) reads `0x67` once (the call at `0x01E4AD00`), and the
sweep (`0x01E4AF6E`) and the parked point (`0x01E4AED8`) call it. Since v20 each point is read on the loop pass after
the one that tuned it, at least 10 ms later. Even so, on a strong carrier the sweeping reading came out at −58 dBm and
the parked one at −19, with the bar rising while the spectrum stayed parked there: the receiver is still settling. The
call at `0x01E4AD00` goes to `espectro_rssi` (`medidores.c`): above −110 dBm it reads again every 2 ms while the value
rises 1 dB or more, up to 20 times, and returns the largest; in the noise, a single reading, and the sweep keeps its
speed. WATERFALL uses the same reading. The cause (most likely the chip's AGC) was not measured: the test on the radio
will tell whether this is enough.

**SIGNAL INFO** loses EXIT from the footer, like WATERFALL. **The UV-17L** gets the same, and its screens' footer now
has the key in a dark label, like the BJ's.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `1784c52cdd3c97afa736d0d11f7f846dd4e6e8e629381fde0671ac576f2f1991`. Tested on the PC (the build, with the
factory stack, and the firmware and CHIRP driver tests); not on the radio.

## 59. The SQL levels by the SIGNAL INFO numbers, SET SQL and the main screen's S (v197)

The owner asked (Dec 3) how SNR and VOICE were calibrated and suggested replacing the levels 1 to 9 with values the
SIGNAL INFO screen shows, in 10 positions, so the limit can be picked by looking at the signal to be filtered. The owner
also asked for a key on SIGNAL INFO that puts the SQL just below the signal on the screen, and for dB on AUDIO, and
showed, with two photos, that the same noise read S2 on the main screen and S7 on SIGNAL INFO.

**The levels** (`ajustes.c`):
- SNR LEVEL and VOICE LEVEL have 10 positions, 25 to 70 in steps of 5. SNR LEVEL is in %, the SIGNAL INFO SNR
  ((`0x61` − 24) × 100 / 146). VOICE LEVEL is in dB, the AUDIO floor: `0x6F`, which Beken's register list gives in dB;
  the scale was not checked on the radio.
- The SNR threshold is the first `0x61` the screen shows with that % or more, `24 + ⌈% × 146 / 100⌉`: 61 (25%) to 127
  (70%). Once open, it closes as before, 6 below the threshold or below 60.
- VOICE opens with a fixed 5 points. They went from 3 to 7 with the level, but each speech window is worth 3, and the
  difference was 20 to 40 ms. Its minimum SNR stays at 72 (~32%).
- The record keeps the position, 1 to 10, and what was already stored (1 to 9) becomes the position of the same number:
  the old SNR 5 (47%) becomes 45%, and v193's VOICE 4 (floor 40) stays at 40.
- In the owner's photo the noise read AUDIO 73, above their voice (64): in VOICE, what keeps the noise out is the minimum
  SNR and the tone, not AUDIO.

**The SIGNAL INFO S.** The screen used the IARU scale (S9 = −93 dBm, 6 dB per S), and this RSSI reads the noise at −115
to −100 dBm: in the photo, −101 dBm gave S7. The main screen ([section 27](#27-the-equalizer-and-the-s-meter-v108-to-v110))
and THRESHOLD count from the band's first stock step (the `0x01E5EB8C` table, by the band in `b[0x15E42]`), which sits
in the noise. SIGNAL INFO now does the same sum (`sobre_s1`: the average `0x67` minus that step, in 0.5 dB): S n from
12 × (n − 1) on, S9 from 96, and above S9, S9+dB. The dBm does not change.

**SET SQL** (the `#` key, `sql_pela_tela` in `medidores.c`):
- It stores THRESHOLD, SNR LEVEL and VOICE LEVEL one step below what the screen shows: the S 6 dB below, and the SNR and
  AUDIO 5 below, at the list number just below (AUDIO 51 gives 45). The screen shows the 250 ms average, and the squelch
  reads each moment: the step is the margin.
- With HOLD, the frozen values count. The screen draws a copy of the readings (`vista`), which only takes the new ones
  without HOLD, and `#` reads from it.
- THRESHOLD goes to the settings RAM (`b[0x14BCE]`, `0xD0` + S − 1), which the menu saves on closing, like its set
  (`limiar_grava`). SNR LEVEL and VOICE LEVEL go in a single write of the `XTR1` record (`sql_niveis`).
- For 2 s the top bar shows what it stored, in green (`SQL S7 65% 70 DB`). MODE does not change.

**The screen:** AUDIO gets `DB`, and the footer gets `# SET SQL`.

**The UV-17L** gets the same. On its 148 px footer, the gap between keys went from 4 to 2 px.

**CHIRP and Tempra Link** show the new lists, in both drivers and both menus (the BJ's generated from the driver, the
UV's from the firmware). The stored bytes are the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `887e045883b3936a122f6b20ebd5a8511ed8158cf597a5be21f612107192790e`. Tested on the PC: the build (with the
stock stack), the screen's disassembly (the 23 B copy, `0x14BCE`, the band table and the notice's 2 s), the firmware,
Tempra Link and both CHIRP driver tests, the screen preview and, on the UV, the thresholds at the ends (SNR 25% opens at
61 and 70% at 127; VOICE at 25 and at 70). Nothing on the radio.

## 60. QUICK ACCESS, SSTV in TOOLS and the folder icons (v198)

The owner asked (Dec 3) for SSTV inside TOOLS, without a folder of its own, and for a quick access: up to 5 chosen menus,
opened by a side key or by holding 0, instead of the voltage. They approved the preview of the screens and, on seeing
it, asked for an icon on each folder.

**SSTV** is the `SSTV` item of TOOLS, with the usual `sstv_grava` set. The SSTV folder goes, and the 19 folders are the
UV-17L's, with the same numbers.

**The icons** (`fonte/fonte_b.txt`): 19 icons of 7 rows, one per folder, in menu order, and the QUICK ACCESS bolt.
- The folder title (`pasta_cena`) and the open item's header show the folder's (`icone_grupo`).
- The FM/AM/SSB radio menu keeps the usual folder.
- `fonte.py` wraps the tables in `FONTE_B_SO_ICONES`, so the UV-17L overlay uses only the codes.

**The list and the slots** (`rapido.c`, drawn by `tela_rapido` in `telas.c`):
- The screen is a loop of its own, like SIGNAL INFO: the speaker follows the squelch, and on the way out the radio tunes
  again.
- The list shows the slots in use, numbered, with the folder icon. The number, or the arrows and OK, open one, and EXIT
  leaves. Empty, it shows a help, and OK goes to the slots.
- In the slots, the number, or the arrows and OK, pick a slot. The choice shows NONE, the 19 folders and the 4 TOOLS
  screens. What another slot already has shows that slot's number, and picking it swaps the two: that is how the order
  changes.
- The 5 slots live in the `XTR1` record (`0xDC000`), bytes 18 to 22 (`rapido[5]`, taken from the 12 reserved ones): 0 is
  empty, 1 to 19 a folder and 20 to 23 a screen. The record is only written when they change, and the dirty sector is
  erased since v191 ([section 55](#55-the-dirty-settings-sector-the-recalibrated-squelch-and-track-by-snr-v191)).
- The KEYS > QUICK ACCESS item is a number with its own display (the ZONE template): the `L` shows the slots in use,
  while they fit (`rapido_exibe`).

**Holding 0** (action 33 of the keys, `0x01E4CE96..0x01E4CF2C`) showed the voltage for 1 s and redrew the screen.
- The `r9 = 1` at `0x01E4CE9E`, after `LIMPA(5)` and `r0 = 1`, becomes `desvio_rapido_zero`. It opens the list
  (`b_rapido_zero`) and always goes on to the whole-screen redraw (`0x01E4CF28`, which calls `0x01E3C290`, which sets
  its own `r0`).
- The voltage box hook (`0x01E4CF1C`, v52) is gone. The voltage stays in the top bar.

**The side keys:**
- The key reader (`0x01E46478..0x01E464E2`, [section 57](#57-tools--spectrum-v194)) turns a value above 7 into a fixed
  event, an `r1 = n` before the `if (r0 > 7)`: 7 for PF2 (`0x01E46480`), 28 for PF2 LONG (`0x01E464D2`) and 10 for PF3
  (`0x01E464B4`). All three become `r1 = 33` (`49 21`, the encoding at `0x01E2EE98`), so a PF at 8 sends the event of
  holding 0. Power-up only zeroes these bytes from 9 up.
- The stock get reads only the low 3 bits (`0x01E3CD34`), and the three items get our own get and set. On PF2 the stock
  list has PTTB (7), and QUICK ACCESS comes after it, at 8. On PF2 LONG and PF3, without PTTB, QUICK ACCESS is the 8th
  option and the value 8.
- PF3 LONG (ours, v152) gets a 3rd option, the value 1: `lanterna_tecla` queues event 33 (`0x01E43E84`), as SPECTRUM
  does.

**What the list picks opens through the menu,** where the TOOLS screens already run:
- From the main screen, by OK presses injected into the key reading (`rapido_injeta`, in `mensagem.c`), like the
  MESSAGES screen's way back. OK opens the menu; on the groups, the cursor goes to the target folder and OK opens it; in
  TOOLS, the cursor goes to the screen and OK opens it.
- The injection ends with the folder open, or after pressing the screen's OK and before releasing it: the screen's set
  runs in the interface when OK is released, and SPECTRUM starts its own injection in the same `INJETA`. A key, PTT or 7
  cycles give up.
- The state lives in the last byte of the RAM copy of the settings (`0xD4BF`, what was left of `ram_extra`): the target
  (bits 4:0), the screen's OK already pressed (5), the injection running (6) and the folder that came from the list
  (7). `zera_envio` zeroes it at power-up and on settings from the cable, and so does entering the menu without an
  injection (`menu_abre`).
- EXIT in a folder that came from the list (`b_menu_sai`) opens the list again (`rapido_volta`). The chosen folder opens
  directly (`menu_rapido_pasta`), a TOOLS screen by the injected OK, and EXIT on the list closes the menu.

**Room and stack:**
- The new code went into TEMPRA (22,982 B), which grew from 5 to 6 sectors. The `.anc` grows 24 KB (6 images × 4 KB),
  within the 53 sectors of [section 51](#51-the-tempra-file-the-logo-over-the-cable-and-system--memory-v187-v46t-in-testing),
  and Tempra Link 1.6 accepts it.
- Screen B has 1,055 B free.
- The interface, signal loop, power-up and menu stacks are still the stock ones: `pilha.py` follows the action 33 detour
  and the EXIT one.

**The UV-17L** gets the same: QUICK ACCESS as the overlay's fourth screen (`overlay/rapido.c`), the slots in `r.op`,
holding 0 (it was SQL's NORMAL LEVEL), option 11 of the side keys and the icons. Its menu `struct item` went from 36 to
28 B, with the three bytes together at the end, which freed 752 B of the main firmware.

**CHIRP and Tempra Link** show the 5 slots and the side key option, in both drivers and both menus.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `5034ae7a484d1399154eeb29414a0222407143f0ccab4ecadd3fd8034ec16774`. Tested on the PC: the build and the checks (the three side keys and the action 33 detour), the
stack, the firmware, Tempra Link and both CHIRP drivers' tests, and the screens' preview. On the radio, nothing.


## 61. The QUICK ACCESS bugs, and RADIO, NOAA and FLASHLIGHT in TOOLS (v199)

The owner tested v198 (Dec 4) and found four bugs; and asked for NOAA, RADIO and FLASHLIGHT in TOOLS, which only the
side keys did.

**Holding an arrow.** The list (`rapido_tela`, `rapido.c`) is a loop of its own, reading raw keys, and only acted on a
new key. A held arrow now repeats as on the MESSAGES screen: from 0.8 s, every 0.15 s, by the ms clock (`u[0x14810]`).

**The black screen with the line.** The stock action 33 (holding `0`, which showed the voltage) calls `LIMPA(5)` at
`0x01E4CE98`, the voltage box, before our detour: that was the black rectangle with the border. The call now goes to an
empty routine (`rapido_sem_limpa`, checked in `4r`), and the list is drawn before waiting for the key that opened it
to be released.

**The cursor.** The chosen destination stays in bits 4:0 of the state (`0xD4BF`) after the injection (`rapido_fim` and
`rapido_volta`), and the list opens with the cursor on it.

**The backlight.** The tick counts the light's time down (`h[0x14F80]`, reloaded from `b[0x14B6F]` by `0x01E3951C`),
but the start of the signal loop turns it off (`0x01E4655A`: with ABR on, outside mode 4 and the time at 0, it calls
`0x01E394D6(0)`, which is our `gancho_luz`). With the list open the signal loop stands still: the light never went
off, and the first cycle after EXIT turned it off. The list now makes the same test on every turn and calls
`gancho_luz(0)`; and, like the stock reader, a key with the light off (`b[0x15386]` at 0) only turns it on, and every
key calls `0x01E3951C`. **v200 removed this** ([section 62](#62-every-function-on-every-side-key-pttb-and-pttc-and-quick-access-on-the-menu-time-v200)): the time was at `h[0x15380]`, not `h[0x14F80]`, and the list now closes at MENU EXIT TIME, as the menus do.

**RADIO, NOAA and FLASHLIGHT.** They follow the SPECTRUM path ([section 57](#57-tools--spectrum-v194)): the set waits for
OK to be released and asks, and the key reading injects EXIT until the menu closes. On the main screen:
- RADIO and NOAA queue their side-key event, 7 and 12 (the table at `0x01E5FDC5`). In the side-key reader
  (`0x01E464E4..0x01E4651E`), a code below 16 always goes to the queue through `0x01E43E84`, with no other condition;
- FLASHLIGHT lights the PF3 LONG flashlight (v152). Bits 3:0 of its byte (`b[0x14BDA]`) keep, while lit, what PF3 LONG
  does (0, 1 or 8), and `lanterna_tecla` puts them back when it goes off: it lights with PF3 LONG in any option.

What to do comes from the item: the set puts in the QUICK ACCESS state (`0xD4BF`) the destination of the TOOLS item
(`FERR_*`, in `rapido.h`, which `montar.py` checks against the folder's order), and the request is still bit 5 of
`0x9046`. Bit 6, which the first version used, is free again.

**Why the flashlight lights only with the menu closed.** Its state lives in settings bytes: bit 7 and the former
brightness in `b[0x14BDA]`, and BRIGHTNESS (`b[0x14BE5]`) at 0. The item's OK writes the settings right after the set
(`salva_menu`, v101), and closing the menu writes them again (`0x01E3C29C`). Lit in the set, it would be stored: turned
off like that, the radio would come back with PF3 LONG on MONITOR (boot zeroes the byte from 9 up) and the brightness
at maximum.

**What reading the code found, not tested on the radio:**
- **SPECTRUM's EXIT through QUICK ACCESS.** A folder opened by the list sets bit 7 of the state, and the EXIT injected
  by the request went through `b_menu_sai`, which opened the list again instead of going on to the groups and closing
  the menu. The request now replaces the whole state with the item's destination, without the mark.
- **BEEP PROMPT stored as 0.** The request mutes the key beep (`b[0x14B72]`) during the injection, and closing the menu
  wrote the settings with it at 0; RAM came back right at the end, and the chip kept 0 until the next write. Now, at the
  groups (`u[0x14BF4]` at the start of the table), the beep comes back before the EXIT that closes the menu. That EXIT
  beeps, like a hand-pressed one.

**The QUICK ACCESS options** become 27 (none, 19 folders and 7 TOOLS items, in alphabetical order). v198 slots holding a
TOOLS screen change meaning and must be picked again; folder slots stay.

**The UV-17L** already acted on the side keys with the light and keys of the main loop, and its list already repeated
the arrow: of the four bugs, only the cursor applies there (`rapido_ultimo`, which `ui_rapido_segue` stores). Its TOOLS
gets FLASHLIGHT (the LED flashlight, like a side-key press, with the text `OK TO TURN OFF` while lit) and FM RADIO; it
has no NOAA.

**Space and stack:** TEMPRA holds 23,338 B, in the same 6 sectors. The interface, signal loop, boot and menu stacks
are still the stock ones.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `9504a21db43da50daf38bd110161739a001ed160058a402f64bf71b098ceec75`. Tested on the PC: the build and the checks
(`4r` for the clearing, the three side keys, the new `rapido.h` check, which flags the folder's order and number
swapped), the stack, the firmware, Tempra Link and both CHIRP driver tests, and the preview. On the radio, nothing.


## 62. Every function on every side key, PTTB and PTTC, and QUICK ACCESS on the menu time (v200)

The owner tested v199 (Dec 4) and asked for: every function on every side key, with PTTB only on PF2 LONG and PTTC
only on PF3 LONG, transmitting on watches B and C while the key is held; QUICK ACCESS closing on the menu time; TOOLS
without the steps in between; and entering the menu without the black screen with the line.

**The stock key machine** (the signal loop, every 10 ms):
- Before reading (`0x01E46270`), the history moves: `b[0x146F2]` ← `b[0x146F1]` ← `b[0x146F0]`. The reading
  (`0x01E46280`, our `gancho_teclas`) goes to `b[0x146F0]`, and only counts with all three equal.
- Once accepted, a new key goes to the previous one (`b[0x7030]`) with the count (`b[0x14680]`) at 1. The same key
  raises the count, and at the 100th it sends the long code (`0x01E6037B` + raw code) and marks `b[0x146F4]`. Release
  sends the short one (`0x01E60369` + raw), except after the long.
- PF2 is raw 0 (pin `PORTA(21)` bit 5, read before the matrix, `0x01E43D52`): short is code 80 and long 81. PF3 is raw 1,
  in the matrix: short is 82 and long is 5, the MO action (`0x01E4C336` → `0x01E4532C`).
- The side-key reader (`0x01E46462..0x01E4651E`) turns 80, 81 and 82 into the PF byte and the table at `0x01E5FDC5`
  (RADIO 7, TX POWER 10, SCAN 28, SEARCH 29, NOAA 12, SOS 3, SPECTRUM 36). A code below 16 always goes to the queue. A
  code of 16 or more only goes with the light on (`b[0x15386]`) and no lock (`b[0x14B87]`); otherwise,
  `0x01E38B4C(0)`. The event's first byte is 0 (the table at `0x01E60357` for raw 0 and 1).

**Our side keys (`laterais_tecla`, `rapido.c`):**
- The long press is taken at the 98th turn, before the stock one.
- The short press is taken when the stock machine would accept the change: the new reading equal to both in the
  history and different from the previous key.
- In both cases the previous key goes to 255, and the stock machine sees neither release nor long press.
- What acts:
  - the function's event, under the same conditions as the reader;
  - FLASHLIGHT (the PF3 LONG flashlight, `lanterna_acende`), only on the main screen, and now PF2 turns it off too;
  - QUICK ACCESS (event 33), also only on the main screen;
  - MONITOR, which is event 5, the same as the stock PF3 hold. Held, it closes on release since v211
    ([section 73](#73-the-release-the-stock-firmware-has-to-see-the-tone-in-tx-and-monitor-v211)).
- In the menu and in the alarm, the stock machine keeps the key, except PTT. The alarm stops with any key.
- While transmitting, the other functions do not act. Since v211, PF3 belongs to the stock firmware in TX: it is the call tone
  ([section 73](#73-the-release-the-stock-firmware-has-to-see-the-tone-in-tx-and-monitor-v211)).

**The bytes.** The four PF bytes are `b[0x14BD7..0x14BDA]`. Boot zeroed all four from 9 up (`0x01E55D18`); the patch
`35e90900` → `35e91000` keeps them up to 15 (disassembled: `if (r5 >= 16)`).
- On PF2, PF2 LONG and PF3, the value is the function:
  - 0 to 6, the stock ones;
  - 8, QUICK ACCESS;
  - 9, MONITOR;
  - 10, FLASHLIGHT;
  - 11, PTTB (PF2 LONG only).
- PF3 LONG keeps its former values:
  - 0, MONITOR;
  - 1, QUICK ACCESS;
  - 8, FLASHLIGHT;
  - 9 to 15, the stock ones;
  - 2, PTTC.
- Bits 7:4 of PF3 LONG still belong to the lit flashlight.
- `laterais_migra` (`bancos.c`, at boot and on settings by cable) moves the stock PTTB to the long press: 7 on PF2
  becomes 11 on PF2 LONG, and PF2 goes to RADIO. It does the same with the short PTT of a preview of this version.
  This way, the five stock TX spots that test PF2 for 7 (`0x01E40DF6`, `0x01E43ECA`/`0x01E43EE8`, `0x01E46DCE` and
  `0x01E4795E`) no longer act.

**PTTB and PTTC.** The stock PTT reads pin PA12 at five spots, which already go through `ptt_c` (v156, the remote
control's PTT).
- At the long-press time, `laterais_tecla` sets bit 6 of `0x9046` (`b[0x14BF2]`, free since v199).
- `ptt_c` returns the fake pressed port while bit 6 is set.
- `lateral_ptt` holds the key in `TECLA_PRESA` while it stays pressed, and clears the bit 5 readings after release.
  TX stops, and the stock machine never sees the key.
- The PTT start goes through the radio PTT's path, with the side in focus in `b[0x15383]` and without the stock PTTB
  swap. So:
  - `gancho_tx_abc` picks the letter: PTTB is B and PTTC is C;
  - without C (in DUAL), PTTC goes to A;
  - with either one set, the radio's PTT goes to A;
  - with both set, the PF2 pin tells which key is held;
  - in SINGLE dual watch is off and the hook does not run: everything transmits on the side on screen.
- v201 changed the third and fifth items ([section 63](#63-the-radios-ptt-on-tx-side-v201)).

**QUICK ACCESS on the menu time.** The list is a loop inside the interface, and the signal loop (which turns the light
off and closes the menu, `0x01E46B14`) stands still.
- The tick (`0x01E41954`) keeps counting the menu time down (`h[0x14C0A]`). `TEMPO_MENU` (`0x01E484F8`) reloads it with
  MENU EXIT TIME (`b[0x14BCD]` × 50 + 50, in 0.1 s).
- The list reloads the time on every key and leaves when it reaches 0, like EXIT.
- On the way out, `0x01E3951C` reloads the light, which turns off BACKLIGHT TIME later.
- In the slots (KEYS), the engine closes the menu right after, its time being over.
- v199 read the light's time at `h[0x14F80]`, the address section 11 gave; the right one is `h[0x15380]`
  (`0x01E3951C` writes `h[0x14680 + 1664 × 2]`).

**TOOLS without the steps in between.**
- With the TOOLS request set (bit 5 of `0x9046`), the LCD hook (`remoto_envia`) lets nothing through: the menu stands
  still while the injected EXITs close it.
- The action draws its whole screen: NOAA goes to mode 11 at `0x01E4CABC`, and SPECTRUM to 20.
- If the request gives up with the screen frozen, the main screen is redrawn (`0x01E44812`).
- From QUICK ACCESS the request leaves straight from the main screen (`ferr_pede`), without opening the menu.

**Entering the menu without the line.** The action that opens the menu calls `LIMPA(2)` (`0x01E4CBAE`: black from 16
to 128 and the white line at y 55) and only draws the menu after the OK beep. Right before the menu engine,
`0x01E3C7AA` draws the battery, clears below the bar again (`LIMPA(5)`) and redraws the screen (`0x01E3C132(1)`).
`gancho_limpa_volta`, which since v114 skipped the first one only on the way back from MESSAGES, now always skips it. v203
found the line in `LIMPA(5)` too ([section 65](#65-entering-the-menu-without-the-line-straight-to-the-third-and-no-tx-in-view-v203)).

**`pilha.py`.** The disassembly attaches to each routine the data after it (the `.rodata` strings, with no symbol). One
of those bytes read as a branch to the start of `laterais_tecla` became a call: `rapido_exibe` showed 784 B, over 740.
Each routine now goes only up to its size in `.symtab` (STT_FUNC), and the menu's worst case is back to 728 B.

**The UV-17L.** Its side keys already had every function on every key.
- PTTB and PTTC are option 12 of the long presses. On `EV_LONGO`, `radio_ptt_lateral` keeps the key, and `radio_ptt`
  transmits until the held key (`teclas_firme`) changes.
- `lado_tx` picks the letter with the same rules.
- QUICK ACCESS (the overlay screen) closes at MENU EXIT TIME, like the menu.

**The tests.** `tests/teste_laterais.py` runs the routines from `rapido.c`, `remoto.c` and `bancos.c` over an imitation
of the key machine. There are 35 cases: the short and long press of every function, the bounce, the direct key
change, the menu, the alarm, TX, the lock, the light, PTTB and PTTC (the quick press doing the short function,
nothing before the long press, until release, also in the menu), the letter in DUAL and TRIPLE, and moving the old
PTT.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `c54238c11bbc95c787afc29c095ba03fdd4ed6d19b04611daf6dd88ec867a3ea`. Tested on the PC: the build and the checks
(the boot patch, `4u`), the stack, the firmware, Tempra Link and both CHIRP driver tests. On the radio, nothing.

## 63. The radio's PTT on TX SIDE (v201)

The owner tested v200 (Dec 4): with PTTB or PTTC on a side key, the radio's PTT always transmitted on A. The rule they
asked for is TX SIDE's for the radio's PTT, with A in place of every watch that does not exist:

| | SINGLE | DUAL | TRIPLE |
|---|---|---|---|
| TX SIDE on OFF | the watch in focus | the watch in focus | the watch in focus |
| TX SIDE on A | A | A | A |
| TX SIDE on B | A | B | B |
| TX SIDE on C | A | A | C (the third with no channel: A) |
| PTTB held | A | B | B |
| PTTC held | A | A | C (the third with no channel: A) |

v202 replaced A with the radio's PTT for a watch that does not exist ([section 64](#64-the-fallback-to-the-radios-ptt-and-multi-watch-v202)).

**The cause.** Without the key held, `ptt_lateral` (`remoto.c`) returned 1 with either one on the side keys, and
`gancho_tx_abc` took the 1 over TX SIDE: it copied the stock PTTB, which sends the radio's PTT to A (`0x01E43ECA`: with
PF2 on 7, `b[0x15383]` = the PF2 pin). It now returns 0 without the key, and the hook reads TX SIDE.

**The hook.** `gancho_tx_abc` (`bancos.c`) takes the letter of a held PTTB or PTTC, else TX SIDE's; on 0 (or above 3) it
returns 0, and the PTT start stays on the side in focus. Outside TRIPLE it returns 2 only for B in DUAL, and 1 (A) for
the rest. In TRIPLE, the third with no channel (`terceira_de` = `0xFFFF`) returns 1, no longer 0.

**TRIPLE WATCH off.** The PTT start (`0x01E43E8A`) only reads TX SIDE with TDR at 1:

```
0x01E43F86  r0 = 1264              ; b[0x14B70], TDR
0x01E43F8A  r0 = b[r4+r0] (u)
0x01E43F8E  if (r0 != 1) goto 46   ; to 0x01E43FC0, past the TX SIDE block
0x01E43F92  call gancho_tx_abc     ; v50: the TX SIDE read
```

With TRIPLE WATCH (TDR's item) off in DUAL or TRIPLE, neither TX SIDE nor PTTB and PTTC went to the right watch. The
`if` becomes nop (`80f81702` → `00000000`, in `montar.py`'s `AJUSTES_REMENDOS`; `conferir.py` checks it at `4u`). The
hook writes the r0 the `if` tested. The side swap and the third do not depend on dual watch:
- the stock PTTB already swaps the sides with it off: the code at `0x01E43EE8..0x01E43F82` does not read TDR;
- `0x01E3FDE4` (which TX start always calls) only restores the shadow if the watch was on the other side
  (`b[0x15378]` = 1);
- the way back from the third (`gancho_tx_volta`) reads, through `0x01E3FD9E`, the shadow of the side in focus
  (`0x15E58` for the channel and `0x15EA4` for the VFO), which the stock code writes along with the current one
  without reading TDR: the channel loader (`0x01E3A650`) and VFO entry (`0x01E39FB6`, the 36 B from `0x15E80` to
  `0x15EA4`).

In SINGLE TDR stays at 0, and the hook now runs: A is always in focus (v78), and only a radio that boots in SINGLE with
B in focus swaps to A during TX.

**The UV-17L.** `lado_tx` (`radio.c`) follows the same table: a held PTTB or PTTC, else TX-A/B/C, and the side in focus
on OFF. In SINGLE only A counts, and DUAL has no C. Its TX SIDE already did not depend on TDR. In the UV's SINGLE, the
EXIT key still switches the side in focus (on the BJ, not since v78), and with TX SIDE off it transmits on the side
shown.

**The tests.** `tests/teste_laterais.py` has 38 cases. The three new ones are TX SIDE with PTTB and PTTC on the side
keys in DUAL, in SINGLE and in TRIPLE, with the third having no channel. Run against v200's `bancos.c` and `remoto.c`,
8 fail.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `e132f9030c8ff71ef02fe7ccb670ecafe7023c53daac2bbc2a06cdcdaee3425f`. Tested on the PC: the build and the checks
(the new patch, `4u`), the stack and the firmware tests. On the radio, nothing.

## 64. The fallback to the radio's PTT and MULTI WATCH (v202)

The owner tested v201 (Dec 4) and asked for two changes: a watch that does not exist falls back to the radio's PTT, no
longer to A; and TRIPLE WATCH becomes MULTI WATCH, because the item turns the watch on in DUAL and in TRIPLE.

| | SINGLE | DUAL | TRIPLE |
|---|---|---|---|
| TX SIDE on OFF | the watch in focus | the watch in focus | the watch in focus |
| TX SIDE on A | A | A | A |
| TX SIDE on B | the watch in focus | B | B (the third with no channel: the watch in focus) |
| TX SIDE on C | the watch in focus | the watch in focus | C (the third with no channel: the watch in focus) |
| PTTB held | the radio's PTT | B | B (the third with no channel: the radio's PTT) |
| PTTC held | the radio's PTT | the radio's PTT | C (the third with no channel: the radio's PTT) |

"The radio's PTT" is the TX SIDE row in the same column. In the BJ's SINGLE the watch in focus is always A (v78).

**The hook.** `gancho_tx_abc` goes through a helper, `tx_lado(t, v)`, which returns the side of letter t (1 A, 2 B, 3
the third) or 0 if the screen does not have that watch: SINGLE has only A, DUAL has no C, and the third with no channel
(`terceira_de` = `0xFFFF`) does not count. The hook tries the letter of a held PTTB or PTTC, then TX SIDE's, and with 0
on both it returns 0, the side in focus. The WATCH record (14 B of the data chip) is read on every PTT start, as in v50.

**The name.** `nome_multi_watch` (`bancos.c`, in `montar.py`'s `RENOMES` and `RAPIDA_NOMES`) and the folder order
(`GRUPOS`): MULTI WATCH, TX SIDE and WATCH, the same as before. In the large type of the open item's title, MULTI WATCH
fits (checked on the preview's long-title scene). Of the preview scenes, only `42-menu-grupos-watch` shows the name, and
no picture in `docs/imagens` comes from it. Along with it change the CHIRP driver (the label and the help texts), Tempra
Link (`gera_menu.py`, `menu-bj8300.txt` and the remote control screen in `tempralink/tela`, which draws `GRUPOS`' names)
and the wiki.

**The UV-17L.** `lado_tx` (`radio.c`) follows the same table: the PTTB or PTTC letter if the screen has it, else the
TX-A/B/C one if the screen has it, else the side in focus. The item becomes MULTI WATCH (`ui_tela.c`), and the Tempra
Link menu, the CHIRP driver, the READMEs and preview screen 46 change.

**The tests.** `tests/teste_laterais.py` still has 38 cases, now with a watch that does not exist falling back to the
radio's PTT in DUAL, SINGLE and TRIPLE (the third with no channel).

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `c8e65caf8233194d9298958c90dceafdebe76ef9576206c305612e2bed4f44f9`. Tested on the PC: the build and the
checks, the stack, and the firmware, Tempra Link (with the layout) and CHIRP driver tests. On the radio, nothing.

## 65. Entering the menu without the line, straight to the third, and NO TX in view (v203)

The owner tested v202 (Dec 4) and found three things.

**Entering the menu.** From OK, on the watch screen, the black screen with the line still showed before the menu. v200
removed the `LIMPA(2)` at `0x01E4CBAE`, but section 62 misread the `LIMPA(5)` in `0x01E3C7AA`, which the entry calls
right before the menu engine: case 5 of the `tbb` at `0x01E3ACBA` (`0x01E3ACFC`) paints black from 16 to 55 and from 56
to 128, and the white line at y 55, as case 2 does. In menu mode, the redraw that comes after (`0x01E3C132(1)`,
`b_tela`) draws nothing, and the line stayed until the menu engine drew.
- The callers of `0x01E3C7AA` are the four menu entries: `0x01E4CC04` (the OK one), `0x01E49070`, `0x01E4B408` (the
  quick menus) and `0x01E4C3D4`. All of them set the screen mode to 1 and go on to the menu engine, and each starts
  with a `LIMPA(2)` (`0x01E4CBAE`, `0x01E49004`, `0x01E4B3BE` and `0x01E4C392`).
- The `LIMPA(5)` (`0x01E3C7B4`) and the three remaining `LIMPA(2)` go through `gancho_limpa_volta`, which does nothing.
- The menu is drawn whole by screen B (`telas_modo` only looks at the mode): in the folder window, the title paints
  from below the bar to the end; in the open item, the summary, the title and the three lines cover 16 to 128.
- QUICK ACCESS did not flash because it does not go through `0x01E3C7AA`.

**Going to the third.** With A in focus and TX on C (TX SIDE on C or PTTC), `gancho_tx_abc` brings side B into focus
with the stock swap (`0x01E40E52`, which redraws at the end through `0x01E3C290`), and `gancho_tx_desarma` draws C
after: the screen went from A to B and from B to C. The swap now runs with bit 4 of the flag (`TX_CALA` in
`b[0x15384]`; the stock swap neither reads nor writes that byte), and `b_tela` does not draw with it. The screen goes
from A straight to C. The way back was already a single step: C leaves side B with no redraw, and the swap to A
redraws.

**NO TX in view.** On a refused TX (a channel with no TX, such as an airband one), TX start (`0x01E4118C..0x01E411CC`)
turns the warning on (`0x01E40DC0(1)`), undid the swap at once (`0x01E411AE`), cleared the flag (`0x01E411B2`) and sets
the TX state (`b[0x1533C]`) to 2.
- With 2, the signal loop only calls the warning with 0 (`0x01E4676E`), which silences it and clears the state when PTT
  is released (`0x01E40E2A`; PTT read through `ptt_c` at `0x01E40DEA`: the radio's, the remote's and the side keys').
- The PTT start does not run with 2 (`0x01E43EB8`), and the interface ignores keys (`0x01E4B8DC`).
- The swap back and the clearing now become nops (8 B, in `AJUSTES_REMENDOS`), and the call at `0x01E4676E` goes
  through `gancho_tx_recusada`: after the warning, with the state at 0 and the flag set, it undoes the swap through
  `gancho_tx_volta`, as at the end of TX, and clears the flag.
- The TX side (and the third's label, which reads the flag) stays in view with the warning until PTT is released.
- The loop's other exit on a released PTT (`0x01E46E76`) is the one for a cut-off TX, which already went through the
  end of TX.

**The UV-17L.** The UV does not switch the side in focus to transmit: the TX side's meter turns red, and a refusal
shows NO TX on the bar until PTT is released. Its menu entry is our own drawing, with no stock clear. None of the three
items applies there.

**The tests.** `tests/teste_laterais.py` has 40 cases. The two new ones check `TX_CALA` during the swap and
`gancho_tx_recusada`: the side stays while PTT is held and goes back once when it is released.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `25dc8ec1b303d037fcde815845f1a4a79111bdc2a520111e1d47a96eca6192a2`. Tested on the PC: the build and the
checks (the five new sites at `4r` and the patch at `4u`), the stack (the signal loop stays at 620 B), and the
firmware, Tempra Link (rebuilt, because `tela.c` changed) and CHIRP driver tests. On the radio, nothing.

## 66. RX WAKE (v204)

The owner asked for an item in the WATCH folder: on ON, a screen that is off turns on with RX, as stock; on OFF, it
stays off (the green LED shows the RX) until a key, PTT included, turns it on. With the screen on, it stays on during RX
and then goes off after BACKLIGHT TIME, in both cases. The light's time does not change.

**Where RX turns the light on.** The light by ABR (`0x01E3951C`) reloads `h[0x15380]` and calls `0x01E394D6(1)`.
- Of its callers, the only RX one is the RX opening in the signal loop, `0x01E47E02`, right before the reception state
  (`b[0x15367]`) goes to 4.
- The others are the key (`0x01E46538`), the PTT start (`0x01E43FC0`), boot, the ABR set, two warning boxes
  (`0x01E41654`, `0x01E4334E`) and the spectrum (`0x01E4A7FE`, `0x01E4AF9E`).
- The end of RX does not turn it on. The loop only turns the light off outside state 4 (`0x01E4655A`), and that is what
  keeps it on during RX.
- In our code, only SCAN LAMP (`busca_parou`) turns the screen on because of a signal. It is a setting of its own and
  stays as it is.

**The hook.** The call at `0x01E47E02` goes through `gancho_rx_luz` (`ajustes.c`), which turns the light on by ABR as
before, unless RX WAKE is OFF and the light is off (`b[0x15386]` at 0). With the screen on, the time reloads as before.

**The setting.** Bit 3 of byte 9 of the new-settings record (`0xDC000`, the scan flags: bit 1 is SCAN LAMP and 2 STOP
BEEP) holds the OFF, and a zeroed record, or one with no magic, reads ON, as stock. The item goes in the WATCH folder
(`GRUPOS`: MULTI WATCH, RX WAKE, TX SIDE and WATCH), with the TDR template, the OFF/ON list and the get and set in
`ajustes.c` (`rx_luz_le`, `rx_luz_grava`). TX SIDE becomes the folder's item 3, and the picture `tela-menu-txabc.png`
was redone.

**CHIRP and Tempra Link.** The driver shows RX WAKE under VFO A/B/C Channel, right after MULTI WATCH (`_flag_setting`
got the bit that means OFF), and `menu-bj8300.txt` carries it (`DC009/08`: 08 OFF, 00 ON).

**The UV-17L.**
- The `RX_LUZ` option goes at the end of the list, with ON as stock: the settings saved before it have 0xFF there and
  fall back to the default. The item goes in the WATCH folder.
- The main loop turned the light on at every radio change with the squelch open. It now does so only with RX WAKE on
  ON or the light already on.
- A refused PTT now turns the screen on, as on the BJ: before, only one that transmitted did.
- The Tempra Link menu, the CHIRP table (byte 56 of the settings) and preview screen 46 were redone.

**The tests.** `teste_clonagem.py` checks the bit over the cable: ON with the earlier record, and OFF writes bit 3
without touching SCAN LAMP and reads back. `teste_chirp_real.py` checks the order in the folder, and both Tempra Links'
tests the item and the count.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`. Tested on the PC: the build and the
checks (the new site at `4r`), the stack, and the firmware, both Tempra Links' and both drivers' tests. On the radio,
nothing.

## 67. The side keys with the screen off, and the QUICK ACCESS beep (v205)

The owner asked for two things: with the screen off, the first press of a side key only turns it on, like the front keys,
and the second one acts; and QUICK ACCESS beeps with KEY BEEP on, in the list and in the slots.

**The screen off.** The stock reader (`0x01E464E4`) drops, with beep 0, any event from 16 up that arrives with the light
(`b[0x15386]`) off, and ends every key event with the ABR light (`0x01E3951C`, at `0x01E46538`) and the exit from battery
save (`0x01E39EE4`, at `0x01E4653C`). Since v200 `laterais_tecla` takes the side keys before it and queued the event
directly, with neither. Now it does the same: with the light off, it turns it on, beeps and stops there, for every
function, short and long; with the light on, it acts and reloads the time. PTTB and PTTC transmit at once, like PTT.

**The stock beep.**
- `0x01E38B4C` only queues the sound: `b[0x14924]` active, `[+1]` playing, `[+2]` how many, `[+3]` the sound (134 + n). It
  honours KEY BEEP (`b[0x14B72]`), TX and the alarm.
- `0x01E405E2`, called by the interface, serves the queue. To start, it turns the receiver off (reg `0x30` to 0) and calls
  `tone_play` (`0x01E405AE`). With the queue empty, it closes: receiver back on, and 8 in `b[0x1534F]`, the squelch wait.
- The end of the sound arrives as messages to the task that started it: one from the decoder (the handler `0x01E2F256`
  registers, called only at `0x01E306B0`) and one from the player's list item (its `[28]`).
- The player is `[0x14098]`: `[+8]` the file, which starts with the decoder, and `[+16]` the item. The decoder's `b[94]` is
  its state (the five values are below). `0x01E402AC` stops the sound and gives everything back; it is what `tone_play` calls
  when one key cuts another's beep.

**Why the screen was silent.** QUICK ACCESS runs inside the interface and holds it until it leaves. A beep would stay in
the queue; and, if only the queue were served, the end message would go unread and the receiver would stay off until the
screen closed.

**The fix** (`rapido.c`). On every pass of the screen, `som_passo` serves the queue and, when the decoder finishes, closes
the sound with the stock stop. Neither message goes out, so the task's queue does not fill: the call at `0x01E306B0` goes
through `gancho_som_fim`, which registers no handler while the screen is open (`INJETA` at 127), and the item loses its
end routine. After each sound the speaker follows the squelch again, and a sound that has not ended in 0.5 s is closed by
force. The screen only returns with the sound closed.

**The hissing beep (v209).** Up to v208 the owner heard a blown-out hiss there, not the menu's beep. `som_passo` closed the
sound when `b[94]` stopped being 1, and 1 does not mean "playing". The decoder task's loop (`0x51A6`, in RAM) shows the cycle:

| `b[94]` | What it is | Who sets it |
|---|---|---|
| 1 | generating samples | the start (`0x01E2F26C`) and the loop, on resuming (`0x5324`) |
| 3 | the output is full: waiting for it to drain, which is most of the sound | the write to the output (`0x5394`) |
| 4 | the output drained | `0x516E`; the loop sets it to 1 |
| 5 | stopped by another sound | `0x01E2F3A8` |
| 2 | finished: the end message goes out | the loop (`0x534A`), or the file read (`0x01E2F3BA`) |

So the screen cut the sound on the first pass that found the output full, in the middle of the wave, instead of playing the
beep's 38 to 106 ms. Now it closes only at 2, the same moment as the stock message, and in the same order: the sound stops,
then the amplifier is released. `teste_rapido.py` imitated a decoder that stayed at 1 until the end, which is why it missed
this; it now runs the cycle, with the length of each `.sin`, and fails a sound that is cut.

The sounds are the menu's: 6 for OK, the number and opening; 1 and 2 the arrows; 2 the EXIT that goes back and 3 the one
that closes; 0 a key with no function. A held arrow beeps only at the start. Coming back from a folder, the exit beep stays
with the stock code (`0x01E4D59A`). SIGNAL INFO, WATERFALL, MESSAGES and SSTV stay silent: the beep turns off the receiver,
which is what they measure.

**The UV-17L** had both. `lateral` (`main.c`) acted on the first press with the light off, and the beep skipped every
overlay screen; now it skips only the ones that measure.

**The scripts.** `crc16` in `jlfw.py` moves to `binascii.crc_hqx`, the same sum in C, and the cipher keeps the key
sequences. The build drops from 3 min 50 s to about 1 min, with the `.anc` identical byte for byte.

**The tests.** The new `teste_rapido.py` runs the screen over an imitation of the queue and the decoder (20 cases, with the
decoder that never finishes). `teste_laterais.py` gains four cases, with the ten functions short and long. On the UV,
`teste_lateral.c`.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `e5296b32db6164ced686cef993727db49bbbd2dbe81f85f77918e1b974bcc586`. Tested on the PC: the build and its checks (the
new site in `4r`), the stack and the tests. On the radio, nothing.

## 68. The STYLE folder: the colour swapped on the way out (v206)

**In a single place.** Everything the firmware draws goes through the paint window's buffer before reaching the LCD.
`estilo_pinta()` (`tela.c`), called by `remoto_envia()`, swaps the theme's colours there, and no screen has to know about the
style. With everything at the factory values it returns on its first line.

**The colours that change** are the 16 of the green family (`tema_verde`), each replaced by the one in the same place of the
theme's row (`tema_cores`). The highlighted frequency and the S-meter segments use colours of their own, one step away from the
old ones (`COR_FREQ` 0xFFDF instead of 0xFFFF, `COR_MED_*`), so that FREQ COLOR and S-METER find them without touching
everything else that is white, green or red. NIGHT uses no table: the colour's brightness becomes the red.

**The remote control** sends the buffer after the swap, and the screen portrait carries the style byte: Tempra Link draws with
the same code and the same colour.

**Where it is kept:** one byte of the `XTR1` record (0xDC017: bits 2:0 THEME, 4:3 FREQ COLOR, 6:5 S-METER), with a copy at
0xD4AB. A value written by an older version (0xFF) counts as the factory one. When the cable writes the byte, the main screen is
redrawn in full, so it is not left half in each colour.

**The QUICK ACCESS slots** store the number of the destination. STYLE went in the middle of the menu's list, but in the record it
is 27, at the end: the slots written before still point to the same place.

## 69. SYSTEM > KEYPAD: the KSUN HF123D's keypad (v207)

**The radio.** The KSUN HF123D is a BJ-8300 with two more front keys. Its `HF123D_V0.09_260126.anc` opens with the same chip
key, the matrix scan is the same (`0x01E434F0` there, `0x01E43D50` in the BJ's V0.12), with the same pins, and the two keys sit in
positions that the BJ's matrix (`0x01E60DD4`, 5 columns of 16 B) leaves at 0xFF: A/B in column 0, row 0, and VFO/MR in column 1,
row 3 (`0x01E60DF0`).

**The two keys.** `montar.py` gives them the raw codes 18 and 19. The stock tables have 18 entries (0 to 17), one right after
the other, and an 18 would read the next one: so both stop at `laterais_tecla` (`rapido.c`), which treats them as side keys with a
fixed function, and with KEYPAD on BJ-8300 they do nothing. The remote control also takes them from the PC only with KEYPAD on
HF123D.

**The other keys.** The actions of each event are the same in both firmwares; what changes is the event each key queues.
`ksun_evento`, in place of the call at `0x01E4651E`, swaps the event with KEYPAD on HF123D, outside the menu and TX:

| Key | BJ event | Becomes |
|---|---|---|
| OK held | 31, VFO/channel | none |
| EXIT, on the main screen with no digits | 18, changes the watch | 34, the beep only |
| 1 held | 36, the spectrum | 28, scan |
| 0 held | 33, QUICK ACCESS | 7, the FM radio |
| \* held | 28, scan | 34, the beep only |

**Changing the watch** is event 30, which has no action on the BJ: its entry in the jump table (`0x01E4BE62`) now points to the
change that EXIT already made, with SINGLE, DUAL and TRIPLE.

**Where it is kept:** byte 24 of the `XTR1` record (0xDC018: 0 for BJ-8300, 1 for HF123D), with a copy in the top 4 bits of 0xD4A9.
Any other value counts as BJ-8300.

**The question** when changing it uses the QUICK ACCESS window and loop (`RAPIDO_AVISO`), only when the value changes. The choice of
each key's function is in a routine of its own (`tecla_funcao`): inlined, it took the interface stack to 748 B, and the limit is
740.

**In Tempra Link,** the screen portrait already carries 0xD4A9, and `tela_bj_teclado()` (`tela_pc.c`) reads it: that is how the
remote control knows which keypad to show.

## 70. The WATERFALL in pieces (v208)

**The factory clock ticks in twos.** `ESPERA_2MS(n)` (`0x01E36286`) waits for the counter to move by `2n`, and it only changes
every 2 ms: the real wait is between `2n − 2` and `2n`. An `ESPERA_2MS(1)` can return almost at once, and the old
`ESPERA_2MS(3)` gave 4 to 6 ms. v208 uses `(2)`, 2 to 4 ms.

**Chip accesses.** `sintoniza()` makes 5 per point. 0x30 does not change while the screen is open (`MODO_AM`, `0x01E440C4`, only
writes 0x31, 0x42, 0x2A and 0x2B), so one read on entry is enough; and 0x39, the high half of the frequency, only changes when
crossing a multiple of 655.36 kHz. That leaves 4 per point, with the RSSI read.

**The screen has three painters** (`telas.c`): the whole one, on key presses; `tela_cascata_pontos`, a 16 × 20 px window with 8
points of the spectrum; and `tela_cascata_linhas`, the waterfall in two 29-line windows, at the end of the pass. All three use
the same routines, and `tests/teste_cascata.py` checks that the result is identical pixel by pixel.

**A trap:** every `janela_b()` must open with `COR_FUNDO`. With another colour in a single place, it stops being a constant
inside it, and the main screen's stack goes 8 B over the factory limit (748 of 740). `scripts/pilha.py` catches it.

## 71. The KSUN HF123D's factory firmware (V0.09)

`firmware/original/HF123D_V0.09_260126.anc` (4,088,384 B, sha256 `b3f9c925…`) compared with `BJ8300_V0.12.anc`, so that Tempra
Link recognises it and flashes it:

| | BJ-8300 V0.12 | HF123D V0.09 |
|---|---|---|
| Size of the `.anc` | 4,063,840 B | 4,088,384 B |
| Chip and key | AC695X, 0xC70F | the same |
| Images | 6 | 6, all with the right CRCs |
| What comes before the app (the uboot and its configuration) | – | identical, byte by byte |
| The loader (`ota.bin`) | – | identical |
| Hardware tag in `app.bin` | `V01T32` | `V01T32` |
| Version text in `app.bin` | 0x5FC10 | 0x5E012 |
| `SUPPORTED_LIST` in `isd_config.ini` | A, B, D, E, F, G | A, B, D, E |

**Startup is the same,** and so are UPDATE mode and flashing. The cable protocol code is the same, 0x176 bytes further on; it
was not proven whether the HF123D identifies itself over the cable with the same bytes as the BJ-8300. That is why the
documentation says to flash TEMPRA to it with **Download and flash**, which does not depend on the radio identifying itself.

**Each factory firmware is only for its own radio.** V0.09 does not list chip revisions F and G, which V0.12 lists. TEMPRA
starts from V0.12 and has already run on an HF123D.

**In Tempra Link** (`GravadorBJ.pas`, `FABRICAS`), the size says which radio it is: the HF123D's extra 24,544 B are not a multiple
of the 24,576 B step the TEMPRA file grows by, so the two families never get mixed up. With that size, the version has to be
`V0.09`, or the file is refused.

## 72. The Morse keyer, the BJ-7800 and the conversation over Bluetooth (v210)

The keyer and sending a text in Morse over Bluetooth are Hazok652's work (PR 6). v210 fixes what they broke on V4.7T and adds the
BJ-7800, the sent messages in the history and the Morse and APRS conversation in Tempra Link. Everything here was read in the code and
tested on the PC: **nothing has run on a radio yet**.

### The keyer

**The paddles** are the PTT (`PA12`, the dit) and PF2 (the dah), read straight from the ports (`keyer_read_paddles`, `remoto.c`), without
the wait the voice PTT has. They only count on the main screen, with no alarm and with the flashlight off (`keyer_active`,
`mensagem.c`). The iambic state machine is `iambic.h`, in modes A and B, and the loop is `keyer_play`: it looks at the paddles every 2 ms
and only takes a change that repeats in two readings.

- **Practice (TX QSK at OFF):** the chip stays in RX, and the tone takes the path of the local beep: `0x30` without the PA, the microphone
  and the TX DSP, and tone 1 on the audio output. At the end, the six changed registers go back.
- **FM TONE:** the radio transmits through the same path as SEND (the TX armed by `ESTADO_MSG`, and the content in the hook at its end,
  `gancho_fim_tx`). The carrier stays up between elements and drops one dit and 300 ms after the last one.
- **CW:** the carrier switches on and off. The PA bias (`0x01E44526`) goes up and down in 6 steps of 2 ms (`keyer_ramp`), and bit 3 of
  `0x30`, the chip's PA, is only on during the element. The deviation in `0x40` goes to zero, the TX audio is muted (bit 15 of `0x50`), and
  the scrambler and the sub-tone leave. At 48 ms per dit, the limit is 25 WPM. There is no roger and no tail at the end.
- **The time limit** is TX TIMEOUT's, and 60 s with it at OFF.

**Where the settings live.** TX KEYER and TX QSK exist only in RAM (`0xD4BC`): startup, RESET and settings written over the cable switch them
off. TX REVERSE, TX MODE and QSK DELAY live in bytes 26, 27 and 28 of the `XTR1` record (`0xDC01A` to `0xDC01C`), which were zero.

**The CW switch.** `KEYER_COM_CW`, in `iambic.h`, takes CW out of the menu and ignores whatever is stored: it allows a release before the
signal is measured. **What is left to measure**, on a 50 Ω load and with an attenuator: the carrier left between elements, with the
synthesizer on and the PA off; the spread of the rise and fall; the frequency at the start of each element; and power and heat, against FM
at the same power.

### What the PR broke

| What happened with the keyer on | How it is now |
|---|---|
| The PTT pressed in the menu or in SPECTRUM started a short voice TX, roger included, even in practice: `ptt_c` only lied on the main screen | The stock start of TX asks whether the PTT is a paddle (`gancho_ida_abc`, `gancho_ida_voz`): outside the main screen it closes the screen, as before, and the voice does not go on the air. Neither does VOX (`gancho_vox`) |
| PF3 switched QSK on with the screen off or the keypad locked, because the keyer handled it before the side keys' rule | QSK became a side key function (`LAT_QSK`, `rapido.c`): the first press only lights the screen, and the lock leaves only the beep |
| The PTT and PF2 did not stop the alarm, and PF2 did not switch the flashlight off | With either of them on, `keyer_active` gives way to the usual function |
| RESET and settings written over the cable switched only QSK off | They switch both off (`keyer_desliga`) |
| KEYPAD, in `0xD4A9`, lost 3 of its 4 bits, and Tempra Link read an HF123D on a BJ-8300 | The byte belongs to SQL and KEYPAD again; the keyer's bits went to `0xD4BC` |
| The keyer's label pushed the icons over the voltage | It takes the place of VOX, MO and the DTMF note, which do not apply with it (`barra_etiquetas`, `tela.c`) |

**TX SIDE on sending.** Morse SEND and APRS SEND called the start of TX directly, without the watch swap the PTT does (`0x01E43F92` to
`0x01E43FBC`), and always went out on the side in evidence. `tx_side` (`mensagem.c`) does what it does, for the messages and for the keyer:
it closes the menu, asks `gancho_tx_abc` and swaps sides, and the end of TX swaps back. APRS's automatic ack is the exception: it goes out on
the side that received.

### The BJ-7800

`firmware/original/BJ7800_CN_EN_V0.17_20251126.anc` (sha256 `1509800a…`) opens with the same key, with the right CRCs:

| | BJ-8300 V0.12 | HF123D V0.09 | BJ-7800 V0.17 |
|---|---|---|---|
| Size of the `.anc` | 4,063,840 B | 4,088,384 B | 4,014,656 B |
| Chip and key | AC695X, 0xC70F | the same | the same |
| Version text in `app.bin` | 0x5FC10 | 0x5E012 | 0x5E0D4 |

**By the code, the circuit is the same** as the other two: the 34 pins, the keypad scan, the transfer to the screen, the PA and the chip reads
are equal. So is UPDATE mode: the boot reads the same three ports, with the same logic (`0x01E54FB4` on it, `0x01E56BB6` on the BJ-8300).
The keys are the KSUN HF123D's ([section 69](#69-system--keypad-the-ksun-hf123ds-keypad-v207)), with the same events, plus **BAND**, in
column 0, row 1 of the matrix (`0x01E60DD8`, 0xFF on the BJ-8300).

**BAND** queues event 26 on a tap and 12, NOAA, when held. In V0.17 the tap is the routine `0x01E4B064`, which V0.12 does not have: in VFO, it
steps through seven bands and goes back to the last frequency used in each one. `banda.c` does the same with our own code:

- **The bands** end at 32, 108, 136, 200, 300 and 400 MHz, and the first time they open at 27.000, 54.025, 118.050, 144.125, 220.025,
  350.025 and 462.5625 MHz.
- **The memory** is a 678 B record in sector `0xF1000`, free until now: the 32 B of the VFO (frequency, tones, power and step) of each
  band, for A, B and C. The stock one writes on every frequency change; ours, only when the VFO leaves the band, and only with BAND in
  use (the BJ-7800's key, or a side key set to it).
- **Event 26** only beeped on the BJ-8300. Its entry in the main screen's `tbh` (`0x01E4BE5A`) only reaches the stock code, so the detour
  (`tecla_banda`) lives in one of its dead areas.

KEYPAD stores 2 in byte 24 of `XTR1`, and BAND is also a function of the four side keys, on all three radios (value 12, and 3 on PF3
LONG). **In Tempra Link**, the size of the file says which radio a factory firmware is from, as in
[section 71](#71-the-ksun-hf123ds-factory-firmware-v009).

### The sent messages in the history

The history's 128 B record has a byte that said whether the message was for my callsign (amber). A 2 in it is a **sent** one, which the
screen shows in cyan. It is only stored if the whole message went on the air, and after the carrier dropped (`guarda_enviada`). On APRS the
text is `TO ADDRESSEE: text`, with the message number in the ack field, which is what Tempra Link matches the confirmation with.

**The echo.** A digipeater repeats your own message, and it came back as received. `eco` compares the frame with the ones sent in the last
30 s, among the 8 newest records: if it starts with my callsign and ends in the same text, it does not go in. Only a **repeated** frame is
compared (`repetido`): one with a digipeater's bit 7 set in the path, or one an igate resends inside another, with a `}` in front. The same
text heard directly, from another radio with the same callsign, goes in as received.

**Going back to V4.7T,** the history stays valid, with the sent ones in amber, and so do the settings: proven on the PC, with the code of both
versions on the same record. Only what it does not know changes: KEYPAD on BJ-7800 becomes BJ-8300, and a side key on BAND does nothing.

### The conversation over Bluetooth

The history of the MESSAGES screen, read by Tempra Link, and the sending of a text. Over Bluetooth only: transmitting with the cable plugged
in takes the USB down. Each frame has up to 20 bytes and ends with the sum of the ones before it (`morse_ble.c`):

| Frame | Sender | What it is |
|---|---|---|
| `~M` id, offset, size, 14 of data | app | a piece of the text. Bit 7 of the offset marks the last one; bit 7 of the size, APRS, with the 9 of TO in front. Offset 255 with size 0 cancels |
| `~m` id, status | radio | 1 accepted, 2 transmitted, 3 busy, 4 stopped, 5 invalid text, 6 no callsign |
| `~H` request, generation, slot, 0 | app | what is wanted (1 the Morse one, 2 open the screen, 4 close it, 8 from the beginning) and the last record it has |
| `~h` slot, generation, offset, 14 of the record | radio | the next record, in up to 9 pieces |
| `~k` status, generation, slot | radio | nothing new: 1 the Morse one, 2 open, 4 a message is arriving, 8 no history, 16 the screen will open by itself |

- **The screen's loop is what answers,** between one chip reading and the next; the Bluetooth handler only stores the request. On APRS it
  stays quiet for 2 s after each sync, so as not to delay the reading of a packet.
- **The generation** is that of the history's sector, which moves on every turn of the ring and on erasing: it tells the app that the
  history started over.
- **Opening the screen** with the menu, the scan or another screen open closes whatever is open and follows the path of the screen that comes
  back by itself (the injected OKs), which now also lights the screen and gets past the lock. **A message sent** with the screen open leaves
  it, goes on the air and comes back.
- **If the link drops,** the screen stays open on the radio, receiving: EXIT closes it.

**The app's paddles** travel in the remote control request (`~R`), in its last two bytes: `K` and the bits (0 and 1 the paddles, 2 and 3 the
mode, 4 QSK, 5 reversed, 6 on). Bit 7 of the side in evidence, in the reply, tells the app that the firmware understands them.

### The stock TX TIMEOUT

A discrepancy in V0.12, found while checking the keyer's limit: the menu writes the value times 15 (`0x01E395FE`: 15S, 30S... 75S), but step 1
of TX arms the counter with the value times 300 (`0x01E46D04`), and what counts it down is the 2 ms tick, once every 50 (`0x01E417B4`,
registered at `0x01E56CFC`): 30 s per step, twice what is written. On the radio, on Dec 30, the owner saw that with 15S it did not cut at 15 s,
and in the emulator V0.12 and V4.7T cut at 30.0 s with 15S and at 60.0 s with 30S. **v213 fixed it**
([section 74](#74-what-the-owner-found-on-the-radio-on-dec-30-v213)). The keyer and the app's messages follow the counter, like the PTT.

### What the tests cover

`teste_manipulador.py` (the paddles, PTT, PF3, VOX, the alarm and the flashlight, on the firmware's code), `teste_banda.py`,
`teste_conversa.py` and `tests/radio_dll.py`: `mensagem.c` and `morse_ble.c` compiled into a DLL that Tempra Link's test talks to, through the same
remote control it uses with the radio.

## 73. The release the stock firmware has to see: the tone in TX and MONITOR (v211)

In PR 6, Hazok652 fixed (`a26749c`) PF3, which, pressed while transmitting, left the tone on the air after the release. The defect was ours, from
v200 (V4.6T). Looking for what else lost a key's release turned up two more: one of the factory's own, and MONITOR's.

**In TX, the stock firmware** posts one event as soon as the key goes down, and another on release, with bit 7 in the first byte:
- PF3 turns on the TONE BURST tone (`0x01E4BC64`: the value in `b[0x14B8A]`, for 1000, 1450, 1750 or 2100 Hz), and the front keys, the DTMF
  tones. The routine is the same (`0x01E48484`), and leaves `b[0x15382]` at 1.
- Only the event with bit 7 turns the tone off (`0x01E4B8FE`), and TX does not end while it is on: step 3 (`0x01E46D7E`) waits for that mark to
  clear, even with PTT released.

**Who lost the release:**
- **PF3, from v200 to v210.** `laterais_tecla` took it for the side key's function. Now, with TX on the air, PF3 stays with the stock firmware
  (`tecla_funcao`), whatever its function is.
- **The keypad's 1, already in V0.12** (and, with the same bytes, in the KSUN HF123D's V0.09 and the BJ-7800's V0.17): its release event comes out
  the same as the press (`0x01E463B6`).
- **The other front keys, also from the factory:** if the light goes off or the lock comes on with the key pressed (`0x01E464EC`), or if it is
  released right as PTT goes in.

**The guard.** Instead of one fix per path, `lateral_ptt` posts the release event (`0x80`, 5) when the tone is on and there is no accepted key
(`b[0x7030]` = 255). In normal use the stock firmware has already turned it off, and the guard has nothing to do; one more of these events changes
nothing either.

**MONITOR held.** From the factory, holding PF3 opens MO with event 5 (`0x01E4532C`: `b[0x15370]` at 1 and mode 5), and the release after the long
press posts event 6 (`0x01E46404`), which closes it (`0x01E4BDFE`, through the routine at `0x01E40D68`). With the release taken since v200, it stayed
open until another hold, EXIT or PTT. Now `laterais_tecla` sets bit 7 of the held key (`PRESA_MONITOR`, in `b[0x14BF1]`), and `lateral_ptt`, five
readings after the release, posts event 6 if MO is still open. This goes for PF2 LONG and PF3 LONG. On a short press it turns on and off, because in
mode 5 event 5 closes it too.

**The keyer on the air** does not go through here: the elements come from a loop of its own, which does not read PF3. Pressed during TX, it neither
sends a tone nor changes TX QSK.

**The tests.** `teste_laterais.py` has 62 cases: the imitation of the stock firmware now covers the keys in TX and MO, with the release lost in each
way. Outside the repository, a pi32v2 emulator ran the whole `.anc` with random key presses: against V0.12, with PF3, DTMF and PTT, the same actions
on the chip; against v210, differences only in the tone and in MONITOR, and no stuck TX. On a radio, nothing.

## 74. What the owner found on the radio on Dec 30 (v213)

Testing V4.8T on the radio brought up these points. Four were already like that in the stock firmware, and V0.12 does the same in the emulator:
TX TIMEOUT, a key in TX with the screen off, MONITOR not coming back, and the alarm. The screens that ignored PTT are ours, since V4.6T, and the
flashlight with the keyer is V4.8T's. The fixes ran in the pi32v2 emulator; **on a radio, not yet**.

**TX TIMEOUT cuts at the time written.** The `r2 * 300` at `0x01E46D04` became `r2 * 150` (`e1e1962f` → `e1e19620`, `AJUSTES_REMENDOS`). The
keyer (`keyer_tx_limit`) and the app's messages (`ble_morse_stop`), which copied the 30 s per step, went to 15 too. At the cut, the TX machine
goes to step 8 (`b[0x1534A]`) with `TX_ESTADO` still at 1, the amplifier and the chip already off, and stays there until PTT is released.

**A key in TX with the screen off.** Events from 16 up only count with the light on (`0x01E464E8`). That is why PF3 played its tone on the first
press, while the front keys only lit the screen. `lateral_ptt` now turns the light on at the first reading, before the stock firmware accepts the
key, and the tone comes out on the same press. Outside TX nothing changed: the first press only lights the screen.

**MONITOR that comes back.** PTT with PF3 held on MONITOR closed it for good. Now TX sets bit 6 of the held key (`PRESA_VOLTA`, in
`b[0x14BF1]`), and, once it is over, with the receiver back (`b[0x15367]` ≥ 2) and the key still held, event 5 opens it again.

**PTT on the screens with their own loop.** QUICK ACCESS, SIGNAL INFO and WATERFALL run in their own loop, which did not read PTT: they neither
closed nor transmitted. `ptt_fecha` (`remoto.c`) reads it three times, 10 ms apart, because PA12 is also the serial's RX, and the screen leaves;
TX starts in the signal loop, which sees it still pressed. With the keyer on, PTT only counts as a paddle after it is released. SSTV and MESSAGES
still ignore it.

**The alarm stops with any key,** as on the UV-17L. In the stock firmware, only with PTT and the SOS key. `lateral_ptt` posts event 4, which the
stock firmware already treats that way with the alarm sounding (`0x01E4B734`, 3 and 4), and the key does nothing else. On **SEND CODE** there is a
window with no reading: every 6 s the DTMF code holds the radio for 1.1 s, and during it not even the stock firmware reads a key or PTT. Held,
the key stops it at the end of the window.

**The flashlight with the keyer.** PTT, which is a paddle, did not turn it off. `fecha_tela` now does, and so does the app's request to open
MESSAGES, which did not open with it on. Nor did the request open with MONITOR open: now it closes it first, with event 6.

### The Bluetooth name follows KEYPAD

`BJ8300-TEMPRA`, `HF123D-TEMPRA` or `BJ7800-TEMPRA`, always 13 letters, because the length is fixed in the advertisement. `ble_nome`
(`ajustes.c`) changes the first six in the RAM copy (`0x716C`), which characteristic 2A00 already read, and the advertisement now comes from it
too: at `0x01E3CEC8`, `r9 = 0x01E600F4` became `r9 = 0x716C`. It runs at the end of `extra_carrega`, that is, at startup, when KEYPAD changes in
the menu and when the settings arrive over the cable. If the name changed and Bluetooth is on, the advertisement is built again (`0x01E3CF5A`).
With a connection open, the stock firmware only rebuilds it when it ends (`0x01E4E5AC`).

The Tempra Link apps look for the end of the name, `-TEMPRA`: a fourth radio only needs its name in the firmware. The ones released so far (1.7 on
Windows and 1.1 on Android) only look for `BJ8300-TEMPRA`.

### The session that fails right after connecting

On the owner's PC, in two out of three attempts, the radio opened the PROGRAM screen and the session failed: "The radio did not identify itself"
(the reply to `F`) and "The radio did not answer". What is known on the radio's side:

- Every byte that arrives puts 200 in `h[0x1666E]`, and the session (`b[0x1666A]`, the PROGRAM screen) closes 2 s after the last one. Until then
  it does not answer another magic.
- Sending (`0x01E4E884`) silently loses the reply that does not fit in the library's queue.
- On Windows, the write to `FFE1` goes without confirmation: a lost piece does not come back.

**The cause was not proven:** in the emulator, hundreds of sessions worked, with the radio idle, asleep, in the middle of a screen change and with
the keyer on. So the fix is in the apps, for any lost piece: entering is tried up to three times, with 2.5 s of silence in between so that the old
session closes, and the third one makes the connection again; reading a block is tried twice. Writing is not repeated, because without a piece of
it the radio waits for the rest. The Log shows what arrived in each attempt.

### The tests

The firmware suite gained cases in `teste_laterais.py`, `teste_manipulador.py`, `teste_rapido.py`, `teste_cascata.py`, `teste_remoto.py`,
`teste_conversa.py` and `teste_estilo.py`, and `TesteTempraLink`, the connection with lost pieces on a simulated radio. In the emulator, the whole
`.anc` ran each finding through the keys, and 44 random cases against v212 only differed where the change was on purpose.
