unit UAdMob;

{
  Google Mobile Ads (AdMob) para FMX no Android, sobre a ponte Java de
  java\src\com\tempraturbo\admob (ponte.jar, pelo prepara.ps1). Todo formato de tela cheia
  (App Open, intersticial, premiado, intersticial premiado), banner e o
  consentimento do UMP (Europa/Reino Unido).

  Cada anúncio mora num slot (0..MaxSlots-1) que o app escolhe. Os eventos
  chegam SEMPRE na thread principal. Fora do Android a classe existe e não faz
  nada (IsLoaded = False, Show = False), para o app compilar e rodar no
  Windows.

  Uso típico:
    AdMob := TAdMob.Create;
    AdMob.OnConsent := ...;        // depois do consentimento, Initialize
    AdMob.RequestConsent;
    ...
    AdMob.Load(SLOT_INTERSTICIAL, TAdMobFormat.Interstitial, ID);
    if not AdMob.Show(SLOT_INTERSTICIAL) then SegueSemAnuncio;
}

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils, System.Classes
{$IFDEF ANDROID}
  , Androidapi.JNIBridge, Androidapi.JNI.JavaTypes, Androidapi.JNI.App
{$ENDIF};

type
  TAdMobFormat = (AppOpen, Interstitial, Rewarded, RewardedInterstitial);

  /// Onde o UMP finge estar, nos aparelhos de teste: Real é onde o aparelho está.
  TAdMobDebugGeography = (Real, EEA, NotEEA);

  TAdMobSlotEvent = procedure(Sender: TObject; ASlot: Integer) of object;
  TAdMobErrorEvent = procedure(Sender: TObject; ASlot, ACode: Integer;
    const AMessage: string) of object;
  TAdMobRewardEvent = procedure(Sender: TObject; ASlot, AAmount: Integer;
    const AType: string) of object;
  TAdMobConsentEvent = procedure(Sender: TObject; ACanRequestAds: Boolean;
    const AError: string) of object;
  TAdMobBannerEvent = procedure(Sender: TObject; ASlot: Integer;
    AHeight: Single) of object;

  TAdMob = class
  public const
    MaxSlots = 16;
  private
    class var FAtual: TAdMob;
  private
    FInitialized: Boolean;
    FOnConsent: TAdMobConsentEvent;
    FOnPrivacyOptionsClosed: TAdMobConsentEvent;
    FOnInitialized: TNotifyEvent;
    FOnLoaded: TAdMobSlotEvent;
    FOnFailedToLoad: TAdMobErrorEvent;
    FOnShowed: TAdMobSlotEvent;
    FOnFailedToShow: TAdMobErrorEvent;
    FOnDismissed: TAdMobSlotEvent;
    FOnImpression: TAdMobSlotEvent;
    FOnClicked: TAdMobSlotEvent;
    FOnReward: TAdMobRewardEvent;
    FOnBannerLoaded: TAdMobBannerEvent;
{$IFDEF ANDROID}
    // como interface: o ouvinte é contado por referência (TJavaLocal), e
    // guardado como classe ele seria liberado logo depois do setListener
    FListener: IInterface;
{$ENDIF}
    procedure Despachar(ASlot, AEvento, ACodigo: Integer; const AMensagem: string);
  public
    constructor Create;
    destructor Destroy; override;

    /// Pergunta ao Google se precisa de consentimento e, se precisar, mostra o
    /// formulário. Termina sempre em OnConsent. Pode ser chamado a cada abertura.
    procedure RequestConsent(ADebugGeography: TAdMobDebugGeography = TAdMobDebugGeography.Real;
      const ATestDeviceHashedId: string = '');
    /// Inicia o SDK (OnInitialized ao fim). ATestDeviceIds: ids separados por vírgula.
    procedure Initialize(const ATestDeviceIds: string = '');
    function CanRequestAds: Boolean;
    /// Quando True, o app tem de oferecer "Privacidade" (ShowPrivacyOptions).
    function PrivacyOptionsRequired: Boolean;
    procedure ShowPrivacyOptions;

    /// Carrega um anúncio de tela cheia; nada faz se o slot já tem um válido
    /// ou está carregando. Termina em OnLoaded ou OnFailedToLoad.
    procedure Load(ASlot: Integer; AFormat: TAdMobFormat; const AUnitId: string);
    /// Há um anúncio carregado e dentro da validade (4 h o App Open, 1 h os outros).
    function IsLoaded(ASlot: Integer): Boolean;
    function IsLoading(ASlot: Integer): Boolean;
    /// False: não havia anúncio, nada aparece. True: o desfecho vem em
    /// OnShowed/OnDismissed ou OnFailedToShow. Um anúncio é de um uso só.
    function Show(ASlot: Integer): Boolean;

    /// Banner adaptativo ancorado em cima ou embaixo, por cima do app.
    /// OnBannerLoaded traz a altura que ele ocupa, para recuar o conteúdo.
    procedure ShowBanner(ASlot: Integer; const AUnitId: string; ATop: Boolean = False);
    procedure HideBanner(ASlot: Integer);

    property Initialized: Boolean read FInitialized;
    property OnConsent: TAdMobConsentEvent read FOnConsent write FOnConsent;
    property OnPrivacyOptionsClosed: TAdMobConsentEvent read FOnPrivacyOptionsClosed
      write FOnPrivacyOptionsClosed;
    property OnInitialized: TNotifyEvent read FOnInitialized write FOnInitialized;
    property OnLoaded: TAdMobSlotEvent read FOnLoaded write FOnLoaded;
    property OnFailedToLoad: TAdMobErrorEvent read FOnFailedToLoad write FOnFailedToLoad;
    property OnShowed: TAdMobSlotEvent read FOnShowed write FOnShowed;
    property OnFailedToShow: TAdMobErrorEvent read FOnFailedToShow write FOnFailedToShow;
    property OnDismissed: TAdMobSlotEvent read FOnDismissed write FOnDismissed;
    property OnImpression: TAdMobSlotEvent read FOnImpression write FOnImpression;
    property OnClicked: TAdMobSlotEvent read FOnClicked write FOnClicked;
    property OnReward: TAdMobRewardEvent read FOnReward write FOnReward;
    property OnBannerLoaded: TAdMobBannerEvent read FOnBannerLoaded write FOnBannerLoaded;
  end;

