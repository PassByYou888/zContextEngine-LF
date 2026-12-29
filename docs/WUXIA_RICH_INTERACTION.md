# 富交互扩展与《武侠仿真 · 江湖行》工程说明

本页记录在“运行端补齐 + 《小黑屋》复刻”之后新增的富交互能力：节点多图附件、视频消息、背景音乐/音效、屏幕弹出式子菜单、双方多模式战斗仿真，以及配套的 LCL 运行端、Web 端、编辑器扩展与《武侠仿真 · 江湖行》示例工程。

核心原则不变：**所有游戏逻辑仍是 100% PascalScript/FPC，数据仍是纯文本 v2 JSON，旧工程字段完全向后兼容**。

## 1. v2 数据模型扩展（可选字段，缺省不影响旧工程）

### 1.1 节点级扩展字段

`project.json` 中任意节点可附加：

- `images`（字符串数组）：进入节点时展示的图片，每项为 `resources` 下相对路径（如 `img/inn.png`），可多张。
- `videos`（字符串数组）：节点内嵌视频消息（如 `video/road_intro.mp4`），在信息流中显示为可播放视频卡片。
- `bgm`（字符串）：进入节点时切换的背景音乐，可为资源路径或 `audio.sounds` 的音效 key。
- `sound`（字符串）：进入节点时触发一次的音效，可为资源路径或音效 key。
- `menu`（字符串）：进入节点时自动弹出的项目子菜单 id。
- `battle`（字符串）：进入节点时自动开始的战斗 id。

### 1.2 项目级 `meta` 扩展

- `audio`（对象）：默认 BGM、按钮音效与音效别名表，结构为 `{ "bgm": "...", "click": "...", "sounds": { "key": "资源路径" } }`。
- `menus`（数组）：屏幕弹出式子菜单定义，每项含 `id/title/subtitle/items`；条目支持 `action = callback / jump / menu / battle / close / sound`，以及 `callback/value/jump/menu/battle/sound/icon/detail/disabled`。
- `battles`（数组）：战斗定义，每项含 `id/title/mode/description/intro/seed/maxRounds/allowFlee/winCallback/loseCallback/fleeCallback/texts/player/enemy`。

战斗 `mode` 支持三种确定性模式（随机数由 `seed` 的 LCG 驱动，可复现）：

- `duel`：回合对决——出剑 / 绝招 / 守势 / 调息 / 撤退；
- `tactical`：见招拆招——敌方每回合预告招式，我方以不同招式应对（蓄力破招 / 守势 / 调息 / 撤退），带克制关系；
- `quick`：快速推演——玩家选择策略倾向，引擎自动推演若干回合后结算，适合快速过场战。

### 1.3 PascalScript 新增方法

脚本宿主在 `TContextInterfaceDataEngine` 事件上暴露以下方法：

`PostImage`、`PostVideo`、`PostBubbleMedia(Textinfo, MediaFileName, IsVideo, Fullscreen)`、`PlaySound`、`PlayMusic`、`StopMusic`、`OpenMenu`、`CloseMenu`、`StartBattle`。其中 `PostBubbleMedia` 由消息发送方显式附带全屏开关：`Fullscreen=True` 的气泡图片/视频在 Web 与桌面运行端点击即进入全屏查看器，支持缩放、平移、还原与关闭；`PostImage/PostObjectImage/PostVideo` 与节点富卡片附件保持兼容，默认也可全屏。

会话层对应新增接口：`ClickMenu` / `CloseMenuByID` / `MenuItemCount` / `StartBattleByID` / `BattleAction` / `NotifyBattleFinished`，以及 `OnPostVideo` 与 `OnExtCommand` 回调。战斗核心独立为纯 Pascal 单元 `src/runner/Z.ContextRunner.Combat.pas`，不依赖 LCL/Web。

## 2. LCL 运行端与 Web 端

### 2.1 LCL 运行端（`apps/zcontext-runner`）

- 游戏页信息流支持节点多图（点击可放大）与视频消息卡片；
- 左侧叠加式“子菜单”弹层：点击条目后按 `action` 触发回调 / 跳转 / 嵌套菜单 / 开战 / 关闭 / 音效；
- 双方战斗面板：显示双方头像、名称、气血条、内力条、当前招式/克制提示、战斗日志与可点击动作按钮；战斗结束显示胜负结算与“收剑离场”/继续按钮，并通过回调推进剧情；
- 音频：会话层下发 `PlaySound/PlayMusic/StopMusic`，LCL 端使用 `TAsyncProcess`/`PlaySound` 兼容方式播放资源目录内 WAV（找不到文件时静默降级，不阻塞界面）；
- 子菜单与战斗按钮点击后的刷新通过 `Application.QueueAsyncCall` 延迟到事件返回后执行，避免同步释放 sender 造成 `Access violation`。

### 2.2 Web 端（`apps/zcontext-web`）

```powershell
# 编译
lazbuild apps/zcontext-web/zcontext_web.lpi

# 启动（同一个 v2 工程目录或 .ctxpkg，手机浏览器可直接访问）
bin\zcontext_web.exe --game=games\wuxia-jianghu --port=8090
# 健康检查：http://127.0.0.1:8090/health
# 局域网手机访问：http://<本机局域网IP>:8090/
```

