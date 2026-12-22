unit ArquivosCelular;

{ Os arquivos de fora do app: abrir um que o usuário escolhe, salvar um onde ele quiser e compartilhar. No Android é o
  seletor do sistema (os documentos, o Drive, o cartão), que dá ao app só o arquivo escolhido, sem permissão nenhuma; o
  arquivo é um endereço content://, que se lê e se grava pelo ContentResolver. O compartilhar vai por uma cópia na pasta
  de cache, entregue pelo FileProvider (o EL_SecureFileSharing do .dproj). No Windows (o app rodando no PC, para testar
  as telas), as caixas de abrir e de salvar. }

interface

uses
  System.SysUtils;

// O seletor de arquivos: Mime no Android ('*/*', 'image/*'), Filtro no Windows. Feito recebe o endereço (para o
// LeArquivo) e o nome; quem desiste não chama o Feito.
procedure EscolheArquivo(const Mime, Filtro: string; const Feito: TProc<string, string>);
function LeArquivo(const Endereco: string): TBytes;
// Salva com o Nome sugerido, onde o usuário escolher; Feito recebe '' depois de gravado, ou o que falhou.
procedure SalvaArquivo(const Nome, Mime: string; const Dados: TBytes; const Feito: TProc<string>);
procedure Compartilha(const Nome, Mime: string; const Dados: TBytes);
procedure CompartilhaTexto(const Titulo, Conteudo: string);

implementation

uses
  System.Classes, System.IOUtils, Idioma,
{$IFDEF ANDROID}
  System.Messaging, Androidapi.JNIBridge, Androidapi.Helpers, Androidapi.JNI.GraphicsContentViewText,
  Androidapi.JNI.JavaTypes, Androidapi.JNI.Net, Androidapi.JNI.App, Androidapi.JNI.Os, Androidapi.JNI.Provider;
{$ELSE}
  FMX.Dialogs;
{$ENDIF}

{$IFDEF ANDROID}
const
  PEDIDO = 19201;                  // o código do pedido ao seletor
  TAMANHO_MAX = 64 * 1024 * 1024;  // nada do que o app abre chega perto disso

var
  Depois: TProc<Jnet_Uri>;         // o que fazer com o arquivo do seletor aberto (só há um de cada vez)
  Assinado: Boolean = False;

function Resolver: JContentResolver;
begin
  Result := TAndroidHelper.Context.getContentResolver;
end;

procedure Recebeu(const Sender: TObject; const M: TMessage);
var
  R: TMessageResultNotification;
  Aplica: TProc<Jnet_Uri>;
begin
  R := TMessageResultNotification(M);
  if R.RequestCode <> PEDIDO then
    Exit;
  Aplica := Depois;
  Depois := nil;
  if Assigned(Aplica) and (R.ResultCode = TJActivity.JavaClass.RESULT_OK) and (R.Value <> nil) and
     (R.Value.getData <> nil) then
    Aplica(R.Value.getData);
end;

procedure Pede(const Acao: JString; const Mime, Nome: string; const Aplica: TProc<Jnet_Uri>);
var
  I: JIntent;
begin
  if not Assinado then
    TMessageManager.DefaultManager.SubscribeToMessage(TMessageResultNotification, Recebeu);
  Assinado := True;
  I := TJIntent.JavaClass.init(Acao);
  I.addCategory(TJIntent.JavaClass.CATEGORY_OPENABLE);
  I.setType(StringToJString(Mime));
  if Nome <> '' then
    I.putExtra(TJIntent.JavaClass.EXTRA_TITLE, StringToJString(Nome));
  Depois := Aplica;
  TAndroidHelper.Activity.startActivityForResult(I, PEDIDO);
end;

// O nome que o dono do arquivo dá a ele; sem isso, o fim do endereço ("primary:Music/roger.mp3" -> "roger.mp3").
function NomeDe(const Uri: Jnet_Uri): string;
var
  C: JCursor;
  K: Integer;
begin
  Result := '';
  C := Resolver.query(Uri, nil, nil, nil, nil);
  if C <> nil then
    try
      K := C.getColumnIndex(StringToJString('_display_name'));   // OpenableColumns.DISPLAY_NAME
      if (K >= 0) and C.moveToFirst then
        Result := JStringToString(C.getString(K));
    finally
      C.close;
    end;
  if Result = '' then
  begin
    Result := JStringToString(Uri.getLastPathSegment);
    Result := Result.Substring(Result.LastIndexOfAny([':', '/']) + 1);
  end;
end;

procedure EscolheArquivo(const Mime, Filtro: string; const Feito: TProc<string, string>);
begin
  Pede(TJIntent.JavaClass.ACTION_OPEN_DOCUMENT, Mime, '',
    procedure(Uri: Jnet_Uri)
    begin
      Feito(JStringToString(Uri.toString), NomeDe(Uri));
    end);
end;

function LeArquivo(const Endereco: string): TBytes;
var
  E: JInputStream;
  Bloco: TJavaArray<Byte>;
  N: Integer;
  S: TBytesStream;
