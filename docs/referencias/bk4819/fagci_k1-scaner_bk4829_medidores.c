/* Trecho (as linhas 1277 a 1336, sem mudar nada) de src/driver/bk4829.c do fagci/k1-scaner, um firmware para o
 * Quansheng UV-K1, cujo BK4829 e da mesma familia do BK4819 do BJ-8300, no commit
 * 836303a84f5871b9c84d67637d103545e99a1be8 (01/05/2026, o ultimo que mexe no arquivo; baixado em 02/12/2026):
 * https://github.com/fagci/k1-scaner/blob/836303a84f5871b9c84d67637d103545e99a1be8/src/driver/bk4829.c#L1277-L1336
 * O codigo e do autor, e o repositorio nao declara licenca: por isso so este trecho fica aqui, como citacao.
 *
 * E a unica fonte achada para os registradores de medicao que a Beken nao documenta (0x61, 0x62, 0x66, 0x6D, 0x6E e
 * os bits 11:6 do 0x7E) e a unica com a formula do 0x6E (Freq = Nout * 25390.625 / Rout). O mesmo driver, sem a
 * linha da formula, esta no fagci/k1-fw (src/driver/bk4829.c, commit 4591f3f7585425863c908b27ad658d0f83cb45a0).
 * No BJ-8300 so o 0x6E foi conferido: docs/engenharia-reversa.md, secao 53. */


// ============================================================================
// RSSI and Signal Measurements
// ============================================================================

uint8_t BK4819_GetLnaPeakRSSI(void) { return BK4819_ReadRegister(0x62) & 0xFF; }

// signal strength after RxADC dB/1
uint8_t BK4819_GetAgcRSSI(void) {
  return (BK4819_ReadRegister(0x62) >> 8) & 0xFF;
}

// glitch Total Number within 10ms
uint8_t BK4819_GetGlitch(void) {
  return BK4819_ReadRegister(BK4819_REG_63) & 0xFF;
}

uint16_t BK4819_GetVoiceAmplitude(void) { return BK4819_ReadRegister(0x64); }

uint8_t BK4819_GetNoise(void) {
  return BK4819_ReadRegister(BK4819_REG_65) & 0x7F;
}

uint8_t BK4819_GetUpperChannelRelativePower(void) {
  return (BK4819_ReadRegister(0x66) >> 8) & 0xFF;
}

uint8_t BK4819_GetLowerChannelRelativePower(void) {
  return BK4819_ReadRegister(0x66) & 0xFF;
}

uint16_t BK4819_GetRSSI(void) {
  return BK4819_ReadRegister(BK4819_REG_67) & 0x1FF;
}

// Freq = Nout*25390.625/Rout
uint8_t BK4819_GetAfFreqOutNout(void) {
  return (BK4819_ReadRegister(0x6E) >> 9) & 0x7F;
}

uint8_t BK4819_GetAfFreqOutRout(void) {
  return (BK4819_ReadRegister(0x6E)) & 0x1FF;
}

// AF rx tx input amplitude
uint8_t BK4819_GetAfTxRx(void) {
  return BK4819_ReadRegister(BK4819_REG_6F) & 0xFF;
}

uint8_t BK4819_GetSignalPower(void) {
  return (BK4819_ReadRegister(0x7E) >> 6) & 0b111111;
}

int16_t BK4819_GetAFCValue() {
  int16_t signedAfc = (int16_t)BK4819_ReadRegister(0x6D);
  // Returns Hz, scale: 5/6 Hz per unit
  return (signedAfc * 5) / 6;
}

uint8_t BK4819_GetSNR(void) { return BK4819_ReadRegister(0x61) & 0xFF; }
