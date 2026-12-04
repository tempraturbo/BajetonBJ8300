# 📻 The radio's features

<p align="center">
  <a href="radio.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

## 📁 A new menu: everything in folders

The stock menu is a queue of more than 50 items. Since V2.7T they sit in folders by topic (**19 in V4.6T**), in
alphabetical order, in a window that shows what is inside each one before you open it.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-menu-pastas.png" alt="The menu folders" width="260"> | <img src="../imagens/tela-menu-itens.png" alt="A folder's items, with the value and scrolling" width="260"> | <img src="../imagens/tela-menu-radio.png" alt="The radio menu in the same window" width="260"> |
| **The folders:** ▲▼ pick one, its items show below, and the dots show which of the 19 is picked | **Inside a folder:** the item under the cursor in a card and its value below, in green; when the list does not fit, the arrows and the bar show there is more | **The radio menu** (FM, AM and SSB) in the same window, in two folders: the band's settings and CH MEMORY ([see below](#-the-am-fm-and-ssb-radio-in-v42t)) |

- **OK** opens the folder and, inside it, **OK** opens the item straight away to change its value,
  with no second OK. Saving or cancelling takes you back to the folder, on the same item. **EXIT**
  goes back to the folders, and again leaves the menu. Every OK that saves a value stores it in the chip
  right away: switching off with the menu open loses nothing.
- **Typing a number** jumps straight there: `3` picks folder 3 and, inside it, `2` goes to item `3-2`.
- **ACTIVE** and **CHANNELS**, in the BANKS folder, are multi-select: each OK saves at once and the list
  stays, and EXIT goes back.
- **VERSION** opens read-only, and EXIT leaves it, like **MEMORY** (since V4.6T), which shows the
  size of the flash and the code room left, the data chip and the RAM.
- **The menu lettering** is a little bigger and more spaced out, and the menu reopens on the last folder
  used.

| Folder | Items |
|---|---|
| 1 APRS (SMS) | CALLSIGN, DECODE, MESSAGES, PATH, SSID, TO |
| 2 AUDIO | DE-EMPHASIS, EQ BASS, EQ TREBLE, EXPANDER, NOISE GATE |
| 3 BANKS | ACTIVE, CHANNELS, NAME |
| 4 CALIBRATION | CRYSTAL FINE, LIGHT PWM, MODEM GAIN, RX GAIN |
| 5 CH MEMORY | CH NAME, DELETE, SAVE |
| 6 CHANNEL | BANDWIDTH, BUSY LOCK, ENCRYPT, RX MODULATION, SCRAMBLE, STEP, TX POWER |
| 7 DISPLAY | BACKLIGHT TIME, BRIGHTNESS, MENU EXIT TIME, POWER-ON MSG, SHOW A, SHOW B, SHOW C |
| 8 DTMF | DTMF CODE, DTMF DELAY, DTMF GROUP, DTMF SIDETONE |
| 9 KEYS | AUTOLOCK, KEY BEEP, PF2, PF2 LONG, PF3, PF3 LONG, QUICK ACCESS |
| 10 MIC | COMPRESSOR, EQ BASS, EQ TREBLE, MIC AGC, MIC GAIN, NOISE REDUCTION |
| 11 MORSE | MESSAGES, SPEED, TONE |
| 12 REPEATER | OFFSET, RPT TAIL CUT, RPT TAIL DELAY, TONE BURST, TX SHIFT |
| 13 SCAN | RESUME TIME, SCAN ADD, SCAN LAMP, SCAN RESUME, STOP BEEP, THRESHOLD |
| 14 SQL | HANG TIME, MODE, NORMAL LEVEL, SNR LEVEL, TAIL CUT, VOICE LEVEL |
| 15 SYSTEM | ALARM MODE, BATTERY SAVE, BLUETOOTH, CABLE SPEED, MEMORY, RESET, VERSION |
| 16 TONES | RX CTCSS, RX DCS, TX CTCSS, TX DCS |
| 17 TOOLS | FLASHLIGHT, NOAA, RADIO, SIGNAL INFO, SPECTRUM, SSTV, WATERFALL |
| 18 TX | ROGER, TX TIMEOUT, VOX, VOX DELAY |
| 19 WATCH | MULTI WATCH, RX WAKE, TX SIDE, WATCH |

### 🆕 What V4.6T brought to the menu

V4.5T had 17 folders. V4.6T has 19, and the numbers of the ones after SCAN changed:

- **SQL**, new: HANG TIME, MODE, NORMAL LEVEL, SNR LEVEL, TAIL CUT, VOICE LEVEL. SNR LEVEL (25% to 70%) and VOICE
  LEVEL (25 to 70 dB) use the SIGNAL INFO numbers.
  - NORMAL LEVEL is the old SQUELCH.
  - MODE picks the squelch: NORMAL, the stock one; SNR, by the signal-to-noise ratio; VOICE, only on speech.
  - HANG TIME keeps the audio open for 0.5 to 3 s after the signal goes.
  - SQUELCH and TAIL CUT leave AUDIO.
- **TX > ROGER** gains CUSTOM 1 to 3 (three melodies from Tempra Link) and SOUND 1 to 3 (up to 3 s of an MP3 or WAV,
  which Tempra Link writes).
- **SCAN** gains:
  - RESUME TIME, from 1 to 15 s, how long until the scan moves on again (5 s is the stock one);
  - SCAN LAMP, which lights the backlight when the scan stops;
  - STOP BEEP, a high beep-beep at that moment.
- **TOOLS**, new:
  - FLASHLIGHT, NOAA and RADIO (since v199): OK does what a side key set that way would (the screen flashlight, which
    EXIT, PF2 or PF3 turn off; NOAA; the AM/FM/SSB radio), going straight from the menu to the function (v200);
  - SIGNAL INFO: the strength, the signal-to-noise ratio, the transmitter's frequency offset, the tone, the adjacent
    channels, TRACK, which corrects the offset by itself, and `#` (SET SQL), which sets THRESHOLD, SNR LEVEL and
    VOICE LEVEL just below the signal on the screen;
  - SPECTRUM: opens the spectrum, which used to open only from a side key set to SPECTRUM;
  - WATERFALL: the waterfall around the frequency, with the spectrum's keys (OK changes the step, `*`
    FM and AM, the digits type the centre) and `#`, which freezes it.;
  - SSTV: decodes SSTV pictures through the microphone, with the sound played next to the radio (until v197, the SSTV
    folder).
- **KEYS > QUICK ACCESS**, new: up to 5 menu folders or TOOLS screens, in the order you pick, one key away.
  - Holding `0` on the main screen opens the list, and so do PF2, PF2 LONG, PF3 and PF3 LONG set to QUICK ACCESS. The
    number, or the arrows and OK, open one; EXIT in a folder it opened goes back to the list, with the cursor on the
    last destination. Without a key, it closes at MENU EXIT TIME, as the menus do (v200).
  - In the item, the 5 slots: picking in a slot what another one has swaps the two.
  - With nothing picked, the list shows a help, and OK goes straight to the slots.
  - Holding `0` used to show the voltage, which stays in the top bar.
