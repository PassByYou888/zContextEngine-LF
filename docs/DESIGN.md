# 设计说明（zContextEngine-LF）

日期：2026-12-27
状态：进行中（M1 完成；M2-a 脚本宿主完成；M2-b 通用运行器完成：无头会话层 + LCL GUI 运行器；M3 编辑器已按旧 TextGame 编辑器形态重构为六页工作区 TreeView + 弹窗属性/脚本编辑，并完成运行器缩放自适应与内置能力对齐）

## 1. 来源与目标

- 来源：旧 TextGame 体系（本地旧工程目录）——编辑器（VCL/Delphi 10.3.3，含商业 paxCompiler 源码）、FMX 运行引擎、6 份按作品/语言复制的 Delphi 工程、`TextGame Project` 目录树数据、2018 年的 Cache 试验。
- 目标：改成“**通用引擎 + 数据包**”的 Z 系可编译形态：FPC/Lazarus 为主、Delphi 轻量兼容；脚本由 Z.PascalScript 承载；提供运行器 / 编辑器 / CLI / MCP；开源发布。

## 2. 已核实的事实（决定了改造路线）

1. 运行期核心 `Z.ContextEngine.*` 早已是纯数据驱动：
   - `TContextInterfaceDataEngine.Create(GamePackage: TCore_Stream)` 读取 `[ASize:int32][zlib 压缩的 DFE]`；
   - DFE 内依次是：NodeData 流、TaskStream、NumStream、ResFileStream，随后是 `Title / StateFilePrefix / Author / Web / WelcomeInfo`；
   - 节点/任务/数值都从编译后的 DFE 流恢复（`BuildNodeContextFromCompiledStream` / `BuildTaskFromCompiledStream` / `TNumberModuleList.LoadFromStream`），**与 Pascal 符号表无关**。
2. 老编辑器生成的 `Game.<flag>.pas` 里的 `C_GamePackageBuffer` 就是完整的游戏包（`C_AddionalPackageBuffer` 只是 License/Logo 附加元数据）。样本《悟空与牛魔王》包 16,957 字节。
3. 已在 FPC 3.2.2（lazbuild，Win64）验证：
   - `src/core` 6 单元 + `Z.Core / Z.DFE / Z.ListEngine …` 编译通过（`tests/core_smoke`）；
   - 纯数据包直接加载并推进：title=悟空与牛魔王、root children=20、Loaded 后进入 `0:2:4`（5 行文本、2 个可见选项）。
4. 旧包内文本是 **GBK（ANSI）** 字节（`OriginText` 原样为 GBK）；旧核心的 `ManualMacro` 经 `U_String` 按系统 ANSI 代码页转换，在非 UTF-8 系统会把文本变成 `?`。**fork 已改为字节透明扫描**（分隔符是 ASCII，UTF-8 与旧 GBK 都能原样保留/展开），v2 统一存 UTF-8，`Macro()` 后中文正常。
5. 旧脚本不是独立数据，而是编辑器译进生成的 Pascal 单元事件钩子（`SetInteractiveSubNodeTriggerIntf(...)` 等）；脚本原文在旧工程节点 txt 的 `[Script]` 段里。新模型必须把脚本变成数据，由脚本 VM 统一挂载。

## 3. 目标架构

```
旧工程(文本树) ──迁移器──> 新工程格式(v2: 工程 json/ini + 脚本) ──打包器──> .ctxpkg(DFE 包/资源包)
                                                     │
                                                     └──> 运行器 (Lazarus LCL) + Z.PascalScript 宿主
                                                     └──> 编辑器 (Lazarus LCL)
```

- **L0 核心库**：`Z.ContextEngine.*`（双编译器）；运行器负责把 v2 数据构造成运行期对象（节点/任务/数值），或编译为 DFE 包再交给 `TContextInterfaceDataEngine.Create`。
- **L1 脚本**：宿主 API 暴露 `Engine / NM / Task / Node / Macro ...`；脚本按路径/符号绑定到节点事件（OnVisible/OnJump/OnDestroy/Loaded/Progress 等）；旧脚本中的 `Game.NM_x` / `Game.Node_y` 由迁移器改写或在宿主符号表中注册同名符号。
- **L2 数据**：v2 文本格式（可 diff、带 schema 版本）+ 二进制包（DFE 压缩，兼容旧 core 的包结构）。
- **L3 运行器**：Lazarus/FPC；以 LCL `.lfm + .pas` 设计源实现场景文本、选项按钮（超过 8 项滚动）、任务详情、数值面板、存档/读档/重新开始/关于作品；左右栏与右栏列表使用对齐/自适应布局，避免窗口缩放走样；观感升级时再评估 Z.DrawEngine.UI 渲染主壳。
- **L4 编辑器**：Lazarus/FPC `.lfm + .pas`，保留旧 TextGame Context Editor 体系：Context / Task / Number / Code House / Resource File / Module information 六页工作区（左侧活动栏切换），`TTreeView` 上下文树（带跳转/弹窗/计划表后缀）单击预览、上下文右侧上下列表/脚本双窗预览、双击/右键打开非模态多窗口属性与脚本编辑（SynEdit + TSynCompletion），可折叠输出面板与 File/Compile 菜单；数据结构升级为 v2，编辑器形式不变。
- **L5 配套**：CLI（pack/validate/run）、MCP、demo 矩阵、pmmake、自包含依赖、门禁、GitHub/Gitee/zpascal.net 发布。

## 4. 旧工程数据格式要点（供迁移器使用）

- 目录树：每个节点一个目录 + 同名 `.txt`，父节点 `[Nodes]` 段列出子节点 `ID=ClassName`（旧版用 `id:ClassName`）。
- 分隔符：新文件 `Key=Value`，更老的文件 `Key:Value`（同一工程内混用，实测《野人传奇》等为冒号写法）。解析时取 `=`/`:` 中最先出现者切分，允许值里再含另一种符号。
- 节：`[Main]`（ID、Class、Text）、`[Editor]`、`[Jump]`、`[Visible]`、`[Detail]`、`[ScriptOptions]`、`[Script]`（Pascal 片段）、`[PlanJump]`、`[PlanJumpTable]`、`[Text]`、`[view]` 等。
- 字符串有 `___base64:<base64 of UTF-8>` 与明文两种历史写法（实测仅 `Detail` 字段出现 29 处）；迁移时解码为明文 UTF-8。
- 编码：优先 UTF-8；非法 UTF-8 时按 GBK(cp936) 解码转 UTF-8（实测 5 个真实工程均为 UTF-8 文件，GBK 转换计数 0）。
- 数值模块 `.number` 是 DFE：逐项 `Name / SymbolName / Description / DetailDescription / OriginValue(Variant) / CurrentValue(Variant) / ScriptActived(bool) / ScriptCode(strings) / ScriptStyle(string)`；打包时只写前 6 项（与运行核心 `TNumberModuleList.LoadFromStream` 对齐），脚本保留进 v2。
- 任务 `.task` 是 DFE：`Class(!Base|ClockTimeBase) / ChildCount / ID / Visible / Extracted / Silence / Name / Flag / Text / Description(strings) / StateInformation / States(opened,finished) / Log(strings) / UserVariants / ScriptActived / ScriptStyle / ScriptCode(strings)`，`ClockTimeBase` 追加 `EnabledTimer / TriggerCycle / UsedTime`；子任务为递归 DataFrame。打包时省略脚本三字段（与运行核心 `TTaskBase.LoadFromDataFrame` 对齐）。
- 资源：旧工程 `Resource/` 目录复制到 v2 `resources/`，打包时按旧编辑器方式写入 `TObjectDataManager` 流（`/` 下按文件名索引）。

## 4.1 v2 数据格式（`schema: zcontext-v2`, `schemaVersion: 2`）

