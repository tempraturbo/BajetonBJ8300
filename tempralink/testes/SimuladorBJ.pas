unit SimuladorBJ;

{ O BJ-8300 simulado do lado do cabo, como o tratador de fábrica e o gancho_cabo funcionam (docs/engenharia-reversa.md,
  seção 4): o magic, o 'F', a cifra, o 'R' que dispara com 4 bytes e o 'W' com 68, o 'E', e o estendido do TEMPRA
  (no firmware de fábrica, o estendido volta com o tamanho que chegou e mais bytes). O relógio é de mentira: cada
  leitura sem nada para ler anda 20 ms. A memória é a do chip de dados (1 MB), e o 0x9000 sai dela como do resto.
  A gravação de fábrica é a do tratador (0x01E43A68): o bloco que começa um setor de 4 KB o apaga, e o resto vai por
  cima, como a flash grava (só zera bits). Os blocos que o rádio guarda na RAM (o 0x8000, o 0x9000 e os do rádio de
  AM, FM e SSB, 0xB000, 0xB040 e 0xB080) se gravam inteiros; o 0xB080 só usa 25 bytes, e a leitura dele traz no resto o
  que sobrou no buffer do cabo (0x01E43A84).
  Fora da sessão, os quadros do controle remoto (v162, firmware/src/remoto.c): cada '~' 'R' com a soma certa vira o
  estado de 9 bytes e, com a tela pedida, o Retrato logo depois (o que se puser nele: os testes usam os da prévia,
  testes\retrato-*.bin). Com o Laco (o APRS ou o Morse no rádio), o estado vem e o retrato não. EstragaRetrato
  estraga um byte do próximo.
  Com a FilaBle, o rádio fala pelo Bluetooth: o que ele manda vai em notificações de até 20 B (cada resposta do firmware
  em pedaços, como o remoto_retrato as manda) por uma fila desse tamanho, cada uma ocupando nela 6 B a mais, e a que não
  cabe se perde (o envio do firmware, 0x01E4E884); a cada IntervaloBle ms saem até PorEventoBle. Com o VoltaBle, o
  quadro do remoto não se atende na hora: fica guardado, o mais novo no lugar do que o rádio ainda não atendeu (o REM
  do remoto_cabo, firmware/src/remoto.c), até a volta seguinte do laço das teclas, e a tecla nova para o laço por
  OcupaTecla ms. A sessão que para no meio fecha 2 s depois do último byte; antes da cifra, o rádio não responde ao que
  não espera, e um 'E' de sobra depois do fim não faz nada (medido no emulador do firmware, 30/12). O NaVolta e o NaIda
  perdem, cortam ou repetem o que passa por eles.
  As mensagens de Morse e de APRS (V4.8T, Mensagens.pas): a tela MESSAGES abre AbreMs depois do pedido, o histórico
  são setores de 31 registros, de que ficam os dois últimos, e um envio vai ao ar por TxMs, com a tela fechada, e
  entra no histórico. Com o Conversa, o rádio da demonstração confirma e responde ao que se manda. }

interface

uses
  System.SysUtils, System.Generics.Collections, Transporte;

const
  FILA_BLE_V179 = 512;   // a fila do BLE do firmware até a v179 (947 B - 188 de controle - o MTU 247)
  FILA_BLE = 736;        // desde a v180 (o MTU 23)

