unit ProvaRadio;

{ As mensagens do Tempra Link contra o rádio de verdade, no PC: o TRemoto inteiro conversa com o mensagem.c e o morse_ble.c
  do firmware, que o tests/radio_dll.py compila numa DLL (o radio_bj.dll, na pasta deste programa; sem o zig ela não
  existe, e esta prova se pula). O ar traz pacotes de APRS montados e decodificados pelo próprio firmware, e o Bluetooth
  atrasa os dois sentidos. A sessão que confere a versão é a do rádio simulado. }

interface

uses
  ProvaMensagens;

procedure TesteRadio(const Confere: TConfere);

implementation

uses
  System.SysUtils, System.Generics.Collections, System.Math, Winapi.Windows, Transporte, SimuladorBJ, Mensagens;

const
  ATRASO_MS = 45;       // do rádio ao app
  ESCRITA_US = 15000;   // cada escrita espera o intervalo da ligação

var
  Dll: HMODULE;
  RadioLiga: procedure; cdecl;
  RadioAnda: procedure(Us: Cardinal); cdecl;
  RadioAgora: function: Cardinal; cdecl;
  RadioEscreve: procedure(B: PByte; N: Cardinal); cdecl;
  RadioLe: function(B: PByte; Max: Cardinal): Cardinal; cdecl;
  RadioAr: procedure(Ms: Cardinal; Origem, Info: PAnsiChar; Digi: Cardinal); cdecl;
  RadioEnche: procedure(Morse, N: Cardinal); cdecl;
  RadioIndicativo: procedure(S: PAnsiChar); cdecl;
  RadioRegistro: function(Morse: Cardinal; I: Integer; R: PByte): Integer; cdecl;
  RadioComoEstava: function: Integer; cdecl;
  RadioNaTela: function: Cardinal; cdecl;
  RadioFoiAoAr: function(I: Cardinal): PAnsiChar; cdecl;
  RadioElementos: function: Cardinal; cdecl;

type
  TRadioReal = class(TInterfacedObject, ITransporte)
  private
    FCena: TCena;
    FSessao: ITransporte;       // o simulado
    FNoAr: Boolean;             // a última escrita foi para o rádio de verdade
    FFila: TQueue<TPair<UInt64, TBytes>>;
  public
    Mudo: Boolean;              // fora do alcance: nada passa, e o rádio segue
    constructor Create(Cena: TCena);
    destructor Destroy; override;
    procedure Escreve(const B: TBytes);
    function Le: TBytes;
    procedure LimpaEntrada;
    function Agora: UInt64;
    procedure Dorme(Ms: Cardinal);
    function Velocidade(Baud: Cardinal = 0): Cardinal;
  end;

function Carrega: Boolean;

  procedure Acha(var P; const Nome: string);
  begin
    Pointer(P) := GetProcAddress(Dll, PChar(Nome));
    if Pointer(P) = nil then
      raise Exception.Create('radio_bj.dll sem ' + Nome);
  end;

begin
  if Dll = 0 then
  begin
    Dll := LoadLibrary(PChar(ExtractFilePath(ParamStr(0)) + 'radio_bj.dll'));
    if Dll = 0 then
      Exit(False);
    Acha(RadioLiga, 'radio_liga');
    Acha(RadioAnda, 'radio_anda');
    Acha(RadioAgora, 'radio_agora');
    Acha(RadioEscreve, 'radio_escreve');
    Acha(RadioLe, 'radio_le');
    Acha(RadioAr, 'radio_ar');
    Acha(RadioEnche, 'radio_enche');
    Acha(RadioIndicativo, 'radio_indicativo');
    Acha(RadioRegistro, 'radio_registro');
    Acha(RadioComoEstava, 'radio_como_estava');
    Acha(RadioNaTela, 'radio_na_tela');
    Acha(RadioFoiAoAr, 'radio_foi_ao_ar');
    Acha(RadioElementos, 'radio_elementos');
  end;
  Result := True;
end;

{ TRadioReal }

constructor TRadioReal.Create(Cena: TCena);
begin
  FCena := Cena;
  FSessao := Cena.T;
  FFila := TQueue<TPair<UInt64, TBytes>>.Create;
end;

destructor TRadioReal.Destroy;
begin
  FFila.Free;
  inherited;
end;

procedure TRadioReal.Escreve(const B: TBytes);
begin
  FNoAr := (B <> nil) and (B[0] = Ord('~'));
  if not FNoAr then
    FSessao.Escreve(B)
  else
  begin
    RadioAnda(ESCRITA_US);
    if not Mudo then
      RadioEscreve(Pointer(B), Length(B));
  end;
end;

function TRadioReal.Le: TBytes;
var
  B: TBytes;
  K: Integer;
