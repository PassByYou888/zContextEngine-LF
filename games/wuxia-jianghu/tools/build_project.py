# -*- coding: utf-8 -*-
"""Build project.json for the Wuxia Jianghu (武侠仿真) sample game.

本版把编辑器内置的 13 个互动模板（6 个固定规则战斗模板 + 7 个小游戏模板）
全部织入武侠剧情，同时保留多图 / 视频 / 背景音乐 / 动作音效 / 弹出式子菜单。
模板的固定规则与脚本来自 template_library_fragment.json（由编辑器内置模板库
zcontext_editor.gametemplates.pas 导出），这里只做剧情接入、资源与目标定制。
"""
import copy
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "project.json")
FRAGMENT = os.path.join(HERE, "template_library_fragment.json")

USES = "uses Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants;"


def code(text):
    return [ln.rstrip() for ln in text.strip("\n").splitlines()]


def script(text):
    return {"active": True, "style": "pascal", "code": [USES, ""] + code(text)}


with open(FRAGMENT, encoding="utf-8") as f:
    TPL = json.load(f)

TPL_BATTLE_NODES = {}
TPL_MG_NODES = {}
for _n in TPL["root"]["children"]:
    if _n.get("battle"):
        TPL_BATTLE_NODES[_n["battle"]] = _n
    elif _n.get("menu"):
        TPL_MG_NODES[_n["menu"]] = _n


def add_to_proc(lines, proc_sig, extra):
    """在模板脚本的指定过程末尾（独立成行的 end; 之前）追加剧情脚本行。"""
    if not extra:
        return lines
    out = []
    i = 0
    found = False
    while i < len(lines):
        out.append(lines[i])
        if lines[i].strip() == proc_sig:
            i += 1
            seen_begin = False
            while i < len(lines):
                if lines[i].strip() == "begin":
                    seen_begin = True
                if seen_begin and lines[i] == "end;":
                    for e in extra:
                        out.append(("  " + e) if e else "")
                    out.append(lines[i])
                    i += 1
                    break
                out.append(lines[i])
                i += 1
            found = True
            continue
        i += 1
    if not found:
        raise RuntimeError("procedure not found in template script: " + proc_sig)
    return out


STATS_OPEN = """\
  Game.InterfaceEngine.OpenNumber(Game.NM_HP, False);
  Game.InterfaceEngine.OpenNumber(Game.NM_MaxHP, False);
  Game.InterfaceEngine.OpenNumber(Game.NM_Qi, False);
  Game.InterfaceEngine.OpenNumber(Game.NM_Silver, False);
  Game.InterfaceEngine.OpenNumber(Game.NM_Herb, False);
  Game.InterfaceEngine.OpenNumber(Game.NM_Fame, False);"""

COMMON_HEAD = """\
var
  Node : TContextEngineInteractiveNode;

procedure Loaded;
begin
  Node := TContextEngineInteractiveNode(Instance.Data);
end;

procedure OutHere;
begin
end;
"""


def scene_full_code(inhere_body, extra_procs=""):
    procs = (extra_procs or "").strip()
    return f"""\
{USES}

var
  Node : TContextEngineInteractiveNode;

procedure Loaded;
begin
  Node := TContextEngineInteractiveNode(Instance.Data);
end;

procedure OutHere;
begin
end;

{procs}

procedure InHere;
begin
{STATS_OPEN}
{inhere_body.strip()}
  RefreshText;
end;

procedure RefreshText;
begin
end;

procedure Progress(deltaTime : Double);
begin
end;

begin
end.
"""


def sub_script(node_id, visibility, onjump, extra_var="", extra_procs=""):
    var_extra = ("\n" + extra_var) if extra_var else ""
    return f"""\
{USES}

var
  Node : TContextEngineInteractiveSubNode;{var_extra}

procedure Loaded;
begin
  Node := TContextEngineInteractiveSubNode(Instance.Data);
end;

procedure OnVisible;
begin
  Node.Visible := {visibility};
end;

procedure OnJump;
begin
{onjump.strip()}
end;

procedure OnDestroy;
begin
end;

procedure Progress(deltaTime : Double);
begin
end;

begin
end."""


def interactive_node(node_id, text, origin_text, subs, images=None, videos=None,
                     bgm="", menu="", extra_script_procs="", inhere_body="",
                     sound=""):
    n = {
        "id": node_id,
        "class": "Interactive",
        "text": text,
        "visibledTitle": True,
        "originText": origin_text,
        "printTriggerInfo": False,
        "activeOriginTextIndex": -1,
        "originTextTable": [],
        "script": {"active": True, "style": "pascal",
                   "code": code(scene_full_code(inhere_body, extra_script_procs))},
        "children": subs,
    }
    if images:
        n["images"] = images
    if videos:
        n["videos"] = videos
    if bgm:
        n["bgm"] = bgm
    if sound:
        n["sound"] = sound
    if menu:
        n["menu"] = menu
    return n


def sub_node(node_id, text, detail, visibility, onjump, jump="0:1", battle=""):
    n = {
        "id": node_id,
        "class": "InteractiveSub",
        "text": text,
        "expanded": False,
        "usesPopupJump": False,
        "jump": jump,
        "visible": False,
        "detail": detail,
        "usedPlanJump": False,
        "planJumpTable": [],
        "activePlanIndex": -1,
        "noVisibleTimeCanShowEffect": False,
        "linkTaskProgress": -1,
        "script": {"active": True, "style": "pascal",
                   "code": code(sub_script(node_id, visibility, onjump))},
        "children": [],
    }
    if battle:
        n["battle"] = battle
    return n


def battle_scene(tpl_index, new_id, title, origin_text, images, videos, bgm, sound,
                 win_extra=None, lose_extra=None, flee_extra=None, inhere_extra=None,
                 extra_subs=None):
    """复制模板库的战斗场景，并接入武侠剧情的旗标 / 奖励 / 返回选项。"""
    n = copy.deepcopy(TPL["root"]["children"][tpl_index])
    n["id"] = new_id
    n["text"] = title
    n["originText"] = origin_text
    n["printTriggerInfo"] = False
    n["visibledTitle"] = True
    n["activeOriginTextIndex"] = -1
    for k in ("images", "videos", "bgm", "sound"):
        n.pop(k, None)
    if images:
        n["images"] = images
    if videos:
        n["videos"] = videos
    if bgm:
        n["bgm"] = bgm
    if sound:
        n["sound"] = sound
    c = n["script"]["code"]
    c = add_to_proc(c, "procedure OnBattleWin(UserData : Variant);", win_extra or [])
    c = add_to_proc(c, "procedure OnBattleLose(UserData : Variant);", lose_extra or [])
    c = add_to_proc(c, "procedure OnBattleFlee(UserData : Variant);", flee_extra or [])
    c = add_to_proc(c, "procedure InHere;", inhere_extra or [])
    n["script"]["code"] = c
    children = n.get("children", [])
    if children:
        children[0]["id"] = new_id * 100 + 1
        children[0]["jump"] = f"0:{new_id}"
    for k, (text, detail, vis, jump) in enumerate(extra_subs or []):
        children.append(sub_node(new_id * 100 + 2 + k, text, detail, vis, "", jump))
    n["children"] = children
    return n


