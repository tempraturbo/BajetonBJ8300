unit JanelaCelular;

{ A janela do Tempra Link no celular. Antes de tudo, a tela de conectar (TelaConectar): o rádio pelo Bluetooth ou a
  demonstração. Depois, cinco abas embaixo:
    Rádio      o controle remoto (TelaRadio), com a chave "Tela do rádio" na barra de cima;
    Mensagens  o Morse e o APRS do rádio como numa conversa (TelaMensagens), pela ligação do controle remoto;
    Canais     os canais salvos e os bancos, cada canal campo a campo ou vários de uma vez, a ordem deles e o CSV do
               CHIRP;
    Ajustes    as pastas do menu do rádio, com os textos, os VFOs e os códigos DTMF onde o Tempra Link do Windows os põe;
    Mais       ler, gravar, desfazer, os backups, o logo de abertura, o manipulador de Morse, o aviso de recepção, trocar
               de rádio e o registro.
  A ligação do controle remoto só fica de pé nas duas primeiras (a leitura e a gravação precisam do rádio só para elas), e
  a tela do celular fica acesa enquanto isso.
  As páginas das abas são listas (ListaCelular) montadas de novo a cada mudança; cada aba guarda a pilha dela, e o
  voltar (o da barra ou a tecla do Android) desempilha e cai onde a de baixo estava. Os textos se editam numa caixa do
  sistema (InputQuery) e as opções numa página de escolha. A memória e a conversa com o rádio são do RadioCelular.

  Fora da frente (a tela apagada, outro app), o PTT e a tecla se soltam e as mudanças não gravadas vão para um rascunho:
  o Android pode fechar o app ali, e ao abrir de novo ele oferece retomá-las. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.IOUtils, System.Math, System.StrUtils,
  System.DateUtils, System.IniFiles, System.Generics.Collections, FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,
  FMX.Objects, FMX.Layouts, FMX.Edit, FMX.Platform, FMX.DialogService, FMX.Media, System.Notification, Transporte,
  Bluetooth, Remoto, Mensagens, BJ8300, Ajustes, TemaCelular, ModeloRadio, ListaCelular, RadioCelular, TelaConectar,
  TelaRadio, TelaMensagens, Melodia, Compatibilidade, RadiosLembrados, Atualizacao, Anuncios, TelaSemInternet,
  CorrecoesFMX;   // sempre a última: o TForm é o dela (o toque)

type
  TAba = (abRadio, abMensagens, abCanais, abAjustes, abMais);

  TPagina = record
    Titulo: string;
    Monta: TFunc<TArray<TLinha>>;
    Busca: Boolean;          // com o campo de busca em cima
    Buscado: string;
    Rolagem: Single;         // onde ela estava quando outra abriu por cima
  end;

  PCanal = ^TCanal;
  PMemoriaRadio = ^TMemoriaRadio;

  // v192: o som de um SOUND do ROGER aberto do arquivo, pronto para gravar
  TSomCelular = record
    Arquivo, Nome: string;
    InicioMs: Integer;
    Amostras: TBytes;        // 8 kHz, 8 bits (unit SomRoger); nil: nada aberto, ou só silêncio
  end;

  TJanela = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
  private
    FNucleo: TRadioCelular;
    // a barra de cima
    FBarra: TRectangle;
    FVolta: TRectangle;
    FTitulo, FSubtitulo: TText;
    FChave: TRectangle;
    FPilula: TChave;
    FGravar: TRectangle;
    // o meio e as abas
    FCorpo: TRectangle;
    FBuscaCaixa: TLayout;
    FBusca: TEdit;
    FBuscaLimpa: TText;
    FMontando: Boolean;      // o campo de busca muda por código, e não pelo usuário
    FConectar: TTelaConectar;
    FRadio: TTelaRadio;
    FMensagens: TTelaMensagens;
    FLista: TListaCelular;
    FNav: TRectangle;
    FGrade: TGridPanelLayout;
    FBotoes: array[TAba] of TRectangle;
    FIcones: array[TAba] of TPath;
    FRotulos: array[TAba] of TText;
    FAba: TAba;
    FNoApp: Boolean;
    FPilhas: array[TAba] of TArray<TPagina>;
    // o véu da leitura e da gravação
    FVeu: TRectangle;
    FVeuTitulo, FVeuTexto: TText;
    FVeuBarra: TRectangle;
    FVeuCheio: TRectangle;
    // o aviso de recepção
    FNotificacoes: TNotificationCenter;
    FAvisa, FAvisoSom: Boolean;
    FAvisoLado: string;      // '' qualquer, ou 'A', 'B', 'C'
    FUltimoRX: Integer;
    FLembrar: TRadioBLE;      // o rádio escolhido agora: entra nos lembrados quando responder (LembraRadio)
    FPerguntaAplica: TProc<TArray<string>>;   // o que fazer com a resposta da caixa aberta (só há uma de cada vez)
    FForaDaFrente: Boolean;
    FKeyerPage: Boolean;
    FCaixas: TArray<TProc>;                   // as que esperam o app voltar à frente
    FSom: TMediaPlayer;      // o ROGER CUSTOM tocado no celular
    FMelodia: Integer;       // v192: a melodia do ROGER na página (CUSTOM 1 a 3)
    FSonsCel: array[0..2] of TSomCelular;   // v192: os SOUND 1 a 3
    FNotaMs: Integer;        // a duração da última nota posta, a sugestão da próxima
    // os canais
    FVazios: Boolean;        // os números vazios também aparecem
    FEscolhendo: Boolean;    // o toque marca o canal, em vez de abri-lo
    FEscolhidos: array[1..CANAIS] of Boolean;
    FNaLista: TArray<Integer>;   // os canais que a busca deixou à vista
    FCopiados: TArray<TCanal>;
    // o logo de abertura
    FLogo: TBytes;           // no formato do rádio (nil: nenhum aberto)
    FLogoFigura: TBitmap;
    FLogoImagem: TBytes;     // o arquivo de que ele saiu (nil: veio do rádio)
    FLogoNome: string;
    FLogoInteira: Boolean;
    FLogoGiro: Integer;
    // o firmware no GitHub
    FProcurou: Boolean;
    FAnuncios: TAnuncios;
    FSemInternet: TTelaSemInternet;
    FProcura: TProcura;
    FRelogioRecuos: TTimer;     // a próxima tentativa do PoeRecuos; no Tag, quantas faltam
    FRelogioTeclado: TTimer;    // com um campo em uso, a altura do teclado do Android
    FTeclado, FTecladoFMX: Single;   // a de agora, e a que o FMX avisou (só ele a diz até o Android 10)
    function AppEvento(Evento: TApplicationEvent; Contexto: TObject): Boolean;
    procedure PoeRecuos(Tentativas: Integer);
    function CriaRelogio(Ms: Integer; Bateu: TNotifyEvent): TTimer;
    procedure RecuosDeNovo(Sender: TObject);
    function AlturaDoTeclado: Single;
    procedure SegueTeclado(Sender: TObject);
    procedure TecladoMudou(Sender: TObject; Aberto: Boolean; const Onde: TRect);
    procedure FocoMudou(Sender: TObject);
    function CampoEmUso: Boolean;
    procedure MostraNav;
    procedure CriaBusca;
    procedure BuscaMudou(Sender: TObject);
    procedure BuscaLimpaClick(Sender: TObject);
    function Buscado: string;
    procedure OfereceRascunho;
    procedure ProcuraFirmware;
    procedure CriaBarra;
    procedure CriaNav;
    procedure CriaVeu;
    procedure MarcaNav;
    procedure NavClick(Sender: TObject);
    procedure MostraConectar;
    procedure Conecta(const R: TRadioBLE);
    procedure TrocaDeRadio(const Endereco: string; const Entra: TProc);
    procedure Incompativel(Motivo: TIncompativel; const Msg: string);
    procedure EntraNoApp;
    procedure VaiAba(A: TAba);
    procedure Religa;
    procedure AbrePasta(const Nome: string);
    procedure Empilha(const Titulo: string; const Monta: TFunc<TArray<TLinha>>; Busca: Boolean = False);
    procedure Desempilha;
    procedure Atualiza(Topo: Boolean = False);
    procedure Volta(Sender: TObject);
    procedure ChaveClick(Sender: TObject);
    procedure OpenKeyer;
    procedure CloseKeyer;
    procedure GravarClick(Sender: TObject);
    procedure CancelaClick(Sender: TObject);
    procedure PerguntaFechou(Sender: TObject; const R: TModalResult; const Valores: array of string);
    procedure MarcaChave;
    procedure LembraRadio;
    procedure AoEstado(E: TEstadoRadio);
    // as páginas
    function PaginaVazia: TArray<TLinha>;
    function PaginaCanais: TArray<TLinha>;
    function PaginaCanal(N: Integer): TArray<TLinha>;
    function PaginaFerramentas: TArray<TLinha>;
    function LinhasDaEscolha: TArray<TLinha>;
    function CampoDosCanais(const Ns: TArray<Integer>; const Titulo, Detalhe: string; const Opcoes: TArray<string>;
      const Valor: TFunc<TCanal, Integer>; const Poe: TProc<PCanal, Integer>;
      const Texto: TFunc<TCanal, string> = nil): TLinha;
    function CamposDosCanais(const Ns: TArray<Integer>): TArray<TLinha>;
    function PaginaBancos: TArray<TLinha>;
    function PaginaBanco(K: Integer): TArray<TLinha>;
    function PaginaCanaisDoBanco(K: Integer): TArray<TLinha>;
    function PaginaBancosDosCanais(const Ns: TArray<Integer>): TArray<TLinha>;
    function PaginaRadio: TArray<TLinha>;
    function PaginaMemoriaRadio(B: TBandaRadio; N: Integer): TArray<TLinha>;
    function AcaoMemoriaRadio(B: TBandaRadio; N: Integer): TProc;
    function AcaoNovaMemoriaRadio(B: TBandaRadio): TProc;
    function AcaoApagaBanda(B: TBandaRadio): TProc;
    procedure MudaMemoriaRadio(B: TBandaRadio; N: Integer; const Mudanca: TProc<PMemoriaRadio>);
    function PaginaAjustes: TArray<TLinha>;
    function PaginaPasta(P: TPasta): TArray<TLinha>;
    function PaginaMais: TArray<TLinha>;
    function LinhasDosAnuncios: TArray<TLinha>;
    function PaginaBackups: TArray<TLinha>;
    function PaginaBackup(const Arquivo: string): TArray<TLinha>;
    function PaginaLogo: TArray<TLinha>;
    procedure PoeLogo(const Logo: TBytes);
    procedure RefazLogo;
    function PaginaRegistro: TArray<TLinha>;
    function PaginaRoger: TArray<TLinha>;
    function PaginaNota(K: Integer): TArray<TLinha>;
    function AcaoNota(K: Integer): TProc;
    procedure PerguntaNota(K: Integer; Inserir: Boolean);
    procedure PoeNotas(const N: TArray<TNota>);
    procedure ImportaMelodia;
    procedure MoveNota(K, Para: Integer);
    procedure Toca(const N: TArray<TNota>);
    procedure TocaWav(const W: TBytes);
    function AcaoMelodia(K: Integer): TProc;
    function AcaoSom(K: Integer): TProc;
    function TextoSomNoRadio(K: Integer): string;
    function PaginaSom(K: Integer): TArray<TLinha>;
    procedure PreparaSom(K: Integer);
    // as ações (fábricas: cada uma guarda os próprios valores, e não a variável do laço que a montou)
    function AcaoCanal(N: Integer): TProc;
    function AcaoCanalNovo(N: Integer): TProc;
    function AcaoEscolher(N: Integer): TProc;
    function AcaoItem(It: TItem): TProc;
    function AcaoPasta(P: TPasta): TProc;
    function AcaoBanco(K: Integer): TProc;
    function AcaoBancoDosCanais(const Ns: TArray<Integer>; K: Integer; Tirar: Boolean): TProc;
    function AcaoBackup(const Arquivo: string): TProc;
    function AcaoLinhaRegistro(const S: string): TProc;
    function AcaoTexto(const Nome: string; Maximo: Integer): TProc;
    function AcaoFrequenciaVfo(K: Integer): TProc;
    function AcaoOffsetVfo(K: Integer): TProc;
    function AcaoGrupoDtmf(K: Integer): TProc;
    function AcaoEscolha(V: Integer; const Aplica: TProc<Integer>): TProc;
    procedure Escolhe(const Titulo: string; const Opcoes: TArray<string>; Atual: Integer; const Aplica: TProc<Integer>);
    procedure Pergunta(const Titulo, Atual: string; const Aplica: TProc<string>);
    procedure PerguntaVarios(const Titulo: string; const Rotulos, Atuais: TArray<string>;
      const Aplica: TProc<TArray<string>>);
    procedure Confirma(const Msg: string; const Sim: TProc; const Nao: TProc = nil);
    procedure NaFrente(const Caixa: TProc);
    procedure Mostra(const Msg: string; const Depois: TProc = nil);
    procedure Muda(const Mudanca: TProc);
    procedure MudaCanais(const Ns: TArray<Integer>; const Mudanca: TProc<PCanal>);
    function PrimeiroLivre(Desde: Integer): Integer;
    procedure NovoCanal;
    procedure PoeCanalNovo(const Numero, Frequencia: string; Insere: Boolean);
    procedure MudaNumero(N: Integer);
    procedure Duplica(N: Integer);
    procedure TiraCanais(const Ns: TArray<Integer>; Sobem: Boolean);
    function Escolhidos: TArray<Integer>;
    procedure ParaDeEscolher;
    procedure ColaCanais;
    procedure ImportaCsv;
    function CsvDosCanais: TBytes;
    procedure TrocaBanco(K, Para: Integer);
    procedure Ler;
    procedure Gravar;
    procedure Tarefa(const Titulo: string; Ler_: Boolean;
      const Corre: TProc<TFunc<Boolean>, TProc<Integer, Integer>, TFimTarefa> = nil);
    procedure Descarta(const Depois: TProc);
    procedure AbreBackup(const Abre: TProc);
    procedure Avisa(const E: TEstadoRadio);
    procedure LigaAviso(Liga: Boolean);
    procedure AvisoPronto;
    procedure CanalDeAviso(const Id, Titulo: string; Importancia: TImportance);
    procedure LeConfig;
    procedure GuardaConfig;
  public
    destructor Destroy; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single); override;
  end;

var
  Janela: TJanela;

implementation

{$R *.fmx}

uses
{$IFDEF ANDROID}
  System.Permissions, Androidapi.Helpers, Androidapi.JNIBridge, Androidapi.JNI.JavaTypes,
  Androidapi.JNI.GraphicsContentViewText, FMX.Helpers.Android,
{$ENDIF}
{$IFDEF MSWINDOWS}
  Winapi.ShellAPI,
{$ENDIF}
  CaboBJ, Idioma, RegistroCelular, SomRoger, SomCelular, ArquivosCelular, LogoCelular, Csv, Guardados;

const
  COM_RADIO = [abRadio, abMensagens];   // as abas com a ligação do controle remoto
  ICONE_VOLTA = 'M15.4 4.6 L14 3.2 L5.2 12 L14 20.8 L15.4 19.4 L8 12 Z';
  CANAL_AVISO = 'recebendo';
  CANAL_AVISO_MUDO = 'recebendo-mudo';
  ACHA_MS = 8000;   // a procura do rádio usado antes, que para assim que ele aparece
  // as mesmas do Tempra Link do Windows (Principal.pas)
  REPOSITORIO = 'tempraturbo/BajetonBJ8300';
  PREFIXO_FIRMWARE = 'BJ8300_BANK_v';
  PREFIXO_PROGRAMA = 'TempraLink-BJ8300_v';
  PAGINA_RELEASES = 'https://github.com/' + REPOSITORIO + '/releases';   // o firmware do rádio
  PAGINA_APP = 'https://play.google.com/store/apps/details?id=com.tempraturbo.tempralink';   // o app
  PAGINA_PRIVACIDADE = 'https://tempraturbo.com.br/tempralink/privacidade.html';
  FILTRO_BACKUP = 'Tempra Link|*' + EXTENSAO;
  FILTRO_SOM = 'MP3, WAV, MIDI|*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac;*.mid;*.midi';
  VERSAO_APP = '1.2';  // a mesma do versionName do TempraLinkCelular.dproj

{$IFDEF ANDROID}
type
  // android.view.WindowInsets.Type (Android 11 em diante), que o Delphi não traz
  JWindowInsets_TypeClass = interface(JObjectClass)
    ['{0C7794D4-B6A3-48C0-AAF4-49D6F1233731}']
    {class} function displayCutout: Integer; cdecl;
    {class} function ime: Integer; cdecl;
    {class} function systemBars: Integer; cdecl;
  end;

  [JavaSignature('android/view/WindowInsets$Type')]
  JWindowInsets_Type = interface(JObject)
    ['{1FDFE26E-66D6-415A-A1C4-8D5DAD102E64}']
  end;
  TJWindowInsets_Type = class(TJavaGenericImport<JWindowInsets_TypeClass, JWindowInsets_Type>) end;
{$ENDIF}

function NomeDaAba(A: TAba): string;
begin
  case A of
    abRadio: Result := Tr('Rádio', 'Radio');
    abMensagens: Result := Tr('Mensagens', 'Messages');
    abCanais: Result := Tr('Canais', 'Channels');
    abAjustes: Result := Tr('Ajustes', 'Settings');
  else
    Result := Tr('Mais', 'More');
  end;
end;

function NomeDaPotencia(P: TPotencia): string;
begin
  case P of
    ptAlta: Result := Tr('Alta', 'High');
    ptMedia: Result := Tr('Média', 'Mid');
  else
    Result := Tr('Baixa', 'Low');
  end;
end;

// Os botões dos avisos do FMX, que ele só tem em inglês (o CustomTranslateProc; o resto fica como está).
function TraduzBotao(const S: string): string;
begin
  if S = 'Yes' then
    Result := Tr('Sim', 'Yes')
  else if S = 'No' then
    Result := Tr('Não', 'No')
  else if S = 'Cancel' then
    Result := Tr('Cancelar', 'Cancel')
  else
    Result := '';
end;

// Uma página no navegador.
procedure AbreEndereco(const Url: string);
begin
  try
{$IFDEF ANDROID}
    TAndroidHelper.Activity.startActivity(TJIntent.JavaClass.init(TJIntent.JavaClass.ACTION_VIEW, StrToJURI(Url)));
{$ENDIF}
{$IFDEF MSWINDOWS}
    ShellExecute(0, 'open', PChar(Url), nil, nil, 1);   // SW_SHOWNORMAL (o Winapi.Windows embaralha as sobrecargas do FMX)
{$ENDIF}
  except
    on E: Exception do
      Anota(Tr('A página não abriu: ', 'The page did not open: ') + E.Message);
  end;
end;

// A tela do celular acesa enquanto o controle remoto está aberto. A janela do Android só se mexe na thread de UI do
// Java, que não é a do FMX.
procedure TelaDoCelularAcesa(Liga: Boolean);
begin
{$IFDEF ANDROID}
  CallInUIThread(
    procedure
    begin
      if Liga then
        TAndroidHelper.Activity.getWindow.addFlags(TJWindowManager_LayoutParams.JavaClass.FLAG_KEEP_SCREEN_ON)
      else
        TAndroidHelper.Activity.getWindow.clearFlags(TJWindowManager_LayoutParams.JavaClass.FLAG_KEEP_SCREEN_ON);
    end);
{$ENDIF}
end;

function SimNao(B: Boolean): string;
begin
  if B then
    Result := Tr('Sim', 'Yes')
  else
    Result := Tr('Não', 'No');
end;

function TextoBancos(B: Word): string;
var
  K: Integer;
begin
  Result := '';
  for K := 0 to BANCOS - 1 do
    if B shr K and 1 <> 0 then
      if Result = '' then
        Result := IntToStr(K + 1)
      else
        Result := Result + ', ' + IntToStr(K + 1);
end;

// "0.6", "5", "5,000" -> kHz (o do Tempra Link do Windows)
function TextoOffset(const S: string; out KHz: Cardinal): Boolean;
var
  F: Cardinal;
begin
  Result := TextoFrequencia(S, F) and (F mod 100 = 0) and (F div 100 < 1000000);
  if Result then
    KHz := F div 100;
end;

// os dígitos que o rádio guarda num código DTMF
function SoDtmf(const S: string; Max: Integer): string;
var
  Ch: Char;
begin
  Result := S.ToUpper;
  for Ch in Result do
    if (Ch = ' ') or (Pos(Ch, DIGITOS_DTMF) = 0) then
      raise EConvertError.Create(Tr('O DTMF só tem 0-9, A-D, * e #.', 'DTMF only has 0-9, A-D, * and #.'));
  if Length(Result) > Max then
    raise EConvertError.CreateFmt(Tr('Até %d dígitos.', 'Up to %d digits.'), [Max]);
end;

function TextoOffsetVfo(KHz: Cardinal): string;
begin
  Result := Format('%d.%.3d', [KHz div 1000, KHz mod 1000]);
end;

// O nome do backup que a leitura guarda, BJ8300-aaaammdd-hhnnss, em data.
function DataDoBackup(const Nome: string; out Quando: TDateTime): Boolean;
var
  A, M, D, H, N, S: Integer;