- **Each folder has its own icon**, in its title and in the QUICK ACCESS lists.
- **KEYS > PF2, PF2 LONG, PF3 and PF3 LONG** (since v200): the four side keys have the same 10 functions, RADIO, TX POWER,
  SCAN, SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT and QUICK ACCESS.
  - **PTTB**, only on PF2 LONG, and **PTTC**, only on PF3 LONG: with the key held, from the long-press time until release,
    the radio transmits on watch B or C, as with PTT. A quick press does the short function.
  - Without that watch (C in DUAL, and B and C in SINGLE), they transmit as the radio's PTT does. The radio's PTT
    follows `TX SIDE`, with or without them set (since v201).
  - The other long-press functions act once, at the long-press time.

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-quick-access.png" alt="The QUICK ACCESS list" width="260"> | <img src="../imagens/tela-tools.png" alt="The TOOLS folder" width="260"> | <img src="../imagens/tela-menu-pf2.png" alt="PF2 on QUICK ACCESS" width="260"> |
| **The QUICK ACCESS list**, opened by holding `0`: the chosen folders and screens, each with its icon | **The TOOLS folder**, with FLASHLIGHT, NOAA and RADIO (v199), which only the side keys did | **PF2** with the new functions: MONITOR, FLASHLIGHT and QUICK ACCESS, on every side key (v200) |
| <img src="../imagens/tela-signal-info.png" alt="SIGNAL INFO" width="260"> | <img src="../imagens/tela-waterfall.png" alt="WATERFALL" width="260"> | <img src="../imagens/tela-sstv.png" alt="SSTV" width="260"> |
| **SIGNAL INFO:** the strength in dBm and in S, SNR, the transmitter's offset (OFFSET), the tone and the neighbours; `*` turns TRACK on, and `#` is SET SQL | **WATERFALL:** the waterfall around the centre, with the step and FM or AM in the title; `#` freezes it | **SSTV:** the sound played next to the microphone, with the last picture's mode and the microphone level below |

### 🆕 What V3.0T brought to the menu

| | | |
|:---:|:---:|:---:|
| <img src="../imagens/tela-audio.png" alt="The AUDIO folder" width="260"> | <img src="../imagens/tela-eq.png" alt="EQ BASS open" width="260"> | <img src="../imagens/tela-aprs.png" alt="The APRS (SMS) folder" width="260"> |
| **The AUDIO folder:** the receive EQ, EXPANDER, NOISE GATE and DE-EMPHASIS (SQUELCH and TAIL CUT went to the SQL folder in V4.6T) | **EQ BASS open,** at +2 dB: bass from −3 to +4 dB; treble from −1 to +4 dB | **The APRS (SMS) folder** (since V3.2T; the name is from V3.6T): the callsign, DECODE, the MESSAGES screen, PATH, SSID and the destination (TO) |

- **EQ BASS and EQ TREBLE:** in AUDIO they shape what you hear, in MIC what you transmit. DEFAULT is the stock
  setting, which already cuts the receive bass by 1 dB and a little of the transmit treble.
- **EXPANDER:** the compressor's twin, on received audio: below a level, each dB less becomes 2, 3 or 4 (LOW,
  MID, HIGH). It undoes the compression of a station transmitting with a compander and quiets the hiss in the
  pauses.
- **NOISE GATE:** mutes the audio below a level (OFF, LOW, DEFAULT, MID, HIGH, from the one that cuts least to
  the one that cuts most). DEFAULT is the stock setting.