implementation

{$IFDEF ANDROID}
uses
  Androidapi.Helpers;
{$ENDIF}

const
  // os mesmos números de AdMob.java
  EVENT_CONSENT = 1;
  EVENT_INITIALIZED = 2;
  EVENT_LOADED = 3;
  EVENT_FAILED_TO_LOAD = 4;
  EVENT_SHOWED = 5;
  EVENT_FAILED_TO_SHOW = 6;
  EVENT_DISMISSED = 7;
  EVENT_IMPRESSION = 8;
  EVENT_CLICKED = 9;
  EVENT_REWARD = 10;
  EVENT_PRIVACY_OPTIONS_CLOSED = 11;

{$IFDEF ANDROID}
type
  [JavaSignature('com/tempraturbo/admob/AdMobListener')]
  JAdMobListener = interface(IJavaInstance)
    ['{3B6C62D4-B9A1-43DA-9C0A-D41CB903089B}']
    procedure onAdMobEvent(slot: Integer; event: Integer; code: Integer; msg: JString); cdecl;
  end;

  JAdMobClass = interface(JObjectClass)
    ['{B5F6AF97-0E0C-4B83-836E-7AB282939320}']
    {class} procedure setListener(l: JAdMobListener); cdecl;
    {class} procedure requestConsent(a: JActivity; debugGeography: Integer;
      testDeviceHashedId: JString); cdecl;
    {class} function canRequestAds(a: JActivity): Boolean; cdecl;
    {class} function isPrivacyOptionsRequired(a: JActivity): Boolean; cdecl;
    {class} procedure showPrivacyOptions(a: JActivity); cdecl;
    {class} procedure initialize(a: JActivity; testDeviceIds: JString); cdecl;
    {class} procedure load(a: JActivity; slot: Integer; format: Integer; unitId: JString); cdecl;
    {class} function isLoaded(slot: Integer): Boolean; cdecl;
    {class} function isLoading(slot: Integer): Boolean; cdecl;
    {class} function show(a: JActivity; slot: Integer): Boolean; cdecl;
    {class} procedure showBanner(a: JActivity; slot: Integer; unitId: JString; top: Boolean); cdecl;
    {class} procedure hideBanner(a: JActivity; slot: Integer); cdecl;
  end;

  [JavaSignature('com/tempraturbo/admob/AdMob')]
  JAdMob = interface(JObject)
    ['{74B0CAAB-463F-4854-90E8-009106B2FE0B}']
  end;
  TJAdMob = class(TJavaGenericImport<JAdMobClass, JAdMob>);

  TAdMobListener = class(TJavaLocal, JAdMobListener)
  public
    procedure onAdMobEvent(slot: Integer; event: Integer; code: Integer; msg: JString); cdecl;
  end;

