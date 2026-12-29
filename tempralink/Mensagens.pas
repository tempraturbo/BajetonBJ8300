unit Mensagens;

{ As mensagens de Morse e de APRS do rádio, pelo Bluetooth (firmware v210, docs/engenharia-reversa.md, seção 72). O
  histórico é o do rádio, o mesmo da tela MESSAGES dele: o que chega, e o que ele manda, da caixa dele ou daqui. Sem nada
  de janela: serve ao Tempra Link do Windows e ao do celular. Quem fala com o rádio é o Remoto; aqui ficam os quadros, a
  vez de cada um (o TMensageiro) e a conversa que a janela mostra (a TConversa).

  O rádio só recebe mensagens com a tela MESSAGES aberta: ao abrir a conversa o app a abre, e ao fechar a conversa ele a
  fecha, se foi ele que a abriu. Um pedido por vez, de 7 bytes:
    '~' 'H' pedido geração lugar 0 soma
  com o que se quer (CONVERSA_) e o último registro que se tem (a geração e o lugar dele no setor da flash do rádio). A
  resposta é o registro seguinte, em até 9 pedaços de 20 bytes, os de texto só até o fim dele:
    '~' 'h' lugar geração deslocamento 14-do-registro soma     no lugar, o bit 5 é o Morse, e o bit 7, o último pedaço
  ou, sem registro novo, o estado da tela e o último que há:
    '~' 'k' estado geração lugar soma
  Um registro que não é o seguinte ao que se tem é o primeiro de um histórico novo (apagaram o de antes no rádio).

  O envio vai em pedaços de 20 bytes, cada um numa escrita só, no APRS com os 9 do TO antes do texto:
    '~' 'M' id deslocamento tamanho 14-de-dados soma
  e o rádio responde '~' 'm' id estado soma (ENVIO_): aceita quando vai transmitir, e depois diz se foi. }

interface

uses
  System.SysUtils, System.Generics.Collections;

const
  VERSAO_MENSAGENS = 'V4.8T';   // o firmware que conversa: aos de antes nada disto vai
  MENSAGEM_MAX = 37;
  DESTINO_MAX = 9;
  // o pedido: a tela do Morse (senão, a do APRS), abrir, fechar, e o histórico desde o começo
  CONVERSA_MORSE = 1;
  CONVERSA_ABRE = 2;
  CONVERSA_FECHA = 4;
  CONVERSA_TUDO = 8;
  // o estado: o bit do Morse, a tela aberta, uma mensagem chegando, o histórico que não é do rádio, e, fechada, a que
  // se abre sozinha (a que se pediu, ou a que fechou para uma mensagem ou uma confirmação ir ao ar)
  CONVERSA_ABERTA = 2;
  CONVERSA_CHEGANDO = 4;
  CONVERSA_ALHEIO = 8;
  CONVERSA_VOLTA = 16;
  // a resposta a um envio
  ENVIO_ACEITO = 1;
  ENVIO_FOI = 2;
  ENVIO_OCUPADO = 3;
  ENVIO_PAROU = 4;
  ENVIO_TEXTO = 5;
  ENVIO_SEM_INDICATIVO = 6;
  REGISTRO_TAM = 128;
  // os prazos, em ms
  RESPOSTA_MS = 1000;       // sem resposta a um pedido, ele vai de novo: o rádio cala por 2 s com um pacote de APRS no ar
  SEM_NOVIDADE_MS = 250;    // de quanto em quanto se pergunta se há mensagem nova
  ABRINDO_MS = 200;         // e se a tela já abriu ou fechou (o rádio não responde ao pedido que a fecha)
  FECHADA_MS = 1000;        // e, com ela fechada no rádio, se alguém a abriu
  FECHA_VEZES = 5;          // o pedido de fechar segue por 1 s depois de fechada: o OK com que o rádio a abria podia faltar
  MUDO_MS = 3500;           // sem resposta por mais que isto, o rádio está numa tela que não atende
  ACEITE_MS = 7000;         // o rádio espera até 5 s para transmitir (um bipe, um pacote chegando)
  NO_AR_MS = 300000;        // 37 letras a 5 WPM passam de 90 s; o TX TIMEOUT do rádio para antes