def minigame_scene(menu_id, new_id, title, origin_text, menu_title, menu_subtitle,
                   images, bgm, sound, back_text, back_detail, back_jump,
                   extra_subs=None):
    """复制模板库的小游戏章节，替换章节名 / 剧情文案 / 媒体，并追加返回入口。"""
    n = copy.deepcopy(TPL_MG_NODES[menu_id])
    n["id"] = new_id
    n["text"] = title
    n["originText"] = origin_text
    n["printTriggerInfo"] = False
    n["visibledTitle"] = True
    n["activeOriginTextIndex"] = -1
    for k in ("images", "videos", "bgm", "sound"):
        n.pop(k, None)
    if images:
        n["images"] = images
    if bgm:
        n["bgm"] = bgm
    if sound:
        n["sound"] = sound
    children = n.get("children", [])
    if children:
        children[0]["id"] = new_id * 100 + 1
        children[0]["jump"] = f"0:{new_id}"
    children.append(sub_node(new_id * 100 + 2, back_text, back_detail, "True", "", back_jump))
    for k, (text, detail, vis, jump) in enumerate(extra_subs or []):
        children.append(sub_node(new_id * 100 + 3 + k, text, detail, vis, "", jump))
    n["children"] = children
    return n


# ---------------------------------------------------------------- scenes ----

inn_script_procs = """
procedure OnMenuAskBandit(UserData : Variant);
begin
  if Game.NM_RumorBandit.AsInteger = 0 then
  begin
    if Game.NM_Silver.AsInteger >= 1 then
      Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger - 1;
    Game.NM_RumorBandit.AsInteger := 1;
    Game.InterfaceEngine.PlaySound('coin');
    Game.InterfaceEngine.PostTextInfo('店小二压低声音：“山道上来了一伙小贼，专劫单身过客。前头还有伏兵，少侠若要出城，可得留神。”');
    if (not Game.T_Wander.IsFinished) then
    begin
      if not Game.T_Wander.IsOpened then
        Game.T_Wander.Open;
      Game.T_Wander.Finish;
    end;
    if (not Game.T_Bandit.IsOpened) and (not Game.T_Bandit.IsFinished) then
      Game.T_Bandit.Open;
    if not Game.T_Bandit.IsFinished then
      Game.InterfaceEngine.SetCurrentTask(Game.T_Bandit);
  end
  else
    Game.InterfaceEngine.PostTextInfo('店小二笑着说：“山道小贼的事，您不是已经打听过了嘛。后院擂台、酒令、算账、点灯都能玩，随意挑。”');
  Game.InterfaceEngine.OpenMenu('menu_inn');
end;

procedure OnMenuAskWell(UserData : Variant);
begin
  if Game.NM_RumorWell.AsInteger = 0 then
  begin
    Game.NM_RumorWell.AsInteger := 1;
    Game.InterfaceEngine.PostTextInfo('邻桌的老镖师插话：“黑风寨后头有个古井村，村口那口老井，夜里常泛幽光。村里还有灯谜、棋局和菜地小游戏可消遣。”');
  end
  else
    Game.InterfaceEngine.PostTextInfo('老镖师抿了口酒：“古井的事我知道的都说了，少侠亲自去看看吧。”');
  Game.InterfaceEngine.OpenMenu('menu_inn');
end;

procedure OnMenuBuyHerb(UserData : Variant);
begin
  if Game.NM_Silver.AsInteger >= 4 then
  begin
    Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger - 4;
    Game.NM_Herb.AsInteger := Game.NM_Herb.AsInteger + 1;
    Game.InterfaceEngine.PlaySound('coin');
    Game.InterfaceEngine.PostTextInfo('你花了 4 两银子买了一包金疮药，小心收进怀里。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('掌柜摇了摇头：“一包金疮药要 4 两银子，少侠银两不够。”');
  Game.InterfaceEngine.OpenMenu('menu_inn');
end;

procedure OnMenuDrink(UserData : Variant);
begin
  if Game.NM_Drunk.AsInteger = 0 then
  begin
    Game.NM_Drunk.AsInteger := 1;
    Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
    Game.NM_Qi.AsInteger := 60;
    Game.InterfaceEngine.PostTextInfo('一碗壮行酒下肚，暖意直冲丹田。你的气血与内力都恢复了。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('酒碗已经见底，掌柜笑着又给你添了碗热茶。');
  Game.InterfaceEngine.OpenMenu('menu_inn');
end;
"""

scene_inn = interactive_node(
    1, "临安客栈",
    ["临安城外，暮色四合。", "「悦来客栈」的灯笼在风里摇晃，大堂里飘着酒香与柴火气。",
     "江湖传闻，近来山道上不太平；后院擂台、柜台账本和酒令猜拳，也都等着你露一手。"],
    [
        sub_node(101, "向店小二打听消息", "弹出子菜单：打听山贼 / 古井传闻 / 买金疮药 / 壮行酒。",
                 "True", "Game.InterfaceEngine.OpenMenu('menu_inn');", "0:1"),
        sub_node(102, "去后院擂台切磋 · 回合对决（模板）", "战斗模板「擂台切磋 · 刀客对练」：15 回合上限，双方攻防接近，可撤退。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你挽起袖口，走向后院擂台。');", "0:8"),
        sub_node(103, "客栈酒令 · 石头剪刀布（小游戏模板）", "三局两胜，对手按固定顺序出拳；点按钮出石头 / 剪刀 / 布。",
                 "True", "Game.InterfaceEngine.PostTextInfo('店小二端来一壶酒，笑着摆出猜拳的手势。');", "0:20"),
        sub_node(104, "帮掌柜算账 · 数字心算（小游戏模板）", "4 道加减乘法题，从数字按钮里选出正确答案，答对计分。",
                 "True", "Game.InterfaceEngine.PostTextInfo('掌柜把算盘往你面前一推：“少侠帮我核核这几笔账。”');", "0:15"),
        sub_node(105, "迎客点灯 · 点数字（小游戏模板）", "按提示点击对应数字按钮，共 5 轮，答对越多越好。",
                 "True", "Game.InterfaceEngine.PostTextInfo('天色渐暗，你帮店小二把廊下的灯笼一一点亮。');", "0:14"),
        sub_node(106, "离开客栈，前往江湖山道", "踏上临安城外的山道，开始闯荡江湖。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你背起长剑，推门走入暮色。');", "0:2"),
    ],
    images=["img/inn.png"], bgm="audio/theme.wav", sound="coin",
    extra_script_procs=inn_script_procs,
    inhere_body="""\
  if (not Game.T_Wander.IsOpened) and (not Game.T_Wander.IsFinished) then
  begin
    Game.T_Wander.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Wander);
  end;"""
)

scene_road = interactive_node(
    2, "江湖山道",
    ["官道渐渐窄成山道，两侧老松在风里低语。", "前方树影一晃，跳出一个蒙面小贼，横刀拦路。",
     "山道拐弯处草丛窸窣，似乎还藏着伏兵；山道尽头，隐约能看见黑风寨的灯火。"],
    [
        sub_node(201, "迎战拦路小贼 · 回合对决（模板）", "战斗模板「初出茅庐 · 拦路小贼」：20 回合上限，可撤退；出剑 / 绝招 / 守势 / 调息。",
                 "Game.NM_BanditBeaten.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('你按住剑柄，踏前一步。');", "0:9"),
        sub_node(202, "清剿山贼伏兵 · 快速推演（模板）", "战斗模板「山贼伏击 · 快速推演」：自动推演整场战斗，选择稳健 / 强攻 / 搏命。",
                 "(Game.NM_BanditBeaten.AsInteger = 1) and (Game.NM_AmbushBeaten.AsInteger = 0)",
                 "Game.InterfaceEngine.PostTextInfo('草丛猛地晃动，数名山贼从林中扑出！');", "0:10"),
        sub_node(203, "沿山道深入山寨", "小贼与伏兵都已除，向黑风寨方向进发。",
                 "Game.NM_AmbushBeaten.AsInteger = 1",
                 "Game.InterfaceEngine.PostTextInfo('你穿过山道，向山寨方向走去。');", "0:3"),
        sub_node(204, "返回临安客栈", "回客栈休整、补给或体验客栈百艺。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你转身沿来路返回临安客栈。');", "0:1"),
    ],
    images=["img/road.png"], videos=["video/road_intro.mp4"], bgm="audio/road.wav", sound="sword",
    inhere_body="""\
  if (Game.NM_AmbushBeaten.AsInteger = 0) and (not Game.T_Bandit.IsFinished) then
  begin
    if not Game.T_Bandit.IsOpened then
      Game.T_Bandit.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Bandit);
  end;"""
)