一个 v2 工程是一个目录：`project.json`（UTF-8，2 空格缩进，可 git diff）+ `resources/*`（原始资源文件）+ 迁移器附带的 `migration-report.txt`。

```
project.json
  schema / schemaVersion
  meta: title, stateFilePrefix, author, web, welcome[]
  license: activated, title, text[]          # 仅编辑器/发布用，不进运行包
  root: Node                                  # 节点树（含 root 的 entry 路径）
  tasks: Task                                 # 任务树根（!Base）
  numbers: Number[]                           # 数值模块
  resources: string[]                         # resources/ 下的文件名（排序）
```

节点通用字段：`id, class, text, expanded?, script?, children[]`；脚本：`{active, style, code[], usedSymbolName?, symbolName?}`（脚本整段原文保留，后续由 Z.PascalScript 宿主消费）。

各节点类的专有字段：

- `Root`：`entry`（入口交互节点路径，如 `0:2:4`）。
- `Interactive`：`visibledTitle, originText[], printTriggerInfo, activeOriginTextIndex, originTextTable[][]`。
- `InteractiveSub`：`usesPopupJump, jump, visible, detail, usedPlanJump, planJumpTable[], activePlanIndex, noVisibleTimeCanShowEffect, linkTaskProgress`。
- `InteractivePopupBack`：`visible`。
- `Introduce`：`introduceNode`。
- `Container` / `Base`：无专有字段，仅通用字段。

任务字段：`class, id, visible, extracted, silence, name, flag, text, description[], stateInformation, stateOpened, stateFinished, log[], userVariants{}, script, clock?{enabledTimer, triggerCycle, usedTime}, children[]`。

数值字段：`name, symbolName, description, detailDescription, origin, current, script?`（Variant 以 JSON 标量保存；打包时按自然类型还原为 Variant）。

打包（`TV2Project.Pack`）输出的 `.ctxpkg` 与旧 `C_GamePackageBuffer` **完全同构**：`[ASize:int32][zlib( DFE{NodeStream, TaskStream, NumStream, ResStream, Title, StateFilePrefix, Author, Web, Welcome[]} )]`，所以现有 `TContextInterfaceDataEngine.Create` 不需要改动即可加载。

## 5. 里程碑

- **M1-a（已完成）**：仓库骨架、核心库入仓、FPC 编译冒烟、旧包加载探针。
- **M1-b（已完成）**：
  - `src/v2/Z.ContextEngine.V2.pas`：v2 模型、fpjson 读写、DFE 打包器（节点/任务/数值/资源四流）；
  - `src/v2/Z.ContextEngine.V2.Legacy.pas`：旧工程迁移器（`Key=Value`/`Key:Value`、`___base64:`、GBK 回退、`.moduleinfo/.number/.task/Resource/`）；
  - `tools/ctxmig` 命令行：`migrate / pack / info / legacy-info`；
  - 5 个真实旧作品迁移 → 打包 → 核心加载，与旧包节点树/数值/任务/资源/点击状态全量指纹一致（`tests/v2_verify`，全 PASS）；
  - 核心 `ManualMacro` 改为字节透明（UTF-8 / GBK 都不再被系统代码页破坏）。
- **M2-a（已完成）**：Z.PascalScript 脚本宿主（`src/script/Z.ContextEngine.ScriptHost.pas`）+ 旧脚本重写器（`src/script/Z.ContextEngine.ScriptRewriter.pas`）+ 核心回调上下文补丁。5 个真实样本 808 个脚本全部编译通过，生命周期、25 步交互与数字模块 `DoClick` 均 `errors=0`（`tests/script_smoke`）。
- **M2-b（已完成）**：通用运行器。可复用无头会话层 `src/runner/Z.ContextRunner.Session.pas`（加载 v2 工程/`.ctxpkg`、驱动引擎生命周期、场景/选项/数值/任务/日志 API、显式路径存读档）+ 回归 `tests/runner_smoke`；LCL GUI 运行器 `apps/zcontext-runner/`（`.lfm + .pas`、8 个预声明选项按钮、数值/任务/日志面板、浅/深色主题、`--smoke`）。5 个真实样本各 20 步 + 存档读档全 PASS；真实窗口截图见 `docs/screenshots/`，UI 说明见 `docs/UI_DESIGN.md`。
- **M3**：编辑器（LCL）。
- **M4**：CLI/MCP、Demo 矩阵、文档截图、双平台发布与知识库回写。

## 6. 待老张确认

- UI 路线：运行器首版 LCL 标准控件（默认） / 直接上 Z.DrawEngine.UI 渲染主壳 / 混合。
- 旧脚本迁移策略：先只迁样板，还是 6 个作品全量。
- 仓库最终命名与许可协议。

## 4.2 M2-a 脚本宿主设计（`src/script/`）

### 回调上下文

旧核心在触发器调用前把当前节点/任务/数字模块存进全局对象；重构版新增 `src/core/Z.ContextEngine.Callback.pas`，提供 `ContextCallbackObject`、`SaveCallbackContext`、`RestoreCallbackContext`，并在 `Node / InteractiveNode / Task / NM_LIB` 的每处触发器调用前保存/恢复上下文，使脚本宿主能准确知道“当前脚本属于哪个节点/任务/数值模块”。核心改动对旧包行为保持字节级兼容，`tests/v2_verify` 5 样本仍全部 PASS。

### 脚本宿主（`Z.ContextEngine.ScriptHost.pas`）

- `TContextScriptUnitProvider` + `TCompiledScript`：从 v2 `scriptUnits` 读取旧工程脚本库，按需编译/缓存脚本片段并做单元解析。
- `TContextScriptRuntime`：创建 `TZPascalScriptEngine`，注册宿主模块、回调包装类与全局辅助函数，把节点/交互节点/任务/数值模块的触发器适配到脚本方法；创建时设置 `GActiveRuntime`，保证 `Install/Loaded/Update` 阶段也能触发脚本。
- 宿主 API：`Game.InterfaceEngine`（数据引擎）、`Game.NM_<name>`（数值模块）、`Game.T_<name>` / `Game.Task`（任务）、`Game.Node_<name>` / `Game.Node`（节点）、`Instance.Data`（当前对象）等；旧脚本里的对象创建/释放写法映射为空实现，避免旧 VCL 对象生命周期依赖。

### 旧脚本重写器（`Z.ContextEngine.ScriptRewriter.pas`）

把编辑器生成的旧 Pascal 脚本片段落成 Z.PascalScript 可解析的单元，规则全部以真实样本回归驱动：

- 符号映射：`Game.InterfaceEngine` → `HostGame().Engine`；`Game.NM_x` → `HostGame().NM('x')`；`Game.T_x` / `Task`、`Game.Node_x` / `Node`、`Instance.Data`、`UserVariants`（`UVGet/UVSet`）同类映射。
- 剥离旧类型强转与项目库限定符；`TCoreClassListForObj`/`TObject.Create` 返回 `nil`；删除 `DisposeObject`；数字模块枚举改为 `HostGame().Engine.NumberCount/NumberByIndex`；`DecodeDate/DecodeTime` 改为辅助函数。
- `procedure OnClick(var Handled)` 改写为 `function OnClick: Boolean`；空 `case` 分支 `1,2,3:;` 改写为 `begin end`；剔掉脚本尾部旧主块。
- 词法修正：符号与数字之间补空格（Z.PascalScript 会把 `x-1` 当有符号字面量）。
- 中文兼容：Z.PascalScript 的 `Load` 在 FPC 下无法直接解析非 ASCII 字面量。重写器先把字符串字面量里的非 ASCII 字符转成 Pascal `#<十进制码点>` 字符 token、注释内非 ASCII 替换为 `?`，输入编码兼容 UTF-8 与旧 GBK/CP936 源码。

### 验证（`tests/script_smoke`）

