# Version history

> 🇧🇷 Português: [historico.md](historico.md)

Dates are 2026. Every version was flashed and tested on the radio; whatever broke is recorded with
its cause, because that is what stops it happening twice.

## v213 (V4.8T) — Dec 30 — what the owner found on the radio (being tested)

V4.8T's first test on the radio: the keyer's practice mode and PF3 passed, and the rest became this version. The details are in
[section 74](reverse-engineering.md#74-what-the-owner-found-on-the-radio-on-dec-30-v213).

**On the radio**

- **TX TIMEOUT cuts at the time written.** Until now, and already in the stock firmware, it cut at twice that: with 15S, at 30 s. Whoever has a
  value picked now gets half the time they had. It goes for PTT, the keyer and the messages sent from the app.
- **Transmitting with the screen off,** any key turns the screen on and plays its tone. Before, only PF3 did both; on the front keys, the first
  press only lit the screen, as in the stock firmware.
- **MONITOR held comes back** after a transmission in between, with the key still pressed. In the stock firmware it does not.
- **PTT closes QUICK ACCESS, SIGNAL INFO and WATERFALL,** and transmits. Since V4.6T, those screens ignored it. With the keyer on, it only closes
  them.
- **Any key stops the alarm,** as on the UV-17L. Before, only PTT and the SOS key.
- **With the keyer on, PTT turns the flashlight off,** without transmitting. Before, only PF2, PF3 and EXIT did.
- **The Bluetooth name follows KEYPAD:** BJ8300-TEMPRA, HF123D-TEMPRA or BJ7800-TEMPRA. The owner asked for it.
- **MESSAGES, when the app asks for it,** also opens with MONITOR or the flashlight on.

**In Tempra Link 1.8 (Windows) and 1.2 (Android)**

- **The notice that MESSAGES was closed on the radio** became an amber box, with **Open again** inside: it went unnoticed.
- **Connecting over Bluetooth tries again by itself,** up to three times, when the radio opens the PROGRAM screen and the reply does not arrive. On
  the owner's PC, this happened in two out of three attempts. The cause was not proven.
- **The search shows every radio whose name ends in `-TEMPRA`,** so a new model does not need a new app. 1.7 and 1.1 only find BJ8300-TEMPRA.
- **In a small window, the page scrolls with its scroll bars in sight** (Windows only). Since 1.5, a window under 1180×720 scrolled without showing
  any bar, and cut the menu on the left. Now the page list, the top and the bottom bar always stay in place, and only the page scrolls.

The CHIRP driver is the same as v210's. The manual explains each point.

**Tested on the PC only:** the firmware suite (20 tests), each point through the keys in the processor emulator, 44 random cases against v212,
Tempra Link's test (the connection and the messages, which both apps use) and the Windows window from 100% to 200%, in three sizes. **The fixes
have not run on a radio yet.**

`BJ8300_BANK.anc` (not in `firmware/releases/`): 4,285,024 B, sha256 `ba77bbc92cf73a1a35c984741cd4ddfe93ce07443fc6926a04aa26e69bd862d9`.

`TempraLink-BJ8300.exe` (1.8): sha256 `ab567191834aae54e7f587ea7cf94bdc8a343c1edf9204305fb69e5af20a0e89`.

## v212 (V4.8T) — Dec 30 — PTTC back in the PF3 LONG menu (being tested)

The owner found it on the radio: **KEYS > PF3 LONG** did not offer **PTTC**. It was a v210 defect: BAND went into its list of functions, and the
item's number of options stayed at 11. PTTC, the last of the 12, was out of reach of the arrows. The function itself never stopped working:
whoever already had it, or chose it in Tempra Link or CHIRP, kept it. V4.7T does not have the defect.

- **The fix** is the number, in `montar.py`. In the firmware, one byte changes in each of the 6 images, and the CRCs.
- **The build now checks this on every item:** `conferir.py`'s `3a` compares the number of options with the size of the list, on the 52 items
  that have a list of ours, and refuses the firmware if any differs. With the mistake put back, it reports it.

No setting changed: Tempra Link 1.8 and the CHIRP driver are the same as v210's.

**Tested on the PC only:** the firmware test suite and the `.anc` in the processor emulator, through the keys: the four side keys opened in the
menu, with every option within reach, and PTTC chosen, saved and, with PF3 held, transmitting on C until released. **The fix has not run on a
radio yet.**

`BJ8300_BANK.anc` (not in `firmware/releases/`): 4,285,024 B, sha256 `3210ac949bf780372ad98a2732f0f325b17ef6313aef17fbbe7df027db6b600a`.

## v211 (V4.8T) — Dec 30 — the tone that stayed on the air and the MONITOR that did not close (being tested)

Three key defects, found from a fix by **Hazok652** in PR 6 (`a26749c`). The second one is the factory's own. The details are in
[section 73](reverse-engineering.md#73-the-release-the-stock-firmware-has-to-see-the-tone-in-tx-and-monitor-v211).

- **PF3 while transmitting.** Held, it sends the repeater opening tone (TONE BURST). Since V4.6T, on release, the tone did not stop, and the
  radio stayed on the air even without PTT. Now the tone ends with the key.
- **The keypad's 1 while transmitting** did the same with its DTMF tone, already in the stock firmware of the three radios. So did the other
  front keys, if the light went off or the lock came on while they were pressed, or if they were released right as PTT went in. Now, with the
  tone on and no key pressed, the firmware turns it off.
- **MONITOR held** (on PF3, from the factory) stayed open after the release, also since V4.6T. Now it closes, as in the stock firmware. On a
  short press, it still turns on and off.

No setting changed: Tempra Link 1.8 and the CHIRP driver are the same as v210's. The manual now explains the TONE BURST tone, MONITOR when held
and PF3 while the keyer is on the air.

**Tested on the PC only:** the firmware test suite (62 cases in `teste_laterais.py`), the stack, the `.anc` check, the preview screens (the same
as v210's) and the whole `.anc` in an emulator of the processor, with random key presses, against V0.12 and v210. **Nothing ran on a radio.**

`BJ8300_BANK.anc` (not in `firmware/releases/`): 4,285,024 B, sha256 `68a87921d023fbf0b63877e76e02d59715f2d365bb6ff724468b19af18b8eef0`.

## v210 (V4.8T) — Dec 28 — the Morse keyer, the chat in Tempra Link and the BJ-7800 (being tested)

It was born from [PR #6](https://github.com/tempraturbo/BajetonBJ8300/pull/6), by **Hazok652**: the Morse keyer on the radio and in the Android
app. The PR was made on top of V4.7T and broke part of it; here it went in fixed, together with what the owner asked for. The details are in
[section 72](reverse-engineering.md#72-the-morse-keyer-the-bj-7800-and-the-conversation-over-bluetooth-v210).

**On the radio**

- **The keyer** (MORSE > TX KEYER, TX QSK, TX MODE, QSK DELAY and TX REVERSE): PTT sends the dit and PF2 the dah, in iambic modes A and B;
  practice goes to the speaker only, and transmitting is in FM TONE or in CW.
- **The messages you send** go into the history of the MESSAGES screens, in cyan, in Morse and in APRS. A digipeater's echo does not come in again.
- **The Morse and APRS SEND follow TX SIDE**, which they had ignored since they were added. The automatic ack goes out on the side that received.
- **The BJ-7800:** SYSTEM > KEYPAD got its option, with the **BAND** key, which is also a side key function on all three radios. Its factory
  firmware (V0.17) is in `firmware/original/`.
- **Sending and reading the messages over Bluetooth**, for Tempra Link.

**What the PR broke, now fixed:** with the keyer on, PTT away from the main screen opened a short voice transmission, even in practice, and so did
VOX; PF3 turned transmitting on with the screen off or the keypad locked; the keyer ignored TX SIDE; PTT and PF2 neither stopped the alarm nor
turned the flashlight off; RESET did not turn it fully off; its label pushed the icons; and KEYPAD had lost the room for the third option,
which made Tempra Link show the KSUN HF123D's keypad on a BJ-8300.

**In Tempra Link 1.8 (Windows) and 1.2 (Android)**

- **The Messages page:** Morse and APRS as a chat, over Bluetooth, with sending, cancelling and the delivery acknowledgement. The PR's Morse TX
  button is gone: its sending became this page's Send.
- **The keyer on Android**, with the PR's paddles on the screen, in English and in Portuguese. The app's PTT releases if the link drops, also from the PR.
- **The three radios** at the top of both apps, in KEYPAD, in the remote control (F6 on the PC is BAND) and, on Windows, in **Back to factory**.
- **The keys of the Windows remote control** came out at their 100% size on screens at 125% or more, already in 1.7: fixed.
- **On Android**, the scroll bar stays in view in every list that scrolls, and the search no longer hides behind the keyboard.

**The CHIRP driver** brings the keyer settings the radio keeps, BAND and the BJ-7800.

**The manual** got, on Dec 30, the step by step for [receiving on one frequency and transmitting on another](wiki/radio.en.md#receiving-on-one-frequency-and-transmitting-on-another)
on the radio alone, with how to type OFFSET, which counts in steps of 100 Hz. It was written from reading the code and also applies to V4.7T; it
still has to be checked on a radio.

**Tested on the PC only:** the firmware's battery (the keys, the keyer, BAND, the chat, the stack and the check of the `.anc`), the preview of the
screens against V4.7T's, the Tempra Link tests and the windows from 100% to 200%, and the driver against CHIRP. **Nothing has run on a radio or on a
phone yet.** The CW signal has not been measured, and no BJ-7800 has received this firmware.

`BJ8300_BANK.anc` (not in `firmware/releases/`): 4,285,024 B, sha256 `8064ccdad3e85ad1c4c2269c13cd164a9dfc11f2f4063409f0a546edd3d7e802`.
`TempraLink-BJ8300.exe` (1.8): sha256 `7f3ce5e7b95087bdea8ab12d19bac9367939e4ce21d9b316ece3accde260ce26`.

## Tempra Link for Android — Dec 23 — scrolling the radio list no longer connects to them (after 1.1)

- **The touch that turns into a scroll.** On the connect screen, scrolling the list starting on top of a radio connected to it when
  the finger lifted: FMX clicks on release even after a scroll, because the card moves along with the finger. Now the click only
  counts if the finger lifted close to where it went down (20 dp). The channel list already decided this by itself, and the PTT and
  the remote control keys do not use that click: nothing changes there.
- **The FMX timer fix costs less.** A stopped timer is now only freed when the next one dies. Before, freeing it went through the
  main thread's queue and woke it about ten times a second with the app idle. Two window adjustments only worked because of that and
  moved to a timer: the margins of the system bars, on Android 15 and later, and the search field underline.

The touch was tested on the PC, on the real screen with an imitated touch: all eight cases right, and without the fix scrolling the
list connected. **None of this has run on the phone yet.** It goes into the next Play Store version.

## Tempra Link for Android 1.1 — Dec 23 — the remembered radio and the ads the owner asked for

Version 1.0 is on the [Play Store](https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink) since Dec 23. Using it with the radio, the
owner found that the app did not remember the last radio, and asked for more ads and for a notice when there is no internet.

- **The remembered radio.** Only the remote control stored the radio, a few seconds after connecting. Whoever connected and went
  straight to Channels to read never had it stored. Now a finished reading or writing stores it too.
- **Ads:** when the app opens (it has 5 s to load, and any touch cancels it: whoever opens the app may want to talk at once),
  after reading and after writing, each with its own AdMob ad unit. The minimum between two drops from 5 to 3 minutes, and it now holds
  after closing and opening the app, because the time of the last one is stored. Still none in the first two openings nor in
  the remote control, and the rewarded video still gives 24 hours without them.
- **No internet** (`TelaSemInternet.pas`): a screen with a 5 s bar takes the place of the ad after reading or writing, and only
  closes when the bar fills. When the app opens, nothing shows. Blocking the internet of the app alone does not stop the ads: Google
  Play Services is what asks for them.
- **The test build** has its own package, `com.tempraturbo.tempralink.teste`, so it sits next to the store's without erasing its
  backups, and `compilar.ps1 -R8` runs the Java side through R8, as in the store version.

**Since 1.0:** the package became `com.tempraturbo.tempralink`; the one-time purchase left the app before the launch (only the video
removes the ads); `loja.ps1` builds the signed `.aab`, with the real AdMob IDs and the certificate kept out of the repository; R8
shrinks the Java side; and `libtelabj.so` has its RELRO on 16 KB pages.

Tested on a Redmi K20 Pro (Android 16), with Google's test ads only: the first two openings with no ad, the third with one, and
the touch that cancels it; the one after reading and the one after writing (the latter in the demo); the 3 minutes, also when closing
and opening the app; the no internet screen, with the bar and the back key held until the end; and the video, which only gave the 24
hours when watched to the end. The opening, the reading and the video were also seen on a build with R8. On the radio, over
Bluetooth: connecting and going straight to read (77 channels, 20 s), the remembered radio on the next opening and the screen in the
remote control (75 whole frames, none damaged). On the PC, Tempra Link's tests passed. **Writing to a real radio was not repeated on
1.1**; on 1.0, the owner did it over Bluetooth.
The Play Store approved 1.1 and it went live on the same day.

**The documentation.** The app got a [page of its own in the wiki](wiki/celular.en.md), with the screens, and a section in the README, both
with the Play Store button. The screens (`docs/imagens/celular-*.png`) are the captures of the demo, without Android's bar.

## v209 (V4.7T) — Dec 22 — the QUICK ACCESS beep matches the menu's: the release's V4.7T

On the radio, in v208's QUICK ACCESS, the owner heard a blown-out hiss instead of the menu's beep.

- **The cause:** the screen closed the sound when the decoder's state stopped being 1, and it spends most of the sound at 3,
  waiting for the output to drain. The beep was cut as soon as it started.
- **The fix** (`rapido.c`): the sound closes only at state 2, the end, as in the stock code, and the amplifier is released after
  it. It also covers KEYS > QUICK ACCESS and the KEYPAD warning, which are the same screen. Each key keeps its sound, and with
  KEY BEEP at OFF nothing plays.
- **The test** (`teste_rapido.py`) now imitates the decoder's cycle and the length of each beep, and fails v208's code.
- **The UV-17L** does not have the fault: every key beep there comes from the same routine, on any screen.

The map of the states: `docs/reverse-engineering.md`, section 67. The owner flashed this version and approved the beep,
and it became the release's **V4.7T**, in place of v208: `firmware/releases/BJ8300_BANK_v4.7T.anc`, sha256
`5495c6beee7efc0a5f8744af7e6ce53e57be00fd27b193eb1c200f76115ad041`. The name and the
version do not change, and neither do Tempra Link 1.7 and the CHIRP module. Tested on the PC: the checks, the stack and 16
suites (the SSTV one did not run, for lack of its libraries).

## V4.7T — Dec 22 — STYLE, the KSUN HF123D, a faster WATERFALL and Tempra Link 1.7

v208 becomes **V4.7T**: the same code (`VERSION` and the cable already answered `V4.7T` since v206). The release brings
everything from v205 to v208: the **STYLE** folder (the 8 themes, the colour of the frequency and the S-meter),
**SYSTEM > KEYPAD** for the KSUN HF123D, a faster **WATERFALL**, side keys that only light the screen on the first press, the
QUICK ACCESS beep, the lighter red and screens with more room. The firmware: `BJ8300_BANK_v4.7T.anc`, sha256
`e30b1e1657173b02a91129012c30da46fab1d4b6998a54a20c84f780cc83ebe5`; on the same day, the
file in the release was replaced by v209's, above.

- **The KSUN HF123D.** Its factory firmware joins the repository, `firmware/original/HF123D_V0.09_260126.anc` (sha256
  `b3f9c9251a6d61df1e158eb94cc05540221a6b78fde6eed55a206806aa774050`), and Tempra Link now asks, in **Back to factory...**, which
  radio it is: V0.12 of the BJ-8300 or V0.09 of the KSUN HF123D. A file with its size that is not V0.09 is refused. What was measured
  in the file: `docs/reverse-engineering.md`, section 71.
- **Tempra Link 1.7:** in the release as `TempraLink-BJ8300_v1.7.exe` (sha256 `8080e99390bba080462b9b3b55a70f6bc19fad5702890c959c7c78ba69a957bf`),
  with `FAIXA` up to V4.7T, STYLE, KEYPAD with its question, VFO/MR and A/B in the remote control and the choice of factory
  firmware.
- **CHIRP driver:** the module becomes `bj8300_v4.7TEMPRA.py` (model `BJ8300_v4.7TEMPRA`), with V4.6T's in `MODEL_COMPAT`.
- **The documentation:** the README and the wiki move to V4.7T, with a new page just for the KSUN HF123D (what is the same, the
  keys, how to flash it and how to go back) and a summary of it in the README. The radio's manual gains STYLE (15) and KEYPAD
  (16-5), and the folders after it move up by one. The radio's screens were redone by the preview, and Tempra Link's photos,
  with 1.7.
- **The Android app** is not out yet: it will come through the Play Store.

Tested on the PC: the build's checks and stack, 16 suites (the SSTV one did not run, for lack of its libraries) and Tempra
Link's tests, with the simulated flashing of V0.09. On the radio, the owner
confirmed the QUICK ACCESS beep (in v209). **For the rest, from v205 on, there is no record of a test on the radio**: the
WATERFALL's 4 ms wait, VFO/MR and A/B on an HF123D and going back to V0.09 with Tempra Link are still to be proven.

## Tempra Link for the phone — Dec 22 — the Android app with what the Windows one does (in testing)

At the owner's request, for the app's launch:

- **What it gained:** the search in channels, settings and banks; selecting several channels (edit, copy, delete);
  changing the number, duplicating, inserting, compacting and pasting; the CHIRP CSV; the order of the banks and the banks
  from the zones; the number of an AM/FM/SSB memory; the boot logo; the ROGER presets and the melody from a MIDI or sound;
  named backups, as files and through Share; the new firmware notice; and English.
- **Bugs fixed:** the app updated over an older one kept the old `menu-bj8300.txt` and demo (the RTL's
  `System.StartUpCopy` does not replace what exists; it is now read straight from the package); a manual backup took the
  place of the automatic one; PTT could stay pressed with the app in the background; dragging the list at its end counted
  as a tap; a message arriving with the app in the background (a write that ends while you are in another app) crashed it.
- **Safer:** changes not written come back if Android closes the app, only for the same radio, and changing radios empties
  the other one's memory.
- **Android 16:** `targetSdk` 36, with the window between the system bars, and the FMX timer fix
  (`tempralink/celular/CorrecoesFMX.pas` replaces its timer service; with the Looper log on in a Redmi, no
  freed timer was called again).

**Ads, and the purchase that removes them** (at the owner's request; the AdMob port is JapaMala's, in
`tempralink/celular/play`):

- **Full screen** only after a finished write, at least 5 minutes apart, and never in the first two openings. None in the
  remote control, while reading or writing, or when the app opens.
- **Rewarded video**, in the More tab: 24 hours without ads. It only counts when watched to the end: with no internet, an
  error or closed early, there is no reward.
- **One-time purchase** (`sem_anuncios`, Google Play Billing 8.3.0) removes the ads for good, and **Restore the purchase**
  brings it back on another phone. Billing 9 does not fit: it uses a method Delphi 12.2's `androidx.core` lacks.
- Google's libraries are not in the repository: `play/prepara.ps1` downloads each one and checks its SHA-256.
- In Debug the ads are Google's test ones and the purchase is simulated. The real IDs go in the store version.

Tested in the demo, on the app's PC build and on a Redmi K20 Pro with Android 16. Reading and writing over Bluetooth, on the
radio, were never proven; a real purchase can only be proven with the app in the Play Console.

## v208 (V4.7T) — Dec 22 — a faster WATERFALL and a lighter red (in testing)

Asked for by the owner, who found the WATERFALL far too slow to draw. It only changed at the end of each 80-point pass, and
it took 58 passes to fill the screen.

- **The spectrum moves all the time:** 8 points at a time, during the pass.
- **Each pass is 2 px tall:** 29 fill the screen, which keeps half the history it used to.
- **The wait per point** went from 6 to 4 ms on the factory clock, which ticks in twos: 2 to 4 ms in practice (it was 4 to
  6).
- **Less work per point:** 4 BK4819 accesses instead of 6, and only the piece that changed goes to the screen.

In the PC simulation, with the real code and the times already measured on the radio, a pass drops from 0.71 to 0.52 s and a
full screen from 41 to 15 s. **The radio has yet to tell** whether the RSSI settles within the shorter wait: a weak signal that
shows in SPECTRUM and is missing from the WATERFALL would mean it does not.

**The red** of the tags (H, TX, NR, NO TX, CT), of the TX bar and of the low battery is lighter (#F87171, it was #EF4444): the
contrast on the H went from 4.5 to 6.4. The owner chose between the two previews.

The new test is `tests/teste_cascata.py`. How it works: `docs/reverse-engineering.md`, section 70. The UV-17L got the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,235,872 B, sha256 `e30b1e1657173b02a91129012c30da46fab1d4b6998a54a20c84f780cc83ebe5`. Tested on the PC (the build, the checks, the
stack and 16 suites; the SSTV one did not run, for lack of its libraries), not on the radio.

## v207 (V4.7T) — Dec 22 — SYSTEM > KEYPAD, for the KSUN HF123D, and screens with more room (in testing)

At the owner's request. The **KSUN HF123D** is a BJ-8300 with the same circuit and two more front keys, **VFO/MR** and
**A/B**. The firmware already ran on it, with the BJ's keys; now **SYSTEM > KEYPAD** says whose keypad it is:

- **BJ-8300** (the default): everything as before.
- **HF123D:** A/B changes the watch and, held, opens QUICK ACCESS; VFO/MR switches between VFO and channel and, held, opens
  the spectrum; EXIT only goes back; 1 held is SCAN; 0 held, the FM radio; OK and \* held do nothing. It is as in its stock
  firmware, except for A/B held, which does nothing there. In the menu, everything is as on the BJ.
- **Changing it asks first,** on the radio, in Tempra Link and in CHIRP: the option is only for the radio with that name. OK
  changes it, EXIT cancels.
- **Tempra Link** (Windows and Android) shows the two keys in the remote control when the radio is on HF123D; on the PC
  keyboard, F4 is VFO/MR and F5 is A/B.

**The screens,** in a legibility review: the lines of the menu and of QUICK ACCESS are 1 px further apart, with the same six in
view; the TOOLS screens get its icon in QUICK ACCESS, aligned with the folders; the name of an AM/FM/SSB memory no longer
sits on the frame; and the APRS and Morse footer, on the edge.

BJ only: the UV-17L has no clone with that keypad. How it works: `docs/reverse-engineering.md`, section 69.

`BJ8300_BANK.anc` (not in `firmware/releases/`): 4,235,872 B, sha256 `45d09764605c1d69c738ee4ca29c49b3dcf8c8af9eb0b95e135eb77e363cd814`. Tested on the PC (the build and its checks, the
stack and the tests); not on a radio, neither the BJ nor the KSUN HF123D.

## v206 (V4.7T) — Dec 22 — the STYLE folder (in testing)

At the owner's request, a radio that looks the way you like. The **STYLE** folder (number 15, between SQL and SYSTEM):

- **THEME:** GREEN (the usual one), BLUE, CYAN, PURPLE, PINK, ORANGE, GRAY and NIGHT. Only the green of the screen changes:
  the background, the cards, the frames, the side label and the spectrum bars. The warning colours (the menu's amber, the TX
  red, the banks' cyan) stay. NIGHT turns everything red, for the dark.
- **FREQ COLOR:** the highlighted frequency (or name) in WHITE, THEME, AMBER or CYAN.
- **S-METER:** CLASSIC (green, yellow and red segments), THEME (in the theme's colour) or SOLID (a full bar). It also holds
  for the thin bars of the watches that are not highlighted.
- **STYLE is in QUICK ACCESS**, and the slots already chosen are kept.

Tempra Link and the CHIRP driver get the three settings, and the remote control shows the screen in the radio's colours.

How it works: `docs/reverse-engineering.md`, section 68.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,235,872 B, sha256 `38656149289506eef3b6caaf7d0f60e750c3871256cf9cb13578a7d7f4d16bf6`. Tested on the PC, with the
new `teste_estilo.py` (all 65536 colours in the 96 styles); not on the radio.

## v205 — Dec 22 — the side keys with the screen off, and the QUICK ACCESS beep (in testing)

At the owner's request:

- **The side keys with the screen off:** the first press only turns the screen on, like the front keys, and the second one
  does the function. It holds for every function, short and held. PTTB and PTTC transmit at once, like PTT.
- **QUICK ACCESS beeps** with KEY BEEP on, in the list and in KEYS > QUICK ACCESS, with the menu's own sounds.
- **The UV-17L** gets both.

The details: `docs/reverse-engineering.md`, section 67. Tested on the PC (the build and its checks, the stack and the tests,
with the new `teste_rapido.py`); not on the radio.

## Documentation — Dec 4 — the radio's features and Tempra Link as manuals, with the index in the wiki sidebar

At the owner's request, the two largest wiki pages become manuals in the order of what you see:

- **The radio's features:** the keypad and shortcuts, the main screen, using the menu (with the text editor) and the 19
  folders, in the radio's order, each item with its number (`14-2`), what it does, its values and the stock one when
  known. The existing screens sit with their items. What was organised by version (what changed from V0.12, what V4.6T
  and V3.0T brought to the menu) moves to the **Releases** page.
- **Tempra Link manual:** in the order of the program's pages (Channels, Banks, AM/FM/SSB radio, Settings, Boot logo,
  Remote control, Firmware, Backup, Log), each page with its parts; ROGER CUSTOM and ROGER SOUND go under Settings, where
  they are in the program, and the firmware versions and the newest Tempra Link under Firmware.
- **The index:** at the top of each manual and in the wiki sidebar, with the sections under the page name and each
  folder's items opening and closing. `tools/gera_wiki.py` takes it from the headings (`--indices` rewrites it in the
  pages), and generating the wiki stops if it is out of date.
- **The keypad shortcuts,** taken from the stock firmware: the long-press table (`0x01E6037B`) with the side-key event
  table (`0x01E5FDC5`) shows holding `1` opening the spectrum (36) and holding `*` starting the scan (28), and holding the
  digits 2 to 9 opening the quick menu (51, through the vector at `0x01E5E7A0`: SCAN RESUME, SAVE, STEP, TX POWER, NORMAL
  LEVEL, MULTI WATCH, TX CTCSS, TX SHIFT, OFFSET). Which digit opens which item, a short `*` outside the scan and the
  side keys' SEARCH function are left for the owner to check on the radio.
- **The links:** the README, the flashing page and the wiki index point to the new sections, and the old anchors keep
  working at each subject's new place (`<a id>`), for links from outside.

Checked on the PC: the links and anchors of every page, and the generated wiki.

## V4.6T — Dec 4 — TOOLS, SSTV, QUICK ACCESS, the SQL folder, ROGER with sounds and Tempra Link 1.6

v204, which the owner tested and approved, becomes **V4.6T**: the same code (`VERSION` and the cable already answered
`V4.6T` since v187). The release brings everything from v187 to v204: the **TOOLS** folder (SSTV through the
microphone, SIGNAL INFO with TRACK and SET SQL, WATERFALL, SPECTRUM, NOAA, RADIO and FLASHLIGHT), **QUICK ACCESS**,
the **SQL** folder (the squelch by SNR or by voice, HANG TIME), the scan times, **ROGER** with three melodies and three
MP3 or WAV sounds, the side keys with every function and **PTTB and PTTC**, **MULTI WATCH**, TX SIDE with the watch
off, **RX WAKE**, the logo over the cable and **SYSTEM > MEMORY**. The firmware:
`firmware/releases/BJ8300_BANK_v4.6T.anc`, sha256 `09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`.

- **Tempra Link 1.6:** goes out in the release as `TempraLink-BJ8300_v1.6.exe` (sha256 `b388548ee0c0821c7cb8cef425d78d14c38b8bcc88cfe1a77c57a084b00b580f`), with the `FAIXA` from
  V3.8T to V4.6T. The V4.6T `.anc` is bigger (it carries the TEMPRA file), and Tempra Link 1.5 does not accept it:
  coming from V4.5T, flash V4.6T the first time with 1.6 (recommended; 1.5 finds it on GitHub and updates itself) or
  with BinTalk. The README, the flashing page and the release notes say so prominently. The update from 1.5 to 1.6 was tested on the PC against the
  published release: 1.5 shows the new Tempra Link band at the top, and **Update...** with **Yes** downloads
  1.6, checks it, replaces itself with it and opens again as 1.6 (the `.exe` left is the release's).
- **CHIRP driver:** the module becomes `bj8300_v4.6TEMPRA.py` (model `BJ8300_v4.6TEMPRA`), with V4.5T's in
  `MODEL_COMPAT`.
- **The documentation:** the README and the wiki move to V4.6T and Tempra Link 1.6. The README gets two rows of screens
  (SSTV, SIGNAL INFO, WATERFALL, QUICK ACCESS, TOOLS and the side keys), and the radio features page the table of the
  19 folders, the new rows of what changed and four new screens (`tela-signal-info.png`, `tela-waterfall.png`,
  `tela-sstv.png` and `tela-memory.png`, from preview scenes 64, 65, 63b and 48b). The Tempra Link manual photos were
  retaken with V4.6T and Tempra Link 1.6, in Portuguese and in English.
- **The licence:** our own part moves from 0BSD to **MIT**. It is still free to use, copy, modify and distribute, and
  whoever redistributes it keeps the copyright notice, which credits the project. `LICENSE` holds only MIT's text (so GitHub recognises it), and
  what it does not cover, the third-party parts, goes to `NOTICE`. The repository gets
  `.github/FUNDING.yml`, with the project's PayPal on the Sponsor button.

Tested on the PC: the build ("all good"), the firmware tests, the CHIRP driver's and Tempra Link's, with the layout one
at the five scales. On the radio, the owner tested v204. Published in the
[V4.6T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.6T), with Tempra Link, the CHIRP
module, the flasher and the cable driver.

## v204 — Dec 4 — RX WAKE (V4.6T, in testing)

The owner asked for a new item in the WATCH folder, **RX WAKE**:

- **ON** (stock, as before): RX turns the screen on when it is off.
- **OFF**: with the screen off, RX does not turn it on (the green LED shows it is receiving); only a key, PTT
  included, turns it on.
- **Both:** with the screen on, it stays on during RX and then goes off after BACKLIGHT TIME. The light's time does
  not change.
- **CHIRP, both Tempra Links and the UV-17L** get the item.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `09ffc0f069b5c809abdec76dbff64672d6a2f103b18c3d5b6672ac7bc3c25b00`. Tested on the PC (the build, the checks,
the stack, and the firmware, both Tempra Links' and both CHIRP drivers' tests); on the radio, the owner tested
and approved it.
[Section 66](reverse-engineering.md#66-rx-wake-v204).

## v203 — Dec 4 — the menu without the line, straight to C, and NO TX in view (V4.6T, in testing)

The owner tested v202 and found three things:

- **The menu from OK** still showed the black screen with the line before appearing (QUICK ACCESS did not). It was the
  entry's second clear, which v200 did not remove: now none of the menu entries clears the screen before drawing it.
- **TX on C with A in focus** (TX SIDE on C or PTTC) showed B on the way, from A to B and from B to C. Now the screen
  goes from A straight to C.
- **On a channel with no TX** (such as an airband one), the radio went to the TX side, played the warning and came
  straight back. Now the side stays in view with the warning until PTT (or PTTB and PTTC) is released, and only then
  goes back.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `25dc8ec1b303d037fcde815845f1a4a79111bdc2a520111e1d47a96eca6192a2`. Tested on the PC (the build, the checks,
the stack, and the firmware tests, with 40 cases in `teste_laterais.py`, Tempra Link and CHIRP); on the radio, the
owner tested and approved it.
[Section 65](reverse-engineering.md#65-entering-the-menu-without-the-line-straight-to-the-third-and-no-tx-in-view-v203).

## v202 — Dec 4 — a watch that does not exist on the radio's PTT, and MULTI WATCH (V4.6T, in testing)

The owner tested v201 and asked for:

- **A watch that does not exist falls back to the radio's PTT**, no longer to A: PTTB and PTTC without their watch (C
  in DUAL, and B and C in SINGLE) transmit as the radio's PTT does, which follows TX SIDE; and TX SIDE on a watch that
  does not exist transmits on the watch in focus, as on OFF.
- **TRIPLE WATCH becomes MULTI WATCH**, because the item turns the watch on in DUAL and in TRIPLE. The name also
  changes in CHIRP, both Tempra Links and the wiki.
- **The UV-17L** gets both.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `c8e65caf8233194d9298958c90dceafdebe76ef9576206c305612e2bed4f44f9`. Tested on the PC (the build, the checks,
the stack, and the firmware, Tempra Link and CHIRP tests); on the radio, not.
[Section 64](reverse-engineering.md#64-the-fallback-to-the-radios-ptt-and-multi-watch-v202).

## v201 — Dec 4 — the radio's PTT on TX SIDE, with PTTB and PTTC on the side keys (V4.6T, in testing)

The owner tested v200: with PTTB or PTTC on a side key, the radio's PTT always transmitted on A. The rule they asked for:

- **The radio's PTT follows TX SIDE**, whether or not PTTB and PTTC are on the side keys: on OFF, it transmits on the
  watch in focus; on A, B or C, straight on that one, whichever watch is in focus.
- **A watch that does not exist goes to A**, for TX SIDE and for PTTB and PTTC: SINGLE has only A, and DUAL has no C.
  Before, TX SIDE on C in DUAL transmitted on the watch in focus.
- **With TRIPLE WATCH off** the stock TX SIDE did not apply, and PTTB and PTTC transmitted on the watch in focus: now
  they work with it off too.
- **The UV-17L** gets the same rule.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `e132f9030c8ff71ef02fe7ccb670ecafe7023c53daac2bbc2a06cdcdaee3425f`. Tested on the PC (the build, the checks,
with the new patch, the stack, and the firmware tests, with 38 cases in `teste_laterais.py`); on the radio, not.
[Section 63](reverse-engineering.md#63-the-radios-ptt-on-tx-side-v201).

## v200 — Dec 4 — every function on every side key, PTTB and PTTC, and QUICK ACCESS on the menu time (V4.6T, in testing)

The owner tested v199 and asked for:

- **Every function on the four side keys:** PF2, PF2 LONG, PF3 and PF3 LONG have the same 10 (RADIO, TX POWER, SCAN,
  SEARCH, NOAA, SOS, SPECTRUM, MONITOR, FLASHLIGHT and QUICK ACCESS). Before, MONITOR and FLASHLIGHT were PF3 LONG's
  only, and the stock ones only the other three's.
- **PTTB on PF2 LONG and PTTC on PF3 LONG:** with the key held, from the long-press time until release, the radio
  transmits on watch B or C, as with PTT. A quick press does the short function (PF2 on SPECTRUM opens the spectrum and
  does not transmit). Without that watch (C in DUAL), A; in SINGLE, the channel on screen. With either one set, the
  radio's PTT transmits on A, as the stock PTTB did. The stock PTTB (on the PF2 short press) moves to PF2 LONG by itself
  at boot.
- **QUICK ACCESS on the menu time:** the list, opened by `0`, a side key or in KEYS, closes at MENU EXIT TIME, and the
  backlight goes off BACKLIGHT TIME later, as in the menus. v199 read the light's time at the wrong address and never
  turned it off.
- **TOOLS without the steps in between:** FLASHLIGHT, NOAA, RADIO and SPECTRUM, from the menu, go straight to the
  function, without passing through the groups and the watch screen; from QUICK ACCESS, they do not even open the menu.
- **Entering the menu without the flash:** the black screen with a white line before the menu is gone.
- **The flashlight** also turns off with PF2.
- **The UV-17L** gets PTTB on PF2 LONG and PTTC on PF3 LONG and QUICK ACCESS on MENU EXIT TIME; its side keys already had
  every function on every key. CHIRP and both Tempra Links show the new lists.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `c54238c11bbc95c787afc29c095ba03fdd4ed6d19b04611daf6dd88ec867a3ea`. Tested on the PC (the build, the checks,
the stack, the firmware tests, with the new `teste_laterais.py`, Tempra Link and CHIRP); not on the radio.
[Section 62](reverse-engineering.md#62-every-function-on-every-side-key-pttb-and-pttc-and-quick-access-on-the-menu-time-v200).

## v199 — Dec 4 — the four QUICK ACCESS bugs, and RADIO, NOAA and FLASHLIGHT in TOOLS (V4.6T, in testing)

Testing v198 on the radio found four bugs, and the owner asked for TOOLS items doing what only the side keys did:

- **Holding an arrow** in QUICK ACCESS (the list, the slots and the choice) did not repeat: it now repeats as in the
  menus, from 0.8 s, every 0.15 s.
- **The black screen with a white line** before the list (until release on PF3 LONG; a flash on PF3) was the stock
  voltage box of holding `0`, which action 33 still cleared: the clearing is gone, and the list is drawn before
  waiting for the key to be released.
- **The list comes back with the cursor on the last destination**, no longer on the first one: through a folder's
  EXIT and when opened again.
- **The backlight never went off** with the list open, and went off on EXIT, its time long gone: the signal loop turns
  it off, and it stands still while the list runs. Now the list turns it off at the BACKLIGHT TIME, the first key with
  it off only turns it on, and every key reloads the time.
- **TOOLS > FLASHLIGHT, NOAA and RADIO:** OK closes the menu and does what the side key would (the screen flashlight,
  which EXIT or PF3 turn off; NOAA; the AM/FM/SSB radio). They also enter QUICK ACCESS, after the 19 folders; slots
  holding a TOOLS screen in v198 must be picked again (the numbers changed).
- **Found by reading the code, not tested on the radio:** SPECTRUM opened by QUICK ACCESS went back to the list on the
  EXIT that closes the menu, instead of opening; and SPECTRUM from the menu left BEEP PROMPT stored as off until the
  next settings write (closing the menu wrote it with the beep muted). Both are fixed.
- **The UV-17L** gets the cursor on the last destination, FLASHLIGHT (its LED, which OK turns on or off) and FM RADIO
  in TOOLS. CHIRP and both Tempra Links show the slots' new options.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `9504a21db43da50daf38bd110161739a001ed160058a402f64bf71b098ceec75`. Tested on the PC (the build, the checks,
the stack, the firmware, Tempra Link and CHIRP tests, and the preview); not on the radio.
[Section 61](reverse-engineering.md#61-the-quick-access-bugs-and-radio-noaa-and-flashlight-in-tools-v199).

## v198 — Dec 4 — QUICK ACCESS, SSTV in TOOLS and the folder icons (V4.6T, in testing)

- **KEYS > QUICK ACCESS:** up to 5 menu folders or TOOLS screens, in the chosen order. Holding `0` (it was the voltage)
  and the side keys set to QUICK ACCESS open the list, and EXIT in a folder it opened goes back to the list.
- **SSTV** is a TOOLS item, and the SSTV folder goes: the folders are the UV-17L's 19.
- **Each folder has an icon**, in its title and in the QUICK ACCESS lists.
- **The UV-17L**, CHIRP and both Tempra Links get the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,211,296 B, sha256 `5034ae7a484d1399154eeb29414a0222407143f0ccab4ecadd3fd8034ec16774`. Tested on the PC (the build, the checks, the stack, the firmware, Tempra Link and CHIRP tests,
and the preview); not on the radio.
[Section 60](reverse-engineering.md#60-quick-access-sstv-in-tools-and-the-folder-icons-v198).

## v197 — Dec 3 — the SQL levels by the SIGNAL INFO numbers, and SET SQL (V4.6T, in testing)

- **SNR LEVEL and VOICE LEVEL** have 10 positions, with the number the SIGNAL INFO screen shows: 25% to 70% of SNR,
  and 25 to 70 dB of AUDIO for VOICE. What was already stored becomes the position of the same number.
- **The SIGNAL INFO `#` key (SET SQL)** sets THRESHOLD, SNR LEVEL and VOICE LEVEL one step below the signal on the
  screen (with HOLD, the frozen one), and shows what it stored for 2 s.
- **The SIGNAL INFO S** is the main screen's: the same noise read S2 there and S7 here. AUDIO gets dB.
- **The UV-17L**, CHIRP and both Tempra Links get the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `887e045883b3936a122f6b20ebd5a8511ed8158cf597a5be21f612107192790e`. Tested on the PC (the build, the
screen's disassembly, the firmware, Tempra Link and CHIRP tests, and the preview); not on the radio.
[Section 59](reverse-engineering.md#59-the-sql-levels-by-the-signal-info-numbers-set-sql-and-the-main-screens-s-v197).

## v196 — Dec 3 — the OFFSET that kept adding up without TRACK (V4.6T, in testing)

- **The SIGNAL INFO OFFSET:** the owner left the screen on a repeater, without TRACK, and OFFSET climbed without
  stopping (+8954 Hz in the photo); with TRACK on, it came down and settled. The chip's AFC only goes back to zero
  when the receiver tunes again, and only TRACK tuned. Now the screen tunes on entry, every 5 s without a signal (with
  the squelch closed, without a click) and as soon as the AFC goes past 12.5 kHz, beyond its reach.
- **The UV-17L** gets the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `9794245880e33b079030fb2319ad1d26f6c42f387789850cf6d69aec914f0a98`. Tested on the PC (the build, the
firmware tests and the screen's disassembly); on the radio, not.
[Section 54](reverse-engineering.md#54-the-meters-the-sql-folder-and-the-scan-times-v190).

## Tempra Link — Dec 3 — what the UV-17L's one had

- **Undo** also brings back the ROGER CUSTOM notes on screen, as in the UV's Tempra Link (before, the tab did not
  reload them).
- **The half-written logo:** when writing the logo fails after it started, the log warns that it may be half written
  and that the radio works normally.
- The UV's Tempra Link got everything only the BJ's had (the bands, the state on the remote control, the radio page).
- Goes into Tempra Link 1.6, still unreleased. The exe has sha256 `bf2f988bbd61bd01660f1051e5ff08415443682a417144ffc7ef1714acd3c873`.

Tested on the PC: the tests, the check against the driver and the layout at the five scales.

## Tempra Link — Dec 3 — the new-version bands in amber

- **The new Tempra Link and new firmware bands** take the amber of the cable speed band, as the owner asked: in the
  channels' dark green they went unnoticed.
- **The Firmware page**, in the list on the left, turns amber and bold while there is a new version of Tempra Link
  or of the firmware, and so does the new version's line inside it.
- **The UV-17L's Tempra Link** gets the same bands, which it did not have (it only asked in a window on opening).
- Goes into Tempra Link 1.6, still unreleased. The exe has sha256
  `863d414b6b3f85c5124e90449d7e1d6ce184e6a8056b4a3d49a8eaf3e4c2398e`.

Tested on the PC: the tests and the layout at the five scales, and the bands in a copy pointed at a fake GitHub.

## v195 — Dec 3 — the new WATERFALL, TRACK at the channel edge and the spectrum bar (V4.6T, in testing)

- **The new WATERFALL**, as the owner asked:
  - on top, the centre in large digits, with the start and the end of the window on each side; in the title, the step,
    FM or AM and HOLD;
  - the spectrum's keys: OK changes the step, through its 6 (6.25, 8.33, 10, 12.5, 20 and 25 kHz), `*` switches FM and
    AM, and the digits type the centre (6 digits, in kHz); EXIT deletes the digit or leaves;
  - `#` freezes it, and the footer no longer shows EXIT;
  - the step and FM/AM are kept for the next time.
- **TRACK at the channel edge:** with the transmitter 12.5 kHz below, the chip's AFC does not see it (the owner's
  photo: OFFSET −10 Hz, SNR 75%, DN in amber), and TRACK stood still. Now, with a signal, the AFC almost still and one
  neighbour busy well above the other, it takes a 5 kHz step to that side, and at 7.5 kHz the AFC reads it.
- **TRACK's click:** it retuned every 2 s even with nothing to change, and each retune clicked and flashed TONE. Now it
  only retunes when the correction changes, and leaves less than 150 Hz to the chip's AFC.
- **The half-height spectrum bar:** with a strong carrier, the first reading comes out far below the parked point's (in
  the owner's photos, −58 dBm sweeping and −19 parked). The reading is repeated every 2 ms while the value rises (up to
  ~40 ms); in the noise, a single reading. WATERFALL measures the same way.
- **SIGNAL INFO** loses EXIT from the footer too.
- **The UV-17L** gets the same.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `1784c52cdd3c97afa736d0d11f7f846dd4e6e8e629381fde0671ac576f2f1991`. Tested on the PC (the build, the firmware
and CHIRP driver tests, Tempra Link and the preview of the new screens); not on the radio.
[Section 58](reverse-engineering.md#58-the-new-waterfall-track-at-the-channel-edge-and-the-spectrum-reading-v195).

## v194 — Dec 2 — TOOLS > SPECTRUM (V4.6T, in testing)

- **TOOLS > SPECTRUM:** OK closes the menu and opens the spectrum, like the side key set to SPECTRUM. Before, it only
  opened from that key. The item queues the same event the key queues, after the menu closes.
- The rest is v193.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `8dd1f26d795c5253cce0dedb5908499819129d553bd80fe824ce55bb96e89e69`. Tested on the PC; not on the radio.
[Section 57](reverse-engineering.md#57-tools--spectrum-v194).

## v193 — Dec 2 — VOICE LEVEL recalibrated again (V4.6T, in testing)

- **v191's VOICE LEVEL 8 becomes 4**, as the owner asked, with the scale kept going up and down: level n is the old n + 4
  (1 has floor 34 and 3 points; 9, floor 50 and 7 points).
- The rest is v192.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `91fc47523493dbc352784d6dc236edb234ea6949efafe45e27d94950b3481cdb`. Tested on the PC; not on the radio.
[Section 56](reverse-engineering.md#v193-voice-level-again).

## v192 — Dec 2 — ROGER with three melodies and three sounds, and the scan stop beep-beep (V4.6T, in testing)

- **ROGER gains six options:** CUSTOM 1 to 3, the melodies from Tempra Link's keyboard, one per slot (1 is the old
  CUSTOM), and SOUND 1 to 3, up to 3 s of an MP3 or WAV.
  - Tempra Link opens the file, converts it to 8 kHz and 8 bits and writes it to the slot.
  - The radio plays the sound at the end of TX down the APRS path, swapping the microphone's samples for the sound's.
  - Pressing PTT again cuts the sound.
  - The stock MP3 decoder no longer exists (it became code space), and it is not needed.
- **The scan's STOP BEEP** moves from the key beep to the stock B4: 1400 Hz, pause, 1400 Hz, down the same path, which
  does not click.
- **Tempra Link 1.6, not released yet:** in the TX folder, the CUSTOM 1 to 3 tabs (the notes editor) and SOUND 1 to 3
  (open, listen, write and erase).
  - The sounds are not part of the backup or the read, which only brings the start of each slot.
  - The phone app has the same, with the MP3 or WAV opened by Android.
  - The exe has sha256 `cb483cb067fa9b3cfd15c54192e861262531c00f88368b45fed1895d54b25f65`.
- **CHIRP** shows the 11 ROGER options; only Tempra Link writes the notes and the sounds.
- **Compatibility:** an old backup opens in the new apps with melodies 2 and 3 empty, and an older firmware refuses
  melodies 2 and 3 and the sounds with the warning asking for v192.
- **SYSTEM > MEMORY** now shows 228 KB free on the data chip, not 308 (the melodies and the sounds take 80 KB).
- **The UV-17L** gains the three melodies (without the sounds: its microphone goes straight to the BK4819).

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `290eee25264accbae36a6b0b7856428924abd1f0054e5bf5b6a1b3c64df2319f`.

Tested on the PC:
- the build, with the stock stack;
- the new sound test (`tests/teste_som.py`, 11 cases) and the melodies one;
- the firmware and CHIRP driver tests;
- both Tempra Links, with the layout at the five scales;
- the APKs, built and not installed.

On the radio, v192 has not been tested yet.
[Section 56](reverse-engineering.md#56-roger-with-three-melodies-and-three-sounds-and-the-scan-stop-beep-v192).

## v191 — Dec 2 — settings from the menu, the recalibrated squelch, TRACK by SNR and Tempra Link's folders (V4.6T, in testing)

The first test of v190 on the owner's radio found three things.

- **The new SQL and SCAN items did not save from the menu:** their sector (`0xDC000`) held a diagnostic's leftover (very
  likely v147d's capture), and the guard that protects the logo refused to write to a sector that was not erased. Now
  that dirty sector gets erased, only with a data chip of 1 MB or more. The others keep the guard.
- **The squelch recalibrated by the test:** v190's SNR LEVEL 4 becomes 6, and v190's VOICE LEVEL 1 or 2 becomes 8.
  VOICE now only counts a new window of the tone meter, which changes every ~20 ms; before, repeated reads ate the points
  speech earned.
- **TRACK by SNR:** it also recognises a signal by the SNR at 50% or more, not only by the squelch being open. That way it
  catches a carrier at the edge of the channel. After 5 s without a signal, it goes back to the channel frequency.
- **Tempra Link 1.6, not released yet, shows and clears the folders it fills by itself.**
  - On the Backup page: how many automatic backups there are, **Open the folder** and **Clear...**. The newest 30 are
    kept.
  - On the Firmware page: how many firmware files were downloaded, with the same two buttons. The last 5 downloaded are
    kept.
  - The phone app also keeps the newest 30 backups.
  - The exe has sha256 `597e6656df988a7a2192c97cde9ecddb4e5d9140e9b7bdc370bde200526db4f9`.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256
`6e7cec3f8c3d5c1f2cf07600269520f139b5a06ef1bc5b421b155f710e33396e`.

Tested on the PC: the build, the firmware and CHIRP driver tests, both Tempra Links, with the new folders test and the
layout at the five scales, and the Android APK (built, not installed). On the radio, v191 has not been tested yet.
[Section 55](reverse-engineering.md#55-the-dirty-settings-sector-the-recalibrated-squelch-and-track-by-snr-v191).

## v190 — Dec 2 — SSTV through the microphone, the meters, the SQL folder and the scan times (V4.6T, in testing)

The owner asked for everything in a single version, to flash once and test it all together. v190 brings together v188
and v189, which did not ship on their own, and what came out of the BK4819's meters.

- **SSTV (v188 and v189):** SSTV > RECEIVE decodes, through the microphone, sound from outside: a phone or
  another radio playing nearby. There are 13 modes: Martin, Scottie, Robot 36 and PD. The picture is scaled to the
  screen by its longer side.
  - The screen does not show the channel (the radio cannot hear what it receives) and has the MESSAGES screens' footer.
  - `#` opens a help screen that explains the board's limit.
  - The speaker stays muted while it is open.
  - With v188, a phone's picture came out on the radio. The PC test (`tests/teste_sstv.py`, against pysstv) passes all
    65 cases.
- **TOOLS > SIGNAL INFO:** the RSSI in dBm and S units, the SNR, the transmitter's offset from the AFC, the audio tone in
  Hz, the audio level, the adjacent channels, the noise and the glitches.
  - OK freezes.
  - `*` turns on TRACK, which keeps retuning the RX until the offset is gone: an off-frequency transmitter, or a
    satellite's Doppler, up to ±15 kHz, without changing the channel or TX.
- **TOOLS > WATERFALL:** the 80-point waterfall, with the step from 6.25 to 100 kHz on the up arrow and the last 64
  passes coloured by strength.
- **The SQL folder:**
  - MODE: NORMAL, the stock one; SNR, by the chip's signal-to-noise ratio; VOICE, only on speech;
  - NORMAL LEVEL, the old SQUELCH;
  - SNR LEVEL and VOICE LEVEL;
  - HANG TIME;
  - TAIL CUT.

  SQUELCH and TAIL CUT left AUDIO.
- **The SCAN folder:**
  - RESUME TIME, from 1 to 15 s; 5 s is the stock one;
  - SCAN LAMP, which lights the backlight when the scan stops;
  - STOP BEEP, a beep at that moment.
- **The new settings:** they live in a record on the data chip (`0xDC000`), because the block the cable writes was full,
  and in a copy in 24 B of RAM that nothing stock uses.
  - The CHIRP driver gained the **SQL and scan** group.
  - Tempra Link 1.6, not released yet, gained the items in its menu. Rebuilt, the exe has sha256
    `d71e03d995a1ad12e17084e510eaa071c3ba4901f060f754a3526606d0ad865a`.
  - SYSTEM > MEMORY now shows 308 KB free on the data chip, not 312.
- **Left for later:** the TX alerts and the priority channel. The stock beep does not play during TX, and the free RAM
  has run out.

`BJ8300_BANK.anc` (outside `firmware/releases/`): 4,186,720 B, sha256 `149f332672c39787612fa85f3546d45c424e89cd61f0a50ac204d30e80ed05cc`.

**Tested on the PC:**
- the build ("tudo certo", and the stack at the three roots);
- the preview of the new screens;
- the CHIRP driver tests;
- the Tempra Link tests, with the check through the driver and the layout at the five scales;
- the SSTV one;
- the Android APK, built and not installed.

**On the radio, v190 has not been tested yet.**
[Section 54](reverse-engineering.md#54-the-meters-the-sql-folder-and-the-scan-times-v190).

## Diagnostics — Dec 2 — SSTV through the receiver and the BK4819's meters (not released)

v188's SSTV, in development, decodes through the microphone while listening to a phone, but not what the radio itself
receives. Four diagnostics on top of it showed why and what is left. The speaker only plays with the chip's audio and
PR1 on, and PR1, through the board, takes the microphone with it: no gain brings it back. Of the BK4819's measurement
registers, `0x6E`, which no Beken document has, measures the audio frequency: Nout cycles in Rout ticks of
25,390.625 Hz (the formula from a fagci firmware, checked with a 400 Hz tone read as 400.3 Hz). But it measures in
~20 ms windows, the width of its 9-bit field, which gives ~7 points per line in Martin 1: SSTV through the receiver
only with a wire on the board, which the UV-K1 and UV-K5 V3 have from the factory (armel's SSTV app reads the audio
through it). Beken's v1.0 application note, the excerpt of fagci's driver, with the other undocumented meters (SNR,
peak RSSI, adjacent channels, AFC), and armel's SSTV app went into the [references](referencias/README.en.md). Three more
diagnostics, on top of v189, checked the other meters on the BJ's BK4819: the AFC (`0x6D`) is worth ~6.15 Hz per unit, not
the × 5/6 of fagci, which is for the BK4829; the bytes of `0x66` come swapped; and the LNA's peak RSSI and the power in
`0x7E` always read 0. The files and their sha256 are in [section 53](reverse-engineering.md#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics).

## Diagnostic — Dec 1 — the received audio and the line input (not released)

For a Bluetooth headset or speaker, RX audio would have to reach the JieLi. On top of v187, the MESSAGES screen
replaced by a reading of PA0 and PA1 through the audio ADC (the stock line player's path), with the peak and average of
each. On the radio, the ADC ran, and hiss with the squelch open gave the same numbers as silence: the received audio
does not reach either pin (the only jump, on PA1, is the amplifier turning on). Listening over Bluetooth would take
work on the board. `BJ8300_DIAG_LINHA.anc` (outside `firmware/releases/`, and the code outside the repository):
sha256 `bb89930cd65cfe7df7167f9911f4ada0b3195f6cd15f5b31865f69a13696cc96`. [Section 52](reverse-engineering.md#52-the-received-audio-does-not-reach-the-line-input-dec-1-diagnostic).

## Tempra Link 1.6 — Dec 1 — V4.6T's larger .anc and the logo

V4.6T's `.anc` is larger than the 4,063,840 B of before, because it carries the TEMPRA file, and Tempra Link 1.5 would
refuse it. 1.6 takes the stock size or larger, in steps of 6 x 4 KB (the 6 images grow together), up to 53 sectors. The
rest of the check stays as it was. The range goes up to V4.6T. On the logo page, the text says V4.6T writes the logo
over the cable, and the warning for when the radio did not keep the logo says only V4.6T or newer writes it. The exe:
`TempraLink-BJ8300.exe`, sha256 `8c34ddcc4d41beed4e722837139251a10d6c5008b2ddb90711fe902c08ef6f2d`.

Tested on the PC: Tempra Link's tests (the new ones for the `.anc` size and the one for the build's `.anc`, which checks
out at 4,112,992 B), the check through the CHIRP driver and the layout at the five scales. Not tested on the radio.

## v187 — Dec 1 — the flash room opened, the logo over the cable and SYSTEM > MEMORY (V4.6T, in testing)

The new code now lives in the TEMPRA file, which the assembler puts in the app area's file chain, between
`cfg_tool.bin` and `eq_cfg_hw.bin`, the way the Dec 1 diagnostic proved on the radio. The firmware had 141 B free and
now has room to grow up to 212 KB. TEMPRA has the fewest 4 KB sectors the code fits in (2, in this version), and the 6
images grow by that much.

- **What moved to TEMPRA:** the code at the end of the image (3260 B), the spectrum's, which lived in the voice files C0
  and C1 (the voices are back to the stock ones), and the menu table, with 128 slots (it had 98, all taken).
- **The logo over the cable:** until v186 the radio answered the ACK without writing the logo, and Tempra Link warned
  on the read-back. Writing the logo the radio already had went through, because the read-back matched, and that is
  what confused one of the owner's tests: the PNG saved from the radio went through, and another image did not. Now
  the cable writes the logo's 11 sectors.
- **SYSTEM > MEMORY:** three lines, like VERSION's.
  - `FLASH 1MB FREE 204K`: the flash size read from the chip at boot and the code room left.
  - `DATA 1MB FREE 312K`: the data chip's size, by mirroring, and the map's free room.
  - `RAM 208K USED 125K`.
- **The build:** `carimbo_fim` is gone, because TEMPRA's CRC already makes the loader rewrite it. Three checks come in:
  the chain with TEMPRA (2f), the `tone` directory equal to the stock one (2g) and the flashing simulated by the
  loader's rule, coming from V0.12 and V4.5T (2k, `scripts/carregador.py`). Built without TEMPRA, the build gives V4.5T
  byte for byte.
- **V4.6T:** the version already carries the name (VERSION and the cable answer `V4.6T`), with Tempra Link's range and
  the CHIRP driver's `FIRMWARES` up to it. The CHIRP module keeps its published name. `BJ8300_BANK.anc` (outside
  `firmware/releases/`), 4,112,992 B, sha256 `b27113959823b1a849c398d4c19cb1d9af6806fba1f5b51415aa5476ecc6e779`.

Tested on the PC: the build ("tudo certo", the stack in the three roots), the firmware tests, the CHIRP driver's,
Tempra Link's and the preview, with the new MEMORY scene. On the radio, v187 has not been tested yet.
[Section 51](reverse-engineering.md#51-the-tempra-file-the-logo-over-the-cable-and-system--memory-v187-v46t-in-testing).

## Diagnostic — Dec 1 — the flash room up to the VM (not released)

The owner asked to find out the size of the firmware flash and whether room could be opened in it, as it was full
(141 B free). The uboot and the flashing loader, which this document took as encrypted with an unknown cipher, can be
read: the uboot has its header and body encrypted separately with the usual key, and the loader uses the CrcDecode
cipher. Out of them came:

- the loader's rule: it only rewrites the files that changed and the image's last sector;
- the real cause of v28's boot loop: the new code was no longer in the last sector and was not written;
- the right place of the VM: it starts at `0xCF000`, and 212 KB fit between the end of the image and it.

The diagnostic, on top of V4.5T, puts a new file in the app area's file chain (where the loader rewrites it), with
212 KB of test pattern and a routine that runs from there, and shows the result on the Hardware line of
SYSTEM > VERSION. On the radio: `EXT 211K 1MB`. The 212 KB were written and read back right, code ran from the new
room, and the flash is 1 MB. `BJ8300_DIAG_FLASH.anc` (outside `firmware/releases/`, and the code outside the
repository): sha256 `f629bc94e6514e16ff468ee88ea20731dd818239dc14747a74cd7c3f48b6cfcc`.
[Section 50](reverse-engineering.md#50-the-uboot-the-loader-and-the-room-up-to-the-vm-dec-1-diagnostic).

## V4.5T — Dec 1 — the QT scan's found tone and Tempra Link at any screen scale

v186 becomes **V4.5T**, at the owner's request: the same code, with the version name (`VERSION` and the cable answer
`V4.5T`). The release brings the **tone found by QT scan** in the state card, in amber, with no leftover of `SCANNING`
(v186), and **Tempra Link 1.5**, with the window at any screen scale and resolution. The firmware:
`firmware/releases/BJ8300_BANK_v4.5T.anc`, sha256 `7daf19e5588edaf36866be0b6b16a414f79cbfe3c9d2be38f77c1f447baa5f7a`.

- **Tempra Link 1.5:** goes out in the release as `TempraLink-BJ8300_v1.5.exe`, with the `FAIXA` from V3.8T to
  V4.5T; sha256 `ec0f341ab92a7de47c9a900769387dec021b806ad25c7fce5ac580dce442d828`.
- **CHIRP driver:** the module becomes `bj8300_v4.5TEMPRA.py` (model `BJ8300_v4.5TEMPRA`), with V4.4T's in
  `MODEL_COMPAT`, and the `FIRMWARES` go up to V4.5T.
- **The documentation:** the README and the wiki move to V4.5T and Tempra Link 1.5, with what is new; the radio
  features page describes the QT scan's found tone, with its screen (`tela-scanqt-tom.png`, from preview scene 13b),
  and the space on the development page gets `.mortos39`; the Tempra Link manual photos were retaken with V4.5T and
  Tempra Link 1.5, and the stock-firmware one shows again the question that offers the version (V4.4T's was taken
  in the middle of the reading).

Tested on the PC: the build ("all good"), the firmware tests, the CHIRP driver's and Tempra Link's, with the layout one
at the five scales. On the radio, v186 was not tested before the release. Published in the
[V4.5T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.5T), with Tempra Link, the CHIRP
module, the flasher and the cable driver.

## Tempra Link 1.5 — Nov 30 — the window at any screen scale

A user sent a photo (issue #4): in ROGER CUSTOM, with the Windows screen at 125% (1920 × 1080), the timeline covered
the Play, From selected, New notes, + Pause and Delete buttons. The timeline and the piano were created with 96 dpi
numbers, while the rest of the page, which comes from the `.dfm`, was already scaled. A new test, which opens the real
window faking the scale, reproduced the photo and found more spots that broke outside 100%:

- the whole of ROGER: the timeline over the buttons, the hint cut on its last line and, at 175% and 200%, the title
  over the notes summary and the presets outside the panel;
- the notes on the banks, radio and firmware pages, which at 150% and 175% needed more lines than fitted;
- the brand over the model, at the top of the navigation, at 150%;
- at the window's minimum size, which let it shrink below what the pages need (even at 100%): the page title over the
  port choice, the Tempra Link button below the firmware page and the remote control notes below the page.

What changed:

- The screens start from the design measures (at 100%), in the window's scale, and grow where the text needs it: a
  multi-line label gets the text's height, a button the text's width, and whatever comes after moves by the same
  amount; a row of buttons that does not fit wraps to the next line (`AjustaAltura` and `Enfileira`, in `Visual.pas`).
  At 100%, the pages stay as they were, pixel for pixel.
- The content never gets smaller than the design (1180 × 720 at 100%): in a smaller window, it scrolls instead of
  shrinking. The window opens inside the monitor's work area, and its minimum does not go past that area: on a
  1366 × 768, or a 1920 × 1080 at 175%, it fits the screen and scrolls.
- The status line, at the bottom, is cut with an ellipsis as before, and now the whole message shows in the mouse hint;
  so do the page title and the ROGER one.
- The top bands take the text's height.
- `compilar.bat` runs the new test (`tempralink/testes/TesteLayout.dpr`) at 100%, 125%, 150%, 175% and 200%.
- Tempra Link moves to 1.5 (the exe at the root); the V4.4T release keeps 1.4.

Tested on the PC: the new test at the five scales, with the window at its normal size, at its minimum and in a small
window, and with the four bands (1,924 controls per scale); before the fix, it fails at 125% on ROGER, as in the photo.
Tempra Link's tests and the check through the CHIRP driver. At 100%, the photos of every page, before and after, are
equal, except for the time in the Log and 1 pixel in the ROGER notes summary. The same goes for the UV-17L's Tempra
Link. On the user's PC, nothing yet.

## v186 — Nov 30 — the QT scan's found tone in the state card (in test)

A user sent a photo (issue #4): in the QT scan, with a tone found, the screen showed 136.5 and, right below it, the
bottom half of `SCANNING`. The found tone still came from the stock routine (`0x01E45BD2`), which wrote it in white on
the old screen's state row and only cleared down to the middle of the new card. That routine is now replaced whole,
and the tone goes in the state card itself, in amber, like on the UV-17L: `136.5` for CTCSS, `D023N` for DCS, the raw
word in hexadecimal for a DCS not in the table, and `NONE` when there is no tone. The title and the `CTCSS / DCS` row
stay as they were.

- The space: the stock routine's body (228 B) becomes `.mortos39` and takes the new code and `desenha_resumo`, moved
  out of `.livre`. That leaves 14 B free in `.livre` (it was 2), 4 at the end and 6 in `.mortos39`.
- The stack: `pilha.py` now counts the radio routines replaced whole (since v173) and the tone one; it used to measure
  the stock routine in their place.
- Tempra Link's remote control: the snapshot does not change (version 195), and Tempra Link 1.4 keeps drawing the
  screen. With a tone found, the PC shows `STOP`: the tone only comes from the routine's parameter, and RAM does not say
  whether it is CTCSS or DCS.
- The `VERSION` item stays `V4.4T`: nothing changed in what the firmware stores or answers.
- `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `bcca82e98ff5d23c85755559f011a7f5f977da34f920be8f31daf0dd0d2249ac`.

Tested on the PC:
- the build checks everything, with the routine replacement (4h) and the stack at the three roots at the stock 740,
  620 and 696 B;
- the disassembly shows the entry `0x01E45BD2` as a `goto` to `b_scanqt_tom`;
- the preview: the new scenes `13b-scanqt-ctcss` and `13c-scanqt-dcs`, through the same routine the radio calls, on top
  of the `SCANNING` screen;
- `tests/teste_scanqt.py` (new) checks the four texts and the edges;
- the firmware tests, the CHIRP driver's test and Tempra Link's screen drawing: the 105 scenes the snapshot carries are
  still equal.

The preview caught two bugs before the radio: an endless loop in `digitos` and the tone cut to 8 bits (136.5 came out
as 8.5); both are in
[section 49 of the reverse engineering](reverse-engineering.md#49-the-qt-scans-found-tone-in-the-state-card-v186). On
the radio, nothing yet.

## V4.4T — Nov 30 — each watch's banks, with their label, and Tempra Link 1.4

v185 becomes **V4.4T**, at the owner's request. The release brings **each watch's banks** (v181: ACTIVE turns on the
ones of the watch in evidence, and up/down and the scan on it only see their channels), the **bank label** in the info
row (v182 to v185: `BK03`, `BK+` or `ALL`, always, in cyan, and only with the side on a channel), the never-written
bank that does not count (v183) and the channel that came back wrong on the TRIPLE watch change (v184), with **Tempra
Link 1.4**. The firmware is v185's, which already had the version name: `firmware/releases/BJ8300_BANK_v4.4T.anc`,
sha256 `ef3f74020e70520a4cec6e323a1362427cab819c73c8a8f14a36475f736115b5`.

- **Tempra Link 1.4:** goes out in the release as `TempraLink-BJ8300_v1.4.exe`, with a user's suggestions (channels
  like a spreadsheet: paste into many cells, type in the lists, move, insert, remove and compact rows; moving banks up
  and down; the banks from the stock zones; the PC keyboard on the remote), each watch's banks and what came from the
  owner's test (the arrows on the remote, the pages paused while the remote is on and the change that counts at once).
  The `FAIXA` already went from V3.8T to V4.4T since v181.
- **CHIRP driver:** the module becomes `bj8300_v4.4TEMPRA.py` (model `BJ8300_v4.4TEMPRA`), with V4.3T's in
  `MODEL_COMPAT`; the `FIRMWARES` already went up to V4.4T, and each bank's **Enabled on A/B/C** came in v181.
- **The documentation:** the README and the wiki move to V4.4T, with what is new. The 22 documentation screens with the
  label row were rebuilt from the preview, now with the bank label; the radio features page gets the screen of the
  watch's banks (a preview scene that already existed); and the Tempra Link manual photos were retaken with V4.4T and
  Tempra Link 1.4.

Tested on the PC: the build ("all good", the same sha as v185), the firmware tests, the CHIRP driver's and Tempra
Link's. On the owner's radio, v181 and v182 were tested; from v183 to v185, nothing recorded on the radio before the
release. Published in the [V4.4T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.4T),
with Tempra Link, the CHIRP module, the flasher and the cable driver.

## v185 — Nov 30 — the bank label in cyan, and only on a channel (V4.4T, in test)

The owner found the bank label's strong blue out of place in the screen's theme and picked, from a preview with five
colours, the one that follows the theme's coloured labels (H, NR, NG and RX): a dark background (`#0e3a44`) and cyan
text (`#67e8f9`), instead of the blue background (`#1d4f91`) with the other labels' light text. Tempra Link's remote
control draws it the same way (its screen drawing was rebuilt), and the UV-17L got the same colour.

In the same round, the owner found the label confusing on the VFO, which goes through neither channels nor banks
(the arrows change the frequency, the scan sweeps frequencies, and SAVE stores the channel without touching any
bank): now it only shows with the side on a channel, and on the VFO the row starts with the power and goes on to
FM/AM.

- The space: the text in its own colour cost 10 B in `info`, and the VFO test 12 B in `informacoes`; the power's
  texts (the 12 B table) went to the end of the image, where its colours already were. That leaves 2 B free in
  `.livre` and 4 at the end.
- `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `ef3f74020e70520a4cec6e323a1362427cab819c73c8a8f14a36475f736115b5`.

Tested on the PC: the build checks everything (the stack at the three roots at the stock 740, 620 and 696 B), the
disassembly of `info` (the two new colours on the bank and the usual ones on the other labels) and of `informacoes`
(`l->canal` at 0 skips the label without changing x), the preview (the VFO scenes without the label, the channel ones
with it), the firmware tests, Tempra Link's screen drawing (the 105 scenes the snapshot carries equal to the preview,
pixel by pixel, and the test samples rebuilt) and Tempra Link's test battery. On the radio, nothing yet.

## v184 — Nov 29 — A and B changing channel on the way back from C (V4.4T, in test)

The owner, in TRIPLE, with A and B on ALL and C on BK06: A on a channel, changed to 100, then A → B → C → A, and A came
back on a channel the owner had not set (200, in the owner's example); B too, and C stayed on its own. The A/B key from
C to A gives B back to side B and reloads both sides through the stock routine (`0x01E3A812`), which takes each side to
the first channel of the maps from its own and stores it there. The maps were still C's (BK06), because `filtra_uniao`
only rebuilt them with different banks on the two sides, and A and B were the same: both went to the first BK06 channel
from theirs. The same held for B → C with A and C the same and B different, and for leaving the menu in SINGLE with C in
evidence. Now the maps only stay as they are when the three watches have the same banks; otherwise the reload runs with
the union of the two sides' banks. In DUAL the A/B key does not go through the reload, and the defect did not show up
(from reading the code and from the new test).

- The space: `vigia_do_lado` moved from `.livre` to the end of the image (`.livre` overflowed by 2 B).
- `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `db5225e0a3249f30289c26423fa98e307bf775baf164090160e2ccc8da796e5a`.

Tested on the PC: the build checks everything (the stack at the three roots at the stock 740, 620 and 696 B), the
firmware tests and the new `tests/teste_vigias.py`, which runs the watch-change and filter routines of `bancos.c` over an
imitation of the stock ones (the side swap, the revalidation, the reload and the arrow, as the disassembly shows them).
With v183's `bancos.c` it reproduces the defect (A and B on the first BK06 channel); with v184's the channels stay put,
with four bank combinations in TRIPLE, the switch to SINGLE and DUAL, and with the same banks on all three the A/B key
still does not rebuild the maps. On the radio, nothing yet.

## Tempra Link 1.4 — Nov 29 — the remote's keyboard, the paused pages and the change that counts at once

The owner tested the remote control and the cell editing and asked for three things:

- **The arrows on the remote control:** with the focus on a button of the page (Connect, after clicking it), the arrows
  moved the focus around the buttons and never reached the radio, and Enter pressed Disconnect. The VCL asks the window
  for those keys as dialog keys before the remote's keyboard sees them. Now, with the remote control on and its page
  open, the arrows, Enter and Esc go to the radio wherever the focus is (outside a field or a list); the sideways arrows,
  which the radio does not have, do nothing.
- **The other pages paused:** with the remote control on, the other pages show dimmed in the navigation, and clicking
  one stays on the remote control, with a notice that Disconnect must be clicked. Before, one could go to them, with
  their buttons stopped.
- **The change counts at once:** a cell's list picked with the mouse closed showing the new value, which only counted
  (and only lit up Write to radio) on leaving the cell; with the arrows, only on Enter. The cause: the VCL grid keeps the
  notice (the `WM_COMMAND`) of the controls inside it that are not its own editor, and Tempra Link's cell editors went
  without `OnChange`, `OnSelect` and `OnCloseUp`. Tempra Link's grid now hands it back to them. A pick in the list counts
  at once, with the list still open (the picks of one go in a single Undo, and Esc goes back to the value before), and
  text that differs from the cell's already lights up Write to radio. On writing, reading, opening a backup and closing
  the window, the text still in the cell goes in as a change.

The version goes up to 1.4 (`VERSAO_TEMPRA_LINK` and `Recursos.rc`). The UV-17L's Tempra Link got the same, without a
new version. The phone app does not need it: the radio page turns the remote control off when leaving it, and picks and
texts already count on the tap and on OK (from reading the code, not tested on a phone).

Tested on the PC: the copy of the program connected to the simulated radio, with keys and clicks sent through the
window's queue, reproduced the three defects before the fix (the focus moving with the arrows and Enter turning the
remote off; the list picked with the mouse and the one changed with the arrows not counting; typed text not lighting
the button) and, after it, the arrows, Enter and Esc reaching the simulated radio, clicks on three pages staying on the
remote with the notice, the navigation back after disconnecting, the list counting at once, Esc going back to the value
before, three arrows in a single Undo and the text going along when clicking Write to radio. The real-window test passes
in full (63 checks), and the UV-17L's, with 18 new checks for 1.4, too. Tempra Link's test battery passes in both. On the
radio, nothing yet.

## v183 — Nov 29 — a bank never written has no channel (V4.4T, in test)

The owner tested v182: one bank, several, all and none worked, but with only the banks that have channels on the label
stayed `BK+`, and banks with no channels turned on. The count of banks with channels read each bank's map straight from
flash, and a bank that was never written is an erased sector (`0xFF`), read as a map with every channel: the banks the
owner never used counted as full. Now a bank whose record does not start with the `B` of the `BCO1` mark has no channel: the
label shows `ALL` with the real banks on, and ACTIVE refuses the never-written bank (`BANK EMPTY`), as it already
refused a written one with no channels.

- The space: `MARCA_DE`, which expanded whole inside `le_registro` and `setor_livre`, became a single routine with the
  four sectors after the banks in a table (62 B less).
- `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `7c7dace1cdc9ac3ee4fe4e61c2ff23bc81f27f5a1de6aa7dd198aedd9a194f5b`.

Tested on the PC: the build checks everything (the stack at the three roots at the stock 740, 620 and 696 B) and the
firmware tests. On the radio, nothing yet.

## v182 — Nov 29 — the bank label always, and blue (V4.4T, in test)

The owner tested v181 on the radio: each watch's banks worked, but with their 6 banks on in all three the label did not
show (the watches had the same banks), and it showed on all of them as soon as one changed. They asked for the label
always, with `ALL` also when every bank that has channels is on, and in a colour of its own.

- **The label always**, right after the power, on a blue background (`#1d4f91`), outside the power colours: `BK03` with
  one bank, `BK+` with more than one, `ALL` with no bank on or with every bank that has channels on. The remote control
  shows it the same way.
- **The every-bank-on mark** lives in byte 7 of the banks header (it was the reserved one, written as 0): one bit per
  watch and bit 3 for "mark made". The radio redoes it at boot and whenever the banks change from the menu (ACTIVE,
  CHANNELS and DELETE), reading each bank's map against the channels that exist, and only writes the header when the
  mark changes. The old 10-byte header comes out in the new format at the first boot. The old firmware, Tempra Link and
  CHIRP copy the byte as it is.
- **The space** (the mark cost about 170 B, with 16 free): equal option lists became one under other names (the
  COMPRESSOR's, the EXPANDER's and the MODEM GAIN's; the MIC AGC's, the DE-EMPHASIS's and the DECODE's), and so did the
  texts repeated across files (the lists' `DEFAULT`, `CALLSIGN`, `SAVE`, `NAME`, `CH NAME`, `RADIO` and the radio
  settings' names); the eight modem registers when the MESSAGES screen opens come from a table, in the same order; and
  three small routines moved to `.livre`. The colour is picked inside the label routine, without changing the stack. Every
  preview scene without the label row came out equal pixel by pixel.
- `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `96dcb98fcb5c8f0b9b94d76c0eafe33a1ec0a952bb520065f2cc5e11df8f11b7`.

Tested on the PC: the build checks everything (`RESULTADO: tudo certo`, the stack at the three roots at the stock 740,
620 and 696 B), the firmware tests, the preview (the 60 scenes with the label row changed only in it), the remote
control snapshot, Tempra Link's tests and CHIRP's. On the radio, nothing yet.

## Diagnostic — Nov 29 — the volume knob (not released)

On top of v181, the MESSAGES screen replaced with a reading of the slow ADC's channels 0 to 14 (the mean and the peak to
peak of each), to see whether the volume knob reaches the processor: the owner wants its level on the screen. From
minimum to maximum, with the squelch on and at OFF, no channel followed the knob; it is in the audio path, and showing
its level would need a change on the board. `BJ8300_DIAG_ADC.anc` (outside `firmware/releases/`, and the code outside
the repository): sha256 `12668eee7cf095652ef523fc80c9b647b0087fb956c8983a61cc85ce4c533907`. [Section 47](reverse-engineering.md#47-the-volume-knob-does-not-reach-the-processor-nov-29-diagnostic).

## v181 — Nov 29 — each watch's banks (V4.4T, in test)

The user who sent the Tempra Link suggestions asked for item 7 of them: turning a bank on in A should not turn it on in
B and C. Now **BANKS > ACTIVE** turns on and off the banks of the watch in evidence (A, B or C, which the A/B key brings
into evidence), and up/down, the scan and the typed number on it only see their channels.

- **The label.** When the watches do not have the same banks, the label row of the side in evidence shows its own, right
  after the power: `BK03` with one bank, `BK+` with more than one, `ALL` with every channel. The remote control shows it
  too (the snapshot carries one more byte).
- **The banks header** has 16 bytes: the 10 from before, which the old firmware keeps reading, and B's and C's enabled
  banks, with a new checksum. A header from before applies to all three watches: updating does not lose the banks.
- **The maps** are the watch in evidence's and are rebuilt when the watch changes. The stock reload of both sides (the
  SAVE's, the VFO/MR key's and the mode nibble's) and the DELETE's DELCH run with the union of the two watches on screen,
  so a side does not land on a channel of the other's banks; then each side is checked against its own watch's banks.
- **The space.** The firmware had 141 B free and the item cost about 500. The reachability scan of the whole image
  showed that the stock code with no caller had all been used already (412 B left, in pieces), and that replacing whole
  the stock routines of the main screen would change screens that run in them (NOAA, DTMF, the cable session). The
  space came from our own code: the DUAL and TRIPLE card and the SINGLE one became a single routine (600 B), without
  changing a pixel in the preview's 121 scenes. The interface's and the signal loop's stack stayed at the stock 740 and
  620 B.
- Tempra Link (Windows and Android) got an active column per watch on the Banks page, and the CHIRP driver Enabled on A,
  on B and on C. Both ranges go up to V4.4T.
- **V4.4T:** under test, with v181. `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256
  `eee683685002f15a3cb0831ae1889d084295a06aa23c9d5752585c27de74b662`.

Tested on the PC: the build checks everything (`RESULTADO: tudo certo`, the stack at the three roots), the firmware
tests (the APRS RX one and the remote control one with the new routines imitated), the preview (125 scenes, the 4 label
ones new), the remote control snapshot (105 scenes equal pixel by pixel in the app), Tempra Link's 182 tests, the real
window test and CHIRP's. On the radio, nothing yet.

## Tempra Link — Nov 29 — spreadsheet-like paste, the keyboard and the channel order

The user who found the backup bug sent suggestions for Tempra Link, after using it with the channels that came from the
stock firmware.

- **Copy and paste like a spreadsheet:** chosen from the No. column, the whole channel goes, as before; from another
  column, only the cells. A value pasted on several chosen cells goes to all of them, and a block goes from the chosen
  cell on. A value that does not fit the column (a power that does not exist, a bank 17) undoes the paste and says which.
- **Typing in list cells:** the letter picks the option that starts with it, on the chosen rows ("1" and "5" in a row
  give group 15), in a single Undo. In the Banks column, the bank number puts it on or takes it off; 1 waits 0.8 s, for
  Enter or for the second digit (10 to 16).
- **The bank selector with several rows** changes only the bank checked or unchecked. Before, it put the cursor row's
  set on all of them, and each channel's other banks were lost.
- **The channel order:** writing another number in the No. column moves the channel (the one there and the ones right
  after it move down to the first free number); with the right button, Insert row (Ctrl++), Remove row (Ctrl+-) and
  Compact the numbering. The record goes whole, with the banks, and the channel of TRIPLE's C follows; the radio keeps
  A's and B's in the flash log (`0xE000`), which the cable does not write, and they stay at the number they were on. A
  band at the top tells what changed number, with the Undo.
- **The banks:** moving a bank up and down, with the name, the channels and the on/off, and the banks from the stock
  zones: the stock firmware's 15 zones of 64 channels in banks 1 to 15, for those who flashed TEMPRA over it (the
  channels were in the zones, which TEMPRA does not use, and ended up out of any bank).
- **The PC keyboard in the remote control:** the arrows, Enter (MENU), Backspace and Esc (EXIT), the digits, * and #
  (from each country's keyboard), F2 and F3 (PF2 and PF3) and space (PTT, which only transmits over Bluetooth). Holding
  the key holds the radio's, and it releases by itself if the window loses focus.

The animated boot logo was left out: the firmware has no room for the frames or for the code. Banks turned on per side
(A, B and C) depend on making room in the firmware, and were left for study. The UV-17L's Tempra Link got the same,
except the zones, which its stock firmware did not have.

Tested on the PC: 15 new tests in the suite (on the simulated radio, the order byte by byte, each channel's banks without
inheriting a deleted channel's bit, C's channel, the full table, the zones, swapping two banks and the write), and a test
of the real window, with 61 checks (copy, paste, typing, the banks, move, insert, remove, compact, the zones and the
remote's keys). On the radio, nothing yet. It goes into Tempra Link 1.4.

## Tempra Link 1.3 — Nov 28 — the V4.3T release's Tempra Link

At the owner's request, Tempra Link 1.3 becomes the one in the [V4.3T release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T): `TempraLink-BJ8300_v1.2.exe`
left it and `TempraLink-BJ8300_v1.3.exe` came in, which is the `TempraLink-BJ8300.exe` of commit `e8a3903` (sha256
`aa5af3c14f947c52c8c9cb52831a88284262591a63c4162e347c4a8c97e9ece0`), and the release notes tell of the swap. The tag does not change. Whoever has 1.1 or 1.2 gets the new-version
notice in the program itself, which finds the newest Tempra Link by the file name in the releases. The README, the
flashing page, the versions page and the Tempra Link manual now cite 1.3; the manual's photos still show "version 1.1"
in the corner. The phone app, which also restores backups now, stays at 1.0, with no APK in the release.

## Tempra Link 1.3 — Nov 28 — an opened backup restores

A user changed channels and banks in Tempra Link, played with the radio and, when writing, was told the radio had
changed since it was read. They saved a backup, read the radio again and opened the backup: everything showed up, but
**Write to radio** stayed grayed out, and changing a channel name wrote only that channel, without the banks. `Abre` put
the backup in as both the read memory and the current one, and writing sends what differs between the two: with a
backup open, nothing. The old "restore" only skipped the check against the read memory.

- **An opened backup restores:** **Write to radio** works as soon as it opens, even with no change, and every writable
  piece goes; what the radio already has the same is skipped, and the rest is written over it (channels, settings,
  banks, texts, DTMF, VFOs, radio memories and ROGER). The calibration, which belongs to each radio, is not written: it
  is read, and the memory keeps the radio's (MIC GAIN's DEFAULT depends on it). The question before writing says it is
  a restore.
- **VFO C with C on side B** (TRIPLE) is checked against the WATCH the radio has right then, not the backup's or the
  reading's, and only when VFO C really has to go.
- **The turn-the-radio-off-and-on notice** comes from what was actually written.
- **The Backup page text** grows with it: the new sentence, on what a restore writes, cut off the last line.

The phone app got the same, and so did the UV-17L's Tempra Link. The new test follows the user's path (the changes,
the radio changed, the conflict, the backup, the new reading and the opened backup) and checks the simulated radio byte
by byte against the backup, the radio's calibration, and that a second restore writes nothing; with the old code, 6 of
its 10 checks fail. In a copy of the program with the simulated radio, on screen: the button lit when the backup opens,
the restore question, "Written and checked" and the new reading with the channel only the backup had. On the radio,
nothing yet. Tempra Link's version becomes 1.3 with this change.

## Tempra Link 1.2 — Nov 28 — the V4.3T release's Tempra Link

At the owner's request, Tempra Link 1.2 becomes the one in the
[V4.3T release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T): `TempraLink-BJ8300_v1.1.exe` left it
and `TempraLink-BJ8300_v1.2.exe` came in, which is the `TempraLink-BJ8300.exe` of commit `9610d3f` (sha256
`17d5604c481f50b520510ad335ed773000462b590284e61e818fc5488431712c`), and the release notes tell about the swap. The tag does not move. Whoever has 1.1 gets the new-version
notice in the program itself, which finds the newest Tempra Link by the file name in the releases. The README, the
flashing page, the versions page and the Tempra Link manual now name 1.2; the manual's photos still show "version 1.1"
in the corner. The phone app stays at 1.0, with no APK in the release.

## Tempra Link 1.2 — Nov 28 — the remote's PTT over Bluetooth only, and the cable back after it

The owner pressed the remote control's PTT over the cable, and the link dropped with "A device attached to the system is
not functioning": the cable's USB chip locked up with the radio's RF while transmitting (the plug sits next to the
antenna). Only replugging the USB brought it back, without turning the radio off. And after using the remote control
over Bluetooth, the cable would no longer connect ("The radio answered B7 instead of entering programming mode") until
the radio was turned off and on.

- **The remote control's PTT only transmits over Bluetooth.** Over the cable, pressing it opens a warning at once (the
  RF locks up the cable's USB chip; the plug takes the microphone and speaker jack, so the voice may not even go on
  the air; use Bluetooth), and the radio does not transmit. The key is released before the warning opens, because the
  mouse release goes to it.
- **The cable back after Bluetooth.** Any write over Bluetooth makes the radio ignore the cable until a session ends or
  it restarts ([section 37](reverse-engineering.md#37-tempra-links-cable-bluetooth-and-room-for-the-remote-control-study-of-nov-17)),
  and the remote control opens no session. Now, when it disconnects over Bluetooth, it opens and closes a short one,
  the same as when it connects; first, it throws away whatever is still coming from the radio until the link goes
  quiet, or the session would read the answer to the last frame (a `7E`) as its own. If it fails, the Log says to turn
  the radio off and on, and the message for when the cable does not answer mentions Bluetooth.

The tests' simulated radio got the firmware's flag (a write over Bluetooth sets it, a session's end clears it), and the
new test stops the remote control right after a screen request, with the portrait still coming: it fails without the
closing session and without the discard. On the owner's radio: the warning showed when pressing PTT over the cable, and
the cable connected again after the remote control over Bluetooth, without turning the radio off. The Tempra Link
manual (PTT and the Bluetooth section) says both. The `B7` the radio sent over the cable is not explained.

## Tempra Link 1.2 — Nov 28 — the new screen after a key, over Bluetooth

The owner, with the previous fix: sometimes the remote's screen changed right after a key, and sometimes it took almost
2 s. The firmware code shows why: `remoto_cabo` keeps only the PC's newest frame (`REM`, `firmware/src/remoto.c`), and
the radio handles it on the next turn of the key loop. When the screen request arrived and, before the radio handled
it, the key-release frame arrived, which goes without the screen, the request was lost, and the app only repeated it
after the 2 s of `RETRATO_ESPERA_MS`. With the radio busy with the key, that happens exactly when one wants to see the
key's effect.

- **A lost request is repeated at once:** each answer from the radio says whether the frame it handled asked for the
  screen. If the answer that closes the request's account comes without that bit, the app asks for the screen again,
  without waiting.
- **The count of answers in the queue:** the answer with the screen bit settles the count of everything written up to
  the request. Until now, each frame the radio did not handle stayed owed in the count, and with screens coming
  non-stop it was never settled by a silence: after four, the app thought the radio's queue was full and held the
  screen back.

The tests' simulated radio now keeps the newest frame and handles it on the loop's turn, like the firmware, and stops
the loop after a new key (how long the real radio stops is not known; the test uses 400 ms). The new test clicks at
random times for 120 s and measures from the click to the new screen: with the previous code, 13 requests were lost and
the longest delay was 2.8 s; with the new one, 18 were lost, all were requested again, and the longest delay was 1.12
s. The fixed firmware was simulated too (the screen bit kept when a newer frame arrives): it adds nothing on top of the
new app, and the firmware does not change. On the owner's radio, over the PC's Bluetooth: 152 whole screens and none
corrupted in 61 s.

- **Tempra Link 1.2:** the program's version (`VERSAO_TEMPRA_LINK` and the exe's version resource) goes to 1.2, with
  the three changes of Nov 28: the message for when Bluetooth does not connect, the screen on a slow link and this one.
  The release has not come out yet; the phone app stays at 1.0.

## Tempra Link — Nov 28 — the remote's screen over Bluetooth on a slow link

A user with Tempra Link 1.1 and the PC's Bluetooth had the remote control's keys working, but the "screen stopped
coming" warning kept appearing and disappearing, and the remote got slow. In their log, screens came every 0.8 to 1.6
s, and 1% to 3% arrived corrupted. The tests' simulated radio, with the link at 40-80 ms per packet, showed why: a
screen that took over 2 s raised the warning and was requested again while it was still arriving; the second one went
into the radio's queue (736 B) behind the first, did not fit, and the following ones arrived corrupted.

- **A screen that is still arriving is not requested again:** while its pieces come less than 0.5 s apart, the app
  waits, and only requests it again once it stops coming.
- **The warning over Bluetooth** only shows after 5 s with no screen, and never while one is arriving: APRS, Morse and
  old firmware send no screen at all, and a slow link does not get that far. Over the cable it stays 1.5 s.
- **The next screen is only requested when it fits in the radio's queue:** each frame from the PC (the keys', and the
  watchdog's every 0.7 s) leaves a 15 B answer there, and the queue only has room for 3 besides the screen. On a slow
  link, a key pressed while the screen was going out went past that, and the next screen, the one showing the key's
  effect, arrived corrupted. The app counts the answers that have not come yet and waits for the room; the ones the
  queue lost are given up when nothing comes in or goes out for 0.5 s.

The Bluetooth screen test gained the 80 ms per packet link and the one that varies from 40 to 70 ms, which fail with
the previous code; and the test's key is now pressed on the first state after the 3rd second, because on a slow link
the states come more than 2 s apart. On the simulated radio, over 120 s: from 21 warnings and 21 corrupted screens to
none of either, with the same speed on a fast link. On the owner's radio, over the PC's Bluetooth: 169 whole screens and
none corrupted in 79 s, one every 0.47 s. The user has not tested it yet. It goes into Tempra Link 1.2.

## Tempra Link — Nov 28 — the message for when Bluetooth finds the radio and does not connect

A user picked the radio over the PC's Bluetooth, which the search had found as BJ8300-TEMPRA, and 23 s later Tempra
Link said the device showed no Bluetooth service and told them to check that the radio's BLUETOOTH was ON. It was: the
search only finds the radio with it on. On Windows, Delphi's `Connect` does nothing; the connection happens inside
`DiscoverServices`, which hides the reason for the failure (the `Status` of `GetGattServicesAsync`) and returns an
empty list. An empty list is a connection that was not made.

- **The new message** says the radio was found and the PC (or the phone) could not connect to it, and explains to
  anyone, technical or not, what to check: the radio must not be connected to or paired with any other computer or
  phone (Android or iPhone, including through the factory app); on each of them, the radio comes off the Bluetooth
  list (it shows up as BJ8300-TEMPRA or walkie-talkie), and on this PC too, because Tempra Link connects without
  pairing; then, with the radio close by, its BLUETOOTH is turned off and on again.

Tested on the PC: the Tempra Link tests and the check against the CHIRP driver. The message was not seen in a real
failure, and the cause of this user's failure is not known yet. It goes into Tempra Link 1.2; release 1.1 does not
have it.

## V4.3T — Nov 27 — the cable speed in the menu, the remote's screen over Bluetooth and the BJ8300-TEMPRA name

v180 becomes **V4.3T**, at the owner's request, after they flashed it and saw the remote control's screen over the PC's
Bluetooth. The release gets **SYSTEM > CABLE SPEED** (v178), the **BJ8300-TEMPRA** name over Bluetooth (v179) and the
BLE output queue that carries the remote's screen (v180), with Tempra Link 1.1. The firmware is v180, which already had
the version name: `firmware/releases/BJ8300_BANK_v4.3T.anc`, sha256 `eaba1c6a3d4a17ec3250b30ac45ca513d0870c0b899ea3a4afe3cea4780593ab`.

- **Tempra Link 1.1:** goes out in the release, as `TempraLink-BJ8300_v1.1.exe`. `FAIXA` already went from V3.8T to
  V4.3T since v178.
- **CHIRP driver:** the module becomes `bj8300_v4.3TEMPRA.py` (model `BJ8300_v4.3TEMPRA`), with V4.2T's in
  `MODEL_COMPAT`; `FIRMWARES` already went up to V4.3T.
- **The documentation:** the README and the wiki move to V4.3T. The radio features page gets the **SYSTEM > CABLE
  SPEED** screen (a new preview scene), and the flashing page and the Tempra Link manual, what to do when, with V4.2T,
  the cable does not talk (issues #1 and #3): flash V4.3T with BinTalk, since it starts at 57600. The README also
  shows ROGER CUSTOM and the boot logo in Tempra Link, and the manual's photos were retaken with V4.3T and Tempra Link
  1.1.

Tested on the PC: the build ("tudo certo", the same sha as v180), the firmware tests, the CHIRP driver's and Tempra
Link's. On the owner's radio, v180 flashed, and the remote control's screen over the PC's Bluetooth worked; CABLE SPEED
at 115200 and 460800 and the cables of issues #1 and #3, not yet. Released in the
[V4.3T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.3T), with Tempra Link, the CHIRP
module, the flasher and the cable driver.

## v180 — Nov 27 — the remote control's screen over Bluetooth (V4.3T under test)

The owner flashed v179 and started the remote control over Bluetooth in the PC Tempra Link: the keys reached the radio,
and the screen did not come. The disassembly showed why, and it holds for the phone too: the screen over Bluetooth never
arrived whole
([section 37](reverse-engineering.md#37-tempra-links-cable-bluetooth-and-room-for-the-remote-control-study-of-nov-17)).

- **The Bluetooth queue:** the radio sends over BLE through a queue in the chip's library, 512 B, where each
  notification takes what it carries plus 6, and one that does not fit is dropped silently. The answer and the screen
  go out at once (27 notifications of up to 20 B, 687 B in the queue), and the last 7 pieces, with the checksums, never
  went out. One byte changes: the radio hands the library MTU 23 instead of 247, and the queue grows to 736 B, in the
  same 947 B buffer. The image does not grow. Programming over Bluetooth, never tested, now goes in packets of up to
  23 B.
- **V4.3T:** still under test, now with v180. `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256
  `eaba1c6a3d4a17ec3250b30ac45ca513d0870c0b899ea3a4afe3cea4780593ab`, replacing v179's.
- **Tempra Link, on the PC and on the phone:** over Bluetooth, the next screen is asked for only after the previous one
  arrives, or after 2 s without it; and while it has not arrived, the PC's frame goes only every 700 ms, enough for the
  radio's 1 s watchdog, because each answer joins the queue behind the screen and takes room from the next one. At the
  end of each connection the Log says how many screens arrived whole and how many corrupted. Over the cable nothing
  changes.
- **CHIRP driver:** it does not use Bluetooth, and nothing changes.

Tested on the PC: the build ("tudo certo"; one byte more than v179), with the new check that the answer and the screen
fit in the queue, and `tests/teste_bj8300.py`; `compilar.bat` (all tests passed), with the simulated radio given the
Bluetooth queue: in the 512 B one no screen arrives whole; in the 736 B one they all arrive, with a key pressed in the
middle and also on a slow link (one packet every 50 ms); and without asking for one at a time, the slow link fills the
queue again. And the phone APK. On the owner's radio, flashed: the remote control over Bluetooth in the PC Tempra Link,
with the screen, "worked" ("deu certo"). The phone, and how fast the screen comes, were not reported. Before that, v179:
the keys over Bluetooth, and no screen.

## v179 — Nov 27 — the Bluetooth name: BJ8300-TEMPRA (V4.3T under test)

The owner's request: the radio advertised `walkie-talkie`, the stock name, and the Bluetooth search listed the
headphones, phones and TVs around along with it.

- **The name:** `BJ8300-TEMPRA`, with the stock name's 13 letters. The advertisement, the scan response and the copy in
  RAM copy 13 fixed bytes from the same string, which is replaced in place, with no code
  ([section 37](reverse-engineering.md#37-tempra-links-cable-bluetooth-and-room-for-the-remote-control-study-of-nov-17)).
- **V4.3T:** still under test, now with v179. `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256
  `fb53011d6dc5cf09b653bef9ad3f4cd84d347e51c4755ba77515adcf93619dfb`, replacing v178's.
- **Tempra Link, on the PC and on the phone:** the Bluetooth search shows only radios advertising `BJ8300-TEMPRA`, by
  the name that came in the advertisement (on Android, the device's stored name may be one from an earlier connection).
  With older firmware the radio does not show up, and the notice says to flash V4.3T over the cable; the radios
  remembered on the phone still connect by address. The `FAIXA` does not change.
- **CHIRP driver:** it does not use Bluetooth, and nothing changes.

Tested on the PC: the build ("tudo certo"; 12 bytes more than v178, because the hyphen was already in place),
`compilar.bat` (all tests passed) and the phone APK. On the owner's radio: `BJ8300-TEMPRA` in the PC search, which is
how the remote control connected (the keys came, and the screen only with v180); on the phone, not reported. Before
that, v178 on the owner's radio: it flashed, and the remote control worked over the cable and over Bluetooth, the latter
without the screen, which the PC Tempra Link did not ask for over it yet.

## Tempra Link 1.1 — Nov 27 — Bluetooth on Windows, the new-version bands and the cable speed (not tested on the radio)

From GitHub issues #1 and #3 and from a crash the owner found in Tempra Link 1.0:

- **Writing over Bluetooth on Windows:** Delphi's `WriteCharacteristic` returns before sending, and the value was read
  later, when it could already be the next request's; above 20 B the radio got the requests scrambled and refused the
  cipher ("The radio did not accept the protocol's cipher", in issue #1). Now each write waits for its confirmation (up
  to 3 s) before the next one. Nothing changes on Android.
- **The crash when choosing Bluetooth:** the Windows search (the WinRT watcher) runs on a thread without COM, and closing
  the port list raised an access violation. The program now turns on the process's COM (`CoIncrementMTAUsage`) at
  startup.
- **The bands at the top of the window:** the one for a new Tempra Link, in place of the question at startup (its button
  asks and updates); the one for new firmware, after reading the radio, when GitHub has a TEMPRA newer than the radio's
  (its button goes to the Firmware page); and the cable speed one, when V4.3T talked below 460800: it explains SYSTEM >
  CABLE SPEED and says to go back to the last speed that worked, with **Don't show again**. The × hides the band until
  the program closes.
- **"The radio did not answer"**, over the cable, gets the hint to set the radio's CABLE SPEED back to the previous
  speed.
- **The speed in the window:** the right corner of the bottom bar shows the speed at which the radio answered in the
  last conversation (`Cable at 460800 bps`), or `Bluetooth`. It is empty before the radio answers and after changing the
  port; while reading or writing, the progress bar covers it.
- **The remote control reconnecting:** after a USB drop, the reopened port always came back at 460800, and with CABLE
  SPEED at 115200 or 57600 the remote stayed at "Reconnecting..." forever. Now it comes back at the speed the radio was
  talking at and, with no answer, tries the others, one at a time: CABLE SPEED changed through the remote itself reboots
  the radio at the new one.
- **The radio screen in the remote control over Bluetooth:** the PC Tempra Link now asks for it over Bluetooth too,
  like the phone app: one at a time, and none while PTT is held. Until now it came only over the cable. It needs v180:
  up to v179, the radio's Bluetooth queue lost the end of every screen.

Tested on the PC: `compilar.bat` (all tests passed), the bands in a copy with forced values, the speed in the corner in
a copy with forced text and the remote's reconnection on the simulated radio (the drop at the three speeds and the
change from 115200 to 57600 and from 57600 to 460800; before the fix, the drops at 115200 and 57600 never came back).
The crash when choosing Bluetooth was reproduced and fixed in a small program; writing over Bluetooth with the radio,
the band for a published new Tempra Link, the speed band and the remote's reconnection with the radio, not yet. The
screen over the PC's Bluetooth worked on the radio with v180.

## v178 — Nov 27 — SYSTEM > CABLE SPEED, the cable speed, and V4.3T under test (not tested on the radio)

GitHub issues #1 and #3: radios that went from the stock firmware to V4.2T worked, but neither Tempra Link nor CHIRP
talked over the cable, and no byte came back at any of the three speeds; the same cable worked at 57600 with the stock
CPS and at 115200 when flashing. The only thing only V4.2T's cable had was the UART at 460800 (v160). A hypothesis,
not proven on their radios.

- **The SYSTEM > CABLE SPEED item:** 57600, 115200 and 460800. The default is 57600, the stock speed, and with it boot is
  the same as stock. Picking another one saves and restarts the radio; picking the same one does not restart. The switch
  happens once after boot, through the same sequence the stock firmware uses on entering UPDATE mode
  ([section 45](reverse-engineering.md#45-the-cable-speed-system--cable-speed-v178-v43t)).
- **V4.3T:** v178 already carries its name, so it can become the stable one without rebuilding if it passes the owner's
  tests. `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `8ef7991299c49c44b46da7d194dce5ec3cd3cb910542f3203e99ccb880fcce85`.
- **Tempra Link and the phone app:** `FAIXA` goes up to V4.3T, and the remote's screen drawing (`tempralink/tela`) was
  rebuilt with the new item.
- **CHIRP driver:** `FIRMWARES` goes up to V4.3T, and the module stays `bj8300_v4.2TEMPRA.py` until the release. It
  already tried the three speeds.
- **The cable scripts** (`tools/cabo`) try the three speeds, starting at 57600.

Tested on the PC: the build ("tudo certo", the stacks the same as stock and the image the same size), the firmware
tests, the CHIRP driver's, the remote drawing's and Tempra Link's. On the radio, not yet: still to pick 115200 and 460800
and see Tempra Link talk at the chosen speed, and to check that UPDATE mode and the PWM backlight stay the same.

## V4.2T — Nov 20 — the AM, FM and SSB radio memories, the held arrow in the spectrum and the VFO label

v177 becomes **V4.2T**, at the owner's request, in place of V4.1T, which never went out: the release gets the AM, FM and
SSB radio memories (v173 to v176), the held arrow in the spectrum (v175) and the VFO label (v177). The firmware is v177
with the version name: `firmware/releases/BJ8300_BANK_v4.2T.anc`, sha256 `4489d0e85f7c49dbf463aefdd11897924856c552ca30cb6377d23c720e13f5c1`.

- **Tempra Link and the phone app:** `FAIXA` goes from V3.8T to V4.2T, and the remote control's screen drawing
  (`tempralink/tela`, from `tela_pc.py`) was rebuilt with the new screen: the radio menu folders and the `VFO` label.
  Both stay at version 1.0, which never went out.
- **CHIRP driver:** the module becomes `bj8300_v4.2TEMPRA.py` (model `BJ8300_v4.2TEMPRA`), with V4.1T's in
  `MODEL_COMPAT`, and `FIRMWARES` goes from V3.8T to V4.2T.
- **The documentation:** the README and the wiki move to V4.2T, and the radio features page gets the AM, FM and SSB
  radio: frequency mode and memory mode, switching with MENU held, the menu's two folders and SAVE, DELETE and NAME. In
  the flashing steps, the README and the wiki now say to wait for it to finish (about 3 minutes on average).
  Tempra Link's manual pictures, which show the firmware version, moved to V4.2T right after the release.

Tested on the PC: the build ("tudo certo", the stack the same as stock and the image the same size), the firmware tests,
the CHIRP driver's, the remote drawing's (100 screens equal to the preview, pixel by pixel) and Tempra Link's. Released
in the [V4.2T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v4.2T), with Tempra Link, the
CHIRP module, the flasher and the cable driver.

## v177 — Nov 20 — the VFO label on the radio screen

Testing v176, the owner found that the radio screen's `NO STATION NAME`, off the memories, looked like a station with no
name. Of two previews, they picked the `VFO` label in place of the memory number with `FREQUENCY MODE` beside it: the
same card as a memory's (`M003` and the name), like the VFO on the main screen ([section 44](reverse-engineering.md#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)). Screen B kept
its size.

- `BJ8300_BANK.anc` of v177 with the V4.1T name (outside `firmware/releases/`): sha256 `39e9ee97b7497e32665e023e04591563f580b1f9b45f20e461153e1346dc2ace`; with the V4.2T name,
  it is the release's, above.

Tested on the PC: the build ("tudo certo", the stack the same as stock and the image the same size), the firmware tests
and the remote drawing's (100 screens equal to the preview, pixel by pixel).

## v176 — Nov 20 — the radio menu in two folders and a DELETE that deletes (not tested on the radio)

Testing v175, the owner found the radio menu jumbled and saw DELETE clear only the name. Now
([section 44](reverse-engineering.md#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)):

- **Two folders**, as in the main menu: `RADIO FM` (or the current band) with the settings (MODE and, depending on the
  band, BAND, STEP, BW, LNA and BFO) and `CH MEMORY` with NAME, DELETE and SAVE. ▲▼ switch folders, OK enters and EXIT
  goes back.
- **DELETE deletes the memory.** Up to v175 it stayed in the list, unnamed and with frequency 0: the stock recount never
  clears a memory's bit.
- **NAME shows the name of the memory in use** right below it, without opening, like CH NAME.
- **Changing MODE with the menu open.** From the code, in v174 and v175 it took the menu to a table that no longer
  existed, and EXIT from the radio menu took the main menu exit path; the settings tables are back at the stock
  addresses, where the firmware looks for them.
- **Browsing the memories** already existed: on the radio screen, MENU held switches between the frequency and the
  memories, like VFO/MR on the main screen, and the arrows step through the saved ones (mapped, not tested).
- v176 `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `53b96fefd5136bf6945903dcf80fd1f239dccc3c4cbb53cfc9d36faf13d30614`

Tested on the PC: the build ("tudo certo", the stack equal to the stock one and the image of the same size), the
firmware tests (`teste_rx` now emulates the recount as it really is: without the fix, DELETE and the following SAVE
fail), the tables read back from the image and the entry disassembled. On the radio, not yet.

## v175 — Nov 20 — the held arrow in the spectrum (not tested on the radio)

Holding an arrow in the spectrum, the radio beeped several times a second and the threshold line stayed put: it only
moved with short presses. On the UV-17L it moves. Now the held arrow counts as the arrow pressed ten times a second,
from 1.5 s on: the line goes up or down 2 each time, without a beep, and, stopped on a signal, the down arrow carries
on with the sweep, like a press ([section 11](reverse-engineering.md#11-spectrum)). From the bottom to the top, about
5.5 s.

- The short press is as before, with the beep.
- To fit, four tables (the spectrum step ones and the RX GAIN one) moved within the image, with no change in use.
- v175 `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `126af61ad415c5d5c07f2132bac7d96a1a7ab1dab01b234ee96241e25f78a7a4`

Tested on the PC: the build ("tudo certo", the image of the same size) and the firmware tests, and the generated code
checked against the stock arrow cases. On the radio, not yet.

## v173 and v174 — Nov 20 — the AM, FM and SSB radio memories like the channels (not tested on the radio)

The radio menu was confusing: the memory item (`FMMEMCH`, `AMMEMCH`, `SSBMEMCH`) stored, but did not delete or name
(only from the computer), and the names were the stock ones. Now it has the **NAME**, **DELETE** and **SAVE** of CH
MEMORY, right after MODE, with the same screens and keys, so nobody has to learn anything new
([section 44](reverse-engineering.md#44-the-am-fm-and-ssb-radio-memories-like-the-channels-v173-and-v174)).

- **The lists:** NAME and DELETE show only the band's stored memories (`01 - NEWS`, or the frequency when it has no
  name), and SAVE only the free numbers, with the memory in use in the middle. LSB, USB and CW use the SSB ones. With
  none, `NO SAVED MEMORIES`; with all 15 used, `MEMORY FULL`.
- **SAVE** stores the current frequency (in SSB, the width and the BFO too) and opens the name editor, with `FM 02`,
  `AM 03` or `SSB 01` in the title. EXIT in the editor goes back to the list without storing; with no name, the memory
  stays unnamed.
- **DELETE** asks, and OK deletes the frequency and the name and moves to the nearest one, to delete several.
- **NAME** opens the editor with the memory's name; only spaces deletes the name.
- **Short names:** MODE, BAND, STEP, BW, LNA and BFO instead of Modulation, Work Band, Frequency Step and Bandwidth.
- **Where it lives:** the memory and the name in the same places the CHIRP driver and Tempra Link write them, which do
  not change. To change a name, the names sector goes through `0xDB000`, which was free.
- **The space (v173):** the five stock routines that draw the radio were replaced whole by the screen-B ones, and their
  bodies (1366 B) became code space; v174 used almost all of it.
- v174 `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `2b62f73135ede07b307a0265781b306fe8a99d92ecf42ed92fb55ba89e19d4fc`

Tested on the PC: the build ("tudo certo", the stack equal to the stock one and the image of the same size), the
firmware tests and the three lists in the three bands, with the chip and the stock routines emulated (`teste_rx.py`,
section 13). On the radio, not yet.

## Tempra Link — Nov 20 — writing whole sectors and the AM/FM/SSB radio page

- **Writing spoiled channels (Tempra Link 1.0, not released yet).** The radio only erases a 4 KB sector of the chip
  when the block written over the cable starts it (`0x01E43A68`); the other blocks it writes on top, and flash, without
  erasing, only clears bits. Tempra Link wrote only the 64 B blocks that changed: a channel at the start of a sector
  erased the others in the sector, and one in the middle came out mixed with the old one ("ABC" turning into "ABD"
  became "AB@"). Now a sector of the stock areas where something changed goes whole, from its start, as the CHIRP
  driver writes. The test simulator wrote like RAM and the test only looked at the changed channels; now it writes like
  the radio, and the test checks the whole radio, byte by byte, after writing. From the disassembly and the simulator;
  not on the radio yet.
- **The AM/FM/SSB radio page** (on Windows and on the phone): the 15 memories of each mode, with the frequency, the name
  and, in SSB, the bandwidth and the BFO, like the channels (only the saved ones, Show empty ones, an empty one is
  created by its frequency, Delete). The cable brings the radio block from RAM at `0xB000`, `0xB040` and `0xB080`
  (153 B; `0xB080` only has 25 and is the one that makes the radio save the block, so it goes last), and the names
  come from the `0xC000` sector. Deleting does what the CHIRP driver does: frequency 0 (in SSB, the 5 B) and the name
  in `FF`. The tests check reading and writing through the driver.

## V4.1T — Nov 20 — V4.0T with the spectrum line fixed (never released: became V4.2T)

v172 becomes **V4.1T**, at the owner's request, in place of V4.0T, which never went out: between preparing it and the
release, a user found the spectrum line bug, and the fix (v172, below) goes into the release. The firmware is v172 with
the version name: `firmware/releases/BJ8300_BANK_v4.1T.anc`, sha256 `d3d6eb3c77df8df2f892779f2a7897cb133562303b46e99944c92a66649d8084`.

- **Tempra Link and the phone app:** `FAIXA` goes from V3.8T to V4.1T. Both stay at version 1.0, which never went out.
- **CHIRP driver:** the module becomes `bj8300_v4.1TEMPRA.py` (model `BJ8300_v4.1TEMPRA`), with V4.0T's in
  `MODEL_COMPAT`, and `FIRMWARES` goes from V3.8T to V4.1T.
- **The documentation:** the README, the wiki, Tempra Link's manual and its pictures move to V4.1T.

Tested on the PC: the build ("tudo certo", the stack the same as stock and the image the same size), the firmware
tests, the CHIRP driver's and Tempra Link's. On the radio, not yet.

## v172 — Nov 20 — the spectrum line always goes up and comes back to the default on entry (not tested on the radio)

A user lowered the spectrum threshold line all the way down and it never came back up, not even after turning the
radio off. With the line at the bottom, the sweep stops at every point, and from v19 to v171 the arrows, with the sweep
stopped, only carried it on: it moved one point, stopped again, and the line never changed. And the spectrum settings
live in the data chip, which flashing firmware does not touch: the line always came back at the bottom
([section 11](reverse-engineering.md#11-spectrum)).

- **The up arrow** raises the line in any state, like the stock one; with the sweep stopped, it resumes by itself once
  the signal is below the line. **The down arrow**, with the sweep stopped, carries on with the sweep, as since v19.
- **Entering the spectrum** puts the line at the stock default (−60, in the meter's unit, between −130 and −20).

In the stock firmware, going by the code, the up arrow raises the line 2 per press (35 presses from the bottom to the
default); the report that it stayed stuck there too, and only came back after flashing V3.2T and V3.7T, is not
explained by the code and was not reproduced.

- `BJ8300_BANK.anc` of v172 (outside `firmware/releases/`): sha256 `e49b8a54ffd4bcb5f697f83424f9e5d79c0d37757007ddaad4f683bec16dfdd8`

Tested on the PC: the build ("tudo certo", the image the same size, the dead SCRAMBLE code with 20 of 20 bytes) and
the firmware tests. On the radio, not yet.

## V4.0T — Nov 20 — Tempra Link, the remote control, ROGER CUSTOM and a faster scan (never released: became V4.1T)

v171 becomes **V4.0T**, at the owner's request, with the first release of the Windows **Tempra Link**. The firmware is
v171 with the version name in `firmware/src/versao.h` (the VERSION item shows it and the cable answers it):
`firmware/releases/BJ8300_BANK_v4.0T.anc`, sha256 `caa0e07ccbe571d5b6cbfbb44654d93fec18959d435aa7930a8efb6aa301ef5e`. What V3.7T did not have is in the
entries below, from v155 to v171. V3.8T, the name v170 and v171 showed, does not go out as a release; Tempra Link and the
CHIRP driver still work with it.

- **Tempra Link 1.0** (`TempraLink-BJ8300_v1.0.exe` in the release): `FAIXA` goes from V3.8T to V4.0T. The English title
  of the ROGER CUSTOM editor got shorter: its end was cut off. The test that checks `FAIXA.Maxima` against `versao.h` read
  a local variable named `Faixa`, which in Delphi hides the `FAIXA` constant (case does not count), and passed by
  coincidence; the variable was renamed, and the test now checks the constant.
- **Phone app 1.0** (versionCode 2): the version in the project and on the About screen. The APK is not in the release
  yet.
- **CHIRP driver:** the module becomes `bj8300_v4.0TEMPRA.py` (model `BJ8300_v4.0TEMPRA`), with `BJ8300_v3.7TEMPRA` in
  `MODEL_COMPAT`, and `FIRMWARES` goes from V3.8T to V4.0T.
- **The documentation:** the README became short and to the point, at the owner's request: the donation at the top,
  the radio's and Tempra Link's screens, both ways to leave the stock firmware (Tempra Link, automatic, and BinTalk) and
  a block leading to the full documentation, which moved to the **wiki** in [docs/wiki](wiki/README.en.md): the radio's
  features, flashing, CHIRP, the releases, development and Tempra Link's manual, with the screens, in Portuguese and
  English. Two new preview screens, ROGER CUSTOM and THRESHOLD. The manual's pictures came from a copy of the program connected to the tests'
  simulated radio, on a fake COM3 port, and to a local GitHub with the release as it will go out: they are the program's
  own screens, with no real radio.

Tested on the PC: the build ("tudo certo", the stack the same as stock and the image the same size), the firmware tests,
the CHIRP driver's, Tempra Link's (the V4.0T `.anc` passes the flasher's check, with the version) and the phone app
built for the PC. On the radio, flashing with Tempra Link has been done (v169, in the owner's log of Nov 19), and the
owner runs v170; v171 and V4.0T have not been flashed yet.

## Tempra Link — Nov 19 — flashing stands out and does not wait for nothing, and GitHub without the firmware yet

- **Flashing stands out:** while the firmware flashes, the bottom bar turns red, with light text and a wheel that spins
  the whole time, because the progress bar can stop for a few seconds (sending the flashing program to the radio, at
  10000 baud, took 29 s when flashing V3.7T). The log lines say what is happening in plain words ("Sending the radio the
  program that flashes the firmware...") and remind not to turn the radio off or pull the cable.
- **No waiting for nothing:** the flasher only reads the serial port when a byte of the radio's request is missing.
  Before, with the request already whole in memory, each processing step waited the 20 ms of the read, about three
  times per request, with the radio stopped waiting for the answer
  ([section 42](reverse-engineering.md#42-flashing-the-firmware-over-the-cable-the-bintalk-protocol)). On the tests'
  simulated radio, the empty reads of one flash went from 26 to 0; how much the real flash shortens (2 min 08 s after
  the loader, with V3.7T) has not been measured yet.
- **GitHub without the firmware in range:** the Firmware page and the log say why ("GitHub does not have the firmware
  this Tempra Link works with yet (V3.8T): the newest there is V3.7T."), instead of "no firmware".
- **The refusal warnings in a box:** the ones that ask nothing (the GitHub error, the newer Tempra Link, Check) only went
  to the bottom bar, which shows one line, and their second part did not show.

Tested on the PC: the program's tests, with the new proof that the flasher does not wait for nothing, and, in a copy of
the program that turns the highlight on by itself, the red bar and the spinning wheel on screen (in 20 of 20 screen
copies; without drawing off screen, the wheel flickered and showed in 14). Nothing on the radio yet.

## v171 — Nov 19 — VERSION opens with the firmware and the hardware (not tested on the radio)

SYSTEM > VERSION opened empty since v55, and the firmware and hardware only showed after an arrow. With the item open,
the menu engine draws the lines from the item's value, and the hook that opens VERSION did not set it: the engine
started from the item's number in the folder (4, the 5th in SYSTEM), past its two lines. Now the hook zeroes the value
before drawing, as the arrow did ([section 21](reverse-engineering.md#21-the-menu-in-folders-v53-to-v57)). The item
still shows V3.8T: nothing changes in what the firmware stores or answers, and Tempra Link and the CHIRP driver stay as
they are.

- v171 `BJ8300_BANK.anc` (outside `firmware/releases/`): sha256 `953d1bf51d72a258e23bee7c54d4003996a2e4c30a364ab1cbbd001b0395a644`

Tested on the PC: the build ("tudo certo", 4 more bytes in the OK hook) and the firmware tests. Not on the radio yet.

## Tempra Link — Nov 19 — the messages for when GitHub does not answer and when the radio does not answer

- With a firmware outside the range and the GitHub search failing (no internet, or GitHub refusing), the refusal box
  shows the error and suggests Check or the file on the Firmware page, instead of saying GitHub has no firmware it
  works with.
- A radio that did not answer Check shows on the Firmware page as "did not answer (...)", without the ", which this
  Tempra Link does not work with" that used to be tacked on.

Tested on the PC: the program's tests. Both messages only show while talking to a radio over the cable, and were not
seen on screen.

## Tempra Link — Nov 19 — the radio's version, updating itself and the remembered radios (not tested on the radio)

- **The radio's version:** every session, over the cable or Bluetooth, reads the firmware version and checks it
  against the program's range (`Compatibilidade.pas` and the `FAIXA` in `CaboBJ.pas`, today only V3.8T). With the stock
  firmware, a TEMPRA from before v170 or a version outside the range, it reads and writes nothing and offers the right
  one: downloading from GitHub and flashing the newest firmware in the range or, when the radio is newer than the
  program, the new Tempra Link. The remote control checks before the first frame, and the "V3.7T or newer" texts are
  gone.
- **Updating the program:** when it opens, it reads the GitHub release list (the firmware and the program, with the
  version in the file name: `TempraLink-BJ8300_v1.1.exe`) and, with a newer Tempra Link, asks whether to update: it
  downloads it, checks the SHA-256, puts the new one in place of the open one and opens it. Also from the button on the
  Firmware page.
- **The phone app:** with a firmware it does not work with, it only warns and opens the releases page (the phone does
  not flash firmware). The first screen remembers the radios used before, with a nickname for each and a Forget, and a
  tap on one connects through a search that stops as soon as it shows up.

Tested on the PC: the program's tests (the simulated radio with and without the version, the stock one, the old one
and the newer one, the release list, replacing the program in a test folder and Windows renaming the open program),
and the APK built and installed on the phone. Nothing on the radio yet.

## CHIRP driver — Nov 19 — only the versions it knows

The driver reads the radio's version (from v170 on the radio answers it) and only works with the ones in its range,
`FIRMWARES`, today only V3.8T: with a TEMPRA that does not report its version, an older one or a newer one, it refuses
before writing, saying why. The stock firmware is still refused. `tests/teste_clonagem.py` checks the refusal on
download and upload, and that nothing was written. The module keeps the name `bj8300_v3.7TEMPRA.py` until the V3.8T
release.

## v170 — Nov 19 — the firmware tells its version (not tested on the radio)

The extended read of `0x3F0000` answers `TEMPRA V3.8T`, so Tempra Link and the CHIRP driver know which firmware they
are talking to ([section 43](reverse-engineering.md#43-the-version-over-the-cable-and-compatibility-v170)). The version now lives in `firmware/src/versao.h`, and the VERSION item shows
V3.8T, the next release. The rest is v169.

- v170 `BJ8300_BANK.anc` (not in `firmware/releases/`): sha256 `4e6a9a9568fb5e05d023deb67ad3a9698c8b79e958ae25c112b0ed99b0053ce3`

## Tempra Link — Nov 19 — flashing the firmware, the newest release and going back to factory (not tested on the radio)

The protocol is in [section 42](reverse-engineering.md#42-flashing-the-firmware-over-the-cable-the-bintalk-protocol)
of the reverse engineering.

- **The Firmware page flashes the `.anc`** over the cable, with the radio in UPDATE mode (PTT2 + shortcut), through
  the same protocol as BinTe ANC Bootloader (BinTalk V1.1), read from its CIL: the same speeds, the same packets, the 5
  retries of 2 s. The window does not close while flashing, and Cancel only works before the radio answers.
- **The whole file is checked before flashing:** the size, the KDH layer, the CRCs of the header, the table and every
  entry (the SFC ones decrypted with the chip key), the BJ-8300 hardware tag and the version. What fails does not go to
  the radio; the factory one (V0.12) passes the same way.
- **The newest release on GitHub,** looked up by itself when the program opens, and the **Download and flash** button:
  the download is checked by its size and GitHub's SHA-256, and then by the `.anc` check. **Back to factory** uses
  `firmware/original/BJ8300_V0.12.anc` next to the program or downloads it from the repository, checked by the fixed
  SHA-256.
- **The radio's firmware:** on any conversation over the cable (and on the Check button), the program says whether the
  radio has the factory firmware or TEMPRA, and the version range from the cable's speed.

Tested on the PC: the packets against BinTalk's own, the whole flash against a radio simulated in UPDATE mode (with the
failures), checking both `.anc` files, and the release and the downloads against the real GitHub. Flashing a radio has
not been tested yet.

## Tempra Link — Nov 19 — the remote's screen with v168's portrait

- The remote control's screen follows v168's portrait (the channel number while scanning; version 141), on Windows and
  on the phone. With a firmware from another round, the program says it does not know its screen.

## v168 and v169 — Nov 19 — a scan that stops on the signal, the channel number while scanning and the short asterisk (no release)

What the firmware showed is in [section 41](reverse-engineering.md#41-the-wait-per-channel-the-channel-number-while-scanning-and-the-short-asterisk-v168-and-v169)
of the reverse engineering.

- **v168:** v167 took away the wait on each channel, and the scan left the channel on the first measurement, before
  the squelch opened: on the radio, it did not stop even on an S9+60 signal next to it, and moved about two channels
  for each one of the UV-17L's. Now each channel stays at least 100 ms, measured on the radio's millisecond clock, with
  the stock measurements and four confirmations in between. While scanning channels, the number follows the visited
  channel (it stayed at the starting one, since the new screen). And short `*` stops the scan, like short `#` (which
  already did) and long `*`. On the radio: it stopped on the signal, the number moves, and from channel 003 the BJ went
  to 022 in the time the UV-17L went to 033.
- **v169:** the wait goes to 60 ms, the UV-17L's. Only built and tested on the PC.

Build of this commit (v169): sha256 `886568ad…`, no release; v168 gave `ac11afa2…`. `build.sh` says "tudo certo",
with the stack equal to stock and the image the same size. Tests: the new `tests/teste_busca.py` and the usual ones.

## Tempra Link — Nov 18 — the phone app, THRESHOLD and a PTT that does not drop the remote

- **The phone app** (Android, `tempralink/celular`): the first screen searches for the radio over Bluetooth (or opens
  the demo, with a simulated BJ-8300), and then come four tabs: **Radio** (the remote control, with the radio's screen
  and the Radio screen switch), **Channels** (the channels and the banks), **Settings** (the menu folders, the texts,
  the VFOs, the DTMF codes and ROGER CUSTOM) and **More** (read, write, undo, backups, the receive alert, switching
  radios and the log). The memory, menu, remote, Bluetooth and ROGER units are the Windows program's, and the radio's
  screen is `libtelabj.so`, now aligned to 16 KB (Android 15 onwards warned that the app was not compatible).
  `compilar.ps1` builds without the IDE and installs through adb; with `-Windows`, it builds for the PC, to test the
  screens with the simulated radio.
- **THRESHOLD** in the settings' SCAN folder, S1 to S9, on Windows and on the phone (the menu comes from the CHIRP
  driver).
- **PTT on the remote control:** with PTT held, a silent radio no longer drops the remote (the count restarts when it
  is released), and the phone does not ask for the screen during TX. What dropped the link was the firmware (v166).
- **The remote's screen** follows v167's portrait; with a firmware from another round, the program says it does not
  know its screen.

On the radio: the remote control over the phone's Bluetooth worked, and PTT dropped the link (up to v165). Reading,
writing and the alert over Bluetooth, and the remote with v166 and v167, were not tested yet.

## CHIRP driver — Nov 18 — THRESHOLD

- **Scan threshold** (S1 to S9) right after Scan Resume Method, in byte `0x9022` (`0xD0` + the option; firmware v167 or
  newer). Without the mark, S1, as on the radio. `tests/teste_chirp_real.py` checks the reading, the writing and the
  place on the page.

## v166 and v167 — Nov 18 — Bluetooth that stays on during TX, the scan at the UV-17L's pace and THRESHOLD (no release; not tested on the radio)

What the firmware showed is in [section 40](reverse-engineering.md#40-bluetooth-during-tx-the-scan-at-the-uv-17ls-pace-and-threshold-v166-and-v167)
of the reverse engineering.

- **v166:** the start of TX turned the radio's Bluetooth off (with BLUETOOTH ON), and the end turned it back on: the
  phone lost the remote control on every PTT, from the radio or from the app, and the app's PTT lasted 1 s. Now, with
  a link open, Bluetooth stays on; with no link, as stock. The code does not say why the factory turns it off: it is
  still to be heard, on a second radio, whether TX with it on carries noise.
- **v167 (includes v166):** the scan (SCAN, on channels and on the VFO) goes from 3 to 5 channels a second to one
  every 50 ms, like the UV-17L's (60 ms): the scan task runs twice every 100 ms, and each new channel no longer waits
  two 100 ms ticks. And **THRESHOLD** in the SCAN folder, right after SCAN RESUME, S1 to S9: while scanning, a channel
  that opens the squelch below the chosen S is skipped; S1 is as before. Once stopped on a signal, the resume goes on
  with the squelch. The screen portrait changes version (the menu changed): the remote control needs this round's
  Tempra Link.

Build of this commit (v167): sha256 `913e0ed3…`, no release; v166 alone gave `3826916f…`. `build.sh` says "tudo certo",
with the stack equal to stock and the image the same size. Tests: `tests/teste_remoto.py` (58 checks, with the two for
`ble_tx`) and the usual ones. Neither was flashed to the radio yet.

## Tempra Link — Nov 18 — the remote's screen drawn on the PC, ROGER CUSTOM, the screen switch and a remote that reconnects

- **The remote control's screen** comes from the portrait (the firmware of the same round) and is drawn with the
  firmware's screen code, built into the program (`tempralink/tela`, compiled by `firmware/previa/tela_pc.py` with
  zig). The display only repaints when the screen changes, and without clearing first (it flickered on every portrait).
- **ROGER CUSTOM** in the settings' TX folder, with the UV-17L Tempra Link's editor: the piano, the timeline, the
  presets and MIDI and sound import. The notes go to sector `0xDA000` (v164 or newer); with an older firmware, the
  program warns that the radio did not keep them. Older backups open with no notes.
- **The "Radio screen" switch** (On/Off) on the remote control, replacing v164's checkbox: it turns the radio's screen
  off, to save battery, and goes back to On by itself when a key on the radio lights it (v165).
- **The remote reconnects by itself:** after talking to the radio, a dropped link (the PTT's RF can knock down the
  cable's USB, which comes back as another device) is redone every second, on the same port or on whatever CH340
  cable shows up, until Disconnect. Before, only closing the program helped.
- **The start of the phone app** (`tempralink/celular`, no project yet): the remote's screen in FMX; `Idioma`, `Logo`
  (with `LogoFormato`) and `Bluetooth` now serve both.

On the radio: the remote's screen up to v163 (approved) and v164's dark screen; the switch, the reconnection (v165) and
ROGER CUSTOM only on the simulator and the PC.

## CHIRP driver — Nov 18 — ROGER CUSTOM

- ROGER gets CUSTOM (value 5, in the roger's same 3 bits). CHIRP does not edit the notes: the Tempra Link writes them.
  `tests/teste_chirp_real.py` checks that 5 opens as CUSTOM and that each option writes the radio's value.

## v162 to v165 — Nov 18 — the radio's screen drawn on the PC, the dark screen from the remote and ROGER CUSTOM (no release; v165 not tested on the radio)

Section 38's remote swaps the mirror for the screen portrait, and the round brings the UV-17L's ROGER CUSTOM. What the
firmware showed is in [section 39](reverse-engineering.md#39-the-screen-portrait-the-dark-screen-roger-custom-and-the-menus-dead-routines-v162-to-v165)
of the reverse engineering.

- **v162:** the mirror goes; with the screen requested, the radio sends its portrait (about 500 B: what the screen
  reads from RAM and flash), and the PC draws it with the same screen code (`tela.c` and `telas.c`, compiled for the
  PC). The portrait goes out from the signal loop, not from the key read, which also runs deep inside Morse with no
  stack for it. On the radio, the display flickered and the menu came out without the folders.
- **v163:** the portrait carries the menu table's address, which changes with every build (the PC compared it with
  the preview's and drew the stock menu). On the radio, approved ("very fast and responsive").
- **v164:** the dark screen from the remote (the LED at 0% through the PWM, with the backlight on for the firmware:
  the PC's keys work at once, and a key on the radio lights it for the ABR time) and ROGER CUSTOM, like the UV-17L's
  (up to 32 notes and 3 s, in a data chip sector the Tempra Link writes). To fit, the stock routines of the items that
  left the menu (782 B, with no caller since v43) now take code. On the radio, the screen went dark, but after a key
  on the radio a new request no longer darkened it.
- **v165:** a new request darkens at once, and the reply tells the PC a key on the radio lit the screen. Only built
  and tested on the PC.

Build of this commit (v165): sha256 `250bc3dc…`, no release. `build.sh` gives "tudo certo", with the stack equal to stock
and the image the same size. Tests: `tests/teste_remoto.py` (56 checks), the new `tests/teste_tela_pc.py` (the PC's
drawing against the preview) and `tests/teste_roger.py` (`bancos.c`'s own `roger_custom` on an emulated chip) and the
usual ones.

## Tempra Link and CHIRP driver — Nov 18 — remote control, the cable at 460800 and YES/NO lists

The BJ's Tempra Link follows the v156 to v161 round, in one commit with the CHIRP driver, because the program's tests
check its cable speeds against the driver's.

- **Remote control** (new page; `Remoto.pas`, with no window code, also serves the Android app): the radio's keypad,
  long press by holding, and the PTT; over the cable, the radio's screen live; over Bluetooth, the status. The whole
  screen comes in slices, as large as the image already at hand says will fit, starting at the line after the last one
  that arrived before the loss; a slice with no line at all (TX, digit entry) is asked again without splitting. A click
  stays on the radio at least 150 ms, and with a key or the PTT pressed, and 200 ms after, no slice goes (the redraw
  left the radio without reading the keypad, and clicks were lost). Needs v159 or newer.
- **The cable at 460800**, falling back to 115200 (v157 to v159) and 57600 (stock and TEMPRA up to v156), when reading,
  in the remote and in the CHIRP driver. The first Tempra Link opened at 115200, copied from the UV, and never talked to
  the radio.
- **Lists.** The choice box is as wide as the column (it opened at 120 pixels at least), and only the dropdown grows to
  the longest option; BCL, scan and bank on become a YES/NO list, like the other fields (before, "Sim" or empty,
  toggled by the space bar). The same in the Baofeng UV-17L's Tempra Link.

On the radio: reading and the remote up to v160, with a slow screen and lost clicks, which this round fixes; this
round's fixes (and the lists) only on the simulator and the PC.

## v156 to v161 — Nov 18 — remote control over the cable (no release; v161 not tested on the radio)

The remote control that section 37 studied: the keys, the PTT, a 9-byte status (what the meter measures, the S-meter,
the voltage) and the screen mirror, over the cable and over Bluetooth (the latter without the mirror). What the
firmware showed is in [section 38](reverse-engineering.md#38-remote-control-v156-to-v161) of the reverse engineering.

- **v156:** `remoto.c` entirely in the free range, with ten `mensagem.c` routines moved unchanged into dead stock code
  (`mortos11` to `mortos20`); `pilha.py` now counts `{rets, r5, r4}`, which counted as 0 (v155 was already 32 B over
  the stock stack, and screen B was trimmed down to 740/620/696). On the radio, Tempra Link (at 115200, copied from
  the UV) did not talk to the radio at 57600, and the PC frames pressed PTT: PA12 is the serial port's RX wire.
- **v157:** the cable's serial port at 115200 from boot; with the remote on over the cable, the PTT is the frame's
  only. On the radio, it read and the keys arrived; the mirror stalled, and only the top of the screen arrived.
- **v158:** the mirror no longer waits (the UART output does not move while the screen draws), and the whole screen
  comes in slices of a tree of the lines. On the radio, keys became fast and the screen slow; the measurements are in
  section 38.
- **v159:** the flag for losses outside the slices, which only the reply clears (the next slice used to clear it), the
  watchdog timestamp in 5 bits and the side as raw bits, with the letter worked out on the PC.
- **v160:** the cable's serial port at 460800. On the radio, it worked.
- **v161:** the backlight does not go off with the remote on (when off, the first key only turned it on) and the slice
  is not redrawn in the middle of digit entry (the entry vanished from the display). Only built and tested on the PC.

Build of this commit (v161): sha256 `be68d671…`, no release. `build.sh` says "tudo certo", with the stack equal to
stock and the image the same size. Tests: the new `tests/teste_remoto.py` (44 checks, with the mirror decoded by a
separately written reader) and the usual ones.

## BJ-8300 Tempra Link — Nov 17 — the radio from the PC (not tested on the radio)

The Baofeng UV-17L's Tempra Link got its sibling here, at the owner's request: a separate program, in this
repository, so nobody uses one radio's program on the other (`tempralink/`, and `TempraLink-BJ8300.exe` at the root).

- **The protocol** (`CaboBJ.pas`) is the stock one CHIRP uses, with TEMPRA's extended command. The session checks the
  identification and the TEMPRA firmware first, and closes with `E` even when the radio runs the stock firmware.
- **The memory** (`BJ8300.pas`) follows the CHIRP driver's areas: channels, VFOs, settings, DTMF, FM, mode, the
  calibration (backup only) and the TEMPRA sectors (banks, WATCH, VFO C, Morse and APRS). A record that does not check
  out reads the way the radio reads it (zeroed with the magic, and VFO C as a copy of B). Before writing, the driver's
  `sync_out` rules: no zones, no TRIPLE WATCH in SINGLE and no empty bank turned on.
- **The settings** come from `tempralink/menu-bj8300.txt`, which `tempralink/gera_menu.py` takes from the CHIRP driver:
  it applies each option and records the bits that change, with the mark of the audio bytes (EXPANDER, EQ, NOISE GATE,
  MODEM GAIN), the whole byte where the driver writes the whole byte, and the value the radio shows when the byte
  matches none. MIC GAIN follows each radio's calibration order (`0xF210`), as in the menu.
- **The tests** (`tempralink/testes/`) build a BJ through the CHIRP driver (`fixtures.py`), read it through the
  simulated radio and check 137 lines against what the driver reads; then they write changes, and the driver checks the
  result. Also: the stock firmware, a silent radio, a radio that changed since it was read, a firmware that
  acknowledges and does not keep, VFO C with C on side B, erased records, the backup, the CSV and the logo.
- **The logo** can be read; V3.7T does not write it (the extended command only accepts `0xC1000..0xD5FFF`), and the
  program says so.
- **Bluetooth** is experimental: from reading the firmware (section 37 of the reverse engineering notes), BLE hands
  the bytes to the same buffer as the cable, through the FFE1 characteristic.

None of this was tested on the radio yet.

## v155 — Nov 8 — SCR on every scramble frequency (committed before testing)

The UV-17L got the scramble SCR label, and the comparison showed a defect here. The stock routine `0x01E39184` copies the side's
scramble (`b[0x15E2C]`, the whole nibble) into `+14` of the screen record, and the stock drawing tests `& 3` (`0x01E3B52A`), which was
enough for OFF/ON. Screen B inherited the `& 3`, and since v25, with the eight frequencies, SCR vanished at values 4 (2800 Hz) and 8
(3300 Hz). Now it tests the whole byte. `+14` already comes zeroed in the air band, so SCR stays off there. The
[screen map](screen-map.md) no longer lists SCR as "meaning unproven".

Built and checked by `build.sh` ("tudo certo"), but not yet flashed to the radio. Build of this commit: sha256 `d841ac41…`, no release.

## V3.7T — Nov 7 — the Morse MESSAGES screen, SENDING, PF3 LONG and the flashlight screen

v154 became **V3.7T**, at the owner's request, with no other build: `firmware/releases/BJ8300_BANK_v3.7T.anc` (sha256 `fc0890e4…`), flashed
and approved on the radio. The CHIRP module became `bj8300_v3.7TEMPRA.py` (model `BJ8300_v3.7TEMPRA`), and images saved with
`BJ8300_v3.6TEMPRA` open in it (`MODEL_COMPAT`). In the README, V3.7T at the top, a section on the Morse MESSAGES screen, rows for PF3 LONG,
the flashlight and SENDING, the space budget with the seven places, 2 screens redone and 4 new ones. The releases folder swaps V3.6T for
V3.7T; V3.6T stays in its own GitHub release. Published in the [V3.7T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.7T), with the CHIRP module, the flasher
and the cable driver.

## CHIRP driver — Nov 7 — PF3 LONG and the APRS message

The driver follows the V3.7T round. The **Specific** page gains **PF3 Key (Long Press)**, right after PF3: MONITOR or FLASHLIGHT, at
`0x902E` (the base class's `topkey_sp`, which stores 0 or 8, not the list position). **Message** returns to the APRS (SMS) page, with up to
37 characters, without `{`, `|` and `~`, because the `#` box now opens with it. On the Morse page, the help now talks about the MESSAGES
box. The module name only changes in the release commit.

## v150 to v154 — Nov 7 — the LED, `#`, MO, MESSAGES in one click, PF3 LONG and the flashlight screen (flashed and approved)

On v149 the incoming text, the `?MESSAGE+`, the sound and the SENDING screen passed on the radio. The owner found four more things, and
this round also brings what was asked for during the test. **v150** never shipped: it went into v151.

- **The v149 mistake.** `0x01E40CD2`, which it called to light the LED, selects the RF path (1 RX, 2 TX, 0 off), and could leave the radio
  deaf to weak signals with SQUELCH on. v151 removed the call, and the v149 line below stays as a record.
- **The green LED.** In the factory sequence on squelch open, besides the audio only the two amplifier pins change, and the LED should
  come from them. The screens now follow them, with the chip's audio closed, and the speaker stays silent. The owner did not bring the
  defect up again, but did not confirm the LED either, so it stands as unproven.
- **`#` after a long time** on the screen went back to the main screen, with a black screen with a line across it in between. MENU EXIT TIME kept
  running with the screen open, and is now renewed on leaving it.
- **MESSAGES in one click,** for APRS and Morse, like the UV: OK goes straight in, and the folder shows `OK TO LISTEN`.
- **MO** (PF3 held) always opens the side in focus; with a carrier on the other watch side, it opened that one. The bar starts empty,
  without the factory full bar, which flashed. **v153** made the meter read during MO, but the owner saw it still did not move, and
  **v154** also draws it in screen mode 5, which is the one MO uses.
- **v152** brought **PF3 LONG** in the KEYS folder (MONITOR, the default, or FLASHLIGHT) and the **flashlight screen**: PF3 held for 1 s on
  the main screen, all white at full brightness, with no timeout. Only PF3 and EXIT leave it, the brightness returns to what it was, other
  keys do nothing, and PTT transmits with it on. The VERSION item already shows **V3.7T**, at the owner's request, so no other build is needed.
- **Space:** 10 pieces of factory item names with no pointers became the `.mortos1` to `.mortos10` areas, 422 B. The Chinese text did
  not help: its pieces are 40 B at most.

Flashed on the radio and approved by the owner. Still out of `firmware/releases/`, because the `.anc` goes in the release commit. This
commit's build: sha256 `fc0890e4…`. [Section 36](reverse-engineering.md#36-the-morse-messages-screen-v144-to-v148).

## v149 — Nov 7 — the incoming text, the green LED, the SENDING screen and the APRS box (committed before testing)

The approved v148 showed the rest of the use. The owner also measured the limit on the air: the BJ reads up to 15 WPM, the UV up to 20,
and the best tone is 700 Hz.

- **The incoming text.** On the BJ the card went green and empty, and the text only appeared at the end. The real loop, run on the PC
  with the capture, asked to draw `ABC`. The suspect is `le_linha`, which took every address from `0xC0000` up as flash, and there is RAM
  data at `0x10F000`. Now only `0xD0000..0xDFFFF` goes to flash.
- **The green LED,** on both MESSAGES screens, through the same call the factory loop makes when the squelch opens (wrong: that call
  is something else, and v151 removed it).
- **APRS audio** follows the Morse rule: it is only heard with SQUELCH OFF.
- **The APRS box** opens with the last message, and the first key replaces it all, like the Morse one.
- **The `?MESSAGE+`** on the first send: 0.5 s of silent carrier, AR always closes the message and an unknown code at the start stays
  out. The rule that cut the stray last letter is gone.
- **The sending screen:** only the word SENDING, for Morse and APRS, at the owner's request.

Space: small routines moved to `.caminhos` and `.reserva`, and only a few bytes are left in each area. Committed at the owner's request
**before** the radio test: the incoming text, the LED and the `?` are not proven yet. This commit's build: sha256 `f4b8bac0…`, no release.
[Section 36](reverse-engineering.md#36-the-morse-messages-screen-v144-to-v148).

## v144 to v148 — Nov 6 and 7 — the Morse MESSAGES screen (flashed and approved)

The MORSE folder becomes **MESSAGES, SPEED and TONE**. MESSAGES opens the APRS screen, without CALLSIGN, TO, FILTER and P: it reads
incoming Morse, keeps the messages and, on `#`, opens the SEND box, with the message and sending, which used to be items. The UV-17L
has the same screen. [Section 36](reverse-engineering.md#36-the-morse-messages-screen-v144-to-v148).

- **v144:** the screen, the history at `0xD8000` and `0xD9000`, the new `.sons` area (472 B) and sending with 0.3 s of silent
  carrier, KA and AR. The owner found the box's OK rebooting the radio, a wrong WPM number and nothing read.
- **v145:** the reboot went away. With `MENU_TIPO` at 7 outside editing, the menu engine called a data table as a function.
- **v145d and v146d (diagnostic):** the `0x6F` reading on screen, then a 49 s capture, in two blocks from `0xDA000` to `0xDDFFF`,
  showed this radio does not behave like the UV: the tone is a cycle that passes 127 and wraps around.
- **v146:** this radio's rule, with both captures in the test. The UV already read the BJ, but the BJ still showed nothing.
- **v147d (diagnostic) and v147:** a capture of the real loop, with the speaker open and closed, read `KA ABC DEF AR` both times.
  The loss came after the reading: the `RAW1` captures from v92 still sat in the history sectors, and it refused to write. The Morse
  history now erases what is not its own. The APRS one still refuses.
- **v148:** the screen stays silent, with or without a signal, and is only heard with SQUELCH OFF, at the owner's request.

None of them goes into `firmware/releases/`: V3.6T remains the stable one. This commit's build is the one flashed and approved,
sha256 `d9ea35d3…`. The on-air proof is at 15 WPM and 700 Hz, and the 700 Hz capture is the only measurement: other SPEED and TONE
values may read worse.

## V3.6T — Nov 6 — CH MEMORY, the rebuilt BANKS, clear names and TRIPLE WATCH

v143 became **V3.6T**, at the owner's request: `firmware/releases/BJ8300_BANK_v3.6T.anc` (sha256 `4d696529…`), the v142
approved on the radio with two texts that were not flashed before the release, the version name in the VERSION item and the
APRS (SMS) folder. The CHIRP module became `bj8300_v3.6TEMPRA.py` (model `BJ8300_v3.6TEMPRA`), and images saved with
`BJ8300_v3.5TEMPRA` open in it (`MODEL_COMPAT`). In the README, V3.6T at the top, the new names in the tables and the steps, a
section on CH MEMORY and BANKS, using banks on the radio rewritten and one row per new feature, with 27 screens redone and 5
new ones. The space budget now counts the fifth area, the stock menu table. The releases folder swaps V3.5T for V3.6T; V3.5T
stays in its GitHub release. Published in the
[V3.6T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.6T), with the CHIRP module, the flasher and the cable driver.

## CHIRP driver — Nov 6 — APRS (SMS) and the menu's bank

The settings group follows the radio's folder: **APRS (SMS)**. **Bank edited by the radio menu** leaves the banks page, where
it no longer did anything: since v141 the radio's CHANNELS and NAME pick the bank in a list. The header byte stays as it is,
and the image and the upload do not change. The module stays `bj8300_v3.5TEMPRA.py` until the release. `teste_chirp_real.py`
checks the new name and that the setting is gone.

## v143 — Nov 6 — the APRS (SMS) folder

v142 with the APRS folder renamed **APRS (SMS)**, at the owner's request and the same as the UV-17L's. It is still folder
1, and its items do not change. The longer name took 8 more bytes in `menu_textos`, which grows to 536 B within the room
left in `.livre`. The preview shows the whole name in the list and with the folder open. It is a text change on top of the
approved v142, and was not flashed on its own.
[Section 35](reverse-engineering.md#35-the-menu-names-since-v141).

## CHIRP driver — Nov 6 — the radio's names

The module's labels and help texts follow the radio's menu: TRIPLE WATCH (TTR), TX SIDE (TX-A/B/C), SHOW A, B and C (MDF-A,
B and C) and DTMF GROUP (S-CODE). The image and the upload do not change, and the module stays `bj8300_v3.5TEMPRA.py` until
the release. `teste_chirp_real.py` checks the new labels.

## v142 — Nov 6 — TRIPLE WATCH, and DW and TW on the bar (flashed and approved)

`BJ8300_BANK_v142.anc` (sha256 `32fa87ad…`), left out of the commits like the other test versions: v141 with two names
corrected, at the owner's request and the same as the UV-17L's. The DUAL RX item, which is the watch over all sides, becomes
**TRIPLE WATCH**, on the quick menu too, and the top bar shows **DW** in DUAL and **TW** in TRIPLE instead of DR and TR. The
owner approved it on the radio, and with it the changes of v140 and v141, which were not flashed on their own.

## v141 — Nov 6 — BANKS shaped like CH MEMORY, the mode warnings and the clear names (approved in v142)

`BJ8300_BANK_v141.anc` (sha256 `8a78cc20…`), left out of the commits like the other test versions: v140 with the BANKS
folder rebuilt, the same as the UV-17L's, with what was missing for both radios to work alike. It reached the radio inside
v142.

- **ACTIVE** (was BANK). The list of the 16 banks, like `01 - REPEATERS`, with the enabled ones in amber. OK turns a bank on
  or off at once and the list stays, to change several. A bank with no channels does not turn on: `BANK EMPTY` shows, and the
  list returns to it. In the folder, under the item, `2 ON` or `ALL CHANNELS`.
- **CHANNELS** (was CHANNEL). First you pick the bank; then come only the saved channels, like `102 - PIGAO 3`, starting from
  the one in use, with the bank's channels in amber and the bank's name in the title. OK adds and removes at once. EXIT goes
  back to the banks, and again to the folder. With no saved channel, `NO SAVED CHANNELS`.
- **NAME.** The bank list opens the editor, empty if the bank has no name and with `BANK 01` in the title. OK saves; blank,
  or spaces only, returns the bank to its factory name; cancelling saves nothing.
- **An empty bank does not hide the channels.** With nothing in view, the radio shows them all, on both radios. Deleting the
  last channel in view redoes the filter.
- **The mode warnings, which only the UV had.** TX SHIFT and OFFSET on a channel open with `VFO ONLY`, and SCAN ADD on VFO
  with `SAVE CHANNEL FIRST`, where OK goes to SAVE. From the factory, one only gave the error beep and the other did nothing.
  In the folder, under them, `VFO` or `CHANNEL`.
- **Lists open with the cursor in the middle**, with the previous above and the next below: from the factory it opened on
  the last row, and only went to the middle on the first arrow.
- **Key 3 held with the memory full** opens on `MEMORY FULL`. The quick menu already ended in the factory OK; now it goes
  through its hook.
- **The clear names**, the same on both radios: SQUELCH (SQL), TAIL CUT (STE), BUSY LOCK (BCL), TX POWER (TXP), BANDWIDTH
  (W/N), BACKLIGHT TIME (ABR), SHOW A, B and C (MDF-A, B and C), DTMF SIDETONE (DTMFST), DTMF DELAY (PTT-LT), DTMF GROUP
  (S-CODE), KEY BEEP (BEEP PROMPT), PF2 LONG (PF2 LONG PRESS), RPT TAIL CUT (RP-STE), RPT TAIL DELAY (RPT-RL), TX SHIFT
  (SFT-D), TONE BURST (TONE), SCAN RESUME (SC-REV), ALARM MODE (AL-MOD), RX and TX CTCSS and DCS (R- and T-), TX TIMEOUT
  (TOT), DUAL RX (TTR) and TX SIDE (TX-A/B/C). Items stay in alphabetical order, so several change number in their folder.
  The quick menus show the same names.

Details in [section 34](reverse-engineering.md#34-banks-and-the-mode-warnings-v141).

## v140 — Nov 6 — the channel menu: CH MEMORY, with lists, confirmation and cancelling without saving (approved in v142)

`BJ8300_BANK_v140.anc` (sha256 `dc59c121…`), left out of the commits like the other test versions: V3.5T with the menu
for saving and naming channels redone at the owner's request, the same as the UV-17L's, to make it obvious. Not flashed
yet.

- **The names.** The MEMORY folder became **CH MEMORY**, and the items became **CH NAME**, **DELETE** and **SAVE**. The
  battery SAVE, in the SYSTEM folder, became **BATTERY SAVE**, so there are not two. The folder moves in the alphabetical
  order: it is number 5, and CHANNEL, DISPLAY, DTMF and KEYS move up one.
- **The lists.** DELETE and CH NAME only show saved channels, like `102 - PIGAO 3` (with no name, the frequency), and SAVE
  only free numbers. They all open on the channel of the side in evidence or the nearest in the list, a tie going up, and
  the arrows wrap around. A typed number goes to the nearest. Holding 3 opens the same SAVE.
- **The warnings.** In place of an empty list: `NO SAVED CHANNELS`, `MEMORY FULL` and, on CH NAME in VFO,
  `SAVE CHANNEL FIRST`, where OK goes to SAVE. In VFO CH NAME shows no channel: the highlighted one would not be the tuned
  one.
- **Cancelling does not save.** SAVE and CH NAME only write on the editor's OK. EXIT with the box empty, or held, goes back
  to the list without writing. OK with it blank writes `CH 101`.
- **DELETE asks.** `DELETE?` with the channel, OK deletes and the list carries on at the nearest, to delete several; EXIT
  gives up.
- **Space.** The reserve was opened, the factory menu table, dead since v43: 1,512 B, with the same proof as the voice
  paths. That leaves 940 B there, 298 B in the paths and 122 B in `.livre`.

[Section 32](reverse-engineering.md#32-the-channel-menu-ch-memory-v140). Of the operating modes (GMRS, Super and the
others), which the owner asked to check, none locks up the firmware:
[section 33](reverse-engineering.md#33-the-operating-modes).

## V3.5T — Nov 6 — SAVE with a name, the labels, MIC GAIN with DEFAULT and the APRS adjustments

v139 became **V3.5T**, a number the owner chose (there was no V3.3T or V3.4T):
`firmware/releases/BJ8300_BANK_v3.5T.anc` (sha256 `22ea6752…`), v139 as flashed and approved on the radio with the
version name in the VERSION item. The CHIRP module became `bj8300_v3.5TEMPRA.py` (model `BJ8300_v3.5TEMPRA`), and images
saved with `BJ8300_v3.2TEMPRA` open in it (`MODEL_COMPAT`). In the README, V3.5T at the top, one row per new feature in
the table of what changed since V0.12, with the new screens for the TX tone, AIR, MIC GAIN, CALLSIGN and SAVE (the
preview gained scenes 9c and 27b), and the two airband screens, which now show AIR. The releases folder swaps V3.2T for
V3.5T; V3.2T stays in its GitHub release. Published in the
[V3.5T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.5T), with the CHIRP module, the flasher and the cable driver.

## CHIRP driver — Nov 6 — Mic Gain with DEFAULT

Mic Gain gains v138's DEFAULT, the radio's own calibration, in the same order the radio shows: the list comes from the
calibration in the image (the byte at `0xF210`), with DEFAULT in value order among the levels, and the setting stores
the code, not the position (`_MicGainSetting`). A code outside the list, like RESET's 171, shows as DEFAULT. On firmware
older than v138, DEFAULT counts as HIGH. The module stays `bj8300_v3.2TEMPRA.py` until the release (its name changes in
that commit). `teste_chirp_real.py` checks the list with calibration 30 and the stored code.

## v139 — Nov 6 — v138's round without the new beep, and a single EXIT on text items (flashed and approved)

`BJ8300_BANK_v139.anc` (sha256 `0aa0f360…`), left out of the commits like the other test versions: v138 without the
new beep and with a fix the owner found while testing.

- **The beep is the factory one again.** With v138's new beep the owner found the pop even worse, and it came out
  entirely: the queue, the hook and the test. The cause was not found. The beep map, which still holds, is in
  [section 30](reverse-engineering.md#30-the-key-beep-map-the-bk4819-beep-left-in-v139).
- **A single EXIT on text items.** In the APRS folder, the 6-letter CALLSIGN took 7 EXITs to get back to the menu.
  The item's `get` runs in the list, with the item only highlighted, and left the editor's cursor at the end of
  the text, and the factory EXIT deletes the letter behind the cursor without checking whether the editor is open.
  Each press took one letter from the editor's copy, with nothing on screen, until it was empty; what was saved never
  changed. The same went for TO, the MORSE MESSAGE and, with a cursor left over from an edit, CH-NAME and NAME. Now
  EXIT only deletes a letter with the editor open ([section 21](reverse-engineering.md#21-the-menu-in-folders-v53-to-v57)).
- **Space.** `mic_e` moved to the voice paths, which leaves 558 B free in `.livre` and about 1.2 KB in the paths.

## v138 — Nov 6 — the round of adjustments the owner asked for, with the beep through the BK4819 (flashed: the beep was undone in v139)

`BJ8300_BANK_v138.anc` (sha256 `7ae44879…`), left out of the commits like the other test versions: v137 with the
items that were waiting for space.

- **Space.** Removing the Chinese texts frees nothing useful: they are 1,040 B in pieces of up to 40 B, glued to the
  English ones, and the glyphs live in the data chip, in the middle of the ASCII fonts the screen uses. The space came
  from the voice paths, dead since v30: 2,944 new bytes, with the proof that nothing alive reads the range
  ([section 29](reverse-engineering.md#29-the-space-of-the-voice-paths-v138)).
- **Copies across boots.** A record's time is the time since boot, and a packet from another boot with a similar time
  blocked the same packet. The record now keeps the session it came in, as on the UV-17L.
- **The `?25`.** A message to another station shows without the `{nn` of its number; the `{` is not even in the font.
- **The TX tone.** While transmitting, the label is the TX tone's, in red, and it disappears with no TX tone. It was the
  RX one, by mistake.
- **SAVE like on the UV-17L.** After saving to a channel, the name editor opens empty, and the side stays on the saved
  channel even coming from the VFO ([section 31](reverse-engineering.md#31-the-save-that-asks-for-the-name-v138)).
- **The AIR label** from 108 to 135.99999 MHz, next to AM.
- **The PA cap.** No bias goes above 229, 90% of 255, at any power
  ([section 20](reverse-engineering.md#20-tx-power)).
- **MIC GAIN with DEFAULT**, the radio's own calibration, in value order among the levels; a code outside the list
  counts as DEFAULT ([section 19](reverse-engineering.md#19-microphone-gain-and-mic-gain-v49)).
- **Nothing goes on air without a callsign.** With no CALLSIGN saved, the MESSAGES screen's `#` asks for the CALLSIGN
  first, and once saved it opens the message box. Until now the send keyed up only the carrier.
- **The OK that saves the channel.** From v101 to v137 `salva_menu` read four addresses off the wrong base, and the
  channel only reached the chip on leaving the menu, as on V0.12. It now compares with the chip and saves right away
  ([section 26](reverse-engineering.md#26-settings-that-got-lost-noise-gate-and-saving-on-ok-v100-and-v101)).
- **The key beep through the BK4819**, the UV-17L's remedy, left in v139.

Tests: `teste_rx.py` gained the copies across boots (and fails without the session) and the CALLSIGN before the box.

## v137 — Nov 6 — FILTER without the RX DC filter and the screen still for 2 s (tested along with v138)

`BJ8300_BANK_v137.anc` (sha256 `7cd704a1…`), left out of the commits: v128 with the two cheap aids left over from the
investigation below. FILTER turns the RX DC filter off (`0x7E` = `0xB038`), the best score in the measurements, and
the screen waits 2 s after each sync to draw. Neither changes the limit.

## v129 to v136 — Nov 5 and 6 — diagnostics: why the BJ reads the UV-17L badly (not released)

Eight diagnostic versions, left out of the commits, to get away from the small samples on the network, where every
round gave a different number. v132 stopped decoding and started saving the FIFO's raw bits to the history, read later
over the cable; v133 and v134 extended the capture until it was nearly continuous; v135 and v136 compared states on
key 0, with texts sent by the UV-17L from another room.

- **The BJ's modem delivers perfect UV frames**, in 20 to 50% of the sends, and the firmware decodes those bits. The
  decoder is right.
- **The failures have the demodulator pulling to one tone**, at any point of the frame: flags 6:2 instead of 7:1 and,
  in the worst stretch, the line stuck for ~130 ms.
- **Nothing the firmware can reach changes the score:** FILTER 5/18, FILTER off 1/6, AFC off 0/6, RX DC off 3/7,
  screen off 1/5, charge pump at maximum 1/5, at minimum 1/5, crystal regulator 0/5.

The conclusion is the board's limit, with a PLL without its own regulator. A software demodulator would take a soldered
wire, because the RX audio does not reach the JieLi.
[Section 24](reverse-engineering.md#the-raw-capture-why-the-bj-reads-the-uv-17l-badly-v129-to-v136).

## v128 — Nov 5 — the AGC locked in FILTER and the APRS RX loop audited (flashed: the BJ still did not read the UV)

`BJ8300_BANK_v128.anc` (sha256 `f3d13be9…`), left out of the commits like the other test versions: v125 with FILTER
locking the AGC and the MESSAGES screen loop fixed. Flashed by the owner: the BJ still did not read the UV-17L's
APRS up close; the network test, side by side with the UV, was under way at this commit.

- **The AGC locked in FILTER.** The pop every 60.50 ms heard with a strong signal, on any screen, was the BK4819's
  automatic AGC switching steps, not v124's re-arm (v126, below). With FILTER on, the AGC stays fixed on the top
  step, the same one it sits on with the network's weak signals; off and on exit, the factory one comes back. At
  the owner's request, after they tested v126's states.
- **The APRS RX loop, audited.** An independent audit of the loop, in a simulation faithful to the radio, found a
  serious defect in v124 to v127: reading the modem's flag every 20 ms, the almost-full alert born during the 4
  FIFO reads went stale, and the next check read the FIFO empty and fed garbage to the decoder. The packet
  aborted without even counting as an error, and P went up as usual. Now the stale alert is cleared after the 4
  reads; re-arming and the sector erase only happen right after a read with nothing pending; the polarity
  switches every 40 ms (it was ~120, and a short preamble was lost); the history sector erase left the middle of
  the alert's words; and a long text no longer runs past the record.
- **The test became faithful.** `teste_rx.py` now simulates the 2 ms tick, the wait until the next tick and
  0.3 ms per chip access, fails on an empty FIFO read and runs with both possible behaviors of the chip's alert.
  v125 fails 20 checks in it; v128 passes with the bus at 0.1, 0.3 and 1.36 ms per access.
  [Section 24](reverse-engineering.md#the-audit-of-the-aprs-rx-loop-v128).

## v127 — Nov 5 — diagnostic: the UV-17L's synthesizer registers (not released)

`BJ8300_BANK_v127_diagnostico.anc` (sha256 `4b5326d1…`): FILTER already locking the AGC, and the MESSAGES 0 key
going through the UV-17L's `0x1F`, `0x3E` and `0x1E`, separately and together, and through the RF regulator at
2.7 V. On the network, the UV's `0x1F` makes the receiver deaf; with all three it hears, and no state decoded.
These reading results are worth little: v127 still had the loop defect that v128 fixes.
[Section 24](reverse-engineering.md#the-synthesizer-registers-v127).

## v126 — Nov 5 — diagnostic: the 60.50 ms pop is the AGC (not released)

`BJ8300_BANK_v126_diagnostico.anc` (sha256 `d97f5a9c…`): the MESSAGES 0 key going through the AGC fixed on the top
step and on a middle one, the AFC off, both, and the UV-17L's `0x7E` and `0x77`. **With the AGC fixed, the pop is
gone; with the AFC off alone, it is not.** It came from the BJ's receiver, with any radio transmitting, and not
from the MESSAGES screen's re-arm, as v124 said. No state made the BJ read the network, but here too the loop
defect (v128) spoiled the reading. Morse was left out only in it, for space.
[Section 24](reverse-engineering.md#the-6050-ms-pop-the-automatic-agc-v126).

## v125 — Nov 5 — a faster BK4819 bus (tested: the radio works the same, and APRS reading did not change)

`BJ8300_BANK_v125.anc` (sha256 `a50461fc…`), left out of the commits like the other test versions: v124 plus four
bytes. After v124, the UV-17L's sending was measured and fixed in its own repository (a jolt on every bit and a speed
0.5% low, because its processor runs without a crystal), and the BJ read a packet from the UV for the first time,
but rarely. The next suspect was the BJ's own bus: each access to the BK4819 takes 1.36 ms, and during a packet the
loop reads the FIFO (about 8 ms every ~53 ms), the same kind of traffic that caused the whistle.

- **What changed.** The register write and read send bit by bit, and each bit waited twice on the delay routine with
  7 (multiplied by 4 or 16, in `nop` loops). The four per-bit delays become 1; the ones at the start, at the end and
  at the SDATA direction change stay. The BK4819 takes SCK up to 8 MHz, with 25 ns high and low, and the BJ stays in
  the microsecond range.
- **The result.** The radio receives and transmits as before, and APRS reading did not change: the bus traffic
  during packets was not the limit. With the UV's sending equal to the BJ's (shape, tones, level, transitions and
  speed, all measured), and the same modem reading 9 out of 10 on the UV, what is left is the BJ's receiver, which
  also reads little of the network: the board (the PLL without the internal regulator, which the BJ requires) and
  not the firmware. [Section 24](reverse-engineering.md#the-bk4819-bus-v125).

## v124 — Nov 5 — the MESSAGES screen's whistle and pop: the loop talks less to the chip (tested)

`BJ8300_BANK_v124.anc` (sha256 `5a36a200…`), left out of the commits like the other test versions. The VERSION item
still shows V3.2T. **The BJ's APRS reception was not the modem's ceiling.** On the same frequency, with real traffic
and the same menu settings, the owner's UV-17L, running our firmware with the same routine ported from here, read
about 9 packets out of 10 and the BJ 1 or 2. The diagnostic versions v116 to v122 (not released) compared the two
radios' BK4819 registers one by one; v123 put together what helped, and v124 found and fixed the noise. The owner
tested it: "the hiss stopped".

- **The whistle and the pop.** With RX GAIN at MIN the receive hiss drops, and on the MESSAGES screen a whistle and a
  "pa pa pa" showed up even with no signal. In a recording by the owner, the whistle is a 500.0 Hz tone with its
  harmonics (1000, 1500, 2000 and 2500 Hz, right on the APRS tones), and the pop comes every 60 ms. Both come from
  the screen's loop: it read the modem's interrupt request right after every 2 ms tick, and each read takes 1.36 ms
  on the BJ, so the BK4819's bus was busy 2/3 of the time, and the modem re-arm while waiting for sync (4 writes)
  came every ~52 ms. The main screen has no whistle. **Now the loop reads the request every 20 ms** (the alert comes
  with 4 words, ~53 ms before the FIFO fills) **and re-arms every 100 ms**; the re-arm pop only happens before a
  packet starts.
- **The UV's 0x2F in FILTER** (v123). Of the registers that differ between the two, only this one improved the
  reading: the UV's `F49B` (the chip's default) raises the demodulated audio; the BJ's start-up writes `9890`. FILTER
  writes it, and FILTER off and leaving the screen put the stock value back.
- **RX GAIN MIN** (v123), at the owner's request, for testing radios side by side: each stage of DEFAULT halved,
  −79, −73, −58, −46 and −82 dB. The list is MIN, DEFAULT, MAX; DEFAULT and MAX do not change.
- **What the diagnostic versions ruled out:** the UV's synthesizer values silence the BJ's receiver (the BJ needs the
  PLL regulator bypassed and bit 15 of `0x37`); the UV's `0x1D` adds a buzz; `0x2A`, `0x42`, the undocumented analog
  registers, the AGC window and the RSSI table changed nothing; the receiver gain, the modem gain, the light PWM and
  CRYSTAL FINE did not affect the pop. The 0 key in those versions went through the states to compare in one flash.
- **Space.** The APRS transmit sine keeps only its first quarter (17 points; all 64 come out the same, checked) and
  moved to the spare room in C1. 22 B remain in `.livre`; the stack stays at 740, 620 and 696 B, and MESSAGES' set
  at 740 of 740. `teste_rx.py` runs the loop with the read every 20 ms without losing a bit.
  [Section 24](reverse-engineering.md#the-whistle-and-the-pop-of-the-loop-v116-to-v124).

## Nov 4 — `firmware/releases/` keeps only the current version

The `.anc` files of the earlier versions left the folder, and V3.2T stayed: the released ones (v1.0T, V2.0T, V2.6T,
V2.7T, V2.8T, V2.9T, V3.0T and V3.1T) and the test builds that recorded a step (v12, v14, v16 to v19, v21, v23,
v24, v27, v32, v34, v36, v39, v41 and v45). Nothing was lost: the released ones are still on the
[GitHub releases](https://github.com/tempraturbo/BajetonBJ8300/releases), with the same file, and all of them, test
builds included, stay in the git history. `git show 919b9ec:firmware/releases/<file>` brings any of them back, and
each one's sha256 is in its entry below.

## V3.2T — Oct 31 — the APRS MESSAGES screen and RX GAIN

v115 became **V3.2T**: `firmware/releases/BJ8300_BANK_v3.2T.anc` (sha256 `1bba2f5b…`, the same file; the VERSION
item already showed V3.2T since v112). The owner flashed and tested it on the radio, and everything worked: the #
and held # boxes, the return by itself after sending and cancelling, with sound, and RX GAIN MAX; the keypad no
longer locks. The CHIRP module became `bj8300_v3.2TEMPRA.py` (model `BJ8300_v3.2TEMPRA`), and images saved with
`BJ8300_v3.1TEMPRA` open in it (`MODEL_COMPAT`). In the README, V3.2T at the top, a section with the MESSAGES screen
and the two boxes, the new screens of the APRS folder, CALIBRATION and MESSAGES (the preview already had scenes 62d
and 62e), RX GAIN in the table of what changed since V0.12 and a wider screens column in that table: GitHub shrank
the images to about 45 px, because the long description next to them took the space, and now they come out at
300 px (a header that does not wrap holds the column's width). Published in the
[V3.2T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.2T), with the CHIRP module,
the flasher and the cable driver. After the release, at the owner's request, the same table gives each function
as a bullet, with the feature's name at the top of the cell; without the narrow names column, the text got wider.

## v115 — Oct 31 — the held key only lets go for good: holding # no longer locks the keypad (tested: became V3.2T)

`BJ8300_BANK_v115.anc` (sha256 `1bba2f5b…`), kept out of the commits like the other test builds. **v114 locked the
owner's keypad**: holding # on the MESSAGES screen, TO's box opened and, a moment later, the radio turned on the
stock keypad lock, which is saved in the settings and does not go away by reflashing (keys beep and do nothing;
only PTT and the side keys work). Read through the cable, the settings record in use only differed from the
previous one in `0x901B`, the lock, from 0 to 1. The lock toggles by holding # for 1 s, on the main screen or in
the menu: that is how it comes off.

- **The cause.** v114 marked # as "held" until released, but cleared the mark on the first read without it. The
  stock key read sometimes returns 0 with the key pressed; with one of those the mark went, the firmware saw #
  still pressed and, 1 s later, turned the lock on.
- **The fix.** After a key acts while held (# on the MESSAGES screen and EXIT held in the editor), every read counts
  as "none" until the key has been released for 5 reads in a row; any read with a key, the false one included,
  restarts the count. `teste_rx.py` checks the false read in the middle.
- The rest is v114. 6 B remain; the stack stays at 740, 620 and 696 B, and MESSAGES' set at 732.

## v114 — Oct 31 — the fixes from the v113 test: sound on the return, holding #, no black screen, and a higher MAX (locked the keypad: see v115)

`BJ8300_BANK_v114.anc` (sha256 `c99f8920…`), kept out of the commits like the other test builds. The VERSION item
shows **V3.2T**. The owner tested v113 and found three defects on the MESSAGES screen:

- **No sound on the return.** With SQL open, after TO's box (by OK or by EXIT) or a cancelled message box, the
  screen came back without sound. It opened before reception settled after the key beep and the retune, and its
  loop stops the rest of the radio. Now the return waits for no beep to be playing and for reception to be out of
  tuning, and it waits one cycle before the first OK; the cancelling EXIT retunes, like OK.
- **Holding #** opens TO's box at 0.6 s, still pressed, as holding EXIT clears the history; # stays held until it
  is released, so the editor does not read it.
- **The black screen with a line**, which showed between sending and the return: it is the menu entry's clear,
  which now does not run during the return. The main screen stays until the RX screen is back.
- **RX GAIN MAX**, at the owner's request, with the upper steps higher: 0, −6, −15, −30 and −50 dB (in v113, 0, −10,
  −25, −40 and −65). There is no gain above 0 dB: the top step is already the chip's maximum.
- Space: the footer labels in a single string. 14 B remain; the stack stays at 740, 620 and 696 B, and MESSAGES'
  set goes to 732 of 740. `teste_rx.py` checks holding #, the held key, the wait for tuning and the idle cycle.
  [Section 24](reverse-engineering.md#the-messages-screen-the-boxes-and-the-return-v112).

## v113 — Oct 31 — RX GAIN in CALIBRATION, with v112's MESSAGES screen (tested: the fixes came in v114)

`BJ8300_BANK_v113.anc` (sha256 `f8d994ba…`), kept out of the commits like the other test builds: all of v112 plus
RX GAIN. The VERSION item shows **V3.2T**, and if the owner's test passes it becomes the release.

- **CALIBRATION > RX GAIN**, with DEFAULT and MAX: the table of the receiver AGC's five steps. DEFAULT is the
  stock one (−2, −17, −40, −57 and −71 dB, from the weakest signal to the strongest); MAX, at the owner's request,
  0, −10, −25, −40 and −65 dB. With a weak signal only the top step counts, 2 dB more in the LNA; the last one
  stayed at −65, not −80, because the AGC moves up and down within a 35 dB window and a bigger jump makes it
  bounce between two steps. It applies at once, at boot and after a RESET or a cable write.
- **Space** came from the number and text copy routines, which existed twice: `mensagem.c` now uses the screen's
  (78 B). 78 B remain in `.livre`, and the stack stays at 740, 620 and 696 B; MESSAGES' set goes to 736 of 740.
- [Section 28](reverse-engineering.md#28-the-receiver-gain-rx-gain-v113).

## CHIRP driver — Oct 31 — the APRS message goes

The Settings > APRS page loses the Message field: since v112 the message is typed in the MESSAGES screen's box,
which opens empty, and the text the radio keeps is only the last one sent. TO stays, and changing it still gives
the next message a new number. The module stays `bj8300_v3.1TEMPRA.py` until the release (it is renamed in the
release's commit). `teste_chirp_real.py` (section 11) and `teste_clonagem.py` (section 8) no longer use the field.

## v112 — Oct 31 — the MESSAGES screen: the message and TO boxes on #, the automatic return and P (not flashed: went into v113)

`BJ8300_BANK_v112.anc` (sha256 `3931a362…`), kept out of the commits like the other test builds. The VERSION
item shows **V3.2T**.

- **The APRS folder** is now CALLSIGN, DECODE, MESSAGES, PATH, SSID and TO: RX became **MESSAGES**, and MESSAGE
  and SEND are gone. The message and sending moved to the screen.
- **# on the MESSAGES screen** opens the **MESSAGE TO SEND** box on top of it, always empty, up to 37
  characters. OK sends it to TO (empty TO sends it as status), and the screen comes back by itself after the
  transmission; EXIT with the box empty, or held, cancels and goes back. Each message gets a new number.
  **Holding #** (0.6 s) opens the **TO** box with the saved addressee; OK saves it, blank included, and goes
  back.
- **The box is the stock text editor**, opened on the folder's TO item without the screen clear, in an amber
  frame. Screen B keeps the top bar, the summary and the two clears of the cancelling EXIT quiet, and the RX
  screen stays on the LCD behind it. While typing, APRS reception is paused.
- **The return.** The radio only transmits with the menu closed. After sending, and after the automatic ack,
  which until v111 left the radio on the main screen, the firmware presses OK by itself in the key reading: on
  the main screen OK opens the menu, which reopens in the APRS folder; there the item moves to MESSAGES, and two
  more OKs open the screen. Key beeps stay quiet meanwhile; a real key or PTT gives up, and it gives up by
  itself after 7 OKs.
- **The FILTER** stays as it was when coming back from the box or from sending; entered from the menu, it
  opens on, as before.
- **The footer** swaps S, B and F for **P**, the total of syncs (frames with a bad FCS or fixed all start with a
  sync), and gains the labels for # (MSG) and held # (TO); 0 became FLT.
- **Space.** The box screen did not fit in the 78 B left. The two items came out (56 B of the menu table and 12
  of the texts), and drawing the spectrum's labels and bars moved to the voice area, next to the spectrum hooks
  that call it (356 B; the area still holds only the spectrum). 34 B remain in `.livre` and 70 in the voice
  area, and the stack stays at 740, 620, 696 and 728 B.
- Tests: `teste_rx.py` gained section 10 (short and held #, the FILTER on return, the return through
  `gancho_teclas` and the box through TO's set). [Section 24](reverse-engineering.md#the-messages-screen-the-boxes-and-the-return-v112).

## V3.1T — Oct 31 — the EQ in CHIRP, the FILTER with EQ and key 0 in APRS RX, and the cleanup

v111 became **V3.1T**: `firmware/releases/BJ8300_BANK_v3.1T.anc` (sha256 `a3cba1cd…`, the same file; the VERSION
item already showed V3.1T in v111). The owner flashed and tested it on the radio: Morse and APRS sending and
holding EXIT in the editor, whose bytes moved, work. The CHIRP module became `bj8300_v3.1TEMPRA.py` (model
`BJ8300_v3.1TEMPRA`), and images saved with `BJ8300_v3.0TEMPRA` open in it (`MODEL_COMPAT`). In the README,
V3.1T at the top, a section with APRS RX with and without the FILTER, the new APRS RX screen, a screen for
SCRAMBLE (the preview got scene 9b) and, in the table of what changed since V0.12, the text editor (holding EXIT
and key 0), which was missing. Published in the
[V3.1T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.1T), with the CHIRP module,
the flasher and the cable driver.

## CHIRP driver — Oct 31 — the EQ

The module shows EQ bass and EQ treble for RX (right after De-emphasis) and TX (after Mic AGC), in Settings >
Specific, with the radio menu's lists, in V3.1T's bytes `0x903A` and `0x903C`. Expander and De-emphasis now use
the same two-settings-in-one-byte routine. `teste_chirp_real` gained tests 10zq to 10zt. It needs v111: on
V3.0T those bytes are the armed send, which the radio clears after the cable, and the held-EXIT mark, which
clears on the next key.

## v111 — Oct 31 — the EQ in CHIRP, the FILTER with EQ and on key 0, SAVE off in APRS RX, MORE below and the cleanup (to be tested)

`BJ8300_BANK_v111.anc` (sha256 `1a18ea2d…`), outside `firmware/releases/` like the other test builds. The
VERSION item shows **V3.1T**.

- **The EQ moved.** From v108 to v110 the four levels lived at `0x9040..0x9043`, outside the 64 B of settings
  the cable exchanges. The disassembly showed every CHIRP upload put them back to DEFAULT: the stock 'W' of the
  `0x9000` block copies 39 B of the second half, not 32, and the 7 extra come from the VFO block, which CHIRP
  writes right before. Now the RX EQ is at `0x903A` and the TX one at `0x903C`, bass and treble in the same
  byte, with the mark `10` in bits 7:6. The Morse and APRS armed send and the held-EXIT mark, which lived there,
  moved to `0x9044` and `0x9045`. The stock copy is now 32 B (`r2 = 39` becomes `32` at `0x01E43A48`), and an EQ
  that arrives by cable applies at once. The EQ set on V3.0T goes back to DEFAULT once.
- **The FILTER sets the RX EQ** with the bass at −3 dB and the treble at +4 dB, which the owner found decodes
  more.
- **Key 0 on the APRS RX screen** turns the FILTER on and off, at the owner's request, to test what the filter
  changes. Off, the radio is as leaving the screen leaves it: the channel, the de-emphasis, the expander, the
  noise gate, the channel's RF filter and the menu's EQ. The FILTER tag goes dim, and the counters restart, to
  compare the two. The footer now has S, B and F and key 0.
- **SAVE stays off on the APRS RX screen**, at the owner's request: battery saving does not put the receiver to
  sleep in the middle of a packet. On exit, with the FILTER on or not, everything goes back to the menu's: SAVE,
  the EQ, the channel and the AUDIO and MIC folder items.
- **MORE** goes to the line below the record, in the gap before the divider, and the second line uses the full
  width. On the open screen, the lines move up 2 px so the sixth line's MORE fits before the footer.
- **The cleanup**, at the owner's request. Out of the firmware: the memory read over the cable (v31's
  diagnostic, 22 B at the end of the image), the conversion of the v70 to v74 history (test builds never
  published), the repeated titles (EQ BASS, EQ TREBLE, MESSAGE, SEND and PATH's WIDE1-1), the slack in the menu
  text array (532 of 640 B), the spectrum's double-checked limit and Morse's unused return value. Out of the
  source: the DIAG_RX diagnostic (it used the armed-send byte and, if compiled, could transmit by itself), the
  APRS sending through the tone generator that only the tests still used, the scripts' diagnostic switches and
  always-on switches, unused macros and `tests/teste.c`. The source cleanup changed no firmware byte.
  `conferir.py` now finds each menu item by its title and its set.
- **The stack.** The routine that opens the APRS history stays out of the loop: smaller without the conversion,
  it got inlined, and its variables took the loop to 744 B, above the stock 740. Out of it, the loop is at
  728 B (it was 736).
- **What is left:** 22 B at the end of the image, 54 B in the free range and 392 B in the voice space (C0 and
  C1), which only the spectrum uses.

## V3.0T — Oct 31 — APRS and Morse, the EQ, the S-meter and the AUDIO folder

v110 became **V3.0T**: `firmware/releases/BJ8300_BANK_v3.0T.anc` (sha256 `8a6c9425…`, the same file; the VERSION
item had shown V3.0T since v76). It is V2.9T with the APRS and MORSE folders (sending through the microphone
input, receiving with the FILTER, decoding, the ack and the history), the EQ, the S-meter, the AUDIO folder
(EXPANDER, NOISE GATE and DE-EMPHASIS), NOISE REDUCTION with levels, LIGHT PWM, MODEM GAIN, NO TX and saving on
OK. Released at the owner's request before v110 was flashed: the features were tested in the test builds, and
v110 fixes the S-meter on PTT and its scale. The CHIRP module became `bj8300_v3.0TEMPRA.py` (model
`BJ8300_v3.0TEMPRA`), and images saved with `BJ8300_v2.9TEMPRA` open in it (`MODEL_COMPAT`). In the README, the
features table got a column with one screen for each, and the screens were redone from the preview, with the
new AUDIO folder and EQ scenes. Published in the
[V3.0T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v3.0T), with the CHIRP module,
the flasher and the cable driver.

## CHIRP driver — Oct 31 — the APRS and Morse folders, and APRS DECODE

The module reads and writes the Morse record (`0xD4000`: the message, speed and tone) and the APRS one
(`0xD5000`: callsign, SSID, PATH, destination and message), one 64-byte block each in the image, after VFO C,
and shows APRS DECODE (`0x903F`). They are in Settings > APRS and Settings > Morse. As on the radio, the
callsign and destination go in capitals, with only letters and digits (and the destination's `-`), the Morse
message only with characters that have a code, and the APRS message number moves on when the destination or
the text changes. Writing them needs firmware v110: up to v109 the cable ignores the block, and the driver
warns. An image saved earlier leaves the radio's records alone. The EQ is not in CHIRP yet: it lives at
`0x9040`, outside the 64 bytes of settings the cable moves. `teste_chirp_real` got tests 11 to 11k and
`teste_clonagem` tests 8 to 8h, with the simulated radio writing up to `0xD5FFF`.

## v110 — Oct 31 — the S-meter on PTT, the hiss at S1, 24 segments and the cable with Morse and APRS (under test)

`BJ8300_BANK_v110.anc` (sha256 `8a6c9425…`), left out of `firmware/releases/` like the other test builds. With
v109 the owner saw the bar stuck on PTT and the hiss at S6. While transmitting the bar did not read the
microphone: the meter gave up on the TX state byte before checking for TX. The scale now starts S1 at the
factory's first step for each band, which sits on the hiss, and the bar has 24 segments: 2 per S up to S9 and 1
per 10 dB above, up to S9+60, green up to S3, yellow up to S8 and red from S9 up, as the owner asked. The
microphone level goes in 4 dB steps, with the scale still to be checked. The cable now writes the Morse and APRS
records, for CHIRP. [Section 27](reverse-engineering.md#27-the-equalizer-and-the-s-meter-v108-to-v110).

## v109 — Oct 31 — the S-meter (tested)

`BJ8300_BANK_v109.anc` (sha256 `e6d63a81…`). The factory meter had 5 steps and filled the bar between −117 and
−96 dBm. v109 reads the RSSI 4 times a second and shows S1 to S9 and S9+10 to S9+50, with the text to the right
of the bar in SINGLE, in DUAL (the card and the compact side) and in TRIPLE (on the amber strip of the side
receiving, in place of the channel); while transmitting, the microphone level, with the power on the H/M/L
label. On the radio, the bar stayed still on PTT and the hiss read S6 (v110 fixes both).
[Section 27](reverse-engineering.md#27-the-equalizer-and-the-s-meter-v108-to-v110).

## v108 — Oct 31 — the EQ: bass and treble on receive and transmit (under test)

`BJ8300_BANK_v108.anc` (sha256 `de78ceab…`). EQ BASS and EQ TREBLE in the AUDIO (receive) and MIC (transmit)
folders, DEFAULT first (what the factory does) and the rest in order: bass from −3 to +4 dB and treble from −1
to +4 dB. The table for each step comes from a disabled block in OneOfEleven's UV-K5 firmware, and its −1 dB
bass row is exactly what the factory startup writes. Saved on OK, like every setting.
[Section 27](reverse-engineering.md#27-the-equalizer-and-the-s-meter-v108-to-v110).

## v105 to v107 — Oct 31 — the whole APRS receive streams (diagnostics, not released)

v105 tried the wide filter and DE-EMPHASIS OFF on normal receive, with APRSdroid listening to the speaker:
nothing changed. v106 and v107 (sha256 `118d224f…`) went back to v92's raw capture, and v107 kept the whole
stream after each sync. The errors are in the bits the chip's modem decides, from the first byte after the
preamble, and none of the workaround ideas has anywhere to act. Receiving stays v104's.
[Section 24](reverse-engineering.md#the-whole-stream-of-each-sync-v105-to-v107-diagnostic).

## v102 to v104 — Oct 31 — the APRS RX FILTER and its new screen

`BJ8300_BANK_v104.anc` (sha256 `11f9f201…`). The APRS RX screen always opens with the FILTER: FM, no scramble
or compressor, the spectrum's wide filter and DC cancelling, and on leaving everything goes back as it was. The
gain (#) and filter (0) keys are gone. The footer became cells (SYNC, BAD in red, FIX in green), a cut message
gets a red MORE label, and HOLD and EXIT share one black label, before CLR.
[Section 24](reverse-engineering.md#the-aprs-rx-filter-v102-to-v104).

## v100 and v101 — Oct 31 — NOISE GATE stays, and OK saves (under test)

`BJ8300_BANK_v101.anc` (sha256 `d9f94f2d…`), left out of `firmware/releases/` like the other test builds. The
owner saw SQL at 0 go back to 1 after switching the radio off. The cause is the factory's: menu settings only
reached the chip when the menu closed, and switched off with it open, even inside a folder, whatever had changed
was lost. Since v101, every OK that confirms an edit saves right away what leaving the menu would save: the
settings log and the side's channel or VFO, only what changed. The audit of every item found a bug of ours: the
settings check at startup zeroed the NOISE GATE byte, which went back to the default at every startup; v100
(only that fix, sha256 `127ba2a7…`, never flashed) turned it off for that byte. The COMBO diagnostic was also
removed, and APRS receiving is v88's. `build.sh` and `conferir.py` now use the original firmware in the
repository itself (`firmware/original/`), no longer a copy outside it. [Section 26](reverse-engineering.md#26-settings-that-got-lost-noise-gate-and-saving-on-ok-v100-and-v101).

## v93 to v99 — Oct 30 and 31 — the end of the APRS receive diagnostics (not released)

The modem at 2400 and 4800 bps (v93; the tones scale along and the bits come out at random), the BK4819's
measurement registers (v94 and v95; none carries the audio), the pins through the JieLi's ADC (v96; none gets
the audio, muted or with the speaker on), the AFC and the DC filter (v97), and a COMBO with the RF filter at its
widest, the DC cancellation and the modem bands (v98 and v99): none changed receiving beyond chance. v93 also
moved the old send through the tone generator to the PC tests (about 260 B more in `.livre`). The stock
firmware carries a second receiver, a Si473x, for LW, MW and SW. Receiving stayed as in v88.
[Section 24](reverse-engineering.md#the-modems-limit-on-receive-v89-to-v99).

## v89 to v92 — Oct 30 — APRS receive diagnostics (not released)

v89 showed the port A and B registers in the menu (read only), to find a JieLi line input carrying the
received audio; v90 and v91 let the APRS RX 0 key change `0x43` (filters and gain after the demodulator); v92
stored the raw bits of each sync on the data chip, read later through the cable. The result: no proven free
pin for the audio, the `0x43` settings change the sound and not decoding, and the chip's modem gets bits
wrong in the middle of packets (its ceiling with APRS). Receiving stayed as in v88.
[Section 24](reverse-engineering.md#the-modems-limit-on-receive-v89-to-v99).

## v88 — Oct 30 — APRS goes out through the microphone (tested)

`firmware/releases/BJ8300_BANK_v88.anc` (sha256 `0e15392f…`). APRS sending (the message and the ack) goes out like
it would from a sound-card TNC: the JieLi makes the AFSK as 16 kHz samples in place of the microphone's, and
they go through the DAC to the BK4819's microphone input, with the chip's microphone ADC turned back on during
the packet (TX step 3 turns it off). Tested: APRSdroid, listening to a Baofeng next to it, read it at the
first try, even with the Baofeng's volume nearly at minimum.
[Section 24](reverse-engineering.md#transmitting-through-the-microphone-v86-to-v88).

## v87 — Oct 30 — diagnostic for sending through the microphone (not released)

The voice PTT went out as a 1 kHz tone through the DAC, and SEND ended with beeps that said whether the
microphone blocks had arrived. It showed that the DAC reaches the BK4819's microphone and that the blocks do
arrive during the send: what was missing was the chip's microphone ADC, which TX step 3 turns off.

## v86 — Oct 30 — APRS through the DAC, first attempt (not released)

The AFSK made in the JieLi in place of the microphone samples. On air, only a silent carrier.

## v85 — Oct 30 — DE-EMPHASIS in the AUDIO folder, and APRS sending back to v83's (to be tested)

`firmware/releases/BJ8300_BANK_v85.anc` (sha256 `14199f1f…`). AUDIO > **DE-EMPHASIS**: ON (the stock one) and OFF,
the FM RX audio de-emphasis, kept in the EXPANDER byte. v84's sending variants T1 to T6 were removed: none was
decoded. A fix in section 22: in `0x43`, `0x3028` is wide and `0x4008` narrow (the text had them swapped; the
radio is right). [Section 25](reverse-engineering.md#the-de-emphasis-v85),
[section 24](reverse-engineering.md#aprsdroid-direwolf-and-the-transmission-v84-experimental).

## CHIRP driver — Oct 30 — De-emphasis

- **De-emphasis** (On, Off), after Noise gate, in bits 3:2 of `0x9034` (firmware v85). The Expander and it each
  write their own field without touching the other, and the byte's mark became the high nibble.
- `teste_chirp_real` gained `10zo` and `10zp`, and `10p` counts De-emphasis.

## v84 — Oct 30 — APRS sending variants and RX FILTER (experimental, not released)

Each message send used one variant (T1 to T6: the tone gain, the TX low-passes and pre-emphasis in the send
itself), tagged at the end of the text, and the AUDIO folder had RX FILTER (DEFAULT, DE-EMPH and NO 3K LPF, in
`0x2B`). APRSdroid read none of the variants; RX FILTER showed the stock de-emphasis on and became v85's
DE-EMPHASIS. [Section 24](reverse-engineering.md#aprsdroid-direwolf-and-the-transmission-v84-experimental).

## v83 — Oct 29 — DR and TR on the bar, and the MORSE and APRS folders without the prefix (to be tested)

`firmware/releases/BJ8300_BANK_v83.anc` (sha256 `46d66db6…`). At the owner's request: the watch when on shows on
the top bar as **DR** in DUAL and **TR** in TRIPLE (it was DW in both), and the MORSE and APRS folder items lost
the prefix the folder already gives (MESSAGE, SEND, SPEED, TONE; CALLSIGN, DECODE, MESSAGE, PATH, RX, SEND,
SSID, TO).
[Section 25](reverse-engineering.md#nr-with-levels-in-the-mic-folder-v80).

## CHIRP driver — Oct 29 — Noise reduction and Noise gate in order, and Mid

- **Noise reduction** and **Noise gate** go in the order of how much they cut, as in the radio's menu
  (firmware v82): Off, Low, Mid, Default, High and Off, Low, Default, Mid, High. They store the code, not the
  position.
- **Modem gain** shows Mid, not Medium.
- `teste_chirp_real` gained `10zn`, and `10c4` to `10c6` now use the list names.

## v82 — Oct 29 — NO TX in the right place, the levels in order, MID and TDR after RESET (to be tested)

`firmware/releases/BJ8300_BANK_v82.anc` (sha256 `f124825e…`). At the owner's request: a channel without TX shows
**NO TX** in place of the TX line in SINGLE, and among the chips, after AM, in DUAL, TRIPLE and the menu
summary; the NOISE GATE options (OFF, LOW, DEFAULT, MID, HIGH) and the NR ones (OFF, LOW, MID, DEFAULT, HIGH)
go in the order of how much they cut, with the same stored codes; and the modem's middle gain shows as MID, in
the menu and on the APRS screen. The stock RESET (VFO and ALL) is mapped: neither touches our sectors, the new
items go back to today's defaults, and with WATCH in SINGLE TDR, which the reset turns on, goes back to 0.
[Section 25](reverse-engineering.md#nr-with-levels-in-the-mic-folder-v80).

## v81 — Oct 29 — channels without TX show NO TX, and a softer NOISE GATE at MID and HIGH (to be tested)

`firmware/releases/BJ8300_BANK_v81.anc` (sha256 `70ae32af…`). On airband AM channels saved without TX, the main
screen showed "+" and, in SINGLE, "TX 1666.66665": CHIRP writes `0xFFFFFFFF` as the TX frequency, and the
stock BCD conversion turns it into 1666.66665 MHz. Now TX above 999.99999 MHz counts as "no TX": the "+"
and the TX line go away, and a red **NO TX** shows among the chips. NOISE GATE at HIGH (160) left the radio
silent: MID and HIGH went down to 76 and 88. The VERSION item shows V3.0T since v76.
[Screen map](screen-map.md).

## CHIRP driver — Oct 29 — Modem gain, Expander, Noise gate and the NR levels

- In **BJ8300_v2.9TEMPRA Specific**, after Light PWM, **Modem gain** (`0x903D`, past the base class settings
  struct, read and written as a raw byte): Off, Low, Medium and High, like CALIBRATION's MODEM GAIN (firmware
  v73). Without the `0xA0` mark (a radio that never changed it), High, the stock level.
- Right after **Noise reduction**, **Expander** (`0x9034`, `0xC0` + the level: Off, Low, Mid and High) and
  **Noise gate** (`0x9031`, `0xE8` + the option: Off, Default, Low, Mid and High), from the AUDIO folder
  (firmware v79 and v80). Without the mark, the stock behaviour, Off and Default. The base class calls
  `0x9031` noise reduction and `0x9034` FM interrupt, which do not apply to the BJ-8300.
- **Noise reduction** (`0x9032`) became a list: Off, Default (the stock On), Low, Mid and High (firmware
  v80); above 4, as the factory reset leaves it, Default.
- `teste_chirp_real` gained `10ze` to `10zm`.

## v80 — Oct 29 — NR with levels in the MIC folder, NOISE GATE with five options and coloured tags (to be tested)

`firmware/releases/BJ8300_BANK_v80.anc` (sha256 `812bd533…`). At the owner's request: NOISE REDUCTION, which is
the microphone's, moves to the MIC folder with OFF, DEFAULT (the stock On), LOW, MID and HIGH, which change
how much it cuts; NOISE GATE gains MID (OFF, DEFAULT, LOW, MID and HIGH); and both show on the top bar as NR
and NG, in the usual colour at DEFAULT and green, yellow and red at LOW, MID and HIGH. The defaults stay the
stock ones.
[Section 25](reverse-engineering.md#nr-with-levels-in-the-mic-folder-v80).

## v79 — Oct 29 — the AUDIO folder with EXPANDER and NOISE GATE (to be tested)

`firmware/releases/BJ8300_BANK_v79.anc` (sha256 `557f2752…`). At the owner's request, the AUDIO folder gains
EXPANDER (the RX audio expander, OFF, LOW, MID and HIGH, like COMPRESSOR) and NOISE GATE (the RX audio noise
gate: DEFAULT, today's, OFF, LOW and HIGH). Without touching them, the radio stays as it always was. And
the documentation corrects itself: what it called NR on the chip is the AM
configuration, and the real NOISE REDUCTION is the microphone noise reduction, on TX, done by the processor.
Received audio does not go through it.
[Section 25](reverse-engineering.md#25-the-audio-folder-expander-and-noise-gate-and-what-nr-is-v79).

## v78 — Oct 29 — only A in SINGLE, and the v77 modes removed (to be tested)

`firmware/releases/BJ8300_BANK_v78.anc` (sha256 `68bf2d45…`). At the owner's request, WATCH in SINGLE always
stays on A: the A/B key no longer goes to B or C, and WATCH set to SINGLE with B or C in focus goes back to
A when the menu closes. The ten v77 modem modes decoded no more than the usual one and were removed. Four
on-air recordings made with a phone did not decode even with a software demodulator: the next step is to
measure the signal without the acoustic path.
[Section 18](reverse-engineering.md#18-dual-watch-and-triple-v42-to-v51) and
[section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v77 — Oct 29 — the modem modes on the 0 key, to test on air (experimental)

`firmware/releases/BJ8300_BANK_v77.anc` (sha256 `33d4bf71…`). On v75, MODEM GAIN at MEDIUM was the best, and
even so most of the packets heard never become a frame: the chip's modem only knows fixed tone pairs on
receive, and none is APRS's 1200/2200. The APRS RX 0 key cycles through 10 modem modes, the previous one (M1)
and nine never-tested combinations of register 0x58 (undocumented bits, the NOAA SAME band and the unnamed
one, and the undocumented RX modes), with an `M1` to `M10` tag on the top bar next to the gain. The point
is to find on air whether any of them decodes more than M1.
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v76 — Oct 29 — Mic-E, compressed positions, weather and objects decoded, and V3.0T (to be tested)

`firmware/releases/BJ8300_BANK_v76.anc` (sha256 `1fe18080…`). At the owner's request, the APRS formats that
arrived unreadable are decoded: Mic-E (used by Kenwood and Yaesu radios, including the one arriving through
an igate), compressed positions, course and speed in km/h, digipeaters' PHG, altitude in metres, weather
stations (temperature, humidity, pressure and wind) and objects and items. The APRS DECODE item shows the
info as it came, to check it. To fit the stack, the record being built moved to video memory, as the stock
firmware does when rewriting a channel. The VERSION item shows V3.0T.
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v75 — Oct 29 — automatic ack, a ring history without copies, the screen off on *, and repeating arrows (to be tested)

`firmware/releases/BJ8300_BANK_v75.anc` (sha256 `ba8efe26…`). The audit's second phase and the owner's requests
for the RX screen. A message to me with a number is acknowledged by itself: the screen closes and the radio
sends the ack. SEND repeats the same number, the callsign and addressee go in uppercase and only with what
AX.25 accepts, and scramble and the subtone are off during the packet. The history became a two-sector ring
(the last 31 to 62 stay, without erasing everything at once), without the 30 s copies, with the sector
erased outside the bits and the record safe against power loss. The loop no longer waits for a key release;
`*` turns the screen off and keeps receiving; a held arrow repeats and the history wraps around; the footer
got a background you can see. The whole loop runs on the PC (`tests/teste_rx.py`).
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v74 — Oct 29 — APRS RX without losing the next frame, the whole text on OK, and the audit (to be tested)

`firmware/releases/BJ8300_BANK_v74.anc` (sha256 `84b1d6e2…`). On the radio, v73 showed more syncs than frames,
and a cut text. The cause on our side: since v71 a good frame stopped reading in the middle of the FIFO
block, and the start of the next frame of the same transmission was thrown away. v74 reads every bit, stores
the frame right away and draws the screen one strip at a time; keeps the whole text (up to 120 characters,
in a two-sector history) and opens it on OK; strips accents from letters; and highlights the selected frame
and the footer. An independent audit of the APRS code found the microphone on air before the packet, the TX
preamble on the polarity the BK4819 does not catch, ~1% of wrong frames accepted by the correction and
counters that measured something else: all four were fixed in v74, along with text conversion fixes. The
rest of the audit is noted for the next phase. [Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v73 — Oct 29 — the modem gain in CALIBRATION, and APRS RX changes gain on # (to be tested)

`firmware/releases/BJ8300_BANK_v73.anc` (sha256 `9a49fb6c…`). At the owner's request, the modem input gain
became the **MODEM GAIN** item of the CALIBRATION folder (OFF, LOW, MEDIUM and HIGH; HIGH, the stock one,
while the item is never changed). APRS RX starts with it, `#` changes the gain there only to compare (in
place of modes M1 to M4), and leaving turns the modem off like the stock roger, now also restoring the FIFO
thresholds (`0x5E`). [Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v72 — Oct 29 — holding EXIT in the editor really leaves, and the RX screen responds at once (not flashed: v73 includes it)

`firmware/releases/BJ8300_BANK_v72.anc` (sha256 `2dcc2550…`). On the radio, v71 decoded about half the
packets in mode 1 (nearly all the rest as BAD; the modes without de-emphasis the same as with it, and
1200/2400 worse), and holding EXIT in the editor did not leave. The cause: the stock firmware only sends a
key's short press when it is released, and v70's hook in the EXIT routine never saw it held. v72 watches
EXIT in the loop's key read: at 0.6 s in the editor it leaves without saving, with the key still held. On the
APRS RX screen, holding EXIT clears the history and the screen shows it at once, before release.
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v71 — Oct 29 — APRS RX on both preamble polarities, the MDF at the top, holding EXIT clears the history (tested: v72 tells the result)

`firmware/releases/BJ8300_BANK_v71.anc` (sha256 `0496be72…`). On the radio, v70 only decoded the same
stations, and on ~95% of the packets not even SYNC went up; modes 2 to 4 did not help. WAVs played into a
Baofeng showed the cause: the chip only syncs on a preamble resting on 1200 Hz, and the other half of the
transmitters rest on 2200 Hz. v71 looks for both polarities (switching the sync pattern every 50 ms), keeps
capturing after the sync (the following frames come through the same bits, of either polarity), splits the
syncs of the two in the counter, replaces the modes with variations of 1 (1200/2400 and without
de-emphasis), shows an igate packet by its inner station, puts the channel at the top as the MDF asks and,
at the owner's request, holding EXIT clears the history.
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## v70 — Oct 29 — APRS reception of any length, with correction, counters and history, and holding EXIT (tested: v71 tells the result)

`firmware/releases/BJ8300_BANK_v70.anc` (sha256 `0cb2b580…`). On the radio, v69 decoded a real beacon off
the air (PY2ARS-14, "REDE APRS-SP-C"), but only that one of the channel's traffic. The cause on our side:
the decoder dropped every frame longer than 128 B. In v70 the FCS is computed byte by byte (any length), a
frame with a bad FCS goes through the one-bit or two-adjacent-bit correction (like Direwolf), the screen
shows the syncs, the frames with a bad FCS and the fixed ones, the # key switches between four modem modes to
compare, a position comes out in degrees with the symbol, messages with source and addressee, and packets
go to a 63-entry history in flash that the arrows scroll. And, at the owner's request, holding EXIT in the
text editor leaves without saving (a short EXIT still deletes the last letter).
[Section 24](reverse-engineering.md#24-morse-and-aprs-v65).

## CHIRP driver — Oct 29 — Light PWM

- In **BJ8300_v2.9TEMPRA Specific**, after Brightness, **Light PWM** (`0x903B`): 240 Hz, 580 Hz, 1 kHz,
  5 kHz and 25 kHz, in frequency order, as in the radio's menu. The list stores the radio's value, not the
  position (240 Hz = 3, 580 Hz = 4, 1 kHz = 0, 5 kHz = 1, 25 kHz = 2), and an out-of-range value (the
  factory reset's 189) reads 240 Hz, v69's default.
- `teste_chirp_real` got `10za` to `10zd`.

## v69 — Oct 29 — LIGHT PWM at 240 Hz by default, and half a second of carrier before APRS (to be tested)

`firmware/releases/BJ8300_BANK_v69.anc` (sha256 `5936c260…`). The v68 test: at 240 Hz, "no flicker and no
interference". It becomes the default: an out-of-range value (the factory reset leaves 189 at `0x903B`)
means 240 Hz, and values already saved stay the same. And, at the owner's request, APRS got 0.5 s of
unmodulated carrier before the flags, so the radio at the other end (battery saving, slow squelch) opens
before the packet.

## v68 — Oct 29 — LIGHT PWM also at 240 and 580 Hz ✔️ tested: 240 Hz with no flicker or interference

`firmware/releases/BJ8300_BANK_v68.anc` (sha256 `5125f62b…`). At 1 kHz the radio held close still picked up
interference. At the owner's request, LIGHT PWM got 240 Hz and 580 Hz, to compare; the menu shows all five in
frequency order, and the values already saved stay the same (1 kHz is still the default).

## v67 — Oct 29 — LIGHT PWM at 1 kHz, without the pin strength test ✔️ tested: 1 kHz still with interference

`firmware/releases/BJ8300_BANK_v67.anc` (sha256 `77d092dd…`). The v66 test: LIGHT DRIVE (the backlight
pin's strength) changed nothing in the light, and was removed; the pin stays as stock. LIGHT PWM at 1 kHz
caused no interference on the radio held close ("it got better and did not cause interference"), and stays
as a real setting in the CALIBRATION folder, with 1 kHz as the default: saved at `0x903B` (1 kHz, 5 kHz or
25 kHz). The rest is v65 (Morse and APRS), still being tested.

## v66 — Oct 29 — v65 and the backlight edge test ✔️ tested: pin strength changed nothing, 1 kHz without interference

`firmware/releases/BJ8300_BANK_v66.anc` (sha256 `44586860…`). v65 with two temporary items in the
CALIBRATION folder, to find what removes the backlight PWM interference on a radio held close: **LIGHT
PWM** (25 kHz, 5 kHz or 1 kHz) and **LIGHT DRIVE** (the backlight pin's output strength, the four HD0 and
HD combinations, showing the one on the pin when opened). Nothing is saved: on power-up it all goes back.
They only matter with the light below 100%. [Section 23](reverse-engineering.md#23-the-screen-backlight-by-pwm-v60-diagnostic).

## v65 — Oct 29 — the MORSE and APRS folders (replaced by v66 before being flashed)

`firmware/releases/BJ8300_BANK_v65.anc` (sha256 `2e297940…`). The owner asked for Morse and APRS because
they are standards: the radio can talk to any other, of any brand and firmware. Details in
[section 24](reverse-engineering.md#24-morse-and-aprs-v65) of the reverse engineering doc.

- **MORSE folder:** MORSE MESSAGE (up to 37 letters), MORSE SEND, MORSE SPEED (5 to 40 wpm) and MORSE
  TONE (400 to 1200 Hz). Morse goes out in FM through the tone generator, like the roger.
- **APRS folder:** APRS CALLSIGN, APRS SSID, APRS TO (the addressee; empty sends a status), APRS MESSAGE,
  APRS SEND, APRS PATH (WIDE1-1, WIDE1-1,WIDE2-1 or none) and APRS RX. Sending is APRS's AX.25 in Bell 202
  AFSK (1200/2200 Hz) through the tone generator, each bit timed from TIMER1; receiving uses the chip's FSK
  modem in raw capture, and the decoding (NRZI, destuffing, FCS) is ours.
- **Sending through the stock TX:** SEND only arms; a hook on the PTT press keys up like the PTT (the menu
  closes, as with the PTT in the menu) and another at the end of TX plays the message in the roger's
  place. PTT or any key stop the Morse midway.
- **The text editor goes to 37 characters** (the most its RAM holds), shows what does not fit one line on
  two, and the 0 key got a space on the first press and `- / = + @`.
- Morse, the packet, the AFSK and the decoder were checked on the PC against independent implementations
  (`tests/teste_mensagem.py`). Still to be proven on the radio: receiving through the chip's modem (APRS's
  space is 2200 Hz and the modem is 1200/1800) and the AFSK on a real receiver.
- `pilha.py` treats our code's jump to another routine like the stock one (V2.9T gives the same numbers
  with it).

## V2.9T — Oct 29 — the MIC folder, CALIBRATION, screen brightness and who is receiving in the menu ✅

v64 became **V2.9T**: `firmware/releases/BJ8300_BANK_v2.9T.anc` (sha256 `f782e4a6…`, the same file;
v64 already came out named V2.9T). Tested on the radio: "it worked perfectly, what we needed". It is
V2.8T with the MIC folder (COMPRESSOR, MIC AGC and MIC GAIN, which left TX), the CALIBRATION folder
with CRYSTAL FINE, BRIGHTNESS in DISPLAY, who is receiving in an amber box on the top bar with the menu
open (without the old block over the menu) and the CHIRP driver under Bajeton
(`bj8300_v2.9TEMPRA.py`).

Published in the [V2.9T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.9T), together with the CHIRP module, the flasher and the cable
driver. The README points to it, shows the 15 folders and the new screens (who is receiving, the MIC
folder and CRYSTAL FINE) and keeps V2.8T among the earlier ones.

## CHIRP driver — Oct 29 — the V2.9T name, under Bajeton, and the new settings

- The module became `chirp/bj8300_v2.9TEMPRA.py`, and the model in CHIRP, `Bajeton →
  BJ8300_v2.9TEMPRA`: the owner asked for it to show up in the Bajeton list, not in Baojie's.
  `MODEL_COMPAT` takes images saved as Baojie (from v1.0T to `BJ8300_v2.8TEMPRA`) and as Bajeton, and
  all of them open in this one.
- In **BJ8300_v2.9TEMPRA Specific**, after Mic Gain: **Compressor** (`0x9035`), **Mic AGC**
  (`0x9036`), **Crystal fine** (`0x9037..0x9038`, in Hz, from −2000 to +2000 in steps of 10) and
  **Brightness** (`0x9039`). What the factory reset leaves in those bytes (197, 181, `0xC4C0` and 163)
  reads Off, On, 0 and 100%, as the firmware does.
- `teste_chirp_real` got `10v` to `10z` (the new settings) and `2c6` to `2c8` (the Baojie and Bajeton
  images).

## v64 — Oct 29 — the indicator goes away, redrawing the bar every time ✅ (it is V2.9T)

`firmware/releases/BJ8300_BANK_v64.anc` (sha256 `f782e4a6…`), named V2.9T. The diagnostic answered (the owner's photos,
menu open): idle, `E3 A0 F0 G0 28`; receiving, `● RX E4 A1 F1 G0 41`; after the other radio's PTT, `E3 A0 F0
G0 5x`. The counter kept moving, so the level reading is still called after the reception (about once a
second), and the state and the amplifier request go back to normal at once. The fault was the mark of what
the bar shows: v62 and v63 kept it in `b[0x7031]`, the meter level already drawn, and the firmware resets it
on its own (`b[0x7031] = 255` at `0x01E45A70`, which the loop calls at `0x01E46F52`). With the mark reset, the
indicator thought the bar was clear and did not redraw it. Now, in the menu, `b_sinal` redraws the bar on
every call, with no mark at all, as the diagnostic did on the radio; `b[0x7031]` belongs to the firmware
alone again.

The build passed ("tudo certo", with step 6's stack equal to stock) and is reproducible.

## Repository — Oct 29 — it builds on its own, and the end-of-reception diagnostic

- **Building without installing the compiler.** The owner asked that a layperson be able to build with
  everything at hand. The five executables of the JieLi 2.5.3 toolchain the build uses (37 MB of the
  install's 155 MB) went into `tools/jl-toolchain-2.5.3`, with `SHA256SUMS` and their origin in
  `LEIA-ME.md`; building with just them gives the same firmware, byte for byte. `build.sh` and
  `desmonta.sh` use them (or the folder in the `JL_TOOLCHAIN` variable), and the build checks their
  sha256 and Python before compiling. `compilar.bat`, at the root, builds with a double-click and says
  what is missing if Git or Python is not installed. A copy with only the repository's files, with no
  build folder and nothing in `C:\tools`, built v63 identically.
- **The stack in the build.** The scripts that measure the stack lived in old sessions' scratch
  folders; now they are `firmware/scripts/pilha_fabrica.py` and `pilha.py`, and the build runs them at
  the end (step 6: the three roots and the menus' worst get/set/exibe) and stops if any goes past
  stock. The stock disassembly (`build/app.dis`) is generated the first time.
- **This round's analysis scripts** went into `firmware/scripts`: `contexto.py` (who calls an address,
  with the arguments), `fluxo.py` (the paths inside a routine) and `escritas.py` (who reads or writes a
  RAM address, to be validated first on a known one).
- The README explains building step by step, for someone who has never built anything.

**End-of-reception diagnostic** (`firmware/releases/BJ8300_DIAG_RX.anc`, sha256 `7a81c174…`): with v63,
the amber indicator showed but still did not go away when the reception ended. With `-DDIAG_RX`
(`build.sh` takes `CFLAGS_EXTRA`), in the menu the bar shows, in place of the icons, the receive state
(E), the receive amplifier request (A), the flags `b[0x1536F]` (F) and `b[0x15368]` (G) and a counter
that moves on every `b_sinal` call (in `0x903A` of the settings, free by the validated scan), and
`b_sinal` redraws the bar on every call. Without the option, the firmware comes out as v63.

## v63 — Oct 29 — the indicator goes away when the reception ends, in amber, and the V2.9T name (tested: amber, but it still did not go away)

`firmware/releases/BJ8300_BANK_v63.anc` (sha256 `ddabab5a…`). The owner, with v62: "now it shows, but when
I let go of the other radio's PTT it does not go away ... to bring it back I have to touch the menu".

- **The indicator goes away.** v62 only looked at the receive state (`b[0x15367]` = 4), and in the menu
  it does not leave 4 when the carrier drops. From state 4 the loop's code reaches no write of the
  state: the return to waiting happens inside called routines. The mark of what the bar shows
  (`b[0x7031]`) is not to blame: a scan, validated first on the known reads of `0x706D`, only finds
  writes to it in the channel scan, the QT scan and the level reading itself. Now the indicator also
  requires the receive audio open: the receive amplifier request (`b[0x129D4]`, which `PEDE_AMPLI(5)`
  sets on entering reception, `0x01E47E1A`, before setting the state to 4, and `PEDE_AMPLI(6)` clears
  when the signal drops, `0x01E47A9E`, neither looking at the screen mode). It is the same audio you
  hear open and close. The preview got the byte on screens 57.
- **In amber**, at the owner's request: the letter and the text in a box like the receiving band on
  the main screen (dark amber background, amber badge with a dark letter and amber text), starting
  after `● RX`, which stays as it was.
- **The V2.9T name**, at the owner's request: `VERSION` shows `V2.9T`, and the CHIRP driver became
  `chirp/bj8300_v2.9TEMPRA.py` (model `Bajeton → BJ8300_v2.9TEMPRA`). Images saved under any old name,
  Baojie or Bajeton, open in it (`teste_chirp_real`: `2c` to `2c8`). The README and the GitHub release
  come once it is tested.

The build passed ("tudo certo"), the stack is stock's at the three roots and the build is reproducible.

## v62 — Oct 29 — the menu indicator for real, the backlight without PWM at 100% and when off, and CHIRP under Bajeton (tested: the indicator showed and did not go away)

`firmware/releases/BJ8300_BANK_v62.anc` (sha256 `baa4c988…`): v61 with three fixes, after the owner's
tests.

- **The menu's who-is-receiving indicator never showed** (v59): "that tag with the MDF name that sits
  on the bar in the menu when someone transmits ... is not showing, but that old-style channel
  message stopped appearing". v59 relied on the meter, but the signal loop only calls it in screen
  modes 0 and 3 (`0x01E46216`), and the end of a reception does not go through it at all. The preview
  faked the call the radio does not make, which is why it showed the indicator. Now it comes from the
  routine that reads the signal level (`0x01E46166`), which the loop calls every 50 passes in any
  screen mode: in the menu, a detour at its entry compares the receive state (4 = receiving) with what
  the bar shows and redraws it when they differ, and every bar drawn in the menu already shows who is
  receiving. The preview no longer calls the meter on those screens and uses the receive state.
- **The dimmed backlight's interference.** The owner, with v60: "when I leave 2 radios very close ...
  the Baofeng picks up noise ... and sometimes the Bajeton itself does, but rarely", and "when the
  light goes off the interference stops". Every PWM edge spreads a little RF, which a receiver right
  next to it hears. Now the PWM only exists with the backlight on below 100%: at 100%, the default,
  and with the backlight off, the pin leaves the channel and is a plain output again, exactly as
  stock, with no edges at all. The Brightness help in CHIRP warns about the interference.
- **CHIRP under Bajeton.** At the owner's request, the driver's vendor went from Baojie to Bajeton,
  the radio's brand, where CHIRP also lists the BJ7800. Images saved under Baojie, the V2.8T module's
  included, open in it through `MODEL_COMPAT` (`teste_chirp_real`: `2c6` and `2c7`). The README
  changes when the version is released: today it explains the V2.8T module, which is Baojie.

The build passed ("tudo certo", `4m` with 24 entry detours), the stack is stock's at the three roots
(the new detour reaches 388 B, within the signal loop's 620) and the build is reproducible.

## v61 — Oct 28 — BRIGHTNESS (replaced by v62 before being flashed)

`firmware/releases/BJ8300_BANK_v61.anc` (sha256 `19b9a190…`): v60 with the **BRIGHTNESS** item in the
DISPLAY folder, in place of the diagnostic's fixed level: 100%, 60%, 35%, 20% and 10%, spaced for the
eye and with no 0%, so the screen is never unreadable. 100% is the default, the stock brightness. The
level lives in `0x9039` of the settings (`b[0x14BE5]`), free like v59's; the factory RESET leaves 163
there, which counts as 100%. It takes effect at boot, on the item's set (the backlight is on in the
menu, so it changes at once) and when the settings change outside the menu. The CHIRP driver got
Brightness, right after Crystal fine (`teste_chirp_real`: `10y` and `10z`), and the preview, screen 58.

**The proof of the free bytes, redone.** v59's scan saying nothing reads or writes `0x9035` to `0x9038`
was looking at the wrong address: the offset was added by hand (`0x14680` + 2401 = `0x14FE1`; the right
one is + 1377, `0x14BE1`). The code was right, only the proof did not hold. Redone by script for
`0x9035` to `0x9039` (the constant, the offset from `0x14680`, halfword and word), it finds nothing, and
the same scan finds the four real uses of the neighbouring NOISE REDUCTION byte (`0x14BDE`), which shows
it works.

The build passed ("tudo certo"), the stack is stock's at the three roots and the build is reproducible.

## v60 — Oct 28 — PWM backlight diagnostic, level fixed at 25% ✔️ tested

`firmware/releases/BJ8300_DIAG_LUZ25.anc` (sha256 `f914160a…`): it is v59 with the screen backlight driven
by PWM, at a fixed 25% level, with no menu item. The owner asked for a brightness setting; the PWM
comes from a timer the firmware does not use and reaches the backlight pin through one of the chip's
output channels, and what the disassembly cannot answer, only the radio can: whether the backlight
dims without flicker, whether the PWM hums in the RX or TX audio, and how it behaves with ABR, SAVE and
on the way back from flashing mode. If it works, a BRIGHTNESS item goes into the DISPLAY folder. What
was proven before building is in
[reverse engineering, section 23](reverse-engineering.md#23-the-screen-backlight-by-pwm-v60-diagnostic).

The build passed ("tudo certo", `4m` with 23 entry detours), the stack is stock's at the three roots
and the build is reproducible. Tested on the radio: "the light worked, it got dimmer and there was no
noise, not on the radio, not on TX, not on RX".

## v59 — Oct 28 — the MIC folder, CALIBRATION and the menu while receiving ✔️ tested

Three of the owner's requests in one version:

- **The menu while receiving.** With the menu open, on receive, the stock block of the side in focus
  showed up over the folder window: the old badge (C came out as B), the name and the channel number.
  It was stock's whole screen, which the signal loop calls on receive; its hook and the side-in-focus
  one handed the drawing back to stock outside the main screen. In the menu they no longer draw.
  Instead, as the owner suggested, the top bar shows who is receiving: `● RX`, the letter's badge (A,
  B or C) and the name, frequency or channel number, as that side's MDF asks, in place of the icons,
  which come back when the signal goes. The menu does not close on receive, and only the side in focus
  keeps receiving, as in stock: entering the menu disarms dual watch, which only arms on the main
  screen, because its trip to the other side swaps the "current" channel, which is what the menu items
  read and write.
- **The MIC folder:** COMPRESSOR (OFF, LOW, MID and HIGH), MIC AGC (ON and OFF) and MIC GAIN, which
  leaves TX. The radio chip is a BK4819, now with proof: the table boot writes to register `0x09` is
  the UV-K5's. It has a compressor on the TX audio, which the firmware leaves set to 2:1 and off, and
  the microphone AGC on. LOW, MID and HIGH compress 1.33:1, 2:1 and 4:1.
- **The CALIBRATION folder**, with CRYSTAL FINE: the crystal's fine adjustment, −2000 to +2000 Hz at
  435.5 MHz, in 10 Hz steps, added to the factory calibration, which on the test radio is zero (index
  8, no fine value). It is proportional to the frequency, as a crystal error is: +120 Hz at 435.5 MHz
  is +40 Hz at 145 MHz. At 0, the factory one stays exactly as it is. The limit is 4.6 ppm, which at
  520 MHz is 2.4 kHz, inside the channel; the stock coarse range is ±4 ppm. Typed digits do not move
  it, only the arrows.
- **A one-item folder:** EXIT while editing would close the whole menu, as in a one-item quick menu;
  a new detour (`0x01E4D53C`) takes it back to the folder's list. The menu now has 15 folders.
- The three settings live in free bytes of the settings block (`0x9035` to `0x9038`), and what the
  stock RESET leaves there counts as OFF, ON and 0.
- **The CHIRP driver** got Compressor, Mic AGC and Crystal fine (Hz at 435.5 MHz), right after Mic
  Gain; `teste_chirp_real` got `10v` to `10x`.
- **The preview** finds folders and items by name (the numbers changed with the new folders), draws
  the menu's meter like `b_medidor` (the bar only) and got screens 53 to 57d.

The build passed ("tudo certo", with `3b` accepting the one-item folder and `4t` checking the new
detour), the stack is stock's at the three roots, the new get, set and exibe stay at up to 320 B, and
the sha256 is `d0b9ff28…`. `VERSION` still shows `V2.8T`. Tested on the radio (with v60, which contains it): "I tested
the mic and the crystal and everything worked". Details in
[reverse engineering, section 22](reverse-engineering.md#22-the-mic-folder-crystal-fine-and-the-menu-while-receiving-v59).

## V2.8T — Oct 27 — the menu in folders, with the 3rd item's card whole ✅

v58 became **V2.8T**: `firmware/releases/BJ8300_BANK_v2.8T.anc` (sha256 `11efdc26…`). Tested on the radio: "it worked
here". It is V2.7T with the amber background of the 3rd item in every folder, and in the radio menu,
whole; the `VERSION` menu shows `V2.8T` (`0x01E5FD10`). The owner asked for the new name after the
test, which is why the v58 flashed on the radio still showed `V2.7T`: apart from that text, the
firmware is the same.

Published in the [V2.8T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.8T), together with the CHIRP module, the flasher
and the cable driver. The README points to it, describes the fix in the box at the top and keeps
V2.7T among the earlier ones, with the flaw; the screens of the items and of the radio menu had
already been redone with the card whole.

## CHIRP driver — Oct 27 — the V2.8T name

- The module became `chirp/bj8300_v2.8TEMPRA.py`, and the model in CHIRP, `Baojie →
  BJ8300_v2.8TEMPRA`. `MODEL_COMPAT` got `BJ8300_v2.7TEMPRA`, and an image saved under any of the
  five old names opens in this one. `teste_chirp_real` got `2c5`.
- Apart from the name, nothing changed: V2.8T only fixes how the menu is drawn.

## v58 — Oct 27 — the 3rd item's card whole again ✅ (it is V2.8T)

The owner, using V2.7T: "always on the third item of every menu the amber background is cut in
half", in any folder and in the radio menu too. The folder window is drawn in bands of 32 lines from
y 16 (16, 48, 80, 112), and each list line was only drawn in the band its top (y − 2 to y + 12) falls
in. The cursor card also covers the value line, down to y + 23: on the 3rd item it runs from y 63 to
87 and crosses the y 80 boundary, and the lower band did not paint what lies past it, the bottom half
of the value line. In the other positions the card fits in one band, or the lower band already drew
the line (the 4th item); with the list scrolled, the cursor sits on the 5th line. Now the cursor line
is drawn in every band its card touches. The owner confirmed the design: the amber background
covering the item and the "L" value, when there is one, groups the selection.

The preview missed it because it drew in bands from 0 (0, 32, 64, 96): there the cut fell on the 2nd
item (y 64), and went unnoticed in screens 43 and 45 and in the two README images taken from them.
The preview now splits the menu into the firmware's own bands (the folder window from 16; outside it
the summary, the title and each row separately) and got screens 47b and 51b, with the cursor on the
3rd item. The README images of the items and of the radio menu were redone.

Tested on the radio: "it worked here". The build passed ("tudo certo"), the stack is stock's at the
three roots, the menus stay at 640 B, and the sha256 is `301a399b…`.

## V2.7T — Oct 26 — the menu in folders ✅

v57 became **V2.7T**: `firmware/releases/BJ8300_BANK_v2.7T.anc` (sha256 `93bf62bb…`). v56, which
already carried everything from v52 to v55, was tested on the radio ("it worked", except for the
empty CHANNEL group), and v57 is v56 with that fix. The `VERSION` menu shows `V2.7T` (`0x01E5FD10`)
since v52: the owner asked for the new name together with the fixes.

Published in the [V2.7T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.7T), together with the CHIRP module, the flasher
and the cable driver. The README got, as a highlight, the menu-in-folders section, with three
screens from the preview (choosing the group, a group's items with the value in the "L" and the
radio menu) and the table of the 13 groups; the two menu screens it already had (the list and
TX-A/B/C) were redone in the folder window, so the old menu no longer shows.

One unproven report: in the v56 test, a text in the old style showed up once in the title and was
gone at once. It was not found in the disassembly; the owner will say if it comes back.

## CHIRP driver — Oct 26 — the V2.7T name

- The module became `chirp/bj8300_v2.7TEMPRA.py`, and the model in CHIRP, `Baojie →
  BJ8300_v2.7TEMPRA`. `MODEL_COMPAT` got `BJ8300_v2.6TEMPRA`, and an image saved under any of the
  four old names opens in this one. `teste_chirp_real` got `2c4`.
- The help for the chosen bank names `BANKS > NAME` and `BANKS > CHANNEL`, the new names in the
  menu, and the texts name V2.7T (TX-A/B/C on C asks for "V2.6T or later").
- The CH-C field stays: the item left the radio's menu in v54, but C's channel is still where C
  starts in TRIPLE, and the cable writes it.

## v57 — Oct 26 — the CHANNEL group shows its items again ✅ (it is V2.7T)

The v56 test gave "it worked", except for group 3, CHANNEL, which showed no items while choosing the
group. While choosing the group there is no cursor (`FORA`, 255), and the scroll computation used
it: in CHANNEL, the only group with 7 items and so the only one that scrolls, the start of the list
went past its end and no line was drawn. Now the list only scrolls while choosing the item, and
while choosing the group it shows the first ones. The preview already showed screen 41 empty and it
got through, because only the screens that were meant to change were looked at: since then, every
screen that changed is looked at.

## v56 — Oct 26 — the bigger letters and the radio menu in the folder ✔️ tested: "it worked", except for the empty CHANNEL

The owner's two requests after seeing v55:

- **Bigger menu letters**, in the folder window and in the open item (the title and the options),
  without running into the scroll bar. It is the medium font with the middle row 2 px tall too (10
  in all: the bars of A, E, F, H, P and R come out like the top and bottom ones) and 1 px more
  between letters; what does not fit falls back to the old medium (NOISE REDUCTION). The window
  became 6 lines of 12 px.
- **The radio menu** (FM, AM, SSB) in the same window. It is the same engine, with one of two stock
  tables (`0x01E61168` FM and AM, `0x01E6137C` SSB and CW, chosen at the entry `0x01E49000`) and the
  number of items the band has (`0x01E3DE36`: FM 2, AM 5, SSB and CW 6). It sits in a single
  folder, with `RADIO` and the band in the title and without the group dots; the memory item, whose
  title is built by a function (`0x01E3D20E`: `FM`, `AM` or `SSB` plus `MEMCH`), has no "L". Numbers
  count from 1, as in the main menu, and EXIT from the list goes back to the radio, as stock does.
- The stack: with the window's two texts at 28 B each, the interface reached 744 B, 4 above stock's
  740. They became 12 and 20 B, and it is back at 740.

## v55 — Oct 26 — the menu the way the owner drew it

After seeing the groups ("menu approved"), the owner changed how it is used:

- **The folder window inside the group too.** The items numbered; the one under the cursor on a
  card, with the OK arrow, and its value right below, in a green "L" the cursor does not select.
  Only the item under the cursor shows its value, and the action items (RESET, MEMCH, DELCH and the
  BANKS CHANNEL) have no "L". The value comes from the lines the engine already built
  (`0x01E487BC`): the one marked as saved (`02 10`) or, with no mark (the name, OFFSET, VERSION and
  BFO), the first one.
- **OK opens the item already editing** (stock OK); saving or cancelling goes back to the window,
  on the same item; EXIT goes back to the groups, on the group.
- **VERSION is read-only**: OK opens it without a cursor, OK and the digits do nothing while it is
  open, and only EXIT leaves.
- **BANK and the BANKS CHANNEL tick several**: each OK saves and editing goes on; EXIT leaves. A
  detour right after the set (`0x01E49A86`) clears the reception state, as stock does after
  changing a setting, and goes on to the redraw without closing the edit.
- **Scrolling.** With more lines than the window, the list scrolls so the cursor and the value stay
  in view; the up and down arrows only show when there is something to scroll, and between them
  there is a thin line with the position bar, thicker than it. The group dots stay.
- DELCH still deletes one channel at a time.

## v54 — Oct 26 — without the CH-C item

The owner's request: since v49 C is a side with a VFO, like A and B, and the item that chose its
channel no longer made sense. Without it, an empty C channel (deleted, or never chosen) would leave
C out of reach of the A/B key; now, in TRIPLE, the key always reaches C: with its channel empty it
goes to the next one that exists (`canal_existe`, by channel number; stock's next channel counts
inside the zone in zone mode), and with no channel at all C goes on its VFO. The WATCH group was
left with TTR, TX-A/B/C and WATCH, and the menu with 55 items. C's channel stays in the WATCH record,
and CHIRP still writes it over the cable.

## v53 — Oct 26 — the menu groups (never flashed; went straight to v54)

The owner's request: group the items by subject, always in alphabetical order, in a way a layman
understands, and show when an item is a group.

- **13 groups**, each with its items in alphabetical order: AUDIO, BANKS, CHANNEL, DISPLAY, DTMF,
  KEYS, MEMORY, REPEATER, SCAN, SYSTEM, TONES, TX and WATCH (the table is in the README). BANK NAME
  and BANK CH became NAME and CHANNEL, inside BANKS.
- **Two levels on the same engine.** The menu table, now with 80 slots, holds the groups and then
  each group's items; entering a group puts its table in the menu state (`0x14BF4`), and going back
  puts the groups' one. Each group is a list item with no get or set, with its items' names as the
  options. The hooks sit at the menu entry (`0x01E4CBB2`, which reopens in the group it was left
  from), at OK (`0x01E4C924`), at the digits (`0x01E4B9FA`, counting from 1, as the screen shows) and
  at EXIT outside editing (`0x01E4D54A`, which goes back to the groups).
- **The folder window**, in amber, when choosing the group: the folder, the group's number and name
  in the title bar, its items in the body and a dot per group at the bottom. Inside the group, the
  item's title got the `G-k` chip (group and item).
- The map is in [reverse engineering, section 21](reverse-engineering.md#21-the-menu-in-folders-v53-to-v57)
  and in [the screen map, section 15](screen-map.md#15-the-menu-folder-window-v53-to-v57).

## v52 — Oct 26 — the name coming from CHIRP, the editor in capitals only and the voltage on 0

The owner's three requests after V2.6T:

- **A name written by CHIRP opened with `??` at the end** (the editor showed `SBST RADIO??`, 12/12).
  The name is always 12 B in memory; the radio fills what is left with 0 (`0x01E3C7BE`) and CHIRP
  with `0xFF`. The display stops at the first of the two, but the CH-NAME get (`0x01E3C732`) measured
  the name with the ROM strlen (`0x021127C0`, called at `0x01E3C784`), which only stops at 0, and
  opened the editor with the `0xFF`s as letters. The get's two ROM calls (the strlen and the copy,
  `0x01E3C792`) now go through `nome_tamanho` and `nome_para_editor`: the letters up to the first 0
  or `0xFF`, and zeros to the end of the buffer, which stock's `%15s` and the letter insertion
  (`0x01E49664`) count on. BANK NAME, the only other name editor in the firmware (the whole app was
  searched), uses the same count.
- **The name editor with capitals and digits only**, opening in `ABC`. The `#` key cycled `abc` →
  `ABC` → `123`; the "r0 = 0" at `0x01E4A5AA` became "r0 = 1", and the cycle is now `ABC` ↔ `123`.
  Both editors open in `ABC`.
- **Holding 0** (key action 33, `0x01E4CE96`) showed stock's voltage box, the old-style `VOLTAGE`.
  Its send (`0x01E4CF1C`) goes through `gancho_tensao_tecla`, which draws the start-up card over the
  screen; then the firmware waits 1 s and redraws everything, as before. The ` VOLTAGE` text left the
  translated texts, since only that action used it.
- `VERSION` now shows `V2.7T`.

## V2.6T — Oct 26 — three frequencies at once ✅

v51 became **V2.6T**, the third stable version: `firmware/releases/BJ8300_BANK_v2.6T.anc` (sha256
`9ef7cf3e…`). Tested on the radio: "now everything worked". The `VERSION` menu shows `V2.6T`
(`0x01E5FD10`). V2.5T was never released (below): the v50 test showed TX on C without C in focus,
and the fix came out under the new name.

Published in the [V2.6T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.6T), together with the CHIRP module, the flasher
and the cable driver. The README got the TRIPLE section, with six screens from the preview (A
receiving, C receiving through the watch, C in focus, C on a VFO, TX on C and the TX-A/B/C menu),
and what changed since V0.12 now covers WATCH, side C, TX-A/B/C, MIC GAIN, the light in the spectrum
and TTR.

In use, the owner found v49's screen and commands a bit slower than on v45 (the three-side screen
and the drawing when reception starts), but acceptable. From the code, the drawing and reception
paths are the same as v45's; what weighs more is the A/B key going to C or coming back from it,
which since v49 writes the VFO sector, B's VFO record and the settings. To be watched in daily use.

## CHIRP driver — Oct 26 — the V2.6T name

- The module became `chirp/bj8300_v2.6TEMPRA.py`, and the model in CHIRP, `Baojie →
  BJ8300_v2.6TEMPRA`. `bj8300_v2.5TEMPRA.py` only existed in the repository (V2.5T was never
  released), but an image saved with it opens in this one too: `MODEL_COMPAT` registers the three
  old names. `teste_chirp_real` got `2c3`.
- The TX-A/B/C help text and the warning for a radio without the banks firmware name V2.6T.

## v51 — Oct 26 — the third in focus while PTT is pressed ✅ (it is V2.6T)

Tested on the radio: "now everything worked". The v50 test showed that, with TX-A/B/C on C, TX went
out on C's frequency, but C did not come into focus as A and B do. Now it does, still writing
nothing:

- **On PTT press**, for the third, `gancho_tx_abc` brings side B into focus with the stock swap
  (`0x01E40E52(0)`, the same as TX-A/B's), if A was in focus, and sets `b[0x15384]`: bit 7 is the
  third, bit 5 says the swap was ours.
- **At TX start**, after the disarm, `gancho_tx_desarma` puts the third in side B's current slot and
  decodes it without inverting the side, as the channel loader does with the side in focus; puts its
  power on side B and rebuilds side B's screen record with its data (`0x01E39128`: frequencies,
  tones, power and the name through the current channel). It sets bit 6 and keeps B's power in bits
  0..3. Side B's slots (the mode, the channel and the shadow) stay as they were.
- **The screen** shows what PTT put on side B: with bit 6, `watch_tela()` inverts `c_no_b` (B's card
  gets the third's letter and MDF) and gives, in bits 16..30, its channel for the card; and
  `terceira()` becomes the one that left side B, read from its slots (the VFO through the shadow of
  the side in focus, `0x15EA4`). The card shows the third transmitting, with the red meter, as A and
  B. v50's red strip is gone.
- **On the way back** (end of TX and refused TX), `gancho_tx_volta` clears the flag, gives the power
  back, brings B's shadow back to the current slot (`0x01E3FD9E`) and B's screen record, and goes back
  to A with the stock swap if that is what took it out of focus.
- The round-robin and TX read the third through the same routine (`le_terceira`); only the
  round-robin decodes with the side inverted.
- The build passed ("tudo certo"), the stack is the stock one at all three roots (`gancho_tx_abc`,
  which now does the swap, reaches 504 bytes at its site), the menus' deepest point is 640 bytes, and
  the preview's 43 screens come out the same; the TX on C one (39c) shows C on the card.

## V2.5T — Oct 26 — ❌ never released, superseded by V2.6T

v50 would have been V2.5T: it was committed under that name (`firmware/releases/BJ8300_BANK_v2.5T.anc`)
and the README already pointed to the release, but the release waited for the radio test. The test
showed that TX on C did not bring C into focus; the fix (v51) came out as V2.6T, and V2.5T's `.anc`
left `firmware/releases/`.

## v50 — Oct 26 — TX-A/B/C and the C label in the menu ✔️ tested: TX went out on C, without C in focus

The owner's two requests after using v49.

- **TX-A/B/C.** The stock TX-A/B (item 44; `b[0x14B7F]`, `0x9013` of the settings: 0 OFF, 1 A, 2 B)
  picks the side PTT transmits on, and only works with the watch on (TDR/TTR). On PTT press
  (`0x01E43E8A`), if the chosen side is not in focus, the firmware swaps the sides (`0x01E40E52(0)`,
  which saves nothing) and sets `b[0x15384] = 1`. At the end of TX (`0x01E473DC`) and on a refused
  TX (`0x01E411A6`), with the flag set, it swaps back. The item's get and set only copy the byte,
  and nothing else reads it (base + offset trace over the whole disassembly). The item gets C,
  becomes **TX-A/B/C** (four options, new title) and keeps the same byte.
- **TX on the third, in RAM only.** The letter on neither side (C, or B when C is on side B) is the
  third. Taking it to side B on every PTT, as the A/B key does, would write two sectors on the way
  and two on the way back. So TX comes out of it the way the round-robin listens to it:
  - the TX-A/B read on PTT press (`0x01E43F92`, "r0 = 1279; r0 = b[r4+r0]") becomes
    `call gancho_tx_abc` + nop, which returns to the stock code the side (1 A, 2 B) or 0 and, for
    the third, sets bit 7 of `b[0x15384]`;
  - TX start (`0x01E41022`) disarms dual watch (`0x01E3FDE4`, at `0x01E410EA`) and only then reads
    the decoded TX frequency (`b[0x15341]`, written by the decoder `0x01E38DE6`). There,
    `gancho_tx_desarma` puts the third in the current slot and its power on the side in focus,
    because TX takes the power from `b[0x15E30 + side in focus]` (`0x01E475A2`). Each channel's or
    VFO's power is the low nibble of byte 14 of the raw channel or byte 16 of the VFO
    (`0x01E3A6D0`, `0x01E3A682`). The side's own is kept in the flag;
  - both swap-backs (`0x01E411AE` and `0x01E473EE`) go through `gancho_tx_volta`: with the third in
    the current slot, they give the power back, bring the side in focus back to the current slot
    (`0x01E3FD9E`) and redraw the screen; without the flag, the stock swap-back. The firmware clears
    the flag right after them, and so does boot (`0x01E56B3A`).
- **Who wins.** Outside TRIPLE, C does nothing (it acts as OFF). If PTT already swapped sides before
  TX-A/B (the flag already set), that wins, as in the stock firmware.
- **On screen**, TX on the third left the card of the side in focus as it was and painted the
  third's strip red; the top bar showed TX. On the radio the strip did not turn red, and the owner
  asked for C in focus, as A and B do: v51 redid it that way.
- **The label of the summary at the top of the menu and QT scan** showed B with C in focus: the
  summary drew the side's letter (`'A' + side`), not the one from `LETRA()`, which the card and the
  strips already use.
- The build passed ("tudo certo", with `4r` checking the four new sites), the stack is the stock
  one at all three roots, the menus' deepest point went from 636 to 644 bytes (below the stock
  740), and the preview's 43 screens come out the same, plus two new ones (TX on C and the TX-A/B/C
  menu with C in focus).

## CHIRP driver — Oct 26 — Mic Gain, TX-A/B/C and the V2.5T name

- **The module named after the version.** `bj8300_v2.0TEMPRA.py` became
  `chirp/bj8300_v2.5TEMPRA.py`, and the model in CHIRP, `Baojie → BJ8300_v2.5TEMPRA`.
  `directory.MODEL_COMPAT` registers both old names (`BJ8300_v1.0TEMPRA` and `BJ8300_v2.0TEMPRA`),
  and the images saved with them open in this one. `teste_chirp_real` got `2c2` (the image with
  V2.0T's name).
- **Mic Gain** in BJ8300_v2.5TEMPRA Specific, right after Noise reduction: HIGH, MID and LOW, at byte
  `0x9033`, the same as the radio's MIC GAIN item. A value out of range shows as HIGH, as the
  firmware reads it. Tests 10p to 10r of `teste_chirp_real`. The help text gives the values (31, 25
  and 19), not a dB scale, which comes from the datasheet of a chip the firmware does not prove.
- **TX-A/B/C** (firmware v50) in VFO A/B/C Channel, right after TTR, which it works with: the base
  TX-A/B (`0x9013`, 2 bits) with C. Tests 10s to 10u.

## CHIRP driver — Oct 26 — VFO A/B/C Channel, VFO C, NR and VFO A's Voice Privacy

- **Settings in another order, at the owner's request.** VFO A/B Channel became **VFO A/B/C
  Channel** and, with FM/AM/SSB Modulation, moved out of BJ8300_v2.0TEMPRA Specific to the top of
  the tree. WATCH and **TTR** (TDR, which left Specific) come first. The three MDFs each sit in their
  side's block, always 2nd and with the same name (`Memory Display Format A (MDF-A)`…), and left
  Basic Settings. The Watch group is gone.
- **VFO C (firmware v49).** The VFO C Channel block has the same fields as A and B (Frequency,
  Tuning Step, TX Power, Bandwidth, the tones, Voice Privacy, Offset, Offset Direction, S-CODE,
  Scramble and RX Modulation), plus Work Mode, MDF-C and CH-C. The VFO format is the base driver's
  own (its `struct vfo`), read over the new block of the `.img`.
- **In the `.img`, the VFO C block (128 bytes, two cable blocks) goes after the WATCH one.** The
  download reads it from `0xD3000`. Without it, VFO C shows B's, which is how the radio starts C, and
  the first change creates the block. The upload only writes it when C's VFO changes and reads it
  back; with firmware v46 to v48, it warns that it needs v49.
- **With C on side B in the radio,** its mode and VFO are in B's slots, and the block keeps B's. VFO
  C shows C's and VFO B shows the saved B, both read only, and the upload leaves the block alone.
- **Noise reduction read from the right byte.** The base driver reads it at `0x9031`, a byte the
  BJ-8300 does not use, and CHIRP showed it off with NR on. The cable builds the `0x9000` block from
  RAM, and the NOISE REDUCTION item keeps it at `b[0x14BDE]`, which lands at `0x9032`. The other 30
  menu items in the block were checked: all are where the base driver puts them.
- **VFO A's Voice Privacy written.** In the base driver it is a setting with no callback, and its
  `set_settings` only writes MemSettings and callbacks: the value never reached the radio (B's is a
  MemSetting). Proven by running the base driver: with ENCRY2 applied, the field stays at 0.
- New tests: in `teste_chirp_real`, 10c to 10c6 (the tree and NR) and 10k to 10o (VFO C, the mode,
  C on side B and Voice Privacy); in `teste_clonagem`, 7 to 7f (the cable, with v49's window and
  v46-v48's).

## v49 — Oct 26 — VFO C, the light on in the spectrum and MIC GAIN ✔️ tested

Tested on the radio; with the fixes of v50 and v51, it is V2.6T. At the owner's request, C now
has the same options as A and B. Up to v48 it was only a memory channel (CH-C); since v49 it is a
side like the others: mode (VFO or channel), a 32-byte VFO and a channel.

- **Where it lives.** C's mode, and the saved B's, are in byte 9 of the WATCH record, which was
  reserved and written as 0 (channel, as up to v48). The VFOs are in sector `0xD3000` (`struct
  vfc`, "VFC1", 70 bytes: C's and the saved B's), in the format of each side's VFO record. They stay
  out of the WATCH record because screen B reads that one on every draw, and 64 more bytes on the
  stack of whoever reads it would go past the stock stack.
- **The A/B key, from B to C,** saves B's mode, channel and VFO and puts C's in side B's slots: B's
  nibble at `0x14B86`, the side's channel at `h[0x15E10]` and B's VFO record (`0x14E62`, through the
  current VFO and `0x01E3A4FE(1)`, which writes the `0x8000` log). Then it rebuilds both sides with
  the VFO/MR key's routine (`0x01E3A812`) and saves the settings (`0x01E3AB36`). From C to A, it does
  the reverse and the stock swap. While C is on side B, everything that touches it (VFO/MR, arrows,
  number entry, STEP, TXP, tones…) is the stock firmware touching C. Up to v48 it was the arrow
  path, which only worked with B and C on channels.
- **TRIPLE's round-robin**, with C on VFO, puts C's 32 VFO bytes in the current VFO (`0x15E80`), as
  the stock loader does (`0x01E3A5E8` also copies only the record's 32 bytes). C's strip shows the
  frequency with "VFO".
- **The screen light stays on in the spectrum.** The signal loop turns the light off when the ABR
  count (`h[0x14F80]`) reaches 0, through `0x01E394D6(0)` at `0x01E46578`, the only place that
  turns it off. The hook only passes that call on outside mode 20. Nothing is saved: on leaving the
  spectrum, or on powering the radio back on (it never starts in mode 20; only the key entry writes
  it, `0x01E4CF7E`), ABR applies again.
- **The cable also writes the VFO sector:** the window goes up to `0xD3FFF`.
- **MIC GAIN**, requested by the owner after hearing the microphone gain changed over the cable
  (calibration byte `0xF210` from 30 to 18 and to 31: "it changed a lot"). A new item right after
  NOISE REDUCTION, with HIGH, MID and LOW, which put 31, 25 and 19 in the gain the firmware writes
  to register `0x7D` on every transmission. The level lives at `0x9033` of the settings block, a
  byte the firmware does not use. It applies at boot (after the calibration copy, which stays
  intact in the chip), in the menu, and also on the reset to factory settings and on a CHIRP upload:
  `gancho_ajustes` sits in the settings save of those two paths (a call at `0x01E4845A` and a
  `goto` at `0x01E43A50`). Details in [section 19](reverse-engineering.md#19-microphone-gain-and-mic-gain-v49)
  of the reverse engineering notes.
- The build passed ("tudo certo"), the stack is the stock one at all three roots, the menus' deepest
  point went from 628 to 636 bytes (below the stock 740) and the preview's 85 screens come out the
  same, plus a new one (C on VFO).

## v48 — Oct 26 — TTR instead of TDR ⏳ superseded by v49, never flashed

At the owner's request, the TDR menu item became **TTR** (Transmitter Triple Receiver), because in
TRIPLE the watch is triple. The "TDR" string is unique in `app.bin` (`0x01E5A782`). Item 7 of the
menu table and the other stock item list (`0x01E5E697`) point to it, and both now say TTR.

## v47 — Oct 26 — the new DTMF box and the end stamp ⏳ superseded by v49, never flashed

- **Screen B's DTMF box had never shown, from v38 to v46.** `gancho_dtmf` asked whether the two-VFO
  screen was active, and the routine that answers (`0x01E3B1A2`) returns 0 with the screen mode
  above 5 (`0x01E3B1B4`). The # key (case 24 of the actions `tbh`, `0x01E4BE28`) writes 7 to the
  mode (`0x01E4CD06`) before opening the box. So the stock one always came up, with its Chinese
  title turned to garbage since v37. Now the hook draws when the mode is 7.
- **The paths, proven in the disassembly.** `0x01E4DA88` is only reached by case 24 (in modes 0 and
  8; 8 is the cable session) and by the radio's frequency entry (only in mode 2, which keeps the
  stock send). `0x01E4A93C` is only reached by mode 7's case. The preview gained DTMF in SINGLE and
  in TRIPLE.
- **The end stamp.** v46 did not flash over v45 (below). `build.sh` links twice and writes the CRC16
  of the code at the end of the image into `carimbo_fim`, inside `app.bin`. So any change at the end
  also changes `app.bin`'s CRC, and the loader writes it. `conferir.py` checks it (`2i`).

## CHIRP driver — Oct 26 — WATCH, CH-C and MDF-C

- **Settings → Watch**, with the radio's three menu items: WATCH (SINGLE, DUAL and TRIPLE), C's
  channel (CH-C, 1 to 960) and MDF-C (Name, Frequency and Channel, like MDF-A and MDF-B).
- **In the `.img`, the WATCH block (64 bytes) goes right after the banks.** The download reads it
  along with the banks, through the extended command. An image saved before gets the block erased,
  and uploading it leaves the radio's WATCH alone.
- **The upload writes the block only when it changes, and reads it back.** Firmware up to v45
  ignores writes outside the banks and acknowledges them anyway. In that case the upload ends with
  a warning that WATCH needs v46, after channels, settings and banks have been written.
- **What belongs to the radio comes from the radio.** Whether C is on side B, and the channel B
  had, the upload takes from the record in the radio at that moment, not from the image: an A/B
  press between the download and the upload is not undone. Only WATCH, CH-C and MDF-C come from
  the image.
- **With C in focus on the radio, CH-C is read only**, because the radio writes over it the channel
  C is on when it leaves side B.
- **SINGLE turns TDR off on upload**, the firmware's own rule.
- New tests: in `teste_chirp_real`, 10 to 10j (the record in the image and the Watch page); in
  `teste_clonagem`, 1h and 6 to 6h (the cable, against a simulated radio with v46's window and with
  the earlier one).

## v46 — Oct 26 — the cable writes the WATCH record ❌ the radio on v45 did not flash it

**The loader did not write it: in the flasher, 4 to 5% then a jump to 100%, and the radio came
back on v45.** It is the same as when v34 was flashed over itself (Oct 25). v46 only changed 1
byte of the code at the end of the image (`0x01E96124` on), which no CRC inside the image covers:
`app_area_head`'s only goes to the end of `app.bin`. All the CRCs came out the same as v45's, and
the loader only rewrites what has a new CRC (v30). Every version that flashed changed `app.bin`;
v27, which also only changed the end, was flashed over v28. v46 left `firmware/releases/`; from
v47 on, the end stamp solves it.

- **The cable write window includes the WATCH sector.** The extended write only accepted
  `0xC1000..0xD1FFF` (the header and the 16 banks), and the WATCH record sits right after it, at
  `0xD2000`: CHIRP had no way to write it. `gancho_cabo` now accepts up to `0xD2FFF`, one sector
  more in the same comparison (compiled, `if (r1 > 17)`).
- **Outside the window, nothing changes:** the block is ignored and the ACK goes out anyway,
  because the stock handler sends it, after the hook. That is why the driver reads the block back
  after writing it.
- Otherwise v46 is v45: the image is the same size, the stack is the stock one at all three roots,
  and the preview's 78 screens come out the same.

## v45 — Oct 26 — the screen follows the A/B key to C ✔️ tested

Tested on the radio: "it's fine now". Testing v44 showed that, in TRIPLE, the second A/B press in a
row left B on the screen. Inside, C was already on side B: changing the channel brought it up in
focus, on the channel after its own, and it worked.

- **The cause.** The arrow path (`0x01E40B9E`), which puts C on side B, loads the channel and does
  not redraw. Its callers redraw: the arrow (`0x01E453E0`), number entry (`0x01E4DDD0` →
  `0x01E41486`, both sides) and the return to the main screen (`0x01E4BDBE`, right after
  `0x01E40B9E(0, 1)`, calls `0x01E3C290`). The stock side swap (`0x01E40E52`) ends in the same
  `0x01E3C290` (`0x01E40EF4`), which is why going back to A showed up.
- **The fix.** After putting C on side B, `gancho_ab` calls `0x01E3C290`, which clears and redraws
  the bar and the whole screen (`0x01E3C132(0)`). It is the full redraw and not the two sides,
  because in TRIPLE having C in focus changes the layout: the card moves down to y 59 and B becomes
  a strip at 38. The same goes for the rare path where B goes back to side B after the key moved
  from A to B.
- **Why only the screen.** In v44 the key already took C to side B, changed its channel and went
  back to A with B in place. What was missing was the drawing.

## v44 — Oct 26 — C as one more side ✔️ tested, the screen did not follow the A/B key

Testing v43 showed the round-robin listening to all three frequencies, and the owner asked for
three things. The A/B key had to reach C, and C had to work "exactly like" A and B. MDF-C had to
come right after MDF-A and MDF-B. And all three had to get the same listening time.

- **The A/B key goes A → B → C → A.** The key is code 18 with no digits: case 18 of the actions
  `tbh` (`0x01E4BE28`) goes to `0x01E4CC10` and `0x01E4D44A`, which sets `r0 = 1` and calls the
  stock side swap (`0x01E40E52`) at `0x01E4D44C`. That call goes through `gancho_ab`:
  - A → B: the stock swap;
  - B → C: saves B's channel and puts C's on side B through the arrow path (`0x01E40B9E(0, 1)`:
    loads the channel through `0x01E3A650` and writes the side's channel and the flash log through
    `0x01E3A42A`). So C transmits, changes channel with the arrows and with number entry, and is
    still there after power-off;
  - C → A: saves the channel C ended on (CH-C takes that value), gives side B back to B and does
    the stock swap.

  Only with B on a channel: with B on a VFO, the key stays on A and B. Changing CH-C with C in
  focus loads the new channel into it.
- **The same time for all three.** In v43 the trip to the other side alternated between B and C,
  and the cycle was A, B, A, C: the side in focus got half the time. Now the hook sits on the way
  back (`0x01E481CC`, the call to `0x01E3FD9E` right after `b[0x15378] = 0`). Coming back from the
  other side, dual watch goes to the third one instead of returning to the side in focus, and only
  on the next return does the stock code restore it. The cycle becomes A → B → C → A, each with the
  firmware's same 50 ticks. With C in focus, the third one is B.
- **MDF-C right after MDF-B.** The build gained items that go after a stock item (`ITENS_DEPOIS` in
  `montar.py`). WATCH and CH-C stay before BANK.
- **The screen with C in focus:** A and B as strips on top and C's card below (y 59). Each one has
  its letter and its place: the card at 18, 39 or 59, by letter, and the strips 20 apart, from 18
  above the card and from 88 below.
- **The WATCH record gained B's channel and whether C is on side B** (14 bytes). v43's 10-byte
  record is no longer valid, and the radio goes back to DUAL: after flashing, WATCH, CH-C and MDF-C
  have to be set again.
- **The WATCH and TRIPLE code moved to the free range** (`.livre.bancos`), because the area at the
  end of the image (`.text`, 3260 bytes) had overflowed by 24. It now holds 2248.

## v43 — Oct 26 — TRIPLE: C watched by dual watch ✔️ tested

Tested on the radio: "it listened to all 3 frequencies". The two problems from the test (the A/B
key did not reach C, and MDF-C out of sequence) and the request for equal time went into v44.

- **TRIPLE:** C is a memory channel, picked in the new **CH-C** item (1 to 960, like BANK CH; an
  empty channel shows ` -`), and shown as **MDF-C** asks: name, frequency or number, with MDF-A's
  options.
- **The screen:** the side in focus on the usual card, and the other two as 19 px strips, each with
  its letter, its text and its channel. While receiving, the strip turns dark amber with amber
  text, like the RX chip.
- **The round-robin** sat on dual watch's trip to the other side (`0x01E4826E`, the call to the
  decoder `0x01E3900A`): once B, once C, with C's raw channel (20 B) read from memory the way the
  stock channel loader reads it. Its state lives at `b[0x14BD0]`, which nothing in the firmware
  reads or writes outside the settings block copies.
- **The WATCH record in a sector of its own**, `0xD2000`, right after the 16 banks and outside the
  window the cable writes. `WTC1` magic and checksum, like the banks. With no valid record, DUAL.
  In v42 the value lived in the reserved byte of the banks header, which had no room for C's
  channel.
- **The menu table left the original's place** for the free range, in a 64-slot array: the
  original has 54, and WATCH, CH-C and MDF-C did not fit. The pointer at `0x01E4CBB2` goes from
  "r0 = 13368; r5 = r6 + r0" to "r5 = menu_tabela", in the same 6 bytes. The original stays intact.

## v42 — Oct 26 — WATCH: SINGLE and DUAL (not flashed; v43 includes it)

- **The WATCH item** (SINGLE, DUAL and TRIPLE), modelled on TDR, before BANK. The owner chose the
  name and the options.
- **SINGLE:** only the side in focus, from the bar to the bottom of the screen. The frequency at 3x
  (2x if it does not fit) with the last two digits at 2x, the chips, a 12 px meter and, with an
  offset, the transmit frequency below.
- **Dual watch follows the owner's rule.** In SINGLE it is off, and only the frequency shown
  receives: WATCH set to SINGLE clears TDR, the TDR setter (item 7, now `tdr_grava`) keeps it at 0,
  and power-up clears it again, in case a CHIRP upload turned it back on. In DUAL and TRIPLE, TDR
  on listens to all of them, and off only to the one in focus.
- **A stack trap.** Calling the chips from inside the SINGLE card added the frames up, and the
  stack went 28 bytes past stock. They come from the scene, as in DUAL. The view went into the byte
  left over from the digits, and the state structure did not grow.

## V2.0T — Oct 26 — the new screen ✅

v41 became **V2.0T**, the second stable release. It is the same file, byte for byte (sha256
`57dcf09b…`), now under the version's name: `firmware/releases/BJ8300_BANK_v2.0T.anc`. The radio's
`VERSION` menu has shown `Firmware: V2.0T` since v38.

Published in the [V2.0T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v2.0T), together with the CHIRP module, the flasher and the
cable driver. The README gained the "new look" section, with four screens taken from the preview
(the main one, the spectrum, the radio and the BANK menu), and what changed since V0.12 now covers
the new screen, the spectrum, the radio, the COIN roger and what was removed (the voices and the
Chinese language).


**The CHIRP module under the version's name.** At the owner's request, `bj8300_v1.0TEMPRA.py`
became `chirp/bj8300_v2.0TEMPRA.py`, and the model in CHIRP `Baojie → BJ8300_v2.0TEMPRA`. A `.img`
image keeps the vendor and model it was saved with, and CHIRP only opens it with a driver of the
same model (`directory.get_radio_by_image`). So the module registers the old name in
`directory.MODEL_COMPAT`, and images saved with the old module open in it with no second model in
the list. `teste_chirp_real` gained `2c` (the image with the old name opens, under the new model)
and `2d` (an unknown model is still refused). The file in the V2.0T release was replaced by the new
one, and the v1.0T one is still there.

## v41 — Oct 26 — the spectrum in theme B ✅

Tested on the radio: "it turned out excellent". It is the last screen the new theme was missing.

- **The same layout as the factory screen, in theme B.** Below the top bar:
  - line 1 has the number of points in a tag, the frequency being swept (large, with the last two
    digits small) and AM or FM;
  - line 2 has the step in a tag, the peak frequency of the sweep in green with a ▲, and the dBm
    (the number in white, the unit in grey);
  - the graph (160 × 64) sits on a dark green panel with lines at every quarter: green bars with a
    light top, the column being measured in white and the threshold line dashed in amber;
  - at the bottom, the two ends of the window, the baseline and marks at the start, middle and end.
- **Each piece through the factory routine that draws it.** The five drawing routines of the
  spectrum are replaced whole, with a `goto` at the entry: the frequency (`0x01E45D96`), the typed
  digits (`0x01E4AFC2`), AM/FM (`0x01E4B04C`), the dBm (`0x01E4ADFE`) and the ends (`0x01E4AB2A`).
  The clear at the entry (`0x01E4CFE2`), the window of each of the 5 graph slices and the threshold
  line (`0x01E4D72E`) become calls into screen B. The hooks that were already ours (labels, peak,
  bars) now draw in theme B.
- **Proven in the disassembly** that only mode 20 reaches those sites, that the five routines are
  called only from them, that no constant points at them and that nothing jumps into their middle.
  It is all in [section 11 of the reverse engineering notes](reverse-engineering.md#11-spectrum).
- **The theme B top bar in the spectrum too.** With the MO key in the spectrum, the factory routine
  would draw the meter over the graph; in screen B only the bar lights up.
- **`.vozes` went from 996 to 674 bytes**, because the drawing moved to `tela.o`. Gone are the four
  immediates that v26 and v34 changed inside the dBm and AM/FM routines, and the `4f` check of the
  format and of the 12 px font, which the peak no longer uses.
- **A stack trap.** The first build went 4 bytes over the factory maximum. `janela_b()` was always
  called with the background colour, and the compiler had dropped that argument. Called by the
  slice with another colour, the argument went back on the stack and the frame of `desenha()` grew
  8 bytes. The slice now calls the factory `JANELA()` directly, and the stack is back to the
  factory one at all three roots.
- **The preview calls the hooks themselves**, in the order the firmware calls them (scenario 32),
  and the image has to come out the same as the composed screen (30).

## v40 — Oct 26 — radio settings checked and a faster modulation switch ✔️ tested

Tested on the radio: "everything worked".

- **The freeze when switching to USB/LSB depended on what was saved in the radio, not on the
  code.** v36, v38 and v39 froze, and v25 and v34 did not. Every diagnostic build worked: builds
  with only part of the hooks, chosen by the `BJ8300_DIAG_GANCHOS` variable of `montar.py`. Then
  v39 itself, flashed again, also worked. Using SSB under v25 had rewritten the settings, and the
  value that froze it was never proven.
- **The radio settings go through a check** (`confere_radio`, in `telas.c`) on entering the radio
  and on every modulation switch, before the chip gets the values. Anything outside the limits the
  menus themselves accept (`0x01E44C68`) goes back to the default:
  - band, AM band and memory mode;
  - the memory index of FM, AM and SSB;
  - the AM and SSB steps and both LNAs;
  - the VFO BFO and, in each of the 15 SSB memories, the bandwidth and the BFO;
  - the copies the chip receives.

  A valid value does not change. The `4p` check of `conferir.py` rebuilds the new addresses from the
  factory bytes. Its `deslocamento()` read the destination register together with the offset, and
  was fixed.
- **The modulation switch got ~2.5 s faster.** The radio band switch (`0x01E3DDBA`) powers the chip
  down, waits 0.6 s and waits twice more for 1.5 s before powering it up. Each of the two became
  0.25 s (`ESPERA_2MS(750)` became 125, on both paths), checked by `4q`. On SSB, the rest of the
  wait is the I2C upload of the chip patch.
- **The S of the medium font.** Letters without a vertical stem (S, Z, 2) came out thin and
  narrower than the others. Now their two end columns are 2 px wide. The width of each column comes
  ready from `fonte.py` (`fonte_b_media`); the first version, which counted the dots for every
  letter, went 4 bytes over the stack.
- **The MEMCH item of the radio menu** (FM, AM and SSB) saves: OK stores the current frequency in
  the chosen number (on SSB, also the bandwidth and the BFO), and "CH-xx" marks a number in use. It
  does not change the tuning. Memories are recalled in memory mode (the key with code 31,
  `0x01E4C8CA`), and station names only come from the PC.

## v39 — Oct 26 — the name editor in screen B, amber and red TX ✔️ tested

What the v38 test showed, fixed. Since v38 the `VERSION` menu shows `Firmware: V2.0T`, as the
owner asked.

- **The name editor (BANK NAME and CH-NAME) in screen B.** The title sits on top, with an amber
  chip on the right showing the mode (`abc`, `ABC` or `123`, switched by `#`). The text sits in a
  green-bordered card, at 2x when it fits, with the amber cursor at the end and how many characters
  of how many. The menu engine calls the mode indicator (`0x01E48720`) on every editor pass, and
  that is what draws the whole editor: on opening, the stock clear (`0x01E49B1C`) has just wiped
  everything. The frame the firmware draws straight to the LCD (`0x01E4865C`) and the text line
  (`0x01E48FE0`) no longer reach the screen. Details in
  [section 13 of the screen map](screen-map.md#13-the-other-screens-v37-to-v39).
- **A bank that is on, and a channel in the bank, in amber** instead of the barely visible green.
  BANK CH's " IN" is gone, as BANK's " ON" already was.
- **TX:** the top bar chip got the dot, like RX, in red, and the whole signal bar turns that red
  while transmitting (it was amber).
- **`conferir.py`:** `4g` only reads instructions inside functions (each one's size comes from the
  ELF symbol table) and inside the detours. The `.rodata` of `tela.o` is interleaved with the code,
  and the string of the `abc` icons showed up as a `goto` outside.

In the first test the radio froze when switching the modulation from AM or FM to USB or LSB.
Flashed again, after the diagnostics, it worked: the freeze depended on what was saved in the radio
(see v40).

## v38 — Oct 26 — what v37 showed ✔️ tested, with defects

Tested on the radio. The fixes worked. Left over: the name editor, still the stock one; the green
of a bank that is on, hard to see; and the freeze on switching to USB/LSB.

- **Six radio RAM addresses were wrong in v37.** The disassembly writes `h[base+i<<1]` for base +
  i × 2, and they were read as base + i: the frequency is `h[0x14CA6]` (not `0x14993`), the band
  `b[0x12A1B]`, the memory mode `b[0x129F9]`, the steps `b[0x12A6F]` and `b[0x12A6E]`, and the BFO
  `h[0x14CBC]`. The preview did not catch it, because it fakes the RAM with the same addresses.
  `conferir.py` gained `4p`, which rebuilds each address from the stock bytes of the routine that
  reads it.
- **Menu:** the stock blinking (the item number at (133, 57) and, while editing, the cursor line in
  the old font) all goes out through one `envia()` in the signal loop (`0x01E476E4`), which screen B
  silences; the value being edited stays still, with the green border and the arrows. The row marker
  (`02 10`, two spaces or nothing) is read from the content: the name (type 7) and "NONE" have none,
  and BANK NAME was losing its first two letters ("MOTOROLA" showed as "TOROLA").
- **The medium font**, 9 px, in the whole menu: the same letter, with each stem or empty column
  2 px wide and the others 1 px, and rows 2 and 6 2 px tall. "NOISE REDUCTION" fits whole.
- **Radio:** typing the frequency (`0x01E49078`), "SEEK..." (`0x01E4D3F8`) and the wait during a
  modulation change (the set of the Modulation item, `0x01E3DE52`) in screen B. The two `envia()`
  calls of the stock settings routine are silenced in radio mode, and the stock row stopped
  flickering.
- **DTMF** (the `#` key, screen mode 7): an amber-bordered box with amber text in place of the card
  of the side in use.
- **Voltage at power-on:** a "VOLTAGE" card instead of "Volta 8.1V". The firmware wrote the voltage
  over the 8th position of "   Voltage" and ate the "ge"; the stock text left elsewhere became
  " VOLTAGE".
- **Both sides on a bank change:** turning a bank on or off puts both sides on a valid channel, as
  the stock DELCH does (`0x01E3C5D6..`: each side's channel that left the map jumps to the next one,
  and `0x01E3A812` reloads both). Before, only the highlighted side moved.
- **The stack of pointer calls.** The menu get/set/exibe routines are called through a pointer, and
  the stack analysis did not follow them. Measured now at the call site, they stay at up to 652 B,
  under the stock 740 B. Saving a BANK NAME went 40 B over since v35, because leaving the editor
  redraws the whole screen with the bank structure still on the stack; the write was split off.

**Freeze on switching to USB/LSB** (already in v37): the SSB patch the radio sends to the receiver
chip (`0x01E64D40..0x01E68B18`, 15,832 B, sent at `0x01E3DC42`) is the same as stock. The signal
loop runs inside the interface, so nothing competes with the upload. The cause is not proven, and
the next step is to test v36, which did not touch the radio.

## v37 — Oct 25 — the other screens in theme B, no Chinese ✔️ tested, with defects

Tested on the radio. The QT scan came out fine; the menu, the radio and the radio wait screen showed
the defects fixed in v38.

- **Menu, radio, QT scan and radio wait screen in theme B**, drawn by `firmware/src/telas.c` from
  each one's stock routines, with no hook on the general `envia()`: that way prompts like
  "Sure to Reset?" go through like the stock ones.
- **No Chinese:** the LANGUAGE item left the menu, the power-on hook sets the language to English,
  and the items' Chinese options point at the English tables. The CHIRP driver hides the language
  setting.
- **The free range grew:** the MP3 decoder goes out together with G.729
  (`0x01E257E0..0x01E2EFC4`, 38,884 B; [section 16](reverse-engineering.md#16-g729-and-mp3-out-v36-and-v37)).
- **The unlit meter is lighter**, so it does not blend into the black, on the radio's S-meter too.

## v36 — Oct 25 — screen B in place of G.729 ✅

**Tested on the radio: it flashed completely and "everything worked, perfect".** The test
checklist was v35's, below.

v35 with screen B somewhere else, because the radio refused to flash v35. The screen code is the
same, linked at another address.

- **Screen B lives in place of the G.729 decoder**, the one for the `.wtg` voices, which have not
  played since v30: `0x01E257E0..0x01E278C8`, 8,424 B inside `app.bin`, of which the screen uses
  5,636. The proof that it never runs is in [section 16](reverse-engineering.md#16-g729-and-mp3-out-v36-and-v37).
- **G.729 leaves the decoder registry:** its type goes from `0x40` to 0, which no lookup matches.
  So it is not chosen even by a path that slipped through the map.
- **Only the spectrum stays in the voices**, in C0 and C1, byte for byte the same as in v34.
  Compared with the radio on v34, only `app.bin` changes.
- **`conferir.py`** gained `2h` (the registry, the place, and no new way into the range, in the
  stock firmware and the new one) and, in `2g`, the lock that only C0 and C1 change.

## v35 — Oct 25 — main screen B ❌ **the radio did not flash it**

**The loader refused the whole image.** In the flasher it stopped at 5% and jumped to 100%, and the
radio rebooted on the previous version. Good versions go to ~78% before jumping. It is not kept
in `firmware/releases/`, because the radio does not flash it.

Five attempts, all the same:

- v35 over v34 and over V0.12;
- two test images: v34 with only the voice files C2..C11 replaced, one with the v35 code there and
  one with zeros.

v34 over V0.12 flashed completely. Reading the radio over the cable afterwards, the `tone` directory
was byte for byte v34's. The loader decides before writing, and what it refuses is an image that
changes the voice files C0..C11. The content does not matter, nor what was already on the radio.
Changing only C0 and C1 (v33 and v34) goes through, and changing `app.bin` always did.

The loader is JieLi's stock `uart_update.bin`, which comes inside `ota.bin`, built on 2023-05-19.
It is encrypted, so the exact rule cannot be read. See
[section 14](reverse-engineering.md#14-internal-flash-partitions-and-who-writes).

What v35 brought, and v36 carries:

- **highlighted side:** a card with a green border, name, channel, big frequency and a 20-segment meter;
- **tags:** power (H red, M amber, L green), FM/AM, N, +/−, CT/DCS, R/T, SC, SCR and zone;
- **the other side:** compact;
- **top bar:** only what is on (VOX, DW, MO, NR, DTMF ST, Bluetooth, lock), plus RX/TX, voltage and battery;
- **font:** our own, 5×7, doubled for the frequency.

The firmware still decides when to redraw. Screen B comes in at the entry of thirteen drawing
routines, through a detour that returns r0..r3 untouched; outside the two-VFO screen it redoes the
stock instructions and carries on with the routine. The stack never goes past what the stock
firmware already uses at the same spot. Details in sections 11 and 12 of the
[screen map](screen-map.md#12-screen-b-v35).

**To test:** the main screen in normal use: change channel, A/B, receive (the meter and RX), transmit
(TX and the TX frequency), type a frequency and a channel, change power and modulation, the top icons
(DW, lock, NR…), the battery; and go in and out of the menu and the spectrum. With the Chinese
language the screen stays the stock one.

## v34 — Oct 25 — green peak and the whole dBm on the AM/FM toggle ✅

v33 passed on the radio: the spectrum worked normally running from the space that was the voices',
and the processor executes from there.

- **Whole dBm on the AM/FM toggle.** The AM/FM routine (`0x01E4B04C`) opened the window
  `127..159 × 17..49` and cleared to black the dBm, which since v26 sits at `112..160 × 36..48`:
  only "-1" was left until the end of the pass. Its text is 12 px at y 20, so the window now ends at
  y 33, like the "x160" one (`0x01E4B066`, `r3 = 49 → 33`). It is called only by key 23 and by the
  spectrum entry.
- **Green peak.** The peak frequency is drawn in the new theme's green (`#34D399`, `0x3693` in
  RGB565), by the first colored-text routine: the 12 px ASCII path of the stock `escreve()`, with the
  letter color one asks for instead of the fixed white. `4f` checks that the font, the 12-byte
  stride and the glyph routine are the firmware's.

**To test:** in the spectrum, the peak line in green, and toggling AM/FM during the scan with the
whole dBm.

## v33 — Oct 25 — the spectrum in the voice space ✅

The spectrum's code and tables (946 B) leave the area at the end of the image for the space that
was the voices'. That area keeps 2268 of its 3260 B, leaving 992 B for the new screen. It proves the
processor **executes** from there, not just reads.

The spectrum was chosen because none of it runs without screen mode 20. In the stock disassembly,
every path to its hooks goes through case 20 of the mode handler, through the spectrum entry (the
only write of 20 to the mode) or through the main loop's "if the mode is not 20, skip". If running
from there fails, only the spectrum goes down: boot, the cable and PTT2 + shortcut never go
through it.

The canary is gone, since the code itself proves the data arrives. `conferir.py` now requires that
only the spectrum routines live in `.vozes`, that only the spectrum sites branch there and that
nothing in `.text` calls `.vozes` (`2b`, `2d`, `4g`), and all three caught the error in a build
made wrong on purpose. Details in [section 15 of the reverse engineering](reverse-engineering.md#15-voices-removed).

**To test:** enter the spectrum and use it as usual (scan, OK, #, arrows stopped on a signal,
frequency digits), then leave. The rest of the radio does not change.

## CHIRP driver — Oct 25 — COIN and no Voice Prompts

- **Roger with five options**, like the radio: OFF, BEEP 1, BEEP 2, **COIN** and TONE1200. COIN
  stores the value 4, which does not fit the base class's 2-bit roger: the module reads and writes
  3 bits, the third being the low bit of the byte above (`unused_9017`, unused by the radio).
- **No "Voice Prompts"** in Settings: since v30 the firmware plays no voice at all, and the VOICE
  item left the radio's menu.

The test gained the value-4 cases (opens as COIN, writes the right byte) and the page without the
voice setting. The module in the v1.0T release did not change: this one goes with v32.

## v32 — Oct 25 — the voice space, proven ✅

v31 with a consistent `tone` directory: `repack` redoes the CRC of every file whose content changed
and the directory's own (`jlfw.refaz_crcs_tone`), the way JieLi's tool writes them. The canary is
now `BVOZTV32`.

Read over the cable on the radio: it is there, and the `tone` header arrived with the new CRC. That
was v30's cause: **the update only rewrites a resource file whose CRC changed**. With that, the
~112 KB of the voices (`0x01E797A0..0x01E956F0`) are ours, read by the processor and written by the
update, without changing the image size or the partition table. Details in
[section 15 of the reverse engineering](reverse-engineering.md#15-voices-removed).

## v31 — Oct 25 — diagnostic: memory over the cable, and COIN

- **Memory read over the cable.** In the extended `R`, an address with bit 22 set (0x400000 and up,
  which the 1 MB data chip does not have) returns what the processor sees from `0x01E00000` on,
  through the chip ROM's `memcpy` (`0x021127A8`, 191 callers in the app). Read only; cable writes
  did not change.
- **COIN.** BEEP 3 is now called COIN in the menu, and the coin plays from the normal table again.
- **What the read showed:** the start of `app.bin`, our code, the `tone` header and `index.idx`
  equal to the `.anc`; at `0x01E797A0`, the original C0 voice, and right after the canary's 18
  bytes the radio and the `.anc` match again. The processor reads the region fine; the update is
  what did not write it.

## v30 — Oct 25 — voices removed ⚠️ **the canary did not show up**

At the owner's request, no voice plays any more (neither Chinese nor English), so their space can
become code. Every voice plays through one of three paths, and each one becomes the "no voice"
path it already has:

- the **sound queue** (`0x01E40628`): `ifs (r5 >= 118) {` becomes `if (r5 < 118) goto` the return —
  a voice leaves the queue without playing, and the beeps go on as before;
- the **mode that plays C16** (`0x01E55ABE`, chosen by `main`): the no-voice branch becomes
  unconditional;
- the **events** (C1, C2, C3 and C15, `0x01E555D6`): the go-between routine always returns without
  playing.

The **VOICE** item left the menu (53 items). The beeps (B0–B7), `index.idx` and `cfg_tool.bin`
stay. On the radio: no voice, key beeps right.

The canary — the BEEP 3 table with a signature, at the start of the voice space — failed: the roger
played BEEP 2, the safe path. v31 showed why.

## v29 — Oct 25 — back to the stock size (not flashed)

v27 without v28's extension, plus two things:

- **48 bytes less:** the spectrum's point and step labels go straight to the text routine, without
  the `SPRINTF("%s ")` copy — the window is already cleared to black, and the extra space only
  painted black.
- **Code up to 3260 bytes,** ending before the last 32 bytes of the smallest image, where the uboot
  keeps the `BOOT_START_FIRST` marker (documented for the previous family by
  [kagaimiq](https://kagaimiq.github.io/jielie/datafmt/br17-fw.html)). In the flash2/4/6 images,
  v26's and v27's code ended inside them.

Check `2f` now requires, in the 6 images, the stock size, the uboot and the partition table
identical, and the last 32 bytes erased. Run against v27, it points out exactly the three smaller
images.

## v28 — Oct 25 — image 8 KB bigger ❌ **boot loop, not kept in releases**

To gain code space, the 6 images grew 8 KB, into the unpartitioned range between the end of the
image and the VM (~224 KB in the 6 variants). The disassembly showed nothing in the firmware writes
there ([section 14](reverse-engineering.md#14-internal-flash-partitions-and-who-writes)). The
flasher finished successfully, and the radio went into a **boot loop**: logo and reset in under
1 s. It came back through PTT2 + shortcut, with v27.

The boot path was byte-for-byte the same as v27's, so the growth is what broke it. **Cause not
proven:** the uboot and the UART loader are encrypted with a cipher that is not the `enc`/`sfc` one
(all 65536 keys of both tried), so what they do with the image size cannot be seen. The suspect is
the PRCT partition, which JieLi's tool always writes with the image size (`CODE_LEN`) and which kept
the old one.

The attempt left a format lesson: the UFW entries come one after another, and three of them
(`isd_config.ini`, `script.ver`, `blimit.bin`) are encrypted **by their position in the file** —
growing an image moves them, and they have to be encrypted again. Check `1` caught it on the first
build.

## v27 — Oct 25 — step label aligned with the peak and the dBm ✅

The step label (`25.0k`) moves down from y 34 to 37, the height of the peak and the dBm on the
second line. Tested on the radio.

## v26 — Oct 25 — spectrum with the current bar and the peak; BEEP 3 roger ✅

- **Current bar in white.** The column of the point being measured is drawn white (the others stay
  blue), at least 3 px tall so it shows where there is no signal. With 80, 40 or 20 points, the
  point's 2, 4 or 8 columns.
- **Running frequency.** The big frequency on top follows the sweep, changing together with the
  white bar (every 5 loop turns; each change sends 3 KB to the LCD). While digits are being typed,
  it does not write over them.
- **Peak line.** The strongest frequency of the last pass goes to the second line, where the dBm
  used to be, and stays until the next pass ends. It is cleared when the window changes.
- **dBm on the right**, under AM/FM, with the same content as before.
- **BEEP 3 roger:** the Super Mario World coin, measured from the owner's mp3 — 2000 Hz for 70 ms
  and 2672 Hz for 330 ms. The roger menu now has five options, and BEEP 3 stores the value 4 (the
  radio keeps the roger in a whole byte). In v31 it became **COIN**.

Details in sections [11](reverse-engineering.md#11-spectrum) and
[12](reverse-engineering.md#12-roger) of the reverse engineering. Tested on the radio.

## CHIRP driver — Oct 24 — all in English, and the banks in blocks under Settings

The firmware is v1.0T's; only `bj8300_v1.0TEMPRA.py` changes.

- **All in English**, because the module is used worldwide: screen texts, notices, error
  messages, comments and internal names.
- **Settings → Banks** with one block per bank (**BANK 1** to **BANK 16**), each with **Name**
  (editable), **Channels** (how many programmed channels it has, read only) and **Enabled**. Until
  now there was only a list of "Banco N ligado", and the name could only be edited in the Banks
  tab (double-click the column header, which still works).
- **A bank with no programmed channel cannot be turned on**, the firmware's own rule. CHIRP unticks
  the box right away, and the rule is checked on the click, not from the count taken when the page
  opened. Removing a bank's last channel in the Banks tab turns it off by itself, and the upload
  turns off any enabled empty bank before writing.
- **Name and Enabled are only written when they change on this page.** CHIRP builds the page once,
  so a name given in the Banks tab afterwards is not undone by the page's old value.
- The checkbox that turns grey after you tick and untick it is CHIRP's, not the module's: the stock
  driver's "Voice Prompts" does the same, and the stored value comes out right.

Checked in the real CHIRP (with wxPython), reading the radio over the cable, read only: the page
shows the 16 blocks with the radio's names and counts. Bank 8, empty, did not turn on. Bank 1 did,
and the name typed under Settings was written to the image. All three tests pass, with the new
cases (blocks, count, refusal, check on click, turning off by itself, old value not coming back,
and the upload that turns an empty bank off).

In the [v1.0T release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v1.0T),
`bj8300_v1.0TEMPRA.py` was replaced by this one (sha256 `073c73b5…`, checked by downloading
without logging in), and the release notes got a note about it. The other release files did not
change.

## v1.0T — Oct 24 — the first stable release ✅

v25 became **v1.0T** ("T" for Tempra), the first stable release. It is the same file, byte for
byte (sha256 `e8b18e68…`), now under the version's name: `firmware/releases/BJ8300_BANK_v1.0T.anc`.
The radio's `VERSION` menu already showed `Firmware: V1.0T` since the texts were revised.

Published in the [v1.0T GitHub release](https://github.com/tempraturbo/BajetonBJ8300/releases/tag/v1.0T), together with the CHIRP module, the flasher and
the cable driver. The README now opens with everything that changed since V0.12 and the step by
step for flashing and for CHIRP (developer mode, loading the module, finding the radio under
**Baojie** → **BJ8300_v1.0TEMPRA**), with the warning not to use CHIRP's stock models or older
modules with this firmware.

## v25 — Oct 24 — scramble from 2700 to 3400 Hz ✅

- **SCRAMBLE with nine options, in ascending order: OFF and 2700 to 3400 Hz in 100 Hz steps.**
  It is meant to cover the Baofeng's other modes, not just mode 3 (2900 Hz). Values already stored
  in channels do not change: 1 is still 3400 Hz (the stock ON, the one that talks to other
  BJ-8300s) and 2 is still 2900 Hz. The new frequencies take values 3 to 8.
- **How:** the routine that applies the scramble used to pick between two frequencies by "is the
  value 1 or not". Now 14 of its bytes read the frequency from a table of ours, by the stored
  value, with the index masked to 4 bits. The item's get and set are ours and translate position
  and value, and the set writes through the stock one. The stock table is back to untouched.
  Details in [section 13 of the reverse-engineering notes](reverse-engineering.md#13-scramble).
- **CHIRP driver:** the nine options in the channel and in VFO A and B, in the radio's order. The
  test takes from `bancos.c` the value each option writes.
- **Checks:** `4k` was rewritten. It checks every frequency, the menu order, the names, the
  position ↔ value round trip and the 14 patched bytes, and it was tested by swapping two
  positions.

Code: 3012 B of 3292. Reproducible build, zero branches into patches, all three tests passing.
**Tested on the radio** (Oct 24): the UV-17L's modes 1, 2 and 3 all talk to the BJ-8300, each
on one of the menu frequencies.

## v24 — Oct 24 — a scramble that talks to the Baofeng UV-17L ✅

- **SCRAMBLE with three options: OFF, 3400 Hz, 2900 Hz.** The chip's scramble is spectrum
  inversion, and the inversion frequency comes from a two-entry table in the firmware. The first
  entry (3400 Hz) is the one the stock ON option uses. No option could reach the second one
  (3500 Hz), and it is now **2900 Hz**, where the UV-17L inverts in mode 3. Both frequencies were
  measured from the owner's recording of a 1 kHz tone. UV-17L modes 1 and 2 do not match the
  BJ-8300. The item's get and set stay stock; only the option count, the names and 2 bytes of the
  table change. Details in [section 13 of the reverse-engineering notes](reverse-engineering.md#13-scramble).
- **CHIRP driver:** the channel scramble and the VFO A and B scrambles show and write all three
  options. In the VFO the base splits the value across two fields, and the driver writes it the
  way the radio does: the byte's high nibble and nothing else.
- **Checks:** `4k` checks the scramble table. `2e` is new and covers everything: the decrypted
  app.bin must be the same in all 6 images. Until now only the code and the menu table were
  checked in all six; the roger and scramble patches only in the first one. Both checks were
  tested against the fault they must catch (v23, without the patch, and a copy with one byte
  changed in the second image only).

Code: 2804 B of 3292. Reproducible build, zero branches into patches, all three tests passing (6
new scramble checks in real CHIRP). **Tested on the radio** (Oct 24): with the scramble at 2900 Hz,
the BJ-8300 and the UV-17L in mode 3 understand each other.

## v23 — Oct 24 — BEEP 2 at the mp3's speed ✅

In v22 BEEP 2 worked, but took 0.8 to 1 s, against ~0.4 s in the mp3. The cause is in the firmware:
the wait routine the roger uses (`0x01E36286`) counts in **2 ms units**, not ms — the timer
interrupts every 48000 cycles of 24 MHz (2 ms, `0x01E3E44C`) and the wait runs until the counter
advances twice what was asked. v22's `100` gave 200 ms per tone. Each tone now waits 50 units =
**100 ms**, and the whole BEEP 2 takes ~0.4 s. (The stock BEEP, with 40 units, has always been 80 ms
per tone; it did not change.)

Only the wait value changes; code and hooks are v22's. **Tested on the radio** (Oct 24): it works.

## v22 — Oct 24 — BEEP 2 roger, and the CHIRP driver in a single session

- **ROGER with four options: OFF, BEEP 1, BEEP 2, TONE1200.** BEEP 1 is the stock BEEP (1000 Hz
  and 850 Hz, 80 ms each); **BEEP 2** plays the four tones of the owner's mp3 — **1125, 1857, 1359
  and 931 Hz, 100 ms each** —, while transmitting, right before the radio goes back to receive. The
  stored values stay the stock ones (BEEP 1, TONE1200 = 2) and BEEP 2 is 3, which fits in the
  setting's 2 bits; the menu swaps the order. The four tones play at the same volume (in the mp3 the
  second one is quieter). Details in [section 12 of the reverse-engineering notes](reverse-engineering.md#12-roger).
- **CHIRP driver:** reading failed on the radio with "Radio returned unknown identification
  string". The driver read channels and settings in one session, left with `E` and opened another
  for the banks; mapped in the firmware, `E` answers with an ACK that CHIRP does not read, and the
  session only closes on a loop turn with no byte arriving — the second session's `PROGRAM…` was
  dropped and CHIRP read the leftover ACK. Now it is **a single session** for everything, and on
  upload the firmware check comes before writing anything (nothing is written to a stock radio).
  The driver also shows and writes BEEP 2. The test's simulated radio now behaves like the firmware
  on `E`, and with it the old driver fails with exactly the message the radio showed.

Code: 2764 B of 3292. Reproducible build, zero branches into patches, all three tests passing (6 new
roger checks in real CHIRP, 4 new in the clone test). **On the radio:** BEEP 2 worked, but with
200 ms per tone instead of 100 (fixed in v23).

## v21 — Oct 24 — v20 without the boot loop ✅

Same content as v20 (spectrum 2× faster, 10 kHz step, 320/640 points, peak hold, green `0x0240`),
with the code written where the linker linked it. Code and hooks are byte-for-byte v20's; only the
block's place in flash changes.

**Why v20 boot-looped:** the linker aligns the code section to the largest alignment it finds
inside it, and v20 brought the pointer tables for the new labels (alignment 4): the code came out
linked for `0x01E96124`, but the build script wrote it at a fixed address, `0x01E96122`. Everything
sat 2 bytes off, and the first hook to run — the end-of-startup one, right after the logo — jumped
into the middle of an instruction. No check caught it because all of them used the same fixed
address on both sides.

**What prevents it now:** the code starts at the first multiple-of-4 address (`0x01E96124`);
`montar.py` reads the code address from the ELF and refuses to build if it is not where it writes;
and `conferir.py` gained `2c` (linked address = written address) and `2d`, end to end: each of the
33 firmware branches into the new code is followed into flash, and the bytes actually there,
decrypted, in all 6 images, must be the ELF's. Run against v20, both fail — `2d` points exactly at
the startup hook.

Code: 2558 B of 3292. Reproducible build, zero branches into patches, all three tests passing.
**Tested on the radio** (Oct 24): "worked perfectly"; the sweep got about 1 s faster.

## v20 — Oct 24 — faster spectrum, 10 kHz, 320/640 points, peak hold, darker green ❌ **boot loop, withdrawn**

- **Spectrum twice as fast:** each loop turn now measures one point and already tunes the next,
  instead of spending one turn on each. The chip still gets a whole turn between tuning and
  measuring, as on stock firmware, so the reading is the same: 160 points in ≈ 2.5 s (was 5 s).
- **10 kHz step:** OK goes 6.25 → 8.33 → **10** → 12.5 → 20 → 25 kHz (same chip filter as 8.33 and
  12.5).
- **320 and 640 points:** # goes 160 → 80 → 40 → 20 → **640** → **320**. The graph still has 160
  columns; each column measures 2 or 4 frequencies and shows the highest, and stopping on a signal
  happens at its exact frequency. At 25 kHz, 640 points cover 16 MHz; a sweep takes ≈ 5 s (320) and
  ≈ 10 s (640).
- **Peak hold:** the bar rises at once and, when the signal goes away, comes down half the way on
  each sweep. A short signal stays marked for a few sweeps and the noise stops flickering. Changing
  the window (typing a frequency, OK, #, entering the spectrum) clears the graph.
- **Darker highlight green:** `0x0240` (#004900, step 18), instead of `0x02C0` (#005900, 22) from
  v17 to v19.
- The new indices (640, 320 and 10 kHz) go at the end of the configuration the radio saves, so the
  stock ones keep their value. **Before going back to an earlier version**, leave # on 160/80/40/20
  and the step off 10 kHz: earlier versions do not know the new ones and would show garbage.

Two items of the plan came out differently from the proposal, for a concrete reason:
- **"Redraw the peak text only when it changes"** had nothing to gain: once mapped, the dBm text is
  drawn only once per sweep and when the sweep stops — not on every column, as I had said.
- **"Average several readings per point"** did not go in as back-to-back reads: without knowing how
  often the chip refreshes its RSSI, reading twice in a row may return the same number and clean
  nothing, and it would cost time. The peak's halfway descent is already an average between the new
  sweep and the previous one. "Always 160 points" is what # on 160, 320 and 640 already gives; with
  20/40/80 the steps are what measuring fewer points means.

Full map in [section 11 of the reverse-engineering notes](reverse-engineering.md#11-spectrum). Code:
2558 B of 3294. Reproducible build, zero branches into patches, all three tests passing. **On the radio:
boot loop** — the logo shows and the radio restarts in under 1 s, in a loop. Cause and fix in v21.

## v19 — Oct 24 — the arrow continues the spectrum, and the menu table in place ✅

- **Spectrum:** stopped on a found signal, the arrow (up or down) **continues the sweep** and, that
  time, leaves the threshold alone. While sweeping, the arrow does what it always did (raises or
  lowers the threshold). Continuing is exactly the resume the firmware itself does when the signal
  drops (`0x01E4AEFC`: closes the audio and moves to the next point), and the build checks that
  against the stock bytes (check `4i`). The hook goes into a 4-byte instruction of the spectrum key
  handler (`0x01E4BFBE`); the registers the new call clobbers were checked dead there on every path.
  Details in [section 11 of the reverse-engineering notes](reverse-engineering.md#11-spectrum).
  That key press now beeps like the keys with no function in the spectrum (code 0), not like the
  arrow. If the signal is strong, the sweep may stop again on the neighbouring point of the same
  signal: just press again.
- **Space:** the new menu table is now written **where the original was** (its 54 slots, counting
  the zero item at the end, are exactly the new table's 54 items), instead of taking 1512 bytes of
  the free area. Code now has 3294 bytes available, up from 1782. Proven first that nothing else
  reads the original table; its pointer stays as it was. Code and table came out byte-for-byte
  equal to v18's, only the table in another place.

Code: 1792 B of 3294. Reproducible build, zero branches into patches, all three tests passing.
**Tested on the radio** (Oct 24): it stops on the signal, the arrow continues without changing the threshold, and the beep is fine.

## CHIRP driver — Oct 24 — no zones, and the firmware guard redone

General review of `chirp/bj8300_v1.0TEMPRA.py`, with a new test (`tests/teste_clonagem.py`) that runs
CHIRP's full `sync_in`/`sync_out` against a simulated radio, for both firmwares:

- **Zones:** the driver already showed nothing about zones (the BJ7800 base hides them, and the
  15-fixed-zone model is replaced by the banks) — surveyed setting by setting in real CHIRP: 111
  settings in 4 groups, none about zones. What was missing was the **mode**: it still exists in the
  firmware (`b[0x14BD4]`, which the cable reads and writes at `0x9028` — derived from the settings
  save routine, `0x01E3AB36`, and checked against CHIRP's format), and with the menu entry gone the
  radio could not leave it. Every upload now writes **Full Channel**. The owner's radio was already
  in Full Channel (dump from Oct 24).
- **Firmware guard:** it compared the extended read of `0x0C0000` with the normal read of `0x0000`
  — but the normal one comes back decrypted and the extended one raw, so they never matched. Against
  a stock radio it only held because the stock firmware's long answer (4 + `0x8C` bytes, read from
  the handler at `0x01E4BB6E`) desynced the cable, and the message was a generic "Failed to read
  block". The driver now reads the answer's header: `0x40` = bank firmware; anything else = stock,
  discard the rest and stop with the right message.
- Run against the old driver, the new test fails exactly at those points (Full Channel, message,
  cable desync) and passes the one that mattered: no extended write ever reached the stock firmware.

The banks themselves (format, marker, checksum, multi-bank membership, only changed sectors) passed
everything: 27 + 20 + 16 checks.

## v18 — Oct 24 — green background on RX/TX too

In v17 the **RX/TX** box at the end of the bar kept a black background (as did the thin lines between
the bar's segments, while receiving or transmitting).

When receiving or transmitting, the firmware takes another path (`0x01E40F1C` with argument 1 or 2):
it redraws the affected side's bar in **its own window** `(19, 140, y, y+9)` — segments and the
RX/TX text at x=127 — and sends it through `0x01E3B7CA`; in frequency mode it also redraws the big
line, sent through `0x01E41008`. Both sends now go through the send hook, with the same guard: only a
window inside the highlighted side's area turns green. The send at `0x01E3B7CA` sits inside a
conditional block (`if (r8 != 0)`); checked in the final file that the block prefix is intact and
only the call target changed.

No new code (1732 B), 16 sites at the send and 2 at the clear, reproducible build, no jump into a
patch. **Not yet tested on the radio.**

## v17 — Oct 24 — whole block green, no black strips, darker green ✅

**Tested on the radio:** "it turned out excellent, it's perfect" — it switches sides, gets the right
colour, no black strips. Only the RX/TX box still had a black background (v18).

Closes the thin black strips left in v16 (between the name and the frequency, and between the
frequency and the bar), mapped and checked pixel for pixel against the photos.

- **Where they came from:** no window draws there, so the send hook had nothing to recolour, and
  the strip kept whatever the screen clear left: black.
- **What clears:** `0x01E3ACBA(2)` fills the highlighted side's area with black (72 rows from 16
  with A, from 56 with B), then the other side's, and draws **the white separator line** (88 or
  55). It is the same clear the side switch performs, so no stale green from one layout ever
  survives into the other.
- **The fix:** a hook on the two calls that clear and redraw the main screen (`0x01E3C294` — boot,
  leaving the menu and 14 more callers — and `0x01E40F66`, the side switch) lets the clear run and
  fills the highlighted side's area with green. The windows come on top, and the gaps stay green.
  Entering the menu clears the same way but through another call, and is untouched; so is the
  redraw without a clear (scan's, for instance), so nothing flickers.
- **Darker green:** `0x02C0` (#005900), between v16's `0x0380` (too light on the whole block) and
  `0x0280` (which had been asked to be lighter).
- **Room:** firmware routines are now called through absolute symbols (`FIRMWARE()`), and each call
  shrank from 8 to 4 bytes — same target. The code is at 1732 of the 1782 bytes, with the new hook
  inside. The new check `4g` recomputes the target of every generated `call`/`goto` and rejects any
  that is neither an internal function nor a declared routine; tested by removing one declaration,
  it failed as it should.

Reproducible build, no jump into a patch, 16/16 sites in all six images. **Not yet tested on the
radio.**

## v16 — Oct 24 — window addresses fixed ✅ **highlight working**

**Tested on the radio:** the selected side's block turns green — `H` line, name, frequency, number
and bar — and when switching sides the previous one goes back to black and the new one turns green.
**Thin black strips** remain where no window draws (between the name and the frequency, and between
the frequency and the bar); the photos match what the map predicted pixel for pixel — see
[screen-map.md](screen-map.md), section 8.

**v15 painted nothing because of an address conversion mistake**, not a logic one. `llvm-objdump`
prints immediates in decimal: `janela()` stores y0 at `b[83466]`, y1 at `b[83470]` and the bytes per
row at `h[83472]` — which are **`0x1460A`, `0x1460E` and `0x14610`**. They had been converted as
`0x145CA`, `0x145CE` and `0x145D0` (0x40 short; the mistake came from the previous session's map), so
the hook read three unrelated variables. When "checking" the generated code I compared the hex label
with what I believed, instead of comparing 83402 with 83466.

How it was found: with v15 confirmed on the radio (no `ZONE` in the menu), every link was proven
again — the 13 sites in **all six** images of the shipped file, the guard (the stock bar only shows
because `layout()` returns 2 there), 16-bit access to video RAM (`0x01E6C18E` writes 32 bits inside
it), the DMA (`0x01E38540` reads from `0x10190` and waits for completion). What was left was the
address, and in decimal the mistake was obvious.

Changes:

- `JAN_Y0`, `JAN_Y1` and `JAN_LINHA` with the right addresses, annotated with the decimal.
- **New check (`4f`)**: the build reads the addresses from `janela()`'s own instructions in the stock
  firmware (`0x01E3AD3E`, `0x01E3AD5E`, `0x01E3AD6E`, `0x01E3AD86`) and compares them with the
  `#define`s. Tested with v15's wrong value: it fails.
- **14th site**: the highlighted side's info line (`0x01E3B2C4`, the one with the `H`), y 18 with A
  and 57 with B. It is only drawn for the expanded side, so it always comes out green.

Same size (1776 B), reproducible build, no jump into a patch, 14/14 sites in all six images.

## v15 — Oct 24 — highlight at the LCD send ⚠️ **painted nothing**

**Tested on the radio:** all black, the bar included when changing channel. Cause in v16, above:
three addresses converted wrongly from decimal. The design below (hook at the send, guard through
`layout()`) still stands in v16.


Done after mapping the entire drawing path, which explained with addresses both symptoms the user
reported on v14 (details in [screen-map.md](screen-map.md)):

1. **"the green only shows in the signal bar background, and only when changing channel with the
   arrow"** — v14's three hooks were all on **partial updates**. The full redraw, which is what runs
   when switching A to B, goes through `0x01E3C132` (the three bar rows) and the block drawer
   `0x01E3BD04`, which **had no hook at all**.
2. **"the whole box is still black"** — text backgrounds do not come from `janela()`: each text
   routine fills every character cell with its own hard-coded black (the `r8 = 0` at `0x01E3BAD8`,
   passed to the glyph drawer `0x01E388EC` and the gap fill `0x01E38978`). Swapping the window
   colour was never going to paint the block.

The hook now goes into **the send** (`envia()`, `0x01E3ADBC`) and replaces every black pixel of the
window with green before it reaches the LCD: window background, character cells and gaps all turn
green at once, while anything with a colour of its own (white text, bar segments) passes untouched.
There are **13 sites**: every `envia()` call inside the six functions that draw the two-VFO screen —
a 4-byte `call` replaced in place, so the code does not grow.

Which block is highlighted comes from **the firmware's own routine** (`0x01E3B1A2`), the same one it
uses to place every row: it returns 2 with A highlighted, 1 with B, and **0 when this is not the
two-VFO screen** (the single-VFO one writes 4 into `b[0x1533D]`). That is what keeps the green off
the other screens, which use these same functions. The `y` thresholds (89 and 57) come from three
firmware tables and have wide margins: 74 against 91 with A highlighted, 41 against 69 with B.

The hook **draws nothing** — it only reads the bounds `janela()` already stored and writes inside the
buffer, clamped to its size; v13's overflow is impossible by construction. Verified in the generated
machine code at `0x01E963FA`, instruction by instruction.

New code: 1776 B of the 1782 available. The build ends in `RESULTADO: tudo certo`, is reproducible
(same sha256 after deleting `build/`) and no jump lands inside a patch.

## v14 — Oct 24 — highlight redone from the screen map ⚠️ **did not work**

It fixed both v13 defects, each found in the disassembly:

1. **The reset** was a video-buffer overflow. v13 painted the whole block in a single call — 71
   full-width rows = **22,720 bytes** — and the buffer at 0x10190 holds **10,240** (one 160×32
   band). `janela()` has no size guard (loop at `0x01E3AD8E`), so the excess landed on the text
   buffer, the global base and the redraw flags.
2. **The highlight not showing** was the wrong variable: `tx_ab` (`0x14B84`, the setting stored in
   data flash) instead of **`b[0x15E04]`**, the screen state the firmware itself consults.

The hook moved into **three windows** (name+frequency at `0x01E4B270`, signal bar at `0x01E41468`,
channel number at `0x01E4B314`), without touching the geometry.

**Tested on the radio:** it boots, switches A to B and **no longer resets** — the overflow really was
fixed, and that part is settled. But the highlight was still wrong: green only in the signal bar
background and only when changing channel with the arrow.

**A method mistake worth recording:** those three sites were picked from a *partial* survey of the
screen, which stopped at the partial updates and never reached the full redraw or the text routines.
Both causes are in v15, above.

## v13 — Oct 24 — selected-VFO highlight ⚠️ **known problem**

- **Highlight of the selected VFO block** (hook at `0x01E41468`, the call that paints the signal
  bar row).
- **`ZONE` and `Zone Or Channel` removed** from the menu (by request), giving back 56 bytes of
  table.
- `setor_livre` dropped from the cable write path (the area is provably exclusive already).

**Observed during testing, not yet fixed:**

1. The radio boots and switches from A to B normally.
2. The highlight **does not show**: both sides stay black.
3. **The radio resets** when changing channel with the arrow on the highlighted side — same
   behaviour on A and on B.

The cause has **not been determined**. The survey of which routine draws each part of the main
screen is in [mapa-da-tela.md](mapa-da-tela.md); until that closes with evidence from the
disassembly, there is no v14.

**Fixed in v14** (above). v12 remains the last version actually tested on the radio.

## v12 — Oct 24 — 24-bit cable, read and write

- Extended cable command: **bit 7 of the size byte** turns on a 24-bit address, 64-byte block.
  Reads reach the whole chip; writes only `0xC1000..0xD1FFF`.
- A single hook serves both commands, because `'R'` and `'W'` call **the same routine**
  (`0x01E43970`, 0 reads / 1 writes).
- Validated on the radio: `BNK3` read at `0xC1000`, writes verified byte for byte, the guard
  refusing an address outside the area, and the user's own banks read back with matching
  checksums.
- Space: record markers became two `u16`s compared in two accesses, and the marker is now derived
  from the address — 70 bytes saved, stored format unchanged.

**It fixed two mistakes from v11:** the cable packet base is `0x16671` (not `0x16691`), and the
handler fires with **4** bytes, so a 5-byte packet cannot work — the extra byte also poisoned the
next command.

## v11 — Oct 24 — first attempt at extended reads ❌

Five-byte packet. It did not work (see above) and jammed the cable until the radio was
power-cycled.

## v10 — Oct 24 — leaving the text editor

Saving a bank name left the keyboard's `abc` stuck in the menu header: the two calls `CH-NAME`
makes when it finishes (`0x01E3ACBA(2)` and `0x01E3C7AA`) were missing.

## v9 — Oct 24 — signal bar during scan

While scanning, the bar froze at the level of the last channel found and the channel number drifted
from the name: the call that advances the channel (`0x01E46EB6`) never marked the screen dirty.

## v8 — Oct 23 — banks moved to `0xC1000` (end of the white band)

The boot image lives at `0x10000` — exactly where the banks were being written. Erasing the header
sector and bank 1's sector ate the top lines of the logo (erased flash reads 0xFF, which is white
in 16 bits). Banks moved to `0xC1000`, plus the `setor_livre` guard, which only writes into an
erased sector or one already ours.

## v7 and earlier — Oct 22–23 — the feature

- 16 banks, 12-character names, a channel in as many banks as you like, several enabled at once.
- Filter rewriting the two bitmaps the firmware already uses, without changing any firmware
  function.
- Hierarchical menu: `BANK`, `BANK NAME`, `BANK CH`, together where the zone entries were.
- Menu arrows inverted and 25 English strings revised (version `V1.0T`).

Mistakes fixed along the way, each with an identified cause:

| Symptom | Cause |
|---|---|
| Radio would not boot | The blob was written in plain into an area the SFC decrypts by address |
| Menu value always wrong | The menu value lives at `0x14BFC`, not at the address assumed before |
| Scratched screen, failing checksum | `0x10190` is **video memory**, not a sector buffer |
| White band on the logo | Banks written over the boot image (`0x10000`) |

## Screen diagnostics — Oct 24

Three diagnostic firmwares were flashed to find which call paints which part of the screen (the
firmware has no symbols and the coordinates change with the selected VFO):

1. **diag** — two candidate bands in different colours. Result: the signal bar row is painted by
   `0x01E41468`; the other candidate never shows on that screen.
2. **diag2** — **boot loop**. It patched 23 "colour loads" at once; at `0x01E45ED8` that register
   zeroes a 15-byte buffer before becoming the colour, and at `0x01E3C156`/`0x01E3C17E` it becomes
   the call's `x0`. Recovered through the PTT2 + shortcut key combo.
3. **diag3** — 12 sites, each checked in the disassembly. Result: on the dual-VFO screen only the
   bar row goes through `janela()`; name and frequency get their background inside the text
   routine.

**Lesson kept:** patching a constant mid-code requires looking at the register first — if the load
is not adjacent to its use, it probably serves something else too.