begin
  Result := (Length(Nome) = 22) and Nome.StartsWith('BJ8300-') and
            TryStrToInt(Copy(Nome, 8, 4), A) and TryStrToInt(Copy(Nome, 12, 2), M) and
            TryStrToInt(Copy(Nome, 14, 2), D) and TryStrToInt(Copy(Nome, 17, 2), H) and
            TryStrToInt(Copy(Nome, 19, 2), N) and TryStrToInt(Copy(Nome, 21, 2), S) and
            TryEncodeDateTime(A, M, D, H, N, S, 0, Quando);
end;

{ TJanela }

procedure TJanela.FormCreate(Sender: TObject);
var
  Eventos: IFMXApplicationEventService;
begin
  Fill.Kind := TBrushKind.Solid;
  Fill.Color := COR_NAV;   // aparece atrás das barras do sistema (PoeRecuos)
  CustomTranslateProc := TraduzBotao;
  FNucleo := TRadioCelular.Create;
  FUltimoRX := -1;
  FNotaMs := 100;
  FLogoInteira := True;
  LeConfig;
  FRelogioRecuos := CriaRelogio(100, RecuosDeNovo);
  FRelogioTeclado := CriaRelogio(150, SegueTeclado);
  OnFocusChanged := FocoMudou;
  OnVirtualKeyboardShown := TecladoMudou;
  OnVirtualKeyboardHidden := TecladoMudou;
  CriaBarra;
  CriaNav;
  FCorpo := Caixa(Self, COR_FUNDO, 0);
  FCorpo.Align := TAlignLayout.Client;
  FCorpo.HitTest := False;
  FRadio := TTelaRadio.Create(FCorpo);
  FRadio.OnEstado := AoEstado;
  FRadio.OnLiga :=
    procedure(M: TMensageiro)
    begin
      FMensagens.Chat.Liga(M, IfThen(FNucleo.Demonstracao, 'demo', FNucleo.Endereco));
    end;
  FRadio.OnRespondeu :=
    procedure(Tem: Boolean; Versao: string)
    begin
      FMensagens.Chat.Respondeu(Tem, Versao);
    end;
  FRadio.OnDesliga :=
    procedure(Motivo: string)
    begin
      FMensagens.Desliga(Motivo);
    end;
  FRadio.OnCaiu :=
    procedure(Msg: string)
    begin
      FConectar.Avisa(Msg, COR_VERMELHO);
    end;
  FRadio.OnIncompativel :=
    procedure(Motivo: TIncompativel; Msg: string)
    begin
      Incompativel(Motivo, Msg);
    end;
  FRadio.OnTentaDeNovo := Religa;
  FMensagens := TTelaMensagens.Create(FCorpo);
  FMensagens.OnTentaDeNovo := Religa;
  FMensagens.OnAjustes :=
    procedure(Morse: Boolean)
    begin
      AbrePasta(IfThen(Morse, 'MORSE', 'APRS (SMS)'));
    end;
  FLista := TListaCelular.Create(FCorpo);
  CriaBusca;
  FConectar := TTelaConectar.Create(FCorpo);
  FNucleo.OnIncompativel :=
    procedure(Motivo: TIncompativel; Msg: string)
    begin
      Incompativel(Motivo, Msg);
    end;
  FConectar.OnRadio :=
    procedure(R: TRadioBLE)
    begin
      Conecta(R);
    end;
  // o usado antes: a procura para assim que ele aparece
  FConectar.OnLembrado :=
    procedure(L: TLembrado)
    begin
      FConectar.Avisa(Tr('Procurando o ', 'Looking for ') + L.Titulo + '...');
      TThread.CreateAnonymousThread(
        procedure
        var
          R: TRadioBLE;
          Msg: string;
        begin
          Msg := '';
          try
            R := AchaRadio(L.Endereco, ACHA_MS);
          except
            on E: Exception do
              Msg := E.Message;
          end;
          TThread.Queue(nil,
            procedure
            begin
              if Msg <> '' then
                FConectar.Avisa(Msg, COR_AMBAR)
              else
              begin
                FConectar.Avisa('');
                Conecta(R);
              end;
            end);
        end).Start;
    end;
  FConectar.OnApelido :=
    procedure(L: TLembrado)
    begin
      Pergunta(Tr('Apelido do ', 'Nickname for ') + L.Nome + ' (' + L.Endereco + ')', L.Apelido,
        procedure(S: string)
        begin
          DaApelido(L.Endereco, S);
          FConectar.MostraRadios;
        end);
    end;
  FConectar.OnDemonstracao :=
    procedure
    begin
      TrocaDeRadio('',
        procedure
        begin
          FLembrar := Default(TRadioBLE);   // o de antes, que não respondeu: quem vai responder é a demonstração
          FNucleo.UsaDemonstracao;
          Anota(Tr('Demonstração', 'Demo'));
          EntraNoApp;
        end);
    end;
  CriaVeu;
  SetLength(FPilhas[abCanais], 1);
  FPilhas[abCanais][0].Titulo := NomeDaAba(abCanais);
  FPilhas[abCanais][0].Monta := PaginaCanais;
  FPilhas[abCanais][0].Busca := True;
  SetLength(FPilhas[abAjustes], 1);
  FPilhas[abAjustes][0].Titulo := NomeDaAba(abAjustes);
  FPilhas[abAjustes][0].Monta := PaginaAjustes;
  FPilhas[abAjustes][0].Busca := True;
  SetLength(FPilhas[abMais], 1);
  FPilhas[abMais][0].Titulo := NomeDaAba(abMais);
  FPilhas[abMais][0].Monta := PaginaMais;
  FSemInternet := TTelaSemInternet.Create(Self);
  FAnuncios := TAnuncios.Create;
  FAnuncios.OnSemInternet :=
    procedure
    begin
      FSemInternet.Abre;
    end;
  FAnuncios.OnAviso :=
    procedure(Msg: string)
    begin
      Mostra(Msg);
    end;
  FAnuncios.OnMudou :=
    procedure
    begin
      if FAba = abMais then
        Atualiza;
    end;
  if TPlatformServices.Current.SupportsPlatformService(IFMXApplicationEventService, Eventos) then
    Eventos.SetApplicationEventHandler(AppEvento);
  MostraConectar;
  PoeRecuos(20);
end;

procedure TJanela.FormResize(Sender: TObject);
begin
  PoeRecuos(1);
end;

{ Do Android 15 em diante a janela vai por baixo das barras do sistema: o app fica entre elas, com a cor das barras
  dele atrás. Na partida a janela do Android ainda não as conhece, e se tenta de novo logo depois. Contam mesmo
  escondidas: na volta de um anúncio de tela cheia a barra de cima ainda não reapareceu. O teclado, em qualquer versão,
  cobre a janela, e o pé dela sobe para cima dele. }
procedure TJanela.PoeRecuos(Tentativas: Integer);
{$IFDEF ANDROID}
const
  ICONES_ESCUROS = 8 or 16;   // APPEARANCE_LIGHT_STATUS_BARS e APPEARANCE_LIGHT_NAVIGATION_BARS
var
  Todos: JWindowInsets;
  I: Jgraphics_Insets;
  D: Single;
{$ENDIF}
var
  Recuo: TRectF;
begin
  Recuo := TRectF.Empty;
{$IFDEF ANDROID}
  if TOSVersion.Check(15) then
  begin
    Todos := TAndroidHelper.Activity.getWindow.getDecorView.getRootWindowInsets;
    if Todos = nil then
    begin
      FRelogioRecuos.Tag := Tentativas - 1;
      FRelogioRecuos.Enabled := Tentativas > 1;
      Exit;
    end;
    I := Todos.getInsetsIgnoringVisibility(TJWindowInsets_Type.JavaClass.systemBars or
                                           TJWindowInsets_Type.JavaClass.displayCutout);
    D := TAndroidHelper.DisplayMetrics.density;
    Recuo := RectF(I.left / D, I.top / D, I.right / D, I.bottom / D);
    CallInUIThread(
      procedure
      begin
        TAndroidHelper.Activity.getWindow.getInsetsController.setSystemBarsAppearance(0, ICONES_ESCUROS);
      end);
  end;
{$ENDIF}
  Recuo.Bottom := Max(Recuo.Bottom, FTeclado);
  Padding.Rect := Recuo;
end;

// Um timer, e não o TThread.ForceQueue com atraso: no Android o Delphi só olha a fila da thread principal quando alguém
// a acorda, e o prazo vencido não acorda ninguém.
function TJanela.CriaRelogio(Ms: Integer; Bateu: TNotifyEvent): TTimer;
begin
  Result := TTimer.Create(Self);
  Result.Enabled := False;
  Result.Interval := Ms;
  Result.OnTimer := Bateu;
end;

procedure TJanela.RecuosDeNovo(Sender: TObject);
begin
  FRelogioRecuos.Enabled := False;
  PoeRecuos(FRelogioRecuos.Tag);
end;

{ O teclado do Android. O FMX não empurra a janela, e nem sempre avisa quando ele abre ou se fecha: com um campo em uso, a
  altura dele se pergunta ao próprio Android (do 11 em diante) a cada 150 ms, até o campo e o teclado saírem. }

function TJanela.AlturaDoTeclado: Single;
{$IFDEF ANDROID}
var
  Todos: JWindowInsets;
  Alto: Integer;
begin
  if not TOSVersion.Check(11) then
    Exit(FTecladoFMX);
  Todos := TAndroidHelper.Activity.getWindow.getDecorView.getRootWindowInsets;
  if Todos = nil then
    Exit(0);
  Alto := Todos.getInsets(TJWindowInsets_Type.JavaClass.ime).bottom;
  if not TOSVersion.Check(15) then   // até aí a janela já acaba em cima da barra de baixo, que essa altura conta
    Alto := Max(0, Alto - Todos.getInsets(TJWindowInsets_Type.JavaClass.systemBars).bottom);
  Result := Alto / TAndroidHelper.DisplayMetrics.density;
end;
{$ELSE}
begin
  Result := 0;
end;
{$ENDIF}

procedure TJanela.SegueTeclado(Sender: TObject);
var
  Alto: Single;
begin
  Alto := AlturaDoTeclado;
  if Alto <> FTeclado then
  begin
    FTeclado := Alto;
    MostraNav;
    FMensagens.ComTeclado(Alto > 0);
    PoeRecuos(1);
  end;
  FRelogioTeclado.Enabled := (Alto > 0) or CampoEmUso;
end;

procedure TJanela.TecladoMudou(Sender: TObject; Aberto: Boolean; const Onde: TRect);
begin
  FTecladoFMX := IfThen(Aberto, Onde.Height, 0);
  SegueTeclado(nil);
end;

procedure TJanela.FocoMudou(Sender: TObject);
begin
  if CampoEmUso then
    FRelogioTeclado.Enabled := True;
end;

function TJanela.CampoEmUso: Boolean;
begin
  Result := (Focused <> nil) and (Focused.GetObject is TEdit);
end;

procedure TJanela.MostraNav;
begin
  FNav.Visible := FNoApp and not FKeyerPage and (FTeclado = 0);
end;

function TJanela.AppEvento(Evento: TApplicationEvent; Contexto: TObject): Boolean;
var
  Caixas: TArray<TProc>;
  Caixa: TProc;
begin
  case Evento of
    TApplicationEvent.WillBecomeInactive:
      begin
        FRadio.SoltaTudo;
        FAnuncios.DesisteDaAbertura;
      end;
    TApplicationEvent.EnteredBackground:
      begin
        FForaDaFrente := True;
        FRadio.SoltaTudo;
        FNucleo.GuardaRascunho;
      end;
    TApplicationEvent.BecameActive:
      begin
        PoeRecuos(1);   // a navegação do sistema pode ter mudado
        FForaDaFrente := False;
        Caixas := FCaixas;
        FCaixas := nil;
        for Caixa in Caixas do
          Caixa();
      end;
  end;
  Result := True;
end;

// As mudanças que ficaram por gravar quando o Android fechou o app.
procedure TJanela.OfereceRascunho;
begin
  if not FNucleo.Memoria.Vazia or not FNucleo.TemRascunho then
    Exit;
  Confirma(Tr('Da outra vez ficaram mudanças que não foram gravadas no rádio. Continuar com elas?',
              'Last time there were changes that were not written to the radio. Continue with them?') + sLineBreak +
           sLineBreak + Tr('Não: elas são esquecidas.', 'No: they are forgotten.'),
    procedure
    begin
      try
        FNucleo.AbreRascunho;
        VaiAba(abCanais);
      except
        on E: Exception do
        begin
          FNucleo.EsqueceRascunho;
          Mostra(Tr('As mudanças de antes não abriram: ', 'The earlier changes did not open: ') + E.Message);
        end;
      end;
    end,
    procedure
    begin
      FNucleo.EsqueceRascunho;
    end);
end;

destructor TJanela.Destroy;
begin
  // antes dos componentes: o Desliga do TTelaRadio ainda mexe nas teclas dele
  FRadio.Free;
  FMensagens.Free;
  FConectar.Free;
  FLista.Free;
  FNucleo.Free;
  FAnuncios.Free;
  FSemInternet.Free;
  FLogoFigura.Free;
  inherited;
end;

{ A busca em cima da lista (os canais, os ajustes e os canais de um banco): cada letra refaz a página. }
procedure TJanela.CriaBusca;
var
  Fundo, Limpa: TRectangle;
begin
  FBuscaCaixa := TLayout.Create(FCorpo);
  FBuscaCaixa.Parent := FCorpo;
  FBuscaCaixa.Align := TAlignLayout.Top;
  FBuscaCaixa.Height := 58;
  FBuscaCaixa.Padding.Rect := RectF(12, 8, 12, 6);
  FBuscaCaixa.Visible := False;
  Fundo := Caixa(FBuscaCaixa, COR_SUPERFICIE, 12, COR_DIVISA);
  Fundo.Align := TAlignLayout.Client;
  Limpa := Caixa(Fundo, TAlphaColors.Null, 0);
  Limpa.Align := TAlignLayout.Right;
  Limpa.Width := 44;
  Limpa.OnClick := BuscaLimpaClick;
  FBuscaLimpa := Texto(Limpa, '✕', 15, COR_TEXTO_FRACO);
  FBuscaLimpa.Align := TAlignLayout.Client;
  FBusca := Campo(Fundo, Tr('Buscar', 'Search'));
  FBusca.ReturnKeyType := TReturnKeyType.Search;
  FBusca.KillFocusByReturn := True;
  FBusca.OnChangeTracking := BuscaMudou;
end;

procedure TJanela.BuscaMudou(Sender: TObject);
begin
  if FMontando or not FNoApp or (FAba in COM_RADIO) then
    Exit;
  FPilhas[FAba][High(FPilhas[FAba])].Buscado := FBusca.Text;
  Atualiza(True);
end;

procedure TJanela.BuscaLimpaClick(Sender: TObject);
begin
  FBusca.Text := '';
end;

// O que se procura na página de agora, em maiúsculas.
function TJanela.Buscado: string;
begin
  Result := FPilhas[FAba][High(FPilhas[FAba])].Buscado.Trim.ToUpper;
end;

procedure TJanela.CriaBarra;
var
  Textos: TLayout;
  T: TText;
  I: TControl;
begin
  FBarra := Caixa(Self, COR_NAV, 0);
  FBarra.Align := TAlignLayout.Top;
  FBarra.HitTest := False;

  FVolta := TRectangle.Create(FBarra);
  FVolta.Parent := FBarra;
  FVolta.Align := TAlignLayout.Left;
  FVolta.Width := 52;
  FVolta.Fill.Kind := TBrushKind.None;
  FVolta.Stroke.Kind := TBrushKind.None;
  FVolta.OnClick := Volta;
  I := Icone(FVolta, ICONE_VOLTA, COR_TEXTO);
  I.Align := TAlignLayout.Center;

  // a chave da tela do rádio: o rótulo e a pílula, que acende verde com a tela acesa
  FChave := TRectangle.Create(FBarra);
  FChave.Parent := FBarra;
  FChave.Align := TAlignLayout.Right;
  FChave.Width := 128;
  FChave.Fill.Kind := TBrushKind.None;
  FChave.Stroke.Kind := TBrushKind.None;
  FChave.OnClick := ChaveClick;
  T := Texto(FChave, Tr('Tela do', 'Radio') + sLineBreak + Tr('rádio', 'screen'), 11, COR_TEXTO_FRACO, False,
             TTextAlign.Trailing);
  T.SetBounds(0, 14, 66, 32);
  T.TextSettings.WordWrap := True;
  FPilula := TChave.Create(FChave);
  FPilula.Parent := FChave;
  FPilula.Position.Point := PointF(72, 16);

  // o atalho da gravação, com mudanças por gravar
  FGravar := Caixa(FBarra, COR_AMBAR, 16);
  FGravar.Align := TAlignLayout.Right;
  FGravar.Width := 92;
  FGravar.Margins.Rect := RectF(0, 12, 12, 12);
  FGravar.OnClick := GravarClick;
  T := Texto(FGravar, Tr('Gravar', 'Write'), 14, COR_NAV, True);
  T.Align := TAlignLayout.Client;

  Textos := TLayout.Create(FBarra);
  Textos.Parent := FBarra;
  Textos.Align := TAlignLayout.Client;
  Textos.HitTest := False;
  FTitulo := Texto(Textos, '', 18, COR_TEXTO, True, TTextAlign.Leading);
  FTitulo.Align := TAlignLayout.Top;
  FTitulo.Height := 26;
  FTitulo.Margins.Top := 8;
  FSubtitulo := Texto(Textos, '', 12, COR_TEXTO_FRACO, False, TTextAlign.Leading);
  FSubtitulo.Align := TAlignLayout.Top;
  FSubtitulo.Position.Y := 100;
end;

// As abas numa grade de colunas iguais: ela se distribui sozinha, sem depender de ouvir o tamanho.
procedure TJanela.CriaNav;
const
  ICONES: array[TAba] of string = (ICONE_RADIO, ICONE_MENSAGENS, ICONE_CANAIS, ICONE_AJUSTES, ICONE_MAIS);
var
  A: TAba;
  B: TRectangle;
  Coluna: TGridPanelLayout.TColumnItem;
  Linha_: TGridPanelLayout.TRowItem;
begin
  FNav := Caixa(Self, COR_NAV, 0);
  FNav.Align := TAlignLayout.Bottom;
  FNav.Height := 62;
  FNav.HitTest := False;
  FGrade := TGridPanelLayout.Create(FNav);
  FGrade.Parent := FNav;
  FGrade.Align := TAlignLayout.Client;
  FGrade.ColumnCollection.BeginUpdate;
  FGrade.ColumnCollection.Clear;
  for A := Low(TAba) to High(TAba) do
  begin
    Coluna := FGrade.ColumnCollection.Add;
    Coluna.SizeStyle := TGridPanelLayout.TSizeStyle.Percent;
    Coluna.Value := 100 / Length(ICONES);
  end;
  FGrade.ColumnCollection.EndUpdate;
  FGrade.RowCollection.BeginUpdate;
  FGrade.RowCollection.Clear;
  Linha_ := FGrade.RowCollection.Add;
  Linha_.SizeStyle := TGridPanelLayout.TSizeStyle.Percent;
  Linha_.Value := 100;
  FGrade.RowCollection.EndUpdate;
  for A := Low(TAba) to High(TAba) do
  begin
    B := TRectangle.Create(FGrade);
    B.Parent := FGrade;
    B.Align := TAlignLayout.Client;
    B.Fill.Kind := TBrushKind.None;
    B.Stroke.Kind := TBrushKind.None;
    B.Tag := Ord(A);
    B.OnClick := NavClick;
    FIcones[A] := Icone(B, ICONES[A], COR_TEXTO_FRACO);
    FIcones[A].Align := TAlignLayout.Top;   // o Fit do caminho o centra na largura
    FIcones[A].Height := 24;
    FIcones[A].Margins.Top := 10;
    FRotulos[A] := Texto(B, NomeDaAba(A), 11, COR_TEXTO_FRACO);
    FRotulos[A].Align := TAlignLayout.Bottom;
    FRotulos[A].Height := 18;
    FRotulos[A].Margins.Bottom := 8;
    FBotoes[A] := B;
  end;
end;

procedure TJanela.MarcaNav;
var
  A: TAba;
  Cor: TAlphaColor;
begin
  for A := Low(TAba) to High(TAba) do
  begin
    if A = FAba then
      Cor := COR_VERDE
    else
      Cor := COR_TEXTO_FRACO;
    FIcones[A].Fill.Color := Cor;
    FRotulos[A].TextSettings.FontColor := Cor;
  end;
end;

procedure TJanela.CriaVeu;
var
  Cartao, Cancela: TRectangle;
  T: TText;