type
  TQuemMandou = (qmOutros, qmParaMim, qmMinha);

  TMensagem = record
    Quem: TQuemMandou;
    Origem: string;      // de quem ('' na minha e no Morse)
    Destino: string;     // para quem: o TO da minha, ou o da mensagem entre outros ('' no que não tem destino)
    Texto: string;
    Numero: string;      // o que a confirmação devolve
    Confirma: string;    // é a confirmação da mensagem deste número
    Entregue: Boolean;   // minha, e a confirmação chegou
    Hora: TDateTime;     // a do PC ou do celular; 0 na que já estava no rádio
    Geracao, Lugar: Byte;   // onde ela está no histórico do rádio
  end;

  { As mensagens de uma das duas telas, na ordem em que o rádio as guardou. }
  TConversa = class
  private
    FLista: TList<TMensagem>;
    function Item(I: Integer): TMensagem;
    function Quantas: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Limpa;
    procedure Entra(const M: TMensagem);
    // As que a janela mostra: sem o Tudo, só as mensagens (as posições, os status e as confirmações ficam de fora).
    function Visiveis(Tudo: Boolean): TArray<TMensagem>;
    property Total: Integer read Quantas;
    property Itens[I: Integer]: TMensagem read Item; default;
  end;

  TSituacao = (stSemLigacao, stFechada, stAbrindo, stLendo, stAberta, stChegando, stFechadaNoRadio, stMuda, stAlheio);
  TEnvio = (evNenhum, evMandando, evNoAr, evFoi, evOcupado, evParou, evTexto, evSemIndicativo, evSemResposta, evCaiu);

  // O que o rádio tem gravado, para a caixa da janela começar com ele.
  TTextosDoRadio = record
    Morse, Aprs, Destino, Indicativo: string;
  end;

  { O lado de cá da conversa e do envio. A janela chama o Abre, o Fecha, o Manda e o Desiste, que só entram numa fila; o
    laço do Remoto a atende no Passo e chama o resto, e é da thread dele que os eventos vêm. }
  TMensageiro = class
  private type
    TUltimo = record
      Tem: Boolean;
      Geracao, Lugar: Byte;
    end;
  private
    FPedidos: TArray<TProc>;               // os da janela, por atender
    FOcupado: Integer;                     // há um envio, da fila ao fim dele
    FLigado: Boolean;
    FQuer: Integer;                        // a conversa da janela: -1 nenhuma, 0 a do APRS, 1 a do Morse
    FPorAbrir: Boolean;                    // e o rádio ainda não a abriu: depois, um EXIT nele a deixa fechada
    FAbrimos: Boolean;                     // fomos nós que a abrimos
    FFecha: Integer;                       // quantos pedidos de fechar faltam
    FUltimo: array[0..1] of TUltimo;
    FEstado: Byte;                         // o do último '~' 'k' ou '~' 'h'
    FFalou: Boolean;                       // o rádio já respondeu nesta ligação
    FEmDia: Boolean;                       // o histórico já veio todo: o que vier agora é novo
    FEspera: Boolean;                      // um pedido sem resposta
    FAgora, FPediu, FProximo, FRespondeu: UInt64;
    FRegistro: TBytes;                     // o que está chegando, e o próximo pedaço dele
    FRegistroLugar, FRegistroGeracao: Byte;
    FPedaco: Integer;
    FSituacao: TSituacao;
    FEnvio: TEnvio;
    FId: Byte;
    FQuadros: TArray<TBytes>;              // o envio por mandar
    FDesistiu: Boolean;
    FPrazo: UInt64;
    procedure Pede(const P: TProc);
    procedure Atende;
    function Aberta: Boolean;
    function Pergunta: TBytes;
    procedure ChegouEstado(const Q: TBytes);
    procedure ChegouPedaco(const Q: TBytes);
    procedure ChegouRegistro;
    procedure Recomeca;
    procedure Envio(E: TEnvio);
    function Mandando: Boolean;
    procedure DesisteAgora;
    procedure Avalia;
    procedure Situacao(S: TSituacao);
  public
    Textos: TTextosDoRadio;                // lidos na conexão
    OnMensagem: TProc<Boolean, TMensagem>; // uma a mais no fim da conversa (True, a do Morse)
    OnRecomeca: TProc<Boolean>;            // a conversa começa de novo, vazia
    OnSituacao: TProc<TSituacao>;
    OnEnvio: TProc<TEnvio>;
    constructor Create;
    // antes de o laço começar: a janela já tem a conversa até este registro, e a leitura segue dele
    procedure Continua(Morse: Boolean; Geracao, Lugar: Byte);
    // da janela
    procedure Abre(Morse: Boolean);
    procedure Fecha;
    function Manda(Morse: Boolean; const Destino, Texto: string): Boolean;   // False sem ligação, ou com outra por ir
    procedure Desiste;
    // do laço do Remoto, com o relógio dele
    procedure Ligou(Agora: UInt64);                     // o rádio respondeu: a ligação abriu, ou voltou
    procedure Recebe(const Q: TBytes);                  // um '~' 'm', 'k' ou 'h' com a soma certa
    function Passo(Agora: UInt64): TArray<TBytes>;      // o que escrever agora, uma escrita por item
    procedure Caiu;                                     // a ligação acabou
    // A tela do rádio não vem: a MESSAGES está aberta, ou há um envio.
    function SemTela: Boolean;
    function Fechando: Boolean;
  end;

