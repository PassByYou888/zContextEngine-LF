# zContextEngine-LF

A Z-framework reimplementation of a text-adventure / dialogue engine: **reusable engine library + v2 data projects + headless runner + CLI + MCP server + LCL GUI runner and editor**.

The project evolves from a 2023 Delphi VCL/FMX TextGame codebase where each title generated 200+ Pascal units. The new model keeps the proven `Z.ContextEngine.*` core (nodes, interactive nodes, tasks, number modules, data engines) and replaces paxCompiler with **Z.PascalScript**, loading UTF-8 JSON projects or packed `.ctxpkg` packages in one generic runner.

## Standalone Windows build (Wuxia Jianghu)

- Local v1.0.7 package folder: `dist/武侠江湖-独立运行包-v1.0.7/` with `武侠江湖-桌面版.exe`, `武侠江湖-Web服务.exe`, `使用说明.txt`, and `SHA256SUMS.txt`.
- GitHub Release download: <https://github.com/PassByYou888/zContextEngine-LF/releases/tag/v1.0.7> (`wuxia-jianghu-v1.0.7-win64.zip`).
- Desktop build: double-click `武侠江湖-桌面版.exe` to start playing; no installer or command line is required. It uses an iPad-style tall tablet layout with a responsive top bar and centered workspace, 5 switchable UI skins and multi-channel BGM + sound-effect mixing plus a one-click sound on/off toggle.
- Mobile Web build: double-click `武侠江湖-Web服务.exe`; the console prints `Phone / LAN URL: http://<LAN-IP>:8090/`. Open that URL on a phone on the same Wi-Fi. If port 8090 is busy, the server automatically tries 8091, 8092, and so on; the mobile portrait layout is preserved.
- v1.0.7 update: the desktop runner switches to an iPad-style tall tablet layout while mobile Web keeps its portrait layout; both runners add a task-page toggle beside the main feed that lists only started tasks (in progress / finished) and hides unopened tasks; Web media card spacing is increased; interactive-node body text supports per-line rich card styles (highlight / muted / normal) with per-line icons, composing left-image/right-text or top-highlight/bottom-muted cards; node image and video lists now use add/remove-selected list UI instead of manual path entry; the editor fixes member-completion re-entrancy errors and UTF-8 byte-truncation mojibake.
- v1.0.6 update: templates now have exactly two modes — half (bottom sheet occupying only the number/action area while the scrolling story above stays visible and scrollable) and full (covers the whole screen and rejects main-screen scrolling messages with “全屏模式下不能发送滚动信息”); full-screen template buttons are fixed to “click any button closes the template immediately, then script handles the outcome”, eliminating sticky highlights and no-op clicks; choices stay at 5 recommended / 6 hard cap with explicit question text, default option and timeout auto-selection notice; all number/mini-game template entries and chapters were removed, leaving battle and instant-response templates only; battles are fixed full-screen real-time templates (8-second round default action, 42-second total limit); editor appearance settings add 1/2/3-column main action buttons and clear half/full rules, with clipped/overlapping labels fixed; Wuxia Jianghu was rebuilt as 13 chapters (7 scenes + 6 full-screen battles) with full-screen click-to-close inn/well/temple menus and a complete API playthrough.

## Status