- 构建阶段：`script_smoke samples/v2/<name>` 只编译全部脚本，5 样本 `wukong 225/225、jp 214/214、en 224/224、yeren 123/123、imbigboss 22/22`，合计 808 个脚本，全部 `errors=0`。
- 运行阶段：`--run` 安装/加载/更新，随后 `--play=N` 按可见交互子节点推进并打印屏幕文本；`--clicknm` 遍历数字模块执行 `DoClick`。5 样本全部 `errors=0`。
- 本次同时修复核心 `TNumberModuleList.ManualMacro` 在 FPC UTF-8 源码模式下逐字节拼接导致中文变 `?` 的问题（改为按字节复制并标记 UTF-8 代码页）。

## 4.3 M2-b 通用运行器设计（`src/runner/` + `apps/zcontext-runner/`）

### 无头会话层（`Z.ContextRunner.Session.pas`）

- `LoadPath(path)` 自动识别：目录且含 `project.json` → v2 工程（`TV2Project.LoadJsonFile → Pack(resources) → TContextInterfaceDataEngine → TContextScriptRuntime.Build → Install/Loaded/Update`）；其余文件 → `.ctxpkg` 包（仅核心数据引擎加载，无脚本运行时）。
- 统一对外 API：`Title / SourceName / SceneText / ChoiceCount / ChoiceText / ClickChoice / NumberCount / NumberText / NumberClick / TaskCount / TaskText / Log / HasScripts / ExecutedCalls / Progress`，以及 `SaveState / LoadState`。
- 存档用显式文件路径：`FEngine.SaveToStream(TMS64)` + `TMS64.SaveToFile`；读档 `TMS64.LoadFromFile` + `FEngine.LoadFromStream` 后刷新场景，避免核心旧式路径前缀与自动后缀。`runner_smoke` 验证读档后场景与数值一致。
- 文本编码：单元加 `{$CODEPAGE UTF8}`；引擎内部的 ANSI/SystemString 与 runner 的 UTF-8 字符串经 `RunnerSysToUtf8` 边界转换，避免二次编码乱码。

### LCL GUI 运行器（`apps/zcontext-runner/`）

- 完整 `.lfm + .pas` 标准控件实现，桌面 UI 布局、字号、主题、点击路径与截图见 `docs/UI_DESIGN.md`。
- 选项按钮为 8 个预声明 `TButton`（`ChoiceBtn0..7`），运行期只改 `Visible/Caption/Enabled`，不动态 `Create` 控件；超过 8 个时状态栏提示。
- `--smoke <path> [--steps=N] [--save=file] [--result=file]`：无人工交互地载入、循环点击第一个选项、触发数值动作、存读档比对场景并写结果文件后自动退出。
- 工程由 `pmmake.pms` 登记；仓库内已自带 `dep/CoreLibrary` 与 `dep/ScriptEngine`，`.lpi` 只使用仓库相对路径（M4-c）。
- Windows/LazUtils 首次 `WideCompareText` 可能抛一次系统错误码异常（OS Code 6），`zcontext_runner.lpr` 启动最前面预热一次并忽略，后续比较正常。

### 验证

- `tests/runner_smoke`：5 样本（`yeren 133 / wukong 267 / jp 256 / en 266 / imbigboss 30` calls）+ `out/wukong/v2.ctxpkg` 全部 PASS，含存档/读档后场景与数值一致。
- `zcontext_runner.exe --smoke`：5 样本各 20 步 + `--save` 存读档全部 `RESULT: PASS fails=0`；浅色/深色窗口截图见 `docs/screenshots/runner_light.png`、`runner_dark.png`。

## 4.4 M3 对话工程编辑器设计（`src/editor/` + `apps/zcontext-editor/`）

### 无头编辑与校验核心（`Z.ContextEditor.Core.pas`）

- 与 LCL 解耦，桌面编辑器、后续 CLI/MCP 共用同一组结构操作：节点路径计算与查找、子节点/任务 ID 分配、按父节点类型自动选择默认类、增删节点/任务/数值模块/脚本库单元、复制资源到 `resources/`、保存 `project.json`、打包 `.ctxpkg`。
- `ValidateProject(P, ResourcesDir)` 返回 `TContextValidation`（Errors/Warnings 分列）：检查根节点与入口、同一父节点下 ID 重复、节点路径冲突、选项 `jump` 与引导 `introduceNode` 目标存在、交互节点正文/索引范围、任务计时周期、数值符号名重复与标识符格式、脚本库重名、启用脚本为空、资源文件缺失等。
- 保存与打包封装为 `SaveProjectToDir` / `PackProjectToFile`，复用 `TV2Project.SaveJsonFile` 与 `TV2Project.Pack(resources)`；打包前由编辑器执行同一套校验。
- 修复 v2 核心 `TV2Project.SaveJsonFile` 的 UTF-8 BOM 写入缺陷：旧写法用 `#$EF#$BB#$BF + RawByteString(s)` 触发 RTL 代码页转换，把 BOM 写成 `EF BB 3F`，导致保存后的 `project.json` 无法重载。现改为直接写 3 字节 BOM、正文 UTF-8 与 CRLF。

### LCL GUI 编辑器（`apps/zcontext-editor/`）

