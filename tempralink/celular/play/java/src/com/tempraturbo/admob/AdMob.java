package com.tempraturbo.admob;

import android.app.Activity;
import android.os.Build;
import android.os.SystemClock;
import android.util.DisplayMetrics;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.view.WindowInsets;
import android.widget.FrameLayout;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdListener;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.AdSize;
import com.google.android.gms.ads.AdView;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.OnUserEarnedRewardListener;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.appopen.AppOpenAd;
import com.google.android.gms.ads.initialization.InitializationStatus;
import com.google.android.gms.ads.initialization.OnInitializationCompleteListener;
import com.google.android.gms.ads.interstitial.InterstitialAd;
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback;
import com.google.android.gms.ads.rewarded.RewardItem;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.gms.ads.rewardedinterstitial.RewardedInterstitialAd;
import com.google.android.gms.ads.rewardedinterstitial.RewardedInterstitialAdLoadCallback;
import com.google.android.ump.ConsentDebugSettings;
import com.google.android.ump.ConsentForm;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.FormError;
import com.google.android.ump.UserMessagingPlatform;

import androidx.work.Configuration;
import androidx.work.WorkManager;

import java.util.Arrays;

/**
 * O Google Mobile Ads inteiro atras de poucos metodos estaticos, para o Delphi
 * chamar por JNI sem implementar as classes abstratas do SDK (os callbacks do
 * AdMob sao classes, nao interfaces, e o TJavaLocal so implementa interface).
 *
 * Cada anuncio mora num "slot", um numero que o app escolhe (0..MAX_SLOTS-1),
 * com o formato dado no load. Tudo o que mexe no SDK roda na thread de
 * interface do Android, como ele exige; o estado dos slots e protegido por
 * LOCK, porque isLoaded/show sao chamados da thread do Delphi.
 *
 * Os eventos saem pelo AdMobListener (ver la o que cada campo carrega).
 */
public final class AdMob {

    public static final int FORMAT_APP_OPEN = 0;
    public static final int FORMAT_INTERSTITIAL = 1;
    public static final int FORMAT_REWARDED = 2;
    public static final int FORMAT_REWARDED_INTERSTITIAL = 3;

    public static final int EVENT_CONSENT = 1;
    public static final int EVENT_INITIALIZED = 2;
    public static final int EVENT_LOADED = 3;
    public static final int EVENT_FAILED_TO_LOAD = 4;
    public static final int EVENT_SHOWED = 5;
    public static final int EVENT_FAILED_TO_SHOW = 6;
    public static final int EVENT_DISMISSED = 7;
    public static final int EVENT_IMPRESSION = 8;
    public static final int EVENT_CLICKED = 9;
    public static final int EVENT_REWARD = 10;
    public static final int EVENT_PRIVACY_OPTIONS_CLOSED = 11;

    public static final int MAX_SLOTS = 16;

    /** Um App Open carregado vale 4 horas; os outros formatos, 1 hora (o
     * que o Google recomenda). Mostrar um vencido falha ou nao paga. */
    private static final long VALIDADE_APP_OPEN_MS = 4L * 60 * 60 * 1000;
    private static final long VALIDADE_OUTROS_MS = 60L * 60 * 1000;

    private static final String TAG = "AdMob";
    private static final Object LOCK = new Object();

    private static volatile AdMobListener listener;
    private static final Object[] anuncio = new Object[MAX_SLOTS];
    private static final int[] formato = new int[MAX_SLOTS];
    private static final long[] carregadoEm = new long[MAX_SLOTS];
    private static final boolean[] carregando = new boolean[MAX_SLOTS];
    private static final FrameLayout[] banner = new FrameLayout[MAX_SLOTS];

    private AdMob() {
    }

    public static void setListener(AdMobListener l) {
        listener = l;
    }

