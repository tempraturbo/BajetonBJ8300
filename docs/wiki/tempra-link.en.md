# Tempra Link for Windows: the manual

<p align="center">
  <a href="tempra-link.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

**Tempra Link** is the Windows program for the TEMPRA firmware of the **Bajeton BJ-8300**, the **Bajeton BJ-7800** and the
**KSUN HF123D**. Over the programming cable, it reads, edits and writes the radio's channels, banks, AM/FM/SSB radio memories and
settings, keeps backups, works as a **remote control**, with the radio's screen live on the PC, and **flashes the firmware itself**.
Over Bluetooth, it shows and sends the Morse and APRS **messages**. It is a single `.exe`, with nothing to install. This manual follows the order of the program's pages, in the list on the left.

<p align="center"><img src="../imagens/tempralink-remoto-en.png" alt="The remote control, with the radio's screen on the PC" width="900"></p>

## 📑 Contents

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [1. Before you start](#1-before-you-start)
- [2. The window](#2-the-window): [The top](#21-the-top) · [The page list](#22-the-page-list) · [The notice bands](#23-the-notice-bands) · [The bottom bar](#24-the-bottom-bar)
- [3. Reading the radio and writing it back](#3-reading-the-radio-and-writing-it-back)
- [4. Channels](#4-channels): [The grid](#41-the-grid) · [Editing](#42-editing) · [Search and Show empty](#43-search-and-show-empty) · [New channel and Delete](#44-new-channel-and-delete) · [Copy and paste](#45-copy-and-paste) · [Import and Export CSV](#46-import-and-export-csv) · [Each channel's banks](#47-each-channels-banks) · [Channel order](#48-channel-order)
- [5. Banks](#5-banks): [The grid](#51-the-grid) · [Move the bank up and down](#52-move-the-bank-up-and-down) · [Banks from the stock zones](#53-banks-from-the-stock-zones)
- [6. AM/FM/SSB radio](#6-amfmssb-radio): [The memories](#61-the-memories) · [Show empty and Delete](#62-show-empty-and-delete)
- [7. Settings](#7-settings): [The folders and the search](#71-the-folders-and-the-search) · [Beyond the menu](#72-beyond-the-menu) · [ROGER CUSTOM](#73-roger-custom) · [ROGER SOUND](#74-roger-sound)
- [8. Boot logo](#8-boot-logo): [Read from radio and Save as PNG](#81-read-from-radio-and-save-as-png) · [Choose image](#82-choose-image) · [Write to radio](#83-write-to-radio)
- [9. Remote control](#9-remote-control): [Connect and Disconnect](#91-connect-and-disconnect) · [The radio's screen on the PC](#92-the-radios-screen-on-the-pc) · [The on-screen keypad](#93-the-on-screen-keypad) · [The PC keyboard](#94-the-pc-keyboard) · [PTT](#95-ptt) · [Radio screen: On or Off](#96-radio-screen-on-or-off) · [When the link drops](#97-when-the-link-drops) · [Over Bluetooth](#98-over-bluetooth)
- [10. Messages](#10-messages): [Opening the chat](#101-opening-the-chat) · [Sending](#102-sending)
- [11. Firmware](#11-firmware): [Flashing the firmware, step by step](#111-flashing-the-firmware-step-by-step) · [If it does not work](#112-if-it-does-not-work) · [Back to factory](#113-back-to-factory) · [Firmware versions](#114-firmware-versions) · [The newest Tempra Link](#115-the-newest-tempra-link) · [Downloaded firmwares](#116-downloaded-firmwares)
- [12. Backup](#12-backup): [Automatic backups](#121-automatic-backups) · [Save and Open backup](#122-save-and-open-backup) · [Restoring](#123-restoring) · [What the backup keeps](#124-what-the-backup-keeps)
- [13. Log](#13-log)
- [14. Bluetooth (experimental)](#14-bluetooth-experimental)
- [15. Common problems](#15-common-problems)
- [16. The phone app (Android)](#16-the-phone-app-android)
<!-- /indice -->

## 1. Before you start

- **The radio's firmware.** Tempra Link 1.8 works with TEMPRA firmware **V4.8T** (and with V4.7T, V4.6T, V4.5T, V4.4T, V4.3T, V4.2T
  and V3.8T, which only existed as a test build). With the factory firmware or an older TEMPRA, it reads and writes
  nothing, but it flashes the right firmware: see [Flashing the firmware](#111-flashing-the-firmware-step-by-step).
- **The cable** is the radio's USB programming cable, with the CH340 chip, the same one the factory CPS and CHIRP use. If
  Windows does not recognize it, install the driver from the release's `CH340-driver.zip` (see the
  [flashing page](gravar.en.md#-the-cable-and-the-driver)).
- **Download** `TempraLink-BJ8300_v1.8.exe` from the
  [V4.8T release page](https://github.com/tempraturbo/BajetonBJ8300/releases/latest) and put it in a folder of your
  own. It installs nothing: the backups go to the user's folder ([Backup](#12-backup)).
- **The first time,** Windows may warn that the program comes from an unknown publisher (SmartScreen), because the `.exe`
  is not signed: **More info** → **Run anyway**.
- **The language** follows Windows: Portuguese on a Portuguese Windows, English on the others.
- **The internet** is only used, on startup, to look on GitHub for the newest firmware and Tempra Link (no login).
  Without it, everything else works, and the firmware flashes from an `.anc` downloaded before.
- **Close CHIRP, the CPS and BinTalk** before using the cable: only one program at a time opens the port.

## 2. The window

In a small window, a page that does not fit scrolls, with the scroll bars or the mouse wheel. The page list, the top and the bottom bar
always stay in place.

### 2.1 The top

The cable **port** (`USB-SERIAL CH340 (COMx)`; the last item of the list looks for the radio over
[Bluetooth](#14-bluetooth-experimental)), **Refresh** (the port list, after plugging the cable), **Undo** (also Ctrl+Z),
**Read from radio** and **Write to radio**. Below the title, the radio, the firmware version and where the memory on
screen came from (the reading, with its time, or the open backup); in amber, how many changes have not gone to the radio
yet.

### 2.2 The page list

On the left: **Channels**, **Banks**, **AM/FM/SSB radio**, **Settings**, **Boot logo**, **Remote control**,
**Messages**, **Firmware**, **Backup** and **Log**, in the order of this manual. With a new version of Tempra Link or of the firmware,
the **Firmware** page turns amber.

### 2.3 The notice bands

Amber bands show at the top of the window:

- **The newest Tempra Link:** "There is a new Tempra Link"; **Update...** asks before updating
  ([The newest Tempra Link](#115-the-newest-tempra-link)).
- **The newest firmware,** after reading the radio, when GitHub has a TEMPRA newer than the radio's: the button goes to
  the Firmware page.
- **The cable speed,** if the cable talked below 460800: it explains how to raise **SYSTEM > CABLE SPEED** and has a
  **Do not show again** option.

The **×** hides the band until the program closes.

### 2.4 The bottom bar

The last message (all of them stay on the [Log](#13-log) page). In the right corner, the speed at which the radio last
answered (`Cable at 460800 bps`), or `Bluetooth`. While the firmware flashes, this bar turns red, with a spinning wheel.

## 3. Reading the radio and writing it back

1. Turn the radio on normally (not in UPDATE mode) and plug the cable into it and into the PC.
2. Choose the cable port at the top (**Refresh**, if it does not show).
3. **Read from radio.** The channels, banks, AM/FM/SSB radio memories, settings, APRS and Morse texts, DTMF, VFOs and the
   ROGER CUSTOM notes come in, and each reading keeps a backup by itself.
4. Change what you like on the pages. **Undo** goes back one change at a time.
5. **Write to radio.** Only what changed goes: from the stock areas, the whole 4 KB sector where something changed, as
   CHIRP writes (the radio only erases a sector when the write starts at it). First, Tempra Link checks that the radio
   did not change since the reading (if it did, nothing is written: read again); afterwards, it reads back what it wrote
   in the TEMPRA bank and record sectors. With a backup open, the button works as soon as it opens, even with no change,
   and writes over the radio everything in the backup that differs from it, except the calibration, which belongs to
   each radio: that is how you restore.
6. **Changed the banks?** Turn the radio off and on: it builds the banks at startup.

## 4. Channels

<p align="center"><img src="../imagens/tempralink-canais-en.png" alt="The Channels page" width="900"></p>

### 4.1 The grid

The 960 channels, like a spreadsheet: the name (up to 12 letters), RX and TX, the tones, power, bandwidth, modulation,
busy lock, scan, scramble, encrypt, DTMF group, PTT-ID and the banks of each one.

### 4.2 Editing

Double-click the cell, or Enter, F2 or space; in a text field, just start typing. Enter confirms and goes down to the
next row, and Esc gives up. Option columns open the radio's list, and typing in them picks the option that starts like
that ("l" sets Low power; "1" and "5" in a row, group 15). With several rows chosen, the change goes to all of them. An
option picked in the list counts at once (Esc goes back to the one before), and typed text already lights up **Write to
radio**, before leaving the cell.

### 4.3 Search and Show empty

**Search** looks by name, frequency or tone. **Show empty ones** also shows the free numbers.

### 4.4 New channel and Delete

**New channel** takes the first free number and opens the RX frequency. **Delete** (or the Delete key) deletes the chosen
channels.

### 4.5 Copy and paste

Ctrl+C and Ctrl+V, or with the right button, like a spreadsheet: chosen from the **No.** column, the whole channel goes;
from another column, only the cells. A value pasted on several chosen cells goes to all of them (the same bank or the same
power on several channels), and a block goes from the chosen cell on. A value that does not fit the column changes
nothing, and the reason shows at the bottom.

### 4.6 Import and Export CSV

In the CHIRP format, to bring the channels in from another radio or a spreadsheet, and to take them out.

### 4.7 Each channel's banks

The last column says which of the 16 banks the channel is in; in the cell, each bank is checked or unchecked. With
several rows chosen, the selector changes only the bank checked or unchecked, and each channel's other banks stay. Typing
the bank number in the cell puts it on or takes it off (1 waits a moment for the second digit, 10 to 16, or for Enter).

### 4.8 Channel order

Writing another number in the **No.** column moves the channel; if the number is taken, it and the ones right after it
move down one position, up to the first free number. With the right button (or Ctrl++ and Ctrl+-):

- **Insert row** opens an empty number at the chosen channel and moves the ones below down;
- **Remove row** takes the channel out and moves the ones below up;
- **Compact the numbering** puts the channels at 1, 2, 3..., in order, without the empty numbers in between.

The banks go with each channel, and the channel of TRIPLE's C follows; the radio keeps A's and B's separately, and they
stay at the number they were on. A band at the top tells what changed number, with an **Undo**.

## 5. Banks

<p align="center"><img src="../imagens/tempralink-bancos-en.png" alt="The Banks page" width="900"></p>

### 5.1 The grid

The 16 banks: the **name** (up to 12 letters), active on each watch (the **A**, **B** and **C** columns, YES or NO) and
how many **channels** each one has. Each watch has its own since V4.4T; up to V4.3T the radio uses A's on all three.

- With active banks, the radio only shows their channels, in up and down and in the scan; with none, it shows all.
- To put a channel in a bank, use the [Banks column](#47-each-channels-banks) of the Channels page.
- The radio refuses an active bank with no channel: it goes off when written.
- After writing the banks, turn the radio off and on.

### 5.2 Move the bank up and down

**Move bank up** and **Move bank down** take the bank chosen in the grid to its neighbor's place, with the name, the
channels and the on/off.

### 5.3 Banks from the stock zones

The stock firmware kept the channels in 15 zones of 64 (1 to 64, 65 to 128...), and TEMPRA does not use them, so whoever
flashed TEMPRA over the stock firmware ends up with the channels out of any bank. The button puts each zone's channels in
the bank with the same number (1 to 15), without taking them out of the banks they are already in.

## 6. AM/FM/SSB radio

<p align="center"><img src="../imagens/tempralink-radio-en.png" alt="The AM/FM/SSB radio page" width="900"></p>

### 6.1 The memories

The memories of the AM, FM and SSB radio: 15 for each mode (LSB, USB and CW use the SSB ones), as the radio keeps them:
the frequency and the name (up to 12 letters) and, in SSB, the bandwidth and the BFO. On the radio, they are recalled in
memory mode, and the name shows on the screen ([the AM, FM and SSB radio](radio.en.md#18-3-radio)). CHIRP shows the
same memories in the **FM Broadcast**, **AM Broadcast** and **HF** sub-radios.

### 6.2 Show empty and Delete

Like the channels, only the saved ones show, and **Show empty ones** shows all 45. An empty one is created by typing its
frequency: FM from 64 to 108 MHz (`101.1`), AM from 153 to 279, 520 to 1710 and 2300 to 30000 kHz (`1530`, or
`7.2 MHz`), SSB from 150 to 30000 kHz. **Delete** (or the Delete key) erases the chosen ones: the frequency and the name.

## 7. Settings

<p align="center"><img src="../imagens/tempralink-ajustes-en.png" alt="The Settings page, in the SCAN folder" width="900"></p>

### 7.1 The folders and the search

The radio's menu folders, with the same names and the same values ([each item explained](radio.en.md)). The search box
at the top looks for the item in all of them. Editing works as on the Channels page.

The radio's colours are in the **STYLE** folder. Changing **KEYPAD**, in SYSTEM, asks first, as on the radio: the option is
only for the radio with that name (the BJ-8300, the [KSUN HF123D](ksun-hf123d.en.md) or the [BJ-7800](bj-7800.en.md)).

### 7.2 Beyond the menu

- **Also here:** the VFO A, B and C frequencies (in the CHANNEL folder), their OFFSET (REPEATER), the 15 DTMF codes
  (DTMF) and the APRS and Morse texts (APRS (SMS) and MORSE).
- **Left out** is what is an action or a screen on the radio (MESSAGES, CH MEMORY, RESET, VERSION and SCAN ADD), the
  banks (their own page) and RX GAIN.

### 7.3 ROGER CUSTOM

<a id="8-roger-custom"></a>

<p align="center"><img src="../imagens/tempralink-roger-en.png" alt="The ROGER CUSTOM editor, in the TX folder" width="900"></p>

ROGER CUSTOM plays, at the end of each transmission, a melody of up to **32 notes** and **3 s**, each note from **300 to
3000 Hz** (or a rest) and from **10 to 1000 ms**. It is composed in the **TX** folder of the settings and goes to the
radio with the rest, on **Write to radio**. Since V4.6T there are three melodies, **CUSTOM 1 to 3**, one per tab.

1. Choose **CUSTOM 1**, **2** or **3** in ROGER, the first item of the TX folder, and its tab.
2. Click a piano key to hear it; a double click, or dragging the key to the timeline, adds the note.
3. On the line, drag the note up and down (the tone), by its right end (the length) and sideways (the order). **New
   notes** chooses the length of the next ones, and **+ Pause** adds a rest.
4. **Play** (or the space bar) plays it all on the PC, and **From selected**, from the chosen note on. **Delete** (or the
   Delete key) removes the chosen note. Under **Selected note**, the tone (Hz) and the length (ms) can also be typed.
5. **Presets...** brings ready melodies, and **Import MIDI or sound...** takes the melody from a MIDI file or a sound,
   from **Start at** and for **Length** seconds. The melody taken from a sound is approximate.
6. **Write to radio.**

### 7.4 ROGER SOUND

In the **SOUND 1 to 3** tabs, the sound itself from an MP3 or WAV, up to **3 s**, goes to the radio and plays at the end
of the transmission.

1. **Open MP3 or WAV...** and, if the file is longer than 3 s, **Start at**.
2. **Listen** plays on the PC what goes to the radio (8 kHz, a radio's quality).
3. **Write to radio** writes just that sound, right away; **Erase from radio** removes it.
4. Choose **SOUND 1**, **2** or **3** in ROGER.

The sounds are not part of the backup.

## 8. Boot logo

<a id="9-boot-logo"></a>

<p align="center"><img src="../imagens/tempralink-logo-en.png" alt="The Boot logo page, with the logo read from the radio" width="900"></p>

### 8.1 Read from radio and Save as PNG

**Read from radio** brings the image the radio shows when it turns on (160 × 138), and **Save as PNG...** keeps it.

### 8.2 Choose image

**Choose image...** opens an image from the PC. The 160 × 138 ones go as they are, and the others are fitted: filling
the screen (cropping the excess) or whole (with black bars).

### 8.3 Write to radio

**Write to radio** writes the logo from V4.6T on, and checks it by reading it back. V4.5T and earlier do not write the
logo over the cable: Tempra Link warns. On them, writing the logo the radio already has goes through, because the
read-back matches with nothing written. On the radio, the logo shows at startup with
[POWER-ON MSG](radio.en.md#7-4-power-on-msg) on LOGO.

## 9. Remote control

<a id="10-remote-control"></a>

<p align="center"><img src="../imagens/tempralink-remoto-en.png" alt="The remote control connected over the cable" width="900"></p>

### 9.1 Connect and Disconnect

With the radio on normally, **Connect** starts the remote control, and the radio keeps working as always. While it is
on, the other pages wait: they show dimmed in the list, and to use them just click **Disconnect**. Next to Disconnect,
the state: who is receiving, the S and the voltage.

### 9.2 The radio's screen on the PC

Over the cable, the radio's screen shows on the PC and changes with it. It is drawn on the PC with the same code as the
firmware's screen, from what the radio sends.

### 9.3 The on-screen keypad

Each key stays pressed on the radio while the mouse button is pressed on it; holding 1 s is the long press
([what each key does](radio.en.md#-the-keypad-and-shortcuts)). With the radio on [HF123D](ksun-hf123d.en.md#-the-keys),
**VFO/MR** and **A/B** show too, and on [BJ-7800](bj-7800.en.md#-the-keys), those and **BAND**.

<p align="center"><img src="../imagens/tempralink-remoto-bj7800-en.png" alt="The remote control with the BJ-7800 keys" width="900"></p>

### 9.4 The PC keyboard

With this page open, wherever the focus is (outside a field or a list): the arrows are ▲ and ▼, Enter is MENU, Backspace
and Esc are EXIT, the digits, * and # are the radio's, F2 and F3 are PF2 and PF3, F4 and F5 are the
KSUN HF123D's and the BJ-7800's VFO/MR and A/B, F6 is the BJ-7800's BAND, and the space bar is PTT (which only transmits over Bluetooth). Holding a key holds the radio's, and it releases by itself if the window loses focus.

### 9.5 PTT

**PTT** transmits while it is held, and the radio's TX TIMEOUT applies too. If the PC stops sending for 1 s, the radio
releases the key and PTT by itself. **Over Bluetooth only:** over the cable, it does not transmit and shows a warning,
because the radio's RF while transmitting with the cable plugged in locks up the cable's USB chip (measured: Windows says
the device is not working, and the link only comes back by replugging the USB).

### 9.6 Radio screen: On or Off

In **Off**, the radio's screen stays off, to save the battery. A key on the radio turns it on, and the switch goes back
to **On**.

### 9.7 When the link drops

The PTT's RF can drop the cable's USB, which comes back as another port. Tempra Link reconnects by itself, every second,
until **Disconnect**. Over the cable, it comes back at the speed the radio was talking at and, with no answer, tries the
others: **CABLE SPEED** changed through the remote control itself reboots the radio at the new one.

### 9.8 Over Bluetooth

The screen comes too, one at a time, slower than over the cable, and paused while PTT is held. It needs V4.3T: up to
V4.2T, the radio's Bluetooth queue lost the end of every screen, and it never arrived. At the end of each connection, the
Log says how many screens arrived whole and how many corrupted. On the radio, it worked in the PC Tempra Link.

With the cable plugged, the radio's microphone and speaker may switch to the plug's: this was not tested on the BJ.

## 10. Messages

<p align="center"><img src="../imagens/tempralink-mensagens-en.png" alt="The Messages page, in APRS" width="900"></p>

The radio's **Morse** and **APRS** messages, as a chat: the same ones as on its MESSAGES screens
([the Morse one](radio.en.md#11-1-messages) and [the APRS one](radio.en.md#1-3-messages)). **Over Bluetooth only** and with firmware
**V4.8T** or newer: over the cable, the page says so and does not send, because the radio transmitting locks up the cable's USB chip, as with
[PTT](#95-ptt).

### 10.1 Opening the chat

1. Pick the radio over [Bluetooth](#14-bluetooth-experimental), in the list at the top, and click **Connect**, on this page or on the
   remote control one: the connection is the same, and with it you can go from one page to the other.
2. Pick **Morse** or **APRS**. The radio goes to its MESSAGES screen, because it only receives messages with it open, and stays there while
   this page is in view.
3. **Disconnect**, or going to another page, closes the screen on the radio. If someone closes it there, an amber notice says that
   the radio stopped receiving, with the **Open again** button.

- **The colours** are the radio's: amber, what arrives for your callsign; cyan, on the right, what you sent.
- **✓ delivered:** the other side acknowledged your APRS message.
- **Show everything,** in APRS, also brings the positions, the statuses and the acks.
- **Morse settings...** and **APRS settings...** open their folder in [Settings](#7-settings), after disconnecting.
- **Right-click** a message: **Copy the text**.

### 10.2 Sending

Write up to **37 letters** and click **Send**, or press Enter: the radio transmits **right away**, on the frequency it is on and on the watch
[TX SIDE](radio.en.md#20-3-tx-side) picks. **Stop** cuts it midway. The box opens with the text saved on the radio, and sending another one
does not change it. Accents are dropped when sending.

- **In APRS,** **To** is the callsign of who receives it. Empty, the text goes to everyone, as a status. Click a message to answer who sent
  it. The radio needs your callsign in [CALLSIGN](radio.en.md#1-1-callsign).
- **In Morse,** the message goes as a tone in FM, with the radio's SPEED and TONE.
- **A long message** stops at the radio's [TX TIMEOUT](radio.en.md#19-2-tx-timeout): in Morse, 37 letters at 10 wpm take about 40 s.
- **If the radio is busy,** with PTT or a key pressed, nothing goes, and the page says why.

The chat lives on the radio, in the history of the MESSAGES screens. If the link drops, the radio stays on its screen: its EXIT closes it.

## 11. Firmware

<a id="10-firmware"></a>

<p align="center"><img src="../imagens/tempralink-firmware-en.png" alt="The Firmware page" width="900"></p>

The **Firmware** page flashes the `.anc` over the cable, with the radio in **UPDATE** mode, with the same protocol as the
factory flasher (BinTalk). First, the whole file is checked: the size, the KDH layer, the CRCs of the header, of the table
and of each part, and the BJ-8300 hardware tag. What fails does not go to the radio. The factory ones (V0.12 of the
BJ-8300, V0.17 of the BJ-7800 and V0.09 of the KSUN HF123D) pass the same way. Channels, settings and calibration are on a separate chip, which flashing the firmware does not touch.

### 11.1 Flashing the firmware, step by step

<a id="101-flashing-the-firmware-step-by-step"></a>

<a id="11-flashing-the-firmware"></a>

1. **Read the radio first** (Channels page), to have the backup of the channels and settings.
2. **The file.** The easiest is the **Download and flash V4.8T** button: it downloads from GitHub the newest firmware this
   Tempra Link works with, checks it by size and SHA-256 and goes on to flashing. Or **Browse...** for an `.anc` on the
   PC; a `BJ8300_BANK_v*.anc` in the program's folder opens by itself.
3. **The port** is the cable's, at the top: the firmware does not flash over Bluetooth.
4. **UPDATE mode:** turn the radio off and turn it on holding **PTT2** and the **shortcut key**, until `UPDATE` shows on
   the screen.
5. **Flash** (or **Download and flash**). Tempra Link asks first, and flashing starts.
6. **Wait, without turning the radio off or pulling the cable.** The bottom bar turns red, with a spinning wheel, and says
   what is happening:
   - *calling the radio in UPDATE mode*: it tries 5 times, every 2 s;
   - *Sending the radio the program that flashes the firmware (takes about 30 seconds)*: the progress bar stands still
     at this point;
   - *Flashing the firmware to the radio*: about 2 minutes;
   - *The radio finished flashing.*
7. **Turn the radio off and on.** **SYSTEM > VERSION** shows `Firmware: V4.8T`. The **Check the radio and GitHub**
   button, with the radio on normally, shows the version too.
8. **Only on a KSUN HF123D or a BJ-7800:** on the radio, pick yours in **SYSTEM > KEYPAD** ([the KSUN HF123D page](ksun-hf123d.en.md),
   [the BJ-7800 page](bj-7800.en.md)).

<p align="center"><img src="../imagens/tempralink-gravando-en.png" alt="Flashing in progress: the bottom bar in red" width="900"></p>

**Cancel** only works before the radio answers: after that, stopping would leave it without firmware, and flashing goes
on to the end.

### 11.2 If it does not work

- **"The radio did not answer"** when flashing: check `UPDATE` on the screen, the cable and the port, and that no other
  program has it. Turn the radio off, put it in UPDATE again and flash again.
- **An interrupted flashing** (the cable came off, the battery ran out) was not tested. UPDATE mode runs at startup,
  before any part TEMPRA modifies, and that is how the radio came back from a test firmware that would not start; the
  same path is the first thing to try.

### 11.3 Back to factory

**Back to factory...** asks which radio it is and flashes its factory firmware: **BJ-8300 (V0.12)**,
**KSUN HF123D (V0.09)** or **BJ-7800 (V0.17)**. The file is the one in `firmware/original/` next to the program or, without it, this repository's,
downloaded and checked against a fixed SHA-256.

<p align="center"><img src="../imagens/tempralink-voltar-en.png" alt="Picking the factory firmware" width="900"></p>

Pick the one of the radio on the cable. With the factory firmware, Tempra Link no longer talks to the radio until TEMPRA is
flashed again; on the BJ-8300, the channels are edited with CHIRP, in the stock models.

### 11.4 Firmware versions

<a id="13-firmware-versions"></a>

Since V3.8T, the radio reports its firmware version over the cable and Bluetooth, and Tempra Link only works with the ones
it knows, because each version may keep things in another place of the memory. With another one, it reads and writes
nothing and offers the right thing:

| On the radio | What Tempra Link 1.8 does |
|---|---|
| TEMPRA V4.8T, V4.7T, V4.6T, V4.5T, V4.4T, V4.3T, V4.2T or V3.8T | everything |
| an older TEMPRA, up to V3.7T (does not report the version) | reads and writes nothing; offers to download and flash V4.8T |
| the factory firmware (V0.12) | reads and writes nothing; offers to download and flash V4.8T |
| a TEMPRA newer than V4.8T | reads and writes nothing; offers the newer Tempra Link |

The CHIRP driver does the same: each release brings the module for its version.

### 11.5 The newest Tempra Link

On startup, Tempra Link also looks on GitHub for a newer version of itself. If there is one, the "There is a new Tempra
Link" band shows at the top: **Update...** asks, downloads it, checks the SHA-256, puts the new one in place of this one
and opens it. The **Update Tempra Link** button, on this page, does the same.

### 11.6 Downloaded firmwares

They go to `%LOCALAPPDATA%\TempraLink\firmware`, and the last 5 downloaded are kept. The page says how many there are,
with **Open the folder** and **Clear...**; a deleted firmware is downloaded again from GitHub.

## 12. Backup

<a id="11-backup"></a>

<a id="12-backup-and-log"></a>

### 12.1 Automatic backups

Each reading of the radio keeps a backup by itself, in `%LOCALAPPDATA%\TempraLink\backups`, and the newest 30 are kept.
The Backup page says how many there are, and has **Open the folder** and **Clear...**, which asks first and only deletes
this radio's automatic ones.

### 12.2 Save and Open backup

**Save backup...** keeps the memory on screen, with the changes not yet written to the radio, and **Open backup...**
brings it back.

### 12.3 Restoring

Open the backup and click **Write to radio**: with a backup open, the button works even with no change, and writes
everything in the backup that differs from the radio, except the calibration, which belongs to each radio.

### 12.4 What the backup keeps

The backup (`.tempra`) keeps the channels, settings, banks, texts, DTMF, WATCH, VFO C, the ROGER CUSTOM notes (the three
melodies) and the radio's calibration. The ROGER SOUND sounds are not part of it. An older backup opens, with the
melodies it lacks empty. The Baofeng UV-17L Tempra Link's backup does not open here, and this one does not open there.

## 13. Log

<a id="12-log"></a>

<p align="center"><img src="../imagens/tempralink-registro-en.png" alt="The Log page" width="900"></p>

Everything that happened since the program opened, with the time: it is what helps to understand a problem.

## 14. Bluetooth (experimental)

<a id="13-bluetooth-experimental"></a>

With the radio's **BLUETOOTH** ON (SYSTEM folder), the last item of the port list looks for the radio over the PC's
Bluetooth for 6 s, and the ones found join the list. Only radios whose name ends in **-TEMPRA** show up: **BJ8300-TEMPRA**,
**HF123D-TEMPRA** and **BJ7800-TEMPRA**, following their [SYSTEM > KEYPAD](radio.en.md#16-5-keypad). With a firmware older than V4.3T,
named walkie-talkie like the stock one, flash V4.8T over the cable. Tempra Link 1.7 and older only find BJ8300-TEMPRA.

If the radio does not answer as soon as the connection opens, Tempra Link tries again by itself, up to three times.

Over Bluetooth go reading, writing the channels and the remote control, with the screen; the firmware only flashes over the cable. On
the radio, the remote control over Bluetooth, with the screen, which needs V4.3T, worked with the [phone app](celular.en.md) and with
the PC one. Reading and writing over it worked with the phone app; with the PC one they have not been tested yet.

**From Bluetooth to the cable.** After any exchange over Bluetooth, the radio stops listening to the cable until a read
or write ends, or until it is turned off and on. Reading and writing end that way on their own, and so does the remote
control: when it disconnects, it opens and closes a short session, and the cable works again. If Bluetooth drops
halfway, or the radio was used by another program over Bluetooth, turn the radio off and on before using the cable.

## 15. Common problems

<a id="14-common-problems"></a>

- **The port does not show:** plug the cable and click **Refresh**. If it still does not show, install the CH340 driver.
- **"The radio did not answer"** when reading or in the remote control: the radio must be on normally, not in UPDATE,
  with the cable plug well seated. Close CHIRP, the CPS and BinTalk. If you raised **SYSTEM > CABLE SPEED** and the PC
  stopped finding the radio, set it back to the previous speed: the cable cannot handle the higher one. With V4.2T,
  which only talks at 460800, flash V4.8T with BinTalk: it starts at 57600
  ([Flashing the firmware](gravar.en.md#-if-it-goes-wrong)).
- **"This radio runs firmware ..., too old for this Tempra Link"**, or the factory one: flash V4.8T from the Firmware
  page ([Firmware versions](#114-firmware-versions)).
- **"The radio changed since it was read (...). Nothing was written"**: the radio was touched after the reading. Read it
  again and redo the changes (or save a backup before reading, and write from it).
- **GitHub does not answer** (no internet, or a firewall blocking the program): the rest works. For the firmware, use an
  `.anc` downloaded from the releases page.

## 16. The phone app (Android)

<a id="15-the-phone-app-android"></a>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Get%20it%20on%20the%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Get Tempra Link on the Play Store" height="40"></a>
</p>

Tempra Link is on the phone too, over the radio's Bluetooth: the remote control with its screen, the messages, the channels, the banks, the
settings, ROGER, the boot logo and the backups, which open on the PC one and the other way round. It is free.

**[📱 The phone app manual](celular.en.md)**, with the screens.

The phone does not flash firmware: that stays with this one, over the cable ([Firmware](#11-firmware)).

---

Tempra Link's code, tests and inner workings are in [tempralink/](../../tempralink/LEIAME.md).
