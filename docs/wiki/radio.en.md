# 📻 The radio's features

<p align="center">
  <a href="radio.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

The manual of the Bajeton BJ-8300, the [Bajeton BJ-7800](bj-7800.en.md) and the [KSUN HF123D](ksun-hf123d.en.md) with the TEMPRA
**V4.8T** firmware: the keypad, the main screen, the menu and every item of the 20 folders, in the order they appear on the radio. Each item's number (`14-2`) is the same one you type in the menu
to go straight to it. What changed from one version to another is on the [Releases](versoes.en.md) page.

## 📑 Contents

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [🔢 The keypad and shortcuts](#-the-keypad-and-shortcuts)
- [📺 The main screen](#-the-main-screen)
- [📁 Using the menu](#-using-the-menu): [The text editor](#the-text-editor)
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
- [12 REPEATER](#12-repeater): [Receiving on one frequency and transmitting on another](#receiving-on-one-frequency-and-transmitting-on-another) · [OFFSET](#12-1-offset) · [RPT TAIL CUT](#12-2-rpt-tail-cut) · [RPT TAIL DELAY](#12-3-rpt-tail-delay) · [TONE BURST](#12-4-tone-burst) · [TX SHIFT](#12-5-tx-shift)
- [13 SCAN](#13-scan): [RESUME TIME](#13-1-resume-time) · [SCAN ADD](#13-2-scan-add) · [SCAN LAMP](#13-3-scan-lamp) · [SCAN RESUME](#13-4-scan-resume) · [STOP BEEP](#13-5-stop-beep) · [THRESHOLD](#13-6-threshold)
- [14 SQL](#14-sql): [HANG TIME](#14-1-hang-time) · [MODE](#14-2-mode) · [NORMAL LEVEL](#14-3-normal-level) · [SNR LEVEL](#14-4-snr-level) · [TAIL CUT](#14-5-tail-cut) · [VOICE LEVEL](#14-6-voice-level)
- [15 STYLE](#15-style): [FREQ COLOR](#15-1-freq-color) · [S-METER](#15-2-s-meter) · [THEME](#15-3-theme)
- [16 SYSTEM](#16-system): [ALARM MODE](#16-1-alarm-mode) · [BATTERY SAVE](#16-2-battery-save) · [BLUETOOTH](#16-3-bluetooth) · [CABLE SPEED](#16-4-cable-speed) · [KEYPAD](#16-5-keypad) · [MEMORY](#16-6-memory) · [RESET](#16-7-reset) · [VERSION](#16-8-version)
- [17 TONES](#17-tones): [RX CTCSS](#17-1-rx-ctcss) · [RX DCS](#17-2-rx-dcs) · [TX CTCSS](#17-3-tx-ctcss) · [TX DCS](#17-4-tx-dcs)
- [18 TOOLS](#18-tools): [FLASHLIGHT](#18-1-flashlight) · [NOAA](#18-2-noaa) · [RADIO](#18-3-radio) · [SIGNAL INFO](#18-4-signal-info) · [SPECTRUM](#18-5-spectrum) · [SSTV](#18-6-sstv) · [WATERFALL](#18-7-waterfall)
- [19 TX](#19-tx): [ROGER](#19-1-roger) · [TX TIMEOUT](#19-2-tx-timeout) · [VOX](#19-3-vox) · [VOX DELAY](#19-4-vox-delay)
- [20 WATCH](#20-watch): [MULTI WATCH](#20-1-multi-watch) · [RX WAKE](#20-2-rx-wake) · [TX SIDE](#20-3-tx-side) · [WATCH](#20-4-watch)
- [🔒 What flashing the firmware does not change](#-what-flashing-the-firmware-does-not-change)
<!-- /indice -->

## 🔢 The keypad and shortcuts

| Key | Short press | Held (1 s) |
|---|---|---|
| **PTT** | transmits, on the watch that [TX SIDE](#20-3-tx-side) picks | – |
| **MENU** | opens the [menu](#-using-the-menu); inside it, it is OK | switches between VFO and channel; on the [AM/FM/SSB radio](#18-3-radio) screen, between the frequency and the memories |
| **▲ ▼** | move one step on the VFO, or one channel | repeat |
| **EXIT** (A/B) | switches the watch in focus: A → B → C → A (in SINGLE, it stays on A); in the menu, goes back | opens **QT scan**, which finds the CTCSS or DCS tone of whoever is transmitting and shows it in the state card |
| **0 to 9** | type the frequency (on the VFO) or the channel number | **0**: [QUICK ACCESS](#9-7-quick-access) · **1**: the [spectrum](#18-5-spectrum) · **2 to 9**: a menu item directly, without going through the folders (the stock quick menu) |
| **\*** | while scanning, stops the scan | starts the scan (SCAN) |
| **#** | opens the DTMF box; while scanning, stops the scan | locks and unlocks the keypad (the padlock in the top bar) |
| **PF2** (side) | the function picked in [PF2](#9-3-pf2) | the one in [PF2 LONG](#9-4-pf2-long) |
| **PF3** (side) | the function picked in [PF3](#9-5-pf3) | the one in [PF3 LONG](#9-6-pf3-long) |

- **With the screen off,** the first press only turns it on, on the front keys and on the side keys, and the second one
  does the function. PTT, PTTB and PTTC transmit on the first press. **While transmitting,** a key turns the screen on and
  plays its tone on the same press.
- **On a KSUN HF123D,** with [KEYPAD](#16-5-keypad) on HF123D, VFO/MR and A/B work too, and some keys change:
  [the KSUN HF123D table](ksun-hf123d.en.md#-the-keys). **On a BJ-7800,** with KEYPAD on BJ-7800, it is the same, with the
  **BAND** key added: [the BJ-7800 table](bj-7800.en.md#-the-keys).
- **With the Morse keyer on** ([TX KEYER](#11-5-tx-keyer)), PTT, PF2 and PF3 become its keys on the main screen.
- **The held numbers (2 to 9)** open a single item, already open to change its value; EXIT closes it. CH MEMORY's SAVE
  is one of them.
- **On the TOOLS screens and the MESSAGES screens,** the keys change function; each one is explained under its item.
- **In the text editors,** the keys type letters ([the editor](#the-text-editor)).

## 📺 The main screen

<a id="-the-new-look"></a>

| | |
|:---:|:---:|
| <img src="../imagens/tela-inicio.png" alt="The main screen" width="360"> | <img src="../imagens/tela-single.png" alt="The main screen in SINGLE" width="360"> |
| **DUAL:** the side in focus in a green-bordered card, with the name, the channel, the big frequency and the S-meter; the other side, compact, in a strip | **SINGLE:** only side A, from the bar to the foot of the screen, with the frequency even bigger and, with an offset, the transmit frequency below |
| <img src="../imagens/tela-triple-a.png" alt="TRIPLE with A in focus" width="360"> | <img src="../imagens/tela-triple-c-recebendo.png" alt="TRIPLE with C receiving" width="360"> |
| **TRIPLE:** the side in focus in the card and the other two in strips, in A, B, C order, each with its letter, text and channel | **The one receiving** turns amber, with the S in place of the channel |

- **How many watches** show (SINGLE, DUAL or TRIPLE) is set by [WATCH](#20-4-watch). C is a full side, on a VFO or a
  channel, like A and B.
- **The S-meter** has 24 segments: 2 per S, from S1 to S9, and 1 per 10 dB above, up to S9+60. The S written next to it
  is green up to S3, yellow up to S8 and red from S9 up. While transmitting, it shows the microphone level, with MIC.
- **The labels** below the frequency: the power (**H** red, **M** amber, **L** green), FM or AM, **AIR** from 108 to
  136 MHz, the tone (CT or DCS; while transmitting, the TX one in red), narrow band, the offset, the scramble, **NO TX**
  in red on a channel saved with no TX and, on a channel, the watch's banks in cyan (`BK03` with one bank, `BK+` with
  more than one, `ALL` with no bank).
- **The top bar** shows only what is on: RX (green dot) and TX (red), the watch when on (DW in DUAL, TW in TRIPLE), VOX,
  MO (the monitor), NR (the microphone noise reduction) and NG (the noise gate), DTMF ST, Bluetooth, the padlock, the
  voltage in volts and the battery, which gets a red outline and blinks when it is low. With the [keyer](#11-5-tx-keyer) on,
  **PRACT** (amber, practice) or **QSK** (red, it transmits) takes the place of VOX, MO and DTMF ST.
- **The colours** of the screen, of the frequency and of the S-meter are picked in the [STYLE](#15-style) folder.
- **While typing,** the frequency goes in its place, over the `---.---` mask, and the channel, in the channel label.
- **Receiving with the menu open,** the top bar shows, in an amber box, the letter and the name of the one receiving.

<p align="center"><img src="../imagens/tela-menu-recebendo.png" alt="Who is receiving, with the menu open" width="360"></p>

## 📁 Using the menu

<a id="-a-new-menu-everything-in-folders"></a>

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-menu-pastas.png" alt="The menu folders" width="260"> | <img src="../imagens/tela-menu-itens.png" alt="A folder's items" width="260"> | <img src="../imagens/tela-menu.png" alt="An open item" width="260"> |
| **The folders:** ▲▼ pick one, its items show below, and the dots show which of the 20 is picked | **Inside a folder:** the item under the cursor in a card and its value below, in green; when the list does not fit, the arrows and the bar show there is more | **The open item:** the folder and the number (`3-1`) in a label, the saved value marked with a green dot and, at the top, the side in focus summed up |

- **MENU** opens the folders, which are in alphabetical order, and the menu reopens on the last folder used.
- **OK** opens the folder and, inside it, opens the item straight away to change its value. Saving or cancelling takes
  you back to the folder, on the same item. **EXIT** goes back to the folders, and again leaves the menu.
- **A typed number** goes straight there: `3` picks folder 3 and, inside it, `2` goes to item `3-2`.
- **Every OK that saves a value** stores it in the chip right away: switching off with the menu open loses nothing.
- **The multi-select items** (ACTIVE and CHANNELS, in BANKS) save on each OK and stay open; EXIT goes back.
- **The read-only items** (VERSION and MEMORY) open and leave with EXIT.
- **With no key pressed,** the menu closes by itself at [MENU EXIT TIME](#7-3-menu-exit-time).
- **Each folder has an icon,** in its title and in the [QUICK ACCESS](#9-7-quick-access) list.

### The text editor

<p align="center"><img src="../imagens/tela-editor.png" alt="The text editor" width="360"></p>

Names (of channels, banks, memories), messages and the callsign are written in the same editor: the text in a card, the
amber cursor, how many characters out of how many and the mode (`ABC` or `123`) in a label.

- **The keys** type as on an old mobile phone: 2 is `A B C`, 3 is `D E F`, and so on; `#` switches between `ABC` and
  `123`.
- **0** starts at the space and brings `- / = + @ ( ) * #`.
- **EXIT** deletes the last letter; with the box empty, or held, it leaves without saving. **OK** saves.
- Capitals only. Messages go up to 37 characters, on two lines.

## 1 APRS (SMS)

APRS messages: your callsign, the path, the destination and the screen where messages come in and go out from. The
radio generates the 1200 bps AFSK and feeds it into the microphone input, like a sound-card TNC: APRSdroid and TNCs read
it.

<p align="center"><img src="../imagens/tela-aprs.png" alt="The APRS (SMS) folder" width="360"></p>

### 1-1 CALLSIGN

Your callsign, without the SSID, up to 6 characters, in the text editor. Without it, `#` on the MESSAGES screen asks for
the callsign before the message, and nothing goes on air without a packet.

### 1-2 DECODE

How the MESSAGES screen shows what comes in: **ON** decodes the message, position, weather, objects and Mic-E; **OFF**
shows the packet as it came.

**Values:** ON, OFF.

### 1-3 MESSAGES

<a id="-the-aprs-messages-screen-in-v32t"></a>

The screen where messages come in and go out from.

| | |
|:---:|:---:|
| <img src="../imagens/tela-aprs-rx.png" alt="The MESSAGES screen" width="360"> | <img src="../imagens/tela-aprs-caixa-mensagem.png" alt="The MESSAGE TO SEND box" width="360"> |
| **The screen:** the received message in a card, with MORE below it when it does not fit, the history below and, at the foot, P (the total of syncs) and the keys | **`#`** opens the **MESSAGE TO SEND** box, with the last message and up to 37 characters; the first key replaces it all |
| <img src="../imagens/tela-aprs-caixa-to.png" alt="The TO box" width="360"> | <img src="../imagens/tela-aprs-rx-sem-filtro.png" alt="The screen with the FILTER off" width="360"> |
| **Holding `#`** (0.6 s) opens the **TO** box, with the saved destination | **0** turns off the FILTER, to compare |

- **The keys:** `#` the message, `#` held the TO, `0` the FILTER, OK opens the whole message, `*` turns the screen off
  and EXIT held clears the history.
- **The colours:** white is what arrives; amber, what arrives for your callsign; **cyan**, what you sent, which goes into the history
  after it has been on the air. Your own message repeated by a digipeater does not go in again.
- **Sending:** OK in the box sends the message to [TO](#1-6-to) (empty, it goes as a status), with a new number, on the watch
  [TX SIDE](#20-3-tx-side) picks. The automatic ack goes out on the watch that received. The
  radio only transmits with the menu closed: after sending, and after the automatic ack of what arrives for your
  callsign, the MESSAGES screen reopens by itself. A key or PTT in the meantime stops the return. While it is on the
  air, the screen shows only **SENDING**.
- **The FILTER:** the screen opens with FM, the wide filter, no scramble or compressor, bass at −3 dB, treble at +4 dB
  and SAVE off. 0 turns it off, and everything goes back to the menu's settings on leaving.
- **Reception** uses the radio chip's modem, which only gets a packet that arrives without errors: it catches fewer than
  a TNC. Its gain is [MODEM GAIN](#4-3-modem-gain).
- **Sound:** the screen is silent, with or without a signal; with the squelch at 0, you hear everything.
- **In the box,** EXIT with it empty, or held, cancels. While you type, reception pauses.
- **On the phone and on the PC,** Tempra Link's **Messages** page shows these same messages as a chat, and sends others, over Bluetooth
  ([on the phone](celular.en.md#4-messages), [on the PC](tempra-link.en.md#10-messages)).

<p align="center"><img src="../imagens/tela-aprs-enviada.png" alt="A sent message, in cyan" width="360"></p>

### 1-4 PATH

The path through the digipeaters.

**Values:** WIDE1-1, WIDE1-1,WIDE2-1, NONE.

### 1-5 SSID

The SSID that goes with the callsign.

**Values:** NONE and -1 to -15.

### 1-6 TO

The messages' destination, up to 9 characters (callsign and SSID). Blank, the message goes as a status. It can also be
changed by holding `#` on the MESSAGES screen.

## 2 AUDIO

The audio you hear: the equalization and the receive filters.

| | |
|:---:|:---:|
| <img src="../imagens/tela-audio.png" alt="The AUDIO folder" width="360"> | <img src="../imagens/tela-eq.png" alt="EQ BASS open" width="360"> |

### 2-1 DE-EMPHASIS

FM de-emphasis. **OFF** makes the audio much brighter.

**Values:** ON, OFF. **Factory default:** ON.

### 2-2 EQ BASS

<a id="eq"></a>

The bass of what you hear, through the radio chip's own equalizer. **DEFAULT** is the stock setting, which already cuts
1 dB.

**Values:** DEFAULT, −3, −2, 0 and +1 to +4 dB. **Factory default:** DEFAULT.

### 2-3 EQ TREBLE

The treble of what you hear.

**Values:** DEFAULT, −1 and +1 to +4 dB. **Factory default:** DEFAULT.

### 2-4 EXPANDER

The received audio expander: below a level, each dB less becomes 2, 3 or 4. It undoes the compression of a station
transmitting with a compander and quiets the hiss in the pauses.

**Values:** OFF, LOW (2:1), MID (3:1), HIGH (4:1). **Factory default:** OFF.

### 2-5 NOISE GATE

Mutes the audio below a level, from the one that cuts least to the one that cuts most. When it is on, **NG** shows in
the top bar.

**Values:** OFF, LOW, DEFAULT, MID, HIGH. **Factory default:** DEFAULT.

## 3 BANKS

<a id="using-banks-on-the-radio"></a>

The 16 channel banks. Each bank has a name of up to 12 characters, and a channel can be in as many banks as you like.
With banks on, up/down and the scan see only their channels; with none, the radio shows all the channels.

| | |
|:---:|:---:|
| <img src="../imagens/tela-banks-canais.png" alt="A bank's channels" width="360"> | <img src="../imagens/tela-banco-da-vigia.png" alt="The BK03 label" width="360"> |
| **CHANNELS:** the saved channels, with the bank's own in amber and its name in the title | **The banks label** of the watch, in cyan, right after the power |

- **Each watch has its own banks:** A, B and C. ACTIVE changes the ones of the watch in focus, and the label shows its
  banks: `BK03` with one bank, `BK+` with more than one, `ALL` with no bank or with every bank that has channels. On the
  VFO, which goes through no bank, the label does not show.
- **The numbering does not change:** channel 500 is still 500 on the screen, from 1 to 960. What changes is only what
  up/down and the scan see.
- **A bank with no channel** does not turn on (`BANK EMPTY`), and deleting the last visible channel rebuilds the filter:
  with nothing visible, the radio shows them all.
- **The banks live in the data chip,** outside the channel area: they survive power-off, and rewriting the channels with
  CHIRP does not erase them. Written over the cable, they take effect after switching the radio off and on.

### 3-1 ACTIVE

The list of the 16 banks, like `01 - REPEATERS`, with the ones that are on in amber. OK turns one on and off at once,
and the list stays open to change several; EXIT goes back. In the folder, under the item, `2 ON` or `ALL CHANNELS`
shows.

### 3-2 CHANNELS

First you pick the bank; then come only the saved channels, like `102 - PIGAO 3`, starting from the one in use, with
the bank's own in amber. OK adds and removes the channel at once. EXIT goes back to the banks, and again to the folder.
With no saved channel, `NO SAVED CHANNELS` shows.

### 3-3 NAME

The bank's name, up to 12 characters, in the text editor. Blank, the bank goes back to its stock name, like `BANK 01`.
Cancelling does not save.

## 4 CALIBRATION

Fine adjustments of the radio. Only change them if you know what you are doing.

<p align="center"><img src="../imagens/tela-calibration.png" alt="The CALIBRATION folder" width="360"></p>

### 4-1 CRYSTAL FINE

The crystal fine tuning, added to the factory calibration: from −2000 to +2000 Hz at 435.5 MHz, in steps of 10,
proportional to the frequency. It corrects a radio that transmits or receives slightly off;
[SIGNAL INFO](#18-4-signal-info) shows the transmitter's offset.

### 4-2 LIGHT PWM

The frequency of the PWM that dims the screen light ([BRIGHTNESS](#7-2-brightness)), to take the interference away from
a receiver held next to the radio.

**Values:** 240 Hz, 580 Hz, 1 kHz, 5 kHz, 25 kHz.

### 4-3 MODEM GAIN

The gain of the radio chip's modem, which the APRS MESSAGES screens use.

**Values:** OFF, LOW, MID, HIGH.

### 4-4 RX GAIN

The five steps of the receiver's gain control, from the weakest signal to the strongest.

**Values:** DEFAULT (the stock ones: −2, −17, −40, −57 and −71 dB) and MAX (0, −6, −15, −30 and −50 dB, more gain on
every step; the top one is already the chip's maximum). **Factory default:** DEFAULT.

## 5 CH MEMORY

<a id="-ch-memory-and-banks-in-v36t"></a>

Saving, naming and deleting channels. The lists show only what applies and, instead of an empty list, a warning shows
(`NO SAVED CHANNELS`, `MEMORY FULL`).

| | |
|:---:|:---:|
| <img src="../imagens/tela-ch-memory-lista.png" alt="The DELETE list" width="360"> | <img src="../imagens/tela-ch-memory-apagar.png" alt="The DELETE? question" width="360"> |
| **The lists:** the channel in use, or the nearest one, in the middle; a typed number goes to the nearest one in the list | **DELETE asks:** OK deletes, and the list moves on to the nearest one, to delete several |

### 5-1 CH NAME

The name of a saved channel, up to 12 characters, in the text editor. The list shows only the saved channels. Only the
editor's OK saves; on a VFO, `SAVE CHANNEL FIRST` shows, and OK leads to SAVE.

### 5-2 DELETE

Deletes a saved channel. The radio asks first (`DELETE?`): OK deletes, and EXIT backs out.

### 5-3 SAVE

Saves the side in focus to a free channel. The list shows only the free numbers; OK opens the name editor, and the
editor's OK saves the channel with the name (blank, it keeps the number, like `CH 101`). Cancelling does not save.
After saving, the side stays on the saved channel. With all 960 used, `MEMORY FULL` shows.

The TX offset and the tones go along: see
[how to receive on one frequency and transmit on another](#receiving-on-one-frequency-and-transmitting-on-another).

<p align="center"><img src="../imagens/tela-save-nome.png" alt="The name editor after SAVE" width="360"></p>

## 6 CHANNEL

The channel or the VFO of the side in focus: each side (A, B and C) has its own values.

### 6-1 BANDWIDTH

The channel width.

**Values:** WIDE (25 kHz), NARROW (12.5 kHz).

### 6-2 BUSY LOCK

On **ON**, the radio does not transmit when the channel is busy.

**Values:** OFF, ON.

### 6-3 ENCRYPT

The stock voice encryption, in three modes. Only another radio on the same mode understands it.

**Values:** OFF, ENCRY1, ENCRY2, ENCRY3.

### 6-4 RX MODULATION

The receive modulation: **AM** for aviation (from 108 to 136 MHz the screen also shows the **AIR** label).

**Values:** FM, AM.

### 6-5 SCRAMBLE

The voice scrambler, by the inversion frequency. **3400 Hz** is the stock ON, which talks to other BJ-8300s; the
Baofeng UV-17L's modes 1, 2 and 3 each land on one of these frequencies.

**Values:** OFF and 2700 to 3400 Hz, in steps of 100.

<p align="center"><img src="../imagens/tela-scramble.png" alt="SCRAMBLE" width="360"></p>

### 6-6 STEP

The arrows' step on the VFO.

**Values:** 2.5, 5, 6.25, 8.33, 10, 12.5, 20, 25 and 50 kHz.

### 6-7 TX POWER

The transmit power, which the label shows (H, M or L).

**Values:** HIGH, MIDDLE, LOW.

## 7 DISPLAY

The screen.

### 7-1 BACKLIGHT TIME

How long the light stays on after the last key. **ON** keeps it always on.

**Values:** ON, 5, 10, 15, 20 and 30 s, 1, 2 and 3 minutes.

### 7-2 BRIGHTNESS

The screen brightness, by PWM (the frequency is [LIGHT PWM](#4-2-light-pwm)).

**Values:** 100%, 60%, 35%, 20%, 10%. **Factory default:** 100%.

<p align="center"><img src="../imagens/tela-brilho.png" alt="BRIGHTNESS" width="360"></p>

### 7-3 MENU EXIT TIME

How long the menu (and QUICK ACCESS) stays open with no key pressed before closing by itself.

**Values:** 5 to 50 s, in steps of 5, and 60 s.

### 7-4 POWER-ON MSG

What the screen shows at power-up: the **LOGO** (which [Tempra Link](tempra-link.en.md#8-boot-logo) changes) or
**VOLTAGE**, the battery voltage.

**Values:** LOGO, VOLTAGE.

### 7-5 SHOW A

What side A shows when it is on a channel: the name, the frequency or the channel number.

**Values:** NAME, FREQUENCY, CHANNEL.

### 7-6 SHOW B

The same, on side B.

### 7-7 SHOW C

The same, on C (its strip in TRIPLE).

## 8 DTMF

The DTMF tones: the code that goes with each transmission (the PTT-ID) and what you hear of them. The 15 codes are
written with Tempra Link or CHIRP; `#` on the main screen opens the box to send digits by hand.

### 8-1 DTMF CODE

When the DTMF code goes on air: at the start of the transmission (**BOT**), at the end (**EOT**) or at both (**BOTH**).

**Values:** OFF, BOT, EOT, BOTH.

### 8-2 DTMF DELAY

The wait, after PTT, before the code goes on air.

**Values:** NONE, 100, 200, 400, 600, 800 and 1000 ms.

### 8-3 DTMF GROUP

Which of the 15 saved codes goes on air.

**Values:** 1 to 15.

### 8-4 DTMF SIDETONE

What you hear on the speaker: the key tones (**DT-ST**), the code's (**ANI-ST**) or both.

**Values:** OFF, DT-ST, ANI-ST, DT+ANI.

## 9 KEYS

The keys: the lock, the beep, the side keys and QUICK ACCESS.

### 9-1 AUTOLOCK

Locks the keypad by itself after this time with no key pressed. Holding `#` unlocks it.

**Values:** OFF, 5, 10 and 15 s.

### 9-2 KEY BEEP

The key beep, in [QUICK ACCESS](#9-7-quick-access) too.

**Values:** OFF, ON.

### 9-3 PF2

<p align="center"><img src="../imagens/tela-menu-pf2.png" alt="PF2" width="360"></p>

What a short press on the PF2 side key does. The four side keys (PF2, PF2 LONG, PF3 and PF3 LONG) have the same 11
functions:

- **RADIO:** opens the [AM/FM/SSB radio](#18-3-radio).
- **TX POWER:** switches the power.
- **SCAN:** starts the scan.
- **SEARCH:** the stock SEARCH function.
- **NOAA:** opens [NOAA](#18-2-noaa).
- **SOS:** sets off the alarm, as [ALARM MODE](#16-1-alarm-mode) says. Any key stops it, and so does PTT.
- **SPECTRUM:** opens the [spectrum](#18-5-spectrum).
- **MONITOR:** opens the squelch of the side in focus, with the S-meter reading the signal (**MO** shows in the top
  bar). A short press turns it on and off; held, it stays open until you release the key, and comes back by itself after a
  transmission in between.
- **FLASHLIGHT:** the [screen flashlight](#18-1-flashlight).
- **QUICK ACCESS:** opens [QUICK ACCESS](#9-7-quick-access).
- **BAND:** the [BJ-7800's BAND key](bj-7800.en.md#-the-band-key), on any of the three radios: on the VFO, it jumps to the next band
  (27, 54, 118, 144, 220, 350 and 462 MHz), with the VFO as it was the last time on it. On a channel, it only beeps.

With the screen off, the first press on a side key only turns it on, and the second one does the function. With the
[Morse keyer](#11-5-tx-keyer) on, PF2 and a short press on PF3 belong to it on the main screen.

### 9-4 PF2 LONG

What holding PF2 does: the same functions, which act once, at the long-press time, plus **PTTB**. With PTTB, holding
the key, from the long-press time until release, the radio transmits on watch B, as with PTT; a quick press does the
[PF2](#9-3-pf2) function. Without watch B (in SINGLE), it transmits as the radio's PTT does.

### 9-5 PF3

What a short press on the PF3 side key does, with the same functions as [PF2](#9-3-pf2).

### 9-6 PF3 LONG

What holding PF3 does: the same functions plus **PTTC**, which transmits on watch C while the key is held (without C,
in SINGLE and in DUAL, as the radio's PTT does).

**Factory default:** MONITOR.

<p align="center"><img src="../imagens/tela-menu-pf3-long.png" alt="PF3 LONG" width="360"></p>

### 9-7 QUICK ACCESS

Up to 5 shortcuts, in the order you pick: menu folders or TOOLS screens. In the item, each of the 5 slots takes a
folder, a screen or NONE; picking in a slot what another one already has swaps the two.

<p align="center"><img src="../imagens/tela-quick-access.png" alt="The QUICK ACCESS list" width="360"></p>

- **It opens** by holding `0` on the main screen, or from a side key set to QUICK ACCESS.
- **In the list,** the number, or the arrows and OK, open the destination. EXIT in a folder it opened goes back to the
  list, with the cursor on the last destination.
- **PTT** closes the list and transmits. **With no key pressed,** it closes at [MENU EXIT TIME](#7-3-menu-exit-time).
- **With nothing picked,** the list shows a help, and OK goes straight to the slots.

## 10 MIC

The audio you transmit: the microphone's gain, compressor, equalization and noise reduction.

<p align="center"><img src="../imagens/tela-menu-mic.png" alt="The MIC folder" width="360"></p>

### 10-1 COMPRESSOR

The TX audio compressor, which the chip has and the factory left off.

**Values:** OFF, LOW (1.33:1), MID (2:1), HIGH (4:1). **Factory default:** OFF.

### 10-2 EQ BASS

The bass of what you transmit.

**Values:** DEFAULT, −3, −2, −1 and +1 to +4 dB. **Factory default:** DEFAULT.

### 10-3 EQ TREBLE

The treble of what you transmit. The stock DEFAULT already cuts a little.

**Values:** DEFAULT, −1, 0 and +1 to +4 dB. **Factory default:** DEFAULT.

### 10-4 MIC AGC

The microphone's automatic gain control.

**Values:** ON, OFF. **Factory default:** ON.

### 10-5 MIC GAIN

The microphone gain. **DEFAULT** is the radio's own factory calibration, and it goes in value order among the others
(on the test radio, HIGH 31, DEFAULT 30, MID 25 and LOW 19).

**Values:** HIGH, MID, LOW, DEFAULT. **Factory default:** DEFAULT.

### 10-6 NOISE REDUCTION

The microphone noise reduction, done by the radio's audio processor. When it is on, **NR** shows in the top bar.

**Values:** OFF, LOW, MID, DEFAULT, HIGH. **Factory default:** DEFAULT.

## 11 MORSE

Morse: the screen that reads what comes in and sends what you write, and the keyer, to send by hand on the radio's keys.

<p align="center"><img src="../imagens/tela-morse.png" alt="The MORSE folder" width="360"></p>

### 11-1 MESSAGES

<a id="-the-morse-messages-screen-in-v37t"></a>

The same screen as APRS, without FILTER and P: incoming Morse becomes text, word by word, and the messages are kept, yours too,
in cyan.

| | |
|:---:|:---:|
| <img src="../imagens/tela-morse-messages.png" alt="The Morse MESSAGES screen" width="360"> | <img src="../imagens/tela-morse-caixa.png" alt="The SEND box" width="360"> |
| **The screen:** the last message in a card, the history below and, at the foot, the speed read (WPM) and the keys | **`#`** opens the **SEND** box, with the last message and up to 37 characters; OK sends it |

- **Sending:** 0.5 s of silent carrier, so the receiver's squelch opens, then KA, the text and AR, in FM, through the
  tone generator, on the watch [TX SIDE](#20-3-tx-side) picks. PTT or any key stops it midway. While it is on the air, the screen shows only **SENDING**.
- **Reading** comes from the signal level in the radio chip, because received audio does not reach the processor: on
  the air, up to **15 wpm**, and the best tone is **700 Hz**.
- **Sound:** the screen is silent, with or without a signal; with the squelch at 0, you hear everything.
- **On the phone and on the PC,** Tempra Link's **Messages** page shows these same messages as a chat, and sends others, over Bluetooth
  ([on the phone](celular.en.md#4-messages), [on the PC](tempra-link.en.md#10-messages)).

<p align="center"><img src="../imagens/tela-morse-enviada.png" alt="A sent message, in cyan, above the received one" width="360"></p>

### 11-2 QSK DELAY

Only with [TX MODE](#11-6-tx-mode) on CW: how long the radio waits after the last element before going back to receive. A paddle
pressed within that time continues the same transmission.

**Values:** 50, 100, 200, 300 and 500 ms and 1 s. **Factory default:** 200 ms.

### 11-3 SPEED

The speed of the Morse, for the messages and for the keyer.

**Values:** 5 to 40 wpm. On [CW](#11-6-tx-mode), the keyer goes up to 25.

### 11-4 TONE

The tone of the Morse, for the messages and for the keyer.

**Values:** 400 to 1200 Hz, in steps of 50.

### 11-5 TX KEYER

The **keyer**: sending Morse by hand on the radio's keys, as on a two-paddle keyer. With it on, on the main screen, **PTT** makes the
dit and **PF2**, the dah. Holding one repeats its element; holding both alternates dits and dahs.

| | |
|:---:|:---:|
| <img src="../imagens/tela-morse-pract.png" alt="The keyer in practice" width="360"> | <img src="../imagens/tela-morse-qsk.png" alt="The keyer transmitting" width="360"> |
| **PRACT:** practice, with the tone only on the radio's speaker | **QSK:** what you key also goes on the air |

- **IAMBIC A** and **IAMBIC B:** when both paddles are released, A finishes the current element, and B adds one more, the opposite one.
- **To use it:** pick the mode here, go back to the main screen and key. It always starts in practice; a short press on **PF3** switches
  transmission on and off ([TX QSK](#11-7-tx-qsk)).
- **While it is on, the radio's PTT does not transmit voice,** on any screen, and neither does VOX. PTTB, PTTC and Tempra Link's PTT still
  transmit voice.
- **Off the main screen** PTT only closes what is open (the menu, QUICK ACCESS, SPECTRUM, SIGNAL INFO, WATERFALL, NOAA or the AM/FM/SSB
  radio) or stops the scan, without transmitting. The other keys are the usual ones.
- **With the alarm sounding or the flashlight on,** PTT and PF2 do not key: they stop the alarm and turn the flashlight off.
- **When the radio is turned on** it is always OFF, and a RESET also turns it off: the keys go back to being the radio's.

**Values:** OFF, IAMBIC A, IAMBIC B.

### 11-6 TX MODE

How the keyer transmits:

- **FM TONE:** an audio tone on FM, like the messages'. The carrier stays up between elements and drops a little after the last one. Any
  FM radio hears it.
- **CW:** the carrier switches on and off at each element, as on a CW radio, with no tone, up to 25 wpm and with no roger at the end.
  The other end needs a CW or SSB receiver. **Being tested: the signal has not been measured on a radio yet.** Until then, only use it on
  a dummy load, with no antenna.

**Values:** FM TONE, CW. **Factory default:** FM TONE.

### 11-7 TX QSK

On **OFF**, the keyer only practises: the tone comes out of the speaker, nothing goes on the air, and **PRACT** shows in the top bar. On
**ON**, it transmits, on the watch [TX SIDE](#20-3-tx-side) picks, and **QSK** shows. On the main screen, a short press on **PF3** switches
between the two; with the screen off, the first press only turns it on, and with the keypad locked or the keyer on the air it does not
switch.

- **The time limit** is [TX TIMEOUT](#19-2-tx-timeout)'s, and 60 s with it on OFF. After it, release both paddles to start again.

**Values:** OFF, ON. When the radio is turned on, it is always OFF.

### 11-8 TX REVERSE

Swaps the paddles: PTT makes the dah and PF2, the dit. It applies to practice and to transmission.

**Values:** OFF, ON. **Factory default:** OFF.

## 12 REPEATER

Repeaters: the TX offset and the tail times. TX SHIFT and OFFSET apply on the VFO; on a channel, they open with
`VFO ONLY`, because the channel already stores the TX frequency.

<p align="center"><img src="../imagens/tela-aviso-vfo.png" alt="The VFO ONLY warning" width="360"></p>

### Receiving on one frequency and transmitting on another

This is the repeater case, and it can all be done on the radio, with no cable and no phone: set it up on the VFO and save
it to a channel. The example receives on 439.000 and transmits on 439.500.

1. **Go to the VFO:** hold **MENU** until the label of the side in focus shows `VFO` (on the KSUN HF123D and the BJ-7800,
   it is one press of **VFO/MR**) and type `439000`.
2. **Set how far apart they are:** in **REPEATER > [OFFSET](#12-1-offset)**, press OK, type `005000` and, when the screen
   shows `0.5000`, press OK again.
3. **Set the direction:** in **REPEATER > [TX SHIFT](#12-5-tx-shift)**, pick **+** (transmits above) or **−** (transmits
   below) and press OK.
4. **If the repeater needs a tone,** set it in **TONES > [TX CTCSS](#17-3-tx-ctcss)** or **[TX DCS](#17-4-tx-dcs)**.
5. **Save it:** in **CH MEMORY > [SAVE](#5-3-save)**, pick a free number and press OK; type the name and press OK.

| | |
|:---:|:---:|
| <img src="../imagens/tela-offset.png" alt="OFFSET showing 0.5000" width="360"> | <img src="../imagens/tela-canal-deslocado.png" alt="The channel with the + and the TX frequency" width="360"> |
| **In step 2:** the six digits turn into `0.5000`, and only OK is left | **Done:** the channel shows the **+** and, in SINGLE, the TX frequency too |

- **To check it,** press PTT: the frequency on the screen changes to `439.500`.
- **A channel already saved** cannot be changed here (`VFO ONLY`): fix it in [Tempra Link](tempra-link.en.md), or delete
  it in [DELETE](#5-2-delete) and save it again under the same number.
- **The VFO keeps the offset** after you save. When you go back to it, set TX SHIFT to OFF.

### 12-1 OFFSET

The size of the TX offset from RX. You type the value; the arrows do not change it.

With the item open, type **six digits**, counted in steps of 100 Hz: at the sixth, the screen shows the value in MHz, and
OK saves it.

| Offset | Type | The screen shows |
|---|---|---|
| 0.5 MHz | `005000` | `0.5000` |
| 0.6 MHz | `006000` | `0.6000` |
| 5 MHz | `050000` | `5.0000` |

- **The easiest mistake:** `000500` gives `0.0500`, which is 0.05 MHz.
- **While you type,** the point shows up somewhere else (`005.00--`); what counts is what the screen shows at the sixth
  digit.
- **Got it wrong?** After the sixth, the next digit starts over. With fewer than six, OK does not save.

### 12-2 RPT TAIL CUT

The repeater tail cut (the stock RP-STE): it removes the hiss left at the end of the repeater's transmission.

**Values:** OFF and 100 to 1000 ms, in steps of 100.

### 12-3 RPT TAIL DELAY

The repeater tail delay (the stock RPT-RL).

**Values:** OFF and 100 to 1000 ms, in steps of 100.

### 12-4 TONE BURST

The frequency of the repeater opening tone (the 1750 Hz of European repeaters). To send it, hold **PF3** while transmitting: the tone goes out
for as long as it stays pressed, whatever the function of [PF3](#9-5-pf3) is.

**Values:** 1000, 1450, 1750, 2100 Hz.

### 12-5 TX SHIFT

The direction of the offset: TX above (**+**) or below (**−**) RX, by [OFFSET](#12-1-offset).

**Values:** OFF, +, −.

## 13 SCAN

The scan: where it goes, when it stops and when it moves on again. It goes one channel every 60 ms, on channels and on
the VFO, and on a channel the number follows the visited channel. Holding `*` starts it; `*` or `#` stop it.

<p align="center"><img src="../imagens/tela-threshold.png" alt="THRESHOLD" width="360"></p>

### 13-1 RESUME TIME

How long the scan stays stopped on a signal before moving on again, with SCAN RESUME on TIME.

**Values:** 1, 2, 3, 5, 8, 10 and 15 s. **Factory default:** 5 s.

### 13-2 SCAN ADD

Whether the channel in use is in the scan. On a VFO, `SAVE CHANNEL FIRST` shows, and OK leads to SAVE.

### 13-3 SCAN LAMP

Turns the light on when the scan stops on a signal.

**Values:** OFF, ON.

### 13-4 SCAN RESUME

When the scan moves on again: after [RESUME TIME](#13-1-resume-time) (**TIME**), when the signal goes (**CARRIER**) or
never: it stops on the signal and stays (**SEARCH**).

**Values:** TIME (TO), CARRIER (CO), SEARCH (SE).

### 13-5 STOP BEEP

A high beep-beep when the scan stops on a signal.

**Values:** OFF, ON.

### 13-6 THRESHOLD

While scanning, a channel that opens the squelch below the chosen S is skipped. `#` on
[SIGNAL INFO](#18-4-signal-info) sets it just below the signal on the screen.

**Values:** S1 to S9. **Factory default:** S1 (as on the stock radio).

## 14 SQL

The squelch: what opens the audio, at what level and for how long.

### 14-1 HANG TIME

Keeps the audio open after the signal goes, so the end of what is said is not cut.

**Values:** OFF, 0.5, 1, 2 and 3 s.

### 14-2 MODE

How the squelch opens: **NORMAL** (the stock one, by the [NORMAL LEVEL](#14-3-normal-level) level), **SNR** (by the
chip's signal-to-noise ratio, at [SNR LEVEL](#14-4-snr-level)) or **VOICE** (it only opens on speech, by
[VOICE LEVEL](#14-6-voice-level)).

**Values:** NORMAL, SNR, VOICE. **Factory default:** NORMAL.

### 14-3 NORMAL LEVEL

The normal squelch level (the stock SQUELCH). **0** keeps the audio always open.

**Values:** 0 to 9.

### 14-4 SNR LEVEL

The signal-to-noise ratio that opens the squelch in MODE SNR, the same measure that [SIGNAL INFO](#18-4-signal-info)
shows.

**Values:** 25% to 70%, in steps of 5.

### 14-5 TAIL CUT

The tail cut (the stock STE): it removes the hiss at the end of the transmission of whoever is talking.

**Values:** OFF, ON.

### 14-6 VOICE LEVEL

The voice level that opens the squelch in MODE VOICE, the same measure that SIGNAL INFO shows.

**Values:** 25 to 70 dB, in steps of 5.

## 15 STYLE

<a id="style"></a>

The look of the radio: the colour of the screens, the one of the frequency and the drawing of the S-meter. A change
applies right away, on every screen, and Tempra Link's remote control shows the screen in the same colours.

<p align="center"><img src="../imagens/tela-style.png" alt="The STYLE folder" width="360"></p>

### 15-1 FREQ COLOR

The colour of the big frequency (or the name) of the side in focus. **THEME** is the colour of the theme.

**Values:** WHITE, THEME, AMBER, CYAN. **Factory default:** WHITE.

### 15-2 S-METER

The drawing of the S-meter, both the big one and the thin ones of the watches that are not in focus: **CLASSIC**, the
segments in green, yellow and red; **THEME**, the segments in the colour of the theme; **SOLID**, a full bar, with no
gaps.

**Values:** CLASSIC, THEME, SOLID. **Factory default:** CLASSIC.

### 15-3 THEME

The colour of the screens: the background, the cards, the frames, the side's label and the spectrum bars. **GREEN** is
the usual one. The colours that warn stay the same in all of them: the amber of the menu and of whoever is receiving,
the red of TX and the cyan of the banks. **NIGHT** is the exception: it turns everything red, so as not to dazzle in the
dark.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-inicio.png" alt="The theme GREEN" width="260"> | <img src="../imagens/tela-tema-blue.png" alt="The theme BLUE" width="260"> | <img src="../imagens/tela-tema-cyan.png" alt="The theme CYAN" width="260"> |
| **GREEN** | **BLUE** | **CYAN** |
| <img src="../imagens/tela-tema-purple.png" alt="The theme PURPLE" width="260"> | <img src="../imagens/tela-tema-pink.png" alt="The theme PINK" width="260"> | <img src="../imagens/tela-tema-orange.png" alt="The theme ORANGE" width="260"> |
| **PURPLE** | **PINK** | **ORANGE** |
| <img src="../imagens/tela-tema-gray.png" alt="The theme GRAY" width="260"> | <img src="../imagens/tela-tema-night.png" alt="The theme NIGHT" width="260"> | <img src="../imagens/tela-theme.png" alt="STYLE > THEME" width="260"> |
| **GRAY** | **NIGHT** | **STYLE > THEME** |

**Values:** GREEN, BLUE, CYAN, PURPLE, PINK, ORANGE, GRAY, NIGHT. **Factory default:** GREEN.

## 16 SYSTEM

The system: the alarm, the battery, Bluetooth, the cable, the reset and the radio's information.

### 16-1 ALARM MODE

What the alarm (the side keys' SOS) does: it sounds only on the radio (**ON SITE**), transmits the siren
(**SEND SOUND**) or transmits a code (**SEND CODE**).

**To stop the alarm,** press any key or PTT. On SEND CODE, hold it until the alarm stops: every 6 s the code goes out for 1 s, and
meanwhile the radio reads no key at all.

**Values:** ON SITE, SEND SOUND, SEND CODE.

### 16-2 BATTERY SAVE

Battery saving: the receiver sleeps between one look and the next, longer in the stronger modes.

**Values:** OFF, NORMAL MODE, SUPER MODE, DEEP MODE.

### 16-3 BLUETOOTH

Turns Bluetooth on, for [Tempra Link](tempra-link.en.md) on the PC and on the phone. With a link open, it also stays on while
transmitting.

The name the radio shows up with follows [KEYPAD](#16-5-keypad): **BJ8300-TEMPRA**, **HF123D-TEMPRA** or **BJ7800-TEMPRA**. Both Tempra
Link apps find all three.

**Values:** OFF, ON.

### 16-4 CABLE SPEED

The programming cable speed. Picking another one saves and restarts the radio; if the cable stops talking, go back to
the last one that worked. Tempra Link and the CHIRP driver find the speed by themselves.

**Values:** 57600, 115200, 460800 bps. **Factory default:** 57600.

<p align="center"><img src="../imagens/tela-cable-speed.png" alt="SYSTEM > CABLE SPEED" width="360"></p>

### 16-5 KEYPAD

Which radio the front keypad is from: **BJ-8300**, **HF123D** (the [KSUN HF123D](ksun-hf123d.en.md)) or **BJ-7800** (the
[Bajeton BJ-7800](bj-7800.en.md)). The three are the same radio, with more keys on the front: VFO/MR and A/B on the KSUN HF123D, and those
plus BAND on the BJ-7800. With the right option they start working, and the others act as on the stock radio
([on the KSUN HF123D](ksun-hf123d.en.md#-the-keys), [on the BJ-7800](bj-7800.en.md#-the-keys)).

| | |
|:---:|:---:|
| <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="360"> | <img src="../imagens/tela-keypad-aviso.png" alt="The question before changing" width="360"> |
| **The item,** with the three radios | **Changing it asks first:** OK changes, EXIT cancels |

On a BJ-8300, leave it on BJ-8300. The [radio's Bluetooth name](#16-3-bluetooth) changes with it, right away; with Tempra Link connected
to it, only when the link ends.

**Values:** BJ-8300, HF123D, BJ-7800. **Factory default:** BJ-8300.

### 16-6 MEMORY

Read-only: the size of the flash and the code room left, the data chip and its free space, and the RAM.

<p align="center"><img src="../imagens/tela-memory.png" alt="SYSTEM > MEMORY" width="360"></p>

### 16-7 RESET

The factory reset. The radio asks first (`Sure to Reset?`). Make a backup with Tempra Link before using it.

### 16-8 VERSION

Read-only: the firmware version (`Firmware: V4.8T`).

## 17 TONES

The access tones of the side in focus: CTCSS (analogue subtone) or DCS (digital code). With an RX tone, the radio only
opens the audio for a station that sends the same tone; the TX one goes with the transmission. The label shows CT or
DCS.

### 17-1 RX CTCSS

The receive subtone.

**Values:** OFF and the CTCSS tones, from 67.0 to 254.1 Hz.

### 17-2 RX DCS

The receive DCS code.

**Values:** OFF and the DCS codes (`D023N` and the others).

### 17-3 TX CTCSS

The transmit subtone.

### 17-4 TX DCS

The transmit DCS code.

## 18 TOOLS

The tools: OK goes straight to the function, without passing through the watch screen.

<p align="center"><img src="../imagens/tela-tools.png" alt="The TOOLS folder" width="360"></p>

### 18-1 FLASHLIGHT

The screen flashlight: the whole screen white, at full brightness, with no timeout. EXIT, PF2 or PF3 turn it off, and
the brightness returns to what it was. PTT transmits without turning it off; with the [keyer](#11-5-tx-keyer) on, it only turns it off.

### 18-2 NOAA

The NOAA weather radio, from the American stations.

### 18-3 RADIO

<a id="-the-am-fm-and-ssb-radio-in-v42t"></a>

The AM, FM and SSB radio (LSB, USB and CW). It has two modes: **frequency mode**, which tunes any frequency, and
**memory mode**, which steps only through the saved stations. There are 15 memories per band, each with a name: FM's,
AM's and SSB's, which LSB, USB and CW share.

| | |
|:---:|:---:|
| <img src="../imagens/tela-radio.png" alt="The radio in frequency mode" width="360"> | <img src="../imagens/tela-radio-memoria.png" alt="The radio on a memory" width="360"> |
| **Frequency mode:** the `VFO` label and `FREQUENCY MODE`; STEP, BW, LNA and BFO in four cards | **Memory mode:** the memory's number (`M003`) and its name; with no name, `NO NAME` |
| <img src="../imagens/tela-menu-radio.png" alt="The radio settings folder" width="360"> | <img src="../imagens/tela-menu-radio-memoria.png" alt="The radio's CH MEMORY folder" width="360"> |
| **The radio menu,** in two folders: the settings one, with the current band's name, and CH MEMORY | **CH MEMORY:** NAME, DELETE and SAVE |

- **Switching modes:** hold **MENU**. It only goes to memory mode if the band has one saved; in memory mode, ▲▼ step
  only through the saved ones.
- **The menu:** MENU, with a short press, opens the two folders: the settings one (on FM, MODE; on AM, MODE, BAND, STEP
  and LNA; on LSB, USB and CW, MODE, STEP, BW, LNA and BFO) and CH MEMORY.
- **SAVE:** the list shows only the band's free memories; OK opens the name editor, and the editor's OK stores the
  current frequency there (on SSB, also the bandwidth and the BFO). With all 15 used, `MEMORY FULL`.
- **DELETE:** asks before deleting. **NAME:** changes a saved memory's name (up to 12 letters).
- **On the PC,** [Tempra Link](tempra-link.en.md#6-amfmssb-radio) and the CHIRP driver read and write the memories and
  the names.

### 18-4 SIGNAL INFO

The numbers of the incoming signal: RSSI in dBm and in S, SNR, the transmitter's frequency offset (OFFSET, from the
AFC), the audio tone, the audio level, the adjacent channels (DN and UP), the noise and the glitches.

<p align="center"><img src="../imagens/tela-signal-info.png" alt="SIGNAL INFO" width="360"></p>

- **OK** freezes the screen (HOLD).
- **`*`** turns on **TRACK**, which retunes RX until the offset is gone (an off-frequency transmitter, or a satellite's
  Doppler, up to ±15 kHz), without changing the channel or TX.
- **`#`** is **SET SQL**: it sets [THRESHOLD](#13-6-threshold), [SNR LEVEL](#14-4-snr-level) and
  [VOICE LEVEL](#14-6-voice-level) one step below the signal on the screen.
- **PTT** closes the screen and transmits.

### 18-5 SPECTRUM

<a id="spectrum"></a>

The spectrum around the frequency: the running frequency in large type, the sweep peak in green with the dBm, the
measured column in white and the dashed amber threshold line. The light stays on while it is on screen. It also opens
by holding `1`.

<p align="center"><img src="../imagens/tela-espectro.png" alt="The spectrum" width="360"></p>

- **OK** changes the step; **`#`** changes the number of points (up to 640); **`*`** switches between FM and AM.
- **The digits** type the centre: with 6 digits, the window recentres.
- **▲▼** raise and lower the threshold line; stopped on a signal it found, they carry on sweeping. Held, they repeat.

### 18-6 SSTV

Decodes SSTV pictures played near the radio (by a phone or another radio), through the **microphone**: 13 modes,
Martin, Scottie, Robot 36 and PD. The sound the radio receives does not reach the decoder (a limit of the board), so it
comes from outside. The screen shows the state, the last picture's mode, the incoming tone and the microphone level;
the picture, scaled to the screen, shows as it comes in. **`#`** opens the help.

<p align="center"><img src="../imagens/tela-sstv.png" alt="SSTV" width="360"></p>

### 18-7 WATERFALL

The waterfall around the frequency, coloured by strength, with the centre in large type and the start and end of the
window on the sides.

<p align="center"><img src="../imagens/tela-waterfall.png" alt="WATERFALL" width="360"></p>

- **OK** changes the step (6.25 to 25 kHz); **`*`** switches between FM and AM; **the digits** type the centre; **`#`**
  freezes it.
- **The graph at the top** moves all the time, and each of its passes becomes a line of the waterfall, which keeps the
  last 29.
- **PTT** closes the screen and transmits. The step and FM or AM are kept for next time.

## 19 TX

Transmitting: the end-of-over sound, the time limit and VOX.

### 19-1 ROGER

<a id="roger-custom"></a>

The sound that plays at the end of each transmission. Pressing PTT again cuts it.

<p align="center"><img src="../imagens/tela-roger.png" alt="ROGER" width="360"></p>

- **BEEP 1:** the stock roger. **BEEP 2:** four tones (1125, 1857, 1359 and 931 Hz), about 0.4 s. **COIN:** the coin.
  **TONE1200:** a 1200 Hz tone.
- **CUSTOM 1 to 3:** three melodies of up to 32 notes and 3 s, composed in
  [Tempra Link](tempra-link.en.md#73-roger-custom) (with the piano, the timeline and MIDI and sound import).
- **SOUND 1 to 3:** up to 3 s of an MP3 or WAV, which [Tempra Link](tempra-link.en.md#74-roger-sound) converts and
  writes.

**Values:** OFF, BEEP 1, BEEP 2, COIN, TONE1200, CUSTOM 1 to 3, SOUND 1 to 3.

### 19-2 TX TIMEOUT

Cuts the transmission after this time, so the radio does not keep transmitting with a stuck PTT. It only starts again after you
release PTT. On the stock firmware, and on TEMPRA up to V4.7T, the cut only came at twice the time you picked.

**Values:** OFF, 15, 30, 45, 60 and 75 s.

### 19-3 VOX

Transmits on your voice, without PTT, at the chosen sensitivity. When it is on, **VOX** shows in the top bar.

**Values:** OFF and 1 to 9.

### 19-4 VOX DELAY

How long the transmission goes on after the voice stops.

**Values:** 0.5 to 2.0 s, in steps of 0.1.

## 20 WATCH

<a id="-triple-the-bj-8300-listening-to-three-frequencies"></a>

The watches: how many show, whether the radio listens to all of them and which one PTT transmits on. The stock
firmware has only A and B; TEMPRA has a third, **C**, and the radio watches three frequencies at once.

| | |
|:---:|:---:|
| <img src="../imagens/tela-triple-c.png" alt="C in focus" width="360"> | <img src="../imagens/tela-triple-tx-c.png" alt="Transmitting on C" width="360"> |
| **C in focus** (EXIT): it gets the card, transmits and changes channel like A and B | **Transmitting on C** with TX SIDE on C: it comes into focus while PTT is pressed, and goes back on release |

### 20-1 MULTI WATCH

Listening to the watches: when it is on, the radio goes through all of them (A → B, or A → B → C), with the same time
on each, and stops on the one receiving; the top bar shows **DW** with two and **TW** with three. When it is off, only
the one in focus receives.

**Values:** OFF, ON.

### 20-2 RX WAKE

Whether the received signal turns the screen on when it is off. On **OFF**, the screen stays off on RX (the green LED
shows there is a signal) until a key, PTT included, turns it on. With the screen on, it stays on during RX in both
cases, and [BACKLIGHT TIME](#7-1-backlight-time) does not change.

**Values:** OFF, ON. **Factory default:** ON.

### 20-3 TX SIDE

<img src="../imagens/tela-menu-txabc.png" alt="TX SIDE" width="360" align="right">

Which watch the radio's PTT transmits on. On **OFF**, the one in focus; on **A**, **B** or **C**, always that one,
whichever watch is in focus. If the chosen one does not exist (C in DUAL, and B and C in SINGLE), the one in focus
applies. The side keys' PTTB and PTTC take precedence while they are held. Messages sent from the MESSAGES screens and the
[Morse keyer](#11-5-tx-keyer) follow the same side.

- On B or C, the watch comes into focus while PTT is pressed, and everything goes back as it was on release.
- On a channel with no TX, the TX side stays in view with the **NO TX** warning until PTT is released.

**Values:** OFF, A, B, C.

### 20-4 WATCH

How many watches the main screen shows: **SINGLE** (only A, full screen; EXIT does not switch), **DUAL** (A and B) or
**TRIPLE** (A, B and C). What C's strip shows is set by [SHOW C](#7-7-show-c).

**Values:** SINGLE, DUAL, TRIPLE.

## 🔒 What flashing the firmware does not change

- **Channels, settings and calibration** live in a separate chip and are **not touched** when the firmware is flashed.
- The **flashing mode** (`UPDATE`) is read before any modified part, and the build script refuses to write to it.
- **Going back to stock** is just flashing [your radio's original firmware](gravar.en.md#-back-to-stock), the same way.

The images on this page come from the PC preview ([firmware/previa/](../../firmware/previa/)), which runs the same
drawing code that goes into the radio.
