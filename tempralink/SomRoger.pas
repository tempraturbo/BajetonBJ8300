unit SomRoger;

{ O ROGER em som (firmware v192, firmware/src/som.c): até 3 s de um MP3 ou WAV nos slots SOUND 1 a 3 do item ROGER.

  O rádio não decodifica MP3: quem abre o arquivo é o Tempra Link (no PC, pelo Media Foundation do Windows, a mesma
  leitura do "Importar MIDI ou som"; no celular, pelo decodificador do Android). Daqui sai o som em 8 kHz e 8 bits sem
  sinal (128 é o silêncio), no volume cheio, com o cabeçalho que o firmware confere antes de tocar:
    'SND1', o número de amostras (até 24000), a soma (0x1234 mais todos os bytes das amostras, em 16 bits) e um nome de
    até 8 letras, 16 B ao todo, e logo depois as amostras.
  Cada slot ocupa 6 setores do chip de dados (24 KB), em 0xDF000, 0xE5000 e 0xEB000. Os sons não entram na leitura do
  rádio nem no backup: só o cabeçalho de cada um se lê, para mostrar o que está lá, e cada slot se grava e se apaga
  sozinho, pelo cabo, com a leitura de volta (um firmware de antes da v192 responde o ACK sem gravar). Sem nada de
  janela: o app do PC, o do celular e os testes usam igual. }

interface

uses
  System.SysUtils, System.Classes, System.Math, CaboBJ;

const
  SONS = 3;
  SOM_TAXA = 8000;
  SOM_MAX = 24000;                 // 3 s
  SOM_MAX_MS = SOM_MAX * 1000 div SOM_TAXA;
  SOM_CABECALHO = 16;
  SOM_NOME = 8;

function EnderecoDoSom(Slot: Integer): Cardinal;
// O som do arquivo (mono, de -1 a 1, na taxa dele) em 8 kHz e 8 bits: filtrado abaixo de 3,6 kHz, sem a componente
// contínua, até 3 s, sem o silêncio do fim e no volume cheio (o pico em 127 do meio).
function SomDe8kHz(const A: TArray<Single>; Taxa: Integer): TBytes;
// O registro do slot: o cabeçalho e as amostras.
function RegistroDoSom(const S: TBytes; const Nome: string): TBytes;
// O que o cabeçalho diz: False se ele não confere (o slot apagado, ou com outra coisa). A soma das amostras só o rádio
// confere, na hora de tocar.
function DescreveSom(const Cabecalho: TBytes; out Nome: string; out Ms: Integer): Boolean;
// O som num WAV de 8 kHz, 8 bits e mono, para ouvir no PC antes de gravar.
function WavDoSom(const S: TBytes): TBytes;
// Pelo cabo, numa sessão aberta: o cabeçalho dos três slots, gravar um slot e apagar um slot.
function LeCabecalhosDosSons(C: TCaboBJ): TArray<TBytes>;
procedure GravaSom(C: TCaboBJ; Slot: Integer; const Registro: TBytes);
procedure ApagaSom(C: TCaboBJ; Slot: Integer);

implementation

uses
  Idioma, Transporte;

function EnderecoDoSom(Slot: Integer): Cardinal;
begin
  Result := $DF000 + Cardinal(Slot) * $6000;
end;

function SomDe8kHz(const A: TArray<Single>; Taxa: Integer): TBytes;
const
  CORTE = 3600;                   // Hz: o filtro do resampling, abaixo dos 4 kHz de Nyquist
  LADO = 8;                       // amostras de 8 kHz para cada lado do filtro
var
  Y: TArray<Single>;
  N, I, K, K0, K1: Integer;
  Passo, T, X, H, Soma, Media, Pico, Fc: Double;
begin
  Result := nil;
  if (Length(A) = 0) or (Taxa <= 0) then
    Exit;
  // um seno janelado (Hann) com o corte em CORTE, centrado em cada instante de 8 kHz; fora do arquivo o som vale 0, e
  // a divisão é sempre pela soma inteira do filtro (dividir pela parte dentro do arquivo dava um pico falso na borda)
  Passo := Taxa / SOM_TAXA;
  N := Min(SOM_MAX, Floor((Length(A) - 1) / Passo) + 1);
  SetLength(Y, N);
  Fc := CORTE / Taxa;
  for I := 0 to N - 1 do
  begin
    T := I * Passo;
    K0 := Ceil(T - LADO * Passo);
    K1 := Floor(T + LADO * Passo);
    Soma := 0;
    X := 0;
    for K := K0 to K1 do
    begin
      if K = T then
        H := 2 * Fc
      else
        H := Sin(2 * Pi * Fc * (K - T)) / (Pi * (K - T));
      H := H * (0.5 + 0.5 * Cos(Pi * (K - T) / (LADO * Passo)));
      if (K >= 0) and (K <= High(A)) then
        X := X + A[K] * H;
      Soma := Soma + H;
    end;
    if Soma <> 0 then
      Y[I] := X / Soma
    else
      Y[I] := 0;
  end;
  // sem a componente contínua, e o fim sem o silêncio (abaixo de 2% do pico)
  Media := 0;
  for I := 0 to N - 1 do
    Media := Media + Y[I];
  Media := Media / N;
  Pico := 0;
  for I := 0 to N - 1 do
  begin
    Y[I] := Y[I] - Media;
    Pico := Max(Pico, Abs(Y[I]));
  end;
  if Pico < 1E-4 then
    Exit;                         // só silêncio
  while (N > 1) and (Abs(Y[N - 1]) < 0.02 * Pico) do
    Dec(N);
  SetLength(Result, N);
  for I := 0 to N - 1 do
    Result[I] := Byte(EnsureRange(Round(128 + 127 * Y[I] / Pico), 1, 255));