begin
  FCena.Anda;
  if not FNoAr then
    Exit(FSessao.Le);
  Result := nil;
  for K := 1 to 4 do
  begin
    RadioAnda(5000);
    SetLength(B, 4096);
    SetLength(B, RadioLe(Pointer(B), Length(B)));
    if (B <> nil) and not Mudo then
      FFila.Enqueue(TPair<UInt64, TBytes>.Create(Agora + ATRASO_MS, B));
    while (FFila.Count > 0) and (FFila.Peek.Key <= Agora) do
      Result := Result + FFila.Dequeue.Value;
    if Result <> nil then
      Exit;
  end;
end;

procedure TRadioReal.LimpaEntrada;
begin
  FFila.Clear;
  FSessao.LimpaEntrada;
end;

function TRadioReal.Agora: UInt64;
begin
  Result := FSessao.Agora + RadioAgora;
end;

procedure TRadioReal.Dorme(Ms: Cardinal);
begin
  if FNoAr then
    RadioAnda(Ms * 1000)
  else
    FSessao.Dorme(Ms);
end;

function TRadioReal.Velocidade(Baud: Cardinal): Cardinal;
begin
  Result := 0;
end;

procedure TesteRadio(const Confere: TConfere);
var
  C: TCena;
  R: TRadioReal;
  RT: ITransporte;

  procedure Comeca;
  begin
    C := TCena.Create;
    RadioLiga;
    R := TRadioReal.Create(C);
    RT := R;
    C.T := RT;
  end;

  procedure Acaba;
  begin
    C.T := nil;
    RT := nil;
    C.Free;
  end;

  function Historico(Morse: Boolean): TArray<TBytes>;
  var
    B: TBytes;
  begin
    Result := nil;
    SetLength(B, 128);
    while RadioRegistro(Ord(Morse), Length(Result), Pointer(B)) <> 0 do
      Result := Result + [Copy(B)];
  end;

  // Um pacote no ar aos Ms do relógio da cena, que é o do rádio mais o da sessão (uns 2 s); direto, ou por um digipeater.
  procedure NoAr(Ms: Cardinal; const Origem, Info: string; Repetido: Boolean = False);
  begin
    RadioAr(Ms, PAnsiChar(AnsiString(Origem)), PAnsiChar(AnsiString(Info)), Ord(Repetido));
  end;

  function Foi(I: Integer): string;
  begin
    Result := string(AnsiString(RadioFoiAoAr(I)));
  end;

var
  I, N: Integer;
  V: TArray<TMensagem>;
  S: string;
  Ok: Boolean;
