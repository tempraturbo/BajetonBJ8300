unit TelaRadio;

{ A tela do rádio no celular: a frente do BJ-8300 para mexer nele à distância (o Remoto.pas, o mesmo do Windows). Em
  cima o visor: a tela do rádio, desenhada do retrato que o rádio manda (v162), ou, enquanto ele não vem, o estado
  desenhado como o rádio o mostraria (quem recebe, o S-meter de 24 segmentos, a TX e a tensão). Embaixo o teclado do rádio, na ordem dele, em
  que cada tecla fica apertada enquanto o dedo está nela (segurar 1 s é o toque longo), e o PTT, que transmite
  enquanto está apertado. Tudo se mede pelo tamanho da tela do celular. }

interface

uses
{$IFDEF ANDROID}
  Androidapi.JNI.GraphicsContentViewText,
{$ENDIF}
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Math, FMX.Types, FMX.Controls, FMX.Objects,
  FMX.Layouts, FMX.Graphics, FMX.Forms, Transporte, Remoto, LogoFormato, ModeloRadio, TemaCelular, Compatibilidade;

const
  // um intervalo maior que este entre dois estados vai ao registro (o rádio que para de responder no TX, 18/11)
  INTERVALO_REGISTRO_MS = 1000;

type
  TSituacao = (stDesligado, stConectando, stLigado);

  TTelaRadio = class
  private
    FRaiz: TLayout;
    FVisor: TRectangle;
    FTela: TPaintBox;
    FTeclas: TArray<TRectangle>;
    FModelos: TArray<TTeclaModelo>;
    FLado: TRectF;           // onde vão as teclas do lado (ArrumaLado)
    FKsun: Boolean;          // o rádio com o teclado do KSUN HF123D (Remoto.TecladoDoKsun)
    FPtt: TRectangle;
    FPttTexto, FPttDica: TText;
    FMorseButton: TRectangle;
    FMorseLabel: TText;
    FMorsePending: Boolean;
    FKeyerPage, FKeyerQsk, FKeyerReverse: Boolean;
    FKeyerMode, FPaddles: Byte;
    FKeyerTouchEpoch: Integer;
    FKeyerButtons: array[0..4] of TRectangle;
    FKeyerLabels: array[0..4] of TText;
{$IFDEF ANDROID}
    FKeyerView: JView;
    FKeyerTouch: JView_OnTouchListener;
{$ENDIF}
    FEstado: TEstadoRadio;
    FImagem: TBitmap;
    FRemoto: TRemoto;
    FSituacao: TSituacao;
    FAviso: string;
    FAvisoTela: string;      // o que da tela não vem do rádio, ou por que ela parou (Remoto.AvisoDaTela)
    FApaga: Boolean;         // o pedido de apagar a tela do rádio (v164), que segue para o próximo Liga
    FPttApertado: Boolean;
    FUltimoEstado: UInt64;   // quando chegou o último estado, para o registro dos intervalos
    FRodando: Integer;       // as threads do remoto vivas (a que o Desliga mandou parar pode ainda estar saindo)
    procedure Arruma(Sender: TObject);
    procedure ArrumaLado;
    procedure PintaTela(Sender: TObject; Canvas: TCanvas);
    procedure PintaEstado(Canvas: TCanvas; const R: TRectF);
    function NovaTecla(const M: TTeclaModelo): TRectangle;
    procedure Aperta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure Solta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure Saiu(Sender: TObject);
    procedure MarcaTecla(T: TRectangle; Apertada: Boolean);
    procedure PttAperta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure PttSolta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure PttSaiu(Sender: TObject);
    procedure MarcaPtt(Apertado: Boolean);
    procedure VisorClick(Sender: TObject);
    procedure MorseClick(Sender: TObject);
    procedure MarkMorse(Pending: Boolean);
    procedure KeyerClick(Sender: TObject);
    procedure UpdateKeyer;
    function PaddleAt(const Point: TPointF): Integer;
    procedure SetPaddles(Paddles: Byte);
  public
    OnCaiu: TProc<string>;   // o controle remoto parou sozinho (o rádio sumiu): a mensagem
    OnIncompativel: TProc<TIncompativel, string>;   // nem começou: o firmware do rádio não é um com que o app trabalha
    OnTentaDeNovo: TProc;    // com ele parado, o toque no visor
    OnEstado: TProc<TEstadoRadio>;   // chegou o estado do rádio (e o TelaApagada, que uma tecla do rádio desfaz)
    OnMorseCompose: TProc;
    OnMorseResult: TProc<string>;
    constructor Create(Pai: TFmxObject);
    destructor Destroy; override;
    // Liga o controle remoto (numa thread) no transporte que Abre dá, e de novo a cada queda, até o Desliga; com Tela,
    // a tela do rádio vem junto (o retrato, v162), um por vez e nenhum com o PTT apertado (o Remoto.UmRetratoPorVez e
    // o PausaTelaNoPtt).
    procedure Liga(const Abre: TFunc<ITransporte>; Tela: Boolean);
    procedure Desliga;
    procedure ShowMorseButton(Visible: Boolean);
    procedure ShowKeyer(Visible: Boolean; const Form: TCommonCustomForm);
    function SendMorse(const Text: string): Boolean;
    // Solta o PTT e a tecla apertada: com o app fora da frente, o dedo que saiu da tela não avisa mais.
    procedure SoltaTudo;
    // Arruma a frente no tamanho de agora (a janela chama depois de mostrá-la: escondida, ela não ouve o tamanho).
    procedure Rearruma;
    // De qualquer thread: espera a thread do remoto terminar (depois do Desliga), até Ms; False se ela não terminou.
    function EsperaParar(Ms: Cardinal): Boolean;
    // A tela do rádio apagada enquanto o remoto estiver ligado, para poupar a bateria dele (firmware v164); uma tecla
    // do próprio rádio a acende, e o TelaApagada volta a False (v165).
    procedure ApagaTela(Liga: Boolean);
    property TelaApagada: Boolean read FApaga;
    property Raiz: TLayout read FRaiz;
  end;

