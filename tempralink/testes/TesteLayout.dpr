program TesteLayout;

{ A janela do Tempra Link nas escalas da tela do Windows (100% a 200%), sem o PC estar nelas: o GetDpiForMonitor e o
  GetDpiForWindow respondem a escala pedida, e o DPI do sistema (o Screen.PixelsPerInch) também, como num PC com a tela
  naquela escala. A janela de verdade abre, passa por todas as páginas e por todas as pastas dos Ajustes, e o teste
  confere que nada se sobrepõe ao vizinho, que nada sai do painel em que está e que os textos cabem. Com uma pasta no
  segundo argumento, grava a foto de cada página nela.
  Uso: TesteLayout.exe <dpi> [pasta das fotos]   (96 = 100%, 120 = 125%, 144 = 150%, 168 = 175%, 192 = 200%) }

{$APPTYPE CONSOLE}
{$R '..\Recursos.res'}

uses
  Winapi.Windows, Winapi.Messages, Winapi.ShellScaling, System.SysUtils, System.Classes, System.Types, System.Rtti,
  System.Math, System.Generics.Collections, Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics,
  Vcl.Menus, Vcl.Imaging.pngimage, Visual, Principal;

const
  PW_RENDERFULLCONTENT = 2;

function PrintWindow(hwnd: HWND; hdcBlt: HDC; nFlags: UINT): BOOL; stdcall; external user32;

var
  Dpi: UINT;
  Fotos: string;
  Erros, Conferidos: Integer;
  F: TFormPrincipal;

// ---------- a escala fingida ----------

function DpiDoMonitor(hmonitor: HMONITOR; dpiType: TMonitorDpiType; out dpiX: UINT; out dpiY: UINT): HRESULT; stdcall;
begin
  dpiX := Dpi;
  dpiY := Dpi;
  Result := S_OK;
end;

function DpiDaJanela(hwnd: HWND): UINT; stdcall;
begin
  Result := Dpi;
end;

// Troca a função importada pela nossa: a entrada dela é um "jmp [endereço]" para a tabela de importação, e a tabela
// passa a apontar para a nossa (antes ou depois de o Windows a resolver, tanto faz).
procedure Desvia(Entrada, Nova: Pointer);
var
  P: PByte;
  Slot: PPointer;
  Antes: DWORD;
begin
  P := Entrada;
  if (P[0] <> $FF) or (P[1] <> $25) then
    raise Exception.CreateFmt('a entrada em %p não é um jmp [endereço] (%.2x %.2x)', [Entrada, P[0], P[1]]);
  Slot := PPointer(PPointer(P + 2)^);
  if not VirtualProtect(Slot, SizeOf(Pointer), PAGE_READWRITE, Antes) then
    RaiseLastOSError;
  Slot^ := Nova;
  VirtualProtect(Slot, SizeOf(Pointer), Antes, Antes);
end;

// O DPI do sistema, que o Windows dá ao programa na partida (o do monitor principal): o campo privado do Screen, pelo
// RTTI, ou pelo deslocamento que a propriedade PixelsPerInch lê.
procedure PoeDpiDoSistema;
var
  Ctx: TRttiContext;
  Campo: TRttiField;
  Prop: TRttiProperty;
  Ler: NativeUInt;
begin
  Campo := Ctx.GetType(TScreen).GetField('FPixelsPerInch');
  if Campo <> nil then
    Campo.SetValue(Screen, Integer(Dpi))
  else
  begin
    Prop := Ctx.GetType(TScreen).GetProperty('PixelsPerInch');
    Ler := NativeUInt(TRttiInstanceProperty(Prop).PropInfo^.GetProc);
    if Ler and $FF000000 <> $FF000000 then
      raise Exception.Create('o Screen.PixelsPerInch não lê um campo');
    PInteger(PByte(Screen) + (Ler and $00FFFFFF))^ := Dpi;
  end;
end;

// A janela pode passar do tamanho da tela deste PC: o Windows a limitaria ao monitor (pelo WM_GETMINMAXINFO), e o
// teste confere o layout nos tamanhos da escala, não no da tela em que roda.
type
  TGancho = class
    class var Velho: TWndMethod;
    class procedure Janela(var M: TMessage);
  end;

class procedure TGancho.Janela(var M: TMessage);
begin
  Velho(M);
  if M.Msg = WM_GETMINMAXINFO then
  begin
    PMinMaxInfo(M.LParam)^.ptMaxTrackSize := Point(10000, 10000);
    PMinMaxInfo(M.LParam)^.ptMaxSize := Point(10000, 10000);
  end;
