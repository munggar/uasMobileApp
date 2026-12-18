$ErrorActionPreference = 'Stop'
$apiKeyConfigFile = Join-Path $PSScriptRoot 'api_keys.local.json'
if (-not (Test-Path -LiteralPath $apiKeyConfigFile -PathType Leaf)) {
  throw 'api_keys.local.json tidak ditemukan. Buat konfigurasi Firebase client sesuai docs/LOCAL_API_KEY_SETUP.md.'
}
$localConfig = Get-Content -Raw -LiteralPath $apiKeyConfigFile | ConvertFrom-Json
$clientDefines = [ordered]@{}
foreach ($name in @(
  'TOUCHLINE_FIREBASE_API_KEY', 'TOUCHLINE_FIREBASE_WEB_APP_ID',
  'TOUCHLINE_FIREBASE_ANDROID_APP_ID', 'TOUCHLINE_FIREBASE_PROJECT_ID',
  'TOUCHLINE_FIREBASE_MESSAGING_SENDER_ID', 'TOUCHLINE_FIREBASE_AUTH_DOMAIN',
  'TOUCHLINE_FIREBASE_IOS_BUNDLE_ID', 'TOUCHLINE_STATS_WORKER_URL'
)) {
  $property = $localConfig.PSObject.Properties[$name]
  if ($null -ne $property -and $property.Value -is [string] -and $property.Value.Length -gt 0) {
    $clientDefines[$name] = $property.Value
  }
}
if (@('TOUCHLINE_FIREBASE_API_KEY', 'TOUCHLINE_FIREBASE_PROJECT_ID', 'TOUCHLINE_FIREBASE_MESSAGING_SENDER_ID') | Where-Object { -not $clientDefines.Contains($_) }) {
  throw 'Konfigurasi Firebase client belum lengkap. Provider API keys tidak boleh dimasukkan ke Flutter.'
}
$workerDirectory = Join-Path $PSScriptRoot 'cloudflare\stats-worker'
$workerProcess = $null
$workerStdout = $null
$workerStderr = $null
$clientDefinesFile = $null
$workerUrl = [string]$clientDefines['TOUCHLINE_STATS_WORKER_URL']
try {
  if ([string]::IsNullOrWhiteSpace($workerUrl)) {
    $footballDataKey = [string]$localConfig.FOOTBALL_DATA_API_KEY
    if ([string]::IsNullOrWhiteSpace($footballDataKey)) {
      throw 'FOOTBALL_DATA_API_KEY belum tersedia di api_keys.local.json; Worker lokal tidak dapat mengakses API.'
    }
    $workerUrl = 'http://localhost:8787'
    $nodeExecutable = (Get-Command node.exe -ErrorAction Stop).Source
    $workerStdout = Join-Path $env:TEMP ('touchline-worker-out-' + [guid]::NewGuid().ToString('N') + '.log')
    $workerStderr = Join-Path $env:TEMP ('touchline-worker-err-' + [guid]::NewGuid().ToString('N') + '.log')
    $workerProcess = Start-Process -FilePath $nodeExecutable `
      -ArgumentList 'src/dev_server.js' `
      -WorkingDirectory $workerDirectory `
      -WindowStyle Hidden -PassThru `
      -RedirectStandardOutput $workerStdout -RedirectStandardError $workerStderr
    $deadline = [DateTime]::UtcNow.AddSeconds(30)
    $ready = $false
    while ([DateTime]::UtcNow -lt $deadline -and -not $ready) {
      if ($workerProcess.HasExited) {
        $details = if (Test-Path -LiteralPath $workerStderr) { Get-Content -Raw -LiteralPath $workerStderr } else { '' }
        throw "Local Worker failed to start. $details"
      }
      $tcp = [System.Net.Sockets.TcpClient]::new()
      try {
        $tcp.Connect('127.0.0.1', 8787)
        $ready = $true
      } catch {
        Start-Sleep -Milliseconds 250
      } finally {
        $tcp.Dispose()
      }
    }
    if (-not $ready) { throw 'Local Worker tidak siap pada port 8787.' }
  }
  $clientDefines['TOUCHLINE_STATS_WORKER_URL'] = $workerUrl
  $clientDefinesFile = Join-Path $env:TEMP ('touchline-client-defines-' + [guid]::NewGuid().ToString('N') + '.json')
  [System.IO.File]::WriteAllText($clientDefinesFile, ($clientDefines | ConvertTo-Json -Depth 3))
  & flutter run -d chrome --web-hostname=localhost --web-port=80 "--dart-define-from-file=$clientDefinesFile"
  exit $LASTEXITCODE
} finally {
  if ($clientDefinesFile -and (Test-Path -LiteralPath $clientDefinesFile)) {
    Remove-Item -LiteralPath $clientDefinesFile -Force
  }
  if ($null -ne $workerProcess -and -not $workerProcess.HasExited) {
    Stop-Process -Id $workerProcess.Id -Force
    Wait-Process -Id $workerProcess.Id -Timeout 10 -ErrorAction SilentlyContinue
  }
  foreach ($logFile in @($workerStdout, $workerStderr)) {
    if ($logFile -and (Test-Path -LiteralPath $logFile)) {
      Remove-Item -LiteralPath $logFile -Force
    }
  }
}
