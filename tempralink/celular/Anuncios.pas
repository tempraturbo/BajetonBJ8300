unit Anuncios;

{ Os anúncios do app do celular. As regras, que não mudam sem o dono:

  - Tela cheia: só depois de uma leitura ou de uma gravação concluída, cada uma com o seu bloco no AdMob, para se ver
    quanto rende cada uma. Na demonstração da versão da loja, nenhum.
  - Abertura: só ao abrir o app, se carregar em 5 s e a pessoa ainda não tiver tocado em nada (DesisteDaAbertura): quem
    abre pode querer falar na hora.
  - Entre dois, 3 minutos ou mais, e nenhum nas duas primeiras aberturas (RegrasAnuncio).
  - Vídeo premiado: a pessoa escolhe assistir, e fica 24 h sem anúncios (somam). Só o aviso do Google de que ele foi
    visto até o fim (Premiou) dá o prêmio: sem internet, com erro ou fechado antes, nada muda.
  - Nenhum no controle remoto nem nas mensagens, nem durante a leitura e a gravação.
  - Nada se vende no app: só o vídeo tira os anúncios.

  O consentimento (UMP: Europa, Reino Unido) é pedido antes de tudo, e sem ele não há anúncio. O de tela cheia só carrega
  quando uma leitura começa ou há uma mudança por gravar, e o vídeo só quando se toca nele. Sem internet, no lugar do de
  tela cheia entra a tela do OnSemInternet, na mesma vez que seria dele; na abertura, nada: ninguém espera para falar.

  Com o app em Debug, os anúncios são os de teste do Google, e a demonstração também os mostra. }

interface

uses
  System.SysUtils, System.Classes, System.DateUtils, System.IniFiles, System.IOUtils, System.Math, System.StrUtils,
  FMX.Types, UAdMob, RegrasAnuncio;

type
  TAnuncios = class
  private const
    SLOT_LER = 0;
    SLOT_GRAVAR = 1;
    SLOT_VIDEO = 2;
    SLOT_ABERTURA = 3;
    PRAZO_ABERTURA_MS = 5000;    // o de abertura que não carrega nisto não aparece
    PRAZO_VIDEO_MS = 15000;      // o vídeo que não carrega nisto fica para a próxima
    ESPERA_FALHA_SEG = 60;       // sem anúncio para dar: quanto esperar antes de pedir outro
    ESPERA_REDE_SEG = 10;        // sem internet, menos: o pedido nem chegou ao Google, e ela pode voltar logo
    // do AdRequest: INTERNAL_ERROR (é o que dá sem DNS, medido no JapaMala) e NETWORK_ERROR
    ERROS_DE_REDE = [0, 2];
  private
    FAdMob: TAdMob;
    FRegras: TRegrasAnuncio;
    FPediuConsentimento, FPodePedir: Boolean;
    FAberturaAte: UInt64;        // o de abertura ainda pode aparecer até aqui (GetTickCount64; 0: não pode)
    FSemRede: Boolean;           // o último pedido ao Google falhou por falta de internet
    FVemAi: Integer;             // SLOT_LER ou SLOT_GRAVAR: o anúncio dela já pode carregar (-1: nenhuma vem aí)
    FNaoAntes: TDateTime;        // o próximo pedido de tela cheia, depois de uma falha
    FEsperaVideo: Boolean;
    FViu: Boolean;
    FPrazo: TTimer;
    procedure Le;
    procedure Guarda;
    procedure MarcaUltimo;
    function PodeCarregar(Agora: TDateTime): Boolean;
    procedure Mudou;
    procedure Avisa(const S: string);
    procedure Garante;
    function Abrindo: Boolean;
    procedure Carrega;
    procedure Consentiu(Sender: TObject; Pode: Boolean; const Erro: string);
    procedure Iniciou(Sender: TObject);
    procedure Carregou(Sender: TObject; Slot: Integer);
    procedure NaoCarregou(Sender: TObject; Slot, Codigo: Integer; const Msg: string);
    procedure Fechou(Sender: TObject; Slot: Integer);
    procedure NaoMostrou(Sender: TObject; Slot, Codigo: Integer; const Msg: string);
    procedure Premiou(Sender: TObject; Slot, Quantos: Integer; const Tipo: string);
    procedure PrivacidadeFechou(Sender: TObject; Pode: Boolean; const Erro: string);
    procedure PrazoAcabou(Sender: TObject);
    procedure SemVideo;
  public
    OnMudou: TProc;              // algo que a página mostra mudou
    OnAviso: TProc<string>;      // uma mensagem para a pessoa
    OnSemInternet: TProc;        // a tela que entra no lugar do anúncio que a falta de internet não deixou carregar
    constructor Create;
    destructor Destroy; override;
    // A pessoa tocou na tela, ou o app saiu da frente: o anúncio de abertura já não aparece.
    procedure DesisteDaAbertura;
    // Uma leitura começou, ou há mudanças por gravar: o anúncio de depois dela já pode carregar.
    procedure Prepara(Leitura: Boolean);
    // A leitura ou a gravação terminou bem e a pessoa já fechou o aviso dela: talvez um anúncio.
    procedure Terminou(Leitura, Demonstracao: Boolean);
    procedure VeVideo;
    // O consentimento que se pode rever, onde a lei exige.
    function PrivacidadeNecessaria: Boolean;
    procedure MostraPrivacidade;
    function SemAnunciosAte: TDateTime;    // na hora do celular; 0 sem vídeo valendo
    property CarregandoVideo: Boolean read FEsperaVideo;
  end;

