$ErrorActionPreference = 'Stop'

$apiKeyConfigFile = Join-Path $PSScriptRoot 'api_keys.local.json'
if (-not (Test-Path -LiteralPath $apiKeyConfigFile -PathType Leaf)) {
  throw 'api_keys.local.json tidak ditemukan. Buat file lokal tersebut terlebih dahulu.'
}

$localConfig = Get-Content -LiteralPath $apiKeyConfigFile -Raw | ConvertFrom-Json
if ($null -eq $localConfig -or $localConfig -isnot [System.Management.Automation.PSCustomObject]) {
  throw 'api_keys.local.json harus berisi object JSON.'
}
$webDefines = [ordered]@{}
foreach ($property in $localConfig.PSObject.Properties) {
  if ($property.Name -ne 'SPORTMONKS_API_KEY') {
    $webDefines[$property.Name] = $property.Value
  }
}
$sportMonksToken = $localConfig.SPORTMONKS_API_KEY
$hasSportMonksToken = $sportMonksToken -is [string] -and -not [string]::IsNullOrWhiteSpace($sportMonksToken)
$webDefinesFile = Join-Path $env:TEMP ('touchline-web-defines-' + [guid]::NewGuid().ToString('N') + '.json')
$webDefinesJson = $webDefines | ConvertTo-Json -Compress -Depth 20
[System.IO.File]::WriteAllText($webDefinesFile, $webDefinesJson, [System.Text.UTF8Encoding]::new($false))

$proxyScript = Join-Path $PSScriptRoot 'tool\sportmonks_proxy.dart'
$proxyArguments = '"{0}" "{1}"' -f $proxyScript, $apiKeyConfigFile
$proxyProcess = $null
$flutterExitCode = 1

try {
  if ($hasSportMonksToken) {
    $proxyProcess = Start-Process -FilePath 'dart' -ArgumentList $proxyArguments `
      -WorkingDirectory $PSScriptRoot -PassThru -WindowStyle Hidden

    $proxyReady = $false
    for ($attempt = 0; $attempt -lt 40; $attempt++) {
      if ($proxyProcess.HasExited) {
        break
      }
      try {
        $response = Invoke-WebRequest -Uri 'http://127.0.0.1:8765/health' `
          -TimeoutSec 1 -UseBasicParsing
        if ($response.StatusCode -eq 200 -and $response.Content -eq 'touchline-sportmonks-proxy') {
          $proxyReady = $true
          break
        }
      }
      catch {
        Start-Sleep -Milliseconds 250
      }
    }
    if (-not $proxyReady) {
      throw 'Proxy SportMonks tidak siap. Periksa file konfigurasi dan port lokal 8765.'
    }
  }

  $dartDefineFileArgument = "--dart-define-from-file=$webDefinesFile"
  $flutterArguments = @('run', '-d', 'chrome', '--web-port=80')
  if ($hasSportMonksToken) {
    $flutterArguments += '--dart-define=SPORTMONKS_PROXY_URL=http://127.0.0.1:8765/sportmonks'
  }
  $flutterArguments += $dartDefineFileArgument
  & flutter @flutterArguments
  $flutterExitCode = $LASTEXITCODE
}
finally {
  if ($null -ne $proxyProcess -and -not $proxyProcess.HasExited) {
    Stop-Process -Id $proxyProcess.Id
  }
  if (Test-Path -LiteralPath $webDefinesFile -PathType Leaf) {
    Remove-Item -LiteralPath $webDefinesFile
  }
}

exit $flutterExitCode
