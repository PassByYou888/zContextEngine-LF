# 运行器与编辑器 UI 设计说明

日期：2026-12-27
状态：M2-b 通用运行器 + M3 对话框编辑器（Lazarus/FPC LCL 标准控件，`.lfm + .pas` 成对文本设计）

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

编辑器按旧 `TextGame Context Editor` 的体系重构：以 `TTreeView` 上下文树为核心，单击树/列表即时预览，双击或右键 `Property...` 打开弹窗编辑；主窗体保留旧编辑器的页签分区、底部黑底绿字日志区以及 `File / Compile` 菜单。

### 6.2 主窗体与页签布局

- 主窗体 `TMainForm`：`zcontext_editor.main.lfm + .pas`；设计尺寸 1360×860，最小 1100×700，`Microsoft YaHei UI`，正文 12pt（`Font.Height=-16`），`Application.Scaled := False`。
- 菜单：
  - `File`：新建工程、打开工程、保存、另存为、退出。
  - `Compile`：打开脚本编辑器、清理字节码缓存、验证工程、模拟测试、编译为游戏包、生成脚本代码模板、查看模块 / 宏信息、导出翻译源（未启用）、导入翻译源（未启用）。
- 页签 `PageMain`：
  - `Context`：`TreeContext`（上下文树）＋ 工具条 New Node / Property... / 上移 / 下移 / Delete / 展开 / 折叠 / 脚本编辑器... ＋ 右侧节点预览只读框。树节点按类型着色并附带与旧编辑器一致的跳转后缀（如 `<jump 目标>`、`<popup jump 目标>`、`<jump plan table: index = N>`、`-= Introduce ... =-`）。单击预览，双击或右键菜单编辑；右键还提供 New Child / Property... / Move Up / Move Down / Delete / Expand Subtree / Collapse Subtree。New Node 弹窗按父节点类型约束可新建的节点类：Interactive / InteractiveSub / InteractivePopupBack / Introduce / Container。
  - `Task`：`TreeTask`（任务树）＋ 工具条 New Task / Property... / 上移 / 下移 / Delete / 脚本编辑器... ＋ 右侧任务预览；右键菜单提供 New Task / Property / Move Up / Move Down / Delete。
  - `Number`：筛选框 + `ListNumbers`（Name / Symbol Name / Script / Description）＋ New Number / Property... / Delete / 上移 / 下移 ＋ 右侧数值预览。
  - `Code House`：`ListCode`（Script Unit Name / Language / Lines）＋ New Unit / Property... / Delete / 脚本编辑器... ＋ 右侧脚本单元预览，用作脚本库与可复用代码单元管理。
  - `Resource File`：`ListResources`（Resource Name / Status / Relative Path）＋ Add Resource... / 移除引用 / 刷新 ＋ 右侧资源文本预览。
  - `Module information`：Game Title / Save File prefix / Author / Game web site / Welcome Info / 启用授权 / License Title / License Text 字段与“应用模块信息”按钮。
- 底部 `LogPanel`：`MemoLog` 为黑底绿字只读日志（加载、校验、打包、运行等输出）；其下为 `StatusBar`。
- 顶部整体采用对齐与锚点组合：`PageMain` 随窗体伸缩，页签内部的树/列表与预览区通过 `TSplitter` 或锚点分配宽度，底部日志面板固定在底部并随窗体高度调整；在默认尺寸与接近最小约束尺寸下控件无重叠。

### 6.3 属性/脚本弹窗

