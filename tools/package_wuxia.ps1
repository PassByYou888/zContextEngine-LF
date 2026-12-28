param(
  [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
  [string]$OutDir = ''
)
$ErrorActionPreference = 'Stop'
if (-not $OutDir) { $OutDir = Join-Path $RepoRoot 'dist' }
New-Item -ItemType Directory -Force $OutDir | Out-Null

$gameDir = Join-Path $RepoRoot 'games\wuxia-jianghu'
$cli = Join-Path $RepoRoot 'bin\zcontext_cli.exe'
$runner = Join-Path $RepoRoot 'bin\zcontext_runner.exe'
$web = Join-Path $RepoRoot 'bin\zcontext_web.exe'
$webIndex = Join-Path $RepoRoot 'apps\zcontext-web\web\index.html'
$pkg = Join-Path $RepoRoot 'out\wuxia-jianghu.ctxpkg'

Write-Host '[1/3] 打包游戏工程为 .ctxpkg ...'
Push-Location $RepoRoot
& $cli pack $gameDir $pkg | Out-Null
Pop-Location
if (-not (Test-Path $pkg)) { throw 'ctxpkg build failed' }

function Build-EmbeddedExe([string]$StubPath, [string]$OutPath, $Files) {
  $stub = [System.IO.File]::ReadAllBytes($StubPath)
  $ms = New-Object System.IO.MemoryStream
  $bw = New-Object System.IO.BinaryWriter($ms)
  $bw.Write($stub)
  $start = [uint64]$stub.Length
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes('ZCTXPK01'))
  $bw.Write([uint32]$Files.Count)
  foreach ($f in $Files) {
    $nameBytes = [System.Text.Encoding]::UTF8.GetBytes($f.Name)
    $bw.Write([uint32]$nameBytes.Length)
    $bw.Write($nameBytes)
    $data = [System.IO.File]::ReadAllBytes($f.Path)
    $bw.Write([uint64]$data.Length)
    $bw.Write($data)
  }
  $size = [uint64]($ms.Length - $start)
  $bw.Write($start)
  $bw.Write($size)
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes('ZCTXEMB1'))
  $bw.Flush()
  [System.IO.File]::WriteAllBytes($OutPath, $ms.ToArray())
  $bw.Dispose(); $ms.Dispose()
}

Write-Host '[2/3] 生成内置单文件载荷的 EXE ...'
$deskOut = Join-Path $OutDir '武侠江湖-桌面版.exe'
$webOut = Join-Path $OutDir '武侠江湖-Web服务.exe'
Build-EmbeddedExe $runner $deskOut @(
  @{ Name = 'zcontext_runner.exe'; Path = $runner },
  @{ Name = 'wuxia.ctxpkg'; Path = $pkg }
) | Out-Null
Build-EmbeddedExe $web $webOut @(
  @{ Name = 'zcontext_web.exe'; Path = $web },
  @{ Name = 'wuxia.ctxpkg'; Path = $pkg },
  @{ Name = 'web/index.html'; Path = $webIndex }
) | Out-Null

Write-Host '[3/3] 完成：'
Get-ChildItem $OutDir -Filter '武侠江湖-*.exe' | ForEach-Object {
  Write-Host ("  {0}  ({1:N1} MB)" -f $_.FullName, ($_.Length / 1MB))
}