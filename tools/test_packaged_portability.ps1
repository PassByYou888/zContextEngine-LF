param(
  [Parameter(Mandatory = $true)][string]$PackageDir,
  [Parameter(Mandatory = $true)][string]$DesktopExe,
  [Parameter(Mandatory = $true)][string]$WebExe,
  [string[]]$ResourceProbe = @(),
  [switch]$KeepTemp
)

# Packaged portability regression:
# Copy the standalone desktop/web EXEs to a fresh directory (CJK + spaces),
# point LOCALAPPDATA at an empty directory to simulate a clean machine, then
# start both EXEs from the copied location and verify they work without the repo.

$ErrorActionPreference = 'Stop'
$script:exitCode = 0
$script:webProc = $null
$script:deskProc = $null
$script:tempRoot = ''

# 兼容通过 powershell -File 传入时数组被整段字符串化（如 "'a','b'"）的情况
$ResourceProbe = @($ResourceProbe | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().Trim("'`"") } | Where-Object { $_ -ne '' })

function Write-Step([string]$msg) { Write-Host ("[portable-test] " + $msg) }
function Throw-Test([string]$msg) { throw $msg }

function Get-FreeTcpPort {
  $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
  $listener.Start()
  try { return ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port }
  finally { $listener.Stop() }
}

function Stop-Proc($proc) {
  if ($null -eq $proc) { return }
  try {
    if (-not $proc.HasExited) {
      [void]$proc.CloseMainWindow()
      Start-Sleep -Milliseconds 600
      if (-not $proc.HasExited) { $proc.Kill() }
      [void]$proc.WaitForExit(3000)
    }
  } catch {}
}

function New-ChildStartInfo([string]$exePath, [string]$workDir, [string]$localAppData, [string]$arguments = '') {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exePath
  $psi.WorkingDirectory = $workDir
  $psi.UseShellExecute = $false
  if ($arguments) { $psi.Arguments = $arguments }
  $psi.EnvironmentVariables['LOCALAPPDATA'] = $localAppData
  return $psi
}

try {
  if (-not (Test-Path -LiteralPath $PackageDir)) { Throw-Test "PackageDir not found: $PackageDir" }
  if (-not (Test-Path -LiteralPath $DesktopExe)) { Throw-Test "DesktopExe not found: $DesktopExe" }
  if (-not (Test-Path -LiteralPath $WebExe)) { Throw-Test "WebExe not found: $WebExe" }

  $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("zctx_portable_" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
  $copyDir = Join-Path $tempRoot ("copy dir with spaces " + [char]0x526F + [char]0x672C)
  $fakeLocalWeb = Join-Path $tempRoot 'fresh_local_web'
  $fakeLocalDesk = Join-Path $tempRoot 'fresh_local_desktop'
  New-Item -ItemType Directory -Force -Path $copyDir, $fakeLocalWeb, $fakeLocalDesk | Out-Null

  $deskName = [System.IO.Path]::GetFileName($DesktopExe)
  $webName = [System.IO.Path]::GetFileName($WebExe)
  $deskCopy = Join-Path $copyDir ("copy - " + $deskName)
  $webCopy = Join-Path $copyDir ("copy - " + $webName)
  Copy-Item -LiteralPath $DesktopExe -Destination $deskCopy
  Copy-Item -LiteralPath $WebExe -Destination $webCopy

  $srcHash = (Get-FileHash -LiteralPath $DesktopExe -Algorithm SHA256).Hash
  $copyHash = (Get-FileHash -LiteralPath $deskCopy -Algorithm SHA256).Hash
  if ($srcHash -ne $copyHash) { Throw-Test 'desktop copy hash mismatch' }
  $srcHash = (Get-FileHash -LiteralPath $WebExe -Algorithm SHA256).Hash
  $copyHash = (Get-FileHash -LiteralPath $webCopy -Algorithm SHA256).Hash
  if ($srcHash -ne $copyHash) { Throw-Test 'web copy hash mismatch' }
  Write-Step ("copied to fresh path: " + $copyDir)

  # ---- Web service from copied location ----
  $port = Get-FreeTcpPort
  Write-Step ("starting copied web service on port " + $port)
  $psi = New-ChildStartInfo -exePath $webCopy -workDir $copyDir -localAppData $fakeLocalWeb -arguments ("--port=" + $port)
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $script:webProc = New-Object System.Diagnostics.Process
  $script:webProc.StartInfo = $psi
  [void]$script:webProc.Start()
  $ready = $false
  for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 500
    if ($script:webProc.HasExited) { break }
    try {
      $health = Invoke-RestMethod ("http://127.0.0.1:" + $port + "/health") -TimeoutSec 2
      if ($null -ne $health) { $ready = $true; break }
    } catch {}
  }
  if (-not $ready) {
    $err = ''
    try { $err = $script:webProc.StandardError.ReadToEnd() } catch {}
    Throw-Test ("web service did not become ready; exited=" + $script:webProc.HasExited + " err=" + $err)
  }
  $index = Invoke-WebRequest ("http://127.0.0.1:" + $port + "/") -UseBasicParsing -TimeoutSec 5
  if ($index.StatusCode -ne 200 -or $index.Content.Length -lt 1000) { Throw-Test 'web index invalid' }
  $state = Invoke-RestMethod ("http://127.0.0.1:" + $port + "/api/state") -TimeoutSec 5
  if (-not $state.title) { Throw-Test 'web state has no title' }
  if (@($state.choices).Count -lt 1) { Throw-Test 'web state has no choices' }
  [void](Invoke-RestMethod ("http://127.0.0.1:" + $port + "/api/history") -Method Post -ContentType 'application/json' -Body '{"action":"on"}' -TimeoutSec 5)
  $click = Invoke-RestMethod ("http://127.0.0.1:" + $port + "/api/click") -Method Post -ContentType 'application/json' -Body '{"type":"choice","index":0}' -TimeoutSec 5
  if (-not $click.ok) { Throw-Test 'web choice click failed' }
  Start-Sleep -Milliseconds 500
  $history = Invoke-RestMethod ("http://127.0.0.1:" + $port + "/api/history") -TimeoutSec 5
  if (@($history.events).Count -lt 1 -and [int]$history.count -lt 1) { Throw-Test 'web click history not recorded' }
  foreach ($probe in $ResourceProbe) {
    $encoded = ($probe -split '/' | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
    $url = "http://127.0.0.1:$port/res/$encoded"
    $isVideo = $probe.ToLowerInvariant().EndsWith('.mp4')
    if ($isVideo) {
      # HttpWebRequest.AddRange 可正确设置受保护 Range 请求头（Invoke-WebRequest 会拒绝 Range 键）
      $req = [System.Net.HttpWebRequest]::Create($url)
      $req.AddRange(0, 99)
      $req.Timeout = 10000
      $resp = $null
      try {
        $resp = $req.GetResponse()
        $code = [int]$resp.StatusCode
      } catch {
        Throw-Test ("web video range request failed: " + $probe + " url=" + $url + " err=" + $_.Exception.Message)
      } finally {
        if ($null -ne $resp) { $resp.Close() }
      }
      if ($code -ne 206) { Throw-Test ("web video range failed: " + $probe + " code=" + $code) }
    } else {
      try {
        $resp = Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 10
      } catch {
        Throw-Test ("web resource request failed: " + $probe + " url=" + $url + " err=" + $_.Exception.Message)
      }
      if ($resp.StatusCode -ne 200) { Throw-Test ("web resource failed: " + $probe) }
    }
  }
  $extractedWeb = @(Get-ChildItem -LiteralPath $fakeLocalWeb -Recurse -File -ErrorAction SilentlyContinue)
  if (@($extractedWeb | Where-Object { $_.Extension -eq '.ctxpkg' }).Count -lt 1) { Throw-Test 'web embedded ctxpkg not extracted' }
  Write-Step ("web PASS: title=" + $state.title + ", choices=" + @($state.choices).Count + ", extracted=" + $extractedWeb.Count)
  Stop-Proc $script:webProc

  # ---- Desktop app from copied location ----
  Write-Step 'starting copied desktop app'
  $psi = New-ChildStartInfo -exePath $deskCopy -workDir $copyDir -localAppData $fakeLocalDesk
  $script:deskProc = New-Object System.Diagnostics.Process
  $script:deskProc.StartInfo = $psi
  [void]$script:deskProc.Start()
  $hasWindow = $false
  for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 500
    $script:deskProc.Refresh()
    if ($script:deskProc.HasExited) { break }
    if ($script:deskProc.MainWindowHandle -ne 0) { $hasWindow = $true; break }
  }
  if (-not $hasWindow -or $script:deskProc.HasExited) { Throw-Test 'desktop app window did not appear' }
  Start-Sleep -Seconds 3
  $script:deskProc.Refresh()
  if ($script:deskProc.HasExited) { Throw-Test 'desktop app exited shortly after start' }
  if (-not $script:deskProc.Responding) { Throw-Test 'desktop app not responding' }
  $extractedDesk = @(Get-ChildItem -LiteralPath $fakeLocalDesk -Recurse -File -ErrorAction SilentlyContinue)
  if (@($extractedDesk | Where-Object { $_.Extension -eq '.ctxpkg' }).Count -lt 1) { Throw-Test 'desktop embedded ctxpkg not extracted' }
  if ($extractedDesk.Count -lt 3) { Throw-Test 'desktop embedded resources not extracted' }
  Write-Step ("desktop PASS: title=" + $script:deskProc.MainWindowTitle + ", extracted=" + $extractedDesk.Count)
  Stop-Proc $script:deskProc

  Write-Step 'ALL PASS'
} catch {
  $script:exitCode = 1
  Write-Host ("[portable-test] FAIL: " + $_.Exception.Message)
} finally {
  Stop-Proc $script:webProc
  Stop-Proc $script:deskProc
  if (-not $KeepTemp -and $script:tempRoot -and (Test-Path -LiteralPath $script:tempRoot)) {
    try { Remove-Item -LiteralPath $script:tempRoot -Recurse -Force -ErrorAction SilentlyContinue } catch {}
  }
}
exit $script:exitCode