end;

function RegistroDoSom(const S: TBytes; const Nome: string): TBytes;
var
  Soma: Word;
  I: Integer;
  A: AnsiString;
begin
  if (Length(S) = 0) or (Length(S) > SOM_MAX) then
    raise EArgumentException.Create('som fora de 1 a 24000 amostras');
  SetLength(Result, SOM_CABECALHO + Length(S));
  FillChar(Result[0], SOM_CABECALHO, 0);
  Result[0] := Ord('S');
  Result[1] := Ord('N');
  Result[2] := Ord('D');
  Result[3] := Ord('1');
  PWord(@Result[4])^ := Length(S);
  Soma := $1234;
  for I := 0 to High(S) do
    Soma := Word(Soma + S[I]);
  PWord(@Result[6])^ := Soma;
  A := AnsiString(UpperCase(Copy(Nome, 1, SOM_NOME)));
  for I := 1 to Length(A) do
    if A[I] in [' '..'~'] then
      Result[7 + I] := Byte(A[I])
    else
      Result[7 + I] := Ord('_');
  Move(S[0], Result[SOM_CABECALHO], Length(S));
end;

function DescreveSom(const Cabecalho: TBytes; out Nome: string; out Ms: Integer): Boolean;
var
  N, I: Integer;
begin
  Nome := '';
  Ms := 0;
  Result := (Length(Cabecalho) >= SOM_CABECALHO) and (Cabecalho[0] = Ord('S')) and (Cabecalho[1] = Ord('N')) and
            (Cabecalho[2] = Ord('D')) and (Cabecalho[3] = Ord('1'));
  if not Result then
    Exit;
  N := PWord(@Cabecalho[4])^;
  Result := (N > 0) and (N <= SOM_MAX);
  if not Result then
    Exit;
  Ms := N * 1000 div SOM_TAXA;
  for I := 8 to 15 do
    if (Cabecalho[I] >= 32) and (Cabecalho[I] < 127) then
      Nome := Nome + Char(Cabecalho[I])
    else
      Break;
end;

function WavDoSom(const S: TBytes): TBytes;
var
  M: TBytesStream;

  procedure Escreve(const Texto: AnsiString);
  begin
    M.WriteBuffer(Texto[1], Length(Texto));
  end;

  procedure Inteiro(V: Cardinal; Bytes: Integer);
  begin
    M.WriteBuffer(V, Bytes);
  end;

begin
  M := TBytesStream.Create;
  try
    Escreve('RIFF');
    Inteiro(36 + Length(S), 4);
    Escreve('WAVEfmt ');
    Inteiro(16, 4);
    Inteiro(1, 2);                // PCM
    Inteiro(1, 2);                // mono
    Inteiro(SOM_TAXA, 4);
    Inteiro(SOM_TAXA, 4);         // bytes por segundo
    Inteiro(1, 2);
    Inteiro(8, 2);
    Escreve('data');
    Inteiro(Length(S), 4);
    if Length(S) > 0 then
      M.WriteBuffer(S[0], Length(S));
    Result := Copy(M.Bytes, 0, M.Size);
  finally
    M.Free;
  end;
end;

function LeCabecalhosDosSons(C: TCaboBJ): TArray<TBytes>;
begin
  SetLength(Result, SONS);
  for var K := 0 to SONS - 1 do
    Result[K] := C.Le(EnderecoDoSom(K), BLOCO);
end;

procedure GravaSom(C: TCaboBJ; Slot: Integer; const Registro: TBytes);
var
  B, Lido: TBytes;
  D: Integer;
begin
  // em blocos de 64 B (o primeiro de cada setor o apaga), o último completado com FF, como o setor apagado
  B := Copy(Registro);
  SetLength(B, (Length(B) + BLOCO - 1) div BLOCO * BLOCO);
  FillChar(B[Length(Registro)], Length(B) - Length(Registro), $FF);
  C.Total := 2 * Length(B) div BLOCO;
  C.Feito := 0;
  D := 0;
  while D < Length(B) do
  begin
    C.GravaBloco(EnderecoDoSom(Slot) + Cardinal(D), Copy(B, D, BLOCO));
    Inc(D, BLOCO);
  end;
  Lido := C.Le(EnderecoDoSom(Slot), Length(B));
  if not CompareMem(@Lido[0], @B[0], Length(B)) then
    raise EFalha.Create(Tr('O rádio não guardou o som: os SOUND do ROGER precisam do firmware v192 ou mais novo.',
                           'The radio did not keep the sound: the ROGER SOUND slots need firmware v192 or newer.'));
end;

procedure ApagaSom(C: TCaboBJ; Slot: Integer);
var
  B, Lido: TBytes;
begin
  // um bloco de FF no começo do slot: o firmware apaga o setor do cabeçalho, e o som deixa de conferir
  SetLength(B, BLOCO);
  FillChar(B[0], BLOCO, $FF);
  C.Total := 2;
  C.Feito := 0;
  C.GravaBloco(EnderecoDoSom(Slot), B);
  Lido := C.Le(EnderecoDoSom(Slot), BLOCO);
  if not CompareMem(@Lido[0], @B[0], BLOCO) then
    raise EFalha.Create(Tr('O rádio não apagou o som: os SOUND do ROGER precisam do firmware v192 ou mais novo.',
                           'The radio did not erase the sound: the ROGER SOUND slots need firmware v192 or newer.'));
end;

end.
