unit Remoto;

{ O controle remoto do BJ-8300 pelo cabo ou pelo Bluetooth (firmware/src/remoto.c), com o rádio funcionando
  normalmente. Antes do primeiro quadro, o ExecutaReligando confere o firmware numa sessão curta do cabo (CaboBJ): o de
  fábrica e o de fora da FAIXA dão EIncompativel. Sem nada de janela: serve ao Tempra Link do Windows e ao do Android.

  O PC manda, a cada ESTADO_MS (com a tela pedida, TELA_MS) e na hora em que algo muda, sempre duas vezes seguidas, o
  quadro de 7 bytes
    '~' 'R' tecla bits 255 255 soma
  com a tecla segura (o código cru da varredura, abaixo, ou 255) e os bits 1 o PTT, 2 a tela e 4 a tela do rádio
  apagada (v164); os dois do meio vão em
  255 (menos bits 0 no fio, que é também o do PTT), e a soma é a dos 6 bytes de antes. Com o remoto ligado pelo cabo,
  o firmware v157 ignora o PTT do fio: o PTT é o do quadro. O rádio segura a tecla no lugar do teclado (o longo de 1 s
  e a repetição das setas saem dele) e, sem quadro por 1 s, solta a tecla e o PTT sozinho.

  A cada quadro ele responde, em 9 bytes, '~' 'r' rem tx rx sinal lado tensão soma (TEstadoRadio) e, com a tela pedida,
  logo depois o retrato dela (v162; na v163 com o lugar do menu): '~' 'S', a versão, o tamanho, o que a tela do rádio lê
  da RAM e da flash, e as somas de Fletcher (o formato no alto do firmware/src/remoto.c). A tela se desenha aqui, com o
  mesmo código do rádio (TelaBJ), e a janela só a recebe quando ela muda. Até a v161 vinha o espelho do LCD, linha a
  linha, que não cabia na saída do rádio e saiu. Enquanto o laço do APRS ou do Morse roda, o rádio responde e não manda
  o retrato (o laço do sinal, que o manda, fica parado).

  Pelo Bluetooth, a resposta e o retrato saem do rádio por uma fila de notificações de 20 B, e a que não cabe se perde:
  os 512 B dela até a v179 nunca levaram um retrato inteiro, e os 736 da v180 levam um só (docs/engenharia-reversa.md,
  seção 37). Com o UmRetratoPorVez, o retrato seguinte só se pede depois de o anterior chegar, e o atrasado só se pede de
  novo quando para de chegar (CHEGANDO_MS); o pedido que o rádio não viu (um quadro mais novo tomou o lugar dele) se
  pede de novo assim que a resposta mostra isso (o Sumiu).

  O ExecutaReligando se reconecta sozinho: o RF do PTT pode derrubar o USB do cabo, que volta como outro aparelho (às
  vezes com outro nome), e a porta aberta antes morre. Depois de falar com o rádio uma vez, a queda fecha o transporte e
  o abre de novo, até o Parar: pelo cabo, na velocidade em que o rádio falava e, sem resposta, nas outras. }

interface

uses
  System.SysUtils, Transporte;

const
  TELA_LARGURA = 160;
  TELA_ALTURA = 128;
  ESTADO_MS = 250;          // de quanto em quanto vai o quadro (e volta o estado)
  TELA_MS = 150;            // com a tela pedida: um retrato a cada quadro, uns 500 B (11 ms a 460800)
  SEM_RETRATO_MS = 1500;    // a tela pedida, as respostas chegando e o retrato não: o laço do APRS ou do Morse, ou um
                            // firmware antes da v162
  RETRATO_ESPERA_MS = 2000; // com o UmRetratoPorVez: o retrato pedido que não chega nesse tempo, e não está chegando, se
                            // pede de novo (27 pacotes a um por evento de 50 ms levam 1,4 s)
  CHEGANDO_MS = 500;        // com o UmRetratoPorVez: o retrato está chegando enquanto os pedaços dele vêm com menos que
                            // isso entre um e outro. Pedido de novo, ele entraria na fila do rádio atrás do que ainda
                            // sai, e a fila cheia estragaria os seguintes: numa ligação de 40 a 70 ms por pacote, mais
                            // de um em cada quatro chegava estragado, e o aviso de que a tela parou piscava (28/11)
  SEM_RETRATO_BLE_MS = 5000; // com o UmRetratoPorVez, o SEM_RETRATO_MS: o APRS, o Morse e o firmware antigo não mandam
                             // retrato nenhum, e a ligação lenta não chega a tanto
  FOLGA_RESPOSTAS = 3;      // com o UmRetratoPorVez: quantas respostas ainda na fila do rádio deixam lugar para o retrato
                            // (736 B da fila menos os 687 do estado e do retrato, a 15 B por resposta, 9 e os 6 de cada
                            // notificação). Na ligação lenta, as dos quadros do vigia e das teclas se juntam enquanto o
                            // retrato sai, e o seguinte, pedido logo, não cabia e chegava estragado
  VIVO_MS = 700;            // com o UmRetratoPorVez, esperando o retrato: o quadro só para o vigia do rádio (1 s),
                            // porque cada resposta entra na fila atrás dele e tira lugar do seguinte (a folga é de 49 B)
  TECLA_MIN_MS = 150;       // o clique mais curto que vai ao rádio: a leitura dele quer a tecla em 3 voltas de 10 ms
  CALADO_MS = 300;          // o SoltaCabo: a ligação calada por esse tempo já entregou o que vinha do remoto
  CALA_ATE_MS = 3000;       // e não se espera mais que isso por ela
  // os códigos crus da varredura do teclado (a tabela 0x01E60357 do firmware)
  TECLA_PF2 = 0;
  TECLA_PF3 = 1;
  TECLA_OK = 2;
  TECLA_CIMA = 3;
  TECLA_BAIXO = 4;
  TECLA_EXIT = 5;
  TECLA_ESTRELA = 9;
  TECLA_ZERO = 13;
  TECLA_CERQUILHA = 17;
  // v207: as duas a mais do KSUN HF123D, que o rádio só ouve com o SYSTEM > KEYPAD nele
  TECLA_AB = 18;
  TECLA_VFO_MR = 19;
  TECLA_NENHUMA = 255;
  // o código de cada algarismo, de 0 a 9
  TECLA_DIGITO: array[0..9] of Byte = (13, 6, 7, 8, 10, 11, 12, 14, 15, 16);
  // os bits do quadro do PC
  BIT_PTT = 1;
  BIT_TELA = 2;
  BIT_APAGA = 4;            // v164: a tela do rádio apagada (uma tecla no rádio a acende pelo tempo da luz)
  // o código do OnTela sem imagem: o retrato não veio (TelaBJ tem os outros)
  TELA_SEM_RETRATO = 100;
  QUEDA_MS = 4000;          // conectado, nada do rádio por esse tempo: a ligação caiu (o roger mais longo tem 3 s).
                            // Com o PTT apertado não: conta a partir de quando ele solta. O rádio pode calar no TX
                            // (até a v165 o início do TX desligava o BLE, 18/11); o PTT segue indo no quadro, e se a
                            // ligação morreu mesmo, o vigia do rádio o solta em 1 s
  MORSE_TEXT_MAX = 37;
  KEYER_SCREEN = $40;
  KEYER_QSK = $10;
  KEYER_REVERSE = $20;
  KEYER_PADDLES = 3;

