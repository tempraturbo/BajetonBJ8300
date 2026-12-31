unit Principal;

{ A janela do Tempra Link do BJ-8300, do BJ-7800 e do KSUN HF123D: a navegação à esquerda (Canais, Bancos, Ajustes, Logo
  de abertura, Controle remoto, Mensagens, Firmware, Backup e Registro), o rádio, a porta e as ações no alto, e o
  andamento embaixo. O que fala com o rádio roda numa thread. As grades se editam na própria célula: o texto e a
  frequência num campo, as escolhas numa lista (o sim e o não também, numa lista SIM/NÃO), e os bancos numa lista de
  marcar; com várias linhas escolhidas, o valor vai para todas. A mesma janela do Tempra Link do UV-17L, com o Bluetooth
  na lista das portas. O ROGER CUSTOM (firmware v164) se edita na pasta TX dos ajustes, com o editor do UV-17L. O
  controle remoto (v159) traz a tela do rádio, pelo cabo e pelo Bluetooth, e a mesma ligação serve às Mensagens
  (PaginaMensagens). O firmware se grava pelo cabo, como o BinTe ANC Bootloader faz (GravadorBJ), o arquivo escolhido, o
  do último release do GitHub ou o de fábrica, sempre conferido antes. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Dialogs, Vcl.Grids, Vcl.WinXPanels, Vcl.WinXCtrls,
  Vcl.CheckLst, Vcl.Menus, Transporte, CaboBJ, Logo, LogoFormato, Ajustes, BJ8300, PortaSerial, Bluetooth, Visual, Remoto,
  TelaBJ, EditorRoger, GravadorBJ, Atualizacao, Compatibilidade, PaginaMensagens;

const
  VERSAO_TEMPRA_LINK = '1.8';  // a mesma do Recursos.rc e a do nome do .exe nos releases (TempraLink-BJ8300_v1.8.exe)

type
  TFim = (fOk, fCancelado, fFalha, fSemRadio, fConflito, fIncompativel, fErro);
  TAcao = (acLer, acGravar, acLerLogo, acGravarLogo, acProcurar, acRemoto, acVerificar, acBaixar, acFirmware,
           acPrograma, acGravarSom, acApagarSom);
  TTipoCelula = (tcNada, tcTexto, tcLista, tcBancos);
  // v192: o som de um SOUND do ROGER aberto do arquivo, pronto para gravar
  TSomPreparado = record
    Arquivo: string;
    Amostras: TBytes;   // 8 kHz, 8 bits (SomRoger); nil: nada aberto, ou só silêncio
  end;

  // uma linha da grade dos ajustes
  TTipoAjuste = (taItem, taTexto, taFrequencia, taOffset, taGrupoDtmf);
  TLinhaAjuste = record
    Tipo: TTipoAjuste;
    Item: TItem;
    Nome: string;     // o do texto
    Tamanho: Integer; // o do texto
    K: Integer;       // o lado da frequência e do offset, o grupo DTMF
    Rotulo: string;
  end;

  { 1.4: a grade da VCL fica com o WM_COMMAND dos filhos que não são o editor dela (o TCustomGrid.WMCommand não o
    devolve), e os editores da célula daqui, o campo e a lista, filhos da grade, ficavam sem o OnChange, o OnSelect e o
    OnCloseUp: a lista escolhida com o mouse fechava mostrando o valor novo, que só valia ao sair da célula. Esta grade
    devolve a eles, como faz qualquer outro controle da VCL. }
  TStringGrid = class(Vcl.Grids.TStringGrid)
  private
    procedure WMCommand(var Message: TWMCommand); message WM_COMMAND;
  end;

  // O caminho até o rádio (a porta ou o Bluetooth) aberto numa thread, com o trabalho dado; o fim volta pelo
  // OnTerminate.
  TTarefa = class(TThread)
  private
    FAbre: TFunc<ITransporte>;
    FCorpo: TProc<ITransporte>;
  protected
    procedure Execute; override;
  public
    Fim: TFim;
    Mensagem: string;
    Motivo: TIncompativel;  // com o fIncompativel: por que o firmware do rádio não serve, e a versão que ele disse
    VersaoRadio: string;
    constructor Create(Abre: TFunc<ITransporte>; Corpo: TProc<ITransporte>);
  end;

  TFormPrincipal = class(TForm)
    PainelNav: TPanel;
    PaintMarca: TPaintBox;
    LabelMarca: TLabel;
    LabelModelo: TLabel;
    ListaNav: TListBox;
    LabelVersao: TLabel;
    PainelConteudo: TPanel;
    PainelTopo: TPanel;
    LabelTitulo: TLabel;
    LabelRadio: TLabel;
    ComboPorta: TComboBox;
    BotaoAtualizar: TButton;
    BotaoLer: TButton;
    BotaoGravarRadio: TButton;
    BotaoDesfazer: TButton;
    PainelBase: TPanel;
    LabelEstado: TLabel;
    LabelVelocidade: TLabel;
    Barra: TProgressBar;
    BotaoCancelar: TButton;
    Cartoes: TCardPanel;
    CartaoCanais: TCard;
    PainelFiltro: TPanel;
    Busca: TSearchBox;
    CheckVazios: TCheckBox;
    BotaoNovoCanal: TButton;
    BotaoApagarCanal: TButton;
    BotaoImportarCsv: TButton;
    BotaoExportarCsv: TButton;
    LabelContagem: TLabel;
    Grade: TStringGrid;
    LabelVazio: TLabel;
    CartaoBancos: TCard;
    GradeBancos: TStringGrid;
    LabelBancosNota: TLabel;
    CartaoRadio: TCard;
    PainelFiltroRadio: TPanel;
    LabelContagemRadio: TLabel;
    CheckVaziasRadio: TCheckBox;
    BotaoApagarRadio: TButton;
    LabelRadioNota: TLabel;
    GradeRadio: TStringGrid;
    CartaoAjustes: TCard;
    PainelPastas: TPanel;
    BuscaAjuste: TSearchBox;
    ListaPastas: TListBox;
    PainelValores: TPanel;
    GradeAjustes: TStringGrid;
    PainelRoger: TPanel;
    LabelRoger: TLabel;
    LabelRogerInfo: TLabel;
    LabelRogerDica: TLabel;
    BotaoOuvir: TButton;
    BotaoTocarDaqui: TButton;
    LabelDuracaoNova: TLabel;
    ComboDuracaoNova: TComboBox;
    BotaoPausa: TButton;
    BotaoApagarNota: TButton;
    LabelNotaEscolhida: TLabel;
    EditHz: TEdit;
    LabelHz: TLabel;
    EditMs: TEdit;
    LabelMs: TLabel;
    LabelNomeNota: TLabel;
    BotaoImportarSom: TButton;
    LabelInicio: TLabel;
    EditInicio: TEdit;
    LabelDuracao: TLabel;
    EditDuracao: TEdit;
    ComboModelos: TComboBox;
    CartaoLogo: TCard;
    PainelPrevia: TPanel;
    Previa: TImage;
    BotaoImagem: TButton;
    RadioPreencher: TRadioButton;
    RadioInteira: TRadioButton;
    LabelLogoInfo: TLabel;
    BotaoLerLogo: TButton;
    BotaoSalvarLogo: TButton;
    BotaoGravarLogo: TButton;
    LabelLogoPassos: TLabel;
    CartaoControle: TCard;
    PainelVisor: TPanel;
    PaintVisor: TPaintBox;
    BotaoConectar: TButton;
    LabelRemoto: TLabel;
    LabelTelaRadio: TLabel;
    PainelTeclado: TPanel;
    LabelAvisoCabo: TLabel;
    LabelControleNota: TLabel;
    CartaoMensagens: TCard;
    CartaoFirmware: TCard;
    LabelArquivo: TLabel;
    LabelInfo: TLabel;
    LabelPassos: TLabel;
    LabelVersoes: TLabel;
    LabelPrograma: TLabel;
    EditArquivo: TEdit;
    BotaoEscolher: TButton;
    BotaoGravar: TButton;
    BotaoVerificar: TButton;
    BotaoBaixar: TButton;
    BotaoFabrica: TButton;
    BotaoPrograma: TButton;
    LabelBaixados: TLabel;
    BotaoPastaFirmware: TButton;
    BotaoLimparFirmware: TButton;
    CartaoBackup: TCard;
    LabelBackup: TLabel;
    BotaoAbrirBackup: TButton;
    BotaoSalvarBackup: TButton;
    BotaoPastaBackups: TButton;
    LabelBackupNota: TLabel;
    LabelAutomaticos: TLabel;
    BotaoLimparBackups: TButton;
    CartaoRegistro: TCard;
    MemoRegistro: TMemo;
    DialogoImagem: TOpenDialog;
    DialogoSalvar: TSaveDialog;
    DialogoBackup: TOpenDialog;
    DialogoSalvarBackup: TSaveDialog;
    DialogoCsv: TOpenDialog;
    DialogoSalvarCsv: TSaveDialog;
    DialogoSom: TOpenDialog;
    DialogoFirmware: TOpenDialog;
    MenuCanais: TPopupMenu;
    ItemCopiar: TMenuItem;
    ItemColar: TMenuItem;
    ItemApagar: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormAfterMonitorDpiChanged(Sender: TObject; OldDPI, NewDPI: Integer);
    procedure FormDestroy(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ListaNavClick(Sender: TObject);
    procedure ListaNavDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
    procedure BotaoAtualizarClick(Sender: TObject);
    procedure ComboPortaChange(Sender: TObject);
    procedure BotaoLerClick(Sender: TObject);
    procedure BotaoGravarRadioClick(Sender: TObject);
    procedure BotaoDesfazerClick(Sender: TObject);
    procedure BotaoCancelarClick(Sender: TObject);
    procedure BotaoEscolherClick(Sender: TObject);
    procedure BotaoGravarClick(Sender: TObject);
    procedure BotaoVerificarClick(Sender: TObject);
    procedure BotaoBaixarClick(Sender: TObject);
    procedure BotaoFabricaClick(Sender: TObject);
    procedure ItemFabricaClick(Sender: TObject);
    procedure BotaoProgramaClick(Sender: TObject);
    procedure BuscaChange(Sender: TObject);
    procedure CheckVaziasRadioClick(Sender: TObject);
    procedure BotaoApagarRadioClick(Sender: TObject);
    procedure GradeDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure GradeDblClick(Sender: TObject);
    procedure GradeSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
    procedure GradeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GradeKeyPress(Sender: TObject; var Key: Char);
    procedure BotaoNovoCanalClick(Sender: TObject);
    procedure BotaoApagarCanalClick(Sender: TObject);
    procedure BotaoImportarCsvClick(Sender: TObject);
    procedure BotaoExportarCsvClick(Sender: TObject);
    procedure ItemCopiarClick(Sender: TObject);
    procedure ItemColarClick(Sender: TObject);
    procedure ListaPastasClick(Sender: TObject);
    procedure ListaPastasDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
    procedure BuscaAjusteChange(Sender: TObject);
    procedure BotaoOuvirClick(Sender: TObject);
    procedure BotaoTocarDaquiClick(Sender: TObject);
    procedure BotaoPausaClick(Sender: TObject);
    procedure BotaoApagarNotaClick(Sender: TObject);
    procedure ComboDuracaoNovaChange(Sender: TObject);
    procedure EditNotaChange(Sender: TObject);
    procedure ComboModelosChange(Sender: TObject);
    procedure BotaoImportarSomClick(Sender: TObject);
    procedure EditSomChange(Sender: TObject);
    procedure ChaveTelaClick(Sender: TObject);
    procedure BotaoImagemClick(Sender: TObject);
    procedure RadioAjusteClick(Sender: TObject);
    procedure BotaoLerLogoClick(Sender: TObject);
    procedure BotaoSalvarLogoClick(Sender: TObject);
    procedure BotaoGravarLogoClick(Sender: TObject);
    procedure PaintMarcaPaint(Sender: TObject);
    procedure BotaoAbrirBackupClick(Sender: TObject);
    procedure BotaoSalvarBackupClick(Sender: TObject);
    procedure BotaoPastaBackupsClick(Sender: TObject);
    procedure BotaoLimparBackupsClick(Sender: TObject);
    procedure BotaoPastaFirmwareClick(Sender: TObject);
    procedure BotaoLimparFirmwareClick(Sender: TObject);
    procedure BotaoConectarClick(Sender: TObject);
    procedure PaintVisorPaint(Sender: TObject);
  private
    // v192: o ROGER em 6 abas - 0 a 2 as melodias CUSTOM 1 a 3 (o editor de notas), 3 a 5 os SOUND 1 a 3
    FAbaRoger: Integer;
    FMelodia: Integer;              // a melodia no editor (a última aba CUSTOM escolhida)
    FAbasRoger: array[0..5] of TButton;
    LabelSom, LabelSomInicio: TLabel;
    EditSomInicio: TEdit;
    BotaoSomAbrir, BotaoSomOuvir, BotaoSomGravar, BotaoSomApagar: TButton;
    FDialogoSomRoger: TOpenDialog;
    FSons: array[0..2] of TSomPreparado;   // os SOUND 1 a 3 (SomRoger.SONS)
    FCabecalhosSom: TArray<TBytes>; // o começo de cada SOUND no rádio, da última leitura (nil: não lido)
    FCabLidos: TArray<TBytes>;      // os da leitura em curso (a tarefa os põe aqui)
    FSomNaTarefa: Integer;          // o SOUND que a tarefa grava ou apaga
    FRegistroNaTarefa: TBytes;
    FArrumado: Boolean;             // o FormCreate acabou: daqui em diante as telas se arrumam (ArrumaTudo)
    FRolagem: TRolagem;             // onde fica a página, que rola quando não cabe (ArrumaPagina)
    FMenu: TMenu;
    FPortas: TArray<TPorta>;
    FRadiosBle: TArray<TRadioBLE>;  // os achados pela última procura, que vêm na lista depois das portas
    FAchados: TArray<TRadioBLE>;    // o que a thread da procura achou
    FRemoto: TRemoto;
    FConectado: Boolean;            // o controle remoto já ouviu o rádio
    FEstadoRemoto: TEstadoRadio;    // o último estado que ele mandou
    FBotaoPtt: TTecla;
    FTeclas: TArray<TTecla>;       // as do rádio, na ordem do TECLAS_RADIO
    FTecladoAVista: Integer;       // o do rádio ligado: um dos TECLADO_ (MostraTeclado)
    FPagina: TPaginaMensagens;
    FPastaDepois: string;          // a pasta dos Ajustes a abrir quando o controle remoto desligar
    FRemotoPorCabo: Boolean;        // o controle remoto ligado pelo cabo: o PTT daqui não transmite (o TeclaSobe)
    FSegurado: TTimer;             // anda enquanto uma tecla ou o PTT está apertado: solta se o mouse soltou fora
    FTela: TBitmap;                 // a última tela do rádio que chegou
    FAvisoTela: string;             // o que falta nela (TelaBJ: o espectro, o APRS e o Morse), ou por que ela parou
    FTarefa: TTarefa;
    FAcao: TAcao;
    FCabo: TCaboBJ;
    FMemoria: TMemoriaBJ8300;   // o que se lê, se mostra, se edita e se grava; vazia até ler ou abrir um backup
    FChaveTela: TChave;         // a tela do rádio no controle remoto: Ligada, acesa (o pedido de apagar desligado)
    FRoda: TRoda;               // a roda da barra de baixo, girando enquanto o firmware grava
    FDestaque: Boolean;         // a barra de baixo em vermelho, com o texto claro: o firmware gravando
    FNotas: TArray<TNota>;      // o que o editor do ROGER mostra (pode estar inválido enquanto se edita)
    FArquivoSom: string;        // o MIDI ou o som do ROGER, que se lê de novo quando o começo ou a duração mudam
    FLinhaRoger: TLinhaDoTempo;
    FTeclado: TTeclado;
    FMostrandoNota: Boolean;    // os campos da nota escolhida sendo preenchidos: o OnChange não muda nada
    FLida: TMemoriaBJ8300;      // a que a thread está lendo
    FOrigem: string;            // de onde veio a memória: o rádio ou o arquivo
    FLinhas: TArray<Integer>;   // os canais de cada linha da grade
    FLinhasRadio: TArray<Integer>;  // as memórias do rádio de cada linha: banda * 15 + número - 1
    FNovo: Integer;             // um canal vazio que o Novo canal pôs na grade
    FAjustes: TArray<TLinhaAjuste>;
    FImagem: TWICImage;         // a imagem escolhida; nil quando o logo veio do rádio
    FLogo: TBytes;              // o logo da prévia, como vai para o rádio
    FLogoLido: TBytes;          // o que a thread leu do rádio
    FFechar: Boolean;
    // o firmware
    FAnc: TAnc;                 // o arquivo escolhido, conferido (Claro vazio quando não há ou não passou)
    FGravador: TGravadorBJ;
    FRelease: TRelease;         // o firmware mais novo do GitHub com que este Tempra Link trabalha (Url vazia: nenhum)
    FMaisNovo: TRelease;        // o mais novo de todos, que pode ser de fora da FAIXA (pede um Tempra Link novo)
    FPrograma: TRelease;        // o Tempra Link mais novo do GitHub
    FProcurou: Boolean;         // o GitHub já respondeu, ou o FErroRelease diz por que não
    FErroRelease: string;
    // 1.1: as faixas no alto da janela (NovaFaixa, MostraFaixas): o Tempra Link novo, o firmware novo para o rádio e a
    // velocidade do cabo; o x de cada uma a esconde até a janela fechar
    FFaixaPrograma, FFaixaFirmware, FFaixaVelocidade: TPanel;
    FTextoPrograma, FTextoFirmware, FTextoVelocidade: TLabel;
    FFechouPrograma, FFechouFirmware, FFechouVelocidade: Boolean;
    FFirmwareRadio: TFirmwareNoRadio;  // o da última conversa, com a versão dele e a velocidade do cabo nela
    FVersaoRadio: string;
    FVelocidadeRadio: Cardinal;
    FNoRadio: string;           // o firmware que o rádio mostrou na última conversa e se este Tempra Link trabalha com
                                // ele, ou que ele não respondeu ('' = ainda não visto)
    FBaixado: string;           // onde o download deixa o arquivo
    // a edição na célula
    FEditor: TEdit;
    FLista: TComboBox;
    FPainelBancos: TPanel;
    FListaBancos: TCheckListBox;
    FEdGrade: TStringGrid;
    FEdCol, FEdLin: Integer;
    FEdAplicou: Boolean;        // a lista da célula já mudou o valor: a escolha seguinte o desfaz antes (um Desfazer só)
    FBancosAntes: Word;        // os bancos da célula quando o seletor abriu: o OK muda só os marcados e os desmarcados
    // o que se digita numa célula de lista acha a opção que começa assim, e some em 1 s
    FDigitado: string;
    FDigitadoEm: UInt64;
    FDigitadoGrade: TStringGrid;
    FDigitadoCol, FDigitadoLin: Integer;
    FDigitadoAplicou: Boolean;  // a letra de antes já mudou a célula: a de agora a desfaz antes (um Desfazer só)
    // na coluna Bancos, o número liga ou desliga o banco; o "1" espera um instante pelo segundo algarismo (10 a 16)
    FBancoPendente: Boolean;
    FBancoLin, FBancoPrimeira, FBancoUltima: Integer;
    FTimerBanco: TTimer;
    // a ordem dos canais: o aviso do que mudou de número, no alto, com o Desfazer
    FFaixaCanais: TPanel;
    FTextoCanais: TLabel;
    ItemInserirLinha, ItemRemoverLinha, ItemCompactar: TMenuItem;
    MenuFabrica: TPopupMenu;  // 1.7: de qual rádio é o firmware de fábrica (FABRICAS)
    BotaoSubirBanco, BotaoDescerBanco, BotaoZonas: TButton;
    LabelZonas, LabelTeclasRemoto: TLabel;
    // o teclado do PC no controle remoto: a tecla segurada e a do rádio que ela aperta
    FTeclaVk: Word;
    FTeclaControle: TTecla;
    procedure AvisaCanais(const Msg: string);
    procedure FaixaCanaisClick(Sender: TObject);
    procedure MoveDaGrade(N: Integer; const Valor: string);
    procedure ItemInserirLinhaClick(Sender: TObject);
    procedure ItemRemoverLinhaClick(Sender: TObject);
    procedure ItemCompactarClick(Sender: TObject);
    procedure ColaCanais(const Linhas: TArray<string>);
    procedure ColaCelulas(const Tabela: TArray<TArray<string>>);
    function ColaNaCelula(Col, Lin: Integer; Valor: string): Boolean;
    procedure AplicaBancos(Primeira, Ultima: Integer; Somar, Tirar: Word);
    procedure AlternaBanco(K, Lin, Primeira, Ultima: Integer);
    procedure DigitaNaLista(G: TStringGrid; Key: Char; const Opcoes: TArray<string>);
    procedure DigitaBanco(Key: Char);
    procedure TimerBancoTimer(Sender: TObject);
    procedure MoveBanco(Delta: Integer);
    procedure BotaoSubirBancoClick(Sender: TObject);
    procedure BotaoDescerBancoClick(Sender: TObject);
    procedure BotaoZonasClick(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    function TeclaDoRemoto(Key: Word): TTecla;
    procedure SoltaDoTeclado;
    procedure AppDesativou(Sender: TObject);
    procedure Mostra(Cartao: Integer);
    procedure CabeNaTela;
    procedure ArrumaTudo;
    procedure ArrumaPagina;
    procedure RolagemResize(Sender: TObject);
    procedure ArrumaTopo;
    procedure ArrumaBancos;
    procedure ArrumaFirmware;
    procedure ArrumaBackup;
    procedure MostraGuardados;
    procedure AbaRogerClick(Sender: TObject);
    procedure BotaoSomAbrirClick(Sender: TObject);
    procedure BotaoSomOuvirClick(Sender: TObject);
    procedure BotaoSomGravarClick(Sender: TObject);
    procedure BotaoSomApagarClick(Sender: TObject);
    procedure EditSomInicioChange(Sender: TObject);
    procedure PreparaSom;
    procedure MostraSom;
    procedure ArrumaRoger;
    procedure ArrumaFaixas;
    procedure AbreFirmware(const Caminho: string);
    procedure GravaFirmware;
    procedure BaixaFirmware(const Url, Sha256: string; Tamanho: Int64; const Nome: string);
    procedure ProcuraRelease;
    procedure MostraRelease(const P: TProcura; const Erro: string);
    procedure AnotaRadio(Firmware: TFirmwareNoRadio; const Versao: string);
    procedure MostraVersoes;
    procedure MostraVelocidade(Baud: Cardinal; Respondeu: Boolean);
    function NovaFaixa(Cor, CorTexto: TColor; out Texto: TLabel; const Acao: string; AoClicar: TNotifyEvent): TPanel;
    procedure MostraFaixas;
    function ProgramaNovo: Boolean;
    function FirmwareNovo: Boolean;
    procedure FaixaProgramaClick(Sender: TObject);
    procedure FaixaFirmwareClick(Sender: TObject);
    procedure FaixaVelocidadeClick(Sender: TObject);
    procedure FechaFaixa(Sender: TObject);
    function SemFirmware: string;
    procedure OfereceFirmware(Motivo: TIncompativel; const Msg: string);
    procedure AtualizaPrograma;
    procedure DestacaGravacao(Liga: Boolean);
    procedure AbreImagem(const Caminho: string);
    procedure AbreBackup(const Caminho: string);
    procedure MostraLogo(const L: TBytes; const Info: string);
    procedure MostraMemoria;
    procedure MostraTopo;
    procedure PreencheGrade;
    procedure PreencheLinhaDoCanal(L, N: Integer);
    procedure PreencheBancos;
    procedure PreencheLinhaDaMemoria(L, K: Integer);
    procedure PreencheRadio;
    procedure PreencheAjustes;
    procedure PreencheNotas;
    procedure MostraNotaEscolhida;
    procedure RogerAntes(Sender: TObject);
    procedure RogerMudou(Sender: TObject);
    procedure RogerEscolheu(Sender: TObject);
    procedure RogerFimDoSom(Sender: TObject);
    procedure PoeNoRoger(const N: TNota);
    procedure ImportaSom;
    procedure ListaAsPortas;
    procedure Habilita;
    procedure Registra(const Msg: string);
    procedure Avisa(const Msg: string);
    procedure Alerta(const Msg: string);
    procedure NaJanela(P: TThreadProcedure);
    function Avisos: TProc<string>;
    function Andamento: TProc<Integer, Integer>;
    procedure Inicia(Acao: TAcao; Corpo: TProc<ITransporte>);
    function Confirma(const Pergunta: string): Boolean;
    function Porta: string;
    function Escolhida: Integer;
    function AbreTransporte: TFunc<ITransporte>;
    function AbreRemoto: TFunc<ITransporte>;
    function NovoCabo: TCaboBJ;
    function DescartaMudancas: Boolean;
    procedure Terminou(Sender: TObject);
    procedure TeclaDesce(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure TeclaSobe(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure SoltaTudo;
    procedure ConfereSegurado(Sender: TObject);
    procedure WMDropFiles(var Msg: TWMDropFiles); message WM_DROPFILES;
    procedure CMDialogKey(var Message: TCMDialogKey); message CM_DIALOGKEY;
    procedure AbreAjustes(const Pasta: string);
    function RemotoLigado: Boolean;
    function TecladoNoRemoto: Boolean;
    // a edição na célula
    function Celula(G: TStringGrid; Col, Lin: Integer; out Opcoes: TArray<string>; out Atual: string): TTipoCelula;
    function PerguntaDoAjuste(Lin: Integer; const Valor: string): string;
    function Aplica(G: TStringGrid; Col, Lin: Integer; const Valor: string): Boolean;
    procedure AplicaCanal(Col, N: Integer; const Valor: string);
    procedure AplicaRadio(Col, K: Integer; const Valor: string);
    procedure IniciaEdicao(G: TStringGrid; Col, Lin: Integer; const Primeira: string = '');
    function FechaEdicao: Boolean;
    procedure ConfirmaEdicao(Sender: TObject);
    procedure CancelaEdicao;
    function EdicaoPendente: Boolean;
    procedure EditorKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditorKeyPress(Sender: TObject; var Key: Char);
    procedure EditorMudou(Sender: TObject);
    procedure ListaCloseUp(Sender: TObject);
    procedure ListaEscolheu(Sender: TObject);
    procedure BancosOkClick(Sender: TObject);
    procedure LinhasEscolhidas(out Primeira, Ultima: Integer);
    procedure Mudou;
  protected
    procedure CreateWnd; override;
  public
    procedure MostraTeclado(Teclado: Integer);   // um dos TECLADO_ (TelaBJ), com as teclas a mais dele; o TesteLayout a usa
    procedure EscolheAbaRoger(K: Integer);   // v192: a aba do ROGER (0 a 2 CUSTOM, 3 a 5 SOUND); o TesteLayout a usa
    property Pagina: TPaginaMensagens read FPagina;
  end;

var
  FormPrincipal: TFormPrincipal;

implementation

{$R *.dfm}

uses
  Winapi.ShellAPI, System.IOUtils, System.Math, System.StrUtils, Vcl.Clipbrd, Vcl.Imaging.pngimage, Csv, Idioma,
  Winapi.GDIPOBJ, Melodia, Guardados, SomRoger;

const
  CARTAO_CANAIS = 0;
  CARTAO_BANCOS = 1;
  CARTAO_RADIO = 2;
  CARTAO_AJUSTES = 3;
  CARTAO_LOGO = 4;
  CARTAO_CONTROLE = 5;
  CARTAO_MENSAGENS = 6;
  CARTAO_FIRMWARE = 7;
  CARTAO_BACKUP = 8;
  CARTAO_REGISTRO = 9;
  // as que usam a ligação do controle remoto
  CARTOES_DO_REMOTO = [CARTAO_CONTROLE, CARTAO_MENSAGENS];
  // a grade do rádio de AM, FM e SSB
  COL_R_MEMORIA = 0;
  COL_R_NOME = 1;
  COL_R_FREQ = 2;
  COL_R_LARGURA = 3;
  COL_R_BFO = 4;

  // o GitHub: os releases do projeto (o firmware e o Tempra Link, com a versão no nome de cada arquivo), e os de
  // fábrica, que o repositório guarda (os FABRICAS, com o SHA-256 conferido no download e no arquivo local)
  REPOSITORIO = 'tempraturbo/BajetonBJ8300';
  PREFIXO_FIRMWARE = 'BJ8300_BANK_v';
  PREFIXO_BACKUP = 'BJ8300-';   // o backup automático: BJ8300-aaaammdd-hhnnss.tempra (unit Guardados)
  PREFIXO_PROGRAMA = 'TempraLink-BJ8300_v';
  URL_FABRICA = 'https://raw.githubusercontent.com/' + REPOSITORIO + '/main/firmware/original/';

  COL_NOME = 1;
  COL_RX = 2;
  COL_TX = 3;
  COL_TOM_RX = 4;
  COL_TOM_TX = 5;
  COL_POTENCIA = 6;
  COL_LARGURA = 7;
  COL_MODULACAO = 8;
  COL_BCL = 9;
  COL_VARRE = 10;
  COL_SCRAMBLE = 11;
  COL_ENCRYPT = 12;
  COL_GRUPO = 13;
  COL_PTT_ID = 14;
  COL_BANCOS = 15;

  POTENCIAS: array[TPotencia] of array[Boolean] of string = (('High', 'Alta'), ('Mid', 'Média'), ('Low', 'Baixa'));
  PTT_IDS: array[0..3] of string = ('OFF', 'BOT', 'EOT', 'BOTH');
  // o último item da lista das portas: procura o rádio pelo Bluetooth LE
  PROCURA_BLE = -1;

procedure TStringGrid.WMCommand(var Message: TWMCommand);
var
  C: TWinControl;
begin
  C := FindControl(Message.Ctl);
  if (C <> nil) and (C <> InplaceEditor) then
    Message.Result := C.Perform(CN_COMMAND, TMessage(Message).WParam, TMessage(Message).LParam)
  else
    inherited;
end;

function Potencia(P: TPotencia): string;
begin
  Result := Tr(POTENCIAS[P][True], POTENCIAS[P][False]);
end;

function SimNao(B: Boolean): string;
begin
  if B then
    Result := Tr('Sim', 'Yes')
  else
    Result := Tr('Não', 'No');
end;

// "1 canal", "3 canais"
function Quantos(N: Integer; const Um, Varios: string): string;
begin
  Result := IntToStr(N) + ' ' + IfThen(N = 1, Um, Varios);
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

function BancosDeTexto(const S: string): Word;
var
  Parte: string;
  K: Integer;
begin
  Result := 0;
  for Parte in S.Split([',', ' ', ';'], TStringSplitOptions.ExcludeEmpty) do
    if TryStrToInt(Parte, K) and (K >= 1) and (K <= BANCOS) then
      Result := Result or 1 shl (K - 1);
end;

{ TTarefa }

constructor TTarefa.Create(Abre: TFunc<ITransporte>; Corpo: TProc<ITransporte>);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  FAbre := Abre;
  FCorpo := Corpo;
end;

procedure TTarefa.Execute;
var
  T: ITransporte;
begin
  Fim := fErro;
  try
    if Assigned(FAbre) then
      T := FAbre();
    FCorpo(T);
    Fim := fOk;
  except
    on E: Exception do
    begin
      Mensagem := E.Message;
      if E is ECancelado then
        Fim := fCancelado
      else if E is EFalha then
        Fim := fFalha
      else if E is ESemRadio then
        Fim := fSemRadio
      else if E is EIncompativel then
      begin
        Fim := fIncompativel;
        Motivo := EIncompativel(E).Motivo;
        VersaoRadio := EIncompativel(E).Versao;
      end
      else if E is EConflito then
        Fim := fConflito;
    end;
  end;
end;

{ TFormPrincipal }

function PastaDosBackups: string;
begin
  Result := TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'TempraLink\backups');
end;

var
  JanelaViva: Boolean;  // a procura do release em segundo plano só volta para a janela enquanto ela existe

// onde fica o firmware baixado do GitHub
function PastaDoFirmware: string;
begin
  Result := TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'TempraLink\firmware');
end;

// O .anc mais novo ao lado do programa (na raiz do repositório e na firmware\releases dele) com que este Tempra Link
// trabalha, para abrir já escolhido.
function AncMaisNovo: string;
var
  Pasta, Arquivo: string;
begin
  Result := '';
  for Pasta in [ExtractFilePath(ParamStr(0)), ExtractFilePath(ParamStr(0)) + 'firmware\releases\'] do
    if TDirectory.Exists(Pasta) then
      for Arquivo in TDirectory.GetFiles(Pasta, PREFIXO_FIRMWARE + '*.anc') do
        if FAIXA.Contem(VersaoDoArquivo(Arquivo, PREFIXO_FIRMWARE)) and ((Result = '') or
           (ComparaVersoes(VersaoDoArquivo(Arquivo, PREFIXO_FIRMWARE), VersaoDoArquivo(Result, PREFIXO_FIRMWARE)) > 0)) then
          Result := Arquivo;
end;

type
  TTeclaRadio = record
    Texto, Letras: string;
    Codigo: Byte;
    Tipo: TTipoTecla;
  end;

const
  // a linha de cima, os algarismos em 4 linhas de 3 e as laterais, com as que só o KSUN HF123D e o BJ-7800 têm junto
  // delas (MostraTeclado); o código é o cru da varredura (firmware/src/remoto.c)
  LATERAIS = 16;
  TECLAS_RADIO: array[0..20] of TTeclaRadio = (
    (Texto: 'MENU'; Letras: 'OK'; Codigo: TECLA_OK; Tipo: ttFuncao), (Texto: '▲'; Codigo: TECLA_CIMA; Tipo: ttFuncao),
    (Texto: '▼'; Codigo: TECLA_BAIXO; Tipo: ttFuncao), (Texto: 'EXIT'; Codigo: TECLA_EXIT; Tipo: ttFuncao),
    (Texto: '1'; Codigo: 6), (Texto: '2'; Letras: 'ABC'; Codigo: 7), (Texto: '3'; Letras: 'DEF'; Codigo: 8),
    (Texto: '4'; Letras: 'GHI'; Codigo: 10), (Texto: '5'; Letras: 'JKL'; Codigo: 11), (Texto: '6'; Letras: 'MNO'; Codigo: 12),
    (Texto: '7'; Letras: 'PQRS'; Codigo: 14), (Texto: '8'; Letras: 'TUV'; Codigo: 15), (Texto: '9'; Letras: 'WXYZ'; Codigo: 16),
    (Texto: '*'; Codigo: TECLA_ESTRELA), (Texto: '0'; Codigo: TECLA_ZERO), (Texto: '#'; Codigo: TECLA_CERQUILHA),
    (Texto: 'VFO/MR'; Codigo: TECLA_VFO_MR; Tipo: ttFuncao), (Texto: 'PF2'; Codigo: TECLA_PF2; Tipo: ttFuncao),
    (Texto: 'PF3'; Codigo: TECLA_PF3; Tipo: ttFuncao), (Texto: 'A/B'; Codigo: TECLA_AB; Tipo: ttFuncao),
    (Texto: 'BAND'; Codigo: TECLA_BANDA; Tipo: ttFuncao));
  // as durações das notas novas do ROGER, em ms
  DURACOES_NOVAS: array[0..7] of Integer = (30, 50, 80, 100, 150, 200, 300, 500);
  // em 96 dpi: o teclado tem a largura de 4 teclas de cima; os números, 3 por linha, na mesma largura
  TECLA_LARGURA = 72;
  TECLA_ALTURA = 46;
  TECLA_VAO = 8;
  TECLADO_LARGURA = 4 * TECLA_LARGURA + 3 * TECLA_VAO;
  DIGITO_LARGURA = (TECLADO_LARGURA - 2 * TECLA_VAO) div 3;
  // em 96 dpi: o menor lugar em que cabe uma página com lista, que encolhe até ali e daí para baixo rola (as mais altas:
  // ArrumaPagina); e o menor tamanho da janela, se a tela tiver espaço para ele (o Constraints do .dfm)
  PAGINA_LARGURA = 848;
  PAGINA_ALTURA = 480;
  JANELA_MIN_LARGURA = 1080;
  JANELA_MIN_ALTURA = 640;

procedure TFormPrincipal.FormCreate(Sender: TObject);
const
  COLUNAS: array[0..15] of array[Boolean] of string = (
    ('No.', 'Nº'), ('Name', 'Nome'), ('RX (MHz)', 'RX (MHz)'), ('TX (MHz)', 'TX (MHz)'), ('RX tone', 'Tom RX'),
    ('TX tone', 'Tom TX'), ('Power', 'Potência'), ('Bandwidth', 'Largura'), ('RX mod.', 'Modulação'),
    ('Busy lock', 'BCL'), ('Scan', 'Varredura'), ('Scramble', 'Scramble'), ('Encrypt', 'Encrypt'),
    ('DTMF group', 'Grupo DTMF'), ('PTT-ID', 'PTT-ID'), ('Banks', 'Bancos'));
  LARGURAS: array[0..15] of Integer = (44, 110, 84, 84, 64, 64, 64, 72, 76, 44, 72, 76, 66, 80, 56, 90);
var
  I: Integer;
  B: TButton;
  T: TTecla;
  Arquivo: string;
begin
  FRolagem := TRolagem.Create(Self);
  FRolagem.Parent := PainelConteudo;
  FRolagem.OnResize := RolagemResize;
  Cartoes.Parent := FRolagem;
  AplicaTema(Self);
  KeyPreview := True;
  FMenu := TMenu.DoRecurso;
  FMemoria := TMemoriaBJ8300.Create(FMenu);
  Caption := 'Tempra Link';
  LabelMarca.Caption := 'Tempra Link';
  LabelModelo.Caption := 'Bajeton BJ-8300'#13#10'Bajeton BJ-7800'#13#10'KSUN HF123D';
  LabelVersao.Caption := Tr('versão ', 'version ') + VERSAO_TEMPRA_LINK;
  ListaNav.Items.Text := Tr('Canais'#13#10'Bancos'#13#10'Rádio AM/FM/SSB'#13#10'Ajustes'#13#10'Logo de abertura'#13#10 +
                            'Controle remoto'#13#10'Mensagens'#13#10'Firmware'#13#10'Backup'#13#10'Registro',
                            'Channels'#13#10'Banks'#13#10'AM/FM/SSB radio'#13#10'Settings'#13#10'Boot logo'#13#10 +
                            'Remote control'#13#10'Messages'#13#10'Firmware'#13#10'Backup'#13#10'Log');
  BotaoAtualizar.Caption := Tr('Atualizar', 'Refresh');
  BotaoLer.Caption := Tr('Ler do rádio', 'Read from radio');
  BotaoGravarRadio.Caption := Tr('Gravar no rádio', 'Write to radio');
  BotaoDesfazer.Caption := Tr('Desfazer', 'Undo');
  BotaoCancelar.Caption := Tr('Cancelar', 'Cancel');

  // os canais
  Busca.TextHint := Tr('Buscar por nome, frequência ou tom', 'Search by name, frequency or tone');
  CheckVazios.Caption := Tr('Mostrar os vazios', 'Show empty ones');
  BotaoNovoCanal.Caption := Tr('Novo canal', 'New channel');
  BotaoApagarCanal.Caption := Tr('Apagar', 'Delete');
  BotaoImportarCsv.Caption := Tr('Importar CSV...', 'Import CSV...');
  BotaoExportarCsv.Caption := Tr('Exportar CSV...', 'Export CSV...');
  ItemCopiar.Caption := Tr('Copiar', 'Copy') + #9'Ctrl+C';
  ItemColar.Caption := Tr('Colar', 'Paste') + #9'Ctrl+V';
  ItemApagar.Caption := Tr('Apagar', 'Delete') + #9'Del';
  ItemApagar.OnClick := BotaoApagarCanalClick;
  // a ordem dos canais, como as linhas de uma planilha (o Ctrl++ e o Ctrl+- do GradeKeyDown)
  MenuCanais.Items.Add(NewLine);
  ItemInserirLinha := NewItem(Tr('Inserir linha', 'Insert row') + #9'Ctrl++', 0, False, True, ItemInserirLinhaClick, 0,
                              'ItemInserirLinha');
  ItemRemoverLinha := NewItem(Tr('Remover linha', 'Remove row') + #9'Ctrl+-', 0, False, True, ItemRemoverLinhaClick, 0,
                              'ItemRemoverLinha');
  ItemCompactar := NewItem(Tr('Compactar a numeração...', 'Compact the numbering...'), 0, False, True,
                           ItemCompactarClick, 0, 'ItemCompactar');
  MenuCanais.Items.Add([ItemInserirLinha, ItemRemoverLinha, ItemCompactar]);
  LabelVazio.Caption := Tr('Nenhum rádio lido ainda.'#13#10#13#10'Ligue o rádio normalmente, conecte o cabo e clique em Ler ' +
                           'do rádio: o Tempra Link confere o firmware dele e, se não for um com que ele trabalha, ' +
                           'oferece o certo. Ou abra um backup, na página Backup.',
                           'No radio read yet.'#13#10#13#10'Turn the radio on normally, connect the cable and click Read ' +
                           'from radio: Tempra Link checks its firmware and, if it is not one it works with, offers the ' +
                           'right one. Or open a backup, on the Backup page.');
  Grade.ColCount := Length(COLUNAS);
  for I := 0 to High(COLUNAS) do
  begin
    Grade.Cells[I, 0] := Tr(COLUNAS[I][True], COLUNAS[I][False]);
    Grade.ColWidths[I] := MulDiv(LARGURAS[I], CurrentPPI, 96);
  end;
  DialogoCsv.Filter := Tr('CSV do CHIRP (*.csv)|*.csv', 'CHIRP CSV (*.csv)|*.csv');
  DialogoSalvarCsv.Filter := DialogoCsv.Filter;

  // os bancos
  GradeBancos.Cells[0, 0] := Tr('Nº', 'No.');
  GradeBancos.Cells[1, 0] := Tr('Nome', 'Name');
  // o ativo de cada vigia (V4.4T): cada uma tem os seus, como o BANKS > ACTIVE do rádio os liga na que está em evidência
  GradeBancos.Cells[2, 0] := 'A';
  GradeBancos.Cells[3, 0] := 'B';
  GradeBancos.Cells[4, 0] := 'C';
  GradeBancos.Cells[5, 0] := Tr('Canais', 'Channels');
  GradeBancos.ColWidths[0] := MulDiv(40, CurrentPPI, 96);
  GradeBancos.ColWidths[1] := MulDiv(132, CurrentPPI, 96);
  GradeBancos.ColWidths[2] := MulDiv(46, CurrentPPI, 96);
  GradeBancos.ColWidths[3] := MulDiv(46, CurrentPPI, 96);
  GradeBancos.ColWidths[4] := MulDiv(46, CurrentPPI, 96);
  GradeBancos.ColWidths[5] := MulDiv(62, CurrentPPI, 96);
  LabelBancosNota.Caption := Tr(
    'Com bancos ativos numa vigia (as colunas A, B e C), o rádio mostra nela só os canais deles; sem nenhum, mostra ' +
    'todos. Cada vigia tem os seus desde a V4.4T; até a V4.3T valem os do A nas três. Para pôr um canal num banco, use ' +
    'a coluna Bancos na página Canais. Sem nome, o rádio mostra BANK 01 a BANK 16. Um banco ativo sem canal o rádio ' +
    'recusa: ele sai desligado na gravação. Depois de gravar os bancos, desligue e ligue o rádio: ele monta os bancos ' +
    'na partida.',
    'With active banks on a watch (the A, B and C columns), the radio shows only their channels on it; with none, it ' +
    'shows all. Each watch has its own since V4.4T; up to V4.3T, A''s apply to all three. To put a channel in a bank, ' +
    'use the Banks column on the Channels page. Without a name, the radio shows BANK 01 to BANK 16. The radio refuses ' +
    'an active bank with no channel: it is written turned off. After writing the banks, turn the radio off and on: it ' +
    'builds the banks at power-up.');
  // embaixo da nota: mudar o banco escolhido de lugar, e os bancos pelas zonas de fábrica (o lugar: ArrumaBancos)
  BotaoSubirBanco := TButton.Create(Self);
  BotaoSubirBanco.Parent := CartaoBancos;
  BotaoSubirBanco.Caption := Tr('▲  Subir o banco', '▲  Move bank up');
  BotaoSubirBanco.OnClick := BotaoSubirBancoClick;
  BotaoDescerBanco := TButton.Create(Self);
  BotaoDescerBanco.Parent := CartaoBancos;
  BotaoDescerBanco.Caption := Tr('▼  Descer o banco', '▼  Move bank down');
  BotaoDescerBanco.OnClick := BotaoDescerBancoClick;
  BotaoZonas := TButton.Create(Self);
  BotaoZonas.Parent := CartaoBancos;
  BotaoZonas.Caption := Tr('Bancos pelas zonas de fábrica...', 'Banks from the stock zones...');
  BotaoZonas.OnClick := BotaoZonasClick;
  LabelZonas := TLabel.Create(Self);
  LabelZonas.Parent := CartaoBancos;
  LabelZonas.AutoSize := False;
  LabelZonas.WordWrap := True;
  LabelZonas.Font := LabelBancosNota.Font;
  LabelZonas.StyleElements := LabelBancosNota.StyleElements;
  LabelZonas.Caption := Tr(
    'Subir e descer levam o banco escolhido na grade para o lugar do vizinho, com o nome, os canais e o ligado. As ' +
    'zonas: o firmware de fábrica guardava os canais em 15 zonas de 64 (1 a 64, 65 a 128...), e o TEMPRA não as usa. ' +
    'O botão põe os canais de cada zona no banco do mesmo número (1 a 15), sem tirá-los dos bancos em que já estão: ' +
    'serve para quem gravou o TEMPRA por cima do de fábrica.',
    'Up and down move the bank chosen in the grid to its neighbor''s place, with the name, the channels and the on/off. ' +
    'The zones: the stock firmware kept the channels in 15 zones of 64 (1 to 64, 65 to 128...), and TEMPRA does not ' +
    'use them. The button puts each zone''s channels in the bank with the same number (1 to 15), without taking them ' +
    'out of the banks they are already in: it is for those who flashed TEMPRA over the stock firmware.');

  // o rádio de AM, FM e SSB
  CheckVaziasRadio.Caption := Tr('Mostrar as vazias', 'Show empty ones');
  BotaoApagarRadio.Caption := Tr('Apagar', 'Delete');
  GradeRadio.Cells[COL_R_MEMORIA, 0] := Tr('Memória', 'Memory');
  GradeRadio.Cells[COL_R_NOME, 0] := Tr('Nome', 'Name');
  GradeRadio.Cells[COL_R_FREQ, 0] := Tr('Frequência', 'Frequency');
  GradeRadio.Cells[COL_R_LARGURA, 0] := Tr('Largura (SSB)', 'Bandwidth (SSB)');
  GradeRadio.Cells[COL_R_BFO, 0] := Tr('BFO em Hz (SSB)', 'BFO in Hz (SSB)');
  GradeRadio.ColWidths[COL_R_MEMORIA] := MulDiv(80, CurrentPPI, 96);
  GradeRadio.ColWidths[COL_R_NOME] := MulDiv(130, CurrentPPI, 96);
  GradeRadio.ColWidths[COL_R_FREQ] := MulDiv(110, CurrentPPI, 96);
  GradeRadio.ColWidths[COL_R_LARGURA] := MulDiv(110, CurrentPPI, 96);
  GradeRadio.ColWidths[COL_R_BFO] := MulDiv(120, CurrentPPI, 96);
  LabelRadioNota.Caption := Tr(
    'As 15 memórias de cada modo do rádio (o LSB, o USB e o CW usam as do SSB). Uma vazia nasce pela frequência: FM ' +
    'de 64 a 108 MHz; AM de 153 a 279, de 520 a 1710 e de 2300 a 30000 kHz; SSB de 150 a 30000 kHz. No rádio, elas ' +
    'se chamam pelo modo memória, e o nome aparece na tela.',
    'The 15 memories of each radio mode (LSB, USB and CW use the SSB ones). An empty one is created by typing its ' +
    'frequency: FM from 64 to 108 MHz; AM from 153 to 279, 520 to 1710 and 2300 to 30000 kHz; SSB from 150 to 30000 ' +
    'kHz. On the radio, they are recalled in memory mode, and the name shows on the screen.');

  // os ajustes
  BuscaAjuste.TextHint := Tr('Buscar ajuste', 'Search setting');
  for var P in FMenu.Pastas do
    if P.Itens.Count > 0 then
      ListaPastas.Items.AddObject(P.Nome, P);
  GradeAjustes.Cells[0, 0] := Tr('Item do menu', 'Menu item');
  GradeAjustes.Cells[1, 0] := Tr('Valor', 'Value');
  GradeAjustes.ColWidths[0] := MulDiv(240, CurrentPPI, 96);
  GradeAjustes.ColWidths[1] := MulDiv(220, CurrentPPI, 96);
  // o ROGER CUSTOM (v164), na pasta TX: o editor do Tempra Link do UV-17L
  LabelRoger.Caption := Tr('ROGER  ·  no item ROGER, acima, escolha qual destes o rádio toca',
                           'ROGER  ·  in the ROGER item, above, pick which of these the radio plays');
  LabelRogerDica.Caption := Tr(
    'Clique numa tecla do piano para ouvir; dois cliques, ou arrastar a tecla para a linha, põem a nota. Na linha, ' +
    'arraste a nota para cima e para baixo (o tom), pela ponta direita (a duração) e para os lados (a ordem). ' +
    'Espaço toca; Delete apaga.',
    'Click a piano key to hear it; double-click it, or drag it to the line, to add the note. On the line, drag the ' +
    'note up and down (the tone), by its right end (the length) and sideways (the order). Space plays; Delete removes.');
  // v192: as abas (3 melodias e 3 sons) e o painel do som, no lugar do editor de notas
  for var K := 0 to High(FAbasRoger) do
  begin
    FAbasRoger[K] := TButton.Create(Self);
    FAbasRoger[K].Parent := PainelRoger;
    FAbasRoger[K].Tag := K;
    if K < MELODIAS then
      FAbasRoger[K].Caption := Format('CUSTOM %d', [K + 1])
    else
      FAbasRoger[K].Caption := Format('SOUND %d', [K - MELODIAS + 1]);
    FAbasRoger[K].OnClick := AbaRogerClick;
  end;
  Destaca(FAbasRoger[0], tbPrincipal);
  LabelSom := TLabel.Create(Self);
  LabelSom.Parent := PainelRoger;
  LabelSom.AutoSize := False;
  LabelSom.WordWrap := True;
  LabelSomInicio := TLabel.Create(Self);
  LabelSomInicio.Parent := PainelRoger;
  LabelSomInicio.Caption := Tr('Começar em (s)', 'Start at (s)');
  EditSomInicio := TEdit.Create(Self);
  EditSomInicio.Parent := PainelRoger;
  EditSomInicio.Text := '0';
  EditSomInicio.OnChange := EditSomInicioChange;
  BotaoSomAbrir := TButton.Create(Self);
  BotaoSomOuvir := TButton.Create(Self);
  BotaoSomGravar := TButton.Create(Self);
  BotaoSomApagar := TButton.Create(Self);
  for var Bs in [BotaoSomAbrir, BotaoSomOuvir, BotaoSomGravar, BotaoSomApagar] do
    Bs.Parent := PainelRoger;
  BotaoSomAbrir.Caption := Tr('Abrir MP3 ou WAV...', 'Open MP3 or WAV...');
  BotaoSomOuvir.Caption := Tr('▶  Ouvir', '▶  Listen');
  BotaoSomGravar.Caption := Tr('Gravar no rádio', 'Write to radio');
  BotaoSomApagar.Caption := Tr('Apagar do rádio', 'Erase from radio');
  BotaoSomAbrir.OnClick := BotaoSomAbrirClick;
  BotaoSomOuvir.OnClick := BotaoSomOuvirClick;
  BotaoSomGravar.OnClick := BotaoSomGravarClick;
  BotaoSomApagar.OnClick := BotaoSomApagarClick;
  FDialogoSomRoger := TOpenDialog.Create(Self);
  FDialogoSomRoger.Filter := Tr('Sons|*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac|Todos os arquivos (*.*)|*.*',
                               'Sounds|*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac|All files (*.*)|*.*');
  BotaoOuvir.Caption := Tr('▶  Tocar', '▶  Play');
  BotaoTocarDaqui.Caption := Tr('▶  Da escolhida', '▶  From selected');
  LabelDuracaoNova.Caption := Tr('Notas novas', 'New notes');
  for var D in DURACOES_NOVAS do
    ComboDuracaoNova.Items.Add(Format('%d ms', [D]));
  ComboDuracaoNova.ItemIndex := 3;
  BotaoPausa.Caption := Tr('+ Pausa', '+ Pause');
  BotaoApagarNota.Caption := Tr('Apagar', 'Delete');
  LabelNotaEscolhida.Caption := Tr('Nota escolhida', 'Selected note');
  // a linha do tempo e o piano (o lugar: ArrumaRoger; até a 1.4 eram números de 96 dpi, e a 125% a linha caía em cima
  // dos botões)
  FLinhaRoger := TLinhaDoTempo.Create(Self);
  FLinhaRoger.Parent := PainelRoger;
  FLinhaRoger.DuracaoNova := 100;
  FLinhaRoger.OnAntes := RogerAntes;
  FLinhaRoger.OnMudou := RogerMudou;
  FLinhaRoger.OnEscolheu := RogerEscolheu;
  FLinhaRoger.OnFimDoSom := RogerFimDoSom;
  FLinhaRoger.OnTom :=
    procedure(Hz: Integer)
    begin
      FLinhaRoger.Para;
      TocaTom(Hz, 200);
    end;
  FTeclado := TTeclado.Create(Self);
  FTeclado.Parent := PainelRoger;
  FTeclado.OnToca :=
    procedure(Nota: Integer)
    begin
      FLinhaRoger.Para;
      TocaTom(HzDaNota(Nota), 350);
    end;
  FTeclado.OnPoe :=
    procedure(Nota: Integer)
    var
      N: TNota;
    begin
      N.Hz := HzDaNota(Nota);
      N.Ms := FLinhaRoger.DuracaoNova;
      PoeNoRoger(N);
    end;
  ComboModelos.Items.Add(Tr('Modelos...', 'Presets...'));
  ComboModelos.Items.AddStrings(NomesDosModelos);
  ComboModelos.ItemIndex := 0;
  BotaoImportarSom.Caption := Tr('Importar MIDI ou som...', 'Import MIDI or sound...');
  LabelInicio.Caption := Tr('Começar em (s)', 'Start at (s)');
  LabelDuracao.Caption := Tr('Duração (s)', 'Length (s)');
  DialogoSom.Filter := Tr('MIDI e sons|*.mid;*.midi;*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac|Todos os arquivos (*.*)|*.*',
                          'MIDI and sounds|*.mid;*.midi;*.mp3;*.wav;*.wma;*.m4a;*.aac;*.flac|All files (*.*)|*.*');

  // o firmware
  LabelArquivo.Caption := Tr('Firmware (arquivo .anc)', 'Firmware (.anc file)');
  BotaoEscolher.Caption := Tr('Escolher...', 'Browse...');
  LabelPassos.Caption := Tr(
    '1. Leia o rádio antes, na página Canais, para ter o backup dos canais e dos ajustes.'#13#10 +
    '2. Ligue o cabo no PC e no rádio, e escolha a porta do cabo no alto (o Bluetooth não grava firmware).'#13#10 +
    '3. Desligue o rádio e ligue-o segurando o PTT2 e o atalho, até aparecer UPDATE na tela.'#13#10 +
    '4. Clique em Gravar. Não desligue o rádio nem tire o cabo até o registro dizer que terminou; depois, desligue e ' +
    'ligue o rádio: em SYSTEM > VERSION aparece a versão nova. Num KSUN HF123D ou num BJ-7800, escolha o seu em ' +
    'SYSTEM > KEYPAD.' +
    #13#10#13#10 +
    'O arquivo é conferido inteiro antes de gravar (o tamanho, a camada KDH, os CRCs do cabeçalho, da tabela e de cada ' +
    'parte, e a marca do hardware, a mesma nos três rádios): o que não passa não vai para o rádio. Os de fábrica (o V0.12 ' +
    'do BJ-8300, o V0.17 do BJ-7800 e o V0.09 do KSUN HF123D) passam igual, e com o dele o rádio volta a ser como veio.',
    '1. Read the radio first, on the Channels page, to have the backup of the channels and settings.'#13#10 +
    '2. Connect the cable to the PC and to the radio, and choose the cable port at the top (Bluetooth does not flash ' +
    'firmware).'#13#10 +
    '3. Turn the radio off and turn it on holding PTT2 and the shortcut key, until UPDATE shows on screen.'#13#10 +
    '4. Click Flash. Do not turn the radio off or pull the cable until the log says it finished; then turn the radio ' +
    'off and on: SYSTEM > VERSION shows the new version. On a KSUN HF123D or a BJ-7800, choose yours in SYSTEM > KEYPAD.' +
    #13#10#13#10 +
    'The whole file is checked before flashing (the size, the KDH layer, the CRCs of the header, of the table and of ' +
    'each part, and the hardware tag, the same on the three radios): what fails does not go to the radio. The factory ' +
    'ones (V0.12 of the BJ-8300, V0.17 of the BJ-7800 and V0.09 of the KSUN HF123D) pass the same way, and with its own ' +
    'the radio goes back to how it came.');
  BotaoGravar.Caption := Tr('Gravar', 'Flash');
  BotaoVerificar.Caption := Tr('Verificar o rádio e o GitHub', 'Check the radio and GitHub');
  BotaoBaixar.Caption := Tr('Baixar e gravar a mais nova', 'Download and flash the newest');
  BotaoFabrica.Caption := Tr('Voltar ao de fábrica...', 'Back to factory...');
  MenuFabrica := TPopupMenu.Create(Self);
  for I := 0 to High(FABRICAS) do
    MenuFabrica.Items.Add(NewItem(Format('%s (%s)', [FABRICAS[I].Radio, FABRICAS[I].Versao]), 0, False, True,
                                  ItemFabricaClick, 0, 'ItemFabrica' + IntToStr(I)));
  DialogoFirmware.Filter := Tr('Firmware do BJ-8300 (*.anc)|*.anc|Todos os arquivos (*.*)|*.*',
                               'BJ-8300 firmware (*.anc)|*.anc|All files (*.*)|*.*');

  // o logo
  BotaoImagem.Caption := Tr('Escolher imagem...', 'Choose image...');
  RadioPreencher.Caption := Tr('Preencher a tela (corta as sobras)', 'Fill the screen (crops the rest)');
  RadioInteira.Caption := Tr('Mostrar inteira (faixas pretas)', 'Show it whole (black bars)');
  BotaoLerLogo.Caption := Tr('Ler do rádio', 'Read from radio');
  BotaoSalvarLogo.Caption := Tr('Salvar como PNG...', 'Save as PNG...');
  BotaoGravarLogo.Caption := Tr('Gravar no rádio', 'Write to radio');
  LabelLogoInfo.Caption := Tr('Escolha uma imagem, ou leia o logo que está no rádio.',
                              'Choose an image, or read the logo that is on the radio.');
  LabelLogoPassos.Caption := Tr(
    'Ler do rádio traz o logo que está nele (160 x 138), para ver ou salvar em PNG. O firmware TEMPRA grava o logo ' +
    'pelo cabo desde a V4.6T, e o Tempra Link confere lendo de volta. Imagens de 160 x 138 vão como estão; as outras se ' +
    'ajustam.',
    'Read from radio brings the logo it has (160 x 138), to view or save as PNG. The TEMPRA firmware writes the logo ' +
    'over the cable since V4.6T, and Tempra Link checks by reading back. 160 x 138 images go as they are; ' +
    'others are fitted.');
  DialogoImagem.Filter := Tr('Imagens|*.png;*.jpg;*.jpeg;*.bmp;*.gif|Todos os arquivos (*.*)|*.*',
                             'Images|*.png;*.jpg;*.jpeg;*.bmp;*.gif|All files (*.*)|*.*');
  DialogoSalvar.Filter := 'PNG (*.png)|*.png';

  // o backup
  BotaoAbrirBackup.Caption := Tr('Abrir backup...', 'Open backup...');
  BotaoSalvarBackup.Caption := Tr('Salvar backup...', 'Save backup...');
  BotaoPastaBackups.Caption := Tr('Abrir a pasta', 'Open the folder');
  BotaoLimparBackups.Caption := Tr('Limpar...', 'Clear...');
  BotaoPastaFirmware.Caption := Tr('Abrir a pasta', 'Open the folder');
  BotaoLimparFirmware.Caption := Tr('Limpar...', 'Clear...');
  LabelBackupNota.Caption := Tr(
    'O backup guarda os canais, os ajustes, os bancos, os textos, o DTMF, o WATCH, o VFO C e a calibração do rádio, ' +
    'com as mudanças que ainda não foram para ele. Abrir um backup e gravar no rádio o restaura: vai tudo o que nele ' +
    'é diferente do rádio, menos a calibração, que é de cada rádio. O backup do UV-17L não abre aqui: é de outro rádio.',
    'The backup keeps the radio''s channels, settings, banks, texts, DTMF, WATCH, VFO C and calibration, with the ' +
    'changes not yet written to it. Opening a backup and writing to the radio restores it: everything in it that ' +
    'differs from the radio is written, except the calibration, which belongs to each radio. A UV-17L backup does ' +
    'not open here: it is from another radio.');
  DialogoBackup.Filter := Tr('Backup do Tempra Link (*.tempra)|*.tempra', 'Tempra Link backup (*.tempra)|*.tempra');
  DialogoSalvarBackup.Filter := DialogoBackup.Filter;

  // os editores da célula, um de cada tipo, que vão para a grade que está sendo editada
  FEditor := TEdit.Create(Self);
  FEditor.Visible := False;
  FEditor.OnKeyDown := EditorKeyDown;
  FEditor.OnKeyPress := EditorKeyPress;
  FEditor.OnChange := EditorMudou;
  FEditor.OnExit := ConfirmaEdicao;
  FLista := TComboBox.Create(Self);
  FLista.Visible := False;
  FLista.Style := csDropDownList;
  FLista.DropDownCount := 20;
  FLista.OnKeyDown := EditorKeyDown;
  FLista.OnCloseUp := ListaCloseUp;
  FLista.OnSelect := ListaEscolheu;
  FLista.OnExit := ConfirmaEdicao;
  FPainelBancos := TPanel.Create(Self);
  FPainelBancos.Visible := False;
  FPainelBancos.Width := MulDiv(180, CurrentPPI, 96);
  FPainelBancos.Height := MulDiv(330, CurrentPPI, 96);
  FListaBancos := TCheckListBox.Create(Self);
  FListaBancos.Parent := FPainelBancos;
  FListaBancos.Align := alClient;
  B := TButton.Create(Self);
  B.Parent := FPainelBancos;
  B.Align := alBottom;
  B.Caption := 'OK';
  B.OnClick := BancosOkClick;
  for var C: TControl in [FEditor, FLista, FPainelBancos] do
    AplicaTema(C);

  // o controle remoto: o teclado como o do rádio, e o toque longo segurando o botão
  FTela := TBitmap.Create;
  FPagina := TPaginaMensagens.Create(Self);
  FPagina.Parent := CartaoMensagens;
  FPagina.Align := alClient;
  FPagina.OnConectar := procedure begin BotaoConectarClick(nil) end;
  FPagina.OnAviso := procedure(Msg: string) begin Alerta(Msg) end;
  FPagina.OnAjustes := procedure(Morse: Boolean) begin AbreAjustes(IfThen(Morse, 'MORSE', 'APRS (SMS)')) end;
  LabelAvisoCabo.Caption := Tr(
    'A tela do rádio vem pelo cabo e pelo Bluetooth; pelo Bluetooth, ela para enquanto o PTT está apertado. Com o ' +
    'cabo plugado, o microfone e o alto-falante podem passar a ser os do plugue: isso não foi testado no BJ.',
    'The radio screen comes over the cable and over Bluetooth; over Bluetooth, it pauses while PTT is held. With the ' +
    'cable plugged in, the microphone and speaker may become the plug''s: this was not tested on the BJ.');
  LabelControleNota.Caption := Tr(
    'Com o rádio ligado normalmente, Conectar liga o controle remoto; a tela ' +
    'do rádio vem junto e daí em diante muda com ela. As teclas daqui ficam apertadas no rádio enquanto o botão do ' +
    'mouse está apertado nelas: segurar 1 s é o toque longo. O PTT transmite enquanto estiver apertado, e o TX TIMEOUT ' +
    'do rádio vale também. Se o PC parar de mandar por 1 s, o rádio solta a tecla e o PTT sozinho. Com a tela do rádio ' +
    'apagada, que poupa a bateria, uma tecla dele a acende.',
    'With the radio on normally, Connect starts the remote control; the radio ' +
    'screen comes along and from then on changes with it. The keys here stay pressed on the radio while the mouse ' +
    'button is pressed on them: holding 1 s is the long press. PTT transmits while pressed, and the radio''s TX TIMEOUT ' +
    'also applies. If the PC stops sending for 1 s, the radio releases the key and the PTT by itself. With the radio ' +
    'screen turned off, which saves battery, a key on the radio turns it on.');
  // o teclado do PC, embaixo do aviso do cabo, ao lado do teclado do rádio (FormKeyDown)
  LabelTeclasRemoto := TLabel.Create(Self);
  LabelTeclasRemoto.Parent := CartaoControle;
  LabelTeclasRemoto.AutoSize := False;
  LabelTeclasRemoto.WordWrap := True;
  LabelTeclasRemoto.Font := LabelAvisoCabo.Font;
  LabelTeclasRemoto.StyleElements := LabelAvisoCabo.StyleElements;
  LabelTeclasRemoto.SetBounds(LabelAvisoCabo.Left, LabelAvisoCabo.Top + LabelAvisoCabo.Height + MulDiv(8, CurrentPPI, 96),
                              LabelAvisoCabo.Width, MulDiv(112, CurrentPPI, 96));
  LabelTeclasRemoto.Caption := Tr(
    'Pelo teclado do PC, com esta página aberta: as setas são o ▲ e o ▼, o Enter é o MENU, o Backspace e o Esc são o ' +
    'EXIT, os números, o * e o # são os do rádio, F2 e F3 são o PF2 e o PF3 (no KSUN HF123D e no BJ-7800, F4 é o VFO/MR ' +
    'e F5, o A/B; no BJ-7800, F6 é o BAND), e a barra de espaço é o PTT (só pelo Bluetooth). Segurar a tecla segura a do ' +
    'rádio, até a janela perder o foco.',
    'From the PC keyboard, with this page open: the arrows are ▲ and ▼, Enter is MENU, Backspace and Esc are EXIT, ' +
    'the digits, * and # are the radio''s, F2 and F3 are PF2 and PF3 (on the KSUN HF123D and the BJ-7800, F4 is VFO/MR ' +
    'and F5 is A/B; on the BJ-7800, F6 is BAND), and the space bar is PTT (over Bluetooth only). Holding a key holds the ' +
    'radio''s, until the window loses focus.');
  LabelRemoto.Caption := '';
  LabelTelaRadio.Caption := Tr('Tela do rádio', 'Radio screen');
  FChaveTela := TChave.Create(Self);
  FChaveTela.Parent := LabelTelaRadio.Parent;
  FChaveTela.SetBounds(MulDiv(124, CurrentPPI, 96), MulDiv(455, CurrentPPI, 96), MulDiv(200, CurrentPPI, 96),
                       MulDiv(26, CurrentPPI, 96));
  FChaveTela.Font := LabelTelaRadio.Font;
  FChaveTela.TextoLigada := Tr('Acesa', 'On');
  FChaveTela.TextoDesligada := Tr('Apagada', 'Off');
  FChaveTela.OnClick := ChaveTelaClick;
  // a roda da gravação do firmware, no começo da barra de baixo, que se desenha toda fora da tela antes de aparecer
  // (sem isso, a roda pisca: a tela pega a barra apagada antes de a roda se desenhar por cima)
  PainelBase.DoubleBuffered := True;
  FRoda := TRoda.Create(Self);
  FRoda.Parent := PainelBase;
  FRoda.SetBounds(LabelEstado.Left, LabelEstado.Top + (LabelEstado.Height - MulDiv(20, CurrentPPI, 96)) div 2,
                  MulDiv(20, CurrentPPI, 96), MulDiv(20, CurrentPPI, 96));
  LabelVelocidade.Font.Color := COR_TEXTO_FRACO;
  // a linha de cima com 4, os números em 4 linhas de 3, as laterais lado a lado e o PTT na largura toda
  for I := 0 to High(TECLAS_RADIO) + 1 do
  begin
    T := TTecla.Create(Self);
    // as medidas são as de 100%, e vêm antes do Parent: é ele que põe a tecla na escala da janela
    if I < 4 then
      T.SetBounds(I * (TECLA_LARGURA + TECLA_VAO), 0, TECLA_LARGURA, TECLA_ALTURA)
    else if I < 16 then
      T.SetBounds((I - 4) mod 3 * (TECLADO_LARGURA - DIGITO_LARGURA) div 2,
                  (1 + (I - 4) div 3) * (TECLA_ALTURA + TECLA_VAO), DIGITO_LARGURA, TECLA_ALTURA)
    else if I <= High(TECLAS_RADIO) then
      T.SetBounds(0, 5 * (TECLA_ALTURA + TECLA_VAO), TECLA_LARGURA, TECLA_ALTURA)   // o lugar, o MostraTeclado dá
    else
      T.SetBounds(0, 6 * (TECLA_ALTURA + TECLA_VAO), TECLADO_LARGURA, TECLA_ALTURA);
    T.Parent := PainelTeclado;
    if I <= High(TECLAS_RADIO) then
    begin
      T.Caption := TECLAS_RADIO[I].Texto;
      T.Letras := TECLAS_RADIO[I].Letras;
      T.Tag := TECLAS_RADIO[I].Codigo;
      T.Tipo := TECLAS_RADIO[I].Tipo;
      FTeclas := FTeclas + [T];
    end
    else
    begin
      FBotaoPtt := T;
      T.Caption := Tr('PTT  ·  segure para transmitir', 'PTT  ·  hold to transmit');
      T.Tag := -1;
      T.Tipo := ttPtt;
    end;
    // os números grandes, as setas médias, os nomes menores
    if Length(T.Caption) > 1 then
      T.Font.Height := -MulDiv(12, CurrentPPI, 96)
    else if T.Tipo = ttFuncao then
      T.Font.Height := -MulDiv(16, CurrentPPI, 96)
    else
      T.Font.Height := -MulDiv(20, CurrentPPI, 96);
    T.OnMouseDown := TeclaDesce;
    T.OnMouseUp := TeclaSobe;
  end;
  MostraTeclado(TECLADO_BJ8300);
  FSegurado := TTimer.Create(Self);
  FSegurado.Enabled := False;
  FSegurado.Interval := 100;
  FSegurado.OnTimer := ConfereSegurado;
  OnKeyUp := FormKeyUp;
  Application.OnDeactivate := AppDesativou;
  FTimerBanco := TTimer.Create(Self);
  FTimerBanco.Enabled := False;
  FTimerBanco.Interval := 800;
  FTimerBanco.OnTimer := TimerBancoTimer;

  for B in [BotaoGravarRadio, BotaoGravarLogo, BotaoGravar] do
    Destaca(B, tbPrincipal);
  ListaNav.ItemIndex := CARTAO_CANAIS;
  Mostra(CARTAO_CANAIS);
  ListaPastas.ItemIndex := 0;
  ListaAsPortas;
  // um .tempra na linha de comando (ou com dois cliques) abre o backup; um .anc vai para o firmware
  Arquivo := AncMaisNovo;
  if (ParamCount > 0) and SameText(ExtractFileExt(ParamStr(1)), EXTENSAO) then
    AbreBackup(ParamStr(1))
  else if (ParamCount > 0) and SameText(ExtractFileExt(ParamStr(1)), '.anc') then
    Arquivo := ParamStr(1);
  if Arquivo <> '' then
    AbreFirmware(Arquivo)
  else
    LabelInfo.Caption := Tr('Escolha o arquivo .anc do firmware, ou baixe abaixo o mais novo.',
                            'Choose the firmware .anc file, or download the newest below.');
  // as faixas, de baixo para cima (cada uma nasce no alto): o aviso dos canais, a velocidade, o firmware e o Tempra Link
  FFaixaCanais := NovaFaixa(COR_ESCOLHIDA, COR_TEXTO, FTextoCanais, Tr('Desfazer', 'Undo'), FaixaCanaisClick);
  FFaixaVelocidade := NovaFaixa(COR_MUDOU, COR_AMBAR, FTextoVelocidade, Tr('Não mostrar mais', 'Do not show again'),
                                FaixaVelocidadeClick);
  // 1.7: as do firmware e do Tempra Link novos no âmbar da velocidade, que chama a atenção (pedido do dono)
  FFaixaFirmware := NovaFaixa(COR_MUDOU, COR_AMBAR, FTextoFirmware, Tr('Ver e gravar', 'See and flash'),
                              FaixaFirmwareClick);
  FFaixaPrograma := NovaFaixa(COR_MUDOU, COR_AMBAR, FTextoPrograma, Tr('Atualizar...', 'Update...'),
                              FaixaProgramaClick);
  MostraMemoria;
  MostraVersoes;
  MostraGuardados;
  // 1.5: as telas em qualquer escala (ArrumaTudo). Os textos que podem não caber numa linha cortam com reticências e
  // aparecem inteiros na dica do mouse; a página que não cabe na janela rola (ArrumaPagina), e a janela, nunca.
  AutoScroll := False;
  LabelEstado.ShowHint := True;
  for var L in [LabelTitulo, LabelRoger, LabelRogerInfo] do
  begin
    L.AutoSize := False;
    L.EllipsisPosition := epEndEllipsis;
  end;
  LabelRogerInfo.Alignment := taLeftJustify;
  FArrumado := True;
  ArrumaTudo;
  JanelaViva := True;
  ApagaAntigo(ParamStr(0));   // o que a atualização do Tempra Link deixou
  ProcuraRelease;
end;

procedure TFormPrincipal.FormShow(Sender: TObject);
begin
  CabeNaTela;
end;

// o lugar da página muda com a janela, com uma faixa que aparece no alto e com as próprias barras
procedure TFormPrincipal.RolagemResize(Sender: TObject);
begin
  ArrumaTudo;
end;

procedure TFormPrincipal.FormAfterMonitorDpiChanged(Sender: TObject; OldDPI, NewDPI: Integer);
begin
  CabeNaTela;
  ArrumaTudo;
end;

// A janela na tela em que está (1.5): o mínimo dela não passa da área útil do monitor, e ela fica inteira lá dentro.
procedure TFormPrincipal.CabeNaTela;
var
  Area: TRect;
begin
  Area := Monitor.WorkareaRect;
  Constraints.MinWidth := Min(Escala(Self, JANELA_MIN_LARGURA), Area.Width);
  Constraints.MinHeight := Min(Escala(Self, JANELA_MIN_ALTURA), Area.Height);
  if WindowState = wsNormal then
    BoundsRect := NaTela(BoundsRect, Area);
end;

// As telas que mudam com a escala e com o texto (1.5): cada uma parte das medidas do .dfm, na escala da janela, e
// cresce onde o texto pedir. Roda depois do FormCreate, a cada mudança de tamanho ou de escala, ao trocar de página e
// quando muda um texto que pode pedir outra linha. Só arruma a página à vista: as outras, ao aparecerem (Mostra).
procedure TFormPrincipal.ArrumaTudo;
var
  Y: Integer;
begin
  if not FArrumado then
    Exit;
  LabelModelo.Top := LabelMarca.Top + LabelMarca.Height + Escala(Self, 1);
  Y := LabelModelo.Top + LabelModelo.Height + Escala(Self, 14);
  ListaNav.SetBounds(0, Y, ListaNav.Width, LabelVersao.Top - Escala(Self, 18) - Y);
  ArrumaTopo;
  case Cartoes.ActiveCardIndex of
    CARTAO_BANCOS: ArrumaBancos;
    CARTAO_RADIO: AjustaAltura(LabelRadioNota, 32);
    CARTAO_AJUSTES: ArrumaRoger;
    CARTAO_CONTROLE: AjustaAltura(LabelTeclasRemoto, 112);
    CARTAO_MENSAGENS: FPagina.Arruma;
    CARTAO_FIRMWARE: ArrumaFirmware;
    CARTAO_BACKUP: ArrumaBackup;
  end;
  ArrumaFaixas;
  ArrumaPagina;   // se uma barra aparecer ou sumir, a largura é outra, e o RolagemResize arruma tudo de novo
end;

// O quanto a página pede; o que faltar na janela, ela rola. O controle remoto e o firmware vão até o último controle
// deles, e a pasta TX dos Ajustes tem a lista inteira e, embaixo dela, o editor do ROGER.
procedure TFormPrincipal.ArrumaPagina;
var
  Fim: Integer;
begin
  Fim := 0;
  case Cartoes.ActiveCardIndex of
    CARTAO_CONTROLE:
      Fim := Max(LabelControleNota.BoundsRect.Bottom, LabelTeclasRemoto.BoundsRect.Bottom);
    CARTAO_FIRMWARE:
      Fim := BotaoPrograma.BoundsRect.Bottom + Escala(Self, 8);
    CARTAO_AJUSTES:
      if PainelRoger.Visible then
        Fim := GradeAjustes.Margins.Top + GradeAjustes.RowCount * GradeAjustes.DefaultRowHeight +
               GradeAjustes.Margins.Bottom + PainelRoger.Height;
  end;
  FRolagem.Pede(Escala(Self, PAGINA_LARGURA), Max(Escala(Self, PAGINA_ALTURA), Fim));
end;

// O título da página e a escolha da porta, que cede lugar a ele numa janela estreita; o que não couber do título sai com
// reticências, e inteiro na dica do mouse.
procedure TFormPrincipal.ArrumaTopo;
var
  W, Direita, Porta: Integer;
begin
  W := LarguraDoTexto(LabelTitulo);
  Direita := BotaoAtualizar.Left - Escala(Self, 6);
  Porta := EnsureRange(Direita - Escala(Self, 12) - LabelTitulo.Left - W, Escala(Self, 90), Escala(Self, 220));
  ComboPorta.SetBounds(Direita - Porta, ComboPorta.Top, Porta, ComboPorta.Height);
  SendMessage(ComboPorta.Handle, CB_SETDROPPEDWIDTH, Escala(Self, 220), 0);   // a lista aberta, sempre inteira
  LabelTitulo.Width := Max(0, Min(W, ComboPorta.Left - Escala(Self, 12) - LabelTitulo.Left));
  LabelTitulo.Hint := LabelTitulo.Caption;
  LabelTitulo.ShowHint := LabelTitulo.Width < W;
end;

// a nota, os dois botões de mover, o das zonas e a nota dele, um embaixo do outro
procedure TFormPrincipal.ArrumaBancos;
var
  X, Y, W, A: Integer;
begin
  X := LabelBancosNota.Left;
  LabelBancosNota.Width := Min(Escala(Self, 440), CartaoBancos.ClientWidth - X - Escala(Self, 8));
  Y := AjustaAltura(LabelBancosNota, 96) + Escala(Self, 12);
  W := Max(Escala(Self, 150), Max(LarguraDoTexto(BotaoSubirBanco), LarguraDoTexto(BotaoDescerBanco)));
  A := Escala(Self, 33);
  BotaoSubirBanco.SetBounds(X, Y, W, A);
  BotaoDescerBanco.SetBounds(X + W + Escala(Self, 8), Y, W, A);
  Y := Y + A + Escala(Self, 24);
  BotaoZonas.SetBounds(X, Y, Max(Escala(Self, 240), LarguraDoTexto(BotaoZonas)), A);
  LabelZonas.SetBounds(X, Y + A + Escala(Self, 8), LabelBancosNota.Width, LabelZonas.Height);
  AjustaAltura(LabelZonas, 96);
end;

// o firmware de cima para baixo: a escolha do arquivo fica, e o resto desce o que os textos pedirem
procedure TFormPrincipal.ArrumaFirmware;
var
  Y: Integer;
begin
  LabelPassos.Top := AjustaAltura(LabelInfo, 48) + Escala(Self, 8);
  BotaoGravar.Top := AjustaAltura(LabelPassos, 150) + Escala(Self, 10);
  BotaoGravar.Width := Max(Escala(Self, 130), LarguraDoTexto(BotaoGravar));
  LabelVersoes.Top := BotaoGravar.Top + BotaoGravar.Height + Escala(Self, 21);
  Y := AjustaAltura(LabelVersoes, 48) + Escala(Self, 8);
  Y := Enfileira(LabelVersoes.Left, Y, LabelVersoes.Left + LabelVersoes.Width, 33, 8,
                 [Peca(BotaoVerificar, 0, 200), Peca(BotaoBaixar, 10, 230), Peca(BotaoFabrica, 10, 230)]);
  // os firmwares baixados: o resumo numa linha, e os dois botões ao lado (juntos para a linha de baixo, se não
  // couberem)
  Y := Enfileira(LabelVersoes.Left, Y + Escala(Self, 10), LabelVersoes.Left + LabelVersoes.Width, 33, 8,
                 [Peca(LabelBaixados, 0, 0, 8), Peca(BotaoPastaFirmware, 12, 140),
                  Peca(BotaoLimparFirmware, 8, 120, 0, True)]);
  LabelPrograma.Top := Y + Escala(Self, 23);
  BotaoPrograma.SetBounds(LabelPrograma.Left, AjustaAltura(LabelPrograma, 18) + Escala(Self, 6),
                          Max(Escala(Self, 300), LarguraDoTexto(BotaoPrograma)), BotaoPrograma.Height);
end;

// O backup de cima para baixo: os dois botões do backup aberto, a nota, e os backups automáticos com os botões deles.
procedure TFormPrincipal.ArrumaBackup;
var
  X, Y, Direita: Integer;
begin
  X := LabelBackupNota.Left;
  Direita := X + LabelBackupNota.Width;
  Y := Enfileira(X, AjustaAltura(LabelBackup, 40) + Escala(Self, 12), Direita, 33, 8,
                 [Peca(BotaoAbrirBackup, 0, 160), Peca(BotaoSalvarBackup, 10, 160)]);
  LabelBackupNota.Top := Y + Escala(Self, 15);
  LabelAutomaticos.SetBounds(X, AjustaAltura(LabelBackupNota, 64) + Escala(Self, 16), LabelBackupNota.Width,
                             LabelAutomaticos.Height);
  Enfileira(X, AjustaAltura(LabelAutomaticos, 40) + Escala(Self, 8), Direita, 33, 8,
            [Peca(BotaoPastaBackups, 0, 160), Peca(BotaoLimparBackups, 10, 160)]);
end;

// O ROGER CUSTOM de cima para baixo, nas medidas do .dfm: o título e o resumo das notas (numa linha só dele se os dois
// não couberem lado a lado), a dica, os botões, a linha do tempo, o piano e as duas linhas de baixo. O painel fica da
// altura do que tem.
procedure TFormPrincipal.ArrumaRoger;
var
  M, Direita, T, I, Y: Integer;
begin
  M := Escala(Self, 16);
  Direita := PainelRoger.ClientWidth - M;
  T := LarguraDoTexto(LabelRoger);
  I := LarguraDoTexto(LabelRogerInfo);
  LabelRoger.SetBounds(M, Escala(Self, 6), Min(T, Direita - M), LabelRoger.Height);
  if M + T + Escala(Self, 16) + I <= Direita then
    LabelRogerInfo.SetBounds(Direita - I, LabelRoger.Top, I, LabelRogerInfo.Height)
  else
    LabelRogerInfo.SetBounds(M, LabelRoger.Top + LabelRoger.Height + Escala(Self, 3), Min(I, Direita - M),
                             LabelRogerInfo.Height);
  for var L in [LabelRoger, LabelRogerInfo] do
  begin
    L.Hint := L.Caption;
    L.ShowHint := L.Width < LarguraDoTexto(L);
  end;
  Y := Enfileira(M, Max(LabelRoger.BoundsRect.Bottom, LabelRogerInfo.BoundsRect.Bottom) + Escala(Self, 6), Direita,
                 28, 6, [Peca(FAbasRoger[0], 0, 86), Peca(FAbasRoger[1], 4, 86), Peca(FAbasRoger[2], 4, 86),
                         Peca(FAbasRoger[3], 14, 86), Peca(FAbasRoger[4], 4, 86), Peca(FAbasRoger[5], 4, 86)]);
  LabelRogerDica.SetBounds(M, Y + Escala(Self, 6), Direita - M, LabelRogerDica.Height);
  Y := AjustaAltura(LabelRogerDica, 30) + Escala(Self, 6);
  // v192: numa aba SOUND, o painel do som no lugar do editor de notas
  for var C in TArray<TControl>.Create(BotaoOuvir, BotaoTocarDaqui, LabelDuracaoNova, ComboDuracaoNova, BotaoPausa,
                BotaoApagarNota, FLinhaRoger, FTeclado, LabelNotaEscolhida, EditHz, LabelHz, EditMs, LabelMs,
                LabelNomeNota, BotaoImportarSom, LabelInicio, EditInicio, LabelDuracao, EditDuracao, ComboModelos) do
    C.Visible := FAbaRoger < MELODIAS;
  for var C in TArray<TControl>.Create(LabelSom, LabelSomInicio, EditSomInicio, BotaoSomAbrir, BotaoSomOuvir,
                BotaoSomGravar, BotaoSomApagar) do
    C.Visible := FAbaRoger >= MELODIAS;
  if FAbaRoger >= MELODIAS then
  begin
    LabelSom.SetBounds(M, Y, Direita - M, LabelSom.Height);
    Y := Enfileira(M, AjustaAltura(LabelSom, 40) + Escala(Self, 10), Direita, 30, 6,
                   [Peca(BotaoSomAbrir, 0, 170), Peca(LabelSomInicio, 12, 92, 7), Peca(EditSomInicio, 2, 50, 3, True),
                    Peca(BotaoSomOuvir, 12, 100)]);
    Y := Enfileira(M, Y + Escala(Self, 10), Direita, 30, 6,
                   [Peca(BotaoSomGravar, 0, 150), Peca(BotaoSomApagar, 8, 150)]);
    PainelRoger.Height := Y + Escala(Self, 8);
    Exit;
  end;
  Y := Enfileira(M, Y, Direita, 30, 6,
                 [Peca(BotaoOuvir, 0, 100), Peca(BotaoTocarDaqui, 6, 124), Peca(LabelDuracaoNova, 16, 74, 7),
                  Peca(ComboDuracaoNova, 2, 84, 3, True), Peca(BotaoPausa, 10, 84), Peca(BotaoApagarNota, 6, 84)]);
  FLinhaRoger.SetBounds(M, Y + Escala(Self, 6), Direita - M, Escala(Self, 150));
  FTeclado.SetBounds(M, FLinhaRoger.Top + FLinhaRoger.Height + Escala(Self, 8), Direita - M, Escala(Self, 66));
  Y := Enfileira(M, FTeclado.Top + FTeclado.Height + Escala(Self, 8), Direita, 23, 6,
                 [Peca(LabelNotaEscolhida, 0, 96, 4), Peca(EditHz, 2, 60, 0, True), Peca(LabelHz, 4, 22, 4, True),
                  Peca(EditMs, 4, 56, 0, True), Peca(LabelMs, 4, 22, 4, True), Peca(LabelNomeNota, 6, 120, 4)]);
  Y := Enfileira(M, Y + Escala(Self, 9), Direita, 30, 6,
                 [Peca(BotaoImportarSom, 0, 180), Peca(LabelInicio, 12, 92, 7), Peca(EditInicio, 2, 50, 3, True),
                  Peca(LabelDuracao, 12, 74, 7), Peca(EditDuracao, 2, 50, 3, True), Peca(ComboModelos, 14, 150, 3)]);
  PainelRoger.Height := Y + Escala(Self, 8);
end;

procedure TFormPrincipal.FormDestroy(Sender: TObject);
begin
  JanelaViva := False;
  FTela.Free;
  FImagem.Free;
  FMemoria.Free;
  FMenu.Free;
end;

procedure TFormPrincipal.CreateWnd;
begin
  inherited;
  DragAcceptFiles(Handle, True);
end;

// Um .tempra abre o backup, um .csv entra nos canais, e o resto vai para o logo.
procedure TFormPrincipal.WMDropFiles(var Msg: TWMDropFiles);
var
  Nome: array[0..MAX_PATH] of Char;
  Ext: string;
begin
  if (FTarefa = nil) and (DragQueryFile(Msg.Drop, 0, Nome, Length(Nome)) > 0) then
  begin
    Ext := ExtractFileExt(Nome);
    if SameText(Ext, EXTENSAO) then
    begin
      if DescartaMudancas then
      begin
        Mostra(CARTAO_CANAIS);
        AbreBackup(Nome);
      end;
    end
    else if SameText(Ext, '.anc') then
    begin
      Mostra(CARTAO_FIRMWARE);
      AbreFirmware(Nome);
    end
    else if SameText(Ext, '.csv') and not FMemoria.Vazia then
    begin
      Mostra(CARTAO_CANAIS);
      DialogoCsv.FileName := Nome;
      BotaoImportarCsvClick(nil);
    end
    else
    begin
      Mostra(CARTAO_LOGO);
      AbreImagem(Nome);
    end;
  end;
  DragFinish(Msg.Drop);
end;

procedure TFormPrincipal.Mostra(Cartao: Integer);
begin
  // 1.4: com o controle remoto ligado, as outras páginas ficam paradas (os botões delas dependem do rádio livre): ficam a
  // dele e a das mensagens, e o aviso diz como sair
  if RemotoLigado and not (Cartao in CARTOES_DO_REMOTO) then
  begin
    ListaNav.ItemIndex := Cartoes.ActiveCardIndex;
    Alerta(Tr('O controle remoto está ligado, e as outras páginas ficam paradas enquanto ele estiver. Para usá-las, ' +
              'toque em Desconectar.',
              'The remote control is on, and the other pages wait while it is. To use them, click Disconnect.'));
    Exit;
  end;
  CancelaEdicao;
  SoltaDoTeclado;
  if Cartao <> CARTAO_CANAIS then
    AvisaCanais('');
  ListaNav.ItemIndex := Cartao;
  Cartoes.ActiveCardIndex := Cartao;
  LabelTitulo.Caption := ListaNav.Items[Cartao];
  FRolagem.AoComeco;
  ArrumaTudo;   // a página que aparece tem o tamanho de agora só depois de aparecer
  FPagina.Chat.Aparece(Cartao = CARTAO_MENSAGENS);
  ListaNav.Invalidate;
end;

// Uma pasta dos Ajustes, de outra página. Com o controle remoto ligado, ele se desliga antes, e o Terminou a abre.
procedure TFormPrincipal.AbreAjustes(const Pasta: string);
begin
  if RemotoLigado then
  begin
    FPastaDepois := Pasta;
    FRemoto.Parar := True;
    Exit;
  end;
  Mostra(CARTAO_AJUSTES);
  ListaPastas.ItemIndex := ListaPastas.Items.IndexOf(Pasta);
  ListaPastasClick(nil);
  if FMemoria.Vazia then
    Avisa(Tr('Leia o rádio para ver e mudar os ajustes dele.', 'Read the radio to see and change its settings.'));
end;

procedure TFormPrincipal.PaintMarcaPaint(Sender: TObject);
var
  G: TGPGraphics;
begin
  G := TGPGraphics.Create(PaintMarca.Canvas.Handle);
  try
    DesenhaMarca(G, 0.5, 0.5, PaintMarca.Width - 1);
  finally
    G.Free;
  end;
end;

procedure TFormPrincipal.ListaNavClick(Sender: TObject);
begin
  if ListaNav.ItemIndex >= 0 then
    Mostra(ListaNav.ItemIndex);
end;

// a navegação nas cores do rádio: o escolhido com a faixa verde à esquerda; com o controle remoto ligado, as outras
// páginas apagadas
procedure TFormPrincipal.ListaNavDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
begin
  // 1.7: a aba Firmware em âmbar e negrito enquanto houver firmware ou Tempra Link novo (menos com o remoto ligado,
  // que apaga as outras páginas)
  if (Index = CARTAO_FIRMWARE) and not RemotoLigado and (FirmwareNovo or ProgramaNovo) then
    ItemDeLista(ListaNav, Index, Rect, Index = ListaNav.ItemIndex, State, COR_NAV, COR_AMBAR, 14, True)
  else
    ItemDeLista(ListaNav, Index, Rect, Index = ListaNav.ItemIndex, State, COR_NAV,
                IfThen(RemotoLigado and not (Index in CARTOES_DO_REMOTO), COR_TEXTO_APAGADO, COR_TEXTO_FRACO), 14);
end;

function TFormPrincipal.RemotoLigado: Boolean;
begin
  Result := (FTarefa <> nil) and (FAcao = acRemoto);
end;

// o teclado do PC vai ao rádio: o controle remoto ligado, a página dele aberta e nenhum campo ou lista com o foco
function TFormPrincipal.TecladoNoRemoto: Boolean;
begin
  Result := (FRemoto <> nil) and (ListaNav.ItemIndex = CARTAO_CONTROLE) and PainelTeclado.Enabled and
            not (ActiveControl is TCustomEdit) and not (ActiveControl is TCustomComboBox);
end;

{ 1.4: com o foco num botão, a VCL pede as setas, o Enter e o Esc à janela como teclas de diálogo (o foco andava pelos
  botões e o Enter apertava o Desconectar) antes de o FormKeyDown vê-las. Com o teclado no rádio, elas seguem o caminho
  das outras teclas e vão ao remoto; as setas para os lados, que o rádio não tem, não fazem nada. }
procedure TFormPrincipal.CMDialogKey(var Message: TCMDialogKey);
begin
  if TecladoNoRemoto and (Message.CharCode in [VK_RETURN, VK_ESCAPE, VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN]) then
    Message.Result := 0
  else
    inherited;
end;

{ O Ctrl+Z, e o teclado do PC no controle remoto, com a página dele aberta e ligado: a tecla do rádio fica apertada
  enquanto a do PC estiver (a repetição do Windows não aperta de novo), uma por vez. O Ctrl ou o Alt sozinhos não vão ao
  rádio; o AltGr (os dois juntos) vai, porque dá o * e o # em alguns teclados. }
procedure TFormPrincipal.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  T: TTecla;
begin
  // nas Mensagens, o Ctrl+Z é o da caixa em que se escreve
  if (Key = Ord('Z')) and (ssCtrl in Shift) and not (ssAlt in Shift) and not FEditor.Visible and
     (ListaNav.ItemIndex <> CARTAO_MENSAGENS) then
  begin
    BotaoDesfazerClick(nil);
    Key := 0;
    Exit;
  end;
  if not TecladoNoRemoto or ((ssCtrl in Shift) <> (ssAlt in Shift)) then
    Exit;
  if Key = FTeclaVk then
  begin
    Key := 0;
    Exit;
  end;
  T := TeclaDoRemoto(Key);
  if T = nil then
    Exit;
  SoltaDoTeclado;
  TeclaDesce(T, mbLeft, [], 0, 0);
  // apertou mesmo (pelo cabo, o PTT abre o aviso e não aperta)
  if FSegurado.Enabled then
  begin
    FTeclaVk := Key;
    FTeclaControle := T;
    T.Aperta;
  end;
  Key := 0;
end;

procedure TFormPrincipal.AbreImagem(const Caminho: string);
var
  W: TWICImage;
  L: TBytes;
begin
  W := TWICImage.Create;
  try
    W.LoadFromFile(Caminho);
    L := ImagemParaLogo(W, RadioInteira.Checked);
  except
    on E: Exception do
    begin
      W.Free;
      LabelLogoInfo.Font.Color := COR_VERMELHO;
      LabelLogoInfo.Caption := Format(Tr('Não deu para abrir %s: %s', 'Could not open %s: %s'),
                                      [ExtractFileName(Caminho), E.Message]);
      Exit;
    end;
  end;
  FImagem.Free;
  FImagem := W;
  if (W.Width = LOGO_LARGURA) and (W.Height = LOGO_ALTURA) then
    MostraLogo(L, Format(Tr('%s, 160 x 138: vai como está.', '%s, 160 x 138: goes as it is.'),
                         [ExtractFileName(Caminho)]))
  else
    MostraLogo(L, Format('%s, %d x %d.', [ExtractFileName(Caminho), W.Width, W.Height]));
end;

procedure TFormPrincipal.AbreBackup(const Caminho: string);
begin
  try
    FMemoria.Abre(Caminho);
  except
    on E: Exception do
    begin
      Registra(Format(Tr('Não deu para abrir %s: %s', 'Could not open %s: %s'), [ExtractFileName(Caminho), E.Message]));
      Application.MessageBox(PChar(E.Message), PChar(Caption), MB_OK or MB_ICONWARNING);
      Exit;
    end;
  end;
  FOrigem := ExtractFileName(Caminho);
  FNovo := 0;
  Registra(Format(Tr('Backup aberto: %s.', 'Backup opened: %s.'), [Caminho]));
  MostraMemoria;
end;

// A prévia mostra o logo inteiro, com as cores já em RGB565.
procedure TFormPrincipal.MostraLogo(const L: TBytes; const Info: string);
var
  B: TBitmap;
begin
  FLogo := L;
  B := LogoParaBitmap(L);
  try
    Previa.Picture.Assign(B);
  finally
    B.Free;
  end;
  LabelLogoInfo.Font.Color := COR_TEXTO;
  LabelLogoInfo.Caption := Info;
  Habilita;
end;

procedure TFormPrincipal.MostraTopo;
var
  N: Integer;
begin
  if FMemoria.Vazia then
  begin
    LabelRadio.Caption := Tr('Nenhum rádio lido', 'No radio read');
    LabelRadio.Font.Color := COR_TEXTO_FRACO;
    Exit;
  end;
  N := Length(FMemoria.Mudancas);
  if N > 0 then
  begin
    LabelRadio.Caption := Format(Tr('Firmware %s · %s · %d %s que ainda não foram para o rádio',
                                    'Firmware %s · %s · %d %s not yet written to the radio'),
                                 [FMemoria.Versao, FOrigem, N, IfThen(N = 1, Tr('mudança', 'change'),
                                                                      Tr('mudanças', 'changes'))]);
    LabelRadio.Font.Color := COR_AMBAR;
  end
  else
  begin
    LabelRadio.Caption := Format('Firmware %s · %s, %s',
                                 [FMemoria.Versao, FOrigem, FormatDateTime('dd/mm/yyyy hh:nn', FMemoria.Lida)]);
    LabelRadio.Font.Color := COR_TEXTO_FRACO;
  end;
end;

// O alto da janela e as páginas que dependem da memória: o rádio lido ou o backup aberto.
procedure TFormPrincipal.MostraMemoria;
begin
  CancelaEdicao;
  AvisaCanais('');
  if FMemoria.Vazia then
    LabelBackup.Caption := Tr('Nada lido ainda.', 'Nothing read yet.')
  else
    LabelBackup.Caption := Format(Tr('Aberto: %s'#13#10'Firmware %s, lido em %s. %d canais salvos.',
                                     'Open: %s'#13#10'Firmware %s, read on %s. %d channels saved.'),
                                  [FOrigem, FMemoria.Versao, FormatDateTime('dd/mm/yyyy hh:nn', FMemoria.Lida),
                                   FMemoria.Salvos]);
  if FMemoria.Vazia then
    FNotas := nil
  else
    FNotas := FMemoria.Notas(FMelodia);
  PreencheGrade;
  PreencheBancos;
  PreencheRadio;
  PreencheAjustes;
  PreencheNotas;
  MostraTopo;
  Habilita;
end;

// Depois de cada mudança: o alto, as contagens e os botões.
procedure TFormPrincipal.Mudou;
begin
  MostraTopo;
  if not FMemoria.Vazia then
  begin
    LabelContagem.Caption := Format(Tr('%d canais salvos de %d', '%d channels saved out of %d'), [FMemoria.Salvos, CANAIS]);
    LabelContagemRadio.Caption := Format(Tr('%d memórias salvas de %d', '%d memories saved out of %d'),
                                         [FMemoria.MemoriasRadio, 3 * MEMORIAS_RADIO]);
  end;
  Habilita;
end;

procedure TFormPrincipal.PreencheLinhaDoCanal(L, N: Integer);
var
  C: TCanal;
  K: Integer;
  Linhas: TArray<string>;
begin
  C := FMemoria.Canal(N);
  if C.Existe then
    Linhas := [IntToStr(N), C.Nome, FrequenciaTexto(C.RX), IfThen(C.TX = 0, Tr('sem TX', 'no TX'), FrequenciaTexto(C.TX)),
               TomTexto(C.TomRX), TomTexto(C.TomTX), Potencia(C.Potencia), IfThen(C.Estreito, 'NARROW', 'WIDE'),
               IfThen(C.AM, 'AM', 'FM'), SimNao(C.BCL), SimNao(C.Varre), TextoScramble(C.Scramble),
               TextoEncrypt(C.Encrypt), IntToStr(C.Scode + 1), PTT_IDS[C.PttId], TextoBancos(C.Bancos)]
  else
    Linhas := [IntToStr(N)];
  Grade.Rows[L].Clear;
  for K := 0 to High(Linhas) do
    Grade.Cells[K, L] := Linhas[K];
end;

// Os canais na grade: os salvos (e os vazios, se pedido, e o novo) que casam com a busca.
procedure TFormPrincipal.PreencheGrade;
var
  N, L: Integer;
  Busca_, Linha: string;
begin
  LabelVazio.Visible := FMemoria.Vazia;
  Grade.Visible := not FMemoria.Vazia;
  PainelFiltro.Visible := not FMemoria.Vazia;
  if FMemoria.Vazia then
    Exit;
  Busca_ := UpperCase(Trim(Busca.Text));
  FLinhas := nil;
  Grade.RowCount := CANAIS + 1;
  for N := 1 to CANAIS do
  begin
    if not FMemoria.Canal(N).Existe and not CheckVazios.Checked and (N <> FNovo) then
      Continue;
    L := Length(FLinhas) + 1;
    PreencheLinhaDoCanal(L, N);
    if Busca_ <> '' then
    begin
      Linha := UpperCase(string.Join(' ', Grade.Rows[L].ToStringArray));
      if not Linha.Contains(Busca_) then
        Continue;
    end;
    FLinhas := FLinhas + [N];
  end;
  Grade.RowCount := Max(2, Length(FLinhas) + 1);
  if FLinhas = nil then
    Grade.Rows[1].Clear;
  Mudou;
end;

procedure TFormPrincipal.PreencheBancos;
var
  K, I: Integer;
begin
  GradeBancos.RowCount := BANCOS + 1;
  for K := 0 to BANCOS - 1 do
  begin
    GradeBancos.Cells[0, K + 1] := IntToStr(K + 1);
    if FMemoria.Vazia then
    begin
      for I := 1 to 5 do
        GradeBancos.Cells[I, K + 1] := '';
    end
    else
    begin
      GradeBancos.Cells[1, K + 1] := FMemoria.BancoNome(K);
      for I := 0 to 2 do
        GradeBancos.Cells[2 + I, K + 1] := SimNao(FMemoria.BancoAtivo(K, I));
      GradeBancos.Cells[5, K + 1] := IntToStr(FMemoria.CanaisNoBanco(K));
    end;
  end;
end;

{ O rádio de AM, FM e SSB: as memórias salvas (ou as 45, com Mostrar as vazias), na ordem FM, AM e SSB, como os canais
  na página Canais. }

procedure TFormPrincipal.PreencheLinhaDaMemoria(L, K: Integer);
var
  M: TMemoriaRadio;
begin
  M := FMemoria.MemoriaRadio(TBandaRadio(K div MEMORIAS_RADIO), K mod MEMORIAS_RADIO + 1);
  GradeRadio.Rows[L].Clear;
  GradeRadio.Cells[COL_R_MEMORIA, L] := Format('%s %.2d', [BANDAS_RADIO[M.Banda], M.Numero]);
  if not M.Existe then
    Exit;
  GradeRadio.Cells[COL_R_NOME, L] := M.Nome;
  GradeRadio.Cells[COL_R_FREQ, L] := FrequenciaRadioTexto(M.Banda, M.Freq);
  if M.Banda = brSSB then
  begin
    GradeRadio.Cells[COL_R_LARGURA, L] := LARGURAS_SSB[M.Largura];
    GradeRadio.Cells[COL_R_BFO, L] := IntToStr(M.Bfo);
  end;
end;

procedure TFormPrincipal.PreencheRadio;
var
  K: Integer;
begin
  FLinhasRadio := nil;
  if not FMemoria.Vazia then
    for K := 0 to 3 * MEMORIAS_RADIO - 1 do
      if CheckVaziasRadio.Checked or
         FMemoria.MemoriaRadio(TBandaRadio(K div MEMORIAS_RADIO), K mod MEMORIAS_RADIO + 1).Existe then
        FLinhasRadio := FLinhasRadio + [K];
  GradeRadio.RowCount := Max(2, Length(FLinhasRadio) + 1);
  GradeRadio.Rows[1].Clear;
  for K := 0 to High(FLinhasRadio) do
    PreencheLinhaDaMemoria(K + 1, FLinhasRadio[K]);
  Mudou;
end;

procedure TFormPrincipal.CheckVaziasRadioClick(Sender: TObject);
begin
  CancelaEdicao;
  PreencheRadio;
end;

// Uma memória vazia nasce pela frequência, como os canais; a largura e o BFO só existem no SSB.
procedure TFormPrincipal.AplicaRadio(Col, K: Integer; const Valor: string);
var
  M: TMemoriaRadio;
  F: Cardinal;
  V, I: Integer;
begin
  M := FMemoria.MemoriaRadio(TBandaRadio(K div MEMORIAS_RADIO), K mod MEMORIAS_RADIO + 1);
  if not M.Existe and (Col <> COL_R_FREQ) then
    Exit;
  case Col of
    COL_R_NOME:
      M.Nome := NomeValido(UpperCase(Valor));
    COL_R_FREQ:
      begin
        if not TextoFrequenciaRadio(M.Banda, Valor, F) then
          raise EConvertError.CreateFmt(Tr('A frequência do %s vai de %s.', 'The %s frequency goes from %s.'),
                                        [BANDAS_RADIO[M.Banda], FaixasRadioTexto(M.Banda)]);
        if not M.Existe then
        begin
          M.Nome := '';
          M.Largura := LARGURA_SSB_PADRAO;
          M.Bfo := 0;
        end;
        M.Freq := F;
      end;
    COL_R_LARGURA:
      for I := 0 to High(LARGURAS_SSB) do
        if LARGURAS_SSB[I] = Valor then
          M.Largura := I;
    COL_R_BFO:
      begin
        if not TryStrToInt(Trim(Valor).Replace('+', ''), V) or (V < BFO_MIN) or (V > BFO_MAX) then
          raise EConvertError.CreateFmt(Tr('O BFO vai de %d a %d Hz.', 'The BFO goes from %d to %d Hz.'),
                                        [BFO_MIN, BFO_MAX]);
        M.Bfo := V;
      end;
  end;
  M.Existe := True;
  FMemoria.PoeMemoriaRadio(M);
end;

procedure TFormPrincipal.BotaoApagarRadioClick(Sender: TObject);
var
  Primeira, Ultima, L, N, K: Integer;
begin
  Primeira := GradeRadio.Selection.Top;
  Ultima := GradeRadio.Selection.Bottom;
  if (Primeira < 1) or (Ultima > Length(FLinhasRadio)) or (Primeira > Ultima) then
    Exit;
  N := 0;
  for L := Primeira to Ultima do
  begin
    K := FLinhasRadio[L - 1];
    if FMemoria.MemoriaRadio(TBandaRadio(K div MEMORIAS_RADIO), K mod MEMORIAS_RADIO + 1).Existe then
      Inc(N);
  end;
  if (N = 0) or (N > 1) and not Confirma(Format(Tr('Apagar %d memórias?', 'Delete %d memories?'), [N])) then
    Exit;
  FMemoria.Guarda;
  for L := Primeira to Ultima do
  begin
    K := FLinhasRadio[L - 1];
    FMemoria.ApagaMemoriaRadio(TBandaRadio(K div MEMORIAS_RADIO), K mod MEMORIAS_RADIO + 1);
  end;
  PreencheRadio;
end;

// O valor de uma linha dos ajustes como texto.
function ValorAjuste(M: TMemoriaBJ8300; const A: TLinhaAjuste; Original: Boolean = False): string;
var
  V: Integer;
begin
  Result := '';
  case A.Tipo of
    taItem:
      begin
        if Original then
          V := M.ValorOriginal(A.Item)
        else
          V := M.Valor(A.Item);
        if V >= 0 then
          Result := A.Item.Valores[V].Texto
        else
          Result := '?';
      end;
    taTexto:
      Result := M.Texto(A.Nome);
    taFrequencia:
      Result := FrequenciaTexto(M.Frequencia(A.K));
    taOffset:
      Result := Format('%d.%.3d', [M.Offset(A.K) div 1000, M.Offset(A.K) mod 1000]);
    taGrupoDtmf:
      Result := M.GrupoDtmf(A.K);
  end;
end;

{ As linhas dos ajustes: os itens da pasta escolhida (ou, com a busca, os de todas que casam) e, nas pastas que os têm,
  os textos, as frequências e os offsets dos VFOs e os grupos DTMF. }
procedure TFormPrincipal.PreencheAjustes;
var
  Pasta: TPasta;
  Busca_: string;
  L: Integer;

  procedure Poe(const A: TLinhaAjuste);
  begin
    if (Busca_ = '') or UpperCase(A.Rotulo).Contains(Busca_) then
      FAjustes := FAjustes + [A];
  end;

  procedure Pasta_(P: TPasta);
  var
    It: TItem;
    T: TTextoDesc;
    A: TLinhaAjuste;
    K: Integer;
    Prefixo: string;
  begin
    if Busca_ <> '' then
      Prefixo := P.Nome + ' > '
    else
      Prefixo := '';
    for It in P.Itens do
    begin
      A := Default(TLinhaAjuste);
      A.Tipo := taItem;
      A.Item := It;
      A.Rotulo := Prefixo + It.Rotulo;
      Poe(A);
    end;
    for T in FMenu.Textos do
      if (P.Nome = 'APRS (SMS)') and (T.Nome <> 'MORSE MESSAGE') or (P.Nome = 'MORSE') and (T.Nome = 'MORSE MESSAGE') then
      begin
        A := Default(TLinhaAjuste);
        A.Tipo := taTexto;
        A.Nome := T.Nome;
        A.Tamanho := T.Maximo;
        A.Rotulo := Prefixo + T.Nome;
        Poe(A);
      end;
    if (P.Nome = 'CHANNEL') or (P.Nome = 'REPEATER') then
      for K := 0 to 2 do
      begin
        A := Default(TLinhaAjuste);
        if P.Nome = 'CHANNEL' then
        begin
          A.Tipo := taFrequencia;
          A.Rotulo := Prefixo + 'FREQUENCY (VFO ' + Chr(Ord('A') + K) + ')';
        end
        else
        begin
          A.Tipo := taOffset;
          A.Rotulo := Prefixo + 'OFFSET (VFO ' + Chr(Ord('A') + K) + ')';
        end;
        A.K := K;
        Poe(A);
      end;
    if P.Nome = 'DTMF' then
      for K := 0 to GRUPOS_DTMF - 1 do
      begin
        A := Default(TLinhaAjuste);
        A.Tipo := taGrupoDtmf;
        A.K := K;
        A.Rotulo := Prefixo + Format('GROUP %d (%s)', [K + 1, Tr('código', 'code')]);
        Poe(A);
      end;
  end;

begin
  FAjustes := nil;
  Busca_ := UpperCase(Trim(BuscaAjuste.Text));
  if Busca_ <> '' then
    for Pasta in FMenu.Pastas do
      Pasta_(Pasta)
  else if ListaPastas.ItemIndex >= 0 then
    Pasta_(ListaPastas.Items.Objects[ListaPastas.ItemIndex] as TPasta);
  GradeAjustes.RowCount := Max(2, Length(FAjustes) + 1);
  GradeAjustes.Rows[1].Clear;
  for L := 0 to High(FAjustes) do
  begin
    GradeAjustes.Cells[0, L + 1] := FAjustes[L].Rotulo;
    if FMemoria.Vazia then
      GradeAjustes.Cells[1, L + 1] := ''
    else
      GradeAjustes.Cells[1, L + 1] := ValorAjuste(FMemoria, FAjustes[L]);
  end;
  PainelRoger.Visible := (Busca_ = '') and (ListaPastas.ItemIndex >= 0) and
                         (ListaPastas.Items[ListaPastas.ItemIndex] = 'TX');
  ArrumaTudo;
end;

procedure TFormPrincipal.PreencheNotas;
var
  Total: Integer;
  Erro: string;
  Valem: Boolean;
begin
  FLinhaRoger.Notas := FNotas;
  Total := FLinhaRoger.Total;
  Valem := NotasValidas(FNotas, Erro);
  if FNotas = nil then
    LabelRogerInfo.Caption := Format(Tr('Nenhuma nota: o CUSTOM %d fica calado.', 'No notes: CUSTOM %d stays silent.'),
                                     [FMelodia + 1])
  else if Valem then
    LabelRogerInfo.Caption := Format(Tr('%d de %d notas  ·  %s s de %s s', '%d of %d notes  ·  %s s of %s s'),
                                     [Length(FNotas), ROGER_NOTAS, FormatFloat('0.00', Total / 1000),
                                      FormatFloat('0', ROGER_TOTAL_MS / 1000)])
  else
    LabelRogerInfo.Caption := Erro + ' ' + Tr('Assim não vai para o rádio.', 'It will not go to the radio like this.');
  if (FNotas <> nil) and not Valem then
    LabelRogerInfo.Font.Color := COR_VERMELHO
  else
    LabelRogerInfo.Font.Color := COR_TEXTO_FRACO;
  ArrumaTudo;
  MostraNotaEscolhida;
end;

// os campos da nota escolhida na linha do tempo, e a tecla dela acesa no piano
procedure TFormPrincipal.MostraNotaEscolhida;
var
  K: Integer;
begin
  K := FLinhaRoger.Escolhida;
  FMostrandoNota := True;
  try
    if (K >= 0) and (K <= High(FNotas)) then
    begin
      EditHz.Text := IntToStr(FNotas[K].Hz);
      EditMs.Text := IntToStr(FNotas[K].Ms);
      if FNotas[K].Hz = 0 then
        LabelNomeNota.Caption := Tr('pausa (0 Hz)', 'pause (0 Hz)')
      else
        LabelNomeNota.Caption := NomeDaNota(NotaDoHz(FNotas[K].Hz));
      FTeclado.Marcada := IfThen(FNotas[K].Hz = 0, -1, NotaDoHz(FNotas[K].Hz));
    end
    else
    begin
      EditHz.Text := '';
      EditMs.Text := '';
      LabelNomeNota.Caption := '';
      FTeclado.Marcada := -1;
    end;
  finally
    FMostrandoNota := False;
  end;
  EditHz.Enabled := (K >= 0) and BotaoPausa.Enabled;
  EditMs.Enabled := EditHz.Enabled;
  BotaoApagarNota.Enabled := EditHz.Enabled;
  BotaoTocarDaqui.Enabled := EditHz.Enabled;
end;

procedure TFormPrincipal.RogerAntes(Sender: TObject);
begin
  FMemoria.Guarda;
end;

// a linha do tempo mudou as notas: elas vão para a memória quando valem (nenhuma também: o CUSTOM fica calado)
procedure TFormPrincipal.RogerMudou(Sender: TObject);
var
  Erro: string;
begin
  FNotas := FLinhaRoger.Notas;
  if (FNotas = nil) or NotasValidas(FNotas, Erro) then
    FMemoria.PoeNotas(FNotas, FMelodia);
  PreencheNotas;
  Mudou;
end;

procedure TFormPrincipal.RogerEscolheu(Sender: TObject);
begin
  MostraNotaEscolhida;
end;

procedure TFormPrincipal.RogerFimDoSom(Sender: TObject);
begin
  BotaoOuvir.Caption := Tr('▶  Tocar', '▶  Play');
end;

// depois da escolhida (ou no fim), tocando
procedure TFormPrincipal.PoeNoRoger(const N: TNota);
var
  K: Integer;
begin
  K := FLinhaRoger.Escolhida;
  if K < 0 then
    K := Length(FNotas)
  else
    Inc(K);
  if not FLinhaRoger.Insere(K, N) then
    Avisa(Format(Tr('Não cabe mais: o ROGER vai até %d notas e %d s.', 'No more room: the ROGER takes up to %d notes ' +
                    'and %d s.'), [ROGER_NOTAS, ROGER_TOTAL_MS div 1000]))
  else if N.Hz > 0 then
  begin
    FLinhaRoger.Para;
    TocaTom(N.Hz, 200);
  end;
end;

procedure TFormPrincipal.BotaoPausaClick(Sender: TObject);
var
  N: TNota;
begin
  N.Hz := 0;
  N.Ms := FLinhaRoger.DuracaoNova;
  PoeNoRoger(N);
end;

procedure TFormPrincipal.BotaoApagarNotaClick(Sender: TObject);
begin
  FLinhaRoger.Apaga(FLinhaRoger.Escolhida);
end;

procedure TFormPrincipal.ComboDuracaoNovaChange(Sender: TObject);
begin
  FLinhaRoger.DuracaoNova := DURACOES_NOVAS[Max(0, ComboDuracaoNova.ItemIndex)];
end;

// o Hz e os ms digitados da nota escolhida: valem quando ficam numa faixa do rádio (0 Hz é pausa)
procedure TFormPrincipal.EditNotaChange(Sender: TObject);
var
  K, Hz, Ms: Integer;
  N: TArray<TNota>;
begin
  K := FLinhaRoger.Escolhida;
  if FMostrandoNota or (K < 0) or (K > High(FNotas)) or not TryStrToInt(Trim(EditHz.Text), Hz) or
     not TryStrToInt(Trim(EditMs.Text), Ms) or (Hz <> 0) and ((Hz < 300) or (Hz > 3000)) or (Ms < 10) or
     (Ms > 1000) or (FLinhaRoger.Total - FNotas[K].Ms + Ms > ROGER_TOTAL_MS) or
     (Hz = FNotas[K].Hz) and (Ms = FNotas[K].Ms) then
    Exit;
  FMemoria.Guarda;
  N := Copy(FNotas);
  N[K].Hz := Hz;
  N[K].Ms := Ms;
  FLinhaRoger.Notas := N;
  RogerMudou(nil);
end;

procedure TFormPrincipal.BuscaChange(Sender: TObject);
begin
  CancelaEdicao;
  PreencheGrade;
end;

procedure TFormPrincipal.ListaPastasClick(Sender: TObject);
begin
  CancelaEdicao;
  BuscaAjuste.Text := '';
  PreencheAjustes;
end;

procedure TFormPrincipal.ListaPastasDrawItem(Control: TWinControl; Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
begin
  ItemDeLista(ListaPastas, Index, Rect, odSelected in State, State, COR_FUNDO, COR_TEXTO, 14);
end;

procedure TFormPrincipal.BuscaAjusteChange(Sender: TObject);
begin
  CancelaEdicao;
  PreencheAjustes;
end;

{ As notas do ROGER CUSTOM }

procedure TFormPrincipal.BotaoOuvirClick(Sender: TObject);
begin
  if FLinhaRoger.Tocando then
    FLinhaRoger.Para
  else
  begin
    FLinhaRoger.Toca(0);
    BotaoOuvir.Caption := Tr('■  Parar', '■  Stop');
  end;
end;

procedure TFormPrincipal.BotaoTocarDaquiClick(Sender: TObject);
begin
  FLinhaRoger.Toca(FLinhaRoger.Escolhida);
  BotaoOuvir.Caption := Tr('■  Parar', '■  Stop');
end;

procedure TFormPrincipal.ComboModelosChange(Sender: TObject);
var
  Erro: string;
begin
  if ComboModelos.ItemIndex < 1 then
    Exit;
  FNotas := NotasDoModelo(ComboModelos.ItemIndex - 1);
  ComboModelos.ItemIndex := 0;
  FMemoria.Guarda;
  if NotasValidas(FNotas, Erro) then
    FMemoria.PoeNotas(FNotas, FMelodia);
  PreencheNotas;
  Mudou;
end;

procedure TFormPrincipal.BotaoImportarSomClick(Sender: TObject);
begin
  if DialogoSom.Execute then
  begin
    FArquivoSom := DialogoSom.FileName;
    ImportaSom;
  end;
end;

procedure TFormPrincipal.EditSomChange(Sender: TObject);
begin
  if FArquivoSom <> '' then
    ImportaSom;
end;

{ As notas do arquivo escolhido, do começo e com a duração dos campos: o MIDI pelas notas, o resto pelo som (uma
  aproximação, que se ouve no PC e se ajusta à mão). }
{ v192: as abas do ROGER e os SOUND }

procedure TFormPrincipal.AbaRogerClick(Sender: TObject);
begin
  FLinhaRoger.Para;
  CalaSom;
  FAbaRoger := TButton(Sender).Tag;
  for var K := 0 to High(FAbasRoger) do
    if K = FAbaRoger then
      Destaca(FAbasRoger[K], tbPrincipal)
    else
      Destaca(FAbasRoger[K], tbComum);
  if FAbaRoger < MELODIAS then
  begin
    FMelodia := FAbaRoger;
    LabelRogerDica.Caption := Tr(
    'Clique numa tecla do piano para ouvir; dois cliques, ou arrastar a tecla para a linha, põem a nota. Na linha, ' +
    'arraste a nota para cima e para baixo (o tom), pela ponta direita (a duração) e para os lados (a ordem). ' +
    'Espaço toca; Delete apaga.',
    'Click a piano key to hear it; double-click it, or drag it to the line, to add the note. On the line, drag the ' +
    'note up and down (the tone), by its right end (the length) and sideways (the order). Space plays; Delete removes.');
    if FMemoria.Vazia then
      FNotas := nil
    else
      FNotas := FMemoria.Notas(FMelodia);
    PreencheNotas;
  end
  else
  begin
    LabelRogerDica.Caption := Tr(
    'Abra um MP3 ou WAV: o Tempra Link pega até 3 s a partir do começo escolhido, em 8 kHz e no volume cheio. ' +
    'Ouça no PC e grave: o som vai direto para o slot do rádio, e não entra no backup (guarde o arquivo).',
    'Open an MP3 or WAV: Tempra Link takes up to 3 s from the chosen start, at 8 kHz and full volume. Listen ' +
    'on the PC and write it: the sound goes straight to the radio''s slot, and is not part of the backup (keep ' +
    'the file).');
    MostraSom;
  end;
  Habilita;
end;

procedure TFormPrincipal.EscolheAbaRoger(K: Integer);
begin
  AbaRogerClick(FAbasRoger[K]);
end;

// o que está no SOUND do rádio (pela última leitura) e o que está pronto para gravar
procedure TFormPrincipal.MostraSom;
var
  K, Ms: Integer;
  Nome, NoRadio, Pronto: string;
begin
  if FAbaRoger < MELODIAS then
    Exit;
  K := FAbaRoger - MELODIAS;
  if (FCabecalhosSom = nil) or (FCabecalhosSom[K] = nil) then
    NoRadio := Tr('no rádio: ainda não lido', 'in the radio: not read yet')
  else if DescreveSom(FCabecalhosSom[K], Nome, Ms) then
    NoRadio := Format(Tr('no rádio: %s, %s s', 'in the radio: %s, %s s'), [Nome, FormatFloat('0.0', Ms / 1000)])
  else
    NoRadio := Tr('no rádio: vazio', 'in the radio: empty');
  if FSons[K].Amostras = nil then
    Pronto := Tr('Nenhum som aberto.', 'No sound open.')
  else
    Pronto := Format(Tr('Pronto para gravar: %s, %s s.', 'Ready to write: %s, %s s.'),
                     [ExtractFileName(FSons[K].Arquivo), FormatFloat('0.0', Length(FSons[K].Amostras) / SOM_TAXA)]);
  LabelSom.Caption := Format('SOUND %d  ·  %s.'#13#10'%s', [K + 1, NoRadio, Pronto]);
  LabelRogerInfo.Caption := '';
  ArrumaTudo;
  Habilita;
end;

// o som do arquivo do SOUND escolhido, do começo pedido até 3 s, em 8 kHz
procedure TFormPrincipal.PreparaSom;
var
  K, Taxa: Integer;
  Inicio: Double;
  A: TArray<Single>;
begin
  K := FAbaRoger - MELODIAS;
  if (K < 0) or (FSons[K].Arquivo = '') then
    Exit;
  if not TryStrToFloat(Trim(EditSomInicio.Text).Replace(',', '.'), Inicio, TFormatSettings.Invariant) or
     (Inicio < 0) then
  begin
    Avisa(Tr('O começo vai em segundos.', 'The start goes in seconds.'));
    Exit;
  end;
  FSons[K].Amostras := nil;
  try
    Screen.Cursor := crHourGlass;
    try
      A := AmostrasDoArquivo(FSons[K].Arquivo, Round(Inicio * 1000), SOM_MAX_MS, Taxa);
      FSons[K].Amostras := SomDe8kHz(A, Taxa);
    finally
      Screen.Cursor := crDefault;
    end;
    if FSons[K].Amostras = nil then
      Avisa(Format(Tr('%s: o trecho escolhido é só silêncio.', '%s: the chosen part is only silence.'),
                   [ExtractFileName(FSons[K].Arquivo)]));
  except
    on E: Exception do
      Avisa(Format('%s: %s', [ExtractFileName(FSons[K].Arquivo), E.Message]));
  end;
  MostraSom;
end;

procedure TFormPrincipal.BotaoSomAbrirClick(Sender: TObject);
begin
  if FDialogoSomRoger.Execute then
  begin
    FSons[FAbaRoger - MELODIAS].Arquivo := FDialogoSomRoger.FileName;
    PreparaSom;
  end;
end;

procedure TFormPrincipal.EditSomInicioChange(Sender: TObject);
begin
  if (FAbaRoger >= MELODIAS) and (FSons[FAbaRoger - MELODIAS].Arquivo <> '') then
    PreparaSom;
end;

procedure TFormPrincipal.BotaoSomOuvirClick(Sender: TObject);
begin
  TocaWav(WavDoSom(FSons[FAbaRoger - MELODIAS].Amostras));
end;

procedure TFormPrincipal.BotaoSomGravarClick(Sender: TObject);
var
  C: TCaboBJ;
  K: Integer;
  R: TBytes;
begin
  K := FAbaRoger - MELODIAS;
  R := RegistroDoSom(FSons[K].Amostras, ChangeFileExt(ExtractFileName(FSons[K].Arquivo), ''));
  if not Confirma(Format(Tr(
       'Gravar este som no SOUND %d do rádio pela %s?'#13#10#13#10 +
       'O som que está nele hoje é substituído. Para o rádio tocá-lo, escolha SOUND %0:d no item ROGER.',
       'Write this sound to the radio''s SOUND %d on %s?'#13#10#13#10 +
       'The sound it has today is replaced. For the radio to play it, set the ROGER item to SOUND %0:d.'),
       [K + 1, Porta])) then
    Exit;
  C := NovoCabo;
  FSomNaTarefa := K;
  FRegistroNaTarefa := R;
  Inicia(acGravarSom,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          GravaSom(C, K, R);
        end);
    end);
end;

procedure TFormPrincipal.BotaoSomApagarClick(Sender: TObject);
var
  C: TCaboBJ;
  K: Integer;
begin
  K := FAbaRoger - MELODIAS;
  if not Confirma(Format(Tr('Apagar o SOUND %d do rádio pela %s? Com o ROGER nele, o rádio fica sem roger.',
                             'Erase the radio''s SOUND %d on %s? With ROGER set to it, the radio plays no roger.'),
                          [K + 1, Porta])) then
    Exit;
  C := NovoCabo;
  FSomNaTarefa := K;
  SetLength(FRegistroNaTarefa, BLOCO);
  FillChar(FRegistroNaTarefa[0], BLOCO, $FF);
  Inicia(acApagarSom,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          ApagaSom(C, K);
        end);
    end);
end;

procedure TFormPrincipal.ImportaSom;
var
  Inicio, Duracao: Double;
  N: TArray<TNota>;
  Erro: string;
begin
  if not TryStrToFloat(Trim(EditInicio.Text).Replace(',', '.'), Inicio, TFormatSettings.Invariant) or (Inicio < 0) or
     not TryStrToFloat(Trim(EditDuracao.Text).Replace(',', '.'), Duracao, TFormatSettings.Invariant) or
     (Duracao < 0.1) or (Duracao > ROGER_TOTAL_MS / 1000) then
  begin
    Avisa(Format(Tr('O começo vai em segundos, e a duração de 0,1 a %.0f s.', 'The start goes in seconds, and the ' +
                    'length from 0.1 to %.0f s.'), [ROGER_TOTAL_MS / 1000]));
    Exit;
  end;
  try
    Screen.Cursor := crHourGlass;
    try
      N := NotasDoArquivo(FArquivoSom, Round(Inicio * 1000), Round(Duracao * 100) * 10);
    finally
      Screen.Cursor := crDefault;
    end;
  except
    on E: Exception do
    begin
      Avisa(Format('%s: %s', [ExtractFileName(FArquivoSom), E.Message]));
      Exit;
    end;
  end;
  FMemoria.Guarda;
  FNotas := N;
  if NotasValidas(FNotas, Erro) then
    FMemoria.PoeNotas(FNotas, FMelodia);
  PreencheNotas;
  Mudou;
  if EhMidi(FArquivoSom) then
    Avisa(Format(Tr('%s: a melodia de %.1f s em diante. Ouça no PC; falta gravar no rádio.',
                    '%s: the melody from %.1f s on. Listen on the PC; still to write to the radio.'),
                 [ExtractFileName(FArquivoSom), Inicio]))
  else
    Avisa(Format(Tr('%s: a melodia aproximada de %.1f s em diante (o rádio toca uma nota por vez). Ouça no PC e ajuste ' +
                    'as notas se precisar; falta gravar no rádio.',
                    '%s: the approximate melody from %.1f s on (the radio plays one note at a time). Listen on the PC ' +
                    'and adjust the notes if needed; still to write to the radio.'),
                 [ExtractFileName(FArquivoSom), Inicio]));
end;

{ O desenho das grades: o cabeçalho cinza, as linhas alternadas, a escolhida em verde claro, e o ajuste que mudou e
  ainda não foi para o rádio em âmbar claro. }
procedure TFormPrincipal.GradeDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
var
  G: TStringGrid;
  C: TCanvas;
  Margem: Integer;
  Escolhida, Mudado, Cinza: Boolean;
begin
  G := Sender as TStringGrid;
  C := G.Canvas;
  Margem := MulDiv(6, CurrentPPI, 96);
  Mudado := False;
  Cinza := False;
  if (ARow > 0) and not FMemoria.Vazia then
    if (G = Grade) and (ARow <= Length(FLinhas)) then
      Cinza := not FMemoria.Canal(FLinhas[ARow - 1]).Existe
    else if (G = GradeRadio) and (ARow <= Length(FLinhasRadio)) then
      Cinza := not FMemoria.MemoriaRadio(TBandaRadio(FLinhasRadio[ARow - 1] div MEMORIAS_RADIO),
                                         FLinhasRadio[ARow - 1] mod MEMORIAS_RADIO + 1).Existe
    else if (G = GradeAjustes) and (ARow <= Length(FAjustes)) then
      Mudado := ValorAjuste(FMemoria, FAjustes[ARow - 1]) <> ValorAjuste(FMemoria, FAjustes[ARow - 1], True);
  Escolhida := (ARow >= G.Selection.Top) and (ARow <= G.Selection.Bottom);
  if ARow = 0 then
  begin
    C.Brush.Color := COR_CABECALHO;
    C.Font.Style := [fsBold];
    C.Font.Color := COR_TEXTO_FRACO;
  end
  else
  begin
    if Escolhida then
      C.Brush.Color := COR_ESCOLHIDA
    else if Mudado then
      C.Brush.Color := COR_MUDOU
    else if ARow mod 2 = 0 then
      C.Brush.Color := COR_SUPERFICIE
    else
      C.Brush.Color := COR_FUNDO;
    C.Font.Style := [];
    if Cinza then
      C.Font.Color := COR_TEXTO_FRACO
    else
      C.Font.Color := COR_TEXTO;
  end;
  C.FillRect(Rect);
  // a célula de agora, como numa planilha: a que o Enter, o F2 ou a digitação editam
  if (ARow > 0) and (ACol = G.Col) and (ARow = G.Row) and G.Focused then
  begin
    C.Brush.Color := COR_VERDE;
    C.FrameRect(Rect);
    C.FrameRect(System.Types.Rect(Rect.Left + 1, Rect.Top + 1, Rect.Right - 1, Rect.Bottom - 1));
  end;
  C.Brush.Style := bsClear;
  C.TextOut(Rect.Left + Margem, Rect.Top + (Rect.Height - C.TextHeight('Ag')) div 2, G.Cells[ACol, ARow]);
  C.Brush.Style := bsSolid;
  C.Pen.Color := COR_DIVISA;
  C.MoveTo(Rect.Left, Rect.Bottom - 1);
  C.LineTo(Rect.Right, Rect.Bottom - 1);
end;

{ A edição na célula }

function TFormPrincipal.Celula(G: TStringGrid; Col, Lin: Integer; out Opcoes: TArray<string>;
  out Atual: string): TTipoCelula;
var
  K: Integer;
  A: TLinhaAjuste;
  M: TMemoriaRadio;
begin
  Result := tcNada;
  Opcoes := nil;
  Atual := G.Cells[Col, Lin];
  if FMemoria.Vazia or (Lin < 1) then
    Exit;
  if G = Grade then
  begin
    if (Lin > Length(FLinhas)) or not FMemoria.Canal(FLinhas[Lin - 1]).Existe and (Col <> COL_RX) then
      Exit;
    case Col of
      0, COL_NOME, COL_RX, COL_TX:   // o número: escrever outro move o canal (MoveDaGrade)
        Result := tcTexto;
      COL_TOM_RX, COL_TOM_TX:
        begin
          Result := tcLista;
          Opcoes := ListaDeTons;
        end;
      COL_POTENCIA:
        begin
          Result := tcLista;
          Opcoes := [Potencia(ptAlta), Potencia(ptMedia), Potencia(ptBaixa)];
        end;
      COL_LARGURA:
        begin
          Result := tcLista;
          Opcoes := ['WIDE', 'NARROW'];
        end;
      COL_MODULACAO:
        begin
          Result := tcLista;
          Opcoes := ['FM', 'AM'];
        end;
      COL_BCL, COL_VARRE:
        begin
          Result := tcLista;
          Opcoes := [SimNao(True), SimNao(False)];
        end;
      COL_SCRAMBLE:
        begin
          Result := tcLista;
          for K := 0 to High(SCRAMBLES) do
            Opcoes := Opcoes + [TextoScramble(SCRAMBLES[K])];
        end;
      COL_ENCRYPT:
        begin
          Result := tcLista;
          for K := 0 to 3 do
            Opcoes := Opcoes + [TextoEncrypt(K)];
        end;
      COL_GRUPO:
        begin
          Result := tcLista;
          for K := 1 to GRUPOS_DTMF do
            Opcoes := Opcoes + [IntToStr(K)];
        end;
      COL_PTT_ID:
        begin
          Result := tcLista;
          for K := 0 to High(PTT_IDS) do
            Opcoes := Opcoes + [PTT_IDS[K]];
        end;
      COL_BANCOS:
        Result := tcBancos;
    end;
  end
  else if G = GradeRadio then
  begin
    if Lin > Length(FLinhasRadio) then
      Exit;
    M := FMemoria.MemoriaRadio(TBandaRadio(FLinhasRadio[Lin - 1] div MEMORIAS_RADIO),
                               FLinhasRadio[Lin - 1] mod MEMORIAS_RADIO + 1);
    if not M.Existe and (Col <> COL_R_FREQ) then
      Exit;
    case Col of
      COL_R_NOME, COL_R_FREQ:
        Result := tcTexto;
      COL_R_LARGURA:
        if M.Banda = brSSB then
        begin
          Result := tcLista;
          Opcoes := LargurasSsb;
        end;
      COL_R_BFO:
        if M.Banda = brSSB then
          Result := tcTexto;
    end;
  end
  else if G = GradeBancos then
  begin
    if Col = 1 then
      Result := tcTexto
    else if Col in [2..4] then   // o ativo no A, no B e na C
    begin
      Result := tcLista;
      Opcoes := [SimNao(True), SimNao(False)];
    end;
  end
  else if (G = GradeAjustes) and (Col = 1) and (Lin <= Length(FAjustes)) then
  begin
    A := FAjustes[Lin - 1];
    if A.Tipo = taItem then
    begin
      Result := tcLista;
      for K := 0 to High(A.Item.Valores) do
        Opcoes := Opcoes + [A.Item.Valores[K].Texto];
    end
    else
      Result := tcTexto;
  end
end;

procedure TFormPrincipal.LinhasEscolhidas(out Primeira, Ultima: Integer);
begin
  Primeira := Grade.Selection.Top;
  Ultima := Grade.Selection.Bottom;
  if (Primeira < 1) or (Ultima > Length(FLinhas)) or (Primeira > Ultima) then
  begin
    Primeira := Grade.Row;
    Ultima := Grade.Row;
  end;
end;

// Um campo de um canal a partir do texto da célula; um canal vazio nasce pela frequência de RX.
procedure TFormPrincipal.AplicaCanal(Col, N: Integer; const Valor: string);
var
  C: TCanal;
  F: Cardinal;
  T: Word;
  K: Integer;
  Novo: Boolean;
begin
  C := FMemoria.Canal(N);
  Novo := not C.Existe;
  if Novo then
  begin
    if Col <> COL_RX then
      Exit;
    // um canal novo, como o SAVE do rádio o grava: alta, larga, na varredura, sem tom e sem banco
    C := Default(TCanal);
    C.Numero := N;
    C.Varre := True;
  end;
  case Col of
    COL_NOME:
      C.Nome := NomeValido(UpperCase(Valor));
    COL_RX:
      begin
        if not TextoFrequencia(Valor, F) or not FaixaRX(F) then
          raise EConvertError.Create(Tr('A frequência de RX vai em MHz, de 18 a 1000.',
                                        'The RX frequency goes in MHz, from 18 to 1000.'));
        if Novo or (C.TX = C.RX) then
          C.TX := F;
        C.RX := F;
      end;
    COL_TX:
      if (Valor.Trim = '') or SameText(Valor.Trim, Tr('sem TX', 'no TX')) or (Valor.Trim = '-') then
        C.TX := 0
      else if TextoFrequencia(Valor, F) and FaixaRX(F) then
        C.TX := F
      else
        raise EConvertError.Create(Tr('A frequência de TX vai em MHz, de 18 a 1000; vazia, o canal fica sem TX.',
                                      'The TX frequency goes in MHz, from 18 to 1000; empty, the channel has no TX.'));
    COL_TOM_RX, COL_TOM_TX:
      begin
        if not TomDeTexto(Valor, T) then
          raise EConvertError.Create(Tr('Tom desconhecido.', 'Unknown tone.'));
        if Col = COL_TOM_RX then
          C.TomRX := T
        else
          C.TomTX := T;
      end;
    COL_POTENCIA:
      for var P := Low(TPotencia) to High(TPotencia) do
        if Valor = Potencia(P) then
          C.Potencia := P;
    COL_LARGURA:
      C.Estreito := Valor = 'NARROW';
    COL_MODULACAO:
      C.AM := Valor = 'AM';
    COL_BCL:
      C.BCL := Valor = SimNao(True);
    COL_VARRE:
      C.Varre := Valor = SimNao(True);
    COL_ENCRYPT:
      for K := 0 to 3 do
        if Valor = TextoEncrypt(K) then
          C.Encrypt := K;
    COL_SCRAMBLE:
      for K := 0 to High(SCRAMBLES) do
        if Valor = TextoScramble(SCRAMBLES[K]) then
          C.Scramble := SCRAMBLES[K];
    COL_GRUPO:
      if TryStrToInt(Valor, K) and (K >= 1) and (K <= GRUPOS_DTMF) then
        C.Scode := K - 1;
    COL_PTT_ID:
      for K := 0 to 3 do
        if Valor = PTT_IDS[K] then
          C.PttId := K;
    COL_BANCOS:
      C.Bancos := BancosDeTexto(Valor);
  end;
  FMemoria.PoeCanal(C);
end;

// os dígitos que o rádio guarda num código DTMF
function SoDtmf(const S: string; Max: Integer): string;
begin
  Result := S.ToUpper;
  for var Ch in Result do
    if (Ch = ' ') or (Pos(Ch, DIGITOS_DTMF) = 0) then
      raise EConvertError.Create(Tr('O DTMF só tem 0-9, A-D, * e #.', 'DTMF only has 0-9, A-D, * and #.'));
  if Length(Result) > Max then
    raise EConvertError.CreateFmt(Tr('Até %d dígitos.', 'Up to %d digits.'), [Max]);
end;

// "0.6", "5", "5,000" -> kHz
function TextoOffset(const S: string; out KHz: Cardinal): Boolean;
var
  F: Cardinal;
begin
  Result := TextoFrequencia(S, F) and (F mod 100 = 0) and (F div 100 < 1000000);
  if Result then
    KHz := F div 100;
end;

// a pergunta antes de pôr o valor na linha dos ajustes (o SYSTEM > KEYPAD, v207), ou ''
function TFormPrincipal.PerguntaDoAjuste(Lin: Integer; const Valor: string): string;
var
  A: TLinhaAjuste;
begin
  Result := '';
  A := FAjustes[Lin - 1];
  if (A.Tipo = taItem) and (Valor <> ValorAjuste(FMemoria, A)) then
    Result := PerguntaDoItem(A.Item, Valor);
end;

{ O valor que saiu do editor, no lugar dele: nos canais, em todas as linhas escolhidas. Um valor que não serve não
  muda nada e aparece embaixo, e um que se pergunta antes e leva um não também não muda nada. }
function TFormPrincipal.Aplica(G: TStringGrid; Col, Lin: Integer; const Valor: string): Boolean;
var
  Primeira, Ultima, L, V: Integer;
  A: TLinhaAjuste;
  F: Cardinal;
  Pergunta: string;
begin
  if G = GradeAjustes then
  begin
    Pergunta := PerguntaDoAjuste(Lin, Valor);
    if (Pergunta <> '') and not Confirma(Pergunta) then
      Exit(False);
  end;
  Result := True;
  FMemoria.Guarda;
  try
    if (G = Grade) and (Col = 0) then
      MoveDaGrade(FLinhas[Lin - 1], Valor)
    else if G = Grade then
    begin
      LinhasEscolhidas(Primeira, Ultima);
      if (Lin < Primeira) or (Lin > Ultima) then
      begin
        Primeira := Lin;
        Ultima := Lin;
      end;
      for L := Primeira to Ultima do
      begin
        AplicaCanal(Col, FLinhas[L - 1], Valor);
        PreencheLinhaDoCanal(L, FLinhas[L - 1]);
      end;
      if FLinhas[Lin - 1] = FNovo then
        FNovo := 0;
      PreencheBancos;
    end
    else if G = GradeRadio then
    begin
      AplicaRadio(Col, FLinhasRadio[Lin - 1], Valor);
      PreencheLinhaDaMemoria(Lin, FLinhasRadio[Lin - 1]);
    end
    else if G = GradeBancos then
    begin
      if Col = 1 then
        FMemoria.PoeBancoNome(Lin - 1, NomeValido(UpperCase(Valor)))
      else
        FMemoria.PoeBancoAtivo(Lin - 1, Valor = SimNao(True), Col - 2);
      PreencheBancos;
    end
    else if G = GradeAjustes then
    begin
      A := FAjustes[Lin - 1];
      case A.Tipo of
        taItem:
          for V := 0 to High(A.Item.Valores) do
            if A.Item.Valores[V].Texto = Valor then
              FMemoria.PoeValor_(A.Item, V);
        taTexto:
          FMemoria.PoeTexto(A.Nome, TextoDoCampo(A.Nome, Valor, A.Tamanho));
        taFrequencia:
          if TextoFrequencia(Valor, F) and FaixaRX(F) then
            FMemoria.PoeFrequencia(A.K, F)
          else
            raise EConvertError.Create(Tr('A frequência vai em MHz, de 18 a 1000.',
                                          'The frequency goes in MHz, from 18 to 1000.'));
        taOffset:
          if TextoOffset(Valor, F) then
            FMemoria.PoeOffset(A.K, F)
          else
            raise EConvertError.Create(Tr('O offset vai em MHz, até 999.999, de kHz em kHz.',
                                          'The offset goes in MHz, up to 999.999, in kHz steps.'));
        taGrupoDtmf:
          FMemoria.PoeGrupoDtmf(A.K, SoDtmf(Valor, DIGITOS_GRUPO));
      end;
      PreencheAjustes;
    end
  except
    on E: EConvertError do
    begin
      FMemoria.Desfaz;
      Avisa(E.Message);
      Result := False;
    end;
  end;
  Mudou;
  G.Invalidate;
end;

procedure TFormPrincipal.IniciaEdicao(G: TStringGrid; Col, Lin: Integer; const Primeira: string);
var
  Opcoes: TArray<string>;
  Atual: string;
  R: TRect;
  K, Largura: Integer;
  Tipo: TTipoCelula;
begin
  CancelaEdicao;
  Tipo := Celula(G, Col, Lin, Opcoes, Atual);
  if Tipo = tcNada then
    Exit;
  FEdGrade := G;
  FEdCol := Col;
  FEdLin := Lin;
  R := G.CellRect(Col, Lin);
  case Tipo of
    tcTexto:
      begin
        FEditor.Parent := G;
        FEditor.SetBounds(R.Left, R.Top, R.Width, R.Height);
        if Primeira <> '' then
          FEditor.Text := Primeira
        else
          FEditor.Text := Atual;
        FEditor.Visible := True;
        FEditor.SetFocus;
        if Primeira <> '' then
          FEditor.SelStart := Length(FEditor.Text)
        else
          FEditor.SelectAll;
      end;
    tcLista:
      begin
        FLista.Parent := G;
        FLista.Items.Clear;
        for K := 0 to High(Opcoes) do
          FLista.Items.Add(Opcoes[K]);
        FLista.ItemIndex := FLista.Items.IndexOf(Atual);
        // do tamanho da célula; só a parte que abre cresce, até a opção mais comprida caber
        FLista.SetBounds(R.Left, R.Top, R.Width, R.Height);
        Largura := R.Width;
        FLista.Canvas.Font := FLista.Font;
        for K := 0 to High(Opcoes) do
          Largura := Max(Largura, FLista.Canvas.TextWidth(Opcoes[K]) + MulDiv(16, CurrentPPI, 96));
        FLista.Visible := True;
        SendMessage(FLista.Handle, CB_SETDROPPEDWIDTH, Largura, 0);
        FLista.SetFocus;
        FLista.DroppedDown := True;
      end;
    tcBancos:
      begin
        FBancosAntes := BancosDeTexto(Atual);
        FPainelBancos.Parent := Self;
        FListaBancos.Items.Clear;
        for K := 0 to BANCOS - 1 do
        begin
          FListaBancos.Items.Add(Format('%d  %s', [K + 1, IfThen(FMemoria.BancoNome(K) = '',
                                                                 Format('BANK %.2d', [K + 1]), FMemoria.BancoNome(K))]));
          FListaBancos.Checked[K] := BancosDeTexto(Atual) shr K and 1 <> 0;
        end;
        R.TopLeft := ScreenToClient(G.ClientToScreen(R.TopLeft));
        FPainelBancos.SetBounds(Max(0, Min(R.Left, ClientWidth - FPainelBancos.Width)),
                                Max(0, Min(R.Top + G.RowHeights[Lin], ClientHeight - FPainelBancos.Height)),
                                FPainelBancos.Width, FPainelBancos.Height);
        FPainelBancos.Visible := True;
        FPainelBancos.BringToFront;
        FListaBancos.SetFocus;
      end;
  end;
end;

// O valor do editor na célula, e o editor fechado; False quando o valor não serve (o aviso aparece e nada muda).
function TFormPrincipal.FechaEdicao: Boolean;
var
  G: TStringGrid;
  Valor: string;
begin
  Result := True;
  if (FEdGrade = nil) or not (FEditor.Visible or FLista.Visible) then
    Exit;
  G := FEdGrade;
  FEdGrade := nil;
  if FEditor.Visible then
    Valor := FEditor.Text
  else if FLista.ItemIndex >= 0 then
    Valor := FLista.Items[FLista.ItemIndex]
  else
    Valor := G.Cells[FEdCol, FEdLin];
  FEditor.Visible := False;
  FLista.Visible := False;
  if Valor <> G.Cells[FEdCol, FEdLin] then
    Result := Aplica(G, FEdCol, FEdLin, Valor);
  if G.CanFocus then
    G.SetFocus;
end;

procedure TFormPrincipal.ConfirmaEdicao(Sender: TObject);
begin
  FechaEdicao;
end;

procedure TFormPrincipal.CancelaEdicao;
begin
  FEdGrade := nil;
  FEdAplicou := False;
  if FEditor <> nil then
  begin
    FEditor.Visible := False;
    FLista.Visible := False;
    FPainelBancos.Visible := False;
  end;
end;

procedure TFormPrincipal.EditorKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  G: TStringGrid;
begin
  case Key of
    VK_RETURN:
      begin
        G := FEdGrade;
        ConfirmaEdicao(Sender);
        // o Enter desce para a linha de baixo, como numa planilha
        if (G <> nil) and (G.Row < G.RowCount - 1) then
          G.Row := G.Row + 1;
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        G := FEdGrade;
        // a lista que já mudou o valor volta ao de antes de abrir; o texto não mudou nada ainda
        if FEdAplicou and FLista.Visible then
          BotaoDesfazerClick(nil)
        else
        begin
          CancelaEdicao;
          Habilita;
        end;
        if (G <> nil) and G.CanFocus then
          G.SetFocus;
        Key := 0;
      end;
  end;
end;

// 1.4: o texto diferente do da célula já é uma mudança, e o Gravar no rádio acende sem precisar sair da célula
function TFormPrincipal.EdicaoPendente: Boolean;
begin
  Result := (FEdGrade <> nil) and FEditor.Visible and (FEditor.Text <> FEdGrade.Cells[FEdCol, FEdLin]);
end;

procedure TFormPrincipal.EditorMudou(Sender: TObject);
begin
  Habilita;
end;

{ 1.4: a escolha na lista vale na hora, com ela ainda aberta (as setas, a roda do mouse, uma letra), e o Gravar no rádio
  acende sem precisar sair da célula. As escolhas de uma vez ficam num Desfazer só, como as letras do DigitaNaLista. }
procedure TFormPrincipal.ListaEscolheu(Sender: TObject);
var
  G: TStringGrid;
begin
  G := FEdGrade;
  if (G = nil) or not FLista.Visible or (FLista.ItemIndex < 0) or
     (FLista.Items[FLista.ItemIndex] = G.Cells[FEdCol, FEdLin]) then
    Exit;
  // o que se pergunta antes vai quando a lista fecha (FechaEdicao): a pergunta por cima da lista aberta a fecharia no meio
  if (G = GradeAjustes) and (PerguntaDoAjuste(FEdLin, FLista.Items[FLista.ItemIndex]) <> '') then
    Exit;
  if FEdAplicou then
    FMemoria.Desfaz;
  FEdAplicou := Aplica(G, FEdCol, FEdLin, FLista.Items[FLista.ItemIndex]);
end;

// o Enter e o Esc já fizeram o que tinham de fazer no KeyDown: sem o bipe do campo de uma linha
procedure TFormPrincipal.EditorKeyPress(Sender: TObject; var Key: Char);
begin
  if CharInSet(Key, [#13, #27]) then
    Key := #0;
end;

procedure TFormPrincipal.ListaCloseUp(Sender: TObject);
begin
  ConfirmaEdicao(Sender);
end;

{ O OK do seletor: com várias linhas escolhidas, vale o que mudou nele (o banco marcado entra em todas, o desmarcado sai
  de todas) e os outros bancos de cada canal ficam como estavam; com uma, dá no mesmo que pôr o que está marcado. }
procedure TFormPrincipal.BancosOkClick(Sender: TObject);
var
  K, Primeira, Ultima: Integer;
  B: Word;
  G: TStringGrid;
begin
  B := 0;
  for K := 0 to BANCOS - 1 do
    if FListaBancos.Checked[K] then
      B := B or 1 shl K;
  G := FEdGrade;
  FPainelBancos.Visible := False;
  FEdGrade := nil;
  if G <> nil then
  begin
    LinhasEscolhidas(Primeira, Ultima);
    if (FEdLin < Primeira) or (FEdLin > Ultima) then
    begin
      Primeira := FEdLin;
      Ultima := FEdLin;
    end;
    AplicaBancos(Primeira, Ultima, B and not FBancosAntes, FBancosAntes and not B);
    G.SetFocus;
  end;
end;

procedure TFormPrincipal.AplicaBancos(Primeira, Ultima: Integer; Somar, Tirar: Word);
var
  L: Integer;
  C: TCanal;
begin
  if (Somar = 0) and (Tirar = 0) then
    Exit;
  FMemoria.Guarda;
  for L := Primeira to Ultima do
  begin
    C := FMemoria.Canal(FLinhas[L - 1]);
    if not C.Existe then
      Continue;
    C.Bancos := (C.Bancos or Somar) and not Tirar;
    FMemoria.PoeCanal(C);
    PreencheLinhaDoCanal(L, FLinhas[L - 1]);
  end;
  PreencheBancos;
  Mudou;
  Grade.Invalidate;
end;

{ O número digitado na coluna Bancos: o banco entra nas linhas escolhidas se a da célula não está nele, e sai se está. }
procedure TFormPrincipal.AlternaBanco(K, Lin, Primeira, Ultima: Integer);
var
  Bit: Word;
  C: TCanal;
  N, L: Integer;
begin
  if (K < 1) or (K > BANCOS) or (Lin < 1) or (Lin > Length(FLinhas)) then
    Exit;
  C := FMemoria.Canal(FLinhas[Lin - 1]);
  if not C.Existe then
    Exit;
  if (Lin < Primeira) or (Lin > Ultima) or (Ultima > Length(FLinhas)) then
  begin
    Primeira := Lin;
    Ultima := Lin;
  end;
  N := 0;
  for L := Primeira to Ultima do
    if FMemoria.Canal(FLinhas[L - 1]).Existe then
      Inc(N);
  Bit := 1 shl (K - 1);
  if C.Bancos and Bit <> 0 then
  begin
    AplicaBancos(Primeira, Ultima, 0, Bit);
    Avisa(Format(Tr('Banco %d tirado de %s.', 'Bank %d taken out of %s.'),
                 [K, Quantos(N, Tr('canal', 'channel'), Tr('canais', 'channels'))]));
  end
  else
  begin
    AplicaBancos(Primeira, Ultima, Bit, 0);
    Avisa(Format(Tr('Banco %d posto em %s.', 'Bank %d put on %s.'),
                 [K, Quantos(N, Tr('canal', 'channel'), Tr('canais', 'channels'))]));
  end;
end;

{ Os algarismos na coluna Bancos: de 2 a 9 valem na hora; o 1 espera 0,8 s, o Enter ou o algarismo seguinte (0 a 6 dão
  o 10 a 16; outro vale o 1 e começa de novo). O 0 sozinho não é banco. }
procedure TFormPrincipal.DigitaBanco(Key: Char);
var
  D, Primeira, Ultima: Integer;
begin
  D := Ord(Key) - Ord('0');
  if FBancoPendente then
  begin
    FTimerBanco.Enabled := False;
    FBancoPendente := False;
    if D <= 6 then
    begin
      AlternaBanco(10 + D, FBancoLin, FBancoPrimeira, FBancoUltima);
      Exit;
    end;
    AlternaBanco(1, FBancoLin, FBancoPrimeira, FBancoUltima);
  end;
  LinhasEscolhidas(Primeira, Ultima);
  if D = 1 then
  begin
    FBancoPendente := True;
    FBancoLin := Grade.Row;
    FBancoPrimeira := Primeira;
    FBancoUltima := Ultima;
    FTimerBanco.Enabled := True;
  end
  else if D >= 2 then
    AlternaBanco(D, Grade.Row, Primeira, Ultima);
end;

procedure TFormPrincipal.TimerBancoTimer(Sender: TObject);
begin
  FTimerBanco.Enabled := False;
  if FBancoPendente then
  begin
    FBancoPendente := False;
    AlternaBanco(1, FBancoLin, FBancoPrimeira, FBancoUltima);
  end;
end;

{ Uma letra numa célula de lista escolhe a primeira opção que começa com o que se digitou (as letras de até 1 s atrás
  na mesma célula contam juntas: "1" e "5" dão o 15), nas linhas escolhidas, como o editor da lista. As letras de uma
  vez ficam num Desfazer só. }
procedure TFormPrincipal.DigitaNaLista(G: TStringGrid; Key: Char; const Opcoes: TArray<string>);

  function Acha(const S: string): Integer;
  begin
    for Result := 0 to High(Opcoes) do
      if StartsText(S, Opcoes[Result]) then
        Exit;
    Result := -1;
  end;

var
  Agora: UInt64;
  K, Primeira, Ultima: Integer;
begin
  Agora := GetTickCount64;
  if (FDigitadoGrade <> G) or (FDigitadoCol <> G.Col) or (FDigitadoLin <> G.Row) or (Agora - FDigitadoEm > 1000) then
  begin
    FDigitado := '';
    FDigitadoAplicou := False;
  end;
  FDigitadoGrade := G;
  FDigitadoCol := G.Col;
  FDigitadoLin := G.Row;
  FDigitadoEm := Agora;
  FDigitado := FDigitado + Key;
  K := Acha(FDigitado);
  if (K < 0) and (Length(FDigitado) > 1) then
  begin
    FDigitado := Key;
    K := Acha(FDigitado);
  end;
  if K < 0 then
    Exit;
  // com uma linha só, a opção que a célula já tem não muda nada; com várias, as outras podem não ter
  LinhasEscolhidas(Primeira, Ultima);
  if (Opcoes[K] = G.Cells[G.Col, G.Row]) and ((G <> Grade) or (Primeira = Ultima)) then
    Exit;
  if FDigitadoAplicou then
    FMemoria.Desfaz;
  FDigitadoAplicou := Aplica(G, G.Col, G.Row, Opcoes[K]);
end;

// a linha inteira se pinta de novo: a grade só repinta as células que mudaram de escolha
procedure TFormPrincipal.GradeSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
begin
  // o "1" que esperava o segundo algarismo vale na célula de onde se sai
  if FBancoPendente then
    TimerBancoTimer(nil);
  (Sender as TStringGrid).Invalidate;
end;

procedure TFormPrincipal.GradeDblClick(Sender: TObject);
var
  G: TStringGrid;
  P: TPoint;
  Col, Lin: Integer;
begin
  G := Sender as TStringGrid;
  P := G.ScreenToClient(Mouse.CursorPos);
  G.MouseToCell(P.X, P.Y, Col, Lin);
  if Lin >= 1 then
  begin
    G.Col := Col;
    IniciaEdicao(G, Col, Lin);
  end;
end;

procedure TFormPrincipal.GradeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  G: TStringGrid;
begin
  G := Sender as TStringGrid;
  case Key of
    VK_RETURN, VK_F2, VK_SPACE:
      begin
        // o Enter confirma o "1" que esperava o segundo algarismo na coluna Bancos
        if (Key = VK_RETURN) and FBancoPendente then
          TimerBancoTimer(nil)
        else
          IniciaEdicao(G, G.Col, G.Row);
        Key := 0;
      end;
    VK_ADD, VK_OEM_PLUS:
      if (ssCtrl in Shift) and (G = Grade) then
      begin
        ItemInserirLinhaClick(nil);
        Key := 0;
      end;
    VK_SUBTRACT, VK_OEM_MINUS:
      if (ssCtrl in Shift) and (G = Grade) then
      begin
        ItemRemoverLinhaClick(nil);
        Key := 0;
      end;
    VK_DELETE:
      if G = Grade then
      begin
        BotaoApagarCanalClick(nil);
        Key := 0;
      end
      else if G = GradeRadio then
      begin
        BotaoApagarRadioClick(nil);
        Key := 0;
      end;
    Ord('C'):
      if (ssCtrl in Shift) and (G = Grade) then
      begin
        ItemCopiarClick(nil);
        Key := 0;
      end;
    Ord('V'):
      if (ssCtrl in Shift) and (G = Grade) then
      begin
        ItemColarClick(nil);
        Key := 0;
      end;
  end;
end;

{ Começar a digitar numa célula de texto já abre o editor com a letra; numa de lista, escolhe a opção que começa com
  ela (DigitaNaLista); na de bancos, o número liga ou desliga o banco (DigitaBanco). }
procedure TFormPrincipal.GradeKeyPress(Sender: TObject; var Key: Char);
var
  G: TStringGrid;
  Opcoes: TArray<string>;
  Atual: string;
begin
  G := Sender as TStringGrid;
  if Key <= ' ' then
    Exit;
  case Celula(G, G.Col, G.Row, Opcoes, Atual) of
    tcTexto:
      IniciaEdicao(G, G.Col, G.Row, Key);
    tcLista:
      DigitaNaLista(G, Key, Opcoes);
    tcBancos:
      if CharInSet(Key, ['0'..'9']) then
        DigitaBanco(Key);
  else
    Exit;
  end;
  Key := #0;
end;

procedure TFormPrincipal.BotaoNovoCanalClick(Sender: TObject);
var
  N, L: Integer;
begin
  for N := 1 to CANAIS do
    if not FMemoria.Canal(N).Existe then
    begin
      FNovo := N;
      Busca.Text := '';
      PreencheGrade;
      for L := 0 to High(FLinhas) do
        if FLinhas[L] = N then
        begin
          Grade.Row := L + 1;
          Grade.Col := COL_RX;
          Grade.SetFocus;
          IniciaEdicao(Grade, COL_RX, L + 1);
          Avisa(Format(Tr('Canal %d: digite a frequência de RX, em MHz.', 'Channel %d: type the RX frequency, in MHz.'),
                       [N]));
        end;
      Exit;
    end;
  Avisa(Tr('Os 960 canais estão ocupados.', 'All 960 channels are taken.'));
end;

procedure TFormPrincipal.BotaoApagarCanalClick(Sender: TObject);
var
  Primeira, Ultima, L, N: Integer;
begin
  LinhasEscolhidas(Primeira, Ultima);
  if (Primeira < 1) or (Ultima > Length(FLinhas)) then
    Exit;
  N := 0;
  for L := Primeira to Ultima do
    if FMemoria.Canal(FLinhas[L - 1]).Existe then
      Inc(N);
  if (N = 0) or (N > 1) and not Confirma(Format(Tr('Apagar %d canais?', 'Delete %d channels?'), [N])) then
    Exit;
  FMemoria.Guarda;
  for L := Primeira to Ultima do
    FMemoria.ApagaCanal(FLinhas[L - 1]);
  PreencheGrade;
  PreencheBancos;
end;

{ Copiar, como numa planilha: com a escolha a partir da coluna Nº, os canais inteiros (texto separado por TAB, um por
  linha, com o número na frente); de outra coluna, só as células escolhidas. }
procedure TFormPrincipal.ItemCopiarClick(Sender: TObject);
var
  Primeira, Ultima, L, Col: Integer;
  S: TStringList;
  Campos: TArray<string>;
  Sel: TGridRect;
begin
  LinhasEscolhidas(Primeira, Ultima);
  Sel := Grade.Selection;
  if (Sel.Top <> Primeira) or (Sel.Bottom <> Ultima) then
  begin
    Sel.Left := Grade.Col;
    Sel.Right := Grade.Col;
  end;
  S := TStringList.Create;
  try
    if Sel.Left = 0 then
    begin
      for L := Primeira to Ultima do
        if (L >= 1) and (L <= Length(FLinhas)) and FMemoria.Canal(FLinhas[L - 1]).Existe then
          S.Add(string.Join(#9, Grade.Rows[L].ToStringArray));
      Avisa(Format(Tr('%d canais copiados.', '%d channels copied.'), [S.Count]));
    end
    else
    begin
      for L := Primeira to Ultima do
      begin
        Campos := nil;
        for Col := Sel.Left to Sel.Right do
          Campos := Campos + [Grade.Cells[Col, L]];
        S.Add(string.Join(#9, Campos));
      end;
      Avisa(Quantos(S.Count * (Sel.Right - Sel.Left + 1), Tr('célula copiada', 'cell copied'),
                    Tr('células copiadas', 'cells copied')) + '.');
    end;
    Clipboard.AsText := S.Text;
  finally
    S.Free;
  end;
end;

{ Colar: linhas com todas as colunas (copiadas daqui a partir do Nº, ou de uma planilha igual) são canais inteiros
  (ColaCanais); o resto são células (ColaCelulas). }
procedure TFormPrincipal.ItemColarClick(Sender: TObject);
var
  Linhas: TArray<string>;
  Tabela: TArray<TArray<string>>;
  Canais: Boolean;
  L: Integer;
begin
  CancelaEdicao;
  if FMemoria.Vazia or (Grade.Row < 1) or (Grade.Row > Length(FLinhas)) then
    Exit;
  Linhas := Clipboard.AsText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]);
  while (Linhas <> nil) and (Linhas[High(Linhas)] = '') do
    SetLength(Linhas, Length(Linhas) - 1);
  if Linhas = nil then
    Exit;
  Canais := True;
  SetLength(Tabela, Length(Linhas));
  for L := 0 to High(Linhas) do
  begin
    Tabela[L] := Linhas[L].Split([#9]);
    Canais := Canais and ((Linhas[L].Trim = '') or (Length(Tabela[L]) = Grade.ColCount));
  end;
  if Canais then
    ColaCanais(Linhas)
  else
    ColaCelulas(Tabela);
end;

{ Os canais copiados entram a partir da linha de agora, um por linha, na ordem: os números de onde vieram não
  importam. }
procedure TFormPrincipal.ColaCanais(const Linhas: TArray<string>);
var
  Campos: TArray<string>;
  L, N, Col: Integer;
begin
  FMemoria.Guarda;
  N := FLinhas[Grade.Row - 1];
  try
    for L := 0 to High(Linhas) do
    begin
      if (N > CANAIS) or (Linhas[L].Trim = '') then
        Continue;
      Campos := Linhas[L].Split([#9]);
      if Length(Campos) <= COL_RX then
        Continue;
      FMemoria.ApagaCanal(N);
      AplicaCanal(COL_RX, N, Campos[COL_RX]);
      for Col := COL_NOME to Min(High(Campos), COL_BANCOS) do
        if Col <> COL_RX then
          AplicaCanal(Col, N, Campos[Col]);
      Inc(N);
    end;
  except
    on E: EConvertError do
    begin
      FMemoria.Desfaz;
      Avisa(E.Message);
    end;
  end;
  PreencheGrade;
  PreencheBancos;
end;

{ As células copiadas: um valor só vai para todas as células escolhidas (o mesmo banco ou a mesma potência em vários
  canais); um bloco vai a partir da célula escolhida, linha a linha, cortado no fim da grade. A coluna Nº não se cola
  (mover é escrevendo nela), e um canal vazio só nasce pela frequência de RX, que vai antes das outras colunas da
  linha. Um valor que não serve na coluna desfaz tudo e diz qual. }
procedure TFormPrincipal.ColaCelulas(const Tabela: TArray<TArray<string>>);
var
  Sel: TGridRect;
  L, Col, I, J, N, Primeira, Ultima: Integer;
begin
  LinhasEscolhidas(Primeira, Ultima);
  Sel := Grade.Selection;
  if (Sel.Top <> Primeira) or (Sel.Bottom <> Ultima) then
  begin
    Sel.Left := Grade.Col;
    Sel.Right := Grade.Col;
  end;
  N := 0;
  FMemoria.Guarda;
  try
    if (Length(Tabela) = 1) and (Length(Tabela[0]) = 1) then
    begin
      for L := Primeira to Ultima do
      begin
        if (Sel.Left <= COL_RX) and (Sel.Right >= COL_RX) and ColaNaCelula(COL_RX, L, Tabela[0][0]) then
          Inc(N);
        for Col := Max(1, Sel.Left) to Sel.Right do
          if (Col <> COL_RX) and ColaNaCelula(Col, L, Tabela[0][0]) then
            Inc(N);
      end;
    end
    else
      for I := 0 to High(Tabela) do
      begin
        L := Primeira + I;
        if L > Length(FLinhas) then
          Break;
        J := COL_RX - Sel.Left;
        if (J >= 0) and (J <= High(Tabela[I])) and ColaNaCelula(COL_RX, L, Tabela[I][J]) then
          Inc(N);
        for J := 0 to High(Tabela[I]) do
        begin
          Col := Sel.Left + J;
          if (Col >= 1) and (Col < Grade.ColCount) and (Col <> COL_RX) and ColaNaCelula(Col, L, Tabela[I][J]) then
            Inc(N);
        end;
      end;
  except
    on E: EConvertError do
    begin
      FMemoria.Desfaz;
      PreencheGrade;
      PreencheBancos;
      Avisa(E.Message);
      Exit;
    end;
  end;
  if N = 0 then
    FMemoria.Desfaz;
  PreencheGrade;
  PreencheBancos;
  Avisa(Quantos(N, Tr('célula colada', 'cell pasted'), Tr('células coladas', 'cells pasted')) + '.');
end;

{ Um valor colado numa célula, conferido como o editor dela confere: o de lista tem de ser uma das opções (sem olhar
  maiúsculas), e o de bancos, números de 1 a 16. Devolve se colou (a célula de um canal vazio, fora o RX, não cola). }
function TFormPrincipal.ColaNaCelula(Col, Lin: Integer; Valor: string): Boolean;
var
  Opcoes: TArray<string>;
  Atual, Parte: string;
  K: Integer;
begin
  Result := False;
  Valor := Valor.Trim;
  case Celula(Grade, Col, Lin, Opcoes, Atual) of
    tcNada:
      Exit;
    tcLista:
      begin
        K := High(Opcoes);
        while (K >= 0) and not SameText(Opcoes[K], Valor) do
          Dec(K);
        if K < 0 then
          raise EConvertError.CreateFmt(Tr('"%s" não é um valor da coluna %s.', '"%s" is not a value of the %s column.'),
                                        [Valor, Grade.Cells[Col, 0]]);
        Valor := Opcoes[K];
      end;
    tcBancos:
      for Parte in Valor.Split([',', ' ', ';'], TStringSplitOptions.ExcludeEmpty) do
        if not TryStrToInt(Parte, K) or (K < 1) or (K > BANCOS) then
          raise EConvertError.CreateFmt(Tr('"%s" não é um banco: eles vão de 1 a %d.',
                                           '"%s" is not a bank: they go from 1 to %d.'), [Parte, BANCOS]);
  end;
  AplicaCanal(Col, FLinhas[Lin - 1], Valor);
  Result := True;
end;

{ A ordem dos canais }

// o número escrito na coluna Nº: o canal vai para ele (TMemoriaBJ8300.MoveCanal), e a faixa no alto conta o que desceu
procedure TFormPrincipal.MoveDaGrade(N: Integer; const Valor: string);
var
  Para, K, L: Integer;
begin
  if not TryStrToInt(Valor.Trim, Para) then
    raise EConvertError.CreateFmt(Tr('O número vai de 1 a %d.', 'The number goes from 1 to %d.'), [CANAIS]);
  K := FMemoria.MoveCanal(N, Para);
  PreencheGrade;
  PreencheBancos;
  for L := 0 to High(FLinhas) do
    if FLinhas[L] = Para then
      Grade.Row := L + 1;
  if K > 0 then
    AvisaCanais(Format(Tr('O canal %d foi para o %d, e os canais %d a %d desceram uma posição (agora são o %d a %d).',
                          'Channel %d went to %d, and channels %d to %d moved down one position (they are now %d to ' +
                          '%d).'), [N, Para, Para, K, Para + 1, K + 1]))
  else if N <> Para then
    AvisaCanais(Format(Tr('O canal %d foi para o %d.', 'Channel %d went to %d.'), [N, Para]));
end;

// Ctrl++: um número vazio no canal da linha, que desce com os de logo depois dele; o canal novo começa pelo RX
procedure TFormPrincipal.ItemInserirLinhaClick(Sender: TObject);
var
  N, K, L: Integer;
begin
  CancelaEdicao;
  if FMemoria.Vazia or (Grade.Row < 1) or (Grade.Row > Length(FLinhas)) then
    Exit;
  N := FLinhas[Grade.Row - 1];
  FMemoria.Guarda;
  try
    K := FMemoria.InsereLinha(N);
  except
    on E: EConvertError do
    begin
      FMemoria.Desfaz;
      Avisa(E.Message);
      Exit;
    end;
  end;
  if K = 0 then
    FMemoria.Desfaz;   // o número já estava vazio: nada mudou
  FNovo := N;
  Busca.Text := '';
  PreencheGrade;
  PreencheBancos;
  if K > 0 then
    AvisaCanais(Format(Tr('Aberto o número %d: os canais %d a %d desceram uma posição (agora são o %d a %d). Digite a ' +
                          'frequência de RX do canal novo.',
                          'Number %d opened: channels %d to %d moved down one position (they are now %d to %d). Type ' +
                          'the new channel''s RX frequency.'), [N, N, K, N + 1, K + 1]));
  for L := 0 to High(FLinhas) do
    if FLinhas[L] = N then
    begin
      Grade.Row := L + 1;
      Grade.Col := COL_RX;
      Grade.SetFocus;
      IniciaEdicao(Grade, COL_RX, L + 1);
    end;
end;

// Ctrl+-: os canais das linhas escolhidas saem, e os de logo depois de cada um sobem uma posição
procedure TFormPrincipal.ItemRemoverLinhaClick(Sender: TObject);
var
  Primeira, Ultima, L, N, Subiram, Numero: Integer;
begin
  CancelaEdicao;
  LinhasEscolhidas(Primeira, Ultima);
  if FMemoria.Vazia or (Primeira < 1) or (Ultima > Length(FLinhas)) then
    Exit;
  N := 0;
  Numero := 0;
  for L := Primeira to Ultima do
    if FMemoria.Canal(FLinhas[L - 1]).Existe then
    begin
      Inc(N);
      Numero := FLinhas[L - 1];
    end;
  if (N = 0) or (N > 1) and not Confirma(Format(Tr('Tirar %d canais e subir os que vêm depois deles?',
                                                   'Remove %d channels and move up the ones after them?'), [N])) then
    Exit;
  FMemoria.Guarda;
  Subiram := 0;
  // de baixo para cima: tirar um não muda o número dos de cima
  for L := Ultima downto Primeira do
    if FMemoria.Canal(FLinhas[L - 1]).Existe then
      Inc(Subiram, FMemoria.RemoveLinha(FLinhas[L - 1]));
  PreencheGrade;
  PreencheBancos;
  Grade.Row := Max(1, Min(Primeira, Length(FLinhas)));
  if (N = 1) and (Subiram = 0) then
    AvisaCanais(Format(Tr('O canal %d saiu.', 'Channel %d was removed.'), [Numero]))
  else if N = 1 then
    AvisaCanais(Format(Tr('O canal %d saiu, e %s depois dele subiu uma posição.',
                          'Channel %d was removed, and %s after it moved up one position.'),
                       [Numero, Quantos(Subiram, Tr('canal que vinha', 'channel'), Tr('canais que vinham', 'channels'))]))
  else
    AvisaCanais(Format(Tr('%d canais saíram, e os que vinham depois deles subiram uma posição.',
                          '%d channels were removed, and the ones after them moved up one position.'), [N]));
end;

// os canais em 1, 2, 3..., na ordem em que estão, sem os números vazios no meio
procedure TFormPrincipal.ItemCompactarClick(Sender: TObject);
var
  K: Integer;
begin
  CancelaEdicao;
  if FMemoria.Vazia then
    Exit;
  if not Confirma(Format(Tr(
       'Numerar os %d canais de 1 a %d, na ordem em que estão, sem os números vazios no meio?'#13#10#13#10 +
       'Os bancos vão com cada canal, e o rádio passa a mostrar os números novos. Desfazer volta.',
       'Number the %d channels from 1 to %d, in their current order, without the empty numbers in between?'#13#10#13#10 +
       'The banks go with each channel, and the radio will show the new numbers. Undo brings it back.'),
       [FMemoria.Salvos, FMemoria.Salvos])) then
    Exit;
  FMemoria.Guarda;
  K := FMemoria.Compacta;
  if K = 0 then
  begin
    FMemoria.Desfaz;
    Avisa(Format(Tr('Os canais já estão em sequência, de 1 a %d.', 'The channels are already in sequence, 1 to %d.'),
                 [FMemoria.Salvos]));
    Exit;
  end;
  PreencheGrade;
  PreencheBancos;
  AvisaCanais(Format(Tr('Os canais foram numerados de 1 a %d, na ordem: %s de número.',
                        'The channels were numbered 1 to %d, in order: %s number.'),
                     [FMemoria.Salvos, Quantos(K, Tr('mudou', 'changed'), Tr('mudaram', 'changed'))]));
end;

{ Os bancos: subir e descer o escolhido na grade, e os bancos pelas zonas de fábrica }

procedure TFormPrincipal.MoveBanco(Delta: Integer);
var
  K: Integer;
begin
  CancelaEdicao;
  K := GradeBancos.Row - 1;
  if FMemoria.Vazia or (K < 0) or (K + Delta < 0) or (K + Delta >= BANCOS) then
    Exit;
  FMemoria.Guarda;
  FMemoria.TrocaBancos(K, K + Delta);
  PreencheBancos;
  PreencheGrade;
  GradeBancos.Row := K + Delta + 1;
  Mudou;
  Avisa(Format(Tr('O banco %d passou a ser o %d, e o %d o %d.', 'Bank %d became %d, and %d became %d.'),
               [K + 1, K + Delta + 1, K + Delta + 1, K + 1]));
end;

procedure TFormPrincipal.BotaoSubirBancoClick(Sender: TObject);
begin
  MoveBanco(-1);
end;

procedure TFormPrincipal.BotaoDescerBancoClick(Sender: TObject);
begin
  MoveBanco(1);
end;

procedure TFormPrincipal.BotaoZonasClick(Sender: TObject);
var
  K: Integer;
begin
  CancelaEdicao;
  if FMemoria.Vazia or not Confirma(Tr(
       'Pôr os canais de cada zona de fábrica no banco do mesmo número?'#13#10#13#10 +
       'A zona 1 é a dos canais 1 a 64, a 2 a dos canais 65 a 128, e assim até a 15 (897 a 960). Nenhum canal sai dos ' +
       'bancos em que já está, e Desfazer volta.',
       'Put the channels of each stock zone in the bank with the same number?'#13#10#13#10 +
       'Zone 1 is channels 1 to 64, zone 2 channels 65 to 128, and so on up to zone 15 (897 to 960). No channel leaves ' +
       'the banks it is already in, and Undo brings it back.')) then
    Exit;
  FMemoria.Guarda;
  K := FMemoria.BancosPelasZonas;
  if K = 0 then
  begin
    FMemoria.Desfaz;
    Avisa(Tr('Nada mudou: os canais já estão no banco da zona deles.',
             'Nothing changed: the channels are already in their zone''s bank.'));
    Exit;
  end;
  PreencheBancos;
  PreencheGrade;
  Mudou;
  Avisa(Quantos(K, Tr('canal entrou no banco da zona de fábrica dele', 'channel went into its stock zone''s bank'),
                Tr('canais entraram no banco da zona de fábrica deles', 'channels went into their stock zone''s bank')) + '.');
end;

{ O teclado do PC no controle remoto }

// o caractere que a tecla dá com o Shift (e o AltGr) de agora, pelo teclado do Windows: o * e o # de cada país
function CaractereDaTecla(Key: Word): Char;
var
  Estado: TKeyboardState;
  Buf: array[0..3] of WideChar;
begin
  Result := #0;
  // o bit 2 do wFlags deixa o estado das teclas mortas como estava (Windows 10 1607 em diante)
  if GetKeyboardState(Estado) and (ToUnicode(Key, MapVirtualKey(Key, MAPVK_VK_TO_VSC), Estado, Buf, Length(Buf), 4) = 1) then
    Result := Buf[0];
end;

{ As laterais lado a lado, na largura do teclado. No KSUN HF123D e no BJ-7800 (o SYSTEM > KEYPAD do rádio, v207 e v210),
  entre o VFO/MR e o A/B, e no BJ-7800 com a BAND no meio. A largura e o vão são os da linha de cima, já na escala da
  tela. }
procedure TFormPrincipal.MostraTeclado(Teclado: Integer);
var
  Fila: TArray<Integer>;
  T: TTecla;
  I, K, Vao, Passo: Integer;
begin
  FTecladoAVista := Teclado;
  case Teclado of
    TECLADO_KSUN: Fila := [TECLA_VFO_MR, TECLA_PF2, TECLA_PF3, TECLA_AB];
    TECLADO_BJ7800: Fila := [TECLA_VFO_MR, TECLA_PF2, TECLA_BANDA, TECLA_PF3, TECLA_AB];
  else
    Fila := [TECLA_PF2, TECLA_PF3];
  end;
  Vao := FTeclas[1].Left - FTeclas[0].Width;
  Passo := FTeclas[3].Left + FTeclas[3].Width + Vao;
  for I := LATERAIS to High(FTeclas) do
  begin
    T := FTeclas[I];
    T.Visible := False;
    for K := 0 to High(Fila) do
      if Fila[K] = T.Tag then
      begin
        T.SetBounds(K * Passo div Length(Fila), T.Top, (K + 1) * Passo div Length(Fila) - Vao - K * Passo div Length(Fila),
                    T.Height);
        T.Visible := True;
      end;
  end;
end;

// a tecla do rádio de uma tecla do PC, ou nil
function TFormPrincipal.TeclaDoRemoto(Key: Word): TTecla;
var
  Codigo, I: Integer;
  Ch: Char;
begin
  Result := nil;
  case Key of
    VK_SPACE:
      Exit(FBotaoPtt);
    VK_UP:
      Codigo := TECLA_CIMA;
    VK_DOWN:
      Codigo := TECLA_BAIXO;
    VK_RETURN:
      Codigo := TECLA_OK;
    VK_BACK, VK_ESCAPE:
      Codigo := TECLA_EXIT;
    VK_F2:
      Codigo := TECLA_PF2;
    VK_F3:
      Codigo := TECLA_PF3;
    VK_F4:
      Codigo := TECLA_VFO_MR;
    VK_F5:
      Codigo := TECLA_AB;
    VK_F6:
      Codigo := TECLA_BANDA;
  else
    Ch := CaractereDaTecla(Key);
    Codigo := -1;
    for I := 0 to High(TECLAS_RADIO) do
      if (Ch <> #0) and (TECLAS_RADIO[I].Texto = Ch) then
        Codigo := TECLAS_RADIO[I].Codigo;
    if Codigo < 0 then
      Exit;
  end;
  for var T in FTeclas do
    if (T.Tag = Codigo) and T.Visible then
      Exit(T);
end;

procedure TFormPrincipal.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (FTeclaVk <> 0) and (Key = FTeclaVk) then
  begin
    SoltaDoTeclado;
    Key := 0;
  end;
end;

// a tecla do PC solta (ou a janela sem o foco): a do rádio também, e o PTT
procedure TFormPrincipal.SoltaDoTeclado;
begin
  if FTeclaVk = 0 then
    Exit;
  FTeclaVk := 0;
  if FTeclaControle <> nil then
    FTeclaControle.Solta;
  FTeclaControle := nil;
  SoltaTudo;
end;

procedure TFormPrincipal.AppDesativou(Sender: TObject);
begin
  SoltaDoTeclado;
end;

procedure TFormPrincipal.BotaoImportarCsvClick(Sender: TObject);
var
  Canais: TArray<TCanal>;
  Erros: TArray<string>;
  C: TCanal;
  E: string;
begin
  if (Sender <> nil) and not DialogoCsv.Execute then
    Exit;
  Canais := CsvParaCanais(TFile.ReadAllText(DialogoCsv.FileName), FMemoria.Canal, Erros);
  for E in Erros do
    Registra(E);
  if Canais = nil then
  begin
    Avisa(Tr('Nenhum canal no CSV.', 'No channel in the CSV.'));
    Exit;
  end;
  if not Confirma(Format(Tr('Importar %d canais do CSV (%d linhas não servem, veja o Registro)? Os que já existem com o ' +
                            'mesmo número são substituídos.',
                            'Import %d channels from the CSV (%d lines do not fit, see the Log)? The existing ones with ' +
                            'the same number are replaced.'), [Length(Canais), Length(Erros)])) then
    Exit;
  FMemoria.Guarda;
  for C in Canais do
    FMemoria.PoeCanal(C);
  PreencheGrade;
  PreencheBancos;
  Avisa(Format(Tr('%d canais importados; falta gravar no rádio.', '%d channels imported; still to write to the radio.'),
               [Length(Canais)]));
end;

procedure TFormPrincipal.BotaoExportarCsvClick(Sender: TObject);
begin
  DialogoSalvarCsv.FileName := 'BJ8300-canais.csv';
  if not DialogoSalvarCsv.Execute then
    Exit;
  TFile.WriteAllText(DialogoSalvarCsv.FileName, CanaisParaCsv(FMemoria), TEncoding.UTF8);
  Avisa(Format(Tr('CSV salvo em %s.', 'CSV saved to %s.'), [DialogoSalvarCsv.FileName]));
end;

{ As portas: as seriais (o cabo), os rádios que a última procura achou pelo Bluetooth LE, e por último o item que
  procura de novo. }
procedure TFormPrincipal.ListaAsPortas;
var
  Antes: string;
  I, Ch340, NCh340: Integer;
begin
  if (ComboPorta.ItemIndex >= 0) and (ComboPorta.ItemIndex < ComboPorta.Items.Count - 1) then
    Antes := ComboPorta.Items[ComboPorta.ItemIndex]
  else
    Antes := '';
  FPortas := ListaPortas;
  ComboPorta.Items.Clear;
  Ch340 := -1;
  NCh340 := 0;
  for I := 0 to High(FPortas) do
  begin
    ComboPorta.Items.Add(FPortas[I].Descricao);
    if FPortas[I].Ch340 then
    begin
      Inc(NCh340);
      Ch340 := I;
    end;
  end;
  for I := 0 to High(FRadiosBle) do
    ComboPorta.Items.Add(Format('Bluetooth: %s (%s)', [FRadiosBle[I].Nome, FRadiosBle[I].Endereco]));
  ComboPorta.Items.Add(Tr('Bluetooth: procurar o rádio...', 'Bluetooth: search for the radio...'));
  ComboPorta.ItemIndex := ComboPorta.Items.IndexOf(Antes);
  // Sozinha, só a única porta do CH340 ou a única porta: com duas, a outra pode ter outro rádio.
  if ComboPorta.ItemIndex < 0 then
    if NCh340 = 1 then
      ComboPorta.ItemIndex := Ch340
    else if (Length(FPortas) = 1) and (FRadiosBle = nil) then
      ComboPorta.ItemIndex := 0;
  if (Length(FPortas) = 0) and (FRadiosBle = nil) then
    Registra(Tr('Nenhuma porta serial. Ligue o cabo e clique em Atualizar; se ele não aparecer, instale o driver ' +
                'CH341SER da WCH, o fabricante do chip do cabo. Para o Bluetooth, escolha o último item da lista.',
                'No serial port. Plug in the cable and click Refresh; if it does not show up, install the CH341SER ' +
                'driver from WCH, the maker of the cable''s chip. For Bluetooth, choose the last item of the list.'))
  else if ComboPorta.ItemIndex < 0 then
    Registra(Tr('Escolha a porta do cabo.', 'Choose the cable port.'));
  Habilita;
end;

{ O que está escolhido na lista: o índice da porta serial (0..), a do rádio Bluetooth (depois das portas), PROCURA_BLE
  no item que procura, e -2 sem nada. }
function TFormPrincipal.Escolhida: Integer;
begin
  Result := ComboPorta.ItemIndex;
  if Result < 0 then
    Result := -2
  else if Result = ComboPorta.Items.Count - 1 then
    Result := PROCURA_BLE;
end;

procedure TFormPrincipal.Habilita;
var
  Livre, ComPorta, Ajusta, Edita, Remoto, PeloCabo: Boolean;
begin
  Livre := FTarefa = nil;
  Remoto := RemotoLigado;
  ComPorta := Livre and (Escolhida >= 0);
  Edita := Livre and not FMemoria.Vazia;
  ListaNav.Invalidate;   // as páginas apagadas com o controle remoto ligado
  ComboPorta.Enabled := Livre;
  BotaoAtualizar.Enabled := Livre;
  BotaoLer.Enabled := ComPorta;
  BotaoGravarRadio.Enabled := ComPorta and (FMemoria.PodeGravar or EdicaoPendente);
  BotaoDesfazer.Enabled := Edita and FMemoria.PodeDesfazer;
  Grade.Enabled := Edita;
  GradeBancos.Enabled := Edita;
  GradeRadio.Enabled := Edita;
  CheckVaziasRadio.Enabled := Edita;
  BotaoApagarRadio.Enabled := Edita;
  GradeAjustes.Enabled := Edita;
  FLinhaRoger.Enabled := Edita;
  FTeclado.Enabled := Edita;
  BotaoPausa.Enabled := Edita;
  ComboDuracaoNova.Enabled := Edita;
  ComboModelos.Enabled := Edita;
  BotaoImportarSom.Enabled := Edita;
  EditInicio.Enabled := Edita;
  EditDuracao.Enabled := Edita;
  BotaoOuvir.Enabled := FNotas <> nil;
  for var A in FAbasRoger do
    A.Enabled := Livre;
  BotaoSomAbrir.Enabled := Livre;
  EditSomInicio.Enabled := Livre;
  BotaoSomOuvir.Enabled := (FAbaRoger >= MELODIAS) and (FSons[FAbaRoger - MELODIAS].Amostras <> nil);
  BotaoSomGravar.Enabled := ComPorta and (FAbaRoger >= MELODIAS) and (FSons[FAbaRoger - MELODIAS].Amostras <> nil);
  BotaoSomApagar.Enabled := ComPorta and (FAbaRoger >= MELODIAS);
  MostraNotaEscolhida;
  BotaoNovoCanal.Enabled := Edita;
  BotaoApagarCanal.Enabled := Edita;
  BotaoSubirBanco.Enabled := Edita;
  BotaoDescerBanco.Enabled := Edita;
  BotaoZonas.Enabled := Edita;
  BotaoImportarCsv.Enabled := Edita;
  BotaoExportarCsv.Enabled := Edita;
  BotaoImagem.Enabled := Livre;
  // o ajuste só vale para a imagem escolhida que não tem o tamanho do logo
  Ajusta := Livre and (FImagem <> nil) and ((FImagem.Width <> LOGO_LARGURA) or (FImagem.Height <> LOGO_ALTURA));
  RadioPreencher.Enabled := Ajusta;
  RadioInteira.Enabled := Ajusta;
  BotaoLerLogo.Enabled := ComPorta;
  BotaoSalvarLogo.Enabled := Livre and (FLogo <> nil);
  BotaoGravarLogo.Enabled := ComPorta and (FLogo <> nil);
  BotaoConectar.Enabled := ComPorta or Remoto;
  FPagina.Habilita(ComPorta or Remoto, Remoto);
  if Remoto then
    BotaoConectar.Caption := Tr('Desconectar', 'Disconnect')
  else
    BotaoConectar.Caption := Tr('Conectar', 'Connect');
  PainelTeclado.Enabled := Remoto;
  BotaoAbrirBackup.Enabled := Livre;
  BotaoSalvarBackup.Enabled := Edita;
  // o firmware só se grava pelo cabo
  PeloCabo := ComPorta and (Escolhida < Length(FPortas));
  BotaoEscolher.Enabled := Livre;
  BotaoGravar.Enabled := PeloCabo and (FAnc.Claro <> nil);
  BotaoVerificar.Enabled := Livre;
  BotaoBaixar.Enabled := PeloCabo and (FRelease.Url <> '');
  BotaoPrograma.Enabled := Livre and (FPrograma.Url <> '') and (ComparaVersoes(FPrograma.Versao, VERSAO_TEMPRA_LINK) > 0);
  BotaoFabrica.Enabled := PeloCabo;
  BotaoCancelar.Visible := not Livre and not (FAcao in [acProcurar, acRemoto]);
  Barra.Visible := not Livre and (FAcao <> acRemoto);
  LabelVelocidade.Visible := not Barra.Visible;
end;

procedure TFormPrincipal.Registra(const Msg: string);
begin
  MemoRegistro.Lines.Add(FormatDateTime('hh:nn:ss  ', Now) + Msg);
  LabelEstado.Caption := Msg;
  LabelEstado.Hint := Msg;   // a linha corta com reticências; a mensagem inteira fica na dica e no Registro
  if FDestaque then
    LabelEstado.Font.Color := COR_TEXTO
  else
    LabelEstado.Font.Color := COR_TEXTO_FRACO;
end;

// O canto direito da barra de baixo: a velocidade em que o rádio respondeu na última conversa pelo cabo (desde a V4.3T,
// a do SYSTEM > CABLE SPEED), ou o Bluetooth; vazio antes de ele responder. Lendo ou gravando, a barra de andamento o
// cobre.
procedure TFormPrincipal.MostraVelocidade(Baud: Cardinal; Respondeu: Boolean);
begin
  if Baud > 0 then
    LabelVelocidade.Caption := Format(Tr('Cabo a %d bps', 'Cable at %d bps'), [Baud])
  else if Respondeu then
    LabelVelocidade.Caption := 'Bluetooth'
  else
    LabelVelocidade.Caption := '';
end;

// A gravação do firmware: a barra de baixo em vermelho, com o texto claro e em negrito e a roda girando, para ninguém
// desligar o rádio nem tirar o cabo no meio, nem achar que travou quando a barra de andamento para.
procedure TFormPrincipal.DestacaGravacao(Liga: Boolean);
var
  Esquerda: Integer;
begin
  FDestaque := Liga;
  FRoda.Girando := Liga;
  if Liga then
  begin
    PainelBase.Color := COR_GRAVANDO;
    LabelEstado.Font.Style := [fsBold];
    LabelEstado.Font.Color := COR_TEXTO;
    Esquerda := FRoda.BoundsRect.Right + MulDiv(10, CurrentPPI, 96);
  end
  else
  begin
    PainelBase.Color := COR_NAV;
    LabelEstado.Font.Style := [];
    LabelEstado.Font.Color := COR_TEXTO_FRACO;
    Esquerda := FRoda.Left;
  end;
  // o rótulo abre lugar para a roda, com a ponta direita onde estava
  LabelEstado.SetBounds(Esquerda, LabelEstado.Top, LabelEstado.BoundsRect.Right - Esquerda, LabelEstado.Height);
end;

// um aviso de uma ação na janela: embaixo, em destaque, e no registro
procedure TFormPrincipal.Avisa(const Msg: string);
begin
  Registra(Msg);
  LabelEstado.Font.Color := COR_AMBAR;
end;

// um aviso de mais de uma linha, numa caixa (a barra de baixo só mostra a primeira)
procedure TFormPrincipal.Alerta(const Msg: string);
begin
  Application.MessageBox(PChar(Msg), PChar(Caption), MB_OK or MB_ICONWARNING);
end;

// O que chega da thread vai para a janela pela fila da thread principal. (Com o método anônimo direto no
// TThread.Queue, o compilador não acha a sobrecarga.)
procedure TFormPrincipal.NaJanela(P: TThreadProcedure);
begin
  System.Classes.TThread.Queue(nil, P);
end;

// Os avisos e o andamento chegam da thread.
function TFormPrincipal.Avisos: TProc<string>;
begin
  Result :=
    procedure(Msg: string)
    begin
      NaJanela(procedure begin Registra(Msg) end);
    end;
end;

function TFormPrincipal.Andamento: TProc<Integer, Integer>;
begin
  Result :=
    procedure(Feito, Total: Integer)
    begin
      NaJanela(
        procedure
        begin
          Barra.Max := Max(Total, 1);
          Barra.Position := Feito;
        end);
    end;
end;

function TFormPrincipal.Porta: string;
begin
  Result := ComboPorta.Items[ComboPorta.ItemIndex];
end;

// O caminho do item escolhido, para a thread abrir: a serial, ou a conexão com o rádio Bluetooth.
function TFormPrincipal.AbreTransporte: TFunc<ITransporte>;
var
  K: Integer;
  Nome: string;
  Radio: TRadioBLE;
  Registra_: TProc<string>;
begin
  K := Escolhida;
  if K < Length(FPortas) then
  begin
    Nome := FPortas[K].Nome;
    Result := function: ITransporte begin Result := TPortaSerial.Create(Nome) end;
  end
  else
  begin
    Radio := FRadiosBle[K - Length(FPortas)];
    Registra_ := Avisos();
    Result := function: ITransporte begin Result := TTransporteBLE.Create(Radio.Aparelho, Registra_) end;
  end;
end;

function TFormPrincipal.Confirma(const Pergunta: string): Boolean;
begin
  Result := Application.MessageBox(PChar(Pergunta), PChar(Caption),
                                   MB_YESNO or MB_ICONWARNING or MB_DEFBUTTON2) = IDYES;
end;

// Antes de trocar a memória (ler o rádio, abrir um backup, sair): as mudanças que não foram para o rádio se perdem.
function TFormPrincipal.DescartaMudancas: Boolean;
begin
  FechaEdicao;   // o texto que ainda está na célula também é uma mudança (fechar a janela não tira o foco dele)
  Result := not FMemoria.Mudou or Confirma(Tr(
    'As mudanças que ainda não foram para o rádio se perdem. Para guardá-las, responda Não e use Salvar backup.' +
    #13#10#13#10'Continuar assim mesmo?',
    'The changes not yet written to the radio are lost. To keep them, answer No and use Save backup.' + #13#10#13#10 +
    'Continue anyway?'));
end;

function TFormPrincipal.NovoCabo: TCaboBJ;
begin
  FCabo := TCaboBJ.Create;
  FCabo.OnRegistro := Avisos();
  FCabo.OnProgresso := Andamento();
  Result := FCabo;
end;

procedure TFormPrincipal.Inicia(Acao: TAcao; Corpo: TProc<ITransporte>);
begin
  CancelaEdicao;
  FAcao := Acao;
  Barra.Position := 0;
  if Acao = acFirmware then
    DestacaGravacao(True);
  // o remoto abre o transporte ele mesmo, e de novo depois de uma queda; a gravação do firmware abre a serial do jeito
  // dela; os downloads não usam o rádio; e o Verificar sem porta só pergunta ao GitHub
  if (Acao in [acProcurar, acRemoto, acBaixar, acFirmware, acPrograma]) or (Escolhida < 0) then
    FTarefa := TTarefa.Create(nil, Corpo)
  else
    FTarefa := TTarefa.Create(AbreTransporte(), Corpo);
  FTarefa.OnTerminate := Terminou;
  FTarefa.Start;
  Habilita;
end;

procedure TFormPrincipal.BotaoAtualizarClick(Sender: TObject);
begin
  ListaAsPortas;
end;

// O último item da lista procura o rádio pelo Bluetooth LE por 6 s; os achados entram na lista.
procedure TFormPrincipal.ComboPortaChange(Sender: TObject);
begin
  MostraVelocidade(0, False);   // a velocidade era a da porta de antes
  if Escolhida = PROCURA_BLE then
  begin
    Registra(Tr('Procurando rádios pelo Bluetooth (6 s). O BLUETOOTH do rádio (menu SYSTEM) tem que estar ON.',
                'Searching for radios over Bluetooth (6 s). The radio''s BLUETOOTH (SYSTEM menu) must be ON.'));
    FAchados := nil;
    Inicia(acProcurar,
      procedure(T: ITransporte)
      begin
        FAchados := ProcuraRadios(6000);
      end);
    Exit;
  end;
  Habilita;
end;

procedure TFormPrincipal.BotaoLerClick(Sender: TObject);
var
  C: TCaboBJ;
  M: TMemoriaBJ8300;
begin
  if not DescartaMudancas then
    Exit;
  C := NovoCabo;
  C.Total := BlocosDaLeitura;
  C.Feito := 0;
  FLida := TMemoriaBJ8300.Create(FMenu);
  M := FLida;
  Registra(Tr('Lendo o rádio...', 'Reading the radio...'));
  Inicia(acLer,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          M.LeDoRadio(C);
          // v192: o começo dos três SOUND, só para mostrar o que está lá (o som não entra na memória)
          C.Total := C.Total + SONS;
          FCabLidos := LeCabecalhosDosSons(C);
        end);
    end);
end;

procedure TFormPrincipal.BotaoGravarRadioClick(Sender: TObject);
var
  C: TCaboBJ;
  M: TMemoriaBJ8300;
  Pergunta: string;
begin
  // o texto que ainda está na célula vai junto (1.4: ele já acende o botão); o que não serve para tudo
  if not FechaEdicao or not FMemoria.PodeGravar then
    Exit;
  FMemoria.Guarda;
  FMemoria.PreparaGravacao;
  if FMemoria.DoArquivo then
    Pergunta := Format(Tr(
      'Restaurar no rádio, pela %s, o backup aberto?'#13#10#13#10 +
      'Tudo o que nele é diferente do rádio vai por cima: canais, ajustes, bancos, textos, DTMF, VFOs, memórias do ' +
      'rádio e ROGER. A calibração do rádio fica como está.'#13#10#13#10 +
      'O rádio fica mudo enquanto grava, e se os bancos mudarem, é preciso desligar e ligar o rádio depois para ele ' +
      'montá-los.',
      'Restore the opened backup to the radio on %s?'#13#10#13#10 +
      'Everything in it that differs from the radio is written over it: channels, settings, banks, texts, DTMF, ' +
      'VFOs, radio memories and ROGER. The radio''s calibration stays as it is.'#13#10#13#10 +
      'The radio is muted while writing, and if the banks change, the radio must be turned off and on afterwards ' +
      'to build them.'), [Porta])
  else
    Pergunta := Format(Tr(
      'Gravar no rádio pela %s: %d mudanças (blocos de canais, ajustes, bancos e textos)?'#13#10#13#10 +
      'O rádio fica mudo enquanto grava%s.',
      'Write to the radio on %s: %d changes (blocks of channels, settings, banks and texts)?'#13#10#13#10 +
      'The radio is muted while writing%s.'),
      [Porta, Length(FMemoria.Mudancas),
       IfThen(FMemoria.MudouBancos, Tr(', e depois é preciso desligar e ligar o rádio para ele montar os bancos',
                                       ', and afterwards the radio must be turned off and on to build the banks'), '')]);
  if not Confirma(Pergunta) then
  begin
    FMemoria.Desfaz;
    Exit;
  end;
  C := NovoCabo;
  M := FMemoria;
  Registra(Tr('Gravando no rádio...', 'Writing to the radio...'));
  Inicia(acGravar,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          M.GravaNoRadio(C);
        end);
    end);
end;

procedure TFormPrincipal.BotaoDesfazerClick(Sender: TObject);
begin
  CancelaEdicao;
  AvisaCanais('');
  if (FTarefa = nil) and FMemoria.Desfaz then
  begin
    FNotas := FMemoria.Notas(FMelodia);   // as notas do ROGER também voltam (como no UV)
    PreencheGrade;
    PreencheBancos;
    PreencheRadio;
    PreencheAjustes;
    PreencheNotas;
    Mudou;
    Grade.Invalidate;
  end;
end;

procedure TFormPrincipal.BotaoImagemClick(Sender: TObject);
begin
  if DialogoImagem.Execute then
    AbreImagem(DialogoImagem.FileName);
end;

procedure TFormPrincipal.RadioAjusteClick(Sender: TObject);
begin
  if FImagem <> nil then
    MostraLogo(ImagemParaLogo(FImagem, RadioInteira.Checked), LabelLogoInfo.Caption);
end;

procedure TFormPrincipal.BotaoLerLogoClick(Sender: TObject);
var
  C: TCaboBJ;
begin
  C := NovoCabo;
  Inicia(acLerLogo,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          FLogoLido := LeLogo(C);
        end);
    end);
end;

procedure TFormPrincipal.BotaoSalvarLogoClick(Sender: TObject);
var
  B: TBitmap;
  P: TPngImage;
begin
  if not DialogoSalvar.Execute then
    Exit;
  // as 160 colunas, para o logo voltar igual se for gravado de novo
  B := LogoParaBitmap(FLogo, LOGO_LARGURA);
  P := TPngImage.Create;
  try
    P.Assign(B);
    P.SaveToFile(DialogoSalvar.FileName);
  finally
    P.Free;
    B.Free;
  end;
  Registra(Format(Tr('Logo salvo em %s.', 'Logo saved to %s.'), [DialogoSalvar.FileName]));
end;

procedure TFormPrincipal.BotaoGravarLogoClick(Sender: TObject);
var
  C: TCaboBJ;
  L: TBytes;
begin
  if not Confirma(Format(Tr(
       'Gravar este logo no rádio pela %s?'#13#10#13#10 +
       'O logo que está nele hoje é substituído. Para guardar uma cópia, responda Não e use antes Ler do rádio.',
       'Write this logo to the radio on %s?'#13#10#13#10 +
       'The logo it has today is replaced. To keep a copy, answer No and use Read from radio first.'), [Porta])) then
    Exit;
  C := NovoCabo;
  L := FLogo;
  Inicia(acGravarLogo,
    procedure(T: ITransporte)
    begin
      C.Sessao(T,
        procedure
        begin
          GravaLogo(C, L);
        end);
    end);
end;

procedure TFormPrincipal.BotaoAbrirBackupClick(Sender: TObject);
begin
  if not DescartaMudancas then
    Exit;
  if TDirectory.Exists(PastaDosBackups) then
    DialogoBackup.InitialDir := PastaDosBackups;
  if DialogoBackup.Execute then
    AbreBackup(DialogoBackup.FileName);
end;

procedure TFormPrincipal.BotaoSalvarBackupClick(Sender: TObject);
begin
  DialogoSalvarBackup.FileName := 'BJ8300-' + FormatDateTime('yyyymmdd-hhnn', Now) + EXTENSAO;
  if not DialogoSalvarBackup.Execute then
    Exit;
  FMemoria.Salva(DialogoSalvarBackup.FileName);
  Registra(Format(Tr('Backup salvo em %s.', 'Backup saved to %s.'), [DialogoSalvarBackup.FileName]));
end;

procedure TFormPrincipal.BotaoPastaBackupsClick(Sender: TObject);
begin
  TDirectory.CreateDirectory(PastaDosBackups);
  ShellExecute(Handle, 'open', PChar(PastaDosBackups), nil, nil, SW_SHOWNORMAL);
end;

procedure TFormPrincipal.BotaoPastaFirmwareClick(Sender: TObject);
begin
  TDirectory.CreateDirectory(PastaDoFirmware);
  ShellExecute(Handle, 'open', PChar(PastaDoFirmware), nil, nil, SW_SHOWNORMAL);
end;

// Os backups que a leitura guardou sozinha, todos, depois de perguntar; os do UV-17L e os salvos pelo botão ficam.
procedure TFormPrincipal.BotaoLimparBackupsClick(Sender: TObject);
var
  A: TArray<string>;
begin
  A := BackupsAutomaticos(PastaDosBackups, PREFIXO_BACKUP, EXTENSAO);
  if Length(A) = 0 then
    Registra(Tr('Não há backup automático para apagar.', 'There is no automatic backup to delete.'))
  else if Confirma(Format(Tr('Apagar os %d backups automáticos do BJ-8300? Os do UV-17L e os que você salvou pelo ' +
                             'botão ficam.',
                             'Delete the %d automatic BJ-8300 backups? The UV-17L ones and the ones you saved with ' +
                             'the button stay.'), [Length(A)])) then
    Registra(Format(Tr('%d backups automáticos apagados.', '%d automatic backups deleted.'),
                    [MantemOsPrimeiros(A, 0)]));
  MostraGuardados;
end;

// Os firmwares baixados, todos, depois de perguntar: o Tempra Link os baixa de novo quando precisar.
procedure TFormPrincipal.BotaoLimparFirmwareClick(Sender: TObject);
var
  A: TArray<string>;
begin
  A := FirmwaresBaixados(PastaDoFirmware, '', '.anc');
  if Length(A) = 0 then
    Registra(Tr('Não há firmware baixado para apagar.', 'There is no downloaded firmware to delete.'))
  else if Confirma(Format(Tr('Apagar os %d firmwares baixados do BJ-8300? O Tempra Link baixa de novo quando ' +
                             'precisar.',
                             'Delete the %d downloaded BJ-8300 firmware files? Tempra Link downloads them again ' +
                             'when needed.'), [Length(A)])) then
    Registra(Format(Tr('%d firmwares baixados apagados.', '%d downloaded firmware files deleted.'),
                    [MantemOsPrimeiros(A, 0)]));
  MostraGuardados;
end;

// O resumo das duas pastas que o Tempra Link enche sozinho, cada um na página dele.
procedure TFormPrincipal.MostraGuardados;
begin
  LabelAutomaticos.Caption := Format(Tr(
    'Backups automáticos: cada leitura do rádio guarda um, e ficam os %d mais novos. Agora: %s, em %s.',
    'Automatic backups: every read from the radio saves one, and the newest %d are kept. Now: %s, in %s.'),
    [BACKUPS_MANTIDOS, TextoDoResumo(Resume(BackupsAutomaticos(PastaDosBackups, PREFIXO_BACKUP, EXTENSAO))),
     PastaDosBackups]);
  LabelBaixados.Caption := Format(Tr('Firmwares baixados: %s (ficam os %d mais novos)',
                                     'Downloaded firmware: %s (the newest %d are kept)'),
    [TextoDoResumo(Resume(FirmwaresBaixados(PastaDoFirmware, '', '.anc'))), FIRMWARES_MANTIDOS]);
  ArrumaTudo;
end;

{ O controle remoto }

procedure TFormPrincipal.BotaoConectarClick(Sender: TObject);
var
  R: TRemoto;
  Abre: TFunc<ITransporte>;
  Endereco: string;
begin
  if (FTarefa <> nil) and (FAcao = acRemoto) then
  begin
    FRemoto.Parar := True;
    Exit;
  end;
  FRemoto := TRemoto.Create;
  R := FRemoto;
  // 1.1: a tela vem também pelo Bluetooth, como no celular: um retrato por vez (a fila do rádio só leva um, v180) e
  // nenhum com o PTT apertado (menos trabalho no rádio no TX). Até a 1.0 vinha só pelo cabo
  R.PausaTelaNoPtt := Escolhida >= Length(FPortas);
  R.UmRetratoPorVez := Escolhida >= Length(FPortas);
  FRemotoPorCabo := Escolhida < Length(FPortas);
  R.Apaga(not FChaveTela.Ligada);
  Endereco := '';
  if not FRemotoPorCabo then
    Endereco := FRadiosBle[Escolhida - Length(FPortas)].Endereco;
  FPagina.Chat.Liga(R.Mensagens, Endereco);
  R.OnRegistro := Avisos();
  R.OnEstado :=
    procedure(E: TEstadoRadio)
    var
      Apagando, Conversa: Boolean;
      Baud: Cardinal;
      Versao: string;
    begin
      Apagando := R.Apagando;   // aqui, na thread do remoto: na janela o R pode já não existir
      Baud := R.Velocidade;
      Conversa := R.TemMensagens;
      Versao := R.Versao;
      NaJanela(
        procedure
        var
          S: string;
        begin
          FConectado := True;
          FPagina.Chat.Respondeu(Conversa, Versao);
          FEstadoRemoto := E;
          MostraVelocidade(Baud, True);
          // a chave segue o rádio: uma tecla dele acendeu a tela apagada (v165)
          FChaveTela.Ligada := not Apagando;
          if E.TX = 1 then
            S := Tr('Transmitindo', 'Transmitting')
          else if E.RX = 4 then
            S := Format(Tr('Recebendo na %s · %s', 'Receiving on %s · %s'), [E.Letra, TextoSinal(E.Sinal)])
          else if E.RX = 5 then
            S := Tr('Monitor', 'Monitor')
          else
            S := Tr('Em espera', 'Standby');
          LabelRemoto.Caption := S + Format(' · %d,%d V', [E.Tensao div 10, E.Tensao mod 10]);
          if FTela.Empty then
            PaintVisor.Invalidate;
        end);
    end;
  R.OnTela :=
    procedure(Pixels: TBytes; Codigo: Integer)
    var
      Teclado: Integer;
    begin
      Teclado := R.Teclado;   // aqui, na thread do remoto: na janela o R pode já não existir
      NaJanela(
        procedure
        var
          B: TBitmap;
        begin
          if Teclado <> FTecladoAVista then
            MostraTeclado(Teclado);
          if Pixels <> nil then
          begin
            B := LogoParaBitmap(Pixels, TELA_LARGURA, TELA_ALTURA);
            try
              FTela.Assign(B);
            finally
              B.Free;
            end;
          end;
          FAvisoTela := AvisoDaTela(Codigo);
          PaintVisor.Invalidate;
        end);
    end;
  FConectado := False;
  FTela.Assign(nil);
  FAvisoTela := '';
  R.OnQueda :=
    procedure
    begin
      NaJanela(
        procedure
        begin
          LabelRemoto.Caption := Tr('Reconectando...', 'Reconnecting...');
          FAvisoTela := Tr('A ligação com o rádio caiu: reconectando...', 'The link to the radio dropped: reconnecting...');
          PaintVisor.Invalidate;
        end);
    end;
  Abre := AbreRemoto();
  Inicia(acRemoto,
    procedure(T: ITransporte)
    begin
      R.ExecutaReligando(Abre, True);
    end);
  PaintVisor.Invalidate;
end;

// A tela do rádio apagada pelo controle remoto (firmware v164): vale também com ele já conectado. A chave mostra o
// pedido: uma tecla do rádio que acende a tela a volta para Acesa (o OnEstado).
procedure TFormPrincipal.ChaveTelaClick(Sender: TObject);
begin
  if FRemoto <> nil then
    FRemoto.Apaga(not FChaveTela.Ligada);
end;

{ O transporte do controle remoto, que ele abre de novo depois de uma queda: pela serial, a porta escolhida e, se ela
  sumiu (o USB do cabo caiu com o RF do PTT e voltou com outro nome), a única porta do CH340 que houver; pelo Bluetooth,
  o mesmo rádio. }
function TFormPrincipal.AbreRemoto: TFunc<ITransporte>;
var
  K: Integer;
  Nome: string;
  Registra_: TProc<string>;
begin
  K := Escolhida;
  if K >= Length(FPortas) then
    Exit(AbreTransporte());
  Nome := FPortas[K].Nome;
  Registra_ := Avisos();
  Result :=
    function: ITransporte
    var
      P: TPorta;
      Ch340: TArray<string>;
    begin
      try
        Result := TPortaSerial.Create(Nome);
      except
        on EInOutError do
        begin
          Ch340 := nil;
          for P in ListaPortas do
            if P.Ch340 then
              Ch340 := Ch340 + [P.Nome];
          if (Length(Ch340) <> 1) or (Ch340[0] = Nome) then
            raise;
          Nome := Ch340[0];
          Registra_(Format(Tr('O cabo voltou como %s.', 'The cable came back as %s.'), [Nome]));
          Result := TPortaSerial.Create(Nome);
        end;
      end;
    end;
end;

{ As teclas e o PTT ficam apertados no rádio enquanto o botão esquerdo do mouse está apertado neles, como no teclado: o
  longo de 1 s e a repetição das setas saem do próprio rádio. Pelo cabo, o PTT daqui não transmite (28/11): o RF do
  rádio transmitindo com o cabo plugado trava o chip USB dele ("Um dispositivo conectado ao sistema não está
  funcionando", e a ligação só voltou replugando o USB). O aviso vem no apertar, para quem segura o botão ler na hora; a
  tecla se solta antes, porque o soltar do mouse vai para a caixa. }
procedure TFormPrincipal.TeclaDesce(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button <> mbLeft) or (FRemoto = nil) then
    Exit;
  if (Sender = FBotaoPtt) and FRemotoPorCabo then
  begin
    FBotaoPtt.Solta;
    Alerta(Tr(
      'Pelo cabo, o PTT do controle remoto fica desligado.'#13#10#13#10 +
      'Transmitindo com o cabo plugado, o RF do rádio entra no fio e trava o chip USB do cabo: a ligação cai e só ' +
      'volta replugando o USB. E o plugue ocupa o conector do microfone e do alto-falante do rádio, então a voz pode ' +
      'nem ir ao ar.'#13#10#13#10 +
      'Para transmitir pelo controle remoto, conecte pelo Bluetooth.',
      'Over the cable, the remote control''s PTT is turned off.'#13#10#13#10 +
      'Transmitting with the cable plugged in, the radio''s RF gets into the wire and locks up the cable''s USB chip: ' +
      'the link drops and only comes back by replugging the USB. And the plug takes the radio''s microphone and ' +
      'speaker jack, so the voice may not even go on the air.'#13#10#13#10 +
      'To transmit from the remote control, connect over Bluetooth.'));
    Exit;
  end;
  if Sender = FBotaoPtt then
  begin
    FRemoto.Ptt(True);
    FBotaoPtt.Caption := Tr('TRANSMITINDO  ·  solte para parar', 'TRANSMITTING  ·  release to stop');
  end
  else
    FRemoto.Aperta(TControl(Sender).Tag);
  FSegurado.Enabled := True;
end;

procedure TFormPrincipal.TeclaSobe(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
    SoltaTudo;
end;

procedure TFormPrincipal.SoltaTudo;
begin
  FSegurado.Enabled := False;
  FBotaoPtt.Caption := Tr('PTT  ·  segure para transmitir', 'PTT  ·  hold to transmit');
  if FRemoto <> nil then
  begin
    FRemoto.Solta;
    FRemoto.Ptt(False);
  end;
end;

// O soltar que o botão não viu (o mouse solto em outra janela, a janela que perdeu o foco): solta do mesmo jeito. Com a
// tecla segurada pelo teclado do PC, vale ela: o soltar que a janela não viu, ou a janela sem o foco.
procedure TFormPrincipal.ConfereSegurado(Sender: TObject);
begin
  if FTeclaVk <> 0 then
  begin
    if (GetAsyncKeyState(FTeclaVk) and $8000 = 0) or not Application.Active then
      SoltaDoTeclado;
  end
  else if GetAsyncKeyState(VK_LBUTTON) and $8000 = 0 then
    SoltaTudo;
end;

{ O visor: a tela do rádio, na proporção dela e no meio, com o aviso do que falta embaixo. Sem ela (antes de chegar),
  o estado: a letra de quem recebe, o S-meter em 24 segmentos e a tensão; e antes de tudo, o que está
  acontecendo. }
procedure TFormPrincipal.PaintVisorPaint(Sender: TObject);
var
  C: TCanvas;
  W, H, K, X0, Y0, L: Integer;
  Texto: string;
  E: TEstadoRadio;
  Faixa: TRect;
begin
  C := PaintVisor.Canvas;
  C.Brush.Color := COR_NAV;
  C.FillRect(PaintVisor.ClientRect);
  if not FTela.Empty then
  begin
    W := Min(PaintVisor.Width, PaintVisor.Height * TELA_LARGURA div TELA_ALTURA);
    H := W * TELA_ALTURA div TELA_LARGURA;
    C.StretchDraw(System.Types.Rect((PaintVisor.Width - W) div 2, (PaintVisor.Height - H) div 2,
                                    (PaintVisor.Width + W) div 2, (PaintVisor.Height + H) div 2), FTela);
    if FAvisoTela <> '' then
    begin
      C.Font.Height := -MulDiv(13, CurrentPPI, 96);
      C.Font.Style := [];
      Faixa := System.Types.Rect(0, 0, W - MulDiv(24, CurrentPPI, 96), 0);
      DrawText(C.Handle, PChar(FAvisoTela), -1, Faixa, DT_CALCRECT or DT_WORDBREAK or DT_CENTER);
      Faixa.Width := W - MulDiv(24, CurrentPPI, 96);
      OffsetRect(Faixa, (PaintVisor.Width - Faixa.Width) div 2,
                 (PaintVisor.Height + H) div 2 - Faixa.Height - MulDiv(12, CurrentPPI, 96));
      C.Brush.Color := COR_NAV;
      C.FillRect(System.Types.Rect(Faixa.Left - MulDiv(8, CurrentPPI, 96), Faixa.Top - MulDiv(6, CurrentPPI, 96),
                                   Faixa.Right + MulDiv(8, CurrentPPI, 96), Faixa.Bottom + MulDiv(6, CurrentPPI, 96)));
      C.Brush.Style := bsClear;
      C.Font.Color := COR_AMBAR;
      DrawText(C.Handle, PChar(FAvisoTela), -1, Faixa, DT_WORDBREAK or DT_CENTER);
    end;
    Exit;
  end;
  C.Brush.Style := bsClear;
  E := FEstadoRemoto;
  if (FTarefa <> nil) and (FAcao = acRemoto) and E.Valido then
  begin
    // a letra grande, o medidor embaixo dela e o estado
    C.Font.Height := -MulDiv(96, CurrentPPI, 96);
    C.Font.Style := [fsBold];
    C.Font.Color := IfThen(E.TX = 1, COR_AMBAR, IfThen(E.RX = 4, COR_VERDE, COR_TEXTO_FRACO));
    Texto := IfThen(E.TX = 1, 'TX', E.Letra);
    C.TextOut((PaintVisor.Width - C.TextWidth(Texto)) div 2, MulDiv(24, CurrentPPI, 96), Texto);
    C.Font.Style := [];
    L := MulDiv(12, CurrentPPI, 96);
    X0 := (PaintVisor.Width - 24 * L) div 2;
    Y0 := MulDiv(200, CurrentPPI, 96);
    for K := 0 to 23 do
    begin
      if (E.Sinal > K) and (E.RX = 4) or (E.TX = 1) and (E.Sinal > K) then
        C.Brush.Color := IfThen(K < 18, COR_VERDE, COR_AMBAR)
      else
        C.Brush.Color := COR_FUNDO;
      C.FillRect(System.Types.Rect(X0 + K * L, Y0, X0 + K * L + L - 2, Y0 + MulDiv(28, CurrentPPI, 96)));
    end;
    C.Brush.Style := bsClear;
    C.Font.Height := -MulDiv(16, CurrentPPI, 96);
    C.Font.Color := COR_TEXTO;
    Texto := LabelRemoto.Caption;
    C.TextOut((PaintVisor.Width - C.TextWidth(Texto)) div 2, Y0 + MulDiv(44, CurrentPPI, 96), Texto);
    Exit;
  end;
  if (FTarefa = nil) or (FAcao <> acRemoto) then
    Texto := Tr('Clique em Conectar para ligar o controle remoto.', 'Click Connect to start the remote control.')
  else if FConectado then
    Texto := Tr('Esperando a tela do rádio...', 'Waiting for the radio screen...')
  else
    Texto := Tr('Conectando...', 'Connecting...');
  C.Font.Height := -MulDiv(14, CurrentPPI, 96);
  C.Font.Color := COR_TEXTO_FRACO;
  C.TextOut((PaintVisor.Width - C.TextWidth(Texto)) div 2, (PaintVisor.Height - C.TextHeight(Texto)) div 2, Texto);
end;

procedure TFormPrincipal.BotaoCancelarClick(Sender: TObject);
begin
  if FCabo <> nil then
    FCabo.Cancelar := True;
  if FGravador <> nil then
    FGravador.Cancelar := True;
  if FRemoto <> nil then
    FRemoto.Parar := True;
end;

{ O firmware }

procedure TFormPrincipal.AbreFirmware(const Caminho: string);
var
  Erro: string;
  Dados: TBytes;
begin
  EditArquivo.Text := Caminho;
  FAnc := Default(TAnc);
  Dados := nil;
  try
    // o que não tem o tamanho do .anc nem se lê
    if not TamanhoAncValido(TFile.GetSize(Caminho)) then
      Erro := Format(Tr('Não é um firmware do BJ-8300: o arquivo tem %d bytes, e o .anc do BJ-8300 tem %d, ou mais, ' +
                        'em passos de %d até %d.', 'Not a BJ-8300 firmware: the file has %d bytes, and the BJ-8300 .anc has %d, ' +
                        'or more, in steps of %d up to %d.'),
                     [TFile.GetSize(Caminho), TAMANHO_ANC, PASSO_ANC, TAMANHO_ANC + SETORES_TEMPRA * PASSO_ANC])
    else
    begin
      Dados := TFile.ReadAllBytes(Caminho);
      Erro := ConfereAnc(Dados, FAnc);
    end;
  except
    on E: Exception do
      Erro := Format(Tr('Não deu para ler o arquivo: %s', 'Could not read the file: %s'), [E.Message]);
  end;
  if Erro = '' then
  begin
    LabelInfo.Font.Color := COR_TEXTO;
    LabelInfo.Caption := Format(Tr('Firmware %0:s do %1:s%2:s, conferido: o tamanho, a camada KDH, os CRCs e a marca do ' +
                                   'hardware batem.',
                                   '%1:s firmware %0:s%2:s, checked: the size, the KDH layer, the CRCs and the hardware ' +
                                   'tag match.'),
                                [FAnc.Versao, FAnc.Radio, IfThen(FAnc.Fabrica, Tr(' (o de fábrica)', ' (the factory one)'),
                                 IfThen(FAIXA.Contem(FAnc.Versao), '', Tr(', com que este Tempra Link não trabalha',
                                                                          ', which this Tempra Link does not work with')))]) +
                         #13#10'SHA-256: ' + Sha256De(Dados);
  end
  else
  begin
    FAnc := Default(TAnc);
    LabelInfo.Font.Color := COR_VERMELHO;
    LabelInfo.Caption := Erro;
  end;
  ArrumaTudo;
  Habilita;
end;

// Grava o arquivo conferido (FAnc) pela porta do cabo, com o rádio no modo UPDATE.
procedure TFormPrincipal.GravaFirmware;
var
  Nome, Aviso: string;
  A: TAnc;
  G: TGravadorBJ;
  Progresso_: TProc<Integer, Integer>;
begin
  if (FAnc.Claro = nil) or (FTarefa <> nil) then
    Exit;
  if (Escolhida < 0) or (Escolhida >= Length(FPortas)) then
  begin
    Avisa(Tr('Escolha no alto a porta do cabo: o firmware só se grava pelo cabo.',
             'Choose the cable port at the top: firmware only flashes over the cable.'));
    Exit;
  end;
  Aviso := '';
  if FAnc.Fabrica then
    Aviso := #13#10#13#10 + Format(Tr('É o firmware de fábrica do %s: grave-o só nesse rádio. Com ele, o Tempra Link ' +
                                      'deixa de falar com o rádio, até gravar de novo o TEMPRA.',
                                      'This is the factory firmware of the %s: flash it only to that radio. With it, ' +
                                      'Tempra Link no longer talks to the radio, until TEMPRA is flashed again.'),
                                   [FAnc.Radio])
  else if not FAIXA.Contem(FAnc.Versao) then
    Aviso := #13#10#13#10 + Format(Tr('Este Tempra Link não trabalha com a %s: com ela no rádio, ele não lê nem grava os ' +
                                      'canais e os ajustes.',
                                      'This Tempra Link does not work with %s: with it on the radio, it does not read ' +
                                      'or write the channels and settings.'), [FAnc.Versao]);
  if not Confirma(Format(Tr(
       'Gravar o firmware %s no rádio pela %s?'#13#10#13#10 +
       'Antes de clicar em Sim, desligue o rádio e ligue-o segurando o PTT2 e o atalho, até aparecer UPDATE na tela. ' +
       'Depois, não desligue o rádio nem tire o cabo até o registro dizer que terminou.',
       'Flash firmware %s to the radio on %s?'#13#10#13#10 +
       'Before clicking Yes, turn the radio off and turn it on holding PTT2 and the shortcut key, until UPDATE shows ' +
       'on screen. Then do not turn the radio off or pull the cable until the log says it finished.'),
       [FAnc.Versao, Porta]) + Aviso) then
    Exit;
  Nome := FPortas[Escolhida].Nome;
  A := FAnc;
  FGravador := TGravadorBJ.Create;
  FGravador.OnRegistro := Avisos();
  Progresso_ := Andamento();
  FGravador.OnProgresso :=
    procedure(Porcento: Integer)
    begin
      Progresso_(Porcento, 100);
    end;
  G := FGravador;
  Registra(Format(Tr('Firmware %s, %s.', 'Firmware %s, %s.'), [A.Versao, EditArquivo.Text]));
  Inicia(acFirmware,
    procedure(T: ITransporte)
    var
      P: IPortaGravacao;
    begin
      P := TPortaGravacao.Create(Nome);
      G.Grava(P, A);
    end);
end;

// Baixa um firmware para a PastaDoFirmware, conferido pelo tamanho e pelo SHA-256; no fim (Terminou) ele abre e vai
// para a gravação. O que já está lá e confere não se baixa de novo.
procedure TFormPrincipal.BaixaFirmware(const Url, Sha256: string; Tamanho: Int64; const Nome: string);
var
  Endereco, Sha, Destino: string;
begin
  Endereco := Url;
  Sha := Sha256;
  Destino := TPath.Combine(PastaDoFirmware, Nome);
  FBaixado := Destino;
  Registra(Format(Tr('Baixando %s...', 'Downloading %s...'), [Nome]));
  Inicia(acBaixar,
    procedure(T: ITransporte)
    var
      Dados: TBytes;
      Erro: string;
    begin
      if (Sha <> '') and TFile.Exists(Destino) and SameText(Sha256De(TFile.ReadAllBytes(Destino)), Sha) then
      begin
        TFile.SetLastWriteTime(Destino, Now);   // o reusado conta como o mais novo na limpeza
        Exit;
      end;
      Erro := Atualizacao.Baixa(Endereco, Tamanho, Sha, Dados);
      if Erro <> '' then
        raise EFalha.Create(Erro);
      TDirectory.CreateDirectory(ExtractFilePath(Destino));
      TFile.WriteAllBytes(Destino, Dados);
    end);
end;

// Pergunta ao GitHub, em segundo plano, os releases (o firmware e o Tempra Link); a resposta volta para a janela.
procedure TFormPrincipal.ProcuraRelease;
begin
  TThread.CreateAnonymousThread(
    procedure
    var
      P: TProcura;
      Erro: string;
      Volta: TThreadProcedure;
    begin
      Erro := ProcuraReleases(REPOSITORIO, FAIXA, PREFIXO_FIRMWARE, '.anc', PREFIXO_PROGRAMA, P);
      // direto na fila, sem passar pela janela, que pode já ter fechado
      Volta :=
        procedure
        begin
          if JanelaViva then
            MostraRelease(P, Erro);
        end;
      TThread.Queue(nil, Volta);
    end).Start;
end;

procedure TFormPrincipal.MostraRelease(const P: TProcura; const Erro: string);
begin
  FRelease := P.Firmware;
  FMaisNovo := P.MaisNovo;
  FPrograma := P.Programa;
  FErroRelease := Erro;
  FProcurou := True;
  if Erro <> '' then
    Registra('GitHub: ' + Erro)
  else if FRelease.Url <> '' then
    Registra(Format(Tr('O firmware mais novo do GitHub com que este Tempra Link trabalha é a V%s.',
                       'The newest firmware on GitHub this Tempra Link works with is V%s.'), [FRelease.Versao]))
  else
    Registra(SemFirmware);
  MostraVersoes;
  MostraFaixas;   // 1.1: o Tempra Link novo numa faixa no alto, que pergunta no clique (era uma pergunta ao abrir)
  Habilita;
end;

// O firmware que o rádio mostrou na última conversa (o de fábrica, um TEMPRA de antes da v170, que não diz a versão,
// ou o TEMPRA e a versão dele), e se este Tempra Link trabalha com ele.
procedure TFormPrincipal.AnotaRadio(Firmware: TFirmwareNoRadio; const Versao: string);
begin
  if Firmware = fnNenhum then
    Exit;
  FFirmwareRadio := Firmware;
  FVersaoRadio := Versao;
  if Firmware = fnFabrica then
    FNoRadio := Tr('o firmware de fábrica', 'the factory firmware')
  else if Versao = '' then
    FNoRadio := Tr('um TEMPRA antigo, que não diz a versão', 'an old TEMPRA that does not report its version')
  else
    FNoRadio := 'TEMPRA ' + Versao;
  FNoRadio := FNoRadio + IfThen((Firmware = fnTempra) and FAIXA.Contem(Versao),
                                Tr(', com que este Tempra Link trabalha', ', which this Tempra Link works with'),
                                Tr(', com que este Tempra Link não trabalha', ', which this Tempra Link does not work with'));
  MostraVersoes;
  MostraFaixas;
end;

// 1.7: o texto de uma versão nova em âmbar e negrito, que chama a atenção; sem ela, o de sempre.
procedure Destaca(L: TLabel; Novo: Boolean);
begin
  L.Font.Color := IfThen(Novo, COR_AMBAR, COR_TEXTO);
  if Novo then
    L.Font.Style := [fsBold]
  else
    L.Font.Style := [];
end;

procedure TFormPrincipal.MostraVersoes;
var
  S: string;
  Novo: Boolean;
begin
  if FNoRadio = '' then
    S := Tr('No rádio: ainda não visto. Com ele ligado normalmente, clique em Verificar.',
            'On the radio: not seen yet. With it turned on normally, click Check.')
  else
    S := Tr('No rádio: ', 'On the radio: ') + FNoRadio + '.';
  if FRelease.Url <> '' then
    S := S + #13#10 + Format(Tr('No GitHub: a V%s, com que ele trabalha.', 'On GitHub: V%s, which it works with.'),
                             [FRelease.Versao])
  else if FErroRelease <> '' then
    S := S + #13#10 + Tr('No GitHub: ', 'On GitHub: ') + FErroRelease
  else if FProcurou then
    S := S + #13#10 + SemFirmware
  else
    S := S + #13#10 + Tr('No GitHub: procurando...', 'On GitHub: looking...');
  if (FRelease.Url <> '') and (FMaisNovo.Url <> '') and (ComparaVersoes(FMaisNovo.Versao, FAIXA.Maxima) > 0) then
    S := S + ' ' + Format(Tr('A V%s, mais nova, pede um Tempra Link mais novo.', 'V%s, newer, needs a newer Tempra Link.'),
                          [FMaisNovo.Versao]);
  LabelVersoes.Caption := S;
  Destaca(LabelVersoes, FirmwareNovo);
  if FRelease.Url <> '' then
    BotaoBaixar.Caption := Format(Tr('Baixar e gravar a V%s', 'Download and flash V%s'), [FRelease.Versao])
  else
    BotaoBaixar.Caption := Tr('Baixar e gravar', 'Download and flash');
  // o próprio Tempra Link
  Novo := ProgramaNovo;
  S := Format(Tr('Este Tempra Link: %s.', 'This Tempra Link: %s.'), [VERSAO_TEMPRA_LINK]);
  if Novo then
    S := S + ' ' + Format(Tr('No GitHub há a %s.', 'GitHub has %s.'), [FPrograma.Versao])
  else if FPrograma.Url <> '' then
    S := S + ' ' + Tr('É o mais novo do GitHub.', 'It is the newest on GitHub.');
  LabelPrograma.Caption := S;
  Destaca(LabelPrograma, Novo);
  ListaNav.Invalidate;   // 1.7: a aba Firmware em âmbar com versão nova
  if Novo then
    BotaoPrograma.Caption := Format(Tr('Atualizar o Tempra Link para a %s', 'Update Tempra Link to %s'), [FPrograma.Versao])
  else
    BotaoPrograma.Caption := Tr('Atualizar o Tempra Link', 'Update Tempra Link');
  ArrumaTudo;
end;

// O rádio está com um firmware com que este Tempra Link não trabalha: oferece o certo. Para o mais novo que ele, o
// Tempra Link novo; para os outros (o de fábrica, o que não diz a versão, o antigo), o firmware do GitHub.
procedure TFormPrincipal.OfereceFirmware(Motivo: TIncompativel; const Msg: string);
begin
  if Motivo = inNova then
  begin
    if (FPrograma.Url <> '') and (ComparaVersoes(FPrograma.Versao, VERSAO_TEMPRA_LINK) > 0) then
    begin
      if Confirma(Msg + #13#10#13#10 + Format(Tr('Atualizar o Tempra Link para a %s agora?',
                                                 'Update Tempra Link to %s now?'), [FPrograma.Versao])) then
        AtualizaPrograma;
    end
    else
      Alerta(Msg + #13#10#13#10 + Tr('Baixe o Tempra Link mais novo na página de releases do projeto, no GitHub.',
                                     'Download the newest Tempra Link on the project''s releases page, on GitHub.'));
    Exit;
  end;
  Mostra(CARTAO_FIRMWARE);
  if FRelease.Url <> '' then
  begin
    if Confirma(Msg + #13#10#13#10 + Format(Tr('Baixar do GitHub a V%s, com que ele trabalha, e gravá-la agora?',
                                               'Download V%s, which it works with, from GitHub and flash it now?'),
                                           [FRelease.Versao])) then
      BotaoBaixarClick(nil);
  end
  else if FErroRelease <> '' then
    Alerta(Msg + #13#10#13#10 + Tr('Não deu para procurar no GitHub o firmware com que ele trabalha. ',
                                   'Could not look on GitHub for the firmware it works with. ') + FErroRelease +
           #13#10#13#10 + Tr('Clique em Verificar para tentar de novo, ou escolha o arquivo nesta página.',
                             'Click Check to try again, or choose the file on this page.'))
  else if FProcurou then
    Alerta(Msg + #13#10#13#10 + SemFirmware + ' ' + Tr('Escolha o arquivo .anc nesta página.',
                                                       'Choose the .anc file on this page.'))
  else
    Alerta(Msg + #13#10#13#10 + Tr('Clique em Verificar para procurar no GitHub o firmware com que ele trabalha.',
                                   'Click Check to look on GitHub for the firmware it works with.'));
end;

// Por que o GitHub não oferece firmware a este Tempra Link: não tem nenhum, só tem mais novos que ele, ou ainda não tem
// o da FAIXA.
function TFormPrincipal.SemFirmware: string;
var
  Versoes: string;
begin
  if FMaisNovo.Url = '' then
    Exit(Tr('O GitHub ainda não tem nenhum firmware do projeto.', 'GitHub has no firmware of the project yet.'));
  if ComparaVersoes(FMaisNovo.Versao, FAIXA.Maxima) > 0 then
    Exit(Format(Tr('O GitHub só tem firmware mais novo que este Tempra Link: a V%s pede um Tempra Link mais novo.',
                   'GitHub only has firmware newer than this Tempra Link: V%s needs a newer Tempra Link.'),
                [FMaisNovo.Versao]));
  if SameText(FAIXA.Minima, FAIXA.Maxima) then
    Versoes := FAIXA.Maxima
  else
    Versoes := Format(Tr('%s a %s', '%s to %s'), [FAIXA.Minima, FAIXA.Maxima]);
  Result := Format(Tr('O GitHub ainda não tem o firmware com que este Tempra Link trabalha (%s): o mais novo de lá é a ' +
                      'V%s.',
                      'GitHub does not have the firmware this Tempra Link works with yet (%s): the newest there is V%s.'),
                   [Versoes, FMaisNovo.Versao]);
end;

// Uma faixa no alto da página (1.1), acima do topo: o texto, o botão da ação e o x que a esconde até a janela fechar.
// Cada uma nasce escondida e acima das que já existem; o MostraFaixas diz quais aparecem.
function TFormPrincipal.NovaFaixa(Cor, CorTexto: TColor; out Texto: TLabel; const Acao: string;
  AoClicar: TNotifyEvent): TPanel;
var
  B: TButton;
  M: Integer;
begin
  M := MulDiv(8, CurrentPPI, 96);
  Result := TPanel.Create(Self);
  Result.Visible := False;
  Result.Parent := PainelConteudo;
  Result.Align := alTop;
  Result.Top := 0;
  Result.Height := MulDiv(48, CurrentPPI, 96);
  Result.BevelOuter := bvNone;
  Result.ParentBackground := False;
  Result.StyleElements := Result.StyleElements - [seClient];
  Result.Color := Cor;
  // os dois alinhados à direita, na ordem da borda direita de cada um (o Left antes do Align): o x na ponta
  B := TButton.Create(Self);           // a ação, à esquerda do x
  B.Parent := Result;
  B.Left := 2000;
  B.Align := alRight;
  B.AlignWithMargins := True;
  B.Margins.SetBounds(M, M, M, M);
  B.Width := MulDiv(150, CurrentPPI, 96);
  B.Caption := Acao;
  B.OnClick := AoClicar;
  B := TButton.Create(Self);           // o x, na ponta
  B.Parent := Result;
  B.Left := 3000;
  B.Align := alRight;
  B.AlignWithMargins := True;
  B.Margins.SetBounds(0, M, M * 2, M);
  B.Width := MulDiv(32, CurrentPPI, 96);
  B.Caption := '×';
  B.Hint := Tr('Esconder', 'Hide');
  B.ShowHint := True;
  B.OnClick := FechaFaixa;
  Texto := TLabel.Create(Self);
  Texto.Parent := Result;
  Texto.Align := alClient;
  Texto.AlignWithMargins := True;
  Texto.Margins.SetBounds(MulDiv(24, CurrentPPI, 96), 0, M, 0);
  Texto.Layout := tlCenter;
  Texto.WordWrap := True;
  Texto.StyleElements := Texto.StyleElements - [seFont];
  Texto.Font.Color := CorTexto;
  Texto.Font.Style := [fsBold];
end;

// o arquivo que guarda o "Não mostrar mais" da faixa da velocidade
function SemAvisoVelocidade: string;
begin
  Result := TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'TempraLink\sem-aviso-cable-speed');