scene_stronghold = interactive_node(
    3, "黑风寨入口",
    ["黑风寨依山而建，木栅上挂着两盏摇曳的火盆。", "寨门后转出一个黑衣高手，腰间长刀半寸出鞘，目光冷得像铁。",
     "寨门旁还挂着一把九位数字的暗锁，像是山寨用来考校来客的机关。"],
    [
        sub_node(301, "挑战黑风高手 · 见招拆招（模板）", "战斗模板「见招拆招 · 黑风高手」：观察意图，用破招 / 格挡 / 抢攻 / 养气克制。",
                 "Game.NM_ChiefBeaten.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('你拔剑出鞘，直指黑衣高手。');", "0:11"),
        sub_node(302, "破解寨门暗号 · 猜数字（小游戏模板）", "寨门暗锁是 1~10 的数字，你有 3 次机会，每次会提示大了还是小了。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你凑近寨门暗锁，拨盘上刻着 1 到 10 的数字。');", "0:16"),
        sub_node(303, "杀入聚义厅 · 挑战守关首领", "黑衣高手已败，守关首领就在聚义厅等着你。",
                 "Game.NM_ChiefBeaten.AsInteger = 1",
                 "Game.InterfaceEngine.PostTextInfo('你推开寨门，大步走向聚义厅。');", "0:4"),
        sub_node(304, "返回江湖山道", "回山道或临安客栈补给。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你退回山道。');", "0:2"),
    ],
    images=["img/stronghold.png"], videos=["video/gate.mp4"], bgm="audio/road.wav", sound="guard",
    inhere_body="""\
  if (Game.NM_ChiefBeaten.AsInteger = 0) and (not Game.T_Chief.IsFinished) then
  begin
    if not Game.T_Chief.IsOpened then
      Game.T_Chief.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Chief);
  end;"""
)

scene_hall = interactive_node(
    4, "黑风寨聚义厅",
    ["聚义厅里火把通明，虎皮交椅空着，阶下立着一位披重甲的守关首领。", "他把鬼头刀往地上一顿，青石砖裂开一道细纹。",
     "只要过了这一关，寨后小路便通向山下的古井村。"],
    [
        sub_node(401, "迎战守关首领 · 高压见招拆招（模板）", "战斗模板「守关首领 · 高压见招拆招」：25 回合上限，不可撤退；血厚攻高，适合章节 Boss 战。",
                 "Game.NM_BossBeaten.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('首领把鬼头刀横在身前：“想过此关，先问过我手里的刀！”');", "0:12"),
        sub_node(402, "从寨后小路前往古井村", "守关首领已败，山寨后的小路通往古井村。",
                 "Game.NM_BossBeaten.AsInteger = 1",
                 "Game.InterfaceEngine.PostTextInfo('你绕过虎皮交椅，沿寨后小路向山下走去。');", "0:5"),
        sub_node(403, "返回黑风寨入口", "回寨门方向，或去破解寨门暗号。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你退出聚义厅，回到寨门方向。');", "0:3"),
    ],
    images=["img/stronghold.png", "img/chief.png"], bgm="audio/road.wav", sound="guard",
    inhere_body="""\
  if (Game.NM_BossBeaten.AsInteger = 0) and (not Game.T_Boss.IsFinished) then
  begin
    if not Game.T_Boss.IsOpened then
      Game.T_Boss.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Boss);
  end;"""
)

well_procs = """
procedure OnWellLook(UserData : Variant);
begin
  if Game.NM_WellInspected.AsInteger = 0 then
  begin
    Game.NM_WellInspected.AsInteger := 1;
    Game.InterfaceEngine.PlaySound('well');
    Game.InterfaceEngine.PostTextInfo('你俯身望向井口，水面如镜，深处竟有一线幽光游动。');
    Game.InterfaceEngine.PostImage('古井幽光', 'img/well_glow.png', '井水深处仿佛有微光闪动，像是剑影。', False, 'well', '');
    if not Game.T_Well.IsOpened then
      Game.T_Well.Open;
    if not Game.T_Well.IsFinished then
      Game.T_Well.Finish;
  end
  else
    Game.InterfaceEngine.PostTextInfo('井水幽深，那线微光仍在井底轻轻晃动。');
  Game.InterfaceEngine.OpenMenu('menu_well');
end;

procedure OnWellStone(UserData : Variant);
begin
  Game.InterfaceEngine.PlaySound('well');
  Game.InterfaceEngine.PostTextInfo('你朝井里丢下一颗石子。过了好一会儿，才传来“咚”的一声回响。');
  Game.InterfaceEngine.OpenMenu('menu_well');
end;

procedure OnElderSword(UserData : Variant);
begin
  if Game.NM_ElderSword.AsInteger = 0 then
  begin
    Game.NM_ElderSword.AsInteger := 1;
    Game.NM_MaxHP.AsInteger := Game.NM_MaxHP.AsInteger + 10;
    Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
    Game.InterfaceEngine.PlaySound('heal');
    Game.InterfaceEngine.PostTextInfo('老者随手折下树枝，教你三式呼吸法。你的气血上限提高了 10 点。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('老者抚须笑道：“剑理不在多，而在专。少侠好生体会。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;

procedure OnElderBandit(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('老者叹气：“黑风寨那伙人原本也是苦哈哈的流民，被一个会使鬼头刀的恶徒裹挟了。前头还有位守关首领，少侠千万小心。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;

procedure OnElderTemple(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('老者指向山腰：“荒野破庙里住着个黑袍剑客，脾气古怪，剑法却极高。庙墙上的壁画，据说是他师父留下的。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;
"""

scene_well = interactive_node(
    5, "古井村口",
    ["山寨后方竟藏着一座安静的村落，村口老井旁坐着一位须发皆白的老者。", "井绳在风里轻轻摆动，井口泛着若有若无的凉意。",
     "老槐树下有村童摆着棋局，菜地里田鼠乱窜，廊下还挂着一排灯谜签。"],
    [
        sub_node(501, "与井边老者攀谈", "打开老者子菜单：请教剑法 / 询问山寨 / 打听破庙。",
                 "True", "Game.InterfaceEngine.OpenMenu('menu_elder');", "0:5"),
        sub_node(502, "古井灯谜 · 猜谜（小游戏模板）", "3 则四选一灯谜，答完给得分与解析。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你走到廊下，摘下第一张灯谜签。');", "0:17"),
        sub_node(503, "老槐树对弈 · 井字棋（小游戏模板）", "3x3 对棋：你执 X 先手，AI 执 O；点格子编号落子。",
                 "True", "Game.InterfaceEngine.PostTextInfo('村童把棋子往你面前一推：“来一局！”');", "0:18"),
        sub_node(504, "帮村妇驱田鼠 · 打地鼠（小游戏模板）", "田鼠在 A/B/C 三个洞口轮流冒头，6 次机会，点中计分。",
                 "True", "Game.InterfaceEngine.PostTextInfo('村妇指着菜地：“这些田鼠太机灵了，少侠帮我打一打。”');", "0:19"),
        sub_node(505, "前往荒野破庙", "你已探过古井，循着老者所指方向前往破庙。",
                 "(Game.NM_BossBeaten.AsInteger = 1) and (Game.NM_WellInspected.AsInteger = 1)",
                 "Game.InterfaceEngine.PostTextInfo('你辞别老者，沿着山腰小径向破庙走去。');", "0:6"),
        sub_node(506, "返回黑风寨聚义厅", "回山寨方向。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你沿原路返回山寨。');", "0:4"),
    ],
    images=["img/well.png"], bgm="audio/village.wav", menu="menu_well", sound="well",
    extra_script_procs=well_procs,
    inhere_body="""\
  if (not Game.T_Well.IsOpened) and (not Game.T_Well.IsFinished) then
  begin
    Game.T_Well.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Well);
  end;"""
)

