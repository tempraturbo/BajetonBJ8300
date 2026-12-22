package com.tempraturbo.compra;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;

import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.AcknowledgePurchaseResponseListener;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClient.BillingResponseCode;
import com.android.billingclient.api.BillingClient.ProductType;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.ProductDetailsResponseListener;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.PurchasesResponseListener;
import com.android.billingclient.api.PurchasesUpdatedListener;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryProductDetailsResult;
import com.android.billingclient.api.QueryPurchasesParams;

import java.util.Collections;
import java.util.List;

/**
 * A compra unica do app (um produto que nao se consome) pelo Google Play Billing, atras de poucos metodos estaticos,
 * para o Delphi chamar por JNI. Tudo roda na thread de interface do Android.
 *
 * Quem diz se a pessoa tem o produto e a Play (a consulta, a cada volta do app a frente): a compra feita noutro
 * aparelho, a aprovada depois e a devolvida chegam por ela. Uma compra que nao se confirma (acknowledge) em 3 dias a
 * Play devolve sozinha: a confirmacao e pedida na hora e de novo em cada consulta, ate dar certo.
 */
public final class Compra {

    /** codigo 0: o produto existe, e texto e o preco como a Play o escreve; senao, o BillingResponseCode. */
    public static final int EVENTO_PRODUTO = 1;
    /** A resposta de cada consulta: codigo 0 nao tem, 1 tem, 2 pagamento pendente, -1 a Play nao respondeu. */
    public static final int EVENTO_TEM = 2;
    /** O fim da tela de compra: codigo 0 comprou, 1 pagamento pendente, 2 desistiu, 3 falhou (texto diz por que). */
    public static final int EVENTO_COMPRA = 3;

    private static final String TAG = "Compra";
    private static final Handler tela = new Handler(Looper.getMainLooper());

    private static volatile CompraListener listener;
    private static BillingClient cliente;
    private static String produto;
    private static volatile ProductDetails detalhes;    // a resposta pode vir de outra thread
    private static boolean ligando;

    private Compra() {
    }

    public static void setListener(CompraListener l) {
        listener = l;
    }

    /** Liga na Play (uma vez) e consulta o produto e a compra. Chamar na abertura e a cada volta do app a frente. */
    public static void consulta(final Activity a, final String id) {
        if (a == null)
            return;
        tela.post(new Runnable() {
            @Override
            public void run() {
                try {
                    consultaNaTela(a, id);
                } catch (RuntimeException e) {
                    semResposta(BillingResponseCode.ERROR, e.toString());
                }
            }
        });
    }

    /** Abre a tela de compra da Play. Termina sempre num EVENTO_COMPRA. */
    public static void compra(final Activity a) {
        if (a == null)
            return;
        tela.post(new Runnable() {
            @Override
            public void run() {
                try {
                    if (cliente == null || detalhes == null) {
                        avisa(EVENTO_COMPRA, 3, "");
                        return;
                    }
                    BillingFlowParams.ProductDetailsParams.Builder p =
                        BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(detalhes);
                    ProductDetails.OneTimePurchaseOfferDetails o = detalhes.getOneTimePurchaseOfferDetails();
                    if (o != null && o.getOfferToken() != null && o.getOfferToken().length() > 0)
                        p.setOfferToken(o.getOfferToken());
                    BillingResult r = cliente.launchBillingFlow(a, BillingFlowParams.newBuilder()
                        .setProductDetailsParamsList(Collections.singletonList(p.build())).build());
                    if (r.getResponseCode() != BillingResponseCode.OK)
                        terminou(r, null);
                } catch (RuntimeException e) {
                    avisa(EVENTO_COMPRA, 3, e.toString());
                }
            }
        });
    }

    private static void avisa(final int evento, final int codigo, final String texto) {
        // as respostas do Billing podem vir de outra thread
        tela.post(new Runnable() {
            @Override
            public void run() {
                CompraListener l = listener;
                if (l != null)
                    l.onCompraEvento(evento, codigo, texto == null ? "" : texto);
            }
        });
    }

    private static void semResposta(int codigo, String texto) {
        avisa(EVENTO_PRODUTO, codigo, texto);
        avisa(EVENTO_TEM, -1, texto);
    }

