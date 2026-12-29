unit CorrecoesFMX;

{ As correções do FMX do Delphi 12.2 que o app precisa, por fora: nada de cópia de unit do Delphi, que é da Embarcadero e
  não pode ir para o repositório. É o jeito da UCorrecoesFMX do beep.ninja. São três.

  O toque que virou rolagem não clica: o FMX clica ao soltar mesmo depois de uma rolagem, porque o controle anda junto
  com o dedo. Na tela de conectar, rolar a lista começando num rádio conectava nele. O TForm daqui só deixa o clique ir
  se o dedo subiu perto de onde desceu; com o mouse nada muda. Por isso esta unit é a última do uses da JanelaCelular:
  com a FMX.Forms depois dela, o TForm volta a ser o do FMX, sem erro de compilação. As páginas (ListaCelular) já
  decidiam sozinhas, com um limite menor. O segundo de dois toques rápidos segue sem clicar, como o FMX faz: ele cairia
  no que o primeiro abriu.

  O timer do Android: ao parar um timer, o FMX libera o objeto que o Java chama no meio do próprio run (o
  TTimerRunnable.run da FMX.Platform.Timer.Android). Com o log de mensagens do Looper ligado (o realme liga), o Android
  chama o toString desse objeto logo depois do run, já liberado, e o app cai: "NativeDispatchException: RTTI for type
  toString was not found". Aqui o serviço de timer do FMX é trocado por um igual, em que o timer parado só se libera
  quando o seguinte morre. Liberar pelo ForceQueue também resolve, mas acorda a thread principal mais uma vez a cada
  timer, e o FMX mata uns dez por segundo com o app parado: num Redmi, 27% a mais de CPU no fundo. A FMX.Platform
  registra o dela no initialization, que roda antes deste porque esta unit a usa.

  O teclado que a pessoa fecha, pela seta dele ou pelo gesto de voltar: o FMX só avisa que ele se escondeu quando foi ele
  quem mandou (TKeyboardStateChangedListener.onVirtualKeyboardFrameChanged, na FMX.VirtualKeyboard.Android), e reaberto do
  mesmo tamanho também não avisa. Do Android 11 em diante a JanelaCelular pergunta a altura ao Android; até o 10, sem o
  aviso a tela ficaria encolhida com o teclado já fechado. O Java chama os ouvintes na ordem em que entraram: o daqui
  entra depois do do FMX e, a cada mudança do teclado, manda o aviso que ele não mandou. É o mesmo dos outros apps.

  Atualizou o Delphi: se o run de lá não tiver mais o ReleaseAndNil(FTimer), a correção do timer sai; se ele passar a
  avisar sempre do teclado, o ouvinte não manda nada e também sai. }

interface

uses
  System.Types, System.UITypes, System.Classes, FMX.Types, FMX.Forms;

type
  TForm = class(FMX.Forms.TForm)
  private
    FDesceu: TPointF;   // onde o dedo desceu, na janela
  public
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single;
      DoClick: Boolean = True); override;
  end;

implementation

{$IFDEF ANDROID}
uses
  System.SysUtils, System.Diagnostics, System.Messaging, Androidapi.JNIBridge, Androidapi.JNI.JavaTypes,
  Androidapi.JNI.Os, Androidapi.JNI.Embarcadero, Androidapi.JNI.GraphicsContentViewText, Androidapi.Helpers,
  FMX.Platform, FMX.Platform.Android, FMX.Platform.UI.Android;
{$ENDIF}

const
  ANDOU_MAX = 20;   // dp: até onde o dedo anda e o toque ainda é toque, a conta do FMX para o OnTap

procedure TForm.MouseDown(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single);
begin
  FDesceu := PointF(AFormX, AFormY);
  inherited;
end;

procedure TForm.MouseUp(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single; DoClick: Boolean);
begin
  inherited MouseUp(Button, Shift, AFormX, AFormY,
    DoClick and (not (ssTouch in Shift) or (FDesceu.Distance(PointF(AFormX, AFormY)) <= ANDOU_MAX)));
end;

