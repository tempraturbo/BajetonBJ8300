unit PaginaMensagens;

{ A página Mensagens do Tempra Link do Windows (1.8): as mensagens de Morse e de APRS do rádio como numa conversa, pelo
  Bluetooth, e a caixa para mandar outra. As regras são do Chat.pas, o mesmo do celular; aqui, só a janela. Usa a ligação do
  controle remoto, e a tela MORSE > MESSAGES ou APRS (SMS) > MESSAGES do rádio fica aberta enquanto a página estiver à
  vista: é com ela que ele recebe. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Menus, Mensagens, Chat;

type
  { As mensagens em balões, as minhas à direita. Uma nova rola a conversa até ela, a não ser que se esteja lendo mais
    atrás. }
  TBaloes = class(TCustomControl)
  private type
    TBalao = record
      Onde: TRect;       // na conversa inteira, sem a rolagem
      Cabecalho: string;
      AlturaCabecalho: Integer;
    end;
  private
    FMensagens: TArray<TMensagem>;
    FBaloes: TArray<TBalao>;
    FMorse: Boolean;
    FVazia: string;
    FAltura, FRolado, FMedida: Integer;    // a da conversa inteira, o que já rolou, e a largura para que se mediu
    FNoFim: Boolean;                       // no fim da conversa: a próxima mensagem aparece
    FMenu: TPopupMenu;
    FNoMenu: Integer;
    procedure Mede;
    procedure Rola(Ate: Integer);
    function Margem: Integer;
    function NoPonto(X, Y: Integer): Integer;
    procedure CopiaClick(Sender: TObject);
    procedure WMVScroll(var Msg: TWMVScroll); message WM_VSCROLL;
    procedure WMGetDlgCode(var Msg: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure CMFontChanged(var Msg: TMessage); message CM_FONTCHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure Paint; override;
    procedure Resize; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
  public
    OnEscolhe: TProc<TMensagem>;
    constructor Create(AOwner: TComponent); override;
    procedure Mostra(const Quais: TArray<TMensagem>; Morse: Boolean; const Vazia: string);
  end;

  { A situação da ligação: uma linha de texto ou, com a conversa parada, uma caixa âmbar (a cor diz qual das duas é). }
  TCaixaSituacao = class(TPanel)
  protected
    procedure Paint; override;
  end;

  TPaginaMensagens = class(TPanel)
  private
    FChat: TChat;
    FArrumada, FMostrando: Boolean;
    FBotaoMorse, FBotaoAprs, FBotaoConectar, FBotaoAjustes, FBotaoAbrir, FBotaoEnviar: TButton;
    FTudo: TCheckBox;
    FSituacao: TCaixaSituacao;
    FBaloes: TBaloes;
    FPara, FTexto: TEdit;
    FLabelPara, FLabelConta, FLabelSituacao, FLabelEnvio: TLabel;
    procedure MostraConversa;
    procedure MostraEstado;
    procedure Responde(M: TMensagem);
    procedure MorseClick(Sender: TObject);
    procedure AprsClick(Sender: TObject);
    procedure TudoClick(Sender: TObject);
    procedure ConectarClick(Sender: TObject);
    procedure AjustesClick(Sender: TObject);
    procedure AbrirClick(Sender: TObject);
    procedure EnviarClick(Sender: TObject);
    procedure CaixaMudou(Sender: TObject);
    procedure CaixaTecla(Sender: TObject; var Key: Char);
  protected
    procedure Resize; override;
  public
    OnConectar: TProc;                     // liga ou desliga o controle remoto
    OnAjustes: TProc<Boolean>;             // os ajustes do Morse (True) ou os do APRS
    OnAviso: TProc<string>;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Arruma;
    procedure Habilita(PodeConectar, Conectado: Boolean);
    property Chat: TChat read FChat;       // a janela lhe conta da ligação do controle remoto, e quando a página aparece
  end;

const
  COR_MINHA = $00F9E867;           // #67E8F9, o ciano das enviadas no rádio (firmware/src/tela.c)
  COR_MINHA_FUNDO = $003A2F0F;     // #0F2F3A

implementation

uses
  System.Math, System.UITypes, Vcl.Clipbrd, Vcl.Themes, Idioma, Visual;

{ TBaloes }

constructor TBaloes.Create(AOwner: TComponent);
var
  Item: TMenuItem;
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque];
  DoubleBuffered := True;
  TabStop := True;
  Color := COR_SUPERFICIE;
  FMenu := TPopupMenu.Create(Self);
  Item := TMenuItem.Create(FMenu);
  Item.Caption := Tr('Copiar o texto', 'Copy the text');
  Item.OnClick := CopiaClick;
  FMenu.Items.Add(Item);
  FNoFim := True;
end;

procedure TBaloes.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style or WS_VSCROLL;
end;

procedure TBaloes.CreateWnd;
begin
  inherited;
  FMedida := 0;      // a barra de rolagem é da janela nova
  Mede;
end;

procedure TBaloes.WMGetDlgCode(var Msg: TWMGetDlgCode);
begin
  Msg.Result := DLGC_WANTARROWS;
end;

procedure TBaloes.CMFontChanged(var Msg: TMessage);
begin
  inherited;
  FMedida := 0;
  Mede;
end;

procedure TBaloes.Resize;
begin
  inherited;
  Mede;
end;

function TBaloes.Margem: Integer;
begin
  Result := Escala(Self, 10);
end;

procedure TBaloes.Mostra(const Quais: TArray<TMensagem>; Morse: Boolean; const Vazia: string);
begin
  FMensagens := Quais;
  if Morse <> FMorse then
    FNoFim := True;      // a outra conversa começa pela última mensagem
  FMorse := Morse;
  FVazia := Vazia;
  FMedida := 0;
  Mede;
end;

// O lugar de cada balão, para a largura de agora. Quem está no fim da conversa continua no fim.
procedure TBaloes.Mede;
var
  K, Y, Maior, M: Integer;
  Cab, Tam: TSize;
  Info: TScrollInfo;
begin
  if not HandleAllocated then
    Exit;
  if ClientWidth = FMedida then
  begin
    Rola(IfThen(FNoFim, FAltura, FRolado));
    Exit;
  end;
  M := Margem;
  Maior := Max(Escala(Self, 80), Min(ClientWidth * 3 div 4, Escala(Self, 520)) - 2 * M);
  SetLength(FBaloes, Length(FMensagens));
  Y := M;
  for K := 0 to High(FMensagens) do
  begin
    FBaloes[K].Cabecalho := CabecalhoDaMensagem(FMensagens[K], FMorse);
    Canvas.Font := Font;
    Canvas.Font.Height := MulDiv(Font.Height, 11, 14);
    Cab := TamanhoDoTexto(Canvas.Font, FBaloes[K].Cabecalho, Maior);
    Tam := TamanhoDoTexto(Font, FMensagens[K].Texto, Maior);
    FBaloes[K].AlturaCabecalho := Cab.cy;
    FBaloes[K].Onde := Rect(0, Y, Min(Maior, Max(Cab.cx, Tam.cx)) + 2 * M, Y + Cab.cy + Tam.cy + 2 * M);
    if FMensagens[K].Quem = qmMinha then
      FBaloes[K].Onde.Offset(ClientWidth - M - FBaloes[K].Onde.Width, 0)
    else
      FBaloes[K].Onde.Offset(M, 0);
    Y := FBaloes[K].Onde.Bottom + M;
  end;
  FAltura := Y;
  FMedida := ClientWidth;
  Info.cbSize := SizeOf(Info);
  Info.fMask := SIF_RANGE or SIF_PAGE or SIF_DISABLENOSCROLL;
  Info.nMin := 0;
  Info.nMax := FAltura - 1;
  Info.nPage := ClientHeight;
  SetScrollInfo(Handle, SB_VERT, Info, True);
  Rola(IfThen(FNoFim, FAltura, FRolado));
end;

procedure TBaloes.Rola(Ate: Integer);
var
  Info: TScrollInfo;
begin
  FRolado := Max(0, Min(Ate, FAltura - ClientHeight));
  FNoFim := FRolado + ClientHeight >= FAltura - Margem;
  Info.cbSize := SizeOf(Info);
  Info.fMask := SIF_POS or SIF_PAGE;
  Info.nPos := FRolado;
  Info.nPage := ClientHeight;
  SetScrollInfo(Handle, SB_VERT, Info, True);
  Invalidate;
end;

procedure TBaloes.WMVScroll(var Msg: TWMVScroll);
var
  Info: TScrollInfo;
begin
  case Msg.ScrollCode of
    SB_LINEUP: Rola(FRolado - Escala(Self, 24));
    SB_LINEDOWN: Rola(FRolado + Escala(Self, 24));
    SB_PAGEUP: Rola(FRolado - ClientHeight);
    SB_PAGEDOWN: Rola(FRolado + ClientHeight);
    SB_TOP: Rola(0);
    SB_BOTTOM: Rola(FAltura);
    SB_THUMBTRACK, SB_THUMBPOSITION:
      begin
        // com o estilo da VCL, quem arrasta a barra é ele, que põe o lugar no nPos
        Info.cbSize := SizeOf(Info);
        Info.fMask := SIF_POS or SIF_TRACKPOS;
        if GetScrollInfo(Handle, SB_VERT, Info) then
          Rola(IfThen(TStyleManager.IsCustomStyleActive, Info.nPos, Info.nTrackPos));
      end;
  end;
end;

function TBaloes.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  Rola(FRolado - MulDiv(WheelDelta, Escala(Self, 72), WHEEL_DELTA));
  Result := True;
end;

procedure TBaloes.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  case Key of
    VK_UP: Rola(FRolado - Escala(Self, 24));
    VK_DOWN: Rola(FRolado + Escala(Self, 24));
    VK_PRIOR: Rola(FRolado - ClientHeight);
    VK_NEXT: Rola(FRolado + ClientHeight);
    VK_HOME: Rola(0);
    VK_END: Rola(FAltura);
  end;
end;

// a mensagem no ponto da tela, ou -1
function TBaloes.NoPonto(X, Y: Integer): Integer;
begin
  for Result := High(FBaloes) downto 0 do
    if FBaloes[Result].Onde.Contains(Point(X, Y + FRolado)) then
      Exit;
  Result := -1;
end;

procedure TBaloes.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  K: Integer;
begin
  inherited;
  if CanFocus then
    SetFocus;
  K := NoPonto(X, Y);
  if (Button = mbLeft) and (K >= 0) and Assigned(OnEscolhe) then
    OnEscolhe(FMensagens[K]);
end;

procedure TBaloes.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  K: Integer;
begin
  inherited;
  K := NoPonto(X, Y);
  if (K >= 0) and (QuemResponder(FMensagens[K]) <> '') then
    Cursor := crHandPoint
  else
    Cursor := crDefault;
end;

procedure TBaloes.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
begin
  FNoMenu := NoPonto(MousePos.X, MousePos.Y);
  if FNoMenu >= 0 then
  begin
    MousePos := ClientToScreen(MousePos);
    FMenu.Popup(MousePos.X, MousePos.Y);
  end;
  Handled := True;
end;

procedure TBaloes.CopiaClick(Sender: TObject);
begin
  if (FNoMenu >= 0) and (FNoMenu <= High(FMensagens)) then
    Clipboard.AsText := FMensagens[FNoMenu].Texto;
end;

procedure TBaloes.Paint;
var
  K: Integer;
  R: TRect;
  Fundo, Letra: TColor;
begin
  Canvas.Brush.Color := Color;
  Canvas.FillRect(ClientRect);
  if FBaloes = nil then
  begin
    R := ClientRect;
    R.Inflate(-Escala(Self, 24), 0);
    Canvas.Font := Font;
    Canvas.Font.Color := COR_TEXTO_FRACO;
    Canvas.Brush.Style := bsClear;
    R.Top := (ClientHeight - TamanhoDoTexto(Font, FVazia, R.Width).cy) div 2;
    DrawText(Canvas.Handle, PChar(FVazia), -1, R, DT_CENTER or DT_WORDBREAK or DT_NOPREFIX);
    Exit;
  end;
  for K := 0 to High(FBaloes) do
  begin
    R := FBaloes[K].Onde;
    R.Offset(0, -FRolado);
    if (R.Bottom < 0) or (R.Top > ClientHeight) then
      Continue;
    case FMensagens[K].Quem of
      qmMinha:
        begin
          Fundo := COR_MINHA_FUNDO;
          Letra := COR_MINHA;
        end;
      qmParaMim:
        begin
          Fundo := COR_MUDOU;
          Letra := COR_AMBAR;
        end;
    else
      Fundo := COR_DIVISA;
      Letra := COR_TEXTO;
    end;
    Arredondado(Canvas, R, Escala(Self, 8), Fundo, clNone);
    Canvas.Brush.Style := bsClear;
    R.Inflate(-Margem, -Margem);
    Canvas.Font := Font;
    Canvas.Font.Height := MulDiv(Font.Height, 11, 14);
    Canvas.Font.Color := COR_TEXTO_FRACO;
    DrawText(Canvas.Handle, PChar(FBaloes[K].Cabecalho), -1, R, DT_WORDBREAK or DT_NOPREFIX);
    R.Top := R.Top + FBaloes[K].AlturaCabecalho;
    Canvas.Font := Font;
    Canvas.Font.Color := Letra;
    DrawText(Canvas.Handle, PChar(FMensagens[K].Texto), -1, R, DT_WORDBREAK or DT_NOPREFIX);
    Canvas.Brush.Style := bsSolid;
  end;
end;

{ TCaixaSituacao }

procedure TCaixaSituacao.Paint;
begin
  Canvas.Brush.Color := COR_FUNDO;
  Canvas.FillRect(ClientRect);
  if Color <> COR_FUNDO then
    Arredondado(Canvas, ClientRect, Escala(Self, 8), Color, COR_AMBAR, Escala(Self, 2));
end;

{ TPaginaMensagens }

constructor TPaginaMensagens.Create(AOwner: TComponent);

  function Botao(const Texto: string; Clique: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := Self;
    Result.Caption := Texto;
    Result.OnClick := Clique;
  end;

  function Rotulo(Cor: TColor): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Font.Color := Cor;
    Result.StyleElements := Result.StyleElements - [seFont];
  end;

  function Caixa(Max: Integer; const Dica: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.MaxLength := Max;
    Result.TextHint := Dica;
    Result.Font.Height := -14;
    Result.OnChange := CaixaMudou;
    Result.OnKeyPress := CaixaTecla;
  end;

begin
  inherited;
  // tudo a 100%: o Parent, que a janela põe depois, leva a página à escala dela
  Font.Name := 'Segoe UI';
  Font.Height := -12;
  BevelOuter := bvNone;
  FChat := TChat.Create;
  FBotaoMorse := Botao('Morse', MorseClick);
  FBotaoAprs := Botao('APRS', AprsClick);
  FBotaoConectar := Botao('', ConectarClick);
  FBotaoAjustes := Botao('', AjustesClick);
  FTudo := TCheckBox.Create(Self);
  FTudo.Parent := Self;
  FTudo.Caption := Tr('Mostrar tudo (posições, status e confirmações)', 'Show everything (positions, status and acks)');
  FTudo.OnClick := TudoClick;
  FSituacao := TCaixaSituacao.Create(Self);
  FSituacao.Parent := Self;
  FSituacao.BevelOuter := bvNone;
  FLabelSituacao := Rotulo(COR_TEXTO);
  FLabelSituacao.Parent := FSituacao;
  FBotaoAbrir := Botao(Tr('Abrir de novo', 'Open again'), AbrirClick);
  FBotaoAbrir.Parent := FSituacao;
  Destaca(FBotaoAbrir, tbPrincipal);
  FBaloes := TBaloes.Create(Self);
  FBaloes.Parent := Self;
  FBaloes.Font.Height := -14;
  FBaloes.OnEscolhe := Responde;
  FLabelPara := Rotulo(COR_TEXTO);
  FLabelPara.AutoSize := True;
  FLabelPara.WordWrap := False;
  FLabelPara.Caption := Tr('Para', 'To');
  FPara := Caixa(DESTINO_MAX, Tr('todos', 'everyone'));
  FPara.CharCase := ecUpperCase;
  FTexto := Caixa(MENSAGEM_MAX, Tr('Escreva a mensagem', 'Write the message'));
  FLabelConta := Rotulo(COR_TEXTO_FRACO);
  FLabelConta.WordWrap := False;
  FLabelConta.AutoSize := True;
  FBotaoEnviar := Botao('', EnviarClick);
  FLabelEnvio := Rotulo(COR_TEXTO_FRACO);
  AplicaTema(Self);
  FArrumada := True;
  FChat.OnMuda := MostraEstado;
  FChat.OnConversa := MostraConversa;
  MostraConversa;
  MostraEstado;
end;

destructor TPaginaMensagens.Destroy;
begin
  FChat.Free;
  inherited;
end;

procedure TPaginaMensagens.Resize;
begin
  inherited;
  Arruma;
end;

// Em cima, a escolha e a situação; embaixo, a caixa e o que aconteceu com o envio; a conversa fica com o resto.
procedure TPaginaMensagens.Arruma;
var
  X, Y, D, V, W, M, A: Integer;
  Fila: TArray<TPeca>;
begin
  if not FArrumada or not HandleAllocated then
    Exit;
  X := Escala(Self, 24);
  D := ClientWidth - X;
  V := Escala(Self, 8);
  Fila := [Peca(FBotaoMorse, 0, 96), Peca(FBotaoAprs, 6, 96), Peca(FBotaoConectar, 24, 130), Peca(FBotaoAjustes, 8, 170)];
  if not FChat.Morse then
    Fila := Fila + [Peca(FTudo, 16, 0, 7)];
  Y := Enfileira(X, V, D, 33, 8, Fila) + V;
  M := IfThen(FChat.Parado, Escala(Self, 14), 0);       // a margem de dentro da caixa âmbar
  W := D - X - 2 * M;
  A := 0;
  if FBotaoAbrir.Visible then
  begin
    A := Escala(Self, 33);
    FBotaoAbrir.SetBounds(0, M, Max(Escala(Self, 130), Visual.LarguraDoTexto(FBotaoAbrir)), A);
    FBotaoAbrir.Left := D - X - M - FBotaoAbrir.Width;
    W := W - FBotaoAbrir.Width - 2 * V;
  end;
  FLabelSituacao.SetBounds(M, M, W, FLabelSituacao.Height);
  A := Max(A, AjustaAltura(FLabelSituacao, 18) - M);
  FLabelSituacao.Top := M + (A - FLabelSituacao.Height) div 2;
  FBotaoAbrir.Top := M + (A - FBotaoAbrir.Height) div 2;
  FSituacao.SetBounds(X, Y, D - X, A + 2 * M);
  Y := FSituacao.Top + FSituacao.Height;
  FBaloes.SetBounds(X, Y + V, D - X, FBaloes.Height);

  FLabelEnvio.SetBounds(X, 0, D - X, FLabelEnvio.Height);
  AjustaAltura(FLabelEnvio, 34);
  FLabelEnvio.Top := ClientHeight - V - FLabelEnvio.Height;
  W := Max(Escala(Self, 110), Visual.LarguraDoTexto(FBotaoEnviar));
  FBotaoEnviar.SetBounds(D - W, FLabelEnvio.Top - V - Escala(Self, 33), W, Escala(Self, 33));
  Y := FBotaoEnviar.Top + (FBotaoEnviar.Height - FTexto.Height) div 2;
  FLabelConta.SetBounds(FBotaoEnviar.Left - V - TamanhoDoTexto(FLabelConta.Font, '37/37').cx,
                        FBotaoEnviar.Top + (FBotaoEnviar.Height - FLabelConta.Height) div 2, FLabelConta.Width,
                        FLabelConta.Height);
  if not FChat.Morse then
  begin
    FLabelPara.SetBounds(X, FBotaoEnviar.Top + (FBotaoEnviar.Height - FLabelPara.Height) div 2, FLabelPara.Width,
                         FLabelPara.Height);
    FPara.SetBounds(X + FLabelPara.Width + V, Y, TamanhoDoTexto(FPara.Font, 'WW0WWW-15').cx + 2 * V, FPara.Height);
    X := FPara.Left + FPara.Width + V;
  end;
  FTexto.SetBounds(X, Y, FLabelConta.Left - V - X, FTexto.Height);
  FBaloes.Height := Max(Escala(Self, 60), FBotaoEnviar.Top - V - FBaloes.Top);
end;

procedure TPaginaMensagens.Habilita(PodeConectar, Conectado: Boolean);
begin
  FBotaoConectar.Enabled := PodeConectar;
  if Conectado then
    FBotaoConectar.Caption := Tr('Desconectar', 'Disconnect')
  else
    FBotaoConectar.Caption := Tr('Conectar', 'Connect');
  MostraEstado;
end;

{ O que está à vista }

procedure TPaginaMensagens.MostraConversa;
begin
  FBaloes.Mostra(FChat.Visiveis, FChat.Morse, FChat.TextoSemMensagens);
end;

procedure TPaginaMensagens.MostraEstado;
var
  Morse, Mandando: Boolean;
begin
  Morse := FChat.Morse;
  Mandando := FChat.Mandando;
  FMostrando := True;       // o que muda nas caixas daqui até o fim não é a pessoa
  if Morse then
  begin
    Destaca(FBotaoMorse, tbPrincipal);
    Destaca(FBotaoAprs, tbComum);
    FBotaoAjustes.Caption := Tr('Ajustes do Morse...', 'Morse settings...');
    FTexto.CharCase := ecUpperCase;
  end
  else
  begin
    Destaca(FBotaoMorse, tbComum);
    Destaca(FBotaoAprs, tbPrincipal);
    FBotaoAjustes.Caption := Tr('Ajustes do APRS...', 'APRS settings...');
    FTexto.CharCase := ecNormal;
  end;
  if FTexto.Text <> FChat.Texto then
    FTexto.Text := FChat.Texto;
  if FPara.Text <> FChat.Para then
    FPara.Text := FChat.Para;
  FMostrando := False;
  FLabelConta.Caption := Format('%d/%d', [Length(FTexto.Text), MENSAGEM_MAX]);
  FTudo.Visible := not Morse;
  FPara.Visible := not Morse;
  FLabelPara.Visible := not Morse;
  FBotaoMorse.Enabled := not Mandando;
  FBotaoAprs.Enabled := not Mandando;
  FBotaoAjustes.Enabled := not Mandando;
  FBotaoAbrir.Visible := FChat.PodeAbrir;
  FPara.ReadOnly := Mandando;
  FTexto.ReadOnly := Mandando;

  case FChat.Ligacao of
    lgNenhuma: FLabelSituacao.Caption := Format(Tr(
      'Para conversar, escolha o rádio pelo Bluetooth na lista de cima e clique em Conectar. O rádio precisa do firmware ' +
      '%s ou mais novo.', 'To chat, choose the radio over Bluetooth in the list at the top and click Connect. The radio ' +
      'needs firmware %s or newer.'), [VERSAO_MENSAGENS]);
    lgConectando: FLabelSituacao.Caption := Tr('Conectando ao rádio...', 'Connecting to the radio...');
    lgCabo: FLabelSituacao.Caption := Tr(
      'O rádio está ligado pelo cabo, e as mensagens só andam pelo Bluetooth: transmitindo, ele trava o chip USB do cabo.',
      'The radio is connected by cable, and messages only go over Bluetooth: transmitting, it locks up the cable''s USB ' +
      'chip.');
    lgAntigo: FLabelSituacao.Caption := Format(Tr(
      'O firmware %s do rádio não tem as mensagens: grave a %s ou mais nova, na página Firmware.',
      'The radio''s firmware %s does not have messages: flash %s or newer, on the Firmware page.'),
      [FChat.Versao, VERSAO_MENSAGENS]);
  else
    FLabelSituacao.Caption := FChat.TextoSituacao;
  end;
  FLabelSituacao.Font.Color := IfThen(FChat.Atencao, COR_AMBAR, COR_TEXTO);
  if FChat.Parado then
  begin
    FSituacao.Color := COR_MUDOU;
    FLabelSituacao.Font.Style := [fsBold];
    FLabelSituacao.Font.Height := -Escala(Self, 15);
  end
  else
  begin
    FSituacao.Color := COR_FUNDO;
    FLabelSituacao.Font.Style := [];
    FLabelSituacao.Font.Height := -Escala(Self, 12);
  end;

  if Mandando then
  begin
    FBotaoEnviar.Caption := Tr('Parar', 'Stop');
    Destaca(FBotaoEnviar, tbPerigo);
  end
  else
  begin
    FBotaoEnviar.Caption := Tr('Enviar', 'Send');
    Destaca(FBotaoEnviar, tbPrincipal);
  end;
  FBotaoEnviar.Enabled := FChat.PodeEnviar or (FChat.Ligacao = lgCabo);    // pelo cabo ele só explica por que não vai
  if FChat.Envio <> evNenhum then
    FLabelEnvio.Caption := TextoDoEnvio(FChat.Envio)
  else if Morse then
    FLabelEnvio.Caption := Tr(
      'Enviar transmite na hora, em tom no FM, na frequência em que o rádio está, com o SPEED e o TONE dele.',
      'Send transmits right away, as a tone in FM, on the frequency the radio is on, with its SPEED and TONE.')
  else
    FLabelEnvio.Caption := Tr(
      'Enviar transmite na hora, na frequência em que o rádio está. Sem o Para, o texto vai para todos, como status. Clique ' +
      'numa mensagem para responder a quem a mandou.',
      'Send transmits right away, on the frequency the radio is on. Without To, the text goes to everyone, as a status. ' +
      'Click a message to answer who sent it.');
  case FChat.Envio of
    evNenhum: FLabelEnvio.Font.Color := COR_TEXTO_FRACO;
    evMandando, evNoAr: FLabelEnvio.Font.Color := COR_AMBAR;
    evFoi: FLabelEnvio.Font.Color := COR_VERDE;
  else
    FLabelEnvio.Font.Color := COR_VERMELHO;
  end;
  Arruma;
end;

{ Os botões e as caixas }

procedure TPaginaMensagens.Responde(M: TMensagem);
begin
  FChat.Responde(M);
  if not FChat.Morse and FTexto.CanFocus then
    FTexto.SetFocus;
end;

procedure TPaginaMensagens.MorseClick(Sender: TObject);
begin
  FChat.Morse := True;
end;

procedure TPaginaMensagens.AprsClick(Sender: TObject);
begin
  FChat.Morse := False;
end;

procedure TPaginaMensagens.TudoClick(Sender: TObject);
begin
  FChat.Tudo := FTudo.Checked;
end;

procedure TPaginaMensagens.ConectarClick(Sender: TObject);
begin
  if Assigned(OnConectar) then
    OnConectar();
end;

procedure TPaginaMensagens.AjustesClick(Sender: TObject);
begin
  if Assigned(OnAjustes) then
    OnAjustes(FChat.Morse);
end;

procedure TPaginaMensagens.AbrirClick(Sender: TObject);
begin
  FChat.AbreDeNovo;
end;

procedure TPaginaMensagens.CaixaMudou(Sender: TObject);
begin
  if FMostrando then
    Exit;
  FLabelConta.Caption := Format('%d/%d', [Length(FTexto.Text), MENSAGEM_MAX]);
  if Sender = FTexto then
    FChat.Texto := FTexto.Text
  else
    FChat.Para := FPara.Text;
end;

procedure TPaginaMensagens.CaixaTecla(Sender: TObject; var Key: Char);
begin
  if Key <> #13 then
    Exit;
  Key := #0;
  if not FChat.Mandando then
    EnviarClick(nil);
end;

procedure TPaginaMensagens.EnviarClick(Sender: TObject);
begin
  if (FChat.Ligacao = lgCabo) and Assigned(OnAviso) then
    OnAviso(Tr(
      'As mensagens só andam pelo Bluetooth.'#13#10#13#10 +
      'Transmitindo com o cabo plugado, o RF do rádio entra no fio e trava o chip USB do cabo: a ligação cai e só volta ' +
      'replugando o USB.'#13#10#13#10 +
      'Para conversar, desconecte, tire o cabo, escolha o rádio pelo Bluetooth na lista de cima e conecte de novo.',
      'Messages only go over Bluetooth.'#13#10#13#10 +
      'Transmitting with the cable plugged in, the radio''s RF gets into the wire and locks up the cable''s USB chip: ' +
      'the link drops and only comes back by replugging the USB.'#13#10#13#10 +
      'To chat, disconnect, pull the cable, choose the radio over Bluetooth in the list at the top and connect again.'));
  FChat.Envia;
  if (Trim(FTexto.Text) = '') and FTexto.CanFocus then
    FTexto.SetFocus;
end;

initialization
  TCustomStyleEngine.RegisterStyleHook(TBaloes, TScrollingStyleHook);

finalization
  TCustomStyleEngine.UnRegisterStyleHook(TBaloes, TScrollingStyleHook);

end.
