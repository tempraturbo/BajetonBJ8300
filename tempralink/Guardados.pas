unit Guardados;

{ Os arquivos que o Tempra Link guarda sozinho (pedido do dono, 02/12): o backup de cada leitura do rádio, na pasta dos
  backups, e os firmwares baixados do GitHub, na pasta do firmware. As duas pastas são as mesmas dos dois Tempra Link
  (o do BJ-8300 e o do UV-17L), e cada um só mexe nos arquivos dele, pelo nome:
  - o backup automático é <prefixo>aaaammdd-hhnnss.tempra (o que o usuário salva pelo botão leva só a hora e o minuto,
    ou o nome que ele quiser, e nunca entra aqui);
  - o firmware baixado é <prefixo><versão><extensão>, com o nome do release.
  Ficam os mais novos: os backups pela data do nome, os firmwares pela data em que foram gravados na pasta. Também usado
  pelo app do celular, que guarda os backups dele na pasta do app. }

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Generics.Defaults;

const
  BACKUPS_MANTIDOS = 30;
  FIRMWARES_MANTIDOS = 5;

type
  TResumo = record
    Quantos: Integer;
    Bytes: Int64;
  end;

// os backups automáticos do rádio do prefixo, o mais novo primeiro
function BackupsAutomaticos(const Pasta, Prefixo, Extensao: string): TArray<string>;
// os firmwares baixados do prefixo e da extensão, o mais novo primeiro
function FirmwaresBaixados(const Pasta, Prefixo, Extensao: string): TArray<string>;
// apaga o que passar dos Quantos primeiros (os mais novos); devolve quantos apagou
function MantemOsPrimeiros(const Arquivos: TArray<string>; Quantos: Integer): Integer;
function Resume(const Arquivos: TArray<string>): TResumo;
// "37 arquivos, 1,4 MB"
function TextoDoResumo(const R: TResumo): string;

implementation

uses
  System.RegularExpressions, Idioma;

function EBackupAutomatico(const Nome, Prefixo, Extensao: string): Boolean;
begin
  Result := TRegEx.IsMatch(Nome, '^' + TRegEx.Escape(Prefixo) + '\d{8}-\d{6}' + TRegEx.Escape(Extensao) + '$',
                           [roIgnoreCase]);
end;

function BackupsAutomaticos(const Pasta, Prefixo, Extensao: string): TArray<string>;
var
  Lista: TList<string>;
begin
  Lista := TList<string>.Create;
  try
    if TDirectory.Exists(Pasta) then
      for var A in TDirectory.GetFiles(Pasta, Prefixo + '*' + Extensao) do
        if EBackupAutomatico(ExtractFileName(A), Prefixo, Extensao) then
          Lista.Add(A);
    // a data e a hora no nome: a ordem do nome é a do tempo
    Lista.Sort(TComparer<string>.Construct(
      function(const A, B: string): Integer
      begin
        Result := CompareText(ExtractFileName(B), ExtractFileName(A));
      end));
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

function FirmwaresBaixados(const Pasta, Prefixo, Extensao: string): TArray<string>;
var
  Lista: TList<string>;
begin
  Lista := TList<string>.Create;
  try
    if TDirectory.Exists(Pasta) then
      Lista.AddRange(TDirectory.GetFiles(Pasta, Prefixo + '*' + Extensao));
    // a versão no nome não ordena bem (V4.10T antes de V4.9T): vale a hora em que ele foi baixado
    Lista.Sort(TComparer<string>.Construct(
      function(const A, B: string): Integer
      var
        DA, DB: TDateTime;
      begin
        DA := TFile.GetLastWriteTime(A);
        DB := TFile.GetLastWriteTime(B);
        if DA > DB then
          Result := -1
        else if DA < DB then
          Result := 1
        else
          Result := CompareText(B, A);
      end));
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

function MantemOsPrimeiros(const Arquivos: TArray<string>; Quantos: Integer): Integer;
begin
  Result := 0;
  for var I := Quantos to High(Arquivos) do
    try
      TFile.Delete(Arquivos[I]);
      Inc(Result);
    except
      // um aberto em outro programa fica para a próxima vez
    end;
end;

function Resume(const Arquivos: TArray<string>): TResumo;
begin
  Result.Quantos := Length(Arquivos);
  Result.Bytes := 0;
  for var A in Arquivos do
    try
      Inc(Result.Bytes, TFile.GetSize(A));
    except
      // sumiu entre a lista e a conta
    end;
end;

function TextoDoResumo(const R: TResumo): string;
var
  Tamanho: string;
begin
  if R.Bytes >= 1024 * 1024 then
    Tamanho := FormatFloat('0.0', R.Bytes / (1024 * 1024)) + ' MB'
  else
    Tamanho := IntToStr((R.Bytes + 1023) div 1024) + ' KB';
  if R.Quantos = 1 then
    Result := Tr('1 arquivo, ', '1 file, ') + Tamanho
  else
    Result := Format(Tr('%d arquivos, %s', '%d files, %s'), [R.Quantos, Tamanho]);
end;

end.