implementation

uses
  AnunciosIDs, RegistroCelular, Idioma;

const
  SECAO = 'anuncios';
  NUNCA = '1899-12-30T00:00:00Z';
  ADIANTA_SEG = 60;   // a leitura leva uns 20 s: o anúncio dela pode carregar antes da hora em que pode aparecer

function AgoraUTC: TDateTime;
begin
  Result := TTimeZone.Local.ToUniversalTime(Now);
end;

function Arquivo: string;
begin
  Result := TPath.Combine(PastaDoApp, 'tempralink.ini');   // o mesmo da janela: cada um relê antes de escrever o seu
end;

constructor TAnuncios.Create;
begin
  inherited Create;
  FVemAi := -1;
  Le;
  Inc(FRegras.Aberturas);
  Guarda;
  FPrazo := TTimer.Create(nil);
  FPrazo.Enabled := False;
  FPrazo.Interval := PRAZO_VIDEO_MS;
  FPrazo.OnTimer := PrazoAcabou;
  FAdMob := TAdMob.Create;
  FAdMob.OnConsent := Consentiu;
  FAdMob.OnInitialized := Iniciou;
  FAdMob.OnLoaded := Carregou;
  FAdMob.OnFailedToLoad := NaoCarregou;
  FAdMob.OnDismissed := Fechou;
  FAdMob.OnFailedToShow := NaoMostrou;
  FAdMob.OnReward := Premiou;
  FAdMob.OnPrivacyOptionsClosed := PrivacidadeFechou;
  // o consentimento aqui, e não na hora de gravar: onde a lei exige a pergunta, ela aparece uma vez, na abertura
  if FRegras.PodeMostrar(AgoraUTC) then
  begin
    FAberturaAte := TThread.GetTickCount64 + PRAZO_ABERTURA_MS;
    Garante;
  end;
end;

destructor TAnuncios.Destroy;
begin
  FPrazo.Free;
  FAdMob.Free;
  inherited;
end;

procedure TAnuncios.Le;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(Arquivo, TEncoding.UTF8);
  try
    FRegras.Aberturas := Ini.ReadInteger(SECAO, 'aberturas', 0);
    FRegras.SemAte := ISO8601ToDate(Ini.ReadString(SECAO, 'sem_ate', NUNCA));
    FRegras.Ultimo := ISO8601ToDate(Ini.ReadString(SECAO, 'ultimo', NUNCA));
  finally
    Ini.Free;
  end;
end;

procedure TAnuncios.Guarda;
var
  Ini: TMemIniFile;
begin
  try
    Ini := TMemIniFile.Create(Arquivo, TEncoding.UTF8);
    try
      Ini.WriteInteger(SECAO, 'aberturas', FRegras.Aberturas);
      Ini.WriteString(SECAO, 'sem_ate', DateToISO8601(FRegras.SemAte));
      Ini.WriteString(SECAO, 'ultimo', DateToISO8601(FRegras.Ultimo));
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    on E: Exception do
      Anota(Tr('A configuração não foi guardada: ', 'The settings were not saved: ') + E.Message);
  end;