// Um toque curto do celular, para a tecla parecer de verdade (no Android; nos outros, nada).
procedure Vibra;

implementation

uses
{$IFDEF ANDROID}
  Androidapi.Helpers, Androidapi.JNI.Os, Androidapi.JNIBridge, Androidapi.JNI.Embarcadero,
  FMX.Platform.Android, FMX.Platform.UI.Android,
{$ENDIF}
  System.StrUtils, Idioma, RegistroCelular;

const
  VAO = 8;   // entre as teclas
  PaddleA = 0;
  PaddleB = 1;
  QskControl = 2;
  ModeControl = 3;
  ReverseControl = 4;

{$IFDEF ANDROID}
type
  TKeyerTouch = class(TJavaLocal, JView_OnTouchListener)
  private
    FRadio: TTelaRadio;
    FPointer: array[PaddleA..PaddleB] of Integer;
    FTracking: Boolean;
    FEpoch: Integer;
  public
    constructor Create(Radio: TTelaRadio);
    function onTouch(View: JView; Event: JMotionEvent): Boolean; cdecl;
  end;

constructor TKeyerTouch.Create(Radio: TTelaRadio);
begin
  inherited Create;
  FRadio := Radio;
  FPointer[PaddleA] := -1;
  FPointer[PaddleB] := -1;
end;

function TKeyerTouch.onTouch(View: JView; Event: JMotionEvent): Boolean;
var
  Action, Index, PointerId, Paddle, K: Integer;
  Bits: Byte;

  function PaddleForPointer(PointerIndex: Integer): Integer;
  begin
    Result := FRadio.PaddleAt(PlatformAndroid.WindowService.PixelToPoint(
      PointF(Event.getX(PointerIndex), Event.getY(PointerIndex))));
  end;

begin
  Action := Event.getActionMasked;
  if Action = TJMotionEvent.JavaClass.ACTION_DOWN then
  begin
    FPointer[PaddleA] := -1;
    FPointer[PaddleB] := -1;
    FTracking := PaddleForPointer(0) >= 0;
    FEpoch := FRadio.FKeyerTouchEpoch;
  end;
  Result := FTracking;
  if not Result then
    Exit;
  if FEpoch <> FRadio.FKeyerTouchEpoch then
    Exit;

  Index := Event.getActionIndex;
  if (Action = TJMotionEvent.JavaClass.ACTION_DOWN) or (Action = TJMotionEvent.JavaClass.ACTION_POINTER_DOWN) then
  begin
    Paddle := PaddleForPointer(Index);
    if (Paddle >= 0) and (FPointer[Paddle] < 0) then
      FPointer[Paddle] := Event.getPointerId(Index);
  end
  else if (Action = TJMotionEvent.JavaClass.ACTION_UP) or (Action = TJMotionEvent.JavaClass.ACTION_CANCEL) then
  begin
    FPointer[PaddleA] := -1;
    FPointer[PaddleB] := -1;
    FTracking := False;
  end
  else if Action = TJMotionEvent.JavaClass.ACTION_POINTER_UP then
  begin
    PointerId := Event.getPointerId(Index);
    for K := PaddleA to PaddleB do
      if FPointer[K] = PointerId then
        FPointer[K] := -1;
  end
  else if Action = TJMotionEvent.JavaClass.ACTION_MOVE then
    for K := PaddleA to PaddleB do
      if FPointer[K] >= 0 then
      begin
        Index := Event.findPointerIndex(FPointer[K]);
        if (Index < 0) or (PaddleForPointer(Index) <> K) then
          FPointer[K] := -1;
      end;

  Bits := 0;
  for K := PaddleA to PaddleB do
    if FPointer[K] >= 0 then
      Bits := Bits or (1 shl K);
  FRadio.SetPaddles(Bits);
end;
{$ENDIF}

procedure Vibra;
{$IFDEF ANDROID}
var
  V: JVibrator;
begin
  V := TJVibrator.Wrap(TAndroidHelper.Context.getSystemService(TJContext.JavaClass.VIBRATOR_SERVICE));
  if (V <> nil) and V.hasVibrator then
    V.vibrate(18);
end;
{$ELSE}
begin
end;
{$ENDIF}

constructor TTelaRadio.Create(Pai: TFmxObject);
var
  K: Integer;
