# Bajeton BJ-8300, BJ-7800 and KSUN HF123D — TEMPRA firmware V4.8T

<p align="center">
  <a href="README.md"><img src="docs/imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

New firmware for the **Baojie/Bajeton BJ-8300** radio, built by reverse engineering the stock V0.12 firmware: a
**folder menu**, **triple watch**, **APRS and Morse**, **16 channel banks**, a **new screen** across the whole radio and
**remote control from the PC**. It comes with **Tempra Link**, the program that flashes the firmware and programs the
radio over the cable. The "T" in the version stands for **Tempra**.

**📟 Got a KSUN HF123D or a Bajeton BJ-7800?** They are the same radio with more keys on the front, and this firmware is for them too:
[the KSUN HF123D](#-ksun-hf123d-the-same-firmware-works) and [the BJ-7800](#-bj-7800-the-same-firmware-not-tested-yet).

<p align="center">
  <a href="https://github.com/tempraturbo/BajetonBJ8300/releases/latest"><img src="https://img.shields.io/badge/Download%20V4.8T-2ea44f?style=for-the-badge&logo=github&logoColor=white" alt="Download V4.8T"></a>
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Android%20app-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="The Android app, on the Play Store"></a>
  <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/English"><img src="https://img.shields.io/badge/Full%20documentation-0969da?style=for-the-badge&logo=bookstack&logoColor=white" alt="Full documentation"></a>
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="https://img.shields.io/badge/Donate%20with-PayPal-00457C?style=for-the-badge&logo=paypal&logoColor=white" alt="Donate with PayPal"></a>
</p>

> [!TIP]
> **💚 This project is free, and it lives on donations.** If your BJ-8300 got better with it, buy the project a coffee:
> every donation means time for new features, gear to test on and the next version coming out.
> [**Donate with PayPal**](https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6) · [the QR code](#-support-the-project)

### 📑 On this page

- [📻 What the radio gets](#-what-the-radio-gets)
- [💻 Tempra Link: the radio from the PC](#-tempra-link-the-radio-from-the-pc)
- [📱 **Tempra Link on the phone: the radio from Android**](#-tempra-link-on-the-phone-the-radio-from-android)
- [📥 How to flash the firmware](#-how-to-flash-the-firmware-step-by-step): [with Tempra Link](#-with-tempra-link-automatic) or [with BinTalk](#-with-bintalk-the-factory-flasher)
- [📟 **KSUN HF123D: the same firmware works**](#-ksun-hf123d-the-same-firmware-works)
- [📟 **BJ-7800: the same firmware, not tested yet**](#-bj-7800-the-same-firmware-not-tested-yet)
- [🔌 How to use CHIRP](#-how-to-use-chirp-with-this-firmware)
- [📖 Full documentation](#-full-documentation)
- [💚 Support the project](#-support-the-project)
- [📜 Credits and licence](#credits-and-licence)

> [!NOTE]
> **🎉 New in V4.8T:** the **[Morse keyer](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#11-5-tx-keyer)**, to key by hand on PTT and PF2, practising on the speaker or
> transmitting (contributed by Hazok652); the **Morse and APRS chats** in Tempra Link, on the PC and on the phone, over Bluetooth; the messages you
> send kept on the radio, in cyan; the same firmware on the **[BJ-7800](#-bj-7800-the-same-firmware-not-tested-yet)**, with its **BAND** key, which
> can also go on a side key of the other two; and **Tempra Link 1.8**, which goes back to the factory firmware of all three radios.
> [Everything that changed](https://github.com/tempraturbo/BajetonBJ8300/wiki/Versions)

<a id="coming-from-another-version"></a>
<a id="coming-from-v45t"></a>

> [!IMPORTANT]
> **Already on TEMPRA? First update Tempra Link to 1.8 and flash V4.8T with it.** 1.7 only knows versions up to V4.7T, and
> 1.5 and earlier do not accept its file, which is bigger. Two ways:
>
> 1. **✅ Recommended: with Tempra Link 1.8.** When it opens, the one you already have shows **There is a new Tempra Link:
>    version 1.8** at the top: click **Update...** and **Yes**, and it downloads 1.8, checks it, replaces itself with it
>    and opens again (or download `TempraLink-BJ8300_v1.8.exe` from the [V4.8T release](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)). Then, on the Firmware page, **Download and flash V4.8T**.
> 2. **Or flash V4.8T with BinTalk**, the stock flasher, with `BJ8300_BANK_v4.8T.anc` from the release.

---

## 📻 What the radio gets

| | | |
|:---:|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#11-5-tx-keyer"><img src="docs/imagens/tela-morse-qsk.png" alt="The Morse keyer transmitting" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#10-messages"><img src="docs/imagens/tela-aprs-enviada.png" alt="The messages you send, in cyan" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-BJ-7800"><img src="docs/imagens/tela-keypad-aviso-7800.png" alt="The BJ-7800 KEYPAD" width="260"></a> |
| 🆕 [**Morse keyer** on PTT and PF2](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#11-5-tx-keyer) | 🆕 [**Morse and APRS chats** on the PC and the phone](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#10-messages) | 🆕 [**Also on the BJ-7800,** with BAND](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-BJ-7800) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-style"><img src="docs/imagens/tela-tema-blue.png" alt="The BLUE theme" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-3-theme"><img src="docs/imagens/tela-tema-purple.png" alt="The PURPLE theme" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-2-s-meter"><img src="docs/imagens/tela-tema-pink.png" alt="The PINK theme" width="260"></a> |
| [**STYLE:** the radio in your colour](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-style) | [**8 themes,** and NIGHT for the dark](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-3-theme) | [**S-meter and frequency** your way](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#15-2-s-meter) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-7-waterfall"><img src="docs/imagens/tela-waterfall.png" alt="WATERFALL" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#16-5-keypad"><img src="docs/imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#9-7-quick-access"><img src="docs/imagens/tela-quick-access.png" alt="QUICK ACCESS" width="260"></a> |
| [**A faster WATERFALL**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-7-waterfall) | [**Also on the KSUN HF123D**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#16-5-keypad) | [**QUICK ACCESS:** 5 shortcuts one key away](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#9-7-quick-access) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-6-sstv"><img src="docs/imagens/tela-sstv.png" alt="SSTV" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-4-signal-info"><img src="docs/imagens/tela-signal-info.png" alt="SIGNAL INFO" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-tools"><img src="docs/imagens/tela-tools.png" alt="The TOOLS folder" width="260"></a> |
| [**SSTV** through the microphone](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-6-sstv) | [**SIGNAL INFO:** signal, SNR and TRACK](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-4-signal-info) | [**TOOLS:** the tools in one place](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-tools) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#-the-main-screen"><img src="docs/imagens/tela-inicio.png" alt="The new main screen" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#-using-the-menu"><img src="docs/imagens/tela-menu-pastas.png" alt="The folder menu" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#20-watch"><img src="docs/imagens/tela-triple-c.png" alt="TRIPLE" width="260"></a> |
| [**New screen**, with the S-meter](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#-the-main-screen) | [**Menu in 20 folders**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#-using-the-menu) | [**TRIPLE:** three frequencies](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#20-watch) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#1-3-messages"><img src="docs/imagens/tela-aprs-rx.png" alt="APRS" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#11-1-messages"><img src="docs/imagens/tela-morse-messages.png" alt="Morse" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#3-banks"><img src="docs/imagens/tela-banks-canais.png" alt="The channel banks" width="260"></a> |
| [**APRS:** messages and position](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#1-3-messages) | [**Morse:** reads, sends and keys by hand](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#11-1-messages) | [**16 channel banks**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#3-banks) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-5-spectrum"><img src="docs/imagens/tela-espectro.png" alt="The spectrum" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#19-1-roger"><img src="docs/imagens/tela-roger-custom.png" alt="ROGER CUSTOM" width="260"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#2-2-eq-bass"><img src="docs/imagens/tela-eq.png" alt="The EQ" width="260"></a> |
| [A faster **spectrum**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#18-5-spectrum) | [**ROGER CUSTOM**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#19-1-roger) | [**EQ** on RX and TX](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features#2-2-eq-bass) |

**And more:** side keys with every function and the PTT of watches B and C, the squelch by SNR or only on voice (SQL folder), ROGER with three melodies and three MP3 or WAV
sounds, RX WAKE, the logo written over the cable, SYSTEM > MEMORY, an S-meter from S1 to S9+60, the AM, FM and SSB radio memories with names, a scramble that talks to the
Baofeng UV-17L, a scan at one channel every 60 ms with THRESHOLD, microphone compressor and AGC, crystal fine tuning,
screen brightness, a full C side, remote control over the cable and Bluetooth and the cable speed in the menu.
**[Every feature, explained in the wiki →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features)**

---

## 💻 Tempra Link: the radio from the PC

The Windows program that comes with this firmware. It **flashes the firmware by itself** (from the stock one to TEMPRA,
with nothing to download by hand) and then programs the whole radio over the cable. A single `.exe`, nothing to install.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#9-remote-control"><img src="docs/imagens/tempralink-remoto-en.png" alt="The remote control, with the radio's screen on the PC" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#4-channels"><img src="docs/imagens/tempralink-canais-en.png" alt="The channels, like a spreadsheet" width="430"></a> |
| [**Remote control:** the radio's screen, keypad and PTT on the PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#9-remote-control) | [**Channels:** all 960, like a spreadsheet](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#4-channels) |
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#73-roger-custom"><img src="docs/imagens/tempralink-roger-en.png" alt="ROGER CUSTOM, composed on a piano" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#8-boot-logo"><img src="docs/imagens/tempralink-logo-en.png" alt="The radio's boot logo" width="430"></a> |
| [**ROGER CUSTOM:** your own end-of-transmission beep, composed on a piano](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#73-roger-custom) | [**Boot logo:** what the radio shows when it turns on, read and saved on the PC](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#8-boot-logo) |

- 🔥 **Flashes the firmware:** downloads the right version from GitHub, checks it and flashes it over the cable; and goes back to the
  stock one of the BJ-8300, the KSUN HF123D or the BJ-7800.
- 📻 **Channels and banks:** like a spreadsheet (paste into many cells, type, move and insert rows), CHIRP's CSV,
  each watch's banks and the **AM/FM/SSB radio memories**, with names.
- ⌨️ **The PC keyboard** on the remote control: the arrows, digits, MENU, EXIT and PTT.
- 💬 **Messages:** the radio's Morse and APRS chats, to read and answer over Bluetooth.
- ⚙️ **Settings:** the radio's menu, the VFOs, the APRS and Morse texts and DTMF.
- 🎵 **ROGER CUSTOM and SOUND:** three melodies composed on a piano (or imported from MIDI and sound) and three
  MP3 or WAV sounds, played at the end of the over.
- 💾 **A backup** of every reading, and it **updates itself** from GitHub.
- 📱 **On the phone too:** [the Android app](#-tempra-link-on-the-phone-the-radio-from-android), over Bluetooth.

**[⬇️ Download Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)** ·
**[📖 The manual, with every screen](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual)**

---

## 📱 Tempra Link on the phone: the radio from Android

Tempra Link is an app too, **free on the Play Store**. Over Bluetooth, with no cable at all, the phone becomes the radio's
**remote control**, with its screen live, shows the Morse and APRS messages and programs everything: channels, banks and settings.

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink"><img src="https://img.shields.io/badge/Get%20it%20on%20the%20Play%20Store-01875f?style=for-the-badge&logo=googleplay&logoColor=white" alt="Get Tempra Link on the Play Store" height="44"></a>
</p>

| | | | |
|:---:|:---:|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#3-remote-control"><img src="docs/imagens/celular-remoto-en.png" alt="The remote control on the phone, with the radio's screen" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#6-channels"><img src="docs/imagens/celular-canais-en.png" alt="The channels on the phone" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#7-banks"><img src="docs/imagens/celular-bancos-en.png" alt="The banks on the phone" width="170"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#10-roger-custom-and-sound"><img src="docs/imagens/celular-roger-en.png" alt="ROGER on the phone" width="170"></a> |
| [**Remote&nbsp;control**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#3-remote-control) | [**Channels,&nbsp;search**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#6-channels) | [**The&nbsp;16&nbsp;banks**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#7-banks) | [**Your&nbsp;own&nbsp;ROGER**](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android#10-roger-custom-and-sound) |

- 🎛️ **The radio in your hand, from a distance:** its screen live, every key and PTT.
- 💬 **Morse and APRS messages** as a chat, and the **Morse keyer** with its paddles on the screen (with firmware V4.8T).
- 📻 **Channels and banks:** create, search, duplicate and change several at once, CHIRP's CSV and the AM, FM and SSB memories.
- ⚙️ **The radio's whole menu**, with a search, and the texts typed on the phone's keyboard.
- 🎵 **ROGER and boot logo:** your melody, up to 3 seconds of an MP3 or WAV, and your picture.
- 💾 **Backups** that also open in Tempra Link for Windows.
- 🔔 **An alert on the phone** when the radio receives.
- 🧪 **No radio around?** The demo opens the whole app with a simulated radio.

> [!IMPORTANT]
> The radio must be running **TEMPRA firmware V4.3T or newer**, with **SYSTEM > BLUETOOTH** ON. The phone does not flash
> firmware: that is done once, over the cable, [on the PC](#-how-to-flash-the-firmware-step-by-step). It works with the BJ-8300,
> the BJ-7800 and the KSUN HF123D, on Android 8.0 or newer, 64-bit.

**[⬇️ Get it on the Play Store](https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink)** ·
**[📖 The app manual, with the screens](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android)**

---

## 📥 How to flash the firmware, step by step

> [!WARNING]
> **Already on TEMPRA?** First update Tempra Link to **1.8** and flash V4.8T with it, or flash it with BinTalk.
> [The details](#coming-from-another-version)

**From the stock firmware to TEMPRA in about 3 minutes**, over the radio's USB programming cable (the CH340 one, the
same the stock CPS uses). Two ways:

### 🚀 With Tempra Link: automatic

1. Download and open `TempraLink-BJ8300_v1.8.exe`, from the [V4.8T release](https://github.com/tempraturbo/BajetonBJ8300/releases/latest).
2. With the radio on and the cable plugged into the PC, click **Read from radio**. Seeing the stock firmware, it offers
   to download and flash V4.8T: **Yes**.
3. When it asks, turn the radio off and turn it on holding **PTT2 + the shortcut key**, until `UPDATE` shows, and
   confirm.
4. Wait for the flashing to finish, which takes about 3 minutes on average, and then turn the radio off and on:
   `SYSTEM > VERSION` shows `Firmware: V4.8T`.

| | |
|:---:|:---:|
| <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Flashing-the-firmware#-option-1-with-tempra-link-automatic"><img src="docs/imagens/tempralink-fabrica-en.png" alt="With the stock firmware, it offers V4.8T" width="430"></a> | <a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#111-flashing-the-firmware-step-by-step"><img src="docs/imagens/tempralink-gravando-en.png" alt="Flashing in progress" width="430"></a> |
| [It sees the stock firmware and offers V4.8T](https://github.com/tempraturbo/BajetonBJ8300/wiki/Flashing-the-firmware#-option-1-with-tempra-link-automatic) | [Flashing: the red bar until the end](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual#111-flashing-the-firmware-step-by-step) |

### 🔧 With BinTalk: the factory flasher

1. Download `BJ8300_BANK_v4.8T.anc` and `BinTalk-V1.1.zip` from the [V4.8T release](https://github.com/tempraturbo/BajetonBJ8300/releases/latest),
   and open `BinTe ANC Bootloader.exe`.
2. Pick the `.anc`, the cable's COM port and **115200**.
3. Turn the radio off and turn it on holding **PTT2 + the shortcut key**, until `UPDATE` shows, and click **Update**.
4. Wait for `Finish` and turn the radio off and on.

Channels, settings and calibration are not touched by flashing, and UPDATE mode runs before any modified part: you can
go back to stock whenever you want. **[The full step by step: the cable driver, what to do if it fails and going back
to stock →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Flashing-the-firmware)**

---

## 📟 KSUN HF123D: the same firmware works

<p align="center"><a href="https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-KSUN-HF123D"><img src="docs/imagens/tela-keypad.png" alt="SYSTEM > KEYPAD, with the three radios" width="300"></a></p>

The **KSUN HF123D** is a BJ-8300 under another name: inside it is the same radio, and the file to flash is the same.
**The only difference is two more keys on its front, VFO/MR and A/B.**

| | BJ-8300 | KSUN HF123D |
|---|:---:|:---:|
| The cable, UPDATE mode and the TEMPRA file | the same | the same |
| **VFO/MR** and **A/B** keys on the front | no | **yes** |
| What to pick in **SYSTEM > KEYPAD** | BJ-8300 (the default) | **HF123D** |
| Factory firmware, to go back | V0.12 | V0.09 |

**To use it on the KSUN HF123D:**

1. In Tempra Link, on the **Firmware** page, click **Download and flash V4.8T** and follow the
   [flashing steps](#-how-to-flash-the-firmware-step-by-step).
2. On the radio, open **SYSTEM > KEYPAD**, pick **HF123D** and confirm with OK. Done: VFO/MR and A/B start working.

**To go back to the factory firmware:** **Firmware** page → **Back to factory...** → **KSUN HF123D (V0.09)**.

TEMPRA has already been flashed to an HF123D and it worked, with the BJ keys. The HF123D option and going back to V0.09
have not been tested on one yet. **[What each key does, and the full step by step →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-KSUN-HF123D)**

---

## 📟 BJ-7800: the same firmware, not tested yet

The **Bajeton BJ-7800** is a BJ-8300 with three more keys on the front: **VFO/MR**, **A/B** and **BAND**, which jumps from band to band. The file
to flash is the same, and so are the steps: at the end, pick **BJ-7800** in **SYSTEM > KEYPAD**. To go back: **Back to
factory...** → **BJ-7800 (V0.17)**.

> [!WARNING]
> **Nobody has flashed it to a BJ-7800 yet.** It was made from its factory firmware, which uses the same circuit, and tested on the PC.
> **[What is known, what each key does and the step by step →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-BJ-7800)**

---

## 🔌 How to use CHIRP with this firmware

Load the `bj8300_v4.8TEMPRA.py` module from the [V4.8T release](https://github.com/tempraturbo/BajetonBJ8300/releases/latest)
into CHIRP (**File → Load Module**, with developer mode on) and pick **Bajeton → BJ8300_v4.8TEMPRA**. CHIRP's stock models
(Bajeton BJ7800 and Radtel RT-920) do not work with this firmware. **[The step by step →](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-CHIRP)**

---

## 📖 Full documentation

> [!IMPORTANT]
> **Every feature of the radio and of Tempra Link is explained in detail, with the screens, in the
> [📖 project wiki](https://github.com/tempraturbo/BajetonBJ8300/wiki/English).**

| | |
|---|---|
| 📻 **[Radio features](https://github.com/tempraturbo/BajetonBJ8300/wiki/Radio-features)** | the radio's manual: the keypad and shortcuts, the main screen, the menu and every item of the 20 folders |
| 💻 **[Tempra Link](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-manual)** | the manual, in the order of the program's pages, with the screens |
| 📱 **[Tempra Link on Android](https://github.com/tempraturbo/BajetonBJ8300/wiki/Tempra-Link-on-Android)** | the phone app: connecting, the remote control, the messages, the channels, the settings and the backups |
| 📥 **[Flashing the firmware](https://github.com/tempraturbo/BajetonBJ8300/wiki/Flashing-the-firmware)** | both ways, the cable driver, errors and going back to stock |
| 📟 **[On the KSUN HF123D](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-KSUN-HF123D)** | the keys, how to flash it and how to go back to its factory firmware |
| 📟 **[On the BJ-7800](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-it-on-the-BJ-7800)** | the same, with the BAND key (not tested on one yet) |
| 🔌 **[CHIRP](https://github.com/tempraturbo/BajetonBJ8300/wiki/Using-CHIRP)** | the module, the banks in CHIRP and how the driver works |
| 🗂️ **[Releases](https://github.com/tempraturbo/BajetonBJ8300/wiki/Versions)** and **[changelog](docs/changelog.md)** | every version, what changed and why, and everything that changed since V0.12 |
| 🔬 **[Reverse engineering](docs/reverse-engineering.md)** | how the stock firmware was opened and modified |
| 🛠️ **[Development](https://github.com/tempraturbo/BajetonBJ8300/wiki/Development)** | building, the cable tools, the space budget and the repository layout |

---

## 💚 Support the project

This firmware came out of many hours of reverse engineering: the stock firmware opened byte by
byte, with no vendor documentation at all, every routine mapped in the disassembly, and 49
versions, nearly all of them flashed and tested on a real radio, until the new screen and triple
watch. Everything here is, and will stay, **free**, to use, study and modify.

If your BJ-8300 got better — the banks sorted out your channels, TRIPLE watches three frequencies,
the scramble now talks to your friend's Baofeng, the spectrum got faster —, consider buying the project a coffee. Any amount
helps: it means time for new features, gear to test on, and the next version coming out.

<p align="center">
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="https://img.shields.io/badge/Donate%20with-PayPal-00457C?style=for-the-badge&logo=paypal&logoColor=white" alt="Donate with PayPal"></a>
  <br><br>
  <a href="https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6"><img src="docs/imagens/doacao-paypal.png" alt="QR code to donate with PayPal" width="128"></a>
  <br>
  <sub>Point your phone's camera at the QR code, or click the button.</sub>
</p>

**Thank you!** Every donation is a sign that it is worth carrying on. 📻

---

## Credits and licence

- The **Morse keyer** (the paddles, modes A and B, CW and sending over Bluetooth) was born from
  [PR #6](https://github.com/tempraturbo/BajetonBJ8300/pull/6), by **Hazok652**, under the same MIT licence. Thank you!
- The CHIRP driver **derives** from `chirp/drivers/radtel_rt900.py` (Copyright 2025, 2026 Fred
  Trimble; 2024 Pavel Moravec, OK2MOP; 2023 Jim Unroe), distributed under **GPL-2.0-or-later** —
  the same licence applies to it.
- The stock firmware (and its part inside the `.anc` releases), the BinTe flasher, the CH340
  driver (WCH), the JieLi compiler (`tools/jl-toolchain-2.5.3`) and the `bajeton` logo belong to their makers and are kept here only for
  reproducibility and recovery.
- The documents in `docs/referencias/` (Beken's and Skyworks' manuals, an excerpt of fagci's
  firmware and armel's SSTV app, the latter under **Apache-2.0**) belong to their makers and
  authors, each under its own terms ([list](docs/referencias/README.en.md)).
- Everything else (bank code, scripts, tools, Tempra Link and documentation) is by **tempraturbo**, under the
  **[MIT](LICENSE)** licence (0BSD up to V4.5T): use, copy, modify and distribute it for any purpose, commercial
  ones included, **keeping the copyright notice in [LICENSE](LICENSE)**, which credits tempraturbo and this
  project. What MIT does not cover is listed in [NOTICE](NOTICE).

No warranty of any kind. You are responsible for whatever you flash onto your radio.