type
  TRadioBJSimulado = class(TInterfacedObject, ITransporte, IReabre)
  private
    FRelogio: UInt64;
    FEntrada, FSaida: TBytes;
    FBuffer: TBytes;   // o buffer de 64 B do cabo no rádio (0x14E02): o último bloco lido ou gravado
    FEstado: Integer;  // 0 esperando o magic, 1 o 'F', 2 a cifra, 3 na sessão
    FUltimoByte: UInt64;     // quando chegou o último, para o silêncio que fecha a sessão
    FFila: TQueue<TBytes>;   // as notificações na fila do BLE, e o que elas ocupam nela
    FOcupada: Integer;
    FEvento: UInt64;         // o próximo evento da ligação BLE
    FGuardado: TBytes;       // com o VoltaBle, o quadro do remoto que o laço ainda não atendeu
    FVolta: UInt64;          // a próxima volta do laço das teclas
    FGeracao: array[Boolean] of Byte;   // a do primeiro setor do Historico
    FAbreEm: UInt64;         // quando a MESSAGES pedida abre (0, nenhuma)
    FEnvio: TBytes;          // o envio, do primeiro pedaço ao fim da transmissão
    FEnvioId: Byte;
    FEnvioAprs, FEnvioVolta: Boolean;
    FEnvioDesde, FEnvioFim: UInt64;     // desde quando está pronto, e quando sai do ar (0, ainda não foi)
    FNumero: Integer;        // o da última mensagem de APRS
    FResponde: array[0..1] of UInt64;   // com o Conversa: quando chegam a confirmação e a resposta
    FRespondePara: string;
    procedure GravaFabrica(Endereco: Cardinal; const Dados: TBytes);
    procedure FechaNoSilencio;
    procedure Processa;
    procedure Manda(const B: TBytes);
    procedure Remoto;
    procedure Atende(const Q: TBytes);
    procedure MandaComSoma(const B: TBytes);
    procedure PedidoDaConversa(const Q: TBytes);
    procedure PedacoDoEnvio(const Q: TBytes);
    procedure AndaMensagens;
  public
    Memoria: TBytes;              // o chip de dados, 1 MB
    Fabrica: Boolean;             // o firmware de fábrica: sem o estendido
    Versao: string;               // a que o TEMPRA responde no VERSAO_CABO (v170; vazia nos de antes, que leem o chip)
    GravaFora: Boolean;           // um TEMPRA que grava pelo estendido em qualquer lugar (o logo)
    Limite: Cardinal;             // até onde o estendido grava (um firmware antigo grava menos)
    Extra: Boolean;               // v190: grava também o setor dos ajustes novos (0xDC000)
    V192: Boolean;                // v192: e os das melodias 2 e 3 e dos sons (0xDD000 a 0xF0FFF)
    Lixo: Boolean;                // chegou byte fora do protocolo
    Sessoes, Lidos: Integer;
    Gravados: TList<Cardinal>;    // os endereços dos blocos gravados, na ordem
    Mudo: Boolean;                // desligado: não responde nada
    Serial: Cardinal;             // a velocidade da serial do rádio (Transporte.BAUDS_CABO: 460800 da v160 em diante)
    Porta: Cardinal;              // a da porta do PC; diferentes, o que chega vira ruído e nada volta
    Ruido: Integer;
    // o controle remoto
    RemTecla, RemBits: Integer;   // o último quadro do PC (-1 nenhum)
    Acorda: Boolean;              // v165: uma tecla do rádio acendeu a tela (o ACORDADO); o pedido novo de apagar o zera
    ToqueDesde, UltimoToque: UInt64;  // quando a tecla segura mudou, e quanto a última ficou segura (ms)
    RemQuadros, Retratos: Integer;   // Retratos: os mandados
    Status: TBytes;               // os bytes 3..7 do estado (rem é o do quadro), na ordem do firmware
    Retrato: TBytes;              // o que vai depois do estado com a tela pedida (nil, nada)
    Laco: Boolean;                // o laço do APRS ou do Morse: o estado vem, e o retrato não
    EstragaRetrato: Boolean;      // o próximo retrato sai com um byte trocado
    // o Bluetooth (FilaBle > 0): o tamanho da fila, e a ligação
    FilaBle, IntervaloBle, PorEventoBle: Integer;
    Perdidas: Integer;            // as notificações que não couberam na fila
    VoltaBle, OcupaTecla: Integer;   // o laço das teclas (no alto do arquivo)
    TelasTomadas: Integer;        // os pedidos da tela guardados que um quadro sem ela tirou do lugar
    PeloBle: Boolean;             // o b[0x153A0]: toda escrita pelo Bluetooth o liga, e o rádio ignora o cabo até o
                                  // fim de uma sessão (o 'E') ou a partida (docs/engenharia-reversa.md, seção 37)
    Outro: TBytes;                // a tela troca com a tecla: o Retrato passa a ser este, e este o de antes
    Tique: TProc;                 // a cada leitura, antes do resto: o teste age numa hora só dele
    NaVolta, NaIda: TFunc<TBytes, TBytes>;   // o que o rádio manda, e o que chega a ele (nil, sem mudar nada)
    Religadas: Integer;           // quantas vezes o app refez a ligação (o Reabre)
    // as mensagens (o índice True é o Morse)
    MsgAberta, MsgMorse: Boolean; // a tela MESSAGES, e qual
    Historico: array[Boolean] of TArray<TBytes>;
    Indicativo: Boolean;
    Ocupado: Boolean;             // não transmite: o envio espera, e no fim do prazo ouve que o rádio está ocupado
    MsgMuda: Boolean;             // outra tela: nenhum pedido se atende
    MsgAlheio: Boolean;           // o setor do histórico com outros dados
    AbreMs, TxMs: Integer;
    PerdePedaco: Integer;         // o pedaço de registro que some do ar, a contar de agora (0, nenhum)
    Pedidos: Integer;             // quantos da conversa chegaram
    NoAr: TArray<string>;         // o que se transmitiu, com o TO antes no APRS
    Conversa: Boolean;
    procedure Chega(Morse: Boolean; Quem: Byte; const Texto: string; const Para: string = ''; const Numero: string = '');
    procedure ApagaHistorico(Morse: Boolean);
    constructor Create;
    destructor Destroy; override;
    function NaSessao: Boolean;
    procedure Poe(Endereco: Cardinal; const B: TBytes);
    function Pega(Endereco, N: Cardinal): TBytes;
    // ITransporte
    procedure Escreve(const B: TBytes);
    function Le: TBytes;
    procedure LimpaEntrada;
    function Agora: UInt64;
    procedure Dorme(Ms: Cardinal);
    function Velocidade(Baud: Cardinal = 0): Cardinal;
    // IReabre
    procedure Reabre;
  end;