- `TItemEditorDialog`：`zcontext_editor.itemdialog.lfm + .pas`；设计尺寸 1080×780，最小 920×640，`Position = poMainFormCenter`。
- 左侧属性区位于滚动容器内，右侧为脚本编辑区，中间 `TSplitter` 可拖动；支持节点、任务、数值模块与脚本库单元四类对象。
- 节点弹窗按节点类动态显示字段：Root 的入口；Interactive 的 OriginText / ActiveOriginTextIndex / VisibledTitle / PrintTriggerInfo；InteractiveSub 的 Detail / Jump / LinkTaskProgress / ActivePlanIndex / UsesPopupJump / UsedPlanJump / NoVisibleTimeCanShowEffect / PlanJumpTable；PopupBack 的 Visible；Introduce 的来源节点；任务弹窗含 Flag / Name / StateInformation / TriggerCycle / UsedTime / 状态复选框 / Text / Description；数值弹窗含 SymbolName / Name / Origin / Current / Description / DetailDescription；脚本库单元含 Name / Source。
- 脚本区包含 Active、SymbolName、源码 Memo 与“展开脚本”按钮；旧脚本原文由 Z.PascalScript 重写器编译为可执行脚本。
- 弹窗内“确定”调用 `ApplyEdits` 写回内存模型并触发 `OnChanged`，主窗体刷新树/预览并标记工程已修改；取消不写回。

### 6.4 编辑器点击路径

1. 启动：`zcontext_editor.exe`，或 `zcontext_editor.exe <v2工程目录>` 直接载入；状态栏与日志显示载入结果。
2. 浏览与预览：在 `Context` / `Task` / `Number` 页点击树节点或列表项，右侧预览即时刷新；树节点后缀显示跳转/弹窗/计划表线索。
3. 编辑对象：双击树节点/列表项，或选中后点工具条 `Property...`，或右键选 `Property...`，打开 `TItemEditorDialog` 修改属性/脚本，确定后写回内存模型。
4. 增删与排序：`Context` / `Task` 页使用 New Node / New Task、Delete、上移、下移；New Node 会弹出父节点类型允许的新建类列表；删除根节点/任务根会被拒绝。
5. 数值与脚本库：`Number` 页可筛选、增删、上下移与属性编辑；`Code House` 页可新建脚本单元、打开属性/脚本编辑器与查看预览。
6. 模块信息与资源：`Module information` 页填写模块信息后点“应用模块信息”；`Resource File` 页可添加/移除/刷新资源引用并预览文本资源。
7. 验证/打包/运行：`Compile → 验证工程` 输出校验摘要到日志；`Compile → 编译为游戏包...` 先校验再生成 `.ctxpkg`；`Compile → 模拟测试` 与工具条脚本编辑器用于检查脚本与流程；`Compile → 生成脚本代码模板` 生成脚本骨架；编辑器菜单还支持清理字节码缓存和查看模块/宏信息。
8. 菜单 `Compile → 打开脚本编辑器` 聚焦当前选中对象的脚本区；保存/另存为、退出前未保存确认与前一轮一致。

### 6.5 编辑器截图与复验

- `docs/screenshots/editor_light.png`：载入 `demos/darkroom`，显示旧风格六页签、Context 页左侧上下文树、右侧节点预览与底部黑底日志；树节点带跳转/计划后缀。
- 已验证默认尺寸与接近最小约束尺寸（窗口外框约 1100×700）：页签、工具条、树、预览区、底部日志区无重叠，树与预览区可滚动。

### 6.6 编辑器自动化 smoke 覆盖

- `tests/editor_smoke`：无头核心测试 5 样本加载/校验、增删节点/任务/数值/脚本、保存重载、打包非空全部 PASS。
- `zcontext_editor.exe --smoke <工程目录> [--smoke-save] [--result=<txt>]`：验证树构建、默认选中章节、节点文本/脚本代码/数值属性/任务加载/模块信息编辑回写、校验摘要；`--smoke-save` 把保存与回读校验写到系统临时目录，不改动原工程；`demos/darkroom` 得到 `RESULT: PASS project=darkroom tree=5 summary=错误 0 项，提示 0 项`。

### 6.7 编辑器已知约束

- 节点 ID 允许直接修改，批量改 ID 时不会自动重写其他节点的 `jump`/`entry` 引用，需用“验证工程”发现失效路径后手工修正。
- `Task.UserVariants` 与 `Task.Log` 当前只保留在模型中，属性弹窗暂不直接编辑。
- 编辑器当前只有浅色主题（运行器有浅/深色切换）。
- 导出/导入翻译源菜单项仍为未启用占位；资源文件预览只对文本类资源显示正文，二进制资源显示大小与状态。