begin
  FVeu := TRectangle.Create(Self);
  FVeu.Parent := Self;
  FVeu.Align := TAlignLayout.Contents;
  FVeu.Fill.Color := $C0000000;
  FVeu.Stroke.Kind := TBrushKind.None;
  FVeu.Visible := False;
  Cartao := Caixa(FVeu, COR_SUPERFICIE, 18, COR_DIVISA);
  Cartao.Align := TAlignLayout.VertCenter;
  Cartao.Height := 190;
  Cartao.Margins.Rect := RectF(24, 0, 24, 0);
  Cartao.Padding.Rect := RectF(20, 18, 20, 18);
  FVeuTitulo := Texto(Cartao, '', 18, COR_TEXTO, True, TTextAlign.Leading);
  FVeuTitulo.Align := TAlignLayout.Top;
  FVeuTitulo.Height := 28;
  FVeuTexto := Texto(Cartao, '', 13, COR_TEXTO_FRACO, False, TTextAlign.Leading);
  FVeuTexto.Align := TAlignLayout.Top;
  FVeuTexto.Position.Y := 100;
  FVeuTexto.Height := 40;
  FVeuTexto.TextSettings.WordWrap := True;
  FVeuBarra := Caixa(Cartao, COR_SUPERFICIE_ALTA, 5);
  FVeuBarra.Align := TAlignLayout.Top;
  FVeuBarra.Position.Y := 200;
  FVeuBarra.Height := 10;
  FVeuBarra.Margins.Top := 6;
  FVeuCheio := Caixa(FVeuBarra, COR_VERDE, 5);
  FVeuCheio.Align := TAlignLayout.Left;
  FVeuCheio.Width := 0;
  Cancela := Caixa(Cartao, COR_SUPERFICIE_ALTA, 14, COR_DIVISA);
  Cancela.Align := TAlignLayout.Bottom;
  Cancela.Height := 44;
  Cancela.OnClick := CancelaClick;
  T := Texto(Cancela, Tr('Cancelar', 'Cancel'), 15, COR_TEXTO, True);
  T.Align := TAlignLayout.Client;
end;

{ A navegação }

procedure TJanela.MostraConectar;
begin
  CloseKeyer;
  FMensagens.Chat.Aparece(False);
  FRadio.Desliga;
  TelaDoCelularAcesa(False);
  Focused := nil;
  FNoApp := False;
  FRadio.Raiz.Visible := False;
  FMensagens.Raiz.Visible := False;
  FLista.Raiz.Visible := False;
  FBuscaCaixa.Visible := False;
  MostraNav;
  FConectar.Raiz.Visible := True;
  FVolta.Visible := False;
  FChave.Visible := False;
  FGravar.Visible := False;
  FTitulo.Text := 'Tempra Link';
  FTitulo.Margins.Left := 16;
  // os modelos a que ele serve, um por linha
  FSubtitulo.Text := string.Join(sLineBreak, RADIOS);
  FSubtitulo.Margins.Left := 16;
  FSubtitulo.Height := 17 * Length(RADIOS);
  FBarra.Height := 60 + 17 * (Length(RADIOS) - 1);
end;

procedure TJanela.EntraNoApp;
begin
  FNoApp := True;
  FConectar.Raiz.Visible := False;
  MostraNav;
  FTitulo.Margins.Left := 0;
  FSubtitulo.Margins.Left := 0;
  FSubtitulo.Height := 18;
  FBarra.Height := 60;
  FAba := abMais;   // para a troca abaixo ligar o controle remoto
  VaiAba(abRadio);
  OfereceRascunho;
  if not FProcurou and not FNucleo.Demonstracao then
    ProcuraFirmware;
end;

procedure TJanela.NavClick(Sender: TObject);
begin
  if not FVeu.Visible then
    VaiAba(TAba((Sender as TFmxObject).Tag));
end;

procedure TJanela.VaiAba(A: TAba);
begin
  if A <> abRadio then
    CloseKeyer;
  if (A = FAba) and (Length(FPilhas[A]) > 1) then
    SetLength(FPilhas[A], 1);   // a aba de novo: volta ao começo dela
  if A <> FAba then
  begin
    ParaDeEscolher;
    Focused := nil;
    FMensagens.Chat.Aparece(A = abMensagens);
    if (A in COM_RADIO) <> (FAba in COM_RADIO) then
    begin
      FUltimoRX := -1;
      if A in COM_RADIO then
        FRadio.Liga(FNucleo.Abre, True)
      else
        FRadio.Desliga;
      TelaDoCelularAcesa(A in COM_RADIO);
    end;
    FAba := A;
  end;
  FRadio.Raiz.Visible := A = abRadio;
  FMensagens.Raiz.Visible := A = abMensagens;
  FLista.Raiz.Visible := not (A in COM_RADIO);
  MarcaNav;
  Atualiza(True);
  // escondidas, elas não ouvem o tamanho: arruma depois de a janela alinhar o que apareceu
  TThread.ForceQueue(nil,
    procedure
    begin
      FRadio.Rearruma;
      FMensagens.Rearruma;
    end);
end;

// A ligação do controle remoto de novo, depois que ela acabou sozinha.
procedure TJanela.Religa;
begin
  if FNoApp and (FAba in COM_RADIO) then
    FRadio.Liga(FNucleo.Abre, True);
end;

// Os ajustes de uma pasta do menu do rádio, de outra aba. Sem a memória lida, a dos ajustes diz o que fazer.
procedure TJanela.AbrePasta(const Nome: string);
var
  P: TPasta;
begin
  SetLength(FPilhas[abAjustes], 1);
  VaiAba(abAjustes);
  if not FNucleo.Memoria.Vazia then
    for P in FNucleo.Menu.Pastas do
      if P.Nome = Nome then
        AcaoPasta(P)();
end;

procedure TJanela.Empilha(const Titulo: string; const Monta: TFunc<TArray<TLinha>>; Busca: Boolean);
var
  P: TPagina;
begin
  FPilhas[FAba][High(FPilhas[FAba])].Rolagem := FLista.Rolagem;
  P := Default(TPagina);
  P.Titulo := Titulo;
  P.Monta := Monta;
  P.Busca := Busca;
  FPilhas[FAba] := FPilhas[FAba] + [P];
  Atualiza(True);
end;

procedure TJanela.Desempilha;
begin
  if Length(FPilhas[FAba]) > 1 then
  begin
    SetLength(FPilhas[FAba], Length(FPilhas[FAba]) - 1);
    Atualiza(True);
    FLista.Rolagem := FPilhas[FAba][High(FPilhas[FAba])].Rolagem;
  end;
end;

// A barra e a página de agora, montadas de novo (depois de uma mudança, sem mexer na rolagem).
procedure TJanela.Atualiza(Topo: Boolean);
var
  P: TPagina;
begin
  if not FNoApp then
    Exit;
  FVolta.Visible := True;
  FChave.Visible := (FAba = abRadio) and not FKeyerPage;
  FGravar.Visible := not (FAba in COM_RADIO) and FNucleo.Memoria.PodeGravar;
  if FGravar.Visible then
    FAnuncios.Prepara(False);
  if FAba in COM_RADIO then
  begin
    FBuscaCaixa.Visible := False;
    FTitulo.Text := IfThen(FKeyerPage, Tr('Manipulador de Morse', 'Morse keyer'), NomeDaAba(FAba));
    FSubtitulo.Text := FNucleo.Nome;
    MarcaChave;
    Exit;
  end;
  P := FPilhas[FAba][High(FPilhas[FAba])];
  FTitulo.Text := P.Titulo;
  if FEscolhendo and (Length(FPilhas[FAba]) = 1) then
    FTitulo.Text := IfThen(Length(Escolhidos) = 1, Tr('1 escolhido', '1 selected'),
                           Format(Tr('%d escolhidos', '%d selected'), [Length(Escolhidos)]));
  FBuscaCaixa.Visible := P.Busca and not FNucleo.Memoria.Vazia;
  if not FBuscaCaixa.Visible and FBusca.IsFocused then
    Focused := nil;   // e o teclado do celular se fecha
  FMontando := True;
  if FBusca.Text <> P.Buscado then
    FBusca.Text := P.Buscado;
  FMontando := False;
  FBuscaLimpa.Visible := P.Buscado <> '';
  if FNucleo.Memoria.Vazia then
    FSubtitulo.Text := FNucleo.Nome + Tr(' · nada lido ainda', ' · nothing read yet')
  else if FNucleo.Memoria.Mudou then
    FSubtitulo.Text := Tr('mudanças por gravar no rádio', 'changes to write to the radio')
  else
    FSubtitulo.Text := FNucleo.Origem;
  FLista.Mostra(P.Monta(), Topo);
end;

procedure TJanela.Volta(Sender: TObject);
begin
  if FVeu.Visible then
    Exit;
  if FKeyerPage then
  begin
    VaiAba(abMais);
    Exit;
  end;
  if CampoEmUso then
    Focused := nil   // o voltar com o teclado aberto só o fecha
  else if FAba = abMensagens then
    VaiAba(abRadio)
  else if FAba <> abRadio then
  begin
    if Buscado <> '' then
      FBusca.Text := ''
    else if Length(FPilhas[FAba]) > 1 then
      Desempilha
    else if FEscolhendo then
    begin
      ParaDeEscolher;
      Atualiza;
    end
    else
      VaiAba(abRadio);
  end
  else
    MostraConectar;
end;

procedure TJanela.FormKeyUp(Sender: TObject; var Key: Word; var KeyChar: Char; Shift: TShiftState);
{$IFDEF MSWINDOWS}
var
  Lista: TListaCelular;
{$ENDIF}
begin
  if (Key = vkHardwareBack) and FSemInternet.Aberta then
  begin
    Key := 0;
    FSemInternet.Fecha;
  end
  else if (Key = vkHardwareBack) and FNoApp then
  begin
    Key := 0;
    Volta(nil);
  end;
{$IFDEF MSWINDOWS}
  // a versão de PC, que é só para testar: PgDn e PgUp rolam a página, no lugar do dedo
  Lista := FLista;
  if FAba = abMensagens then
    Lista := FMensagens.Lista;
  if Key = vkNext then
    Lista.Rolagem := Lista.Rolagem + 500
  else if Key = vkPrior then
    Lista.Rolagem := Lista.Rolagem - 500;
{$ENDIF}
end;

// Todo toque passa por aqui antes de chegar ao que foi tocado: com um, o anúncio de abertura já não aparece.
procedure TJanela.MouseDown(Button: TMouseButton; Shift: TShiftState; AFormX, AFormY: Single);
begin
  if FAnuncios <> nil then
    FAnuncios.DesisteDaAbertura;
  inherited;
end;

{ O controle remoto }

procedure TJanela.OpenKeyer;
begin
  VaiAba(abRadio);
  FKeyerPage := True;
  MostraNav;
  FRadio.ShowKeyer(True, Self);
  Atualiza(True);
end;

procedure TJanela.CloseKeyer;
begin
  if not FKeyerPage then
    Exit;
  FKeyerPage := False;
  FRadio.ShowKeyer(False, Self);
  MostraNav;
end;

procedure TJanela.ChaveClick(Sender: TObject);
begin
  FRadio.ApagaTela(not FRadio.TelaApagada);
  MarcaChave;
end;

procedure TJanela.MarcaChave;
begin
  FPilula.Marca(not FRadio.TelaApagada);
end;

// O aparelho escolhido (achado agora ou usado antes): o app entra, e o controle remoto conecta.
procedure TJanela.Conecta(const R: TRadioBLE);
begin
  TrocaDeRadio(R.Endereco,
    procedure
    begin
      FNucleo.UsaAparelho(R);
      FLembrar := R;
      Anota(Tr('Rádio escolhido: ', 'Radio chosen: ') + R.Nome + ' (' + R.Endereco + ')');
      EntraNoApp;
    end);
end;

// A memória de outro rádio (ou a da demonstração) sai antes de o novo entrar. Para passar tudo de um rádio a outro há
// os backups, que se gravam inteiros e com a pergunta certa.
procedure TJanela.TrocaDeRadio(const Endereco: string; const Entra: TProc);
begin
  if not FNucleo.DeOutro(Endereco) then
    Entra()
  else
    Descarta(
      procedure
      var
        A: TAba;
      begin
        FNucleo.Esvazia;
        for A in [abCanais, abAjustes, abMais] do
          SetLength(FPilhas[A], 1);
        Entra();
      end);
end;

// O firmware do rádio não é um com que o app trabalha: nada do rádio funciona, e o app diz o que fazer. Com o firmware
// mais novo que o app, é o app que se atualiza, pela Play Store. Com o mais velho, o firmware: o celular não o grava, e
// quem grava é o Tempra Link do Windows.
procedure TJanela.Incompativel(Motivo: TIncompativel; const Msg: string);
begin
  FRadio.Desliga;
  MostraConectar;
  FConectar.Avisa(Msg, COR_AMBAR);
  if Motivo = inNova then
    Confirma(Msg + #10#10 + Tr('Atualize o Tempra Link do celular pela Play Store. Abrir a Play Store agora?',
                               'Update Tempra Link on the phone from the Play Store. Open the Play Store now?'),
      procedure
      begin
        AbreEndereco(PAGINA_APP);
      end)
  else
    Confirma(Msg + #10#10 + Tr('O celular não grava firmware. Baixe o firmware TEMPRA mais novo na página de ' +
                               'releases do projeto, no GitHub, e grave-o pelo Tempra Link do Windows, que baixa e ' +
                               'grava sozinho.',
                               'The phone does not write firmware. Download the newest TEMPRA firmware from the ' +
                               'project''s releases page, on GitHub, and write it with Tempra Link for Windows, ' +
                               'which downloads and writes it by itself.') +
             #10#10 + Tr('Abrir a página de releases agora?', 'Open the releases page now?'),
      procedure
      begin
        AbreEndereco(PAGINA_RELEASES);
      end);
end;

// O rádio escolhido respondeu, ao controle remoto, à leitura ou à gravação: ele entra (ou sobe) nos lembrados.
procedure TJanela.LembraRadio;
begin
  if FLembrar.Endereco = '' then
    Exit;
  Lembra(FLembrar.Endereco, FLembrar.Nome);
  FLembrar := Default(TRadioBLE);
  FConectar.MostraRadios;
end;

procedure TJanela.AoEstado(E: TEstadoRadio);
begin
  LembraRadio;
  MarcaChave;
  if (E.RX = 4) and (FUltimoRX >= 0) and (FUltimoRX <> 4) and FAvisa and
     ((FAvisoLado = '') or (FAvisoLado = E.Letra)) then
    Avisa(E);
  FUltimoRX := E.RX;
end;

{ O aviso de recepção: uma notificação quando o rádio começa a receber (no lado escolhido, ou em qualquer), com o
  controle remoto aberto. Com o som, o canal de notificação de importância alta (o som e o aviso no alto da tela); sem,
  o de importância baixa. }

procedure TJanela.Avisa(const E: TEstadoRadio);
var
  N: TNotification;
begin
  if FNotificacoes = nil then
    Exit;
  N := FNotificacoes.CreateNotification;
  try
    N.Name := CANAL_AVISO;
    N.Title := Tr('Rádio recebendo no ', 'Radio receiving on ') + E.Letra;
    N.AlertBody := Tr('Sinal ', 'Signal ') + TextoSinal(E.Sinal);
    N.EnableSound := FAvisoSom;
    if FAvisoSom then
      N.ChannelId := CANAL_AVISO
    else
      N.ChannelId := CANAL_AVISO_MUDO;
    FNotificacoes.PresentNotification(N);
  finally
    N.Free;
  end;
  Anota(Tr('Aviso de recepção: ', 'Receive alert: ') + E.Letra + ', ' + TextoSinal(E.Sinal));
end;

procedure TJanela.CanalDeAviso(const Id, Titulo: string; Importancia: TImportance);
var
  C: TChannel;
begin
  C := FNotificacoes.CreateChannel;
  try
    C.Id := Id;
    C.Title := Titulo;
    C.Importance := Importancia;
    FNotificacoes.CreateOrUpdateChannel(C);
  finally
    C.Free;
  end;
end;

procedure TJanela.AvisoPronto;
begin
  if FNotificacoes = nil then
  begin
    FNotificacoes := TNotificationCenter.Create(Self);
    CanalDeAviso(CANAL_AVISO, Tr('Rádio recebendo', 'Radio receiving'), TImportance.High);
    CanalDeAviso(CANAL_AVISO_MUDO, Tr('Rádio recebendo, sem som', 'Radio receiving, silent'), TImportance.Low);
  end;
  FAvisa := True;
  Atualiza;
end;

procedure TJanela.LigaAviso(Liga: Boolean);
{$IFDEF ANDROID}
var
  P: TArray<string>;
{$ENDIF}
begin
  if not Liga then
  begin
    FAvisa := False;
    Atualiza;
    Exit;
  end;
{$IFDEF ANDROID}
  if TOSVersion.Check(13) then
  begin
    P := ['android.permission.POST_NOTIFICATIONS'];
    PermissionsService.RequestPermissions(P,
      procedure(const Permissoes: TClassicStringDynArray; const Respostas: TClassicPermissionStatusDynArray)
      begin
        if (Length(Respostas) = 1) and (Respostas[0] = TPermissionStatus.Granted) then
          AvisoPronto
        else
          Mostra(Tr('Sem a permissão de notificações o aviso não aparece. Ela se dá em Configurações › Apps › ' +
                    'Tempra Link › Notificações.',
                    'Without the notifications permission the alert does not show. You can give it in Settings › ' +
                    'Apps › Tempra Link › Notifications.'));
      end);
    Exit;
  end;
{$ENDIF}
  AvisoPronto;
end;

// O lado e o som do aviso ficam de uma vez para a outra; o aviso começa desligado (ligá-lo pede a permissão).
procedure TJanela.LeConfig;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create(System.IOUtils.TPath.Combine(PastaDoApp, 'tempralink.ini'), TEncoding.UTF8);
  try
    FAvisoSom := Ini.ReadBool('aviso', 'som', True);
    FAvisoLado := Ini.ReadString('aviso', 'lado', '');
  finally
    Ini.Free;
  end;
end;

procedure TJanela.GuardaConfig;
var
  Ini: TMemIniFile;
begin
  try
    Ini := TMemIniFile.Create(System.IOUtils.TPath.Combine(PastaDoApp, 'tempralink.ini'), TEncoding.UTF8);
    try
      Ini.WriteBool('aviso', 'som', FAvisoSom);
      Ini.WriteString('aviso', 'lado', FAvisoLado);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    on E: Exception do
      Anota(Tr('A configuração não foi guardada: ', 'The settings were not saved: ') + E.Message);
  end;
end;

{ As caixas do sistema. Uma aberta com o app fora da frente (a gravação que terminou com a pessoa noutro app, o anúncio
  abandonado) derrubaria o app: o Android não aceita uma caixa depois do onSaveInstanceState. Ela espera a volta. }

procedure TJanela.NaFrente(const Caixa: TProc);
begin
  if FForaDaFrente then
    FCaixas := FCaixas + [Caixa]
  else
    Caixa();
end;

procedure TJanela.Mostra(const Msg: string; const Depois: TProc);
begin
  NaFrente(
    procedure
    begin
      TDialogService.ShowMessage(Msg,
        procedure(const R: TModalResult)
        begin
          if Assigned(Depois) then
            Depois();
        end);
    end);
end;

procedure TJanela.Confirma(const Msg: string; const Sim, Nao: TProc);
begin
  NaFrente(
    procedure
    begin
      TDialogService.MessageDialog(Msg, TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo],
        TMsgDlgBtn.mbNo, 0,
        procedure(const R: TModalResult)
        begin
          if R = mrYes then
            Sim()
          else if (R = mrNo) and Assigned(Nao) then
            Nao();
        end);
    end);
end;

// A caixa de texto do sistema. A resposta vem pelo evento de método: o Delphi não casa um método anônimo com o array
// aberto do TInputCloseQueryProc.
procedure TJanela.Pergunta(const Titulo, Atual: string; const Aplica: TProc<string>);
begin
  PerguntaVarios(Titulo, [''], [Atual],
    procedure(V: TArray<string>)
    begin
      Aplica(V[0]);
    end);
end;

procedure TJanela.PerguntaVarios(const Titulo: string; const Rotulos, Atuais: TArray<string>;
  const Aplica: TProc<TArray<string>>);
begin
  NaFrente(
    procedure
    begin
      FPerguntaAplica := Aplica;
      TDialogService.InputQuery(Titulo, Rotulos, Atuais, PerguntaFechou);
    end);
end;

procedure TJanela.PerguntaFechou(Sender: TObject; const R: TModalResult; const Valores: array of string);
var
  Aplica: TProc<TArray<string>>;
  V: TArray<string>;
  K: Integer;
begin
  Aplica := FPerguntaAplica;
  FPerguntaAplica := nil;
  if (R <> mrOk) or not Assigned(Aplica) then
    Exit;
  SetLength(V, Length(Valores));
  for K := 0 to High(Valores) do
    V[K] := Valores[K];
  Aplica(V);
end;

// Uma mudança na memória, com o desfazer guardado antes; a que não serve (EConvertError) volta e se explica.
procedure TJanela.Muda(const Mudanca: TProc);
begin
  FNucleo.Memoria.Guarda;
  try
    Mudanca();
  except
    on E: EConvertError do
    begin
      FNucleo.Memoria.Desfaz;
      Mostra(E.Message);
    end;
  end;
  Atualiza;
end;

