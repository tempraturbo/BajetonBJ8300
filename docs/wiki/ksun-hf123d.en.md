# 📟 On the KSUN HF123D

<p align="center">
  <a href="ksun-hf123d.md"><img src="../imagens/botao-portugues.svg" alt="Versão em português" height="56"></a>
</p>

[📖 Wiki](README.en.md) · [🏠 Home page](../../README.en.md)

The **KSUN HF123D** is a BJ-8300 under another name, with two more keys on the front. The TEMPRA firmware works on both,
**with the same file**: on the KSUN HF123D, after flashing, you only have to tell the radio whose keypad it has, in
**SYSTEM > KEYPAD**.

**In short:** flash V4.8T → **SYSTEM > KEYPAD > HF123D** → OK.

- [🔍 What is the same and what changes](#-what-is-the-same-and-what-changes)
- [📥 Flashing TEMPRA to the KSUN HF123D](#-flashing-tempra-to-the-ksun-hf123d)
- [🔘 The keys](#-the-keys)
- [🔙 Back to stock (V0.09)](#-back-to-stock-v009)
- [🆘 If something does not match](#-if-something-does-not-match)
- [🧪 What has been tested](#-what-has-been-tested)

## 🔍 What is the same and what changes

| | BJ-8300 | KSUN HF123D |
|---|---|---|
| The circuit and the chip | the same | the same |
| The cable, the driver and UPDATE mode (PTT2 + shortcut key) | the same | the same |
| The TEMPRA file | `BJ8300_BANK_v4.8T.anc` | the same one |
| Tempra Link and the CHIRP module | the same | the same |
| **The front keys** | OK (MENU) and EXIT | OK (MENU), EXIT, **VFO/MR** and **A/B** |
| **SYSTEM > KEYPAD** | **BJ-8300**, the default | **HF123D** |
| The factory firmware | V0.12 | V0.09 |

**The only difference is the front keypad.** VFO/MR and A/B sit right above OK and EXIT. On the BJ-8300, what they do is on
the keys it has: EXIT switches the watch, and holding OK switches between VFO and channel.

## 📥 Flashing TEMPRA to the KSUN HF123D

1. **Keep what is on the radio.** Channels and settings live in a separate chip, which flashing the firmware does not
   touch, but save a copy of them first with the program you already use with the KSUN HF123D.
2. **Download and open** `TempraLink-BJ8300_v1.8.exe`, from the [V4.8T release](https://github.com/tempraturbo/BajetonBJ8300/releases/latest), and connect the cable to the PC and
   to the radio ([the cable driver](gravar.en.md#-the-cable-and-the-driver)).
3. On the **Firmware** page, click **Download and flash V4.8T**.
4. When it asks, **turn the radio off and turn it on holding PTT2 + the shortcut key**, until `UPDATE` shows, and confirm.
5. **Wait for it to finish**, about 3 minutes, without turning the radio off or pulling the cable. Then turn it off and on.
6. **Pick the keypad:** press OK to open the menu, go to **SYSTEM > KEYPAD** (or type `16` and then `5`), pick **HF123D**
   and press OK. The radio asks whether you are sure: OK again.

| | |
|:---:|:---:|
| <img src="../imagens/tela-keypad.png" alt="SYSTEM > KEYPAD" width="360"> | <img src="../imagens/tela-keypad-aviso.png" alt="The question before changing the keypad" width="360"> |
| **SYSTEM > KEYPAD:** pick HF123D | **The question:** OK changes, EXIT cancels |

KEYPAD can also be changed in Tempra Link (Settings page, SYSTEM folder) and in CHIRP (Settings, **Keypad**). Prefer the
factory flasher? [BinTalk](gravar.en.md#-option-2-with-bintalk-the-factory-flasher) flashes the same file.

## 🔘 The keys

On the main screen, with KEYPAD on HF123D. In bold, what is different from the BJ-8300:

| Key | TEMPRA on the BJ-8300 | Stock KSUN HF123D (V0.09) | TEMPRA on the KSUN HF123D |
|---|---|---|---|
| **A/B** | does not have it | switches the watch | **switches the watch: A → B → C** |
| **A/B** held | does not have it | nothing | **opens [QUICK ACCESS](radio.en.md#9-7-quick-access)** |
| **VFO/MR** | does not have it | switches between VFO and channel | **switches between VFO and channel** |
| **VFO/MR** held | does not have it | opens the spectrum | **opens the [spectrum](radio.en.md#18-5-spectrum)** |
| **OK** | opens the menu | opens the menu | opens the menu |
| **OK** held | switches between VFO and channel | nothing | **nothing** |
| **EXIT** | goes back and switches the watch | only goes back | **only goes back** |
| **EXIT** held | QT scan | QT scan | QT scan |
| **1** held | spectrum | scan (SCAN) | **scan (SCAN)** |
| **0** held | QUICK ACCESS | FM radio | **FM radio** |
| **\*** held | scan (SCAN) | nothing | **nothing** |
| **2 to 9** held | a menu item | a menu item | a menu item |
| **#**, pressed or held | DTMF; locks the keypad | DTMF; locks the keypad | DTMF; locks the keypad |
| **▲ ▼** | VFO or channel | VFO or channel | VFO or channel |
| **PF2 and PF3** (side) | the function from the KEYS menu | the function from the menu | the function from the [KEYS](radio.en.md#9-keys) menu |

- **It is the stock KSUN HF123D keypad,** with one exception: A/B held, which does nothing there, opens QUICK ACCESS, because
  holding `0` is the FM radio on it.
- **In the menu, everything is the same** as on the BJ-8300: OK confirms, and EXIT goes back.
- **In Tempra Link's [remote control](tempra-link.en.md#9-remote-control),** the two keys show when the radio is on HF123D.
  On the PC keyboard, **F4** is VFO/MR and **F5** is A/B.

Everything else in the firmware works as in the [radio's features](radio.en.md) manual.

## 🔙 Back to stock (V0.09)

The KSUN HF123D's factory firmware is kept in the project, in
[firmware/original/HF123D_V0.09_260126.anc](../../firmware/original/). The easiest way is with Tempra Link:

1. On the **Firmware** page, click **Back to factory...** and pick **KSUN HF123D (V0.09)**.
2. It downloads the file, checks it and asks before flashing. Put the radio in `UPDATE`, as on the way in, and confirm.
3. At the end, turn the radio off and on.

<p align="center"><img src="../imagens/tempralink-voltar-en.png" alt="Back to factory: the three radios" width="800"></p>

> [!WARNING]
> **To each radio its own:** V0.09 is the KSUN HF123D's, V0.12 is the BJ-8300's and V0.17 is the BJ-7800's. TEMPRA works on all three, but
> the factory ones do not: pick the one of the radio on the cable.

With the factory firmware, Tempra Link no longer reads or writes the radio, until TEMPRA is flashed again. BinTalk flashes
that `.anc` too.

## 🆘 If something does not match

- **VFO/MR and A/B do nothing:** KEYPAD is still on BJ-8300. Pick HF123D.
- **A BJ-8300 with odd keys** (EXIT no longer switches the watch): KEYPAD is on HF123D or BJ-7800. Set it back to BJ-8300.
- **The radio did not answer when flashing,** or another error: [If it goes wrong](gravar.en.md#-if-it-goes-wrong).

## 🧪 What has been tested

TEMPRA was flashed to an HF123D and it worked, with the BJ-8300 keys: that is where KEYPAD came from. The HF123D option was
made from the KSUN HF123D's factory firmware and tested on the PC, but **not on an HF123D yet**, and neither was going back to
V0.09 with Tempra Link. Tried it on yours? Tell us in an [issue](https://github.com/tempraturbo/BajetonBJ8300/issues).

How its keypad and firmware were read: [reverse engineering](../reverse-engineering.md), sections 69 and 71.
