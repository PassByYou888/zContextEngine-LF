param(
  [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
  [string]$OutDir = ''
)
$ErrorActionPreference = 'Stop'
if (-not $OutDir) { $OutDir = Join-Path $RepoRoot 'dist\武侠江湖-独立运行包-v1.0.5' }
New-Item -ItemType Directory -Force $OutDir | Out-Null

$gameDir = Join-Path $RepoRoot 'games\wuxia-jianghu'
$cli = Join-Path $RepoRoot 'bin\zcontext_cli.exe'
$runner = Join-Path $RepoRoot 'bin\zcontext_runner.exe'
$web = Join-Path $RepoRoot 'bin\zcontext_web.exe'
$webIndex = Join-Path $RepoRoot 'apps\zcontext-web\web\index.html'
$pkg = Join-Path $RepoRoot 'out\wuxia-jianghu.ctxpkg'
$gameResources = Join-Path $gameDir 'resources'

Write-Host '[1/5] 打包游戏工程为 .ctxpkg ...'
Push-Location $RepoRoot
& $cli pack $gameDir $pkg | Out-Null
Pop-Location
if (-not (Test-Path $pkg)) { throw 'ctxpkg build failed' }
if (-not (Test-Path $gameResources)) { throw 'game resources not found' }

$resourceFiles = @()
Get-ChildItem -LiteralPath $gameResources -Recurse -File | Sort-Object FullName | ForEach-Object {
  $relName = $_.FullName.Substring($gameDir.Length + 1).Replace('\', '/')
  $resourceFiles += @{ Name = $relName; Path = $_.FullName }
}
if ($resourceFiles.Count -eq 0) { throw 'game resources are empty' }
Write-Host ("  resources embedded: {0} files" -f $resourceFiles.Count)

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

Write-Host '[2/5] 生成内置单文件载荷的 EXE ...'
$deskOut = Join-Path $OutDir '武侠江湖-桌面版.exe'
$webOut = Join-Path $OutDir '武侠江湖-Web服务.exe'
Build-EmbeddedExe $runner $deskOut (@(
  @{ Name = 'zcontext_runner.exe'; Path = $runner },
  @{ Name = 'wuxia.ctxpkg'; Path = $pkg }
) + $resourceFiles) | Out-Null
Build-EmbeddedExe $web $webOut (@(
  @{ Name = 'zcontext_web.exe'; Path = $web },
  @{ Name = 'wuxia.ctxpkg'; Path = $pkg },
  @{ Name = 'web/index.html'; Path = $webIndex }
) + $resourceFiles) | Out-Null

$readmePath = Join-Path $OutDir '使用说明.txt'
$readmeText = @'
《武侠江湖 · 独立运行包》使用说明（Windows 64 位）

一、目录里有什么
- 武侠江湖-桌面版.exe：电脑上直接玩，双击即可，已内置图片/视频/音频资源。
- 武侠江湖-Web服务.exe：在本机启动 Web 服务，手机连同一 Wi-Fi 后用浏览器玩，已内置图片/视频/音频资源。
- SHA256SUMS.txt：文件校验值。

二、桌面版怎么玩
1. 双击“武侠江湖-桌面版.exe”。
2. 会直接进入游戏，不需要安装，不需要命令行，也不需要手动解压资源。
3. 桌面版采用 1180×780 宽屏界面：左侧状态栏、中间场景与任务、右侧行动栏；右上角可切换“浅色/深色”主题，也可开关音效。
4. 背景音乐（BGM）与动作音效分开混音，可同时播放；点击“♪ 音效开/关”可一键静音或恢复。
5. 关闭游戏窗口即退出。
6. 本轮玩法规则：所有选择界面最多 6 项（推荐 ≤5 项）；小游戏每题都有明确题干与固定答案按钮，15 秒（打地鼠 10 秒）未操作会自动采用默认答案并提示；战斗为实时回合制（每回合 8 秒，超时自动执行默认动作，整场 42 秒强制收场）；每个战斗/小游戏章节 60 秒总时限，到点自动返回出发场景。
7. 顶栏可切换「浅色/深色」主题与 5 套界面皮肤；「历史」按钮可开启点击历史，记录每次点击并导出 JSON，用于专家系统或交给 AI 分析。

三、手机 Web 版怎么玩
1. 先把手机和电脑连接到同一个局域网 / Wi-Fi。
2. 双击“武侠江湖-Web服务.exe”，会弹出一个黑色控制台窗口，这是正常的。
3. 保持这个黑窗口不要关闭；窗口里会显示：
   Phone / LAN URL : http://192.168.x.x:8090/   ← 手机浏览器打开这个地址
   Local URL       : http://127.0.0.1:8090/     ← 电脑浏览器打开这个地址
4. 手机浏览器输入窗口里的 Phone / LAN URL 即可开玩。
5. 如果 8090 端口已被占用，程序会自动改用 8091、8092……，以窗口实际打印的端口为准。
5.1 手机端推荐点右上角“全屏沉浸阅读”；全屏模式下顶部和底部栏自动隐藏，点选后立即收起选择层并反馈结果。
5.2 右上角「史」可开关/查看/导出点击历史；页面菜单可切换皮肤，全屏按钮与紧凑按钮适配手机触控。
5.3 存档：在游戏菜单打开“存档/读档”，输入名称后保存；存档文件保存在“武侠江湖-Web服务.exe”所在目录（名字.zctxsave），换手机或刷新页面后可输入同名读取。
5.4 模板（小游戏/战斗）只占屏幕下方数值区与按钮区，上方正文仍可滚动查看；点“✕ 退出”可随时返回。
5.5 图片与视频作为卷动卡片显示，卡片上不再叠加放大/音量/全屏等辅助按钮；点击视频画面可切换播放/暂停。
6. Windows 防火墙首次询问时，请选择“允许访问”（专用网络）。
7. 玩完关闭黑窗口即可停止服务；也可以在窗口内按 Ctrl+C。

四、常见问题
- 双击后被 Windows SmartScreen 提示：点“更多信息 → 仍要运行”；这是因为未做商业代码签名。
- 手机打不开：确认手机和电脑在同一 Wi-Fi；确认黑窗口还在；确认防火墙已允许；使用窗口里最新的 Phone / LAN URL。
- 不需要命令行；只有想手动指定端口时，才使用 --port=8090 这类可选参数。
- 首次运行会在 %LOCALAPPDATA%\ZContextEngine\embedded\ 释放内嵌资源，属于正常现象。
- 无法保存存档：请把“武侠江湖-Web服务.exe”放在有写入权限的普通文件夹（如桌面或 D 盘目录），不要放在只读目录。

五、版本
v1.0.5 · 2026-12-28（数值支持经典值/进度条/大圆饼/开关/自定义图片五种呈现；修复数值提示乱码；模板改为底部面板不遮挡正文并可随时退出；点击按钮即时高亮与提示；Web 命名存档写入服务同目录、桌面固定存档；修复皮肤切换；Web 图片/视频卡片去除辅助按钮；同步重新打包并做便携性回归）
'@
[System.IO.File]::WriteAllText($readmePath, $readmeText, (New-Object System.Text.UTF8Encoding($true)))

Write-Host '[3/5] 写入使用说明与校验值 ...'
$sumLines = @()
Get-ChildItem $OutDir -Filter '武侠江湖-*.exe' | Sort-Object Name | ForEach-Object {
  $hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  $sumLines += ("{0}  {1}" -f $hash, $_.Name)
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'SHA256SUMS.txt'), ($sumLines -join "`r`n") + "`r`n", (New-Object System.Text.UTF8Encoding($true)))

Write-Host '[4/5] 完成：'
Get-ChildItem $OutDir -Filter '武侠江湖-*.exe' | ForEach-Object {
  Write-Host ("  {0}  ({1:N1} MB)" -f $_.FullName, ($_.Length / 1MB))
}
Write-Host ("  使用说明: {0}" -f $readmePath)

Write-Host '[5/5] 便携性回归：复制到独立中文/空格目录，模拟全新 LOCALAPPDATA 运行 ...'
& (Join-Path $PSScriptRoot 'test_packaged_portability.ps1') `
  -PackageDir $OutDir `
  -DesktopExe $deskOut `
  -WebExe $webOut `
  -ResourceProbe @('img/inn.png', 'video/road_intro.mp4')
if ($LASTEXITCODE -ne 0) {
  throw '打包完成但便携性回归失败：复制后的桌面版/Web 服务版未能正常运行，禁止交付。'
}
Write-Host '[5/5] 便携性回归通过：桌面版与 Web 服务版复制到全新目录均可独立运行。'