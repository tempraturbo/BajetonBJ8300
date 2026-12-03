# Tempra Link for the BJ-8300: the manual

<p align="center">
  <a href="tempra-link.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

**Tempra Link** is the Windows program for the Bajeton BJ-8300 TEMPRA firmware. Over the programming cable, it reads,
edits and writes the radio's channels, banks, AM/FM/SSB radio memories and settings, keeps backups, works as a **remote control**, with the radio's
screen live on the PC, and **flashes the firmware itself**. It is a single `.exe`, with nothing to install.

<p align="center"><img src="../imagens/tempralink-remoto-en.png" alt="The remote control, with the radio's screen on the PC" width="900"></p>

## Contents

1. [Before you start](#1-before-you-start)
2. [The window](#2-the-window)
3. [Reading the radio and writing it back](#3-reading-the-radio-and-writing-it-back)
4. [Channels](#4-channels)
5. [Banks](#5-banks)
6. [AM/FM/SSB radio](#6-amfmssb-radio)
7. [Settings](#7-settings)
8. [ROGER CUSTOM](#8-roger-custom)
9. [Boot logo](#9-boot-logo)
10. [Remote control](#10-remote-control)
11. [Flashing the firmware](#11-flashing-the-firmware)
12. [Backup and log](#12-backup-and-log)
13. [Firmware versions](#13-firmware-versions)
14. [Bluetooth (experimental)](#14-bluetooth-experimental)
15. [Common problems](#15-common-problems)
16. [The phone app (Android)](#16-the-phone-app-android)

## 1. Before you start

- **The radio's firmware.** Tempra Link 1.5 works with TEMPRA firmware **V4.5T** (and with V4.4T, V4.3T, V4.2T and V3.8T, which only
  existed as a test build). With the factory firmware or an older TEMPRA, it reads and writes nothing, but it flashes
  the right firmware: see [Flashing the firmware](#11-flashing-the-firmware).
- **The cable** is the radio's USB programming cable, with the CH340 chip, the same one the factory CPS and CHIRP use. If
  Windows does not recognize it, install the driver from the release's `CH340-driver.zip` (see the
  [flashing page](gravar.en.md#-the-cable-and-the-driver)).
- **Download** `TempraLink-BJ8300_v1.5.exe` from the
  [V4.5T release page](https://github.com/tempraturbo/BajetonBJ8300/releases/latest) and put it in a folder of your
  own. It installs nothing: the backups go to the user's folder ([Backup and log](#12-backup-and-log)).
- **The first time,** Windows may warn that the program comes from an unknown publisher (SmartScreen), because the `.exe`
  is not signed: **More info** → **Run anyway**.
- **The language** follows Windows: Portuguese on a Portuguese Windows, English on the others.
- **The internet** is only used, on startup, to look on GitHub for the newest firmware and Tempra Link (no login).
  Without it, everything else works, and the firmware flashes from an `.anc` downloaded before.
- **Close CHIRP, the CPS and BinTalk** before using the cable: only one program at a time opens the port.

## 2. The window

- **At the top:** the cable **port** (`USB-SERIAL CH340 (COMx)`; the last item of the list looks for the radio over
  [Bluetooth](#14-bluetooth-experimental)), **Refresh** (the port list, after plugging the cable), **Undo** (also
  Ctrl+Z), **Read from radio** and **Write to radio**.
- **Below the title:** the radio, the firmware version and where the memory on screen came from (the reading, with its
  time, or the open backup). In amber, how many changes have not gone to the radio yet.
- **On the left,** the pages.
- **At the bottom,** the last message; all of them stay on the **Log** page. In the right corner, the speed at which the
  radio last answered (`Cable at 460800 bps`), or `Bluetooth`. While the firmware flashes, this bar turns red, with a
  spinning wheel ([Flashing the firmware](#11-flashing-the-firmware)).

## 3. Reading the radio and writing it back

1. Turn the radio on normally (not in UPDATE mode) and plug the cable into it and into the PC.
2. Choose the cable port at the top (**Refresh**, if it does not show).
3. **Read from radio.** The channels, banks, AM/FM/SSB radio memories, settings, APRS and Morse texts, DTMF, VFOs and the ROGER CUSTOM notes come
   in, and each reading keeps a backup by itself.
4. Change what you like on the pages. **Undo** goes back one change at a time.
5. **Write to radio.** Only what changed goes: from the stock areas, the whole 4 KB sector where something changed,
   as CHIRP writes (the radio only erases a sector when the write starts at it). First, Tempra Link checks that the radio did not change since the reading
   (if it did, nothing is written: read again); afterwards, it reads back what it wrote in the TEMPRA bank and record
   sectors. With a backup open, the button works as soon as it opens, even with no change, and writes over the radio
   everything in the backup that differs from it, except the calibration, which belongs to each radio: that is how you
   restore.
6. **Changed the banks?** Turn the radio off and on: it builds the banks at startup.

## 4. Channels

<p align="center"><img src="../imagens/tempralink-canais-en.png" alt="The Channels page" width="900"></p>

- **The 960 channels** in a grid, like a spreadsheet: the name (up to 12 letters), RX and TX, the tones, power,
  bandwidth, modulation, busy lock, scan, scramble, encrypt, DTMF group, PTT-ID and the banks of each one.
- **Editing:** double-click the cell, or Enter, F2 or space; in a text field, just start typing. Enter confirms and goes
  down to the next row, and Esc gives up. Option columns open the radio's list, and typing in them picks the option that
  starts like that ("l" sets Low power; "1" and "5" in a row, group 15). With several rows chosen, the change goes to all
  of them. An option picked in the list counts at once (Esc goes back to the one before), and typed text already lights
  up **Write to radio**, before leaving the cell (since Tempra Link 1.4).
- **Search** by name, frequency or tone; **Show empty ones** also shows the free numbers.
- **New channel** takes the first free number and opens the RX frequency; **Delete** (or the Delete key) deletes the
  chosen channels.
- **Copy and paste** with Ctrl+C and Ctrl+V, or with the right button, like a spreadsheet: chosen from the **No.**
  column, the whole channel goes; from another column, only the cells. A value pasted on several chosen cells goes to all
  of them (the same bank or the same power on several channels), and a block goes from the chosen cell on. A value that
  does not fit the column changes nothing, and the reason shows at the bottom.
- **Import CSV** and **Export CSV** in the CHIRP format, to bring the channels from another radio or a spreadsheet.
- **Banks:** the last column says which of the 16 banks the channel is in; in the cell, each bank is checked or
  unchecked. With several rows chosen, the selector changes only the bank checked or unchecked, and each channel's other
  banks stay. Typing the bank number in the cell puts it on or takes it off (1 waits a moment for the second digit, 10 to
  16, or for Enter).
- **The channel order:** writing another number in the **No.** column moves the channel; if the number is taken, it and
  the ones right after it move down one position, up to the first free number. With the right button (or Ctrl++ and
  Ctrl+-), **Insert row** opens an empty number at the chosen channel and moves the ones below down, and **Remove row**
  takes the channel out and moves the ones below up; **Compact the numbering** puts the channels at 1, 2, 3..., in order,
  without the empty numbers in between. The banks go with each channel, and the channel of TRIPLE's C follows; the radio
  keeps A's and B's separately, and they stay at the number they were on. A band at the top tells what changed number,
  with an **Undo**.

## 5. Banks

<p align="center"><img src="../imagens/tempralink-bancos-en.png" alt="The Banks page" width="900"></p>

- The 16 banks: the **name** (up to 12 letters), active on each watch (the **A**, **B** and **C** columns, YES or NO)
  and how many **channels** each one has. Each watch has its own since V4.4T; up to V4.3T the radio uses A's on all
  three.
- With active banks, the radio only shows their channels, in up and down and in the scan; with none, it shows all.
- To put a channel in a bank, use the **Banks** column of the Channels page.
- The radio refuses an active bank with no channel: it goes off when written.
- After writing the banks, turn the radio off and on.
- **Move bank up** and **Move bank down** take the bank chosen in the grid to its neighbor's place, with the name, the
  channels and the on/off.
- **Banks from the stock zones:** the stock firmware kept the channels in 15 zones of 64 (1 to 64, 65 to 128...), and
  TEMPRA does not use them, so whoever flashed TEMPRA over the stock firmware ends up with the channels out of any bank.
  The button puts each zone's channels in the bank with the same number (1 to 15), without taking them out of the banks
  they are already in.

## 6. AM/FM/SSB radio

<p align="center"><img src="../imagens/tempralink-radio-en.png" alt="The AM/FM/SSB radio page" width="900"></p>

- **The memories of the AM, FM and SSB radio:** 15 for each mode (LSB, USB and CW use the SSB ones), as the radio keeps
  them: the frequency and the name (up to 12 letters) and, in SSB, the bandwidth and the BFO.
- **Like the channels:** only the saved ones show, and **Show empty ones** shows all 45. An empty one is created by
  typing its frequency: FM from 64 to 108 MHz (`101.1`), AM from 153 to 279, 520 to 1710 and 2300 to 30000 kHz
  (`1530`, or `7.2 MHz`), SSB from 150 to 30000 kHz. **Delete** (or the Delete key) erases the chosen ones: the
  frequency and the name.
- **On the radio,** they are recalled in memory mode, and the name shows on the screen. CHIRP shows the same memories in
  the **FM Broadcast**, **AM Broadcast** and **HF** sub-radios.

## 7. Settings

<p align="center"><img src="../imagens/tempralink-ajustes-en.png" alt="The Settings page, in the SCAN folder" width="900"></p>

- **The radio's menu folders,** with the same names and the same values. The search box at the top looks for the item in
  all of them.
- **Besides the menu:** the VFO A, B and C frequencies (in the CHANNEL folder), their OFFSET (REPEATER), the 15 DTMF codes
  (DTMF) and the APRS and Morse texts (APRS (SMS) and MORSE).
- **Left out** is what is an action or a screen on the radio (MESSAGES, CH MEMORY, RESET, VERSION and SCAN ADD), the
  banks (their own page) and RX GAIN.
- Editing works as on the Channels page.

## 8. ROGER CUSTOM

<p align="center"><img src="../imagens/tempralink-roger-en.png" alt="The ROGER CUSTOM editor, in the TX folder" width="900"></p>

ROGER CUSTOM plays, at the end of each transmission, a melody of up to **32 notes** and **3 s**, each note from **300 to
3000 Hz** (or a rest) and from **10 to 1000 ms**. It is composed in the **TX** folder of the settings and goes to the
radio with the rest, on **Write to radio**. After V4.5T (not released yet) there are three melodies, **CUSTOM 1 to 3**,
one per tab.

1. Choose **CUSTOM** (or **CUSTOM 1**, **2** or **3**) in ROGER, the first item of the TX folder, and its tab.
2. Click a piano key to hear it; a double click, or dragging the key to the timeline, adds the note.
3. On the line, drag the note up and down (the tone), by its right end (the length) and sideways (the order). **New
   notes** chooses the length of the next ones, and **+ Pause** adds a rest.
4. **Play** (or the space bar) plays it all on the PC, and **From selected**, from the chosen note on. **Delete** (or the
   Delete key) removes the chosen note. Under **Selected note**, the tone (Hz) and the length (ms) can also be typed.
5. **Presets...** brings ready melodies, and **Import MIDI or sound...** takes the melody from a MIDI file or a sound,
   from **Start at** and for **Length** seconds. The melody taken from a sound is approximate.
6. **Write to radio.**

**ROGER SOUND** (after V4.5T, not released yet): in the **SOUND 1 to 3** tabs, the sound itself from an MP3 or WAV, up
to **3 s**, goes to the radio and plays at the end of the transmission.

1. **Open MP3 or WAV...** and, if the file is longer than 3 s, **Start at**.
2. **Listen** plays on the PC what goes to the radio (8 kHz, a radio's quality).
3. **Write to radio** writes just that sound, right away; **Erase from radio** removes it.
4. Choose **SOUND 1**, **2** or **3** in ROGER.

The sounds are not part of the backup.

## 9. Boot logo

<p align="center"><img src="../imagens/tempralink-logo-en.png" alt="The Boot logo page, with the logo read from the radio" width="900"></p>

- **Read from radio** brings the image the radio shows when it turns on (160 × 138), and **Save as PNG...** keeps it.
- **Choose image...** opens an image from the PC. The 160 × 138 ones go as they are, and the others are fitted: filling
  the screen (cropping the excess) or whole (with black bars).
- **Write to radio** writes the logo from V4.6T on (after V4.5T, not released yet). V4.5T and earlier do not write the
  logo over the cable: Tempra Link checks by reading it back and warns. On them, writing the logo the radio already has
  goes through, because the read-back matches with nothing written.

## 10. Remote control

<p align="center"><img src="../imagens/tempralink-remoto-en.png" alt="The remote control connected over the cable" width="900"></p>

With the radio on normally, **Connect** starts the remote control, and the radio keeps working as always.
While it is on, the other pages wait: they show dimmed in the navigation, and to use them just click **Disconnect**
(since Tempra Link 1.4).

- **Over the cable,** the radio's screen shows on the PC and changes with it. It is drawn on the PC with the same code as
  the firmware's screen, from what the radio sends.
- **The keypad:** each key stays pressed on the radio while the mouse button is pressed on it; holding 1 s is the long
  press.
- **The PC keyboard,** with this page open, wherever the focus is (outside a field or a list): the arrows are ▲ and
  ▼, Enter is MENU, Backspace and Esc are EXIT, the
  digits, * and # are the radio's, F2 and F3 are PF2 and PF3, and the space bar is PTT (which only transmits over
  Bluetooth). Holding a key holds the radio's, and it releases by itself if the window loses focus.
- **PTT** transmits while it is held, and the radio's TX TIMEOUT applies too. If the PC stops sending for 1 s, the radio
  releases the key and PTT by itself. **Over Bluetooth only** (since Tempra Link 1.2): over the cable, it does not
  transmit and shows a warning, because the radio's RF while transmitting with the cable plugged in locks up the
  cable's USB chip (measured: Windows says the device is not working, and the link only comes back by replugging the
  USB).
- **Radio screen:** in **Off**, the radio's screen stays off, to save the battery. A key on the radio turns it on, and the
  switch goes back to **On**.
- **Next to Disconnect,** the state: who is receiving, the S and the voltage.
- **If the link drops** (the PTT's RF can drop the cable's USB, which comes back as another port), Tempra Link reconnects
  by itself, every second, until **Disconnect**. Over the cable, it comes back at the speed the radio was talking at
  and, with no answer, tries the others: **CABLE SPEED** changed through the remote control itself reboots the radio at
  the new one.
- **Over Bluetooth,** the screen comes too, one at a time, slower than over the cable, and paused while PTT is held
  (on the PC, since Tempra Link 1.1). It needs V4.3T: up to V4.2T, the radio's Bluetooth queue lost the end
  of every screen, and it never arrived. At the end of each connection, the Log says how many screens arrived whole and
  how many corrupted. On the radio, it worked in the PC Tempra Link.
- With the cable plugged, the radio's microphone and speaker may switch to the plug's: this was not tested on the BJ.

## 11. Flashing the firmware

<p align="center"><img src="../imagens/tempralink-firmware-en.png" alt="The Firmware page" width="900"></p>

The **Firmware** page flashes the `.anc` over the cable, with the radio in **UPDATE** mode, with the same protocol as the
factory flasher (BinTalk). First, the whole file is checked: the size, the KDH layer, the CRCs of the header, of the table
and of each part, and the BJ-8300 hardware tag. What fails does not go to the radio. The factory firmware (V0.12) passes
the same way. Channels, settings and calibration are on a separate chip, which flashing the firmware does not touch.

### Step by step

1. **Read the radio first** (Channels page), to have the backup of the channels and settings.
2. **The file.** The easiest is the **Download and flash V4.5T** button: it downloads from GitHub the newest firmware this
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
7. **Turn the radio off and on.** **SYSTEM > VERSION** shows `Firmware: V4.5T`. The **Check the radio and GitHub**
   button, with the radio on normally, shows the version too.

<p align="center"><img src="../imagens/tempralink-gravando-en.png" alt="Flashing in progress: the bottom bar in red" width="900"></p>

**Cancel** only works before the radio answers: after that, stopping would leave it without firmware, and flashing goes
on to the end.

### If it does not work

- **"The radio did not answer"** when flashing: check `UPDATE` on the screen, the cable and the port, and that no other
  program has it. Turn the radio off, put it in UPDATE again and flash again.
- **An interrupted flashing** (the cable came off, the battery ran out) was not tested. UPDATE mode runs at startup,
  before any part TEMPRA modifies, and that is how the radio came back from a test firmware that would not start; the
  same path is the first thing to try.

### Back to factory

**Back to factory (V0.12)** flashes the factory firmware: `firmware/original/BJ8300_V0.12.anc` next to the program or,
without it, this repository's, downloaded and checked against a fixed SHA-256. With the factory firmware, Tempra Link no
longer talks to the radio (the channels are edited with CHIRP, in the stock models) until TEMPRA is flashed again.

### The newest Tempra Link

On startup, Tempra Link also looks on GitHub for a newer version of itself. If there is one, it asks whether to update:
it downloads it, checks the SHA-256, puts the new one in place of this one and opens it. The **Update Tempra Link** button
does the same later.

Since Tempra Link 1.1, the notice is a band at the top of the window, and its button
asks before updating. Two more bands show after reading the radio: the one for a TEMPRA firmware newer than the
radio's, which goes to the Firmware page, and, if the cable talked below 460800, the **SYSTEM > CABLE SPEED** one,
which explains how to raise the speed and has a **Don't show again** option. The **×** hides the band until the
program closes.

The three bands are amber, to catch the eye, and with a new version of Tempra Link or of the firmware the
**Firmware** page, in the list on the left, turns amber too, and so does the new version's line inside it.

## 12. Backup and log

- **Each reading of the radio keeps a backup by itself,** in `%LOCALAPPDATA%\TempraLink\backups`, and the newest 30
  are kept (after V4.5T, not released yet). The Backup page says how many there are, and has **Open the folder** and
  **Clear...**, which asks first and only deletes this radio's automatic ones.
- **Save backup...** keeps the memory on screen, with the changes not yet written to the radio, and **Open backup...**
  brings it back. **Restoring** is opening a backup and **Write to radio**.
- **The backup** (`.tempra`) keeps the channels, settings, banks, texts, DTMF, WATCH, VFO C, the ROGER CUSTOM notes (the
  three melodies) and the radio's calibration. An older backup opens, with the melodies it lacks empty. The Baofeng UV-17L Tempra Link's backup does not open here, and this one does not open there.
- **Downloaded firmwares** go to `%LOCALAPPDATA%\TempraLink\firmware`, and the last 5 downloaded are kept (after
  V4.5T, not released yet). The Firmware page says how many there are, with the same two buttons; a deleted firmware
  is downloaded again from GitHub.
- **The Log page** keeps everything that happened since the program opened, with the time: it is what helps to understand
  a problem.

<p align="center"><img src="../imagens/tempralink-registro-en.png" alt="The Log page" width="900"></p>

## 13. Firmware versions

Since V3.8T, the radio reports its firmware version over the cable and Bluetooth, and Tempra Link only works with the ones
it knows, because each version may keep things in another place of the memory. With another one, it reads and writes
nothing and offers the right thing:

| On the radio | What Tempra Link 1.5 does |
|---|---|
| TEMPRA V4.5T, V4.4T, V4.3T, V4.2T or V3.8T | everything |
| an older TEMPRA, up to V3.7T (does not report the version) | reads and writes nothing; offers to download and flash V4.5T |
| the factory firmware (V0.12) | reads and writes nothing; offers to download and flash V4.5T |
| a TEMPRA newer than V4.5T | reads and writes nothing; offers the newer Tempra Link |

The CHIRP driver does the same: each release brings the module for its version.

## 14. Bluetooth (experimental)

With the radio's **BLUETOOTH** ON (SYSTEM folder), the last item of the port list looks for the radio over the PC's
Bluetooth for 6 s, and the ones found join the list. Only radios named **BJ8300-TEMPRA** show up, the firmware's name
since V4.3T: with an older one, named walkie-talkie like the stock firmware, flash V4.5T over the cable.
Over Bluetooth go reading, writing the channels and the remote control, with the screen; the firmware only flashes over
the cable. On the radio, the remote control over Bluetooth worked with the phone app and with the PC one, and on the
PC with the screen too, which needs V4.3T; reading and writing over it have not been tested yet.

In Tempra Link 1.1, each write over Windows Bluetooth waits for its confirmation before the next one: in 1.0 the
requests could reach the radio scrambled, and it refused the cipher. Choosing Bluetooth in the port list also no
longer crashes when the list closes. Not tested on the radio.

**From Bluetooth to the cable.** After any exchange over Bluetooth, the radio stops listening to the cable until a read
or write ends, or until it is turned off and on. Reading and writing end that way on their own, and so does the remote
control since Tempra Link 1.2: when it disconnects, it opens and closes a short session, and the cable works again. If
Bluetooth drops halfway, or the radio was used by another program over Bluetooth, turn the radio off and on before
using the cable.

## 15. Common problems

- **The port does not show:** plug the cable and click **Refresh**. If it still does not show, install the CH340 driver.
- **"The radio did not answer"** when reading or in the remote control: the radio must be on normally, not in UPDATE,
  with the cable plug well seated. Close CHIRP, the CPS and BinTalk.
  Since V4.3T, if you raised **SYSTEM > CABLE SPEED** and the PC stopped finding the radio, set it back to the
  previous speed: the cable cannot handle the higher one. With V4.2T, which only talks at 460800, flash V4.5T with
  BinTalk: it starts at 57600 ([Flashing the firmware](gravar.en.md#-if-it-goes-wrong)).
- **"This radio runs firmware ..., too old for this Tempra Link"**, or the factory one: flash V4.5T from the Firmware page
  ([Firmware versions](#13-firmware-versions)).
- **"The radio changed since it was read (...). Nothing was written"**: the radio was touched after the reading. Read it again
  and redo the changes (or save a backup before reading, and write from it).
- **GitHub does not answer** (no internet, or a firewall blocking the program): the rest works. For the firmware, use an
  `.anc` downloaded from the releases page.

## 16. The phone app (Android)

Tempra Link on the phone, over the radio's Bluetooth: the remote control with the radio's screen, the channels and the
banks, the AM/FM/SSB radio memories, the settings (with ROGER CUSTOM), reading and writing, backups and a receive alert,
plus a demo with no radio. The search shows only radios named **BJ8300-TEMPRA**
([Bluetooth](#14-bluetooth-experimental)). It remembers the radios used before, with a nickname for each, and connects
to them without the full search; with a firmware it does not work with, it only warns and opens the releases page,
because the phone does not flash firmware. Version 1.0 has no published APK yet: it builds with
`tempralink/celular/compilar.ps1` (Delphi). On the radio, only the remote control was tested.

---

Tempra Link's code, tests and inner workings are in [tempralink/](../../tempralink/LEIAME.md).