end;

// Quais faixas aparecem (1.1), pelo que o GitHub e a última conversa com o rádio disseram:
//  - o Tempra Link novo do GitHub;
//  - o firmware novo: o rádio com um TEMPRA mais velho que o mais novo do GitHub com que este Tempra Link trabalha;
//  - a velocidade: desde a V4.3T o rádio parte a 57600 e fica na do SYSTEM > CABLE SPEED, e o cabo conversou abaixo da
//    mais alta. A faixa explica como subir e, se o PC parar de achar o rádio, voltar à última que funcionou.
// Há um Tempra Link mais novo no GitHub.
function TFormPrincipal.ProgramaNovo: Boolean;
begin
  Result := (FPrograma.Url <> '') and (ComparaVersoes(FPrograma.Versao, VERSAO_TEMPRA_LINK) > 0);
end;

// O rádio está com um TEMPRA mais velho que o mais novo do GitHub com que este Tempra Link trabalha.
function TFormPrincipal.FirmwareNovo: Boolean;
begin
  Result := (FFirmwareRadio = fnTempra) and (FVersaoRadio <> '') and (FRelease.Url <> '') and
            (ComparaVersoes(FRelease.Versao, FVersaoRadio) > 0);
end;

procedure TFormPrincipal.MostraFaixas;
var
  Mais: string;
  Programa, Firmware, Velocidade: Boolean;
