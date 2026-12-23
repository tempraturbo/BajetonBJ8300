unit CorrecoesFMX;

{ As correções do FMX do Delphi 12.2 que o app precisa, por fora: nada de cópia de unit do Delphi, que é da Embarcadero e
  não pode ir para o repositório. É o jeito da UCorrecoesFMX do beep.ninja. São duas.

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
  registra o dela no initialization, que roda antes deste porque esta unit a usa. }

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
  System.SysUtils, System.Diagnostics, Androidapi.JNIBridge, Androidapi.JNI.JavaTypes,
  Androidapi.JNI.Os, Androidapi.Helpers, FMX.Platform;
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

initialization
  TPlatformServices.Current.RemovePlatformService(IFMXTimerService);
  TPlatformServices.Current.AddPlatformService(IFMXTimerService, TServicoDeTimer.Create);
{$ENDIF}

end.
