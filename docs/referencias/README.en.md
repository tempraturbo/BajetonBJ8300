# References

Third-party documents used to study the firmware, kept here so we do not depend on links that may
disappear, one folder per chip (and the SSTV one, per subject). They belong to their manufacturers or authors (their
copyright). The BK4819 ones came from public repositories of the Quansheng UV-K5 community, which uses the same radio
chip as the BJ-8300.

[Português](README.md)

## BK4819 (`bk4819/`)

| File | What it is | Source |
|---|---|---|
| `BK4819_Registers_V1.1.pdf` | The register list (REG-BK4819-E02 V1.1, 2022), with the table of default values | [BI4MTL/uv-k5-firmware-ta1js](https://github.com/BI4MTL/uv-k5-firmware-ta1js), `docs/bk4819/` |
| `BK4819_TRM_V1.0.pdf` | The technical reference manual (TRM-BK4819-E01 V1.0, 2022): how to use each block, with Beken's functions (`RF_SetAfResponse`, `RF_EnterFsk`...) | same |
| `BK4819V3Registers_List_20201218.pdf` | The BK4819 V3 register list, from 2020: the same fields as V1.1 | [amnemonic/Quansheng_UV-K5_Firmware](https://github.com/amnemonic/Quansheng_UV-K5_Firmware), `hardware/` |
| `BK4819_V3_Application_Note_20210428.pdf` | The BK4819 V3 application note (2021): TX and RX audio, filters (`0x2B`), FSK, MDC, VOX, squelch, AFC. The Chinese passages are lost in text extraction | same, named `BK4819(V3) Application Note 20210428.pdf` |
| `BK4819_Datasheet_V1.0.pdf` | The datasheet (Rev. 1.0, 2020): pins, block diagram, electrical characteristics. Marked "Proprietary and Confidential" by Beken, but public in the repository above, in an attachment of [piotr022/UV_K5_playground](https://github.com/piotr022/UV_K5_playground) (same bytes, named `BK4819_Datasheet_V1.01.pdf`) and on LCSC's datasheet server | same |
| `BK4819_Application_Note_V1.0.pdf` | The v1.0 application note (Sep 18, 2021, 36 pages), a different one from V3: more chapters (SELCALL, DTMF, NOAA SAME, interrupts, GPIO, crystal, frequency scan, channel spacing, digital radio, board design) and Beken's functions for each (`RF_Enter5tone`, `RF_EnterDtmf`...). The Chinese passages are lost in text extraction here too. Downloaded on Dec 2 for [section 53](../reverse-engineering.md#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics) | [nicsure.github.io/RMS880](https://nicsure.github.io/RMS880/BK4819ApplicationNote1.0.pdf), named `BK4819ApplicationNote1.0.pdf` |

The other PDFs in those repositories cover UV-K5 parts the BJ-8300 does not have (the BK1080 FM radio,
the ST7565 LCD controller, the EEPROM, transistors, regulators and the audio amplifier) and were left
out. The egzumer repositories and piotr022's have no PDFs, apart from the attachment above.

Not in any of them, and taken from code: the equalizer table (`0x54`/`0x55` and `0x75` per dB) comes
from a disabled block of `driver/bk4819.c` in
[OneOfEleven/uv-k5-firmware-custom](https://github.com/OneOfEleven/uv-k5-firmware-custom).

The measurement registers no Beken document has (`0x61`, `0x62`, `0x66`, `0x6D`, `0x6E` and bits 11:6 of `0x7E`)
come from the driver of a fagci firmware for the UV-K1, whose chip is the BK4829:
`fagci_k1-scaner_bk4829_medidores.c` is the excerpt (lines 1277 to 1336, unchanged) of `src/driver/bk4829.c` in
[fagci/k1-scaner](https://github.com/fagci/k1-scaner/blob/836303a84f5871b9c84d67637d103545e99a1be8/src/driver/bk4829.c#L1277-L1336),
at commit `836303a` (May 1, 2026), with the `0x6E` formula (Nout × 25390.625 ÷ Rout), which on the BJ matched the
measured tones ([section 53](../reverse-engineering.md#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics)).
The repository declares no license, so only the excerpt is kept here, as a quotation. The same driver, without the
formula line, is in [fagci/k1-fw](https://github.com/fagci/k1-fw/blob/4591f3f7585425863c908b27ad658d0f83cb45a0/src/driver/bk4829.c).

## Si4735 (`si4735/`)

The radio's LW, MW, SW and SSB receiver ([reverse engineering](../reverse-engineering.md): the Si4735
SSB patch at `0x01E64D40`).

| File | What it is | Source |
|---|---|---|
| `AN332_Si47xx_Programming_Guide.pdf` | The Si47xx programming guide (AN332): FM, AM, SW and LW commands and properties. SSB is not in it: it is an undocumented patch loaded into the chip | [Skyworks](https://www.skyworksinc.com/-/media/skyworks/sL/documents/public/application-notes/aN332.pdf), public |

## SSTV (`sstv/`)

The SSTV app of armel's (F4HWN) firmware for the Quansheng UV-K1 and UV-K5 V3, BK4829 radios: the only radio of the
family we found receiving SSTV, and only because their board takes RX audio to an ADC pin of the processor, which the
BJ-8300 does not have ([section 53](../reverse-engineering.md#53-sstv-through-the-receiver-and-the-bk4819s-meters-dec-2-diagnostics)).
Apache-2.0 license: both files go unchanged, with the repository's license and `NOTICE`. Downloaded on Dec 2 from
commit `83bb4dc` of [armel/uv-k1-k5v3-firmware-custom](https://github.com/armel/uv-k1-k5v3-firmware-custom/tree/83bb4dc1c441c14070b93833dd036eac1937313e/App/apps/sstv).

| File | What it is |
|---|---|
| `armel_sstv_README.md` | `App/apps/sstv/README.md`: the 14 modes, sending the logo, receiving (PA4 audio at 9.6 kHz; the frequency from the ratio `p = y1 (y0 + y2)` / `q = y1²` = 2 cos w, with no AGC; sync from the end of the pulse), the tests on the model and on the radio |
| `armel_sstv_app.c` | `App/apps/sstv/sstv_app.c`, the whole app (v0.7) |
| `LICENSE-armel-Apache-2.0.txt` | The repository's `LICENSE` |
| `NOTICE-armel.txt` | The repository's `NOTICE` |
