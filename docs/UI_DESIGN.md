# 运行器与编辑器 UI 设计说明

日期：2026-12-27
状态：M2-b 通用运行器 + M6 对话引擎编辑器（全汉化；回归 Windows 原生单主题；上下文预览上下双窗；非模态多窗口属性/脚本编辑；SynEdit 脚本编辑 + 官方 IntelliSense 成员补全/签名提示/声明跳转/悬停声明/符号搜索 + 语法错误原始行定位；Lazarus/FPC LCL 标准控件，`.lfm + .pas` 成对文本设计）

## 1. 运行器定位与窗体

通用文本对话引擎的桌面运行器：加载 v2 工程目录（`project.json` + `resources/` + 脚本）或 `.ctxpkg` 游戏包，显示场景文本、选项按钮、数值模块、任务与事件日志，支持点击推进、任务详情查看、重新开始、关于作品与状态存档/读档。

- 窗体：`TMainForm`，`apps/zcontext-runner/` 下 `zcontext_runner.main.lfm + .pas` 成对实现。
- 设计尺寸：1280×860；最小约束 1080×720；96 DPI 像素直出（`Application.Scaled := False`）。
- 字体：`Microsoft YaHei UI`；正文 `Font.Height=-16`（12pt，独立 Demo 正文不小于 12pt）。
- 顶部品牌区 `TopPanel`：高 68；`LblBrand` `Font.Height=-23`；副标题 `LblSource` 随窗口宽度伸缩。
- 工具条 `ToolPanel`：高 52；按钮：打开工程、打开游戏包、存档、读档、重新开始、关于作品，右侧为“深色主题”复选框与仅显示末级工程/包名的 `LblPath`。
- 主工作区 `WorkPanel`：使用对齐布局而不是固定坐标。
  - 左栏 `LeftPanel` 为 `alClient`，随窗口放大/缩小；`LblSceneTitle` 固定顶部，`MemoScene` 随高度伸缩，底部 `PanelChoices` 固定高 210。
  - 左右栏之间为 `SplitterRunner`（`alRight`，可拖动），右栏 `RightPanel` 为 `alRight`，默认宽 484。
  - `ScrollChoices` 是选项滚动容器；第一页 8 个预声明按钮 `ChoiceBtn1..8` 在 `.lfm` 中声明，选项超过 8 个时运行期按需追加 `TButton` 并启用纵向滚动；选项区按实际宽度均分为两列并在 `OnResize` 与每次刷新时重算位置，不再依赖不对称锚点。
- 右栏 `RightPanel`：`LayoutRightPanel` 在 `OnResize` 与刷新时按可用高度分配数值列表、任务列表和事件日志的高度，保证最小窗口下事件日志仍有可读高度，避免上下重叠或塌缩。
  - `ListNumbers` 数值模块列表：双击或点“执行选中数值动作”触发数值动作。
  - `ListTasks` 任务列表：点击任务或“任务（点击查看详情）”标题弹出任务详情，显示名称、状态、标记、说明与当前进度。
  - `MemoLog` 事件日志（保留最近 120 条）。
- 状态栏 `StatusBar`：显示标题、选项数、数值数、任务数、脚本调用次数以及载入/重新开始/存档/读档结果。
- 对话框：`DlgOpenProject`（目录选择）、`DlgOpenPackage`（`.ctxpkg`）、`DlgSaveState`、`DlgOpenState`。
- 定时器：`TimerPulse` 250ms 推进引擎时间与刷新界面；`TimerSmoke` 200ms 用于自动 smoke 退出。

## 2. 运行器主题与点击路径

- 默认浅色：背景 `$F5F5F5`，卡片白，文字深灰 `$202020`。
- 可切深色：背景 `$202020`，卡片/输入区 `$2B2B2B`，文字 `$E8E8E8`；选项按钮保持浅底黑字，保证对比度。
- 颜色通过 `Color / Font.Color` 语义属性切换，由 `ChkDarkChange → ApplyTheme` 统一应用。

点击路径：

1. 启动：`zcontext_runner.exe`（空状态提示“就绪：请点击打开工程或打开游戏包”）；或 `zcontext_runner.exe <v2工程目录|.ctxpkg>` 直接载入。
2. 打开作品：点“打开工程”选 v2 目录，或点“打开游戏包”选 `.ctxpkg` → `LoadPathAndRefresh` → 顶部窗口标题变“Z Context 运行器 - <作品名>”，场景/选项/数值/任务/日志刷新。
3. 推进剧情：点击选项区按钮（超过 8 个选项时在 `ScrollChoices` 内滚动）→ `ChoiceBtnClick` → `ClickChoice(i)` → 刷新全部面板。
4. 数值动作：在“数值模块”列表选中一项，双击列表或点“执行选中数值动作” → `NumberClick(i)`。
5. 任务详情：在任务列表点击一项，或点击“任务（点击查看详情）” → `TaskDetail(i)` 弹出任务信息。
6. 重新开始：点“重新开始”并确认 → 按当前 `SourceName` 重新加载作品，进度回到初始状态。
7. 关于作品：点“关于作品” → 显示标题、作者、网站、来源、欢迎信息、脚本引擎与当前状态计数。
8. 存档/读档：点“存档”选保存路径 → `SaveState`；点“读档”选状态文件 → `LoadState`，成功时场景与数值恢复一致。
9. 主题：勾选/取消“深色主题”即时切换并重绘。

## 3. 运行器视觉复验与截图

真实运行截图仅截取目标应用窗口自身内容（`PrintWindow`），不使用全桌面截图：

- `docs/screenshots/runner_light.png`：浅色主窗，载入 `demos/darkroom` 初始场景；顶部六按钮工具条、场景区、选项区、右侧数值/任务/日志与状态栏均可见。
- `docs/screenshots/runner_dark.png`：勾选“深色主题”后的同一界面；面板、文本区、日志均切深色，文字清晰可读。
- 已验证默认尺寸与最小约束尺寸（窗口外框约 1080×720）：面板无重叠，左右栏随窗口伸缩，按钮两列均分，右栏日志保持可读高度。

复验结论：正文 12pt 可读；标题、提示、状态栏无截断；选项按钮两列等分且滚动区按需显示滚动条；数值列表、任务列表与日志区可滚动；界面中只显示作品名称，不暴露盘符/机器名/用户名。

## 4. 运行器自动化 smoke 覆盖

`zcontext_runner.exe --smoke <v2工程目录|.ctxpkg> [--steps=N] [--save=<state>] [--result=<txt>]`：