    private static void avisar(int slot, int event, int code, String message) {
        AdMobListener l = listener;
        if (l == null)
            return;
        try {
            l.onAdMobEvent(slot, event, code, message == null ? "" : message);
        } catch (RuntimeException e) {
            Log.w(TAG, "o listener falhou no evento " + event + ": " + e);
        }
    }

    private static boolean slotValido(int slot) {
        return slot >= 0 && slot < MAX_SLOTS;
    }

    // ---------------------------------------------------------------- consentimento

    /**
     * Pergunta ao Google se este usuario precisa consentir (Europa, Reino
     * Unido, alguns estados dos EUA) e, se precisar, mostra o formulario.
     * Termina sempre com EVENT_CONSENT: code 1 quando ja se pode pedir
     * anuncio. Pode ser chamado a cada abertura: sem nada a perguntar, ele
     * responde rapido e sem tela.
     *
     * debugGeography: um ConsentDebugSettings.DebugGeography (0 = o real);
     * so vale para os aparelhos de teste de testDeviceHashedId.
     */
    public static void requestConsent(final Activity a, final int debugGeography,
            final String testDeviceHashedId) {
        if (a == null)
            return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                final ConsentInformation ci = UserMessagingPlatform.getConsentInformation(a);
                ConsentRequestParameters.Builder p = new ConsentRequestParameters.Builder();
                if (debugGeography != 0) {
                    ConsentDebugSettings.Builder d = new ConsentDebugSettings.Builder(a)
                        .setDebugGeography(debugGeography);
                    if (testDeviceHashedId != null && testDeviceHashedId.length() > 0)
                        d.addTestDeviceHashedId(testDeviceHashedId);
                    p.setConsentDebugSettings(d.build());
                }
                try {
                    ci.requestConsentInfoUpdate(a, p.build(),
                        new ConsentInformation.OnConsentInfoUpdateSuccessListener() {
                            @Override
                            public void onConsentInfoUpdateSuccess() {
                                UserMessagingPlatform.loadAndShowConsentFormIfRequired(a,
                                    new ConsentForm.OnConsentFormDismissedListener() {
                                        @Override
                                        public void onConsentFormDismissed(FormError e) {
                                            avisar(-1, EVENT_CONSENT, ci.canRequestAds() ? 1 : 0,
                                                e == null ? "" : e.getMessage());
                                        }
                                    });
                            }
                        },
                        new ConsentInformation.OnConsentInfoUpdateFailureListener() {
                            @Override
                            public void onConsentInfoUpdateFailure(FormError e) {
                                // sem rede, por exemplo: vale o que ficou da ultima vez
                                avisar(-1, EVENT_CONSENT, ci.canRequestAds() ? 1 : 0,
                                    e == null ? "" : e.getMessage());
                            }
                        });
                } catch (RuntimeException e) {
                    avisar(-1, EVENT_CONSENT, ci.canRequestAds() ? 1 : 0, e.toString());
                }
            }
        });
    }

    public static boolean canRequestAds(Activity a) {
        try {
            return a != null && UserMessagingPlatform.getConsentInformation(a).canRequestAds();
        } catch (RuntimeException e) {
            return false;
        }
    }

    /** O usuario tem de poder rever o consentimento: quando isto da true, o
     * app mostra uma opcao de "Privacidade" que chama showPrivacyOptions. */
    public static boolean isPrivacyOptionsRequired(Activity a) {
        try {
            return a != null && UserMessagingPlatform.getConsentInformation(a)
                .getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
        } catch (RuntimeException e) {
            return false;
        }
    }

    public static void showPrivacyOptions(final Activity a) {
        if (a == null)
            return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                UserMessagingPlatform.showPrivacyOptionsForm(a,
                    new ConsentForm.OnConsentFormDismissedListener() {
                        @Override
                        public void onConsentFormDismissed(FormError e) {
                            avisar(-1, EVENT_PRIVACY_OPTIONS_CLOSED, canRequestAds(a) ? 1 : 0,
                                e == null ? "" : e.getMessage());
                        }
                    });
            }
        });
    }

    // ---------------------------------------------------------------- inicializacao

    /**
     * Inicia o SDK numa thread propria (o Google pede que nao seja na de
     * interface) e avisa com EVENT_INITIALIZED. testDeviceIds: ids de
     * aparelho de teste separados por virgula, ou vazio.
     */
    public static void initialize(final Activity a, final String testDeviceIds) {
        if (a == null)
            return;
        iniciarWorkManager(a);
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    if (testDeviceIds != null && testDeviceIds.trim().length() > 0)
                        MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
                            .setTestDeviceIds(Arrays.asList(testDeviceIds.trim().split("\\s*,\\s*")))
                            .build());
                    MobileAds.initialize(a, new OnInitializationCompleteListener() {
                        @Override
                        public void onInitializationComplete(InitializationStatus s) {
                            avisar(-1, EVENT_INITIALIZED, 0, "");
                        }
                    });
                } catch (RuntimeException e) {
                    Log.w(TAG, "initialize: " + e);
                    avisar(-1, EVENT_INITIALIZED, -1, e.toString());
                }
            }
        }, "AdMobInit").start();
    }

    /**
     * O SDK agenda trabalho pelo WorkManager. Num app Gradle ele se inicia
     * sozinho pelo provider do androidx.startup; no Delphi esse provider fica
     * desligado no manifesto (o jar do androidx.startup do Delphi nao tem
     * recursos e o provider fecharia o app), e o WorkManager comeca aqui.
     */
    private static void iniciarWorkManager(Activity a) {
        try {
            WorkManager.initialize(a.getApplicationContext(), new Configuration.Builder().build());
        } catch (IllegalStateException e) {
            // ja iniciado: nada a fazer
        } catch (RuntimeException e) {
            Log.w(TAG, "WorkManager: " + e);
        }
    }

    // ---------------------------------------------------------------- tela cheia

    /**
     * Carrega um anuncio de tela cheia no slot. Se o slot ja tem um valido ou
     * esta carregando, nao faz nada. Termina com EVENT_LOADED ou
     * EVENT_FAILED_TO_LOAD.
     */
    public static void load(final Activity a, final int slot, final int format, final String unitId) {
        if (a == null || !slotValido(slot) || format < FORMAT_APP_OPEN
                || format > FORMAT_REWARDED_INTERSTITIAL)
            return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                synchronized (LOCK) {
                    if (carregando[slot] || disponivel(slot))
                        return;
                    carregando[slot] = true;
                    formato[slot] = format;
                    anuncio[slot] = null;
                }
                AdRequest req = new AdRequest.Builder().build();
                try {
                    switch (format) {
                        case FORMAT_APP_OPEN:
                            AppOpenAd.load(a, unitId, req, new AppOpenAd.AppOpenAdLoadCallback() {
                                @Override
                                public void onAdLoaded(AppOpenAd ad) {
                                    ad.setFullScreenContentCallback(new Tela(slot));
                                    carregou(slot, ad);
                                }

                                @Override
                                public void onAdFailedToLoad(LoadAdError e) {
                                    falhou(slot, e);
                                }
                            });
                            break;
                        case FORMAT_INTERSTITIAL:
                            InterstitialAd.load(a, unitId, req, new InterstitialAdLoadCallback() {
                                @Override
                                public void onAdLoaded(InterstitialAd ad) {
                                    ad.setFullScreenContentCallback(new Tela(slot));
                                    carregou(slot, ad);
                                }

                                @Override
                                public void onAdFailedToLoad(LoadAdError e) {
                                    falhou(slot, e);
                                }
                            });
                            break;
                        case FORMAT_REWARDED:
                            RewardedAd.load(a, unitId, req, new RewardedAdLoadCallback() {
                                @Override
                                public void onAdLoaded(RewardedAd ad) {
                                    ad.setFullScreenContentCallback(new Tela(slot));
                                    carregou(slot, ad);
                                }

                                @Override
                                public void onAdFailedToLoad(LoadAdError e) {
                                    falhou(slot, e);
                                }
                            });
                            break;
                        default:
                            RewardedInterstitialAd.load(a, unitId, req,
                                new RewardedInterstitialAdLoadCallback() {
                                    @Override
                                    public void onAdLoaded(RewardedInterstitialAd ad) {
                                        ad.setFullScreenContentCallback(new Tela(slot));
                                        carregou(slot, ad);
                                    }

                                    @Override
                                    public void onAdFailedToLoad(LoadAdError e) {
                                        falhou(slot, e);
                                    }
                                });
                            break;
                    }
                } catch (RuntimeException e) {
                    synchronized (LOCK) {
                        carregando[slot] = false;
                    }
                    avisar(slot, EVENT_FAILED_TO_LOAD, -1, e.toString());
                }
            }
        });
    }

    private static void carregou(int slot, Object ad) {
        synchronized (LOCK) {
            anuncio[slot] = ad;
            carregadoEm[slot] = SystemClock.elapsedRealtime();
            carregando[slot] = false;
        }
        avisar(slot, EVENT_LOADED, 0, "");
    }

    private static void falhou(int slot, LoadAdError e) {
        synchronized (LOCK) {
            anuncio[slot] = null;
            carregando[slot] = false;
        }
        avisar(slot, EVENT_FAILED_TO_LOAD, e.getCode(), e.getMessage());
    }

    /** Ja com LOCK: tem anuncio e ele ainda nao venceu. */
    private static boolean disponivel(int slot) {
        if (anuncio[slot] == null)
            return false;
        long validade = formato[slot] == FORMAT_APP_OPEN ? VALIDADE_APP_OPEN_MS : VALIDADE_OUTROS_MS;
        if (SystemClock.elapsedRealtime() - carregadoEm[slot] < validade)
            return true;
        anuncio[slot] = null;
        return false;
    }

    public static boolean isLoaded(int slot) {
        if (!slotValido(slot))
            return false;
        synchronized (LOCK) {
            return disponivel(slot);
        }
    }

    public static boolean isLoading(int slot) {
        if (!slotValido(slot))
            return false;
        synchronized (LOCK) {
            return carregando[slot];
        }
    }

    /**
     * Mostra o anuncio do slot. Devolve false (e nao mostra nada) quando nao
     * ha um valido; com true, o desfecho chega por EVENT_SHOWED e depois
     * EVENT_DISMISSED, ou por EVENT_FAILED_TO_SHOW. O anuncio e de um uso so:
     * para o proximo, load de novo.
     */
    public static boolean show(final Activity a, final int slot) {
        if (a == null || !slotValido(slot))
            return false;
        final Object ad;
        synchronized (LOCK) {
            if (!disponivel(slot))
                return false;
            ad = anuncio[slot];
            anuncio[slot] = null;
        }
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                try {
                    if (ad instanceof AppOpenAd)
                        ((AppOpenAd) ad).show(a);
                    else if (ad instanceof InterstitialAd)
                        ((InterstitialAd) ad).show(a);
                    else if (ad instanceof RewardedAd)
                        ((RewardedAd) ad).show(a, new Recompensa(slot));
                    else if (ad instanceof RewardedInterstitialAd)
                        ((RewardedInterstitialAd) ad).show(a, new Recompensa(slot));
                } catch (RuntimeException e) {
                    avisar(slot, EVENT_FAILED_TO_SHOW, -1, e.toString());
                }
            }
        });
        return true;
    }

    private static final class Tela extends FullScreenContentCallback {
        private final int slot;

        Tela(int slot) {
            this.slot = slot;
        }

        @Override
        public void onAdShowedFullScreenContent() {
            avisar(slot, EVENT_SHOWED, 0, "");
        }

        @Override
        public void onAdDismissedFullScreenContent() {
            avisar(slot, EVENT_DISMISSED, 0, "");
        }

        @Override
        public void onAdFailedToShowFullScreenContent(AdError e) {
            avisar(slot, EVENT_FAILED_TO_SHOW, e.getCode(), e.getMessage());
        }

        @Override
        public void onAdImpression() {
            avisar(slot, EVENT_IMPRESSION, 0, "");
        }

        @Override
        public void onAdClicked() {
            avisar(slot, EVENT_CLICKED, 0, "");
        }
    }

    private static final class Recompensa implements OnUserEarnedRewardListener {
        private final int slot;

        Recompensa(int slot) {
            this.slot = slot;
        }

        @Override
        public void onUserEarnedReward(RewardItem r) {
            avisar(slot, EVENT_REWARD, r.getAmount(), r.getType());
        }
    }

    // ---------------------------------------------------------------- banner

    /**
     * Banner adaptativo ancorado, por cima da tela do app, em cima ou embaixo,
     * ja afastado das barras do sistema. EVENT_LOADED traz em code a altura
     * que ele ocupa, em pixels, para o app recuar o conteudo; hideBanner tira.
     */
    public static void showBanner(final Activity a, final int slot, final String unitId,
            final boolean top) {
        if (a == null || !slotValido(slot))
            return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                tirarBanner(slot);
                DisplayMetrics dm = a.getResources().getDisplayMetrics();
                int larguraDp = (int) (dm.widthPixels / dm.density);
                final AdSize tamanho = AdSize.getLargeAnchoredAdaptiveBannerAdSize(a, larguraDp);
                final AdView v = new AdView(a);
                v.setAdUnitId(unitId);
                v.setAdSize(tamanho);
                final FrameLayout caixa = new FrameLayout(a);
                caixa.addView(v, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER_HORIZONTAL));
                if (Build.VERSION.SDK_INT >= 30)
                    caixa.setOnApplyWindowInsetsListener(new View.OnApplyWindowInsetsListener() {
                        @Override
                        public WindowInsets onApplyWindowInsets(View view, WindowInsets wi) {
                            android.graphics.Insets i = wi.getInsets(WindowInsets.Type.systemBars());
                            view.setPadding(0, top ? i.top : 0, 0, top ? 0 : i.bottom);
                            return wi;
                        }
                    });
                v.setAdListener(new AdListener() {
                    @Override
                    public void onAdLoaded() {
                        avisar(slot, EVENT_LOADED, tamanho.getHeightInPixels(a)
                            + caixa.getPaddingTop() + caixa.getPaddingBottom(), "");
                    }

                    @Override
                    public void onAdFailedToLoad(LoadAdError e) {
                        avisar(slot, EVENT_FAILED_TO_LOAD, e.getCode(), e.getMessage());
                    }

                    @Override
                    public void onAdImpression() {
                        avisar(slot, EVENT_IMPRESSION, 0, "");
                    }

                    @Override
                    public void onAdClicked() {
                        avisar(slot, EVENT_CLICKED, 0, "");
                    }
                });
                a.addContentView(caixa, new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT,
                    top ? Gravity.TOP : Gravity.BOTTOM));
                caixa.requestApplyInsets();
                synchronized (LOCK) {
                    banner[slot] = caixa;
                }
                v.loadAd(new AdRequest.Builder().build());
            }
        });
    }

    public static void hideBanner(final Activity a, final int slot) {
        if (a == null || !slotValido(slot))
            return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                tirarBanner(slot);
            }
        });
    }

    /** Na thread de interface. */
    private static void tirarBanner(int slot) {
        FrameLayout caixa;
        synchronized (LOCK) {
            caixa = banner[slot];
            banner[slot] = null;
        }
        if (caixa == null)
            return;
        for (int i = 0; i < caixa.getChildCount(); i++)
            if (caixa.getChildAt(i) instanceof AdView)
                ((AdView) caixa.getChildAt(i)).destroy();
        ViewParent pai = caixa.getParent();
        if (pai instanceof ViewGroup)
            ((ViewGroup) pai).removeView(caixa);
    }
}
