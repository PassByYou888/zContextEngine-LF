# -*- coding: utf-8 -*-
import json, os

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "games", "z-system-guide")
OUT = os.path.join(ROOT, "project.json")
USES = "uses Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants;"

PROJECTS = {
    30: dict(flag="NM_Seen30", title="Z-Studio Desktop", icon="img/zstudio.png", images=["img/zstudio.png", "img/hero.jpg"],
             intro="Z-Studio Desktop 是 Z 系的桌面体验入口，把项目、社区、更新与工具装进同一个工作台。",
             cards=[
                 ("一个桌面入口，聚合 Z 系内容与体验", "从项目发现、社区到工具启动，不用在多个目录之间来回找。", "img/zstudio.png"),
                 ("配合 ZToolBox 使用更完整", "ZToolBox 负责成品工具集合与安装更新，Z-Studio 负责内容与体验入口。", "img/hero.jpg"),
                 ("适合：想先看全景、再逐步深入的体验者", "先浏览项目卡片，再按兴趣打开对应工具；也可直接试用本导览工程。", ""),
             ],
             footer="仓库：github.com/PassByYou888/Z-Studio · 版本线 2.15.0"),
    31: dict(flag="NM_Seen31", title="ZToolBox + Z-UpdateCenter", icon="img/updatecenter.png", images=["img/updatecenter.png"],
             intro="ZToolBox Suite 是 Z 系成品工具大集合与统一入口，Z-UpdateCenter 负责已装工具登记、更新检查与统一更新。",
             cards=[
                 ("清单驱动多工具协作启动", "按清单启动工具、自动注入依赖；提供 CPU / CUDA / worker 三种形态安装包。", "img/updatecenter.png"),
                 ("统一入口与统一更新", "已装工具集中登记，检查到新版本时从统一入口完成更新，减少到处找安装包。", ""),
                 ("适合：想把 Z 系工具一次装齐的人", "先装 ZToolBox Suite，再用 Z-Studio / Z-UpdateCenter 管理后续体验与更新。", ""),
             ],
             footer="仓库：github.com/PassByYou888/Z-Studio"),
    32: dict(flag="NM_Seen32", title="Z-Snap", icon="img/snap.png", images=["img/snap.png"],
             intro="Z-Snap 是 Windows 原生、全自研的开源截图与录屏工具：热键冻结框选、放大镜取色、标注、贴图、GIF / MP4 / MKV 录制与时间线编辑。",
             cards=[
                 ("截图、GIF、视频录制一条龙", "热键冻结框选、放大镜取色、七类标注、复制 / 保存 / 贴图 / 本地历史。", "img/snap.png"),
                 ("纯 Pascal 编解码 + 系统声音", "v2.0.0 起支持 MP4 / MKV 选区视频录制、纯 Pascal H.264/H.265 与时间线编辑。", ""),
                 ("可被智能体调用", "内置 MCP 服务与 CLI，可接入 Z-AgentHub 或其他自动化流程；GPL-3.0-or-later。", ""),
             ],
             footer="仓库：github.com/PassByYou888/Z-Snap · 版本线 2.5.0"),
    33: dict(flag="NM_Seen33", title="Z-PicEditor + Z-Shotcut-LF", icon="img/picedit.png", images=["img/picedit.png", "img/shotcut.png"],
             intro="图片编辑与视频编辑都采用“独立运行 + 宿主内弹出 GUI 编辑并返回结果”的双形态。",
             cards=[
                 ("Z-PicEditor：独立 + 宿主双形态", "可单独启动编辑保存，也可由宿主弹出编辑器，点“完成并返回”把成品回传宿主。", "img/picedit.png"),
                 ("Z-Shotcut-LF：视频服务化", "Shotcut 服务化分支：外部控制时间线、保存 .mlt、导出 MP4；中文编辑器带“完成并导出并返回”。", "img/shotcut.png"),
                 ("适合：做工具链集成与内容生产", "不想把图片/视频编辑做成不可控的一键 API，而希望人工在专业界面里完成再回传。", ""),
             ],
             footer="仓库：github.com/PassByYou888/Z-PicEditor / Z-Shotcut-LF"),
    34: dict(flag="NM_Seen34", title="Z.ImLang + Z-IconStudio + Z-FontStudio", icon="img/imlang.png", images=["img/imlang.png", "img/iconstudio.png", "img/fontstudio.png"],
             intro="图形、图标、字体三件套：从“用语言画图”到图标工作台，再到自研 .zFont 字体构建。",
             cards=[
                 ("Z.ImLang：图片生成语言", "纯 Object Pascal，支持图表语言（流程图、架构图、泳道、组织、K 线、统计图）、Studio 工作台、2225 模板与 16 工具 MCP。", "img/imlang.png"),
                 ("Z-IconStudio：图标 / 图像 / 视频工作台", "多尺寸 ICO 编译、图层提取、本地 AI 生图与黑底转透明、纯算法分类 + 本地 LLM 精细分类兜底。", "img/iconstudio.png"),
                 ("Z-FontStudio：自研字体构建", "把系统字体构建成 Z 光栅引擎 .zFont，支持中文简繁 / 纯英文 / 全部字符集与独立 Emoji 开关。", "img/fontstudio.png"),
             ],
             footer="仓库：github.com/PassByYou888/Z-ImLang / Z-IconStudio / Z-FontStudio"),
    35: dict(flag="NM_Seen35", title="Z-AgentHub + Z-MCP Hub + LingoFuse", icon="img/agenthub.png", images=["img/agenthub.png", "img/mcphub.png"],
             intro="智能体、MCP 与跨语言连接层：把模型、工具、多语言运行时接到一起。",
             cards=[
                 ("LingoFuse：零 IDL 跨语言 RPC", "26 种语言原生绑定、JSON ABI 覆盖 29 种目标，支持同机共享内存 IPC 与跨机网格。", "img/agenthub.png"),
                 ("Z-AgentHub：智能体应用中枢", "成熟 Python 智能体运行时：主循环、多模型、MCP Server、RAG、AI 搜索子系统与桌面控制台。", "img/agenthub.png"),
                 ("Z-MCP Hub：MCP 运行大屏", "自动发现并巡检 ZToolBox / Z-AgentHub 的 MCP 服务，呈现 KPI、延迟趋势、健康分布与调试台。", "img/mcphub.png"),
             ],
             footer="仓库：github.com/PassByYou888/Z-AgentHub / Z-MCP-Hub / LingoFuse"),
    36: dict(flag="NM_Seen36", title="zContextEngine-LF 对话引擎", icon="img/context_web.png", images=["img/context_web.png", "img/context_desktop.png", "img/context_editor.png"],
             intro="你现在正在使用的专家系统，就运行在 zContextEngine-LF 上：对话引擎、可视化编辑器、桌面运行端与手机 Web 运行端。",
             cards=[
                 ("节点 + 数值 + 任务 + 脚本", "每个页面是 Interactive 节点，按钮是子节点；NM_ 数值显示为状态卡，T_ 任务显示在任务页。", "img/context_web.png"),
                 ("桌面竖长平板 / 手机竖长 Web", "桌面端按平板竖屏比例排版；手机 Web 以竖长卡片流呈现，任务页只显示已启动任务。", "img/context_desktop.png"),
                 ("富卡片与可视化编辑器", "正文逐行配置高亮/低亮/图标，合成左图右文或上高亮下低亮卡片；附加图片/视频用列表增删。", "img/context_editor.png"),
             ],
             footer="仓库：github.com/PassByYou888/zContextEngine-LF · 版本线 1.0.7"),
    37: dict(flag="NM_Seen37", title="PascalScript Studio + Z-TextStudio", icon="img/psstudio.png", images=["img/psstudio.png", "img/textstudio.png"],
             intro="写 PascalScript 与读多语言代码，各有一把趁手编辑器。",
             cards=[
                 ("PascalScript Studio：脚本 IDE", "面向 Lazarus + FPC：中英文双模板、123 种语言高亮、16 工具标准 MCP、AI 内联改码与实时续写；无 LLM 也能运行；MIT。", "img/psstudio.png"),
                 ("Z-TextStudio：独立通用文本编辑器", "123 种 LingoFuse 语言高亮、查找替换、转到行、明暗主题；纯编辑器，不编译不运行、不内置 AI/MCP；MIT。", "img/textstudio.png"),
                 ("适合：脚本开发者与多语言阅读者", "先读代码、再改代码、最后接入 MCP；与 zContextEngine 编辑器共享同一套 PascalScript 语法体系。", ""),
             ],
             footer="仓库：github.com/PassByYou888/PascalScriptStudio / Z-TextStudio"),
    38: dict(flag="NM_Seen38", title="zFileTunnel-LF + ZSearch Studio + zWiki-LF", icon="img/filetunnel.png", images=["img/filetunnel.png", "img/search.png"],
             intro="文件传输、AI 搜索与本地知识库：知识获取、检索与沉淀的一组配套工具。",
             cards=[
                 ("zFileTunnel-LF：加密文件隧道", "基于 LingoFuse 的跨平台加密文件隧道 5.2.3：图形客户端、Web 控制台、服务端、MCP 与安装器，支持中文文件名与大文件传输。", "img/filetunnel.png"),
                 ("ZSearch Studio：AI 深度搜索与找图", "Agent 自动选源改写与复盘，14 个自研搜索插件、11 类结果形态，本地文本/视觉模型边搜边爬，带引用回答；MIT。", "img/search.png"),
                 ("zWiki-LF：本地 Wiki 与 RAG", "本地运行、手机可编辑、RAG 回写审核与 MCP 维护台，并与 Z-AgentHub 双向绑定。", ""),
             ],
             footer="仓库：github.com/PassByYou888/zFileTunnel-LF / ZSearch-Studio / zWiki-LF"),
    39: dict(flag="NM_Seen39", title="zTTS-Studio + Z-MediaKit 音视频工具群", icon="img/tts.jpg", images=["img/tts.jpg", "img/mediakit.jpg"],
             intro="从语音合成到音视频容器与播放器，Z 系把媒体能力放进了自研 Pascal 栈。",
             cards=[
                 ("zTTS-Studio：流式语音工作台", "支持 SAPI 多音色播报与 VoxCPM2 零样本声音克隆，提供本地 UI、HTTP/WS API、MCP stdio 与 CLI。", "img/tts.jpg"),
                 ("Z-MediaKit：纯 Pascal 音视频框架", "MP4/MKV/FLAC 封装解封装、H.264/H.265 与 MP3/AAC 等编解码、GIF 编解码、RTSP/RTMP、音频主时钟播放器。", "img/mediakit.jpg"),
                 ("适合：做本地化、可离线的内容生产", "配合 Z-Snap 录屏、Z-Shotcut-LF 剪辑与 zContextEngine 运行端，可串成完整内容流水线。", ""),
             ],
             footer="仓库：github.com/PassByYou888/Z-MediaKit · gitee.com/passbyyou888/ztts-studio"),
}

