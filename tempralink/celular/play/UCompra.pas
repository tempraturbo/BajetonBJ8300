unit UCompra;

{ A compra única da Play Store (Google Play Billing) para o FMX no Android, sobre a ponte Java de
  java\src\com\tempraturbo\compra (ponte.jar, pelo prepara.ps1). Os eventos chegam sempre na thread principal. Fora do
  Android a classe existe e a Play nunca responde, para o app compilar e rodar no Windows. }

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils, System.Classes
{$IFDEF ANDROID}
  , Androidapi.JNIBridge, Androidapi.JNI.JavaTypes, Androidapi.JNI.App
{$ENDIF};

type
  TTemCompra = (NaoRespondeu, Nao, Sim, Pendente);
  TFimCompra = (Comprou, Pendente, Desistiu, Falhou);

  TCompra = class
  private
    class var FAtual: TCompra;
  private
    FProduto: string;
    FPreco: string;
{$IFDEF ANDROID}
    FOuvinte: IInterface;    // como interface, que é por onde o TJavaLocal é contado
{$ENDIF}
    procedure Despacha(Evento, Codigo: Integer; const Texto: string);
  public
    OnPreco: TProc<Boolean>;             // a Play disse o preço (True), ou por que não há (o Texto do Erro)
    OnTem: TProc<TTemCompra>;            // a resposta de cada Consulta
    OnFim: TProc<TFimCompra>;            // o fim da tela de compra
    Erro: string;                        // o que a Play disse da última falha, para o registro
    constructor Create(const Produto: string);
    destructor Destroy; override;
    // Pergunta à Play o preço e se a conta já tem a compra. Na abertura e a cada volta do app à frente.
    procedure Consulta;
    // A tela de compra da Play; só com o Preco conhecido.
    procedure Compra;
    property Preco: string read FPreco;  // como a Play o escreve ('' = ainda não se sabe, ou o produto não existe)
  end;

implementation

{$IFDEF ANDROID}
uses
  Androidapi.Helpers;
{$ENDIF}

const
  // os mesmos números da Compra.java
  EVENTO_PRODUTO = 1;
  EVENTO_TEM = 2;
  EVENTO_COMPRA = 3;

{$IFDEF ANDROID}
type
  [JavaSignature('com/tempraturbo/compra/CompraListener')]
  JCompraListener = interface(IJavaInstance)
    ['{6E0B2F5A-0F3D-4E0B-9C55-2D7A1B8E4C61}']
    procedure onCompraEvento(evento: Integer; codigo: Integer; texto: JString); cdecl;
  end;

  JCompraClass = interface(JObjectClass)
    ['{A1D3C7E4-58B2-4F69-8E17-90C4B6F2D35A}']
    {class} procedure setListener(l: JCompraListener); cdecl;
    {class} procedure consulta(a: JActivity; id: JString); cdecl;
    {class} procedure compra(a: JActivity); cdecl;
  end;

  [JavaSignature('com/tempraturbo/compra/Compra')]
  JCompra = interface(JObject)
    ['{3F9A6B10-7C2E-4D85-B1F4-E6A05D93C728}']
  end;
  TJCompra = class(TJavaGenericImport<JCompraClass, JCompra>);

  TCompraListener = class(TJavaLocal, JCompraListener)
  public
    procedure onCompraEvento(evento: Integer; codigo: Integer; texto: JString); cdecl;
  end;

procedure TCompraListener.onCompraEvento(evento, codigo: Integer; texto: JString);
var
  S: string;
begin
  // na thread de interface do Android: o texto se lê aqui, e o resto vai para a principal
  S := JStringToString(texto);
  TThread.Queue(nil,
    procedure
    begin
      if TCompra.FAtual <> nil then
        TCompra.FAtual.Despacha(evento, codigo, S);
    end);
end;
{$ENDIF}

constructor TCompra.Create(const Produto: string);
{$IFDEF ANDROID}
var
  Ouvinte: JCompraListener;
{$ENDIF}
begin
  inherited Create;
  FProduto := Produto;
  FAtual := Self;
{$IFDEF ANDROID}
  Ouvinte := TCompraListener.Create;
  FOuvinte := Ouvinte;
  TJCompra.JavaClass.setListener(Ouvinte);
{$ENDIF}
end;

destructor TCompra.Destroy;
begin
  FAtual := nil;
{$IFDEF ANDROID}
  TJCompra.JavaClass.setListener(nil);
{$ENDIF}
  inherited;
end;

procedure TCompra.Despacha(Evento, Codigo: Integer; const Texto: string);
begin
  if Texto <> '' then
    Erro := Texto;
  case Evento of
    EVENTO_PRODUTO:
      begin
        if Codigo = 0 then
        begin
          FPreco := Texto;
          Erro := '';
        end
        else
          Erro := Format('%d %s', [Codigo, Texto]);
        if Assigned(OnPreco) then
          OnPreco(Codigo = 0);
      end;
    EVENTO_TEM:
      if Assigned(OnTem) then
        OnTem(TTemCompra(Codigo + 1));
    EVENTO_COMPRA:
      if Assigned(OnFim) then
        OnFim(TFimCompra(Codigo));
  end;
end;

procedure TCompra.Consulta;
begin
{$IFDEF ANDROID}
  TJCompra.JavaClass.consulta(TAndroidHelper.Activity, StringToJString(FProduto));
{$ELSE}
  TThread.ForceQueue(nil,
    procedure
    begin
      if FAtual <> nil then
      begin
        FAtual.Despacha(EVENTO_PRODUTO, 3, 'fora do Android');
        FAtual.Despacha(EVENTO_TEM, -1, '');
      end;
    end);
{$ENDIF}
end;

procedure TCompra.Compra;
begin
{$IFDEF ANDROID}
  TJCompra.JavaClass.compra(TAndroidHelper.Activity);
{$ENDIF}
end;

end.