- 载入断言：`load=OK`、标题非空、场景长度 > 0、选项/数值/任务数量输出；
- 推进断言：循环点击第一个可见选项 N 步，记录 `calls`；
- 数值动作：自动触发 `NumberClick(0)`；
- 存读档：`--save` 时保存状态并立即回读，断言场景文本不变；
- 脚本断言：有脚本的作品 `calls > 0`；
- 结果：写入 `RESULT: PASS/FAIL` 与 `fails=N`，进程自动退出。

已验证 5 个真实样本（`yeren / wukong / jp / en / imbigboss`）与 `demos/darkroom`；`darkroom` 存档读档与多选项（超过 8 项）滚动选项分支均 `RESULT: PASS fails=0`。

## 5. 运行器已知约束

- 选项超过 8 个时使用运行期追加按钮与纵向滚动，不再截断选项，也不再输出“仅显示前 8 个”的提示。
- Windows/LazUtils 首次 `WideCompareText` 调用存在一次性的系统错误码异常，已在 `zcontext_runner.lpr` 启动时预热吞掉一次，后续比较正常。

## 6. 编辑器（`apps/zcontext-editor/`）

### 6.1 定位与形态

编辑器升级为原生 IDE 工作台 **Z Context Studio**，仍保持 Windows 原生单主题、原生 `TMainMenu` / `TPanel` / `TLabel` / `TEdit` / `TCheckBox` / `TMemo` / `TBitBtn` / `TSpeedButton` / `TTreeView` / `TListView` / `TPageControl` / `TStatusBar` 控件，控件与布局继续以 `.lfm + .pas` 成对声明，图标统一来自 `ImagesTool`。界面全汉化，视觉参考 VS Code / Photoshop 等成熟工作台的「菜单栏 → 品牌与操作栏 → 工程标签条 → 左侧活动栏 + 工作区 → 可折叠输出面板 → 分段状态栏」层次，但不改变「Node 数据结构 + PascalScript 脚本运行」的编辑语义、字段与旧 Delphi 对齐关系。

保留旧 `TextGame Context Editor` 的核心体系：**六页内容 + `TTreeView` 上下文树 + 单击预览 + 双击/右键打开属性与脚本窗口**；`PageMain.ShowTabs` 关闭原生页签头，六页改由左侧活动栏切换；属性/脚本窗口仍是**非模态多窗口**，可同时打开多个节点互相参照，同一对象重复打开会置前复用。

### 6.2 主窗体与工作台布局

- **菜单栏与头栏**：原生 `TMainMenu`（文件、脚本、构建、视图、帮助）；`视图` 菜单提供「快速跳转... Ctrl+P」与「显示/隐藏输出面板」。顶部 54px 白底头栏左侧为 34×34 绿色 `Z` 品牌徽标 + `Z Context Studio` + 副标题「对话引擎编辑器 · 数据 + PascalScript」；右侧 `PanelQuickBar` 排列 6 个“图标 + 文字”快捷按钮「新建 / 打开 / 保存 / 校验 / 运行 / 打包」，`运行` 加粗；窗口宽 `< 1120` 时自动收缩为 6 个 34px 纯图标按钮并保留 `Hint`。
- **工程标签条**：头栏下方 38px 工程条显示项目识别色块（由工程标题计算）、`工程：标题 · 目录`、未保存状态 `● 未保存`，右侧显示快捷键提示 `Ctrl+P 跳转 · F5 校验 · F6 脚本 · F9 运行 · Ctrl+Space 补全`；窄窗口时切换为紧凑标题与短提示 `Ctrl+P 跳转 · F9 运行`。
- **快速跳转（Ctrl+P）**：新增原生模态对话框 `TQuickJumpDialog`（`zcontext_editor.quickjump.lfm + .pas`），主窗把当前工程的上下文节点、任务、数值模块、脚本库单元和资源文件包装为 `TQuickJumpItem`（含类型、名称、路径/摘要与正文/脚本检索文本），不修改工程数据结构。对话框顶部是搜索输入框与提示、中间 `TListView` 三列（类型 / 名称 / 路径·摘要）、底部计数摘要与「跳转 / 取消」；关键字按空格分词后做全部命中的大小写不敏感筛选，可检索名称、路径、类型、符号名、节点正文和脚本源码。输入框与结果列表共享 `↑/↓` 选择、`Enter` 跳转、`Esc` 取消，双击结果也可跳转；跳转后自动切到对应工作区页、展开祖先节点/定位列表项并刷新预览与状态栏（如 `已跳转：上下文节点 0:2:2:2`、`已跳转：任务 0:4:9`、`已跳转：数值模块 NM_mucai`）。
- **左侧活动栏**：72px 浅灰 `PanelActivity` 上排列 6 个 `TSpeedButton`（上下文 / 任务 / 数值 / 脚本库 / 资源 / 模块），图标 + 文字上下布局；当前页按钮 `Down=True` 且加粗，左侧 4px 蓝色竖条 `PaintActivityLine` 跟随；`PageMain.ShowTabs := False`，点击活动栏切换六页并刷新预览与状态栏。
- **六页工作区**：各页操作按钮统一为“图标 + 文字”动作按钮，树/列表标题栏浅灰蓝底并追加计数（如 `上下文结构 · 319 个节点`、`任务树 · 89 个任务`）。`上下文` 页左侧原生 `TreeContext`（类型颜色 + 18×18 图标徽标，保留旧编辑器 jump / popup jump / plan table / Introduce 后缀线索），右侧上方 `ListContextPreview` 两列字段（字段 / 值），下方只读 `TSynEdit` 节点脚本预览，中间由 `SplitterContextPreview` 分隔；`任务 / 数值 / 脚本库 / 资源文件` 页右侧预览头部显示 38×38 类型色块徽标（任 / 数 / 码 / 资），标题与 meta 分层；`模块信息` 页左侧白底「基本信息」、右侧浅灰底「欢迎语与许可信息」。
- **可折叠输出面板**：底部 `LogPanel` 高 148px、头部 34px，含标题「输出」、摘要 `LblLogSummary` 与右侧「清空」「收起面板 / 展开面板」按钮；`MemoLog` 白底 Consolas、自动换行、纵向滚动；验证失败/通过自动展开并更新摘要颜色（成功绿 / 失败红），也可通过视图菜单或按钮折叠到仅头部。
- **分段状态栏**：高 28px，4 个原生 `TStatusPanel` 分别显示当前选择状态、工程统计（节点 / 任务 / 数值 / 脚本 / 资源）、`v2 数据 · PascalScript`、快捷键提示；宽 `<1120` 隐藏中间段，`<900` 再隐藏提示段；切换六页后按当前页选中对象刷新首段状态，避免沿用上一页的状态文字。
- **单主题色板**：应用底 `RGB(240,243,248)`、表面白、次表面 `RGB(247,249,252)`、分割线 `RGB(222,228,237)`、弱化文字 `RGB(100,116,139)`，正文主色取自 `MakeEditorPalette(False).Text`；`LayoutResponsive` 继续处理 1100×700 最小窗口与 1440×900 默认窗口下的按钮、标题与提示压缩，确保无控件重叠或裁切。

