program TesteLayout;

{ A janela do Tempra Link nas escalas da tela do Windows (100% a 200%), sem o PC estar nelas: o GetDpiForMonitor e o
  GetDpiForWindow respondem a escala pedida, e o DPI do sistema (o Screen.PixelsPerInch) também, como num PC com a tela
  naquela escala. A janela de verdade abre, passa por todas as páginas e por todas as pastas dos Ajustes, e o teste
  confere que nada se sobrepõe ao vizinho, que nada sai do painel em que está e que os textos cabem. A página Mensagens
  se usa de verdade, com o controle remoto numa thread e o rádio simulado do outro lado. Com uma pasta no segundo
  argumento, grava a foto de cada página nela.
  Uso: TesteLayout.exe <dpi> [pasta das fotos]   (96 = 100%, 120 = 125%, 144 = 150%, 168 = 175%, 192 = 200%) }

{$APPTYPE CONSOLE}
{$R '..\Recursos.res'}

uses
  Winapi.Windows, Winapi.Messages, Winapi.ShellScaling, System.SysUtils, System.Classes, System.Types, System.Rtti,
  System.Math, System.StrUtils, System.Generics.Collections, Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics,
  Vcl.Menus, Vcl.Imaging.pngimage, Visual, Principal, Idioma, Transporte, Remoto, Mensagens, Chat, PaginaMensagens,
  TelaBJ, SimuladorBJ;

const
  PW_RENDERFULLCONTENT = 2;

function PrintWindow(hwnd: HWND; hdcBlt: HDC; nFlags: UINT): BOOL; stdcall; external user32;

var
  Dpi: UINT;
  Fotos: string;
  Erros, Conferidos: Integer;
  F: TFormPrincipal;
  Rolam: TStringList;   // as páginas que não couberam no tamanho da vez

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
    CheckSynchronize;   // num programa de console, a VCL não o chama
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

// um campo privado, pelo RTTI; vazio se o objeto não o tem
function ValorDe(O: TObject; const Nome: string): TValue;
var
  Ctx: TRttiContext;
  C: TRttiField;
begin
  C := Ctx.GetType(O.ClassType).GetField(Nome);
  if C = nil then
    Result := TValue.Empty
  else
    Result := C.GetValue(O);
end;

function Campo(const Nome: string): TObject;
begin
  Result := nil;
  if not ValorDe(F, Nome).IsEmpty then
    Result := ValorDe(F, Nome).AsObject;
end;

// O que está naquele ponto da caixa é uma barra de rolagem: com o estilo da VCL, uma janelinha irmã dela, por cima do
// lugar da barra. O IsScrollBarVisible não serve: ele só diz que a barra foi pedida, e a janela principal, que rolava até
// a 1.7 do BJ-8300, a pedia e nunca a mostrava.
function BarraEm(C: TWinControl; X, Y: Integer): Boolean;
var
  Classe: array[0..63] of Char;
begin
  GetClassName(ChildWindowFromPointEx(C.Parent.Handle, Point(C.Left + X, C.Top + Y), CWP_SKIPINVISIBLE), Classe,
               Length(Classe));
  Result := string(Classe).EndsWith('TScrollWindow');
end;

// A página rola na caixa dela, e só quando não cabe: as barras na tela são as dos lados que faltam, a roda do mouse anda,
// e no fim delas a ponta da página aparece. O menu e as barras de cima e de baixo ficam sempre no lugar.
procedure ConfereRolagem(const Onde: string);
var
  C: TScrollingWinControl;
  H, V: Boolean;
