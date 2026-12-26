# zContextEngine-LF

面向文本冒险 / 对话类作品的 Zen Pascal 体系（Z 系）重构版：**通用引擎库 + 数据包 + 运行器 + 编辑器**。

本仓库由 2023 年的 TextGame（`Z:\temp3`，Delphi VCL/FMX，内容即代码）改造而来：保留已经验证过的 `Z.ContextEngine.*` 核心库（节点 / 交互节点 / 任务 / 数值模块 / 数据引擎），把“每个作品生成 200+ 个 Pascal 单元再用 Delphi 编成 exe”的旧模型，改为“**一个通用运行器加载数据包**”。

## 现状（进行中）

- [x] 核心库 `Z.ContextEngine.*` 6 个单元引入仓库 `src/core/`
- [x] FPC 3.2.2 / Lazarus 编译验证（`tests/core_smoke`）
- [x] 旧编辑器生成的游戏包（`C_GamePackageBuffer`）可直接被 FPC 版核心引擎加载（`tests/package_probe`，样本：悟空与牛魔王）
- [ ] 新数据格式（v2，带脚本）与旧工程迁移器
- [ ] 脚本宿主（Z.PascalScript 取代 paxCompiler）
- [ ] 通用运行器（Lazarus/FPC）
- [ ] 编辑器（Lazarus/FPC）
- [ ] CLI / MCP / 发布

## 目录

- `src/core/`：`Z.ContextEngine.GameModule / Node / InteractiveNode / Task / NM_LIB / Interface_LIB`
- `src/Z.Define.inc`：Z 系编译开关头（与核心库配套）
- `tests/core_smoke/`：核心库最小编译/运行冒烟
- `tests/package_probe/`：旧游戏包加载探针（含从旧生成单元提取的 `wukong.pkg` 样本）
- `docs/DESIGN.md`：重构设计说明

## 构建（Windows / Lazarus 4.x / FPC 3.2.2）

```powershell
& 'C:\lazarus\lazbuild.exe' --build-all R:\zContextEngine-LF\tests\core_smoke\core_smoke.lpi
R:\zContextEngine-LF\tests\core_smoke\core_smoke.exe
```

> 目前 lpi 的搜索路径指向本机 CoreLibrary 验证副本；自包含 `dep/` 与 `pmmake.pms` 将随后补齐。

## 许可

待定（随重构完成补齐 LICENSE 与第三方声明；旧编辑器里的商业 paxCompiler 源码不会进入本仓库）。