implementation

uses
  System.Math, CaboBJ, Remoto, Mensagens, Compatibilidade;

const
  MAGIA: RawByteString = 'PROGRAMBT11U';
  IDENT: array[0..15] of Byte = ($01, $36, $01, $80, $04, $00, $05, $20, $02, $00, $02, $60, $01, $03, $30, $04);

constructor TRadioBJSimulado.Create;
begin
  inherited;
  SetLength(Memoria, $100000);
  FillChar(Memoria[0], Length(Memoria), $FF);
  Gravados := TList<Cardinal>.Create;
  FFila := TQueue<TBytes>.Create;
  IntervaloBle := 30;
  PorEventoBle := 4;
  Limite := ESTENDIDO_FIM;
  Extra := True;
  V192 := True;
  Versao := FAIXA.Maxima;
  Serial := BAUD_CABO;
  Porta := BAUD_CABO;
  RemTecla := -1;
  RemBits := -1;
  Status := TBytes.Create(0, 4, 13, 4, 167);    // parado, recebendo, S7, a B (em evidência, DUAL), 7,4 V
  Indicativo := True;
  AbreMs := 600;
  TxMs := 1500;
  FGeracao[False] := 7;
  FGeracao[True] := 250;
end;

destructor TRadioBJSimulado.Destroy;
begin
  FFila.Free;
  Gravados.Free;
  inherited;
end;

procedure TRadioBJSimulado.Poe(Endereco: Cardinal; const B: TBytes);
begin
  if B <> nil then
    Move(B[0], Memoria[Endereco], Length(B));
end;

procedure TRadioBJSimulado.GravaFabrica(Endereco: Cardinal; const Dados: TBytes);
var
  I: Integer;
begin
  case Endereco of
    $8000, $9000, $B000, $B040:
      Poe(Endereco, Dados);
    $B080:
      Poe(Endereco, Copy(Dados, 0, 25));
  else
    if Endereco and $FFF = 0 then
      FillChar(Memoria[Endereco], $1000, $FF);
    for I := 0 to High(Dados) do
      Memoria[Endereco + Cardinal(I)] := Memoria[Endereco + Cardinal(I)] and Dados[I];
  end;
end;

function TRadioBJSimulado.Pega(Endereco, N: Cardinal): TBytes;
begin
  Result := Copy(Memoria, Endereco, N);