### 6.3 属性/脚本编辑窗口与 SynEdit 脚本编辑器

- `TItemEditorDialog`（`zcontext_editor.itemdialog.lfm + .pas`）为**非模态窗口**，支持节点、任务、数值模块、脚本库单元四类对象；主窗用 `FItemEditors` 管理打开的窗口，呈阶梯偏移，重复打开同一对象时只置前不新建；关闭时从列表移除，切换/新建工程或删除对象前会先关闭窗口（有未应用修改时询问是否放弃）。
- 左侧属性区在原生 `TScrollBox` 内按旧 Delphi 编辑器思路动态显示字段，隐藏水平滚动条；字段使用原生 `TComboBox` / `TEdit` / `TCheckBox` / `TMemo` / `TListView`，保留全部旧字段（Root 入口、Interactive 的 OriginText / ActiveOriginTextIndex / VisibledTitle / PrintTriggerInfo、InteractiveSub 的 Detail / Jump / LinkTaskProgress / ActivePlanIndex / PlanJumpTable、PopupBack 的 Visible、Introduce 来源、任务 Flag / Name / StateInformation / 触发计数与状态、数值 SymbolName / Name / Origin / Current / Description 等）。具体对应旧编辑器专用控件：
  - **节点类型 / 任务类型**：使用 `CbClass`（`csDropDownList`）下拉框，不再用可编辑的 `TEdit`；节点可选 `Root / Container / Base / Interactive / InteractiveSub / InteractivePopupBack / Introduce`，任务可选 `!Base / ClockTimeBase`。切换类型时保留编号、文本、脚本内容并重新布局对应字段。
  - **节点选择器**：Root 的入口节点、InteractiveSub 的默认跳转节点、Introduce 的引导目标不再让用户手填路径，均通过 `EdNodePath`（只读，显示“标题 [路径]”，悬停提示完整类型与路径）+ `选择…` 按钮打开 `TNodePickerDialog`（`zcontext_editor.nodepicker.lfm + .pas`，`TTreeView` 列出全工程节点并挂载与主界面一致的 `TypeClassIcon` 节点类型图标列表，默认全部展开，支持双击、Enter 确认与 Esc 取消）。
  - **字段显隐对齐旧 Delphi 表单**：脚本区只在 `Root / Interactive / InteractiveSub / InteractivePopupBack / Introduce` 显示，`Base / Container / !Base` 隐藏整块脚本面板；`启用脚本 / 使用符号 / 符号名` 中“使用符号/符号名”只在 Interactive、InteractiveSub、InteractivePopupBack 显示，并由新增的 `ChkScriptUsedSymbol` 决定回写 `UsedSymbolName` 与 `SymbolName`；Root、Task、Number 不显示符号字段，`ApplyEdits` 不再误改其 `SymbolName/UsedSymbolName`；Task 的计时字段只在 `ClockTimeBase` 显示。
  - **Interactive 正文表（OriginTextTable）**：`ListViewContexts` 两列 `索引 / 正文首行`（`vsReport / ReadOnly / RowSelect / MultiSelect`），下方 `新增 / 删除 / 编辑` 按钮与红色 `当前正文索引`；新增默认带入当前 `OriginText` 内容，`TTextEditDialog`（`zcontext_editor.textdialog.lfm + .pas`）用于多行新增/编辑，双击列表行等同于编辑。
  - **InteractiveSub 计划跳转（PlanJumpTable）**：`ListViewPlan` 两列 `计划跳转目标 / 索引`，带复选框标记当前活动计划；下方 `添加 / 删除 / 编辑` 按钮与红色 `当前计划索引`（`-1` 表示无活动计划）。添加/编辑/双击均打开节点选择器；删除后自动重排索引；勾选“使用计划跳转”且列表为空时自动以默认跳转节点创建第 0 条。
  - **InteractiveSub 关联任务**：`CbLinkTask` 为 `csDropDownList`，第一项 `<无>` 写回 `-1`，其余项按任务树递归列出并写回任务 ID。
