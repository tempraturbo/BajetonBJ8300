unit RadioCelular;

{ O que o app do celular sabe do rádio, fora das telas: o menu (menu-bj8300.txt, no pacote), a memória lida ou aberta
  (o TMemoriaBJ8300, o mesmo do Tempra Link do Windows), por onde se fala com ele (o Bluetooth do aparelho escolhido,
  ou o BJ-8300 simulado da demonstração), a leitura e a gravação numa thread e os backups na pasta do app.

  A memória começa vazia; a leitura cria uma nova e só a põe no lugar quando termina bem, com o backup dela guardado,
  como no Windows. A gravação vai com as regras do rádio (PreparaGravacao) e confere o que gravou. Depois de uma
  sessão, o rádio só a fecha quando param de chegar bytes: o Abre espera 1,5 s antes de deixar o controle remoto
  voltar a falar com ele. }

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Types, System.Generics.Collections,
  System.Generics.Defaults, Transporte, Bluetooth, CaboBJ, BJ8300, Ajustes, Compatibilidade;

type
  TFimTarefa = reference to procedure(Ok: Boolean; const Mensagem: string);

  TRadioCelular = class
  private
    FMenu: TMenu;
    FMemoria: TMemoriaBJ8300;
    FDemo: ITransporte;
    FAparelho: TRadioBLE;
    FEhDemo: Boolean;
    FCabo: TCaboBJ;          // a sessão em curso, para o Cancela
    FFimSessao: UInt64;      // quando a última terminou
    FOcupado: Boolean;
    FDoRascunho: Boolean;    // a memória veio do rascunho e ainda não foi para o rádio
    FDono: string;           // com que rádio a memória chegou: o endereço dele, ou '' na demonstração
    function Endereco: string;
    procedure Troca(M: TMemoriaBJ8300; const DeOnde: string);
    procedure Tarefa(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>; const Corpo: TProc<TCaboBJ>;
      const Depois: TFunc<Boolean, string, string>; const Fim: TFimTarefa);
  public
    Origem: string;          // de onde veio a memória, para a janela mostrar
    Versao: string;          // a do firmware que o rádio disse na última leitura ou gravação ('' = não se sabe)
    // v192: o começo de cada SOUND do ROGER no rádio, da última leitura (nil: não lido); o som não entra na memória
    CabecalhosSom: TArray<TBytes>;
    // a leitura ou a gravação parou porque o firmware do rádio não é um com que o app trabalha (CaboBJ.FAIXA); na
    // thread da janela, antes do Fim
    OnIncompativel: TProc<TIncompativel, string>;
    constructor Create;
    destructor Destroy; override;
    // A troca de rádio: a memória de outro não serve ao novo, e se esvazia antes (DeOutro diz se é o caso).
    function DeOutro(const Endereco: string): Boolean;
    procedure Esvazia;
    procedure UsaDemonstracao;
    procedure UsaAparelho(const A: TRadioBLE);
    function Nome: string;
    property Demonstracao: Boolean read FEhDemo;
    // Por onde falar com o rádio agora: um Bluetooth novo, ou o simulado de sempre (da thread de quem vai usar).
    function Abre: ITransporte;
    // Numa thread: Esperar (o controle remoto soltar o rádio) e a sessão; Progresso e Fim na thread da janela.
    procedure Le(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
    procedure Grava(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
    // v192: grava um SOUND do ROGER (o registro da unit SomRoger), ou o apaga (Registro nil), com a leitura de volta
    procedure GravaSom(Slot: Integer; const Registro: TBytes; const Esperar: TFunc<Boolean>;
      const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
    // o logo de abertura: lido (Lido roda na thread da janela, antes do Fim), ou gravado e conferido
    procedure LeLogo(const Lido: TProc<TBytes>; const Esperar: TFunc<Boolean>;
      const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
    procedure GravaLogo(const Logo: TBytes; const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>;
      const Fim: TFimTarefa);
    procedure Cancela;
    property Ocupado: Boolean read FOcupado;
    property Menu: TMenu read FMenu;
    property Memoria: TMemoriaBJ8300 read FMemoria;
    // Os backups, na pasta do app: o que cada leitura guarda (ficam os BACKUPS_MANTIDOS mais novos) e os que o usuário
    // guardou com um nome, que só saem se ele apagar.
    function Backups: TArray<string>;   // o mais novo primeiro
    function Automaticos: TArray<string>;
    procedure AbreBackup(const Arquivo: string);
    function SalvaBackup: string;
    function GuardaBackup(const Nome: string): string;
    // de fora do app: o conteúdo de um .tempra escolhido no seletor, e o da memória de agora
    procedure AbreDeFora(const Dados: TBytes; const Nome: string);
    function BackupDeAgora: TBytes;
    // As mudanças que ainda não foram para o rádio: a janela as guarda quando o app sai da frente (o Android pode
    // fechá-lo ali), e na volta oferece retomá-las.
    function PorGravar: Boolean;
    procedure GuardaRascunho;
    function TemRascunho: Boolean;
    procedure AbreRascunho;
    procedure EsqueceRascunho;
  end;

implementation

uses
{$IFDEF ANDROID}
  Androidapi.AssetManager, Androidapi.NativeActivity,
{$ENDIF}
  System.Math, Idioma, RegistroCelular, Demonstracao, Guardados, SomRoger;

const
  ARQUIVO_MENU = 'menu-bj8300.txt';
  ARQUIVO_RETRATO = 'retrato-demonstracao.bin';
  ARQUIVO_AREAS = 'radio-demonstracao.bin';
  PREFIXO_BACKUP = 'BJ8300-';   // o automático: BJ8300-aaaammdd-hhnnss.tempra (unit Guardados)

{ Um arquivo que vai no pacote (o .deployproj o põe em assets/internal), lido direto de dentro dele: o
  System.StartUpCopy, que o copiaria para a pasta do app, não troca o que já está lá, e o app atualizado ficaria com o
  menu do firmware de antes. No Windows, o da pasta do Tempra Link, para o app rodar no PC nos testes. }
function LeDoPacote(const Nome: string): TBytes;
{$IFDEF ANDROID}
var
  A: PAAsset;
  M: TMarshaller;
begin
  A := AAssetManager_open(PANativeActivity(System.DelphiActivity)^.assetManager, M.AsUtf8('internal/' + Nome).ToPointer,
                          AASSET_MODE_BUFFER);
  if A = nil then
    raise EFileNotFoundException.Create(Nome);
  try
    SetLength(Result, AAsset_getLength(A));
    if AAsset_read(A, Pointer(Result), Length(Result)) <> Length(Result) then
      raise EInOutError.Create(Nome);
  finally
    AAsset_close(A);
  end;
end;
{$ELSE}
var
  Tempralink, Arq: string;
begin
  // o .exe fica em tempralink\celular\<plataforma>\<config>
  Tempralink := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..'));
  if Nome = ARQUIVO_RETRATO then
    Arq := 'testes\retrato-1-a-em-evidencia-recebendo.bin'
  else if Nome = ARQUIVO_AREAS then
    Arq := 'testes\radio.bin'
  else
    Arq := Nome;
  Result := TFile.ReadAllBytes(TPath.Combine(Tempralink, Arq));
end;
{$ENDIF}

function PastaDosBackups: string;
begin
  Result := TPath.Combine(PastaDoApp, 'backups');
end;

// O rascunho é de um rádio só, e só a ele se oferece: aberto, ele se grava como um backup, por cima do que há.
function ArquivoDoRascunho(const Dono: string): string;
begin
  Result := TPath.Combine(PastaDoApp, 'nao-gravado-' + Dono.Replace(':', '') + EXTENSAO);
end;

constructor TRadioCelular.Create;
begin
  FMenu := TMenu.Create(TEncoding.UTF8.GetString(LeDoPacote(ARQUIVO_MENU)));
  FMemoria := TMemoriaBJ8300.Create(FMenu);
end;

destructor TRadioCelular.Destroy;
begin
  FMemoria.Free;
  FMenu.Free;
  inherited;
end;

// O do rádio de agora; '' na demonstração.
function TRadioCelular.Endereco: string;
begin
  if FEhDemo then
    Result := ''
  else
    Result := FAparelho.Endereco;
end;

function TRadioCelular.DeOutro(const Endereco: string): Boolean;
begin
  Result := not FMemoria.Vazia and (Endereco <> FDono);
end;

procedure TRadioCelular.Esvazia;
begin
  EsqueceRascunho;
  Troca(TMemoriaBJ8300.Create(FMenu), '');
  CabecalhosSom := nil;
end;

procedure TRadioCelular.UsaDemonstracao;
begin
  FEhDemo := True;
  Versao := '';
  if FDemo = nil then
    FDemo := TDemonstracao.Create(LeDoPacote(ARQUIVO_RETRATO), LeDoPacote(ARQUIVO_AREAS));
end;

procedure TRadioCelular.UsaAparelho(const A: TRadioBLE);
begin
  FEhDemo := False;
  Versao := '';
  FAparelho := A;
end;

function TRadioCelular.Nome: string;
begin
  if FEhDemo then
    Result := Tr('Demonstração, sem rádio', 'Demo, no radio')
  else
    Result := 'Bluetooth · ' + FAparelho.Nome;
end;

function TRadioCelular.Abre: ITransporte;
var
  Falta: Int64;
  A: TRadioBLE;
begin
  Falta := Int64(FFimSessao + SESSAO_FECHA_MS) - Int64(TThread.GetTickCount64);
  if (FFimSessao > 0) and (Falta > 0) then
    TThread.Sleep(Falta);
  if FEhDemo then
    Exit(FDemo);
  A := FAparelho;
  Result := TTransporteBLE.Create(A.Aparelho,
    procedure(S: string)
    begin
      Anota(S);
    end);
end;

procedure TRadioCelular.Tarefa(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>;
  const Corpo: TProc<TCaboBJ>; const Depois: TFunc<Boolean, string, string>; const Fim: TFimTarefa);
var
  C: TCaboBJ;
begin
  FOcupado := True;
  C := TCaboBJ.Create;
  C.OnRegistro :=
    procedure(S: string)
    begin
      Anota(S);
    end;
  C.OnProgresso :=
    procedure(Feito, Total: Integer)
    begin
      TThread.Queue(nil,
        procedure
        begin
          Progresso(Feito, Total);
        end);
    end;
  FCabo := C;
  TThread.CreateAnonymousThread(
    procedure
    var
      Ok, Incompativel: Boolean;
      Motivo: TIncompativel;
      Msg: string;
    begin
      Ok := False;
      Incompativel := False;
      Motivo := inFabrica;
      Msg := '';
      try
        if not Esperar() then
          raise EFalha.Create(Tr('O controle remoto não soltou a ligação com o rádio.',
                                 'The remote control did not release the connection to the radio.'));
        Corpo(C);   // abre o transporte, e ele fecha no fim do Corpo
        Ok := True;
      except
        on E: EIncompativel do
        begin
          Msg := E.Message;
          Incompativel := True;
          Motivo := E.Motivo;
        end;
        on E: Exception do
          Msg := E.Message;
      end;
      FFimSessao := TThread.GetTickCount64;
      TThread.Queue(nil,
        procedure
        begin
          FCabo := nil;
          if C.Versao <> '' then
            Versao := C.Versao;
          C.Free;
          FOcupado := False;
          if Incompativel and Assigned(OnIncompativel) then
            OnIncompativel(Motivo, Msg);
          Msg := Depois(Ok, Msg);
          Anota(Msg);
          Fim(Ok, Msg);
        end);
    end).Start;
end;

procedure TRadioCelular.Le(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>;
  const Fim: TFimTarefa);
var
  M: TMemoriaBJ8300;
  Cab: TArray<TBytes>;
begin
  if FOcupado then
    Exit;
  Anota(Tr('Lendo o rádio (', 'Reading the radio (') + Nome + ')...');
  M := TMemoriaBJ8300.Create(FMenu);
  Cab := nil;
  Tarefa(Esperar, Progresso,
    procedure(C: TCaboBJ)
    var
      T: ITransporte;
    begin
      C.Total := BlocosDaLeitura;
      C.Feito := 0;
      T := Abre;
      C.Sessao(T,
        procedure
        begin
          M.LeDoRadio(C);
          C.Total := C.Total + SONS;
          Cab := LeCabecalhosDosSons(C);
        end);
    end,
    function(Ok: Boolean; Msg: string): string
    begin
      if not Ok then
      begin
        M.Free;
        Exit(Tr('A leitura parou: ', 'The reading stopped: ') + Msg);
      end;
      Troca(M, Tr('lido do rádio em ', 'read from the radio on ') + FormatDateTime('dd/mm hh:nn', M.Lida));
      CabecalhosSom := Cab;
      if FEhDemo then
        // sem backup: tomaria o lugar dos de um rádio de verdade
        Exit(Format(Tr('Rádio lido: %s.', 'Radio read: %s.'), [NCanais(M.Salvos)]));
      try
        SalvaBackup;
        Result := Format(Tr('Rádio lido: %s. O backup ficou guardado.', 'Radio read: %s. The backup was kept.'),
                         [NCanais(M.Salvos)]);
      except
        on E: Exception do
          Result := Tr('Rádio lido, mas o backup não foi guardado: ', 'Radio read, but the backup was not kept: ') +
            E.Message;
      end;
    end, Fim);
end;

procedure TRadioCelular.GravaSom(Slot: Integer; const Registro: TBytes; const Esperar: TFunc<Boolean>;
  const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
var
  R: TBytes;
begin
  if FOcupado then
    Exit;
  R := Copy(Registro);
  if R = nil then
    Anota(Format(Tr('Apagando o SOUND %d do rádio (%s)...', 'Deleting SOUND %d from the radio (%s)...'),
                 [Slot + 1, Nome]))
  else
    Anota(Format(Tr('Gravando o SOUND %d no rádio (%s)...', 'Writing SOUND %d to the radio (%s)...'),
                 [Slot + 1, Nome]));
  Tarefa(Esperar, Progresso,
    procedure(C: TCaboBJ)
    var
      T: ITransporte;
    begin
      T := Abre;
      C.Sessao(T,
        procedure
        begin
          if R = nil then
            ApagaSom(C, Slot)
          else
            SomRoger.GravaSom(C, Slot, R);   // a da unit (este método tem o mesmo nome)
        end);
    end,
    function(Ok: Boolean; Msg: string): string
    var
      Cab: TBytes;
    begin
      if not Ok then
        Exit(Tr('O SOUND não foi para o rádio: ', 'The SOUND did not go to the radio: ') + Msg);
      // o começo do slot, como ele ficou no rádio
      SetLength(Cab, BLOCO);
      FillChar(Cab[0], BLOCO, $FF);
      if R <> nil then
        Move(R[0], Cab[0], Min(BLOCO, Length(R)));
      if CabecalhosSom = nil then
        SetLength(CabecalhosSom, SONS);
      CabecalhosSom[Slot] := Cab;
      if R = nil then
        Result := Format(Tr('SOUND %d apagado do rádio.', 'SOUND %d deleted from the radio.'), [Slot + 1])
      else
        Result := Format(Tr('SOUND %d gravado e conferido. Para o rádio tocá-lo, escolha SOUND %0:d no ROGER.',
                            'SOUND %d written and checked. For the radio to play it, choose SOUND %0:d in ROGER.'), [Slot + 1]);
    end, Fim);
end;

procedure TRadioCelular.Grava(const Esperar: TFunc<Boolean>; const Progresso: TProc<Integer, Integer>;
  const Fim: TFimTarefa);
var
  M: TMemoriaBJ8300;
begin
  if FOcupado then
    Exit;
  Anota(Tr('Gravando no rádio (', 'Writing to the radio (') + Nome + ')...');
  M := FMemoria;
  Tarefa(Esperar, Progresso,
    procedure(C: TCaboBJ)
    var
      T: ITransporte;
    begin
      T := Abre;
      C.Sessao(T,
        procedure
        begin
          M.GravaNoRadio(C);
        end);
    end,
    function(Ok: Boolean; Msg: string): string
    begin
      if not Ok then
        Exit(Tr('A gravação parou: ', 'The writing stopped: ') + Msg + sLineBreak + sLineBreak +
             Tr('O que já foi gravado está conferido, e o resto do rádio fica como estava. As mudanças continuam ' +
                'aqui: grave de novo.',
          'What was already written is checked, and the rest of the radio stays as it was. The changes are still ' +
          'here: write again.'));
      M.Gravou;
      FDoRascunho := False;
      Origem := Tr('gravado no rádio em ', 'written to the radio on ') + FormatDateTime('dd/mm hh:nn', Now);
      if M.GravouBancos then
        Result := Tr('Gravado e conferido. Desligue e ligue o rádio: ele monta os bancos na partida.',
                     'Written and checked. Turn the radio off and on: it builds the banks at power-up.')
      else
        Result := Tr('Gravado e conferido.', 'Written and checked.');
    end, Fim);
end;

procedure TRadioCelular.LeLogo(const Lido: TProc<TBytes>; const Esperar: TFunc<Boolean>;
  const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
var
  L: TBytes;
begin
  if FOcupado then
    Exit;
  Anota(Tr('Lendo o logo de abertura (', 'Reading the boot logo (') + Nome + ')...');
  L := nil;
  Tarefa(Esperar, Progresso,
    procedure(C: TCaboBJ)
    var
      T: ITransporte;
    begin
      T := Abre;
      C.Sessao(T,
        procedure
        begin
          L := BJ8300.LeLogo(C);
        end);
    end,
    function(Ok: Boolean; Msg: string): string
    begin
      if not Ok then
        Exit(Tr('O logo não foi lido: ', 'The logo was not read: ') + Msg);
      Lido(L);
      Result := Tr('Logo lido do rádio.', 'Logo read from the radio.');
    end, Fim);
end;

procedure TRadioCelular.GravaLogo(const Logo: TBytes; const Esperar: TFunc<Boolean>;
  const Progresso: TProc<Integer, Integer>; const Fim: TFimTarefa);
var
  L: TBytes;
begin
  if FOcupado then
    Exit;
  Anota(Tr('Gravando o logo de abertura (', 'Writing the boot logo (') + Nome + ')...');
  L := Copy(Logo);
  Tarefa(Esperar, Progresso,
    procedure(C: TCaboBJ)
    var
      T: ITransporte;
    begin
      T := Abre;
      C.Sessao(T,
        procedure
        begin
          BJ8300.GravaLogo(C, L);
        end);
    end,
    function(Ok: Boolean; Msg: string): string
    begin
      if Ok then
        Result := Tr('Logo gravado e conferido. Ele aparece quando o rádio ligar.',
                     'Logo written and checked. It shows when the radio turns on.')
      else
        Result := Tr('O logo não foi gravado: ', 'The logo was not written: ') + Msg + sLineBreak + sLineBreak +
          Tr('O resto do rádio não foi tocado. Se a ligação caiu no meio, o logo pode ter ficado pela metade: grave ' +
             'de novo.', 'The rest of the radio was not touched. If the connection dropped midway, the logo may be ' +
             'half written: write it again.');
    end, Fim);
end;

procedure TRadioCelular.Cancela;
begin
  if FCabo <> nil then
    FCabo.Cancelar := True;
end;

function TRadioCelular.Backups: TArray<string>;
var
  Quando: TDictionary<string, TDateTime>;
  A: string;
begin
  if not TDirectory.Exists(PastaDosBackups) then
    Exit(nil);
  Result := TDirectory.GetFiles(PastaDosBackups, '*' + EXTENSAO);
  Quando := TDictionary<string, TDateTime>.Create;
  try
    for A in Result do
      Quando.Add(A, TFile.GetLastWriteTime(A));
    TArray.Sort<string>(Result, TComparer<string>.Construct(
      function(const A, B: string): Integer
      begin
        Result := CompareValue(Quando[B], Quando[A]);
        if Result = 0 then
          Result := CompareStr(B, A);
      end));
  finally
    Quando.Free;
  end;
end;

function TRadioCelular.Automaticos: TArray<string>;
begin
  Result := BackupsAutomaticos(PastaDosBackups, PREFIXO_BACKUP, EXTENSAO);
end;

// A memória nova no lugar da de agora.
procedure TRadioCelular.Troca(M: TMemoriaBJ8300; const DeOnde: string);
begin
  FMemoria.Free;
  FMemoria := M;
  FDoRascunho := False;
  FDono := Endereco;
  Origem := DeOnde;
end;

procedure TRadioCelular.AbreBackup(const Arquivo: string);
var
  M: TMemoriaBJ8300;
begin
  M := TMemoriaBJ8300.Create(FMenu);
  try
    M.Abre(Arquivo);
  except
    M.Free;
    raise;
  end;
  Troca(M, 'backup ' + TPath.GetFileNameWithoutExtension(Arquivo));
  Anota(Tr('Backup aberto: ', 'Backup open: ') + Arquivo);
end;

function TRadioCelular.SalvaBackup: string;
begin
  TDirectory.CreateDirectory(PastaDosBackups);
  Result := TPath.Combine(PastaDosBackups, PREFIXO_BACKUP + FormatDateTime('yyyymmdd-hhnnss', FMemoria.Lida) + EXTENSAO);
  FMemoria.Salva(Result);
  // como no Tempra Link do PC (02/12): ficam os 30 mais novos
  MantemOsPrimeiros(Automaticos, BACKUPS_MANTIDOS);
end;

// Com o nome que o usuário deu; se já há um com ele, ganha um número.
function TRadioCelular.GuardaBackup(const Nome: string): string;
var
  Limpo: string;
  Ch: Char;
  K: Integer;
begin
  Limpo := Nome.Trim;
  for Ch in '/:*?"<>|' + #92 do
    Limpo := Limpo.Replace(Ch, '-');
  if Limpo = '' then
    raise EConvertError.Create(Tr('O backup precisa de um nome.', 'The backup needs a name.'));
  TDirectory.CreateDirectory(PastaDosBackups);
  Result := TPath.Combine(PastaDosBackups, Limpo + EXTENSAO);
  K := 2;
  while TFile.Exists(Result) do
  begin
    Result := TPath.Combine(PastaDosBackups, Format('%s (%d)%s', [Limpo, K, EXTENSAO]));
    Inc(K);
  end;
  FMemoria.Salva(Result);
end;

// O TMemoriaBJ8300 abre e salva arquivos: os de fora passam por um da pasta do app.
procedure TRadioCelular.AbreDeFora(const Dados: TBytes; const Nome: string);
var
  Arq: string;
begin
  Arq := TPath.Combine(PastaDoApp, 'de-fora' + EXTENSAO);
  TFile.WriteAllBytes(Arq, Dados);
  try
    AbreBackup(Arq);
  finally
    TFile.Delete(Arq);
  end;
  Origem := Tr('arquivo ', 'file ') + TPath.GetFileNameWithoutExtension(Nome);
end;

function TRadioCelular.BackupDeAgora: TBytes;
var
  Arq: string;
begin
  Arq := TPath.Combine(PastaDoApp, 'para-fora' + EXTENSAO);
  FMemoria.Salva(Arq);
  try
    Result := TFile.ReadAllBytes(Arq);
  finally
    TFile.Delete(Arq);
  end;
end;

function TRadioCelular.PorGravar: Boolean;
begin
  Result := not FMemoria.Vazia and (FMemoria.Mudou or FDoRascunho);
end;

procedure TRadioCelular.GuardaRascunho;
begin
  // sem nada lido ainda, o rascunho que houver é o da outra vez, esperando a resposta do usuário; a demonstração não
  // guarda nenhum
  if FOcupado or FMemoria.Vazia or (FDono = '') then
    Exit;
  try
    if PorGravar then
      FMemoria.Salva(ArquivoDoRascunho(FDono))
    else
      EsqueceRascunho;
  except
    on E: Exception do
      Anota(Tr('As mudanças não gravadas não foram guardadas: ', 'The changes not written were not kept: ') +
            E.Message);
  end;
end;

function TRadioCelular.TemRascunho: Boolean;
begin
  Result := (Endereco <> '') and TFile.Exists(ArquivoDoRascunho(Endereco));
end;

procedure TRadioCelular.AbreRascunho;
begin
  AbreBackup(ArquivoDoRascunho(Endereco));
  FDoRascunho := True;
  Origem := Tr('mudanças de antes, não gravadas', 'earlier changes, not written');
end;

procedure TRadioCelular.EsqueceRascunho;
var
  Arq: string;
begin
  // o da memória aberta; sem ela, o oferecido, que é o do rádio de agora
  if FMemoria.Vazia then
    Arq := ArquivoDoRascunho(Endereco)
  else
    Arq := ArquivoDoRascunho(FDono);
  if TFile.Exists(Arq) then
    TFile.Delete(Arq);
end;

end.
