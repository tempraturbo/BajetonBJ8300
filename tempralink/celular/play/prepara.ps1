<#
.SYNOPSIS
  Downloads the Android app's Google dependencies and builds its Java bridge.
.DESCRIPTION
  Missing Maven dependencies are downloaded and checked against their pinned SHA-256 hashes.
  The Java bridge uses the default Android64 SDK in Delphi unless both tool paths are provided.
.PARAMETER DownloadOnly
  Downloads missing dependencies without compiling the Java bridge.
#>
param(
  [string]$BdsVersion,
  [switch]$DownloadOnly,
  [string]$AndroidJar,
  [string]$JdkPath
)

$ErrorActionPreference = 'Stop'
$google = 'https://dl.google.com/android/maven2'
$central = 'https://repo1.maven.org/maven2'
$sdk = Join-Path $PSScriptRoot 'sdk'
$pecas = @(
  @($google, 'androidx/browser/browser/1.8.0/browser-1.8.0.aar', '2D6167B33BF6A064C37501501543702349E850AC62C732D1EFA4E71063675456'),
  @($google, 'androidx/datastore/datastore/1.0.0/datastore-1.0.0.aar', '28FEA28D365B4AEF4D5E8732FE51F233E580D2042CD4A70A6B293A518DAEC703'),
  @($google, 'androidx/datastore/datastore-core/1.0.0/datastore-core-1.0.0.jar', 'C810505542001593075199355B19D98B855EDC36D9575BD764180321E20A92BC'),
  @($google, 'androidx/privacysandbox/ads/ads-adservices/1.0.0-beta05/ads-adservices-1.0.0-beta05.aar', '0127578CDCEDAD7C8ECE174814C6F4E302788E8F7BD14E833D919C1B7659D97D'),
  @($google, 'androidx/privacysandbox/ads/ads-adservices-java/1.0.0-beta05/ads-adservices-java-1.0.0-beta05.aar', '97EA532B46BC83F5ACE407E242A7ACCDD82B84A03775D96EAF5CE160CEBDBB9C'),
  @($google, 'androidx/webkit/webkit/1.12.1/webkit-1.12.1.aar', '18A0A51AD129E0C8563F031D46C8A7E61169F56AE84E562A0D75686941262111'),
  @($google, 'androidx/work/work-runtime/2.7.0/work-runtime-2.7.0.aar', '88823E00BA9AAE6DC6436AED5928C070D68A62C2581DE96E655CA86F030E72A9'),
  @($google, 'com/google/android/gms/play-services-ads/25.5.0/play-services-ads-25.5.0.aar', '9C27B4A694954E13B4F60C071F894E579340452E250056FA43A1768CA93DDB29'),
  @($google, 'com/google/android/gms/play-services-ads-api/25.5.0/play-services-ads-api-25.5.0.aar', 'CF6D18D864C00A0A8AF7003CCAA4813FC1A9718F6B6C683AA68512316FC3FAE2'),
  @($google, 'com/google/android/gms/play-services-basement/18.9.0/play-services-basement-18.9.0.aar', 'C6ED7236B1B3CE0296B508A5C0A09108FD52D83559D35CAD2639505CD04AB255'),
  @($google, 'com/google/android/gms/play-services-tasks/18.2.0/play-services-tasks-18.2.0.aar', '7F2AAA8F502068EAF54356CA92AEC04271D6E7C416C52C45C0D23440FCBD1654'),
  @($google, 'com/google/android/play/hsdp/2.0.1/hsdp-2.0.1.aar', '5E57065E411D985F4E4EB0CD028C617C3A5D3BF836D20FC524EC23A0DF39AF75'),
  @($google, 'com/google/android/ump/user-messaging-platform/4.0.0/user-messaging-platform-4.0.0.aar', '429889C7108CAF88207D5D078E8FA7655A0EC6ACA718399F27455BEBE5978621'),
  @($central, 'org/jetbrains/kotlin/kotlin-stdlib/2.1.0/kotlin-stdlib-2.1.0.jar', 'D6F91B7B0F306CCA299FEC74FB7C34E4874D6F5EC5B925A0B4DE21901E119C3F'),
  @($central, 'org/jetbrains/kotlinx/kotlinx-coroutines-android/1.8.0/kotlinx-coroutines-android-1.8.0.jar', 'AAD1C54D3E4C2A0558A246E9E11610AA12BD7075756B7C39DEA15EF84F9FFF48'),
  @($central, 'org/jetbrains/kotlinx/kotlinx-coroutines-core-jvm/1.8.0/kotlinx-coroutines-core-jvm-1.8.0.jar', '9860906A1937490BF5F3B06D2F0E10EF451E65B95B269F22DAF68A3D1F5065C5')
)

