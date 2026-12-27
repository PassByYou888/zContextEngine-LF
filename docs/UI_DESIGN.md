# 运行器与编辑器 UI 设计说明

日期：2026-12-27
状态：M2-b 通用运行器 + M6 对话引擎编辑器（全汉化；回归 Windows 原生单主题；上下文预览上下双窗；非模态多窗口属性/脚本编辑；SynEdit 脚本编辑 + TSynCompletion 点号补全 + 光标下方调用签名浮窗 + 语法错误原始行定位；Lazarus/FPC LCL 标准控件，`.lfm + .pas` 成对文本设计）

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

编辑器回归 Windows 原生单主题，去掉自绘皮肤、浅/深主题切换与自绘菜单；控件全部是原生 `TPanel` / `TLabel` / `TEdit` / `TCheckBox` / `TMemo` / `TBitBtn` / `TTreeView` / `TListView` / `TPageControl` / `TScrollBox`，仅在原生按钮上点缀 24×24 图标。界面全汉化，布局继续以 `.lfm + .pas` 成对声明。

保留旧 `TextGame Context Editor` 的核心体系：**六页签 + `TTreeView` 上下文树 + 单击预览 + 双击/右键打开属性与脚本窗口**；但属性/脚本窗口改为**非模态多窗口**，可同时打开多个节点互相参照，同一对象重复打开会置前复用。

### 6.2 主窗体与页签布局

- 原生 `TMainMenu` 菜单栏（文件、脚本、构建、视图、帮助）替代自绘菜单卡片；顶部 `PanelQuickBar` 压缩为 46px 单行工具条，六个 36×32 纯图标 `TBitBtn`（新建 / 打开 / 保存 / 校验 / 运行 / 打包，完整名称放 `Hint`），右侧接工程名与来源信息 `LblProjectInfo`，原冗余标题、统计芯片和主题切换已移除。
- `PageMain` 为原生六页签：`上下文 / 任务 / 数值 / 脚本库 / 资源文件 / 模块信息`，页签图标来自 `ImagesTool`（`PageMain.Images := ImagesTool`）；各页内“新建 / 编辑 / 删除 / 添加”等操作按钮统一改为 36×28 纯图标 `TBitBtn` + `Hint`，不再挤一排文字按钮。
- `上下文` 页：左侧原生 `TreeContext`（类型颜色 + 18×18 图标徽标，保留旧编辑器的 jump / popup jump / plan table / Introduce 后缀线索）；右侧预览拆成上下两窗——上方 `ListContextPreview`（两列 `字段 / 值` 展示选中节点的结构化字段），下方 `EditorContextScript`（只读 `TSynEdit` + `TSynFreePascalSyn` 显示该节点脚本并带行号）；两者之间由 `SplitterContextPreview` 分隔。
- `任务 / 数值 / 脚本库 / 资源文件 / 模块信息` 页保持旧布局：左侧原生树/列表，右侧原生 `TMemo` 预览，底部 `MemoLog` 输出与诊断；不再自绘滚动条覆盖层、统计芯片底色、图例色点和下拉菜单。
- `LayoutResponsive` 继续按宽度压缩标题和提示，1100×700 最小窗口与 1376×919 默认窗口均无控件重叠或裁切。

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
  - `TSynCompletion` 仍作为补全容器：白底无立体边框、`LinesInWindow=11`、宽 420、隐藏拖动条；`CompletionPaintItem` 自绘条目（深灰名称 + 右侧灰色详情，选中行淡蓝 `RGB(216,233,247)`，过长详情截断加省略号）；因 `TSynCompletion` 的绘制画布宽度包含右侧垂直滚动条，右侧预留 20px 边距，避免详情被滚动条压住或在边缘硬截断。
  - 触发链：`EditorScriptChange` / `KeyUp` 用 `EditorLineHasMemberDot` 判断成员点号后经 30ms 定时器调用 `ecSynCompletionExecute`；`Ctrl+空格` 可手动触发；`UpdateSignatureHint` 在文本变化与光标/括号/逗号相关按键后调用 `QuerySignature` 并驱动签名浮窗。
- 调用提示：签名浮窗 `TSignHintForm`（标题“调用提示”，`FormStyle=fsStayOnTop`、`ShowInTaskBar=stNever`）已重写为 `TPaintBox` 自绘：白底、1px 灰边框、深灰标题与参数、当前参数淡蓝圆角底 + 深蓝加粗，支持重载 `1/N`，离屏位图精确计算宽度后按显示器工作区钳制位置（下方放不下时翻到光标上方），`Show` 后立即把焦点还给脚本编辑器，继续输入不丢光标。
- 语法检查：`F7` / “语法检查”按钮 / 修改后自动 lint 均调用 `CheckPascalScriptSource`；失败时从本地化报告解析“第 N 行”，旧脚本片段先经 `RewriteLegacyFragment` 加单元头、提取 var 区并把 `Game.NM_Fire` 等改写成 `HostGame().NM('NM_Fire')`，因此引擎报告的是改写后行号；`MapRewrittenLineToOriginal` 用规范化后的 LCS 行相似度加邻行上下文把错误行映射回编辑器原始行号，再把偏移应用到诊断报告与跳转行。手动 `F7` / 点击 `语法检查` 时由 `JumpToDiagnosticLine` 把光标移到该原始行、选中整行并滚动到可见区域，底部状态栏显示“已定位到第 N 行”；自动 lint 只刷新状态栏与错误行号，不抢光标和选区，避免输入过程中打断编辑；不再弹阻塞式错误框。脚本窗口打开时自动检查一次。
- 回写：`应用` 只写回内存并保持窗口打开，`确定` 写回后关闭，`取消` 放弃；有未应用修改关闭窗口时确认。回写后主窗刷新树/列表与预览。

