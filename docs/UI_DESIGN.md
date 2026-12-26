# 运行器与编辑器 UI 设计说明

日期：2026-12-27
状态：M2-b 通用运行器 + M6 对话引擎编辑器（全汉化、游戏工具视觉体系、PascalScript 语法高亮/补全/语法检测；Lazarus/FPC LCL 标准控件，`.lfm + .pas` 成对文本设计）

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

编辑器继续沿用旧 `TextGame Context Editor` 的完整体系：**六页签 + `TTreeView` 上下文树 + 单击预览 + 双击/右键模态属性与脚本弹窗**，不改成纯属性面板；可视为对 Delphi `TTreeView` 编辑形态在 Lazarus/FPC LCL 下的继承实现。界面已完成全汉化（菜单、工具条、页签、树/列表列、属性字段、弹窗、提示、日志与状态栏均为中文）。

在保留旧形态的基础上，编辑器按现代游戏开发工具重做视觉层，脚本区升级为面向 PascalScript 的代码编辑器：

- 视觉模块 `zcontext_editor.visuals.pas`：定义浅色/深色两套主题色板、工程识别色、节点/任务/数值/脚本/资源类型色、类型徽标与图例。图例改为“色点 + 弱化文字”形式（仅色块填充，文字前 `Brush.Style := bsClear`，避免文字被不透明色块覆盖），并压缩标签与间距使 7 类上下文图例在 470px 左栏内完整显示。
- 主题自绘控件 `zcontext_editor.controls.pas`：`TZButton`、`TZCheckBox`、`TZBadge`、`TZStatusBar`、`TZColumnHeader`、`TZTextView`、`TZScrollOverlay`、`TZMenuPanel` 全部由程序按当前浅/深色板绘制，仍以 `.lfm + .pas` 成对声明与绑定，不退回纯代码拼 UI。
  - `TZScrollOverlay` 覆盖原生 `TTreeView` 的滚动条区域并自绘主题色轨道/滑块（支持拖拽），消除深色树右侧白色原生滚动条；`TZTextView` 的预览/日志滚动条同样按主题色绘制。
  - `TZMenuPanel` 替代原生白色弹出菜单：圆角主题卡片 + 阴影、悬停/键盘上下选择、回车执行、Esc/失焦/点击外部/窗口缩放关闭；只对 `ShortCut <> 0` 且非 `Unknown` 的菜单项显示快捷键列（内嵌在标题中的 F6/F5/F9 保留在标题文字里）。
  - 属性/脚本弹窗的输入框、多行文本与符号名输入统一 `BorderStyle=bsNone` 扁平主题填充，去掉深色下刺眼的原生白色单行边框；主窗体模块页与弹窗字段观感一致。
- 工程识别色：按工程标题/路径散列生成固定颜色，顶部工程标记色块、标题栏色条与统计芯片统一使用；不同工程一眼可区分。
- 顶部信息栏：品牌标记 + 产品名与副标题、工程标题/目录、统计芯片（节点 / 任务 / 数值 / 脚本 / 资源）、浅/深主题复选框。
- 类型视觉：上下文树节点、任务树、数值列表、脚本库与资源列表使用不同颜色与 18×18 图标徽标；Context 树保留旧编辑器的跳转/弹窗/计划表后缀线索（`<jump 目标>`、`<popup jump 目标>`、`<jump plan table: index = N>`、`-= Introduce ... =-`），类型一目了然。
- 各页签预览头与底部图例使用同一套类型色与文字，底部为“输出与诊断”日志面板和状态栏。
- 工具条图标：`assets/icons/ui/*.png`（20 个 24×24 RGBA）与 `zcontext_editor.uiicons.lrs`，由 本地 CUDA GPU 上的 zSDCPP（stable-diffusion.cpp，sd-turbo/sd15）生成后去底、裁剪与局部合成，经 `LoadToolIcons` 载入 `ImagesTool`；顶部快捷栏与各页签操作栏统一使用，原有 14 个 18×18 类型徽标继续用于树/列表。

### 6.2 主窗体与页签布局