type
  TEstadoRadio = record
    Valido: Boolean;
    Tecla: Integer;            // a tecla que o rádio segura pelo remoto, -1 nenhuma
    Ptt, Tela: Boolean;        // o que o rádio tem do último quadro
    TX: Integer;               // 0 parado, 1 transmitindo, 2 recusada
    RX: Integer;               // 0 e 1 sintoniza, 2 espera, 3 vigia, 4 recebendo, 5 MO
    Sinal: Integer;            // os segmentos do medidor, 0 a 24 (2 por S até o S9, depois 1 por 10 dB); -1 nenhum
    Microfone: Boolean;        // transmitindo, o Sinal é o nível do microfone
    SinalCru: Byte;            // o byte do sinal como veio (o desenho da tela o usa)
    Letra: Char;               // quem o medidor mede: 'A', 'B' ou 'C' (LetraDe)
    Vista: Integer;            // o WATCH: 0 DUAL, 1 SINGLE, 2 TRIPLE, 3 TRIPLE com a C no lado B
    EvidenciaB: Boolean;       // o lado B em evidência
    Tensao: Integer;           // décimos de volt
    Acordou: Boolean;          // v165: uma tecla do rádio acendeu a tela que o PC pediu apagada
    RemoteKeyer: Boolean;
  end;

  // O que o rádio manda, juntado e separado em estados e retratos da tela.
  TLeitorRemoto = class
  private
    FBuf: TBytes;
  public
    Estado: TEstadoRadio;  // o último que chegou
    Estados: Integer;      // quantos chegaram
    Retrato: TBytes;       // o último que chegou inteiro e com as somas certas
    Retratos: Integer;     // quantos chegaram
    Estragados: Integer;   // retratos com as somas erradas
    Chegando: Boolean;     // o que chegou por último termina num retrato ainda pela metade
    EstadosTela: Integer;  // dos estados, os que respondem a um quadro com o pedido da tela
    EstadosAteTela: Integer;  // o Estados no último deles
    MorseID, MorseStatus: Byte;
    MorseReplies: Integer;
    procedure Recebe(const B: TBytes);
  end;

  // A tela que mudou (160 x 128 em RGB565, o byte baixo primeiro), e o código do desenho (TelaBJ: TELA_BJ_INTEIRA,
  // PARCIAL, FORA ou JANELA); sem imagem (nil), TELA_SEM_RETRATO ou um erro do desenho (negativo). Só vem quando a
  // imagem ou o código mudam: o retrato chega a cada TELA_MS, quase sempre igual ao de antes.
  TProcTela = reference to procedure(Imagem: TBytes; Codigo: Integer);

  TRemoto = class
  private
    FSegura: Integer;     // a tecla apertada na janela, -1 nenhuma
    FUltima: Integer;     // a do último aperto
    FApertos: Integer;    // quantos apertos: um clique mais curto que uma volta do laço não se perde
    FPtt: Boolean;
    FApaga: Boolean;
    FArmado: Boolean;     // o pedido de apagar já chegou ao rádio: o aviso de que acordou vale
    FFalou: Boolean;      // o ExecutaReligando já falou com o rádio: dali em diante, queda é reconexão
    FCaiu: Boolean;       // caiu e ainda não voltou
    FVelocidade: Cardinal;
    FTecladoDoKsun: Boolean;
    FTentativa: Integer;  // as reconexões sem resposta desde a última que falou: escolhe a velocidade da próxima
    FMorseLock: TObject;
    FMorseText: string;
    FMorseBusy, FMorseCancel: Boolean;
    FMorseID: Byte;
    FKeyerState: Integer;
    procedure ConfereFirmware(const T: ITransporte);
    procedure SoltaCabo(const T: ITransporte);
    procedure FinishMorse(const Status: string);
  public
    Parar: Boolean;
    PausaReligaMs: Cardinal;   // entre as tentativas de reconectar (os testes o zeram)
    PausaTelaNoPtt: Boolean;   // o retrato não se pede com o PTT apertado (o celular: menos trabalho no rádio no TX)
    UmRetratoPorVez: Boolean;  // o Bluetooth: o retrato seguinte só se pede depois de o anterior chegar (firmware v180)
    OnRegistro: TProc<string>;
    OnEstado: TProc<TEstadoRadio>;
    OnTela: TProcTela;
    OnQueda: TProc;            // a ligação caiu, e ele tenta de novo
    OnMorse: TProc<string>;
    constructor Create;
    destructor Destroy; override;
    function SendMorse(const Text: string): Boolean;
    procedure StopMorse;
    procedure SetKeyerState(State: Byte);
    // Até o Parar; o rádio que não responde ou para de responder dá ESemRadio ou EFalha. Com Tela, o retrato vem a cada
    // quadro e se desenha, e o OnTela ouve o que mudou.
    procedure Executa(const T: ITransporte; Tela: Boolean);
    // O Executa sobre o transporte que Abre dá, e de novo a cada queda, até o Parar; só a primeira conexão dá erro, e
    // só ela confere o firmware (o de fora da FAIXA dá EIncompativel).
    procedure ExecutaReligando(const Abre: TFunc<ITransporte>; Tela: Boolean);
    // Da thread da janela: a tecla segura até o Solta, e o PTT apertado até o Ptt(False).
    procedure Aperta(Codigo: Byte);
    procedure Solta;
    procedure Ptt(Liga: Boolean);
    // A tela do rádio apagada enquanto o remoto estiver ligado (firmware v164; o de antes ignora o bit).
    procedure Apaga(Liga: Boolean);
    // O pedido de agora: acaba sozinho quando uma tecla do rádio acende a tela (o Acordou, v165).
    property Apagando: Boolean read FApaga;
    // A do cabo em que o rádio respondeu da última vez (Transporte.BAUDS_CABO); 0 no Bluetooth ou antes de responder.
    property Velocidade: Cardinal read FVelocidade;
    // O SYSTEM > KEYPAD do rádio, pela última tela que veio (v207): com o do KSUN HF123D, o teclado tem mais duas teclas.
    // Muda antes do OnTela da tela que o trouxe.
    property TecladoDoKsun: Boolean read FTecladoDoKsun;
  end;