end;

function TRadioBJSimulado.NaSessao: Boolean;
begin
  Result := FEstado <> 0;
end;

procedure TRadioBJSimulado.Manda(const B: TBytes);
var
  P: Integer;
  M, N: TBytes;
begin
  M := B;
  if Assigned(NaVolta) then
    M := NaVolta(B);
  if FilaBle = 0 then
    FSaida := FSaida + M
  else
  begin
    P := 0;
    while P < Length(M) do
    begin
      N := Copy(M, P, 20);
      if FOcupada + Length(N) + 6 <= FilaBle then
      begin
        FFila.Enqueue(N);
        Inc(FOcupada, Length(N) + 6);
      end
      else
        Inc(Perdidas);
      Inc(P, 20);
    end;
  end;
end;

// Um quadro do remoto no começo da entrada: o estado e, com a tela pedida, o retrato.
procedure TRadioBJSimulado.Remoto;
var
  K: Integer;
  S: Byte;
  Q: TBytes;
begin
  // pelo Bluetooth, cada escrita chama o remoto_cabo uma vez (0x01E41706), e ele atende só o quadro mais novo dela
  if FilaBle > 0 then
    while (Length(FEntrada) >= 14) and (FEntrada[7] = Ord('~')) do
      Delete(FEntrada, 0, 7);
  S := 0;
  for K := 0 to 5 do
    S := Byte(S + FEntrada[K]);
  if (FEntrada[1] <> Ord('R')) or (S <> FEntrada[6]) then
  begin
    Lixo := True;
    Delete(FEntrada, 0, 1);
    Exit;
  end;
  Q := Copy(FEntrada, 0, 7);
  Delete(FEntrada, 0, 7);
  if (FilaBle > 0) and (VoltaBle > 0) then
  begin
    if (FGuardado <> nil) and (FGuardado[3] and BIT_TELA <> 0) and (Q[3] and BIT_TELA = 0) then
      Inc(TelasTomadas);
    FGuardado := Q;
  end
  else
    Atende(Q);
end;

// O quadro Q atendido (o remoto_tecla do firmware): o estado e, com a tela pedida, o retrato.
procedure TRadioBJSimulado.Atende(const Q: TBytes);
var
  K: Integer;
  Nova: Boolean;
  R: TBytes;
begin
  Inc(RemQuadros);
  K := IfThen(Q[2] <= TECLA_BANDA, Q[2], -1);
  Nova := (K >= 0) and (K <> RemTecla);
  if K <> RemTecla then
  begin
    if RemTecla >= 0 then
      UltimoToque := FRelogio - ToqueDesde;
    ToqueDesde := FRelogio;
  end;
  RemTecla := K;
  if (Q[3] and BIT_APAGA <> 0) and ((RemBits < 0) or (RemBits and BIT_APAGA = 0)) then
    Acorda := False;              // o pedido novo apaga na hora (firmware v165)
  RemBits := Q[3];
  R := TBytes.Create(Ord('~'), Ord('r'), IfThen(RemTecla < 0, 0, RemTecla + 1) or (RemBits and 3) shl 5 or
                     IfThen(Acorda and (RemBits and BIT_APAGA <> 0), 128, 0), Status[0],
                     Status[1], Status[2], Status[3], Status[4], 0);
  for K := 0 to 7 do
    R[8] := Byte(R[8] + R[K]);
  Manda(R);
  if (RemBits and BIT_TELA <> 0) and (Retrato <> nil) and not Laco then
  begin
    R := Copy(Retrato);
    if EstragaRetrato then
      R[Length(R) div 2] := R[Length(R) div 2] xor $10;
    EstragaRetrato := False;
    Manda(R);
    Inc(Retratos);
  end;
  // a tecla nova: o rádio a atende depois desta volta (a tela muda) e o laço para enquanto isso
  if Nova then
  begin
    if VoltaBle > 0 then
      FVolta := FRelogio + UInt64(OcupaTecla);
    if Outro <> nil then
    begin
      R := Retrato;
      Retrato := Outro;
      Outro := R;
    end;
  end;
end;

