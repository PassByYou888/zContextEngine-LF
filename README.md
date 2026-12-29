# zContextEngine-LF

面向文本冒险 / 对话类作品的 Zen Pascal 体系（Z 系）重构版：**通用引擎库 + 数据包 + 运行器 + 编辑器**。

本仓库由 2023 年的旧 TextGame 工程（Delphi VCL/FMX，内容即代码）改造而来：保留已经验证过的 `Z.ContextEngine.*` 核心库（节点 / 交互节点 / 任务 / 数值模块 / 数据引擎），把“每个作品生成 200+ 个 Pascal 单元再用 Delphi 编成 exe”的旧模型，改为“**一个通用运行器加载数据包**”。

## Z 系专家导览（在线演示）

在线体验：<http://117.72.102.181:8090/>

在 zContextEngine-LF 上实现的互动知识系统：44 个交互节点、172 个子按钮、7 个任务、6 项状态预览，用画像测试、条件推荐、项目星系、脚本四课、8 个专家 FAQ、真实截图墙与终章徽章介绍 Z 系 20+ 旗舰项目与工具体系。工程位于 `games/z-system-guide/`，由 `tools/build_z_system_guide.py` 可复现生成；详见 `docs/Z_SYSTEM_GUIDE.md`。

- 画像测试按身份、兴趣、偏好累加四个方向匹配度，结果页只显示匹配度 ≥ 50 的项目入口。
- 脚本中心后三课按 `NM_Script` 阈值 25 / 50 / 75 逐课解锁；进度综合权重 100，终章进度 ≥ 90 自动授予徽章。
- 交互正文支持逐行高亮 / 低亮 / 普通样式与图标，自动合并为左图右文或上高亮下低亮富卡片；状态区六项数值以进度条实时预览。
- 本次同步修复 Web 结局提示提前出现（新增 `allTasksFinished` 状态字段，全部任务完成才显示结局横幅）与行动按钮行高裁切问题。

![Z 系专家导览手机首屏](docs/screenshots/web_zguide_home_mobile.png)

![项目详情：左图右文富卡片](docs/screenshots/web_zguide_project_rich.png)

![终章徽章与完成状态](docs/screenshots/web_zguide_finale.png)

## 《武侠江湖》独立运行包（Windows 64 位，免安装）

- 本地 v1.0.7 交付目录：`dist/武侠江湖-独立运行包-v1.0.7/`，内含 `武侠江湖-桌面版.exe`、`武侠江湖-Web服务.exe`、`使用说明.txt`、`SHA256SUMS.txt`。
- GitHub Release 下载：<https://github.com/PassByYou888/zContextEngine-LF/releases/tag/v1.0.7>（附件 `wuxia-jianghu-v1.0.7-win64.zip`）。
- 桌面版：双击 `武侠江湖-桌面版.exe` 直接进入游戏，无需安装、无需命令行；采用 iPad 式竖长平板比例布局（顶部栏响应式重排、工作区居中），右上角可在 5 套界面皮肤间切换，并支持 BGM 与音效多通道混音及“音效开/关”一键静音。
- 手机 Web 版：双击 `武侠江湖-Web服务.exe`，控制台窗口会打印 `Phone / LAN URL: http://<本机局域网IP>:8090/`，手机连同一 Wi-Fi 直接打开即可；8090 被占用时自动顺延 8091、8092……；不需要命令行；保持手机竖长布局。
- v1.0.7 更新：桌面运行端改为 iPad 式竖长平板布局，手机 Web 保持竖长结构；Web 与桌面主信息流旁新增「任务」切换页，只显示已启动任务（进行中 / 已完成），未开启任务不再出现；Web 图片/视频卡片间距加大；交互节点正文章节支持逐行富卡片样式（高亮 / 低亮 / 普通）与逐行图标，自动合并为左图右文或上高亮下低亮卡片；节点属性附加图片与视频消息改为“添加 / 删除选中”列表 UI，不再让用户手输路径；编辑器修复点号补全重入报错，并修复按字节截断 UTF-8 中文导致的多处界面乱码。
- v1.0.6 更新：模板严格限定“半屏/全屏”两种模式——半屏只占下方数值与按钮区、上方卷动正文仍可见可滚；全屏占满整屏并禁止发送主屏滚动消息（违规会提示“全屏模式下不能发送滚动信息”）；全屏模板固定“点任意按钮立即关闭、由脚本处理后续”，不再出现按钮常亮或点击无反应；选项统一建议 ≤5（顶天 6）且必须带默认值与超时自动选择提示；删除数字/小游戏模板及全部小游戏章节，模板库只保留战斗与即时响应；战斗固定全屏实时模板（单回合 8 秒默认动作、整场 42 秒强制收场）；主界面支持 1/2/3 列按钮配置；编辑器官网扩展配置页补齐皮肤列数、半屏/全屏规则与点击历史说明并修复文字裁切；《武侠江湖》按新规则重构为 13 章节（7 场景 + 6 全屏战斗），客栈/古井/破庙探索改全屏点击即关，全流程通关测试通过。