- [x] Core engine units in `src/core/` with FPC 3.2.2 / Lazarus build and `tests/core_smoke`
- [x] Legacy package loading probe and v2 JSON data model, packer, legacy migrator, and 5 migrated real samples
- [x] Script host with Z.PascalScript; all 808 sample scripts compile and run
- [x] Headless session layer + LCL GUI runner (`apps/zcontext-runner`): scrollable choices, task details, restart, about dialog, save/load, light/dark themes and resize-safe layout
- [x] Editor core + LCL GUI editor (`apps/zcontext-editor`): restored legacy-style six tabs, TreeView context tree with click preview, and non-modal multi-window property/script editors, plus log panel and File/Compile menus
- [x] Editor M6: full Chinese UI, return to Windows-native single-theme controls (no custom skinning, light/dark toggle or owner-drawn menu; native menu + icon quick bar + tab action icons), context preview split into upper ListView fields and lower read-only SynEdit script, non-modal multi-window property/script editing; script pane uses the official Lazarus SynEdit + TSynCompletion with complete default Keystrokes stored in LFM (Enter, arrows, Home/End, Ctrl+C/V/X/A/Z, etc.) and the Delphi syntax palette (navy bold keywords, green italic comments, blue strings/numbers, teal directives), plus `.`/`Ctrl+Space` auto completion, a floating signature hint below the caret on `(` plus footer hint, and `F7`/auto syntax checking that maps rewritten engine lines back to the original editor line for jump-and-select
- [x] Headless CLI (`info` / `play` / `validate` / `pack` / `version`)
- [x] stdio MCP server (`initialize` / `ping` / `tools/list` / `tools/call`, 12 `context_*` tools)
- [x] Self-contained `dep/CoreLibrary` + `dep/ScriptEngine` closure; `.lpi` files use repo-relative paths
- [x] A Dark Room style button-loop demo (`demos/darkroom`) verified across CLI, MCP, GUI runner and editor
- [x] Script text pipeline fixing Chinese literals, `const` strings, host boundaries, click `OnJump`, and script error logging
- [x] License and compliance files: `LICENSE` (MIT for original work), `THIRD_PARTY_NOTICES.md`, `LICENSES/`, `README_en.md`, `llms.txt`
- [x] Public GitHub repository and v1.0.6 Release published (including the Wuxia Jianghu standalone package with widescreen desktop UI, 5 switchable UI skins, BGM/SFX mixing, five number display modes, half/full template modes with fixed full-screen click-to-close behavior and real-time full-screen battles, named Web saves and clean media cards, embedded media resources and Web Range playback; retains 5/6 option caps, default-answer timeouts, real-time battles and 60-second chapter timeout)
- [x] v1.0.7 experience and editor fixes: task-page toggle beside the main feed listing only started tasks (in progress / finished); improved Web image/video card spacing; per-line rich cards (highlight / muted / normal + icons, merged into left-image/right-text or top-highlight/bottom-muted cards) and `taskPanelSide` left/right task toggle; add/remove-selected list UI for node images and videos; tall iPad-style desktop layout with portrait mobile Web preserved; editor member-completion re-entrancy and UTF-8 truncation mojibake fixes

## Repository layout

- `src/core/` — `Z.ContextEngine.GameModule / Node / InteractiveNode / Task / NM_LIB / Interface_LIB` and callback context
- `src/v2/` — v2 project model, JSON I/O, packer and legacy migrator
- `src/script/` — Z.PascalScript host and legacy script rewriter
- `src/runner/` — reusable headless `Z.ContextRunner.Session`
- `src/editor/` — reusable editor core `Z.ContextEditor.Core`
- `apps/zcontext-runner/` — LCL GUI runner (`.lfm + .pas`, light/dark themes, scrollable choices, task details, restart/about, resize-safe layout, `--smoke`)
- `apps/zcontext-editor/` — LCL GUI editor (`.lfm + .pas`, localized Chinese UI, Windows-native single theme, legacy six tabs + TreeView context tree, upper ListView + lower script preview, non-modal multi-window property/script editors, 24x24 icon buttons, SynEdit highlighting/completion/signature help/syntax check with error-line jump, `--smoke`)
- `tools/ctxmig/` — legacy migrator and packer
- `tools/zcontext-cli/` — headless CLI
- `tools/zcontext-mcp/` — stdio MCP JSON-RPC 2.0 server
- `dep/` — self-contained FPC dependency closure with UTF-8 safe `Z.DFE.pas` and local encoding patches
- `samples/v2/` — 5 migrated real legacy projects
- `demos/darkroom/` — A Dark Room style button-loop demo project
- `tests/` — core, package, v2, script, runner, editor and PascalScript probes
- `docs/` — design notes, UI design, game design notes and real screenshots
- `LICENSE`, `THIRD_PARTY_NOTICES.md`, `LICENSES/` — licensing and attribution

## Quick start (Windows / Lazarus 4.x / FPC 3.2.2)

Run from the repository root; replace `lazbuild` with your local path:

```powershell
lazbuild tools/zcontext-cli/zcontext_cli.lpi
bin/zcontext_cli.exe version
bin/zcontext_cli.exe info demos/darkroom
bin/zcontext_cli.exe validate demos/darkroom
bin/zcontext_cli.exe play demos/darkroom --steps=1
bin/zcontext_cli.exe play demos/darkroom --steps=3
bin/zcontext_cli.exe play demos/darkroom --steps=1 --choice=0 --save=out/darkroom.state
bin/zcontext_cli.exe play demos/darkroom --load=out/darkroom.state --choice=1

lazbuild apps/zcontext-runner/zcontext_runner.lpi
bin/zcontext_runner.exe --smoke demos/darkroom --steps=20 --save=out/darkroom_runner.state --result=out/darkroom_runner.txt
lazbuild apps/zcontext-editor/zcontext_editor.lpi
bin/zcontext_editor.exe --smoke demos/darkroom --result=out/darkroom_editor.txt
lazbuild tools/zcontext-mcp/zcontext_mcp.lpi
bin/zcontext_mcp.exe
```

## Verification summary

- `script_smoke`: 6 projects compile with 0 errors (darkroom 4/4; wukong 225; jp 214; yeren 123; en 224; imbigboss 22)
- `runner_smoke` and `editor_smoke`: PASS for darkroom and all 5 legacy samples
- GUI runner smoke: `RESULT: PASS fails=0`; GUI editor smoke: `RESULT: PASS` with 0 validation errors
- MCP JSONL replay: 7 requests, 7 single-line responses, Chinese scene/choices/values intact

## Licensing and legal risk checklist (read before use)

> Engineering self-assessment, not legal advice; no warranty of clean title.