{ As mensagens: o registro é o registro_rx do firmware/src/mensagem.c. }

procedure TRadioBJSimulado.MandaComSoma(const B: TBytes);
var
  K: Integer;
  S: Byte;
begin
  S := 0;
  for K := 0 to High(B) do
    S := Byte(S + B[K]);
  Manda(B + [S]);
end;

procedure TRadioBJSimulado.Chega(Morse: Boolean; Quem: Byte; const Texto, Para, Numero: string);
var
  R, T: TBytes;
begin
  SetLength(R, 128);
  FillChar(R[0], 128, $FF);
  R[0] := $5A;
  R[1] := Quem;
  T := TEncoding.ASCII.GetBytes(Copy(Texto, 1, 104)) + [0];
  Move(T[0], R[2], Length(T));
  T := TEncoding.ASCII.GetBytes(Para.PadRight(9));
  Move(T[0], R[107], 9);
  T := TEncoding.ASCII.GetBytes(Numero) + [0];
  Move(T[0], R[116], Length(T));
  Historico[Morse] := Historico[Morse] + [R];
end;

procedure TRadioBJSimulado.ApagaHistorico(Morse: Boolean);
begin
  FGeracao[Morse] := Byte(FGeracao[Morse] + Length(Historico[Morse]) div 31 + 2);
  Historico[Morse] := nil;
end;

// O registro seguinte ao que o app tem, ou o estado (o conversa_responde do firmware/src/mensagem.c).
procedure TRadioBJSimulado.PedidoDaConversa(const Q: TBytes);
const
  LUGARES = 31;
var
  N, Setor, Primeiro, I, D: Integer;
  G: Byte;
  R: TBytes;
  Acabou: Boolean;
begin
  Inc(Pedidos);
  if MsgMuda or (FEnvioFim <> 0) then
    Exit;
  if MsgAberta then
  begin
    if (Q[2] and CONVERSA_FECHA <> 0) or
       (Q[2] and CONVERSA_ABRE <> 0) and ((Q[2] and CONVERSA_MORSE <> 0) <> MsgMorse) then
    begin
      MsgAberta := False;      // o laço da tela sai sem responder
      Exit;
    end;
    N := Length(Historico[MsgMorse]);
    Setor := Max(N - 1, 0) div LUGARES;
    Primeiro := Max(Setor - 1, 0) * LUGARES;
    G := Byte(FGeracao[MsgMorse] + Setor);
    I := Primeiro;
    if Q[2] and CONVERSA_TUDO = 0 then
      if Q[3] = G then
        I := Setor * LUGARES + Q[4]
      else if (Q[3] = Byte(G - 1)) and (Setor > 0) then
        I := Primeiro + Q[4];
    if MsgAlheio then
      MandaComSoma([Ord('~'), Ord('k'), CONVERSA_ABERTA or Ord(MsgMorse) or CONVERSA_ALHEIO, 0, 0])
    else if I >= N then
      MandaComSoma([Ord('~'), Ord('k'), CONVERSA_ABERTA or Ord(MsgMorse), G, Byte(N - Setor * LUGARES)])
    else
    begin
      R := Historico[MsgMorse][I];
      Acabou := False;
      D := 0;
      while D < 126 do
      begin
        if not Acabou or (D + 14 > 107) then
        begin
          Dec(PerdePedaco);
          if PerdePedaco <> 0 then
            MandaComSoma([Ord('~'), Ord('h'), Byte(I mod LUGARES + 1) or Byte(Ord(MsgMorse) shl 5) or
                          Byte(IfThen(D = 112, 128, 0)), Byte(FGeracao[MsgMorse] + I div LUGARES), Byte(D)] + Copy(R, D, 14));
          for N := Max(D, 2) to D + 13 do
            Acabou := Acabou or (R[N] = 0);
        end;
        Inc(D, 14);
      end;
    end;
    Exit;
  end;
  if (Q[2] and CONVERSA_ABRE <> 0) and (FAbreEm = 0) then
  begin
    MsgMorse := Q[2] and CONVERSA_MORSE <> 0;
    FAbreEm := FRelogio + UInt64(AbreMs);
  end
  else if Q[2] and CONVERSA_FECHA <> 0 then
    FAbreEm := 0;
  MandaComSoma([Ord('~'), Ord('k'), Byte(IfThen(FAbreEm <> 0, CONVERSA_VOLTA)), 0, 0]);
