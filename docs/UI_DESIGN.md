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

- 原生 `TMainMenu` 菜单栏（文件、脚本、构建、视图、帮助）替代自绘菜单卡片；顶部信息栏保留项目名、路径统计与 `PanelQuickBar` 六个原生 `TBitBtn` 图标短标签按钮：`新建 / 打开 / 保存 / 校验 / 运行 / 打包`。
- `PageMain` 为原生六页签：`上下文 / 任务 / 数值 / 脚本库 / 资源文件 / 模块信息`；各页操作按钮为原生 `TBitBtn` + 图标。
- `上下文` 页：左侧原生 `TreeContext`（类型颜色 + 18×18 图标徽标，保留旧编辑器的 jump / popup jump / plan table / Introduce 后缀线索）；右侧预览拆成上下两窗——上方 `ListContextPreview`（两列 `字段 / 值` 展示选中节点的结构化字段），下方 `EditorContextScript`（只读 `TSynEdit` + `TSynFreePascalSyn` 显示该节点脚本并带行号）；两者之间由 `SplitterContextPreview` 分隔。
- `任务 / 数值 / 脚本库 / 资源文件 / 模块信息` 页保持旧布局：左侧原生树/列表，右侧原生 `TMemo` 预览，底部 `MemoLog` 输出与诊断；不再自绘滚动条覆盖层、统计芯片底色、图例色点和下拉菜单。
- `LayoutResponsive` 继续按宽度压缩标题和提示，1100×700 最小窗口与 1376×919 默认窗口均无控件重叠或裁切。

### 6.3 属性/脚本编辑窗口与 SynEdit 脚本编辑器

- `TItemEditorDialog`（`zcontext_editor.itemdialog.lfm + .pas`）为**非模态窗口**，支持节点、任务、数值模块、脚本库单元四类对象；主窗用 `FItemEditors` 管理打开的窗口，呈阶梯偏移，重复打开同一对象时只置前不新建；关闭时从列表移除，切换/新建工程或删除对象前会先关闭窗口（有未应用修改时询问是否放弃）。
- 左侧属性区在原生 `TScrollBox` 内按旧 Delphi 编辑器思路动态显示字段，隐藏水平滚动条；字段使用原生 `TComboBox` / `TEdit` / `TCheckBox` / `TMemo` / `TListView`，保留全部旧字段（Root 入口、Interactive 的 OriginText / ActiveOriginTextIndex / VisibledTitle / PrintTriggerInfo、InteractiveSub 的 Detail / Jump / LinkTaskProgress / ActivePlanIndex / PlanJumpTable、PopupBack 的 Visible、Introduce 来源、任务 Flag / Name / StateInformation / 触发计数与状态、数值 SymbolName / Name / Origin / Current / Description 等）。具体对应旧编辑器专用控件：
  - **节点类型 / 任务类型**：使用 `CbClass`（`csDropDownList`）下拉框，不再用可编辑的 `TEdit`；节点可选 `Root / Container / Base / Interactive / InteractiveSub / InteractivePopupBack / Introduce`，任务可选 `!Base / ClockTimeBase`。切换类型时保留编号、文本、脚本内容并重新布局对应字段。
  - **节点选择器**：Root 的入口节点、InteractiveSub 的默认跳转节点、Introduce 的引导目标不再让用户手填路径，均通过 `EdNodePath`（只读，显示“标题 [路径]”，悬停提示完整类型与路径）+ `选择…` 按钮打开 `TNodePickerDialog`（`zcontext_editor.nodepicker.lfm + .pas`，`TTreeView` 列出全工程节点，默认全部展开，支持双击、Enter 确认与 Esc 取消）。
  - **Interactive 正文表（OriginTextTable）**：`ListViewContexts` 两列 `索引 / 正文首行`（`vsReport / ReadOnly / RowSelect / MultiSelect`），下方 `新增 / 删除 / 编辑` 按钮与红色 `当前正文索引`；新增默认带入当前 `OriginText` 内容，`TTextEditDialog`（`zcontext_editor.textdialog.lfm + .pas`）用于多行新增/编辑，双击列表行等同于编辑。
  - **InteractiveSub 计划跳转（PlanJumpTable）**：`ListViewPlan` 两列 `计划跳转目标 / 索引`，带复选框标记当前活动计划；下方 `添加 / 删除 / 编辑` 按钮与红色 `当前计划索引`（`-1` 表示无活动计划）。添加/编辑/双击均打开节点选择器；删除后自动重排索引；勾选“使用计划跳转”且列表为空时自动以默认跳转节点创建第 0 条。
  - **InteractiveSub 关联任务**：`CbLinkTask` 为 `csDropDownList`，第一项 `<无>` 写回 `-1`，其余项按任务树递归列出并写回任务 ID。
