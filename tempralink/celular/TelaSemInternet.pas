unit TelaSemInternet;

{ A tela que entra no lugar do anúncio que não carregou por falta de internet, depois de ler ou de gravar: diz por quê, e
  só fecha quando a barra enche (5 s). O que o app fez já está feito quando ela aparece, e nada mais fica preso. }

interface

uses
  System.SysUtils, System.Classes, System.Types, FMX.Types, FMX.Objects, FMX.Layouts, FMX.Ani, TemaCelular;

type
  TTelaSemInternet = class
  private
    FRaiz, FTrilha, FCheio, FContinuar: TRectangle;
    FRotulo: TText;
    FEnche: TFloatAnimation;
    procedure Libera(Sim: Boolean);
    procedure Encheu(Sender: TObject);
    procedure ContinuarClick(Sender: TObject);
    function Aberta_: Boolean;
  public
    constructor Create(Pai: TFmxObject);
    procedure Abre;
    // Antes de a barra encher, não faz nada.
    procedure Fecha;
    property Aberta: Boolean read Aberta_;
  end;

implementation

uses
  Idioma;

const
  ESPERA_SEG = 5;
  // as barras do sinal e um X
  ICONE_SEM_SINAL = 'M3 15 L6 15 L6 20 L3 20 Z M8 12.5 L11 12.5 L11 20 L8 20 Z M13 9 L16 9 L16 20 L13 20 Z ' +
    'M18 4 L21 4 L21 20 L18 20 Z M3 4.4 L4.4 3 L6.5 5.1 L8.6 3 L10 4.4 L7.9 6.5 L10 8.6 L8.6 10 L6.5 7.9 L4.4 10 ' +
    'L3 8.6 L5.1 6.5 Z';

constructor TTelaSemInternet.Create(Pai: TFmxObject);
var
  Meio, Alto: TLayout;
  I: TPath;
  T: TText;
begin
  inherited Create;
  FRaiz := Caixa(Pai, COR_FUNDO, 0);
  FRaiz.Align := TAlignLayout.Contents;
  FRaiz.Visible := False;
  Meio := TLayout.Create(FRaiz);
  Meio.Parent := FRaiz;
  Meio.Align := TAlignLayout.VertCenter;
  Meio.Height := 330;
  Meio.Margins.Rect := RectF(32, 0, 32, 0);

  Alto := TLayout.Create(Meio);
  Alto.Parent := Meio;
  Alto.Align := TAlignLayout.Top;
  Alto.Height := 76;
  I := Icone(Alto, ICONE_SEM_SINAL, COR_AMBAR);
  I.Align := TAlignLayout.Center;
  I.Width := 52;
  I.Height := 52;
  T := Texto(Meio, Tr('Sem internet', 'No internet'), 22, COR_TEXTO, True);
  T.Align := TAlignLayout.Top;
  T.Position.Y := 100;
  T.Height := 36;
  T := Texto(Meio, Tr('Não deu para carregar o anúncio, e são eles que mantêm o Tempra Link gratuito. Sempre que ' +
                      'puder, use o app com a internet ligada.',
                      'The ad could not load, and ads are what keep Tempra Link free. Whenever you can, use the app ' +
                      'with the internet on.'), 15, COR_TEXTO_FRACO);
  T.Align := TAlignLayout.Top;
  T.Position.Y := 200;
  T.Height := 92;
  T.TextSettings.WordWrap := True;

  FTrilha := Caixa(Meio, COR_SUPERFICIE_ALTA, 4);
  FTrilha.Align := TAlignLayout.Top;
  FTrilha.Position.Y := 300;
  FTrilha.Height := 8;
  FTrilha.Margins.Top := 16;
  FCheio := Caixa(FTrilha, COR_AMBAR, 4);
  FCheio.Height := FTrilha.Height;
  FEnche := TFloatAnimation.Create(FCheio);
  FEnche.Parent := FCheio;
  FEnche.PropertyName := 'Width';
  FEnche.Duration := ESPERA_SEG;
  FEnche.OnFinish := Encheu;

  FContinuar := Caixa(Meio, COR_AMBAR, 16);
  FContinuar.Align := TAlignLayout.Bottom;
  FContinuar.Height := 52;
  FContinuar.OnClick := ContinuarClick;
  FRotulo := Texto(FContinuar, Tr('Continuar', 'Continue'), 16, COR_NAV, True);
  FRotulo.Align := TAlignLayout.Client;
end;

function TTelaSemInternet.Aberta_: Boolean;
begin
  Result := FRaiz.Visible;
end;

procedure TTelaSemInternet.Abre;
begin
  Libera(False);
  FCheio.Width := 0;
  FRaiz.Visible := True;
  FRaiz.BringToFront;
  FEnche.StopValue := FTrilha.Width;   // só visível ela tem a largura da janela
  FEnche.Start;
end;

procedure TTelaSemInternet.Libera(Sim: Boolean);
begin
  FContinuar.Enabled := Sim;
  FContinuar.Opacity := 1;   // desabilitado, o FMX o apaga, e o texto some no fundo escuro: aqui quem diz é a cor
  if Sim then
  begin
    FContinuar.Fill.Color := COR_AMBAR;
    FRotulo.TextSettings.FontColor := COR_NAV;
  end
  else
  begin
    FContinuar.Fill.Color := COR_SUPERFICIE_ALTA;
    FRotulo.TextSettings.FontColor := COR_TEXTO_FRACO;
  end;
end;

procedure TTelaSemInternet.Encheu(Sender: TObject);
begin
  Libera(True);
end;

procedure TTelaSemInternet.ContinuarClick(Sender: TObject);
begin
  Fecha;
end;

procedure TTelaSemInternet.Fecha;
begin
  if FContinuar.Enabled then
    FRaiz.Visible := False;
end;

end.