### 6.4 编辑器点击路径

1. 启动：`bin\zcontext_editor.exe [工程目录]`；启动后可打开 `demos/darkroom/project.json`。
2. 浏览与预览：在 `上下文 / 任务 / 数值` 页单击树节点或列表项，右侧预览即时刷新；上下文页上方显示字段列表、下方显示只读脚本。
3. 打开编辑器窗口：双击节点/列表项，或选中后点页内 `编辑属性` / `编辑脚本` 图标按钮，或右键菜单；窗口非模态，可继续操作主窗或再双击另一节点打开第二个窗口并排参照。
4. 编辑脚本：在脚本区直接输入；输入 `.` 或按 `Ctrl+空格` 弹出补全；输入 `(` 弹出光标下方的调用签名浮窗并在页脚同步显示；按 `F7` 或点 `语法检查`，有错时自动定位并选中出错行；`应用` / `确定` 写回。
5. 顶部快捷条：`新建 / 打开 / 保存 / 校验 / 运行 / 打包`；`运行` 调用同目录 `zcontext_runner.exe` 进行预览。

### 6.5 编辑器截图与复验

- `docs/screenshots/editor_compact.png`：本轮 46px 紧凑单行工具条主窗口，载入 `悟空与牛魔王`；顶部六个纯图标快捷按钮 + 工程信息，五个内容页签带图标，上下文树与右侧上下双窗预览、底部日志与状态栏。
- `docs/screenshots/dialog_interactive_v3.png`：本轮 Interactive 节点属性/脚本编辑窗口：左侧属性字段与 `OriginTextTable` 图标按钮，右侧“启用脚本 / 使用符号 / 符号名”和图标化“代码补全 / 语法检查”，原生 Windows 单主题。
- `docs/screenshots/completion_popup.png`：输入 `Game.` 后官方 IntelliSense 返回的成员候选弹窗：白底、选中淡蓝、右侧灰色详情，详情已让出滚动条宽度并以省略号截断。
- `docs/screenshots/signature_popup.png`：输入 `Game.Engine.PostTextInfo(` 后的签名浮窗：白底深灰文字，当前参数 `String` 淡蓝圆角高亮。
- `docs/screenshots/editor_light.png`、`editor_dialog.png`、`editor_dialog_interactive.png`、`editor_completion.png`、`editor_signature.png`、`editor_syntax_check.png`：前期 SynEdit 里程碑与语法错误整行定位的历史截图。
- 实机复核（本轮）：`wukong_edit` 工程副本下，`Game.` 自动弹出 212 项成员补全（`Engine / InterfaceEngine / NM / NM_*` 等，白底清晰、选中淡蓝、右侧详情不再被滚动条遮挡）；`Game.Engine.PostTextInfo(` 弹出 256×34 签名浮窗、`String` 高亮，随后继续输入 `S` 正常写入编辑区；编辑区获得焦点后 Backspace/方向键/回车等快捷键恢复正常；`--smoke` 输出 `RESULT: PASS project=wukong_edit tree=319 summary=错误 0 项，提示 53 项`。早期 `demo_darkroom` 的语法错误整行定位（第 6 / 7 / 15 行）仍由同一 `MapRewrittenLineToOriginal` 路径保证。

### 6.6 编辑器自动化 smoke 覆盖

- 核心：`tests/editor_smoke/editor_smoke.exe demos/darkroom` → `PASS darkroom nodes=5 tasks=3 numbers=3 units=0 warn=0`、`RESULT: PASS samples=1 fails=0`。
- GUI：`zcontext_editor.exe --smoke demos/darkroom --result=...` → `RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`；smoke 内构造 `TItemEditorDialog` 并验证属性往返、脚本源码往返与语法检查。
- 提交前门禁：隐私检查脚本、Markdown 排版检查、`git diff --check`。

### 6.7 编辑器已知约束

- 补全与签名均由官方最新 `Z.PascalScript.IntelliSense.pas` 提供，已随仓库 `dep/ScriptEngine/` 内嵌，不依赖外部路径；当前只做成员补全/签名提示，不提供跨文件语义重构与跳转定义。
- 签名提示当前按当前行扫描未闭合调用来定位，跨行函数调用尚未支持；宿主函数/成员签名来自引擎对注入单元的解析结果，非成员上下文仍保留一份关键字/类型/内置函数/工程符号的通用补全作为兜底。
- 测试备注：`TSynCompletion` 弹出后若焦点被其他窗口抢走会自动关闭；后台自动化验证需在窗口保持前台的数百毫秒内轮询抓取弹窗。SynEdit 的 `OnChange` 由 WM_CHAR 触发，但 Backspace/方向键等编辑命令须发送 WM_KEYDOWN/KeyUp 或真实键盘事件，不能用 WM_CHAR `#8` 代替。
- `zcontext_editor.controls.pas` 中的旧自绘控件与 `zcontext_editor.pascaledit.pas` 旧自研编辑器暂保留在源目录以兼容历史引用，但主窗与编辑窗口已不再使用。
- SynEdit 通过 Lazarus 自带 `SynEdit` 包链接（`zcontext_editor.lpi` 的 RequiredPackages），不向仓库复制第三方源码。