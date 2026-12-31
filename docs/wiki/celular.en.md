# Tempra Link on the phone (Android): the manual

<p align="center">
  <a href="celular.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

**Tempra Link** on the phone controls and programs the radio over Bluetooth, with no cable: the radio's screen live on the
phone, its keys and PTT, the channels, the banks, the settings, ROGER, the boot logo and the backups. It is free, in English
and in Portuguese, and works with the **Bajeton BJ-8300** and the **KSUN HF123D** running the TEMPRA firmware.

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Get%20it%20on%20the%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Get Tempra Link on the Play Store" height="44"></a>
</p>

<p align="center"><a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="../imagens/celular-destaque-en.png" alt="Tempra Link: control and program the BJ-8300 over Bluetooth" width="760"></a></p>

| | | |
|:---:|:---:|:---:|
| <a href="#3-remote-control"><img src="../imagens/celular-remoto-en.png" alt="The remote control, with the radio's screen" width="240"></a> | <a href="#5-channels"><img src="../imagens/celular-canais-en.png" alt="The channel list, with the search" width="240"></a> | <a href="#6-banks"><img src="../imagens/celular-bancos-en.png" alt="The 16 channel banks" width="240"></a> |
| [**Remote control**](#3-remote-control) | [**Channels**](#5-channels) | [**Banks**](#6-banks) |
| <a href="#8-settings"><img src="../imagens/celular-ajustes-en.png" alt="The folders of the radio's settings" width="240"></a> | <a href="#9-roger-custom-and-sound"><img src="../imagens/celular-roger-en.png" alt="ROGER, the melodies and the sounds" width="240"></a> | <a href="#4-reading-the-radio-and-writing-it-back"><img src="../imagens/celular-mais-en.png" alt="The More tab: read, write and the backups" width="240"></a> |
| [**Settings**](#8-settings) | [**ROGER**](#9-roger-custom-and-sound) | [**Read, write and backups**](#4-reading-the-radio-and-writing-it-back) |

## 📑 Contents

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [1. Before you start](#1-before-you-start)
- [2. Connecting to the radio](#2-connecting-to-the-radio): [The first time](#21-the-first-time) · [The radios used before](#22-the-radios-used-before) · [A firmware the app does not know](#23-a-firmware-the-app-does-not-know) · [The demo, with no radio](#24-the-demo-with-no-radio)
- [3. Remote control](#3-remote-control): [The keys](#31-the-keys) · [PTT](#32-ptt) · [The Radio screen switch](#33-the-radio-screen-switch) · [When the link drops](#34-when-the-link-drops)
- [4. Reading the radio and writing it back](#4-reading-the-radio-and-writing-it-back)
- [5. Channels](#5-channels): [The list and the search](#51-the-list-and-the-search) · [Creating and editing](#52-creating-and-editing) · [Several at once](#53-several-at-once) · [The tools](#54-the-tools)
- [6. Banks](#6-banks)
- [7. AM/FM/SSB radio](#7-amfmssb-radio)
- [8. Settings](#8-settings)
- [9. ROGER CUSTOM and SOUND](#9-roger-custom-and-sound)
- [10. Boot logo](#10-boot-logo)
- [11. Backups](#11-backups)
- [12. Receive alert](#12-receive-alert)
- [13. Ads and privacy](#13-ads-and-privacy)
- [14. Common problems](#14-common-problems)
- [15. What only the Windows one does](#15-what-only-the-windows-one-does)
<!-- /indice -->

## 1. Before you start

- **The phone:** Android 8.0 or newer, 64-bit, with Bluetooth. The language follows Android's: Portuguese, or English on the
  others.
- **The radio** must be running the **TEMPRA firmware**, **V4.3T** or later (the newest, V4.7T, is best). With the stock one the
  app does not find the radio. **The phone does not flash firmware:** that is done once, over the cable, with Tempra Link for
  Windows or with BinTalk ([how to flash it](gravar.en.md)).
- **The radio's Bluetooth:** in **MENU > SYSTEM > BLUETOOTH > ON**. It then shows up as **BJ8300-TEMPRA**. **Do not pair it** in
  Android's settings: the app is what connects.
- **No radio around?** The [demo](#24-the-demo-with-no-radio) opens the whole app with a simulated radio.

## 2. Connecting to the radio

### 2.1 The first time

1. Turn **BLUETOOTH** on in the radio and open the app.
2. Tap **Search for the radio**. Android asks for the **nearby devices** permission: accept it. On Android 11 or older it asks
   for location instead, because there the system only allows searching for Bluetooth devices with it; the app does not use your
   location.
3. The search takes 6 seconds. Tap the radio under **Found now**, and the app opens on the remote control.
4. Go to the **More** tab and tap [**Read from radio**](#4-reading-the-radio-and-writing-it-back), to see and change the channels
   and the settings.

### 2.2 The radios used before

After the first time, the radio stays under **Used before**: when you open the app, just tap it to connect, with no search. The app
keeps it after a few seconds in the remote control, or after a reading or writing that worked. For each one:

- **Nickname** gives it a name ("the one in the car"), handy if you have more than one: they are all called BJ8300-TEMPRA.
- **Forget** takes the radio off the list. The backups stay.

To use another radio, tap **More > Change radio**. The memory you read belongs to the previous radio and does not move to the other
one; to take the channels from one radio to another, use a [backup](#11-backups).

### 2.3 A firmware the app does not know

The app works with the TEMPRA versions it knows. With one newer than itself, it warns you and offers the Play Store, for you to
update the app. With an older one, it warns you and offers the release page, because the firmware is flashed over the cable, on
the PC.

### 2.4 The demo, with no radio

**Demo, no radio**, at the bottom of the connection screen, opens the app with a simulated BJ-8300: the screen with the signal
moving, channels, banks and settings. Reading and writing work on it, and nothing goes to any radio.

## 3. Remote control

<p align="center"><img src="../imagens/celular-remoto-en.png" alt="The remote control on the phone" width="300"></p>

It is the **Radio** tab: the front of the radio on the phone, with **its screen live**. The phone's screen does not turn off while
this tab is open.

### 3.1 The keys

They are all there: **MENU/OK**, **▲**, **▼**, **EXIT**, the digits, **\***, **#**, **PF2** and **PF3**. They work like the radio's:
a tap is the short press, and **holding for 1 second is the long one**. On the **KSUN HF123D**, with **SYSTEM > KEYPAD** on HF123D,
**VFO/MR** and **A/B** show up too.

### 3.2 PTT

**Hold to transmit** and release to stop. The audio is the radio's: you speak into its microphone and listen on its speaker. PTT
releases by itself when you leave the tab or the app leaves the screen, and, if the link drops, the radio itself releases it within
1 second.

> [!WARNING]
> The phone's PTT **really transmits**. Only use it with the antenna on the radio and within your licence.

### 3.3 The Radio screen switch

At the top right. When off, it **turns the radio's screen off** and saves its battery. On the phone the screen keeps showing.

### 3.4 When the link drops

The app says so and reconnects by itself. If it cannot, the message stays on the display: tap it to try again. What happened is
kept in [**More > Log**](#14-common-problems).

### 3.5 Morse TX over Bluetooth

With the radio connected and showing its main screen, tap **Morse TX** on the app's **Radio** tab. Enter up to
37 characters and confirm. The radio sends the message over FM (MCW) at the speed and pitch set under
**MORSE > SPEED** and **MORSE > TONE**. **Stop Morse** cancels a send in progress.

This feature requires firmware with Bluetooth Morse TX support. The app reports when the radio confirms the send.
The message stays in RAM and leaves the radio's saved Morse message and settings intact.

### 3.6 Iambic keying over Bluetooth

Connect to the radio, leave it on its main screen, and open **More → Iambic Keyer**. The screen shows the radio display,
two touch paddles, and the **QSK**, **Keyer**, and **Reverse** controls. Touch both paddles to alternate dits and dahs.
**Keyer** cycles through **Iambic A**, **Iambic B**, and **Off**. **Reverse** swaps the two paddles.

The screen opens in speaker-only practice with **QSK Off**. **QSK On** plays the tone through the radio's speaker
and sends it on the selected transmit frequency using the radio's **MORSE → TX MODE** setting.
The radio supplies the timing and pitch from **MORSE → SPEED** and **MORSE → TONE**.
In CW mode, **MORSE → QSK DELAY** controls how long the radio waits for the next element before returning to receive.
The screen's keyer settings are temporary. Bluetooth paddles require the matching firmware build.

## 4. Reading the radio and writing it back

<p align="center"><img src="../imagens/celular-mais-en.png" alt="The More tab" width="300"></p>

1. **More > Read from radio.** It brings the channels, the banks, the settings, the texts and the radio memories. On a radio with 77
   channels it took about 20 seconds. Each reading keeps a [backup](#11-backups) by itself.
2. **Change what you like** in the Channels and Settings tabs. Nothing goes to the radio until you write, and **Undo the last
   change** takes back one at a time.
3. **Write**, the amber button at the top, which shows when there are changes, or **More > Write to radio**. The app says how many
   changes will go and asks first. The radio is muted while writing.
4. If the **banks** changed, turn the radio off and on: it builds them when it turns on.

- **If the radio changed after the reading** (someone edited a channel on it, for example), the app writes nothing and asks you to
  read it again, so that nothing is overwritten.
- **Changes are not lost** if Android closes the app: when you connect again, it asks whether you want to go on with them.

## 5. Channels

<p align="center"><img src="../imagens/celular-canais-en.png" alt="The Channels tab" width="300"></p>

### 5.1 The list and the search

The **Channels** tab shows the channels that were read, with the search at the top (by name, number or frequency). Its first lines
are **New channel**, the [**Banks**](#6-banks), the [**AM/FM/SSB radio**](#7-amfmssb-radio) and the **Tools**.

### 5.2 Creating and editing

- **New channel:** on any empty number you like. To put one on a number already taken, open the channel that is there and tap **Put a
  new channel here**: it and the ones right below move down one position.
- **Tap a channel** to edit it: name (up to 12 characters), receive and transmit frequencies in MHz (an empty transmit makes a
  receive-only channel), CTCSS and DCS tones, power, bandwidth, modulation, scan, busy lock, DTMF and banks.
- On the same page: change the number, duplicate and delete, with or without moving up the ones below.

### 5.3 Several at once

**Press and hold a channel** and tap the others (or **Tools > Select several channels**). With them selected:

- **Edit the selected:** power, tones, banks and the rest, in all of them at the same time.
- **Copy**, and then **Tools > Paste**, from the number you choose.
- **Delete**, leaving the numbers empty or moving up the channels below.

### 5.4 The tools

- **Show the empty numbers:** a tap on one of them creates a channel there.
- **Compact:** the channels become 1, 2, 3..., with no gaps.
- **CHIRP CSV:** **Import**, **Save** to a file or **Share**.

## 6. Banks

<p align="center"><img src="../imagens/celular-bancos-en.png" alt="The banks on the phone" width="300"></p>

In **Channels > Banks**: the radio's [16 banks](radio.en.md#3-banks). For each one, its name, its channels and the watches it is on
for (A, B and C). You can change their order and create the banks from the stock zones. A channel's banks can also be chosen on its
own page, or in several channels at once.

## 7. AM/FM/SSB radio

In **Channels**: the AM, FM and SSB radio memories, with name, frequency and, where it applies, bandwidth and BFO. They are the same
as in the [AM/FM/SSB radio](tempra-link.en.md#6-amfmssb-radio) page of Tempra Link for Windows.

## 8. Settings

<p align="center"><img src="../imagens/celular-ajustes-en.png" alt="The settings folders" width="300"></p>

The **radio's whole menu**, in the same folders and with the same names, with a search that looks in all of them. What each item does
is in [Radio features](radio.en.md). Here you use the phone's keyboard for what is hard to type on the radio: the APRS and Morse
texts, the DTMF codes, the VFO frequencies and the repeater offset. Whatever you changed stays amber until you write it.

## 9. ROGER CUSTOM and SOUND

<p align="center"><img src="../imagens/celular-roger-en.png" alt="ROGER on the phone" width="300"></p>

In **Settings > TX**, the sounds the radio plays when you release PTT. The **ROGER** item, on the same page, chooses which one it uses.

- **CUSTOM 1, 2 and 3:** melodies of up to 32 notes and 3 seconds. Start from one of the **Presets**, **import from a MIDI or sound**
  (with the part you choose) or build it note by note, and **listen on the phone** before writing.
- **SOUND 1, 2 and 3:** up to 3 seconds of your own **MP3 or WAV**. It needs firmware **V4.6T** or newer. The sound goes to the radio
  with a button of its own, on its page, and not with the channels' Write.

## 10. Boot logo

In **More > Boot logo**, the picture the radio shows when it turns on:

1. **Read from radio** and **Save as PNG**, to keep the one that is on it.
2. **Choose a picture** from the phone (PNG or JPG). Set the **framing** (whole, with bars, or filling the screen) and **rotate** it
   if needed. What you see is what goes to the radio.
3. **Write to radio.** It needs firmware **V4.6T** or newer.

## 11. Backups

In **More > Backups**:

- **Automatic:** each reading keeps one, and the 30 newest stay.
- **Keep a backup now:** with the name you give it. These only go away if you delete them.
- **Save to a file** (in Documents or on Drive) or **Share**, to another phone or to the PC.
- **Open a backup:** one of those kept or a file from outside. The format, `.tempra`, is the same as in Tempra Link for Windows: what
  you keep in one opens in the other.
- **Restore:** with the backup open, **Write to radio** puts on the radio everything that differs. The radio's calibration stays as
  it is.

The backups live in the app's folder, which **Android deletes when you uninstall it**. Save the important ones to a file.

## 12. Receive alert

In **More > Receive alert**, the phone tells you when the radio receives, with the remote control open. Choose the **side** (any, A, B
or C) and whether the alert has a **sound**. It comes off, and Android only asks for the notification permission when you turn it on.

## 13. Ads and privacy

- **The app is free and shows ads:** when it opens (any tap on the screen cancels it), after reading and after writing. Always at least
  3 minutes apart, and **never in the remote control**. The first two times you open the app there are none.
- **24 hours with no ads:** in **More**, watch a video to the end. Another video adds 24 more hours.
- **With no internet**, a 5-second notice takes the place of the ad after reading or writing. Whatever you did on the radio is already
  done when it shows, and the whole app works with no internet.
- **There is no sign-up and no login.** The channels and the backups stay on the phone and on the radio. What Google's ads use is in the
  [privacy policy](https://tempraturbo.com.br/tempralink/privacidade.html), which also opens from **More**.

## 14. Common problems

- **"No radio found":** check that the radio's **SYSTEM > BLUETOOTH** is ON, that the phone's Bluetooth is on and that the radio is
  near. The firmware must be TEMPRA V4.3T or newer: with an earlier one the radio shows up under another name and the app does not
  list it.
- **The app does not search:** the nearby devices permission is missing. It is given in Android's Settings, on the app's page.
- **The radio does not show up, or shows up and does not connect:** it must not be connected to or paired with another phone or
  computer. Close Tempra Link on the PC, remove the radio from the other device's paired list, turn the radio's **BLUETOOTH** off and
  on, and try again.
- **The cable stopped answering after Bluetooth:** turn the radio off and on ([why](tempra-link.en.md#13-bluetooth-experimental)).
- **To ask for help:** **More > Log** keeps what happened on the connection, and its **Share** sends the text. Open an
  [issue](https://github.com/tempraturbo/BajetonBJ8300/issues) with it and with the app's version, which is in **More > About**.

## 15. What only the Windows one does

- **Flash the radio's firmware**, and go back to stock.
- Use the programming **cable**.
- The ROGER CUSTOM **piano**, and editing the channels like a spreadsheet.

Its manual: [Tempra Link for Windows](tempra-link.en.md). The app's code is in
[tempralink/celular](../../tempralink/LEIAME.md#o-app-do-celular-android), and whoever has Delphi can build it.
