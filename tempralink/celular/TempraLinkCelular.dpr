program TempraLinkCelular;

{ O Tempra Link no celular (Android), para o BJ-8300, o BJ-7800 e o KSUN HF123D: o controle remoto, as mensagens, os
  canais, os ajustes e os backups pelo Bluetooth do rádio, e a demonstração sem ele. Compila e instala pelo
  compilar.ps1 desta pasta (o msbuild do Delphi, sem a IDE); com -Windows, sai também para o PC (Win64), para testar as
  telas com o rádio simulado. }

uses
  FMX.Forms,
  FMX.Types,
  CorrecoesFMX in 'CorrecoesFMX.pas',
  JanelaCelular in 'JanelaCelular.pas' {Janela},
  TelaConectar in 'TelaConectar.pas',
  TelaSemInternet in 'TelaSemInternet.pas',
  TelaRadio in 'TelaRadio.pas',
  TelaMensagens in 'TelaMensagens.pas',
  TemaCelular in 'TemaCelular.pas',
  ModeloRadio in 'ModeloRadio.pas',
  Demonstracao in 'Demonstracao.pas',
  ListaCelular in 'ListaCelular.pas',
  RadioCelular in 'RadioCelular.pas',
  RegistroCelular in 'RegistroCelular.pas',
  RadiosLembrados in 'RadiosLembrados.pas',
  ArquivosCelular in 'ArquivosCelular.pas',
  LogoCelular in 'LogoCelular.pas',
  SomCelular in 'SomCelular.pas',
  Anuncios in 'Anuncios.pas',
  AnunciosIDs in 'AnunciosIDs.pas',
  RegrasAnuncio in 'RegrasAnuncio.pas',
  UAdMob in 'play\UAdMob.pas';

begin
  Application.Initialize;
  // a frente do rádio é de pé: deitada, as teclas não cabem
  Application.FormFactor.Orientations := [TFormOrientation.Portrait];
  Application.CreateForm(TJanela, Janela);
  Application.Run;
end.
