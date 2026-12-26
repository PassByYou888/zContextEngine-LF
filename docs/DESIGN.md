# 设计说明（zContextEngine-LF）

日期：2026-12-26
状态：进行中（M1 骨架 + 包格式验证已完成）

## 1. 来源与目标

- 来源：`Z:\temp3`（HPC888 `C:\Temp\temp3`）的 TextGame 体系——编辑器（VCL/Delphi 10.3.3，含商业 paxCompiler 源码）、FMX 运行引擎、6 份按作品/语言复制的 Delphi 工程、`TextGame Project` 目录树数据、2018 年的 Cache 试验。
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
4. 旧包内文本是 **GBK（ANSI）** 字节（`OriginText` 原样为 GBK）；`Macro()` 后在本机变成 `?`——运行器需做 GBK→UTF-8 转码，并在 FPC 下核查 `ManualMacro` 行为（待办）。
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
- **L3 运行器**：Lazarus/FPC；首版以 LCL `.lfm + .pas` 设计源实现文本显示、选项按钮、任务/数值面板、存档；观感升级时再评估 Z.DrawEngine.UI 渲染主壳。
- **L4 编辑器**：Lazarus/FPC `.lfm + .pas`：Context 树、节点/选项、任务、数值、资源、脚本、翻译、模拟、打包。
- **L5 配套**：CLI（pack/validate/run）、MCP、demo 矩阵、pmmake、自包含依赖、门禁、GitHub/Gitee/zpascal.net 发布。

## 4. 旧工程数据格式要点（供迁移器使用）

- 目录树：每个节点一个目录 + 同名 `.txt`，父节点 `[Nodes]` 段列出子节点 `ID=ClassName`（旧版用 `id:ClassName`）。
- 节：`[Main]`（ID、Class、Text）、`[Editor]`、`[Jump]`、`[Visible]`、`[Detail]`、`[ScriptOptions]`、`[Script]`（Pascal 片段）、`[PlanJump]`、`[PlanJumpTable]`、`[Text]`、`[view]` 等。
- 字符串有 Base64（UTF-8）与明文两种历史写法；需要兼容读取。
- 数值模块、任务、翻译表、资源文件：各工程根目录下独立文件（`.ini/.moduleinfo/.ct/.resource` 等，迁移器逐项适配）。

## 5. 里程碑

- **M1-a（本日已完成）**：仓库骨架、核心库入仓、FPC 编译冒烟、旧包加载探针。
- **M1-b**：v2 数据模型 + 迁移器（旧工程 → v2）+ 打包器（v2 → DFE 包，或运行时直建对象）+ 文本编码处理。
- **M2**：运行器（LCL）加载 v2 包，跑通样板全流程与存档；脚本宿主 Z.PascalScript 接入，老旧脚本先跑一个最小样例。
- **M3**：编辑器（LCL）。
- **M4**：CLI/MCP、Demo 矩阵、文档截图、双平台发布与知识库回写。

## 6. 待老张确认

- UI 路线：运行器首版 LCL 标准控件（默认） / 直接上 Z.DrawEngine.UI 渲染主壳 / 混合。
- 旧脚本迁移策略：先只迁样板，还是 6 个作品全量。
- 仓库最终命名与许可协议。