end;

procedure TAnuncios.Mudou;
begin
  if Assigned(OnMudou) then
    OnMudou;
end;

procedure TAnuncios.Avisa(const S: string);
begin
  if Assigned(OnAviso) then
    OnAviso(S);
end;

// O consentimento e o SDK, uma vez por abertura; se faltou internet, a próxima vez que precisar tenta de novo.
procedure TAnuncios.Garante;
begin
  if FPodePedir and FAdMob.Initialized then
    Carrega
  else if not FPediuConsentimento then
  begin
    FPediuConsentimento := True;
    FAdMob.RequestConsent;
  end;
end;

procedure TAnuncios.Consentiu(Sender: TObject; Pode: Boolean; const Erro: string);
begin
  FPodePedir := Pode;
  FSemRede := Erro <> '';   // o UMP só falha sem internet; o Pode é então o da última vez
  if FSemRede then
    Anota(Tr('Consentimento: ', 'Consent: ') + Erro);
  Mudou;   // a opção de privacidade pode ter passado a ser exigida
  if Pode then
  begin
    if FAdMob.Initialized then
      Carrega
    else
      FAdMob.Initialize(APARELHOS_TESTE);
  end
  else
  begin
    FPediuConsentimento := False;
    SemVideo;
  end;
end;

procedure TAnuncios.Iniciou(Sender: TObject);
begin
  if FAdMob.Initialized then
    Carrega
  else
  begin
    FPediuConsentimento := False;
    SemVideo;
  end;
end;

function TAnuncios.Abrindo: Boolean;
begin
  Result := TThread.GetTickCount64 < FAberturaAte;
end;

procedure TAnuncios.DesisteDaAbertura;
begin
  FAberturaAte := 0;
end;

// O de tela cheia: quem decide se ele aparece é o Terminou, pela hora de lá.
function TAnuncios.PodeCarregar(Agora: TDateTime): Boolean;
begin
  Result := FRegras.PodeMostrar(IncSecond(Agora, ADIANTA_SEG));
end;

procedure TAnuncios.Carrega;
var
  Agora: TDateTime;
begin
  Agora := AgoraUTC;
  if FEsperaVideo then
  begin
    FPrazo.Enabled := True;   // só agora: a pergunta do consentimento, onde existe, leva o tempo da pessoa
    FAdMob.Load(SLOT_VIDEO, TAdMobFormat.Rewarded, ANUNCIO_PREMIADO);
  end;
  // o Load não faz nada com um válido já carregado, ou carregando
  if Abrindo then
    FAdMob.Load(SLOT_ABERTURA, TAdMobFormat.AppOpen, ANUNCIO_ABERTURA);
  if (FVemAi >= 0) and PodeCarregar(Agora) and (Agora >= FNaoAntes) then
    FAdMob.Load(FVemAi, TAdMobFormat.Interstitial, IfThen(FVemAi = SLOT_LER, ANUNCIO_LER, ANUNCIO_GRAVAR));
end;

procedure TAnuncios.Carregou(Sender: TObject; Slot: Integer);
begin
{$IFDEF DEBUG}
  Anota(Format(Tr('Anúncio %d carregado', 'Ad %d loaded'), [Slot]));
{$ENDIF}
  FSemRede := False;
  if (Slot = SLOT_ABERTURA) and Abrindo then
  begin
    DesisteDaAbertura;
    FAdMob.Show(SLOT_ABERTURA);
  end
  else if (Slot = SLOT_VIDEO) and FEsperaVideo then   // o que chegou depois do prazo fica para o próximo toque
  begin
    FEsperaVideo := False;
    FPrazo.Enabled := False;
    Mudou;
    if not FAdMob.Show(SLOT_VIDEO) then
      SemVideo;
  end;
end;