begin
  FRaiz := TLayout.Create(Pai);
  FRaiz.Parent := Pai;
  FRaiz.Align := TAlignLayout.Client;
  FRaiz.OnResize := Arruma;
  FImagem := nil;

  // o visor: a moldura escura e o vidro
  FVisor := Caixa(FRaiz, COR_NAV, 18, COR_DIVISA);
  FVisor.OnClick := VisorClick;
  FTela := TPaintBox.Create(FVisor);
  FTela.Parent := FVisor;
  FTela.Align := TAlignLayout.Client;
  FTela.Margins.Rect := RectF(8, 8, 8, 8);
  FTela.HitTest := False;
  FTela.OnPaint := PintaTela;

  for K := 0 to High(TECLAS_CIMA) do
    FModelos := FModelos + [TECLAS_CIMA[K]];
  for K := 0 to High(TECLAS_NUMEROS) do
    FModelos := FModelos + [TECLAS_NUMEROS[K]];
  for K := 0 to High(TECLAS_LADO) do
    FModelos := FModelos + [TECLAS_LADO[K]];
  SetLength(FTeclas, Length(FModelos));
  for K := 0 to High(FModelos) do
  begin
    FTeclas[K] := NovaTecla(FModelos[K]);
    FTeclas[K].Tag := K;
  end;

  // o PTT: largo, embaixo, ao alcance do polegar
  FPtt := Caixa(FRaiz, COR_PTT, 20);
  FPtt.OnMouseDown := PttAperta;
  FPtt.OnMouseUp := PttSolta;
  FPtt.OnMouseLeave := PttSaiu;
  FPttTexto := Texto(FPtt, 'PTT', 20, TAlphaColors.White, True);
  FPttTexto.Align := TAlignLayout.Top;
  FPttDica := Texto(FPtt, Tr('segure para transmitir', 'hold to transmit'), 11, $DDFFFFFF);
  FPttDica.Align := TAlignLayout.Bottom;
  FMorseButton := Caixa(FRaiz, COR_AMBAR, 20);
  FMorseButton.OnClick := MorseClick;
  FMorseButton.Visible := False;
  FMorseLabel := Texto(FMorseButton, 'Morse TX', 14, COR_NAV, True);
  FMorseLabel.Align := TAlignLayout.Client;
  for K := Low(FKeyerButtons) to High(FKeyerButtons) do
  begin
    FKeyerButtons[K] := Caixa(FRaiz, COR_NAV, 16, COR_DIVISA);
    FKeyerButtons[K].Tag := K;
    FKeyerButtons[K].Visible := False;
    if K >= QskControl then
      FKeyerButtons[K].OnClick := KeyerClick;
    FKeyerLabels[K] := Texto(FKeyerButtons[K], '', 13, TAlphaColors.White, True);
    FKeyerLabels[K].Align := TAlignLayout.Client;
  end;
end;

destructor TTelaRadio.Destroy;
begin
  ShowKeyer(False, nil);
  Desliga;
  FImagem.Free;
  inherited;
end;

function TTelaRadio.NovaTecla(const M: TTeclaModelo): TRectangle;
var
  T, L: TText;
begin
  Result := Caixa(FRaiz, COR_SUPERFICIE, 14, COR_DIVISA);
  Result.OnMouseDown := Aperta;
  Result.OnMouseUp := Solta;
  Result.OnMouseLeave := Saiu;
  if M.Tipo = ttFuncao then
    T := Texto(Result, M.Texto, 15, COR_VERDE, True)
  else
    T := Texto(Result, M.Texto, 22, COR_TEXTO, False);
  T.Align := TAlignLayout.Client;
  if M.Letras <> '' then
  begin
    L := Texto(Result, M.Letras, 9, COR_TEXTO_FRACO);
    L.Align := TAlignLayout.Bottom;
    L.Height := 14;
    L.Margins.Bottom := 4;
  end;
end;

// As do lado: 2, ou 4 com as do KSUN HF123D. À parte: o teclado muda com o OK ainda apertado, e a tecla
// apertada não se arruma.
procedure TTelaRadio.ArrumaLado;
var
  X, Largura: Single;
  K: Integer;
  T: TRectangle;
begin
  if FKeyerPage then
    Exit;
  Largura := IfThen(FKsun, (FLado.Width - 3 * VAO) / 4, (FLado.Width - VAO) / 2);
  X := FLado.Left;
  for K := 0 to High(TECLAS_LADO) do
  begin
    T := FTeclas[Length(TECLAS_CIMA) + Length(TECLAS_NUMEROS) + K];
    T.Visible := FKsun or not TECLAS_LADO[K].SoKsun;
    if T.Visible then
    begin
      T.SetBounds(X, FLado.Top, Largura, FLado.Height);
      X := X + Largura + VAO;
    end;
  end;
end;

{ A frente: o visor em cima, a linha das teclas de função, os algarismos em 4 linhas de 3, as do lado e o PTT. A
  altura das teclas sai do que sobra depois do visor, entre 40 e 64. }
procedure TTelaRadio.Arruma(Sender: TObject);
const
  MARGEM = 16;
var
  W, H, X, Y, Alto, Visor, Largura, Ptt, MorseWidth: Single;
  K, Coluna: Integer;