- 右侧脚本区使用 Lazarus 官方 **SynEdit**（`required package SynEdit`）：`TSynEdit` + `TSynFreePascalSyn` 语法高亮、行号、当前行/括号高亮、自动缩进、Tab 转空格、Consolas 16px；`zcontext_editor.itemdialog.lfm` 与 `zcontext_editor.main.lfm` 的 `TSynEdit` 均完整保存 `Keystrokes = <...>` 默认快捷键表（回车换行、上下左右与 Ctrl/Shift 选词、Home/End/PageUp/PageDown、Backspace/Delete、Ctrl+C/V/X/A/Z/Y、撤销重做、缩进/反缩进、标记与折叠等），避免运行时丢失功能键。
- 语法配色采用 Lazarus 内置 Delphi 方案（`ColorDelphi.xml` 的 Object Pascal 配置）：关键字与修饰符藏青加粗、注释绿色斜体、字符串与数字蓝色、编译指令青色、标识符与符号黑色、白底；由 `ConfigureDelphiPascalHighlighter` 统一配置编辑区与只读预览区的高亮器。
- 补全与签名统一接入官方 **ScriptEngine IntelliSense**（`dep/ScriptEngine/Z.PascalScript.IntelliSense.pas`，适配层 `apps/zcontext-editor/zcontext_editor.intellisense.pas`），不再维护手写静态成员表：
  - `TEditorIntelliSense.QueryMember` 调 `GetMemberCompletionAtPos`：自动把旧式脚本片段包装成临时单元（注入 `Game: TContextGameHost`、`Node/Task/NM` 等默认声明，支持 `Game.`、`Game.InterfaceEngine.`、`Game.Engine.`、`Game.NM_*`、`Node.` 等接收者），完整 unit 源码则用 `InsertDeclsIntoUnit` 在 `interface uses ...;` 后注入声明；SynEdit 的 UTF-8 字符列经 `CharColToByteCol` 转成引擎要求的字节列，最后清理 `A0/A1: ` 参数前缀。
  - `TEditorIntelliSense.QuerySignature` 调 `GetSignatureHelpAtPos`，返回标题、参数数组、当前参数索引、返回类型与重载计数；当前支持单行调用的 `(`、`,` 与方向键刷新。
  - `TEditorIntelliSense.QueryDeclaration` 调最新 `FindDeclarationAtPos`，把结果中的声明行号和字节列换算回编辑器原始脚本坐标；来自注入头部（`Game/Node/Task/NM` 包装或宿主类）的声明仍可展示 `KindName / Signature / UnitName`，但 `Jumpable=False`，不会跳到伪造行。
  - `TEditorIntelliSense.QuerySymbols` 调最新 `SearchSymbols`，覆盖当前脚本与 `uses` 单元中的过程/函数/变量/常量/类型/类与 record 成员，宿主/内置符号（无源码位置）排在后面且不可跳转；结果进入独立的符号搜索对话框。
  - IDE 导航交互（借鉴 `ScriptCompiler` 模板做法，保留本编辑器既有布局）：脚本区工具条新增“声明”“搜索”两个按钮；`F12` / `Ctrl+Click` / “声明”按钮跳到光标处标识符的声明，`Alt+←` 返回上一个脚本位置（最多 64 条历史），跳转不改写节点数据与脚本语义。鼠标悬停约 350ms 后在编辑区上方显示 `PanelHover/MemoHover` 声明浮层（`[类型] 限定名`、签名、单元/行/列、继承/静态/局部/重载标记），移出或输入时隐藏；`Ctrl+Shift+F` / “搜索”按钮打开 `TEditorSymbolSearchDialog`（`zcontext_editor.symbolsearch.lfm + .pas`，默认以光标所在单词为初始关键字），结果表按“类型 / 符号 / 签名·来源 / 位置”列出，`↑↓` 选择、`Enter` / 双击跳转、`Esc` 关闭。
  - `TSynCompletion` 仍作为补全容器：白底无立体边框、`LinesInWindow=11`、宽 420、隐藏拖动条；`CompletionPaintItem` 自绘条目（深灰名称 + 右侧灰色详情，选中行淡蓝 `RGB(216,233,247)`，过长详情截断加省略号）；因 `TSynCompletion` 的绘制画布宽度包含右侧垂直滚动条，右侧预留 20px 边距，避免详情被滚动条压住或在边缘硬截断。
  - 触发链：`EditorScriptChange` / `KeyUp` 用 `EditorLineHasMemberDot` 判断成员点号后经 30ms 定时器调用 `ecSynCompletionExecute`；`Ctrl+空格` 可手动触发；`UpdateSignatureHint` 在文本变化与光标/括号/逗号相关按键后调用 `QuerySignature` 并驱动签名浮窗。
- 调用提示：签名浮窗 `TSignHintForm`（标题“调用提示”，`FormStyle=fsStayOnTop`、`ShowInTaskBar=stNever`）已重写为 `TPaintBox` 自绘：白底、1px 灰边框、深灰标题与参数、当前参数淡蓝圆角底 + 深蓝加粗，支持重载 `1/N`，离屏位图精确计算宽度后按显示器工作区钳制位置（下方放不下时翻到光标上方），`Show` 后立即把焦点还给脚本编辑器，继续输入不丢光标。
- 语法检查：`F7` / “语法检查”按钮 / 修改后自动 lint 均调用 `CheckPascalScriptSource`；失败时从本地化报告解析“第 N 行”，旧脚本片段先经 `RewriteLegacyFragment` 加单元头、提取 var 区并把 `Game.NM_Fire` 等改写成 `HostGame().NM('NM_Fire')`，因此引擎报告的是改写后行号；`MapRewrittenLineToOriginal` 用规范化后的 LCS 行相似度加邻行上下文把错误行映射回编辑器原始行号，再把偏移应用到诊断报告与跳转行。手动 `F7` / 点击 `语法检查` 时由 `JumpToDiagnosticLine` 把光标移到该原始行、选中整行并滚动到可见区域，底部状态栏显示“已定位到第 N 行”；自动 lint 只刷新状态栏与错误行号，不抢光标和选区，避免输入过程中打断编辑；不再弹阻塞式错误框。脚本窗口打开时自动检查一次。
- 回写：`应用` 只写回内存并保持窗口打开，`确定` 写回后关闭，`取消` 放弃；有未应用修改关闭窗口时确认。回写后主窗刷新树/列表与预览。

### 6.4 编辑器点击路径

1. 启动：`bin\zcontext_editor.exe [工程目录]`；启动后可打开 `demos/darkroom/project.json`。
2. 切换工作区：点击左侧活动栏 `上下文 / 任务 / 数值 / 脚本库 / 资源 / 模块`；页面标题与状态栏随当前页刷新。
3. 快速跳转：在工程中按 `Ctrl+P` 或选择菜单 `视图 → 快速跳转...`，输入名称、路径、类型（如 `任务`、`数值`、`脚本库`、`资源`）或正文/脚本关键字，多词用空格分隔；`↑/↓` 选择结果，`Enter` 或双击跳转，`Esc` 取消。跳转自动切页并展开/选中目标（任务、数值、脚本库、资源同样适用）。
4. 浏览与预览：在 `上下文 / 任务 / 数值` 页单击树节点或列表项，右侧预览即时刷新；上下文页上方显示字段列表、下方显示只读脚本（无脚本时标题标注“该节点无脚本内容”）。
5. 打开编辑器窗口：双击节点/列表项，或选中后点页内 `属性` / `脚本` 按钮，或右键菜单；窗口非模态，可继续操作主窗或再双击另一节点打开第二个窗口并排参照。
6. 编辑脚本：在脚本区直接输入；输入 `.` 或按 `Ctrl+空格` 弹出补全；输入 `(` 弹出光标下方的调用签名浮窗并在页脚同步显示；`Ctrl+Click` 或 `F12`（或点“声明”）跳转到光标处声明，`Alt+←` 返回；`Ctrl+Shift+F`（或点“搜索”）搜索当前脚本及其 `uses` 单元符号并跳转；鼠标悬停标识符查看声明提示；按 `F7` 或点 `语法检查`，有错时自动定位并选中出错行；`应用` / `确定` 写回。
7. 顶部快捷条与输出面板：`新建 / 打开 / 保存 / 校验 / 运行 / 打包`；`运行` 调用同目录 `zcontext_runner.exe` 预览；`校验` 结果写入底部输出面板并同步状态栏与摘要，点击 `收起面板 / 展开面板` 或视图菜单可折叠/恢复输出区。

### 6.5 编辑器截图与复验