begin
  C := Campo('FRolagem') as TScrollingWinControl;
  H := C.HorzScrollBar.Range > C.ClientWidth;
  V := C.VertScrollBar.Range > C.ClientHeight;
  if H or V then
    Rolam.Add(Onde);
  if (BarraEm(C, C.ClientWidth div 2, C.Height - 5) <> H) or (BarraEm(C, C.Width - 5, C.ClientHeight div 2) <> V) then
    Problema(Format('%s: a página pede %dx%d num lugar de %dx%d, e as barras na tela não são as que faltam',
                    [Onde, C.HorzScrollBar.Range, C.VertScrollBar.Range, C.ClientWidth, C.ClientHeight]));
  SendMessage(F.Cartoes.Handle, WM_MOUSEWHEEL, WPARAM(Word(-WHEEL_DELTA)) shl 16, 0);
  if (C.VertScrollBar.Position > 0) <> V then
    Problema(Format('%s: a roda do mouse levou a página a %d', [Onde, C.VertScrollBar.Position]));
  C.HorzScrollBar.Position := C.HorzScrollBar.Range;
  C.VertScrollBar.Position := C.VertScrollBar.Range;
  if (F.Cartoes.BoundsRect.BottomRight <> C.ClientRect.BottomRight) or
     (F.PainelNav.BoundsRect <> Rect(0, 0, F.PainelNav.Width, F.ClientHeight)) or
     (F.PainelConteudo.BoundsRect <> Rect(F.PainelNav.Width, 0, F.ClientWidth, F.ClientHeight)) then
    Problema(Format('%s: no fim das barras, a página está em %s num lugar de %s, ou o menu saiu do lugar',
                    [Onde, Ret(F.Cartoes.BoundsRect), Ret(C.ClientRect)]));
  C.HorzScrollBar.Position := 0;
  C.VertScrollBar.Position := 0;
end;

procedure ConferePagina(const Onde, Foto: string);
begin
  Espera(150);
  ConfereFilhos(F, Onde);
  Fotografa(Foto);
  ConfereRolagem(Onde);
end;

// Todas as páginas, e nos Ajustes todas as pastas, num tamanho da janela.
procedure TestaPaginas(const Tamanho: string);
var
  C, P: Integer;
  Pagina: string;
  Barra: TControlScrollBar;
begin
  Writeln(Format('       a janela %s: %dx%d', [Tamanho, F.Width, F.Height]));
  Rolam.Clear;
  Barra := (Campo('FRolagem') as TScrollingWinControl).VertScrollBar;
  for C := 0 to F.ListaNav.Count - 1 do
  begin
    Barra.Position := Barra.Range;   // a página que estava aberta, rolada até o fim: a seguinte abre no começo
    F.ListaNav.ItemIndex := C;
    F.ListaNavClick(nil);
    if Barra.Position > 0 then
      Problema(Format('%s: a página %s abriu rolada', [Tamanho, F.ListaNav.Items[C]]));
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
        if F.PainelRoger.Visible then
          Confere(F.GradeAjustes.VisibleRowCount = F.GradeAjustes.RowCount - 1,
                  Format('%s: a lista da pasta TX aparece inteira em cima do editor (%d de %d linhas)',
                         [Tamanho, F.GradeAjustes.VisibleRowCount, F.GradeAjustes.RowCount - 1]));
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

// O tamanho com que a janela abre (o do projeto, na escala), o menor que ela aceita e um bem menor, de uma tela
// pequena para a escala (o mínimo só vai até a área útil do monitor). No menor, só rolam as páginas que não têm o que
// encolher.
procedure VaiPara(const Pt, En: string);
begin
  F.ListaNav.ItemIndex := F.ListaNav.Items.IndexOf(Tr(Pt, En));
  F.ListaNavClick(nil);
end;

// O controle remoto com o teclado de cada rádio (o SYSTEM > KEYPAD): as laterais, com as que só os outros dois têm.
// As teclas na escala da janela: o teclado enche a largura do painel, e cada uma tem altura para o que está escrito
// nela (a 1.7 as fazia com as medidas de 100% em qualquer escala).
procedure ConfereEscala(const Onde: string);
var
  I, Direita, Baixa: Integer;
  T: TControl;