New-Item -ItemType Directory -Force $sdk | Out-Null
$arquivos = foreach ($p in $pecas) {
  $f = Join-Path $sdk (Split-Path -Leaf $p[1])
  if (-not (Test-Path $f)) {
    "baixando $(Split-Path -Leaf $f)" | Out-Host
    $novo = "$f.baixando"
    # o curl que vem com o Windows 10; a lista de certificados revogados fora do ar nao o para (quem garante o arquivo e
    # o SHA-256)
    & curl.exe -fsS --retry 3 --ssl-revoke-best-effort -o $novo "$($p[0])/$($p[1])"
    if ($LASTEXITCODE -ne 0) { throw "o download de $(Split-Path -Leaf $f) falhou (curl $LASTEXITCODE)" }
    $soma = (Get-FileHash $novo -Algorithm SHA256).Hash
    if ($soma -ne $p[2]) {
      Remove-Item $novo
      throw "$(Split-Path -Leaf $f): o SHA-256 baixado ($soma) nao e o esperado"
    }
    Move-Item $novo $f
  }
  $f
}

if ($DownloadOnly) { return }

$ponte = Join-Path $PSScriptRoot 'ponte.jar'
$fontes = @(Get-ChildItem (Join-Path $PSScriptRoot 'java\src') -Recurse -Filter *.java)
$velha = -not (Test-Path $ponte)
if (-not $velha) {
  $feita = (Get-Item $ponte).LastWriteTime
  $velha = @($fontes + (Get-Item $PSCommandPath) | Where-Object { $_.LastWriteTime -gt $feita }).Count -gt 0
}
if (-not $velha) { return }

$bdsKey = 'HKCU:\Software\Embarcadero\BDS'
if (-not $BdsVersion) {
  $BdsVersion = Get-ChildItem $bdsKey -ErrorAction SilentlyContinue |
    Where-Object { $_.PSChildName -match '^\d+\.\d+$' -and $_.GetValue('RootDir') } |
    Sort-Object { [version]$_.PSChildName } -Descending | Select-Object -First 1 -ExpandProperty PSChildName
}
if (-not $BdsVersion) { throw 'No Delphi installation is configured for this Windows account.' }
$bds = Get-ItemProperty (Join-Path $bdsKey $BdsVersion)
if ($AndroidJar -or $JdkPath) {
  if (-not ($AndroidJar -and $JdkPath)) { throw 'Specify both -AndroidJar and -JdkPath.' }
} else {
  $sdks = Join-Path $bds.PSPath 'PlatformSDKs'
  $defaultSdk = (Get-ItemProperty $sdks -ErrorAction SilentlyContinue).Default_Android64
  if (-not $defaultSdk) {
    throw 'Set a default Android 64-bit SDK in Delphi under Tools > Options > Deployment > SDK Manager.'
  }
  $cfg = Get-ItemProperty (Join-Path $sdks $defaultSdk)
  $AndroidJar = Join-Path $cfg.SDKApiLevelPath 'android.jar'
  $JdkPath = $cfg.JDKPath
}
$AndroidJar = (Resolve-Path -LiteralPath $AndroidJar).Path
$sistema = Join-Path $bds.RootDir 'lib\android\release'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$obra = Join-Path $env:TEMP ('ponte_' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory (Join-Path $obra 'classes') | Out-Null
try {
  # as bibliotecas de sdk\ vêm antes das do Delphi, que tem versões mais velhas de algumas
  $cp = foreach ($f in $arquivos) {
    if ($f -like '*.jar') { $f; continue }
    $z = [IO.Compression.ZipFile]::OpenRead($f)
    try {
      $e = $z.GetEntry('classes.jar')
      if ($e) {
        $j = Join-Path $obra ([IO.Path]::GetFileNameWithoutExtension($f) + '.jar')
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $j)
        $j
      }
    } finally { $z.Dispose() }
  }
  $cp += Get-ChildItem $sistema -Filter *.jar | Where-Object { $_.Name -notlike '*.dex.jar' } | ForEach-Object { $_.FullName }
  $a = @('-source', '8', '-target', '8', '-encoding', 'UTF-8', '-Xlint:-options', '-Xlint:unchecked',
    '-bootclasspath', ('"' + $AndroidJar.Replace('\', '/') + '"'),
    '-classpath', ('"' + ($cp -join ';').Replace('\', '/') + '"'), '-d', ('"' + (Join-Path $obra 'classes').Replace('\', '/') + '"')) +
    ($fontes | ForEach-Object { '"' + $_.FullName.Replace('\', '/') + '"' })
  [IO.File]::WriteAllLines((Join-Path $obra 'args.txt'), [string[]]$a)
  & (Join-Path $JdkPath 'bin\javac.exe') "@$(Join-Path $obra 'args.txt')"
  if ($LASTEXITCODE -ne 0) { throw "javac failed ($LASTEXITCODE)" }
  & (Join-Path $JdkPath 'bin\jar.exe') --create --file $ponte -C (Join-Path $obra 'classes') .
  if ($LASTEXITCODE -ne 0) { throw "jar failed ($LASTEXITCODE)" }
  'Built ponte.jar' | Out-Host
} finally {
  Remove-Item $obra -Recurse -Force
}