FAQ = {
    51: ("Z 系是什么？谁在做？", "img/hero.jpg", [
        ("一套从底座到成品的开源工程群", "Z 系覆盖渲染底座、字体与图像、桌面工具、脚本 IDE、智能体与对话引擎，主要托管在 GitHub 与 Gitee。", "img/hero.jpg"),
        ("不是单个软件，而是可组合的工具家族", "每个项目可独立使用，也能通过 MCP、LingoFuse、统一更新与对话系统连成工作流。", ""),
        ("如何快速了解？", "用本导览的画像测试选方向，再逛项目星系与截图墙，最后到 zpascal.net 看完整目录。", ""),
    ]),
    52: ("我不会 Pascal，也能用 Z 系吗？", "img/psstudio.png", [
        ("能。成品工具优先提供图形界面", "Z-Studio、ZToolBox、Z-Snap、Z-IconStudio、Z-PicEditor、Z-FontStudio 等都有可直接操作的桌面 UI。", "img/psstudio.png"),
        ("想改脚本也有低门槛入口", "PascalScript Studio 有中英文模板、补全、签名提示与语法检查；Z-TextStudio 支持 123 种语言高亮。", "img/textstudio.png"),
        ("大模型是可选项", "不少工具与编辑器不依赖 LLM 也能运行；需要智能体能力时再接入 Z-AgentHub / MCP。", ""),
    ]),
    53: ("Z 系工具之间怎么协作？", "img/iconstudio.png", [
        ("统一入口：ZToolBox + Z-Studio", "ZToolBox 管理安装与依赖，Z-Studio 提供项目与体验入口，Z-UpdateCenter 检查更新。", "img/updatecenter.png"),
        ("能力连接：MCP 与 LingoFuse", "工具把能力暴露成 MCP 服务；Z-MCP Hub 巡检与调试；LingoFuse 负责 26 种语言的 RPC 互通。", "img/mcphub.png"),
        ("内容流程也能串起来", "Z-Snap 录制 → Z-PicEditor / Z-Shotcut-LF 编辑并回传 → Z-IconStudio / Z.ImLang / Z-FontStudio 做素材。", "img/shotcut.png"),
    ]),
    54: ("支持哪些平台？", "img/context_desktop.png", [
        ("Windows 是桌面工具主力", "大多数带 GUI 的工具使用 Lazarus / FPC 开发，提供 Windows 版本与便携包。", "img/context_desktop.png"),
        ("跨平台底座也在持续补齐", "LingoFuse 提供 10 个平台预编译包；核心库兼容 Linux、macOS、FreeBSD 等目标。", ""),
        ("对话系统的双端形态", "zContextEngine-LF 提供桌面运行端（竖长平板式布局）与手机 Web 运行端（竖长卡片流）。", "img/context_web.png"),
    ]),
    55: ("数据和模型能离线吗？", "img/search.png", [
        ("本地优先是默认思路", "zWiki-LF、ZSearch Studio、Z-AgentHub 都支持本地模型或本地数据源；模型与 LLM 可以是可选项。", "img/search.png"),
        ("文件和数据留在自己机器", "桌面工具主要读写本地文件；zFileTunnel-LF 用于跨机加密传输，不依赖公共网盘。", "img/filetunnel.png"),
        ("按项目选择配置", "不同工具对在线模型/搜索源的依赖不同，安装前看对应项目 README 即可。", ""),
    ]),
    56: ("如何参与开源、反馈问题？", "img/zstudio.png", [
        ("先逛目录再挑项目", "打开 zpascal.net 的项目目录，按领域查看截图、版本、仓库链接与使用说明。", "img/zstudio.png"),
        ("GitHub / Gitee 上反馈", "遇到问题附上系统版本、复现步骤与截图/GIF；喜欢哪个项目就 Star、Issue 或 PR。", ""),
        ("把实际使用场景讲清楚", "说明你是在什么工具、哪个步骤、期望什么结果，维护者更容易定位与复现。", ""),
    ]),
    57: ("zContextEngine 和普通聊天框有什么区别？", "img/context_web.png", [
        ("它不是聊天记录，而是可运行的对话应用", "节点、按钮、数值状态、任务、图片、音频、脚本和分支跳转都保存在工程里，可按同一路径重复运行。", "img/context_web.png"),
        ("前后逻辑与状态可见", "选项可以按条件显示，进度与匹配度显示在状态区；任务页只列出已经启动的任务。", ""),
        ("双端一致", "同一工程可以由桌面运行端、手机 Web、CLI 与 MCP 加载；本导览就是活例子。", "img/context_desktop.png"),
    ]),
    58: ("为什么它适合做专家系统？", "img/context_editor.png", [
        ("知识可以拆成可跳转的节点", "把领域知识拆成“主厅 → 路径 → 子问题 → 结论”，每一步都能用按钮跳转与返回。", "img/context_editor.png"),
        ("用数值做画像和诊断", "选择题累加 NM_ 匹配度，条件选项按分数出现，形成简单的专家规则引擎。", ""),
        ("脚本可继续扩展", "需要更复杂逻辑时，用 PascalScript 读写数值、完成任务、调用运行端 API；也能通过 MCP 接入工具数据。", ""),
    ]),
}

# ---------- scripts ----------
def node_script(extra_inhere="", extra_procs=""):
    L = []
    L += [USES, "", "var", "  Node : TContextEngineInteractiveNode;", ""]
    L += ["procedure Loaded;", "begin", "  Node := TContextEngineInteractiveNode(Instance.Data);", "end;", ""]
    L += ["procedure OpenStatus;", "begin"]
    for nm in ["NM_Progress", "NM_Tools", "NM_Vision", "NM_Agents", "NM_Code", "NM_Script"]:
        L.append(f"  Game.InterfaceEngine.OpenNumber(Game.{nm}, False);")
    L += ["end;", ""]
    L += ["procedure UpdateProgress;", "var", "  p : Integer;", "begin", "  p := 0;"]
    L += ["  if Game.NM_Quiz.AsInteger >= 100 then", "    p := p + 20;"]
    L += ["  if Game.NM_Tour.AsInteger >= 100 then", "    p := p + 10", "  else if Game.NM_Tour.AsInteger >= 75 then", "    p := p + 8", "  else if Game.NM_Tour.AsInteger >= 50 then", "    p := p + 5", "  else if Game.NM_Tour.AsInteger >= 25 then", "    p := p + 3;"]
    L += ["  p := p + (Game.NM_Script.AsInteger div 5);"]
    L += ["  if Game.NM_Viewed.AsInteger >= 6 then", "    p := p + 20", "  else", "    p := p + Game.NM_Viewed.AsInteger * 3;"]
    L += ["  if Game.NM_Faq.AsInteger >= 3 then", "    p := p + 15", "  else", "    p := p + Game.NM_Faq.AsInteger * 5;"]
    L += ["  if Game.NM_Gallery.AsInteger >= 1 then", "    p := p + 15;"]
    L += ["  if Game.T_Finish.IsFinished then", "    p := 100;"]
    L += ["  if p > 100 then", "    p := 100;"]
    L += ["  Game.NM_Progress.AsInteger := p;"]
    L += ["  if Game.T_Finish.IsFinished then", "    Game.NM_Badge.AsInteger := 3", "  else if p >= 90 then", "    Game.NM_Badge.AsInteger := 3", "  else if p >= 60 then", "    Game.NM_Badge.AsInteger := 2", "  else if p >= 30 then", "    Game.NM_Badge.AsInteger := 1;"]
    auto = [
        ("T_Start", "(Game.NM_Tour.AsInteger >= 100) or (Game.NM_Quiz.AsInteger >= 100)"),
        ("T_Quiz", "Game.NM_Quiz.AsInteger >= 100"),
        ("T_Script", "Game.NM_Script.AsInteger >= 100"),
        ("T_Projects", "Game.NM_Viewed.AsInteger >= 3"),
        ("T_Faq", "Game.NM_Faq.AsInteger >= 3"),
        ("T_Gallery", "Game.NM_Gallery.AsInteger >= 1"),
    ]
    for t, cond in auto:
        L += [f"  if ({cond}) and (not Game.{t}.IsFinished) then", "  begin", f"    if not Game.{t}.IsOpened then", f"      Game.{t}.Open;", f"    Game.{t}.Finish;", "  end;"]
    L += ["end;", ""]
    L += ["procedure RefreshText;", "begin", "end;", ""]
    L += ["procedure InHere;", "begin", "  OpenStatus;"]
    if extra_inhere:
        L += extra_inhere.rstrip("\n").split("\n")
    L += ["  UpdateProgress;", "end;", ""]
    L += ["procedure OutHere;", "begin", "end;", ""]
    L += ["procedure Progress(deltaTime : Double);", "begin", "end;", ""]
    if extra_procs:
        L += extra_procs.rstrip("\n").split("\n") + [""]
    L += ["begin", "end."]
    return {"active": True, "style": "pascal", "code": L}