begin
  Direita := 0;
  Baixa := MaxInt;
  for I := 0 to F.PainelTeclado.ControlCount - 1 do
  begin
    T := F.PainelTeclado.Controls[I];
    if not T.Visible then
      Continue;
    Direita := Max(Direita, T.BoundsRect.Right);
    Baixa := Min(Baixa, T.Height);
  end;
  Confere((Abs(Direita - F.PainelTeclado.Width) <= 2) and (Baixa >= E(46) - 1),
          Format('%s: as teclas na escala da janela (vão até %d de %d px, e a mais baixa tem %d)',
                 [Onde, Direita, F.PainelTeclado.Width, Baixa]));
end;

procedure TestaTeclados(const Tamanho: string);
const
  RADIOS: array[TECLADO_BJ8300..TECLADO_BJ7800] of string = ('BJ-8300', 'KSUN HF123D', 'BJ-7800');
  TECLAS: array[TECLADO_BJ8300..TECLADO_BJ7800] of string = ('PF2 PF3', 'VFO/MR PF2 PF3 A/B', 'VFO/MR PF2 BAND PF3 A/B');
var
  Teclado, I: Integer;
  Fila: TStringList;
  T: TControl;
begin
  VaiPara('Controle remoto', 'Remote control');
  Fila := TStringList.Create;
  try
    for Teclado in [TECLADO_KSUN, TECLADO_BJ7800, TECLADO_BJ8300] do
    begin
      F.MostraTeclado(Teclado);
      Espera(50);
      ConferePagina(Tamanho + ': Controle remoto, ' + RADIOS[Teclado], Tamanho + '-teclado-' + Arquivo(RADIOS[Teclado]));
      // a fila das laterais, da esquerda para a direita: a do PF2
      Fila.Clear;
      for I := 0 to F.PainelTeclado.ControlCount - 1 do
      begin
        T := F.PainelTeclado.Controls[I];
        if T.Visible and (T is TTecla) and (T.Tag in [TECLA_VFO_MR, TECLA_PF2, TECLA_BANDA, TECLA_PF3, TECLA_AB]) then
          Fila.Add(Format('%.5d%s', [T.Left, TTecla(T).Caption]));
      end;
      Fila.Sort;
      for I := 0 to Fila.Count - 1 do
        Fila[I] := Copy(Fila[I], 6, MaxInt);
      Confere(string.Join(' ', Fila.ToStringArray) = TECLAS[Teclado],
              Format('%s: as laterais do %s (%s)', [Tamanho, RADIOS[Teclado], string.Join(' ', Fila.ToStringArray)]));
      ConfereEscala(Tamanho + ': ' + RADIOS[Teclado]);
    end;
  finally
    Fila.Free;
  end;
end;

procedure TestaTamanhos;
begin
  F.ClientWidth := MulDiv(1180, F.CurrentPPI, 96);
  F.ClientHeight := MulDiv(720, F.CurrentPPI, 96);
  TestaPaginas('normal');
  Confere(Rolam.Count = 0, 'normal: nenhuma página rola ' + Rolam.CommaText);
  TestaTeclados('normal');
  Confere((F.Constraints.MinWidth = Min(E(1080), F.Monitor.WorkareaRect.Width)) and
          (F.Constraints.MinHeight = Min(E(640), F.Monitor.WorkareaRect.Height)), 'o menor tamanho da janela');
  F.Constraints.MinWidth := 0;
  F.Constraints.MinHeight := 0;
  F.Width := E(1080);
  F.Height := E(640);
  TestaPaginas('minimo');
  Confere(Rolam.CommaText = Format('"minimo: %s > TX","minimo: %s","minimo: Firmware"',
                                   [Tr('Ajustes', 'Settings'), Tr('Controle remoto', 'Remote control')]),
          'minimo: só rolam as que não encolhem: ' + Rolam.CommaText);
  TestaTeclados('minimo');
  F.Width := E(800);
  F.Height := E(500);
  TestaPaginas('pequena');
  TestaTeclados('pequena');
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

{ A página Mensagens }

