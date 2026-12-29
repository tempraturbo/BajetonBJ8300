unit Demonstracao;

{ A demonstração, sem rádio: o BJ-8300 simulado dos testes (testes/SimuladorBJ.pas) no tempo de verdade, com o S-meter
  andando, para ver o app sem o rádio. O simulado tem o relógio dele (cada leitura vazia anda 20 ms); aqui a leitura
  vazia espera 20 ms de verdade, e o tempo é o do sistema. Com um Retrato (os da prévia, testes/retrato-*.bin), o
  visor mostra a tela do rádio desenhada, sempre a mesma, com o S-meter andando. Com as Areas (o testes/radio.bin, que
  o testes/fixtures.py monta pelo driver do CHIRP: uma área atrás da outra, com o endereço e o tamanho em 4 bytes
  cada), o simulado tem canais, bancos e ajustes, e a leitura e a gravação funcionam nele como no rádio. As mensagens de
  Morse e de APRS já vêm com uma conversa de exemplo, e o que se manda tem confirmação e resposta. }

interface

uses
  System.SysUtils, System.Classes, System.Math, Transporte, SimuladorBJ, Idioma;

type
  TDemonstracao = class(TInterfacedObject, ITransporte)
  private
    FRadio: TRadioBJSimulado;
    FGuarda: ITransporte;   // o simulado é interface também: esta referência é a que o mantém vivo
    FInicio: UInt64;
    procedure Anda;
    procedure PoeConversa;
  public
    constructor Create(const Retrato, Areas: TBytes);
    procedure Escreve(const B: TBytes);
    function Le: TBytes;
    procedure LimpaEntrada;
    function Agora: UInt64;
    procedure Dorme(Ms: Cardinal);
    function Velocidade(Baud: Cardinal = 0): Cardinal;
  end;

implementation

constructor TDemonstracao.Create(const Retrato, Areas: TBytes);
var
  P: Integer;
  E, T: Cardinal;
begin
  inherited Create;
  FRadio := TRadioBJSimulado.Create;
  FGuarda := FRadio;
  FRadio.Retrato := Retrato;
  FRadio.GravaFora := True;   // o logo de abertura
  P := 0;
  while P + 8 <= Length(Areas) do
  begin
    E := PCardinal(@Areas[P])^;
    T := PCardinal(@Areas[P + 4])^;
    FRadio.Poe(E, Copy(Areas, P + 8, T));
    Inc(P, 8 + Integer(T));
  end;
  PoeConversa;
  FInicio := TThread.GetTickCount64;
end;

// Quem: 0 entre outros (e o Morse que chega), 1 para mim, 2 minha (o registro_rx do firmware/src/mensagem.c)
procedure TDemonstracao.PoeConversa;
begin
  FRadio.Conversa := True;
  FRadio.Chega(True, 0, 'CQ CQ DE PY2XYZ K');
  FRadio.Chega(True, 2, 'PY2XYZ DE N0CALL ' + Tr('BOM DIA', 'GM'));
  FRadio.Chega(True, 0, Tr('R BOM DIA', 'R GM') + ' UR 599 QTH SANTOS K');
  FRadio.Chega(False, 0, 'PY2ARS-14: 23 18.07S 046 35.59W DIGI');
  FRadio.Chega(False, 1, 'PU2XYZ-9> ' + Tr('BOM DIA, CHEGA QUE HORAS?', 'GOOD MORNING, WHEN DO YOU ARRIVE?'), 'PU2XYZ-9', '12');
  FRadio.Chega(False, 2, 'TO PU2XYZ-9: ' + Tr('EM 10 MINUTOS', 'IN 10 MINUTES'), 'PU2XYZ-9', '1');
  FRadio.Chega(False, 1, 'PU2XYZ-9> ACK 1', 'PU2XYZ-9');
  FRadio.Chega(False, 0, 'PU2XYZ-9>PY2ARS-14: ' + Tr('ALGUEM NA ESCUTA?', 'ANYONE LISTENING?'));
end;

{ A cada 6 s: 4 recebendo, com o sinal subindo e descendo (o lado B em evidência), e 2 em espera. }
procedure TDemonstracao.Anda;
var
  T: Double;
begin
  T := (TThread.GetTickCount64 - FInicio) mod 6000 / 1000;
  if T < 4 then
  begin
    FRadio.Status[1] := 4;
    FRadio.Status[2] := Round(9 + 8 * Sin(T * 2.4) + 3 * Sin(T * 7.1));
  end
  else
  begin
    FRadio.Status[1] := 2;
    FRadio.Status[2] := 255;
  end;
end;

procedure TDemonstracao.Escreve(const B: TBytes);
begin
  Anda;
  FRadio.Escreve(B);
end;

function TDemonstracao.Le: TBytes;
begin
  Result := FRadio.Le;
  if Result = nil then
    TThread.Sleep(20);
end;

procedure TDemonstracao.LimpaEntrada;
begin
  FRadio.LimpaEntrada;
end;

function TDemonstracao.Agora: UInt64;
begin
  Result := TThread.GetTickCount64;
end;

procedure TDemonstracao.Dorme(Ms: Cardinal);
begin
  TThread.Sleep(Ms);
end;

function TDemonstracao.Velocidade(Baud: Cardinal): Cardinal;
begin
  Result := 0;
end;

end.