procedure TAdMobListener.onAdMobEvent(slot, event, code: Integer; msg: JString);
var
  Mensagem: string;
begin
  // Chega na thread de interface do Android; o JString se lê aqui, e o resto
  // vai para a thread principal. Um evento que chegue depois de o TAdMob ser
  // liberado é descartado lá (FAtual).
  Mensagem := JStringToString(msg);
  TThread.Queue(nil,
    procedure
    begin
      if TAdMob.FAtual <> nil then
        TAdMob.FAtual.Despachar(slot, event, code, Mensagem);
    end);
end;
{$ENDIF}

{ TAdMob }

constructor TAdMob.Create;
{$IFDEF ANDROID}
var
  Ouvinte: JAdMobListener;
{$ENDIF}
begin
  inherited Create;
  // A ponte Java tem um ouvinte só: o TAdMob mais novo é o que recebe.
  FAtual := Self;
{$IFDEF ANDROID}
  Ouvinte := TAdMobListener.Create;
  FListener := Ouvinte;
  TJAdMob.JavaClass.setListener(Ouvinte);
{$ENDIF}
end;

destructor TAdMob.Destroy;
begin
  if FAtual = Self then
  begin
    FAtual := nil;
{$IFDEF ANDROID}
    TJAdMob.JavaClass.setListener(nil);
{$ENDIF}
  end;
  inherited;
end;

procedure TAdMob.Despachar(ASlot, AEvento, ACodigo: Integer; const AMensagem: string);
{$IFDEF ANDROID}
var
  Densidade: Single;
{$ENDIF}
begin
  case AEvento of
    EVENT_CONSENT:
      if Assigned(FOnConsent) then
        FOnConsent(Self, ACodigo = 1, AMensagem);
    EVENT_PRIVACY_OPTIONS_CLOSED:
      if Assigned(FOnPrivacyOptionsClosed) then
        FOnPrivacyOptionsClosed(Self, ACodigo = 1, AMensagem);
    EVENT_INITIALIZED:
      begin
        FInitialized := ACodigo = 0;
        if Assigned(FOnInitialized) then
          FOnInitialized(Self);
      end;
    EVENT_LOADED:
      // banner: ACodigo é a altura em pixels; tela cheia: 0
      if ACodigo > 0 then
      begin
        if Assigned(FOnBannerLoaded) then
        begin
{$IFDEF ANDROID}
          Densidade := TAndroidHelper.Context.getResources.getDisplayMetrics.density;
          FOnBannerLoaded(Self, ASlot, ACodigo / Densidade);
{$ENDIF}
        end;
      end
      else if Assigned(FOnLoaded) then
        FOnLoaded(Self, ASlot);
    EVENT_FAILED_TO_LOAD:
      if Assigned(FOnFailedToLoad) then
        FOnFailedToLoad(Self, ASlot, ACodigo, AMensagem);
    EVENT_SHOWED:
      if Assigned(FOnShowed) then
        FOnShowed(Self, ASlot);
    EVENT_FAILED_TO_SHOW:
      if Assigned(FOnFailedToShow) then
        FOnFailedToShow(Self, ASlot, ACodigo, AMensagem);
    EVENT_DISMISSED:
      if Assigned(FOnDismissed) then
        FOnDismissed(Self, ASlot);
    EVENT_IMPRESSION:
      if Assigned(FOnImpression) then
        FOnImpression(Self, ASlot);
    EVENT_CLICKED:
      if Assigned(FOnClicked) then
        FOnClicked(Self, ASlot);
    EVENT_REWARD:
      if Assigned(FOnReward) then
        FOnReward(Self, ASlot, ACodigo, AMensagem);
  end;
