unit SomCelular;

{ O som de um SOUND do ROGER no celular (v192): o arquivo vem do seletor do Android (MP3, WAV, M4A, OGG...) e o Android
  o decodifica (MediaExtractor e MediaCodec, que entrega PCM de 16 bits) em amostras mono de -1 a 1, como o
  AmostrasDoArquivo do Tempra Link do PC; daí em diante é a unit SomRoger, igual. No Windows (o app rodando no PC, para
  testar as telas), o seletor e a leitura do Windows (o Media Foundation da unit Melodia). }

interface

uses
  System.SysUtils;

// Abre o seletor de arquivos de som; Feito recebe o arquivo (no Android, o endereço content:// dele) e o nome curto.
procedure EscolheSom(const Feito: TProc<string, string>);
// O som do arquivo, mono e de -1 a 1, de InicioMs até InicioMs + MsLidos, e a taxa dele.
function AmostrasDoSom(const Arquivo: string; InicioMs, MsLidos: Integer; out Taxa: Integer): TArray<Single>;

implementation

{$IFDEF ANDROID}
uses
  System.Math, System.Messaging, System.Generics.Collections, Androidapi.JNIBridge, Androidapi.Jni, Androidapi.Helpers,
  Androidapi.JNI.GraphicsContentViewText, Androidapi.JNI.JavaTypes, Androidapi.JNI.Net, Androidapi.JNI.App,
  Androidapi.JNI.Media;

const
  PEDIDO_SOM = 19201;   // o código do pedido ao seletor

var
  Feito_: TProc<string, string>;
  Assinatura: Integer = 0;

procedure Recebeu(const Sender: TObject; const M: TMessage);
var
  R: TMessageResultNotification;
  Uri: Jnet_Uri;
  Nome: string;
begin
  R := TMessageResultNotification(M);
  if (R.RequestCode <> PEDIDO_SOM) or not Assigned(Feito_) then
    Exit;
  if (R.ResultCode <> TJActivity.JavaClass.RESULT_OK) or (R.Value = nil) or (R.Value.getData = nil) then
    Exit;
  Uri := R.Value.getData;
  // o último pedaço do endereço, sem a pasta (o seletor dá algo como "primary:Music/roger.mp3" ou "audio:123")
  Nome := JStringToString(Uri.getLastPathSegment);
  Nome := Nome.Substring(Nome.LastIndexOfAny([':', '/']) + 1);
  Feito_(JStringToString(Uri.toString), Nome);
end;

procedure EscolheSom(const Feito: TProc<string, string>);
var
  Pedido: JIntent;
begin
  Feito_ := Feito;
  if Assinatura = 0 then
    Assinatura := TMessageManager.DefaultManager.SubscribeToMessage(TMessageResultNotification, Recebeu);
  Pedido := TJIntent.JavaClass.init(TJIntent.JavaClass.ACTION_OPEN_DOCUMENT);
  Pedido.addCategory(TJIntent.JavaClass.CATEGORY_OPENABLE);
  Pedido.setType(StringToJString('audio/*'));
  TAndroidHelper.Activity.startActivityForResult(Pedido, PEDIDO_SOM);
end;

function AmostrasDoSom(const Arquivo: string; InicioMs, MsLidos: Integer; out Taxa: Integer): TArray<Single>;
var
  Ex: JMediaExtractor;
  Fmt: JMediaFormat;
  Dec: JMediaCodec;
  Info: JMediaCodec_BufferInfo;
  Faixa, I, K, Canais, N, Idx, Quadros: Integer;
  Mime: string;
  FimEntrada, FimSaida: Boolean;
  P: PSmallInt;
  Env: PJNIEnv;
  Desde, Ate, T: Int64;
  Lista: TList<Single>;
  Soma: Integer;