- `docs/screenshots/editor_compact.png`：IDE 工作台主窗口，载入 `悟空与牛魔王` 并通过快速跳转到上下文节点「下山」：54px 品牌头栏与图标+文字快捷按钮、38px 工程标签条（含 `Ctrl+P 跳转` 提示）、72px 左侧活动栏（上下文高亮）、上下文树自动展开并选中目标、右侧字段/脚本双窗预览、底部输出面板与四段状态栏（显示 `已跳转：上下文节点 0:2:2:2`）。
- `docs/screenshots/editor_task_workbench.png`：同一工程通过快速跳转到任务 `T_Battle` 后的「任务」页：活动栏高亮切换、任务树自动展开到 `0:4:9`、带「任」徽标的预览头与内容、底部输出面板与状态栏（`已跳转：任务 0:4:9`）。
- `docs/screenshots/quickjump.png`：`Ctrl+P` 快速跳转对话框，输入「下山」后从 520 个对象中筛出 4 项；三列 `类型 / 名称 / 路径·摘要`、底部计数与 `↑↓ 选择，Enter 跳转，Esc 取消` 提示、右下角「跳转 / 取消」按钮。
- `docs/screenshots/dialog_interactive_v3.png`：本轮 Interactive 节点属性/脚本编辑窗口：左侧属性字段与 `OriginTextTable` 图标按钮，右侧“启用脚本 / 使用符号 / 符号名”和图标化“代码补全 / 语法检查”，原生 Windows 单主题。
- `docs/screenshots/completion_popup.png`：输入 `Game.` 后官方 IntelliSense 返回的成员候选弹窗：白底、选中淡蓝、右侧灰色详情，详情已让出滚动条宽度并以省略号截断。
- `docs/screenshots/signature_popup.png`：输入 `Game.Engine.PostTextInfo(` 后的签名浮窗：白底深灰文字，当前参数 `String` 淡蓝圆角高亮。
- `docs/screenshots/editor_light.png`、`editor_dialog.png`、`editor_dialog_interactive.png`、`editor_completion.png`、`editor_signature.png`、`editor_syntax_check.png`：前期 SynEdit 里程碑与语法错误整行定位的历史截图。
- 实机复核（本轮 UI 改造 + 快速跳转）：载入 `悟空与牛魔王` 后 1440×900 主窗各页布局正常，活动栏六页切换、上下文树展开/折叠、任务页切换、输出面板收起/展开、`1020×760` 窄窗下快捷按钮收紧、工程条短提示与次要状态段隐藏均正常；`Ctrl+P` 快速跳转实测可筛选并跳转到上下文（`下山`，`0:2:2:2`）、任务（`T_Battle`，`0:4:9`）、数值（`NM_mucai`）与脚本库单元（`xyj`）；在 `野人传奇` 工程实测跳转到资源 `英西海战.png`，并验证单击结果后按 `Enter` 可跳转（窗体级 `KeyPreview` 处理 `VK_RETURN`，避免原生 ListView 吞键）；`Game.` 自动弹出 212 项成员补全、`Game.Engine.PostTextInfo(` 弹出 256×34 签名浮窗等脚本编辑能力保持上一轮结论。最终 `--smoke demos\darkroom` 输出 `RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`。

### 6.6 编辑器自动化 smoke 覆盖

- 核心：`tests/editor_smoke/editor_smoke.exe demos/darkroom` → `PASS darkroom nodes=5 tasks=3 numbers=3 units=0 warn=0`、`RESULT: PASS samples=1 fails=0`。
- GUI：`zcontext_editor.exe --smoke demos/darkroom --result=...` → `RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`；smoke 内构造 `TItemEditorDialog` 并验证属性往返、脚本源码往返、语法检查，以及内嵌官方引擎的声明定位（类方法 / 全局变量 / begin-end 主块局部变量）、符号搜索（`Add` / `GCount`）和真实绑定对话框中的 `声明` 按钮跳转。
- 回归（本轮内嵌引擎升级到最新 `Z.PascalScript.Engine/IntelliSense/PascalStruct/Parsing/Bytecode/SyntaxCheck/Syntax` 后）：`scenario_parity.exe samples/v2/scenario --steps=2000` 与旧 Delphi 轨迹比较 `rows old=2001 new=2001`、`PARITY_OK all rows and fields identical`；`script_smoke.exe samples/v2/wukong --run --play=25` 得 `scripts=225 compiled=225 errors=0 calls=503`，`--run --clicknm` 得 `calls=231`；`runner_smoke.exe samples/v2/wukong --steps=40` 得 `RESULT: PASS fails=0 calls=508`，`samples/v2/scenario --steps=40` 得 `RESULT: PASS fails=0 calls=1161`。
- 提交前门禁：隐私检查脚本、Markdown 排版检查、`git diff --check`。

### 6.7 编辑器已知约束

- 补全、签名、声明定位与符号搜索均由官方最新 `Z.PascalScript.IntelliSense.pas` 提供，已随仓库 `dep/ScriptEngine/` 内嵌（Engine / IntelliSense / PascalStruct / Parsing / Bytecode / SyntaxCheck / Syntax 与上游最新版同步，保留 zContext 自定义的非 ASCII 字面量解码与 Runtime host/错误位置兼容补丁），不依赖外部路径；不提供跨文件语义重构或重命名。
- 声明跳转与符号搜索支持主脚本及 `uses` 单元中可解析的声明；没有加载 `OnGetFile` 文件回调的外部单元不会参与解析。注入头部的 `Game/Node/Task/NM` 包装声明只展示不跳转，宿主类成员显示在浮层中；符号搜索为大小写不敏感子串匹配，不是正则或模糊评分搜索。
- 悬停声明与符号搜索是只读查询，不会修改脚本或工程数据；符号搜索弹窗为模态对话框，关闭后焦点回到脚本区并保留原编辑内容。
- 快速跳转聚合的是当前已打开工程的内存对象；它做名称/路径/类型/符号/正文/脚本文本的包含匹配（空格分词 AND），不是全文正则/模糊评分搜索；未打开工程时按 `Ctrl+P` 只在状态栏提示“尚未打开工程，无法快速跳转”。资源条目缺失时仍可在结果中显示并标为「缺失」。
- 签名提示当前按当前行扫描未闭合调用来定位，跨行函数调用尚未支持；宿主函数/成员签名来自引擎对注入单元的解析结果，非成员上下文仍保留一份关键字/类型/内置函数/工程符号的通用补全作为兜底。
- 测试备注：`TSynCompletion` 弹出后若焦点被其他窗口抢走会自动关闭；后台自动化验证需在窗口保持前台的数百毫秒内轮询抓取弹窗。SynEdit 的 `OnChange` 由 WM_CHAR 触发，但 Backspace/方向键等编辑命令须发送 WM_KEYDOWN/KeyUp 或真实键盘事件，不能用 WM_CHAR `#8` 代替。
- `zcontext_editor.controls.pas` 中的旧自绘控件与 `zcontext_editor.pascaledit.pas` 旧自研编辑器暂保留在源目录以兼容历史引用，但主窗与编辑窗口已不再使用。
- SynEdit 通过 Lazarus 自带 `SynEdit` 包链接（`zcontext_editor.lpi` 的 RequiredPackages），不向仓库复制第三方源码。

