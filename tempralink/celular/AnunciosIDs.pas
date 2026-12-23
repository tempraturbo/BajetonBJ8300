unit AnunciosIDs;

{ Os blocos de anúncio do AdMob.

  Aqui, e no AndroidManifest.template.xml (o ID do app, com.google.android.gms.ads.APPLICATION_ID), ficam sempre os de
  TESTE do Google, que mostram "Anúncio de teste" e não rendem nada: dá para tocar neles sem risco para a conta.

  Os de verdade não vão ao repositório. O loja.ps1 os lê da pasta segredos (fora do git) e troca todos só na cópia
  temporária em que compila a versão da Play Store. Nunca tocar num anúncio dela, a não ser num aparelho de
  APARELHOS_TESTE. }

interface

const
  ANUNCIO_ABERTURA = 'ca-app-pub-3940256099942544/9257395921';     // teste
  ANUNCIO_LER = 'ca-app-pub-3940256099942544/1033173712';          // teste (tela cheia)
  ANUNCIO_GRAVAR = 'ca-app-pub-3940256099942544/1033173712';       // teste (tela cheia)
  ANUNCIO_PREMIADO = 'ca-app-pub-3940256099942544/5224354917';     // teste
  // aparelhos que recebem anúncio de teste mesmo com os IDs do app, separados por vírgula (o id de cada um aparece no
  // logcat, no primeiro pedido: "Use RequestConfiguration.Builder().setTestDeviceIds")
  APARELHOS_TESTE = '';

implementation

end.
