unit Chat;

{ A página das mensagens sem a janela: as regras que o Tempra Link do Windows (PaginaMensagens) e o do celular
  (celular\TelaMensagens) seguem. Aqui ficam a ligação, qual das duas conversas está à vista, o que está nas caixas e o
  envio; a janela mostra isto a cada OnMuda, e as mensagens a cada OnConversa, e conta aqui o que a pessoa fez. Tudo roda
  na thread da janela: o que vem do TMensageiro, que é da thread do controle remoto, passa pela fila. }

interface

uses
  System.SysUtils, System.Classes, Mensagens;

type
  // Como está a ligação, do ponto de vista das mensagens.
  TLigacao = (lgNenhuma, lgConectando, lgCabo, lgAntigo, lgPronta);

  TChat = class
  private
    FRadio: TMensageiro;                   // o do controle remoto; nil sem ele
    FVez: Integer;                         // cada ligação tem a sua: o que ficou na fila da anterior não vale
    FEndereco, FVersao: string;
    FLigacao: TLigacao;
    FMorse, FTudo, FAVista: Boolean;
    FSituacao: TSituacao;
    FEnvio: TEnvio;
    FConversas: array[Boolean] of TConversa;
    FTextos, FTextosDoRadio: array[Boolean] of string;   // a caixa de cada conversa, e o que o rádio tinha para ela
    FPara, FParaDoRadio: string;
    procedure Muda;
    procedure MudaConversa;
    procedure NaJanela(Vez: Integer; const Faz: TProc);
    procedure Chegou(Morse: Boolean; const M: TMensagem);
    procedure Escreveu;
    function LeTexto: string;
    procedure PoeTexto(const S: string);
    procedure PoePara(const S: string);
    procedure PoeMorse(Morse: Boolean);
    procedure PoeTudo(Tudo: Boolean);
  public
    OnMuda, OnConversa: TProc;
    constructor Create;
    destructor Destroy; override;
    { A ligação do controle remoto: nasceu (antes de a thread dela começar), o rádio respondeu, acabou. O Endereco é o do
      rádio no Bluetooth, e pelo cabo vai vazio. De volta ao mesmo rádio, a conversa segue de onde estava. }
    procedure Liga(Radio: TMensageiro; const Endereco: string);
    procedure Respondeu(Tem: Boolean; const Versao: string);
    procedure Desliga;
    procedure Aparece(Sim: Boolean);       // a página está à vista: só com ela o rádio fica na tela MESSAGES
    procedure AbreDeNovo;                  // a tela que foi fechada no rádio
    procedure Envia;                       // o que está nas caixas, ou para o que está indo
    procedure Responde(const M: TMensagem);
    function Mandando: Boolean;
    function PodeEnviar: Boolean;
    function PodeAbrir: Boolean;
    function Atencao: Boolean;             // a situação merece um aviso
    function Parado: Boolean;              // e nada chega enquanto a pessoa não fizer alguma coisa
    function Visiveis: TArray<TMensagem>;
    function TextoSemMensagens: string;
    function TextoSituacao: string;        // com a ligação pronta
    property Ligacao: TLigacao read FLigacao;
    property Versao: string read FVersao;  // a do rádio, com o firmware antigo
    property Envio: TEnvio read FEnvio;
    property Morse: Boolean read FMorse write PoeMorse;
    property Tudo: Boolean read FTudo write PoeTudo;
    property Texto: string read LeTexto write PoeTexto;
    property Para: string read FPara write PoePara;
  end;

implementation

uses
  Idioma;

constructor TChat.Create;
begin
  FConversas[False] := TConversa.Create;
  FConversas[True] := TConversa.Create;
  FMorse := True;
end;

destructor TChat.Destroy;
begin
  FConversas[False].Free;
  FConversas[True].Free;
  inherited;
end;

procedure TChat.Muda;
begin
  if Assigned(OnMuda) then
    OnMuda();
end;