begin
  W := FRaiz.Width - 2 * MARGEM;
  H := FRaiz.Height - 2 * MARGEM;
  if (W <= 0) or (H <= 0) then
    Exit;
  if FKeyerPage then
  begin
    Visor := Min(W * RADIO_TELA_ALTURA / RADIO_TELA_LARGURA, H * 0.48);
    FVisor.SetBounds(MARGEM, MARGEM, W, Visor);
    Alto := Min(54, (H - Visor - 2 * VAO) / 3);
    Y := MARGEM + Visor + VAO;
    Largura := (W - 2 * VAO) / 3;
    for K := QskControl to ReverseControl do
      FKeyerButtons[K].SetBounds(MARGEM + (K - QskControl) * (Largura + VAO), Y, Largura, Alto);
    Y := Y + Alto + VAO;
    Largura := (W - VAO) / 2;
    for K := PaddleA to PaddleB do
      FKeyerButtons[K].SetBounds(MARGEM + K * (Largura + VAO), Y, Largura, MARGEM + H - Y);
    Exit;
  end;
  Ptt := 64;
  Visor := Min(W * RADIO_TELA_ALTURA / RADIO_TELA_LARGURA, H * 0.40);
  Alto := EnsureRange((H - Visor - Ptt - 7 * VAO - 6) / 6, 40, 64);
  // sem espaço para tudo, o visor encolhe primeiro
  Visor := Max(80, Min(Visor, H - Ptt - 6 * Alto - 7 * VAO - 6));
  FVisor.SetBounds(MARGEM, MARGEM, W, Visor);
  Y := MARGEM + Visor + VAO + 6;
  // a linha de cima: 4
  Largura := (W - 3 * VAO) / 4;
  for K := 0 to High(TECLAS_CIMA) do
    FTeclas[K].SetBounds(MARGEM + K * (Largura + VAO), Y, Largura, Alto);
  Y := Y + Alto + VAO;
  // os algarismos: 3 por linha
  Largura := (W - 2 * VAO) / 3;
  for K := 0 to High(TECLAS_NUMEROS) do
  begin
    Coluna := K mod 3;
    X := MARGEM + Coluna * (Largura + VAO);
    FTeclas[Length(TECLAS_CIMA) + K].SetBounds(X, Y + (K div 3) * (Alto + VAO), Largura, Alto);
  end;
  Y := Y + 4 * (Alto + VAO);
  FLado := RectF(MARGEM, Y, MARGEM + W, Y + Alto * 0.8);
  ArrumaLado;
  Y := FLado.Bottom + VAO;
  if (FMorseButton <> nil) and FMorseButton.Visible then
  begin
    MorseWidth := Min(120, W * 0.4);
    FMorseButton.SetBounds(MARGEM + W - MorseWidth, Y, MorseWidth, Max(Ptt, MARGEM + H - Y));
    W := W - MorseWidth - VAO;
  end;
  FPtt.SetBounds(MARGEM, Y, W, Max(Ptt, MARGEM + H - Y));
  FPttTexto.Height := FPtt.Height * 0.55;
  FPttDica.Height := FPtt.Height * 0.35;
end;

procedure TTelaRadio.MarcaTecla(T: TRectangle; Apertada: Boolean);
begin
  if Apertada then
  begin
    T.Fill.Color := COR_ESCOLHIDA;
    T.Stroke.Color := COR_VERDE;
    T.Scale.Point := PointF(0.96, 0.96);
    T.Position.Point := T.Position.Point + PointF(T.Width * 0.02, T.Height * 0.02);
  end
  else if T.Scale.X < 1 then
  begin
    T.Fill.Color := COR_SUPERFICIE;
    T.Stroke.Color := COR_DIVISA;
    T.Position.Point := T.Position.Point - PointF(T.Width * 0.02, T.Height * 0.02);
    T.Scale.Point := PointF(1, 1);
  end;
end;

procedure TTelaRadio.Aperta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  T: TRectangle;
begin
  T := Sender as TRectangle;
  MarcaTecla(T, True);
  Vibra;
  if FRemoto <> nil then
    FRemoto.Aperta(FModelos[T.Tag].Codigo);
end;

procedure TTelaRadio.Solta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  Saiu(Sender);
end;

procedure TTelaRadio.Saiu(Sender: TObject);
var
  T: TRectangle;
begin
  T := Sender as TRectangle;
  if T.Scale.X >= 1 then
    Exit;
  MarcaTecla(T, False);
  if FRemoto <> nil then
    FRemoto.Solta;
end;

procedure TTelaRadio.MarcaPtt(Apertado: Boolean);
begin
  if Apertado then
  begin
    FPtt.Fill.Color := COR_PTT_APERTADO;
    FPttTexto.Text := 'TX';
    FPttTexto.TextSettings.FontColor := COR_NAV;
    FPttDica.Text := Tr('transmitindo · solte para parar', 'transmitting · release to stop');
    FPttDica.TextSettings.FontColor := COR_NAV;
  end
  else
  begin
    FPtt.Fill.Color := COR_PTT;
    FPttTexto.Text := 'PTT';
    FPttTexto.TextSettings.FontColor := TAlphaColors.White;
    FPttDica.Text := Tr('segure para transmitir', 'hold to transmit');
    FPttDica.TextSettings.FontColor := $DDFFFFFF;
  end;
end;