- 保留旧 `TextGame Context Editor` 的完整编辑形态：左侧活动栏切换六页内容（上下文 / 任务 / 数值 / 脚本库 / 资源文件 / 模块信息，`PageMain.ShowTabs=False`）+ `TTreeView` 上下文树 + 单击即时预览（右侧上 ListView 字段 + 下只读 SynEdit 脚本双窗）+ 双击/右键打开非模态多窗口属性与脚本编辑（可同时打开多个节点对照）+ 顶部品牌头栏工程条与可折叠输出面板 + 四段状态栏 + `Ctrl+P` 快速跳转；界面全汉化，Windows 原生单主题。
- 视觉体系：编辑器回归 Windows 原生单主题，主窗与编辑窗全部用原生控件（`TBitBtn`/`TCheckBox`/`TPanel`/`TListView`/`TTreeView`/`TPageControl`/`TSynEdit` 等），仅在原生按钮上点缀 24×24 图标（`assets/icons/ui/*.png` → `zcontext_editor.uiicons.lrs`）。旧 `zcontext_editor.visuals.pas`、`zcontext_editor.controls.pas`、`zcontext_editor.pascaledit.pas` 自绘/主题/自研编辑器保留为历史代码但不再被主窗引用。
- 属性/脚本编辑窗口：`zcontext_editor.itemdialog.lfm + .pas` 为非模态多窗口，按对象类型动态显示原生属性控件，布局对应旧 Delphi 编辑器专用控件：节点/任务类型用下拉框，Interactive 的 `OriginTextTable` 用带图标按钮/删除/编辑/双击的 `ListView` 与多行文本对话框，InteractiveSub 的 `PlanJumpTable` 用带图标按钮/删除/编辑/双击和活动计划勾选的 `ListView`，关联任务用任务下拉框，Root/InteractiveSub/Introduce 的跳转目标用只读路径框 + 带节点类型图标的节点树选择器；右侧为 SynEdit 脚本区与图标化“代码补全 / 语法检查”按钮，可同时打开多个节点互相参照，同一对象重复打开时置前复用。字段显隐与旧 Delphi 表单对齐：Base/Container/!Base 隐藏脚本区，仅 Interactive/InteractiveSub/InteractivePopupBack 显示“使用符号/符号名”（`ChkScriptUsedSymbol` 决定回写 `UsedSymbolName` 与 `SymbolName`），Root/Task/Number 不显示符号字段，Task 计时字段只在 `ClockTimeBase` 显示。
- 工具条图标：`assets/icons/ui/*.png`（20 个 24×24 RGBA）写入 `zcontext_editor.uiicons.lrs`，经 `LoadToolIcons` 载入 `ImagesTool`；素材由 GPU（CUDA）上的 zSDCPP（stable-diffusion.cpp，sd-turbo/sd15）生成后去底、裁剪与局部合成。主窗口改造成 Z Context Studio IDE 工作台：54px 品牌头栏 + 右侧 6 个“图标+文字”快捷按钮（新建/打开/保存/校验/运行/打包，窄窗口收缩为 34px 纯图标按钮并保留 Hint）；38px 工程标签条显示识别色块、标题/目录、未保存状态与 `Ctrl+P 跳转` 提示；72px 左侧活动栏用 6 个 `TSpeedButton` 切换六页内容（`PageMain.ShowTabs := False`，选中项粗体与蓝色指示条）；各页操作按钮统一为图标+文字并带标题计数；底部可折叠输出面板与 28px 四段原生状态栏（选择状态/工程统计/数据格式/快捷键），页切换时刷新当前选中状态。快速跳转对话框 `TQuickJumpDialog`（`zcontext_editor.quickjump.lfm + .pas`）把当前工程的上下文节点、任务、数值、脚本库单元和资源包装为只读条目，按类型/名称/路径·摘要三列展示，空格分词 AND 筛选并支持 ↑↓、Enter、双击、Esc；跳转后切页、展开祖先节点/定位列表项并刷新预览与状态栏。节点选择器 `TNodePickerDialog` 继续挂载同一套 `TypeClassIcon` 节点类型图标。
- 脚本编辑器：改用 Lazarus 官方 SynEdit（`TSynEdit` + `TSynFreePascalSyn` + `TSynCompletion`，`zcontext_editor.lpi` 增加 `SynEdit` 依赖包）。LFM 中为编辑区与只读预览区完整写入 `Keystrokes` 默认快捷键表（回车、方向键、Home/End/PageUp/PageDown、Ctrl+C/V/X/A/Z 等）；高亮按 Lazarus 内置 Delphi 方案配置（关键字藏青加粗、注释绿斜、字符串/数字蓝、指令青）；支持行号、当前行高亮、`.` 与 `Ctrl+空格` 成员补全、`(` 弹出光标下方签名浮窗 `TSignHintForm` 并同步页脚提示、`F7` 与编辑后约 600ms 自动语法检测。补全/签名改由仓库内嵌的官方 `Z.PascalScript.IntelliSense`（`dep/ScriptEngine/Z.PascalScript.IntelliSense.pas`）提供，`zcontext_editor.intellisense.pas` 负责把旧式脚本片段包装成临时单元、注入宿主声明与 `_EdRecv` 接收者类型，并用 `CharColToByteCol` 把 SynEdit 的 UTF-8 字符列转成引擎字节列；补全列表 `CompletionPaintItem` 自绘白底/淡蓝选中/灰色详情（右侧预留 20px 滚动条宽度），签名浮窗 `TPaintBox` 自绘白底圆角参数高亮。旧脚本片段经重写器转换后引擎行号由 `MapRewrittenLineToOriginal` 按行相似度映射回编辑器原始行号，手动检查时错误行跳转并整行选中定位，自动检查只更新状态不抢光标。
- 语法检查：`zcontext_editor.scriptcheck.pas` 将旧脚本片段/脚本库经 `Z.ContextEngine.ScriptRewriter` 转为 PascalScript 单元，补齐旧宿主类型声明（`TContextEngineInteractiveNode` 等）后交给 `Z.PascalScript` 静态解析器检测（不执行脚本），并叠加本地结构检查（未闭合字符串/注释/括号、`begin-end` 配对），报告统一中文化；`FirstDiagnosticLine` 同时解析英文 `line N` 与编译器中文诊断中的 `第 N 行`；因改写会加单元头、移动 var 区并内联替换宿主表达式，`MapRewrittenLineToOriginal` 在统一 CRLF/CR 换行后用 LCS 行相似度与邻行上下文把引擎行号还原为原始编辑器行号，保证错误行选中与状态提示一致。
- 工作台与菜单：原生 `TMainMenu` 保留（视图菜单含快速跳转... Ctrl+P 与显示/隐藏输出面板）；54px 品牌头栏承载新建/打开/保存/校验/运行/打包六个快捷按钮、38px 工程条显示工程信息与快捷键提示、72px 活动栏切换上下文/任务/数值/脚本库/资源/模块六页；各页 `属性 / 脚本 / 上移 / 下移 / 删除 / 展开折叠` 等操作按钮为图标+文字，右键菜单保留旧编辑器的跳转 / 弹窗 / 计划表线索。
- 切换选择时自动 `ApplyCurrentEdits` 到内存模型；有未保存修改时在切换/关闭/重载前确认。`--smoke <v2工程目录> [--smoke-save] [--result=<txt>]` 在窗口内自动验证树构建、默认选择、节点/脚本/数值/项目/任务属性读取与回写、校验日志，并可对临时副本测试保存/重载 UTF-8 往返后退出。

### 验证

- `tests/editor_smoke` 5 样本全部 `RESULT: PASS samples=5 fails=0`：加载 + 校验 0 错误（wukong 53 / yeren 53 / jp 19 / en 19 / imbigboss 0 条提示），并验证增删节点/任务/数值/脚本单元、保存重载与打包非空。
- `zcontext_editor.exe --smoke <v2工程目录>` GUI smoke 覆盖 darkroom 与 5 样本全部 PASS（imbigboss tree=44 / en 317 / jp 323 / wukong 319 / yeren 264；wukong 样本 `错误 0 项，提示 53 项`）；实机验证 Windows 原生单主题 Z Context Studio IDE 工作台主窗（活动栏六页切换、上下双窗预览、可折叠输出面板、四段响应式状态栏）、`Ctrl+P` 快速跳转（上下文/任务/数值/脚本库/资源五类目标及单击选中后 Enter 跳转）、图标化属性/脚本弹窗、官方 ScriptEngine IntelliSense 成员补全（`Game.` 212 项）与签名浮窗（`Game.Engine.PostTextInfo(`）、快捷功能键、语法错误整行定位；截图 `docs/screenshots/editor_compact.png`、`editor_task_workbench.png`、`quickjump.png`、`dialog_interactive_v3.png`、`completion_popup.png`、`signature_popup.png`。

## 4.5 M4-a 通用 CLI 与 UTF-8 编码链路

### CLI（`tools/zcontext-cli/`）

- 单文件控制台程序 `zcontext_cli.lpr`，直接复用 `TContextRunnerSession` 与 `Z.ContextEditor.Core`：
  - `version`：输出版本与命令集。
  - `info <path>`：输出工程/包标题、来源、当前场景、选项、数值、任务、脚本状态、调用次数与日志通道。
  - `play <path> [--steps=N] [--choice=K] [--save=file] [--load=file]`：载入后按步推进并点击选项，可先读档再推进/存档，输出场景快照。
  - `validate <project_dir>`：调用 `ValidateProject` 输出 `ok/errors/warnings`。
  - `pack <project_dir> <out.ctxpkg>`：校验后打包并输出产物文件名。
- 输出统一为 UTF-8 JSON：控制台启动调用 `SetConsoleOutputCP(65001)`，stdout 用 Windows `WriteFile` 写原始 UTF-8 字节，避免 cmd/PowerShell 代码页改写；JSON 用 `fpjson` 构造并在 `SceneJson` 中显式用 `TJSONString.Create(U8(...))` 包装所有字符串，避免 `TJSONArray.Add` 的 Ansi/Unicode 重载产生代码页转换。
- `.lpi` 采用单 Default 构建模式 + 顶层 `<CompilerOptions>`（`CustomOptions=-FcUTF8` 与搜索路径），否则 lazbuild 会忽略模式内的搜索路径。

### 编码修复（DFE Variant 与 Session 文本）