## 现状（进行中）

- [x] 核心库 `Z.ContextEngine.*` 6 个单元引入仓库 `src/core/`
- [x] FPC 3.2.2 / Lazarus 编译验证（`tests/core_smoke`）
- [x] 旧编辑器生成的游戏包（`C_GamePackageBuffer`）可直接被 FPC 版核心引擎加载（`tests/package_probe`）
- [x] 新数据格式 v2（`src/v2/Z.ContextEngine.V2.pas`，UTF-8 JSON 工程 + 打包器）+ 旧工程迁移器（`tools/ctxmig`）
- [x] 5 个真实旧作品迁移 → 打包 → 运行核心加载，与旧包全量指纹逐项一致（`tests/v2_verify` + `samples/v2`）
- [x] 核心 `ManualMacro` 改为 UTF-8 / 字节透明（不再依赖系统 ANSI 代码页；旧 GBK 包与 v2 UTF-8 包都能正确展开）
- [x] 脚本宿主 M2-a：`Z.PascalScript` 取代旧商业脚本编译器；5 个真实样本 808 个脚本全部编译，生命周期与点击交互可运行（`tests/script_smoke`）
- [x] 通用运行器 M2-b：无头会话层 `Z.ContextRunner.Session` + LCL GUI 运行器 `apps/zcontext-runner`（加载 v2 工程/`.ctxpkg`、选项滚动/数值/任务详情/日志、存档读档、重新开始、关于作品、浅/深色主题、窗口缩放自适应布局、`--smoke`）
- [x] 编辑器 M3：无头编辑/校验核心 `src/editor/Z.ContextEditor.Core.pas` + LCL GUI 编辑器 `apps/zcontext-editor`（按旧 TextGame 编辑器形态重构：Context/Task/Number/Code House/Resource File/Module information 六页签、TTreeView 上下文树单击预览、双击/右键弹窗属性与脚本编辑，兼容旧编辑器跳转线索与日志/File/Compile 菜单）
- [x] 编辑器 M6：全汉化 + 回归 Windows 原生单主题（去掉自绘皮肤/深浅主题/自绘菜单；顶部原生菜单与图标短标签快捷条 + 各页签图标按钮）；上下文预览拆成“上 ListView 字段 + 下 SynEdit 只读脚本”双窗；属性/脚本窗口改为非模态多窗口可同时打开互相参照；脚本区改用 Lazarus 官方 SynEdit/TSynCompletion，LFM 写入完整默认功能键表（回车、方向键、Home/End、Ctrl+C/V/X/A/Z 等），Pascal 高亮采用 Delphi 配色（关键字藏青加粗、注释绿斜体、字符串/数字蓝、指令青），支持 `.`/`Ctrl+空格` 自动补全、`(` 弹出光标下方调用签名浮窗并同步页脚、`F12`/`Ctrl+Click` 声明跳转与 `Alt+←` 返回、鼠标悬停声明提示、`Ctrl+Shift+F` 脚本符号搜索、`F7`/自动语法检测并把改写后的错误行映射回原始行定位选中
- [x] CLI M4-a：通用命令行 `tools/zcontext-cli`（`info` / `play` / `validate` / `pack` / `version`，UTF-8 JSON 输出与存读档）；修复 FPC 下 DFE Variant 字符串序列化丢中文（仓库内 `dep/CoreLibrary/Z.DFE.pas` 优先覆盖外部只读副本）
- [x] MCP M4-b：stdio JSON-RPC 服务 `tools/zcontext-mcp`（单行消息；`initialize` / `ping` / `tools/list` / `tools/call`；12 个 `context_*` 工具覆盖查询、游玩、校验、打包、会话与存读档）
- [x] 自包含依赖 M4-c：`dep/CoreLibrary` + `dep/ScriptEngine` 最小 FPC 源码闭包；全部 `.lpi` 改为仓库相对路径，不再引用本机外部依赖目录
- [x] 小黑屋式演示工程（`demos/darkroom`）：单按钮生火循环、实时火势衰减、木材/食物资源、任务解锁与收留陌生人；CLI / MCP / LCL 运行器 / 编辑器全部多入口验证通过
- [x] 运行端补齐（手机式四页 UI）：启动器 / 游戏 / 系统选单 / 四槽存读档；支持事件流、可点击高亮回调、数值/任务卡片、浅深主题、定时推进与 `--smoke`，语义对齐旧 Delphi 手机端（详见 `docs/RUNTIME_AND_DARKROOM.md`）
- [x] 《小黑屋》完整可玩复刻（`games/a-dark-room/project.json`）：火势/生火添柴、收留陌生人、营地建造、尘路/矿洞/雾林探索、烽火台结局与 9 个可点击回调；`tests/darkroom_probe` 项目目录与 `.ctxpkg` 全流程 `RESULT: PASS iter=126`
- [x] `.ctxpkg` v2 脚本携带：打包在旧 DFE 压缩包后追加 `[v2 JSON][magic "ZCTX2JPK"][jsonLen]` trailer，运行端/CLI/MCP 可从包重建脚本运行时，旧包仍走兼容加载路径
- [x] 脚本中文字面量修复：`ScriptRewriter` 输出 `#<codepoint>`，由 `Z.PascalScript.Syntax` 解码为系统 ANSI 字符串（含 `const` 常量），宿主边界统一转 UTF-8
- [x] 授权合规与发布文档：`LICENSE`（MIT 原创 + 归属说明）、`THIRD_PARTY_NOTICES.md`、`LICENSES/`、`README_en.md`、`llms.txt`
- [x] 富交互扩展：v2 节点多图/视频/`bgm`/`sound`/`menu`/`battle` 字段、项目 `audio`/`menus`/`battles` 配置、PascalScript `PostImage/PostVideo/PlaySound/PlayMusic/StopMusic/OpenMenu/CloseMenu/StartBattle`、独立战斗引擎（`duel` 回合对决 / `tactical` 见招拆招 / `quick` 快速推演）
- [x] 运行端富交互：LCL 运行端与 Web 端（`apps/zcontext-web`，纯 Pascal HTTP + 手机端页面）均支持多图/视频/音频、屏幕弹出式子菜单、双方战斗面板与结算
- [x] 编辑器扩展：节点属性弹窗支持图片/视频/BGM/音效/子菜单/战斗字段，新增“工程扩展配置（音频 / 子菜单 / 战斗 / 点击历史）”对话框；校验、保存重载与 `--smoke` 覆盖（`Z.ContextEditor.Core` / `Z.ContextEngine.V2` 配套校验助手）
- [x] 《武侠仿真 · 江湖行》v1.0.6 全屏规则重构版（`games/wuxia-jianghu`）：13 章节（7 场景 + 6 固定规则全屏实时战斗），0 个小游戏章节；4 个全屏探索模板（客栈/古井/老者/破庙，3~5 项、45~60 秒默认项）、6 个全屏实时战斗模板（回合对决 / 见招拆招 / 快速推演，单回合 8 秒默认动作、整场 42 秒收场），主界面 `choiceColumns=2`；所有全屏模板点击任意按钮立即关闭并把结果写回主场景，全屏中发主屏滚动消息会报错“全屏模式下不能发送滚动信息”；8 个任务、19 个数值（五种呈现）、29 个复用资源；已通过 Web API 全流程自动通关（终章·名动江湖）、全屏/半屏规则回归与桌面端实机点击验收（详见 `docs/DESIGN.md` 4.12、`docs/screenshots/`）
- [x] GitHub 公开仓库与 v1.0.6 Release 发布（含《武侠江湖》独立运行包；桌面版宽屏 UI、5 套可切换皮肤、BGM 与音效多通道混音，数值五种呈现、半屏/全屏双模式模板与全屏实时战斗、Web 命名存档与干净媒体卡片，内置完整图片/视频/音频资源与 Web Range 播放；保留 5/6 选项上限、默认答案超时、实时战斗与 60 秒章节时限）
- [x] v1.0.7 体验与编辑器修复：双端主信息流旁新增任务切换页且只显示已启动任务（进行中 / 已完成）；Web 图片/视频卡片间距优化；交互节点正文章节支持逐行富卡片（高亮 / 低亮 / 普通 + 图标，合并左图右文或上高亮下低亮）与外观 `taskPanelSide` 左右侧任务切换；节点属性附加图片与视频改为添加 / 删除选中列表 UI；桌面运行端改为 iPad 式竖长平板布局，手机 Web 保持竖长结构；编辑器修复点号补全重入报错与 UTF-8 中文按字节截断乱码
- [x] 点击历史（专家系统 / AI 上下文）：打开后自动记录按钮点击（choice/menu/battle/number/feed/opennumber）、超时自动默认（source=timeout）及点击前后场景 / 任务 / 菜单 / 战斗状态；导出 JSON schema `zcontext.clickhistory.v1`，开启时每次点击自动落盘到 `<存档目录>/<模块>/click_history.json`，关闭后保留记录仍可导出；编辑器“扩展配置 → 点击历史”可设作品默认开关（`meta.clickHistory`），LCL 运行端顶栏“历史”按钮与系统选单支持开关 / 导出 / 清空，Web 端顶部“史”按钮与系统选单入口支持开关 / 查看 / 导出 JSON / 复制 JSON / 清空
- [x] UI 皮肤与 Canvas 节点按钮：`meta.appearance` 支持 5 个预设（墨夜 / 宣纸 / 青玉 / 朱砂 / 沧澜）+ 自定义色板、背景图与压暗、按钮缩放与最小触控高度；菜单/战斗局部 `accent` 与全局皮肤分层；双端支持按钮紧凑密度（>5 项收紧、>8 项再收紧且 ≥44px）、吸顶滚动提示、轻点/上下拖动分离与滚轮；按钮外观可由 PascalScript 通过 `SetButtonCanvas / SetChoiceCanvas / SetMenuCanvas / SetBattleCanvas` 以 Node/Canvas JSON 驱动（文字多行、图片、形状、角标、左右小按钮、横向滑动条），事件纳入点击历史 `kind=canvas`；《武侠江湖》默认采用「青玉」皮肤、背景图压暗与 94% 按钮缩放；Web 与桌面端均已实机点击/拖动闭环验证（详见 `docs/UI_SKIN_CANVAS.md`）
- [x] 编辑器资源文件页实时预览：图片内嵌查看（滚轮缩放、按住拖动平移、适应窗口 / 1:1 / ± / 外部打开），音频内嵌播放器（播放/暂停/停止/进度条，无音频输出设备时降级真实 WAV 波形+时长并明示），视频内嵌 MediaKit 播放（原生解码失败自动回退 MediaKit FFmpeg 软解，播放/暂停/重播/停止/拖动定位/结束状态），文本直接显示内容，特殊数据支持 `editors.json` 注册外部专用编辑器并可在卡片与双击启动（详见 `docs/EDITOR_RESOURCE_PREVIEW.md`）