temple_procs = """
procedure OnMuralStudy(UserData : Variant);
begin
  if Game.NM_MuralCopied.AsInteger = 0 then
    Game.NM_MuralCopied.AsInteger := 1;
  Game.InterfaceEngine.PostTextInfo('你拂去壁画上的灰，画中剑客的身影竟与你在古井所见幽光暗暗相合。');
  Game.InterfaceEngine.PostImage('古庙壁画', 'img/mural_detail.png', '壁画上的人剑合一，似乎在演示某种身法。', False, 'mural', '');
  if Game.NM_SwordDueled.AsInteger = 1 then
  begin
    if not Game.T_Secret.IsOpened then
      Game.T_Secret.Open;
    if not Game.T_Secret.IsFinished then
      Game.T_Secret.Finish;
    Game.InterfaceEngine.PostTextInfo('壁画、古井与剑痕的线索终于串成一线，可以前往终章了。');
  end;
  Game.InterfaceEngine.OpenMenu('menu_temple');
end;

procedure OnMuralSword(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('你伸手虚按剑痕，指尖竟感到一丝刺骨寒意。这剑痕里藏着极快的出剑路数。');
  Game.InterfaceEngine.OpenMenu('menu_temple');
end;
"""

scene_temple = interactive_node(
    6, "荒野破庙",
    ["破庙的屋顶塌了一角，月光从缺口洒进来，照亮斑驳的神像与满墙壁画。", "庙柱旁倚着一个黑袍剑客，怀里抱着连鞘长剑，闭目养神。",
     "东侧墙壁上，有一幅被香火熏黑的剑客壁画；庙柱上剑痕纵横，像是被人以极快的剑势刻下。"],
    [
        sub_node(601, "向黑袍剑客讨教 · 生死决战（模板）", "战斗模板「生死决战 · 极难快速推演」：30 回合上限，不可撤退；选择稳健 / 强攻 / 搏命一次推演整场。",
                 "Game.NM_SwordDueled.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('黑袍剑客睁开眼，缓缓起身：“请。”');", "0:13"),
        sub_node(602, "调查壁画与剑痕", "打开破庙探索子菜单：调查壁画 / 观摩剑痕。",
                 "True", "Game.InterfaceEngine.OpenMenu('menu_temple');", "0:6"),
        sub_node(603, "离开破庙，前往终章", "剑客已败、壁画已参透，你转身离开破庙。",
                 "(Game.NM_SwordDueled.AsInteger = 1) and (Game.NM_MuralCopied.AsInteger = 1)",
                 "Game.InterfaceEngine.PostTextInfo('你最后看了一眼破庙，大步走入门外的晨光里。');", "0:7"),
        sub_node(604, "返回古井村口", "沿小径回到古井村。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你退出破庙，沿山径向古井村走去。');", "0:5"),
    ],
    images=["img/temple.png", "img/temple_mural.png"], videos=["video/sword_shadow.mp4"],
    bgm="audio/temple.wav", menu="menu_temple", sound="sword",
    extra_script_procs=temple_procs,
    inhere_body="""\
  if (not Game.T_Sword.IsOpened) and (not Game.T_Sword.IsFinished) then
    Game.T_Sword.Open;
  if (not Game.T_Secret.IsOpened) and (not Game.T_Secret.IsFinished) then
    Game.T_Secret.Open;
  if not Game.T_Secret.IsFinished then
    Game.InterfaceEngine.SetCurrentTask(Game.T_Secret)
  else if not Game.T_Sword.IsFinished then
    Game.InterfaceEngine.SetCurrentTask(Game.T_Sword);"""
)

finale_script = f"""\
{USES}

var
  Node : TContextEngineInteractiveNode;

procedure Loaded;
begin
  Node := TContextEngineInteractiveNode(Instance.Data);
end;

procedure RefreshText;
begin
  Node.OriginText.Clear;
  Node.OriginText.Add('终章 · 名动江湖');
  Node.OriginText.Add('你自临安客栈一路行来，战小贼、清伏兵、闯黑寨、探古井、问剑破庙。');
  Node.OriginText.Add('江湖声望：' + NMVarToStr(Game.NM_Fame.AsInteger) + '。');
  if Game.NM_SparBeaten.AsInteger = 1 then
    Node.OriginText.Add('客栈后院擂台：你与对练刀客切磋获胜。');
  if Game.NM_BanditBeaten.AsInteger = 1 then
    Node.OriginText.Add('山道截杀：你以回合对决击退拦路小贼。');
  if Game.NM_AmbushBeaten.AsInteger = 1 then
    Node.OriginText.Add('山贼伏击：你以快速推演打散伏兵。');
  if Game.NM_ChiefBeaten.AsInteger = 1 then
    Node.OriginText.Add('黑风寨门：你以见招拆招击败黑风高手。');
  if Game.NM_BossBeaten.AsInteger = 1 then
    Node.OriginText.Add('聚义厅：你以高压见招拆招击败守关首领。');
  if Game.NM_SwordDueled.AsInteger = 1 then
    Node.OriginText.Add('破庙问剑：你在生死决战中撑到了最后。');
  if Game.NM_MuralCopied.AsInteger = 1 then
    Node.OriginText.Add('古庙壁画上的剑意，已化作你剑下的清风。');
  Node.OriginText.Add('客栈点灯、掌柜算账、酒令猜拳、寨门暗号、古井灯谜、老槐对弈、菜地护粮——七个小游戏仍可随时回去再玩。');
  Node.OriginText.Add('山高水长，新的传说才刚刚开篇。');
end;

procedure InHere;
begin
{STATS_OPEN}
  Game.NM_End.AsInteger := 1;
  if not Game.T_End.IsOpened then
    Game.T_End.Open;
  if not Game.T_End.IsFinished then
    Game.T_End.Finish;
  Game.InterfaceEngine.SetCurrentTask(Game.T_End);
  RefreshText;
end;

procedure OutHere;
begin
end;

procedure Progress(deltaTime : Double);
begin
end;

begin
end.
"""

