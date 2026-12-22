package com.tempraturbo.admob;

/**
 * Tudo o que o AdMob conta ao app chega por aqui, na thread de interface do
 * Android. O lado Delphi implementa esta interface (TJavaLocal) e repassa
 * para a thread principal dele.
 *
 * slot: o numero que o app deu ao anuncio em load/showBanner; -1 nos eventos
 * que nao sao de um anuncio (consentimento, inicializacao).
 * code: o codigo de erro do AdMob; no EVENT_REWARD, a quantidade; no
 * EVENT_LOADED de um banner, a altura em pixels; no EVENT_CONSENT, 1 quando
 * ja se pode pedir anuncio.
 * message: o texto do erro; no EVENT_REWARD, o tipo da recompensa.
 */
public interface AdMobListener {
    void onAdMobEvent(int slot, int event, int code, String message);
}
