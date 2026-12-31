unit CaboBJ;

{ A memória do BJ-8300 pelo cabo, ou pelo Bluetooth, com o protocolo de fábrica que o driver do CHIRP usa
  (radtel_rt900.py) e o comando estendido do firmware TEMPRA (gancho_cabo, firmware/src/bancos.c). O protocolo está em
  docs/engenharia-reversa.md, seção 4. Sem nada de janela, para dar para testar.

  A sessão, a 57600 8N1:
    "PROGRAMBT11U"                  ACK (06)
    'F'                             8 bytes (01 ...) e mais 8 (02 ...): a identificação
    "SEND" ' ' 01 01 e 18 zeros     ACK: a cifra
    'R' endereço(2) 64              'R' endereço(2) 64 e os 64 bytes
    'W' endereço(2) 64 e 64 bytes   ACK
    'E'                             ACK: o fim
  Abaixo de 0xF000 os dados vão cifrados com "CO 7". O estendido usa o bit 7 do tamanho: 'R' ou 'W', os 16 bits de
  baixo do endereço e 0x80 + os 8 de cima; o bloco é sempre de 64 bytes, cru. O firmware de fábrica responde o
  estendido com o tamanho que recebeu, e é assim que se sabe que o rádio não está com o TEMPRA. Desde a v170 (a
  V3.8T) a leitura estendida de 0x3F0000 responde "TEMPRA " e a versão; os de antes leem ali o chip, sem o "TEMPRA ".
  Toda sessão confere a versão contra a FAIXA (Compatibilidade): fora dela, nada se lê nem se grava. O TEMPRA grava pelo
  estendido só de 0xC1000 a 0xD5FFF (os bancos, o WATCH, o VFO C, o Morse e o APRS) e, desde a v164, até 0xDAFFF (os
  históricos e as notas do ROGER CUSTOM), e o primeiro bloco de um setor o apaga; um endereço fora disso ele ignora,
  e responde o ACK do mesmo jeito.

  Três cuidados que vêm do rádio: nada vai antes do magic (ele termina em 'U', que é comando do modo UPDATE, e fora de
  sincronia o rádio entra em UPDATE sozinho); todo pacote tem 4 bytes ou 68, nunca 5 (o quinto fica pendente e engole
  o comando seguinte); e uma sessão por operação (depois do 'E' a sessão só fecha quando nenhum byte chega).

  Pelo Bluetooth há mais um: um pedaço pode se perder (a escrita na FFE1 vai sem confirmação, e a notificação também),
  mais logo depois de conectar: em 30/12, no PC do dono, o rádio abria a tela PROGRAM e a resposta não chegava, em duas
  de três vezes. A entrada e a leitura então se repetem; a gravação, não: sem um pedaço dela, o rádio fica à espera do
  resto, e a segunda entraria torta. }

interface

uses
  System.SysUtils, Transporte, Compatibilidade;

const
  BLOCO = 64;
  ESTENDIDO_INICIO = $C1000;  // o que o TEMPRA grava pelo estendido
  ESTENDIDO_FIM = $DB000;     // v164: até o roger (até a v163, $D6000)
  VERSAO_CABO = $3F0000;      // v170: a leitura que responde a versão (firmware/src/versao.h)
  // As versões do firmware com que este Tempra Link trabalha: o mapa da memória (BJ8300.pas) e o protocolo daqui são
  // os delas. A máxima é sempre a do firmware/src/versao.h (o teste confere).
  FAIXA: TFaixa = (Minima: 'V3.8T'; Maxima: 'V4.8T');
  // desde esta versão o rádio parte a 57600 e passa à do SYSTEM > CABLE SPEED: o aviso da velocidade vale dela em diante
  VERSAO_CABLE_SPEED = 'V4.3T';
  // depois do 'E', o rádio só fecha a sessão quando nenhum byte chega por um tempo: a próxima conversa espera isto
  SESSAO_FECHA_MS = 1500;
  // A sessão que ficou no meio fecha sozinha 2 s depois do último byte, e até lá o rádio não responde a outro magic;
  // qualquer byte recomeça a conta, o 'E' também (medido no emulador do firmware).
  SILENCIO_MS = 2500;
  TENTATIVAS_BLE = 3;