- 发现 FPC 下 `Z.DFE.pas` 的 `TDF_Variant.SaveToStream/LoadFromStream` 通过 `SystemString(FBuffer)` / `.Text` 转换 Variant 字符串，会把 UTF-8 中文按系统 ACP 转换并在后续 UTF-8 解释时变成 `?`/乱码，导致中文数值（如「0点0分」）在打包、存读档后丢失。
- 仓库新增 `dep/CoreLibrary/Z.DFE.pas`：保存时 `VarToWideStr → UTF8Encode → TPascalString.Bytes` 写 UTF-8，读取时按 `TPascalString.Bytes` 还原为 UTF-8 Variant；所有项目的 `.lpi` 与 `pmmake.pms` 都从 `dep/CoreLibrary` 编译该补丁版本。
- `Z.ContextRunner.Session` 的文本边界改为纯字节 `UTF8String` 拼接：`U8FromSys/U8FromStr/U8Var` 只做原始字节复制或 UTF-8 编码，`RawToStr` 直接 `Move` 回 `string`；所有中文日志/状态（`[图片]`、任务状态、错误前缀、数值文本）不再经过 `string + UTF-8 literal` 的隐式代码页转换，避免出现截字节或 `?`。

### 验证

- CLI 5 样本 `info/validate/pack/play/save/load` 全部 `ok=true`；`imbigboss` 数值显示 `NM_NowTime = 0点0分`、`NM_NowDate = 200年1月1日`，存档重载后保持中文；`.ctxpkg` 可被 `tests/package_probe` 正常解析。
- 重新构建并回归 `core_smoke / script_smoke（808 脚本 errors=0）/ runner_smoke（5 样本 PASS）/ editor_smoke（samples=5 fails=0）`，GUI 运行器与编辑器 `--smoke` 通过。

## 4.6 M4-b stdio MCP 服务（`tools/zcontext-mcp/`）

### 协议与传输

- 单文件控制台程序 `zcontext_mcp.lpr`，直接复用 `TContextRunnerSession` 与 `Z.ContextEditor.Core`，不引入第三方 MCP SDK。
- 传输采用 MCP stdio 约定的 JSON-RPC 2.0 单行消息：stdin 以 Windows `ReadFile` 按字节累积并以 LF 切分（忽略 CR），stdout 以 `WriteFile` 输出 UTF-8 字节；所有响应使用 `fpjson.AsJSON` 紧凑序列化，保证每条消息严格单行、无内嵌换行，不向 stdout 写诊断信息。
- 支持方法：`initialize`（返回 `protocolVersion=2024-11-05`、`capabilities.tools`、`serverInfo`）、`ping`、`tools/list`、`tools/call`、`shutdown`；`notifications/*` 按 JSON-RPC 通知不回包；解析错误 `-32700`、无效请求 `-32600`、未知方法 `-32601`、参数缺失 `-32602`。
- 工具结果采用 MCP 标准 `{"content":[{"type":"text","text":"<JSON>"}],"isError":bool}`；业务错误（未打开会话、路径缺失、校验失败、未知工具）返回 `isError=true` 并在 text 中给出 `{"ok":false,"error":"..."}`，不使服务退出。

### 工具集（12 个 `context_*`）

- 无状态：`context_info(path)`、`context_play(path, steps?, choice?, load?, save?)`、`context_validate(project_dir)`、`context_pack(project_dir, output)`。
- 有状态会话：`context_open(path)` 打开并保存当前 `TContextRunnerSession`；`context_scene` 读取快照；`context_choose(choice?)` 点击可见选项；`context_number_click(index?)` 触发数值模块 DoClick；`context_tick(seconds?)` 推进引擎时间；`context_save(file)` / `context_load(file)` 存读档；`context_close` 释放运行时。
- 所有快照统一返回 `title/source/scene/choices/numbers/tasks/hasScripts/calls/logTail` 字段；中文文本沿用 M4-a 的 UTF-8 边界修复。

### 验证

- 使用 JSONL 管道脚本回放 `initialize → notifications/initialized → tools/list → info/validate/open/choose/scene/save/load/close/pack/play`：13 条请求产生 13 条单行响应，逐行 `ConvertFrom-Json` 全部通过；`tools/list` 输出 12 个工具，中文描述/场景/数值/选项无乱码。
- 错误场景回放（非法 JSON、无活动会话调用 `context_scene`、未知工具、未知方法、`context_open` 后关闭再调用）：解析错误返回 `-32700`，未知方法返回 `-32601`，业务错误 `isError=true`，服务持续处理后续请求直至 stdin EOF。

## 4.7 M4-c 自包含 FPC 依赖闭包（`dep/`）

- 以最终可执行程序实际编译出的 `.ppu` 单元集合为准收集最小源码闭包，避免把整个共享库目录（包含大量无关子项目）搬进仓库。
- `dep/CoreLibrary/`：40 个 `.pas`（38 个顶层单元 + `Z.ZDB.HashField_LIB` / `Z.ZDB.ObjectData_LIB`）与 55 个 `.inc` 片段；`dep/CoreLibrary/Z.DFE.pas` 为 UTF-8 补丁版本。
- `dep/ScriptEngine/`：12 个 `Z.PascalScript.*` 单元（`Engine / Parsing / Runtime / Native / SymbolDB / BuiltinHost / Debugger / SyntaxCheck` 等）及对应 include 文件。
- `dep/Z.Define.inc`：供 `dep/CoreLibrary` 中 `{$I ..\Z.Define.inc}` 使用的根级定义头，与 `src/Z.Define.inc` 保持一致。
- 全部 `.lpi` 的 `IncludeFiles` / `OtherUnitFiles` 改为 `..\..\src;..\..\dep\CoreLibrary;..\..\dep\ScriptEngine`，`pmmake.pms` 的 `unitpath` 同步加入 `dep\CoreLibrary`、`dep\ScriptEngine`；仓库不再包含或依赖本机外部源码路径。
- 验证：清空命令行/MCP/运行器/编辑器和全部测试的构建单元缓存后，用仓库内 `dep/` 重新编译；CLI `info/validate/play/save/load` 输出中文正常，MCP JSONL 回放正常，GUI 运行器与编辑器 smoke 提供 `RESULT: PASS`。

## 4.8 小黑屋式演示工程与脚本中文编码链路

### 演示工程（`demos/darkroom/project.json`）

- 数据形态：`Root(id=0, entry=0:1)` → `Interactive(id=1, 小黑屋)` → 三个 `InteractiveSub` 选项：`id=2` 生火/添柴、`id=3` 收留陌生人、`id=4` 去尘路探索；任务 `T_FireLit`、`T_Explore`；数值 `NM_Fire`、`NM_Wood`、`NM_Food`。
- 按钮循环：入口节点脚本根据 `NM_Fire` 动态刷新正文与按钮文字；`生火` 把火势设为 5 并解锁 `添柴`，`添柴` 增加火势与木材并推进火势任务；火势会按 `Progress(deltaTime)` 以 `deltaTime * 0.5` 衰减到 0。
- 渐进揭示与粘性：火势达到条件后显示「收留陌生人」，收留后开启 `T_Explore` 并显示「去尘路探索」；探索使火势/木材/食物增长，对应《小黑屋》的单按钮循环、资源压力和收集欲，设计依据见 `docs/GAME_DESIGN_NOTES.md`。
- 多入口共用：同一份 v2 工程可被 `zcontext_cli.exe`、`zcontext_mcp.exe`、`zcontext_runner.exe`、`zcontext_editor.exe` 直接加载，演示存档可跨会话延续。

### 脚本中文字面量与宿主编码边界

