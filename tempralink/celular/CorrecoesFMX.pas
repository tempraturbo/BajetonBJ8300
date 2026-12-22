unit CorrecoesFMX;

{ As correções do FMX do Delphi 12.2 que o app precisa, por fora: nada de cópia de unit do Delphi, que é da Embarcadero e
  não pode ir para o repositório. É o jeito da UCorrecoesFMX do beep.ninja.

  O timer do Android: ao parar um timer, o FMX libera o objeto que o Java chama no meio do próprio run (o
  TTimerRunnable.run da FMX.Platform.Timer.Android). Com o log de mensagens do Looper ligado (o realme liga), o Android
  chama o toString desse objeto logo depois do run, já liberado, e o app cai: "NativeDispatchException: RTTI for type
  toString was not found". Aqui o serviço de timer do FMX é trocado por um igual, que libera o objeto numa mensagem
  seguinte. A FMX.Platform registra o dela no initialization, que roda antes deste porque esta unit a usa. }

interface

implementation

{$IFDEF ANDROID}
uses
  System.SysUtils, System.Classes, System.Diagnostics, Androidapi.JNIBridge, Androidapi.JNI.JavaTypes,
  Androidapi.JNI.Os, Androidapi.Helpers, FMX.Types, FMX.Platform, FMX.Forms;

type
  TRelogio = class(TJavaLocal, JRunnable)
  private
    FIntervalo: Integer;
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
    // nunca aqui dentro: o Looper ainda usa este objeto depois do run
    TThread.ForceQueue(nil, procedure begin Free end)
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