{$IFDEF ANDROID}
type
  TRelogio = class(TJavaLocal, JRunnable)
  private
    class var FMorto: TRelogio;
    var FIntervalo: Integer;
    FAcao: TTimerProc;
    FParado: Boolean;
  public
    constructor Create(Intervalo: Integer; const Acao: TTimerProc);
    procedure run; cdecl;
  end;

  TServicoDeTimer = class(TInterfacedObject, IFMXTimerService)
    function CreateTimer(Interval: Integer; TimerFunc: TTimerProc): TFmxHandle;
    function DestroyTimer(Timer: TFmxHandle): Boolean;
    function GetTick: Double;
  end;

  TOuvinteDoTeclado = class(TJavaLocal, JOnKeyboardStateChangedListener)
  private
    FAvisado: Boolean;   // o FMX já avisou desta mudança
    procedure Avisou(const Sender: TObject; const M: TMessage);
  public
    constructor Create;
    procedure onVirtualKeyboardFrameChanged(newFrame: JRect); cdecl;
    procedure onVirtualKeyboardWillHidden; cdecl;
    procedure onVirtualKeyboardWillShown; cdecl;
  end;

constructor TRelogio.Create(Intervalo: Integer; const Acao: TTimerProc);
begin
  inherited Create;
  FIntervalo := Intervalo;
  FAcao := Acao;
  TAndroidHelper.MainHandler.postDelayed(Self, FIntervalo);
end;

procedure TRelogio.run;
begin
  if FParado then
  begin
    // nunca se libera aqui: o Looper ainda usa este objeto depois do run. Quem o libera é o próximo que morrer, e até lá
    // o Looper já o largou
    FMorto.Free;
    FMorto := Self;
  end
  else
  begin
    try
      FAcao;
    except
      on E: Exception do
        Application.HandleException(E);
    end;
    // parado dentro da FAcao, ainda se agenda: é o run seguinte que o libera
    TAndroidHelper.MainHandler.postDelayed(Self, FIntervalo);
  end;
end;

function TServicoDeTimer.CreateTimer(Interval: Integer; TimerFunc: TTimerProc): TFmxHandle;
begin
  if (Interval > 0) and Assigned(TimerFunc) then
    Result := TFmxHandle(TRelogio.Create(Interval, TimerFunc))
  else
    Result := 0;
end;

function TServicoDeTimer.DestroyTimer(Timer: TFmxHandle): Boolean;
begin
  Result := Timer <> 0;
  if Result then
    TRelogio(Timer).FParado := True;
end;

function TServicoDeTimer.GetTick: Double;
begin
  Result := TStopwatch.GetTimeStamp / TStopwatch.Frequency;     // segundos, no CLOCK_MONOTONIC, como o do FMX
end;

constructor TOuvinteDoTeclado.Create;
begin
  inherited;
  TMessageManager.DefaultManager.SubscribeToMessage(TVKStateChangeMessage, Avisou);
  MainActivity.getVirtualKeyboard.addOnKeyboardStateChangedListener(Self);
end;

procedure TOuvinteDoTeclado.Avisou(const Sender: TObject; const M: TMessage);
begin
  FAvisado := True;
end;

procedure TOuvinteDoTeclado.onVirtualKeyboardFrameChanged(newFrame: JRect);
var
  Onde: TRect;
begin
  if not FAvisado then
  begin
    Onde.TopLeft := ConvertPixelToPoint(PointF(newFrame.left, newFrame.top)).Round;
    Onde.BottomRight := ConvertPixelToPoint(PointF(newFrame.right, newFrame.bottom)).Round;
    TMessageManager.DefaultManager.SendMessage(Self,
      TVKStateChangeMessage.Create(MainActivity.getVirtualKeyboard.isVirtualKeyboardShown, Onde), True);
  end;
  FAvisado := False;
end;

procedure TOuvinteDoTeclado.onVirtualKeyboardWillHidden;
begin
end;

procedure TOuvinteDoTeclado.onVirtualKeyboardWillShown;
begin
end;

initialization
  TPlatformServices.Current.RemovePlatformService(IFMXTimerService);
  TPlatformServices.Current.AddPlatformService(IFMXTimerService, TServicoDeTimer.Create);
  TOuvinteDoTeclado.Create;   // depois do ouvinte do FMX, criado no initialization da FMX.Platform
{$ENDIF}

end.