function QuadroRemoto(Tecla, Bits: Byte; KeyerState: Byte = 0): TBytes;
function MorseTextValid(const Text: string): Boolean;
function EstadoDe(const B: TBytes; I: Integer; out E: TEstadoRadio): Boolean;
function RetratoDe(const B: TBytes; I: Integer; out Fim: Integer): Integer;
function LetraDe(Vista: Integer; EvidenciaB, DuplaNoOutro, Rodizio: Boolean): Char;
function TextoSinal(Sinal: Integer): string;
// O aviso por cima da tela, pelo código do OnTela: o que dela não vem do rádio, ou por que ela parou ('' nada).
function AvisoDaTela(Codigo: Integer): string;

const
  // o RetratoDe
  R_OK = 0;
  R_FALTA = 1;    // ainda não chegou inteiro
  R_ERRADO = 2;

implementation

uses
  System.Classes, System.Math, System.SyncObjs, Idioma, TelaBJ, CaboBJ;

// Os dois do meio em 0xFF, que o firmware não lê: o PTT do BJ é o fio do RX da serial, e cada bit 0 o aperta.
function QuadroRemoto(Tecla, Bits, KeyerState: Byte): TBytes;
var
  K: Integer;
begin
  Result := TBytes.Create(Ord('~'), Ord('R'), Tecla, Bits, $FF, $FF, 0);
  if KeyerState and KEYER_SCREEN <> 0 then
  begin
    Result[4] := Ord('K');
    Result[5] := KeyerState;
  end;
  for K := 0 to 5 do
    Result[6] := Byte(Result[6] + Result[K]);
end;

function MorseTextValid(const Text: string): Boolean;
const
  Allowed = ' ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!"$&' + #39 + '()+,-./:;=?@';
var
  Ch: Char;
begin
  if (Length(Text) > MORSE_TEXT_MAX) or (Trim(Text) = '') then
    Exit(False);
  for Ch in Text do
    if Pos(Ch, Allowed) = 0 then
      Exit(False);
  Result := True;
end;

function MorseFrame(ID, Offset: Byte; const Text: string): TBytes;
var
  Sum, K: Integer;
begin
  SetLength(Result, 20);
  Result[0] := Ord('~');
  Result[1] := Ord('M');
  Result[2] := ID;
  Result[3] := Offset;
  Result[4] := Length(Text);
  for K := 1 to Length(Text) do
    Result[4 + K] := Ord(Text[K]);
  Sum := 0;
  for K := 0 to 18 do
    Inc(Sum, Result[K]);
  Result[19] := Byte(Sum and $FF);
end;

// O estado de 9 bytes que começa em I, se a soma confere e os valores cabem no que o firmware manda.
function EstadoDe(const B: TBytes; I: Integer; out E: TEstadoRadio): Boolean;
var
  K: Integer;
  S: Byte;