type
  // o firmware que o rádio mostrou na sessão: nenhum (não respondeu), o de fábrica ou o TEMPRA
  TFirmwareNoRadio = (fnNenhum, fnFabrica, fnTempra);

  TCaboBJ = class
  private
    FT: ITransporte;
    FDentro: Boolean;  // o rádio aceitou a cifra: a sessão fecha com o 'E' (antes dela, ele não o ouve)
    FResto: TBytes;    // o que chegou além do que se pediu
    procedure Registra(const Msg: string);
    procedure Anda;
    function Recebe(N: Integer; EsperaMs: Cardinal): TBytes;
    procedure Envia(const B: TBytes);
    procedure Cala;
    procedure Apresenta;
    procedure Entra;
    procedure Sai;
  public
    Cancelar: Boolean;
    Desistiu: TFunc<Boolean>;  // o mesmo, perguntado: entre as tentativas de entrar (o Parar do controle remoto)
    Tentativas: Integer;       // as de entrar pelo Bluetooth; pelo cabo é sempre uma
    OnRegistro: TProc<string>;
    OnProgresso: TProc<Integer, Integer>;
    Identificacao: string;  // os 16 bytes do 'F', em hexadecimal
    Firmware: TFirmwareNoRadio;
    Versao: string;         // a que o TEMPRA disse (vazia nos de antes da v170)
    Velocidade: Cardinal;   // a do cabo em que o rádio aceitou o magic; 0 no Bluetooth ou sem resposta
    Feito, Total: Integer;  // os blocos, para o progresso; o Total quem chama põe
    constructor Create;
    // Entra (conferindo que o rádio é um BJ-8300 com um firmware TEMPRA da FAIXA: senão, EIncompativel), faz o Corpo e
    // sai, mesmo com erro no meio (e mesmo quando o rádio não serve: o 'E' fecha a sessão que o magic abriu).
    procedure Sessao(const T: ITransporte; Corpo: TProc);
    function LeBloco(Endereco: Cardinal): TBytes;
    procedure GravaBloco(Endereco: Cardinal; const Dados: TBytes);
    // Tamanho em blocos inteiros.
    function Le(Endereco, Tamanho: Cardinal): TBytes;
  end;

// A cifra "CO 7" do protocolo de fábrica (o _crypt do baofeng_uv17Pro.py, com a tabela 1): a mesma nos dois sentidos.
function Cifra(const B: TBytes): TBytes;
// Os endereços que vão pelo comando estendido: tudo o que o protocolo de fábrica não alcança.
function Estendido(Endereco: Cardinal): Boolean;

implementation

uses
  System.Math, Idioma;

const
  MAGIA: RawByteString = 'PROGRAMBT11U';
  ACK = $06;
  CHAVE: array[0..3] of Byte = (Ord('C'), Ord('O'), Ord(' '), Ord('7'));
  ESPERA_MS = 1500;

function Cifra(const B: TBytes): TBytes;
var
  I: Integer;
  K: Byte;
begin
  Result := Copy(B);
  for I := 0 to High(Result) do
  begin
    K := CHAVE[I mod 4];
    if (K <> 32) and (Result[I] <> 0) and (Result[I] <> $FF) and (Result[I] <> K) and (Result[I] <> K xor $FF) then
      Result[I] := Result[I] xor K;
  end;
end;

function Estendido(Endereco: Cardinal): Boolean;
begin
  Result := Endereco >= $10000;
end;

function Bytes(const S: RawByteString): TBytes;
begin
  SetLength(Result, Length(S));
  if S <> '' then
    Move(S[1], Result[0], Length(S));
end;

// 'R' ou 'W' e o endereço: 16 bits e o tamanho de fábrica, ou o estendido
function Pacote(Letra: AnsiChar; Endereco: Cardinal): TBytes;
begin
  if Estendido(Endereco) then
    Result := [Ord(Letra), Byte(Endereco shr 8), Byte(Endereco), $80 or Byte(Endereco shr 16)]
  else
    Result := [Ord(Letra), Byte(Endereco shr 8), Byte(Endereco), BLOCO];