end;

procedure TRadioBJSimulado.PedacoDoEnvio(const Q: TBytes);
begin
  if (Q[3] = 255) and (Q[4] = 0) then
  begin
    if (FEnvio <> nil) and (Q[2] = FEnvioId) then
    begin
      FEnvio := nil;
      if FEnvioFim <> 0 then
        FAbreEm := IfThen(FEnvioVolta, FRelogio + 800, 0);
      FEnvioFim := 0;
      FEnvioDesde := 0;
      MandaComSoma([Ord('~'), Ord('m'), Q[2], ENVIO_PAROU]);
    end;
    Exit;
  end;
  if FEnvioDesde <> 0 then
    Exit;
  if Q[3] and $7F = 0 then
  begin
    FEnvio := nil;
    FEnvioId := Q[2];
    FEnvioAprs := Q[4] and $80 <> 0;
  end;
  if (Q[2] <> FEnvioId) or (Q[3] and $7F <> Length(FEnvio)) then
    Exit;
  FEnvio := FEnvio + Copy(Q, 5, Q[4] and $7F);
  if Q[3] and $80 <> 0 then
    FEnvioDesde := FRelogio;
end;

procedure TRadioBJSimulado.AndaMensagens;
var
  Texto, Para: string;

  procedure Acaba(Estado: Byte);
  begin
    FEnvio := nil;
    FEnvioDesde := 0;
    FEnvioFim := 0;
    MandaComSoma([Ord('~'), Ord('m'), FEnvioId, Estado]);
  end;

begin
  if (FAbreEm <> 0) and (FRelogio >= FAbreEm) then
  begin
    FAbreEm := 0;
    MsgAberta := True;
  end;
  if (FEnvioDesde <> 0) and (FEnvioFim = 0) then
  begin
    if FEnvioAprs and not Indicativo then
      Acaba(ENVIO_SEM_INDICATIVO)
    else if not Ocupado then
    begin
      MandaComSoma([Ord('~'), Ord('m'), FEnvioId, ENVIO_ACEITO]);
      FEnvioFim := FRelogio + UInt64(TxMs);
      FEnvioVolta := MsgAberta;
      MsgAberta := False;
    end
    else if FRelogio > FEnvioDesde + 5000 then
      Acaba(ENVIO_OCUPADO);
  end;
  if (FEnvioFim <> 0) and (FRelogio >= FEnvioFim) then
  begin
    Texto := TEncoding.ASCII.GetString(FEnvio);
    NoAr := NoAr + [Texto];
    Para := '';
    if FEnvioAprs then
    begin
      Para := Trim(Copy(Texto, 1, 9));
      Delete(Texto, 1, 9);
    end;
    if Para = '' then
      Chega(not FEnvioAprs, 2, Texto)
    else
    begin
      Inc(FNumero);
      Chega(False, 2, 'TO ' + Para + ': ' + Texto, Para, IntToStr(FNumero));
    end;
    if FEnvioVolta then
      FAbreEm := FRelogio + 800;
    if Conversa then
    begin
      FRespondePara := Para;
      FResponde[0] := FRelogio + 3000;
      FResponde[1] := FRelogio + 7000;
    end;
    Acaba(ENVIO_FOI);
  end;
  if (FResponde[0] <> 0) and (FRelogio >= FResponde[0]) then
  begin
    FResponde[0] := 0;
    if FRespondePara <> '' then
      Chega(False, 1, FRespondePara + '> ACK ' + IntToStr(FNumero), FRespondePara);
  end;
  if (FResponde[1] <> 0) and (FRelogio >= FResponde[1]) then
  begin
    FResponde[1] := 0;
    if FRespondePara <> '' then
      Chega(False, 1, FRespondePara + '> RECEBIDO, 73', FRespondePara)
    else if MsgMorse then
      Chega(True, 0, 'R R 73');
  end;
end;

