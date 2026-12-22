<#
.SYNOPSIS
  Gera a FMX.Platform.Timer.Android.pas corrigida desta pasta a partir do fonte do Delphi instalado.
.DESCRIPTION
  O fonte do Delphi é da Embarcadero e não pode ir para o repositório: fica aqui só a correção. O .dproj põe esta pasta
  no DCC_UnitSearchPath, e o dcc compila a unit daqui no lugar da .dcu da RAD.
  O defeito (Delphi 12.2): ao parar um timer, o TTimerRunnable.run faz ReleaseAndNil(FTimer), e o TAndroidTimer leva
  junto o próprio runnable, no meio do run. Com o log do Looper ligado (o realme liga), o Looper chama o toString dele
  depois do run, o Java chama o Delphi num objeto já liberado e o app cai: "NativeDispatchException: RTTI for type
  toString was not found". Pela fila do TThread, a liberação roda numa mensagem seguinte.
  O compilar.ps1 roda este script. Pela IDE, rode-o uma vez antes.
#>
$ErrorActionPreference = 'Stop'
$bds = (Get-ItemProperty 'HKCU:\Software\Embarcadero\BDS\23.0').RootDir.TrimEnd('\')
$unit = 'FMX.Platform.Timer.Android.pas'
$original = [IO.File]::ReadAllText("$bds\source\fmx\$unit")
$defeito = 'ReleaseAndNil(FTimer) ;'
if ([regex]::Matches($original, [regex]::Escape($defeito)).Count -ne 1) {
  throw "O $unit deste Delphi não é o que a correção conhece: confira se o TTimerRunnable.run ainda tem o defeito."
}
$corrigida = $original.Replace($defeito, 'TThread.ForceQueue(nil, procedure begin ReleaseAndNil(FTimer) end);')
[IO.File]::WriteAllText((Join-Path $PSScriptRoot $unit), $corrigida)