procedure TChat.MudaConversa;
begin
  if Assigned(OnConversa) then
    OnConversa();
end;

{ A ligação }

procedure TChat.NaJanela(Vez: Integer; const Faz: TProc);
begin
  TThread.Queue(nil,
    procedure
    begin
      if Vez = FVez then
        Faz();
    end);
end;

procedure TChat.Liga(Radio: TMensageiro; const Endereco: string);
var
  Vez: Integer;
  Morse: Boolean;
  C: TConversa;
begin
  Inc(FVez);
  Vez := FVez;
  FRadio := Radio;
  if Endereco = '' then
    FLigacao := lgCabo
  else
    FLigacao := lgConectando;
  FSituacao := stSemLigacao;
  FEnvio := evNenhum;
  for Morse := False to True do
  begin
    C := FConversas[Morse];
    if Endereco <> FEndereco then
      C.Limpa
    else if C.Total > 0 then
      Radio.Continua(Morse, C[C.Total - 1].Geracao, C[C.Total - 1].Lugar);
  end;
  FEndereco := Endereco;
  Radio.OnMensagem :=
    procedure(Morse: Boolean; M: TMensagem)
    begin
      NaJanela(Vez, procedure begin Chegou(Morse, M) end);
    end;
  Radio.OnRecomeca :=
    procedure(Morse: Boolean)
    begin
      NaJanela(Vez,
        procedure
        begin
          FConversas[Morse].Limpa;
          MudaConversa;
        end);
    end;
  Radio.OnSituacao :=
    procedure(S: TSituacao)
    begin
      NaJanela(Vez,
        procedure
        begin
          FSituacao := S;
          Muda;
        end);
    end;
  Radio.OnEnvio :=
    procedure(E: TEnvio)
    begin
      NaJanela(Vez,
        procedure
        begin
          FEnvio := E;
          if E = evFoi then
            FTextos[FMorse] := '';      // com ela no ar não se troca de conversa: é a que foi
          Muda;
        end);
    end;
  MudaConversa;
  Muda;
end;

// A primeira resposta do rádio. Cada caixa começa com o que ele tem gravado para ela, e o segue enquanto ninguém a muda.
procedure TChat.Respondeu(Tem: Boolean; const Versao: string);

  procedure Enche(var Caixa, DoRadio: string; const Gravado: string);
  begin
    if (Caixa = '') or (Caixa = DoRadio) then
      Caixa := Gravado;
    DoRadio := Gravado;
  end;

begin
  if FLigacao <> lgConectando then
    Exit;
  FVersao := Versao;
  FLigacao := lgAntigo;
  if Tem then
  begin
    FLigacao := lgPronta;
    Enche(FTextos[True], FTextosDoRadio[True], FRadio.Textos.Morse);
    Enche(FTextos[False], FTextosDoRadio[False], FRadio.Textos.Aprs);
    Enche(FPara, FParaDoRadio, FRadio.Textos.Destino);
    if FAVista then
      FRadio.Abre(FMorse);
  end;
  Muda;
end;

procedure TChat.Desliga;
begin
  Inc(FVez);
  FRadio := nil;
  FLigacao := lgNenhuma;
  FSituacao := stSemLigacao;
  if Mandando then
    FEnvio := evCaiu;
  Muda;
end;

procedure TChat.Aparece(Sim: Boolean);
begin
  if Sim = FAVista then
    Exit;
  FAVista := Sim;
  if FLigacao = lgPronta then
    if Sim then
      FRadio.Abre(FMorse)
    else
      FRadio.Fecha;
end;

procedure TChat.AbreDeNovo;
begin
  if FLigacao = lgPronta then
    FRadio.Abre(FMorse);
end;

procedure TChat.Chegou(Morse: Boolean; const M: TMensagem);
begin
  FConversas[Morse].Entra(M);
  // uma para mim, com as caixas vazias: a resposta já tem para quem ir
  if (M.Quem = qmParaMim) and (M.Hora <> 0) and (M.Confirma = '') and (FPara = '') and (FTextos[False] = '') then
  begin
    FPara := M.Origem;
    Muda;
  end;
  if Morse = FMorse then
    MudaConversa;