type
  // O controle remoto numa thread, como na janela, com o rádio simulado do outro lado: o que o teste muda nele, muda na
  // thread dele.
  TRadioLigado = class
  private
    FRadio: TRadioBJSimulado;
    FT: ITransporte;
    FThread: TThread;
    FPedido: TProc;
    procedure Tique;
  public
    Remoto: TRemoto;
    constructor Create(const Versao: string; PeloCabo: Boolean; const Antes: TProc<TRadioBJSimulado>);
    destructor Destroy; override;
    procedure Nele(const P: TProc<TRadioBJSimulado>);
  end;

constructor TRadioLigado.Create(const Versao: string; PeloCabo: Boolean; const Antes: TProc<TRadioBJSimulado>);
begin
  FRadio := TRadioBJSimulado.Create;
  FT := FRadio;
  FRadio.Versao := Versao;
  if not PeloCabo then
    FRadio.FilaBle := FILA_BLE;
  Antes(FRadio);
  FRadio.Tique := Tique;
  Remoto := TRemoto.Create;
  Remoto.UmRetratoPorVez := True;
  F.Pagina.Chat.Liga(Remoto.Mensagens, IfThen(PeloCabo, '', Versao));      // um rádio por versão
  F.Pagina.Habilita(True, True);
  Remoto.OnEstado :=
    procedure(E: TEstadoRadio)
    var
      Tem: Boolean;
      Dele: string;
    begin
      Tem := Remoto.TemMensagens;
      Dele := Remoto.Versao;
      TThread.Queue(nil, procedure begin F.Pagina.Chat.Respondeu(Tem, Dele) end);
    end;
  FThread := TThread.CreateAnonymousThread(
    procedure
    begin
      try
        Remoto.ExecutaReligando(function: ITransporte begin Result := FT end, False);
      except
        on E: Exception do
          Writeln('       o controle remoto acabou: ', E.Message);
      end;
    end);
  FThread.FreeOnTerminate := False;
  FThread.Start;
end;

destructor TRadioLigado.Destroy;
begin
  Remoto.Parar := True;
  FThread.WaitFor;
  FThread.Free;
  F.Pagina.Chat.Desliga;
  F.Pagina.Habilita(True, False);
  FRadio.Tique := nil;
  Remoto.Free;
  inherited;
end;

// a cada leitura do rádio: o relógio dele anda 20 ms sem esperar, e aqui se espera 1
procedure TRadioLigado.Tique;
var
  P: TProc;
begin
  Sleep(1);
  System.TMonitor.Enter(Self);
  P := FPedido;
  FPedido := nil;
  System.TMonitor.Exit(Self);
  if Assigned(P) then
    P();
end;

procedure TRadioLigado.Nele(const P: TProc<TRadioBJSimulado>);
var
  Feito: Boolean;
begin
  Feito := False;
  System.TMonitor.Enter(Self);
  FPedido :=
    procedure
    begin
      P(FRadio);
      Feito := True;
    end;
  System.TMonitor.Exit(Self);
  while not Feito and not FThread.Finished do
    Espera(5);
end;

// o que não vier em 10 s para o teste das mensagens: o resto dele depende disso
procedure EsperaAte(const Oque: string; const Ja: TFunc<Boolean>);
var
  Fim: UInt64;
begin
  Fim := GetTickCount64 + 10000;
  repeat
    Espera(10);
    if Ja() then
    begin
      Confere(True, 'mensagens: ' + Oque);
      Exit;
    end;
  until GetTickCount64 > Fim;
  raise Exception.Create('mensagens: não veio em 10 s: ' + Oque);
end;

// o que a página mostra
function Botao(const Pt, En: string): TButton;
var
  I: Integer;
begin
  for I := 0 to F.Pagina.ComponentCount - 1 do
    if (F.Pagina.Components[I] is TButton) and (TButton(F.Pagina.Components[I]).Caption = Tr(Pt, En)) then
      Exit(TButton(F.Pagina.Components[I]));
  raise Exception.Create('a página não tem o botão ' + Pt);
end;

function Texto(const Nome: string): string;
begin
  Result := TLabel(ValorDe(F.Pagina, Nome).AsObject).Caption;
end;