function QuadroConversa(Pedido, Geracao, Lugar: Byte): TBytes;
function QuadrosDoEnvio(Id: Byte; Morse: Boolean; const Destino, Texto: string): TArray<TBytes>;
function QuadroDesiste(Id: Byte): TBytes;
// O tamanho do quadro que começa em I e a soma dele: 0 se não é um dos três da resposta, -1 se falta chegar.
function TamanhoDoQuadro(const B: TBytes; I: Integer): Integer;
function MensagemDoRegistro(const R: TBytes; Morse: Boolean): TMensagem;
// O texto como o rádio o manda: sem os acentos nem o que não existe em Morse ou em APRS, no tamanho dele.
function TextoParaMandar(Morse: Boolean; const S: string): string;
function DestinoParaMandar(const S: string): string;
// Os textos gravados, dos registros de 64 bytes do Morse (0xD4000) e do APRS (0xD5000).
function LeTextosDoRadio(const Morse, Aprs: TBytes): TTextosDoRadio;
function TextoDaSituacao(S: TSituacao; Morse: Boolean): string;
function TextoDoEnvio(E: TEnvio): string;
// Em cima da mensagem, na conversa: de quem ou para quem, a hora, e se a minha foi confirmada.
function CabecalhoDaMensagem(const M: TMensagem; Morse: Boolean): string;
// Para quem vai a resposta a esta mensagem ('' no Morse, que não diz quem mandou).
function QuemResponder(const M: TMensagem): string;

implementation

uses
  System.Math, System.StrUtils, System.SyncObjs, Idioma, BJ8300;

const
  PEDACO = 14;
  DEPOIS_DO_TEXTO = 98;     // o pedaço a que se pula quando o texto acaba: dele em diante, a estação e o número
  CONVERSA_LIMITE = 500;

function ComSoma(const B: TBytes): TBytes;
var
  K: Integer;
  S: Byte;
begin
  S := 0;
  for K := 0 to High(B) do
    S := Byte(S + B[K]);
  Result := B + [S];
end;

function QuadroConversa(Pedido, Geracao, Lugar: Byte): TBytes;
begin
  Result := ComSoma([Ord('~'), Ord('H'), Pedido, Geracao, Lugar, 0]);
end;

function QuadrosDoEnvio(Id: Byte; Morse: Boolean; const Destino, Texto: string): TArray<TBytes>;
var
  Tudo, Q: TBytes;
  P, N: Integer;
begin
  Tudo := TEncoding.ASCII.GetBytes(Texto);
  if not Morse then
    Tudo := TEncoding.ASCII.GetBytes(Destino.PadRight(DESTINO_MAX)) + Tudo;
  Result := nil;
  P := 0;
  while P < Length(Tudo) do
  begin
    N := Min(PEDACO, Length(Tudo) - P);
    Q := [Ord('~'), Ord('M'), Id, Byte(P or IfThen(P + N = Length(Tudo), $80, 0)), Byte(N or IfThen(Morse, 0, $80))] +
         Copy(Tudo, P, N);
    SetLength(Q, 5 + PEDACO);
    Result := Result + [ComSoma(Q)];
    Inc(P, N);
  end;
end;

function QuadroDesiste(Id: Byte): TBytes;
begin
  Result := [Ord('~'), Ord('M'), Id, 255];
  SetLength(Result, 5 + PEDACO);
  Result := ComSoma(Result);
end;

function TamanhoDoQuadro(const B: TBytes; I: Integer): Integer;
var
  K: Integer;
  S: Byte;
begin
  case Chr(B[I + 1]) of
    'm': Result := 5;
    'k': Result := 6;
    'h': Result := 20;
  else
    Exit(0);
  end;
  if I + Result > Length(B) then
    Exit(-1);
  S := 0;
  for K := I to I + Result - 2 do
    S := Byte(S + B[K]);
  if S <> B[I + Result - 1] then
    Result := 0;
end;