- 问题根因：旧重写器把非 ASCII 字符写成 Pascal `#<codepoint>`，但 `Z.PascalScript` 原先只在字面量带引号时做转义处理，`#` token 被当成普通文本（脚本显示 `#28779...`）；若改成 `UTF8Chr()` 函数调用，普通表达式正常但 `const` 声明求值器不允许函数调用，导致样本中 6 个含中文常量字符串的脚本编译失败。
- 修复方案：`ScriptRewriter.EscapeNonAsciiForScript` 恢复输出 ASCII 的 `#<codepoint>`（支持代理对、引号内混合 ASCII 仍由词法合并为单个文本 token）；`dep/ScriptEngine/Z.PascalScript.Syntax.pas` 新增 `DecodePascalTextLiteral`，将引号片段与 `#<十进制>`/`#$<十六进制>` 解码为 Unicode 后转成系统 ANSI 字符串（FPC 下脚本 Variant 的字符串编码），运行时表达式与 `const` 常量声明走同一条路径。
- 宿主边界：`Z.ContextEngine.ScriptHost` 与 `dep/ScriptEngine/Z.PascalScript.BuiltinHost.pas` 的 `ScriptToHostText`/`HostToScriptText` 负责系统 ANSI ↔ 核心 UTF-8 转换；`TStringList.Add/Text`、节点正文、任务文本、数值描述、日志与 `InteractiveText` 均经过边界转换，避免中文末尾字节被当作孤立 DBCS 字节替换为 `?`。
- 交互回调：核心 `TContextInterfaceDataEngine.Click` 改为 `InternalClick(n, True)`，点击选项会真正触发 `OnJump` 脚本；无头会话新增 `SyncScriptErrors`，把 `FRuntime.Errors` 的新增内容以「脚本错误: 」前缀写入日志，便于 CLI/运行器/MCP 暴露脚本异常。

### 多入口验证矩阵

- 脚本编译：`script_smoke` 在 `demos/darkroom`（4/4）与 `samples/v2` 五个旧作品（808/808，其中 wukong 225、jp 214、yeren 123、en 224、imbigboss 22）全部 `errors=0`。
- CLI：`info demos/darkroom` 输出初始场景与“生火”；`play --steps=1` 后 `NM_Fire=5`、`T_FireLit [已完成]`、选项变“添柴 / 收留陌生人”；`--steps=3` 后火势与木材增长；`--save` 后 `--load --choice=1` 两次可解锁 `T_Explore [进行中]` 与“去尘路探索”，资源更新为 `NM_Fire=6 NM_Wood=2 NM_Food=1`，普通日志中文正常。
- 无头会话与 GUI：`runner_smoke demos/darkroom --steps=2` 与五个样本全部 PASS；`zcontext_runner.exe --smoke demos/darkroom --steps=20` 输出 `RESULT: PASS fails=0`，存档重载后场景一致；`editor_smoke` 六个工程全部 PASS，`zcontext_editor.exe --smoke demos/darkroom` 输出 `RESULT: PASS project=darkroom tree=16 summary=错误 0 项，提示 0 项`。
- MCP：JSONL 回放 `initialize → context_info → context_play(steps=2) → context_open → context_choose(0) → context_scene → context_close` 共 7 条请求 7 条单行响应，逐行解析成功，中文场景/选项/数值无乱码。
- 中文常量回归：临时 v2 工程内 `const camp1='战斗猩猩'; camp2='老虎';` 经 `InHere` 拼接输出“战斗猩猩 与 老虎 相遇。”，确认常量字符串运行时值正确而非仅恢复可编译。
## 4.9 单文件 EXE 打包与编辑器体验整改

### 单文件 EXE（`tools/package_wuxia.ps1` + `src/runner/Z.ContextRunner.Embedded.pas`）

- 采用“可执行文件尾部附加载荷”实现免安装单文件：EXE 末尾追加 `ZCTXPK01` 文件表与 24 字节 trailer（`payloadStart + payloadSize + ZCTXEMB1`），运行端启动时按载荷大小哈希提取到 `%LOCALAPPDATA%\ZContextEngine\embedded\<payloadSize hex>`；桌面运行器与 Web 服务共用该嵌入单元。
- 生成两个交付物（v1.0.1 输出到 `dist/武侠江湖-独立运行包-v1.0.1/`）：`武侠江湖-桌面版.exe`（内嵌 `zcontext_runner.exe` + `wuxia.ctxpkg` + 29 个 `resources/` 图片/视频/音频文件，双击直接进入《武侠仿真 · 江湖行》）；`武侠江湖-Web服务.exe`（内嵌 `zcontext_web.exe` + `wuxia.ctxpkg` + `web/index.html` + 29 个 `resources/` 文件，启动后打印 `Phone / LAN URL` 与 `Local URL`，手机同网直接访问；`/res/` 支持 HTTP Range / 206，MP4 可正常播放与拖动）。同目录自动生成 `使用说明.txt` 与 `SHA256SUMS.txt`。
- Web 入口在默认端口 8090 被占用时自动尝试 8091、8092……（最多顺延 20 个端口），并按实际绑定端口打印访问地址；显式传入 `--port=` 时仍按指定端口报错。
- Web 入口补充 `GetAdaptersInfo`（iphlpapi）获取局域网地址，并在 `TFPHTTPServer.Active := True` 之前输出并 Flush 访问地址，修复原先阻塞导致地址不输出的问题。
- 实测：桌面版启动窗口标题 `Z Context 运行端 - 武侠仿真 · 江湖行` 并载入临安客栈；Web 版控制台输出 `http://<本机局域网IP>:8090/`，`/health` 返回 `{"ok":true,"app":"zcontext-web"}`，`/api/state` 返回武侠工程状态。

### zContext 编辑器整改

- 节点属性对话框：确定/应用时仅当数据检查存在错误才弹出结果；检查通过静默写入。属性页“数据检查”按钮无论通过还是失败都弹出自绘高级结果卡片（深色遮罩 + 彩色标题栏 + 正文 + “知道了”按钮，替代带原生标题的 MessageBox）；错误红色、通过绿色；失败时“确定”被拦截。同时去掉属性编辑器通过时的多余“数据检查通过”提示。
- 模板库 `zcontext_editor.templatelib.lfm` 重排：把说明文字放入独立 `PanelIntro`，修正 `alTop` 面板叠到说明文字上的问题；放大窗体至 1080×790，列表与预览改为 390/618 宽，正文 16px，三页签（战斗模板 / 小游戏模板 / 即时响应模板）实机截图无乱码、无重叠。
- 资源页预览：选中图片在 `TImage` 中自适应显示；选中 WAV/MP3 显示“▶ 播放音频 / ■ 停止”并调用 `sndPlaySoundW` 异步试听，状态条显示“正在播放音频…”/“已停止播放”；选中 MP4 等视频显示“▶ 播放视频”，调用系统默认播放器并显示“已调用系统播放器打开”；文本资源仍保持原有文本/元信息预览。
- 归档截图：`docs/screenshots/editor_template_battle.png`、`editor_template_minigame.png`、`editor_template_interact.png`、`editor_prop_check_ok.png`、`editor_prop_check_error.png`、`editor_resource_image_preview.png`、`editor_resource_audio_playing.png`、`editor_resource_video_preview.png`。

### 回归与验证

- `tests/template_smoke/template_smoke.exe`：`RESULT: PASS templates=15 fails=0`。
- 编辑器实机验证：模板库三页、节点属性通过/错误两种检查卡片、图片预览、音频播放与停止、视频调用系统播放器均截图确认。

## 4.10 v1.0.2 桌面运行端宽屏 UI、双主题与多通道音频

### 宽屏桌面布局