begin
  E := Default(TEstadoRadio);
  if (I + 9 > Length(B)) or (B[I] <> Ord('~')) or (B[I + 1] <> Ord('r')) then
    Exit(False);
  S := 0;
  for K := 0 to 7 do
    S := Byte(S + B[I + K]);
  // os que só podem ser poucos valores: um embaralhado que passou pela soma ainda cai aqui (o bit 7 do rem e o 5 do
  // lado vinham da perda do espelho, até a v161; desde a v165 o bit 7 do rem é o Acordou)
  if (S <> B[I + 8]) or (B[I + 2] and 31 > 18) or (B[I + 3] > 2) or (B[I + 4] > 5) or (B[I + 6] and $40 <> 0) or
     (B[I + 6] and 24 = 16) or ((B[I + 5] and $7F > 24) and (B[I + 5] <> 255)) then
    Exit(False);
  E.Tecla := B[I + 2] and 31 - 1;
  E.Ptt := B[I + 2] and 32 <> 0;
  E.Tela := B[I + 2] and 64 <> 0;
  E.Acordou := B[I + 2] and 128 <> 0;
  E.RemoteKeyer := B[I + 6] and $80 <> 0;
  E.TX := B[I + 3];
  E.RX := B[I + 4];
  E.SinalCru := B[I + 5];
  if B[I + 5] = 255 then
    E.Sinal := -1
  else
  begin
    E.Sinal := B[I + 5] and $7F;
    E.Microfone := B[I + 5] and $80 <> 0;
  end;
  // o lado em bits crus (v159): 1:0 a vista, 2 a evidência no B, 3 a dupla escuta parada no outro, 4 o rodízio com a
  // terceira no lugar dele (só com a dupla escuta no outro)
  E.Vista := B[I + 6] and 3;
  E.EvidenciaB := B[I + 6] and 4 <> 0;
  E.Letra := LetraDe(E.Vista, E.EvidenciaB, B[I + 6] and 8 <> 0, B[I + 6] and 16 <> 0);
  E.Tensao := B[I + 7] * 444 div 1000;
  E.Valido := True;
  Result := True;
end;

// O retrato que começa em I ('~' 'S', a versão e o tamanho do que vem, o byte baixo primeiro, e as duas somas de
// Fletcher do '~' ao fim): R_OK com o Fim depois dele, R_FALTA ou R_ERRADO.
function RetratoDe(const B: TBytes; I: Integer; out Fim: Integer): Integer;
var
  N, K: Integer;
  S1, S2: Byte;
begin
  if I + 5 > Length(B) then
    Exit(R_FALTA);
  if (B[I] <> Ord('~')) or (B[I + 1] <> Ord('S')) then
    Exit(R_ERRADO);
  N := B[I + 3] or B[I + 4] shl 8;
  if (N < 32) or (N > 2048) then
    Exit(R_ERRADO);
  Fim := I + 5 + N + 2;
  if Fim > Length(B) then
    Exit(R_FALTA);
  S1 := 0;
  S2 := 0;
  for K := I to Fim - 3 do
  begin
    S1 := Byte(S1 + B[K]);
    S2 := Byte(S2 + S1);
  end;
  if (S1 <> B[Fim - 2]) or (S2 <> B[Fim - 1]) then
    Exit(R_ERRADO);
  Result := R_OK;
end;

// Quem o medidor mede, como a tela B do rádio (o lado do medidor de fábrica, 0x01E452D0): com o rodízio, a terceira
// (a C, ou o B na vista 3, que põe a C no lado B); senão o lado em evidência, ou o outro com a dupla escuta parada nele:
// o A, ou o B (a C na vista 3). Até a v158 o firmware mandava a letra pronta.
function LetraDe(Vista: Integer; EvidenciaB, DuplaNoOutro, Rodizio: Boolean): Char;
begin
  if Rodizio then
  begin
    if Vista = 3 then
      Result := 'B'
    else
      Result := 'C';
  end
  else if EvidenciaB = DuplaNoOutro then
    Result := 'A'
  else if Vista = 3 then
    Result := 'C'
  else
    Result := 'B';
end;

// Os segmentos do medidor em S: 2 por S do S1 ao S9, e 1 por 10 dB acima.
function TextoSinal(Sinal: Integer): string;
begin
  if Sinal <= 0 then
    Result := 'S0'
  else if Sinal <= 18 then
    Result := 'S' + IntToStr((Sinal + 1) div 2)
  else
    Result := Format('S9+%d', [(Sinal - 18) * 10]);
end;

function AvisoDaTela(Codigo: Integer): string;
begin
  case Codigo of
    TELA_BJ_PARCIAL:
      Result := Tr('Parte desta tela só aparece no rádio (o espectro, ou o APRS e o Morse por baixo da caixa).',
                   'Part of this screen only shows on the radio (the spectrum, or APRS and Morse under the box).');
    TELA_BJ_FORA:
      Result := Tr('A tela do APRS e do Morse só aparece no rádio.', 'The APRS and Morse screen only shows on the radio.');
    TELA_SEM_RETRATO:
      Result := Tr('A tela parou de vir: o rádio está no APRS ou no Morse, ou o firmware é anterior à v162.',
                   'The screen stopped coming: the radio is in APRS or Morse, or the firmware is older than v162.');
    TELA_BJ_ERRO_VERSAO, TELA_BJ_ERRO_TAMANHO:
      Result := Tr('A tela do rádio é de outra versão: atualize o Tempra Link e o firmware do rádio.',
                   'The radio''s screen is from another version: update Tempra Link and the radio''s firmware.');
  else
    Result := '';
  end;