def sub_script(on_jump="", visible_cond="True"):
    L = [USES, "", "var", "  Node : TContextEngineInteractiveSubNode;", ""]
    L += ["procedure Loaded;", "begin", "  Node := TContextEngineInteractiveSubNode(Instance.Data);", "end;", ""]
    L += ["procedure OnVisible;", "begin", f"  Node.Visible := {visible_cond};", "end;", ""]
    L += ["procedure OnJump;", "begin"]
    if on_jump:
        L += on_jump.rstrip("\n").split("\n")
    else:
        L += ["end;"]
        # we already appended begin, need end; ensure close
        L = L[:-1] + ["end;"] if L[-1] == "end;" else L
    if on_jump:
        L += ["end;"]
    L += [""]
    L += ["procedure OnDestroy;", "begin", "end;", ""]
    L += ["procedure Progress(deltaTime : Double);", "begin", "end;", ""]
    L += ["begin", "end."]
    return {"active": True, "style": "pascal", "code": L}

# ---------- builders ----------
child_seq = 1001
def make_child(text, jump, detail="", on_jump="", visible_cond="True", visible_static=True):
    global child_seq
    cid = child_seq; child_seq += 1
    return {
        "id": cid, "class": "InteractiveSub", "text": text, "expanded": False,
        "usesPopupJump": False, "jump": jump, "visible": visible_static, "detail": detail,
        "usedPlanJump": False, "planJumpTable": [], "activePlanIndex": -1,
        "noVisibleTimeCanShowEffect": False, "linkTaskProgress": -1,
        "script": sub_script(on_jump, visible_cond), "children": []
    }

def rich(spec):
    lines, styles, icons = [], [], []
    for item in spec:
        if item[0] == "n":
            lines.append(item[1]); styles.append("normal"); icons.append("")
        elif item[0] == "card":
            _, title, desc, icon = item
            lines.append(title); styles.append("highlight"); icons.append(icon)
            lines.append(desc); styles.append("muted"); icons.append("")
        elif item[0] == "h":
            _, title, icon = item
            lines.append(title); styles.append("highlight"); icons.append(icon)
    return lines, styles, icons

nodes = []
def add_node(nid, title, spec, choices, images=None, extra_inhere="", extra_procs=""):
    lines, styles, icons = rich(spec)
    n = {
        "id": nid, "class": "Interactive", "text": title, "visibledTitle": True,
        "originText": lines, "printTriggerInfo": False, "activeOriginTextIndex": -1,
        "originTextTable": [],
        "script": node_script(extra_inhere, extra_procs),
        "children": choices, "originTextStyles": styles, "originTextIcons": icons,
    }
    if images:
        n["images"] = images
    nodes.append(n)

# helper opening tasks text
def open_task_lines(task, current=True):
    lines = [f"  if (not Game.{task}.IsOpened) and (not Game.{task}.IsFinished) then", "  begin", f"    Game.{task}.Open;"]
    if current:
        lines += [f"    Game.InterfaceEngine.SetCurrentTask(Game.{task});"]
    lines += ["  end;"]
    return "\n".join(lines)

# 1 Hub
add_node(1, "Z 系专家导览", [
    ("n", "欢迎来到 Z 系专家导览：这不是一份静态说明书，而是在 zContextEngine-LF 对话引擎上运行的互动知识系统。"),
    ("n", "这里用真实节点跳转、状态数值、任务页与富卡片，带你从全景、画像、项目、脚本引擎、FAQ 到真实截图逐步了解 Z 系。"),
    ("card", "先选一条路径，3 分钟找到最适合你的 Z 系入口", "新手推荐「60 秒看懂 Z 系」；想直接要推荐就做「画像测试」；想自己探索就进「项目星系」。", "img/hero.jpg"),
    ("card", "状态区会实时记录你的探索", "状态区显示探索进度、四个方向匹配度、脚本学习进度、已读项目与问答数量；任务页只列出已启动任务。手机风格状态区在底部，平板风格在右侧栏。", "img/zstudio.png"),
    ("n", "每一页的按钮都在真实运行：点击后更新数值、切换节点、解锁下一课或完成任务。现在开始吧。"),
], [
    make_child("60 秒看懂 Z 系（新手推荐）", "0:2", "四页快速建立全景：分层、协作、智能体与下一步。", on_jump=open_task_lines("T_Start", False)),
    make_child("做一份 Z 系画像测试", "0:10", "三道选择题，生成你的方向匹配度和项目推荐。", on_jump=open_task_lines("T_Start", False) + "\n" + open_task_lines("T_Quiz", True)),
    make_child("逛项目星系（按兴趣）", "0:20", "按工具应用、图形媒体、智能体、脚本工程四个星区浏览。", on_jump=open_task_lines("T_Projects", True)),
    make_child("深入脚本引擎与编辑器", "0:40", "四节微课：节点脚本、编辑器、双端运行、MCP 与专家系统。", on_jump=open_task_lines("T_Script", True)),
    make_child("专家问答 FAQ", "0:50", "八个常见问题，按状态自动记录已读问答。", on_jump=open_task_lines("T_Faq", True)),
    make_child("看真实截图墙", "0:60", "三组真实运行截图：对话系统、工具与编辑器、媒体与视觉。", on_jump=open_task_lines("T_Gallery", True)),
    make_child("玩法说明：导览怎么玩", "0:6", "三步上手、任务页与数值状态、手机 / 平板风格切换。"),
], images=["img/hero.jpg"])

# 6 Onboarding/Help node (the old auto-popup start page now lives inside the guide as a node)
add_node(6, "玩法说明 · 导览怎么玩", [
    ("n", "欢迎来到 Z 系专家导览。首屏就是 Z 系介绍主厅，不再有单独的“开始闯荡江湖”开始页；玩法说明收纳在本节点里，随时可从主厅进入。"),
    ("card", "第 1 步：选一个入口", "主厅和每个页面底部的按钮都可以直接点击：可以跳到下一节点、回到上一层，或者重新回到导览主厅。按钮下面的小字会说明点击后会发生什么。", "img/hero.jpg"),
    ("card", "第 2 步：看状态与任务", "状态区实时显示探索进度、方向匹配度、脚本学习进度等数值；任务页只列出已经启动的任务，并显示任务自己的名称、进度与说明。", "img/context_web.png"),
    ("card", "第 3 步：切换界面风格", "手机风格用底部状态与行动栏；平板风格是竖长平板结构，主信息流在左、状态与行动在右侧栏。可在「☰ 菜单 → 界面风格」里随时切换。", "img/context_desktop.png"),
    ("card", "全屏与模板不会冲突", "全屏模板会覆盖整个运行区域并固定关闭按钮；半屏模板只覆盖底部区域。平板风格打开模板时会临时收起右侧栏，让模板内容完整显示。", "img/context_editor.png"),
    ("n", "准备好了就从这里出发：去主厅挑一条路径，或者直接开始「60 秒看懂 Z 系」。"),
], [
    make_child("开始：60 秒看懂 Z 系", "0:2", "四页快速建立 Z 系全景。", on_jump=open_task_lines("T_Start", False)),
    make_child("去做画像测试", "0:10", "三道选择题，得到方向匹配度与推荐。", on_jump=open_task_lines("T_Start", False) + "\n" + open_task_lines("T_Quiz", True)),
    make_child("返回导览主厅", "0:1"),
], images=["img/hero.jpg", "img/context_web.png"])

