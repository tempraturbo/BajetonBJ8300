unit LogoCelular;

{ O logo de abertura do BJ-8300 (o formato está no LogoFormato.pas) de e para as imagens do FMX, como o Logo.pas faz
  com as da VCL. A redução é feita aqui, por médias: o desenho do FMX, com uma foto do celular, pularia pontos. }

interface

uses
  System.SysUtils, FMX.Graphics, LogoFormato;

// A imagem (PNG, JPG...) como o rádio a guarda: inteira com faixas pretas, ou preenchendo a tela e cortando as sobras.
// Giro: quantos quartos de volta para a direita antes disso (a foto deitada vem sem o giro da câmera).
function ImagemParaLogo(const Arquivo: TBytes; Inteira: Boolean; Giro: Integer): TBytes;
function LogoParaBitmap(const Logo: TBytes): TBitmap;
function LogoParaPng(const Logo: TBytes): TBytes;

implementation

uses
  System.Classes, System.Types, System.UITypes, System.Math, FMX.Surfaces, FMX.Types, Idioma;

const
  LADO_MAX = 1600;   // a foto já se abre reduzida a isto: o logo tem 160 x 138

type
  TCor = array[0..2] of Single;   // vermelho, verde e azul, de 0 a 255
  TPeso = record
    Primeiro: Integer;
    Pesos: TArray<Single>;        // nil: fora da imagem, preto
  end;

{ De onde vem cada ponto do destino, numa direção: o triângulo de largura igual à redução (na ampliação, a interpolação
  linear). Sem mudar de tamanho, cada ponto vem inteiro do seu. }
function PesosDe(Origem, Destino: Integer; Escala: Double): TArray<TPeso>;
var
  D, K, A, B: Integer;
  Raio, Centro, Soma, P: Double;
begin
  SetLength(Result, Destino);
  Raio := Max(1, 1 / Escala);
  for D := 0 to Destino - 1 do
  begin
    Centro := (D + 0.5 - Destino / 2) / Escala + Origem / 2 - 0.5;
    if (Centro < -0.5) or (Centro > Origem - 0.5) then
      Continue;
    A := Max(0, Ceil(Centro - Raio));
    B := Min(Origem - 1, Floor(Centro + Raio));
    Result[D].Primeiro := A;
    SetLength(Result[D].Pesos, B - A + 1);
    Soma := 0;
    for K := A to B do
    begin
      P := Max(0, 1 - Abs(K - Centro) / Raio);
      Result[D].Pesos[K - A] := P;
      Soma := Soma + P;
    end;
    for K := 0 to B - A do
      Result[D].Pesos[K] := Result[D].Pesos[K] / Soma;
  end;
end;

// Os pontos da imagem, já girados, uma linha atrás da outra.
procedure Abre(const Arquivo: TBytes; Giro: Integer; out Pontos: TArray<TAlphaColor>; out W, H: Integer);
var
  S: TBytesStream;
  Sup: TBitmapSurface;
  X, Y, SW, SH, Onde: Integer;
  P: PByte;
begin
  S := TBytesStream.Create(Arquivo);
  Sup := TBitmapSurface.Create;
  try
    if not TBitmapCodecManager.LoadFromStream(S, Sup, LADO_MAX) or (Sup.Width = 0) or (Sup.Height = 0) then
      raise EConvertError.Create(Tr('O arquivo não é uma imagem que o app abra (PNG, JPG ou BMP).',
                                    'The file is not an image the app can open (PNG, JPG or BMP).'));
    SW := Sup.Width;
    SH := Sup.Height;
    if Odd(Giro) then
    begin
      W := SH;
      H := SW;
    end
    else
    begin
      W := SW;
      H := SH;
    end;
    SetLength(Pontos, W * H);
    for Y := 0 to SH - 1 do
    begin
      P := Sup.Scanline[Y];
      for X := 0 to SW - 1 do
      begin
        case Giro and 3 of
          0: Onde := Y * W + X;
          1: Onde := X * W + (W - 1 - Y);
          2: Onde := (H - 1 - Y) * W + (W - 1 - X);
        else
          Onde := (H - 1 - X) * W + Y;
        end;
        // a cor vem multiplicada pela transparência: sobre o preto, é ela mesma
        Pontos[Onde] := PixelToAlphaColor(P, Sup.PixelFormat);
        Inc(P, Sup.BytesPerPixel);
      end;
    end;
  finally
    Sup.Free;
    S.Free;
  end;