end;

{ TCaboBJ }

constructor TCaboBJ.Create;
begin
  Tentativas := TENTATIVAS_BLE;
end;

procedure TCaboBJ.Registra(const Msg: string);
begin
  if Assigned(OnRegistro) then
    OnRegistro(Msg);
end;

procedure TCaboBJ.Anda;
begin
  Inc(Feito);
  if Assigned(OnProgresso) then
    OnProgresso(Feito, Total);
end;

procedure TCaboBJ.Envia(const B: TBytes);
begin
  if Cancelar then
    raise ECancelado.Create(Tr('Cancelado.', 'Cancelled.'));
  // pelo Bluetooth, a resposta que atrasou ou se repetiu tomaria o lugar da deste pacote
  if FT.Velocidade = 0 then
  begin
    FResto := nil;
    FT.LimpaEntrada;
  end;
  FT.Escreve(B);
end;

// N bytes, ou o que chegou até a espera acabar; o que passa de N fica para o próximo
function TCaboBJ.Recebe(N: Integer; EsperaMs: Cardinal): TBytes;
var
  Fim: UInt64;
begin
  Result := FResto;
  Fim := FT.Agora + EsperaMs;
  while (Length(Result) < N) and (FT.Agora < Fim) do
    Result := Result + FT.Le;
  FResto := Copy(Result, N, MaxInt);
  SetLength(Result, Min(N, Length(Result)));
end;

// SILENCIO_MS sem mandar nada; o que ainda vier da conversa que não deu certo se perde
procedure TCaboBJ.Cala;
var
  Ate: UInt64;
begin
  Ate := FT.Agora + SILENCIO_MS;
  while FT.Agora < Ate do
  begin
    if Cancelar or Assigned(Desistiu) and Desistiu() then
      raise ECancelado.Create(Tr('Cancelado.', 'Cancelled.'));
    FT.Le;
  end;
end;

// Pelo Bluetooth, a que não dá certo se repete na mesma ligação, já assentada, e a última vai numa ligação nova.
procedure TCaboBJ.Entra;
var
  K: Integer;
  Ligacao: IReabre;
begin
  for K := 1 to Tentativas do
  begin
    if K > 1 then
    begin
      FDentro := False;
      Cala;
      Registra(Format(Tr('Tentando de novo (%d de %d)...', 'Trying again (%d of %d)...'), [K, Tentativas]));
      if (K = TENTATIVAS_BLE) and Supports(FT, IReabre, Ligacao) then
        Ligacao.Reabre;
    end;
    try
      Apresenta;
      Exit;
    except
      on E: Exception do
        if (FT.Velocidade = 0) and ((E is EFalha) or (E is ESemRadio)) then
          Registra(E.Message)
        else
          raise;
    end;
  end;
  raise ESemRadio.Create(Tr('O rádio não respondeu direito pelo Bluetooth. Deixe-o perto, com o BLUETOOTH em ON ' +
                            '(menu SYSTEM), e tente de novo. Se continuar, desligue e ligue o rádio.',
                            'The radio did not answer properly over Bluetooth. Keep it close, with BLUETOOTH set to ' +
                            'ON (SYSTEM menu), and try again. If it keeps happening, turn the radio off and on.'));
end;

procedure TCaboBJ.Apresenta;
var
  P, R: TBytes;
  I, K: Integer;