- 右侧脚本区使用 Lazarus 官方 **SynEdit**（`required package SynEdit`）：`TSynEdit` + `TSynFreePascalSyn` 语法高亮、行号、当前行/括号高亮、自动缩进、Tab 转空格、Consolas 16px；`zcontext_editor.itemdialog.lfm` 与 `zcontext_editor.main.lfm` 的 `TSynEdit` 均完整保存 `Keystrokes = <...>` 默认快捷键表（回车换行、上下左右与 Ctrl/Shift 选词、Home/End/PageUp/PageDown、Backspace/Delete、Ctrl+C/V/X/A/Z/Y、撤销重做、缩进/反缩进、标记与折叠等），避免运行时丢失功能键。
- 语法配色采用 Lazarus 内置 Delphi 方案（`ColorDelphi.xml` 的 Object Pascal 配置）：关键字与修饰符藏青加粗、注释绿色斜体、字符串与数字蓝色、编译指令青色、标识符与符号黑色、白底；由 `ConfigureDelphiPascalHighlighter` 统一配置编辑区与只读预览区的高亮器。
- 补全使用官方 `TSynCompletion`：`Ctrl+空格` 或点击“代码补全”触发；`EditorScriptChange` 中检测到成员点号（`CaretAfterMemberDot`）即经 30ms 定时器调用 `ecSynCompletionExecute` 自动弹出，`EditorScriptKeyUp` 同时兼容物理主键盘和小键盘的点号键（`VK_OEM_PERIOD` / `VK_DECIMAL`），不再用字符 `Ord('.')` 误判虚拟键；成员表覆盖 `game` / `game.engine` / `node` / `rootnode` / `task` / `currenttask` / `nm` / `numbermodule`（含 `AsDouble/AsInteger/AsString/AsBool/AsObject/AsList` 与 `Current*` 访问器）以及工程内节点、数值、任务、脚本单元符号；弹窗坐标在 `OnBeforeExecute` 中按当前显示器工作区钳制，避免越界。
- 调用提示：输入 `(` 后同时更新脚本页脚 `LblScriptNote` 并在光标下方弹出非激活式签名浮窗 `TSignHintForm`（`zcontext_editor.signhint.lfm + .pas`，标题“调用提示”，`FormStyle=fsStayOnTop`、`ShowInTaskBar=stNever`）；`SignatureAtCaret` 按括号深度识别当前正在输入的调用并跟踪嵌套参数，支持 `PostTextInfo(文本 : String)`、`Open()`、`Max(a, b)`、`NM/Task/Node` 等内置函数/方法签名，输入 `)` 或离开编辑区后自动隐藏。浮窗用 LCL `Show` 让子控件完整创建并绘制，随后立即把焦点还给脚本编辑器，弹出后继续打字不会丢失光标。
- 语法检查：`F7` / “语法检查”按钮 / 修改后自动 lint 均调用 `CheckPascalScriptSource`；失败时从本地化报告解析“第 N 行”，旧脚本片段先经 `RewriteLegacyFragment` 加单元头、提取 var 区并把 `Game.NM_Fire` 等改写成 `HostGame().NM('NM_Fire')`，因此引擎报告的是改写后行号；`MapRewrittenLineToOriginal` 用规范化后的 LCS 行相似度加邻行上下文把错误行映射回编辑器原始行号，再把偏移应用到诊断报告与跳转行。手动 `F7` / 点击 `语法检查` 时由 `JumpToDiagnosticLine` 把光标移到该原始行、选中整行并滚动到可见区域，底部状态栏显示“已定位到第 N 行”；自动 lint 只刷新状态栏与错误行号，不抢光标和选区，避免输入过程中打断编辑；不再弹阻塞式错误框。脚本窗口打开时自动检查一次。
- 回写：`应用` 只写回内存并保持窗口打开，`确定` 写回后关闭，`取消` 放弃；有未应用修改关闭窗口时确认。回写后主窗刷新树/列表与预览。

### 6.4 编辑器点击路径

1. 启动：`bin\zcontext_editor.exe [工程目录]`；启动后可打开 `demos/darkroom/project.json`。
2. 浏览与预览：在 `上下文 / 任务 / 数值` 页单击树节点或列表项，右侧预览即时刷新；上下文页上方显示字段列表、下方显示只读脚本。
3. 打开编辑器窗口：双击节点/列表项，或选中后点页内 `编辑属性` / `编辑脚本` 图标按钮，或右键菜单；窗口非模态，可继续操作主窗或再双击另一节点打开第二个窗口并排参照。
4. 编辑脚本：在脚本区直接输入；输入 `.` 或按 `Ctrl+空格` 弹出补全；输入 `(` 弹出光标下方的调用签名浮窗并在页脚同步显示；按 `F7` 或点 `语法检查`，有错时自动定位并选中出错行；`应用` / `确定` 写回。
5. 顶部快捷条：`新建 / 打开 / 保存 / 校验 / 运行 / 打包`；`运行` 调用同目录 `zcontext_runner.exe` 进行预览。