begin
  Programa := not FFechouPrograma and ProgramaNovo;
  Firmware := not FFechouFirmware and FirmwareNovo;
  Velocidade := not FFechouVelocidade and (FFirmwareRadio = fnTempra) and
                (ComparaVersoes(FVersaoRadio, VERSAO_CABLE_SPEED) >= 0) and (FVelocidadeRadio > 0) and
                (FVelocidadeRadio < BAUD_CABO) and not FileExists(SemAvisoVelocidade);
  if Programa then
    FTextoPrograma.Caption := Format(Tr('Há um Tempra Link novo: a versão %s (esta é a %s).',
                                        'There is a new Tempra Link: version %s (this one is %s).'),
                                     [FPrograma.Versao, VERSAO_TEMPRA_LINK]);
  if Firmware then
    FTextoFirmware.Caption := Format(Tr('Há um firmware novo para o rádio: a V%s (ele está com a %s).',
                                        'There is a new firmware for the radio: V%s (it has %s).'),
                                     [FRelease.Versao, FVersaoRadio]);
  if Velocidade then
  begin
    if FVelocidadeRadio < BAUD_CABO_V157 then
      Mais := Tr('115200 ou 460800', '115200 or 460800')
    else
      Mais := '460800';
    FTextoVelocidade.Caption := Format(Tr(
      'O cabo conversou com o rádio a %d. Para ir mais rápido, mude no rádio SYSTEM > CABLE SPEED para %s e conecte ' +
      'de novo. Se o Tempra Link deixar de achar o rádio, volte o CABLE SPEED para a última velocidade que funcionou: ' +
      'é a mais rápida que o seu cabo aguenta.',
      'The cable talked to the radio at %d. To go faster, set SYSTEM > CABLE SPEED on the radio to %s and connect ' +
      'again. If Tempra Link stops finding the radio, set CABLE SPEED back to the last speed that worked: it is the ' +
      'fastest your cable can handle.'), [FVelocidadeRadio, Mais]);
  end;
  // todas escondidas, e as que valem aparecem de baixo para cima no alto (Top 0, a que aparece ganha o empate com o
  // topo da página): a do Tempra Link em cima, a do firmware, a da velocidade, e o topo da página embaixo delas
  FFaixaPrograma.Visible := False;
  FFaixaFirmware.Visible := False;
  FFaixaVelocidade.Visible := False;
  FFaixaCanais.Visible := False;
  if FTextoCanais.Caption <> '' then
  begin
    FFaixaCanais.Top := 0;
    FFaixaCanais.Visible := True;
  end;
  if Velocidade then
  begin
    FFaixaVelocidade.Top := 0;
    FFaixaVelocidade.Visible := True;
  end;
  if Firmware then
  begin
    FFaixaFirmware.Top := 0;
    FFaixaFirmware.Visible := True;
  end;
  if Programa then
  begin
    FFaixaPrograma.Top := 0;
    FFaixaPrograma.Visible := True;
  end;
  ArrumaFaixas;
