# zContextEngine-LF

面向文本冒险 / 对话类作品的 Zen Pascal 体系（Z 系）重构版：**通用引擎库 + 数据包 + 运行器 + 编辑器**。

本仓库由 2023 年的 TextGame（`Z:\temp3`，Delphi VCL/FMX，内容即代码）改造而来：保留已经验证过的 `Z.ContextEngine.*` 核心库（节点 / 交互节点 / 任务 / 数值模块 / 数据引擎），把“每个作品生成 200+ 个 Pascal 单元再用 Delphi 编成 exe”的旧模型，改为“**一个通用运行器加载数据包**”。

## 现状（进行中）

- [x] 核心库 `Z.ContextEngine.*` 6 个单元引入仓库 `src/core/`
- [x] FPC 3.2.2 / Lazarus 编译验证（`tests/core_smoke`）
- [x] 旧编辑器生成的游戏包（`C_GamePackageBuffer`）可直接被 FPC 版核心引擎加载（`tests/package_probe`，样本：悟空与牛魔王）
- [x] 新数据格式 v2（`src/v2/Z.ContextEngine.V2.pas`，UTF-8 JSON 工程 + 打包器）+ 旧工程迁移器（`tools/ctxmig`）
- [x] 5 个真实旧作品迁移 → 打包 → 运行核心加载，与旧包全量指纹逐项一致（`tests/v2_verify` + `samples/v2`）
- [x] 核心 `ManualMacro` 改为 UTF-8 / 字节透明（不再依赖系统 ANSI 代码页；旧 GBK 包与 v2 UTF-8 包都能正确展开）
- [ ] 脚本宿主（Z.PascalScript 取代 paxCompiler）
- [ ] 通用运行器（Lazarus/FPC）
- [ ] 编辑器（Lazarus/FPC）
- [ ] CLI / MCP / 发布

## 目录

- `src/core/`：`Z.ContextEngine.GameModule / Node / InteractiveNode / Task / NM_LIB / Interface_LIB`
- `src/Z.Define.inc`：Z 系编译开关头（与核心库配套）
- `src/v2/`：v2 数据模型 + JSON 读写 + 打包器（`Z.ContextEngine.V2.pas`）、旧工程迁移器（`Z.ContextEngine.V2.Legacy.pas`）
- `tools/ctxmig/`：命令行工具：`migrate`（旧工程→v2 工程）/ `pack`（v2 工程→`.ctxpkg`）/ `info` / `legacy-info`
- `samples/v2/`：5 个真实旧作品迁移后的 v2 工程（悟空与牛魔王 / 野人传奇 / 猿と魔牛军 / Monkey and Bull / 我是大老板）
- `tests/core_smoke/`：核心库最小编译/运行冒烟
- `tests/package_probe/`：旧游戏包加载探针（含从旧生成单元提取的 6 个 `.pkg` 样本）
- `tests/v2_verify/`：v2 包加载 + 与旧包全字段指纹比对
- `docs/DESIGN.md`：重构设计说明与 v2 数据格式

## 构建与使用（Windows / Lazarus 4.x / FPC 3.2.2）

```powershell
# 1) 编译迁移/打包工具
& 'C:\lazarus\lazbuild.exe' R:\zContextEngine-LF\tools\ctxmig\ctxmig.lpi
# 2) 旧工程 -> v2 工程（project.json + resources/ + migration-report.txt）
R:\zContextEngine-LF\tools\ctxmig\ctxmig.exe migrate 'Z:\temp3\TextGame Project\西游记之水帘洞篇 - 新版' R:\zContextEngine-LF\out\wukong
# 3) v2 工程 -> 运行包（核心 TContextInterfaceDataEngine 可直接加载）
R:\zContextEngine-LF\tools\ctxmig\ctxmig.exe pack R:\zContextEngine-LF\out\wukong R:\zContextEngine-LF\out\wukong\v2.ctxpkg
# 4) 校验（可选：与旧编辑器编译的 .pkg 逐项比对）
& 'C:\lazarus\lazbuild.exe' R:\zContextEngine-LF\tests\v2_verify\v2_verify.lpi
R:\zContextEngine-LF\tests\v2_verify\v2_verify.exe R:\zContextEngine-LF\out\wukong\v2.ctxpkg R:\zContextEngine-LF\tests\package_probe\samples\悟空与牛魔王.pkg
```

> 目前 lpi 的搜索路径指向本机 CoreLibrary 验证副本；自包含 `dep/` 与 `pmmake.pms` 将随后补齐。

## 许可

待定（随重构完成补齐 LICENSE 与第三方声明；旧编辑器里的商业 paxCompiler 源码不会进入本仓库）。