end;

function ImagemParaLogo(const Arquivo: TBytes; Inteira: Boolean; Giro: Integer): TBytes;
var
  Pontos: TArray<TAlphaColor>;
  Meio: TArray<TCor>;     // já na largura do logo, ainda na altura da imagem
  Colunas, Linhas: TArray<TPeso>;
  W, H, X, Y, K, I, C: Integer;
  Escala: Double;
  P: Single;
  Cor: TCor;
  R: TAlphaColorRec;
  V: Word;
begin
  Abre(Arquivo, Giro, Pontos, W, H);
  if Inteira then
    Escala := Min(LOGO_VISIVEL / W, LOGO_ALTURA / H)
  else
    Escala := Max(LOGO_VISIVEL / W, LOGO_ALTURA / H);
  Colunas := PesosDe(W, LOGO_VISIVEL, Escala);
  Linhas := PesosDe(H, LOGO_ALTURA, Escala);
  SetLength(Meio, H * LOGO_VISIVEL);   // zerado: o preto
  for Y := 0 to H - 1 do
    for X := 0 to LOGO_VISIVEL - 1 do
      for K := 0 to High(Colunas[X].Pesos) do
      begin
        R := TAlphaColorRec(Pontos[Y * W + Colunas[X].Primeiro + K]);
        P := Colunas[X].Pesos[K];
        I := Y * LOGO_VISIVEL + X;
        Meio[I][0] := Meio[I][0] + P * R.R;
        Meio[I][1] := Meio[I][1] + P * R.G;
        Meio[I][2] := Meio[I][2] + P * R.B;
      end;
  SetLength(Result, LOGO_TAMANHO);
  for Y := 0 to LOGO_ALTURA - 1 do
    for X := 0 to LOGO_VISIVEL - 1 do
    begin
      Cor := Default(TCor);
      for K := 0 to High(Linhas[Y].Pesos) do
        for C := 0 to 2 do
          Cor[C] := Cor[C] + Linhas[Y].Pesos[K] * Meio[(Linhas[Y].Primeiro + K) * LOGO_VISIVEL + X][C];
      V := (Round(Cor[0]) * 31 + 127) div 255 shl 11 or (Round(Cor[1]) * 63 + 127) div 255 shl 5 or
           (Round(Cor[2]) * 31 + 127) div 255;
      I := (Y * LOGO_LARGURA + X) * 2;
      Result[I] := Byte(V);
      Result[I + 1] := V shr 8;
    end;
end;

// O logo numa superfície do FMX, para ver ou salvar.
function Superficie(const Logo: TBytes): TBitmapSurface;
var
  X, Y: Integer;
  P: PByte;
begin
  Result := TBitmapSurface.Create;
  Result.SetSize(LOGO_LARGURA, LOGO_ALTURA);
  for Y := 0 to LOGO_ALTURA - 1 do
  begin
    P := Result.Scanline[Y];
    for X := 0 to LOGO_LARGURA - 1 do
    begin
      AlphaColorToPixel($FF000000 or CorDoPixel(Logo, X, Y), P, Result.PixelFormat);
      Inc(P, Result.BytesPerPixel);
    end;
  end;
end;

function LogoParaBitmap(const Logo: TBytes): TBitmap;
var
  S: TBitmapSurface;
begin
  S := Superficie(Logo);
  try
    Result := TBitmap.Create;
    Result.Assign(S);
  finally
    S.Free;
  end;
end;

function LogoParaPng(const Logo: TBytes): TBytes;
var
  S: TBitmapSurface;
  B: TBytesStream;
begin
  S := Superficie(Logo);
  B := TBytesStream.Create;
  try
    if not TBitmapCodecManager.SaveToStream(B, S, '.png') then
      raise EConvertError.Create(Tr('A imagem não foi salva.', 'The image was not saved.'));
    Result := Copy(B.Bytes, 0, B.Size);
  finally
    B.Free;
    S.Free;
  end;
end;

end.
