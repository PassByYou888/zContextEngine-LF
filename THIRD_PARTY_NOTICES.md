# 第三方归属与许可通知

本仓库不是每一行代码都由 zContextEngine-LF 作者从零编写。本文档逐项列出原创范围、随仓依赖来源、第三方组件许可、修改声明、残余边界和维护规则；许可全文见 `LICENSES/`。本文档不构成法律意见，也不提供权利无瑕疵担保。

## 一、原创部分

- **范围**：`src/core/`、`src/v2/`、`src/script/`、`src/runner/`、`src/editor/`、`src/Z.Define.inc`、`apps/`、`tools/`、`tests/`、`demos/`、`samples/`、`docs/`、`build/`（若存在）、构建脚本与中英文 README。
- **来源**：由 2023 年旧 TextGame 工程（Delphi VCL/FMX）中的 `Z.ContextEngine.*` 核心库与后续 Z 系重构代码演化而来；旧编辑器中的商业 paxCompiler 源码、SynEdit、Graphics32 与 9 MB 样式表均未进入本仓库。
- **版权**：Copyright (c) 2026 老张 (PassByYou888)。
- **许可**：MIT License，全文见根 `LICENSE` 与 `LICENSES/MIT.txt`。
- **v2 样本**：`samples/v2/` 由旧 TextGame Project 数据迁移而来（作者原创作品数据与脚本迁移），随仓库按 MIT 分发。

## 二、随仓依赖：`dep/CoreLibrary`

- **来源**：Z 系上游 CoreLibrary 的最小 FPC 源码闭包，包含 `Z.Core`、`Z.PascalStrings`、`Z.DFE`、`Z.Parsing`、`Z.MemoryStream`、`Z.Cipher`、`Z.MD5`、`Z.LZ4_Pas`、`Z.Snappy_Pas`、`Z.AES`、`Z.Int128` 等核心单元及其 `.inc` 包含文件。
- **版权**：除下列第三方来源外，其余未标注第三方归属的文件按 Z 系口径归老张 (PassByYou888) 原创，Copyright (c) 2026 老张。
- **许可**：原创部分随仓库按 MIT 分发；内嵌第三方片段按各自许可（见下）。
- **本项目修改声明**：
  - `dep/CoreLibrary/Z.DFE.pas`：修复 FPC 下 `TDF_Variant.SaveToStream/LoadFromStream` 按系统 ANSI 代码页转换 Variant 字符串导致中文变 `?`/乱码的问题，改为 UTF-8 安全的 `VarToWideStr → UTF8Encode → TPascalString.Bytes` 持久化与读取。
  - `dep/CoreLibrary/Z.AES.pas` 与 `dep/CoreLibrary/Z.Int128.pas`：已替换为 Z-H265 的洁净重写版本（AES 为 FIPS-197 独立实现；Int128 为独立 128 位整数实现），不再包含旧 EldoS / eStreamSoftware 来源代码。

### 2.1 mbed TLS Blowfish（`Z.Cipher.imp_TBlowfish.inc`）

- **文件**：`dep/CoreLibrary/Z.Cipher.imp_TBlowfish.inc`（由 `Z.Cipher.pas` 引用）。
- **来源/版权**：mbed TLS（ARM Limited）Blowfish 实现；文件注释说明 F 函数逐字移植自 mbed TLS。
- **许可**：Apache-2.0，全文见 `LICENSES/Apache-2.0.txt`。
- **修改声明**：2026 年完成 Pascal 适配与 Z 系集成；分发二进制时按 Apache-2.0 随附许可文本与修改说明。

### 2.2 FastMD5 / MD5_Transform-x64（`Z.MD5.pas`）

- **文件**：`dep/CoreLibrary/Z.MD5.pas`（以及 `Z.Define.inc` 中 `FastMD5` 开关说明）。
- **来源/版权**：32 位汇编基于 Peter Sawatzki；64 位与 MD5_Transform-x64 来源为 Ritlabs, SRL 与 Maxim Masiutin；经 PassByYou888/FastMD5 整理。
- **许可**：MD5_Transform-x64 为 MPL-2.0 或 LGPL-3.0-or-later 双许可；本仓库按 LGPL-3.0-or-later 口径披露并附 `LICENSES/LGPL-3.0.txt`。
- **FPC 构建说明**：在当前 FPC/Lazarus 构建路径下不调用 Windows 汇编变体，实际使用纯 Pascal 回退实现；如未来启用汇编变体，分发方须继续遵守 LGPL-3.0-or-later 或 MPL-2.0。

### 2.3 密码与哈希算法参考实现提示

- **涉及文件**：`dep/CoreLibrary/Z.Cipher.imp_TSerpent.inc`、`Z.Cipher.imp_TMars.inc`、`Z.Cipher.imp_TTwofish.inc`、`Z.Cipher.imp_TRC6.inc`、`Z.Cipher.imp_TRijndael.inc`、`Z.Cipher.imp_TDES.inc`、`Z.Cipher.imp_TLBC.inc`、`Z.Cipher.imp_XXTEA.inc`、`Z.Cipher.imp_THashMD5.inc`、`Z.Cipher.imp_TSHA1/256/512/3.inc`、`Z.Cipher.imp_QuantumCryptography.inc` 等。
- **现状**：这些单元实现公开密码学标准/算法；其中 `Z.Cipher.imp_TSerpent.inc` 注释明确写明 S-box 层/数据路径取自 Anderson、Biham、Knudsen 的 Serpent 官方参考实现（`serpent.c` / `serpentsboxes.h`），源文件内没有单独许可文本；MARS、Twofish、RC6 等 AES 候选算法亦可能参考公开参考实现。请在商业发布前向对应上游确认再分发条款，或替换为完全独立编写的实现。
- **说明**：这是尚未完全清零的残余风险，已在本文件与中英文 README 中如实披露，不宣称法律零风险。