end;

// ---------- as conferências ----------

procedure Problema(const S: string);
begin
  Writeln('FALHOU ', S);
  Inc(Erros);
end;

procedure Confere(Ok: Boolean; const Oque: string);
begin
  if Ok then
    Writeln('ok     ', Oque)
  else
    Problema(Oque);
end;

procedure Espera(Ms: Cardinal);
var
  Fim: UInt64;
begin
  Fim := GetTickCount64 + Ms;
  repeat
    Application.ProcessMessages;
    Sleep(10);
  until GetTickCount64 >= Fim;
end;

// as caixas de aviso e de pergunta (o #32770 do MessageBox) desta thread se fecham sozinhas: o teste não para nelas
function AchaCaixa(W: HWND; L: LPARAM): BOOL; stdcall;
var
  Classe: array[0..63] of Char;
  B: HWND;
begin
  Result := True;
  GetClassName(W, Classe, Length(Classe));
  if (string(Classe) = '#32770') and IsWindowVisible(W) then
  begin
    B := GetDlgItem(W, IDCANCEL);
    if B = 0 then
      B := GetDlgItem(W, IDOK);
    if B <> 0 then
      PostMessage(B, BM_CLICK, 0, 0);
    Result := False;
  end;
end;

procedure Responde(W: HWND; Msg: UINT; Id: UINT_PTR; Tempo: DWORD); stdcall;
begin
  EnumThreadWindows(GetCurrentThreadId, @AchaCaixa, 0);
end;

function Nome(C: TControl): string;
begin
  if C.Name <> '' then
    Result := C.Name
  else if (C is TButton) or (C is TLabel) or (C is TCheckBox) or (C is TPanel) then
    Result := Format('%s "%s"', [C.ClassName, Copy(TButton(C).Caption, 1, 24)])
  else
    Result := C.ClassName;
end;

function Caminho(C: TControl): string;
begin
  Result := Nome(C);
  while (C.Parent <> nil) and (C.Parent <> F) do
  begin
    C := C.Parent;
    Result := Nome(C) + '/' + Result;
  end;
end;

function Ret(const R: TRect): string;
begin
  Result := Format('(%d,%d %dx%d)', [R.Left, R.Top, R.Width, R.Height]);
end;

function Visivel(C: TControl): Boolean;
begin
  if C is TWinControl then
    Result := TWinControl(C).Showing
  else
    Result := C.Visible and (C.Parent <> nil) and C.Parent.Showing;
end;

// O tamanho de um texto na fonte do controle, numa linha ou quebrado na largura dada.
function MedeTexto(C: TControl; const Texto: string; Largura: Integer; Quebra: Boolean): TSize;
var
  B: TBitmap;
  R: TRect;
  Bandeiras: UINT;
begin
  B := TBitmap.Create;
  try
    B.Canvas.Font := TButton(C).Font;   // a Font é a mesma propriedade protegida do TControl
    R := Rect(0, 0, Max(Largura, 1), 0);
    Bandeiras := DT_CALCRECT or DT_NOPREFIX;
    if Quebra then
      Bandeiras := Bandeiras or DT_WORDBREAK
    else
      Bandeiras := Bandeiras or DT_SINGLELINE;
    DrawText(B.Canvas.Handle, PChar(Texto), Length(Texto), R, Bandeiras);
    Result := TSize.Create(R.Width, R.Height);
  finally
    B.Free;
  end;
end;

function E(X: Integer): Integer;
begin
  Result := MulDiv(X, F.CurrentPPI, 96);
end;

procedure ConfereTexto(C: TControl; const Onde: string);
var
  S: TSize;
  T: string;
