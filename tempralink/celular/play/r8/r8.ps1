# Passa o lado Java do app pelo R8 (encolhe, otimiza e renomeia) e troca por ele
# o classes.dex que a RAD monta so com o d8. Sem isso a Play acusa a "otimizacao
# de codigo DEX" abaixo do limite (Android vitals; afeta a visibilidade a partir
# de fev/2027), porque o app passa dos 10 MB de DEX, quase todo de bibliotecas.
#
# Quem chama e o R8.targets, logo depois do BuildClassesDex da RAD. As regras vem
# de quatro lugares:
#   regras.pro      as do projeto: FMX, as pontes, e as das bibliotecas que a RAD
#                   traz so como jar, sem as regras de consumo delas;
#   bibliotecas.pro as que vem dentro das AARs (proguard.txt) e dos jars
#                   (META-INF/com.android.tools e META-INF/proguard);
#   aapt2.pro       as do manifesto e dos layouts, geradas pelo aapt2;
#   jni.pro         toda classe que o Pascal chama por JNI, que tem de manter o
#                   nome: a RTTI de cada importacao (JavaSignature) guarda o nome
#                   da classe na .so como [Word tamanho+2][Word tamanho][texto].
#
# O android.jar do R8 tem de ser o do targetSdk ou mais novo, e nao o da RAD (34):
# com uma interface do sistema faltando, o R8 nao sabe que o Android chama o
# metodo que a implementa e o apaga (foi o que fez com o onLoudnessCodecUpdate do
# SDK de anuncios, que e da API 35).
#
# O mapping.txt (para ler os erros da Play) fica na pasta de trabalho.
param(
  [Parameter(Mandatory = $true)][string]$Jars,          # arquivo com os jars do programa, um por linha
  [string]$Aars = '',                                   # as AARs do projeto, separadas por ;
  [Parameter(Mandatory = $true)][string]$So,            # a .so do app
  [Parameter(Mandatory = $true)][string]$Manifesto,     # o AndroidManifest-merged.xml
  [Parameter(Mandatory = $true)][string]$Recursos,      # a pasta dos recursos compilados (.flat/.flata)
  [Parameter(Mandatory = $true)][string]$Aapt2,
  [Parameter(Mandatory = $true)][string]$AndroidJar,    # o android.jar da RAD (SDKApiLevelPath), para achar o SDK
  [Parameter(Mandatory = $true)][string]$Java,
  [Parameter(Mandatory = $true)][string]$Trabalho,      # regras geradas, mapping e o dex novo
  [Parameter(Mandatory = $true)][string]$Saida          # a pasta do classes.dex da RAD
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$relogio = [Diagnostics.Stopwatch]::StartNew()
$programa = @(Get-Content $Jars | Where-Object { $_ })
$dex = Join-Path $Trabalho 'dex'
if (Test-Path $dex) { Remove-Item $dex -Recurse -Force }
New-Item -ItemType Directory $dex | Out-Null

# --- minSdk e targetSdk do manifesto final, e o android.jar mais novo do SDK
$sdk = ([xml](Get-Content $Manifesto -Raw)).manifest.'uses-sdk'
$minApi = $sdk.minSdkVersion
$alvo = [int]$sdk.targetSdkVersion
$plataformas = Split-Path (Split-Path $AndroidJar)
$api = Get-ChildItem $plataformas -Directory | Where-Object { $_.Name -match '^android-(\d+)$' } |
  ForEach-Object { [int]$Matches[1] } | Sort-Object -Descending | Select-Object -First 1
if ($api -lt $alvo) {
  throw "R8: o SDK so tem ate a plataforma android-$api, e o targetSdk e $alvo. Instale a android-${alvo} pelo " +
    "sdkmanager do SDK (cmdline-tools\bin\sdkmanager.bat `"platforms;android-${alvo}`")"
}
$androidJar = Join-Path $plataformas "android-$api\android.jar"

# --- regras de consumo das AARs e dos jars
$bib = New-Object Text.StringBuilder
foreach ($aar in $Aars.Split(';') | Where-Object { $_ }) {
  $z = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $aar))
  try {
    $e = $z.GetEntry('proguard.txt')
    if ($e) {
      $r = New-Object IO.StreamReader($e.Open())
      try { [void]$bib.AppendLine("# --- $(Split-Path -Leaf $aar)").AppendLine($r.ReadToEnd()) } finally { $r.Dispose() }
    }
  } finally { $z.Dispose() }
}
foreach ($jar in $programa) {
  $z = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $jar))
  try {
    # com META-INF/com.android.tools, vale a pasta do R8 (r8, r8-from-X); sem
    # ela, a META-INF/proguard antiga. A "r8-upto-X" e de R8 anterior ao nosso.
    $novas = @($z.Entries | Where-Object { $_.FullName -like 'META-INF/com.android.tools/*' })
    $regras = if ($novas) {
      $novas | Where-Object { $_.Name -and $_.FullName -match '^META-INF/com\.android\.tools/r8(-from-[^/]+)?/' -and $_.FullName -notmatch '-upto-' }
    } else {
      $z.Entries | Where-Object { $_.Name -and $_.FullName -like 'META-INF/proguard/*' }
    }
    foreach ($e in $regras) {
      $r = New-Object IO.StreamReader($e.Open())
      try { [void]$bib.AppendLine("# --- $(Split-Path -Leaf $jar)!$($e.FullName)").AppendLine($r.ReadToEnd()) } finally { $r.Dispose() }
    }
  } finally { $z.Dispose() }
}
[IO.File]::WriteAllText((Join-Path $Trabalho 'bibliotecas.pro'), $bib.ToString())

# --- regras do manifesto e dos layouts, como o Android Studio faz
$flats = @(Get-ChildItem $Recursos -File | ForEach-Object { $_.FullName })
& $Aapt2 link -o (Join-Path $Trabalho 'aapt2.ap_') -I $androidJar --manifest $Manifesto --auto-add-overlay `
  --proguard (Join-Path $Trabalho 'aapt2.pro') @flats
if ($LASTEXITCODE -ne 0) { throw "aapt2 falhou ($LASTEXITCODE)" }
Remove-Item (Join-Path $Trabalho 'aapt2.ap_')

# --- as classes que o Pascal chama por JNI
$bytes = [IO.File]::ReadAllBytes((Resolve-Path $So))
$texto = [Text.Encoding]::GetEncoding(28591).GetString($bytes)
$nomes = New-Object 'Collections.Generic.SortedSet[string]'
foreach ($m in [regex]::Matches($texto, '[a-z][a-z0-9_]*/[A-Za-z0-9_$/]+')) {
  $p = $m.Index
  if ($p -lt 4) { continue }
  $n = [BitConverter]::ToUInt16($bytes, $p - 2)
  if ($n -lt 3 -or $n -gt $m.Length -or [BitConverter]::ToUInt16($bytes, $p - 4) -ne $n + 2) { continue }
  $nome = $m.Value.Substring(0, $n)
  if ($nome -notmatch '^(android|java|javax|dalvik)/' -and $nome -notmatch '/$') { [void]$nomes.Add($nome) }
}
[IO.File]::WriteAllLines((Join-Path $Trabalho 'jni.pro'),
  [string[]]($nomes | ForEach-Object { "-keep class $($_.Replace('/', '.')) { *; }" }))

# --- o R8: o d8.jar do build-tools mais novo do SDK
$bt = Join-Path (Split-Path $plataformas) 'build-tools'
$r8 = Get-ChildItem $bt -Directory | Sort-Object { [version]$_.Name } -Descending |
  ForEach-Object { Join-Path $_.FullName 'lib\d8.jar' } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $r8) { throw "R8 nao encontrado em $bt" }
$a = @('-cp', $r8, 'com.android.tools.r8.R8', '--release', '--pg-compat', '--no-data-resources', '--min-api', $minApi,
  '--lib', $androidJar, '--output', $dex, '--pg-map-output', (Join-Path $Trabalho 'mapping.txt'))
foreach ($f in @(Join-Path $PSScriptRoot 'regras.pro') + ('bibliotecas.pro', 'aapt2.pro', 'jni.pro' | ForEach-Object { Join-Path $Trabalho $_ })) {
  $a += '--pg-conf', $f
}
# a saida inteira vai para o r8.log; na tela, so os avisos e erros (as "Info",
# como regra sem correspondencia, sao centenas e normais: o jni.pro lista toda
# importacao do Delphi, ate de biblioteca que o app nao tem)
$ErrorActionPreference = 'Continue'
$log = @(& $Java @a @programa 2>&1 | ForEach-Object { "$_" })
$codigo = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
[IO.File]::WriteAllLines((Join-Path $Trabalho 'r8.log'), [string[]]$log)
$mostra = $false
foreach ($l in $log) {
  if ($l -match '^(Info|Warning|Error)\b') { $mostra = $Matches[1] -ne 'Info' }
  if ($mostra) { $l }
}
if ($codigo -ne 0) { throw "R8 falhou ($codigo): $(Join-Path $Trabalho 'r8.log')" }

# --- troca o dex da RAD pelo do R8
$antes = (Get-ChildItem $Saida -Filter *.dex | Measure-Object Length -Sum).Sum
Get-ChildItem $Saida -Filter *.dex | Remove-Item
Get-ChildItem $dex -Filter *.dex | Move-Item -Destination $Saida
$depois = (Get-ChildItem $Saida -Filter *.dex | Measure-Object Length -Sum).Sum
'R8 (android-{0}): DEX de {1:N1} MB para {2:N1} MB, {3} classes chamadas por JNI, {4:N0} s' -f $api, ($antes / 1MB), ($depois / 1MB), $nomes.Count, $relogio.Elapsed.TotalSeconds
