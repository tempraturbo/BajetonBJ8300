unit AnunciosIDs;

{ Os IDs do AdMob e do produto da Play Store.

  DEBUG: os IDs de TESTE do Google, que mostram "Anúncio de teste" e não rendem nada: dá para tocar neles sem risco para a
  conta. Ficam sempre assim.

  RELEASE: os blocos do app no AdMob, ainda por criar. Vazios, o app não pede anúncio nenhum. Nunca tocar num anúncio
  destes, a não ser num aparelho de APARELHOS_TESTE.

  O ID do APP (ca-app-pub-...~...) vai no AndroidManifest.template.xml (com.google.android.gms.ads.APPLICATION_ID): hoje é
  o de teste do Google, e na versão da Play troca junto com estes. }

interface

const
{$IFDEF DEBUG}
  ANUNCIO_TELA_CHEIA = 'ca-app-pub-3940256099942544/1033173712';   // teste
  ANUNCIO_PREMIADO = 'ca-app-pub-3940256099942544/5224354917';     // teste
{$ELSE}
  ANUNCIO_TELA_CHEIA = '';
  ANUNCIO_PREMIADO = '';
{$ENDIF}
  // aparelhos que recebem anúncio de teste mesmo com os IDs do app, separados por vírgula (o id de cada um aparece no
  // logcat, no primeiro pedido: "Use RequestConfiguration.Builder().setTestDeviceIds")
  APARELHOS_TESTE = '';
  // o produto único (não consumível) a criar na Play Console
  PRODUTO_SEM_ANUNCIOS = 'sem_anuncios';

implementation

end.