procedure TJanela.MudaCanais(const Ns: TArray<Integer>; const Mudanca: TProc<PCanal>);
begin
  Muda(
    procedure
    var
      C: TCanal;
      N: Integer;
    begin
      for N in Ns do
      begin
        C := FNucleo.Memoria.Canal(N);
        Mudanca(@C);
        FNucleo.Memoria.PoeCanal(C);
      end;
    end);
end;

function TJanela.AcaoEscolha(V: Integer; const Aplica: TProc<Integer>): TProc;
begin
  Result :=
    procedure
    begin
      Desempilha;
      Aplica(V);
    end;
end;

// A página de escolha: as opções, a de agora marcada; um toque aplica e volta.
procedure TJanela.Escolhe(const Titulo: string; const Opcoes: TArray<string>; Atual: Integer;
  const Aplica: TProc<Integer>);
var
  Linhas: TArray<TLinha>;
  K: Integer;
begin
  SetLength(Linhas, Length(Opcoes));
  for K := 0 to High(Opcoes) do
  begin
    Linhas[K] := Linha(Opcoes[K], '', IfThen(K = Atual, '✓', ''), AcaoEscolha(K, Aplica));
    if K = Atual then
      Linhas[K].Cor := COR_VERDE;
  end;
  Empilha(Titulo,
    function: TArray<TLinha>
    begin
      Result := Linhas;
    end);
end;

{ As páginas }

function TJanela.PaginaVazia: TArray<TLinha>;
begin
  Result := [Secao(Tr('Nada lido ainda', 'Nothing read yet')),
             Linha(Tr('Ler do rádio', 'Read from radio'),
                   Tr('os canais, os bancos e os ajustes, pelo ', 'the channels, the banks and the settings, over ') +
               IfThen(FNucleo.Demonstracao, Tr('rádio simulado', 'the simulated radio'), 'Bluetooth'), '', Ler),
             Linha(Tr('Abrir um backup', 'Open a backup'),
                   Tr('um dos guardados neste celular', 'one of those kept on this phone'), '',
                   procedure
                   begin
                     Empilha('Backups', PaginaBackups);
                   end)];
end;