end;

{ TLeitorRemoto }

procedure TLeitorRemoto.Recebe(const B: TBytes);
var
  I, Fim: Integer;
  E: TEstadoRadio;
begin
  FBuf := FBuf + B;
  Chegando := False;
  I := 0;
  while I < Length(FBuf) do
    if FBuf[I] <> Ord('~') then
      Inc(I)
    else if I + 2 > Length(FBuf) then
      Break
    else if FBuf[I + 1] = Ord('S') then
      case RetratoDe(FBuf, I, Fim) of
        R_OK:
          begin
            Retrato := Copy(FBuf, I, Fim - I);
            Inc(Retratos);
            I := Fim;
          end;
        R_FALTA:
          begin
            Chegando := True;
            Break;
          end;
      else
        // um '~' 'S' do ruído, ou um retrato estragado: o que vem depois dele se lê de novo
        Inc(Estragados);
        Inc(I);
      end
    else if FBuf[I + 1] = Ord('m') then
    begin
      if I + 5 > Length(FBuf) then
        Break;
      if (((FBuf[I] + FBuf[I + 1] + FBuf[I + 2] + FBuf[I + 3]) and $FF) = FBuf[I + 4]) and
         (FBuf[I + 3] >= 1) and (FBuf[I + 3] <= 5) then
      begin
        MorseID := FBuf[I + 2];
        MorseStatus := FBuf[I + 3];
        Inc(MorseReplies);
        Inc(I, 5);
      end
      else
        Inc(I);
    end
    else if I + 9 > Length(FBuf) then
      Break
    else if EstadoDe(FBuf, I, E) then
    begin
      Estado := E;
      Inc(Estados);
      if E.Tela then
      begin
        Inc(EstadosTela);
        EstadosAteTela := Estados;
      end;
      Inc(I, 9);
    end
    else
      Inc(I);
  // o que pode ser o começo de algo fica; um buffer que só cresce (nada conferiu) se corta
  Delete(FBuf, 0, I);
  if Length(FBuf) > 8192 then
    FBuf := nil;
end;

{ TRemoto }

constructor TRemoto.Create;
begin
  inherited;
  FMorseLock := TObject.Create;
  FSegura := -1;
  PausaReligaMs := 1000;
end;

destructor TRemoto.Destroy;
begin
  FMorseLock.Free;
  inherited;
end;

function TRemoto.SendMorse(const Text: string): Boolean;
begin
  TMonitor.Enter(FMorseLock);
  try
    Result := not Parar and not FMorseBusy and not FPtt and MorseTextValid(Text);
    if Result then
    begin
      FMorseText := Text;
      FMorseCancel := False;
      FMorseBusy := True;
    end;
  finally
    TMonitor.Exit(FMorseLock);
  end;
end;

procedure TRemoto.StopMorse;
begin
  TMonitor.Enter(FMorseLock);
  try
    if FMorseBusy then
      FMorseCancel := True;
  finally
    TMonitor.Exit(FMorseLock);
  end;
end;

procedure TRemoto.FinishMorse(const Status: string);
var
  WasBusy: Boolean;
begin
  TMonitor.Enter(FMorseLock);
  try
    WasBusy := FMorseBusy;
    FMorseBusy := False;
    FMorseCancel := False;
    FMorseText := '';
  finally
    TMonitor.Exit(FMorseLock);
  end;
  if WasBusy and Assigned(OnMorse) then
    OnMorse(Status);
end;

procedure TRemoto.Aperta(Codigo: Byte);
begin
  FUltima := Codigo;
  FSegura := Codigo;
  TInterlocked.Increment(FApertos);
end;

procedure TRemoto.Solta;
begin
  FSegura := -1;
end;

procedure TRemoto.Ptt(Liga: Boolean);
begin
  FPtt := Liga;
end;

procedure TRemoto.SetKeyerState(State: Byte);
begin
  TInterlocked.Exchange(FKeyerState, State);
end;

procedure TRemoto.Apaga(Liga: Boolean);
begin
  FArmado := False;
  FApaga := Liga;
end;

// A sessão curta do cabo, só para ver o firmware (o CaboBJ confere a versão na entrada); depois do 'E', o rádio só fecha
// a sessão no silêncio, e o primeiro quadro espera.
procedure TRemoto.ConfereFirmware(const T: ITransporte);
var
  C: TCaboBJ;
begin
  C := TCaboBJ.Create;
  try
    C.Sessao(T, procedure begin end);
  finally
    C.Free;
  end;
  T.Dorme(SESSAO_FECHA_MS);
end;

{ Pelo Bluetooth, o rádio ignora o cabo depois de qualquer escrita, até o fim de uma sessão ou a partida (o b[0x153A0],
  docs/engenharia-reversa.md, seção 37): depois do remoto, que não abre sessão, o cabo só voltava desligando e ligando o
  rádio (28/11). No fim do remoto, então, uma sessão curta, a do ConfereFirmware. Antes, o que ainda vem do rádio (a
  resposta ao último quadro, ou o resto de um retrato) se joga fora até a ligação calar: a sessão o leria como a
  resposta dela. Se ela não dá certo, o Registro diz o que fazer. }
procedure TRemoto.SoltaCabo(const T: ITransporte);
var
  Calou, Ate: UInt64;
