unit Bluetooth;

{ O Bluetooth do BJ-8300 pelo Bluetooth LE do Windows e do Android: EXPERIMENTAL. Ninguém provou ainda que o rádio programa por
  ele. O que se sabe: o rádio tem o Bluetooth do próprio chip (JieLi AC695X, com JL_SPP e BLE no firmware), o item
  SYSTEM > BLUETOOTH o liga, e o driver do CHIRP diz que o RT-900 BT, o primo dele, programa por BLE com o mesmo
  protocolo do cabo.

  E o que a leitura do firmware mostrou (sem teste no rádio): a tabela do GATT tem o serviço FFE0, com a
  característica FFE1 de escrita e notificação, e o que se escreve nela cai no mesmo buffer que o cabo enche, com o
  mesmo magic; a resposta volta por notificação na FFE1. O AE00 da JieLi (AE01 e AE02) é outro protocolo, e o SPP
  clássico não chega a esse buffer: parear o rádio como porta COM não serve para programar. Depois de qualquer escrita
  pelo BLE, o rádio ignora o cabo até o fim de uma sessão ou a partida (o controle remoto fecha uma no fim, o
  Remoto.SoltaCabo; o dono viu isso no rádio em 28/11).

  Então isto procura os rádios (os aparelhos BLE que anunciam o NOME_RADIO), conecta no escolhido, escreve no Registro
  todos os serviços e características que ele anuncia (para o próximo passo, se não der certo) e usa a FFE1; sem ela, o
  primeiro serviço fora dos padrões que tenha uma característica de escrita e uma de notificação. O protocolo em cima é
  o mesmo do cabo (CaboBJ.pas).

  Duas armadilhas do Delphi no Windows (1.1, issue #1 do GitHub): a escrita (WriteCharacteristic) volta na hora e escreve
  numa thread, que lê o valor da característica só quando roda; e a procura cria o observador do WinRT na thread de quem
  chama, que aqui é a da tarefa, sem COM. Por isso o Escreve espera cada pedaço antes de pôr o seguinte (senão o "SEND"
  da cifra, 20 + 5 bytes, chegava trocado), e a partida deixa um MTA no processo (CoIncrementMTAUsage), sem o qual o
  observador não nascia e o destrutor do adaptador estourava (o access violation do StopDiscovery). }

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Bluetooth, Transporte;

const
  // o nome que o firmware TEMPRA anuncia desde a V4.3T (v179): a procura só mostra ele, sem os fones, celulares e TVs
  // em volta. O de fábrica e os TEMPRA de antes anunciam walkie-talkie e não aparecem (com eles, o cabo).
  NOME_RADIO = 'BJ8300-TEMPRA';

type
  TRadioBLE = record
    Nome, Endereco: string;
    Aparelho: TBluetoothLEDevice;  // é do TBluetoothLEManager, que o guarda entre as procuras
  end;

  TTransporteBLE = class(TInterfacedObject, ITransporte)
  private
    FAparelho: TBluetoothLEDevice;
    FEscrita, FAviso: TBluetoothGattCharacteristic;
    FChegou: TBytes;
    FTrava: TCriticalSection;
    FSinal: TEvent;
    FEscreveu: TEvent;                 // o pedaço que o Windows acabou de escrever (Escreve)
    FStatusEscrita: TBluetoothGattStatus;
    procedure Leu(const Sender: TObject; const C: TBluetoothGattCharacteristic; Status: TBluetoothGattStatus);
    procedure Escreveu(const Sender: TObject; const C: TBluetoothGattCharacteristic; Status: TBluetoothGattStatus);
  public
    constructor Create(Aparelho: TBluetoothLEDevice; Registra: TProc<string>);
    destructor Destroy; override;
    procedure Escreve(const B: TBytes);
    function Le: TBytes;
    procedure LimpaEntrada;
    function Agora: UInt64;
    procedure Dorme(Ms: Cardinal);
    function Velocidade(Baud: Cardinal = 0): Cardinal;
  end;

// Os rádios em volta que anunciam o NOME_RADIO, procurando por EsperaMs (fora da thread da janela: espera o fim da
// procura).
function ProcuraRadios(EsperaMs: Cardinal): TArray<TRadioBLE>;
// O aparelho de um endereço já conhecido (o rádio que se usou antes), procurando até ele aparecer, por no máximo
// EsperaMs; não achado, ESemRadio. Fora da thread da janela.
function AchaRadio(const Endereco: string; EsperaMs: Cardinal): TRadioBLE;

implementation

uses
{$IFDEF MSWINDOWS}
  Winapi.Windows,
{$ENDIF}
  Idioma;

const
{$IFDEF ANDROID}
  AQUI_PT = 'celular';
  AQUI_EN = 'phone';
{$ELSE}
  AQUI_PT = 'PC';
  AQUI_EN = 'PC';
{$ENDIF}
  PEDACO = 20;
  ESPERA_ESCRITA_MS = 3000;  // um pedaço escrito com resposta leva um ou dois intervalos de conexão (até uns 100 ms)
  FFE1: TBluetoothUUID = '{0000FFE1-0000-1000-8000-00805F9B34FB}';  // o que cabe numa escrita com o MTU de 23 bytes, o menor que o BLE garante

type
  // o fim da procura chega por evento: um objeto só para segurar o sinal (e, no AchaRadio, o aparelho procurado)
  TEspera = class
    Fim: TEvent;
    Endereco: string;
    Achado: TBluetoothLEDevice;
    procedure Acabou(const Sender: TObject; const Lista: TBluetoothLEDeviceList);
    procedure Viu(const Sender: TObject; const Aparelho: TBluetoothLEDevice; Rssi: Integer;
      const Resposta: TScanResponse);
  end;

procedure TEspera.Acabou(const Sender: TObject; const Lista: TBluetoothLEDeviceList);
begin
  Fim.SetEvent;
end;

procedure TEspera.Viu(const Sender: TObject; const Aparelho: TBluetoothLEDevice; Rssi: Integer;
  const Resposta: TScanResponse);
begin
  if (Achado = nil) and SameText(Aparelho.Address, Endereco) then
  begin
    Achado := Aparelho;
    Fim.SetEvent;
  end;
end;

function Gerenciador: TBluetoothLEManager;
begin
  try
    Result := TBluetoothLEManager.Current;
  except
    on E: Exception do
      raise ESemRadio.Create(Tr('O Bluetooth deste ' + AQUI_PT + ' não respondeu (' + E.Message + '). Ele precisa de ' +
                                'Bluetooth 4.0 ou mais novo, ligado.',
                                'This ' + AQUI_EN + '''s Bluetooth did not answer (' + E.Message + '). It needs ' +
                                'Bluetooth 4.0 or newer, turned on.'));
  end;
  if Result = nil then
    raise ESemRadio.Create(Tr('Este ' + AQUI_PT + ' não tem Bluetooth LE.', 'This ' + AQUI_EN + ' has no Bluetooth LE.'));
end;

// O nome que veio no anúncio. O DeviceName do Android é o getName(), que pode guardar o de uma ligação de antes: o do
// rádio com o firmware de antes da troca do nome.
function NomeAnunciado(A: TBluetoothLEDevice): string;
var
  B: TBytes;
begin
  Result := '';
  if (A.AdvertisedData <> nil) and A.AdvertisedData.TryGetValue(TScanResponseKey.CompleteLocalName, B) then
    Result := TEncoding.UTF8.GetString(B);
end;

function ProcuraRadios(EsperaMs: Cardinal): TArray<TRadioBLE>;
var
  M: TBluetoothLEManager;
  E: TEspera;
  A: TBluetoothLEDevice;
  R: TRadioBLE;
begin
  Result := nil;
  M := Gerenciador;
  E := TEspera.Create;
  E.Fim := TEvent.Create;
  try
    M.OnDiscoveryEnd := E.Acabou;
    if not M.StartDiscovery(EsperaMs) then
      raise ESemRadio.Create(Tr('O Bluetooth não começou a procurar: confira se ele está ligado no ' + AQUI_PT + '.',
                                'Bluetooth did not start searching: check that it is turned on on this ' + AQUI_EN +
                                '.'));
    E.Fim.WaitFor(EsperaMs + 3000);
    M.OnDiscoveryEnd := nil;
    if M.LastDiscoveredDevices <> nil then
      for A in M.LastDiscoveredDevices do
        if NomeAnunciado(A) = NOME_RADIO then
        begin
          R.Nome := NOME_RADIO;
          R.Endereco := A.Address;
          R.Aparelho := A;
          Result := Result + [R];
        end;
  finally
    E.Fim.Free;
    E.Free;
  end;
end;

function AchaRadio(const Endereco: string; EsperaMs: Cardinal): TRadioBLE;
var
  M: TBluetoothLEManager;
  E: TEspera;
begin
  M := Gerenciador;
  E := TEspera.Create;
  E.Fim := TEvent.Create;
  E.Endereco := Endereco;
  try
    M.OnDiscoverLEDevice := E.Viu;
    M.OnDiscoveryEnd := E.Acabou;
    if not M.StartDiscovery(EsperaMs) then
      raise ESemRadio.Create(Tr('O Bluetooth não começou a procurar: confira se ele está ligado no ' + AQUI_PT + '.',
                                'Bluetooth did not start searching: check that it is turned on on this ' + AQUI_EN +
                                '.'));
    E.Fim.WaitFor(EsperaMs + 3000);
    M.OnDiscoverLEDevice := nil;
    M.OnDiscoveryEnd := nil;
    if E.Achado = nil then
      raise ESemRadio.Create(Format(Tr('O rádio (%s) não apareceu. Confira o BLUETOOTH dele em ON, perto do ' + AQUI_PT +
                                       ', ou procure de novo.',
                                       'The radio (%s) did not show up. Check its BLUETOOTH is ON, near this ' + AQUI_EN +
                                       ', or search again.'), [Endereco]));
    M.CancelDiscovery;   // achou antes do fim: a procura para
    Result.Nome := NomeAnunciado(E.Achado);
    if Result.Nome = '' then
      Result.Nome := E.Achado.DeviceName;
    if Result.Nome = '' then
      Result.Nome := Tr('(sem nome)', '(no name)');
    Result.Endereco := E.Achado.Address;
    Result.Aparelho := E.Achado;
  finally
    E.Fim.Free;
    E.Free;
  end;
end;

{ TTransporteBLE }

function Propriedades(P: TBluetoothPropertyFlags): string;
const
  NOMES: array[TBluetoothProperty] of string = ('broadcast', 'extended', 'notify', 'indicate', 'read', 'write',
                                                'write-no-response', 'signed-write');
var
  K: TBluetoothProperty;
begin
  Result := '';
  for K := Low(TBluetoothProperty) to High(TBluetoothProperty) do
    if K in P then
      Result := Result + ' ' + NOMES[K];
end;

// os serviços padrão do BLE (acesso genérico, atributos, informação do aparelho, bateria): nunca são a serial
function Padrao(const U: TBluetoothUUID): Boolean;
var
  S: string;
begin
  S := GUIDToString(U).ToUpper;
  Result := S.EndsWith('-0000-1000-8000-00805F9B34FB}') and
            (S.StartsWith('{00001800') or S.StartsWith('{00001801') or S.StartsWith('{0000180A') or
             S.StartsWith('{0000180F'));
end;

constructor TTransporteBLE.Create(Aparelho: TBluetoothLEDevice; Registra: TProc<string>);
var
  S: TBluetoothGattService;
  C, Escrita, Aviso: TBluetoothGattCharacteristic;
begin
  inherited Create;
  FTrava := TCriticalSection.Create;
  FSinal := TEvent.Create(nil, False, False, '');
  FEscreveu := TEvent.Create(nil, False, False, '');
  FAparelho := Aparelho;
  Registra(Format(Tr('Bluetooth: conectando em %s (%s)...', 'Bluetooth: connecting to %s (%s)...'),
                  [Aparelho.DeviceName, Aparelho.Address]));
  if not Aparelho.IsConnected then
    Aparelho.Connect;
  // O aparelho veio de uma procura, então o BLUETOOTH do rádio estava ON. No Windows o Connect do Delphi não faz nada: a
  // ligação acontece dentro do DiscoverServices, que esconde o Status do GetGattServicesAsync (Unreachable e os outros)
  // e devolve a lista vazia. Lista vazia é ligação que não se fez.
  if not Aparelho.DiscoverServices or (Aparelho.Services = nil) or (Aparelho.Services.Count = 0) then
    raise ESemRadio.Create(Tr(
      'O rádio foi encontrado, mas o ' + AQUI_PT + ' não conseguiu se conectar a ele. Confira primeiro se o rádio não ' +
      'está preso a outro aparelho: ele não pode estar conectado nem pareado com nenhum outro computador ou celular ' +
      '(Android ou iPhone, inclusive pelo aplicativo de fábrica do rádio). Em cada um desses aparelhos, abra as ' +
      'configurações de Bluetooth e remova o rádio, que aparece como BJ8300-TEMPRA ou walkie-talkie (a opção costuma se ' +
      'chamar "Esquecer", "Desparear" ou "Remover dispositivo"), ou desligue o Bluetooth do aparelho. Neste ' + AQUI_PT +
      ' também: se o rádio estiver na lista de aparelhos Bluetooth pareados, remova; o Tempra Link se conecta sozinho, ' +
      'sem parear. Depois, com o rádio perto, desligue e ligue o BLUETOOTH dele (menu SYSTEM) e tente de novo.',
      'The radio was found, but the ' + AQUI_EN + ' could not connect to it. First make sure the radio is not tied to ' +
      'another device: it must not be connected to or paired with any other computer or phone (Android or iPhone, ' +
      'including through the radio''s factory app). On each of those devices, open the Bluetooth settings and remove the ' +
      'radio, which shows up as BJ8300-TEMPRA or walkie-talkie (the option is usually called "Forget", "Unpair" or ' +
      '"Remove device"), or turn that device''s Bluetooth off. On this ' + AQUI_EN + ' too: if the radio is in the list ' +
      'of paired Bluetooth devices, remove it; Tempra Link connects by itself, without pairing. Then, with the radio ' +
      'close by, turn its BLUETOOTH off and on (SYSTEM menu) and try again.'));
  // tudo o que ele anuncia vai para o Registro: é o mapa para o próximo passo
  for S in Aparelho.Services do
  begin
    Registra(Format('  %s %s', [Tr('serviço', 'service'), GUIDToString(S.UUID)]));
    for C in S.Characteristics do
      Registra(Format('    %s%s', [GUIDToString(C.UUID), Propriedades(C.Properties)]));
  end;
  for S in Aparelho.Services do
    for C in S.Characteristics do
      if (C.UUID = FFE1) and (FEscrita = nil) then
      begin
        FEscrita := C;
        FAviso := C;
      end;
  for S in Aparelho.Services do
  begin
    if Padrao(S.UUID) or (FEscrita <> nil) then
      Continue;
    Escrita := nil;
    Aviso := nil;
    for C in S.Characteristics do
    begin
      if (Escrita = nil) and ((TBluetoothProperty.Write in C.Properties) or
                              (TBluetoothProperty.WriteNoResponse in C.Properties)) then
        Escrita := C;
      if (Aviso = nil) and ((TBluetoothProperty.Notify in C.Properties) or
                            (TBluetoothProperty.Indicate in C.Properties)) then
        Aviso := C;
    end;
    if (Escrita <> nil) and (Aviso <> nil) then
    begin
      FEscrita := Escrita;
      FAviso := Aviso;
      Break;
    end;
  end;
  if FEscrita = nil then
    raise EFalha.Create(Tr('O rádio não anuncia um canal serial por BLE (um serviço com escrita e notificação). O que ' +
                           'ele anuncia ficou no Registro.',
                           'The radio does not offer a BLE serial channel (a service with write and notify). What it ' +
                           'offers is in the Log.'));
  Registra(Format(Tr('Bluetooth: escrevendo em %s e ouvindo %s.', 'Bluetooth: writing to %s and listening to %s.'),
                  [GUIDToString(FEscrita.UUID), GUIDToString(FAviso.UUID)]));
  Aparelho.OnCharacteristicRead := Leu;
  Aparelho.OnCharacteristicWrite := Escreveu;
  if not Aparelho.SetCharacteristicNotification(FAviso, True) then
    raise EFalha.Create(Tr('O rádio não aceitou mandar as notificações.', 'The radio did not accept sending notifications.'));
end;

destructor TTransporteBLE.Destroy;
begin
  if FAparelho <> nil then
  begin
    FAparelho.OnCharacteristicRead := nil;
    FAparelho.OnCharacteristicWrite := nil;
    if FAviso <> nil then
      FAparelho.SetCharacteristicNotification(FAviso, False);
    FAparelho.Disconnect;
  end;
  FEscreveu.Free;
  FSinal.Free;
  FTrava.Free;
  inherited;
end;

// a notificação chega numa thread do Bluetooth
procedure TTransporteBLE.Leu(const Sender: TObject; const C: TBluetoothGattCharacteristic; Status: TBluetoothGattStatus);
begin
  if (C <> FAviso) or (Status <> TBluetoothGattStatus.Success) then
    Exit;
  FTrava.Enter;
  try
    FChegou := FChegou + C.GetValue;
  finally
    FTrava.Leave;
  end;
  FSinal.SetEvent;
end;

// a escrita chega numa thread (no Windows, a da própria escrita)
procedure TTransporteBLE.Escreveu(const Sender: TObject; const C: TBluetoothGattCharacteristic;
  Status: TBluetoothGattStatus);
begin
  if C <> FEscrita then
    Exit;
  FStatusEscrita := Status;
  FEscreveu.SetEvent;
end;

// Em pedaços de 20 bytes, um de cada vez: no Windows o WriteCharacteristic volta antes de escrever (ver o alto).
procedure TTransporteBLE.Escreve(const B: TBytes);
var
  P: Integer;
begin
  P := 0;
  while P < Length(B) do
  begin
    FEscreveu.ResetEvent;
    FEscrita.SetValue(Copy(B, P, PEDACO));
    if not FAparelho.WriteCharacteristic(FEscrita) then
      raise EFalha.Create(Tr('O Bluetooth não conseguiu escrever no rádio.', 'Bluetooth could not write to the radio.'));
{$IFDEF MSWINDOWS}
    if (FEscreveu.WaitFor(ESPERA_ESCRITA_MS) <> wrSignaled) or (FStatusEscrita <> TBluetoothGattStatus.Success) then
      raise EFalha.Create(Tr('O Bluetooth não conseguiu escrever no rádio.', 'Bluetooth could not write to the radio.'));
{$ENDIF}
    Inc(P, PEDACO);
  end;
end;

function TTransporteBLE.Le: TBytes;
begin
  FTrava.Enter;
  try
    Result := FChegou;
    FChegou := nil;
  finally
    FTrava.Leave;
  end;
  if Result <> nil then
    Exit;
  FSinal.WaitFor(20);
  FTrava.Enter;
  try
    Result := FChegou;
    FChegou := nil;
  finally
    FTrava.Leave;
  end;
end;

procedure TTransporteBLE.LimpaEntrada;
begin
  FTrava.Enter;
  try
    FChegou := nil;
  finally
    FTrava.Leave;
  end;
end;

function TTransporteBLE.Agora: UInt64;
begin
  Result := TThread.GetTickCount64;
end;

procedure TTransporteBLE.Dorme(Ms: Cardinal);
begin
  TThread.Sleep(Ms);
end;

// Pelo BLE não há velocidade de serial: a de sempre, sem mudar nada.
function TTransporteBLE.Velocidade(Baud: Cardinal): Cardinal;
begin
  Result := 0;
end;

{$IFDEF MSWINDOWS}
// Um MTA para o processo inteiro (Windows 8 em diante): as threads das tarefas, que não iniciam o COM, entram nele, e o
// WinRT do Bluetooth funciona nelas. Pelo GetProcAddress, para o programa abrir num Windows sem a rotina.
procedure MtaDoProcesso;
var
  Incrementa: function(out Cookie: Pointer): HResult; stdcall;
  Cookie: Pointer;
begin
  @Incrementa := GetProcAddress(GetModuleHandle('ole32.dll'), 'CoIncrementMTAUsage');
  if Assigned(Incrementa) then
    Incrementa(Cookie);
end;

initialization
  MtaDoProcesso;
{$ENDIF}

end.