end;

procedure TAdMob.RequestConsent(ADebugGeography: TAdMobDebugGeography;
  const ATestDeviceHashedId: string);
{$IFDEF ANDROID}
const
  // ConsentDebugSettings.DebugGeography
  GEOGRAFIA: array[TAdMobDebugGeography] of Integer = (0, 1, 2);
begin
  TJAdMob.JavaClass.requestConsent(TAndroidHelper.Activity, GEOGRAFIA[ADebugGeography],
    StringToJString(ATestDeviceHashedId));
end;
{$ELSE}
begin
  // fora do Android não há anúncio, nem o que consentir
  TThread.ForceQueue(nil,
    procedure
    begin
      if FAtual = Self then
        Despachar(-1, EVENT_CONSENT, 0, '');
    end);
end;
{$ENDIF}

procedure TAdMob.Initialize(const ATestDeviceIds: string);
begin
{$IFDEF ANDROID}
  TJAdMob.JavaClass.initialize(TAndroidHelper.Activity, StringToJString(ATestDeviceIds));
{$ENDIF}
end;

function TAdMob.CanRequestAds: Boolean;
begin
{$IFDEF ANDROID}
  Result := TJAdMob.JavaClass.canRequestAds(TAndroidHelper.Activity);
{$ELSE}
  Result := False;
{$ENDIF}
end;

function TAdMob.PrivacyOptionsRequired: Boolean;
begin
{$IFDEF ANDROID}
  Result := TJAdMob.JavaClass.isPrivacyOptionsRequired(TAndroidHelper.Activity);
{$ELSE}
  Result := False;
{$ENDIF}
end;

procedure TAdMob.ShowPrivacyOptions;
begin
{$IFDEF ANDROID}
  TJAdMob.JavaClass.showPrivacyOptions(TAndroidHelper.Activity);
{$ENDIF}
end;

procedure TAdMob.Load(ASlot: Integer; AFormat: TAdMobFormat; const AUnitId: string);
begin
{$IFDEF ANDROID}
  if AUnitId <> '' then
    TJAdMob.JavaClass.load(TAndroidHelper.Activity, ASlot, Ord(AFormat), StringToJString(AUnitId));
{$ENDIF}
end;

function TAdMob.IsLoaded(ASlot: Integer): Boolean;
begin
{$IFDEF ANDROID}
  Result := TJAdMob.JavaClass.isLoaded(ASlot);
{$ELSE}
  Result := False;
{$ENDIF}
end;

function TAdMob.IsLoading(ASlot: Integer): Boolean;
begin
{$IFDEF ANDROID}
  Result := TJAdMob.JavaClass.isLoading(ASlot);
{$ELSE}
  Result := False;
{$ENDIF}
end;

function TAdMob.Show(ASlot: Integer): Boolean;
begin
{$IFDEF ANDROID}
  Result := TJAdMob.JavaClass.show(TAndroidHelper.Activity, ASlot);
{$ELSE}
  Result := False;
{$ENDIF}
end;

procedure TAdMob.ShowBanner(ASlot: Integer; const AUnitId: string; ATop: Boolean);
begin
{$IFDEF ANDROID}
  if AUnitId <> '' then
    TJAdMob.JavaClass.showBanner(TAndroidHelper.Activity, ASlot, StringToJString(AUnitId), ATop);
{$ENDIF}
end;

procedure TAdMob.HideBanner(ASlot: Integer);
begin
{$IFDEF ANDROID}
  TJAdMob.JavaClass.hideBanner(TAndroidHelper.Activity, ASlot);
{$ENDIF}
end;

end.