begin
  try
    Calou := T.Agora;
    Ate := Calou + CALA_ATE_MS;
    while (T.Agora < Calou + CALADO_MS) and (T.Agora < Ate) do
      if T.Le <> nil then
        Calou := T.Agora;
    ConfereFirmware(T);
  except
    on E: Exception do
      if Assigned(OnRegistro) then
        OnRegistro(Format(Tr('O rádio pode ter ficado sem ouvir o cabo (%s). Antes de usar o cabo, desligue e ligue o ' +
                             'rádio.',
                             'The radio may have stopped listening to the cable (%s). Before using the cable, turn ' +
                             'the radio off and on.'), [E.Message]));
  end;
end;

procedure TRemoto.ExecutaReligando(const Abre: TFunc<ITransporte>; Tela: Boolean);
var
  T: ITransporte;
  Ate: UInt64;
  K: Integer;
begin
  FFalou := False;
  FCaiu := False;
  while not Parar do
  begin
    try
      T := Abre();
      if not FFalou then
        ConfereFirmware(T)
      else if FVelocidade > 0 then
      begin
        // a porta reaberta parte a 460800: primeiro a velocidade em que o rádio falava, depois as outras do cabo, uma
        // por tentativa (o CABLE SPEED trocado pelo remoto, V4.3T, reinicia o rádio na nova)
        K := High(BAUDS_CABO);
        while (K > 0) and (BAUDS_CABO[K] <> FVelocidade) do
          Dec(K);
        T.Velocidade(BAUDS_CABO[(K + FTentativa) mod Length(BAUDS_CABO)]);
        Inc(FTentativa);
      end;
      Executa(T, Tela);
      if T.Velocidade = 0 then     // o Bluetooth
        SoltaCabo(T);
    except
      on E: Exception do
      begin
        T := nil;                  // fecha a porta: a do USB que caiu não serve mais
        if Parar then
          Exit;
        if not FFalou then
          raise;
        if not FCaiu then
        begin
          FCaiu := True;
          if Assigned(OnRegistro) then
            OnRegistro(Format(Tr('A ligação com o rádio caiu (%s). Reconectando...',
                                 'The link to the radio dropped (%s). Reconnecting...'), [E.Message]));
          if Assigned(OnQueda) then
            OnQueda;
        end;
        Ate := TThread.GetTickCount64 + PausaReligaMs;
        while not Parar and (TThread.GetTickCount64 < Ate) do
          TThread.Sleep(20);
      end;
    end;
    T := nil;
  end;
end;

procedure TRemoto.Executa(const T: ITransporte; Tela: Boolean);
var
  Leitor: TLeitorRemoto;
  Agora, Inicio, Chegou, Proximo, UltimoRetrato, TeclaDesde, UltimoPtt, Pedido, Escreveu: UInt64;
  Estados, Retratos, Tecla, Enviado, Apertos, Ativa, Codigo, Mostrado, Escritos, Perdidas: Integer;
  TelaAntes, AlvoPedido: Integer;
  SemRetrato, PedeTela, Esperando, Cheia, Atendido, Sumiu, Keying: Boolean;
  Quer, Bits, KeyerState: Byte;
  B, Imagem, Mostrada: TBytes;
  MorseDeadline: UInt64;
  MorseActive, CancelSent: Boolean;
  SeenMorseReplies: Integer;

  procedure MorseStep;
  var
    Text, Chunk: string;
    Offset, Flag: Integer;
    Cancel: Boolean;
  begin
    TMonitor.Enter(FMorseLock);
    try
      Text := FMorseText;
      FMorseText := '';
      Cancel := FMorseCancel;
    finally
      TMonitor.Exit(FMorseLock);
    end;
    if Text <> '' then
    begin
      if Cancel then
        FinishMorse('Morse transmission cancelled.')
      else if T.Velocidade <> 0 then
        FinishMorse('Morse TX requires a Bluetooth connection.')
      else
      begin
        FMorseID := Byte((Integer(FMorseID) + 1) and $FF);
        SeenMorseReplies := Leitor.MorseReplies;
        MorseActive := True;
        CancelSent := False;
        Offset := 0;
        while (Offset < Length(Text)) and not Parar do
        begin
          Chunk := Copy(Text, Offset + 1, 14);
          Flag := Offset;
          if Offset + Length(Chunk) = Length(Text) then
            Flag := Flag or $80;
          T.Escreve(MorseFrame(FMorseID, Byte(Flag), Chunk));
          Inc(Offset, Length(Chunk));
        end;
        MorseDeadline := T.Agora + 4500;
      end;
    end;
    if not MorseActive then
      Exit;
    if Cancel and not CancelSent then
    begin
      T.Escreve(MorseFrame(FMorseID, $FF, ''));
      CancelSent := True;
      MorseDeadline := T.Agora + 4500;
    end;
    if (Leitor.MorseReplies <> SeenMorseReplies) and (Leitor.MorseID = FMorseID) then
    begin
      SeenMorseReplies := Leitor.MorseReplies;
      case Leitor.MorseStatus of
        1: if not CancelSent then
             MorseDeadline := T.Agora + 300000;
        2: FinishMorse('Morse message transmitted.');
        3: FinishMorse('Radio busy. Return to the main radio screen, release PTT and try again.');
        4: FinishMorse('Morse transmission stopped or was refused by the radio.');
        5: FinishMorse('The radio rejected the Morse text.');
      end;
      MorseActive := Leitor.MorseStatus = 1;
    end
    else if T.Agora >= MorseDeadline then
    begin
      if not CancelSent then
        T.Escreve(MorseFrame(FMorseID, $FF, ''));
      FinishMorse('No Morse TX confirmation. Check the Bluetooth connection and radio firmware.');
      MorseActive := False;
    end;
  end;