### 2.4 压缩算法兼容实现

- **文件**：`dep/CoreLibrary/Z.LZ4_Pas.pas`、`dep/CoreLibrary/Z.Snappy_Pas.pas`。
- **现状**：为 LZ4 block format 与 Google Snappy 格式的纯 Pascal 实现，文件头未声明直接复制上游源码；上游参考实现分别采用 BSD-2-Clause（LZ4, Yann Collet）与 BSD-3-Clause（Snappy, Google Inc.）。如后续引入上游源码或测试向量，须补充对应版权与许可文本。

## 三、随仓依赖：`dep/ScriptEngine`

- **范围**：`dep/ScriptEngine/Z.PascalScript.*.pas` 等 12 个单元，是 Z.PascalScript 脚本引擎的随仓源码副本；无第三方版权头，按 Z 系口径归老张 (PassByYou888) 原创。
- **许可**：随仓库按 MIT 分发；文件头未标注第三方来源。
- **本项目修改声明**：
  - `dep/ScriptEngine/Z.PascalScript.Syntax.pas`：新增 `DecodePascalTextLiteral`，将重写器输出的 `#<codepoint>` / `#$<hex>` 字符串字面量解码为系统 ANSI 字符串，修复中文 `const` 与运行时表达式。
  - `dep/ScriptEngine/Z.PascalScript.BuiltinHost.pas`：`TStringList.Add` 与 `TStringList.Text` 读写增加 `ScriptToHostText`/`HostToScriptText` 代码页边界转换（脚本 ANSI ↔ 宿主 UTF-8）。

## 三之二、随仓依赖：`dep/MediaKit`

- **范围**：`dep/MediaKit/`（507 个文件，约 41 MB）是 Z-MediaKit 的编译依赖闭包快照，供编辑器资源文件页内嵌播放视频/音频时使用的 `MediaKit.Player`、容器/编解码单元与 FFmpeg 9.0.2 Pascal 动态绑定源码。
- **许可**：Z-MediaKit 主体按 **GPL-3.0-or-later** 发布（原作者老张 / PassByYou888）；其中还包含多个第三方派生组件：FFmpeg HEVC 派生绑定（LGPL-2.1-or-later）、Fev/Z-H264（GPL-3.0-or-later）、libopus 1.5.2 移植（BSD-3-Clause）、miniaudio 移植（Unlicense/MIT-0）、AGG 2.4、pascal_jls（MIT）、CharLS（BSD-3-Clause）、JsonDataObjects（MIT）等。逐文件归属见 `dep/MediaKit/README.md` 与上游 Z-MediaKit 仓库的 `THIRD_PARTY_NOTICES.md`；GPL 全文见 `LICENSES/GPL-3.0.txt`。
- **分发义务**：凡链接 `dep/MediaKit/` 的编辑器二进制，属于 GPL-3.0-or-later 的衍生作品，分发时须随附完整对应源码或提供 GPL-3.0-or-later 要求的源码获取方式，并保留原作者版权与许可头；仅 `src/`、`apps/` 等原创部分继续按 MIT 提供，不改变 MediaKit 部分的 GPL 许可。
- **FFmpeg 运行时**：仓库只包含 Pascal 动态绑定源码，不包含 FFmpeg 共享库或原生源码；FFmpeg 9.x 共享库为可选外部运行时（LGPL-2.1-or-later 许可），由 `MediaKitFFmpegFindDir` 在运行环境搜索，需另行从上游获取。

## 四、外部工具链（不随仓库分发）

- 构建与运行依赖 Lazarus / Free Pascal 3.2.2 及 LCL（各自遵循其上游许可）；仓库不包含 Lazarus/FPC 编译器二进制。
- MCP 协议与 JSON-RPC 2.0 为公开规范，仓库自行实现 stdio 服务，不捆绑第三方 MCP SDK。

## 五、仍需注意的来源/合规边界

1. **Serpent / MARS / Twofish / RC6 等 AES 候选算法参考代码**：见 2.3，尚未取得单独许可文本，商业发布前需要确认或独立重写。
2. **FastMD5 汇编变体**：`dep/CoreLibrary/Z.MD5.pas` 含 MPL-2.0 / LGPL-3.0-or-later 来源；如分发启用汇编变体的二进制，须履行 LGPL-3.0-or-later 或 MPL-2.0 义务。
3. **专利与算法风险**：密码算法、压缩算法本身可能涉及专利或出口管制；本仓库不提供专利授权或 FTO 分析，商业使用请咨询专业律师。
4. **旧工程迁移样本**：`samples/v2/` 内容来自作者旧作，仅包含脚本与文本数据，不含 paxCompiler、SynEdit、Graphics32 等老编辑器商业组件。

## 六、维护规则

- 任何新增第三方代码、表、资源或二进制前必须先核对上游许可，并同步更新本文件、`LICENSES/`、`dep/README.md` 与中英文 README 风险清单。
- 禁止把来源不明或许可冲突的代码粘贴进仓库；无法清零的残余风险必须公开披露。
- 本文档最后更新：2026-12-27。