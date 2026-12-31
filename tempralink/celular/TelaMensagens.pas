unit TelaMensagens;

{ A aba Mensagens do celular: as mensagens de Morse e de APRS do rádio como numa conversa, e a caixa para mandar outra. As
  regras são do Chat.pas, o mesmo do Tempra Link do Windows (PaginaMensagens); aqui, só a tela. Com ela à vista, o rádio
  fica na tela MORSE > MESSAGES ou APRS (SMS) > MESSAGES dele, que é com que ele recebe. A ligação é a do controle
  remoto (TelaRadio): a janela conta ao Chat quando ela nasce, responde e acaba. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.StrUtils, System.Math, FMX.Types, FMX.Controls,
  FMX.Objects, FMX.Layouts, FMX.Edit, FMX.Platform, Mensagens, Chat, TemaCelular, ListaCelular;

type
  TTelaMensagens = class
  private
    FChat: TChat;
    FRaiz, FFaixaAbas, FFaixaSituacao, FFaixaTudo, FFaixaPara, FFaixaTexto, FFaixaDica: TLayout;
    FMorse, FAprs, FAlerta, FAbrir, FEnviar: TRectangle;
    FTextoMorse, FTextoAprs, FSituacao, FTextoTudo, FConta, FTextoEnviar, FDica: TText;
    FChaveTudo: TChave;
    FPara, FTexto: TEdit;
    FLista: TListaCelular;
    FMostrando: Boolean;       // o que muda nas caixas não é a pessoa
    FMorseNaLista: Boolean;    // de que conversa são os balões à vista
    FComTeclado: Boolean;
    FMotivo: string;           // por que a ligação acabou sozinha
    procedure Arruma(Sender: TObject);
    procedure MostraConversa;
    procedure MostraEstado;
    function LinhaDa(const M: TMensagem): TLinha;
    function Copia(const S: string): TProc;
    procedure MorseClick(Sender: TObject);
    procedure AprsClick(Sender: TObject);
    procedure AjustesClick(Sender: TObject);
    procedure TudoClick(Sender: TObject);
    procedure AbrirClick(Sender: TObject);
    procedure SituacaoClick(Sender: TObject);
    procedure EnviarClick(Sender: TObject);
    procedure CaixaMudou(Sender: TObject);
    procedure CaixaTecla(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
  public
    OnAjustes: TProc<Boolean>;   // os do Morse (True) ou os do APRS
    OnTentaDeNovo: TProc;        // com a ligação acabada, o toque na situação
    constructor Create(Pai: TFmxObject);
    destructor Destroy; override;
    procedure Desliga(const Motivo: string);
    procedure ComTeclado(Sim: Boolean);      // com o teclado do Android aberto, a conversa fica com o lugar do resto
    // Arruma a tela no tamanho de agora (a janela chama depois de mostrá-la: escondida, ela não ouve o tamanho).
    procedure Rearruma;
    property Chat: TChat read FChat;
    property Raiz: TLayout read FRaiz;
    property Lista: TListaCelular read FLista;
  end;

implementation

uses
  Idioma, TelaRadio;

const
  MARGEM = 14;
  VAO = 8;
  ALTO_CAMPO = 46;
  FONTE_AVISO = 13;
  FONTE_ALERTA = 15;

constructor TTelaMensagens.Create(Pai: TFmxObject);

  function Faixa: TLayout;
  begin
    Result := TLayout.Create(FRaiz);
    Result.Parent := FRaiz;
  end;

  // um texto que enche a faixa, em quantas linhas precisar
  function Aviso(Onde: TFmxObject; const S: string = ''; Cor: TAlphaColor = COR_TEXTO_FRACO): TText;
  begin
    Result := Texto(Onde, S, FONTE_AVISO, Cor, False, TTextAlign.Leading);
    Result.Align := TAlignLayout.Client;
    Result.TextSettings.WordWrap := True;
  end;

  function Botao(Onde: TFmxObject; const S: string; Largura: Single; Lado: TAlignLayout; Cor, CorTexto: TAlphaColor;
    Toque: TNotifyEvent; out T: TText): TRectangle;
  begin
    Result := Caixa(Onde, Cor, 14);
    Result.Align := Lado;
    Result.Width := Largura;
    Result.OnClick := Toque;
    T := Texto(Result, S, 14, CorTexto, True);
    T.Align := TAlignLayout.Client;
  end;

var
  T: TText;
  Tudo, Moldura: TRectangle;
  Lado: TLayout;
begin
  FChat := TChat.Create;
  FMorseNaLista := True;
  FRaiz := TLayout.Create(Pai);
  FRaiz.Parent := Pai;
  FRaiz.Align := TAlignLayout.Client;
  FRaiz.Visible := False;

  // em cima: de que conversa se trata, e os ajustes dela
  FFaixaAbas := Faixa;
  FMorse := Botao(FFaixaAbas, 'Morse', 92, TAlignLayout.Left, COR_VERDE, COR_NAV, MorseClick, FTextoMorse);
  FAprs := Botao(FFaixaAbas, 'APRS', 92, TAlignLayout.Left, COR_VERDE, COR_NAV, AprsClick, FTextoAprs);
  FAprs.Position.X := 1000;
  FAprs.Margins.Left := 8;
  Botao(FFaixaAbas, Tr('Ajustes', 'Settings'), 92, TAlignLayout.Right, COR_SUPERFICIE_ALTA, COR_TEXTO, AjustesClick, T);

  // como está a ligação e a tela do rádio; com a conversa parada, numa caixa âmbar
  FFaixaSituacao := Faixa;
  FFaixaSituacao.HitTest := True;
  FFaixaSituacao.OnClick := SituacaoClick;
  FAlerta := Caixa(FFaixaSituacao, COR_AMBAR_FUNDO, 14, COR_AMBAR);
  FAlerta.Align := TAlignLayout.Contents;
  FAlerta.Stroke.Thickness := 2;
  FAlerta.HitTest := False;
  FAbrir := Botao(FFaixaSituacao, Tr('Abrir de novo', 'Open again'), 118, TAlignLayout.Right, COR_VERDE, COR_NAV,
                  AbrirClick, T);
  FAbrir.Margins.Left := 10;
  FSituacao := Aviso(FFaixaSituacao);

  // só no APRS: as posições, os status e as confirmações, que enchem a conversa
  FFaixaTudo := Faixa;
  Tudo := Caixa(FFaixaTudo, TAlphaColors.Null, 0);
  Tudo.Align := TAlignLayout.Client;
  Tudo.OnClick := TudoClick;
  Lado := TLayout.Create(Tudo);
  Lado.Parent := Tudo;
  Lado.Align := TAlignLayout.Right;
  Lado.Margins.Left := 10;
  FChaveTudo := TChave.Create(Lado);
  FChaveTudo.Parent := Lado;
  FChaveTudo.Align := TAlignLayout.Center;
  Lado.Width := FChaveTudo.Width;
  FTextoTudo := Aviso(Tudo, Tr('Mostrar tudo: posições, status e confirmações',
                               'Show everything: positions, status and acks'), COR_TEXTO);

  // embaixo: para quem, o texto, e o que aconteceu com ele
  FFaixaPara := Faixa;
  Moldura := Caixa(FFaixaPara, COR_SUPERFICIE, 14, COR_DIVISA);
  Moldura.Align := TAlignLayout.Client;
  T := Texto(Moldura, Tr('Para', 'To'), FONTE_AVISO, COR_TEXTO_FRACO, False, TTextAlign.Leading);
  T.Align := TAlignLayout.Left;
  T.Width := MedeTexto(T.Text, FONTE_AVISO, 200).Width;
  T.Margins.Left := 14;
  FPara := Campo(Moldura, Tr('todos', 'everyone'));
  FPara.MaxLength := DESTINO_MAX;
  FPara.KeyboardType := TVirtualKeyboardType.Alphabet;      // sem sugestões: é um indicativo
  FPara.OnChangeTracking := CaixaMudou;
  FPara.OnKeyDown := CaixaTecla;
  FPara.ReturnKeyType := TReturnKeyType.Next;
  FFaixaTexto := Faixa;
  FEnviar := Botao(FFaixaTexto, '', 88, TAlignLayout.Right, COR_VERDE, COR_NAV, EnviarClick, FTextoEnviar);
  FEnviar.Margins.Left := 8;
  Moldura := Caixa(FFaixaTexto, COR_SUPERFICIE, 14, COR_DIVISA);
  Moldura.Align := TAlignLayout.Client;
  FConta := Texto(Moldura, '', 11, COR_TEXTO_FRACO, False, TTextAlign.Trailing);
  FConta.Align := TAlignLayout.Right;
  FConta.Width := 38;
  FConta.Margins.Right := 10;
  FTexto := Campo(Moldura, Tr('Mensagem', 'Message'));
  FTexto.MaxLength := MENSAGEM_MAX;
  FTexto.OnChangeTracking := CaixaMudou;
  FTexto.OnKeyDown := CaixaTecla;
  FTexto.ReturnKeyType := TReturnKeyType.Send;
  FFaixaDica := Faixa;
  FDica := Aviso(FFaixaDica);

  FLista := TListaCelular.Create(FRaiz);
  FLista.Raiz.Align := TAlignLayout.None;
  FLista.PresaNoFim := True;
  FRaiz.OnResize := Arruma;
  FChat.OnMuda := MostraEstado;
  FChat.OnConversa := MostraConversa;
  MostraConversa;
  MostraEstado;
end;

destructor TTelaMensagens.Destroy;
begin
  FLista.Free;
  FChat.Free;
  inherited;
end;

procedure TTelaMensagens.Desliga(const Motivo: string);
begin
  FMotivo := Motivo;
  FChat.Desliga;
end;

procedure TTelaMensagens.ComTeclado(Sim: Boolean);
begin
  if Sim = FComTeclado then
    Exit;
  FComTeclado := Sim;
  Arruma(nil);
end;

procedure TTelaMensagens.Rearruma;
begin
  Arruma(nil);
end;

// De cima para baixo, as faixas de cada altura; a conversa fica com o que sobra.
procedure TTelaMensagens.Arruma(Sender: TObject);
var
  Largura, Y, Topo, AltoPara, AltoDica, Dentro, AltoSituacao: Single;

  function Alto(T: TText; Largura: Single): Single;
  begin
    if T.Text = '' then
      Exit(0);
    Result := MedeTexto(T.Text, T.TextSettings.Font.Size, Largura,
                        TFontStyle.fsBold in T.TextSettings.Font.Style).Height + 2;
  end;

  // sem altura, a faixa some
  procedure Poe(Faixa: TLayout; Alto: Single);
  begin
    Faixa.Visible := Alto > 0;
    if not Faixa.Visible then
      Exit;
    Faixa.SetBounds(MARGEM, Y, Largura, Alto);
    Y := Y + Alto + VAO;
  end;

begin
  Largura := FRaiz.Width - 2 * MARGEM;
  if Largura <= 0 then
    Exit;
  Y := 10;
  Poe(FFaixaAbas, 38);
  FAbrir.Visible := FChat.PodeAbrir;
  Dentro := IfThen(FAlerta.Visible, 14, 0);     // a margem da caixa âmbar
  FFaixaSituacao.Padding.Rect := RectF(Dentro, Dentro, Dentro, Dentro);
  AltoSituacao := Alto(FSituacao, Largura - 2 * Dentro - IfThen(FAbrir.Visible, 128, 0));
  if AltoSituacao > 0 then
    AltoSituacao := Max(IfThen(FAbrir.Visible, 44, 0), AltoSituacao) + 2 * Dentro;
  Poe(FFaixaSituacao, AltoSituacao);
  Poe(FFaixaTudo, IfThen(FChat.Morse or FComTeclado, 0, Max(34, Alto(FTextoTudo, Largura - FChaveTudo.Width - 10))));
  Topo := Y;

  AltoPara := IfThen(FChat.Morse, 0, ALTO_CAMPO);
  AltoDica := IfThen(FComTeclado and (FChat.Envio = evNenhum), 0, Alto(FDica, Largura));
  Y := FRaiz.Height - ALTO_CAMPO - VAO;
  if AltoPara > 0 then
    Y := Y - AltoPara - VAO;
  if AltoDica > 0 then
    Y := Y - AltoDica - VAO;
  FLista.Raiz.SetBounds(0, Topo, FRaiz.Width, Max(0, Y - VAO - Topo));
  Poe(FFaixaPara, AltoPara);
  Poe(FFaixaTexto, ALTO_CAMPO);
  Poe(FFaixaDica, AltoDica);
end;

function TTelaMensagens.Copia(const S: string): TProc;
begin
  Result :=
    procedure
    var
      Area: IFMXClipboardService;
    begin
      if not TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, Area) then
        Exit;
      Area.SetClipboard(S);
      Vibra;
      FDica.Text := Tr('Texto copiado.', 'Text copied.');
      Arruma(nil);
    end;
end;

function TTelaMensagens.LinhaDa(const M: TMensagem): TLinha;
var
  Desta: TMensagem;
begin
  Desta := M;
  Result := Balao(CabecalhoDaMensagem(M, FChat.Morse), M.Texto, COR_TEXTO, COR_DIVISA, M.Quem = qmMinha);
  case M.Quem of
    qmMinha:
      begin
        Result.Cor := COR_CIANO;
        Result.Fundo := COR_CIANO_FUNDO;
      end;
    qmParaMim:
      begin
        Result.Cor := COR_AMBAR;
        Result.Fundo := COR_AMBAR_FUNDO;
      end;
  end;
  if QuemResponder(M) <> '' then
    Result.Acao :=
      procedure
      begin
        FChat.Responde(Desta);
        if FTexto.Enabled then
          FTexto.SetFocus;
      end;
  Result.Segura := Copia(M.Texto);
end;

procedure TTelaMensagens.MostraConversa;
var
  Quais: TArray<TMensagem>;
  Linhas: TArray<TLinha>;
  K: Integer;
begin
  Quais := FChat.Visiveis;
  SetLength(Linhas, Length(Quais));
  for K := 0 to High(Quais) do
    Linhas[K] := LinhaDa(Quais[K]);
  FLista.Vazia := FChat.TextoSemMensagens;
  FLista.Mostra(Linhas, False);
  if FMorseNaLista <> FChat.Morse then
  begin
    FMorseNaLista := FChat.Morse;
    FLista.VaiAoFim;
  end;
end;

procedure TTelaMensagens.MostraEstado;

  procedure Aba(B: TRectangle; T: TText; Escolhida: Boolean);
  begin
    if Escolhida then
    begin
      B.Fill.Color := COR_VERDE;
      T.TextSettings.FontColor := COR_NAV;
    end
    else
    begin
      B.Fill.Color := COR_SUPERFICIE_ALTA;
      T.TextSettings.FontColor := COR_TEXTO;
    end;
  end;

var
  Morse, Mandando: Boolean;
  Cor: TAlphaColor;
begin
  Morse := FChat.Morse;
  Mandando := FChat.Mandando;
  Aba(FMorse, FTextoMorse, Morse);
  Aba(FAprs, FTextoAprs, not Morse);
  FChaveTudo.Marca(FChat.Tudo);
  FMostrando := True;
  if FTexto.Text <> FChat.Texto then
    FTexto.Text := FChat.Texto;
  if FPara.Text <> FChat.Para then
    FPara.Text := FChat.Para;
  FMostrando := False;
  FTexto.Enabled := not Mandando;
  FPara.Enabled := not Mandando;
  FConta.Text := Format('%d/%d', [Length(FTexto.Text), MENSAGEM_MAX]);

  case FChat.Ligacao of
    lgNenhuma: FSituacao.Text := IfThen(FMotivo = '', Tr('Sem ligação com o rádio.', 'No link to the radio.'), FMotivo) +
      ' ' + Tr('Toque aqui para tentar de novo.', 'Tap here to try again.');
    lgConectando: FSituacao.Text := Tr('Conectando ao rádio...', 'Connecting to the radio...');
    lgAntigo: FSituacao.Text := Format(Tr(
      'O firmware %s do rádio não tem as mensagens: grave o %s ou mais novo com o Tempra Link do Windows.',
      'The radio''s firmware %s does not have messages: write %s or newer with Tempra Link for Windows.'),
      [FChat.Versao, VERSAO_MENSAGENS]);
  else
    FSituacao.Text := FChat.TextoSituacao;
  end;
  FAlerta.Visible := FChat.Parado or (FChat.Ligacao = lgNenhuma) and (FMotivo <> '');
  if FAlerta.Visible then
  begin
    FSituacao.TextSettings.Font.Size := FONTE_ALERTA;
    FSituacao.TextSettings.Font.Style := [TFontStyle.fsBold];
  end
  else
  begin
    FSituacao.TextSettings.Font.Size := FONTE_AVISO;
    FSituacao.TextSettings.Font.Style := [];
  end;
  if FAlerta.Visible or FChat.Atencao then
    FSituacao.TextSettings.FontColor := COR_AMBAR
  else
    FSituacao.TextSettings.FontColor := COR_TEXTO_FRACO;

  if Mandando then
  begin
    FTextoEnviar.Text := Tr('Parar', 'Stop');
    FTextoEnviar.TextSettings.FontColor := TAlphaColors.White;
    FEnviar.Fill.Color := COR_PTT;
  end
  else
  begin
    FTextoEnviar.Text := Tr('Enviar', 'Send');
    FTextoEnviar.TextSettings.FontColor := COR_NAV;
    FEnviar.Fill.Color := COR_VERDE;
  end;
  FEnviar.HitTest := FChat.PodeEnviar;
  FEnviar.Opacity := IfThen(FEnviar.HitTest, 1, 0.4);

  if FChat.Envio <> evNenhum then
    FDica.Text := TextoDoEnvio(FChat.Envio)
  else if Morse then
    FDica.Text := Tr('Enviar transmite na hora, em tom no FM, na frequência em que o rádio está.',
                     'Send transmits right away, as a tone in FM, on the frequency the radio is on.')
  else
    FDica.Text := Tr('Enviar transmite na hora. Toque numa mensagem para responder a quem a mandou.',
                     'Send transmits right away. Tap a message to answer who sent it.');
  case FChat.Envio of
    evNenhum: Cor := COR_TEXTO_FRACO;
    evMandando, evNoAr: Cor := COR_AMBAR;
    evFoi: Cor := COR_VERDE;
  else
    Cor := COR_VERMELHO;
  end;
  FDica.TextSettings.FontColor := Cor;
  Arruma(nil);
end;

procedure TTelaMensagens.MorseClick(Sender: TObject);
begin
  FChat.Morse := True;
end;

procedure TTelaMensagens.AprsClick(Sender: TObject);
begin
  FChat.Morse := False;
end;

procedure TTelaMensagens.AjustesClick(Sender: TObject);
begin
  if Assigned(OnAjustes) and not FChat.Mandando then
    OnAjustes(FChat.Morse);
end;

procedure TTelaMensagens.TudoClick(Sender: TObject);
begin
  FChat.Tudo := not FChat.Tudo;
  FChaveTudo.Marca(FChat.Tudo);
end;

procedure TTelaMensagens.AbrirClick(Sender: TObject);
begin
  FChat.AbreDeNovo;
end;

procedure TTelaMensagens.SituacaoClick(Sender: TObject);
begin
  if (FChat.Ligacao = lgNenhuma) and Assigned(OnTentaDeNovo) then
    OnTentaDeNovo();
end;

procedure TTelaMensagens.EnviarClick(Sender: TObject);
begin
  // o teclado se fecha: a mensagem leva segundos no ar, e o que se quer ver é a conversa
  FTexto.ResetFocus;
  FPara.ResetFocus;
  FChat.Envia;
end;

procedure TTelaMensagens.CaixaMudou(Sender: TObject);
begin
  if FMostrando then
    Exit;
  FConta.Text := Format('%d/%d', [Length(FTexto.Text), MENSAGEM_MAX]);
  if Sender = FTexto then
    FChat.Texto := FTexto.Text
  else
    FChat.Para := FPara.Text;
end;

procedure TTelaMensagens.CaixaTecla(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
begin
  if Key <> vkReturn then
    Exit;
  Key := 0;
  if Sender = FPara then
    FTexto.SetFocus
  else if FChat.PodeEnviar and not FChat.Mandando then
    EnviarClick(nil);
end;

end.