    private static void consultaNaTela(Activity a, String id) {
        produto = id;
        if (cliente == null)
            cliente = BillingClient.newBuilder(a.getApplicationContext())
                .setListener(new PurchasesUpdatedListener() {
                    @Override
                    public void onPurchasesUpdated(BillingResult r, List<Purchase> compras) {
                        terminou(r, compras);
                    }
                })
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .enableAutoServiceReconnection()
                .build();
        if (ligando)
            return;     // a resposta desta conexao serve; e o isReady ja diz que sim nela, com a reconexao automatica
        if (cliente.isReady()) {
            pergunta();
            return;
        }
        ligando = true;
        cliente.startConnection(new BillingClientStateListener() {
            @Override
            public void onBillingSetupFinished(BillingResult r) {
                ligando = false;
                if (r.getResponseCode() == BillingResponseCode.OK)
                    pergunta();
                else
                    semResposta(r.getResponseCode(), r.getDebugMessage());
            }

            @Override
            public void onBillingServiceDisconnected() {
                ligando = false;    // a proxima consulta liga de novo
            }
        });
    }

    private static void pergunta() {
        cliente.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(ProductType.INAPP).build(),
            new PurchasesResponseListener() {
                @Override
                public void onQueryPurchasesResponse(BillingResult r, List<Purchase> compras) {
                    if (r.getResponseCode() == BillingResponseCode.OK)
                        avisa(EVENTO_TEM, estado(compras), "");
                    else
                        avisa(EVENTO_TEM, -1, r.getDebugMessage());
                }
            });
        if (detalhes != null)
            return;     // o preco ja veio nesta abertura
        cliente.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(
            Collections.singletonList(QueryProductDetailsParams.Product.newBuilder()
                .setProductId(produto).setProductType(ProductType.INAPP).build())).build(),
            new ProductDetailsResponseListener() {
                @Override
                public void onProductDetailsResponse(BillingResult r, QueryProductDetailsResult achados) {
                    List<ProductDetails> l = achados.getProductDetailsList();
                    if (r.getResponseCode() != BillingResponseCode.OK) {
                        avisa(EVENTO_PRODUTO, r.getResponseCode(), r.getDebugMessage());
                    } else if (l.isEmpty() || l.get(0).getOneTimePurchaseOfferDetails() == null) {
                        avisa(EVENTO_PRODUTO, BillingResponseCode.ITEM_UNAVAILABLE, "");
                    } else {
                        detalhes = l.get(0);
                        avisa(EVENTO_PRODUTO, 0, detalhes.getOneTimePurchaseOfferDetails().getFormattedPrice());
                    }
                }
            });
    }

    /** 1 tem, 2 pagamento pendente, 0 nao tem; e confirma a que ainda nao foi confirmada. */
    private static int estado(List<Purchase> compras) {
        int e = 0;
        if (compras != null)
            for (Purchase c : compras) {
                if (!c.getProducts().contains(produto))
                    continue;
                if (c.getPurchaseState() == Purchase.PurchaseState.PURCHASED) {
                    if (!c.isAcknowledged())
                        cliente.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder()
                            .setPurchaseToken(c.getPurchaseToken()).build(),
                            new AcknowledgePurchaseResponseListener() {
                                @Override
                                public void onAcknowledgePurchaseResponse(BillingResult r) {
                                    if (r.getResponseCode() != BillingResponseCode.OK)
                                        Log.w(TAG, "acknowledge: " + r);   // a proxima consulta tenta de novo
                                }
                            });
                    return 1;
                }
                if (c.getPurchaseState() == Purchase.PurchaseState.PENDING)
                    e = 2;
            }
        return e;
    }

    /** O fim da tela de compra, e tambem uma compra que se completou com o app aberto (a pendente aprovada). */
    private static void terminou(BillingResult r, List<Purchase> compras) {
        switch (r.getResponseCode()) {
            case BillingResponseCode.OK:
                int e = estado(compras);
                if (e != 0)
                    avisa(EVENTO_COMPRA, e - 1, "");
                break;
            case BillingResponseCode.USER_CANCELED:
                avisa(EVENTO_COMPRA, 2, "");
                break;
            case BillingResponseCode.ITEM_ALREADY_OWNED:
                avisa(EVENTO_COMPRA, 0, "");
                pergunta();     // confirma, se faltava
                break;
            default:
                avisa(EVENTO_COMPRA, 3, r.getDebugMessage());
        }
    }
}