begin
  if C is TLabel then
  begin
    T := TLabel(C).Caption;
    if (T = '') or TLabel(C).AutoSize and not TLabel(C).WordWrap then
      Exit;
    S := MedeTexto(C, T, C.Width, TLabel(C).WordWrap);
    if TLabel(C).WordWrap then
    begin
      if S.Height > C.Height then
        Problema(Format('%s: %s: o texto quebrado pede %d px de altura e o rótulo tem %d', [Onde, Caminho(C), S.Height,
                                                                                          C.Height]));
    end
    // com reticências o corte é de propósito, e vale se o texto inteiro aparecer na dica do mouse
    else if (S.Width > C.Width) and not ((TLabel(C).EllipsisPosition <> epNone) and C.ShowHint and (C.Hint = T)) then
      Problema(Format('%s: %s: o texto pede %d px e o rótulo tem %d ("%s")', [Onde, Caminho(C), S.Width, C.Width, T]));
  end
  else if (C is TButton) and (TButton(C).Caption <> '') then
  begin
    S := MedeTexto(C, StripHotkey(TButton(C).Caption), 0, False);
    if S.Width + E(12) > C.Width then
      Problema(Format('%s: %s: o texto pede %d px (com a borda) e o botão tem %d', [Onde, Caminho(C), S.Width + E(12),
                                                                                    C.Width]));
  end
  else if ((C is TCheckBox) or (C is TRadioButton)) and (TButton(C).Caption <> '') then
  begin
    S := MedeTexto(C, StripHotkey(TButton(C).Caption), 0, False);
    if S.Width + E(20) > C.Width then
      Problema(Format('%s: %s: o texto pede %d px (com a caixa) e o controle tem %d', [Onde, Caminho(C),
                                                                                       S.Width + E(20), C.Width]));
  end;
end;

// Os filhos visíveis de cada painel: nenhum por cima de outro, nenhum fora do painel, e os textos cabendo.
procedure ConfereFilhos(P: TWinControl; const Onde: string);
var
  Filhos: TList<TControl>;
  I, J: Integer;
  A, B: TControl;
  Area, X: TRect;
begin
  Filhos := TList<TControl>.Create;
  try
    for I := 0 to P.ControlCount - 1 do
      if Visivel(P.Controls[I]) then
        Filhos.Add(P.Controls[I]);
    Area := P.ClientRect;
    for I := 0 to Filhos.Count - 1 do
    begin
      A := Filhos[I];
      Inc(Conferidos);
      for J := I + 1 to Filhos.Count - 1 do
      begin
        B := Filhos[J];
        if IntersectRect(X, A.BoundsRect, B.BoundsRect) then
          Problema(Format('%s: %s %s e %s %s se sobrepõem', [Onde, Caminho(A), Ret(A.BoundsRect), Nome(B),
                                                            Ret(B.BoundsRect)]));
      end;
      if not (P is TScrollingWinControl) and not Area.Contains(A.BoundsRect) then
        Problema(Format('%s: %s %s sai de %s %s', [Onde, Caminho(A), Ret(A.BoundsRect), Nome(P), Ret(Area)]));
      ConfereTexto(A, Onde);
      if A is TWinControl then
        ConfereFilhos(TWinControl(A), Onde);
    end;
  finally
    Filhos.Free;
  end;
end;

procedure Fotografa(const Nome: string);
var
  B: TBitmap;
  P: TPngImage;
  R: TRect;
begin
  if Fotos = '' then
    Exit;
  GetWindowRect(F.Handle, R);
  B := TBitmap.Create;
  P := TPngImage.Create;
  try
    B.SetSize(R.Width, R.Height);
    PrintWindow(F.Handle, B.Canvas.Handle, PW_RENDERFULLCONTENT);
    P.Assign(B);
    P.SaveToFile(IncludeTrailingPathDelimiter(Fotos) + Format('%d-%s.png', [Dpi, Nome]));
  finally
    P.Free;
    B.Free;
  end;
end;

function Arquivo(const S: string): string;
var
  C: Char;
begin
  Result := '';
  for C in S do
    if CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9']) then
      Result := Result + C
    else if (Result <> '') and (Result[Length(Result)] <> '-') then
      Result := Result + '-';
end;

procedure ConferePagina(const Onde, Foto: string);
begin
  Espera(150);
  ConfereFilhos(F, Onde);
  Fotografa(Foto);
end;

// Todas as páginas, e nos Ajustes todas as pastas, num tamanho da janela.
procedure TestaPaginas(const Tamanho: string);
var
  C, P: Integer;
  Pagina: string;
begin
  Writeln(Format('       a janela %s: %dx%d', [Tamanho, F.Width, F.Height]));
  for C := 0 to F.ListaNav.Count - 1 do
  begin
    F.ListaNav.ItemIndex := C;
    F.ListaNavClick(nil);
    Pagina := Tamanho + ': ' + F.ListaNav.Items[C];
    if not (SameText(F.ListaNav.Items[C], 'Ajustes') or SameText(F.ListaNav.Items[C], 'Settings')) then
      ConferePagina(Pagina, Format('%s-%d-%s', [Tamanho, C, Arquivo(F.ListaNav.Items[C])]))
    else
      for P := 0 to F.ListaPastas.Count - 1 do
      begin
        F.ListaPastas.ItemIndex := P;
        F.ListaPastasClick(nil);
        ConferePagina(Pagina + ' > ' + F.ListaPastas.Items[P],
                      Format('%s-%d-%s-%s', [Tamanho, C, Arquivo(F.ListaNav.Items[C]),
                                             Arquivo(F.ListaPastas.Items[P])]));
        // v192: na pasta TX, o painel do SOUND do ROGER, no lugar do editor de notas
        if F.ListaPastas.Items[P] = 'TX' then
        begin
          F.EscolheAbaRoger(3);
          ConferePagina(Pagina + ' > TX > SOUND', Format('%s-%d-%s-TX-SOUND', [Tamanho, C, Arquivo(F.ListaNav.Items[C])]));
          F.EscolheAbaRoger(0);
        end;
      end;
  end;
