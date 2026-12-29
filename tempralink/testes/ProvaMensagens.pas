unit ProvaMensagens;

{ As mensagens de Morse e de APRS pelo Bluetooth (Mensagens.pas e o laço do Remoto.pas), do TesteTempraLink: os quadros e
  os textos, e o laço inteiro contra o rádio simulado (SimuladorBJ), com o que dá errado: a tela fechada no rádio, o
  histórico apagado, um pedaço que se perde, o rádio ocupado, a ligação que cai, e os firmwares que não têm mensagens; por
  cima dele, as regras das duas janelas (Chat.pas).
  Com o mensagem.c e o morse_ble.c de verdade em volta do mesmo laço, o ProvaRadio.pas. }

interface

uses
  System.SysUtils, System.Generics.Collections, Transporte, Remoto, Mensagens, SimuladorBJ;

type
  TConfere = reference to procedure(Ok: Boolean; const Oque: string);

  { Um remoto pelo Bluetooth com o rádio simulado, e o que a janela veria. Os passos têm hora marcada, no relógio dele. }
  TCena = class
  private
    FPassos: TList<TPair<UInt64, TProc>>;
  public
    R: TRadioBJSimulado;
    T: ITransporte;
    Rem: TRemoto;
    Conversa: array[Boolean] of TConversa;
    Recomecos: Integer;
    Situacoes, Envios, Registro: string;
    constructor Create;
    destructor Destroy; override;
    procedure NovoRemoto;                          // outra ligação com o mesmo rádio
    procedure Anda;                                // os passos que já deram a hora
    procedure Aos(Ms: UInt64; const P: TProc);
    procedure Roda(Ate: UInt64);
    procedure Enche(Morse: Boolean; N: Integer);   // N mensagens no histórico do rádio
    // a conversa do app é o histórico do rádio?
    function Igual(Morse: Boolean): Boolean; overload;
    function Igual(Morse: Boolean; const Historico: TArray<TBytes>): Boolean; overload;
  end;

procedure TesteMensagens(const Confere: TConfere);

implementation

uses
  CaboBJ, BJ8300, Chat;

const
  SITUACAO: array[TSituacao] of string = ('sem ligação', 'fechada', 'abrindo', 'lendo', 'aberta', 'chegando',
                                          'fechada no rádio', 'muda', 'alheio');
  NOME_ENVIO: array[TEnvio] of string = ('nenhum', 'mandando', 'no ar', 'foi', 'ocupado', 'parou', 'texto', 'sem indicativo',
                                         'sem resposta', 'caiu');

constructor TCena.Create;
begin
  R := TRadioBJSimulado.Create;
  T := R;
  R.FilaBle := FILA_BLE;
  R.Tique := Anda;
  FPassos := TList<TPair<UInt64, TProc>>.Create;
  Conversa[False] := TConversa.Create;
  Conversa[True] := TConversa.Create;
  NovoRemoto;
end;

procedure TCena.NovoRemoto;
begin
  Rem.Free;
  Rem := TRemoto.Create;
  Rem.UmRetratoPorVez := True;
  Rem.PausaReligaMs := 0;
  Rem.OnRegistro :=
    procedure(S: string)
    begin
      Registro := Registro + S + '|';
    end;
  Rem.Mensagens.OnMensagem :=
    procedure(Morse: Boolean; M: TMensagem)
    begin
      Conversa[Morse].Entra(M);
    end;
  Rem.Mensagens.OnRecomeca :=
    procedure(Morse: Boolean)
    begin
      Conversa[Morse].Limpa;
      Inc(Recomecos);
    end;
  Rem.Mensagens.OnSituacao :=
    procedure(S: TSituacao)
    begin
      Situacoes := Situacoes + SITUACAO[S] + ' ';
    end;
  Rem.Mensagens.OnEnvio :=
    procedure(E: TEnvio)
    begin
      Envios := Envios + NOME_ENVIO[E] + ' ';
    end;
end;

destructor TCena.Destroy;
begin
  R.Tique := nil;
  Rem.Free;
  Conversa[False].Free;
  Conversa[True].Free;
  FPassos.Free;
  inherited;
end;

procedure TCena.Aos(Ms: UInt64; const P: TProc);
begin
  FPassos.Add(TPair<UInt64, TProc>.Create(Ms, P));
end;

procedure TCena.Anda;
var
  P: TProc;