# Tour 2-5
add_node(2, "60 秒看懂 Z 系 · 1/4 全貌", [
    ("n", "先给你一张地图：Z 系由四层构成，每一层都有可独立使用的开源项目。"),
    ("card", "① 渲染与基础库层", "Z.DrawEngine、Z-Raster、Z.ImLang、Z-FontBuilder 等构成统一图形、图像与字体底座。", "img/imlang.png"),
    ("card", "② 成品工具层", "Z-Studio、ZToolBox、Z-Snap、Z-IconStudio、Z-PicEditor、Z-FontStudio 等直接可用的桌面工具。", "img/zstudio.png"),
    ("card", "③ 智能体与跨语言层", "LingoFuse、Z-AgentHub、Z-MCP Hub 负责连接大模型、MCP 工具与 26 种语言运行时。", "img/agenthub.png"),
    ("card", "④ 对话与专家系统层", "zContextEngine-LF 把节点、数值、任务、脚本与富卡片组合成可运行的对话应用——就是你现在看到的这一套。", "img/context_web.png"),
    ("n", "下一页：这些工具在实际场景里怎么协作。"),
], [
    make_child("下一站：工具怎么协作", "0:3", "看 Z-Snap、Z-PicEditor、ZToolBox 等如何串成工作流。", on_jump="  if Game.NM_Tour.AsInteger < 25 then\n    Game.NM_Tour.AsInteger := 25;"),
    make_child("直接去做画像测试", "0:10", "跳过入门，用三道题得到方向匹配度。", on_jump=open_task_lines("T_Quiz", True)),
    make_child("返回导览主厅", "0:1"),
])

add_node(3, "60 秒看懂 Z 系 · 2/4 工具协作", [
    ("n", "Z 系工具不是一个孤岛：它们通过统一入口、MCP 与文件/媒体流程互相连接。"),
    ("card", "统一入口：ZToolBox + Z-Studio + Z-UpdateCenter", "ZToolBox 管清单、依赖与安装；Z-Studio 管项目与体验入口；Z-UpdateCenter 管已装工具与更新。", "img/updatecenter.png"),
    ("card", "媒体流程：录制 → 编辑 → 返回宿主", "Z-Snap 负责截图/录屏/GIF；Z-PicEditor 与 Z-Shotcut-LF 支持宿主弹出专业 GUI，编辑后把结果回传。", "img/picedit.png"),
    ("card", "素材生产：Z.ImLang / Z-IconStudio / Z-FontStudio", "用语言生成图表与结构图，用图标工作台做 ICO 与分类，用字体工作台构建 .zFont。", "img/iconstudio.png"),
    ("card", "工具接入：MCP 统一暴露", "各工具提供 CLI 或 MCP 服务，Z-MCP Hub 负责发现、巡检、延迟监控与接入调试。", "img/mcphub.png"),
], [
    make_child("下一站：智能体与脚本层", "0:4", "看 LingoFuse、Z-AgentHub 与 zContextEngine 的分工。", on_jump="  if Game.NM_Tour.AsInteger < 50 then\n    Game.NM_Tour.AsInteger := 50;"),
    make_child("返回上一页", "0:2"),
    make_child("返回导览主厅", "0:1"),
])

add_node(4, "60 秒看懂 Z 系 · 3/4 智能体与脚本", [
    ("n", "如果说工具层解决“现在能做什么”，智能体与脚本层解决“怎么自动连接与持续扩展”。"),
    ("card", "LingoFuse：零 IDL、无桩代码的跨语言 RPC", "26 种语言原生绑定，JSON ABI 覆盖 29 种目标；同机可用共享内存 IPC，跨机可组成网格。", "img/agenthub.png"),
    ("card", "Z-AgentHub：智能体应用中枢", "Python 智能体运行时、多模型 Provider、MCP Server、RAG、自研 AI 搜索与原生桌面控制台。", "img/search.png"),
    ("card", "zContextEngine-LF：对话与专家系统", "可视化编辑器 + 桌面/手机双运行端 + 点击历史；PascalScript 让每个节点都能写逻辑。", "img/context_editor.png"),
    ("card", "PascalScript Studio：脚本 IDE 与 MCP", "中英文模板、123 种语言高亮、16 工具标准 MCP、AI 内联改码；无 LLM 也能运行。", "img/psstudio.png"),
], [
    make_child("下一站：选你的下一步", "0:5", "通往画像测试、项目星系、脚本课与 FAQ。", on_jump="  if Game.NM_Tour.AsInteger < 75 then\n    Game.NM_Tour.AsInteger := 75;"),
    make_child("返回上一页", "0:3"),
    make_child("返回导览主厅", "0:1"),
])

add_node(5, "60 秒看懂 Z 系 · 4/4 下一步", [
    ("n", "全景看完了。接下来用画像或项目星系找到你的第一站，再决定深入哪一层。"),
    ("card", "想被推荐：做画像测试", "三道题累加四个方向匹配度，结果页只显示达到阈值的方向按钮。", "img/zstudio.png"),
    ("card", "想自己逛：进项目星系", "四个星区，十个项目详情页，每个都给出适用人群、真实截图与仓库入口。", "img/iconstudio.png"),
    ("card", "想知道原理：去脚本引擎中心", "四节微课逐层解锁，学完自动完成“读懂脚本引擎”任务。", "img/context_editor.png"),
    ("n", "完成本页后，状态区的「导览.入门进度」会到达 100%，并自动完成入门任务。"),
], [
    make_child("去做画像测试", "0:10", "得到方向匹配度与推荐项目。", on_jump=open_task_lines("T_Quiz", True)),
    make_child("去项目星系", "0:20", "按四个星区浏览项目。", on_jump=open_task_lines("T_Projects", True)),
    make_child("去脚本引擎中心", "0:40", "从第一课开始逐层解锁。", on_jump=open_task_lines("T_Script", True)),
    make_child("去 FAQ 常见问答", "0:50", "八个问题回答 Z 系范围、平台、离线与专家系统。", on_jump=open_task_lines("T_Faq", True)),
    make_child("返回导览主厅", "0:1"),
], extra_inhere="  if Game.NM_Tour.AsInteger < 100 then\n    Game.NM_Tour.AsInteger := 100;")

# Quiz 10-13
add_node(10, "Z 系画像测试 · 第 1/3 题", [
    ("n", "问题 1/3：你更像哪一种角色？没有标准答案，选最接近你现在状态的一项。"),
    ("card", "这个测试在做什么？", "每题会给你在「工具应用 / 图形媒体 / 智能体 AI / 脚本工程」四个方向上加分；答完三题后展示匹配度 ≥ 50 的方向。", "img/zstudio.png"),
    ("n", "选择后立即进入下一题，状态区会显示画像完整度。"),
], [
    make_child("独立开发者：自己写、自己发、自己维护", "0:11", "偏向工具与脚本工程。", on_jump="  Game.NM_Profile.AsInteger := 1;\n  Game.NM_Tools.AsInteger := Game.NM_Tools.AsInteger + 15;\n  Game.NM_Code.AsInteger := Game.NM_Code.AsInteger + 10;"),
    make_child("产品 / 创业者：关注用户体验与落地", "0:11", "偏向工具应用与智能体 AI。", on_jump="  Game.NM_Profile.AsInteger := 2;\n  Game.NM_Tools.AsInteger := Game.NM_Tools.AsInteger + 10;\n  Game.NM_Agents.AsInteger := Game.NM_Agents.AsInteger + 10;"),
    make_child("设计师 / 创作者：重视觉、重内容", "0:11", "偏向图形媒体。", on_jump="  Game.NM_Profile.AsInteger := 3;\n  Game.NM_Vision.AsInteger := Game.NM_Vision.AsInteger + 15;"),
    make_child("技术爱好者：想先弄懂再上手", "0:11", "偏向脚本工程与智能体 AI。", on_jump="  Game.NM_Profile.AsInteger := 4;\n  Game.NM_Code.AsInteger := Game.NM_Code.AsInteger + 10;\n  Game.NM_Agents.AsInteger := Game.NM_Agents.AsInteger + 5;"),
], extra_inhere="  if not Game.T_Quiz.IsOpened then\n  begin\n    Game.T_Quiz.Open;\n    Game.InterfaceEngine.SetCurrentTask(Game.T_Quiz);\n  end;")

add_node(11, "Z 系画像测试 · 第 2/3 题", [
    ("n", "问题 2/3：以下哪一类 Z 系工具最让你想立刻点开看看？"),
    ("card", "方向权重最高的一题", "本题会把对应方向直接加到 35 分，基本决定你的首选星区。", "img/iconstudio.png"),
    ("n", "选完进入第 3 题，最后再叠加一项工作方式偏好。"),
], [
    make_child("桌面效率工具：截图、图标、字体、统一管理", "0:12", "工具应用 +35", on_jump="  Game.NM_Track.AsInteger := 1;\n  Game.NM_Tools.AsInteger := Game.NM_Tools.AsInteger + 35;"),
    make_child("图形图像与音视频：生成、编辑、播放", "0:12", "图形媒体 +35", on_jump="  Game.NM_Track.AsInteger := 2;\n  Game.NM_Vision.AsInteger := Game.NM_Vision.AsInteger + 35;"),
    make_child("智能体与 AI：Agent、MCP、RAG、搜索", "0:12", "智能体 AI +35", on_jump="  Game.NM_Track.AsInteger := 3;\n  Game.NM_Agents.AsInteger := Game.NM_Agents.AsInteger + 35;"),
    make_child("脚本与底层：IDE、跨语言、渲染底座", "0:12", "脚本工程 +35", on_jump="  Game.NM_Track.AsInteger := 4;\n  Game.NM_Code.AsInteger := Game.NM_Code.AsInteger + 35;"),
])

