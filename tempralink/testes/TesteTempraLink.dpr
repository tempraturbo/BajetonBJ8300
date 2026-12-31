program TesteTempraLink;

{ Os testes do Tempra Link do BJ-8300, sem rádio: o menu, a cifra, a leitura pelo cabo contra o rádio simulado e
  contra o que o driver do CHIRP lê da mesma memória (testes/fixtures.py gera), a gravação (que o fixtures.py confere
  depois pelo driver), as recusas (firmware de fábrica, rádio mudo, conflito, firmware que não guarda), o backup, o CSV,
  o logo e o controle remoto (o protocolo, o leitor e o laço, contra o simulador).
  Uso: TesteTempraLink.exe <pasta tempralink> }

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.IOUtils, System.ZLib, System.Math, System.StrUtils, System.RegularExpressions,
  Idioma, Transporte, CaboBJ, Ajustes, BJ8300, Csv, Logo, LogoFormato, Remoto, TelaBJ, SimuladorBJ, GravadorBJ,
  SimuladorUpdate, Atualizacao, Compatibilidade, Guardados, SomRoger, System.DateUtils, ProvaMensagens, ProvaRadio,
  Bluetooth, RegrasAnuncio in 'celular\RegrasAnuncio.pas';

var
  Pasta: string;
  Erros: Integer;
  Menu: TMenu;

procedure Confere(Ok: Boolean; const Oque: string); forward;

// Quando o app do celular pode mostrar um anúncio (celular\RegrasAnuncio.pas).
procedure TesteAnuncios;
var
  R: TRegrasAnuncio;
  T: TDateTime;
begin
  T := EncodeDateTime(2026, 12, 22, 12, 0, 0, 0);
  R := Default(TRegrasAnuncio);
  R.Aberturas := 1;
  Confere(not R.PodeMostrar(T), 'anúncios: nenhum na primeira abertura');
  R.Aberturas := 2;
  Confere(not R.PodeMostrar(T), 'anúncios: nenhum na segunda');
  R.Aberturas := 3;
  Confere(R.PodeMostrar(T), 'anúncios: da terceira em diante, sim');
  R.Ultimo := T;
  Confere(not R.PodeMostrar(IncSecond(T, 179)) and R.PodeMostrar(IncSecond(T, 180)), 'anúncios: 3 minutos entre dois');
  R.ViuVideo(T);
  Confere(R.SemAnuncios(IncSecond(T, 86399)) and not R.PodeMostrar(IncHour(T, 23)) and R.PodeMostrar(IncHour(T, 24)),
          'anúncios: o vídeo dá 24 h sem eles');
  R.ViuVideo(IncHour(T, 10));
  Confere(R.SemAnuncios(IncHour(T, 47)) and not R.SemAnuncios(IncHour(T, 48)), 'anúncios: dois vídeos somam 48 h');
  R.ViuVideo(IncHour(T, 100));
  Confere(R.SemAnuncios(IncHour(T, 123)) and not R.SemAnuncios(IncHour(T, 124)),
          'anúncios: um vídeo depois de vencido conta de agora');
end;

function Iguais(const A, B: TBytes): Boolean;
begin
  Result := (Length(A) = Length(B)) and ((Length(A) = 0) or CompareMem(@A[0], @B[0], Length(A)));
end;

procedure Confere(Ok: Boolean; const Oque: string);
begin
  if Ok then
    Writeln('ok     ', Oque)
  else
  begin
    Writeln('FALHOU ', Oque);
    Inc(Erros);
  end;
end;

// As áreas no formato do fixtures.py: endereço e tamanho (4 bytes cada) e os dados, uma atrás da outra.
procedure CarregaAreas(R: TRadioBJSimulado; const Arquivo: string);
var
  B: TBytes;
  P: Integer;
  E, T: Cardinal;
begin
  B := TFile.ReadAllBytes(Arquivo);
  P := 0;
  while P < Length(B) do
  begin
    E := PCardinal(@B[P])^;
    T := PCardinal(@B[P + 4])^;
    R.Poe(E, Copy(B, P + 8, T));
    Inc(P, 8 + Integer(T));
  end;
end;

procedure SalvaAreas(R: TRadioBJSimulado; const Arquivo: string);
var
  S: TBytesStream;
  A: TArea;
begin
  S := TBytesStream.Create;
  try
    for A in AREAS do
    begin
      S.WriteData(A.Endereco);
      S.WriteData(A.Tamanho);
      S.WriteBuffer(R.Pega(A.Endereco, A.Tamanho), A.Tamanho);
    end;
    S.SaveToFile(Arquivo);
  finally
    S.Free;
  end;
end;

{ Cada área do rádio simulado igual à que a memória quer gravar, menos a calibração (que não se grava) e os bytes do
  bloco 0xB080 depois dos 25 que o rádio usa (a leitura traz ali a sobra do buffer do cabo). A primeira diferença vai
  para a saída. }
function RadioComoAMemoria(R: TRadioBJSimulado; M: TMemoriaBJ8300): Boolean;
var
  A, I: Integer;
  NoRadio, Quer: TBytes;
begin
  for A := 0 to High(AREAS) do
  begin
    if A = AREA_CALIBRACAO then
      Continue;
    NoRadio := R.Pega(AREAS[A].Endereco, AREAS[A].Tamanho);
    Quer := M.Atual(A);
    for I := 0 to High(Quer) do
      if (NoRadio[I] <> Quer[I]) and not ((AREAS[A].Endereco = $B000) and (I >= $99) and (I < $C0)) then
      begin
        Writeln(Format('       %.6X: no rádio %.2X, e devia ser %.2X', [AREAS[A].Endereco + Cardinal(I), NoRadio[I],
                                                                       Quer[I]]));
        Exit(False);
      end;
  end;
  Result := True;
end;

function NovoRadio: TRadioBJSimulado;
begin
  Result := TRadioBJSimulado.Create;
  CarregaAreas(Result, TPath.Combine(Pasta, 'testes\radio.bin'));
end;

// lê o rádio para uma memória nova
function Le(R: ITransporte): TMemoriaBJ8300;
var
  C: TCaboBJ;
  M: TMemoriaBJ8300;
begin
  M := TMemoriaBJ8300.Create(Menu);
  C := TCaboBJ.Create;
  try
    C.Sessao(R, procedure begin M.LeDoRadio(C) end);
  finally
    C.Free;
  end;
  Result := M;
end;

procedure TesteMenu;
var
  P: TPasta;
  It: TItem;
  Itens: Integer;
  Ok: Boolean;
  V, W: Integer;
begin
  Itens := 0;
  Ok := True;
  for P in Menu.Pastas do
    for It in P.Itens do
    begin
      Inc(Itens);
      Ok := Ok and (Length(It.Valores) >= 2);
      for V := 0 to High(It.Valores) do
        for W := V + 1 to High(It.Valores) do
          Ok := Ok and (It.Valores[V].Texto <> It.Valores[W].Texto);
    end;
  // v210: 109, com os 3 do manipulador
  Confere((Menu.Pastas.Count = 17) and (Itens = 109), Format('menu: %d pastas e %d itens', [Menu.Pastas.Count, Itens]));
  It := Menu.Item('STYLE', 'THEME', '-');
  Confere((It <> nil) and (Length(It.Valores) = 8) and (It.Valores[0].Texto = 'GREEN') and (It.Valores[7].Texto = 'NIGHT') and
          (Length(Menu.Item('STYLE', 'FREQ COLOR', '-').Valores) = 4) and
          (Menu.Item('STYLE', 'S-METER', '-').Valores[2].Texto = 'SOLID'),
          'menu: a pasta STYLE, com o THEME, o FREQ COLOR e o S-METER (v206)');
  Confere(Ok, 'menu: todo item com dois valores ou mais, de textos diferentes');
  It := Menu.Item('SYSTEM', 'KEYPAD', '-');
  Confere((It <> nil) and (Length(It.Valores) = 3) and (It.Valores[0].Texto = 'BJ-8300') and (It.Valores[1].Texto = 'HF123D') and
          (It.Valores[2].Texto = 'BJ-7800') and PerguntaDoItem(It, 'BJ-7800').Contains('BJ-7800') and
          PerguntaDoItem(It, 'HF123D').Contains('HF123D') and PerguntaDoItem(It, 'BJ-8300').Contains('BJ-8300') and
          (PerguntaDoItem(Menu.Item('SYSTEM', 'BLUETOOTH', '-'), 'ON') = ''),
          'menu: o KEYPAD na pasta SYSTEM, BJ-8300, HF123D e BJ-7800, e só ele pergunta antes (v207, v210)');
  It := Menu.Item('MORSE', 'QSK DELAY', '-');
  Confere((It <> nil) and (Length(It.Valores) = 6) and (It.Valores[2].Texto = '200 MS') and
          (Menu.Item('MORSE', 'TX MODE', '-').Valores[1].Texto = 'CW') and
          (Length(Menu.Item('MORSE', 'TX REVERSE', '-').Valores) = 2) and (Menu.Item('MORSE', 'TX KEYER', '-') = nil),
          'menu: do manipulador, o que o rádio guarda (v210)');
  It := Menu.Item('WATCH', 'RX WAKE', '-');
  Confere((It <> nil) and (Length(It.Valores) = 2) and (It.Valores[0].Texto = 'OFF') and (It.Valores[1].Texto = 'ON'),
          'menu: o RX WAKE na pasta WATCH, OFF e ON (v204)');
  It := Menu.Item('SCAN', 'THRESHOLD', '-');
  Confere((Length(It.Valores) = 9) and (It.Valores[0].Texto = 'S1') and (It.Valores[8].Texto = 'S9'),
          'menu: o THRESHOLD na pasta SCAN, de S1 a S9 (v167)');
  // v198: o QUICK ACCESS, as 5 vagas na KEYS (de NONE a WATERFALL, no registro de 0xDC000) e a opção das laterais
  It := Menu.Item('KEYS', 'QUICK ACCESS 5', '-');
  Confere((It <> nil) and (Length(It.Valores) = 28) and (It.Valores[0].Texto = 'NONE') and
          (It.Valores[20].Texto = 'FLASHLIGHT') and (It.Valores[26].Texto = 'WATERFALL') and (It.Valores[27].Texto = 'STYLE'),
          'menu: as 5 vagas do QUICK ACCESS na KEYS (v198; v199: a FLASHLIGHT, o NOAA e o RADIO; v206: a STYLE no fim)');
  It := Menu.Item('KEYS', 'PF3', '-');
  Confere((It <> nil) and (Length(It.Valores) = 11) and (It.Valores[9].Texto = 'QUICK ACCESS') and
          (It.Valores[10].Texto = 'BAND'),
          'menu: o QUICK ACCESS nas laterais (v198), todas as funções em todas (v200) e a BAND (v210)');
  It := Menu.Item('KEYS', 'PF3 LONG', '-');
  Confere((It <> nil) and (Length(It.Valores) = 12) and (It.Valores[0].Texto = 'RADIO') and
          (It.Valores[7].Texto = 'MONITOR') and (It.Valores[11].Texto = 'PTTC') and
          (Menu.Item('KEYS', 'PF2 LONG', '-') <> nil) and
          (Menu.Item('KEYS', 'PF2 LONG', '-').Valores[11].Texto = 'PTTB'),
          'menu: os longos com as funções das outras laterais e o PTTB e o PTTC (v200)');
  Confere((Menu.Vfos[0] = $8000) and (Menu.Vfos[2] = $D3004) and (Length(Menu.Registros) = 5) and
          (Length(Menu.Textos) = 4), 'menu: os VFOs, os registros e os textos');
end;

procedure TesteCifra;
var
  B: TBytes;
  I: Integer;
begin
  SetLength(B, 256);
  for I := 0 to 255 do
    B[I] := I;
  Confere(Iguais(Cifra(Cifra(B)), B), 'cifra: duas vezes volta ao que era');
  // "CO 7": o primeiro byte com C (0x43), o terceiro nunca (a chave é espaço), e 0, FF e a própria chave passam iguais
  Confere((Cifra([$41, $41, $41, $41])[0] = $02) and (Cifra([$41, $41, $41, $41])[2] = $41) and
          (Cifra([0, $FF, $43, $BC])[0] = 0) and (Cifra([$43, 0, 0, 0])[0] = $43) and (Cifra([$BC, 0, 0, 0])[0] = $BC),
          'cifra: a regra do _crypt do CHIRP');
end;

function BandaRadio(const S: string): TBandaRadio;
begin
  for Result := Low(TBandaRadio) to High(TBandaRadio) do
    if BANDAS_RADIO[Result] = S then
      Exit;
  raise Exception.Create('banda do rádio ' + S);
end;

// o que o driver do CHIRP leu da mesma memória (esperado.txt), linha a linha
procedure TesteLeitura;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  Linha: string;
  C: TArray<string>;
  Ca: TCanal;
  Mr: TMemoriaRadio;
  It: TItem;
  Certos, Falhas: Integer;

  procedure Bate(Ok: Boolean; const L: string);
  begin
    if Ok then
      Inc(Certos)
    else
    begin
      Inc(Falhas);
      Writeln('  difere: ', L);
    end;
  end;

