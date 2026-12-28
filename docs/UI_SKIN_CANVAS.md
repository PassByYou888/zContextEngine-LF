# UI 皮肤、紧凑按钮、拖动滚动与 Canvas 节点按钮

本文说明 zContextEngine v2 的界面外观层（Appearance）、按钮 Node/Canvas 协议、桌面端与 Web 端一致交互规则，以及脚本 API。所有能力同时作用于编辑器、LCL 桌面运行端（`apps/zcontext-runner`）和 Web 运行端（`apps/zcontext-web`）。

## 1. 界面皮肤（`meta.appearance`）

在编辑器「工程扩展配置 → 界面皮肤」中可视化编辑，或直接写入 `project.json` 的 `meta.appearance`：

```json
{
  "skin": "jade",
  "palette": {
    "bg": "#081310", "surface": "#0f1e1a", "card": "#142621",
    "accent": "#4fd1a5", "accentText": "#06130f",
    "text": "#e6f5ef", "muted": "#91b3a8", "border": "#27443c",
    "button": "#183029", "buttonText": "#c9f5e5"
  },
  "backgroundImage": "img/inn.png",
  "backgroundDim": 28,
  "buttonScale": 94,
  "minButtonHeight": 46
}
```

- 5 个内置预设：`ink-dark` 墨夜、`paper-light` 宣纸、`jade` 青玉、`crimson` 朱砂、`ocean` 沧澜；`skin` 为 `custom` 时使用 `palette` 自定义色板。
- `backgroundImage` 为相对 `resources/` 的路径；`backgroundDim` 为 0–90 的压暗百分比。
- 模板局部色：菜单 `menus[].accent`、战斗 `battles[].accent` 作为弹层局部强调色，与全局皮肤分层叠加，不破坏按钮自身的 Canvas 配色。
- 运行端可随时切换皮肤：桌面端顶栏「皮肤：青玉」按钮循环切换 5 个预设；Web 端菜单「切换界面皮肤」；同时保留浅/深主题快速切换。切换皮肤只改变运行时外观，不写回工程文件。
- Web 端 `meta.appearance` 会覆盖启动时的默认主题；只有在服务端外观签名变化时才重置本地手动选择的皮肤。
- 《武侠江湖》默认外观为「青玉」+ `img/inn.png` 压暗 28%、按钮缩放 94%、最小触控高度 46。

## 2. 紧凑按钮与滚动

- 选择项 ≤5 个：正常字号/内边距，完整显示模板 `buttonScale` 与 `minButtonHeight`。
- 超过 5 个：自动收紧一级字号与内边距；超过 8 个再收紧一级；最小可点高度始终 ≥44px。
- 超过 5 个时列表顶部显示吸顶提示：Web 端为「共 N 项 · 轻点选择，上下拖动可滚动」，桌面端为「共 N 项 · 点选 / 上下拖动」。
- 触摸/鼠标操作：轻点（位移 ≤7px，桌面端 ≤6px）触发选择；上下拖动超过阈值进入滚动并抑制本次点击；桌面端同时支持滚轮（滚动步长 36px/格）。
- 桌面端拖动坐标基于屏幕光标位置计算，拖动过程中列表滚动不会导致坐标回授抖动。

## 3. Canvas 节点按钮协议

任何一个 `choice:<index>`、`menu:<index>`、`battle:<actionid>` 按钮都可以挂一份 Canvas 规格。规格存于会话层的 `FCanvasSpecs`（target 统一小写），Web 接口输出到 `/api/state` 中对应的 `canvas` 字段，桌面端由 `TFlatButton.SetCanvasSpec` 接收。

```json
{
  "version": 1,
  "style": { "bg": "#183029", "hoverBg": "#1e3a32", "pressedBg": "#10241f", "border": "#2c5a4b", "color": "#e6f5ef", "radius": 14, "height": 92 },
  "height": 92,
  "nodes": [
    { "type": "image", "src": "img/hero.png", "x": 10, "y": 12, "w": 56, "h": 56 },
    { "type": "text", "role": "title", "text": "指路", "x": 78, "y": 10, "w": 170, "h": 24, "fontSize": 16, "bold": true },
    { "type": "text", "role": "subtitle", "text": "第二行说明文字", "x": 78, "y": 36, "w": 170, "h": 20, "fontSize": 12 },
    { "type": "badge", "text": "新", "x": 78, "y": 60, "w": 30, "h": 20, "fill": "#f59e0b", "color": "#1a130b" },
    { "type": "button", "text": "详", "x": 252, "y": 52, "w": 32, "h": 30, "event": "canvas_detail", "payload": "from-canvas", "sound": "audio/click.wav" }
  ],
  "drag": { "enabled": true, "axis": "x", "min": -60, "max": 160, "threshold": 90, "event": "canvas_slide", "payload": "slide-ok", "label": "向右滑动" }
}
```

