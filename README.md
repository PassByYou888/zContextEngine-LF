# zContextEngine-LF

面向文本冒险 / 对话类作品的 Zen Pascal 体系（Z 系）重构版：**通用引擎库 + 数据包 + 运行器 + 编辑器**。

本仓库由 2023 年的旧 TextGame 工程（Delphi VCL/FMX，内容即代码）改造而来：保留已经验证过的 `Z.ContextEngine.*` 核心库（节点 / 交互节点 / 任务 / 数值模块 / 数据引擎），把“每个作品生成 200+ 个 Pascal 单元再用 Delphi 编成 exe”的旧模型，改为“**一个通用运行器加载数据包**”。

## 现状（进行中）

- [x] 核心库 `Z.ContextEngine.*` 6 个单元引入仓库 `src/core/`
- [x] FPC 3.2.2 / Lazarus 编译验证（`tests/core_smoke`）
- [x] 旧编辑器生成的游戏包（`C_GamePackageBuffer`）可直接被 FPC 版核心引擎加载（`tests/package_probe`）
- [x] 新数据格式 v2（`src/v2/Z.ContextEngine.V2.pas`，UTF-8 JSON 工程 + 打包器）+ 旧工程迁移器（`tools/ctxmig`）
- [x] 5 个真实旧作品迁移 → 打包 → 运行核心加载，与旧包全量指纹逐项一致（`tests/v2_verify` + `samples/v2`）
- [x] 核心 `ManualMacro` 改为 UTF-8 / 字节透明（不再依赖系统 ANSI 代码页；旧 GBK 包与 v2 UTF-8 包都能正确展开）
- [x] 脚本宿主 M2-a：`Z.PascalScript` 取代旧商业脚本编译器；5 个真实样本 808 个脚本全部编译，生命周期与点击交互可运行（`tests/script_smoke`）
- [x] 通用运行器 M2-b：无头会话层 `Z.ContextRunner.Session` + LCL GUI 运行器 `apps/zcontext-runner`（加载 v2 工程/`.ctxpkg`、选项/数值/任务/日志、存档读档、浅/深色主题、`--smoke`）
- [x] 编辑器 M3：无头编辑/校验核心 `src/editor/Z.ContextEditor.Core.pas` + LCL GUI 编辑器 `apps/zcontext-editor`（工程树、属性编辑、脚本编辑、增删节点/任务/数值/脚本/资源、结构校验、保存、打包、运行预览、`--smoke`）
- [x] CLI M4-a：通用命令行 `tools/zcontext-cli`（`info` / `play` / `validate` / `pack` / `version`，UTF-8 JSON 输出与存读档）；修复 FPC 下 DFE Variant 字符串序列化丢中文（仓库内 `dep/CoreLibrary/Z.DFE.pas` 优先覆盖外部只读副本）
- [x] MCP M4-b：stdio JSON-RPC 服务 `tools/zcontext-mcp`（单行消息；`initialize` / `ping` / `tools/list` / `tools/call`；12 个 `context_*` 工具覆盖查询、游玩、校验、打包、会话与存读档）
- [x] 自包含依赖 M4-c：`dep/CoreLibrary` + `dep/ScriptEngine` 最小 FPC 源码闭包；全部 `.lpi` 改为仓库相对路径，不再引用本机外部依赖目录
- [x] 小黑屋式演示工程（`demos/darkroom`）：单按钮生火循环、实时火势衰减、木材/食物资源、任务解锁与收留陌生人；CLI / MCP / LCL 运行器 / 编辑器全部多入口验证通过
- [x] 脚本中文字面量修复：`ScriptRewriter` 输出 `#<codepoint>`，由 `Z.PascalScript.Syntax` 解码为系统 ANSI 字符串（含 `const` 常量），宿主边界统一转 UTF-8
- [ ] 开源发布收尾（LICENSE / 仓库元数据 / 推送待确认）

## 目录