procedure TAnuncios.NaoCarregou(Sender: TObject; Slot, Codigo: Integer; const Msg: string);
begin
  Anota(Format(Tr('O anúncio não carregou: %d %s', 'The ad did not load: %d %s'), [Codigo, Msg]));
  FSemRede := Codigo in ERROS_DE_REDE;
  case Slot of
    SLOT_LER, SLOT_GRAVAR:
      FNaoAntes := IncSecond(AgoraUTC, IfThen(FSemRede, ESPERA_REDE_SEG, ESPERA_FALHA_SEG));
    SLOT_VIDEO:
      SemVideo;
  end;
end;

procedure TAnuncios.Prepara(Leitura: Boolean);
begin
  FVemAi := IfThen(Leitura, SLOT_LER, SLOT_GRAVAR);
  if PodeCarregar(AgoraUTC) then
    Garante;
end;

// Guardado, porque quem fecha o app e o abre de novo não pode encontrar outro anúncio logo em seguida.
procedure TAnuncios.MarcaUltimo;
begin
  FRegras.Ultimo := AgoraUTC;
  Guarda;
end;

procedure TAnuncios.Terminou(Leitura, Demonstracao: Boolean);
begin
  FVemAi := -1;
{$IFNDEF DEBUG}
  if Demonstracao then
    Exit;
{$ENDIF}
  // sem anúncio carregado e com internet, nada: ninguém espera por ele
  if not FRegras.PodeMostrar(AgoraUTC) or FAdMob.Show(IfThen(Leitura, SLOT_LER, SLOT_GRAVAR)) or not FSemRede then
    Exit;
  MarcaUltimo;   // a tela vale por um anúncio
  if Assigned(OnSemInternet) then
    OnSemInternet;
end;

procedure TAnuncios.Fechou(Sender: TObject; Slot: Integer);
begin
  MarcaUltimo;
  if Slot <> SLOT_VIDEO then
    Exit;
  if FViu then
    Avisa(Tr('Obrigado! O app fica sem anúncios até ', 'Thank you! The app has no ads until ') +
          FormatDateTime('dd/mm hh:nn', SemAnunciosAte) + '.')
  else
    Avisa(Tr('O vídeo não foi visto até o fim, e por isso as 24 horas não valeram.',
             'The video was not watched to the end, so the 24 hours did not count.'));
  FViu := False;
end;

procedure TAnuncios.NaoMostrou(Sender: TObject; Slot, Codigo: Integer; const Msg: string);
begin
  Anota(Format(Tr('O anúncio não apareceu: %d %s', 'The ad did not show: %d %s'), [Codigo, Msg]));
  if Slot = SLOT_VIDEO then
    Avisa(Tr('O vídeo não abriu. Tente de novo daqui a pouco.', 'The video did not open. Try again in a while.'));
end;

procedure TAnuncios.VeVideo;
begin
  if FEsperaVideo then
    Exit;
  FViu := False;
  if FAdMob.Show(SLOT_VIDEO) then
    Exit;
  FEsperaVideo := True;
  Mudou;
  Garante;
end;

procedure TAnuncios.Premiou(Sender: TObject; Slot, Quantos: Integer; const Tipo: string);
begin
  FViu := True;
  FRegras.ViuVideo(AgoraUTC);
  Guarda;
  Mudou;
end;

procedure TAnuncios.PrazoAcabou(Sender: TObject);
begin
  SemVideo;
end;

// O vídeo pedido não vem.
procedure TAnuncios.SemVideo;
begin
  FPrazo.Enabled := False;
  if not FEsperaVideo then
    Exit;
  FEsperaVideo := False;
  Mudou;
  Avisa(Tr('Não há vídeo agora. Confira a internet e tente de novo daqui a pouco.',
           'There is no video now. Check the internet and try again in a while.'));
end;

function TAnuncios.SemAnunciosAte: TDateTime;
begin
  if AgoraUTC < FRegras.SemAte then
    Result := TTimeZone.Local.ToLocalTime(FRegras.SemAte)
  else
    Result := 0;
end;

function TAnuncios.PrivacidadeNecessaria: Boolean;
begin
  Result := FAdMob.PrivacyOptionsRequired;
end;

procedure TAnuncios.MostraPrivacidade;
begin
  FAdMob.ShowPrivacyOptions;
end;

procedure TAnuncios.PrivacidadeFechou(Sender: TObject; Pode: Boolean; const Erro: string);
begin
  FPodePedir := Pode;
  Mudou;
end;

end.
