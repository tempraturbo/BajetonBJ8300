<#
.SYNOPSIS
  Gera o .aab do Tempra Link para a Play Store, com os IDs de verdade do AdMob, assinado e conferido.
.DESCRIPTION
  O repositório só tem os IDs de teste. Os de verdade e o certificado de envio ficam na pasta segredos, fora do git:
    segredos\admob.json               {"app": "ca-app-pub-...~...", "abertura": "ca-app-pub-.../...", "ler": "...", "gravar": "...",
                                       "premiado": "..."}
    segredos\tempra-link-envio.keystore               a chave de envio da Play Console (alias tempralink)
    segredos\tempra-link-envio-certificado.pem        o certificado dela, sem a chave
  Este script copia o Tempra Link para uma pasta temporária, troca lá os cinco IDs, compila (Release, 64 bits, com o R8),
  assina, confere o pacote e põe o resultado em entregas\v<versionCode> (também fora do git). A cópia é apagada no fim,
  mesmo com erro. Sem os segredos ele para: não sai versão da loja com anúncio de teste.

  A senha da chave é perguntada, sem aparecer, ou vem da variável de ambiente TEMPRALINK_KS_SENHA, só do comando. Ela
  nunca é gravada, e não vai na linha de comando dos programas que a usam.

  Com -Apk sai também um APK, para instalar pelo adb e testar antes de enviar. Ele mostra anúncios de verdade: não
  toque neles.
.EXAMPLE
  .\loja.ps1 -Apk
