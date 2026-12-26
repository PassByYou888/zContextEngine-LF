# 运行器 UI 设计说明（zcontext-runner / M2-b）

日期：2026-12-26
状态：M2-b 通用运行器（Lazarus/FPC LCL 标准控件，`.lfm + .pas` 文本设计）

## 1. 定位

通用文本对话引擎的桌面运行器：加载 v2 工程目录（`project.json` + `resources/` + 脚本）或 `.ctxpkg` 游戏包，显示场景文本、选项按钮、数值模块、任务与事件日志，支持点击推进与状态存档/读档。

## 2. 窗体清单与布局

- 窗体：`TMainForm`，`apps/zcontext-runner/` 下 `.lfm + .pas` 成对实现。
- 设计尺寸：1280×860；最小约束 1080×720；96 DPI 像素直出（`Application.Scaled := False`）。
- 字体：`Microsoft YaHei UI`；正文 `Font.Height=-16`（12pt，独立 Demo 正文 ≥12pt）。
- 顶部品牌区 `TopPanel`：高 68；`LblBrand` `Font.Height=-23`；副标题 `LblSource` `-13`。
- 工具条 `ToolPanel`：高 52；按钮高 32：打开工程 112、打开游戏包 132、存档 88、读档 88，等距排列。
- 工具条右侧：`ChkDark` 深色主题；`LblPath` 只显示工程/包名称（不显示盘符与绝对路径）。
- 左栏 `LeftPanel`：宽 760；`LblSceneTitle` `-19`；`MemoScene` 只读场景文本 `-16`；底部 8 个预声明 `ChoiceBtn0..7`（360×44，两列四行等距），运行期只切 `Visible/Caption/Enabled`。
- 右栏 `RightPanel`：宽约 500；`ListNumbers` 数值模块列表（双击或点“执行选中数值动作”）；`ListTasks` 任务列表；`MemoLog` 事件日志（保留最近 120 条）。
- 状态栏 `StatusBar`：高 26；显示标题、选项数、数值数、任务数、脚本调用次数、载入/存档/读档结果。
- 对话框：`DlgOpenProject`（目录选择）、`DlgOpenPackage`（`.ctxpkg`）、`DlgSaveState`（存档）、`DlgOpenState`（读档）。
- 定时器：`TimerPulse` 250ms 推进引擎时间与刷新界面；`TimerSmoke` 200ms 用于自动 smoke 退出。

## 3. 主题与颜色

- 默认浅色：背景 `$F5F5F5`，卡片白，文字深灰 `$202020`。
- 可切深色：背景 `$202020`，卡片/输入区 `$2B2B2B`，文字 `$E8E8E8`；选项按钮保持浅底黑字，保证对比度。
- 颜色只通过 `Color / Font.Color` 语义属性切换，由 `ChkDarkChange → ApplyTheme` 统一应用。

## 4. 点击路径

1. 启动：`zcontext_runner.exe`（空状态提示“就绪：请点击打开工程或打开游戏包”）；或 `zcontext_runner.exe <v2工程目录>` 直接载入。
2. 打开作品：点“打开工程”选 v2 目录，或点“打开游戏包”选 `.ctxpkg` → `LoadPathAndRefresh` → 顶部标题变“Z Context 运行器 - <作品名>”，场景/选项/数值/任务/日志刷新。
3. 推进剧情：点击下方选项按钮 → `ChoiceBtnClick` → `ClickChoice(i)` → 刷新全部面板。
4. 数值动作：在“数值模块”列表选中一项，双击列表或点“执行选中数值动作” → `NumberClick(i)`。
5. 存档/读档：点“存档”选保存路径 → `SaveState`；点“读档”选状态文件 → `LoadState`，成功时场景与数值恢复一致。
6. 主题：勾选/取消“深色主题”即时切换并重绘。

## 5. 视觉复验与 screenshot 清单

真实运行截图（纯窗口内容，由 `PrintWindow` 截取目标窗口，不使用全桌面截图）：

- `docs/screenshots/runner_light.png`：浅色主窗，载入《我是大老板中文版》初始场景；左侧场景/选项、右侧数值/任务/日志、顶部工具条、底栏均可见。
- `docs/screenshots/runner_dark.png`：勾选“深色主题”后的同一界面；面板/文本区/日志均切深色，文字清晰可读。

复验结论：正文 12pt 可读；标题、提示、状态栏无截断；选项按钮两列等距、文字完整；数值列表和日志区可滚动；界面中只显示作品名称，不暴露盘符/机器名/用户名；深色下无白底残留或白边（列表/输入区边框为系统控件原生边框）。

## 6. 自动化 smoke 覆盖

`zcontext_runner.exe --smoke <v2工程目录|.ctxpkg> [--steps=N] [--save=<state>] [--result=<txt>]`：

- 载入断言：`load=OK`、标题非空、场景长度 > 0、选项/数值/任务数量输出；
- 推进断言：循环点击第一个可见选项 N 步，记录 `calls`；
- 数值动作：自动触发 `NumberClick(0)`；
- 存读档：`--save` 时保存状态并立即回读，断言场景文本不变；
- 脚本断言：有脚本的作品 `calls > 0`；
- 结果：写入 `RESULT: PASS/FAIL` 与 `fails=N`，进程自动退出。

已验证 5 个真实样本（`yeren / wukong / jp / en / imbigboss`）各 20 步 + 存档读档全部 `RESULT: PASS fails=0`；无头会话层 `tests/runner_smoke` 同步回归 5 样本 + `.ctxpkg`。

## 7. 已知约束

- 选项按钮为预声明的 8 个；若某步可见选项超过 8 个，状态栏提示“当前仅显示前 8 个”。
- 当前 `.lpi` 的搜索路径包含本机 CoreLibrary / Z.PascalScript 位置（pmmake 会丢弃跨卷相对路径）；自包含 `dep/` 与可移植 `.lpi` 在 M4 补齐。
- Windows/LazUtils 首次 `WideCompareText` 调用存在一次性的系统错误码异常，已在 `zcontext_runner.lpr` 启动时预热吞掉一次，后续比较正常。