procedure TTelaRadio.PttAperta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if (FRemoto = nil) or FMorsePending then
    Exit;
  MarcaPtt(True);
  Vibra;
  FPttApertado := True;
  Anota(Tr('PTT apertado', 'PTT pressed'));
  FRemoto.Ptt(True);
end;

procedure TTelaRadio.ShowMorseButton(Visible: Boolean);
begin
  Visible := Visible and not FKeyerPage;
  if FMorseButton.Visible <> Visible then
  begin
    FMorseButton.Visible := Visible;
    Rearruma;
  end;
end;

procedure TTelaRadio.ShowKeyer(Visible: Boolean; const Form: TCommonCustomForm);
var
  Key, K: Integer;
begin
  if FKeyerPage = Visible then
    Exit;
  SoltaTudo;
  FKeyerPage := Visible;
  FPaddles := 0;
  if Visible then
  begin
    FKeyerMode := 1;
    FKeyerQsk := False;
    FKeyerReverse := False;
    FEstado.RemoteKeyer := False;
  end;
{$IFDEF ANDROID}
  if Visible then
  begin
    FKeyerView := WindowHandleToPlatform(Form.Handle).View;
    FKeyerTouch := TKeyerTouch.Create(Self);
    FKeyerView.setOnTouchListener(FKeyerTouch);
  end
  else if FKeyerView <> nil then
  begin
    FKeyerView.setOnTouchListener(nil);
    FKeyerTouch := nil;
    FKeyerView := nil;
  end;
{$ENDIF}
  for Key := 0 to High(FTeclas) do
    FTeclas[Key].Visible := not Visible;
  for K := Low(FKeyerButtons) to High(FKeyerButtons) do
    FKeyerButtons[K].Visible := Visible;
  FPtt.Visible := not Visible;
  UpdateKeyer;
  Rearruma;
end;

procedure TTelaRadio.UpdateKeyer;
const
  ModeNames: array[0..2] of string = ('Off', 'Iambic A', 'Iambic B');
var
  State: Byte;
  K: Integer;
begin
  State := 0;
  if FKeyerPage then
  begin
    State := KEYER_SCREEN or (FKeyerMode shl 2) or FPaddles;
    if FKeyerQsk then
      State := State or KEYER_QSK;
    if FKeyerReverse then
      State := State or KEYER_REVERSE;
    FKeyerLabels[PaddleA].Text := IfThen(FKeyerReverse, 'DAH', 'DIT');
    FKeyerLabels[PaddleB].Text := IfThen(FKeyerReverse, 'DIT', 'DAH');
    FKeyerLabels[QskControl].Text := 'QSK: ' + IfThen(FKeyerQsk, 'On', 'Off');
    FKeyerLabels[ModeControl].Text := 'Keyer: ' + ModeNames[FKeyerMode];
    FKeyerLabels[ReverseControl].Text := 'Reverse: ' + IfThen(FKeyerReverse, 'On', 'Off');
    for K := PaddleA to PaddleB do
      if FPaddles and (1 shl K) <> 0 then
        FKeyerButtons[K].Fill.Color := COR_PTT_APERTADO
      else
        FKeyerButtons[K].Fill.Color := COR_PTT;
    if FKeyerQsk then
      FKeyerButtons[QskControl].Fill.Color := COR_PTT_APERTADO
    else
      FKeyerButtons[QskControl].Fill.Color := COR_NAV;
  end;
  if FRemoto <> nil then
    FRemoto.SetKeyerState(State);
end;

procedure TTelaRadio.KeyerClick(Sender: TObject);
begin
  if not FKeyerPage or (FPaddles <> 0) then
    Exit;
  case TRectangle(Sender).Tag of
    QskControl:
      if FEstado.RemoteKeyer and (FSituacao = stLigado) and (FKeyerMode <> 0) then
        FKeyerQsk := not FKeyerQsk;
    ModeControl:
      begin
        FKeyerMode := (FKeyerMode + 1) mod 3;
        if FKeyerMode = 0 then
          FKeyerQsk := False;
      end;
    ReverseControl: FKeyerReverse := not FKeyerReverse;
  end;
  UpdateKeyer;
end;

function TTelaRadio.PaddleAt(const Point: TPointF): Integer;
var
  K: Integer;
begin
  for K := PaddleA to PaddleB do
    if FKeyerButtons[K].LocalRect.Contains(FKeyerButtons[K].AbsoluteToLocal(Point)) then
      Exit(K);
  Result := -1;
end;

procedure TTelaRadio.SetPaddles(Paddles: Byte);
begin
  if Paddles = FPaddles then
    Exit;
  if Paddles <> 0 then
  begin
    if not FKeyerPage or (FSituacao <> stLigado) or FMorsePending or (FKeyerMode = 0) then
      Exit;
    if not FEstado.RemoteKeyer then
    begin
      if Assigned(OnMorseResult) then
        OnMorseResult('Bluetooth paddles require the matching radio firmware.');
      Exit;
    end;
  end;
  FPaddles := Paddles;
  UpdateKeyer;
end;

procedure TTelaRadio.MarkMorse(Pending: Boolean);
begin
  FMorsePending := Pending;
  if Pending then
    FMorseLabel.Text := 'Stop Morse'
  else
    FMorseLabel.Text := 'Morse TX';
