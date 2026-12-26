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

## 8. 编辑器（`apps/zcontext-editor/`）

### 8.1 窗体与布局

- 主窗体 1440×900，最小 1180×720，`Microsoft YaHei UI`，正文 12pt（`Font.Height=-16`），`Application.Scaled := False`。
- 顶部品牌条：标题“Z Context 对话引擎编辑器”、副标题“数据驱动的文本对话 · v2 工程 · Z.PascalScript”、右侧当前工程目录名（只显示末级目录，不显示盘符路径）。
- 工具条：`打开工程 / 保存 / 应用修改 / 重新载入 / 验证 / 打包 / 运行预览`，右侧为保存状态标签（未加载工程 / 已保存 / 已修改，未保存）。
- 左侧工程结构面板（宽 384）：`TTreeView` 显示工程信息、剧情节点、任务、数值模块、脚本库、资源文件；底部两行按钮：`添加节点 / 添加任务 / 添加数值`、`添加脚本 / 添加资源 / 删除选中`。
- 右侧 `TPageControl` 三页：
  - `对象属性`：选中标题、名称/文本、符号/入口/跳转等字段、标记复选框、正文/说明多行框；按对象类型显示对应字段并动态改标签文案。
  - `脚本`：`启用脚本 Active`、脚本符号名、说明文字、等宽字体代码编辑框；脚本库单元直接显示 PascalScript 单元源码。
  - `校验日志`：校验摘要 + 只读日志框（错误/提示分行）。
- 底栏 `TStatusBar`：显示加载/保存/添加/删除/打包/运行预览结果。

### 8.2 点击路径

1. 启动：`zcontext_editor.exe`，或 `zcontext_editor.exe <v2工程目录>` 直接载入；打开后默认选中首个 `Interactive` 章节节点。
2. 查看/编辑对象：在左侧树点选工程信息、节点、任务、数值、脚本库单元或资源；右侧自动填入属性与脚本。
3. 应用修改：点“应用修改”写回内存模型（状态变“已修改，未保存”）；切换树节点时也会先自动应用，失败则回退选择。
4. 保存/重载：点“保存”写 `project.json` 并重建树保持选择；点“重新载入”从磁盘重新读取（未保存时先确认）。
5. 增删对象：选中节点后点对应“添加…”按钮；删除选中节点/任务/数值/脚本单元需确认，根节点与任务根不可删。
6. 验证与打包：点“验证”切到校验日志页；点“打包”先校验，通过后选择 `.ctxpkg` 输出路径。
7. 运行预览：点“运行预览”自动保存未保存修改并启动同目录 `zcontext_runner.exe` 打开当前工程。

### 8.3 截图与复验

- `docs/screenshots/editor_light.png`：载入《我是大老板中文版》，显示工程树前两层、选中“序章”交互节点的属性页（章节标题、ID、类、可见文本索引、正文）。
- 复验结论：标题/属性/正文/按钮/树节点中文显示正常；正文 12pt；标签与输入框无重叠；复选框文案已缩短为中文短标签，无截断；右侧三页签可见；树和文本区可滚动；界面不显示盘符/机器名/用户名。

### 8.4 自动化 smoke 覆盖

- `tests/editor_smoke`：无头核心测试 5 样本加载/校验、增删节点/任务/数值/脚本、保存重载、打包非空全部 PASS。
- `zcontext_editor.exe --smoke <工程目录> [--smoke-save] [--result=<txt>]`：验证树构建、默认选中章节、节点文本/脚本代码/数值名称编辑回写、项目与任务属性读取、校验日志；`--smoke-save` 在临时副本上验证含中文的节点标题与正文 `OriginText` 保存重载一致。5 样本全部 `RESULT: PASS`。

### 8.5 已知约束

- 节点 ID 允许直接修改，批量改 ID 时不会自动重写其他节点的 `jump`/`entry` 引用，需用“验证”发现失效路径后手工修正。
- `Task.UserVariants` 与 `Task.Log` 当前只保留在模型中，属性页暂不直接编辑。
- 树节点超过 8 个可见选项等运行器约束仍在运行器侧处理；编辑器不限子节点数量。
- 编辑器当前只有浅色主题（运行器有浅/深色切换）；标签/输入框位置为固定网格，不同类型对象切换时隐藏未用行会留下空白间隔。