scene_finale = {
    "id": 7,
    "class": "Interactive",
    "text": "终章 · 名动江湖",
    "visibledTitle": True,
    "originText": ["你站在山巅，朝阳正从云海间升起。", "江湖路远，而你已不再是当初那个临安城里的无名少年。"],
    "printTriggerInfo": False,
    "activeOriginTextIndex": -1,
    "originTextTable": [],
    "images": ["img/finale.png"],
    "videos": ["video/finale.mp4"],
    "bgm": "audio/victory.wav",
    "script": {"active": True, "style": "pascal", "code": code(finale_script)},
    "children": [
        sub_node(701, "查看江湖履历", "在信息流里显示本次旅程摘要（不会重置进度）。",
                 "True",
                 """Game.InterfaceEngine.PostTextInfo('【江湖履历】擂台 ' + NMVarToStr(Game.NM_SparBeaten.AsInteger) + ' / 小贼 ' + NMVarToStr(Game.NM_BanditBeaten.AsInteger) + ' / 伏兵 ' + NMVarToStr(Game.NM_AmbushBeaten.AsInteger) + ' / 黑风高手 ' + NMVarToStr(Game.NM_ChiefBeaten.AsInteger) + ' / 守关首领 ' + NMVarToStr(Game.NM_BossBeaten.AsInteger) + ' / 生死决战 ' + NMVarToStr(Game.NM_SwordDueled.AsInteger) + '；江湖声望 ' + NMVarToStr(Game.NM_Fame.AsInteger) + '。');""", "0:7"),
        sub_node(702, "重返临安客栈（继续探索）", "回到客栈，可继续游历各村镇与体验全部小游戏；想从头再玩请点结局卡片的「重新开始一局」或打开菜单 → 重新开始。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你收剑入鞘，沿来路走回临安客栈。');", "0:1"),
    ],
}

# ------------------------------------------------------ 13 template scenes --

