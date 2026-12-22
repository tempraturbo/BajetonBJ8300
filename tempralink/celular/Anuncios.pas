unit Anuncios;

{ Os anúncios e a compra que os tira, no app do celular. As regras, que não mudam sem o dono:

  - Tela cheia: só depois de uma gravação concluída, com 5 minutos ou mais entre dois, e nunca nas duas primeiras
    aberturas (RegrasAnuncio). Na demonstração da versão da loja, nenhum.
  - Vídeo premiado: a pessoa escolhe assistir, e fica 24 h sem anúncios (somam). Só o aviso do Google de que ele foi
    visto até o fim (Premiou) dá o prêmio: sem internet, com erro ou fechado antes, nada muda.
  - Nenhum no controle remoto, durante a leitura e a gravação, nem ao abrir o app: quem abre pode querer falar na hora.
  - A compra única tira os anúncios para sempre; quem comprou nem chega a ligar o SDK de anúncios.

  O consentimento (UMP: Europa, Reino Unido) é pedido antes de tudo, e sem ele não há anúncio. O de tela cheia só carrega
  quando há uma mudança por gravar, e o vídeo só quando se toca nele. Sem internet, sem anúncio e sem aviso.

  Com o app em Debug, os anúncios são os de teste do Google, a demonstração também os mostra, e, sem o produto na Play, a
  compra é simulada (o preço diz "teste", e tocar em "Sem anúncios" a desfaz, com as horas dos vídeos). Nada disso existe
  no Release. }

interface

uses
  System.SysUtils, System.Classes, System.DateUtils, System.IniFiles, System.IOUtils, FMX.Types, UAdMob, UCompra,
  RegrasAnuncio;

type
  TAnuncios = class
  private const
    SLOT_TELA_CHEIA = 0;
    SLOT_VIDEO = 1;
    PRAZO_VIDEO_MS = 15000;      // o vídeo que não carrega nisto fica para a próxima
    ESPERA_FALHA_SEG = 60;       // sem anúncio para dar: quanto esperar antes de pedir outro
  private
    FAdMob: TAdMob;
    FCompra: TCompra;
    FRegras: TRegrasAnuncio;
    FPediuConsentimento, FPodePedir: Boolean;
    FQuerTelaCheia: Boolean;     // há o que gravar: o anúncio pode carregar
    FNaoAntes: TDateTime;        // o próximo pedido de tela cheia, depois de uma falha
    FEsperaVideo: Boolean;
    FViu: Boolean;
    FPrazo: TTimer;
    FPendente: Boolean;
    FRestaurando: Boolean;
    FSimulada: Boolean;
    procedure Le;
    procedure Guarda;
    procedure Mudou;
    procedure Avisa(const S: string);
    procedure Garante;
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
    procedure PoeComprado(Sim: Boolean);
  public
    OnMudou: TProc;              // algo que a página mostra mudou
    OnAviso: TProc<string>;      // uma mensagem para a pessoa
    constructor Create;
    destructor Destroy; override;
    // O app voltou à frente: a compra pode ter sido feita, aprovada ou devolvida enquanto isso.
    procedure Voltou;
    // Há mudanças por gravar: o anúncio de depois da gravação já pode carregar.
    procedure VaiGravar;
    // A gravação terminou bem e a pessoa já fechou o aviso dela: talvez um anúncio.
    procedure Gravou(Demonstracao: Boolean);
    procedure VeVideo;
    procedure Compra;
    procedure Restaura;
    // O consentimento que se pode rever, onde a lei exige.
    function PrivacidadeNecessaria: Boolean;
    procedure MostraPrivacidade;
    procedure DesfazSimulada;
    function Preco: string;
    function SemAnunciosAte: TDateTime;    // na hora do celular; 0 sem vídeo valendo
    property Comprado: Boolean read FRegras.Comprado;
    property Simulada: Boolean read FSimulada;
    property Pendente: Boolean read FPendente;
    property CarregandoVideo: Boolean read FEsperaVideo;
  end;

implementation

uses
  AnunciosIDs, RegistroCelular, Idioma;

const
  SECAO = 'anuncios';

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
  FCompra := TCompra.Create(PRODUTO_SEM_ANUNCIOS);
  FCompra.OnPreco :=
    procedure(Ok: Boolean)
    begin
      if Ok then
        Anota('Play Store: ' + FCompra.Preco)
      else
        Anota('Play Store: ' + FCompra.Erro);
{$IFDEF DEBUG}
      FSimulada := not Ok;
      Guarda;
{$ENDIF}
      Mudou;
    end;
  FCompra.OnTem :=
    procedure(Tem: TTemCompra)
    var
      Pediu: Boolean;
    begin
      Pediu := FRestaurando;
      FRestaurando := False;
      if Tem = TTemCompra.NaoRespondeu then
      begin
        // sem a Play, vale o que ela disse da última vez
        if Pediu then
          Avisa(Tr('A Play Store não respondeu. Confira a internet e a conta do Google deste celular.',
                   'The Play Store did not answer. Check the internet and this phone''s Google account.'));
        Exit;
      end;
      FPendente := Tem = TTemCompra.Pendente;
      if not FSimulada then
        PoeComprado(Tem = TTemCompra.Sim);
      if not Pediu then
        Exit;
      case Tem of
        TTemCompra.Sim:
          Avisa(Tr('Compra restaurada: o app não mostra mais anúncios.', 'Purchase restored: the app shows no more ads.'));
        TTemCompra.Pendente:
          Avisa(Tr('O pagamento ainda está em análise. Quando ele for aprovado, os anúncios somem sozinhos.',
                   'The payment is still pending. Once it is approved, the ads go away by themselves.'));
      else
        Avisa(Tr('A conta do Google deste celular não tem a compra.',
                 'This phone''s Google account does not have the purchase.'));
      end;
    end;
  FCompra.OnFim :=
    procedure(Fim: TFimCompra)
    begin
      case Fim of
        TFimCompra.Comprou:
          begin
            FPendente := False;
            PoeComprado(True);
            Avisa(Tr('Pronto: o app não mostra mais anúncios. Obrigado!', 'Done: the app shows no more ads. Thank you!'));
          end;
        TFimCompra.Pendente:
          begin
            FPendente := True;
            Mudou;
            Avisa(Tr('O pagamento está em análise. Quando ele for aprovado, os anúncios somem sozinhos.',
                     'The payment is pending. Once it is approved, the ads go away by themselves.'));
          end;
        TFimCompra.Falhou:
          begin
            Anota(Tr('A compra falhou: ', 'The purchase failed: ') + FCompra.Erro);
            Avisa(Tr('A compra não foi concluída, e nada foi cobrado. Tente de novo daqui a pouco.',
                     'The purchase was not completed, and nothing was charged. Try again in a while.'));
          end;
      end;
    end;
  FCompra.Consulta;
  // o consentimento aqui, e não na hora de gravar: onde a lei exige a pergunta, ela aparece uma vez, na abertura
  if (FRegras.Aberturas > ABERTURAS_SEM_ANUNCIO) and not FRegras.SemAnuncios(AgoraUTC) then
    Garante;