- 主窗体 `TMainForm`：`zcontext_editor.main.lfm + .pas`；设计尺寸 1360×860，最小 1100×700，`Microsoft YaHei UI`，正文 12pt（`Font.Height=-16`），`Application.Scaled := False`。
- 菜单：`文件`（新建工程、打开工程、保存、校验工程、运行预览、打包工程、退出等）、`脚本`、`构建`、`视图`、`帮助`；下拉菜单由自绘 `TZMenuPanel` 呈现并随浅/深主题切换；常用动作同时出现在顶部快捷按钮条。
- 顶部快捷条：`PanelQuickBar` 使用 `TBitBtn` + `ImagesTool`（24×24 图标）紧凑排列，按钮显示图标 + 两字短标签：`新建`、`打开`、`保存`、`校验`、`运行`、`打包`，完整名称与快捷键写入 Hint；右侧为快捷操作提示（双击树节点/列表项打开属性/脚本弹窗、F7 检测脚本语法、Ctrl+空格触发补全）。`PageMain` 顶部保留 4px 间距，使快捷条与页签行视觉分离。
- 页签 `PageMain`（六页签保持旧体系，全部中文标签）：
  - `上下文`：`TreeContext`（上下文树）＋ 8 个 36×32 纯图标按钮：新建节点、编辑属性、编辑脚本、上移、下移、删除节点、全部展开、全部折叠（按语义分组留空，悬停 Hint 显示名称）＋ 右侧“上下文节点预览”。树按类型着色并带徽标；单击预览，双击或右键菜单打开节点属性/脚本弹窗；右键还提供新建子节点、上下移、删除、展开/折叠子树。新建节点按父节点类型约束可新建类：Interactive / InteractiveSub / InteractivePopupBack / Introduce / Container。
  - `任务`：`TreeTask`（任务树）＋ 6 个 36×32 纯图标按钮：新建任务、编辑属性、编辑脚本、上移、下移、删除任务（Hint 显示名称）＋ 右侧任务预览；右键菜单提供新建任务、属性、上下移、删除。
  - `数值`：筛选框 + `ListNumbers`（名称 / 符号名 / 脚本 / 说明）＋ 5 个 36×32 纯图标按钮：新建数值、编辑属性、删除、上移、下移（Hint 显示名称）＋ 右侧数值预览。
  - `脚本库`：`ListCode`（脚本单元名 / 语言 / 行数）＋ 4 个 36×32 纯图标按钮：新建脚本单元、编辑属性、编辑脚本、删除脚本单元（Hint 显示名称）＋ 右侧脚本单元预览。
  - `资源文件`：`ListResources`（资源名 / 状态 / 相对路径）＋ 3 个 36×32 纯图标按钮：添加资源（风景图 + 绿加号）、移除引用（风景图 + 红减号）、刷新列表（循环箭头），Hint 显示名称 ＋ 右侧资源文本预览。
  - `模块信息`：游戏标题 / 存档前缀 / 作者 / 官网 / 欢迎信息 / 启用授权 / 授权标题 / 授权文本字段与带勾选盾牌图标的“应用模块信息”按钮。
- 主题：顶部“深色主题”复选框即时切换编辑器浅/深主题，覆盖主窗体、TreeView/列表、预览区、日志区、自绘下拉菜单、滚动条覆盖层与弹窗；两套主题均保持正文对比度。树/列表标题、图例与列头改为显式布局（Top/Height + Anchors），不再被后创建的原生控件覆盖；“输出与诊断”的“清空日志”改为带边框的中性按钮，不再是纯文字幽灵按钮。
- 缩放与布局：`PageMain` 随窗体伸缩，页签内部树/列表、Splitter 与预览区随宽度调整；顶栏 `LayoutResponsive` 在窄宽度（`PanelHeader.ClientWidth < 1240`）自动压缩统计芯片、工程信息切换为紧凑项目标题（按像素宽度用 `LazUTF8` 安全截断并加省略号）与短快捷提示，1100×700 最小约束下工程标题/统计芯片/快捷提示无重叠或裁切，默认 1360×860 保持完整信息。实机复核：1100×700 与 1376×919 主窗口、六页签、属性编辑弹窗截图均正常，全 6 工程 GUI smoke 全部 `RESULT: PASS`。

### 6.3 属性/脚本弹窗与脚本编辑器

