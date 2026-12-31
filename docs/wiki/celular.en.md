# Tempra Link on the phone (Android): the manual

<p align="center">
  <a href="celular.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

**Tempra Link** on the phone controls and programs the radio over Bluetooth, with no cable: the radio's screen live on the
phone, its keys and PTT, the Morse and APRS messages as a chat, the channels, the banks, the settings, ROGER, the boot logo and the
backups. It is free, in English and in Portuguese, and works with the **Bajeton BJ-8300**, the **Bajeton BJ-7800** and the
**KSUN HF123D** running the TEMPRA firmware.

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Get%20it%20on%20the%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Get Tempra Link on the Play Store" height="44"></a>
</p>

<p align="center"><a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="../imagens/celular-destaque-en.png" alt="Tempra Link: control and program the BJ-8300 over Bluetooth" width="760"></a></p>

| | | |
|:---:|:---:|:---:|
| <a href="#3-remote-control"><img src="../imagens/celular-remoto-en.png" alt="The remote control, with the radio's screen" width="240"></a> | <a href="#4-messages"><img src="../imagens/celular-mensagens-en.png" alt="The APRS messages, as a chat" width="240"></a> | <a href="#35-the-morse-keyer"><img src="../imagens/celular-manipulador-en.png" alt="The Morse keyer, with its two paddles" width="240"></a> |
| [**Remote control**](#3-remote-control) | [**Messages**](#4-messages) | [**Morse keyer**](#35-the-morse-keyer) |
| <a href="#6-channels"><img src="../imagens/celular-canais-en.png" alt="The channel list, with the search" width="240"></a> | <a href="#7-banks"><img src="../imagens/celular-bancos-en.png" alt="The 16 channel banks" width="240"></a> | <a href="#5-reading-the-radio-and-writing-it-back"><img src="../imagens/celular-mais-en.png" alt="The More tab: read, write and the backups" width="240"></a> |
| [**Channels**](#6-channels) | [**Banks**](#7-banks) | [**Read, write and backups**](#5-reading-the-radio-and-writing-it-back) |
| <a href="#9-settings"><img src="../imagens/celular-ajustes-en.png" alt="The folders of the radio's settings" width="240"></a> | <a href="#10-roger-custom-and-sound"><img src="../imagens/celular-roger-en.png" alt="ROGER, the melodies and the sounds" width="240"></a> | |
| [**Settings**](#9-settings) | [**ROGER**](#10-roger-custom-and-sound) | |

## 📑 Contents

<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->
- [1. Before you start](#1-before-you-start)
- [2. Connecting to the radio](#2-connecting-to-the-radio): [The first time](#21-the-first-time) · [The radios used before](#22-the-radios-used-before) · [A firmware the app does not know](#23-a-firmware-the-app-does-not-know) · [The demo, with no radio](#24-the-demo-with-no-radio)
- [3. Remote control](#3-remote-control): [The keys](#31-the-keys) · [PTT](#32-ptt) · [The Radio screen switch](#33-the-radio-screen-switch) · [When the link drops](#34-when-the-link-drops) · [The Morse keyer](#35-the-morse-keyer)
- [4. Messages](#4-messages): [Sending](#41-sending) · [What is kept](#42-what-is-kept)
- [5. Reading the radio and writing it back](#5-reading-the-radio-and-writing-it-back)
- [6. Channels](#6-channels): [The list and the search](#61-the-list-and-the-search) · [Creating and editing](#62-creating-and-editing) · [Several at once](#63-several-at-once) · [The tools](#64-the-tools)
- [7. Banks](#7-banks)
- [8. AM/FM/SSB radio](#8-amfmssb-radio)
- [9. Settings](#9-settings)
- [10. ROGER CUSTOM and SOUND](#10-roger-custom-and-sound)
- [11. Boot logo](#11-boot-logo)
- [12. Backups](#12-backups)
- [13. Receive alert](#13-receive-alert)
- [14. Ads and privacy](#14-ads-and-privacy)
- [15. Common problems](#15-common-problems)
- [16. What only the Windows one does](#16-what-only-the-windows-one-does)
<!-- /indice -->

## 1. Before you start

- **The phone:** Android 8.0 or newer, 64-bit, with Bluetooth. The language follows Android's: Portuguese, or English on the
  others.
- **The radio** must be running the **TEMPRA firmware**, **V4.3T** or later (the newest, V4.8T, is best: only
  it has the [messages](#4-messages) and the [keyer](#35-the-morse-keyer)). With the stock one the app does not find the radio. **The phone does not flash firmware:** that is done once, over the cable, with Tempra Link for
  Windows or with BinTalk ([how to flash it](gravar.en.md)).
- **The radio's Bluetooth:** in **MENU > SYSTEM > BLUETOOTH > ON**. It then shows up as **BJ8300-TEMPRA**,
  **HF123D-TEMPRA** or **BJ7800-TEMPRA**, following its [SYSTEM > KEYPAD](radio.en.md#16-5-keypad), and the app finds all three. **Do not
  pair it** in Android's settings: the app is what connects.
- **No radio around?** The [demo](#24-the-demo-with-no-radio) opens the whole app with a simulated radio.

## 2. Connecting to the radio

### 2.1 The first time

1. Turn **BLUETOOTH** on in the radio and open the app.
2. Tap **Search for the radio**. Android asks for the **nearby devices** permission: accept it. On Android 11 or older it asks
   for location instead, because there the system only allows searching for Bluetooth devices with it; the app does not use your
   location.
3. The search takes 6 seconds. Tap the radio under **Found now**, and the app opens on the remote control.
4. Go to the **More** tab and tap [**Read from radio**](#5-reading-the-radio-and-writing-it-back), to see and change the channels
   and the settings.

### 2.2 The radios used before

After the first time, the radio stays under **Used before**: when you open the app, just tap it to connect, with no search. The app
keeps it after a few seconds in the remote control, or after a reading or writing that worked. For each one:

- **Nickname** gives it a name ("the one in the car"), handy if you have more than one: those of the same model share the same Bluetooth name.
- **Forget** takes the radio off the list. The backups stay.

To use another radio, tap **More > Change radio**. The memory you read belongs to the previous radio and does not move to the other
one; to take the channels from one radio to another, use a [backup](#12-backups).

### 2.3 A firmware the app does not know

The app works with the TEMPRA versions it knows. With one newer than itself, it warns you and offers the Play Store, for you to
update the app. With an older one, it warns you and offers the release page, because the firmware is flashed over the cable, on
the PC.

### 2.4 The demo, with no radio

**Demo, no radio**, at the bottom of the connection screen, opens the app with a simulated BJ-8300: the screen with the signal
moving, messages, channels, banks and settings. Reading and writing work on it, and nothing goes to any radio.

## 3. Remote control

<p align="center"><img src="../imagens/celular-remoto-en.png" alt="The remote control on the phone" width="300"></p>

It is the **Radio** tab: the front of the radio on the phone, with **its screen live**. The phone's screen does not turn off while
this tab is open.

### 3.1 The keys

They are all there: **MENU/OK**, **▲**, **▼**, **EXIT**, the digits, **\***, **#**, **PF2** and **PF3**. They work like the radio's:
a tap is the short press, and **holding for 1 second is the long one**. On the [**KSUN HF123D**](ksun-hf123d.en.md) and the
[**BJ-7800**](bj-7800.en.md), with **SYSTEM > KEYPAD** on the right radio, **VFO/MR** and **A/B** show up too, and **BAND** on the
BJ-7800.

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
kept in [**More > Log**](#15-common-problems).

### 3.5 The Morse keyer

<p align="center"><img src="../imagens/celular-manipulador-en.png" alt="The Morse keyer on the phone" width="300"></p>

In **More > Morse keyer**: two paddles on the screen, to send Morse with your fingers. It is the radio's
[TX KEYER](radio.en.md#11-5-tx-keyer), with the sound on its speaker. It needs firmware **V4.8T** or newer and the radio on its main
screen.

- **DIT and DAH:** holding one repeats its element; holding both alternates them.
- **Practice / On the air:** it always opens in **Practice**, and nothing goes on the air. In **On the air**, the radio transmits what you
  key.
- **Mode:** iambic A, iambic B or off. **Reversed** swaps the paddles.
- **The speed, the tone and the way it transmits** are the radio's: SPEED, TONE, TX MODE and QSK DELAY, in the
  [MORSE](radio.en.md#11-morse) folder.
- **None of this is saved on the radio.** When you leave the screen, or if the link drops, it goes back to what it was, with PTT released.

## 4. Messages

<p align="center"><img src="../imagens/celular-mensagens-en.png" alt="The APRS messages on the phone" width="300"></p>

The **Messages** tab shows, as a chat, what the radio receives and sends in **Morse** and in **APRS**: the same messages as on its MESSAGES
screens ([the Morse one](radio.en.md#11-1-messages) and [the APRS one](radio.en.md#1-3-messages)). It needs firmware **V4.8T** or newer.

- **While the tab is in view, the radio stays on its MESSAGES screen,** because it only receives messages with it open. When you leave the
  tab, it closes. If someone closes it on the radio, an amber notice says it stopped receiving, with the **Open again** button.
- **The colours** are the radio's: amber, what arrives for your callsign; cyan, on the right, what you sent. The APRS ones say who they are
  from and to.
- **✓ delivered:** the other side acknowledged your APRS message.
- **Show everything,** in APRS, also brings the positions, the statuses and the acks, which are left out at first.
- **Settings** opens the MORSE or the APRS (SMS) folder of the settings.

### 4.1 Sending

Write up to **37 letters** and tap **Send**: the radio transmits **right away**, on the frequency it is on and on the watch
[TX SIDE](radio.en.md#20-3-tx-side) picks. **Stop** cuts it midway. The box opens with the text saved on the radio, and sending another one
does not change it. Accents are dropped when sending.

- **In APRS,** **To** is the callsign of who receives it. Empty, the text goes to everyone, as a status. Tap a message to answer who sent
  it. The radio needs your callsign in [CALLSIGN](radio.en.md#1-1-callsign).
- **In Morse,** the message goes as a tone in FM, with the radio's SPEED and TONE.
- **A long message** stops at the radio's [TX TIMEOUT](radio.en.md#19-2-tx-timeout): in Morse, 37 letters at 10 wpm take about 40 s.
- **If the radio is busy,** with PTT or a key pressed, nothing goes, and the app says why.

> [!WARNING]
> Send **really transmits**. Only use it with the antenna on the radio and within your licence.

### 4.2 What is kept

The chat lives **on the radio**, in the history of the MESSAGES screens: gone there, gone here. **Hold your finger** on a message to copy
its text. The time is the phone's, on the messages that went by with the tab open.

- **If the link drops, or the app is force-closed, with the tab open,** the radio stays on its MESSAGES screen: its EXIT closes it.

## 5. Reading the radio and writing it back

<a id="4-reading-the-radio-and-writing-it-back"></a>

<p align="center"><img src="../imagens/celular-mais-en.png" alt="The More tab" width="300"></p>

1. **More > Read from radio.** It brings the channels, the banks, the settings, the texts and the radio memories. On a radio with 77
   channels it took about 20 seconds. Each reading keeps a [backup](#12-backups) by itself.
2. **Change what you like** in the Channels and Settings tabs. Nothing goes to the radio until you write, and **Undo the last
   change** takes back one at a time.
3. **Write**, the amber button at the top, which shows when there are changes, or **More > Write to radio**. The app says how many
   changes will go and asks first. The radio is muted while writing.
4. If the **banks** changed, turn the radio off and on: it builds them when it turns on.

- **If the radio changed after the reading** (someone edited a channel on it, for example), the app writes nothing and asks you to
  read it again, so that nothing is overwritten.
- **Changes are not lost** if Android closes the app: when you connect again, it asks whether you want to go on with them.

## 6. Channels

<a id="5-channels"></a>

<p align="center"><img src="../imagens/celular-canais-en.png" alt="The Channels tab" width="300"></p>

### 6.1 The list and the search

The **Channels** tab shows the channels that were read, with the search at the top (by name, number or frequency). Its first lines
are **New channel**, the [**Banks**](#7-banks), the [**AM/FM/SSB radio**](#8-amfmssb-radio) and the **Tools**.

### 6.2 Creating and editing

- **New channel:** on any empty number you like. To put one on a number already taken, open the channel that is there and tap **Put a
  new channel here**: it and the ones right below move down one position.
- **Tap a channel** to edit it: name (up to 12 characters), receive and transmit frequencies in MHz (an empty transmit makes a
  receive-only channel), CTCSS and DCS tones, power, bandwidth, modulation, scan, busy lock, DTMF and banks.
- On the same page: change the number, duplicate and delete, with or without moving up the ones below.

### 6.3 Several at once

**Press and hold a channel** and tap the others (or **Tools > Select several channels**). With them selected:

- **Edit the selected:** power, tones, banks and the rest, in all of them at the same time.
- **Copy**, and then **Tools > Paste**, from the number you choose.
- **Delete**, leaving the numbers empty or moving up the channels below.

### 6.4 The tools

- **Show the empty numbers:** a tap on one of them creates a channel there.
- **Compact:** the channels become 1, 2, 3..., with no gaps.
- **CHIRP CSV:** **Import**, **Save** to a file or **Share**.

## 7. Banks

<a id="6-banks"></a>

<p align="center"><img src="../imagens/celular-bancos-en.png" alt="The banks on the phone" width="300"></p>

In **Channels > Banks**: the radio's [16 banks](radio.en.md#3-banks). For each one, its name, its channels and the watches it is on
for (A, B and C). You can change their order and create the banks from the stock zones. A channel's banks can also be chosen on its
own page, or in several channels at once.

## 8. AM/FM/SSB radio

<a id="7-amfmssb-radio"></a>

In **Channels**: the AM, FM and SSB radio memories, with name, frequency and, where it applies, bandwidth and BFO. They are the same
as in the [AM/FM/SSB radio](tempra-link.en.md#6-amfmssb-radio) page of Tempra Link for Windows.

## 9. Settings

<a id="8-settings"></a>

<p align="center"><img src="../imagens/celular-ajustes-en.png" alt="The settings folders" width="300"></p>

The **radio's whole menu**, in the same folders and with the same names, with a search that looks in all of them. What each item does
is in [Radio features](radio.en.md). Here you use the phone's keyboard for what is hard to type on the radio: the APRS and Morse
texts, the DTMF codes, the VFO frequencies and the repeater offset. Whatever you changed stays amber until you write it.

## 10. ROGER CUSTOM and SOUND

<a id="9-roger-custom-and-sound"></a>

<p align="center"><img src="../imagens/celular-roger-en.png" alt="ROGER on the phone" width="300"></p>

In **Settings > TX**, the sounds the radio plays when you release PTT. The **ROGER** item, on the same page, chooses which one it uses.

- **CUSTOM 1, 2 and 3:** melodies of up to 32 notes and 3 seconds. Start from one of the **Presets**, **import from a MIDI or sound**
  (with the part you choose) or build it note by note, and **listen on the phone** before writing.
- **SOUND 1, 2 and 3:** up to 3 seconds of your own **MP3 or WAV**. It needs firmware **V4.6T** or newer. The sound goes to the radio
  with a button of its own, on its page, and not with the channels' Write.

## 11. Boot logo

<a id="10-boot-logo"></a>

In **More > Boot logo**, the picture the radio shows when it turns on:

1. **Read from radio** and **Save as PNG**, to keep the one that is on it.
2. **Choose a picture** from the phone (PNG or JPG). Set the **framing** (whole, with bars, or filling the screen) and **rotate** it
   if needed. What you see is what goes to the radio.
3. **Write to radio.** It needs firmware **V4.6T** or newer.

## 12. Backups

<a id="11-backups"></a>

In **More > Backups**:

- **Automatic:** each reading keeps one, and the 30 newest stay.
- **Keep a backup now:** with the name you give it. These only go away if you delete them.
- **Save to a file** (in Documents or on Drive) or **Share**, to another phone or to the PC.
- **Open a backup:** one of those kept or a file from outside. The format, `.tempra`, is the same as in Tempra Link for Windows: what
  you keep in one opens in the other.
- **Restore:** with the backup open, **Write to radio** puts on the radio everything that differs. The radio's calibration stays as
  it is.

The backups live in the app's folder, which **Android deletes when you uninstall it**. Save the important ones to a file.

## 13. Receive alert

<a id="12-receive-alert"></a>

In **More > Receive alert**, the phone tells you when the radio receives, with the remote control open. Choose the **side** (any, A, B
or C) and whether the alert has a **sound**. It comes off, and Android only asks for the notification permission when you turn it on.

## 14. Ads and privacy

<a id="13-ads-and-privacy"></a>

- **The app is free and shows ads:** when it opens (any tap on the screen cancels it), after reading and after writing. Always at least
  3 minutes apart, and **never in the remote control, the messages or the keyer**. The first two times you open the app there are none.
- **24 hours with no ads:** in **More**, watch a video to the end. Another video adds 24 more hours.
- **With no internet**, a 5-second notice takes the place of the ad after reading or writing. Whatever you did on the radio is already
  done when it shows, and the whole app works with no internet.
- **There is no sign-up and no login.** The channels and the backups stay on the phone and on the radio. What Google's ads use is in the
  [privacy policy](https://tempraturbo.com.br/tempralink/privacidade.html), which also opens from **More**.

## 15. Common problems

<a id="14-common-problems"></a>

- **"No radio found":** check that the radio's **SYSTEM > BLUETOOTH** is ON, that the phone's Bluetooth is on and that the radio is
  near. The firmware must be TEMPRA V4.3T or newer: with an earlier one the radio shows up under another name and the app does not
  list it. With **SYSTEM > KEYPAD** on HF123D or BJ-7800, the app must be 1.2 or newer.
- **The radio did not answer when connecting:** the app tries again by itself, up to three times. If it still does not work, tap it again.
- **The app does not search:** the nearby devices permission is missing. It is given in Android's Settings, on the app's page.
- **The radio does not show up, or shows up and does not connect:** it must not be connected to or paired with another phone or
  computer. Close Tempra Link on the PC, remove the radio from the other device's paired list, turn the radio's **BLUETOOTH** off and
  on, and try again.
- **The cable stopped answering after Bluetooth:** turn the radio off and on ([why](tempra-link.en.md#14-bluetooth-experimental)).
- **To ask for help:** **More > Log** keeps what happened on the connection, and its **Share** sends the text. Open an
  [issue](https://github.com/tempraturbo/BajetonBJ8300/issues) with it and with the app's version, which is in **More > About**.

## 16. What only the Windows one does

<a id="15-what-only-the-windows-one-does"></a>

- **Flash the radio's firmware**, and go back to stock.
- Use the programming **cable**.
- The ROGER CUSTOM **piano**, and editing the channels like a spreadsheet.

Its manual: [Tempra Link for Windows](tempra-link.en.md). The app's code is in
[tempralink/celular](../../tempralink/LEIAME.md#o-app-do-celular-android), and whoever has Delphi can build it.