begin
  Taxa := 0;
  Lista := TList<Single>.Create;
  Ex := TJMediaExtractor.JavaClass.init;
  try
    Ex.setDataSource(TAndroidHelper.Context, TJnet_Uri.JavaClass.parse(StringToJString(Arquivo)), nil);
    Faixa := -1;
    for I := 0 to Ex.getTrackCount - 1 do
    begin
      Fmt := Ex.getTrackFormat(I);
      Mime := JStringToString(Fmt.getString(TJMediaFormat.JavaClass.KEY_MIME));
      if Mime.StartsWith('audio/') then
      begin
        Faixa := I;
        Break;
      end;
    end;
    if Faixa < 0 then
      raise Exception.Create('o arquivo não tem som');
    Ex.selectTrack(Faixa);
    Taxa := Fmt.getInteger(TJMediaFormat.JavaClass.KEY_SAMPLE_RATE);
    Canais := Max(1, Fmt.getInteger(TJMediaFormat.JavaClass.KEY_CHANNEL_COUNT));
    Desde := Int64(InicioMs) * 1000;
    Ate := Int64(InicioMs + MsLidos) * 1000;
    if InicioMs > 0 then
      Ex.seekTo(Desde, TJMediaExtractor.JavaClass.SEEK_TO_PREVIOUS_SYNC);
    Dec := TJMediaCodec.JavaClass.createDecoderByType(StringToJString(Mime));
    Dec.configure(Fmt, nil, nil, 0);
    Dec.start;
    try
      Info := TJMediaCodec_BufferInfo.JavaClass.init;
      Env := TJNIResolver.GetJNIEnv;
      FimEntrada := False;
      FimSaida := False;
      while not FimSaida do
      begin
        if not FimEntrada then
        begin
          Idx := Dec.dequeueInputBuffer(10000);
          if Idx >= 0 then
          begin
            N := Ex.readSampleData(Dec.getInputBuffer(Idx), 0);
            if (N < 0) or (Ex.getSampleTime > Ate) then
            begin
              Dec.queueInputBuffer(Idx, 0, 0, 0, TJMediaCodec.JavaClass.BUFFER_FLAG_END_OF_STREAM);
              FimEntrada := True;
            end
            else
            begin
              Dec.queueInputBuffer(Idx, 0, N, Ex.getSampleTime, 0);
              Ex.advance;
            end;
          end;
        end;
        Idx := Dec.dequeueOutputBuffer(Info, 10000);
        if Idx = TJMediaCodec.JavaClass.INFO_OUTPUT_FORMAT_CHANGED then
        begin
          Fmt := Dec.getOutputFormat;
          Taxa := Fmt.getInteger(TJMediaFormat.JavaClass.KEY_SAMPLE_RATE);
          Canais := Max(1, Fmt.getInteger(TJMediaFormat.JavaClass.KEY_CHANNEL_COUNT));
        end
        else if Idx >= 0 then
        begin
          if Info.size > 0 then
          begin
            // o PCM de 16 bits do decodificador, direto do buffer dele; cada quadro vira a média dos canais
            P := Env^.GetDirectBufferAddress(Env, (Dec.getOutputBuffer(Idx) as ILocalObject).GetObjectID);
            Inc(PByte(P), Info.offset);
            Quadros := Info.size div (2 * Canais);
            for I := 0 to Quadros - 1 do
            begin
              T := Info.presentationTimeUs + Int64(I) * 1000000 div Taxa;
              Soma := 0;
              for K := 0 to Canais - 1 do
              begin
                Inc(Soma, P^);
                Inc(P);
              end;
              if (T >= Desde) and (T < Ate) then
                Lista.Add(Soma / (Canais * 32768));
            end;
          end;
          Dec.releaseOutputBuffer(Idx, False);
          FimSaida := Info.flags and TJMediaCodec.JavaClass.BUFFER_FLAG_END_OF_STREAM <> 0;   // depois do fim da entrada
        end;
      end;
    finally
      Dec.stop;
      Dec.release;
    end;
    Result := Lista.ToArray;
  finally
    Ex.release;
    Lista.Free;
  end;
end;

{$ELSE}
uses
  FMX.Dialogs, Melodia;

procedure EscolheSom(const Feito: TProc<string, string>);
var
  D: TOpenDialog;
begin
  D := TOpenDialog.Create(nil);
  try
    D.Filter := 'Sons|*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac|Todos os arquivos (*.*)|*.*';
    if D.Execute then
      Feito(D.FileName, ExtractFileName(D.FileName));
  finally
    D.Free;
  end;
end;

function AmostrasDoSom(const Arquivo: string; InicioMs, MsLidos: Integer; out Taxa: Integer): TArray<Single>;
begin
  Result := AmostrasDoArquivo(Arquivo, InicioMs, MsLidos, Taxa);
end;
{$ENDIF}

end.