function Caixa(const Nome: string): TEdit;
begin
  Result := TEdit(ValorDe(F.Pagina, Nome).AsObject);
end;

function Baloes: TBaloes;
begin
  Result := TBaloes(ValorDe(F.Pagina, 'FBaloes').AsObject);
end;

function AVista: TArray<TMensagem>;
begin
  Result := ValorDe(Baloes, 'FMensagens').AsType<TArray<TMensagem>>;
end;

function Rolado: Integer;
begin
  Result := ValorDe(Baloes, 'FRolado').AsInteger;
end;

function NoFim: Boolean;
begin
  Result := Rolado = Max(0, ValorDe(Baloes, 'FAltura').AsInteger - Baloes.ClientHeight);
end;

function TelaAberta: Boolean;
begin
  Result := Texto('FLabelSituacao') = TextoDaSituacao(stAberta, F.Pagina.Chat.Morse);
end;

procedure TestaMensagens;

  procedure Pagina(const Nome: string);
  begin
    ConferePagina('mensagens: ' + Nome, 'mensagens-' + Arquivo(Nome));
  end;

  // a barra arrastada como o estilo da VCL faz: o lugar no nPos, e o aviso
  procedure Arrasta(Lugar: Integer);
  var
    Info: TScrollInfo;
  begin
    Info.cbSize := SizeOf(Info);
    Info.fMask := SIF_POS;
    Info.nPos := Lugar;
    SetScrollInfo(Baloes.Handle, SB_VERT, Info, False);
    SendMessage(Baloes.Handle, WM_VSCROLL, SB_THUMBTRACK, 0);
  end;

var
  L: TRadioLigado;
  K, N: Integer;
  NoAr: string;