- `src/core/`：`Z.ContextEngine.GameModule / Node / InteractiveNode / Task / NM_LIB / Interface_LIB`，以及脚本回调上下文补丁 `Z.ContextEngine.Callback.pas`
- `src/Z.Define.inc`：Z 系编译开关头（与核心库配套）
- `src/v2/`：v2 数据模型 + JSON 读写 + 打包器（`Z.ContextEngine.V2.pas`）、旧工程迁移器（`Z.ContextEngine.V2.Legacy.pas`）
- `src/script/`：Z.PascalScript 脚本宿主（`Z.ContextEngine.ScriptHost.pas`）与旧脚本→PascalScript 单元重写器（`Z.ContextEngine.ScriptRewriter.pas`）
- `src/runner/`：可复用无头会话层 `Z.ContextRunner.Session.pas`（加载 v2 工程/包、场景/选项/数值/任务/日志、存读档）
- `src/editor/`：可复用编辑器核心 `Z.ContextEditor.Core.pas`（工程树操作、结构校验、资源/打包辅助）
- `apps/zcontext-runner/`：LCL GUI 通用运行器（`.lfm + .pas`，标准控件；浅/深色主题；`--smoke` 自动验证）
- `apps/zcontext-editor/`：LCL GUI 对话工程编辑器（`.lfm + .pas`，标准控件；工程树 + 属性/脚本/校验日志 + 打包/运行预览；`--smoke` 自动验证）
- `tools/ctxmig/`：命令行工具：`migrate`（旧工程→v2 工程）/ `pack`（v2 工程→`.ctxpkg`）/ `info` / `legacy-info`
- `tools/zcontext-cli/`：通用命令行（`info` / `play` / `validate` / `pack` / `version`，UTF-8 JSON 输出，支持 `--steps` / `--choice` / `--save` / `--load`）
- `tools/zcontext-mcp/`：stdio MCP 服务（JSON-RPC 2.0 单行消息；`context_info/play/validate/pack/open/scene/choose/number_click/tick/save/load/close`）
- `dep/`：自包含 FPC 依赖闭包：`dep/CoreLibrary/`（40 个核心单元 + `.inc`，含 UTF-8 安全补丁 `Z.DFE.pas`）、`dep/ScriptEngine/`（12 个 `Z.PascalScript` 单元）、`dep/Z.Define.inc`；详见 `dep/README.md`
- `samples/v2/`：5 个真实旧作品迁移后的 v2 工程（悟空与牛魔王 / 野人传奇 / 猿と魔牛军 / Monkey and Bull / 我是大老板）
- `demos/darkroom/`：小黑屋式按钮循环演示工程（v2 JSON，可直接被 CLI / MCP / 运行器 / 编辑器加载）
- `tests/core_smoke/`：核心库最小编译/运行冒烟
- `tests/package_probe/`：旧游戏包加载探针（含从旧生成单元提取的 6 个 `.pkg` 样本）
- `tests/v2_verify/`：v2 包加载 + 与旧包全字段指纹比对
- `tests/script_smoke/`：脚本宿主编译 / 生命周期 / 交互 / 数字模块点击冒烟 `script_smoke <v2_project_dir> [--run] [--play=N] [--clicknm] [--errors] [--dumplib] [--dumpscript] [--dumpname=<substr>]`
- `tests/runner_smoke/`：无头会话层回归（5 样本 + `.ctxpkg`，含点击/数值/存读档）
- `tests/editor_smoke/`：编辑器核心回归（5 样本加载/校验/增删操作/保存重载/打包往返）
- `tests/zps_probe/`：Z.PascalScript 词法/解析最小探针
- `docs/DESIGN.md`：重构设计说明、v2 数据格式与 M2 脚本/运行器、M3 编辑器、M4 CLI/MCP/自包含依赖设计
- `docs/UI_DESIGN.md`：运行器与编辑器 UI 布局、点击路径、截图与 smoke 覆盖
- `docs/GAME_DESIGN_NOTES.md`：《小黑屋 / A Dark Room》按钮循环、资源与粘性机制研究，以及映射到 v2 引擎的改造建议
- `docs/screenshots/`：运行器与编辑器真实窗口截图

## 构建与使用（Windows / Lazarus 4.x / FPC 3.2.2）

在仓库根目录执行（按本机安装位置替换 lazbuild 路径）：