procedure TRadioBJSimulado.FechaNoSilencio;
begin
  if (FEstado = 0) or (FilaBle = 0) or (FRelogio < FUltimoByte + 2000) then
    Exit;
  FEstado := 0;
  FEntrada := nil;
  PeloBle := False;
end;

procedure TRadioBJSimulado.Processa;
var
  Letra, Tam: Byte;
  Endereco: Cardinal;
  Dados: TBytes;
  M: TBytes;
begin
  while FEntrada <> nil do
    case FEstado of
      0:
        begin
          if FEntrada[0] = Ord('~') then
          begin
            if Length(FEntrada) < 7 then
              Exit;
            if CharInSet(Chr(FEntrada[1]), ['H', 'M']) and (Versao <> '') and
               (ComparaVersoes(Versao, VERSAO_MENSAGENS) >= 0) then
            begin
              // cada quadro vem sozinho na escrita dele, inteiro
              if FEntrada[1] = Ord('H') then
                PedidoDaConversa(Copy(FEntrada, 0, 7))
              else if Length(FEntrada) = 20 then
                PedacoDoEnvio(FEntrada)
              else
                Lixo := True;
              Delete(FEntrada, 0, IfThen(FEntrada[1] = Ord('H'), 7, 20));
            end
            else
              Remoto;
            Continue;
          end;
          if (FilaBle > 0) and (FEntrada[0] = Ord('E')) then
          begin
            Delete(FEntrada, 0, 1);
            Continue;
          end;
          SetLength(M, Length(MAGIA));
          Move(MAGIA[1], M[0], Length(MAGIA));
          if Length(FEntrada) < Length(M) then
          begin
            if not CompareMem(@FEntrada[0], @M[0], Length(FEntrada)) then
            begin
              Lixo := True;
              FEntrada := nil;
            end;
            Exit;
          end;
          if not CompareMem(@FEntrada[0], @M[0], Length(M)) then
          begin
            Lixo := True;
            FEntrada := nil;
            Exit;
          end;
          Delete(FEntrada, 0, Length(M));
          Manda([$06]);
          FEstado := 1;
          Inc(Sessoes);
        end;
      1:
        begin
          if FEntrada[0] <> Ord('F') then
          begin
            Lixo := True;
            FEntrada := nil;
            Exit;
          end;
          SetLength(M, Length(IDENT));
          Move(IDENT[0], M[0], Length(IDENT));
          Delete(FEntrada, 0, 1);
          FEstado := 2;
          Manda(M);
        end;
      2:
        begin
          if FEntrada[0] <> Ord('S') then
          begin
            Lixo := True;
            FEntrada := nil;
            Exit;
          end;
          if Length(FEntrada) < 25 then
            Exit;
          Delete(FEntrada, 0, 25);
          Manda([$06]);
          FEstado := 3;
        end;
      3:
        begin
          Letra := FEntrada[0];
          if Letra = Ord('E') then
          begin
            Delete(FEntrada, 0, 1);
            Manda([$06]);
            FEstado := 0;
            PeloBle := False;
            Continue;
          end;
          if Length(FEntrada) < 4 then
            Exit;
          Tam := FEntrada[3];
          Endereco := FEntrada[1] shl 8 or FEntrada[2];
          if Tam and $80 <> 0 then
            Endereco := Endereco or Cardinal(Tam and $7F) shl 16;
          if Letra = Ord('R') then
          begin
            Delete(FEntrada, 0, 4);
            Inc(Lidos);
            if Tam and $80 = 0 then
            begin
              Dados := Copy(Memoria, Endereco, Tam);
              if (Endereco = $B080) and (Length(FBuffer) = Tam) then
                Dados := Copy(Memoria, Endereco, 25) + Copy(FBuffer, 25, Tam - 25);
              FBuffer := Copy(Dados);
              if Endereco < $F000 then
                Dados := Cifra(Dados);
              Manda([Ord('R'), Byte(Endereco shr 8), Byte(Endereco), Tam] + Dados);
            end
            else if Fabrica then
              // o de fábrica ecoa o tamanho com o bit 7 e manda esse tanto
              Manda([Ord('R'), Byte(Endereco shr 8), Byte(Endereco), Tam] + Copy(Memoria, Endereco and $FFFF, Tam))
            else if (Versao <> '') and (Tam = $80 or VERSAO_CABO shr 16) then
            begin
              // v170: a versão, e o resto do bloco com o que o pacote tinha (aqui, zeros)
              Dados := TEncoding.ASCII.GetBytes('TEMPRA ' + Versao);
              SetLength(Dados, BLOCO);
              Manda([Ord('R'), Byte(Endereco shr 8), Byte(Endereco), BLOCO] + Dados);
            end
            else
              // o chip de 1 MB: o endereço dá a volta
              Manda([Ord('R'), Byte(Endereco shr 8), Byte(Endereco), BLOCO] + Copy(Memoria, Endereco and $FFFFF, BLOCO));
          end
          else if Letra = Ord('W') then
          begin
            if Length(FEntrada) < 4 + BLOCO then
              Exit;
            Dados := Copy(FEntrada, 4, BLOCO);
            Delete(FEntrada, 0, 4 + BLOCO);
            if Tam and $80 = 0 then
            begin
              if Endereco < $F000 then
                Dados := Cifra(Dados);
              FBuffer := Copy(Dados);
              GravaFabrica(Endereco, Dados);
              Gravados.Add(Endereco);
            end
            else if not Fabrica and (GravaFora or (Endereco >= ESTENDIDO_INICIO) and (Endereco < Limite) or
                                     Extra and (Endereco shr 12 = $DC) or
                                     V192 and (Endereco shr 12 >= $DD) and (Endereco shr 12 <= $F0)) then
            begin
              if Endereco and $FFF = 0 then
                FillChar(Memoria[Endereco], $1000, $FF);
              Poe(Endereco, Dados);
              Gravados.Add(Endereco);
            end;
            Manda([$06]);
          end
          else
          begin
            Lixo := True;
            FEntrada := nil;
          end;
        end;
    end;