begin
  F.ClientWidth := MulDiv(1180, F.CurrentPPI, 96);
  F.ClientHeight := MulDiv(720, F.CurrentPPI, 96);
  VaiPara('Mensagens', 'Messages');
  Confere((F.Pagina.Chat.Ligacao = lgNenhuma) and (Pos(VERSAO_MENSAGENS, Texto('FLabelSituacao')) > 0) and
          not Botao('Enviar', 'Send').Enabled, 'mensagens: sem ligação, a página diz o que falta e não envia');

  // pelo cabo: só o aviso
  L := TRadioLigado.Create('V4.8T', True, procedure(R: TRadioBJSimulado) begin end);
  try
    Espera(200);
    Confere((F.Pagina.Chat.Ligacao = lgCabo) and Botao('Enviar', 'Send').Enabled, 'mensagens: pelo cabo, o Enviar explica');
    Pagina('pelo cabo');
    Caixa('FTexto').Text := 'TESTE';
    Botao('Enviar', 'Send').Click;
    Confere(Caixa('FTexto').Text = 'TESTE', 'mensagens: e o texto fica na caixa');
    Caixa('FTexto').Text := '';
    N := 1;
    L.Nele(procedure(R: TRadioBJSimulado) begin N := R.Pedidos end);
    Confere(N = 0, 'mensagens: e nenhum pedido vai ao rádio');
  finally
    L.Free;
  end;

  // um firmware de antes
  L := TRadioLigado.Create('V4.7T', False, procedure(R: TRadioBJSimulado) begin end);
  try
    EsperaAte('um firmware de antes, a página pede o novo',
              function: Boolean
              begin
                Result := (F.Pagina.Chat.Ligacao = lgAntigo) and (Pos('V4.7T', Texto('FLabelSituacao')) > 0) and
                          not Botao('Enviar', 'Send').Enabled;
              end);
    Pagina('firmware antigo');
  finally
    L.Free;
  end;

  L := TRadioLigado.Create('V4.8T', False,
    procedure(R: TRadioBJSimulado)
    var
      K: Integer;
    begin
      R.Conversa := True;
      R.Chega(True, 0, 'CQ CQ DE N1CALL');
      R.Chega(True, 2, 'N1CALL DE N6CALL');
      for K := 1 to 20 do
        R.Chega(False, 0, Format('N5CALL-%d: >ESTADO %d', [K mod 16, K]));
      R.Chega(False, 1, 'N1CALL-7> BOM DIA, QSL?', 'N1CALL-7', '12');
      R.Chega(False, 0, 'N7CALL>N8CALL: MENSAGEM ENTRE OUTROS DOIS, BEM COMPRIDA, QUE QUEBRA A LINHA NO BALAO DELA');
      R.Chega(False, 2, 'TO N1CALL-7: QSL, BOM DIA', 'N1CALL-7', '1');
    end);
  try
    EsperaAte('as duas de Morse que estavam no rádio, e a tela aberta nele',
              function: Boolean begin Result := (Length(AVista) = 2) and TelaAberta end);
    Pagina('Morse');
    L.Nele(procedure(R: TRadioBJSimulado) begin R.Chega(True, 0, 'BOM DIA') end);
    EsperaAte('a que chega entra na conversa, com a hora',
              function: Boolean
              begin
                Result := (Length(AVista) = 3) and (AVista[2].Texto = 'BOM DIA') and (AVista[2].Hora <> 0);
              end);

    Botao('APRS', 'APRS').Click;
    EsperaAte('no APRS, só as três mensagens', function: Boolean begin Result := (Length(AVista) = 3) and TelaAberta end);
    Pagina('APRS');
    TCheckBox(ValorDe(F.Pagina, 'FTudo').AsObject).Checked := True;
    Confere(Length(AVista) = 23, 'mensagens: com o Mostrar tudo, as 23');
    Confere(NoFim and (Rolado > 0), 'mensagens: a conversa comprida abre no fim');
    Pagina('APRS com tudo');

    // a barra, a roda e uma mensagem que chega com quem lê no alto
    Arrasta(40);
    Confere(Rolado = 40, Format('mensagens: a barra arrastada rola a conversa (%d)', [Rolado]));
    N := Rolado;
    L.Nele(procedure(R: TRadioBJSimulado) begin R.Chega(False, 0, 'N5CALL-1: >MAIS UM') end);
    EsperaAte('chegou outra', function: Boolean begin Result := Length(AVista) = 24 end);
    Confere(Rolado = N, 'mensagens: e quem lê mais atrás fica onde está');
    SendMessage(Baloes.Handle, WM_VSCROLL, SB_BOTTOM, 0);
    Confere(NoFim, 'mensagens: de volta ao fim');
    F.ClientHeight := F.ClientHeight - E(60);
    Espera(50);
    Confere(NoFim, 'mensagens: a janela mais baixa continua no fim');
    F.ClientHeight := F.ClientHeight + E(60);
    Espera(50);
    TCheckBox(ValorDe(F.Pagina, 'FTudo').AsObject).Checked := False;

    // responder a uma: o clique põe para quem
    Caixa('FPara').Text := '';
    with TRect(ValorDe(Baloes, 'FBaloes').GetArrayElement(0).GetReferenceToRawData^) do
      SendMessage(Baloes.Handle, WM_LBUTTONDOWN, 0, MakeLParam(Left + 4, Top - Rolado + 4));
    Confere(Caixa('FPara').Text = 'N1CALL-7', 'mensagens: o clique na mensagem põe o Para (' + Caixa('FPara').Text + ')');
    Caixa('FTexto').Text := 'Olá, você está bem?';
    Botao('Enviar', 'Send').Click;
    EsperaAte('no ar, o botão vira o Parar, e o resto espera',
              function: Boolean
              begin
                Result := Texto('FLabelEnvio') = TextoDoEnvio(evNoAr);
              end);
    Confere(Botao('Parar', 'Stop').Enabled and Caixa('FTexto').ReadOnly and not Botao('Morse', 'Morse').Enabled,
            'mensagens: com ela no ar, só dá para parar');
    Pagina('APRS no ar');
    EsperaAte('foi, e a caixa fica vazia',
              function: Boolean
              begin
                Result := (Texto('FLabelEnvio') = TextoDoEnvio(evFoi)) and (Caixa('FTexto').Text = '') and
                          (Caixa('FPara').Text = 'N1CALL-7');
              end);
    L.Nele(procedure(R: TRadioBJSimulado) begin NoAr := string.Join('|', R.NoAr) end);
    Confere(Pos('Ola, voce esta bem?', NoAr) > 0, 'mensagens: no ar, sem os acentos (' + NoAr + ')');
    EsperaAte('a confirmação põe o entregue, e a resposta entra',
              function: Boolean
              var
                M: TArray<TMensagem>;
              begin
                M := AVista;
                Result := (Length(M) = 5) and (M[3].Quem = qmMinha) and M[3].Entregue and (M[4].Quem = qmParaMim);
              end);
    Pagina('APRS respondida');

    // o Parar
    Botao('Morse', 'Morse').Click;
    EsperaAte('de volta ao Morse', function: Boolean begin Result := (Length(AVista) = 3) and TelaAberta end);
    L.Nele(procedure(R: TRadioBJSimulado) begin R.TxMs := 60000 end);
    Caixa('FTexto').Text := 'cq cq de n6call';
    Botao('Enviar', 'Send').Click;
    EsperaAte('o Morse no ar', function: Boolean begin Result := Texto('FLabelEnvio') = TextoDoEnvio(evNoAr) end);
    Botao('Parar', 'Stop').Click;
    EsperaAte('parado, com o texto ainda na caixa',
              function: Boolean
              begin
                Result := (Texto('FLabelEnvio') = TextoDoEnvio(evParou)) and (Caixa('FTexto').Text = 'CQ CQ DE N6CALL');
              end);
    Pagina('Morse parado');

    // fechada no rádio, e aberta de novo daqui
    EsperaAte('a tela volta no rádio', function: Boolean begin Result := TelaAberta end);
    L.Nele(procedure(R: TRadioBJSimulado) begin R.MsgAberta := False end);
    EsperaAte('fechada no rádio, o Abrir de novo aparece',
              function: Boolean
              begin
                Result := (Texto('FLabelSituacao') = TextoDaSituacao(stFechadaNoRadio, True)) and
                          Botao('Abrir de novo', 'Open again').Visible;
              end);
    Pagina('fechada no radio');
    Botao('Abrir de novo', 'Open again').Click;
    EsperaAte('e abre', function: Boolean begin Result := TelaAberta and not Botao('Abrir de novo', 'Open again').Visible end);

    // sair da página fecha a tela no rádio, e voltar a abre
    VaiPara('Controle remoto', 'Remote control');
    EsperaAte('fora da página, a tela se fecha no rádio',
              function: Boolean
              var
                A: Boolean;
              begin
                L.Nele(procedure(R: TRadioBJSimulado) begin A := R.MsgAberta end);
                Result := not A;
              end);
    VaiPara('Mensagens', 'Messages');
    EsperaAte('de volta à página, a conversa é a mesma',
              function: Boolean begin Result := TelaAberta and (Length(AVista) = 3) end);
    for K := 1 to 2 do
    begin
      F.Width := IfThen(K = 1, F.Constraints.MinWidth, MulDiv(1500, F.CurrentPPI, 96));
      F.Height := IfThen(K = 1, F.Constraints.MinHeight, MulDiv(900, F.CurrentPPI, 96));
      Pagina(IfThen(K = 1, 'janela minima', 'janela grande'));
    end;
  finally
    L.Free;
  end;
  Confere((F.Pagina.Chat.Ligacao = lgNenhuma) and not Botao('Enviar', 'Send').Enabled, 'mensagens: desligado, a página volta ao começo');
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
    Rolam := TStringList.Create;
    TGancho.Velho := F.WindowProc;
    F.WindowProc := TGancho.Janela;
    SetTimer(0, 0, 100, @Responde);
    F.Show;
    Espera(300);
    Confere(F.CurrentPPI = Integer(Dpi), Format('a janela abriu na escala (CurrentPPI %d)', [F.CurrentPPI]));
    TestaNaTela;
    TestaMensagens;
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