begin
  while (FPassos.Count > 0) and (T.Agora >= FPassos[0].Key) do
  begin
    P := FPassos[0].Value;
    FPassos.Delete(0);
    P();
  end;
end;

procedure TCena.Roda(Ate: UInt64);
begin
  Aos(Ate, procedure begin Rem.Parar := True end);
  Rem.ExecutaReligando(
    function: ITransporte
    begin
      Result := T;
    end, True);
end;

procedure TCena.Enche(Morse: Boolean; N: Integer);
var
  K: Integer;
begin
  for K := 1 to N do
    if Morse then
      R.Chega(True, 0, 'CQ DE PY' + IntToStr(K))
    else
      R.Chega(False, 0, Format('N5CALL-%d: >ESTADO %d %s', [K mod 16, K, StringOfChar('X', K * 7 mod 80)]));
end;

function TCena.Igual(Morse: Boolean): Boolean;
begin
  Result := Igual(Morse, R.Historico[Morse]);
end;

function TCena.Igual(Morse: Boolean; const Historico: TArray<TBytes>): Boolean;
var
  K: Integer;
  M, N: TMensagem;
begin
  Result := Conversa[Morse].Total = Length(Historico);
  for K := 0 to High(Historico) do
    if Result then
    begin
      M := MensagemDoRegistro(Historico[K], Morse);
      N := Conversa[Morse][K];
      Result := (M.Texto = N.Texto) and (M.Origem = N.Origem) and (M.Quem = N.Quem) and (M.Destino = N.Destino);
    end;
end;

function Pontos(const B: TBytes): string;
var
  X: Byte;
begin
  Result := '';
  for X in B do
    if X in [33..126] then
      Result := Result + Chr(X)
    else
      Result := Result + '<' + IntToStr(X) + '>';
end;