- LCL 运行端 `apps/zcontext-runner/zcontext_runner.main.pas/.lfm` 由旧版 440px 手机式窄界面重构为 1180×780 宽屏桌面客户端：顶部品牌栏与系统按钮（主题切换、系统选单、音效开关），主体为左侧状态/数值/任务栏、中间场景图文与事件流、右侧行动栏；启动器页采用列表 + 右键打开工程目录/游戏包布局。
- 自绘卡片按钮 `TFlatButton` 增加 `CaptionAreaHeight` 与动态高度计算：`RefreshChoices` / `RefreshBattle` 用 `WrapText` + `LineHeightFor` 按实际宽度估算标题/详情行数；LCL `TextRect` 标点避头尾会多占一行，因此详情达到 2 行及以上时额外预留一行高度，修复行动按钮与战斗按钮文字裁切。
- `TFlatButton` 覆写 `WMLButtonUp`：LCL 原生 `TControl.WMLButtonUp` 先触发 `OnClick` 再执行 `DoMouseUp`，行动按钮点击时在 `OnClick` 内重建列表会释放当前按钮，导致 `DoMouseUp` 访问已释放对象触发 Access violation；改为先完成 `DoMouseUp` 并记录按下状态，最后才触发 `Click` 且不再访问 Self。
- 启动器副标题不再从原始文本按字节截取，而是用 `FLauncherKinds` / `FLauncherTitles` 平行保存类型与标题，避免 UTF-8 中间点被截断产生乱码与多圆点。

### 浅色/深色主题与原生滚动条

- 在既有配色体系上提供浅色/深色两套主题，右上角一键切换；所有自绘卡片、按钮、输入区、启动器列表、系统选单、子菜单与战斗弹层统一使用主题色。
- Windows 11 下 `TScrollBox` 原生滚动条在深色卡片上呈白色，新增 `ApplyNativeAppTheme`：动态加载 `uxtheme.dll` 的 `SetPreferredAppMode`（深色 2 / 浅色 3）并调用 `SetWindowTheme(..., 'DarkMode_Explorer' / '', nil)`，在 `ApplyTheme` 中对主窗体及各滚动容器应用；旧 Windows 取不到导出时静默跳过。

### 多通道音频与音效开关

- 新增 `src/runner/Z.Ui.Sound.pas` 多通道混音引擎：背景音乐（BGM）与动作/点击/战斗音效（SFX）分通道播放、独立音量与混音，支持点击“♪ 音效开/关”一键静音与恢复；资源仍来自游戏包内嵌的 29 个媒体文件。

### 实机验收与打包

- 最终 Debug/Release 均经真实窗口截图逐屏目检：启动器、深色游戏页、浅色游戏页、系统选单、子菜单、战斗弹层；修复了行动按钮裁切、战斗弹层崩溃、深色白色滚动条、启动器副标题乱码/多圆点、系统选单简介孤行标点。
- `tools/package_wuxia.ps1` 输出 `dist/武侠江湖-独立运行包-v1.0.2/`，重新生成 `武侠江湖-桌面版.exe`、`武侠江湖-Web服务.exe`、`使用说明.txt`、`SHA256SUMS.txt`；打包后的桌面版 EXE 实机启动直接进入游戏页，截图与 Release 版一致。
- 新截图归档：`docs/screenshots/runner_desktop_launcher_dark.png`、`runner_desktop_game_dark.png`、`runner_desktop_game_light.png`、`runner_desktop_battle_dark.png`、`runner_desktop_menu_dark.png`。

## 4.11 v1.0.5 体验修复：数值呈现、模板底部面板、现代校验对话框与 Web 存档

- 编辑器属性弹窗：`ValidateCurrentData(AShowDialog)` 在点击“确定/应用”且数据无误时静默通过，不再弹“数据检查通过”；只有显式点击“数据检查”按钮才显示 `PnlMessageOverlay` 现代校验对话框（无系统标题栏），错误项在确定/应用时仍会拦截提示。
- 数值模块新增“呈现方式”：经典值 / 进度条 / 大圆饼 / 开关布尔 / 自定义图片（开/关图与文字、进度条/圆饼最小值与最大值）；编辑器可配置字段并校验，V2 引擎、会话层、JSON API、桌面色块 `TNumberTile` 与 Web `index.html` 全链路支持。《武侠江湖》初始 6 个可见数值覆盖 5 种模式。
- 桌面与 Web 模板/战斗均改为底部面板（Bottom Sheet）：不遮暗上方正文，正文仍可滚动阅读；提供醒目的 `✕ 退出` / `退出战斗` 按钮；按钮点击后立即高亮并给出结果提示；战斗标题改为两行显示完整回合倒计时、默认动作与总时限。
- Web 端：命名存档直接写入 Web 服务同目录并列出/读取；中文路径与中文文件名通过 `SetMultiByteConversionCodePage(CP_UTF8)`、`ExecutablePathUtf8`（`GetModuleFileNameW`）修复；皮肤切换修复并持久化到 `localStorage`；图片/视频卡片移除放大、音量、全屏等辅助按钮，视频点击画面切换播放/暂停。
- 桌面端：皮肤按钮与系统选单“界面皮肤”均可在墨夜 / 宣纸 / 青玉 / 朱砂 / 沧澜间循环切换并同步全局配色；系统选单保存/读取使用固定存档槽。
- 打包与回归：`tools/test_packaged_portability.ps1` 修复 PowerShell 数组探针传参与 Range 请求头处理；`tools/package_wuxia.ps1` 重新生成 `dist/武侠江湖-独立运行包-v1.0.5/` 与 `dist/wuxia-jianghu-v1.0.5-win64.zip`，`[5/5]` 便携性回归 `ALL PASS`。
- 实机截图归档：`docs/screenshots/editor_number_display_dialog.png`、`runner_v105_skins.jpg`、`runner_v105_battle_sheet.png`、`web_v105_initial.jpg`、`web_v105_menu.jpg`。

## 4.12 v1.0.6 全屏/半屏双模模板、固定点击即关、删除小游戏与《武侠江湖》重构

### 模板协议与引擎规则

- 模板 `displayMode` 只接受 `half`（默认）与 `full`：`half` 为底部面板，仅占用下方数值区与按钮区，上方卷动正文保持可见可滚；`full` 为全屏覆盖，占满整屏并禁止发送主屏滚动消息，违规时 `PostTextInfo` 被会话层拦截并返回 `lastError='全屏模式下不能发送滚动信息'`、递增 `fullscreenNoticeSeq`，双端以 toast 提示。
- 全屏模板按钮固定为“点击任意按钮立即关闭模板，由脚本处理后续”：`ClickMenu` 在任何回调前先关闭全屏覆盖并拦截脚本在回调中重新打开同一全屏模板（`lastError='全屏模板点击后必须关闭，不能重新打开同一模板'`）；同时保留超时默认选择（`【限时默认】N 秒内未选择，已自动选择：...`）。
- 选项数量执行“建议 ≤5、顶天 6”的校验与文案；删除数字/小游戏模板菜单入口、小游戏模板页签及 `games/wuxia-jianghu` 的 7 个小游戏章节与 26 个 `menu_mg_*` 菜单，模板库仅保留战斗模板与即时响应模板。
- 战斗模板固定为全屏实时模板：每回合 8 秒未操作自动执行 `defaultAction`（对决=attack / 见招拆招=block / 快速推演=steady），整场 42 秒强制收场，全程不发送主屏滚动消息。
- `meta.appearance.choiceColumns` 支持 `1..3`，主界面行动按钮按 1/2/3 列排布；编辑器“工程扩展配置 → 界面皮肤”新增“主界面按钮每行（1/2/3）”。

### 编辑器与运行端