- Original code (`src/`, `apps/`, `tools/`, `tests/`, `demos/`, `samples/`, `docs/`, scripts and README) is released under the MIT License; see `LICENSE` and `LICENSES/MIT.txt`.
- `dep/CoreLibrary` and `dep/ScriptEngine` are vendored Z-framework sources; original parts are MIT, embedded third-party parts keep their own licenses. See `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
- `dep/CoreLibrary/Z.Cipher.imp_TBlowfish.inc` is a Pascal port of mbed TLS Blowfish (Apache-2.0).
- `dep/CoreLibrary/Z.MD5.pas` contains FastMD5 / MD5_Transform-x64 lineage (MPL-2.0 or LGPL-3.0-or-later); disclosed under LGPL-3.0-or-later. Current FPC builds use the pure Pascal fallback; binaries enabling the assembly path must comply with LGPL-3.0-or-later or MPL-2.0.
- Residual source boundary: `Z.Cipher.imp_TSerpent.inc` and other AES-candidate reference implementations (MARS, Twofish, RC6) may reference public reference code without a separate license file inside the source; confirm upstream terms or replace with independent implementations before commercial distribution.
- `Z.AES.pas` and `Z.Int128.pas` are clean-room implementations; no legacy EldoS / eStreamSoftware code remains. No paxCompiler, SynEdit, Graphics32 or legacy stylebook is vendored (the editor now links the Lazarus SynEdit package as an external dependency).
- Software is provided "AS IS"; keep `LICENSE`, `THIRD_PARTY_NOTICES.md`, `LICENSES/` and source headers when redistributing.

## Dependencies

- Build: Lazarus 4.x / Free Pascal 3.2.2 with LCL (standard controls); all `.lpi` files are self-contained via `dep/`.
- Runtime: no external runtime beyond the target platform Lazarus runtime; CLI and MCP are console executables.

## Code statistics

- `src`: 14 files, 13,946 lines; `apps`: 8 files, 4,820 lines; `tools`: 3 files, 1,334 lines; `tests`: 8 files, 1,559 lines; `demos`: 1 file, 375 lines; `samples`: 5 files, 73,169 lines of migrated project data; `dep`: 108 files, 177,084 lines.
- AI regeneration rough estimate (not a quote): ~15k original lines ≈ 120k–180k tokens excluding sample JSON and `dep/`.

## Demos and screenshots

- **CLI**: `bin/zcontext_cli.exe info/play/validate/pack` with UTF-8 JSON and save/load.
- **MCP**: `bin/zcontext_mcp.exe` over stdio with 12 `context_*` tools.
- **LCL GUI runner**: `bin/zcontext_runner.exe`, light/dark themes, task details/restart/about, scrollable choices, resize-safe layout, `--smoke`.
- **LCL GUI editor**: `bin/zcontext_editor.exe` (Z Context Studio IDE workbench), localized Chinese UI; Windows-native single theme (native menu, 54px brand header with 6 icon+text quick actions, 38px project tab strip, 72px activity bar switching six workspace pages, collapsible output panel, 28px four-segment responsive status bar); `Ctrl+P` / `View -> Quick Jump...` aggregates context nodes, tasks, numbers, script units and resources for multi-term filtering and jumps across pages; legacy TreeView context tree + click preview; context preview split into upper ListView fields and lower read-only SynEdit script; non-modal multi-window property/script editors following the legacy Delphi editor controls (node/task type ComboBox, Interactive `OriginTextTable` ListView with add/delete/edit/double-click, InteractiveSub `PlanJumpTable` ListView with add/delete/edit/double-click/active-plan check, link-task ComboBox, and a tree node picker for Root/InteractiveSub/Introduce targets); official Lazarus SynEdit + TSynCompletion with LFM-stored default Keystrokes, Delphi syntax palette, `.`/`Ctrl+Space` auto completion, floating signature hint below the caret on `(` (+ footer hint) and `F7`/auto syntax check with original-line mapping and offending-line jump/selection; `--smoke`.
- **Darkroom demo**: `demos/darkroom/`, single-button loop with fire decay, resources, tasks and stranger/road events.

LCL GUI runner in light theme: loads the `demos/darkroom` project and shows story text, choices, numbers, tasks and log.

![zcontext runner light](docs/screenshots/runner_light.png)

LCL GUI runner in dark theme: the same project rendered with the dark theme.

![zcontext runner dark](docs/screenshots/runner_dark.png)

LCL GUI editor (Z Context Studio IDE workbench, Windows-native single theme): brand header and quick actions, project strip, activity bar switching six pages, Context tree and right-side upper field list + lower read-only SynEdit script preview, collapsible output panel and four-segment status bar; shown after a `Ctrl+P` quick jump to the `下山` context node.

![zcontext editor ide workbench](docs/screenshots/editor_compact.png)

Task page after a quick jump to task `T_Battle`: task tree auto-expanded and selected, task preview header with its type badge, output panel and status bar.

![zcontext editor task workbench](docs/screenshots/editor_task_workbench.png)

Quick Jump (`Ctrl+P`): filter all project objects with three columns (type, name, path/summary); `Up/Down` to select, `Enter` or double-click to jump, `Esc` to cancel.

![zcontext editor quick jump](docs/screenshots/quickjump.png)

Node property/script editor window (non-modal, multiple windows can stay open for cross-reference): native property controls on the left (type ComboBox, read-only node picker, plan-jump ListView with add/delete/edit and red active index), syntax-highlighted SynEdit script on the right, completion/syntax-check buttons and Chinese status bar.

![zcontext editor dialog](docs/screenshots/editor_dialog.png)

Interactive node editor: `OriginText` multi-line memo and `OriginTextTable` ListView with add/delete/edit/double-click.

![zcontext editor dialog interactive](docs/screenshots/editor_dialog_interactive.png)

`game.` member completion popup (TSynCompletion, anchored near the caret and clamped to the current monitor work area).

![zcontext editor completion](docs/screenshots/editor_completion.png)

Non-activating call-signature popup shown below the caret on `(` (`TSignHintForm`; the footer hint is kept in sync and focus stays in the script editor).

![zcontext editor signature](docs/screenshots/editor_signature.png)

Syntax error localization: the rewritten engine line is mapped back to the original editor line; the injected error on line 15 is selected with the correct line/column message.

![zcontext editor syntax check](docs/screenshots/editor_syntax_check.png)

## About the author

老张 (PassByYou888), author of the Z-framework open-source toolchain. GitHub: <https://github.com/PassByYou888>