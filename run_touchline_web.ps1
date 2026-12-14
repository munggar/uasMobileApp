$ErrorActionPreference = 'Stop'

$apiKeyConfigFile = Join-Path $PSScriptRoot 'api_keys.local.json'
if (-not (Test-Path -LiteralPath $apiKeyConfigFile -PathType Leaf)) {
  throw 'api_keys.local.json tidak ditemukan. Buat file lokal tersebut terlebih dahulu.'
}

$dartDefineFileArgument = "--dart-define-from-file=$apiKeyConfigFile"
& flutter run -d chrome --web-port=80 $dartDefineFileArgument
exit $LASTEXITCODE