- **DE-EMPHASIS:** ON is the stock setting; OFF makes FM audio much brighter.
- **MORSE:** MESSAGES reads incoming Morse, and its `#` opens the message box (up to 37 characters). SPEED goes from 5 to
  40 wpm, and TONE from 400 to 1200 Hz ([see below](#-the-morse-messages-screen-in-v37t)).
- **CALIBRATION:** LIGHT PWM (the frequency of the PWM that dims the light, to get away from interference),
  MODEM GAIN (the gain of the modem the MESSAGES screen uses) and, since V3.2T, RX GAIN (the receiver gain).

### 📨 The APRS MESSAGES screen in V3.2T

In the APRS (SMS) folder, **MESSAGES** opens the screen where messages come in and go out from.

| | |
|:---:|:---:|
| <img src="../imagens/tela-aprs-rx.png" alt="The MESSAGES screen" width="360"> | <img src="../imagens/tela-aprs-caixa-mensagem.png" alt="The MESSAGE TO SEND box, opened by #" width="360"> |
| **The MESSAGES screen:** the received message in a card, with MORE below it when it does not fit (OK opens it whole), the history below and, at the foot, P (the total of syncs) and the keys | **#** opens the **MESSAGE TO SEND** box over it, with the last message and up to 37 characters; the first key replaces it all. OK sends the message to TO (empty, as a status), and the screen comes back by itself after the transmission |
| <img src="../imagens/tela-aprs-caixa-to.png" alt="The TO box, opened by holding #" width="360"> | <img src="../imagens/tela-aprs-rx-sem-filtro.png" alt="The MESSAGES screen with the FILTER turned off by key 0" width="360"> |
| **Holding #** (0.6 s) opens the **TO** box, with the saved destination. OK saves it, blank included, and goes back | **Key 0** turns off the FILTER, which the screen turns on when it opens (FM, the wide filter, bass at −3 dB, treble at +4 dB and SAVE off): the radio is as the menu leaves it and P restarts, to compare |

- **The return.** The radio only transmits with the menu closed. After sending, and after the automatic ack of
  what arrives for your callsign, the firmware reopens the MESSAGES screen by itself, with no beep, and the
  FILTER stays as it was. A key or PTT in the meantime stops the return.
- **In the box**, EXIT with it empty, or held, cancels and goes back to the screen. Each message gets a new
  number. While you type, APRS reception pauses.
- **Sound.** The screen is silent, with or without a signal; with SQUELCH OFF you hear everything. While sending is on the air, it
  shows only **SENDING**.

### 📻 The Morse MESSAGES screen in V3.7T

In the MORSE folder, **MESSAGES** opens the same screen as APRS, without FILTER and P: incoming Morse becomes text, and the messages are kept.

| | |
|:---:|:---:|
| <img src="../imagens/tela-morse-messages.png" alt="The Morse MESSAGES screen" width="360"> | <img src="../imagens/tela-morse-chegando.png" alt="A message coming in" width="360"> |
| **The MESSAGES screen:** the last message in a card, the history below and, at the foot, the speed read (WPM) and the keys | **Coming in:** the text enters the card word by word, and the previous message moves down to the history |
| <img src="../imagens/tela-morse-caixa.png" alt="The SEND box, opened by #" width="360"> | <img src="../imagens/tela-enviando.png" alt="The SENDING screen" width="360"> |
| **#** opens the **SEND** box, with the last message and up to 37 characters. The first key replaces it all, and OK sends it | **SENDING:** while Morse or APRS is on the air, the screen shows only the word |

- **Sending.** 0.5 s of silent carrier, so the receiver's squelch opens, then KA, the text and AR.
- **Reading** comes from the signal level in the radio chip, because received audio does not reach the processor. On the air, the BJ
  reads up to **15 wpm**, and the best tone is **700 Hz**. The Baofeng UV-17L, with the same screen, reads up to 20 wpm.
- **Sound.** The screen is silent, with or without a signal; with SQUELCH OFF you hear everything.

### 💾 CH MEMORY and BANKS in V3.6T

Both menus come out of the same mould, the same as the Baofeng UV-17L's: lists with only what applies, a confirmation, and
warnings instead of an empty list.

| | |
|:---:|:---:|
| <img src="../imagens/tela-ch-memory-lista.png" alt="The DELETE list" width="360"> | <img src="../imagens/tela-ch-memory-apagar.png" alt="The DELETE? question" width="360"> |
| **The CH MEMORY lists:** DELETE and CH NAME show only saved channels, and SAVE only free numbers, with the channel in use or the nearest one in the middle | **DELETE asks:** OK deletes and the list moves on to the nearest one, to delete several; EXIT backs out |
| <img src="../imagens/tela-banks-canais.png" alt="A bank's channels" width="360"> | <img src="../imagens/tela-aviso-salvar.png" alt="The SAVE CHANNEL FIRST warning" width="360"> |
| **CHANNELS, in BANKS:** after you pick the bank, only the saved channels, with the bank's own in amber and its name in the title | **The warnings:** on a VFO, CH NAME and SCAN ADD show `SAVE CHANNEL FIRST`, and OK leads to SAVE |

- **Cancelling does not save.** SAVE and CH NAME only write on the editor's OK. EXIT with the box empty, or held, goes back to
  the list without saving, and OK on a blank box saves `CH 101`.
- **No empty lists.** In their place comes `NO SAVED CHANNELS`, `MEMORY FULL` or `BANK EMPTY`.
- **The modes.** On a channel, TX SHIFT and OFFSET open with `VFO ONLY`, and in the folder, under the item, `VFO` or `CHANNEL`
  shows.
- **Holding 3** opens the same SAVE, and a typed number goes to the nearest channel in the list.

### 📻 The AM, FM and SSB radio in V4.2T

The AM, FM and SSB radio (LSB, USB and CW) has two modes, like the VFO and the channels of the ham radio: **frequency
mode**, which tunes any frequency, and **memory mode**, which steps only through the saved stations. There are 15
memories per band, each with a name: FM's, AM's and SSB's, which LSB, USB and CW share.

| | |
|:---:|:---:|
| <img src="../imagens/tela-radio.png" alt="The radio in frequency mode" width="360"> | <img src="../imagens/tela-radio-memoria.png" alt="The radio on a memory" width="360"> |
| **Frequency mode:** the `VFO` label and `FREQUENCY MODE` in the card below the frequency | **Memory mode:** the memory's number (`M003`) in a label and its name; with no name, `NO NAME` |
| <img src="../imagens/tela-menu-radio.png" alt="The radio settings folder" width="360"> | <img src="../imagens/tela-menu-radio-memoria.png" alt="The radio's CH MEMORY folder" width="360"> |
| **The menu in two folders:** the settings one, named after the current band (`RADIO FM`, `AM`, `LSB`, `USB` or `CW`), and `CH MEMORY`; the two dots at the bottom show which one is picked | **CH MEMORY:** NAME, DELETE and SAVE. With the cursor on NAME, the name of the memory in use shows below it, without opening it |

- **Switching modes:** on the radio screen, hold **MENU**, the same gesture as VFO/MR on the main screen. It only goes to
  memory mode if the band has one saved. In memory mode, ▲▼ step only through the saved ones, and holding MENU again
  goes back to the frequency.
- **The menu:** MENU, with a short press, opens the two folders. ▲▼ pick one, OK goes in, and EXIT goes back to the
  folders and, from them, to the radio.

| Folder | Items |
|---|---|
| RADIO FM | MODE |
| RADIO AM | MODE, BAND, STEP, LNA |
| RADIO LSB, USB and CW | MODE, STEP, BW, LNA, BFO |
| CH MEMORY | NAME, DELETE, SAVE |

- **SAVE:** the list shows only the band's free memories. OK on one opens the name editor, and the editor's OK stores
  the current frequency there (on SSB, also the bandwidth and the BFO) with the name; with no name, it shows `NO NAME`.
  Cancelling does not save, and with all 15 used `MEMORY FULL` shows.
- **DELETE:** the list shows the saved ones, and the radio asks before deleting; the deleted memory is free again.
- **NAME:** changes a saved memory's name, in the same editor as the channels (up to 12 letters).
- **With no memory saved on the band,** NAME and DELETE show `NO SAVED MEMORIES`.
- **On the PC,** Tempra Link and the CHIRP driver read and write the memories and the names.

## 🔺 TRIPLE: the BJ-8300 listening to three frequencies

The stock firmware has only two sides, A and B, and dual watch (TDR) watches both. Since V2.6T it has a
**third side, C**, and the radio now watches **three frequencies** at once. No BJ-8300 firmware did
this before.

| | |
|:---:|:---:|
| <img src="../imagens/tela-triple-a.png" alt="TRIPLE with A in focus, receiving" width="360"> | <img src="../imagens/tela-triple-c-recebendo.png" alt="TRIPLE with C receiving" width="360"> |
| **A in focus, receiving.** B and C sit in strips below, each with its letter, name and channel | **The watch stopped on C**: its strip turns amber while it receives, with the S in place of the channel |
| <img src="../imagens/tela-triple-c.png" alt="TRIPLE with C in focus" width="360"> | <img src="../imagens/tela-triple-tx-c.png" alt="TRIPLE transmitting on C" width="360"> |
| **C in focus** (A/B key): it gets the card, transmits and changes channel like A and B | **Transmitting on C** with `TX SIDE` on C: it comes into focus while PTT is pressed, with the microphone bar, and goes back on release |

- **The `WATCH` menu** picks how many frequencies the main screen shows: **SINGLE** (side A only,
  full screen: the A/B key does not switch), **DUAL** (the usual A/B) or **TRIPLE**.
- **The watch (`MULTI WATCH`, formerly TDR and, up to v201, TRIPLE WATCH)** goes through all three, A → B → C → A, with the same time
  on each. When it is off, only the one in focus receives. When it is on, the top bar shows **DW** with two
  sides and **TW** with three.
- **The A/B key** goes from A to B, from B to C and from C to A. With C in focus, everything applies
  to it: transmitting, arrows, typing, VFO/MR, STEP, power, tones.
- **C is a full side**, on a VFO or a channel, with the same options as A and B. Its channel is
  picked with C in focus (A/B key), as on the other sides, and what its strip shows (name,
  frequency or channel) is `SHOW C`.
- **`TX SIDE`** (the stock TX-A/B, with C) picks the side PTT transmits on: on OFF, the side in
  focus; on A, B or C, that one, whichever side is in focus. A watch that does not exist (C in
  DUAL, and B and C in SINGLE) stays on the side in focus. Since v201 it also works with
  `MULTI WATCH` off. On a channel with no TX, the TX side stays in view with the warning until PTT
  is released (v203). On C, C
  comes into focus while PTT is pressed, as A and B do, even when it is on neither side; on
  release, everything goes back as it was.
- **`RX WAKE`** (since v204): on ON, as stock, RX turns the screen on when it is off; on OFF, the screen
  stays off on RX (the green LED shows it) until a key, PTT included, turns it on. With the screen on, it
  stays on during RX in both cases, and BACKLIGHT TIME does not change.
- **In CHIRP**, all of this is under **Settings → VFO A/B/C Channel**.

## 📺 The new look

| | |
|:---:|:---:|
| <img src="../imagens/tela-inicio.png" alt="Main screen in the new theme" width="360"> | <img src="../imagens/tela-espectro.png" alt="Spectrum in the new theme" width="360"> |
| **Main screen:** both sides, with A highlighted and receiving at S6 on the S-meter; the top bar shows only what is on (RX, dual watch, noise reduction, noise gate, Bluetooth) | **Spectrum:** the running frequency, the sweep peak in green with the dBm, the bars with the measured column in white and the threshold line in amber |
| <img src="../imagens/tela-radio.png" alt="FM/AM/SSB radio in the new theme" width="360"> | <img src="../imagens/tela-menu.png" alt="Menu in the new theme" width="360"> |
| **Radio** on LSB, changing the BFO: S meter, band, the big frequency, the frequency mode's `VFO` label and the settings in cards | **An open item (BANKS → ACTIVE):** the highlighted side summed up at the top, the folder and the number `3-1`, and the banks that are on in amber |

The images come from the PC preview ([firmware/previa/](../../firmware/previa/)), which runs the same
drawing code that goes into the radio.

## ✨ What changed from the stock V0.12 to V4.6T

### 🆕 New features

| Feature | &#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;Screen&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199;&#8199; |
|---|:---:|
| 📁 **A menu in folders**<ul><li>The menu items sit in **19 folders** by topic, in alphabetical order, in an amber window.</li><li>The window shows each folder's items and, inside it, the value of the item under the cursor, scrolling when the list does not fit.</li><li>**OK** on an item opens it for editing straight away, and saving or cancelling goes back to the folder.</li><li>The radio menu (FM/AM/SSB) uses the same window, in two folders ([see above](#-the-am-fm-and-ssb-radio-in-v42t)).</li></ul> | <img src="../imagens/tela-menu-pastas.png" alt="Folder menu" width="300"> |
| 📨 **APRS**<ul><li>New **APRS (SMS)** folder: CALLSIGN, SSID, PATH (WIDE1-1, WIDE1-1,WIDE2-1 or none), TO, DECODE and the **MESSAGES** screen, where messages come in and go out from ([see above](#-the-aprs-messages-screen-in-v32t)).</li><li>**Sending:** **#** opens the message box (up to 37 characters), with the last one, and OK sends it to TO (empty, a status) in AX.25. **Holding #** opens the TO box. After sending, the screen comes back by itself.</li><li>With no **CALLSIGN** saved, **#** asks for the callsign first, and nothing goes on air without a packet.</li><li>The 1200 bps AFSK is generated in the radio and fed into the microphone input, like a sound-card TNC: APRSdroid and TNCs read it.</li><li>**FILTER:** the screen opens with FM, the wide filter, no scramble or compressor, bass at −3 dB, treble at +4 dB and SAVE off. Key 0 turns it off to compare, and everything goes back to the menu's settings on leaving.</li><li>**Receiving:** the message, position, weather, objects and Mic-E decoded (or as they came, with DECODE OFF), the ack of what arrives for your callsign, a history and the count of syncs (P).</li><li>Receiving uses the radio chip's modem, which only gets a packet that arrives without errors: it catches fewer than a TNC.</li></ul> | <img src="../imagens/tela-aprs-caixa-mensagem.png" alt="The MESSAGES screen with the message box" width="300"> |
| 📻 **Morse**<ul><li>New **MORSE** folder: **MESSAGES**, SPEED (5 to 40 wpm) and TONE (400 to 1200 Hz).</li><li>It goes out in FM through the tone generator, like the roger; PTT or any key stops it.</li><li>The message text editor goes up to 37 characters, on two lines when one is not enough.</li></ul> | <img src="../imagens/tela-morse.png" alt="MORSE SPEED" width="300"> |
| 📻 **Morse MESSAGES screen**<ul><li>**MESSAGES** reads incoming Morse, word by word, and keeps the messages, like the APRS one ([see above](#-the-morse-messages-screen-in-v37t)).</li><li>**#** opens the message box, with the last text, and the first key replaces it all, as in the APRS box.</li><li>Sending takes 0.5 s of silent carrier, so the receiver's squelch opens, with KA at the start and AR at the end. While it is on the air, the screen shows only **SENDING**, for Morse and APRS.</li><li>Both MESSAGES screens stay silent, with or without a signal; with SQUELCH OFF, you hear everything.</li><li>On the air it reads up to 15 wpm, and the best tone is 700 Hz.</li></ul> | <img src="../imagens/tela-morse-messages.png" alt="MORSE MESSAGES" width="300"> |
| 🔦 **PF3 LONG and flashlight screen**<ul><li>New item in the KEYS folder: what holding PF3 does, **MONITOR** (the default) or **FLASHLIGHT**.</li><li>**MONITOR** opens the squelch of the side in focus, with the S-meter reading the signal.</li><li>**FLASHLIGHT**: 1 s of PF3 on the main screen turns the screen all white, at full brightness, with no timeout.</li><li>Only PF3 and EXIT leave it, and the brightness returns to what it was. Other keys do nothing, and PTT transmits without turning it off.</li></ul> | <img src="../imagens/tela-menu-pf3-long.png" alt="PF3 LONG" width="300"> |
| 📤 **SENDING screen**<ul><li>While Morse or APRS is on the air, the screen shows only the word.</li><li>The automatic ack does not show it.</li></ul> | <img src="../imagens/tela-enviando.png" alt="SENDING" width="300"> |
| <a id="eq"></a>🎚️ **EQ**<ul><li>**EQ BASS** and **EQ TREBLE** in the AUDIO folder (what you hear) and in MIC (what you transmit).</li><li>Bass from −3 to +4 dB and treble from −1 to +4 dB, through the radio chip's own equalizer.</li><li>DEFAULT is the stock one. CHIRP sets them too.</li></ul> | <img src="../imagens/tela-eq.png" alt="EQ BASS" width="300"> |
| 📶 **S-meter**<ul><li>Each side's meter became a **24-segment** S-meter: 2 per S from S1 to S9 and 1 per 10 dB above, up to S9+60.</li><li>The S written next to it: green up to S3, yellow up to S8 and red from S9 up.</li><li>S1 starts at each band's hiss, by the factory calibration, and it reads 4 times a second.</li><li>In SINGLE, in DUAL (on the compact side too) and in TRIPLE (on the receiving strip, in place of the channel).</li><li>While transmitting it shows the microphone level, with MIC.</li></ul> | <img src="../imagens/tela-barra-s.png" alt="S-meter" width="300"> |
| 🔊 **AUDIO folder**<ul><li>**EXPANDER** (OFF, LOW, MID, HIGH): the received audio expander, which the chip has and the factory left off.</li><li>**NOISE GATE** (OFF, LOW, DEFAULT, MID, HIGH): mutes the audio below a level; DEFAULT is the stock one.</li><li>**DE-EMPHASIS**: ON, the stock one, or OFF.</li><li>With SQUELCH, TAIL CUT and the EQ.</li></ul> | <img src="../imagens/tela-audio.png" alt="AUDIO folder" width="300"> |
| 🔺 **WATCH: SINGLE, DUAL and TRIPLE**<ul><li>New menu item.</li><li>**SINGLE** shows only side A, full screen (the A/B key does not switch): the frequency in large type, a wide bar and, with an offset, the transmit frequency below (the watch stays off).</li><li>**DUAL** is the usual A/B.</li><li>**TRIPLE** adds a third side, C, and the watch goes through all three ([see above](#-triple-the-bj-8300-listening-to-three-frequencies)).</li><li>With the watch on, the **MULTI WATCH** item, the top bar shows **DW** with two sides and **TW** with three.</li></ul> | <img src="../imagens/tela-single.png" alt="SINGLE" width="300"> |
| 📡 **Side C**<ul><li>A full side, on a VFO or a channel, with the same options as A and B.</li><li>The A/B key goes A → B → C → A, and with C in focus it transmits and changes like the others, channel included.</li><li>New menu item: `SHOW C` (how its strip shows: name, frequency or channel).</li></ul> | <img src="../imagens/tela-triple-c.png" alt="C in focus" width="300"> |
| 📤 **TX SIDE**<ul><li>The stock `TX-A/B` (which side PTT transmits on with the watch on) becomes `TX SIDE`: OFF, A, B and C.</li><li>Since v201 it also works with the watch off, and a watch that does not exist stays on the side in focus.</li><li>In TRIPLE, on C, C comes into focus while PTT is pressed, as A and B do, even though it is outside the two sides.</li><li>On release everything goes back as it was, saving nothing.</li></ul> | <img src="../imagens/tela-menu-txabc.png" alt="TX SIDE" width="300"> |
| 🎙️ **MIC folder**<ul><li>**MIC GAIN** with **HIGH** (31), **MID** (25), **LOW** (19) and **DEFAULT**, the radio's own calibration, in value order among them.</li><li>TX audio **COMPRESSOR** (OFF, LOW, MID and HIGH: 1.33:1, 2:1 and 4:1), which the chip has and the factory left off.</li><li>**MIC AGC**: ON, the stock one, or OFF.</li><li>**NOISE REDUCTION** with levels: OFF, LOW, MID, DEFAULT and HIGH; DEFAULT is the stock ON.</li><li>The transmit EQ.</li></ul> | <img src="../imagens/tela-menu-mic.png" alt="MIC folder" width="300"> |
| 🎯 **CALIBRATION folder**<ul><li>**CRYSTAL FINE**: crystal fine tuning, from −2000 to +2000 Hz at 435.5 MHz, in 10 Hz steps, proportional to the frequency and added to the factory calibration.</li><li>**LIGHT PWM**: the frequency of the PWM that dims the light (240 Hz to 25 kHz), to take the interference away from a receiver held nearby.</li><li>**MODEM GAIN**: the gain of the modem the MESSAGES screen uses.</li><li>**RX GAIN**: the receiver's five AGC steps, at **DEFAULT** (the stock ones: −2, −17, −40, −57 and −71 dB, from the weakest signal to the strongest) or **MAX** (0, −6, −15, −30 and −50 dB), with more gain on every step; the top one is already the chip's maximum.</li></ul> | <img src="../imagens/tela-calibration.png" alt="CALIBRATION folder" width="300"> |
| 🔆 **BRIGHTNESS**<ul><li>In the DISPLAY folder: the screen light at 100% (the stock one), 60%, 35%, 20% or 10%, by PWM.</li><li>At 100% and with the light off the pin stays as stock, with no PWM.</li></ul> | <img src="../imagens/tela-brilho.png" alt="BRIGHTNESS" width="300"> |
| 📡 **Who is receiving, with the menu open**<ul><li>Receiving with the menu open, the top bar shows, in an amber box, the side's letter (A, B or C) and its name, frequency or channel, as its MDF asks.</li><li>The box goes away when the signal ends.</li></ul> | <img src="../imagens/tela-menu-recebendo.png" alt="Who is receiving in the menu" width="300"> |
| 🏷️ **TX tone label**<ul><li>While transmitting, the label shows the TX tone in red, CT or DCS.</li><li>With no TX tone it disappears, even with a tone on RX.</li></ul> | <img src="../imagens/tela-tom-tx.png" alt="CT in red, transmitting" width="300"> |
| ✈️ **AIR label**<ul><li>From 108 to 135.99999 MHz, next to AM.</li></ul> | <img src="../imagens/tela-air.png" alt="The AIR label" width="300"> |
| 🎚️ **MIC GAIN with DEFAULT**<ul><li>**DEFAULT** is the radio's own factory calibration.</li><li>It goes in value order among the levels, on the radio and in CHIRP: on the test radio, HIGH 31, DEFAULT 30, MID 25 and LOW 19.</li></ul> | <img src="../imagens/tela-menu-mic-gain.png" alt="MIC GAIN with DEFAULT" width="300"> |
| 🆔 **CALLSIGN before sending**<ul><li>With no callsign saved, the MESSAGES screen's **#** opens CALLSIGN in the same box.</li><li>Once saved, it opens the message box.</li><li>Nothing goes on air without a packet.</li></ul> | <img src="../imagens/tela-aprs-caixa-callsign.png" alt="The CALLSIGN box" width="300"> |
| 💾 **SAVE that asks for the name**<ul><li>After saving to a channel, the name editor opens empty.</li><li>The side stays on the saved channel, also coming from the VFO.</li></ul> | <img src="../imagens/tela-save-nome.png" alt="The name editor after SAVE" width="300"> |
| 🔋 **90% PA cap**<ul><li>No bias of the power amplifier goes above 229, 90% of 255, at every power.</li><li>On the test radio only VHF and UHF H change. It caps the bias, not the watts.</li></ul> | |
| 🚫 **NO TX**<ul><li>A channel saved with no TX frequency (the way CHIRP saves a listen-only channel) shows NO TX in red.</li><li>In SINGLE, in place of the TX line; in DUAL and TRIPLE, on the labels.</li></ul> | <img src="../imagens/tela-sem-tx.png" alt="NO TX" width="300"> |
| ⌨️ **Text editor**<ul><li>In BANKS NAME, CH NAME, the Morse message and the APRS boxes.</li><li>**Holding EXIT** (0.6 s) leaves without saving.</li><li>**Key 0** starts at the space and brings `- / = + @ ( ) * #`, which no key reached, for the SSID and the messages.</li><li>Messages go up to 37 characters, on two lines.</li></ul> | <img src="../imagens/tela-editor.png" alt="Message editor" width="300"> |
| 🖥️ **A new screen across the radio**<ul><li>Every screen was redrawn ([see above](#-the-new-look)).</li><li>The main one: the side in focus in a card with the big frequency and the S-meter, coloured power, modulation and tone labels, and a top bar with only what is on.</li><li>The menus and the name editor, the FM/AM/SSB radio, QT scan, DTMF, the spectrum and the voltage at power-up.</li></ul> | <img src="../imagens/tela-inicio.png" alt="Main screen" width="300"> |
| 💾 **CH MEMORY**<ul><li>The folder for saving and naming channels: **SAVE**, **DELETE** and **CH NAME**, with lists of only what applies ([see above](#-ch-memory-and-banks-in-v36t)).</li><li>**DELETE** asks before deleting, and cancelling does not save.</li><li>A warning instead of an empty list.</li></ul> | <img src="../imagens/tela-ch-memory-lista.png" alt="The DELETE list" width="300"> |
| 📻 **AM, FM and SSB radio memories**<ul><li>15 per band, with names, like the channels: **SAVE**, **DELETE** and **NAME** in the radio menu's **CH MEMORY** folder ([see above](#-the-am-fm-and-ssb-radio-in-v42t)).</li><li>The radio menu in two folders: the band's settings and CH MEMORY.</li><li>On the screen, the `VFO` label with `FREQUENCY MODE` in frequency mode, and the number and the name in memory mode. **MENU held** switches between them.</li></ul> | <img src="../imagens/tela-radio-memoria.png" alt="A radio memory" width="300"> |
| ⚠️ **Mode warnings**<ul><li>TX SHIFT and OFFSET on a channel open with `VFO ONLY`.</li><li>SCAN ADD and CH NAME on a VFO show `SAVE CHANNEL FIRST`, and OK leads to SAVE.</li><li>On stock, one gave only the error beep and the other did nothing.</li></ul> | <img src="../imagens/tela-aviso-vfo.png" alt="The VFO ONLY warning" width="300"> |
| 🗂️ **16 channel banks**<ul><li>Each bank has a **12-character name**, and a channel can be in **as many banks as you like**.</li><li>You can turn **several banks on at once**: up/down and scanning then see only the channels of the banks that are on.</li><li>With none on, the radio works as stock.</li><li>New **BANKS** folder, with `ACTIVE`, `CHANNELS` and `NAME` ([how to use](#using-banks-on-the-radio)).</li></ul> | <img src="../imagens/tela-menu.png" alt="BANKS, the ACTIVE item" width="300"> |
| 🏷️ **Each watch's banks** (since V4.4T)<ul><li>A, B and C each have their own banks on: **ACTIVE** turns on and off the ones of the watch in evidence, and up/down and the scan on it only see their channels ([how to use](#using-banks-on-the-radio)).</li><li>The label row shows the ones of the watch in evidence, right after the power, in cyan: `BK03` with one bank, `BK+` with more than one, `ALL` with no bank or with every bank that has channels.</li><li>On the VFO, which goes through no bank, the label does not show.</li></ul> | <img src="../imagens/tela-banco-da-vigia.png" alt="The BK03 label of the watch's banks" width="300"> |
| 🔐 **Scramble with 8 frequencies**<ul><li>`SCRAMBLE` goes from OFF/ON to **OFF and 2700 to 3400 Hz, in 100 Hz steps**, in ascending order.</li><li>**3400 Hz** is the stock ON (talks to other BJ-8300s).</li><li>The **Baofeng UV-17L's modes 1, 2 and 3** each land on one of these frequencies. Tested with all three modes.</li></ul> | <img src="../imagens/tela-scramble.png" alt="SCRAMBLE" width="300"> |
| 🔔 **Roger BEEP 2 and COIN**<ul><li>`ROGER` gets two options: OFF, BEEP 1 (the stock one), **BEEP 2**, **COIN** and TONE1200.</li><li>**BEEP 2**: four tones (1125, 1857, 1359 and 931 Hz), ~0.4 s in all.</li><li>**COIN**: the coin.</li></ul> | <img src="../imagens/tela-roger.png" alt="ROGER" width="300"> |
| <a id="roger-custom"></a>🎵 **ROGER CUSTOM**<ul><li>`ROGER` gets **CUSTOM**: up to 32 notes, 300 to 3000 Hz, up to 3 s, composed in the Tempra Link (the piano, the timeline and MIDI and sound import).</li><li>The notes go to the radio through Tempra Link; CHIRP only picks CUSTOM.</li><li>Like the Baofeng UV-17L's.</li></ul> | <img src="../imagens/tela-roger-custom.png" alt="ROGER CUSTOM" width="300"> |
| 🔎 **Faster scan and THRESHOLD**<ul><li>The scan (SCAN, on channels and on the VFO) goes from 3 to 5 channels a second to **one channel every 60 ms**, like the Baofeng UV-17L's, and stops on the signal with the same stock confirmations.</li><li>While scanning channels, the number follows the visited channel, and short `*` also stops the scan, like short `#`.</li><li>**THRESHOLD** in the SCAN folder, **S1 to S9**: while scanning, a channel that opens the squelch below the chosen S is skipped. S1 is as stock.</li></ul> | <img src="../imagens/tela-threshold.png" alt="THRESHOLD" width="300"> |
| 🔎 **The tone found by QT scan** (since V4.5T)<ul><li>Once the tone is found, QT scan (EXIT held) shows it in the state card, in amber, in the new screen's style: `136.5` for CTCSS, `D023N` for DCS.</li><li>A DCS not in the table shows in hexadecimal, and `NONE` when there is no tone.</li><li>Up to V4.4T, the tone came out in white where the old screen's state was, and the bottom half of `SCANNING` was left behind.</li></ul> | <img src="../imagens/tela-scanqt-tom.png" alt="The tone 136.5 found by QT scan" width="300"> |
| 🧰 **The TOOLS folder** (since V4.6T)<ul><li>The tools in one place: **FLASHLIGHT**, **NOAA**, **RADIO**, **SIGNAL INFO**, **SPECTRUM**, **SSTV** and **WATERFALL**.</li><li>OK goes straight to the function, without passing through the groups or the watch screen.</li><li>SPECTRUM, NOAA, RADIO and the flashlight used to open only from a side key.</li></ul> | <img src="../imagens/tela-tools.png" alt="The TOOLS folder" width="300"> |
| 📶 **SIGNAL INFO and TRACK** (since V4.6T)<ul><li>RSSI in dBm and in S, SNR, the transmitter's offset from the AFC (OFFSET), the audio tone, the audio level, the adjacent channels, the noise and the glitches.</li><li>**OK** freezes it; **`*`** turns on **TRACK**, which retunes RX until the offset is gone (an off-frequency transmitter, or a satellite's Doppler, up to ±15 kHz), without changing the channel or TX.</li><li>**`#` (SET SQL)** sets THRESHOLD, SNR LEVEL and VOICE LEVEL one step below the signal on the screen.</li></ul> | <img src="../imagens/tela-signal-info.png" alt="SIGNAL INFO" width="300"> |
| 🌊 **WATERFALL** (since V4.6T)<ul><li>The waterfall around the frequency, coloured by strength, with the centre in large type and the start and end of the window on the sides.</li><li>**OK** changes the step (6.25 to 25 kHz), **`*`** FM and AM, the digits type the centre and **`#`** freezes it.</li><li>The step and FM or AM are kept for next time.</li></ul> | <img src="../imagens/tela-waterfall.png" alt="WATERFALL" width="300"> |
| 🖼️ **SSTV through the microphone** (since V4.6T)<ul><li>Decodes SSTV pictures played next to the radio (by a phone or another radio), through the microphone: 13 modes, Martin, Scottie, Robot 36 and PD.</li><li>The sound the radio receives does not reach the decoder (a limit of the board), so it comes from outside; **`#`** opens the help.</li></ul> | <img src="../imagens/tela-sstv.png" alt="SSTV" width="300"> |
| ⚡ **QUICK ACCESS** (since V4.6T)<ul><li>Up to 5 menu folders or TOOLS screens, in the order picked in **KEYS > QUICK ACCESS**.</li><li>It opens by holding **`0`** or from a side key set to QUICK ACCESS; EXIT in a folder it opened goes back to the list, and without a key it closes at MENU EXIT TIME.</li><li>Each folder got an icon, in its title and in the list.</li></ul> | <img src="../imagens/tela-quick-access.png" alt="QUICK ACCESS" width="300"> |
| 🔇 **The SQL and SCAN folders** (since V4.6T)<ul><li>**MODE** picks the squelch: **NORMAL** (the stock one), **SNR** (by the chip's signal-to-noise ratio) or **VOICE** (only opens on speech).</li><li>**SNR LEVEL** and **VOICE LEVEL** use the SIGNAL INFO numbers; **HANG TIME** keeps the audio open 0.5 to 3 s after the signal; NORMAL LEVEL (the SQUELCH) and TAIL CUT came from AUDIO.</li><li>In SCAN: **RESUME TIME** (1 to 15 s), **SCAN LAMP** and the stop **STOP BEEP**.</li></ul> |  |
| 🔊 **ROGER with melodies and sounds** (since V4.6T)<ul><li>ROGER gets **CUSTOM 1 to 3**, three melodies composed in Tempra Link, and **SOUND 1 to 3**, up to 3 s of an **MP3 or WAV** that Tempra Link converts and writes.</li><li>The sound plays at the end of TX, and pressing PTT again cuts it.</li></ul> | <img src="../imagens/tela-roger.png" alt="ROGER" width="300"> |
| 🎛️ **Side keys with every function, PTTB and PTTC** (since V4.6T)<ul><li>PF2, PF2 LONG, PF3 and PF3 LONG have the same 10 functions: RADIO, TX POWER, SCAN, SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT and QUICK ACCESS.</li><li>**PTTB** (on PF2 LONG) and **PTTC** (on PF3 LONG) transmit on watch B or C while the key is held; a quick press does the short function.</li></ul> | <img src="../imagens/tela-menu-pf2.png" alt="PF2" width="300"> |
| 💾 **SYSTEM > MEMORY and the logo over the cable** (since V4.6T)<ul><li>MEMORY shows the size of the flash and the code room left, the data chip and its free space, and the RAM.</li><li>The boot logo is now written over the cable: Tempra Link writes it and checks by reading it back.</li><li>The new code lives in a file of its own in the flash, with room to grow up to 212 KB.</li></ul> | <img src="../imagens/tela-memory.png" alt="SYSTEM > MEMORY" width="300"> |
| 🕹️ **Remote control**<ul><li>Over the cable, Tempra Link shows the radio's screen live, drawn on the PC with the same code as the firmware's screen, and sends the keys, with the long press, and PTT.</li><li>Over Bluetooth, the same, with a slower screen, paused while PTT is held. The screen over Bluetooth came in V4.3T: up to V4.2T, the radio lost the end of each one.</li><li>The radio's screen can stay off with the remote on, to save the battery; a key on the radio turns it on.</li><li>If the PC stops sending for 1 s, the radio releases the key and PTT by itself ([the manual](tempra-link.en.md#10-remote-control)).</li></ul> | <img src="../imagens/tempralink-remoto-en.png" alt="The remote control in Tempra Link" width="300"> |
| 💻 **Tempra Link**<ul><li>This firmware's Windows program, with nothing to install.</li><li>It reads, edits and writes the 960 channels, the 16 banks, the AM/FM/SSB radio memories, the menu settings, the texts, DTMF and ROGER CUSTOM, and keeps a backup of every reading.</li><li>It flashes the firmware over the cable, checking the file first, and downloads the right version from GitHub by itself.</li><li>[The manual, with the screens](tempra-link.en.md).</li></ul> | <img src="../imagens/tempralink-canais-en.png" alt="Tempra Link" width="300"> |
| <a id="spectrum"></a>📊 **Spectrum**<ul><li>**320 and 640 points** on top of the stock 160, and a **10 kHz step**.</li><li>**Peak hold**: the bar goes up at once and comes down slowly.</li><li>The measured column in white, the running frequency at the top and each sweep's peak frequency in green, with the dBm.</li><li>The light stays on while it is on screen.</li></ul> | <img src="../imagens/tela-espectro.png" alt="Spectrum" width="300"> |
| 🔌 **Dedicated CHIRP driver**<ul><li>Reads and writes the banks (**Banks** tab), the names, the new roger and scramble, WATCH, VFO C, the MIC folder, CRYSTAL FINE, BRIGHTNESS, LIGHT PWM, MODEM GAIN, the AUDIO folder, the EQ, the **APRS (SMS)** folder, the **Morse** folder, DECODE, PF3 LONG, THRESHOLD and ROGER CUSTOM (the notes, only Tempra Link writes).</li><li>All in a single cable session; it is listed under **Bajeton**.</li><li>It refuses to write to a radio running the stock firmware or a TEMPRA of another version ([how to use](chirp.en.md#-how-to-use-chirp-with-this-firmware)).</li></ul> | |
| 🧰 **Extended cable command**<ul><li>Reads the whole data chip (24-bit address).</li><li>Writes only to the new firmware's areas: the banks, WATCH, VFO C, Morse, APRS and ROGER CUSTOM.</li><li>Reading `0x3F0000` answers the firmware version (`TEMPRA V4.2T`).</li><li>The serial port at 460800 baud.</li><li>It is what Tempra Link and the CHIRP driver use.</li></ul> | |

### 🖥️ The new screen, screen by screen

Since V2.0T, **every** stock firmware screen gives way to a dark green theme, with coloured labels and
a font of its own:

| Screen | What changed |
|---|---|
| **Main** (both sides) | The side in focus sits in a **green-bordered card**, with the name, the channel, the **big frequency** (the last two digits small) and the **S-meter** with the S written next to it. The other side is compact, in a thin strip, also with the bar and the S. Coloured labels: power (**H** red, **M** amber, **L** green), FM/AM, tone (CT/DCS), narrow band, offset, scramble, zone, NO TX and the watch's banks (`BK03`, `BK+` or `ALL`, in cyan, only on a channel) |
| **Main in SINGLE** | Only side A, from the bar to the foot of the screen: the frequency even bigger, the labels, the wide S-meter and, with an offset, the transmit frequency below |
| **Main in TRIPLE** | The side in focus in the card and the other two in strips, in A, B, C order, each with its letter, text and channel (or `VFO`). The strip receiving turns amber, with the S in place of the channel ([see above](#-triple-the-bj-8300-listening-to-three-frequencies)) |
| **Top bar** | Shows **only what is on**: RX and TX in a label with a dot (green on RX, red on TX), the watch when on (DW in DUAL, TW in TRIPLE), VOX, MO, the microphone noise reduction (NR) and the RX noise gate (NG), in the usual colour on DEFAULT and green, yellow and red on LOW, MID and HIGH, DTMF ST, Bluetooth and the lock; the **voltage in volts** and the battery, which gets a red outline and blinks when low. With the menu open, receiving, who is receiving in an amber box in place of the icons |
| **Transmitting** | The big line switches to the transmit frequency, and the bar shows the **microphone level**, in red, with MIC; the power stays on the H/M/L label |
| **Typing** | The frequency goes in its place, over the `---.---` mask; the channel, in the channel label |
| **DTMF** (`#` key) | An amber box in place of the card of the side in use, with the digits |
| **Menus** | The folders and the items in an **amber window** ([see above](#-a-new-menu-everything-in-folders)). The open item: the folder and the number (`12-2`) in a green label and the title; three options, the one under the cursor in a card and the **saved value marked with a green dot**; while changing the value, the card gets the green border and the arrows, with no blinking. At the top, the side in focus summed up. All in the menu lettering, a little bigger than the medium one |
| **Text editor** (BANKS NAME, CH NAME, the Morse message and the APRS boxes) | The text in a card, in large type when it fits and on two lines for the messages, with an amber cursor, how many characters out of how many and the mode (`ABC` or `123`, switched with `#`) in an amber label |
| **APRS MESSAGES** | The FILTER (dim when key 0 turns it off) and the page at the top, the decoded message or packet in a card, with MORE in red below it when it does not fit, the history below, and at the foot P (the total of syncs) and the keys: `#` MSG, held `#` TO, `0` FLT (the FILTER), OK OPEN, `*` OFF (turns the screen off) and held EXIT CLR (clears the history). The `#` boxes open over the bottom half, in an amber border, with the title (MESSAGE TO SEND or TO), the mode (`ABC` or `123`) and how many characters out of how many, and the screen stays behind them |
| **Morse MESSAGES** | The same screen as APRS, without FILTER and P: the text arrives in the card, word by word, and the foot shows the speed read (WPM). `#` opens the **SEND** box over it |
| **SENDING** | Only the word in red, in the middle of the screen, while Morse or APRS is on the air |
| **Banks** (ACTIVE and CHANNELS, in the BANKS folder) | The banks that are on, and the open bank's channels, in **amber**, with the bank's name in the title |
| **FM/AM/SSB radio** | A 9-step S meter, the band in a label, the **big frequency** with its unit, a card with the memory's number and name (with no name, `NO NAME`, instead of `Unknow`) or, in frequency mode, the `VFO` label and `FREQUENCY MODE`, and **STEP, BW, LNA and BFO in four cards**, the one being changed in amber. `SEEK...` and the start-up wait (`RADIO STARTING...`) are in the new theme too, and its menu is in two folders, in the menu window |
| **Spectrum** | The running frequency in large type, points and step in labels, the **sweep peak in green** with the dBm, the graph in a gridded panel, the measured column in white, the **dashed amber threshold line** and the window's edges below |
| **QT scan** (EXIT held) | The title, what it looks for (CTCSS / DCS) and the state: SCANNING in a green card, STOP in amber and, since V4.5T, the tone found in the same card, in amber (`136.5` for CTCSS, `D023N` for DCS) |
| **SIGNAL INFO** (TOOLS) | The title and the squelch state, and a line per measure: RSSI in dBm and the S, SNR in a bar, OFFSET, TONE, AUDIO in a bar and in dB, the neighbours (DN and UP), NOISE and GLITCH; the footer with HOLD, TRACK and SET SQL |
| **WATERFALL** (TOOLS) | The centre in large type with the start and end of the window, FM or AM and the step in the title, and the waterfall coloured by strength |
| **SSTV** (TOOLS) | The state in the title, the last picture's mode, the incoming tone and the microphone level; the picture, scaled to the screen, shows as it comes in |
| **QUICK ACCESS** (holding `0`) | The list of the up to 5 chosen folders and screens, each with its icon, in the amber folder window |
| **MEMORY** (SYSTEM) | Three lines, like VERSION's: the flash and the code room left, the data chip and its free space, and the RAM |
| **Voltage** | At power-up (with the power-on message set to voltage) and holding `0` on the main screen, the voltage shows in a card, in volts. Since V4.6T, holding `0` opens QUICK ACCESS, and the voltage stays in the top bar |

### ⚡ Improvements

| What | Detail |
|---|---|
| 💾 **Every setting saved on OK** | The factory only saved the settings when the menu closed. Now each OK that confirms a value stores it in the chip right away, and switching off with the menu open loses nothing |
| 🚀 **Spectrum twice as fast** | 160 points in ≈ 2.5 s. Stopped on a signal it found, the down arrow carries on sweeping, and the up arrow raises the threshold line; on entering the spectrum, the line goes back to the stock default |
| 🟩 **The side in focus stands out** | The active side sits in a green-bordered card, with the big frequency and the S-meter; the other one is compact |
| 📻 **FM/AM/SSB radio** | Switching modulation became ~2.5 s faster, and the saved settings (step, bandwidth, LNA, BFO and the memories) are checked on entry and on each switch: a value outside the menu limits goes back to the default |
| ↕️ **Menu arrows swapped** | The up arrow now moves up the list, instead of stepping the value |
| 🔤 **English texts revised** | 25 strings fixed and made consistent (e.g. `VOICEPRI` → `ENCRYPT`), `TDR` became `TRIPLE WATCH`, because with TRIPLE the watch is triple (since v202, `MULTI WATCH`), and `TX-A/B` became `TX SIDE`. The `VERSION` menu shows `Firmware: V4.6T` |
| 🏷️ **Clear menu names** | The short stock names became names that say what the item does, the same as the Baofeng UV-17L's: `SQL` is `SQUELCH`, `STE` is `TAIL CUT`, `BCL` is `BUSY LOCK`, `TXP` is `TX POWER`, `W/N` is `BANDWIDTH`, `TOT` is `TX TIMEOUT` and `MDF-A` is `SHOW A`, among others. The [folder table](#-a-new-menu-everything-in-folders) has them all, and [section 35](../reverse-engineering.md#35-the-menu-names-since-v141) lists each old name |
| 📶 **Bluetooth during TX** | The stock firmware turns Bluetooth off on every PTT, and the phone lost the remote control. With a link open, it now stays on; with no link, it is as stock |
| 📶 **Bluetooth name** | The radio shows up as **BJ8300-TEMPRA**, in place of the stock walkie-talkie, and Tempra Link on the PC and on the phone look only for that name (since V4.3T) |
| 🔌 **The cable speed in the menu**<ul><li>In **SYSTEM > CABLE SPEED**, since V4.3T: **57600** (the default, the stock one), **115200** or **460800**.</li><li>Picking another one saves and restarts the radio; if the cable stops talking, go back to the last one that worked.</li><li>From V4.0T to V4.2T the cable always ran at 460800, and with some cables neither Tempra Link nor CHIRP could talk to the radio ([issues #1 and #3](https://github.com/tempraturbo/BajetonBJ8300/issues/1)).</li><li>Tempra Link and the CHIRP driver find the speed by themselves, and Tempra Link shows it in the corner of the window.</li></ul> | <img src="../imagens/tela-cable-speed.png" alt="SYSTEM > CABLE SPEED" width="300"> |
| 👁️ **MULTI WATCH, TX SIDE and RX WAKE** (since V4.6T)<ul><li>TRIPLE WATCH became **MULTI WATCH**, because it turns the watch on in DUAL and in TRIPLE.</li><li>**TX SIDE** also works with the watch off, and the radio's PTT follows it with PTTB and PTTC on the side keys; a watch that does not exist stays on the side in focus.</li><li>**RX WAKE** on OFF: RX does not turn the screen on when it is off, only a key or PTT does.</li><li>On a channel with no TX, the TX side stays in view with the warning until PTT is released.</li></ul> | <img src="../imagens/tela-menu-txabc.png" alt="TX SIDE" width="300"> |

### 🐞 Fixes

| V0.12 problem | In V4.6T |
|---|---|
| Opening the menu, the screen flashed black with a white line across before the menu | The menu shows straight away |
| Menu settings only reached the chip when the menu closed: switched off with it open, whatever had changed was lost | Every OK saves right away |
| The signal meter had 5 steps and was already full on a weak signal (between −117 and −96 dBm) | The S-meter, from the hiss (S1) to S9+60 |
| With the menu open, while receiving, the side in focus showed on top of the window in the old layout (and C came out as B) | It no longer does; the top bar shows who is receiving |
| During a scan, the signal bar froze on the last channel found, and the channel number did not match the name | The screen follows each channel of the scan |
| At power-up with the voltage, and holding `0`, the text `   Voltage` had the voltage written over it, and the "ge" was lost | The whole of `VOLTAGE`, with the voltage in a card |
| A channel name saved by CHIRP opened in the editor with `?` at the end and `12/12`: the editor counted the padding bytes | The editor counts only the letters, as the screen already showed |
| On the radio, a station with no name showed as `Unknow` | `NO NAME` on an unnamed memory, and `VFO` with `FREQUENCY MODE` in frequency mode |
| MO (PF3 held), with a carrier on the other watch side, opened that side, and the meter flashed full | It always opens the side in focus, and the S-meter starts empty and reads the signal |

### ➖ Removed

| What | Why |
|---|---|
| The `ZONE` and `Zone Or Channel` menu items | The banks do the zones' job, with more freedom. The zone function is still in the firmware, and the CHIRP driver always writes **Full Channel**, so the radio never gets stuck in zone mode |
| The voices and the `VOICE` item | On request: the radio no longer speaks numbers and modes, and their space holds part of the new code |
| The Chinese language and the `LANGUAGE` item | The new screen only has Latin letters; the radio is always in English |
| The `CH-C` item | C became a full side: its channel is picked with the A/B key, as on A and B. CHIRP still writes it |
| Lower case (`abc`) in the name editor | The font only has capitals: `ABC` and `123` remain |

### 🔒 What does not change

- **Channels, settings and calibration** live in a separate chip and are **not touched** when the
  firmware is flashed.
- The **flashing mode** (`UPDATE`) is read before any modified code, and the build script refuses
  to write to it.
- **Going back to stock** is just flashing the [original firmware](../../firmware/original/), the same
  way.

## Using banks on the radio

In the menu, the **BANKS** folder has three items:

| Item | What it does |
|---|---|
| **ACTIVE** | The list of the 16 banks, like `01 - REPEATERS`, with the ones that are on in amber. **OK turns a bank on or off** at once, and the list stays, to change several. A bank with no channels does not turn on: `BANK EMPTY` shows. In the folder, under the item, `2 ON` or `ALL CHANNELS`. Since V4.4T it applies to the **watch in evidence** (A, B or C): each one has its own |
| **CHANNELS** | First you pick the bank; then come only the saved channels, like `102 - PIGAO 3`, starting from the one in use, with the bank's own in amber. **OK adds and removes** at once. EXIT goes back to the banks, and again to the folder. With no saved channel, `NO SAVED CHANNELS` |
| **NAME** | The bank list opens the editor (12 characters), empty if the bank has no name. OK saves; blank, the bank goes back to its stock name, like `BANK 01`; cancelling does not save |

Behaviour details:

- **Each watch with its own banks** (V4.4T): ACTIVE turns on and off the banks of the watch in evidence (A, B or C,
  which the A/B key brings into evidence), and up/down and the scan on it only see their channels. To turn a bank on in
  several, turn it on in each one. The label row of the side in evidence, with it on a channel, always shows its watch's
  banks, in a cyan label right after the power: `BK03` with one bank, `BK+` with more than one, `ALL` with no bank on
  or with every bank that has channels on. On the VFO, which goes through no bank, it does not show. A header
  written before V4.4T applies to all three.
- A bank with **no stored channel** does not turn on, and deleting the last visible channel rebuilds the
  filter: with nothing to show, the radio shows them all.
- Marking or unmarking a channel **takes effect at once**, no restart.
- Writing banks **over the cable** (CHIRP) needs a power cycle: the filter is built at boot.
- The bank state is stored in the data chip and **survives power-off**.
- Rewriting channels with CHIRP or the CPS **does not erase any bank**: the banks live in the data
  chip (0xC1000 onwards), outside the channel area.

The main screen looks the same: numbering stays **absolute, 1 to 960** (channel 500 is still 500,
not "the 3rd in the bank") and the active bank's name is not shown there. What changes is only what
**up/down and scan can see** — with a bank on, they jump straight from one marked channel to the
next.