- 编辑器：模板库删除小游戏入口；界面皮肤页新增主界面每行列数、模板 `displayMode` 提示；`zcontext_editor.extdialog.lfm/.pas` 修复窄窗口下提示文字被裁切、标签与输入框重叠、子菜单/战斗/点击历史说明与编辑框重叠的问题（为换行标签设置 `AutoSize=False` 并调整高度/编辑框 Top，缩短重复标签文案，状态栏改为两行安全宽度）。
- 桌面端与 Web 端：统一支持半屏底部面板、全屏覆盖、主界面多列按钮、全屏点击即关、超时默认提示与点击历史记录；修复全屏回调成功时误清空 `lastError` 导致调用方拿不到全屏拦截错误的问题（`Z.ContextRunner.Session.pas` `ClickMenu` 记录 `FFullscreenNoticeSeq` 前后变化）。
- 《武侠江湖》重构：13 章节（临安客栈、江湖山道、黑风寨入口、黑风寨聚义厅、古井村口、荒野破庙、终章·名动江湖 + 6 个全屏实时战斗章节）；4 个全屏探索模板 `menu_inn`（5 项/60 秒）、`menu_well`（4 项/60 秒）、`menu_elder`（4 项/45 秒）、`menu_temple`（3 项/45 秒）全部点击任意项立即关闭并回写主场景；主界面 `choiceColumns=2`，全部选择项带明确题干与默认项。

### 验证与回归

- `/api` 全屏/半屏规则测试 7 项通过：全屏 3 项 3 列、禁止回调重开同一全屏、全屏发主屏滚动消息被拦截并返回错误、点击即关、全屏超时自动关闭、半屏可正常发正文、半屏超时自动关闭。
- 《武侠江湖》全流程 API 自动通关通过（客栈四菜单→山道小贼→伏兵快速推演→黑风寨高手 19 步见招拆招→聚义厅首领 11 步→古井/老者/破庙全部菜单→终章极难快速推演选 `desperate` 获胜→终章·名动江湖，声望 83）；终章默认 `steady` 在高压配置下会失败，自动通关优先 `desperate`。
- 实机视觉验收：Web 端（1280×960）与桌面 Runner 均完成“全屏客栈菜单打开占满→点击打听山贼立即关闭→toast/信息流更新→银两 12→11→主界面 2 列按钮”点击闭环；桌面端另观察到 60 秒超时默认“离开柜台”。编辑器逐页截图确认模板库仅两个页签、界面皮肤/子菜单/战斗/点击历史页无文字裁切与控件重叠。
- 打包与便携性：`tools/package_wuxia.ps1` 升级为 v1.0.6，重新生成 `dist/武侠江湖-独立运行包-v1.0.6/` 与 `dist/wuxia-jianghu-v1.0.6-win64.zip`，复制到含中文/空格的新目录并以全新 `LOCALAPPDATA` 做便携性回归，结果记录于 `docs/PACKAGING_PORTABILITY.md`。

## 4.13 v1.0.7 竖长桌面布局、任务页过滤、富卡片、媒体列表与编辑修复

### 桌面端与手机 Web 布局

- 桌面运行端改为 iPad 式竖长平板比例布局（默认 820×980 工作区），顶部栏按窗口宽度响应式重排，主工作区居中；手机 Web 保持原有竖长结构不变，不再把桌面端改回宽屏或平板横向比例。
- 主信息流旁增加任务切换按钮（`meta.appearance.taskPanelSide` 可配置 `left` / `right`，默认右侧）；点击切换到任务页，只显示已启动任务（进行中 / 已完成），未开启任务不显示；Web `/api/state` 任务 JSON 与桌面 `RefreshFeed` 共用会话层 `TaskStarted` 判断；再点按钮返回主信息流。
- Web 端加大图片/视频卷动卡片之间的垂直间距，文字卡片仍保持内容自适应高度。

### 交互节点富卡片与媒体列表

- 节点正文支持逐行富卡片样式：`OriginTextStyles`（`normal` / `highlight` / `muted`）与 `OriginTextIcons` 逐行图标；配置为高亮或低亮时，卡片按“左图右文（有图标）或上高亮下低亮”合并显示，普通行继续使用正文卡片样式。
- 编辑器节点属性新增“配置正文行”“卡片样式”“卡片图标（可选）”“富卡片说明”；将节点附加图片与视频消息由手输路径改为“添加 / 删除选中”列表 UI，资源仍通过资源选择器加入。
- 运行端正文章节按富卡片数据渲染；《武侠江湖》node 1 临安客栈补充 `originTextStyles` / `originTextIcons` 演示配置。

### 编辑器修复

- 修复代码编辑器“点号 → 选补全 → 再点号报错”：成员补全判断改为仅光标前一字符紧跟 `.` 时成立，补全弹窗增加 `FInCompletion` / `IsActive` 防重入守卫、`AutoUseSingleIdent := False`，执行前先 `Deactivate` 并加异常兜底。
- 修复 UI 多处乱码：原先按字节截断中文 UTF-8 字符串会切在字符中间，产生替换符；编辑器正文行下拉项、语法状态/报告、节点提示与补全详情全部改为 `UTF8Length` / `UTF8Copy` 按字符截断。

### 验证与打包

- 编辑器、桌面运行端、Web 运行端三工程重新编译通过；桌面任务页实机点击仅显示 1 个进行中任务（`T_Wander [进行中]`）；Web `/api/state` 任务列表同样只返回已启动任务；编辑器节点 10 属性窗口正文行下拉显示正常、无替换符乱码。
- `tools/package_wuxia.ps1` 输出 `dist/武侠江湖-独立运行包-v1.0.7/`，并完成复制到独立中文/空格目录 + 全新 `LOCALAPPDATA` 的便携性回归（`[portable-test] ALL PASS`）；发布压缩包 `dist/wuxia-jianghu-v1.0.7-win64.zip`。
- 新增归档截图：`docs/screenshots/runner_desktop_v107_tall.png`。

## 4.14 脚本编辑器卡死修复与编辑态解析器加固（2026-12-29）

- **根因**：内嵌 `dep/ScriptEngine` 缺少 `X:\ScriptEngine` 最新解析器防卡死修复：`TPascalParsing.FindDeclResync` 在错误恢复时遇到字符串/注释内空格会回跳，`Z.Parsing.GetWordEndPos` 也未把字符串/注释当作原子 token；同时编辑器每次按键都同步调用 `UpdateCallHint`/`UpdateSignatureHint`，`EditorScriptKeyUp` 用 `Ord('(')`（等于 `VK_DOWN`）误触签名查询，导致 `.` 补全与 `(` 签名路径卡顿/异常。
- **引擎修复**：同步 `X:\ScriptEngine\Z.PascalScript.PascalStruct.pas` 与 `X:\Z.Parsing.pas` 到 `dep/ScriptEngine`、`dep/CoreLibrary`、`dep/MediaKit`（不覆盖项目自定义的 Runtime/BuiltinHost/Syntax 补丁）；`FindDeclResync` 改为单调前向扫描，`ParseUnitTail` 增加前进保护，`GetWordEndPos` 对 `isTextDecl/isComment` 返回整块末尾。
- **编辑器修复**：新增 `TimerSignature` 90ms 防抖与 `FSignatureBusy` 防重入，签名查询/显示全程 try/except 安全兜底；`EditorScriptChange` 仅在光标前字符为 `(`/`,` 时调度签名，普通按键收起旧签名；`EditorScriptKeyUp` 删除错误的 `Ord('(')`/`Ord(',')` 触发，方向键只收起旧签名；`RunSyntaxCheck` 包装异常兜底；补全选择后再次 `.` 可继续正常弹出补全而不报错。
- **验证**：新增 `tests/syntax_stress`（`--check`/`--stress`）；真实复杂程序 `ab12_bst_traversal.zps` 1279 个编辑态变异用例 `finished=1279 slow=0 exceptions=0 max_ms=500`；真机 GUI 路径：节点 0:2:202 脚本窗口输入 `Node.` 弹出成员补全 → 选择 `ActivePlanIndex` → 再输入 `.` 补全继续弹出且无异常对话框 → 输入 `IntToStr(` 弹出“调用提示 function IntToStr(Value: Int64): string”；`zcontext_editor --smoke` 退出 0，`editor_smoke` PASS、`script_smoke` 52/52 编译通过。
- **截图归档**：`docs/screenshots/editor_script_chain_20261229.png`、`editor_script_signature_20261229.png`、`editor_script_signature_dialog_20261229.png`。