### 6.8 编辑器易用性整改（2026-12-28）

- **顶排快捷条**：`PanelQuickBar` 宽度由 470/486 调到 512，完整模式六个按钮（新建 / 打开 / 保存 / 校验 / 运行 / 打包）文字不再裁切；compact 模式仍为 250。
- **右键新建子节点**：上下文树右键菜单 `新建子节点` 直接挂接级联子菜单（`AttachContextNewSubmenu` 克隆 `NewNodePopup.Items`），悬停即展开章节 / 选项 / 弹窗返回 / 引导 / 容器等类型，不再二次弹窗；菜单弹出时按父节点类型同步启用状态。
- **资源选择对话框**：新增 `zcontext_editor.respicker.lfm + .pas`（`TResourcePickerDialog`，`PickResources`），按资源类型过滤工程 `resources` 下的图片 / 视频 / 音频并显示“存在 / 缺失”；支持关键字筛选、多选（Ctrl/Shift）、双击确认、Enter/ESC；音效模式额外列出工程扩展配置 `Audio.Sounds` 的 `key=目标路径` 别名并返回别名 key。
- **节点媒体字段**：节点属性附加图片、视频消息、背景音乐 BGM、触发音效 Sound 均由“选择…”按钮打开资源选择器，不再要求手填 VMO/路径；标签写明“说话时随消息显示，可多张/可多个”等说明，BGM/音效下方提示“音效可直接选音效别名（如 sword），留空表示不播放”。
- **自动子菜单 / 进入战斗**：下拉框按扩展配置显示 `ID · 标题（N 个选项）` / `ID · 标题（战斗模式中文）`，无配置项显示 `（无：不自动弹出子菜单）` / `（无：不进入战斗）`；下方说明首项在节点进入时自动弹出子菜单、后者进入所选战斗及三种战斗模式含义。
- **任务属性**：标签改为“任务编号 / 任务类型 / 任务标记”，任务类型以中文显示 `基础任务（!Base）` / `计时任务（ClockTimeBase）` 并在写回时转回原类名；`LblTaskHelp` 解释编号用于脚本 Open/Close/Finish 判定、两类任务区别以及任务标记在脚本中的 `Game.T_Ch1` 引用方式。
- **脚本模板**：新增 `zcontext_editor.templates.pas`，节点面板和任务 / 数值属性脚本区均有“脚本模板”按钮，按类型生成可编译模板（Root / Interactive / InteractiveSub / InteractivePopupBack 的 Loaded、InHere/OutHere、OnVisible、OnJump/Progress/OnDestroy；任务 TTaskBase 的 Loaded/GetStateInformation/Open/Close/Finish/UnFinish/Progress/OnDestroy 及计时任务 OnTimer；数值模块的 Loaded/OnClick/NMChanged/OnDestroy）；主界面脚本库页新建单元时自动填入带 `ClampValue` 示例的完整 `unit ... interface ... implementation ... end.` 模板；已有脚本时覆盖前确认。
- **脚本库引用与说明**：节点 / 任务 / 数值脚本头部新增“引用脚本库”按钮，把工程公共脚本单元加入当前脚本 `uses`（0 个时提示先到脚本库页新建，1 个直接插入，多个弹菜单选择）；脚本库页与脚本头部直接说明“脚本库 = 项目公共 PascalScript 单元，供节点 / 任务 / 数值通过 uses 引用并调用公共函数”。
- **脚本折叠**：属性弹窗页脚“折叠脚本 / 展开脚本”切换右侧脚本面板：折叠后属性区占满全宽并隐藏脚本面板与分隔条，按钮保留；展开恢复右侧脚本区与分隔条；`Base / Container / Introduce` 等不支持脚本的类型不显示折叠按钮。

**实机验收记录（2026-12-28）**：`wuxia-jianghu` 工程加载后，主窗顶排“新建”完整显示；右键 `临安客栈` 显示“新建子节点”级联菜单（新建章节置灰、新建选项/弹窗返回/引导/容器可用）；节点属性弹窗可选图片（列出 13 项，选中 `img/bandit.png` 写回并标记待应用）、BGM（列出 12 个 WAV）、音效（列出 7 个音效别名 + 12 个音频，选 `sword` 写回）；自动子菜单与进入战斗下拉显示中文“无”值与说明文案；点击“脚本模板”覆盖确认后生成 InteractiveSub 模板且语法检查通过；点击“折叠脚本”属性区占满全宽、按钮变“展开脚本”，再点恢复；任务属性显示中文任务类型和编号/类型/标记说明，任务模板生成后语法检查通过；数值模块模板生成后语法检查通过；脚本库页新建 `scriptUnit` 自动生成带 `ClampValue` 的 19 行单元模板，节点脚本区“引用脚本库”可把 `scriptUnit` 插入 `uses` 并更新脚本库提示。截图归档：`docs/screenshots/editor_main_fix.png`、`editor_node_dialog_fix.png`、`editor_resource_picker_images.png`、`editor_resource_picker_sound.png`、`editor_task_dialog_fix.png`、`editor_scriptlib_template.png`、`editor_node_folded.png`。

## 6.9 编辑器数据正确性检查与弹窗易用性修复（2026-12-28）