add_node(12, "Z 系画像测试 · 第 3/3 题", [
    ("n", "问题 3/3：你更享受哪一种使用方式？"),
    ("card", "最后一题", "答完自动生成画像结果并完成任务「完成 Z 系画像测试」。", "img/agenthub.png"),
    ("n", "三题全凭直觉即可，结果页会给出推荐入口。"),
], [
    make_child("开箱即用：最好装完就能直接干活", "0:13", "工具应用 +15", on_jump="  Game.NM_Tools.AsInteger := Game.NM_Tools.AsInteger + 15;"),
    make_child("源码可控：最好能读源码、改脚本", "0:13", "脚本工程 +15", on_jump="  Game.NM_Code.AsInteger := Game.NM_Code.AsInteger + 15;"),
    make_child("自己搭系统：把模型、工具、知识库串起来", "0:13", "智能体 AI +15", on_jump="  Game.NM_Agents.AsInteger := Game.NM_Agents.AsInteger + 15;"),
    make_child("内容优先：先做图、做字、做视频", "0:13", "图形媒体 +15", on_jump="  Game.NM_Vision.AsInteger := Game.NM_Vision.AsInteger + 15;"),
])

add_node(13, "Z 系画像结果", [
    ("n", "画像测试已完成：状态区的「画像」与四个方向匹配度已经更新，下方只显示匹配度达到 50 的方向入口。"),
    ("card", "怎么读你的匹配度？", "NM_Tools / NM_Vision / NM_Agents / NM_Code 分别是四个方向的分数；分数越高，越推荐作为你的第一站。", "img/zstudio.png"),
    ("card", "四个方向对应什么？", "工具应用＝桌面效率与统一管理；图形媒体＝图像/图标/字体/音视频；智能体 AI＝Agent/MCP/RAG；脚本工程＝脚本 IDE、跨语言与对话引擎。", "img/agenthub.png"),
    ("card", "想重新选？", "返回主厅后可再次进入画像测试，分数会继续累加；也可以直接逛项目星系。", "img/iconstudio.png"),
    ("n", "入口会随你的画像显示；如果没有看到某个方向，说明该方向当前分数低于 50。"),
], [
    make_child("查看匹配项目：工具与应用", "0:21", "匹配度 ≥ 50 时显示。", visible_cond="Game.NM_Tools.AsInteger >= 50", visible_static=False, on_jump=open_task_lines("T_Projects", True)),
    make_child("查看匹配项目：图形与媒体", "0:22", "匹配度 ≥ 50 时显示。", visible_cond="Game.NM_Vision.AsInteger >= 50", visible_static=False, on_jump=open_task_lines("T_Projects", True)),
    make_child("查看匹配项目：智能体与 AI", "0:23", "匹配度 ≥ 50 时显示。", visible_cond="Game.NM_Agents.AsInteger >= 50", visible_static=False, on_jump=open_task_lines("T_Projects", True)),
    make_child("查看匹配项目：脚本与工程", "0:24", "匹配度 ≥ 50 时显示。", visible_cond="Game.NM_Code.AsInteger >= 50", visible_static=False, on_jump=open_task_lines("T_Projects", True)),
    make_child("逛完整项目星系", "0:20", "四个星区全部可看。", on_jump=open_task_lines("T_Projects", True)),
    make_child("返回导览主厅", "0:1"),
], extra_inhere="  if Game.NM_Quiz.AsInteger < 100 then\n  begin\n    Game.NM_Quiz.AsInteger := 100;\n    Game.InterfaceEngine.PostTextInfo('画像测试完成：已更新四个方向的匹配度，并完成任务「完成 Z 系画像测试」。');\n  end;")

# Project hubs 20-24
add_node(20, "项目星系", [
    ("n", "Z 系当前在网站上收录了 81 个开源项目，这里挑出最成体系、最适合作为入口的一批，按四个星区组织。"),
    ("card", "选一个星区进入", "工具应用、图形媒体、智能体 AI、脚本工程；每个详情页都有真实截图、适用人群与仓库入口。", "img/zstudio.png"),
    ("card", "已读项目会累计", "每首次进入一个项目详情页，已读项目 +1；累计 3 个自动完成任务「浏览 3 个 Z 系项目」。", "img/hero.jpg"),
    ("n", "想看完整目录可到网站 zpascal.net 的项目页；想先看总览可进「关于 Z 系 / 终章入口」。"),
], [
    make_child("星区一：工具与应用", "0:21", "Z-Studio、ZToolBox、Z-Snap、Z-IconStudio / Z-FontStudio。"),
    make_child("星区二：图形与媒体", "0:22", "Z-PicEditor / Z-Shotcut-LF、Z.ImLang、音视频与截图墙。"),
    make_child("星区三：智能体与 AI", "0:23", "Z-AgentHub、MCP Hub、LingoFuse、zContextEngine。"),
    make_child("星区四：脚本与工程", "0:24", "zContextEngine、PascalScript Studio、Z-TextStudio、加密隧道与搜索。"),
    make_child("关于 Z 系 / 终章入口", "0:70", "开源入口、网站与导览徽章领取。"),
    make_child("返回导览主厅", "0:1"),
], extra_inhere=open_task_lines("T_Projects", True))

add_node(21, "项目星系 · 工具与应用", [
    ("n", "先让工具把日常工作跑顺：统一入口、截图录屏、桌面工作台与视觉素材工具都在这一区。"),
    ("card", "推荐路线", "ZToolBox 装工具 → Z-Studio 看项目 → Z-Snap 截图录屏 → Z-IconStudio / Z-FontStudio 做素材。", "img/zstudio.png"),
    ("n", "选一个项目看真实截图与适用人群；每个项目首次打开会累计「已读项目」。"),
], [
    make_child("Z-Studio Desktop：Z 系桌面体验入口", "0:30", "项目、社区、更新与工具入口。"),
    make_child("ZToolBox + Z-UpdateCenter：工具大集合", "0:31", "清单驱动、依赖注入、统一更新。"),
    make_child("Z-Snap：截图 / GIF / 视频录制", "0:32", "热键截图、标注、录屏与 MCP。"),
    make_child("Z-IconStudio / Z-FontStudio：图标与字体", "0:34", "图标图像视频工作台与 .zFont 构建。"),
    make_child("返回项目星系", "0:20"),
])

add_node(22, "项目星系 · 图形与媒体", [
    ("n", "图形、图像、字体、音视频：从语言生成图表到双形态编辑器，再到纯 Pascal 媒体栈。"),
    ("card", "推荐路线", "Z.ImLang 生成图表/结构图 → Z-IconStudio 做图标 → Z-PicEditor / Z-Shotcut-LF 编辑返回 → Z-MediaKit 与 zTTS 处理音视频。", "img/imlang.png"),
    ("n", "也可以先看第三组真实截图墙，再选项目深入。"),
], [
    make_child("Z-PicEditor / Z-Shotcut-LF：双形态编辑器", "0:33", "独立运行 + 宿主弹出 GUI 编辑并返回。"),
    make_child("Z.ImLang / Z-IconStudio / Z-FontStudio", "0:34", "图片生成语言、图标工作台、字体构建。"),
    make_child("zTTS / Z-MediaKit 与音视频工具群", "0:39", "语音合成、容器编解码与播放器。"),
    make_child("看真实截图墙 · 媒体与视觉", "0:62", "直接看一组工具界面截图。", on_jump="  Game.NM_Gallery.AsInteger := 1;"),
    make_child("返回项目星系", "0:20"),
])

add_node(23, "项目星系 · 智能体与 AI", [
    ("n", "把大模型、工具调用与跨语言服务接起来：LingoFuse 做底座，Z-AgentHub 做运行时，Z-MCP Hub 做监控与调试。"),
    ("card", "推荐路线", "先用 Z-MCP Hub 看服务全貌，再用 Z-AgentHub 接模型与工具，需要跨语言时用 LingoFuse。", "img/agenthub.png"),
    ("card", "对话系统也能做专家系统", "zContextEngine-LF 把节点、数值、任务与脚本组合成可交互的专家知识系统，就是本导览。", "img/context_web.png"),
], [
    make_child("Z-AgentHub / Z-MCP Hub / LingoFuse", "0:35", "智能体运行时、MCP 运行大屏与跨语言 RPC。"),
    make_child("zContextEngine-LF：对话引擎与编辑器", "0:36", "本导览运行所在的引擎。"),
    make_child("zFileTunnel / ZSearch / zWiki-LF", "0:38", "文件隧道、AI 搜索与本地知识库。"),
    make_child("专家问答 FAQ", "0:50", "看智能体与专家系统的常见问题。"),
    make_child("返回项目星系", "0:20"),
])