#>
param([switch]$Apk)
$ErrorActionPreference = 'Stop'
$PACOTE = 'com.tempraturbo.tempralink'
$ALIAS = 'tempralink'
$PUB_TESTE = 'ca-app-pub-3940256099942544'
$bds = (Get-ItemProperty 'HKCU:\Software\Embarcadero\BDS\23.0').RootDir.TrimEnd('\')
$comum = Join-Path $env:PUBLIC 'Documents\Embarcadero\Studio\23.0'
$sdks = 'HKCU:\Software\Embarcadero\BDS\23.0\PlatformSDKs'
$jdk = (Get-ItemProperty (Join-Path $sdks (Get-ItemProperty $sdks).Default_Android64)).JDKPath
$bundletool = Join-Path $bds 'bin\Android\bundletool-1.15.6.jar'
$segredos = Join-Path $PSScriptRoot 'segredos'
$chave = Join-Path $segredos 'tempra-link-envio.keystore'
$certificado = Join-Path $segredos 'tempra-link-envio-certificado.pem'
$obra = Join-Path $env:TEMP 'tempralink-loja'

# Roda um programa e devolve a saída dele. Os do Java avisam no stderr, e com o Stop o PowerShell 5.1 faria disso erro:
# quem diz se falhou é o código de saída.
function Roda([string]$Programa, [string[]]$Parametros, [string]$Falha) {
  $ErrorActionPreference = 'Continue'
  $saida = @(& $Programa @Parametros 2>&1 | ForEach-Object { "$_" })
  if ($LASTEXITCODE -ne 0) { throw "$Falha`n$($saida -join "`n")" }
  $saida -join "`n"
}

function Java([string[]]$Parametros, [string]$Falha) { Roda (Join-Path $jdk 'bin\java.exe') $Parametros $Falha }

function Troca([string]$Arquivo, [string]$De, [string]$Para) {
  $utf8 = New-Object Text.UTF8Encoding($Arquivo.EndsWith('.pas'))   # o .pas tem BOM, e o manifesto não
  $texto = [IO.File]::ReadAllText($Arquivo)
  if ([regex]::Matches($texto, [regex]::Escape($De)).Count -ne 1) { throw "$(Split-Path -Leaf $Arquivo): o ID de teste não está lá uma vez só" }
  [IO.File]::WriteAllText($Arquivo, $texto.Replace($De, $Para), $utf8)
}

function Digital([string]$Texto) {
  if ($Texto -notmatch 'SHA256:\s*([0-9A-F:]{95})') { throw 'o keytool não disse o SHA-256 do certificado' }
  $Matches[1]
}

# As páginas de memória de 16 KB: os segmentos da .so alinhados nelas, e o fim do RELRO também, senão o Android trava
# como só leitura um pedaço do que a biblioteca escreve, e o app cai.
function ConfereElf([string]$Nome, [byte[]]$b) {
  $phoff = [BitConverter]::ToInt64($b, 0x20); $tam = [BitConverter]::ToUInt16($b, 0x36)
  for ($i = 0; $i -lt [BitConverter]::ToUInt16($b, 0x38); $i++) {
    $p = $phoff + $i * $tam
    $tipo = [BitConverter]::ToUInt32($b, $p)
    if ($tipo -eq 1 -and [BitConverter]::ToInt64($b, $p + 0x30) % 16384) { throw "conferência: $Nome alinhada abaixo de 16 KB" }
    if ($tipo -eq 0x6474e552 -and ([BitConverter]::ToInt64($b, $p + 0x10) + [BitConverter]::ToInt64($b, $p + 0x28)) % 16384) {
      throw "conferência: $Nome, o RELRO não termina em 16 KB"
    }
  }
}

# --- os segredos e a biblioteca da tela, antes dos minutos do build
ConfereElf 'libtelabj.so' ([IO.File]::ReadAllBytes((Join-Path (Split-Path $PSScriptRoot) 'tela\libtelabj.so')))
foreach ($f in $chave, $certificado, (Join-Path $segredos 'admob.json')) { if (-not (Test-Path $f)) { throw "Falta $f" } }
$ids = Get-Content (Join-Path $segredos 'admob.json') -Raw | ConvertFrom-Json
if ($ids.app -notmatch '^ca-app-pub-\d{16}~\d{10}$') { throw 'admob.json: o "app" não é um ID de app do AdMob' }
$blocos = $ids.abertura, $ids.ler, $ids.gravar, $ids.premiado
foreach ($b in $blocos) { if ($b -notmatch '^ca-app-pub-\d{16}/\d{10}$') { throw 'admob.json: falta um bloco de anúncio' } }
if (@($blocos | Sort-Object -Unique).Count -ne $blocos.Count) { throw 'admob.json: há um bloco repetido' }
$donos = @(@($ids.app) + $blocos | ForEach-Object { $_.Substring(0, 27) } | Sort-Object -Unique)
if ($donos.Count -ne 1) { throw 'admob.json: os IDs são de contas diferentes' }
if ($donos[0] -eq $PUB_TESTE) { throw 'admob.json: os IDs são os de teste do Google' }

$minha = -not (Test-Path Env:TEMPRALINK_KS_SENHA)
if ($minha) {
  $segura = Read-Host 'Senha do certificado de envio' -AsSecureString
  $env:TEMPRALINK_KS_SENHA = (New-Object Net.NetworkCredential('', $segura)).Password
}
try {
  $keytool = Join-Path $jdk 'bin\keytool.exe'
  Roda $keytool @('-list', '-keystore', $chave, '-alias', $ALIAS, '-storepass:env', 'TEMPRALINK_KS_SENHA') 'O certificado não abriu com essa senha.' | Out-Null
  $digital = Digital (Roda $keytool @('-printcert', '-file', $certificado) 'O certificado .pem não abriu.')
  & (Join-Path $PSScriptRoot 'play\prepara.ps1')

  # --- a cópia, com os IDs de verdade
  if (Test-Path $obra) { Remove-Item $obra -Recurse -Force }
  robocopy (Split-Path $PSScriptRoot) $obra /E /NJH /NJS /NFL /NDL /NP /XD segredos entregas Android64 Win64 Win32 dcu __history __pycache__ | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "a cópia falhou (robocopy $LASTEXITCODE)" }
  $app = Join-Path $obra 'celular'
  # pelo nome da constante: o de ler e o de gravar têm o mesmo ID de teste
  $ficha = Join-Path $app 'AnunciosIDs.pas'
  Troca $ficha "ANUNCIO_ABERTURA = '$PUB_TESTE/9257395921'" "ANUNCIO_ABERTURA = '$($ids.abertura)'"
  Troca $ficha "ANUNCIO_LER = '$PUB_TESTE/1033173712'" "ANUNCIO_LER = '$($ids.ler)'"
  Troca $ficha "ANUNCIO_GRAVAR = '$PUB_TESTE/1033173712'" "ANUNCIO_GRAVAR = '$($ids.gravar)'"
  Troca $ficha "ANUNCIO_PREMIADO = '$PUB_TESTE/5224354917'" "ANUNCIO_PREMIADO = '$($ids.premiado)'"
  Troca (Join-Path $app 'AndroidManifest.template.xml') "$PUB_TESTE~3347511713" $ids.app

  # --- o build. O PF_KeyStore vai vazio: a RAD deixa o .aab sem assinatura, e quem assina é o jarsigner, aqui embaixo.
  # Só a fatia de 64 bits: a libtelabj.so (a tela do rádio) só existe nela.
  $inicio = Get-Date
  $rsp = Join-Path $obra 'loja.rsp'
  @("`"$(Join-Path $app 'TempraLinkCelular.dproj')`"", '/nologo', '/v:minimal', '/t:Build;Deploy', '/p:Config=Release',
    '/p:Platform=Android64', '/p:BT_BuildType=AppStore', '/p:PF_KeyStore=', '/p:DCC_GenerateAndroidAppBundleFile=false',
    "/p:DelphiLibraryPath=`"$bds\lib\Android64\release;$bds\lib\Android64\debug;$comum\Dcp\Android64`"") |
    Set-Content -Path $rsp -Encoding ASCII
  cmd /c "call `"$bds\bin\rsvars.bat`" && msbuild @`"$rsp`""
  if ($LASTEXITCODE -ne 0) { throw "msbuild falhou ($LASTEXITCODE)" }
  $saido = Join-Path $app 'Android64\Release\TempraLinkCelular\bin\TempraLinkCelular.aab'
  if (-not (Test-Path $saido)) { throw 'o .aab não saiu' }
  'Compilado em {0:n0} s' -f ((Get-Date) - $inicio).TotalSeconds

  Roda (Join-Path $jdk 'bin\jarsigner.exe') @('-keystore', $chave, '-storepass:env', 'TEMPRALINK_KS_SENHA', '-sigalg', 'SHA256withRSA',
    '-digestalg', 'SHA-256', $saido, $ALIAS) 'O jarsigner falhou.' | Out-Null

  # --- o que saiu, conferido no próprio pacote
  $projeto = [IO.File]::ReadAllText((Join-Path $app 'TempraLinkCelular.dproj'))
  $codigo = [regex]::Match($projeto, 'versionCode=(\d+)').Groups[1].Value
  $nome = [regex]::Match($projeto, 'versionName=([\d.]+)').Groups[1].Value
  if ([IO.File]::ReadAllText((Join-Path $app 'JanelaCelular.pas')) -notmatch "VERSAO_APP = '$([regex]::Escape($nome))'") {
    throw "a VERSAO_APP (JanelaCelular.pas) não é o versionName do projeto ($nome)"
  }
  $manifesto = Java @('-jar', $bundletool, 'dump', 'manifest', "--bundle=$saido") 'o bundletool não leu o manifesto'
  foreach ($c in @(
      @("package=`"$([regex]::Escape($PACOTE))`"", "o pacote não é $PACOTE"),
      @("android:versionCode=`"$codigo`"", "o versionCode não é $codigo"),
      @('android:targetSdkVersion="36"', 'o targetSdk não é 36'),
      @('android:screenOrientation="(1|portrait)"', 'sem a trava em pé'),
      @([regex]::Escape($ids.app), 'o ID do app no AdMob não é o de verdade'))) {
    if ($manifesto -notmatch $c[0]) { throw "conferência: $($c[1])" }
  }
  foreach ($c in @(
      @('android:debuggable="true"', 'o pacote saiu depurável'),
      @('vending\.BILLING', 'o pacote ainda pede a permissão de compra'),
      @($PUB_TESTE, 'o manifesto ainda tem o ID de teste'))) {
    if ($manifesto -match $c[0]) { throw "conferência: $($c[1])" }
  }
  if ((Java @('-jar', $bundletool, 'dump', 'config', "--bundle=$saido") 'o bundletool não leu a configuração') -match
      '"uncompressNativeLibraries":\s*\{\s*"enabled":\s*true') { throw 'conferência: as .so saíram sem compressão (16 KB)' }

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [IO.Compression.ZipFile]::OpenRead($saido)
  try {
    $dex = ($zip.Entries | Where-Object { $_.FullName -like 'base/dex/*.dex' } | Measure-Object Length -Sum).Sum
    if ($dex -ge 10MB) { throw ('conferência: DEX de {0:N1} MB, o R8 não rodou' -f ($dex / 1MB)) }
    if ($zip.Entries | Where-Object { $_.FullName -like 'base/lib/armeabi-v7a/*' }) { throw 'conferência: há .so de 32 bits sem a libtelabj' }
    $libs = @($zip.Entries | Where-Object { $_.FullName -like 'base/lib/arm64-v8a/*.so' })
    foreach ($n in 'libTempraLinkCelular.so', 'libtelabj.so') { if ($libs.Name -notcontains $n) { throw "conferência: falta a $n" } }
    foreach ($e in $libs) {
      $m = New-Object IO.MemoryStream
      $s = $e.Open(); try { $s.CopyTo($m) } finally { $s.Dispose() }
      $b = $m.ToArray()
      ConfereElf $e.Name $b
      if ($e.Name -eq 'libTempraLinkCelular.so') {
        # as strings do Pascal são UTF-16, e podem começar em endereço par ou ímpar
        $textos = [Text.Encoding]::Unicode.GetString($b) + [Text.Encoding]::Unicode.GetString($b, 1, $b.Length - 1)
        if ($textos.Contains($PUB_TESTE)) { throw 'conferência: o app ainda tem o anúncio de teste' }
        foreach ($t in $blocos) { if (-not $textos.Contains($t)) { throw 'conferência: falta um bloco de anúncio no app' } }
      }
    }
  } finally { $zip.Dispose() }
  Roda (Join-Path $jdk 'bin\jarsigner.exe') @('-verify', $saido) 'conferência: a assinatura não vale' | Out-Null
  if ((Digital (Roda $keytool @('-printcert', '-jarfile', $saido) 'o keytool não leu a assinatura')) -ne $digital) {
    throw 'conferência: assinado com outro certificado'
  }

  $entrega = Join-Path $PSScriptRoot "entregas\v$codigo"
  New-Item -ItemType Directory $entrega -Force | Out-Null
  $final = Join-Path $entrega "TempraLink-$nome-$codigo.aab"
  Copy-Item $saido $final -Force
  Copy-Item (Join-Path $app 'Android64\Release\r8\mapping.txt') $entrega -Force
  'Conferido: {0} {1} ({2}), targetSdk 36, 64 bits, 16 KB, DEX de {3:N1} MB, IDs de verdade, assinado com o certificado de envio' -f
    $PACOTE, $nome, $codigo, ($dex / 1MB)
  "Para a Play: $final ({0:n1} MB)" -f ((Get-Item $final).Length / 1MB)

  if ($Apk) {
    $apks = Join-Path $obra 'loja.apks'
    # o bundletool só aceita a senha na linha de comando ou num arquivo: o arquivo fica na obra, que some no fim
    $papel = Join-Path $obra ([Guid]::NewGuid().ToString('N'))
    try {
      [IO.File]::WriteAllText($papel, $env:TEMPRALINK_KS_SENHA)
      Java @('-jar', $bundletool, 'build-apks', "--bundle=$saido", "--output=$apks", '--mode=universal', "--ks=$chave",
        "--ks-key-alias=$ALIAS", "--ks-pass=file:$papel", "--key-pass=file:$papel") 'o bundletool não fez o APK' | Out-Null
    } finally { Remove-Item $papel -Force -ErrorAction SilentlyContinue }
    $zip = [IO.Compression.ZipFile]::OpenRead($apks)
    $teste = Join-Path $entrega "TempraLink-$nome-$codigo.apk"
    try {
      [IO.Compression.ZipFileExtensions]::ExtractToFile(($zip.Entries | Where-Object Name -eq 'universal.apk'), $teste, $true)
    } finally { $zip.Dispose() }
    "Para testar: $teste ({0:n1} MB)" -f ((Get-Item $teste).Length / 1MB)
  }
} finally {
  if ($minha) { Remove-Item Env:TEMPRALINK_KS_SENHA -ErrorAction SilentlyContinue }
  if (Test-Path $obra) { Remove-Item $obra -Recurse -Force -ErrorAction SilentlyContinue }
}