begin
  Leitor := TLeitorRemoto.Create;
  MorseActive := False;
  CancelSent := False;
  MorseDeadline := 0;
  SeenMorseReplies := 0;
  try
    T.LimpaEntrada;
    Inicio := T.Agora;
    Chegou := Inicio;
    Proximo := Inicio;
    Escreveu := Inicio;
    Escritos := 0;         // os quadros escritos: cada um tem uma resposta (com o UmRetratoPorVez)
    Perdidas := 0;         // as respostas que não vieram
    AlvoPedido := 0;       // com o UmRetratoPorVez: o Escritos do pedido do retrato
    TelaAntes := 0;        // o EstadosTela do leitor quando ele saiu
    Atendido := False;     // a resposta a ele (com o bit da tela) chegou
    UltimoRetrato := Inicio;
    UltimoPtt := 0;
    Esperando := False;    // com o UmRetratoPorVez: o retrato pedido (no Pedido) ainda não chegou
    Pedido := 0;
    SemRetrato := False;
    Estados := 0;
    Retratos := 0;
    Enviado := -1;
    Apertos := FApertos;
    Ativa := -1;
    TeclaDesde := 0;
    Mostrado := TELA_SEM_RETRATO;   // nada mostrado ainda: o primeiro retrato vai
    Mostrada := nil;
    while not Parar do
    begin
      Agora := T.Agora;
      // a tecla: cada aperto vai ao rádio por pelo menos TECLA_MIN_MS, mesmo num clique mais curto
      if FApertos <> Apertos then
      begin
        Apertos := FApertos;
        Ativa := FUltima;
        TeclaDesde := Agora;
      end
      else if (Ativa >= 0) and (FSegura <> Ativa) and (Agora >= TeclaDesde + TECLA_MIN_MS) then
        Ativa := -1;
      Tecla := IfThen(Ativa < 0, TECLA_NENHUMA, Ativa);
      KeyerState := 0;
      if T.Velocidade = 0 then
        KeyerState := Byte(TInterlocked.CompareExchange(FKeyerState, 0, 0));
      Keying := KeyerState and KEYER_PADDLES <> 0;
      if FPtt or Keying then
        UltimoPtt := Agora;
      PedeTela := Tela and not MorseActive and not Keying and not (FPtt and PausaTelaNoPtt);
      if not PedeTela then
        UltimoRetrato := Agora;   // sem pedir, o retrato não falta
      Quer := IfThen(FPtt, BIT_PTT, 0) or IfThen(PedeTela, BIT_TELA, 0) or IfThen(FApaga, BIT_APAGA, 0);
      // a fila do rádio sem lugar para o retrato: mais que FOLGA_RESPOSTAS respostas ainda nela. Nem todo quadro tem
      // resposta: o rádio guarda só o mais novo até a volta do laço das teclas (o REM do remoto_cabo), e a fila cheia
      // perde. A resposta com o bit da tela acerta a conta de tudo o que foi escrito até o pedido, e o que não chega nem
      // sai por CHEGANDO_MS acerta o resto
      Cheia := False;
      Sumiu := False;
      if UmRetratoPorVez then
      begin
        if Esperando and not Atendido and (Leitor.EstadosTela > TelaAntes) then
        begin
          Atendido := True;
          Perdidas := AlvoPedido - Leitor.EstadosAteTela;
        end;
        if (Agora >= Chegou + CHEGANDO_MS) and (Agora >= Escreveu + CHEGANDO_MS) then
          Perdidas := Escritos - Leitor.Estados;
        Cheia := PedeTela and (Escritos - Leitor.Estados - Perdidas > FOLGA_RESPOSTAS);
        // o pedido que sumiu: um quadro sem a tela (o de soltar a tecla) chegou antes de o rádio o atender e tomou o
        // lugar dele, e a resposta que fecha a conta do pedido veio sem o bit da tela. Ele se pede de novo na hora, e
        // não depois do RETRATO_ESPERA_MS (com o rádio ocupado com a tecla, a tela nova demorava uns 2 s, 28/11)
        Sumiu := Esperando and PedeTela and not Atendido and not Cheia and not Leitor.Chegando and
                 (Leitor.Estados + Perdidas >= AlvoPedido);
      end;
      // com ela cheia, o quadro não vai só porque deu a hora: vai a tecla que mudou, e o do vigia
      if (Tecla or Quer shl 8 or KeyerState shl 16 <> Enviado) or Sumiu or
         ((Agora >= Proximo) and not (Cheia and (Agora < Escreveu + VIVO_MS))) then
      begin
        // um retrato por vez: enquanto o pedido não chega, o quadro vai sem ele (e não sai só por isso: um quadro logo
        // atrás do pedido tomaria o lugar dele no rádio), e o que passa do tempo mas ainda está chegando não se pede de
        // novo
        Bits := Quer;
        if Cheia or (Esperando and not Sumiu and ((Agora < Pedido + RETRATO_ESPERA_MS) or
                                                  (Leitor.Chegando and (Agora < Chegou + CHEGANDO_MS)))) then
          Bits := Bits and not BIT_TELA
        else if UmRetratoPorVez and (Bits and BIT_TELA <> 0) then
        begin
          Esperando := True;
          Pedido := Agora;
          Atendido := False;
          TelaAntes := Leitor.EstadosTela;
          AlvoPedido := Escritos + 1;
        end;
        // duas vezes: um resto de quadro perdido no buffer do rádio não estraga o seguinte (o rádio usa o mais novo)
        T.Escreve(QuadroRemoto(Tecla, Bits, KeyerState) + QuadroRemoto(Tecla, Bits, KeyerState));
        Inc(Escritos);
        Escreveu := Agora;
        Enviado := Tecla or Quer shl 8 or KeyerState shl 16;
        if Keying then
          Proximo := Agora + ESTADO_MS
        else if Esperando then
          Proximo := Agora + VIVO_MS
        else
          Proximo := Agora + UInt64(IfThen(Bits and BIT_TELA <> 0, TELA_MS, ESTADO_MS));
      end;
      B := T.Le;
      if B <> nil then
      begin
        Chegou := Agora;
        Leitor.Recebe(B);
      end;
      if Leitor.Estados > 0 then
        MorseStep;
      if Leitor.Estados > Estados then
      begin
        if Estados = 0 then
        begin
          FVelocidade := T.Velocidade;
          FTentativa := 0;
          if Assigned(OnRegistro) then
            if FCaiu then
              OnRegistro(Tr('Controle remoto reconectado.', 'Remote control reconnected.'))
            else
              OnRegistro(Tr('Controle remoto conectado.', 'Remote control connected.'));
        end;
        FFalou := True;
        FCaiu := False;
        Estados := Leitor.Estados;
        // v165: uma tecla do rádio acendeu a tela que se pediu apagada: o pedido acaba, e a janela a mostra acesa. Só
        // depois de uma resposta sem o aviso: uma que já vinha no caminho, de antes do pedido, não conta
        if FApaga then
          if not Leitor.Estado.Acordou then
            FArmado := True
          else if FArmado then
            FApaga := False;
        if Assigned(OnEstado) then
          OnEstado(Leitor.Estado);
      end;
      // o retrato, desenhado com o sinal da resposta que veio antes dele (a do mesmo quadro)
      if Leitor.Retratos > Retratos then
      begin
        Retratos := Leitor.Retratos;
        UltimoRetrato := Agora;
        SemRetrato := False;
        if Esperando then
        begin
          // chegou: o seguinte se pede já, mas não antes de TELA_MS do último (o rádio que responde na hora, como a
          // demonstração do celular)
          Esperando := False;
          Proximo := Max(Agora, Pedido + TELA_MS);
        end;
        Imagem := nil;
        Codigo := DesenhaRetrato(Leitor.Retrato, Leitor.Estado.SinalCru, Imagem);
        if Codigo >= 0 then
          FTecladoDoKsun := TelaBJ.TecladoDoKsun;
        // só o que mudou vai à janela, que assim só repinta quando a tela do rádio muda
        if (Codigo <> Mostrado) or (Length(Imagem) <> Length(Mostrada)) or
           not CompareMem(Pointer(Imagem), Pointer(Mostrada), Length(Imagem)) then
        begin
          Mostrado := Codigo;
          Mostrada := Imagem;
          if Assigned(OnTela) then
            OnTela(Imagem, Codigo);
        end;
      end
      else if Tela and (Estados > 0) and not SemRetrato and
              not (Leitor.Chegando and (Agora < Chegou + CHEGANDO_MS)) and
              (Agora >= UltimoRetrato + UInt64(IfThen(UmRetratoPorVez, SEM_RETRATO_BLE_MS, SEM_RETRATO_MS))) then
      begin
        SemRetrato := True;
        Mostrado := TELA_SEM_RETRATO;
        if Assigned(OnTela) then
          OnTela(nil, TELA_SEM_RETRATO);
      end;
      if (Estados = 0) and (Agora > Inicio + 3000) then
        raise ESemRadio.Create(Tr('O rádio não respondeu ao controle remoto. Confira se ele está ligado normalmente ' +
                                  '(fora do modo de gravação), com o cabo bem encaixado.',
                                  'The radio did not answer the remote control. Check that it is on normally (not in ' +
                                  'programming mode), with the cable firmly plugged in.'));
      if (Estados > 0) and not FPtt and not Keying and (Agora > Max(Chegou, UltimoPtt) + QUEDA_MS) then
        raise EFalha.CreateFmt(Tr('nada chegou do rádio em %d s', 'nothing came from the radio in %d s'),
                               [QUEDA_MS div 1000]);
    end;
    // a tecla e o PTT soltos e a tela desligada, com tempo para os bytes saírem antes de a porta fechar
    if MorseActive then
      T.Escreve(MorseFrame(FMorseID, $FF, ''));
    T.Escreve(QuadroRemoto(TECLA_NENHUMA, 0) + QuadroRemoto(TECLA_NENHUMA, 0));
    T.Dorme(50);
  finally
    FinishMorse('Bluetooth connection closed before Morse TX was confirmed.');
    // para quem lê o Registro depois de um teste (a tela pelo Bluetooth, v180): quantas vieram, e quantas estragadas
    if Tela and (Leitor.Estados > 0) and Assigned(OnRegistro) then
      OnRegistro(Format(Tr('Tela do rádio nesta ligação: %d chegaram inteiras, %d estragadas.',
                           'Radio screen on this link: %d arrived whole, %d corrupted.'),
                        [Leitor.Retratos, Leitor.Estragados]));
    Leitor.Free;
  end;
end;

end.