begin
  if not Carrega then
  begin
    Writeln('       (sem o radio_bj.dll: a prova das mensagens com o firmware não rodou)');
    Exit;
  end;

  // o APRS: 40 no histórico, pacotes chegando no meio da leitura, o envio, a confirmação e a resposta
  Comeca;
  try
    RadioEnche(0, 40);
    for I := 0 to 5 do
      NoAr(3000 + I * 2500, 'N6CALL-3', Format('>pacote %d no meio da leitura', [I]));
    NoAr(26000, 'N1CALL-7', ':N2CALL-9 :Bom dia, tudo certo?{1', True);   // o meu, repetido por um digipeater
    NoAr(29000, 'N2CALL-9', ':N1CALL-7 :ack1');
    NoAr(32000, 'N2CALL-9', ':N1CALL-7 :TUDO, E AI?{42');
    C.Aos(3000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(23000, procedure begin C.Rem.Mensagens.Manda(False, 'N2CALL-9', 'Bom dia, tudo certo?') end);
    C.Aos(42000, procedure begin C.Rem.Mensagens.Fecha end);
    C.Roda(46000);
    N := Length(Historico(False));
    Confere(C.Igual(False, Historico(False)) and (N = 49) and (C.Recomecos = 0),
            Format('rádio: o histórico do APRS inteiro no app, com pacotes no meio (%d de %d)', [C.Conversa[False].Total, N]));
    V := C.Conversa[False].Visiveis(False);
    Confere((Length(V) = 2) and (V[0].Quem = qmMinha) and V[0].Entregue and (V[0].Destino = 'N2CALL-9') and
            (V[0].Texto = 'Bom dia, tudo certo?') and (V[1].Quem = qmParaMim) and (V[1].Origem = 'N2CALL-9') and
            (V[1].Texto = 'TUDO, E AI?') and (V[1].Hora > 0),
            'rádio: a mensagem do app foi, a confirmação casou com ela, e a resposta chegou');
    Confere((Foi(0) = 'N1CALL-7>N2CALL-9: Bom dia, tudo certo?') and (Foi(1) = 'N1CALL-7>N2CALL-9: ACK 42'),
            'rádio: o que foi ao ar (' + Foi(0) + ')');
    Confere(C.Envios = 'mandando no ar foi ', 'rádio: o envio (' + C.Envios + ')');
    Confere((RadioComoEstava <> 0) and C.Situacoes.EndsWith('fechada sem ligação '),
            'rádio: a tela fecha, e ele fica como estava (' + C.Situacoes + ')');
  finally
    Acaba;
  end;

  // o Morse: um que vai, um que se cancela no meio, e o remoto que acaba com outro no ar
  Comeca;
  try
    RadioEnche(1, 3);
    C.Aos(3000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(8000, procedure begin C.Rem.Mensagens.Manda(True, '', 'CQ') end);
    C.Aos(22000, procedure begin C.Rem.Mensagens.Manda(True, '', 'PARE NO MEIO DISTO') end);
    C.Aos(26000, procedure begin C.Rem.Mensagens.Desiste end);
    C.Aos(34000, procedure begin C.Rem.Mensagens.Manda(True, '', 'O REMOTO ACABA COM ESTE NO AR') end);
    C.Roda(38000);
    Confere(C.Envios = 'mandando no ar foi mandando no ar parou mandando no ar parou ',
            'rádio: os envios em Morse (' + C.Envios + ')');
    Confere(C.Igual(True, Historico(True)) and (C.Conversa[True].Total = 4) and (C.Conversa[True][3].Quem = qmMinha) and
            (C.Conversa[True][3].Texto = 'CQ'), 'rádio: do Morse, só o que foi inteiro entra no histórico');
    R.Dorme(4000);
    Confere(RadioComoEstava <> 0, 'rádio: sem o remoto, a mensagem parou e a tela fechou');
  finally
    Acaba;
  end;

  // de uma conversa para a outra; e da tela principal, sem conversa nenhuma
  Comeca;
  try
    RadioEnche(0, 7);
    RadioEnche(1, 5);
    C.Aos(3000, procedure begin C.Rem.Mensagens.Manda(True, '', 'EE') end);
    C.Aos(12000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(17000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(22000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(27000, procedure begin C.Rem.Mensagens.Fecha end);
    C.Roda(31000);
    Confere(C.Igual(False, Historico(False)) and C.Igual(True, Historico(True)) and (C.Conversa[True].Total = 6) and
            (C.Recomecos = 0) and (RadioNaTela = 3),
            Format('rádio: cada conversa com a tela dela (%d e %d)', [C.Conversa[False].Total, C.Conversa[True].Total]));
    Confere((RadioComoEstava <> 0) and (C.Envios = 'mandando no ar foi '), 'rádio: e da principal o envio não abre tela');
  finally
    Acaba;
  end;

  // a ligação some por 7 s e volta: nada se repete nem falta
  Comeca;
  try
    RadioEnche(0, 35);
    for I := 0 to 9 do
      NoAr(5000 + I * 2500, 'N7CALL', Format('>numero %d', [I]));
    C.Aos(3000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(12000, procedure begin R.Mudo := True end);
    C.Aos(19000, procedure begin R.Mudo := False end);
    C.Aos(38000, procedure begin C.Rem.Mensagens.Fecha end);
    C.Roda(42000);
    Confere(C.Igual(False, Historico(False)) and (C.Recomecos = 0) and C.Registro.Contains('reconectado'),
            Format('rádio: a ligação cai no meio e volta, sem repetir nem faltar (%d)', [C.Conversa[False].Total]));
    Confere(RadioComoEstava <> 0, 'rádio: e a tela fecha no fim');
  finally
    Acaba;
  end;

  // fechar em qualquer ponto da abertura; e o rádio sem o indicativo
  Ok := True;
  S := '';
  for I := 0 to 11 do
  begin
    Comeca;
    try
      C.Aos(3000, procedure begin C.Rem.Mensagens.Abre(True) end);
      C.Aos(UInt64(3020 + I * 130), procedure begin C.Rem.Mensagens.Fecha end);
      C.Roda(8000);
      if RadioComoEstava = 0 then
        S := S + ' ' + IntToStr(3020 + I * 130);
      Ok := Ok and (RadioComoEstava <> 0);
    finally
      Acaba;
    end;
  end;
  Confere(Ok, 'rádio: fechar no meio da abertura deixa o rádio como estava' + S);
  Comeca;
  try
    RadioIndicativo('');
    C.Aos(3000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(6000, procedure begin C.Rem.Mensagens.Manda(False, 'N2CALL', 'OI') end);
    C.Roda(14000);
    Confere((C.Envios = 'mandando sem indicativo ') and (C.Conversa[False].Total = 0),
            'rádio: sem o indicativo, o app sabe (' + C.Envios + ')');
  finally
    Acaba;
  end;
end;

end.