end;

procedure TRadioBJSimulado.Escreve(const B: TBytes);
begin
  if Mudo then
    Exit;
  if FilaBle > 0 then
    PeloBle := True;
  if (FilaBle = 0) and (Porta <> Serial) then
  begin
    Inc(Ruido, Length(B));
    Exit;
  end;
  FechaNoSilencio;
  FUltimoByte := FRelogio;
  if Assigned(NaIda) then
    FEntrada := FEntrada + NaIda(B)
  else
    FEntrada := FEntrada + B;
  Processa;
end;

function TRadioBJSimulado.Le: TBytes;
var
  K: Integer;
  Q: TBytes;
begin
  if Assigned(Tique) then
    Tique();
  FechaNoSilencio;
  AndaMensagens;
  if (FGuardado <> nil) and (FRelogio >= FVolta) then
  begin
    Q := FGuardado;
    FGuardado := nil;
    FVolta := FRelogio + UInt64(VoltaBle);
    Atende(Q);
  end;
  Result := FSaida;
  FSaida := nil;
  if (FFila.Count > 0) and (FRelogio >= FEvento) then
  begin
    for K := 1 to Min(PorEventoBle, FFila.Count) do
    begin
      Dec(FOcupada, Length(FFila.Peek) + 6);
      Result := Result + FFila.Dequeue;
    end;
    FEvento := FRelogio + UInt64(IntervaloBle);
  end;
  if Result = nil then
    Inc(FRelogio, 20);
end;

procedure TRadioBJSimulado.LimpaEntrada;
begin
  FSaida := nil;
end;

function TRadioBJSimulado.Agora: UInt64;
begin
  Result := FRelogio;
end;

procedure TRadioBJSimulado.Dorme(Ms: Cardinal);
begin
  Inc(FRelogio, Ms);
end;

function TRadioBJSimulado.Velocidade(Baud: Cardinal): Cardinal;
begin
  if FilaBle > 0 then
    Exit(0);   // pelo Bluetooth não há velocidade (o TTransporteBLE)
  if Baud <> 0 then
  begin
    Porta := Baud;
    FSaida := nil;
  end;
  Result := Porta;
end;

procedure TRadioBJSimulado.Reabre;
begin
  Inc(Religadas);
  FFila.Clear;
  FOcupada := 0;
end;

end.
