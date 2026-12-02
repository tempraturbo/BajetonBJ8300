# Referências

Documentos de terceiros usados no estudo do firmware, guardados aqui para não depender de link que
some, uma pasta por chip (e a do SSTV, por assunto). São dos fabricantes ou dos autores (copyright deles). Os do
BK4819 vieram de repositórios públicos da comunidade do Quansheng UV-K5, que usa o mesmo chip de rádio do BJ-8300.

[English](README.en.md)

## BK4819 (`bk4819/`)

| Arquivo | O que é | De onde veio |
|---|---|---|
| `BK4819_Registers_V1.1.pdf` | A lista de registradores (REG-BK4819-E02 V1.1, 2022), com a tabela dos valores padrão | [BI4MTL/uv-k5-firmware-ta1js](https://github.com/BI4MTL/uv-k5-firmware-ta1js), `docs/bk4819/` |
| `BK4819_TRM_V1.0.pdf` | O manual de referência técnica (TRM-BK4819-E01 V1.0, 2022): como usar cada bloco, com as funções da Beken (`RF_SetAfResponse`, `RF_EnterFsk`...) | idem |
| `BK4819V3Registers_List_20201218.pdf` | A lista de registradores do BK4819 V3, de 2020: os mesmos campos da V1.1 | [amnemonic/Quansheng_UV-K5_Firmware](https://github.com/amnemonic/Quansheng_UV-K5_Firmware), `hardware/` |
| `BK4819_V3_Application_Note_20210428.pdf` | A nota de aplicação do BK4819 V3 (2021): áudio de TX e RX, filtros (`0x2B`), FSK, MDC, VOX, squelch, AFC. Os trechos em chinês se perdem na extração de texto | idem, com o nome `BK4819(V3) Application Note 20210428.pdf` |
| `BK4819_Datasheet_V1.0.pdf` | O datasheet (Rev. 1.0, 2020): pinos, diagrama de blocos, características elétricas. Marcado "Proprietary and Confidential" pela Beken, mas público no repositório acima, num anexo do [piotr022/UV_K5_playground](https://github.com/piotr022/UV_K5_playground) (mesmos bytes, com o nome `BK4819_Datasheet_V1.01.pdf`) e no servidor de datasheets da LCSC | idem |
| `BK4819_Application_Note_V1.0.pdf` | A nota de aplicação v1.0 (18/09/2021, 36 páginas), outra que não a V3: mais capítulos (SELCALL, DTMF, NOAA SAME, interrupções, GPIO, cristal, varredura de frequência, espaçamento de canal, rádio digital, projeto de placa) e as funções da Beken de cada um (`RF_Enter5tone`, `RF_EnterDtmf`...). Os trechos em chinês também se perdem na extração. Baixada em 02/12 para a [seção 53](../engenharia-reversa.md#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212) | [nicsure.github.io/RMS880](https://nicsure.github.io/RMS880/BK4819ApplicationNote1.0.pdf), com o nome `BK4819ApplicationNote1.0.pdf` |

Os outros PDFs desses repositórios são de peças do UV-K5 que o BJ-8300 não tem (o rádio FM BK1080,
o controlador de LCD ST7565, a EEPROM, transistores, reguladores e o amplificador de áudio) e ficaram
de fora. Os repositórios do egzumer e o do piotr022 não têm PDF, fora o anexo citado.

O que não está em nenhum deles e foi tirado de código: a tabela do equalizador (`0x54`/`0x55` e
`0x75` por dB) vem de um bloco desligado do `driver/bk4819.c` do
[OneOfEleven/uv-k5-firmware-custom](https://github.com/OneOfEleven/uv-k5-firmware-custom).

Os registradores de medição que nenhum documento da Beken traz (`0x61`, `0x62`, `0x66`, `0x6D`, `0x6E` e os bits 11:6
do `0x7E`) vêm do driver de um firmware do fagci para o UV-K1, cujo chip é o BK4829:
`fagci_k1-scaner_bk4829_medidores.c` é o trecho (as linhas 1277 a 1336, sem mudança) do `src/driver/bk4829.c` do
[fagci/k1-scaner](https://github.com/fagci/k1-scaner/blob/836303a84f5871b9c84d67637d103545e99a1be8/src/driver/bk4829.c#L1277-L1336),
no commit `836303a` (01/05/2026), com a fórmula do `0x6E` (Nout × 25390,625 ÷ Rout), que no BJ bateu com os tons
medidos ([seção 53](../engenharia-reversa.md#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212)).
O repositório não declara licença, então só o trecho fica aqui, como citação. O mesmo driver, sem a linha da fórmula,
está no [fagci/k1-fw](https://github.com/fagci/k1-fw/blob/4591f3f7585425863c908b27ad658d0f83cb45a0/src/driver/bk4829.c).

## Si4735 (`si4735/`)

O receptor de LW, MW, SW e SSB do rádio
([engenharia reversa](../engenharia-reversa.md): o remendo de SSB do Si4735 em `0x01E64D40`).

| Arquivo | O que é | De onde veio |
|---|---|---|
| `AN332_Si47xx_Programming_Guide.pdf` | O guia de programação dos Si47xx (AN332): comandos e propriedades de FM, AM, SW e LW. O SSB não está nele: é um remendo não documentado, carregado no chip | [Skyworks](https://www.skyworksinc.com/-/media/skyworks/sL/documents/public/application-notes/aN332.pdf), público |

## SSTV (`sstv/`)

O app de SSTV do firmware do armel (F4HWN) para o Quansheng UV-K1 e o UV-K5 V3, rádios de BK4829: o único rádio da
família que achamos recebendo SSTV, e só porque a placa deles leva o áudio de RX a um pino de ADC do processador, que no
BJ-8300 não existe ([seção 53](../engenharia-reversa.md#53-o-sstv-pelo-receptor-e-os-medidores-do-bk4819-diagnósticos-de-0212)).
Licença Apache-2.0: os dois arquivos vão sem mudança, com a licença e o `NOTICE` do repositório. Baixados em 02/12 do
commit `83bb4dc` do [armel/uv-k1-k5v3-firmware-custom](https://github.com/armel/uv-k1-k5v3-firmware-custom/tree/83bb4dc1c441c14070b93833dd036eac1937313e/App/apps/sstv).

| Arquivo | O que é |
|---|---|
| `armel_sstv_README.md` | O `App/apps/sstv/README.md`: os 14 modos, o envio do logo, a recepção (o áudio do PA4 a 9,6 kHz; a frequência pela razão `p = y1 (y0 + y2)` / `q = y1²` = 2 cos w, sem AGC; a sincronia pelo fim do pulso), os testes no modelo e no rádio |
| `armel_sstv_app.c` | O `App/apps/sstv/sstv_app.c`, o app inteiro (a v0.7) |
| `LICENSE-armel-Apache-2.0.txt` | O `LICENSE` do repositório |
| `NOTICE-armel.txt` | O `NOTICE` do repositório |