end;

// Numa janela menor que o conteúdo, a barra de rolagem daquele lado aparece (o conteúdo não encolhe nem corta).
procedure ConfereRolagem(const Tamanho: string);
begin
  Confere((F.ClientWidth >= F.HorzScrollBar.Range) or F.HorzScrollBar.IsScrollBarVisible,
          Format('%s: o conteúdo de %d px numa janela de %d rola na horizontal, ou cabe',
                 [Tamanho, F.HorzScrollBar.Range, F.ClientWidth]));
  Confere((F.ClientHeight >= F.VertScrollBar.Range) or F.VertScrollBar.IsScrollBarVisible,
          Format('%s: o conteúdo de %d px numa janela de %d rola na vertical, ou cabe',
                 [Tamanho, F.VertScrollBar.Range, F.ClientHeight]));
end;

// O tamanho com que a janela abre (o do projeto, na escala), o menor que ela aceita e um bem menor, de uma tela
// pequena para a escala (o mínimo só vai até a área útil do monitor, e dali para baixo o conteúdo rola).
// v207: o controle remoto com o teclado do KSUN HF123D, as laterais entre a VFO/MR e a A/B, e de volta ao do BJ-8300
procedure TestaKsun(const Tamanho: string);
var
  C: Integer;
begin
  C := F.ListaNav.Items.IndexOf('Controle remoto');
  if C < 0 then
    C := F.ListaNav.Items.IndexOf('Remote control');
  Confere(C >= 0, Tamanho + ': a página Controle remoto');
  F.ListaNav.ItemIndex := C;
  F.ListaNavClick(nil);
  F.MostraTeclado(True);
  Espera(50);
  ConferePagina(Tamanho + ': Controle remoto, HF123D', Tamanho + '-ksun');
  F.MostraTeclado(False);
end;

procedure TestaTamanhos;
begin
  F.ClientWidth := MulDiv(1180, F.CurrentPPI, 96);
  F.ClientHeight := MulDiv(720, F.CurrentPPI, 96);
  ConfereRolagem('normal');
  TestaPaginas('normal');
  TestaKsun('normal');
  F.Width := F.Constraints.MinWidth;
  F.Height := F.Constraints.MinHeight;
  ConfereRolagem('minimo');
  TestaPaginas('minimo');
  TestaKsun('minimo');
  F.Constraints.MinWidth := 0;
  F.Constraints.MinHeight := 0;
  F.Width := MulDiv(800, F.CurrentPPI, 96);
  F.Height := MulDiv(500, F.CurrentPPI, 96);
  ConfereRolagem('pequena');
  TestaPaginas('pequena');
  TestaKsun('pequena');
end;

// um campo privado da janela, pelo RTTI; nil se ela não o tem
function Campo(const Nome: string): TObject;
var
  Ctx: TRttiContext;
  C: TRttiField;
begin
  C := Ctx.GetType(F.ClassType).GetField(Nome);
  if C = nil then
    Result := nil
  else
    Result := C.GetValue(F).AsObject;
end;

// As faixas do alto de uma vez (cada uma só aparece numa situação: o rádio mais lento que o cabo, um firmware ou um
// Tempra Link novo, os canais que mudaram de número; o app que não tem uma pula ela), com textos do tamanho dos de
// verdade, no tamanho normal.
procedure TestaFaixas;
const
  FAIXAS: array[0..3] of string = ('Canais', 'Velocidade', 'Firmware', 'Programa');
  TEXTOS: array[0..3] of string = (
    'Os canais 10 a 14 mudaram de número: o 10 foi para o 11, o 11 para o 12, o 12 para o 13 e o 13 para o 14.',
    'O cabo conversou com o rádio a 57600. Para ir mais rápido, mude no rádio SYSTEM > CABLE SPEED para 115200 ' +
    'ou 460800 e conecte de novo. Se o Tempra Link deixar de achar o rádio, volte o CABLE SPEED para a última ' +
    'velocidade que funcionou: é a mais rápida que o seu cabo aguenta.',
    'Há um firmware novo para o rádio: a V4.5T (ele está com a V4.4T).',
    'Há um Tempra Link novo: a versão 1.6 (esta é a 1.5).');