// N bytes do registro em texto, até o fim dele (0, ou FF no que nunca foi gravado).
function Letras(const R: TBytes; I, N: Integer): string;
begin
  Result := '';
  while (N > 0) and (R[I] <> 0) and (R[I] <> $FF) do
  begin
    Result := Result + IfThen(R[I] in [32..126], Chr(R[I]), '?');
    Inc(I);
    Dec(N);
  end;
end;

function Confirmacao(const M: TMensagem): string;
const
  ACK = 'ACK ';
var
  Ch: Char;
begin
  Result := '';
  if (M.Numero <> '') or not StartsStr(ACK, M.Texto) then
    Exit;
  Result := Copy(M.Texto, Length(ACK) + 1, MaxInt);
  if Length(Result) > 5 then
    Exit('');
  for Ch in Result do
    if not CharInSet(Ch, ['0'..'9', 'A'..'Z', 'a'..'z']) then
      Exit('');
end;

{ O registro do rádio (registro_rx, firmware/src/mensagem.c): 0 usado, 1 de quem (0 de outros, 1 para mim, 2 minha), 2 o
  texto (até 104, com o 0), 107 a estação (9) e 116 o número (6). O texto já vem com a origem: "ORIGEM> texto" para mim,
  "ORIGEM>DESTINO: texto" entre outros, "ORIGEM: texto" no que não é mensagem, e "TO DESTINO: texto" na minha com destino. }
function MensagemDoRegistro(const R: TBytes; Morse: Boolean): TMensagem;
var
  Seta, Dois: Integer;
begin
  Result := Default(TMensagem);
  Result.Texto := Letras(R, 2, 105);
  if R[1] = 2 then
    Result.Quem := qmMinha
  else if R[1] <> 0 then
    Result.Quem := qmParaMim;
  if Morse then
    Exit;
  Result.Numero := Letras(R, 116, 6);
  Dois := Pos(': ', Result.Texto);
  Seta := Pos('>', Result.Texto);
  case Result.Quem of
    qmMinha:
      begin
        Result.Destino := Trim(Letras(R, 107, DESTINO_MAX));
        if Result.Destino <> '' then
          Delete(Result.Texto, 1, Length('TO : ') + Length(Result.Destino));
      end;
    qmParaMim:
      begin
        Result.Origem := Copy(Result.Texto, 1, Seta - 1);
        Delete(Result.Texto, 1, Seta + 1);
      end;
  else
    if Dois = 0 then
      Exit;
    if (Seta > 0) and (Seta < Dois) then
    begin
      Result.Origem := Copy(Result.Texto, 1, Seta - 1);
      Result.Destino := Copy(Result.Texto, Seta + 1, Dois - Seta - 1);
    end
    else
      Result.Origem := Copy(Result.Texto, 1, Dois - 1);
    Delete(Result.Texto, 1, Dois + 1);
  end;
  if Result.Quem <> qmMinha then
    Result.Confirma := Confirmacao(Result);
end;