end;

procedure TTelaRadio.MorseClick(Sender: TObject);
begin
  if FMorsePending then
  begin
    if FRemoto <> nil then
      FRemoto.StopMorse;
    FMorseLabel.Text := 'Stopping...';
  end
  else if Assigned(OnMorseCompose) then
    OnMorseCompose();
end;

function TTelaRadio.SendMorse(const Text: string): Boolean;
begin
  Result := (FSituacao = stLigado) and (FRemoto <> nil) and not FPttApertado and not FMorsePending;
  if Result then
    Result := FRemoto.SendMorse(Text);
  if Result then
    MarkMorse(True);
end;

procedure TTelaRadio.PttSolta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  PttSaiu(Sender);
end;

procedure TTelaRadio.PttSaiu(Sender: TObject);
begin
  MarcaPtt(False);
  if FPttApertado then
  begin
    FPttApertado := False;
    Anota(Tr('PTT solto', 'PTT released'));
  end;
  if FRemoto <> nil then
    FRemoto.Ptt(False);
end;

procedure TTelaRadio.SoltaTudo;
var
  T: TRectangle;
begin
  Inc(FKeyerTouchEpoch);
  FPaddles := 0;
  FKeyerQsk := False;
  if FKeyerPage then
    UpdateKeyer;
  if FMorsePending and (FRemoto <> nil) then
    FRemoto.StopMorse;
  PttSaiu(nil);
  for T in FTeclas do
    Saiu(T);
end;

procedure TTelaRadio.Liga(const Abre: TFunc<ITransporte>; Tela: Boolean);
var
  R: TRemoto;
begin
  Desliga;
  R := TRemoto.Create;
  FRemoto := R;
  FSituacao := stConectando;
  FEstado.RemoteKeyer := False;
  if FKeyerPage then
    UpdateKeyer;
  FAviso := '';
  FAvisoTela := '';
  FEstado := Default(TEstadoRadio);
  FUltimoEstado := 0;
  FTela.Repaint;
  R.Apaga(FApaga);
  R.PausaTelaNoPtt := True;
  R.UmRetratoPorVez := True;
  R.OnMorse :=
    procedure(Status: string)
    begin
      TThread.Queue(nil,
        procedure
        begin
          if FRemoto <> R then
            Exit;
          MarkMorse(False);
          if Assigned(OnMorseResult) then
            OnMorseResult(Status);
        end);
    end;
  R.OnRegistro :=
    procedure(S: string)
    begin
      Anota(S);
    end;
  R.OnQueda :=
    procedure
    begin
      TThread.Queue(nil,
        procedure
        begin
          if FRemoto <> R then
            Exit;
          FSituacao := stConectando;
          FEstado.RemoteKeyer := False;
          SoltaTudo;
          FAviso := '';
          FTela.Repaint;
        end);
    end;
  R.OnEstado :=
    procedure(E: TEstadoRadio)
    var
      Apagando: Boolean;
      Agora: UInt64;
    begin
      Apagando := R.Apagando;   // aqui, na thread do remoto: na janela o R pode já não existir
      Agora := TThread.GetTickCount64;
      TThread.Queue(nil,
        procedure
        begin
          if FRemoto <> R then
            Exit;
          if (FUltimoEstado > 0) and (Agora > FUltimoEstado + INTERVALO_REGISTRO_MS) then
            Anota(Format(Tr('%d ms sem estado do rádio (PTT %s, TX %d)',
                            '%d ms without the radio''s status (PTT %s, TX %d)'),
                         [Agora - FUltimoEstado, BoolToStr(FPttApertado, True), E.TX]));
          if (E.TX <> FEstado.TX) or (E.RX <> FEstado.RX) and ((E.RX = 4) or (FEstado.RX = 4)) then
            Anota(Format(Tr('estado: TX %d, RX %d, lado %s, sinal %d', 'status: TX %d, RX %d, side %s, signal %d'),
                         [E.TX, E.RX, E.Letra, E.Sinal]));
          FUltimoEstado := Agora;
          FEstado := E;
          FSituacao := stLigado;
          FApaga := Apagando;
          FTela.Repaint;
          if Assigned(OnEstado) then
            OnEstado(E);
        end);
    end;
  R.OnTela :=
    procedure(Pixels: TBytes; Codigo: Integer)
    var
      Ksun: Boolean;
    begin
      Ksun := R.TecladoDoKsun;   // aqui, na thread do remoto, como o Apagando
      TThread.Queue(nil,
        procedure
        var
          M: TBitmapData;
          X, Y: Integer;
        begin
          if FRemoto <> R then
            Exit;
          if Ksun <> FKsun then
          begin
            FKsun := Ksun;
            ArrumaLado;
          end;
          FAvisoTela := AvisoDaTela(Codigo);
          if Pixels = nil then
            Anota(Format(Tr('Sem a tela do rádio (código %d). %s', 'No radio screen (code %d). %s'),
                         [Codigo, FAvisoTela]))
          else
          begin
            if FImagem = nil then
              FImagem := TBitmap.Create(RADIO_TELA_LARGURA, RADIO_TELA_ALTURA);
            if FImagem.Map(TMapAccess.Write, M) then
              try
                for Y := 0 to RADIO_TELA_ALTURA - 1 do
                  for X := 0 to RADIO_TELA_LARGURA - 1 do
                    M.SetPixel(X, Y, $FF000000 or CorDoPixel(Pixels, X, Y));
              finally
                FImagem.Unmap(M);
              end;
          end;
          FTela.Repaint;
        end);
    end;
  AtomicIncrement(FRodando);
  TThread.CreateAnonymousThread(
    procedure
    var
      Msg: string;
      Incompativel: Boolean;
      Motivo: TIncompativel;
    begin
      Msg := '';
      Incompativel := False;
      Motivo := inFabrica;
      try
        R.ExecutaReligando(Abre, Tela);
      except
        on E: EIncompativel do
        begin
          Msg := E.Message;
          Incompativel := True;
          Motivo := E.Motivo;
        end;
        on E: Exception do
          Msg := E.Message;
      end;
      if Msg <> '' then
        Anota(Tr('Controle remoto parou: ', 'Remote control stopped: ') + Msg);
      AtomicDecrement(FRodando);
      TThread.Queue(nil,
        procedure
        begin
          if FRemoto = R then
          begin
            FRemoto := nil;
            FSituacao := stDesligado;
            FAviso := Msg;
            FTela.Repaint;
            if Incompativel and Assigned(OnIncompativel) then
              OnIncompativel(Motivo, Msg)
            else if (Msg <> '') and Assigned(OnCaiu) then
              OnCaiu(Msg);
          end;
          R.Free;
        end);
    end).Start;