- `TItemEditorDialog`：`zcontext_editor.itemdialog.lfm + .pas`；模态弹窗，标题为“节点属性编辑器 - 路径 … · 类型”；支持节点、任务、数值模块与脚本库单元四类对象。
- 左侧属性区位于滚动容器内，按对象类型动态显示字段（Root 入口、Interactive 的 OriginText / ActiveOriginTextIndex / VisibledTitle / PrintTriggerInfo、InteractiveSub 的 Detail / Jump / LinkTaskProgress / ActivePlanIndex / 弹窗与计划跳转标记/PlanJumpTable、PopupBack 的 Visible、Introduce 来源节点、任务的 Flag / Name / StateInformation / TriggerCycle / UsedTime / 状态复选框 / Text / Description、数值的 SymbolName / Name / Origin / Current / Description / DetailDescription 等）。
- 脚本区（“触发脚本”）：`启用脚本`、`符号名`、工具栏“补全提示 / 语法检测”与自绘代码编辑器 `TPascalEditor`（`zcontext_editor.pascaledit.pas`）：
  - 行号、当前行高亮、PascalScript 语法高亮（关键字、类型/标识符、字符串、数字、注释、运算符）；
  - 输入 `.` 自动弹出成员补全，输入 `(` 弹出参数签名提示，`Ctrl+空格` 手动触发补全，`Enter/Tab` 接受补全，`Esc` 关闭提示；
  - `F7` 手动语法检测；编辑后约 500ms 自动检测，底部状态区显示“通过 / 等待自动检查 / 未通过 + 首条中文诊断”，出错行在编辑器中标记；
  - 旧脚本片段/脚本库先由 `Z.ContextEngine.ScriptRewriter` 转换为 PascalScript 单元，再补齐旧宿主类型声明（`TContextEngineInteractiveNode` 等）交给内置 `Z.PascalScript` 解析器做静态语法检测；不执行用户脚本。另做本地结构检查（未闭合字符串/注释/括号、`begin-end` 配对）；
  - 补全符号表由当前工程上下文注入：节点、任务、数值模块、脚本单元及 PascalScript/宿主基础符号（`Node`、`HostGame()`、`NMVarToStr`、`ContextTree` 等）；
  - 补全/签名弹窗统一为中性视觉：补全列表 460px 宽、28px 行高、最多 9 行，`Surface` 底色 + `SurfaceAlt` 底部操作栏（`↑↓ 选择 · Enter 确认 · Esc 取消` 与匹配项计数），选中行使用 `AccentSoft` 背景 + 左侧强调条，名称加粗，描述与类型标签统一弱化为 `TextMuted`，右侧显示滚动条；不再使用彩虹色 KindColor 条与隔行底色。
  - 修复 LCL `TCanvas.TextOut` 在 `Brush.Style=bsSolid` 时给文字铺不透明背景色块的问题：弹窗与签名条绘制文字前统一 `Brush.Style := bsClear`，消除“整行蓝底/花屏”；`(` 调用提示改为底部 30px 中性提示条（左侧强调条 + 弱化“调用提示”标签 + 正文），超出宽度自动裁切。
  - 支持“返回属性编辑 / 展开脚本编辑”在属性与脚本全宽间切换；打开脚本弹窗时自动聚焦编辑器并调度一次自动检查。
- 按钮：`确定`（应用并关闭）、`应用`（写回内存模型并触发 `OnChanged`，主窗体标记工程已修改）、`取消`（有未应用修改时确认放弃）。
- 弹窗浅/深主题随主窗体当前主题同步：标题栏通过 `ApplyNativeTitleBarDark` 切换；`ApplyTheme` 统一设置页头/左右卡片/底栏/标签/输入框/自绘按钮与复选框；所有 `TEdit`/`TMemo`/符号名输入框去掉原生边框并使用主题填充色；深色下属性字段、复选开关、脚本编辑区与底部按钮均为深色一致外观，已实机截图复核浅/深两套弹窗。

### 6.4 编辑器点击路径