const
  COM_ACENTO = 'ÁÀÂÃÄÅáàâãäåÉÈÊËéèêëÍÌÎÏíìîïÓÒÔÕÖóòôõöÚÙÛÜúùûüÇçÑñÝýÿªº‘’“”–—'#$A0;
  SEM_ACENTO = 'AAAAAAaaaaaaEEEEeeeeIIIIiiiiOOOOOoooooUUUUuuuuCcNnYyyao''''""-- ';

function TextoParaMandar(Morse: Boolean; const S: string): string;
var
  Ch: Char;
  P: Integer;
begin
  Result := '';
  for Ch in S do
  begin
    P := Pos(Ch, COM_ACENTO);
    if P > 0 then
      Result := Result + SEM_ACENTO[P]
    else if Ch = '…' then
      Result := Result + '...'
    else
      Result := Result + Ch;
  end;
  if Morse then
    Result := Result.ToUpper;
  for P := Length(Result) downto 1 do
  begin
    Ch := Result[P];
    if Morse and (Pos(Ch, ' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!"$&''()+,-./:;=?@') = 0) or
       not Morse and ((Ch < ' ') or (Ch > '~') or CharInSet(Ch, ['{', '|', '~'])) then
      Delete(Result, P, 1);
  end;
  Result := Copy(Result, 1, MENSAGEM_MAX);
end;

function DestinoParaMandar(const S: string): string;
var
  Ch: Char;
begin
  Result := '';
  for Ch in S.ToUpper do
    if CharInSet(Ch, ['A'..'Z', '0'..'9', '-']) then
      Result := Result + Ch;
  Result := Copy(Result, 1, DESTINO_MAX);
end;

function LeTextosDoRadio(const Morse, Aprs: TBytes): TTextosDoRadio;

  function Vale(const R: TBytes; const Marca: string; Tamanho: Integer): Boolean;
  begin
    Result := (Length(R) >= Tamanho) and (TEncoding.ASCII.GetString(R, 0, 4) = Marca) and
              (Soma(R, Tamanho - 2) = R[Tamanho - 2] or R[Tamanho - 1] shl 8);
  end;

begin
  Result := Default(TTextosDoRadio);
  if Vale(Morse, 'MRS1', 48) then
    Result.Morse := Letras(Morse, 8, Min(Morse[4], MENSAGEM_MAX));
  if Vale(Aprs, 'APR1', 64) then
  begin
    Result.Indicativo := Letras(Aprs, 10, Min(Aprs[4], 6));
    Result.Destino := Letras(Aprs, 16, Min(Aprs[5], DESTINO_MAX));
    Result.Aprs := Letras(Aprs, 25, Min(Aprs[6], MENSAGEM_MAX));
  end;
end;

function TextoDaSituacao(S: TSituacao; Morse: Boolean): string;
var
  Tela: string;
begin
  Tela := IfThen(Morse, 'MORSE > MESSAGES', 'APRS (SMS) > MESSAGES');
  case S of
    stSemLigacao: Result := Tr('Sem ligação com o rádio.', 'No link to the radio.');
    stFechada: Result := '';
    stAbrindo: Result := Format(Tr('Abrindo a %s no rádio...', 'Opening %s on the radio...'), [Tela]);
    stLendo: Result := Tr('Lendo as mensagens do rádio...', 'Reading the radio''s messages...');
    stAberta: Result := Format(Tr('Recebendo. O rádio está na tela %s.', 'Receiving. The radio is on the %s screen.'),
                               [Tela]);
    stChegando: Result := Tr('Chegando uma mensagem...', 'A message is arriving...');
    stFechadaNoRadio: Result := Format(Tr('A tela %s foi fechada no rádio, e sem ela ele não recebe mensagens.',
                                          'The %s screen was closed on the radio, and without it no message arrives.'),
                                       [Tela]);
    stMuda: Result := Tr('O rádio não respondeu agora: ele pode estar recebendo um pacote atrás do outro, transmitindo ' +
                         'ou em outra tela (SPECTRUM, SSTV, SIGNAL INFO).',
                         'The radio did not answer just now: it may be receiving one packet after another, transmitting ' +
                         'or on another screen (SPECTRUM, SSTV, SIGNAL INFO).');
  else
    Result := Tr('O rádio não guarda o histórico destas mensagens: o lugar dele na memória está com outros dados.',
                 'The radio is not keeping a history of these messages: its place in the memory holds other data.');
  end;
end;

function TextoDoEnvio(E: TEnvio): string;
begin
  case E of
    evMandando: Result := Tr('Mandando ao rádio...', 'Sending to the radio...');
    evNoAr: Result := Tr('Transmitindo...', 'Transmitting...');
    evFoi: Result := Tr('Mensagem transmitida.', 'Message transmitted.');
    evOcupado: Result := Tr('O rádio está ocupado: solte o PTT e as teclas dele e mande de novo.',
                            'The radio is busy: release its PTT and keys and send again.');
    evParou: Result := Tr('A transmissão parou antes do fim.', 'The transmission stopped before the end.');
    evTexto: Result := Tr('O rádio não aceitou o texto.', 'The radio did not accept the text.');
    evSemIndicativo: Result := Tr('Falta o seu indicativo no rádio: APRS (SMS) > CALLSIGN.',
                                  'Your callsign is missing on the radio: APRS (SMS) > CALLSIGN.');
    evSemResposta: Result := Tr('O rádio não respondeu, e a mensagem pode não ter ido.',
                                'The radio did not answer, and the message may not have gone out.');
    evCaiu: Result := Tr('A ligação caiu antes do fim, e a mensagem pode não ter ido.',
                         'The link dropped before the end, and the message may not have gone out.');
  else
    Result := '';
  end;
end;

function CabecalhoDaMensagem(const M: TMensagem; Morse: Boolean): string;
begin
  if M.Quem = qmMinha then
    Result := IfThen(M.Destino = '', Tr('Enviada', 'Sent'), Tr('Para ', 'To ') + M.Destino)
  else if Morse then
    Result := Tr('Recebida', 'Received')
  else
    Result := M.Origem + IfThen(M.Destino = '', '', ' > ' + M.Destino);
  if M.Hora <> 0 then
    Result := Result + ' · ' + FormatDateTime('hh:nn', M.Hora);
  if M.Entregue then
    Result := Result + ' · ' + Tr('✓ entregue', '✓ delivered');
end;

function QuemResponder(const M: TMensagem): string;
begin
  Result := IfThen(M.Quem = qmMinha, M.Destino, M.Origem);
end;

{ TConversa }

constructor TConversa.Create;
begin
  FLista := TList<TMensagem>.Create;
end;

destructor TConversa.Destroy;
begin
  FLista.Free;
  inherited;
end;

function TConversa.Item(I: Integer): TMensagem;
begin
  Result := FLista[I];
end;

function TConversa.Quantas: Integer;
begin
  Result := FLista.Count;
end;

procedure TConversa.Limpa;
begin
  FLista.Clear;
end;

procedure TConversa.Entra(const M: TMensagem);
var
  I: Integer;
  Minha: TMensagem;
begin
  if (M.Confirma <> '') and (M.Quem = qmParaMim) then
    for I := FLista.Count - 1 downto 0 do
      if (FLista[I].Quem = qmMinha) and (FLista[I].Numero = M.Confirma) and (FLista[I].Destino = M.Origem) then
      begin
        Minha := FLista[I];
        Minha.Entregue := True;
        FLista[I] := Minha;
        Break;
      end;
  if FLista.Count = CONVERSA_LIMITE then
    FLista.Delete(0);
  FLista.Add(M);
end;

function TConversa.Visiveis(Tudo: Boolean): TArray<TMensagem>;
var
  M: TMensagem;
  N: Integer;
begin
  if Tudo then
    Exit(FLista.ToArray);
  SetLength(Result, FLista.Count);
  N := 0;
  for M in FLista do
    if (M.Confirma = '') and ((M.Quem <> qmOutros) or (M.Destino <> '') or (M.Origem = '')) then
    begin
      Result[N] := M;
      Inc(N);
    end;
  SetLength(Result, N);
end;

{ TMensageiro }

constructor TMensageiro.Create;
begin
  FQuer := -1;
end;

procedure TMensageiro.Continua(Morse: Boolean; Geracao, Lugar: Byte);
begin
  FUltimo[Ord(Morse)].Tem := True;
  FUltimo[Ord(Morse)].Geracao := Geracao;
  FUltimo[Ord(Morse)].Lugar := Lugar;
end;

procedure TMensageiro.Pede(const P: TProc);
begin
  TMonitor.Enter(Self);
  try
    FPedidos := FPedidos + [P];
  finally
    TMonitor.Exit(Self);
  end;
end;

procedure TMensageiro.Atende;
var
  Agora: TArray<TProc>;
  P: TProc;
begin
  TMonitor.Enter(Self);
  try
    Agora := FPedidos;
    FPedidos := nil;
  finally
    TMonitor.Exit(Self);
  end;
  for P in Agora do
    P();
end;

procedure TMensageiro.Abre(Morse: Boolean);
begin
  Pede(
    procedure
    begin
      FQuer := Ord(Morse);
      FPorAbrir := True;
      FFecha := 0;
      FEmDia := False;
      FEspera := False;
      FProximo := FAgora;
      FRespondeu := FAgora;
    end);
end;

procedure TMensageiro.Fecha;
begin
  Pede(
    procedure
    begin
      if FAbrimos then
        FFecha := FECHA_VEZES;
      FQuer := -1;
      FPorAbrir := False;
      FEspera := False;
      FProximo := FAgora;
    end);
end;

function TMensageiro.Manda(Morse: Boolean; const Destino, Texto: string): Boolean;
begin
  Result := FLigado and (Trim(Texto) <> '') and (TInterlocked.CompareExchange(FOcupado, 1, 0) = 0);
  if Result then
    Pede(
      procedure
      begin
        Inc(FId);
        FQuadros := QuadrosDoEnvio(FId, Morse, Destino, Texto);
        FDesistiu := False;
        FPrazo := FAgora + ACEITE_MS;
        Envio(evMandando);
      end);
end;

procedure TMensageiro.Desiste;
begin
  Pede(DesisteAgora);
end;

procedure TMensageiro.DesisteAgora;
begin
  if not Mandando or FDesistiu then
    Exit;
  FDesistiu := True;
  FPrazo := FAgora + ACEITE_MS;
  FQuadros := FQuadros + [QuadroDesiste(FId)];
end;

function TMensageiro.Mandando: Boolean;
begin
  Result := FEnvio in [evMandando, evNoAr];
end;

// A tela aberta no rádio é a da conversa da janela.
function TMensageiro.Aberta: Boolean;
begin
  Result := FEstado and (CONVERSA_ABERTA or CONVERSA_MORSE) = CONVERSA_ABERTA or FQuer;
end;

function TMensageiro.SemTela: Boolean;
begin
  Result := (FQuer >= 0) or (FFecha > 0) or Mandando;
end;

function TMensageiro.Fechando: Boolean;
begin
  Result := FFecha > 0;
end;

procedure TMensageiro.Ligou(Agora: UInt64);
begin
  FLigado := True;
  FAgora := Agora;
  FRespondeu := Agora;
  FProximo := Agora;
  FEspera := False;
  FFalou := False;
  FEmDia := False;
  FEstado := 0;
  FRegistro := nil;
end;

procedure TMensageiro.Caiu;
begin
  FLigado := False;
  Atende;
  FQuadros := nil;
  if Mandando then
    Envio(evCaiu);
  Situacao(stSemLigacao);
end;

procedure TMensageiro.Envio(E: TEnvio);
begin
  FEnvio := E;
  if not Mandando then
    FOcupado := 0;
  if Assigned(OnEnvio) then
    OnEnvio(E);
end;

// O pedido de agora. A primeira pergunta de uma ligação só olha: se a tela já está aberta, não fomos nós que a abrimos.
function TMensageiro.Pergunta: TBytes;
var
  Pedido: Byte;
  U: TUltimo;
begin
  if FFecha > 0 then
    Exit(QuadroConversa(CONVERSA_FECHA, 0, 0));
  U := FUltimo[FQuer];
  Pedido := FQuer;
  if FPorAbrir and FFalou and not Aberta then
  begin
    Pedido := Pedido or CONVERSA_ABRE;
    FAbrimos := True;
  end;
  if not U.Tem then
    Pedido := Pedido or CONVERSA_TUDO;
  Result := QuadroConversa(Pedido, U.Geracao, U.Lugar);
end;

function TMensageiro.Passo(Agora: UInt64): TArray<TBytes>;
begin
  FAgora := Agora;
  Atende;
  if Mandando and (Agora >= FPrazo) then
  begin
    DesisteAgora;           // se ainda não desistiu: o que o rádio tiver do envio não vai mais ao ar
    Envio(evSemResposta);
  end;
  Result := FQuadros;
  FQuadros := nil;
  // com a mensagem no ar, a tela dela está fechada, e o rádio só responde quando ela volta
  if ((FQuer >= 0) or (FFecha > 0)) and (FEnvio <> evNoAr) and
     (Agora >= IfThen(FEspera, FPediu + UInt64(IfThen(FPorAbrir or (FFecha > 0), ABRINDO_MS, RESPOSTA_MS)), FProximo)) then
  begin
    Result := Result + [Pergunta];
    FEspera := True;
    FPediu := Agora;
  end;
  Avalia;
end;

procedure TMensageiro.Avalia;
var
  S: TSituacao;
begin
  if FEnvio = evNoAr then
    FRespondeu := FAgora;
  if FQuer < 0 then
    S := stFechada
  else if FAgora > FRespondeu + MUDO_MS then
    S := stMuda
  else if Aberta then
  begin
    if FEstado and CONVERSA_ALHEIO <> 0 then
      S := stAlheio
    else if FEstado and CONVERSA_CHEGANDO <> 0 then
      S := stChegando
    else if FEmDia then
      S := stAberta
    else
      S := stLendo;
  end
  else if FPorAbrir or (FEstado and CONVERSA_VOLTA <> 0) then
    S := stAbrindo
  else
    S := stFechadaNoRadio;
  Situacao(S);
end;

procedure TMensageiro.Situacao(S: TSituacao);
begin
  if S = FSituacao then
    Exit;
  FSituacao := S;
  if Assigned(OnSituacao) then
    OnSituacao(S);
end;

procedure TMensageiro.Recebe(const Q: TBytes);
begin
  case Chr(Q[1]) of
    'k': ChegouEstado(Q);
    'h': ChegouPedaco(Q);
    'm':
      if Mandando and (Q[2] = FId) then
        case Q[3] of
          ENVIO_ACEITO:
            begin
              if not FDesistiu then
                FPrazo := FAgora + NO_AR_MS;
              if FEstado and CONVERSA_ABERTA <> 0 then
                FEstado := CONVERSA_VOLTA;     // ela fecha para a mensagem ir
              Envio(evNoAr);
            end;
          ENVIO_FOI: Envio(evFoi);
          ENVIO_OCUPADO: Envio(evOcupado);
          ENVIO_PAROU: Envio(evParou);
          ENVIO_TEXTO: Envio(evTexto);
          ENVIO_SEM_INDICATIVO: Envio(evSemIndicativo);
        end;
  end;
end;

procedure TMensageiro.Recomeca;
begin
  FUltimo[FQuer] := Default(TUltimo);
  if Assigned(OnRecomeca) then
    OnRecomeca(FQuer = 1);
end;

procedure TMensageiro.ChegouEstado(const Q: TBytes);
begin
  FEstado := Q[2];
  FFalou := True;
  FEspera := False;
  FRespondeu := FAgora;
  if FFecha > 0 then
  begin
    FProximo := FPediu + ABRINDO_MS;
    if FEstado and CONVERSA_ABERTA = 0 then
    begin
      Dec(FFecha);
      FAbrimos := FFecha > 0;
    end;
  end
  else if FQuer < 0 then
    Exit
  else if not Aberta then
    FProximo := FAgora + UInt64(IfThen(FPorAbrir or (FEstado and CONVERSA_VOLTA <> 0), ABRINDO_MS, FECHADA_MS))
  else
  begin
    FPorAbrir := False;
    FProximo := FAgora + SEM_NOVIDADE_MS;
    if FUltimo[FQuer].Tem and ((FUltimo[FQuer].Geracao <> Q[3]) or (FUltimo[FQuer].Lugar <> Q[4])) then
    begin
      Recomeca;             // apagado no rádio
      FProximo := FAgora;
    end
    else
      FEmDia := True;
  end;
end;

// Os pedaços de um registro vêm em ordem, e só os de texto depois do fim dele não vêm: outro buraco é um que se perdeu.
procedure TMensageiro.ChegouPedaco(const Q: TBytes);
var
  Desloc, K: Integer;
  Acabou: Boolean;
begin
  FEstado := CONVERSA_ABERTA or (Q[2] shr 5 and 1);
  FFalou := True;
  FRespondeu := FAgora;
  Desloc := Q[4];
  if Desloc = 0 then
  begin
    FRegistro := nil;
    SetLength(FRegistro, REGISTRO_TAM);
    FRegistroLugar := Q[2] and 31;
    FRegistroGeracao := Q[3];
    FPedaco := 0;
  end;
  Acabou := False;
  for K := 2 to FPedaco - 1 do
    Acabou := Acabou or (FRegistro[K] = 0);
  if (FRegistro <> nil) and (FRegistroLugar = Q[2] and 31) and (FRegistroGeracao = Q[3]) and
     (Desloc + PEDACO <= REGISTRO_TAM) and ((Desloc = FPedaco) or (Desloc = DEPOIS_DO_TEXTO) and Acabou) then
  begin
    Move(Q[5], FRegistro[Desloc], PEDACO);
    FPedaco := Desloc + PEDACO;
  end
  else
    FRegistro := nil;
  if Q[2] and $80 = 0 then
    Exit;
  FEspera := False;
  FProximo := FAgora;         // o seguinte já, ou este de novo
  if (FRegistro <> nil) and (FQuer >= 0) then
    ChegouRegistro;
  FRegistro := nil;
end;

procedure TMensageiro.ChegouRegistro;
var
  M: TMensagem;
begin
  if not Aberta then
  begin
    FProximo := FAgora + ABRINDO_MS;    // a outra tela, ainda aberta
    Exit;
  end;
  FPorAbrir := False;
  if FUltimo[FQuer].Tem then
  begin
    if (FRegistroGeracao = FUltimo[FQuer].Geracao) and (FRegistroLugar = FUltimo[FQuer].Lugar) then
      Exit;                             // o mesmo outra vez: a resposta a um pedido repetido
    if not ((FRegistroGeracao = FUltimo[FQuer].Geracao) and (FRegistroLugar = FUltimo[FQuer].Lugar + 1) or
            (FRegistroGeracao = Byte(FUltimo[FQuer].Geracao + 1)) and (FRegistroLugar = 1)) then
      Recomeca;
  end;
  Continua(FQuer = 1, FRegistroGeracao, FRegistroLugar);
  M := MensagemDoRegistro(FRegistro, FQuer = 1);
  M.Geracao := FRegistroGeracao;
  M.Lugar := FRegistroLugar;
  if FEmDia then
    M.Hora := Now;
  if Assigned(OnMensagem) then
    OnMensagem(FQuer = 1, M);
end;

end.