end;

// as faixas que aparecem, cada uma da altura do texto (o da velocidade tem três linhas a 100%), no mínimo a do projeto
procedure TFormPrincipal.ArrumaFaixas;
const
  ALTURAS: array[0..3] of Integer = (48, 64, 48, 48);
var
  I: Integer;
  Faixas: TArray<TPanel>;
  Textos: TArray<TLabel>;
begin
  if not FArrumado then
    Exit;
  Faixas := [FFaixaCanais, FFaixaVelocidade, FFaixaFirmware, FFaixaPrograma];
  Textos := [FTextoCanais, FTextoVelocidade, FTextoFirmware, FTextoPrograma];
  for I := 0 to High(Faixas) do
    if Faixas[I].Visible then
      Faixas[I].Height := Max(Escala(Self, ALTURAS[I]),
                              TamanhoDoTexto(Textos[I].Font, Textos[I].Caption, Textos[I].Width).cy + Escala(Self, 16));
end;

procedure TFormPrincipal.FaixaProgramaClick(Sender: TObject);
begin
  if Confirma(Format(Tr('Atualizar o Tempra Link para a %s (esta é a %s)?'#13#10#13#10 +
                        'Ele baixa a nova, confere, põe no lugar desta e abre de novo.',
                        'Update Tempra Link to %s (this one is %s)?'#13#10#13#10 +
                        'It downloads the new one, checks it, puts it in place of this one and opens again.'),
                     [FPrograma.Versao, VERSAO_TEMPRA_LINK])) then
    AtualizaPrograma;
