# 许可全文索引

本目录保存 zContextEngine-LF 所需的标准许可全文。根 `LICENSE` 是 MIT 许可与归属说明；`dep/` 中的第三方组件仍保留各自许可，逐项清单见根 `THIRD_PARTY_NOTICES.md`。

- `MIT.txt` — MIT License，适用于 zContextEngine-LF 原创部分（`src/`、`apps/`、`tools/`、`tests/`、`demos/`、`samples/`、`docs/`、构建脚本与 README）。
- `Apache-2.0.txt` — Apache License 2.0，适用于 `dep/CoreLibrary/Z.Cipher.imp_TBlowfish.inc` 中来自 mbed TLS（ARM Limited）的 Blowfish 移植。
- `LGPL-3.0.txt` — GNU Lesser General Public License v3.0，适用于 `dep/CoreLibrary/Z.MD5.pas` 中 FastMD5 / MD5_Transform-x64 汇编来源（MPL-2.0 或 LGPL-3.0-or-later 双许可，本仓库按 LGPL-3.0-or-later 口径披露）。

如后续新增第三方代码或资源，必须同时在 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/` 登记并保留原作者版权头。
- `GPL-3.0.txt` — GNU General Public License v3.0，适用于 `dep/MediaKit/`（Z-MediaKit 依赖闭包，GPL-3.0-or-later）及其中的派生组件；链接该目录的二进制分发须遵守 GPL-3.0-or-later。