begin
  R := NovoRadio;
  T := R;
  M := Le(T);
  try
    Confere(not R.Lixo and (R.Sessoes = 1) and not R.NaSessao, 'leitura: uma sessão, fechada, sem byte fora do protocolo');
    Confere(R.Lidos = BlocosDaLeitura + 2, Format('leitura: %d blocos (e os de teste e da versão do firmware)', [R.Lidos]));
    Certos := 0;
    Falhas := 0;
    for Linha in TFile.ReadAllLines(TPath.Combine(Pasta, 'testes\esperado.txt'), TEncoding.UTF8) do
    begin
      C := Linha.Split([#9]);
      case C[0][1] of
        'C':
          begin
            Ca := M.Canal(StrToInt(C[1]));
            if C[2] = '-' then
              Bate(not Ca.Existe, Linha)
            else
              Bate(Ca.Existe and (Ca.Nome = C[2]) and (Ca.RX = Cardinal(StrToInt(C[3]))) and
                   (Ca.TX = Cardinal(StrToInt(C[4]))) and (TomTexto(Ca.TomRX) = C[5]) and (TomTexto(Ca.TomTX) = C[6]) and
                   (Ord(Ca.Potencia) = StrToInt(C[7])) and (Ord(Ca.Estreito) = StrToInt(C[8])) and
                   (Ord(Ca.Varre) = StrToInt(C[9])) and (Ord(Ca.BCL) = StrToInt(C[10])) and
                   (Ord(Ca.AM) = StrToInt(C[11])) and (Ca.Encrypt = StrToInt(C[12])) and
                   (Ca.Scramble = StrToInt(C[13])) and (Ca.Scode = StrToInt(C[14])) and
                   (Ca.PttId = StrToInt(C[15])) and (Ca.Bancos = StrToInt(C[16])), Linha);
          end;
        'A':
          begin
            It := Menu.Item(C[1], C[2], C[3][1]);
            Bate((It <> nil) and (M.Valor(It) = StrToInt(C[4])), Linha);
          end;
        'B':   // o ligado no A, no B e na C (V4.4T)
          Bate((M.BancoNome(StrToInt(C[1])) = C[2]) and (Ord(M.BancoAtivo(StrToInt(C[1]), 0)) = StrToInt(C[3])) and
               (Ord(M.BancoAtivo(StrToInt(C[1]), 1)) = StrToInt(C[4])) and
               (Ord(M.BancoAtivo(StrToInt(C[1]), 2)) = StrToInt(C[5])) and
               (M.CanaisNoBanco(StrToInt(C[1])) = StrToInt(C[6])), Linha);
        'T':
          Bate(M.Texto(C[1]) = C[2], Linha);
        'D':
          Bate(M.GrupoDtmf(StrToInt(C[1])) = C[2], Linha);
        'F':
          Bate((M.Frequencia(StrToInt(C[1])) = Cardinal(StrToInt(C[2]))) and
               (M.Offset(StrToInt(C[1])) = Cardinal(StrToInt(C[3]))), Linha);
        'R':
          begin
            Mr := M.MemoriaRadio(BandaRadio(C[1]), StrToInt(C[2]));
            if C[3] = '-' then
              Bate(not Mr.Existe, Linha)
            else
              Bate(Mr.Existe and (Mr.Freq = Cardinal(StrToInt(C[3]))) and (Mr.Nome = C[4]) and
                   ((Mr.Banda <> brSSB) or (Mr.Largura = StrToInt(C[5])) and (Mr.Bfo = StrToInt(C[6]))), Linha);
          end;
      end;
    end;
    Confere((Falhas = 0) and (Certos > 100), Format('leitura igual à do driver do CHIRP: %d linhas certas, %d erradas',
                                                    [Certos, Falhas]));
    Confere(not M.Mudou and not M.PodeDesfazer, 'leitura: nada mudado');
  finally
    M.Free;
  end;
end;

procedure Escolhe(M: TMemoriaBJ8300; const Pasta, Nome: string; Lado: Char; const Texto: string);
var
  It: TItem;
  V: Integer;
begin
  It := Menu.Item(Pasta, Nome, Lado);
  for V := 0 to High(It.Valores) do
    if It.Valores[V].Texto = Texto then
    begin
      M.PoeValor_(It, V);
      Exit;
    end;
  raise Exception.CreateFmt('%s > %s não tem %s', [Pasta, Nome, Texto]);
end;

{ As mudanças que o fixtures.py confere pelo driver depois (confere(), a mesma lista lá). }
procedure Muda(M: TMemoriaBJ8300);
var
  C: TCanal;
  T: Word;
  R: TMemoriaRadio;
begin
  M.Guarda;
  C := Default(TCanal);
  C.Numero := 10;
  C.Existe := True;
  C.Nome := 'TESTE 10';
  C.RX := 43950000;
  C.TX := 43450000;
  TomDeTexto('D023N', T);
  C.TomRX := T;
  C.TomTX := 885;
  C.Potencia := ptMedia;
  C.Estreito := True;
  C.Varre := True;
  C.BCL := True;
  C.Encrypt := 2;
  C.Scramble := SCRAMBLES[4];  // 3000 Hz
  C.Scode := 3;
  C.PttId := 1;
  C.Bancos := 1 or 1 shl 4 or 1 shl 15;
  M.PoeCanal(C);
  M.ApagaCanal(2);
  M.PoeBancoNome(4, 'NOVO');
  M.PoeBancoAtivo(4, True);
  M.PoeBancoAtivo(2, False, 1);   // V4.4T: o banco 3 sai do B e entra na C (o driver confere)
  M.PoeBancoAtivo(2, True, 2);
  Escolhe(M, 'SQL', 'NORMAL LEVEL', '-', '7');
  Escolhe(M, 'SQL', 'MODE', '-', 'VOICE');        // v190: o registro XTR1 (0xDC000)
  Escolhe(M, 'SQL', 'VOICE LEVEL', '-', '35 DB'); // v197: a posição 3, o mesmo byte do "3" de antes
  Escolhe(M, 'SCAN', 'RESUME TIME', '-', '10 S');
  Escolhe(M, 'SCAN', 'SCAN LAMP', '-', 'ON');     // o mesmo byte do STOP BEEP, que fica ligado
  Escolhe(M, 'TX', 'TX TIMEOUT', '-', '30S');
  Escolhe(M, 'AUDIO', 'EXPANDER', '-', 'HIGH');
  Escolhe(M, 'AUDIO', 'EQ BASS', '-', '+3 DB');
  Escolhe(M, 'WATCH', 'WATCH', '-', 'SINGLE');
  Escolhe(M, 'CHANNEL', 'STEP', 'C', '12.5K');
  Escolhe(M, 'CHANNEL', 'TX POWER', 'B', 'LOW');
  Escolhe(M, 'MORSE', 'SPEED', '-', '25 WPM');
  Escolhe(M, 'APRS (SMS)', 'PATH', '-', 'NONE');
  Escolhe(M, 'SCAN', 'THRESHOLD', '-', 'S6');
  M.PoeTexto('CALLSIGN', 'NOCALL');
  M.PoeTexto('MORSE MESSAGE', 'TESTE 73');
  M.PoeFrequencia(0, 14555000);
  M.PoeFrequencia(2, 43300000);
  M.PoeOffset(2, 600);
  M.PoeGrupoDtmf(1, '9876');
  // as memórias do rádio de AM, FM e SSB
  R := M.MemoriaRadio(brFM, 2);
  R.Existe := True;
  R.Freq := 9850;
  R.Nome := 'NOVA FM';
  M.PoeMemoriaRadio(R);
  M.ApagaMemoriaRadio(brAM, 2);
  R := M.MemoriaRadio(brSSB, 1);
  R.Nome := 'QSO 7100';
  R.Bfo := 200;
  M.PoeMemoriaRadio(R);
end;

procedure TesteGravacao;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  C: TCaboBJ;
  E: Cardinal;
  SoOsCanais: Boolean;
  Proximo: Cardinal;
begin
  R := NovoRadio;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    Muda(M);
    Confere(M.Mudou and M.PodeDesfazer, 'gravação: as mudanças aparecem');
    Confere(M.Canal(10).Existe and (M.Canal(10).Bancos = 1 or 1 shl 4 or 1 shl 15) and not M.Canal(2).Existe and
            (M.CanaisNoBanco(0) = 2) and (M.BancoNome(4) = 'NOVO'), 'gravação: o canal novo nos bancos, o apagado fora');
    M.PreparaGravacao;
    Confere(Menu.Item('WATCH', 'MULTI WATCH').Valores[M.Valor(Menu.Item('WATCH', 'MULTI WATCH'))].Texto = 'OFF',
            'gravação: com o WATCH em SINGLE, o MULTI WATCH desliga (a regra do driver)');
    Confere(M.MudouBancos, 'gravação: mexeu nos bancos (o rádio pede para ser desligado)');
    R.Gravados.Clear;
    C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    M.Gravou;
    Confere(not M.Mudou and not R.Lixo and not R.NaSessao, 'gravação: terminou, e nada mais a gravar');
    Confere(RadioComoAMemoria(R, M), 'gravação: o rádio ficou byte a byte com o que o Tempra Link tinha (a flash ' +
            'só apaga o setor no bloco que começa nele)');
    // o 2 e o 10 moram no setor 0x0000: ele vai inteiro, do começo (o primeiro bloco o apaga), e nenhum outro dos canais
    Proximo := 0;
    SoOsCanais := True;
    for E in R.Gravados do
      if E < $8000 then
      begin
        SoOsCanais := SoOsCanais and (E = Proximo);
        Inc(Proximo, 64);
      end;
    Confere(SoOsCanais and (Proximo = $1000), 'gravação: dos canais, só o setor do 2 e do 10, inteiro e do começo');
    SalvaAreas(R, TPath.Combine(Pasta, 'testes\gravado.bin'));
    // uma segunda leitura vê o mesmo que ficou na memória
    M.Free;
    M := Le(T);
    Confere((M.Canal(10).Nome = 'TESTE 10') and (M.Texto('CALLSIGN') = 'NOCALL') and (M.Frequencia(2) = 43300000) and
            (M.GrupoDtmf(1) = '9876') and (M.Offset(2) = 600), 'gravação: a releitura vê o que foi gravado');
  finally
    C.Free;
    M.Free;
  end;
end;

procedure TesteRecusas;
var
  Motivo, Lido: TIncompativel;
  Achou: Boolean;
  Versao: string;
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  C: TCaboBJ;
  Msg: string;
begin
  // o firmware de fábrica e o TEMPRA de fora da FAIXA (o que não diz a versão, o antigo e o mais novo): recusados na
  // entrada, antes de ler ou gravar qualquer bloco, com a sessão fechada e o cabo em ordem
  for Motivo := Low(TIncompativel) to High(TIncompativel) do
  begin
    R := NovoRadio;
    case Motivo of
      inFabrica: R.Fabrica := True;
      inSemVersao: R.Versao := '';
      inAntiga: R.Versao := 'V3.7T';
      inNova: R.Versao := 'V9.9T';
    end;
    T := R;
    Msg := '';
    Achou := False;
    try
      Le(T).Free;
    except
      on E: EIncompativel do
      begin
        Achou := True;
        Msg := E.Message;
        Lido := E.Motivo;
        Versao := E.Versao;
      end;
    end;
    Confere(Achou and (Lido = Motivo) and (Msg <> '') and not R.NaSessao and not R.Lixo and (R.Lidos = 1 + Ord(Motivo <> inFabrica)) and
            (Versao = IfThen(Motivo in [inAntiga, inNova], R.Versao, '')),
            Format('recusa: o firmware %s, sem ler nada, com a sessão fechada (%s)',
                   [IfThen(Motivo = inFabrica, 'de fábrica', 'TEMPRA "' + R.Versao + '"'), Msg]));
  end;
  // o rádio mudo
  R := NovoRadio;
  R.Mudo := True;
  T := R;
  Msg := '';
  try
    Le(T).Free;
  except
    on E: ESemRadio do
      Msg := E.Message;
  end;
  Confere(Msg <> '', 'recusa: o rádio que não responde');
  // o rádio mudou depois da leitura: nada se grava
  R := NovoRadio;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    Escolhe(M, 'SQL', 'NORMAL LEVEL', '-', '2');
    R.Memoria[$9000] := R.Memoria[$9000] xor 1;
    R.Gravados.Clear;
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EConflito do
        Msg := E.Message;
    end;
    // (salvo e aberto como backup, grava assim mesmo: o TesteRestaura)
    Confere((Msg <> '') and (R.Gravados.Count = 0) and not R.NaSessao, 'recusa: o rádio mudou desde a leitura');
  finally
    C.Free;
    M.Free;
  end;
  // um firmware que não guarda o Morse pelo cabo
  R := NovoRadio;
  R.Limite := $D4000;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    Escolhe(M, 'MORSE', 'SPEED', '-', '30 WPM');
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere((Msg <> '') and not R.NaSessao, 'recusa: o firmware que responde mas não guarda');
  finally
    C.Free;
    M.Free;
  end;
  // o C no lado B do rádio: o VFO C é do rádio
  R := NovoRadio;
  R.Memoria[$D2008] := 1;
  R.Poe($D2000 + 12, [Byte(Soma(R.Pega($D2000, 12), 12)), Byte(Soma(R.Pega($D2000, 12), 12) shr 8)]);
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    M.PoeFrequencia(2, 44000000);
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EConflito do
        Msg := E.Message;
    end;
    Confere(Msg.Contains('TRIPLE'), 'recusa: o VFO C com o C no lado B');
  finally
    C.Free;
    M.Free;
  end;
end;

procedure TesteRegistros;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  C: TCaboBJ;
begin
  // um rádio que nunca gravou o Morse, o APRS e o VFO C: eles valem o de fábrica, e mudar um campo cria o registro
  R := NovoRadio;
  FillChar(R.Memoria[$D3000], $3000, $FF);
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    Confere((Menu.Item('MORSE', 'SPEED').Valores[M.Valor(Menu.Item('MORSE', 'SPEED'))].Texto = '15 WPM') and
            (M.Texto('CALLSIGN') = '') and (M.Frequencia(2) = M.Frequencia(1)),
            'registros apagados: o Morse em 15 WPM, o APRS vazio e o VFO C igual ao B');
    M.Guarda;
    M.PoeTexto('MORSE MESSAGE', 'OK');
    C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    Confere(Iguais(R.Pega($D4000, 4), TEncoding.ASCII.GetBytes('MRS1')) and
            (Soma(R.Pega($D4000, 46), 46) = R.Memoria[$D4000 + 46] or R.Memoria[$D4000 + 47] shl 8) and
            (R.Memoria[$D4000 + 4] = 2) and (R.Memoria[$D4000 + 5] = 0) and (R.Memoria[$D3000] = $FF),
            'registros apagados: o Morse nasce com a assinatura e a soma, e o resto fica como estava');
  finally
    C.Free;
    M.Free;
  end;
end;

procedure TesteBackup;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M, N: TMemoriaBJ8300;
  Arq: string;
  B: TBytesStream;
  Crc: Cardinal;
  Msg: string;
begin
  R := NovoRadio;
  T := R;
  M := Le(T);
  N := TMemoriaBJ8300.Create(Menu);
  try
    Arq := TPath.Combine(TPath.GetTempPath, 'tl-bj-teste' + EXTENSAO);
    M.Guarda;
    M.PoeBancoNome(1, 'GUARDADO');
    M.Salva(Arq);
    N.Abre(Arq);
    Confere((N.BancoNome(1) = 'GUARDADO') and (N.Canal(3).Nome = 'gmrs 3') and (N.Texto('TO') = 'APRS'),
            'backup: abre o que salvou, com as mudanças');
    // o backup do Tempra Link do UV-17L: recusado pelo modelo
    B := TBytesStream.Create;
    try
      B.WriteBuffer(TBytes.Create(Ord('T'), Ord('E'), Ord('M'), Ord('P'), Ord('R'), Ord('A'), 0, 1), 8);
      B.WriteData(Byte(6));
      B.WriteBuffer(TEncoding.ASCII.GetBytes('UV-17L'), 6);
      B.WriteData(Byte(0));
      B.WriteData(Byte(0));
      B.WriteData(Byte(0));
      Crc := crc32(0, PByte(B.Memory), B.Size);
      B.WriteData(Crc);
      B.SaveToFile(Arq);
    finally
      B.Free;
    end;
    Msg := '';
    try
      N.Abre(Arq);
    except
      on E: EArquivo do
        Msg := E.Message;
    end;
    Confere(Msg.Contains('UV-17L'), 'backup: recusa o arquivo do UV-17L (' + Msg + ')');
    TFile.Delete(Arq);
  finally
    N.Free;
    M.Free;
  end;
end;

procedure TesteCsv;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  Lista: TArray<TCanal>;
  Erros_: TArray<string>;
  Ok: Boolean;
  C: TCanal;
begin
  R := NovoRadio;
  T := R;
  M := Le(T);
  try
    Lista := CsvParaCanais(CanaisParaCsv(M), function(N: Integer): TCanal begin Result := M.Canal(N) end, Erros_);
    Ok := (Length(Lista) = 6) and (Erros_ = nil);
    for C in Lista do
      Ok := Ok and (C.RX = M.Canal(C.Numero).RX) and (C.TX = M.Canal(C.Numero).TX) and
            (C.TomRX = M.Canal(C.Numero).TomRX) and (C.TomTX = M.Canal(C.Numero).TomTX) and
            (C.AM = M.Canal(C.Numero).AM) and (C.Estreito = M.Canal(C.Numero).Estreito) and
            (C.Nome = M.Canal(C.Numero).Nome);
    Confere(Ok, Format('CSV: os %d canais vão e voltam iguais', [Length(Lista)]));
  finally
    M.Free;
  end;
end;

procedure TesteLogo;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  C: TCaboBJ;
  L, Lido: TBytes;
  I: Integer;
  Msg: string;
begin
  R := NovoRadio;
  SetLength(L, LOGO_TAMANHO);
  for I := 0 to High(L) do
    L[I] := Byte(I * 7);
  R.Poe(LOGO_ENDERECO, L);
  T := R;
  C := TCaboBJ.Create;
  try
    C.Sessao(T, procedure begin Lido := LeLogo(C) end);
    Confere(Iguais(Lido, L), 'logo: lê os 44160 bytes de 0x10000');
    for I := 0 to High(L) do
      L[I] := Byte(I * 3);
    Msg := '';
    try
      C.Sessao(T, procedure begin GravaLogo(C, L) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere(Msg <> '', 'logo: o firmware de hoje não grava o logo, e o Tempra Link percebe');
    R.GravaFora := True;
    C.Sessao(T, procedure begin GravaLogo(C, L) end);
    Confere(Iguais(R.Pega(LOGO_ENDERECO, LOGO_TAMANHO), L), 'logo: um firmware que grava, grava');
  finally
    C.Free;
  end;
end;

// O retrato e a tela de uma cena da prévia (tests/teste_tela_pc.py --amostras): o que o firmware v163 mandaria e o que
// a prévia desenha.
function Amostra(const Cena: string; out Tela: TBytes): TBytes;
begin
  Result := TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\retrato-' + Cena + '.bin'));
  Tela := TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\tela-' + Cena + '.bin'));
end;

procedure TesteRemoto;
const
  PRINCIPAL = '1-a-em-evidencia-recebendo';   // com o medidor em 12 segmentos (S6)
  MENU = '9-menu-roger';                      // sem sinal (255)
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  L: TLeitorRemoto;
  E: TEstadoRadio;
  B, Fluxo, Ret, RetMenu, Tela, TelaMenu, Ultima, Imagem: TBytes;
  I, P, N, Telas, Estados, Mudancas, Codigo, SemRetrato: Integer;
  Msg, Letras: string;
begin
  // o quadro do PC e o estado do rádio, byte a byte (firmware/src/remoto.c)
  Confere(Iguais(QuadroRemoto(17, BIT_PTT or BIT_TELA), TBytes.Create(126, 82, 17, 3, 255, 255, 226)),
          'remoto: o quadro do PC, com a soma');
  // o lado em bits crus (v159): a vista 3 e a evidência no B
  B := TBytes.Create(126, 114, 10 or 32 or 64, 1, 4, 13 or $80, 3 or 4, 167, 0);
  for I := 0 to 7 do
    B[8] := Byte(B[8] + B[I]);
  Confere(EstadoDe(B, 0, E) and (E.Tecla = 9) and E.Ptt and E.Tela and (E.TX = 1) and (E.RX = 4) and
          (E.Sinal = 13) and E.Microfone and (E.SinalCru = 13 or $80) and (E.Letra = 'C') and (E.Vista = 3) and
          E.EvidenciaB and (E.Tensao = 74), 'remoto: o estado de 9 bytes, campo a campo');
  // a letra, os mesmos 10 casos que o firmware conferia até a v158 (tests/teste_remoto.py): (vista, evidência no B,
  // dupla escuta no outro, rodízio)
  Letras := '';
  for I := 0 to 9 do
    Letras := Letras + LetraDe(Ord('0000223331'[I + 1]) - Ord('0'), '0011001000'[I + 1] = '1',
                               '0101110110'[I + 1] = '1', '0000010010'[I + 1] = '1');
  Confere(Letras = 'ABBABCCCBA', 'remoto: a letra de quem o medidor mede, pelos bits do lado (' + Letras + ')');
  B[6] := 16;
  B[8] := 0;
  for I := 0 to 7 do
    B[8] := Byte(B[8] + B[I]);
  Confere(not EstadoDe(B, 0, E), 'remoto: o rodízio sem a dupla escuta no outro não vale, mesmo com a soma');
  B[6] := 3 or 4;
  B[8] := 0;
  for I := 0 to 7 do
    B[8] := Byte(B[8] + B[I]);
  B[8] := Byte(B[8] + 1);
  Confere(not EstadoDe(B, 0, E), 'remoto: a soma errada não vale');
  B[3] := 3;
  B[8] := 0;
  for I := 0 to 7 do
    B[8] := Byte(B[8] + B[I]);
  Confere(not EstadoDe(B, 0, E), 'remoto: um tx que o firmware não manda não vale, mesmo com a soma');
  B[3] := 1;
  B[8] := Byte(B[8] - 2);
  Confere(EstadoDe(B, 0, E), 'remoto: e o mesmo estado com o tx certo e a soma refeita vale');
  Confere((TextoSinal(0) = 'S0') and (TextoSinal(1) = 'S1') and (TextoSinal(2) = 'S1') and (TextoSinal(3) = 'S2') and
          (TextoSinal(18) = 'S9') and (TextoSinal(19) = 'S9+10') and (TextoSinal(24) = 'S9+60'),
          'remoto: o medidor em S (2 segmentos por S até o S9, depois 10 dB)');

  // o desenho da tela (TelaBJ, o código da tela do rádio ligado dentro do exe): as amostras da prévia
  Ret := Amostra(PRINCIPAL, Tela);
  RetMenu := Amostra(MENU, TelaMenu);
  Confere((TamanhoRetrato = Length(Ret)) and (Ret[2] = VersaoRetrato),
          'tela: o tamanho e a versão do retrato são os das amostras (' + IntToStr(TamanhoRetrato) + ' B)');
  Imagem := nil;
  Codigo := DesenhaRetrato(Ret, 12, Imagem);
  Confere((Codigo = TELA_BJ_INTEIRA) and Iguais(Imagem, Tela),
          'tela: a principal, com o medidor em S6, sai igual à prévia, pixel por pixel');
  Codigo := DesenhaRetrato(RetMenu, 255, Imagem);
  Confere((Codigo = TELA_BJ_INTEIRA) and Iguais(Imagem, TelaMenu),
          'tela: o menu, sem sinal (o 255 não é a TX), sai igual à prévia');
  B := Copy(Ret);
  B[100] := B[100] xor $10;
  Ultima := Imagem;
  Codigo := DesenhaRetrato(B, 12, Imagem);
  N := DesenhaRetrato(Copy(Ret, 0, Length(Ret) - 1), 12, Imagem);
  B := Copy(Ret);
  B[2] := B[2] xor 1;
  P := DesenhaRetrato(B, 12, Imagem);
  Confere((Codigo = TELA_BJ_ERRO_SOMA) and (N = TELA_BJ_ERRO_TAMANHO) and (P = TELA_BJ_ERRO_VERSAO) and Iguais(Imagem, Ultima),
          'tela: os erros (somas, tamanho, versão), e a imagem fica como estava');
  Confere(Teclado = TECLADO_BJ8300, 'tela: o teclado das amostras é o do BJ-8300 (v207)');
  Codigo := DesenhaRetrato(TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\retrato-ksun.bin')), 255, Imagem);
  Confere((Codigo = TELA_BJ_INTEIRA) and (Teclado = TECLADO_KSUN),
          'tela: com o KEYPAD em HF123D, o teclado é o do KSUN HF123D (v207)');
  Codigo := DesenhaRetrato(TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\retrato-bj7800.bin')), 255, Imagem);
  Confere((Codigo = TELA_BJ_INTEIRA) and (Teclado = TECLADO_BJ7800),
          'tela: com o KEYPAD em BJ-7800, o teclado é o do BJ-7800 (v210)');
  DesenhaRetrato(RetMenu, 255, Imagem);
  Confere(Teclado = TECLADO_BJ8300, 'tela: e volta ao do BJ-8300 com a tela seguinte');

  // o leitor: o estado e o retrato no meio do ruído, picados em pedaços, e um retrato estragado que se pula
  B := Copy(Ret);
  B[200] := B[200] xor 1;
  R := NovoRadio;
  T := R;
  R.Retrato := Ret;
  T.Escreve(QuadroRemoto(TECLA_NENHUMA, BIT_TELA));
  Fluxo := TBytes.Create(1, 2, 126, 9, 126, 83) + B + TBytes.Create(126) + T.Le + TBytes.Create(126, 83, 4);
  L := TLeitorRemoto.Create;
  try
    P := 0;
    N := 1;
    while P < Length(Fluxo) do
    begin
      L.Recebe(Copy(Fluxo, P, N));
      Inc(P, N);
      N := N mod 97 + 1;
    end;
    Confere((L.Estados = 1) and L.Estado.Valido and (L.Estado.Letra = 'B') and (TextoSinal(L.Estado.Sinal) = 'S7') and
            (L.Retratos = 1) and Iguais(L.Retrato, Ret) and (L.Estragados > 0),
            'remoto: o estado e o retrato saem lidos do meio do ruído, e o estragado se pula');
  finally
    L.Free;
  end;

  // o laço: a tecla e o PTT vão ao rádio, a tela vem desenhada, e no fim tudo solto
  R := NovoRadio;
  T := R;
  R.Retrato := Ret;
  R.Status[2] := 12;
  Rem := TRemoto.Create;
  try
    Telas := 0;
    Estados := 0;
    Mudancas := 0;
    Codigo := -99;
    Ultima := nil;
    Rem.OnTela :=
      procedure(Px: TBytes; K: Integer)
      begin
        if Px <> nil then
          Inc(Telas);
        Ultima := Px;
        Codigo := K;
      end;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        case Estados of
          3:
            Rem.Aperta(TECLA_DIGITO[7]);
          6:
            begin
              Confere(R.RemTecla = 14, 'remoto: a tecla 7 chega ao rádio como o código 14');
              Rem.Solta;
              Rem.Ptt(True);
            end;
          9:
            begin
              Confere((R.RemTecla = -1) and (R.RemBits and BIT_PTT <> 0) and Es.Ptt,
                      'remoto: o PTT chega, e o estado o mostra');
              Rem.Ptt(False);
              Inc(Mudancas);
            end;
          20:
            R.Status[2] := 255;   // o sinal some: a tela muda (o medidor apaga)
          30:
            R.Status[2] := 12;
          40:
            Rem.Parar := True;
        end;
      end;
    Rem.Executa(T, True);
    // o retrato vem a cada quadro, e a janela só ouve a tela que mudou: a primeira, sem o sinal e de novo com ele
    Confere((Telas = 3) and (R.Retratos >= 30) and (Codigo = TELA_BJ_INTEIRA) and Iguais(Ultima, Tela),
            'remoto: a tela vem só quando muda, desenhada igual à prévia (' + IntToStr(Telas) + ' telas de ' +
            IntToStr(R.Retratos) + ' retratos)');
    Confere((R.RemTecla = -1) and (R.RemBits = 0), 'remoto: no fim, a tecla, o PTT e a tela desligados no rádio');
    Confere(Mudancas = 1, 'remoto: o laço chega ao fim pelo Parar');
  finally
    Rem.Free;
  end;

  // o retrato estragado não vira tela; o laço do APRS ou do Morse (o estado vem, o retrato não) dá o aviso uma vez, e
  // a tela volta quando ele acaba; a tela muda quando o rádio muda (o menu)
  R := NovoRadio;
  T := R;
  R.Retrato := Ret;
  R.Status[2] := 12;   // o sinal da amostra
  Rem := TRemoto.Create;
  try
    Telas := 0;
    Estados := 0;
    SemRetrato := 0;
    N := -1;
    Rem.OnTela :=
      procedure(Px: TBytes; K: Integer)
      begin
        if K = TELA_SEM_RETRATO then
        begin
          Inc(SemRetrato);
          N := Estados;
        end
        else if (K <> TELA_BJ_INTEIRA) or not (Iguais(Px, Tela) or Iguais(Px, TelaMenu)) then
          Inc(Telas);   // aqui, as telas erradas
        Ultima := Px;
      end;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        case Estados of
          5:
            R.EstragaRetrato := True;
          10:
            R.Laco := True;
          30:
            begin
              R.Laco := False;
              R.Retrato := RetMenu;
              R.Status[2] := 255;
            end;
          40:
            Rem.Parar := True;
        end;
      end;
    Rem.Executa(T, True);
    Confere(Telas = 0, 'remoto: o retrato estragado no meio não vira tela errada');
    Confere((SemRetrato = 1) and (N >= 10 + SEM_RETRATO_MS div TELA_MS - 1) and (N < 30),
            'remoto: o laço do APRS ou do Morse dá o aviso uma vez, depois de ' + IntToStr(SEM_RETRATO_MS) +
            ' ms sem retrato (no estado ' + IntToStr(N) + ')');
    Confere(Iguais(Ultima, TelaMenu), 'remoto: depois do laço a tela volta, e é a de agora (o menu)');
  finally
    Rem.Free;
  end;

  // v161: o clique curto (o Aperta e o Solta na mesma volta do laço) chega ao rádio, segurado o mínimo
  R := NovoRadio;
  T := R;
  R.Retrato := Ret;
  Rem := TRemoto.Create;
  try
    Estados := 0;
    Mudancas := 0;
    Telas := 0;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Es.Tecla = TECLA_DIGITO[2] then
          Inc(Mudancas);
        if Estados = 25 then
          Telas := R.UltimoToque;
        case Estados of
          10:
            begin
              Rem.Aperta(TECLA_DIGITO[2]);
              Rem.Solta;
            end;
          30:
            Rem.Parar := True;
        end;
      end;
    Rem.Executa(T, True);
    Confere((Mudancas > 0) and (Telas >= TECLA_MIN_MS),
            'remoto: o clique curto chega ao rádio, segurado o mínimo (' + IntToStr(Telas) + ' ms)');
  finally
    Rem.Free;
  end;

  // sem tela (o Bluetooth do Windows), nada de retrato; e o rádio mudo dá a mensagem do firmware
  R := NovoRadio;
  T := R;
  R.Retrato := Ret;
  Rem := TRemoto.Create;
  try
    Estados := 0;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Estados = 20 then
          Rem.Parar := True;
      end;
    Rem.Executa(T, False);
    Confere(R.Retratos = 0, 'remoto: sem a tela pedida o rádio não manda retrato');
  finally
    Rem.Free;
  end;
  R := NovoRadio;
  R.Mudo := True;
  T := R;
  Rem := TRemoto.Create;
  try
    Msg := '';
    try
      Rem.Executa(T, True);
    except
      on Ex: ESemRadio do
        Msg := Ex.Message;
    end;
    Confere(Pos('controle remoto', Msg) > 0, 'remoto: o rádio mudo dá a mensagem do controle remoto');
  finally
    Rem.Free;
  end;
end;

// A velocidade do cabo (v157, v160): 460800, e 115200 e 57600 com os firmwares de antes, na leitura; o remoto a 460800
// e, sem resposta, a 115200 (v157 a v159).
function Nota(Hz, Ms: Word): TNota;
begin
  Result.Hz := Hz;
  Result.Ms := Ms;
end;

function MesmasNotas(const A, B: TArray<TNota>): Boolean;
var
  K: Integer;
begin
  Result := Length(A) = Length(B);
  for K := 0 to High(A) do
    Result := Result and (A[K].Hz = B[K].Hz) and (A[K].Ms = B[K].Ms);
end;

// O ROGER CUSTOM (firmware v164): o registro, a leitura, a gravação e os backups de antes.
procedure TesteRoger;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M, N: TMemoriaBJ8300;
  C: TCaboBJ;
  Notas: TArray<TNota>;
  Reg, Exemplo, B: TBytes;
  Erro, Msg, Arq: string;
  G: TArray<TGravar>;
  Crc: Cardinal;
  P, K: Integer;
begin
  // as notas do tests/teste_roger.py: o registro que o firmware toca, byte a byte
  Notas := [Nota(988, 80), Nota(0, 20), Nota(1319, 81), Nota(2637, 150), Nota(300, 10), Nota(3000, 1000)];
  Reg := RegistroDeNotas(Notas);
  Exemplo := TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\roger-exemplo.bin'));
  Confere(Iguais(Reg, Exemplo), 'roger: o registro é o que o firmware toca (o do tests/teste_roger.py)');
  Confere(MesmasNotas(NotasDoRegistro(Reg), Notas), 'roger: e as notas voltam dele');
  Reg[10] := Reg[10] xor 4;
  Confere(NotasDoRegistro(Reg) = nil, 'roger: um byte estragado no começo, e ele não vale');
  Confere(NotasValidas(Notas, Erro) and not NotasValidas(nil, Erro) and not NotasValidas([Nota(299, 100)], Erro) and
          not NotasValidas([Nota(1000, 9)], Erro) and not NotasValidas([Nota(1000, 1000), Nota(1000, 1000),
          Nota(1000, 1000), Nota(1000, 10)], Erro) and NotasValidas([Nota(1000, 1000), Nota(1000, 1000),
          Nota(0, 1000)], Erro), 'roger: os limites do rádio (1 a 32 notas, 300 a 3000 Hz ou pausa, 10 a 1000 ms, 3 s)');

  // o rádio sem o registro: nenhuma nota; gravar: só a área do roger, e a releitura vê as notas
  R := NovoRadio;
  T := R;
  M := Le(T);
  N := nil;
  C := TCaboBJ.Create;
  try
    Confere(M.Notas = nil, 'roger: o rádio sem o registro, nenhuma nota');
    M.Guarda;
    M.PoeNotas(Notas);
    G := M.Mudancas;
    Confere((Length(G) = 1) and (G[0].Area = AREA_ROGER) and (G[0].Tamanho = $C0), 'roger: só a área do roger muda');
    C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    M.Gravou;
    B := R.Pega($DA000, $C0);
    Confere(Iguais(Copy(B, 0, ROGER_REGISTRO), Exemplo) and (B[ROGER_REGISTRO] = $FF) and (B[$BF] = $FF),
            'roger: no rádio, o registro e o resto em FF');
    N := Le(T);
    Confere(MesmasNotas(N.Notas, Notas), 'roger: a releitura vê as notas');
    // sem notas: a área apagada (o CUSTOM fica calado)
    M.Guarda;
    M.PoeNotas(nil);
    C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    M.Gravou;
    B := R.Pega($DA000, $C0);
    Confere((B[0] = $FF) and (B[$BF] = $FF) and (M.Notas = nil), 'roger: sem notas, a área apagada');
    // v192: as melodias 2 e 3, cada uma na área e no setor dela, sem mexer nas outras
    M.Guarda;
    M.PoeNotas(Notas, 2);
    G := M.Mudancas;
    Confere((Length(G) = 1) and (G[0].Area = AREA_ROGER3) and (M.Notas(0) = nil) and (M.Notas(1) = nil),
            'roger v192: a melodia 3 só muda a área dela');
    C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    M.Gravou;
    Confere(Iguais(Copy(R.Pega($DE000, $C0), 0, ROGER_REGISTRO), Exemplo) and (R.Pega($DD000, 1)[0] = $FF) and
            (R.Pega($DA000, 1)[0] = $FF), 'roger v192: no rádio, a melodia 3 em 0xDE000, e a 1 e a 2 apagadas');
    N.Free;
    N := Le(T);
    Confere(MesmasNotas(N.Notas(2), Notas) and (N.Notas(1) = nil), 'roger v192: a releitura vê a melodia 3');
  finally
    C.Free;
    M.Free;
    N.Free;
  end;

  // o firmware de antes da v192 não grava as melodias 2 e 3 (responde o ACK e ignora): a mensagem pede a v192
  R := NovoRadio;
  R.V192 := False;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    M.PoeNotas(Notas, 1);
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere(Pos('v192', Msg) > 0, 'roger v192: o firmware de antes não guarda a melodia 2, e a mensagem pede a v192 (' +
            Msg + ')');
  finally
    C.Free;
    M.Free;
  end;

  // o firmware até a v163 não grava ali (responde o ACK e ignora): a mensagem pede o v164
  R := NovoRadio;
  R.Limite := $D6000;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    M.PoeNotas(Notas);
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere(Pos('v164', Msg) > 0, 'roger: o firmware de antes não guarda as notas, e a mensagem pede o v164 (' + Msg + ')');
  finally
    C.Free;
    M.Free;
  end;

  // v190: o firmware de antes não guarda a pasta SQL e os tempos da busca (responde o ACK e ignora): a mensagem pede
  // a v190
  R := NovoRadio;
  R.Extra := False;
  T := R;
  M := Le(T);
  C := TCaboBJ.Create;
  try
    M.Guarda;
    Escolhe(M, 'SQL', 'MODE', '-', 'VOICE');   // o radio de teste vem em SNR
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere(Pos('v190', Msg) > 0, 'ajustes novos: o firmware de antes não os guarda, e a mensagem pede a v190 (' + Msg +
            ')');
  finally
    C.Free;
    M.Free;
  end;

  // o backup de antes da v164, sem a área do roger nem a dos ajustes novos (v190): abre, sem notas e com a SQL de
  // fábrica
  R := NovoRadio;
  T := R;
  M := Le(T);
  N := TMemoriaBJ8300.Create(Menu);
  try
    Arq := TPath.Combine(TPath.GetTempPath, 'tl-bj-roger' + EXTENSAO);
    M.Salva(Arq);
    B := TFile.ReadAllBytes(Arq);
    // as quatro últimas áreas, antes do CRC, são a do roger, a dos ajustes novos e as das melodias 2 e 3 (8 bytes do
    // endereço e do tamanho, e os $C0, os $40 e os dois $C0): saem, e quatro áreas a menos
    Delete(B, Length(B) - 4 - 4 * 8 - 3 * $C0 - $40, 4 * 8 + 3 * $C0 + $40 + 4);
    P := 8;                                  // a marca; o modelo, a versão e a data, cada um com o tamanho na frente
    for K := 1 to 3 do
      Inc(P, 1 + B[P]);
    Dec(B[P], 4);                            // quantas áreas
    Crc := crc32(0, @B[0], Length(B));
    B := B + TBytes.Create(Byte(Crc), Byte(Crc shr 8), Byte(Crc shr 16), Byte(Crc shr 24));
    TFile.WriteAllBytes(Arq, B);
    Msg := '';
    try
      N.Abre(Arq);
    except
      on E: Exception do
        Msg := E.Message;
    end;
    Confere((Msg = '') and (N.Notas = nil) and (N.Notas(1) = nil) and (N.Notas(2) = nil) and
            (N.Canal(3).Nome = 'gmrs 3') and
            (Menu.Item('SQL', 'MODE').Valores[N.Valor(Menu.Item('SQL', 'MODE'))].Texto = 'NORMAL'),
            'roger: o backup de antes, sem as áreas, abre sem notas e com a SQL NORMAL (' + Msg + ')');
    TFile.Delete(Arq);
  finally
    N.Free;
    M.Free;
  end;
end;

{ A ordem dos canais e dos bancos (pedido de um usuário, 29/11): mover um canal, abrir um número vazio, tirar um canal
  subindo os de baixo e compactar levam o registro inteiro, byte a byte, os bancos dele (sem herdar o bit velho de um
  canal apagado no lugar novo) e o canal da C e o do B guardado no WATCH; a tabela cheia recusa abrir um número; os
  bancos pelas zonas de fábrica e a troca de dois bancos; e o rádio fica igual à memória depois de gravar. }
procedure TesteOrdem;
const
  MAPA_INICIO_TESTE = 4 + 12;   // a marca e o nome, antes do mapa do banco
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  Cb: TCaboBJ;
  Cab, Ultimo, Penultimo: TBytes;
  Antes: array[1..12] of TBytes;
  BancosAntes: array[1..12] of Word;
  N, K, Esperado: Integer;
  B1, B64: Word;
  Ok: Boolean;
  Msg: string;

  function Cru(N: Integer): TBytes;
  begin
    Result := Copy(M.Atual(AREA_CANAIS), (N - 1) * 32, 32);
  end;

  procedure Novo(N: Integer; const Nome: string; Bancos: Word);
  var
    C: TCanal;
  begin
    C := Default(TCanal);
    C.Numero := N;
    C.Existe := True;
    C.Nome := Nome;
    C.RX := 43900000 + Cardinal(N) * 1250;
    C.TX := C.RX;
    C.Varre := True;
    C.Bancos := Bancos;
    M.PoeCanal(C);
  end;

  procedure Fotografa;
  var
    N: Integer;
  begin
    for N := 1 to 12 do
    begin
      Antes[N] := Cru(N);
      BancosAntes[N] := M.Canal(N).Bancos;
    end;
  end;

  // o canal de agora no número Novo é o que estava no Velho: os 32 bytes e os bancos
  function Veio(Velho, Novo: Integer): Boolean;
  begin
    Result := M.Canal(Novo).Existe and Iguais(Cru(Novo), Antes[Velho]) and (M.Canal(Novo).Bancos = BancosAntes[Velho]);
  end;

  function Watch(Pos: Integer): Integer;
  var
    W: TBytes;
  begin
    W := M.Atual(AREA_WATCH);
    Result := W[Pos] or W[Pos + 1] shl 8;
  end;

  procedure PoeRegistro(Endereco: Cardinal; const B: TBytes);
  var
    S: Word;
  begin
    R.Poe(Endereco, B);
    S := Soma(B, Length(B));
    R.Poe(Endereco + Cardinal(Length(B)), [Byte(S), Byte(S shr 8)]);
  end;

begin
  R := NovoRadio;
  // no rádio: o banco 1 com o bit do canal 7, que não existe (o que um DELCH no rádio deixa), e o WATCH com a C no
  // canal 10 e no lado B, com o B guardado no 4
  Cab := TEncoding.ASCII.GetBytes('BCO1');
  SetLength(Cab, 4 + 12 + 120);
  Cab[MAPA_INICIO_TESTE + 0] := 1 shl 6;
  PoeRegistro($C2000, Cab);
  Cab := R.Pega($D2000, 12);
  Cab[6] := 9;
  Cab[7] := 0;
  Cab[8] := 1;
  Cab[10] := 3;
  Cab[11] := 0;
  PoeRegistro($D2000, Cab);
  // o cabeçalho com o banco 1 ligado e o 1 escolhido no menu
  PoeRegistro($C1000, TBytes.Create(Ord('B'), Ord('N'), Ord('K'), Ord('3'), 1, 0, 0, 0));
  T := R;
  M := Le(T);
  try
    Novo(10, 'DEZ', 1 or 1 shl 2);
    Novo(11, 'ONZE', 0);
    Ok := True;
    for N := 1 to 6 do
      Ok := Ok and M.Canal(N).Existe;
    Confere(Ok and not M.Canal(7).Existe and (Watch(6) = 9) and (Watch(10) = 3),
            'ordem: o rádio de teste com os canais 1 a 6, o 10 e o 11, e o WATCH com a C no 10 e o B no 4');
    Fotografa;
    K := M.MoveCanal(10, 3);
    Confere((K = 6) and Veio(10, 3) and Veio(3, 4) and Veio(4, 5) and Veio(5, 6) and Veio(6, 7) and Veio(1, 1) and
            Veio(2, 2) and Veio(11, 11) and not M.Canal(10).Existe,
            'ordem: o 10 vai para o 3 ocupado, e o 3 ao 6 descem até o 7, que estava livre');
    Confere(M.Canal(7).Bancos = BancosAntes[6], 'ordem: o canal que chega ao 7 não herda o bit velho do banco 1');
    Confere((Watch(6) = 2) and (Watch(10) = 4), 'ordem: a C vai com o canal 10 para o 3, e o B guardado com o 4 para o 5');

    Fotografa;
    K := M.MoveCanal(6, 2);
    Confere((K = 5) and Veio(6, 2) and Veio(2, 3) and Veio(3, 4) and Veio(4, 5) and Veio(5, 6) and Veio(7, 7),
            'ordem: subir o 6 para o 2 desce o 2 ao 5 até o lugar que ele deixou');
    Fotografa;
    K := M.MoveCanal(11, 20);
    Confere((K = 0) and Veio(11, 20) and not M.Canal(11).Existe, 'ordem: para um número livre, só ele vai');

    Fotografa;
    K := M.InsereLinha(2);
    Confere((K = 7) and not M.Canal(2).Existe and Veio(2, 3) and Veio(7, 8) and Veio(1, 1),
            'ordem: abrir o 2 desce o 2 ao 7 uma posição');
    Fotografa;
    Confere((M.InsereLinha(9) = 0) and Veio(8, 8), 'ordem: abrir um número que já está vazio não muda nada');
    Fotografa;
    K := M.RemoveLinha(4);
    Confere((K = 4) and Veio(3, 3) and Veio(5, 4) and Veio(8, 7) and not M.Canal(8).Existe,
            'ordem: tirar o 4 sobe o 5 ao 8 uma posição');

    Fotografa;
    K := M.Compacta;
    Confere((K = 6) and Veio(1, 1) and Veio(3, 2) and Veio(4, 3) and Veio(7, 6) and M.Canal(7).Existe and
            not M.Canal(8).Existe and (M.Canal(7).Nome = 'ONZE'),
            Format('ordem: compactar põe os 7 canais em 1 a 7, na ordem (%d mudaram de número)', [K]));

    // gravado: o rádio fica como a memória
    Cb := TCaboBJ.Create;
    try
      M.Guarda;
      M.PreparaGravacao;
      Cb.Sessao(T, procedure begin M.GravaNoRadio(Cb) end);
      M.Gravou;
    finally
      Cb.Free;
    end;
    Confere(RadioComoAMemoria(R, M), 'ordem: o rádio ficou byte a byte com a memória');

    // a tabela cheia: abrir um número não tem para onde descer; o 960 ao 1 desce todos, até o lugar que ele deixou
    for N := 1 to CANAIS do
      if not M.Canal(N).Existe then
        Novo(N, Format('C%d', [N]), 0);
    Fotografa;
    Msg := '';
    try
      M.InsereLinha(5);
    except
      on E: EConvertError do
        Msg := E.Message;
    end;
    Confere((Msg <> '') and Veio(5, 5) and Veio(6, 6), 'ordem: com os 960 ocupados, abrir um número é recusado');
    Ultimo := Cru(CANAIS);
    Penultimo := Cru(CANAIS - 1);
    K := M.MoveCanal(CANAIS, 1);
    Confere((K = CANAIS - 1) and Iguais(Cru(1), Ultimo) and Iguais(Cru(2), Antes[1]) and Iguais(Cru(CANAIS), Penultimo),
            'ordem: com a tabela cheia, o 960 vai para o 1 e os outros descem uma posição');
  finally
    M.Free;
  end;

  // os bancos pelas zonas de fábrica (64 canais cada) e a troca de dois bancos
  R := NovoRadio;
  PoeRegistro($C1000, TBytes.Create(Ord('B'), Ord('N'), Ord('K'), Ord('3'), 1, 0, 0, 0));
  T := R;
  M := Le(T);
  try
    Novo(64, 'Z1 FIM', 1 shl 5);
    Novo(65, 'Z2 INICIO', 0);
    Novo(900, 'Z15', 0);
    Esperado := 0;
    for N := 1 to CANAIS do
      if M.Canal(N).Existe and (M.Canal(N).Bancos shr ((N - 1) div 64) and 1 = 0) then
        Inc(Esperado);
    K := M.BancosPelasZonas;
    Confere((K = Esperado) and (K >= 3) and (M.Canal(1).Bancos and 1 <> 0) and (M.Canal(64).Bancos = 1 or 1 shl 5) and
            (M.Canal(65).Bancos = 1 shl 1) and (M.Canal(900).Bancos = 1 shl 14) and (M.BancosPelasZonas = 0),
            Format('bancos pelas zonas: 1 a 64 no banco 1, 65 a 128 no 2, o 900 no 15, sem sair dos outros (%d)', [K]));
    M.PoeBancoNome(0, 'PRIMEIRO');
    M.PoeBancoNome(2, 'TERCEIRO');
    B1 := M.Canal(1).Bancos;
    B64 := M.Canal(64).Bancos;
    M.TrocaBancos(0, 2);
    Cab := M.Atual(AREA_CABECALHO);
    // os bits 0 e 2 de cada canal trocados, e o resto igual
    Confere((M.BancoNome(2) = 'PRIMEIRO') and (M.BancoNome(0) = 'TERCEIRO') and M.BancoAtivo(2) and
            not M.BancoAtivo(0) and
            (M.Canal(1).Bancos = B1 and not 5 or (B1 and 1) shl 2 or (B1 shr 2 and 1)) and
            (M.Canal(64).Bancos = B64 and not 5 or (B64 and 1) shl 2 or (B64 shr 2 and 1)) and (Cab[6] = 2),
            'bancos: trocar o 1 e o 3 leva o nome, os canais, o ligado e o escolhido no menu');
  finally
    M.Free;
  end;
end;

{ A restauração de um backup, no caminho de quem a achou quebrada (28/11): mudanças no Tempra Link, o rádio mexido
  depois (gravar dá conflito), o backup salvo, o rádio lido de novo e o backup aberto. Gravar vale sem mudança nenhuma
  depois de abrir, e põe no rádio tudo o que o backup tem e o rádio não (os bancos e o ROGER também), sem tocar no que
  já está igual e sem a calibração, que fica a do rádio, no rádio e na memória. }
{ Os bancos ligados de cada vigia (V4.4T): o cabeçalho de 10 bytes de antes vale com os do A nas três vigias; mudar uma
  vigia grava o de 16, com a soma dos 8 de cima (a do firmware de antes) e a dos 14; a troca de dois bancos e a regra do
  banco sem canal valem nas três; e a gravação leva o cabeçalho inteiro ao rádio. }
procedure TesteVigias;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M: TMemoriaBJ8300;
  Cab, NoRadio: TBytes;
  S8, S14: Word;
  Ok: Boolean;
  V: Integer;
  C: TCaboBJ;

  function Palavra(const B: TBytes; P: Integer): Integer;
  begin
    Result := B[P] or B[P + 1] shl 8;
  end;

begin
  R := NovoRadio;
  // o cabeçalho de antes: os bancos 1 e 3 ligados, o 2 escolhido, e o resto do setor apagado
  Cab := TBytes.Create(Ord('B'), Ord('N'), Ord('K'), Ord('3'), 1 or 1 shl 2, 0, 1, 0);
  S8 := Soma(Cab, 8);
  R.Poe($C1000, Cab + [Byte(S8), Byte(S8 shr 8), $FF, $FF, $FF, $FF, $FF, $FF]);
  T := R;
  M := Le(T);
  try
    Ok := True;
    for V := 0 to 2 do
      Ok := Ok and M.BancoAtivo(0, V) and not M.BancoAtivo(1, V) and M.BancoAtivo(2, V);
    Confere(Ok, 'vigias: o cabeçalho de 10 B de antes vale com os bancos do A nas três vigias');

    M.PoeBancoAtivo(2, False, 1);   // o banco 3 sai do B
    M.PoeBancoAtivo(1, True, 2);    // o 2 entra na C
    Cab := M.Atual(AREA_CABECALHO);
    S8 := Soma(Cab, 8);
    S14 := Soma(Cab, 14);
    Confere((Palavra(Cab, 4) = 5) and (Palavra(Cab, 10) = 1) and (Palavra(Cab, 12) = 7) and (Cab[6] = 1) and
            (Palavra(Cab, 8) = S8) and (Palavra(Cab, 14) = S14),
            Format('vigias: A %d, B %d, C %d e as duas somas (%.4x %.4x, as certas %.4x %.4x)',
                   [Palavra(Cab, 4), Palavra(Cab, 10), Palavra(Cab, 12), Palavra(Cab, 8), Palavra(Cab, 14), S8, S14]));
    Confere(M.BancoAtivo(0, 0) and M.BancoAtivo(2, 0) and not M.BancoAtivo(2, 1) and M.BancoAtivo(1, 2) and
            not M.BancoAtivo(1, 0) and not M.BancoAtivo(1, 1),
            'vigias: cada vigia muda sozinha (o A como estava)');

    M.TrocaBancos(1, 2);            // o 2 e o 3: no A (só o 3), no B (nenhum) e na C (os dois)
    Confere(M.BancoAtivo(1, 0) and not M.BancoAtivo(2, 0) and not M.BancoAtivo(1, 1) and not M.BancoAtivo(2, 1) and
            M.BancoAtivo(1, 2) and M.BancoAtivo(2, 2) and (M.Atual(AREA_CABECALHO)[6] = 2),
            'vigias: trocar o 2 e o 3 leva o ligado de cada vigia e o escolhido no menu');

    C := TCaboBJ.Create;
    try
      M.PreparaGravacao;
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
      M.Gravou;
    finally
      C.Free;
    end;
    NoRadio := R.Pega($C1000, 16);
    Confere(Iguais(NoRadio, Copy(M.Atual(AREA_CABECALHO), 0, 16)), 'vigias: a gravação leva o cabeçalho de 16 B ao rádio');
  finally
    M.Free;
  end;
end;

procedure TesteRestaura;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  M, N: TMemoriaBJ8300;
  C: TCaboBJ;
  Arq, Msg: string;
  Cal: TBytes;
  E: Cardinal;
  Canais1, Canais3, Banco: Boolean;

  procedure AbreBackup;
  begin
    N.Free;
    N := TMemoriaBJ8300.Create(Menu);
    N.Abre(Arq);
    N.Guarda;
    N.PreparaGravacao;
    R.Gravados.Clear;
  end;

begin
  R := NovoRadio;
  T := R;
  M := Le(T);
  N := nil;
  C := TCaboBJ.Create;
  Arq := TPath.Combine(TPath.GetTempPath, 'tl-bj-restaura' + EXTENSAO);
  try
    Muda(M);
    M.PoeNotas([Nota(988, 80), Nota(1319, 120)]);
    M.PreparaGravacao;
    // o rádio mexido: um ajuste, um canal de outro setor, um banco e a calibração
    R.Memoria[$9000] := R.Memoria[$9000] xor 1;
    R.Memoria[$1000] := R.Memoria[$1000] xor $11;
    R.Memoria[$C2010] := R.Memoria[$C2010] xor 1;
    R.Memoria[$F210] := R.Memoria[$F210] xor 2;
    Cal := R.Pega($F000, $280);
    Msg := '';
    try
      C.Sessao(T, procedure begin M.GravaNoRadio(C) end);
    except
      on Ex: EConflito do
        Msg := Ex.Message;
    end;
    Confere(Msg <> '', 'restaura: o rádio mexido depois da leitura, e a gravação dá conflito');
    M.Salva(Arq);
    M.Free;
    M := Le(T);
    AbreBackup;
    Confere(N.DoArquivo and N.PodeGravar and not M.DoArquivo and not M.PodeGravar,
            'restaura: o backup aberto pode ser gravado sem mudança nenhuma, e o rádio lido não');
    C.Sessao(T, procedure begin N.GravaNoRadio(C) end);
    N.Gravou;
    Confere(RadioComoAMemoria(R, N) and not R.Lixo and not R.NaSessao, 'restaura: o rádio ficou byte a byte com o backup');
    Confere(Iguais(R.Pega($F000, $280), Cal) and Iguais(N.Atual(AREA_CALIBRACAO), Cal),
            'restaura: a calibração fica a do rádio, no rádio e na memória');
    Canais1 := False;
    Canais3 := False;
    Banco := False;
    for E in R.Gravados do
    begin
      Canais1 := Canais1 or (E = $1000);
      Canais3 := Canais3 or (E >= $3000) and (E < $4000);
      Banco := Banco or (E = $C2000);
    end;
    Confere(Canais1 and Banco and not Canais3, 'restaura: grava o que o rádio tinha diferente, e não o que era igual');
    Confere(N.GravouBancos and not N.DoArquivo and not N.PodeGravar,
            'restaura: gravou os bancos (o rádio pede a partida), e depois não há mais o que gravar');
    M.Free;
    M := Le(T);
    Confere((M.Canal(10).Nome = 'TESTE 10') and not M.Canal(2).Existe and (M.BancoNome(4) = 'NOVO') and
            M.BancoAtivo(4) and (M.Texto('CALLSIGN') = 'NOCALL') and (M.Frequencia(2) = 43300000) and
            (M.GrupoDtmf(1) = '9876') and (M.MemoriaRadio(brFM, 2).Nome = 'NOVA FM') and
            MesmasNotas(M.Notas, [Nota(988, 80), Nota(1319, 120)]), 'restaura: a releitura vê o backup');
    // de novo: o rádio já tem o backup, e nada se grava
    AbreBackup;
    C.Sessao(T, procedure begin N.GravaNoRadio(C) end);
    Confere((R.Gravados.Count = 0) and not N.GravouBancos, 'restaura: o rádio que já tem o backup não grava nada');
    // o C no lado B do rádio (TRIPLE), pelo WATCH do rádio e não pelo do backup: o VFO C diferente para tudo; igual,
    // não atrapalha
    N.Gravou;
    R.Memoria[$D2008] := 1;
    R.Poe($D2000 + 12, [Byte(Soma(R.Pega($D2000, 12), 12)), Byte(Soma(R.Pega($D2000, 12), 12) shr 8)]);
    R.Memoria[$D3010] := R.Memoria[$D3010] xor 1;
    AbreBackup;
    Msg := '';
    try
      C.Sessao(T, procedure begin N.GravaNoRadio(C) end);
    except
      on Ex: EConflito do
        Msg := Ex.Message;
    end;
    Confere(Msg.Contains('TRIPLE') and (R.Gravados.Count = 0) and not R.NaSessao,
            'restaura: o VFO C diferente com o C no lado B do rádio, e nada se grava');
    R.Memoria[$D3010] := R.Memoria[$D3010] xor 1;
    AbreBackup;
    Msg := '';
    try
      C.Sessao(T, procedure begin N.GravaNoRadio(C) end);
    except
      on Ex: Exception do
        Msg := Ex.Message;
    end;
    Confere((Msg = '') and (R.Memoria[$D2008] = 0), 'restaura: o VFO C igual não atrapalha, e o WATCH volta o do backup');
    TFile.Delete(Arq);
  finally
    C.Free;
    M.Free;
    N.Free;
  end;
end;

// A tela do rádio apagada pelo controle remoto (firmware v164): o bit 4 vai no quadro enquanto pedido, e sai no fim; e
// (v165) a tecla do rádio que acende a tela acaba o pedido, e o pedido novo apaga de novo.
procedure TesteTelaApagada;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  Estados, ComBit, SemBit, Acordou, DeNovo: Integer;
begin
  R := NovoRadio;
  T := R;
  Rem := TRemoto.Create;
  try
    Estados := 0;
    ComBit := 0;
    SemBit := 0;
    Acordou := 0;
    DeNovo := 0;
    Rem.Apaga(True);
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        case Estados of
          5:
            begin
              if R.RemBits and BIT_APAGA <> 0 then
                Inc(ComBit);
              Rem.Apaga(False);
            end;
          10:
            begin
              if R.RemBits and BIT_APAGA = 0 then
                Inc(SemBit);
              Rem.Apaga(True);
            end;
          15:
            R.Acorda := True;        // uma tecla do rádio
          20:
            begin
              if not Rem.Apagando and (R.RemBits and BIT_APAGA = 0) then
                Inc(Acordou);
              Rem.Apaga(True);       // a chave de novo em Apagada
            end;
          25:
            if Rem.Apagando and (R.RemBits and BIT_APAGA <> 0) and not R.Acorda then
              Inc(DeNovo);
          26:
            Rem.Parar := True;
        end;
      end;
    Rem.Executa(T, False);
    Confere((ComBit = 1) and (SemBit = 1) and (R.RemBits = 0),
            'remoto: a tela apagada vai no bit 4 enquanto pedida, sai quando não, e no fim nada fica');
    Confere(Acordou = 1, 'remoto: v165, a tecla do rádio que acende a tela acaba o pedido (a chave volta a Acesa)');
    Confere(DeNovo = 1, 'remoto: v165, e o pedido novo apaga de novo, sem o aviso velho');
  finally
    Rem.Free;
  end;
end;

// O controle remoto que se reconecta (v165): a ligação cai (o rádio emudece: o USB do cabo caiu), a porta não abre na
// primeira tentativa, e na seguinte o rádio volta; a primeira conexão que falha ainda dá o erro.
procedure TesteReligando;
var
  R1, R2, R3: TRadioBJSimulado;
  T1, T2, T3: ITransporte;
  Rem: TRemoto;
  Abertas, Quedas, Estados: Integer;
  Msgs, Msg: string;
begin
  R1 := NovoRadio;
  R2 := NovoRadio;
  T1 := R1;
  T2 := R2;
  Rem := TRemoto.Create;
  try
    Rem.PausaReligaMs := 0;
    Abertas := 0;
    Quedas := 0;
    Estados := 0;
    Msgs := '';
    Rem.OnRegistro := procedure(S: string) begin Msgs := Msgs + S + '|'; end;
    Rem.OnQueda := procedure begin Inc(Quedas); end;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Estados = 10 then
          R1.Mudo := True;
        if Estados = 20 then
          Rem.Parar := True;
      end;
    Rem.ExecutaReligando(
      function: ITransporte
      begin
        Inc(Abertas);
        case Abertas of
          1: Result := T1;
          2: raise EInOutError.Create('a porta sumiu');
        else
          Result := T2;
        end;
      end, False);
    Confere((Abertas = 3) and (Quedas = 1) and (Estados = 20) and Msgs.Contains('caiu') and Msgs.Contains('reconectado'),
            'remoto: v165, a ligação que cai se refaz sozinha, e a porta que não abre se tenta de novo (' + Msgs + ')');
  finally
    Rem.Free;
  end;
  R3 := NovoRadio;
  R3.Mudo := True;
  T3 := R3;
  Rem := TRemoto.Create;
  try
    Rem.PausaReligaMs := 0;
    Msg := '';
    try
      Rem.ExecutaReligando(function: ITransporte begin Result := T3; end, False);
    except
      on E: ESemRadio do
        Msg := E.Message;
    end;
    Confere(Msg <> '', 'remoto: v165, o rádio que nunca respondeu ainda dá o erro, sem ficar tentando');
  finally
    Rem.Free;
  end;
  // o firmware que este Tempra Link não conhece: o remoto nem começa, e o erro diz por quê
  R3 := NovoRadio;
  R3.Versao := 'V3.7T';
  T3 := R3;
  Rem := TRemoto.Create;
  try
    Rem.PausaReligaMs := 0;
    Msg := '';
    try
      Rem.ExecutaReligando(function: ITransporte begin Result := T3; end, False);
    except
      on E: EIncompativel do
        Msg := E.Message;
    end;
    Confere((Msg <> '') and (R3.RemQuadros = 0) and not R3.NaSessao,
            'remoto: o firmware de fora da faixa não recebe nenhum quadro (' + Msg + ')');
  finally
    Rem.Free;
  end;
end;

procedure TesteVelocidade;
var
  R: TRadioBJSimulado;
  M: TMemoriaBJ8300;
  Rem: TRemoto;
  Msg: string;
  Estados: Integer;
begin
  R := NovoRadio;
  M := Le(R);
  try
    Confere((R.Sessoes = 1) and (R.Ruido = 0) and (R.Porta = BAUD_CABO) and not M.Vazia,
            'velocidade: o firmware v160 (460800) le de primeira');
  finally
    M.Free;
  end;
  R := NovoRadio;
  R.Serial := BAUD_CABO_V157;
  M := Le(R);
  try
    Confere((R.Sessoes = 1) and (R.Ruido > 0) and (R.Porta = BAUD_CABO_V157) and not M.Vazia,
            'velocidade: o firmware v157 a v159 (115200) sem resposta a 460800, e le a 115200 numa sessao so');
  finally
    M.Free;
  end;
  R := NovoRadio;
  R.Serial := BAUD_CABO_ANTIGA;
  M := Le(R);
  try
    Confere((R.Sessoes = 1) and (R.Ruido > 0) and (R.Porta = BAUD_CABO_ANTIGA) and not M.Vazia,
            'velocidade: o firmware ate a v156 (57600) sem resposta a 460800 nem a 115200, e le a 57600 numa sessao so');
  finally
    M.Free;
  end;
  // o remoto: a 460800 de primeira, e a tela vem
  R := NovoRadio;
  Rem := TRemoto.Create;
  try
    Estados := 0;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Estados = 20 then
          Rem.Parar := True;
      end;
    R.Retrato := TFile.ReadAllBytes(TPath.Combine(Pasta, 'testes\retrato-9-menu-roger.bin'));
    Rem.Executa(R, True);
    Confere((R.Porta = BAUD_CABO) and (R.Ruido = 0) and (R.Retratos > 0),
            'velocidade: o remoto fala a 460800 com o firmware v160, e a tela vem');
  finally
    Rem.Free;
  end;
  R := NovoRadio;
  R.Serial := BAUD_CABO_ANTIGA;
  Rem := TRemoto.Create;
  try
    Msg := '';
    try
      Rem.Executa(R, True);
    except
      on E: ESemRadio do
        Msg := E.Message;
    end;
    Confere((Msg <> '') and (R.RemQuadros = 0), 'velocidade: o remoto nao fala com o firmware de antes (57600)');
  finally
    Rem.Free;
  end;
end;

// O CABLE SPEED (V4.3T): a porta que o remoto reabre depois da queda parte a 460800, e ele volta na velocidade em que
// falava; trocada pelo próprio remoto (o rádio grava e reinicia na nova), ele procura a nova, uma por tentativa.
procedure TesteVelocidadeReligando;

  procedure Religa(Antes, Depois: Cardinal; Aberturas: Integer; const Oque: string);
  var
    R1, R2: TRadioBJSimulado;
    T1, T2: ITransporte;
    Rem: TRemoto;
    Abertas, Estados: Integer;
    Msgs: string;
  begin
    R1 := NovoRadio;
    R1.Serial := Antes;
    R2 := NovoRadio;
    R2.Serial := Depois;
    T1 := R1;
    T2 := R2;
    Rem := TRemoto.Create;
    try
      Rem.PausaReligaMs := 0;
      Abertas := 0;
      Estados := 0;
      Msgs := '';
      Rem.OnRegistro := procedure(S: string) begin Msgs := Msgs + S + '|'; end;
      Rem.OnEstado :=
        procedure(Es: TEstadoRadio)
        begin
          Inc(Estados);
          if Estados = 10 then
            R1.Mudo := True;
          if Estados = 20 then
            Rem.Parar := True;
        end;
      Rem.ExecutaReligando(
        function: ITransporte
        begin
          Inc(Abertas);
          Rem.Parar := Rem.Parar or (Abertas > 5);   // sem achar a velocidade, o teste não fica preso
          if Abertas = 1 then
            Result := T1
          else
            Result := T2;
        end, False);
      Confere((Abertas = Aberturas) and (Estados = 20) and (R2.Porta = Depois) and (Rem.Velocidade = Depois) and
              Msgs.Contains('reconectado'),
              Format('%s (%d aberturas, a porta a %d)', [Oque, Abertas, R2.Porta]));
    finally
      Rem.Free;
    end;
  end;

begin
  Religa(BAUD_CABO, BAUD_CABO, 2, 'remoto: o cabo que cai a 460800 volta a 460800');
  Religa(BAUD_CABO_V157, BAUD_CABO_V157, 2, 'remoto: o cabo que cai a 115200 (CABLE SPEED) volta a 115200');
  Religa(BAUD_CABO_ANTIGA, BAUD_CABO_ANTIGA, 2, 'remoto: o cabo que cai a 57600 (CABLE SPEED) volta a 57600');
  Religa(BAUD_CABO_V157, BAUD_CABO_ANTIGA, 3, 'remoto: o CABLE SPEED trocado de 115200 para 57600, e ele acha a nova');
  Religa(BAUD_CABO_ANTIGA, BAUD_CABO, 3, 'remoto: o CABLE SPEED trocado de 57600 para 460800, e ele acha a nova');
end;

// Um transporte que avisa a cada leitura, com o relógio dele: o teste age no meio do Executa sem esperar resposta.
type
  TComRelogio = class(TInterfacedObject, ITransporte)
  private
    FT: ITransporte;
    FCada: TProc<UInt64>;
  public
    constructor Create(const T: ITransporte; Cada: TProc<UInt64>);
    procedure Escreve(const B: TBytes);
    function Le: TBytes;
    procedure LimpaEntrada;
    function Agora: UInt64;
    procedure Dorme(Ms: Cardinal);
    function Velocidade(Baud: Cardinal = 0): Cardinal;
  end;

constructor TComRelogio.Create(const T: ITransporte; Cada: TProc<UInt64>);
begin
  inherited Create;
  FT := T;
  FCada := Cada;
end;

procedure TComRelogio.Escreve(const B: TBytes);
begin
  FT.Escreve(B);
end;

function TComRelogio.Le: TBytes;
begin
  Result := FT.Le;
  FCada(FT.Agora);
end;

procedure TComRelogio.LimpaEntrada;
begin
  FT.LimpaEntrada;
end;

function TComRelogio.Agora: UInt64;
begin
  Result := FT.Agora;
end;

procedure TComRelogio.Dorme(Ms: Cardinal);
begin
  FT.Dorme(Ms);
end;

function TComRelogio.Velocidade(Baud: Cardinal): Cardinal;
begin
  Result := FT.Velocidade(Baud);
end;

// O rádio mudo com o PTT apertado (o TX pelo Bluetooth do celular, 18/11): a ligação não cai enquanto o PTT está
// apertado, e cai QUEDA_MS depois de ele soltar; e, com o PausaTelaNoPtt, o retrato não se pede com o PTT.
procedure TestePttMudo;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  Estados, RetratosNoPtt: Integer;
  Apertou, Soltou, Falhou: UInt64;
  Msg: string;
  Tela: TBytes;
begin
  R := NovoRadio;
  Rem := TRemoto.Create;
  try
    Estados := 0;
    Apertou := 0;
    Soltou := 0;
    Falhou := 0;
    T := TComRelogio.Create(R,
      procedure(Agora: UInt64)
      begin
        if (Apertou > 0) and (Soltou = 0) and (Agora > Apertou + 6000) then
        begin
          Rem.Ptt(False);
          Soltou := Agora;
        end;
      end);
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Estados = 5 then
        begin
          Rem.Ptt(True);
          R.Mudo := True;
          Apertou := R.Agora;
        end;
      end;
    Msg := '';
    try
      Rem.Executa(T, False);
    except
      on E: EFalha do
      begin
        Msg := E.Message;
        Falhou := R.Agora;
      end;
    end;
    Confere((Msg <> '') and (Soltou > 0) and (Falhou >= Soltou + QUEDA_MS) and (Falhou < Soltou + QUEDA_MS + 500),
            Format('remoto: o rádio mudo com o PTT apertado não derruba a ligação; solto, ela cai em %d s ' +
                   '(apertou %d, soltou %d, caiu %d: %s)', [QUEDA_MS div 1000, Apertou, Soltou, Falhou, Msg]));
  finally
    Rem.Free;
  end;

  // a pausa do retrato: com o PTT apertado, o quadro vai sem o pedido da tela, e o rádio não manda retrato
  R := NovoRadio;
  R.Retrato := Amostra('1-a-em-evidencia-recebendo', Tela);
  T := R;
  Rem := TRemoto.Create;
  try
    Rem.PausaTelaNoPtt := True;
    Estados := 0;
    RetratosNoPtt := -1;
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Inc(Estados);
        if Estados = 5 then
          Rem.Ptt(True);
        if Estados = 8 then
          RetratosNoPtt := R.Retratos;
        if Estados = 20 then
        begin
          Confere((R.RemBits and BIT_PTT <> 0) and (R.RemBits and BIT_TELA = 0) and (R.Retratos = RetratosNoPtt),
                  'remoto: com o PausaTelaNoPtt, o PTT apertado vai sem o pedido da tela, e nenhum retrato vem');
          Rem.Ptt(False);
        end;
        if Estados = 30 then
        begin
          Confere((R.RemBits and BIT_TELA <> 0) and (R.Retratos > RetratosNoPtt),
                  'remoto: solto o PTT, o pedido da tela e o retrato voltam');
          Rem.Parar := True;
        end;
      end;
    Rem.Executa(T, True);
  finally
    Rem.Free;
  end;
end;

// A tela pelo Bluetooth (v180): a fila do BLE do rádio (SimuladorBJ, FilaBle) perde o que não cabe. Com os 512 B até a
// v179 nenhum retrato chega inteiro; com os 736 da v180 e o UmRetratoPorVez, todos chegam, com teclas apertadas no meio
// e com a ligação lenta; e sem o UmRetratoPorVez, na ligação lenta, a fila enche de novo. Na ligação em que o retrato
// passa dos 2 s do RETRATO_ESPERA_MS, ou que varia (o PC de um usuário, 28/11), o que está chegando não se pede de novo:
// nada estraga, e o aviso de que a tela parou não pisca.
procedure TesteTelaBluetooth;
type
  TRodada = record
    Telas, Chegaram, Estragadas, Mandados, Perdidas: Integer;
    Parou, Tecla: Boolean;     // o aviso de que a tela parou; a tecla apertada no meio chegou ao rádio
  end;

  // Variacao: a cada estado, o intervalo da ligação passa a um entre Intervalo e Intervalo + Variacao
  function Roda(Fila, Intervalo, Variacao, PorEvento: Integer; UmPorVez: Boolean): TRodada;
  var
    R: TRadioBJSimulado;
    T: ITransporte;
    Rem: TRemoto;
    Ret, Outro, Tela: TBytes;
    Linha: string;
    M: TMatch;
    X: TRodada;
    Apertou: UInt64;
  begin
    X := Default(TRodada);
    RandSeed := 1;
    Apertou := 0;
    R := NovoRadio;
    R.FilaBle := Fila;
    R.IntervaloBle := Intervalo;
    R.PorEventoBle := PorEvento;
    Ret := Amostra('1-a-em-evidencia-recebendo', Tela);
    Outro := Amostra('9-menu-roger', Tela);
    R.Retrato := Ret;
    T := R;
    Rem := TRemoto.Create;
    try
      Rem.UmRetratoPorVez := UmPorVez;
      Rem.OnRegistro :=
        procedure(S: string)
        begin
          Linha := S;
        end;
      Rem.OnTela :=
        procedure(Px: TBytes; K: Integer)
        begin
          if Px <> nil then
            Inc(X.Telas);
          if K = TELA_SEM_RETRATO then
            X.Parou := True;
        end;
      // 10 s: a tela do rádio troca a cada segundo, e a tecla 5 se aperta no primeiro estado depois do 3o segundo e se
      // solta no primeiro que vier 1 s depois (na ligação lenta, de um estado ao outro passam mais de 2 s)
      Rem.OnEstado :=
        procedure(Es: TEstadoRadio)
        begin
          if R.Agora div 1000 mod 2 = 0 then
            R.Retrato := Ret
          else
            R.Retrato := Outro;
          if (Apertou = 0) and (R.Agora >= 3000) then
          begin
            Apertou := R.Agora;
            Rem.Aperta(TECLA_DIGITO[5]);
          end
          else if (Apertou = 0) or (R.Agora >= Apertou + 1000) then
            Rem.Solta;
          if R.RemTecla = TECLA_DIGITO[5] then
            X.Tecla := True;
          if Variacao > 0 then
            R.IntervaloBle := Intervalo + Random(Variacao + 1);
          Rem.Parar := R.Agora >= 10000;
        end;
      Rem.Executa(T, True);
    finally
      Rem.Free;
    end;
    M := TRegEx.Match(Linha, '(\d+)\D+(\d+)');
    if M.Success then
    begin
      X.Chegaram := StrToInt(M.Groups[1].Value);
      X.Estragadas := StrToInt(M.Groups[2].Value);
    end;
    X.Mandados := R.Retratos;
    X.Perdidas := R.Perdidas;
    Result := X;
  end;

  function Mostra(const X: TRodada): string;
  begin
    Result := Format('%d mandados, %d chegaram, %d estragados, %d notificações perdidas, %d telas, aviso %s, tecla %s',
                     [X.Mandados, X.Chegaram, X.Estragadas, X.Perdidas, X.Telas, BoolToStr(X.Parou, True),
                      BoolToStr(X.Tecla, True)]);
  end;

var
  X: TRodada;
begin
  X := Roda(FILA_BLE_V179, 30, 0, 4, True);
  Confere((X.Mandados > 0) and (X.Chegaram = 0) and (X.Telas = 0) and (X.Perdidas > 0) and X.Parou,
          'tela pelo Bluetooth: na fila de 512 B (até a v179) nenhum retrato chega inteiro (' + Mostra(X) + ')');
  X := Roda(FILA_BLE, 30, 0, 4, True);
  Confere((X.Chegaram >= 30) and (X.Chegaram >= X.Mandados - 1) and (X.Estragadas = 0) and (X.Perdidas = 0) and
          (X.Telas >= 8) and not X.Parou and X.Tecla,
          'tela pelo Bluetooth: na de 736 (v180), um por vez, todos chegam, com a tecla no meio (' + Mostra(X) + ')');
  X := Roda(FILA_BLE, 50, 0, 1, True);
  Confere((X.Chegaram >= 5) and (X.Chegaram >= X.Mandados - 1) and (X.Estragadas = 0) and (X.Perdidas = 0) and
          not X.Parou and X.Tecla,
          'tela pelo Bluetooth: na ligação lenta (um pacote a cada 50 ms), todos chegam, sem aviso (' + Mostra(X) +
          ')');
  X := Roda(FILA_BLE, 80, 0, 1, True);
  Confere((X.Chegaram >= 3) and (X.Chegaram >= X.Mandados - 1) and (X.Estragadas = 0) and (X.Perdidas = 0) and
          not X.Parou and X.Tecla,
          'tela pelo Bluetooth: a 80 ms por pacote o retrato passa de 2 s, não se pede de novo enquanto chega, e nada ' +
          'estraga nem avisa (' + Mostra(X) + ')');
  X := Roda(FILA_BLE, 40, 30, 1, True);
  Confere((X.Chegaram >= 4) and (X.Chegaram >= X.Mandados - 1) and (X.Estragadas = 0) and (X.Perdidas = 0) and
          not X.Parou and X.Tecla,
          'tela pelo Bluetooth: na ligação que varia de 40 a 70 ms por pacote, nada estraga nem avisa (' + Mostra(X) +
          ')');
  X := Roda(FILA_BLE, 50, 0, 1, False);
  Confere((X.Perdidas > 0) and (X.Estragadas > 0),
          'tela pelo Bluetooth: sem o UmRetratoPorVez, a ligação lenta enche a fila de novo (' + Mostra(X) + ')');
end;

// A tecla pelo Bluetooth com o rádio ocupado depois dela (SimuladorBJ, VoltaBle e OcupaTecla): o pedido da tela que o
// quadro de soltar a tecla, sem a tela, tira do lugar no rádio antes de ele o atender se pede de novo na hora. Até o
// 28/11 ele só voltava depois do RETRATO_ESPERA_MS, e a tela nova chegava até 2,8 s depois do clique (no PC do dono,
// "às vezes quase 2 s"). A demora vai do clique, numa hora sorteada, à tela trocada na janela; 120 s.
procedure TesteTeclaBluetooth;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  Tela: TBytes;
  Clique, ProximoClique: UInt64;
  Esperando: Boolean;
  Cliques, Maior: Integer;
begin
  RandSeed := 7;
  R := NovoRadio;
  R.FilaBle := FILA_BLE;
  R.IntervaloBle := 30;
  R.PorEventoBle := 2;
  R.VoltaBle := 10;
  R.OcupaTecla := 400;
  R.Retrato := Amostra('1-a-em-evidencia-recebendo', Tela);
  R.Outro := Amostra('9-menu-roger', Tela);
  T := R;
  Clique := 0;
  ProximoClique := 2000;
  Esperando := False;
  Cliques := 0;
  Maior := 0;
  Rem := TRemoto.Create;
  try
    Rem.UmRetratoPorVez := True;
    Rem.OnTela :=
      procedure(Px: TBytes; K: Integer)
      begin
        if (Px <> nil) and Esperando then
        begin
          Maior := Max(Maior, Integer(R.Agora - Clique));
          Inc(Cliques);
          Esperando := False;
        end;
      end;
    // o clique fora do ritmo das respostas: o Tique roda a cada leitura do rádio simulado
    R.Tique :=
      procedure
      begin
        if not Esperando and (R.Agora >= ProximoClique) then
        begin
          Rem.Aperta(TECLA_DIGITO[5]);
          Rem.Solta;
          Clique := R.Agora;
          Esperando := True;
          ProximoClique := R.Agora + 900 + UInt64(Random(800));
        end;
        Rem.Parar := R.Agora >= 120000;
      end;
    Rem.Executa(T, True);
  finally
    Rem.Free;
  end;
  Confere((R.TelasTomadas > 0) and (Cliques >= 60) and (Maior < 1500),
          Format('tela pelo Bluetooth: com o rádio ocupado depois da tecla, o pedido da tela que o soltar dela tira do ' +
                 'lugar se pede de novo na hora (%d pedidos tirados do lugar, %d cliques, a maior demora %d ms)',
                 [R.TelasTomadas, Cliques, Maior]));
end;

// O cabo depois do remoto pelo Bluetooth: toda escrita pelo BLE faz o rádio ignorar o cabo até o fim de uma sessão
// (SimuladorBJ.PeloBle), e o remoto não abre sessão; até o 28/11 o cabo só voltava desligando e ligando o rádio. O fim
// do remoto abre e fecha uma, e ela dá certo mesmo parando logo depois de um pedido da tela, com o retrato ainda vindo.
procedure TesteCaboDepoisDoBluetooth;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  Tela: TBytes;
  Registro: string;
begin
  R := NovoRadio;
  R.FilaBle := FILA_BLE;
  R.IntervaloBle := 50;
  R.PorEventoBle := 1;
  R.Retrato := Amostra('1-a-em-evidencia-recebendo', Tela);
  T := R;
  Registro := '';
  Rem := TRemoto.Create;
  try
    Rem.UmRetratoPorVez := True;
    Rem.PausaReligaMs := 0;
    Rem.OnRegistro :=
      procedure(S: string)
      begin
        Registro := Registro + S + '|';
      end;
    // o estado do pedido vem logo antes do retrato dele: parar ali deixa o retrato inteiro na fila do rádio
    Rem.OnEstado :=
      procedure(Es: TEstadoRadio)
      begin
        Rem.Parar := R.Agora >= 3000;
      end;
    Rem.ExecutaReligando(
      function: ITransporte
      begin
        Result := T;
      end, True);
  finally
    Rem.Free;
  end;
  Confere(not R.PeloBle and not R.NaSessao and (R.Sessoes = 2) and not Registro.Contains('cabo'),
          Format('remoto pelo Bluetooth: o fim abre e fecha uma sessão, e o rádio volta a ouvir o cabo (%d sessões, ' +
                 'registro: %s)', [R.Sessoes, Registro]));
end;

// Uma sessão que lê um bloco do rádio R (que quem chama segura): o erro ('' sem ele), e o que ela registrou.
function SessaoDeProva(R: TRadioBJSimulado; Tique: TProc<TCaboBJ>; out Registro: string): string;
var
  C: TCaboBJ;
  Linhas: string;
  Lido: TBytes;
begin
  Result := '';
  Linhas := '';
  C := TCaboBJ.Create;
  try
    C.OnRegistro :=
      procedure(S: string)
      begin
        Linhas := Linhas + S + '|';
      end;
    if Assigned(Tique) then
      Tique(C);
    try
      C.Sessao(R, procedure begin Lido := C.LeBloco($0000) end);
      if not Iguais(Lido, R.Pega($0000, BLOCO)) then
        Result := 'o bloco lido não é o do rádio';
    except
      on E: Exception do
        Result := E.ClassName + ': ' + E.Message;
    end;
  finally
    C.Free;
  end;
  Registro := Linhas;
end;

{ A entrada pelo Bluetooth, que falhava às vezes no PC do dono (30/12): uma resposta que se perde, se corta ou se repete
  em qualquer passo se resolve sozinha, com o silêncio que fecha a sessão e outra tentativa, e a terceira refaz a ligação.
  Nada vai fora de hora (o Lixo do simulador), e pelo cabo tudo segue como era. }
procedure TesteEntradaPeloBluetooth;
const
  PASSOS: array[1..5] of string = ('ao magic', 'ao F', 'à cifra', 'à leitura de teste', 'à leitura da versão');
  DEFEITOS: array[0..2] of string = ('perdida', 'cortada', 'repetida');
var
  R: TRadioBJSimulado;
  T: ITransporte;
  Rem: TRemoto;
  Registro, Erro: string;
  Passo, Defeito, Conta, Alvo, Escritas: Integer;
  Sobra: Boolean;
  Inicio: UInt64;

  procedure Novo;
  begin
    R := NovoRadio;
    R.FilaBle := FILA_BLE;
    T := R;
    Conta := 0;
    Escritas := 0;
  end;

begin
  Novo;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere((Erro = '') and (R.Sessoes = 1) and (R.Religadas = 0) and not R.Lixo and not Registro.Contains('de novo'),
          'Bluetooth: sem nada perdido, uma tentativa só (' + Erro + ')');
  for Passo := 1 to High(PASSOS) do
    for Defeito := 0 to High(DEFEITOS) do
    begin
      if (Defeito = 1) and (Passo in [1, 3]) then
        Continue;   // a resposta de um byte não se corta
      Novo;
      Alvo := Passo;
      R.NaVolta :=
        function(B: TBytes): TBytes
        begin
          Inc(Conta);
          Result := B;
          if Conta = Alvo then
            case Defeito of
              0: Result := nil;
              1: Result := Copy(B, 0, Length(B) div 2);
              2: Result := B + B;
            end;
        end;
      Erro := SessaoDeProva(R, nil, Registro);
      Sobra := (Passo = 5) and (Defeito = 2);   // a da versão repetida se joga fora no pedido do bloco
      Confere((Erro = '') and (R.Sessoes = IfThen(Sobra, 1, 2)) and (R.Religadas = 0) and not R.Lixo and
              not R.NaSessao and (Registro.Contains('Tentando de novo (2 de 3)') <> Sobra),
              Format('Bluetooth: a resposta %s %s se resolve sozinha (%d sessões, %s, %s)',
                     [PASSOS[Passo], DEFEITOS[Defeito], R.Sessoes, IfThen(Erro = '', 'sem erro', Erro),
                      IfThen(R.Lixo, 'COM byte fora de hora', 'nada fora de hora')]));
    end;
  // o que se perde na ida: cada escrita, do magic ao pedido da versão
  for Alvo := 1 to 5 do
  begin
    Novo;
    R.NaIda :=
      function(B: TBytes): TBytes
      begin
        Inc(Escritas);
        Result := B;
        if Escritas = Alvo then
          Result := nil;
      end;
    Erro := SessaoDeProva(R, nil, Registro);
    Confere((Erro = '') and (R.Religadas = 0) and not R.Lixo and not R.NaSessao and
            Registro.Contains('Tentando de novo (2 de 3)'),
            Format('Bluetooth: a escrita %d perdida se resolve na segunda tentativa (%s)',
                   [Alvo, IfThen(Erro = '', 'sem erro', Erro)]));
  end;
  // a ligação que não entrega nada até se refazer
  Novo;
  R.NaVolta :=
    function(B: TBytes): TBytes
    begin
      Result := B;
      if R.Religadas = 0 then
        Result := nil;
    end;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere((Erro = '') and (R.Religadas = 1) and (R.Sessoes = 3) and not R.Lixo,
          Format('Bluetooth: a terceira tentativa vai numa ligação nova (%d sessões, %d religada; %s)',
                 [R.Sessoes, R.Religadas, Erro]));
  // nem assim: o erro fala do Bluetooth, e não do cabo
  Novo;
  R.NaVolta := function(B: TBytes): TBytes begin Result := nil end;
  Inicio := R.Agora;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere(Erro.StartsWith('ESemRadio') and Erro.Contains('BLUETOOTH') and not Erro.Contains('cabo') and
          (R.Religadas = 1) and (R.Sessoes = 3) and not R.Lixo and (R.Agora - Inicio < 12000),
          Format('Bluetooth: três sem resposta param em %d ms, com o texto dele (%s)', [R.Agora - Inicio, Erro]));
  // quem cancela no meio da espera não a cumpre, e nada mais vai ao rádio
  Novo;
  R.NaVolta := function(B: TBytes): TBytes begin Result := nil end;
  R.NaIda := function(B: TBytes): TBytes begin Inc(Escritas); Result := B end;
  Erro := SessaoDeProva(R,
    procedure(C: TCaboBJ)
    begin
      R.Tique := procedure begin C.Cancelar := R.Agora >= 2000 end;
    end, Registro);
  Confere(Erro.StartsWith('ECancelado') and (R.Agora < 2100) and (Escritas = 1),
          Format('Bluetooth: o Cancelar vale no meio da espera (%d ms, %d escrita; %s)', [R.Agora, Escritas, Erro]));
  // o controle remoto: a entrada que falha não o para, e o Parar vale entre as tentativas
  for Defeito := 0 to 1 do
  begin
    Novo;
    R.NaVolta :=
      function(B: TBytes): TBytes
      begin
        Inc(Conta);
        Result := B;
        if (Conta = 2) or (Defeito = 1) then
          Result := nil;
      end;
    Registro := '';
    Erro := '';
    Rem := TRemoto.Create;
    try
      Rem.OnRegistro := procedure(S: string) begin Registro := Registro + S + '|' end;
      R.Tique := procedure begin Rem.Parar := R.Agora >= UInt64(IfThen(Defeito = 1, 2000, 12000)) end;
      try
        Rem.ExecutaReligando(function: ITransporte begin Result := T end, False);
      except
        on E: Exception do
          Erro := E.Message;
      end;
    finally
      Rem.Free;
    end;
    if Defeito = 0 then
      Confere((Erro = '') and (R.RemQuadros > 0) and Registro.Contains('Tentando de novo') and not R.Lixo and
              not R.PeloBle,
              Format('Bluetooth: o controle remoto liga na segunda tentativa (%d quadros; %s)', [R.RemQuadros, Erro]))
    else
      Confere((Erro = '') and (R.RemQuadros = 0) and (R.Agora < 2100),
              Format('Bluetooth: o Desconectar vale entre as tentativas (%d ms; %s)', [R.Agora, Erro]));
  end;
  // dentro da sessão: a leitura se pede de novo, a gravação não, e o fim sem o ACK espera o silêncio
  Novo;
  R.NaVolta :=
    function(B: TBytes): TBytes
    begin
      Inc(Conta);
      Result := B;
      if Conta = 6 then
        Result := Copy(B, 0, 40);
    end;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere((Erro = '') and (R.Sessoes = 1) and Registro.Contains('Pedindo de novo') and not R.Lixo,
          'Bluetooth: o bloco lido pela metade se pede de novo, na mesma sessão (' + Erro + ')');
  Novo;
  R.NaVolta :=
    function(B: TBytes): TBytes
    begin
      Inc(Conta);
      Result := B;
      if Conta = 7 then
        Result := nil;
    end;
  R.NaIda := function(B: TBytes): TBytes begin Result := B; if B[0] = Ord('E') then Inc(Escritas) end;
  Erro := SessaoDeProva(R, nil, Registro);
  Inicio := R.Agora;
  Confere((Erro = '') and (Escritas = 1) and (Inicio > 2500) and not R.Lixo,
          Format('Bluetooth: o fim sem confirmação espera a sessão fechar no silêncio (%d ms; %s)', [Inicio, Erro]));
  // o cabo: uma tentativa, com o texto dele
  R := NovoRadio;
  T := R;
  R.NaVolta := function(B: TBytes): TBytes begin Result := nil end;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere(Erro.StartsWith('ESemRadio') and Erro.Contains('cabo') and (Registro = '') and (R.Religadas = 0),
          'cabo: sem resposta, uma tentativa só e o texto do cabo, como antes');
  Conta := 0;
  R := NovoRadio;
  T := R;
  R.NaVolta := function(B: TBytes): TBytes begin Inc(Conta); Result := B; if Conta = 6 then Result := nil end;
  Erro := SessaoDeProva(R, nil, Registro);
  Confere(Erro.StartsWith('EFalha') and not Registro.Contains('de novo') and (R.Sessoes = 1),
          'cabo: o bloco que não vem para a leitura, como antes (' + Erro + ')');
end;

// Quem aparece na procura pelo Bluetooth: qualquer rádio com o firmware TEMPRA, o que ainda não existe também.
procedure TesteNomesDoBluetooth;
begin
  Confere(EhRadio('BJ8300-TEMPRA') and EhRadio('HF123D-TEMPRA') and EhRadio('BJ7800-TEMPRA') and
          EhRadio('XY1234-TEMPRA'), 'Bluetooth: os três nomes de hoje aparecem na procura, e o de um modelo novo também');
  Confere(not EhRadio('walkie-talkie') and not EhRadio('') and not EhRadio('TEMPRA') and
          not EhRadio('Fone TEMPRA 2') and not EhRadio('BJ8300-TEMPRA 2'),
          'Bluetooth: o de fábrica e os outros aparelhos não');
end;

{ O firmware que a conversa pelo cabo mostra (o Verificar da página Firmware): o TEMPRA com a velocidade em que
  respondeu, que dá a faixa da versão, o de fábrica e o rádio mudo. }
procedure TesteFirmwareNoRadio;
var
  R: TRadioBJSimulado;
  T: ITransporte;
  C: TCaboBJ;
  Baud: Cardinal;

  function Ve(Radio: TRadioBJSimulado): TCaboBJ;
  begin
    T := Radio;
    Result := TCaboBJ.Create;
    try
      Result.Sessao(T, procedure begin end);
    except
      on EIncompativel do ;
      on ESemRadio do ;
    end;
  end;

begin
  for Baud in BAUDS_CABO do
  begin
    R := NovoRadio;
    R.Serial := Baud;
    C := Ve(R);
    Confere((C.Firmware = fnTempra) and (C.Versao = FAIXA.Maxima) and not R.NaSessao,
            Format('firmware no rádio: o TEMPRA %s, com o cabo a %d', [C.Versao, Baud]));
    C.Free;
  end;
  // o de antes da v170: a leitura da versão traz o chip (o endereço dá a volta), sem o "TEMPRA "
  R := NovoRadio;
  R.Versao := '';
  R.Poe(VERSAO_CABO and $FFFFF, TEncoding.ASCII.GetBytes('TEMPRX V3.8T'));
  C := Ve(R);
  Confere((C.Firmware = fnTempra) and (C.Versao = '') and not R.NaSessao,
          'firmware no rádio: o TEMPRA de antes da v170 não diz a versão, nem com um texto parecido no chip');
  C.Free;
  R := NovoRadio;
  R.Fabrica := True;
  R.Serial := BAUD_CABO_ANTIGA;
  C := Ve(R);
  Confere((C.Firmware = fnFabrica) and not R.NaSessao and not R.Lixo, 'firmware no rádio: o de fábrica');
  C.Free;
  R := NovoRadio;
  R.Mudo := True;
  C := Ve(R);
  Confere(C.Firmware = fnNenhum, 'firmware no rádio: o mudo não mostra nenhum');
  C.Free;
end;

{ A gravação do firmware (GravadorBJ): os pacotes iguais aos do próprio BinTalk, a conferência do .anc (o de fábrica e
  o da release passam, um byte trocado e o tamanho errado não) e a conversa inteira contra o rádio simulado no modo
  UPDATE, com as falhas: resposta perdida, CRC errado, comando desconhecido, rádio mudo, rádio que cala no meio e o
  cancelamento. }
{ Os arquivos que o Tempra Link guarda sozinho (02/12): dos backups ficam os 30 automáticos mais novos do BJ-8300, e os
  do UV-17L e os salvos pelo botão (sem os segundos no nome, ou com outro nome) não entram; dos firmwares ficam os 5
  baixados por último (a versão no nome não ordena), e os do UV-17L (.kdhx) não entram. }
procedure TesteGuardados;
var
  D: string;
  I: Integer;
  A: TArray<string>;
begin
  D := TPath.Combine(TPath.GetTempPath, 'tl-bj-guardados');
  if TDirectory.Exists(D) then
    TDirectory.Delete(D, True);
  TDirectory.CreateDirectory(D);
  try
    for I := 1 to 35 do
      TFile.WriteAllText(TPath.Combine(D, Format('BJ8300-202612%.2d-1200%.2d.tempra', [1 + I div 10, I mod 60])), 'x');
    for var N in ['BJ8300-20261201-1200.tempra', 'meu backup.tempra', 'UV17L-20261201-120000.tempra',
                  'BJ8300-20261201-120000.tempra.bak'] do
      TFile.WriteAllText(TPath.Combine(D, N), 'x');
    A := BackupsAutomaticos(D, 'BJ8300-', '.tempra');
    Confere((Length(A) = 35) and (ExtractFileName(A[0]) = 'BJ8300-20261204-120035.tempra'),
            'guardados: os 35 backups automáticos do BJ, o mais novo primeiro');
    Confere(MantemOsPrimeiros(A, BACKUPS_MANTIDOS) = 5, 'guardados: a limpeza apaga os 5 que passam dos 30');
    A := BackupsAutomaticos(D, 'BJ8300-', '.tempra');
    Confere((Length(A) = 30) and (ExtractFileName(A[29]) = 'BJ8300-20261201-120006.tempra') and
            not TFile.Exists(TPath.Combine(D, 'BJ8300-20261201-120005.tempra')),
            'guardados: ficam os 30 mais novos');
    Confere(TFile.Exists(TPath.Combine(D, 'BJ8300-20261201-1200.tempra')) and
            TFile.Exists(TPath.Combine(D, 'meu backup.tempra')) and
            TFile.Exists(TPath.Combine(D, 'UV17L-20261201-120000.tempra')) and
            TFile.Exists(TPath.Combine(D, 'BJ8300-20261201-120000.tempra.bak')),
            'guardados: o salvo pelo botão, o de outro nome, o do UV-17L e o de outra extensão ficam');
    // os firmwares: a ordem é a da gravação na pasta, não a do nome
    for I := 0 to 6 do
    begin
      TFile.WriteAllBytes(TPath.Combine(D, Format('BJ8300_BANK_v4.%dT.anc', [9 - I])), TEncoding.ASCII.GetBytes('anc'));
      TFile.SetLastWriteTime(TPath.Combine(D, Format('BJ8300_BANK_v4.%dT.anc', [9 - I])), EncodeDate(2026, 12, 1 + I));
    end;
    TFile.WriteAllText(TPath.Combine(D, 'UV17L_v1.8T.kdhx'), 'kdhx');
    TFile.SetLastWriteTime(TPath.Combine(D, 'UV17L_v1.8T.kdhx'), EncodeDate(2026, 11, 1));
    A := FirmwaresBaixados(D, '', '.anc');
    Confere((Length(A) = 7) and (ExtractFileName(A[0]) = 'BJ8300_BANK_v4.3T.anc'),
            'guardados: os 7 firmwares do BJ, o baixado por último primeiro');
    Confere(MantemOsPrimeiros(A, FIRMWARES_MANTIDOS) = 2, 'guardados: a limpeza apaga os 2 que passam dos 5');
    Confere(not TFile.Exists(TPath.Combine(D, 'BJ8300_BANK_v4.9T.anc')) and
            not TFile.Exists(TPath.Combine(D, 'BJ8300_BANK_v4.8T.anc')) and
            TFile.Exists(TPath.Combine(D, 'BJ8300_BANK_v4.7T.anc')) and
            TFile.Exists(TPath.Combine(D, 'UV17L_v1.8T.kdhx')),
            'guardados: saem os 2 baixados primeiro, e o firmware do UV-17L fica');
    Confere((Resume(FirmwaresBaixados(D, '', '.anc')).Quantos = 5) and
            (Resume(FirmwaresBaixados(D, '', '.anc')).Bytes = 15),
            'guardados: o resumo conta os arquivos e os bytes');
  finally
    TDirectory.Delete(D, True);
  end;
end;

{ O ROGER em som (v192, unit SomRoger): o som em 8 kHz (o tom fica no lugar, o pico no cheio, sem o silêncio do fim,
  até 3 s), o registro com a soma do firmware (a do tests/teste_som.py: 0x1234 mais os bytes), o cabeçalho lido de
  volta, o WAV para ouvir, e pelo cabo: o cabeçalho dos três slots, gravar e apagar um slot com a leitura de volta, e
  o firmware de antes, que não guarda. }
procedure TesteSomRoger;
var
  A: TArray<Single>;
  S, Reg, W, B: TBytes;
  I, Cruzou, Ms: Integer;
  Nome, Msg: string;
  R: TRadioBJSimulado;
  T: ITransporte;
  C: TCaboBJ;
  Cab: TArray<TBytes>;
begin
  // 1 kHz a 44,1 kHz por 4 s, a meio volume, e 0,5 s de silêncio no fim
  SetLength(A, 44100 * 4 + 22050);
  for I := 0 to 44100 * 4 - 1 do
    A[I] := 0.5 * Sin(2 * Pi * 1000 * I / 44100);
  S := SomDe8kHz(A, 44100);
  Cruzou := 0;
  for I := 1 to High(S) do
    if (S[I - 1] < 128) <> (S[I] < 128) then
      Inc(Cruzou);
  Confere(Length(S) = SOM_MAX, Format('som: no máximo 3 s a 8 kHz (%d amostras)', [Length(S)]));
  Confere(Abs(Cruzou - 6000) <= 10, Format('som: o tom de 1 kHz fica em 1 kHz (%d cruzamentos em 3 s)', [Cruzou]));
  Confere((MaxIntValue(TArray<Integer>.Create(S[100], S[101], S[102], S[103], S[104], S[105], S[106], S[107])) >= 250),
          'som: no volume cheio');
  SetLength(A, 8000);
  for I := 0 to 7999 do
    if I < 4000 then
      A[I] := 0.3 * Sin(2 * Pi * 500 * I / 8000)
    else
      A[I] := 0;
  S := SomDe8kHz(A, 8000);
  Confere((Length(S) > 3900) and (Length(S) <= 4010), Format('som: sem o silêncio do fim (%d de 4000)', [Length(S)]));
  SetLength(A, 1000);
  for I := 0 to 999 do
    A[I] := 0;
  Confere(SomDe8kHz(A, 8000) = nil, 'som: só silêncio não dá som');
  Reg := RegistroDoSom(TBytes.Create(1, 2, 3, 250), 'roger do Zé');
  Confere((Length(Reg) = SOM_CABECALHO + 4) and (Reg[0] = Ord('S')) and (Reg[3] = Ord('1')) and
          (PWord(@Reg[4])^ = 4) and (PWord(@Reg[6])^ = $1234 + 256) and (Reg[16] = 1) and (Reg[19] = 250),
          'som: o registro (SND1, o número de amostras, a soma do firmware e as amostras)');
  Confere(DescreveSom(Reg, Nome, Ms) and (Nome = 'ROGER DO') and (Ms = 0),
          'som: o cabeçalho diz o nome (8 letras, em maiúsculas) e a duração');
  Reg := RegistroDoSom(S, 'beep');
  Confere(DescreveSom(Reg, Nome, Ms) and (Nome = 'BEEP') and (Ms = Length(S) * 1000 div 8000),
          'som: a duração em ms');
  B := Copy(Reg);
  B[0] := Ord('X');
  Confere(not DescreveSom(B, Nome, Ms) and not DescreveSom(nil, Nome, Ms), 'som: o cabeçalho estragado não confere');
  W := WavDoSom(S);
  Confere((Length(W) = 44 + Length(S)) and (PCardinal(@W[24])^ = 8000) and (PWord(@W[34])^ = 8),
          'som: o WAV de 8 kHz e 8 bits para ouvir');
  Confere((EnderecoDoSom(0) = $DF000) and (EnderecoDoSom(1) = $E5000) and (EnderecoDoSom(2) = $EB000),
          'som: os slots em 0xDF000, 0xE5000 e 0xEB000 (os do firmware)');

  // pelo cabo: o cabeçalho dos três slots, gravar o 2 e apagar
  R := NovoRadio;
  T := R;
  C := TCaboBJ.Create;
  try
    C.Sessao(T, procedure begin Cab := LeCabecalhosDosSons(C) end);
    Confere((Length(Cab) = 3) and not DescreveSom(Cab[1], Nome, Ms), 'som: o rádio sem som, os três slots vazios');
    C.Sessao(T, procedure begin GravaSom(C, 1, Reg) end);
    Confere(Iguais(R.Pega($E5000, Length(Reg)), Reg) and (R.Pega($DF000, 1)[0] = $FF) and
            (R.Pega($EB000, 1)[0] = $FF), 'som: o SOUND 2 gravado em 0xE5000, e os outros intactos');
    C.Sessao(T, procedure begin Cab := LeCabecalhosDosSons(C) end);
    Confere(DescreveSom(Cab[1], Nome, Ms) and (Nome = 'BEEP'), 'som: o cabeçalho lido de volta');
    C.Sessao(T, procedure begin ApagaSom(C, 1) end);
    C.Sessao(T, procedure begin Cab := LeCabecalhosDosSons(C) end);
    Confere(not DescreveSom(Cab[1], Nome, Ms), 'som: apagado, o slot volta a vazio');
  finally
    C.Free;
  end;
  // o firmware de antes da v192 responde o ACK e não grava: a mensagem pede a v192
  R := NovoRadio;
  R.V192 := False;
  T := R;
  C := TCaboBJ.Create;
  try
    Msg := '';
    try
      C.Sessao(T, procedure begin GravaSom(C, 0, Reg) end);
    except
      on E: EFalha do
        Msg := E.Message;
    end;
    Confere(Pos('v192', Msg) > 0, 'som: o firmware de antes não guarda o som, e a mensagem pede a v192 (' + Msg + ')');
  finally
    C.Free;
  end;
end;

procedure TesteGravadorBJ;
const
  // o PackageFmt.Packing do BinTe ANC Bootloader.exe, chamado por reflexão no .NET do Windows
  VETORES: array[0..6, 0..1] of string = (
    ('06', 'AA5501000642F2'), ('0110270000', 'AA55050001102700000BBF'), ('0100C20100', 'AA5505000100C201005CDC'),
    ('03', 'AA55010003E7A2'), ('02001000000400000000DEADBEEF', 'AA550E0002001000000400000000DEADBEEF976E'),
    ('02', 'AA55010002C6B2'), ('0400', 'AA5502000400E370'));
var
  Fab, Rel, Ksun, De7800, B: TBytes;
  A, A2, X: TAnc;
  I: Integer;

  function DeHex(const S: string): TBytes;
  var
    K: Integer;
  begin
    SetLength(Result, Length(S) div 2);
    for K := 0 to High(Result) do
      Result[K] := StrToInt('$' + Copy(S, 2 * K + 1, 2));
  end;

  function ParaHex(const D: TBytes): string;
  var
    V: Byte;
  begin
    Result := '';
    for V in D do
      Result := Result + IntToHex(V, 2);
  end;

  function Pedacos(Inicio, Tamanho, Quantos: Cardinal): TArray<TPedaco>;
  var
    K: Integer;
  begin
    SetLength(Result, Quantos);
    for K := 0 to Quantos - 1 do
    begin
      Result[K].Endereco := Inicio + Cardinal(K) * Tamanho;
      Result[K].Tamanho := Tamanho;
    end;
  end;

  // uma gravação contra o rádio simulado; devolve a classe da exceção ('' se terminou)
  function Grava(Falha: TProc<TRadioUpdate>; Cancela: Boolean; out R: TRadioUpdate; out Porta: IPortaGravacao): string;
  var
    G: TGravadorBJ;
  begin
    R := TRadioUpdate.Create(A2.Claro);
    Porta := R;
    R.Carregador := Pedacos($100000, 512, 3);
    // a imagem, com o último pedaço passando do fim do arquivo
    R.Imagem := Pedacos($200000, 1024, 4) + Pedacos(Length(A2.Claro) - 300, 512, 1);
    if Assigned(Falha) then
      Falha(R);
    G := TGravadorBJ.Create;
    try
      G.Cancelar := Cancela;
      try
        G.Grava(Porta, A2);
        Result := '';
      except
        on E: Exception do
          Result := E.ClassName;
      end;
    finally
      G.Free;
    end;
  end;

var
  R: TRadioUpdate;
  Porta: IPortaGravacao;
  Antes: UInt64;
begin
  for I := 0 to High(VETORES) do
    Confere(ParaHex(Empacota(DeHex(VETORES[I, 0]))) = VETORES[I, 1],
            'gravador: o pacote de ' + VETORES[I, 0] + ' é o do BinTalk');

  Fab := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\original\BJ8300_V0.12.anc'));
  Rel := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\releases\BJ8300_BANK_v4.7T.anc'));
  Confere((ConfereAnc(Fab, A) = '') and (A.Versao = 'V0.12') and A.Fabrica and (A.Radio = 'BJ-8300'),
          'gravador: o .anc de fábrica (V0.12) confere');
  // o V0.09 de fábrica do KSUN HF123D (1.7): outro tamanho, e a versão em outro lugar do app.bin
  Ksun := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\original\' + FABRICAS[1].Arquivo));
  Confere((ConfereAnc(Ksun, X) = '') and (X.Versao = 'V0.09') and X.Fabrica and (X.Radio = 'KSUN HF123D'),
          'gravador: o .anc de fábrica do KSUN HF123D (V0.09) confere');
  // o V0.17 de fábrica do BJ-7800 (1.8), menor que o do BJ-8300
  De7800 := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\original\' + FABRICAS[2].Arquivo));
  Confere((ConfereAnc(De7800, X) = '') and (X.Versao = 'V0.17') and X.Fabrica and (X.Radio = 'BJ-7800'),
          'gravador: o .anc de fábrica do BJ-7800 (V0.17) confere');
  for I in TArray<Integer>.Create(3, $40 + 7, Length(De7800) div 2, Length(De7800) - 30) do
  begin
    B := Copy(De7800);
    B[I] := B[I] xor $10;
    Confere(ConfereAnc(B, X) <> '', Format('gravador: no do BJ-7800, um byte trocado em %x é recusado', [I]));
  end;
  Confere((ConfereAnc(Copy(De7800, 0, Length(De7800) - 1), X) <> '') and (ConfereAnc(De7800 + [0], X) <> ''),
          'gravador: no do BJ-7800, um byte a menos ou a mais é recusado');
  for I := 0 to High(FABRICAS) do
  begin
    B := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\original\' + FABRICAS[I].Arquivo));
    Confere((Length(B) = FABRICAS[I].Tamanho) and SameText(Sha256De(B), FABRICAS[I].Sha256),
            'gravador: o tamanho e o SHA-256 do ' + FABRICAS[I].Arquivo + ' são os do programa');
  end;
  for I in TArray<Integer>.Create(3, $40 + 7, Length(Ksun) div 2, Length(Ksun) - 30) do
  begin
    B := Copy(Ksun);
    B[I] := B[I] xor $10;
    Confere(ConfereAnc(B, X) <> '', Format('gravador: no do KSUN HF123D, um byte trocado em %x é recusado', [I]));
  end;
  Confere((ConfereAnc(Copy(Ksun, 0, Length(Ksun) - 1), X) <> '') and (ConfereAnc(Ksun + [0], X) <> ''),
          'gravador: no do KSUN HF123D, um byte a menos ou a mais é recusado');
  Confere((ConfereAnc(Rel, A2) = '') and (A2.Versao = 'V4.7T') and not A2.Fabrica and (A2.Radio = 'BJ-8300'),
          'gravador: o .anc da release (V4.7T) confere');
  B := Copy(Fab);
  Kdh(B);
  Kdh(B);
  Confere(Iguais(B, Fab), 'gravador: a camada KDH, posta duas vezes, volta ao arquivo');
  Confere(not Iguais(A.Claro, Fab), 'gravador: e tirada, muda o arquivo');
  for I in TArray<Integer>.Create(3, $40 + 7, Length(Rel) div 2, Length(Rel) - 30) do
  begin
    B := Copy(Rel);
    B[I] := B[I] xor $10;
    Confere(ConfereAnc(B, X) <> '', Format('gravador: um byte trocado em %x é recusado', [I]));
  end;
  Confere(ConfereAnc(Copy(Rel, 0, Length(Rel) - 1), X) <> '', 'gravador: um byte a menos é recusado');
  Confere(ConfereAnc(nil, X) <> '', 'gravador: o arquivo vazio é recusado');
  // V4.6T: o .anc cresce de 6 x 4 KB em 6 x 4 KB (o arquivo TEMPRA), até 53 setores
  Confere(TamanhoAncValido(TAMANHO_ANC) and TamanhoAncValido(TAMANHO_ANC + PASSO_ANC) and
          TamanhoAncValido(TAMANHO_ANC + SETORES_TEMPRA * PASSO_ANC),
          'gravador: o tamanho de fábrica e os maiores em passos de 6 x 4 KB, até 53 setores, valem');
  Confere(not TamanhoAncValido(TAMANHO_ANC - 1) and not TamanhoAncValido(TAMANHO_ANC + 1) and
          not TamanhoAncValido(TAMANHO_ANC + 4096) and not TamanhoAncValido(TAMANHO_ANC + (SETORES_TEMPRA + 1) * PASSO_ANC),
          'gravador: o menor, o de passo errado e o de mais de 53 setores são recusados');
  if FileExists(TPath.Combine(Pasta, '..\firmware\build\BJ8300_BANK.anc')) then
  begin
    B := TFile.ReadAllBytes(TPath.Combine(Pasta, '..\firmware\build\BJ8300_BANK.anc'));
    Confere((ConfereAnc(B, X) = '') and (Length(B) > TAMANHO_ANC) and (X.Versao = FAIXA.Maxima),
            Format('gravador: o .anc do build (%s, %d bytes, com o TEMPRA) confere', [X.Versao, Length(B)]));
  end;

  Confere(Grava(nil, False, R, Porta) = '', 'gravador: a gravação inteira termina');
  Confere(R.Erros.Count = 0, 'gravador: o rádio não viu nada fora do protocolo ' + R.Erros.CommaText);
  Confere(R.Servidos = 8, 'gravador: os 8 pedaços pedidos vieram iguais ao arquivo sem a camada KDH');
  Confere(R.Terminou and (R.Fins = 1), 'gravador: o 04 leva o 03, e o rádio termina');
  Confere((R.Velocidades.Count = 2) and (R.Velocidades[0] = VELOCIDADE_TROCA) and
          (R.Velocidades[1] = VELOCIDADE_TRABALHO), 'gravador: a serial vai de 9600 a 10000 e a 115200, na hora certa');
  Confere(R.Repetidos = 1, 'gravador: o 01 de andamento faz o PC mandar de novo a última carga (uma vez)');
  Confere(R.Vazias = 0, Format('gravador: com o pacote do rádio já na fila, nenhuma leitura espera os 20 ms à toa (%d)',
                               [R.Vazias]));

  // a volta ao de fábrica do KSUN HF123D: o mesmo protocolo, com o arquivo dele
  X := A2;
  ConfereAnc(Ksun, A2);
  Confere((Grava(nil, False, R, Porta) = '') and (R.Erros.Count = 0) and (R.Servidos = 8) and R.Terminou,
          'gravador: o de fábrica do KSUN HF123D vai inteiro para o rádio simulado');
  ConfereAnc(De7800, A2);
  Confere((Grava(nil, False, R, Porta) = '') and (R.Erros.Count = 0) and (R.Servidos = 8) and R.Terminou,
          'gravador: o de fábrica do BJ-7800 vai inteiro para o rádio simulado');
  A2 := X;

  Confere(Grava(procedure(X: TRadioUpdate) begin X.PerdeResposta := 6 end, False, R, Porta) = '',
          'gravador: uma resposta perdida no meio do carregador: repete e termina');
  Confere((R.Erros.Count = 0) and (R.Servidos = 8) and (R.Repetidos >= 2), 'gravador: e serve tudo certo');
  Confere(Grava(procedure(X: TRadioUpdate) begin X.PerdeResposta := 1 end, False, R, Porta) = '',
          'gravador: a primeira resposta perdida: repete o 06 e termina');
  Confere(Grava(procedure(X: TRadioUpdate) begin X.EstragaResposta := 9 end, False, R, Porta) = '',
          'gravador: uma resposta com o CRC errado: repete e termina');
  Confere((R.Erros.Count = 0) and (R.Servidos = 8), 'gravador: e serve tudo certo');
  Confere(Grava(procedure(X: TRadioUpdate) begin X.DesconhecidoAntes := 4 end, False, R, Porta) = '',
          'gravador: um comando desconhecido não trava: repete e termina');
  Confere((R.Erros.Count = 0) and (R.Servidos = 8), 'gravador: e serve tudo certo');

  Confere(Grava(procedure(X: TRadioUpdate) begin X.Mudo := True end, False, R, Porta) = 'ESemRadio',
          'gravador: o rádio mudo dá "não respondeu"');
  Antes := R.Agora;
  Confere((Antes > 6 * ESPERA_PACOTE) and (Antes < 8 * ESPERA_PACOTE),
          'gravador: depois de 5 repetições, de 2 s em 2 s (como o BinTalk)');
  Confere(Grava(procedure(X: TRadioUpdate) begin X.CalaDepois := 7 end, False, R, Porta) = 'EFalha',
          'gravador: o rádio que cala no meio dá falha no meio da gravação');
  Confere(Grava(procedure(X: TRadioUpdate) begin X.Mudo := True end, True, R, Porta) = 'ECancelado',
          'gravador: antes de o rádio responder, dá para cancelar');
end;

{ Os releases pelo GitHub (Atualizacao), sem internet: a resposta de verdade da V3.7T (sem as notas,
  testes/github-release.json), com o SHA-256 que o GitHub dá igual ao do .anc da release no repositório, numa lista
  com releases inventados (um firmware da FAIXA, um mais novo, uma pré-release, um rascunho e um só do Tempra Link); a
  troca do programa; e a FAIXA, que acompanha o firmware/src/versao.h. }
procedure TesteAtualizacao;

  function Rel(const Tag, Extra, Arquivos: string): string;
  begin
    Result := '{"tag_name": "' + Tag + '", "html_url": "https://github.com/x/releases/tag/' + Tag + '"' + Extra +
              ', "assets": [' + Arquivos + ']}';
  end;

  function Arq(const Nome: string; Tamanho: Integer): string;
  begin
    Result := '{"name": "' + Nome + '", "size": ' + IntToStr(Tamanho) + ', "digest": "sha256:AB12", ' +
              '"browser_download_url": "https://x/' + Nome + '"}';
  end;

var
  P: TProcura;
  Real, Json, Exe, VersaoH: string;
  Velho, Novo: TBytes;
  Inventada: TFaixa;  // não "Faixa": no Delphi, ela esconderia a constante FAIXA
  Erro: string;
begin
  Real := TFile.ReadAllText(TPath.Combine(Pasta, 'testes\github-release.json'), TEncoding.UTF8);
  Confere(LeReleases('[' + Real + ']', FAIXA, 'BJ8300_BANK_v', '.anc', 'TempraLink-BJ8300_v', P) = '',
          'atualização: o release de verdade se lê');
  Confere((P.MaisNovo.Tag = 'v3.7T') and (P.MaisNovo.Arquivo = 'BJ8300_BANK_v3.7T.anc') and (P.MaisNovo.Versao = '3.7T') and
          (P.MaisNovo.Tamanho = TAMANHO_ANC) and P.MaisNovo.Url.EndsWith('/v3.7T/BJ8300_BANK_v3.7T.anc'),
          'atualização: o arquivo de firmware dele, com a versão e o tamanho');
  // o .anc da V3.7T saiu de firmware/releases na V4.0T: o SHA-256 dele, o do histórico
  Confere(P.MaisNovo.Sha256 = 'fc0890e41baac86ab2af503612a0452277ba7613271d71f5cdc2e67297538342',
          'atualização: o SHA-256 que o GitHub dá é o do .anc da V3.7T');
  Confere((P.Firmware.Arquivo = '') and (P.Programa.Arquivo = ''),
          'atualização: a V3.7T é de fora da FAIXA, e ainda não há Tempra Link publicado');
  Json := '[' + Rel('link-1.2', '', Arq('TempraLink-BJ8300_v1.2.exe', 5000000)) + ',' +
         Rel('v4.0T', '', Arq('BJ8300_BANK_v4.0T.anc', TAMANHO_ANC)) + ',' +
         Rel('v3.9T', ', "prerelease": true', Arq('BJ8300_BANK_v3.9T.anc', TAMANHO_ANC) + ',' +
             Arq('TempraLink-BJ8300_v9.0.exe', 1)) + ',' +
         Rel('v3.9.1T', ', "draft": true', Arq('BJ8300_BANK_v3.9.1T.anc', TAMANHO_ANC)) + ',' +
         Rel('v3.8T', '', Arq('BJ8300_BANK_v3.8T.anc', TAMANHO_ANC) + ',' + Arq('TempraLink-BJ8300_v1.1.exe', 5000000) +
             ',' + Arq('UV17L_v1.7T.kdhx', 60000)) + ',' + Real + ']';
  Inventada.Minima := 'V3.8T';
  Inventada.Maxima := 'V3.8T';
  Confere(LeReleases(Json, Inventada, 'BJ8300_BANK_v', '.anc', 'TempraLink-BJ8300_v', P) = '',
          'atualização: a lista com os releases inventados se lê');
  Confere((P.Firmware.Versao = '3.8T') and (P.Firmware.Tag = 'v3.8T') and (P.Firmware.Sha256 = 'ab12') and
          (P.MaisNovo.Versao = '4.0T') and (P.Programa.Versao = '1.2') and (P.Programa.Tag = 'link-1.2'),
          Format('atualização: o firmware da faixa (%s), o mais novo (%s) e o Tempra Link (%s), sem a pré-release nem ' +
                 'o rascunho', [P.Firmware.Versao, P.MaisNovo.Versao, P.Programa.Versao]));
  Confere(LeReleases('{"message": "Not Found"}', FAIXA, 'BJ8300_BANK_v', '.anc', 'TempraLink-BJ8300_v', P) <> '',
          'atualização: a resposta que não é lista é recusada');
  Confere(LeReleases('isto não é json', FAIXA, 'BJ8300_BANK_v', '.anc', 'TempraLink-BJ8300_v', P) <> '',
          'atualização: o que não é JSON é recusado');
  Confere((ComparaVersoes('v3.7T', 'V3.7T') = 0) and (ComparaVersoes('V0.12', 'v3.7T') < 0) and
          (ComparaVersoes('1.10T', '1.9T') > 0) and (ComparaVersoes('v1.6T', '1.6') = 0) and
          (ComparaVersoes('V3.8T', 'v3.7T') > 0), 'atualização: as versões se comparam número a número');
  Confere(Inventada.Contem('V3.8T') and Inventada.Contem('3.8T') and not Inventada.Contem('V3.7T') and not Inventada.Contem('V3.9T') and
          not Inventada.Contem(''), 'compatibilidade: a faixa tem as duas pontas, e nada fora delas');
  // a FAIXA vai até a versão do firmware deste repositório: subiu a versão, o Tempra Link tem de ser revisto
  VersaoH := TFile.ReadAllText(TPath.Combine(Pasta, '..\firmware\src\versao.h'));
  Confere(TRegEx.Match(VersaoH, '#define VERSAO "([^"]+)"').Groups[1].Value = FAIXA.Maxima,
          'compatibilidade: a FAIXA.Maxima (' + FAIXA.Maxima + ') é a do firmware/src/versao.h');
  // a troca do programa, numa pasta de teste: o novo no lugar e o velho ao lado; o que não é programa não entra
  Exe := TPath.Combine(TPath.GetTempPath, 'TempraLinkTroca\TempraLink.exe');
  TDirectory.CreateDirectory(ExtractFileDir(Exe));
  Velho := TEncoding.ASCII.GetBytes('MZ velho');
  Novo := TEncoding.ASCII.GetBytes('MZ novo');
  TFile.WriteAllBytes(Exe, Velho);
  Erro := TrocaPrograma(Exe, TEncoding.ASCII.GetBytes('PK zip'));
  Confere((Erro <> '') and (TEncoding.ASCII.GetString(TFile.ReadAllBytes(Exe)) = 'MZ velho') and
          not TFile.Exists(Exe + '.novo'), 'atualização: o que não é programa não troca nada');
  Erro := TrocaPrograma(Exe, Novo);
  Confere((Erro = '') and (TEncoding.ASCII.GetString(TFile.ReadAllBytes(Exe)) = 'MZ novo') and
          (TEncoding.ASCII.GetString(TFile.ReadAllBytes(Exe + '.antigo')) = 'MZ velho') and not TFile.Exists(Exe + '.novo'),
          'atualização: o programa novo no lugar, e o velho ao lado (' + Erro + ')');
  ApagaAntigo(Exe);
  Sleep(1500);
  Confere(not TFile.Exists(Exe + '.antigo'), 'atualização: o velho se apaga na abertura seguinte');
  TDirectory.Delete(ExtractFileDir(Exe), True);
  // o programa aberto se renomeia (é o que a troca faz com o Tempra Link que está rodando): este teste, ida e volta
  Confere(RenameFile(ParamStr(0), ParamStr(0) + '.prova') and RenameFile(ParamStr(0) + '.prova', ParamStr(0)),
          'atualização: o Windows deixa renomear o programa que está aberto');
end;

begin
  try
    Pasta := ParamStr(1);
    Menu := TMenu.Create(TFile.ReadAllText(TPath.Combine(Pasta, 'menu-bj8300.txt'), TEncoding.UTF8));
    try
      TesteMenu;
      TesteGuardados;
      TesteSomRoger;
      TesteCifra;
      TesteLeitura;
      TesteGravacao;
      TesteRecusas;
      TesteRegistros;
      TesteBackup;
      TesteCsv;
      TesteLogo;
      TesteRemoto;
      TesteRoger;
      TesteRestaura;
      TesteOrdem;
      TesteVigias;
      TesteTelaApagada;
      TesteReligando;
      TesteVelocidade;
      TesteVelocidadeReligando;
      TestePttMudo;
      TesteTelaBluetooth;
      TesteTeclaBluetooth;
      TesteCaboDepoisDoBluetooth;
      TesteEntradaPeloBluetooth;
      TesteNomesDoBluetooth;
      TesteMensagens(procedure(Ok: Boolean; const Oque: string) begin Confere(Ok, Oque) end);
      TesteRadio(procedure(Ok: Boolean; const Oque: string) begin Confere(Ok, Oque) end);
      TesteFirmwareNoRadio;
      TesteGravadorBJ;
      TesteAtualizacao;
      TesteAnuncios;
    finally
      Menu.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln('ERRO ', E.ClassName, ': ', E.Message);
      Inc(Erros);
    end;
  end;
  if Erros = 0 then
    Writeln('todos os testes passaram')
  else
    Writeln(Erros, ' teste(s) falharam');
  ExitCode := Erros;
end.