begin
  FT.LimpaEntrada;
  FResto := nil;
  Velocidade := 0;
  FT.Escreve(Bytes(MAGIA));
  R := Recebe(1, ESPERA_MS);
  // Sem resposta, as velocidades mais baixas, uma a uma (Transporte.BAUDS_CABO): 115200 da v157 à v159, 57600 no de
  // fábrica e no TEMPRA até a v156; desde a V4.3T, a do CABLE SPEED do rádio, uma das três. O que foi na velocidade
  // errada chega ao rádio como ruído, e o conferidor dele (0x01E3FD12) procura o primeiro 'G' e os 7 bytes seguintes:
  // um 'G' no ruído estraga só a primeira tentativa, por isso vão duas. O Bluetooth não tem velocidade (0), e não volta.
  for K := 1 to High(BAUDS_CABO) do
    if (R = nil) and (FT.Velocidade > BAUDS_CABO[K]) then
    begin
      FT.Velocidade(BAUDS_CABO[K]);
      for I := 1 to 2 do
        if R = nil then
        begin
          FT.LimpaEntrada;
          FT.Escreve(Bytes(MAGIA));
          R := Recebe(1, ESPERA_MS);
        end;
    end;
  if (R = nil) and (FT.Velocidade = 0) then
    raise ESemRadio.Create(Tr('O rádio não respondeu.', 'The radio did not answer.'));
  // depois do Bluetooth, o rádio ignora o cabo até o fim de uma sessão ou a partida (Remoto.SoltaCabo)
  if R = nil then
    raise ESemRadio.Create(Tr('O rádio não respondeu. Confira se ele está ligado, com o cabo bem encaixado, e se a ' +
                              'porta é a do cabo. Se você subiu o CABLE SPEED no rádio (menu SYSTEM) e o PC parou de ' +
                              'achá-lo, volte-o para a velocidade de antes: o cabo não aguenta a mais alta. Se ele foi ' +
                              'usado pelo Bluetooth desde que foi ligado, desligue e ligue o rádio: às vezes ele fica ' +
                              'sem ouvir o cabo depois do Bluetooth.',
                              'The radio did not answer. Check that it is on, with the cable firmly plugged in, and ' +
                              'that the port is the cable''s. If you raised CABLE SPEED on the radio (SYSTEM menu) and ' +
                              'the PC stopped finding it, set it back to the previous speed: the cable cannot handle ' +
                              'the higher one. If it was used over Bluetooth since it was turned on, turn the radio off ' +
                              'and on: sometimes it stops listening to the cable after Bluetooth.'));
  Velocidade := FT.Velocidade;
  if R[0] <> ACK then
    raise EFalha.CreateFmt(Tr('O rádio respondeu %.2X em vez de entrar no modo de programação. Desligue e ligue o ' +
                              'rádio e tente de novo.',
                              'The radio answered %.2X instead of entering programming mode. Turn the radio off ' +
                              'and on and try again.'), [R[0]]);
  FT.Escreve([Ord('F')]);
  R := Recebe(16, ESPERA_MS);
  Identificacao := '';
  for I := 0 to High(R) do
    Identificacao := Identificacao + Format('%.2X', [R[I]]);
  Registra(Tr('Identificação: ', 'Identification: ') + Identificacao);
  if (Length(R) <> 16) or (R[0] <> 1) or (R[8] <> 2) then
    raise EFalha.Create(Tr('O rádio não se identificou como um BJ-8300.', 'The radio did not identify as a BJ-8300.'));
  FT.Escreve(Bytes('SEND ') + [1, 1] + [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
  R := Recebe(1, ESPERA_MS);
  if (R = nil) or (R[0] <> ACK) then
    raise EFalha.Create(Tr('O rádio não aceitou a cifra do protocolo.', 'The radio did not accept the protocol''s cipher.'));
  FDentro := True;
  // o firmware TEMPRA responde o estendido com 64 bytes; o de fábrica, com o tamanho que recebeu (mais de 128)
  FT.Escreve(Pacote('R', ESTENDIDO_INICIO));
  R := Recebe(4, ESPERA_MS);
  if (Length(R) <> 4) or (R[0] <> Ord('R')) then
    raise EFalha.Create(Tr('O rádio não respondeu à leitura de teste.', 'The radio did not answer the test read.'));
  if R[3] <> BLOCO then
  begin
    Recebe(R[3], ESPERA_MS);  // o resto da resposta, para o cabo não sair de sincronia
    Firmware := fnFabrica;
    raise EIncompativel.Cria(inFabrica, '');
  end;
  if Length(Recebe(BLOCO, ESPERA_MS)) <> BLOCO then
    raise EFalha.Create(Tr('O rádio não respondeu à leitura de teste.', 'The radio did not answer the test read.'));
  Firmware := fnTempra;
  // a versão (v170): "TEMPRA " e ela, até o primeiro byte que não é letra
  P := Pacote('R', VERSAO_CABO);
  FT.Escreve(P);
  R := Recebe(4 + BLOCO, ESPERA_MS);
  if (Length(R) <> 4 + BLOCO) or (R[0] <> P[0]) or (R[1] <> P[1]) or (R[2] <> P[2]) or (R[3] <> BLOCO) then
    raise EFalha.Create(Tr('O rádio não respondeu à leitura da versão.', 'The radio did not answer the version read.'));
  Versao := '';
  if CompareMem(@R[4], PAnsiChar(RawByteString('TEMPRA ')), 7) then
    for I := 11 to High(R) do
      if (R[I] > 32) and (R[I] < 127) then
        Versao := Versao + Char(R[I])
      else
        Break;
  if Versao = '' then
    Registra(Tr('Firmware: TEMPRA, sem dizer a versão.', 'Firmware: TEMPRA, without reporting its version.'))
  else
    Registra('Firmware: TEMPRA ' + Versao + '.');
  ConfereVersao(Versao, FAIXA);
end;

// Pelo Bluetooth, sem o ACK a sessão pode ter ficado aberta (o 'E' se perdeu, ou caiu no meio de uma gravação): quem a
// fecha é o silêncio, e o que viesse antes dele, os quadros do controle remoto ou outro magic, entraria nela.
procedure TCaboBJ.Sai;
begin
  FT.Escreve([Ord('E')]);
  if (Recebe(1, 500) = nil) and (FT.Velocidade = 0) then
    FT.Dorme(SILENCIO_MS);
end;

procedure TCaboBJ.Sessao(const T: ITransporte; Corpo: TProc);
begin
  FT := T;
  FDentro := False;
  try
    Entra;
    Corpo;
  finally
    if FDentro then
      Sai;
    FT := nil;
  end;
end;

function TCaboBJ.LeBloco(Endereco: Cardinal): TBytes;
var
  P, R: TBytes;
  K: Integer;
  Problema: string;
begin
  P := Pacote('R', Endereco);
  // pelo Bluetooth, duas vezes: a ESPERA_MS acaba antes de o rádio fechar a sessão
  for K := 1 to 2 do
  begin
    Envia(P);
    R := Recebe(4 + BLOCO, ESPERA_MS);
    if (Length(R) = 4 + BLOCO) and (R[0] = P[0]) and (R[1] = P[1]) and (R[2] = P[2]) and (R[3] = BLOCO) then
      Break;
    Problema := Format(Tr('O rádio não respondeu direito à leitura de %.6X.', 'The radio did not answer the read of ' +
                          '%.6X properly.'), [Endereco]);
    if (K = 2) or (FT.Velocidade > 0) then
      raise EFalha.Create(Problema);
    Registra(Problema + ' ' + Tr('Pedindo de novo...', 'Asking again...'));
    if Length(R) = 4 + BLOCO then
      Recebe(MaxInt, 300);   // era a resposta de outro pedido: a deste ainda vem, e tomaria o lugar da próxima
  end;
  Result := Copy(R, 4, BLOCO);
  if Endereco < $F000 then
    Result := Cifra(Result);
  Anda;
end;

procedure TCaboBJ.GravaBloco(Endereco: Cardinal; const Dados: TBytes);
var
  D, R: TBytes;
begin
  if Length(Dados) <> BLOCO then
    raise EArgumentException.CreateFmt('bloco de %d bytes (tem de ser %d)', [Length(Dados), BLOCO]);
  D := Dados;
  if Endereco < $F000 then
    D := Cifra(D);
  Envia(Pacote('W', Endereco) + D);
  R := Recebe(1, ESPERA_MS);
  if (R = nil) or (R[0] <> ACK) then
    raise EFalha.CreateFmt(Tr('O rádio não confirmou a gravação de %.6X.', 'The radio did not acknowledge the write of ' +
                              '%.6X.'), [Endereco]);
  Anda;
end;

function TCaboBJ.Le(Endereco, Tamanho: Cardinal): TBytes;
var
  A: Cardinal;
begin
  Result := nil;
  A := Endereco;
  while A < Endereco + Tamanho do
  begin
    Result := Result + LeBloco(A);
    Inc(A, BLOCO);
  end;
end;

end.