end;

procedure TFormPrincipal.FaixaFirmwareClick(Sender: TObject);
begin
  Mostra(CARTAO_FIRMWARE);
end;

procedure TFormPrincipal.FaixaVelocidadeClick(Sender: TObject);
begin
  try
    TDirectory.CreateDirectory(ExtractFilePath(SemAvisoVelocidade));
    TFile.WriteAllText(SemAvisoVelocidade, '');
  except
    // sem gravar, a faixa só some até a janela fechar
  end;
  FFechouVelocidade := True;
  MostraFaixas;
end;

procedure TFormPrincipal.FechaFaixa(Sender: TObject);
var
  F: TControl;
begin
  F := TControl(Sender).Parent;
  FFechouPrograma := FFechouPrograma or (F = FFaixaPrograma);
  FFechouFirmware := FFechouFirmware or (F = FFaixaFirmware);
  FFechouVelocidade := FFechouVelocidade or (F = FFaixaVelocidade);
  if F = FFaixaCanais then
    FTextoCanais.Caption := '';
  MostraFaixas;
end;

// O aviso do que mudou de número, numa faixa no alto (e não numa caixa); vazio, ela some.
procedure TFormPrincipal.AvisaCanais(const Msg: string);
begin
  if (FTextoCanais = nil) or (FTextoCanais.Caption = Msg) then
    Exit;
  FTextoCanais.Caption := Msg;
  MostraFaixas;