var
  I: Integer;
begin
  F.ClientWidth := MulDiv(1180, F.CurrentPPI, 96);
  F.ClientHeight := MulDiv(720, F.CurrentPPI, 96);
  for I := 0 to High(FAIXAS) do
    if Campo('FFaixa' + FAIXAS[I]) <> nil then
    begin
      (Campo('FTexto' + FAIXAS[I]) as TLabel).Caption := TEXTOS[I];
      (Campo('FFaixa' + FAIXAS[I]) as TPanel).Visible := True;
    end;
  F.Width := F.Width + 1;   // o OnResize de verdade, que arruma as telas
  F.Width := F.Width - 1;
  F.ListaNav.ItemIndex := 0;
  F.ListaNavClick(nil);
  ConferePagina('faixas: ' + F.ListaNav.Items[0], 'faixas-0-' + Arquivo(F.ListaNav.Items[0]));
end;

// A janela posta dentro da área útil do monitor (Visual.NaTela): menor que ela e inteira nela.
procedure TestaNaTela;

  procedure Caso(const Janela, Area, Esperado: TRect; const Oque: string);
  var
    R: TRect;
  begin
    R := NaTela(Janela, Area);
    Confere(R = Esperado, Format('NaTela: %s: %s', [Oque, Ret(R)]));
  end;

begin
  Caso(Rect(100, 50, 1296, 809), Rect(0, 0, 1920, 1040), Rect(100, 50, 1296, 809), 'cabe e fica onde está');
  Caso(Rect(-20, -10, 1176, 749), Rect(0, 0, 1920, 1040), Rect(0, 0, 1196, 759), 'entra pela esquerda e por cima');
  Caso(Rect(800, 400, 1996, 1159), Rect(0, 0, 1920, 1040), Rect(724, 281, 1920, 1040),
       'volta pela direita e por baixo');
  Caso(Rect(85, 90, 1580, 1036), Rect(0, 0, 1366, 728), Rect(0, 0, 1366, 728), 'maior que a tela de 1366 x 768');
  Caso(Rect(0, 0, 2077, 1322), Rect(1920, 0, 3840, 1040), Rect(1920, 0, 3840, 1040), 'no segundo monitor');
end;

var
  X, Y: UINT;

begin
  try
    Dpi := StrToIntDef(ParamStr(1), 0);
    if Dpi < 96 then
      raise Exception.Create('uso: TesteLayout.exe <dpi> [pasta das fotos]');
    Fotos := ParamStr(2);
    if Fotos <> '' then
      ForceDirectories(Fotos);
    Desvia(@Winapi.ShellScaling.GetDpiForMonitor, @DpiDoMonitor);
    Desvia(@Winapi.Windows.GetDpiForWindow, @DpiDaJanela);
    PoeDpiDoSistema;
    Winapi.ShellScaling.GetDpiForMonitor(0, MDT_EFFECTIVE_DPI, X, Y);
    Confere((Y = Dpi) and (Screen.PixelsPerInch = Integer(Dpi)),
            Format('a escala fingida: %d%%', [MulDiv(Dpi, 100, 96)]));
    Application.Initialize;
    LigaEstilo;
    Application.CreateForm(TFormPrincipal, FormPrincipal);
    F := FormPrincipal;
    TGancho.Velho := F.WindowProc;
    F.WindowProc := TGancho.Janela;
    SetTimer(0, 0, 100, @Responde);
    F.Show;
    Espera(300);
    Confere(F.CurrentPPI = Integer(Dpi), Format('a janela abriu na escala (CurrentPPI %d)', [F.CurrentPPI]));
    TestaNaTela;
    TestaTamanhos;
    TestaFaixas;
  except
    on Ex: Exception do
    begin
      Writeln('ERRO ', Ex.ClassName, ': ', Ex.Message);
      Inc(Erros);
    end;
  end;
  if Erros = 0 then
    Writeln(Format('o layout a %d%% passou (%d controles conferidos)', [MulDiv(Dpi, 100, 96), Conferidos]))
  else
    Writeln(Format('%d problema(s) no layout a %d%%', [Erros, MulDiv(Dpi, 100, 96)]));
  Halt(Min(Erros, 255));
end.
