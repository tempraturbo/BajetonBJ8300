unit SomCelular;

{ O som de um arquivo no celular (os SOUND do ROGER, v192, e a melodia tirada de um som): o Android o decodifica
  (MediaExtractor e MediaCodec, que entrega PCM de 16 bits) em amostras mono de -1 a 1, como o AmostrasDoArquivo do
  Tempra Link do PC; daí em diante são as units SomRoger e Melodia, iguais. O arquivo é o do ArquivosCelular (no
  Android, um endereço content://). No Windows (o app rodando no PC, para testar as telas), a leitura do Windows (o
  Media Foundation da unit Melodia). }

interface

uses
  System.SysUtils;

// O som do arquivo, mono e de -1 a 1, de InicioMs até InicioMs + MsLidos, e a taxa dele.
function AmostrasDoSom(const Arquivo: string; InicioMs, MsLidos: Integer; out Taxa: Integer): TArray<Single>;

implementation

{$IFDEF ANDROID}
uses
  System.Math, System.Generics.Collections, Androidapi.JNIBridge, Androidapi.Jni, Androidapi.Helpers,
  Androidapi.JNI.JavaTypes, Androidapi.JNI.Net, Androidapi.JNI.Media;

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
  Melodia;

function AmostrasDoSom(const Arquivo: string; InicioMs, MsLidos: Integer; out Taxa: Integer): TArray<Single>;
begin
  Result := AmostrasDoArquivo(Arquivo, InicioMs, MsLidos, Taxa);
end;
{$ENDIF}

end.