```powershell
# 1) 编译迁移/打包工具
lazbuild tools/ctxmig/ctxmig.lpi
# 2) 旧工程 -> v2 工程（project.json + resources/ + migration-report.txt）
tools/ctxmig/ctxmig.exe migrate <旧工程目录> out/wukong
# 3) v2 工程 -> 运行包（核心 TContextInterfaceDataEngine 可直接加载）
tools/ctxmig/ctxmig.exe pack out/wukong out/wukong/v2.ctxpkg
# 4) 核心结构校验
lazbuild tests/v2_verify/v2_verify.lpi
tests/v2_verify/v2_verify.exe out/wukong/v2.ctxpkg <可选旧包.pkg>
# 5) 脚本宿主冒烟：编译全部脚本 + 运行生命周期 + 点击推进
lazbuild tests/script_smoke/script_smoke.lpi
tests/script_smoke/script_smoke.exe samples/v2/wukong --run --play=25
tests/script_smoke/script_smoke.exe samples/v2/wukong --run --clicknm
# 6) 通用运行器：无头会话层回归 + LCL GUI 运行器
lazbuild tests/runner_smoke/runner_smoke.lpi
tests/runner_smoke/runner_smoke.exe samples/v2/wukong
lazbuild apps/zcontext-runner/zcontext_runner.lpi
bin/zcontext_runner.exe samples/v2/imbigboss
# 7) GUI 运行器自动 smoke（载入/推进/数值/存档读档；跑完自动退出）
bin/zcontext_runner.exe --smoke samples/v2/yeren --steps=20 --save=out/yeren.state --result=out/yeren.txt
# 8) 编辑器核心回归 + GUI 编辑器
lazbuild tests/editor_smoke/editor_smoke.lpi
tests/editor_smoke/editor_smoke.exe samples/v2/wukong samples/v2/yeren samples/v2/jp samples/v2/en samples/v2/imbigboss
lazbuild apps/zcontext-editor/zcontext_editor.lpi
bin/zcontext_editor.exe samples/v2/imbigboss
# 9) 编辑器自动 smoke（工程树/属性/脚本/数值/任务/校验；自动退出）
bin/zcontext_editor.exe --smoke samples/v2/imbigboss --result=out/editor.txt
# 10) 通用 CLI（所有命令输出 UTF-8 JSON）
lazbuild tools/zcontext-cli/zcontext_cli.lpi
bin/zcontext_cli.exe version
bin/zcontext_cli.exe info samples/v2/imbigboss
bin/zcontext_cli.exe validate samples/v2/imbigboss
bin/zcontext_cli.exe pack samples/v2/imbigboss out/imbigboss.ctxpkg
bin/zcontext_cli.exe play samples/v2/imbigboss --steps=2 --save=out/imbigboss.state
bin/zcontext_cli.exe play samples/v2/imbigboss --load=out/imbigboss.state
# 11) MCP stdio 服务（由 MCP 宿主以 stdio 启动；也可用 JSONL 管道自测）
lazbuild tools/zcontext-mcp/zcontext_mcp.lpi
bin/zcontext_mcp.exe
# 12) 小黑屋式演示工程：生火 -> 添柴/收留陌生人 -> 尘路探索
bin/zcontext_cli.exe info demos/darkroom
bin/zcontext_cli.exe play demos/darkroom --steps=1
bin/zcontext_cli.exe play demos/darkroom --steps=3
bin/zcontext_cli.exe play demos/darkroom --steps=1 --choice=0 --save=out/darkroom.state
bin/zcontext_cli.exe play demos/darkroom --load=out/darkroom.state --choice=1
bin/zcontext_runner.exe --smoke demos/darkroom --steps=20 --save=out/darkroom_runner.state --result=out/darkroom_runner.txt
bin/zcontext_editor.exe --smoke demos/darkroom --result=out/darkroom_editor.txt
```

> `zcontext_mcp.exe` 的 stdout 只输出单行 UTF-8 JSON-RPC 消息（支持 `initialize`、`ping`、`tools/list`、`tools/call`）；诊断信息不写入 stdout。宿主配置命令为 `bin/zcontext_mcp.exe`，无需额外参数。

> 全部 `.lpi` 的搜索路径均指向仓库内 `..\..\src`、`..\..\dep\CoreLibrary`、`..\..\dep\ScriptEngine`（`pmmake.pms` 已登记 GUI 工程规则）；在装有 Lazarus 4.x / FPC 3.2.2 的 Windows 机器上可直接克隆后离线构建，不再需要外部 CoreLibrary / Z.PascalScript 目录。

## 许可

待定（随重构完成补齐 LICENSE 与第三方声明；旧编辑器里的商业 paxCompiler 源码不会进入本仓库）。