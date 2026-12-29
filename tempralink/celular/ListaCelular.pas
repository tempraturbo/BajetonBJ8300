unit ListaCelular;

{ A lista das páginas do celular (os canais, os ajustes, o resto): as linhas são desenhadas numa pintura só, e só as
  que aparecem, para os 960 canais não virarem milhares de controles. Cada linha tem o título, o detalhe embaixo e um
  valor à direita; um toque chama a ação dela, e segurar o dedo, a outra (Segura). Uma seção é um cabeçalho pequeno, sem
  toque, uma linha com figura só a mostra, e um balão é uma mensagem de uma conversa. Com mais linhas do que cabem, a
  barra de rolagem fica sempre à vista: a do FMX só aparece com o dedo rolando. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Math, System.Generics.Collections, FMX.Types,
  FMX.Controls, FMX.Objects, FMX.Layouts, FMX.Graphics, TemaCelular;

type
  TLinha = record
    Titulo, Detalhe, Direita: string;
    Cor, CorDireita: TAlphaColor;   // 0: a de sempre
    Secao: Boolean;
    Acao: TProc;
    Segura: TProc;
    Figura: TBitmap;                // de quem montou a linha
    Fundo: TAlphaColor;             // a de um balão: o Detalhe, pequeno, em cima do Titulo, em quantas linhas precisar
    ADireita: Boolean;              // o balão
  end;

  TListaCelular = class
  private
    FCaixa: TVertScrollBox;
    FPintura: TPaintBox;
    FLinhas: TArray<TLinha>;
    FTopos: TArray<Single>;        // onde cada linha começa; mais um no fim, a altura de tudo
    FApertada: Integer;
    FDesceY, FDesceRolagem: Single;
    FRelogio: TTimer;              // o dedo parado na linha
    FSegurou: Boolean;             // o toque longo já fez a dele: o soltar não é um toque
    FArrastou: Boolean;            // o dedo andou, mesmo sem a lista rolar (no fim dela): também não é
    FLargura, FAltura: Single;     // da caixa, quando as linhas foram medidas
    FBaloes: TDictionary<string, TSizeF>;   // o que vai em cada balão, já medido nesta largura
    FNoFim: Boolean;
    procedure Mede;
    function TamanhoDoBalao(const L: TLinha): TSizeF;
    procedure PintaBalao(Canvas: TCanvas; const L: TLinha; const R: TRectF; Apertado: Boolean);
    procedure Pinta(Sender: TObject; Canvas: TCanvas);
    procedure Desce(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure Move(Sender: TObject; Shift: TShiftState; X, Y: Single);
    procedure Solta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
    procedure Saiu(Sender: TObject);
    procedure Toca(Sender: TObject);
    procedure Rolou(Sender: TObject; const OldViewportPosition, NewViewportPosition: TPointF;
      const ContentSizeChanged: Boolean);
    procedure Ajusta(Sender: TObject);
    procedure Segurou(Sender: TObject);
    function LeRolagem: Single;
    procedure PoeRolagem(Y: Single);
    function LinhaEm(Y: Single): Integer;
  public
    Vazia: string;                 // o que se lê no meio dela, sem linha nenhuma
    PresaNoFim: Boolean;           // quem está no fim continua nele, com mais linhas ou com menos altura: uma conversa
    constructor Create(Pai: TFmxObject);
    destructor Destroy; override;
    // As linhas novas; Topo volta a rolagem para o começo (a página nova), senão ela fica onde estava (a mesma página
    // depois de uma mudança).
    procedure Mostra(const Linhas: TArray<TLinha>; Topo: Boolean);
    procedure VaiAoFim;
    property Raiz: TVertScrollBox read FCaixa;
    property Rolagem: Single read LeRolagem write PoeRolagem;
  end;

function Linha(const Titulo: string; const Detalhe: string = ''; const Direita: string = ''; Acao: TProc = nil): TLinha;
function Secao(const Titulo: string): TLinha;
function LinhaComFigura(Figura: TBitmap): TLinha;
function Balao(const Cabecalho, Texto: string; Cor, Fundo: TAlphaColor; ADireita: Boolean): TLinha;

implementation

const
  ALTA = 66;       // com detalhe
  BAIXA = 52;      // sem
  ALTA_SECAO = 38;
  ALTA_FIGURA = 230;
  ENTRE_BALOES = 8;
  DENTRO = 11;     // entre a borda do balão e o que vai nele
  FONTE_BALAO = 16;
  FONTE_CABECALHO = 12;
  SEGURA_MS = 500;
  MARGEM = 16;
  TOQUE_MAX = 10;  // o dedo que andou mais que isso rolou a lista, não tocou

function Linha(const Titulo, Detalhe, Direita: string; Acao: TProc): TLinha;
begin
  Result := Default(TLinha);
  Result.Titulo := Titulo;
  Result.Detalhe := Detalhe;
  Result.Direita := Direita;
  Result.Acao := Acao;
end;

function Secao(const Titulo: string): TLinha;
begin
  Result := Default(TLinha);
  Result.Titulo := Titulo;
  Result.Secao := True;
end;

function LinhaComFigura(Figura: TBitmap): TLinha;
begin
  Result := Default(TLinha);
  Result.Figura := Figura;
end;

function Balao(const Cabecalho, Texto: string; Cor, Fundo: TAlphaColor; ADireita: Boolean): TLinha;
begin
  Result := Default(TLinha);
  Result.Detalhe := Cabecalho;
  Result.Titulo := Texto;
  Result.Cor := Cor;
  Result.Fundo := Fundo;
  Result.ADireita := ADireita;
end;

constructor TListaCelular.Create(Pai: TFmxObject);
begin
  FCaixa := TVertScrollBox.Create(Pai);
  FCaixa.Parent := Pai;
  FCaixa.Align := TAlignLayout.Client;
  FCaixa.ShowScrollBars := False;
  FCaixa.OnViewportPositionChange := Rolou;
  FCaixa.OnResize := Ajusta;
  FPintura := TPaintBox.Create(FCaixa);
  FPintura.Parent := FCaixa;
  FPintura.Align := TAlignLayout.Top;   // a largura vem da rolagem, mesmo com a lista aparecendo depois
  FPintura.HitTest := True;
  FPintura.OnPaint := Pinta;
  FPintura.OnMouseDown := Desce;
  FPintura.OnMouseMove := Move;
  FPintura.OnMouseUp := Solta;
  FPintura.OnMouseLeave := Saiu;
  FPintura.OnClick := Toca;
  FPintura.OnResize := Ajusta;
  FBaloes := TDictionary<string, TSizeF>.Create;
  FApertada := -1;
  FNoFim := True;
  FRelogio := TTimer.Create(FCaixa);
  FRelogio.Enabled := False;
  FRelogio.Interval := SEGURA_MS;
  FRelogio.OnTimer := Segurou;
end;

destructor TListaCelular.Destroy;
begin
  FBaloes.Free;
  inherited;
end;

function TListaCelular.LeRolagem: Single;
begin
  Result := FCaixa.ViewportPosition.Y;
end;

procedure TListaCelular.PoeRolagem(Y: Single);
begin
  FCaixa.RealignContent;   // a altura das linhas novas, sem a qual a rolagem ficaria presa na das de antes
  FCaixa.ViewportPosition := PointF(0, Y);
end;

procedure TListaCelular.VaiAoFim;
begin
  FNoFim := True;
  PoeRolagem(Max(0, FPintura.Height - FCaixa.Height));
end;

// O tamanho da caixa mudou, ou o das linhas.
procedure TListaCelular.Ajusta(Sender: TObject);
var
  NoFim: Boolean;
  Altura: Single;
begin
  NoFim := FNoFim;
  FAltura := FCaixa.Height;
  if FPintura.Width <> FLargura then
    Mede;
  Altura := 0;
  if FTopos <> nil then
    Altura := FTopos[High(FTopos)] + 24;
  FPintura.Height := Max(Altura, FAltura);
  FNoFim := NoFim;
  if PresaNoFim and NoFim then
    VaiAoFim;
end;

function TListaCelular.TamanhoDoBalao(const L: TLinha): TSizeF;
var
  Maior: Single;
  Cabecalho: TSizeF;
begin
  if FBaloes.TryGetValue(L.Detalhe + #0 + L.Titulo, Result) then
    Exit;
  Maior := FLargura * 0.82 - 2 * DENTRO;
  Cabecalho := MedeTexto(L.Detalhe, FONTE_CABECALHO, Maior);
  Result := MedeTexto(L.Titulo, FONTE_BALAO, Maior);
  Result := TSizeF.Create(Max(Result.Width, Cabecalho.Width) + 2 * DENTRO, Result.Height + Cabecalho.Height + 2 * DENTRO);
  FBaloes.Add(L.Detalhe + #0 + L.Titulo, Result);
end;

procedure TListaCelular.Mede;
var
  K: Integer;
  Y: Single;
begin
  if FPintura.Width <> FLargura then
  begin
    FLargura := FPintura.Width;
    FBaloes.Clear;
  end;
  SetLength(FTopos, Length(FLinhas) + 1);
  Y := 0;
  for K := 0 to High(FLinhas) do
  begin
    FTopos[K] := Y;
    if FLinhas[K].Secao then
      Y := Y + ALTA_SECAO
    else if FLinhas[K].Figura <> nil then
      Y := Y + ALTA_FIGURA
    else if FLinhas[K].Fundo <> 0 then
      Y := Y + ENTRE_BALOES + TamanhoDoBalao(FLinhas[K]).Height
    else if FLinhas[K].Detalhe <> '' then
      Y := Y + ALTA
    else
      Y := Y + BAIXA;
  end;
  FTopos[High(FTopos)] := Y;
end;

procedure TListaCelular.Mostra(const Linhas: TArray<TLinha>; Topo: Boolean);
begin
  FLinhas := Linhas;
  FApertada := -1;
  FRelogio.Enabled := False;
  Mede;
  Ajusta(nil);
  if Topo then
    FCaixa.ViewportPosition := PointF(0, 0);
  FPintura.Repaint;
end;

function TListaCelular.LinhaEm(Y: Single): Integer;
var
  A, B, M: Integer;
begin
  Result := -1;
  if (Y < 0) or (Length(FLinhas) = 0) or (Y >= FTopos[High(FTopos)]) then
    Exit;
  A := 0;
  B := High(FLinhas);
  while A < B do
  begin
    M := (A + B + 1) div 2;
    if FTopos[M] <= Y then
      A := M
    else
      B := M - 1;
  end;
  Result := A;
end;

procedure TListaCelular.Rolou(Sender: TObject; const OldViewportPosition, NewViewportPosition: TPointF;
  const ContentSizeChanged: Boolean);
begin
  if FCaixa.Height = FAltura then      // senão foi a caixa que mudou de tamanho, e não alguém que rolou
    FNoFim := NewViewportPosition.Y >= FPintura.Height - FAltura - DENTRO;
  FPintura.Repaint;
end;

procedure TListaCelular.Desce(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  K: Integer;
begin
  FDesceY := Y;
  FDesceRolagem := FCaixa.ViewportPosition.Y;
  FSegurou := False;
  FArrastou := False;
  K := LinhaEm(Y);
  if (K >= 0) and (Assigned(FLinhas[K].Acao) or Assigned(FLinhas[K].Segura)) then
  begin
    FApertada := K;
    FRelogio.Enabled := Assigned(FLinhas[K].Segura);
    FPintura.Repaint;
  end;
end;

procedure TListaCelular.Move(Sender: TObject; Shift: TShiftState; X, Y: Single);
begin
  FArrastou := FArrastou or (Abs(Y - FDesceY) > TOQUE_MAX) or
               (Abs(FCaixa.ViewportPosition.Y - FDesceRolagem) > TOQUE_MAX);
end;

procedure TListaCelular.Segurou(Sender: TObject);
var
  K: Integer;
  A: TProc;
begin
  FRelogio.Enabled := False;
  K := FApertada;
  if (K < 0) or FArrastou or (Abs(FCaixa.ViewportPosition.Y - FDesceRolagem) > TOQUE_MAX) then
    Exit;
  FSegurou := True;
  A := FLinhas[K].Segura;
  A();
end;

procedure TListaCelular.Solta(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  Saiu(Sender);
end;

procedure TListaCelular.Saiu(Sender: TObject);
begin
  FRelogio.Enabled := False;
  if FApertada >= 0 then
  begin
    FApertada := -1;
    FPintura.Repaint;
  end;
end;

procedure TListaCelular.Toca(Sender: TObject);
var
  K: Integer;
  A: TProc;
begin
  if FSegurou or FArrastou or (Abs(FCaixa.ViewportPosition.Y - FDesceRolagem) > TOQUE_MAX) then
    Exit;
  K := LinhaEm(FDesceY);
  if K < 0 then
    Exit;
  A := FLinhas[K].Acao;
  if Assigned(A) then
    A();   // a ação pode trocar as linhas: a cópia acima é a desta
end;

procedure TListaCelular.PintaBalao(Canvas: TCanvas; const L: TLinha; const R: TRectF; Apertado: Boolean);
var
  T: TSizeF;
  B: TRectF;
begin
  T := TamanhoDoBalao(L);
  B := RectF(MARGEM, R.Top + ENTRE_BALOES, MARGEM + T.Width, R.Bottom);
  if L.ADireita then
    B.Offset(FLargura - 2 * MARGEM - T.Width, 0);
  Canvas.Fill.Color := L.Fundo;
  Canvas.FillRect(B, 12, 12, AllCorners, 1);
  if Apertado then
  begin
    Canvas.Fill.Color := COR_ESCOLHIDA;
    Canvas.FillRect(B, 12, 12, AllCorners, 0.6);
  end;
  // com a largura em que se mediu, para as linhas quebrarem no mesmo lugar
  B := RectF(B.Left + DENTRO, B.Top + DENTRO, B.Left + FLargura * 0.82 - DENTRO, B.Bottom);
  Canvas.Font.Style := [];
  Canvas.Font.Size := FONTE_CABECALHO;
  Canvas.Fill.Color := COR_TEXTO_FRACO;
  Canvas.FillText(B, L.Detalhe, True, 1, [], TTextAlign.Leading, TTextAlign.Leading);
  B.Bottom := B.Bottom - DENTRO;
  Canvas.Font.Size := FONTE_BALAO;
  Canvas.Fill.Color := L.Cor;
  Canvas.FillText(B, L.Titulo, True, 1, [], TTextAlign.Leading, TTextAlign.Trailing);
end;

procedure TListaCelular.Pinta(Sender: TObject; Canvas: TCanvas);
var
  K, Primeira: Integer;
  Y0, Y1, W, Ld, Alto: Single;
  L: TLinha;
  R, T: TRectF;
  Cor: TAlphaColor;
  Estado: TCanvasSaveState;
begin
  W := FPintura.Width;
  Y0 := FCaixa.ViewportPosition.Y;
  Y1 := Y0 + FCaixa.Height;
  Primeira := Max(0, LinhaEm(Y0));
  Canvas.Fill.Kind := TBrushKind.Solid;
  if FLinhas = nil then
  begin
    Canvas.Font.Size := 14;
    Canvas.Font.Style := [];
    Canvas.Fill.Color := COR_TEXTO_FRACO;
    Canvas.FillText(RectF(2 * MARGEM, Y0, W - 2 * MARGEM, Y1), Vazia, True, 1, [], TTextAlign.Center, TTextAlign.Center);
  end;
  for K := Primeira to High(FLinhas) do
  begin
    if FTopos[K] > Y1 then
      Break;
    L := FLinhas[K];
    R := RectF(0, FTopos[K], W, FTopos[K + 1]);
    if L.Secao then
    begin
      Canvas.Font.Size := 12;
      Canvas.Font.Style := [TFontStyle.fsBold];
      Canvas.Fill.Color := COR_VERDE;
      Canvas.FillText(RectF(MARGEM, R.Top + 14, W - MARGEM, R.Bottom - 2), L.Titulo.ToUpper, False, 1, [],
                      TTextAlign.Leading, TTextAlign.Center);
      Continue;
    end;
    if L.Figura <> nil then
    begin
      T := RectF(0, 0, L.Figura.Width, L.Figura.Height).FitInto(RectF(MARGEM, R.Top + 12, W - MARGEM, R.Bottom - 12));
      Canvas.DrawBitmap(L.Figura, RectF(0, 0, L.Figura.Width, L.Figura.Height), T, 1);
      Continue;
    end;
    if L.Fundo <> 0 then
    begin
      PintaBalao(Canvas, L, R, K = FApertada);
      Continue;
    end;
    if K = FApertada then
    begin
      Canvas.Fill.Color := COR_ESCOLHIDA;
      Canvas.FillRect(R, 0, 0, [], 1);
    end;
    // o valor à direita primeiro: o título fica com o que sobra
    Ld := 0;
    if L.Direita <> '' then
    begin
      Canvas.Font.Size := 14;
      Canvas.Font.Style := [];
      Ld := Min(Canvas.TextWidth(L.Direita), W * 0.5);
      Cor := L.CorDireita;
      if Cor = 0 then
        Cor := COR_VERDE;
      Canvas.Fill.Color := Cor;
      T := RectF(W - MARGEM - Ld, R.Top, W - MARGEM, R.Bottom);
      Estado := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(T);
        Canvas.FillText(T, L.Direita, False, 1, [], TTextAlign.Trailing, TTextAlign.Center);
      finally
        Canvas.RestoreState(Estado);
      end;
      Ld := Ld + 12;
    end;
    Estado := Canvas.SaveState;
    try
      Canvas.IntersectClipRect(RectF(MARGEM, R.Top, W - MARGEM - Ld, R.Bottom));
      Cor := L.Cor;
      if Cor = 0 then
        Cor := COR_TEXTO;
      Canvas.Fill.Color := Cor;
      Canvas.Font.Size := 16;
      Canvas.Font.Style := [];
      if L.Detalhe = '' then
        Canvas.FillText(RectF(MARGEM, R.Top, W, R.Bottom), L.Titulo, False, 1, [], TTextAlign.Leading,
                        TTextAlign.Center)
      else
      begin
        Canvas.FillText(RectF(MARGEM, R.Top + 10, W, R.Top + 34), L.Titulo, False, 1, [], TTextAlign.Leading,
                        TTextAlign.Center);
        Canvas.Font.Size := 12.5;
        Canvas.Fill.Color := COR_TEXTO_FRACO;
        Canvas.FillText(RectF(MARGEM, R.Top + 34, W, R.Bottom - 8), L.Detalhe, False, 1, [], TTextAlign.Leading,
                        TTextAlign.Center);
      end;
    finally
      Canvas.RestoreState(Estado);
    end;
    Canvas.Fill.Color := COR_DIVISA;
    Canvas.FillRect(RectF(MARGEM, R.Bottom - 1, W, R.Bottom), 0, 0, [], 1);
  end;
  if FPintura.Height > FCaixa.Height + 1 then
  begin
    Alto := Max(32, FCaixa.Height * FCaixa.Height / FPintura.Height);
    Y0 := Y0 + (FCaixa.Height - Alto) * EnsureRange(Y0 / (FPintura.Height - FCaixa.Height), 0, 1);
    Canvas.Fill.Color := COR_TEXTO_FRACO;
    Canvas.FillRect(RectF(W - 6, Y0 + 3, W - 3, Y0 + Alto - 3), 1.5, 1.5, AllCorners, 0.5);
  end;
end;

end.