end;

{ O que a pessoa faz }

procedure TChat.PoeMorse(Morse: Boolean);
begin
  if (Morse = FMorse) or Mandando then
    Exit;
  FMorse := Morse;
  FEnvio := evNenhum;
  if FAVista then
    AbreDeNovo;
  MudaConversa;
  Muda;
end;

procedure TChat.PoeTudo(Tudo: Boolean);
begin
  if Tudo = FTudo then
    Exit;
  FTudo := Tudo;
  MudaConversa;
end;

function TChat.LeTexto: string;
begin
  Result := FTextos[FMorse];
end;

procedure TChat.PoeTexto(const S: string);
begin
  if S = Texto then
    Exit;
  FTextos[FMorse] := S;
  Escreveu;
end;

procedure TChat.PoePara(const S: string);
begin
  if S = FPara then
    Exit;
  FPara := S;
  Escreveu;
end;

// quem já escreve a próxima não precisa mais do aviso da anterior
procedure TChat.Escreveu;
begin
  if Mandando or (FEnvio = evNenhum) then
    Exit;
  FEnvio := evNenhum;
  Muda;
end;

procedure TChat.Responde(const M: TMensagem);
begin
  if FMorse or Mandando or (QuemResponder(M) = '') then
    Exit;
  FPara := QuemResponder(M);
  Muda;
end;

// As caixas ficam com o que vai ao ar, sem os acentos nem o que não existe em Morse ou em APRS.
procedure TChat.Envia;
begin
  if FLigacao <> lgPronta then
    Exit;
  if Mandando then
  begin
    FRadio.Desiste;
    Exit;
  end;
  FTextos[FMorse] := TextoParaMandar(FMorse, Texto);
  FPara := DestinoParaMandar(FPara);
  if FRadio.Manda(FMorse, FPara, Texto) then
    FEnvio := evMandando;
  Muda;
end;

{ O que está à vista }

function TChat.Mandando: Boolean;
begin
  Result := FEnvio in [evMandando, evNoAr];
end;

function TChat.PodeEnviar: Boolean;
begin
  Result := (FLigacao = lgPronta) and (Mandando or (FSituacao <> stSemLigacao));
end;

function TChat.PodeAbrir: Boolean;
begin
  Result := (FLigacao = lgPronta) and (FSituacao = stFechadaNoRadio);
end;

function TChat.Atencao: Boolean;
begin
  Result := Parado or (FLigacao = lgPronta) and (FSituacao in [stMuda, stAlheio]);
end;

function TChat.Parado: Boolean;
begin
  Result := (FLigacao in [lgCabo, lgAntigo]) or
            (FLigacao = lgPronta) and (FSituacao in [stSemLigacao, stFechadaNoRadio]);
end;

function TChat.Visiveis: TArray<TMensagem>;
begin
  Result := FConversas[FMorse].Visiveis(FMorse or FTudo);
end;

function TChat.TextoSemMensagens: string;
begin
  if FConversas[FMorse].Total > 0 then
    Result := Tr('Nenhuma mensagem ainda, só posições, status ou confirmações: marque Mostrar tudo para vê-las.',
                 'No message yet, only positions, status or acks: check Show everything to see them.')
  else
    Result := Tr('As mensagens que chegarem ao rádio, e as que você mandar, aparecem aqui.',
                 'The messages that reach the radio, and the ones you send, show up here.');
end;

function TChat.TextoSituacao: string;
begin
  if FEnvio = evNoAr then
    Result := Tr('Com a mensagem no ar, o rádio não recebe: a tela dele volta sozinha depois.',
                 'With the message on the air, the radio does not receive: its screen comes back by itself afterwards.')
  else
    Result := TextoDaSituacao(FSituacao, FMorse);
end;

end.