- 节点类型：`text`（`role = title / subtitle / caption` 或自定义）、`shape`、`image`、`badge`、`button`（左右小按钮）。
- 文字节点支持 `fontSize / bold / color / align / w / h`，未给 `w` 时自动铺满到右侧；运行端会自动缩小字号或省略以保证单行不被裁切。
- 小按钮 `x` 会被自动夹紧在按钮内部，并保持至少 40×36 的可点区域；`event` 为空时等同点击主按钮，`sound` 可以单独指定点击音效。
- `drag` 启用后显示滑动轨道与滑块，达到 `threshold` 触发 `event`，未达到则回弹；横向手势优先于纵向列表滚动。
- 仍兼容旧式 `lines: ["第一行","第二行"]` 简写，会自动生成多行文字节点。

## 4. 脚本 API

PascalScript 通过 `Game.InterfaceEngine` 调用（由 `Z.ContextEngine.ScriptHost.pas` 注册）：

```pascal
Game.InterfaceEngine.SetButtonCanvas('choice:0', specJson);     // 任意 target
Game.InterfaceEngine.SetChoiceCanvas(0, specJson);              // 等价 choice:0
Game.InterfaceEngine.SetMenuCanvas(0, specJson);                // 等价 menu:0
Game.InterfaceEngine.SetBattleCanvas('strike', specJson);       // 等价 battle:strike
Game.InterfaceEngine.ClearButtonCanvases();                     // 清空全部
Game.InterfaceEngine.CanvasEvent('choice:0', 'refresh', '1');   // 直接派发画布事件
```

Canvas 事件会在当前节点的 PascalScript 里查找同名过程：

```pascal
procedure canvas_detail(Target, Payload : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('Canvas 小按钮事件已触发：' + Payload);
end;
```

- 特殊事件名 `@sound` 只播放 `payload` 指定的音频，不写普通点击历史。
- 其他事件通过 `RunEventForCallback` 执行，并以 `kind = canvas` 写入点击历史（含 target、event、payload、ok）。
- Web 端对应 `POST /api/canvas`，请求体 `{"target":"choice:0","event":"canvas_detail","payload":"from-canvas"}`。

## 5. 双端实测记录（2026-12-28）

测试方法：在《武侠江湖》副本上加入「青玉」皮肤、`img/inn.png` 背景、两个 Canvas 按钮（含图片/文字/角标/右侧小按钮与横向滑动条）及 9 个选项用于长列表测试。

- Web（Edge headless 430×900，CDP 真机点击/拖动）：
  - `data-skin=jade`、`--bg=#081310`、`--accent=#4fd1a5`、背景图 `inn.png` 生效，按钮最小高度 46px；
  - 9 项列表触发紧凑布局与吸顶提示，按钮高度 54–92px；
  - 点击小按钮「详」→ 触发 `canvas_detail`，返回文本「Canvas 小按钮事件已触发：from-canvas」，未误触发主选项；
  - 横向拖动滑动条 140px → 触发 `canvas_slide`，返回「滑动确认事件已触发：{"value":140,"payload":"slide-ok"}」；
  - 在可见按钮上向上拖动 140px → 列表 `scrollTop` 变为 140 且未触发点击；
  - 轻点第 3 项 → 正常弹出「客栈酒令 · 第 1/3 局：请出拳」；
  - 皮肤按钮：`jade → crimson`，提示「界面皮肤：朱砂」，色板变量同步更新；
  - 修复：首次载入时服务端皮肤签名未刷新导致停留 `ink-dark`，以及窄屏下 Canvas 节点越界（小按钮被裁切）。
- 桌面 LCL 运行端（1180×780，Win32 真实鼠标点击/拖动 + 截屏）：
  - 载入即应用「青玉」皮肤、背景图与 9 项紧凑列表，`皮肤：青玉` 文案完整显示；
  - 点击小按钮「详」→ 底部信息流出现「Canvas 小按钮事件已触发：from-canvas」，未打开菜单/战斗；
  - 横向拖动滑动条 → 「滑动确认事件已触发：slide-ok」；
  - 纵向拖动列表 140px → 列表滚动且未误触选项；滚轮 3 格正常滚动；
  - 连续切换皮肤：青玉 → 朱砂 → 沧澜 → 墨夜 → 宣纸，浅色主题文字/卡片对比正常，菜单页「界面皮肤：宣纸」完整显示；
  - 修复：Canvas 小按钮越界、按钮文字换行裁切（改单行省略 + 自动缩字号）、滑动条与列表滚动的手势优先级、拖动坐标改用屏幕坐标避免滚动回授、提示文案过长换行、皮肤按钮字号。

## 6. 编辑器侧

- 「工程扩展配置 → 界面皮肤」提供 5 个预设按钮、自定义色板、背景图、压暗、按钮缩放、最小触控高度；保存时写入 `meta.appearance` 并通过 V2 校验（色值格式、范围、预设 ID 合法性）。
- 登录外观层的 `TV2Appearance` 也随 `TObject`/JSON 序列化，旧工程无该字段时自动回退到 `ink-dark` 默认。

## 7. 回归命令

```powershell
lazbuild apps\zcontext-web\zcontext_web.lpi --build-all
lazbuild apps\zcontext-runner\zcontext_runner.lpi --bm=Release --build-all
bin\zcontext_web.exe --game=games\wuxia-jianghu --port=8090
bin\zcontext_runner.exe games\wuxia-jianghu
```