end;

procedure TFormPrincipal.FaixaCanaisClick(Sender: TObject);
begin
  BotaoDesfazerClick(nil);
end;

// Baixa o Tempra Link mais novo, conferido pelo tamanho e pelo SHA-256 do GitHub, e o põe no lugar deste; no fim
// (Terminou), abre o novo e fecha este.
procedure TFormPrincipal.AtualizaPrograma;
var
  P: TRelease;
begin
  if (FTarefa <> nil) or (FPrograma.Url = '') or not DescartaMudancas then
    Exit;
  P := FPrograma;
  Registra(Format(Tr('Baixando o Tempra Link %s...', 'Downloading Tempra Link %s...'), [P.Versao]));
  Inicia(acPrograma,
    procedure(T: ITransporte)
    var
      Dados: TBytes;
      Erro: string;
    begin
      Erro := Atualizacao.Baixa(P.Url, P.Tamanho, P.Sha256, Dados);
      if Erro = '' then
        Erro := TrocaPrograma(ParamStr(0), Dados);
      if Erro <> '' then
        raise EFalha.Create(Erro);
    end);
end;

procedure TFormPrincipal.BotaoProgramaClick(Sender: TObject);
begin
  AtualizaPrograma;
end;

procedure TFormPrincipal.BotaoEscolherClick(Sender: TObject);
begin
  if EditArquivo.Text <> '' then
    DialogoFirmware.InitialDir := ExtractFilePath(EditArquivo.Text);
  if DialogoFirmware.Execute then
    AbreFirmware(DialogoFirmware.FileName);