- [x] Z 系专家导览（`games/z-system-guide/`）：运行在 zContextEngine-LF 上的互动知识系统，44 个交互节点 / 172 个子按钮 / 7 个任务 / 6 项状态预览，覆盖画像测试、条件推荐、项目星系、脚本四课、FAQ、截图墙与终章徽章；Web 端补齐 `allTasksFinished` 修复提前结局提示，行动区按钮行高防裁切；公网演示 <http://117.72.102.181:8090/>（详见 `docs/Z_SYSTEM_GUIDE.md`）

## 目录

- `src/core/`：`Z.ContextEngine.GameModule / Node / InteractiveNode / Task / NM_LIB / Interface_LIB`，以及脚本回调上下文补丁 `Z.ContextEngine.Callback.pas`
- `src/Z.Define.inc`：Z 系编译开关头（与核心库配套）
- `src/v2/`：v2 数据模型 + JSON 读写 + 打包器（`Z.ContextEngine.V2.pas`）、旧工程迁移器（`Z.ContextEngine.V2.Legacy.pas`）
- `src/script/`：Z.PascalScript 脚本宿主（`Z.ContextEngine.ScriptHost.pas`）与旧脚本→PascalScript 单元重写器（`Z.ContextEngine.ScriptRewriter.pas`）
- `src/runner/`：可复用无头会话层 `Z.ContextRunner.Session.pas`（加载 v2 工程/包、场景/选项/数值/任务/日志、存读档）
- `src/editor/`：可复用编辑器核心 `Z.ContextEditor.Core.pas`（工程树操作、结构校验、资源/打包辅助）
- `apps/zcontext-runner/`：LCL GUI 通用运行器（`.lfm + .pas`，标准控件；浅/深色主题；选项滚动、任务详情、重新开始、关于作品、缩放自适应；`--smoke` 自动验证）
- `apps/zcontext-editor/`：LCL GUI 对话工程编辑器（Z Context Studio IDE 工作台，`.lfm + .pas`，全汉化，Windows 原生单主题；左侧活动栏 + 品牌头栏 + 工程标签条 + 六页工作区 + 可折叠输出面板 + 四段状态栏，TreeView 上下文树 + 上下列表/脚本双窗预览 + 非模态多窗口属性/脚本编辑；SynEdit 语法高亮/TSynCompletion 补全/调用签名提示/声明跳转与悬停声明/脚本符号搜索/语法检测与错误行定位；`--smoke` 自动验证）
- `tools/ctxmig/`：命令行工具：`migrate`（旧工程→v2 工程）/ `pack`（v2 工程→`.ctxpkg`）/ `info` / `legacy-info`
- `tools/zcontext-cli/`：通用命令行（`info` / `play` / `validate` / `pack` / `version`，UTF-8 JSON 输出，支持 `--steps` / `--choice` / `--save` / `--load`）
- `tools/zcontext-mcp/`：stdio MCP 服务（JSON-RPC 2.0 单行消息；`context_info/play/validate/pack/open/scene/choose/number_click/tick/save/load/close`）
- `dep/`：自包含 FPC 依赖闭包：`dep/CoreLibrary/`（40 个核心单元 + `.inc`，含 UTF-8 安全补丁 `Z.DFE.pas`）、`dep/ScriptEngine/`（12 个 `Z.PascalScript` 单元）、`dep/MediaKit/`（MediaKit 播放与 FFmpeg 绑定所需的 Z 系依赖闭包，GPL-3.0-or-later）、`dep/Z.Define.inc`；详见 `dep/README.md` 与 `dep/MediaKit/README.md`
- `samples/v2/`：5 个真实旧作品迁移后的 v2 工程（悟空与牛魔王 / 野人传奇 / 猿と魔牛军 / Monkey and Bull / 我是大老板）
- `demos/darkroom/`：小黑屋式按钮循环演示工程（v2 JSON，可直接被 CLI / MCP / 运行器 / 编辑器加载）
- `games/z-system-guide/`：Z 系专家导览互动知识系统（`project.json` + `resources/img/` 21 张真实截图，44 个 Interactive 节点、172 个子按钮）
- `tools/build_z_system_guide.py`：Z 系专家导览工程可复现生成器
- `docs/Z_SYSTEM_GUIDE.md`：Z 系专家导览设计、数值 / 任务权重、生成运行与验证记录
- `games/a-dark-room/`：《小黑屋》完整可玩 v2 工程（26 个交互节点、7 个任务、28 个数值、9 个可点击回调；支持项目目录与 `.ctxpkg` 运行）
- `apps/zcontext-web/`：Web 运行端（纯 Pascal HTTP 服务 `zcontext_web.lpr` + 手机端单页 `web/index.html`，与 LCL 运行端共用 `TContextRunnerSession`，支持多图/视频/BGM/音效、子菜单与三模式战斗、全屏沉浸阅读与行动底部抽屉、动态页面标题、首次玩法引导、选项说明与结局重开卡片）
- `games/wuxia-jianghu/`：《武侠仿真 · 江湖行》v2 重构版（多图/视频/音频、4 个全屏探索模板、3 种模式的 6 场固定规则全屏实时战斗，已删除小游戏章节；`tools/template_library_fragment.json` 保存模板库导出片段，`tools/build_project.py` 生成 `project.json`，可在编辑器继续编辑）
- `tests/core_smoke/`：核心库最小编译/运行冒烟
- `tests/package_probe/`：旧游戏包加载探针（含从旧生成单元提取的 6 个 `.pkg` 样本）
- `tests/v2_verify/`：v2 包加载 + 与旧包全字段指纹比对
- `tests/script_smoke/`：脚本宿主编译 / 生命周期 / 交互 / 数字模块点击冒烟 `script_smoke <v2_project_dir> [--run] [--play=N] [--clicknm] [--errors] [--dumplib] [--dumpscript] [--dumpname=<substr>]`
- `tests/runner_smoke/`：无头会话层回归（5 样本 + `.ctxpkg`，含点击/数值/存读档）
- `tests/runtime_fixture/` + `tests/runtime_probe/`：运行端事件流/可点击高亮/数值点击/存读档夹具与无头探针
- `tests/darkroom_probe/`：《小黑屋》全流程无头探针（火灭重生、建筑、9 个回调、胜利交互、4 槽存读档；支持项目目录与 `.ctxpkg`）
- `tests/editor_smoke/`：编辑器核心回归（5 样本加载/校验/增删操作/保存重载/打包往返）
- `tests/zps_probe/`：Z.PascalScript 词法/解析最小探针
- `tests/script_engine_usage/`：内嵌 ZScript 引擎使用回归（纯 `unit` 库 + `uses` 依赖语法检查、缺主 `begin` 主程序拦截、脚本加载执行并回读全局变量）
- `docs/DESIGN.md`：重构设计说明、v2 数据格式与 M2 脚本/运行器、M3 编辑器、M4 CLI/MCP/自包含依赖设计
- `docs/UI_DESIGN.md`：运行器与编辑器 UI 布局、点击路径、截图与 smoke 覆盖
- `docs/UI_SKIN_CANVAS.md`：界面皮肤（5 预设 + 自定义）、背景图/压暗、紧凑按钮、轻点与拖动滚动、Canvas 节点按钮协议、脚本 API 与双端实测记录
- `docs/EDITOR_RESOURCE_PREVIEW.md`：编辑器资源文件页图片/音频/视频/文本/特殊数据实时预览、`editors.json` 外部编辑器注册与运行时依赖说明
- `editors.example.json`：特殊数据外部编辑器配置示例
- `docs/RUNTIME_AND_DARKROOM.md`：手机式运行端结构/点击路径/与旧 Delphi 端对齐要点、`.ctxpkg` v2 trailer 格式、《小黑屋》玩法与验证矩阵
- `docs/GAME_DESIGN_NOTES.md`：《小黑屋 / A Dark Room》按钮循环、资源与粘性机制研究，以及映射到 v2 引擎的改造建议
- `docs/screenshots/`：运行器与编辑器真实窗口截图
- `LICENSE` / `THIRD_PARTY_NOTICES.md` / `LICENSES/`：MIT 原创许可、第三方归属声明与许可全文
- `README_en.md` / `llms.txt`：英文说明与机器可读项目摘要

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
# 5b) 内嵌脚本引擎使用回归：纯库语法检查 + 主程序入口校验 + 实际运行
lazbuild tests/script_engine_usage/script_engine_usage.lpi
tests/script_engine_usage/script_engine_usage.exe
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
# 13) 富交互扩展 / Web 端 / 《武侠仿真 · 江湖行》
lazbuild apps/zcontext-web/zcontext_web.lpi
bin/zcontext_web.exe --game=games/wuxia-jianghu --port=8090
bin/zcontext_runner.exe games/wuxia-jianghu
bin/zcontext_editor.exe games/wuxia-jianghu
bin/zcontext_editor.exe --smoke games/wuxia-jianghu --smoke-save --result=out/editor_wuxia.txt
```

> `zcontext_mcp.exe` 的 stdout 只输出单行 UTF-8 JSON-RPC 消息（支持 `initialize`、`ping`、`tools/list`、`tools/call`）；诊断信息不写入 stdout。宿主配置命令为 `bin/zcontext_mcp.exe`，无需额外参数。

> 全部 `.lpi` 的搜索路径均指向仓库内 `..\..\src`、`..\..\dep\CoreLibrary`、`..\..\dep\ScriptEngine`（`pmmake.pms` 已登记 GUI 工程规则）；在装有 Lazarus 4.x / FPC 3.2.2 的 Windows 机器上可直接克隆后离线构建，不再需要外部 CoreLibrary / Z.PascalScript 目录。

## 授权与法律风险自评清单（使用前必读）

> 本清单是工程自评，不是法律意见，不构成权利无瑕疵担保。

- **原创部分许可**：`src/`、`apps/`、`tools/`、`tests/`、`demos/`、`samples/`、`docs/` 与构建脚本按 MIT License 发布，全文见 `LICENSE` 与 `LICENSES/MIT.txt`。
- **随仓依赖**：`dep/CoreLibrary` 与 `dep/ScriptEngine` 是 Z 系上游源码副本，原创部分按 MIT，内嵌第三方组件保留各自许可，逐项见 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。
- **第三方组件**：`dep/CoreLibrary/Z.Cipher.imp_TBlowfish.inc` 为 mbed TLS Blowfish 移植（Apache-2.0）；`dep/CoreLibrary/Z.MD5.pas` 含 FastMD5 / MD5_Transform-x64 汇编来源（MPL-2.0 或 LGPL-3.0-or-later，本仓库按 LGPL-3.0-or-later 披露）。
- **尚未完全清零的来源**：`Z.Cipher.imp_TSerpent.inc` 等 AES 候选算法参考实现提示尚无单独许可文本；商业发布前需向上游确认或替换为独立实现。
- **已清除的来源**：旧 Delphi 编辑器中的 paxCompiler、SynEdit、Graphics32 源码与 9 MB 样式表均未进入本仓库（当前脚本编辑器链接 Lazarus 自带 SynEdit 包，不复制其源码）；`Z.AES.pas` 与 `Z.Int128.pas` 已替换为洁净重写版本。
- **无担保**：软件按“现状”提供；分发源码/二进制时请保留 `LICENSE`、`THIRD_PARTY_NOTICES.md`、`LICENSES/` 与源文件版权头。
- **快速自评**：只本地运行 → 保留声明即可；要闭源分发二进制（尤其启用 MD5 汇编）→ 先确认 LGPL-3.0-or-later/MPL-2.0 义务；商业发布 → 先处理 Serpent/MARS/Twofish 残余来源提示；不接受任一风险 → 不要分发，或先完成替换。

## 许可

- 原创代码、样本、工具与文档：MIT License（Copyright (c) 2026 老张 / PassByYou888），见 `LICENSE`。
- 第三方与随仓依赖：见 `THIRD_PARTY_NOTICES.md`、`LICENSES/README.md` 与 `dep/README.md`。

## 项目依赖关系

- **构建环境**：Lazarus 4.x / Free Pascal 3.2.2（Windows 已验证；LCL 标准控件），仓库内 `.lpi` 全部使用相对路径。
- **随仓依赖**：`dep/CoreLibrary` 与 `dep/ScriptEngine`，克隆后可离线编译，不依赖外部 CoreLibrary / Z.PascalScript 目录。
- **外部运行依赖**：无（GUI 需要目标平台 Lazarus LCL 运行时；CLI/MCP 为控制台程序）。
- **相关项目**：Z 系开源工具链（`zpascal.net` 展示的 Z 系项目）；本项目与其无强制代码依赖，可独立使用。

## 技术与代码统计

- **技术体系**：Free Pascal / Object Pascal + Lazarus LCL（`.lfm + .pas` 成对 UI）+ Z.PascalScript 脚本宿主 + JSON v2 数据格式 + DFE 二进制包 + stdio MCP（JSON-RPC 2.0）。
- **代码量（当前工作树统计）**：`src` 14 文件 13,946 行；`apps` 8 文件 4,820 行；`tools` 3 文件 1,334 行；`tests` 8 文件 1,559 行；`demos` 1 文件 375 行；`samples` 5 文件 73,169 行（旧作品迁移数据）；`dep` 108 文件 177,084 行（随仓依赖闭包）。
- **AI 重生成成本假设估算（仅估算）**：原创源码/工具/测试约 1.5 万行，按每行 8~12 tokens 粗估约 12~18 万 tokens；不含旧作品样本 JSON 与 `dep` 依赖闭包。

## Demo 列表与运行截图

- **CLI 运行器**：`bin/zcontext_cli.exe info/validate/play/pack`，支持 v2 工程与 `.ctxpkg`，UTF-8 JSON 输出与存读档。
- **MCP stdio 服务**：`bin/zcontext_mcp.exe`，12 个 `context_*` 工具，支持 `initialize` / `ping` / `tools/list` / `tools/call`。
- **LCL GUI 运行器**：`bin/zcontext_runner.exe`，浅/深色主题，任务详情/重新开始/关于作品、选项滚动与缩放自适应，`--smoke` 自动验证；见下方实机截图。
- **LCL GUI 编辑器**：`bin/zcontext_editor.exe`（Z Context Studio IDE 工作台），全汉化；Windows 原生单主题（原生控件 + 图标按钮），原生菜单 + 54px 品牌头栏六个图标+文字快捷按钮 + 38px 工程标签条 + 72px 左侧活动栏切换六页内容（上下文/任务/数值/脚本库/资源/模块）+ 可折叠输出面板 + 28px 四段响应式状态栏；`Ctrl+P` / `视图 → 快速跳转...` 打开快速跳转对话框，可按名称、路径、类型、符号名或正文/脚本关键字筛选并跳转到上下文节点、任务、数值、脚本库单元或资源；保留 TreeView 上下文树/单击预览/双击或右键编辑体系；上下文页右侧为上 ListView 字段 + 下 SynEdit 只读脚本双窗预览；属性/脚本编辑为非模态多窗口，可同时打开多个节点互相参照；属性区按旧 Delphi 编辑器形态提供节点/任务类型下拉框、`OriginTextTable` 正文列表（新增/删除/编辑/双击）、`PlanJumpTable` 计划跳转列表（添加/删除/编辑/双击、活动计划勾选）、关联任务下拉框与 Root/InteractiveSub/Introduce 节点树选择器；脚本区使用 Lazarus 官方 SynEdit + TSynCompletion（LFM 完整默认功能键表、Delphi 配色语法高亮、`.`/`Ctrl+空格` 自动补全、`(` 光标下方调用签名浮窗 + 页脚提示、`F12`/`Ctrl+Click` 声明跳转与 `Alt+←` 返回、悬停声明提示、`Ctrl+Shift+F` 符号搜索并跳转、`F7`/自动语法检测并把改写后错误行映射回原始行定位选中），`--smoke` 自动验证；见下方实机截图。
- **小黑屋式演示工程**：`demos/darkroom/`，生火 → 添柴 / 收留陌生人 → 尘路探索，CLI / MCP / GUI 全入口验证。

LCL GUI 运行器浅色主题：加载小黑屋式演示工程 `demos/darkroom` 并展示正文、选项、数值、任务与日志。

![zcontext runner light](docs/screenshots/runner_light.png)

LCL GUI 运行器深色主题：同一工程在深色主题下的运行界面。

![zcontext runner dark](docs/screenshots/runner_dark.png)

LCL GUI 编辑器（Z Context Studio IDE 工作台，Windows 原生单主题）：品牌头栏与快捷操作、工程标签条、左侧活动栏切换六页内容、上下文树和右侧“上字段列表 + 下 SynEdit 脚本”双窗预览、可折叠输出面板与四段状态栏。

![zcontext editor ide workbench](docs/screenshots/editor_compact.png)

编辑器任务页：通过快速跳转定位到任务 `T_Battle`，任务树自动展开并选中，右侧显示带“任”类型徽标的预览头与任务内容。

![zcontext editor task workbench](docs/screenshots/editor_task_workbench.png)

快速跳转（`Ctrl+P`）：输入关键字筛选全工程对象，三列显示类型、名称与路径/摘要，↑↓ 选择、Enter 或双击跳转、Esc 取消。

![zcontext editor quick jump](docs/screenshots/quickjump.png)

节点属性/脚本编辑窗口（非模态，可多开互相参照）：左侧原生属性控件（节点类型下拉、节点选择器、计划跳转 ListView 与添加/删除/编辑、红色当前计划索引）、右侧 SynEdit 按 Delphi 配色显示的 PascalScript、代码补全/语法检查按钮与中文状态栏。

![zcontext editor dialog](docs/screenshots/dialog_interactive_v3.png)

`Game.` 补全弹窗（官方 ScriptEngine IntelliSense 候选，白底、选中淡蓝、右侧灰色详情，位于光标附近且钳制在当前显示器工作区内）。

![zcontext editor completion](docs/screenshots/completion_popup.png)

输入 `(` 后在光标下方弹出的非激活式调用签名浮窗（`TSignHintForm`；当前参数淡蓝高亮，弹出后焦点仍在脚本编辑区）。

![zcontext editor signature](docs/screenshots/signature_popup.png)

语法错误定位：改写后的引擎行号映射回编辑器原始行；第 15 行错误被正确整行选中并在状态栏显示行号与原因。

![zcontext editor syntax check](docs/screenshots/editor_syntax_check.png)

## 关于作者

老张（PassByYou888），Z 系开源工具链作者。GitHub：<https://github.com/PassByYou888>