- 纯 Pascal/FPC 的轻量 HTTP 服务 + 单页 `web/index.html`，通过 `/api/state`、`/api/choose`、`/api/menu`、`/api/battle`、`/api/reset` 等接口驱动同一 `TContextRunnerSession`；
- 支持多图与 lightbox 放大、全屏媒体查看器（图片/视频点击全屏，按钮/滚轮/双指/双击缩放，拖动平移，`+ - 0 Esc` 快捷键，视频空格播放/暂停）、`?style=phone|tablet` 强制界面风格、内嵌 `<video>` 播放、BGM/点击音效（由浏览器策略决定首次交互后开始播放）、子菜单底部弹层、三种战斗模式（duel/tactical/quick）界面与结束结算；
- `/res/` 静态资源直接流式输出，保证图片/音频/视频字节与源文件 SHA256 一致；
- **全屏沉浸阅读模式**：顶部栏新增 `⛶` 按钮、系统选单新增“进入/退出全屏沉浸阅读”；开启后隐藏页面顶部栏与底部状态/行动 dock，信息流占满视口，并尝试调用浏览器 Fullscreen API（Android Chrome 等支持原生全屏；不支持时自动降级为纯 CSS 沉浸布局）。悬浮条保留“菜单 / 帮助 / 静音 / 主题 / 退出全屏”，底部“行动 (N) ▴”按钮可拉起状态与行动底部抽屉（可“收起”或点击遮罩关闭），执行任一行动后抽屉自动收起；主题、静音与沉浸状态记入 `localStorage`。
- **动态页面标题**：`<title>` 默认使用中性文案“ZContext 手机运行端”，载入工程后按 `/api/state` 的 `title` 自动更新为当前游戏名（如“武侠仿真 · 江湖行”），重新开始/读档后同步保持；加载占位不再写死《小黑屋》。
- **新手引导与操作提示**：游戏运行端不再自动弹出“开始闯荡江湖 / 怎么玩”开始页，进入后直接显示当前内容；玩法帮助保留在系统选单“玩法帮助”和沉浸悬浮条 `?` 按钮中。Z 系专家导览的玩法说明已迁入导览工程节点「玩法说明 · 导览怎么玩」。每个行动按钮直接显示 `detail` 说明文字；图片右上角显示“🔍 点击放大”，视频卡片显示“🎬 点画面上的 ▶ 播放视频”，首次 BGM 播放时提示可用 🔊 开关声音；lightbox 增加“点任意处关闭”提示。
- **结局与重开兜底**：当状态中所有任务均为 `[已完成]` 时，信息流末尾自动追加“🏁 本局已达成结局”卡片并提供“↻ 重新开始一局”按钮（调用 `/api/restart`），并自动滚动到卡片可见；`《武侠》` 终章按钮改为“查看江湖履历”（只显示一行摘要）与“重返临安客栈（继续探索）”（真实跳回客栈），不再出现点了没反应的死路。

## 3. 编辑器扩展（`apps/zcontext-editor`）

- **节点属性弹窗**（`zcontext_editor.itemdialog`）新增字段：`附加图片`、`视频消息`、`背景音乐 BGM`、`触发音效 Sound`、`自动子菜单`、`自动战斗`；每行一个资源路径或从下拉选择菜单/战斗 id；
- **工程扩展配置对话框**（`zcontext_editor.extdialog`，主界面“模块”页 → **扩展配置（音频 / 子菜单 / 战斗）…**）：
  - 音频配置页：默认 BGM、按钮音效、音效别名表（`key=资源路径`）；
  - 子菜单页：`menus` JSON 数组编辑；
  - 战斗页：`battles` JSON 数组编辑；
  - 底部 **校验** / **取消** / **校验并应用**；校验失败自动切到对应页并提示原因；应用后写回内存工程，保存工程时写回 `project.json`。
- **校验增强**（`Z.ContextEditor.Core.ValidateProject`）：检查节点 `images/videos` 是否登记在资源表、`bgm/sound` 是否为有效资源或音效 key、节点 `menu/battle` 引用是否存在；检查项目 `audio` 路径/音效表、`menus` id 唯一与条目动作合法、`battles` 字段与头像资源等。
- **冒烟覆盖**（`zcontext_editor.exe --smoke <project> [--smoke-save]`）：新增节点富字段控件往返、扩展对话框绑定/应用/回滚、保存重载后字段与扩展数据一致性检查。

## 4. 《武侠仿真 · 江湖行》示例工程（`games/wuxia-jianghu`）

- 纯文本 v2 工程：6 个场景节点（临安客栈 / 江湖山道 / 黑风寨 / 古井村口 / 荒野破庙 / 终章·名动江湖）、7 个任务、16 个数值、29 个资源（13 张 PNG、12 段 WAV、4 段 MP4），全部由 `tools/gen_assets.py` 程序化生成，未使用外部版权素材；工程由 `tools/build_project.py` 生成 `project.json`，并可在编辑器中打开、修改与保存。
- 玩法闭环：客栈打听消息 → 山道遇小贼（`duel`）→ 黑风寨战头目（`tactical`）→ 古井异闻子菜单 → 荒野破庙探索 → 黑袍剑客（`quick`）→ 终章（9 图 + 4 视频 + 胜利 BGM）。
- 3 个屏幕弹出式子菜单：客栈见闻、古井异闻、破庙探索；支持回调、跳转、嵌套、音效、开战、关闭等动作。