1. 启动：`zcontext_editor.exe`，或 `zcontext_editor.exe <v2工程目录>` 直接载入；状态栏与“输出与诊断”显示载入结果。
2. 浏览与预览：在 `上下文 / 任务 / 数值` 页点击树节点或列表项，右侧预览即时刷新；树节点带类型图标、颜色与跳转/弹窗/计划后缀。
3. 编辑对象：双击树节点/列表项，或选中后点工具条 `编辑属性`，或右键选编辑项，打开 `TItemEditorDialog`；切换 `深色主题` 可即时预览深浅主题。
4. 编辑脚本：在节点/任务/数值弹窗点 `展开脚本编辑` 或主工具条 `编辑脚本`；编辑脚本源码后观察自动语法检测或按 `F7`；输入 `.` / `(` / `Ctrl+空格` 使用补全与签名提示；`应用/确定` 写回。
5. 增删与排序：`上下文 / 任务` 页使用 `新建节点 / 新建任务 / 删除 / 上移 / 下移`；删除根节点/任务根会被拒绝。
6. 数值与脚本库：`数值` 页可筛选、增删、上下移与属性编辑；`脚本库` 页可新建脚本单元、打开属性/脚本编辑器与查看预览。
7. 模块信息与资源：`模块信息` 页填写后点 `应用模块信息`；`资源文件` 页可添加/移除/刷新资源引用并预览文本资源。
8. 验证/打包/运行：`校验工程` 输出校验摘要到日志；`打包工程` 先校验再生成 `.ctxpkg`；`运行预览` 启动同目录 `zcontext_runner.exe` 载入当前工程；菜单还支持清理字节码缓存、生成脚本模板、查看模块/宏信息等。
9. 保存/另存为、退出前未保存确认与旧版一致。

### 6.5 编辑器截图与复验

真实运行截图仅截取目标应用窗口自身内容（`PrintWindow`），不使用全桌面截图：

- `docs/screenshots/editor_light.png`：浅色主题，载入 `demos/darkroom`；顶部品牌/工程识别色/统计芯片/6 个图标 + 短标签快捷按钮、六中文页签、各页签 36×32 图标操作栏、Context 树彩色节点与徽标、色点式图例、右侧节点预览与底部“输出与诊断”均可见，快捷条与页签行之间有 4px 间距。
- `docs/screenshots/editor_dark.png`：同一工程切换深色主题后的主窗口，面板、树、预览、菜单栏与日志均切深色；自绘主题下拉菜单、树自绘深色滚动条、色点图例与“清空日志”中性按钮均已实机验证；1100×700 最小窗口下快捷提示切换为短句、工程标题按像素安全截断。
- `docs/screenshots/editor_dialog.png`：深色主题下的节点属性/脚本弹窗：扁平无原生白边字段、自绘深色复选框/按钮、脚本区行号/语法高亮、中文工具栏与“语法检查通过”状态；浅色弹窗同结构同步验证。另实机验证了自绘菜单的悬停/点击菜单项切换主题、Esc 与点击外部关闭，以及主窗体 1100×700 与 1376×919 布局。
- `demos/darkroom` 的 GUI smoke：`RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`。

### 6.6 编辑器自动化 smoke 覆盖

- `tests/editor_smoke`：无头核心测试覆盖多份样本加载/校验、增删节点/任务/数值/脚本、保存重载、打包非空。
- `zcontext_editor.exe --smoke <工程目录> [--smoke-save] [--result=<txt>]`：验证树构建、默认选中章节、节点文本/脚本代码/数值属性/任务加载/模块信息编辑回写、校验摘要；`--smoke-save` 把保存与回读校验写到系统临时目录，不改动原工程。

### 6.7 编辑器已知约束

- 节点 ID 允许直接修改，批量改 ID 时不会自动重写其他节点的 `jump`/`entry` 引用，需用“校验工程”发现失效路径后手工修正。
- `Task.UserVariants` 与 `Task.Log` 当前只保留在模型中，属性弹窗暂不直接编辑。
- 脚本语法检查为静态检查（不执行用户脚本）；旧脚本片段会先按旧规则重写并补齐旧宿主类型声明，极少数动态/自定义宿主调用可能在静态检查中报告未知标识符，需结合运行预览确认。
- 代码补全以工程符号表 + 内置基础符号为主，暂不提供跨文件语义重构/跳转定义。
- 列表（数值 / 脚本库 / 资源）在数据量超出可视区时仍使用 LCL 原生滚动条，深色下可能偏亮；后续可复用 `TZScrollOverlay` 覆盖，当前 demo 数据量未触发。
- 导出/导入翻译源菜单项仍为未启用占位；资源文件预览只对文本类资源显示正文，二进制资源显示大小与状态。