add_node(24, "项目星系 · 脚本与工程", [
    ("n", "从写脚本到读源码，再到跨机传文件：这一区更适合愿意动手和改造的开发者。"),
    ("card", "推荐路线", "PascalScript Studio 写脚本 → Z-TextStudio 读多语言代码 → zContextEngine 做对话应用 → zFileTunnel 跨机传文件。", "img/psstudio.png"),
    ("card", "想先弄懂原理？", "去脚本引擎中心完成四节微课，会自动完成任务「读懂脚本引擎」。", "img/context_editor.png"),
], [
    make_child("zContextEngine-LF 对话引擎", "0:36", "节点、数值、任务、脚本与双运行端。"),
    make_child("PascalScript Studio / Z-TextStudio", "0:37", "脚本 IDE 与 123 语言高亮编辑器。"),
    make_child("zFileTunnel / ZSearch / zWiki-LF", "0:38", "加密文件隧道、AI 搜索、本地 Wiki。"),
    make_child("去脚本引擎中心（四节微课）", "0:40", "逐层解锁课程。", on_jump=open_task_lines("T_Script", True)),
    make_child("返回项目星系", "0:20"),
])

# Project details 30-39
for pid, p in PROJECTS.items():
    spec = [("n", p["intro"])]
    for title, desc, ic in p["cards"]:
        spec.append(("card", title, desc, ic))
    spec.append(("n", p["footer"]))
    choices = [
        make_child("下一个项目：去项目星系继续逛", "0:20", "换一个星区或项目。"),
        make_child("去 FAQ 常见问答", "0:50"),
        make_child("返回导览主厅", "0:1"),
    ]
    extra = f"  if Game.{p['flag']}.AsInteger = 0 then\n  begin\n    Game.{p['flag']}.AsInteger := 1;\n    Game.NM_Viewed.AsInteger := Game.NM_Viewed.AsInteger + 1;\n  end;"
    add_node(pid, p["title"], spec, choices, images=p["images"], extra_inhere=extra)

# Script center 40-44
add_node(40, "脚本引擎中心", [
    ("n", "四节微课，从节点脚本到专家系统。每进入一节，课程进度 +25；课程按顺序解锁，全部完成会自动完成任务「读懂脚本引擎」。"),
    ("card", "第 1 课：脚本引擎是什么", "节点、数值、任务与四个生命周期事件；先建立整体心智模型。", "img/context_editor.png"),
    ("card", "第 2 课：编辑器与 IntelliSense", "可视化属性编辑、代码编辑、点号补全与括号签名提示；了解卡死修复背后的压力测试。", "img/context_script.png"),
    ("card", "第 3 课：多端运行与富卡片", "桌面竖长平板布局、手机竖长 Web、任务页过滤与富卡片合成规则。", "img/context_desktop.png"),
    ("card", "第 4 课：MCP 与专家系统", "如何用条件按钮、数值状态与节点跳转搭一个专家系统。", "img/context_web.png"),
    ("n", "状态区的「学习.脚本引擎」会实时显示课程进度。"),
], [
    make_child("第 1 课：脚本引擎是什么", "0:41", "已开放", on_jump=open_task_lines("T_Script", True)),
    make_child("第 2 课：编辑器与 IntelliSense", "0:42", "完成第 1 课后解锁。", visible_cond="Game.NM_Script.AsInteger >= 25", visible_static=False),
    make_child("第 3 课：多端运行与富卡片", "0:43", "完成第 2 课后解锁。", visible_cond="Game.NM_Script.AsInteger >= 50", visible_static=False),
    make_child("第 4 课：MCP 与专家系统", "0:44", "完成第 3 课后解锁。", visible_cond="Game.NM_Script.AsInteger >= 75", visible_static=False),
    make_child("新特性体验：媒体气泡全屏（可缩放）", "0:45", "脚本发布带全屏开关的图片/视频气泡，点击进入全屏并缩放、拖动。"),
    make_child("把脚本知识用到项目里：去项目星系", "0:20"),
    make_child("返回导览主厅", "0:1"),
], extra_inhere=open_task_lines("T_Script", True))