### 4.1 实机截图

Web 端（390×844@2x）：

- 全屏沉浸阅读（隐藏顶部栏与底部 dock，悬浮菜单/帮助/音频/主题/退出）：`docs/screenshots/web_wuxia_fullscreen.png`
- 全屏模式行动底部抽屉（选项带说明文字）：`docs/screenshots/web_wuxia_fullscreen_dock.png`
- 首屏直接显示客栈内容（不再自动弹出“开始闯荡江湖”开始页）：`docs/screenshots/web_wuxia_guided_inn.png`（玩法帮助已迁至 Z 系专家导览节点「玩法说明 · 导览怎么玩」；旧 `web_wuxia_guide.png` 仅作历史归档）
- 终章结局卡片与“重新开始一局”：`docs/screenshots/web_wuxia_finale_ending.png`
- 客栈初始页（多图 + BGM）：`docs/screenshots/web_wuxia_inn.png`
- 客栈见闻子菜单弹层：`docs/screenshots/web_wuxia_submenu.png`
- 山道（多图 + 视频卡片）：`docs/screenshots/web_wuxia_road.png`
- 回合对决（duel）：`docs/screenshots/web_wuxia_battle_duel.png`
- 见招拆招（tactical）：`docs/screenshots/web_wuxia_battle_tactical.png`
- 快速推演（quick）：`docs/screenshots/web_wuxia_battle_quick.png`
- 终章（多图 + 视频 + 结局）：`docs/screenshots/web_wuxia_finale.png`

LCL 运行端（442×792）：

- 客栈初始页：`docs/screenshots/runner_wuxia_inn.png`
- 子菜单弹层：`docs/screenshots/runner_wuxia_submenu.png`
- 回合对决战斗面板：`docs/screenshots/runner_wuxia_battle_duel.png`
- 战后山道页（视频卡片与新选项）：`docs/screenshots/runner_wuxia_road_after_battle.png`

编辑器：

- 打开武侠工程主窗：`docs/screenshots/editor_wuxia_main.png`
- 节点属性弹窗（新字段）：`docs/screenshots/editor_wuxia_node_ext.png`
- 工程扩展配置对话框（音频 / 子菜单 / 战斗三页）：`docs/screenshots/editor_wuxia_ext_audio.png`、`editor_wuxia_ext_menus.png`、`editor_wuxia_ext_battles.png`

## 5. 验证结果（本机 Windows，2026-12-28）

- `zcontext_cli validate games\wuxia-jianghu`：工程结构 + 新资源/菜单/战斗/音频校验，`ok=true`，errors/warnings 为空。
- `tests\wuxia_probe` / Web API 全流程：客栈→子菜单→山道→duel→山寨→tactical→古井→破庙→quick→终章，含音频与图片/视频资源校验，全部通过，`calls=507 audioSeq=53`。
- Web 手机尺寸 E2E（CDP 390×844@2x）：图片/视频加载、lightbox、子菜单、三模式战斗、终章，`errors: []`、`finalOverflow: 0`、图片 `ok:true`、视频 `ready:4`。
- Web 全屏沉浸模式 E2E（390×844 与 360×740）：隐藏 topbar/dock、信息流高度扩展、行动抽屉开关与执行后自动收起、悬浮菜单/退出、浅色主题、360 宽无横向溢出，全部通过，`errors: []`；`feedH 462→844`，顶栏 `scrollWidth=360`。
- Web 新手引导 / 标题 / 结局闭环 E2E（CDP 390×844@2x）：页面标题跟随游戏、首次引导自动弹出与关闭持久化、选项说明可见、图片/视频提示、终章结局卡片自动滚入并可重新开始、菜单“玩法帮助”、沉浸抽屉选项说明，全部通过，`errors: []`；API 全流程 520 calls 后 7 个任务均已完成，结局卡片可重开并回到 3 个客栈选项。
- LCL 运行端实机点击：客栈子菜单关闭、duel 战斗胜利、山道视频卡片与战后选项，无崩溃，界面刷新正确。
- `zcontext_editor.exe --smoke games\wuxia-jianghu --smoke-save`：节点富字段往返、扩展对话框应用/回滚、保存重载保留字段与扩展，`RESULT: PASS project=wuxia-jianghu tree=24 summary=错误 0 项，提示 0 项`。
- 编辑器保存副本 → `zcontext_cli validate` / Web `/api/state`：编辑器保存产物可被运行端读取（含节点图片、BGM、菜单/战斗字段），校验通过；初始状态含 `img/inn.png`、`audio/theme.wav`。
- `lazbuild` 重编 CLI / MCP / Editor：改动后的核心库与工具链兼容，编译/链接成功。