end;

procedure TTelaRadio.VisorClick(Sender: TObject);
begin
  if (FSituacao = stDesligado) and Assigned(OnTentaDeNovo) then
    OnTentaDeNovo();
end;

procedure TTelaRadio.Rearruma;
begin
  Arruma(nil);
end;

procedure TTelaRadio.ApagaTela(Liga: Boolean);
begin
  FApaga := Liga;
  if FRemoto <> nil then
    FRemoto.Apaga(Liga);
end;

procedure TTelaRadio.Desliga;
begin
  SoltaTudo;
  MarkMorse(False);
  if FRemoto <> nil then
  begin
    FRemoto.Parar := True;
    FRemoto := nil;
  end;
  FSituacao := stDesligado;
  MarcaPtt(False);
  FPttApertado := False;
end;

function TTelaRadio.EsperaParar(Ms: Cardinal): Boolean;
var
  Ate: UInt64;
begin
  Ate := TThread.GetTickCount64 + Ms;
  while (FRodando > 0) and (TThread.GetTickCount64 < Ate) do
    TThread.Sleep(20);
  Result := FRodando = 0;
end;

procedure TTelaRadio.PintaTela(Sender: TObject; Canvas: TCanvas);
var
  R, D: TRectF;
  W, H: Single;
begin
  R := FTela.LocalRect;
  D := RectF(R.Left, R.Top, R.Right, R.Bottom - 62);   // sem a tela do rádio, o aviso vai acima do S-meter
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := COR_TELA;
  Canvas.FillRect(R, 10, 10, AllCorners, 1);
  if (FImagem <> nil) and (FSituacao = stLigado) then
  begin
    // a tela do rádio, na proporção dela e no meio
    W := Min(R.Width, R.Height * RADIO_TELA_LARGURA / RADIO_TELA_ALTURA);
    H := W * RADIO_TELA_ALTURA / RADIO_TELA_LARGURA;
    D := RectF(R.CenterPoint.X - W / 2, R.CenterPoint.Y - H / 2, R.CenterPoint.X + W / 2, R.CenterPoint.Y + H / 2);
    Canvas.DrawBitmap(FImagem, RectF(0, 0, FImagem.Width, FImagem.Height), D, 1, True);
    if FEstado.TX = 1 then
    begin
      // transmitindo: o retrato não se pede com o PTT apertado, e a tela parada não mostraria o TX
      Canvas.Fill.Color := COR_PTT;
      Canvas.FillRect(RectF(D.Right - 58, D.Top + 6, D.Right - 6, D.Top + 32), 13, 13, AllCorners, 1);
      Canvas.Fill.Color := TAlphaColors.White;
      Canvas.Font.Size := 14;
      Canvas.Font.Style := [TFontStyle.fsBold];
      Canvas.FillText(RectF(D.Right - 58, D.Top + 6, D.Right - 6, D.Top + 32), 'TX', False, 1, [], TTextAlign.Center,
                      TTextAlign.Center);
    end;
  end
  else
    PintaEstado(Canvas, R);
  if (FAvisoTela <> '') and (FSituacao = stLigado) then
  begin
    // por que a tela do rádio não veio, ou o que falta nela, numa faixa no pé
    Canvas.Fill.Color := (COR_NAV and $00FFFFFF) or $E0000000;
    Canvas.FillRect(RectF(D.Left, D.Bottom - 44, D.Right, D.Bottom), 0, 0, [], 1);
    Canvas.Fill.Color := COR_AMBAR;
    Canvas.Font.Size := 12;
    Canvas.Font.Style := [];
    Canvas.FillText(RectF(D.Left + 8, D.Bottom - 44, D.Right - 8, D.Bottom), FAvisoTela, True, 1, [],
                    TTextAlign.Center, TTextAlign.Center);
  end;