function TJanela.AcaoCanal(N: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(Format(Tr('Canal %d', 'Channel %d'), [N]),
        function: TArray<TLinha>
        begin
          Result := PaginaCanal(N);
        end);
    end;
end;

{ As vigias em que o banco está ligado, "A B C", ou '' em nenhuma. }
function LigadoEm(M: TMemoriaBJ8300; K: Integer): string;
const
  LETRAS = 'ABC';
var
  V: Integer;
begin
  Result := '';
  for V := 0 to 2 do
    if M.BancoAtivo(K, V) then
      Result := Result + IfThen(Result <> '', ' ', '') + LETRAS[V + 1];
end;

// A linha de baixo do canal: o TX, os tons, a potência e o resto que não é o de sempre.
function DetalheDoCanal(const C: TCanal): string;
begin
  if C.TX = 0 then
    Result := Tr('sem TX', 'no TX')
  else if C.TX = C.RX then
    Result := 'simplex'
  else
    Result := 'TX ' + FrequenciaTexto(C.TX);
  if C.TomTX <> 0 then
    Result := Result + Tr(' · tom ', ' · tone ') + TomTexto(C.TomTX);
  Result := Result + ' · ' + NomeDaPotencia(C.Potencia);
  if C.Estreito then
    Result := Result + Tr(' · estreito', ' · narrow');
  if C.AM then
    Result := Result + ' · AM';
  if C.Bancos <> 0 then
    Result := Result + Tr(' · banco ', ' · bank ') + TextoBancos(C.Bancos);
end;

function TituloDoCanal(const C: TCanal): string;
begin
  Result := Format('%d   %s', [C.Numero, C.Nome]);
end;

// O canal casa com a busca, pelo número, pelo nome, pelas frequências, pelo tom ou pelo banco.
function CasaComBusca(const C: TCanal; const Detalhe, Busca: string): Boolean;
begin
  Result := (Busca = '') or
            (TituloDoCanal(C) + ' ' + FrequenciaTexto(C.RX) + ' ' + Detalhe).ToUpper.Contains(Busca);
end;

{ Os canais salvos (e os números vazios, se pedidos), com a busca em cima. Um toque abre o canal; segurar o dedo nele
  começa a escolha de vários, e daí em diante o toque marca. As linhas do alto têm a mesma altura nos dois casos, para
  a lista não andar debaixo do dedo. }
function TJanela.PaginaCanais: TArray<TLinha>;
var
  M: TMemoriaBJ8300;
  N, K, Ligados, Titulo, Vistos: Integer;
  C: TCanal;
  D, Busca: string;
  L: TLinha;
  Linhas: TList<TLinha>;
begin
  M := FNucleo.Memoria;
  if M.Vazia then
    Exit(PaginaVazia);
  Busca := Buscado;
  SetLength(FNaLista, CANAIS);
  Vistos := 0;
  Linhas := TList<TLinha>.Create;
  try
    if FEscolhendo then
      Linhas.AddRange(LinhasDaEscolha)
    else if Busca = '' then
    begin
      Ligados := 0;
      for K := 0 to BANCOS - 1 do
        if LigadoEm(M, K) <> '' then
          Inc(Ligados);
      Linhas.AddRange([
        Linha(Tr('Novo canal', 'New channel'), Tr('no número que você quiser', 'on the number you want'), '+',
              NovoCanal),
        Linha(Tr('Bancos', 'Banks'), Format(Tr('%d de %d ligados', '%d of %d on'), [Ligados, BANCOS]), '',
          procedure
          begin
            Empilha(Tr('Bancos', 'Banks'), PaginaBancos);
          end),
        Linha(Tr('Rádio AM/FM/SSB', 'AM/FM/SSB radio'),
              Format(Tr('%d de %d memórias salvas', '%d of %d memories saved'),
                     [M.MemoriasRadio, 3 * MEMORIAS_RADIO]), '',
          procedure
          begin
            Empilha(Tr('Rádio AM/FM/SSB', 'AM/FM/SSB radio'), PaginaRadio);
          end),
        Linha(Tr('Ferramentas', 'Tools'), Tr('escolher vários, compactar, números vazios, CSV',
                                             'select several, compact, empty numbers, CSV'), '',
          procedure
          begin
            Empilha(Tr('Ferramentas', 'Tools'), PaginaFerramentas);
          end)]);
    end;
    Titulo := Linhas.Add(Secao(''));
    for N := 1 to CANAIS do
    begin
      C := M.Canal(N);
      if not C.Existe then
      begin
        if FVazios and not FEscolhendo and ((Busca = '') or (Busca = IntToStr(N))) then
        begin
          L := Linha(IntToStr(N), Tr('vazio', 'empty'), '+', AcaoCanalNovo(N));
          L.Cor := COR_TEXTO_FRACO;
          L.CorDireita := COR_TEXTO_FRACO;
          Linhas.Add(L);
        end;
        Continue;
      end;
      D := DetalheDoCanal(C);
      if not CasaComBusca(C, D, Busca) then
        Continue;
      FNaLista[Vistos] := N;
      Inc(Vistos);
      L := Linha(TituloDoCanal(C), D, FrequenciaTexto(C.RX), AcaoCanal(N));
      L.Segura := AcaoEscolher(N);
      if FEscolhendo then
      begin
        L.Acao := L.Segura;
        L.Segura := nil;
        if FEscolhidos[N] then
        begin
          L.Titulo := '✓  ' + L.Titulo;
          L.Cor := COR_VERDE;
        end;
      end;
      Linhas.Add(L);
    end;
    SetLength(FNaLista, Vistos);
    if Busca = '' then
      Linhas[Titulo] := Secao(IfThen(Vistos = 1, Tr('1 canal salvo', '1 saved channel'),
                                       Format(Tr('%d canais salvos', '%d saved channels'), [Vistos])))
    else
      Linhas[Titulo] := Secao(Format(Tr('%d de %d canais', '%d of %d channels'), [Vistos, M.Salvos]));
    Result := Linhas.ToArray;
  finally
    Linhas.Free;
  end;
end;

{ A escolha de vários canais }

function TJanela.Escolhidos: TArray<Integer>;
var
  N: Integer;
begin
  Result := nil;
  for N := 1 to CANAIS do
    if FEscolhidos[N] then
      Result := Result + [N];
end;

procedure TJanela.ParaDeEscolher;
begin
  FEscolhendo := False;
  FillChar(FEscolhidos, SizeOf(FEscolhidos), 0);
end;

function TJanela.AcaoEscolher(N: Integer): TProc;
begin
  Result :=
    procedure
    begin
      if not FEscolhendo then
        Vibra;
      FEscolhendo := True;
      FEscolhidos[N] := not FEscolhidos[N];
      Atualiza;
    end;
end;

function TJanela.LinhasDaEscolha: TArray<TLinha>;

  // a ação com os escolhidos, ou o aviso de que não há nenhum
  function Com(const Acao: TProc<TArray<Integer>>): TProc;
  begin
    Result :=
      procedure
      var
        Ns: TArray<Integer>;
      begin
        Ns := Escolhidos;
        if Ns = nil then
          Mostra(Tr('Toque nos canais da lista para escolher.', 'Tap the channels in the list to select them.'))
        else
          Acao(Ns);
      end;
  end;

var
  Todos: Boolean;
  N: Integer;
begin
  Todos := FNaLista <> nil;
  for N in FNaLista do
    Todos := Todos and ((N = 0) or FEscolhidos[N]);
  Result := [
    Linha(Tr('Editar os escolhidos', 'Edit the selected'),
          Tr('a potência, os tons, os bancos e o resto, em todos de uma vez',
             'power, tones, banks and the rest, in all of them at once'), '', Com(
      procedure(Ns: TArray<Integer>)
      begin
        Empilha(NCanais(Length(Ns)),
          function: TArray<TLinha>
          begin
            Result := CamposDosCanais(Ns);
          end);
      end)),
    Linha(Tr('Copiar', 'Copy'), Tr('para colar em outros números, nas Ferramentas',
                                   'to paste on other numbers, in Tools'), '', Com(
      procedure(Ns: TArray<Integer>)
      var
        K: Integer;
      begin
        SetLength(FCopiados, Length(Ns));
        for K := 0 to High(Ns) do
          FCopiados[K] := FNucleo.Memoria.Canal(Ns[K]);
        ParaDeEscolher;
        Atualiza;
        Mostra(Format(Tr('Copiado: %s. Para colar: Ferramentas › Colar.',
                         'Copied: %s. To paste: Tools › Paste.'), [NCanais(Length(Ns))]));
      end)),
    Linha(Tr('Apagar', 'Delete'), Tr('deixando os números vazios, ou subindo os de baixo',
                                     'leaving the numbers empty, or moving up the ones below'), '', Com(
      procedure(Ns: TArray<Integer>)
      begin
        Escolhe(Tr('Apagar ', 'Delete ') + NCanais(Length(Ns)),
                [Tr('Apagar, e os números ficam vazios', 'Delete, and the numbers stay empty'),
                 Tr('Apagar, e os canais de baixo sobem', 'Delete, and the channels below move up')], -1,
          procedure(V: Integer)
          begin
            TiraCanais(Ns, V = 1);
          end);
      end)),
    Linha(IfThen(Todos, Tr('Desmarcar todos', 'Unselect all'), Tr('Marcar todos', 'Select all')),
          Tr('os que a lista mostra', 'the ones the list shows'), '',
      procedure
      var
        K: Integer;
      begin
        for K in FNaLista do
          FEscolhidos[K] := not Todos;
        Atualiza;
      end)];
  Result[2].Cor := COR_VERMELHO;
end;

// Apaga os canais; com Sobem, os que vêm logo depois de cada um sobem uma posição.
procedure TJanela.TiraCanais(const Ns: TArray<Integer>; Sobem: Boolean);
begin
  Confirma(IfThen(Length(Ns) = 1, Format(Tr('Apagar o canal %d?', 'Delete channel %d?'), [Ns[0]]),
                  Tr('Apagar ', 'Delete ') + NCanais(Length(Ns)) + '?'),
    procedure
    begin
      ParaDeEscolher;
      if (Length(Ns) = 1) and (Length(FPilhas[FAba]) > 1) then
        Desempilha;   // a página dele
      Muda(
        procedure
        var
          K: Integer;
        begin
          // de baixo para cima: tirar um não muda o número dos de cima
          for K := High(Ns) downto 0 do
            if Sobem then
              FNucleo.Memoria.RemoveLinha(Ns[K])
            else
              FNucleo.Memoria.ApagaCanal(Ns[K]);
        end);
    end);
end;

{ Os canais novos }

// O primeiro número vazio de Desde em diante; 0 se não há.
function TJanela.PrimeiroLivre(Desde: Integer): Integer;
begin
  for Result := Desde to CANAIS do
    if not FNucleo.Memoria.Canal(Result).Existe then
      Exit;
  Result := 0;
end;

procedure TJanela.PoeCanalNovo(const Numero, Frequencia: string; Insere: Boolean);
var
  N: Integer;
  F: Cardinal;
  Feito: Boolean;
begin
  if not TryStrToInt(Numero.Trim, N) or (N < 1) or (N > CANAIS) then
  begin
    Mostra(Format(Tr('O número vai de 1 a %d.', 'The number goes from 1 to %d.'), [CANAIS]));
    Exit;
  end;
  if not Insere and FNucleo.Memoria.Canal(N).Existe then
  begin
    Mostra(Format(Tr('O canal %d já existe. Para pôr um novo no lugar dele, descendo os de baixo, abra o canal ' +
                     '%0:d.',
                     'Channel %d already exists. To put a new one in its place, moving the ones below down, open ' +
                     'channel %0:d.'), [N]));
    Exit;
  end;
  if not TextoFrequencia(Frequencia, F) or not FaixaRX(F) then
  begin
    Mostra(Tr('A frequência de RX vai em MHz, de 18 a 1000.', 'The RX frequency goes in MHz, from 18 to 1000.'));
    Exit;
  end;
  Feito := False;
  Muda(
    procedure
    var
      C: TCanal;
    begin
      if Insere then
        FNucleo.Memoria.InsereLinha(N);
      // um canal novo, como o SAVE do rádio o grava: alta, larga, na varredura, sem tom e sem banco
      C := Default(TCanal);
      C.Numero := N;
      C.Varre := True;
      C.RX := F;
      C.TX := F;
      FNucleo.Memoria.PoeCanal(C);
      Feito := True;
    end);
  if Feito and not Insere then
    AcaoCanal(N)();
end;

procedure TJanela.NovoCanal;
var
  N: Integer;
begin
  N := PrimeiroLivre(1);
  if N = 0 then
    Mostra(Format(Tr('Os %d canais estão ocupados.', 'All %d channels are taken.'), [CANAIS]))
  else
    PerguntaVarios(Tr('Canal novo', 'New channel'),
                   [Format(Tr('Número (1 a %d)', 'Number (1 to %d)'), [CANAIS]),
                    Tr('Frequência de RX, em MHz', 'RX frequency, in MHz')], [IntToStr(N), ''],
      procedure(V: TArray<string>)
      begin
        PoeCanalNovo(V[0], V[1], False);
      end);
end;

function TJanela.AcaoCanalNovo(N: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Pergunta(Format(Tr('Canal %d: a frequência de RX, em MHz', 'Channel %d: the RX frequency, in MHz'), [N]), '',
        procedure(V: string)
        begin
          PoeCanalNovo(IntToStr(N), V, False);
        end);
    end;
end;

procedure TJanela.MudaNumero(N: Integer);
begin
  Pergunta(Format(Tr('O número novo do canal %d (1 a %d)', 'The new number of channel %d (1 to %d)'), [N, CANAIS]),
           IntToStr(N),
    procedure(V: string)
    var
      Para, K: Integer;
    begin
      Para := N;
      K := 0;
      Muda(
        procedure
        var
          Novo: Integer;
        begin
          if not TryStrToInt(V.Trim, Novo) then
            raise EConvertError.CreateFmt(Tr('O número vai de 1 a %d.', 'The number goes from 1 to %d.'), [CANAIS]);
          K := FNucleo.Memoria.MoveCanal(N, Novo);
          Para := Novo;
        end);
      if Para = N then
        Exit;
      Desempilha;
      AcaoCanal(Para)();
      if K > 0 then
        Mostra(Format(Tr('O canal %d foi para o %d, e os canais %1:d a %2:d desceram uma posição.',
                         'Channel %d went to %d, and channels %1:d to %2:d moved down one position.'), [N, Para, K]));
    end);
end;

procedure TJanela.Duplica(N: Integer);
var
  Livre: Integer;
begin
  Livre := PrimeiroLivre(N + 1);
  if Livre = 0 then
    Livre := PrimeiroLivre(1);
  if Livre = 0 then
  begin
    Mostra(Format(Tr('Os %d canais estão ocupados.', 'All %d channels are taken.'), [CANAIS]));
    Exit;
  end;
  Muda(
    procedure
    var
      C: TCanal;
    begin
      C := FNucleo.Memoria.Canal(N);
      C.Numero := Livre;
      FNucleo.Memoria.PoeCanal(C);
    end);
  Desempilha;
  AcaoCanal(Livre)();
end;

{ As ferramentas dos canais }

function TJanela.PaginaFerramentas: TArray<TLinha>;
begin
  Result := [
    Linha(Tr('Escolher vários canais', 'Select several channels'),
          Tr('ou segure o dedo num canal da lista', 'or press and hold a channel in the list'), '',
      procedure
      begin
        FEscolhendo := True;
        Desempilha;
      end)];
  if FCopiados <> nil then
    Result := Result +
      [Linha(Tr('Colar', 'Paste'),
             NCanais(Length(FCopiados)) + Tr(', a partir de um número', ', from a number on'), '', ColaCanais)];
  Result := Result + [
    Linha(Tr('Mostrar os números vazios', 'Show the empty numbers'),
          Tr('um toque num deles põe um canal ali', 'a tap on one of them puts a channel there'), SimNao(FVazios),
      procedure
      begin
        FVazios := not FVazios;
        Atualiza;
      end),
    Linha(Tr('Compactar', 'Compact'), Tr('os canais em 1, 2, 3..., sem os números vazios no meio',
                                         'the channels as 1, 2, 3..., without the empty numbers in between'), '',
      procedure
      var
        K: Integer;
      begin
        K := 0;
        Muda(
          procedure
          begin
            K := FNucleo.Memoria.Compacta;
          end);
        if K = 0 then
        begin
          FNucleo.Memoria.Desfaz;
          Atualiza;
          Mostra(Tr('Os canais já estão em sequência.', 'The channels are already in sequence.'));
        end
        else
          Mostra(Format(Tr('Os canais ficaram de 1 a %d: %d mudaram de número.',
                           'The channels now go from 1 to %d: %d changed number.'), [FNucleo.Memoria.Salvos, K]));
      end),
    Secao(Tr('CSV do CHIRP', 'CHIRP CSV')),
    Linha(Tr('Importar', 'Import'), Tr('os canais de um arquivo .csv', 'the channels from a .csv file'), '',
          ImportaCsv),
    Linha(Tr('Salvar', 'Save'), Tr('os canais num arquivo .csv', 'the channels to a .csv file'), '',
      procedure
      begin
        SalvaArquivo('BJ8300-canais.csv', 'text/csv', CsvDosCanais,
          procedure(Erro: string)
          begin
            Mostra(IfThen(Erro = '', Tr('CSV salvo.', 'CSV saved.'),
                          Tr('O CSV não foi salvo: ', 'The CSV was not saved: ') + Erro));
          end);
      end),
    Linha(Tr('Compartilhar', 'Share'), Tr('por mensagem, e-mail ou outro app', 'by message, e-mail or another app'), '',
      procedure
      begin
        Compartilha('BJ8300-canais.csv', 'text/csv', CsvDosCanais);
      end)];
end;

// Os copiados entram um por número, na ordem, a partir do que o usuário disser: os números de onde vieram não importam.
procedure TJanela.ColaCanais;
begin
  Pergunta(Format(Tr('Colar %s a partir de qual número?', 'Paste %s from which number on?'),
                  [NCanais(Length(FCopiados))]), IntToStr(Max(1, PrimeiroLivre(1))),
    procedure(V: string)
    var
      De, Cabem, K, Ocupados: Integer;
      Cola: TProc;
    begin
      if not TryStrToInt(V.Trim, De) or (De < 1) or (De > CANAIS) then
      begin
        Mostra(Format(Tr('O número vai de 1 a %d.', 'The number goes from 1 to %d.'), [CANAIS]));
        Exit;
      end;
      Cabem := Min(Length(FCopiados), CANAIS - De + 1);
      Ocupados := 0;
      for K := 0 to Cabem - 1 do
        if FNucleo.Memoria.Canal(De + K).Existe then
          Inc(Ocupados);
      Cola :=
        procedure
        begin
          Desempilha;
          Muda(
            procedure
            var
              C: TCanal;
              I: Integer;
            begin
              for I := 0 to Cabem - 1 do
              begin
                C := FCopiados[I];
                C.Numero := De + I;
                FNucleo.Memoria.PoeCanal(C);
              end;
            end);
          Mostra(Format(Tr('Colados do %d ao %d.', 'Pasted from %d to %d.'), [De, De + Cabem - 1]));
        end;
      if Ocupados = 0 then
        Cola()
      else
        Confirma(Format(Tr('Do %d ao %d já há %s, que a colagem substitui. Colar mesmo assim?',
                           'From %d to %d there is already %s, which the paste replaces. Paste anyway?'),
                        [De, De + Cabem - 1, NCanais(Ocupados)]), Cola);
    end);
end;

function TJanela.CsvDosCanais: TBytes;
begin
  Result := TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes(CanaisParaCsv(FNucleo.Memoria));
end;

// O texto de um arquivo: pela marca do começo, em UTF-8 ou, se não for, no ANSI das planilhas do Windows.
function TextoDe(const B: TBytes): string;
var
  E: TEncoding;
  K: Integer;
begin
  E := nil;
  K := TEncoding.GetBufferEncoding(B, E, TEncoding.UTF8);
  try
    Result := E.GetString(B, K, Length(B) - K);
  except
    on EEncodingError do
      Result := TEncoding.GetEncoding(1252).GetString(B);
  end;
end;

procedure TJanela.ImportaCsv;
begin
  EscolheArquivo('*/*', 'CSV|*.csv',
    procedure(Endereco, Nome: string)
    var
      Novos: TArray<TCanal>;
      Erros: TArray<string>;
      Msg: string;
      K: Integer;
    begin
      try
        Novos := CsvParaCanais(TextoDe(LeArquivo(Endereco)), FNucleo.Memoria.Canal, Erros);
      except
        on E: Exception do
        begin
          Mostra(Tr('O CSV não abriu: ', 'The CSV did not open: ') + E.Message);
          Exit;
        end;
      end;
      for K := 0 to High(Erros) do
        Anota('CSV: ' + Erros[K]);
      if Novos = nil then
      begin
        Mostra(Tr('Nenhum canal no arquivo ', 'No channel in the file ') + Nome + '.');
        Exit;
      end;
      Msg := Format(Tr('Importar %s? Os que já existem com o mesmo número são substituídos.',
                       'Import %s? The existing ones with the same number are replaced.'), [NCanais(Length(Novos))]);
      if Erros <> nil then
        Msg := Msg + sLineBreak + sLineBreak + IfThen(Length(Erros) = 1,
               Tr('1 linha não serve, e fica de fora:', '1 line does not fit, and stays out:'),
               Format(Tr('%d linhas não servem, e ficam de fora:', '%d lines do not fit, and stay out:'),
                      [Length(Erros)])) +
               sLineBreak + string.Join(sLineBreak, Copy(Erros, 0, 5));
      Confirma(Msg,
        procedure
        begin
          Desempilha;
          Muda(
            procedure
            var
              C: TCanal;
            begin
              for C in Novos do
                FNucleo.Memoria.PoeCanal(C);
            end);
          Mostra(Format(Tr('Importado: %s; falta gravar no rádio.',
                           'Imported: %s; still to write to the radio.'), [NCanais(Length(Novos))]));
        end);
    end);
end;

{ Os campos de um canal, ou de vários de uma vez }

// Um campo com opções: num canal só, o de duas opções troca com o toque; os outros abrem a página de escolha. Com
// vários canais, o valor é o de todos, ou "vários".
function TJanela.CampoDosCanais(const Ns: TArray<Integer>; const Titulo, Detalhe: string; const Opcoes: TArray<string>;
  const Valor: TFunc<TCanal, Integer>; const Poe: TProc<PCanal, Integer>; const Texto: TFunc<TCanal, string>): TLinha;

  function TextoDoCanal(N: Integer): string;
  var
    C: TCanal;
  begin
    C := FNucleo.Memoria.Canal(N);
    if Assigned(Texto) then
      Result := Texto(C)
    else
      Result := Opcoes[Valor(C)];
  end;

var
  Atual, N: Integer;
  S: string;
begin
  Atual := Valor(FNucleo.Memoria.Canal(Ns[0]));
  S := TextoDoCanal(Ns[0]);
  for N in Ns do
    if TextoDoCanal(N) <> S then
    begin
      Atual := -1;
      S := Tr('vários', 'several');
      Break;
    end;
  if (Length(Opcoes) = 2) and (Length(Ns) = 1) then
    Result := Linha(Titulo, IfThen(Detalhe = '', Tr('um toque troca', 'a tap switches'), Detalhe), S,
      procedure
      begin
        MudaCanais(Ns, procedure(P: PCanal) begin Poe(P, 1 - Atual); end);
      end)
  else
    Result := Linha(Titulo, Detalhe, S,
      procedure
      begin
        Escolhe(Titulo, Opcoes, Atual,
          procedure(V: Integer)
          begin
            MudaCanais(Ns, procedure(P: PCanal) begin Poe(P, V); end);
          end);
      end);
end;

function TJanela.CamposDosCanais(const Ns: TArray<Integer>): TArray<TLinha>;
var
  K, N: Integer;
  Tons, Scrambles_, Grupos, Simples: TArray<string>;
  B: string;
begin
  Tons := ListaDeTons;
  SetLength(Scrambles_, Length(SCRAMBLES));
  for K := 0 to High(SCRAMBLES) do
    Scrambles_[K] := TextoScramble(SCRAMBLES[K]);
  SetLength(Grupos, GRUPOS_DTMF);
  for K := 0 to GRUPOS_DTMF - 1 do
    Grupos[K] := IntToStr(K + 1);
  Simples := [SimNao(False), SimNao(True)];
  B := TextoBancos(FNucleo.Memoria.Canal(Ns[0]).Bancos);
  for N in Ns do
    if TextoBancos(FNucleo.Memoria.Canal(N).Bancos) <> B then
      B := Tr('vários', 'several');
  Result := [
    CampoDosCanais(Ns, Tr('Tom de RX', 'RX tone'), Tr('CTCSS ou DCS', 'CTCSS or DCS'), Tons,
      function(C: TCanal): Integer begin Result := IndexStr(TomTexto(C.TomRX), Tons); end,
      procedure(P: PCanal; V: Integer) begin TomDeTexto(Tons[V], P.TomRX); end,
      function(C: TCanal): string begin Result := TomTexto(C.TomRX); end),
    CampoDosCanais(Ns, Tr('Tom de TX', 'TX tone'), Tr('CTCSS ou DCS', 'CTCSS or DCS'), Tons,
      function(C: TCanal): Integer begin Result := IndexStr(TomTexto(C.TomTX), Tons); end,
      procedure(P: PCanal; V: Integer) begin TomDeTexto(Tons[V], P.TomTX); end,
      function(C: TCanal): string begin Result := TomTexto(C.TomTX); end),
    CampoDosCanais(Ns, Tr('Potência', 'Power'), '', [NomeDaPotencia(ptAlta), NomeDaPotencia(ptMedia),
      NomeDaPotencia(ptBaixa)],
      function(C: TCanal): Integer begin Result := Ord(C.Potencia); end,
      procedure(P: PCanal; V: Integer) begin P.Potencia := TPotencia(V); end),
    CampoDosCanais(Ns, Tr('Largura', 'Bandwidth'), '', [Tr('Larga', 'Wide'), Tr('Estreita', 'Narrow')],
      function(C: TCanal): Integer begin Result := Ord(C.Estreito); end,
      procedure(P: PCanal; V: Integer) begin P.Estreito := V = 1; end),
    CampoDosCanais(Ns, Tr('Modulação', 'Modulation'), '', ['FM', 'AM'],
      function(C: TCanal): Integer begin Result := Ord(C.AM); end,
      procedure(P: PCanal; V: Integer) begin P.AM := V = 1; end),
    CampoDosCanais(Ns, Tr('Na varredura', 'In the scan'), '', Simples,
      function(C: TCanal): Integer begin Result := Ord(C.Varre); end,
      procedure(P: PCanal; V: Integer) begin P.Varre := V = 1; end),
    CampoDosCanais(Ns, 'BCL', Tr('não transmite com o canal ocupado', 'does not transmit on a busy channel'), Simples,
      function(C: TCanal): Integer begin Result := Ord(C.BCL); end,
      procedure(P: PCanal; V: Integer) begin P.BCL := V = 1; end),
    CampoDosCanais(Ns, 'Scramble', '', Scrambles_,
      function(C: TCanal): Integer begin Result := IndexStr(TextoScramble(C.Scramble), Scrambles_); end,
      procedure(P: PCanal; V: Integer) begin P.Scramble := SCRAMBLES[V]; end,
      function(C: TCanal): string begin Result := TextoScramble(C.Scramble); end),
    CampoDosCanais(Ns, 'ENCRYPT', '', [TextoEncrypt(0), TextoEncrypt(1), TextoEncrypt(2), TextoEncrypt(3)],
      function(C: TCanal): Integer begin Result := C.Encrypt and 3; end,
      procedure(P: PCanal; V: Integer) begin P.Encrypt := V; end),
    CampoDosCanais(Ns, Tr('Grupo DTMF', 'DTMF group'), '', Grupos,
      function(C: TCanal): Integer begin Result := C.Scode; end,
      procedure(P: PCanal; V: Integer) begin P.Scode := V; end,
      function(C: TCanal): string begin Result := IntToStr(C.Scode + 1); end),
    CampoDosCanais(Ns, 'PTT-ID', '', ['OFF', 'BOT', 'EOT', 'BOTH'],
      function(C: TCanal): Integer begin Result := C.PttId and 3; end,
      procedure(P: PCanal; V: Integer) begin P.PttId := V; end),
    Linha(Tr('Bancos', 'Banks'), Tr('em quais dos 16 entra', 'which of the 16 it goes into'),
          IfThen(B = '', Tr('nenhum', 'none'), B),
      procedure
      begin
        Empilha(Tr('Bancos', 'Banks'),
          function: TArray<TLinha>
          begin
            Result := PaginaBancosDosCanais(Ns);
          end);
      end)];
end;

function TJanela.PaginaCanal(N: Integer): TArray<TLinha>;
var
  C: TCanal;
begin
  C := FNucleo.Memoria.Canal(N);
  if not C.Existe then
  begin
    Result := [Secao(Tr('Canal apagado', 'Channel deleted'))];
    Exit;
  end;
  Result := [
    Linha(Tr('Nome', 'Name'), '', IfThen(C.Nome = '', '—', C.Nome),
      procedure
      begin
        Pergunta(Tr('Nome do canal (até 12)', 'Channel name (up to 12)'), FNucleo.Memoria.Canal(N).Nome,
          procedure(V: string)
          begin
            MudaCanais([N], procedure(P: PCanal) begin P.Nome := NomeValido(UpperCase(V)); end);
          end);
      end),
    Linha(Tr('Frequência de RX', 'RX frequency'), '', FrequenciaTexto(C.RX),
      procedure
      begin
        Pergunta(Tr('RX, em MHz', 'RX, in MHz'), FrequenciaTexto(FNucleo.Memoria.Canal(N).RX),
          procedure(V: string)
          begin
            MudaCanais([N],
              procedure(P: PCanal)
              var
                F: Cardinal;
              begin
                if not TextoFrequencia(V, F) or not FaixaRX(F) then
                  raise EConvertError.Create(Tr('A frequência de RX vai em MHz, de 18 a 1000.',
                                                'The RX frequency goes in MHz, from 18 to 1000.'));
                if P.TX = P.RX then
                  P.TX := F;
                P.RX := F;
              end);
          end);
      end),
    Linha(Tr('Frequência de TX', 'TX frequency'), Tr('vazia: o canal fica sem TX', 'empty: the channel has no TX'),
          IfThen(C.TX = 0, Tr('sem TX', 'no TX'), FrequenciaTexto(C.TX)),
      procedure
      var
        Atual: Cardinal;
      begin
        Atual := FNucleo.Memoria.Canal(N).TX;
        Pergunta(Tr('TX, em MHz (vazia: sem TX)', 'TX, in MHz (empty: no TX)'),
                 IfThen(Atual = 0, '', FrequenciaTexto(Atual)),
          procedure(V: string)
          begin
            MudaCanais([N],
              procedure(P: PCanal)
              var
                F: Cardinal;
              begin
                if (V.Trim = '') or (V.Trim = '-') then
                  P.TX := 0
                else if TextoFrequencia(V, F) and FaixaRX(F) then
                  P.TX := F
                else
                  raise EConvertError.Create(Tr('A frequência de TX vai em MHz, de 18 a 1000; vazia, o canal ' +
                                                'fica sem TX.',
                                                'The TX frequency goes in MHz, from 18 to 1000; empty, the ' +
                                                'channel has no TX.'));
              end);
          end);
      end)] + CamposDosCanais([N]) + [
    Secao(Tr('A ordem', 'The order')),
    Linha(Tr('Mudar o número', 'Change the number'),
          Tr('com ele ocupado, os canais de lá descem uma posição',
             'if it is taken, the channels there move down one position'), IntToStr(N),
      procedure
      begin
        MudaNumero(N);
      end),
    Linha(Tr('Pôr um canal novo aqui', 'Put a new channel here'),
          Tr('este e os logo abaixo descem uma posição', 'this one and the ones right below move down one position'),
      '',
      procedure
      begin
        Pergunta(Format(Tr('Canal novo no %d: a frequência de RX, em MHz',
                           'New channel on %d: the RX frequency, in MHz'), [N]), '',
          procedure(V: string)
          begin
            PoeCanalNovo(IntToStr(N), V, True);
          end);
      end),
    Linha(Tr('Duplicar', 'Duplicate'), Tr('uma cópia no próximo número vazio', 'a copy on the next empty number'), '',
      procedure
      begin
        Duplica(N);
      end),
    Secao(''),
    Linha(Tr('Apagar o canal', 'Delete the channel'), Tr('o número fica vazio', 'the number stays empty'), '',
      procedure
      begin
        TiraCanais([N], False);
      end),
    Linha(Tr('Apagar e subir os de baixo', 'Delete and move up the ones below'),
          Tr('os canais logo abaixo sobem uma posição', 'the channels right below move up one position'), '',
      procedure
      begin
        TiraCanais([N], True);
      end)];
  Result[High(Result)].Cor := COR_VERMELHO;
  Result[High(Result) - 1].Cor := COR_VERMELHO;
end;

{ O rádio de AM, FM e SSB: as 15 memórias de cada modo (o LSB, o USB e o CW usam as do SSB), como os canais: uma
  nova nasce pela frequência no primeiro número livre, e cada uma abre a página dela. }

function TJanela.PaginaRadio: TArray<TLinha>;
var
  M: TMemoriaBJ8300;
  B: TBandaRadio;
  N: Integer;
  R: TMemoriaRadio;
  D: string;
begin
  M := FNucleo.Memoria;
  if M.Vazia then
    Exit(PaginaVazia);
  Result := nil;
  for B := Low(TBandaRadio) to High(TBandaRadio) do
  begin
    Result := Result + [Secao(Format('%s · %s', [BANDAS_RADIO[B], FaixasRadioTexto(B)])),
                        Linha(Format(Tr('Nova memória de %s', 'New %s memory'), [BANDAS_RADIO[B]]),
                              Tr('no número que você quiser', 'on the number you want'), '+',
                          AcaoNovaMemoriaRadio(B))];
    for N := 1 to MEMORIAS_RADIO do
    begin
      R := M.MemoriaRadio(B, N);
      if not R.Existe then
        Continue;
      if B = brSSB then
        D := Format(Tr('largura %s · BFO %d Hz', 'bandwidth %s · BFO %d Hz'), [LARGURAS_SSB[R.Largura], R.Bfo])
      else
        D := '';
      Result := Result + [Linha(Format('%s %.2d   %s', [BANDAS_RADIO[B], N, R.Nome]), D,
                                FrequenciaRadioTexto(B, R.Freq), AcaoMemoriaRadio(B, N))];
    end;
  end;
  if M.MemoriasRadio > 1 then
  begin
    Result := Result + [Secao('')];
    for B := Low(TBandaRadio) to High(TBandaRadio) do
      Result := Result +
        [Linha(Format(Tr('Apagar todas as de %s', 'Delete all the %s ones'), [BANDAS_RADIO[B]]), '', '',
               AcaoApagaBanda(B))];
    for N := High(Result) - Ord(High(TBandaRadio)) to High(Result) do
      Result[N].Cor := COR_VERMELHO;
  end;
end;

function TJanela.AcaoApagaBanda(B: TBandaRadio): TProc;
begin
  Result :=
    procedure
    begin
      Confirma(Format(Tr('Apagar todas as memórias de %s?', 'Delete all the %s memories?'), [BANDAS_RADIO[B]]),
        procedure
        begin
          Muda(
            procedure
            var
              N: Integer;
            begin
              for N := 1 to MEMORIAS_RADIO do
                FNucleo.Memoria.ApagaMemoriaRadio(B, N);
            end);
        end);
    end;
end;

function TJanela.AcaoMemoriaRadio(B: TBandaRadio; N: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(Format('%s %.2d', [BANDAS_RADIO[B], N]),
        function: TArray<TLinha>
        begin
          Result := PaginaMemoriaRadio(B, N);
        end);
    end;
end;

function TJanela.AcaoNovaMemoriaRadio(B: TBandaRadio): TProc;
begin
  Result :=
    procedure
    var
      N: Integer;
    begin
      N := 1;
      while (N <= MEMORIAS_RADIO) and FNucleo.Memoria.MemoriaRadio(B, N).Existe do
        Inc(N);
      if N > MEMORIAS_RADIO then
      begin
        Mostra(Format(Tr('As %d memórias de %s estão ocupadas.', 'All %d %s memories are taken.'),
                      [MEMORIAS_RADIO, BANDAS_RADIO[B]]));
        Exit;
      end;
      PerguntaVarios(Format(Tr('Nova memória de %s', 'New %s memory'), [BANDAS_RADIO[B]]),
                     [Format(Tr('Número (1 a %d)', 'Number (1 to %d)'), [MEMORIAS_RADIO]),
                      Format(Tr('Frequência (%s)', 'Frequency (%s)'), [FaixasRadioTexto(B)])], [IntToStr(N), ''],
        procedure(V: TArray<string>)
        var
          F: Cardinal;
          N: Integer;
        begin
          if not TryStrToInt(V[0].Trim, N) or (N < 1) or (N > MEMORIAS_RADIO) then
          begin
            Mostra(Format(Tr('O número vai de 1 a %d.', 'The number goes from 1 to %d.'), [MEMORIAS_RADIO]));
            Exit;
          end;
          if FNucleo.Memoria.MemoriaRadio(B, N).Existe then
          begin
            Mostra(Format(Tr('A memória %s %.2d já existe.', 'The memory %s %.2d already exists.'),
                          [BANDAS_RADIO[B], N]));
            Exit;
          end;
          if not TextoFrequenciaRadio(B, V[1], F) then
          begin
            Mostra(Format(Tr('A frequência do %s vai de %s.', 'The %s frequency goes from %s.'),
                          [BANDAS_RADIO[B], FaixasRadioTexto(B)]));
            Exit;
          end;
          Muda(
            procedure
            var
              R: TMemoriaRadio;
            begin
              R := Default(TMemoriaRadio);
              R.Banda := B;
              R.Numero := N;
              R.Existe := True;
              R.Freq := F;
              R.Largura := LARGURA_SSB_PADRAO;
              FNucleo.Memoria.PoeMemoriaRadio(R);
            end);
          AcaoMemoriaRadio(B, N)();
        end);
    end;
end;

procedure TJanela.MudaMemoriaRadio(B: TBandaRadio; N: Integer; const Mudanca: TProc<PMemoriaRadio>);
begin
  Muda(
    procedure
    var
      R: TMemoriaRadio;
    begin
      R := FNucleo.Memoria.MemoriaRadio(B, N);
      Mudanca(@R);
      FNucleo.Memoria.PoeMemoriaRadio(R);
    end);
end;

function TJanela.PaginaMemoriaRadio(B: TBandaRadio; N: Integer): TArray<TLinha>;
var
  R: TMemoriaRadio;
begin
  R := FNucleo.Memoria.MemoriaRadio(B, N);
  if not R.Existe then
  begin
    Result := [Secao(Tr('Memória apagada', 'Memory deleted'))];
    Exit;
  end;
  Result := [
    Linha(Tr('Nome', 'Name'), '', IfThen(R.Nome = '', '—', R.Nome),
      procedure
      begin
        Pergunta(Tr('Nome da memória (até 12)', 'Memory name (up to 12)'), FNucleo.Memoria.MemoriaRadio(B, N).Nome,
          procedure(V: string)
          begin
            MudaMemoriaRadio(B, N, procedure(P: PMemoriaRadio) begin P.Nome := NomeValido(UpperCase(V)); end);
          end);
      end),
    Linha(Tr('Frequência', 'Frequency'), FaixasRadioTexto(B), FrequenciaRadioTexto(B, R.Freq),
      procedure
      begin
        Pergunta(Tr('Frequência (', 'Frequency (') + FaixasRadioTexto(B) + ')',
                 FrequenciaRadioTexto(B, FNucleo.Memoria.MemoriaRadio(B, N).Freq),
          procedure(V: string)
          var
            F: Cardinal;
          begin
            if not TextoFrequenciaRadio(B, V, F) then
              Mostra(Format(Tr('A frequência do %s vai de %s.', 'The %s frequency goes from %s.'),
                            [BANDAS_RADIO[B], FaixasRadioTexto(B)]))
            else
              MudaMemoriaRadio(B, N, procedure(P: PMemoriaRadio) begin P.Freq := F; end);
          end);
      end)];
  if B = brSSB then
    Result := Result + [
      Linha(Tr('Largura', 'Bandwidth'), '', LARGURAS_SSB[R.Largura],
        procedure
        begin
          Escolhe(Tr('Largura', 'Bandwidth'), LargurasSsb, FNucleo.Memoria.MemoriaRadio(B, N).Largura,
            procedure(V: Integer)
            begin
              MudaMemoriaRadio(B, N, procedure(P: PMemoriaRadio) begin P.Largura := V; end);
            end);
        end),
      Linha('BFO', Format(Tr('de %d a %d Hz', 'from %d to %d Hz'), [BFO_MIN, BFO_MAX]), Format('%d Hz', [R.Bfo]),
        procedure
        begin
          Pergunta(Format(Tr('BFO em Hz (de %d a %d)', 'BFO in Hz (%d to %d)'), [BFO_MIN, BFO_MAX]),
                   IntToStr(FNucleo.Memoria.MemoriaRadio(B, N).Bfo),
            procedure(V: string)
            var
              X: Integer;
            begin
              if not TryStrToInt(Trim(V).Replace('+', ''), X) or (X < BFO_MIN) or (X > BFO_MAX) then
                Mostra(Format(Tr('O BFO vai de %d a %d Hz.', 'The BFO goes from %d to %d Hz.'), [BFO_MIN, BFO_MAX]))
              else
                MudaMemoriaRadio(B, N, procedure(P: PMemoriaRadio) begin P.Bfo := X; end);
            end);
        end)];
  Result := Result + [
    Secao(''),
    Linha(Tr('Apagar a memória', 'Delete the memory'), '', '',
      procedure
      begin
        Confirma(Format(Tr('Apagar a memória %s %.2d?', 'Delete the memory %s %.2d?'), [BANDAS_RADIO[B], N]),
          procedure
          begin
            Desempilha;
            Muda(procedure begin FNucleo.Memoria.ApagaMemoriaRadio(B, N); end);
          end);
      end)];
  Result[High(Result)].Cor := COR_VERMELHO;
end;

{ Os bancos }

function NomeDoBanco(M: TMemoriaBJ8300; K: Integer): string;
begin
  Result := M.BancoNome(K);
  if Result = '' then
    Result := Format('BANK %.2d', [K + 1]);
end;

function TJanela.AcaoBancoDosCanais(const Ns: TArray<Integer>; K: Integer; Tirar: Boolean): TProc;
begin
  Result :=
    procedure
    begin
      MudaCanais(Ns,
        procedure(P: PCanal)
        begin
          if Tirar then
            P.Bancos := P.Bancos and not (1 shl K)
          else
            P.Bancos := P.Bancos or 1 shl K;
        end);
    end;
end;

function TJanela.PaginaBancosDosCanais(const Ns: TArray<Integer>): TArray<TLinha>;
var
  K, N, Dentro: Integer;
begin
  Result := [Secao(Tr('Toque para pôr ou tirar', 'Tap to put in or take out'))];
  for K := 0 to BANCOS - 1 do
  begin
    Dentro := 0;
    for N in Ns do
      if FNucleo.Memoria.Canal(N).Bancos shr K and 1 <> 0 then
        Inc(Dentro);
    Result := Result + [Linha(Format('%d   %s', [K + 1, NomeDoBanco(FNucleo.Memoria, K)]), '',
                              IfThen(Dentro = Length(Ns), '✓',
                                     IfThen(Dentro = 0, '',
                                            Format(Tr('%d de %d', '%d of %d'), [Dentro, Length(Ns)]))),
                                AcaoBancoDosCanais(Ns, K, Dentro = Length(Ns)))];
  end;
end;

// Todos os canais, com os do banco marcados: um toque põe ou tira.
function TJanela.PaginaCanaisDoBanco(K: Integer): TArray<TLinha>;
var
  N: Integer;
  C: TCanal;
  D, Busca: string;
  Nele: Boolean;
  L: TLinha;
  Linhas: TList<TLinha>;
begin
  Busca := Buscado;
  Linhas := TList<TLinha>.Create;
  try
    Linhas.Add(Secao(NCanais(FNucleo.Memoria.CanaisNoBanco(K)) +
                     Tr(' no banco · toque para pôr ou tirar', ' in the bank · tap to put in or take out')));
    for N := 1 to CANAIS do
    begin
      C := FNucleo.Memoria.Canal(N);
      if not C.Existe then
        Continue;
      D := DetalheDoCanal(C);
      if not CasaComBusca(C, D, Busca) then
        Continue;
      Nele := C.Bancos shr K and 1 <> 0;
      L := Linha(TituloDoCanal(C), FrequenciaTexto(C.RX) + ' · ' + D, IfThen(Nele, '✓', ''),
                 AcaoBancoDosCanais([N], K, Nele));
      if Nele then
        L.Cor := COR_VERDE;
      Linhas.Add(L);
    end;
    Result := Linhas.ToArray;
  finally
    Linhas.Free;
  end;
end;

// O banco K troca de lugar com o vizinho: o nome, os canais e em que vigias está ligado.
procedure TJanela.TrocaBanco(K, Para: Integer);
begin
  Muda(
    procedure
    begin
      FNucleo.Memoria.TrocaBancos(K, Para);
    end);
  Desempilha;
  AcaoBanco(Para)();
  Mostra(Format(Tr('O banco %d passou a ser o %d, e o %1:d o %0:d.', 'Bank %d became %d, and %1:d became %0:d.'),
                [K + 1, Para + 1]));
end;

function TJanela.AcaoBanco(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(Format(Tr('Banco %d', 'Bank %d'), [K + 1]),
        function: TArray<TLinha>
        begin
          Result := PaginaBanco(K);
        end);
    end;
end;

function TJanela.PaginaBanco(K: Integer): TArray<TLinha>;
begin
  Result := [
    Linha(Tr('Nome', 'Name'), Tr('vazio: o de fábrica, BANK nn', 'empty: the stock one, BANK nn'),
          NomeDoBanco(FNucleo.Memoria, K),
      procedure
      begin
        Pergunta(Format(Tr('Nome do banco %d (até %d)', 'Name of bank %d (up to %d)'), [K + 1, BANCO_NOME]),
                 FNucleo.Memoria.BancoNome(K),
          procedure(V: string)
          begin
            Muda(procedure begin FNucleo.Memoria.PoeBancoNome(K, NomeValido(UpperCase(V))); end);
          end);
      end),
    Linha(Tr('Canais nele', 'Channels in it'), Tr('pôr e tirar', 'put in and take out'),
          IntToStr(FNucleo.Memoria.CanaisNoBanco(K)),
      procedure
      begin
        Empilha(NomeDoBanco(FNucleo.Memoria, K),
          function: TArray<TLinha>
          begin
            Result := PaginaCanaisDoBanco(K);
          end, True);
      end),
    // cada vigia tem os seus (V4.4T), como o BANKS > ACTIVE do rádio os liga na que está em evidência
    Linha(Tr('Ligado no A', 'On in A'), Tr('o BANKS > ACTIVE do rádio no A; um toque troca',
                                           'the radio''s BANKS > ACTIVE on A; a tap switches'), SimNao(FNucleo.Memoria.BancoAtivo(K, 0)),
      procedure
      begin
        Muda(procedure begin FNucleo.Memoria.PoeBancoAtivo(K, not FNucleo.Memoria.BancoAtivo(K, 0), 0); end);
      end),
    Linha(Tr('Ligado no B', 'On in B'), Tr('idem, no B', 'the same, on B'), SimNao(FNucleo.Memoria.BancoAtivo(K, 1)),
      procedure
      begin
        Muda(procedure begin FNucleo.Memoria.PoeBancoAtivo(K, not FNucleo.Memoria.BancoAtivo(K, 1), 1); end);
      end),
    Linha(Tr('Ligado na C', 'On in C'), Tr('idem, na C; até a V4.3T valem os do A nas três',
                                           'the same, on C; up to V4.3T the ones of A apply to all three'), SimNao(FNucleo.Memoria.BancoAtivo(K, 2)),
      procedure
      begin
        Muda(procedure begin FNucleo.Memoria.PoeBancoAtivo(K, not FNucleo.Memoria.BancoAtivo(K, 2), 2); end);
      end)];
  if K > 0 then
    Result := Result +
      [Linha(Tr('Subir o banco', 'Move the bank up'),
             Format(Tr('troca de lugar com o %d', 'trades places with %d'), [K]), '▲',
      procedure
      begin
        TrocaBanco(K, K - 1);
      end)];
  if K < BANCOS - 1 then
    Result := Result +
      [Linha(Tr('Descer o banco', 'Move the bank down'),
             Format(Tr('troca de lugar com o %d', 'trades places with %d'), [K + 2]), '▼',
      procedure
      begin
        TrocaBanco(K, K + 1);
      end)];
end;

function TJanela.PaginaBancos: TArray<TLinha>;
var
  K: Integer;
  M: TMemoriaBJ8300;
begin
  M := FNucleo.Memoria;
  Result := nil;
  for K := 0 to BANCOS - 1 do
  begin
    Result := Result +
      [Linha(Format('%d   %s', [K + 1, NomeDoBanco(M, K)]),
             NCanais(M.CanaisNoBanco(K)),
      IfThen(LigadoEm(M, K) <> '', LigadoEm(M, K), Tr('desligado', 'off')), AcaoBanco(K))];
    if LigadoEm(M, K) = '' then
      Result[High(Result)].CorDireita := COR_TEXTO_FRACO;
  end;
  Result := Result + [Secao(''),
    Linha(Tr('Pelas zonas de fábrica', 'From the stock zones'),
          Tr('os canais 1 a 64 no banco 1, 65 a 128 no 2...', 'channels 1 to 64 in bank 1, 65 to 128 in 2...'), '',
      procedure
      begin
        Confirma(Tr('Pôr os canais de cada zona de fábrica no banco do mesmo número?',
                    'Put the channels of each stock zone in the bank with the same number?') + sLineBreak + sLineBreak +
                 Tr('A zona 1 é a dos canais 1 a 64, a 2 a dos canais 65 a 128, e assim até a 15 (897 a 960). ' +
                    'Nenhum canal sai dos bancos em que já está, e Desfazer volta.',
                    'Zone 1 is channels 1 to 64, zone 2 channels 65 to 128, and so on up to zone 15 (897 to ' +
                    '960). No channel leaves the banks it is already in, and Undo brings it back.'),
          procedure
          var
            K: Integer;
          begin
            K := 0;
            Muda(
              procedure
              begin
                K := FNucleo.Memoria.BancosPelasZonas;
              end);
            if K = 0 then
            begin
              FNucleo.Memoria.Desfaz;
              Atualiza;
              Mostra(Tr('Nada mudou: os canais já estão no banco da zona deles.',
                        'Nothing changed: the channels are already in their zone''s bank.'));
            end
            else
              Mostra(Format(Tr('Postos no banco da zona: %s.', 'Put in the bank of the zone: %s.'), [NCanais(K)]));
          end);
      end)];
end;

{ Os ajustes }

function TJanela.AcaoPasta(P: TPasta): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(P.Nome,
        function: TArray<TLinha>
        begin
          Result := PaginaPasta(P);
        end);
    end;
end;

function TJanela.PaginaAjustes: TArray<TLinha>;
var
  P: TPasta;
  L: TLinha;
  Busca: string;
begin
  if FNucleo.Memoria.Vazia then
    Exit(PaginaVazia);
  Busca := Buscado;
  if Busca <> '' then
  begin
    // os ajustes de todas as pastas que casam, cada um com a pasta dele embaixo
    Result := nil;
    for P in FNucleo.Menu.Pastas do
      for L in PaginaPasta(P) do
        if not L.Secao and (P.Nome + ' › ' + L.Titulo).ToUpper.Contains(Busca) then
        begin
          Result := Result + [L];
          Result[High(Result)].Detalhe := P.Nome + IfThen(L.CorDireita = COR_AMBAR, ' · ' + L.Detalhe);
        end;
    Result := [Secao(Format(Tr('%d ajustes', '%d settings'), [Length(Result)]))] + Result;
    Exit;
  end;
  Result := [Secao(Tr('O menu do rádio', 'The radio''s menu'))];
  for P in FNucleo.Menu.Pastas do
    Result := Result + [Linha(P.Nome, Format(Tr('%d itens', '%d items'), [P.Itens.Count]), '', AcaoPasta(P))];
end;

function TJanela.AcaoItem(It: TItem): TProc;
begin
  Result :=
    procedure
    var
      Opcoes: TArray<string>;
      K: Integer;
    begin
      SetLength(Opcoes, Length(It.Valores));
      for K := 0 to High(It.Valores) do
        Opcoes[K] := It.Valores[K].Texto;
      Escolhe(It.Rotulo, Opcoes, FNucleo.Memoria.Valor(It),
        procedure(V: Integer)
        var
          Poe: TProc;
          Pergunta_: string;
        begin
          Poe :=
            procedure
            begin
              Muda(procedure begin FNucleo.Memoria.PoeValor_(It, V); end);
            end;
          Pergunta_ := '';
          if V <> FNucleo.Memoria.Valor(It) then
            Pergunta_ := PerguntaDoItem(It, It.Valores[V].Texto);
          if Pergunta_ = '' then
            Poe()
          else
            Confirma(Pergunta_, Poe);
        end);
    end;
end;

function TJanela.AcaoTexto(const Nome: string; Maximo: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Pergunta(Format(Tr('%s (até %d)', '%s (up to %d)'), [Nome, Maximo]), FNucleo.Memoria.Texto(Nome),
        procedure(V: string)
        begin
          Muda(procedure begin FNucleo.Memoria.PoeTexto(Nome, TextoDoCampo(Nome, V, Maximo)); end);
        end);
    end;
end;

function TJanela.AcaoFrequenciaVfo(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Pergunta(Format(Tr('VFO %s, em MHz', 'VFO %s, in MHz'), [Chr(Ord('A') + K)]),
               FrequenciaTexto(FNucleo.Memoria.Frequencia(K)),
        procedure(V: string)
        begin
          Muda(
            procedure
            var
              F: Cardinal;
            begin
              if not TextoFrequencia(V, F) or not FaixaRX(F) then
                raise EConvertError.Create(Tr('A frequência vai em MHz, de 18 a 1000.',
                                              'The frequency goes in MHz, from 18 to 1000.'));
              FNucleo.Memoria.PoeFrequencia(K, F);
            end);
        end);
    end;
end;

function TJanela.AcaoOffsetVfo(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Pergunta(Format(Tr('Offset do VFO %s, em MHz', 'VFO %s offset, in MHz'), [Chr(Ord('A') + K)]),
               TextoOffsetVfo(FNucleo.Memoria.Offset(K)),
        procedure(V: string)
        begin
          Muda(
            procedure
            var
              F: Cardinal;
            begin
              if not TextoOffset(V, F) then
                raise EConvertError.Create(Tr('O offset vai em MHz, até 999.999, de kHz em kHz.',
                                              'The offset goes in MHz, up to 999.999, in 1 kHz steps.'));
              FNucleo.Memoria.PoeOffset(K, F);
            end);
        end);
    end;
end;

function TJanela.AcaoGrupoDtmf(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Pergunta(Format(Tr('Código do grupo %d (até %d dígitos)', 'Group %d code (up to %d digits)'),
                      [K + 1, DIGITOS_GRUPO]), FNucleo.Memoria.GrupoDtmf(K),
        procedure(V: string)
        begin
          Muda(procedure begin FNucleo.Memoria.PoeGrupoDtmf(K, SoDtmf(V, DIGITOS_GRUPO)); end);
        end);
    end;
end;

function TJanela.PaginaPasta(P: TPasta): TArray<TLinha>;
var
  M: TMemoriaBJ8300;
  It: TItem;
  T: TTextoDesc;
  V, K: Integer;
  L: TLinha;
begin
  M := FNucleo.Memoria;
  Result := nil;
  for It in P.Itens do
  begin
    V := M.Valor(It);
    L := Linha(It.Rotulo, '', It.Valores[V].Texto, AcaoItem(It));
    if V <> M.ValorOriginal(It) then
    begin
      L.CorDireita := COR_AMBAR;   // mudou desde a leitura
      L.Detalhe := Tr('era ', 'it was ') + It.Valores[M.ValorOriginal(It)].Texto;
    end;
    Result := Result + [L];
  end;
  // os campos que o Tempra Link do Windows põe nas mesmas pastas
  for T in FNucleo.Menu.Textos do
    if (P.Nome = 'APRS (SMS)') and (T.Nome <> 'MORSE MESSAGE') or (P.Nome = 'MORSE') and (T.Nome = 'MORSE MESSAGE') then
      Result := Result + [Linha(T.Nome, '', IfThen(M.Texto(T.Nome) = '', '—', M.Texto(T.Nome)),
                                AcaoTexto(T.Nome, T.Maximo))];
  if P.Nome = 'CHANNEL' then
    for K := 0 to 2 do
      Result := Result + [Linha(Format('FREQUENCY (VFO %s)', [Chr(Ord('A') + K)]), '',
                                FrequenciaTexto(M.Frequencia(K)), AcaoFrequenciaVfo(K))];
  if P.Nome = 'REPEATER' then
    for K := 0 to 2 do
      Result := Result + [Linha(Format('OFFSET (VFO %s)', [Chr(Ord('A') + K)]), '', TextoOffsetVfo(M.Offset(K)),
                                AcaoOffsetVfo(K))];
  if P.Nome = 'DTMF' then
    for K := 0 to GRUPOS_DTMF - 1 do
      Result := Result + [Linha(Format(Tr('GROUP %d (código)', 'GROUP %d (code)'), [K + 1]), '',
                                IfThen(M.GrupoDtmf(K) = '', '—', M.GrupoDtmf(K)), AcaoGrupoDtmf(K))];
  if P.Nome = 'TX' then
  begin
    // v192: três melodias e três sons; o item ROGER, acima, escolhe qual o rádio toca
    Result := Result + [Secao(Tr('ROGER: as melodias e os sons', 'ROGER: the melodies and the sounds'))];
    for K := 0 to MELODIAS - 1 do
      Result := Result +
        [Linha(Format('CUSTOM %d', [K + 1]),
               Tr('as notas que o ROGER em CUSTOM toca', 'the notes that ROGER on CUSTOM plays'),
        Format(Tr('%d notas', '%d notes'), [Length(M.Notas(K))]), AcaoMelodia(K))];
    for K := 0 to SONS - 1 do
      Result := Result +
        [Linha(Format('SOUND %d', [K + 1]),
               Tr('até 3 s de um MP3 ou WAV (firmware V4.6T)', 'up to 3 s of an MP3 or WAV (firmware V4.6T)'),
        TextoSomNoRadio(K), AcaoSom(K))];
  end;
end;

function TJanela.AcaoMelodia(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      FMelodia := K;
      Empilha(Format('ROGER CUSTOM %d', [K + 1]), PaginaRoger);
    end;
end;

function TJanela.AcaoSom(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(Format('ROGER SOUND %d', [K + 1]),
        function: TArray<TLinha>
        begin
          Result := PaginaSom(K);
        end);
    end;
end;

// o que está no SOUND do rádio, pela última leitura
function TJanela.TextoSomNoRadio(K: Integer): string;
var
  Nome: string;
  Ms: Integer;
begin
  if (FNucleo.CabecalhosSom = nil) or (FNucleo.CabecalhosSom[K] = nil) then
    Result := '—'
  else if DescreveSom(FNucleo.CabecalhosSom[K], Nome, Ms) then
    Result := Format('%s, %s s', [Nome, FormatFloat('0.0', Ms / 1000)])
  else
    Result := Tr('vazio', 'empty');
end;

// o som do arquivo do SOUND K, do começo escolhido até 3 s, em 8 kHz
procedure TJanela.PreparaSom(K: Integer);
var
  Taxa: Integer;
  A: TArray<Single>;
begin
  FSonsCel[K].Amostras := nil;
  try
    A := AmostrasDoSom(FSonsCel[K].Arquivo, FSonsCel[K].InicioMs, SOM_MAX_MS, Taxa);
    FSonsCel[K].Amostras := SomDe8kHz(A, Taxa);
    if FSonsCel[K].Amostras = nil then
      Mostra(Tr('O trecho escolhido é só silêncio.', 'The chosen part is only silence.'));
  except
    on E: Exception do
      Mostra(Tr('O som não abriu: ', 'The sound did not open: ') + E.Message);
  end;
end;

function TJanela.PaginaSom(K: Integer): TArray<TLinha>;
begin
  Result := [Secao(Tr('No rádio: ', 'On the radio: ') + TextoSomNoRadio(K)),
    Linha(Tr('Escolher um MP3 ou WAV', 'Choose an MP3 or WAV'),
          Format(Tr('até 3 s; toca com o ROGER em SOUND %d', 'up to 3 s; it plays with ROGER on SOUND %d'), [K + 1]),
      FSonsCel[K].Nome,
      procedure
      begin
        EscolheArquivo('audio/*', FILTRO_SOM,
          procedure(Arquivo, Nome: string)
          begin
            FSonsCel[K].Arquivo := Arquivo;
            FSonsCel[K].Nome := Nome;
            FSonsCel[K].InicioMs := 0;
            PreparaSom(K);
            Atualiza;
          end);
      end)];
  if FSonsCel[K].Arquivo <> '' then
    Result := Result +
      [Linha(Tr('Começar em', 'Start at'),
             Tr('segundos desde o começo do arquivo', 'seconds from the start of the file'),
      FormatFloat('0.0', FSonsCel[K].InicioMs / 1000) + ' s',
      procedure
      begin
        Pergunta(Tr('Começar em (s)', 'Start at (s)'), FormatFloat('0.0', FSonsCel[K].InicioMs / 1000),
          procedure(V: string)
          var
            S: Double;
          begin
            if not TryStrToFloat(Trim(V).Replace(',', '.'), S, TFormatSettings.Invariant) or (S < 0) then
            begin
              Mostra(Tr('O começo vai em segundos.', 'The start goes in seconds.'));
              Exit;
            end;
            FSonsCel[K].InicioMs := Round(S * 1000);
            PreparaSom(K);
            Atualiza;
          end);
      end)];
  if FSonsCel[K].Amostras <> nil then
    Result := Result + [
      Linha(Tr('Ouvir no celular', 'Listen on the phone'),
            Format(Tr('%s s, como vai para o rádio', '%s s, as it goes to the radio'),
                   [FormatFloat('0.0', Length(FSonsCel[K].Amostras) / SOM_TAXA)]), '▶',
        procedure
        begin
          TocaWav(WavDoSom(FSonsCel[K].Amostras));
        end),
      Linha(Tr('Gravar no rádio', 'Write to radio'),
            Tr('no lugar do que está no SOUND', 'in place of what is in the SOUND'), '',
        procedure
        begin
          Confirma(Format(Tr('Gravar este som no SOUND %d do rádio? O que está nele hoje é substituído.',
                             'Write this sound to the radio''s SOUND %d? What is in it today is replaced.'), [K + 1]),
            procedure
            var
              R: TBytes;
            begin
              R := RegistroDoSom(FSonsCel[K].Amostras, ChangeFileExt(FSonsCel[K].Nome, ''));
              Tarefa(Format(Tr('Gravando o SOUND %d', 'Writing SOUND %d'), [K + 1]), False,
                procedure(Esperar: TFunc<Boolean>; Progresso: TProc<Integer, Integer>; Fim: TFimTarefa)
                begin
                  FNucleo.GravaSom(K, R, Esperar, Progresso, Fim);
                end);
            end);
        end)];
  Result := Result +
    [Secao(''),
     Linha(Tr('Apagar do rádio', 'Delete from the radio'),
           Tr('o SOUND fica vazio, e com ele no ROGER o rádio não toca nada',
              'the SOUND becomes empty, and with it in ROGER the radio plays nothing'), '',
    procedure
    begin
      Confirma(Format(Tr('Apagar o SOUND %d do rádio?', 'Delete SOUND %d from the radio?'), [K + 1]),
        procedure
        begin
          Tarefa(Format(Tr('Apagando o SOUND %d', 'Deleting SOUND %d'), [K + 1]), False,
            procedure(Esperar: TFunc<Boolean>; Progresso: TProc<Integer, Integer>; Fim: TFimTarefa)
            begin
              FNucleo.GravaSom(K, nil, Esperar, Progresso, Fim);
            end);
        end);
    end)];
  Result[High(Result)].Cor := COR_VERMELHO;
end;

{ O ROGER CUSTOM: até 32 notas, cada uma de 0 (pausa) ou 300 a 3000 Hz e de 10 a 1000 ms, até 3 s ao todo (o
  NotasValidas). Uma mudança que passaria disso não entra, e diz por quê. }

// a nota do Hz, como no piano do Tempra Link do Windows: o lá de 440 Hz é o A4
function NomeDaNota(Hz: Integer): string;
const
  NOMES: array[0..11] of string = ('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B');
var
  N: Integer;
begin
  if Hz <= 0 then
    Exit(Tr('pausa', 'pause'));
  N := Round(69 + 12 * Log2(Hz / 440));
  Result := NOMES[N mod 12] + IntToStr(N div 12 - 1);
end;

function TextoNota(const N: TNota): string;
begin
  if N.Hz = 0 then
    Result := Tr('pausa', 'pause')
  else
    Result := Format('%d Hz  (%s)', [N.Hz, NomeDaNota(N.Hz)]);
end;

procedure TJanela.PoeNotas(const N: TArray<TNota>);
var
  Erro: string;
begin
  if (N <> nil) and not NotasValidas(N, Erro) then
  begin
    Mostra(Erro);
    Exit;
  end;
  Muda(
    procedure
    begin
      FNucleo.Memoria.PoeNotas(N, FMelodia);
    end);
end;

procedure TJanela.Toca(const N: TArray<TNota>);
begin
  if N <> nil then
    TocaWav(SomDasNotas(N, 150));
end;

procedure TJanela.TocaWav(const W: TBytes);
var
  Arq: string;
begin
  try
    Arq := System.IOUtils.TPath.Combine(PastaDoApp, 'roger.wav');
    TFile.WriteAllBytes(Arq, W);
    if FSom = nil then
      FSom := TMediaPlayer.Create(Self);
    FSom.Stop;
    FSom.Clear;
    FSom.FileName := Arq;
    FSom.Play;
  except
    on E: Exception do
      Mostra(Tr('O som não tocou: ', 'The sound did not play: ') + E.Message);
  end;
end;

// a nota K: mudada (Inserir falso) ou uma nova no lugar K (as de lá em diante andam uma casa)
procedure TJanela.PerguntaNota(K: Integer; Inserir: Boolean);
var
  N: TArray<TNota>;
  Hz, Ms: string;
begin
  N := FNucleo.Memoria.Notas(FMelodia);
  if Inserir then
  begin
    Hz := '880';
    Ms := IntToStr(FNotaMs);
  end
  else
  begin
    Hz := IntToStr(N[K].Hz);
    Ms := IntToStr(N[K].Ms);
  end;
  PerguntaVarios(IfThen(Inserir, Format(Tr('Nota nova (a %dª)', 'New note (number %d)'), [K + 1]),
                        Format(Tr('Nota %d', 'Note %d'), [K + 1])),
    [Tr('Hz (0 = pausa, ou de 300 a 3000)', 'Hz (0 = pause, or 300 to 3000)'),
     Tr('ms (de 10 a 1000)', 'ms (10 to 1000)')], [Hz, Ms],
    procedure(V: TArray<string>)
    var
      Nova: TNota;
      H, D: Integer;
      M: TArray<TNota>;
    begin
      if not TryStrToInt(Trim(V[0]), H) or not TryStrToInt(Trim(V[1]), D) or (H < 0) or (H > 65535) or (D < 0) or
         (D > 65535) then
      begin
        Mostra(Tr('O Hz e os ms vão em números inteiros.', 'The Hz and the ms go in whole numbers.'));
        Exit;
      end;
      Nova.Hz := H;
      Nova.Ms := D;
      FNotaMs := D;
      M := Copy(FNucleo.Memoria.Notas(FMelodia));
      if Inserir then
        Insert(Nova, M, K)
      else
        M[K] := Nova;
      PoeNotas(M);
    end);
end;

function TJanela.AcaoNota(K: Integer): TProc;
begin
  Result :=
    procedure
    begin
      Empilha(Format(Tr('Nota %d', 'Note %d'), [K + 1]),
        function: TArray<TLinha>
        begin
          Result := PaginaNota(K);
        end);
    end;
end;

function TJanela.PaginaNota(K: Integer): TArray<TLinha>;
var
  N: TArray<TNota>;
begin
  N := FNucleo.Memoria.Notas(FMelodia);
  if K > High(N) then
  begin
    Result := [Secao(Tr('Nota apagada', 'Note deleted'))];
    Exit;
  end;
  Result := [
    Linha(Tr('Mudar', 'Change'), Format('%s, %d ms', [TextoNota(N[K]), N[K].Ms]), '',
      procedure
      begin
        PerguntaNota(K, False);
      end),
    Linha(Tr('Ouvir esta', 'Listen to this one'), '', '▶',
      procedure
      begin
        Toca([FNucleo.Memoria.Notas(FMelodia)[K]]);
      end),
    Linha(Tr('Ouvir daqui em diante', 'Listen from here on'), '', '▶',
      procedure
      begin
        Toca(Copy(FNucleo.Memoria.Notas(FMelodia), K, MaxInt));
      end),
    Linha(Tr('Pôr uma antes desta', 'Put one before this'), '', '',
      procedure
      begin
        PerguntaNota(K, True);
      end),
    Linha(Tr('Pôr uma depois desta', 'Put one after this'), '', '',
      procedure
      begin
        PerguntaNota(K + 1, True);
      end),
    Linha(Tr('Pôr uma pausa depois desta', 'Put a pause after this'), Tr('de 50 ms', '50 ms long'), '',
      procedure
      var
        M: TArray<TNota>;
        Pausa: TNota;
      begin
        Pausa.Hz := 0;
        Pausa.Ms := 50;
        M := Copy(FNucleo.Memoria.Notas(FMelodia));
        Insert(Pausa, M, K + 1);
        PoeNotas(M);
      end),
    Linha(Tr('Apagar esta nota', 'Delete this note'), '', '',
      procedure
      var
        M: TArray<TNota>;
      begin
        M := Copy(FNucleo.Memoria.Notas(FMelodia));
        Delete(M, K, 1);
        Desempilha;
        PoeNotas(M);
      end)];
  Result[High(Result)].Cor := COR_VERMELHO;
  if K > 0 then
    Insert(Linha(Tr('Passar para antes', 'Move earlier'),
                 Tr('troca com a nota de cima', 'trades with the note above'), '▲',
      procedure
      begin
        MoveNota(K, K - 1);
      end), Result, High(Result));
  if K < High(N) then
    Insert(Linha(Tr('Passar para depois', 'Move later'),
                 Tr('troca com a nota de baixo', 'trades with the note below'), '▼',
      procedure
      begin
        MoveNota(K, K + 1);
      end), Result, High(Result));
end;

procedure TJanela.MoveNota(K, Para: Integer);
var
  M: TArray<TNota>;
  N: TNota;
begin
  M := Copy(FNucleo.Memoria.Notas(FMelodia));
  N := M[K];
  M[K] := M[Para];
  M[Para] := N;
  Desempilha;
  PoeNotas(M);
  AcaoNota(Para)();
end;

{ A melodia de um arquivo, do começo e com a duração pedidos: o MIDI pelas notas, o resto pelo som (uma aproximação, que
  se ouve no celular e se ajusta à mão). }
procedure TJanela.ImportaMelodia;
begin
  EscolheArquivo('audio/*', FILTRO_SOM,
    procedure(Endereco, Nome: string)
    begin
      PerguntaVarios(Nome,
                     [Tr('Começar em (s)', 'Start at (s)'),
                      Format(Tr('Duração (s, até %d)', 'Length (s, up to %d)'), [ROGER_TOTAL_MS div 1000])],
        ['0', IntToStr(ROGER_TOTAL_MS div 1000)],
        procedure(V: TArray<string>)
        var
          Inicio, Duracao: Double;
          D: TBytes;
          N: TArray<TNota>;
          Taxa, Ms: Integer;
        begin
          if not TryStrToFloat(V[0].Trim.Replace(',', '.'), Inicio, TFormatSettings.Invariant) or (Inicio < 0) or
             not TryStrToFloat(V[1].Trim.Replace(',', '.'), Duracao, TFormatSettings.Invariant) or (Duracao < 0.1) or
             (Duracao > ROGER_TOTAL_MS / 1000) then
          begin
            Mostra(Format(Tr('O começo vai em segundos, e a duração de 0,1 a %d s.',
                             'The start goes in seconds, and the length from 0.1 to %d s.'), [ROGER_TOTAL_MS div 1000]));
            Exit;
          end;
          Ms := Round(Duracao * 100) * 10;
          try
            D := LeArquivo(Endereco);
            if (Length(D) > 4) and CompareMem(@D[0], PAnsiChar('MThd'), 4) then
              N := NotasDoMidi(D, Round(Inicio * 1000), Ms)
            else
              // mais 3 s depois do pedido: o silêncio do começo não conta (como o NotasDoArquivo do PC)
              N := NotasDoSom(AmostrasDoSom(Endereco, Round(Inicio * 1000), Ms + 3000, Taxa), Taxa, Ms);
          except
            on E: Exception do
            begin
              Mostra(Nome + ': ' + E.Message);
              Exit;
            end;
          end;
          if N = nil then
            Mostra(Tr('Nenhuma nota nesse trecho.', 'No note in that part.'))
          else
            PoeNotas(N);
        end);
    end);
end;

function TJanela.PaginaRoger: TArray<TLinha>;
var
  N: TArray<TNota>;
  K, Total: Integer;
  Erro: string;
begin
  N := FNucleo.Memoria.Notas(FMelodia);
  Total := 0;
  for K := 0 to High(N) do
    Inc(Total, N[K].Ms);
  if N = nil then
    Result := [Secao(Format(Tr('Nenhuma nota: o CUSTOM %d fica calado', 'No notes: CUSTOM %d stays silent'),
                            [FMelodia + 1]))]
  else if NotasValidas(N, Erro) then
    Result := [Secao(Format(Tr('%d de %d notas · %s s de %d s', '%d of %d notes · %s s of %d s'),
                            [Length(N), ROGER_NOTAS, FormatFloat('0.00', Total / 1000), ROGER_TOTAL_MS div 1000]))]
  else
    Result := [Secao(Erro)];
  if N <> nil then
    Result := Result +
      [Linha(Tr('Ouvir no celular', 'Listen on the phone'),
             Tr('como o rádio toca: um tom puro por vez', 'as the radio plays it: one pure tone at a time'), '▶',
      procedure
      begin
        Toca(FNucleo.Memoria.Notas(FMelodia));
      end)];
  Result := Result + [Linha(Tr('Acrescentar uma nota', 'Add a note'), Tr('no fim', 'at the end'), '+',
    procedure
    begin
      PerguntaNota(Length(FNucleo.Memoria.Notas(FMelodia)), True);
    end),
    Linha(Tr('Modelos', 'Presets'), Tr('uma melodia pronta, no lugar desta', 'a ready melody, in place of this one'),
          '',
    procedure
    begin
      Escolhe(Tr('Modelos', 'Presets'), NomesDosModelos, -1,
        procedure(V: Integer)
        begin
          PoeNotas(NotasDoModelo(V));
        end);
    end),
    Linha(Tr('Importar de um MIDI ou som', 'Import from a MIDI or sound'),
          Tr('as notas de um arquivo, no lugar desta melodia', 'the notes of a file, in place of this melody'), '',
      ImportaMelodia)];
  if N <> nil then
  begin
    Result := Result + [Secao(Tr('As notas, na ordem', 'The notes, in order'))];
    for K := 0 to High(N) do
      Result := Result + [Linha(Format('%d   %s', [K + 1, TextoNota(N[K])]), '', Format('%d ms', [N[K].Ms]),
                                AcaoNota(K))];
    Result := Result +
      [Secao(''), Linha(Tr('Apagar todas', 'Delete all'), Tr('o CUSTOM fica calado', 'CUSTOM stays silent'), '',
      procedure
      begin
        Confirma(Tr('Apagar todas as notas do ROGER CUSTOM?', 'Delete all the ROGER CUSTOM notes?'),
          procedure
          begin
            PoeNotas(nil);
          end);
      end)];
    Result[High(Result)].Cor := COR_VERMELHO;
  end;
end;

{ Mais }

function NomeParaFora: string;
begin
  Result := 'BJ8300-' + FormatDateTime('yyyymmdd-hhnnss', Now) + EXTENSAO;
end;

// O que tira os anúncios: 24 h por vídeo (a unit Anuncios).
function TJanela.LinhasDosAnuncios: TArray<TLinha>;
var
  Detalhe: string;
begin
  Detalhe := Tr('assistindo a um vídeo', 'by watching a video');
  if FAnuncios.CarregandoVideo then
    Detalhe := Tr('carregando o vídeo...', 'loading the video...')
  else if FAnuncios.SemAnunciosAte <> 0 then
    Detalhe := Tr('sem anúncios até ', 'no ads until ') + FormatDateTime('dd/mm hh:nn', FAnuncios.SemAnunciosAte) +
      Tr('; outro vídeo soma mais 24 horas', '; another video adds 24 more hours');
  Result := [Linha(Tr('24 horas sem anúncios', '24 hours with no ads'), Detalhe, '', FAnuncios.VeVideo)];
  if FAnuncios.PrivacidadeNecessaria then
    Result := Result + [Linha(Tr('Privacidade dos anúncios', 'Ad privacy'),
                              Tr('rever o consentimento', 'review your consent'), '', FAnuncios.MostraPrivacidade)];
end;

function TJanela.PaginaMais: TArray<TLinha>;
var
  M: TMemoriaBJ8300;
  Lado: string;
  L: TLinha;
  Novo: Boolean;
begin
  M := FNucleo.Memoria;
  Result := [Secao(Tr('O rádio', 'The radio')),
             Linha(Tr('Ler do rádio', 'Read from radio'),
                   IfThen(M.Vazia,
                          Tr('os canais, os bancos e os ajustes', 'the channels, the banks and the settings'),
               FNucleo.Origem), '', Ler)];
{$IFDEF ANDROID}
  if not FNucleo.Demonstracao then
{$ENDIF}
    Result := Result + [Linha(Tr('Manipulador de Morse', 'Morse keyer'),
                              Tr('duas palhetas na tela, por Bluetooth', 'two paddles on the screen, over Bluetooth'), '',
                              OpenKeyer)];
  if not M.Vazia then
  begin
    if M.DoArquivo then
      L := Linha(Tr('Gravar no rádio', 'Write to radio'), Tr('restaura o backup aberto', 'restores the open backup'),
                 '', Gravar)
    else
      L := Linha(Tr('Gravar no rádio', 'Write to radio'),
                 IfThen(M.Mudou, Tr('as mudanças desta memória', 'the changes in this memory'),
                        Tr('nada mudou desde a leitura', 'nothing changed since it was read')), '', Gravar);
    if M.PodeGravar then
      L.Cor := COR_AMBAR;
    Result := Result + [L];
    if M.PodeDesfazer then
      Result := Result + [Linha(Tr('Desfazer a última mudança', 'Undo the last change'), '', '',
        procedure
        begin
          FNucleo.Memoria.Desfaz;
          Atualiza;
        end)];
  end;

  Result := Result + [Secao('Backups')];
  if not M.Vazia then
    Result := Result + [
      Linha(Tr('Guardar um backup agora', 'Keep a backup now'),
            Tr('neste celular, com o nome que você der', 'on this phone, with the name you give it'), '',
        procedure
        begin
          Pergunta(Tr('Nome do backup', 'Backup name'),
                   Tr('Rádio ', 'Radio ') + FormatDateTime('dd-mm-yyyy hh"h"nn', Now),
            procedure(V: string)
            begin
              try
                Mostra(Tr('Backup guardado: ', 'Backup kept: ') +
                       System.IOUtils.TPath.GetFileNameWithoutExtension(FNucleo.GuardaBackup(V)));
              except
                on E: Exception do
                  Mostra(Tr('O backup não foi guardado: ', 'The backup was not kept: ') + E.Message);
              end;
              Atualiza;
            end);
        end),
      Linha(Tr('Salvar em um arquivo', 'Save to a file'),
            Tr('nos Documentos, no Drive ou onde você quiser', 'in Documents, on Drive or wherever you want'), '',
        procedure
        begin
          SalvaArquivo(NomeParaFora, 'application/octet-stream', FNucleo.BackupDeAgora,
            procedure(Erro: string)
            begin
              Mostra(IfThen(Erro = '', Tr('Backup salvo.', 'Backup saved.'),
                            Tr('O backup não foi salvo: ', 'The backup was not saved: ') + Erro));
            end);
        end),
      Linha(Tr('Compartilhar', 'Share'), Tr('a memória de agora, para outro celular ou para o PC',
                                            'the memory as it is now, to another phone or to the PC'), '',
        procedure
        begin
          Compartilha(NomeParaFora, 'application/octet-stream', FNucleo.BackupDeAgora);
        end)];
  Result := Result +
    [Linha(Tr('Abrir um backup', 'Open a backup'),
           IfThen(Length(FNucleo.Backups) = 1, Tr('1 guardado neste celular', '1 kept on this phone'),
                  Format(Tr('%d guardados neste celular', '%d kept on this phone'), [Length(FNucleo.Backups)])), '',
    procedure
    begin
      Empilha('Backups', PaginaBackups);
    end)];

  Result := Result + [Secao(Tr('Tela', 'Screen')),
    Linha(Tr('Logo de abertura', 'Boot logo'),
          Tr('a imagem que aparece quando o rádio liga', 'the picture shown when the radio turns on'), '',
      procedure
      begin
        Empilha(Tr('Logo de abertura', 'Boot logo'), PaginaLogo);
      end)];

  Result := Result + [Secao(Tr('Aviso de recepção', 'Receive alert'))];
  L := Linha(Tr('Avisar quando o rádio receber', 'Alert when the radio receives'),
             Tr('com o controle remoto aberto', 'with the remote control open'),
    IfThen(FAvisa, Tr('Ligado', 'On'), Tr('Desligado', 'Off')),
    procedure
    begin
      LigaAviso(not FAvisa);
    end);
  if not FAvisa then
    L.CorDireita := COR_TEXTO_FRACO;
  if FAvisoLado = '' then
    Lado := Tr('qualquer', 'any')
  else
    Lado := FAvisoLado;
  Result := Result + [L,
    Linha(Tr('Lado', 'Side'), Tr('de quem receber', 'the one receiving'), Lado,
      procedure
      begin
        Escolhe(Tr('Avisar do lado', 'Alert for the side'), [Tr('Qualquer', 'Any'), 'A', 'B', 'C'],
                Max(0, Pos(FAvisoLado, 'ABC')),
          procedure(V: Integer)
          begin
            if V = 0 then
              FAvisoLado := ''
            else
              FAvisoLado := Chr(Ord('A') + V - 1);
            GuardaConfig;
            Atualiza;
          end);
      end),
    Linha(Tr('Som do aviso', 'Alert sound'), Tr('um toque troca', 'a tap switches'),
          IfThen(FAvisoSom, Tr('Ligado', 'On'), Tr('Desligado', 'Off')),
      procedure
      begin
        FAvisoSom := not FAvisoSom;
        GuardaConfig;
        Atualiza;
      end)];

  Result := Result + [Secao(Tr('Ligação', 'Connection')),
    Linha(Tr('Trocar de rádio', 'Change radio'), FNucleo.Nome, '', MostraConectar),
    Linha(Tr('Registro', 'Log'), Tr('o que aconteceu na ligação com o rádio',
                                    'what happened on the connection with the radio'), '',
      procedure
      begin
        Empilha(Tr('Registro', 'Log'), PaginaRegistro);
      end),
    Secao(Tr('Anúncios', 'Ads'))] + LinhasDosAnuncios + [
    Secao(Tr('Sobre', 'About')),
    Linha('Tempra Link', Tr('versão ', 'version ') + VERSAO_APP +
          IfThen(FNucleo.Versao = '', '', Tr(' · firmware do rádio ', ' · radio firmware ') + FNucleo.Versao)),
    Linha(Tr('Serve a três rádios', 'Works with three radios'), string.Join(' · ', RADIOS))];
  if FProcura.MaisNovo.Versao = '' then
    L := Linha(Tr('Procurar firmware novo', 'Look for new firmware'),
               Tr('no GitHub, pela internet', 'on GitHub, over the internet'), '', ProcuraFirmware)
  else
  begin
    Novo := (FNucleo.Versao <> '') and (ComparaVersoes(FProcura.MaisNovo.Versao, FNucleo.Versao) > 0);
    L := Linha(IfThen(Novo, Tr('Há um firmware novo para o rádio', 'There is a new firmware for the radio'),
                      Tr('Firmware mais novo', 'Newest firmware')),
      Tr('grava-se pelo Tempra Link do Windows', 'written with Tempra Link for Windows'), 'V' +
      FProcura.MaisNovo.Versao,
      procedure
      begin
        AbreEndereco(PAGINA_RELEASES);
      end);
    if Novo then
      L.Cor := COR_AMBAR;
  end;
  Result := Result + [L,
    Linha(Tr('Política de privacidade', 'Privacy policy'), Tr('abre no navegador', 'opens in the browser'), '',
      procedure
      begin
        AbreEndereco(PAGINA_PRIVACIDADE);
      end)];
end;

// Os releases do GitHub, em segundo plano; sem internet, fica como está.
procedure TJanela.ProcuraFirmware;
begin
  FProcurou := True;
  TThread.CreateAnonymousThread(
    procedure
    var
      P: TProcura;
      Erro: string;
    begin
      Erro := ProcuraReleases(REPOSITORIO, FAIXA, PREFIXO_FIRMWARE, '.anc', PREFIXO_PROGRAMA, P);
      TThread.Queue(nil,
        procedure
        begin
          if Erro <> '' then
            Anota('GitHub: ' + Erro)
          else
            FProcura := P;
          if FNoApp and (FAba = abMais) and (Length(FPilhas[abMais]) = 1) then
            Atualiza;
        end);
    end).Start;
end;

{ O logo de abertura }

procedure TJanela.PoeLogo(const Logo: TBytes);
begin
  FreeAndNil(FLogoFigura);
  FLogo := Logo;
  FLogoFigura := LogoParaBitmap(Logo);
end;

// Da imagem escolhida, com o enquadramento e o giro de agora.
procedure TJanela.RefazLogo;
begin
  try
    PoeLogo(ImagemParaLogo(FLogoImagem, FLogoInteira, FLogoGiro));
  except
    on E: Exception do
    begin
      FLogoImagem := nil;
      FLogoNome := '';
      Mostra(E.Message);
    end;
  end;
  Atualiza;
end;

function TJanela.PaginaLogo: TArray<TLinha>;
begin
  Result := nil;
  if FLogo <> nil then
    Result := [LinhaComFigura(FLogoFigura)];
  Result := Result + [
    Linha(Tr('Escolher uma imagem', 'Choose a picture'),
          Tr('PNG ou JPG; vai em 160 x 138', 'PNG or JPG; it goes in at 160 x 138'), FLogoNome,
      procedure
      begin
        EscolheArquivo('image/*', 'PNG, JPG, BMP|*.png;*.jpg;*.jpeg;*.bmp',
          procedure(Endereco, Nome: string)
          begin
            try
              FLogoImagem := LeArquivo(Endereco);
            except
              on E: Exception do
              begin
                Mostra(E.Message);
                Exit;
              end;
            end;
            FLogoNome := Nome;
            FLogoGiro := 0;
            RefazLogo;
          end);
      end)];
  if FLogoImagem <> nil then
    Result := Result + [
      Linha(Tr('Enquadramento', 'Framing'), Tr('um toque troca', 'a tap switches'),
            IfThen(FLogoInteira, Tr('Inteira, com faixas', 'Whole, with bars'),
                   Tr('Preenche a tela', 'Fills the screen')),
        procedure
        begin
          FLogoInteira := not FLogoInteira;
          RefazLogo;
        end),
      Linha(Tr('Girar', 'Rotate'), Tr('um quarto de volta para a direita', 'a quarter turn to the right'), '↻',
        procedure
        begin
          FLogoGiro := (FLogoGiro + 1) and 3;
          RefazLogo;
        end)];
  Result := Result + [
    Linha(Tr('Ler do rádio', 'Read from radio'), Tr('o logo que está nele', 'the logo that is on it'), '',
      procedure
      begin
        Tarefa(Tr('Lendo o logo', 'Reading the logo'), False,
          procedure(Esperar: TFunc<Boolean>; Progresso: TProc<Integer, Integer>; Fim: TFimTarefa)
          begin
            FNucleo.LeLogo(
              procedure(L: TBytes)
              begin
                FLogoImagem := nil;
                FLogoNome := '';
                PoeLogo(L);
              end, Esperar, Progresso, Fim);
          end);
      end)];
  if FLogo <> nil then
  begin
    Result := Result + [
      Linha(Tr('Gravar no rádio', 'Write to radio'),
            Tr('no lugar do logo que está nele (firmware V4.6T ou mais novo)',
               'in place of the logo that is on it (firmware V4.6T or newer)'), '',
        procedure
        begin
          Confirma(Tr('Gravar este logo no rádio?', 'Write this logo to the radio?') + sLineBreak + sLineBreak +
                   Tr('O que está nele hoje é substituído. Para guardar uma cópia, responda Não e use antes Ler do ' +
                      'rádio e Salvar como PNG.',
            'The one on it today is replaced. To keep a copy, answer No and use Read from radio and Save as PNG ' +
            'first.'),
            procedure
            begin
              Tarefa(Tr('Gravando o logo', 'Writing the logo'), False,
                procedure(Esperar: TFunc<Boolean>; Progresso: TProc<Integer, Integer>; Fim: TFimTarefa)
                begin
                  FNucleo.GravaLogo(FLogo, Esperar, Progresso, Fim);
                end);
            end);
        end),
      Linha(Tr('Salvar como PNG', 'Save as PNG'), '', '',
        procedure
        begin
          SalvaArquivo('BJ8300-logo.png', 'image/png', LogoParaPng(FLogo),
            procedure(Erro: string)
            begin
              Mostra(IfThen(Erro = '', Tr('Imagem salva.', 'Picture saved.'),
                            Tr('A imagem não foi salva: ', 'The picture was not saved: ') + Erro));
            end);
        end)];
    Result[High(Result) - 1].Cor := COR_AMBAR;
  end;
end;

// Abre um backup no lugar da memória de agora, depois de perguntar pelas mudanças que se perderiam.
procedure TJanela.AbreBackup(const Abre: TProc);
begin
  Descarta(
    procedure
    begin
      try
        Abre();
      except
        on E: Exception do
        begin
          Mostra(Tr('O backup não abriu: ', 'The backup did not open: ') + E.Message);
          Exit;
        end;
      end;
      SetLength(FPilhas[abCanais], 1);
      SetLength(FPilhas[abAjustes], 1);
      SetLength(FPilhas[abMais], 1);
      VaiAba(abCanais);
      Mostra(Format(Tr('Backup aberto, com %s. Gravar no rádio põe o que ele tem no rádio.',
                       'Backup open, with %s. Write to radio puts what it has on the radio.'),
                    [NCanais(FNucleo.Memoria.Salvos)]));
    end);
end;

function TJanela.AcaoBackup(const Arquivo: string): TProc;
begin
  Result :=
    procedure
    begin
      Empilha('Backup',
        function: TArray<TLinha>
        begin
          Result := PaginaBackup(Arquivo);
        end);
    end;
end;

// O nome de um backup na lista: a data, no que a leitura guarda, ou o que o usuário deu.
function TituloDoBackup(const Arquivo: string): string;
var
  Quando: TDateTime;
begin
  Result := System.IOUtils.TPath.GetFileNameWithoutExtension(Arquivo);
  if DataDoBackup(Result, Quando) then
    Result := FormatDateTime('dd/mm/yyyy hh:nn', Quando);
end;

function TJanela.PaginaBackup(const Arquivo: string): TArray<TLinha>;
begin
  if not TFile.Exists(Arquivo) then
  begin
    Result := [Secao(Tr('Backup apagado', 'Backup deleted'))];
    Exit;
  end;
  Result := [
    Secao(TituloDoBackup(Arquivo)),
    Linha(Tr('Abrir', 'Open'), Tr('os canais e os ajustes dele, para ver, mudar ou gravar no rádio',
                                  'its channels and settings, to see, change or write to the radio'), '',
      procedure
      begin
        AbreBackup(
          procedure
          begin
            FNucleo.AbreBackup(Arquivo);
          end);
      end),
    Linha(Tr('Salvar em um arquivo', 'Save to a file'),
          Tr('nos Documentos, no Drive ou onde você quiser', 'in Documents, on Drive or wherever you want'), '',
      procedure
      begin
        SalvaArquivo(ExtractFileName(Arquivo), 'application/octet-stream', TFile.ReadAllBytes(Arquivo),
          procedure(Erro: string)
          begin
            Mostra(IfThen(Erro = '', Tr('Backup salvo.', 'Backup saved.'),
                          Tr('O backup não foi salvo: ', 'The backup was not saved: ') + Erro));
          end);
      end),
    Linha(Tr('Compartilhar', 'Share'), Tr('para outro celular ou para o PC', 'to another phone or to the PC'), '',
      procedure
      begin
        Compartilha(ExtractFileName(Arquivo), 'application/octet-stream', TFile.ReadAllBytes(Arquivo));
      end),
    Linha(Tr('Apagar', 'Delete'), '', '',
      procedure
      begin
        Confirma(Tr('Apagar este backup do celular?', 'Delete this backup from the phone?'),
          procedure
          begin
            TFile.Delete(Arquivo);
            Desempilha;
          end);
      end)];
  Result[High(Result)].Cor := COR_VERMELHO;
end;

function TJanela.PaginaBackups: TArray<TLinha>;
var
  Arq: string;
  Auto, Todos: TArray<string>;
begin
  Todos := FNucleo.Backups;
  Auto := FNucleo.Automaticos;
  Result := [Linha(Tr('Abrir um arquivo de fora', 'Open a file from outside'), Tr('um ', 'a ') + EXTENSAO +
                   Tr(' do Tempra Link do Windows ou de outro celular',
                      ' from Tempra Link for Windows or from another phone'), '',
    procedure
    begin
      EscolheArquivo('*/*', FILTRO_BACKUP,
        procedure(Endereco, Nome: string)
        begin
          AbreBackup(
            procedure
            begin
              FNucleo.AbreDeFora(LeArquivo(Endereco), Nome);
            end);
        end);
    end)];
  if Todos = nil then
  begin
    Result := Result + [Secao(Tr('Nenhum backup guardado', 'No backup kept')),
      Linha(Tr('Cada leitura guarda um', 'Each reading keeps one'),
            Tr('e também o Guardar um backup agora, na aba Mais', 'and so does Keep a backup now, in the More tab'))];
    Exit;
  end;
  Result := Result + [Secao(Tr('Neste celular: ', 'On this phone: ') + TextoDoResumo(Resume(Todos)))];
  for Arq in Todos do
    Result := Result +
      [Linha(TituloDoBackup(Arq),
             IfThen(IndexStr(Arq, Auto) >= 0, Tr('da leitura do rádio', 'from reading the radio'),
                    Tr('guardado por você', 'kept by you')), '', AcaoBackup(Arq))];
  if Auto <> nil then
  begin
    Result := Result +
      [Secao(Format(Tr('Das leituras ficam os %d mais novos', 'Of the readings, the %d newest stay'),
                    [BACKUPS_MANTIDOS])),
      Linha(Tr('Apagar os das leituras', 'Delete the ones from readings'),
            Tr('os que você guardou ficam', 'the ones you kept stay'), IntToStr(Length(Auto)),
        procedure
        begin
          Confirma(Format(Tr('Apagar os %d backups das leituras? Os que você guardou com um nome ficam.',
                             'Delete the %d backups from readings? The ones you kept with a name stay.'), [Length(Auto)]),
            procedure
            begin
              MantemOsPrimeiros(FNucleo.Automaticos, 0);
              Atualiza;
            end);
        end)];
    Result[High(Result)].Cor := COR_VERMELHO;
  end;
end;

function TJanela.AcaoLinhaRegistro(const S: string): TProc;
begin
  Result :=
    procedure
    begin
      Mostra(S);
    end;
end;

function TJanela.PaginaRegistro: TArray<TLinha>;
var
  S: string;
begin
  Result := [Linha(Tr('Atualizar', 'Refresh'), ArquivoDoRegistro, '',
               procedure
               begin
                 Atualiza(True);
               end),
             Linha(Tr('Compartilhar', 'Share'),
                   Tr('para pedir ajuda com a ligação do rádio', 'to ask for help with the connection to the radio'),
               '',
               procedure
               begin
                 CompartilhaTexto('Tempra Link ' + VERSAO_APP, string.Join(sLineBreak, UltimasLinhas));
               end),
             Secao(Tr('O mais novo primeiro', 'The newest first'))];
  // a linha é "dd/mm hh:nn:ss.zzz  texto": o texto no título, a hora embaixo, e um toque mostra tudo
  for S in UltimasLinhas do
    Result := Result + [Linha(Copy(S, 21, MaxInt), Copy(S, 1, 18), '', AcaoLinhaRegistro(S))];
end;

{ Ler e gravar }

// Com mudanças não gravadas, pergunta antes de perdê-las.
procedure TJanela.Descarta(const Depois: TProc);
begin
  if FNucleo.PorGravar then
    Confirma(Tr('Há mudanças que não foram gravadas no rádio. Descartar?',
                'There are changes that were not written to the radio. Discard them?'), Depois)
  else
    Depois();
end;

procedure TJanela.Ler;
begin
  Descarta(
    procedure
    begin
      Tarefa(Tr('Lendo o rádio', 'Reading the radio'), True);
    end);
end;

procedure TJanela.GravarClick(Sender: TObject);
begin
  Gravar;
end;

procedure TJanela.CancelaClick(Sender: TObject);
begin
  FNucleo.Cancela;
  FVeuTexto.Text := Tr('Cancelando...', 'Cancelling...');
end;

procedure TJanela.Gravar;
var
  M: TMemoriaBJ8300;
  Msg: string;
begin
  M := FNucleo.Memoria;
  if M.Vazia or FVeu.Visible then
    Exit;
  M.Guarda;
  M.PreparaGravacao;
  if not M.PodeGravar then
  begin
    M.Desfaz;
    Mostra(Tr('Não há o que gravar: o rádio já tem esta memória.',
              'There is nothing to write: the radio already has this memory.'));
    Exit;
  end;
  if M.DoArquivo then
    Msg := Tr('Restaurar no rádio o backup aberto?', 'Restore the open backup to the radio?') + sLineBreak +
      sLineBreak +
      Tr('Tudo o que nele é diferente do rádio vai por cima: canais, ajustes, bancos, textos, DTMF, VFOs, memórias ' +
         'do rádio e ROGER. A calibração do rádio fica como está.',
      'Everything in it that differs from the radio is written over: channels, settings, banks, texts, DTMF, VFOs, ' +
      'radio memories and ROGER. The radio''s calibration stays as it is.') + sLineBreak + sLineBreak +
      Tr('O rádio fica mudo enquanto grava, e se os bancos mudarem, é preciso desligar e ligar o rádio depois para ' +
         'ele montá-los',
      'The radio is muted while writing, and if the banks change, the radio must be turned off and on afterwards ' +
      'to build them')
  else
  begin
    Msg := Format(Tr('Gravar no rádio: %d mudanças (blocos de canais, ajustes, bancos e textos)?',
                     'Write to the radio: %d changes (blocks of channels, settings, banks and texts)?'), [Length(M.Mudancas)]) +
           sLineBreak + sLineBreak + Tr('O rádio fica mudo enquanto grava', 'The radio is muted while writing');
    if M.MudouBancos then
      Msg := Msg + Tr(', e depois é preciso desligar e ligar o rádio para ele montar os bancos',
                      ', and afterwards the radio must be turned off and on to build the banks');
  end;
  TDialogService.MessageDialog(Msg + '.', TMsgDlgType.mtConfirmation, [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo], TMsgDlgBtn.mbNo, 0,
    procedure(const R: TModalResult)
    begin
      if R = mrYes then
        Tarefa(Tr('Gravando no rádio', 'Writing to the radio'), False)
      else
      begin
        FNucleo.Memoria.Desfaz;
        Atualiza;
      end;
    end);
end;

// A leitura ou a gravação, com o véu por cima. O controle remoto já está desligado (a aba não é a do rádio), mas a
// thread dele pode estar saindo: a tarefa espera ela soltar o rádio.
procedure TJanela.Tarefa(const Titulo: string; Ler_: Boolean;
  const Corre: TProc<TFunc<Boolean>, TProc<Integer, Integer>, TFimTarefa>);
var
  Esperar: TFunc<Boolean>;
  Progresso: TProc<Integer, Integer>;
  Fim: TFimTarefa;
begin
  FRadio.Desliga;
  FVeuTitulo.Text := Titulo;
  FVeuTexto.Text := Tr('Conectando ao rádio...', 'Connecting to the radio...');
  FVeuCheio.Width := 0;
  FVeu.Visible := True;
  FVeu.BringToFront;
  if not Assigned(Corre) then
    FAnuncios.Prepara(Ler_);
  Esperar :=
    function: Boolean
    begin
      Result := FRadio.EsperaParar(15000);
    end;
  Progresso :=
    procedure(Feito, Total: Integer)
    begin
      if Total <= 0 then
        Exit;
      FVeuCheio.Width := FVeuBarra.Width * Min(1, Feito / Total);
      FVeuTexto.Text := Format(Tr('%d de %d blocos', '%d of %d blocks'), [Feito, Total]);
    end;
  Fim :=
    procedure(Ok: Boolean; const Mensagem: string)
    begin
      FVeu.Visible := False;
      if Ok then
        LembraRadio;
      if Ok and Ler_ then
      begin
        SetLength(FPilhas[abCanais], 1);
        SetLength(FPilhas[abAjustes], 1);
      end;
      Atualiza(Ok and Ler_);
      if not Ok or Assigned(Corre) then
        Mostra(Mensagem)
      else
        // leu ou gravou: o anúncio, se for a vez dele, só depois de a pessoa ler e fechar o aviso
        Mostra(Mensagem,
          procedure
          begin
            FAnuncios.Terminou(Ler_, FNucleo.Demonstracao);
          end);
    end;
  if Assigned(Corre) then
    Corre(Esperar, Progresso, Fim)   // v192: gravar ou apagar um SOUND
  else if Ler_ then
    FNucleo.Le(Esperar, Progresso, Fim)
  else
    FNucleo.Grava(Esperar, Progresso, Fim);
end;

end.
