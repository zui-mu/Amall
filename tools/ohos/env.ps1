# Process-scoped HarmonyOS Flutter OH development environment.
# Usage: . E:\Coding\school\experiment\Amall\tools\ohos\env.ps1
# Does not modify system/user environment variables.

$toolHome = 'E:\Applications\Develop\DevEcoStudio\DevEco Studio'
$flutterOh = 'E:\Applications\Develop\FlutterOHOS\flutter'

$env:TOOL_HOME = $toolHome
$env:DEVECO_SDK_HOME = Join-Path $toolHome 'sdk'
$env:JAVA_HOME = Join-Path $toolHome 'jbr'
$env:PUB_CACHE = 'E:\Applications\Develop\FlutterOHOS\pub-cache'
$env:PUB_HOSTED_URL = 'https://pub.flutter-io.cn'
$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'

$pathEntries = @(
    (Join-Path $flutterOh 'bin'),
    (Join-Path $toolHome 'tools\ohpm\bin'),
    (Join-Path $toolHome 'tools\hvigor\bin'),
    (Join-Path $toolHome 'tools\node'),
    (Join-Path $toolHome 'sdk\default\openharmony\toolchains'),
    (Join-Path $toolHome 'sdk\default\hms\toolchains'),
    (Join-Path $toolHome 'tools\emulator')
)
$existing = $env:Path -split ';' | Where-Object { $_ -ne '' }
$env:Path = (($pathEntries + $existing) | Select-Object -Unique) -join ';'