- **资源选择器取消**：`BtnCancel` 补 `OnClick = BtnCancelClick` 并设 `ModalResult = mrCancel`（LFM 同步 `ModalResult = 2`）；点击“取消”后选择器关闭且不修改字段。
- **属性弹窗滚动**：`ScrollProps` 关闭 `AutoScroll`、隐藏水平滚动条，垂直条 `Increment = 64` 并改为非平滑；`LayoutProps` 按视口 `ClientHeight` 精确设置 `VertScrollBar.Page / Range`（内容不足时自动隐藏滚动条）并钳制滚动位置；自写 `ScrollPropsMouseWheel` 每格（120）滚动 72px，滚轮不再需要滚半天。
- **属性弹窗“数据检查”**：节点 / 任务 / 数值 / 脚本库属性弹窗底栏新增 `BtnCheckData`。覆盖节点编号/类型/入口与跳转目标是否存在、正文编号、计划跳转表与索引、图片/视频资源登记与文件存在/扩展名/重复、BGM 与音效别名或文件、自动子菜单/战斗 ID、脚本语法；任务编号/类型/名称/任务标记标识符/计时周期与已用时间/脚本语法；数值符号名/标识符/重名/初始值与当前值类型/脚本语法；脚本库单元名/标识符/重名/空源码/单元或旧库语法。`ApplyEdits` 在应用/确定前先校验：有错误弹窗拦截，仅提示可确认后继续。
- **各页面“数据检查”**：主窗上下文 / 任务 / 数值 / 脚本库 / 资源页各新增一个“数据检查”按钮，统一调用 `BtnCheckPageDataClick`：先跑工程级 `ValidateProject` 并按当前页面与选中对象过滤问题，再现场复核选中节点/任务/数值脚本语法、脚本库单元语法（传入项目公共单元列表）、资源页空条目/重复条目/文件缺失；结果用消息框列出并写入日志和状态栏。
- **保存前校验**：`SaveProject` 在非 smoke 模式下若工程存在错误，弹窗给出错误数量与首条错误并询问是否继续保存。
- **核心校验补强**：`Z.ContextEditor.Core.pas` 资源列表校验新增空条目、重复条目检测。

**实机验收记录（2026-12-28）**：节点 `0:1` 图片选择器点“取消”后选择器关闭、节点属性弹窗保留；节点属性弹窗滚轮 2 格即从顶部滚到底部，底部字段完整可见；节点 `0:1` 数据检查提示“数据检查通过”；临时脏工程（删 `resources/audio/theme.wav`、把跳转改成 `0:999`）节点检查拦截“跳转目标不存在：0:999”且确定被拦截；上下文页对 `0:1:102` 提示“上下文节点数据检查通过”，对 `0:1:101` 提示“跳转目标不存在：0:999”；资源页提示“资源文件缺失：audio/theme.wav（应位于 resources/audio/theme.wav）”。自动化回归 `editor_smoke` wuxia/darkroom 均 PASS。截图归档：`docs/screenshots/editor_check_dialog.png`、`editor_check_dialog_bottom.png`、`editor_check_node_ok.png`、`editor_check_context_ok.png`、`editor_check_context_error.png`、`editor_check_dialog_error.png`、`editor_check_resource_error.png`。

## 6.10 内置小型互动模板库：战斗模板与小游戏模板（2026-12-28）

- **入口**：主窗顶部新增“模板”菜单（打开模板库（战斗 / 小游戏）…、打开模板库 · 战斗模板、打开模板库 · 小游戏模板）；模块页新增“模板库（战斗 / 小游戏）…”按钮。未打开工程时先提示新建/打开工程。
- **模板库对话框**（`zcontext_editor.templatelib.lfm/.pas`，`TGameTemplateDialog`）：顶部说明 + 两个页签（战斗模板 / 小游戏模板）；左侧列表、右侧只读预览（固定规则与数值 / 玩法与插入结果）、底部状态标签与“插入到工程 / 关闭”按钮；默认选中首项并双页刷新预览，切换页签后“插入”只对应当前页。
- **6 个固定规则战斗模板**（`zcontext_editor.gametemplates.pas`）：
  - 回合对决（duel）：初出茅庐 · 拦路小贼（20 回合、可撤退、敌 58/11/4/20/8/6，seed 20261228）；擂台切磋 · 刀客对练（15 回合、可撤退、双方攻防接近，seed 20261230）；
  - 见招拆招（tactical）：见招拆招 · 黑风高手（20 回合、可撤退、敌 82/16/8/50/14/12，seed 20261229）；守关首领 · 高压见招拆招（25 回合、不可撤退、敌 110/20/9/65/15/15，seed 20261231）；
  - 快速推演（quick）：山贼伏击 · 快速推演（20 回合、可撤退、敌 75/12/5/30/9/7，seed 20261232）；生死决战 · 极难快速推演（30 回合、不可撤退、敌 120/21/10/70/16/16，seed 20261233）。
- **7 个小游戏模板**：点数字（5 轮按提示点击 7/3/9/1/5）、猜数字（1~10，答案 7，3 次机会）、数字心算（4 题，6~15 选项）、猜谜（3 则四选一灯谜）、井字棋（3x3，玩家 X 先手，AI O 固定落子优先级）、打地鼠（A/B/C 三洞口固定序列 6 次）、石头剪刀布（三局两胜，对手固定 rock→paper→scissors）。
- **插入行为**：
  - 战斗模板：注册唯一战斗定义 `tpl_battle_<key>`（重名自动追加 `_2`、`_3`…），在根节点下新增 `Interactive` 章节“战斗模板 · 标题”，节点 `Battle` 字段与脚本 `InHere` 显式 `StartBattle` 自动开战；附“再战一场”子节点自跳转回自身路径以重置战斗。
  - 小游戏模板：注册唯一下拉子菜单 `menu_mg_<key>`（重名自动追加序号），在根节点下新增 `Interactive` 章节“小游戏 · 标题”，节点 `Menu` 字段与脚本 `InHere` 自动 `OpenMenu`；附“重新打开小游戏”子节点自跳转重置本局；所有小游戏菜单含“重新开始”（回调 `OnMGRestart` + value `restart`）与“关闭菜单”。
- **脚本编码约定**：模板脚本在 `{$CODEPAGE UTF8}` + `-FcUTF8` 下统一用 `U8()` 转成 UTF-8 字节构造，`SetScriptCode` 逐行以 UTF-8 写回，避免 FPC 字符串拼接落回系统 CP936 造成乱码；脚本 uses 固定 `Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants`，兼容 legacy fragment 编译。
- **回归测试**：新增 `tests/template_smoke/template_smoke.lpr/.lpi`，逐个模板构造工程→插入→`ValidateProject`→落盘→无头 `TContextRunnerSession` 加载并校验菜单动作、战斗动作、回调与自跳转路径；结果 `=== RESULT: PASS templates=13 fails=0 ===`。