// os registros em que o rádio guarda os textos do Morse e do APRS
function TextosDoMorse: TBytes;
begin
  SetLength(Result, 64);
  FillChar(Result[0], 64, 0);
  Move(TEncoding.ASCII.GetBytes('MRS1'#2#15#70#0'CQ')[0], Result[0], 10);
  PWord(@Result[46])^ := Soma(Result, 46);
end;

function TextosDoAprs: TBytes;
begin
  SetLength(Result, 64);
  FillChar(Result[0], 64, 0);
  Move(TEncoding.ASCII.GetBytes('APR1'#6#8#3#7#1#5'N1CALL''N2CALL-9')[0], Result[0], 16);
  Move(TEncoding.ASCII.GetBytes('N2CALL-9'#0'OI?')[0], Result[16], 12);
  PWord(@Result[62])^ := Soma(Result, 62);
end;

// As regras das duas janelas: a caixa que segue o texto do rádio, o envio, e a conversa que segue de uma ligação à outra.
procedure TesteChat(const Confere: TConfere);
var
  C: TCena;
  H: TChat;
  Chegaram: Integer;
  Antes: string;
  Liga: TProc<string>;
  V: TArray<TMensagem>;
begin
  C := TCena.Create;
  H := TChat.Create;
  try
    H.OnConversa := procedure begin Inc(Chegaram) end;
    Liga :=
      procedure(Endereco: string)
      begin
        H.Liga(C.Rem.Mensagens, Endereco);
        C.Rem.OnEstado := procedure(E: TEstadoRadio) begin H.Respondeu(C.Rem.TemMensagens, C.Rem.Versao) end;
        Chegaram := 0;
      end;
    C.R.Poe($D4000, TextosDoMorse);
    C.R.Poe($D5000, TextosDoAprs);
    C.Enche(True, 5);
    H.Aparece(True);
    Liga('AA');
    Confere((H.Ligacao = lgConectando) and not H.PodeEnviar, 'chat: conectando, ainda não envia');
    C.Aos(9000,
      procedure
      begin
        Antes := H.Texto + '|' + H.Para;
        H.Texto := 'cq, é aqui';
        H.Envia;
        H.Morse := False;
      end);
    C.Roda(14000);
    Confere(Antes = 'CQ|N2CALL-9', 'chat: as caixas começam com os textos do rádio (' + Antes + ')');
    Confere(H.Morse and (string.Join('|', C.R.NoAr) = 'CQ, E AQUI'), 'chat: com ela por ir, não se troca de conversa');
    Confere((H.Envio = evFoi) and (H.Texto = '') and (Length(H.Visiveis) = 6), 'chat: a que foi entra, e a caixa fica vazia');
    H.Desliga;
    Confere((H.Ligacao = lgNenhuma) and (Length(H.Visiveis) = 6), 'chat: desligado, a conversa continua à vista');

    C.Enche(True, 2);
    C.NovoRemoto;
    Liga('AA');
    C.Roda(C.T.Agora + 9000);
    V := H.Visiveis;
    Confere((Length(V) = 8) and (Chegaram = 2) and (V[7].Texto = 'CQ DE PY2') and (V[5].Hora <> 0) and (V[7].Hora = 0),
            Format('chat: de volta ao mesmo rádio, só vêm as que faltam (%d)', [Chegaram]));
    Confere(H.Texto = 'CQ', 'chat: e a caixa vazia volta a ter o texto do rádio');
    H.Desliga;

    C.R.ApagaHistorico(True);
    C.Enche(True, 9);
    C.NovoRemoto;
    Liga('AA');
    C.Roda(C.T.Agora + 9000);
    Confere(Length(H.Visiveis) = 9, Format('chat: apagado no rádio com a ligação desfeita, começa de novo (%d)', [Length(H.Visiveis)]));
    H.Desliga;

    H.Texto := 'MEU';
    C.NovoRemoto;
    Liga('BB');
    Confere(H.Visiveis = nil, 'chat: em outro rádio, a conversa é outra');
    C.Roda(C.T.Agora + 9000);
    Confere((Length(H.Visiveis) = 9) and (H.Texto = 'MEU'), 'chat: e o que a pessoa escreveu fica');
    H.Morse := False;
    Confere(H.Texto = 'OI?', 'chat: cada conversa com a caixa dela');
    H.Desliga;
  finally
    C.Free;
    H.Free;
  end;
end;

procedure TesteMensagens(const Confere: TConfere);

  function Uma(Morse: Boolean; Quem: Byte; const Texto: string; const Para: string = ''; const Numero: string = ''): string;
  var
    R: TRadioBJSimulado;
    T: ITransporte;
    M: TMensagem;
  begin
    R := TRadioBJSimulado.Create;
    T := R;
    R.Chega(Morse, Quem, Texto, Para, Numero);
    M := MensagemDoRegistro(R.Historico[Morse][0], Morse);
    Result := Format('%d|%s|%s|%s|%s|%s', [Ord(M.Quem), M.Origem, M.Destino, M.Texto, M.Numero, M.Confirma]);
  end;

  procedure Le(const Oque, Tem, Quer: string);
  begin
    Confere(Tem = Quer, 'mensagens: ' + Oque + ' (' + Tem + ')');
  end;

var
  C: TCena;
  Q: TArray<TBytes>;
  I: Integer;
  S: string;
  V: TArray<TMensagem>;
  B: TBytes;
  X: TTextosDoRadio;
  Era: Boolean;

begin
  // o que cada registro diz
  Le('a para mim', Uma(False, 1, 'N2CALL-9> BOM DIA', 'N2CALL-9', '42'), '1|N2CALL-9||BOM DIA|42|');
  Le('a confirmação', Uma(False, 1, 'N2CALL-9> ACK 7', 'N2CALL-9'), '1|N2CALL-9||ACK 7||7');
  Le('o "ACK" de quem o escreveu numa mensagem com número', Uma(False, 1, 'N2CALL> ACK 7', 'N2CALL', '3'), '1|N2CALL||ACK 7|3|');
  Le('entre outros', Uma(False, 0, 'N5CALL>N6CALL-1: OI: TUDO?'), '0|N5CALL|N6CALL-1|OI: TUDO?||');
  Le('a posição, com > no texto', Uma(False, 0, 'N5CALL-3: 23 18.07S 046 35.59W CAR > 45KM/H'),
     '0|N5CALL-3||23 18.07S 046 35.59W CAR > 45KM/H||');
  Le('a minha com destino', Uma(False, 2, 'TO N2CALL-9: TO BE: OR', 'N2CALL-9', '12'), '2||N2CALL-9|TO BE: OR|12|');
  Le('a minha sem destino', Uma(False, 2, 'QRV 145.570'), '2|||QRV 145.570||');
  Le('a do Morse', Uma(True, 0, 'CQ CQ DE N1CALL: K>'), '0|||CQ CQ DE N1CALL: K>||');
  Le('a minha do Morse', Uma(True, 2, 'CQ'), '2|||CQ||');

  // os quadros
  Q := QuadrosDoEnvio(9, False, 'N2CALL-9', 'BOM DIA, TUDO CERTO?');
  Confere((Length(Q) = 3) and (Length(Q[0]) = 20) and (Length(Q[2]) = 20), 'mensagens: o envio em pedaços de 20 bytes');
  Le('o primeiro pedaço', Pontos(Copy(Q[0], 0, 19)), '~M<9><0><142>N2CALL-9<32>BOM<32>D');
  Le('o último pedaço', Pontos(Copy(Q[2], 0, 19)), '~M<9><156><129>?' + '<0><0><0><0><0><0><0><0><0><0><0><0><0>');
  Q := QuadrosDoEnvio(1, True, 'NADA', StringOfChar('E', 37));
  Confere((Length(Q) = 3) and (Q[0][4] = 14) and (Q[2][3] = 28 or $80) and (Q[2][4] = 9),
          'mensagens: o do Morse, sem destino, com 37 letras');
  Le('o de desistir', Pontos(Copy(QuadroDesiste(9), 0, 5)), '~M<9><255><0>');
  Confere(Length(QuadroDesiste(9)) = 20, 'mensagens: o de desistir tem 20 bytes');
  Le('o pedido', Pontos(QuadroConversa(CONVERSA_MORSE or CONVERSA_TUDO, 5, 6)), '~H<9><5><6><0><218>');
  B := [1, Ord('~'), Ord('k'), 2, 3, 4, 0];
  B[6] := Byte(126 + 107 + 9);
  Confere((TamanhoDoQuadro(B, 1) = 6) and (TamanhoDoQuadro(Copy(B, 0, 6), 1) = -1), 'mensagens: o tamanho do quadro que chega');
  B[6] := 0;
  Confere((TamanhoDoQuadro(B, 1) = 0) and (TamanhoDoQuadro([126, 83, 0], 0) = 0), 'mensagens: a soma errada não vale');

  // o que se digita
  Le('o texto do Morse', TextoParaMandar(True, 'Olá, amanhã às 8! “ok” – 73…'), 'OLA, AMANHA AS 8! "OK" - 73...');
  Le('o que não existe em Morse sai', TextoParaMandar(True, 'A#B%C{D}E~F_G'), 'ABCDEFG');
  Le('o texto do APRS', TextoParaMandar(False, 'Olá {você} | ção~ Ñ#%'), 'Ola voce}  cao N#%');
  Confere(Length(TextoParaMandar(False, StringOfChar('a', 50))) = MENSAGEM_MAX, 'mensagens: até 37 letras');
  Le('o destino', DestinoParaMandar(' n2call-15 extra'), 'N2CALL-15');

  // os textos gravados, do rádio que os tem e do que nunca gravou
  B := TextosDoMorse;
  X := LeTextosDoRadio(B, TextosDoAprs);
  Le('os textos gravados', X.Morse + '|' + X.Aprs + '|' + X.Destino + '|' + X.Indicativo, 'CQ|OI?|N2CALL-9|N1CALL');
  B[47] := B[47] xor 1;
  X := LeTextosDoRadio(B, nil);
  Le('os textos de um registro que não confere', X.Morse + X.Aprs + X.Destino + X.Indicativo, '');

  // o laço: abre a tela, lê o histórico, recebe, manda, a confirmação casa, e fecha
  C := TCena.Create;
  try
    C.Enche(False, 40);
    C.R.Poe($D4000, TextosDoMorse);
    C.R.Poe($D5000, TextosDoAprs);
    C.Aos(6000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(24000, procedure begin C.R.Chega(False, 1, 'N2CALL-9> TUDO BEM?', 'N2CALL-9', '5') end);
    C.Aos(25000,
      procedure
      begin
        Confere(C.Rem.Mensagens.Manda(False, 'N2CALL-9', 'Tudo, e ai?') and not C.Rem.Mensagens.Manda(False, '', 'OUTRA'),
                'mensagens: uma de cada vez');
      end);
    C.Aos(31000, procedure begin C.R.Chega(False, 1, 'N2CALL-9> ACK 1', 'N2CALL-9') end);
    C.Aos(33000, procedure begin C.Rem.Mensagens.Fecha end);
    C.Aos(36000, procedure begin Era := C.R.MsgAberta; C.R.Retratos := 0 end);
    C.R.Retrato := TBytes.Create(1);
    C.Roda(38000);
    Confere(C.Rem.TemMensagens and (C.Rem.Mensagens.Textos.Morse = 'CQ') and (C.Rem.Mensagens.Textos.Indicativo = 'N1CALL'),
            'mensagens: a conexão lê os textos gravados');
    Confere(C.Igual(False) and (C.Conversa[False].Total = 43) and (C.Recomecos = 0),
            Format('mensagens: o histórico inteiro, o que chegou e o que foi, na ordem (%d)', [C.Conversa[False].Total]));
    V := C.Conversa[False].Visiveis(False);
    Confere((Length(V) = 2) and (V[0].Texto = 'TUDO BEM?') and (V[1].Quem = qmMinha) and V[1].Entregue and
            (V[1].Destino = 'N2CALL-9') and (Length(C.Conversa[False].Visiveis(True)) = 43),
            'mensagens: sem as posições e os status, só as mensagens, e a minha confirmada');
    Confere((V[0].Hora > 0) and (V[1].Hora > 0) and (C.Conversa[False][39].Hora = 0),
            'mensagens: a hora só nas que chegam com a conversa aberta');
    Le('o envio', C.Envios, 'mandando no ar foi ');
    Le('as situações', C.Situacoes, 'fechada abrindo lendo aberta abrindo aberta fechada sem ligação ');
    Confere((C.R.NoAr[0] = 'N2CALL-9 Tudo, e ai?') and (Length(C.R.NoAr) = 1), 'mensagens: o que foi ao ar');
    Confere(not Era and (C.R.Retratos > 0), 'mensagens: a tela fecha no rádio, e a dele volta a vir');
    Confere(not C.R.Lixo and (C.R.Perdidas = 0) and not C.R.NaSessao, 'mensagens: nada fora do protocolo, e a fila aguenta');
  finally
    C.Free;
  end;

  // fechada no rádio (o EXIT): não reabre sozinha; de novo pela janela, sem repetir nada. E um pedaço que se perde
  C := TCena.Create;
  try
    C.Enche(True, 5);
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(4500, procedure begin C.R.PerdePedaco := 6 end);
    C.Aos(10000, procedure begin C.R.MsgAberta := False end);
    C.Aos(15000, procedure begin S := C.Situacoes; Era := C.R.MsgAberta; C.Enche(True, 2); C.Rem.Mensagens.Abre(True) end);
    C.Roda(20000);
    Le('fechada no rádio', S, 'fechada abrindo lendo aberta fechada no rádio ');
    Confere(not Era and C.Igual(True) and (C.Conversa[True].Total = 7) and (C.Recomecos = 0),
            Format('mensagens: a reabertura continua de onde parou (%d)', [C.Conversa[True].Total]));
    Confere(not C.R.MsgAberta and not C.R.NaSessao, 'mensagens: o fim do remoto fecha a tela que ele abriu');
  finally
    C.Free;
  end;

  // apagado no rádio, com mais mensagens depois do que antes
  C := TCena.Create;
  try
    C.Enche(False, 3);
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(9000, procedure begin C.R.ApagaHistorico(False); C.Enche(False, 9) end);
    C.Roda(16000);
    Confere(C.Igual(False) and (C.Conversa[False].Total = 9) and (C.Recomecos = 1), 'mensagens: apagado no rádio, começa de novo');
  finally
    C.Free;
  end;

  // de uma tela para a outra, e de volta
  C := TCena.Create;
  try
    C.Enche(False, 4);
    C.Enche(True, 6);
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(9000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(14000, procedure begin C.R.Chega(False, 0, 'N5CALL>N6CALL: OI'); C.Rem.Mensagens.Abre(False) end);
    C.Roda(20000);
    Confere(C.Igual(False) and C.Igual(True) and (C.Recomecos = 0) and (C.Conversa[False].Total = 5),
            'mensagens: cada tela com o histórico dela, e na volta só o que falta');
  finally
    C.Free;
  end;

  // a tela que o rádio já tinha aberta fica aberta
  C := TCena.Create;
  try
    C.R.MsgAberta := True;
    C.R.MsgMorse := True;
    C.Enche(True, 2);
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(8000, procedure begin C.Rem.Mensagens.Fecha end);
    C.Roda(12000);
    Confere(C.Igual(True) and C.R.MsgAberta, 'mensagens: a tela que já estava aberta no rádio fica aberta');
  finally
    C.Free;
  end;

  // os envios que não vão: ocupado, sem o indicativo, parado no meio, sem resposta e com a ligação caindo
  C := TCena.Create;
  try
    C.R.TxMs := 6000;
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(7000, procedure begin C.R.Ocupado := True; C.Rem.Mensagens.Manda(False, '', 'A') end);
    C.Aos(14000, procedure begin C.R.Ocupado := False; C.R.Indicativo := False; C.Rem.Mensagens.Manda(False, '', 'B') end);
    C.Aos(16000, procedure begin C.R.Indicativo := True; C.Rem.Mensagens.Manda(False, '', 'C') end);
    C.Aos(18000, procedure begin C.Rem.Mensagens.Desiste end);
    C.Aos(21000, procedure begin C.Rem.Mensagens.Manda(False, '', 'D') end);
    C.Aos(30000, procedure begin C.R.Ocupado := True; C.Rem.Mensagens.Manda(False, '', 'E'); C.Rem.Mensagens.Desiste end);
    C.Aos(32000, procedure begin S := C.Situacoes end);
    C.Roda(34000);
    Le('os envios que não vão', C.Envios, 'mandando ocupado mandando sem indicativo mandando no ar parou mandando no ar foi ' +
       'mandando parou ');
    Confere((Length(C.R.NoAr) = 1) and C.Igual(False), 'mensagens: só o que foi entra na conversa');
    Le('e a tela volta depois do que foi ao ar', S, 'fechada abrindo aberta abrindo aberta abrindo aberta ');
  finally
    C.Free;
  end;
  C := TCena.Create;
  try
    C.Aos(4000, procedure begin C.Rem.Mensagens.Manda(True, '', 'CQ') end);     // sem a conversa aberta: da tela principal
    C.Aos(8000, procedure begin C.R.TxMs := 60000; C.Rem.Mensagens.Manda(True, '', 'CQ') end);
    C.Aos(9000, procedure begin C.Rem.Parar := True end);
    C.Roda(30000);
    Le('o remoto que acaba com a mensagem no ar', C.Envios, 'mandando no ar foi mandando no ar parou ');
    Confere((Length(C.R.NoAr) = 1) and not C.R.MsgAberta and not C.R.NaSessao, 'mensagens: ela para no rádio também');
  finally
    C.Free;
  end;
  C := TCena.Create;
  try
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(True) end);
    C.Aos(6000, procedure begin C.R.TxMs := 60000; C.Rem.Mensagens.Manda(True, '', 'CQ') end);
    C.Aos(8000, procedure begin C.R.Mudo := True end);
    C.Aos(13500,
      procedure
      begin
        S := C.Envios;
        Confere(not C.Rem.Mensagens.Manda(True, '', 'OUTRA'), 'mensagens: sem ligação, nada se manda');
        C.Rem.Parar := True;
      end);
    C.Roda(30000);
    Le('a ligação que cai', S, 'mandando no ar caiu ');
  finally
    C.Free;
  end;

  // o rádio que não atende (outra tela), e o histórico com outros dados
  C := TCena.Create;
  try
    C.R.MsgMuda := True;
    C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(False) end);
    C.Aos(12000, procedure begin C.R.MsgMuda := False; C.R.MsgAlheio := True end);
    C.Roda(16000);
    Le('o rádio em outra tela', C.Situacoes, 'fechada abrindo muda abrindo alheio fechada sem ligação ');
  finally
    C.Free;
  end;

  // os que não têm mensagens: o firmware de antes e o cabo
  for I := 0 to 1 do
  begin
    C := TCena.Create;
    try
      if I = 0 then
        C.R.Versao := 'V4.7T'
      else
        C.R.FilaBle := 0;
      C.Aos(4000, procedure begin C.Rem.Mensagens.Abre(False); C.Rem.Mensagens.Manda(False, '', 'OI') end);
      C.Roda(8000);
      Confere((C.R.Pedidos = 0) and not C.R.Lixo and (C.R.NoAr = nil) and (C.Rem.TemMensagens = (I = 1)),
              'mensagens: nada disto vai ' + TArray<string>.Create('ao firmware de antes', 'pelo cabo')[I]);
    finally
      C.Free;
    end;
  end;

  TesteChat(Confere);
end;

end.