begin
  E := Resolver.openInputStream(TJnet_Uri.JavaClass.parse(StringToJString(Endereco)));
  if E = nil then
    raise EInOutError.Create(Tr('O arquivo não abriu.', 'The file did not open.'));
  S := TBytesStream.Create;
  Bloco := TJavaArray<Byte>.Create(65536);
  try
    N := E.read(Bloco);
    while N >= 0 do
    begin
      if N > 0 then
        S.WriteBuffer(TAndroidHelper.TJavaArrayToTBytes(Bloco), N);
      if S.Size > TAMANHO_MAX then
        raise EInOutError.Create(Tr('O arquivo é grande demais.', 'The file is too big.'));
      N := E.read(Bloco);
    end;
    Result := Copy(S.Bytes, 0, S.Size);
  finally
    Bloco.Free;
    S.Free;
    E.close;
  end;
end;

procedure SalvaArquivo(const Nome, Mime: string; const Dados: TBytes; const Feito: TProc<string>);
begin
  Pede(TJIntent.JavaClass.ACTION_CREATE_DOCUMENT, Mime, Nome,
    procedure(Uri: Jnet_Uri)
    var
      E: JOutputStream;
      B: TJavaArray<Byte>;
      Erro: string;
    begin
      Erro := '';
      try
        E := Resolver.openOutputStream(Uri, StringToJString('wt'));
        if E = nil then
          raise EInOutError.Create(Tr('O arquivo não abriu para gravar.', 'The file did not open for writing.'));
        B := TAndroidHelper.TBytesToTJavaArray(Dados);
        try
          E.write(B);
          E.flush;
        finally
          B.Free;
          E.close;
        end;
      except
        on X: Exception do
          Erro := X.Message;
      end;
      Feito(Erro);
    end);
end;

procedure MandaPara(const I: JIntent; const Titulo: string);
begin
  TAndroidHelper.Activity.startActivity(TJIntent.JavaClass.createChooser(I, StrToJCharSequence(Titulo)));
end;

procedure Compartilha(const Nome, Mime: string; const Dados: TBytes);
var
  Pasta, Arq: string;
  I: JIntent;
begin
  // na pasta de cache de fora, que o FileProvider do Delphi serve; cada envio troca a cópia do anterior
  Pasta := TPath.Combine(JStringToString(TAndroidHelper.Context.getExternalCacheDir.getAbsolutePath), 'enviados');
  if TDirectory.Exists(Pasta) then
    TDirectory.Delete(Pasta, True);
  TDirectory.CreateDirectory(Pasta);
  Arq := TPath.Combine(Pasta, Nome);
  TFile.WriteAllBytes(Arq, Dados);
  I := TJIntent.JavaClass.init(TJIntent.JavaClass.ACTION_SEND);
  I.setType(StringToJString(Mime));
  I.putExtra(TJIntent.JavaClass.EXTRA_STREAM, TJParcelable.Wrap(TAndroidHelper.JFileToJURI(
    TJFile.JavaClass.init(StringToJString(Arq)))));
  I.addFlags(TJIntent.JavaClass.FLAG_GRANT_READ_URI_PERMISSION);
  MandaPara(I, Nome);
end;

procedure CompartilhaTexto(const Titulo, Conteudo: string);
var
  I: JIntent;
begin
  I := TJIntent.JavaClass.init(TJIntent.JavaClass.ACTION_SEND);
  I.setType(StringToJString('text/plain'));
  I.putExtra(TJIntent.JavaClass.EXTRA_SUBJECT, StringToJString(Titulo));
  I.putExtra(TJIntent.JavaClass.EXTRA_TEXT, StringToJString(Conteudo));
  MandaPara(I, Titulo);
end;

{$ELSE}

procedure EscolheArquivo(const Mime, Filtro: string; const Feito: TProc<string, string>);
var
  D: TOpenDialog;
begin
  D := TOpenDialog.Create(nil);
  try
    D.Filter := Filtro + '|' + Tr('Todos os arquivos', 'All files') + ' (*.*)|*.*';
    if D.Execute then
      Feito(D.FileName, ExtractFileName(D.FileName));
  finally
    D.Free;
  end;
end;

function LeArquivo(const Endereco: string): TBytes;
begin
  Result := TFile.ReadAllBytes(Endereco);
end;

procedure SalvaArquivo(const Nome, Mime: string; const Dados: TBytes; const Feito: TProc<string>);
var
  D: TSaveDialog;
  Erro: string;
begin
  D := TSaveDialog.Create(nil);
  try
    D.FileName := Nome;
    if not D.Execute then
      Exit;
    Erro := '';
    try
      TFile.WriteAllBytes(D.FileName, Dados);
    except
      on X: Exception do
        Erro := X.Message;
    end;
  finally
    D.Free;
  end;
  Feito(Erro);
end;

procedure Compartilha(const Nome, Mime: string; const Dados: TBytes);
begin
  SalvaArquivo(Nome, Mime, Dados, procedure(Erro: string) begin end);
end;

procedure CompartilhaTexto(const Titulo, Conteudo: string);
begin
  Compartilha(Titulo + '.txt', 'text/plain', TEncoding.UTF8.GetBytes(Conteudo));
end;
{$ENDIF}

end.