add_node(41, "第 1 课：脚本引擎是什么", [
    ("n", "zContextEngine-LF 的每个节点、按钮和数值都能挂 PascalScript。页面是数据，行为是脚本。"),
    ("card", "节点就是页面，脚本就是行为", "Loaded 初始化、InHere 进入页面、RefreshText 刷新正文、OutHere 离开页面；节点脚本与子节点脚本分工明确。", "img/context_editor.png"),
    ("card", "状态引擎：数值、任务、条件选项", "NM_ 前缀是数值，T_ 前缀是任务；OpenNumber 把数值显示在状态区，任务 Open/Finish 控制任务页只显示已启动项。", "img/context_web.png"),
    ("card", "同一个工程，多端还原", "编辑器、桌面运行端、手机 Web、CLI 与 MCP 共用同一份 v2 工程数据，不需要维护两套内容。", "img/context_desktop.png"),
    ("n", "本导览的探索进度、画像匹配度、课程进度都是这样算出来的。"),
], [
    make_child("下一课：编辑器与 IntelliSense", "0:42", "进入后课程进度到 50。"),
    make_child("返回脚本引擎中心", "0:40"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_editor.png"], extra_inhere="  if Game.NM_Script.AsInteger < 25 then\n    Game.NM_Script.AsInteger := 25;")

add_node(42, "第 2 课：编辑器与 IntelliSense", [
    ("n", "zContextEngine-LF 自带可视化编辑器：左边配属性，右边写脚本，中间实时校验。"),
    ("card", "可视化属性 + 代码编辑", "节点标题、正文、数值呈现方式、附加图片/视频列表、富卡片样式逐行配置；图片和视频改为添加/删除条目，不再让用户手输路径。", "img/context_script.png"),
    ("card", "补全与签名提示", "输入点号出现成员列表，输入左括号出现函数签名；已修复二次点号补全报错与括号签名卡死，并通过 1279/1279 语法压力测试。", "img/context_editor.png"),
    ("card", "真实测试优先", "编辑器、桌面、Web 三端都要真机键鼠验证：能编译不等于能用，逐窗截图目检是硬门禁。", ""),
    ("n", "下一课看同一工程如何同时跑到桌面与手机 Web。"),
], [
    make_child("下一课：多端运行与富卡片", "0:43", "进入后课程进度到 75。"),
    make_child("返回脚本引擎中心", "0:40"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_script.png"], extra_inhere="  if Game.NM_Script.AsInteger < 50 then\n    Game.NM_Script.AsInteger := 50;")

add_node(43, "第 3 课：多端运行与富卡片", [
    ("n", "同一份工程数据，在桌面端与手机 Web 上有两种界面结构：桌面竖长平板，手机竖长卡片流。"),
    ("card", "桌面端：竖长平板布局", "窗口按平板竖屏比例排版，主信息流与任务页在旁边切换；适合桌面常驻与演示。", "img/context_desktop.png"),
    ("card", "手机 Web：竖长卡片流", "主信息流滚动卡片；视频卡片与图片卡片保持间距，文字卡片按内容自动高度；任务页只显示已启动任务。", "img/context_web.png"),
    ("card", "富卡片规则", "正文逐行配样式：highlight 行 + 下一行 muted 会合成“左图右文 / 上高亮下低亮”卡片；单独 highlight 或带图标行生成单行卡片。", ""),
    ("n", "这套导览里每个项目卡、每节课要点都用了 highlight + muted 的组合。"),
], [
    make_child("下一课：MCP 与专家系统", "0:44", "进入后课程进度到 100。"),
    make_child("返回脚本引擎中心", "0:40"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_desktop.png", "img/context_web.png"], extra_inhere="  if Game.NM_Script.AsInteger < 75 then\n    Game.NM_Script.AsInteger := 75;")

add_node(44, "第 4 课：MCP 与专家系统", [
    ("n", "最后一课：把节点、数值、条件按钮与脚本组合起来，就能做一个可运行的专家系统。"),
    ("card", "zContextEngine 不只是游戏", "同一套对话结构可以做引导、教学、诊断、产品导览与专家问答；本导览就是完整示例。", "img/context_web.png"),
    ("card", "条件按钮与前后逻辑", "用 OnVisible 按数值决定选项是否出现；用 jump 串成主厅 → 路径 → 子题 → 结论，并保留返回入口。", "img/context_editor.png"),
    ("card", "脚本继续扩展", "需要外部数据时，用 PascalScript 调运行端 API，或通过 MCP 接入 Z-AgentHub、Z-MCP Hub 与其他 Z 系工具。", "img/mcphub.png"),
    ("n", "课程完成！状态区「学习.脚本引擎」到 100，任务「读懂脚本引擎」已完成。"),
], [
    make_child("去项目星系实战", "0:20", "用刚学的视角看真实项目。"),
    make_child("去 FAQ 常见问答", "0:50"),
    make_child("返回脚本引擎中心", "0:40"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_web.png"], extra_inhere="  if Game.NM_Script.AsInteger < 100 then\n    Game.NM_Script.AsInteger := 100;")

add_node(45, "新特性体验 · 媒体气泡全屏", [
    ("n", "本页演示新的气泡媒体开关：消息发布方在 PostBubbleMedia 里附带 Fullscreen=True，运行端据此把图片/视频气泡变成可全屏查看的媒体。"),
    ("card", "图片气泡 · 全屏后放大缩小", "点击截图气泡直接进入全屏；桌面端支持鼠标滚轮、按钮、双击与拖动，Web 端支持双指捏合、滚轮、按钮和拖动。", "img/context_desktop.png"),
    ("card", "视频气泡 · 全屏播放与缩放", "点击视频气泡进入全屏播放，同样可以放大缩小与拖动；Web 端与桌面端行为一致。", "img/context_web.png"),
    ("n", "下方信息流里会自动出现两条演示气泡：一条图片、一条视频，点击即可体验。"),
], [
    make_child("返回脚本引擎中心", "0:40"),
    make_child("继续：MCP 与专家系统", "0:44"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_desktop.png"], extra_inhere="  if (Game.NM_MediaDemo.AsInteger < 1) then\n  begin\n    Game.NM_MediaDemo.AsInteger := 1;\n    Game.InterfaceEngine.PostBubbleMedia('新特性演示 · 点击这张截图进入全屏：支持滚轮/双指放大缩小、拖动平移、双击还原或适应屏幕。', 'img/context_desktop.png', False, True);\n    Game.InterfaceEngine.PostBubbleMedia('新特性演示 · 点击这个视频气泡全屏播放：同样支持放大、缩小与拖动，空格可播放/暂停。', 'video/media_demo.mp4', True, True);\n  end;")

# FAQ hub 50 and page 59, answers 51-58
add_node(50, "FAQ 专家问答（1/2）", [
    ("n", "这里把最常被问到的 8 个问题做成可跳转节点。每阅读一个问答，已读问答 +1；累计 3 个自动完成任务「查看 3 个专家问答」。"),
    ("card", "本页：入门与概念", "Z 系是什么、不会 Pascal 能不能用、工具怎么协作、支持哪些平台。", "img/hero.jpg"),
    ("card", "下一页：离线、参与与专家系统", "数据与模型能否离线、如何反馈、zContextEngine 与聊天框的区别、为什么适合专家系统。", "img/context_web.png"),
    ("n", "状态区「探索.已读问答」显示你已读数量。"),
], [
    make_child("Z 系是什么？谁在做？", "0:51", "范围、项目分布与快速了解路径。", on_jump=open_task_lines("T_Faq", True) + "\n  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("我不会 Pascal，也能用 Z 系吗？", "0:52", "成品 GUI、脚本模板与可选 LLM。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("Z 系工具之间怎么协作？", "0:53", "ZToolBox、MCP、LingoFuse 与内容流程。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("支持哪些平台？", "0:54", "Windows 桌面主力 + 跨平台底座 + 双运行端。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("下一页：离线、参与与专家系统 →", "0:59", "另外四个常见问题。"),
    make_child("返回导览主厅", "0:1"),
], extra_inhere=open_task_lines("T_Faq", True))

add_node(59, "FAQ 专家问答（2/2）", [
    ("n", "继续看进阶问题：离线能力、如何参与、对话引擎定位与专家系统。"),
    ("card", "已经读过几个了？", "已读问答数量显示在状态区；达到 3 个自动完成任务。", "img/search.png"),
    ("n", "选择任意问题进入答案，答案页可继续返回本页或回到 FAQ 中心。"),
], [
    make_child("数据和模型能离线吗？", "0:55", "本地优先、本地模型与文件留在本机。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("如何参与开源、反馈问题？", "0:56", "zpascal.net、GitHub/Gitee 与反馈要点。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("zContextEngine 和普通聊天框有什么区别？", "0:57", "可运行对话应用、状态可见、双端一致。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("为什么它适合做专家系统？", "0:58", "知识节点、画像数值与脚本扩展。", on_jump="  Game.NM_Faq.AsInteger := Game.NM_Faq.AsInteger + 1;"),
    make_child("返回 FAQ 中心", "0:50"),
    make_child("返回导览主厅", "0:1"),
])

for qid, (qtitle, icon, cards) in FAQ.items():
    spec = [("n", f"问：{qtitle}")]
    for title, desc, ic in cards:
        spec.append(("card", title, desc, ic))
    spec.append(("n", "还有别的问题？回到 FAQ 中心继续看，或到「关于 Z 系」看开源入口。"))
    add_node(qid, f"FAQ · {qtitle}", spec, [
        make_child("返回 FAQ 中心", "0:50"),
        make_child("关于 Z 系与开源入口", "0:70"),
        make_child("返回导览主厅", "0:1"),
    ], images=[icon] if icon else None)

# Galleries 60-62
add_node(60, "截图墙 · 对话系统", [
    ("n", "第一组真实截图：zContextEngine-LF 的 Web 运行端、桌面运行端与脚本编辑器。"),
    ("card", "手机 Web 运行端：临安客栈", "竖长卡片流、富卡片、状态区与底部操作按钮；任务页只显示已启动任务。", "img/context_web.png"),
    ("card", "桌面运行端：竖长平板布局", "桌面端专用平板比例布局，适合大屏与常驻演示。", "img/context_desktop.png"),
    ("card", "编辑器：脚本与补全", "节点属性、脚本编辑、补全列表与签名提示在同一工作台内完成。", "img/context_editor.png"),
    ("card", "编辑器：签名提示与语法检查", "输入括号触发函数签名；修复后不再卡死，并通过语法压力测试。", "img/context_script.png"),
    ("n", "截图均为各工具真实运行界面；本组已自动完成任务「逛一逛真实截图墙」。"),
], [
    make_child("下一组：工具与编辑器截图", "0:61"),
    make_child("再去：媒体与视觉截图", "0:62"),
    make_child("去项目星系", "0:20"),
    make_child("返回导览主厅", "0:1"),
], images=["img/context_web.png", "img/context_desktop.png", "img/context_editor.png", "img/context_script.png"], extra_inhere="  Game.NM_Gallery.AsInteger := 1;")

add_node(61, "截图墙 · 工具与编辑器", [
    ("n", "第二组：Z 系日常工具与编辑器的真实运行界面。"),
    ("card", "Z-Studio：桌面体验入口", "把项目、社区与工具体验装进桌面；主视觉见第二张截图。", "img/zstudio.png"),
    ("card", "Z-Snap：截图与录制 HUD", "录屏/截图时的悬浮提示，支持 GIF 与视频录制。", "img/snap.png"),
    ("card", "Z-PicEditor：宿主弹出编辑并返回", "由宿主按钮打开专业编辑器，完成后把结果回传调用方。", "img/picedit.png"),
    ("card", "PascalScript Studio / Z-TextStudio", "脚本 IDE 与 123 种语言高亮编辑器；明暗主题与内联改码。", "img/psstudio.png"),
    ("card", "Z-UpdateCenter：统一更新入口", "已装工具登记与更新检查。", "img/updatecenter.png"),
], [
    make_child("上一组：对话系统截图", "0:60"),
    make_child("下一组：媒体与视觉截图", "0:62"),
    make_child("去项目星系", "0:20"),
    make_child("返回导览主厅", "0:1"),
], images=["img/zstudio.png", "img/hero.jpg", "img/snap.png", "img/picedit.png", "img/psstudio.png"], extra_inhere="  Game.NM_Gallery.AsInteger := 1;")

add_node(62, "截图墙 · 媒体与视觉", [
    ("n", "第三组：图像生成语言、图标、字体、视频服务与智能体中枢。"),
    ("card", "Z.ImLang：图表语言输出", "用描述语言生成结构图、流程图与统计图，示例为堆叠图。", "img/imlang.png"),
    ("card", "Z-IconStudio：AI 分类工作台", "纯算法快速分类 + 本地 LLM 精细分类兜底。", "img/iconstudio.png"),
    ("card", "Z-FontStudio：构建完成的字体", "中文简繁 / 纯英文 / 全部字符集与 Emoji 开关。", "img/fontstudio.png"),
    ("card", "Z-Shotcut-LF：编辑并导回宿主", "时间线编辑后自动导出并把视频/GIF 返回调用方。", "img/shotcut.png"),
    ("card", "Z-AgentHub / Z-MCP Hub：中枢与监控", "智能体运行时与 MCP 运行大屏。", "img/agenthub.png"),
], [
    make_child("上一组：工具与编辑器截图", "0:61"),
    make_child("回第一组：对话系统截图", "0:60"),
    make_child("去项目星系", "0:20"),
    make_child("返回导览主厅", "0:1"),
], images=["img/imlang.png", "img/iconstudio.png", "img/fontstudio.png", "img/shotcut.png", "img/agenthub.png", "img/mcphub.png"], extra_inhere="  Game.NM_Gallery.AsInteger := 1;")

# About 70 & Finish 71
add_node(70, "关于 Z 系与开源入口", [
    ("n", "Z 系是一套长期演进的开源工程群：从渲染与字体底座，到成品桌面工具、脚本 IDE、智能体运行时和对话引擎。"),
    ("card", "在哪里看全部项目？", "网站 zpascal.net 收录项目目录、真实截图、版本与仓库链接；源码主要托管在 GitHub 与 Gitee。", "img/hero.jpg"),
    ("card", "许可证与使用边界", "不同项目采用各自的开源许可证（如 MIT、GPL-3.0-or-later），使用与再分发前请查看对应仓库的 LICENSE。", ""),
    ("card", "本导览本身也是一个 Z 系示例", "它由 zContextEngine-LF 驱动：节点跳转、状态数值、任务页、富卡片与真实截图都在同一套引擎里完成。", "img/context_web.png"),
    ("n", "当状态区「探索进度」达到 90% 后进入终章，会自动颁发导览徽章并完成任务「领取 Z 系导览徽章」。"),
], [
    make_child("进入终章：领取导览徽章", "0:71", "探索进度 ≥ 90% 时自动颁发徽章。", on_jump=open_task_lines("T_Finish", True)),
    make_child("回 FAQ 常见问答", "0:50"),
    make_child("去项目星系", "0:20"),
    make_child("看真实截图墙", "0:60"),
    make_child("返回导览主厅", "0:1"),
], images=["img/hero.jpg"], extra_inhere=open_task_lines("T_Finish", False))

add_node(71, "终章：Z 系导览徽章", [
    ("n", "欢迎来到终章。当「探索进度」达到 90% 时，本页会自动为你颁发 Z 系导览徽章，并完成任务「领取 Z 系导览徽章」。"),
    ("card", "徽章等级", "探索进度 ≥ 30% 为探索者，≥ 60% 为向导，≥ 90% 为导览大师；徽章等级显示在状态区「成就.导览徽章等级」。", "img/hero.jpg"),
    ("card", "你还可以继续探索", "回到项目星系深入单个项目，或去 FAQ 看更多问答；所有状态与已读记录会保留。", "img/context_web.png"),
    ("card", "如果进度还不够 90%", "从下方入口回到画像、脚本课、项目或 FAQ 补齐；探索进度会在状态区实时更新。", "img/context_editor.png"),
    ("n", "感谢你把整个 Z 系专家导览走完。去 zpascal.net 看看完整项目目录吧。"),
], [
    make_child("去做画像测试", "0:10"),
    make_child("去脚本引擎中心", "0:40"),
    make_child("去项目星系", "0:20"),
    make_child("去 FAQ", "0:50"),
    make_child("去截图墙", "0:60"),
    make_child("返回导览主厅", "0:1"),
], images=["img/hero.jpg"], extra_inhere="  if (Game.NM_Progress.AsInteger >= 90) and (not Game.T_Finish.IsFinished) then\n  begin\n    if not Game.T_Finish.IsOpened then\n      Game.T_Finish.Open;\n    Game.T_Finish.Finish;\n    Game.InterfaceEngine.PostTextInfo('恭喜！探索进度达到 90%，已领取 Z 系导览徽章：导览大师。');\n  end;")

# ---------- assemble ----------
number_defs = [
    ("NM_Progress", "导览.探索进度", "综合画像、入门、脚本课、项目、FAQ 与截图墙的探索进度，达到 90% 可在终章领取徽章。", "progress", 0, 100),
    ("NM_Tools", "匹配.工具应用", "画像测试累加的工具应用方向匹配度；≥ 50 会在结果页推荐工具与应用星区。", "progress", 0, 100),
    ("NM_Vision", "匹配.图形媒体", "画像测试累加的图形媒体方向匹配度；≥ 50 会在结果页推荐图形与媒体星区。", "progress", 0, 100),
    ("NM_Agents", "匹配.智能体 AI", "画像测试累加的智能体 AI 方向匹配度；≥ 50 会在结果页推荐智能体与 AI 星区。", "progress", 0, 100),
    ("NM_Code", "匹配.脚本工程", "画像测试累加的脚本工程方向匹配度；≥ 50 会在结果页推荐脚本与工程星区。", "progress", 0, 100),
    ("NM_Script", "学习.脚本引擎", "脚本引擎中心四节微课的学习进度，每完成一节 +25。", "progress", 0, 100),
    ("NM_Viewed", "探索.已读项目", "首次进入不同项目详情页时累加，累计 3 个完成项目任务。", "value", None, None),
    ("NM_Faq", "探索.已读问答", "阅读 FAQ 问答的数量，累计 3 个完成问答任务。", "value", None, None),
    ("NM_Tour", "导览.入门进度", "「60 秒看懂 Z 系」四页入门进度，完成自动完成入门任务。", "progress", 0, 100),
    ("NM_Quiz", "画像.画像完整度", "画像测试三道题是否完成，完成后为 100。", "progress", 0, 100),
    ("NM_MediaDemo", "导览.媒体气泡体验", "是否已在脚本引擎中心打开过「媒体气泡全屏」新特性演示。", "value", None, None),
    ("NM_Gallery", "探索.截图墙", "是否看过任意一组真实截图墙。", "value", None, None),
    ("NM_Badge", "成就.导览徽章等级", "0 未获得，1 探索者，2 向导，3 导览大师。", "value", None, None),
    ("NM_Profile", "画像.身份代码", "1 独立开发者，2 产品/创业者，3 设计师/创作者，4 技术爱好者。", "value", None, None),
    ("NM_Track", "画像.兴趣方向", "1 工具应用，2 图形媒体，3 智能体 AI，4 脚本工程。", "value", None, None),
]
for i in range(30, 40):
    number_defs.append((f"NM_Seen{i}", f"内部.已读项目{i}", f"项目详情节点 {i} 的首次阅读标记。", "value", None, None))

numbers = []
for name, desc, detail, mode, rmin, rmax in number_defs:
    item = {"name": name, "symbolName": name, "description": desc, "detailDescription": detail, "origin": 0, "current": 0}
    if mode != "value":
        item["displayMode"] = mode; item["rangeMin"] = rmin; item["rangeMax"] = rmax
    numbers.append(item)

task_defs = [
    ("T_Start", "开始探索 Z 系", "完成「60 秒看懂 Z 系」四页入门，或完成画像测试。"),
    ("T_Quiz", "完成 Z 系画像测试", "回答三道选择题，得到你的 Z 系方向匹配度与推荐。"),
    ("T_Script", "读懂脚本引擎", "完成脚本引擎中心的四节微课。"),
    ("T_Projects", "浏览 3 个 Z 系项目", "首次进入任意 3 个项目详情页。"),
    ("T_Faq", "查看 3 个专家问答", "在 FAQ 中心阅读任意 3 个问答。"),
    ("T_Gallery", "逛一逛真实截图墙", "查看任意一组真实运行截图。"),
    ("T_Finish", "领取 Z 系导览徽章", "探索进度达到 90% 后进入终章领取徽章。"),
]
task_children = []
for i, (name, text, desc) in enumerate(task_defs, 1):
    task_children.append({
        "class": "!Base", "id": i, "visible": True, "extracted": False, "silence": False,
        "name": name, "flag": "", "text": text, "description": [desc], "stateInformation": "",
        "stateOpened": False, "stateFinished": False, "log": [],
        "script": {"active": False, "style": "pascal", "code": []}, "children": []
    })
tasks = {
    "class": "!Base", "id": 0, "visible": True, "extracted": True, "silence": False,
    "name": "", "flag": "", "text": "", "description": [], "stateInformation": "",
    "stateOpened": False, "stateFinished": False, "log": [],
    "script": {"active": False, "style": "pascal", "code": []}, "children": task_children
}

root = {"id": 0, "class": "Root", "text": "Root", "entry": "0:1", "children": nodes}
project = {
    "schema": "zcontext-v2", "schemaVersion": 2,
    "meta": {
        "title": "Z 系专家导览",
        "stateFilePrefix": "z_system_guide",
        "author": "Z Context Engine",
        "web": "https://zpascal.net",
        "welcome": [
            "Z 系互动专家导览：用节点跳转、画像匹配、状态数值、任务页、脚本微课与真实截图，层层了解 Z 系开源工程群。",
            "入口包含 60 秒入门、三道题画像测试、四个项目星区、十张项目详情、四节脚本引擎微课、八个专家问答与三组截图墙。",
            "所有状态（探索进度、方向匹配度、课程进度、已读数量）都通过 PascalScript 实时更新，并在状态区显示。",
            "新增「媒体气泡全屏」体验：发布消息时附带全屏开关，图片与视频气泡点击后全屏展示，可放大缩小与拖动。"
        ]
    },
    "license": {"activated": False, "title": "", "text": []},
    "root": root, "tasks": tasks, "numbers": numbers,
    "resources": sorted(
        ["img/" + f for f in os.listdir(os.path.join(ROOT, "resources", "img")) if f.lower().endswith((".png", ".jpg", ".jpeg", ".webp"))]
        + ["video/" + f for f in os.listdir(os.path.join(ROOT, "resources", "video")) if f.lower().endswith((".mp4", ".mkv", ".webm"))]
    ),
    "scriptUnits": []
}
os.makedirs(ROOT, exist_ok=True)
with open(OUT, "w", encoding="utf-8") as f:
    json.dump(project, f, ensure_ascii=False, indent=1)
print("WROTE", OUT, os.path.getsize(OUT), "nodes", len(nodes), "children", child_seq - 1001)
