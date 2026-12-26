# dep/ 自包含 FPC 依赖闭包

本目录保存 zContextEngine-LF 编译所需的最小 FPC 源码依赖，配合各 `.lpi` 中仓库相对路径 `..\..\dep\...` 使用；构建时不再需要外部 CoreLibrary / Z.PascalScript 目录。

- `dep/CoreLibrary/`：核心编译单元（`Z.Core`、`Z.DFE`、`Z.MemoryStream`、`Z.ZDB` 系列等 40 个 `.pas`）及其 `.inc` 片段。
- `dep/ScriptEngine/`：`Z.PascalScript` 引擎 12 个单元（`Z.PascalScript.Engine / Parsing / Runtime / Native / SymbolDB / BuiltinHost` 等）。
- `dep/Z.Define.inc`：`dep/CoreLibrary` 根级 include（与 `src/Z.Define.inc` 保持一致）。

## 本地补丁

- `dep/CoreLibrary/Z.DFE.pas`：修复 FPC 下 `TDF_Variant.SaveToStream/LoadFromStream` 按系统 ANSI 代码页转换 Variant 字符串导致中文变 `?`/乱码的问题；改为 UTF-8 安全的 `VarToWideStr → UTF8Encode → TPascalString.Bytes` 持久化与读取。
- `dep/ScriptEngine/Z.PascalScript.Syntax.pas`：`ParsePrefix` 的字符串字面量改由 `DecodePascalTextLiteral` 解码，支持脚本重写器输出的 `#<codepoint>` / `#$<hex>` 与混合引号片段；结果转为系统 ANSI 字符串（脚本运行时 FPC Variant 的字符串编码），使运行时表达式与 `const` 中文字符串都保持正确文本。
- `dep/ScriptEngine/Z.PascalScript.BuiltinHost.pas`：`TStringList.Add` 与 `TStringList.Text` 读写增加 `ScriptToHostText`/`HostToScriptText` 代码页边界转换（脚本 ANSI ↔ 宿主 UTF-8），与 `src/script/Z.ContextEngine.ScriptHost.pas` 的同名转换保持一致。
- 其余单元保持原样。

## 更新方式

依赖闭包按最终可执行程序实际编译的 `.ppu` 单元集合收集（CLI / MCP / 运行器 / 编辑器）；如需新增单元或 include 文件，请从本机 Z 系库同步对应源码后重新跑全量构建与冒烟。许可证与第三方声明随开源发布阶段统一补充。