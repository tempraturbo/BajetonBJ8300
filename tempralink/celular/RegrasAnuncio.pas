unit RegrasAnuncio;

{ Quando o app do celular pode mostrar um anúncio de tela cheia, e o que tira os anúncios. Só conta: não fala com o
  Google nem com a tela (isso é do Anuncios.pas), e por isso o TesteTempraLink a confere no PC. As horas são em UTC, para
  o fuso e o horário de verão não encurtarem as 24 h de ninguém. }

interface

const
  ABERTURAS_SEM_ANUNCIO = 2;       // quem acabou de instalar conhece o app sem anúncio nenhum
  INTERVALO_ANUNCIO_SEG = 5 * 60;  // o mínimo entre dois de tela cheia
  HORAS_DO_VIDEO = 24;             // sem anúncios depois de um vídeo premiado

type
  TRegrasAnuncio = record
    Aberturas: Integer;      // quantas vezes o app foi aberto, esta inclusive
    SemAte: TDateTime;       // sem anúncios até aqui (0: nunca viu um vídeo)
    Comprado: Boolean;       // a compra única
    Ultimo: TDateTime;       // o último anúncio de tela cheia desta abertura (0: nenhum)
    function SemAnuncios(Agora: TDateTime): Boolean;
    function PodeMostrar(Agora: TDateTime): Boolean;
    // O vídeo premiado até o fim: mais 24 h, somadas às que ainda restam.
    procedure ViuVideo(Agora: TDateTime);
  end;

implementation

uses
  System.DateUtils, System.Math;

function TRegrasAnuncio.SemAnuncios(Agora: TDateTime): Boolean;
begin
  Result := Comprado or (Agora < SemAte);
end;

function TRegrasAnuncio.PodeMostrar(Agora: TDateTime): Boolean;
begin
  Result := (Aberturas > ABERTURAS_SEM_ANUNCIO) and not SemAnuncios(Agora) and
    (SecondsBetween(Agora, Ultimo) >= INTERVALO_ANUNCIO_SEG);
end;

procedure TRegrasAnuncio.ViuVideo(Agora: TDateTime);
begin
  SemAte := IncHour(Max(SemAte, Agora), HORAS_DO_VIDEO);
end;

end.