end;

procedure TFormPrincipal.BotaoGravarClick(Sender: TObject);
begin
  GravaFirmware;
end;

// Pergunta ao GitHub de novo e, com a porta escolhida, conversa com o rádio para ver o firmware dele: o que não serve
// a este Tempra Link termina em fIncompativel, e o Terminou oferece o certo (o GitHub já respondeu antes).
procedure TFormPrincipal.BotaoVerificarClick(Sender: TObject);
var
  C: TCaboBJ;
begin
  FErroRelease := '';
  FProcurou := False;
  FRelease := Default(TRelease);
  MostraVersoes;
  C := nil;
  if Escolhida >= 0 then
  begin
    C := NovoCabo;
    Registra(Tr('Vendo o firmware do rádio...', 'Checking the radio''s firmware...'));
  end;
  Inicia(acVerificar,
    procedure(T: ITransporte)
    var
      P: TProcura;
      Erro: string;
    begin
      Erro := ProcuraReleases(REPOSITORIO, FAIXA, PREFIXO_FIRMWARE, '.anc', PREFIXO_PROGRAMA, P);
      NaJanela(
        procedure
        begin
          MostraRelease(P, Erro);
        end);
      if C <> nil then
        try
          C.Sessao(T, procedure begin end);
        except
          on ESemRadio do ;   // o Terminou diz que ele não respondeu
        end;
    end);