end;

{ O estado como o rádio o mostraria: em cima o Bluetooth e a tensão; no meio a letra de quem recebe (ou TX), e ao lado
  o que está acontecendo e o S; embaixo o S-meter de 24 segmentos (2 por S até o S9, depois 1 por 10 dB). }
procedure TTelaRadio.PintaEstado(Canvas: TCanvas; const R: TRectF);
const
  MARCAS: array[0..7] of Integer = (2, 6, 10, 14, 18, 20, 22, 24);
  ROTULOS: array[0..7] of string = ('1', '3', '5', '7', '9', '+20', '+40', '+60');
var
  E: TEstadoRadio;
  P, Linha: TRectF;
  K: Integer;
  Seg, Vao, X, Y, Letra: Single;
  Cor: TAlphaColor;
  S: string;

  procedure Escreve(const Txt: string; const Onde: TRectF; Tamanho: Single; C: TAlphaColor; Negrito: Boolean;
    Alinha: TTextAlign = TTextAlign.Leading);
  begin
    Canvas.Font.Size := Tamanho;
    if Negrito then
      Canvas.Font.Style := [TFontStyle.fsBold]
    else
      Canvas.Font.Style := [];
    Canvas.Fill.Color := C;
    Canvas.FillText(Onde, Txt, False, 1, [], Alinha, TTextAlign.Center);
  end;

begin
  E := FEstado;
  P := R;
  P.Inflate(-14, -10);
  // a linha de cima
  Linha := RectF(P.Left, P.Top, P.Right, P.Top + 20);
  Escreve(RADIO_NOME, Linha, 12, COR_TEXTO_FRACO, True);
  if FSituacao = stLigado then
    Escreve(Format('%d,%d V', [E.Tensao div 10, E.Tensao mod 10]), Linha, 12, COR_TEXTO, True, TTextAlign.Trailing);
  if FSituacao <> stLigado then
  begin
    if (FSituacao = stConectando) and (FUltimoEstado > 0) then
      S := Tr('A ligação caiu. Reconectando...', 'The connection dropped. Reconnecting...')
    else if FSituacao = stConectando then
      S := Tr('Conectando ao rádio...', 'Connecting to the radio...')
    else if FAviso <> '' then
      S := FAviso + sLineBreak + sLineBreak + Tr('Toque aqui para tentar de novo.', 'Tap here to try again.')
    else
      S := Tr('Desconectado', 'Disconnected');
    Canvas.Font.Size := 14;
    Canvas.Fill.Color := COR_TEXTO_FRACO;
    Canvas.FillText(RectF(P.Left, P.Top + 24, P.Right, P.Bottom), S, True, 1, [], TTextAlign.Center, TTextAlign.Center);
    Exit;
  end;
  // a letra grande e o que está acontecendo
  Letra := Min(P.Height * 0.46, 64);
  Y := P.Top + 26;
  if E.TX = 1 then
  begin
    Cor := COR_AMBAR;
    S := 'TX';
  end
  else
  begin
    if E.RX = 4 then
      Cor := COR_VERDE
    else
      Cor := COR_TEXTO;
    S := E.Letra;
  end;
  Escreve(S, RectF(P.Left, Y, P.Left + Letra * 1.6, Y + Letra), Letra, Cor, True);
  X := P.Left + Letra * 1.7;
  if E.TX = 1 then
    S := Tr('Transmitindo', 'Transmitting')
  else if E.RX = 4 then
    S := Tr('Recebendo', 'Receiving')
  else if E.RX = 5 then
    S := 'Monitor'
  else
    S := Tr('Em espera', 'Standby');
  Escreve(S, RectF(X, Y + 2, P.Right, Y + Letra * 0.5), 15, Cor, True);
  if E.Sinal >= 0 then
    Escreve(TextoSinal(E.Sinal), RectF(X, Y + Letra * 0.5, P.Right, Y + Letra), 22, COR_TEXTO, True)
  else
    Escreve('—', RectF(X, Y + Letra * 0.5, P.Right, Y + Letra), 22, COR_TEXTO_FRACO, True);
  // o S-meter
  Y := P.Bottom - 34;
  Vao := 3;
  Seg := (P.Width - 23 * Vao) / 24;
  for K := 0 to 23 do
  begin
    if (E.Sinal > K) and ((E.RX in [4, 5]) or (E.TX = 1)) then
    begin
      if K < 18 then
        Canvas.Fill.Color := COR_VERDE
      else
        Canvas.Fill.Color := COR_AMBAR;
    end
    else
      Canvas.Fill.Color := COR_SUPERFICIE_ALTA;
    Canvas.FillRect(RectF(P.Left + K * (Seg + Vao), Y, P.Left + K * (Seg + Vao) + Seg, Y + 14), 2, 2, AllCorners, 1);
  end;
  for K := 0 to High(MARCAS) do
    Escreve(ROTULOS[K], RectF(P.Left + MARCAS[K] * (Seg + Vao) - Seg - 20, Y + 16, P.Left + MARCAS[K] * (Seg + Vao) + 20,
      Y + 32), 10, COR_TEXTO_FRACO, False, TTextAlign.Center);
end;

end.