**实机验收记录（2026-12-28，Windows 实机）**：主窗顶部“模板”菜单可展开三项；模板库对话框顶部说明与页签不再重叠；战斗模板页列出 6 项、预览完整显示模式/规则/数值/插入结果；切到小游戏模板页列出 7 项、预览显示点数字玩法与插入结果；点“插入到工程”分别提示“已插入战斗模板‘初出茅庐 · 拦路小贼’：战斗定义 tpl_battle_duel_bandit，场景节点 0:2。”与“已插入小游戏模板‘点数字’：子菜单 menu_mg_clicknum，小游戏章节 0:3。”；主窗上下文树自动新增章节并选中，保存后 `project.json` 同时含 `tpl_battle_duel_bandit` 与 `menu_mg_clicknum`；`zcontext_editor --smoke` 对 `wuxia-jianghu` 与插入了模板的临时工程均返回 0。修复过两处真机问题：`TGameTemplateDialog.SelectKind` 在窗体显示前 `SetFocus` 抛 `EInvalidOperation`（改为 `Visible` 时才聚焦）；`Pages` 设 `Align=alTop` 使其忽略 `Top=52` 压住顶部说明（移除 Align 改用 Anchors）。截图归档：`docs/screenshots/editor_template_battle.png`、`editor_template_minigame.png`、`editor_template_inserted.png`。

## 6.11 节点属性编辑器滚动条拖动实时联动（2026-12-28）

- **问题**：`ScrollProps` 关闭 `AutoScroll` 后改用 LCL `VertScrollBar` 手动范围；LCL 垂直滚动条的 `Tracking` 默认为 `False`，Windows 拖动滑块持续发出的 `SB_THUMBTRACK` 被 `TControlScrollBar.ScrollHandler` 忽略，表现为拖动条在动、左侧 `Edit`/按钮不跟动。
- **修复**：`TItemEditorDialog.FormCreate` 中设置 `ScrollProps.VertScrollBar.Tracking := True`，让拖动过程实时处理 `SB_THUMBTRACK`，通过 `ScrollBy` 同步移动 `ScrollProps` 内全部子控件；滚轮 `ScrollPropsMouseWheel` 与 `LayoutProps` 手动 `Page/Range` 保持不变。节点、任务、数值、脚本库属性弹窗共用此窗体，均同步生效。
- **实测（2026-12-28，Windows 实机）**：打开 `wuxia-jianghu` 节点属性弹窗，鼠标按住垂直滚动条滑块从 y=360 拖到 y=480，拖动中 `VertScrollBar.Position` 由 0 实时变为 218、左侧首个字段控件顶边 `editTop` 由 223 变为 5，未松开即已跟随；释放后保持 pos=218。`zcontext_editor --smoke games/wuxia-jianghu` 返回 0。截图归档：`docs/screenshots/editor_scroll_track_before.png`、`editor_scroll_track_after.png`。
## 6.12 脚本编辑器点号/括号防卡死与防抖修复（2026-12-29）

- **引擎层**：`dep/ScriptEngine/Z.PascalScript.PascalStruct.pas`、`dep/CoreLibrary/Z.Parsing.pas`、`dep/MediaKit/Z.Parsing.pas` 同步脚本引擎母体的防卡死补丁；错误恢复扫描字符串/注释不再回跳死循环。
- **编辑器层**：`TimerSignature` 90ms 防抖、`FSignatureBusy` 防重入、`UpdateSignatureHint` 全程异常兜底；`EditorScriptChange` 用新增的 `EditorLineCharBeforeCaret` 仅在 `(`/`,` 后调度签名；`EditorScriptKeyUp` 移除与 `VK_DOWN` 冲突的 `Ord('(')` 误触发；`RunSyntaxCheck` 增加异常恢复。
- **关联单元**：`zcontext_editor.intellisense.pas` 新增 `EditorLineCharBeforeCaret`；`zcontext_editor.itemdialog.pas` 调整触发链路。
- **回归与证据**：`tests/syntax_stress/syntax_stress.exe --stress Scripts/ab12_bst_traversal.zps 4` -> `RESULT total=1279 finished=1279 slow=0 exceptions=0 max_ms=500`；真机节点脚本窗口 `Node.` → 选成员 → `.` 连续补全无报错，`IntToStr(` 弹出签名“调用提示”；`zcontext_editor --smoke` 退出 0，`editor_smoke` PASS，`script_smoke` 52/52 编译通过。截图见 `docs/screenshots/editor_script_*_20261229.png`。

## 6.13 内嵌脚本引擎纯库语法检查同步与使用回归（2026-12-29）

- **同步来源**：脚本引擎母体 2026-12-29 13:15–13:17 的纯库/函数库独立语法检查修复，已将 `Z.PascalScript.Engine.pas`（`CreateSyntaxCheck` 注入 `HandleGetFile`，让纯库检查经搜索路径解析 `uses` 依赖）、`Z.PascalScript.SyntaxCheck.pas`（新增 `OnGetFile`）、`Z.PascalScript.PascalStruct.pas`（`external`/`forward`/`abstract` 无方法体声明跳过方法体、类字段多名称声明、主程序缺主 `begin` 强制报错）同步到 `dep/ScriptEngine/`；保留项目自定义的 `Runtime`/`BuiltinHost`/`Syntax` 补丁不覆盖。
- **引擎使用回归**：新增 `tests/script_engine_usage/`，通过真实 `TZPascalScriptEngine` API 验证三件事：① 带 `uses UDep` 依赖、`external`/`forward` 声明及 `X, Y: Integer;` 多字段类的纯 `unit` 库 `CheckSyntax=True`；② 缺主 `begin` 的 `program` 被拒绝并报告 `program requires main begin block`；③ 脚本 `Load` 后执行 `Run`，宿主角落读回全局变量 `Seed=25`。运行结果 `RESULT OK`。
- **构建与冒烟**：`zcontext_editor` / `zcontext_web` / `zcontext_runner` 全部重编译通过；`script_smoke samples/v2/scenario --run` 编译 33/33 脚本 `errors=0 calls=56`；`syntax_stress --check ab12_bst_traversal.zps` 正常通过（219ms）。
- **最新重构复核（2026-12-29 晚）**：逐文件比对脚本引擎母体与 `dep/ScriptEngine/`，12 个共有 `Z.PascalScript.*.pas` 文件哈希完全一致（仅保留项目自定义的 `Runtime`/`BuiltinHost`/`Syntax` 补丁）；`dep/CoreLibrary/Z.Parsing.pas` 与 `dep/MediaKit/Z.Parsing.pas` 同母体一致。重编译并运行 `tests/script_engine_usage` → 三项 PASS、`RESULT OK`；全脚本库 215/215 `CheckSyntax` 通过 `MAX_MS=281`；正式程序 `ab12_bst_traversal.zps` 1279 个编辑态变异 `slow=0 exceptions=0 max_ms=454`；`script_smoke samples/v2/scenario --run` → `scripts=33 compiled=33 errors=0 calls=56`；`zcontext_editor --smoke demos/darkroom` → `RESULT: PASS`。确认内嵌脚本编译器已引入当天最新重构修复，可作为正式版本发布。