end;

procedure TFormPrincipal.BotaoBaixarClick(Sender: TObject);
begin
  if FRelease.Url <> '' then
    BaixaFirmware(FRelease.Url, FRelease.Sha256, FRelease.Tamanho, FRelease.Arquivo);
end;

// De qual rádio é o de fábrica: a escolha se abre embaixo do botão.
procedure TFormPrincipal.BotaoFabricaClick(Sender: TObject);
var
  P: TPoint;
begin
  P := BotaoFabrica.ClientToScreen(Point(0, BotaoFabrica.Height));
  MenuFabrica.Popup(P.X, P.Y);
end;

// O de fábrica: o do repositório ao lado do programa, se for ele mesmo (o SHA-256); senão, baixado do GitHub.
procedure TFormPrincipal.ItemFabricaClick(Sender: TObject);
var
  F: TFabrica;
  Local: string;
begin
  F := FABRICAS[(Sender as TMenuItem).MenuIndex];
  Local := ExtractFilePath(ParamStr(0)) + 'firmware\original\' + F.Arquivo;
  if TFile.Exists(Local) and SameText(Sha256De(TFile.ReadAllBytes(Local)), F.Sha256) then
  begin
    AbreFirmware(Local);
    if FAnc.Fabrica then
      GravaFirmware;
  end
  else
    BaixaFirmware(URL_FABRICA + F.Arquivo, F.Sha256, F.Tamanho, F.Arquivo);
end;

procedure TFormPrincipal.Terminou(Sender: TObject);
var
  T: TTarefa;
  Arq, Pasta: string;
  Gravar, Abrir: Boolean;
begin
  T := Sender as TTarefa;
  if FDestaque then
    DestacaGravacao(False);
  Gravar := False;
  Abrir := False;
  case FAcao of
    acLer:
      if T.Fim = fOk then
      begin
        FMemoria.Free;
        FMemoria := FLida;
        FLida := nil;
        FOrigem := Tr('lido do rádio', 'read from the radio');
        FCabecalhosSom := FCabLidos;
        FNovo := 0;
        // o backup automático: o que estava no rádio, antes de qualquer mudança
        try
          TDirectory.CreateDirectory(PastaDosBackups);
          Arq := TPath.Combine(PastaDosBackups, 'BJ8300-' + FormatDateTime('yyyymmdd-hhnnss', FMemoria.Lida) + EXTENSAO);
          FMemoria.Salva(Arq);
          MantemOsPrimeiros(BackupsAutomaticos(PastaDosBackups, PREFIXO_BACKUP, EXTENSAO), BACKUPS_MANTIDOS);
          Registra(Format(Tr('Rádio lido: %d canais salvos. Backup em %s.', 'Radio read: %d channels saved. Backup in %s.'),
                          [FMemoria.Salvos, Arq]));
        except
          on E: Exception do
            Registra(Format(Tr('Rádio lido, mas o backup não foi salvo: %s', 'Radio read, but the backup was not saved: %s'),
                            [E.Message]));
        end;
        MostraMemoria;
        if ListaNav.ItemIndex in [CARTAO_LOGO, CARTAO_CONTROLE, CARTAO_MENSAGENS, CARTAO_FIRMWARE, CARTAO_BACKUP,
                                  CARTAO_REGISTRO] then
          Mostra(CARTAO_CANAIS);
      end
      else
      begin
        FreeAndNil(FLida);
        Registra(T.Mensagem);
      end;
    acGravar:
      if T.Fim = fOk then
      begin
        FMemoria.Gravou;
        FOrigem := Tr('gravado no rádio', 'written to the radio');
        MostraMemoria;
        Registra(IfThen(FMemoria.GravouBancos, Tr('Gravado e conferido. Desligue e ligue o rádio: ele monta os bancos ' +
                                                  'na partida.',
                                                  'Written and checked. Turn the radio off and on: it builds the banks ' +
                                                  'at power-up.'),
                        Tr('Gravado e conferido.', 'Written and checked.')));
      end
      else if T.Fim = fIncompativel then
        Registra(T.Mensagem)
      // o conflito de um backup aberto é só o do VFO C, e se resolve gravando de novo, sem ler o rádio
      else if T.Fim = fConflito then
        Registra(T.Mensagem + IfThen(FMemoria.DoArquivo, '', ' ' + Tr('Para não perder as mudanças, use antes Salvar ' +
                                                                      'backup.',
                                                                      'To keep the changes, use Save backup first.')))
      else
        Registra(T.Mensagem + ' ' + Tr('O que já foi gravado está conferido, e o resto fica como estava. Grave de novo.',
                                       'What was already written is checked, and the rest stays as it was. Write ' +
                                       'again.'));
    acLerLogo:
      if T.Fim = fOk then
      begin
        FreeAndNil(FImagem);
        MostraLogo(FLogoLido, Tr('O logo que estava no rádio.', 'The logo that was on the radio.'));
        Registra(Tr('Logo lido.', 'Logo read.'));
      end
      else
        Registra(T.Mensagem);
    acGravarSom, acApagarSom:
      if T.Fim = fOk then
      begin
        if FCabecalhosSom = nil then
          SetLength(FCabecalhosSom, SONS);
        FCabecalhosSom[FSomNaTarefa] := Copy(FRegistroNaTarefa, 0, BLOCO);
        if FAcao = acGravarSom then
          Registra(Format(Tr('SOUND %d gravado e conferido. Para o rádio tocá-lo, escolha SOUND %0:d no item ROGER.',
                             'SOUND %d written and checked. For the radio to play it, set the ROGER item to ' +
                             'SOUND %0:d.'), [FSomNaTarefa + 1]))
        else
          Registra(Format(Tr('SOUND %d apagado do rádio.', 'SOUND %d erased from the radio.'), [FSomNaTarefa + 1]));
        MostraSom;
      end
      else
        Registra(T.Mensagem);
    acGravarLogo:
      if T.Fim = fOk then
        Registra(Tr('Logo gravado e conferido. Ele aparece na próxima partida do rádio, com o POWER-ON MSG em LOGO.',
                    'Logo written and checked. It shows at the radio''s next power-on, with POWER-ON MSG set to LOGO.'))
      else if Barra.Position > 0 then  // com setores já gravados (como no UV)
        Registra(T.Mensagem + ' ' + Tr('O logo pode ter ficado pela metade, mas o rádio funciona normal: grave ' +
                                       'de novo.',
                                       'The logo may be half written, but the radio works normally: write it ' +
                                       'again.'))
      else
        Registra(T.Mensagem);
    acProcurar:
      if T.Fim = fOk then
      begin
        FRadiosBle := FAchados;
        ListaAsPortas;
        if FRadiosBle = nil then
          Registra(Tr('Nenhum rádio achado pelo Bluetooth. Confira o BLUETOOTH do rádio (menu SYSTEM) em ON e ' +
                      'procure de novo. Só aparece aqui o rádio com ' + FIM_DO_NOME + ' no fim do nome, o do ' +
                      'firmware desde a V4.3T: com um de antes, grave o novo pelo cabo (página Firmware).',
                      'No radio found over Bluetooth. Check the radio''s BLUETOOTH (SYSTEM menu) is ON and search ' +
                      'again. Only a radio with ' + FIM_DO_NOME + ' at the end of its name shows up here, the ' +
                      'firmware''s since V4.3T: with an older one, flash the new one over the cable (Firmware page).'))
        else
        begin
          ComboPorta.ItemIndex := Length(FPortas);
          if Length(FRadiosBle) = 1 then
            Registra(Tr('Rádio achado pelo Bluetooth, e já escolhido.',
                        'Radio found over Bluetooth, and already chosen.'))
          else
            Registra(Format(Tr('%d rádios achados pelo Bluetooth: escolha o seu na lista, pelo endereço.',
                               '%d radios found over Bluetooth: choose yours in the list, by its address.'),
                            [Length(FRadiosBle)]));
        end;
      end
      else
      begin
        ComboPorta.ItemIndex := -1;
        Registra(T.Mensagem);
      end;
    acRemoto:
      begin
        FConectado := False;
        FTela.Assign(nil);
        FEstadoRemoto := Default(TEstadoRadio);
        LabelRemoto.Caption := '';
        PaintVisor.Invalidate;
        FSegurado.Enabled := False;
        FBotaoPtt.Caption := Tr('PTT  ·  segure para transmitir', 'PTT  ·  hold to transmit');
        FChaveTela.Ligada := True;   // sem o remoto, o rádio volta com a tela acesa
        FAvisoTela := '';
        FPagina.Chat.Desliga;
        if T.Fim = fOk then
          Registra(Tr('Controle remoto desconectado.', 'Remote control disconnected.'))
        else
          Registra(T.Mensagem);
      end;
    acVerificar:
      begin
        if (FCabo <> nil) and (FCabo.Firmware = fnNenhum) then
          FNoRadio := Tr('não respondeu (ligue-o normalmente, fora do modo UPDATE, e confira o cabo e a porta)',
                         'did not answer (turn it on normally, not in UPDATE mode, and check the cable and the port)');
        if T.Fim <> fOk then
          Registra(T.Mensagem);
        MostraVersoes;
      end;
    acBaixar:
      if T.Fim = fOk then
      begin
        Registra(Format(Tr('Baixado e conferido: %s.', 'Downloaded and checked: %s.'), [FBaixado]));
        MantemOsPrimeiros(FirmwaresBaixados(PastaDoFirmware, '', '.anc'), FIRMWARES_MANTIDOS);
        MostraGuardados;
        AbreFirmware(FBaixado);
        Gravar := FAnc.Claro <> nil;
      end
      else
        Registra(T.Mensagem);
    acPrograma:
      if T.Fim = fOk then
      begin
        Registra(Format(Tr('Tempra Link %s no lugar deste. Abrindo...', 'Tempra Link %s in place of this one. ' +
                           'Opening...'), [FPrograma.Versao]));
        Abrir := True;
      end
      else
        Registra(T.Mensagem);
    acFirmware:
      case T.Fim of
        fOk:
          begin
            if FAnc.Fabrica then
              Registra(Format(Tr('Firmware %s de fábrica do %s gravado. Desligue e ligue o rádio. Com ele, o Tempra Link ' +
                                 'não fala com o rádio, até gravar de novo o TEMPRA.',
                                 'Factory firmware %s of the %s flashed. Turn the radio off and on. With it, Tempra ' +
                                 'Link does not talk to the radio, until TEMPRA is flashed again.'),
                              [FAnc.Versao, FAnc.Radio]))
            else
              Registra(Format(Tr('Firmware %s gravado. Desligue e ligue o rádio: em SYSTEM > VERSION aparece a %s.',
                                 'Firmware %s flashed. Turn the radio off and on: SYSTEM > VERSION shows %s.'),
                              [FAnc.Versao, FAnc.Versao]));
            FNoRadio := '';
            MostraVersoes;
          end;
        fSemRadio:
          Registra(T.Mensagem + ' ' + Tr('Confira se o rádio está no modo UPDATE (desligue-o e ligue segurando o PTT2 e ' +
                                         'o atalho, até aparecer UPDATE na tela), o cabo e a porta escolhida.',
                                         'Check that the radio is in UPDATE mode (turn it off and on holding PTT2 and ' +
                                         'the shortcut key, until UPDATE shows on screen), the cable and the chosen ' +
                                         'port.'));
        fFalha:
          Registra(T.Mensagem + ' ' + Tr('Desligue o rádio, ligue-o de novo no modo UPDATE (o PTT2 e o atalho) e grave ' +
                                         'outra vez.',
                                         'Turn the radio off, turn it on again in UPDATE mode (PTT2 and the shortcut ' +
                                         'key) and flash again.'));
      else
        Registra(T.Mensagem);
      end;
  end;
  if T.Fim in [fFalha, fSemRadio, fConflito, fErro] then
    Application.MessageBox(PChar(LabelEstado.Caption), PChar(Caption), MB_OK or MB_ICONWARNING);
  if FCabo <> nil then
  begin
    FVelocidadeRadio := FCabo.Velocidade;
    MostraVelocidade(FCabo.Velocidade, FCabo.Firmware <> fnNenhum);
  end;
  if T.Fim = fIncompativel then
  begin
    if T.Motivo = inFabrica then
      AnotaRadio(fnFabrica, '')
    else
      AnotaRadio(fnTempra, T.VersaoRadio);
  end
  else if FCabo <> nil then
    AnotaRadio(FCabo.Firmware, FCabo.Versao);
  FreeAndNil(FCabo);
  FreeAndNil(FRemoto);
  FreeAndNil(FGravador);
  FTarefa := nil;
  Habilita;
  if FFechar then
    PostMessage(Handle, WM_CLOSE, 0, 0)
  else if Abrir then
  begin
    // o novo no lugar: ele abre, e este sai sem perguntar de novo (o DescartaMudancas já perguntou)
    ShellExecute(0, nil, PChar(ParamStr(0)), nil, nil, SW_SHOWNORMAL);
    Application.Terminate;
  end
  else if FPastaDepois <> '' then
  begin
    Pasta := FPastaDepois;
    FPastaDepois := '';
    AbreAjustes(Pasta);
  end
  else if Gravar then
    GravaFirmware
  else if T.Fim = fIncompativel then
    OfereceFirmware(T.Motivo, T.Mensagem);
end;

procedure TFormPrincipal.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if (FTarefa <> nil) and (FAcao = acFirmware) then
  begin
    CanClose := False;
    Application.MessageBox(PChar(Tr('O firmware está sendo gravado. Espere terminar: parar no meio pode deixar o rádio ' +
                                    'sem firmware. (Antes de o rádio responder, o Cancelar para.)',
                                    'The firmware is being flashed. Wait for it to finish: stopping halfway could ' +
                                    'leave the radio without firmware. (Before the radio answers, Cancel stops it.)')),
                           PChar(Caption), MB_OK or MB_ICONWARNING);
    Exit;
  end;
  if FTarefa <> nil then
  begin
    CanClose := False;
    if (FAcao = acRemoto) or (Application.MessageBox(PChar(Tr('O rádio está ligado ao Tempra Link. Cancelar e sair?',
                                                              'The radio is busy with Tempra Link. Cancel and quit?')),
                                                     PChar(Caption), MB_YESNO or MB_ICONQUESTION) = IDYES) then
    begin
      FFechar := True;
      BotaoCancelarClick(nil);
    end;
    Exit;
  end;
  CanClose := DescartaMudancas;
end;

end.