# 8: duel_sparring（客栈后院擂台）
scene_sparring = battle_scene(
    1, 8, "客栈后院 · 擂台切磋",
    ["后院擂台上铺着厚草垫，对练刀客抱刀而立。", "围观伙计们敲着碗沿起哄，鼓点一声紧似一声。",
     "此战采用固定规则回合对决，适合练手。"],
    ["img/inn.png", "img/swordsman.png"], [], "audio/theme.wav", "sword",
    win_extra=[
        "Game.NM_SparBeaten.AsInteger := 1;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 5;",
        "Game.InterfaceEngine.PostTextInfo('对练刀客收刀抱拳：“少侠身手不凡！”你获得 5 点江湖声望。');",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('对练刀客收刀致意：“再来一回合？”你调匀气息，气血与内力已复。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
    ],
    extra_subs=[("返回客栈大厅", "回到临安客栈主场景。", "True", "0:1")],
)

# 9: duel_bandit（山道拦路小贼）
scene_bandit = battle_scene(
    0, 9, "山道截杀 · 拦路小贼",
    ["山道中央横着一根削尖的木桩，蒙面小贼踩在桩上，刀尖挑着酒葫芦。", "他见你腰间佩剑，咧嘴一笑：“留下买路财，或者留下你的剑！”",
     "此战采用固定规则回合对决。"],
    ["img/road.png", "img/bandit.png"], [], "audio/road.wav", "sword",
    win_extra=[
        "Game.NM_BanditBeaten.AsInteger := 1;",
        "Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 3;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 8;",
        "if Game.NM_HP.AsInteger + 15 <= Game.NM_MaxHP.AsInteger then",
        "  Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 15",
        "else",
        "  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.InterfaceEngine.PostTextInfo('小贼丢下刀跪地求饶，把身上的碎银全掏了出来。你得到 3 两银子和 8 点江湖声望。');",
        "Game.InterfaceEngine.PostTextInfo('山道深处似乎还有伏兵——回山道后可选择「清剿山贼伏兵」。');",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('你被小贼逼退，跌回山道口。调匀气息后，伤势已无大碍，可以再战。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('你抽身退回山道口，小贼没有追来。稍作调息，气血已复。');",
    ],
    extra_subs=[
        ("返回江湖山道", "回到山道，继续剧情或查看可选行动。", "True", "0:2"),
        ("乘胜清剿伏兵", "山道深处还有山贼伏兵，回山道选择「清剿山贼伏兵」。", "Game.NM_BanditBeaten.AsInteger = 1", "0:2"),
    ],
)

# 10: quick_ambush（山道伏兵快速推演）
scene_ambush = battle_scene(
    4, 10, "山道伏击 · 快速推演",
    ["草丛突然炸开，数名山贼手持短刀从两侧扑出，退路已被滚木封住。", "这是固定规则的快速推演战：只需选择稳健 / 强攻 / 搏命，便可一次推演整场战斗。",
     "打散伏兵，山道才能真正打通。"],
    ["img/bandit.png", "img/road.png"], [], "audio/road.wav", "sword",
    win_extra=[
        "Game.NM_AmbushBeaten.AsInteger := 1;",
        "Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 4;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 10;",
        "if Game.NM_HP.AsInteger + 15 <= Game.NM_MaxHP.AsInteger then",
        "  Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 15",
        "else",
        "  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.InterfaceEngine.PostTextInfo('伏击的山贼被打散，仓皇逃入林中。你得到 4 两银子和 10 点江湖声望。');",
        "Game.InterfaceEngine.PostTextInfo('山道已清，可以前往黑风寨入口了。');",
        "if not Game.T_Bandit.IsOpened then",
        "  Game.T_Bandit.Open;",
        "if not Game.T_Bandit.IsFinished then",
        "  Game.T_Bandit.Finish;",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('山贼人多势众，你只得边打边退。退回山道后调匀气息，可以重新挑战。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
    ],
    extra_subs=[
        ("返回江湖山道", "回到山道，继续剧情或查看可选行动。", "True", "0:2"),
        ("深入黑风寨", "山道已清，直接前往黑风寨入口。", "Game.NM_AmbushBeaten.AsInteger = 1", "0:3"),
    ],
)

# 11: tactical_chief（黑风高手）
scene_chief = battle_scene(
    2, 11, "黑风寨门 · 见招拆招",
    ["黑衣高手站在寨门正中，长刀斜指地面。", "他不急不躁，每回合的意图都写在招式起手之间。",
     "看破意图：蓄力用破招、重击用格挡、扰心或守势用抢攻，拿不准便养气。"],
    ["img/stronghold.png", "img/bandit.png"], ["video/gate.mp4"], "audio/road.wav", "guard",
    win_extra=[
        "Game.NM_ChiefBeaten.AsInteger := 1;",
        "Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 5;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 15;",
        "if Game.NM_HP.AsInteger + 20 <= Game.NM_MaxHP.AsInteger then",
        "  Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 20",
        "else",
        "  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.InterfaceEngine.PostTextInfo('黑衣高手收刀颔首：“后生可畏。”你得到 5 两银子和 15 点江湖声望。');",
        "if not Game.T_Chief.IsOpened then",
        "  Game.T_Chief.Open;",
        "if not Game.T_Chief.IsFinished then",
        "  Game.T_Chief.Finish;",
        "if (not Game.T_Boss.IsOpened) and (not Game.T_Boss.IsFinished) then",
        "  Game.T_Boss.Open;",
        "if not Game.T_Boss.IsFinished then",
        "  Game.InterfaceEngine.SetCurrentTask(Game.T_Boss);",
        "Game.InterfaceEngine.PostTextInfo('聚义厅的大门已经敞开。');",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('你被招式压制，只得退出战圈。调匀气息后可以再挑战。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('你借势后撤，脱离了高手的气机封锁，回到寨门方向。');",
    ],
    extra_subs=[
        ("返回黑风寨入口", "回到黑风寨入口，可继续破解暗号或进入聚义厅。", "True", "0:3"),
        ("杀入聚义厅", "直接前往聚义厅挑战守关首领。", "Game.NM_ChiefBeaten.AsInteger = 1", "0:4"),
    ],
)

# 12: tactical_boss（守关首领）
scene_boss = battle_scene(
    3, 12, "聚义厅 · 守关首领",
    ["守关首领披着乌黑重甲，鬼头刀往青石地上一顿，整座厅堂都震了一震。", "此战为高压见招拆招：25 回合上限，不可撤退，首领血厚攻高。",
     "看清起手——蓄力破招、重击格挡、扰心抢攻、拿不准养气。"],
    ["img/stronghold.png", "img/chief.png"], [], "audio/temple.wav", "guard",
    win_extra=[
        "Game.NM_BossBeaten.AsInteger := 1;",
        "Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 10;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 25;",
        "if Game.NM_HP.AsInteger + 25 <= Game.NM_MaxHP.AsInteger then",
        "  Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 25",
        "else",
        "  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.InterfaceEngine.PostTextInfo('守关首领掷刀认输，让开了身后的关卡。你得到 10 两银子和 25 点江湖声望。');",
        "if not Game.T_Boss.IsOpened then",
        "  Game.T_Boss.Open;",
        "if not Game.T_Boss.IsFinished then",
        "  Game.T_Boss.Finish;",
        "if (not Game.T_Well.IsOpened) and (not Game.T_Well.IsFinished) then",
        "  Game.T_Well.Open;",
        "if not Game.T_Well.IsFinished then",
        "  Game.InterfaceEngine.SetCurrentTask(Game.T_Well);",
        "Game.InterfaceEngine.PostTextInfo('寨后小路通向古井村。');",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('首领攻势如潮，你被逼退关外。调匀气息后可从下方「再战一场」。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
    ],
    extra_subs=[
        ("返回聚义厅", "回到聚义厅场景，可继续前往古井村。", "True", "0:4"),
        ("前往古井村", "直接沿寨后小路前往古井村口。", "Game.NM_BossBeaten.AsInteger = 1", "0:5"),
    ],
)

# 13: quick_deathmatch（破庙生死决战）
scene_deathmatch = battle_scene(
    5, 13, "破庙问剑 · 生死决战",
    ["庙外风声骤停，黑袍剑客缓缓拔剑，月光在剑脊上流转。", "此战为极难快速推演：30 回合上限，不可撤退；稳健 / 强攻 / 搏命，一次推演整场。",
     "撑到最后，便能问鼎江湖。"],
    ["img/temple.png", "img/swordsman.png"], ["video/sword_shadow.mp4"], "audio/temple.wav", "sword",
    win_extra=[
        "Game.NM_SwordDueled.AsInteger := 1;",
        "Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 25;",
        "if Game.NM_HP.AsInteger + 20 <= Game.NM_MaxHP.AsInteger then",
        "  Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 20",
        "else",
        "  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.InterfaceEngine.PostTextInfo('黑袍剑客收剑入鞘，淡淡道：“好剑法。这庙里的东西，你可以带走了。”');",
        "Game.InterfaceEngine.PostTextInfo('你得到 25 点江湖声望。');",
        "if not Game.T_Sword.IsOpened then",
        "  Game.T_Sword.Open;",
        "if not Game.T_Sword.IsFinished then",
        "  Game.T_Sword.Finish;",
        "if Game.NM_MuralCopied.AsInteger = 1 then",
        "begin",
        "  if not Game.T_Secret.IsOpened then",
        "    Game.T_Secret.Open;",
        "  if not Game.T_Secret.IsFinished then",
        "    Game.T_Secret.Finish;",
        "  Game.InterfaceEngine.PostTextInfo('壁画、古井与剑痕的线索终于串成一线，可以前往终章了。');",
        "end",
        "else",
        "  Game.InterfaceEngine.PostTextInfo('别忘了回破庙主场景调查壁画与剑痕，再前往终章。');",
    ],
    lose_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
        "Game.InterfaceEngine.PostTextInfo('黑袍剑客收剑退开半步：“根基不稳，回去再练。”你调息片刻，气血与内力已复。');",
    ],
    flee_extra=[
        "Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;",
        "Game.NM_Qi.AsInteger := 60;",
    ],
    extra_subs=[
        ("返回破庙", "回到破庙主场景，可调查壁画或观摩剑痕。", "True", "0:6"),
        ("前往终章", "剑客已败且已参透壁画，前往终章。",
         "(Game.NM_SwordDueled.AsInteger = 1) and (Game.NM_MuralCopied.AsInteger = 1)", "0:7"),
    ],
)

# 14: 点数字（客栈点灯）
scene_clicknum = minigame_scene(
    "menu_mg_clicknum", 14, "客栈点灯 · 点数字",
    ["天色渐暗，廊下九盏灯笼等着点亮。", "店小二报出一个数字，你要点击对应数字的灯笼；共 5 轮，答对越多越好。",
     "进入后会弹出数字子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "客栈点灯 · 点数字", "看准店小二报出的数字，点击对应灯笼；共 5 轮，答对越多越好。",
    ["img/inn.png"], "audio/theme.wav", "click",
    "返回客栈大厅", "回到临安客栈主场景。", "0:1",
)

# 15: 数字心算（掌柜算账）
scene_math = minigame_scene(
    "menu_mg_math", 15, "掌柜算账 · 数字心算",
    ["掌柜把厚厚一本账册推到柜台前，算盘珠子拨得噼啪响。", "看清算式，从 6~15 的按钮里选出正确答案，共 4 题。",
     "进入后会弹出答案子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "掌柜算账 · 数字心算", "看清算式，从 6~15 中选出正确答案，共 4 题；答对计分。",
    ["img/inn.png"], "audio/theme.wav", "coin",
    "返回客栈大厅", "回到临安客栈主场景。", "0:1",
)

# 16: 猜数字（寨门暗号）
scene_guess = minigame_scene(
    "menu_mg_guess", 16, "寨门暗号 · 猜数字",
    ["寨门暗锁的铜盘上刻着 1 到 10 十个数字，锁芯里传来轻微的机括声。", "暗号是一个 1~10 的数字，你有 3 次机会；每次猜错都会提示大了还是小了。",
     "进入后会弹出数字子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "寨门暗号 · 猜数字", "暗号是 1~10 的数字，你有 3 次机会；每次提示大了或小了。",
    ["img/stronghold.png"], "audio/road.wav", "guard",
    "返回黑风寨入口", "回到黑风寨入口主场景。", "0:3",
)

# 17: 猜谜（古井灯谜）
scene_riddle = minigame_scene(
    "menu_mg_riddle", 17, "古井灯谜 · 猜谜",
    ["村口廊下挂着一排灯谜签，纸笺被夜风吹得簌簌作响。", "三则四选一灯谜，答完会给得分与解析；点 A/B/C/D 选择答案。",
     "进入后会弹出谜题子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "古井灯谜 · 猜谜", "三则四选一灯谜，答完给得分与解析。",
    ["img/well.png"], "audio/village.wav", "well",
    "返回古井村口", "回到古井村口主场景。", "0:5",
)

# 18: 井字棋（老槐对弈）
scene_tictactoe = minigame_scene(
    "menu_mg_tictactoe", 18, "老槐对弈 · 井字棋",
    ["老槐树下摆着一块刻了九宫格的小石板，村童把三枚白子和三枚黑子推到你面前。", "你执 X 先手，AI 执 O；点格子编号 1~9 落子，自动判胜负与平局。",
     "进入后会弹出棋盘子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "老槐对弈 · 井字棋", "你执 X 先手，AI 执 O；点格子编号 1~9 落子。",
    ["img/well.png"], "audio/village.wav", "click",
    "返回古井村口", "回到古井村口主场景。", "0:5",
)

# 19: 打地鼠（菜地护粮）
scene_whack = minigame_scene(
    "menu_mg_whack", 19, "菜地护粮 · 打地鼠",
    ["村妇的菜地边蹲着三个田鼠洞，洞口泥土不时轻轻拱起。", "田鼠会在 A/B/C 三个洞口轮流冒头，共 6 次机会；看准了再点洞口，点中计分。",
     "进入后会弹出洞口子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "菜地护粮 · 打地鼠", "地鼠在 A/B/C 三个洞口轮流冒头，共 6 次机会，点中计分。",
    ["img/well.png"], "audio/village.wav", "click",
    "返回古井村口", "回到古井村口主场景。", "0:5",
)

# 20: 石头剪刀布（客栈酒令）
scene_rps = minigame_scene(
    "menu_mg_rps", 20, "客栈酒令 · 石头剪刀布",
    ["店小二把一壶温酒放在桌上，捋起袖子：“三局两胜，输的人罚一杯！”", "对手按固定顺序出拳，点按钮选择石头 / 剪刀 / 布；三局两胜。",
     "进入后会弹出猜拳子菜单，关闭菜单后可从下方「重新打开小游戏」再开一局。"],
    "客栈酒令 · 石头剪刀布", "三局两胜，对手按固定顺序出拳；点按钮选择石头 / 剪刀 / 布。",
    ["img/inn.png"], "audio/theme.wav", "coin",
    "返回客栈大厅", "回到临安客栈主场景。", "0:1",
)

root = {
    "id": 0,
    "class": "Root",
    "text": "Root",
    "entry": "0:1",
    "children": [
        scene_inn, scene_road, scene_stronghold, scene_hall, scene_well,
        scene_temple, scene_finale,
        scene_sparring, scene_bandit, scene_ambush, scene_chief,
        scene_boss, scene_deathmatch,
        scene_clicknum, scene_math, scene_guess, scene_riddle,
        scene_tictactoe, scene_whack, scene_rps,
    ],
}

# ---------------------------------------------------------------- menus -----

menus = [
    {
        "id": "menu_inn",
        "title": "客栈见闻",
        "subtitle": "大堂灯火昏黄，店小二正用抹布擦着柜台。可以反复选择，了解传闻或补充行囊；客栈百艺在下方行动里。",
        "items": [
            {"id": "ask_bandit", "text": "打听山贼下落", "detail": "花 1 两银子换一条可靠消息（首次打听会完成入门任务）。",
             "icon": "🗺", "action": "callback", "callback": "OnMenuAskBandit", "value": "bandit", "sound": "coin"},
            {"id": "ask_well", "text": "打听古井传闻", "detail": "向邻桌老镖师打听黑风寨后方的怪事。",
             "icon": "🪣", "action": "callback", "callback": "OnMenuAskWell", "value": "well"},
            {"id": "buy_herb", "text": "买一份金疮药", "detail": "4 两银子一份，战斗中可应急疗伤。",
             "icon": "🌿", "action": "callback", "callback": "OnMenuBuyHerb", "value": "herb", "sound": "coin"},
            {"id": "drink_wine", "text": "喝一碗壮行酒", "detail": "免费一碗，仅在客栈首次可饮；回满气血与内力。",
             "icon": "🍶", "action": "callback", "callback": "OnMenuDrink", "value": "wine"},
            {"id": "leave_inn", "text": "离开柜台", "detail": "关闭客栈见闻子菜单。",
             "icon": "↩", "action": "close"},
        ],
    },
    {
        "id": "menu_well",
        "title": "古井异闻",
        "subtitle": "老井、老者与井底幽光。选择一项行动，子菜单会继续弹出；灯谜、棋局和打田鼠在下方行动里。",
        "items": [
            {"id": "well_look", "text": "探头望井", "detail": "看看井底究竟藏着什么。",
             "icon": "👁", "action": "callback", "callback": "OnWellLook", "value": "look", "sound": "well"},
            {"id": "well_stone", "text": "投石问路", "detail": "丢一颗石子听回响。",
             "icon": "🪨", "action": "callback", "callback": "OnWellStone", "value": "stone", "sound": "well"},
            {"id": "well_elder", "text": "向井边老者行礼", "detail": "打开下一级子菜单：请教剑法 / 询问山寨 / 打听破庙。",
             "icon": "🧓", "action": "menu", "menu": "menu_elder"},
            {"id": "well_leave", "text": "离开古井", "detail": "关闭子菜单，回到村口。",
             "icon": "↩", "action": "close"},
        ],
    },
    {
        "id": "menu_elder",
        "title": "与老者攀谈",
        "subtitle": "老者手里转着两枚核桃，慢悠悠地看着你。",
        "items": [
            {"id": "elder_sword", "text": "请教剑法", "detail": "老者会指点呼吸吐纳，永久提高 10 点气血上限（一次）。",
             "icon": "⚔", "action": "callback", "callback": "OnElderSword", "value": "sword", "sound": "heal"},
            {"id": "elder_bandit", "text": "询问山寨来历", "detail": "了解黑风寨与守关首领的过去。",
             "icon": "🏯", "action": "callback", "callback": "OnElderBandit", "value": "bandit"},
            {"id": "elder_temple", "text": "打听荒野破庙", "detail": "询问山腰破庙与黑袍剑客。",
             "icon": "⛩", "action": "callback", "callback": "OnElderTemple", "value": "temple"},
            {"id": "elder_back", "text": "告别老者", "detail": "关闭与老者的对话。",
             "icon": "↩", "action": "close"},
        ],
    },
    {
        "id": "menu_temple",
        "title": "破庙探索",
        "subtitle": "月光落在壁画与剑痕上。可以先调查壁画与剑痕，再从下方行动里向黑袍剑客讨教。",
        "items": [
            {"id": "mural_study", "text": "调查壁画", "detail": "拂去灰尘，参悟壁画上的剑意（可反复查看）。",
             "icon": "🖼", "action": "callback", "callback": "OnMuralStudy", "value": "mural"},
            {"id": "mural_sword", "text": "观摩剑痕", "detail": "仔细查看庙柱上的剑痕。",
             "icon": "🗡", "action": "callback", "callback": "OnMuralSword", "value": "sword"},
            {"id": "temple_close", "text": "合上剑谱，准备讨教", "detail": "收起子菜单，再从下方行动里选择「向黑袍剑客讨教」。",
             "icon": "↩", "action": "close", "sound": "sword"},
        ],
    },
]

# 追加模板库生成的 7 个小游戏子菜单，并把标题与剧情做轻度贴合。
mg_titles = {
    "menu_mg_clicknum": ("客栈点灯 · 点数字", "看准店小二报出的数字，点击对应灯笼；共 5 轮，答对越多越好。"),
    "menu_mg_guess": ("寨门暗号 · 猜数字", "暗号是 1~10 的数字，你有 3 次机会；每次提示大了或小了。"),
    "menu_mg_math": ("掌柜算账 · 数字心算", "看清算式，从 6~15 中选出正确答案，共 4 题；答对计分。"),
    "menu_mg_riddle": ("古井灯谜 · 猜谜", "三则四选一灯谜，答完给得分与解析。"),
    "menu_mg_tictactoe": ("老槐对弈 · 井字棋", "你执 X 先手，AI 执 O；点格子编号 1~9 落子。"),
    "menu_mg_whack": ("菜地护粮 · 打地鼠", "田鼠在 A/B/C 三个洞口轮流冒头，共 6 次机会，点中计分。"),
    "menu_mg_rps": ("客栈酒令 · 石头剪刀布", "三局两胜，对手按固定顺序出拳；点按钮选择石头 / 剪刀 / 布。"),
}
for m in TPL["menus"]:
    mm = copy.deepcopy(m)
    if mm["id"] in mg_titles:
        mm["title"], mm["subtitle"] = mg_titles[mm["id"]]
    for it in mm.get("items", []):
        it.setdefault("sound", "coin" if mm["id"] == "menu_mg_rps" else "click")
    menus.append(mm)

# -------------------------------------------------------------- battles -----

battles = []
for b in TPL["battles"]:
    bb = copy.deepcopy(b)
    bb["player"]["name"] = "少侠"
    bb["player"]["title"] = "闯荡江湖"
    bb["player"]["icon"] = "img/hero.png"
    if bb["id"] == "tpl_battle_duel_sparring":
        bb["enemy"]["icon"] = "img/swordsman.png"
    elif bb["id"] == "tpl_battle_duel_bandit" or bb["id"] == "tpl_battle_quick_ambush":
        bb["enemy"]["icon"] = "img/bandit.png"
    elif bb["id"] == "tpl_battle_tactical_chief":
        bb["enemy"]["icon"] = "img/chief.png"
    elif bb["id"] == "tpl_battle_tactical_boss":
        bb["enemy"]["icon"] = "img/chief.png"
    elif bb["id"] == "tpl_battle_quick_deathmatch":
        bb["enemy"]["icon"] = "img/swordsman.png"
    battles.append(bb)

# ---------------------------------------------------------------- tasks -----

def task(tid, name, text, desc):
    return {
        "class": "!Base", "id": tid, "visible": True, "extracted": False, "silence": False,
        "name": name, "flag": "", "text": text, "description": [desc],
        "stateInformation": "", "stateOpened": False, "stateFinished": False, "log": [],
        "script": {"active": False, "style": "pascal", "code": []}, "children": [],
    }


tasks = {
    "class": "!Base", "id": 0, "visible": True, "extracted": True, "silence": False,
    "name": "", "flag": "", "text": "", "description": [], "stateInformation": "",
    "stateOpened": False, "stateFinished": False, "log": [],
    "script": {"active": False, "style": "pascal", "code": []},
    "children": [
        task(1, "T_Wander", "初入江湖", "在临安客栈向店小二打听山道上的传闻；也可以去后院擂台切磋或体验客栈百艺。"),
        task(2, "T_Bandit", "铲除山道小贼", "在江湖山道用回合对决击败拦路小贼，再用快速推演清剿山贼伏兵。"),
        task(3, "T_Chief", "挑战黑风寨", "在黑风寨入口用见招拆招击败黑风高手。"),
        task(4, "T_Boss", "闯过聚义厅", "在聚义厅用高压见招拆招击败守关首领。"),
        task(5, "T_Well", "探访古井村", "进入古井村口，在子菜单中探头望井，查明幽光来历；还可玩灯谜、井字棋、打地鼠。"),
        task(6, "T_Sword", "破庙问剑", "在荒野破庙迎战黑袍剑客，以极难快速推演赢下生死决战。"),
        task(7, "T_Secret", "揭开古庙隐秘", "调查破庙壁画并观摩剑痕，参透古井与剑客的关联。"),
        task(8, "T_End", "名动江湖", "带着一身侠名抵达终章，回望这段江湖路。"),
    ],
}

# -------------------------------------------------------------- numbers -----

numbers = []


def num(name, desc, detail, cur):
    numbers.append({"name": name, "symbolName": name, "description": desc,
                    "detailDescription": detail, "origin": 0, "current": cur})


num("NM_HP", "少侠.气血", "闯荡江湖的根本。战败或撤退后会调养恢复，客栈休整也可回满。", 100)
num("NM_MaxHP", "少侠.气血上限", "气血的上限。向古井村老者请教剑法可永久提高 10 点。", 100)
num("NM_Qi", "少侠.内力", "施展绝招与调息都会消耗内力，每回合自动回复少量。", 60)
num("NM_Silver", "行囊.银两", "在客栈买药、休整、打听消息都要用到；击败敌人可获得。", 12)
num("NM_Herb", "行囊.金疮药", "客栈出售的伤药，可在战斗中应急使用。", 0)
num("NM_Fame", "江湖.声望", "行侠仗义积累的名声，击败强敌、参透古庙隐秘都会增加。", 0)
num("NM_RumorBandit", "隐藏.山贼传闻", "", 0)
num("NM_RumorWell", "隐藏.古井传闻", "", 0)
num("NM_Drunk", "隐藏.壮行酒", "", 0)
num("NM_ElderSword", "隐藏.老者剑法", "", 0)
num("NM_SparBeaten", "隐藏.擂台已胜", "", 0)
num("NM_BanditBeaten", "隐藏.小贼已败", "", 0)
num("NM_AmbushBeaten", "隐藏.伏兵已清", "", 0)
num("NM_ChiefBeaten", "隐藏.黑风高手已败", "", 0)
num("NM_BossBeaten", "隐藏.守关首领已败", "", 0)
num("NM_WellInspected", "隐藏.已探古井", "", 0)
num("NM_SwordDueled", "隐藏.剑客已败", "", 0)
num("NM_MuralCopied", "隐藏.已悟壁画", "", 0)
num("NM_End", "隐藏.终章", "", 0)

resources = sorted([
    "audio/click.wav", "audio/coin.wav", "audio/guard.wav", "audio/heal.wav",
    "audio/skill.wav", "audio/sword.wav", "audio/theme.wav", "audio/temple.wav",
    "audio/village.wav", "audio/victory.wav", "audio/well.wav", "audio/road.wav",
    "img/bandit.png", "img/chief.png", "img/finale.png", "img/hero.png",
    "img/inn.png", "img/mural_detail.png", "img/road.png", "img/stronghold.png",
    "img/swordsman.png", "img/temple.png", "img/temple_mural.png", "img/well.png",
    "img/well_glow.png",
    "video/finale.mp4", "video/gate.mp4", "video/road_intro.mp4", "video/sword_shadow.mp4",
])

project = {
    "schema": "zcontext-v2",
    "schemaVersion": 2,
    "meta": {
        "title": "武侠仿真 · 江湖行",
        "stateFilePrefix": "z_wuxia_jianghu",
        "author": "Z Context Engine",
        "web": "",
        "welcome": [
            "从临安客栈出发，沿山道闯黑风寨、探古井村、问剑破庙，最终名动江湖。",
            "本作把编辑器内置 13 个互动模板全部织入剧情：6 个固定规则战斗模板（回合对决 / 见招拆招 / 快速推演）与 7 个小游戏模板（点数字 / 猜数字 / 数字心算 / 猜谜 / 井字棋 / 打地鼠 / 石头剪刀布）。",
            "一路有背景音乐、动作音效、节点多图与视频消息、屏幕弹出式子菜单；全部内容由 v2 文本数据与 PascalScript 驱动，可在 LCL 运行端与手机 Web 端游玩。",
        ],
    },
    "license": {"activated": False, "title": "", "text": []},
    "root": root,
    "audio": {
        "bgm": "audio/theme.wav",
        "click": "audio/click.wav",
        "sounds": {
            "sword": "audio/sword.wav",
            "guard": "audio/guard.wav",
            "heal": "audio/heal.wav",
            "skill": "audio/skill.wav",
            "click": "audio/click.wav",
            "coin": "audio/coin.wav",
            "well": "audio/well.wav",
        },
    },
    "menus": menus,
    "battles": battles,
    "tasks": tasks,
    "numbers": numbers,
    "resources": resources,
    "scriptUnits": [],
}

with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    json.dump(project, f, ensure_ascii=False, indent=2)
    f.write("\n")
print("wrote", OUT, os.path.getsize(OUT), "bytes;",
      "scenes", len(root["children"]), "menus", len(menus), "battles", len(battles))
# Apply v3 gameplay rules (<=5/6 options, question menus, timeout defaults, realtime battles).
import upgrade_v3
upgrade_v3.main()