### 6.5 编辑器截图与复验

- `docs/screenshots/editor_light.png`：Windows 原生单主题主窗口，载入 `demos/darkroom`；顶部原生菜单/快捷条、六页签、上下文树与右侧“上 ListView 字段 + 下 SynEdit 只读脚本”双窗预览、底部日志与状态栏。
- `docs/screenshots/editor_dialog.png`：非模态 InteractiveSub 节点属性/脚本编辑窗口：左侧 `CbClass` 类型下拉、只读节点选择与 `选择…`、计划跳转 `ListView` 及其 `添加 / 删除 / 编辑`、红色 `当前计划索引`，右侧 SynEdit Delphi 配色脚本、`代码补全` / `语法检查`、中文状态与底部 `取消 / 应用 / 确定`。
- `docs/screenshots/editor_dialog_interactive.png`：非模态 Interactive 节点编辑窗口：`OriginText` 多行正文、`OriginTextTable` 列表与 `新增 / 删除 / 编辑` 按钮、红色 `当前正文索引`。
- `docs/screenshots/editor_completion.png`：`Game.` 上下文的 `TSynCompletion` 成员候选弹窗（`InterfaceEngine / Engine / NM / Task / Node / Node_0..4 / NM_Fire / NM_Wood`），窗口位于光标下方屏幕工作区内，无越界或花屏。
- `docs/screenshots/editor_signature.png`：输入 `PostTextInfo(` 后弹出的 `TSignHintForm` 调用签名浮窗（显示 `PostTextInfo(文本 : String)`），非激活显示且不抢走编辑区焦点。
- `docs/screenshots/editor_syntax_check.png`：在第 15 行注入语法错误后点击“语法检查”，状态显示“未通过 — 第 15 行，第 44 列：`"then" expected`”，并整行选中第 15 行、底部显示“已定位到第 15 行”。
- 实机复核：`demo_darkroom` 下可同时打开 Root / Interactive / InteractiveSub 多个非模态窗口互相参照；节点类型为下拉框；Interactive 的 `OriginTextTable` 新增会打开多行文本对话框并把条目写入列表；InteractiveSub 点击 `添加` 弹出全展开节点树选择器，确认后计划跳转列表新增一行并标记“已修改·待应用”，点击 `应用` 后主窗标题出现 `*`；第 6 行注入非法 token 时选中原始第 6 行，第 15 行注入语法错误时选中原始第 15 行（未再跳到改写后的第 11/19 行）；缺少分号时引擎报下一行 token 位置（如第 6 行 `begin xyz()` 缺 `;` 报原始第 7 行第 3 列），映射结果与编译器语义一致；`Game.` 后自动弹出补全并显示上述候选；`PostTextInfo(` 后顶层窗口出现标题“调用提示”的签名浮窗、`PrintWindow` 截图内容完整，输入 `)` 后浮窗消失；弹出后 GUI 线程焦点仍回到 SynEdit 编辑区。

### 6.6 编辑器自动化 smoke 覆盖

- 核心：`tests/editor_smoke/editor_smoke.exe demos/darkroom` → `PASS darkroom nodes=5 tasks=3 numbers=3 units=0 warn=0`、`RESULT: PASS samples=1 fails=0`。
- GUI：`zcontext_editor.exe --smoke demos/darkroom --result=...` → `RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`；smoke 内构造 `TItemEditorDialog` 并验证属性往返、脚本源码往返与语法检查。
- 提交前门禁：隐私检查脚本、Markdown 排版检查、`git diff --check`。

### 6.7 编辑器已知约束

- 补全以内置宿主/工程符号表为主，不提供跨文件语义重构、跳转定义与实时类型推断。
- 调用签名提示为内置函数/方法表（同时显示在编辑器下方签名浮窗和页脚），未收录的用户自定义脚本库函数仅显示 `名称(...) — 暂无内置参数签名`。
- `zcontext_editor.controls.pas` 中的旧自绘控件与 `zcontext_editor.pascaledit.pas` 旧自研编辑器暂保留在源目录以兼容历史引用，但主窗与编辑窗口已不再使用。
- SynEdit 通过 Lazarus 自带 `SynEdit` 包链接（`zcontext_editor.lpi` 的 RequiredPackages），不向仓库复制第三方源码。