end;

destructor TAnuncios.Destroy;
begin
  FPrazo.Free;
  FCompra.Free;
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
    FRegras.SemAte := ISO8601ToDate(Ini.ReadString(SECAO, 'sem_ate', '1899-12-30T00:00:00Z'));
    FRegras.Comprado := Ini.ReadBool(SECAO, 'comprado', False);
{$IFDEF DEBUG}
    FSimulada := Ini.ReadBool(SECAO, 'simulada', False);   // antes de a Play responder, para ela não desfazer a compra
{$ENDIF}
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
      Ini.WriteBool(SECAO, 'comprado', FRegras.Comprado);
{$IFDEF DEBUG}
      Ini.WriteBool(SECAO, 'simulada', FSimulada);
{$ENDIF}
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

procedure TAnuncios.PoeComprado(Sim: Boolean);
begin
  if FRegras.Comprado <> Sim then
  begin
    FRegras.Comprado := Sim;
    Guarda;
  end;
  Mudou;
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
  if Erro <> '' then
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
  if FQuerTelaCheia and FRegras.PodeMostrar(Agora) and (Agora >= FNaoAntes) then
    FAdMob.Load(SLOT_TELA_CHEIA, TAdMobFormat.Interstitial, ANUNCIO_TELA_CHEIA);
end;

procedure TAnuncios.Carregou(Sender: TObject; Slot: Integer);
begin
{$IFDEF DEBUG}
  Anota(Format(Tr('Anúncio %d carregado', 'Ad %d loaded'), [Slot]));
{$ENDIF}
  if (Slot <> SLOT_VIDEO) or not FEsperaVideo then
    Exit;    // o vídeo que chegou depois do prazo fica para o próximo toque
  FEsperaVideo := False;
  FPrazo.Enabled := False;
  Mudou;
  if not FAdMob.Show(SLOT_VIDEO) then
    SemVideo;
end;

procedure TAnuncios.NaoCarregou(Sender: TObject; Slot, Codigo: Integer; const Msg: string);
begin
  Anota(Format(Tr('O anúncio não carregou: %d %s', 'The ad did not load: %d %s'), [Codigo, Msg]));
  if Slot = SLOT_TELA_CHEIA then
    FNaoAntes := IncSecond(AgoraUTC, ESPERA_FALHA_SEG)
  else
    SemVideo;
end;

procedure TAnuncios.VaiGravar;
begin
  FQuerTelaCheia := True;
  if FRegras.PodeMostrar(AgoraUTC) then
    Garante;
end;

procedure TAnuncios.Gravou(Demonstracao: Boolean);
begin
  FQuerTelaCheia := False;
{$IFNDEF DEBUG}
  if Demonstracao then
    Exit;
{$ENDIF}
  if FRegras.PodeMostrar(AgoraUTC) then
    FAdMob.Show(SLOT_TELA_CHEIA);   // sem anúncio carregado, não faz nada: ninguém espera por ele
end;

procedure TAnuncios.Fechou(Sender: TObject; Slot: Integer);
begin
  FRegras.Ultimo := AgoraUTC;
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

procedure TAnuncios.Voltou;
begin
  FCompra.Consulta;
end;

procedure TAnuncios.Compra;
begin
  if FSimulada then
  begin
    FCompra.OnFim(TFimCompra.Comprou);
    Exit;
  end;
  if FCompra.Preco <> '' then
    FCompra.Compra
  else
  begin
    FCompra.Consulta;    // para o próximo toque
    Avisa(Tr('A Play Store não respondeu. Confira a internet e a conta do Google deste celular.',
             'The Play Store did not answer. Check the internet and this phone''s Google account.'));
  end;
end;

procedure TAnuncios.Restaura;
begin
  FRestaurando := True;
  FCompra.Consulta;
end;

procedure TAnuncios.DesfazSimulada;
begin
  if not FSimulada then
    Exit;
  FRegras.SemAte := 0;     // e as horas dos vídeos: os anúncios de teste voltam já
  FRegras.Ultimo := 0;
  PoeComprado(False);
end;

function TAnuncios.Preco: string;
begin
  if FSimulada then
    Result := Tr('teste', 'test')
  else
    Result := FCompra.Preco;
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
